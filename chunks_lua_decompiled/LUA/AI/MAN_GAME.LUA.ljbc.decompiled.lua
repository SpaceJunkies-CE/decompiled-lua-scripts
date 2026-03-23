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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_MENU.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_HUD_DIALOGBOX.LUA")
dofile(".\\LUA\\AI\\LIB_GAME_AREA.LUA")
dofile(".\\LUA\\AI\\LIB_GAMEMODE_INFO.LUA")
dofile(".\\LUA\\AI\\LIB_PROMPT_MESSAGE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_TRAIL.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
math.randomseed(_CScript.S09231836102136961342571202349857039())

function GAME_LogOut(...)
	local isMasterText = IsHost() and "*" or ""

	_EngineFuncs[345](1, "##C393[MAN_GAME]##C999", tostring(isMasterText) .. " ", ...)
end

function GAME_LogOut_Mandatory(...)
	local isMasterText = IsHost() and "*" or ""

	_EngineFuncs[345](1, "##C393[MAN_GAME]##C999", tostring(isMasterText) .. " ", ...)
end

CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_RANK = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_RANK.LUA")
MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MANNET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
HUD_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
SOUND_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SOUND.LUA")
SELECT_LUA = _CScript.S04260337395015127791801002349857(".\\LUA\\SELECT.LUA")
POST_EFFECT = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\POST_EFFECT.LUA")
FADE_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FADE.LUA")
MAN_DETECTION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DETECTION.LUA")
BOT_MANAGER = _CScript.S04260337395015127791801002349857("./LUA/BOT/MAN_BOT.LUA")
MAN_HOVER_UI = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HOVER_UI.LUA")
MAN_CARD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_CARD.LUA")
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local SpectatorMode = false
local ArePlayerLocked = false
local IsCaptureMode = false
local HasLeftSession = false
local LastMatchID, NextGameMode, GameMode, CurrentGameInfos, ChangedGamemodeFrom = nil
local GamemodeLayerNameList = {
	FREEFORALL = "-FFA-",
	DOMINATION = "-DOMINATION-",
	PAYLOAD = "-PAYLOAD-",
	OSOK_FREEFORALL = "-OSOK_FFA-",
	CHIVALRY_FFA = "-CHIVALRY-",
	KING = "-KING-",
	CHIVALRY = "-CHIVALRY-",
	TEAM_DEATHMATCH = "-TDM-",
	OSOK_TEAM_DEATHMATCH = "-OSOK_TDM-",
	DUEL = "-Duel-",
	GUNMODE = "-GUNMODE-"
}
local GunModeDialogBoxID, GunModeDialogBoxID2, ThisWorld, RematchMapName, RematchGamemodeName = nil
local DoApplyRestartToMap = false
local MapLoadingInfos = {
	ChangingMap = false,
	IsAReload = false,
	LostHost = false,
	LoadingMap = false
}
local RunTimer = false
local HasATimer = false
local TimerPauseReasons = {}
local CountdownTimesToPulse = {}
local Objectives = {}
local CanGoBackToLobby = nil
local IsInSuddenDeath = false
local NbFailBootCamp = 0
local CurrentTutoScore, CurrentBestScore, PreviousBestScore = nil
local BootcampScoreInit = false
local RewardKeyList = {
	MedalsBonus = {
		Loc = "GAME_BonusMedal"
	},
	Performance = {
		Loc = "GAME_Performance"
	},
	FirstWinOfDay = {
		Loc = "GAME_FirstWinOfDay"
	},
	ScoreWin = {
		Loc = "GAME_ScoreWin"
	},
	MatchCompleted = {
		Loc = "GAME_MatchCompleted"
	},
	Winner = {
		Loc = "GAME_WinnerReward"
	}
}
local RewardInfos = {}
local GameEndInfos = {
	ReachedMaxScore = false,
	UpdatedWithMaster = false,
	TimeFinished = false
}
local LastScoreDeltaPlayed = nil
local GamestatesDatas = {}
local CurrentKing = nil
local RegisteredFlags = {}
local FlagCount = 0
local DisplayStatesDatas = {}
local InstructionSnd = {
	Grey = "Play_Vo_Ready_Player_Grey",
	Red = "Play_Vo_Ready_Player_Red",
	Orange = "Play_Vo_Ready_Player_Orange",
	Brown = "Play_Vo_Ready_Player_Brown",
	Yellow = "Play_Vo_Ready_Player_Yellow",
	White = "Play_Vo_Ready_Player_White",
	Blue = "Play_Vo_Ready_Player_Blue",
	Green = "Play_Vo_Ready_Player_Green",
	Pink = "Play_Vo_Ready_Player_Pink",
	Purple = "Play_Vo_Ready_Player_Purple"
}
local ScoreMatrix = Matrix()
ScoreMatrix.T.z = 100
local TextMatrix = Matrix()
local TimerBeforeInstruction, HasAskedInstructions = nil
local FontShaderForDialogBox = _EngineFuncs[292]([[
#define PI 3.14
	float4 C = FETCH_B(tx0,TexCoord);
	float4 color = vector0;
	color.rgb *= (0.4 * cos(4*PI*TexCoord2.y + PI) + 0.6);
	//RETURN(pow(clamp(color,0,1),2.2));
	
	//shine effect
#define SR 6
#define PDIST 4000
#define W 1500
#define COS_DELTA 0.99
#define STRENGTH 0.35
	float time = vector4.r;
	float delta = LocalPos.x/(2*PDIST) + LocalPos.y/PDIST;
	float baseCos = cos(2*PI*(delta - time/W))-COS_DELTA;
	color.rgb += STRENGTH * baseCos/(1-COS_DELTA) * (sign(baseCos) * 0.5 + 0.5);
	color.rgb = color.bgr;
	//RETURN(pow(clamp(color,0,1),2.2));
	
	// border
#define BS 4
	float Border = 1-clamp(pow(C.g/BS-0.5,6),0,1);
	C.a = C.r;
	C.rgb = C.a-Border*1.0;
	C.a += Border*100;
	C.rgb *= color.rgb;
	
	//C.rgb = pow(clamp(C.rgb,0,1),2.2);
	RETURN(C);
]], DIALOG_HEADER)

function GetLastMatchID()
	return LastMatchID
end

function GetLastGamemode()
	return ChangedGamemodeFrom
end

function IsMapAReload()
	return MapLoadingInfos.IsAReload
end

function IsHost()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function IsDevMode()
	local isDevMode = _CScript.S0012161490807920329185850234985703984251463("devmode")

	return isDevMode
end

function ArePlayersLocked()
	return ArePlayerLocked
end

function IsLoadingMap()
	return MapLoadingInfos.LoadingMap
end

function IsChangingMap()
	return MapLoadingInfos.ChangingMap
end

function GetWorldParam()
	return ThisWorld
end

function GetRematchMapName()
	return RematchMapName, RematchGamemodeName
end

function GetRewardInfos()
	return RewardInfos
end

function IsCharacterPanelForbidden()
	local gameParams = GetGameParams()

	return gameParams.ForcedCharacterMeshes ~= nil
end

function IsEquipmentPanelForbidden()
	local gameParams = GetGameParams()

	if gameParams.ForbidEquipmentPanel then
		return true
	elseif gameParams.UpdateGunOnKill then
		local localplayerID = PID_GetRealLocalPlayerID()
		local weaponInfos = GetCurrentGuns(localplayerID)

		return weaponInfos.ClearEquipments
	else
		return false
	end
end

function SetStateWrapper(...)
	SetState(...)
	GAME_LogOut_Mandatory("GameState : ", ...)
end

function SetRematchMapName(mapName, gamemodeName)
	RematchMapName = mapName
	RematchGamemodeName = gamemodeName
end

function GetGameModeFilePath(Name)
	return string.format(".\\DATA\\GAMEMODES\\%s.GM", Name)
end

function GetCurrentTutoBestScore()
	return CurrentBestScore
end

function GetGamemode()
	return GameMode
end

function GetGameParams(gameInfo)
	gameInfo = gameInfo or CurrentGameInfos

	return gameInfo and gameInfo.GetGameParams()
end

function GetPlayerSpawnParams(playerID)
	local teamID = GetPlayerTeam(playerID)

	if not teamID then
		_EngineFuncs[351]("[GPP] No team for player " .. tostring(playerID) .. " when asking for spawnparams")

		return nil
	end

	return CurrentGameInfos.GetPlayerSpawnParams(playerID, teamID)
end

function GetTeamSpawnParams(teamID)
	return CurrentGameInfos.GetTeamSpawnParams(teamID)
end

function GetForcedCharacterMeshes()
	local mesh = nil
	local gameParam = GetGameParams()
	local previousGameParam = GetGameParams(PreviousGameInfos)

	if gameParam.UsePreviousCharacter then
		mesh = previousGameParam.ForcedCharacterMeshes
	else
		mesh = gameParam.ForcedCharacterMeshes
	end

	return mesh
end

function GetForbiddenEquipmentIDs()
	return CurrentGameInfos.GetForbiddenEquipmentIDs()
end

function IsEquipmentForbidden(equipmentID)
	local forbiddenEquipmentIDs = CurrentGameInfos.GetForbiddenEquipmentIDs()

	if forbiddenEquipmentIDs then
		for _, v in ipairs(forbiddenEquipmentIDs) do
			if v == equipmentID then
				return true
			end
		end
	end

	return false
end

local CorrespondanceSNDStatesGamemodes = {
	DOMINATION = "Domination",
	FREEFORALL = "FFA",
	DEFAULT = "Default",
	OSOK_FREEFORALL = "FFA",
	LOBBY = "Lobby",
	CHIVALTY = "TeamDeathmatch",
	KING = "King",
	TEAM_DEATHMATCH = "TeamDeathmatch",
	OSOK_TEAM_DEATHMATCH = "TeamDeathmatch",
	DUEL = "Duel",
	MENU = "Menu",
	GUNMODE = "Gunmode"
}

function SetNextGamemode(gamemode)
	if IsHost() then
		NextGameMode = gamemode

		GAME_LogOut_Mandatory("SetNextGamemode ", NextGameMode)
	end
end

function SetGamemode(gamemode, gamemodeOverride)
	GAME_LogOut_Mandatory("Set game parameters ", gamemode)

	if not GameMode then
		GameMode = gamemode
		local gameModeInfos = dofile(GetGameModeFilePath(gamemode))

		if gamemodeOverride then
			gameModeInfos = MergeGameModeInfos(gameModeInfos, gamemodeOverride)
		end

		CurrentGameInfos = GetCompiledGamemodeInfos(gameModeInfos)
		MaxScore = nil

		_EngineFuncs[353](-1, 5, nil)

		local teamsInfos = CurrentGameInfos.GetTeamsSpawnParams()

		for _, teaminfo in pairs(teamsInfos) do
			if teaminfo.Team and teaminfo.TeamVariants then
				for variantID, meshID in pairs(teaminfo.TeamVariants) do
					_EngineFuncs[356](PLAYER_MANAGER, "BindTeamMediaToTeamID", teaminfo.Team, variantID, meshID)
				end
			end
		end

		local gameParams = GetGameParams()

		if gameParams then
			if gameParams.GameStartMusic then
				local startMusic = gameParams.GameStartMusic

				_EngineFuncs[359](SOUND_MANAGER, "SetMusic", startMusic.Name, startMusic.StartEvent, startMusic.StopEvent)
			end

			if gameParams.GameMusic then
				local gameMusic = gameParams.GameMusic

				_EngineFuncs[359](SOUND_MANAGER, "SetMusic", gameMusic.Name, gameMusic.StartEvent, gameMusic.StopEvent)
			end

			if gameParams.GameEndMusic then
				local endMusic = gameParams.GameEndMusic

				_EngineFuncs[359](SOUND_MANAGER, "SetMusic", endMusic.Name, endMusic.StartEvent, endMusic.StopEvent)
			end

			if gameParams.HideSlots then
				_EngineFuncs[356](HUD_MANAGER, "AddEquipmentSlotsHideReason", "Gamemode")
			end
		end

		_CScript.S09090914348596643789126702349857("STG_Gamemode", CorrespondanceSNDStatesGamemodes[GameMode] or CorrespondanceSNDStatesGamemodes.DEFAULT)

		if GameMode ~= "LOBBY" then
			LastGameEndInfos = {}

			for key, value in pairs(GameEndInfos) do
				LastGameEndInfos[key] = value
			end
		else
			NextGameMode = nil

			GAME_LogOut_Mandatory("SetNextGamemode ", NextGameMode)
		end

		GameEndInfos.ReachedMaxScore = false
		GameEndInfos.ReachedFinalGun = false
		GameEndInfos.Timestamp = nil
		GameEndInfos.TimeFinished = false
		GameEndInfos.OnGiveUp = false
		GameEndInfos.OnNoMatch = false
		GameEndInfos.UpdatedWithMaster = false

		if GameMode ~= "REWARD" then
			GameEndInfos.WinningteamID = nil
			GameEndInfos.WinningPlayers = nil
			GameEndInfos.TeamRanks = nil
			GameEndInfos.DrawTeamIDs = nil
			GameEndInfos.TeamMedia = nil
		end

		NetProxy.MasterStarted = false

		SetStateWrapper("Game", "WaitingPlayers")
		SetStateWrapper("Display", "WaitPlayerDisplay")
		_EngineFuncs[353](-1, 0, GetGameParams())
		_EngineFuncs[353](WORLDIA, 48, GetGameParams().IsMultiMatch)

		local param = GetGameParams()

		_EngineFuncs[387](266, GameMode, param)
	else
		_EngineFuncs[350](1, "[GPP] Gamemode has already been setted")
	end
end

function GetLastGameEndInfos()
	return LastGameEndInfos
end

function GetGamemodeNameWithPlayerNumber()
	local playerCount = _EngineFuncs[357](PLAYER_MANAGER, "GetConnectedPlayerCount")
	local gamemodeSelectionOverride = nil

	if gamemodeSelectionOverride then
		return gamemodeSelectionOverride
	end

	if playerCount >= 4 then
		return "TEAM_DEATHMATCH"
	elseif playerCount == 2 then
		return "DUEL"
	end

	return "FREEFORALL"
end

function RemoveGameParameters()
	GAME_LogOut("Remove game parameters ", GameMode)

	local gameParams = GetGameParams()

	if gameParams and gameParams.HideSlots then
		_EngineFuncs[356](HUD_MANAGER, "RemoveEquipmentSlotsHideReason", "Gamemode")
	end

	ChangedGamemodeFrom = GameMode or ChangedGamemodeFrom
	PreviousGameInfos = CurrentGameInfos
	GameMode = nil
	CurrentGameInfos = nil
end

function MergeGameModeInfos(gameModeInfos, gamemodeOverride)
	local result = DeepCopy(gameModeInfos)

	for key, value in pairs(gamemodeOverride) do
		local originKey = nil

		for infoKey, infoValue in pairs(gameModeInfos) do
			if infoValue.Type == value.Type and (infoValue.Type ~= "Team infos" or infoValue.Team == value.Team) then
				originKey = infoKey

				break
			end
		end

		if not originKey then
			table.insert(result, value)
		else
			local originValue = gameModeInfos[originKey]

			for inputKey, inputValue in pairs(value) do
				if not originValue[inputKey] then
					result[originKey][inputKey] = inputValue
				elseif inputKey == "Equipments" then
					for equipmentKey, equipmentValue in pairs(inputValue) do
						local couldReplaceEquipment = false

						for originEquipmentKey, originEquipmentValue in pairs(originValue.Equipments) do
							if originEquipmentValue.Type == equipmentValue.Type and (originEquipmentValue.Type ~= "Pocket" or originEquipmentValue.Side == equipmentValue.Side) then
								result[originKey].Equipments[originEquipmentKey] = equipmentValue
								couldReplaceEquipment = true

								break
							end
						end

						if not couldReplaceEquipment then
							table.insert(result[originKey].Equipments, equipmentValue)
						end
					end
				else
					result[originKey][inputKey] = inputValue
				end
			end
		end
	end

	return result
end

function HasTimer()
	return HasATimer
end

function GetTimer()
	if not GameTimerLength then
		error("[NETWORK][GAME TIMER] no valid timer due to GameTimerLength : ", GameTimerLength)
	elseif not TimeElapsed then
		error("[NETWORK][GAME TIMER] no valid timer due to TimeElapsed computation TimeElapsed : ", TimeElapsed)
	end

	local timer = math.max(0, math.min(GameTimerLength, GameTimerLength - TimeElapsed))

	return timer
end

function SetTimerLength(value)
	GameTimerLength = value
	HasATimer = true
end

function TimerAddTime(value, optionalSnd)
	GameTimerLength = GameTimerLength + value

	if optionalSnd then
		_CScript.S089911207579056319704596023498570(this.SndID, optionalSnd)
	end
end

function TimerAddTimeToGameStart(value)
	if IsHost() then
		if GameTimerStart then
			GameTimerStart = GameTimerStart + value
		else
			_EngineFuncs[351]("[GPP][TIMER]TimerAddTimeToGameStart used without timer")
		end
	end
end

function TimerPauseReasonsDesc()
	local result = ""

	for k, _ in pairs(TimerPauseReasons) do
		result = result .. k .. " "
	end

	return "{ " .. result .. "}"
end

function PauseTimer(reason)
	TimerPauseReasons[reason] = true
	RunTimer = false
end

function StartTimer(reason)
	GameTimerStart = GameTimerStart or _CScript.S06610442268839753174928102349857039842()
	TimerPauseReasons[reason] = nil
	RunTimer = true

	for _, _ in pairs(TimerPauseReasons) do
		RunTimer = false

		break
	end
end

function StopTimer()
	ResetTimer()

	RunTimer = false
end

function ResetTimer()
	GameTimerStart = _CScript.S06610442268839753174928102349857039842()
	TimerPauseReasons = {}
	TimeElapsed = 0
end

function RemoveTimer()
	ResetTimer()

	GameTimerStart = false
	RunTimer = false
	HasATimer = false
end

function UpdateTime()
	local t = _CScript.S06610442268839753174928102349857039842()

	if HasATimer and GameTimerStart then
		if not RunTimer then
			GameTimerStart = t - TimeElapsed
		else
			TimeElapsed = t - GameTimerStart
		end
	end
end

function DefineObjective(name, team)
	Objectives[name] = {
		Reached = false,
		Team = team
	}
end

function UpdateObjective(name, reached)
	Objectives[name].Reached = reached
end

function GetTeamObjectives(teamID)
	local spawnParam = GetTeamSpawnParams(teamID)

	return spawnParam.TeamObjectives or {}
end

function PreloadAI()
	PreloadTrail()
	PreloadMenu()
	PreloadGameArea()

	if _CScript.S0012161490807920329185850234985703984251463("build") then
		local gamemodesInBuild = {
			"TEAM_DEATHMATCH",
			"OSOK_TEAM_DEATHMATCH",
			"DUEL",
			"FREEFORALL",
			"OSOK_FREEFORALL",
			"KING",
			"DOMINATION",
			"GUNMODE",
			"CHIVALRY",
			"CHIVALRY_FFA",
			"PAYLOAD"
		}

		for _, v in pairs(gamemodesInBuild) do
			local gamemode = dofile(string.format(".\\DATA\\GAMEMODES\\%s.GM", v))

			for _, v in pairs(gamemode) do
				if (v.Type == "Global player infos" or v.Type == "Team infos") and v.Equipments then
					for k, equipment in pairs(v.Equipments) do
						if equipment then
							ManagerPreloadTemplate(WORLDIA, "BUILD:" .. equipment.Template, equipment.Template)
						end
					end
				end
			end
		end
	end

	CrownLogo = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusWinner.png")
	CrownLogoOff = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusWinnerGrey.png")
	CrownLogoPassFBX = MEDIA_Preload("./DATA/Assets/GPE/GPE_BONUS/GPE_CROWN/GPE_Bonus_Crown.FBX")
	RedBackground = MEDIA_Preload("./DATA/Assets/UI/Menus/Fondtext.png")
	GUNMODE_FontNameIndex = MEDIA_Preload(Font_ToString(FONTS.TheCrew_150_Bold_Alternatif))

	return MediasToPreload
end

function InitAI()
	this = {
		SndID = _CScript.S089407029592557573503077023498570398("MAN_GAME"),
		NetName = "Game_Manager"
	}

	InitNetworkSimple()
	InitGameArea()

	if _CScript.S06701413753424859944311602349857039() then
		SpectatorMode = true

		_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Versus")
	end

	for i = 0, 9 do
		table.insert(CountdownTimesToPulse, i * 1000)
	end

	_EngineFuncs[165](OnLeaveSession)
	_EngineFuncs[170](OnPlayerJoin)
	_EngineFuncs[169](OnPlayerLeave)
	_EngineFuncs[143](OnXPReward)
	_EngineFuncs[135](OnCoinChange)

	if _CScript.S0698069154485937693892070234985703() then
		BootcampScoreInit = true

		_EngineFuncs[115](OnGetBootcampScore)
	end

	_EngineFuncs[377](100, "UpdateMAN", 1)
	_EngineFuncs[377](201, "OnMapIsLoaded")
	_EngineFuncs[377](272, "OnResetNbFail")
	_EngineFuncs[377](273, "StartGame")
	_EngineFuncs[377](242, "OnAllPlayerConnected")
	_EngineFuncs[377](202, "OnLocalPlayerSpawn")
	_EngineFuncs[377](279, "OnTeamStatChanged")
	_EngineFuncs[377](247, "OnPlayerDied")
	_EngineFuncs[377](248, "OnPayloadReachedGoal")
end

function OnLeaveSession(playerID, ...)
	GAME_LogOut("OnLeaveSession", playerID, ...)

	HasLeftSession = true
	RematchMapName = nil
	RematchGamemodeName = nil
	NextGameMode = nil

	GAME_LogOut_Mandatory("SetNextGamemode ", NextGameMode)
end

function OnPlayerJoin(playerID)
	GAME_LogOut("OnPlayerJoin ", playerID)

	RematchMapName = nil
	RematchGamemodeName = nil
end

function OnPlayerLeave(playerID)
	GAME_LogOut("OnPlayerLeave ", playerID)

	if IsInStates("Game", "Game") then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Hud_Player_Disconnected")
	end

	RematchMapName = nil
	RematchGamemodeName = nil
end

function OnPlayerDied(playerID, deadEnterInfos)
	local gameParam = GetGameParams()

	if gameParam.UpdateGunOnKill then
		OnGunModePlayerDied(playerID, deadEnterInfos)
	end

	GAMEAREA_OnPlayerDied(playerID, deadEnterInfos)
end

function OnAllPlayerConnected()
	if GetGameParams().IsTutorial and MapLoadingInfos.IsAReload then
		_EngineFuncs[387](207)
	end
end

function OnLocalPlayerSpawn()
	if not HasAskedInstructions then
		TimerBeforeInstruction = 300
		HasAskedInstructions = true
	end

	if not ThisWorld.SkipSpawnPostEffect then
		_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_RESET")
	end
end

function OnGetBootcampScore(errorInfos, value)
	if not errorInfos then
		PreviousBestScore = value.score or 0
		CurrentBestScore = value.score or 0
	else
		_EngineFuncs[351]("[ONLINE]GetBootcampScore has failed error: ", errorInfos)

		PreviousBestScore = 0
		CurrentBestScore = 0
	end
end

function OnSetBootcampScore(errorInfos, res)
	if errorInfos then
		_EngineFuncs[351]("[ONLINE]OnSetBootcampScore has failed error: ", errorInfos)
	end
end

function OnResetNbFail()
	NbFailBootCamp = 0
end

function OnCoinChange(...)
	GAME_LogOut("OnCoinChange ", ...)
end

local function RewardSortingFunction(a, b)
	return b.Points < a.Points
end

function OnXPReward(hasError, rewardList)
	if not hasError then
		GAME_LogOut("Received reward list", rewardList)

		RewardInfos = {}

		for key, value in pairs(rewardList) do
			if value > 0 then
				if RewardKeyList[key] then
					table.insert(RewardInfos, {
						Name = LOC(RewardKeyList[key].Loc),
						Points = value,
						RawName = RewardKeyList[key].Loc
					})
				else
					_EngineFuncs[351]("[GPP][Morgan]Reward " .. tostring(key) .. " does not have a correct localisation!")
				end
			end
		end

		table.sort(RewardInfos, RewardSortingFunction)
	else
		_EngineFuncs[351]("Received error on reward list")

		RewardInfos = nil
	end
end

function OnLoadWorld(object)
	ThisWorld = object
	local gamemode = ThisWorld.GameMode or NextGameMode or GetGamemodeNameWithPlayerNumber()

	SetGamemode(gamemode, ThisWorld.GamemodeOverride)

	local gameParams = GetGameParams()

	if gameParams ~= nil and gameParams.IsMultiMatch ~= nil then
		if gameParams.IsMultiMatch == true then
			_CScript.S0223182359163783728911230234985703984251463252784(_EngineFuncs[352](SELECT_LUA, 15), GameMode, 5)
		end

		for gameModeName, layerName in pairs(GamemodeLayerNameList) do
			if gameModeName ~= GameMode then
				_EngineFuncs[359](WORLDIA, "WORLD_AI_ExcludeLayer", layerName)
			end
		end

		if gameParams.ExcludeLayer then
			if type(gameParams.ExcludeLayer) == "string" then
				_EngineFuncs[359](WORLDIA, "WORLD_AI_ExcludeLayer", gameParams.ExcludeLayer)
			else
				for _, layerName in pairs(gameParams.ExcludeLayer) do
					_EngineFuncs[359](WORLDIA, "WORLD_AI_ExcludeLayer", layerName)
				end
			end
		end
	end

	_EngineFuncs[359](BOT_MANAGER, "reset_pois")
	OnLoadWorldGameArea()
end

function OnMapIsLoaded(MapId, WorldFriendlyName)
	local gameParams = GetGameParams()

	if not MapLoadingInfos.IsAReload then
		_EngineFuncs[387](200)
	end

	local mapName = _EngineFuncs[352](SELECT_LUA, 16)

	TRACK_ContextStart("mapName", mapName)

	DiscordRichPresence = {
		state = mapName,
		details = "In game",
		largeImageKey = mapName
	}

	_EngineFuncs[99](DiscordRichPresence)

	MapLoadingInfos.LoadingMap = false
	MapLoadingInfos.RestartMap = nil
	MapLoadingInfos.ChangingMap = false
	DoApplyRestartToMap = false
	HasLeftSession = false

	if GameMode == "LOBBY" or GameMode == "REWARD" then
		_EngineFuncs[356](PLAYER_MANAGER, "LockScoreboard", true, GameMode == "LOBBY")
	else
		_EngineFuncs[356](PLAYER_MANAGER, "LockScoreboard", false, false)
	end

	local lastWasReward = ChangedGamemodeFrom == "REWARD"
	local lastWasGame = ChangedGamemodeFrom == "DUEL" or ChangedGamemodeFrom == "DUEL" or ChangedGamemodeFrom == "FREEFORALL" or ChangedGamemodeFrom == "TEAM_DEATHMATCH" or ChangedGamemodeFrom == "OSOK_FREEFORALL" or ChangedGamemodeFrom == "OSOK_TEAM_DEATHMATCH" or ChangedGamemodeFrom == "KING" or ChangedGamemodeFrom == "GUNMODE" or ChangedGamemodeFrom == "CHIVALRY" or ChangedGamemodeFrom == "CHIVALRY_FFA"

	if isMainMenu or GameMode ~= "REWARD" and not lastWasReward and not lastWasGame then
		_EngineFuncs[356](PLAYER_MANAGER, "ClearScoreboard")
	end

	TryLaunchConfetti()
	InitMenus()

	if gameParams.IsDominationMode then
		OnDominationModeIsLoaded()
	end
end

function OnDeleteWorld()
	_EngineFuncs[356](FADE_MANAGER, "StopFade", "MAN_GAME_map_load")
	_EngineFuncs[356](FADE_MANAGER, "StopFade", "PSPlus")

	if IsInStates("Game", "Game") then
		SetStateWrapper("Game", "GameEnd", {
			isFakeGameEnd = true
		})
	end

	RemoveAllHUDDialogBox()
	RemoveMenu()
	RemoveGameParameters()
	RemoveTimer()

	HasAskedInstructions = nil
	TimerBeforeInstruction = nil
	LastScoreDeltaPlayed = nil
	CanGoBackToLobby = false

	SetCurrentKing(nil)

	MapLoadingInfos.LoadingMap = true
	MapLoadingInfos.TimeToRestart = nil
	MapLoadingInfos.LostHost = nil
	DoApplyRestartToMap = false

	ResetGameArea()
	_CScript.S0912000056649646670339030234985703984251(this.SndID)

	RegisteredFlags = {}
	FlagCount = 0
end

function OnTeamStatChanged(EventID, TeamID, NewTeamStats, OldTeamStats)
	local gameParams = GetGameParams()

	if IsInStates("Game", "Game") then
		local paramMaxScore = MaxScore

		if paramMaxScore then
			local maxScore = 0

			for teamID, _ in pairs(_EngineFuncs[357](PLAYER_MANAGER, "GetTeams")) do
				local stats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamStats", teamID)

				if not stats then
					_EngineFuncs[351]("[GPP]trying to get stats of " .. tostring(teamID) .. " but Gamestats does not exist for it")
				else
					maxScore = math.max(maxScore, stats.Score)

					if paramMaxScore <= stats.Score then
						GameEndInfos.ReachedMaxScore = true

						StopGame()

						break
					end
				end
			end

			if gameParams.KillingIsScoring then
				local isTimeFinished = HasATimer and GetTimer() <= 0

				if not isTimeFinished then
					local delta = paramMaxScore - maxScore

					if not LastScoreDeltaPlayed or LastScoreDeltaPlayed ~= delta then
						LastScoreDeltaPlayed = delta

						if delta == 3 then
							_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_Match_3Frags")
						elseif delta == 2 then
							_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_Match_2Frags")
						elseif delta == 1 then
							_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_Match_LastFrag")
						end
					end
				end
			end
		end

		if IsInSuddenDeath then
			local statsBlue = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamStats", 0)
			local statsRed = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamStats", 1)

			if statsBlue.Score == statsRed.Score then
				local localPlayerLua = _EngineFuncs[352](WORLDIA, 44)

				_EngineFuncs[356](localPlayerLua, "AskDisplaySuddenDeathContinue")
			end
		end
	end

	if gameParams and gameParams.UpdateGunOnKill then
		local team = GetTeam(TeamID)

		for playerID, _ in pairs(team) do
			if IsInStates("Game", "Game") and OldTeamStats and NewTeamStats.GunModeLevel ~= OldTeamStats.GunModeLevel then
				OnPlayerGunModeLevelChanged(playerID, NewTeamStats)
			end

			local weapons = GetCurrentGuns(playerID)

			_EngineFuncs[387](300, playerID, weapons.MainHand, weapons.SecondHand)
		end
	end
end

function UpdateNetProxy()
	if not IsHost() then
		return
	end

	if NetProxy.NextGameMode ~= NilToZero(NextGameMode) then
		NetProxy.NextGameMode = NilToZero(NextGameMode)
	end

	if GameTimerLength ~= NetProxy.GameTimerLength then
		NetProxy.GameTimerLength = GameTimerLength
	end

	if GameTimerStart ~= NetProxy.GameTimerStart then
		NetProxy.GameTimerStart = GameTimerStart
	end
end

function OnReceiveData()
	if ZeroToNil(NetProxy.NextGameMode) ~= NextGameMode then
		NextGameMode = ZeroToNil(NetProxy.NextGameMode)

		GAME_LogOut_Mandatory("SetNextGamemode ", NextGameMode)
	end

	if NetProxy.GameTimerLength and GameTimerLength ~= NetProxy.GameTimerLength then
		GameTimerLength = NetProxy.GameTimerLength
	end

	if NetProxy.GameTimerStart and GameTimerStart ~= NetProxy.GameTimerStart then
		GameTimerStart = NetProxy.GameTimerStart
	end
end

function UpdateMAN()
	if not BootcampScoreInit and _CScript.S0698069154485937693892070234985703() then
		BootcampScoreInit = true

		_EngineFuncs[115](OnGetBootcampScore)
	end

	if GameMode then
		local gameParams = GetGameParams()

		if gameParams.IsDominationMode then
			UpdateDominationMode()
		end

		UpdateGamemode()
	end

	if DoApplyRestartToMap then
		ApplyRestartToMap()

		DoApplyRestartToMap = false
	end
end

function UpdateGamemode()
	UpdateGameCache()

	CamProxy = _EngineFuncs[352](CAMERALUA, 0)
	IsEditorMode = CamProxy == nil or not CamProxy.IsGameMode
	local localPlayerID = PID_GetRealLocalPlayerID()

	if SpectatorMode or not IsEditorMode and GameMode and _EngineFuncs[357](PLAYER_MANAGER, "IsPlayerRegistered", localPlayerID) then
		UpdateInstructions()
		UpdateTime()
		UpdateStates()
		UpdateMenus()
		UpdateGameArea()
	end

	UpdateRestartToMap()
	UpdateHUDDialogBox()
	UpdatePlayerPingTracking()
	UpdateNetProxy()
end

function GetTextColorCode(color)
	return "##C" .. tostring(math.min(9, math.floor(10 * color.x))) .. tostring(math.min(9, math.floor(10 * color.y))) .. tostring(math.min(9, math.floor(10 * color.z)))
end

function UpdateInstructions()
	if TimerBeforeInstruction then
		if TimerBeforeInstruction <= 0 then
			LocalplayerSpawnParam = not SpectatorMode and GetPlayerSpawnParams(PID_GetRealLocalPlayerID())

			if LocalplayerSpawnParam and LocalplayerSpawnParam.Instructions then
				local text = LOC(LocalplayerSpawnParam.Instructions)
				local teamID = GetPlayerTeam(PID_GetRealLocalPlayerID())

				if GetGameParams().TeamRepartition == "Parity" then
					local otherTeam = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", 1 - teamID)

					if otherTeam then
						local textColor = GetTextColorCode(otherTeam.HUDColor)
						text = string.gsub(text, "#Enemy", textColor .. LOC(otherTeam.TeamName) .. "##CC")
					end
				end

				local localTeam = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", teamID)
				local textColor = GetTextColorCode(localTeam.HUDColor)
				text = string.gsub(text, "#AllyTeam", textColor .. LOC(localTeam.TeamName) .. "##CC ")

				if GetGameParams().TutoScoreToBeat then
					text = string.gsub(text, "#TutoScore", GetGameParams().TutoScoreToBeat)
				end

				if LocalplayerSpawnParam.InstructionsSnd and InstructionSnd[localTeam.TeamName] then
					_CScript.S089911207579056319704596023498570(this.SndID, InstructionSnd[localTeam.TeamName])
				end

				CreatePromptMessageStr(text, 13, GetGameParams().MatchDisplayObjectiveTime or 3000, nil, false, true)
			end

			TimerBeforeInstruction = nil
		else
			TimerBeforeInstruction = TimerBeforeInstruction - _CScript.S0920048163272665575829650234985703984()
		end
	end
end

function UpdateRestartToMap()
	if MapLoadingInfos.TimeToRestart then
		local priority = 10
		local redBack = false
		local textToDisplay = LOC("GAMEFLOW_THANK_FOR_PLAYING", math.max(0, math.floor((MapLoadingInfos.TimeToRestart - _CScript.S06610442268839753174928102349857039842()) / 1000)))

		if MapLoadingInfos.LostHost then
			textToDisplay = LOC("NO_CONNECTION_TO_SERVER") .. "\n" .. textToDisplay
			priority = 252
			redBack = true
		end

		local needToUseEndGameDialogBox = DisplayStatesDatas.EndGameDialogBoxBaseID and DisplayStatesDatas.EndGameDialogBoxBaseID ~= UsedTimerDialogBox
		local needToUseRestartDialogBox = not DisplayStatesDatas.EndGameDialogBoxBaseID and not RestartDialogBoxID and RestartDialogBoxID ~= UsedTimerDialogBox
		local needToChangeDialogBox = needToUseEndGameDialogBox or needToUseRestartDialogBox

		if MapLoadingInfos.RestartText ~= textToDisplay or needToChangeDialogBox then
			UsedTimerDialogBox = DisplayStatesDatas.EndGameDialogBoxBaseID or RestartDialogBoxID

			if (not MapLoadingInfos.RestartText or needToUseRestartDialogBox) and not UsedTimerDialogBox then
				RestartDialogBoxID = CreateNewHUDDialogBox(Vector4(50, 50, -100), priority, nil, true)
				UsedTimerDialogBox = RestartDialogBoxID
			elseif DisplayStatesDatas.EndGameDialogBoxBaseID and RestartDialogBoxID then
				RemoveHUDDialogBox(RestartDialogBoxID)

				RestartDialogBoxID = nil
			end

			local staticTextStruct = {
				Class = "TypeText",
				Text = textToDisplay,
				Scale = DisplayStatesDatas.EndGameDialogBoxBaseID and 0.25 or 0.5
			}

			if not MapLoadingInfos.RestartText or needToChangeDialogBox then
				local baseStruct = {
					VAlign = "center",
					Class = "TypeGroup",
					Color = Vector4(0)
				}
				local baseID = AddHUDDialogBoxElement(baseStruct, UsedTimerDialogBox)

				if redBack then
					local staticImageStruct = {
						Class = "TypeImage",
						Scale = 6,
						Image = RedBackground,
						Color = Vector4(1, 1, 1, 1)
					}

					AddHUDDialogBoxElement(staticImageStruct, baseID)
				end

				RestartCounterTextID = AddHUDDialogBoxElement(staticTextStruct, baseID)

				PlayAppearHUDDialogBoxElement(baseID)
			else
				ChangeHUDDialogBoxElementStruct(RestartCounterTextID, staticTextStruct)
			end

			MapLoadingInfos.RestartText = textToDisplay
		end

		if MapLoadingInfos.TimeToRestart <= _CScript.S06610442268839753174928102349857039842() then
			RestartToMap(MapLoadingInfos.RestartMap)

			MapLoadingInfos.TimeToRestart = nil
		end
	elseif MapLoadingInfos.RestartText then
		if RestartDialogBoxID then
			RemoveHUDDialogBox(RestartDialogBoxID)
		end

		RestartDialogBoxID = nil
		RestartCounterTextID = nil
		MapLoadingInfos.RestartText = nil
	end
end

function UpdatePlayerPingTracking()
	local SECONDS_BETWEEN_PING_UPDATES = 60
	ping_timer = ping_timer or 0
	ping_timer = ping_timer + _CScript.S0920048163272665575829650234985703984() * 0.001

	if SECONDS_BETWEEN_PING_UPDATES < ping_timer then
		TRACK_SendPlayerPing()

		ping_timer = 0
	end
end

function UpdateGameCache()
	local localPeerID = PID_GetRealLocalPlayerID()

	if SpectatorMode or not _EngineFuncs[357](PLAYER_MANAGER, "IsPlayerRegistered", localPeerID) then
		localPeerID = -1
	end

	if localPeerID ~= -1 then
		local teamsStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")
		local teamScores = {}

		for teamId, infos in pairs(teamsStats) do
			teamScores[teamId] = infos.Score
		end

		local leaderboardTexture = nil

		if _EngineFuncs[357](PLAYER_MANAGER, "IsScoreboardOn") then
			leaderboardTexture = _EngineFuncs[357](PLAYER_MANAGER, "GetScoreboardTexture")
		end

		local localPlayerInfos = {
			TeamScores = teamScores,
			TimeLeft = HasATimer and GetTimer() or nil,
			LeaderboardTexture = leaderboardTexture,
			PlayerCardTexture = _EngineFuncs[357](MAN_CARD, "GetCardTexture", localPeerID)
		}

		if not SpectatorMode then
			local player = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayer", localPeerID)
			local playerTeam = GetPlayerTeam(localPeerID)
			local teamMedia = playerTeam and _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByPlayerID", localPeerID)
			localPlayerInfos.Color = teamMedia and teamMedia.UIColor or Vector4(0.5, 0.5, 0.5, 1)
			localPlayerInfos.ModelID = teamMedia and teamMedia.ModelID
			local localPlayerLifeRatio = player and _EngineFuncs[352](player.lua, 21) or 1
			local isDead = player and not _EngineFuncs[352](player.lua, 17) or false
			localPlayerInfos.Name = player and player.Name or ""
			localPlayerInfos.KillNumbers = _EngineFuncs[357](PLAYER_MANAGER, "GetFrags", localPeerID) or 0
			localPlayerInfos.Death = _EngineFuncs[357](PLAYER_MANAGER, "GetDeathTotal", localPeerID) or 0
			localPlayerInfos.TeamId = playerTeam
			localPlayerInfos.IsDead = isDead
			localPlayerInfos.LocalPlayerLifeRatio = localPlayerLifeRatio
			local gameParam = GetGameParams()

			if gameParam.UpdateGunOnKill and playerTeam then
				local teamsStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamStats", playerTeam)

				if teamsStats then
					localPlayerInfos.GunModeLevel = teamsStats.GunModeLevel
					local weapons = GetCurrentGuns(localPeerID)
					local weaponInfosMainHand = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", weapons.MainHand)
					local weaponInfosSecondHand = nil

					if weapons.SecondHand then
						weaponInfosSecondHand = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", weapons.SecondHand)
					end

					localPlayerInfos.GunMedia = {
						MainHand = {
							MediaID = weaponInfosMainHand.IconMedia,
							UseTeamColor = weaponInfosMainHand.IconUseTeamColor
						},
						SecondHand = weaponInfosSecondHand and {
							MediaID = weaponInfosSecondHand.IconMedia,
							UseTeamColor = weaponInfosSecondHand.IconUseTeamColor
						}
					}
					localPlayerInfos.NumberOfGuns = #gameParam.GunModeList
				end
			end
		end

		_EngineFuncs[353](WORLDIA, 8, localPlayerInfos)
	end
end

function UpdateStates()
	UpdateState("Display")
	UpdateState("Game")
end

function WaitPlayerDisplayEnter()
	RL_SetBlackWhiteParam(0)

	DisplayStatesDatas = {}
end

function WaitPlayerDisplayUpdate()
	return
end

function PreGameDisplayEnter()
	RL_SetBlackWhiteParam(0)

	DisplayStatesDatas = {
		HasPreTimerBeenDisplayed = false,
		LastDisplayedTime = "",
		DisplayDialogBoxID = CreateNewHUDDialogBox(Vector4(50, 50, -150), 10, nil, true)
	}

	if GetGameParams().GameStartMusic then
		_EngineFuncs[359](SOUND_MANAGER, "PlayMusic", GetGameParams().GameStartMusic.Name)
	end
end

function PreGameDisplayUpdate()
	local timeLeftBeforeMatch = GameTimerStart - _CScript.S06610442268839753174928102349857039842()
	local timeToDisplay = math.floor(timeLeftBeforeMatch / 1000 + 1)

	if DisplayStatesDatas.LastDisplayedTime ~= timeToDisplay then
		local staticTextStruct = {
			Class = "TypeText",
			Text = LOC("GAMEFLOW_START_IN", timeToDisplay)
		}

		if not DisplayStatesDatas.HasPreTimerBeenDisplayed then
			DisplayStatesDatas.StartInTextID = AddHUDDialogBoxElement(staticTextStruct, DisplayStatesDatas.DisplayDialogBoxID)
			DisplayStatesDatas.HasPreTimerBeenDisplayed = true
		else
			ChangeHUDDialogBoxElementStruct(DisplayStatesDatas.StartInTextID, staticTextStruct)
		end

		PlayAppearHUDDialogBoxElement(DisplayStatesDatas.StartInTextID, "Play_UI_TutoTimer_" .. timeToDisplay .. "sec", nil, {
			IsFade = true
		})

		DisplayStatesDatas.LastDisplayedTime = timeToDisplay
	end
end

function PreGameDisplayExit()
	RemoveHUDDialogBox(DisplayStatesDatas.DisplayDialogBoxID)
end

function GameDisplayEnter()
	DisplayStatesDatas = {}
	local gameParams = GetGameParams()

	if gameParams.CountDownSounds then
		DisplayStatesDatas.CountDownSoundsToDo = DeepCopy(gameParams.CountDownSounds)

		table.sort(DisplayStatesDatas.CountDownSoundsToDo, function (a, b)
			return b.Time <= a.Time
		end)
	end

	RL_SetBlackWhiteParam(0)
	ADD_HOT_NEWS(LOC("HOT_NEWS_WELCOMETO", _EngineFuncs[352](SELECT_LUA, 15) or "?"))
	_EngineFuncs[356](HUD_MANAGER, "UpdateLocalScreenMat")

	if GetGameParams().GameMusic then
		_EngineFuncs[359](SOUND_MANAGER, "PlayMusic", GetGameParams().GameMusic.Name)
	end

	local SpawnSound = nil

	if GetGamemode() == "LOBBY" then
		SpawnSound = "Init_PlayerSpawnLobby"
	else
		SpawnSound = "Init_PlayerSpawnMaps"
	end

	_CScript.S089911207579056319704596023498570(this.SndID, SpawnSound)
end

function GameDisplayUpdate()
	DisplayPromptMessages()

	if DisplayStatesDatas.CountDownSoundsToDo then
		for key, infos in pairs(DisplayStatesDatas.CountDownSoundsToDo) do
			local time = infos.Time * 1000

			if GetTimer() < time then
				_CScript.S089911207579056319704596023498570(this.SndID, infos.Sound)

				if infos.Text then
					if DisplayStatesDatas.DisplayDialogBoxID then
						RemoveHUDDialogBox(DisplayStatesDatas.DisplayDialogBoxID)
					end

					DisplayStatesDatas.DisplayDialogBoxID = CreateNewHUDDialogBox(Vector4(50, 50, -150), 11, nil, true, {
						HideWhenNotAtTop = true
					})
					local staticTextStruct = {
						Class = "TypeText",
						Text = LOC(infos.Text),
						Color = Vector4(1, 1, 1, 0.2)
					}
					local countdownTextID = AddHUDDialogBoxElement(staticTextStruct, DisplayStatesDatas.DisplayDialogBoxID)

					PlayAppearHUDDialogBoxElement(countdownTextID, "")
					RemoveHUDDialogBoxAfter(DisplayStatesDatas.DisplayDialogBoxID, 1500)
				end

				DisplayStatesDatas.CountDownSoundsToDo[key] = nil
			end
		end
	end

	if HasATimer and GetTimer() < 6000 then
		if DisplayStatesDatas.LastTimer then
			local needPulse = false

			for _, time in pairs(CountdownTimesToPulse) do
				local realTime = time + 1000
				needPulse = needPulse or realTime < DisplayStatesDatas.LastTimer and GetTimer() <= realTime

				if needPulse then
					break
				end
			end

			if needPulse then
				_EngineFuncs[356](HUD_MANAGER, "PulseTimer")
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Hud_EndMatchs_Counter")
			end
		end

		DisplayStatesDatas.LastTimer = GetTimer()
	end
end

function GameDisplayExit()
	if DisplayStatesDatas.DisplayDialogBoxID then
		RemoveHUDDialogBox(DisplayStatesDatas.DisplayDialogBoxID)
	end
end

function MatchFinishedDisplayEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mc_Sfx_MatchFinished_Bn")
	_EngineFuncs[356](HUD_MANAGER, "ForceHideHUD", true)
	_EngineFuncs[356](MAN_INTEL, "ForceHideIntels", true, "MatchFinished")
	_EngineFuncs[356](PLAYER_MANAGER, "HideKillLogs", "GAME")

	if _CScript.S06701413753424859944311602349857039() then
		return
	end

	local matchFinishedBaseStruct = {
		Class = "TypeGroup_V",
		VAlign = "top",
		Color = Vector4(0, 0, 0, 0)
	}
	DisplayStatesDatas = {
		MatchFinishedTimer = 2000,
		IsMatchFinishedDisplayed = false,
		PostGameTimer = 2000,
		DisplayDialogBoxID = CreateNewHUDDialogBox(Vector4(50, 75, -100), 10, nil, true),
		MatchFinishedTimestamp = _CScript.S09231836102136961342571202349857039()
	}

	RL_SetBlackWhiteParam(0)

	DisplayStatesDatas.MatchFinishedBaseID = AddHUDDialogBoxElement(matchFinishedBaseStruct, DisplayStatesDatas.DisplayDialogBoxID)
	local text = LOC("GAME_GameFinished")
	local isBootCamp = GameMode == "BOOT_CAMP" or GameMode == "BOOT_CAMP_TUTORIAL"

	if isBootCamp then
		text = LOC("GAME_TimesUp")
	end

	if GameEndInfos.OnNoMatch then
		text = LOC("GAME_GameCanceled")
	end

	local matchFinishedTextStruct = {
		Class = "TypeText",
		Scale = 1,
		Text = text
	}
	local matchFinishedTextID = AddHUDDialogBoxElement(matchFinishedTextStruct, DisplayStatesDatas.MatchFinishedBaseID)

	PlayAppearHUDDialogBoxElement(matchFinishedTextID)
end

function MatchFinishedDisplayUpdate()
	if _CScript.S06701413753424859944311602349857039() then
		if GameEndInfos.OnNoMatch then
			if not CanGoBackToLobby then
				CanGoBackToLobby = true
			end
		else
			SetStateWrapper("Display", "PostGameDisplay")
		end

		return
	end

	DisplayStatesDatas.MatchFinishedTimer = DisplayStatesDatas.MatchFinishedTimer - _CScript.S0920048163272665575829650234985703984()

	if DisplayStatesDatas.MatchFinishedTimer <= 0 and GameEndInfos.UpdatedWithMaster then
		if not DisplayStatesDatas.IsMatchFinishedDisplayed then
			local matchFinishedTextStruct = nil
			local isBootCamp = GameMode == "BOOT_CAMP" or GameMode == "BOOT_CAMP_TUTORIAL"

			if isBootCamp then
				local teamStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")
				local playerID = PID_GetRealLocalPlayerID()
				local masterTeamID = GetPlayerTeam(playerID)
				local text = nil

				if GetGameParams().TutoScoreToBeat < teamStats[masterTeamID].Score then
					text = LOC("TUTO_WELLDONE")
				else
					text = LOC("TUTO_NICE_TRY")
				end

				matchFinishedTextStruct = {
					Class = "TypeText",
					Scale = 0.75,
					Text = text
				}
			elseif GameEndInfos.ReachedGoal then
				local winTeamInfos = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", GameEndInfos.WinningteamID)
				local textColor = GetTextColorCode(winTeamInfos.HUDColor)
				matchFinishedTextStruct = {
					Class = "TypeText",
					Scale = 0.75,
					Text = LOC("GAME_PlayerWonTheGame", textColor .. LOC(winTeamInfos.TeamName) .. "##CC")
				}
			elseif GameEndInfos.ReachedFinalGun then
				local winTeamInfos = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", GameEndInfos.WinningteamID)
				local textColor = GetTextColorCode(winTeamInfos.HUDColor)
				matchFinishedTextStruct = {
					Class = "TypeText",
					Scale = 0.75,
					Text = LOC("GAME_PlayerWonTheGame", textColor .. LOC(winTeamInfos.TeamName) .. "##CC")
				}
			elseif GameEndInfos.ReachedMaxScore then
				local winTeamInfos = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", GameEndInfos.WinningteamID)
				local textColor = GetTextColorCode(winTeamInfos.HUDColor)
				matchFinishedTextStruct = {
					Class = "TypeText",
					Scale = 0.75,
					Text = LOC("GAME_PlayerReachTheScore", textColor .. LOC(winTeamInfos.TeamName) .. "##CC")
				}
			elseif GameEndInfos.TimeFinished then
				matchFinishedTextStruct = {
					Class = "TypeText",
					Scale = 0.75,
					Text = LOC("GAME_TimesUp")
				}
			else
				local text = nil

				if GameEndInfos.OnNoMatch then
					text = LOC("GAME_NoEnemies")
				else
					text = LOC("GAME_NoMoreEnemies")
				end

				matchFinishedTextStruct = {
					Class = "TypeText",
					Scale = 0.75,
					Text = text
				}
			end

			local matchFinishedTextID = AddHUDDialogBoxElement(matchFinishedTextStruct, DisplayStatesDatas.MatchFinishedBaseID)

			PlayAppearHUDDialogBoxElement(matchFinishedTextID)

			DisplayStatesDatas.IsMatchFinishedDisplayed = true
		end

		DisplayStatesDatas.PostGameTimer = DisplayStatesDatas.PostGameTimer - _CScript.S0920048163272665575829650234985703984()

		if DisplayStatesDatas.PostGameTimer <= 0 then
			if GameEndInfos.OnNoMatch then
				if not CanGoBackToLobby then
					CanGoBackToLobby = true
				end
			else
				SetStateWrapper("Display", "PostGameDisplay")
			end
		end
	end

	if DisplayStatesDatas.MatchFinishedTimestamp then
		local timeElapsed = _CScript.S09231836102136961342571202349857039() - DisplayStatesDatas.MatchFinishedTimestamp
		local factor = 0.3 * math.min(math.max(0, timeElapsed / 1500), 1)

		RL_SetBlackWhiteParam(factor)
	end
end

function MatchFinishedDisplayExit()
	_EngineFuncs[356](HUD_MANAGER, "ForceHideHUD", false)
	_EngineFuncs[356](MAN_INTEL, "ForceHideIntels", false, "MatchFinished")
	_EngineFuncs[356](PLAYER_MANAGER, "ShowKillLogs", "GAME")

	if _CScript.S06701413753424859944311602349857039() then
		return
	end

	if DisplayStatesDatas.DisplayDialogBoxID then
		RemoveHUDDialogBox(DisplayStatesDatas.DisplayDialogBoxID)
	end
end

function PostGameDisplayEnter()
	_EngineFuncs[356](HUD_MANAGER, "ForceHideHUD", true)
	_EngineFuncs[356](MAN_INTEL, "ForceHideIntels", true, "PostGame")
	_EngineFuncs[356](PLAYER_MANAGER, "HideKillLogs", "GAME")
	_EngineFuncs[356](HUD_MANAGER, "UpdateLocalScreenMat")

	if _CScript.S06701413753424859944311602349857039() then
		return
	end

	local isBootCamp = GameMode == "BOOT_CAMP" or GameMode == "BOOT_CAMP_TUTORIAL"
	local baseDialogBoxElementStruct = {
		VAlign = "top",
		Class = "TypeGroup_V",
		Width = 1000,
		Color = Vector4(0, 0, 0, 0),
		ExtendBorder = Vector4(0, 800, 0, 0)
	}
	DisplayStatesDatas = {
		IsMultiplayerUnlockDisplayed = false,
		IsHighScoreDisplayed = false,
		IsRankDisplayed = false,
		IsScoreDisplayed = false,
		IsButtonsDisplayed = false,
		PostGameDisplayTimer = 0,
		DisplayDialogBoxID = CreateNewHUDDialogBox(Vector4(50, 130, -100), 10, isBootCamp, true, {
			NoVR2DScale = 0.65
		})
	}
	DisplayStatesDatas.EndGameDialogBoxBaseID = AddHUDDialogBoxElement(baseDialogBoxElementStruct, DisplayStatesDatas.DisplayDialogBoxID)

	if not SpectatorMode then
		local localPlayerLua = _EngineFuncs[352](WORLDIA, 44)

		_EngineFuncs[356](localPlayerLua, "PlayerMenuEnter")
	end

	if GetGameParams().GameEndMusic then
		_EngineFuncs[359](SOUND_MANAGER, "PlayMusic", GetGameParams().GameEndMusic.Name)
	end

	local CNNText = nil

	if isBootCamp then
		local isTutorial = GameMode == "BOOT_CAMP_TUTORIAL"

		if isTutorial then
			local teamStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")
			local playerID = PID_GetRealLocalPlayerID()
			local masterTeamID = GetPlayerTeam(playerID)
			local baseHiScoreRAlingDialogBoxElementStruct = {
				Class = "TypeGroup_H",
				HAlign = "right",
				VAlign = "top",
				Color = Vector4(0, 0, 0, 0),
				ExtendBorder = Vector4(0, 0, 0, 0)
			}
			local highScoreRAlingDialogBoxBaseID = AddHUDDialogBoxElement(baseHiScoreRAlingDialogBoxElementStruct, DisplayStatesDatas.EndGameDialogBoxBaseID)
			local baseHiScoreDialogBoxElementStruct = {
				Height = 100,
				VAlign = "top",
				Class = "TypeGroup_V",
				Color = Vector4(0, 0, 0, 0),
				ExtendBorder = Vector4(0, 0, 0, 0)
			}
			highScoreDialogBoxBaseID = AddHUDDialogBoxElement(baseHiScoreDialogBoxElementStruct, highScoreRAlingDialogBoxBaseID)
			local hiScoreTextStruct = {
				Class = "TypeText",
				Scale = 0.5,
				Text = LOC("TUTO_HI_SCORE"),
				EffectMatrix = TextMatrix
			}
			local hiScoreTextID = AddHUDDialogBoxElement(hiScoreTextStruct, highScoreDialogBoxBaseID)
			local hiScoreValueTextStruct = {
				Class = "TypeText",
				Scale = 0.5,
				Text = LOCfloat(PreviousBestScore or 0),
				EffectMatrix = ScoreMatrix
			}
			DisplayStatesDatas.HighScoreValueTextStructID = AddHUDDialogBoxElement(hiScoreValueTextStruct, highScoreDialogBoxBaseID)

			PlayAppearHUDDialogBoxElement(highScoreDialogBoxBaseID, "", nil, {
				IsFade = true
			})
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_Boot_HighScore")

			if teamStats[masterTeamID].Score < GetGameParams().TutoScoreToBeat then
				NbFailBootCamp = NbFailBootCamp + 1

				_CScript.S089911207579056319704596023498570(this.SndID, "Play_VO_TutoBoot_Fail")
			else
				NbFailBootCamp = 0

				if PreviousBestScore < CurrentBestScore and PreviousBestScore == 0 then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_VO_TutoBoot_Completed")
				end
			end

			TRACK_ContextStop("mapName", _EngineFuncs[352](SELECT_LUA, 16), {
				score = teamStats[masterTeamID].Score
			})
		end

		CNNText = LOC("HOT_NEWS_BWAH")
	else
		if GameEndInfos.WinningteamID then
			CNNText = LOC("HOT_NEWS_TEAMWON", _EngineFuncs[357](PLAYER_MANAGER, "GetTeamName", GameEndInfos.WinningteamID))
		else
			CNNText = LOC("HOT_NEWS_DRAW")
		end

		if SpectatorMode then
			local text, color = nil

			if GameEndInfos.WinningteamID then
				local teamInfos = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", GameEndInfos.WinningteamID)
				local teamColorText = GetTextColorCode(teamInfos.HUDColor)
				teamColorText = teamColorText .. tostring(teamInfos.TeamName) .. "##CC"
				text = LOC("GAMEFLOW_TEAM_WIN", teamColorText)
				color = Vector4(0.2, 0.2, 0.8, 1)
			else
				text = LOC("GAMEFLOW_DRAW")
				color = Vector4(0.8, 0.8, 0.8, 1)
			end

			local WLTextStruct = {
				Class = "TypeText",
				Scale = 1,
				Text = text,
				Color = color
			}
			local WLStaticTextID = AddHUDDialogBoxElement(WLTextStruct, DisplayStatesDatas.EndGameDialogBoxBaseID)

			PlayAppearHUDDialogBoxElement(WLStaticTextID)
		else
			local playerTeam = GetPlayerTeam(PID_GetRealLocalPlayerID())
			local text = nil

			if not GameEndInfos.OnGiveUp and GameEndInfos.DrawTeamIDs and GameEndInfos.DrawTeamIDs[playerTeam] then
				text = LOC("GAMEFLOW_DRAW")

				_EngineFuncs[356](SOUND_MANAGER, "LaunchSoundOnPlayer", "Play_UI_Hud_Matchs_Draw")
			elseif GameEndInfos.OnGiveUp or GameEndInfos.WinningteamID and playerTeam == GameEndInfos.WinningteamID then
				text = LOC("GAMEFLOW_YOU_WIN")

				_EngineFuncs[356](SOUND_MANAGER, "LaunchSoundOnPlayer", "Play_UI_Hud_Matchs_Win")
			else
				text = LOC("GAMEFLOW_YOU_LOSE")

				_EngineFuncs[356](SOUND_MANAGER, "LaunchSoundOnPlayer", "Play_UI_Hud_Matchs_Lose")
			end

			local WLTextStruct = {
				Class = "TypeText",
				Scale = 1,
				Text = text
			}
			local WLStaticTextID = AddHUDDialogBoxElement(WLTextStruct, DisplayStatesDatas.EndGameDialogBoxBaseID)

			PlayAppearHUDDialogBoxElement(WLStaticTextID)
		end
	end

	ADD_HOT_NEWS(CNNText)
end

function PostGameDisplayUpdate()
	if not _CScript.S06701413753424859944311602349857039() and not IsDevMode() and not MapLoadingInfos.LostHost then
		local isTutorial = GameMode == "BOOT_CAMP" or GameMode == "BOOT_CAMP_TUTORIAL"

		if isTutorial then
			local playerID = PID_GetRealLocalPlayerID()
			local masterTeamID = GetPlayerTeam(playerID)
			local teamStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")
			local isHighScore = not PreviousBestScore or PreviousBestScore < CurrentBestScore
			local tutodone = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "TutorialDone")

			if tutodone then
				DisplayStatesDatas.IsMultiplayerUnlockDisplayed = true
			end

			local isMultiplayerUnlocked = GetGameParams().TutoScoreToBeat < teamStats[masterTeamID].Score and (not PreviousBestScore or PreviousBestScore < GetGameParams().TutoScoreToBeat)
			local timeToDisplayUnlocked = (isHighScore and 2000 or 0) + 2000
			local timeToDisplayButtons = (isMultiplayerUnlocked and 2000 or 0) + timeToDisplayUnlocked

			if timeToDisplayButtons < DisplayStatesDatas.PostGameDisplayTimer and not DisplayStatesDatas.IsButtonsDisplayed then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_Boot_ButtonsAppear")

				local baseButtonStruct = {
					Class = "TypeGroup_V",
					Color = Vector4(0, 0, 0, 0)
				}
				local baseButtonTextID = AddHUDDialogBoxElement(baseButtonStruct, DisplayStatesDatas.EndMessID)
				local paramButtons = {
					Scale = 2,
					TextOffset = Vector4(0, 12, 0, 0),
					Color = Vector4(1, 1, 1, 1),
					ExtendBorder = Vector4(0, 50, 0, 50)
				}
				local paramCB = {
					FadeOutTime = 200,
					fname = "Reload"
				}
				local restartTextStruct = BuildButtonChevrons("GameRetry", LOC("GAME_RETRY"), "ButtonCallback", paramCB, paramButtons)
				restartTextStruct.PlaySoundOnHover = "Play_UI_Menu_Button"
				restartInStaticTextID = AddHUDDialogBoxElement(restartTextStruct, baseButtonTextID)
				local secondButton = nil

				if tutodone then
					secondButton = "exit"
				elseif _CScript.S06941634690973393223984402349857() then
					secondButton = "exit"

					_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "TutorialDone", true)
				else
					local score = math.max(CurrentBestScore or 0, PreviousBestScore or 0)

					if GetGameParams().TutoScoreToBeat < score then
						_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "TutorialDone", true)

						secondButton = "versus"
					end
				end

				if secondButton then
					local exitTextStruct = nil

					if secondButton == "versus" then
						paramCB = {
							FadeOutTime = 200,
							FromBootcamp = true,
							fname = "LaunchLobby",
							NetSessionMode = "Quickplay"
						}
						exitTextStruct = BuildButtonChevrons("Versus", LOC("MENU_VERSUS"), "ButtonCallback", paramCB, paramButtons)
					else
						local menuWorld = _EngineFuncs[357](MENUWORLD, "GetMenuWorld")
						paramCB = {
							FadeOutTime = 200,
							fname = "RestartToMap",
							params = {
								menuWorld
							}
						}
						exitTextStruct = BuildButtonChevrons("GameExit", LOC("GAME_EXIT"), "ButtonCallback", paramCB, paramButtons)
					end

					exitTextStruct.PlaySoundOnHover = "Play_UI_Menu_Button"
					restartInStaticTextID = AddHUDDialogBoxElement(exitTextStruct, baseButtonTextID)
				end

				PlayAppearHUDDialogBoxElement(baseButtonTextID, "", nil, {
					IsFade = false,
					Direction = Vector4(-1, 0, 0)
				})

				if DisplayStatesDatas.MultiplayerAvaliableTextID then
					RemoveHUDDialogBoxElement(DisplayStatesDatas.MultiplayerAvaliableTextID, false, nil, {
						IsSwipe = true,
						Direction = Vector4(1, 0, 0)
					})

					DisplayStatesDatas.MultiplayerAvaliableTextID = nil
				end

				DisplayStatesDatas.IsButtonsDisplayed = true
			elseif isMultiplayerUnlocked and timeToDisplayUnlocked < DisplayStatesDatas.PostGameDisplayTimer and not DisplayStatesDatas.IsMultiplayerUnlockDisplayed then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_Boot_MultiUnlock")

				local scoreTextStruct = {
					Class = "TypeText",
					Text = LOC("GAME_MULTIPLAYER_AVALIABLE"),
					EffectMatrix = TextMatrix,
					Color = Vector4(0.36, 0.98, 0.14, 1)
				}
				DisplayStatesDatas.MultiplayerAvaliableTextID = AddHUDDialogBoxElement(scoreTextStruct, DisplayStatesDatas.EndMessID)

				PlayAppearHUDDialogBoxElement(DisplayStatesDatas.MultiplayerAvaliableTextID)

				DisplayStatesDatas.IsMultiplayerUnlockDisplayed = true
			elseif isHighScore and DisplayStatesDatas.PostGameDisplayTimer > 2000 and not DisplayStatesDatas.IsHighScoreDisplayed then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_Boot_NewHighScore")

				local color = Vector4(0.8, 0.8, 0.1, 1)
				local scoreTextStruct = {
					Class = "TypeText",
					Text = LOC("GAME_NewHighScore"),
					EffectMatrix = TextMatrix,
					Color = color
				}

				ChangeHUDDialogBoxElementStruct(DisplayStatesDatas.ScoreStaticTextID, scoreTextStruct)

				local hiScoreValueTextStruct = {
					Scale = 0.5,
					Class = "TypeText",
					Text = LOCfloat(CurrentBestScore),
					EffectMatrix = ScoreMatrix,
					Color = color
				}

				ChangeHUDDialogBoxElementStruct(DisplayStatesDatas.HighScoreValueTextStructID, hiScoreValueTextStruct)
				BumpHUDDialogBoxElement(DisplayStatesDatas.HighScoreValueTextStructID, 10, 500, 0.2, 500)
				BumpHUDDialogBoxElement(DisplayStatesDatas.ScoreStaticTextID, 10, 500, 0.2, 500)

				DisplayStatesDatas.IsHighScoreDisplayed = true
			elseif not DisplayStatesDatas.IsScoreDisplayed then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_Boot_CurrentScore")

				local scoreBaseStruct = {
					Class = "TypeGroup_V",
					Color = Vector4(0, 0, 0, 0),
					ExtendBorder = Vector4(0, 0, 0, 0)
				}
				local scoreBaseStaticTextID = AddHUDDialogBoxElement(scoreBaseStruct, DisplayStatesDatas.EndGameDialogBoxBaseID)
				local scoreTextStruct = {
					Class = "TypeText",
					Scale = 0.5,
					Text = LOC("GAME_Score"),
					EffectMatrix = TextMatrix
				}
				DisplayStatesDatas.ScoreStaticTextID = AddHUDDialogBoxElement(scoreTextStruct, scoreBaseStaticTextID)
				local scoreValueTextStruct = {
					Class = "TypeText",
					Text = LOCfloat(teamStats[masterTeamID].Score),
					EffectMatrix = ScoreMatrix
				}
				local scoreValueStaticTextID = AddHUDDialogBoxElement(scoreValueTextStruct, scoreBaseStaticTextID)
				local endMessBaseStruct = {
					Height = 800,
					VAlign = "center",
					Class = "TypeGroup",
					Color = Vector4(0, 0, 0, 0),
					ExtendBorder = Vector4(0, 0, 0, 0)
				}
				DisplayStatesDatas.EndMessID = AddHUDDialogBoxElement(endMessBaseStruct, DisplayStatesDatas.EndGameDialogBoxBaseID)

				PlayAppearHUDDialogBoxElement(scoreBaseStaticTextID)

				DisplayStatesDatas.IsScoreDisplayed = true
			end
		elseif DisplayStatesDatas.PostGameDisplayTimer >= 2000 then
			if not CanGoBackToLobby then
				CanGoBackToLobby = true
			end
		elseif DisplayStatesDatas.PostGameDisplayTimer >= 1000 then
			if not DisplayStatesDatas.IsScoreDisplayed then
				if not SpectatorMode then
					local teamStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")
					local playerID = PID_GetRealLocalPlayerID()
					local masterTeamID = GetPlayerTeam(playerID)
					local gameParam = GetGameParams()

					if not gameParam.HideScoreAtEndOfMatch then
						if gameParam.DisplayOnlySelfAtEndOfMatch then
							local endTextStruct = {
								Class = "TypeText",
								Scale = 0.5,
								Text = LOC("GAME_Score") .. " : " .. teamStats[masterTeamID].Score,
								EffectMatrix = ScoreMatrix
							}
							local scoreID = AddHUDDialogBoxElement(endTextStruct, DisplayStatesDatas.EndGameDialogBoxBaseID)

							PlayAppearHUDDialogBoxElement(scoreID)
						else
							local masterTeamMedias = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", masterTeamID)
							local otherTeamID = 1 - masterTeamID
							local otherTeamMedias = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", otherTeamID)
							local scoreTextStruct = {
								Class = "TypeGroup_H",
								Color = Vector4(0, 0, 0, 0),
								ExtendBorder = Vector4(0, 0, 0, 0),
								EffectMatrix = ScoreMatrix
							}
							local scoreStaticTextID = AddHUDDialogBoxElement(scoreTextStruct, DisplayStatesDatas.EndGameDialogBoxBaseID)
							local allyScoreTextStruct = {
								Class = "TypeText",
								Text = teamStats[masterTeamID].Score,
								Color = masterTeamMedias.HUDColor
							}

							AddHUDDialogBoxElement(allyScoreTextStruct, scoreStaticTextID)

							local midScoreTextStruct = {
								Text = " - ",
								Class = "TypeText",
								ExtendBorder = Vector4(100, 0, 0, 0)
							}

							AddHUDDialogBoxElement(midScoreTextStruct, scoreStaticTextID)

							local ennemyScoreTextStruct = {
								Class = "TypeText",
								Text = teamStats[otherTeamID] and teamStats[otherTeamID].Score or 0,
								Color = otherTeamMedias.HUDColor
							}

							AddHUDDialogBoxElement(ennemyScoreTextStruct, scoreStaticTextID)
							PlayAppearHUDDialogBoxElement(scoreStaticTextID)
						end
					end
				end

				DisplayStatesDatas.IsScoreDisplayed = true
			end
		elseif DisplayStatesDatas.PostGameDisplayTimer >= 500 and not DisplayStatesDatas.IsRankDisplayed and GetGameParams().DisplayOnlySelfAtEndOfMatch then
			local playerID = PID_GetRealLocalPlayerID()
			local masterTeamID = GetPlayerTeam(playerID)
			local rank = _EngineFuncs[357](PLAYER_MANAGER, "GetGameplayTeamRank", masterTeamID)
			local rankText = GetRankToText(rank)
			local rankColor = GetRankToColor(rank)
			local rankTextTextStruct = {
				Class = "TypeText",
				Scale = 1,
				Text = rankText,
				EffectMatrix = ScoreMatrix
			}

			if rankColor then
				rankTextTextStruct.Shader = FontShaderForDialogBox
				rankTextTextStruct.Color = rankColor
			end

			local rankTextID = AddHUDDialogBoxElement(rankTextTextStruct, DisplayStatesDatas.EndGameDialogBoxBaseID)

			if rankColor then
				SetHUDDialogBoxTimerInShaderArgs(rankTextID, true)
			end

			PlayAppearHUDDialogBoxElement(rankTextID)

			DisplayStatesDatas.IsRankDisplayed = true
		end
	elseif not CanGoBackToLobby then
		CanGoBackToLobby = true
	end

	if DisplayStatesDatas.PostGameDisplayTimer then
		DisplayStatesDatas.PostGameDisplayTimer = DisplayStatesDatas.PostGameDisplayTimer + _CScript.S0920048163272665575829650234985703984()
	end
