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

dofile(".\\LUA\\AI\\LIB_CONTAINER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_EMPSENSITIVE.LUA")
dofile(".\\LUA\\AI\\LIB_HUD_DIALOGBOX.LUA")
dofile(".\\LUA\\AI\\LIB_PROMPT_MESSAGE.LUA")
dofile(".\\LUA\\AI\\LIB_DECAL.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

local LIB_PID_IsMaster = PID_IsMaster

local function PID_IsMaster(pid)
	if pid == this.PlayerID then
		return this.Master
	else
		return LIB_PID_IsMaster(pid)
	end
end

local LIB_PID_IsRealLocalPlayer = PID_IsRealLocalPlayer

local function PID_IsRealLocalPlayer(pid)
	if pid == this.PlayerID then
		return this.Master and not this.IsBot
	else
		return LIB_PID_IsRealLocalPlayer(pid)
	end
end

MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")
MAN_STAT = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_STAT.LUA")
local MAN_CARD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_CARD.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_HUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
ManDialogBoxes = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
MAN_ANTIPUKE = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_ANTIPUKE.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
POST_EFFECT = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\POST_EFFECT.LUA")
MAN_SPAWN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SPAWN.LUA")
local Oxygen, Shield = nil
local Timer = 0
local AppearingTimer = 0
local playerPosition_Timer = 0
local PulseTimer = 0
local PulseInfos = {
	[0] = {
		Rotation = 0,
		Position = Vector4(0, 0, -15, 1)
	},
	{
		Rotation = 90,
		Position = Vector4(0, -1.1, -15, 1)
	},
	{
		Rotation = 180,
		Position = Vector4(0, 0, -15, 1)
	},
	{
		Rotation = -90,
		Position = Vector4(0, 1.1, -15, 1)
	}
}
local SceneCenter = nil
local SELECT_LUA = _CScript.S04260337395015127791801002349857(".\\LUA\\SELECT.LUA")
local LastDeathTimestamp = nil
local ContinuousDamages = {}
local ContinuousDamagesTypes = {}
local ContinuousDamageSum = 0
local ContinuousDamageDisplayTimer = 0
local PonctualHeals = {}
local ContinuousHeals = {}
local HealUpdateInfos = {}
local HealNumber = 0
local LastHealNumber = 0
local ModStart = {}
local ModUpdate = {}
local ModDamageUpdate = {}
local ModStop = {}
local IsInRespawnInvincibility = false
local SpawnInvincibilityEndNetTime = nil
local RespawnInvincibilityNetTimeVersion = 0
local GameFinished = false
local FriendlyFireTimer = 250
local ExplosionIcon = nil
local IsInLockerRoom = false
local DamageList = {}

function SetStateWrapper(...)
	SetState(...)
end

function SetIsGodMode(isGodMode)
	if isGodMode then
		OVERRIDE_GOD_MODE = 1
	else
		OVERRIDE_GOD_MODE = 2
	end
end

function SetGodModeToDefault()
	OVERRIDE_GOD_MODE = 0
end

OVERRIDE_GOD_MODE = 0

function IsGodMode()
	if OVERRIDE_GOD_MODE == 1 then
		return true
	elseif OVERRIDE_GOD_MODE == 2 then
		return false
	end

	if SpawnParams and SpawnParams.GodMode ~= nil then
		return SpawnParams.GodMode
	else
		return true
	end
end

function GetMotionsRepresentingPlayer()
	local motionsToExcludeOnQuery = {}

	for _, motionID in pairs(Body_GetAllMotion()) do
		table.insert(motionsToExcludeOnQuery, motionID)
	end

	if Hands[1] and Hands[1].objectGrabbed and Hands[1].objectGrabbed.col and not _EngineFuncs[357](Hands[1].objectGrabbed.lua, "ProtectPlayerFromExplosions") then
		table.insert(motionsToExcludeOnQuery, Hands[1].objectGrabbed.col)
		_EngineFuncs[349]("[player] hand LEFT_SIDE", Hands[1].objectGrabbed.col)
	end

	if Hands[2] and Hands[2].objectGrabbed and Hands[2].objectGrabbed.col and not _EngineFuncs[357](Hands[2].objectGrabbed.lua, "ProtectPlayerFromExplosions") then
		table.insert(motionsToExcludeOnQuery, Hands[2].objectGrabbed.col)
		_EngineFuncs[349]("[player] hand RIGHT_SIDE", Hands[2].objectGrabbed.col)
	end

	return motionsToExcludeOnQuery
end

function MotionsToTestForSatansHeal()
	local motionsToTestForSatansHeal = {}

	for ikIndex, motionID in pairs(Body_GetBoneToMotionList()) do
		if ikIndex ~= 20 and ikIndex ~= 20 then
			table.insert(motionsToTestForSatansHeal, motionID)
		end
	end

	return motionsToTestForSatansHeal
end

function IsAlive()
	return CurrentState.LifeState == "IsAlive", NetProxy.LastSpawnTimestamp
end

function Is3CActive()
	return CurrentState.LifeState == "IsAlive" or NotAliveCounter <= 2
end

function DoAbsrobRebound()
	return true
end

function GetLifeAfterContinuousEffects()
	local life = Oxygen.GetQuantity()
	local continuousDamages = 0

	for _, info in pairs(ContinuousDamages) do
		continuousDamages = continuousDamages + info.DamagesLeft
	end

	local continuousHealth = 0

	for _, info in pairs(ContinuousHeals) do
		continuousHealth = continuousHealth + info.HealLeft
	end

	life = math.max(0, math.min(life - continuousDamages + continuousHealth, Oxygen.GetCapacity())) + Shield

	return life
end

function GetLifeWithPickups()
	local life = Oxygen.GetQuantity()

	for key, healInfos in pairs(PonctualHeals) do
		life = life + healInfos.Heal
	end

	life = math.max(0, math.min(life, Oxygen.GetCapacity()))

	return life
end

function GetHead()
	local pos = nil

	if IsAlive() or not RagdollLua then
		pos = _EngineFuncs[285](this.SceneMediaIndex, SceneHead).T:Clone()
	else
		pos = _EngineFuncs[357](RagdollLua, "GetHead")
	end

	return pos
end

function GetCenterOfBody()
	local pos = nil

	if IsAlive() or not RagdollLua then
		pos = _EngineFuncs[285](this.SceneMediaIndex, SceneCenter).T:Clone()
	else
		pos = _EngineFuncs[357](RagdollLua, "GetCenterOfBody")
	end

	return pos
end

function GetCenterOfBodyObject()
	local object, scene = nil

	if IsAlive() or not RagdollLua then
		scene = this.SceneMediaIndex
		object = SceneCenter
	else
		object, scene = _EngineFuncs[357](RagdollLua, "GetCenterOfBodyObject")
	end

	return object, scene
end

function GetOxygenRatio()
	return Oxygen.GetRatio()
end

function PreloadO2()
	MAN_HOVER_UI = MEDIA_Preload(".\\LUA\\AI\\MAN_HOVER_UI.LUA")
	PulsePic = MEDIA_Preload(".\\DATA\\Assets\\FX\\HITBlinder.tga")
	SOUND_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_SOUND.LUA")
	FADE_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_FADE.LUA")
	HUD_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_HUD.LUA")
	PLAYER_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
	GAME_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_GAME.LUA")
	DAMAGELOCATOR_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_DAMAGELOCATOR.LUA")
	BLOOD = MEDIA_Preload(".\\LUA\\OBJECTS\\BLOOD.LUA")
	DETECTION_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_DETECTION.LUA")
	ExplosionIcon = MEDIA_Preload(".\\DATA\\Assets\\UI\\ExplosionIcon.png")
end

function RefreshIntelLifeRatio()
	_EngineFuncs[356](MAN_INTEL, "SetSlave3CLifeRatio", _CScript.S03770792633994897650922102349857039842514(), Oxygen.GetRatio(), Shield / PlayerMaxArmor)
end

function InitOxygen(current, maximum)
	ScoreboardTexture = _EngineFuncs[357](PLAYER_MANAGER, "GetScoreboardTexture")
	local capacity = maximum or PlayerMaxOxygen
	local quantity = current or capacity
	playerPosition_Timer = this.PlayerID * 0.1
	Shield = 0
	Oxygen = NewContainer("Oxygen", capacity, quantity)

	if PID_IsRealLocalPlayer(this.PlayerID) then
		InitHUD()
		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Player_O2", 100 * quantity / capacity)
		_EngineFuncs[359](HUD_MANAGER, "UpdateLifeStateFeedback", 1, 0, nil, true)
	else
		RefreshIntelLifeRatio()
	end

	InitStates()

	DamageMemory = {}
	HealMemory = {}
	DamageList = {}

	EMPSENSITIVE_Init()
	EMPSENSITIVE_SetCallback(OnEMPStatusChanged, OnEMPStatusReset)

	SceneHead = _EngineFuncs[272](this.SceneMediaIndex, "BB_M_Head")
	SceneCenter = _EngineFuncs[272](this.SceneMediaIndex, "BB_M_Spine2")
	local showLifebar = not IsGodMode()

	if PID_IsRealLocalPlayer(this.PlayerID) then
		_EngineFuncs[356](HUD_MANAGER, "SetShowLifebar", showLifebar)
		_EngineFuncs[356](HUD_MANAGER, "SetEquipmentSlotsVisible", true)
	else
		_EngineFuncs[356](MAN_INTEL, "SetSlave3DShowHud", _CScript.S03770792633994897650922102349857039842514(), showLifebar)
	end

	local teamMedia = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByPlayerID", this.PlayerID)
	LocalPlayerColor = teamMedia.DisappearColor

	_EngineFuncs[377](195, "OnGameFinished")
end

function InitStates()
	SetStateNetMode("LifeState")
	SetStateWrapper("LifeState", "IsAlive")
	SetState("DeathFade", "NotDying")
	SetState("KillCamTrack", "KillCamIdle", true)
end

function InitHUD()
	local position = Vector4(50, 50, -100)
	local positionOffset = Vector4((position.x - 50) * 10, (position.y - 50) * 10, (position.z + 50) * 13, 0)
	local matrix = Matrix()
	matrix.T.x = positionOffset.x
	matrix.T.y = positionOffset.y
	matrix.T.z = positionOffset.z
	DialogBox = {
		RoundBorderRadius = 35,
		Class = "TypeGroup_V",
		AllowInteraction = false,
		Id = "LIB_O2" .. _CScript.S03770792633994897650922102349857039842514(),
		Color = Vector4(0, 0, 0, 0),
		ExtendBorder = Vector4(20, 20, 0, 0) * 2,
		MatrixOffset = matrix:Clone(),
		PositionOffset = positionOffset:Clone(),
		SubContents = {}
	}
end

function EndOxygen()
	_EngineFuncs[387](305, this.PlayerID)
end

function UpdateOxygenPostMotion()
	if IsInStates("KillCamTrack", "KillCamFollow") then
		KillCamFollowPostMotion()
	end
end

function UpdateOxygen()
	FriendlyFireTimer = FriendlyFireTimer + _CScript.S0920048163272665575829650234985703984()

	OnDamageUpdate()
	StateUpdate.DeathFade()
	StateUpdate.LifeState()
	UpdateDebugWarningMessages()
	UpdateHUDDialogBox()

	if PID_IsMaster(this.PlayerID) then
		LIBSPAWN_DeleteEquipmentsUpdate()
	end
end

function UpdateKillCam()
	StateUpdate.KillCamTrack()
end

function UpdateOxygenCache()
	_EngineFuncs[353](-1, 17, IsAlive())
	_EngineFuncs[353](-1, 18, NetProxy.LastSpawnTimestamp)
	_EngineFuncs[353](-1, 19, OxygenCall("GetQuantity"))
	_EngineFuncs[353](-1, 20, OxygenCall("GetCapacity"))
	_EngineFuncs[353](-1, 21, OxygenCall("GetRatio"))
	_EngineFuncs[353](-1, 23, GetCenterOfBody())
	_EngineFuncs[353](-1, 26, IsInRespawnInvincibility)
end

local DebugWarningMessagesTimer = 0
local HasBeenUpdated = false

function UpdateDebugWarningMessages()
	if PID_IsMaster(this.PlayerID) then
		NetProxy.Oxygen = Oxygen.GetQuantity()
	elseif NetProxy.Oxygen then
		local damagesSince = _EngineFuncs[357](PLAYER_MANAGER, "GetDamageSince", this.PlayerID, 3000)
		local healSince = _EngineFuncs[357](PLAYER_MANAGER, "GetHealSince", this.PlayerID, 3000)
		local hasDamagesOrHeal = #damagesSince ~= 0 or #healSince ~= 0

		if not hasDamagesOrHeal then
			if not HasBeenUpdated and DebugWarningMessagesTimer >= 1000 then
				local currentOxygen = Oxygen.GetQuantity()
				local netOxygen = NetProxy.Oxygen

				if currentOxygen ~= netOxygen then
					_EngineFuncs[346]("[GPP]The life seem to be desynchronized for player \"" .. tostring(NetProxy.PlayerName) .. "\" (Current health: " .. tostring(currentOxygen) .. " - Health on netproxy : " .. tostring(netOxygen) .. ")")
				end

				HasBeenUpdated = true
			end

			DebugWarningMessagesTimer = DebugWarningMessagesTimer + _CScript.S0920048163272665575829650234985703984()
		else
			HasBeenUpdated = false
			DebugWarningMessagesTimer = 0
		end
	end
end

function IsAliveEnter(infos)
	_EngineFuncs[353](-1, 17, true)

	if PID_IsMaster(this.PlayerID) then
		SetPlayerHasHandControl(true, "dead")
		LaunchApparitionVisual()

		if PID_IsRealLocalPlayer(this.PlayerID) then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Breath_LP")
			DisableSpeedStreak(false)
		end
	end

	if not PID_IsRealLocalPlayer(this.PlayerID) then
		_EngineFuncs[356](MAN_INTEL, "SetSlave3CIsFrozen", _CScript.S03770792633994897650922102349857039842514(), false)
		_EngineFuncs[356](MAN_INTEL, "SetSlave3C_DontForceShowInModeCast", _CScript.S03770792633994897650922102349857039842514(), false)

		local playerID = this.PlayerID
		local isOnMyTeam = _CScript.S06701413753424859944311602349857039() or _EngineFuncs[359](PLAYER_MANAGER, "AreOnSameTeam", playerID, PID_GetRealLocalPlayerID())

		if isOnMyTeam then
			_EngineFuncs[356](MAN_INTEL, "SetSlave3CIsDetected", _CScript.S03770792633994897650922102349857039842514(), true, true)
		end

		_EngineFuncs[356](MAN_INTEL, "SetSlave3CAliveState", _CScript.S03770792633994897650922102349857039842514(), true)

		BackAlive = nil

		RefreshIntelLifeRatio()
		_EngineFuncs[356](DETECTION_MANAGER, "EnableEnemy", _CScript.S03770792633994897650922102349857039842514())
	end

	if PID_IsMaster(this.PlayerID) then
		NetProxy.LastSpawnTimestamp = _CScript.S06610442268839753174928102349857039842()

		if PID_IsRealLocalPlayer(this.PlayerID) then
			_EngineFuncs[356](HUD_MANAGER, "HideHelmetCracks", false)
			_EngineFuncs[356](DETECTION_MANAGER, "EnableAllEnemies")
		end
	end

	startJetpack()
end

LowestFPS = 1000
MaxBandwidth = 0
LowestVarRes = 200
DetectPlayer = 0
NbRecordPotientialFPS = 0
PotientialFPSSum = 0

function IsAliveUpdate()
	if FrameBeforeShow then
		FrameBeforeShow = FrameBeforeShow - 1

		if FrameBeforeShow == 0 then
			Body_Show()
			Body_HideObjects(true, "HELMET_ROOT_S", "HELMET_1_S", "HELMET_2_S", "HANDS_S", "HEAD_S", "JAW", "JAW_DOWN", "L_ENV_S", "R_ENV_S", "L_IRIS", "R_IRIS", "cagoule", "CAGOULE")
			ShowHelmet()

			FrameBeforeShow = nil
		end
	end

	TryDisplaySuddenDeathContinue()
	_CScript.S07370095462542705278295602349857("TRACKING")

	if PID_IsMaster(this.PlayerID) then
		_EngineFuncs[353](this.World, 39, (_EngineFuncs[352](this.World, 39) or 0) + _FFILocalFuncs[65](this.MotionID):Norm() * 0.01 * TIME_GetAI_DT())

		playerPosition_Timer = playerPosition_Timer + _CScript.S0920048163272665575829650234985703984() * 0.001
		local potentialFPS = 1000 / _CScript.S0918016788100668699750040234985703984251()
		NbRecordPotientialFPS = NbRecordPotientialFPS + 1
		PotientialFPSSum = PotientialFPSSum + potentialFPS
		LowestFPS = math.min(potentialFPS, LowestFPS)
		LowestVarRes = math.min(_EngineFuncs[352](this.World, 20) or 100, LowestVarRes)
		MaxBandwidth = math.max(_CScript.S06501178047844999936321902349857039842514632(), MaxBandwidth)
		DetectPlayer = math.max(_EngineFuncs[352](WORLDIA, 19), DetectPlayer)

		if playerPosition_Timer > 1 then
			local lh = GetGrabbedObject(1)
			lh = lh and lh.lua or nil
			local rh = GetGrabbedObject(2)
			rh = rh and rh.lua or nil
			local rs = Slots[1].objectLua
			local ls = Slots[2].objectLua

			TRACK_SendPlayerPosition(_FFILocalFuncs[79](this.MotionID), LowestFPS, MaxBandwidth, LowestVarRes, lh, rh, ls, rs, DetectPlayer, PotientialFPSSum / NbRecordPotientialFPS, this.PlayerID)

			DetectPlayer = 0
			LowestFPS = 1000
			MaxBandwidth = 0
			LowestVarRes = 200
			playerPosition_Timer = playerPosition_Timer - 1
			NbRecordPotientialFPS = 0
			PotientialFPSSum = 0
		end
	end

	_CScript.S0739085425373811416208320234985()

	if not PID_IsRealLocalPlayer(this.PlayerID) and BackAlive and BackAlive < _CScript.S09231836102136961342571202349857039() then
		_EngineFuncs[356](MAN_INTEL, "SetSlave3CAliveState", _CScript.S03770792633994897650922102349857039842514(), true)

		BackAlive = nil
	end

	UpdateRespawnInvincibility()
	UpdateHeals()
	UpdateContinuousDamages()
	UpdateShieldVisual()
	UpdateApparitionVisual()
end

function IsAliveExit()
	NotAliveCounter = 0
end

local IsNameDisplayed = false
local IsCardDisplayed = false
local IsWeaponDisplayed = false
local IsPressRespawnDisplayed = false
local LastDeathInfos = nil

function GetLastDeathInfos()
	return LastDeathInfos
end

function IsDeadEnter(deadEnterInfos)
	_EngineFuncs[353](-1, 17, false)
	_EngineFuncs[387](247, this.PlayerID, deadEnterInfos)
	_EngineFuncs[356](PLAYER_MANAGER, "AddKillToLogDisplay", this.PlayerID, deadEnterInfos.Shooter, deadEnterInfos.WeaponID, deadEnterInfos.Type, deadEnterInfos.IsHeadshot)

	if ContinuousDamageSum > 0 then
		DisplayDamage(math.ceil(ContinuousDamageSum), deadEnterInfos.Shooter, deadEnterInfos.PositionOfDeath)
	end

	ContinuousDamageSum = 0
	ContinuousDamageDisplayTimer = 0
	Shield = 0

	Oxygen.Empty()
	_CScript.S022408786963109198832085023498570398425146325(this.PlayerID, deadEnterInfos.Shooter or -1)
	notifyPlayerDead()

	local victim = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayer", this.PlayerID)

	if PID_IsRealLocalPlayer(this.PlayerID) then
		_EngineFuncs[359](ManDialogBoxes, "MDB_LockMenuOff", "MasterDeath", true)
		_EngineFuncs[356](GAME_MANAGER, "RemoveMenu")
		_EngineFuncs[356](MAN_INTEL, "ForceHideIntels", true, "LIB_O2")
		_EngineFuncs[356](MAN_HUD, "SetShowLifebar", false)
		_EngineFuncs[356](MAN_HUD, "SetEquipmentSlotsVisible", false)
		_EngineFuncs[356](MAN_HUD, "SetShowBooster", false)
		_EngineFuncs[356](PLAYER_MANAGER, "HideKillLogs", "dead")

		local delta = Vector4(50, 125, -100)
		DialogBoxID = CreateNewHUDDialogBox(delta, 18, nil, true)
		local baseDialogBoxElementStruct = {
			Class = "TypeGroup_V",
			VAlign = "top",
			Color = Vector4(0, 0, 0, 0),
			ExtendBorder = Vector4(0, 200, 0, 0)
		}
		DialogBoxBaseID = AddHUDDialogBoxElement(baseDialogBoxElementStruct, DialogBoxID)

		_EngineFuncs[356](DETECTION_MANAGER, "ResetAllEnemies", true)
		DisableSpeedStreak(true)
	else
		_EngineFuncs[356](DETECTION_MANAGER, "ResetEnemy", _CScript.S03770792633994897650922102349857039842514(), true)
	end

	RemoveBodyCol(true)

	DBscale = 1

	if INPUT_IsNoVR() then
		DBscale = 1.5
	end

	if deadEnterInfos.Shooter then
		local shooter = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayer", deadEnterInfos.Shooter)
		deadEnterInfos.ShooterLua = shooter.lua

		if this.PlayerID == deadEnterInfos.Shooter and not noSuicideCam then
			ADD_HOT_NEWS(LOC("HOT_NEWS_AUTOKILL", victim.Name))

			if PID_IsRealLocalPlayer(this.PlayerID) then
				local baseDialogBoxElementStruct = {
					Class = "TypeText",
					Text = LOC("MASTER_MESSAGE_SUICIDE"),
					Scale = DBscale
				}
				local newElement = AddHUDDialogBoxElement(baseDialogBoxElementStruct, DialogBoxBaseID)

				PlayAppearHUDDialogBoxElement(newElement)
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_3dPlayer_KilledBy")
			end
		else
			if PID_IsRealLocalPlayer(this.PlayerID) then
				local teamMedia = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByPlayerID", deadEnterInfos.Shooter)
				deadEnterInfos.PlayerColor = teamMedia.UIColor
				deadEnterInfos.PlayerName = shooter.Name
				deadEnterInfos.PlayerCard = _EngineFuncs[357](MAN_CARD, "GetCardTexture", deadEnterInfos.Shooter)
				deadEnterInfos.NeedKillDisplay = true
			elseif deadEnterInfos.Shooter == PID_GetRealLocalPlayerID() then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_3dPlayer_Killed")
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_3dPlayer_KilledBy")
			end

			if deadEnterInfos.Type == 3 then
				ADD_HOT_NEWS(LOC("HOT_NEWS_POISONED", victim.Name, shooter.Name))
			elseif deadEnterInfos.IsHeadshot then
				ADD_HOT_NEWS(LOC("HOT_NEWS_HEADSHOT", shooter.Name, victim.Name))
			elseif deadEnterInfos.WeaponID then
				ADD_HOT_NEWS(LOC("WEAPON_KILL_HOT_NEWS_" .. deadEnterInfos.WeaponID, victim.Name, shooter.Name))
			else
				ADD_HOT_NEWS(LOC("HOT_NEWS_KILL", shooter.Name, victim.Name))
			end
		end
	else
		if deadEnterInfos.Type == 4 then
			if PID_IsRealLocalPlayer(this.PlayerID) then
				local dialogBoxElementStruct = {
					Class = "TypeText",
					Text = LOC("GAME_BeenCrushed"),
					Scale = DBscale
				}
				local newElement = AddHUDDialogBoxElement(dialogBoxElementStruct, DialogBoxBaseID)

				PlayAppearHUDDialogBoxElement(newElement)
			end

			ADD_HOT_NEWS(LOC("HOT_NEWS_CRUNCHED", victim.Name))
		elseif deadEnterInfos.Type == 1 then
			if PID_IsRealLocalPlayer(this.PlayerID) then
				local dialogBoxElementStruct = {
					Class = "TypeText",
					Text = LOC("GAME_GENERIC_YOU_BEEN_EXPLODED"),
					Scale = DBscale
				}
				local newElement = AddHUDDialogBoxElement(dialogBoxElementStruct, DialogBoxBaseID)

				PlayAppearHUDDialogBoxElement(newElement)
			end

			ADD_HOT_NEWS(LOC("HOT_NEWS_EXPLOSION_DEATH", victim.Name))
		elseif deadEnterInfos.Type == 3 then
			if PID_IsRealLocalPlayer(this.PlayerID) then
				local dialogBoxElementStruct = {
					Class = "TypeText",
					Text = LOC("GAME_GENERIC_YOU_DIE"),
					Scale = DBscale
				}
				local newElement = AddHUDDialogBoxElement(dialogBoxElementStruct, DialogBoxBaseID)

				PlayAppearHUDDialogBoxElement(newElement)
			end

			ADD_HOT_NEWS(LOC("HOT_NEWS_KILLEDBYDANGEROUSWASTE", victim.Name))
		else
			if PID_IsRealLocalPlayer(this.PlayerID) then
				local dialogBoxElementStruct = {
					Class = "TypeText",
					Text = LOC("GAME_GENERIC_YOU_DIE"),
					Scale = DBscale
				}
				local newElement = AddHUDDialogBoxElement(dialogBoxElementStruct, DialogBoxBaseID)

				PlayAppearHUDDialogBoxElement(newElement)
			end

			ADD_HOT_NEWS(LOC("HOT_NEWS_SUICIDE", victim.Name))
		end

		if not PID_IsRealLocalPlayer(this.PlayerID) then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_3dPlayer_KilledBy")
		end
	end

	LastDeathInfos = deadEnterInfos

	ResetRespawnInvincibility()
	ResetContinuousDamages()
	ResetContinuousHeals()

	if PID_IsMaster(this.PlayerID) then
		local rightSideObject = GetGrabbedObject(2)
		local leftSideObject = GetGrabbedObject(1)

		_EngineFuncs[349]("[EQUIPMENT DESTROY] ", rightSideObject, leftSideObject)

		if PID_IsRealLocalPlayer(this.PlayerID) then
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Breath_LP")

			if this.PlayerID == deadEnterInfos.Shooter then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Sfx_Player_Death_Hit_Suicide")
			elseif deadEnterInfos.Type == 1 then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Sfx_Player_Death_Hit_Explosion")
			elseif deadEnterInfos.IsHeadshot then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Sfx_Player_Death_Hit_Headshot")
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Player_Death_Hit")
			end
		end

		SetBodyCanCollide(false)
		SetPlayerHasHandControl(false, "dead")
		SetBind(true, "Death")
	end

	INVENTORY_AddDisplayDisablingReasons(1)
	INVENTORY_AddPhysicDisablingReasons(1)

	LastDeathTimestamp = deadEnterInfos.TimeStamp

	_EngineFuncs[349]("Death at " .. tostring(LastDeathTimestamp) .. ":", this.PlayerID, deadEnterInfos)

	if PID_IsMaster(this.PlayerID) then
		if deadEnterInfos.Shooter then
			_EngineFuncs[356](PLAYER_MANAGER, "NetAskAddKill", deadEnterInfos.Shooter, this.PlayerID, deadEnterInfos.TimeStamp, deadEnterInfos.IsHeadshot, deadEnterInfos.WeaponID, deadEnterInfos.Type, deadEnterInfos.PositionOfShot, deadEnterInfos.MedalFlags)
		else
			_EngineFuncs[356](PLAYER_MANAGER, "NetAskAddKill", this.PlayerID, this.PlayerID, deadEnterInfos.TimeStamp, deadEnterInfos.IsHeadshot, deadEnterInfos.WeaponID, deadEnterInfos.Type, deadEnterInfos.PositionOfShot, deadEnterInfos.MedalFlags)
		end
	end

	Body_Hide()
	HideHelmet()
	stopTruster()
	stopJetpack()

	local ragdollVelocity = nil

	if PID_IsRealLocalPlayer(this.PlayerID) then
		ragdollVelocity = -getRagdollDir() * 4 * 125
	else
		ragdollVelocity = _FFILocalFuncs[65](MotionBody)
	end

	RagdollLua = SpawnCopyRagdoll(ragdollVelocity, NetProxy.PlayerName, PID_IsRealLocalPlayer(this.PlayerID), deadEnterInfos.Type == 4, deadEnterInfos.Shooter)

	if PID_IsRealLocalPlayer(this.PlayerID) and deadEnterInfos.Shooter and deadEnterInfos.Shooter ~= this.PlayerID then
		SetStateWrapper("KillCamTrack", "KillCamWait")
	end

	if PID_IsMaster(this.PlayerID) then
		SetStateWrapper("DeathFade", "WaitBeforeDeathFade")
	end

	SpawnLoot()
	_EngineFuncs[349]("[AUTODESTROY] CallDeathCB for ", _CScript.S03770792633994897650922102349857039842514(), " id : ", this.PlayerID)
	CallDeathCB()

	if not PID_IsRealLocalPlayer(this.PlayerID) then
		_EngineFuncs[356](MAN_INTEL, "SetSlave3CIsFrozen", _CScript.S03770792633994897650922102349857039842514(), true)
		_EngineFuncs[356](MAN_INTEL, "SetSlave3C_DontForceShowInModeCast", _CScript.S03770792633994897650922102349857039842514(), true)
	else
		_EngineFuncs[356](HUD_MANAGER, "HideHelmetCracks", true)

		IsNameDisplayed = false
		IsCardDisplayed = false
		IsWeaponDisplayed = false
		IsPressRespawnDisplayed = false
	end

	_CScript.S06021366987231127570825502349857039842514632(MotionBody, Vector4(0))
	_CScript.S058202966575216521117465023498570398425146325(MotionBody, Vector4(0))

	DeathMessageTimer = 0
end

function IsDeadUpdate()
	NotAliveCounter = NotAliveCounter + 1

	if NotAliveCounter == 1 then
		DropEquipment()
	end

	DeathMessageTimer = DeathMessageTimer + _CScript.S0920048163272665575829650234985703984()

	if ScoreboardStruct then
		ScoreboardStruct.Color = Vector4(1, 1, 1, math.min(math.max(DeathMessageTimer - 250, 0) * 0.001, 1))
	end

	if PID_IsRealLocalPlayer(this.PlayerID) then
		if LastDeathInfos.NeedKillDisplay and DeathMessageTimer > 2500 then
			if not IsNameDisplayed then
				local globalNameStruct = {
					Class = "TypeGroup_H",
					Color = Vector4(0, 0, 0, 0),
					ExtendBorder = Vector4(0, 0, 0, 0),
					Scale = DBscale
				}
				local newElement = AddHUDDialogBoxElement(globalNameStruct, DialogBoxBaseID)
				local areOnSameTeam = _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", this.PlayerID, LastDeathInfos.Shooter)
				local shotText = nil

				if areOnSameTeam then
					shotText = LOC("MASTER_MESSAGE_KILL_BY_A_FRIEND")
				elseif LastDeathInfos.IsHeadshot then
					shotText = LOC("MASTER_MESSAGE_HEADSHOT_BY")
				else
					shotText = LOC("MASTER_MESSAGE_SHOT_BY")
				end

				local killByStruct = {
					Class = "TypeText",
					Text = shotText .. " ",
					Scale = 0.4 * DBscale,
					Color = Vector4(1, 1, 1, 1)
				}

				AddHUDDialogBoxElement(killByStruct, newElement)

				local nameStruct = {
					Class = "TypeText",
					Text = LastDeathInfos.PlayerName,
					Color = LastDeathInfos.PlayerColor,
					Scale = 0.4 * DBscale
				}

				AddHUDDialogBoxElement(nameStruct, newElement)
				PlayAppearHUDDialogBoxElement(newElement, "Play_Mc_Sfx_DeathRitual_Message_01", 140)

				IsNameDisplayed = true
			end

			if DeathMessageTimer > 3000 then
				if not IsCardDisplayed then
					local cardMatrix = Matrix()
					cardMatrix.T.z = 100
					local cardStruct = {
						Class = "TypeImage",
						Image = LastDeathInfos.PlayerCard,
						ExtendBorder = Vector4(0, 100, 0, 0),
						Scale = DBscale,
						Color = Vector4(1, 1, 1, 1),
						EffectMatrix = cardMatrix
					}
					local newElement = AddHUDDialogBoxElement(cardStruct, DialogBoxBaseID)

					PlayAppearHUDDialogBoxElement(newElement, "Play_Mc_Sfx_DeathRitual_Message_02", 260)

					IsCardDisplayed = true
				end

				if DeathMessageTimer > 3500 and not IsWeaponDisplayed then
					local weaponStruct = {
						Class = "TypeGroup_H",
						Color = Vector4(0, 0, 0, 0),
						ExtendBorder = Vector4(0, 0, 0, 0),
						Scale = DBscale
					}
					local newElement = AddHUDDialogBoxElement(weaponStruct, DialogBoxBaseID)

					if LastDeathInfos.WeaponID then
						local weaponText = nil

						if LastDeathInfos.Type == 14 then
							weaponText = LOC("WEAPON_EXPLOSION_NAME_" .. LastDeathInfos.WeaponID)
						else
							weaponText = LOC("WEAPON_NAME_" .. LastDeathInfos.WeaponID)
						end

						local weaponTextStruct = {
							Class = "TypeText",
							Text = weaponText,
							Scale = 0.5 * DBscale,
							Color = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", LastDeathInfos.WeaponID).Color
						}

						AddHUDDialogBoxElement(weaponTextStruct, newElement)

						local weaponInfos = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", LastDeathInfos.WeaponID)
						local weaponAreaStruct = {
							Class = "TypeGroup",
							Color = Vector4(0, 0, 0, 0)
						}
						local weaponAreaElement = AddHUDDialogBoxElement(weaponAreaStruct, newElement)

						if weaponInfos.FbxDeathScreenData then
							local fbxPath = weaponInfos.FbxDeathScreenData.FbxPath
							local fbx = _CScript.S0425050575272361228949370234985703984251463(fbxPath .. "[KILL_FBX]UNIC")

							if LastDeathInfos.ShooterLua and _CScript.S0427097092706268675145110234985703984251(LastDeathInfos.ShooterLua) then
								local skin = _EngineFuncs[357](LastDeathInfos.ShooterLua, "INVENTORY_GetSkinIDForEquipmentID", LastDeathInfos.WeaponID)

								_EngineFuncs[356](MAN_FX, "ApplySkinID", fbx, skin)
							end

							if weaponInfos.FbxDeathScreenData.DefaultAnim then
								local animIndexByName = {}
								local anim = nil

								for i = 0, _CScript.S080208042062110588248149023498570398425(fbx) - 1 do
									local animName = _FFILocalFuncs[224](fbx, i)
									animIndexByName[animName] = i
								end

								local idOrName = weaponInfos.FbxDeathScreenData.DefaultAnim.IdOrName

								if type(idOrName) == "string" then
									anim = animIndexByName[idOrName]
								else
									anim = idOrName
								end

								local animLength = _CScript.S08000936179975461799825802349857039842514(fbx, anim)
								local animPos = weaponInfos.FbxDeathScreenData.DefaultAnim.Cursor * animLength
								local blend = weaponInfos.FbxDeathScreenData.DefaultAnim.Blend

								_FFILocalFuncs[222](fbx, anim, 0, animPos, blend)
								_EngineFuncs[286](fbx)
							end

							local objectToRemoveList = {}

							if weaponInfos.FbxDeathScreenData.ObjectToRemove then
								for _, name in pairs(weaponInfos.FbxDeathScreenData.ObjectToRemove) do
									objectToRemoveList[name] = true
								end
							end

							for objectIndex = 0, _CScript.S08081604352425379654006602349857039842514(fbx) - 1 do
								local objectName = _EngineFuncs[271](fbx, objectIndex)

								if objectName ~= nil and (objectToRemoveList[objectName] or string.match(objectName, "_COL$") ~= nil or string.match(objectName, "_CVX$") ~= nil) then
									_FFILocalFuncs[103](fbx, objectIndex, true, true)
								end
							end

							local weaponMatrix = Matrix()

							_EngineFuncs[303](weaponMatrix, Vector4(-math.pi / 2))
							_EngineFuncs[303](weaponMatrix, Vector4(0, math.pi / 2))

							weaponMatrix.T = weaponMatrix.T + weaponInfos.FbxDeathScreenData.Scale * weaponInfos.FbxWidgetData.AnchorOffset
							local weaponImageStruct = {
								Class = "TypeMesh3D",
								Brightness = 0.25,
								FBX = fbx,
								EffectMatrix = weaponMatrix,
								ExtendBorder = weaponInfos.FbxDeathScreenData.ExtendBorder,
								Scale = weaponInfos.FbxDeathScreenData.Scale * DBscale,
								LightDir = Vector4(0, -1, -1),
								Color = Vector4(1, 1, 1, 1)
							}

							if LastDeathInfos.Type == 14 then
								weaponImageStruct.FX = {
									Grow = 0.5,
									Type = "ForceField",
									Speed = 0.5,
									Tiling = 1,
									Factor = 10,
									Alpha = 0.5,
									MainColor = Vector4(1, 0, 0, 1),
									ArcColor = Vector4(1, 0.5, 0.05, 1)
								}
							end

							local new3DElement = AddHUDDialogBoxElement(weaponImageStruct, weaponAreaElement)

							Play3DHUDDialogBoxElementRotate(new3DElement, 3 * math.pi / 4)
						end
					else
						local weaponTextStruct = {
							Class = "TypeText",
							Text = LOC("KILL_ENVIRONMENT"),
							Scale = 0.5 * DBscale,
							Color = Vector4(0.8, 0.8, 0.8, 1)
						}

						AddHUDDialogBoxElement(weaponTextStruct, newElement)
					end

					PlayAppearHUDDialogBoxElement(newElement, "Play_Mc_Sfx_DeathRitual_Message_03", 190)

					IsWeaponDisplayed = true
				end
			end
		end

		if CanPassDeathFade and not IsPressRespawnDisplayed then
			local pressStruct = {
				Class = "TypeText",
				Text = LOC("PRESS_ANY_BUTTON_TO_RESPAWN"),
				Scale = 0.5 * DBscale,
				Color = Vector4(1, 1, 1, 1)
			}
			local newElement = AddHUDDialogBoxElement(pressStruct, DialogBoxBaseID)

			PlayAppearHUDDialogBoxElement(newElement, "Play_Mc_Sfx_DeathRitual_Message_04", 190)
			PlayPulseColorHUDDialogBoxElement(newElement, Vector4(1, 1, 1, 0.5), 700)

			IsPressRespawnDisplayed = true
		end
	end

	if PID_IsMaster(this.PlayerID) then
		INVENTORY_UpdateMasterPrio(10)
	end
end

function IsDeadExit()
	DBscale = nil
	ScoreboardStruct = nil

	ResetOxygen()
	EMPSENSITIVE_ResetEMPed()
	RemoveBodyCol(false)

	if PID_IsRealLocalPlayer(this.PlayerID) then
		ReinitSlots()

		if PID_IsRealLocalPlayer(this.PlayerID) then
			_EngineFuncs[359](ManDialogBoxes, "MDB_LockMenuOff", "MasterDeath", false)
			_EngineFuncs[356](MAN_INTEL, "ForceHideIntels", false, "LIB_O2")
			_EngineFuncs[356](MAN_HUD, "SetShowLifebar", true)
			_EngineFuncs[356](MAN_HUD, "SetEquipmentSlotsVisible", true)
			_EngineFuncs[356](MAN_HUD, "SetShowBooster", true)
			_EngineFuncs[356](PLAYER_MANAGER, "ShowKillLogs", "dead")

			if DialogBoxID then
				RemoveHUDDialogBox(DialogBoxID)

				DialogBoxID = nil
			end

			DialogBox.SubContents = {}
		end

		SetBodyCanCollide(true)
		RespawnPlayerMaster()
	elseif PID_IsMaster(this.PlayerID) then
		if SpawnParams.GodMode then
			_EngineFuncs[356](MAN_SPAWN, "OnDestroyBot", this.PlayerID)
		else
			RespawnPlayerMaster()
		end
	else
		RespawnPlayerSlave(true)
	end

	INVENTORY_RemoveDisplayDisablingReasons(1)
	INVENTORY_RemovePhysicDisablingReasons(1)
	INVENTORY_OnDeathExit()

	RagdollLua = nil
	FrameBeforeShow = 2
end

function LaunchApparitionVisual(isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "LaunchApparitionVisual", true)
	end

	if not PID_IsRealLocalPlayer(this.PlayerID) then
		SCENE_SetDisappear(this.SceneMediaIndex, 1)

		AppearingTimer = 0
	end
end

function UpdateApparitionVisual()
	if not PID_IsRealLocalPlayer(this.PlayerID) and AppearingTimer < 900 then
		AppearingTimer = AppearingTimer + _CScript.S0920048163272665575829650234985703984()
		local factor = 1 - math.min(math.max(0, AppearingTimer / 900), 1)

		SCENE_SetDisappear(this.SceneMediaIndex, factor, LocalPlayerColor)
	end
end

function ApplyGrowFX(Invincible, Factor, Shield)
	if IsInRespawnInvincibility then
		return
	end

	local armorColor = TeamMedia.ArmorColor
	Factor = Factor or 1
	local masterFactor = 0.06 * Factor
	local slaveFactor = 0.15 * Factor
	local grow = 0.175
	local sigFactor = 0.6 * 1 / (1 + math.exp(-6 * (2 * Shield / PlayerMaxArmor - 1))) + 0.4
	local factor = 1

	if PID_IsRealLocalPlayer(this.PlayerID) then
		factor = masterFactor
	else
		factor = slaveFactor
	end

	local position = _FFILocalFuncs[79](this.MotionID)
	local tmf = TONEMAP_GetSoftStat() * 120

	AddFBXToScene_Edge(this.SceneMediaIndex, grow, armorColor * factor * sigFactor * tmf, position, nil, nil, 1)
end

local ShieldDisplayFactor = 0

function UpdateShieldVisual()
	if Shield > 0 or ShieldDisplayFactor > 0 then
		local dt = _CScript.S0920048163272665575829650234985703984()
		local dtFactor = dt * 90 / 1000
		ShieldDisplayFactor = _CScript.S026414473385570074520150023498(ShieldDisplayFactor, Shield > 0 and 1 or 0, 0.1 * dtFactor)

		if ShieldDisplayFactor < 0.01 then
			ShieldDisplayFactor = 0
		end

		ApplyGrowFX(false, ShieldDisplayFactor, Shield)
	end
end

function ProjectBlood(impactPoint, impactDirection)
	local query = _FFILocalFuncs[57](impactPoint, impactDirection, 200, 1, 4294967295.0, bit.bor(4, 4096))
	local results = _EngineFuncs[182]()

	if results[query] and #results[query] > 0 then
		local result = results[query][1]
		local lua = _CScript.S053800167471736753394882023498570(result.MediaIndex)

		if not LUA_IsFlagPresent(lua, 4) then
			AddDecalWithDirection(3, true, result.HitPoint:Clone(), result.Normal:Clone(), Vector4(0, 1, 0), result.Distance / 100)
		end
	end
end

function LaunchPlayerBonusForKing(armorPercentage)
	if armorPercentage > 0 then
		AddShield(armorPercentage * PlayerMaxArmor)
	end
end

function ResetOxygen()
	Oxygen.Refill()

	Shield = 0

	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Player_O2", 100)

	if PID_IsRealLocalPlayer(this.PlayerID) then
		_EngineFuncs[359](HUD_MANAGER, "PlayAnim", 3, 1)
		_EngineFuncs[359](HUD_MANAGER, "UpdateLifeStateFeedback", 1, 0, nil, true, true)
	else
		RefreshIntelLifeRatio()
	end

	_EngineFuncs[356](PLAYER_MANAGER, "ResetPlayerMemories", this.PlayerID)
end

function ResurectPlayer()
	SetStateWrapper("LifeState", "IsAlive")
end

function ResetRespawnInvincibility()
	SetRespawnInvincibilityEndNetTime(-1)
end

function StartRespawnInvincibility(duration)
	if PID_IsMaster(this.PlayerID) then
		_EngineFuncs[349]("[INVICIBILITY] ", _CScript.S06610442268839753174928102349857039842(), " : Invicibility of ", this.PlayerID, " end at ", _CScript.S06610442268839753174928102349857039842() + duration)
		SetRespawnInvincibilityEndNetTime(_CScript.S06610442268839753174928102349857039842() + duration)

		if PID_IsRealLocalPlayer(this.PlayerID) then
			_EngineFuncs[356](HUD_MANAGER, "SetInvincibilityRatio", 1)
		end
	end
end

function SetRespawnInvincibilityEndNetTime(time)
	if time ~= SpawnInvincibilityEndNetTime then
		SpawnInvincibilityEndNetTime = time

		if _CScript.S06610442268839753174928102349857039842() < time then
			IsInRespawnInvincibility = true
		else
			IsInRespawnInvincibility = false
		end

		if PID_IsMaster(this.PlayerID) then
			RespawnInvincibilityNetTimeVersion = RespawnInvincibilityNetTimeVersion + 1
			NetProxy.SpawnInvincibilityEndNetTime = time
			NetProxy.RespawnInvincibilityNetTimeVersion = RespawnInvincibilityNetTimeVersion
		end
	end
end

function ApplyInvincibilityFX(NormalizedTime)
	local color = TeamMedia.DisappearColor

	if PID_IsRealLocalPlayer(this.PlayerID) then
		local disappearFactor = 0.5 - 0.5 * math.pow(NormalizedTime, 1.5)
		local edgeFactor = 0
		local edgePulse = math.max(0, 1 - 400 * math.pow(NormalizedTime - 0.95, 2))
		edgeFactor = edgeFactor + edgePulse
		local edgeColor = 2 * color * edgeFactor
		edgeColor.w = 1
		local disappearColor = 2 * color * disappearFactor
		disappearColor.w = 1

		SCENE_SetDisappear(this.SceneMediaIndex, disappearFactor, disappearColor)
		_EngineFuncs[356](HUD_MANAGER, "SetInvincibilityState", true)
	else
		SCENE_SetDisappear(this.SceneMediaIndex, 0.5, color)
		_EngineFuncs[356](MAN_INTEL, "SetSlave3CInvincibleState", _CScript.S03770792633994897650922102349857039842514(), true)
	end
end

function EndInvincibilityFX()
	SCENE_SetDisappear(this.SceneMediaIndex, 0)

	for _, slot in pairs(Slots) do
		local fbx = slot.fbx

		SCENE_SetDisappear(fbx, 0)
	end

	if PID_IsRealLocalPlayer(this.PlayerID) then
		_EngineFuncs[356](HUD_MANAGER, "SetInvincibilityState", false)
	else
		_EngineFuncs[356](MAN_INTEL, "SetSlave3CInvincibleState", _CScript.S03770792633994897650922102349857039842514(), false)
	end
end

function UpdateRespawnInvincibility()
	if not PID_IsMaster(this.PlayerID) and NetProxy and NetProxy.SpawnInvincibilityEndNetTime and RespawnInvincibilityNetTimeVersion < NetProxy.RespawnInvincibilityNetTimeVersion then
		_EngineFuncs[349]("[INVICIBILITY][REPLICATION] ", _CScript.S06610442268839753174928102349857039842(), " : Invicibility of ", this.PlayerID, " end at ", NetProxy.SpawnInvincibilityEndNetTime)
		SetRespawnInvincibilityEndNetTime(NetProxy.SpawnInvincibilityEndNetTime)

		RespawnInvincibilityNetTimeVersion = NetProxy.RespawnInvincibilityNetTimeVersion
	end

	if IsInRespawnInvincibility then
		local timer = SpawnInvincibilityEndNetTime - _CScript.S06610442268839753174928102349857039842()
		local nT = math.min(math.max(0, 1 - timer / 3000), 1)

		ApplyInvincibilityFX(nT)
	end

	if IsInRespawnInvincibility and SpawnInvincibilityEndNetTime <= _CScript.S06610442268839753174928102349857039842() then
		IsInRespawnInvincibility = false

		EndInvincibilityFX()
	end
end

function SetIsInLockerRoom(isInLockerRoom)
	_EngineFuncs[349]("[IsInLockerRoom]SetLocalLayer", isInLockerRoom)

	IsInLockerRoom = isInLockerRoom
end

function OxygenCall(functionName, ...)
	local result = Oxygen[functionName](...)

	return result
end

function KillMyselfOutOfArea()
	local localPeer = this.PlayerID

	_EngineFuncs[349](" KillMyselfOutOfArea (local is ", this.PlayerID, ")")

	local damageInfos = {
		Damages = 100000,
		IsHeadshot = false,
		Type = 12,
		Strength = 0,
		TimeStamp = _CScript.S06610442268839753174928102349857039842(),
		PositionOfDeath = GetCenterOfBody(),
		Owner = localPeer
	}

	SetStateWrapper("LifeState", "IsDead", damageInfos)
end

function PropagateDamageOnGrabbedObject(damageInfos)
	local handSides = {
		2,
		1
	}

	for _, side in pairs(handSides) do
		local object = GetGrabbedObject(side)

		if object then
			local cache = _EngineFuncs[352](object.lua, 0)

			if cache.ReleaseObjectOnDamage then
				DropObject(side)
			end
		end
	end
end

function ApplyRumble(damageInfos)
	local motionHeadMat = _FFILocalFuncs[78](MotionHead)
	local magnitudeRight, magnitudeLeft = nil

	if damageInfos.Incidence then
		magnitudeRight = math.abs((damageInfos.Incidence * motionHeadMat.I - 1) / 2) * 10
		magnitudeLeft = (damageInfos.Incidence * motionHeadMat.I + 1) / 2 * 10
	else
		magnitudeRight = 5
		magnitudeLeft = 5
	end

	INPUT_RumbleSet(2, 0)
	INPUT_RumbleSet(2, magnitudeRight, 100)
	INPUT_RumbleSet(1, 0)
	INPUT_RumbleSet(1, magnitudeLeft, 100)
end

function PlaySlaveHitFeedbacks(damageInfos)
	if damageInfos.WeaponID ~= 12 and (damageInfos.Type == 0 or damageInfos.Type == 6) then
		_EngineFuncs[356](BLOOD, "AddBlood", damageInfos.Position, damageInfos.Normal, this.PlayerID)
	end

	if damageInfos.Type == 4 then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_3dPlayer_Crushed")
	end

	if GetLifeWithPickups() == 0 then
		if not BackAlive then
			local iAmKiller = _CScript.S06701413753424859944311602349857039() or damageInfos.Owner and damageInfos.Owner == PID_GetRealLocalPlayerID() or false
			local isKilledOnMyTeam = _CScript.S06701413753424859944311602349857039() or _EngineFuncs[359](PLAYER_MANAGER, "AreOnSameTeam", this.PlayerID, PID_GetRealLocalPlayerID())
			local useZ = not iAmKiller and not isKilledOnMyTeam
			local data = _EngineFuncs[359](DETECTION_MANAGER, "GetEnemyDetectionDataByPeerID", this.PlayerID)

			if data and data.IsInFrustum and data.IsRaycasted then
				useZ = false
			end

			_EngineFuncs[356](MAN_INTEL, "SetSlave3CAliveState", _CScript.S03770792633994897650922102349857039842514(), false, nil, nil, useZ)
		end

		BackAlive = _CScript.S09231836102136961342571202349857039() + 1000
	end

	if damageInfos.WeaponID ~= 11 and damageInfos.Owner and damageInfos.Owner == PID_GetRealLocalPlayerID() then
		if damageInfos.Damages and damageInfos.DamageOnArmor and damageInfos.DamageOnArmor > 0 then
			if Shield > 0 then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Hit_Laser_Armor_3d")
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Sfx_Armor_Desactivation_3D")
			end
		end

		if damageInfos.Damages then
			if damageInfos.Headshot then
				if damageInfos.WeaponID == 21 then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Hit_Arrow_Headshot_3d")
				else
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Hit_Head_3d")
				end
			elseif damageInfos.WeaponID == 21 then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Hit_Arrow_3d")
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Hit_Players3D")
			end
		else
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Hit_Suit_Cycle_3d")
		end
	end

	RefreshIntelLifeRatio()
end

local MostImportantDamage = nil

function PlayMasterHitFeedbacks(damageInfos)
	if damageInfos.Damages then
		if damageInfos.DamageOnArmor and damageInfos.DamageOnArmor > 0 then
			if Shield > 0 then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Hit_Laser_Armor_2d")
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Sfx_Armor_Desactivation")
			end
		end

		if not MostImportantDamage or MostImportantDamage.Value < damageInfos.Damages or damageInfos.Type == 4 or damageInfos.Type == MostImportantDamage.Type or _CScript.S09231836102136961342571202349857039() - MostImportantDamage.TimeStamp > 500 then
			local lastMostImportantDamage = DeepCopy(MostImportantDamage)
			local isCrushing = damageInfos.Type == 4
			local isSameType = lastMostImportantDamage and damageInfos.Type == lastMostImportantDamage.Type
			local timePassed = lastMostImportantDamage and _CScript.S09231836102136961342571202349857039() - lastMostImportantDamage.TimeStamp > 500

			if isCrushing or not isSameType or timePassed then
				MostImportantDamage = {
					Type = damageInfos.Type,
					Value = damageInfos.Damages,
					TimeStamp = _CScript.S09231836102136961342571202349857039()
				}
			else
				MostImportantDamage.Value = MostImportantDamage.Value + damageInfos.Damages
				MostImportantDamage.ChangedLevel = false

				if lastMostImportantDamage.Value < 200 and MostImportantDamage.Value > 200 or MostImportantDamage.Value < 200 and lastMostImportantDamage.Value > 200 then
					MostImportantDamage.ChangedLevel = true
				elseif lastMostImportantDamage.Value < 100 and MostImportantDamage.Value > 100 or MostImportantDamage.Value < 100 and lastMostImportantDamage.Value > 100 then
					MostImportantDamage.ChangedLevel = true
				elseif lastMostImportantDamage.Value < 40 and MostImportantDamage.Value > 40 or MostImportantDamage.Value < 40 and lastMostImportantDamage.Value > 40 then
					MostImportantDamage.ChangedLevel = true
				end
			end

			local playSound = isCrushing or not isSameType or MostImportantDamage.ChangedLevel or timePassed

			if playSound then
				if lastMostImportantDamage and lastMostImportantDamage.SndStop then
					_CScript.S089911207579056319704596023498570(this.SndID, lastMostImportantDamage.SndStop)
				end

				if MostImportantDamage.WeaponID == 21 then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Hit_Arrow_Suit_2d")
				end

				if MostImportantDamage.Type == 4 then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Sfx_Crushed")
				elseif MostImportantDamage.Value > 200 then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Vo_Hit_ExtraBig")

					MostImportantDamage.SndStop = "Stop_Mc_Vo_Hit_ExtraBig"
				elseif MostImportantDamage.Value > 100 then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Vo_Hit_Big")

					MostImportantDamage.SndStop = "Stop_Mc_Vo_Hit_Ono_Big"
				elseif MostImportantDamage.Value > 40 then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Vo_Hit_Med")

					MostImportantDamage.SndStop = "Stop_Mc_Vo_Hit_Ono_Med"
				else
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Vo_Hit_Small")

					MostImportantDamage.SndStop = "Stop_Mc_Vo_Hit_Ono_Small"
				end
			end
		end
	end

	if damageInfos.Type == 1 then
		_EngineFuncs[356](MAN_HUD, "LaunchExplosionFX")
	end

	ApplyRumble(damageInfos)

	if damageInfos.Incidence and damageInfos.ImpactOrigin then
		_EngineFuncs[356](DAMAGELOCATOR_MANAGER, "OnDamage", damageInfos)
		_EngineFuncs[359](MAN_INTEL, "AddDamageLocator", -damageInfos.Incidence, damageInfos.ImpactOrigin)
	end

	if damageInfos.Damages then
		local currentO2 = Oxygen.GetRatio()

		_EngineFuncs[359](HUD_MANAGER, "UpdateLifeStateFeedback", currentO2, Shield / PlayerMaxArmor)
	end
end

function AddShield(shieldValue, isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "AddShield", shieldValue, true)
	end

	if not IsAlive() then
		return
	end

	local lastShield = Shield
	Shield = math.min(math.max(Shield + shieldValue, 0), PlayerMaxArmor)

	if lastShield == 0 and Shield > 0 and PID_IsRealLocalPlayer(this.PlayerID) then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Sfx_Armor_Activation")
	end

	if PID_IsRealLocalPlayer(this.PlayerID) then
		_EngineFuncs[356](HUD_MANAGER, "UpdateLifeStateFeedback", Oxygen.GetRatio(), Shield / PlayerMaxArmor, nil, false)
	else
		RefreshIntelLifeRatio()
	end
end

function OnHeal(healInfos, isNet)
	if not isNet then
		healInfos.TimeStamp = _CScript.S06610442268839753174928102349857039842()

		_EngineFuncs[156](-1, this.NetID, "OnHeal", healInfos, true)
	end

	if PID_IsMaster(this.PlayerID) then
		local tag = {
			playerPos = _EngineFuncs[352](this.World, 4).T,
			healPoint = healInfos.Heal,
			weaponId = healInfos.WeaponID,
			pID = this.PlayerID
		}

		TRACK_SendTag("player.heal", tag)
	end

	if not IsAlive() then
		return
	end

	table.insert(PonctualHeals, healInfos)
end

function OnEMPStatusChanged(status, effectParams)
	local soundToPlay = nil

	if status then
		if PID_IsRealLocalPlayer(this.PlayerID) then
			soundToPlay = "Play_MC_Sfx_Electrified"
		else
			soundToPlay = "Play_Sfx_3dPlayer_Electrified"
		end
	elseif PID_IsRealLocalPlayer(this.PlayerID) then
		soundToPlay = "Stop_MC_Sfx_Electrified"
	else
		soundToPlay = "Stop_Sfx_3dPlayer_Electrified"
	end

	_CScript.S089911207579056319704596023498570(this.SndID, soundToPlay)

	if PID_IsMaster(this.PlayerID) then
		local slowTrustRatio = status and effectParams.SlowRatio or nil

		stopBooster(status, slowTrustRatio)

		if PID_IsRealLocalPlayer(this.PlayerID) then
			_EngineFuncs[356](HUD_MANAGER, "ForceHideHUDExceptSlots", status, "EMP")
			_EngineFuncs[356](MAN_INTEL, "ForceHideIntels", status, "LIB_O2")
			_EngineFuncs[356](MAN_HUD, "SetIsEMPed", status)
		end

		local lerp = status and effectParams.LerpHand or 0

		SetHandEMPFactor(1, lerp)
		SetHandEMPFactor(2, lerp)
	else
		_EngineFuncs[356](MAN_INTEL, "SetSlave3CIsEMPed", _CScript.S03770792633994897650922102349857039842514(), status)
	end
end

function OnEMPUpdate()
	_EngineFuncs[349](_CScript.S09170199977691478543139802349857039842(), "toto")

	local effectParams = EMPSENSITIVE_GetEffectParams()
	local lerp = effectParams and effectParams.LerpHand or 0

	SetHandEMPFactor(1, lerp)
	SetHandEMPFactor(2, lerp)
end

function OnEMPStatusReset()
	SetHandEMPFactor(1, 0)
	SetHandEMPFactor(2, 0)

	for _, slot in pairs(Slots) do
		if slot.objectLua then
			_EngineFuncs[356](slot.objectLua, "ResetEMPed")
		end
	end
end

function AddContinuousHeal(healInfos)
	if not ContinuousHeals[healInfos.SourceNetID] then
		local continuousHeal = {
			HealLeft = healInfos.ContinuousHeal,
			TimeToApply = healInfos.HealTime,
			FeedbackLifeTime = healInfos.FeedbackTime,
			MaxFeedbackLifeTime = healInfos.FeedbackTime
		}
		ContinuousHeals[healInfos.SourceNetID] = continuousHeal
		HealNumber = HealNumber + 1
	else
		ContinuousHeals[healInfos.SourceNetID].FeedbackLifeTime = healInfos.FeedbackTime
		ContinuousHeals[healInfos.SourceNetID].HealLeft = ContinuousHeals[healInfos.SourceNetID].HealLeft + healInfos.ContinuousHeal
		ContinuousHeals[healInfos.SourceNetID].TimeToApply = ContinuousHeals[healInfos.SourceNetID].TimeToApply + healInfos.HealTime
	end
end

function UpdateHeals()
	UpdatePonctualHeal()
	UpdateContinuousHeal()
	EMPSENSITIVE_Update()
end

function UpdatePonctualHeal()
	for key, healInfos in pairs(PonctualHeals) do
		if healInfos.TimeStamp + (healInfos.Delay or 100) < _CScript.S06610442268839753174928102349857039842() then
			if healInfos.Heal then
				local healDone = Oxygen.Add(healInfos.Heal)

				if healDone > 0 then
					_EngineFuncs[356](PLAYER_MANAGER, "AddHealToMemory", this.PlayerID, healDone, _CScript.S06610442268839753174928102349857039842())
				end
			end

			if PID_IsRealLocalPlayer(this.PlayerID) then
				local currentO2 = Oxygen.GetRatio()

				_EngineFuncs[359](HUD_MANAGER, "PlayAnim", 3, currentO2)
				_EngineFuncs[359](HUD_MANAGER, "UpdateLifeStateFeedback", currentO2, Shield / PlayerMaxArmor, nil, true)
			else
				RefreshIntelLifeRatio()
			end

			_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Player_O2", Oxygen.GetRatio() * 100)

			if healInfos.ContinuousHeal then
				AddContinuousHeal(healInfos)
			end

			PonctualHeals[key] = nil
		end
	end
end

function UpdateContinuousHeal()
	local dt = _CScript.S0920048163272665575829650234985703984()

	for source, healInfos in pairs(ContinuousHeals) do
		if healInfos.HealLeft > 0 then
			local healToDo = math.min(dt * healInfos.HealLeft / healInfos.TimeToApply, healInfos.HealLeft)
			local healDone = Oxygen.Add(healToDo)

			if healDone > 0 then
				_EngineFuncs[356](PLAYER_MANAGER, "AddHealToMemory", this.PlayerID, healDone, _CScript.S06610442268839753174928102349857039842())
			end

			healInfos.HealLeft = math.max(0, healInfos.HealLeft - healToDo)
			healInfos.TimeToApply = healInfos.TimeToApply - dt

			RefreshIntelLifeRatio()
			_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Player_O2", Oxygen.GetRatio() * 100)

			if PID_IsRealLocalPlayer(this.PlayerID) then
				local currentO2 = Oxygen.GetRatio()

				_EngineFuncs[359](HUD_MANAGER, "UpdateLifeStateFeedback", currentO2, Shield / PlayerMaxArmor, true, true)
			end
		end

		if not HealUpdateInfos.TimeLeft or HealUpdateInfos.TimeLeft < healInfos.FeedbackLifeTime then
			HealUpdateInfos.TimeLeft = HealUpdateInfos.FeedbackLifeTime
			HealUpdateInfos.MaxTime = HealUpdateInfos.MaxFeedbackLifeTime
		end

		if healInfos.HealLeft == 0 and healInfos.FeedbackLifeTime <= 0 then
			HealNumber = HealNumber - 1

			if HealNumber == 0 then
				HealFXStop()
			end

			ContinuousHeals[source] = nil
		else
			healInfos.FeedbackLifeTime = healInfos.FeedbackLifeTime - dt
		end
	end

	if HealNumber > 0 then
		if LastHealNumber == 0 then
			HealFXStart()
		end

		if PID_IsRealLocalPlayer(this.PlayerID) then
			HealFXUpdate()
		end
	end

	LastHealNumber = HealNumber
end

function ResetContinuousHeals()
	HealFXStop()

	ContinuousHeals = {}
	PonctualHeals = {}
	HealUpdateInfos = {}
	HealNumber = 0
	LastHealNumber = 0
end

function HealFXStart()
	if PID_IsRealLocalPlayer(this.PlayerID) then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Sfx_O2_Refill_Continuous")
	end
end

function HealFXUpdate()
	return
end

function HealFXStop()
	if PID_IsRealLocalPlayer(this.PlayerID) then
		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Mc_Sfx_O2_Refill_Continuous")
	end
end

function OnDamage(damageInfos, isNet)
	table.insert(DamageList, {
		DamageInfos = damageInfos,
		IsNet = isNet
	})
end

function OnDamageUpdate()
	if #DamageList > 0 then
		for _, infos in pairs(DamageList) do
			OnDamageApply(infos.DamageInfos, infos.IsNet)
		end

		DamageList = {}
	end
end

function OnDamageApply(damageInfos, isNet)
	if damageInfos.TimeStamp then
		-- Nothing
	end

	if isNet then
		_EngineFuncs[349](this.PlayerID, " Received damages ", damageInfos)
	end

	if not IsAlive() or isNet and LastDeathTimestamp and damageInfos.TimeStamp < LastDeathTimestamp then
		local player = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayer", this.PlayerID)

		_EngineFuncs[346](tostring(player.Name) .. " can't have damage : player dead or damage timestamped before death")

		return
	end

	OnDamageIK(damageInfos)

	if damageInfos.Owner == this.PlayerID and not damageInfos.DamagesDetail and damageInfos.CurrentMotionID and damageInfos.Type ~= 10 then
		local body = Body_GetBoneFromMotion(damageInfos.CurrentMotionID)
		local part = BodyToPart[body]

		if part == 3 then
			return
		end
	end

	if not isNet then
		ApplyMultiplicators(damageInfos)
		ComputeDamageRepartition(damageInfos)
		ComputeMedalFlags(damageInfos)
	end

	if not IsInLockerRoom then
		ReplicateDamages(damageInfos, isNet)

		if not IsGodMode() and not IsInRespawnInvincibility then
			if damageInfos.DamageOnArmor then
				local damageTotalAfterRepartition = damageInfos.DamageOnArmor + damageInfos.DamageOnLife

				if damageInfos.DamagesDetail then
					local damageN = #damageInfos.DamagesDetail
					local damageTotal = damageInfos.Damages
					local delta = damageTotal - damageTotalAfterRepartition
					local deltaPerDamage = delta / damageN
					local sum = 0

					for _, damage in pairs(damageInfos.DamagesDetail) do
						local displayedDamage = math.floor(math.max(1, damage.Value - deltaPerDamage))

						DisplayDamage(displayedDamage, damageInfos.Owner, damage.Position, damage.Headshot)

						sum = sum + displayedDamage
					end
				elseif damageInfos.Damages then
					DisplayDamage(damageTotalAfterRepartition, damageInfos.Owner, damageInfos.Position, damageInfos.Headshot)
				end
			end

			if damageInfos.Type == 12 then
				Oxygen.SetQuantity(0)
			end

			if damageInfos.Type == 10 then
				local effectProperties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", damageInfos.WeaponID, "EffectProperties")

				_EngineFuncs[349](damageInfos, effectProperties)
				EMPSENSITIVE_StartEMPed(effectProperties.EffectDuration, effectProperties.PlayerEffectParams)

				for _, slot in pairs(Slots) do
					if slot.motionId then
						local objectInSlotLua = _CScript.S053800167471736753394882023498570(slot.motionId)

						if objectInSlotLua then
							_EngineFuncs[356](objectInSlotLua, "EMPSENSITIVE_StartEMPed", effectProperties.EffectDurationOnSlots)
						end
					end
				end

				_EngineFuncs[356](PLAYER_MANAGER, "AddDamageToMemory", this.PlayerID, damageInfos.Owner, damageInfos.Type, 0, damageInfos.TimeStamp or _CScript.S06610442268839753174928102349857039842(), damageInfos.WeaponID, damageInfos.PositionOfShot)
			end

			if damageInfos.Damages then
				ApplyDamages(damageInfos)

				if PID_IsMaster(this.PlayerID) then
					notifyPlayerDamage(damageInfos.Damages)
				end

				if damageInfos.Incidence then
					DamageSpeedToAddToBody = -damageInfos.Incidence * damageInfos.Damages * -20
				end
			end

			if damageInfos.ContinuousDamages then
				AddContinuousDamages(damageInfos)
			end

			CheckLife(damageInfos)

			if not _CScript.S06701413753424859944311602349857039() then
				local tag = {
					playerPos = _EngineFuncs[352](this.World, 4).T,
					damagePoint = (damageInfos.Damages or 0) + (damageInfos.ContinuousDamages or 0),
					weaponId = damageInfos.WeaponID,
					pID = this.PlayerID
				}

				if damageInfos.BoneHit then
					tag.damagePart = BodyToPart[damageInfos.BoneHit]
				end

				if PID_IsMaster(this.PlayerID) then
					tag.playeridVS = damageInfos.Owner
					tag.isDamagelethal = IsAlive() and 0 or 1

					TRACK_SendTag("player.damage.received", tag)
				end

				if damageInfos.Owner == PID_GetRealLocalPlayerID() then
					tag.playeridVS = this.PlayerID
					tag.nbShoot = _EngineFuncs[359](MAN_VAR, "GetAndResetShoot", damageInfos.WeaponID)
					tag.nbTouch = damageInfos.DamagesDetailNb or 1

					TRACK_SendTag("player.damage.given", tag)
				end
			end
		else
			local player = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayer", this.PlayerID)

			_EngineFuncs[349](player.Name, " is godmode")

			if IsInRespawnInvincibility and damageInfos.Owner == PID_GetRealLocalPlayerID() then
				AddMsg(LOC("PLAYER_SPAWN_PORTECTION_MESSAGE"), damageInfos.Position, Vector4(0.1, 0.4, 0.8, 1))
			end
		end
	else
		_EngineFuncs[349]("[IsInLockerRoom]Can't do damages since in locker room")
	end

	if PID_IsMaster(this.PlayerID) then
		PropagateDamageOnGrabbedObject(damageInfos)
	end

	if PID_IsRealLocalPlayer(this.PlayerID) then
		PlayMasterHitFeedbacks(damageInfos)
	else
		PlaySlaveHitFeedbacks(damageInfos)
	end
end

function ComputeDamageRepartition(damageInfos)
	if damageInfos.Damages or damageInfos.DamagesLeft then
		local dt = _CScript.S0920048163272665575829650234985703984()
		local damageToDo = damageInfos.Damages

		if damageInfos.DamagesLeft and damageInfos.TimeToApply then
			if damageInfos.TimeToApply == 0 then
				damageToDo = damageInfos.DamagesLeft
			else
				damageToDo = math.min(dt * damageInfos.DamagesLeft / damageInfos.TimeToApply, damageInfos.DamagesLeft)
			end
		end

		local dmgOnShield = math.min(damageToDo, Shield)
		local bonus = 0

		if damageInfos.Type ~= 13 and dmgOnShield < Shield then
			bonus = math.min(math.floor(dmgOnShield * 0.5), 10)
		end

		damageInfos.DamageOnArmor = dmgOnShield - bonus
		damageInfos.DamageOnLife = damageToDo - bonus - damageInfos.DamageOnArmor
	end
end

function ComputeMedalFlags(damageInfos)
	damageInfos.MedalFlags = 0

	if damageInfos.Owner == this.PlayerID then
		return
	end

	if damageInfos.NbRebound and damageInfos.NbRebound > 0 then
		damageInfos.MedalFlags = bit.bor(damageInfos.MedalFlags, 1)
	end

	if damageInfos.WeaponAge and damageInfos.WeaponAge <= 5000 then
		damageInfos.MedalFlags = bit.bor(damageInfos.MedalFlags, 32)
	end

	local victimMat = _FFILocalFuncs[78](this.MotionID)
	local killerLua = damageInfos.Owner and PID_GetLua(damageInfos.Owner)
	local killerMat = killerLua and _EngineFuncs[352](killerLua, 25)

	if killerMat then
		local killerDir = killerMat.T - victimMat.T
		local norm = killerDir:Norm()

		if norm > 1 then
			killerDir = killerDir / norm
			local verticalDot = killerDir * Vector4(0, 0, 1)

			if verticalDot > 0.6 then
				damageInfos.MedalFlags = bit.bor(damageInfos.MedalFlags, 16)
			end

			if verticalDot < -0.6 then
				damageInfos.MedalFlags = bit.bor(damageInfos.MedalFlags, 8)
			end

			BB_M_Spine2 = BB_M_Spine2 or _EngineFuncs[272](this.SceneMediaIndex, "BB_M_Spine2")
			local backMat = _EngineFuncs[285](this.SceneMediaIndex, BB_M_Spine2)

			if killerDir * backMat.K < -0.6 then
				damageInfos.MedalFlags = bit.bor(damageInfos.MedalFlags, 4)
			end
		end
	end
end

function ApplyDamages(damageInfos)
	local dt = _CScript.S0920048163272665575829650234985703984()
	Shield = Shield - damageInfos.DamageOnArmor
	local damageDone = Oxygen.Remove(damageInfos.DamageOnLife) + damageInfos.DamageOnArmor

	if damageInfos.DamagesLeft and damageInfos.TimeToApply then
		if damageInfos.TimeToApply == 0 then
			damageInfos.DamagesLeft = 0
		else
			damageInfos.DamagesLeft = math.max(0, damageInfos.DamagesLeft - damageDone)
		end

		damageInfos.TimeToApply = math.max(0, damageInfos.TimeToApply - dt)
	end

	_EngineFuncs[356](PLAYER_MANAGER, "AddDamageToMemory", this.PlayerID, damageInfos.Owner, damageInfos.Type, damageDone, damageInfos.TimeStamp or _CScript.S06610442268839753174928102349857039842(), damageInfos.WeaponID, damageInfos.PositionOfShot)
	CerberusLogPlayerTakeDamage(damageInfos, damageDone)

	return damageDone
end

function CerberusLogPlayerTakeDamage(damageInfos, damageDone)
	local victimMat = _FFILocalFuncs[78](this.MotionID)
	local attackerPeerId = damageInfos.Owner or -1
	local attackerMat = Matrix()
	local attackerLUA = damageInfos.Owner and _EngineFuncs[357](PLAYER_MANAGER, "GetPlayer", damageInfos.Owner) or nil

	if attackerLUA and attackerLUA.lua then
		local attackerMotionId = LUA_GetMotionID(attackerLUA.lua)
		attackerMat = _FFILocalFuncs[78](attackerMotionId)
	end

	local weaponId = damageInfos.WeaponID or 0
	local hitFlags = damageInfos.Headshot and 1 or 0

	_FFILocalFuncs[82](this.PlayerID, victimMat, attackerPeerId, attackerMat, weaponId, damageInfos.BoneHit or 0, hitFlags, damageDone)
end

function AddContinuousDamages(damageInfos)
	if not ContinuousDamages[damageInfos.SourceNetID] then
		local continuousDamage = {
			DamagesLeft = damageInfos.ContinuousDamages,
			TimeToApply = damageInfos.DamageTime,
			Type = damageInfos.Type,
			FeedbackLifeTime = damageInfos.FeedbackTime,
			MaxFeedbackLifeTime = damageInfos.FeedbackTime,
			SourceNetID = damageInfos.SourceNetID,
			Owner = damageInfos.Owner,
			WeaponID = damageInfos.WeaponID,
			MedalFlags = damageInfos.MedalFlags
		}
		ContinuousDamages[damageInfos.SourceNetID] = continuousDamage

		if not ContinuousDamagesTypes[damageInfos.Type] then
			ContinuousDamagesTypes[damageInfos.Type] = {
				LastNumber = 0,
				Number = 1,
				UpdateInfos = {}
			}
		else
			ContinuousDamagesTypes[damageInfos.Type].Number = ContinuousDamagesTypes[damageInfos.Type].Number + 1
		end
	else
		ContinuousDamages[damageInfos.SourceNetID].Owner = damageInfos.Owner
		ContinuousDamages[damageInfos.SourceNetID].FeedbackLifeTime = damageInfos.FeedbackTime
		ContinuousDamages[damageInfos.SourceNetID].DamagesLeft = ContinuousDamages[damageInfos.SourceNetID].DamagesLeft + damageInfos.ContinuousDamages
		ContinuousDamages[damageInfos.SourceNetID].TimeToApply = ContinuousDamages[damageInfos.SourceNetID].TimeToApply + damageInfos.DamageTime
	end
end

function UpdateContinuousDamages()
	local dt = _CScript.S0920048163272665575829650234985703984()
	local damagesCount = 0

	for source, damageInfos in pairs(ContinuousDamages) do
		if damageInfos.DamagesLeft > 0 then
			damagesCount = damagesCount + 1

			ComputeDamageRepartition(damageInfos)

			local damagesDone = ApplyDamages(damageInfos)
			ContinuousDamageSum = ContinuousDamageSum + damagesDone

			ModDamageUpdate[damageInfos.Type](source, damageDone)
			RefreshIntelLifeRatio()

			if PID_IsMaster(this.PlayerID) then
				if PID_IsRealLocalPlayer(this.PlayerID) then
					local currentO2 = Oxygen.GetRatio()

					_EngineFuncs[359](HUD_MANAGER, "UpdateLifeStateFeedback", currentO2, Shield / PlayerMaxArmor, true)
				end

				damageInfos.TimeStamp = _CScript.S06610442268839753174928102349857039842()

				CheckLife(damageInfos)

				if not IsAlive() then
					local tag = {
						damagePoint = 0,
						isDamagelethal = 1,
						playerPos = _EngineFuncs[352](this.World, 4).T,
						weaponId = damageInfos.WeaponID,
						pID = this.PlayerID
					}

					if PID_IsMaster(this.PlayerID) then
						tag.playeridVS = damageInfos.Owner

						TRACK_SendTag("player.damage.received", tag)
					end

					if damageInfos.Owner == PID_GetRealLocalPlayerID() then
						tag.playeridVS = this.PlayerID
						tag.nbShoot = _EngineFuncs[359](MAN_VAR, "GetAndResetShoot", damageInfos.WeaponID)

						TRACK_SendTag("player.damage.given", tag)
					end
				end
			end
		end

		if ContinuousDamageSum > 0 then
			ContinuousDamageDisplayTimer = ContinuousDamageDisplayTimer + dt
		end

		if damagesCount == 0 or ContinuousDamageDisplayTimer > 500 then
			if ContinuousDamageSum > 0 then
				DisplayDamage(math.ceil(ContinuousDamageSum), damageInfos.Owner)
			end

			ContinuousDamageSum = 0
			ContinuousDamageDisplayTimer = 0
		end

		if IsAlive() then
			local updateInfos = ContinuousDamagesTypes[damageInfos.Type].UpdateInfos

			if not updateInfos.TimeLeft or updateInfos.TimeLeft < damageInfos.FeedbackLifeTime then
				updateInfos.TimeLeft = damageInfos.FeedbackLifeTime
				updateInfos.MaxTime = damageInfos.MaxFeedbackLifeTime
			end

			if damageInfos.DamagesLeft == 0 and damageInfos.FeedbackLifeTime <= 0 then
				ContinuousDamagesTypes[damageInfos.Type].Number = ContinuousDamagesTypes[damageInfos.Type].Number - 1

				if ContinuousDamagesTypes[damageInfos.Type].Number == 0 then
					ModStop[damageInfos.Type]()

					ContinuousDamagesTypes[damageInfos.Type] = nil
				end

				ContinuousDamages[source] = nil
			else
				damageInfos.FeedbackLifeTime = damageInfos.FeedbackLifeTime - dt
			end
		end
	end

	if IsAlive() then
		for damageType, infos in pairs(ContinuousDamagesTypes) do
			if infos.Number > 0 then
				if infos.LastNumber == 0 then
					ModStart[damageType]()
				end

				if PID_IsMaster(this.PlayerID) then
					ModUpdate[damageType](infos.UpdateInfos)
				end
			end

			infos.LastNumber = infos.Number
		end
	end
end

function ResetContinuousDamages()
	for damageType, infos in pairs(ContinuousDamagesTypes) do
		ModStop[damageType]()
	end

	ContinuousDamagesTypes = {}
	ContinuousDamages = {}
end

ModStart[3] = function ()
	if PID_IsRealLocalPlayer(this.PlayerID) then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Vo_Hit_Continuous")
	end
end

ModUpdate[3] = function (infos)
	local timeRatio = (infos.TimeLeft / infos.MaxTime)^0.3333333333333333

	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Hit_Continuous_Time", 100 * timeRatio)
end

ModDamageUpdate[3] = function (source, damagesDone)
	return
end

ModStop[3] = function ()
	if PID_IsRealLocalPlayer(this.PlayerID) then
		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Mc_Vo_Hit_Continuous")
	end
end

ModStart[8] = function ()
	if PID_IsRealLocalPlayer(this.PlayerID) then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Vo_Hit_Continuous")
	end
end

ModUpdate[8] = function (infos)
	local timeRatio = (infos.TimeLeft / infos.MaxTime)^0.3333333333333333

	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Hit_Continuous_Time", 100 * timeRatio)
end

ModDamageUpdate[8] = function (source, damagesDone)
	return
end

ModStop[8] = function ()
	if PID_IsRealLocalPlayer(this.PlayerID) then
		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Mc_Vo_Hit_Continuous")
	end
end

ModStart[9] = function ()
	return
end

ModUpdate[9] = function (infos)
	return
end

ModDamageUpdate[9] = function (source, damagesDone)
	return
end

ModStop[9] = function ()
	return
end

function EMPSENSITIVE_DoFX(grow, tiling, color, speed)
	AddFBXToScene_Electric(this.SceneMediaIndex, grow, tiling, color, speed)
end

function CheckLife(damageInfos)
	if IsAlive() and not IsGodMode() then
		local ratio = Oxygen.GetRatio()

		if PID_IsMaster(this.PlayerID) then
			local infosToSendToStates = {
				Type = damageInfos.Type,
				WeaponID = damageInfos.WeaponID,
				TimeStamp = damageInfos.TimeStamp,
				PositionOfShot = damageInfos.PositionOfShot,
				PositionOfDeath = GetCenterOfBody(),
				MedalFlags = damageInfos.MedalFlags
			}

			if damageInfos.Owner then
				local damageOwner = damageInfos.Owner

				if damageOwner then
					infosToSendToStates.Shooter = damageOwner
				end

				infosToSendToStates.IsHeadshot = damageInfos.Headshot
			end

			if ratio <= 0 then
				SetStateWrapper("LifeState", "IsDead", infosToSendToStates)
			end
		end

		if PID_IsRealLocalPlayer(this.PlayerID) then
			_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Player_O2", ratio * 100)
		end
	end
end

PartToBody = {
	{
		20,
		17,
		14
	},
	{
		0,
		3,
		6,
		9,
		12,
		13
	},
	{
		1,
		2,
		4,
		5,
		7,
		8,
		10,
		11
	},
	{
		15,
		16,
		18,
		19,
		21,
		22
	}
}
DefaultBodyMult = {
	1.5,
	1,
	0.5,
	0.7
}
BodyToPart = {}

for part, bodyList in pairs(PartToBody) do
	for _, body in pairs(bodyList) do
		BodyToPart[body] = part
	end
end

PartToBody = nil

function ApplyMultiplicators(damageInfos)
	if damageInfos.Damages then
		if damageInfos.DamagesDetail then
			local damageSum = 0
			local areOnSameTeam = _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", damageInfos.Owner, this.PlayerID)

			for key, damage in ipairs(damageInfos.DamagesDetail) do
				if damage.CurrentMotionID then
					if damage.CurrentMotionID == HelmetMotion then
						damage.CurrentMotionID = Body_GetMotionFromBone(20)
					end

					local bodyMult = damageInfos.BodyMultiplicators or {}
					local body = Body_GetBoneFromMotion(damage.CurrentMotionID)
					local part = BodyToPart[body]

					if damageInfos.Owner ~= this.PlayerID or part ~= 3 then
						local mult = bodyMult[part] or DefaultBodyMult[part]

						if part == 1 then
							if mult and mult > 1 then
								damageInfos.Headshot = true
							else
								damageInfos.Headshot = damageInfos.Headshot or false
							end

							mult = 1 + (mult - 1) * (damageInfos.HeadShotFactor or 1)
						end

						if not mult then
							_EngineFuncs[351]("DAMAGE on PLAYER error:", body, _FFILocalFuncs[80](damage.CurrentMotionID))
						end

						damage.Value = damage.Value * mult
						damage.Value = math.max(1, math.floor(damage.Value + 0.5))
						damageSum = damageSum + damage.Value
					else
						table.remove(damageInfos.DamagesDetail, key)
					end
				end
			end

			damageInfos.Damages = damageSum
		else
			if damageInfos.CurrentMotionID then
				local bodyMult = damageInfos.BodyMultiplicators or {}
				local body = Body_GetBoneFromMotion(damageInfos.CurrentMotionID)
				local part = BodyToPart[body]
				local mult = bodyMult[part] or DefaultBodyMult[part]

				if part == 1 then
					if mult and mult > 1 then
						damageInfos.Headshot = true
					else
						damageInfos.Headshot = false
					end

					mult = 1 + (mult - 1) * (damageInfos.HeadShotFactor or 1)
				end

				if not mult then
					local func = nil

					if damageInfos.WeaponID == 9 then
						func = _EngineFuncs[346]
					else
						func = _EngineFuncs[351]
					end

					func("[GPP]DAMAGE on PLAYER error:", body, _FFILocalFuncs[80](damageInfos.CurrentMotionID), "\n", damageInfos)
				else
					damageInfos.Damages = damageInfos.Damages * mult
				end
			end

			damageInfos.Damages = math.max(1, math.floor(damageInfos.Damages + 0.5))
		end
	end
end

function DisplayDamage(value, sourcePeerID, position, isHeadShot)
	if sourcePeerID == PID_GetRealLocalPlayerID() then
		if _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", sourcePeerID, this.PlayerID) then
			if sourcePeerID ~= this.PlayerID and FriendlyFireTimer >= 250 then
				AddMsg(LOC("MASTER_MESSAGE_FRIENDLY_FIRE"), position)

				FriendlyFireTimer = 0
			end
		else
			AddHoverUI(value, position)

			if isHeadShot then
				AddMsg(LOC("MASTER_MESSAGE_HEADSHOT"), position)
			end
		end
	end
end

function AddHoverUI(value, position)
	local pos = position or _FFILocalFuncs[79](Body_GetMotionFromBone(20))
	local ratio = math.min(1, value / 100)
	local scale = 1 + ratio * 1.5
	local color = _FFILocalFuncs[163](Vector4(1, 0, 0, 1), Vector4(1, 0.5, 0, 1), ratio)

	_EngineFuncs[356](MAN_HOVER_UI, "addHoverUI", pos, "-" .. value, color, scale)
end

function AddMsg(txt, position, color)
	local pos = position or _FFILocalFuncs[79](Body_GetMotionFromBone(20))
	color = color or Vector4(1, 1, 1, 1)

	_EngineFuncs[356](MAN_HOVER_UI, "AddMsgUI", pos, txt, color, 1, 3)
end

function ReplicateDamages(damageInfos, isNet)
	if not isNet then
		if damageInfos.CurrentMotionID then
			damageInfos.BoneHit = Body_GetBoneFromMotion(damageInfos.CurrentMotionID)
		end

		damageInfos.TimeStamp = _CScript.S06610442268839753174928102349857039842()
		local replicationsDetails = DeepCopy(damageInfos)
		replicationsDetails.DamagesDetail = nil

		_EngineFuncs[156](-1, this.NetID, "OnDamage", replicationsDetails, true)
	elseif damageInfos.BoneHit then
		damageInfos.CurrentMotionID = Body_GetMotionFromBone(damageInfos.BoneHit)
	end
end

function IsInList(element, list)
	for key, value in pairs(list) do
		if value == element then
			return true
		end
	end

	return false
end

function SetBodyCanCollide(value)
	_EngineFuncs[212](MotionHead, value)
	_EngineFuncs[212](MotionTorso, value)
	_EngineFuncs[212](Hands[2].col, value)
	_EngineFuncs[212](Hands[1].col, value)
end

local MatrixIdentity = Matrix()
MatrixIdentity.T.w = 1

function getKillCamVrView()
	if IsCursorMode then
		return MatrixIdentity
	end

	return MyVR_GetViewMatrix3C()
end

function getKillCam(from)
	local shooterPos = _EngineFuncs[357](ShooterLUA, "GetHead")
	local deadPos = _EngineFuncs[285](DeadHeadScene, DeadHeadBone).T
	local deadToShooter = (shooterPos - deadPos):Normalize()
	local K = deadToShooter * (from and 1 or -1)
	K.z = 0

	K:Normalize()

	local I = (Vector4(0, 0, 1)^K):Normalize(true)
	local J = K^I
	local pos = nil
	local pos = from and shooterPos or deadPos
	local T = pos + K * (from and 150 or 200) + Vector4(0, 0, 1) * (from and 10 or 50)
	KillCamVrView = getKillCamVrView()
	KillCamVrView = _FFILocalFuncs[122](KillCamVrView, KillCamVrView.J, Vector4(0, 1, 0))
	KillCam = _FFILocalFuncs[159](KillCamVrView) * Matrix(I, J, K, T)
	KillCamOffsetMax = KillCam.T - pos

	return KillCam
end

local KillCamQuery, KillCamTargetPos, KillCamNdir = nil

function PrepareKillCamFollow(from)
	local pos = from and _EngineFuncs[357](ShooterLUA, "GetHead") or _EngineFuncs[285](DeadHeadScene, DeadHeadBone).T
	KillCamTargetPos = pos or KillCamTargetPos
	KillCam.T = KillCamTargetPos + KillCamOffsetMax
	local realCamPos = (getKillCamVrView() * KillCam).T
	local dir = realCamPos - KillCamTargetPos
	KillCamNdir = dir:Normalize(true)
	KillCamQuery = _FFILocalFuncs[55](KillCamTargetPos, KillCamNdir, dir:Norm(), 4, 1, nil, 6150)
end

function getKillCamFollow()
	local dtFactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local result = _EngineFuncs[181]({
		KillCamQuery
	})[KillCamQuery]
	local offset = KillCamOffsetMax

	if result and #result > 0 then
		local hitpoint = result[1].HitPoint - KillCamNdir * 4
		KillCam.T = Vector4()
		hitpoint = hitpoint - (getKillCamVrView() * KillCam).T
		offset = hitpoint - KillCamTargetPos
	end

	KillCamOffset = _FFILocalFuncs[163](offset, KillCamOffset, 0.5^dtFactor)
	KillCam.T = KillCamTargetPos + KillCamOffset
	KillCamQuery = nil
	KillCamTargetPos = nil

	return KillCam
end

function getShooterLua()
	local shooterInfos = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayer", LastDeathInfos.Shooter)

	return shooterInfos and shooterInfos.lua
end

function getRagdollDir()
	return (MyVR_GetViewMatrix3C() * _FFILocalFuncs[78](MotionBody)).K:Clone()
end

function KillCamWaitEnter()
	KillCamWaitTimer = 0

	if ShooterLUA then
		KillCamWaitTimer = 1000
	end
end

function KillCamWaitUpdate()
	if IsInStates("LifeState", "IsAlive") then
		SetStateWrapper("KillCamTrack", "KillCamIdle")
	elseif ShooterLUA then
		KillCamWaitTimer = KillCamWaitTimer - _CScript.S0920048163272665575829650234985703984()

		if KillCamWaitTimer <= 0 then
			SetStateWrapper("KillCamTrack", "KillCamSwap")
		end
	else
		SetStateWrapper("KillCamTrack", "KillCamFollow")
	end
end

function KillCamSwapEnter()
	if ShooterLUA then
		KillCamTime = 0

		if not this.IsBot then
			_EngineFuncs[358](POST_EFFECT, "EXTERNAL_AMPLIFICATOR", 2)
		end

		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_KillCam_Whoosh")
	end
end

function KillCamSwapUpdate()
	if IsInStates("LifeState", "IsAlive") then
		SetStateWrapper("KillCamTrack", "KillCamIdle")
	elseif ShooterLUA then
		KillCamTime = KillCamTime + _CScript.S0920048163272665575829650234985703984()
		local r = KillCamTime / 300

		if r < 1 then
			local rT = math.min(r, 1)
			local rR = math.max(r * 1.3 - 0.3, 0)
			rR = rR^3 * -2 + rR^2 * 3
			rT = rT^3 * -2 + rT^2 * 3
			local KillCamDst = getKillCam(KillCamIsFrom)
			local cam = _FFILocalFuncs[156](KillCamSrc, KillCamDst, rR)
			cam.T = _FFILocalFuncs[163](KillCamSrc.T, KillCamDst.T, rT)

			_EngineFuncs[356](CAMERALUA, "SetGameCamMat", cam)
		else
			SetStateWrapper("KillCamTrack", "KillCamFollow")
		end
	end
end

function KillCamSwapExit()
	if ShooterLUA then
		_EngineFuncs[358](POST_EFFECT, "EXTERNAL_AMPLIFICATOR", 1)
	end
end

function KillCamFollowEnter()
	KillCamFollowTimer = 1500

	if ShooterLUA then
		KillCamOffset = KillCamOffsetMax:Clone()
	else
		KillCamFollowTimer = KillCamFollowTimer + 300
	end
end

function KillCamFollowUpdate()
	KillCamFollowTimer = KillCamFollowTimer - _CScript.S0920048163272665575829650234985703984()

	if KillCamFollowTimer > 0 and not IsInStates("LifeState", "IsAlive") then
		PrepareKillCamFollow(KillCamIsFrom)
	else
		SetStateWrapper("KillCamTrack", "KillCamIdle")
	end
end

function KillCamFollowPostMotion()
	if KillCamTargetPos and KillCamQuery and KillCamFollowTimer > 0 then
		local cam = getKillCamFollow()

		_EngineFuncs[356](CAMERALUA, "SetGameCamMat", cam)
	end
end

function KillCamFollowExit()
	return
end

function KillCamIdleEnter(isInit)
	if not isInit then
		if ShooterLUA and KillCamIntelLua then
			_EngineFuncs[356](MAN_INTEL, "SetSlave3C_ForceShow", KillCamIntelLua, false)

			if KillCamIsFrom then
				_EngineFuncs[356](MAN_INTEL, "SetSlave3CHideAdditionalIcons", ShooterLUA, false)
				_EngineFuncs[356](MAN_INTEL, "SetSlave3C_ForceShow", ShooterLUA, false)
				_EngineFuncs[356](MAN_INTEL, "SetSlave3CForceHideOutline", ShooterLUA, false)
				_EngineFuncs[356](MAN_INTEL, "SetSlave3C_EnableOutOfView", ShooterLUA, true)
			end
		end

		_EngineFuncs[356](MAN_INTEL, "ResetAllForceShow")
		_EngineFuncs[356](DETECTION_MANAGER, "ResetAllEnemies", true)
	end

	ShooterLUA = nil
	KillCamIntelLua = nil
end

function KillCamIdleUpdate()
	return
end

function KillCamIdleExit()
	if LastDeathInfos.Shooter then
		ShooterLUA = getShooterLua()
	end

	if ShooterLUA == _CScript.S03770792633994897650922102349857039842514() then
		ShooterLUA = nil
	end

	KillCamIsFrom = ShooterLUA ~= nil

	if ShooterLUA then
		DeadHeadScene, DeadHeadBone = _EngineFuncs[359](RagdollLua, "GetDeadBodyHeadScene")
		KillCamSrc = _FFILocalFuncs[78](MotionBody)
		KillCamIntelLua = KillCamIsFrom and RagdollLua or ShooterLUA

		if KillCamIntelLua then
			_EngineFuncs[356](MAN_INTEL, "SetSlave3C_ForceShow", KillCamIntelLua, true, KillCamIsFrom and LOC("KILL_CAM_ME"))

			if KillCamIsFrom then
				_EngineFuncs[356](MAN_INTEL, "SetSlave3CHideAdditionalIcons", ShooterLUA, true)
				_EngineFuncs[356](MAN_INTEL, "SetSlave3C_ForceShow", ShooterLUA, true)
				_EngineFuncs[356](MAN_INTEL, "SetSlave3CForceHideOutline", ShooterLUA, true)
				_EngineFuncs[356](MAN_INTEL, "SetSlave3C_EnableOutOfView", ShooterLUA, false)
			end
		end
	end

	_EngineFuncs[356](DETECTION_MANAGER, "EnableAllEnemies")
end

function NotDyingEnter()
	if PID_IsRealLocalPlayer(this.PlayerID) then
		_EngineFuncs[356](MAN_ANTIPUKE, "SetCanOOB", true)
	end
end

function NotDyingUpdate()
	return
end

function NotDyingExit()
	if PID_IsRealLocalPlayer(this.PlayerID) then
		_EngineFuncs[356](MAN_ANTIPUKE, "SetCanOOB", false)
	end
end

function WaitBeforeDeathFadeEnter()
	_EngineFuncs[349]("Launch WaitBeforeDeathFade")

	m_Timer = 0
end

function WaitBeforeDeathFadeUpdate()
	m_Timer = m_Timer + _CScript.S0920048163272665575829650234985703984()

	if GameFinished then
		SetStateWrapper("DeathFade", "NotDying")
		ResurectPlayer()
		StopFade()
	elseif m_Timer > 3500 then
		SetStateWrapper("DeathFade", "DeathFade")
	end
end

function StartFade(value, timeMs, callback)
	if not this.IsBot then
		_EngineFuncs[356](FADE_MANAGER, "FadeTo", value, timeMs, "DEATH", callback, _CScript.S03770792633994897650922102349857039842514())
	end
end

function StopFade()
	if not this.IsBot then
		_EngineFuncs[356](FADE_MANAGER, "StopFade", "DEATH")
	end
end

function DeathFadeEnter()
	_EngineFuncs[349]("Launch DeathFade")

	FadeFinished = false

	if this.IsBot then
		FinishedFade()
	else
		StartFade(1, 500, "FinishedFade")
	end
end

function DeathFadeUpdate()
	if GameFinished then
		SetStateWrapper("DeathFade", "NotDying")
		ResurectPlayer()
		StopFade()
	elseif FadeFinished then
		SetStateWrapper("DeathFade", "WaitAfterDeathFade")
	end
end

function WaitAfterDeathFadeEnter()
	_EngineFuncs[349]("Launch WaitAfterDeathFade")

	m_Timer = 0
	CanPassDeathFade = false
end

function WaitAfterDeathFadeUpdate()
	m_Timer = m_Timer + _CScript.S0920048163272665575829650234985703984()
	CanPassDeathFade = m_Timer > -500
	local passByButtonPress = nil

	if this.IsBot then
		passByButtonPress = true
	elseif PID_IsRealLocalPlayer(this.PlayerID) then
		passByButtonPress = CanPassDeathFade and (INPUT_IsButtonJustPressed(2, 1) or INPUT_IsButtonJustPressed(1, 1) or INPUT_IsButtonJustPressed(2, 2) or INPUT_IsButtonJustPressed(1, 2) or INPUT_IsButtonJustPressed(2, 16) or INPUT_IsButtonJustPressed(1, 16) or INPUT_IsButtonJustPressed(2, 8) or INPUT_IsButtonJustPressed(1, 8) or INPUT_IsButtonJustPressed(2, 4) or INPUT_IsButtonJustPressed(1, 4) or INPUT_IsButtonJustPressed(2, 512) or INPUT_IsButtonJustPressed(1, 512) or INPUT_IsButtonJustPressed(2, 1024) or INPUT_IsButtonJustPressed(1, 1024) or INPUT_IsButtonJustPressed(2, 2048) or INPUT_IsButtonJustPressed(1, 2048) or INPUT_IsButtonJustPressed(2, 4096) or INPUT_IsButtonJustPressed(1, 4096) or INPUT_IsButtonJustPressed(2, 8192) or INPUT_IsButtonJustPressed(1, 8192) or _CScript.S033705302763454753626508023498570398425146325(12) or _CScript.S033705302763454753626508023498570398425146325(13) or _CScript.S033705302763454753626508023498570398425146325(14) or _CScript.S033705302763454753626508023498570398425146325(15) or _CScript.S033705302763454753626508023498570398425146325(8) or _CScript.S033705302763454753626508023498570398425146325(9) or _CScript.S033705302763454753626508023498570398425146325(6) or _CScript.S033705302763454753626508023498570398425146325(7) or _CScript.S033705302763454753626508023498570398425146325(4) or _CScript.S033705302763454753626508023498570398425146325(5) or INPUT_IsButtonJustPressed(3, 67108864) or INPUT_IsButtonJustPressed(3, 8388608) or INPUT_IsButtonJustPressed(3, 16777216) or INPUT_IsButtonJustPressed(3, 262144) or INPUT_IsButtonJustPressed(3, 524288) or INPUT_IsButtonJustPressed(3, 1048576) or INPUT_IsButtonJustPressed(3, 2097152) or INPUT_IsButtonJustPressed(3, 4194304))
	end

	if GameFinished or m_Timer > 2000 or passByButtonPress then
		SetStateWrapper("DeathFade", "NotDying")
	end
end

function WaitAfterDeathFadeExit()
	ResurectPlayer()
	StopFade()

	CanPassDeathFade = false
end

function FinishedFade()
	if not GameFinished then
		FadeFinished = true
	end
end

function OnGameFinished()
	GameFinished = true
end

local DisplaySuddenDeathContinue = false

function AskDisplaySuddenDeathContinue()
	DisplaySuddenDeathContinue = true
end

function TryDisplaySuddenDeathContinue()
	if PID_IsRealLocalPlayer(this.PlayerID) then
		local isAlive, ts = IsAlive()
		local timeElapsed = _CScript.S06610442268839753174928102349857039842() - ts

		if DisplaySuddenDeathContinue and isAlive and timeElapsed > 500 then
			CreatePromptMessage("SUDDENDEATH_CONTINUE", 13, 2000)

			DisplaySuddenDeathContinue = false
		end

		DisplayPromptMessages()
	end
end
