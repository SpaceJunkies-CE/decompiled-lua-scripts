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
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_BIGBIT.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")

local MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
local MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local WORLD_AI = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
local MAN_PROGRESSION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local DefaultLvlInfo = {
	RequiredXP = 999999999
}
local LocalPlayerLvlInfos = {
	Coins = 0,
	XP = 0,
	LootBox = 0,
	Lvl = 1,
	LvlInfo = DefaultLvlInfo
}
local LvlInfos = {}
local ChallengesList = {}
local ChallengesValues = {}
local ChallengesCompletions = {}
local OnChallengesUpdateCallbacks = {}
local LocalPlayerID, IsRewardUpdated, IsSaveReady = nil
local TmpCoins = {}
local TotalTmpCoins = 0
local ServerCoinsCount = 0
local TrophyBlackWeapons_NeededEquipmentSkinsIds = {
	4,
	11,
	18,
	25,
	32,
	39,
	46
}
local TrophyGoldenSunblaster_NeededEquipmentSkinsId = 6
local TrophyCharacterSkins_NeededCharacterMeshesIds = {
	1,
	2,
	3,
	4,
	5,
	6,
	7,
	8,
	10,
	11,
	12,
	14,
	15,
	16,
	17
}
local TrophyReachedLevel_NeededLevel = 50

function LogOutD(...)
	_EngineFuncs[347](1, "##C099[MAN_PROGRESSION]##C999 ", ...)
end

function InitAI()
	this = {
		NetName = "MAN_PROGRESSION"
	}

	InitNetworkSimple()
	InitRewards()

	LocalPlayerID = PID_GetRealLocalPlayerID()
	NetProxy = NetProxy or {}
	NetProxy.LevelByPlayers = NetProxy.LevelByPlayers or {}

	_EngineFuncs[377](267, "OnPlayerRegistred")
	_EngineFuncs[377](268, "OnPlayerUnregistred")
	_EngineFuncs[98](OnDateTimeInfo)
	_EngineFuncs[153](OnPlayerLvlInfos)
	_EngineFuncs[135](OnCoinChange)

	if false then
		_EngineFuncs[149](OnGetChallenges)
		_EngineFuncs[147](OnChallengeCompleted)
		_EngineFuncs[145](OnChallengeUpdated)

		if not _CScript.S06701413753424859944311602349857039() then
			_EngineFuncs[377](246, "OnPlayerKill")
		end
	end

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[353](WORLD_AI, 36, LocalPlayerLvlInfos)
	_EngineFuncs[356](MAN_DATABASES, "RegisterOnDatabasesUpdatedCallback", _CScript.S03770792633994897650922102349857039842514(), "OnDatabasesUpdated")
end

function UpdateAI()
	UpdateCoinsCount()
	RequestLevelInfosIfNeeded()
end

function AreDatasReadyForArmory()
	local areDatasReadyForArmory = IsRewardUpdated and IsSaveReady and LocalPlayerLvlInfos.LvlInfo ~= DefaultLvlInfo

	if not areDatasReadyForArmory then
		if not FailTimestamp then
			FailTimestamp = _CScript.S09231836102136961342571202349857039()
		elseif _CScript.S09231836102136961342571202349857039() - FailTimestamp > 30000 then
			local log = string.format("AreDatasReadyForArmory false, IsRewardUpdated %s, IsSaveReady %s, LvlInfoOK %s, IsDatabasesUpdated %s", IsRewardUpdated and "true" or "false", IsSaveReady and "true" or "false", LocalPlayerLvlInfos.LvlInfo ~= DefaultLvlInfo and "true" or "false", IsDatabasesUpdate and "true" or "false")

			_EngineFuncs[349]("##C099[MAN_PROGRESSION]##C999", log)
			_CScript.S0703137862263447063331160234985703984251("Armory error", log)

			FailTimestamp = _CScript.S09231836102136961342571202349857039()
		end
	else
		FailTimestamp = nil
	end

	return areDatasReadyForArmory
end

local DateTimeInfo = nil

function OnDateTimeInfo(err, result)
	LogOutD("OnDateTimeInfo", err, result)

	if err or result == nil then
		return
	end

	DateTimeInfo = result.dateTimeInfo
	DateTimeInfo.LocalTimestamp = _CScript.S09231836102136961342571202349857039() * 0.001

	ProcessChallengeLocalTimes()
