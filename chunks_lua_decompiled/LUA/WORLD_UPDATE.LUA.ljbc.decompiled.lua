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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")

CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
Inputs = _CScript.S04260337395015127791801002349857(".\\LUA\\INPUTS.LUA")
ModePasAPas = false
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")

_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\LUYA.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\GROUND.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\IMPOSTOR.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\FLASHLIGHT.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\DIALOG_BOX_TEST.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\DIALOG_BOX_KEYBOARD.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\SUN.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\EARTH.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\SMOKES.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\SPARKS.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\LIGHTNINGS.LUA")
_CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\GRENADE_EXPLOSIONS.LUA")

local CollisionMatrix = {
	65,
	325,
	nil,
	32768,
	nil,
	nil,
	nil,
	16,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	8,
	[1024.0] = 0,
	[256.0] = 1,
	[4096.0] = 0,
	[32.0] = 0,
	[128.0] = 1,
	[1073741824.0] = 3009,
	[2048.0] = 961,
	[65536.0] = 7045,
	[131072.0] = 1,
	[262144.0] = 262144,
	[16384.0] = 0,
	[2097152.0] = 0,
	[4194304.0] = 4194309,
	[512.0] = 705
}

_EngineFuncs[175](CollisionMatrix)

if _CScript.S0980157656226505489813460234985703() then
	MOTION_DT = 0.011111111111111112
else
	MOTION_DT = 0.016666666666666666
end

local g = _CScript.S0012161490807920329185850234985703984251463("gravity") and -1000 or 0

_CScript.S0593024831158867892691250234985703984(Vector4(0, 0, g))
_CScript.S060708337479968499705726023498570398425146325278481994(16)
_CScript.S0609090434630748489008950234985703984251463252784819(1)
_CScript.S0592031268265728501063150234985703984251463252784819949573121546573(5)
_FFILocalFuncs[59](1, 1)
_FFILocalFuncs[59](2, 1)
_FFILocalFuncs[59](30, 2)
_FFILocalFuncs[59](31, 0)

TimeStartMotionSimulate = 0
TimeStopMotionSimulate = 0
local resp = _CScript.S04810117020501667100847302349857039842514632527848199(1)

_CScript.S0517027432006144272566720234985703984251463252784819949(1, resp, 1, 0, 0)
_CScript.S05181154118885781485354702349857039842514632527848(bit.bnot(bit.bor(1048576, 1073741824, 268435456, 8192)), 0)

function Pause(activePause)
	ModePasAPas = activePause ~= false
end

function WORLD_PRE_UPDATE()
	_EngineFuncs[353](WORLDIA, 11, TONEMAP_GetStat())
	_EngineFuncs[353](WORLDIA, 52, _CScript.S0002026875239545459278290234985())
	_EngineFuncs[387](25)
	_EngineFuncs[381](25)
	_EngineFuncs[387](50)
	_EngineFuncs[381](50)

	if go then
		_EngineFuncs[387](51)
		_EngineFuncs[381](51)
	end

	return go
end

function WORLD_UPDATE()
	TimeStartWorldUpdate = _CScript.S09231836102136961342571202349857039()

	_CScript.S022101462022744854911528023498570398425146()

	MOTION_DT = _CScript.S0920048163272665575829650234985703984() / 1000

	if go then
		_EngineFuncs[387](75)
		_EngineFuncs[387](80)
		_EngineFuncs[381](75)
		_EngineFuncs[387](100)
		_EngineFuncs[387](125)
		_EngineFuncs[381](100)
	end

	_EngineFuncs[387](150, go)
	_EngineFuncs[381](150)

	if go then
		_CScript.S057815581182592766678180023498570398425146(MOTION_DT)
	elseif EditorMode then
		_EngineFuncs[359](RENDERDEBUG, "RenderDebugSetDefault", "ignoreDebugRenderMode", not go)
		_EngineFuncs[387](160)
		_EngineFuncs[381](160)
		_EngineFuncs[359](WORLDIA, "UpdateEditor")
		_EngineFuncs[359](RENDERDEBUG, "RenderDebugSetDefault", "ignoreDebugRenderMode", false)
	end

	if go then
		_EngineFuncs[353](WORLDIA, 9, _EngineFuncs[352](WORLDIA, 9) + _CScript.S0920048163272665575829650234985703984())
		_EngineFuncs[381](80)
		_EngineFuncs[380](190)

		TimeStartMotionSimulate = _CScript.S09231836102136961342571202349857039()

		if _EngineFuncs[379]() ~= 1 then
			_CScript.S06331721971218646558324702349857039(MOTION_DT)
		end

		TimeStopMotionSimulate = _CScript.S09231836102136961342571202349857039()

		_EngineFuncs[387](176)
		_EngineFuncs[381](176)
		_EngineFuncs[387](175)
		_EngineFuncs[387](177)
		_EngineFuncs[381](175)
		_EngineFuncs[387](179)
		_EngineFuncs[381](179)
		_EngineFuncs[387](180)
		_EngineFuncs[381](180)
		_EngineFuncs[387](181)
		_EngineFuncs[381](181)
		_EngineFuncs[381](177)
		_EngineFuncs[381](125)
	elseif EditorMode then
		_EngineFuncs[359](WORLDIA, "WORLD_AI_Update", EditorMode)
	end

	_EngineFuncs[380](190)
	_EngineFuncs[173](not go)

	go = not ModePasAPas
	local camera = _EngineFuncs[354](CameraLua)
	EditorMode = not camera.IsGameMode

	if EditorMode then
		go = not camera.IsPaused
	end

	_CScript.S0222048100143099206190150234985703984251()

	TimeStopWorldUpdate = _CScript.S09231836102136961342571202349857039()
end

TimeStartWorldUpdate = 0
TimeStopWorldUpdate = 0

function WORLD_POSTUPDATE()
	_EngineFuncs[353](WORLDIA, 17, {
		TimeWorld = TimeStopWorldUpdate - TimeStartWorldUpdate,
		TimeMotionSimulate = TimeStopMotionSimulate - TimeStartMotionSimulate
	})
	_EngineFuncs[359](WORLDIA, "WORLD_AI_EndFrame", EditorMode)
end

function IsLoadingFinished()
	return _CScript.S0427097092706268675145110234985703984251(RENDERDEBUG) and _CScript.S0427097092706268675145110234985703984251(CameraLua) and _CScript.S0427097092706268675145110234985703984251(WORLDIA) and _CScript.S0427097092706268675145110234985703984251(Inputs)
end

_EngineFuncs[377](1, "WORLD_UPDATE", 1)
