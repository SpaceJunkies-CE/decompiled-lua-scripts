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

VOLUMETRIC_FOG = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\VOLUMETRIC_FOG.LUA")
POST_EFFECT = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\POST_EFFECT.LUA")
LENSFLARE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\LENS_FLARE.LUA")
PROBELIGHTS_LUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PROBELIGHTS.LUA")
CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
VECTOR_FLOW2 = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\VECTOR_FLOW2.LUA")
local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()
MyShaderCopy_Viewport = _EngineFuncs[292]([[
	float2 TextcoordRecentered = (TexCoord) * (vector0.zw - vector0.xy) +vector0.xy;
	float4 Ret = max(FETCHCLAMP_B(tx0,TextcoordRecentered),0);
#define LINEAR 0.05
	Ret = log(Ret/LINEAR + 1) * LINEAR;
	Ret.a = 0;
	RETURN(Ret);
	]])
MyShaderCopyUpdateTex = _EngineFuncs[292]("RETURN((FETCH_B(tx0,TexCoord))*10);")
MyShaderCopyUpdateTexAndDepth = _EngineFuncs[292]([[
RETURN_TYPE rt;
rt.color = FETCH_B(tx0,TexCoord)*10;

float z = 1 - FETCH_P(tx1,TexCoord).x;
rt.depth = (m0._33 * z - m0._43) / (z * m0._34);
rt.depth = 1-rt.depth;
rt.depth = z;

return rt;
]], [[
struct ShaderOut {
	float4 color : SV_Target0;
	float  depth : SV_Depth;
};
#undef RETURN_TYPE
#undef RETURN_SEMANTIC
#define RETURN_TYPE ShaderOut
#define RETURN_SEMANTIC
]])

function UPDATE_CUBEMAP(ViewportSource, Param_MediaSrc, Param_MediaDst, CubeMapFaceNumber)
	if Param_MediaDst then
		_CScript.S0167054426215364986506080234985703984251("Update Cubemap")
		_FFILocalFuncs[109](0)
		_CScript.S0153141609118909584591300234985703984251463252(Param_MediaDst, CubeMapFaceNumber)
		_CScript.S0144022757359343881487210234985703984(Matrix(), Matrix(), Matrix())
		_FFILocalFuncs[195]()
		_FFILocalFuncs[173](false, false)
		_FFILocalFuncs[172](false, false, 0)
		_CScript.S02071769971596940578820602349857039842514()
		_CScript.S089301670716120038480552023498570398(0, ViewportSource)
		_CScript.S0891183274272391766701500234985703984(0, Param_MediaSrc)
		_CScript.S01241184565433540774304202349857039842514(true)
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, _CScript.S043300792042873622743434023498570(Param_MediaDst).x, _CScript.S043300792042873622743434023498570(Param_MediaDst).y), MyShaderCopy_Viewport)
		_CScript.S01241184565433540774304202349857039842514(false)
		_FFILocalFuncs[178]()
		_CScript.S00811662285112949213103702349857039842()
	end
end

function UpdateCubeMap_BAG(VIEWPORTBAG)
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if IsProbeLight then
			UPDATE_CUBEMAP(Vwprt, RL_GetACCUMRENDER(), IsProbeLight, PLSFI)
		end
	end
end

local function GetGrowTMF(HeadPos, Position, TM)
	local dist = (Position - HeadPos):Norm()
	dist = math.min(dist * 0.01 / 85, 1)
	dist = 0.4 * 1 / (1 + math.exp(-6 * (2 * dist - 1))) + 0.1
	local TMF = dist * 5
	TMF = TMF * TM

	return TMF
end

