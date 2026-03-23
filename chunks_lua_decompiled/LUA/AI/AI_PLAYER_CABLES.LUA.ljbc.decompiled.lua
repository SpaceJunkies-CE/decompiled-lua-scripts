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

dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")

local PlayerCableShader = _EngineFuncs[292]([[
	#define LIMIT FBX_vector0.x
	float isON = step(LIMIT, TexCoord.x);

	float4 R = float4(0.0035, 0.7 * 0.09, 1 * 0.09, 1) * isON + (1 - isON) * float4(0, 0, 0, 1);
	R *= 1.5;
	R.a = (1 - isON);
	RETURN(R);
]])

function PreloadAI()
	return MediasToPreload
end

function InitAI(object)
	this = object

	AddInput("On", OnTurnOn)

	ObjectIDX = _EngineFuncs[272](this.SceneMediaIndex, "Neon_spawner_CABLE")

	_FFILocalFuncs[105](this.SceneMediaIndex, ObjectIDX, 2)
	_CScript.S08620667089072943714790102349857039842514632527(this.SceneMediaIndex, ObjectIDX, PlayerCableShader, Shader_Transp)
	_FFILocalFuncs[213](this.SceneMediaIndex, ObjectIDX, 0, Vector4(1))
end

local NT = 0

function OnTurnOn()
	NT = 1

	_EngineFuncs[377](100, "UpdateAI")
end

function UpdateAI()
	if NT > 0.005 then
		if NT <= 0.005 then
			_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "UpdateAI")
		end

		NT = _CScript.S026414473385570074520150023498(NT, 0, 1 - math.pow(0.12, _CScript.S0920048163272665575829650234985703984() * 0.001))

		_FFILocalFuncs[213](this.SceneMediaIndex, ObjectIDX, 0, Vector4(NT))
	end
end
