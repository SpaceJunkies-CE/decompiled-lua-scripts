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

dofile(".\\LUA\\AI\\LIB_EASYGRAB.LUA")
dofile(".\\LUA\\AI\\LIB_DISABLING_REASON.LUA")
dofile(".\\LUA\\AI\\LIB_EMPSENSITIVE.LUA")
dofile("./LUA/AI/LIB_SKIN.LUA")
LUA_AddFlags(32)

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")

dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")

MAN_HUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
IsGravity = _CScript.S0012161490807920329185850234985703984251463("gravity")

function PreloadWeaponLib()
	EquipmentProperties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", this.WeaponID, "EquipmentProperties") or {}
	SelfExploProperties = _EngineFuncs[357](MAN_DATABASES, "GetCommonElement", "Equipments", "SelfExploProperties") or {}

	EXPLODEWP_preload()
	PULSEWP_Preload()
end

function InitWeaponLib()
	for k, v in pairs(EquipmentProperties) do
		if this[k] == nil then
			this[k] = v
		end
	end

	this.IsGadget = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", this.WeaponID, "IsGadget")

	if this.IsGadget then
		this.SkipDestroyOnDeath = true

		LUA_AddFlags(1024)
	else
		this.IgnoreEMP = true
	end

	IsForbidden = _EngineFuncs[357](MAN_GAME, "IsEquipmentForbidden", this.WeaponID)
	WeaponRangeRatio = _EngineFuncs[357](MAN_VAR, "WorldParameter", "WeaponRangeRatio") or 1

	EXPLODEWP_init()
	DISABLINGWP_Init()
	PULSEWP_Init()
	JACKBIND_init()
	EMPSENSITIVE_SetCallback(OnEMPStatusSet)

	VisualTransform = _FFILocalFuncs[69](this.MotionID)

	InitSimpleUpdateAI()
	SetInSpawner()

	if NetProxy then
		AddCallbackOnNetProxyChange(OnIsGrabbedNetChanged, "IsGrabbed")
	end

	LIB_WP_SavedLinearDamping = _CScript.S0534034319627637748006770234985703984251463(this.MotionID)

	_EngineFuncs[353](-1, 5, this.WeaponID)
	HOOK_BEFORE("OnHandJustGrab", "LBW_OnJustGrab")
end

function IsHandInteraction(col, playerid)
	return #this.Interactions > 0 and (LBW_PlayerID == nil or LBW_PlayerID == playerid)
end

function LBW_HookAfterSlotAttach(slot, playerlua)
	local playerid = LUA_GetPlayerID(playerlua)
	local isRealLP = PID_IsRealLocalPlayer(playerid)
	LBW_PlayerLUA = playerlua
	LBW_PlayerID = playerid
	LBW_PlayerIsRealMaster = isRealLP
	LBW_GrabSide = slot
end

function LBW_OnJustGrab(side, playerlua, playerid)
	if not LBW_PlayerID then
		local isRealLP = PID_IsRealLocalPlayer(playerid)
		LBW_PlayerLUA = playerlua
		LBW_PlayerID = playerid
		LBW_PlayerIsRealMaster = isRealLP
		LBW_GrabSide = side
	end
end

function UpdateWeaponLib()
	if not AlreadyUpdated then
		if IsForbidden then
			EnableAllInteractions(false)
		end

		AlreadyUpdated = true
	end

	StateUpdate.Place()
	EXPLODEWP_update()
	PULSEWP_Update()
	LBW_ShakeHandUpdate()
	EQUIPMENT_Update()
end

local Super_AddFBXToScene_Outlined = AddFBXToScene_Outlined

function AddFBXToScene_Outlined(fbx, color, Thickness, ColorHiden, ColorEffect, bias, doTransparency)
	if IsDisplayDisabled() then
		return
	end

	Super_AddFBXToScene_Outlined(fbx, color, Thickness, ColorHiden, ColorEffect, bias, doTransparency)
end

function SimpleUpdateAI()
	StateUpdate.Place()
	pulseObject()
	_EngineFuncs[286](this.SceneMediaIndex)
end

function InitSimpleUpdateAI()
	if TRG_MAPPING then
		_EngineFuncs[377](100, "SimpleUpdateAI")
	end
end

function ReallyStartAI()
	if TRG_MAPPING then
		_EngineFuncs[377](180, "_reallyStartAI")
	end
end

function _reallyStartAI()
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "_reallyStartAI")

	for trg, func in pairs(TRG_MAPPING) do
		_EngineFuncs[377](trg, func)
	end

	TRG_MAPPING = nil
end

function SetInSpace()
	local willExplode = DoesTrackExist and DoesTrackExist("EXPLODEWP_state") and IsInStates("EXPLODEWP_state", "EXPLODEWP_Timer")

	if not willExplode then
		SetState("Place", "LBW_InSpace")
	end
end

function SetOnPC()
	SetState("Place", "LBW_OnPC")
end

function SetInSpawner()
	SetState("Place", "LBW_InSpawner")
end