end

function GetServerTimeSeconds()
	if DateTimeInfo then
		return DateTimeInfo.nowUnix + _CScript.S09231836102136961342571202349857039() * 0.001 - DateTimeInfo.LocalTimestamp
	end

	return nil
end

function SetLevelForPlayerID(playerID, lvl, fromNet)
	if not fromNet then
		_EngineFuncs[156](-1, this.NetID, "SetLevelForPlayerID", playerID, lvl, true)
	end

	local index = nil

	for k, v in ipairs(NetProxy.LevelByPlayers) do
		if v.PlayerID == playerID then
			index = k

			break
		end
	end

	if index then
		NetProxy.LevelByPlayers[index].Lvl = lvl
	else
		table.insert(NetProxy.LevelByPlayers, {
			PlayerID = playerID,
			Lvl = lvl
		})
	end
end

function GetLevelByPlayers()
	return NetProxy.LevelByPlayers
end

function GetLevelByPlayerID(playerID)
	for k, v in ipairs(NetProxy.LevelByPlayers) do
		if v.PlayerID == playerID then
			return v.Lvl
		end
	end

	return nil
end

function OnPlayerRegistred(playerID)
	if playerID == PID_GetRealLocalPlayerID() then
		LocalPlayerID = PID_GetRealLocalPlayerID()

		SetLevelForPlayerID(LocalPlayerID, LocalPlayerLvlInfos.Lvl)
	end
end

function OnPlayerUnregistred(playerID)
	for k, v in ipairs(NetProxy.LevelByPlayers) do
		if v.PlayerID == playerID then
			table.remove(NetProxy.LevelByPlayers, k)

			break
		end
	end
end

function RequestLevelInfosIfNeeded()
	if NeedToRequestLevelInfosIfNeeded then
		local maxLevelInfos, minLevelInfos = nil

		for k, _ in pairs(LvlInfos) do
			if not maxLevelInfos or maxLevelInfos < k then
				maxLevelInfos = k
			end

			if not minLevelInfos or k < minLevelInfos then
				minLevelInfos = k
			end
		end

		if not maxLevelInfos or not minLevelInfos or maxLevelInfos - LocalPlayerLvlInfos.Lvl < 3 or minLevelInfos > 1 and LocalPlayerLvlInfos.Lvl - minLevelInfos < 3 then
			local min = math.max(LocalPlayerLvlInfos.Lvl - 3, 1)
			local max = LocalPlayerLvlInfos.Lvl + 3

			LogOutD("ONLINE_GetLevelInfos", min, max)
			_EngineFuncs[150](OnLevelInfos, min, max)
		end

		NeedToRequestLevelInfosIfNeeded = nil
	end
end

function OnLevelInfos(err, result)
	LogOutD("OnLevelInfos", err, result)

	if err or result == nil then
		if err then
			_CScript.S0703137862263447063331160234985703984251("OnLevelInfos error", _EngineFuncs[368](err))
		else
			_CScript.S0703137862263447063331160234985703984251("OnLevelInfos error", "no result")
		end

		return
	end

	LvlInfos = result.LevelInfos
	LocalPlayerLvlInfos.LvlInfo = LvlInfos[LocalPlayerLvlInfos.Lvl] or DefaultLvlInfo

	_EngineFuncs[387](289, LocalPlayerLvlInfos)
	_EngineFuncs[353](WORLD_AI, 36, LocalPlayerLvlInfos)

	NeedToRequestLevelInfosIfNeeded = true
end

function OnPlayerLvlInfos(err, result)
	LogOutD("OnPlayerLvlInfos", err, result)

	if err or result == nil then
		return
	end

	LocalPlayerLvlInfos.Lvl = result.Lvl
	LocalPlayerLvlInfos.XP = result.XP
	LocalPlayerLvlInfos.LootBox = result.LootBox
	LocalPlayerLvlInfos.LvlInfo = LvlInfos[result.Lvl] or DefaultLvlInfo

	_EngineFuncs[387](289, LocalPlayerLvlInfos)
	_EngineFuncs[353](WORLD_AI, 36, LocalPlayerLvlInfos)
	SetLevelForPlayerID(LocalPlayerID, LocalPlayerLvlInfos.Lvl)

	if not IsPlayerLvlInfosReceived then
		CheckReachedLevelTrophy()

		IsPlayerLvlInfosReceived = true
	end

	NeedToRequestLevelInfosIfNeeded = true
