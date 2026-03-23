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

local WorldFolders = {
	"",
	"Maps_Multi/",
	"Maps_Solo/",
	"Maps_Tutorials/",
	"Maps_GPE/",
	"Zoo_BGE/",
	"Maps_GplayTheme/",
	"Maps_Challenge/",
	"Zoo_LD/",
	"E3_Solo/",
	"Zoo_GPP/",
	"MAP_Multi_ITERATION/"
}
local RewardWorld = "Maps_Multi/RewardXP"
local LobbyWorld = "Maps_Multi/Lobby_Final"
local MenuWorld = "Maps_Tutorials/Tuto_Part1"
local FirstWorld = _CScript.S06701413753424859944311602349857039() and LobbyWorld or MenuWorld
local MapsList = dofile(".\\DATA\\DATABASES\\DB_Maps.lua")
CurrentWorld = FirstWorld

function PreloadAI()
	DEBUGMENU = MEDIA_Preload(".\\LUA\\LIB_UI.LUA")
	WorldAI = MEDIA_Preload(".\\LUA\\WORLD_AI.LUA")
end

local function RegisterWorld(menuName, worldName, worldPath)
	local worldGet = worldPath .. "Get"
	local worldSet = worldPath .. "Set"

	_G[worldGet] = function ()
		return IsCurrentWorld(worldPath)
	end

	_G[worldSet] = function ()
		SelectWorld(worldPath)
	end

	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", menuName, worldName, worldGet, worldSet, _CScript.S04490185084381500306389702349857039())
end

function InitAI()
	local lobbyMenu = "Lobby Worlds"

	RegisterWorld(lobbyMenu, "Lobby", GetLobbyWorld())

	local worldList = {}

	for friendlyName, map in pairs(MapsList.DbElements) do
		if type(friendlyName) == "number" then
			friendlyName = map.NameLocId or map.MapName
		end

		table.insert(worldList, {
			friendlyName,
			map.MapName
		})
	end

	table.sort(worldList, function (lhs, rhs)
		return lhs[1] < rhs[1]
	end)

	for _, worldData in ipairs(worldList) do
		RegisterWorld(lobbyMenu, worldData[1], worldData[2])
	end

	for _, folder in pairs(WorldFolders) do
		local worlds = GetWorldList(folder)
		local menuName = folder
		menuName = folder == "" and "World" or string.sub(folder, 0, -2)

		for _, world in ipairs(worlds) do
			local worldName = string.sub(world, string.len(folder .. "/"))

			RegisterWorld(menuName, worldName, world)
		end
	end

	if _CScript.S06701413753424859944311602349857039() then
		_CScript.S070108669194018073414301023498570398425146()
	end
end

function GetRewardWorld()
	return RewardWorld
end

function GetLobbyWorld()
	return LobbyWorld
end

function GetMenuWorld()
	return MenuWorld
end

function IsCurrentWorldMenu()
	return MenuWorld == CurrentWorld
end

function IsCurrentWorldLobby()
	return GetLobbyWorld() == CurrentWorld
end

function IsCurrentWorld(worldLua)
	return worldLua == CurrentWorld
end

local function SaveData()
	local BigString = ""
	BigString = BigString .. "CurrentWorld = \"" .. CurrentWorld .. "\""

	_EngineFuncs[306](BigString)
end

function SetCurrentWorld(worldLua)
	CurrentWorld = worldLua

	SaveData()
end

function SelectWorld(worldLua)
	if worldLua == CurrentWorld then
		_EngineFuncs[359](WorldAI, "WORLD_AI_ChangeWorld", worldLua)
		_EngineFuncs[359](DEBUGMENU, "CloseMenu")
	else
		SetCurrentWorld(worldLua)
	end
end

function GetWorldList(folder)
	local fileList = _EngineFuncs[259]("./DATA/WORLDS/" .. folder)
	local worlds = {}

	for _, file in ipairs(fileList) do
		local worldName = string.match(folder .. file, "(.*)%.wld")

		if worldName ~= nil then
			table.insert(worlds, worldName)
		end
	end

	return worlds
end

function IsWorldValid(WorldName)
	for _, folder in pairs(WorldFolders) do
		for _, world in ipairs(GetWorldList(folder)) do
			if world == WorldName then
				return true
			end
		end
	end

	return false
end

function GetLastLoaded()
	return CurrentWorld
end
