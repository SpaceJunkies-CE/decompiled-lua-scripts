local _CScript = ffi.C
local _Vec2D_ctor = ffi.typeof("struct _Vec2D")
local _Vec4D_ctor = ffi.typeof("struct _Vec4D")
local Vector2 = _Vec2D_ctor
local Vector4 = _Vec4D_ctor
local _Matrix44_ctor = ffi.typeof("struct _Matrix44")

local function Matrix(i, j, k, t)
	if i == nil and j == nil and k == nil and t == nil then
		return _Matrix44_ctor(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
	else
		return _Matrix44_ctor(i.x, i.y, i.z, i.w, j.x, j.y, j.z, j.w, k.x, k.y, k.z, k.w, t.x, t.y, t.z, t.w)
	end
end

local _FFI_ListInt = ffi.typeof("int[?]")
local _FFI_ListFloat = ffi.typeof("float[?]")
local _FFI_ListVector4 = ffi.typeof("struct _Vec4D[?]")
local _FFI_ListMatrix44 = ffi.typeof("struct _Matrix44[?]")
local _FFI_ListMatrix44Ptr = ffi.typeof("struct _Matrix44*[?]")
local _QueryDesc_ctor = ffi.typeof("struct _QueryDesc")

local function QueryDesc()
	local result = _QueryDesc_ctor()
	result.MaxResultsCount = 1
	result.IncludeColFlags = -1

	return result
end

local _FFILocalFuncs = _FFIFuncs
local _EngineFuncs = _GlobalEngineFuncs

local function math_round(_v, _decimal)
	local mult = math.pow(10, _decimal or 0)

	return math.floor(_v * mult + 0.5) / mult
end

local function math_frac(_v)
	local i, f = math.modf(_v)

	return f
end

local function Vector4_AsPosition(v)
	return Vector4(v.x, v.y, v.z, 1)
end

local function Vector4_AsDirection(v)
	return Vector4(v.x, v.y, v.z, 0)
end

local function math_quat_from_axis_angle(rot_axis, angle)
	local sqr_norm = rot_axis:SqrNorm()

	if sqr_norm < 0.0001 or angle < 0.0001 then
		return Vector4(0, 0, 0, 1)
	end

	if math.abs(sqr_norm - 1) > 0.001 then
		rot_axis = rot_axis:Normalize()
	end

	local half_angle = angle * 0.5
	local v = rot_axis * math.sin(half_angle)
	local w = math.cos(half_angle)

	return Vector4(v.x, v.y, v.z, w)
end

dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_EXPLOSIONS.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")

MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
InsideObj = {}
local DamageInfos = {
	Damages = 0,
	Strength = 0,
	Type = "explosion"
}
local ParticlesParamsOverride = {
	MaxParticles = 64,
	ParticlesEndSize = 1,
	SelfIllumStrength = 0.3,
	ParticlesStartSize = 2,
	ParticlesEndColor = Vector4(1, 1, 0.60000002384186, 0),
	ParticlesStartColor = Vector4(1, 1, 0.60000002384186, 1)
}

function PreloadAI(object)
	this = object
	MAN_HOVER_UI = MEDIA_Preload(".\\LUA\\AI\\MAN_HOVER_UI.LUA")
	EXPLODES = MEDIA_Preload(".\\LUA\\OBJECTS\\EXPLODES.LUA")
	MANNET = MEDIA_Preload(".\\LUA\\AI\\MAN_NET.LUA")
	MANOCCLUSOUND = MEDIA_Preload(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")
	GraphicLists = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
	ScaleCrv = MEDIA_Preload("./DATA/CURVES/SCALE_BARREL.crv")

	PreloadExplosions()

	if this.SplitTargetTemplateName then
		SplitTargetPreloadedId = PreloadTemplate(this, this.SplitTargetTemplateName, nil, OnSplitTargetSpawned)
	end

	return MediasToPreload
end

function IsThrowable()
	return true
end

function HasInteractionWithExplosions()
	return true
end

function GetOwner()
	return OwnerPeer
end

function InitAI(object)
	this = object
	this.ShowingDuration = this.ShowingDuration or 0.25
	this.HidingDuration = this.HidingDuration or 0.25
	this.ExplosionRadius = this.ExplosionRadius or 100
	this.RespawnAfterExplosionCooldown = this.RespawnAfterExplosionCooldown
	this.ExplosionMinDamage = this.ExplosionMinDamage or 1
	this.ExplosionMaxDamage = this.ExplosionMaxDamage or 1
	this.MaxDistanceFromInitalPosition = this.MaxDistanceFromInitalPosition
	this.ShowSpeedDir = this.ShowSpeedDir or this.Matrix.I
	this.ShowInertieSpeedCmBySec = this.ShowInertieSpeedCmBySec or 0
	this.IntelSetting = this.IntelSetting
	this.SplitTargetTemplateName = this.SplitTargetTemplateName
	this.SplitTargetsCount = this.SplitTargetsCount or 2
	this.SplitTargetAngleOffset = this.SplitTargetAngleOffset or 0
	this.SplitTargetPositionOffset = this.SplitTargetPositionOffset or 75
	this.SplitTargetInitialSpeedCmBySec = this.SplitTargetInitialSpeedCmBySec or 0
	this.ScoreSize = this.ScoreSize or 2
	this.ScoreDuration = this.ScoreDuration or 1000
	this.IsSleeping = true
	ShowingDuration = this.ShowingDuration
	HidingDuration = this.HidingDuration
	ShowingCursor = 1
	IsDead = false
	GoExplode = false
	TimestampToExplode = nil
	OwnerPeer = nil
	RespawnAfterExplosionCooldownEndTimestamp = nil
	ShouldShow = false

	AddOutput("Me", "reference")

	NetProxy = {}

	LIB_Init()
	_CScript.S06410958557337807307271702349857039842514632(this.MotionID)
	AddCallbackOnNetProxyChange(OnShouldShow, "ShouldShow")
	AddThisPropertyFloat("ShowInertieSpeedCmBySec", Vector4(0, 1000, 50))
	AddGizmo("Speed Direction", {
		getLocalMat = "GetSpeedEditor",
		setLocalMat = "SetSpeedEditor"
	})

	ScaleCrvIndex = _CScript.S0051030082172959935313410234985703(ScaleCrv, "ScaleBoing")
	this.DamageRadius = this.DamageRadius or 500
	DamageInfos.ExplosionRadius = this.DamageRadius
	VisualTransform = _FFILocalFuncs[69](this.MotionID)

	LUA_SetFlags(2)

	this.TimeToExplodeAfterDamage = this.TimeToExplodeAfterDamage or 200
	ShouldShow = this.IsVisibleByDefault

	_EngineFuncs[223](this.MotionID, 8388608)
	_EngineFuncs[221](this.MotionID, 0, 8388608)
	_EngineFuncs[223](this.MotionID, 134217728)
	_EngineFuncs[221](this.MotionID, 0, 134217728)
	_EngineFuncs[377](250, "OnEditorEnter")
	_EngineFuncs[377](251, "OnEditorExit")
	_EngineFuncs[377](201, "OnMapLoaded")
	_CScript.S085716635018470844396306023498570398(this.SceneMediaIndex, 0.25)
	_FFILocalFuncs[84](this.SceneMediaIndex, 4)
	_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 5, Vector4(0, 0, 1, 0))
	_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 4, Vector4(1.5, 1.5, 1.5, 1))

	for i = 0, _CScript.S080208042062110588248149023498570398425(this.SceneMediaIndex) - 1 do
		local animName = _FFILocalFuncs[224](this.SceneMediaIndex, i)

		if animName == "Idle" then
			IdleAnimId = i
			IdleAnimDuration = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, i)

			break
		end
	end
