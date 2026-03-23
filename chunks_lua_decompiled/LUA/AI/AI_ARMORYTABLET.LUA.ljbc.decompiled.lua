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
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_EASING.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")

MAN_CARD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_CARD.LUA")
MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
ManGame = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MAN_PROGRESSION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PROGRESSION.LUA")

function ShowListMode()
	if INPUT_IsPadMode() then
		return 0
	end

	return 2
end

WatchShader = _EngineFuncs[292]([[
		float4 R = FETCH_B(tx0,TexCoord);
		float4 PrenderRes = FETCH_B(tx2,TexCoord);
		R.a = pow(PrenderRes.z,2.2);
		R.xyz *= R.a * 0.3 * FBX_vector0.xyz;
		RETURN(R);
]])
local RingShader = _EngineFuncs[292]([[
	#define PI2 6.2832
	#define PI 3.14159

	#define RADIUS vector0.x * 0.5
	#define BORDER vector0.y * 0.5
	#define ALPHA vector0.z
	#define HALF_BORDER (BORDER * 0.5)
	#define RADIUS_MIN (RADIUS - HALF_BORDER)
	#define RADIUS_MAX (RADIUS + HALF_BORDER)
	#define ANTIALIAS 0.01
	#define COLOR_MAIN float4(1, 1, 1, 1)

	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	float radius = length(centeredCoord);
	float angle = atan2(centeredCoord.x, centeredCoord.y);
	angle += ( angle < 0 ) ? PI2 : 0;
	
	float distFromRadius = radius - RADIUS;
	float antiAliasFactor = distFromRadius < 0.0 ? 1.0 - saturate( (distFromRadius + HALF_BORDER) / -ANTIALIAS) : 1.0 - saturate( (distFromRadius - HALF_BORDER) / ANTIALIAS);

	float4 R = COLOR_MAIN * antiAliasFactor;
	R.a *= ALPHA;

	RETURN(R);

]])

function PreloadAI(object, onlyPreload)
	this = object
	this.NetworkSimple = true
	ManNet = MEDIA_Preload(".\\LUA\\AI\\MAN_NET.LUA")
	DialogBox = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX.LUA")
	ManDialogBoxes = MEDIA_Preload(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
	CoinImage = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/CoinGold.png")
	IconNew = MEDIA_Preload("./DATA/Assets/UI/NewIcon.png")
	WatchBackground = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/FondWatch02.png")
	WatchBackgroundFrame = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/FondWatch02Frame.png")
	WatchBackgroundFBX = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/WatchBackGround.FBX[ArmoryTablet" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")

	if not onlyPreload then
		RingTextureMediaIndex = _CScript.S04260337395015127791801002349857("W:512 H:512 B:4 T:0 Z:0 S:0 M:1 C:00000000 [ArmoryTablet" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	end

	ButtonMedia = {
		Armory = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/IconArmory.png"),
		ArmoryGlow = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/IconArmory_GLOW.png"),
		Friends = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/IconFriend.png"),
		FriendsGlow = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/IconFriend_GLOW.png"),
		Letter = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/IconLetter.png"),
		LetterGlow = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/IconLetter_GLOW.png"),
		LootBox = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/IconLootBox.png"),
		LootBoxGlow = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/IconLootBox_GLOW.png"),
		BackLobby = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/IconBackLobby.png"),
		BackLobbyGlow = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/IconBackLobby_GLOW.png"),
		BackgroundBlue = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/Square.png"),
		BackgroundRed = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/Cerclerouge.png"),
		BackgroundCircle = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/SquareBlanc.png"),
		CoinBackground = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/Fond_Coins.png"),
		InfoBackground = MEDIA_Preload("./DATA/Assets/UI/MENUS/Watch/Watch02/Fond_MenuTypo.png")
	}

	return MediasToPreload
end

function InitAI(object)
	this = object
	this.NetworkSimple = true
	this.IsLockerRoom = this.IsLockerRoom
	this.NotifPulseDuration = 1
	this.NotifPulseDelay = 0.25
	UserLua = nil
	UserPlayerID = nil
	UserNetID = nil
	UserHandSide = nil
	UserOtherHandSide = nil
	UserSlotId = nil
	UserIsMaster = nil
	CurrentDT = 0
	ScreenReferentialMatrix = nil
	OpeningCursor = 0
	ActivatingCursor = 0
	NotifPulseReasons = {}
	NotifPulseReasonsCount = 0
	OpenIntention = nil
	OpeningDurationOverride = nil
	ClosingDurationOverride = nil
	IsPadMode = INPUT_IsPadMode()

	if IsPadMode then
		OpenIntention = false
	end

	PlayCoinsSequence = false
	PlayCoinsSequenceTime = nil
	PlayCoinsSequenceTransitionCursor = 0
	PlayCoinsSequenceOriginCount = nil
	PlayCoinsSequenceCounterScale = 1
	FriendsTeamMode = _FFILocalFuncs[35]() == "FriendsTeam"

	_CScript.S0863045077501208287361270234985703984251(WatchBackgroundFBX, 0, Vector4(0.7, 0.7, 1, 0))
	_CScript.S08620667089072943714790102349857039842514632527(WatchBackgroundFBX, 1, WatchShader, Shader_Transp)
	LIB_Init()
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](180, "UpdateDisplayAI")

	MainMenuOpened = _EngineFuncs[357](ManDialogBoxes, "MDB_MainMenuOpened")

	_EngineFuncs[377](197, "OnMainMenuOpened")
	_EngineFuncs[377](198, "OnMainMenuClosed")
	_EngineFuncs[377](269, "OnOptionsChanged")
	_EngineFuncs[377](274, "OnSendInvitationListChanged")
	_EngineFuncs[377](281, "OnSessionModeChanged")

	local playerProgression = _EngineFuncs[352](this.World, 36)
	LootBoxCount = playerProgression.LootBox
	TargetCoinsCount = playerProgression.Coins
	CurrentCoinsCount = TargetCoinsCount

	_EngineFuncs[377](289, "OnPlayerProgressionChanged")
	_EngineFuncs[377](304, "OnIsPadModeChanged")

	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())
	ArmoryLua = nil

	OnLuaEnd(function ()
		_EngineFuncs[356](MAN_PROGRESSION, "UnregisterOnChallengesUpdatedCallback", _CScript.S03770792633994897650922102349857039842514())

		if IsInStates(0, "Opened") then
			_EngineFuncs[387](302)
		end

		if ArmoryLua then
			_EngineFuncs[356](ArmoryLua, "SetTabletNetID", nil)
		end

		if this.SndID then
			_CScript.S089514360032763546075073023498570398(this.SndID)

			this.SndID = nil
		end
	end)

	this.OpeningTriggerHalfFov = math.pi * 0.2
	this.ClosingTriggerHalfFov = math.pi * 0.3
	this.ClosingDuration = 0.15
	this.ActivatingDuration = 0.15
	this.OpeningDuration = 0.15
	this.DisactivatingDuration = 0.15
	this.ActivatingTriggerRange = 30
	this.DisactivatingTriggerRange = 40
	this.ActivatingTriggerHalfFov = math.pi * 0.25
	this.DisactivatingTriggerHalfFov = math.pi * 0.3

	if PulseArmory() then
		_EngineFuncs[387](208)
	end

	SetState(0, "Closed")
end

function IsOpened()
	return not IsInStates(0, "Closed")
end

function OnIsPadModeChanged(isPadMode)
	IsPadMode = isPadMode

	if IsPadMode then
		OpenIntention = OpenIntention or false
	else
		OpenIntention = nil
	end
end

function OnPlayerProgressionChanged(playerProgression)
	if TargetCoinsCount < playerProgression.Coins then
		TargetCoinsCount = playerProgression.Coins
		PlayCoinsSequenceTime = 0
		PlayCoinsSequence = true
		PlayCoinsSequenceOriginCount = CurrentCoinsCount
	else
		TargetCoinsCount = playerProgression.Coins
		CurrentCoinsCount = TargetCoinsCount
	end

	LootBoxCount = playerProgression.LootBox
end

function OnMainMenuOpened()
	MainMenuOpened = true
end

function OnMainMenuClosed()
	MainMenuOpened = false
end

function OnOptionsChanged()
	local handSide = 1

	if _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "LeftHanded") then
		handSide = 2
	end

	SetHandSide(handSide)