end

function PostGameDisplayExit()
	_EngineFuncs[356](HUD_MANAGER, "ForceHideHUD", false)
	_EngineFuncs[356](MAN_INTEL, "ForceHideIntels", false, "PostGame")
	_EngineFuncs[356](PLAYER_MANAGER, "ShowKillLogs", "GAME")

	if _CScript.S06701413753424859944311602349857039() then
		return
	end

	RemoveHUDDialogBox(DisplayStatesDatas.DisplayDialogBoxID)
end

function GameChangeMapEnter()
	GamestatesDatas = {}

	LockPlayers(true, GetGameParams().KeepHandOnMatchEnd)
end

function GameChangeMapUpdate()
	return
end

function GameChangeMapExit()
	LockPlayers(false)
end

function WaitingPlayersEnter()
	GamestatesDatas = {
		WaitingPlayerCountDown = 5000
	}
	NetProxy.MasterStarted = false
end

function WaitingPlayersUpdate()
	local masterStarted = NetProxy.MasterStarted

	if not MapLoadingInfos.LoadingMap then
		local enougthPlayers = _EngineFuncs[357](MANNET, "GetMaxPlayers") <= _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayerCount")
		local waitingTimeElapsed = GamestatesDatas.WaitingPlayerCountDown <= 0
		GamestatesDatas.WaitingPlayerCountDown = GamestatesDatas.WaitingPlayerCountDown - _CScript.S0920048163272665575829650234985703984()

		if masterStarted then
			if not GameTimerStart or GameTimerStart < _CScript.S06610442268839753174928102349857039842() or not GetGameParams().TimeBeforeMatchStart then
				SetStateWrapper("Game", "Game")
			else
				SetStateWrapper("Game", "StartCountDown")
			end
		elseif IsHost() and (enougthPlayers or waitingTimeElapsed) then
			NetProxy.MasterStarted = true

			if GetGameParams().TimeBeforeMatchStart then
				SetStateWrapper("Game", "StartCountDown")
			elseif GetGameParams().TimerStartOnEvent then
				SetStateWrapper("Game", "WaitStartEvent")
			else
				SetStateWrapper("Game", "Game")
			end
		end
	end
