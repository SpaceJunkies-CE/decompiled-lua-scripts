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

TONEMAPPING = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\TONE_MAPPING.LUA")
GLASS_BLUR = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GLASS_BLUR.LUA")
GLOBAL_SCALE_X = 100
GLOBAL_SCALE_Y = 100
realscreenpercent = "W:%VR" .. tostring(GLOBAL_SCALE_Y) .. " H:%VR" .. tostring(GLOBAL_SCALE_X) .. " "
RENDER_TRANSPARENCY = true

function SetRENDER_TRANSPARENCY(RT)
	RENDER_TRANSPARENCY = RT
end

ZRENDER = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:1 T:3 Z:0 S:0 M:0 [ZRENDER] VOID")
Previous_ZRENDER = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:1 T:3 Z:0 S:0 M:0 [Previous ZRENDER] VOID")
VFRENDER = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:1 T:2 Z:0 S:0 M:0 [VFRENDER] VOID")
ACCUMRENDER = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:5 Z:13 S:0 M:0 [ACCUMRENDER] VOID")
ACCUMRENDER_COPY = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:5 Z:13 S:0 M:0 [ACCUMRENDER_COPY] VOID")
ACCUMRENDER_Previous = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:5 Z:0 S:0 M:0 [Previous ACCUMRENDER] VOID")
ACCUM_SPEC_RENDER = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:5 Z:0 S:0 M:0 [ACCUM_SPEC_RENDER] VOID")
ARENDER = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:0 Z:0 S:0 M:0 [ARENDER] VOID")
NRENDER = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:0 Z:0 S:0 M:0 [NRENDER] VOID")
NRENDER_COPY = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:0 Z:0 S:0 M:0 [NRENDER copy] VOID")
PRENDER = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:0 Z:0 S:0 M:0 [PRENDER] VOID")
CASCADE_SHADOWMAP_DEFERED = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\CASCADE_SHADOWMAP_DEFERED.LUA")
PROBELIGHTS_LUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PROBELIGHTS.LUA")
PARTICLES = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES.LUA")
PARTICLES_NEW = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES_NEW.LUA")
GRAPHICLISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
DETAIL_MAP = _CScript.S04260337395015127791801002349857(".\\DATA\\Assets\\TextureBank\\DetailMap\\DetailMap.txa")
ZBOXES = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\ZBOXES.LUA")
UIGrid = _CScript.S04260337395015127791801002349857(".\\DATA\\MAPS\\GRID.TGA")
FBX_LIST_BAG = _CScript.S04260337395015127791801002349857("[I] FBX_LIST.BAG")
FBX_LIST_BAG_2 = _CScript.S04260337395015127791801002349857("[I,I] FBX_LIST_2.BAG")
DrawWired = false
DRAW_GRID = 0
MRT_STRUCT = [[
 
#undef RETURN_TYPE
#pragma Target_IsR32(1)
struct RT__ {
	float4 albedo;
    float  z;
    float4 normale;
    float4 lightcoef;
    float4 Wpeed;
};
#define RETURN_TYPE RT__
]]

