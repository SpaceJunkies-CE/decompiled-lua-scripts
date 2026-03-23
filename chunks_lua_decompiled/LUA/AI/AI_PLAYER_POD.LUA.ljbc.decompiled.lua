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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")

MAX_VAL = 0.4
MIN_VAL = 0.5
LightTimer = -1

function PreloadAI(object)
	Curves = MEDIA_Preload("./DATA/CURVES/PLAYER_POD.crv")
end

function InitAI(object)
	this = object
	this.PeerID = this.PeerID or 0

	_EngineFuncs[377](245, "OnPlayerConnect")
	_EngineFuncs[377](268, "OnPlayerDisconnect")

	CurvePulseIDX = _CScript.S0051030082172959935313410234985703(Curves, "Pulse")
	CableIDX = _EngineFuncs[272](this.SceneMediaIndex, "Spawner_CABLE")

	_FFILocalFuncs[213](this.SceneMediaIndex, CableIDX, 4, Vector4(0, 0, 0, 0))
	_FFILocalFuncs[213](this.SceneMediaIndex, CableIDX, 5, Vector4(1, 1, 1, 3))
end

LIGHT_TIME_1 = 100
LIGHT_TIME_2 = 400
LIGHT_TIME_3 = 1000
LIGHT_TIME = 1
Step = 0

function OnPlayerConnect(PeerID)
	if this.PeerID == PeerID then
		LightTimer = LIGHT_TIME_1
		LIGHT_TIME = LIGHT_TIME_1
		Step = 0

		_EngineFuncs[377](100, "UpdateAI")
	end
end

function OnPlayerDisconnect(PeerID)
	if this.PeerID == PeerID then
		LightTimer = LIGHT_TIME_3
		LIGHT_TIME = LIGHT_TIME_3
		Step = 3

		_EngineFuncs[377](100, "UpdateAI")
	end
end

function UpdateAI()
	if LightTimer > 0 then
		LightTimer = LightTimer - _CScript.S0920048163272665575829650234985703984()

		if LightTimer <= 0 then
			_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "UpdateAI")
		end

		local nT = math.min(math.max(0, 1 - LightTimer / LIGHT_TIME), 1)
		local lightValue = 0

		if Step == 0 then
			lightValue = MAX_VAL * nT
		elseif Step == 1 then
			lightValue = (MIN_VAL - MAX_VAL) * nT + MAX_VAL
		else
			lightValue = math.max(0, -MAX_VAL * nT + MAX_VAL)
		end

		_FFILocalFuncs[213](this.SceneMediaIndex, CableIDX, 4, lightValue * Vector4(1, 1, 1, 1))
	end
end
