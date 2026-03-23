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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
dofile(".\\LUA\\TOOLS.LUA")

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")

function LogOutD(...)
	_EngineFuncs[347]("##C339[MAN_SPAWN]##C999", MasterString, ...)
end

local fakePlayers = false

local function SpawnOnNewPlayer(peer, spawnParams, spectator)
	LogOutD("I send the new peer ", peer, " spawns")

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		if spectator then
			LogOutD("Peer ", peer, " is a specator, spawn abort")
		else
			SpawnMasterRequest(PID_GetRealPlayerIDFromPeer(peer), spawnParams)
		end
	end

	local allPlayer = PID_GetMasterPlayersMatrix()

	LogOutD(allPlayer)

	for pid, _ in pairs(allPlayer) do
		local playerlua = PlayerSpawned[pid] and PlayerSpawned[pid].Lua

		LogOutD(pid, PlayerSpawned[pid], playerlua)

		if playerlua ~= nil then
			SpawnReplicaRequest(pid, playerlua, peer, PlayerSpawned[pid].SpawnParams)
		end
	end
end

function OnSomeoneLoaded(peer, spawnParams, mapID, spectator)
	LogOutD("Someone (", peer, ") loaded World:", mapID)

	if mapID == CurrentWorldID then
		if MainSpawnDone then
			SpawnOnNewPlayer(peer, spawnParams, spectator)
		else
			LogOutD("Too early, adding to pending spawn " .. peer)

			spawnParams.IsSpectator = spectator
			PendingSpawn[peer] = spawnParams
		end
	else
		LogOutD("##C939 My currentworld was ", CurrentWorldID, " I ignored this message")
	end
end

function OnLoadWorld(params, name, mapID)
	LogOutD("Loading map ", mapID)

	CurrentWorldID = mapID
	AskedHost = nil
end

function OnChangeMaster(id, oldMaster, newMaster)
	MasterString = " "

	if newMaster ~= -1 then
		if newMaster == _CScript.S06470345929670131697729902349857039842() then
			MasterString = "*"
		end

		LogOutD("OnChangeMaster", oldMaster, newMaster)

		if AskedHost and AskedHost ~= _CScript.S064917547925152843603234023498570398425(this.NetID) then
			OnMapLoaded(LastMap)
		end
	end
end

function OnPlayerRegistred(pid)
	if PID_IsMaster(pid) and not PID_IsRealLocalPlayer(pid) and PID_GetPeerMaster(pid) == _CScript.S06470345929670131697729902349857039842() then
		SpawnRequestFake(pid)
	end
end

function OnMapLoaded(mapID)
	LogOutD("Map Loaded", mapID)

	if _CScript.S06470345929670131697729902349857039842() == -1 then
		LogOutD("Aborted, I am joining")

		return
	end

	local loadout = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "Loadout")
	local spawnParams = {
		Loadout = loadout
	}
	IsSpectator = _CScript.S06701413753424859944311602349857039()

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		LogOutD("I am master, and all is ready to spawn")

		if not IsSpectator then
			SpawnRequest(PID_GetRealLocalPlayerID(), spawnParams)
		end
	end

	if BotShouldSpawn then
		BotShouldSpawn = false
		local nbBot = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "VersusAIBotsNumber")

		if nbBot then
			for i = 1, nbBot do
				OnSpawnBot()
			end
		end
	elseif not fakePlayers then
		local players = _EngineFuncs[357](MAN_PLAYER_SLOT, "GetPlayers")

		for pid, player in pairs(players) do
			if player.IsBot and player.Peer == _CScript.S06470345929670131697729902349857039842() then
				SpawnRequestFake(pid)
			end
		end
	end

	MainSpawnDone = true

	_EngineFuncs[156](-1, this.NetID, "OnSomeoneLoaded", _CScript.S06470345929670131697729902349857039842(), spawnParams, CurrentWorldID, IsSpectator)

	AskedHost = _CScript.S064917547925152843603234023498570398425(this.NetID)
	LastMap = mapID

	for peer, playerSpawnParams in pairs(PendingSpawn) do
		SpawnOnNewPlayer(peer, playerSpawnParams, playerSpawnParams.IsSpectator)
	end

	PendingSpawn = {}

	_EngineFuncs[377](100, "UpdateAI")
end

