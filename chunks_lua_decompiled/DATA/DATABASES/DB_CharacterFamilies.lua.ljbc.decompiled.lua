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

local BuzzKill_Collisions = {
	[0] = {
		Radius = 18,
		HalfExtent = Vector4(18, 21, 18, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	{
		Radius = 9,
		HalfExtent = Vector4(9, 27, 9, 0),
		Center = Vector4(0, 0, 1, 1)
	},
	{
		Radius = 9,
		HalfExtent = Vector4(9, 27, 9, 0),
		Center = Vector4(0, 0, 1, 1)
	},
	{
		Radius = 6.7,
		HalfExtent = Vector4(10.8, 6.7, 12.6, 0),
		Center = Vector4(0, 4, -2, 1)
	},
	[14] = {
		Radius = 5.7,
		HalfExtent = Vector4(5.9, 5.9, 5.7, 0),
		Center = Vector4(0, 2, 4, 1)
	},
	[4] = {
		Radius = 8,
		HalfExtent = Vector4(8, 24, 8, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[5] = {
		Radius = 8,
		HalfExtent = Vector4(8, 24, 8, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[18] = {
		Radius = 7,
		HalfExtent = Vector4(18, 7, 7, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[19] = {
		Radius = 7,
		HalfExtent = Vector4(18, 7, 7, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[10] = {
		HalfExtent = Vector4(5, 5, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[11] = {
		HalfExtent = Vector4(5, 5, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[7] = {
		HalfExtent = Vector4(6, 7, 11, 0),
		Center = Vector4(0, 0, 0)
	},
	[8] = {
		HalfExtent = Vector4(6, 7, 11, 0),
		Center = Vector4(0, 0, 0)
	},
	[15] = {
		Radius = 7,
		HalfExtent = Vector4(20, 7, 7, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[16] = {
		Radius = 7,
		HalfExtent = Vector4(20, 7, 7, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[21] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[22] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[12] = {
		Radius = 6,
		HalfExtent = Vector4(6, 6, 6, 0),
		Center = Vector4(0, -4, 0, 1)
	},
	[13] = {
		Radius = 6,
		HalfExtent = Vector4(6, 6, 6, 0),
		Center = Vector4(0, -4, 0, 1)
	},
	[20] = {
		Radius = 11,
		HalfExtent = Vector4(11, 13, 11, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[17] = {
		Radius = 3.8,
		HalfExtent = Vector4(4.8, 3.8, 4.9, 0),
		Center = Vector4(0, 1, 3, 1)
	},
	[6] = {
		Radius = 6.1,
		HalfExtent = Vector4(9.1, 6.1, 12.2, 0),
		Center = Vector4(0, 3, -1, 1)
	},
	[9] = {
		HalfExtent = Vector4(16, 21, 21, 0),
		Center = Vector4(0, 0, 0, 1)
	}
}
local SurfNTurf_Collisions = {
	[0] = {
		Radius = 16,
		HalfExtent = Vector4(16, 21, 16, 0),
		Center = Vector4(0, 3, 0, 1)
	},
	{
		Radius = 9,
		HalfExtent = Vector4(9, 27, 9, 0),
		Center = Vector4(0, 0, 1, 1)
	},
	{
		Radius = 9,
		HalfExtent = Vector4(9, 27, 9, 0),
		Center = Vector4(0, 0, 1, 1)
	},
	{
		Radius = 6.7,
		HalfExtent = Vector4(10.8, 6.7, 12.6, 0),
		Center = Vector4(0, 4, -2, 1)
	},
	[14] = {
		Radius = 5.7,
		HalfExtent = Vector4(5.9, 5.9, 5.7, 0),
		Center = Vector4(0, 2, 4, 1)
	},
	[4] = {
		Radius = 8,
		HalfExtent = Vector4(8, 24, 8, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[5] = {
		Radius = 8,
		HalfExtent = Vector4(8, 24, 8, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[18] = {
		Radius = 7,
		HalfExtent = Vector4(18, 7, 7, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[19] = {
		Radius = 7,
		HalfExtent = Vector4(18, 7, 7, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[10] = {
		HalfExtent = Vector4(5, 5, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[11] = {
		HalfExtent = Vector4(5, 5, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[7] = {
		HalfExtent = Vector4(6, 7, 11, 0),
		Center = Vector4(0, 0, 0)
	},
	[8] = {
		HalfExtent = Vector4(6, 7, 11, 0),
		Center = Vector4(0, 0, 0)
	},
	[15] = {
		Radius = 7,
		HalfExtent = Vector4(20, 7, 7, 0),
		Center = Vector4(-3, 0, 0, 1)
	},
	[16] = {
		Radius = 7,
		HalfExtent = Vector4(20, 7, 7, 0),
		Center = Vector4(3, 0, 0, 1)
	},
	[21] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[22] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[12] = {
		Radius = 6,
		HalfExtent = Vector4(6, 6, 6, 0),
		Center = Vector4(0, -2, -2, 1)
	},
	[13] = {
		Radius = 6,
		HalfExtent = Vector4(6, 6, 6, 0),
		Center = Vector4(0, -2, -2, 1)
	},
	[20] = {
		Radius = 11,
		HalfExtent = Vector4(11, 11, 18, 0),
		Center = Vector4(0, -3, 0, 1)
	},
	[17] = {
		Radius = 3.8,
		HalfExtent = Vector4(4.8, 3.8, 4.9, 0),
		Center = Vector4(0, 1, 3, 1)
	},
	[6] = {
		Radius = 6.1,
		HalfExtent = Vector4(9.1, 6.1, 12.2, 0),
		Center = Vector4(0, 3, -1, 1)
	},
	[9] = {
		HalfExtent = Vector4(16, 21, 21, 0),
		Center = Vector4(0, 0, 0, 1)
	}
}
local Kessler_Collisions = {
	[0] = {
		Radius = 19,
		HalfExtent = Vector4(19, 22, 19, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	{
		Radius = 14,
		HalfExtent = Vector4(14, 28, 14, 0),
		Center = Vector4(-2, 0, 1, 1)
	},
	{
		Radius = 14,
		HalfExtent = Vector4(14, 28, 14, 0),
		Center = Vector4(2, 0, 1, 1)
	},
	{
		Radius = 9,
		HalfExtent = Vector4(17, 8.3, 15, 0),
		Center = Vector4(0, 8, 2, 1)
	},
	[14] = {
		Radius = 5.1,
		HalfExtent = Vector4(12.3, 5.1, 11.5, 0),
		Center = Vector4(0, 0, 4, 1)
	},
	[4] = {
		Radius = 10,
		HalfExtent = Vector4(10, 25, 10, 0),
		Center = Vector4(0, 0, -2, 1)
	},
	[5] = {
		Radius = 10,
		HalfExtent = Vector4(10, 25, 10, 0),
		Center = Vector4(0, 0, -2, 1)
	},
	[18] = {
		Radius = 8,
		HalfExtent = Vector4(18, 8, 8, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[19] = {
		Radius = 8,
		HalfExtent = Vector4(18, 8, 8, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[10] = {
		HalfExtent = Vector4(5, 4, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[11] = {
		HalfExtent = Vector4(5, 4, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[7] = {
		HalfExtent = Vector4(6, 7, 12, 0),
		Center = Vector4(0, -4, 5, 1)
	},
	[8] = {
		HalfExtent = Vector4(6, 7, 12, 0),
		Center = Vector4(0, -4, 5, 1)
	},
	[15] = {
		Radius = 9,
		HalfExtent = Vector4(22, 9, 9, 0),
		Center = Vector4(-5, -3, -4, 1)
	},
	[16] = {
		Radius = 9,
		HalfExtent = Vector4(22, 9, 9, 0),
		Center = Vector4(5, -3, -4, 1)
	},
	[21] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[22] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[12] = {
		Radius = 8,
		HalfExtent = Vector4(8, 8, 8, 0),
		Center = Vector4(-5, 0, 0, 1)
	},
	[13] = {
		Radius = 8,
		HalfExtent = Vector4(8, 8, 8, 0),
		Center = Vector4(5, 0, 0, 1)
	},
	[20] = {
		Radius = 14,
		HalfExtent = Vector4(15, 17, 15, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[17] = {
		Radius = 3,
		HalfExtent = Vector4(3, 3, 3, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[6] = {
		Radius = 9,
		HalfExtent = Vector4(19.1, 8.3, 15.8, 0),
		Center = Vector4(0, 4, 0, 1)
	},
	[9] = {
		HalfExtent = Vector4(18, 23, 25, 0),
		Center = Vector4(0, 0, 0, 1)
	}
}
local Juggernaut_Collision = {
	[0] = {
		Radius = 19,
		HalfExtent = Vector4(19, 22, 19, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	{
		Radius = 14,
		HalfExtent = Vector4(14, 28, 14, 0),
		Center = Vector4(-2, 0, 1, 1)
	},
	{
		Radius = 14,
		HalfExtent = Vector4(14, 28, 14, 0),
		Center = Vector4(2, 0, 1, 1)
	},
	{
		Radius = 9,
		HalfExtent = Vector4(17, 8.3, 15, 0),
		Center = Vector4(0, 8, 2, 1)
	},
	[14] = {
		Radius = 5.1,
		HalfExtent = Vector4(12.3, 5.1, 11.5, 0),
		Center = Vector4(0, 0, 4, 1)
	},
	[4] = {
		Radius = 10,
		HalfExtent = Vector4(10, 25, 10, 0),
		Center = Vector4(0, 0, -2, 1)
	},
	[5] = {
		Radius = 10,
		HalfExtent = Vector4(10, 25, 10, 0),
		Center = Vector4(0, 0, -2, 1)
	},
	[18] = {
		Radius = 8,
		HalfExtent = Vector4(18, 8, 8, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[19] = {
		Radius = 8,
		HalfExtent = Vector4(18, 8, 8, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[10] = {
		HalfExtent = Vector4(5, 4, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[11] = {
		HalfExtent = Vector4(5, 4, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[7] = {
		HalfExtent = Vector4(6, 7, 12, 0),
		Center = Vector4(0, -4, 5, 1)
	},
	[8] = {
		HalfExtent = Vector4(6, 7, 12, 0),
		Center = Vector4(0, -4, 5, 1)
	},
	[15] = {
		Radius = 11,
		HalfExtent = Vector4(22, 11, 11, 0),
		Center = Vector4(-5, 0, -2, 1)
	},
	[16] = {
		Radius = 11,
		HalfExtent = Vector4(22, 11, 11, 0),
		Center = Vector4(5, 0, -2, 1)
	},
	[21] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[22] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[12] = {
		Radius = 8,
		HalfExtent = Vector4(8, 8, 8, 0),
		Center = Vector4(0, -3, 0, 1)
	},
	[13] = {
		Radius = 8,
		HalfExtent = Vector4(8, 8, 8, 0),
		Center = Vector4(0, -3, 0, 1)
	},
	[20] = {
		Radius = 14,
		HalfExtent = Vector4(15, 17, 15, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[17] = {
		Radius = 3,
		HalfExtent = Vector4(3, 3, 3, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[6] = {
		Radius = 9,
		HalfExtent = Vector4(19.1, 8.3, 15.8, 0),
		Center = Vector4(0, 4, 0, 1)
	},
	[9] = {
		HalfExtent = Vector4(18, 23, 25, 0),
		Center = Vector4(0, 0, 0, 1)
	}
}
local Junker_Collisions = {
	[0] = {
		Radius = 19,
		HalfExtent = Vector4(19, 22, 19, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	{
		Radius = 14,
		HalfExtent = Vector4(14, 28, 14, 0),
		Center = Vector4(-2, 0, 1, 1)
	},
	{
		Radius = 14,
		HalfExtent = Vector4(14, 28, 14, 0),
		Center = Vector4(2, 0, 1, 1)
	},
	{
		Radius = 9,
		HalfExtent = Vector4(17, 8.3, 15, 0),
		Center = Vector4(0, 8, 2, 1)
	},
	[14] = {
		Radius = 5.1,
		HalfExtent = Vector4(12.3, 5.1, 11.5, 0),
		Center = Vector4(0, 0, 4, 1)
	},
	[4] = {
		Radius = 10,
		HalfExtent = Vector4(10, 25, 10, 0),
		Center = Vector4(0, 0, -2, 1)
	},
	[5] = {
		Radius = 10,
		HalfExtent = Vector4(10, 25, 10, 0),
		Center = Vector4(0, 0, -2, 1)
	},
	[18] = {
		Radius = 8,
		HalfExtent = Vector4(18, 8, 8, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[19] = {
		Radius = 8,
		HalfExtent = Vector4(18, 8, 8, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[10] = {
		HalfExtent = Vector4(5, 4, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[11] = {
		HalfExtent = Vector4(5, 4, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[7] = {
		HalfExtent = Vector4(6, 7, 12, 0),
		Center = Vector4(0, -4, 5, 1)
	},
	[8] = {
		HalfExtent = Vector4(6, 7, 12, 0),
		Center = Vector4(0, -4, 5, 1)
	},
	[15] = {
		Radius = 11,
		HalfExtent = Vector4(22, 11, 11, 0),
		Center = Vector4(-5, 0, 0, 1)
	},
	[16] = {
		Radius = 11,
		HalfExtent = Vector4(22, 11, 11, 0),
		Center = Vector4(5, 0, 0, 1)
	},
	[21] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[22] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[12] = {
		Radius = 8,
		HalfExtent = Vector4(8, 8, 8, 0),
		Center = Vector4(-2, 0, 0, 1)
	},
	[13] = {
		Radius = 8,
		HalfExtent = Vector4(8, 8, 8, 0),
		Center = Vector4(2, 0, 0, 1)
	},
	[20] = {
		Radius = 14,
		HalfExtent = Vector4(15, 17, 15, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[17] = {
		Radius = 3,
		HalfExtent = Vector4(3, 3, 3, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[6] = {
		Radius = 9,
		HalfExtent = Vector4(19.1, 8.3, 15.8, 0),
		Center = Vector4(0, 4, 0, 1)
	},
	[9] = {
		HalfExtent = Vector4(18, 23, 25, 0),
		Center = Vector4(0, -2, 0, 1)
	}
}
local Squid_Collisions = {
	[0] = {
		Radius = 16,
		HalfExtent = Vector4(16, 21, 16, 0),
		Center = Vector4(0, 3, 0, 1)
	},
	{
		Radius = 9,
		HalfExtent = Vector4(9, 27, 9, 0),
		Center = Vector4(0, 0, 1, 1)
	},
	{
		Radius = 9,
		HalfExtent = Vector4(9, 27, 9, 0),
		Center = Vector4(0, 0, 1, 1)
	},
	{
		Radius = 6.7,
		HalfExtent = Vector4(10.8, 6.7, 12.6, 0),
		Center = Vector4(0, 4, -2, 1)
	},
	[14] = {
		Radius = 5.7,
		HalfExtent = Vector4(5.9, 5.9, 5.7, 0),
		Center = Vector4(0, 2, 4, 1)
	},
	[4] = {
		Radius = 8,
		HalfExtent = Vector4(8, 24, 8, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[5] = {
		Radius = 8,
		HalfExtent = Vector4(8, 24, 8, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[18] = {
		Radius = 7,
		HalfExtent = Vector4(18, 7, 7, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[19] = {
		Radius = 7,
		HalfExtent = Vector4(18, 7, 7, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[10] = {
		HalfExtent = Vector4(5, 5, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[11] = {
		HalfExtent = Vector4(5, 5, 6, 0),
		Center = Vector4(0, 0, 0, 1)
	},
	[7] = {
		HalfExtent = Vector4(6, 7, 11, 0),
		Center = Vector4(0, 0, 0)
	},
	[8] = {
		HalfExtent = Vector4(6, 7, 11, 0),
		Center = Vector4(0, 0, 0)
	},
	[15] = {
		Radius = 7,
		HalfExtent = Vector4(20, 7, 7, 0),
		Center = Vector4(-3, 0, 0, 1)
	},
	[16] = {
		Radius = 7,
		HalfExtent = Vector4(20, 7, 7, 0),
		Center = Vector4(3, 0, 0, 1)
	},
	[21] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(-4, 0, 0, 1)
	},
	[22] = {
		HalfExtent = Vector4(5, 5, 5, 0),
		Center = Vector4(4, 0, 0, 1)
	},
	[12] = {
		Radius = 6,
		HalfExtent = Vector4(6, 6, 6, 0),
		Center = Vector4(0, -2, -2, 1)
	},
	[13] = {
		Radius = 6,
		HalfExtent = Vector4(6, 6, 6, 0),
		Center = Vector4(0, -2, -2, 1)
	},
	[20] = {
		Radius = 11,
		HalfExtent = Vector4(11, 11, 18, 0),
		Center = Vector4(0, -3, 0, 1)
	},
	[17] = {
		Radius = 3.8,
		HalfExtent = Vector4(4.8, 3.8, 4.9, 0),
		Center = Vector4(0, 1, 3, 1)
	},
	[6] = {
		Radius = 6.1,
		HalfExtent = Vector4(9.1, 6.1, 12.2, 0),
		Center = Vector4(0, 3, -1, 1)
	},
	[9] = {
		HalfExtent = Vector4(14, 21, 21, 0),
		Center = Vector4(0, 0, 0, 1)
	}
}
slot27 = {
	DbDescriptor = {
		SortType = "IsDbElementBeforeBySortRank",
		CheckVersion = true
	}
}
slot28 = {}
slot29 = {
	Speed = 1000,
	Stamina = 20,
	Health = 500
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot28.AttributeDisplayBases = slot29
slot27.CommonElements = slot28
slot28 = {}
slot29 = {
	NameLocID = "CHARACTER_FAMILY_Junker",
	SortRank = 1,
	CharacterDifficulty = 1,
	CharacterMeshesList = {
		11,
		12,
		14
	}
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot30 = {
	BoosterRefillTime = 4,
	PlayerBoostCooldown = 6,
	MaxBodySpeedBooster = 900,
	PlayerMaxOxygen = 600,
	PlayerBoostTime = 6
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot29.CharacterAttributes = slot30
slot29.DbElementTags = {
	Release = true
}
slot29.Collisions = Junker_Collisions
slot28[3] = slot29
slot29 = {
	NameLocID = "CHARACTER_FAMILY_Juggernauts",
	SortRank = 2,
	CharacterDifficulty = 1,
	CharacterMeshesList = {
		17,
		1,
		2
	}
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot30 = {
	BoosterRefillTime = 4,
	PlayerBoostCooldown = 3,
	MaxBodySpeedBooster = 900,
	PlayerMaxOxygen = 500,
	PlayerBoostTime = 7
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot29.CharacterAttributes = slot30
slot29.DbElementTags = {
	Release = true
}
slot29.Collisions = Juggernaut_Collision
slot28[1] = slot29
slot29 = {
	NameLocID = "CHARACTER_FAMILY_Kessler",
	SortRank = 3,
	CharacterDifficulty = 2,
	CharacterMeshesList = {
		3,
		5,
		4
	}
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot30 = {
	BoosterRefillTime = 4,
	PlayerBoostCooldown = 4,
	MaxBodySpeedBooster = 1000,
	PlayerMaxOxygen = 450,
	PlayerBoostTime = 10
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot29.CharacterAttributes = slot30
slot29.DbElementTags = {
	Release = true
}
slot29.Collisions = Kessler_Collisions
slot28[2] = slot29
slot29 = {
	NameLocID = "CHARACTER_FAMILY_SurfNTur",
	SortRank = 4,
	CharacterDifficulty = 3,
	CharacterMeshesList = {
		6,
		10,
		16
	}
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot30 = {
	BoosterRefillTime = 10,
	PlayerBoostCooldown = 3,
	MaxBodySpeedBooster = 1100,
	PlayerMaxOxygen = 400,
	PlayerBoostTime = 7
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot29.CharacterAttributes = slot30
slot29.DbElementTags = {
	Release = true
}
slot29.Collisions = SurfNTurf_Collisions
slot28[4] = slot29
slot29 = {
	NameLocID = "CHARACTER_FAMILY_BuzzKil",
	SortRank = 5,
	CharacterDifficulty = 3,
	CharacterMeshesList = {
		7,
		8,
		15
	}
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot30 = {
	BoosterRefillTime = 10,
	PlayerBoostCooldown = 4,
	MaxBodySpeedBooster = 1200,
	PlayerMaxOxygen = 400,
	PlayerBoostTime = 6
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot29.CharacterAttributes = slot30
slot29.DbElementTags = {
	Release = true
}
slot29.Collisions = BuzzKill_Collisions
slot28[5] = slot29
slot29 = {
	NameLocID = "CHARACTER_FAMILY_GAAS",
	SortRank = 6,
	CharacterDifficulty = 2,
	CharacterMeshesList = {
		13,
		19
	}
}
slot30 = {
	BoosterRefillTime = 2.5,
	PlayerBoostCooldown = 6,
	MaxBodySpeedBooster = 950,
	PlayerMaxOxygen = 625,
	PlayerBoostTime = 4
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot29.CharacterAttributes = slot30
slot29.DbElementTags = {
	Release = true
}
slot29.Collisions = Squid_Collisions
slot28[6] = slot29
slot29 = {
	NameLocID = "CHARACTER_FAMILY_BGE",
	SortRank = 7,
	CharacterDifficulty = 2,
	CharacterMeshesList = {
		18
	}
}
slot30 = {
	BoosterRefillTime = 10,
	PlayerBoostCooldown = 3,
	MaxBodySpeedBooster = 1100,
	PlayerMaxOxygen = 400,
	PlayerBoostTime = 7
}

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

if assert(string.find(debug.getinfo(1, "Sl").source, "DB_") ~= nil, "We can't use this @define outside of a DB file") then
	-- Nothing
end

slot29.CharacterAttributes = slot30
slot29.DbElementTags = {
	BGE = true,
	Dev = true
}
slot29.Collisions = Squid_Collisions
slot28[7] = slot29
slot27.DbElements = slot28

return slot27
