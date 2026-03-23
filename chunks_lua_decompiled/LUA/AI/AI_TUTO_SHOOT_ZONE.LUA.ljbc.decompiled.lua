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

dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_EASING.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")

MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
local CustomShader = _EngineFuncs[292]([[
	float4 R;

	float4 camPos;
	if (input.InstanceID & 1) camPos = cameraTRight;  
	else camPos = cameraTLeft;
	float3 Eye = normalize(WorldPos-camPos.xyz);
	float incidence = abs(dot(PosNormale,Eye.xyz));
	float distAtt = saturate(ScreenPos.z / 2000);
	R.xyz = pow(1-incidence,1) * (0.1 + distAtt * 0.3) * FBX_vector0.xyz;

	R.a = 0;
	RETURN(R);
]])
TargetsList = {}
DeathTargetCounter = 0
OwnerPlayerLua = nil
OwnerPeerId = nil
IsCompleted = false
SphereMeshMediaIndex = nil
TriggerRadiusToFbxScale = nil
ArrowMeshMediaIndex = nil
ShowingCursor = 0
ScaleFactor = 1
IsMapLoaded = false
ShouldShow = false
ShouldEnable = false
IsDead = false
EnabledTime = nil
SphereWaveCursor = 0
IsSphereWaveEnabled = false

function PreloadAI(object)
	MAN_HOVER_UI = MEDIA_Preload(".\\LUA\\AI\\MAN_HOVER_UI.LUA")
	CAMERA = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")

	if object.UseSphereWave then
		SphereMeshMediaIndex = _CScript.S04260337395015127791801002349857("1 4 2 [ShootZone" .. _CScript.S03770792633994897650922102349857039842514() .. "] MODEL")
	end

	if object.ArrowFbxData then
		ArrowMeshMediaIndex = _CScript.S04260337395015127791801002349857(object.ArrowFbxData .. "[ShootZoneArrow" .. _CScript.S03770792633994897650922102349857039842514() .. "] UNIC")
	end

	return MediasToPreload
end

function SetOnPlayerEnterCallback(luaIndex, functionName)
	OnPlayerEnterCallbackLuaIndex = luaIndex
	OnPlayerEnterCallbackFunctionName = functionName
end

function TryToCallOnPlayerEnterCallback()
	if OnPlayerEnterCallbackLuaIndex and OnPlayerEnterCallbackFunctionName then
		_EngineFuncs[356](OnPlayerEnterCallbackLuaIndex, OnPlayerEnterCallbackFunctionName, _CScript.S03770792633994897650922102349857039842514())
	end
end

function OnTriggerEnter(motionList, luaList)
	local isLocalPlayer = false
	local playerLua = _EngineFuncs[352](this.World, 44)

	if playerLua and _EngineFuncs[352](playerLua, 17) then
		for _, lua in ipairs(luaList) do
			if lua == playerLua then
				isLocalPlayer = true

				break
			end
		end
	end

	if isLocalPlayer and IsInStates(0, "Idle", "Disabling") then
		OwnerPlayerLua = playerLua
		OwnerPeerId = _EngineFuncs[357](playerLua, "this", "MasterPeerID")

		if this.ScoreOnEnabled then
			_EngineFuncs[359](MAN_PLAYER_INFO, "AddScore", OwnerPeerId, this.ScoreOnEnabled)
		end

		TryToCallOnPlayerEnterCallback()
		SetState(0, "Enabling")
	end
end

function OnTriggerExit(motionList, luaList)
	return
end

function OnTargetLinked(lua)
	local motionID = LUA_GetMotionID(lua)
	local initMatrix = _EngineFuncs[357](lua, "this", "Matrix")

	table.insert(TargetsList, {
		Lua = lua,
		MotionID = motionID,
		InitMatrix = initMatrix
	})
	RegisterDeathCB(lua, "OnTargetDeath")
end

