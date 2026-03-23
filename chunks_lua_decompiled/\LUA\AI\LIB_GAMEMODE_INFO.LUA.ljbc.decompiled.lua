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

local WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")

function GetCompiledGamemodeInfos(gameModeInfos)
	local gameInfoStruct = {
		TeamSpawnParameters = {},
		PlayerSpawnParameters = {}
	}

	function gameInfoStruct.GetGameParams()
		return gameInfoStruct.GlobalGameInfos or {}
	end

	function gameInfoStruct.GetGlobalSpawnParams()
		return gameInfoStruct.GlobalPlayerInfos or {}
	end

	function gameInfoStruct.GetTeamsSpawnParams()
		local teamSpawnParameters = {}

		for teamID, _ in pairs(gameInfoStruct.TeamSpawnParameters) do
			teamSpawnParameters[teamID] = gameInfoStruct.GetTeamSpawnParams(teamID)
		end

		return teamSpawnParameters
	end

	function gameInfoStruct.GetTeamSpawnParams(teamID)
		local spawnParam = DeepCopy(gameInfoStruct.GetGlobalSpawnParams())

		if gameInfoStruct.TeamSpawnParameters[teamID] then
			for key, value in pairs(gameInfoStruct.TeamSpawnParameters[teamID]) do
				if key == "TeamObjectives" then
					local newTeamObjectives = spawnParam.TeamObjectives

					for i = 1, #value do
						spawnParam.TeamObjectives[#spawnParam.TeamObjectives + i] = value[i]
					end
				else
					spawnParam[key] = value
				end
			end
		end

		return spawnParam
	end

	function gameInfoStruct.GetPlayerSpawnParams(playerID, teamID)
		local spawnParam = gameInfoStruct.GetTeamSpawnParams(teamID)

		if gameInfoStruct.PlayerSpawnParameters[playerID] then
			for key, value in pairs(gameInfoStruct.PlayerSpawnParameters[playerID]) do
				spawnParam[key] = value
			end
		end

		if gameInfoStruct.GlobalPlayerInfos.ArmoryEquipment and gameInfoStruct.GlobalPlayerInfos.ArmoryTemplate then
			table.insert(spawnParam.Equipments, gameInfoStruct.GlobalPlayerInfos.ArmoryEquipment)

			spawnParam.ArmoryTemplate = gameInfoStruct.GlobalPlayerInfos.ArmoryTemplate
		end

		spawnParam.IgnoreLoadoutEquipment = gameInfoStruct.GlobalPlayerInfos.IgnoreLoadoutEquipment

		return spawnParam
	end

	function gameInfoStruct.GetForbiddenEquipmentIDs()
		return gameInfoStruct.GetGameParams().ForbiddenEquipmentIDs
	end

	for _, info in ipairs(gameModeInfos) do
		if info.Type == "Game infos" then
			gameInfoStruct.GlobalGameInfos = info
		elseif info.Type == "Global player infos" then
			gameInfoStruct.GlobalPlayerInfos = info
		elseif info.Type == "Team infos" then
			gameInfoStruct.TeamSpawnParameters[info.Team] = info
		elseif info.Type == "Player infos" then
			gameInfoStruct.PlayerSpawnParameters[info.Player] = info
		end
	end

	return gameInfoStruct
end
