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

dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
dofile(".\\LUA\\AI\\LIB_GAMEMODE_INFO.LUA")

MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")

function LogOutD(...)
	_EngineFuncs[347]("##C929[MAN_RANK]##C999", ...)
end

function InitAI()
	this = {
		NetName = "MAN_RANK"
	}
	this.NetID = _FFILocalFuncs[32](this.NetName)
	NetProxy = _EngineFuncs[161](this.NetID)
	NetProxy.PlayerIDStat = {}
	ProfileIdByPid = {}
	RankInfo = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "RANK") or {}
	RankInfo.Elo = RankInfo.Elo or 1000
	IsSpectator = _EngineFuncs[357](MAN_NET, "IsSpectator")

	_EngineFuncs[159](this.NetID, OnMasterChanged)
	_EngineFuncs[164](OnJoinSession)
	_EngineFuncs[166](OnJoinSession)
	_EngineFuncs[165](OnLeaveSession)
	_EngineFuncs[377](267, "OnPlayerRegistred")
	_EngineFuncs[377](268, "OnPlayerUnregistred")

	if not IsSpectator then
		_EngineFuncs[138](OnElo)
		_EngineFuncs[377](196, "OnScoreIsSynchronized")
	end
end

function UpdateAI()
	if _CScript.S034708515391092310624239023498570398425146(223) then
		GetTeamByRank()
		LogOutD(NetProxy)
	end
end

function OnElo(hasFailed, result)
	if hasFailed then
		_EngineFuncs[351]("##C929[MAN_RANK]## Elo failed", hasFailed)
	else
		RankInfo.Elo = math.floor(result.elo + 0.5)

		if not IsSpectator and MyPID then
			_EngineFuncs[155](this.NetID, nil, "SetElo", MyPID, RankInfo.Elo)
		end
	end
end

function OnMatchResult(error, result)
	if error then
		_EngineFuncs[351]("[ONLINE] Connexion with score server failed. ", error)
	else
		LogOutD("Match Saved")
	end
end

function OnPlayerRegistred(pid)
	ProfileIdByPid[pid] = PID_GetProfileID(pid)

	if PID_IsMaster(pid) then
		if PID_IsRealLocalPlayer(pid) then
			MyPID = pid

			LogOutD("OnPlayerRegistred", pid, RankInfo.Elo)

			if RankInfo.Elo then
				_EngineFuncs[155](this.NetID, nil, "SetElo", MyPID, RankInfo.Elo)
			end
		else
			_EngineFuncs[155](this.NetID, nil, "SetElo", pid, 1000 + pid)
		end
	end
end

function OnPlayerUnregistred(pid)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		NetProxy.PlayerIDStat[pid] = nil

		SortElo()
	end
end

function OnMasterChanged(netid, oldmaster, newmaster)
	if newmaster == _CScript.S06470345929670131697729902349857039842() then
		local peerlist = _EngineFuncs[172]()

		for pid, _ in pairs(NetProxy.PlayerIDStat) do
			local peer = PID_GetPeerMaster(pid)

			if not peer or not peerlist[peer] then
				NetProxy.PlayerIDStat[pid] = nil
			end
		end

		SortElo()
	end
end

function OnLeaveSession()
	NetProxy.PlayerIDStat = {}
	ProfileIdByPid = {}
end

function OnTeamsCreated(myTeam, teams)
	MyTeam = myTeam
	Teams = teams

	LogOutD("OnTeamsCreated", MyTeam, Teams)
end