function LBW_InSpawnerUpdate()
	return
end

function LBW_InSpawnerExit()
	ReallyStartAI()

	FirstTimeGrabbedTimestamp = _CScript.S06610442268839753174928102349857039842()
end

function LBW_OnPCUpdate()
	return
end

function LBW_InSpaceEnter()
	WeaponLibTimer = _CScript.S09231836102136961342571202349857039() + 5000

	_FFILocalFuncs[70](this.MotionID, true)
end

function LBW_InSpaceUpdate()
	if not this.NoDestroyInSpace and WeaponLibTimer < _CScript.S09231836102136961342571202349857039() then
		SetState("Place", "Destroying")
	end
end

function LBW_InSpaceExit()
	_FFILocalFuncs[70](this.MotionID, false)
end

function LIBWEAPON_destroyMe()
	_EngineFuncs[359](this.World, "WORLD_AI_RegisterDestroy", this.SceneId)

	IsDestroyed = true

	_EngineFuncs[349]("[AUTODESTROY] LIBWEAPON_destroyMe ", _EngineFuncs[295](_CScript.S03770792633994897650922102349857039842514()), "(", _CScript.S03770792633994897650922102349857039842514(), ")")
end

function DestroyingEnter()
	WeaponLibTimer = _CScript.S09231836102136961342571202349857039() + 1000

	_EngineFuncs[212](this.MotionID, false)
	_EngineFuncs[210](this.MotionID, false)

	WeaponLibScale = 1

	function IsGrabForbidden()
		return true
	end
end

function DestroyingUpdate()
	if WeaponLibTimer < _CScript.S09231836102136961342571202349857039() then
		_EngineFuncs[359](this.World, "WORLD_AI_RegisterDestroy", this.SceneId)
	else
		WeaponLibScale = WeaponLibScale * 0.95

		_CScript.S061217402718069490757081023498570398425146325(this.MotionID, VisualTransform * WeaponLibScale)
	end
end

local DisablingReasons, DisablingCallback = nil

function DISABLINGWP_Init()
	DisablingReasons = 0
	DisablingCallback = nil

	HOOK_BEFORE("OnHandJustGrab", "DISABLINGWP_HookAfterHandJustGrab")
	HOOK_BEFORE("OnHandUngrab", "DISABLINGWP_HookAfterHandUngrab")
	HOOK_AFTER("OnSlotAttach", "DISABLINGWP_HookAfterSlotAttach")
	HOOK_AFTER("OnSlotDetach", "DISABLINGWP_HookAfterSlotDetach")
	HOOK_AFTER("OnSlotAttach", "REGISTERDESTROYWP_HookAfterSlotAttach")
	HOOK_AFTER("OnSlotDetach", "REGISTERDESTROYWP_HookAfterSlotDetach")
	HOOK_AFTER("OnSlotAttach", "EQUIPMENT_HookAfterSlotAttach")
	HOOK_AFTER("OnSlotDetach", "EQUIPMENT_HookAfterSlotDetach")
	HOOK_AFTER("OnSlotAttach", "LBW_HookAfterSlotAttach")
	DISABLINGWP_AddReasons(1)
end

function DISABLINGWP_SetCallback(disabledCallback)
	DisablingCallback = disabledCallback
end

function DISABLINGWP_IsDisabled()
	return DisablingReasons ~= 0
end

function DISABLINGWP_IsDisabledByReason(reasonFlags)
	return bit.band(DisablingReasons, reasonFlags) ~= 0
end

function DISABLINGWP_IsDisabledOnlyByReason(reasonFlags)
	return DisablingReasons == reasonFlags
end

function DISABLINGWP_AddReasons(reasonFlags)
	if reasonFlags > 0 then
		local wasEnabled = DisablingReasons == 0
		DisablingReasons = bit.bor(DisablingReasons, reasonFlags)

		if wasEnabled and DisablingCallback then
			DisablingCallback(true)
		end
	end
end

function DISABLINGWP_RemoveReasons(reasonFlags)
	if reasonFlags > 0 then
		local noMoreDisabled = DisablingReasons == reasonFlags
		DisablingReasons = bit.band(bit.bnot(reasonFlags), DisablingReasons)

		if noMoreDisabled and DisablingCallback then
			DisablingCallback(false)
		end
	end
end

function OnEMPStatusSet(status)
	if status then
		if this.SndID ~= nil then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Weapon_Elec_Discharge_Lp")
		end

		if UseCooldown then
			COOLDOWN_PauseOrUnpause(status)
		end

		DISABLINGWP_AddReasons(4)
	else
		if this.SndID ~= nil then
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Weapon_Elec_Discharge_Lp")
		end

		if UseCooldown then
			COOLDOWN_PauseOrUnpause(status)
		end

		DISABLINGWP_RemoveReasons(4)
	end
end

function DISABLINGWP_HookAfterHandJustGrab()
	if IsGravity then
		_CScript.S05960996397635075782004002349857039842514632527(this.MotionID, false)
	end

	DISABLINGWP_RemoveReasons(1)