function SpawnRequest(playerID, spawnParams)
	if playerID and playerID >= 0 then
		local teamID = GetPlayerTeam(playerID)

		LogOutD(string.format("Creating spawn request for player %s, team %s", playerID, teamID))

		local mat = GetSpawnMatrix(playerID, teamID, false, true)

		AddPlayerToSpawn(playerID, mat, teamID, spawnParams)
	else
		LogOutD(string.format("Won't create player %s", playerID))
	end
end

function SpawnMasterRequest(playerID, spawnParams)
	local teamID = GetPlayerTeam(playerID)

	LogOutD(string.format("Creating master spawn request for player %s, team %s", playerID, teamID))

	local mat = GetSpawnMatrix(playerID, teamID, false, true)

	_EngineFuncs[156](PID_GetPeerMaster(playerID), this.NetID, "AddPlayerToSpawn", playerID, mat, teamID, spawnParams)
end

function SpawnReplicaRequest(playerID, lua, peerIDToNotify, spawnParams)
	local teamID = GetPlayerTeam(playerID)
	local netProxyInit = _EngineFuncs[357](lua, "NetProxy")

	LogOutD(string.format("Sending replica request of player %s to peer %s", playerID, peerIDToNotify))
	_EngineFuncs[156](peerIDToNotify, this.NetID, "AddPlayerToSpawn", playerID, netProxyInit.Matrix, teamID, spawnParams, netProxyInit)
end

function SpawnRequestFake(playerID, spawnParams)
	local botLevel = tonumber(_EngineFuncs[443]("botlvl")) or _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "VersusAILevel") or 3
	local botProfile = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "BotsProfiles", botLevel)
	spawnParams = spawnParams or {
		PlayerName = "FakePlayer",
		IsBot = true,
		Loadout = {
			CharacterTeamMediaMeshID = _CScript.S037914944699461331861121023498570(15)
		}
	}

	MergeValues(spawnParams, botProfile)

	spawnParams.PlayerName = spawnParams.PlayerName .. playerID
	local teamID = GetPlayerTeam(playerID)
	local mat = GetSpawnMatrix(playerID, teamID, true, true)
	local netProxyInit = {
		EquipmentCount = 0,
		Matrix = mat,
		HandMatrix = {
			_FFILocalFuncs[146](Vector4(-20, -60, -30, 0), Vector4(0, -math.pi / 2, 0)),
			_FFILocalFuncs[146](Vector4(20, -60, -30, 0), Vector4(0, math.pi / 2, 0))
		},
		HeadMat = Matrix(),
		PlayerName = spawnParams.PlayerName,
		isPreGrabbingObject = {
			false,
			false
		},
		isGrabbingObject = {
			false,
			false
		},
		grabPressed = {
			false,
			false
		},
		forcedGesture = {},
		thumbup = {
			false,
			false
		},
		point = {
			false,
			false
		},
		LinearSpeed = Vector4()
	}

	AddPlayerToSpawn(playerID, mat, teamID, spawnParams, netProxyInit)
end

function AddPlayerToSpawn(playerID, matrix, teamID, spawnParams, netProxyInit, deferred)
	if PlayerToSpawn[playerID] then
		LogOutD("Player ,", playerID, " already in list; ignore")
	else
		PlayerToSpawn[playerID] = {
			PlayerID = playerID,
			TeamID = teamID,
			Matrix = matrix,
			SpawnParams = spawnParams,
			NetProxyInit = netProxyInit,
			Deferred = deferred
		}
		AskedHost = nil

		LogOutD("Spawn Will occur", playerID)

		if not matrix then
			LogOutD("NIL MATRIX!!!!!!!!")
		end
	end
end

function InitAI()
	this = {}
	Spawners = {}
	PlayerToSpawn = {}
	PlayerSpawned = {}
	PendingSpawn = {}
	PlayerAlreadySpawnOnce = {}
	SceneIDToPlayerID = {}
	this.NetID = _FFILocalFuncs[32](_EngineFuncs[307]())
	MainSpawnDone = false
	LastDefaultRespawnatorMatrix = nil
	DefaultRespawnatorMatrix = nil
	MasterString = "*"
	TemplateChar = "Character"

	_EngineFuncs[377](268, "OnSomeoneLeave")
	_EngineFuncs[377](267, "OnPlayerRegistred")
	_EngineFuncs[377](301, "OnSpawnBot")
	_EngineFuncs[164](OnNewSession)
	_EngineFuncs[163](OnHostDisconnected)
	_EngineFuncs[159](this.NetID, OnChangeMaster)
	_EngineFuncs[377](201, "OnMapLoaded")
