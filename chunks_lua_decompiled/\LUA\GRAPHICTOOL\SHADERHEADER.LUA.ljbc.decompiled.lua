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

Vector3DConversion = [[
	#define CompressMinExp -5

	uint CompressVector(float3 v)
	{
		float m = max(max(abs(v.x), abs(v.y)), abs(v.z));
		int e = int(ceil(log2(m)));
		e = clamp(e,CompressMinExp,31 + CompressMinExp);
		float l = exp2(e);
		v *= 1.0 / l;
//		v = clamp(v,-1,1);
		uint cx = int(v.x * 255.0f) & 0x1ff;
		uint cy = int(v.y * 255.0f) & 0x1ff;
		uint cz = int(v.z * 255.0f) & 0x1ff;
		uint res = cx | (cy << 9) | (cz << 18) | (uint(e - CompressMinExp) << 27);
		return res;
	}

	float3 UncompressVector(uint c)
	{
		int cx = (int(c) << 23) >> 23;
		int cy = (int(c) << 14) >> 23;
		int cz = (int(c) << 5) >> 23;
		int e = int(c>>27) + CompressMinExp;
		float l = exp2(e) / 255.0;
		float3 v;
		v.x = float(cx) * l;
		v.y = float(cy) * l;
		v.z = float(cz) * l;
		return v;
	}
]]
MRT_STRUCT = Vector3DConversion .. [[
 
#undef RETURN_TYPE
#pragma Target_IsR32(1)
#pragma Target_IsR32(4)
struct RT__ {
	float4 albedo;
    float  z;
    float4 normale;
    float4 lightcoef;
    uint Wpeed;
};
#define RETURN_TYPE RT__
]]
local START_SHADER = [[
#ifdef CHECKER
		float3 WCCHECKER = WorldPos.xyz*0.5 / (100);
		if (abs(PosNormale.z) < 0.707)
		{
			if (abs(PosNormale.x) > abs(PosNormale.y)) WCCHECKER.xy = WCCHECKER.zy;
			else WCCHECKER.xy = WCCHECKER.zx;
		}
		TexCoord.xy = WCCHECKER.xy;
#endif	

	float4 C = FETCH_B(tx0,TexCoord.xy);
	#ifdef IS_MASKED
	if (C.a < 0.5) discard;
	#endif
]]
local START_SHADER_ZPASS = [[
	#ifdef IS_MASKED
	float4 C = FETCH_B(tx0,TexCoord.xy);
	if (C.a < 0.5) discard;
	#endif
]]
BumpCalc = [[
	#define vec3 float3
	#define vec2 float2
	#define mat3 float3x3
	mat3 cotangent_frame( vec3 N, vec3 p, vec2 uv , float F)
	{
		// get edge vectors of the pixel triangle
		vec3 dp1 = ddx( p );
		vec3 dp2 = ddy( p );
		vec2 duv1 = ddx( uv );
		vec2 duv2 = ddy( uv );
		// solve the linear system
		vec3 dp2perp = cross( dp2, N );
		vec3 dp1perp = cross( N, dp1 );
		vec3 T = dp2perp * duv1.x + dp1perp * duv2.x;
		vec3 B = dp2perp * duv1.y + dp1perp * duv2.y;
	 
		// construct a scale-invariant frame 
		float invmax = rsqrt( max( dot(T,T), dot(B,B) ) )*F;
		return mat3( T * invmax, B * invmax, N );
	}
]]
local START_SHADER_PARALLAX = [[
	TexCoord.xy = PARALLAX_FN(TexCoord, vector5.xyz, PosNormale, WorldPos.xyz, PARALLAX_SCALE);

	float4 C = FETCH_B(tx0,TexCoord.xy);
	#ifdef IS_MASKED
	if (C.a < 0.5) discard;
	#endif
]]
Parallax = [[
#define PARALLAX_FN			SteepParallax
#define PARALLAX_SCALE		0.03f
#define PARALLAX_MIN_LAYERS 8
#define PARALLAX_MAX_LAYERS	15

	float2 NoParallax(float2 TC, float3 EyeW, float3 Normal, float3 PosW, float Scale)
	{
		return TC;
	}
	
	float2 SimpleParallax(float2 TC, float3 EyeW, float3 Normal, float3 PosW, float Scale)
	{
		float CurrentDepthMap = FETCH_B(ParallaxMap, TC).r;
		if (CurrentDepthMap < 0.1) {
			return TC;
		}
		
		float3x3 M 		= transpose(cotangent_frame(Normal, PosW, TC, 1));
		float3 EyePos	= mul(EyeW, M);
		float3 Pos		= mul(PosW, M);
		float3 ViewDir 	= -normalize(EyePos - Pos);
	
		float2 P = ViewDir.xy / ViewDir.z * (CurrentDepthMap * Scale);
		return TC - P;
	}

	float2 SteepParallax(float2 TC, float3 EyeW, float3 Normal, float3 PosW, float Scale)
	{
		float CurrentDepthMap = FETCH_B(ParallaxMap, TC).r;
		if (CurrentDepthMap < 0.1) {
			return TC;
		}
		
		float3x3 M 		= transpose(cotangent_frame(Normal, PosW, TC, 1));
		float3 EyePos	= mul(EyeW, M);
		float3 Pos		= mul(PosW, M);
		float3 ViewDir 	= -normalize(EyePos - Pos);
		
		float num_layers = lerp(PARALLAX_MAX_LAYERS, PARALLAX_MIN_LAYERS, 
		                        abs(dot(float3(0, 0, 1), ViewDir)));  

		float LayerDepth 	= 1.0f / num_layers;
		float CurrDepth  	= 0.0f;
		float2 P 			= float2(ViewDir.x, ViewDir.y) * Scale;
		float2 DeltaTC 		= P / num_layers;
		
		float PreviousDepthMap = 0.0f;
		
		[unroll(PARALLAX_MAX_LAYERS)]
		while (CurrDepth < CurrentDepthMap)
		{
			TC 				   -= DeltaTC;
			PreviousDepthMap	= CurrentDepthMap;
			CurrentDepthMap		= FETCH_B(ParallaxMap, TC).r;
			CurrDepth 		   += LayerDepth;
		}
		
		float2 PrevTexCoords = TC + DeltaTC;
		
		float AfterDepth	= CurrentDepthMap  - CurrDepth;
		float BeforeDepth	= PreviousDepthMap - CurrDepth + LayerDepth;
		
		float Weight = AfterDepth / (AfterDepth - BeforeDepth);
		return lerp(TC, PrevTexCoords, Weight);
	}
]]
ShaderDrawQuadFunc = [[
	float DrawQuad(float TLX, float TLY, float W, float H, float2 Texcoord, float Antialias)
	{
		float2 innerCoord = Texcoord - float2(TLX, TLY - H);
		innerCoord /= float2(W, H);

		float in1 = innerCoord.x > 0;
		float in2 = innerCoord.x < 1;
		float in3 = innerCoord.y > 0;
		float in4 = innerCoord.y < 1;
		float isIn = in1 * in2 * in3 * in4;

		float2 aaRatio = Antialias * rcp(float2(W, H));
		float2 a = 1 - step(aaRatio, innerCoord);
		float2 b = step(1 - aaRatio, innerCoord);
		float2 c = 1 - min(a + b, 1);

		float2 aaFactor2 = a * (innerCoord / aaRatio) + c * 1 + b * ( -(innerCoord - 1 + aaRatio) / aaRatio + 1);
		float aaFactor = min(aaFactor2.x, aaFactor2.y);

		return smoothstep(0, 1, aaFactor) * isIn;
	}
]]
ShaderDrawCircleFunc = [[
	float DrawCircle(float2 Center, float Radius, float2 Texcoord, float Antialias, float AngleStart, float AngleEnd, float Angle)
	{
		float2 centerToCurrent = Texcoord - Center;
		float angle = Angle;

		float c1 = step(AngleStart, angle);
		float c2 = step(angle, AngleEnd);
		float c = c1 * c2;

		float normalizedAngle = saturate(angle - AngleStart) / (AngleEnd - AngleStart);
		float c3 = 1;
		float angleAA = 0.04;
		if (normalizedAngle > angleAA)
		{
			c3 = (1 - normalizedAngle) / angleAA;
			c3 = smoothstep(0, 1, c3);
		}
		c *= c3;

		float L = length(centerToCurrent);
		float border = Antialias;
		float radius = Radius;
		float delta = Radius - L;
		float result = 0;
		if (delta >= 0 && delta < border)
		{
			result = delta / border;
			result = smoothstep(0, 1, result.r);
		}
		else if (delta < 0)
		{
			result = delta / border;
			result = smoothstep(0, 1, result.r);
		}
		else
		{
			result = 1;
		}
		return result * c;
	}
]]
GetEnv = "\tfloat4 GetEnv(float3 Coord,float Smooth,float PowCor = " .. POWCORRECTIONSMOOTHNESS .. [[
)
	{
		float SMOOTHNESS = pow(1-Smooth,PowCor);
		return FETCH3LOD_B(Cub0,Coord,max(((1-pow(SMOOTHNESS,1.5))*1.0)*10.0,0))  * ]] .. tostring(BACKGROUNDSTREGHT) .. [[
;
	}
	float4 GetEnvDiffuse(float3 Coord)
	{
		return FETCH3LOD_B(Cub0,Coord,20)  * ]] .. tostring(BACKGROUNDSTREGHT) .. ";\n\t}\n"