function OnScoreIsSynchronized(gameInfos, gamemode)
	TeamsStat = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamsStats")

	if not MyTeam then
		MyTeam = GetPlayerTeam(PID_GetRealLocalPlayerID())
		Teams = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeams")

		LogOutD("OnScoreIsSynchronized, no MyTeam => ", MyTeam, Teams)
	end

	if not MyTeam or not TeamsStat or not TeamsStat[MyTeam] or not TeamsStat[MyTeam].Score then
		if not _CScript.S06701413753424859944311602349857039() then
			_EngineFuncs[351]("##C929[MAN_RANK]##C999 Impossible de creer la requete de score", MyTeam, TeamsStat, TeamsStat[MyTeam], TeamsStat[MyTeam] and TeamsStat[MyTeam].Score)
		end

		return
	end

	MyScore = TeamsStat[MyTeam].Score
	StatForServer = {
		SessionID = _CScript.S065802449859014768061418023498570398(),
		Teams = {},
		PlayersRank = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPerformancePlayerRanks")
	}

	for team, teamStat in pairs(TeamsStat) do
		StatForServer.Teams[team] = {
			Players = {},
			Score = teamStat.Score
		}
		local nb = 0

		for player, _ in pairs(Teams[team]) do
			StatForServer.Teams[team].Players[player] = ProfileIdByPid[player]
			nb = nb + 1
		end

		if nb == 0 then
			_EngineFuncs[351]("Give this log (and other players) to JOEL plz", team, Teams, ProfileIdByPid)
		end
	end

	StatForServer.MatchID = tostring(_EngineFuncs[357](WORLDIA, "WORLD_AI_GetMapSessionID"))
	StatForServer.Forfeit = gameInfos.OnGiveUp
	StatForServer.MaxScore = _EngineFuncs[352](MAN_GAME, 5)

	LogOutD("StatsForScore = ", StatForServer)

	if gamemode ~= "KING" or not StatForServer.Forfeit or MyTeam == gameInfos.WinningteamID then
		_EngineFuncs[139](OnMatchResult, StatForServer)
	end
end

function SendForfeit()
	TeamsStat = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamsStats")

	if not MyTeam then
		MyTeam = GetPlayerTeam(PID_GetRealLocalPlayerID())
		Teams = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeams")

		LogOutD("OnScoreIsSynchronized, no MyTeam => ", MyTeam, Teams)
	end

	if not MyTeam or not TeamsStat or not TeamsStat[MyTeam] or not TeamsStat[MyTeam].Score then
		if not _CScript.S06701413753424859944311602349857039() then
			_EngineFuncs[351]("##C929[MAN_RANK]##C999 Impossible de creer la requete de score", MyTeam, TeamsStat, TeamsStat[MyTeam], TeamsStat[MyTeam] and TeamsStat[MyTeam].Score)
		end

		return
	end

	MyScore = TeamsStat[MyTeam].Score
	StatForServer = {
		SessionID = _CScript.S065802449859014768061418023498570398(),
		Teams = {},
		PlayersRank = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPerformancePlayerRanks")
	}

	for team, teamStat in pairs(TeamsStat) do
		StatForServer.Teams[team] = {
			Players = {},
			Score = teamStat.Score
		}

		for player, _ in pairs(Teams[team]) do
			StatForServer.Teams[team].Players[player] = ProfileIdByPid[player]
		end
	end

	StatForServer.MatchID = tostring(_EngineFuncs[357](WORLDIA, "WORLD_AI_GetMapSessionID"))
	StatForServer.Forfeit = gameInfos.OnGiveUp

	LogOutD("StatsForScore = ", StatForServer)
	_EngineFuncs[139](OnMatchResult, StatForServer)
end

function SetElo(pid, elo)
	NetProxy.PlayerIDStat[pid] = {
		Elo = elo
	}

	LogOutD("SetElo", pid, elo)
	SortElo()
end

function FuncSortElo(elo1, elo2)
	return elo2.Elo < elo1.Elo
end

function SortElo()
	SortedElo = {}

	for pid, stat in pairs(NetProxy.PlayerIDStat) do
		table.insert(SortedElo, {
			PlayerID = pid,
			Elo = stat.Elo
		})
	end

	table.sort(SortedElo, FuncSortElo)

	for rank, stat in ipairs(SortedElo) do
		NetProxy.PlayerIDStat[stat.PlayerID].RankInGame = rank
	end
end

function GetRankFromPlayerID(pid)
	local rank = NetProxy.PlayerIDStat[pid] and NetProxy.PlayerIDStat[pid].RankInGame

	if rank then
		return rank
	end

	_EngineFuncs[351](string.format("##C929[MAN_RANK]##C999 Rank not found for the PlayerID %s", pid))
	LogOutD(NetProxy)

	return 1
end

