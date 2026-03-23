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

function AddDecalFunctionBySpool(functionID, spool)
	AskDecalFunction(0, functionID, spool)
end

function AddDecal(type, doesSnapOnObject, position, normal, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags)
	local source = _CScript.S03770792633994897650922102349857039842514()

	AskDecalFunction(4, type, doesSnapOnObject, position, normal, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
end

function AddDecalWithDirection(type, doesSnapOnObject, position, normal, direction, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags)
	local source = _CScript.S03770792633994897650922102349857039842514()

	AskDecalFunction(5, type, doesSnapOnObject, position, normal, direction, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
end

function AddSphericalDecal(type, doesSnapOnObject, position, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags)
	local source = _CScript.S03770792633994897650922102349857039842514()

	AskDecalFunction(6, type, doesSnapOnObject, position, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
end

function RemoveDecals(type)
	local source = _CScript.S03770792633994897650922102349857039842514()

	AskDecalFunction(7, type, source)
end

function RegisterSpecialDecalForSource(type, textureOverride)
	local source = _CScript.S03770792633994897650922102349857039842514()

	AskDecalFunction(8, type, source, textureOverride)
end

function UnregisterSpecialDecalForSource(type)
	local source = _CScript.S03770792633994897650922102349857039842514()

	AskDecalFunction(9, type, source)
end