function RENDER_WORLD(ShaderToUSe, ShaderZPass, DrawOcclusionIndex, StaticOnly, IsProbe)
	if IsProbe then
		StaticOnly = true
	end

	if ComputeSpherify then
		_EngineFuncs[329](ComputeSpherify)
	end

	if DrawOcclusionIndex then
		_CScript.S0145124108741780723454720234985703984251463252(2, DrawOcclusionIndex)
	end

	local noZBoxes = _EngineFuncs[352](ZBOXES, 0)

	if noZBoxes then
		if StaticOnly then
			_EngineFuncs[326](8)
		end

		_FFILocalFuncs[93](FBX_LIST_BAG, ShaderToUSe, 1)
		_EngineFuncs[326]()
	else
		_EngineFuncs[326](8)
		_FFILocalFuncs[93](FBX_LIST_BAG, ShaderToUSe, 1)
		_EngineFuncs[326]()

		if not IsProbe then
			_EngineFuncs[357](ZBOXES, "Render", ShaderToUSe[1], DrawOcclusionIndex)
		end

		if not StaticOnly then
			_EngineFuncs[326](8, true)
			_FFILocalFuncs[93](FBX_LIST_BAG, ShaderToUSe, 1)
			_EngineFuncs[326]()
		end
	end

	if DrawOcclusionIndex then
		local L = _EngineFuncs[467]()
		local Z = _CScript.S0105070095851617249921360234985703984251463252()
		local V = _FFILocalFuncs[175]()

		_FFILocalFuncs[178](L[1])
		_CScript.S01541255087485613657120902349857039842514632527848(Z)
		_FFILocalFuncs[176](V)
		_CScript.S083103436507400935778750023498570398425146325(FBX_LIST_BAG, DrawOcclusionIndex)
		_CScript.S0879152842667475983554650234985703984(VISIBILITY_SECTOR, DrawOcclusionIndex)
		_CScript.S0879152842667475983554650234985703984(VISIBILITY_ZBOXES, DrawOcclusionIndex)
		_EngineFuncs[468](L)
		_CScript.S01541255087485613657120902349857039842514632527848(Z)
		_FFILocalFuncs[176](V)
	end

	_CScript.S0145124108741780723454720234985703984251463252(0, 0)

	if DrawWired and ShaderToUSe == Shader_Opaque then
		_EngineFuncs[327](true)
		_CScript.S08371834309960383823737002349857039(FBX_LIST_BAG, Shader_Opaque_EarthWired)
		_EngineFuncs[357](ZBOXES, "RenderWired", Shader_Opaque_EarthWired)
		_EngineFuncs[327](false)
	end

	_EngineFuncs[324]()
	_EngineFuncs[329](false)

	if DRAW_GRID ~= 0 then
		_EngineFuncs[317]()
		_CScript.S0891183274272391766701500234985703984(0, UIGrid)

		if ShaderToUSe == Shader_Opaque then
			_CScript.S01181055763692645060762502349857(Vector4(-400, -400, 400, 400), Shader_Opaque_Quad)
		else
			_CScript.S01181055763692645060762502349857(Vector4(-400, -400, 400, 400), ShaderToUSe[1])
		end
	end
end

function SetViewport(Viewport)
	_FFILocalFuncs[176](Viewport)
end

function SAVE_PREVIOUS_RENDER(Buffer, DynamicOO, Stereo_X4)
	_CScript.S0167054426215364986506080234985703984251("Save render")

	local ACCUMSIZE = _CScript.S043300792042873622743434023498570(ACCUMRENDER)
	local CopyViewViewport = Vector4(0, 0, ACCUMSIZE.x, ACCUMSIZE.y) * DynamicOO

	if Stereo_X4 then
		CopyViewViewport.x = CopyViewViewport.x * 0.5
	end

	if Buffer == nil then
		Buffer = ACCUMRENDER_Previous
	end

	_EngineFuncs[315](Buffer, ACCUMRENDER, CopyViewViewport)
	_CScript.S00811662285112949213103702349857039842()
end

function CLEAR_ALL()
	_FFILocalFuncs[178](ACCUMRENDER)
	_FFILocalFuncs[200](false, true)
	_FFILocalFuncs[178](ZRENDER)
	_FFILocalFuncs[200](true, false)
end

MyShaderViewportLayout = _EngineFuncs[292]("\t\tRETURN(0);\n")
MyShaderViewportLayoutInvert = _EngineFuncs[292]("\t\tif ((length(TexCoord-vector0.xy)<vector0.z)) discard;\n\t\tRETURN(0);\n")
BLINDER_RADIUS = 2

function setBlinder(radius)
	return
end