end

function WaitingPlayersExit()
	if GetGameParams().MatchMaxTime then
		RemoveTimer()
		SetTimerLength(GetGameParams().MatchMaxTime)
		PauseTimer("MAN_GAME")
	end
end

function WaitStartEventEnter()
	GamestatesDatas = {}
end

function WaitStartEventUpdate()
	return
end

function WaitStartEventExit()
	return
end

function StartCountDownEnter()
	GamestatesDatas = {}

	SetStateWrapper("Display", "PreGameDisplay")
	LockPlayers(true)
	TimerAddTimeToGameStart(GetGameParams().TimeBeforeMatchStart)
	StartTimer("MAN_GAME")
	_EngineFuncs[356](SOUND_MANAGER, "LaunchSound", "Play_Sfx_Counter_MatchStart", Vector4(0), 4000, {})
	_EngineFuncs[387](193, GameTimerStart)
end

function StartCountDownUpdate()
	LockPlayers(true)

	local timeLeftBeforeMatch = GameTimerStart - _CScript.S06610442268839753174928102349857039842()

	if timeLeftBeforeMatch < 0 then
		SetStateWrapper("Game", "Game")
	end
end

function StartCountDownExit()
	LockPlayers(false)
end

function SessionStateCallback(err, res)
	if err then
		_EngineFuncs[349]("error while calling ONLINE_SetSessionStateV2", err)
	end