end

function ClearPlayerSpawnPosBis()
	PlayerAlreadySpawnOnce = {}
end

function OnNewSession()
	PlayerAlreadySpawnOnce = {}
	BotShouldSpawn = _EngineFuncs[352](WORLDIA, 56)
end

function OnBeforeChangeWorld()
	PlayerSpawned = {}
	SceneIDToPlayerID = {}
	LastDefaultRespawnatorMatrix = DefaultRespawnatorMatrix
	DefaultRespawnatorMatrix = nil

	LogOutD("saving", LastDefaultRespawnatorMatrix)

	MainSpawnDone = false

	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "UpdateAI")
end

function OnSomeoneLeave(playerID)
	if PlayerSpawned[playerID] then
		_EngineFuncs[356](WORLDIA, "WORLD_AI_RegisterDestroy", PlayerSpawned[playerID].SceneID)
	end

	PlayerSpawned[playerID] = nil
	PlayerAlreadySpawnOnce[playerID] = nil

	LogOutD("Player left session, destroying player ", playerID, PlayerAlreadySpawnOnce)
end

function OnHostDisconnected()
	LogOutD("No Host No server left restarting session...")
	_EngineFuncs[356](MAN_GAME, "LockPlayers")
	_CScript.S067201301771629146967911023498570398(false)
	_EngineFuncs[356](MAN_GAME, "AskRestartToMapAtTime", nil, _CScript.S06610442268839753174928102349857039842() + 6000, true)
end

function UpdateMatrixForRoomScale(matrix)
	local roomScale = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "RoomScale")

	if roomScale then
		local mat = _FFILocalFuncs[260]()
		mat.K.y = 0
		local angle = _FFILocalFuncs[126](mat.K, Vector4(0, 0, 1))

		_FFILocalFuncs[153](matrix, "J", -angle.y)
	end
end

function SpawnPlayer(player)
	if PID_IsRealLocalPlayer(player.PlayerID) then
		local playerMat = _EngineFuncs[352](WORLDIA, 4)
		SpawnerLocalMatrix = player.Matrix:Clone()

		if LastDefaultRespawnatorMatrix and playerMat then
			local dist = (LastDefaultRespawnatorMatrix.T - playerMat.T):Norm()

			if dist < 3300 then
				LogOutD(string.format("Spawn playerid %i, found a lastRespawnatorMatrix and last player matrix, reajust spawn matrix", player.PlayerID))

				local playerMatLocal = playerMat * _FFILocalFuncs[159](LastDefaultRespawnatorMatrix)
				playerMatLocal.T = Vector4(0, 0, 0, 1)
				player.Matrix = playerMatLocal * player.Matrix
			end
		elseif not player.SpawnParams or not player.SpawnParams.IsRespawn then
			UpdateMatrixForRoomScale(player.Matrix)
		end
	end

	local loadout, characterTeamMediaMeshID, spawnContext, isRespawn = nil

	if player.SpawnParams then
		loadout = player.SpawnParams.Loadout
		spawnContext = player.SpawnParams.SpawnContext
		isRespawn = player.SpawnParams.IsRespawn

		if loadout then
			characterTeamMediaMeshID = loadout.CharacterTeamMediaMeshID
		end
	end

	local isBot = player.SpawnParams and player.SpawnParams.IsBot or false
	local overideParameters = {
		Master = isBot and PID_IsMaster(player.PlayerID) or PID_IsRealLocalPlayer(player.PlayerID),
		MasterPeerID = PID_GetPeerMaster(player.PlayerID),
		Objects = {
			{
				Name = "ROOT",
				NetProxyInit = player.NetProxyInit,
				InitialMatrix = player.Matrix,
				TeamID = player.TeamID,
				Loadout = loadout,
				SpawnContext = spawnContext,
				IsRespawn = isRespawn,
				IsBot = isBot,
				PlayerName = isBot and player.SpawnParams.PlayerName,
				PlayerID = player.PlayerID
			}
		}
	}

	if player.SpawnParams then
		MergeValues(overideParameters.Objects[1], player.SpawnParams.TemplateOveride)
	end

	local teamMediaMeshParam = nil
	local forcedCharacterMeshes = _EngineFuncs[357](MAN_GAME, "GetForcedCharacterMeshes")

	if characterTeamMediaMeshID and not forcedCharacterMeshes then
		teamMediaMeshParam = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", characterTeamMediaMeshID)
	end

	teamMediaMeshParam = teamMediaMeshParam or forcedCharacterMeshes and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", forcedCharacterMeshes) or _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", 3)
	local tpl = teamMediaMeshParam.CharacterTPL or TemplateChar

	LogOutD(string.format("Spawn playerid %s team %s, template %s", player.PlayerID, player.TeamID, tpl))

	local netName = _EngineFuncs[357](WORLDIA, "GetObjectNetName", player.PlayerID .. ":MAINCHARACTER")
	local sceneID = InstanciateTemplate(WORLDIA, netName, tpl, player.Matrix, overideParameters, "OnPlayerInstanciated")
	SceneIDToPlayerID[sceneID] = {
		PlayerID = player.PlayerID,
		SpawnParams = player.SpawnParams
	}

	return sceneID
