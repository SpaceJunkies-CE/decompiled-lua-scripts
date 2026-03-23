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
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_PROMPT_MESSAGE.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")

local Position = nil
local PlayersDesc = {}
local PlayersInside = {}
local Players = {}
local MAN_PLAYER_INFO, MAN_INTEL = nil

function PreloadAI()
	MAN_PLAYER_INFO = MEDIA_Preload(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
	MAN_VAR = MEDIA_Preload(".\\LUA\\AI\\MAN_VAR.LUA")
	MAN_INTEL = MEDIA_Preload(".\\LUA\\AI\\MAN_INTEL.LUA")
	POST_EFFECT = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\POST_EFFECT.LUA")
	MAN_DETECTION = MEDIA_Preload(".\\LUA\\AI\\MAN_DETECTION.LUA")
	MAN_BOT = MEDIA_Preload(".\\LUA\\BOT\\MAN_BOT.LUA")
end

function InitAI(object)
	this = object
	this.NeededPlayerEnterCountForCatchupReward = this.NeededPlayerEnterCountForCatchupReward or 3

	if this.SceneMediaIndex then
		Position = _EngineFuncs[285](this.SceneMediaIndex, 0).T:Clone()
		Position.w = 1
	end

	AddOutput("PlayerEnter")
	AddOutput("PlayerExit")
	AddOutput("CatchUpReward")
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](194, "AutoKickEnable")
	_EngineFuncs[377](195, "AutoKickDisable")

	local playerList = _EngineFuncs[357](MAN_PLAYER_INFO, "GetValidPlayerList")

	for playerID, playerInfos in pairs(playerList) do
		Players[playerID] = {
			lua = playerInfos.lua
		}
	end

	_EngineFuncs[377](245, "OnPlayerSpawn")
	_EngineFuncs[377](268, "OnPlayerUnregister")
	_EngineFuncs[359](MAN_BOT, "register_poi", this.LUAMediaIndex, this.SceneMediaIndex, 7)
	OnLuaEnd(function ()
		for k, _ in pairs(PlayersInside) do
			_EngineFuncs[356](MAN_VAR, "SetPlayerInLockerRoom", k, false)
		end
	end)
end

function OnPlayerSpawn(playerID, lua)
	Players[playerID] = {
		lua = lua
	}

	_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", lua, "OnPlayerUnspawn", playerID)
end

function OnPlayerUnspawn(playerID)
	Players[playerID] = nil
end

function OnPlayerUnregister(playerID)
	Players[playerID] = nil
end

function UpdateAI()
	for playerID, playerData in pairs(Players) do
		if playerData.lua then
			local playerDesc = PlayersDesc[playerData.lua]
			local isCharacterJustChanged = nil

			if not playerDesc then
				local playerTeam = GetPlayerTeam(playerID)
				local sceneMediaIndex = LUA_GetSceneMediaIndex(playerData.lua)
				playerDesc = {
					State = 0,
					NetID = LUA_GetNetID(playerData.lua),
					Scene = sceneMediaIndex,
					ObjectIdx = _EngineFuncs[272](sceneMediaIndex, "BB_M_Head"),
					PlayerID = playerID,
					LUA = playerData.lua,
					Team = playerTeam
				}
				PlayersDesc[playerData.lua] = playerDesc

				for _, v in pairs(PlayersDesc) do
					if v.PlayerID == playerID and v ~= playerDesc then
						playerDesc.State = v.State
						PlayersDesc[v.LUA] = nil
						isCharacterJustChanged = true

						break
					end
				end
			end

			if not isCharacterJustChanged and Players[playerID] then
				local matPlayer = _EngineFuncs[285](playerDesc.Scene, playerDesc.ObjectIdx) * 100
				local matLocker = _EngineFuncs[285](this.SceneMediaIndex, 0) * 900
				matLocker.T = matLocker.T + matLocker.I * 1.5
				matLocker.I = matLocker.I * 3
				local isIn = _CScript.S004916995166159860833701023498570398425(matPlayer, matLocker)

				if playerDesc.State == 0 and isIn then
					EnterLockerRoom(playerDesc)
				elseif playerDesc.State == 1 and not isIn then
					ExitLockerRoom(playerDesc)
				end
			end
		end
	end

	CheckAutoKick()
	LIB_Update()
end

function EnterLockerRoom(PlayerDesc)
	PlayerDesc.State = 1
	local playerID = PlayerDesc.PlayerID

	if playerID == PID_GetRealLocalPlayerID() then
		_EngineFuncs[356](MAN_INTEL, "SetLocalLayer", playerID)
		AddPlayerToAutoKick(playerID)
		_EngineFuncs[356](PlayerDesc.LUA, "SetIsInLockerRoom", true)
	else
		_EngineFuncs[356](MAN_INTEL, "SetSlave3CLayer", PlayerDesc.LUA, playerID)
	end

	CallOutput("PlayerEnter")
	_EngineFuncs[356](MAN_VAR, "SetPlayerInLockerRoom", playerID, true)

	PlayersInside[playerID] = true

	IncPlayerEnterCount(playerID)
