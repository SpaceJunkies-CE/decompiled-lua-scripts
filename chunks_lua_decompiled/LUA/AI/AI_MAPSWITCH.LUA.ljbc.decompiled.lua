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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")

local MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
local HUD_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")

function InitAI(object)
	this = object
	displayText = this.StartText
	Screen = _EngineFuncs[359](HUD_MANAGER, "CreateNewScreen", 50, Vector4(25, 50, -80), 2)
	ScreenText = _EngineFuncs[359](HUD_MANAGER, "ScreenAddText", Screen, "")

	OnLuaEnd(function ()
		_EngineFuncs[359](HUD_MANAGER, "DestroyScreen", Screen)
	end)
	AddInput("MapSwitch", MapSwitch)
	AddOutput("MapSwitchText")

	this.SndID = _CScript.S089407029592557573503077023498570398("Mapswitch." .. _CScript.S04490185084381500306389702349857039())

	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)

	SwitchSound = this.SwitchSound

	_EngineFuncs[377](100, "UpdateIA")
end

FADE_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FADE.LUA")

function MapSwitch()
	if CountDown == nil then
		CountDown = this.CountdownMs
		displayText = this.CountdownText

		if SwitchSound then
			_CScript.S089911207579056319704596023498570(this.SndID, SwitchSound)
		end

		_EngineFuncs[356](FADE_MANAGER, "FadeTo", 1, CountDown, "mapswitch")
	end
end

function UpdateIA()
	local text = nil

	if CountDown ~= nil then
		CountDown = CountDown - _CScript.S0920048163272665575829650234985703984()

		if CountDown < 0 then
			_EngineFuncs[359](this.World, "WORLD_AI_ChangeWorld", this.NextMap)

			CountDown = nil
		end
	else
		local blink = 4.5 * (1 + math.sin(_CScript.S09231836102136961342571202349857039() * 0.005))
	end
end

function End()
	_EngineFuncs[356](FADE_MANAGER, "StopFade", "mapswitch")
end