end

function DeletePlayer(playerID)
	local player = PlayerSpawned[playerID]

	if player then
		local sceneID = player.SceneID
		SceneIDToPlayerID[sceneID] = nil
		PlayerSpawned[playerID] = nil

		_EngineFuncs[359](WORLDIA, "WORLD_AI_RegisterDestroy", sceneID)
	end
end

function OnSpawnBot(allpeer)
	if allpeer or _CScript.S06640856874094908125333102349857039842(this.NetID) then
		FakePlayerID = (FakePlayerID or 0) - 1
		local slot = _EngineFuncs[359](MAN_PLAYER_SLOT, "AddFakePlayer", nil, FakePlayerID)

		if slot then
			SpawnRequestFake(slot)
		end
	end
end

function OnDestroyBot(pid)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		DeletePlayer(pid)
		_EngineFuncs[359](MAN_PLAYER_SLOT, "RemoveFakePlayer", pid)
	end
end

function OnPlayerInstanciated(sceneID, lua)
	local playerID = SceneIDToPlayerID[sceneID].PlayerID

	PID_SetLua(playerID, lua)

	local spawnParams = SceneIDToPlayerID[sceneID].SpawnParams

	LogOutD(string.format("Instanciated player %i, sceneid %i, lua %i", playerID, sceneID, lua))

	SceneIDToPlayerID[sceneID] = nil
	PlayerSpawned[playerID].Lua = lua
	PlayerSpawned[playerID].SceneID = sceneID

	if PID_IsMaster(playerID) then
		SpawnReplicaRequest(playerID, lua, -1, spawnParams)

		if PID_IsRealLocalPlayer(playerID) then
			_EngineFuncs[387](202, spawnParams and spawnParams.IsRespawn, SpawnerLocalMatrix)
		end
	end
end

function UpdateAI()
	for playerID, player in pairs(PlayerToSpawn) do
		if player.Deferred then
			player.Deferred = nil
		elseif PlayerSpawned[playerID] ~= nil then
			if PlayerSpawned[playerID].WorldID == CurrentWorldID then
				LogOutD(string.format("Player %s, sceneid %s, lua %s already spawned in the world %s I do nothing", playerID, PlayerSpawned[playerID].SceneID, PlayerSpawned[playerID].Lua, CurrentWorldID))

				PlayerToSpawn[playerID] = nil
			else
				LogOutD(string.format("Player %s, sceneid %s, lua %s already spawned but in bad world %s I DELETE", playerID, PlayerSpawned[playerID].SceneID, PlayerSpawned[playerID].Lua, PlayerSpawned[playerID].WorldID))
				DeletePlayer(playerID)

				PlayerSpawned[playerID] = nil
			end
		elseif PID_GetPeerMaster(playerID) then
			PlayerToSpawn[playerID] = nil
			PlayerSpawned[playerID] = {
				SceneID = SpawnPlayer(player),
				Matrix = player.Matrix,
				TeamID = player.TeamID,
				SpawnParams = player.SpawnParams,
				WorldID = CurrentWorldID
			}
		else
			LogOutD(string.format("Player %s, not registred yet, waiting for registration", playerID))
		end
	end