function OnTargetDeath(whoLua)
	DeathTargetCounter = DeathTargetCounter + 1

	if DeathTargetCounter == #TargetsList then
		IsCompleted = true

		if this.ScoreOnCompleted then
			_EngineFuncs[359](MAN_PLAYER_INFO, "AddScore", OwnerPeerId, this.ScoreOnCompleted)

			local mat = _EngineFuncs[352](CAMERA, 1)

			if mat then
				local pos = mat.T:Clone()
				pos = pos - mat.K * 3000
				pos = pos + mat.J * 300
				pos.w = 1

				_EngineFuncs[356](MAN_HOVER_UI, "AddHoverTutoUI", pos, "+ " .. this.ScoreOnCompleted, this.ScoreColorCompleted, this.ScoreScale, this.ScoreDuration, this.ScoreDelayCompleted)
			end

			_CScript.S089911207579056319704596023498570(this.SndID, "Play_VO_TutoBoot_Wave_Completed")
		end

		if this.ScoreMultiplicatorToAddOnCompleted then
			_EngineFuncs[356](MAN_PLAYER_INFO, "AddScoreMultiplicator", OwnerPeerId, this.ScoreMultiplicatorToAddOnCompleted)
		end

		if this.TimeToAddOnCompleted then
			_EngineFuncs[356](MAN_GAME, "TimerAddTime", this.TimeToAddOnCompleted * 1000)

			local mat = _EngineFuncs[352](CAMERA, 1)

			if mat then
				local pos = mat.T:Clone()
				pos = pos - mat.K * 3000
				pos.w = 1
				local text = "+ " .. string.gsub(LOC("PICKUP_CountdownSec"), "#X", this.TimeToAddOnCompleted)

				_EngineFuncs[356](MAN_HOVER_UI, "AddHoverTutoUI", pos, text, this.TimeColorCompleted, this.TimeScale, this.TimeDuration, this.TimeDelayCompleted)
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_TimeBonus")
			end
		end

		SetIsDead(true)
		Hide()
	end
end

function OnShow()
	if not IsGameFinished then
		Show()
	end
end

function OnHide()
	Hide()
end

function Show(instant)
	if IsMapLoaded and (IsInStates(0, "Hidden", "Hiding") or GetState(0) == nil) then
		if instant then
			SetState(0, "Idle")
		else
			SetState(0, "Showing")
		end
	end

	ShouldShow = true
end

function Hide(instant)
	if IsMapLoaded and (IsInStates(0, "Idle", "Showing", "Enabled", "Enabling", "Disabling") or GetState(0) == nil) then
		if instant then
			SetState(0, "Hidden")
		else
			SetState(0, "Hiding")
		end
	end

	ShouldShow = false
end

