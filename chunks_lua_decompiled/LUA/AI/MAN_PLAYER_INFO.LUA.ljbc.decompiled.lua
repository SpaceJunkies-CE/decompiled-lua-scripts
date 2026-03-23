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
dofile(".\\LUA\\AI\\LIB_TEAMMEDIA.LUA")
dofile(".\\LUA\\AI\\LIB_KILL_LOGS.LUA")
dofile(".\\LUA\\AI\\LIB_GAMESTATS.LUA")
dofile(".\\LUA\\AI\\LIB_PROMPT_MESSAGE.LUA")
dofile(".\\LUA\\AI\\LIB_GAMEMODE_INFO.LUA")

MAN_RANK = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_RANK.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")

function PLAYERINFO_LogOut_Mandatory(...)
	local isMasterText = IsHost() and "*" or ""

	_EngineFuncs[345](1, "##C372[MAN_PLAYER_INFO]##C999", tostring(isMasterText) .. " ", ...)
end

function PLAYERINFO_LogOut(...)
	local isMasterText = IsHost() and "*" or ""

	_EngineFuncs[345](1, "##C372[MAN_PLAYER_INFO]##C999", tostring(isMasterText) .. " ", ...)
end

local PlayerLuaToPeer = {}
local Players = {}
local PlayersSlots = {}
local NumberOfPlayer = 0
local Teams = {}
local OnePlayerTeamAssignement = {}
local TeamByRank = {
	0,
	1,
	1,
	0,
	1,
	0,
	1,
	0
}
local ReloadTeamCounter = 0
local LastGameInfos, CurrentGameInfos = nil
local IsGamemodeValid = false
local PlayerToRegisterInTeam = {}
local NeedToRegisterNewSessionPeer = false
local PlayerLeftMessage, PlayerOfTheMatch = nil

function GetPlayerOfTheMatch()
	return PlayerOfTheMatch
end

function SlotsToNet(slots)
	local netSlots = {}

	for slotID, playerID in pairs(slots) do
		table.insert(netSlots, {
			PlayerID = playerID,
			SlotID = slotID
		})
	end

	return netSlots
end

function NetToSlots(netSlots)
	local slots = {}

	for _, infos in pairs(netSlots) do
		slots[infos.SlotID] = infos.PlayerID
	end

	return slots
end

function TeamsToNet(teams)
	local netTeams = {}

	for teamID, value in pairs(teams) do
		netTeams[teamID] = {}

		for playerID, isConnected in pairs(value) do
			table.insert(netTeams[teamID], {
				PlayerID = playerID,
				IsConnected = isConnected
			})
		end
	end

	return netTeams
end

function NetToTeams(netTeams)
	local teams = {}

	for teamID, value in pairs(netTeams) do
		teams[teamID] = {}

		for _, infos in pairs(value) do
			teams[teamID][infos.PlayerID] = infos.IsConnected
		end
	end

	return teams
end

local function SetTeamMediaForPlayer(playerID, teamID)
	PLAYERINFO_LogOut("SetTeamMediaForPlayer ", playerID, teamID)

	local teamMedia = GetTeamMediaByTeam(teamID)
	local player = GetValidPlayer(playerID)

	if player then
		_EngineFuncs[356](player.lua, "ReloadTeamMedia", teamID, teamMedia)

		local onMyTeam = _CScript.S06701413753424859944311602349857039() or AreOnSameTeam(PID_GetRealLocalPlayerID(), playerID)

		_EngineFuncs[356](MAN_INTEL, "SetSlave3CTeamID", player.lua, teamID, onMyTeam, teamMedia)
	end

	if PID_IsRealLocalPlayer() then
		_EngineFuncs[347]("SetTeamMediaForPlayer PLAYER_INFO_LOCAL_PLAYER_LAST_COLOR ", teamMedia.WelcomeScan)
		_EngineFuncs[353](-1, 1, teamMedia.WelcomeScan)
	end
end

function IsHost()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function GetCurrentGameInfos()
	return CurrentGameInfos
end

function PreloadAI()
	PreloadTeamMedia()
	PreloadGameStats()
	PreloadKillLogs()

	return MediasToPreload
end