end

TimerForceShowIntels = -1
FirstExit = true

function ExitLockerRoom(PlayerDesc)
	PlayerDesc.State = 0
	local playerID = PlayerDesc.PlayerID

	if playerID == PID_GetRealLocalPlayerID() then
		_EngineFuncs[356](MAN_INTEL, "SetLocalLayer", -1)
		RemovePlayerFromAutoKick()
		_EngineFuncs[356](PlayerDesc.LUA, "SetIsInLockerRoom", false)
		_EngineFuncs[356](PlayerDesc.LUA, "StartRespawnInvincibility", 3000)
	else
		_EngineFuncs[356](MAN_INTEL, "SetSlave3CLayer", PlayerDesc.LUA, -1)
	end

	CallOutput("PlayerExit")

	if playerID == PID_GetRealLocalPlayerID() and FirstExit then
		FirstExit = false
	end

	_EngineFuncs[356](MAN_VAR, "SetPlayerInLockerRoom", playerID, false)

	PlayersInside[playerID] = nil
end

local PlayerEnterCount = 0

function IncPlayerEnterCount(playerID)
	local neededCount = this.NeededPlayerEnterCountForCatchupReward

	if neededCount and neededCount > 0 and PlayerEnterCount ~= 0 and math.fmod(PlayerEnterCount, neededCount) == 0 then
		local playersStats = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayersStats")
		local playerStats = playersStats[playerID]
		local frags = playerStats.Kill
		local deaths = playerStats.Death

		if playerStats and deaths > 0 and frags / deaths < 1 then
			CallOutput("CatchUpReward")
		end
	end

	PlayerEnterCount = PlayerEnterCount + 1
end

MAN_SPAWN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SPAWN.LUA")
AutoKickTimer = nil

function AddPlayerToAutoKick(pid)
	AutoKickPlayerID = pid or AutoKickPlayerID
	AutoKickTimer = 10000
end

function RemovePlayerFromAutoKick()
	AutoKickAbort()
end

function AutoKickEnable()
	AutoKickRdy = true

	if AutoKickTimer then
		AddPlayerToAutoKick()
	end
end

function AutoKickAbort()
	if PromptMessage then
		DestroyPromptMessage(PromptMessage)

		PromptMessage = nil
	end

	AutoKickTimer = nil
	AlreadySpawn = true
end

function AutoKickDisable()
	AutoKickAbort()

	AutoKickRdy = false
end

function CheckAutoKick()
	if KickSpawnMatrix then
		local playerLua = PID_GetLua(AutoKickPlayerID)

		if playerLua then
			TRACK_SendTag("lockeroom.pass", {
				autoKick = 1
			})

			if PID_IsRealLocalPlayer(AutoKickPlayerID) then
				_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_RESET")
			end

			_EngineFuncs[356](playerLua, "teleportPlayer", KickSpawnMatrix)
			_EngineFuncs[356](playerLua, "LaunchApparitionVisual")
			_EngineFuncs[356](playerLua, "ReloadBooster", true)

			KickSpawnMatrix = nil
		end

		return
	end

	if AutoKickTimer and AutoKickRdy then
		if SUPER_AUTOKICK and AlreadySpawn then
			KickNow()

			return
		end

		AutoKickTimer = AutoKickTimer - _CScript.S0920048163272665575829650234985703984()

		if AutoKickTimer <= 5500 then
			if PID_IsRealLocalPlayer(AutoKickPlayerID) then
				if not PromptMessage then
					PromptMessage = CreatePromptMessage("AUTOKICK_RESPAWNIN", 10, AutoKickTimer, KickNow, true)

					SetPromptMessageSound(PromptMessage, "Play_Sfx_UI_CounterKickOut_%ssec")
				end
			else
				KickNow()
				_EngineFuncs[349]("AUTOKICK BOT", AutoKickPlayerID)
			end
		end

		for _, v in pairs(PlayersDesc) do
			if v.State == 1 then
				_EngineFuncs[356](MAN_VAR, "SetPlayerInLockerRoom", v.PlayerID, true, AutoKickTimer)

				break
			end
		end
	end

	DisplayPromptMessages()
end

function KickNow()
	_EngineFuncs[349]("GO")
	_EngineFuncs[356](MAN_SPAWN, "GetSpawnMatrixByHost", "OnSpawnMatrixReturn", AutoKickPlayerID, nil, true, false)

	PromptMessage = nil

	AutoKickAbort()
end

function OnSpawnMatrixReturn(mat)
	KickSpawnMatrix = mat
end

function End()
	AutoKickDisable()
end