function GetTeamByRank1(sortedElo)
	local nbTeam = 2
	local teamByRank = {}
	local teamInfo = {}

	for team = 0, nbTeam - 1 do
		teamInfo[team] = {
			TotalElo = 0,
			AvgElo = 0,
			NbPlayer = 0
		}
	end

	local orderChoice = {}
	local playerLeft = DeepCopy(sortedElo)

	for team = 0, nbTeam - 1 do
		table.insert(orderChoice, {
			TeamID = team,
			TeamInfo = teamInfo[team]
		})
	end

	local nbPlayer = 1

	while nbPlayer <= #playerLeft do
		table.sort(orderChoice, function (a, b)
			return a.TeamInfo.AvgElo < b.TeamInfo.AvgElo
		end)

		for _, teamOrder in ipairs(orderChoice) do
			teamByRank[nbPlayer] = teamOrder.TeamID
			teamOrder.TeamInfo.NbPlayer = teamOrder.TeamInfo.NbPlayer + 1
			teamOrder.TeamInfo.TotalElo = teamOrder.TeamInfo.TotalElo + playerLeft[nbPlayer].Elo
			teamOrder.TeamInfo.AvgElo = teamOrder.TeamInfo.TotalElo / teamOrder.TeamInfo.NbPlayer
			nbPlayer = nbPlayer + 1
		end
	end

	return teamByRank
end

function GetMaxAvg(sortedElo, teams)
	local maxAvg = 0

	for _, team in pairs(teams) do
		local totalElo = 0
		local npPlayer = 0

		for _, player in ipairs(team) do
			totalElo = totalElo + sortedElo[player].Elo
			npPlayer = npPlayer + 1
		end

		if npPlayer > 0 then
			maxAvg = math.max(maxAvg, totalElo / npPlayer)
		end
	end

	return maxAvg
end

function GetTeamByRankRecu2(sortedElo, nbT, playerLeft, teams, teamToFill)
	if #playerLeft == 0 then
		nbEnum = nbEnum + 1
		local currentMax = GetMaxAvg(sortedElo, teams)

		if currentMax < BestRepartitionMaxAvg then
			BestRepartitionMaxAvg = currentMax
			BestRepartition = teams
		end
	else
		for i, playerL in ipairs(playerLeft) do
			if #teams[teamToFill] == 0 and (teamToFill == 0 or teams[teamToFill - 1][1] < playerL) or #teams[teamToFill] ~= 0 and teams[teamToFill][#teams[teamToFill]] < playerL then
				local playerLeftNew = DeepCopy(playerLeft)

				table.remove(playerLeftNew, i)

				local teamsNew = DeepCopy(teams)

				table.insert(teamsNew[teamToFill], playerL)
				GetTeamByRankRecu2(sortedElo, nbT, playerLeftNew, teamsNew, (teamToFill + 1) % nbT)
			end
		end
	end
end

function GetTeamByRank2(sortedElo, nbP, nbT)
	nbEnum = 0
	BestRepartition = nil
	BestRepartitionMaxAvg = 100000
	local playerLeft = {}

	for i = 1, nbP do
		table.insert(playerLeft, i)
	end

	local teams = {}

	for i = 0, nbT - 1 do
		teams[i] = {}
	end

	GetTeamByRankRecu2(sortedElo, nbT, playerLeft, teams, 0)

	local result = {}

	for teamID, team in pairs(BestRepartition) do
		for _, player in ipairs(team) do
			result[player] = teamID
		end
	end

	LogOutD("GetTeamByRank2", result, NetProxy.PlayerIDStat)

	return result
end

function GetTeamByRank(nbTeam)
	nbTeam = nbTeam or 2

	return GetTeamByRank2(SortedElo, #SortedElo, 2)
end

function GetElo()
	return RankInfo.Elo
end

function EloChange(k, w, myElo, otherElo)
	_EngineFuncs[349](k, w, myElo, otherElo)

	if myElo and otherElo then
		return k * (w - ProbaWin(myElo - otherElo))
	end

	return 0
end

function ProbaWin(eloDiff)
	return 1 / (1 + 10^(-eloDiff / 400))
end
