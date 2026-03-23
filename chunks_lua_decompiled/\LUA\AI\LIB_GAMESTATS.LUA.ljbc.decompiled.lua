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
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")

MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MAN_VOIP = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VOIP.LUA")
RenderDefered = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local PlayersStats, TeamsStats = nil

function LogOutStats()
	_EngineFuncs[349]("stats", PlayersStats)
	_EngineFuncs[349]("stats", TeamsStats)
end

local KillToAdd = {}

function PreloadGameStats()
	PreloadScoreboard()
end

function InitGameStats()
	MasterTime = -1
	MasterPrio = 0
	PlayersStats = {}
	TeamsStats = {}

	InitScoreboard()
end

local EventTeamstatsChangedID = 0

function TeamStatsChanged(TeamID, NewTeamStats)
	local NewTeamStats = NewTeamStats or TeamsStats[TeamID]
	local oldTeamStats = DeepCopy(TeamsStats[TeamID])

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[156](-1, this.NetID, "TeamStatsChanged", TeamID, NewTeamStats)
	end

	TeamsStats[TeamID] = NewTeamStats

	UpdateRank()

	local teamNumber = GetNumberOfTeam()

	if not _CScript.S06701413753424859944311602349857039() and teamNumber == 2 then
		local localTeam = GetPlayerTeam(PID_GetRealLocalPlayerID())

		if localTeam == TeamID then
			_CScript.S090313424021853155727062023498570398425146("RTPC_UI_Domination_TeamScore", NewTeamStats.Score)
		else
			_CScript.S090313424021853155727062023498570398425146("RTPC_UI_EnemyScore", NewTeamStats.Score)
		end

		_CScript.S090313424021853155727062023498570398425146("RTPC_UI_LastChangedScore", NewTeamStats.Score)
	end

	_EngineFuncs[387](279, EventTeamstatsChangedID, TeamID, NewTeamStats, oldTeamStats)

	EventTeamstatsChangedID = EventTeamstatsChangedID + 1
end

function PlayerStatsChanged(PlayerID, NewPlayerStats)
	local NewPlayerStats = NewPlayerStats or PlayersStats[PlayerID]
	local oldPlayerStats = DeepCopy(PlayersStats[PlayerID])

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[156](-1, this.NetID, "PlayerStatsChanged", PlayerID, NewPlayerStats)
	end

	local players = GetPlayerList()

	if players then
		_EngineFuncs[347]("PlayerStatsChanged Player = " .. tostring(players[PlayerID].Name) .. "(" .. tostring(PlayerID) .. ") - \n", oldPlayerStats, "\n ->\n ", NewPlayerStats)
	end

	PlayersStats[PlayerID] = NewPlayerStats

	UpdateRank()
	_EngineFuncs[387](278, PlayerID, NewPlayerStats, oldPlayerStats)
end

local SortedTeamByPerformance = {}
local SortedTeamByGameplay = {}
local PlayerPerformanceRanks = {}
local TeamGameplayRanks = {}

function UpdateRank()
	SortTeamsByPerformance()
	SortTeamsByGameplay()
	UpdateLeaderBoard()
end

function SortTeamsByPerformance()
	SortForPerformance = true
	SortedTeamByPerformance = {}

	for teamID, data in pairs(TeamsStats) do
		table.insert(SortedTeamByPerformance, {
			Rank = 1,
			TeamID = teamID
		})
	end

	table.sort(SortedTeamByPerformance, IsTeamBetter)

	local rank = 0
	local cTeam = #SortedTeamByPerformance

	for j = 1, cTeam do
		teamData = SortedTeamByPerformance[j]
		rank = rank + 1
		teamData.Rank = rank
	end
end

function SortTeamsByGameplay()
	SortForPerformance = false
	SortedTeamByGameplay = {}

	for teamID, data in pairs(TeamsStats) do
		table.insert(SortedTeamByGameplay, {
			TeamID = teamID
		})
	end

	table.sort(SortedTeamByGameplay, IsTeamBetter)

	local rank = 0
	local nextRank = 0
	local drawIDX = nil
	TeamGameplayRanks = {}
	local cTeam = #SortedTeamByGameplay

	for j = 1, cTeam do
		teamData = SortedTeamByGameplay[j]

		if drawIDX ~= teamData.DrawIDX and drawIDX ~= nil then
			rank = nextRank
			drawIDX = nil
		end

		if teamData.DrawIDX ~= nil and drawIDX ~= teamData.DrawIDX then
			drawIDX = teamData.DrawIDX
			rank = rank + 1
			nextRank = rank
		elseif teamData.DrawIDX ~= nil and drawIDX == teamData.DrawIDX then
			nextRank = nextRank + 1
		end

		if drawIDX == nil then
			rank = rank + 1
		end

		rank = math.max(1, rank)
		teamData.Rank = rank
		TeamGameplayRanks[teamData.TeamID] = {
			Rank = rank
		}
		TeamsStats[teamData.TeamID].Rank = rank
	end
end

function DeleteTeamScore(TeamID)
	if TeamsStats[TeamID] then
		_EngineFuncs[349]("[GAMESTAT] DeleteTeamScore ", TeamID)

		TeamsStats[TeamID] = nil
	end
end

function DeletePlayerScore(PlayerID)
	if PlayersStats[PlayerID] then
		_EngineFuncs[349]("[GAMESTAT] DeletePlayerScore ", PlayerID)

		PlayersStats[PlayerID] = nil
	end
end

local PlayerScoreBase = {
	Kill = 0,
	FriendKill = 0,
	Assist = 0,
	Death = 0,
	ScoreMultiplicator = 1,
	Suicide = 0
}
local TeamScoreBase = {
	Score = 0,
	GunModeLevel = 1,
	Rank = 1
}

function FlushStats()
	_EngineFuncs[349]("[GAMESTAT] FlushStats")
	ClearScoreboard()

	PlayersStats = {}
	TeamsStats = {}
	killCounter = 0

	_CScript.S090313424021853155727062023498570398425146("RTPC_UI_Domination_TeamScore", 0)
	_CScript.S090313424021853155727062023498570398425146("RTPC_UI_EnemyScore", 0)
	_CScript.S090313424021853155727062023498570398425146("RTPC_UI_LastChangedScore", 0)
end

function ResetStats()
	for playerID, _ in pairs(PlayersStats) do
		PlayersStats[playerID] = DeepCopy(PlayerScoreBase)
	end

	for teamID, _ in pairs(TeamsStats) do
		InitTeamStats(teamID)
	end

	killCounter = 0

	UpdateRank()
	_CScript.S090313424021853155727062023498570398425146("RTPC_UI_Domination_TeamScore", 0)
	_CScript.S090313424021853155727062023498570398425146("RTPC_UI_EnemyScore", 0)
	_CScript.S090313424021853155727062023498570398425146("RTPC_UI_LastChangedScore", 0)
end

function RegisterNewStats(PlayerID, TeamID)
	if PlayersStats[PlayerID] then
		PlayersStats[PlayerID] = nil
	end

	if not TeamID then
		return
	end

	PlayersStats[PlayerID] = DeepCopy(PlayerScoreBase)

	if not TeamsStats[TeamID] then
		InitTeamStats(TeamID)
	end

	RegisterPlayerToDamageMemories(PlayerID)
	RegisterPlayerToHealMemory(PlayerID)
	UpdateRank()
end

function InitTeamStats(teamID)
	TeamsStats[teamID] = DeepCopy(TeamScoreBase)

	_EngineFuncs[387](279, EventTeamstatsChangedID, teamID, TeamsStats[teamID], nil)

	EventTeamstatsChangedID = EventTeamstatsChangedID + 1
end

function NetAddGunmodeLevel(teamID, timeStamp)
	timeStamp = timeStamp or _CScript.S06610442268839753174928102349857039842()

	_EngineFuncs[155](this.NetID, nil, "AddGunmodeLevel", teamID, timeStamp)
end

function AddGunmodeLevel(teamID, timeStamp)
	timeStamp = timeStamp or _CScript.S06610442268839753174928102349857039842()
	local gameInfos = GetCurrentGameInfos()

	if gameInfos and gameInfos.GunModeList then
		_EngineFuncs[347]("[GUNMODE] AddGunmodeLevel ", teamID, timeStamp)

		local teamStats = GetTeamStats(teamID)
		local level = teamStats.GunModeLevel + 1

		SetGunmodeLevel(teamID, level, timeStamp)
	end
end

function NetRemoveGunmodeLevel(teamID, timeStamp)
	timeStamp = timeStamp or _CScript.S06610442268839753174928102349857039842()

	_EngineFuncs[155](this.NetID, nil, "RemoveGunmodeLevel", teamID, timeStamp)
end

