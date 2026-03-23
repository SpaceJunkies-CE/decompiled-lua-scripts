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

local MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
local SkinID = nil

function SKIN_Preload()
	if not this.ForbidSkin then
		SkinID = this.SkinID
	end
end

function SKIN_Init()
	if not this.ForbidSkin then
		if SkinID then
			_EngineFuncs[356](MAN_FX, "ApplySkinID", this.SceneMediaIndex, SkinID)
		end

		if NetProxy then
			NetProxy.SkinID = SkinID or 0

			AddCallbackOnNetProxyChange(SKIN_OnSkinID, "SkinID")
		end
	end
end

function SKIN_SetSkinID(skinID)
	if skinID ~= SkinID and not this.ForbidSkin then
		_EngineFuncs[356](MAN_FX, "ApplySkinID", this.SceneMediaIndex, skinID)

		SkinID = skinID

		if NetProxy then
			NetProxy.SkinID = skinID or 0
		end
	end
end

function SKIN_GetSkinID()
	return SkinID
end

function SKIN_OnSkinID()
	if not this.ForbidSkin then
		SkinID = NetProxy.SkinID ~= 0 and NetProxy.SkinID or nil

		_EngineFuncs[356](MAN_FX, "ApplySkinID", this.SceneMediaIndex, SkinID)
	end
end

LIB_AddToInit(SKIN_Init)
LIB_AddToPreload(SKIN_Preload)