function InitAI()
	this = {
		NetName = "MAN_PLAYER_INFO"
	}

	InitNetworkSimple()
	InitGameStats()
	InitTeamMedia()
	InitKillLogs()
	_EngineFuncs[164](OnCreateSession)
	_EngineFuncs[166](OnJoinSession)
	_EngineFuncs[165](OnLeaveSession)
	_EngineFuncs[170](OnPlayerJoin)
	_EngineFuncs[169](OnPlayerLeave)
	_EngineFuncs[377](266, "OnGamemodeInitialized")
	_EngineFuncs[377](201, "OnMapIsLoaded")
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](7, "Render")
	_EngineFuncs[377](264, "OnLanguageChanged")
	_EngineFuncs[377](300, "OnGunModeLevelChanged")
end

function OnGunModeLevelChanged(PID, MainHandWeaponID, SecondaryHandWeaponID)
	OnGunModeLevelChanged_Scoreboard(PID, MainHandWeaponID, SecondaryHandWeaponID)
end

function OnLanguageChanged()
	LOC_CleanCache()
	UpdateScoreboardHeader()
end

function OnCreateSession(peerID, ...)
	return
end

function OnJoinSession()
	PLAYERINFO_LogOut("OnJoinSession")

	ReloadTeamCounter = 0
end

function OnLeaveSession(peerID, ...)
	PLAYERINFO_LogOut("OnLeaveSession ", peerID)
	FlushStats()

	Teams = {}
	OnePlayerTeamAssignement = {}
	Players = {}
	NumberOfPlayer = 0
	PlayersSlots = {}
	PlayerToRegisterInTeam = {}

	PLAYERINFO_LogOut("FLUSHED ALL")

	if PlayerLeftMessage then
		DestroyPromptMessage(PlayerLeftMessage)

		PlayerLeftMessage = nil
	end

	LastGameInfos = CurrentGameInfos
	CurrentGameInfos = nil
	ReloadTeamCounter = 0

	UpdateCache()
end

function OnPlayerJoin(peerID)
	return
end

function OnPlayerLeave(peerID)
	return
end

function OnGamemodeInitialized(gameMode, currentGameInfos)
	PLAYERINFO_LogOut("OnGamemodeInitialized ", gameMode, currentGameInfos)

	LastGameInfos = CurrentGameInfos or LastGameInfos
	CurrentGameInfos = currentGameInfos
	IsGamemodeValid = true

	if IsHost() then
		for player, _ in pairs(PlayerToRegisterInTeam) do
			AutoRegisterPlayerInTeam(player)
		end
	end

	if CurrentGameInfos.FlushPlayerInfosOnLeave then
		for teamID, team in pairs(Teams) do
			for playerID, isConnected in pairs(team) do
				if not isConnected then
					UnregisterPlayerInTeam(playerID)
				end
			end
		end
	end

	ResetScoreboardLayout(CurrentGameInfos, gameMode)
end

function OnDeleteWorld()
	IsGamemodeValid = false
end

function OnMapIsLoaded()
	if NeedToRegisterNewSessionPeer then
		for peerID, ip in pairs(_EngineFuncs[172]()) do
			local playerID = PID_GetRealPlayerIDFromPeer(peerID)

			RegisterPlayer(playerID)
		end

		NeedToRegisterNewSessionPeer = false
	end

	local isMainMenu = _EngineFuncs[359](MENUWORLD, "IsCurrentWorldMenu")

	SetEnableScoreboard(not isMainMenu)
	ResetStats()
end

function OnReceiveData()
	if NetProxy.Teams and CurrentGameInfos then
		local hasUpdatedTeams = false
		local netTeams = NetToTeams(NetProxy.Teams)

		for teamID, value in pairs(Teams) do
			if not netTeams[teamID] then
				UnregisterTeam(teamID)

				hasUpdatedTeams = true
			else
				for playerID, isConnected in pairs(value) do
					if isConnected and not netTeams[teamID][playerID] then
						UnregisterPlayerInTeam(playerID)

						hasUpdatedTeams = true
					end
				end
			end
		end

		for teamID, value in pairs(netTeams) do
			for playerID, isConnected in pairs(value) do
				if not Teams[teamID] or Teams[teamID][playerID] == nil then
					SetPlayerTeam(playerID, teamID, not isConnected)

					hasUpdatedTeams = true
				end
			end
		end

		if hasUpdatedTeams then
			UpdateLeaderBoard()
			PLAYERINFO_LogOut("[Sorting Hat]new team by net: ", Teams)
		end

		if ReloadTeamCounter ~= NetProxy.ReloadTeamCounter then
			SetPlayerOfTheMatch()
			_EngineFuncs[384](MAN_RANK, "OnTeamsCreated", not _CScript.S06701413753424859944311602349857039() and GetPlayerTeam(PID_GetRealLocalPlayerID()) or nil, Teams)
			_EngineFuncs[387](277)

			ReloadTeamCounter = NetProxy.ReloadTeamCounter
		end
	end

	if NetProxy.Slots then
		PlayersSlots = NetToSlots(NetProxy.Slots)
	end