end

function OnSplitTargetSpawned(sceneID, lua)
	local motionID = LUA_GetMotionID(lua)
	local direction = (_FFILocalFuncs[79](motionID) - _FFILocalFuncs[79](this.MotionID)):Normalize()

	_CScript.S06021366987231127570825502349857039842514632(motionID, direction * this.SplitTargetInitialSpeedCmBySec)
end

function OnMapLoaded()
	IsMapLoaded = true

	if ShouldShow then
		Show(true)
	else
		Hide(true)
	end
end

function SetIsSleeping(isSleeping)
	if this.IsSleeping ~= isSleeping then
		if isSleeping then
			_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "UpdateAI")
		else
			_EngineFuncs[377](100, "UpdateAI")
		end

		this.IsSleeping = isSleeping
	end
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) / (factor + dt)
end

function QUAT_DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	local res = _FFILocalFuncs[138](src, dst, dt / (dt + factor))

	return res
end

function MATRIX_DampIIR_Rot(src, dest, factor, dt)
	local quatSrc = _FFILocalFuncs[136](src)
	local quatDest = _FFILocalFuncs[136](dest)
	local quat = QUAT_DampIIR(quatSrc, quatDest, factor, dt)
	local matrix = _FFILocalFuncs[152](quat)

	return matrix
