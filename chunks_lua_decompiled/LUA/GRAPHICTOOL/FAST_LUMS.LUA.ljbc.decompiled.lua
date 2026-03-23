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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")

GLOBAL_SCALE = 100
CYLINDER_PROBELIGHT = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\DebugObjects\\debugCylinderCorrect.FBX")
FBX_SPHERE = _CScript.S04260337395015127791801002349857("1 1 2 [FASTLUM_SPHERE] MODEL")
FBX_CAPS = _CScript.S04260337395015127791801002349857("1 1 2 [FASTLUM_NEOM] MODEL")

_CScript.S04430930300979720401074802349857(FBX_CAPS)

local FastLumParams = {}
local FastLumMatrices = {}

for i = 1, 4 do
	local size = i < 3 and 5 or 4
	FastLumParams[i] = _CScript.S04260337395015127791801002349857(string.format("FastLumParams%s[W:%s H:%s B:0 U:6].VOID", i, size * 16, 256))
	FastLumMatrices[i] = _CScript.S04260337395015127791801002349857(string.format("FastLumMatrices%s[W:64 H:%s B:0 U:6].VOID", i, 256))
end

TONEMAPPING = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\TONE_MAPPING.LUA")
CASCADE_SHADOWMAP_DEFERED = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\CASCADE_SHADOWMAP_DEFERED.LUA")
GRAPHICLISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
local NumResourceToLoad = 2

function EventFinishedLoaded(FinishedMedia)
	if FinishedMedia == FBX_SPHERE or FinishedMedia == FBX_CAPS then
		NumResourceToLoad = NumResourceToLoad - 1
	end
end