end

function Render()
	RenderScoreboard()
	RenderKillLogs()
end

function UpdateAI()
	UpdateKillToDo()
	UpdateGameStats()
	UpdateKillLogs()
	UpdateNetProxy()
	DisplayPromptMessages()
end

function UpdateNetProxy()
	if IsHost() then
		NetProxy.Teams = TeamsToNet(Teams)
		NetProxy.ReloadTeamCounter = ReloadTeamCounter
		NetProxy.Slots = SlotsToNet(PlayersSlots)
	end
end

function UpdateCache()
	local cache = {
		Teams = Teams
	}

	_EngineFuncs[353](-1, 0, cache)
end

function RegisterPlayer(newPlayerID)
	PLAYERINFO_LogOut("Register player ", newPlayerID)

	if not Players[newPlayerID] or not Players[newPlayerID].IsConnected then
		Players[newPlayerID] = {}
	end

	Players[newPlayerID].IsConnected = true
	NumberOfPlayer = NumberOfPlayer + 1

	_EngineFuncs[353](WORLDIA, 51, NumberOfPlayer)

	if IsHost() then
		RegisterPlayerInSlots(newPlayerID)
		AutoRegisterPlayerInTeam(newPlayerID)
	else
		SetPlayerTeam(newPlayerID, 6)
	end

	UpdateLeaderBoard()
	_EngineFuncs[387](267, newPlayerID)
end

function SetPlayerInfos(playerID, lua, name)
	PLAYERINFO_LogOut_Mandatory("Player ", playerID, " LUA: ", lua, " name: ", name)

	if Players[playerID] ~= nil then
		if not lua and Players[playerID].lua then
			PlayerLuaToPeer[Players[playerID].lua] = nil
		end

		if lua then
			PlayerLuaToPeer[lua] = playerID
		end

		Players[playerID].Name = name or Players[playerID].Name
		Players[playerID].lua = lua

		if lua then
			UpdateLeaderBoard()

			local teamID = GetPlayerTeam(playerID)

			if teamID then
				SetTeamMediaForPlayer(playerID, teamID)
			end
		end
	elseif lua ~= nil then
		_EngineFuncs[350](1, "[GPP]Can't set the player lua for an unregister player")
	end

	if lua then
		_EngineFuncs[387](245, playerID, lua)
	end
end

function UnregisterPlayer(playerID, wasRealPlayer, wasMaster)
	local slotID = PID_GetPlayerSlot(playerID)
	local playerTeam = GetPlayerTeam(playerID)

	PLAYERINFO_LogOut_Mandatory("Unregister Player ", playerID)

	if PlayerToRegisterInTeam[playerID] then
		PLAYERINFO_LogOut("Remove delay register player " .. playerID .. " in team")

		PlayerToRegisterInTeam[playerID] = nil
	end

	if Players[playerID] and Players[playerID].IsConnected then
		UnregisterPlayerInTeam(playerID)
		UnregisterPlayerFromSlots(playerID)

		if Players[playerID].lua then
			PlayerLuaToPeer[Players[playerID].lua] = nil
		end

		if not CurrentGameInfos or CurrentGameInfos.FlushPlayerInfosOnLeave then
			DeletePlayerScore(playerID)

			Players[playerID] = nil
		else
			Players[playerID].lua = nil
			Players[playerID].IsConnected = false
		end

		NumberOfPlayer = NumberOfPlayer - 1

		_EngineFuncs[353](WORLDIA, 51, NumberOfPlayer)
		FlagPlayerDisconnectionOnScoreboard(playerID)

		if not _CScript.S06701413753424859944311602349857039() and CurrentGameInfos and not CurrentGameInfos.HideLeaveMessage then
			local localPlayerTeam = GetPlayerTeam(PID_GetRealLocalPlayerID())

			if localPlayerTeam then
				local message = "GAMEMESSAGE_Enemy_Left"
				local prio = 13

				if localPlayerTeam == playerTeam then
					message = "GAMEMESSAGE_teammate_Left"
					prio = 14
				end

				PlayerLeftMessage = CreatePromptMessage(message, prio, 2000, nil, false, true)
			end
		end

		UpdateLeaderBoard()
		_EngineFuncs[387](268, playerID, slotID, wasRealPlayer, wasMaster)
	end
