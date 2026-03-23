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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_COOLDOWN.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")
dofile(".\\LUA\\AI\\LIB_SCREEN.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_ANIMATION.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")

local CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
local ContainedLife, ScreenObj, ScreenObjDummy, TickTimer, Timer = nil
local AlreadyRefilledPlayer = false
local Hand, PlayerLua, LoadDuration = nil

function AmIEmptyOfAmmo()
	return false
end

function GetOwner()
	return NetProxy.GrabBy
end

function PreloadAI(object)
	PreloadWeaponLib()
	PreloadScreen()

	MedkitScreenFBX = MEDIA_Preload("2 2 1 [MEDKIT_SCREEN" .. _CScript.S03770792633994897650922102349857039842514() .. "] MODEL")

	return MediasToPreload
end

function InitAI(object)
	this = object

	LIB_Init()

	ContainedLife = this.MaxContainedLife

	InitFlatPercentageScreen(ContainedLife, 0.33, ContainedLife)
	InitStates()

	ScreenObj = _EngineFuncs[272](this.SceneMediaIndex, "Plane001")
	ScreenObjDummy = _EngineFuncs[272](this.SceneMediaIndex, "ScreenIntitPos")

	ANIM_Set(0)
	ANIM_SetRatio(0)
	ANIM_SetSpeedFactor(0)
	initTeamColor(this.TeamColorNodes)
	_EngineFuncs[180](this.MotionID, true)
	_CScript.S079117637734994658582474023498570398425146(this.SceneMediaIndex)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")

	LoadDuration = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, 1)
end

function InitStates()
	SetStateNetMode("UpdateAI")
	SetBottleState("Idle")
end

function UpdateAI()
	if not IsMaster() then
		DeadReconing()
	end

	ImpactAnalysis()
	LIB_Update()
	UpdateState("UpdateAI")
	UpdateNetProxy()
	UpdateScreen()
	updateTeamColorIllum()
end

function UpdatePostMotion()
	UpdateState("PostMotion")
	LIB_UpdatePostMotion()
	ANIM_Update()
	ShakeHandUpdate()
	UpdateScreenMat()
end

function UpdateScreenMat()
	if NetProxy.LastUser and PID_IsRealLocalPlayer(NetProxy.LastUser) then
		local mat = _FFILocalFuncs[78](this.MotionID)
		local camera = _EngineFuncs[352](CAMERALUA, 0)
		local matCam = camera.HeadtoCameraMat * camera.CameraMat
		local baseScreenMat = _EngineFuncs[285](this.SceneMediaIndex, ScreenObjDummy)
		local frontDir = (matCam.T - baseScreenMat.T):Normalize()
		frontDir = frontDir - frontDir * baseScreenMat.J * baseScreenMat.J
		local newMat = _FFILocalFuncs[145](baseScreenMat.J, frontDir, baseScreenMat.T)
		local scale = baseScreenMat.I:Norm()
		newMat.I = newMat.I * scale
		newMat.J = newMat.J * scale
		newMat.K = newMat.K * scale

		if newMat.J.z < 0 then
			local copy = newMat:Clone()
			newMat.J = -copy.J
			newMat.I = -copy.I
		end

		_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, ScreenObj, newMat)
		_CScript.S07840624901410160186188502349857039842514632527(this.SceneMediaIndex, ScreenObj)
	end
end

function IdleEnter(...)
	SetState("PostMotion", "IdlePostMotion", ...)
end

function IdleUpdate()
	return
end

function IdlePostMotionUpdate()
	return
end

function IdleExit()
	return
end

local HealToDo = 0
local DisplayedContainedLife = nil

function FillinPlayerEnter(...)
	SetState("PostMotion", "FillinPlayerPostMotion", ...)

	Timer = 0
	TickTimer = 0
	HealToDo = 0
	AlreadyRefilledPlayer = false
	DisplayedContainedLife = ContainedLife

	if IsMaster() then
		_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", PlayerLua, "OnPlayerDestroyed")
	end

	if this.RefillLifeTime ~= 0 then
		if PID_IsRealLocalPlayer(NetProxy.LastUser) then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Medkit_ContinuousUse")
		else
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea3D_Medkit_ContinuousUse")
		end
	end
end