end

SendInvitationsCount = nil

function OnSendInvitationListChanged(value)
	SendInvitationsCount = value
end

function OnSessionModeChanged(mode)
	FriendsTeamMode = mode == "FriendsTeam"
end

function SetCanBeOpened(openIntention, openingDurationOverride, closingDurationOverride)
	OpenIntention = openIntention
	OpeningDurationOverride = openingDurationOverride
	ClosingDurationOverride = closingDurationOverride
end

function OnArmoryDestroy()
	SetArmoryLua(nil, true)
end

function SetArmoryLua(armoryLua, fromDestroy)
	if armoryLua ~= ArmoryLua then
		if ArmoryLua and not fromDestroy then
			_EngineFuncs[356](ArmoryLua, "SetTabletNetID", nil)
			_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", ArmoryLua, "OnArmoryDestroy")
		end

		ArmoryLua = nil

		if armoryLua then
			_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", armoryLua, "OnArmoryDestroy")
			_EngineFuncs[356](armoryLua, "SetTabletNetID", this.NetID)

			ArmoryLua = armoryLua
			IsArmorySet = true
		end
	end
end

function UpdateAI()
	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	if UserIsMaster then
		AreDataReadyForArmory = AreDataReadyForArmory or _EngineFuncs[357](MAN_PROGRESSION, "AreDatasReadyForArmory")
		LootBoxCount = _EngineFuncs[357](MAN_PROGRESSION, "GetLocalPlayerLootBoxCount")
	end

	LIB_Update()
	UpdateCoinsSequence(CurrentDT)
end

PrevButtonRelativePosition = {}
ButtonRelativePosition = {}

function UpdateDisplayAI()
	if UserLua and UserIsMaster then
		if not IsArmorySet then
			SetArmoryLua(_EngineFuncs[357](UserLua, "GetArmoryLua"))
		end

		CurrentHeadMatrix = _EngineFuncs[352](UserLua, 7)

		if CurrentHeadMatrix then
			local handmat = _EngineFuncs[352](UserLua, 8)
			local angle = (UserHandSide == 2 and -1 or 1) * math.pi * 0.5
			local otherHandSide = UserHandSide == 2 and 1 or 2
			CurrentHandMatrix = handmat[UserHandSide]
			CurrentHandMatrix = _FFILocalFuncs[153](CurrentHandMatrix, "J", angle)
			OtherHandMatrix = handmat[otherHandSide]
			OtherHandMatrix = _FFILocalFuncs[153](OtherHandMatrix, "J", -angle)
			IsCurrentUserReady = true
		end
	end

	UpdateWatch(CurrentDT)
	UpdateNotifPulse(CurrentDT)

	PrevButtonRelativePosition = ButtonRelativePosition
	ButtonRelativePosition = {}
end

function AddNotifPulseReason(reason, ignoreRumble, pulsesCount)
	if not NotifPulseReasons[reason] then
		NotifPulseReasons[reason] = {
			IsNewNotif = true,
			RemainingRumbleCount = ignoreRumble and 0 or 5,
			RemainingPulsesCount = pulsesCount or 10000
		}
		NotifPulseReasonsCount = NotifPulseReasonsCount + 1
	end
end

function CancelNotifPulseReason(reason)
	if NotifPulseReasons[reason] then
		NotifPulseReasons[reason].RemainingPulsesCount = 0
	end
end

function CancelAllNotifPulseReasons()
	for _, v in pairs(NotifPulseReasons) do
		v.RemainingPulsesCount = 0
	end
end

function RemoveNotifPulseReason(reason)
	if NotifPulseReasons[reason] then
		NotifPulseReasons[reason] = nil
		NotifPulseReasonsCount = NotifPulseReasonsCount - 1

		if NotifPulseReasonsCount == 0 then
			NotifPulsingTime = nil
			NotifPulseStarted = nil
			NotifPulseBig = nil
		end
	end
end

function ApplyNotifPulseRumble()
	local needRumble = false

	for _, v in pairs(NotifPulseReasons) do
		if v.RemainingRumbleCount > 0 then
			needRumble = true
			v.RemainingRumbleCount = v.RemainingRumbleCount - 1
		end
	end

	if needRumble then
		INPUT_RumbleSet(UserHandSide, 1, this.NotifPulseDuration * 0.25 * 1000)
	end

	return needRumble
end

function SetPulsesSeen()
	for _, v in pairs(NotifPulseReasons) do
		v.IsNewNotif = nil
		v.RemainingRumbleCount = 0
	end
end

function HasNewNotif()
	for _, v in pairs(NotifPulseReasons) do
		if v.IsNewNotif then
			return true
		end
	end

	return false
end

function UpdateNotifPulse(dt)
	if NotifPulseReasonsCount > 0 and IsAvailable() and (HasNewNotif() or IsInStates(0, "Opened", "Activating", "Activated", "Disactivating")) then
		if NotifPulseStarted or IsPadMode or INPUT_IsControllerInHand(UserHandSide) then
			if not NotifPulseStarted then
				NotifPulseStarted = true
				NotifPulsingTime = 0
				NotifPulseBig = HasNewNotif()

				ApplyNotifPulseRumble()
			end

			local newTime = NotifPulsingTime + dt
			local nextPulseTime = this.NotifPulseDuration + this.NotifPulseDelay

			if NotifPulsingTime < nextPulseTime and nextPulseTime <= newTime then
				local reasonsToRemove = {}

				for k, v in pairs(NotifPulseReasons) do
					v.RemainingPulsesCount = v.RemainingPulsesCount - 1

					if v.RemainingPulsesCount <= 0 then
						table.insert(reasonsToRemove, k)
					end
				end

				for _, v in pairs(reasonsToRemove) do
					RemoveNotifPulseReason(v)
				end

				if NotifPulseStarted then
					NotifPulsingTime = 0
					NotifPulseBig = HasNewNotif()

					ApplyNotifPulseRumble()
				end
			else
				NotifPulsingTime = newTime
			end

			if NotifPulsingTime then
				local cursor = math.min(NotifPulsingTime / this.NotifPulseDuration, 1)
				local radius = 0.9 * cursor
				local border = 0.005
				local position = (ScreenReferentialMatrix or CurrentHandMatrix).T:Clone()
				local buttonPosition, menuMatrix = nil
				local drawInfos = _EngineFuncs[352](DialogBox, 3)

				if drawInfos ~= nil then
					drawInfos = drawInfos.ArmoryMenu

					if drawInfos ~= nil then
						menuMatrix = drawInfos.M

						for k, pos in pairs(drawInfos.Items) do
							ButtonRelativePosition[k] = Vector4((pos.x + pos.z) / 2, (pos.y + pos.w) / 2, 0, 1)
						end
					end
				end

				local isNewNotif = nil

				for k, v in pairs(NotifPulseReasons) do
					local reasonButtonPosition = ButtonRelativePosition[k] or PrevButtonRelativePosition[k]

					if reasonButtonPosition and (not buttonPosition or reasonButtonPosition.x < buttonPosition.x) and (not isNewNotif or v.IsNewNotif) then
						buttonPosition = reasonButtonPosition
						isNewNotif = v.IsNewNotif
					end
				end

				if buttonPosition then
					if menuMatrix == nil then
						menuMatrix = _EngineFuncs[357](DialogBox, "GetMatrix", "ArmoryMenu")
					end

					if menuMatrix then
						menuMatrix.T = position:Clone()
						position = menuMatrix * buttonPosition
					end
				end

				position.w = NotifPulseBig and 50 or 10

				Draw2DSprite(position, RingTextureMediaIndex, Vector4(radius, border, 1 - EaseOutCubic(cursor, 0, 1, 1)), true, nil, RingShader)
			end
		end
	else
		NotifPulsingTime = nil
		NotifPulseStarted = nil
		NotifPulseBig = nil
	end
end