Shader_Opaque_Body = [[

		float4 prender = FETCH_B(tx2,TexCoord);

		#ifdef OVERRIDE_ALBEDO_PRENDER
			OVERRIDE_ALBEDO_PRENDER
		#endif

		C *= 1.0-FBX_vector0;
		C += FBX_vector1;

		RETURN_TYPE MRTV;

		float3 NRM = FETCH_B(tx1,TexCoord).xyz;
		float3 NRMD = float3(0.5, 0.5, 0.5);

		/*  Philippe : No more details for the moment.
#define DETAIL_START 	130
#define DETAIL_MAX		250 - DETAIL_START
		int Detail = ((C.a * 255.0f) - DETAIL_START) / 10;
		if (Detail < DETAIL_MAX)
			NRMD = FETCH3_B(tx6, float3(TexCoord.xy*13, Detail)).xyz;
			//*/

		float3 NormalMapFetch = (NRM - 0.5)*float3(2.0,-2,2) + (NRMD - 0.5)*float3(2.0,-2,2);
		MRTV.lightcoef = prender * vector0 +  vector1;
		MRTV.lightcoef.z = min(MRTV.lightcoef.z * 4.0,0.9);
		
		// Philippe : Sweet normals for translucency
		NormalMapFetch.z *= 1.0 +MRTV.lightcoef.z*3;

		MRTV.lightcoef *= 1.0-FBX_vector2;
		MRTV.lightcoef += FBX_vector3;

		// if (MRTV.lightcoef.z > 0.5) discard;
		//MRTV.lightcoef.z = 0.0; // Opoacity -> SSSSS
#if 0
		if (ModePCA == 1)
		{
			MRTV.lightcoef.z = 0.5; // -> SSSSS
#define F(b,i) FETCH3_B(tx0,float3(b.x+0.0,b.y,i))
			for (int xmt = 0 ;xmt < 4 ; xmt++)
				for (int ymt = 0 ;ymt < 4 ; ymt++)
					C += (F(TexCoord,1 + xmt + ymt * 4)-0.5) * mMorphTargets[xmt][ymt] * 2;

#define FN(b,i) FETCH3_B(tx1,float3(b.x+0.0,b.y,i))
			for (int xmt = 0 ;xmt < 4 ; xmt++)
				for (int ymt = 0 ;ymt < 4 ; ymt++)
					NRM += (FN(TexCoord,1 + xmt + ymt * 4)-0.5) * mMorphTargets[xmt][ymt] * 2;

			NormalMapFetch = (NRM - 0.5)*float3(2.0,-2,4) ;
		}
#endif

		MRTV.albedo   = C * (1.0 - MRTV.lightcoef.z*0.45);
//#define TEST_PS4
		
#ifdef TEST_PS4
		MRTV.normale.rgb = PosNormale*0.5+0.5;
#else		
		// Philippe avoid close to camera bug	
		if ((length(ddx( TexCoord ))*length(ddy( TexCoord ))) == 0)
			MRTV.normale.rgb = PosNormale*0.5+0.5;
		else 
		{
			float3 EyeDir = WorldPos.xyz - cameraTLeft.xyz;
			//EyeDir = normalize(EyeDir);
			float3x3 M = cotangent_frame( PosNormale, EyeDir, TexCoord , 1);
			MRTV.normale.rgb = normalize(mul(NormalMapFetch,M));
			
			MRTV.normale.rgb = MRTV.normale.rgb * 0.5 + 0.5;
		}
#endif		
		//MRTV.normale.rgb = normalize(PosNormale.xyz)*0.5+0.5;
		// KASPER REPERE
		//MRTV.albedo = 0.5;

		//MRTV.lightcoef =  float4(0,1,0,0);// FETCH_B(tx2,TexCoord) * vector0 +  vector1;
		float Z = ScreenPos.z;
		Z = rcp(Z);
		MRTV.Wpeed = CompressVector(WorldSpeed);
		MRTV.z = Z;

#ifdef IS_PARTICLE
		ParticleDraw particle = ParticleTable[input.InstanceID/4]; 
		MRTV.albedo.xyz *= particle.Color.xyz;
#endif

		// Sqrt => increase accurancy on low values.
		MRTV.lightcoef.w = sqrt(saturate(MRTV.lightcoef.w-0.02));

		//MRTV.albedo = MRTV.Wpeed;

		//MRTV.albedo.xyz = FETCH3_B(tx6, float3(TexCoord.xy * 100 / 512, 1)).xyz;
		//MRTV.albedo.xyz = C.aaa;

		RETURN(MRTV);
]]
Declare_Particle = [[
		#define IS_PARTICLE
		struct ParticleDraw
		{
			float4  Color;
			float 	TimeRatio;
			float   Pad[3];
		};
		StructuredBuffer<ParticleDraw> ParticleTable: register(t3);
]]
Declare_Masked = "\t\t#define IS_MASKED\n"
Declare_Checker = "\t\t#define CHECKER\n"

