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

math.randomseed(_CScript.S09231836102136961342571202349857039())

local MuzzleList = {}
local counter = 0

function SetIsMuzzle(scene, object, color, optionalTimeDisplayed, optionalSizeRatioChange)
	local finalTimeDisplayed = optionalTimeDisplayed or 25
	local newMuzzle = {
		Scene = scene,
		Object = object,
		Timer = finalTimeDisplayed,
		TimeDisplayed = finalTimeDisplayed,
		SizeRatioChange = optionalSizeRatioChange or 0.4
	}

	_FFILocalFuncs[103](scene, object, true)
	_FFILocalFuncs[213](scene, object, 0, _FFILocalFuncs[203]() - color)
	_FFILocalFuncs[213](scene, object, 2, Vector4(0, 0, 0, 1))

	counter = counter + 1
	MuzzleList[counter] = newMuzzle

	return counter
end

function TriggerMuzzle(id, isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "TriggerMuzzle", id, true)
	end

	local muzzle = MuzzleList[id]

	_FFILocalFuncs[103](muzzle.Scene, muzzle.Object, false)

	local newMatrix = _FFILocalFuncs[150](_FFILocalFuncs[97](muzzle.Scene, muzzle.Object)) * (1 - muzzle.SizeRatioChange + 2 * muzzle.SizeRatioChange * math.random())

	_FFILocalFuncs[153](newMatrix, "I", math.random() * 2 * math.pi)
	_CScript.S0856056368962943671936970234985703984251(muzzle.Scene, muzzle.Object, newMatrix)
	_FFILocalFuncs[213](muzzle.Scene, muzzle.Object, 3, Vector4(2, 0, 0, 40 * TONEMAP_GetFixedStat()))

	muzzle.Timer = 0
end

function UpdateMuzzle()
	for muzzleId, muzzle in pairs(MuzzleList) do
		if muzzle.Timer < muzzle.TimeDisplayed then
			muzzle.Timer = muzzle.Timer + _CScript.S0920048163272665575829650234985703984()

			if muzzle.TimeDisplayed <= muzzle.Timer then
				_FFILocalFuncs[103](muzzle.Scene, muzzle.Object, true)
			end
		end
	end
end

MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")

function AddMuzzle(Params)
	_EngineFuncs[356](MAN_FX, "AddMuzzle", Params)
end