function RENDER_VIEWPORT_LAYOUT(Quad, Color, ProjVector, ModeDisc)
	_FFILocalFuncs[178](ACCUMRENDER)
	_FFILocalFuncs[195]()
	_CScript.S02071769971596940578820602349857039842514()

	local BLINDER_RADIUS_LOCAL = BLINDER_RADIUS

	_FFILocalFuncs[176]()

	if type(ProjVector) == "number" then
		ProjVector = Vector4(0)
	end

	ProjVector = ProjVector or Vector4(0)
	local CenterX = (ProjVector.x + ProjVector.z) * 0.5
	local CenterY = (ProjVector.y + ProjVector.w) * 0.5

	_CScript.S089301670716120038480552023498570398(0, Vector4(0.5 - CenterX, 0.5 - CenterY, BLINDER_RADIUS_LOCAL, 0))

	if _CScript.S0980157656226505489813460234985703() and Color > 2 then
		-- Nothing
	end

	_FFILocalFuncs[173](false, false)
	_FFILocalFuncs[172](true, false, Color)
	_CScript.S01181055763692645060762502349857(Quad, MyShaderViewportLayout)
end

function RENDER_OPAQUE(Viewport, ScreenViewport, SelfIllumStrength, ComputeZPass, DrawOcclusionIndex, IsProbeLight)
	_CScript.S0167054426215364986506080234985703984251("Render Opaque")
	_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, SelfIllumStrength))
	_CScript.S089301670716120038480552023498570398(1, Vector4(0, 0, 0, 0))
	_CScript.S02071769971596940578820602349857039842514()

	if ComputeZPass then
		_CScript.S0167054426215364986506080234985703984251("Z Pass")
		_FFILocalFuncs[178](ARENDER)
		_CScript.S01541255087485613657120902349857039842514632527848(ACCUMRENDER)
		_FFILocalFuncs[176](Viewport)
		_CScript.S02081439170481309821005802349857039842514(true, true)
		_FFILocalFuncs[173](true, true)
		_FFILocalFuncs[93](FBX_LIST_BAG, Shader_Opaque_ZPass, 1)
		_CScript.S02081439170481309821005802349857039842514(false, false)
		_CScript.S00811662285112949213103702349857039842()
	end

	_FFILocalFuncs[178](ARENDER)
	_FFILocalFuncs[177](ZRENDER)
	_FFILocalFuncs[177](NRENDER)
	_FFILocalFuncs[177](PRENDER)
	_FFILocalFuncs[177](VFRENDER)
	_CScript.S01541255087485613657120902349857039842514632527848(ACCUMRENDER)
	_FFILocalFuncs[176](Viewport)
	_FFILocalFuncs[173](true, true)

	UvOffset = UvOffset or 0
	UvOffset = UvOffset + 0.0005

	if ComputeZPass then
		RENDER_WORLD(Shader_Opaque, Shader_Opaque_ZPass, DrawOcclusionIndex, nil, IsProbeLight)
	else
		RENDER_WORLD(Shader_Opaque, nil, DrawOcclusionIndex, nil, IsProbeLight)
	end

	_FFILocalFuncs[178]()
	_CScript.S00811662285112949213103702349857039842()
end

function RENDER_PARTICLES(Viewport)
	_CScript.S0167054426215364986506080234985703984251("Render Particles")
	_FFILocalFuncs[178](ARENDER)
	_FFILocalFuncs[177](ZRENDER)
	_FFILocalFuncs[177](NRENDER)
	_FFILocalFuncs[177](PRENDER)
	_FFILocalFuncs[177](VFRENDER)
	_CScript.S01541255087485613657120902349857039842514632527848(ACCUMRENDER)
	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[176](Viewport)
	_CScript.S089301670716120038480552023498570398(1, Vector4(0, 0, 0, 0))
	_FFILocalFuncs[173](true, true)
	_EngineFuncs[359](PARTICLES, "DrawParticles")
	_CScript.S00811662285112949213103702349857039842()
	_CScript.S0167054426215364986506080234985703984251("Render New Particles")
	_EngineFuncs[359](PARTICLES_NEW, "DrawParticlesOpaque")
	_FFILocalFuncs[178]()
	_CScript.S00811662285112949213103702349857039842()
