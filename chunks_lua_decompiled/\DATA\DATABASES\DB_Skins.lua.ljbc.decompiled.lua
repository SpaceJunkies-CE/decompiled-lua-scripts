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
	DbElements = {
		{
			NameLocID = "SKIN_Military",
			Albedo = "./DATA/SKIN_PATTERNS/Military_albedo.jpg"
		},
		{
			NameLocID = "SKIN_Leopard",
			Albedo = "./DATA/SKIN_PATTERNS/Leopard_albedo.jpg",
			Tiling = Vector4(0.75, 0.75, 0, 0)
		},
		{
			NameLocID = "SKIN_Rainbow",
			Albedo = "./DATA/SKIN_PATTERNS/Rainbow_albedo.jpg",
			AlbedoMultiplier = Vector4(1, 1, 1, 0)
		},
		{
			NameLocID = "SKIN_Black",
			Albedo = "./DATA/Assets/TextureBank/Colours/02.png",
			AlbedoMultiplier = Vector4(1, 1, 1, 0)
		},
		{
			NameLocID = "SKIN_White",
			Albedo = "./DATA/Assets/TextureBank/Colours/08.png",
			AlbedoMultiplier = Vector4(1, 1, 1, 0)
		},
		{
			NameLocID = "SKIN_Gold",
			Albedo = "./DATA/Assets/TextureBank/Colours/yellow.png",
			Prender = "./DATA/Assets/TextureBank/Colours/10.png",
			PrenderMultiplier = Vector4(0.8, 0.25, 0, 0.1)
		},
		{
			NameLocID = "SKIN_Illum",
			Albedo = "./DATA/Assets/TextureBank/Colours/yellow_bonus.png",
			Prender = "./DATA/Assets/TextureBank/Colours/prenderillum_01.png",
			PrenderMultiplier = Vector4(1, 1, 1, 0.15)
		}
	}
}
