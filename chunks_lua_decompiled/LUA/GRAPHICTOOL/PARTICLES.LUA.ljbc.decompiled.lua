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
dofile(".\\LUA\\TOOLS.LUA")

local ComputeCollisionShader = " \tvoid ComputeCollision(inout float3 newPosition, inout Particle p) \t{ \t\tfloat4 cameraPos = mul(Camera, float4(newPosition, 1.0)); \t\tfloat4 screenPos = mul(Proj, cameraPos); \t\tfloat3 normalizedScreenPos = screenPos.xyz / screenPos.w; \t\tfloat2 clipPos = float2(normalizedScreenPos.x, -normalizedScreenPos.y) * 0.5 + 0.5;  \t\t/*p.Velocity += float3(0, 0, -0.00015) * DeltaTime;*/ \t\tif(clipPos.x >= 0.0 && clipPos.y >= 0.0 && clipPos.x <= 1.0 && clipPos.y <= 1.0) \t\t{ \t\t\tfloat2 uv = FrameBufferScale.xy * clipPos + FrameBufferScale.zw; \t\t\tfloat z = 1.0f / ZBuffer.SampleLevel(SamplerLinear, uv, 0).x; \t\t\t \t\t\tif(z < cameraPos.z && z + EmitterCollisionDist > cameraPos.z) \t\t\t{ \t\t\t\tfloat3 normal = normalize(NormalMap.SampleLevel(SamplerLinear, uv, 0).xyz * 2 - 1); \t\t\t\t \t\t\t\tp.Velocity = reflect(p.Velocity, normal) * EmitterRestitution; \t\t\t\tnewPosition = p.Position; \t\t\t} \t\t} \t} "
local ComputeCollisionShaderDisabled = " \tvoid ComputeCollision(inout float3 newPosition, inout Particle p) { } "
local ComputeFrictionForceShader = " \tvoid ComputeFrictionForce(inout Particle p) \t{ \t\t/* simple friction model : dv = -k * v² * dt */ \t\tfloat factor = VectorForce_FrictionFactor.w * length(p.Velocity) * DeltaTime; \t\tfactor = min(factor, 0.99); \t\tfloat3 dv = - factor * p.Velocity; \t\tp.Velocity = p.Velocity + dv; \t} "
local ComputeFrictionForceShaderDisabled = " \tvoid ComputeFrictionForce(inout Particle p) { } "
local ComputePointForceShader = " \tvoid ComputePointForce(inout Particle p) \t{ \t\t/* point force model : dv = k * 1/D² * particle2centerUnitVector * dt */ \t\tfloat3 pointForceCenter = EmitPosBox._14_24_34 + PointForce.xyz; \t\tfloat3 particle2center = pointForceCenter - p.Position; \t\tfloat distanceMeters = max(length(particle2center) * 0.01, 1); \t\tfloat distFactor = 1.0 / pow(distanceMeters, 2); \t\tfloat forceIntensity = PointForce.w * distFactor * DeltaTime; \t\tfloat3 dv = forceIntensity * normalize(particle2center); \t\tp.Velocity = p.Velocity + dv; \t} "
local ComputePointForceShaderDisabled = " \tvoid ComputePointForce(inout Particle p) { } "
local ComputeVectorForceShader = " \tvoid ComputeVectorForce(inout Particle p) \t{ \t\t/* point force model : dv = F (for now force intensity contains inertie) */ \t\tfloat3 forceVector = VectorForce_FrictionFactor.xyz; \t\tfloat3 dv = forceVector; \t\tp.Velocity = p.Velocity + dv; \t} "
local ComputeVectorForceShaderDisabled = " \tvoid ComputeVectorForce(inout Particle p) { } "
local ComputeParticleRotationShader = " \tvoid ComputeParticleRotation(inout Particle p) \t{ \t\t/* for now pivot is hardset to particle center */ \t\tp.Angle += ParticleRotation.w * DeltaTime; \t} "
local ComputeParticleRotationShaderDisabled = " \tvoid ComputeParticleRotation(inout Particle p) { } "

function GenerateOptionalParticleSimulateFunctions(UsePointForce, UseVectorForce, UseFrictionForce, UseParticleRotation, UseCollision)
	UsePointForce = UsePointForce or false
	UseVectorForce = UseVectorForce or false
	UseFrictionForce = UseFrictionForce or false
	UseParticleRotation = UseParticleRotation or false
	UseCollision = UseCollision or false
	local simulateParticlesFunctions = ""

	if UseCollision then
		simulateParticlesFunctions = simulateParticlesFunctions .. ComputeCollisionShader
	else
		simulateParticlesFunctions = simulateParticlesFunctions .. ComputeCollisionShaderDisabled
	end

	if UseFrictionForce then
		simulateParticlesFunctions = simulateParticlesFunctions .. ComputeFrictionForceShader
	else
		simulateParticlesFunctions = simulateParticlesFunctions .. ComputeFrictionForceShaderDisabled
	end

	if UsePointForce then
		simulateParticlesFunctions = simulateParticlesFunctions .. ComputePointForceShader
	else
		simulateParticlesFunctions = simulateParticlesFunctions .. ComputePointForceShaderDisabled
	end

	if UseVectorForce then
		simulateParticlesFunctions = simulateParticlesFunctions .. ComputeVectorForceShader
	else
		simulateParticlesFunctions = simulateParticlesFunctions .. ComputeVectorForceShaderDisabled
	end

	if UseParticleRotation then
		simulateParticlesFunctions = simulateParticlesFunctions .. ComputeParticleRotationShader
	else
		simulateParticlesFunctions = simulateParticlesFunctions .. ComputeParticleRotationShaderDisabled
	end

	return simulateParticlesFunctions
