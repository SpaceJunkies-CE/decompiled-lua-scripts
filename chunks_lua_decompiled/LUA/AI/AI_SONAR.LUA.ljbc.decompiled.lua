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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_FX.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_COOLDOWN.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")
dofile(".\\LUA\\AI\\LIB_SIMPLEANIM.LUA")
dofile(".\\LUA\\AI\\LIB_SCREEN.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")

local PulseDelay, PulseStartMatrix = nil
MANHUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_DETECTION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DETECTION.LUA")

local function GetMyMatrix()
	return _EngineFuncs[285](this.SceneMediaIndex, this.Object)
end

function OnEquipmentPulseEnter(params)
	PulseStartMatrix = GetMyMatrix():Clone()
	PulseStartMatrix = _FFILocalFuncs[120](PulseStartMatrix, _FFILocalFuncs[203]())

	if params and params.PulseStartMatrix then
		PulseStartMatrix = params.PulseStartMatrix
	end

	if this.NetID and _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[156](-1, this.NetID, "EQUIPMENT_ForceActivate", {
			PulseStartMatrix = PulseStartMatrix
		})
	end

	_CScript.S089911207579056319704596023498570(this.SndID, _CScript.S06640856874094908125333102349857039842(this.NetID) and "Play_Wea_Sonar_Activation" or "Play_Wea_Sonar_Activation_3d")

	PulseDelay = PulseLifetime

	if not ScanColor then
		local teamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", GetOwner())
		ScanColor = teamMedia.ScanColor
	end

	AddScanFX(PulseStartMatrix.T, PulseCurveMediaIndex, this.PulseCurveName, PulseLifetime, PulseRadius, _CScript.S06640856874094908125333102349857039842(this.NetID), ScanColor, PulseStartMatrix.J, this.PulseHalfFov)
end

function OnEquipmentPulseUpdate()
	return PulseLifetime - PulseDelay < 100
end

function OnEquipmentPulseExit()
	return
end

function PreloadAI(object)
	this = object
	PulseCurveMediaIndex = MEDIA_Preload(this.PulseCurvePath)

	PreloadWeaponLib()
	PreloadScreen()

	return MediasToPreload
end

function InitAI(object)
	this = object
	this.PulseHalfFov = this.PulseHalfFov

	LIB_Init()
	InitEquipmentLib()
	initTeamColor(this.TeamColorNodes or {})
	InitPercentageScreen(100, 1, 100)
	_EngineFuncs[180](this.MotionID, true)

	PulseDelay = 0

	EQUIPMENT_Setup(OnEquipmentPulseEnter, OnEquipmentPulseUpdate, OnEquipmentPulseExit, this.CooldownTimer)
	SANIM_SetupAnimSetting("Idle", "Activating", false, 0.25)
	SANIM_SetupAnimSetting("Active", "Activating", true, 0.15)
	SANIM_SetupAnimSetting("IdleLoop", "IdleLoop")

	PulseCurveIDX = _CScript.S0051030082172959935313410234985703(PulseCurveMediaIndex, this.PulseCurveName)
	PulseCurveScale = _FFILocalFuncs[18](PulseCurveMediaIndex, PulseCurveIDX)
	PulseLifetime = this.PulseLifetime
	PulseRadius = this.PulseRadius

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
end

function AmIEmptyOfAmmo()
	return false
end

function UpdateAI()
	local lastDt = _CScript.S0920048163272665575829650234985703984()
	local isNetMaster = not this.NetID or _CScript.S06640856874094908125333102349857039842(this.NetID)

	if not isNetMaster then
		DeadReconing()
	end

	LIB_Update()
	UpdateEquipmentLib()
	updateTeamColorIllum()

	local cooldownRatio = 1

	if CurrentState.Main == "Cooldown" then
		cooldownRatio = COOLDOWN_GetElapsedRatio()
	elseif CurrentState.Main == "Active" then
		cooldownRatio = 0
	end

	if EQUIPMENT_GetState() == "Idle" and SANIM_GetCurrentAnim(0) == nil then
		SANIM_PlayAnimSetting(0, "IdleLoop")
	elseif EQUIPMENT_GetState() == "Cooldown" then
		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Wea_Sonar_Loading", cooldownRatio * 100)
	end

	SetWantedCircleRatio(cooldownRatio)
	SetWantedLoadedAmmo(cooldownRatio * 100)
	UpdateScreen()
	ImpactAnalysis()

	if PulseDelay > 0 then
		local pulseRadiusThisFrame = PulseRadius * _CScript.S0050096819043057966993260234985703(PulseCurveMediaIndex, PulseCurveIDX, math.max(1 - PulseDelay / PulseLifetime, 0))

		if isNetMaster and pulseRadiusThisFrame > 0 then
			_EngineFuncs[356](MAN_DETECTION, "TickSonarDetection", PulseStartMatrix.T, pulseRadiusThisFrame, this.PulseThickness, PulseStartMatrix.J, this.PulseHalfFov)
		end

		PulseDelay = math.max(PulseDelay - _CScript.S0920048163272665575829650234985703984(), 0)
		local playerMat = _EngineFuncs[352](this.World, 4) or Matrix()

		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Sonar_Distance_Player", ((playerMat.T - PulseStartMatrix.T):Norm() - pulseRadiusThisFrame) * 0.01)

		if PulseDelay <= 0 and not _CScript.S06640856874094908125333102349857039842(this.NetID) then
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Sonar_Activation_3d")
		end
	end
