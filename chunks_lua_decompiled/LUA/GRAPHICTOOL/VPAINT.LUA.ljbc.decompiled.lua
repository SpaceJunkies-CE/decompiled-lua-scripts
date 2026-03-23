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
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

local VPAINT_SHADER_HEADER = [[
	void ApplyVPaint(inout float4 albedo, inout float4 prender, float2 txc, float4 vertexColor)
	{
		txc = txc * Scene_vector0.xy;
		float mask = FETCH_B(Scene_texture2, txc).r;
		float paintFactor = vertexColor.r;//saturate(txc.r * 1.5);//
		paintFactor = saturate((mask * paintFactor + paintFactor)*(mask * paintFactor + paintFactor)*(mask * paintFactor + paintFactor));
		float4 paintAlbedo = FETCH_B(Scene_texture0, txc);
		albedo = lerp(albedo, paintAlbedo, paintFactor);
		float4 paintPrender = FETCH_B(Scene_texture1, txc);
		prender = lerp(prender, paintPrender, paintFactor);
	}

	#define OVERRIDE_ALBEDO_PRENDER ApplyVPaint(C, prender, TexCoord, VertexCol);
]]
ShaderVPaint = CreateShaderOpaqueVariant(VPAINT_SHADER_HEADER)
PaintAlbedo = _CScript.S04260337395015127791801002349857("./DATA/Assets/TextureBank/Generic/Natural/Ice_Dirty1/Tunnel_Wall_ICECAVEDarker_01_BaseColor.png")
PaintPrender = _CScript.S04260337395015127791801002349857("./DATA/Assets/Test/Tunnel_Wall_ICECAVE_01_Mprender3.tga")
PaintMask = _CScript.S04260337395015127791801002349857("./DATA/Assets/TextureBank/Generic/Natural/Ice_Dirty1/FrostMask.png")
Tiling = Vector4(1, 1, 0, 0)

function ApplyVPaint(Scene, ObjectIDX, ObjectName)
	_EngineFuncs[349]("##C499[VPAINT]##C999 ", "Apply vpaint on scene/object = ", Scene, "/", ObjectName)
	_CScript.S08620667089072943714790102349857039842514632527(Scene, ObjectIDX, ShaderVPaint, Shader_Opaque[1])
	_CScript.S0867062688769552188421350234985703984251463(Scene, 0, PaintAlbedo)
	_CScript.S0867062688769552188421350234985703984251463(Scene, 1, PaintPrender)
	_CScript.S0867062688769552188421350234985703984251463(Scene, 2, PaintMask)
	_CScript.S086813098043804875088019023498570398425146(Scene, 0, Tiling)
end