end

function OnCoinChange(err, result)
	LogOutD("OnCoinChange", _CScript.S09170199977691478543139802349857039842(), err, result)

	if err or result.coins == nil then
		return
	end

	ServerCoinsCount = result.coins
	IsCoinsCountDirty = 2
end

function AddTmpCoins(coinsCount, sourceLuaMediaIndex)
	ChangeTmpCoins(coinsCount, sourceLuaMediaIndex)
end

function RemoveTmpCoins(coinsCount, sourceLuaMediaIndex)
	ChangeTmpCoins(-coinsCount, sourceLuaMediaIndex)
end

function ChangeTmpCoins(coinsCount, sourceLuaMediaIndex)
	if coinsCount ~= 0 then
		if TmpCoins[sourceLuaMediaIndex] then
			local newCoinsCount = TmpCoins[sourceLuaMediaIndex] + coinsCount

			if newCoinsCount ~= 0 then
				TmpCoins[sourceLuaMediaIndex] = newCoinsCount
			else
				TmpCoins[sourceLuaMediaIndex] = nil

				if sourceLuaMediaIndex ~= _CScript.S03770792633994897650922102349857039842514() then
					_EngineFuncs[356](WORLD_AI, "WORLD_AI_UnregisterOnLuaDestroy", sourceLuaMediaIndex, "RemoveTmpCoinsFromSourceLua")
				end
			end
		else
			TmpCoins[sourceLuaMediaIndex] = coinsCount

			if sourceLuaMediaIndex ~= _CScript.S03770792633994897650922102349857039842514() then
				_EngineFuncs[356](WORLD_AI, "WORLD_AI_OnLuaDestroy", sourceLuaMediaIndex, "RemoveTmpCoinsFromSourceLua", sourceLuaMediaIndex, true)
			end
		end

		TotalTmpCoins = TotalTmpCoins + coinsCount
		IsCoinsCountDirty = 2
	end
end

function RemoveTmpCoinsFromSourceLua(sourceLuaMediaIndex, fromDestroy)
	if TmpCoins[sourceLuaMediaIndex] then
		TotalTmpCoins = TotalTmpCoins - TmpCoins[sourceLuaMediaIndex]
		TmpCoins[sourceLuaMediaIndex] = nil
		IsCoinsCountDirty = 2

		if not fromDestroy then
			_EngineFuncs[356](WORLD_AI, "WORLD_AI_UnregisterOnLuaDestroy", sourceLuaMediaIndex, "RemoveTmpCoinsFromSourceLua")
		end
	end
end

function UpdateCoinsCount()
	if IsCoinsCountDirty then
		IsCoinsCountDirty = IsCoinsCountDirty - 1

		if IsCoinsCountDirty == 0 then
			local newCoinsCount = ServerCoinsCount + TotalTmpCoins

			if newCoinsCount ~= LocalPlayerLvlInfos.Coins then
				LocalPlayerLvlInfos.Coins = newCoinsCount

				_EngineFuncs[387](289, LocalPlayerLvlInfos)
				_EngineFuncs[353](WORLD_AI, 36, LocalPlayerLvlInfos)
			end

			IsCoinsCountDirty = nil
		end
	end
end

function GetLocalPlayerLvlInfos(addedXp)
	if not addedXp then
		return LocalPlayerLvlInfos
	end

	local playerInfos = {
		Lvl = LocalPlayerLvlInfos.Lvl,
		XP = LocalPlayerLvlInfos.XP,
		LvlInfo = LocalPlayerLvlInfos.LvlInfo,
		LootBox = LocalPlayerLvlInfos.LootBox,
		Coins = LocalPlayerLvlInfos.Coins
	}

	if addedXp < 0 then
		RemovePlayerInfosXP(playerInfos, -addedXp)
	else
		AddPlayerInfosXP(playerInfos, addedXp)
	end

	return playerInfos
end

function GetLocalPlayerLootBoxCount()
	return LocalPlayerLvlInfos.LootBox
end

function GetLocalPlayerCoinsCount()
	return LocalPlayerLvlInfos.Coins
end

