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

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_EXPLOSIONS.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
dofile(".\\LUA\\AI\\LIB_FARPULSE.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
math.randomseed(_CScript.S09231836102136961342571202349857039())

MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local PulseColor = Vector4(1, 0.1, 0.1, 1)
local IsDestroyableOnDamage = false
local IsVisible = false
local IsInHand = false
local DisplayMyself = false
local ShotDetectMotion = nil
local CanDelete = false
local StateStartTimeStamp = nil

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function GetOwner()
	return Owner or NetProxy.Owner
end

function isInteractionPrio()
	return true
end

function DoAbsrobRebound()
	return true
end

function SetOwner(owner)
	Owner = owner or false

	if owner then
		setTeamColorFromPlayer(owner)
	end
end

function SetIsDestroyableOnDamage(value)
	IsDestroyableOnDamage = value
end

function SetPositionAndVelocity(position, velocity)
	_CScript.S06081242284398273149606002349857039842(this.MotionID, position)
	_CScript.S06021366987231127570825502349857039842514632(this.MotionID, velocity)
end

function PreloadAI(obj, onlyPreload)
	GrabCircle = MEDIA_Preload(".\\DATA\\Assets\\UI\\INTELS\\ICON_Load.png")
	PulseScene = MEDIA_Preload("./DATA/Assets/FX/NewSphere.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "].UNIC")

	PreloadExplosions()

	GrabMeFont = MEDIA_Preload(Font_ToString(FONTS.PlayerName))

	PreloadWeaponLib()

	NextTemplate = PreloadTemplate(this, obj.TemplateName, nil, "OnEquipmentSpawned")

	return MediasToPreload
end

function InitStates()
	SetStateNetMode()
	SetState_Wrapper("Main", "Idle")
end

function InitAI(object)
	this = object
	this.CCD = true
	this.MotionUseGraphicPivot = true
	this.HidePulseCircle = true

	LIB_Init()
	_FFILocalFuncs[75](this.MotionID, 1)
	_EngineFuncs[180](this.MotionID, true)
	InitStates()
	initTeamColor(this.TeamColorNodes)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_CScript.S079117637734994658582474023498570398425146(this.SceneMediaIndex)

	PulseObject = _EngineFuncs[272](PulseScene, "Sphere")
end

function UpdateAI()
	if not IsMaster() then
		DeadReconing()
	end

	LIB_Update()
	StateUpdate.Main()
	updateTeamColorIllum()
end

function UpdatePostMotion()
	DrawHelper()
	LIB_UpdatePostMotion()
	_EngineFuncs[286](this.SceneMediaIndex)
end

function OnReceiveDetectionResult(detectionResults, hasDetectedPlayer)
	if hasDetectedPlayer and IsInStates("Main", "Armed") then
		ExplodeDirectly()
	end
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandJustGrab(hand, playerLUA)
	NET_SetMasterPrio(10)

	IsInHand = true
	Hand = hand
	PlayerLUA = playerLUA

	SetOwner(_EngineFuncs[352](PlayerLUA, 24))
end

function OnHandGrabbed(hand, constraints, motionHand, playerLUA, tryingToGrab)
	NET_SetMasterPrio(10)

	if INPUT_IsButtonJustPressed(hand, 8) and IsInStates("Main", "Idle") then
		Arm()
	end
end

function OnHandUngrab(hand, constraints, motionHand)
	IsInHand = false
	Hand = nil
end

function OnReceiveData()
	if NetProxy.Owner ~= Owner then
		SetOwner(NetProxy.Owner)
	end
end

function OnSlotAttach(slot)
	Slot = slot
end

function OnEquipmentSpawned(sceneID, lua)
	CanDelete = true

	if IsMaster() then
		GRENADE_LogOut(PlayerLUA, "attachToSlot", Slot)
		_EngineFuncs[356](PlayerLUA, "attachToSlot", Slot, lua)
	end
end

function IdleEnter()
	SetIsDestroyableOnDamage(false)
end

function IdleUpdate()
	return
end

function IdleExit()
	return
end

function ArmedEnter(timestamp)
	StateStartTimeStamp = timestamp
	PreviousBeep = 0
	NextBeep = 1000

	if IsMaster() then
		_EngineFuncs[356](PlayerLUA, "detachFromSlot", this.MotionID)
	end

	SetIsDestroyableOnDamage(true)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Slingshot_Ammunition_Fx")
end

function ArmedUpdate()
	if IsMaster() then
		local timeElapsed = _CScript.S06610442268839753174928102349857039842() - StateStartTimeStamp
		local detectionRadius = _CScript.S026414473385570074520150023498(this.StartDetectionRadius, this.EndDetectionRadius, math.min(math.max(0, timeElapsed / this.DetectionRadiusGrowTime), 1))
		local myMat = _FFILocalFuncs[78](this.MotionID)

		LaunchArePlayersInDetectionRadius(myMat.T, detectionRadius, GetOwner())

		local ratio = math.min(math.max(0, timeElapsed / this.TimeBeforeExplode), 1)

		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Wea_Gen_WarningProgression", ratio * 100)

		if NextBeep < timeElapsed then
			PreviousBeep = NextBeep
			NextBeep = timeElapsed + (1 - ratio^0.5) * 800 + 200

			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Gen_WarningExplosion")
		end

		local fxRatio = math.min(math.max(0, (timeElapsed - PreviousBeep) / (NextBeep - PreviousBeep)), 1)
		local amp = 25 * fxRatio
		local alpha = 1 - fxRatio

		if amp > 1 then
			local mat = myMat:Clone()
			mat = mat * amp
			mat.T.w = 1

			_CScript.S08550122798525662615856702349857039842514(PulseScene, PulseObject, mat)

			local tone = TONEMAP_GetSoftStat() * 25

			_CScript.S0863045077501208287361270234985703984251(PulseScene, 0, Vector4(PulseColor.x, PulseColor.y, PulseColor.z, alpha * tone))
			AddFBXToScene(PulseScene)
		end

		alpha = (1 - alpha) * 0.2
		amp = amp * 0.025
		local color = PulseColor * alpha

		AddFBXToScene_Edge(this.SceneMediaIndex, amp, color, nil, 1)

		if this.TimeBeforeExplode < timeElapsed then
			LaunchExplode()
		end
	end
end

function UpdateDetections()
	if IsMaster() then
		local myMatrix = _FFILocalFuncs[78](this.MotionID)
		local myVelocity = _FFILocalFuncs[65](this.MotionID)
		local dir = myVelocity:Normalize(true)
		local speed = myVelocity:Norm()
		local dt = _CScript.S0920048163272665575829650234985703984() * 0.001
		local motionCollisionQuery = nil
		local replaceOnContactToExplode = false

		if speed <= 0 then
			motionCollisionQuery = _FFILocalFuncs[47](myMatrix.T, this.CollisionDetectionRadius, 1000, 4294967295.0, 1073741824)
		else
			motionCollisionQuery = _FFILocalFuncs[54](myMatrix.T, dir, speed * dt, this.CollisionDetectionRadius, 1000, 4294967295.0, 1073741824)
			replaceOnContactToExplode = true
		end

		local motionRayCastResults = _EngineFuncs[182]()[motionCollisionQuery]

		if motionRayCastResults ~= nil then
			local motionRayCastResultsNumber = #motionRayCastResults

			if motionRayCastResultsNumber > 0 then
				local hasOneTriggeringDetectionPosition, triggeringMotion = nil

				for _, motionCollisionReport in pairs(motionRayCastResults) do
					hasOneTriggeringDetectionPosition = motionCollisionReport.HitPoint + motionCollisionReport.Normal * 10

					for _, nonTriggeringMotionID in pairs(NonTriggeringMotionIDs) do
						if nonTriggeringMotionID == motionCollisionReport.MediaIndex then
							hasOneTriggeringDetectionPosition = nil

							break
						end
					end

					if hasOneTriggeringDetectionPosition then
						triggeringMotion = motionCollisionReport.MediaIndex

						break
					end
				end

				if hasOneTriggeringDetectionPosition then
					if replaceOnContactToExplode then
						_CScript.S06081242284398273149606002349857039842(this.MotionID, hasOneTriggeringDetectionPosition)
						_CScript.S06021366987231127570825502349857039842514632(this.MotionID, Vector4(0))
					end

					_EngineFuncs[349]("contact Explosion due to ", _FFILocalFuncs[80](triggeringMotion))
					ExplodeDirectly()
				end
			end
		end
	end
end

function ArmedExit()
	NextBeep = nil
	PreviousBeep = nil
end

function WaitBeforeExplodeEnter(timestamp)
	StateStartTimeStamp = timestamp

	SetIsDestroyableOnDamage(false)
end

function WaitBeforeExplodeUpdate()
	if IsMaster() then
		local timeElapsed = _CScript.S06610442268839753174928102349857039842() - StateStartTimeStamp

		if timeElapsed > 250 then
			SetState_Wrapper("Main", "Exploding", _CScript.S06610442268839753174928102349857039842())
		end
	end
end

function ExplodingEnter()
	SetIsDestroyableOnDamage(false)
	Hide()

	if IsMaster() then
		local infosForDamages = {}

		if NetProxy.PositionOfActivation then
			infosForDamages.PositionOfShot = NetProxy.PositionOfActivation
		end

		local grenadeMat = _FFILocalFuncs[78](this.MotionID)

		DoFireworkExplosion(grenadeMat, this.CenterExplosionRadius, this.ExplosionRadius, this.MinDmg, this.MaxDmg, this.DmgPow, nil, nil, infosForDamages)
		InstanciateTemplateNet(this.World, NextTemplate, grenadeMat)
	end
end

function ExplodingUpdate()
	if CanDelete then
		GRENADE_LogOut(" destroyed itself(explosion)")
		_EngineFuncs[359](this.World, "WORLD_AI_RegisterDestroy", this.SceneId)
	end
end

function LaunchExplode()
	SetState_Wrapper("Main", "WaitBeforeExplode", _CScript.S06610442268839753174928102349857039842())
end

function ExplodeDirectly()
	SetState_Wrapper("Main", "Exploding", _CScript.S06610442268839753174928102349857039842())
end

function Arm()
	SetState_Wrapper("Main", "Armed", _CScript.S06610442268839753174928102349857039842())
end

function Defuse()
	SetState_Wrapper("Main", "Idle")
	SetOwner(nil)
end

function Hide()
	NET_HideMe(true)
	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)
