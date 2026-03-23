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
dofile(".\\LUA\\GLOBALHEADER.LUA")

local BODIES_COUNT = 5
local MAX_BODY_TIME_S = 5
local SLAVE_MAX_BODY_TIME_S = 0.3
local TIME_TO_FADE = 2
local WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local dead_body_loading = {}
local dead_body_loaded = {}

local function MakeBodyObject(scene_id, lua_obj, playerID)
	local teamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", playerID)
	local playerColor = teamMedia.ForceFieldColor

	return {
		fade_time = 0,
		ttl = 0,
		fade_duration = 0,
		active = false,
		scene = scene_id,
		lua = lua_obj,
		index = playerID,
		body_media = _EngineFuncs[352](lua_obj, 4),
		appear_color = playerColor
	}
end

local function EndDeadBody(body)
	_EngineFuncs[359](body.lua, "EndDeadBody")

	body.active = false

	if body.body_media then
		SCENE_SetDisappear(body.body_media, 0, body.appear_color)
	end
end

local function StartBody(body, character)
	local res = _EngineFuncs[359](body.lua, "StartDeadBody", character)

	if res then
		if not character.IsMaster and character.IsByCrushing then
			body.ttl = SLAVE_MAX_BODY_TIME_S
			body.fade_duration = SLAVE_MAX_BODY_TIME_S
		else
			body.ttl = MAX_BODY_TIME_S
			body.fade_duration = TIME_TO_FADE
		end

		body.fade_time = 0
	end

	body.active = true
end

function GetDeadBodyForPlayerID(playerID)
	return dead_body_loaded[playerID]
end

function MakeDeadBody(character)
	local body = dead_body_loaded[character.PlayerID]

	if body then
		if body.active then
			EndDeadBody(body)
		end

		character.bodyindex = body.index

		StartBody(body, character)

		return body.lua
	elseif dead_body_loading[character.PlayerID] ~= nil then
		_EngineFuncs[351]("Dead body for character " .. tostring(character.PlayerID) .. " is still loading!")
	else
		_EngineFuncs[351]("No dead body for character " .. tostring(character.PlayerID) .. "!")
	end
end

function InitBodiesFromTemplate(character)
	local playerID = character.PlayerID

	if dead_body_loading[playerID] ~= nil then
		_EngineFuncs[351]("Trying to re-create an existing dead body")

		return
	end

	local team_media = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", character.CharacterTeamMediaMeshID)
	local overrides = {
		FBX = team_media.CharacterFBX
	}
	local scene_id = InstanciateTemplate(WORLDIA, "DeadBody:" .. playerID, "DeadCharacter", Matrix(), overrides, "OnDeadBodyLoaded")
	dead_body_loading[playerID] = {
		scene = scene_id,
		char = character
	}
end

function DeleteBodies(playerID)
	if dead_body_loading[playerID] ~= nil then
		_EngineFuncs[359](WORLDIA, "WORLD_AI_RegisterDestroy", dead_body_loading[playerID].scene)

		dead_body_loading[playerID] = nil
	end

	if dead_body_loaded[playerID] ~= nil then
		_EngineFuncs[359](WORLDIA, "WORLD_AI_RegisterDestroy", dead_body_loaded[playerID].scene)

		dead_body_loaded[playerID] = nil
	end
end

function AddTimeToTTL(bodyindex, duration)
	local body = dead_body_loaded[bodyindex]

	if body and body.ttl < duration and TIME_TO_FADE < body.ttl then
		body.ttl = body.ttl + duration
	end
end

function OnDeadBodyLoaded(scene, lua_obj)
	for playerID, data in pairs(dead_body_loading) do
		if data.scene == scene then
			local body = MakeBodyObject(scene, lua_obj, playerID)

			_EngineFuncs[359](body.lua, "Init", data.char)

			dead_body_loaded[playerID] = body
			dead_body_loading[playerID] = nil

			return
		end
	end
end

function InitAI()
	_EngineFuncs[377](100, "UpdateAI")
end

function UpdateAI()
	local dt_s = _CScript.S0920048163272665575829650234985703984() * 0.001

	for _, body in pairs(dead_body_loaded) do
		body.ttl = body.ttl - dt_s

		if body.ttl <= 0 then
			body.ttl = 0

			if body.active then
				if body.fade_duration ~= 0 and body.fade_time < body.fade_duration then
					body.fade_time = body.fade_time + dt_s
					local fade_t = math.min(math.max(0, body.fade_time / body.fade_duration), 1)
					fade_t = 1 * 1 / (1 + math.exp(-6 * (2 * fade_t - 1))) + 0

					if body.body_media then
						SCENE_SetDisappear(body.body_media, fade_t, body.appear_color)
					end
				else
					EndDeadBody(body)
				end
			end
		end
	end
end
