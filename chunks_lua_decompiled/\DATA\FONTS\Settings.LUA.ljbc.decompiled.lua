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

function Font_ToString(font)
	local result = nil

	if font.Font then
		result = "'" .. font.Font .. "' "
	else
		result = "'TheCrew Sans Web Bold' "
	end

	if font.Size then
		result = result .. tostring(font.Size) .. " "
	else
		result = result .. "12 "
	end

	if font.Options then
		result = result .. font.Options .. " "
	end

	if font.Sets then
		result = result .. font.Sets .. " "
	end

	return result .. "FONT"
end

function Font_Clone(font)
	return {
		Font = font.Font,
		Size = font.Size or 40,
		Options = font.Options,
		Sets = font.Sets
	}
end

function Font_ColorToTagString(color)
	local numToHex = {
		"0",
		"1",
		"2",
		"3",
		"4",
		"5",
		"6",
		"7",
		"8",
		"9",
		"A",
		"B",
		"C",
		"D",
		"E",
		"F"
	}
	local tag = "##C" .. numToHex[math.floor(15 * color.x) + 1] .. numToHex[math.floor(15 * color.y) + 1] .. numToHex[math.floor(15 * color.z) + 1]

	return tag
end

Localizationstring = "✈’éウうサ、！童Œ¿星그룹©™®"

return {
	Default = {
		Font = "TheCrew Sans Web Bold",
		Size = 40,
		Options = "ad"
	},
	Default_Alternatif = {
		Font = "TheCrew Sans Web Bold",
		Size = 40,
		Options = "a@"
	},
	TheCrew_150_Bold_Alternatif = {
		Font = "TheCrew Sans Web Bold",
		Size = 150,
		Options = "a@",
		Sets = "☠❤★" .. Localizationstring
	},
	TheCrew_80_Bold = {
		Font = "TheCrew Sans Web Bold",
		Size = 80,
		Options = "ad",
		Sets = Localizationstring
	},
	PlayerName = {
		Font = "TheCrew Sans Web Bold",
		Size = 60,
		Options = "a@",
		Sets = "☠❤★é" .. Localizationstring
	},
	Announcer = {
		Font = "CFB1 American Patriot SOLID 2",
		Size = 40,
		Options = "a@",
		Sets = "☠❤★" .. Localizationstring
	},
	AI_Text = {
		Font = "CFB1 American Patriot SOLID 2",
		Size = 100,
		Options = "ad",
		Sets = "☠❤★" .. Localizationstring
	},
	Leaderboard = {
		Font = "CFB1 American Patriot SOLID 2",
		Size = 35,
		Options = "ad"
	},
	LIV = {
		Font = "CFB1 American Patriot SOLID 2",
		Size = 35,
		Options = "ad",
		Sets = "☠❤★" .. Localizationstring
	},
	LeaderboardScore = {
		Font = "CFB1 American Patriot SOLID 2",
		Size = 65,
		Options = "ad",
		Sets = Localizationstring
	},
	ScoreboardTitles = {
		Font = "TheCrew Sans Web Bold",
		Size = 46,
		Options = "ad",
		Sets = Localizationstring
	},
	DialogBox = {
		Font = "TheCrew Sans Web Bold",
		Size = 40,
		Options = "a@",
		Sets = "☠❤★éù*$=°])" .. Localizationstring
	},
	MenuScreen = {
		Font = "CFB1 American Patriot SOLID 2",
		Size = 40,
		Options = "ad",
		Sets = "˅"
	},
	Loading = {
		Font = "thecrew sans web regular",
		Size = 40,
		Options = "ad"
	},
	AmmoScreen = {
		Font = "thecrew sans web regular",
		Size = 75,
		Options = "abe",
		Sets = "0123456789∞%"
	},
	AmmoScreenBig = {
		Font = "thecrew sans web regular",
		Size = 120,
		Options = "abe",
		Sets = "0123456789∞%"
	},
	GameInfo_Score = {
		Font = "Cool Numbers",
		Size = 100,
		Options = "ad",
		Sets = Localizationstring
	},
	GameInfo_ScoreTitle = {
		Font = "Cool Numbers",
		Size = 50,
		Options = "ad",
		Sets = Localizationstring
	},
	GameCentralInfo_Score = {
		Font = "Cool Numbers",
		Size = 35,
		Options = "ad"
	},
	GameInfo_Timer = {
		Font = "Cool Numbers",
		Size = 50,
		Options = "ad"
	},
	GameInfo_Detection = {
		Font = "Cool Numbers",
		Size = 30,
		Options = "ad",
		Sets = Localizationstring
	},
	HUD = {
		Font = "thecrew sans web regular",
		Size = 150,
		Options = "ad",
		Sets = "☠❤★" .. Localizationstring
	},
	Intel = {
		Font = "Olney",
		Size = 40,
		Options = "a@",
		Sets = "z" .. Localizationstring
	},
	Intel_Alternatif = {
		Font = "Olney",
		Size = 40,
		Options = "a@",
		Sets = "z" .. Localizationstring
	},
	WidgetsDefault = {
		Font = "thecrew sans web bold",
		Size = 100,
		Options = "@a",
		Sets = "z★☆" .. Localizationstring
	},
	SpriteFarm = {
		Font = "thecrew sans web regular",
		Size = 20,
		Options = "a",
		Sets = "☠❤★" .. Localizationstring
	},
	UIPreload = {
		{
			Font = "thecrew sans web regular",
			Size = 40
		},
		{
			Font = "thecrew sans web regular",
			Size = 50
		},
		{
			Font = "thecrew sans web regular",
			Size = 70
		},
		{
			Font = "thecrew sans web regular",
			Size = 100
		}
	},
	UI = {
		Font = "thecrew sans web regular",
		Size = 15
	},
	WatchSmall = {
		Font = "thecrew sans web regular",
		Size = 40
	},
	WatchMedium = {
		Font = "thecrew sans web regular",
		Size = 50
	},
	WatchBig = {
		Font = "thecrew sans web regular",
		Size = 70
	},
	ScreenSmall = {
		Font = "thecrew sans web regular",
		Size = 40
	},
	ScreenMedium = {
		Font = "thecrew sans web regular",
		Size = 50
	},
	ScreenBig = {
		Font = "thecrew sans web regular",
		Size = 70
	},
	Editor = {
		Font = "thecrew sans web regular",
		Size = 40,
		Options = "ab",
		Sets = "²✉"
	},
	IHM = {
		Font = "thecrew sans web regular",
		Size = 100
	}
}