end

function AddSpawner(matrix, playerID, teamID, respawnOnly, precise, masterSpawner, masterSpawnerBis, name)
	local spawner = {
		Matrix = matrix,
		PlayerID = playerID
	}

	if teamID ~= -1 then
		spawner.TeamID = teamID
	end

	spawner.RespawnOnly = respawnOnly
	spawner.Precise = precise
	spawner.MasterSpawner = masterSpawner
	spawner.MasterSpawnerBis = masterSpawnerBis
	spawner.Cooldown = 0
	spawner.Name = name
	local spawnerID = #Spawners + 1
	Spawners[spawnerID] = spawner

	return spawnerID
end

function RemoveSpawner(spawnerID)
	Spawners[spawnerID] = nil
end

function GetSpawnMatrixByHost(cb, playerID, teamID, respawn, masterSpawner)
	LogOutD("demande recu par manager > go to host", master, this.NetID, "RequestSpawnMatrix", cb, playerID, teamID, respawn, masterSpawner)

	local caller = _CScript.S0376022972781146433040980234985703984251463()

	local function callback(mat)
		OnReceiveMatrix(caller, cb, mat, playerID)
	end

	_EngineFuncs[155](this.NetID, callback, "RequestSpawnMatrix", playerID, teamID, respawn, masterSpawner)
end

function RequestSpawnMatrix(playerID, teamID, respawn, masterSpawner)
	LogOutD("demande recu par host > go back to callback", "GetSpawnMatrix", playerID, teamID, respawn, masterSpawner)

	return GetSpawnMatrix(playerID, teamID, respawn, masterSpawner)
end

function OnReceiveMatrix(lua, cb, mat, pid)
	_EngineFuncs[356](lua, cb, mat, pid)
end

function ClearSpawners()
	Spawners = {}
end

CachePlayerPos = {}

function GetPlayerMat(player, playerID, time)
	if CachePlayerPos[playerID] then
		if time < CachePlayerPos[playerID].Time then
			return CachePlayerPos[playerID].Pos
		else
			CachePlayerPos[playerID] = nil
		end
	end

	if player.Lua then
		local motion = LUA_GetMotionID(player.Lua)
		pos = _FFILocalFuncs[78](motion)
	else
		if not player.Matrix then
			LogOutD(playerID, player)
		end

		pos = player.Matrix:Clone()
	end

	return pos
end

function FuncSortSpawner(spw1, spw2)
	return spw2.Dist < spw1.Dist
end

function GetSpawnMatrixReoriented(playerID, teamID, respawn, masterSpawner)
	local mat = GetSpawnMatrix(playerID, teamID, respawn, masterSpawner)

	UpdateMatrixForRoomScale(mat)

	return mat
end