function CreateShaderOpaqueVariant(CustomHeader)
	return _EngineFuncs[292](START_SHADER .. Shader_Opaque_Body, MRT_STRUCT .. BumpCalc .. GetEnv .. CustomHeader)
end

Shader_Opaque_Parallax = _EngineFuncs[292](START_SHADER_PARALLAX .. Shader_Opaque_Body, MRT_STRUCT .. BumpCalc .. Parallax .. GetEnv)
Shader_Opaque_NoParallax = _EngineFuncs[292](START_SHADER .. Shader_Opaque_Body, MRT_STRUCT .. BumpCalc .. GetEnv)
Shader_Opaque_ParallaxMasked = _EngineFuncs[292](START_SHADER_PARALLAX .. Shader_Opaque_Body, MRT_STRUCT .. BumpCalc .. Parallax .. GetEnv .. Declare_Masked)
Shader_Opaque_NoParallaxMasked = _EngineFuncs[292](START_SHADER .. Shader_Opaque_Body, MRT_STRUCT .. BumpCalc .. GetEnv .. Declare_Masked)
Shader_Opaque_Particle = _EngineFuncs[292](START_SHADER .. Shader_Opaque_Body, MRT_STRUCT .. BumpCalc .. Declare_Particle)
Shader_Opaque_ZPassNoMask = _EngineFuncs[292](START_SHADER_ZPASS .. "return(0);")
Shader_Opaque_ZPassMasked = _EngineFuncs[292](START_SHADER_ZPASS .. "return(0);", Declare_Masked)
Shader_Opaque_Checker = _EngineFuncs[292](START_SHADER .. Shader_Opaque_Body, MRT_STRUCT .. BumpCalc .. Declare_Checker)
Shader_Opaque = {
	Shader_Opaque_NoParallax,
	Shader_Opaque_NoParallaxMasked,
	Shader_Opaque_Parallax,
	Shader_Opaque_ParallaxMasked
}
Shader_Opaque_ZPass = {
	Shader_Opaque_ZPassNoMask,
	Shader_Opaque_ZPassMasked,
	Shader_Opaque_ZPassNoMask,
	Shader_Opaque_ZPassMasked
}
Shader_Opaque_Earth = _EngineFuncs[292](START_SHADER .. [[
		RETURN_TYPE MRTV;
		MRTV.albedo = C;
		MRTV.lightcoef =  float4(0.1,0.5,0,0);// FETCH_B(tx2,TexCoord) * vector0 +  vector1;
		
		
		float3 PosNormaleMap = PosNormale * vector6.x*0;
		PosNormaleMap += (FETCHCLAMP_B(tx1,(TexCoord)).xyz-0.5)*2 * (1.0);
		PosNormaleMap = normalize(PosNormaleMap);
		//PosNormaleMap.z = PosNormaleMap.z * -1;
		float3 PosNormaleTurned = PosNormaleMap;
		float2 HDirection = WorldPos.xy-vector7.xy;
		float Angle = length(HDirection) /vector7.w;
		if (Angle>0.0025)
		{
			HDirection = normalize(HDirection);
			float HVec = dot(HDirection,PosNormaleTurned.xy);
			float VVec = PosNormaleTurned.z;
			float2 Neutral = PosNormaleTurned.xy - HVec * HDirection;
			// ComplexRot
			float ca= cos(Angle);
			float sa= sin(Angle);
			PosNormaleTurned.xy = Neutral+HDirection * (ca * HVec + sa * VVec);
			PosNormaleTurned.z = -sa * HVec + ca * VVec;		
			//PosNormaleTurned = float3(1,0,0);
			PosNormaleMap = lerp(PosNormaleMap,PosNormaleTurned,min(10.0*(Angle - 0.0025f),1.0f));
			//PosNormaleMap = PosNormaleTurned;
		}//*/
		MRTV.normale = float4(PosNormaleMap*0.5+0.5,0);
		
		
		float Z = ScreenPos.z;
		Z = rcp(Z);
		MRTV.z = Z;
		RETURN(MRTV);
]], MRT_STRUCT .. BumpCalc .. GetEnv)
Shader_Opaque_EarthWired = _EngineFuncs[292](START_SHADER .. [[
		RETURN_TYPE MRTV;
		if (C.a < 0.5) discard;
		MRTV.albedo = float4(1,0,0,0);
		MRTV.lightcoef =  float4(0,1,0,0.125);// FETCH_B(tx2,TexCoord) * vector0 +  vector1;
		
		float3 PosNormaleMap = PosNormale * vector5.x;
		PosNormaleMap += (FETCHCLAMP_B(tx1,(TexCoord)).xyz-0.5)*2 * (1.0-vector5.x);

		MRTV.normale.rgb = PosNormale;
		float Z = ScreenPos.z;
		Z = rcp(Z);
		MRTV.z = Z;
		RETURN(MRTV);
]], MRT_STRUCT .. BumpCalc .. GetEnv)
Declare_Glass = "\t\t#define IS_GLASS\n"
Shader_Transp_Body = [[
		float4 normale = 0;
		if (((length(ddx( TexCoord ))*length(ddy( TexCoord )))*100000000)<1)
			normale.rgb = PosNormale;
		else
		{
			float3 EyeDir = WorldPos.xyz - vector5.xyz;
			EyeDir = -normalize(EyeDir);
			float3x3 M = cotangent_frame( PosNormale, -EyeDir, TexCoord , 1);
			normale.rgb = normalize(mul(((FETCH_B(tx1,TexCoord)).xyz - 0.5)* float3(2.0,-2,2),M));
		}
		
		float3 Eye = normalize(WorldPos-vector1);
		float3 SPEC_PosNormaleMap = -normalize(Eye - normale.xyz *2* dot(Eye,normale.xyz));
		float FrenelIndex =  max(-(dot(SPEC_PosNormaleMap,Eye.xyz)),0);
		float4 PrenderRes =   FETCH_B(tx2,TexCoord);
		float Additive = (FBX_vector3.x >= 2.0) ? 1 : 0;
		PrenderRes.x *= FBX_vector2.x;
		PrenderRes.yzw *= (1 - FBX_vector2.yzw);
		PrenderRes += float4(0,FBX_vector3.yzw);
		FrenelIndex *= FrenelIndex;
		FrenelIndex = FrenelIndex * 0.5 + 0.25;
		//FrenelIndex *= FrenelIndex;
		float4 albedo = FETCH_B(tx0,TexCoord);// * float4(1,0,0,0);
		albedo *= (1 - FBX_vector0);
		albedo += FBX_vector1;
		float4				reflection  = GetEnv(-SPEC_PosNormaleMap,PrenderRes.y)*FrenelIndex;
		reflection *= albedo;
		
		
		float4 R = reflection * (PrenderRes.z + FrenelIndex) ;
		
		// SelfIllum
		R += PrenderRes.w*albedo*PrenderRes.z;
		R.a = PrenderRes.z;
		
		float saveFresnel = min(abs(dot(normale.xyz,Eye.xyz)), 0.999999);
		R.xyz += PrenderRes.x * 0.025 * pow(1-saveFresnel,frac(FBX_vector3.x)*10) * albedo.xyz;
		
		float Z = ScreenPos.z;
		//Z = rcp(Z);
		float ZScrn = rcp(LOAD(tx7,TargetCoord).x);

		float2 C2D = TargetCoord;
		C2D *= vector0.xy;

		#ifdef IS_GLASS
			float A = 1-pow(clamp((albedo.a-0.5)*2.0,0,1),4);
			R.a = saturate(PrenderRes.z * (1-A));
			float B = clamp(0.0005*(ZScrn-Z),0,1);
			R.rgb += FETCHLOD_B(tx8,C2D,B*3).rgb * A;
		#endif

		R.a *= (1-Additive); // Switch between alpha blend and additive.
		RETURN(R);
]]
Shader_Transp = _EngineFuncs[292](Shader_Transp_Body, BumpCalc .. GetEnv)
Shader_TranspGlass = _EngineFuncs[292](Shader_Transp_Body, Declare_Glass .. BumpCalc .. GetEnv)
Shader_Transp_List = {
	Shader_Transp,
	Shader_TranspGlass
}
Shader_Opaque_Quad = _EngineFuncs[292]([[
		RETURN_TYPE MRTV;
		MRTV.albedo = FETCH_B(tx0,TexCoord);// * float4(1,0,0,0);
		MRTV.lightcoef = float4(0,1,0,0.0)* vector0 +  vector1;
		MRTV.normale = 0.5;
		MRTV.normale.z = 0.0;
		float Z = ScreenPos.z;
		Z = rcp(Z);
		MRTV.z = Z;
		RETURN(MRTV);
]], MRT_STRUCT)
Shader_Opaque_Quad_Clear = _EngineFuncs[292]([[
		RETURN_TYPE MRTV;
		MRTV.albedo = 0;
		MRTV.lightcoef = 0;
		MRTV.normale = 0;
		MRTV.Wpeed = 0;
		MRTV.z = 0;
		RETURN(MRTV);
]], MRT_STRUCT)
MRT_SHADOWMAP = [[
 
				#undef RETURN_TYPE
				struct RT__ {
					float4 LighAlbedo;
				};
				#define RETURN_TYPE RT__
]]
MRT_LIGHACCUM = GetEnv .. " \n\n#define HDR_MINIF " .. tostring(HDR_MINIF) .. [[

				float4 SelfIllum(float Factor)
				{
		            // Factor*Factor => revert SQRT done juste before self illum storage.
					return Factor*Factor * ]] .. tostring(SELF_ILLUM_FACTOR) .. [[
 ;
				}

				struct LightingStruct {
					float3 Diffuse,Specular;
				};
				
				LightingStruct CombinePBR(float4 Albedo , float4 Diffuse , float4 Reflexion,float4 PrenderRes , float FresnelIndex)
				{
					LightingStruct result;
					float METALNESS = PrenderRes.x; //
					result.Diffuse = Diffuse.xyz * (1-METALNESS);
					FresnelIndex = pow(max(FresnelIndex,0),5) * Reflexion *0.25;
					result.Specular = lerp(Reflexion.xyz*0.25 , Reflexion.xyz*Albedo.xyz, METALNESS )  + FresnelIndex ;
					return result;
				}
]]
BiCubicSampling = [[
	float Triangular(float f)
	{
		f = f / 2.0;
		if( f < 0.0 )
		{
			return ( f + 1.0 );
		}
		else
		{
			return ( 1.0 - f );
		}
		return 0.0;
	}

	float Bell(float f)
	{
		f = ( f / 2.0 ) * 1.5;
		if( f > -1.5 && f < -0.5 )
		{
			return( 0.5 * pow(f + 1.5, 2.0));
		}
		else if( f > -0.5 && f < 0.5 )
		{
			return 3.0 / 4.0 - ( f * f );
		}
		else if( ( f > 0.5 && f < 1.5 ) )
		{
			return( 0.5 * pow(f - 1.5, 2.0));
		}
		return 0.0;
	}

	float CatMullRom(float x)
	{
		const float B = 0.0;
	    const float C = 0.5;
	    float f = x;
	    if( f < 0.0 )
	    {
	        f = -f;
	    }
	    if( f < 1.0 )
	    {
	        return ( ( 12 - 9 * B - 6 * C ) * ( f * f * f ) +
	            ( -18 + 12 * B + 6 *C ) * ( f * f ) +
	            ( 6 - 2 * B ) ) / 6.0;
	    }
	    else if( f >= 1.0 && f < 2.0 )
	    {
	        return ( ( -B - 6 * C ) * ( f * f * f )
	            + ( 6 * B + 30 * C ) * ( f *f ) +
	            ( - ( 12 * B ) - 48 * C  ) * f +
	            8 * B + 24 * C)/ 6.0;
	    }
	    else
	    {
	        return 0.0;
	    }
	}

#define EVALUATE_FUNCTION Triangular

	// W0 => width of mip 0
	// H0 => heigh of mip 0
	float4 FETCH_BC(Texture2DArray Txt, float2 TXC, float W0, float H0)
	{
		// determine mip lvl
		float2 dX = ddx(TXC);
	    float2 dY = ddy(TXC);
	    float deltaU = length(float2(dX.x, dY.x));
	    float deltaV = length(float2(dX.y, dY.y));
	    float m = 500 * max(deltaU, deltaV);
	    int mipLVL = floor(clamp(log2(m), 0, 5));
	    float mipW = W0 / pow(2, mipLVL);
	    float mipH = H0 / pow(2, mipLVL);

	    // bicubic filtering
	    float texelSizeX = 1.0 / mipW;
	    float texelSizeY = 1.0 / mipH;
	    float4 nSum = float4(0.0, 0.0, 0.0, 0.0);
	    float4 nDenom = float4(0.0, 0.0, 0.0, 0.0);
	    float a = frac(TXC.x * mipW);
	    float b = frac(TXC.y * mipH);
	    for(int m = -1; m <= 2; m++)
	    {
	        for(int n =-1; n <= 2; n++)
	        {
				float4 vecData = FETCHLOD_P(Txt, 
	                              TXC + float2(texelSizeX * float( m ), 
						texelSizeY * float( n )), mipLVL);
				float f  = EVALUATE_FUNCTION( float( m ) - a );
				float4 vecCooef1 = float4( f,f,f,f );
				float f1 = EVALUATE_FUNCTION ( -( float( n ) - b ) );
				float4 vecCoeef2 = float4( f1, f1, f1, f1 );
	            nSum = nSum + ( vecData * vecCoeef2 * vecCooef1  );
	            nDenom = nDenom + (( vecCoeef2 * vecCooef1 ));
	        }
	    }
    	return nSum / nDenom;

    	/*if (mipLVL == 0)
    	{
    		return float4(1, 0, 0, 1);
    	}
    	else if (mipLVL == 1)
    	{
    		return float4(0, 1, 0, 1);
    	}
    	else if (mipLVL == 2)
    	{
    		return float4(0, 0, 1, 1);
    	}
    	else
    	{
    		return float4(0, 0, 0, 1);
    	}*/
    }
]]
YUVShaderConversion = [[
	float3 ToYUV(float3 RGB)
	{
		float Y = dot(RGB, float3(0.299, 0.587, 0.114));
		float U = 0.492 * (RGB.b - Y);
		float V = 0.877 * (RGB.r - Y);

		return float3(Y, U, V);
	}

	float3 ToRGB(float3 YUV)
	{
		float3 result;
		result.r = YUV.x + 1.14 * YUV.z;
		result.g = YUV.x - 0.395 * YUV.y - 0.581 * YUV.z;
		result.b = YUV.x + 2.033 * YUV.y;

		return result;
	}
]]
PreUITranspShader = _EngineFuncs[292]([[
	float4 sample = FETCHCLAMP_B(tx0, TexCoord);
	//sample.rgb = pow(sample.rgb, 1);
	float4 R = sample;
	R *= (1.0-FBX_vector0);
	R.rgb *= R.a * vector2.x;
	R.rgb = pow(R.rgb, vector2.w);
	R.a *= saturate(vector2.z);

	float disableFade = step(vector1.x, 0.5);

	// fade
	float epsilon = 0.02;
	float fadeBottom = step(TexCoord.y, epsilon);
	float fadeTop = step(1 - epsilon, TexCoord.y);
	float fadeMid = saturate(1 - fadeBottom - fadeTop);
	float fade = saturate(fadeBottom*TexCoord.y/epsilon - (TexCoord.y-1)*fadeTop/epsilon + fadeMid);
	fade = saturate(fade + disableFade);
	R.rgb *= fade;

	// fade
	epsilon = 0.01;
	float fadeLeft = step(TexCoord.x, epsilon);
	float fadeRight = step(1 - epsilon, TexCoord.x);
	fadeMid = saturate(1 - fadeLeft - fadeRight);
	fade = saturate(fadeLeft*TexCoord.x/epsilon - (TexCoord.x-1)*fadeRight/epsilon + fadeMid);
	fade = saturate(fade + disableFade);
	R.rgb *= fade;

	RETURN(R);
]], YUVShaderConversion)
SKIN_SHADER = [[
	void ApplySkin(inout float4 albedo, inout float4 prender, float2 txc2)
	{
		txc2 = txc2 * Scene_vector2.xy;
		float skinFactor = 1 - saturate((albedo.a - 0.9) / 0.1);
		float4 skinPatternAlbedo = FETCH_B(Scene_texture0, txc2);
		albedo.rgb = lerp(albedo.rgb, skinPatternAlbedo.rgb * Scene_vector0.rgb, skinFactor * Scene_vector2.z);
		float4 skinPatternPrender = FETCH_B(Scene_texture1, txc2);
		prender = lerp(prender, skinPatternPrender * Scene_vector1, skinFactor * Scene_vector2.w);
	}

	#define OVERRIDE_ALBEDO_PRENDER ApplySkin(C, prender, TexCoord2);
]]