end

function DISABLINGWP_HookAfterHandUngrab()
	DISABLINGWP_AddReasons(1)
end

function DISABLINGWP_HookAfterSlotAttach()
	return
end

function DISABLINGWP_HookAfterSlotDetach()
	return
end

function OnIsGrabbedNetChanged()
	if NetProxy.IsGrabbed then
		DISABLINGWP_RemoveReasons(1)
	else
		DISABLINGWP_AddReasons(1)
	end
end

function REGISTERDESTROYWP_HookAfterSlotAttach(plug, playerId)
	if not this.RegisteredPlayerDestroyOnDeath then
		if this.SkipDestroyOnDeath then
			_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", playerId, "LIBWEAPON_destroyMe")
		else
			RegisterDeathCB(playerId, "LIBWEAPON_destroyMe")
		end

		local txt = this.SkipDestroyOnDeath and "destroy on destruction" or "destroy on death"

		_EngineFuncs[349]("[AUTODESTROY] register ", txt, " ", _EngineFuncs[295](_CScript.S03770792633994897650922102349857039842514()), "(", _CScript.S03770792633994897650922102349857039842514(), ")", " to ", playerId)

		this.RegisteredPlayerDestroyOnDeath = playerId
	end
end

function REGISTERDESTROYWP_HookAfterSlotDetach(plug, playerId)
	if this.RegisteredPlayerDestroyOnDeath and not IsInStates("EXPLODEWP_state", "EXPLODEWP_Timer") then
		if this.SkipDestroyOnDeath then
			_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", playerId, "LIBWEAPON_destroyMe")
		else
			UnregisterDeathCB(playerId)
		end

		_EngineFuncs[349]("[AUTODESTROY] unregister ", _EngineFuncs[295](_CScript.S03770792633994897650922102349857039842514()), "(", _CScript.S03770792633994897650922102349857039842514(), ")", " to ", playerId)

		this.RegisteredPlayerDestroyOnDeath = nil
	end
end

function EXPLODEWP_preload()
	EXPLOSIONS_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_EXPLOSIONS.LUA")
	EXPLODEWP_Font = MEDIA_Preload(Font_ToString(FONTS.PlayerName))
	PLAYER_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
	EXPLODEWP_TriggerPictoMediaIndexSide = {}
	local leftTriggerTexturePath = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Pictos", 10, "TexturePath")

	if leftTriggerTexturePath then
		EXPLODEWP_TriggerPictoMediaIndexSide[1] = MEDIA_Preload(leftTriggerTexturePath)
	end

	local rightTriggerTexturePath = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Pictos", 11, "TexturePath")

	if rightTriggerTexturePath then
		EXPLODEWP_TriggerPictoMediaIndexSide[2] = MEDIA_Preload(rightTriggerTexturePath)
	end
end

function EXPLODEWP_init()
	EXPLODEWP_arrowScale = 0
	EXPLODEWP_Throw = 0
	EXPLODEWP_timerTodetach = 0

	SetState("EXPLODEWP_state", "EXPLODEWP_CannotExplode")
	HOOK_BEFORE("OnHandJustGrab", "EXPLODEWP_OnHandJustGrab")
	HOOK_BEFORE("OnHandUngrab", "EXPLODEWP_OnHandUngrab")
	HOOK_AFTER("OnSlotAttach", "EXPLODEWP_OnSlotAttach")
	HOOK_AFTER("OnSlotDetach", "EXPLODEWP_OnSlotDetach")
end

function EXPLODEWP_OnSlotAttach()
	SetState("EXPLODEWP_state", "EXPLODEWP_CannotExplode")
end

function EXPLODEWP_OnSlotDetach()
	_EngineFuncs[347]("[EXPLODEWP]OnSlotDetach")

	if not this.IsGadget then
		SetState("EXPLODEWP_state", "EXPLODEWP_CanExplode")
	end
end

function EXPLODEWP_OnHandJustGrab(side, playerId)
	EXPLODEWP_grabbedSide = side
	IsPadMode = INPUT_IsPadMode()

	if IsInStates("EXPLODEWP_state", "EXPLODEWP_Timer") then
		SetState("EXPLODEWP_state", "EXPLODEWP_CanExplode")
	end

	if this.RegisteredPlayerDestroyOnDeath and this.RegisteredPlayerDestroyOnDeath ~= playerId then
		if this.SkipDestroyOnDeath then
			_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", this.RegisteredPlayerDestroyOnDeath, "LIBWEAPON_destroyMe")
			_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", playerId, "LIBWEAPON_destroyMe")
		else
			UnregisterDeathCB(this.RegisteredPlayerDestroyOnDeath)
			RegisterDeathCB(playerId, "LIBWEAPON_destroyMe")
		end

		_EngineFuncs[349]("[AUTODESTROY] change ", _EngineFuncs[295](_CScript.S03770792633994897650922102349857039842514()), "(", _CScript.S03770792633994897650922102349857039842514(), ")", " from ", this.RegisteredPlayerDestroyOnDeath, " to ", playerId)

		this.RegisteredPlayerDestroyOnDeath = playerId
	end
