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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")

function PreloadAI(object)
	GAME_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_GAME.LUA")
	MAN_SPAWN = MEDIA_Preload(".\\LUA\\AI\\MAN_SPAWN.LUA")

	return MediasToPreload
end

function GetReorientedMatrix(mat)
	local forward = nil

	if math.abs(mat.J.z) > 0.99 then
		forward = -mat.K:Clone()
	else
		forward = -mat.J:Clone()
	end

	local up = Vector4(0, 0, 1)
	local right = (up^forward):Normalize(true)
	forward = (right^up):Normalize(true)

	return Matrix(right, up, forward, mat.T)
end

function AddSpawner()
	local spawnerID = _EngineFuncs[359](MAN_SPAWN, "AddSpawner", this.Matrix, this.PlayerID, this.TeamID, this.RespawnOnly, this.Precise, this.MasterSpawner, this.MasterSpawnerBis, this.NetName)

	OnLuaEnd(function ()
		_EngineFuncs[359](MAN_SPAWN, "RemoveSpawner", spawnerID)
	end)
end

function InitAI(object)
	this = object
	this.Matrix = GetReorientedMatrix(this.Matrix)

	if this.Activable then
		AddInput("Activate", OnActivate)
	else
		AddSpawner()
	end

	_, _, EditorName = string.find(this.TemplateName, "([^/]*)$")
end

function OnActivate()
	_EngineFuncs[359](MAN_SPAWN, "ClearSpawners")
	AddSpawner()
end

function DrawEditor()
	local mat = GetReorientedMatrix(_FFILocalFuncs[99](this.EditorMediaIndex))
	EditPos = mat.T:Clone()
	EditPos.w = 1
	local cam = _EngineFuncs[352](this.World, 10)
	local dist = (cam.T - EditPos):Norm()
	EditPos.w = math.max(0.5, 1000 / dist)

	Draw2DText(EditPos, EditorName, Vector4(1, 1, 1, 1), false, Vector4(0))
	RenderDebugVector(mat.T, -mat.K * 100, Vector4(0, 1, 0, 1))
	RenderDebugSphere(mat.T, 200, Vector4(1, 1, 1, 0))
end