function BuildIcon(_name, _enable, _innerImageScale, _cb, _cbparam)
	local id = "button" .. _name
	local fx = FX[id]

	if not fx then
		FX[id] = {
			Scale = 1,
			Timer = 0,
			TargetScale = 1
		}
		fx = FX[id]
	end

	local scale = 0.2 * (1 + (fx.Scale - 1) / 2)
	local color = (_enable and Vector4(1, 1, 1, 1) or Vector4(1, 1, 1, 1) * 0.7) * fx.Scale
	local M = Matrix() * 1
	local callback = nil

	if _enable then
		callback = {
			FunctionName = _cb,
			LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
			Param = {
				Id = id,
				Enable = _enable,
				Param = _cbparam
			}
		}
		M.T.z = 20 * fx.Scale
	end

	local sc = {}
	local matrixTitel = Matrix() * 1
	matrixTitel.T.z = -10

	table.insert(sc, {
		Class = "TypeImage",
		Pow22 = true,
		Image = ButtonMedia.BackgroundBlue,
		Scale = scale,
		Color = color
	})
	table.insert(sc, {
		Class = "TypeImage",
		Pow22 = true,
		Image = ButtonMedia.BackgroundCircle,
		Scale = scale,
		Color = color
	})
	table.insert(sc, {
		Class = "TypeImage",
		Pow22 = true,
		Image = ButtonMedia.BackgroundCircle,
		Scale = scale,
		Color = color,
		EffectMatrix = matrixTitel
	})
	table.insert(sc, {
		Class = "TypeImage",
		Pow22 = true,
		Image = ButtonMedia[_name],
		Scale = scale * _innerImageScale,
		Color = color
	})

	if FX[id].Timer > 0 then
		local colorHover = color * 1
		colorHover.w = FX[id].Timer

		table.insert(sc, {
			Class = "TypeImage",
			Pow22 = true,
			Image = ButtonMedia[_name .. "Glow"],
			Scale = scale * _innerImageScale,
			Color = colorHover
		})
	end

	local fingerPush = not INPUT_IsNoVR()

	return {
		Width = 100,
		Class = "TypeGroup",
		StoreDrawBox = true,
		HoverFXAmplitude = 0,
		EffectMatrix = M,
		FingerPush = fingerPush,
		ExtendBorder = Vector4(10, 10, 10, 10),
		Id = id,
		Callback = callback,
		SubContents = sc
	}, fx.Scale
end

function OnEnterButton()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_MenuArmory_Arm_Select")
end

HoveredSmoothCounter = 2
HoveredFXSpeed = 0.005
CurHoveredId = nil
NextHoveredId = nil
NextHoveredCounter = 50
FX = {}

function UpdateHovered()
	local hoveredButton = nil

	if _EngineFuncs[352](DialogBox, 0) == "ArmoryMenu" then
		hoveredButton = _EngineFuncs[352](DialogBox, 2)
	end

	if hoveredButton == CurHoveredId then
		NextHoveredId = nil
		NextHoveredCounter = HoveredSmoothCounter
	elseif hoveredButton == NextHoveredId then
		NextHoveredCounter = NextHoveredCounter - 1

		if NextHoveredCounter < 0 then
			CurHoveredId = hoveredButton
			NextHoveredId = nil
			NextHoveredCounter = HoveredSmoothCounter
		end
	else
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_MenuArmory_Arm_Select")

		NextHoveredId = hoveredButton
		NextHoveredCounter = HoveredSmoothCounter
	end

	if CurHoveredId and FX[CurHoveredId] == nil then
		FX[CurHoveredId] = {
			Timer = 0,
			Scale = 1
		}
	end

	for id, fx in pairs(FX) do
		if id == CurHoveredId then
			fx.Closing = nil
			fx.Timer = math.min(1, fx.Timer + _CScript.S0920048163272665575829650234985703984() * HoveredFXSpeed)
			fx.TargetScale = 1.5

			SetInfo(id)
		else
			fx.Closing = true
			fx.Timer = math.max(0, fx.Timer - _CScript.S0920048163272665575829650234985703984() * HoveredFXSpeed)
			fx.TargetScale = CurHoveredId and 0.8 or 1
		end

		fx.Scale = fx.Scale * 0.95 + fx.TargetScale * 0.05
	end

	if CurHoveredId == nil then
		SetInfo(nil)
	end
end

PulseButtonTimer = {}

function UpdatePulseButton(_button, _fxscale, _on)
	if _on then
		PulseButtonTimer[_button.Id] = (PulseButtonTimer[_button.Id] or 0) + TIME_GetAI_DT()

		if PulseButtonTimer[_button.Id] > 1 then
			PulseButtonTimer[_button.Id] = PulseButtonTimer[_button.Id] - 1
		end

		local f = math.sin(PulseButtonTimer[_button.Id] * 3.1415) * 0.5

		if _fxscale > 1 then
			f = f * (1 - math.min(math.max(0, (_fxscale - 1) * 10), 1))
		end

		_button.SubContents[1].Color = _button.SubContents[1].Color * (1 + f)
	else
		PulseButtonTimer[_button.Id] = nil
	end
end

function PulseArmory()
	if this.IsLockerRoom then
		return false
	end

	local armoryOpenCount = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "ArmoryOpenCount")

	return armoryOpenCount == nil or armoryOpenCount == 0
end

function UpdateArmoryTickWatch()
	if PulseArmory() then
		TickWatchNotif("buttonArmory")
	else
		CancelNotifPulseReason("buttonArmory")
	end
end

function OnArmoryButtonPressed(param)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_MenuArmory_Arm_Valid")

	if param.Param == "Open" then
		_EngineFuncs[356](ArmoryLua, "TryOpenArmory")
	elseif param.Param == "Close" then
		_EngineFuncs[356](ArmoryLua, "TryCloseArmory")
	end

	if INPUT_IsNoVR() then
		OpenIntention = false

		SetState(0, "Closed")
	end
end

function BuildArmoryButton(params)
	local enabled = AreDataReadyForArmory and not params.IsBoxSpawned

	if _EngineFuncs[352](WORLDIA, 30) and (not params.ButtonParam or params.ButtonParam ~= "Close") then
		enabled = false
	end

	if params.ButtonParam == nil then
		enabled = false
	end

	local icon = params.OutsideArmory and "Armory" or "BackLobby"
	local result, fxscale = BuildIcon(icon, enabled, 0.7, "OnArmoryButtonPressed", params.ButtonParam)

	UpdatePulseButton(result, fxscale, PulseArmory())

	local newresult = {
		VAlignContent = "top",
		HAlignContent = "left",
		Class = "TypeGroup",
		StoreDrawBox = true,
		SubContents = {
			result,
			{
				Class = "TypeImage",
				Image = IconNew,
				Scale = params.ShowNewIcon and 0.1 or 0,
				OffsetDraw = Vector4(-15, 15)
			}
		}
	}
	local transfert = {
		"FingerPush",
		"EffectMatrix",
		"Id",
		"Callback",
		"HoverFXAmplitude"
	}

	for _, var in ipairs(transfert) do
		if result[var] then
			newresult[var] = result[var]
			result[var] = nil
		end
	end

	return newresult
end

function GetLocalGiftLua()
	return _EngineFuncs[357](MAN_VAR, "GetLocalPlayerGift")
end

function LocalGiftShow(value)
	tag = {
		cashback = 0
	}

	for i, reward in ipairs(value.rewards) do
		tag["itemType" .. i] = reward.goodyType
		tag["itemId" .. i] = reward.goodyId
		tag["itemDup" .. i] = reward.isDuplicate
		tag["itemCashback" .. i] = reward.cashback
		tag.cashback = tag.cashback + (reward.cashback or 0)
	end

	TRACK_SendTag("item.loot", tag)

	local luaGift = GetLocalGiftLua()

	if luaGift then
		_EngineFuncs[359](luaGift, "Show", value)
	end
end

function IsLocalGiftActive()
	local luaGift = GetLocalGiftLua()

	if not luaGift then
		return false
	end

	local result = _EngineFuncs[357](luaGift, "IsBoxActive")

	if result == nil then
		result = true
	end

	return result
end

function IsLocalGiftNotifAlreadyDone()
	local luaGift = GetLocalGiftLua()

	if not luaGift then
		return true
	end

	local result = _EngineFuncs[357](luaGift, "BoxAvailableNotifDone")

	if result == nil then
		result = true
	end

	return result
end

function SetLocalGiftNotifDone()
	local luaGift = GetLocalGiftLua()

	if not luaGift then
		return true
	end

	_EngineFuncs[358](luaGift, "BoxAvailableNotifDone", true)
end

