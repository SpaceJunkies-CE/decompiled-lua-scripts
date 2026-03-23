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

Inputs = {}
InputsDesc = nil
InputLinks = {}
InputCallbacks = {}
OutputCallbacks = {}
Outputs = {}
OutputsDesc = nil

function AddInput(_name, _callback, _type)
	InputsDesc = InputsDesc or {}
	Inputs[_name] = _callback
	InputsDesc[_name] = _type or ""
	InputLinks[_name] = {}
end

function AddOutput(_name, _type)
	OutputsDesc = OutputsDesc or {}
	Outputs[_name] = {}
	OutputsDesc[_name] = {
		Type = _type or ""
	}
end

function CallOutput(_name, _value)
	for _, output in ipairs(Outputs[_name]) do
		output(_value)
	end
end

function LinkOutput(_name, _lua, _slot)
	if Outputs[_name] == nil then
		_EngineFuncs[351](string.format("The output \"%s\" doesn't exist for the AI \"%s\", can't create the link", _name, this.LUA))

		return
	end

	local inputType = _EngineFuncs[357](_lua, "InputsDesc", _slot)

	table.insert(OutputsDesc[_name], {
		Dest = _lua,
		Slot = _slot
	})

	if inputType == "reference" then
		_EngineFuncs[359](_lua, "Inputs", _slot, _CScript.S03770792633994897650922102349857039842514())
		table.insert(Outputs[_name], function ()
			return
		end)
	else
		table.insert(Outputs[_name], function (_value)
			_EngineFuncs[356](_lua, "Inputs", _slot, _value)
		end)
		_EngineFuncs[359](_lua, "InputLinked", _slot, _CScript.S03770792633994897650922102349857039842514())
	end

	if OutputCallbacks[_name] ~= nil then
		OutputCallbacks[_name](_lua)
	end
end

function RemoveLink(_name, _lua, _slot)
	if OutputsDesc then
		for index, output in ipairs(OutputsDesc[_name]) do
			if output.Dest == _lua and output.Slot == _slot then
				table.remove(Outputs[_name], index)
				table.remove(OutputsDesc[_name], index)

				return
			end
		end
	end
end

function OnInputLinked(_slot, _callback)
	InputCallbacks[_slot] = InputCallbacks[_slot] or {}
	InputCallbacks[_slot].onLinked = _callback
end

function OnOutputLinked(_slot, _callback)
	OutputCallbacks[_slot] = _callback
end

function OnInputUnlinked(_slot, _callback)
	InputCallbacks[_slot] = InputCallbacks[_slot] or {}
	InputCallbacks[_slot].onUnlinked = _callback
end

function InputLinked(_slot, _outputLua)
	table.insert(InputLinks[_slot], _outputLua)

	if InputCallbacks[_slot] ~= nil and InputCallbacks[_slot].onLinked ~= nil then
		InputCallbacks[_slot].onLinked(_outputLua)
	end
end

function InputUnlinked(_slot, _outputLua)
	for index, value in ipairs(InputLinks[_slot]) do
		if value == _outputLua then
			table.remove(InputLinks[_slot], index)

			if InputCallbacks[_slot] ~= nil and InputCallbacks[_slot].onUnlinked ~= nil then
				InputCallbacks[_slot].onUnlinked(_outputLua)
			end

			return
		end
	end
end