local ELECTRIC_NOISE = _CScript.S04260337395015127791801002349857("W:32 H:1024 B:1 T:3 Z:0 C:N V:32 [ELEC_NOISE] VOID")
local NoiseSampleFunction = [[
	float noise( in float3 x )
	{
		x *= 32.0;
		x += 0.5;
	    float3 p = floor(x);
	    float3 f = frac(x);
		//f = f*f*(3.0-2.0*f);
		f = smoothstep(0, 1, f);
		x = p + f;
		x -= 0.5;
		x /= 32.0;
		return FETCH3LOD_B(Volum0, x.xyz, 0).x;
	}
]]
local ShaderElectric = _EngineFuncs[292]([[
#define SPEED vector3.y
#define TIME vector0.x * SPEED
#define TIME_FACTOR_1 TIME * 0.01
#define TIME_FACTOR_3 TIME * 0.025

#define TILING vector3.x

#define ELECTRIC_COLOR vector2
#define LOCALPOS LocalPos.xyz * 0.5 * TILING

		float4 R = 0;

		float distAtt = saturate(ScreenPos.z / 5000);
		float3 sampleDir;
		float3 scaledPos = LOCALPOS / max(1, pow(ScreenPos.z * 0.02,0.15));

		sampleDir = scaledPos * 0.0025 + TIME_FACTOR_1;
		float sampleNoise3 = noise(sampleDir);
		float3 sampleColor3 = sampleNoise3;
		R += float4(sampleColor3,1) * 1;

		if (ScreenPos.z < 3000 * TILING)
		{
			sampleDir = scaledPos * 0.005 + TIME_FACTOR_3;
			float sampleNoise4 = noise(sampleDir);
			float3 sampleColor4 = sampleNoise4;
			R += float4(sampleColor4,1) * 0.4;
		}

		if (ScreenPos.z < 1500 * TILING)
		{
			sampleDir = scaledPos * 0.01 + TIME * 0.02;
			float sampleNoise5 = noise(sampleDir);
			float3 sampleColor5 = sampleNoise5;
			R += float4(sampleColor5,1) * 0.2;
		}

		if (ScreenPos.z < 500 * TILING)
		{
			sampleDir = scaledPos * 0.03 + TIME * 0.02;
			float sampleNoise6 = noise(sampleDir);
			float3 sampleColor6 = sampleNoise6;
			R += float4(sampleColor6,1) * 0.1;
		}

		R.r /= R.a;
		R.rgba = pow(1 - (2 * abs(R.r - 0.5)), 30);

		R.rgba = pow(R.rgba, 8 * (1-sqrt(distAtt)) + 6);
		R *= ELECTRIC_COLOR;

		float4 burst = R * pow(sampleNoise3, 4);
	
		R = R * 0.5 + burst * 15;
		R.rgb *= 5;
		R.rgb *= R.a;
		R.a = 0;

		RETURN(R);
	]], NoiseSampleFunction)
local ShaderForceField = _EngineFuncs[292]([[
#define SPEED vector3.y
#define TIME vector0.x * SPEED

#define TIME_FACTOR_ARC TIME * 0.013
#define TIME_FACTOR_1 TIME * 0.05
#define TIME_FACTOR_3 TIME * 0.01

#define MAIN_COLOR vector1.rgb
#define ARC_COLOR vector2.rgb
#define DAMAGE_COLOR vector3.rgb

#define TILING vector3.x
#define LOCALPOS LocalPos.xyz * TILING

		float4 R = 0;
		R.a = 0.05;
		float3 sampleDir = 0;

		// Perlin

		sampleDir = LOCALPOS * 2 * 0.008 + TIME_FACTOR_1;
		float sampleNoise3 = noise(sampleDir);
		float3 sampleColor3 = MAIN_COLOR * sampleNoise3;

		sampleDir = LOCALPOS * 2 * 0.005 + TIME_FACTOR_3;
		float sampleNoise4 = noise(sampleDir);
		float3 sampleColor4 = MAIN_COLOR * 0.5 * sampleNoise4;

		R.rgb = sampleColor3 * 0.5 + sampleColor4 * 1;

		// Arc

		sampleDir = LOCALPOS * 2 * 0.001 + TIME_FACTOR_ARC;
		float sampleNoise2 = noise(sampleDir);
		float sampleNoise22 = pow(saturate(1 - (2 * abs(sampleNoise2 - 0.5))), 15);
		R.rgb += 1 * sampleNoise2 * ARC_COLOR;
		R.rgb += 3 * sampleNoise22 * ARC_COLOR;
		R.rgb /= 1.5;
		R.rgb *= vector4.x;
		
		R.rgb *= R.a;
		R.a += vector4.y; 

		RETURN(R);
	]], NoiseSampleFunction)