function PulseCoins()
	if this.IsLockerRoom then
		return false
	end

	local outsideArmory = not ArmoryLua or _EngineFuncs[357](ArmoryLua, "GetState", 0) == "Closed"

	if not outsideArmory then
		return false
	end

	if IsLocalGiftNotifAlreadyDone() then
		return false
	end

	if _EngineFuncs[352](WORLDIA, 30) then
		return false
	end

	return LootBoxCount and LootBoxCount > 0
end

function UpdateCoinsTickWatch()
	if PulseCoins() then
		TickWatchNotif("buttonLootBox")
	else
		CancelNotifPulseReason("buttonLootBox")
	end
end

function OnLootBoxPressed()
	WaitLootBoxConfirmation = true

	SetLocalGiftNotifDone()
end

function BuildLootBoxButton(params)
	if _CScript.S06941634690973393223984402349857() then
		return
	end

	if this.IsLockerRoom then
		return nil
	end

	if not params.OutsideArmory then
		return nil
	end

	local enabled = true

	if LootBoxCount == nil or LootBoxCount <= 0 then
		enabled = false
	end

	if WaitLootBoxOnlineConfirmation then
		enabled = false
	end

	if params.IsBoxSpawned then
		enabled = false
	end

	if WaitLootBoxConfirmation then
		enabled = false
	end

	if _EngineFuncs[352](WORLDIA, 30) then
		enabled = false
	end

	LobbyManagerLUA = _EngineFuncs[352](this.World, 37)

	if not LobbyManagerLUA then
		enabled = false
	else
		local podOpened = _EngineFuncs[357](LobbyManagerLUA, "IsGatePodOpened")

		if not podOpened then
			enabled = false
		end
	end

	local result, fxscale = BuildIcon("LootBox", enabled, 0.7, "OnLootBoxPressed")
	local text = tostring(LootBoxCount)

	table.insert(result.SubContents, {
		Class = "TypeText",
		Text = text,
		Color = Vector4(0.1, 0.1, 0.8, 4) * fxscale,
		TextOffsetDraw = Vector4(30, -20, 0, 0) * fxscale,
		Scale = 0.8 * fxscale
	})
	UpdatePulseButton(result, fxscale, PulseCoins())

	return result
end

function PulseFriends()
	if this.IsLockerRoom then
		return false
	end

	if not FriendsTeamMode then
		return false
	end

	local result = _EngineFuncs[357](ManNet, "NETMODE_PulseInvite")

	return result
end

function UpdateFriendsTickWatch()
	if PulseFriends() then
		TickWatchNotif("buttonFriends")
	else
		CancelNotifPulseReason("buttonFriends")
	end
end

function OnFriendsButtonPressed(params)
	if ShowListMode() ~= 0 then
		if FriendListDialogBox then
			OnFriendListClosed()
		else
			OnInvitationListClosed()

			local screenScale = math.max(0.1, _CScript.S026414473385570074520150023498(0, 0.8, OpeningCursor) + _CScript.S026414473385570074520150023498(0, 0.2, ActivatingCursor))
			FriendListDialogBox = BuildFriendListDialogBox(GetCurrentScreenMatrix(), screenScale, IsInStates(0, "Activated"))
		end

		return
	end

	_EngineFuncs[356](ManGame, "AddMenuPlayers", true, INPUT_IsNoVR())
end

function BuildFriendsButton(params)
	if this.IsLockerRoom then
		return nil
	end

	if _CScript.S06961755759766206358600902349857() then
		return nil
	end

	local result, fxscale = BuildIcon("Friends", true, 0.8, "OnFriendsButtonPressed")

	UpdatePulseButton(result, fxscale, PulseFriends())

	return result
end

function OnInvitationButtonPressed(params)
	if ShowListMode() ~= 0 then
		if InvitationListDialogBox then
			OnInvitationListClosed()
		else
			OnFriendListClosed()

			local screenScale = math.max(0.1, _CScript.S026414473385570074520150023498(0, 0.8, OpeningCursor) + _CScript.S026414473385570074520150023498(0, 0.2, ActivatingCursor))
			InvitationListDialogBox = BuildInvitationListDialogBox(GetCurrentScreenMatrix(), screenScale, IsInStates(0, "Activated"))
		end

		return
	end

	_EngineFuncs[356](ManGame, "AddMenuInvitations", INPUT_IsNoVR())
end

function BuildInvitationButton(params)
	if this.IsLockerRoom then
		return nil
	end

	local ReceivedInvitations = _EngineFuncs[357](ManNet, "ReceivedInvitation_Number")
	local enabled = ReceivedInvitations > 0
	local result, fxscale = BuildIcon("Letter", enabled, 0.8, "OnInvitationButtonPressed")
	local text = ReceivedInvitations > 9 and "9+" or tostring(ReceivedInvitations)

	table.insert(result.SubContents, {
		Class = "TypeText",
		Text = text,
		Color = Vector4(0.1, 0.1, 0.8, 4) * fxscale,
		TextOffsetDraw = Vector4(30, -20, 0, 0) * fxscale,
		Scale = 0.8 * fxscale
	})

	return result
end

function BuildIconsLine(params)
	local sc = {}
	local child = BuildArmoryButton(params)

	if child ~= nil then
		table.insert(sc, child)
	end

	child = BuildFriendsButton(params)

	if child ~= nil then
		table.insert(sc, child)
	end

	child = BuildInvitationButton(params)

	if child ~= nil then
		table.insert(sc, child)
	end

	child = BuildLootBoxButton(params)

	if child ~= nil then
		table.insert(sc, child)
	end

	return {
		HAlign = "left",
		Height = 115,
		Class = "TypeGroup_H",
		SubContents = sc
	}
end

function BuildChallengeList()
	if not ChallengesList then
		return
	end

	local id = "challengelist"
	local fx = FX[id]

	if not fx then
		FX[id] = {
			Scale = 1,
			Timer = 0,
			TargetScale = 1
		}
		fx = FX[id]
	end

	sc = {}

	for id, challenge in pairs(ChallengesList) do
		local prog = " (" .. tostring(challenge.Value) .. " / " .. challenge.Target .. ")"
		local text = LOC(challenge.TextLocID, challenge.Target) .. prog

		table.insert(sc, {
			Class = "TypeText",
			Text = text,
			Color = Vector4(1, 1, 1, 1) * fx.Scale,
			Scale = 0.5 * fx.Scale
		})
	end

	if #sc == 0 then
		return
	end

	return {
		Class = "TypeGroup_V",
		HAlignContent = "left",
		SubContents = sc
	}
end

function BuildCoinsLine(params)
	local m = Matrix() * 1
	m.T.z = -20
	m.T.y = -20
	m.T.x = 20

	_FFILocalFuncs[153](m, "I", -math.pi / 20)

	local matrixBackframe = Matrix() * 1
	matrixBackframe.T.z = 10
	local scale = PlayCoinsSequenceCounterScale

	return {
		HAlign = "left",
		Class = "TypeGroup_H",
		SubContents = {
			{
				Class = "TypeGroup",
				Width = 50
			},
			{
				Class = "TypeGroup",
				EffectMatrix = m,
				SubContents = {
					{
						Class = "TypeImage",
						Pow22 = true,
						Scale = 0.8,
						Image = ButtonMedia.CoinBackground
					},
					{
						HAlign = "left",
						Class = "TypeGroup_H",
						SubContents = {
							{
								Class = "TypeImage",
								Scale = 0.15,
								Image = CoinImage
							},
							{
								Class = "TypeGroup",
								Width = 5
							},
							{
								Class = "TypeText",
								Text = LOCfloat(tostring(math.floor(CurrentCoinsCount))) .. " ",
								Scale = 0.7 * scale,
								TextOffsetDraw = Vector4(0, 2, 0, 0)
							},
							{
								Class = "TypeText",
								Text = LOC("WATCH_COINS"),
								Scale = 0.7 * LOCrelativeScale(),
								TextOffsetDraw = Vector4(0, 2, 0, 0)
							}
						}
					},
					{
						Scale = 0.8,
						Class = "TypeImage",
						Pow22 = true,
						Image = ButtonMedia.CoinBackground,
						EffectMatrix = matrixBackframe
					}
				}
			}
		}
	}
end

