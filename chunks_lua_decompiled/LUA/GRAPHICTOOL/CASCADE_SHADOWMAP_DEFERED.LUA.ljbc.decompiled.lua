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

CUBEMAPCODE = _CScript.S04260337395015127791801002349857(".\\LUA\\CUBMAP.LUA")
BLURCODE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\BLUR.LUA")
SSR = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SCREEN_SPACE_REFLECTIONS.LUA")
TONEMAPPING = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\TONE_MAPPING.LUA")
VOLUMETRICFOG = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\VOLUMETRIC_FOG.LUA")
PARTICLES = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES.LUA")
RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
LENSFLARE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\LENS_FLARE.LUA")
GRAPHICLISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
ZBOXES = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\ZBOXES.LUA")
local FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I] FBX_LIST.BAG")
ENV = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\SUN.LUA")
local SpotFBX180 = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\Spot180.FBX")
local SpotFBX90 = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\Spot90.FBX")
local SpotFBX60 = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\Spot60.FBX")
local SpotFBX45 = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\Spot45.FBX")
local NoShadowSunFactor = 0.4
BACKEDBACKGROUND = _CScript.S04260337395015127791801002349857("W:256 H:256 B:4 T:4 Z:0 M:1 Q:1 [CUBEMAP] VOID")
BACKEDBACKGROUNDBLACK = _CScript.S04260337395015127791801002349857("W:8 H:8 B:4 T:4 Z:0 M:1 Q:1 [CUBEMAP BLACK] VOID")
BACKGROUND_FOR_PROBE = nil
BACKGROUND_MAT = Matrix()
BACKGROUND_SUNFOLLOWING = true
local IdentityMat = Matrix()
local VerticalDir = Vector4(0, 0, 1, 0)
local LightCamera = Matrix()
local ProjLight = Matrix()
local SunCharacterOffset = Vector4(0, 0, -80, 0)
local VecNull = Vector4(0, 0, 0, 0)
local DomeMatrix = Matrix()
local CascadeTresh = Vector4()
local QuadMinMax = Vector4()
local FocaleProj = Vector4()
local VecTmp = Vector4()
local VecTmp2 = Vector4()

function SetBlackBackGround()
	BACKEDBACKGROUND = BACKEDBACKGROUNDBLACK
	BACKGROUND_FOR_PROBE = nil

	_EngineFuncs[353](-1, 11, BACKGROUND_FOR_PROBE)
	_EngineFuncs[353](-1, 12, BACKEDBACKGROUND)

	OverwriteBACKEDBACKGROUND = true
end

function SetCubeMap(cubeMapMedia)
	BACKGROUND = cubeMapMedia

	if _CScript.S04361404196182567306794202349857039(BACKGROUND) then
		if not OverwriteBACKEDBACKGROUND then
			BACKEDBACKGROUND = BACKGROUND

			_EngineFuncs[353](-1, 12, BACKEDBACKGROUND)
		end
	else
		_EngineFuncs[359](CUBEMAPCODE, "CREATECUBMAP", BACKGROUND, BACKEDBACKGROUND)
	end
end

function SetCubeMapForProbe(cubeMapForProbe)
	BACKGROUND_FOR_PROBE = nil

	if cubeMapForProbe and _CScript.S04361404196182567306794202349857039(cubeMapForProbe) and not OverwriteBACKEDBACKGROUND then
		BACKGROUND_FOR_PROBE = cubeMapForProbe

		_EngineFuncs[353](-1, 11, BACKGROUND_FOR_PROBE)
	end
end

function SetCubeMapPosition(cubeMapMat, isFollowingSun)
	BACKGROUND_MAT = cubeMapMat or BACKGROUND_MAT
	BACKGROUND_MAT.T = Vector4(0, 0, 0, 1)

	_EngineFuncs[353](-1, 10, BACKGROUND_MAT)

	BACKGROUND_SUNFOLLOWING = isFollowingSun == nil or isFollowingSun
end

function UpdateSkyBox()
	if _CScript.S0427097092706268675145110234985703984251(BACKGROUND) and _CScript.S0427097092706268675145110234985703984251(CUBEMAPCODE) and _CScript.S0427097092706268675145110234985703984251(BACKEDBACKGROUND) then
		if _CScript.S04361404196182567306794202349857039(BACKGROUND) then
			if not OverwriteBACKEDBACKGROUND then
				BACKEDBACKGROUND = BACKGROUND

				_EngineFuncs[353](-1, 12, BACKEDBACKGROUND)
			end
		else
			_EngineFuncs[359](CUBEMAPCODE, "CREATECUBMAP", BACKGROUND, BACKEDBACKGROUND)
		end

		UpdateSkyBox = nil
	end
end

LIGHRADIUS = {
	20000,
	10000,
	2000,
	500,
	200
}
LIGHZPROOFRADIUS = 4500000
ZBIAS_FACTOR = 1
LightZPass = 1024

if _CScript.S0009175619530171014578050234985703984251() == 1 then
	LightZPass = 512
	ZBIAS_FACTOR = 10
elseif _CScript.S0009175619530171014578050234985703984251() == 2 then
	ZBIAS_FACTOR = 5
end

LIGHBLURINPIX = 0
LIGTHTCASCADENUMBER = #LIGHRADIUS
LIGTHTCASCADENUMBER_MAX = LIGTHTCASCADENUMBER
SKYSTRENGHT = 1.5
local ALL_LIGHTS = {}
local ALL_LIGHTS_SORTED = {}
local ALL_LIGHTS_SORTED_FAST_UPFATE_PACK_RENDERCOUNTER_ODD = true
local ALL_LIGHTS_SORTED_FAST_UPFATE_PACK_UPINDX = 1
local ALL_LIGHTS_SORTED_FAST_UPFATE_PACK = 1
local ALL_LIGHTS_SORTED_LOW_UPFATE_PACK = 1
local MyShaderZPassLight = _EngineFuncs[292]([[
				RETURN_TYPE RT__;
				RT__.LighAlbedo = 1;
				RETURN(RT__);
]], MRT_SHADOWMAP)
local MyShaderZPassLightMasked = _EngineFuncs[292]([[
				RETURN_TYPE RT__;
				float4 Color = FETCH_B(tx0,TexCoord);
				if (Color.a < 0.5) discard;
				RT__.LighAlbedo = 1;
				RETURN(RT__);
]], MRT_SHADOWMAP)
local MyShaderZPassLightTransp = _EngineFuncs[292]([[
				float4 Ret;
				Ret = FETCH_B(tx2,TexCoord).z;
				//Ret.a = 0.5;
				RETURN(Ret);
]])
local MyShaderClearHotspot = _EngineFuncs[292]([[
				float dist = length(TexCoord-0.5)*2;
				float4 Hotspot = pow(smoothstep(1, vector0.x, dist),vector0.y);
				RETURN(Hotspot*float4(1,1,1,1));
			]])