end

function RegisterPlayerInSlots(playerID)
	local isRegistered = false
	local slotID = 0

	while not isRegistered do
		if not PlayersSlots[slotID] then
			PlayersSlots[slotID] = playerID
			isRegistered = true
		else
			slotID = slotID + 1
		end
	end
end

function UnregisterPlayerFromSlots(playerID)
	for slotID, slotPlayerID in pairs(PlayersSlots) do
		if playerID == slotPlayerID then
			PlayersSlots[slotID] = nil
		end
	end
end

function GetPlayerSlot(playerID)
	local result = nil

	for slotID, slotPlayerID in pairs(PlayersSlots) do
		if playerID == slotPlayerID then
			result = slotID

			break
		end
	end

	return result
end

function GetPlayerIDFromSlot(slotID)
	return PlayersSlots[slotID]
end

function GetPlayerList()
	return Players
end

function GetPlayerCount()
	return NumberOfPlayer
end

function GetConnectedPlayerCount()
	local playerCount = 0

	for peerID, playerInfos in pairs(Players) do
		if playerInfos.IsConnected then
			playerCount = playerCount + 1
		end
	end

	return playerCount
end

function GetConnectedPlayerList()
	local validPlayers = {}

	for peerID, playerInfos in pairs(Players) do
		validPlayers[peerID] = IsPlayerConnected(peerID) and playerInfos or nil
	end

	return validPlayers
end

function GetValidPlayerCount()
	local players = GetValidPlayerList()
	local count = 0

	for _, _ in pairs(players) do
		count = count + 1
	end

	return count
end

function GetValidPlayerList()
	local validPlayers = {}

	for peerID, playerInfos in pairs(Players) do
		validPlayers[peerID] = GetValidPlayer(peerID)
	end

	return validPlayers
end

function IsPlayerRegistered(playerID)
	return playerID and Players[playerID] ~= nil
end

function GetPlayer(playerID)
	return Players[playerID]
end

function IsPlayerConnected(playerID)
	return IsPlayerRegistered(playerID) and Players[playerID].IsConnected
end

function IsPlayerValid(playerID)
	local playerInfos = Players[playerID]

	if playerInfos then
		local isLuaValid = playerInfos.lua and _CScript.S0427097092706268675145110234985703984251(playerInfos.lua)
		local isNameValid = playerInfos.Name ~= nil

		return isLuaValid and isNameValid and playerInfos.IsConnected
	else
		return false
	end
end

function GetValidPlayer(playerID)
	if IsPlayerValid(playerID) then
		return Players[playerID]
	end
end

function GetNumberofOnlineTeam()
	numberOfTeamsOnline = 0

	for teamID, teamInfos in pairs(Teams) do
		if IsTeamOnline(teamID) then
			numberOfTeamsOnline = numberOfTeamsOnline + 1
		end
	end

	return numberOfTeamsOnline
end

function IsTeamOnline(teamID)
	local teamInfos = Teams[teamID]

	if teamInfos then
		local hasPlayerConnected = false

		for playerID, _ in pairs(teamInfos) do
			if IsPlayerConnected(playerID) then
				hasPlayerConnected = true

				break
			end
		end

		return hasPlayerConnected
	else
		return false
	end
end

function GetPlayersInTeam(teamID)
	local players = {}
	local team = Teams[teamID]

	if not team then
		_EngineFuncs[351]("Team ", teamID, " does not exist when asked for players list")
	end

	for peerID, _ in pairs(team) do
		table.insert(players, peerID)
	end

	return players
end

function GetPlayerTeamVariant(playerID)
	local result = 0

	if CurrentGameInfos.TeamRepartition == "Parity" then
		result = math.floor(playerID / 2)
	elseif CurrentGameInfos.TeamRepartition == "AllInOneTeam" then
		result = 0
	elseif CurrentGameInfos.TeamRepartition == "OnePlayerTeam" then
		result = 0
	end

	return result
end

function AreOnSameTeam(player1Peer, player2Peer)
	local team1 = GetPlayerTeam(player1Peer)
	local team2 = GetPlayerTeam(player2Peer)

	if team1 and team2 then
		if team1 == 6 or team2 == 6 then
			return player1Peer == player2Peer
		else
			return team1 == team2
		end
	else
		return false
	end
end