end

function UpdateAI()
	MyDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	LIB_Update()

	if GetState(0) then
		StateUpdate[0]()
	end

	if _CScript.S06640856874094908125333102349857039842(this.NetID) == false then
		DeadReconing()
	end

	if not IsInStates(0, "Hidden") then
		_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 3, Vector4(0.5, 0, 0, TONEMAP_GetFixedStat()^0.4 * 0.15))

		local cameraMatrix = _EngineFuncs[352](this.World, 10)
		local motionMatrix = _FFILocalFuncs[78](this.MotionID)
		local currentMatrix = _FFILocalFuncs[99](this.SceneMediaIndex)
		local lookDir = cameraMatrix.T - currentMatrix.T
		local lookAtMatrix = _FFILocalFuncs[145](lookDir, Vector4(0, 0, 1), motionMatrix.T)
		lookAtMatrix = _FFILocalFuncs[153](lookAtMatrix, "K", math.pi * 0.5)

		if not IgnoreLookAtDamping then
			lookAtMatrix = MATRIX_DampIIR_Rot(currentMatrix, lookAtMatrix, 0.1, MyDT)
		end

		if VisualScale then
			lookAtMatrix = lookAtMatrix * VisualScale
		end

		lookAtMatrix.T = motionMatrix.T

		_EngineFuncs[286](this.SceneMediaIndex, lookAtMatrix)

		VisualScale = nil
		IgnoreLookAtDamping = nil
	end

	ImpactAnalysis()
end

function OnShouldShow()
	ShouldShow = NetProxy.ShouldShow

	if ShouldShow then
		SetIsSleeping(false)
	end
end

function OnReceiveData(ObjectID, SentTime)
	GoExplode = NetProxy.GoExplode
	TimestampToExplode = NetProxy.TimestampToExplode ~= 0 and NetProxy.TimestampToExplode or nil
	OwnerPeer = NetProxy.OwnerPeer ~= -1 and NetProxy.OwnerPeer or nil
	RespawnAfterExplosionCooldownEndTimestamp = NetProxy.RespawnAfterExplosionCooldownEndTimestamp
end

function OnSendData()
	NetProxy.GoExplode = GoExplode
	NetProxy.TimestampToExplode = TimestampToExplode or 0
	NetProxy.OwnerPeer = OwnerPeer or -1
	NetProxy.RespawnAfterExplosionCooldownEndTimestamp = RespawnAfterExplosionCooldownEndTimestamp
	NetProxy.ShouldShow = ShouldShow
end

function OnEditorEnter()
	_CScript.S060516042476841237119268023498570398(this.MotionID, this.Matrix)

	Editor_ObjectWasShown = _EngineFuncs[357](this.World, "WORLD_AI_IsSceneDisplayed", this.SceneId)

	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, true)
end

function OnEditorExit()
	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, Editor_ObjectWasShown)
end

function GetSpeedEditor()
	local inv = _FFILocalFuncs[159](this.Matrix)
	inv.T = Vector4()
	local mat = Matrix()
	mat.T = this.ShowSpeedDir * inv * 105

	return mat
end

function SetSpeedEditor(mat)
	local gmat = this.Matrix:Clone()
	gmat.T = Vector4()
	this.ShowSpeedDir = mat.T:Normalize() * gmat
end

function SaveGizmos()
	local saveParam = {
		ShowSpeedDir = this.ShowSpeedDir
	}

	return saveParam
end

function DrawEditor()
	RenderDebugVector(this.Matrix.T, this.ShowSpeedDir * 100, Vector4(1, 0, 0, 1))
end

function Hide(instant)
	if IsMapLoaded and (IsInStates(0, "Idle", "Showing") or GetState(0) == nil) then
		if instant then
			SetState(0, "Hidden")
		else
			SetState(0, "Hiding")
		end
	end

	ShouldShow = false
end

function Show(instant)
	if IsMapLoaded and (IsInStates(0, "Hidden", "Hiding", "Explosion", "PrepareExplosion") or GetState(0) == nil) then
		if instant then
			SetState(0, "Idle")
		else
			SetState(0, "Showing")
		end
	end

	ShouldShow = true
end

function SetIsDead(isDead)
	if IsDead ~= isDead then
		if isDead then
			CallDeathCB(true)
		end

		IsDead = isDead
	end
end

function DoAbsrobRebound()
	return true, 0
end

