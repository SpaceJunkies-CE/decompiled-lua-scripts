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

dofile(".\\LUA\\AI\\LIB_IO.LUA")

local Triggered, RemainingTriggersBeforeValidated, Running = nil

local function Reset()
	RemainingTriggersBeforeValidated = this.TriggersAmount or 2
end

function InitAI(object)
	this = object

	AddInput("Start", Started)
	AddInput("Stop", Stopped)
	AddOutput("Check")
	AddOutput("Success")
	AddOutput("Reminder")

	this.ValidationDelay = this.ValidationDelay or 0
	Running = false

	_EngineFuncs[377](100, "UpdateAI")
end

function Started()
	Reset()

	Running = true
	RemainingTriggersBeforeValidated = 0
	Triggered = true
	Delay = this.ValidationDelay
end

function Stopped()
	Running = false
end

function UpdateAI()
	if Running == true then
		local playerLUA = _EngineFuncs[352](this.World, 44)

		if playerLUA ~= nil then
			local playerIsBoosting = (_EngineFuncs[352](this.World, 7) or 0) > 0

			if playerIsBoosting then
				local playerBoostGaugeLevel = _EngineFuncs[357](playerLUA, "GetBoostRatio")

				if this.MaxBoostGaugeLevel < playerBoostGaugeLevel then
					playerIsBoosting = false
				end
			end

			if playerIsBoosting then
				if Delay > 0 then
					playerIsBoosting = false
					Delay = Delay - _CScript.S0920048163272665575829650234985703984() * 0.001
				end
			else
				Delay = this.ValidationDelay
			end

			if playerIsBoosting then
				ReminderDelay = this.ReminderDelay
			elseif ReminderDelay then
				if ReminderDelay > 0 then
					ReminderDelay = ReminderDelay - _CScript.S0920048163272665575829650234985703984() * 0.001
				else
					ReminderDelay = nil

					CallOutput("Reminder")
				end
			end

			if playerIsBoosting ~= Triggered then
				if playerIsBoosting then
					RemainingTriggersBeforeValidated = RemainingTriggersBeforeValidated - 1
				end

				Triggered = playerIsBoosting

				if RemainingTriggersBeforeValidated <= 0 then
					if Triggered then
						CallOutput("Success")
					else
						CallOutput("Check")
						Reset()
					end
				end
			end
		end
	end
end
