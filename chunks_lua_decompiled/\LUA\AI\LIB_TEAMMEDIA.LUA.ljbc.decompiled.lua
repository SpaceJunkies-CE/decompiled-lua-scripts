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

MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
TeamMediaColors = {}
TeamMediaBindings = {}

function BindTeamMediaToTeamID(teamID, teamVariantID, teamMediaMeshID)
	if not TeamMediaBindings[teamID] then
		TeamMediaBindings[teamID] = {}
	end

	TeamMediaBindings[teamID][teamVariantID] = teamMediaMeshID
end

function GetTeamMediaByTeam(TeamID)
	local team = TeamMediaBindings[TeamID]

	if not team then
		_EngineFuncs[351]("Invalid TeamID = ", TeamID)

		return nil
	end

	return TeamMediaColors[TeamID]
end

function GetTeamMediaByPlayerID(PlayerID)
	if not PlayerID then
		_EngineFuncs[351]("Client is requiring the team media for a nil PlayerID")

		return nil
	end

	local teamID = GetPlayerTeam(PlayerID)

	if not teamID then
		local onlineTeams = GetOnlineTeams()
		local syncOnlineTeams = _EngineFuncs[112]()

		_EngineFuncs[351](string.format("No team found for player id %i", PlayerID), " onlineTeams=", onlineTeams, " syncOnlineTeams=", syncOnlineTeams)

		return nil
	end

	return GetTeamMediaByTeam(teamID)
end

function PreloadTeamMedia()
	local path = ".\\DATA\\DATABASES\\DB_TeamColors.lua"
	local configFile = dofile(path)

	for ID, Params in pairs(configFile.DbElements) do
		local entry = {}

		for k, v in pairs(Params) do
			if isUserdataType(v) then
				entry[k] = v:Clone()
			else
				entry[k] = v
			end
		end

		entry.LogoPlayer = MEDIA_Preload(entry.LogoPlayer)
		entry.LogoDeadPlayer = MEDIA_Preload(entry.LogoDeadPlayer)
		entry.LogoPlayerAsleep = MEDIA_Preload(entry.LogoPlayerAsleep)
		entry.LogoArrow = MEDIA_Preload(entry.LogoArrow)
		entry.TagID = entry.TeamTagIndex
		TeamMediaColors[ID] = entry
	end

	return MediasToPreload
end

function InitTeamMedia()
	BindTeamMediaToTeamID(0, 0, 17)
	BindTeamMediaToTeamID(0, 1, 1)
	BindTeamMediaToTeamID(1, 0, 3)
	BindTeamMediaToTeamID(1, 1, 4)
	BindTeamMediaToTeamID(2, 0, 1)
	BindTeamMediaToTeamID(2, 1, 17)
	BindTeamMediaToTeamID(3, 0, 4)
	BindTeamMediaToTeamID(3, 1, 3)
	BindTeamMediaToTeamID(4, 0, 4)
	BindTeamMediaToTeamID(4, 1, 3)
	BindTeamMediaToTeamID(5, 0, 4)
	BindTeamMediaToTeamID(5, 1, 3)
	BindTeamMediaToTeamID(6, 0, 4)
	BindTeamMediaToTeamID(6, 1, 3)
	BindTeamMediaToTeamID(0, 2, 1)
end