end

function GameEnter()
	GAME_LogOut_Mandatory("Game Start ", GameMode)

	GamestatesDatas = {
		HasDisplayedSuddenDeath = false,
		LastTeamWinTimer = 0,
		LastTeamWinImunityTimer = 0
	}
	IsInSuddenDeath = false

	SetStateWrapper("Display", "GameDisplay")

	local isBootCamp = GameMode == "BOOT_CAMP" or GameMode == "BOOT_CAMP_TUTORIAL"

	if isBootCamp and NbFailBootCamp >= 1 then
		_EngineFuncs[387](271)
	end

	local globalGameInfos = GetGameParams()

	if globalGameInfos.UpdateLeaderBoard then
		local localPlayerLua = _EngineFuncs[352](WORLDIA, 44)

		if localPlayerLua then
			MatchIDTag = {
				mapName = _EngineFuncs[352](SELECT_LUA, 16),
				gameMode = GameMode,
				playerPosition = PID_GetRealLocalPlayerID(),
				playerLife = _EngineFuncs[352](WORLDIA, 26),
				playerSpeed = _EngineFuncs[352](WORLDIA, 27),
				botMode = _EngineFuncs[352](WORLDIA, 56),
				playerTeam = GetPlayerTeam(PID_GetRealLocalPlayerID()),
				characterInfo = _EngineFuncs[357](localPlayerLua, "this", "CharacterTeamMediaMeshID"),
				bRev = _FFILocalFuncs[31]()
			}
			local potm = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayerOfTheMatch")

			if potm then
				for pid, player in pairs(potm) do
					MatchIDTag["gPid" .. pid] = _CScript.S0651046522142578137930410234985703984251(player.Peer) or "-1"
				end
			end

			local matchID = tostring(_EngineFuncs[357](WORLDIA, "WORLD_AI_GetMapSessionID"))

			TRACK_ContextStart("matchId", matchID, MatchIDTag, true)

			if GetGameParams().IsMultiMatch == true then
				_EngineFuncs[117](_CScript.S065802449859014768061418023498570398(), matchID, 1, GetGamemode(), SessionStateCallback)
			end
		end
	end

	StartTimer("MAN_GAME")
	SetGameAreaActive(true)

	if globalGameInfos.GunModeList then
		MaxScore = #globalGameInfos.GunModeList + 1
	elseif globalGameInfos and globalGameInfos.MaxScore then
		if type(globalGameInfos.MaxScore) == "table" then
			local numberOfPlayer = _EngineFuncs[352](WORLDIA, 51)
			MaxScore = globalGameInfos.MaxScore[numberOfPlayer] or globalGameInfos.MaxScore.default
		else
			MaxScore = globalGameInfos.MaxScore
		end
	end

	if MaxScore then
		_EngineFuncs[353](-1, 5, MaxScore)
	end

	_EngineFuncs[387](194, GameTimerStart)

	local gameParams = GetGameParams()

	if gameParams.IsKingMode then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mus_EndOfMatch_TensionKingMode")
	end