function OnDamage(damageInfos, isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "OnDamage", PrepareDamageForNet(damageInfos), true)
	end

	Explode(_CScript.S06610442268839753174928102349857039842() + this.TimeToExplodeAfterDamage, damageInfos.Owner)
end

function Explode(timestampToExplode, ownerPeer)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		GoExplode = true
		TimestampToExplode = TimestampToExplode ~= nil and math.min(TimestampToExplode, timestampToExplode) or timestampToExplode
		OwnerPeer = ownerPeer
	end
end

function EaseOutCubic(t, b, c, d)
	return c * (math.pow(t / d - 1, 3) + 1) + b
end

function EaseOutBack(t, b, c, d, s)
	s = s or 1.70158
	t = t / d - 1

	return c * (t * t * ((s + 1) * t + s) + 1) + b
end

function EaseInOutCubic(t, b, c, d)
	t = t / d * 2

	if t < 1 then
		return c / 2 * t * t * t + b
	end

	t = t - 2

	return c / 2 * (t * t * t + 2) + b
end

function SetShowingCursor(showingCursor, showing, hiding)
	if showingCursor ~= ShowingCursor then
		ShowingCursor = showingCursor
	end
end

function HidingEnter(params)
	SetIsSleeping(false)

	ShouldShow = false

	if params and params.HidingToShow then
		HidingToShow = true
	else
		HidingToShow = nil
	end
end

function HidingUpdate()
	local hidingDone = false

	if HidingDuration > 0 then
		SetShowingCursor(math.max(ShowingCursor - MyDT / HidingDuration, 0), false, true)

		hidingDone = ShowingCursor <= 0

		SCENE_SetDisappear(this.SceneMediaIndex, 1 - ShowingCursor)
	else
		hidingDone = true
	end

	if GoExplode then
		SetState(0, "PrepareExplosion")
	elseif hidingDone then
		if not IsDead and not HidingToShow then
			local pos = _FFILocalFuncs[79](this.MotionID)
			local color = Vector4(1, 0, 0, 1)

			_EngineFuncs[356](MAN_HOVER_UI, "AddMsgUI", pos, LOC("TUTO_MissedTarget"), color, 0.75, 3, 1.6)
		end

		if HidingToShow then
			_CScript.S060516042476841237119268023498570398(this.MotionID, this.Matrix)
			_CScript.S058202966575216521117465023498570398425146325(this.MotionID, Vector4())
			_CScript.S06021366987231127570825502349857039842514632(this.MotionID, Vector4())
			SetState(0, "Showing")
		else
			SetState(0, "Hidden")
		end
	elseif ShouldShow then
		SetState(0, "Showing")
	end
end

function HidingExit()
	return
end

function HiddenEnter()
	ShouldShow = false

	SetShowingCursor(0)
	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, false)
	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)
	SetIsSleeping(true)
end

function HiddenUpdate()
	if ShouldShow then
		SetState(0, "Showing")
	end
end

function HiddenExit()
	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, true)
	_CScript.S059506694240800257508524023498570398425(this.MotionID, true)
	SetIsSleeping(false)

	IgnoreLookAtDamping = true
end

function ShowingEnter()
	_CScript.S060516042476841237119268023498570398(this.MotionID, this.Matrix)
	_CScript.S058202966575216521117465023498570398425146325(this.MotionID, Vector4())
	_CScript.S06021366987231127570825502349857039842514632(this.MotionID, Vector4())

	ShouldShow = true

	SetIsSleeping(false)
	SetIsDead(false)
end

function ShowingUpdate()
	local showingDone = false

	if ShowingDuration > 0 then
		SetShowingCursor(math.min(ShowingCursor + MyDT / ShowingDuration, 1), true, false)
		SCENE_SetDisappear(this.SceneMediaIndex, 1 - ShowingCursor)

		showingDone = ShowingCursor >= 1
	else
		showingDone = true
	end

	if showingDone then
		_CScript.S06021366987231127570825502349857039842514632(this.MotionID, this.ShowSpeedDir * this.ShowInertieSpeedCmBySec)
		SetState(0, "Idle")
	elseif not ShouldShow and not GoExplode then
		SetState(0, "Hiding")
	end
end

function ShowingExit()
	return
end

function IdleEnter()
	SetIsSleeping(false)

	ShouldShow = true

	SetIsDead(false)
	SetShowingCursor(1)

	TimestampToExplode = nil
	GoExplode = false
	IdleTime = 0

	_CScript.S058202966575216521117465023498570398425146325(this.MotionID, Vector4())
end