end

function RENDER_PARTICLES_BAG(VIEWPORTBAG)
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsProbeLight then
			if StereoMode == 1 then
				_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

				VwprtInPixels.x = VwprtInPixels.x * 2
				VwprtInPixels.z = VwprtInPixels.z * 2
			end

			if StereoMode ~= 2 then
				_EngineFuncs[281](Vector4(Camera.T.x, Camera.T.y, Camera.T.z, GLOBAL_LOD_FACTOR / Fov))
				_CScript.S0125110427719419049688350234985703984251(true)
				_CScript.S016109674915421321626244023498570398425146325(UAAX, UAAY)
				RENDER_PARTICLES(VwprtInPixels)
			end

			if StereoMode == 1 then
				_CScript.S0173082592622400078466750234985703()
			end
		end
	end
end

Shader_Decals_Intro = [[
#undef RETURN_TYPE
struct RT__ {
	float4 albedo, normal, prender;
};
#define RETURN_TYPE RT__
]]
local DECAL_SHADER_BODY = [[
#define tex_zdepth  tx3
#define tex_stencil tx4u
#define tex_normal  tx5
#define cam_l_eyep  vector1
#define cam_r_eyep  vector2

#define HALF_SIZE   50

#define mat_wld m1
#define mat_inv	m2

//#define DEBUG_DECAL_CUBE
//#define DEBUG_DECAL_UVS

	RETURN_TYPE ret;

	//
	// Compute world coordinate
	//
	float OoZDepth = -LOAD(tex_zdepth, TargetCoord).x;
	if (OoZDepth == 0)
		discard;

	// Take care of instancing
	float4 camera_t = cam_l_eyep;
	if (input.InstanceID & 1)
		camera_t = cam_r_eyep;

	float4 world = (WorldPos - camera_t);
	float ZDepth = rcp(OoZDepth);

	float4 W2 = world * -rcp(ScreenPos.z);
	world = (camera_t + W2 * ZDepth);
	world.w = 1;

	//
	// Compute local to decal space
	//
	float3 pos_local = mul(mat_inv, world).xyz;

	float3 abs_local = abs(pos_local);
	if (abs_local.x >= HALF_SIZE || abs_local.y >= HALF_SIZE || abs_local.z >= HALF_SIZE)
#if defined(DEBUG_DECAL_CUBE)
    {
		ret.albedo = float4(1, 0, 0, 1);
    }
	else
    {
		uint mask = LOAD(tex_stencil, TargetCoord.xy).y;
        if (!(mask & DecalMask))
            ret.albedo = float4(0, 1, 1, 1);
        else
            ret.albedo = float4(0, 1, 0, 1);
    }
	return ret;
#else
	{	
        discard;
    }
#endif

	//
	// Discard based on direction
	//
	float3 old_norm = normalize((LOAD(tex_normal, TargetCoord).xyz - 0.5) * 2);
	float3 z_axis   = -mat_wld._m02_m12_m22;

	float DP = (dot(old_norm, z_axis) - 0.2)/0.8;
	if (DP < 0.0)		discard;

	//
	// Stencil mask discard
	//
	uint mask = LOAD(tex_stencil, TargetCoord.xy).y;
	if (!(mask & DecalMask))
		discard;

	//
	// Albedo
	//
	float2 albedo_uv = (pos_local.xy + HALF_SIZE) / (HALF_SIZE * 2);
	float2 normal_uv = albedo_uv;

#if defined(DEBUG_DECAL_UVS)
	ret.albedo = float4(albedo_uv, 0, 1);
#else
	ret.albedo = FETCH_B(tx0, albedo_uv);
	float AA  = ret.albedo.a;
	//if (ret.albedo.a <= 0.5)		discard;
#endif




	//
	// Normals
	//
	float3 TextureN = (FETCH_B(tx1, normal_uv) - 0.5) * float3(-2,2,-4);
	//ret.albedo.xyz = TextureN;
	ret.normal.xyz = normalize(MulMatrixVector3(mat_wld, TextureN)) * 0.5 + 0.5;
	//ret.normal.xyz = normalize(z_axis.xyz) * 0.5 + 0.5;
	ret.normal.w = 0.5;

	ret.prender = FETCH_B(tx2, albedo_uv) * vector0;
	#ifdef OPAQUE_SOURCE
		ret.prender.z = min(ret.prender.z * 4.0,0.9);
		ret.albedo.rgb = ret.albedo.rgb * (1.0 - ret.prender.z*0.125);
	#else
		//ret.albedo.a = ret.prender.z;
	#endif
	
	//ret.albedo = float4(1.0,1.0,0.0,0.0);
	//ret.prender = float4(1.0,0.0,0,0.0);
	ret.albedo *= (1 - FBX_vector0);
	ret.albedo += FBX_vector1;
	ret.prender *= (1 - FBX_vector2);
	ret.prender += FBX_vector3;
	ret.albedo.a *= pow(DP,0.5);
	
	
	ret.albedo.a *= min((1-abs_local.z/25) * 4.0,1);
	
	ret.albedo = saturate(ret.albedo);
	


	

#ifdef PASS1
	ret.albedo.a = 1-ret.albedo.a;
	ret.normal = ret.albedo.a;
	ret.prender = ret.albedo.a;
	ret.albedo = ret.albedo.a;
#endif



#ifdef PASS2
	ret.normal *= ret.albedo.a;
	ret.prender *= ret.albedo.a;
	ret.albedo *= ret.albedo.a;
#endif
	return ret;
]]
Shader_Decals_1stPass = _EngineFuncs[292](DECAL_SHADER_BODY, "#define PASS1\n" .. Shader_Decals_Intro)
Shader_Decals_2ndPass = _EngineFuncs[292](DECAL_SHADER_BODY, "#define PASS2\n" .. Shader_Decals_Intro)
Shader_Decals_1stPass_OpaqSrc = _EngineFuncs[292](DECAL_SHADER_BODY, "#define OPAQUE_SOURCE\n#define PASS1\n" .. Shader_Decals_Intro)
Shader_Decals_2ndPass_OpaqSrc = _EngineFuncs[292](DECAL_SHADER_BODY, "#define OPAQUE_SOURCE\n#define PASS2\n" .. Shader_Decals_Intro)