end

function EXPLODEWP_OnPlayerAskedDestruction()
	EXPLODEWP_IsBeingDestoyed = true
end

function EXPLODEWP_OnHandUngrab()
	EXPLODEWP_grabbedSide = nil

	_EngineFuncs[347]("[EXPLODEWP]OnHandUngrab")

	if not EXPLODEWP_IsBeingDestoyed and IsInStates("EXPLODEWP_state", "EXPLODEWP_CanExplode") then
		SetState("EXPLODEWP_state", "EXPLODEWP_Timer", _CScript.S06610442268839753174928102349857039842())

		return true
	end
end

function EXPLODEWP_update()
	if PID_IsRealLocalPlayer(LBW_PlayerID) then
		local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local smooth = 1 - 0.8^dtfactor
		local throw = IsInStates("EXPLODEWP_state", "EXPLODEWP_CanExplode") and 1 or 0
		EXPLODEWP_Throw = _CScript.S026414473385570074520150023498(EXPLODEWP_Throw, throw, smooth)

		if EXPLODEWP_Throw > 0.01 and EXPLODEWP_grabbedSide then
			local color = Vector4(1, 0.5, 0.05, 1)
			color.w = EXPLODEWP_Throw
			local mat = _EngineFuncs[352](LBW_PlayerLUA, 8)[EXPLODEWP_grabbedSide]
			local pos = mat.T + mat * Vector4(0, 15, 0)
			pos.w = 1.5 * (EXPLODEWP_Throw + 0.1 * math.sin(math.pi * _CScript.S09231836102136961342571202349857039() * 0.004))

			if INPUT_IsCursorMode() then
				pos.w = pos.w * 0.5
				local str = "(" .. INPUT_KeyboardMouse_GetInputText(13) .. ") " .. LOC("WEAPON_HELPER_GRENADE")

				Draw2DText(pos, str, color, not this.DisableThrowMeZTest, Vector4(), EXPLODEWP_Font, mat.J)
			elseif IsPadMode then
				pos.w = pos.w * 1
				local size = _FFILocalFuncs[184](EXPLODEWP_Font, str)
				local spritePos = pos:Clone()
				spritePos.w = spritePos.w * 3

				Draw2DSprite(spritePos, EXPLODEWP_TriggerPictoMediaIndexSide[EXPLODEWP_grabbedSide], Vector4(1, 1, 1, 1), false, nil, nil, Vector4((size.z / 3 + 30) * (EXPLODEWP_grabbedSide == 2 and -1 or 1), -5))
				Draw2DText(pos, LOC("WEAPON_HELPER_THROW"), color, not this.DisableThrowMeZTest, Vector4(), EXPLODEWP_Font)
			else
				Draw2DText(pos, LOC("WEAPON_HELPER_THROW"), color, not this.DisableThrowMeZTest, Vector4(), EXPLODEWP_Font)
			end
		end
	end

	if AmIEmptyOfAmmo then
		if _CScript.S06640856874094908125333102349857039842(this.NetID) then
			NetProxy.EXPLODEWP_LastOwner = GetOwner() or NetProxy.EXPLODEWP_LastOwner

			if AmIEmptyOfAmmo() then
				if EXPLODEWP_grabbedSide and IsInStates("EXPLODEWP_state", "EXPLODEWP_CannotExplode") then
					if EXPLODEWP_timerTodetach < 1000 and (EXPLODEWP_timerTodetach <= 0 or INPUT_IsButtonJustPressed(EXPLODEWP_grabbedSide, 8)) then
						_EngineFuncs[356](LBW_PlayerLUA, "detachFromSlot", this.MotionID)
						LUA_AddFlags(67108864)
					end

					EXPLODEWP_timerTodetach = EXPLODEWP_timerTodetach - _CScript.S0920048163272665575829650234985703984()
				end
			else
				EXPLODEWP_timerTodetach = 1000
			end
		end

		StateUpdate.EXPLODEWP_state()
	end
end

function EXPLODEWP_plasma(factor, overrideSceneMediaIndex, colormain, colorarc)
	local mat = _EngineFuncs[285](overrideSceneMediaIndex or this.SceneMediaIndex, this.Object)
	local scale = _FFILocalFuncs[119](mat):Norm()

	AddFBXToScene_ForceField(this.SceneMediaIndex, 0.1 * scale, 1, 0.5, (colormain or Vector4(1, 0, 0, 1)) * factor, (colorarc or Vector4(1, 0.5, 0.05, 1)) * factor)
end

function EXPLODEWP_CanExplodeEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Gen_WarningEmpty_Lp")

	EXPLODEWP_arrowScale = 0
	EXPLODEWP_lastTCycle = 0
	EXPLODEWP_Illum = 1

	LUA_AddFlags(8)

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		if _CScript.S06640856874094908125333102349857039842(this.NetID) then
			_EngineFuncs[356](MAN_HUD, "NotifyEquipmentExploding", _CScript.S03770792633994897650922102349857039842514(), true)
		end

		if EXPLODEWP_grabbedSide then
			_EngineFuncs[356](LBW_PlayerLUA, "SetHandLerpFactor", EXPLODEWP_grabbedSide, 0)
		end
	end