end

function GenerateOptionalParticleSimulateParams(PointForce, VectorForce, FrictionFactor, ParticleRotation, CollisionRestitution, CollisionDistance)
	PointForce = PointForce or Vector4()
	VectorForce = VectorForce or Vector4()
	FrictionFactor = FrictionFactor or 0
	ParticleRotation = ParticleRotation or Vector4(0, 0, 0, 1)
	CollisionRestitution = CollisionRestitution or 0
	CollisionDistance = CollisionDistance or 1
	local simulateParticlesParams = {
		PointForce,
		VectorForce,
		FrictionFactor,
		ParticleRotation,
		CollisionRestitution,
		CollisionDistance
	}

	return simulateParticlesParams
end

function GetOptionalParticleSimulateFunctionsHash(UsePointForce, UseVectorForce, UseFrictionForce, UseParticleRotation, UseCollision)
	local usePointForce = UsePointForce and 1 or 0
	local useVectorForce = UseVectorForce and 1 or 0
	local useFrictionForce = UseFrictionForce and 1 or 0
	local useParticleRotation = UseParticleRotation and 1 or 0
	local useCollision = UseCollision and 1 or 0
	local result = bit.bor(1 * usePointForce, 2 * useVectorForce, 4 * useFrictionForce, 8 * useParticleRotation, 16 * useCollision)

	return result
end