function ArePlayerLuaOnSameTeam(player1Lua, player2Lua)
	if not PlayerLuaToPeer[player1Lua] then
		_EngineFuncs[350](1, "[GPP][MAN_GAME] bad argument#1 " .. tostring(player1Peer) .. ": player is not registered")
	end

	if not PlayerLuaToPeer[player2Lua] then
		_EngineFuncs[350](1, "[GPP][MAN_GAME] bad argument#2 " .. tostring(player2Peer) .. ": player is not registered")
	end

	return AreOnSameTeam(PlayerLuaToPeer[player1Lua], PlayerLuaToPeer[player2Lua])
end

function GetTeam(teamID)
	if not Teams[teamID] then
		_EngineFuncs[350](1, "[GPP][MAN_GAME] team " .. teamID .. " is not defined")
	end

	return Teams[teamID]
end

function GetPlayerTeam(playerID)
	local team = nil

	for teamID, lookedTeam in pairs(Teams) do
		for lookedPlayerID, _ in pairs(lookedTeam) do
			if lookedPlayerID == playerID then
				team = teamID

				break
			end
		end

		if team then
			break
		end
	end

	return team
end

function GetTeams()
	return Teams
end

function GetOnlineTeams()
	local onlineTeams = {}

	for teamID, value in pairs(Teams) do
		if IsTeamOnline(teamID) then
			onlineTeams[teamID] = value
		end
	end

	return onlineTeams
end

function GetNumberOfTeam()
	local count = 0

	for key, _ in pairs(Teams) do
		count = count + 1
	end

	return count
end

function GetTeamName(teamID)
	local teamMedia = GetTeamMediaByTeam(teamID)

	return LOC(teamMedia.TeamName)
end

function SetPlayerTeam(playerID, teamID, isDisconected)
	local previousTeam = GetPlayerTeam(playerID)

	if not Teams[teamID] then
		Teams[teamID] = {}
	end

	if previousTeam and previousTeam ~= teamID then
		Teams[previousTeam][playerID] = nil
		local playerCount = 0

		for watchedPlayerID, _ in pairs(Teams[previousTeam]) do
			if IsPlayerConnected(watchedPlayerID) then
				playerCount = playerCount + 1
			end
		end

		if playerCount <= 0 then
			UnregisterTeam(previousTeam)
		end
	end

	Teams[teamID][playerID] = not isDisconected

	PLAYERINFO_LogOut("register player:" .. playerID .. " in team:" .. GetPlayerTeam(playerID))
	SetTeamMediaForPlayer(playerID, teamID)

	if PlayerToRegisterInTeam[playerID] then
		PLAYERINFO_LogOut("Remove delay register player " .. playerID .. " in team")

		PlayerToRegisterInTeam[playerID] = nil
	end

	UpdateCache()
	RegisterNewStats(playerID, teamID)
	_EngineFuncs[387](280, playerID, previousTeam, teamID)
end

function SetPlayerOfTheMatch()
	PlayerOfTheMatch = DeepCopy(GetConnectedPlayerList())

	for pid, player in pairs(PlayerOfTheMatch) do
		player.Peer = PID_GetPeerMaster(pid)
	end
end

function GetTeamFriendsCallback(err, result)
	_EngineFuncs[349]("GetTeamFriendsCallback (async) ", err, result)
end