function RemoveGunmodeLevel(teamID, timeStamp)
	timeStamp = timeStamp or _CScript.S06610442268839753174928102349857039842()
	local gameInfos = GetCurrentGameInfos()

	if gameInfos and gameInfos.GunModeList then
		_EngineFuncs[347]("[GUNMODE] RemoveGunmodeLevel ", teamID, timeStamp)

		local teamStats = GetTeamStats(teamID)
		local level = math.max(teamStats.GunModeLevel - 1, 1)

		SetGunmodeLevel(teamID, level, timeStamp)
	end
end

function NetSetGunmodeLevel(teamID, level, timeStamp)
	timeStamp = timeStamp or _CScript.S06610442268839753174928102349857039842()

	_EngineFuncs[155](this.NetID, nil, "SetGunmodeLevel", teamID, level, timeStamp)
end

function SetGunmodeLevel(teamID, level, timestamp)
	timeStamp = timeStamp or _CScript.S06610442268839753174928102349857039842()
	local gameInfos = GetCurrentGameInfos()

	if gameInfos and gameInfos.GunModeList then
		_EngineFuncs[347]("[GUNMODE] SetGunmodeLevel ", teamID, level, timestamp)

		local teamStats = GetTeamStats(teamID)

		if teamStats.GunModeLevel ~= level then
			teamStats.GunModeLevel = math.min(level, #gameInfos.GunModeList + 1)
			teamStats.GunModeTimeStamp = timestamp

			if gameInfos.GunModeLevelIsScore then
				teamStats.Score = teamStats.GunModeLevel
			end

			TeamStatsChanged(teamID, teamStats)
		end
	end
end

function NetAddScore(PlayerID, Nb, TeamID, TimeStamp)
	_EngineFuncs[155](this.NetID, nil, "AddScore", PlayerID, Nb, TeamID, TimeStamp)
end

function AddScore(PlayerID, Nb, TeamID, TimeStamp, force)
	if not _EngineFuncs[357](MAN_GAME, "IsInStates", "Game", "Game") and not force then
		_EngineFuncs[346]("[GPP]Tried to add score before game started")

		return
	end

	if not _CScript.S06640856874094908125333102349857039842(this.NetID) then
		return
	end

	_EngineFuncs[349]("AddScore = " .. tostring(PlayerID) .. " - num = " .. tostring(Nb) .. " - TeamID = " .. tostring(TeamID))

	TeamID = TeamID or GetPlayerTeam(PlayerID)

	if Nb and TeamID then
		local mult = 1

		if PlayerID then
			local playerStats = GetPlayerStats(PlayerID)
			mult = playerStats.ScoreMultiplicator
		end

		local teamStats = GetTeamStats(TeamID)
		local addedScore = Nb * mult

		if teamStats then
			local gameInfos = GetCurrentGameInfos()
			local paramMaxScore = _EngineFuncs[352](MAN_GAME, 5)

			if gameInfos.MaxScoreIsHardLimit and paramMaxScore < teamStats.Score + addedScore then
				addedScore = paramMaxScore - teamStats.Score
			end

			teamStats.Score = teamStats.Score + addedScore
			teamStats.LastScoringTimestamp = TimeStamp or _CScript.S06610442268839753174928102349857039842()
		end

		if not teamStats.PlayerScore then
			teamStats.PlayerScore = {}
		end

		if PlayerID then
			teamStats.PlayerScore[PlayerID] = (teamStats.PlayerScore[PlayerID] or 0) + addedScore
		end

		TeamStatsChanged(TeamID, teamStats)

		if teamStats then
			return addedScore
		end
	end
end

function AddScoreMultiplicator(PlayerID, Nb)
	if not _EngineFuncs[357](MAN_GAME, "IsInStates", "Game", "Game") then
		return
	end

	if not _CScript.S06640856874094908125333102349857039842(this.NetID) then
		return
	end

	if Nb and PlayerID then
		PlayersStats[PlayerID].ScoreMultiplicator = PlayersStats[PlayerID].ScoreMultiplicator * Nb
	end
end

function GetScore(PlayerID)
	if PlayersStats[PlayerID] then
		local totalScoreInTeams = 0

		for _, teamStats in pairs(TeamsStats) do
			if teamStats.PlayerScore and teamStats.PlayerScore[PlayerID] then
				totalScoreInTeams = totalScoreInTeams + teamStats.PlayerScore[PlayerID]
			end
		end

		return totalScoreInTeams
	end

	return 0
end

function ResetScore(PlayerID)
	local playerTeamID = GetPlayerTeam(PlayerID)
	TeamsStats[playerTeamID].Score = 0
	TeamsStats[playerTeamID].GunModeLevel = 1
	TeamsStats[playerTeamID].GunModeTimeStamp = nil

	for _, teamStats in pairs(TeamsStats) do
		if teamStats.PlayerScore and teamStats.PlayerScore[PlayerID] then
			teamStats.PlayerScore[PlayerID] = nil
		end
	end
end

function SortKills(killA, killB)
	if killA.TimeStamp < killB.TimeStamp then
		return true
	elseif killA.TimeStamp == killB.TimeStamp then
		if killA.KillerID == killA.KilledID then
			return false
		elseif killB.KillerID == killB.KilledID then
			return true
		else
			return killA.KillerID < killB.KilledID
		end
	else
		return false
	end
end

local NetAskedKill = {}
local killCounter = 0

function GetNewKillNetName()
	local result = nil
	local peer = _CScript.S06470345929670131697729902349857039842()
	killCounter = killCounter + 1
	result = peer .. "K" .. killCounter

	return result
end

function HasAllKillBeenReceived(timestamp)
	local result = true

	for _, watchedTimestamp in pairs(NetAskedKill) do
		if not timestamp or watchedTimestamp < timestamp then
			result = false

			break
		end
	end

	return result
end

function OnReceivedKillDemand(killID)
	_EngineFuncs[349]("[LastFrag] ReceiveAckKill ", killID)

	NetAskedKill[killID] = nil
end

function NetAskAddKill(KillerID, KilledID, TimeStamp, IsHeadshot, WeaponID, DamageType, PositionOfShot, MedalFlags)
	local killID = GetNewKillNetName()

	_EngineFuncs[349]("[LastFrag] SendKill ", killID)
	_EngineFuncs[155](this.NetID, OnReceivedKillDemand, "AskAddKill", KillerID, KilledID, TimeStamp, IsHeadshot, WeaponID, DamageType, PositionOfShot, MedalFlags, killID)

	NetAskedKill[killID] = TimeStamp
end

function AskAddKill(KillerID, KilledID, TimeStamp, IsHeadshot, WeaponID, DamageType, PositionOfShot, MedalFlags, killID)
	_EngineFuncs[349]("[LastFrag] ReceivedKill ", killID)

	if IsHost() then
		_EngineFuncs[349]("[AskAddKill] KillerID=", KillerID, " KilledID=", KilledID, " TimeStamp=", TimeStamp)

		local killerTeam = nil
		local weaponID = WeaponID
		local damageType = DamageType
		local positionOfShot = PositionOfShot
		local isSuicide = false

		if KilledID == KillerID then
			isSuicide = true
			local playersGivingDamages = GetPlayerGivingDamageSince(KilledID, 10000, TimeStamp)

			_EngineFuncs[349]("[AskAddKill] suicide, playersGivingDamages = ", playersGivingDamages)

			local lastHitPlayer, lastHitTime, lastHitWeapon, lastHitPos, lastHitType = nil

			for _, playerGivingDamages in pairs(playersGivingDamages) do
				if (not lastHitTime or playerGivingDamages.HitTime < lastHitTime) and KilledID ~= playerGivingDamages.playerID then
					lastHitPlayer = playerGivingDamages.playerID
					lastHitTime = playerGivingDamages.HitTime
					lastHitWeapon = playerGivingDamages.WeaponID
					lastHitPos = playerGivingDamages.Pos
					lastHitType = playerGivingDamages.Type
				end
			end

			if lastHitPlayer then
				killerTeam = GetPlayerTeam(lastHitPlayer)
				KillerID = lastHitPlayer
				weaponID = lastHitWeapon
				damageType = lastHitType
				positionOfShot = lastHitPos
			else
				killerTeam = GetPlayerTeam(KillerID)
			end
		else
			killerTeam = GetPlayerTeam(KillerID)
		end

		local killedTeam = GetPlayerTeam(KilledID)
		local areOnSameTeam = killerTeam == killedTeam
		local playerDoingAssist = {}

		if not areOnSameTeam then
			local playersGivingDamagesForAssist = GetPlayerGivingDamageSince(KilledID, 10000, TimeStamp)

			for _, playerGivingDamages in pairs(playersGivingDamagesForAssist) do
				local assistPlayerID = playerGivingDamages.playerID
				local assistTeam = GetPlayerTeam(assistPlayerID)

				if playerGivingDamages.playerID ~= KillerID and assistTeam == killerTeam then
					playerDoingAssist[assistPlayerID] = true
				end
			end
		end

		local killInfos = {
			TimeStamp = TimeStamp,
			KillerID = KillerID,
			KillerTeamID = killerTeam,
			KilledID = KilledID,
			KilledTeamID = killedTeam,
			IsHeadshot = IsHeadshot,
			WeaponID = weaponID,
			Type = damageType,
			PositionOfShot = positionOfShot,
			PlayerDoingAssist = playerDoingAssist,
			MedalFlags = MedalFlags,
			IsSuicide = isSuicide
		}

		table.insert(KillToAdd, killInfos)
		table.sort(KillToAdd, SortKills)
		OnAskAddKill(killInfos)
		_EngineFuncs[156](-1, this.NetID, "OnAskAddKill", killInfos)
	end

	_EngineFuncs[349]("[LastFrag] Send ReceiveAckKill ", killID)

	return killID
end

function UpdateKillToDo()
	local gameInfos = GetCurrentGameInfos()
	local maxIDToRemove = nil

	for id, killToDo in ipairs(KillToAdd) do
		if killToDo.TimeStamp + 300 < _CScript.S06610442268839753174928102349857039842() then
			AddKill(killToDo)

			maxIDToRemove = id

			if gameInfos then
				local stopAtScore = _EngineFuncs[352](MAN_GAME, 5)

				if stopAtScore then
					local stop = false

					for teamID, teamstats in pairs(TeamsStats) do
						if IsTeamOnline(teamID) and teamstats.Score == stopAtScore then
							stop = true
						end
					end

					if stop then
						break
					end
				end
			end
		end
	end

	if maxIDToRemove then
		for id = 1, maxIDToRemove do
			table.remove(KillToAdd, 1)
		end
	end
end

function ApplyKillToDoBefore(timestamp)
	_EngineFuncs[349]("[LastFrag]ApplyKillToDoBefore timestamp: ", timestamp, " KillToAdd: ", KillToAdd)

	local maxIDToRemove = nil

	for killID, killToDo in ipairs(KillToAdd) do
		if killToDo.TimeStamp < timestamp then
			local stop = false
			local gameInfos = GetCurrentGameInfos()

			if gameInfos then
				local stopAtScore = _EngineFuncs[352](MAN_GAME, 5)

				if stopAtScore then
					for teamID, teamstats in pairs(TeamsStats) do
						if IsTeamOnline(teamID) and teamstats.Score == stopAtScore then
							stop = true
						end
					end
				end
			end

			if stop then
				break
			else
				_EngineFuncs[349]("[LastFrag]apply kill ", killID, " ts ", killToDo.TimeStamp, " rts ", timestamp, " cts ", _CScript.S06610442268839753174928102349857039842())
				AddKill(killToDo, true)

				maxIDToRemove = killID
			end
		else
			break
		end
	end

	if maxIDToRemove then
		for id = 1, maxIDToRemove do
			table.remove(KillToAdd, 1)
		end
	end
end

function AddKill(killToDo, force)
	if not _EngineFuncs[357](MAN_GAME, "IsInStates", "Game", "Game") and not force then
		return
	end

	if not _CScript.S06640856874094908125333102349857039842(this.NetID) then
		return
	end

	if not killToDo.KillerID then
		return
	end

	_EngineFuncs[349]("AddKill killer = " .. tostring(killToDo.KillerID) .. " - killed = " .. tostring(killToDo.KilledID))

	local playerStatsToUpdate = {}
	local gameInfos = GetCurrentGameInfos()
	local killingIsScoring = gameInfos.KillingIsScoring or false
	local areOnSameTeam = killToDo.KillerTeamID == killToDo.KilledTeamID

	for assistPlayerID, _ in pairs(killToDo.PlayerDoingAssist) do
		local playerStats = GetPlayerStats(assistPlayerID)
		playerStats.Assist = playerStats.Assist + 1
		playerStatsToUpdate[assistPlayerID] = playerStats
	end

	local killerStats = GetPlayerStats(killToDo.KillerID)

	if areOnSameTeam then
		if killToDo.KilledID == killToDo.KillerID then
			killerStats.Suicide = killerStats.Suicide + 1
		else
			killerStats.FriendKill = killerStats.FriendKill + 1
		end

		playerStatsToUpdate[killToDo.KillerID] = killerStats

		if killingIsScoring and not gameInfos.SuicideDoNotDecreaseScore then
			AddScore(killToDo.KillerID, -1, killToDo.KillerTeamID, killToDo.TimeStamp)
		end
	else
		killerStats.LastKillTimeStamp = not killerStats.LastKillTimeStamp and killToDo.TimeStamp or math.max(killerStats.LastKillTimeStamp, killToDo.TimeStamp)
		killerStats.Kill = killerStats.Kill + 1
		local killedStats = GetPlayerStats(killToDo.KilledID)
		killedStats.Death = killedStats.Death + 1
		playerStatsToUpdate[killToDo.KillerID] = killerStats
		playerStatsToUpdate[killToDo.KilledID] = killedStats

		if killingIsScoring then
			AddScore(killToDo.KillerID, 1, killToDo.KillerTeamID, TimeStamp, force)
		end
	end

	for playerID, stats in pairs(playerStatsToUpdate) do
		PlayerStatsChanged(playerID, stats)
	end
end

function OnAskAddKill(killInfos)
	_EngineFuncs[387](246, killInfos)
end

function GetPerformancePlayerRanks()
	return PlayerPerformanceRanks
end

function GetGameplayTeamRanks()
	return TeamGameplayRanks
end

function GetGameplayTeamRank(TeamID)
	return TeamGameplayRanks[TeamID].Rank
end

function GetTeamStats(teamID)
	return DeepCopy(TeamsStats[teamID])
end

function GetTeamsStats()
	return TeamsStats
end

function GetPlayersStats()
	return PlayersStats
end

function GetPlayerStats(playerID)
	return DeepCopy(PlayersStats[playerID])
end

local DamageMemory = {}

function GetPlayerGivingDamageSince(playerID, deltaTime, optionalReferenceTime)
	local list = {}
	local playerDamageMemory = DamageMemory[playerID]

	if playerDamageMemory then
		for sourcePlayerID, mem in pairs(playerDamageMemory) do
			if deltaTime > (optionalReferenceTime or _CScript.S06610442268839753174928102349857039842()) - mem.LastHit and playerID ~= -1 and sourcePlayerID ~= -1 then
				local playerLUA = GetPlayer(sourcePlayerID).lua or nil

				if playerLUA then
					local newEntry = {
						HitTime = mem.LastHit,
						playerID = sourcePlayerID,
						lua = playerLUA,
						WeaponID = mem.LastWeaponID,
						Type = mem.LastType,
						Pos = mem.LastPositionOfShot
					}

					table.insert(list, newEntry)
				end
			end
		end
	else
		_EngineFuncs[346]("[GPP]GetPlayerGivingDamageSince on a not registered player: ", playerID)
	end

	return list
end

function GetDamageSince(playerID, deltaTime)
	local list = {}
	local playerDamageMemory = DamageMemory[playerID]

	if playerDamageMemory then
		for sourcePlayerID, mem in pairs(playerDamageMemory) do
			if deltaTime > _CScript.S06610442268839753174928102349857039842() - mem.LastHit then
				local newEntry = {
					HitTime = mem.LastHit,
					playerID = sourcePlayerID
				}

				table.insert(list, newEntry)
			end
		end
	else
		_EngineFuncs[346]("[GPP]GetDamageSince on a not registered player: ", playerID)
	end

	return list
end

function AddDamageToMemory(playerID, source, type, value, time, weaponID, positionOfShot)
	source = source or -1
	local playerDamageMemory = DamageMemory[playerID]

	if playerDamageMemory then
		if not playerDamageMemory[source] then
			playerDamageMemory[source] = {
				Damages = {},
				LastHit = time
			}
		else
			playerDamageMemory[source].LastHit = playerDamageMemory[source].LastHit < time and time or playerDamageMemory[source].LastHit
		end

		if not playerDamageMemory[source].Damages[type] then
			playerDamageMemory[source].Damages[type] = {
				DamagesDone = 0
			}
		end

		playerDamageMemory[source].Damages[type].DamagesDone = playerDamageMemory[source].Damages[type].DamagesDone + value
		playerDamageMemory[source].LastWeaponID = weaponID
		playerDamageMemory[source].LastType = type
		playerDamageMemory[source].LastPositionOfShot = positionOfShot
	else
		_EngineFuncs[346]("[GPP]AddDamageToMemory on a not registered player: ", playerID)
	end
end

function RegisterPlayerToDamageMemories(playerID)
	DamageMemory[playerID] = {}
end

local HealMemory = {}

function GetHealSince(playerID, deltaTime)
	local list = {}
	local playerHealMemory = HealMemory[playerID]

	if playerHealMemory then
		for time, healValue in pairs(playerHealMemory) do
			if deltaTime > _CScript.S06610442268839753174928102349857039842() - time then
				local newEntry = {
					HitTime = time,
					Value = healValue
				}

				table.insert(list, newEntry)
			end
		end
	else
		_EngineFuncs[346]("[GPP]GetHealSince on a not registered player: ", playerID)
	end

	return list
end

function AddHealToMemory(playerID, value, time)
	local playerHealMemory = HealMemory[playerID]

	if playerHealMemory then
		playerHealMemory[time] = value
	else
		_EngineFuncs[346]("[GPP]AddHealToMemory on a not registered player: ", playerID)
	end
end

function RegisterPlayerToHealMemory(playerID)
	HealMemory[playerID] = {}
end

function ResetPlayerMemories(playerID)
	DamageMemory[playerID] = {}
	HealMemory[playerID] = {}
end

local IsOn = nil
SortForPerformance = true

function GetKDR(playerID)
	local playerStats = PlayersStats[playerID]

	if playerStats then
		return math.max(0, GetFrags(playerID) / math.max(GetDeathTotal(playerID), 1))
	else
		_EngineFuncs[351]("[GameStat] Asked for KDR with wrong playerID: ", playerID)

		return nil
	end
end

function GetFrags(playerID)
	local playerStats = PlayersStats[playerID]

	if playerStats then
		return playerStats.Kill - playerStats.Suicide - playerStats.FriendKill
	else
		return nil
	end
end

function GetDeathTotal(playerID)
	local playerStats = PlayersStats[playerID]

	if playerStats then
		return playerStats.Death + playerStats.Suicide + playerStats.FriendKill
	else
		return nil
	end
end

function GetScoreInCurrentTeam(playerID)
	local teamID = GetPlayerTeam(playerID)

	if teamID then
		local teamInfos = GetTeamStats(teamID)

		if teamInfos then
			if teamInfos.PlayerScore and teamInfos.PlayerScore[playerID] then
				return teamInfos.PlayerScore[playerID]
			else
				return 0
			end
		else
			return nil
		end
	else
		return nil
	end
end

function IsPlayerBetter(a, b)
	if not IsPlayerConnected(a.PlayerID) or not IsPlayerConnected(b.PlayerID) then
		if IsPlayerConnected(a.PlayerID) and not IsPlayerConnected(b.PlayerID) then
			return true
		elseif not IsPlayerConnected(a.PlayerID) and IsPlayerConnected(b.PlayerID) then
			return false
		end
	end

	local scoreIsBetter = nil
	local aScore = GetScoreInCurrentTeam(a.PlayerID)
	local bScore = GetScoreInCurrentTeam(b.PlayerID)

	if SortUsingScore then
		scoreIsBetter = bScore < aScore
	end

	if not SortUsingScore or aScore == bScore then
		local aFrags = GetFrags(a.PlayerID)
		local bFrags = GetFrags(b.PlayerID)
		scoreIsBetter = bFrags < aFrags

		if aFrags == bFrags then
			scoreIsBetter = GetDeathTotal(a.PlayerID) < GetDeathTotal(b.PlayerID)

			if GetDeathTotal(a.PlayerID) == GetDeathTotal(b.PlayerID) then
				local usingTimeStamp = a.LastKillTimeStamp ~= nil or b.LastKillTimeStamp ~= nil

				if a.LastKillTimeStamp ~= nil and b.LastKillTimeStamp == nil then
					teamIsBetter = true
				elseif a.LastKillTimeStamp == nil and b.LastKillTimeStamp ~= nil then
					teamIsBetter = false
				elseif a.LastKillTimeStamp ~= nil and b.LastKillTimeStamp ~= nil then
					teamIsBetter = a.LastKillTimeStamp < b.LastKillTimeStamp
				end

				if not scoreIsBetter and (not usingTimeStamp or a.LastKillTimeStamp == b.LastKillTimeStamp) then
					scoreIsBetter = a.PlayerID < b.PlayerID
				end
			end
		end
	end

	return scoreIsBetter
end

function IsTeamBetter(a, b)
	local playersA = GetPlayersInTeam(a.TeamID)
	local playersB = GetPlayersInTeam(b.TeamID)
	local aCount = #playersA
	local bCount = #playersB
	local isTeamADisconnected = not IsTeamOnline(a.TeamID)
	local isTeamBDisconnected = not IsTeamOnline(b.TeamID)

	if isTeamADisconnected or isTeamBDisconnected then
		if not isTeamADisconnected and isTeamBDisconnected then
			return true
		elseif isTeamADisconnected and not isTeamBDisconnected then
			return false
		end
	end

	local gameInfos = GetCurrentGameInfos()

	if gameInfos and gameInfos.GunModeList then
		SortForPerformance = false
	end

	local teamIsBetter = nil

	if SortForPerformance then
		local aFrags = 0
		local bFrags = 0

		if SortUsingScore then
			aFrags = TeamsStats[a.TeamID].Score
			bFrags = TeamsStats[b.TeamID].Score
		else
			for i = 1, aCount do
				local playerID = playersA[i]

				if IsPlayerConnected(playerID) then
					if not GetFrags(playerID) then
						error("[GPP] no frag registered for player ", playerID)
					end

					aFrags = aFrags + GetFrags(playerID)
				end
			end

			for i = 1, bCount do
				local playerID = playersB[i]

				if IsPlayerConnected(playerID) then
					if not GetFrags(playerID) then
						error("[GPP] no frag registered for player ", playerID)
					end

					bFrags = bFrags + GetFrags(playerID)
				end
			end
		end

		teamIsBetter = bFrags < aFrags

		if aFrags == bFrags then
			local aDeaths = 0
			local bDeaths = 0

			for i = 1, aCount do
				local playerID = playersA[i]

				if IsPlayerConnected(playerID) then
					aDeaths = aDeaths + GetDeathTotal(playerID)
				end
			end

			for i = 1, bCount do
				local playerID = playersB[i]

				if IsPlayerConnected(playerID) then
					bDeaths = bDeaths + GetDeathTotal(playerID)
				end
			end

			teamIsBetter = aDeaths < bDeaths

			if aDeaths == bDeaths then
				local aTimeStamp, bTimeStamp = nil

				for i = 1, aCount do
					local playerID = playersA[i]

					if IsPlayerConnected(playerID) then
						local playerStats = PlayersStats[playerID]

						if aTimeStamp ~= nil then
							if playerStats.LastKillTimeStamp ~= nil then
								aTimeStamp = math.min(aTimeStamp, playerStats.LastKillTimeStamp)
							end
						else
							aTimeStamp = playerStats.LastKillTimeStamp
						end
					end
				end

				for i = 1, bCount do
					local playerID = playersB[i]

					if IsPlayerConnected(playerID) then
						local playerStats = PlayersStats[playerID]

						if bTimeStamp ~= nil then
							if playerStats.LastKillTimeStamp ~= nil then
								bTimeStamp = math.min(bTimeStamp, playerStats.LastKillTimeStamp)
							end
						else
							bTimeStamp = playerStats.LastKillTimeStamp
						end
					end
				end

				local usingTimeStamp = aTimeStamp ~= nil or bTimeStamp ~= nil

				if aTimeStamp ~= nil and bTimeStamp == nil then
					teamIsBetter = true
				elseif aTimeStamp == nil and bTimeStamp ~= nil then
					teamIsBetter = false
				elseif aTimeStamp ~= nil and bTimeStamp ~= nil then
					teamIsBetter = aTimeStamp < bTimeStamp
				end

				if not usingTimeStamp or aTimeStamp == bTimeStamp then
					teamIsBetter = a.TeamID < b.TeamID
				end
			end
		end
	else
		local gameInfos = GetCurrentGameInfos()
		local aPoints = 0
		local bPoints = 0
		local aTimeStamp, bTimeStamp = nil
		local isGunMode = gameInfos and gameInfos.GunModeList and true

		if isGunMode then
			aPoints = TeamsStats[a.TeamID].GunModeLevel
			bPoints = TeamsStats[b.TeamID].GunModeLevel
			aTimeStamp = TeamsStats[a.TeamID].GunModeTimeStamp
			bTimeStamp = TeamsStats[b.TeamID].GunModeTimeStamp
		else
			aPoints = TeamsStats[a.TeamID].Score
			bPoints = TeamsStats[b.TeamID].Score
			aTimeStamp = TeamsStats[a.TeamID].LastScoringTimestamp
			bTimeStamp = TeamsStats[b.TeamID].LastScoringTimestamp
		end

		teamIsBetter = bPoints < aPoints

		if aPoints == bPoints then
			if SortUsingOnlyTeamPoints then
				a.DrawIDX = aPoints
				b.DrawIDX = aPoints
				teamIsBetter = a.TeamID < b.TeamID
			else
				local usingTimeStamp = aTimeStamp ~= nil or bTimeStamp ~= nil

				if aTimeStamp ~= nil and bTimeStamp == nil then
					teamIsBetter = true
				elseif aTimeStamp == nil and bTimeStamp ~= nil then
					teamIsBetter = false
				elseif aTimeStamp ~= nil and bTimeStamp ~= nil then
					teamIsBetter = aTimeStamp < bTimeStamp
				end

				if not usingTimeStamp or aPoints == 1 and bPoints == 1 or aTimeStamp == bTimeStamp then
					if isGunMode then
						if not usingTimeStamp or aPoints == 1 and bPoints == 1 then
							a.DrawIDX = aPoints
							b.DrawIDX = aPoints
						end
					elseif usingTimeStamp then
						a.DrawIDX = aTimeStamp
						b.DrawIDX = aTimeStamp
					else
						a.DrawIDX = aPoints
						b.DrawIDX = aPoints
					end

					teamIsBetter = a.TeamID < b.TeamID
				end
			end
		end
	end

	return teamIsBetter
end

function UpdateLeaderBoard()
	local currentGameInfos = GetCurrentGameInfos()
	local shouldBeOn = nil

	if currentGameInfos and currentGameInfos.UpdateLeaderBoard then
		ApplyNewStatsOnScoreboard()

		shouldBeOn = true
	end

	local shouldBeOn = shouldBeOn or _CScript.S03480507761163385607547702349857039842(65)

	if IsOn ~= shouldBeOn then
		IsOn = shouldBeOn
	end
end

function IsScoreboardOn()
	return IsOn
end

local PlayerCount = 6
local ScoreboardScale = 0.5
local ScoreboardWidth = math.floor(1024 * ScoreboardScale * 1.18)
local ScoreboardHeight = 1
local ScoreboardRatio = 1.7777777777777777
local ScoreboardHeaderHeight = 0
local ScoreboardPlayersHeight = 0
local ScoreboardPlayersHeightNormalized = 0
local ScoreboardPlayerBlockHeightNormalized = 0
local ScoreboardTexture = nil
SCOREBOARD_LAYOUT_TEAM = 1
SCOREBOARD_LAYOUT_SOLO = 2
SCOREBOARD_LAYOUT_KING = 3
SCOREBOARD_LAYOUT_GUNMODE = 4
ScoreboardLayout = SCOREBOARD_LAYOUT_SOLO

function PreloadScoreboard()
	PlayerCount = 6
	ScoreboardHeight = ScoreboardWidth / ScoreboardRatio
	ScoreboardHeaderHeight = math.floor(0.18999999999999995 * ScoreboardHeight)
	ScoreboardPlayersHeight = ScoreboardHeight - ScoreboardHeaderHeight
	ScoreboardPlayersHeight = math.floor(ScoreboardPlayersHeight * PlayerCount / 4)
	ScoreboardHeight = ScoreboardHeaderHeight + ScoreboardPlayersHeight
	ScoreboardPlayersHeightNormalized = ScoreboardPlayersHeight / ScoreboardHeight
	ScoreboardPlayerBlockHeightNormalized = ScoreboardPlayersHeightNormalized / PlayerCount
	ScoreboardHeaderHeightNormalized = ScoreboardHeaderHeight / ScoreboardHeight
	ScoreboardTexture = MEDIA_Preload("W:" .. ScoreboardWidth .. " H:" .. ScoreboardHeight .. " B:4 T:0 Z:0 S:0 M:1 C:0 [SCOREBOARD" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	ScoreboardTitleFontIndex = MEDIA_Preload(Font_ToString(FONTS.ScoreboardTitles))
	ScoreboardFontIndex = MEDIA_Preload(Font_ToString(FONTS.TheCrew_80_Bold))
	KingIcon = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusKing.png")
	MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
end

function InitScoreboard()
	InitPlayerBlocks()
	UpdateScoreboardHeader()

	DigitExtent = _FFILocalFuncs[184](ScoreboardFontIndex, "0").z
end

local GunModeWeaponLayout = {
	{
		OffsetY = 0.044,
		Scale = 1.8,
		Scale2 = 2,
		OffsetY2 = 0.023
	},
	[2] = {
		OffsetY = 0.065,
		Scale = 2,
		Scale2 = 1.85,
		OffsetY2 = 0.015
	},
	[5] = {
		OffsetY = 0.096,
		Scale = 2.25,
		Scale2 = 2,
		OffsetY2 = 0.02
	},
	[4] = {
		OffsetY = 0.01,
		Scale = 1.4,
		Scale2 = 1.8,
		OffsetY2 = 0.0078
	},
	[7] = {
		OffsetY = 0.012,
		Scale = 1.5,
		Scale2 = 1.8,
		OffsetY2 = 0.0025
	},
	[6] = {
		OffsetY = 0.051,
		Scale = 1.9,
		Scale2 = 1.7,
		OffsetY2 = 0.008
	},
	[12] = {
		OffsetY = 0.058,
		Scale = 2,
		Scale2 = 2,
		OffsetY2 = 0.02
	},
	[8] = {
		OffsetY = 0.038,
		Scale = 1.8,
		Scale2 = 1.9,
		OffsetY2 = 0.01
	}
}

function OnGunModeLevelChanged_Scoreboard(PID, MainHandWeaponID, SecondaryHandWeaponID)
	Scoreboard_GunModeMedia1[PID] = MainHandWeaponID ~= nil and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", MainHandWeaponID) or nil
	Scoreboard_GunModeMedia2[PID] = SecondaryHandWeaponID ~= nil and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", SecondaryHandWeaponID) or nil
	Scoreboard_GunModeLayout1[PID] = GunModeWeaponLayout[MainHandWeaponID]
	Scoreboard_GunModeLayout2[PID] = SecondaryHandWeaponID ~= nil and GunModeWeaponLayout[SecondaryHandWeaponID] or nil
end

local IsScoreboardLayoutFirstInit = true

function ResetScoreboardLayout(GameInfos, GameMode)
	ScoreboardGameMode = GameMode
	local currentGameInfos = GameInfos

	if currentGameInfos and (IsScoreboardLayoutFirstInit or currentGameInfos.UpdateLeaderBoard) then
		IsScoreboardLayoutFirstInit = false

		if currentGameInfos and currentGameInfos.HUDScore then
			if currentGameInfos.HUDScore == 1 or currentGameInfos.HUDScore == 5 then
				ScoreboardLayout = SCOREBOARD_LAYOUT_TEAM
				WSeparators = WSeparatorsTeamGameMode
			elseif currentGameInfos.HUDScore == 6 then
				ScoreboardLayout = SCOREBOARD_LAYOUT_KING
				WSeparators = WSeparatorsKingMode
			elseif currentGameInfos.HUDScore == 7 then
				ScoreboardLayout = SCOREBOARD_LAYOUT_GUNMODE
				WSeparators = WSeparatorsGunMode
				Scoreboard_GunModeMedia1 = {}
				Scoreboard_GunModeLayout1 = {}
				Scoreboard_GunModeMedia2 = {}
				Scoreboard_GunModeLayout2 = {}

				for i = 0, 5 do
					Scoreboard_GunModeMedia1[i] = currentGameInfos.GunModeList[1].MainHand ~= nil and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", currentGameInfos.GunModeList[1].MainHand) or nil
					Scoreboard_GunModeLayout1[i] = GunModeWeaponLayout[currentGameInfos.GunModeList[1].MainHand]
					Scoreboard_GunModeMedia2[i] = currentGameInfos.GunModeList[1].SecondHand ~= nil and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", currentGameInfos.GunModeList[1].SecondHand) or nil
					Scoreboard_GunModeLayout2[i] = Scoreboard_GunModeMedia2 ~= nil and GunModeWeaponLayout[currentGameInfos.GunModeList[1].SecondHand] or nil
				end
			else
				ScoreboardLayout = SCOREBOARD_LAYOUT_SOLO
				WSeparators = WSeparatorsFreeForAll
			end
		end

		if currentGameInfos then
			SortUsingOnlyTeamPoints = currentGameInfos.EqualScoreIsDraw
		else
			SortUsingOnlyTeamPoints = true
		end

		SortUsingScore = currentGameInfos and currentGameInfos.SortUsingScore or false
		WOffset = {}
		local c = #WSeparators - 1

		for i = 1, c do
			table.insert(WOffset, (WSeparators[i] + WSeparators[i + 1]) * 0.5)
		end
	end
end

EnableScoreboard = true

function SetEnableScoreboard(bEnable)
	EnableScoreboard = bEnable
end

IsLockingScoreboard = false
IsLockingScoreboardSpeakers = false

function LockScoreboard(bLock, bLockSpeakers)
	IsLockingScoreboard = bLock
	IsLockingScoreboardSpeakers = bLockSpeakers
end

function ClearScoreboard()
	if IsLockingScoreboard then
		return
	end

	_EngineFuncs[349]("[Scoreboard] ClearScoreboard")
	InitPlayerBlocks()
	UpdateScoreboardHeader()

	ClearScoreboardTexture = true
end

function FlagPlayerDisconnectionOnScoreboard(playerID)
	UpdateRank()
	ApplyNewStatsOnScoreboard()
end

function GetPlayerBlockY(Rank)
	Rank = Rank - 1

	return ScoreboardPlayersHeightNormalized - ScoreboardPlayerBlockHeightNormalized * (Rank + 1)
end

function InitPlayerBlocks()
	PlayerBlocks = {}
	RenderingOrder = {}

	for playerID = 0, PlayerCount - 1 do
		local rank = playerID + 1
		local y = GetPlayerBlockY(rank)
		PlayerBlocks[playerID] = {
			Kill = 0,
			Suicide = 0,
			Show = true,
			Score = 0,
			Death = 0,
			Y = y,
			TargetY = y,
			PlayerID = playerID,
			Rank = rank
		}

		table.insert(RenderingOrder, playerID)
	end
end

function GetValuePX(PX, Value)
	if DigitExtent == nil then
		return 1
	end

	local extent = _FFILocalFuncs[184](ScoreboardFontIndex, tostring(Value)).z

	return math.floor(PX * ScoreboardWidth - (extent - DigitExtent) * 0.5 * ScoreboardScale)
end

local YAnimSpeed = 0.0011

function UpdateScoreboard()
	for playerID, playerData in pairs(PlayerBlocks) do
		local currentRnd = math_round(playerData.Y, 2)
		local targetRnd = math_round(playerData.TargetY, 2)
		local deltaY = _CScript.S0920048163272665575829650234985703984() * YAnimSpeed

		if currentRnd < targetRnd then
			playerData.Y = playerData.Y + deltaY

			if math_round(playerData.TargetY, 2) <= math_round(playerData.Y, 2) then
				playerData.Y = playerData.TargetY
			end
		elseif targetRnd < currentRnd then
			playerData.Y = playerData.Y - deltaY

			if math_round(playerData.Y, 2) <= math_round(playerData.TargetY, 2) then
				playerData.Y = playerData.TargetY
			end
		end
	end

	TextToDraw = ""
	TextToDrawShadow = ""
	CurrentKing = _EngineFuncs[357](MAN_GAME, "GetCurrentKing")
	local bottom = -1
	local count = #RenderingOrder
	local px = 0

	for i = count, 1, -1 do
		local playerID = RenderingOrder[i]
		local data = PlayerBlocks[playerID]

		if data.Name ~= nil then
			local Y = data.Y + ScoreboardPlayerBlockHeightNormalized * 0.58
			local deltaY = math.floor(Y * ScoreboardHeight)
			TextToDraw = TextToDraw .. "##PY" .. deltaY .. " "
			TextToDrawShadow = TextToDrawShadow .. "##PY" .. deltaY .. " "
			local color = data.Color or Vector4(1, 0, 0, 1)

			if PID_IsRealLocalPlayer(data.PlayerID) then
				color = color * (1.3 + 0.3 * math.sin(2 * math.pi * 1 * _CScript.S09231836102136961342571202349857039() * 0.001))
			end

			local margin = 0.01 * ScoreboardPlayersHeight
			local minXY_maxXY = Vector4(0, data.Y * ScoreboardHeight + margin, ScoreboardWidth, data.Y * ScoreboardHeight + ScoreboardPlayerBlockHeightNormalized * ScoreboardHeight - margin)

			if bottom == -1 or minXY_maxXY.y < bottom then
				bottom = minXY_maxXY.y
			end

			local factor = 1

			if not data.IsConnected then
				factor = 0.3
				TextToDraw = TextToDraw .. "##C333"
			end

			data.BackgroundColor = color * factor
			data.BackgroundCoord = minXY_maxXY:Clone()

			if ScoreboardLayout == SCOREBOARD_LAYOUT_TEAM then
				PrepareDrawName(data, WSeparators[1] + WSeparators[2] * 0.033, Y, ScoreboardWidth, ScoreboardHeight, playerID)

				x = WOffset[2]
				pos2D = Vector2(x, Y)
				px = GetValuePX(pos2D.x, data.Frag)
				TextToDraw = TextToDraw .. " ##PX" .. px .. " " .. tostring(data.Frag)
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. px .. " " .. tostring(data.Frag)
				x = WOffset[3]
				pos2D = Vector2(x, Y)
				px = GetValuePX(pos2D.x, data.DeathTotal)
				TextToDraw = TextToDraw .. " ##PX" .. px .. " " .. tostring(data.DeathTotal)
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. px .. " " .. tostring(data.DeathTotal)
				x = WOffset[4]
				pos2D = Vector2(x, Y)
				local ratio = math_round(data.Ratio or 1, 1)
				px = GetValuePX(pos2D.x, ratio)
				TextToDraw = TextToDraw .. " ##PX" .. px .. " " .. tostring(ratio)
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. px .. " " .. tostring(ratio)
				x = WOffset[5]
				pos2D = Vector2(x, Y)
				px = GetValuePX(pos2D.x, data.Assist)
				TextToDraw = TextToDraw .. " ##PX" .. px .. " " .. tostring(data.Assist)
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. px .. " " .. tostring(data.Assist)
			elseif ScoreboardLayout == SCOREBOARD_LAYOUT_KING then
				if CurrentKing == playerID then
					local marginY = 0.035 * ScoreboardHeight
					local marginX = 0.014 * ScoreboardWidth
					local posQuad = Vector4(marginX, data.Y * ScoreboardHeight + marginY, WSeparators[2] * ScoreboardWidth, data.Y * ScoreboardHeight + ScoreboardPlayerBlockHeightNormalized * ScoreboardHeight - marginY)
					data.KingCoord = posQuad:Clone()
				end

				PrepareDrawName(data, WSeparators[2] + WSeparators[3] * 0.02, Y, ScoreboardWidth, ScoreboardHeight, playerID)

				x = WOffset[3]
				pos2D = Vector2(x, Y)
				px = GetValuePX(pos2D.x, data.Score)
				TextToDraw = TextToDraw .. " ##PX" .. px .. " " .. tostring(data.Score)
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. px .. " " .. tostring(data.Score)
				x = WOffset[4]
				pos2D = Vector2(x, Y)
				px = GetValuePX(pos2D.x, data.Frag)
				TextToDraw = TextToDraw .. " ##PX" .. px .. " " .. tostring(data.Frag)
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. px .. " " .. tostring(data.Frag)
				local ratio = math_round(data.Ratio or 1, 1)
				x = WOffset[5]
				pos2D = Vector2(x, Y)
				px = GetValuePX(pos2D.x, data.DeathTotal)
				TextToDraw = TextToDraw .. " ##PX" .. px .. " " .. tostring(data.DeathTotal)
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. px .. " " .. tostring(data.DeathTotal)
			elseif ScoreboardLayout == SCOREBOARD_LAYOUT_GUNMODE then
				local suffix = GetRankSuffix(data.Rank)
				local pos2D = Vector2(WOffset[1], Y)
				TextToDraw = TextToDraw .. " ##PX" .. math.floor((pos2D.x - 0.03) * ScoreboardWidth) .. " " .. tostring(data.Rank) .. suffix
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. math.floor((pos2D.x - 0.03) * ScoreboardWidth) .. " " .. tostring(data.Rank) .. suffix

				PrepareDrawName(data, WSeparators[2] + WSeparators[3] * 0.02, Y, ScoreboardWidth, ScoreboardHeight, playerID)

				TextToDraw = TextToDraw .. "  "
				TextToDrawShadow = TextToDrawShadow .. "  "
			else
				local suffix = GetRankSuffix(data.Rank)
				local pos2D = Vector2(WOffset[1], Y)
				TextToDraw = TextToDraw .. " ##PX" .. math.floor((pos2D.x - 0.03) * ScoreboardWidth) .. " " .. tostring(data.Rank) .. suffix
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. math.floor((pos2D.x - 0.03) * ScoreboardWidth) .. " " .. tostring(data.Rank) .. suffix

				PrepareDrawName(data, WSeparators[2] + WSeparators[3] * 0.02, Y, ScoreboardWidth, ScoreboardHeight, playerID)

				x = WOffset[3]
				pos2D = Vector2(x, Y)
				px = GetValuePX(pos2D.x, data.Frag)
				TextToDraw = TextToDraw .. " ##PX" .. px .. " " .. tostring(data.Frag)
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. px .. " " .. tostring(data.Frag)
				x = WOffset[4]
				pos2D = Vector2(x, Y)
				px = GetValuePX(pos2D.x, data.DeathTotal)
				TextToDraw = TextToDraw .. " ##PX" .. px .. " " .. tostring(data.DeathTotal)
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. px .. " " .. tostring(data.DeathTotal)
				local ratio = math_round(data.Ratio or 1, 1)
				x = WOffset[5]
				pos2D = Vector2(x, Y)
				px = GetValuePX(pos2D.x - 0.012, ratio)
				TextToDraw = TextToDraw .. " ##PX" .. px .. " " .. tostring(ratio)
				TextToDrawShadow = TextToDrawShadow .. " ##PX" .. px .. " " .. tostring(ratio)
			end

			if not data.IsConnected then
				TextToDraw = TextToDraw .. "##CFFF"
			end
		end
	end
end

local function ToScreen(vector2, w, h)
	return Vector4(vector2.x * w, vector2.y * h)
end

local function ToScreen4(vector4, w, h)
	return Vector4(vector4.x * w, vector4.y * h, vector4.z * w, vector4.w * h)
end

local FontShader = _EngineFuncs[292]([[
	float4 sample = FETCH_B(tx0, TexCoord);
	float4 R = vector0.bgra;
	//R.rgb *= vector1.x;
	R.a = sample.a;
    RETURN(R);

	/*float4 C = FETCH_B(tx0,TexCoord);
	C.a = 8*(1.0-C.g*0.1);
	C.rgb = C.r;
	RETURN(pow(C,1));*/
]])
local QuadShader = _EngineFuncs[292]([[
	float4 R = vector0;
	R.a = 1;
	RETURN(R);
]])
local QuadShaderTransp = _EngineFuncs[292]("\tfloat4 R = vector0;\n\tRETURN(R);\n")
local GunModeWeaponShader = _EngineFuncs[292]([[
//RETURN(float4(TexCoord.xy, 0, 1));
	float2 txc = TexCoord;
	float4 R = FETCH_B(tx0, txc);
	//R.rgb = pow(R.rgb,0.4);
	//R.rgb += (abs(ddx_fine(R.a)) + abs(ddy_fine(R.a)))*0.5;
	//R.rgb = abs(1-length(R.rgb));
	RETURN(R);
]])
local ImageShader = _EngineFuncs[292]([[
	float2 txc = TexCoord;
	float4 R = FETCH_B(tx0, txc);
	RETURN(R);
]])
local SpeakerShader = _EngineFuncs[292]([[
	float2 txc = TexCoord;
	float4 R = FETCH_B(tx0, txc);
	R *= vector0;
	RETURN(R);
]])
local NameDeltaX = -0.025
WSeparatorsFreeForAll = {
	0,
	0.12 + NameDeltaX,
	0.63,
	0.75,
	0.875,
	1
}
WSeparatorsTeamGameMode = {
	0,
	0.52,
	0.63,
	0.75,
	0.875,
	1
}
WSeparatorsKingMode = {
	0,
	0.12 + NameDeltaX,
	0.63,
	0.75,
	0.875,
	1
}
WSeparatorsGunMode = {
	0,
	0.18 + NameDeltaX,
	0.72,
	1
}
WSeparators = WSeparatorsFreeForAll

function GetRankSuffix(Rank)
	local result = "##E"

	if Rank == 1 then
		result = result .. LOC("HUD_First")
	elseif Rank == 2 then
		result = result .. LOC("HUD_Second")
	elseif Rank == 3 then
		result = result .. LOC("HUD_Third")
	else
		result = result .. LOC("HUD_Fourth")
	end

	result = result .. "##E"

	return result
end

function ApplyNewStatsOnScoreboard()
	if IsLockingScoreboard then
		return
	end

	local sortTable = {}

	for playerID, data in pairs(PlayerBlocks) do
		local player = GetPlayer(playerID)

		if player then
			local teamID = GetPlayerTeam(playerID)
			local playerStats = GetPlayerStats(playerID)
			local teamStats = GetTeamStats(teamID)

			if teamID and playerStats then
				local teamMedia = GetTeamMediaByTeam(teamID)
				local frags = GetFrags(playerID)
				local deathTotal = GetDeathTotal(playerID)
				data.Color = teamMedia.ScoreboardColor
				data.Name = player.Name
				data.Kill = playerStats.Kill
				data.Death = playerStats.Death
				data.Suicide = playerStats.Suicide
				data.FriendKill = playerStats.FriendKill
				data.Assist = playerStats.Assist
				data.LastKillTimeStamp = playerStats.LastKillTimeStamp
				data.PlayerID = playerID
				data.Frag = frags
				data.DeathTotal = deathTotal
				data.Ratio = GetKDR(playerID)
				data.Score = teamStats.PlayerScore and teamStats.PlayerScore[playerID] or 0
				data.IsConnected = IsPlayerConnected(playerID)

				table.insert(sortTable, data)
			end
		end
	end

	table.sort(sortTable, IsPlayerBetter)

	RenderingOrder = {}
	PlayerPerformanceRanks = {}
	local c = #sortTable
	local playerRank = 1

	for i = 1, c do
		local tempData = sortTable[i]
		local playerID = tempData.PlayerID
		PlayerPerformanceRanks[playerID] = {
			Rank = playerRank
		}
		playerRank = playerRank + 1
	end

	local drawIndex = 1
	local c2 = #SortedTeamByPerformance

	for j = 1, c2 do
		local teamData = SortedTeamByPerformance[j]
		local teamID = teamData.TeamID

		for i = 1, c do
			local tempData = sortTable[i]
			local playerID = tempData.PlayerID
			local playerteamID = GetPlayerTeam(playerID)

			if playerteamID == teamID then
				local data = PlayerBlocks[playerID]
				data.Rank = TeamGameplayRanks[teamID].Rank
				data.TargetY = GetPlayerBlockY(drawIndex)

				table.insert(RenderingOrder, playerID)

				drawIndex = drawIndex + 1
			end
		end
	end
end

function UpdateScoreboardHeader()
	SCOREBOARD_Frag = LOC("SCOREBOARD_Frag")
	SCOREBOARD_Death = LOC("SCOREBOARD_Death")
	SCOREBOARD_Ratio = LOC("SCOREBOARD_Ratio")
	SCOREBOARD_Assist = LOC("SCOREBOARD_Assist")
	SCOREBOARD_Score = LOC("SCOREBOARD_Score")
	SCOREBOARD_Rank = LOC("SCOREBOARD_Rank")
	NeedToRenderScoreboardHeader = true
end

function DrawRotatedTitle(_text, _centerX, resolution, resolutionH)
	local wantedMat = Matrix() * 1
	wantedMat = _FFILocalFuncs[153](wantedMat, "K", math.pi / 4)
	local size = _FFILocalFuncs[185](_text)
	local scale = _FFILocalFuncs[203]()
	scale.x = math.min(1, 70 / size.z)
	wantedMat = _FFILocalFuncs[120](wantedMat, scale)
	local factor = 1

	if PlayerCount == 6 then
		factor = 1.06
	elseif PlayerCount == 8 then
		factor = 1.09
	end

	wantedMat.T = ToScreen(Vector2(_centerX - 0.04, 0.83 * factor), resolution, resolutionH)
	wantedMat.T.w = 1

	_EngineFuncs[317](wantedMat)
	_FFILocalFuncs[189](Vector4(), Vector4(1, 1, 1, 1), _text, FontShader)
end

local MaxExtent = 1080 * ScoreboardScale

function PrepareDrawName(data, x, y, resolution, resolutionH, pid)
	data.Extent = data.Extent or _FFILocalFuncs[184](ScoreboardFontIndex, data.Name).z
	local ratio = math.min(MaxExtent / data.Extent, 1)
	local scaleW = math.floor(ratio * 100)
	local scaleMarker = scaleW < 100 and "0" or ""
	TextToDraw = TextToDraw .. "##S" .. scaleMarker .. scaleW
	TextToDrawShadow = TextToDrawShadow .. "##S" .. scaleMarker .. scaleW
	local pos2D = Vector2(x, y)
	pos2D.x = math.floor(pos2D.x * ScoreboardWidth)
	TextToDraw = TextToDraw .. " ##PX" .. pos2D.x .. " " .. data.Name
	TextToDrawShadow = TextToDrawShadow .. " ##PX" .. pos2D.x .. " " .. data.Name
	TextToDraw = TextToDraw .. "##SS"
	TextToDrawShadow = TextToDrawShadow .. "##SS"

	if data.SpeakerTextureID == nil then
		local peerID = PID_GetPeerMaster(pid)

		if peerID ~= nil then
			data.SpeakerTextureID = _EngineFuncs[357](MAN_VOIP, "GetSpeakerTexture", peerID)
		end
	end

	if data.SpeakerTextureID then
		local size = Vector2(1, resolution / resolutionH) * 0.065 * 1.2
		y = y - 0.08
		x = x + 0.01
		local quad = Vector4(x, y, x + size.x, y + size.y)
		data.SpeakerCoord = ToScreen4(quad, resolution, resolutionH)
	end
end

function DrawSpeaker(data)
	if data.Extent and data.Name and data.SpeakerTextureID then
		_CScript.S0891183274272391766701500234985703984(0, data.SpeakerTextureID)

		local extent = math.min(MaxExtent, data.Extent)
		local coord = data.SpeakerCoord + Vector4(extent * 0.5 + 2, 0, extent * 0.5 + 2)

		_CScript.S01181055763692645060762502349857(coord, ImageShader)
	end
end

local RefreshCounter = 0
TextToDraw = ""
TextToDrawShadow = ""
TextToDrawOrigin = Vector4()

function RenderScoreboard()
	if not _CScript.S0427097092706268675145110234985703984251(ScoreboardTexture) then
		return
	end

	if ClearScoreboardTexture then
		_FFILocalFuncs[178](ScoreboardTexture)
		_FFILocalFuncs[200](true, false, Vector4(0, 0, 0, 1))

		ClearScoreboardTexture = false

		return
	end

	if not EnableScoreboard then
		return
	end

	RefreshCounter = RefreshCounter + 1

	if RefreshCounter % 2 > 0 then
		return
	end

	_CScript.S018708812555776940187910023498570398(ScoreboardScale, ScoreboardScale)
	_FFILocalFuncs[178](ScoreboardTexture)
	_CScript.S020514617049748632360762023498570398425146()

	local previousFont = _CScript.S017905355350214736570639023498570398425146()

	_FFILocalFuncs[16](ScoreboardTitleFontIndex)
	_FFILocalFuncs[195]()
	_CScript.S089301670716120038480552023498570398(0, Vector4(0, 0, 0, 1))

	if NeedToRenderScoreboardHeader then
		_FFILocalFuncs[200](true, false, Vector4(0, 0, 0, 1))
	else
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, ScoreboardWidth, (1 - ScoreboardPlayerBlockHeightNormalized) * ScoreboardHeight), QuadShader)
	end

	_CScript.S02081439170481309821005802349857039842514(false, true)

	if NeedToRenderScoreboardHeader then
		local playerOffset = 1 - ScoreboardHeaderHeightNormalized * 0.6

		if ScoreboardLayout == SCOREBOARD_LAYOUT_TEAM then
			_FFILocalFuncs[189](ToScreen(Vector2(WSeparators[1] + WSeparators[2] * 0.033, playerOffset), ScoreboardWidth, ScoreboardHeight), Vector4(1, 1, 1, 1), LOC("SCOREBOARD_Player"), FontShader)
			DrawRotatedTitle(SCOREBOARD_Frag, WOffset[2], ScoreboardWidth, ScoreboardHeight)
			DrawRotatedTitle(SCOREBOARD_Death, WOffset[3], ScoreboardWidth, ScoreboardHeight)
			DrawRotatedTitle(SCOREBOARD_Ratio, WOffset[4], ScoreboardWidth, ScoreboardHeight)
			DrawRotatedTitle(SCOREBOARD_Assist, WOffset[5], ScoreboardWidth, ScoreboardHeight)
		elseif ScoreboardLayout == SCOREBOARD_LAYOUT_KING then
			_FFILocalFuncs[189](ToScreen(Vector2(WSeparators[2] + WSeparators[3] * 0.033, playerOffset), ScoreboardWidth, ScoreboardHeight), Vector4(1, 1, 1, 1), LOC("SCOREBOARD_Player"), FontShader)
			DrawRotatedTitle(SCOREBOARD_Score, WOffset[3], ScoreboardWidth, ScoreboardHeight)
			DrawRotatedTitle(SCOREBOARD_Frag, WOffset[4], ScoreboardWidth, ScoreboardHeight)
			DrawRotatedTitle(SCOREBOARD_Death, WOffset[5], ScoreboardWidth, ScoreboardHeight)
		elseif ScoreboardLayout == SCOREBOARD_LAYOUT_GUNMODE then
			_FFILocalFuncs[189](ToScreen(Vector2(WSeparators[2] + WSeparators[3] * 0.02, playerOffset), ScoreboardWidth, ScoreboardHeight), Vector4(1, 1, 1, 1), LOC("SCOREBOARD_Player"), FontShader)
			_FFILocalFuncs[188](ToScreen(Vector2(WOffset[1], playerOffset), ScoreboardWidth, ScoreboardHeight), Vector4(1, 1, 1, 1), LOC("SCOREBOARD_Rank"), FontShader)
			_FFILocalFuncs[188](ToScreen(Vector2(WOffset[3], playerOffset), ScoreboardWidth, ScoreboardHeight), Vector4(1, 1, 1, 1), LOC("SCOREBOARD_Gun"), FontShader)
		else
			_FFILocalFuncs[189](ToScreen(Vector2(WSeparators[2] + WSeparators[3] * 0.02, playerOffset), ScoreboardWidth, ScoreboardHeight), Vector4(1, 1, 1, 1), LOC("SCOREBOARD_Player"), FontShader)
			DrawRotatedTitle(SCOREBOARD_Rank, WOffset[1], ScoreboardWidth, ScoreboardHeight)
			DrawRotatedTitle(SCOREBOARD_Frag, WOffset[3], ScoreboardWidth, ScoreboardHeight)
			DrawRotatedTitle(SCOREBOARD_Death, WOffset[4], ScoreboardWidth, ScoreboardHeight)
			DrawRotatedTitle(SCOREBOARD_Ratio, WOffset[5], ScoreboardWidth, ScoreboardHeight)
		end

		_EngineFuncs[317](Matrix() * 1)

		NeedToRenderScoreboardHeader = false
	end

	_FFILocalFuncs[16](ScoreboardFontIndex)

	local count = #RenderingOrder

	for i = count, 1, -1 do
		local playerID = RenderingOrder[i]
		local data = PlayerBlocks[playerID]

		if data.BackgroundCoord ~= nil then
			_CScript.S089301670716120038480552023498570398(0, data.BackgroundColor or Vector4())
			_CScript.S01181055763692645060762502349857(data.BackgroundCoord, QuadShader)

			if not IsLockingScoreboardSpeakers then
				DrawSpeaker(data)
			end

			if CurrentKing == playerID then
				_CScript.S0891183274272391766701500234985703984(0, KingIcon)
				_CScript.S01181055763692645060762502349857(data.KingCoord, ImageShader)
			end

			if ScoreboardLayout == SCOREBOARD_LAYOUT_GUNMODE then
				if Scoreboard_GunModeMedia1[playerID] ~= nil and Scoreboard_GunModeMedia2[playerID] == nil then
					_CScript.S0891183274272391766701500234985703984(0, Scoreboard_GunModeMedia1[playerID].IconMedia)

					local size = _CScript.S043300792042873622743434023498570(Scoreboard_GunModeMedia1[playerID].IconMedia)
					local scale = Scoreboard_GunModeLayout1[playerID].Scale
					local h = (data.BackgroundCoord.w - data.BackgroundCoord.y) * scale
					local w = h
					local x = WOffset[3] * ScoreboardWidth - w * 0.5
					local y = data.BackgroundCoord.y - (scale - 1) * h * 0.5 + Scoreboard_GunModeLayout1[playerID].OffsetY * size.y

					_CScript.S01181055763692645060762502349857(Vector4(x, y, w + x, h + y), GunModeWeaponShader)
				elseif Scoreboard_GunModeMedia1[playerID] ~= nil and Scoreboard_GunModeMedia2[playerID] ~= nil then
					_CScript.S0891183274272391766701500234985703984(0, Scoreboard_GunModeMedia1[playerID].IconMedia)

					local size = _CScript.S043300792042873622743434023498570(Scoreboard_GunModeMedia1[playerID].IconMedia) * 0.5
					local scale = Scoreboard_GunModeLayout1[playerID].Scale2 * 0.7
					local h = (data.BackgroundCoord.w - data.BackgroundCoord.y) * scale
					local w = h
					local x = (WOffset[3] - 0.078) * ScoreboardWidth - w * 0.5
					local y = data.BackgroundCoord.y - (scale - 1) * h * 0.5 + Scoreboard_GunModeLayout1[playerID].OffsetY2 * size.y

					_CScript.S01181055763692645060762502349857(Vector4(x, y, w + x, h + y), GunModeWeaponShader)
					_CScript.S0891183274272391766701500234985703984(0, Scoreboard_GunModeMedia2[playerID].IconMedia)

					scale = Scoreboard_GunModeLayout2[playerID].Scale2 * 0.7
					h = (data.BackgroundCoord.w - data.BackgroundCoord.y) * scale
					w = h
					x = (WOffset[3] + 0.062) * ScoreboardWidth - w * 0.5
					y = data.BackgroundCoord.y - (scale - 1) * h * 0.5 + Scoreboard_GunModeLayout2[playerID].OffsetY2 * size.y

					_CScript.S01181055763692645060762502349857(Vector4(x, y, w + x, h + y), GunModeWeaponShader)
				end
			end
		end
	end

	if TextToDraw then
		_FFILocalFuncs[188](Vector4(2, -2, 0, 0), Vector4(0, 0, 0, 1), TextToDrawShadow, FontShader)
		_FFILocalFuncs[188](Vector4(), Vector4(1, 1, 1, 1), TextToDraw, FontShader)
	end

	_CScript.S02081439170481309821005802349857039842514(false, false)
	_CScript.S018708812555776940187910023498570398(1, 1)
	_FFILocalFuncs[16](previousFont)
end

function GetPlayerBlocksSortedByRender()
	local result = {}

	for _, v in pairs(RenderingOrder) do
		local data = PlayerBlocks[v]

		table.insert(result, data)
	end

	return result
end

function GetScoreboardTexture()
	return ScoreboardTexture
end

function UpdateGameStats()
	UpdateScoreboard()
end
