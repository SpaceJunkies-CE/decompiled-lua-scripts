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

function BIGBIT_IsPresent(bigbit, nbit)
	local bitfield = math.floor(nbit / 32)
	local bitnum = nbit % 32
	local bitfieldval = bigbit[bitfield + 1]

	if bitfieldval then
		return bit.band(bitfieldval, 2^bitnum) ~= 0
	else
		return false
	end
end

function BIGBIT_Set(bigbit, nbit, val)
	local bitfield = math.floor(nbit / 32)
	local bitnum = nbit % 32
	local bitfieldval = bigbit[bitfield + 1]

	if bitfieldval then
		if val then
			bigbit[bitfield + 1] = bit.bor(bitfieldval, 2^bitnum)
		else
			bigbit[bitfield + 1] = bit.band(bitfieldval, bit.bnot(2^bitnum))
		end
	else
		bigbit[bitfield + 1] = val and 2^bitnum or nil
	end
end

function BIGBIT_GetAt(bb, index)
	local result = bb[index]

	if result == nil then
		return 0
	end

	return result
end

function BIGBIT_AreSame(bb1, bb2)
	for k, v in pairs(bb1) do
		if v ~= BIGBIT_GetAt(bb2, k) then
			return false
		end
	end

	for k, v in pairs(bb2) do
		if v ~= BIGBIT_GetAt(bb1, k) then
			return false
		end
	end

	return true
end

function BIGBIT_And(bb1, bb2)
	local result = {}

	for k, v in pairs(bb1) do
		local band = bit.band(v, BIGBIT_GetAt(bb2, k))

		if band ~= 0 then
			result[k] = band
		end
	end

	for k, v in pairs(bb2) do
		if not result[k] then
			local band = bit.band(v, BIGBIT_GetAt(bb1, k))

			if band ~= 0 then
				result[k] = band
			end
		end
	end

	return result
end

function BIGBIT_Copy(bb)
	local result = {}

	for k, v in pairs(bb) do
		result[k] = v
	end

	return result
end