end

function EXPLODEWP_CanExplodeUpdate()
	local t = math.pi * _CScript.S09231836102136961342571202349857039() * 0.001
	local sin = math.abs(math.sin(t))
	local tCycle = t % math.pi

	if EXPLODEWP_grabbedSide and tCycle < EXPLODEWP_lastTCycle then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Gen_WarningEmpty_Cycle")
	end

	EXPLODEWP_lastTCycle = tCycle
	local maincolor = Vector4(1, 0, 0, 1) * EXPLODEWP_Illum * 2
	local arccolor = Vector4(1, 0.5, 0.05, 1) * (EXPLODEWP_Illum + 0.1 + sin * 0.3)
	local scale = _FFILocalFuncs[119](_EngineFuncs[285](this.SceneMediaIndex, this.Object)):Norm()

	AddFBXToScene_ForceField(this.SceneMediaIndex, 0.25 * scale, 3, 2, maincolor, arccolor)

	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	EXPLODEWP_Illum = EXPLODEWP_Illum * 0.9^dtfactor

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		if EXPLODEWP_grabbedSide then
			INPUT_RumbleSet(EXPLODEWP_grabbedSide, 2 * sin^2)
		end

		if not AmIEmptyOfAmmo() then
			SetState("EXPLODEWP_state", "EXPLODEWP_CannotExplode")
		end
	end
end

function EXPLODEWP_CanExplodeExit()
	EXPLODEWP_ColorPulseReset()
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Gen_WarningEmpty_Lp")

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[356](MAN_HUD, "NotifyEquipmentExploding", _CScript.S03770792633994897650922102349857039842514(), false)
	end
end

function EXPLODEWP_CannotExplodeEnter()
	LUA_RemoveFlags(8)
end

function EXPLODEWP_CannotExplodeUpdate()
	return
end

function EXPLODEWP_TimerEnter(starttime)
	if IsPadMode then
		function IsHandInteraction()
			return false
		end
	end

	_CScript.S0600028349704561422736850234985703984251463(this.MotionID, 0)

	EXPLODEWP_lastT = nil
	EXLOPDEWP_starttime = starttime

	SetIsPulseActivated(false)

	local params = {
		Amplitude = 50,
		DoNotUseCurve = true,
		Frequency = 0.8,
		Color = Vector4(1, 0.1, 0.1, 1),
		Color2 = Vector4(),
		Offset = Vector4()
	}

	PULSEWP_SetState(true, params)
	_FFILocalFuncs[70](this.MotionID, true)
end

function EXPLODEWP_TimerUpdate()
	NET_SetMasterPrio(5)

	local time = _CScript.S06610442268839753174928102349857039842() - EXLOPDEWP_starttime
	local ratio = math.min(1, time / SelfExploProperties.Time)
	local freq = _CScript.S026414473385570074520150023498(0.5, 2, ratio)
	local t = math.pi * time * 0.001 * freq % (math.pi / 2)
	local pulse = math.sin(t)
	local pos = _FFILocalFuncs[79](this.MotionID)

	PULSEWP_SetParams({
		Frequency = freq * 2
	})
	EXPLODEWP_plasma((1 - pulse) * 3)
	EXPLODEWP_ColorPulse(pulse * 0.5)

	EXPLODEWP_lastT = EXPLODEWP_lastT or t + 1

	if t < EXPLODEWP_lastT then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Gen_WarningExplosion")

		if EXPLODEWP_grabbedSide then
			INPUT_RumbleSet(EXPLODEWP_grabbedSide, 10, 0.5)
		end
	end

	EXPLODEWP_lastT = t

	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Wea_Gen_WarningProgression", ratio * 100)

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		local isNMI = EXPLODEWP_detectNMIinSphere(pos, SelfExploProperties.Radius * 0.5, NetProxy.EXPLODEWP_LastOwner)

		if not IsDestroyed and (isNMI or SelfExploProperties.Time <= time) then
			EXPLODEWP_DoExplosion(pos, SelfExploProperties.Radius, SelfExploProperties.Damages, SelfExploProperties.DamageFactorOnSelf, nil, "Play_Wea_RocketLauncher_RocketExplosion")
			LIBWEAPON_destroyMe()
			_EngineFuncs[156](-1, this.NetID, "LIBWEAPON_destroyMe")
		end
	end
end

function EXPLODEWP_TimerExit()
	PULSEWP_SetState(false, {
		FadeOutTime = 200
	})
	_FFILocalFuncs[70](this.MotionID, false)
	SetIsPulseActivated(true)
	_CScript.S0600028349704561422736850234985703984251463(this.MotionID, LIB_WP_SavedLinearDamping)
end

