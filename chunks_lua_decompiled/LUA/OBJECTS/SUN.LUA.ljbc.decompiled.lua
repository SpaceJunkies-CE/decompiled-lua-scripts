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
dofile(".\\LUA\\TOOLS.LUA")

RenderLoop = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP.LUA")
GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
RenderLua = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
EARTH = _CScript.S04260337395015127791801002349857("./DATA/Assets/Background/Jupiter/Planet_01.fbx")
ScaleNear = 0.98
GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
SUN_ALPHA = 0
SUN_DIR_MAT = Matrix()
SUN_ROT_SPEED = 4e-06
SUN_COLOR = Vector4(1, 1, 1, 0.02)
SUN_GODRAY = 0.03
IS_ENABLE = true
DISPLAY_SUN = true
DISPLAY_EARTH = true

function SetParameters(sunMat, sunSpeed, sunEnable, earthEnable, sunColor, sunGodRays)
	SUN_DIR_MAT = sunMat or SUN_DIR_MAT
	SUN_ROT_SPEED = sunSpeed or SUN_ROT_SPEED
	SUN_COLOR = sunColor or SUN_COLOR
	SUN_GODRAY = sunGodRays or 1
	DISPLAY_SUN = sunEnable == nil or sunEnable
	DISPLAY_EARTH = earthEnable == nil or earthEnable
end

function SetEnable(sunEnable)
	DISPLAY_SUN = sunEnable == nil or sunEnable
end

function Update(go)
	go = true

	if DISPLAY_SUN then
		local dt = go and _CScript.S0920048163272665575829650234985703984() or 0
		SUN_DIR = SUN_DIR_MAT.K
		Horizon = 1
		local CamMat = _EngineFuncs[352](CameraLua, 0).CameraMat
		local V1 = EARTH_POSITION - CamMat.T

		AddLight(0, SUN_DIR, SUN_DIR * 1000000000, SUN_COLOR * SUN_STRENGHT * Horizon, 10000, true, true, nil, SUN_GODRAY)
	end

	if DISPLAY_EARTH then
		local CamMat = _EngineFuncs[352](CameraLua, 0).CameraMat

		if _CScript.S0427097092706268675145110234985703984251(EARTH) and CamMat then
			local PlanetMatrix = SUN_DIR_MAT:Clone()

			_FFILocalFuncs[153](PlanetMatrix, "X", -0.5)
			_FFILocalFuncs[153](PlanetMatrix, "Y", 0.5)

			HM = PlanetMatrix * EARTH_RADIUS * ScaleNear
			HM.T = EARTH_POSITION * ScaleNear + CamMat.T
			HM.T.w = 1

			_EngineFuncs[286](EARTH, HM)
			_EngineFuncs[359](GraphicLists, "AddFBXToScene", EARTH)
		end
	end
end

_EngineFuncs[377](100, "Update")
_EngineFuncs[377](160, "Update")