function GetSpawnMatrix(playerID, teamID, respawn, masterSpawner)
	teamID = teamID or GetPlayerTeam(playerID)
	local slotPlayer = PID_GetPlayerSlot(playerID)
	local bestSpawn = nil
	local playerPos = {}
	local spawnersDist = {}
	local nbSortedSpawners = 0
	local time = _CScript.S06610442268839753174928102349857039842()
	local friendMat, friendPeer, friendLua = nil
	local tagSpawn = {
		pID = playerID,
		tID = teamID,
		r = respawn,
		ms = masterSpawner
	}

	for playID, player in pairs(PlayerSpawned) do
		if player.TeamID ~= teamID then
			local pos = GetPlayerMat(player, playID, time).T
			tagSpawn["p" .. playID] = pos
			tagSpawn["p" .. playID .. "t"] = player.TeamID

			table.insert(playerPos, pos)
		end
	end

	for k, spawner in pairs(Spawners) do
		tagSpawn["s" .. k] = spawner.Matrix.T

		if (not spawner.PlayerID or spawner.PlayerID == slotPlayer) and (not spawner.TeamID or spawner.TeamID == teamID) and (not spawner.MasterSpawner or masterSpawner) and (not spawner.RespawnOnly or respawn) then
			local shortestDist = 1000000000

			if not masterSpawner or not spawner.MasterSpawner then
				for i, pos in pairs(playerPos) do
					local dist = (pos - spawner.Matrix.T):Norm()

					if dist < shortestDist then
						shortestDist = dist
					end
				end
			elseif spawner.MasterSpawnerBis then
				local lastGM = _EngineFuncs[357](MAN_GAME, "GetLastGamemode")
				FromReward = lastGM and lastGM == "REWARD"

				if PlayerAlreadySpawnOnce[playerID] then
					shortestDist = shortestDist + 2
				end
			else
				shortestDist = shortestDist + 1
			end

			if shortestDist < 1000000000 then
				shortestDist = math.min(shortestDist, 10000)
				shortestDist = shortestDist * (1 + _CScript.S038008516405868987927969023498() * 0.1)
			end

			tagSpawn["s" .. k .. "dist"] = shortestDist

			table.insert(spawnersDist, {
				Dist = shortestDist,
				Spawner = spawner,
				SID = k
			})

			nbSortedSpawners = nbSortedSpawners + 1
		elseif spawner.PlayerID and spawner.PlayerID ~= slotPlayer then
			tagSpawn["s" .. k .. "r"] = "bad PlayerID"
		elseif spawner.TeamID and spawner.TeamID ~= teamID then
			tagSpawn["s" .. k .. "r"] = "bad team"
		elseif not masterSpawner and not not spawner.MasterSpawner then
			tagSpawn["s" .. k .. "r"] = "bad masterSpawn"
		elseif spawner.RespawnOnly and not respawn then
			tagSpawn["s" .. k .. "r"] = "bad ReSpawn"
		else
			tagSpawn["s" .. k .. "r"] = "???"
		end
	end

	if nbSortedSpawners > 0 then
		table.sort(spawnersDist, FuncSortSpawner)

		if spawnersDist[1].Dist >= 1000000000 then
			bestSpawn = spawnersDist[1].Spawner
			tagSpawn["s" .. spawnersDist[1].SID .. "Choosen"] = 1
		else
			local rand = 1
			tagSpawn["s" .. spawnersDist[rand].SID .. "NbRand"] = nbRand
			tagSpawn["s" .. spawnersDist[rand].SID .. "Choosen"] = 1
			bestSpawn = spawnersDist[rand].Spawner
		end
	else
		tagSpawn.s1Choosen = 1
		bestSpawn = Spawners[1]

		_EngineFuncs[351](string.format("No spawner found for player %i in team %i", playerID or -1, teamID or -1))
	end

	if fakePlayers then
		bestSpawn.Cooldown = time + 5000
	end

	CachePlayerPos[playerID] = {
		Pos = bestSpawn.Matrix:Clone(),
		Time = time + 1000
	}
	PlayerAlreadySpawnOnce[playerID] = true
	tagSpawn.p = bestSpawn.Matrix.T

	TRACK_SendTag("spawn.story", tagSpawn)

	return bestSpawn.Matrix:Clone()
end

function SetDefaultRespawnatorMatrix(mat)
	DefaultRespawnatorMatrix = mat

	LogOutD("New Respawnator mat", mat)
end

function RespawnMasterPlayer(respawnContext, overridePosition)
	local playerID = PID_GetRealLocalPlayerID()
	local playerSpawned = PlayerSpawned[playerID]
	local sceneID = playerSpawned.SceneID
	local teamID = playerSpawned.TeamID
	local lua = playerSpawned.Lua
	local sceneMediaID = LUA_GetSceneMediaIndex(playerSpawned.Lua)
	local loadout = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "Loadout")
	local spawnParams = {
		IsRespawn = true,
		Loadout = loadout,
		SpawnContext = respawnContext
	}

	DeletePlayer(playerID)

	local playerMatrix = _EngineFuncs[352](WORLDIA, 4)
	local viewMat = _FFILocalFuncs[260]()
	local transformedMat = viewMat * playerMatrix
	playerMatrix.T = overridePosition or transformedMat.T

	_EngineFuncs[156](-1, this.NetID, "RespawnSlavePlayer", playerID, playerMatrix, spawnParams)
	AddPlayerToSpawn(playerID, playerMatrix, teamID, spawnParams, nil, true, _EngineFuncs[442](sceneMediaID))
end

function RespawnSlavePlayer(playerID, mat, spawnParams)
	DeletePlayer(playerID)
end