end

function GameUpdate()
	local mayStop = false
	local gameParams = GetGameParams()

	if gameParams.UpdateGunOnKill then
		UpdateGunmodeDisplay()
	end

	if IsHost() then
		local isTimeFinished = HasATimer and GetTimer() <= 0

		if isTimeFinished then
			PauseTimer("MAN_GAME")

			local teamStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")
			local numberOfFirst = 0
			local isDraw = false

			for teamID, teamStat in pairs(teamStats) do
				if teamStat.Rank == 1 then
					numberOfFirst = numberOfFirst + 1

					if numberOfFirst > 1 then
						isDraw = true

						break
					end
				end
			end

			if not gameParams.SuddenDeathOnDraw or not isDraw then
				GameEndInfos.TimeFinished = true
				mayStop = true
			elseif not IsInSuddenDeath then
				DisplaySuddenDeath()
				_EngineFuncs[156](-1, this.NetID, "DisplaySuddenDeath")
			end
		end

		local isLobby = GameMode == "LOBBY"
		local isInAMapAcceptingLastTeamWin = gameParams.IsMultiMatch == true

		if isInAMapAcceptingLastTeamWin and not _CScript.S0012161490807920329185850234985703984251463("noLastTeamWin") and not _CScript.S06701413753424859944311602349857039() then
			if GamestatesDatas.LastTeamWinImunityTimer >= 20000 or ChangedGamemodeFrom == "LOBBY" then
				local numberOfTeamsOnline = 0
				local lastTeam = nil
				local hasBlankTeam = false

				for teamID, teamInfos in pairs(_EngineFuncs[357](PLAYER_MANAGER, "GetOnlineTeams")) do
					if teamID == 6 then
						hasBlankTeam = true
					end

					numberOfTeamsOnline = numberOfTeamsOnline + 1
					lastTeam = teamID
				end

				if numberOfTeamsOnline == 1 and not hasBlankTeam then
					if _CScript.S06921823574492405250691202349857039842514632() then
						GamestatesDatas.LastTeamWinTimer = GamestatesDatas.LastTeamWinTimer + _CScript.S0920048163272665575829650234985703984()
					end

					if mayStop or GamestatesDatas.LastTeamWinTimer >= 6000 then
						if _EngineFuncs[357](PLAYER_MANAGER, "GetNumberOfTeam") == numberOfTeamsOnline then
							GameEndInfos.OnNoMatch = true
						else
							GameEndInfos.OnGiveUp = true
						end

						_EngineFuncs[347]("[LastTeamWin]GameEndInfos: ", GameEndInfos)

						mayStop = true
					end
				else
					GamestatesDatas.LastTeamWinTimer = 0
				end
			else
				GamestatesDatas.LastTeamWinImunityTimer = GamestatesDatas.LastTeamWinImunityTimer + _CScript.S0920048163272665575829650234985703984()
			end
		end

		if mayStop then
			StopGame()
		end
	end