function EXPLODEWP_ColorPulse(pulse, overrideSceneMediaIndex)
	local tone = TONEMAP_GetFixedStat() * 10
	local mediaId = overrideSceneMediaIndex or this.SceneMediaIndex

	_CScript.S0863045077501208287361270234985703984251(mediaId, 4, _FFILocalFuncs[203]() * (1 - pulse))
	_CScript.S0863045077501208287361270234985703984251(mediaId, 1, Vector4(pulse, 0, 0, 1))
	_CScript.S0863045077501208287361270234985703984251(mediaId, 5, Vector4(1, 1, 1, 1 - pulse))
	_CScript.S0863045077501208287361270234985703984251(mediaId, 3, Vector4(0, 0, 0, pulse * tone))
end

function EXPLODEWP_ColorPulseReset(overrideSceneMediaIndex)
	local mediaId = overrideSceneMediaIndex or this.SceneMediaIndex

	_CScript.S0863045077501208287361270234985703984251(mediaId, 0, Vector4())
	_CScript.S0863045077501208287361270234985703984251(mediaId, 1, Vector4())
	_CScript.S0863045077501208287361270234985703984251(mediaId, 2, Vector4())
	_CScript.S0863045077501208287361270234985703984251(mediaId, 3, Vector4())
end

function EXPLODEWP_DoExplosion(position, radius, maxDamage, factorOnSelf, expandSpeed, explosionSound)
	local sourceNetID = this.NetID
	local owner = NetProxy.EXPLODEWP_LastOwner
	local infosForDamages = {
		Type = 14
	}

	_EngineFuncs[356](EXPLOSIONS_MANAGER, "AddExplosion", position, radius, radius, 1, maxDamage, 1, expandSpeed, explosionSound, sourceNetID, owner, this.WeaponID, factorOnSelf, infosForDamages)
end

function EXPLODEWP_detectNMIinSphere(spherepos, detectionRadius, owner)
	if owner then
		local nmislua = {}
		local players = _EngineFuncs[359](PLAYER_MANAGER, "GetValidPlayerList")

		for peerId, player in pairs(players) do
			if not _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", owner, peerId) then
				nmislua[player.lua] = true
			end
		end

		local query = _FFILocalFuncs[47](spherepos, detectionRadius)
		local results = _EngineFuncs[182]()
		local playerPartsInOverlap = {}

		if results[query] then
			for i, info in ipairs(results[query]) do
				local motionID = info.MediaIndex
				local lua = _CScript.S053800167471736753394882023498570(motionID)

				if lua and nmislua[lua] then
					local dir = _FFILocalFuncs[79](motionID) - spherepos
					playerPartsInOverlap[motionID] = _FFILocalFuncs[57](spherepos, dir:Normalize(true), dir:Norm(), 1)
				end
			end
		end

		results = _EngineFuncs[182]()

		for motionID, query in pairs(playerPartsInOverlap) do
			if not results[query] or results[query][1].MediaIndex == motionID then
				return true
			end
		end
	end
end

function CerberusLogPlayerUseWeapon(weaponSight)
	local masterPeerId = _CScript.S064917547925152843603234023498570398425(this.NetID)
	local shooterPlayerId = GetOwner() or PID_GetRealPlayerIDFromPeer(masterPeerId)
	local shooterMat = Matrix()

	if shooterPlayerId ~= nil then
		local shooterLua = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayer", shooterPlayerId)

		if shooterLua and shooterLua.lua then
			local shooterMotionId = LUA_GetMotionID(shooterLua.lua)
			shooterMat = _FFILocalFuncs[78](shooterMotionId)
		else
			_EngineFuncs[349]("##CD0F[EAC] ERROR: Cannot find player from playerId:", shooterPlayerId)
		end
	else
		_EngineFuncs[349]("##CD0F[EAC] ERROR: Cannot find owner while a player is using a weapon!")
	end

	_CScript.S02270658904968348811720402349857039842514632527848(masterPeerId, shooterMat, this.WeaponID or 0, this.WeaponID == 8)
end

LIB_AddToInit(InitWeaponLib)
LIB_AddToUpdatePostMotion(UpdateWeaponLib)
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

local PULSEWP_Shader = _EngineFuncs[292]([[
	float4 camPos;
	if (input.InstanceID & 1) camPos = cameraTRight;  
	else camPos = cameraTLeft;
	float3 Eye = normalize(WorldPos-camPos.xyz);
	float d1 = max(0, 1 - 5 * max(0, dot(PosNormale.xyz, Eye)));
	float d2 = max(0, 1 - 1 * max(0, dot(PosNormale.xyz, Eye)));

	float4 R = d1 * FBX_vector0 * 1.5;
	R.rgb += d2 * FBX_vector0.rgb * 0.1;
	R.rgb *= FBX_vector0.a;
	R.a = 0;

	RETURN(R);
]])
local PULSEWP_State = false
local PULSEWP_Offset = Vector4()
local PULSEWP_Color = Vector4(0.1, 0.1, 1, 1)
local PULSEWP_Scene, PULSEWP_Object = nil
local PULSEWP_StartTime = 0
local PULSEWP_Frequency = 0.8
local PULSEWP_Amplitude = 25
local PULSEWP_RequireStop = false

