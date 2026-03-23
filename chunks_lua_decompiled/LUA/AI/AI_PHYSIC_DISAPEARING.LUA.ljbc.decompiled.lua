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

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")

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

local Timer, VisualTransform = nil
local Scale = 1
local PARTICLES = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\PARTICLES.LUA")

function PreloadAI(object)
	if not object.NoParticule then
		ParticleTxa = MEDIA_Preload(".\\DATA\\Assets\\FX\\TXAPhilippe\\GR_SmokeOpti.txa")
		ParticuleSystem = {
			GLOBAL_ToneMappingFactor = 30,
			ParticlesStreak = 0.75,
			IsTransparent = true,
			ParticlesPerSeconds = 10,
			EmitterPositionVariance = 1,
			ParticlesLifeSpan = 1000,
			SelfIllumStrength = 0,
			MaxParticles = 6,
			EmitterVelocityVariance = 0.5,
			ParticlesEndSize = 100,
			ParticlesStartSize = 50,
			Name = _CScript.S03770792633994897650922102349857039842514() .. ":particles",
			EmitterPosition = Vector4(0),
			EmitterVelocity = Vector4(),
			ParticlesStartColor = Vector4(1, 1, 1, 1) * 0.1,
			ParticlesEndColor = Vector4(0),
			OptionalSimulateParams = GenerateOptionalParticleSimulateParams(Vector4(), Vector4(), 10, Vector4(0, 0, 0, 10), 1, 10),
			OptionalSimulateFunctions = GenerateOptionalParticleSimulateFunctions(false, false, true, false, false),
			Visual = ParticleTxa
		}

		_EngineFuncs[359](PARTICLES, "PreloadParticleSystem", ParticuleSystem)
	end

	return MediasToPreload
end

function InitAI(object)
	this = object

	InitMotion()
	_FFILocalFuncs[75](this.MotionID, 1073741824)
	_EngineFuncs[180](this.MotionID, true)
	InitNetwork()

	if this.ImpulseAtStr then
		_CScript.S04781077799248861478060102349857039842514632527848199495731215465(this.MotionID, this.ImpulseAtStr * this.Mass, this.ImpulseAtPos)
	end

	if this.ImpulseLinearStr then
		_CScript.S047612984649855711111966023498570398425146325(this.MotionID, this.ImpulseLinearStr * this.Mass)
	end

	VisualTransform = _FFILocalFuncs[69](this.MotionID)
	this.TimeBeforeFading = this.TimeBeforeFading or 3
	this.TimeFading = this.TimeFading or 0.5

	SetState("Fade", "WaitBeforeFading")

	if not this.NoParticule then
		ParticuleSystem.ParticlesLifeSpan = 1.5 * this.TimeFading * 1000
		ParticuleSystem.Id = _EngineFuncs[359](PARTICLES, "CreateParticleSystem", ParticuleSystem)
	end

	OnLuaEnd(function ()
		_EngineFuncs[356](PARTICLES, "DestroyParticleSystem", ParticuleSystem.Id)
	end)

	if _CScript.S0427097092706268675145110234985703984251(this.LScene) then
		local mat = nil

		if this.Lmat and this.LScene and this.LObj then
			mat = this.Lmat * _EngineFuncs[285](this.LScene, this.LObj)
			mat = _FFILocalFuncs[150](mat)
		end

		DisplayAtMatrixWithVelocity(mat, this.InitalLinearVelocity, this.InitalAngularVelocity)
	else
		SetState("Fade", "Invisible")
	end

	_EngineFuncs[377](100, "UpdateAI")
end

function UpdateAI()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) == false then
		DeadReconing()
	end

	StateUpdate.Fade()
	ImpactAnalysis()
end

function WaitBeforeFadingEnter()
	Timer = this.TimeBeforeFading
end

function WaitBeforeFadingUpdate()
	Timer = Timer - _CScript.S0920048163272665575829650234985703984() / 1000

	if Timer <= 0 then
		SetState("Fade", "Fading")
	end
end

function FadingEnter()
	if not this.NoSound then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_Ammunition_AirExplo")
	end

	Timer = this.TimeFading

	if not this.NoParticule then
		ParticuleSystem.EmitterPosition = _FFILocalFuncs[78](this.MotionID).T

		_EngineFuncs[356](PARTICLES, "UpdateParticleSystem", ParticuleSystem.Id, ParticuleSystem)
		_EngineFuncs[356](PARTICLES, "StartParticleSystem", ParticuleSystem.Id)
	end
end

function FadingUpdate()
	Timer = Timer - _CScript.S0920048163272665575829650234985703984() / 1000
	local factor = math.min(1, 1 - Timer / this.TimeFading)
	Scale = _CScript.S026414473385570074520150023498(Scale, 0, factor)

	_CScript.S061217402718069490757081023498570398425146325(this.MotionID, VisualTransform * Scale)

	if not this.NoParticule then
		ParticuleSystem.EmitterPosition = _FFILocalFuncs[78](this.MotionID).T

		_EngineFuncs[356](PARTICLES, "UpdateParticleSystem", ParticuleSystem.Id, ParticuleSystem)
	end

	if Timer <= 0 then
		SetState("Fade", "Invisible")
	end
end

function FadingExit()
	if not this.NoParticule then
		_EngineFuncs[356](PARTICLES, "StopParticleSystem", ParticuleSystem.Id)
	end

	_CScript.S061217402718069490757081023498570398425146325(this.MotionID, VisualTransform)

	Scale = 1
end

function InvisibleEnter()
	_FFILocalFuncs[103](this.SceneMediaIndex, this.Object, true)
	_EngineFuncs[212](this.MotionID, false)
	_EngineFuncs[359](this.World, "WORLD_AI_RegisterDestroy", this.SceneId)
end

function InvisibleUpdate()
	return
end

function InvisibleExit()
	_FFILocalFuncs[103](this.SceneMediaIndex, this.Object, false)
	_EngineFuncs[212](this.MotionID, true)
end

function Hide()
	SetState("Fade", "Invisible")
end

function Display()
	SetState("Fade", "WaitBeforeFading")
end

function DisplayAtMatrix(matrix)
	Display()

	if matrix then
		_CScript.S060516042476841237119268023498570398(this.MotionID, matrix)
	end
end

function DisplayAtMatrixWithVelocity(matrix, linearVelocity, angularVelocity)
	DisplayAtMatrix(matrix)

	if linearVelocity then
		_CScript.S06021366987231127570825502349857039842514632(this.MotionID, linearVelocity)
	end

	if angularVelocity then
		_CScript.S058202966575216521117465023498570398425146325(this.MotionID, angularVelocity)
	end
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end
