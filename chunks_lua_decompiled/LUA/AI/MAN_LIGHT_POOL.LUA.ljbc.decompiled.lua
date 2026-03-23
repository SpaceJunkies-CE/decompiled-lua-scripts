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

LightPool = {}

function PoolAddLight(HKEY, Type, Dir, Pos, Color, FarClip, ShadowBuff, EmitInProbeLight, FallOff, GodRaysFactor, DoSpecular, ClippingVector)
	light = LightPool[HKEY]

	if light == nil then
		light = {}
		LightPool[HKEY] = light
	end

	if DoSpecular == nil then
		DoSpecular = true
	end

	if ShadowBuff == nil then
		ShadowBuff = true
	end

	if EmitInProbeLight == nil then
		EmitInProbeLight = true
	end

	if FallOff == nil then
		FallOff = 0.9
	end

	light.Type = Type
	light.Dir = Dir
	light.Pos = Pos
	light.Color = Color
	light.FarClip = FarClip
	light.ShadowBuff = ShadowBuff
	light.EmitInProbeLight = EmitInProbeLight
	light.FallOff = FallOff
	light.GodRaysFactor = GodRaysFactor
	light.DoSpecular = DoSpecular
	light.ClippingVector = ClippingVector

	if light.Type == 2 or light.Type == 3 then
		light.Pos.w = FarClip
	end
end

function PoolRemoveLight(HKEY)
	LightPool[HKEY] = nil
end

function InitAI(object)
	_EngineFuncs[377](125, "UpdateAI")
	_EngineFuncs[377](160, "UpdateAI")
end

function UpdateAI()
	for HKEY, light in pairs(LightPool) do
		local lType = light.Type

		if lType == 2 or lType == 3 then
			AddFastLight(lType, light.Pos, light.Color, light.Dir, light.EmitInProbeLight, light.DoSpecular, light.ClippingVector)
		elseif lType == 1 then
			_EngineFuncs[391](SPOT_LUMS_STACK, HKEY, lType, light.Dir, light.Pos, light.Color, light.FarClip * SPOT_LENGTH_MUL, light.ShadowBuff, light.EmitInProbeLight, light.FallOff, light.GodRaysFactor)
		else
			_EngineFuncs[391](SPOT_LUMS_STACK, HKEY, lType, light.Dir, light.Pos, light.Color, light.FarClip, light.ShadowBuff, light.EmitInProbeLight, light.FallOff, light.GodRaysFactor)
		end
	end
end
