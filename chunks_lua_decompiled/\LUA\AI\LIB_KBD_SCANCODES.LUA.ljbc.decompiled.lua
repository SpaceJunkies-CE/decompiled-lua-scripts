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

local fr_to_scancode = {
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	14,
	15,
	nil,
	nil,
	nil,
	28,
	nil,
	nil,
	42,
	29,
	56,
	nil,
	58,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	1,
	nil,
	nil,
	nil,
	nil,
	57,
	73,
	81,
	79,
	71,
	57419,
	57416,
	57421,
	57424,
	nil,
	nil,
	nil,
	nil,
	83,
	83,
	nil,
	11,
	2,
	3,
	4,
	5,
	6,
	7,
	8,
	9,
	10,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	16,
	48,
	46,
	32,
	18,
	33,
	34,
	35,
	23,
	36,
	37,
	38,
	39,
	49,
	24,
	25,
	30,
	19,
	31,
	20,
	22,
	47,
	44,
	45,
	21,
	17,
	nil,
	nil,
	nil,
	nil,
	nil,
	82,
	79,
	80,
	81,
	75,
	76,
	77,
	71,
	72,
	73,
	55,
	78,
	nil,
	74,
	83,
	53,
	59,
	60,
	61,
	62,
	63,
	64,
	65,
	66,
	67,
	68,
	87,
	88,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	69,
	70,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	27,
	13,
	50,
	nil,
	51,
	52,
	40,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	43,
	26,
	41,
	53,
	nil,
	nil,
	86
}
local us_to_scancode = {
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	14,
	15,
	nil,
	nil,
	nil,
	28,
	nil,
	nil,
	42,
	29,
	56,
	nil,
	58,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	1,
	nil,
	nil,
	nil,
	nil,
	57,
	73,
	81,
	79,
	71,
	57419,
	57416,
	57421,
	57424,
	nil,
	nil,
	nil,
	nil,
	83,
	83,
	nil,
	11,
	2,
	3,
	4,
	5,
	6,
	7,
	8,
	9,
	10,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	30,
	48,
	46,
	32,
	18,
	33,
	34,
	35,
	23,
	36,
	37,
	38,
	50,
	49,
	24,
	25,
	16,
	19,
	31,
	20,
	22,
	47,
	17,
	45,
	21,
	44,
	nil,
	nil,
	nil,
	nil,
	nil,
	82,
	79,
	80,
	81,
	75,
	76,
	77,
	71,
	72,
	73,
	55,
	78,
	nil,
	74,
	83,
	53,
	59,
	60,
	61,
	62,
	63,
	64,
	65,
	66,
	67,
	68,
	87,
	88,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	69,
	70,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	39,
	13,
	51,
	12,
	52,
	53,
	41,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	43,
	27,
	40,
	nil,
	nil,
	nil,
	86
}

function fr_key_to_scancode(key)
	local res = fr_to_scancode[key]

	if not res then
		_EngineFuncs[351]("No mapping available for this key!")
	end

	return res
end

function us_key_to_scancode(key)
	local res = us_to_scancode[key]

	if not res then
		_EngineFuncs[351]("No mapping available for this key!")
	end

	return res
end

function scancode_to_key(keyboard, _scancode)
	local keytable = keyboard == "fr" and fr_to_scancode or us_to_scancode

	for key, scancode in pairs(keytable) do
		if scancode == _scancode then
			return key
		end
	end

	return nil
end

function key_to_scancode(keyboard, key)
	local keytable = keyboard == "fr" and fr_to_scancode or us_to_scancode

	return keytable[key]
end