local ParticlesFragmentStruct = [[
	struct ParticleFragData
	{
		float4  Color;
		float 	TimeRatio;
		float   Pad[3];
	};
]]
local ParticlesSortStruct = [[
    struct ParticleSort
    {
        float   Depth;
        uint    Index;
    };
]]
local ParticlesStruct = [[
	struct Particle
	{
		float3 	Position;
		float	Size;

		float3	Velocity;
		float	Age;

		float More;
		float SizeCoef;
		float RandomSeed;
		float Angle;
	};
]]
local ParticlesStructSize = 48
Shader_Opaque_Particle = _EngineFuncs[292]([[
		RETURN_TYPE MRTV;

 		ParticleFragData color8 = FragmentData[input.InstanceID/4];
		float4 color = color8.Color;//*/

		//float4 color = tx3.Load(int4(input.InstanceID & 1023, input.InstanceID / 1024, 0, 0));

		//MRTV.albedo = FETCH_B(tx0,TexCoord) * color;
		uint elements = vector2.x;
		float fIdx = color8.TimeRatio;
		float fTxaFrameRatio = fmod(fIdx * vector2.y, 1);
		MRTV.albedo = FETCH3CLAMP_B(tx0,float3(TexCoord.xy,fTxaFrameRatio*elements)) * color;


		float rand = fmod(TexCoord.x * 354877.0f, 1.0f);
		if(MRTV.albedo.a < rand)			discard;

		MRTV.lightcoef = float4(0,1,0,1.0) * vector0;
		MRTV.Wpeed = float4(0, 0, 0, 0);
		MRTV.normale = float4(PosNormale*0.5+0.5,0);
		float Z = ScreenPos.z;
		Z = rcp(Z);
		MRTV.z = Z;
		RETURN(MRTV);
]], MRT_STRUCT .. ParticlesFragmentStruct .. "StructuredBuffer<ParticleFragData> FragmentData: register(t3);")
Shader_Tansp_Particle = _EngineFuncs[292]([[
		float MyZ = (ScreenPos.z);
		if (FragmentData[input.InstanceID/4].TimeRatio <= 0.0f) discard;

		float NearDisapear = vector0.y;
		if (MyZ<NearDisapear) discard;
		float4 Ret;
	 	float4 color = FragmentData[input.InstanceID/4].Color;
		color.rgb = color.rgb * vector0.x;
		float fIdx = FragmentData[input.InstanceID/4].TimeRatio;
		float fTxaFrameRatio = fmod(fIdx * vector2.y, 1);

		uint elements = vector2.x;
		float4 Tcolor = FETCH3CLAMP_B(tx0,float3(TexCoord.xy,fTxaFrameRatio*elements));
		color *= Tcolor;

		// Depth Sensibility
		float OoZDepth = LOAD(tx4,TargetCoord).x;
		if (OoZDepth != 0) color *= min(max((rcp(OoZDepth)- MyZ)*10.5*OoZDepth,0),1);
		color *= min(max((MyZ-NearDisapear) / (NearDisapear+0.01),0),1);

/*
		float2 DBG = abs((TexCoord -0.5) *2.0);
		color += min(max(((max(DBG.x,DBG.y) - 0.95) * 1),0),1);//*/

		color*=clamp(10-fIdx*10,0,1);
		color*=clamp(fIdx*20,0,1);


		RETURN(color);
]], ParticlesFragmentStruct .. "StructuredBuffer<ParticleFragData> FragmentData: register(t3);\n")
local EmitterParams = [[
	cbuffer Emitter: register(b1)
	{
		// Philippe : more precise way to generate particule
		matrix  EmitPosBox; // Box described as matrix
		matrix  EmitSpeedBox; // Box described as matrix
		float4  EmitNorm_PosMinMax_SpeedMinMax; //

		float	EmitterParticlesPerSecond;
		float	EmitterLifeSpan;
		float	EmitterStartSize;
		float	EmitterStopSize;


		float4	EmitterStartColor;
		float4	EmitterEndColor;

		float	EmitterCollisionDist;
		float	EmitterRestitution;
		float	NearDisapear;
		float	FarDisapear;

		float4	EmitterStreak;

		float4 PointForce;
		float4 VectorForce_FrictionFactor;
		float4 ParticleRotation;
	};
]]
local EmitterParamsSize = 272
local FrameParams = [[
	cbuffer Frame: register(b0)
	{
		matrix	Camera;
		matrix	Proj;
		float4	CameraPos;
		float4	CameraVelocity;
		float4	FrameBufferScale;
		float	DeltaTime;
		float	Time;
		float2  _Unused_;
	};
]]
local FrameParamsSize = 192
local EmitParticleDefaultFunction = [[
	bool InitParticle(inout Particle p, int ParticleID, float4 RandValues)
	{
		p.Age = EmitterLifeSpan;

		float4 randValues = Random.SampleLevel(SamplerLinear, RandValues.yx, 0).xyzw;
		float4 normalizedRand = float4(randValues.xyz * 2 - 1, 1);
		p.Velocity = mul( EmitSpeedBox,normalizedRand).xyz + normalizedRand.xyz * 0.0001;
		float L = length(p.Velocity);
		p.Velocity *= clamp(L,EmitNorm_PosMinMax_SpeedMinMax.z,EmitNorm_PosMinMax_SpeedMinMax.w) / L;

		randValues = Random.SampleLevel(SamplerLinear, randValues.yx, 0).xyzw;
		normalizedRand.xyz = randValues.xyz * 2 - 1;
		p.Position = mul( EmitPosBox,normalizedRand).xyz  + normalizedRand.xyz * 0.0001;
		p.Position -= EmitPosBox._14_24_34;
		L = length(p.Position);
		p.Position *= clamp(L,EmitNorm_PosMinMax_SpeedMinMax.x,EmitNorm_PosMinMax_SpeedMinMax.y) / L;
		p.Position += EmitPosBox._14_24_34;

		p.SizeCoef = randValues.y * 0.25 + 0.75;
		p.Size = EmitterStartSize * p.SizeCoef;
		p.RandomSeed = randValues.x;

		p.Angle = randValues.x * 100;

		return true; // all particles are valid for this emitter
	}
]]
local EmitParticlesMain = [[
	float ParticlesPerFrame = EmitterParticlesPerSecond * DeltaTime/1000.0;
	float2 randUV = float2(0.04672413833, 0.0032457231) * groupThreadID.x +
					float2(0.00142478412, 0.0137954812) * dispatchThreadID.x +
					float2(0.00242324321, 0.0035345373) * Time;
	float4 randValues = Random.SampleLevel(SamplerLinear, randUV, 0).xyzw;
	float4 normalizedRand = float4(randValues.xyz * 2 - 1,1);

	uint NOs,Stride;
	Particles.GetDimensions(NOs,Stride);

	if (Particles[dispatchThreadID.x].Age <= -randValues.x*NOs*10.0 / (ParticlesPerFrame) )
	{
		Particle p = (Particle)0;
		bool result = InitParticle(p, dispatchThreadID.x, randValues);

		if (result) { Particles[dispatchThreadID.x] = p; }
	}
]]
local EmitParticlesDeclaration = [[
	RWStructuredBuffer<Particle>	Particles		: register(u0);
	Texture2D 						Random			: register(t0);
	SamplerState					SamplerLinear 	: register(s0);
]]
local ComputeParticleMatrixShader = [[
	matrix ComputeParticleMatrix(float3 OldPosition, float3 Position, float Size,float Angle)
	{
		float cosA = cos(Angle);
		float sinA = sin(Angle);
		float3 forward = normalize(CameraPos.xyz - Position);
		float3 CI = normalize(cross(forward,float3(0,0.1231,1.0)));
		float3 CJ = cross(forward,CI);
		float3	right 	= cosA * CI + sinA * CJ;
		float3 	up 		= sinA * CI - cosA * CJ;

		matrix transform;
		float3 ES = EmitterStreak.xyz + (OldPosition - Position) * EmitterStreak.w;
		float3 ES2 = ES * rcp(length(ES) + 0.00001);

		transform[0] = float4((up * Size 	 + ES2 * dot(ES,up)) * 2,0);
		transform[1] = float4((right * Size  + ES2 * dot(ES,right)) * 2,0);
		transform[2] = float4(forward * Size + ES2 * dot(ES,forward),0);
		transform[3] = float4(Position + (transform[0].xyz + transform[1].xyz) * 0.5,1);

		return transpose(transform);
	}
]]
local SimulateParticlesMain = [[
	Particle p = Particles[dispatchThreadID.x];
	p.Age -= DeltaTime * (1.0 + DeltaTime * p.RandomSeed*0.05);
	if (p.Age > EmitterLifeSpan*1.05) p.Age = EmitterLifeSpan*1.05;
	if (length(p.Position.xyz - CameraPos.xyz) < NearDisapear) p.Age = -1000000;
	if (length(p.Position.xyz - CameraPos.xyz) > FarDisapear) p.Age = -1000000;

	if (p.Age > 0.0f)
	{
		ComputeFrictionForce(p);
		ComputePointForce(p);
		ComputeVectorForce(p);
		ComputeParticleRotation(p);

		float3 newPosition = p.Position + p.Velocity * DeltaTime;
		ComputeCollision(newPosition, p);

		float timeRatio = p.Age / EmitterLifeSpan;
		p.Size = lerp(EmitterStopSize, EmitterStartSize, timeRatio) * p.SizeCoef;
		uint index = dispatchThreadID.x;
        matrix particleMatrix           = ComputeParticleMatrix(p.Position, newPosition, p.Size,p.Angle);
		Instances[index]                = particleMatrix;
        FragmentData[index].Color       = lerp(EmitterEndColor, EmitterStartColor, timeRatio);
        FragmentData[index].TimeRatio   = 1.0f - timeRatio;

		SortParams[index].Depth         = -length(CameraPos.xyz - particleMatrix._m03_m13_m23);
        SortParams[index].Index         = index;

        p.Position = newPosition;
	}
    else
	{
		//Instances.DecrementCounter();
        // Avoid Rendering stalls
		uint index = dispatchThreadID.x;
		Instances[index]    = matrix(
                                float4(0.01, 0,    0,    0),
                                float4(0,    0.01, 0,    0),
                                float4(0,    0,    0.01, 0),
                                float4(0,    0,    0,    1));

        FragmentData[index].Color       = float4(0,0,0,0);
		FragmentData[index].TimeRatio   = -1.0f;

        SortParams[index].Depth         = 0;
        SortParams[index].Index         = index;
	}
	Particles[dispatchThreadID.x] = p;
]]
local SimulateParticlesDeclaration = [[
	RWStructuredBuffer<Particle>	        Particles		: register(u0);
    RWStructuredBuffer<matrix>              Instances       : register(u1);
	RWStructuredBuffer<ParticleFragData>	FragmentData    : register(u2);
    RWStructuredBuffer<ParticleSort>        SortParams      : register(u3);
	Texture2D						        ZBuffer		    : register(t0);
	Texture2D						        NormalMap	    : register(t1);
	SamplerState					        SamplerLinear   : register(s0);
]]
local SortParams = [[
	cbuffer SortP: register(b0)
	{
		uint g_iLevel;
		uint g_iLevelMask;
        uint g_iWidth;
        uint g_iHeight;
	};
]]
local SortParamsSize = 16
local SortParticlesDefines = string.format("    #define BITONIC_BLOCK_SIZE %d\n    #define TRANSPOSE_BLOCK_SIZE %d\n", 512, 16)
local SortParticlesMainDecl = [[
	RWStructuredBuffer<ParticleSort> Particles: register(u0);

    groupshared ParticleSort g_sharedData[BITONIC_BLOCK_SIZE];
]]
local SortParticlesMain = [[
    uint globalIndex    = dispatchThreadID.x;
    uint index          = groupIndex;

    g_sharedData[index] = Particles[globalIndex];
    GroupMemoryBarrierWithGroupSync();

    for(uint j = g_iLevel / 2; j > 0; j /= 2)
    {
        // uint srcIndex = ((g_sharedData[index & ~j].Index >= g_sharedData[index | j].Index) == (bool)(g_iLevelMask & globalIndex)) ? (index ^ j) : index;
        uint srcIndex = ((g_sharedData[index & ~j].Depth <= g_sharedData[index | j].Depth) == (bool)(g_iLevelMask & globalIndex)) ? (index ^ j) : index;
        ParticleSort src = g_sharedData[srcIndex];
        GroupMemoryBarrierWithGroupSync();
        g_sharedData[index] = src;
        GroupMemoryBarrierWithGroupSync();
    }

    Particles[globalIndex] = g_sharedData[index];
]]
local SortParticlesTransposeDecl = [[
    StructuredBuffer<ParticleSort>      Input: register(t0);
    RWStructuredBuffer<ParticleSort>    Particles: register(u0);

    groupshared ParticleSort g_sharedData[TRANSPOSE_BLOCK_SIZE * TRANSPOSE_BLOCK_SIZE];
]]
local SortParticlesTranspose = [[
    g_sharedData[groupIndex] = Input[dispatchThreadID.y * g_iWidth + dispatchThreadID.x];
    GroupMemoryBarrierWithGroupSync();
    uint2 dstIndex = dispatchThreadID.yx - groupThreadID.yx + groupThreadID.xy;
    if(dstIndex.x < g_iHeight && dstIndex.y < g_iWidth)
        Particles[dstIndex.y * g_iHeight + dstIndex.x] = g_sharedData[groupThreadID.x * TRANSPOSE_BLOCK_SIZE + groupThreadID.y];
]]
local SortParticlesCopyDecl = [[
    RWStructuredBuffer<ParticleSort>        SortOrder       : register(u0);
    RWStructuredBuffer<matrix>              InstancesSrc    : register(u1);
    RWStructuredBuffer<matrix>              InstancesDst    : register(u2);
    RWStructuredBuffer<ParticleFragData>    FragmentDataSrc : register(u3);
    RWStructuredBuffer<ParticleFragData>    FragmentDataDst : register(u4);
]]
local SortParticlesCopy = [[
    uint dstIndex = dispatchThreadID.x;
    uint srcIndex = SortOrder[dstIndex].Index;
    InstancesDst[dstIndex]      = InstancesSrc[srcIndex];
    FragmentDataDst[dstIndex]   = FragmentDataSrc[srcIndex];
]]
local SortParticlesShader = _EngineFuncs[291](Vector4(512), SortParticlesMain, SortParticlesDefines .. SortParams .. ParticlesSortStruct .. SortParticlesMainDecl)
local SortParticlesTransposeShader = _EngineFuncs[291](Vector4(16, 16), SortParticlesTranspose, SortParticlesDefines .. SortParams .. ParticlesSortStruct .. SortParticlesTransposeDecl)
local SortParticlesCopyShader = _EngineFuncs[291](Vector4(512), SortParticlesCopy, ParticlesSortStruct .. ParticlesFragmentStruct .. SortParticlesCopyDecl)
local FrameParamsBuffer = _CScript.S04260337395015127791801002349857(string.format("FrameParams[W:%d H:1 B:0 U:4].VOID", FrameParamsSize))
local ParticleSystems = {}
local InitOnlyParams = {
	MaxParticles = "",
	Name = "",
	Visual = "",
	OptionalSimulateFunctions = ""
}