function InitAI(object)
	this = object
	this.TriggerRadius = this.TriggerRadius or 500
	this.MaxEnabledDuration = this.MaxEnabledDuration
	this.ShowingDuration = this.ShowingDuration or 0.5
	this.HidingDuration = this.HidingDuration or 0.5
	this.UseSphereWave = this.UseSphereWave
	this.SphereWaveMaxRadius = 1000
	this.SphereWaveExtendDuration = 1
	this.SphereWaveColorMin = this.SphereWaveColorMin or Vector4(1, 1, 1, 1)
	this.SphereWaveColorMax = this.SphereWaveColorMax or Vector4(1, 1, 1, 1)
	this.TimeToAddOnCompleted = this.TimeToAddOnCompleted
	this.ScoreMultiplicatorToAddOnCompleted = this.ScoreMultiplicatorToAddOnCompleted
	this.ScoreOnCompleted = this.ScoreOnCompleted
	this.ScoreScale = this.ScoreScale or 2
	this.ScoreDuration = this.ScoreDuration or 1000
	this.TimeScale = this.TimeScale or 2
	this.TimeDuration = this.TimeDuration or 1000
	this.ScoreColorCompleted = this.ScoreColorCompleted or Vector4(1, 1, 1, 1)
	this.TimeColorCompleted = this.TimeColorCompleted or Vector4(0, 1, 0, 1)
	this.ScoreDelayCompleted = this.ScoreDelayCompleted or 0
	this.TimeDelayCompleted = this.TimeDelayCompleted or 0

	AddInput("Target", OnTargetLinked, "reference")
	AddInput("Show", OnShow)
	AddInput("Hide", OnHide)
	AddOutput("Me", "reference")
	AddOutput("OnCompleted")
	AddOutput("OnFailed")

	this.SndID = _CScript.S089407029592557573503077023498570398("ShootZone:" .. _CScript.S03770792633994897650922102349857039842514())

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.I)

	this.MotionID = _EngineFuncs[178](this.Matrix, false, OnTriggerEnter, OnTriggerExit)

	_CScript.S0637145848623933151587270234985703984251463(this.MotionID, Vector4(), this.TriggerRadius)
	_CScript.S059506694240800257508524023498570398425(this.MotionID, true)

	if SphereMeshMediaIndex then
		_FFILocalFuncs[105](SphereMeshMediaIndex, 0, 2)
		_CScript.S08620667089072943714790102349857039842514632527(SphereMeshMediaIndex, 0, CustomShader, Shader_Transp)
		_FFILocalFuncs[91](SphereMeshMediaIndex)
		_CScript.S079415460045239319249421023498570398425146(SphereMeshMediaIndex, true)
		_EngineFuncs[286](SphereMeshMediaIndex, this.Matrix * this.TriggerRadius)
		_CScript.S0863045077501208287361270234985703984251(SphereMeshMediaIndex, 0, this.SphereWaveColorMin * TONEMAP_GetFixedStat())
	end

	if this.SceneMediaIndex then
		local fbxRadius = 325
		TriggerRadiusToFbxScale = this.TriggerRadius / fbxRadius

		_EngineFuncs[286](this.SceneMediaIndex, this.Matrix * TriggerRadiusToFbxScale)
		_CScript.S079117637734994658582474023498570398425146(this.SceneMediaIndex)
		_FFILocalFuncs[103](this.SceneMediaIndex, this.Object, true)

		if this.SphereFbxFalloffIntensity then
			_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 2, Vector4(this.SphereFbxFalloffIntensity, 0, 0, 0))
		end

		if this.SphereFbxFalloffThickness then
			_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 3, Vector4(2 + this.SphereFbxFalloffThickness, 0, 0, 0))
		end
	end

	if ArrowMeshMediaIndex then
		local fbxRadius = 325
		TriggerRadiusToFbxScale = this.TriggerRadius / fbxRadius

		_EngineFuncs[286](ArrowMeshMediaIndex, this.Matrix * TriggerRadiusToFbxScale)
	end

	NetProxy = {}

	LIB_Init()

	ShouldShow = this.IsVisibleByDefault

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](195, "OnGameFinished")
	OnLuaEnd(function ()
		_CScript.S089514360032763546075073023498570398(this.SndID)
		_CScript.S0519022455702650213672750234985703984(this.MotionID)

		if this.UseObjectiveIntel then
			_EngineFuncs[359](MAN_INTEL, "UnregisterObjective", _CScript.S03770792633994897650922102349857039842514())
		end

		if SphereMeshMediaIndex then
			_EngineFuncs[296](SphereMeshMediaIndex)
		end

		if ArrowMeshMediaIndex then
			_EngineFuncs[296](ArrowMeshMediaIndex)
		end
	end)
end

function OnGameFinished()
	IsGameFinished = true

	if this.UseSphereWave then
		Hide()
	end
end

function OnMapLoaded()
	IsMapLoaded = true

	if ShouldShow then
		Show(true)
	else
		Hide(true)
	end
end

function GetIsCompleted()
	return IsCompleted
end