end

function DisplaySuddenDeath()
	if IsInStates("Game", "Game") then
		GamestatesDatas.SuddenDeathPromptID = CreatePromptMessage("GAMEMESSAGE_SuddenDeath", 11, 1500, nil, false, true)

		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_Match_SuddenDeath")

		GamestatesDatas.HasDisplayedSuddenDeath = true
		IsInSuddenDeath = true

		GAME_LogOut("IsInSuddenDeath")
	else
		_EngineFuncs[351]("[GPP]Sudden death display has been asked while not in a game")
	end
end

function GameExit()
	GAME_LogOut_Mandatory("Game Stop ")

	local gameParams = GetGameParams()

	if gameParams.UpdateLeaderBoard and not SpectatorMode then
		local teamStat = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")
		MatchIDTag = MatchIDTag or {}
		MatchIDTag.matchId = MatchIDTag.matchId or tostring(_EngineFuncs[357](WORLDIA, "WORLD_AI_GetMapSessionID"))
		MatchIDTag.playerTeam = GetPlayerTeam(PID_GetRealLocalPlayerID())
		local playersStat = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayersStats")

		for player, stat in pairs(playersStat) do
			MatchIDTag["nbKillsPlayer" .. player] = stat.Kill
			MatchIDTag["nbDeathPlayer" .. player] = stat.Death
		end

		for team, stat in pairs(teamStat) do
			MatchIDTag["scoreTeam" .. team] = stat.Score
		end

		if not GameEndInfos.OnNoMatch then
			MatchIDTag.endMatchReason = GameEndInfos.OnGiveUp and "Forfeit" or HasLeftSession and "Disconnected" or "Normal"
		else
			MatchIDTag.endMatchReason = "Aborted"
		end

		TRACK_ContextStop("matchId", MatchIDTag.matchId, MatchIDTag, true)
	end

	if GamestatesDatas.SuddenDeathPromptID then
		DestroyPromptMessage(GamestatesDatas.SuddenDeathPromptID)
	end

	SetGameAreaActive(false)
	_EngineFuncs[387](195)

	if gameParams.IsKingMode then
		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Mus_EndOfMatch_TensionKingMode")
	end

	if GunModeDialogBoxID then
		RemoveHUDDialogBox(GunModeDialogBoxID)
	end

	if GunModeDialogBoxID2 then
		RemoveHUDDialogBox(GunModeDialogBoxID2)
	end
end

function GameEndEnter(gameEndInfos)
	gameEndInfos = gameEndInfos or {}
	local isFakeGameEnd = gameEndInfos.isFakeGameEnd
	local timestamp = gameEndInfos.TimeStamp or _CScript.S06610442268839753174928102349857039842()

	_EngineFuncs[349]("[LastFrag] Game ended ", gameEndInfos, timestamp)
	LockPlayers(true, GetGameParams().KeepHandOnMatchEnd)
	DropLocalPlayerObjects()
	_EngineFuncs[356](ManDialogBoxes, "MDB_LockMenuOff", "GameEnd", true)

	if not isFakeGameEnd then
		local isBootCamp = GameMode == "BOOT_CAMP" or GameMode == "BOOT_CAMP_TUTORIAL"

		if GetGameParams().IsMultiMatch == true or isBootCamp then
			SetStateWrapper("Display", "MatchFinishedDisplay")
		else
			SetStateWrapper("Display", "PostGameDisplay")
		end

		if isBootCamp then
			local teamStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")
			local playerID = PID_GetRealLocalPlayerID()
			local masterTeamID = GetPlayerTeam(playerID)
			CurrentTutoScore = teamStats[masterTeamID].Score
			PreviousBestScore = CurrentBestScore

			if CurrentBestScore < CurrentTutoScore then
				_EngineFuncs[114](CurrentTutoScore, OnSetBootcampScore)

				CurrentBestScore = CurrentTutoScore
			end

			if CurrentTutoScore >= 100000 then
				TRP_ValidTrophy(1)
			end

			if CurrentTutoScore >= 300000 then
				TRP_ValidTrophy(2)
			end
		end
	end

	RewardInfos = nil

	if not isFakeGameEnd and GetGameParams().IsMultiMatch == true then
		LastMatchID = tostring(_EngineFuncs[357](WORLDIA, "WORLD_AI_GetMapSessionID"))

		_EngineFuncs[117](_CScript.S065802449859014768061418023498570398(), LastMatchID, 2, GetGamemode(), SessionStateCallback)
	end

	local peerReadyForEnd = {}

	for peerID, _ in pairs(_EngineFuncs[172]()) do
		peerReadyForEnd[peerID] = false
	end

	peerReadyForEnd[_CScript.S06470345929670131697729902349857039842()] = true
	NetProxy.PeerReadyForEnd = peerReadyForEnd
	GamestatesDatas = {
		GameEndTimer = 0,
		ClientHasSentDatas = false,
		EndTimeStamp = timestamp
	}

	_EngineFuncs[349]("[LastFrag] INIT LastFrag ", NetProxy.PeerReadyForEnd, GamestatesDatas)
end

function AcknowledgeFinishedSendingKills(peerID)
	_EngineFuncs[349]("[LastFrag] Peer Acknowledged ", peerID)

	NetProxy.PeerReadyForEnd[peerID] = true

	_EngineFuncs[349]("[LastFrag] PeerReadyForEnd =  ", NetProxy.PeerReadyForEnd)
end

function HasEveryPeerAcnkoledged()
	local result = false

	for _, ack in pairs(NetProxy.PeerReadyForEnd) do
		if not ack then
			return false
		end
	end

	return true
end

function GameEndUpdate()
	if IsHost() then
		if not GameEndInfos.UpdatedWithMaster then
			local hasAck = HasEveryPeerAcnkoledged()
			local IsReadyToStop = hasAck or GamestatesDatas.GameEndTimer > 3000

			if IsReadyToStop then
				_EngineFuncs[349]("[LastFrag] End game for real ", GamestatesDatas.GameEndTimer > 3000, IsReadyToStop)

				if not hasAck then
					_EngineFuncs[351]("[LastFrag] passed acknowledge since someone did not acknowledge after 3s(warn Morgan but this is not a strong error)")
				end

				_EngineFuncs[357](PLAYER_MANAGER, "ApplyKillToDoBefore", GamestatesDatas.EndTimeStamp)
				DetermineWinningTeam()
				BroadcastGameEndInfos()
			end
		end
	elseif GamestatesDatas.ReceivedStopByHost and not GamestatesDatas.ClientHasSentDatas and _EngineFuncs[357](PLAYER_MANAGER, "HasAllKillBeenReceived", GamestatesDatas.EndTimeStamp) then
		_EngineFuncs[349]("[LastFrag] Send Acknowledgment ", _CScript.S06470345929670131697729902349857039842())
		_EngineFuncs[155](this.NetID, nil, "AcknowledgeFinishedSendingKills", _CScript.S06470345929670131697729902349857039842())

		GamestatesDatas.ClientHasSentDatas = true
	end

	DisableLocalPlayerGrab()

	GamestatesDatas.GameEndTimer = GamestatesDatas.GameEndTimer + _CScript.S0920048163272665575829650234985703984()

	if not MapLoadingInfos.TimeToRestart and not IsDevMode() and IsHost() then
		local isTutorial = GameMode == "BOOT_CAMP_TUTORIAL"

		if not isTutorial and CanGoBackToLobby and not MapLoadingInfos.ChangingMap and GamestatesDatas.GameEndTimer > 2000 then
			local nextMap = GetGameParams().NextMap
			local time = _CScript.S06610442268839753174928102349857039842() + 4000

			if GameEndInfos.OnNoMatch or _CScript.S06941634690973393223984402349857() then
				nextMap = _EngineFuncs[357](MENUWORLD, "GetLobbyWorld")
			elseif not nextMap or nextMap == "" then
				nextMap = _EngineFuncs[357](MENUWORLD, "GetRewardWorld")
			end

			GAME_LogOut("GameEndUpdate RestartToMap ", nextMap)
			RestartToMap(nextMap)
		end
	end
end