function GetShaderForceField()
	return ShaderForceField
end

local ShaderEdge = _EngineFuncs[292]([[
#define COLOR vector1
#define CAMPOS vector3
#define EDGE_DETECTION_FACTOR vector0.x
#define TIME vector4.y
#define SPEED vector4.z

	float4 R = 0;

	// normal
	float4 normale = 0;
	float3 EyeDir = WorldPos.xyz - CAMPOS.xyz;
	if (((length(ddx( TexCoord ))*length(ddy( TexCoord )))*100000000)<1)
		normale.rgb = PosNormale;
	else
	{
		EyeDir = -normalize(EyeDir);
		float3x3 M = cotangent_frame( PosNormale, -EyeDir, TexCoord , 1);
		normale.rgb = normalize(mul(((FETCH_B(tx1,TexCoord)).xyz - 0.5)* float3(2.0,-2,2),M));
	}

	// geometric edge
	float d = smoothstep(0, 1, 1 - min(EDGE_DETECTION_FACTOR * abs(dot(normale.xyz, EyeDir)), 1));

	R.rgb = d * COLOR.xyz;
	R.rgb *= vector4.x;
	
	// internal
#define TILING 0.3
#define LOCALPOS LocalPos.xyz * TILING
float3 sampleDir = 0;
#define TIME_FACTOR_1 TIME * 0.05 * 0.4
#define TIME_FACTOR_3 TIME * 0.01 * 0.4

sampleDir = LOCALPOS * 2 * 0.008 + TIME_FACTOR_1;
float sampleNoise3 = noise(sampleDir);
float sampleColor3 = sampleNoise3;

sampleDir = LOCALPOS * 2 * 0.005 + TIME_FACTOR_3;
float sampleNoise4 = noise(sampleDir);
float sampleColor4 = 0.5 * sampleNoise4;

float fx = sampleColor3 * 0.5 + sampleColor4 * 1;
float4 fx1 = pow(1 - (2 * abs(fx - 0.5)), 15) * pow(COLOR, 0.95);
float4 fx2 = smoothstep(0.49, 0.51, fx) * COLOR;
float4 fx3 = (1 - smoothstep(0.49, 0.51, fx)) * smoothstep(0, 1, COLOR);
float4 fxColor = fx1 * 1 + fx2 * 0.5 + fx3 * 0.5;

float s = step(0.5, SPEED);
R.rgb = lerp(R.rgb * (1 * (1 - s) + 1), fxColor.xyz, s * 0.5);
	
	/*float f = LocalPos.y * 1 - TIME * 6.28 * 1;
	float4 i = max(0, 2 * sin(f)) * COLOR;
	i *= min(1, LocalPos.y * 0.01);*/
	//R += step(0.5, SPEED) * 0.1 * i;

	R.a = saturate(0.35 + length(R.rgb) * 0.66);

	RETURN(R);
]], BumpCalc .. NoiseSampleFunction)

function GetShaderEdge()
	return ShaderEdge
end