local function GetButtonText(id, params)
	if id == "buttonArmory" or id == "buttonBackLobby" then
		if params.ButtonText == nil then
			return ""
		end

		return _EngineFuncs[28](params.ButtonText or "")
	elseif id == "buttonLootBox" then
		return _EngineFuncs[28](LOC("WATCH_LOOTBOX"))
	elseif id == "buttonFriends" then
		return _EngineFuncs[28](LOC("MENU_PLAYERS") .. " / " .. LOC("MENU_FRIENDS"))
	elseif id == "buttonLetter" then
		return _EngineFuncs[28](LOC("MENU_INVITATIONS"))
	end
end

local function GetButtonPosition(id)
	if id == "buttonArmory" then
		return 0
	elseif id == "buttonFriends" then
		return 60
	elseif id == "buttonLetter" then
		return 170
	elseif id == "buttonLootBox" then
		return 230
	end
end

HoveredInfo = {}

function SetInfo(_id)
	if _id == HoveredInfo.Id then
		return
	end

	HoveredInfo.Id = _id
end

InfoLineColor = Vector4()
InfoLinePosition = 0

function BuildInfoLine(params)
	local text = nil

	if not WaitLootBoxConfirmation then
		text = GetButtonText(HoveredInfo.Id, params)
	end

	local color = Vector4()

	if text ~= nil then
		color = Vector4(1, 1, 1, 1)
		HoveredInfo.LastText = text
	else
		text = HoveredInfo.LastText
	end

	color = _FFILocalFuncs[163](InfoLineColor, color, _CScript.S0920048163272665575829650234985703984() * HoveredFXSpeed)
	InfoLineColor = color
	local pos = InfoLinePosition
	local newPos = GetButtonPosition(HoveredInfo.Id)

	if newPos ~= nil then
		pos = newPos
	end

	local rr = _CScript.S0920048163272665575829650234985703984() * HoveredFXSpeed
	InfoLinePosition = InfoLinePosition * (1 - rr) + pos * rr
	local m = Matrix() * 1
	m.T.z = 50
	local m2 = Matrix() * 1
	m2.T.z = -9

	_FFILocalFuncs[153](m, "I", math.pi / 5)

	return {
		HAlign = "left",
		Class = "TypeGroup_H",
		SubContents = {
			{
				Class = "TypeGroup",
				Width = InfoLinePosition
			},
			{
				Class = "TypeGroup",
				EffectMatrix = m,
				SubContents = {
					{
						Scale = 1.2,
						Class = "TypeImage",
						Pow22 = true,
						Image = ButtonMedia.InfoBackground,
						Color = color,
						EffectMatrix = m2
					},
					{
						Class = "TypeText",
						Text = text,
						Scale = 0.7 * InfoLineColor.w * InfoLineColor.w,
						TextOffsetDraw = Vector4(0, 2, 0, 0),
						Color = Vector4(0, 0.68, 1, 0.9)
					}
				}
			}
		}
	}
end

function DoConfirmationDialogCancel()
	WaitLootBoxConfirmation = false
end

function DoConfirmationDialogOK()
	WaitLootBoxConfirmation = false
	WaitLootBoxOnlineConfirmation = true

	_EngineFuncs[142](OnLootBoxValidatedBuy)
	_EngineFuncs[347]("AI_ARMORYTABLET", "ONLINE_UseLootbox")
end