end

function Show()
	NET_HideMe(false)
	_CScript.S059506694240800257508524023498570398425(this.MotionID, true)
end

function OnDamage(damageInfos, isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "OnDamage", PrepareDamageForNet(damageInfos), true)
	end

	GRENADE_LogOut("Grenade took damage: ", damageInfos)

	if IsDestroyableOnDamage and IsMaster() then
		SetOwner(damageInfos.Owner)
		ExplodeDirectly()
	end
end

function SetState_Wrapper(...)
	GRENADE_LogOut(...)
	SetState(...)
end

function GRENADE_LogOut(...)
	local logOutText = "[GRENADE] lua: " .. tostring(_CScript.S03770792633994897650922102349857039842514()) .. " - "
	local args = {
		...
	}

	for key, value in pairs(args) do
		logOutText = logOutText .. " " .. tostring(value)
	end

	_EngineFuncs[345](1, "[GRENADE] (", _CScript.S03770792633994897650922102349857039842514(), ") ", ...)
end

function AddHelper(text)
	local currentAlpha = Helper and Helper.currentAlpha or 0
	Helper = {
		TargetAlpha = 1,
		CurrentAlpha = currentAlpha,
		Text = text
	}
end

function RemoveHelper(isInstantaneous)
	if Helper then
		if isInstantaneous then
			Helper = nil
		else
			Helper.TargetAlpha = 0
		end
	end
end

local function GetDistFromCamera(pos)
	local cam = _EngineFuncs[352](this.World, 10)

	return (cam.T - pos):Norm()
end

function DrawHelper()
	if Helper then
		local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local s = 0.8^dtfactor
		Helper.CurrentAlpha = Helper.CurrentAlpha * s + Helper.TargetAlpha * (1 - s)
		local pos = _EngineFuncs[285](this.SceneMediaIndex, this.Object).T
		pos.w = 2
		local alpha = Helper.CurrentAlpha
		local s = math.sin(_CScript.S09231836102136961342571202349857039() * 1 * math.pi / 1000)
		alpha = alpha * (math.abs(s) * 0.5 + 0.5)
		local color = Vector4(1, 1, 1, alpha)

		Draw2DText(pos, Helper.Text, color, false, Vector4(0, 60, 0, 0), GrabMeFont)
	end
end