local function UpdateParticleSystemParams(System, Params)
	System.Params = System.Params or {}

	for k, v in pairs(Params) do
		if InitOnlyParams[k] == nil then
			if isUserdataType(v) then
				System.Params[k] = v:Clone()
			else
				System.Params[k] = v
			end
		end
	end

	System.Params.Dirty = true
end

local function CreateShaders(Params)
	local emitParticlesFunctions = ParticlesStruct .. FrameParams .. EmitterParams .. EmitParticlesDeclaration
	local emissionFunction = Params.EmissionFunction or EmitParticleDefaultFunction
	emitParticlesFunctions = emitParticlesFunctions .. emissionFunction
	local emitShader = _EngineFuncs[291](Vector4(256), EmitParticlesMain, emitParticlesFunctions)
	local simulateParticlesFunctions = ParticlesStruct .. ParticlesFragmentStruct .. ParticlesSortStruct .. FrameParams .. EmitterParams .. SimulateParticlesDeclaration
	simulateParticlesFunctions = simulateParticlesFunctions .. ComputeParticleMatrixShader
	local usePointForce = false
	local useVectorForce = false
	local useFrictionForce = false
	local useParticleRotation = false
	local useNoCollision = Params.NoCollision or false
	local useCollision = not useNoCollision
	local optionalSimulateParticlesFunctions = Params.OptionalSimulateFunctions

	if optionalSimulateParticlesFunctions == nil then
		optionalSimulateParticlesFunctions = GenerateOptionalParticleSimulateFunctions(usePointForce, useVectorForce, useFrictionForce, useParticleRotation, useCollision)
	end

	simulateParticlesFunctions = simulateParticlesFunctions .. optionalSimulateParticlesFunctions
	local simulateShader = _EngineFuncs[291](Vector4(256), SimulateParticlesMain, simulateParticlesFunctions)

	return emitShader, simulateShader