function GetNextLvlInfos(firstNextLevel, xpToAdd)
	local nextLvlInfos = {}
	local i = firstNextLevel

	while LvlInfos[i] and xpToAdd > 0 do
		table.insert(nextLvlInfos, LvlInfos[i])

		xpToAdd = xpToAdd - LvlInfos[i].RequiredXP
		i = i + 1
	end

	table.insert(nextLvlInfos, DefaultLvlInfo)

	return nextLvlInfos
end

function AddPlayerInfosXP(playerInfos, xp)
	local remainingXP = xp

	while remainingXP > 0 and playerInfos.LvlInfo do
		if playerInfos.XP + remainingXP < playerInfos.LvlInfo.RequiredXP then
			playerInfos.XP = playerInfos.XP + remainingXP
			remainingXP = 0
		else
			if playerInfos.LvlInfo.Reward then
				if playerInfos.LvlInfo.Reward.LootBox then
					playerInfos.LootBox = playerInfos.LootBox + playerInfos.LvlInfo.Reward.LootBox
				end

				if playerInfos.LvlInfo.Reward.Coins then
					playerInfos.Coins = playerInfos.Coins + playerInfos.LvlInfo.Reward.Coins
				end
			end

			remainingXP = remainingXP - (playerInfos.LvlInfo.RequiredXP - playerInfos.XP)
			playerInfos.XP = 0
			playerInfos.Lvl = playerInfos.Lvl + 1
			playerInfos.LvlInfo = LvlInfos[playerInfos.Lvl] or DefaultLvlInfo
		end
	end
end

function RemovePlayerInfosXP(playerInfos, xp)
	playerInfos.XP = playerInfos.XP - xp

	while playerInfos.XP < 0 and playerInfos.Lvl > 1 do
		local lvl = playerInfos.Lvl - 1
		local lvlInfo = LvlInfos[lvl] or DefaultLvlInfo
		playerInfos.Lvl = lvl
		playerInfos.LvlInfo = lvlInfo
		playerInfos.XP = playerInfos.XP + lvlInfo.RequiredXP

		if lvlInfo.Reward then
			if lvlInfo.Reward.LootBox then
				playerInfos.LootBox = playerInfos.LootBox - lvlInfo.Reward.LootBox
			end

			if lvlInfo.Reward.Coins then
				playerInfos.Coins = playerInfos.Coins - lvlInfo.Reward.Coins
			end
		end
	end
end

function OnGetChallenges(err, result)
	LogOutD("OnGetChallenges", err, result)

	if err or result == nil or result.challenges == nil then
		return
	end

	ChallengesList = result.challenges

	for k, v in pairs(ChallengesList) do
		local challengeValue = ChallengesValues[k]
		v.Value = challengeValue and challengeValue.Value or 0
	end

	for k, v in pairs(ChallengesList) do
		local challengeCompletion = ChallengesCompletions[k]

		if challengeCompletion then
			v.Completed = true
			v.RitualDone = challengeCompletion.ritualDone
		end
	end

	ProcessChallengeLocalTimes()
	CallOnChallengesUpdatedCallbacks()
end

function OnPlayerKill(killInfos)
	if killInfos.KillerID ~= LocalPlayerID then
		return
	end

	_EngineFuncs[144](killInfos.WeaponID, killInfos.IsHeadshot or false, killInfos.KillerTeamID, killInfos.KilledTeamID)
end

function OnChallengeUpdated(err, result)
	LogOutD("OnChallengeUpdated", err, result)

	if err or result == nil or result.challenges == nil then
		return
	end

	ChallengesValues = result.challenges

	for k, v in pairs(ChallengesList) do
		local challengeValue = ChallengesValues[k]
		v.Value = challengeValue and challengeValue.Value or 0
	end

	CallOnChallengesUpdatedCallbacks()
end

function OnChallengeCompleted(err, result)
	LogOutD("OnChallengeCompleted", err, result)

	if err or result == nil or result.challenges == nil then
		return
	end

	ChallengesCompletions = result.challenges

	for k, v in pairs(ChallengesList) do
		local challengeCompletion = ChallengesCompletions[k]

		if challengeCompletion then
			v.Completed = true
			v.RitualDone = challengeCompletion.ritualDone
		end
	end

	CallOnChallengesUpdatedCallbacks()