function OnLootBoxValidatedBuy(err, value)
	WaitLootBoxOnlineConfirmation = false

	_EngineFuncs[347]("AI_ARMORYTABLET", "ONLINE_UseLootboxResponse", err, value)

	if not err then
		TRP_ValidTrophy(14, value and value.rewards and #value.rewards or 0)
		LocalGiftShow(value)

		if IsPadMode and UserLua then
			_EngineFuncs[356](UserLua, "ToggleWatch", true)
		end
	end
end

function BuildLootBoxConfirmation(sc)
	local scale = 0.7
	local text = LOC("MENU_CONFIRMATION_LOOTBOX_REWARD")
	local fingerpush = not INPUT_IsNoVR()

	table.insert(sc, {
		Class = "TypeGroup_H",
		SubContents = {
			{
				Class = "TypeGroup",
				Width = 50
			},
			{
				Class = "TypeGroup_V",
				Height = 115,
				SubContents = {
					{
						Class = "TypeGroup",
						Width = 400,
						Height = 60,
						SubContents = {
							{
								Class = "TypeText",
								AdaptToParent = true,
								Text = text,
								Scale = scale
							}
						}
					},
					{
						Class = "TypeGroup_H",
						SubContents = {
							{
								Class = "TypeButtonChevron",
								Id = "buttonLootBoxNo",
								Callback = {
									OnCursorEnter = "OnEnterButton",
									FunctionName = "DoConfirmationDialogCancel",
									LuaIndex = _CScript.S03770792633994897650922102349857039842514()
								},
								Text = LOC("MENUSPEC_No"),
								Scale = scale,
								FingerPush = fingerpush
							},
							{
								Class = "TypeGroup",
								Width = 50
							},
							{
								Class = "TypeButtonChevron",
								Id = "buttonLootBoxYes",
								Callback = {
									OnCursorEnter = "OnEnterButton",
									FunctionName = "DoConfirmationDialogOK",
									LuaIndex = _CScript.S03770792633994897650922102349857039842514()
								},
								Text = LOC("MENUSPEC_Yes"),
								Scale = scale,
								FingerPush = fingerpush
							}
						}
					}
				}
			}
		}
	})
end

function BuildDialogBox(referentialMatrix, scale, allowInteraction, noSignal)
	local params = {}

	if allowInteraction == nil then
		allowInteraction = false
	end

	if ArmoryLua then
		local state = _EngineFuncs[357](ArmoryLua, "GetState", 0)
		local closeButtonText = LOC("ARMORY_LobbyButton")

		if this.IsLockerRoom then
			closeButtonText = LOC("ARMORY_BackButton")
		end

		if state == "Closed" then
			params.ButtonText = LOC("ARMORY_ArmoryButton")
			params.ButtonParam = "Open"
			params.ShowNewIcon = HasUnseenReward
			params.OutsideArmory = true
		elseif state == "Opening" then
			params.ButtonText = closeButtonText
			allowInteraction = false
		elseif state == "Closing" then
			params.ButtonText = LOC("ARMORY_ArmoryButton")
			allowInteraction = false
		elseif state == "Opened" or INPUT_IsNoVR() and state == "Switch" then
			params.ButtonText = closeButtonText
			params.ButtonParam = "Close"
		else
			params.ButtonText = closeButtonText
			allowInteraction = false
		end
	end

	params.IsBoxSpawned = IsLocalGiftActive()
	local selectedId = nil
	local sc = {}

	table.insert(sc, BuildInfoLine(params))
	table.insert(sc, {
		Class = "TypeGroup",
		Height = 10
	})

	if WaitLootBoxConfirmation then
		BuildLootBoxConfirmation(sc)

		selectedId = "buttonLootBoxNo"
	elseif noSignal then
		table.insert(sc, {
			Class = "TypeGroup",
			Width = 400,
			SubContents = {
				{
					Class = "TypeText",
					Scale = 0.8,
					Text = LOC("WATCH_NO_SIGNAL")
				}
			}
		})
	elseif not PlayCoinsSequence then
		local iconsLine = BuildIconsLine(params)

		table.insert(sc, iconsLine)

		for i, child in ipairs(iconsLine.SubContents) do
			if child.Id == "buttonBackLobby" then
				selectedId = "buttonBackLobby"

				break
			end

			if child.Callback then
				if PulseButtonTimer[child.Id] then
					selectedId = child.Id

					break
				end

				selectedId = selectedId or child.Id
			end
		end

		if this.IsLockerRoom then
			local cl = BuildChallengeList()

			if cl then
				table.insert(iconsLine.SubContents, cl)
			end
		end
	end

	if _CScript.S06941634690973393223984402349857() or this.IsLockerRoom then
		table.insert(sc, {
			Class = "TypeGroup",
			Height = 60
		})
	else
		table.insert(sc, {
			Class = "TypeGroup",
			Height = 10
		})
		table.insert(sc, BuildCoinsLine(params))
	end

	local allowLeftTouch = false
	local allowRightTouch = true

	if UserHandSide == 2 then
		allowLeftTouch = true
		allowRightTouch = false
	end

	local matrixBackframe = Matrix() * 1
	matrixBackframe.T.z = 10
	matrixBackframe.T.x = 60
	local color = PlayCoinsSequence and Vector4(1, 1, 1, 1) * (1 - PlayCoinsSequenceTransitionCursor) or nil
	local groupsc = nil
	groupsc = {
		{
			HAlign = "left",
			Class = "TypeGroup_H",
			SubContents = {
				{
					Class = "TypeGroup",
					Width = 50
				},
				{
					Class = "TypeImage",
					Pow22 = true,
					Scale2 = Vector2(1.05, 1),
					Image = WatchBackground,
					Color = color
				}
			}
		},
		{
			HAlign = "left",
			Class = "TypeGroup_H",
			SubContents = {
				{
					Class = "TypeImage",
					Pow22 = true,
					Scale2 = Vector2(1.05, 1),
					Image = WatchBackgroundFrame,
					Color = color,
					EffectMatrix = matrixBackframe
				}
			}
		},
		{
			HAlign = "left",
			Class = "TypeGroup_H",
			SubContents = {
				{
					Class = "TypeGroup",
					Width = 110
				},
				{
					Class = "TypeGroup_V",
					SubContents = sc
				}
			}
		}
	}
	local M = referentialMatrix * scale * 0.1
	local DF = 5
	M = M * 0.5

	if INPUT_IsNoVR() then
		return {
			RoundBorderRadius = 4,
			Id = "ArmoryMenu",
			SilentOpeningAndClosing = true,
			Class = "TypeGroup",
			AllowBWEffect = false,
			MatrixOffset = Matrix() * 2,
			SubContents = groupsc,
			SelectedId = selectedId
		}
	end

	local dialogBox = {
		RoundBorderRadius = 4,
		Id = "ArmoryMenu",
		VOffset = 0,
		Class = "TypeGroup",
		AllowBWEffect = false,
		Use3DTouchInput = true,
		SilentOpeningAndClosing = true,
		MatrixOffset = M,
		AllowInteraction = allowInteraction,
		AllowLeftTouch = allowLeftTouch,
		AllowRightTouch = allowRightTouch,
		DisplayFlags = DF,
		SubContents = groupsc,
		SelectedId = selectedId
	}

	return dialogBox
end

function AttachListDialogBoxToWatch(db, referentialMatrix, scale, allowInteraction)
	local allowLeftTouch = false
	local allowRightTouch = true

	if UserHandSide == 2 then
		allowLeftTouch = true
		allowRightTouch = false
	end

	db.MatrixOffset = referentialMatrix * scale * 0.08 * 0.5

	if ShowListMode() == 2 then
		db.MatrixOffset.T = db.MatrixOffset.T + db.MatrixOffset.J * 500
		db.MatrixOffset.T = db.MatrixOffset.T + db.MatrixOffset.K * 200

		_FFILocalFuncs[153](db.MatrixOffset, "I", math.pi / 6)
	end

	db.Priority = 5
	db.DisplayFlags = 5
	db.AllowInteraction = allowInteraction
	db.AllowLeftTouch = allowLeftTouch
	db.AllowRightTouch = allowRightTouch
end

FriendListDialogBox = nil
UsePlayerList = true

function BuildFriendListDialogBox(referentialMatrix, scale, allowInteraction)
	local params = {
		Id = "Watch_DialogFriends",
		Priority = 15,
		Callbacks = {
			OnClosed = "OnFriendListClosed",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		}
	}

	if ShowListMode() == 2 then
		params.NoExitButton = true
	end

	if UsePlayerList then
		params.ShowFriends = true
		params.ConfirmDBInPlace = true
		FriendListDialogBoxPrefix = "DBPlayers"
	else
		FriendListDialogBoxPrefix = "DBFriends"
	end

	local db = _EngineFuncs[359](ManDialogBoxes, FriendListDialogBoxPrefix .. "_Create", params)
	db.JustCreated = true

	AttachListDialogBoxToWatch(db, referentialMatrix, scale, allowInteraction)

	return db
end

function UpdateFriendListDialogBox(referentialMatrix, scale, allowInteraction)
	local newdb = _EngineFuncs[359](ManDialogBoxes, FriendListDialogBoxPrefix .. "_Update")

	if newdb then
		FriendListDialogBox = newdb
	elseif FriendListDialogBox.JustCreated then
		FriendListDialogBox.JustCreated = nil
		newdb = FriendListDialogBox
	else
		newdb = {
			KeepOld = true,
			Id = FriendListDialogBox.Id
		}
	end

	AttachListDialogBoxToWatch(newdb, referentialMatrix, scale, allowInteraction)

	return newdb
end

function OnFriendListClosed()
	if FriendListDialogBox then
		_EngineFuncs[359](ManDialogBoxes, FriendListDialogBoxPrefix .. "_Destroy")

		FriendListDialogBox = nil
	end
end

InvitationListDialogBox = nil

function BuildInvitationListDialogBox(referentialMatrix, scale, allowInteraction)
	local invitations = _EngineFuncs[357](ManNet, "ReceivedInvitations")
	local params = {
		Id = "Watch_DialogInvitation",
		OnlyInvitations = true,
		Invitations = invitations,
		Callbacks = {
			OnClosed = "OnInvitationListClosed",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		}
	}

	if ShowListMode() == 2 then
		params.NoExitButton = true
	end

	local db = _EngineFuncs[359](ManDialogBoxes, "DBFriends_Create", params)

	AttachListDialogBoxToWatch(db, referentialMatrix, scale, allowInteraction)

	return db
end

function UpdateInvitationListDialogBox(referentialMatrix, scale, allowInteraction)
	local newdb = _EngineFuncs[359](ManDialogBoxes, "DBFriends_Update", InvitationListDialogBox)

	if newdb then
		InvitationListDialogBox = newdb
	end

	AttachListDialogBoxToWatch(InvitationListDialogBox, referentialMatrix, scale, allowInteraction)
end

function OnInvitationListClosed()
	if InvitationListDialogBox then
		_EngineFuncs[359](ManDialogBoxes, "DBFriends_Destroy")

		InvitationListDialogBox = nil
	end
end

function UpdateWatch(dt)
	local angleOffsetOnJ = -math.pi * 0.5
	local angleOffsetOnK = -math.pi / 20
	local tabletAnchorOffset = -Vector4(10, 3, 5)

	if UserHandSide == 2 then
		angleOffsetOnJ = -angleOffsetOnJ
		angleOffsetOnK = -angleOffsetOnK
		tabletAnchorOffset.x = -tabletAnchorOffset.x
		tabletAnchorOffset.z = tabletAnchorOffset.z + 4
	end

	if IsCurrentUserReady then
		local referentialMatrix = CurrentHandMatrix:Clone()
		referentialMatrix.T = referentialMatrix.T + CurrentHandMatrix * tabletAnchorOffset
		referentialMatrix = _FFILocalFuncs[153](referentialMatrix, "J", angleOffsetOnJ)
		referentialMatrix = _FFILocalFuncs[153](referentialMatrix, "K", math.pi + angleOffsetOnK)

		if PlayCoinsSequence then
			referentialMatrix = ComputeForwardMatrix(referentialMatrix, PlayCoinsSequenceTransitionCursor)
		end

		UpdateArmoryTickWatch()
		UpdateFriendsTickWatch()
		UpdateCoinsTickWatch()

		ScreenReferentialMatrix = referentialMatrix
	end

	StateUpdate[0]()

	if WaitLootBoxConfirmation and _EngineFuncs[352](WORLDIA, 30) then
		WaitLootBoxConfirmation = false

		OnFriendListClosed()
		OnInvitationListClosed()
	end

	if not IsInStates(0, "Closed") and ScreenReferentialMatrix then
		local screenScale = math.max(0.1, _CScript.S026414473385570074520150023498(0, 0.8, OpeningCursor) + _CScript.S026414473385570074520150023498(0, 0.2, ActivatingCursor))
		showList = false

		if FriendListDialogBox then
			showList = true
			local result = UpdateFriendListDialogBox(ScreenReferentialMatrix, screenScale, IsInStates(0, "Activated"))

			ADD_DialogBox(result, 5)
		elseif InvitationListDialogBox then
			showList = true

			UpdateInvitationListDialogBox(ScreenReferentialMatrix, screenScale, IsInStates(0, "Activated"))
			ADD_DialogBox(InvitationListDialogBox, 5)
		end

		if not showList or ShowListMode() == 2 then
			local dialogBox = BuildDialogBox(ScreenReferentialMatrix, screenScale, IsInStates(0, "Activated") and not PlayCoinsSequence, IsInStates(0, "OpeningNoSignal", "OpenedNoSignal", "ClosingNoSignal"))

			if INPUT_IsNoVR() then
				Mode2DWatchOpened = true

				_EngineFuncs[359](ManDialogBoxes, "MDB_OpenOrUpdate", dialogBox)
			else
				ADD_DialogBox(dialogBox, 5)
			end
		end

		_CScript.S08550122798525662615856702349857039842514(WatchBackgroundFBX, 0, ScreenReferentialMatrix * screenScale)
		_EngineFuncs[286](WatchBackgroundFBX)
		AddFBXToScene(WatchBackgroundFBX)
		UpdateHovered()
	elseif Mode2DWatchOpened then
		Mode2DWatchOpened = nil

		_EngineFuncs[359](ManDialogBoxes, "MDB_RemoveAll")
	end

	if ScreenReferentialMatrix and this.SndID then
		_CScript.S09070326096332005113306202349857039842514(this.SndID, ScreenReferentialMatrix.T, ScreenReferentialMatrix.J)
	end
end

function DestroyMe()
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), 100)
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), 180)
	_EngineFuncs[359](this.World, "WORLD_AI_RegisterDestroy", this.SceneId)