function GameEndExit()
	_EngineFuncs[356](ManDialogBoxes, "MDB_LockMenuOff", "GameEnd", false)
	LockPlayers(false)

	IsInSuddenDeath = false
end

function TryLaunchConfetti()
	if LastGameEndInfos == nil then
		LastGameEndInfos = {}
	end

	local comeBackToLobbyWithWinners = GameMode == "LOBBY" and LastGameEndInfos.WinningPlayers and ChangedGamemodeFrom == "REWARD"

	if comeBackToLobbyWithWinners then
		local c = #LastGameEndInfos.WinningPlayers
		local startConfetti = false

		for i = 1, c do
			local winnerPeerID = LastGameEndInfos.WinningPlayers[i]

			_EngineFuncs[356](MAN_INTEL, "SetSlave3CStatus", winnerPeerID, 2)
		end

		if LastGameEndInfos.TeamMedia then
			_EngineFuncs[356](MAN_FX, "StartConfetti", LastGameEndInfos.TeamMedia)
		end
	end
end

function LockPlayers(isBind, keepHands)
	ArePlayerLocked = isBind
	local players = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayerList")

	for playerID, player in pairs(players) do
		_EngineFuncs[356](player.lua, "SetBind", isBind, "MAN_GAME")
		_EngineFuncs[356](player.lua, "SetPlayerHasHandControl", keepHands or not isBind, "man_game_LockPlayers")

		local spawnParam = GetPlayerSpawnParams(playerID)

		if not spawnParam.GodMode then
			_EngineFuncs[356](player.lua, "SetIsGodMode", isBind)
		end
	end
end

function DropLocalPlayerObjects()
	local localPlayer = _EngineFuncs[352](WORLDIA, 44)

	if localPlayer then
		_EngineFuncs[356](localPlayer, "DropObject", 1)
		_EngineFuncs[356](localPlayer, "DropObject", 2)
	end
end

function DisableLocalPlayerGrab()
	local localPlayer = _EngineFuncs[352](WORLDIA, 44)

	if localPlayer then
		_EngineFuncs[356](localPlayer, "SetCannotGrab", 1)
		_EngineFuncs[356](localPlayer, "SetCannotGrab", 2)
	end
end

function DetermineGameEndTimeStamp()
	local gameInfos = GetGameParams()
	local paramMaxScore = MaxScore

	if paramMaxScore then
		for teamID, _ in pairs(_EngineFuncs[357](PLAYER_MANAGER, "GetOnlineTeams")) do
			local stats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamStats", teamID)

			if not stats then
				_EngineFuncs[351]("[GPP] trying to acess team score " .. tostring(teamID) .. " but it does not exist")
			end

			if paramMaxScore <= stats.Score and not GameEndInfos.Timestamp then
				GameEndInfos.Timestamp = stats.LastScoringTimestamp

				break
			end
		end
	end

	GameEndInfos.Timestamp = GameEndInfos.Timestamp or _CScript.S06610442268839753174928102349857039842()
end

function DetermineWinningTeam()
	if GameEndInfos.OnGiveUp then
		local connectedTeams = _EngineFuncs[357](PLAYER_MANAGER, "GetOnlineTeams")

		for teamID, _ in pairs(connectedTeams) do
			if not GameEndInfos.WinningteamID then
				GameEndInfos.WinningteamID = teamID
			else
				_EngineFuncs[351]("[WinningteamID] More than one team was connected when giving up!", connectedTeams)
			end
		end
	elseif not GameEndInfos.WinningteamID then
		local gameParams = GetGameParams()
		local paramMaxScore = MaxScore

		if paramMaxScore then
			for teamID, _ in pairs(_EngineFuncs[357](PLAYER_MANAGER, "GetOnlineTeams")) do
				local stats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamStats", teamID)

				if not stats then
					_EngineFuncs[351]("[GPP] trying to acess team score " .. tostring(teamID) .. " but it does not exist")
				end

				if paramMaxScore <= stats.Score then
					if not GameEndInfos.WinningteamID then
						GameEndInfos.WinningteamID = teamID
					else
						GameEndInfos.WinningteamID = nil

						break
					end
				end
			end
		end

		if gameParams.UpdateGunOnKill then
			local teamStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")
			local bestLevel = 0
			local bestTeam, bestTimeStamp = nil
			local isDraw = false

			for teamID, teamstat in pairs(teamStats) do
				teamstat.IsOnline = _EngineFuncs[357](PLAYER_MANAGER, "IsTeamOnline", teamID)

				if teamstat.IsOnline then
					local gunModeLevel = teamstat.GunModeLevel
					local timestamp = teamstat.GunModeTimeStamp

					if bestLevel < gunModeLevel then
						bestLevel = gunModeLevel
						bestTeam = teamID
						bestTimeStamp = timestamp
						isDraw = false
					elseif gunModeLevel == bestLevel then
						if not bestTimeStamp or not timestamp then
							isDraw = true
						elseif timestamp < bestTimeStamp then
							bestLevel = gunModeLevel
							bestTeam = teamID
							bestTimeStamp = timestamp
							isDraw = false
						end
					end
				end
			end

			if not isDraw then
				GameEndInfos.WinningteamID = bestTeam
			else
				GameEndInfos.DrawTeamIDs = {}

				for teamID, teamstat in pairs(teamStats) do
					if teamstat.IsOnline then
						local gunModeLevel = teamstat.GunModeLevel

						if bestLevel == gunModeLevel then
							GameEndInfos.DrawTeamIDs[teamID] = true
						end
					end
				end
			end
		elseif not GameEndInfos.WinningteamID then
			local teamStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")

			_EngineFuncs[349]("[LastFrag]temp ", teamStats)
			_EngineFuncs[349]("[DrawTeamIDs]", GameEndInfos.DrawTeamIDs)

			for teamID, teamStat in pairs(teamStats) do
				if teamStat.Rank == 1 then
					if not GameEndInfos.WinningteamID and not GameEndInfos.DrawTeamIDs then
						GameEndInfos.WinningteamID = teamID

						_EngineFuncs[349]("[DrawTeamIDs]", teamID, " seems to be the winner")
					else
						_EngineFuncs[349]("[DrawTeamIDs]", teamID, " is also ranked as first, so it's a draw")

						GameEndInfos.DrawTeamIDs = GameEndInfos.DrawTeamIDs or {}
						GameEndInfos.DrawTeamIDs[teamID] = true

						if GameEndInfos.WinningteamID then
							GameEndInfos.DrawTeamIDs[GameEndInfos.WinningteamID] = true
							GameEndInfos.WinningteamID = nil
						end
					end
				end
			end
		end
	end

	GameEndInfos.TeamRanks = _EngineFuncs[357](PLAYER_MANAGER, "GetGameplayTeamRanks")
	GameEndInfos.IsInSuddenDeath = IsInSuddenDeath

	if GameEndInfos.WinningteamID and _EngineFuncs[357](PLAYER_MANAGER, "GetTeam", GameEndInfos.WinningteamID) then
		GameEndInfos.WinningPlayers = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayersInTeam", GameEndInfos.WinningteamID)
	end
end

function BroadcastGameEndInfos()
	if IsHost() then
		GameEndInfos.UpdatedWithMaster = true

		if GetGameParams().IsMultiMatch then
			GAME_LogOut("Broadcast gameEndInfos ", GameEndInfos)
			_EngineFuncs[156](-1, this.NetID, "ReceivedGameEndInfos", GameEndInfos, PlayersStats, TeamsStats)

			if GameEndInfos.WinningteamID then
				GameEndInfos.TeamMedia = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", GameEndInfos.WinningteamID)
			end

			_EngineFuncs[387](196, GameEndInfos, GameMode, IsInSuddenDeath)
		end
	end
end

function ReceivedGameEndInfos(gameEndInfos, playersStats, teamsStats)
	GAME_LogOut("recieved gameEndInfos ", gameEndInfos)

	GameEndInfos = gameEndInfos
	PlayersStats = playersStats
	TeamsStats = teamsStats

	if not IsInStates("Game", "GameEnd") then
		SetStateWrapper("Game", "GameEnd", {
			TimeStamp = GameEndInfos.Timestamp
		})
	end

	if GameEndInfos.WinningteamID then
		GameEndInfos.TeamMedia = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", GameEndInfos.WinningteamID)
	end

	_EngineFuncs[387](196, GameEndInfos, GameMode)
end

function NilToZero(value)
	return value ~= nil and value or 0
end

function ZeroToNil(value)
	return value ~= 0 and value or nil
end

function StartGame()
	if IsInStates("Game", "WaitStartEvent") then
		SetStateWrapper("Game", "Game")
	end
end

function StopGame()
	if IsInStates("Game", "Game") then
		local timestamp = _CScript.S06610442268839753174928102349857039842()

		if IsHost() then
			DetermineGameEndTimeStamp()
			_EngineFuncs[349]("[LastFrag]broadcast Stop game ", timestamp)
			_EngineFuncs[156](-1, this.NetID, "BroadcastStopGame", timestamp)
		end

		SetStateWrapper("Game", "GameEnd", {
			TimeStamp = timestamp
		})
	end
end

function BroadcastStopGame(timestamp)
	_EngineFuncs[349]("[LastFrag]Received broadcast Stop game ", timestamp, IsInStates("Game", "Game"))

	if IsInStates("Game", "Game") then
		SetStateWrapper("Game", "GameEnd", {
			TimeStamp = timestamp
		})
	end

	GamestatesDatas.ReceivedStopByHost = true
	GamestatesDatas.EndTimeStamp = timestamp
end

function Reload()
	local map = _EngineFuncs[357](MENUWORLD, "GetLastLoaded")

	RestartToMap(map, true)
end

function RestartToMapAfter(map, delay)
	local time = _CScript.S06610442268839753174928102349857039842() + delay

	AskRestartToMapAtTime(map, time)
end

function AskRestartToMapAtTime(map, time, lostHost)
	if not MapLoadingInfos.ChangingMap or lostHost then
		GAME_LogOut("AskRestartToMapAtTime ", map, time, lostHost)

		MapLoadingInfos.TimeToRestart = MapLoadingInfos.TimeToRestart or time
		MapLoadingInfos.RestartMap = map
		MapLoadingInfos.LostHost = MapLoadingInfos.LostHost or lostHost

		PauseTimer("MAN_GAME")
	end
end

function LaunchGameMap(map)
	if IsHost() then
		_EngineFuncs[359](WORLDIA, "WORLD_AI_ChangeWorld", map)
	end
end

function RestartToMap(map, isAReload)
	if not MapLoadingInfos.ChangingMap or MapLoadingInfos.LostHost then
		GAME_LogOut("RestartToMap ", map, MapLoadingInfos)

		local localPlayer = _EngineFuncs[352](WORLDIA, 44)

		if localPlayer then
			_EngineFuncs[356](localPlayer, "SetBind", true, "MAN_GAME")
			_EngineFuncs[356](localPlayer, "SetPlayerHasHandControl", false, "man_game_RestartToMap")
		end

		MapLoadingInfos.IsAReload = isAReload == true
		MapLoadingInfos.ChangingMap = true
		MapLoadingInfos.RestartMap = map

		SetStateWrapper("Game", "GameChangeMap")
		SetStateWrapper("Display", "GameChangeMap")
		_EngineFuncs[356](FADE_MANAGER, "FadeTo", 1, 1250, "MAN_GAME_map_load")

		local params = {
			CallbackFunc = "AskApplyRestartToMap",
			Type = 2,
			DistMax = 50,
			CallbackLUA = _CScript.S03770792633994897650922102349857039842514(),
			CallbackWelcomeArg = MapLoadingInfos,
			Color = _EngineFuncs[352](PLAYER_MANAGER, 1)
		}

		_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_RESET", params)
	end
end

function LaunchLobby()
	local lobbyWorld = _EngineFuncs[357](MENUWORLD, "GetLobbyWorld")

	RestartToMap(lobbyWorld)
end

function LaunchLobbyVersusAI()
	_EngineFuncs[353](WORLDIA, 56, true)

	local lobbyWorld = _EngineFuncs[357](MENUWORLD, "GetLobbyWorld")
	local matchmake = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "Matchmaking")

	_EngineFuncs[356](MANNET, "SetSessionMode", matchmake and "BotPublic" or "BotPrivate")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Versus")
	RestartToMap(lobbyWorld)
end

function AskApplyRestartToMap(mapLoadingInfos)
	GAME_LogOut("AskApplyRestartToMap", MapLoadingInfos, mapLoadingInfos)

	if DeepCompare(MapLoadingInfos, mapLoadingInfos) then
		DoApplyRestartToMap = true
	end
end

function ApplyRestartToMap()
	local menuWorld = _EngineFuncs[357](MENUWORLD, "GetMenuWorld")

	if MapLoadingInfos.LostHost or not MapLoadingInfos.RestartMap then
		_EngineFuncs[359](MANNET, "LeaveSession")

		MapLoadingInfos.RestartMap = menuWorld
	end

	if MapLoadingInfos.RestartMap == menuWorld then
		_EngineFuncs[353](WORLDIA, 56, nil)
	end

	GAME_LogOut("ApplyRestartToMap ", MapLoadingInfos.RestartMap)
	_EngineFuncs[356](WORLDIA, "WORLD_AI_ChangeWorld", MapLoadingInfos.RestartMap)
end

function CaptureModeChanged(modeCapture)
	IsCaptureMode = modeCapture
end

function SetCurrentKing(playerID)
	CurrentKing = playerID

	_EngineFuncs[353](WORLDIA, 49, CurrentKing)
end

function GetCurrentKing()
	return CurrentKing
end

function GetCurrentGuns(playerID)
	local guns = nil
	local teamID = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayerTeam", playerID)

	if teamID then
		local teamsStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamStats", teamID)

		if teamsStats then
			local gameParams = GetGameParams()
			local delta = 0

			while not guns do
				guns = gameParams.GunModeList[teamsStats.GunModeLevel + delta]

				if not guns then
					delta = delta - 1

					if teamsStats.GunModeLevel + delta <= 0 then
						break
					end
				end
			end
		end
	end

	return guns or {}
end

local InfoToDisplay = {}

function OnPlayerGunModeLevelChanged(playerID, stats)
	local gameParams = GetGameParams()
	local numberOfGuns = #gameParams.GunModeList
	local gunLevel = stats.GunModeLevel

	_EngineFuncs[347]("[GUNMODE] OnPlayerGunModeLevelChanged player:", playerID, " level: ", gunLevel)

	if gunLevel == numberOfGuns + 1 then
		GameEndInfos.ReachedFinalGun = true

		StopGame()
	end

	if gunLevel <= numberOfGuns then
		local playerInfos = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayer", playerID)

		if playerInfos then
			if PID_IsMaster(playerID) then
				_EngineFuncs[347]("[GUNMODE] OnLocalPlayerGunModeLevelChanged player:", playerID, " level: ", gunLevel)

				local guns = GetCurrentGuns(playerID)

				_EngineFuncs[356](playerInfos.lua, "SpawnGunModeWeapons", guns)
			end

			table.insert(InfoToDisplay, {
				TimeBeforeDisplay = 300,
				PlayerID = playerID,
				GunLevel = gunLevel,
				NumberOfGuns = numberOfGuns,
				Rank = stats.Rank
			})
		end
	end