local MyShader_One = _EngineFuncs[292]("\t\t\t\tRETURN(1);\n\t\t\t")
local MyShaderZClear = _EngineFuncs[292]("\t\t\t\tfloat Z = 0.75;\n\t\t\t\tRETURN(float4(Z,Z*Z,0,0));\n\t\t\t")
local SHADER_BODY = "#define HDR_MINIF " .. tostring(HDR_MINIF) .. "\n#define LIGHT_STRENGTH " .. tostring(LIGHT_MULTIPLICATOR) .. [[

				float4 result;
				
/*				float4 camPos;
				if (input.InstanceID & 1) camPos = cameraTRight;  
				else camPos = cameraTLeft;*/
				float4 camPos = vector1;

				//-------------------------------------------
				// Compute world coordinate
				//-------------------------------------------
				float OoZDepth = -LOAD(tx3,TargetCoord).x;
				if (OoZDepth == 0) discard;
				float4 World = (WorldPos-camPos);
				float ZDepth  = rcp(OoZDepth);
				float4 W2 = World*-rcp(ScreenPos.z);
				World = (camPos + W2 * ZDepth);	
				// World speed correction
				uint cvf = LOAD(itx5, TargetCoord).x;
				float3 PixelSpeed = UncompressVector(cvf);
				World.xyz -= PixelSpeed* vector4.x;
				World.w = 1;
				
				//-------------------------------------------
				// Compute shadow space coordinate
				//-------------------------------------------
				float4 ShadowCoord = (mul(m1,World));
				World.xyz += PixelSpeed* (vector4.x - vector3.x);
				ShadowCoord *= rcp(ShadowCoord.w);

#define MAX_Overlay 1.0
#define MIN_Overlay 0.80				
#define OO_Overlay (1.0/(MAX_Overlay - MIN_Overlay))
				//-------------------------------------------
				// Inner CLIP
				//-------------------------------------------
				float InnerClip = max(abs(ShadowCoord.x),abs(ShadowCoord.y));
				if (InnerClip < MIN_Overlay) discard;
				ShadowCoord = (mul(m0,World));
				float4 ShadowCoord1 = ShadowCoord;
#ifndef DIRECT				
				if (ShadowCoord1.w>0) discard;
#endif
				ShadowCoord *= rcp(ShadowCoord.w);
				//-------------------------------------------
				// Outer CLIP
				//-------------------------------------------
				float OuterClip = max(abs(ShadowCoord.x),abs(ShadowCoord.y));
				if (OuterClip >= MAX_Overlay) discard;
				float BlenCascadeFactor = 1;
				OuterClip = (OuterClip-MAX_Overlay) * -OO_Overlay;
				InnerClip = (InnerClip-MIN_Overlay) * OO_Overlay;
				BlenCascadeFactor = clamp(OuterClip,0,1);
				BlenCascadeFactor *= clamp(InnerClip,0,1);
				BlenCascadeFactor = clamp(BlenCascadeFactor,0,1);
				//BlenCascadeFactor = 1;
#ifdef SHADOWMAP
				float2 ShadowCoordText = (float2(ShadowCoord.x,ShadowCoord.y)+1.0) * 0.5;
				
#ifdef DIRECT
				float shwZ = ShadowCoord1.z;
				float ThinOffset = min(vector3.w,max(vector3.w * 0.1 , abs(ShadowCoord1.z) * 0.01));
/*				ThinOffset = -1;
				if (abs(ShadowCoord1.z) < 0.00001)ThinOffset = 1;*/
				
				#define FETCH_SHW FETCHCLAMP_CL
#else
				float shwZ = ShadowCoord1.w;
				float ThinOffset = (5.0 * -shwZ * (0.002 / min(vector0.w,2))) * vector3.w;
				#define FETCH_SHW FETCHCLAMP_CG  // For reverse Z
#endif

				float TEST1;
				float2 ab;
				ab = frac(ShadowCoordText.xy * vector2.zw);
				
				float ZC;
				
				float zcomp = -(shwZ + ThinOffset);
				zcomp = (zcomp * vector7.x + vector7.z) / (zcomp * vector7.y + vector7.w);
				const float df = 0.66;
				TEST1  = FETCH_SHW(tx4,ShadowCoordText.xy + float2(-1.5*df*vector2.x,-0.5*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2(0.5*df*vector2.x,-1.5*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2(1.5*df*vector2.x,0.5*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2(-0.5*df*vector2.x,1.5*df*vector2.y), zcomp).x;
				TEST1 *= 0.25;
				
/*				const float df = 0.66;
				TEST1  = FETCH_SHW(tx4,ShadowCoordText.xy + float2(0.0*df*vector2.x,0.0*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2(-1.5*df*vector2.x,-0.5*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2(0.5*df*vector2.x,-1.5*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2(1.5*df*vector2.x,0.5*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2(-0.5*df*vector2.x,1.5*df*vector2.y), zcomp).x;
				TEST1 *= 0.2;*/
				
/*				const float df = 1.33;
				TEST1  = FETCH_SHW(tx4,ShadowCoordText.xy + float2(-0.707*df*vector2.x,-0.707*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2(-1*df*vector2.x, 0*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2(-0.707*df*vector2.x, 0.707*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2( 0*df*vector2.x,-1*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2( 0*df*vector2.x, 0*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2( 0*df*vector2.x, 1*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2( 0.707*df*vector2.x,-0.707*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2( 1*df*vector2.x, 0*df*vector2.y), zcomp).x;
				TEST1 += FETCH_SHW(tx4,ShadowCoordText.xy + float2( 0.707*df*vector2.x, 0.707*df*vector2.y), zcomp).x;
				TEST1 *= 1.0/9.0;*/
				
				float Z = pow(TEST1,2);
				if (Z <= 0.0001) discard;

				Z = clamp(Z*2,0,1);
				Z *= BlenCascadeFactor;
				
#else				
				//RETURN(1);
				float Z = BlenCascadeFactor;
#endif				
				float LightMul = 1;

				float3 PosNormaleMap = (LOAD(tx1,TargetCoord) - 0.5) * 2.0;
				float3 Eye = normalize(WorldPos-camPos);
				float3 SPEC_PosNormaleMap = -normalize(Eye - PosNormaleMap * 2.0f*dot(Eye,PosNormaleMap));
				float4 PrenderRes = LOAD(tx2,TargetCoord);
				float3 LightDirection = vector0.xyz;
#ifndef DIRECT				
				LightDirection = (vector5-World).xyz;
				float LightDistance = pow(max(1-length(LightDirection)/vector5.w,0),1.0);
				LightMul *= LightDistance; 
				LightDirection = normalize(LightDirection);
				
				// Angle attenuation.
				float dd = dot(LightDirection, vector0.xyz);
				float fallOffPow = saturate(1 - vector6.w *1.5) + 1.1;
				LightMul *= pow(saturate(dd*vector3.y + vector3.z),fallOffPow*fallOffPow);
#endif
				float4 normale_originale = float4(PosNormaleMap,0);//(LOAD(tx7,TargetCoord) - 0.5) * 2.0;
				float LightDP = -dot(normale_originale.xyz,LightDirection);
				float Light = max(LightDP,0.0000001);
				Light *= LIGHT_STRENGTH;
				
				float4 Albedo = LOAD(tx0,TargetCoord);
				float4  LighDiffuse = pow(LightMul*Light,0.65);
				
				
				
				float LightSpec = max(-dot(SPEC_PosNormaleMap,LightDirection)+0.0,0.000000001);
				float SMOOTHNESS = pow(1-PrenderRes.y,]] .. POWCORRECTIONSMOOTHNESS .. ");\n\t\t\t\tfloat specPower = exp2(10 * SMOOTHNESS + 1.528766f) / " .. SUN_SPEC_SIZE .. [[
;
				float specular = (0.086 * specPower + 0.25) * exp2(specPower * LightSpec - specPower) * LIGHT_STRENGTH;
				Light = pow(max(Light,0),0.1);
				specular *= Light;
				float FresnelIndex =  max(-dot(SPEC_PosNormaleMap,Eye.xyz)*2*Light,0) * 0.5;
				LightingStruct lighting;
				lighting = CombinePBR(Albedo,LighDiffuse, LightMul*specular,PrenderRes,FresnelIndex);
				lighting.Specular *=  ]] .. DIRECT_SPEC_FACTOR .. " * " .. SUN_SPEC_SIZE .. [[
;
				result.xyz = (lighting.Diffuse * Albedo + lighting.Specular) * HDR_MINIF*vector6.xyz * Z;
				result.w = 0;
				RETURN(result);			
			]]
local declVectorFlowTex = "\tTexture2D<uint> itx5: register (t5);\n"
local MyShaderApplyZPassLight_Direct = _EngineFuncs[292]("#define DIRECT\n" .. SHADER_BODY, MRT_LIGHACCUM .. declVectorFlowTex .. Vector3DConversion)
local MyShaderApplyZPassLight_SPOT = _EngineFuncs[292]("#define SPOT\n" .. SHADER_BODY, MRT_LIGHACCUM .. declVectorFlowTex .. Vector3DConversion)
local MyShaderApplyZPassLight_POINT = _EngineFuncs[292]("#define POINT\n" .. SHADER_BODY, MRT_LIGHACCUM .. declVectorFlowTex .. Vector3DConversion)
local MyShaderApplyZPassLight_Direct_SM = _EngineFuncs[292]("#define DIRECT\n#define SHADOWMAP\n" .. SHADER_BODY, MRT_LIGHACCUM .. declVectorFlowTex .. Vector3DConversion)
local MyShaderApplyZPassLight_SPOT_SM = _EngineFuncs[292]("#define SPOT\n#define SHADOWMAP\n" .. SHADER_BODY, MRT_LIGHACCUM .. declVectorFlowTex .. Vector3DConversion)
local MyShaderApplyZPassLight_POINT_SM = _EngineFuncs[292]("#define POINT\n#define SHADOWMAP\n" .. SHADER_BODY, MRT_LIGHACCUM .. declVectorFlowTex .. Vector3DConversion)

local function RENDER_WORLD_SHADOWS(ShaderToUSe, DrawOcclusionIndex)
	_CScript.S015815983420902845475680023498570398425146325(4)
	_CScript.S013902498820587084288519023498570398425146(false)

	if not USE_OCCLUDER then
		DrawOcclusionIndex = nil
	end

	if DrawOcclusionIndex then
		_CScript.S0145124108741780723454720234985703984251463252(2, DrawOcclusionIndex)
	end

	local noZBoxes = _EngineFuncs[352](ZBOXES, 0)

	if noZBoxes then
		_FFILocalFuncs[93](FBX_LIST_BAG, ShaderToUSe)
	else
		_EngineFuncs[326](8)
		_FFILocalFuncs[93](FBX_LIST_BAG, ShaderToUSe)
		_EngineFuncs[326]()
		_EngineFuncs[359](ZBOXES, "Render", ShaderToUSe[1], DrawOcclusionIndex)

		if not StaticOnly then
			_EngineFuncs[326](8, true)
			_FFILocalFuncs[93](FBX_LIST_BAG, ShaderToUSe)
			_EngineFuncs[326]()
		end

		if DrawOcclusionIndex then
			_CScript.S083103436507400935778750023498570398425146325(FBX_LIST_BAG, DrawOcclusionIndex)
		end

		_CScript.S0145124108741780723454720234985703984251463252(0, 0)
		_CScript.S015815983420902845475680023498570398425146325(0)
	end
end

local function SetTexelGranularity(ShadowMatrix, TexelResolution)
	local ShadowMatrix_I = _FFILocalFuncs[159](ShadowMatrix)

	_CScript.S031901608211730082787987023498570398(ShadowMatrix_I.T, VecNull)
	_CScript.S032301791683515715103920023498570398425146325278(VecTmp, ShadowMatrix_I, ShadowMatrix.T)

	TexelResolution = TexelResolution / 8

	_CScript.S03211707961981109325880502349857039842514(VecTmp, TexelResolution)

	VecTmp.x = math.floor(VecTmp.x)
	VecTmp.y = math.floor(VecTmp.y)

	_CScript.S03211707961981109325880502349857039842514(VecTmp, 1 / TexelResolution)

	VecTmp.w = 0

	_CScript.S032301791683515715103920023498570398425146325278(ShadowMatrix.T, ShadowMatrix, VecTmp)

	ShadowMatrix.T.w = 1
end

BIG_Counter = 0

function Reset()
	BIG_Counter = BIG_Counter + 1

	for i, value in pairs(ALL_LIGHTS) do
		value.Inactive = true
	end

	if BACKGROUND_SUNFOLLOWING and _CScript.S0427097092706268675145110234985703984251(ENV) then
		BACKGROUND_MAT = _EngineFuncs[357](ENV, "SUN_DIR_MAT")
		BACKGROUND_MAT.T = Vector4(0, 0, 0, 1)
	end
end

_EngineFuncs[377](188, "Reset")

local function clamp(x, a, b)
	return math.max(a, math.min(b, x))
end

LIGHT_updatetest = true
LIGHT_SpotOcclusionIndex = 10

local function PrePrecompute_Spot_SM(LightStr)
	if ALL_LIGHTS[LightStr.HKEY] == nil then
		LIGHT = {
			{}
		}
		LIGHT[1].UpdateTimeBIG_Counter = BIG_Counter
		LIGHT[1].LIGHZBUFF1_Colors = _CScript.S04260337395015127791801002349857("W:" .. tostring(LightZPass) .. " H:" .. tostring(LightZPass) .. " B:1 T:0 Z:1 M:0 [CascadeSM__Colors " .. tostring(LightStr.HKEY) .. "] VOID")
		LIGHT[1].SpotOcclusionIndex = LIGHT_SpotOcclusionIndex
		LIGHT.FallOff = LightStr.FallOff
		LIGHT_SpotOcclusionIndex = LIGHT_SpotOcclusionIndex + 1

		if LightStr.Dir.w < 1 then
			LIGHT[1].THE_SPHERE = _CScript.S0425050575272361228949370234985703984251463("./DATA/EngineData/Spot180.FBX[CSM SPHERE" .. tostring(LightStr.HKEY) .. "]UNIC")
		elseif LightStr.Dir.w < 1.7320508 then
			LIGHT[1].THE_SPHERE = _CScript.S0425050575272361228949370234985703984251463("./DATA/EngineData/Spot90.FBX[CSM SPHERE" .. tostring(LightStr.HKEY) .. "]UNIC")
		elseif LightStr.Dir.w < 2.4142135 then
			LIGHT[1].THE_SPHERE = _CScript.S0425050575272361228949370234985703984251463("./DATA/EngineData/Spot60.FBX[CSM SPHERE" .. tostring(LightStr.HKEY) .. "]UNIC")
		else
			LIGHT[1].THE_SPHERE = _CScript.S0425050575272361228949370234985703984251463("./DATA/EngineData/Spot45.FBX[CSM SPHERE" .. tostring(LightStr.HKEY) .. "]UNIC")
		end

		LIGHT.UpdateStatus = 100000
		LIGHT.Mode = 1
		LIGHT.Color = Vector4()
		LIGHT[1].LightCameras = Matrix()
		LIGHT[1].LightMatrix = Matrix()
		LIGHT[1].LightPos = Vector4()
		LIGHT[1].LightDirection = Vector4()
		LIGHT[1].ProjZ = Vector4()
		ALL_LIGHTS[LightStr.HKEY] = LIGHT
		ALL_LIGHTS_SORTED[#ALL_LIGHTS_SORTED + 1] = LightStr.HKEY
	end

	local LIGHT_CACHE = ALL_LIGHTS[LightStr.HKEY]
	LIGHT_CACHE.Inactive = false

	if LIGHT_CACHE.CastShadows and LIGHT_CACHE.Color.w ~= 0 and LIGHT_CACHE.UpdateStatus ~= 100000 then
		AddSpotLightShaftFog(LIGHT_CACHE.Color, LIGHT_CACHE[1].LightMatrix, LIGHT_CACHE[1].LightDirection.w, _CScript.S088415925969664529209780023498570398425146325278(LIGHT_CACHE[1].LIGHZBUFF1_Colors), LIGHT_CACHE[1].LightPos.w, LIGHT_CACHE[1].ProjZ)
	end

	return LIGHT_CACHE.UpdateStatus
end

local function Precompute_Spot_SM(LightStr)
	_EngineFuncs[392](3)

	local LIGHT_CACHE = ALL_LIGHTS[LightStr.HKEY]
	LIGHT_CACHE.Inactive = false

	_CScript.S031901608211730082787987023498570398(LIGHT_CACHE.Color, LightStr.Color)

	LIGHT_CACHE.CastShadows = LightStr.CastShadows
	LIGHT_CACHE.FallOff = LightStr.FallOff
	LightStr.Dir.w = math.abs(LightStr.Dir.w)
	local Focale = LightStr.Dir.w
	LightStr.Dir.w = 1

	LightStr.Dir:Normalize()

	LightStr.Dir.z = LightStr.Dir.z * -1

	_CScript.S030802653829892715011487023498570398425146325278(LightCamera, VerticalDir, LightStr.Dir)

	LightCamera.T = LightStr.Pos
	LightCamera.T.w = 1

	_CScript.S031901608211730082787987023498570398(LIGHT_CACHE[1].LightPos, LightCamera.T)

	LightStr.FarClip = LightStr.FarClip or 1000
	LIGHT_CACHE[1].LightPos.w = LightStr.FarClip

	_CScript.S031901608211730082787987023498570398(LIGHT_CACHE[1].LightDirection, LightCamera.K)
	LIGHT_CACHE[1].LightDirection:Normalize()

	LIGHT_CACHE[1].LightDirection.w = Focale

	_CScript.S031815506233703828631609023498570398425(FocaleProj, -1 / Focale, -1 / Focale, 1 / Focale, 1 / Focale)
	_CScript.S03120393655244672622681602349857039842514632527848(ProjLight, FocaleProj, 0.01, LightStr.FarClip)

	ProjLight.K.z = ProjLight.K.w - ProjLight.K.z
	ProjLight.T.z = ProjLight.T.w - ProjLight.T.z

	_CScript.S030712978763095968679460023498570398425(LIGHT_CACHE[1].LightCameras, LightCamera)
	_CScript.S030712978763095968679460023498570398425(LIGHT_CACHE[1].LightMatrix, LightCamera)
	_CScript.S03211707961981109325880502349857039842514(LIGHT_CACHE[1].LightCameras.I, -1)
	_CScript.S03090877361987216746674202349857039842514632(LIGHT_CACHE[1].LightCameras)
	_CScript.S0310137677984660750839470234985703984251(LIGHT_CACHE[1].LightCameras, ProjLight)

	LIGHT_CACHE[1].UpdateTimeBIG_Counter = BIG_Counter

	_CScript.S031815506233703828631609023498570398425(LIGHT_CACHE[1].ProjZ, ProjLight.K.z, ProjLight.K.w, ProjLight.T.z, ProjLight.T.w)

	if LightStr.CastShadows then
		_CScript.S0167054426215364986506080234985703984251("Precompute Spot Shadowmaps")
		_FFILocalFuncs[178](LIGHT_CACHE[1].LIGHZBUFF1_Colors)
		_FFILocalFuncs[176]()
		_FFILocalFuncs[200](false, true, VecNull, 0)
		_CScript.S02071769971596940578820602349857039842514()
		_FFILocalFuncs[173](true, true, true)
		_CScript.S01340423494101023859683802349857039842514(true)
		_CScript.S0144022757359343881487210234985703984(ProjLight, LightCamera, IdentityMat)
		_CScript.S01241184565433540774304202349857039842514(false)
		_CScript.S012312369855251847121323023498570398425146325(false)
		_CScript.S02081439170481309821005802349857039842514(true, true)
		_CScript.S07380971227376869513807302349857039(30, "RENDER_WORLD_SPOT")
		RENDER_WORLD_SHADOWS({
			MyShaderZPassLight,
			MyShaderZPassLightMasked
		}, LIGHT_CACHE[1].SpotOcclusionIndex)
		_CScript.S0740123054989234860206930234985703(30)
		_CScript.S02081439170481309821005802349857039842514(false, false)
		_CScript.S012312369855251847121323023498570398425146325(false)
		_CScript.S01340423494101023859683802349857039842514(false)
		_CScript.S00811662285112949213103702349857039842()
	end

	_CScript.S03141148186582572542421402349857039842514(LightCamera, LightStr.FarClip * 0.5)
	_EngineFuncs[286](LIGHT_CACHE[1].THE_SPHERE, LightCamera)
	_CScript.S08431272407465994956286902349857039842(LIGHT_CACHE[1].THE_SPHERE)
	_CScript.S0846143143819496137321380234985703984251463252784(LIGHT_CACHE[1].THE_SPHERE)
end

local function Precompute_Cascade_SM(CamMat, LightStr)
	_EngineFuncs[392](1.5)
	LightStr.Dir:Normalize()

	LightStr.Dir.w = 0

	_CScript.S031901608211730082787987023498570398(LightStr.Pos, CamMat.T)
	_CScript.S03150561756914826441530402349857039842(LightStr.Pos, LightStr.Dir, 10000000)
	_CScript.S0167054426215364986506080234985703984251("Precompute Cascade Shadowmaps")

	if ALL_LIGHTS[LightStr.HKEY] == nil then
		LIGHT = {}

		for u = 1, LIGTHTCASCADENUMBER_MAX do
			LIGHT[u] = {
				UpdateTimeBIG_Counter = BIG_Counter,
				LIGHZBUFF1_Colors = _CScript.S04260337395015127791801002349857("W:" .. tostring(LightZPass) .. " H:" .. tostring(LightZPass) .. " B:1 T:0 Z:1 M:0 [CascadeSM__Colors" .. tostring(u) .. " " .. tostring(LightStr.HKEY) .. "] VOID"),
				LightCameras = Matrix(),
				LightMatrix = Matrix(),
				LightPos = Vector4(),
				LightDirection = Vector4(),
				ProjZ = Vector4()
			}
		end

		LIGHT[1].THE_SPHERE = _CScript.S0425050575272361228949370234985703984251463("1 2 2 [CSM SPHERE" .. tostring(LightStr.HKEY) .. "] MODEL")
		LIGHT.CascadeToUpdateCounter = 0
		LIGHT.Mode = 0
		LIGHT.Color = Vector4()
		ALL_LIGHTS[LightStr.HKEY] = LIGHT
	end

	local LIGHT_CACHE = ALL_LIGHTS[LightStr.HKEY]
	LIGHT_CACHE.Inactive = false

	_CScript.S031901608211730082787987023498570398(LIGHT_CACHE.Color, LightStr.Color)

	LIGHT_CACHE.CastShadows = LightStr.CastShadows
	LIGHT_CACHE.GodRays = LightStr.GodRays
	LIGTHTCASCADENUMBER = LIGTHTCASCADENUMBER_MAX
	local firstCascadeUpdated, lastCascadeUpdated = nil

	if LIGHT_CACHE.ComputedOneTime == nil then
		LIGHT_CACHE.ComputedOneTime = true
		firstCascadeUpdated = 1
		lastCascadeUpdated = LIGTHTCASCADENUMBER
	else
		LIGHT_CACHE.CascadeToUpdateCounter = LIGHT_CACHE.CascadeToUpdateCounter + 1
		firstCascadeUpdated = 1

		for index = 0, LIGTHTCASCADENUMBER - 1 do
			if bit.band(LIGHT_CACHE.CascadeToUpdateCounter, bit.lshift(1, index)) ~= 0 then
				firstCascadeUpdated = LIGTHTCASCADENUMBER - index

				break
			end
		end

		lastCascadeUpdated = firstCascadeUpdated
	end

	CascadeTresh.z = 0.9
	CascadeTresh.w = 1
	local Focale = LightStr.Dir.w
	LightStr.Dir.w = 1

	for CascadeShadowBCounter = firstCascadeUpdated, lastCascadeUpdated do
		_CScript.S030802653829892715011487023498570398425146325278(LightCamera, LightStr.Dir, VerticalDir)
		_CScript.S03211707961981109325880502349857039842514(LightCamera.K, LIGHZPROOFRADIUS)
		LightStr.Dir:Normalize()
		_CScript.S031704854120922667943387023498570398425146(LightCamera.T, CamMat.T, SunCharacterOffset)

		LightCamera.T.w = 1
		local ThisSize = LIGHRADIUS[CascadeShadowBCounter]

		_CScript.S03211707961981109325880502349857039842514(LightCamera.I, ThisSize)
		_CScript.S03211707961981109325880502349857039842514(LightCamera.J, ThisSize)
		SetTexelGranularity(LightCamera, LightZPass / 2)
		_CScript.S031901608211730082787987023498570398(LIGHT_CACHE[CascadeShadowBCounter].LightPos, LightStr.Dir)
		_CScript.S03211707961981109325880502349857039842514(LIGHT_CACHE[CascadeShadowBCounter].LightPos, 10000)
		_CScript.S03160394129437730263183702349857039842514(LIGHT_CACHE[CascadeShadowBCounter].LightPos, LightCamera.T)

		LIGHT_CACHE[CascadeShadowBCounter].LightPos.w = 1000000000

		_CScript.S031901608211730082787987023498570398(LIGHT_CACHE[CascadeShadowBCounter].LightDirection, LightCamera.K)

		LIGHT_CACHE[CascadeShadowBCounter].LightDirection.w = Focale

		_FFILocalFuncs[178](LIGHT_CACHE[CascadeShadowBCounter].LIGHZBUFF1_Colors)
		_CScript.S03111138713267507033257202349857039842514632(ProjLight, 1, 1, -1, 1)
		_FFILocalFuncs[200](false, true)
		_FFILocalFuncs[176]()
		_EngineFuncs[317]()
		_EngineFuncs[322]()
		_FFILocalFuncs[173](true, true)
		_CScript.S02071769971596940578820602349857039842514()
		_CScript.S030712978763095968679460023498570398425(LIGHT_CACHE[CascadeShadowBCounter].LightCameras, LightCamera)
		_CScript.S030712978763095968679460023498570398425(LIGHT_CACHE[CascadeShadowBCounter].LightMatrix, LightCamera)
		_CScript.S03090877361987216746674202349857039842514632(LIGHT_CACHE[CascadeShadowBCounter].LightCameras)

		LIGHT_CACHE[CascadeShadowBCounter].UpdateTimeBIG_Counter = BIG_Counter

		_CScript.S031815506233703828631609023498570398425(LIGHT_CACHE[CascadeShadowBCounter].ProjZ, ProjLight.K.z, ProjLight.K.w, ProjLight.T.z, ProjLight.T.w)

		if LightStr.CastShadows then
			_CScript.S0144022757359343881487210234985703984(ProjLight, LightCamera, IdentityMat)
			_CScript.S01241184565433540774304202349857039842514(false)
			_CScript.S02081439170481309821005802349857039842514(true, true)
			_CScript.S012312369855251847121323023498570398425146325(false)
			_CScript.S0133012286733234294536190234985703984251463(true)

			local OcclusionIndex = 4 + CascadeShadowBCounter
			OcclusionIndex = nil

			_CScript.S07380971227376869513807302349857039(30, "RENDER_WORLD")
			RENDER_WORLD_SHADOWS({
				MyShaderZPassLight,
				MyShaderZPassLightMasked
			}, OcclusionIndex)
			_CScript.S0740123054989234860206930234985703(30)
			_CScript.S02081439170481309821005802349857039842514(false, false)
			_CScript.S0133012286733234294536190234985703984251463(false)
		else
			LIGHT_CACHE.UpdateStatus = 0
		end
	end

	_CScript.S00811662285112949213103702349857039842()
end

local function BefforeDisplay(Viewport, ProjM, CamMat, ScreenViewport)
	_FFILocalFuncs[176](Viewport)
	_FFILocalFuncs[174](Viewport)
	_CScript.S089214577458789980901724023498570398425(2, 1 / LightZPass, 1 / LightZPass, LightZPass, LightZPass)
	_CScript.S089301670716120038480552023498570398(1, CamMat.T)
	_CScript.S089301670716120038480552023498570398(4, ScreenViewport)
	_CScript.S030712978763095968679460023498570398425(DomeMatrix, CamMat)
	_CScript.S03150561756914826441530402349857039842(DomeMatrix.T, DomeMatrix.K, -2000000)

	DomeMatrix.T.w = 1

	_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, DomeMatrix)
end

local function Display_Spot_SM(FirstViewport, HKEY)
	local LIGHT_CACHE = ALL_LIGHTS[HKEY]

	if LIGHT_CACHE == nil or LIGHT_CACHE[1].LightPos == nil then
		return
	end

	local ParseShader = MyShaderApplyZPassLight_SPOT

	if LIGHT_CACHE.CastShadows then
		ParseShader = MyShaderApplyZPassLight_SPOT_SM
	end

	local lightPos = LIGHT_CACHE[1].LightPos
	local lightDir = LIGHT_CACHE[1].LightDirection
	local lightColor = LIGHT_CACHE.Color
	local lightLength = lightPos.w
	local lightFocale = lightDir.w
	local spotDist = _CScript.S038210741007811344794711023498570398425146(lightPos, lightDir, lightLength, lightFocale, CameraTranslation)
	local DT = BIG_Counter - LIGHT_CACHE[1].UpdateTimeBIG_Counter
	local falloff = clamp(LIGHT_CACHE.FallOff, 0, 0.99)
	local angle = math.atan(0.9 / lightFocale)
	local cosMin = math.cos(angle)
	local cosMax = math.cos(angle * falloff)

	_CScript.S089301670716120038480552023498570398(0, lightDir)
	_CScript.S089214577458789980901724023498570398425(3, DT, 1 / (cosMax - cosMin), -cosMin / (cosMax - cosMin), ZBIAS_FACTOR)
	_CScript.S089301670716120038480552023498570398(5, lightPos)
	_CScript.S089214577458789980901724023498570398425(6, lightColor.x, lightColor.y, lightColor.z, falloff)
	_CScript.S089301670716120038480552023498570398(7, LIGHT_CACHE[1].ProjZ)
	_CScript.S0891183274272391766701500234985703984(4, _CScript.S088415925969664529209780023498570398425146325278(LIGHT_CACHE[1].LIGHZBUFF1_Colors))
	_CScript.S088718360999246473446838023498570398(0, LIGHT_CACHE[1].LightCameras)
	_CScript.S088718360999246473446838023498570398(1, IdentityMat)
	_CScript.S0115108789149661153419190234985703984(true)
	_CScript.S01241184565433540774304202349857039842514(false)

	if spotDist < lightLength * 0.25 then
		_CScript.S012312369855251847121323023498570398425146325(true)
		_FFILocalFuncs[173](false, true, true)
	else
		_CScript.S012312369855251847121323023498570398425146325(false)
		_FFILocalFuncs[173](false, true, false)
	end

	_CScript.S0125110427719419049688350234985703984251(false)
	_FFILocalFuncs[95](LIGHT_CACHE[1].THE_SPHERE, ParseShader)

	if FirstViewport then
		LIGHT_CACHE.UpdateStatus = math.pow(lightLength / (lightLength + spotDist), 3)
	end

	_CScript.S012312369855251847121323023498570398425146325(false)
end

testI = 0

local function Display_Cascade_SM(FirstViewport, HKEY, OverSamplingFactor)
	local LIGHT_CACHE = ALL_LIGHTS[HKEY]

	if LIGHT_CACHE == nil then
		return
	end

	local MODE_1_LIGHT = LIGHT_CACHE.Mode
	LIGTHTCASCADENUMBER = LIGTHTCASCADENUMBER_MAX

	_CScript.S031815506233703828631609023498570398425(CascadeTresh, 1000, 0.25, 0.9, 0.0005)

	if FirstViewport and LIGHT_CACHE.GodRays and LIGHT_CACHE.GodRays ~= 0 then
		CascadeTresh.w = 1e-06

		if LIGHT_CACHE.CastShadows then
			SetTheDirectLightShaftFog(LIGHT_CACHE)
		else
			SetTheDirectLightShaftFog(nil)
		end
	end

	CascadeTresh.w = 1.2
	CascadeTresh.w = 8e-06
	local ParseShader = MyShaderApplyZPassLight_Direct

	_CScript.S031815506233703828631609023498570398425(QuadMinMax, -1, -1, 1, 1)
	_CScript.S03211707961981109325880502349857039842514(QuadMinMax, 16000000)

	local color = LIGHT_CACHE.Color
	local colFactor = 1
	local CascadeCount = 0

	if LIGHT_CACHE.CastShadows then
		CascadeCount = LIGTHTCASCADENUMBER
	else
		colFactor = NoShadowSunFactor
	end

	_CScript.S089214577458789980901724023498570398425(6, color.x * colFactor, color.y * colFactor, color.z * colFactor, color.w)

	CascadeTresh.w = CascadeTresh.w * 2^LIGTHTCASCADENUMBER
	local DoInfinite = 0

	for CascadeShadowBCounter = DoInfinite, CascadeCount do
		local ZBias = CascadeTresh.w
		local DT = 0
		local DTPlus1 = 0

		if CascadeShadowBCounter == 0 then
			local InverseCam = LIGHT_CACHE[CascadeShadowBCounter + 1].LightCameras * 1e-05
			InverseCam.T.w = 1000
			local InverseCam_LevelMinus1 = IdentityMat * 1000000000

			if CascadeShadowBCounter < LIGTHTCASCADENUMBER and LIGHT_CACHE.CastShadows then
				InverseCam_LevelMinus1 = LIGHT_CACHE[CascadeShadowBCounter + 1].LightCameras

				if LIGHT_CACHE[CascadeShadowBCounter + 1] and LIGHT_CACHE[CascadeShadowBCounter + 1].UpdateTimeBIG_Counter then
					DTPlus1 = BIG_Counter - LIGHT_CACHE[CascadeShadowBCounter + 1].UpdateTimeBIG_Counter
				end
			end

			_CScript.S088718360999246473446838023498570398(0, InverseCam)
			_CScript.S088718360999246473446838023498570398(1, InverseCam_LevelMinus1)
		else
			ParseShader = MyShaderApplyZPassLight_Direct_SM
			local InverseCam = LIGHT_CACHE[CascadeShadowBCounter].LightCameras
			local InverseCam_LevelMinus1 = Matrix()

			if CascadeShadowBCounter < LIGTHTCASCADENUMBER then
				InverseCam_LevelMinus1 = LIGHT_CACHE[CascadeShadowBCounter + 1].LightCameras
			end

			_CScript.S0891183274272391766701500234985703984(4, _CScript.S088415925969664529209780023498570398425146325278(LIGHT_CACHE[CascadeShadowBCounter].LIGHZBUFF1_Colors))
			_CScript.S088718360999246473446838023498570398(0, InverseCam)
			_CScript.S088718360999246473446838023498570398(1, InverseCam_LevelMinus1)

			ZBias = LIGHT_CACHE[CascadeShadowBCounter].LightMatrix.I:Norm() / 200000000
			ZBias = math.max(ZBias, 2.5e-06) * ZBIAS_FACTOR

			if CascadeShadowBCounter >= 2 then
				ZBias = ZBias * 2
			end
		end

		if CascadeShadowBCounter == LIGTHTCASCADENUMBER then
			CascadeTresh.y = 0
		end

		if LIGHT_CACHE[CascadeShadowBCounter] and LIGHT_CACHE[CascadeShadowBCounter].UpdateTimeBIG_Counter then
			DT = BIG_Counter - LIGHT_CACHE[CascadeShadowBCounter].UpdateTimeBIG_Counter
		end

		_CScript.S089214577458789980901724023498570398425(3, DT, 0, 0, ZBias)
		_CScript.S089214577458789980901724023498570398425(4, DTPlus1, 0, 0, 0)

		if LIGHT_CACHE[1] then
			_CScript.S031901608211730082787987023498570398(VecTmp, LIGHT_CACHE[1].LightDirection)
			VecTmp:Normalize()
			_CScript.S089301670716120038480552023498570398(0, VecTmp)
			_CScript.S089301670716120038480552023498570398(5, LIGHT_CACHE[1].LightPos)
		end

		if CascadeShadowBCounter ~= 0 then
			_CScript.S089301670716120038480552023498570398(7, LIGHT_CACHE[CascadeShadowBCounter].ProjZ)
		end

		CascadeTresh.x = 1
		CascadeTresh.z = 0.75
		CascadeTresh.w = CascadeTresh.w * 0.5

		_FFILocalFuncs[173](false, true, true)
		_CScript.S01181055763692645060762502349857(QuadMinMax, ParseShader)
	end
end

function Precompute_ALL_Light(VIEWPORTBAG, CamMat, SHADOW_ENABLE, Quality)
	local bestSpotStatus = -1
	local bestSpot = nil
	local bestSpotIndex = 1
	ALL_LIGHTS_SORTED_FAST_UPFATE_PACK_RENDERCOUNTER_ODD = not ALL_LIGHTS_SORTED_FAST_UPFATE_PACK_RENDERCOUNTER_ODD
	ALL_LIGHTS_SORTED_NUM = ALL_LIGHTS_SORTED_LOW_UPFATE_PACK
	local BESTSORTIDX = 1

	if ALL_LIGHTS_SORTED_FAST_UPFATE_PACK_RENDERCOUNTER_ODD then
		BESTSORTIDX = ALL_LIGHTS_SORTED_FAST_UPFATE_PACK_UPINDX % ALL_LIGHTS_SORTED_FAST_UPFATE_PACK + 1
	else
		BESTSORTIDX = ALL_LIGHTS_SORTED_FAST_UPFATE_PACK_UPINDX % (ALL_LIGHTS_SORTED_NUM - ALL_LIGHTS_SORTED_FAST_UPFATE_PACK) + ALL_LIGHTS_SORTED_FAST_UPFATE_PACK
		ALL_LIGHTS_SORTED_FAST_UPFATE_PACK_UPINDX = ALL_LIGHTS_SORTED_FAST_UPFATE_PACK_UPINDX + 1
	end

	local VPTRBN = _CScript.S002917129185647812613225023498570(SPOT_LUMS_STACK)

	for u = 1, VPTRBN do
		local HKEY, Type, Dir, Pos, Color, FarClip, ShadowBuff, EmitInProbeLight, FallOff, GodRays = _EngineFuncs[389](SPOT_LUMS_STACK, u - 1)
		local value = {
			Typ = Type,
			Dir = Dir,
			Pos = Pos,
			Color = Color,
			FarClip = FarClip,
			HKEY = HKEY,
			CastShadows = ShadowBuff and SHADOW_ENABLE,
			ProbelightActiv = EmitInProbeLight,
			FallOff = FallOff,
			GodRays = GodRays
		}

		if value.Color.w > 0 then
			local DotProduct = 1

			if value.Typ == 1 then
				_CScript.S031901608211730082787987023498570398(VecTmp2, CamMat.T)
				_CScript.S03221697636299790087514202349857039842514(VecTmp2, value.Pos)
				_CScript.S031901608211730082787987023498570398(VecTmp, value.Dir)
				VecTmp2:Normalize()
				VecTmp:Normalize()

				DotProduct = value.Dir * VecTmp2

				_CScript.S03201601318928279263091202349857039842514632(VecTmp2, VecTmp2, VecTmp)

				local SP = math.min(math.max(0, (1 - math.tan(math.asin(VecTmp2:Norm())) * value.Dir.w) * 10), 1)^4
				DotProduct = DotProduct * 0.125
				DotProduct = DotProduct * SP
			end

			if DotProduct > 0 then
				_CScript.S031901608211730082787987023498570398(VecTmp, value.Color)
				_CScript.S03211707961981109325880502349857039842514(VecTmp, value.Color.w * DotProduct^0.25)
				AddLensFlare(VecTmp, value.Pos)
			end
		end

		if value.Typ == 1 then
			local status = PrePrecompute_Spot_SM(value)

			if not value.CastShadows then
				Precompute_Spot_SM(value)
			else
				if ALL_LIGHTS[HKEY].SortIndex and ALL_LIGHTS[HKEY].SortIndex == BESTSORTIDX then
					status = 100000000000.0
				end

				if bestSpotStatus < status then
					bestSpotStatus = status
					bestSpot = value
				end
			end
		elseif value.Typ == 0 then
			SunDir = value.Dir

			Precompute_Cascade_SM(CamMat, value)

			if Quality and Quality >= 2 then
				Precompute_Cascade_SM(CamMat, value)
			end
		end
	end

	local AtleastOneLigthHasBeenRemoved = false

	for idx, Value in pairs(ALL_LIGHTS) do
		if Value.Inactive and #Value == 1 then
			AtleastOneLigthHasBeenRemoved = true

			_EngineFuncs[296](Value[1].LIGHZBUFF1_Colors)
			_EngineFuncs[296](Value[1].THE_SPHERE)

			ALL_LIGHTS[idx] = nil
		end
	end

	if AtleastOneLigthHasBeenRemoved then
		for i = 1, #ALL_LIGHTS_SORTED do
			while ALL_LIGHTS_SORTED[i] and not ALL_LIGHTS[ALL_LIGHTS_SORTED[i]] do
				table.remove(ALL_LIGHTS_SORTED, i)
			end
		end
	end

	if bestSpot then
		Precompute_Spot_SM(bestSpot)
	end

	if #ALL_LIGHTS_SORTED > 1 then
		ALL_LIGHTS_SORTED_FAST_UPFATE_PACK = 0
		local FFV = ALL_LIGHTS[ALL_LIGHTS_SORTED[1]].UpdateStatus
		ALL_LIGHTS_SORTED_LOW_UPFATE_PACK = #ALL_LIGHTS_SORTED

		for i = 1, #ALL_LIGHTS_SORTED do
			if ALL_LIGHTS[ALL_LIGHTS_SORTED[i]].Inactive == true then
				ALL_LIGHTS[ALL_LIGHTS_SORTED[i]].UpdateStatus = 0
				ALL_LIGHTS_SORTED_LOW_UPFATE_PACK = ALL_LIGHTS_SORTED_LOW_UPFATE_PACK - 1
			end

			if ALL_LIGHTS[ALL_LIGHTS_SORTED[i]].UpdateStatus > FFV * 0.95 then
				ALL_LIGHTS_SORTED_FAST_UPFATE_PACK = ALL_LIGHTS_SORTED_FAST_UPFATE_PACK + 1
			end
		end

		for i = 1, #ALL_LIGHTS_SORTED - 1 do
			if ALL_LIGHTS[ALL_LIGHTS_SORTED[i]].UpdateStatus < ALL_LIGHTS[ALL_LIGHTS_SORTED[i + 1]].UpdateStatus then
				ALL_LIGHTS_SORTED[i] = ALL_LIGHTS_SORTED[i + 1]
				ALL_LIGHTS_SORTED[i + 1] = ALL_LIGHTS_SORTED[i]
			end
		end

		for i = 1, #ALL_LIGHTS_SORTED do
			ALL_LIGHTS[ALL_LIGHTS_SORTED[i]].SortIndex = i
		end
	end

	_EngineFuncs[392](0)

	return SunDir
end

function Light_Compute_Everything(VIEWPORTBAG, HeadMat)
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	SHADOW_ENABLE, SHADOW_QUALITY_FREQUENCY = RL_GetShadowParam()
	local Ret = Precompute_ALL_Light(VIEWPORTBAG, HeadMat, SHADOW_ENABLE, SHADOW_QUALITY_FREQUENCY)

	Display_ALL_SM_BAG(VIEWPORTBAG, Stereo_X4, DynamicOsampling, SHADOW_ENABLE)

	SunDir = Ret

	return Ret
end

function Display_ALL_SM(CamMat, ScreenViewport, Viewport, Focale, ProjM, FirstViewport, IsProbeLight, OverSamplingFactor, SHADOW_ENABLE)
	_CScript.S0167054426215364986506080234985703984251("Display ALL Shadow lights")
	BefforeDisplay(Viewport, ProjM, CamMat, ScreenViewport)

	OverSamplingFactor = OverSamplingFactor or 1
	CameraTranslation = CamMat.T

	if FirstViewport then
		_CScript.S01680913325092439997461102349857039842514632(0)

		local VPTRBN = _CScript.S002917129185647812613225023498570(SPOT_LUMS_STACK)

		for u = 1, VPTRBN do
			local HKEY, Type, Dir, Pos, Color, FarClip, ShadowBuff, EmitInProbeLight, FallOff, GodRays = _EngineFuncs[389](SPOT_LUMS_STACK, u - 1)

			if not IsProbeLight or EmitInProbeLight then
				if Type == 0 then
					Display_Cascade_SM(FirstViewport, HKEY, OverSamplingFactor)
				else
					Display_Spot_SM(FirstViewport, HKEY)
				end
			end
		end

		_CScript.S0174113880908175101232590234985703984251463(0)
	end

	if IsProbeLight then
		_CScript.S0122083603697129205883420234985703984251463(0, true)
	end

	_CScript.S013507494675749593028926023498570398425146325(0)
	_CScript.S00811662285112949213103702349857039842()
end

function Display_ALL_SM_BAG(VIEWPORTBAG, Stereo_X4, OverSamplingFactor, SHADOW_ENABLE)
	FirstViewport = true
	local ACCRENDER = RL_GetACCUMRENDER()

	if not ACCRENDER then
		return
	end

	_FFILocalFuncs[178](ACCRENDER)

	local ARENDER = RL_GetARENDER()
	local PRENDER = RL_GetPRENDER()
	local ZRENDER = RL_GetZRENDER()
	local VFRENDER = RL_GetVFRENDER()
	local NRENDER = RL_GetNRENDER()

	_CScript.S0891183274272391766701500234985703984(0, ARENDER)
	_CScript.S0891183274272391766701500234985703984(1, NRENDER)
	_CScript.S0891183274272391766701500234985703984(2, PRENDER)
	_CScript.S0891183274272391766701500234985703984(3, ZRENDER)
	_CScript.S0891183274272391766701500234985703984(5, VFRENDER)
	_CScript.S0201042675899702849330190234985703984251()
	_FFILocalFuncs[109](0, BACKEDBACKGROUND)

	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsFullyInterpolated then
			if u <= 2 then
				_CScript.S017211659872073315674658023498570398425146(Stereo_X4)
			end

			if V_BB then
				_CScript.S015908562463960088166909023498570398425146(V_BB, V_BB)
			end

			_CScript.S016109674915421321626244023498570398425146325(UAAX, UAAY)
			Display_ALL_SM(Camera, Vwprt, VwprtInPixels, Focale, ProjM, FirstViewport, IsProbeLight, DynamicOsampling, SHADOW)
			_CScript.S017211659872073315674658023498570398425146(false)

			FirstViewport = false
		end
	end

	_CScript.S0115108789149661153419190234985703984(false)
	_CScript.S01241184565433540774304202349857039842514(false)
	_CScript.S012312369855251847121323023498570398425146325(false)
	_FFILocalFuncs[173](false, false)
	_CScript.S02071769971596940578820602349857039842514()
end

local MyShaderFirstinit = _EngineFuncs[292]([[
				float4 result = 0;
				float4 Albedo = LOAD(tx0,TargetCoord);
				float OoZDepth = -LOAD(tx3,TargetCoord).x;
				result.xyz = vector0.yzw * Albedo.xyz;
				if (OoZDepth != 0) 
				{
					RETURN(result);
				}

				float4 BackG = FETCH3_B(Cub0,mul((WorldPos-vector1),m3)) * vector0.x;
				result.xyz += BackG;
				RETURN(result);
			]])

local function Display_LightGlobal(CamMat, ScreenViewport, Viewport, Focale, ProjM, CamMat_Huge, AmbiantLight, IsProbeLight)
	local ACCRENDER = RL_GetACCUMRENDER()

	if not ACCRENDER then
		return
	end

	_FFILocalFuncs[178](ACCRENDER)
	_FFILocalFuncs[176](Viewport)
	_FFILocalFuncs[173](false, false)
	_CScript.S031901608211730082787987023498570398(QuadMinMax, Focale)
	_CScript.S03211707961981109325880502349857039842514(QuadMinMax, 200000)

	local ARENDER = RL_GetARENDER()
	local PRENDER = RL_GetPRENDER()
	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()

	_CScript.S030712978763095968679460023498570398425(DomeMatrix, CamMat)
	_CScript.S03150561756914826441530402349857039842(DomeMatrix.T, DomeMatrix.K, -200000)

	DomeMatrix.T.w = 1

	_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, DomeMatrix)
	_EngineFuncs[257]()
	_FFILocalFuncs[176](Viewport)

	local ParseShader = MyShaderFirstinit

	if IsProbeLight and BACKGROUND_FOR_PROBE then
		_FFILocalFuncs[109](0, BACKGROUND_FOR_PROBE)
	else
		_FFILocalFuncs[109](0, BACKEDBACKGROUND)
	end

	_CScript.S089214577458789980901724023498570398425(0, SKYSTRENGHT * 0.5, AmbiantLight.x, AmbiantLight.y, AmbiantLight.z)
	_CScript.S089301670716120038480552023498570398(1, CamMat.T)
	_CScript.S0891183274272391766701500234985703984(0, ARENDER)
	_CScript.S0891183274272391766701500234985703984(1, NRENDER)
	_CScript.S0891183274272391766701500234985703984(2, PRENDER)
	_CScript.S0891183274272391766701500234985703984(3, ZRENDER)
	_CScript.S088718360999246473446838023498570398(3, BACKGROUND_MAT)
	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[109](0, BACKEDBACKGROUND)
end

function COMBUF_ACCEPT_Context()
	return _CScript.S006810334025628906725786023498570398425()
end

function COMBUF_ACCEPT_Combuf()
	return not _CScript.S037500975251845704011988023498570()
end

LuaExecute = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\LUA_Execute[" .. _CScript.S03770792633994897650922102349857039842514() .. "].LUA")

if _CScript.S06701413753424859944311602349857039() then
	function COMBUF_ACCEPT_Context()
		return false
	end

	function COMBUF_ACCEPT_Combuf()
		return false
	end
end

function COMBUF_Start()
	return
end

function COMBUF_Stop()
	return
end

function COMBUF_Play()
	return
end

function COMBUF_Flush()
	return
end

function COMBUF_Enabled()
	return false
end

function COMBUF_OverRideFunc(OverLoadFunc, EventNum, Priority)
	return
end

if COMBUF_ACCEPT_Context() then
	CmdListId = -1

	function COMBUF_Start()
		_CScript.S007007456185567545496257023498570398425146325278()
	end

	function COMBUF_Stop()
		CmdListId = _CScript.S0082129670598960665737560234985703984251463252()
	end

	function COMBUF_Play()
		_CScript.S008302202484073618720893023498570398425146(CmdListId)
	end

	function COMBUF_Flush()
		return
	end

	function COMBUF_Enabled()
		return true
	end
elseif COMBUF_ACCEPT_Combuf() then
	DEFBAGTEST = _CScript.S0425050575272361228949370234985703984251463("DEFBAGTEST[" .. _CScript.S03770792633994897650922102349857039842514() .. "].BAG")
	local CB_functionList = {
		"DRW_SetRenderTargetCubeMap",
		"DRW_Stencil_SetState",
		"DRW_ResourceStatUpdate",
		"SCENE_RenderFreezeSwapContext",
		"DRW_SetDecalRenderFilter",
		"SCENE_RenderBAG",
		"SCENE_OcclusionCullingBAG",
		"SCENE_RenderBAG_ShaderList",
		"DRW_SetOclusionCullingMode",
		"DRW_Render_SetDisplacementTexture",
		"DRW_QuadTexOT",
		"DRW_QuadTex",
		"DRW_QuadOriented",
		"DRW_Text_RightAligned",
		"DRW_Text_HCentered",
		"DRW_Text_VCentered",
		"DRW_Text_HVCentered",
		"DRW_QuadFullOT",
		"DRW_NoSetTexture0",
		"DRW_QuadFull",
		"DRW_StereoStart_Only_V",
		"DRW_SetStereoFocale_X4",
		"DRW_SetTemporalAAFinalAdd",
		"DRW_SetVisibilitySurfaceCulling",
		"DRW_StereoStart",
		"DRW_StereoStop",
		"SCENE_Render",
		"PICK_SetID",
		"SHADER_SetVector",
		"SHADER_SetTexture",
		"SHADER_SetMatrix",
		"SHADER_SetTextureCub",
		"DRW_Transparency_Copy",
		"DRW_Transparency_Hide",
		"DRW_Transparency_Alpha",
		"DRW_SetTargetList",
		"DRW_SetRenderTargetDepthBuffer",
		"DRW_Transparency_Mul",
		"SECTOR_RenderTest",
		"DRW_Transparency_Add",
		"DRW_Transparency_AlphaPremult",
		"DRW_Text",
		"DRW_TextSetFont",
		"DRW_TextSetScale",
		"DRW_ZBuffer",
		"DRW_ClearRenderTarget",
		"DRW_SetRenderTarget",
		"DRW_SetClipping",
		"DRW_AddRenderTarget",
		"DRW_SetProjPerPixels",
		"DRW_SetMatrix_WORLD",
		"DRW_SetMatrix_CAMERA",
		"DRW_SetMatrix_PROJ",
		"DRW_SetMatrix_PCW",
		"DRW_SetProjPerspectiv",
		"DRW_SetViewPort",
		"DRW_Render_NoCulling",
		"DRW_Render_NoBackFace",
		"DRW_Render_ZSlopeDirect",
		"DRW_Render_ZSlopeSpot",
		"DRW_Render_BackFaceInvert",
		"DRW_Render_Wired",
		"DRW_Reset",
		"DRW_SetRequireObjectFlags",
		"DRW_EndDebugMarker",
		"DRW_StartDebugMarker",
		"HUGE_SetCameraHugeCoord",
		"LUA_CALL"
	}
	local functionPtr = {}
	local functionPtrRevert = {}

	for i = 1, #CB_functionList do
		functionPtr[i] = 0

		if _G[CB_functionList[i]] then
			functionPtr[i] = _G[CB_functionList[i]]
			functionPtrRevert[LUA_Func_To_ID(_G[CB_functionList[i]])] = CB_functionList[i]
		end
	end

	function COMBUF_Start()
		for i = 1, #CB_functionList do
			_G[CB_functionList[i]] = function (...)
				_EngineFuncs[391](DEFBAGTEST, LUA_Func_To_ID(functionPtr[i]))
				_EngineFuncs[391](DEFBAGTEST, ...)
			end
		end
	end

	function COMBUF_Stop()
		for i = 1, #CB_functionList do
			_G[CB_functionList[i]] = functionPtr[i]
		end

		_CScript.S0037115301515475976860730234(DEFBAGTEST)
	end

	function COMBUF_Play()
		_EngineFuncs[357](LuaExecute, "Run", DEFBAGTEST)
	end

	function COMBUF_Flush()
		_CScript.S0037115301515475976860730234(DEFBAGTEST)
		COMBUF_Play()
	end

	function COMBUF_Enabled()
		return true
	end
end

if COMBUF_Enabled() then
	function COMBUF_OverRideFunc(OverLoadFunc, EventNum, Priority)
		HasBeenTriggered = false

		if COMBUF_Enabled() then
			_G[OverLoadFunc .. "_3nd"] = _G[OverLoadFunc]

			_G[OverLoadFunc .. "_2nd"] = function (...)
				if HasBeenTriggered == false then
					COMBUF_Start()

					GlobalRet = _G[OverLoadFunc .. "_3nd"](...)

					COMBUF_Stop()

					HasBeenTriggered = true
				end
			end

			_EngineFuncs[377](EventNum, OverLoadFunc .. "_2nd", Priority or 2147483648.0)

			_G[OverLoadFunc] = function (...)
				if HasBeenTriggered == true then
					COMBUF_Play()
				else
					_G[OverLoadFunc .. "_3nd"](...)
				end

				HasBeenTriggered = false

				return GlobalRet
			end
		end
	end
end

COMBUF_OverRideFunc("Light_Compute_Everything", 185)
