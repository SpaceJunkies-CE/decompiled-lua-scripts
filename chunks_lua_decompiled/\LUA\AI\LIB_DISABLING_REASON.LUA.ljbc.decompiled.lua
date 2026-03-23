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

local DisplayDisablingReasons = 0
local PhysicDisablingReasons = 0

function InitDisablingReasonsLib()
	if NetProxy then
		NetProxy.DisplayDisablingReasons = DisplayDisablingReasons
		NetProxy.PhysicDisablingReasons = PhysicDisablingReasons

		AddCallbackOnNetProxyChange(OnDisplayDisablingReasons, "DisplayDisablingReasons")
		AddCallbackOnNetProxyChange(OnPhysicDisablingReasons, "PhysicDisablingReasons")
	end
end

LIB_AddToInit(InitDisablingReasonsLib)

function AddDisplayDisablingReasons(reasonFlags)
	if reasonFlags ~= 0 then
		SetDisplayDisablingReasonsBitfield(bit.bor(DisplayDisablingReasons, reasonFlags))
	end
end

function RemoveDisplayDisablingReasons(reasonFlags)
	if reasonFlags ~= 0 then
		SetDisplayDisablingReasonsBitfield(bit.band(bit.bnot(reasonFlags), DisplayDisablingReasons))
	end
end

function HasDisplayDisablingReasons(reasonFlags)
	return bit.band(reasonFlags, DisplayDisablingReasons) == reasonFlags
end

function IsDisplayDisabled()
	return DisplayDisablingReasons ~= 0
end

function SetDisplayDisablingReasons(reasonFlags, isSet)
	if isSet then
		AddDisplayDisablingReasons(reasonFlags)
	else
		RemoveDisplayDisablingReasons(reasonFlags)
	end
end

function SetDisplayDisablingReasonsBitfield(reasonFlags)
	local wasEnabled = DisplayDisablingReasons == 0
	local isEnabled = reasonFlags == 0
	DisplayDisablingReasons = reasonFlags

	if NetProxy then
		NetProxy.DisplayDisablingReasons = DisplayDisablingReasons
	end

	if wasEnabled ~= isEnabled and this.SceneId then
		if isEnabled then
			_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, true)
		else
			_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, false)
		end
	end
end

function OnDisplayDisablingReasons()
	SetDisplayDisablingReasonsBitfield(NetProxy.DisplayDisablingReasons)
end

function AddPhysicDisablingReasons(reasonFlags)
	if reasonFlags ~= 0 then
		SetPhysicDisablingReasonsBitfield(bit.bor(PhysicDisablingReasons, reasonFlags))
	end
end

function IsPhysicDisabled()
	return PhysicDisablingReasons ~= 0
end

function HasPhysicDisablingReasons(reasonFlags)
	return bit.band(reasonFlags, PhysicDisablingReasons) == reasonFlags
end

function RemovePhysicDisablingReasons(reasonFlags)
	if reasonFlags ~= 0 then
		SetPhysicDisablingReasonsBitfield(bit.band(bit.bnot(reasonFlags), PhysicDisablingReasons))
	end
end

function SetPhysicDisablingReasons(reasonFlags, isSet)
	if isSet then
		AddPhysicDisablingReasons(reasonFlags)
	else
		RemovePhysicDisablingReasons(reasonFlags)
	end
end

function SetPhysicDisablingReasonsBitfield(reasonFlags)
	local wasEnabled = PhysicDisablingReasons == 0
	local isEnabled = reasonFlags == 0
	PhysicDisablingReasons = reasonFlags

	if NetProxy then
		NetProxy.PhysicDisablingReasons = PhysicDisablingReasons
	end

	if wasEnabled ~= isEnabled and this.MotionID then
		if isEnabled then
			_EngineFuncs[212](this.MotionID, true)
			_EngineFuncs[210](this.MotionID, true)
		else
			_EngineFuncs[212](this.MotionID, false)
			_EngineFuncs[210](this.MotionID, false)
		end
	end
end

function OnPhysicDisablingReasons(reasonFlags)
	SetPhysicDisablingReasonsBitfield(NetProxy.PhysicDisablingReasons)
end