function UpdateAI()
	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	LIB_Update()

	if GetState(0) then
		StateUpdate[0]()
	end

	if not IsInStates(0, "Hidden") then
		if IsSphereWaveEnabled then
			AddFBXToScene(SphereMeshMediaIndex)
		end

		if ArrowMeshMediaIndex and IsInStates(0, "Showing", "Idle") then
			local cameraMatrix = _EngineFuncs[352](this.World, 10)
			local lookDir = cameraMatrix.T - this.Matrix.T
			local lookAtMatrix = _FFILocalFuncs[145](lookDir, Vector4(0, 0, 1), this.Matrix.T)
			local currentMatrix = _EngineFuncs[285](ArrowMeshMediaIndex, 0)
			local currentScale = _FFILocalFuncs[119](currentMatrix)
			lookAtMatrix = _FFILocalFuncs[153](lookAtMatrix, "K", -math.pi * 0.5)
			lookAtMatrix = _FFILocalFuncs[120](lookAtMatrix, currentScale)

			_EngineFuncs[286](ArrowMeshMediaIndex, lookAtMatrix)
			AddFBXToScene(ArrowMeshMediaIndex)
		end
	end
end

function OnReceiveData(ObjectID, SentTime)
	ShouldShow = NetProxy.ShouldShow
	ShouldEnable = NetProxy.ShouldEnable
end

function OnSendData()
	NetProxy.ShouldShow = ShouldShow
	NetProxy.ShouldEnable = ShouldEnable
end

function DrawEditor()
	return
end

function SetShowingCursor(showingCursor)
	if showingCursor ~= ShowingCursor then
		ScaleFactor = EaseOutBack(showingCursor, 0.01, 1, 1)

		if this.SceneMediaIndex then
			if showingCursor > 0 then
				if ShowingCursor <= 0 then
					_FFILocalFuncs[103](this.SceneMediaIndex, this.Object, false)
				end

				_EngineFuncs[286](this.SceneMediaIndex, this.Matrix * TriggerRadiusToFbxScale * ScaleFactor)
			elseif showingCursor <= 0 and ShowingCursor > 0 then
				_FFILocalFuncs[103](this.SceneMediaIndex, this.Object, true)
			end
		end

		if ArrowMeshMediaIndex then
			local matrix = _EngineFuncs[285](ArrowMeshMediaIndex, 0)
			matrix = _FFILocalFuncs[120](matrix, Vector4(1, 1, 1) * TriggerRadiusToFbxScale * ScaleFactor)

			_EngineFuncs[286](ArrowMeshMediaIndex, matrix)
		end

		ShowingCursor = showingCursor
	end
end

function IsPlayerInZone(radius)
	local playerLua = OwnerPlayerLua

	if playerLua then
		local playerMotionID = LUA_GetMotionID(playerLua)

		if playerMotionID then
			local sqrDist = (_FFILocalFuncs[79](playerMotionID) - this.Matrix.T):SqrNorm()

			if sqrDist < radius * radius then
				return true
			end
		end
	end

	return false
end

function SetIsDead(isDead)
	if IsDead ~= isDead then
		if isDead then
			CallDeathCB(true)

			if IsCompleted then
				CallOutput("OnCompleted")
			else
				CallOutput("OnFailed")
			end
		end

		IsDead = isDead
	end
end

function StartSphereWave()
	IsSphereWaveEnabled = true
	SphereWaveScaleFactor = 0.01

	SetSphereWaveCursor(0)
end

function UpdateSphereWave(dt, isIntro)
	if IsSphereWaveEnabled then
		if isIntro then
			if SphereWaveScaleFactor <= ScaleFactor then
				SphereWaveScaleFactor = ScaleFactor
			else
				isIntro = false
			end
		end

		local newCursor = 1

		if isIntro then
			newCursor = 0
		elseif this.SphereWaveExtendDuration > 0 then
			newCursor = SphereWaveCursor + dt / this.SphereWaveExtendDuration
		end

		if newCursor < 1 then
			SetSphereWaveCursor(newCursor)
		else
			SetSphereWaveCursor(1)
			StopSphereWave()
		end
	end
end

function StopSphereWave()
	IsSphereWaveEnabled = false
end

function SetSphereWaveCursor(cursor)
	local radius = EaseOutCubic(cursor, this.TriggerRadius, this.SphereWaveMaxRadius - this.TriggerRadius, 1)

	_EngineFuncs[286](SphereMeshMediaIndex, this.Matrix * radius * SphereWaveScaleFactor)

	local color = EaseInQuart(cursor, this.SphereWaveColorMin, this.SphereWaveColorMax - this.SphereWaveColorMin, 1)

	_CScript.S0863045077501208287361270234985703984251(SphereMeshMediaIndex, 0, color * TONEMAP_GetFixedStat())

	SphereWaveCursor = cursor