end

function PreloadParticleSystem(Params)
	CreateShaders(Params)
end

function CreateParticleSystem(Params, Caller, OnSleepCallback, ...)
	for i, v in pairs(ParticleSystems) do
		if v.Params.Name == Params.Name then
			_EngineFuncs[351](string.format("##C00FA particle system with the name \"%s\" already exists", Params.Name))

			return
		end
	end

	local id = #ParticleSystems + 1
	local system = {
		Init = false
	}

	UpdateParticleSystemParams(system, Params)

	system.Params.Name = Params.Name
	system.Params.MaxParticles = Params.MaxParticles
	system.EmitParticles = false
	system.SleepingTime = 0
	system.SleepCallbackCalled = true
	system.Sleeping = true

	if Caller ~= nil and OnSleepCallback ~= nil then
		local onSleepCallbackArguments = {
			...
		}

		function system.OnSleepCallback()
			_EngineFuncs[359](Caller, OnSleepCallback, id, unpack(onSleepCallbackArguments))
		end
	end

	local PName = Params.Name .. tostring(Params.MaxParticles)
	system.Particles = _CScript.S04260337395015127791801002349857(string.format("%sParticles[W:%d H:%d B:0 U:1].VOID", PName, ParticlesStructSize, Params.MaxParticles))
	system.EmitterParams = _CScript.S04260337395015127791801002349857(string.format("%sEmitterParams[W:%d H:1 B:0 U:4].VOID", PName, EmitterParamsSize))
	system.SortParams = _CScript.S04260337395015127791801002349857(string.format("%sSortParams[W:%d H:1 B:0 U:4].VOID", PName, SortParamsSize))
	system.InstanceMatrices = _CScript.S04260337395015127791801002349857(string.format("%sInstances1[W:64 H:%d B:0 U:3].VOID", PName, Params.MaxParticles))
	system.InstanceMatricesTmp = _CScript.S04260337395015127791801002349857(string.format("%sInstances2[W:64 H:%d B:0 U:3].VOID", PName, Params.MaxParticles))
	system.FragmentDataBuffer = _CScript.S04260337395015127791801002349857(string.format("%sFragmentDataBuffer1[W:32 H:%d B:0 U:3].VOID", PName, Params.MaxParticles))
	system.FragmentDataBufferTmp = _CScript.S04260337395015127791801002349857(string.format("%sFragmentDataBuffer2[W:32 H:%d B:0 U:3].VOID", PName, Params.MaxParticles))
	system.SortBuffer1 = _CScript.S04260337395015127791801002349857(string.format("%sSortBuffer1[W:8 H:%d B:0 U:3].VOID", PName, Params.MaxParticles))
	system.SortBuffer2 = _CScript.S04260337395015127791801002349857(string.format("%sSortBuffer2[W:8 H:%d B:0 U:3].VOID", PName, Params.MaxParticles))
	system.RandomTex = _CScript.S04260337395015127791801002349857(string.format("%sRandom[W:128 H:128 C:N B:4].VOID", PName))
	system.Model = _CScript.S0425050575272361228949370234985703984251463(string.format("2 2 1 [%s] MODEL", PName))
	system.ParticulesToGenerate = 0
	system.TxaFrameCount = _CScript.S0870067317036919463492260234985703984251463252784(Params.Visual)

	_FFILocalFuncs[88](system.Model, 0, Params.Visual)

	system.EmitShader, system.SimulateShader = CreateShaders(Params)
	ParticleSystems[id] = system

	return id