function IdleUpdate()
	MyMatrix = _FFILocalFuncs[78](this.MotionID)

	SetBotInfoNav(_CScript.S03770792633994897650922102349857039842514(), MyMatrix.T, 13, _CScript.S03770792633994897650922102349857039842514(), 0)

	if this.IntelSetting then
		local position = _FFILocalFuncs[79](this.MotionID)

		if this.IntelSetting.Offset then
			position = position + this.IntelSetting.Offset
		end

		local text = this.IntelSetting.Text or "Text unset"
		local color = this.IntelSetting.Color or Vector4(1, 1, 1, 1)
	end

	if IdleAnimId and IdleAnimDuration then
		local animTime = math.fmod(IdleTime * 300, IdleAnimDuration)

		_FFILocalFuncs[222](this.SceneMediaIndex, IdleAnimId, 0, animTime)
	end

	IdleTime = IdleTime + MyDT

	if GoExplode or TimestampToExplode and TimestampToExplode < _CScript.S06610442268839753174928102349857039842() then
		SetState(0, "PrepareExplosion")
	elseif this.MaxDistanceFromInitalPosition and this.MaxDistanceFromInitalPosition < (MyMatrix.T - this.Matrix.T):Norm() then
		SetState(0, "Hiding", {
			HidingToShow = true
		})
	elseif not ShouldShow then
		SetState(0, "Hiding")
	end
end

function IdleExit()
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Gpe_Explosive_Barrel_Idle")
end

function PrepareExplosionEnter()
	SetIsSleeping(false)

	ShouldShow = true
	StateTime = _CScript.S06610442268839753174928102349857039842()

	if this.ScoreOnDestroy then
		local score = _EngineFuncs[359](MAN_PLAYER_INFO, "AddScore", OwnerPeer, this.ScoreOnDestroy)

		if score then
			local pos = _FFILocalFuncs[79](this.MotionID)
			local color = Vector4(1, 1, 1, 1)

			_EngineFuncs[356](MAN_HOVER_UI, "AddHoverTutoUI", pos, "+" .. score, color, this.ScoreSize, this.ScoreDuration)
		end
	end

	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)
	SetIsDead(true)
end

function PrepareExplosionUpdate()
	local stateTime = _CScript.S06610442268839753174928102349857039842() - StateTime
	local stateCursor = stateTime / this.TimeToExplodeAfterDamage
	VisualScale = 1 + (_CScript.S0050096819043057966993260234985703(ScaleCrv, ScaleCrvIndex, stateCursor) - 0.5) * 2

	if not TimestampToExplode or TimestampToExplode < _CScript.S06610442268839753174928102349857039842() then
		SetState(0, "Explosion")
	end
end

function PrepareExplosionExit()
	_CScript.S059506694240800257508524023498570398425(this.MotionID, true)

	VisualScale = nil
end

function ExplosionEnter()
	SetIsSleeping(false)

	ShouldShow = false
	ShowingCursor = 0
	GoExplode = false

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		if this.SplitTargetTemplateName then
			local angleOffset = math.pi * 2 / this.SplitTargetsCount
			local myMatrix = _FFILocalFuncs[78](this.MotionID)

			for i = 1, this.SplitTargetsCount do
				local rotatedMatrix = myMatrix:Clone()
				rotatedMatrix = _FFILocalFuncs[153](rotatedMatrix, "I", angleOffset * (i - 1) + this.SplitTargetAngleOffset)
				local referentialMatrix = myMatrix:Clone()
				referentialMatrix.T = referentialMatrix.T + rotatedMatrix.J * this.SplitTargetPositionOffset

				InstanciateTemplateNet(this.World, SplitTargetPreloadedId, referentialMatrix)
			end
		else
			DoExplosion(_FFILocalFuncs[79](this.MotionID), 0.1, this.ExplosionRadius, this.ExplosionMinDamage, this.ExplosionMaxDamage, 1)
		end
	end

	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, false)

	if this.RespawnAfterExplosionCooldown then
		RespawnAfterExplosionCooldownEndTimestamp = _CScript.S06610442268839753174928102349857039842() + this.RespawnAfterExplosionCooldown * 1000
	end

	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)
end

function ExplosionUpdate()
	if RespawnAfterExplosionCooldownEndTimestamp and RespawnAfterExplosionCooldownEndTimestamp < _CScript.S06610442268839753174928102349857039842() then
		SetState(0, "Showing")
	end
end

function ExplosionExit()
	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, true)
	_CScript.S059506694240800257508524023498570398425(this.MotionID, true)

	GoExplode = false
	TimestampToExplode = nil
	OwnerPeer = nil
end