end

function HiddenEnter()
	ShouldShow = false
	ShouldEnable = false

	SetShowingCursor(0)
	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)
end

function HiddenUpdate()
	if ShouldShow then
		SetState(0, "Showing")
	end
end

function HiddenExit()
	_CScript.S059506694240800257508524023498570398425(this.MotionID, true)
end

function ShowingEnter()
	ShouldShow = true
	ShouldEnable = false

	SetIsDead(false)

	DeathTargetCounter = 0

	if this.UseSphereWave then
		StartSphereWave()
	end
end

function ShowingUpdate()
	local showingDone = false

	if this.ShowingDuration > 0 then
		SetShowingCursor(math.min(ShowingCursor + CurrentDT / this.ShowingDuration, 1))

		showingDone = ShowingCursor >= 1
	else
		showingDone = true
	end

	UpdateSphereWave(CurrentDT, true)

	if showingDone then
		if this.IsEnabledOnShow then
			SetState(0, "Enabling")
		else
			SetState(0, "Idle")
		end
	elseif not ShouldShow then
		SetState(0, "Hiding")
	end
end

function ShowingExit()
	return
end

function HidingEnter()
	ShouldShow = false
	ShouldEnable = false

	for _, v in pairs(TargetsList) do
		_EngineFuncs[356](v.Lua, "Hide", false, this.Matrix)
	end
end

function HidingUpdate()
	local hidingDone = false

	if this.HidingDuration > 0 then
		SetShowingCursor(math.max(ShowingCursor - CurrentDT / this.HidingDuration, 0))

		hidingDone = ShowingCursor <= 0
	else
		hidingDone = true
	end

	if hidingDone then
		SetIsDead(true)
		SetState(0, "Hidden")
	elseif ShouldShow then
		SetState(0, "Showing")
	end
end

function HidingExit()
	return
end

function IdleEnter()
	ShouldShow = true
	ShouldEnable = false

	SetShowingCursor(1)

	if this.UseObjectiveIntel then
		_EngineFuncs[359](MAN_INTEL, "RegisterObjective", _CScript.S03770792633994897650922102349857039842514(), this.EditorMediaIndex, 0, 2, Vector4())
	end
end

function IdleUpdate()
	UpdateSphereWave(CurrentDT)

	if not ShouldShow then
		SetState(0, "Hiding")
	end
end

function IdleExit()
	StopSphereWave()

	if this.UseObjectiveIntel then
		_EngineFuncs[359](MAN_INTEL, "UnregisterObjective", _CScript.S03770792633994897650922102349857039842514())
	end
end

function EnablingEnter()
	ShouldShow = true
	ShouldEnable = true

	for _, v in pairs(TargetsList) do
		_EngineFuncs[356](v.Lua, "Show", false, this.Matrix)
	end

	if this.SceneMediaIndex then
		_FFILocalFuncs[103](this.SceneMediaIndex, this.Object, true)
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_TargetSpawn")
end

function EnablingUpdate()
	SetState(0, "Enabled")
end

function EnablingExit()
	return
end

function EnabledEnter()
	ShouldShow = true
	ShouldEnable = true
	EnabledTime = 0
end

function EnabledUpdate()
	EnabledTime = EnabledTime + CurrentDT

	if this.MaxEnabledDuration and this.MaxEnabledDuration <= EnabledTime then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_Target_TimeOver")
		SetState(0, "Hiding")
	end
end

function EnabledExit()
	EnabledTime = nil
end

function DisablingEnter()
	ShouldShow = true
	ShouldEnable = false

	for _, v in pairs(TargetsList) do
		_EngineFuncs[356](v.Lua, "Hide", false, this.Matrix)
	end
end

function DisablingUpdate()
	SetState(0, "Idle")
end

function DisablingExit()
	return
end