end

local function DestroyResources(System)
	_EngineFuncs[296](System.Particles)
	_EngineFuncs[296](System.EmitterParams)
	_EngineFuncs[296](System.SortParams)
	_EngineFuncs[296](System.InstanceMatrices)
	_EngineFuncs[296](System.InstanceMatricesTmp)
	_EngineFuncs[296](System.FragmentDataBuffer)
	_EngineFuncs[296](System.FragmentDataBufferTmp)
	_EngineFuncs[296](System.SortBuffer1)
	_EngineFuncs[296](System.SortBuffer2)
	_EngineFuncs[296](System.RandomTex)
	_EngineFuncs[296](System.Model)
end

local asyncCommands = {}

local function Async(command)
	table.insert(asyncCommands, command)
end

function DestroyParticleSystem(id)
	if ParticleSystems[id] == nil then
		_EngineFuncs[351]("Invalid particles id to destroy")
	else
		Async(function ()
			local system = ParticleSystems[id]

			if system ~= nil then
				DestroyResources(system)

				ParticleSystems[id] = nil
			end
		end)
	end
end

function UpdateParticleSystem(id, Params)
	if ParticleSystems[id] == nil then
		_EngineFuncs[351]("Invalid particles id to update")
	else
		Async(function ()
			local system = ParticleSystems[id]

			if system ~= nil then
				UpdateParticleSystemParams(system, Params)
			end
		end)
	end
end

function StartParticleSystem(id)
	if ParticleSystems[id] == nil then
		_EngineFuncs[351]("Invalid particles id to start")
	else
		Async(function ()
			if ParticleSystems[id] ~= nil then
				ParticleSystems[id].EmitParticles = true
			end
		end)
	end
end

function StopParticleSystem(id)
	if ParticleSystems[id] == nil then
		_EngineFuncs[351]("Invalid particles id to stop")
	else
		Async(function ()
			if ParticleSystems[id] ~= nil then
				ParticleSystems[id].EmitParticles = false
			end
		end)
	end
end

function ExecAsyncCommands(TXT, go)
	if not go then
		return
	end

	local commandList = asyncCommands
	asyncCommands = {}

	for i, command in ipairs(commandList) do
		command()
	end
end

_EngineFuncs[377](188, "ExecAsyncCommands", 2147483648.0)