end

function ProcessChallengeLocalTimes()
	local serverTime = GetServerTimeSeconds()
	local localTime = _CScript.S09231836102136961342571202349857039() * 0.001

	if serverTime then
		for k, v in pairs(ChallengesList) do
			if v.startDateUnix then
				v.StartDateLocal = localTime + v.startDateUnix - serverTime
			end

			if v.endDateUnix then
				v.EndDateLocal = localTime + v.endDateUnix - serverTime
			end
		end
	end
end

function GetPendingCompletedChallengesToReward()
	local pendingChallengesToReward = {}

	for k, v in pairs(ChallengesList) do
		if v.Completed and not v.RitualDone then
			pendingChallengesToReward[k] = v
		end
	end

	return pendingChallengesToReward
end

function ClearPendingCompletedChallengesToReward()
	local pendingChallengesToReward = {}

	for k, v in pairs(ChallengesList) do
		if v.Completed and not v.RitualDone then
			table.insert(pendingChallengesToReward, k)
		end
	end

	if #pendingChallengesToReward > 0 then
		_EngineFuncs[146](OnChallengeRitual, pendingChallengesToReward)
		LogOutD("ONLINE_ChallengeRitual", pendingChallengesToReward)
	end
end

function HasPendingCompletedChallengesToReward()
	for k, v in pairs(ChallengesList) do
		if v.Completed and not v.RitualDone then
			return true
		end
	end

	return false
end

function OnChallengeRitual(err, result)
	LogOutD("OnChallengeRitual", err, result)

	if err or result == nil then
		return
	end
end

function GetChallenges()
	return ChallengesList
end

function RegisterOnChallengesUpdatedCallback(lua, functionName)
	OnChallengesUpdateCallbacks[lua] = functionName

	_EngineFuncs[356](lua, functionName, ChallengesList)
end

function UnregisterOnChallengesUpdatedCallback(lua)
	OnChallengesUpdateCallbacks[lua] = nil
end

function CallOnChallengesUpdatedCallbacks()
	for k, v in pairs(OnChallengesUpdateCallbacks) do
		_EngineFuncs[356](k, v, ChallengesList)
	end
end

local RewardInfosByRewardType = {}
local AllRewardsCheat = nil

function InitRewards()
	RewardInfosByRewardType.CardIcons = {
		DbRewardIDs = {},
		UnlockBits = {},
		SeenBits = {}
	}
	RewardInfosByRewardType.CardBackgrounds = {
		DbRewardIDs = {},
		UnlockBits = {},
		SeenBits = {}
	}
	RewardInfosByRewardType.Plugs = {
		DbRewardIDs = {},
		UnlockBits = {},
		SeenBits = {}
	}
	RewardInfosByRewardType.Skins = {
		DbRewardIDs = {},
		UnlockBits = {},
		SeenBits = {}
	}
	RewardInfosByRewardType.EquipmentSkins = {
		DbRewardIDs = {},
		UnlockBits = {},
		SeenBits = {}
	}
	RewardInfosByRewardType.CharacterMeshes = {
		DbRewardIDs = {},
		UnlockBits = {},
		SeenBits = {}
	}
	AllRewardsCheat = false
end

function OnDatabasesUpdated(areDatabasesUpdatedFromServer)
	if not areDatabasesUpdatedFromServer then
		return
	end

	IsDatabasesUpdate = true

	for k, v in pairs(RewardInfosByRewardType) do
		v.DbRewardIDs = _EngineFuncs[357](MAN_DATABASES, "GetDbElements", k, true)
	end

	_EngineFuncs[126](OnRewardUpdate)

	if _EngineFuncs[357](MAN_SAVE, "IsSaveReady") then
		OnSaveReady()
	else
		_EngineFuncs[377](265, "OnSaveReady")
	end
end

function OnRewardUpdate(err, reward)
	LogOutD("OnRewardUpdate", err, reward)

	if err or reward == nil then
		if err then
			_CScript.S0703137862263447063331160234985703984251("OnRewardUpdate error", _EngineFuncs[368](err))
		else
			_CScript.S0703137862263447063331160234985703984251("OnRewardUpdate error", "no result")
		end

		return
	end

	for k, v in pairs(RewardInfosByRewardType) do
		v.UnlockBits = reward[k] or {}
	end

	if not IsRewardUpdated then
		IsRewardUpdated = true

		SetSeenDefaultRewards()
	end

	CheckUnlockTrophies()