end

function UpdateGunmodeDisplay()
	local keyToRemove = {}

	for key, infoToDisplay in pairs(InfoToDisplay) do
		infoToDisplay.TimeBeforeDisplay = infoToDisplay.TimeBeforeDisplay - _CScript.S0920048163272665575829650234985703984()

		if infoToDisplay.TimeBeforeDisplay <= 0 then
			local weapons = GetCurrentGuns(infoToDisplay.PlayerID)
			local weaponName = LOC("WEAPON_NAME_" .. weapons.MainHand)

			if weapons.SecondHand then
				weaponName = weaponName .. "(" .. LOC("GUNMODE_Akimbo") .. ")"
			end

			local weaponInfos = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", weapons.MainHand)
			local fbx, fbx2 = nil

			if weaponInfos.FbxGunModeData then
				local fbxPath = weaponInfos.FbxGunModeData.FbxPath
				fbx = _CScript.S0425050575272361228949370234985703984251463(fbxPath .. "[GUNMODE_FBX]UNIC")
				fbx2 = _CScript.S0425050575272361228949370234985703984251463(fbxPath .. "[GUNMODE_FBX2]UNIC")

				if weaponInfos.FbxGunModeData.DefaultAnim then
					local animIndexByName = {}
					local anim = nil

					for i = 0, _CScript.S080208042062110588248149023498570398425(fbx) - 1 do
						local animName = _FFILocalFuncs[224](fbx, i)
						animIndexByName[animName] = i
					end

					local idOrName = weaponInfos.FbxGunModeData.DefaultAnim.IdOrName

					if type(idOrName) == "string" then
						anim = animIndexByName[idOrName]
					else
						anim = idOrName
					end

					local animLength = _CScript.S08000936179975461799825802349857039842514(fbx, anim)
					local animPos = weaponInfos.FbxGunModeData.DefaultAnim.Cursor * animLength
					local blend = weaponInfos.FbxGunModeData.DefaultAnim.Blend

					_FFILocalFuncs[222](fbx2, anim, 0, animPos, blend)
					_FFILocalFuncs[222](fbx, anim, 0, animPos, blend)
					_EngineFuncs[286](fbx)
					_EngineFuncs[286](fbx2)
				end

				local objectToRemoveList = {}

				if weaponInfos.FbxGunModeData.ObjectToRemove then
					for _, name in pairs(weaponInfos.FbxGunModeData.ObjectToRemove) do
						objectToRemoveList[name] = true
					end
				end

				for objectIndex = 0, _CScript.S08081604352425379654006602349857039842514(fbx) - 1 do
					local objectName = _EngineFuncs[271](fbx, objectIndex)

					if objectName ~= nil and (objectToRemoveList[objectName] or string.match(objectName, "_COL$") ~= nil or string.match(objectName, "_CVX$") ~= nil) then
						_FFILocalFuncs[103](fbx, objectIndex, true, true)
						_FFILocalFuncs[103](fbx2, objectIndex, true, true)
					end
				end

				local weaponMatrix = Matrix()

				_EngineFuncs[303](weaponMatrix, Vector4(-math.pi / 2))
				_EngineFuncs[303](weaponMatrix, Vector4(0, math.pi / 2))

				local secondWeaponMatrix = nil

				if weapons.SecondHand then
					_EngineFuncs[303](weaponMatrix, Vector4(0, 0, -math.pi / 8))

					secondWeaponMatrix = weaponMatrix:Clone()

					_EngineFuncs[303](secondWeaponMatrix, Vector4(0, math.pi))

					secondWeaponMatrix.T = secondWeaponMatrix.T + weaponInfos.FbxGunModeData.Scale * weaponInfos.FbxGunModeData.AnchorOffset
				end

				weaponMatrix.T = weaponMatrix.T + weaponInfos.FbxGunModeData.Scale * weaponInfos.FbxGunModeData.AnchorOffset

				if fbx and _CScript.S0427097092706268675145110234985703984251(fbx) and _CScript.S0427097092706268675145110234985703984251(fbx2) then
					if PID_IsRealLocalPlayer(infoToDisplay.PlayerID) then
						if GunModeDialogBoxID2 then
							RemoveHUDDialogBox(GunModeDialogBoxID2)
						end

						GunModeDialogBoxID2 = CreateNewHUDDialogBox(Vector4(50, 50, -150), 12, nil, true, {
							SilentOpeningAndClosing = true,
							HideWhenNotAtTop = true
						})
						local weaponAreaStruct = {
							Class = "TypeGroup_V",
							Color = Vector4(0, 0, 0, 0)
						}
						local globalElement = AddHUDDialogBoxElement(weaponAreaStruct, GunModeDialogBoxID2)
						local color = Vector4(1, 1, 1, 1)
						local staticTextStruct = {
							Scale = 1.5,
							Id = "TextPromptFX",
							Class = "TypeTextLaser",
							Text = weaponName,
							Color = color,
							ExtendBorder = Vector4(0, 400),
							Font = GUNMODE_FontNameIndex
						}

						AddHUDDialogBoxElement(staticTextStruct, globalElement)

						local weapon3dAreaStruct = {
							Class = "TypeGroup_H",
							VAlign = "center",
							HAlign = "center",
							Color = Vector4(0, 0, 0, 0)
						}
						local weapon3dAreaElement = AddHUDDialogBoxElement(weapon3dAreaStruct, globalElement)
						local scale = 3
						local weaponImageStruct = {
							Class = "TypeMesh3D",
							Brightness = 0.25,
							FBX = fbx,
							EffectMatrix = weaponMatrix,
							ExtendBorder = weaponInfos.FbxGunModeData.ExtendBorder * scale * 0.75,
							Scale = weaponInfos.FbxGunModeData.Scale * scale,
							LightDir = Vector4(0, -1, -1),
							Color = Vector4(1, 1, 1, 1)
						}
						local new3DElement = AddHUDDialogBoxElement(weaponImageStruct, weapon3dAreaElement)

						if weapons.SecondHand then
							local weaponImageStruct = {
								Class = "TypeMesh3D",
								Brightness = 0.25,
								FBX = fbx2,
								EffectMatrix = secondWeaponMatrix,
								ExtendBorder = weaponInfos.FbxGunModeData.ExtendBorder * scale * 0.75,
								Scale = weaponInfos.FbxGunModeData.Scale * scale,
								LightDir = Vector4(0, -1, -1),
								Color = Vector4(1, 1, 1, 1)
							}
							local new3DElement = AddHUDDialogBoxElement(weaponImageStruct, weapon3dAreaElement)
						end

						if infoToDisplay.GunLevel == infoToDisplay.NumberOfGuns then
							local teamMedia = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByPlayerID", infoToDisplay.PlayerID)

							if teamMedia then
								_CScript.S089911207579056319704596023498570(this.SndID, teamMedia.GunModeTimeToSliceSound)
							end
						else
							local sndName = "Play_VO_Weapon_" .. tostring(weapons.MainHand)

							if weapons.SecondHand then
								sndName = sndName .. "_Dual"
							end

							_CScript.S089911207579056319704596023498570(this.SndID, sndName)
						end

						PlayAppearHUDDialogBoxElement(globalElement, "")
						RemoveHUDDialogBoxAfter(GunModeDialogBoxID2, 2500)
					elseif infoToDisplay.Rank == 1 and infoToDisplay.GunLevel == infoToDisplay.NumberOfGuns then
						local playerInfos = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayer", infoToDisplay.PlayerID)

						if playerInfos then
							local teamMedia = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByPlayerID", infoToDisplay.PlayerID)
							local color = teamMedia.HUDColor
							local textColor = GetTextColorCode(color)
							local playerName = textColor .. playerInfos.Name .. "##CC"

							if GunModeDialogBoxID then
								RemoveHUDDialogBox(GunModeDialogBoxID)
							end

							GunModeDialogBoxID = CreateNewHUDDialogBox(Vector4(50, 50, -150), 11, nil, true, {
								SilentOpeningAndClosing = true,
								HideWhenNotAtTop = true
							})
							local textTextStruct = {
								Class = "TypeText",
								Scale = 1,
								Text = LOC("GUNMODE_IS_FINAL_CUT", playerName),
								Color = Vector4(1, 1, 1, 1)
							}
							local textID = AddHUDDialogBoxElement(textTextStruct, GunModeDialogBoxID)

							PlayAppearHUDDialogBoxElement(textID, "")
							RemoveHUDDialogBoxAfter(GunModeDialogBoxID, 4000)
						end

						_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_GunMode_LastKillVictory")
					end
				end
			end

			table.insert(keyToRemove, key)
		end
	end

	for _, key in pairs(keyToRemove) do
		InfoToDisplay[key] = nil
	end
end

function OnGunModePlayerDied(playerID, deadEnterInfos)
	if IsHost() then
		local killerID = deadEnterInfos.Shooter
		local weaponID = deadEnterInfos.WeaponID
		local timeStamp = deadEnterInfos.TimeStamp
		local areOnSameTeam = killerID and (killerID == playerID or _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", killerID, playerID))

		_EngineFuncs[347]("[GUNMODE]test OnGunModePlayerKilledPlayer ", killerID)

		if not killerID or killerID == playerID or areOnSameTeam then
			local bestTimeStamp, bestPlayer, bestWeapon, bestIsOnSameTeam = nil
			local playersGivingDamagesForAssist = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayerGivingDamageSince", playerID, 6000, timeStamp)

			_EngineFuncs[347]("[GUNMODE]playersGivingDamagesForAssist ", playersGivingDamagesForAssist)

			for _, playerGivingDamages in pairs(playersGivingDamagesForAssist) do
				local watchedPlayerID = playerGivingDamages.playerID
				local memIsOnSameTeam = watchedPlayerID == playerID or _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", watchedPlayerID, playerID)

				if not memIsOnSameTeam and (not bestTimeStamp or bestTimeStamp < playerGivingDamages.HitTime) then
					bestTimeStamp = playerGivingDamages.HitTime
					bestPlayer = watchedPlayerID
					bestWeapon = playerGivingDamages.WeaponID
					bestIsOnSameTeam = memIsOnSameTeam
				end
			end

			if bestTimeStamp then
				killerID = bestPlayer
				weaponID = bestWeapon
				areOnSameTeam = bestIsOnSameTeam
			end
		end

		_EngineFuncs[347]("[GUNMODE] OnGunModePlayerKilledPlayer ", killerID, playerID, weaponID)

		if not killerID or areOnSameTeam then
			local numberOfPlayer = _EngineFuncs[357](PLAYER_MANAGER, "GetConnectedPlayerCount")
			local killedTeamID = GetPlayerTeam(playerID)

			_EngineFuncs[356](PLAYER_MANAGER, "RemoveGunmodeLevel", killedTeamID)
		else
			local currentGuns = GetCurrentGuns(killerID)

			if weaponID == currentGuns.MainHand or weaponID == currentGuns.SecondHand then
				local killerTeamID = GetPlayerTeam(killerID)

				_EngineFuncs[356](PLAYER_MANAGER, "AddGunmodeLevel", killerTeamID)
			end
		end
	end
end

function OnPayloadReachedGoal(teamID)
	_EngineFuncs[349]("[PAYLOAD] reached goal for team ", teamID)

	if IsHost() then
		GameEndInfos.WinningteamID = teamID
		GameEndInfos.ReachedGoal = true

		StopGame()
	end
end

local NextScoreTimestamp, CurrentFlag = nil

function OnDominationModeIsLoaded()
	SpawnNewRandomFlag()
end

function RegisterFlag(netID, flagLUA)
	if not RegisteredFlags[netID] then
		RegisteredFlags[netID] = {
			IsAttacked = false,
			SpawnNumber = 0,
			LUA = flagLUA
		}
		FlagCount = FlagCount + 1

		_EngineFuncs[356](HUD_MANAGER, "SetDominationPointCount", FlagCount)
	end
end

function OnFlagIsAttacked(netID)
	_EngineFuncs[349]("OnFlagIsAttacked ", netID)

	RegisteredFlags[netID].IsAttacked = true
end

function OnFlagStopBeingAttacked(netID)
	_EngineFuncs[349]("OnFlagStopBeingAttacked ", netID)

	RegisteredFlags[netID].IsAttacked = false
end

function OnFlagChangeOwner(netID, newOwner)
	if false then
		RegisteredFlags[netID].Owner = newOwner

		if newOwner then
			local teamFlags = {}

			for _, infos in pairs(RegisteredFlags) do
				if infos.Owner then
					teamFlags[infos.Owner] = (teamFlags[infos.Owner] or 0) + 1
				end
			end

			local localTeam = GetPlayerTeam(PID_GetRealLocalPlayerID())
			local otherTeam = 1 - localTeam

			if not NextScoreTimestamp then
				NextScoreTimestamp = _CScript.S06610442268839753174928102349857039842() + 1000
			end

			_EngineFuncs[356](HUD_MANAGER, "SetDominationRepartition", teamFlags[localTeam] or 0, teamFlags[otherTeam] or 0)
		end
	end

	if IsHost() and newOwner then
		_EngineFuncs[349]("------------add score to ", newOwner)

		local teamID = GetPlayerTeam(newOwner)

		_EngineFuncs[356](PLAYER_MANAGER, "AddScore", nil, 25, teamID)

		if RegisteredFlags[CurrentFlag] then
			_EngineFuncs[356](RegisteredFlags[CurrentFlag].LUA, "Reset")
		end

		SpawnNewRandomFlag()
	end
end

function SpawnNewRandomFlag()
	if IsHost() then
		local otherFlagList = {}

		for key, infos in pairs(RegisteredFlags) do
			local isUsable = true

			if true or infos.SpawnNumber > 0 then
				isUsable = false
			end

			if CurrentFlag == key then
				isUsable = false
			end

			if isUsable then
				table.insert(otherFlagList, key)
			end
		end

		if #otherFlagList == 0 then
			_EngineFuncs[351]("[LD]No more usable flagin this map")
		else
			local selectedFlag = math.random(#otherFlagList)
			CurrentFlag = otherFlagList[selectedFlag]
			RegisteredFlags[CurrentFlag].SpawnNumber = RegisteredFlags[CurrentFlag].SpawnNumber + 1

			_EngineFuncs[356](RegisteredFlags[CurrentFlag].LUA, "Spawn")
		end
	end
end

local ScoreByFlagNumber = {
	1,
	2,
	3,
	4,
	5
}

function UpdateDominationMode()
	if NextScoreTimestamp and NextScoreTimestamp <= _CScript.S06610442268839753174928102349857039842() then
		if IsHost() then
			local scoreToAdd = {}

			for _, infos in pairs(RegisteredFlags) do
				if infos.Owner and not infos.IsAttacked then
					scoreToAdd[infos.Owner] = (scoreToAdd[infos.Owner] or 0) + 1
				end
			end

			for teamID, score in pairs(scoreToAdd) do
				local finalScore = ScoreByFlagNumber[score]

				_EngineFuncs[356](PLAYER_MANAGER, "AddScore", nil, finalScore, teamID)
			end
		end

		NextScoreTimestamp = NextScoreTimestamp + 1000
	end
end
