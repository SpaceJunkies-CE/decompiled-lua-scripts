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

function Curve2D_Clamped(x, Desc, Offset)
	x = math.max(0, math.min(1, x))
	Offset = Offset or 0
	local i = 1

	while Desc[i + 1] and Desc[i + 1][1] <= x do
		i = i + 1
	end

	if not Desc[i + 1] then
		return Desc[i][2]
	end

	local MinX = Desc[i][1]
	local MaxX = Desc[i + 1][1] or 1
	local MinY = Desc[i][2]
	local MaxY = Desc[i + 1][2] or 1
	local InnerD = MaxX - MinX
	local InnerV = (x - MinX) / InnerD
	local MinD = (Desc[i][4] or Desc[i][3]) * InnerD
	local MaxD = Desc[i + 1][3] * InnerD
	local InnerVSqr = InnerV * InnerV
	local Res = math.min(1, math.max(0, InnerVSqr * InnerV * (2 * MinY + MinD - MaxY * 2 + MaxD) + InnerVSqr * (-3 * MinY - 2 * MinD + 3 * MaxY - MaxD) + InnerV * MinD + MinY)) + Offset

	return Res
end

function DoLoop()
	_FFILocalFuncs[178]()
	_FFILocalFuncs[195]()
	_FFILocalFuncs[176]()
	_FFILocalFuncs[200](true, true)

	local FRAMBUFSIZEG = _CScript.S01100492263521379739287002349857039842()

	_FFILocalFuncs[200](true, true)
	_EngineFuncs[344]()

	local XStep = 0.001

	for x = 0, 1, XStep do
		local Vec = Vector4(0)
		Vec.x = FRAMBUFSIZEG.y * x
		Vec.y = FRAMBUFSIZEG.y * Curve2D_Clamped(x, {
			{
				0,
				0,
				1
			},
			{
				0.292,
				0.879,
				-0.043,
				-2.652
			},
			{
				1,
				1,
				1
			}
		})

		_FFILocalFuncs[191](Vec, Vector4(1, 1, 1, 1), "+")
	end
end