local ShaderHologram = _EngineFuncs[292]([[
#define COLOR vector1
#define CAMPOS vector3
#define CAMDIR vector2
#define EDGE_DETECTION_FACTOR vector0.x
#define NOISE_TILING vector0.z
#define NOISE_INTENSITY vector0.w
#define TIME_S vector0.y
#define FBX_INDEX vector4.x

	float4 R = 0;

	// normal
	float4 normale = 0;
	float3 EyeDir = normalize(WorldPos.xyz - CAMPOS.xyz);
	if (((length(ddx( TexCoord ))*length(ddy( TexCoord )))*100000000)<1)
		normale.rgb = PosNormale;
	else
	{
		//EyeDir = -normalize(EyeDir);
		float3x3 M = cotangent_frame( PosNormale, EyeDir, TexCoord , 1);
		normale.rgb = normalize(mul(((FETCH_B(tx1,TexCoord)).xyz - 0.5)* float3(2.0,-2,2),M));
	}

	// geometric edge
	float d = smoothstep(0, 1, 1 - min(EDGE_DETECTION_FACTOR * abs(dot(normale.xyz, EyeDir)), 1));
	float f = (1 - saturate(abs(dot(normale.xyz, EyeDir))));
	f = 0.1 * pow(f, 3.5);

	R.rgb = f * COLOR.rgb * 5;
	R.a = COLOR.a;

	// noise
	float noise1 = FETCH3LOD_B(Volum0, WorldPos.xyz * 0.035 + TIME_S * CAMDIR.xyz * 0.9, 0).x;
	float noise = noise1;
	R.rgb += NOISE_INTENSITY * pow((1 - d), 10) * 0.025 * noise * COLOR.rgb;

	// diags
	float timeS = TIME_S + FBX_INDEX * 0.01;
	float factor = cos(timeS % 4 + sin(timeS % 3));
	float factor2 = cos(2 * timeS % 2 - 0.5 * sin(timeS % 5 + 100));
	float noise2 = FETCH3LOD_B(Volum0, WorldPos.xyz * 0.0001 + timeS * 0.02, 0).x;
	noise2 = saturate(noise2 - 0.4);
	float diag = pow(saturate(sin(0.07 / NOISE_TILING * WorldPos.z + 10 * factor)), 10);
	float diag2 = pow(saturate(sin(0.04 / NOISE_TILING * WorldPos.z - 4 * factor2)), 10);
	float diag3 = pow(saturate(sin(0.4 / NOISE_TILING * WorldPos.z - 20 * timeS)), 2);

	R.rgb += NOISE_INTENSITY * (0.25 + 0.3 * noise2) * diag * COLOR.rgb * 0.1;
	R.rgb += NOISE_INTENSITY * (0.15 + 0.8 * noise2) * diag2 * COLOR.rgb * 0.1;
	R.rgb += NOISE_INTENSITY * (0.01 + 0.1 * noise2) * diag3 * COLOR.rgb * 0.1;
	//R = diag3;
	//R.a = 1;

	R.a = COLOR.a;

	RETURN(R);
]], BumpCalc)

function GetHologramShader()
	return ShaderHologram
end