local MRT_FASTLUMS = [[
				struct LIGHTING {
					float4 Diffuse,Specular;
				};

				float4 CombinePBR(	float4 Albedo ,
										float4 Diffuse ,
										float4 Reflexion,
										float4 PrenderRes ,
										float FresnelIndex)
				{
					float4 resDiffuse,resSpecular;
					float METALNESS = PrenderRes.x; //
					resDiffuse = Diffuse * max((1-METALNESS),0);
					FresnelIndex = pow(max(FresnelIndex,0),5) * Reflexion *0.25;
					resSpecular = max(lerp(Reflexion*0.125 , Reflexion*Albedo, METALNESS )  + FresnelIndex ,0) * ]] .. DIRECT_SPEC_FACTOR .. [[
;

					return float4(resDiffuse.xyz * Albedo.xyz + resSpecular.xyz, 0);
				}

				float3 intersectPlaneAndAxe( float3 axePoint, float3 axeDir, float3 planePoint, float3 planeNormal )
				{
					return (dot(planeNormal, planePoint - axePoint) / (dot(planeNormal, axeDir) + 0.00001) ) * axeDir + axePoint;
				}
]]
local LightCompute = "\n\tfloat SMOOTHNESS = pow(1-PrenderRes.y," .. POWCORRECTIONSMOOTHNESS .. [[
);
	//SMOOTHNESS = 0;
	float specPower = exp2(10 * SMOOTHNESS + 1.528766f);
	float specular = (0.086 * specPower + 0.25) * exp2(specPower * LightSpec - specPower);
	specular *= DoSpecular.x;
	R.Specular = 0;
	
	#define ClipPlane Clip
	
	float ClipDP = saturate((-dot(ClipPlane.xyz,World2LigthUN.xyz) + ClipPlane.w)/ClipPlane.w);
	specular *= ClipDP;
	R.Diffuse *= ClipDP;

	//-----------------------------------------
	// Pbr construction
	//-----------------------------------------
	RETURN(CombinePBR(
		LOAD(tx3,TargetCoord),
		R.Diffuse ,
		FinalLight * Color * specular,
		PrenderRes, 0)	);
]]
MyShaderFastLightsClear = _EngineFuncs[292]("RETURN(0);")
MyShaderFastLightsReturn1 = _EngineFuncs[292]("RETURN(1);")
MyShaderFastLightsColorRow = _EngineFuncs[292]("RETURN(vector2*10);")
local FastLightsCapsBody = [[
	LIGHTING R;
    
	float OoZDepth = LOAD(tx0,TargetCoord).x;
	OoZDepth = max(OoZDepth,0.0000001f);

	float3 camPos;
	if (input.InstanceID & 1) camPos = cameraTRight;
	else camPos = cameraTLeft;


	float3 World = (WorldPos.xyz-camPos);
	World = (camPos + World*rcp(ScreenPos.z*OoZDepth));

	float4 LightCenterAndRadius = NEONCENTER;



	//-----------------------------------------
	// find closest point
	//-----------------------------------------


	float3 World2Ligth = ((World-LightCenterAndRadius).xyz);
	float3 Normale = LOAD(tx1,TargetCoord) * 2.0f - 1.0f;
	float LenghtOnAxisUnClamped = dot(World2Ligth,NEONAXIS.xyz);
	float LenghtOnAxis = clamp(LenghtOnAxisUnClamped,0,NEONAXIS.w);
	float3 World2LigthUN = ((World-(NEONCENTER.xyz+NEONAXIS.xyz * NEONAXIS.w*0.5)).xyz);
	LightCenterAndRadius.xyz = LightCenterAndRadius.xyz + NEONAXIS.xyz * LenghtOnAxis;
	
	World2Ligth = (World.xyz-LightCenterAndRadius.xyz);

	float DistMax = length((World2Ligth));
	DistMax = min(DistMax,LightCenterAndRadius.w);
	float FinalLight = (DistMax/LightCenterAndRadius.w);
	FinalLight = pow(1.0f  - FinalLight , 1.5);
	//-----------------------------------------
	// diffuse neon
	//-----------------------------------------
	World2Ligth = normalize(World2Ligth);
	//Normale = World2Ligth;
	R.Diffuse = max(FinalLight * dot(Normale,World2Ligth),0) * NEONCOLOR;


	//-----------------------------------------
	//	specular neon
	//-----------------------------------------
	float3 Eye = normalize(World-camPos);
	float3 SPEC_PosNormaleMap = normalize(Eye - Normale * 2.0f*dot(Eye,Normale));

	float3 PlaneNormale =
		normalize(
				cross(
					cross(
						(NEONCENTER.xyz - World).xyz,
						NEONAXIS.xyz),
					SPEC_PosNormaleMap.xyz
					)
			);
//	if (dot(PlaneNormale, SPEC_PosNormaleMap) < 0) PlaneNormale = -PlaneNormale;
	float3 Projected = intersectPlaneAndAxe( NEONCENTER.xyz, NEONAXIS.xyz, World, PlaneNormale );
	float LightSpec;

	LenghtOnAxisUnClamped = dot(Projected - NEONCENTER.xyz,NEONAXIS.xyz);
	LenghtOnAxis = clamp(LenghtOnAxisUnClamped,0,NEONAXIS.w);

	Projected = NEONCENTER.xyz + NEONAXIS.xyz * LenghtOnAxis ;
	World2Ligth = normalize(Projected-World.xyz);
	LightSpec = dot(SPEC_PosNormaleMap,World2Ligth);

	// Compute if the projected point is not in the eye reflected direction.
	float Reversed = 0;
	if (LightSpec < 0)
		Reversed = 1;

	if (abs(LenghtOnAxisUnClamped/NEONAXIS.w - 0.5) + Reversed > 0.5)
	{
		// If projected point is not in the neon or reversed : take best neon extremity.
		float3 PointA = NEONCENTER.xyz;
		float3 PointB = NEONCENTER.xyz + NEONAXIS.xyz * NEONAXIS.w;
		float3 World2LigthA = normalize(PointA-World.xyz);
		float3 World2LigthB = normalize(PointB-World.xyz);
		float LightSpecA = dot(SPEC_PosNormaleMap,World2LigthA);
		float LightSpecB = dot(SPEC_PosNormaleMap,World2LigthB);
		if (LightSpecA > LightSpecB)
		{
			World2Ligth = World2LigthA;
			LightSpec = max(LightSpecA,0);
		}
		else
		{
			World2Ligth = World2LigthB;
			LightSpec = max(LightSpecB,0);
		}
	}

	//discard;
	float4  PrenderRes = LOAD(tx2,TargetCoord);
	
	//-----------------------------------------
	// Refraction in case of SSS
	//-----------------------------------------
	FinalLight = max(FinalLight*2.0 - 1.0,0);
	float3 RefractedNormale = normalize(Eye + Normale * 0.3);
	R.Diffuse += max(PrenderRes.z * FinalLight * dot(RefractedNormale,World2Ligth) * NEONCOLOR * 0.5,0);
	
	

]]
MyShaderFastLightsComputeCaps = _EngineFuncs[292]([[
    float4 Cnt          = vector0;
    float4 DoSpecular   = vector1;
    float4 Color        = vector2;
    float4 Dir          = vector3;
	float4 Clip 		= vector5;
    
#define NEONCENTER vector0
#define NEONAXIS vector3
#define NEONCOLOR vector2
]] .. FastLightsCapsBody .. LightCompute, MRT_FASTLUMS)
local FastLumCapsParams = [[
    struct CapsParam
    {
        float4 Cnt;
        float4 DoSpecular;
        float4 Color;
        float4 Clip;
        float4 Dir;
    };
    
    StructuredBuffer<CapsParam> Parameters: register(t4);
]]
MyShaderFastLightsComputeCapsOptim = _EngineFuncs[292]([[
    
    float4 Cnt          = Parameters[input.InstanceID/4].Cnt;
    float4 DoSpecular   = Parameters[input.InstanceID/4].DoSpecular;
    float4 Color        = Parameters[input.InstanceID/4].Color;
    float4 Dir          = Parameters[input.InstanceID/4].Dir;
	float4 Clip         = Parameters[input.InstanceID/4].Clip;
	

#define NEONCENTER Cnt
#define NEONAXIS Dir
#define NEONCOLOR Color
]] .. FastLightsCapsBody .. LightCompute, MRT_FASTLUMS .. FastLumCapsParams)
local FastLightsSphereBody = [[
	LIGHTING R;
	float OoZDepth = LOAD(tx0,TargetCoord).x;
	OoZDepth = max(OoZDepth,0.0000001f);

	float3 camPos;
	if (input.InstanceID & 1) camPos = cameraTRight;
	else camPos = cameraTLeft;
	
	float3 World = (WorldPos.xyz-camPos);
	World.xyz = (camPos + World.xyz*rcp(ScreenPos.z*OoZDepth));

	float4 LightCenterAndRadius = Center;

	float3 World2Ligth = (World.xyz-LightCenterAndRadius.xyz);
	float3 World2LigthUN = World2Ligth;
	float DistMax = length((World2Ligth));
//	float FinalLight = min(DistMax/LightCenterAndRadius.w, 1);
	float FinalLight = clamp(min(DistMax/LightCenterAndRadius.w, 1), 0.5,  1); // Limit brightness near the light, better for the current use of omni.
	FinalLight = max(pow(1.0f  - FinalLight , 1.2),0);
	//-----------------------------------------
	// diffuse
	//-----------------------------------------
	float3 Normale = LOAD(tx1,TargetCoord) * 2.0f - 1.0f;
	World2Ligth = normalize(World2Ligth);
	//Normale = World2Ligth;
	R.Diffuse = FinalLight * max(dot(Normale,World2Ligth),0) * Color;

	//-----------------------------------------
	//	specular
	//-----------------------------------------
	float3 Eye = normalize(World.xyz-camPos);
	float3 SPEC_PosNormaleMap = -normalize(Eye - Normale * 2.0f*dot(Eye,Normale));
	float LightSpec = max(dot(SPEC_PosNormaleMap,World2Ligth),0);
	
	//discard;
	float4  PrenderRes = LOAD(tx2,TargetCoord);
	
	//-----------------------------------------
	// Refraction in case of SSS
	//-----------------------------------------
	float3 RefractedNormale = normalize(-Eye + Normale * 0.3);
	R.Diffuse += max(PrenderRes.z * FinalLight * dot(RefractedNormale,World2Ligth) * Color * 0.75,0);
	
]]
MyShaderFastLightsComputeSpherical = _EngineFuncs[292]([[
    float4 Center       = vector0;
    float4 DoSpecular   = vector1;
    float4 Color        = vector2;
	float4 Clip			= vector5;
]] .. FastLightsSphereBody .. LightCompute, MRT_FASTLUMS)
local FastLumSphereParams = [[
    struct SphereParam
    {
        float4 Center;
        float4 DoSpecular;
        float4 Color;
		float4 Clip;
    };
    
    StructuredBuffer<SphereParam> Parameters: register(t4);
]]
MyShaderFastLightsComputeSphericalOptim = _EngineFuncs[292]([[
    float4 Center       = Parameters[input.InstanceID/4].Center;
    float4 DoSpecular   = Parameters[input.InstanceID/4].DoSpecular;
    float4 Color        = Parameters[input.InstanceID/4].Color;
	float4 Clip			= Parameters[input.InstanceID/4].Clip;
]] .. FastLightsSphereBody .. LightCompute, MRT_FASTLUMS .. FastLumSphereParams)