function SimulateParticles(Camera, Proj, ZBuffer, NormalMap, FrameBufferScale, GamePaused)
	_CScript.S07380971227376869513807302349857039(4, "Particules")
	_CScript.S0167054426215364986506080234985703984251("Particles Simulation")

	local CameraCopy = Matrix(Camera.I, Camera.J, -Camera.K, Camera.T)
	local CameraInv = _FFILocalFuncs[159](CameraCopy)
	local time = _CScript.S09231836102136961342571202349857039()
	local deltaTime = _CScript.S0920048163272665575829650234985703984()

	if GamePaused then
		deltaTime = 0

		_CScript.S00811662285112949213103702349857039842()
		_CScript.S0740123054989234860206930234985703(4)

		return
	end

	PrevCameraPos = PrevCameraPos or CameraCopy.T

	_EngineFuncs[290](FrameParamsBuffer, {
		CameraInv,
		Proj,
		Camera.T,
		CameraCopy.T - PrevCameraPos,
		FrameBufferScale,
		deltaTime,
		time % 60000,
		0,
		0
	})

	PrevCameraPos = CameraCopy.T:Clone()

	for i, v in pairs(ParticleSystems) do
		if v.Params.Dirty then
			v.Params.Dirty = false
			local EmitPosBox = Matrix() * v.Params.EmitterPositionVariance
			EmitPosBox.T = Vector4(v.Params.EmitterPosition.x, v.Params.EmitterPosition.y, v.Params.EmitterPosition.z, 1)
			local EmitSpeedBox = Matrix() * v.Params.EmitterVelocityVariance
			EmitSpeedBox.T = Vector4(v.Params.EmitterVelocity.x, v.Params.EmitterVelocity.y, v.Params.EmitterVelocity.z, 1)
			local EmitNorm_PosMinMax_SpeedMinMax = Vector4(0, 100000, 0, 100000)
			EmitPosBox = v.Params.EmitPosBox or EmitPosBox
			EmitSpeedBox = v.Params.EmitSpeedBox or EmitSpeedBox
			EmitNorm_PosMinMax_SpeedMinMax = v.Params.EmitNorm_PosMinMax_SpeedMinMax or EmitNorm_PosMinMax_SpeedMinMax
			local streak = Vector4(0)

			if type(v.Params.ParticlesStreak) == "number" then
				streak.w = v.Params.ParticlesStreak
			else
				streak = v.Params.ParticlesStreak
			end

			local pointForce = Vector4()
			local vectorForce_frictionFactor = Vector4()
			local frictionFactor = 0
			vectorForce_frictionFactor.w = frictionFactor
			local particleRotation = Vector4()
			local collisionRestitution = 0
			local collisionDistance = 0

			if v.Params.ParticlesRestitution then
				collisionRestitution = v.Params.ParticlesRestitution
			end

			if v.Params.CollisionDistance then
				collisionDistance = v.Params.CollisionDistance
			end

			if v.Params.OptionalSimulateParams ~= nil and #v.Params.OptionalSimulateParams > 5 then
				pointForce = v.Params.OptionalSimulateParams[1]
				vectorForce_frictionFactor = v.Params.OptionalSimulateParams[2]
				vectorForce_frictionFactor.w = v.Params.OptionalSimulateParams[3]
				particleRotation = v.Params.OptionalSimulateParams[4]
				collisionRestitution = v.Params.OptionalSimulateParams[5]
				collisionDistance = v.Params.OptionalSimulateParams[6]
			end

			_EngineFuncs[290](v.EmitterParams, {
				EmitPosBox,
				EmitSpeedBox,
				EmitNorm_PosMinMax_SpeedMinMax,
				v.Params.ParticlesPerSeconds,
				v.Params.ParticlesLifeSpan,
				v.Params.ParticlesStartSize or 1,
				v.Params.ParticlesEndSize or 1,
				v.Params.ParticlesStartColor,
				v.Params.ParticlesEndColor,
				collisionDistance,
				collisionRestitution,
				v.Params.NearDisapear or 0,
				v.Params.FarDisapear or math.huge,
				streak,
				pointForce,
				vectorForce_frictionFactor,
				particleRotation
			})
		end

		if v.EmitParticles then
			_CScript.S088602365184432216965997023498570398(0, FrameParamsBuffer)
			_CScript.S088602365184432216965997023498570398(1, v.EmitterParams)
			_CScript.S0891183274272391766701500234985703984(0, v.RandomTex)
			_CScript.S016210335211682723924362023498(0, v.Particles, -1)

			v.ParticulesToGenerate = v.ParticulesToGenerate + v.Params.ParticlesPerSeconds * _CScript.S0920048163272665575829650234985703984() / 1000
			local ParticlesPerFrame = math.floor(v.ParticulesToGenerate)

			_CScript.S00761259512179749102132402349857(Vector4(v.Params.MaxParticles / 256), v.EmitShader)

			v.ParticulesToGenerate = v.ParticulesToGenerate - ParticlesPerFrame
			v.SleepCallbackCalled = false
			v.Sleeping = false
			v.SleepingTime = math.max(v.SleepingTime, time + v.Params.ParticlesLifeSpan)
		elseif not v.SleepCallbackCalled and v.SleepingTime <= time then
			v.Sleeping = true
			v.SleepCallbackCalled = true

			if v.OnSleepCallback then
				v.OnSleepCallback()
			end
		end

		if not v.Sleeping then
			_CScript.S088602365184432216965997023498570398(0, FrameParamsBuffer)
			_CScript.S088602365184432216965997023498570398(1, v.EmitterParams)
			_CScript.S0891183274272391766701500234985703984(0, ZBuffer)
			_CScript.S0891183274272391766701500234985703984(1, NormalMap)
			_CScript.S016210335211682723924362023498(0, v.Particles, -1)
			_CScript.S016210335211682723924362023498(1, v.InstanceMatrices, -1)
			_CScript.S016210335211682723924362023498(2, v.FragmentDataBuffer, -1)
			_CScript.S016210335211682723924362023498(3, v.SortBuffer1, -1)
			_CScript.S00761259512179749102132402349857(Vector4(v.Params.MaxParticles / 256), v.SimulateShader)

			if v.Params.IsTransparent and not v.Params.IsAdditive then
				local numParticles = v.Params.MaxParticles
				local numBlocks = numParticles / 512
				local level = 2

				while level <= 512 do
					_EngineFuncs[289](v.SortParams, "iiii", {
						level,
						level,
						512,
						numBlocks
					})
					_CScript.S088602365184432216965997023498570398(0, v.SortParams)
					_CScript.S016210335211682723924362023498(0, v.SortBuffer1, -1)
					_CScript.S00761259512179749102132402349857(Vector4(numBlocks), SortParticlesShader)

					level = level * 2
				end

				while level <= numParticles do
					_EngineFuncs[289](v.SortParams, "iiii", {
						level / 512,
						level % numParticles / 512,
						512,
						numBlocks
					})
					_CScript.S088602365184432216965997023498570398(0, v.SortParams)
					_CScript.S0891183274272391766701500234985703984(0, v.SortBuffer1)
					_CScript.S016210335211682723924362023498(0, v.SortBuffer2, -1)
					_CScript.S00761259512179749102132402349857(Vector4(512, numBlocks) / 16, SortParticlesTransposeShader)
					_CScript.S016210335211682723924362023498(0, v.SortBuffer2, -1)
					_CScript.S00761259512179749102132402349857(Vector4(numParticles / 512), SortParticlesShader)
					_EngineFuncs[289](v.SortParams, "iiii", {
						512,
						level,
						numBlocks,
						512
					})
					_CScript.S088602365184432216965997023498570398(0, v.SortParams)
					_CScript.S0891183274272391766701500234985703984(0, v.SortBuffer2)
					_CScript.S016210335211682723924362023498(0, v.SortBuffer1, -1)
					_CScript.S00761259512179749102132402349857(Vector4(numBlocks, 512) / 16, SortParticlesTransposeShader)
					_CScript.S016210335211682723924362023498(0, v.SortBuffer1, -1)
					_CScript.S00761259512179749102132402349857(Vector4(numParticles / 512), SortParticlesShader)

					level = level * 2
				end

				_CScript.S016210335211682723924362023498(0, v.SortBuffer1, -1)
				_CScript.S016210335211682723924362023498(1, v.InstanceMatrices, -1)
				_CScript.S016210335211682723924362023498(2, v.InstanceMatricesTmp, -1)
				_CScript.S016210335211682723924362023498(3, v.FragmentDataBuffer, -1)
				_CScript.S016210335211682723924362023498(4, v.FragmentDataBufferTmp, -1)
				_CScript.S00761259512179749102132402349857(Vector4(v.Params.MaxParticles / 256), SortParticlesCopyShader)

				v.InstanceMatricesTmp = v.InstanceMatrices
				v.InstanceMatrices = v.InstanceMatricesTmp
				v.FragmentDataBufferTmp = v.FragmentDataBuffer
				v.FragmentDataBuffer = v.FragmentDataBufferTmp
			end
		end
	end

	_CScript.S00811662285112949213103702349857039842()
	_CScript.S0740123054989234860206930234985703(4)