function RENDER_TRANSPARENCY_GROW(Viewport, DrawOcclusionIndex, DynamicOO)
	local Stereo_X4, DynamicOsampling, modeSpectator = RL_GetMostUsedGlobals()
	ACCUMRENDER = RL_GetACCUMRENDER()

	_CScript.S0167054426215364986506080234985703984251("Render Transparency GROW")
	_FFILocalFuncs[178](ACCUMRENDER)
	_FFILocalFuncs[176](Viewport)
	_FFILocalFuncs[173](false, true)
	_CScript.S0206177247218623581130830234985703984251463252784()

	local time = _CScript.S09231836102136961342571202349857039() * 0.001

	_CScript.S089301670716120038480552023498570398(0, Vector4(time, 0, 0, 0))
	_FFILocalFuncs[108](0, ELECTRIC_NOISE)

	if modeSpectator then
		DrawOcclusionIndex = nil
	end

	local CamProxy = _EngineFuncs[352](CAMERA, 0)

	if CamProxy then
		local headMat = CamProxy.HeadtoCameraMat * CamProxy.CameraMat
		local headPos = headMat.T
		local headDir = headMat.K
		local dist = 100
		local TM = (TONEMAP_GetFixedStat() or 0.01) * 100
		local TMF = 1

		_CScript.S0214118559794320167219600234985703984251463(false)
		_CScript.S0145124108741780723454720234985703984251463252(0, 0)

		if not _FFILocalFuncs[8](TM, time, {
			FORCE_FIELD_FBX_LIST_BAG,
			ShaderForceField,
			ELECTRIC_FBX_LIST_BAG,
			ShaderElectric,
			EDGE_FBX_LIST_BAG,
			ShaderEdge,
			HOLOGRAM_FBX_LIST_BAG,
			ShaderHologram
		}) then
			local Numb = _CScript.S002917129185647812613225023498570(FORCE_FIELD_FBX_LIST_BAG)

			for ui = 1, Numb do
				local fbx, dummy, grow, mainColor, arcColor, position, tiling, speed = _EngineFuncs[389](FORCE_FIELD_FBX_LIST_BAG, ui - 1)
				TMF = 1

				if position.w ~= 0 then
					TMF = GetGrowTMF(headPos, position, TM)
				end

				_EngineFuncs[316](grow, -0.001)
				_CScript.S089301670716120038480552023498570398(3, Vector4(tiling, speed, 0, 0))
				_CScript.S089301670716120038480552023498570398(1, mainColor)
				_CScript.S089301670716120038480552023498570398(2, arcColor)
				_CScript.S089301670716120038480552023498570398(4, Vector4(TMF))
				_FFILocalFuncs[95](fbx, ShaderForceField)
			end

			local timeElec = time * 2.5

			_CScript.S089301670716120038480552023498570398(0, Vector4(timeElec, 0, 0, 0))

			local Numb = _CScript.S002917129185647812613225023498570(ELECTRIC_FBX_LIST_BAG)

			for ui = 1, Numb do
				local fbx, dummy, grow, color, tiling, speed = _EngineFuncs[389](ELECTRIC_FBX_LIST_BAG, ui - 1)

				_EngineFuncs[316](grow, -0.001)
				_CScript.S089301670716120038480552023498570398(3, Vector4(tiling, speed, 0, 0))
				_CScript.S089301670716120038480552023498570398(2, color)
				_FFILocalFuncs[95](fbx, ShaderElectric)
			end

			local Numb = _CScript.S002917129185647812613225023498570(EDGE_FBX_LIST_BAG)

			for ui = 1, Numb do
				local fbx, objectIDX, grow, color, position, edgeFactor, speed = _EngineFuncs[389](EDGE_FBX_LIST_BAG, ui - 1)
				TMF = 1

				if position.w ~= 0 then
					TMF = GetGrowTMF(headPos, position, TM)
				end

				_EngineFuncs[316](grow, -0.001)
				_CScript.S089301670716120038480552023498570398(0, Vector4(edgeFactor))
				_CScript.S089301670716120038480552023498570398(1, color)
				_CScript.S089301670716120038480552023498570398(3, headPos)
				_CScript.S089301670716120038480552023498570398(4, Vector4(TMF, time, speed, 0))
				_FFILocalFuncs[95](fbx, ShaderEdge, objectIDX)
			end

			_EngineFuncs[316](0, 0)

			local Numb = _CScript.S002917129185647812613225023498570(HOLOGRAM_FBX_LIST_BAG)

			for ui = 1, Numb do
				local fbx, objectIDX, edgeFactor, color, noiseTiling, noiseIntensity, offset = _EngineFuncs[389](HOLOGRAM_FBX_LIST_BAG, ui - 1)

				_CScript.S089301670716120038480552023498570398(0, Vector4(edgeFactor, time, noiseTiling, noiseIntensity))
				_CScript.S089301670716120038480552023498570398(1, color)
				_CScript.S089301670716120038480552023498570398(3, headPos)
				_CScript.S089301670716120038480552023498570398(2, headDir)
				_CScript.S089301670716120038480552023498570398(4, Vector4(offset))
				_FFILocalFuncs[95](fbx, ShaderHologram, objectIDX)
			end
		end

		_CScript.S0145124108741780723454720234985703984251463252(0, 0)
	end

	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S00811662285112949213103702349857039842()
end