function RENDER_DECALS(Viewport, SelfIllumStrength)
	_CScript.S0167054426215364986506080234985703984251("Render Decals")
	_FFILocalFuncs[173](false, false)
	_CScript.S012312369855251847121323023498570398425146325(true)
	_EngineFuncs[315](NRENDER_COPY, NRENDER, Viewport)
	_FFILocalFuncs[178](ARENDER)
	_FFILocalFuncs[177](NRENDER)
	_FFILocalFuncs[177](PRENDER)
	_FFILocalFuncs[176](Viewport)
	_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, SelfIllumStrength))
	_CScript.S0075059755592544450285210234985703984(true)
	_CScript.S00360984398533308867746702349857(DECALS_BAG_LINKEDFBX)
	_CScript.S0212037929916077577660380234985703984251()
	_EngineFuncs[392](2)
	_FFILocalFuncs[14]({
		DECALS_BAG_LINKEDFBX,
		Shader_Decals_1stPass,
		Shader_Decals_1stPass_OpaqSrc,
		ZRENDER,
		NRENDER_COPY,
		ACCUMRENDER
	})
	_CScript.S0201042675899702849330190234985703984251()
	_FFILocalFuncs[14]({
		DECALS_BAG_LINKEDFBX,
		Shader_Decals_2ndPass,
		Shader_Decals_2ndPass_OpaqSrc,
		ZRENDER,
		NRENDER_COPY,
		ACCUMRENDER
	})
	_CScript.S0075059755592544450285210234985703984(false)
	_CScript.S0212037929916077577660380234985703984251()
	_EngineFuncs[392](0)
	_FFILocalFuncs[14]({
		DECALS_BAG,
		Shader_Decals_1stPass,
		Shader_Decals_1stPass_OpaqSrc,
		ZRENDER,
		NRENDER_COPY,
		ACCUMRENDER
	})
	_CScript.S0201042675899702849330190234985703984251()
	_FFILocalFuncs[14]({
		DECALS_BAG,
		Shader_Decals_2ndPass,
		Shader_Decals_2ndPass_OpaqSrc,
		ZRENDER,
		NRENDER_COPY,
		ACCUMRENDER
	})
	_CScript.S012312369855251847121323023498570398425146325(false)
	_FFILocalFuncs[178]()
	_CScript.S00811662285112949213103702349857039842()