end

function OnChallengesUpdated(challengesList)
	ChallengesList = challengesList
end

function SetPlayerLua(playerLua, handSide)
	if playerLua ~= UserLua then
		if UserLua then
			_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", UserLua, "DestroyMe")

			if UserIsMaster then
				_EngineFuncs[356](MAN_PROGRESSION, "UnregisterOnChallengesUpdatedCallback", _CScript.S03770792633994897650922102349857039842514())

				ChallengesList = nil
			end

			UserLua = nil
			UserNetID = nil
			UserPlayerID = nil
			UserIsMaster = nil
			UserSceneMediaIndex = nil
			CurrentHandMatrix = nil
			OtherHandMatrix = nil
			CurrentHeadMatrix = nil
			IsCurrentUserReady = false
		end

		if playerLua then
			UserLua = playerLua
			UserNetID = LUA_GetNetID(playerLua)
			UserPlayerID = _EngineFuncs[352](playerLua, 24)
			UserIsMaster = UserPlayerID == PID_GetRealLocalPlayerID()

			if UserIsMaster then
				_EngineFuncs[356](MAN_PROGRESSION, "RegisterOnChallengesUpdatedCallback", _CScript.S03770792633994897650922102349857039842514(), "OnChallengesUpdated")
			end

			_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", playerLua, "DestroyMe")

			UserSceneMediaIndex = LUA_GetSceneMediaIndex(playerLua)
		end
	end
end

function SetHandSide(handSide)
	if handSide ~= UserHandSide then
		if handSide == 2 then
			UserHandSide = 2
			UserOtherHandSide = 1
		else
			UserHandSide = 1
			UserOtherHandSide = 2
		end
	end
end

function OnWatchAttached(playerLua, isRespawn)
	local handSide = 1

	if _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "LeftHanded") then
		handSide = 2
	end

	SetPlayerLua(playerLua)
	SetHandSide(handSide)

	if not isRespawn then
		TickWatchNotif("Spawn", true, 1)
	end
end

function TickWatchNotif(reason, ignoreRumble, pulsesCount)
	AddNotifPulseReason(reason or "Default", ignoreRumble, pulsesCount)
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) * 1 / (factor + dt)
end

function UpdateCoinsSequence(dt)
	local introDuration = 0.4
	local outroDuration = 0.4
	local sequenceDuration = 1.2
	local counterScale = 1.2
	local dampFactor = 0.03

	if PlayCoinsSequence then
		if CurrentCoinsCount == TargetCoinsCount then
			PlayCoinsSequenceTransitionCursor = math.max(PlayCoinsSequenceTransitionCursor - dt / outroDuration, 0)
			PlayCoinsSequenceCounterScale = DampIIR(PlayCoinsSequenceCounterScale, 1, dampFactor, dt)

			if PlayCoinsSequenceTransitionCursor == 0 then
				PlayCoinsSequence = false
				PlayCoinsSequenceCounterScale = 1
			end
		elseif PlayCoinsSequenceTransitionCursor < 1 then
			PlayCoinsSequenceTransitionCursor = math.min(PlayCoinsSequenceTransitionCursor + dt / introDuration, 1)
		else
			PlayCoinsSequenceTime = PlayCoinsSequenceTime + dt
			CurrentCoinsCount = _CScript.S026414473385570074520150023498(PlayCoinsSequenceOriginCount, TargetCoinsCount, math.min(PlayCoinsSequenceTime / sequenceDuration, 1))

			if PlayCoinsSequenceCounterScale < 1.01 then
				PlayCoinsSequenceCounterScale = counterScale
			else
				PlayCoinsSequenceCounterScale = DampIIR(PlayCoinsSequenceCounterScale, 1, dampFactor, dt)
			end
		end
	end
end

function ComputeForwardMatrix(targetReferentialMatrix, transitionCursor)
	local headMat = _EngineFuncs[352](UserLua, 7)
	local forwardPosition = headMat.T + headMat * Vector4(5, -10, -70)
	local forwardMatrix = _FFILocalFuncs[151](forwardPosition)
	forwardMatrix.K = (headMat.T - forwardPosition):Normalize()
	forwardMatrix.J = _FFILocalFuncs[124](Vector4(0, 0, 1), forwardMatrix.K)
	forwardMatrix.I = forwardMatrix.J^forwardMatrix.K
	local scale = 2

	if transitionCursor < 1 then
		local cursor = EaseInOutCubic(transitionCursor, 0, 1, 1)
		targetReferentialMatrix = _FFILocalFuncs[156](targetReferentialMatrix, forwardMatrix * scale, cursor)
	else
		targetReferentialMatrix = forwardMatrix * scale
	end

	return targetReferentialMatrix
end

function IsCameraInCurrentHandFov(halfFov)
	if not IsCurrentUserReady then
		return false
	end

	local handAxis = -CurrentHandMatrix.I

	if UserHandSide == 2 then
		handAxis = CurrentHandMatrix.I
	end

	local angle = math.acos(_CScript.S0993150753276578927074420234985(handAxis, CurrentHeadMatrix.K))

	if halfFov < angle then
		return false
	end

	return true
end

function GetCurrentScreenMatrix()
	return ScreenReferentialMatrix
end

function IsOtherHandInRange(range, halfFov)
	if not IsCurrentUserReady then
		return false
	end

	local grabbedObject = _EngineFuncs[357](UserLua, "GetGrabbedObject", UserOtherHandSide)

	if grabbedObject then
		return false
	end

	if FriendListDialogBox or InvitationListDialogBox then
		local lastFocus = _EngineFuncs[352](DialogBox, 0)

		if lastFocus == "Watch_DialogFriends" or lastFocus == "Watch_DialogInvitation" then
			return true
		end
	end

	if IsPadMode then
		if not OpenIntention then
			return false
		end
	else
		local sqrDistance = (OtherHandMatrix.T - GetCurrentScreenMatrix().T):SqrNorm()

		if sqrDistance > range * range then
			return false
		end

		local angle = math.acos(_CScript.S0993150753276578927074420234985(-OtherHandMatrix.K, (GetCurrentScreenMatrix().T - OtherHandMatrix.T):Normalize()))

		if halfFov and halfFov < angle then
			return false
		end
	end

	return true
end

function IsAvailable(ignoreGrabbedObject)
	if not IsCurrentUserReady or not IsPadMode and not INPUT_IsControllerInHand(UserHandSide) then
		return false
	end

	if MainMenuOpened then
		return false
	end

	if INPUT_IsNoVR() and not _EngineFuncs[357](ManDialogBoxes, "MDB_CanOpenMenu") then
		return false
	end

	if this.IsLockerRoom and (not UserPlayerID or not _EngineFuncs[357](MAN_VAR, "GetPlayerInLockerRoom", UserPlayerID)) then
		return false
	end

	local grabbedObject = not ignoreGrabbedObject and _EngineFuncs[357](UserLua, "GetGrabbedObject", UserHandSide) or nil

	if grabbedObject and grabbedObject.lua and _EngineFuncs[357](grabbedObject.lua, "IsArmoryWatchForbidden") then
		return false
	end

	return true