function UpdateLensFlares()
	return
end

function Display_Light_FastLights(CamMat, Viewport, Focale, ProjM, CamMat_Huge, IsProbeLight)
	local ACCRENDER = RL_GetACCUMRENDER()

	if not ACCRENDER then
		return
	end

	local ZRENDER = RL_GetZRENDER()

	if not ZRENDER then
		return
	end

	local NRENDER = RL_GetNRENDER()

	if not NRENDER then
		return
	end

	local PRENDER = RL_GetPRENDER()

	if not PRENDER then
		return
	end

	local ARENDER = RL_GetARENDER()

	if not ARENDER then
		return
	end

	_FFILocalFuncs[178](ACCRENDER)
	_FFILocalFuncs[176](Viewport * GLOBAL_SCALE / 100)
	_CScript.S0201042675899702849330190234985703984251()
	_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, Matrix())
	_FFILocalFuncs[173](false, true, true)
	_CScript.S01241184565433540774304202349857039842514(false)
	_CScript.S012312369855251847121323023498570398425146325(true)
	_CScript.S01241184565433540774304202349857039842514(false)
	_CScript.S012312369855251847121323023498570398425146325(true)
	_FFILocalFuncs[173](false, true, true)
	_CScript.S0201042675899702849330190234985703984251()
	_CScript.S089301670716120038480552023498570398(1, CamMat.T)

	local CamT = CamMat.T

	if not _FFILocalFuncs[13]({
		FAST_LUMS_STACK,
		MyShaderFastLightsComputeCaps,
		MyShaderFastLightsComputeSpherical,
		FBX_CAPS,
		FBX_SPHERE,
		ZRENDER,
		NRENDER,
		PRENDER,
		ARENDER,
		IsProbeLight and 1 or 0,
		VISIBILITY_SECTOR
	}) then
		ShaderParam = Vector4(0, 0, 0, 0)
		local Numb = _CScript.S002917129185647812613225023498570(FAST_LUMS_STACK)

		for ui = 1, Numb do
			local Cnt, Col, Dir, ClipPlane, Typ, ActivInProbeLight, DoSpecular = _EngineFuncs[389](FAST_LUMS_STACK, ui - 1)
			local IsCulled = true
			local M = Matrix() * Cnt.w
			M.T = Cnt:Clone()
			M.T.w = 1

			if CamT and (CamT - Cnt):Norm() / Cnt.w < 5 then
				IsCulled = false
			elseif not _CScript.S08761779332619510341955502349857039842(VISIBILITY_SECTOR, 1, M) then
				IsCulled = false
			end

			if (not IsProbeLight or ActivInProbeLight) and not IsCulled then
				_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
				_CScript.S0891183274272391766701500234985703984(1, NRENDER)
				_CScript.S0891183274272391766701500234985703984(2, PRENDER)
				_CScript.S0891183274272391766701500234985703984(3, ARENDER)

				if DoSpecular == true then
					ShaderParam.x = 1
				else
					ShaderParam.x = 0
				end

				if Typ == 3 then
					_CScript.S089301670716120038480552023498570398(0, Cnt)
					_CScript.S089301670716120038480552023498570398(1, ShaderParam)
					_CScript.S089301670716120038480552023498570398(2, Col)
					_CScript.S089301670716120038480552023498570398(3, Dir)
					_CScript.S089301670716120038480552023498570398(5, ClipPlane)

					Mat = _FFILocalFuncs[152](_FFILocalFuncs[140](Dir, Vector4(0, 1, 0, 0)))
					Mat.J = Mat.J * (Dir.w + Cnt.w * 2) / Cnt.w
					Mat = Mat * Cnt.w
					Mat.T = Cnt + Dir * Dir.w * 0.5
					Mat.T.w = 1

					_EngineFuncs[286](FBX_CAPS, Mat)
					_CScript.S0115108789149661153419190234985703984(true)

					if _CScript.S0409160190479558369058190234985703984251(Mat * 1.8, CamMat.T) then
						_CScript.S012312369855251847121323023498570398425146325(true)
						_FFILocalFuncs[173](false, true, true)
					else
						_CScript.S012312369855251847121323023498570398425146325(false)
						_FFILocalFuncs[173](false, true, false)
					end

					_FFILocalFuncs[95](FBX_CAPS, MyShaderFastLightsComputeCaps)
				elseif Typ == 2 then
					_CScript.S089301670716120038480552023498570398(0, Cnt)
					_CScript.S089301670716120038480552023498570398(1, ShaderParam)
					_CScript.S089301670716120038480552023498570398(2, Col)
					_CScript.S089301670716120038480552023498570398(5, ClipPlane)

					Mat = Matrix() * Cnt.w
					Mat.T = Cnt
					Mat.T.w = 1

					_EngineFuncs[286](FBX_SPHERE, Mat)
					_CScript.S0115108789149661153419190234985703984(true)

					if _CScript.S0409160190479558369058190234985703984251(Mat * 1.8, CamMat.T) then
						_CScript.S012312369855251847121323023498570398425146325(true)
						_FFILocalFuncs[173](false, true, true)
					else
						_CScript.S012312369855251847121323023498570398425146325(false)
						_FFILocalFuncs[173](false, true, false)
					end

					_FFILocalFuncs[95](FBX_SPHERE, MyShaderFastLightsComputeSpherical)
				end
			end
		end
	end

	_CScript.S0115108789149661153419190234985703984(false)
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S01241184565433540774304202349857039842514(false)
	_CScript.S012312369855251847121323023498570398425146325(false)
	_FFILocalFuncs[178]()