end

function OnSaveReady()
	if not IsSaveReady then
		IsSaveReady = true

		SetDefaultLoadout()
		SetSeenDefaultRewards()
	end

	for rewardType, rewardInfo in pairs(RewardInfosByRewardType) do
		rewardInfo.SeenBits = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "RewardSeen" .. rewardType) or {}
	end
end

function CheckReachedLevelTrophy()
	if TrophyReachedLevel_NeededLevel <= LocalPlayerLvlInfos.Lvl then
		LogOutD("Valid trophy reached level")
		TRP_ValidTrophy(31)
	end
end

function CheckUnlockTrophies()
	local unlockedEquipmentSkins = GetUnlockedRewards("EquipmentSkins")

	if table.contains(unlockedEquipmentSkins, TrophyGoldenSunblaster_NeededEquipmentSkinsId) then
		LogOutD("Valid trophy golden sunblaster")
		TRP_ValidTrophy(12)
	end

	local areAllBlackWeaponsUnlocked = true

	for _, v in ipairs(TrophyBlackWeapons_NeededEquipmentSkinsIds) do
		if not table.contains(unlockedEquipmentSkins, v) then
			areAllBlackWeaponsUnlocked = false

			break
		end
	end

	if areAllBlackWeaponsUnlocked then
		LogOutD("Valid trophy black weapons")
		TRP_ValidTrophy(11)
	end

	local unlockedCharacterMeshes = GetUnlockedRewards("CharacterMeshes")
	local areAllCharacterMeshesUnlocked = true

	for _, v in ipairs(TrophyCharacterSkins_NeededCharacterMeshesIds) do
		if not table.contains(unlockedCharacterMeshes, v) then
			areAllCharacterMeshesUnlocked = false

			break
		end
	end

	if areAllCharacterMeshesUnlocked then
		LogOutD("Valid trophy character skins")
		TRP_ValidTrophy(13)
	end
end

function SetSeenDefaultRewards()
	if IsSaveReady and IsRewardUpdated then
		for rewardType, rewardInfo in pairs(RewardInfosByRewardType) do
			if _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "RewardSeen" .. rewardType) == nil then
				SetSeenAll(rewardType)
			end

			local unlockBits = rewardInfo.UnlockBits
			local seenBits = rewardInfo.SeenBits
			local newbb = BIGBIT_And(seenBits, unlockBits)

			if not BIGBIT_AreSame(newbb, seenBits) then
				_EngineFuncs[351]("Seen flags modified, that's an error unless you've modifier manually your savegame or profile cleared")

				rewardInfo.SeenBits = newbb

				_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "RewardSeen" .. rewardType, rewardInfo.SeenBits)
			end
		end
	end
end

function SetDefaultLoadout()
	local loadout = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "Loadout")

	if not loadout then
		if _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "LeftHanded") then
			loadout = {
				RightGadgetEquipmentID = 9,
				LeftGadgetEquipmentID = 8
			}
		else
			loadout = {
				RightGadgetEquipmentID = 8,
				LeftGadgetEquipmentID = 9
			}
		end

		_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "Loadout", loadout)
	end

	LogOutD("Loadout", loadout)
end

function HasRewardInfosUnseenReward(rewardInfos)
	local unlockBits = rewardInfos.UnlockBits
	local seenBits = rewardInfos.SeenBits
	local newbb = BIGBIT_And(seenBits, unlockBits)

	if not BIGBIT_AreSame(unlockBits, newbb) then
		return true
	end

	return false
end

function HasUnseenRewardOfType(rewardType)
	local rewardInfos = RewardInfosByRewardType[rewardType]

	if HasRewardInfosUnseenReward(rewardInfos) then
		return true
	end

	return false
end

function GetUnseenRewardsOfType(rewardType)
	local result = {}
	local rewardInfos = RewardInfosByRewardType[rewardType]

	if HasRewardInfosUnseenReward(rewardInfos) then
		local rewardInfos = RewardInfosByRewardType[rewardType]

		if rewardInfos then
			local seenBits = rewardInfos.SeenBits
			local unlockBits = rewardInfos.UnlockBits
			local dbRewardIDs = rewardInfos.DbRewardIDs

			if seenBits then
				for _, v in pairs(dbRewardIDs) do
					if BIGBIT_IsPresent(unlockBits, v - 1) and not BIGBIT_IsPresent(seenBits, v - 1) then
						table.insert(result, v)
					end
				end
			end
		end
	end

	return result