end

function RENDER_DECALS_BAG(VIEWPORTBAG, SelfIllumStrength, HeadMat)
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsProbeLight then
			if StereoMode == 1 then
				_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

				VwprtInPixels.x = VwprtInPixels.x * 2
				VwprtInPixels.z = VwprtInPixels.z * 2
			end

			if StereoMode ~= 2 then
				_EngineFuncs[281](Vector4(Camera.T.x, Camera.T.y, Camera.T.z, 0.01 / Fov))
				_FFILocalFuncs[96](HeadMat.K * 0.6)
				_CScript.S0144022757359343881487210234985703984(ProjM, Camera, Matrix())
				_CScript.S016109674915421321626244023498570398425146325(UAAX, UAAY)
				RENDER_DECALS(VwprtInPixels, SelfIllumStrength)
			end

			if StereoMode == 1 then
				_CScript.S0173082592622400078466750234985703()
			end
		end
	end
end

function RENDER_TRANPARENCY(Viewport, DrawOcclusionIndex, DynamicOO, modeSpectator, IsSecondaryRendering)
	_CScript.S0167054426215364986506080234985703984251("Render Transparency")
	_FFILocalFuncs[178](ACCUMRENDER)
	_FFILocalFuncs[176](Viewport)
	_CScript.S0206177247218623581130830234985703984251463252784()
	_CScript.S089301670716120038480552023498570398(1, _FFILocalFuncs[182]().T)

	local CPL = _EngineFuncs[359](PROBELIGHTS_LUA, "PROBLIGHT_CLOSEST")
	local SC1 = _EngineFuncs[359](GLASS_BLUR, "SYMETRYBUFFER_C1")
	local ACCUMSIZE = _CScript.S043300792042873622743434023498570(ACCUMRENDER)

	if RENDER_TRANSPARENCY then
		_CScript.S0214118559794320167219600234985703984251463(true)

		if CPL then
			_FFILocalFuncs[109](0, CPL)
		end

		if SC1 then
			_CScript.S0891183274272391766701500234985703984(8, SC1)
		end

		_CScript.S0891183274272391766701500234985703984(7, ZRENDER)
		_CScript.S089301670716120038480552023498570398(0, Vector4(1 / ACCUMSIZE.x, 1 / ACCUMSIZE.y, 0, 0))

		if DrawOcclusionIndex then
			_CScript.S0145124108741780723454720234985703984251463252(2, DrawOcclusionIndex)
		end

		if not modeSpectator and not IsSecondaryRendering then
			_CScript.S015704640954263126271350023498570398425146(FBX_LIST_BAG_TRANSP)
		end

		_FFILocalFuncs[93](FBX_LIST_BAG, Shader_Transp_List)
		_CScript.S015704640954263126271350023498570398425146(-1)
		_CScript.S0145124108741780723454720234985703984251463252(0, 0)
		_CScript.S0214118559794320167219600234985703984251463(false)
	end

	_CScript.S0206177247218623581130830234985703984251463252784()
	_EngineFuncs[359](PARTICLES, "DrawParticlesTransp", ZRENDER, DynamicOO)
	_EngineFuncs[359](PARTICLES_NEW, "DrawParticlesTransp", ZRENDER, DynamicOO)
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S00811662285112949213103702349857039842()
end