end

function Display_Light_FastLights_Optim(CamMat, Viewport, Focale, ProjM, CamMat_Huge, IsProbeLight)
	local ACCRENDER = RL_GetACCUMRENDER()

	if not ACCRENDER then
		return
	end

	if NumResourceToLoad > 0 then
		return
	end

	local ZRENDER = RL_GetZRENDER()

	if not ZRENDER then
		return
	end

	local NRENDER = RL_GetNRENDER()

	if not NRENDER then
		return
	end

	local PRENDER = RL_GetPRENDER()

	if not PRENDER then
		return
	end

	local ARENDER = RL_GetARENDER()

	if not ARENDER then
		return
	end

	_FFILocalFuncs[178](ACCRENDER)
	_FFILocalFuncs[176](Viewport * GLOBAL_SCALE / 100)
	_CScript.S0201042675899702849330190234985703984251()
	_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, Matrix())
	_FFILocalFuncs[173](false, true, true)
	_CScript.S01241184565433540774304202349857039842514(false)
	_CScript.S012312369855251847121323023498570398425146325(true)
	_CScript.S01241184565433540774304202349857039842514(false)
	_CScript.S012312369855251847121323023498570398425146325(true)
	_FFILocalFuncs[173](false, true, true)
	_CScript.S0201042675899702849330190234985703984251()
	_CScript.S089301670716120038480552023498570398(1, CamMat.T)
	_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
	_CScript.S0891183274272391766701500234985703984(1, NRENDER)
	_CScript.S0891183274272391766701500234985703984(2, PRENDER)
	_CScript.S0891183274272391766701500234985703984(3, ARENDER)

	local CamT = CamMat.T

	if not _FFILocalFuncs[12](FAST_LUMS_STACK, MyShaderFastLightsComputeCapsOptim, MyShaderFastLightsComputeSphericalOptim, FBX_CAPS, FBX_SPHERE, not not IsProbeLight, VISIBILITY_SECTOR, FastLumParams, FastLumMatrices) then
		local fastLumList = {
			{},
			{},
			{},
			{}
		}
		local Numb = _CScript.S002917129185647812613225023498570(FAST_LUMS_STACK)

		for ui = 1, Numb do
			local Cnt, Col, Dir, ClipPlane, Typ, ActivInProbeLight, DoSpecular = _EngineFuncs[389](FAST_LUMS_STACK, ui - 1)
			local IsCulled = true
			local M = Matrix() * Cnt.w
			M.T = Cnt:Clone()
			M.T.w = 1

			if CamT and (CamT - Cnt):Norm() / Cnt.w < 5 then
				IsCulled = false
			elseif not _CScript.S08761779332619510341955502349857039842(VISIBILITY_SECTOR, 1, M) then
				IsCulled = false
			end

			if (not IsProbeLight or ActivInProbeLight) and not IsCulled then
				if Typ == 3 then
					Mat = _FFILocalFuncs[152](_FFILocalFuncs[140](Dir, Vector4(0, 1, 0, 0)))
					Mat.I = Mat.I * Cnt.w
					Mat.J = Mat.J * (Cnt.w + Dir.w * 0.5)
					Mat.K = Mat.K * Cnt.w
					Mat.T = Cnt + Dir * Dir.w * 0.5
					Mat.T.w = 1
					local fastlum = {
						Cnt = Cnt,
						Col = Col,
						Clip = ClipPlane,
						Dir = Dir,
						DoSpecular = DoSpecular,
						Matrix = Mat * 1.4
					}

					if _CScript.S0409160190479558369058190234985703984251(Mat * 1.5, CamMat.T) then
						table.insert(fastLumList[2], fastlum)
					else
						table.insert(fastLumList[1], fastlum)
					end
				elseif Typ == 2 then
					Mat = Matrix() * Cnt.w
					Mat.T = Cnt
					Mat.T.w = 1
					local fastlum = {
						Cnt = Cnt,
						Col = Col,
						Clip = ClipPlane,
						DoSpecular = DoSpecular,
						Matrix = Mat * 1.2
					}

					if _CScript.S0409160190479558369058190234985703984251(Mat * 1.3, CamMat.T) then
						table.insert(fastLumList[4], fastlum)
					else
						table.insert(fastLumList[3], fastlum)
					end
				end
			end
		end

		_CScript.S012312369855251847121323023498570398425146325(false)
		_FFILocalFuncs[173](false, true, false)
		_CScript.S0115108789149661153419190234985703984(true)
		_CScript.S0125110427719419049688350234985703984251(true)
		_CScript.S012700772532371879436125023498570398(1)

		for pass = 1, 4 do
			local numFastLum = 0
			local params = {}
			local matrices = {}

			for _, fastLum in ipairs(fastLumList[pass]) do
				table.insert(params, fastLum.Cnt)
				table.insert(params, fastLum.DoSpecular and Vector4(1, 0, 0, 0) or Vector4(0, 0, 0, 0))
				table.insert(params, fastLum.Col)
				table.insert(params, fastLum.Clip)

				if fastLum.Dir then
					table.insert(params, fastLum.Dir)
				end

				table.insert(matrices, fastLum.Matrix)

				numFastLum = numFastLum + 1
			end

			if numFastLum > 0 then
				if pass % 2 == 0 then
					_CScript.S012312369855251847121323023498570398425146325(true)
					_FFILocalFuncs[173](false, true, true)
				else
					_CScript.S012312369855251847121323023498570398425146325(false)
					_FFILocalFuncs[173](false, true, false)
				end

				_FFILocalFuncs[107](FastLumParams[pass], params)
				_FFILocalFuncs[106](FastLumMatrices[pass], matrices)
				_CScript.S0891183274272391766701500234985703984(4, FastLumParams[pass])

				if pass < 3 then
					_CScript.S0847149635078849574642820234985703984251(FBX_CAPS, MyShaderFastLightsComputeCapsOptim, FastLumMatrices[pass], numFastLum)
				else
					_CScript.S0847149635078849574642820234985703984251(FBX_SPHERE, MyShaderFastLightsComputeSphericalOptim, FastLumMatrices[pass], numFastLum)
				end
			end
		end

		_CScript.S0125110427719419049688350234985703984251(false)
		_CScript.S012700772532371879436125023498570398(0)
		_CScript.S0115108789149661153419190234985703984(false)
	end

	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S01241184565433540774304202349857039842514(false)
	_CScript.S012312369855251847121323023498570398425146325(false)
	_FFILocalFuncs[178]()