function PULSEWP_SetState(bState, _tParams)
	_tParams = _tParams or {}
	_bStopImmediate = _tParams.StopImmediate or false

	if bState then
		PULSEWP_Offset = _tParams.Offset or Vector4()
		PULSEWP_Color = _tParams.Color or Vector4(0.1, 0.1, 1, 1)
		PULSEWP_Color2 = _tParams.Color2 or Vector4(1, 0.1, 0.2, 1)
		PULSEWP_Frequency = _tParams.Frequency or 0.8
		PULSEWP_Amplitude = _tParams.Amplitude or 25
		PULSEWP_DoNotUseCurve = _tParams.DoNotUseCurve
		PULSEWP_StartTime = _CScript.S09231836102136961342571202349857039()
		PULSEWP_State = true
		PULSEWP_RequireStop = false
	elseif not _bStopImmediate and PULSEWP_State then
		PULSEWP_RequireStop = true
		PULSEWP_StopTimer = _tParams.FadeOutTime or 500
	else
		PULSEWP_State = false
	end
end

function PULSEWP_SetParams(_tParams)
	PULSEWP_Frequency = _tParams.Frequency or PULSEWP_Frequency
end

function PULSEWP_Preload()
	PULSEWP_Scene = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/FX/NewSphere.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "].UNIC")
	PULSEWP_Curves = MEDIA_Preload("./DATA/Assets/FX/PULSE_CURVES.crv")
end

function PULSEWP_Init()
	PULSEWP_Object = _EngineFuncs[272](PULSEWP_Scene, "Sphere")

	_CScript.S08620667089072943714790102349857039842514632527(PULSEWP_Scene, PULSEWP_Object, PULSEWP_Shader, Shader_Transp)
	_FFILocalFuncs[105](PULSEWP_Scene, PULSEWP_Object, 2)

	PULSEWP_CurveSize = _CScript.S0051030082172959935313410234985703(PULSEWP_Curves, "PulseSize")
	PULSEWP_CurveAlpha = _CScript.S0051030082172959935313410234985703(PULSEWP_Curves, "PulseAlpha")
end

function PULSEWP_Update()
	if PULSEWP_State then
		local mat = _FFILocalFuncs[78](this.MotionID)
		mat.T = mat.T + mat * PULSEWP_Offset
		local size = 0
		local amp = 0
		local alpha = 0

		if not PULSEWP_RequireStop then
			local nT = (_CScript.S09231836102136961342571202349857039() - PULSEWP_StartTime) * PULSEWP_Frequency % 1000
			nT = math.min(math.max(0, nT * 0.001), 1)
			size = PULSEWP_DoNotUseCurve and math.sin(nT * math.pi * 0.5) or _CScript.S0050096819043057966993260234985703(PULSEWP_Curves, PULSEWP_CurveSize, nT)
			amp = PULSEWP_Amplitude * size
			alpha = PULSEWP_DoNotUseCurve and 1 - nT or _CScript.S0050096819043057966993260234985703(PULSEWP_Curves, PULSEWP_CurveAlpha, nT)
			PulseWP_AMP = amp
			PulseWP_ALPHA = alpha
		else
			PULSEWP_StopTimer = PULSEWP_StopTimer - _CScript.S0920048163272665575829650234985703984()

			if PULSEWP_StopTimer < 0 then
				PULSEWP_RequireStop = false
				PULSEWP_State = false
			end

			local timer = math.min(math.max(0, PULSEWP_StopTimer / 500), 1)
			amp = PulseWP_AMP * timer
			alpha = PulseWP_ALPHA * timer
		end

		if amp > 1 then
			mat = mat * amp
			mat.T.w = 1

			_CScript.S08550122798525662615856702349857039842514(PULSEWP_Scene, PULSEWP_Object, mat)

			local tone = TONEMAP_GetSoftStat() * 25

			_CScript.S0863045077501208287361270234985703984251(PULSEWP_Scene, 0, Vector4(PULSEWP_Color.x, PULSEWP_Color.y, PULSEWP_Color.z, alpha * tone))
			AddFBXToScene(PULSEWP_Scene)
		end

		alpha = (1 - alpha) * 0.2
		amp = amp * 0.025
		local color = PULSEWP_Color2 * alpha

		AddFBXToScene_Edge(this.SceneMediaIndex, amp, color, nil, 1)
	end
end

function JACKBIND_init()
	local node = this.InventoryBind and this.InventoryBind.node

	if node then
		this.InventoryBind.mediaIndex = this.SceneMediaIndex
		this.InventoryBind.object = this.Object
		this.InventoryBind.node = _EngineFuncs[272](this.SceneMediaIndex, node)
	end
end

function EQUIPMENT_OnDeathExit()
	EQUIPMENT_ApplyRespawnCooldown()
end