function FillinPlayerUpdate()
	if Timer < this.RefillLifeTime + 500 and ContainedLife > 0 and not DISABLINGWP_IsDisabled() then
		Timer = Timer + _CScript.S0920048163272665575829650234985703984()

		if this.RefillLifeTime ~= 0 then
			if IsMaster() then
				TickTimer = TickTimer - _CScript.S0920048163272665575829650234985703984()
				local refillSpeed = this.MaxContainedLife / this.RefillLifeTime
				local lifeTakenFromBottle = math.min(ContainedLife, refillSpeed * _CScript.S0920048163272665575829650234985703984())
				HealToDo = HealToDo + lifeTakenFromBottle
				ContainedLife = ContainedLife - lifeTakenFromBottle

				if TickTimer <= 0 then
					if HealToDo > 0 then
						local healDone = math.floor(HealToDo)

						_EngineFuncs[356](PlayerLua, "OnHeal", {
							Heal = healDone,
							WeaponID = this.WeaponID
						})

						HealToDo = HealToDo - healDone
						DisplayedContainedLife = DisplayedContainedLife - healDone

						SetWantedLoadedAmmo(ContainedLife)
					end

					TickTimer = TickTimer + 200
				end
			end
		elseif not AlreadyRefilledPlayer and Timer > 250 then
			if IsMaster() then
				_EngineFuncs[356](PlayerLua, "OnHeal", {
					Heal = ContainedLife,
					WeaponID = this.WeaponID
				})

				ContainedLife = 0

				SetWantedLoadedAmmo(ContainedLife)
			end

			if PID_IsRealLocalPlayer(NetProxy.LastUser) then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Medkit_InstantUse")
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea3D_Medkit_InstantUse")
			end

			AlreadyRefilledPlayer = true
		end
	elseif IsMaster() then
		if HealToDo > 0 then
			_EngineFuncs[356](PlayerLua, "OnHeal", {
				Heal = HealToDo,
				WeaponID = this.WeaponID
			})

			HealToDo = 0
		end

		SetBottleState("Refill")
	end
end

function FillinPlayerPostMotionUpdate()
	if IsMaster() then
		moveHandToHelmet(PlayerLua, Hand, 0.9)
		_EngineFuncs[286](this.SceneMediaIndex)
	end
end

function FillinPlayerExit()
	Hand = nil
	PlayerLua = nil
	ContainedLife = ContainedLife + HealToDo

	SetWantedLoadedAmmo(ContainedLife)

	HealToDo = 0

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Medkit_Release")

	if IsMaster() then
		_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", PlayerLua, "OnPlayerDestroyed")
	end

	if this.RefillLifeTime ~= 0 then
		if PID_IsRealLocalPlayer(NetProxy.LastUser) then
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Medkit_ContinuousUse")
		else
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea3D_Medkit_ContinuousUse")
		end
	end
end

local RefillToDo = 0
local LauchedRefillSound = false

function RefillEnter(...)
	SetState("PostMotion", "RefillPostMotion", ...)

	if IsMaster() then
		COOLDOWN_Start(this.CooldownDuration)
	end

	RefillToDo = 0
	LauchedRefillSound = false

	if PID_IsRealLocalPlayer(NetProxy.LastUser) then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Medkit_CoolDown")
		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_MedKit_CoolDown", 0)
	end
end

function RefillUpdate()
	if COOLDOWN_IsInCooldown() then
		local ratio = COOLDOWN_GetElapsedRatio()

		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_MedKit_CoolDown", 100 * ratio)
		SetWantedCircleRatio(ratio)
		_FFILocalFuncs[222](this.SceneMediaIndex, 1, 0, ratio * LoadDuration, 0)
	elseif not COOLDOWN_IsCooldownPaused() then
		if this.RefillBottleTime ~= 0 then
			local refillSpeed = this.MaxContainedLife / this.RefillBottleTime
			RefillToDo = RefillToDo + refillSpeed * _CScript.S0920048163272665575829650234985703984()

			if RefillToDo > 0 then
				local refillDone = math.floor(RefillToDo)
				RefillToDo = RefillToDo - refillDone
				ContainedLife = math.min(this.MaxContainedLife, ContainedLife + refillDone)

				SetWantedLoadedAmmo(ContainedLife)
			end

			if PID_IsRealLocalPlayer(NetProxy.LastUser) and not LauchedRefillSound then
				_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Medkit_CoolDown")
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Medkit_Charge")

				LauchedRefillSound = true
			end
		else
			ContainedLife = this.MaxContainedLife

			SetWantedLoadedAmmo(ContainedLife)
		end

		if ContainedLife == this.MaxContainedLife then
			if IsMaster() then
				SetBottleState("Idle")
			end

			if PID_IsRealLocalPlayer(NetProxy.LastUser) then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Medkit_Full")
			end
		end
	end
end

function RefillPostMotionUpdate()
	return
end

function RefillExit()
	if RefillToDo > 0 then
		ContainedLife = ContainedLife + RefillToDo

		SetWantedLoadedAmmo(ContainedLife)

		RefillToDo = 0
	end

	SetWantedCircleRatio(0)

	if PID_IsRealLocalPlayer(NetProxy.LastUser) then
		if LauchedRefillSound then
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Medkit_Charge")
		else
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Medkit_CoolDown")
		end
	end
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandJustGrab(hand, playerLUA, playerID)
	NetProxy.GrabBy = playerID
	NetProxy.LastUser = NetProxy.GrabBy

	ToggleScreen(true)
	setTeamColorFromPlayer(NetProxy.GrabBy)
	switchTeamColorIllum(true)

	return {
		OverrideGrabSound = "Play_Mc_Fol_HandGrab"
	}
