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

dofile(".\\LUA\\GLOBALHEADER.LUA")

GrassTime = 0
GrassParam = {}
GrassUserParam = {
	Vector4(0, 20, 5, 10),
	Vector4(0.04, 1.5, 0, 0),
	Vector4(0, 0, 0, 200),
	Vector4(0, 0, 0, 0),
	Vector4(0, 0, 0, 0),
	Vector4(0, 0, 0, 0)
}
GrassRippleFreq = 0.7

function SetGrassParameters()
	if #GrassParam > 0 then
		_FFILocalFuncs[183](GrassParam)
	end
end

function FreezeGrass()
	GrassParam = {}

	for k, v in pairs(GrassUserParam) do
		GrassParam[k] = GrassUserParam[k]:Clone()
	end

	GrassTime = GrassTime + 0.011111111111111112

	if GrassTime > 1024 then
		GrassTime = GrassTime - 1024
	end

	GrassParam[1].x = GrassTime * GrassRippleFreq
	GrassUserParam[2].z = 0
	GrassUserParam[3] = Vector4(0, 0, 0, 0)
	GrassUserParam[4] = Vector4(0, 0, 0, 0)
	GrassUserParam[5] = Vector4(0, 0, 0, 0)
	GrassUserParam[6] = Vector4(0, 0, 0, 0)
end

function Grass_AddSphere(position, radius)
	local count = GrassUserParam[2].z

	if count < 4 then
		count = count + 1
		GrassUserParam[count + 2] = Vector4(position.x, position.y, position.z, radius)
		GrassUserParam[2].z = count
	end
end

function Grass_SetRippleAmplitudes(ampli1, ampli2)
	GrassUserParam[1].y = ampli1
	GrassUserParam[1].z = ampli2
end

function Grass_SetRippleTimeFreq(freq)
	GrassRippleFreq = freq
end

function Grass_SetRippleSpatialFreqs(freq1, freq2)
	GrassUserParam[2].x = freq1
	GrassUserParam[2].y = freq2
end

function Grass_SetRippleVertical(freq)
	GrassUserParam[1].w = freq
end
