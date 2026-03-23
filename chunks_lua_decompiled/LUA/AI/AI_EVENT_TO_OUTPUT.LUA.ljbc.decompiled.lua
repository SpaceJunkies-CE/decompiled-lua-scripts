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

function EventToOutput(event, eventStr)
	AddOutput(eventStr)

	local funcName = "On" .. eventStr

	_G[funcName] = function ()
		CallOutput(eventStr)
		_EngineFuncs[349]("[EVENT]", eventStr)
	end

	_EngineFuncs[377](event, funcName)
end

function IntputToEvent(event, eventStr)
	AddInput(eventStr, function ()
		_EngineFuncs[387](event)
	end)
end

function InitAI(object)
	this = object

	EventToOutput(193, "EVENT_GAME_COUNTDOWN")
	EventToOutput(194, "EVENT_GAME_START")
	EventToOutput(195, "EVENT_GAME_FINISHED")
	EventToOutput(201, "EVENT_MAP_LOADED")
	EventToOutput(268, "EVENT_PLAYER_UNREGISTERED")
	EventToOutput(200, "EVENT_MAP_FIRST_TIME_LOADED")
	EventToOutput(197, "EVENT_MENU_ENTER")
	EventToOutput(198, "EVENT_MENU_EXIT")
	EventToOutput(207, "EVENT_TUTO_START")
	EventToOutput(271, "EVENT_BOOTCAMP_MANY_FAILS")
	EventToOutput(208, "EVENT_TUTO_FIRSTWATCHPULSE")
	EventToOutput(209, "EVENT_ARMORYTABLET_ACTIVATED")
	IntputToEvent(272, "EVENT_BOOTCAMP_RESET_FAILS")
	IntputToEvent(273, "EVENT_START_GAME")
	IntputToEvent(291, "EVENT_TUTO_EMPTY_GUN")
	IntputToEvent(301, "EVENT_SPAWN_BOT")
end
