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

MODECAST = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\MODECAST.LUA")
RENDEROUTLINE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_OUTLINE.LUA")
GRAPHICLISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
RENDERDEBUG = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDER_DEBUG.LUA")
LIV = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\LIV.LUA")
MIRROR = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\MIRROR.LUA")
PARTICLES = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES.LUA")
PARTICLES_NEW = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES_NEW.LUA")
GRASS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRASS.LUA")
WORLDAI = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")

local function PrepareAdditionalRender(HeadMat)
	local target_size = _CScript.S021707539534492259773153023498570398()
	local half_render_w = target_size.x * 0.5
	local livw, livh = _EngineFuncs[359](LIV, "RenderLIV", half_render_w, target_size.y)
	local mirror_max_h = target_size.y - livh

	_EngineFuncs[359](MIRROR, "ProcessScreen", HeadMat, half_render_w, mirror_max_h)
end

FreezeAllProcessed = false

function FreezeAllInternal(TXT, go, modeSpectator, EditorMode, HeadMat, ENABLE_AGGREGATE, modeSimpleViewPicking)
	if not _CScript.S03701129948986181191568602349857039842514() then
		return
	end

	_CScript.S01130838515031865401393502349857039842514632527()
	PrepareAdditionalRender(HeadMat)

	if go or EditorMode then
		_CScript.S0037115301515475976860730234(FAST_LUMS_STACK)
		_CScript.S0037115301515475976860730234(SPOT_LUMS_STACK)
	end

	_CScript.S0037115301515475976860730234(SPRITEFARM_STACK)
	_CScript.S0037115301515475976860730234(LENS_FLARE_STACK)

	if EditorMode then
		_EngineFuncs[359](WORLDAI, "FreezeEditor")
	end

	if modeSpectator then
		_EngineFuncs[359](MODECAST, "MODECAST_RetreiveCameras")
	end

	SwapTheDirectLightShaftFog()
end

function FreezeAll(TXT, go, modeSpectator, EditorMode, HeadMat, ENABLE_AGGREGATE, modeSimpleViewPicking)
	if not FreezeAllProcessed then
		FreezeAllInternal(TXT, go, modeSpectator, EditorMode, HeadMat, ENABLE_AGGREGATE, modeSimpleViewPicking)
	end

	FreezeAllProcessed = false
end

_EngineFuncs[377](188, "FreezeAllInternal", 2147483648.0)
