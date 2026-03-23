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

dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")

MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
GAME_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")
MAN_FADE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FADE.LUA")
local SpawnMatrix = nil

function PreloadAI(object)
	this = object

	PreloadTemplate(this, this.RewardRoomTemplate)
end

function InitAI(object)
	this = object

	InitNetworkSimple()

	NetProxy.PlayerLvlInfos = {}

	_EngineFuncs[377](202, "OnLocalPlayerSpawn")
	_EngineFuncs[377](245, "OnPlayerSpawn")
	_CScript.S0609090434630748489008950234985703984251463252784819(0.01)
	_EngineFuncs[356](MAN_VAR, "SetRewardRoomManagerLua", _CScript.S03770792633994897650922102349857039842514())
	_EngineFuncs[356](MAN_FADE, "SetFadeToBlack", 1, "RewardRoom")
	OnLuaEnd(function ()
		_EngineFuncs[356](MAN_VAR, "SetRewardRoomManagerLua", nil)
		_EngineFuncs[356](MAN_FADE, "StopFade", "RewardRoom")
	end)
end

function OnLocalPlayerSpawn(isAreload, spawnMatrix)
	_EngineFuncs[377](100, "UpdateAI")

	LocalPlayerLUA = _EngineFuncs[352](this.World, 44)

	_EngineFuncs[356](LocalPlayerLUA, "SetBind", true, "Reward")
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "OnLocalPlayerSpawn")

	SpawnMatrix = spawnMatrix:Clone()
end

function OnPlayerSpawn(playerID, lua)
	_EngineFuncs[356](lua, "SetBind", true, "Reward")
end

function SetPlayerLvlInfos(playerID, totalXpWon, levelBefore, levelAfter, fromNet)
	if not fromNet then
		_EngineFuncs[156](_CScript.S064917547925152843603234023498570398425(this.NetID), this.NetID, "SetPlayerLvlInfos", playerID, totalXpWon, levelBefore, levelAfter, true)
	end

	local index = nil

	for k, v in ipairs(NetProxy.PlayerLvlInfos) do
		if v.PlayerID == playerID then
			index = k

			break
		end
	end

	local info = {
		PlayerID = playerID,
		TotalXpWon = totalXpWon,
		LevelBefore = levelBefore,
		LevelAfter = levelAfter
	}

	if index then
		NetProxy.PlayerLvlInfos[index] = info
	else
		table.insert(NetProxy.PlayerLvlInfos, info)
	end
end

function GetPlayerLvlInfos()
	return NetProxy.PlayerLvlInfos
end

function UpdateAI()
	if LocalPlayerLUA and SpawnMatrix then
		if not IsRewardRoomSpawnRequested then
			local roomMatrix = SpawnMatrix:Clone()
			roomMatrix.I = SpawnMatrix.I
			roomMatrix.J = -SpawnMatrix.K
			roomMatrix.K = SpawnMatrix.J
			roomMatrix.T = SpawnMatrix.T + Vector4(0, 0, -100)

			InstanciateTemplate(this.World, "REWARDROOM" .. _CScript.S06470345929670131697729902349857039842(), this.RewardRoomTemplate, roomMatrix, nil, "OnRewardRoomSpawned")

			IsRewardRoomSpawnRequested = true
		elseif StopFadeCountdown then
			StopFadeCountdown = StopFadeCountdown - _CScript.S0920048163272665575829650234985703984()

			if StopFadeCountdown <= 0 then
				_EngineFuncs[356](MAN_FADE, "StopFade", "RewardRoom")
				_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "UpdateAI")

				StopFadeCountdown = nil
			end
		end
	end
end

function OnRewardRoomSpawned()
	StopFadeCountdown = 500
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