function AutoRegisterPlayerInTeam(newPlayerID, repartitionOverride)
	local team = 6
	local repartition = nil

	if IsGamemodeValid and CurrentGameInfos and CurrentGameInfos.TeamRepartition then
		local newPlayerSlot = PID_GetPlayerSlot(newPlayerID)
		local previousTeam = GetPlayerTeam(newPlayerID)
		repartition = repartitionOverride or CurrentGameInfos.TeamRepartition

		if repartition ~= "lobby" and _CScript.S0012161490807920329185850234985703984251463("forceRepartition") then
			repartition = "Parity"
		end

		if repartition == "Parity" then
			team = newPlayerSlot % 2
		elseif repartition == "Elo" then
			TeamByRank = _EngineFuncs[357](MAN_RANK, "GetTeamByRank")
			local rank = _EngineFuncs[357](MAN_RANK, "GetRankFromPlayerID", newPlayerID)
			team = TeamByRank[rank]

			PLAYERINFO_LogOut("TeamRepartition == Elo", newPlayerID, team, rank)
		elseif repartition == "OnePlayerTeam" then
			local newTeam = 0

			while OnePlayerTeamAssignement[newTeam] and OnePlayerTeamAssignement[newTeam] ~= newPlayerID do
				newTeam = newTeam + 1
			end

			team = newTeam

			PLAYERINFO_LogOut("OnePlayerTeam ==  ", team, OnePlayerTeamAssignement)
		elseif repartition == "AllInOneTeam" then
			team = 0
		elseif repartition == "ServerSide" then
			local playerOnlineTeam = _EngineFuncs[112]()
			local profileID = PID_GetProfileID(newPlayerID)

			PLAYERINFO_LogOut("[ONLINE_GetTeamFriendsSync] ", playerOnlineTeam, "\n profileID ", profileID)

			if profileID == 0 then
				error("[Online]PeerProfileId not found for peerID " .. tostring(newPlayerID))
			end

			team = playerOnlineTeam[profileID]

			if not team then
				error("[Online]Serverside team repartition failed for peerID " .. tostring(newPlayerID))
				_EngineFuncs[113](GetTeamFriendsCallback)
			end
		elseif repartition == "lobby" then
			team = LastGameInfos and (LastGameInfos.IsMultiMatch or LastGameInfos.KeepTeamOnNextMap) and previousTeam or 6

			PLAYERINFO_LogOut("[Sorting Hat]" .. tostring(newPlayerID) .. " previous team " .. tostring(previousTeam))
		elseif repartition == "KeepTeam" then
			team = previousTeam or 6

			PLAYERINFO_LogOut("[Sorting Hat]" .. tostring(newPlayerID) .. " previous team " .. tostring(previousTeam))
		else
			_EngineFuncs[351]("[GPP][MAN_GAME][Sorting Hat] Register player did not had info to place player " .. tostring(newPlayerID) .. " in team (default repartition = team " .. 6 .. ")")
		end

		if PlayerToRegisterInTeam[newPlayerID] then
			PLAYERINFO_LogOut("Remove delay register player " .. newPlayerID .. " in team")

			PlayerToRegisterInTeam[newPlayerID] = nil
		end
	else
		PLAYERINFO_LogOut("Delay register player " .. newPlayerID .. " in team")

		PlayerToRegisterInTeam[newPlayerID] = true
	end

	PLAYERINFO_LogOut("[Sorting Hat]" .. tostring(newPlayerID) .. " go to team " .. tostring(team) .. "(repartition: " .. tostring(repartition) .. ")")

	OnePlayerTeamAssignement[team] = newPlayerID

	SetPlayerTeam(newPlayerID, team)
end

function UnregisterTeam(teamID)
	PLAYERINFO_LogOut("UnregisterTeam", teamID)

	Teams[teamID] = nil
	OnePlayerTeamAssignement[teamID] = nil

	DeleteTeamScore(teamID)
	UpdateCache()
end

function CleanOfflineTeams()
	for teamID, _ in pairs(Teams) do
		if not IsTeamOnline(teamID) then
			UnregisterTeam(teamID)
		end
	end
end

function UnregisterPlayerInTeam(playerID)
	local team = GetPlayerTeam(playerID)

	if team ~= nil then
		PLAYERINFO_LogOut("[Sorting Hat]Unregister player(" .. tostring(playerID) .. ") of team(" .. tostring(team) .. ")")

		if not CurrentGameInfos or CurrentGameInfos.FlushPlayerInfosOnLeave then
			if Teams[team] then
				Teams[team][playerID] = nil
				local memberCount = 0

				for _, _ in pairs(Teams[team]) do
					memberCount = memberCount + 1
				end

				if memberCount == 0 then
					DeleteTeamScore(team)

					Teams[team] = nil
				end
			end
		else
			Teams[team][playerID] = false
		end

		UpdateCache()
	end
end

function ReloadTeam(repartitionOverride)
	if IsHost() then
		ResetStats()

		OnePlayerTeamAssignement = {}

		for playersID, player in pairs(GetConnectedPlayerList()) do
			PLAYERINFO_LogOut("reload connected player ", playersID, " : ", player, " \n repartition mode: ", repartitionOverride)
			AutoRegisterPlayerInTeam(playersID, repartitionOverride)
		end

		CleanOfflineTeams()
		SetPlayerOfTheMatch()
		_EngineFuncs[384](MAN_RANK, "OnTeamsCreated", GetPlayerTeam(PID_GetRealLocalPlayerID()), Teams)
		_EngineFuncs[387](277)

		ReloadTeamCounter = ReloadTeamCounter + 1
	end
end