end

function DrawParticles()
	_CScript.S07380971227376869513807302349857039(4, "Particules")
	_CScript.S012700772532371879436125023498570398(1)
	_CScript.S0125110427719419049688350234985703984251(true)

	for i, v in pairs(ParticleSystems) do
		if not v.Sleeping and not v.Params.IsTransparent then
			_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, v.Params.SelfIllumStrength))
			_CScript.S089301670716120038480552023498570398(2, Vector4(v.TxaFrameCount, v.Params.ParticlesLifeSpan / (v.Params.TxaDuration or v.Params.ParticlesLifeSpan), 0, 0))
			_CScript.S0891183274272391766701500234985703984(3, v.InstanceMatrices)
			_CScript.S0891183274272391766701500234985703984(3, v.FragmentDataBuffer)
			_CScript.S0847149635078849574642820234985703984251(v.Model, Shader_Opaque_Particle, v.InstanceMatrices, v.Params.MaxParticles)
		end
	end

	_CScript.S012700772532371879436125023498570398(0)
	_CScript.S0125110427719419049688350234985703984251(false)
	_CScript.S0740123054989234860206930234985703(4)
end

TONEMAPPING = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\TONE_MAPPING.LUA")

function DrawParticlesTransp(ZRENDER, DynamicOO)
	_CScript.S07380971227376869513807302349857039(4, "Particules")
	_CScript.S012700772532371879436125023498570398(1)
	_CScript.S0125110427719419049688350234985703984251(true)
	_CScript.S0206177247218623581130830234985703984251463252784()

	local FRAMBUFSIZEG = _CScript.S01100492263521379739287002349857039842()
	local V2 = Vector4(1 / FRAMBUFSIZEG.x, 1 / FRAMBUFSIZEG.y) * 1 / DynamicOO
	local TMF = TONEMAP_GetStat() or 1

	if TMF == 0 then
		TMF = 0.0001
	end

	local OoTMF = 1 / TMF

	for i, v in pairs(ParticleSystems) do
		if not v.Sleeping and v.Params.IsTransparent then
			_CScript.S089301670716120038480552023498570398(0, Vector4((v.Params.GLOBAL_ToneMappingFactor or OoTMF) * TMF, v.Params.NearDisapear or 0.01, v.Params.ToneMappingFactor or 0, v.Params.SelfIllumStrength))
			_CScript.S089301670716120038480552023498570398(1, V2)
			_CScript.S089301670716120038480552023498570398(2, Vector4(v.TxaFrameCount, v.Params.ParticlesLifeSpan / (v.Params.TxaDuration or v.Params.ParticlesLifeSpan), 0, 0))
			_CScript.S0891183274272391766701500234985703984(3, v.FragmentDataBuffer)
			_CScript.S0891183274272391766701500234985703984(4, ZRENDER)
			_CScript.S0847149635078849574642820234985703984251(v.Model, Shader_Tansp_Particle, v.InstanceMatrices, v.Params.MaxParticles)
		end
	end

	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S012700772532371879436125023498570398(0)
	_CScript.S0125110427719419049688350234985703984251(false)
	_CScript.S0740123054989234860206930234985703(4)
end

function End()
	for i, v in ipairs(ParticleSystems) do
		DestroyResources(v)
	end
end