end

function OnHandGrabbed(hand, constraints, motionHand, playerLUA, tryingtograb, trigpos, inputParams)
	NET_SetMasterPrio(10)

	if not DISABLINGWP_IsDisabled() then
		if BottleIsInStates("Idle", "Refill") then
			if INPUT_IsButtonJustPressed(hand, 8, inputParams) then
				local isTimestampOk = nil

				if LastUseTimeStamp then
					local timeElapsedSinceLastUse = _CScript.S06610442268839753174928102349857039842() - LastUseTimeStamp
					isTimestampOk = this.UseCooldown < timeElapsedSinceLastUse
				else
					isTimestampOk = true
				end

				if ContainedLife > 0 and isTimestampOk then
					Hand = hand
					PlayerLua = playerLUA

					SetBottleState("FillinPlayer")

					LastUseTimeStamp = _CScript.S06610442268839753174928102349857039842()
				else
					LBW_LaunchShakeHand(hand)
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Medkit_Empty")
				end
			end
		elseif BottleIsInStates("FillinPlayer") and not INPUT_IsButtonPressed(hand, 8, inputParams) then
			SetBottleState("Refill")
		end
	end
end

function OnHandUngrab(hand, constraint, motionHand)
	if BottleIsInStates("FillinPlayer") then
		SetBottleState("Refill")
	end

	ToggleScreen(false)
	switchTeamColorIllum(false)
end

function OnDisablingChanged(disabled)
	ToggleScreen(not disabled)
	switchTeamColorIllum(not disabled)
end

function ParamsForHandGrab()
	return {
		rot = {
			K = math.pi / 2
		},
		rotShoot = {
			K = math.pi / 2
		},
		lposShoot = Vector4(35, -20, 22.5),
		lposIdle = Vector4(35, -20, 22.5)
	}
end

function OnPlayerDestroyed()
	SetBottleState("Idle")
end

function UpdateNetProxy()
	if not IsMaster() then
		return
	end

	NetProxy.ContainedLife = ContainedLife
	local ratio = ContainedLife / this.MaxContainedLife

	ANIM_SetRatio(1 - ratio)
	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Medkit_Charge", 100 * ratio)
end

function OnReceiveData()
	if NetProxy.ContainedLife and NetProxy.ContainedLife ~= ContainedLife then
		ContainedLife = NetProxy.ContainedLife

		SetWantedLoadedAmmo(ContainedLife)

		local ratio = ContainedLife / this.MaxContainedLife

		ANIM_SetRatio(1 - ratio)
		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Medkit_Charge", 100 * ratio)
	end
end

function moveHandToHelmet(playerLua, handside, smooth)
	local sign = handside == 2 and 1 or -1
	local rotJ = sign * math.pi / 3
	local rotK = 5 * sign * math.pi / 8
	local lpos = Vector4(sign * 15, -12, -32)
	local sight = _EngineFuncs[352](playerLua, 7)
	sight.T = sight.T + sight * lpos

	_FFILocalFuncs[153](sight, "J", rotJ)
	_FFILocalFuncs[153](sight, "K", rotK)
	_EngineFuncs[356](playerLua, "setHandForcedPosition", handside, sight, smooth)
end

function LaunchShowGauge(playerLua, handside)
	local playerID = _EngineFuncs[352](playerLua, 24)

	if PID_IsMaster(playerID) and not ShakeHandInfos then
		local playerProxy = _EngineFuncs[352](playerLua, 0)
		ShakeHandInfos = {
			Duration = 500,
			PlayerLUA = playerLua,
			Handside = handside,
			TimeStamp = _CScript.S09231836102136961342571202349857039()
		}
	end
end

function ShakeHandUpdate()
	if ShakeHandInfos then
		local timeElapsed = _CScript.S09231836102136961342571202349857039() - ShakeHandInfos.TimeStamp
		local MotionBody = _EngineFuncs[357](ShakeHandInfos.PlayerLUA, "MotionBody")
		local sign = ShakeHandInfos.Handside == 2 and 1 or -1
		local rotJ = sign * math.pi / 3
		local rotK = sign * math.pi / 2
		local lpos = Vector4(sign * 20, -10, -40)
		local vrview = _EngineFuncs[357](CAMERALUA, "getVrView")
		local sight = vrview * _FFILocalFuncs[78](MotionBody)
		sight.T = sight.T + sight * lpos

		_FFILocalFuncs[153](sight, "J", rotJ)
		_FFILocalFuncs[153](sight, "K", rotK)
		_EngineFuncs[356](ShakeHandInfos.PlayerLUA, "setHandForcedPosition", ShakeHandInfos.Handside, sight, 0.9)

		if ShakeHandInfos.Duration < timeElapsed then
			ShakeHandInfos = nil
		end
	end
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function BottleIsInStates(...)
	return IsInStates("UpdateAI", ...)
end

function SetBottleState(newState, ...)
	SetState("UpdateAI", newState, ...)
end