end

function HasUnseenReward(rewardTypesList)
	if rewardTypesList then
		for _, rewardType in pairs(rewardTypesList) do
			if HasUnseenRewardOfType(rewardType) then
				return true
			end
		end

		return false
	end

	for rewardType, rewardInfos in pairs(RewardInfosByRewardType) do
		if HasUnseenRewardOfType(rewardType) then
			return true
		end
	end

	return false
end

function GetUnlockedRewards(rewardType)
	local unlockedList = {}
	local lockedList = {}
	local unseenList = {}
	local rewardInfos = RewardInfosByRewardType[rewardType]

	if rewardInfos then
		local allRewards = AllRewardsCheat or rewardInfos.AllRewards
		local unlockBits = rewardInfos.UnlockBits
		local seenBits = rewardInfos.SeenBits
		local dbRewardIDs = rewardInfos.DbRewardIDs

		if unlockBits then
			for _, v in pairs(dbRewardIDs) do
				if BIGBIT_IsPresent(unlockBits, v - 1) or allRewards then
					table.insert(unlockedList, v)

					if not BIGBIT_IsPresent(seenBits, v - 1) then
						table.insert(unseenList, v)
					end
				else
					table.insert(lockedList, v)
				end
			end
		end
	end

	return unlockedList, lockedList, unseenList
end

function IsRewardUnlocked(rewardType, rewardID)
	local rewardInfos = RewardInfosByRewardType[rewardType]

	if rewardInfos then
		local allRewards = AllRewardsCheat or rewardInfos.AllRewards

		return BIGBIT_IsPresent(rewardInfos.UnlockBits, rewardID - 1) or allRewards
	end

	return false
end

function SetSeenReward(rewardType, rewardID)
	local rewardInfos = RewardInfosByRewardType[rewardType]

	if BIGBIT_IsPresent(rewardInfos.UnlockBits, rewardID - 1) and not BIGBIT_IsPresent(rewardInfos.SeenBits, rewardID - 1) then
		BIGBIT_Set(rewardInfos.SeenBits, rewardID - 1, true)
		_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "RewardSeen" .. rewardType, rewardInfos.SeenBits)
		_EngineFuncs[387](293, rewardType, rewardID)
	end
end

function SetSeenAll(rewardType, rewardIDs)
	local rewardInfos = RewardInfosByRewardType[rewardType]
	local unlockBits = rewardInfos.UnlockBits

	if unlockBits then
		if rewardIDs then
			for _, v in ipairs(rewardIDs) do
				if BIGBIT_IsPresent(unlockBits, v - 1) and not BIGBIT_IsPresent(rewardInfos.SeenBits, v - 1) then
					BIGBIT_Set(rewardInfos.SeenBits, v - 1, true)
					_EngineFuncs[387](293, rewardType, v)
				end
			end
		else
			rewardInfos.SeenBits = BIGBIT_Copy(unlockBits)

			_EngineFuncs[387](293, rewardType)
		end

		_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "RewardSeen" .. rewardType, rewardInfos.SeenBits)
	end
end

function BuyReward(rewardType, rewardID)
	local shopInfo = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", rewardType, rewardID, "ShopInfo")
	local price = shopInfo and shopInfo.Price or 0

	RemoveTmpCoins(price, _CScript.S03770792633994897650922102349857039842514())
	_EngineFuncs[96](rewardType, rewardID, function (err, result)
		TRACK_SendTag("item.purchase", {
			itemId = rewardID,
			itemType = rewardType,
			price = price,
			nbcoins = LocalPlayerLvlInfos.Coins,
			lvl = LocalPlayerLvlInfos.Lvl
		})
		_EngineFuncs[349]("ONLINE_BuyGoody", err, result)
		AddTmpCoins(price, _CScript.S03770792633994897650922102349857039842514())

		if result then
			SetSeenReward(result.goodyType, result.goodyId)
			_EngineFuncs[387](292, result.goodyType, result.goodyId)
		end
	end)
end
