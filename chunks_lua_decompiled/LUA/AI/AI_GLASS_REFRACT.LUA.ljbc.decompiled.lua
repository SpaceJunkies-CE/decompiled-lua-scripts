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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

GlassRefractShader = _EngineFuncs[292]([[
	// Compute noise.
	float2 uv0 = TexCoord*10 * FBX_vector0.z + FBX_vector0.x * float2(0.7,1);
	float2 uv1 = TexCoord*15 * FBX_vector0.z + FBX_vector0.x * float2(-0.8,-0.5);
	float2 noise = FETCH_B(tx0, uv0).xy;
	noise += FETCH_B(tx0, uv0).xy;

	// distortion
	float2 txd = TargetCoord + noise.xy * FBX_vector0.w * min(1, 25 / sqrt(abs(ScreenPos.z)));
	float4 refractPixel = LOAD(tx6, txd);
	refractPixel.w = 1;

	RETURN(refractPixel);
]])
local CurTime = 0

function PreloadAI(object)
	MyFBX = MEDIA_Preload(object.GlassFBX)
	RandomTex = MEDIA_Preload("Noise2D[W:32 H:32 C:N B:4].VOID")

	return MediasToPreload
end

function InitAI(object)
	this = object

	_CScript.S09141530780898188106153502349857039842514632(MyFBX, 1, 0, 0, RandomTex)
	_FFILocalFuncs[105](MyFBX, 0, 2)
	_EngineFuncs[286](MyFBX, this.Matrix)
	_EngineFuncs[377](100, "Update")
end

function Update()
	local dt = _CScript.S0920048163272665575829650234985703984() * 0.001
	CurTime = CurTime + dt

	if CurTime > 256 then
		CurTime = CurTime - 256
	end

	_FFILocalFuncs[213](MyFBX, 1, 0, Vector4(CurTime * this.RefractMoveSpeed, 0, 1 / this.RefractWaveLength, this.RefractStrength))
	AddFBXToScene_FinalDraw(MyFBX, GlassRefractShader)
end