end

function CanOpen()
	if not IsAvailable() then
		return false
	end

	if OpenIntention == false then
		return false
	end

	if not PlayCoinsSequence and OpenIntention ~= true and not IsCameraInCurrentHandFov(this.OpeningTriggerHalfFov) and not HasNewNotif() then
		return false
	end

	return true
end

function CanClose()
	if not IsAvailable() then
		return true
	end

	if OpenIntention == false then
		return true
	end

	local triggerHalfFov = this.ClosingTriggerHalfFov

	if FriendListDialogBox or InvitationListDialogBox then
		triggerHalfFov = triggerHalfFov * 1.25
	end

	if not PlayCoinsSequence and OpenIntention ~= true and not IsCameraInCurrentHandFov(triggerHalfFov) and not HasNewNotif() then
		return true
	end

	return false
end

function ClosedEnter()
	_EngineFuncs[387](284, "Closed")
end

function ClosedUpdate()
	if INPUT_IsNoVR() then
		if INPUT_IsButtonJustPressed(3, 32) then
			OpenIntention = true

			if CanOpen() then
				SetState(0, "Opened")
				_EngineFuncs[387](209)
			else
				OpenIntetion = false
			end
		end

		return
	end

	if CanOpen() then
		SetState(0, "Opening")
	elseif OpenIntention == true then
		SetState(0, "OpeningNoSignal")
	end
end

function ClosedExit()
	return
end

function OpeningEnter()
	NoSignal = noSignal

	_EngineFuncs[387](284, "Opening")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_MenuArmory_Arm_Open")

	HasUnseenReward = _EngineFuncs[357](MAN_PROGRESSION, "HasUnseenReward")
end

function OpeningUpdate()
	local transitionDone = true
	local openingDuration = OpeningDurationOverride or this.OpeningDuration

	if openingDuration > 0 then
		OpeningCursor = math.min(OpeningCursor + CurrentDT / openingDuration, 1)
		transitionDone = OpeningCursor >= 1
	end

	if transitionDone then
		SetState(0, "Opened")
	elseif CanClose() then
		SetState(0, "Closing")
	end
end

function OpeningExit()
	return
end

WaitLootBoxConfirmation = false

function OpenedEnter()
	_EngineFuncs[387](284, "Opened")

	WaitLootBoxConfirmation = false

	OnFriendListClosed()
	OnInvitationListClosed()
end

function OpenedUpdate()
	if INPUT_IsNoVR() then
		if INPUT_IsButtonJustPressed(3, 32) then
			OpenIntention = false

			if CanClose() then
				SetState(0, "Closed")
			end
		end

		if not _EngineFuncs[357](ManDialogBoxes, "MDB_CanOpenMenu") then
			OpenIntention = false

			if CanClose() then
				SetState(0, "Closed")
			end
		end

		return
	end

	if IsCameraInCurrentHandFov(this.OpeningTriggerHalfFov) then
		SetPulsesSeen()
	end

	if CanClose() then
		SetState(0, "Closing")
	elseif IsOtherHandInRange(this.ActivatingTriggerRange, this.ActivatingTriggerHalfFov) then
		SetState(0, "Activating")
	end
end

function OpenedExit()
	if INPUT_IsNoVR() then
		_EngineFuncs[387](302)
	end

	WaitLootBoxConfirmation = false

	OnFriendListClosed()
	OnInvitationListClosed()
end

function ActivatingEnter()
	_EngineFuncs[387](284, "Activating")

	if IsPadMode then
		SetPulsesSeen()
	end
end

function ActivatingUpdate()
	_EngineFuncs[356](UserLua, "SetHandForcedGesture", UserOtherHandSide, "point", 1)

	local transitionDone = true

	if this.ActivatingDuration > 0 then
		ActivatingCursor = math.min(ActivatingCursor + CurrentDT / this.ActivatingDuration, 1)
		transitionDone = ActivatingCursor >= 1
	end

	if transitionDone then
		SetState(0, "Activated")
	elseif CanClose() then
		SetState(0, "Closing")
	elseif not IsOtherHandInRange(this.DisactivatingTriggerRange, this.DisactivatingTriggerHalfFov) then
		SetState(0, "Disactivating")
	end
end

function ActivatingExit()
	return
end

function ActivatedEnter()
	_EngineFuncs[387](284, "Activated")
	_EngineFuncs[387](209)
end

function ActivatedUpdate()
	_EngineFuncs[356](UserLua, "SetHandForcedGesture", UserOtherHandSide, "point", 1)

	if CanClose() then
		SetState(0, "Closing")
	elseif not IsOtherHandInRange(this.DisactivatingTriggerRange, this.DisactivatingTriggerHalfFov) then
		SetState(0, "Disactivating")
	end
end

function ActivatedExit()
	_EngineFuncs[387](302)
end

function DisactivatingEnter()
	_EngineFuncs[387](284, "Disactivating")
	OnFriendListClosed()
	OnInvitationListClosed()
end

function DisactivatingUpdate()
	local transitionDone = true

	if this.DisactivatingDuration > 0 then
		ActivatingCursor = math.max(ActivatingCursor - CurrentDT / this.DisactivatingDuration, 0)
		transitionDone = ActivatingCursor <= 0
	end

	if transitionDone then
		SetState(0, "Opened")
	elseif CanClose() then
		SetState(0, "Closing")
	elseif IsOtherHandInRange(this.ActivatingTriggerRange, this.ActivatingTriggerHalfFov) then
		SetState(0, "Activating")
	end
end

function DisactivatingExit()
	return
end

function ClosingEnter()
	_EngineFuncs[387](284, "Closing")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_MenuArmory_Arm_Close")
end

function ClosingUpdate()
	local transitionDone = true
	local closiginDuration = ClosingDurationOverride or this.ClosingDuration

	if closiginDuration > 0 then
		OpeningCursor = math.max(OpeningCursor - CurrentDT / closiginDuration, 0)
		transitionDone = OpeningCursor <= 0
	end

	ActivatingCursor = math.min(ActivatingCursor, OpeningCursor)

	if transitionDone then
		SetState(0, "Closed")
	elseif CanOpen() then
		SetState(0, "Opening")
	end
end

function ClosingExit()
	return
end

function OpeningNoSignalEnter()
	_EngineFuncs[387](284, "OpeningNoSignal")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_MenuArmory_Arm_Open")
end

function OpeningNoSignalUpdate()
	local transitionDone = true
	local openingDuration = OpeningDurationOverride or this.OpeningDuration

	if openingDuration > 0 then
		OpeningCursor = math.min(OpeningCursor + CurrentDT / openingDuration, 1)
		transitionDone = OpeningCursor >= 1
	end

	if transitionDone then
		SetState(0, "OpenedNoSignal")
	elseif OpenIntention == false then
		SetState(0, "ClosingNoSignal")
	end
end

function OpeningNoSignalExit()
	return
end

function OpenedNoSignalEnter()
	_EngineFuncs[387](284, "OpenedNoSignal")
end

function OpenedNoSignalUpdate()
	if OpenIntention == false then
		SetState(0, "ClosingNoSignal")
	end
end

function OpenedNoSignalExit()
	return
end

function ClosingNoSignalEnter()
	_EngineFuncs[387](284, "ClosingNoSignal")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_MenuArmory_Arm_Close")
end

function ClosingNoSignalUpdate()
	local transitionDone = true
	local closiginDuration = ClosingDurationOverride or this.ClosingDuration

	if closiginDuration > 0 then
		OpeningCursor = math.max(OpeningCursor - CurrentDT / closiginDuration, 0)
		transitionDone = OpeningCursor <= 0
	end

	ActivatingCursor = math.min(ActivatingCursor, OpeningCursor)

	if transitionDone then
		SetState(0, "Closed")
	elseif OpenIntention == true then
		SetState(0, "OpeningNoSignal")
	end
end

function ClosingNoSignalExit()
	return
end