function RENDER_TRANPARENCY_BAG(VIEWPORTBAG, WorldMat)
	local Stereo_X4, DynamicOsampling, modeSpectator = RL_GetMostUsedGlobals()
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsProbeLight and not IsFullyInterpolated then
			_CScript.S089301670716120038480552023498570398(7, Vector4(u, u, u, u))
			_FFILocalFuncs[178]()
			_FFILocalFuncs[176](VwprtInPixels)
			_FFILocalFuncs[173](false, true)
			_CScript.S0144022757359343881487210234985703984(ProjM, Camera, WorldMat)
			_FFILocalFuncs[109](0, ClosestProbr)

			if StereoMode == 1 then
				_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

				VwprtInPixels.x = VwprtInPixels.x * 2
				VwprtInPixels.z = VwprtInPixels.z * 2
			end

			if StereoMode ~= 2 then
				_CScript.S016109674915421321626244023498570398425146325(UAAX, UAAY)

				local OclusionIndex = 1

				if IsProbeLight then
					_EngineFuncs[392](10)

					OclusionIndex = nil
				end

				if IsSecondaryRendering then
					OclusionIndex = nil

					_CScript.S015815983420902845475680023498570398425146325(2)
				else
					_CScript.S015815983420902845475680023498570398425146325(1)
				end

				RENDER_TRANPARENCY(VwprtInPixels, OclusionIndex, DynamicOsampling, modeSpectator, IsSecondaryRendering)
				_EngineFuncs[392]()
				_CScript.S015815983420902845475680023498570398425146325(0)
			end

			if StereoMode == 1 then
				_CScript.S0173082592622400078466750234985703()
			end

			_FFILocalFuncs[173](true, true)
			_FFILocalFuncs[241](0)
		end
	end
end

CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")

function RENDER_GRID(OnOff)
	DRAW_GRID = OnOff
end

function RENDER_INFO(ProjM, CamMat, Mode, Filter)
	_CScript.S0167054426215364986506080234985703984251("Render Info")
	_FFILocalFuncs[195]()
	_FFILocalFuncs[173](false, false)
	_EngineFuncs[317]()
	_EngineFuncs[322]()
	_CScript.S02071769971596940578820602349857039842514()

	local Numb = _CScript.S002917129185647812613225023498570(FBX_LIST_BAG)

	for ui = 1, Numb do
		local FbxI = _EngineFuncs[389](FBX_LIST_BAG, ui - 1)

		_EngineFuncs[288](FbxI, ProjM, CamMat, Matrix(), Mode, Filter)
	end

	_CScript.S00811662285112949213103702349857039842()
end

function RENDER_BV(Render_Occluders)
	_CScript.S02071769971596940578820602349857039842514()

	local Numb = _CScript.S002917129185647812613225023498570(FBX_LIST_BAG)

	for ui = 1, Numb do
		local FbxI = _EngineFuncs[389](FBX_LIST_BAG, ui - 1)

		if FbxI then
			if Render_Occluders == true then
				_EngineFuncs[276](FbxI, 1)
			else
				_EngineFuncs[277](FbxI, Matrix())
			end
		else
			_EngineFuncs[349](ui)
		end
	end

	_EngineFuncs[357](ZBOXES, "RenderBV", ShaderToUSe, Render_Occluders)
end

function EnableParallax(Enable)
	if Enable then
		Shader_Opaque = {
			Shader_Opaque_NoParallax,
			Shader_Opaque_NoParallaxMasked,
			Shader_Opaque_Parallax,
			Shader_Opaque_ParallaxMasked
		}
	else
		Shader_Opaque = {
			Shader_Opaque_NoParallax,
			Shader_Opaque_NoParallaxMasked,
			Shader_Opaque_NoParallax,
			Shader_Opaque_NoParallaxMasked
		}
	end
end

function IsLoadingFinished()
	return _CScript.S03701129948986181191568602349857039842514()
end

function End()
	return
end