end

function UpdatePostMotion()
	MyMatrix = GetMyMatrix()

	_CScript.S09070326096332005113306202349857039842514(this.SndID, MyMatrix.T, MyMatrix.I)
	LIB_UpdatePostMotion()
	_EngineFuncs[286](this.SceneMediaIndex)
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnSlotAttach(slot, playerLua)
	SetOwnerLua(playerLua)
end

function OnHandJustGrab(hand, playerLUA)
	SetOwnerLua(playerLUA)

	NetProxy.IsGrabbed = true

	setTeamColorFromPlayer(GetOwner())
	switchTeamColorIllum(true)
	ToggleScreen(true)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Sonar_Grab")
end

function OnHandGrabbed(hand, _, _, playerID, tryingtograb, trigpos, inputParams)
	NET_SetMasterPrio(10)

	if INPUT_IsButtonJustPressed(hand, 8, inputParams) then
		local success = EQUIPMENT_TryToActive()

		if not success then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Sonar_Unavailable")
			LBW_LaunchShakeHand(hand)
		end
	end
end

function OnHandUngrab(hand, constraint, motionHand)
	NetProxy.IsGrabbed = false

	switchTeamColorIllum(false)
	ToggleScreen(false)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Sonar_Release")
end

function OnDisablingChanged(disabled)
	switchTeamColorIllum(not disabled)
end

local CooldownTimer, EnterEffectCallback, UpdateEffectCallback, OwnerLua, OwnerNetID, OwnerPlayerID = nil

function GetOwner()
	return OwnerPlayerID
end

function IsGrabbed()
	return NetProxy.IsGrabbed
end

function SetOwnerLua(ownerLua)
	if OwnerLua ~= ownerLua then
		if OwnerLua then
			OwnerLua = nil
			OwnerNetID = nil
			OwnerPlayerID = nil
			NetProxy.GrabBy = nil
		end

		if ownerLua then
			OwnerLua = ownerLua
			OwnerNetID = LUA_GetNetID(ownerLua)
			OwnerPlayerID = _EngineFuncs[352](ownerLua, 24)
			NetProxy.GrabBy = OwnerNetID
		end
	end
end

function EQUIPMENT_Setup(enterCallback, updateCallback, exitCallback, cooldownDelay)
	EnterEffectCallback = enterCallback
	UpdateEffectCallback = updateCallback
	ExitEffectCallback = exitCallback
	CooldownTimer = cooldownDelay
end

function EQUIPMENT_GetState()
	return CurrentState.Main
end

function EQUIPMENT_ForceActivate(params)
	if not _CScript.S06640856874094908125333102349857039842(this.NetID) then
		SetState("Main", "Active", params)
	end
end

function EQUIPMENT_TryToActive()
	if CurrentState.Main == "Idle" then
		SetState("Main", "Active")

		return true
	end

	return false
end

function OffEnter()
	return
end

function OffUpdate()
	if NetProxy.GrabBy ~= nil and not DISABLINGWP_IsDisabled() then
		if COOLDOWN_IsInCooldown() then
			SetState("Main", "Cooldown")
		else
			SetState("Main", "Idle")
		end
	end
end

function IdleEnter()
	SANIM_PlayAnimSetting(0, "Idle")
end

function IdleExit()
	return
end

function IdleUpdate()
	if NetProxy.GrabBy == nil or DISABLINGWP_IsDisabled() then
		SetState("Main", "Off")
	end
end

function ActiveEnter(params)
	SANIM_PlayAnimSetting(0, "Active")

	if EnterEffectCallback then
		EnterEffectCallback(params)
	end

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[356](MANHUD, "NotifyEquipmentActivated", _CScript.S04490185084381500306389702349857039(), true)
	end
end

function ActiveExit()
	if ExitEffectCallback then
		ExitEffectCallback()
	end

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[356](MANHUD, "NotifyEquipmentActivated", _CScript.S04490185084381500306389702349857039(), false)
	end
end

function ActiveUpdate()
	if not UpdateEffectCallback or UpdateEffectCallback() == false then
		COOLDOWN_Start(CooldownTimer or 0)
	end

	if COOLDOWN_IsInCooldown() then
		SetState("Main", "Cooldown")
	end
end

function CooldownEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Sonar_Loading")
end

function CooldownExit()
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Sonar_Loading")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Sonar_Loading_End")

	if NetProxy.IsGrabbed then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Sonar_Available")
	end
end

function CooldownUpdate()
	if not COOLDOWN_IsInCooldown() then
		if NetProxy.GrabBy == nil or DISABLINGWP_IsDisabled() then
			SetState("Main", "Off")
		else
			SetState("Main", "Idle")
		end
	end
end

function InitEquipmentLib()
	SetState("Main", "Off")
end

function UpdateEquipmentLib()
	if NetProxy and NetProxy.GrabBy ~= OwnerNetID then
		if NetProxy.GrabBy then
			local ownerLua = _EngineFuncs[162](NetProxy.GrabBy)

			if ownerLua then
				SetOwnerLua(ownerLua)
			end
		else
			SetOwnerLua(nil)
		end
	end

	StateUpdate.Main()
end