function EQUIPMENT_ApplyRespawnCooldown()
	if UseCooldown and this.RespawnCooldown and this.RespawnCooldown >= 0 and _CScript.S06640856874094908125333102349857039842(this.NetID) then
		if this.RespawnCooldown > 0 then
			COOLDOWN_Start(this.RespawnCooldown)
		else
			COOLDOWN_Stop()
		end
	end
end

function EQUIPMENT_HookAfterSlotAttach(slotId, playerLua)
	local skinID = _EngineFuncs[357](playerLua, "INVENTORY_GetSkinIDForEquipmentID", this.WeaponID)

	SKIN_SetSkinID(skinID)
end

function EQUIPMENT_HookAfterSlotDetach(slotId, playerLua)
	if not IsInStates("EXPLODEWP_state", "EXPLODEWP_CanExplode") then
		SKIN_SetSkinID(nil)
	end
end

function EQUIPMENT_OnSkinByEquipmentChanged(playerLua)
	local skinID = _EngineFuncs[357](playerLua, "INVENTORY_GetSkinIDForEquipmentID", this.WeaponID)

	if SKIN_GetSkinID() ~= skinID then
		SKIN_SetSkinID(skinID)

		if _CScript.S06640856874094908125333102349857039842(this.NetID) then
			_EngineFuncs[356](MAN_HUD, "NotifyEquipmentSkinChanged", _CScript.S03770792633994897650922102349857039842514(), skinID)
		end
	end
end

function EQUIPMENT_ShowUseHelper()
	if COOLDOWN_IsInCooldown and COOLDOWN_IsInCooldown() then
		return
	end

	ShowUseHelper = true
end

function EQUIPMENT_Update()
	if not ShowUseHelper and not UseHelperBlending then
		return
	end

	if not UseHelperBlending then
		UseHelperBlending = 0
	elseif ShowUseHelper then
		local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local smooth = 0.1^dtfactor
		UseHelperBlending = _CScript.S026414473385570074520150023498(UseHelperBlending, 1, smooth)
	elseif UseHelperBlending > 0.01 then
		local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local smooth = 0.8^dtfactor
		UseHelperBlending = _CScript.S026414473385570074520150023498(UseHelperBlending, 0, smooth)
	else
		UseHelperBlending = nil
		ShowUseHelper = nil

		return
	end

	if LBW_PlayerLUA then
		CAMERALUA = CAMERALUA or _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
		local mat = _EngineFuncs[352](CAMERALUA, 1)
		local sign = LBW_GrabSide == 2 and 1 or -1
		local pos = mat.T + mat * Vector4(18 * sign, -8, -25)
		local str = LOC("WEAPON_HELPER_USE")
		pos.w = pos.w * 0.5
		str = "(" .. INPUT_KeyboardMouse_GetInputText(17) .. ") " .. str

		Draw2DText_CAMERASPACE(pos, str, Vector4(1, 1, 1, 1) * UseHelperBlending, true, Vector4(), EXPLODEWP_Font, mat.J)
	end

	ShowUseHelper = nil
end

function LBW_SendDamage(lua, damageInfos)
	if FirstTimeGrabbedTimestamp then
		damageInfos.WeaponAge = _CScript.S06610442268839753174928102349857039842() - FirstTimeGrabbedTimestamp
	end

	_EngineFuncs[384](lua, "OnDamage", damageInfos)
end

local LBW_ShakeHandInfos = {}

function LBW_LaunchShakeHand(handside)
	local playerLua = _EngineFuncs[352](this.World, 44)

	if playerLua and not LBW_ShakeHandInfos[handside] then
		local handMat = _EngineFuncs[352](playerLua, 8)[handside]
		local MotionBody = _EngineFuncs[357](playerLua, "MotionBody")
		LBW_ShakeHandInfos[handside] = {
			Duration = 250,
			PlayerLUA = playerLua,
			TimeStamp = _CScript.S09231836102136961342571202349857039(),
			LocalHandMat = handMat * _FFILocalFuncs[159](_FFILocalFuncs[78](MotionBody)),
			MotionBody = MotionBody
		}
	end
end

function LBW_ShakeHandUpdate()
	for side, shakeHandInfos in pairs(LBW_ShakeHandInfos) do
		if shakeHandInfos then
			local timeElapsed = _CScript.S09231836102136961342571202349857039() - shakeHandInfos.TimeStamp
			local MotionBody = shakeHandInfos.MotionBody
			local sight = shakeHandInfos.LocalHandMat * _FFILocalFuncs[78](MotionBody)

			_FFILocalFuncs[153](sight, "I", math.pi / 8 * math.sin(2 * math.pi * timeElapsed / 250))
			_EngineFuncs[356](shakeHandInfos.PlayerLUA, "setHandForcedPosition", side, sight, 0, true)

			if shakeHandInfos.Duration < timeElapsed then
				LBW_ShakeHandInfos[side] = nil
			end
		end
	end
end

function ParamsForAim()
	return EquipmentProperties.ParamsForAim
end
