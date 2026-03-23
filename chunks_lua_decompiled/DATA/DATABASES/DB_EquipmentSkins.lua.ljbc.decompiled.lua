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

return {
	DbDescriptor = {
		SortType = "IsDbElementBeforeByShopInfo",
		NeedShopInfo = true
	},
	DbElements = {
		{
			EquipmentID = 1,
			SkinID = 1
		},
		{
			EquipmentID = 1,
			SkinID = 2
		},
		{
			EquipmentID = 1,
			SkinID = 3
		},
		{
			EquipmentID = 1,
			SkinID = 4
		},
		{
			EquipmentID = 1,
			SkinID = 5
		},
		{
			EquipmentID = 1,
			SkinID = 6
		},
		{
			EquipmentID = 1,
			SkinID = 7
		},
		{
			EquipmentID = 2,
			SkinID = 1
		},
		{
			EquipmentID = 2,
			SkinID = 2
		},
		{
			EquipmentID = 2,
			SkinID = 3
		},
		{
			EquipmentID = 2,
			SkinID = 4
		},
		{
			EquipmentID = 2,
			SkinID = 5
		},
		{
			EquipmentID = 2,
			SkinID = 6
		},
		{
			EquipmentID = 2,
			SkinID = 7
		},
		{
			EquipmentID = 4,
			SkinID = 1
		},
		{
			EquipmentID = 4,
			SkinID = 2
		},
		{
			EquipmentID = 4,
			SkinID = 3
		},
		{
			EquipmentID = 4,
			SkinID = 4
		},
		{
			EquipmentID = 4,
			SkinID = 5
		},
		{
			EquipmentID = 4,
			SkinID = 6
		},
		{
			EquipmentID = 4,
			SkinID = 7
		},
		{
			EquipmentID = 5,
			SkinID = 1
		},
		{
			EquipmentID = 5,
			SkinID = 2
		},
		{
			EquipmentID = 5,
			SkinID = 3
		},
		{
			EquipmentID = 5,
			SkinID = 4
		},
		{
			EquipmentID = 5,
			SkinID = 5
		},
		{
			EquipmentID = 5,
			SkinID = 6
		},
		{
			EquipmentID = 5,
			SkinID = 7
		},
		{
			EquipmentID = 6,
			SkinID = 1
		},
		{
			EquipmentID = 6,
			SkinID = 2
		},
		{
			EquipmentID = 6,
			SkinID = 3
		},
		{
			EquipmentID = 6,
			SkinID = 4
		},
		{
			EquipmentID = 6,
			SkinID = 5
		},
		{
			EquipmentID = 6,
			SkinID = 6
		},
		{
			EquipmentID = 6,
			SkinID = 7
		},
		{
			EquipmentID = 7,
			SkinID = 1
		},
		{
			EquipmentID = 7,
			SkinID = 2
		},
		{
			EquipmentID = 7,
			SkinID = 3
		},
		{
			EquipmentID = 7,
			SkinID = 4
		},
		{
			EquipmentID = 7,
			SkinID = 5
		},
		{
			EquipmentID = 7,
			SkinID = 6
		},
		{
			EquipmentID = 7,
			SkinID = 7
		},
		{
			EquipmentID = 12,
			SkinID = 1
		},
		{
			EquipmentID = 12,
			SkinID = 2
		},
		{
			EquipmentID = 12,
			SkinID = 3
		},
		{
			EquipmentID = 12,
			SkinID = 4
		},
		{
			EquipmentID = 12,
			SkinID = 5
		},
		{
			EquipmentID = 12,
			SkinID = 6
		},
		{
			EquipmentID = 12,
			SkinID = 7
		},
		{
			EquipmentID = 21,
			SkinID = 1
		},
		{
			EquipmentID = 21,
			SkinID = 2
		},
		{
			EquipmentID = 21,
			SkinID = 3
		},
		{
			EquipmentID = 21,
			SkinID = 4
		},
		{
			EquipmentID = 21,
			SkinID = 5
		},
		{
			EquipmentID = 21,
			SkinID = 6
		},
		{
			EquipmentID = 21,
			SkinID = 7
		}
	}
}