function AfterTransparencePass(VIEWPORTBAG, HeadMat)
	local VolumetricFog, V_BB1, V_BB2 = RL_GetVolumetricFogParam()

	if VolumetricFog then
		_FFILocalFuncs[241](0)
		_CScript.S07380971227376869513807302349857039(1, "FOG Volumetric")
		_EngineFuncs[359](VOLUMETRIC_FOG, "Apply_VolumFog_BAG", VIEWPORTBAG)
		_CScript.S0740123054989234860206930234985703(1)
	end

	if Stereo_X4 then
		_CScript.S015908562463960088166909023498570398425146(V_BB1, V_BB2)
	end

	_CScript.S016109674915421321626244023498570398425146325(0, 0)

	local GamePaused, Stereo_X4, WorldMat, DynamicOsampling, PreviousDynamicOsampling, FastModeFrame, modeSpectator, COMPUTE_LENS_FLARES, ComputeProbelights = RL_GetPostEffectsParam()

	if not GamePaused then
		_EngineFuncs[359](POST_EFFECT, "POST_EFFECTS_BAG", VIEWPORTBAG, Stereo_X4, WorldMat, DynamicOsampling, PreviousDynamicOsampling, FastModeFrame, modeSpectator)
	end

	if Stereo_X4 then
		_CScript.S015908562463960088166909023498570398425146(V_BB1, V_BB2)
	end

	if COMPUTE_LENS_FLARES then
		_EngineFuncs[359](LENSFLARE, "LENS_FLARE_COMPUTE_ALL_BAG", VIEWPORTBAG)
	end

	if ComputeProbelights then
		_CScript.S07380971227376869513807302349857039(7, "Probe lights")
		_FFILocalFuncs[172](true, false, 0)
		UpdateCubeMap_BAG(VIEWPORTBAG)
		_CScript.S0740123054989234860206930234985703(7)
	end

	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if IsSecondaryRendering then
			_FFILocalFuncs[178](IsSecondaryRendering)
			_FFILocalFuncs[176]()
			_EngineFuncs[317]()
			_EngineFuncs[322]()

			local proj = Matrix()
			proj.J.y = -1

			_EngineFuncs[320](proj)
			_CScript.S02071769971596940578820602349857039842514()
			_CScript.S0891183274272391766701500234985703984(0, RL_GetACCUMRENDER())

			if bit.band(Flags, 1) == 0 then
				_FFILocalFuncs[173](false, false)
				_FFILocalFuncs[172](false)
				_CScript.S0121056688927032543407770234985(Vector4(-1, -1, 1, 1), Vwprt, MyShaderCopyUpdateTex)
			else
				_CScript.S0891183274272391766701500234985703984(1, RL_GetZRENDER())
				_CScript.S088718360999246473446838023498570398(0, ProjM)
				_FFILocalFuncs[173](true, false)
				_FFILocalFuncs[172](false)
				_CScript.S0121056688927032543407770234985(Vector4(-1, -1, 1, 1), Vwprt, MyShaderCopyUpdateTexAndDepth)
			end
		end
	end

	_CScript.S07370095462542705278295602349857("TRANSPARENCY GROW")

	local RENDER_TRANSPARENCY, WorldMat = RL_GetTransparencyGrowParam()
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()

	_CScript.S016109674915421321626244023498570398425146325(0, 0)

	if RENDER_TRANSPARENCY then
		_FFILocalFuncs[241](0)

		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

			if not IsProbeLight and not IsSecondaryRendering then
				_CScript.S0144022757359343881487210234985703984(ProjM, Camera, WorldMat)
				_EngineFuncs[281](Vector4(Camera.T.x, Camera.T.y, Camera.T.z, GLOBAL_LOD_FACTOR / Fov))

				if StereoMode == 1 then
					_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

					VwprtInPixels.x = VwprtInPixels.x * 2
					VwprtInPixels.z = VwprtInPixels.z * 2
				end

				if StereoMode ~= 2 then
					if IsProbeLight then
						_EngineFuncs[392](10)
					end

					_CScript.S015815983420902845475680023498570398425146325(1)
					RENDER_TRANSPARENCY_GROW(VwprtInPixels, 1, DynamicOsampling)
					_CScript.S015815983420902845475680023498570398425146325(0)
					_EngineFuncs[392]()
				end

				if StereoMode == 1 then
					_CScript.S0173082592622400078466750234985703()
				end

				_FFILocalFuncs[173](true, true)
			end
		end
	end

	_CScript.S0739085425373811416208320234985()

	local DoVectorFlow = RL_GetDoVectorFlow()
	local needSwap = false

	if DoVectorFlow then
		needSwap = _EngineFuncs[359](VECTOR_FLOW2, "COMPUTE_VF_BAG", VIEWPORTBAG, Stereo_X4, DynamicOsampling, PreviousDynamicOsampling)
	end

	return needSwap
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

COMBUF_OverRideFunc("AfterTransparencePass", 185, 0)