end

function Display_FAST_LUMS(CamMat, Viewport, Focale, ProjM, CamMat_Huge, IsProbeLight)
	_CScript.S0167054426215364986506080234985703984251("FAST LUMS")

	local GLOBAL_SCALE_X = math.floor(100)
	local GLOBAL_SCALE_Y = math.floor(100)
	Viewport.x = Viewport.x * GLOBAL_SCALE_X / 100
	Viewport.y = Viewport.y * GLOBAL_SCALE_Y / 100
	Viewport.z = Viewport.z * GLOBAL_SCALE_X / 100
	Viewport.w = Viewport.w * GLOBAL_SCALE_Y / 100

	_FFILocalFuncs[176](Viewport)
	Display_Light_FastLights_Optim(CamMat, Viewport, Focale, ProjM, CamMat_Huge, IsProbeLight)
	_CScript.S00811662285112949213103702349857039842()
end

function Display_FAST_LUMS_BAG(VIEWPORTBAG)
	UpdateLensFlares()

	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsFullyInterpolated and StereoMode ~= 2 then
			if StereoMode == 1 then
				_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

				VwprtInPixels.x = VwprtInPixels.x * 2
				VwprtInPixels.z = VwprtInPixels.z * 2

				_CScript.S016109674915421321626244023498570398425146325(UAAX, UAAY)
				Display_FAST_LUMS(Camera, VwprtInPixels, Focale, ProjM, CamMat_Huge, IsProbeLight)
				_CScript.S0173082592622400078466750234985703()
			else
				Display_FAST_LUMS(Camera, VwprtInPixels, Focale, ProjM, CamMat_Huge, IsProbeLight)
			end
		end
	end
end
