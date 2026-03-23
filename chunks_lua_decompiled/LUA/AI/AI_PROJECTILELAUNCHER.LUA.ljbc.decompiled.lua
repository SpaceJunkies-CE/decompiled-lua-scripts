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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_FARPULSE.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_SCREEN.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")
dofile(".\\LUA\\AI\\LIB_TRAIL.LUA")
dofile(".\\LUA\\AI\\LIB_VISOR.LUA")

local Box_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 LDir = normalize(Param1.xyz); \t\tfloat3 HDir = normalize(Param2.xyz); \t\tfloat3 WDir = cross(HDir, LDir); \t\tfloat L = Param2.x * 0.5; \t\tfloat H = Param2.y * 0.5; \t\tfloat W = Param2.z * 0.5;  \t\tp.Position = Position.xyz + LDir * NormalizedRandValues2.x * length(Param1.xyz) + HDir * NormalizedRandValues2.y * length(Param2.xyz) + WDir * NormalizedRandValues2.z * length(Param3.xyz); \t\tp.Velocity = (Speed + SpeedVariance * p.RandomSeed) * NormalizedRandValues1;  \t\treturn true; \t} "

function BoxInitFunction(EmissionDesc)
	EmissionDesc.Length = EmissionDesc.Length or Vector4(100, 0, 0, 0)
	EmissionDesc.Height = EmissionDesc.Height or Vector4(0, 100, 0, 0)
	EmissionDesc.Width = EmissionDesc.Width or Vector4(0, 0, 100, 0)
	EmissionDesc.ShaderFunction = Box_EmissionShaderFunction
end

function BoxUpdateFunction(EmissionDesc)
	EmissionDesc.Param1 = EmissionDesc.Length
	EmissionDesc.Param2 = EmissionDesc.Height
	EmissionDesc.Param3 = EmissionDesc.Width
end

local BoxSurface_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 LDir = Param1.xyz; \t\tfloat3 HDir = Param2.xyz; \t\tfloat3 WDir = Param3.xyz;  \t\tfloat p1 = Param1.w; \t\tfloat p2 = Param2.w; \t\tfloat P = abs(NormalizedRandValues1.x);  \t\tfloat faceIsLW = step(p1, P); \t\tfloat faceIsHW = step(p2, P);  \t\tfloat3 dir1 = 0; \t\tfloat3 dir2 = 0; \t\tfloat3 dir3 = 0; \t\tif (faceIsHW) \t\t{ \t\t\tdir1 = HDir; \t\t\tdir2 = WDir; \t\t\tdir3 = LDir; \t\t} \t\telse if (faceIsLW) \t\t{ \t\t\tdir1 = LDir; \t\t\tdir2 = WDir; \t\t\tdir3 = HDir; \t\t} \t\telse \t\t{ \t\t\tdir1 = LDir; \t\t\tdir2 = HDir; \t\t\tdir3 = WDir; \t\t}  \t\tfloat3 boxPos = NormalizedRandValues1.y * dir1 + NormalizedRandValues1.z * dir2 + (2 * step(0, NormalizedRandValues1.x) - 1) * dir3;  \t\tp.Position = Position.xyz + boxPos; \t\tp.Velocity = (Speed + SpeedVariance * p.RandomSeed) * NormalizedRandValues2;  \t\treturn true; \t} "

function BoxSurfaceInitFunction(EmissionDesc)
	EmissionDesc.Length = EmissionDesc.Length or Vector4(100, 0, 0, 0)
	EmissionDesc.Height = EmissionDesc.Height or Vector4(0, 100, 0, 0)
	EmissionDesc.Width = EmissionDesc.Width or Vector4(0, 0, 100, 0)
	EmissionDesc.ShaderFunction = BoxSurface_EmissionShaderFunction
end

function BoxSurfaceUpdateFunction(EmissionDesc)
	EmissionDesc.Param1 = EmissionDesc.Length
	EmissionDesc.Param2 = EmissionDesc.Height
	EmissionDesc.Param3 = EmissionDesc.Width
	local LengthN = EmissionDesc.Length:Norm()
	local HeightN = EmissionDesc.Height:Norm()
	local WidthN = EmissionDesc.Width:Norm()
	local area1 = LengthN * HeightN
	local area2 = LengthN * WidthN
	local area3 = HeightN * WidthN
	local sum = area1 + area2 + area3
	area1 = area1 / sum
	area2 = area2 / sum
	area3 = area3 / sum
	EmissionDesc.Param1.w = area1
	EmissionDesc.Param2.w = area1 + area2
end

local Omni_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 position = Position.xyz; \t\tfloat velocity = Speed; \t\tfloat velocityVariance = SpeedVariance; \t\tfloat initRadius = Param2.z; \t\tfloat initRadiusVariance = Param2.w; \t\tfloat velocityVarianceAnyDir = Param2.y; \t\tinitRadius = initRadius + NormalizedRandValues2.y * initRadiusVariance;  \t\tfloat3 velocityDir = normalize(NormalizedRandValues1); \t\tfloat deltaVelocity = velocityVariance * NormalizedRandValues2.x; \t\tfloat velocityNorm = velocity + deltaVelocity;  \t\tp.Position = position + initRadius * velocityDir; \t\tp.Velocity = velocityNorm * velocityDir + NormalizedRandValues2 * velocityVarianceAnyDir;  \t\tfloat3 radialVector = velocityDir; \t\tfloat3 normalizedRandom = normalize(NormalizedRandValues2); \t\tfloat3 dir1 = cross(radialVector, normalizedRandom); \t\tfloat speedRadial = Param2.x; \t\tfloat3 radialSpeed = speedRadial * normalize(dir1); \t    p.Velocity += radialSpeed;  \t    p.Velocity += Param1.xyz;  \t\treturn true; \t} "

function OmniInitFunction(EmissionDesc)
	EmissionDesc.InitRadius = EmissionDesc.InitRadius or 0
	EmissionDesc.InitRadiusVariance = EmissionDesc.InitRadiusVariance or 0
	EmissionDesc.SpeedVarianceAnyDir = EmissionDesc.SpeedVarianceAnyDir or 0
	EmissionDesc.SpeedRadial = EmissionDesc.SpeedRadial or 0
	EmissionDesc.SpeedOffset = EmissionDesc.SpeedOffset or Vector4()
	EmissionDesc.ShaderFunction = Omni_EmissionShaderFunction
end

function OmniUpdateFunction(EmissionDesc)
	EmissionDesc.Param1 = EmissionDesc.SpeedOffset
	EmissionDesc.Param2 = Vector4(EmissionDesc.SpeedRadial, EmissionDesc.SpeedVarianceAnyDir, EmissionDesc.InitRadius, EmissionDesc.InitRadiusVariance)
end

local Triangle_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 pos = Position.xyz; \t\tfloat3 dir = Direction.xyz; \t\tfloat3 dir2 = Direction2.xyz; \t\tfloat3 dir3 = Param2.xyz; \t\tfloat vel = Speed; \t\tfloat velVar = SpeedVariance; \t\tfloat edge1 = Param1.x; \t\tfloat edge2 = Param1.y;   \t\tfloat a1 = pow(abs(NormalizedRandValues1.x), 0.9); \t\tfloat a2 = (1 - a1) * abs(NormalizedRandValues1.y); \t\ta2 = pow(a2, max(0.6, a1)); \t\tfloat3 P = pos + edge1 * a1 * dir2 + edge2 * a2 * dir3;  \t\tfloat3 v = (vel + velVar) * dir;  \t\tp.Position = P; \t\tp.Velocity = v;  \t\treturn true; \t} "

function TriangleInitFunction(EmissionDesc)
	EmissionDesc.Edge1 = EmissionDesc.Edge1 or 100
	EmissionDesc.Edge2 = EmissionDesc.Edge2 or 100
	EmissionDesc.Angle = EmissionDesc.Angle or 60
	EmissionDesc.ShaderFunction = Triangle_EmissionShaderFunction
end

function TriangleUpdateFunction(EmissionDesc)
	local axisAngle = EmissionDesc.Direction * math.rad(EmissionDesc.Angle)
	local mat = _FFILocalFuncs[125](axisAngle)
	local dir3 = mat * EmissionDesc.Direction2
	EmissionDesc.Param1 = Vector4(EmissionDesc.Edge1, EmissionDesc.Edge2, EmissionDesc.Angle, 0)
	EmissionDesc.Param2 = dir3
end

local Cylinder_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 position = Position.xyz; \t\tfloat3 direction = Direction.xyz; \t\tfloat velocity = Speed; \t\tfloat velocityVariance = SpeedVariance; \t\tfloat deltaVelocity = velocityVariance * NormalizedRandValues2.x; \t\tfloat velocityNorm = abs(velocity + deltaVelocity);  \t\tfloat exponent = Param2.w; \t\tfloat maxRadius = Param2.z; \t\tfloat radius = maxRadius;/*abs(maxRadius * pow(abs(NormalizedRandValues2.y), exponent));*/  \t\tfloat exponentHeight = Param2.x; \t\tfloat maxHeight = Param2.y; \t\tfloat height = sign(NormalizedRandValues1.y) * abs(maxHeight * pow(abs(NormalizedRandValues1.y), 1 - exponentHeight));  \t\t/* construct orthonormal base using dir */ \t\tfloat3 v = normalize(direction + float3(0.1, 0.1, 0.1)); \t\tfloat3 ortho1 = normalize(cross(direction, v)); \t\tfloat3 ortho2 = normalize(cross(direction, ortho1)); \t\tfloat angle = NormalizedRandValues2.z * 2 * 3.1416; \t\tfloat3 dirCircle = cos(angle) * ortho1 + sin(angle) * ortho2;  \t\tp.Position = position + radius * dirCircle + height * direction;  \t\tfloat internalSpeedNorm = Param3.x; \t\tfloat3 internalDir = normalize(position - p.Position); \t\tfloat3 internalSpeed = internalSpeedNorm * internalDir;  \t\tfloat radialSpeedNorm = Param3.y; \t\tfloat3 radialDir = cross(internalDir, direction); \t\tfloat3 radialSpeed = radialSpeedNorm * radialDir;  \t\tp.Velocity = velocityNorm * direction + internalSpeed + radialSpeed;  \t\treturn true; \t} "

function CylinderInitFunction(EmissionDesc)
	EmissionDesc.Radius = EmissionDesc.Radius or 100
	EmissionDesc.RadiusExponent = EmissionDesc.RadiusExponent or 1
	EmissionDesc.HeightExponent = EmissionDesc.HeightExponent or 1
	EmissionDesc.Height = EmissionDesc.Height or 100
	EmissionDesc.Exponent = EmissionDesc.Exponent or 1
	EmissionDesc.InternalSpeed = EmissionDesc.InternalSpeed or 0
	EmissionDesc.RadialSpeed = EmissionDesc.RadialSpeed or 0
	EmissionDesc.ShaderFunction = Cylinder_EmissionShaderFunction
end

function CylinderUpdateFunction(EmissionDesc)
	EmissionDesc.Param2 = Vector4(EmissionDesc.HeightExponent, EmissionDesc.Height, EmissionDesc.Radius, EmissionDesc.RadiusExponent)
	EmissionDesc.Param3 = Vector4(EmissionDesc.InternalSpeed, EmissionDesc.RadialSpeed, 0, 0)
end

local Circle_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 position = Position.xyz; \t\tfloat3 direction = Direction.xyz; \t\tfloat velocity = Speed; \t\tfloat velocityVariance = SpeedVariance; \t\tfloat deltaVelocity = velocityVariance * NormalizedRandValues2.x; \t\tfloat velocityNorm = abs(velocity + deltaVelocity);  \t\tfloat exponent = Param2.w; \t\tfloat maxRadius = Param2.z; \t\tfloat radius = abs(maxRadius * pow(NormalizedRandValues2.y, exponent)); \t\tradius = abs(maxRadius * pow(abs(NormalizedRandValues2.y), exponent));  \t\t/* construct orthonormal base using dir */ \t\tfloat3 v = normalize(direction + float3(0.1, 0.1, 0.1)); \t\tfloat3 ortho1 = cross(direction, v); \t\tfloat3 ortho2 = cross(direction, ortho1); \t\tfloat angle = NormalizedRandValues2.z * 2 * 3.1416; \t\tfloat3 dirCircle = cos(angle) * ortho1 + sin(angle) * ortho2;  \t\tp.Position = position + radius * dirCircle; \t\tp.Velocity = velocityNorm * direction;  \t\treturn true; \t} "

function CircleInitFunction(EmissionDesc)
	EmissionDesc.Radius = EmissionDesc.Radius or 100
	EmissionDesc.Exponent = EmissionDesc.Exponent or 1
	EmissionDesc.ShaderFunction = Circle_EmissionShaderFunction
end

function CircleUpdateFunction(EmissionDesc)
	EmissionDesc.Param2 = Vector4(0, 0, EmissionDesc.Radius, EmissionDesc.Exponent)
end

local Vector_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 position = Position.xyz; \t\tfloat3 direction = Direction.xyz; \t\tfloat velocity = Speed; \t\tfloat velocityVariance = SpeedVariance; \t\tfloat deltaVelocity = velocityVariance * NormalizedRandValues2.x; \t\tfloat velocityNorm = velocity + deltaVelocity;  \t\tp.Velocity = velocityNorm * direction; \t\tp.Position = position;  \t\treturn true; \t} "

function VectorInitFunction(EmissionDesc)
	EmissionDesc.ShaderFunction = Vector_EmissionShaderFunction
end

function VectorUpdateFunction(EmissionDesc)
	return
end

local Conical_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 position = Position.xyz; \t\tfloat velocity = Speed; \t\tfloat velocityVariance = SpeedVariance; \t\tfloat3 direction = Direction.xyz;  \t\tfloat deltaVelocity = velocityVariance * NormalizedRandValues2.x; \t\tfloat velocityNorm = velocity + deltaVelocity;  \t\t/* construct orthonormal base using cone dir as Z */ \t\tfloat3 v = normalize(direction + float3(0.1, 0.1, 0.1)); \t\tfloat3 ortho1 = cross(direction, v); \t\tfloat3 ortho2 = cross(direction, ortho1);  \t\t/* generate random velocity vector */ \t\tfloat apertureSin = Param1.x; \t\tfloat apertureCos = Param1.y; \t\tfloat3 randomBase = NormalizedRandValues2.y * ortho1 + NormalizedRandValues2.z * ortho2; \t\trandomBase = normalize(randomBase) * apertureSin; \t\tfloat exponent = Param2.w; \t\trandomBase = pow(abs(NormalizedRandValues1.x), exponent) * randomBase; \t\trandomBase = randomBase + apertureCos * direction; \t\tfloat3 velocityDir = normalize(randomBase);  \t\tp.Velocity = velocityNorm * velocityDir; \t\tfloat initDistance = Param2.z; \t\tp.Position = position + velocityDir * initDistance;  \t\treturn true; \t} "

function ConicalInitFunction(EmissionDesc)
	EmissionDesc.Aperture = EmissionDesc.Aperture or 40
	EmissionDesc.Exponent = EmissionDesc.Exponent or 1
	EmissionDesc.Distance = EmissionDesc.Distance or 0
	EmissionDesc.ShaderFunction = Conical_EmissionShaderFunction
end

function ConicalUpdateFunction(EmissionDesc)
	local apertureRadians = math.rad(EmissionDesc.Aperture)
	local apertureSin = math.sin(apertureRadians)
	local apertureCos = math.cos(apertureRadians)
	EmissionDesc.Param1 = Vector4(apertureSin, apertureCos, 0, 0)
	EmissionDesc.Param2 = Vector4(0, 0, EmissionDesc.Distance, EmissionDesc.Exponent)
end

local Buffer_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tint bufferSize = Param1.x; \t\tint idx = (ParticleID % bufferSize) * 3; \t\tfloat3 normal = normalize(Buffer_PosNormalSpeed[idx + 1].xyz); \t\tp.Position = Buffer_PosNormalSpeed[idx] + normal * 15; \t\t/*float3 incident = Buffer_PosNormalSpeed[idx + 2].xyz;*/ \t\tfloat3 initSpeed = Buffer_PosNormalSpeed[idx + 2].xyz; \t\tfloat deltaSpeed = SpeedVariance * NormalizedRandValues2.x; \t\tfloat speed = Speed + deltaSpeed; \t\t/*float3 dir = reflect(incident, normal);*/ \t\tp.Velocity = normal * speed + initSpeed; \t\tfloat distPos = length(Position - p.Position); \t\tfloat distFactor = max(0.3, log(distPos * 0.01 * 0.6)); \t\tp.Color *= distFactor; \t\tdistFactor = max(0.6, 0.6 * log(distPos * 0.01 * 0.6)); \t\t/*p.Size *= 1.5;*/  \t\treturn true; \t} "
local Buffer_AdditionalShaderCBuffer_Start = " \tcbuffer Buffer_AdditionalCBuffer : register(b3) { float4 Buffer_PosNormalSpeed[ "

function BufferPreloadFunction(System, EmissionDesc)
	local name = "BufferEmitter_" .. System.GlobalDesc.Name
	local size = EmissionDesc.BufferSize * 16 * 3
	System.Buffers.AdditionalBuffer = _CScript.S04260337395015127791801002349857(string.format("%sAdditionalParams[W:%d H:1 B:0 U:4].VOID", name, size))
	EmissionDesc.BufferSize = EmissionDesc.BufferSize or 1
	local bufSize = EmissionDesc.BufferSize * 3
	EmissionDesc.AdditionalShaderCBuffer = Buffer_AdditionalShaderCBuffer_Start .. bufSize .. "]; };\n"
end

function BufferInitFunction(EmissionDesc)
	EmissionDesc.ShaderFunction = Buffer_EmissionShaderFunction

	if not EmissionDesc.BufferValues then
		EmissionDesc.BufferValues = {}
		local c = EmissionDesc.BufferSize

		for i = 1, c do
			table.insert(EmissionDesc.BufferValues, Vector4(0, 0, 0, 1))
			table.insert(EmissionDesc.BufferValues, Vector4(0, 0, 1, 0))
			table.insert(EmissionDesc.BufferValues, Vector4(0, 0, 0, 0))
		end
	end
end

function BufferUpdateFunction(EmissionDesc, Buffers)
	_FFILocalFuncs[107](Buffers.AdditionalBuffer, EmissionDesc.BufferValues)
	_CScript.S088602365184432216965997023498570398(3, Buffers.AdditionalBuffer)

	EmissionDesc.Param1 = Vector4(EmissionDesc.BufferSize)
end

local Segment_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat relPos = float(ParticleID - Range.x) / float(Range.y);  \t\tfloat3 position = lerp(Param1.xyz, Param2.xyz, relPos);  \t\tp.Position = position; \t\tp.Velocity = float3(0,0,0);  \t\treturn true; \t} "

function SegmentInitFunction(EmissionDesc)
	EmissionDesc.StartPoint = EmissionDesc.StartPoint or Vector4(0, 0, 0, 1)
	EmissionDesc.EndPoint = EmissionDesc.EndPoint or Vector4(0, 0, 0, 1)
	EmissionDesc.ShaderFunction = Segment_EmissionShaderFunction
end

function SegmentUpdateFunction(EmissionDesc)
	EmissionDesc.Param1 = EmissionDesc.StartPoint
	EmissionDesc.Param2 = EmissionDesc.EndPoint
end

local function IsSingletonSimulationModule(ModuleType)
	if ModuleType == 7 then
		return false
	end

	return true
end

local GlobalColorMult_SimulationShaderFunction = " \tvoid GlobalColorMult(inout SimuGlobalParam globalParam) \t{ \t\tglobalParam.SimuColor *= GlobalColorMultValue; \t} "

function GlobalColorMult_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Value = ModuleDesc.Value or Vector4(1, 1, 1, 1)
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. GlobalColorMult_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "GlobalColorMult(globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 GlobalColorMultValue;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, ModuleDesc.Value)
end

function GlobalColorMult_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Value then
		SimulationParams[StartSlot] = ModuleDesc.Value
	end
end

local SetPositions_SimulationShaderFunction = " \tvoid SetPositions(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 colorRight = lerp(ColorMid, ColorEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 colorLeft = lerp(ColorStart, ColorMid, ParticleTimeRatio * 2); \t\tp.Color = colorRight * right + colorLeft * left; \t} "

function SetPositions_Init(ModuleDesc, SimulationInit, SimulationParams)
	BufferPos = ModuleDesc.BufferPos or {}
	ModuleDesc.End = ModuleDesc.End or Vector4(1, 1, 1, 1)
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5

	if ModuleDesc.PostModule then
		SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. PostColorLinear_SimulationShaderFunction
		SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "SetPositions(p, particleTimeRatio);"
	end

	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 ColorStart; float4 ColorMid; float4 ColorEnd;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 48

	table.insert(SimulationParams, ModuleDesc.Start)
	table.insert(SimulationParams, ModuleDesc.Mid)
	table.insert(SimulationParams, ModuleDesc.End)
end

function SetPositions_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot] = ModuleDesc.Start
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot + 2] = ModuleDesc.End
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot + 1] = ModuleDesc.Mid
	else
		SimulationParams[StartSlot + 1] = (SimulationParams[StartSlot] + SimulationParams[StartSlot + 2]) * 0.5
	end
end

local ColorLinear_SimulationShaderFunction = " \tvoid ColorLinear(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 colorRight = lerp(ColorMid, ColorEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 colorLeft = lerp(ColorStart, ColorMid, ParticleTimeRatio * 2); \t\tp.Color = colorRight * right + colorLeft * left; \t} "
local PostColorLinear_SimulationShaderFunction = " \tvoid PostColorLinear(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 colorRight = lerp(ColorMid, ColorEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 colorLeft = lerp(ColorStart, ColorMid, ParticleTimeRatio * 2); \t\tp.Color *= colorRight * right + colorLeft * left; \t} "

function ColorLinear_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or Vector4(1, 1, 1, 1)
	ModuleDesc.End = ModuleDesc.End or Vector4(1, 1, 1, 1)
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5

	if ModuleDesc.PostModule then
		SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. PostColorLinear_SimulationShaderFunction
		SimulationInit.ShaderFunctionMainPost = SimulationInit.ShaderFunctionMainPost .. "PostColorLinear(p, particleTimeRatio);"
	else
		SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. ColorLinear_SimulationShaderFunction
		SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ColorLinear(p, particleTimeRatio);"
	end

	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 ColorStart; float4 ColorMid; float4 ColorEnd;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 48

	table.insert(SimulationParams, ModuleDesc.Start)
	table.insert(SimulationParams, ModuleDesc.Mid)
	table.insert(SimulationParams, ModuleDesc.End)
end

function ColorLinear_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot] = ModuleDesc.Start
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot + 2] = ModuleDesc.End
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot + 1] = ModuleDesc.Mid
	else
		SimulationParams[StartSlot + 1] = (SimulationParams[StartSlot] + SimulationParams[StartSlot + 2]) * 0.5
	end
end

local Fade_SimulationShaderFunction = " \tvoid FadeInOut(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat timeFromBegin = p.Lifetime - p.Age; \t\tfloat timeFromEnd = p.Age; \t\tfloat fade = 1; \t\tfloat fadeAngle = FadeAxis.w; \t\tfloat3 axis = normalize(FadeAxis.xyz); \t\tfloat3 pos2particle = normalize(p.Position - FadePos.xyz); \t\tfloat currentAngle = acos(dot(axis, pos2particle)); \t\tfloat diff = fadeAngle - currentAngle; \t\tif (timeFromBegin < FadeInTime) \t\t{ \t\t\tfade = min(fade, timeFromBegin / FadeInTime); \t\t} \t\tif (timeFromEnd < FadeOutTime) \t\t{ \t\t\tfade = min(fade, timeFromEnd / FadeOutTime); \t\t} \t\tif (currentAngle < fadeAngle) \t\t{ \t\t\tfade *= pow(currentAngle/fadeAngle, 3); \t\t} \t\tp.Color.w *= fade; \t} "

function Fade_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.FadeInTime = ModuleDesc.FadeInTime or 0
	ModuleDesc.FadeOutTime = ModuleDesc.FadeOutTime or 0
	ModuleDesc.FadeAxis = ModuleDesc.FadeAxis or Vector4()
	ModuleDesc.FadePos = ModuleDesc.FadePos or Vector4()
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. Fade_SimulationShaderFunction
	SimulationInit.ShaderFunctionMainPost = SimulationInit.ShaderFunctionMainPost .. "FadeInOut(p, particleTimeRatio);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float FadeInTime; float FadeOutTime; float2 FadePadding; float4 FadeAxis; float4 FadePos;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 48

	table.insert(SimulationParams, Vector4(ModuleDesc.FadeInTime, ModuleDesc.FadeOutTime, 0, 0))
	table.insert(SimulationParams, ModuleDesc.FadeAxis)
	table.insert(SimulationParams, ModuleDesc.FadePos)
end

function Fade_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.FadeInTime then
		SimulationParams[StartSlot].x = ModuleDesc.FadeInTime
	end

	if ModuleDesc.FadeOutTime then
		SimulationParams[StartSlot].y = ModuleDesc.FadeOutTime
	end

	if ModuleDesc.FadeAxis then
		SimulationParams[StartSlot + 1] = ModuleDesc.FadeAxis
	end

	if ModuleDesc.FadePos then
		SimulationParams[StartSlot + 2] = ModuleDesc.FadePos
	end
end

local ColorMultiplier_SimulationShaderFunction = " \tvoid ColorMultiplier(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 colorMultiplierRight = lerp(ColorMultiplierMid, ColorMultiplierEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 colorMultiplierLeft = lerp(ColorMultiplierStart, ColorMultiplierMid, ParticleTimeRatio * 2); \t\tp.Color *= (colorMultiplierRight * right + colorMultiplierLeft * left); \t} "

function ColorMultiplier_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or Vector4(1, 1, 1, 1)
	ModuleDesc.End = ModuleDesc.End or Vector4(1, 1, 1, 1)
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. ColorMultiplier_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ColorMultiplier(p, particleTimeRatio);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 ColorMultiplierStart; float4 ColorMultiplierMid; float4 ColorMultiplierEnd;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 48

	table.insert(SimulationParams, ModuleDesc.Start)
	table.insert(SimulationParams, ModuleDesc.Mid)
	table.insert(SimulationParams, ModuleDesc.End)
end

function ColorMultiplier_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot] = ModuleDesc.Start
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot + 1] = ModuleDesc.Mid
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot + 2] = ModuleDesc.End
	end
end

local MaxDistanceTraveled_SimulationShaderFunction = " \tvoid CheckMaxDistanceTraveled(inout Particle p, float ParticleTimeRatio) \t{ \t\tif (p.DistanceTraveled < 0) \t\t\tp.Age = -1.0; \t} "

function MaxDistanceTraveled_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.MaxDistance = ModuleDesc.MaxDistance or 1000000
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. MaxDistanceTraveled_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "CheckMaxDistanceTraveled(p, particleTimeRatio);"
end

function MaxDistanceTraveled_Update(ModuleDesc, SimulationParams, StartSlot)
	return
end

local TrueColorMultiplier_SimulationShaderFunction = " \tvoid ColorMultiplier(inout Particle p, float ParticleTimeRatio, inout SimuGlobalParam globalParam) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 colorMultiplierRight = lerp(ColorMultiplierMid, ColorMultiplierEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 colorMultiplierLeft = lerp(ColorMultiplierStart, ColorMultiplierMid, ParticleTimeRatio * 2); \t\tglobalParam.SimuColor = (colorMultiplierRight * right + colorMultiplierLeft * left); \t} "

function TrueColorMultiplier_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or Vector4(1, 1, 1, 1)
	ModuleDesc.End = ModuleDesc.End or Vector4(1, 1, 1, 1)
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. TrueColorMultiplier_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ColorMultiplier(p, particleTimeRatio, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 ColorMultiplierStart; float4 ColorMultiplierMid; float4 ColorMultiplierEnd;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 48

	table.insert(SimulationParams, ModuleDesc.Start)
	table.insert(SimulationParams, ModuleDesc.Mid)
	table.insert(SimulationParams, ModuleDesc.End)
end

function TrueColorMultiplier_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot] = ModuleDesc.Start
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot + 1] = ModuleDesc.Mid
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot + 2] = ModuleDesc.End
	end
end

local ConstraintSphere_SimulationShaderFunction = " \tvoid ConstraintSphere(inout Particle p, float ParticleTimeRatio, inout SimuGlobalParam globalParam) \t{ \t\tfloat dist = length(p.Position.xyz - SphereCenter.xyz); \t\tfloat alpha = saturate(dist * Fade.x + Fade.y); \t\tglobalParam.SimuColor.w *= alpha; \t\tif (alpha == 0) \t\t{ \t\t\tp.Age = -1; \t\t} \t} "

function ConstraintSphere_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.SphereCenter = ModuleDesc.SphereCenter or Vector4(0, 0, 0, 1)
	ModuleDesc.DistBeginFade = ModuleDesc.DistBeginFade or 100
	ModuleDesc.DistEndFade = ModuleDesc.DistEndFade or 200
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. ConstraintSphere_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ConstraintSphere(p, particleTimeRatio, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 SphereCenter; float4 Fade;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 32

	table.insert(SimulationParams, ModuleDesc.SphereCenter)

	local a = -1 / (ModuleDesc.DistEndFade - ModuleDesc.DistBeginFade)
	local b = ModuleDesc.DistEndFade / (ModuleDesc.DistEndFade - ModuleDesc.DistBeginFade)

	table.insert(SimulationParams, Vector4(a, b, 0, 0))
end

function ConstraintSphere_Update(ModuleDesc, SimulationParams, StartSlot)
	ModuleDesc.SphereCenter = ModuleDesc.SphereCenter or Vector4(0, 0, 0, 1)
	ModuleDesc.DistBeginFade = ModuleDesc.DistBeginFade or 100
	ModuleDesc.DistEndFade = ModuleDesc.DistEndFade or 200
	SimulationParams[StartSlot] = ModuleDesc.SphereCenter
	local a = -1 / (ModuleDesc.DistEndFade - ModuleDesc.DistBeginFade)
	local b = ModuleDesc.DistEndFade / (ModuleDesc.DistEndFade - ModuleDesc.DistBeginFade)
	SimulationParams[StartSlot + 1] = Vector4(a, b, 0, 0)
end

local ExternalForces_SimulationShaderFunction = " \tstruct FORCE \t{ \t\tfloat3 Center; \t\tfloat Radius; \t\tfloat3 Direction; \t\tfloat ExternalForcesUnused1; \t};  \tcbuffer DataExternalForces : register(b2) \t{ \t\tFORCE forceTable[4]; \t};  \tvoid ExternalForces(inout Particle p, inout SimuGlobalParam globalParam) \t{ \t\t[unroll] for (uint i = 0; i < 4; i++) \t\t{ \t\t\tFORCE force = forceTable[i]; \t\t\tfloat dist = length(p.Position.xyz - force.Center.xyz); \t\t\tfloat radius = force.Radius; \t\t\t[flatten]if (dist<radius) \t\t\t{ \t\t\t\tfloat intensity = saturate(2 - dist / radius); \t\t\t\tglobalParam.SimuAcceleration += force.Direction * intensity * ForceFactor * DeltaTime * 0.0001f; \t\t\t\tp.AgeFactor = OnTouch_AgeFactor; \t\t\t} \t\t} \t} "

function ExternalForces_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.ForceFactor = ModuleDesc.ForceFactor or 1
	ModuleDesc.OnTouch_AgeFactor = ModuleDesc.OnTouch_AgeFactor or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. ExternalForces_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ExternalForces(p, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float ForceFactor; float OnTouch_AgeFactor; float2 ExternalForcesUnused3;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.ForceFactor, ModuleDesc.OnTouch_AgeFactor, 0, 0))
end

function ExternalForces_Update(ModuleDesc, SimulationParams, StartSlot)
	ModuleDesc.ForceFactor = ModuleDesc.ForceFactor or 1
	ModuleDesc.OnTouch_AgeFactor = ModuleDesc.OnTouch_AnimSOnTouch_AgeFactorpeedFactor or 0
	SimulationParams[StartSlot] = Vector4(ModuleDesc.ForceFactor, ModuleDesc.OnTouch_AgeFactor, 0, 0)
end

local DeltaPos_SimulationShaderFunction = " \tvoid DeltaPos(in Particle p, inout SimuGlobalParam globalParam) \t{ \t\tfloat L = DeltaPosition.w; \t\tfloat particleVariance = DeltaPositionVariance.x * abs(p.RandomSeed); \t\tL = saturate(L * (1 - particleVariance)); \t\tglobalParam.DeltaPos = lerp(0, DeltaPosition.xyz, L); \t} "

function DeltaPos_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.DeltaPos = ModuleDesc.DeltaPos or Vector4()
	ModuleDesc.Lerp = ModuleDesc.Lerp or 1
	ModuleDesc.Variance = ModuleDesc.Variance or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. DeltaPos_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "DeltaPos(p, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 DeltaPosition; float4 DeltaPositionVariance;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 32
	local v = ModuleDesc.DeltaPos:Clone()
	v.w = ModuleDesc.Lerp

	table.insert(SimulationParams, v)
	table.insert(SimulationParams, Vector4(ModuleDesc.Variance, 0, 0, 0))
end

function DeltaPos_Update(ModuleDesc, SimulationParams, StartSlot)
	local v = SimulationParams[StartSlot]

	if ModuleDesc.DeltaPos then
		v.x = ModuleDesc.DeltaPos.x
		v.y = ModuleDesc.DeltaPos.y
		v.z = ModuleDesc.DeltaPos.z
	end

	if ModuleDesc.Lerp then
		v.w = ModuleDesc.Lerp
	end

	if ModuleDesc.Variance then
		SimulationParams[StartSlot + 1].x = ModuleDesc.Variance
	end
end

local ColorRandom_SimulationShaderFunction = " \tvoid ColorRandom(inout Particle p) \t{ \t\tfloat MarkerEnd1 = ColorRandomMarkers.x; \t\tfloat MarkerEnd2 = ColorRandomMarkers.y; \t\tfloat seed = (p.RandomSeed + 1) * 0.5; \t\tif(seed > MarkerEnd2) \t\t{ \t\t\tp.Color = ColorRandom3; \t\t} \t\telse if(seed > MarkerEnd1) \t\t{ \t\t\tp.Color = ColorRandom2; \t\t} \t\telse \t\t{ \t\t\tp.Color = ColorRandom1; \t\t} \t} "
local PostColorRandom_SimulationShaderFunction = " \tvoid PostColorRandom(inout Particle p) \t{ \t\tfloat MarkerEnd1 = ColorRandomMarkers.x; \t\tfloat MarkerEnd2 = ColorRandomMarkers.y; \t\tfloat seed = (p.RandomSeed + 1) * 0.5; \t\tif(seed > MarkerEnd2) \t\t{ \t\t\tp.Color *= ColorRandom3; \t\t} \t\telse if(seed > MarkerEnd1) \t\t{ \t\t\tp.Color *= ColorRandom2; \t\t} \t\telse \t\t{ \t\t\tp.Color *= ColorRandom1; \t\t} \t} "

function ColorRandom_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Color1 = ModuleDesc.Color1 or Vector4(1, 1, 1, 1)
	ModuleDesc.Color2 = ModuleDesc.Color2 or Vector4(1, 1, 1, 1)
	ModuleDesc.Color3 = ModuleDesc.Color3 or Vector4(1, 1, 1, 1)
	ModuleDesc.Probability1 = ModuleDesc.Probability1 or 0
	ModuleDesc.Probability2 = (ModuleDesc.Probability2 or 0) * 1
	ModuleDesc.Probability3 = (ModuleDesc.Probability3 or 0) * 1
	local probabilitySum = ModuleDesc.Probability1 + ModuleDesc.Probability2 + ModuleDesc.Probability3

	if probabilitySum <= 0 then
		return
	end

	local markerEnd1 = ModuleDesc.Probability1 / probabilitySum
	local markerEnd2 = markerEnd1 + ModuleDesc.Probability2 / probabilitySum
	local markers = Vector4(markerEnd1, markerEnd2, 0, 0)

	if ModuleDesc.PostModule then
		SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. PostColorRandom_SimulationShaderFunction
		SimulationInit.ShaderFunctionMainPost = SimulationInit.ShaderFunctionMainPost .. "PostColorRandom(p);"
	else
		SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. ColorRandom_SimulationShaderFunction
		SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ColorRandom(p);"
	end

	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 ColorRandom1; float4 ColorRandom2; float4 ColorRandom3; float4 ColorRandomMarkers;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 64

	table.insert(SimulationParams, ModuleDesc.Color1)
	table.insert(SimulationParams, ModuleDesc.Color2)
	table.insert(SimulationParams, ModuleDesc.Color3)
	table.insert(SimulationParams, markers)
end

function ColorRandom_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Color1 then
		SimulationParams[StartSlot] = ModuleDesc.Color1
	end

	if ModuleDesc.Color2 then
		SimulationParams[StartSlot + 1] = ModuleDesc.Color2
	end

	if ModuleDesc.Color3 then
		SimulationParams[StartSlot + 2] = ModuleDesc.Color3
	end

	local markers = nil

	if ModuleDesc.Probability1 and ModuleDesc.Probability2 and ModuleDesc.Probability3 then
		local probabilitySum = ModuleDesc.Probability1 + ModuleDesc.Probability2 + ModuleDesc.Probability3

		if probabilitySum <= 0 then
			return
		end

		local markerEnd1 = ModuleDesc.Probability1 / probabilitySum
		local markerEnd2 = markerEnd1 + ModuleDesc.Probability2 / probabilitySum
		markers = Vector4(markerEnd1, markerEnd2, 0, 0)
		SimulationParams[StartSlot + 3] = markers
	end
end

local SizeLinear_SimulationShaderFunction = " \tvoid SizeLinear(inout Particle p, float ParticleTimeRatio, inout SimuGlobalParam globalParam) \t{ \t\tfloat startSizeDelta = p.RandomSeed * SizeStartVariance; \t\tfloat startSize = SizeStart + startSizeDelta; \t\tfloat endSizeDelta = p.RandomSeed * SizeEndVariance; \t\tfloat endSize = SizeEnd + endSizeDelta; \t\tfloat midSizeDelta = p.RandomSeed * SizeMidVariance; \t\tfloat midSize = SizeMid + midSizeDelta;  \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 sizeRight = lerp(midSize, endSize, ParticleTimeRatio * 2 - 1); \t\tfloat4 sizeLeft = lerp(startSize, midSize, ParticleTimeRatio * 2); \t\tglobalParam.SimuSize = sizeRight * right + sizeLeft * left; \t} "

function SizeLinear_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or 10
	ModuleDesc.End = ModuleDesc.End or 10
	ModuleDesc.StartVariance = ModuleDesc.StartVariance or 0
	ModuleDesc.EndVariance = ModuleDesc.EndVariance or 0
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5
	ModuleDesc.MidVariance = ModuleDesc.MidVariance or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. SizeLinear_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "SizeLinear(p, particleTimeRatio, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float SizeStart; float SizeEnd; float SizeStartVariance; float SizeEndVariance; float SizeMid; float SizeMidVariance; float2 SizeLinearPad;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 32
	local entry = Vector4(ModuleDesc.Start, ModuleDesc.End, ModuleDesc.StartVariance, ModuleDesc.EndVariance)

	table.insert(SimulationParams, entry)

	entry = Vector4(ModuleDesc.Mid, ModuleDesc.MidVariance, 0, 0)

	table.insert(SimulationParams, entry)
end

function SizeLinear_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot].x = ModuleDesc.Start
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot].y = ModuleDesc.End
	end

	if ModuleDesc.StartVariance then
		SimulationParams[StartSlot].z = ModuleDesc.StartVariance
	end

	if ModuleDesc.EndVariance then
		SimulationParams[StartSlot].w = ModuleDesc.EndVariance
	end

	SimulationParams[StartSlot + 1].x = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5

	if ModuleDesc.MidVariance then
		SimulationParams[StartSlot + 1].y = ModuleDesc.MidVariance
	end
end

local SizeMultiplier_SimulationShaderFunction = " \tvoid SizeMultiplier(inout Particle p, float ParticleTimeRatio, inout SimuGlobalParam globalParam) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 sizeRight = lerp(SizeMultiplierMid, SizeMultiplierEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 sizeLeft = lerp(SizeMultiplierStart, SizeMultiplierMid, ParticleTimeRatio * 2); \t\tglobalParam.SimuSize = globalParam.SimuSize * (sizeRight * right + sizeLeft * left); \t} "

function SizeMultiplier_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or 1
	ModuleDesc.End = ModuleDesc.End or 1
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. SizeMultiplier_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "SizeMultiplier(p, particleTimeRatio, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float SizeMultiplierStart; float SizeMultiplierMid; float SizeMultiplierEnd; float SizeMultiplierPad;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16
	local entry = Vector4(ModuleDesc.Start, ModuleDesc.Mid, ModuleDesc.End, 0)

	table.insert(SimulationParams, entry)
end

function SizeMultiplier_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot].x = ModuleDesc.Start
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot].z = ModuleDesc.Mid
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot].y = ModuleDesc.End
	end
end

local Damping_SimulationShaderFunction = " \tvoid Damping(inout Particle p, inout SimuGlobalParam globalParam) \t{ \t\t/* quadratic friction model : F = -DampingFactor.x * v² * 1/mass */ \t\tfloat factor = DampingFactor.x * length(p.Velocity) * (1 / p.Mass); \t\tfactor = min(factor, 0.99); \t\tfloat3 F = - factor * p.Velocity; \t\tglobalParam.SimuAcceleration += F; \t} "

function Damping_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Factor = ModuleDesc.Factor or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. Damping_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "Damping(p, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 DampingFactor;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.Factor, 0, 0, 0))
end

function Damping_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Factor then
		SimulationParams[StartSlot].x = ModuleDesc.Factor
	end
end

local LinearDamping_SimulationShaderFunction = " \tvoid LinearDamping(inout Particle p, inout SimuGlobalParam globalParam) \t{ \t\t/* quadratic friction model : F = -DampingFactor.x * v² * 1/mass */ \t\tfloat factor = DampingFactor.x * (1 / p.Mass); \t\tfactor = min(factor, 0.99); \t\tfloat3 F = - factor * p.Velocity; \t\tglobalParam.SimuAcceleration += F; \t} "

function LinearDamping_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Factor = ModuleDesc.Factor or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. LinearDamping_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "LinearDamping(p, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 DampingFactor;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.Factor, 0, 0, 0))
end

function LinearDamping_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Factor then
		SimulationParams[StartSlot].x = ModuleDesc.Factor
	end
end

local VectorForce_SimulationShaderFunction = " \tvoid VectorForce(inout Particle p, float4 NormalizedRand, inout SimuGlobalParam globalParam) \t{ \t\tfloat3 F = VectorForceIntensity.xyz + NormalizedRand.xyz * VectorForceVariance.xyz; \t\tF *= (1 / p.Mass); \t\tglobalParam.SimuAcceleration += F; \t} "

function VectorForce_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Intensity = ModuleDesc.Intensity or Vector4()
	ModuleDesc.Variance = ModuleDesc.Variance or Vector4()
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. VectorForce_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "VectorForce(p, normalizedRand, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 VectorForceIntensity; float4 VectorForceVariance;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 32

	table.insert(SimulationParams, ModuleDesc.Intensity)
	table.insert(SimulationParams, ModuleDesc.Variance)
end

function VectorForce_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Intensity then
		SimulationParams[StartSlot] = ModuleDesc.Intensity
	end

	if ModuleDesc.Variance then
		SimulationParams[StartSlot + 1] = ModuleDesc.Variance
	end
end

local PointForce_SimulationShaderFunction = " \tvoid PointForce(inout Particle p, float4 NormalizedRand, float4 _PointForcePositionIntensity, inout SimuGlobalParam globalParam) \t{ \t\tfloat3 particle2center = _PointForcePositionIntensity.xyz - p.Position; \t\tfloat3 F = normalize(particle2center) * _PointForcePositionIntensity.w; \t\tglobalParam.SimuAcceleration += F; \t} "

function PointForce_Init(ModuleDesc, SimulationInit, SimulationParams, ContainModule)
	local moduleIndex = 1
	local globalName = "PointForcePositionIntensity" .. tostring(moduleIndex)
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. PointForce_SimulationShaderFunction
	ModuleDesc.PositionIntensity = ModuleDesc.PositionIntensity or Vector4()
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "PointForce(p, normalizedRand, " .. globalName .. ", globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 " .. globalName .. ";"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, ModuleDesc.PositionIntensity)
end

function PointForce_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.PositionIntensity then
		SimulationParams[StartSlot] = ModuleDesc.PositionIntensity
	end
end

local Collision_SimulationShaderFunction = " void Collision(inout Particle p) { \t\tfloat3 newPosition = p.Position + p.Velocity * DeltaTime; \t\tfloat4 cameraPos = mul(Camera, float4(newPosition, 1.0)); \t\tfloat4 screenPos = mul(Proj, cameraPos); \t\tfloat3 normalizedScreenPos = screenPos.xyz / screenPos.w; \t\tfloat2 clipPos = float2(normalizedScreenPos.x, -normalizedScreenPos.y) * 0.5 + 0.5; \t\tif ( (p.Lifetime - p.Age) > CollisionDelay) \t\t{ \t\t\tif(clipPos.x >= 0.0 && clipPos.y >= 0.0 && clipPos.x <= 1.0 && clipPos.y <= 1.0 ) \t\t\t{ \t\t\t\tfloat2 uv = FrameBufferScale.xy * clipPos + FrameBufferScale.zw; \t\t\t\tfloat z = 1.0f / ZBuffer.SampleLevel(SamplerLinear, uv, 0).x; \t\t\t\t \t\t\t\tif((z < cameraPos.z) && (z + CollisionDistance > cameraPos.z)) \t\t\t\t{ \t\t\t\t\tfloat3 normal = normalize(NormalMap.SampleLevel(SamplerLinear, uv, 0).xyz * 2 - 1); \t\t\t\t\tp.Velocity = reflect(p.Velocity, normal) * CollisionRestitution; \t\t\t\t\tp.Age += CollisionKillFactor; \t\t\t\t} \t\t\t} \t\t} \t} "

function Collision_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.CollisionDistance = ModuleDesc.CollisionDistance or 0
	ModuleDesc.CollisionRestitution = ModuleDesc.CollisionRestitution or 1
	ModuleDesc.KillAfterCol = ModuleDesc.KillAfterCol or false
	ModuleDesc.CollisionDelay = ModuleDesc.CollisionDelay or false
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. Collision_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "Collision(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float CollisionDistance; float CollisionRestitution; float CollisionKillFactor; float CollisionDelay;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16
	local killFactor = 0

	if ModuleDesc.KillAfterCol == true then
		killFactor = -1000000
	end

	table.insert(SimulationParams, Vector4(ModuleDesc.CollisionDistance, ModuleDesc.CollisionRestitution, killFactor, ModuleDesc.CollisionDelay))
end

function Collision_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.CollisionDistance then
		SimulationParams[StartSlot].x = ModuleDesc.CollisionDistance
	end

	if ModuleDesc.CollisionRestitution then
		SimulationParams[StartSlot].y = ModuleDesc.CollisionRestitution
	end

	if ModuleDesc.KillAfterCol == true then
		SimulationParams[StartSlot].z = -1000000
	else
		SimulationParams[StartSlot].z = 0
	end

	if ModuleDesc.CollisionDelay then
		SimulationParams[StartSlot].w = ModuleDesc.CollisionDelay
	end
end

local RotationSpeed_SimulationShaderFunction = " \tvoid RotationSpeed(inout Particle p, float4 NormalizedRand) \t{ \t\tfloat angleTemporalVariance = RotationSpeedTemporalVariance * NormalizedRand.w; \t\tfloat angleParticuleVariance = RotationSpeedParticuleVariance * p.RandomSeed; \t\tfloat variance = angleTemporalVariance + angleParticuleVariance; \t\tfloat rotationSpeed = radians(RotationSpeedValue + variance); \t\tp.Angle += rotationSpeed * (DeltaTime * 0.001); \t} "

function RotationSpeed_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Value = ModuleDesc.Value or 0
	ModuleDesc.TemporalVariance = ModuleDesc.TemporalVariance or 0
	ModuleDesc.ParticuleVariance = ModuleDesc.ParticuleVariance or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. RotationSpeed_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "RotationSpeed(p, normalizedRand);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float RotationSpeedValue; float RotationSpeedTemporalVariance; float RotationSpeedParticuleVariance; float RotationSpeedPadding;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.Value, ModuleDesc.TemporalVariance, ModuleDesc.ParticuleVariance, 0))
end

function RotationSpeed_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Value then
		SimulationParams[StartSlot].x = ModuleDesc.Value
	end

	if ModuleDesc.TemporalVariance then
		SimulationParams[StartSlot].y = ModuleDesc.TemporalVariance
	end

	if ModuleDesc.ParticuleVariance then
		SimulationParams[StartSlot].z = ModuleDesc.ParticuleVariance
	end
end

local VectorAlignement_SimulationShaderFunction = " \tvoid VectorAlignment(inout Particle p) \t{ \t\t/* billboard space */ \t\tfloat3 forward = normalize(CameraPos.xyz - p.Position); \t\tfloat3 CI = normalize(cross(forward, float3(0, 0.1231, 1.0))); \t\tfloat3 CJ = cross(forward, CI);  \t\t/* determine speed angle in billboard space */ \t\tfloat2 alignmentBillboardProj = float2(dot(AlignmentVector.xyz, CI), dot(AlignmentVector.xyz, CJ)); \t\talignmentBillboardProj = normalize(alignmentBillboardProj); \t\tfloat arccos = acos(alignmentBillboardProj.x); \t\tfloat sinFactor = step(0, alignmentBillboardProj.y) * 2 - 1; \t\tp.Angle = sinFactor * arccos; \t} "

function VectorAlignment_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Vector = ModuleDesc.Vector or Vector4()
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. VectorAlignement_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "VectorAlignment(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 AlignmentVector;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, ModuleDesc.Vector)
end

function VectorAlignment_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Vector then
		SimulationParams[StartSlot] = ModuleDesc.Vector
	end
end

local SpeedAlignement_SimulationShaderFunction = " \tvoid SpeedAlignment(inout Particle p) \t{ \t\t/* billboard space */ \t\tfloat3 forward = normalize(CameraPos.xyz - p.Position); \t\tfloat3 CI = normalize(cross(forward, float3(0, 0.1231, 1.0))); \t\tfloat3 CJ = cross(forward, CI);  \t\t/* determine speed angle in billboard space */ \t\tfloat2 speedBillboardProj = float2(dot(p.Velocity, CI), dot(p.Velocity, CJ)); \t\tspeedBillboardProj = normalize(speedBillboardProj); \t\tfloat arccos = acos(speedBillboardProj.x); \t\tfloat sinFactor = step(0, speedBillboardProj.y) * 2 - 1; \t\tp.Angle = sinFactor * arccos; \t} "

function SpeedAlignment_Init(ModuleDesc, SimulationInit, SimulationParams)
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. SpeedAlignement_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "SpeedAlignment(p);"
end

local SpeedStreak_SimulationShaderFunction = " \tvoid SpeedStreak(inout Particle p) \t{ \t\tp.Streak = -p.Velocity * (1000 / 90) * StreakFactor.x; \t} "

function SpeedStreak_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Factor = ModuleDesc.Factor or 1
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. SpeedStreak_SimulationShaderFunction
	SimulationInit.ShaderFunctionMainPost = SimulationInit.ShaderFunctionMainPost .. "SpeedStreak(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 StreakFactor;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.Factor, 0, 0, 0))
end

function SpeedStreak_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Factor then
		SimulationParams[StartSlot].x = ModuleDesc.Factor
	end
end

local LinearSpeedStreak_SimulationShaderFunction = " \tvoid LinearSpeedStreak(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat startFactor = LinearStreakFactors.x; \t\tfloat midFactor = LinearStreakFactors.y; \t\tfloat endFactor = LinearStreakFactors.z;  \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat factorRight = lerp(midFactor, endFactor, ParticleTimeRatio * 2 - 1); \t\tfloat factorLeft = lerp(startFactor, midFactor, ParticleTimeRatio * 2); \t\tfloat factor = factorRight * right + factorLeft * left;  \t\tfloat3 nextPosition = p.Position + p.Velocity * DeltaTime; \t\tfloat3 currentPosition = p.Position; \t\tp.Streak = (currentPosition - nextPosition) * factor; \t} "

function LinearSpeedStreak_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or 1
	ModuleDesc.End = ModuleDesc.End or 1
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. LinearSpeedStreak_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "LinearSpeedStreak(p, particleTimeRatio);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 LinearStreakFactors;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.Start, ModuleDesc.Mid, ModuleDesc.End, 0))
end

function LinearSpeedStreak_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot].x = ModuleDesc.Start
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot].z = ModuleDesc.End
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot] = ModuleDesc.Mid
	else
		SimulationParams[StartSlot] = (SimulationParams[StartSlot].x + SimulationParams[StartSlot].z) * 0.5
	end
end

local UniformSpeedStreak_SimulationShaderFunction = " \tvoid UniformSpeedStreak(inout Particle p) \t{ \t\tfloat3 nextPosition = p.Position + p.Velocity * DeltaTime; \t\tfloat3 currentPosition = p.Position; \t\tp.Streak = UniformStreakValue.xyz; \t} "

function UniformSpeedStreak_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Value = ModuleDesc.Value or Vector4(0, 0, 1, 0)
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. UniformSpeedStreak_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "UniformSpeedStreak(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 UniformStreakValue;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, ModuleDesc.Value)
end

function UniformSpeedStreak_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Value then
		SimulationParams[StartSlot] = ModuleDesc.Value
	end
end

local SizeSphereMultiplier_SimulationShaderFunction = " \tvoid SizeSphereMultiplier(inout Particle p) \t{ \t\tfloat distCenterParticle = length(p.Position - SizeSphereMultiplierPosition); \t\tfloat startSize = SizeSphereMultiplierParams.x; \t\tfloat coeffSize = SizeSphereMultiplierParams.y; \t\tfloat factor = startSize + distCenterParticle * coeffSize; \t\tp.Size = factor; \t} "

function SizeSphereMultiplier_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or 0.1
	ModuleDesc.Coeff = ModuleDesc.Coeff or 10
	ModuleDesc.Position = ModuleDesc.Position or Vector4()
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. SizeSphereMultiplier_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "SizeSphereMultiplier(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 SizeSphereMultiplierParams; float4 SizeSphereMultiplierPosition;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 32
	local entry = Vector4(ModuleDesc.Start, ModuleDesc.Coeff, 0, 0)

	table.insert(SimulationParams, entry)
	table.insert(SimulationParams, ModuleDesc.Position)
end

function SizeSphereMultiplier_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot].x = ModuleDesc.Start
	end

	if ModuleDesc.Coeff then
		SimulationParams[StartSlot].y = ModuleDesc.Coeff
	end

	if ModuleDesc.Position then
		SimulationParams[StartSlot + 1] = ModuleDesc.Position
	end
end

local LocalMatrix_SimulationShaderFunction = " \tvoid LocalMatrix(inout Particle p) \t{ \t\tfloat4 currentPos = float4(p.Position, 1); \t\tp.Position = mul(currentPos, LocalMat).xyz; \t\tfloat4 currentSpeed = float4(p.Velocity, 0); \t\tp.Velocity = mul(currentSpeed, LocalMat).xyz; \t} "

function LocalMatrix_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Value = ModuleDesc.Value or Matrix()
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. LocalMatrix_SimulationShaderFunction
	SimulationInit.ShaderFunctionMainPost = SimulationInit.ShaderFunctionMainPost .. "LocalMatrix(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "matrix LocalMat;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 64
	local m = _FFILocalFuncs[144](ModuleDesc.Value)

	table.insert(SimulationParams, m.I:Clone())
	table.insert(SimulationParams, m.J:Clone())
	table.insert(SimulationParams, m.K:Clone())
	table.insert(SimulationParams, m.T:Clone())
end

function LocalMatrix_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Value then
		local m = _FFILocalFuncs[144](ModuleDesc.Value)
		SimulationParams[StartSlot] = m.I:Clone()
		SimulationParams[StartSlot + 1] = m.J:Clone()
		SimulationParams[StartSlot + 2] = m.K:Clone()
		SimulationParams[StartSlot + 3] = m.T:Clone()
	end
end

local AgeFactor_SimulationShaderFunction = " \tvoid AgeFactor(inout SimuGlobalParam globalParam) \t{ \t\tglobalParam.SimuAgeFactor *= AgeFactorParams.x; \t} "

function AgeFactor_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Value = ModuleDesc.Value or 1
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. AgeFactor_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "AgeFactor(globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 AgeFactorParams;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16
	local entry = Vector4(ModuleDesc.Value, 0, 0, 0)

	table.insert(SimulationParams, entry)
end

function AgeFactor_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Value then
		SimulationParams[StartSlot].x = ModuleDesc.Value
	end
end

VisorName = "Object002"
local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local MAN_DETECTION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DETECTION.LUA")
local PointerRayHitPoint, PointerRayHitPlayerBody, PointerRayHitPlayerLUA = nil
local PointerRayHitMemoryDelay = 0
local Racks = {}
local ShapeToAnim = {}
local ProjectileStack = {}
local ProjectilesCount = 0
local InSpawner = true
local LockedTimer = nil

function AskLaunchProjectile(projectileLaunchMatrix)
	local projectileSceneId = RequestAvailableProjectile()
	local projectile = ProjectileStack[projectileSceneId]
	projectile.LaunchMatrix = projectileLaunchMatrix

	if projectile.Status == 2 then
		LaunchProjectile(projectileSceneId)
	end
end

function LaunchProjectile(projectileSceneId)
	local projectile = ProjectileStack[projectileSceneId]
	local myMatrix = _EngineFuncs[285](this.SceneMediaIndex, this.Object)
	local globalLaunchMat = projectile.LaunchMatrix * myMatrix

	CerberusLogPlayerUseWeapon(globalLaunchMat.J)

	if IsMaster() then
		TRACK_Shoot()

		if PlayerLUA and HandGrabbed then
			local dpos = myMatrix.J * -this.RecoilTranslation

			_EngineFuncs[384](PlayerLUA, "SetHandRecoil", HandGrabbed, this.RecoilAngle, dpos, 10)
		end
	end

	_EngineFuncs[387](240, GetOwner(), myMatrix.T:Clone(), this.DetectionByShotRadius)
	_EngineFuncs[356](projectile.Lua, "Activate", projectile.LaunchMatrix, projectile.OwnerPlayerID)
end

function RequestAvailableProjectile()
	for projectileSceneId, projectile in pairs(ProjectileStack) do
		if projectile.Status == 1 then
			projectile.Status = 2
			projectile.OwnerPlayerID = GetOwner()

			return projectileSceneId
		end
	end

	ProjectilesCount = ProjectilesCount + 1
	local realProjectileOverideParameters = {}
	local projectileSceneId = InstanciateTemplateNet(this.World, RocketPreloadedId, Matrix())
	local newProjectile = {
		Status = 0,
		OwnerPlayerID = GetOwner()
	}
	ProjectileStack[projectileSceneId] = newProjectile

	return projectileSceneId
end

function OnProjectileSpawned(projectileSceneMediaIndex, projectileLua)
	local projectile = nil

	if ProjectileStack[projectileSceneMediaIndex] then
		projectile = ProjectileStack[projectileSceneMediaIndex]
	else
		projectile = {}
		ProjectileStack[projectileSceneMediaIndex] = projectile
		ProjectilesCount = ProjectilesCount + 1
	end

	projectile.Lua = projectileLua
	projectile.MotionID = LUA_GetMotionID(projectileLua)

	_EngineFuncs[356](projectile.Lua, "SetLauncher", this.LUAMediaIndex)
	RefreshGoThroughPointerRayList()

	projectile.Status = 2

	if IsMaster() then
		LaunchProjectile(projectileSceneMediaIndex)
	end
end

function OnProjectileExploded(projectileSceneID)
	projectile = ProjectileStack[projectileSceneID]
	projectile.Status = 1
end

function OnPointerRayHit(rayID, hitpoint, hitnormal, hitbody, hitshape)
	return
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function GetOwner()
	if not NetProxy.GrabBy then
		return nil
	else
		return NetProxy.GrabBy
	end
end

function GetGrabberLUA()
	if not NetProxy.GrabBy then
		return nil
	else
		local player = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayer", NetProxy.GrabBy)

		return player and player.lua
	end
end

function GetProjectileNonExplosionTriggerableMotionIDs()
	local resultList = {}
	local grabberLUA = GetGrabberLUA()

	if grabberLUA ~= nil then
		resultList = _EngineFuncs[357](grabberLUA, "Body_GetAllMotion")

		table.insert(resultList, this.MotionID)

		local headcol = _EngineFuncs[352](grabberLUA, 11)
		local torsocol = _EngineFuncs[352](grabberLUA, 12)

		table.insert(resultList, headcol)
		table.insert(resultList, torsocol)
	end

	for _, projectile in pairs(ProjectileStack) do
		if projectile.MotionID ~= nil then
			table.insert(resultList, projectile.MotionID)
		end
	end

	return resultList
end

function GetPointerRayTarget()
	local myMatrix = _EngineFuncs[285](this.SceneMediaIndex, CanonDummy)

	if PointerRayHitPlayerBody ~= nil then
		local memorizedPlayerPos = _FFILocalFuncs[78](PointerRayHitPlayerBody).T:Clone()

		return myMatrix.T, (memorizedPlayerPos - myMatrix.T):Normalize(true), memorizedPlayerPos
	end

	if not HandGrabbed then
		return nil, nil, nil
	else
		return myMatrix.T, myMatrix.J, PointerRayHitPoint
	end
end

function PreloadAI(object)
	PreloadScreen(object.ProjectileLogoTemplate, 100)

	CrosshairSceneIds = {
		[0] = MEDIA_Preload(".\\DATA\\Assets\\UI\\GravityGun_Crosshairs_Void.png"),
		MEDIA_Preload(".\\DATA\\Assets\\UI\\GravityGun_Crosshairs.png"),
		MEDIA_Preload(".\\DATA\\Assets\\UI\\GravityGun_Crosshairs_GPE.png")
	}
	VisorNotLocked = MEDIA_Preload("./DATA/Assets/UI/RocketLauncherTunnel.png")
	VisorLocked = MEDIA_Preload("./DATA/Assets/UI/RocketLauncherTunnelLocked.png")
	VisorLayerPoint = MEDIA_Preload("./DATA/Assets/UI/RocketLauncherDot.png")
	VisorLayerCross = MEDIA_Preload("./DATA/Assets/UI/RocketLauncherTunnelLockedCrossClamp.png")
	VisorFBX = MEDIA_Preload("./DATA/Assets/Weapons/Rocket_Launcher_concept/RocketLauncherScreen.FBX[RLScreen" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")

	PreloadWeaponLib()
	PreloadTrail()

	RocketPreloadedId = PreloadTemplate(object, object.ProjectileTemplate, nil, OnProjectileSpawned)

	return MediasToPreload
end

function InitAI(object)
	this = object
	this.MotionUseGraphicPivot = true

	LIB_Init()
	InitAmmo()

	this.PointerrayMemoryMaxAngleToKeep = 2 * math.pi * this.PointerrayMemoryMaxAngleToKeep / 360
	CanonDummy = _EngineFuncs[272](this.SceneMediaIndex, "CanonDummy")
	ScreenDummy = _EngineFuncs[272](this.SceneMediaIndex, "ScreenDummy")

	SetVisorMode(VisorMode2Layers)
	SetStateNetMode()
	SetStateOffline("Visor")
	SetState("Visor", "NotLocked")
	InitRacks()
	InitAnims()
	InitScreen(RemainingProjectilesAmmo, this.AmmoToWarn)
	initTeamColor(this.TeamColorNodes)
	DISABLINGWP_SetCallback(OnDisablingChanged)
end

TRG_MAPPING = {
	[175.0] = "UpdatePostMotion",
	[100.0] = "UpdateAI",
	[180.0] = "UpdateDisplayAI"
}

function InitAnims()
	RotationRatio = 0

	SetState("Rotation", "RotationToRight")
	InitRackAnims(1)

	TimeToFold = 0.415 * this.ReloadAnimDuration
	TimeToUnfold = 0.415 * this.ReloadAnimDuration
	TimeToLaunch = 0.17 * this.LaunchMissileDuration

	if this.AnimatedMotionMeshName ~= nil then
		if type(this.AnimatedMotionMeshName) == "string" then
			InitMeshNameForAnimation(this.AnimatedMotionMeshName)
		elseif type(this.AnimatedMotionMeshName) == "table" then
			for i = 1, #this.AnimatedMotionMeshName do
				InitMeshNameForAnimation(this.AnimatedMotionMeshName[i])
			end
		else
			_EngineFuncs[351]("[GPP] Motion Error, should not occur")
		end
	end
end

function InitMeshNameForAnimation(meshName)
	table.insert(ShapeToAnim, {
		Shape = this.Shapes[meshName],
		Object = _EngineFuncs[272](this.SceneMediaIndex, meshName)
	})
end

function InitRackAnims(rackID)
	local rack = this.Racks[rackID]

	if HasAmmoInStock() then
		AnimAdd(rack.AnimIndexes.Unfold, false, 0, 0)
		AnimAddSet(rack.AnimIndexes.Unfold, 1)
		_FFILocalFuncs[103](this.SceneMediaIndex, rack.FakeRocketObjectID, false, true)
	else
		AnimAdd(rack.AnimIndexes.Fold, false, 0, 0)
		AnimAddSet(rack.AnimIndexes.Fold, 1)
	end
end

function InitRacks()
	InitRack(1)
end

function InitRack(rackID)
	this.Racks[rackID].AnimRatio = 0
	this.Racks[rackID].FakeRocket2ObjectID = _EngineFuncs[272](this.SceneMediaIndex, this.Racks[rackID].FakeProjectile2Name)
	this.Racks[rackID].FakeRocket3ObjectID = _EngineFuncs[272](this.SceneMediaIndex, this.Racks[rackID].FakeProjectile3Name)
	this.Racks[rackID].FakeRocketObjectID = _EngineFuncs[272](this.SceneMediaIndex, this.Racks[rackID].FakeProjectileName)
	this.Racks[rackID].OriginLocalRocketMat = _FFILocalFuncs[97](this.SceneMediaIndex, this.Racks[rackID].FakeRocketObjectID)
	this.Racks[rackID].OriginDummy = _EngineFuncs[272](this.SceneMediaIndex, this.Racks[rackID].OriginDummyName)
	this.Racks[rackID].FatherObjectID = _EngineFuncs[272](this.SceneMediaIndex, this.Racks[rackID].FatherName)

	if RemainingProjectilesAmmo ~= -1 then
		this.Racks[rackID].RocketInRack = RemainingProjectilesAmmo
	else
		this.Racks[rackID].RocketInRack = 3
	end

	UpdateRackAmmo(rackID)

	this.Racks[rackID].AnimIndexes = {
		Locked = rackID == 1 and 1 or 2,
		Launch = rackID == 1 and 3 or 4,
		Fold = rackID == 1 and 5 or 6,
		Unfold = rackID == 1 and 7 or 8
	}

	SetState(rackID, "Idle")
end

function UpdateRackAmmo(rackID)
	local rack = this.Racks[rackID]

	_FFILocalFuncs[103](this.SceneMediaIndex, rack.FakeRocketObjectID, rack.RocketInRack < 1, true)
	_FFILocalFuncs[103](this.SceneMediaIndex, rack.FakeRocket2ObjectID, rack.RocketInRack < 2, true)
	_FFILocalFuncs[103](this.SceneMediaIndex, rack.FakeRocket3ObjectID, rack.RocketInRack < 3, true)
end

function UpdateAI()
	if not IsMaster() then
		DeadReconing()
	end

	ImpactAnalysis()
	UpdateState("Rotation")
	UpdateState(1)
	pulseObject()
	UpdateScreen()
	updateTeamColorIllum()
	UpdateAnimatedMotion()
	LIB_Update()
	UpdateNetProxy()
end

function UpdateAnimatedMotion()
	for _, infos in pairs(ShapeToAnim) do
		local newLocalMatrix = _FFILocalFuncs[97](this.SceneMediaIndex, infos.Object)
		local foundRoot = false
		local parent = infos.Object

		while not foundRoot do
			parent = _EngineFuncs[287](this.SceneMediaIndex, parent)

			if parent == 3 then
				-- Nothing
			end

			if this.Object == parent then
				foundRoot = true
			else
				newLocalMatrix = newLocalMatrix * _FFILocalFuncs[97](this.SceneMediaIndex, parent)
			end
		end

		_CScript.S0629047619861210291798220234985703984251463252(infos.Shape, newLocalMatrix)
	end
end

function UpdatePostMotion()
	UpdateAnim()
	LIB_UpdatePostMotion()
	AnimAddUpdate()
end

function UpdateDisplayAI()
	if IsMaster() and HandGrabbed then
		UpdateDetector()
		LIB_UpdateDisplay()
		UpdateState("Visor")
	end
end

function UpdateNetProxy()
	if IsMaster() then
		NetProxy.RemainingProjectilesAmmo = RemainingProjectilesAmmo
		NetProxy.RocketInRack = {}

		for rackID, rack in pairs(this.Racks) do
			NetProxy.RocketInRack[rackID] = rack.RocketInRack
		end
	end
end

function OnReceiveData()
	if NetProxy.RemainingProjectilesAmmo and NetProxy.RemainingProjectilesAmmo ~= RemainingProjectilesAmmo then
		RemainingProjectilesAmmo = NetProxy.RemainingProjectilesAmmo

		SetWantedLoadedAmmo(RemainingProjectilesAmmo)
	end

	if NetProxy.RocketInRack then
		for rackID, rocketInRack in pairs(NetProxy.RocketInRack) do
			if rocketInRack ~= this.Racks[rackID].RocketInRack then
				this.Racks[rackID].RocketInRack = rocketInRack

				UpdateRackAmmo(rackID)
			end
		end
	end
end

function End()
	return
end

function OnDisablingChanged(disabled)
	ToggleScreen(not disabled)
	switchTeamColorIllum(not disabled)
end

function ParamsForHandGrab()
	local isLaunching = nil

	for rackID, _ in pairs(this.Racks) do
		if IsInStates(rackID, "Launching", "Reload") then
			isLaunching = true

			break
		end
	end

	return {
		maxToShoot = 0.5,
		sixAxisSensibility = 1,
		lposShoot = Vector4(35, -17, 5),
		lposIdle = Vector4(50, -17, 15),
		PushShield = isLaunching
	}
end

function canEquipOnHand()
	return true
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandJustGrab(hand, playerLUA, playerID)
	NetProxy.GrabBy = playerID
	NetProxy.LastGrabBy = NetProxy.GrabBy

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_HandGrab")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_SwapOut")
	setTeamColorFromPlayer(NetProxy.GrabBy)

	PlayerLUA = playerLUA
	InSpawner = false

	SetPointerRayActive(true)
	SetIsVisible(true)
	_EngineFuncs[356](playerLUA, "SetHandLerpFactor", hand, this.HandLerp)
end

function OnHandGrabbed(hand, _, _, playerID, tryingtograb, trigpos, inputParams)
	NET_SetMasterPrio(10)
	AnimAddSet(11, 1 - trigpos)

	HandGrabbed = hand

	if not tryingtograb and INPUT_IsButtonJustPressed(hand, 8, inputParams) then
		TryShot(hand)
	end
end

function OnHandUngrab()
	SetIsVisible(false)

	HandGrabbed = nil
	NetProxy.GrabBy = false
	PlayerLUA = nil

	CleanPointerRayMemorizedPlayer()

	PointerCrosshairTypeToDisplay = nil

	SetPointerRayActive(false)

	for rackID, _ in pairs(this.Racks) do
		local isLaunching = IsInStates(rackID, "Launching")
		local isReloading = IsInStates(rackID, "Reload")

		if Reload or isLaunching then
			SetState(rackID, "Reload", _CScript.S06610442268839753174928102349857039842())

			if isLaunching then
				AddAmmoInStock(1)

				this.Racks[rackID].RocketInRack = this.Racks[rackID].RocketInRack + 1
			end
		end
	end

	for _, projectile in pairs(ProjectileStack) do
		if projectile.Lua then
			_EngineFuncs[356](projectile.Lua, "OnLauncherReleased")
		end
	end
end

function NotLockedEnter()
	SetVisorLayerTexture(0, VisorLayerPoint)
	SetVisorFirstLayerPos(Vector4(0, 0, 10000, 1), INPUT_IsCursorMode() and 0 or 200, 0)

	local dist1 = 10000
	local diameter1 = 2 * math.tan(this.PointerrayMemoryMaxAngleToKeep) * dist1

	SetVisorLayerTexture(1, VisorNotLocked)
	SetVisorLayerPos(1, dist1, diameter1, 0)
end

function NotLockedUpdate()
	return
end

function NotLockedExit()
	return
end

function LockedEnter()
	SetVisorLayerTexture(0, VisorLayerCross)
	SetVisorFirstLayerPos(Vector4(0, 0, 10000, 1), 1200, 0)

	local dist1 = 10000
	local diameter1 = 2 * math.tan(this.PointerrayMemoryMaxAngleToKeep) * dist1

	SetVisorLayerTexture(1, VisorLocked)
	SetVisorLayerPos(1, dist1, diameter1, 0)

	LockedTimer = 0
end

function LockedUpdate()
	if PointerRayHitPlayerBody and PointerRayHitPlayerLUA then
		local screenMat = _EngineFuncs[285](this.SceneMediaIndex, CanonDummy)
		local objectPos = _EngineFuncs[352](PointerRayHitPlayerLUA, 23) or _FFILocalFuncs[79](PointerRayHitPlayerBody)
		local localObjectPos = _FFILocalFuncs[159](screenMat) * objectPos
		localObjectPos = Vector4(localObjectPos.x, localObjectPos.z, localObjectPos.y, 1)
		local tmp = Matrix()
		tmp.T = screenMat.T
		local upVect = Vector4(0, 0, 1, 0)
		local myFrontVect = screenMat.J - screenMat.J * upVect * upVect

		myFrontVect:Normalize()

		local myUpVect = screenMat.K - screenMat.K * myFrontVect * myFrontVect

		myUpVect:Normalize()

		local mySideVect = (myUpVect^myFrontVect):Normalize()
		local angle = _FFILocalFuncs[126](upVect, myUpVect)
		local sign = mySideVect.z < 0 and -1 or 1
		LockedTimer = LockedTimer + _CScript.S0920048163272665575829650234985703984()
		local animScale = 1 + 3 * (1 - math.min(math.max(0, LockedTimer / 100), 1))^3
		local scale = animScale * localObjectPos.z * 0.12

		SetVisorFirstLayerPos(localObjectPos, scale, sign * 360 * angle:Norm() / (2 * math.pi))
	end
end

function LockedExit()
	return
end

function IdleEnter()
	local rackID = GetCurrentTrack()
	local rack = this.Racks[rackID]

	if rack.RocketInRack > 0 then
		rack.SelfIllumFactor = 1
	end

	if IsMaster() and HandGrabbed and HasAmmoInStock() then
		INPUT_RumbleSet(HandGrabbed, 20, 50, 0.5)
	end
end

function IdleUpdate()
	local rackID = GetCurrentTrack()
	local rack = this.Racks[rackID]

	if rack.SelfIllumFactor then
		local dtFactor = 90 * _CScript.S0920048163272665575829650234985703984() * 0.001
		rack.SelfIllumFactor = _CScript.S026414473385570074520150023498(0, rack.SelfIllumFactor, 0.9^dtFactor)

		if rack.SelfIllumFactor < 0.001 then
			rack.SelfIllumFactor = nil
		end

		local appliedSelfillum = _CScript.S026414473385570074520150023498(0, 0.08, rack.SelfIllumFactor or 0) * 80 * TONEMAP_GetSoftStat()

		_FFILocalFuncs[213](this.SceneMediaIndex, rack.FakeRocketObjectID, 3, Vector4(0, 0, 0, appliedSelfillum), true)
	end
end

function IdleExit()
	local rackID = GetCurrentTrack()
	local rack = this.Racks[rackID]
	rack.SelfIllumFactor = nil
end

function LaunchingEnter(launchingTime)
	local rackID = GetCurrentTrack()
	local rack = this.Racks[rackID]
	rack.LaunchingTime = launchingTime

	ClearAllRackAddAnim(rackID)
	AnimAdd(rack.AnimIndexes.Launch, false, 0, 0)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_Ammunition_Eject")
end

function LaunchingUpdate()
	local rackID = GetCurrentTrack()
	local rack = this.Racks[rackID]
	local currentTime = _CScript.S06610442268839753174928102349857039842()
	local timeElapsed = currentTime - rack.LaunchingTime

	AnimAddSet(rack.AnimIndexes.Launch, math.min(math.max(0, timeElapsed / TimeToLaunch), 1)^3)

	local projectileLaunchMatrix = _EngineFuncs[285](this.SceneMediaIndex, rack.OriginDummy)

	if IsMaster() and this.LaunchMissileDuration < timeElapsed then
		AskLaunchProjectile(projectileLaunchMatrix * _FFILocalFuncs[159](_EngineFuncs[285](this.SceneMediaIndex, this.Object)))
		SetState(rackID, "Reload", currentTime)
	end
end

function LaunchingExit()
	local rackID = GetCurrentTrack()
	local rack = this.Racks[rackID]
	rack.LaunchingTime = nil

	_FFILocalFuncs[103](this.SceneMediaIndex, rack.FakeRocketObjectID, true, true)
	_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, rack.FakeRocketObjectID, rack.OriginLocalRocketMat)
end

function ReloadEnter(reloadTime)
	local rackID = GetCurrentTrack()
	local rack = this.Racks[rackID]
	rack.ReloadTime = reloadTime
end

function ReloadUpdate()
	local rackID = GetCurrentTrack()
	local rack = this.Racks[rackID]
	local currentTime = _CScript.S06610442268839753174928102349857039842()

	if not rack.ReloadTime then
		error(tostring(rackID) .. " has no ReloadTime")
	end

	local timeElapsed = currentTime - rack.ReloadTime

	if timeElapsed < this.ProjectileCooldownDelay then
		-- Nothing
	elseif timeElapsed < this.ProjectileCooldownDelay + TimeToFold then
		if not IsAddAnimPlayed(rack.AnimIndexes.Fold) then
			ClearAllRackAddAnim(rackID)
			AnimAdd(rack.AnimIndexes.Fold, false, 0, 0)
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_Ammunition_Loading")
		end

		local currentAnimTime = timeElapsed - this.ProjectileCooldownDelay

		AnimAddSet(rack.AnimIndexes.Fold, math.min(math.max(0, currentAnimTime / TimeToFold), 1)^3)
	elseif rack.RocketInRack > 0 then
		if timeElapsed < this.ProjectileCooldownDelay + TimeToFold + TimeToUnfold then
			if not IsAddAnimPlayed(rack.AnimIndexes.Unfold) then
				UpdateRackAmmo(rackID)
				_FFILocalFuncs[103](this.SceneMediaIndex, rack.FakeRocketObjectID, false, true)
				ClearAllRackAddAnim(rackID)
				AnimAdd(rack.AnimIndexes.Unfold, false, 0, 0)
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_Ammunition_Loading_End")
			end

			local currentAnimTime = timeElapsed - this.ProjectileCooldownDelay - TimeToFold

			AnimAddSet(rack.AnimIndexes.Unfold, math.min(math.max(0, currentAnimTime / TimeToUnfold), 1)^0.3333333333333333)
		elseif IsMaster() then
			SetState(rackID, "Idle")
		end
	else
		UpdateRackAmmo(rackID)

		if IsMaster() then
			SetState(rackID, "Idle")
		end
	end
end

function ReloadExit()
	local rackID = GetCurrentTrack()
	local rack = this.Racks[rackID]
	rack.ReloadTime = nil

	ClearAllRackAddAnim(rackID)

	if rack.RocketInRack > 0 then
		AnimAdd(rack.AnimIndexes.Unfold, false, 0, 0)
		AnimAddSet(rack.AnimIndexes.Unfold, 1)
		UpdateRackAmmo(rackID)
	else
		AnimAdd(rack.AnimIndexes.Fold, false, 0, 0)
		AnimAddSet(rack.AnimIndexes.Fold, 1)
		UpdateRackAmmo(rackID)
	end
end

local LastSide = 2
local RotationAnim = nil

function FoldEnter()
	if LastSide == 1 then
		RotationAnim = 10
	else
		RotationAnim = 9
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_SwapIn")
end

function FoldUpdate()
	RotationRatio = DampIIR(RotationRatio, 1, 50, _CScript.S0920048163272665575829650234985703984())

	SetAnim(RotationAnim, RotationRatio^3)

	if IsMaster() and RotationRatio > 0.9 and HandGrabbed then
		SetState("Rotation", HandGrabbed == 2 and "RotationToRight" or "RotationToLeft")
	end
end

function FoldExit()
	return
end

function RotationToRightEnter()
	LastSide = 2

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_SwitchHand")
end

function RotationToRightUpdate()
	RotationRatio = DampIIR(RotationRatio, 0, 50, _CScript.S0920048163272665575829650234985703984())

	SetAnim(9, RotationRatio^0.3333333333333333)

	if IsMaster() and (not HandGrabbed or HandGrabbed == 1) and not InSpawner then
		SetState("Rotation", "Fold")
	end
end

function RotationToRightExit()
	InSpawner = false
end

function RotationToLeftEnter()
	LastSide = 1

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_SwitchHand")
end

function RotationToLeftUpdate()
	RotationRatio = DampIIR(RotationRatio, 0, 50, _CScript.S0920048163272665575829650234985703984())

	SetAnim(10, RotationRatio^0.3333333333333333)

	if IsMaster() and not HandGrabbed then
		SetState("Rotation", "Fold")
	end
end

function RotationToLeftExit()
	return
end

function InitAmmo()
	if this.IsInfinite then
		RemainingProjectilesAmmo = -1
	else
		RemainingProjectilesAmmo = this.Ammo
	end
end

function UseAmmo()
	if RemainingProjectilesAmmo > 0 then
		RemainingProjectilesAmmo = RemainingProjectilesAmmo - 1

		RemoveWantedLoadedAmmo(1)

		return true
	elseif RemainingProjectilesAmmo == -1 then
		return true
	else
		return false
	end
end

function HasAmmoInStock()
	return RemainingProjectilesAmmo > 0 or RemainingProjectilesAmmo == -1
end

function AddAmmoInStock(value)
	if value == -1 or RemainingProjectilesAmmo == -1 then
		RemainingProjectilesAmmo = -1
		this.Racks[1].RocketInRack = 3
	else
		local ammoToAdd = math.min(this.MaxAmmo - RemainingProjectilesAmmo, value)

		if ammoToAdd > 0 then
			RemainingProjectilesAmmo = RemainingProjectilesAmmo + ammoToAdd

			AddWantedLoadedAmmo(ammoToAdd)

			this.Racks[1].RocketInRack = this.Racks[1].RocketInRack + ammoToAdd
		end
	end

	UpdateRackAmmo(1)
end

function SetAmmoInStock(value)
	local ammoToSet = math.min(this.MaxAmmo, value)
	RemainingProjectilesAmmo = ammoToSet

	SetWantedLoadedAmmo(ammoToSet)

	this.Racks[1].RocketInRack = ammoToSet

	UpdateRackAmmo(1)
end

function GetAmmoInStock()
	return RemainingProjectilesAmmo
end

function SetAndAddAmmoInStock(setValue, addValue)
	SetAmmoInStock(setValue)
	AddAmmoInStock(addValue)
end

function TryShot(hand)
	local avalableRackID = GetAvalableRack()
	local isUnplugged = DISABLINGWP_IsDisabledByReason(2)

	if (not DISABLINGWP_IsDisabled() or isUnplugged) and avalableRackID then
		if not isUnplugged and UseAmmo() then
			UseAvalableRack()
			INPUT_RumbleSet(hand, 10, 80, 0.5)
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_PreLaunch")
			SetState(avalableRackID, "Launching", _CScript.S06610442268839753174928102349857039842())
		else
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_EmptyShot")
		end
	else
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_ShotUnavailable")
	end
end

function GetAvalableRack()
	local result = nil
	local rackToTest = NetProxy.NextRackLaunching or 1

	if IsInStates(rackToTest, "Idle") then
		result = rackToTest
	end

	return result
end

function UseAvalableRack()
	local avalableRack = GetAvalableRack()

	if avalableRack then
		NetProxy.HasAlreadyLaunchedProjectile = true
		NetProxy.NextRackLaunching = 1

		if RemainingProjectilesAmmo ~= -1 then
			this.Racks[avalableRack].RocketInRack = this.Racks[avalableRack].RocketInRack - 1
		end
	end
end

function UpdateDetector()
	if IsMaster() then
		local myMotionMatrix = _EngineFuncs[285](this.SceneMediaIndex, CanonDummy)
		local pointerRayHitBody = nil
		PointerRayHitPoint, pointerRayHitBody = GetObjectDetectedInCone()

		if pointerRayHitBody and _CScript.S056312136831578213000559023498570398(pointerRayHitBody) then
			local pointerRayHitLua = _CScript.S053800167471736753394882023498570(pointerRayHitBody)
			pointerRayHitLua = pointerRayHitLua and (_EngineFuncs[357](pointerRayHitLua, "GetAttachedPlayer") or pointerRayHitLua)
			local targetingMyself = pointerRayHitLua == _EngineFuncs[352](this.World, 44)

			if pointerRayHitLua and not targetingMyself then
				local pointerCrosshairTypeToDisplay = nil

				if LUA_IsFlagPresent(pointerRayHitLua, 4) then
					local playerID = _EngineFuncs[357](pointerRayHitLua, "this", "PlayerID")

					if not _EngineFuncs[357](MAN_PLAYER_INFO, "AreOnSameTeam", playerID, NetProxy.GrabBy) and _EngineFuncs[357](MAN_DETECTION, "IsPlayerDetected", pointerRayHitLua) then
						pointerCrosshairTypeToDisplay = 1
					end
				elseif _EngineFuncs[357](pointerRayHitLua, "HasInteractionWithExplosions") and (not LUA_IsFlagPresent(pointerRayHitLua, 64) or _EngineFuncs[357](MAN_DETECTION, "IsPlayerDetected", pointerRayHitLua)) then
					pointerCrosshairTypeToDisplay = 1
				end

				if pointerCrosshairTypeToDisplay then
					PointerCrosshairTypeToDisplay = pointerCrosshairTypeToDisplay

					SetPointerMemory(pointerRayHitBody)
				end
			end
		end

		if PointerRayHitPlayerBody ~= nil and PointerRayHitPlayerLUA ~= nil then
			local screenMat = _EngineFuncs[285](this.SceneMediaIndex, CanonDummy)
			local objectPos = _EngineFuncs[352](PointerRayHitPlayerLUA, 23) or _FFILocalFuncs[79](PointerRayHitPlayerBody)
			local meToMemorizedPlayerPos = objectPos - screenMat.T
			local outOfCone = false

			if meToMemorizedPlayerPos:Norm() > 0 and this.PointerrayMemoryMaxAngleToKeep < _FFILocalFuncs[126](meToMemorizedPlayerPos, screenMat.J):Norm() then
				outOfCone = true
			end

			if (not pointerRayHitBody or outOfCone) and PointerRayHitMemoryDelay > 0 then
				PointerRayHitMemoryDelay = math.max(PointerRayHitMemoryDelay - _CScript.S0920048163272665575829650234985703984(), 0)

				if PointerRayHitMemoryDelay <= 0 then
					CleanPointerRayMemorizedPlayer()
				end
			end
		end
	end
end

function GetObjectDetectedInCone()
	local hitPoint, hitBody = nil
	local radius = math.tan(this.PointerrayMemoryMaxAngleToKeep) * 11000
	local halfExtent = Vector4(radius, 5500, radius)
	local boxMat = _FFILocalFuncs[150](_EngineFuncs[285](this.SceneMediaIndex, CanonDummy))
	local originMat = boxMat:Clone()
	boxMat.T = boxMat.T + boxMat.J * halfExtent.y
	local scRadius = 20
	local scLen = 1400
	local preQuery = _FFILocalFuncs[43](originMat.T + scLen / 2 * originMat.J, scLen / 2 * originMat.J, scRadius, 10, bit.bor(4, 8388608))
	local preResults = _EngineFuncs[182]()
	local objectDetectedList = {}

	if preResults[preQuery] then
		for i, val in ipairs(preResults[preQuery]) do
			local motionID = val.MediaIndex

			if motionID ~= this.MotionID then
				local lua = _CScript.S053800167471736753394882023498570(motionID)

				if lua and not objectDetectedList[lua] then
					local isFoe = NetProxy.GrabBy and LUA_IsFlagPresent(lua, 4) and not _EngineFuncs[357](MAN_PLAYER_INFO, "AreOnSameTeam", _CScript.S064917547925152843603234023498570398425(LUA_GetNetID(lua)), NetProxy.GrabBy)
					local isInteracting = _EngineFuncs[357](lua, "HasInteractionWithExplosions")

					if isInteracting or isFoe then
						local pos = _EngineFuncs[352](lua, 23) or _FFILocalFuncs[79](motionID)
						local len = (pos - originMat.T):Norm()
						local dir = (pos - originMat.T):Normalize(true)
						objectDetectedList[lua] = {
							MotionID = motionID,
							LUA = lua,
							Dir = dir,
							Dist = len
						}
					end
				end
			end
		end
	end

	local query = _FFILocalFuncs[40](boxMat, halfExtent, 100, bit.bor(4, 8388608))
	local results = _EngineFuncs[182]()

	if results[query] then
		for i, val in ipairs(results[query]) do
			local motionID = val.MediaIndex
			local lua = _CScript.S053800167471736753394882023498570(motionID)

			if lua and not objectDetectedList[lua] then
				local isFoe = NetProxy.GrabBy and LUA_IsFlagPresent(lua, 4) and not _EngineFuncs[357](MAN_PLAYER_INFO, "AreOnSameTeam", _EngineFuncs[357](lua, "this", "PlayerID"), NetProxy.GrabBy)
				local isInteracting = _EngineFuncs[357](lua, "HasInteractionWithExplosions")

				if isInteracting or isFoe then
					local pos = _EngineFuncs[352](lua, 23) or _FFILocalFuncs[79](motionID)
					local posInCone = pos * _FFILocalFuncs[159](originMat)
					local radiusDist = math.sqrt(posInCone.x^2 + posInCone.z^2)
					local wantedRadius = radius * posInCone.y / 11000
					local isInCone = radiusDist <= wantedRadius

					if isInCone then
						local dir = (pos - originMat.T):Normalize()
						local len = (pos - originMat.T):Norm()
						objectDetectedList[lua] = {
							MotionID = motionID,
							LUA = lua,
							Dir = dir,
							Dist = len
						}
					end
				end
			end
		end
	end

	local excludedMotionBase = {}

	if PlayerLUA then
		for _, value in pairs(_EngineFuncs[357](PlayerLUA, "Body_GetAllMotion")) do
			table.insert(excludedMotionBase, value)
		end

		local headcol = _EngineFuncs[352](PlayerLUA, 11)

		if headcol then
			local handcol = _EngineFuncs[352](PlayerLUA, 9)
			local torsocol = _EngineFuncs[352](PlayerLUA, 12)

			table.insert(excludedMotionBase, handcol[2])
			table.insert(excludedMotionBase, handcol[1])
			table.insert(excludedMotionBase, headcol)
			table.insert(excludedMotionBase, torsocol)
		end
	end

	table.insert(excludedMotionBase, this.MotionID)

	local subQuery = {}

	for objectKey, object in pairs(objectDetectedList) do
		if not _EngineFuncs[357](object.LUA, "GetMotionsRepresentingPlayer") then
			local excludedMotion = {
				object.MotionID
			}
		end

		for _, value in pairs(excludedMotionBase) do
			table.insert(excludedMotion, value)
		end

		subQuery[objectKey] = _EngineFuncs[191](originMat.T, object.Dir, object.Dist, excludedMotion, 1, 4294967295.0, bit.bor(1073741824, 2097152, 2))
	end

	local bestInput = nil
	local subResults = _EngineFuncs[182]()

	for objectKey, objInfos in pairs(objectDetectedList) do
		if not subResults[subQuery[objectKey]] and (not bestInput or objInfos.Dist < bestInput.Dist) then
			bestInput = objInfos
		end
	end

	if bestInput then
		hitBody = bestInput.MotionID
	end

	return hitPoint, hitBody
end

function RefreshGoThroughPointerRayList()
	PointerRayGoThroughMotionIDs = GetProjectileNonExplosionTriggerableMotionIDs()
end

function SetPointerRayActive(set)
	NetProxy.PointerRayIsActive = set
end

function SetPointerMemory(playerMotionIdToMemorize)
	if PointerRayHitPlayerBody ~= playerMotionIdToMemorize then
		local lua = playerMotionIdToMemorize and _CScript.S053800167471736753394882023498570(playerMotionIdToMemorize)
		lua = lua and (_EngineFuncs[357](lua, "GetAttachedPlayer") or lua)

		if PointerRayHitPlayerBody ~= nil and lua then
			UnregisterDeathCB(lua)
		end

		PointerRayHitPlayerBody = playerMotionIdToMemorize

		if PointerRayHitPlayerLUA ~= lua then
			CrosshairTimer = 0
			PointerRayHitPlayerLUA = lua

			if PointerRayHitPlayerBody ~= nil and lua then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_RocketLauncher_Rocket_Aimed")

				LockedTimer = 0
			end
		end

		if PointerRayHitPlayerBody ~= nil and lua then
			SetState("Visor", "Locked")
			RegisterDeathCB(lua, "CleanPointerRayMemorizedPlayer")
		end
	end

	PointerRayHitMemoryDelay = PointerRayHitPlayerBody ~= nil and this.PointerrayMemoryDuration or 0
end

function CleanPointerRayMemorizedPlayer()
	PointerRayHitPlayerBody = nil
	PointerRayHitPlayerLUA = nil
	PointerRayHitMemoryDelay = 0
	PointerCrosshairTypeToDisplay = nil

	SetState("Visor", "NotLocked")
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) / (factor + dt)
end

function IsArmoryWatchForbidden()
	return true
end

local CurrentAnim = nil

function SetAnim(id, pos, blend)
	CurrentAnim = {
		id = id,
		pos = pos,
		blend = blend
	}
end

function UpdateAnim()
	if CurrentAnim then
		local t = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, CurrentAnim.id) * (CurrentAnim.pos or 1)

		_FFILocalFuncs[222](this.SceneMediaIndex, CurrentAnim.id, 0, t, CurrentAnim.blend or 0)
	end
end

AddAnims = {}

function AnimAddSet(animIndex, factor)
	local time = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, animIndex) * factor

	if not IsAddAnimPlayed(animIndex) then
		AnimAdd(animIndex, false, 0, 0)
	end

	local anim = AddAnims[animIndex]
	anim.Time = time
	anim.IsFinished = false

	_FFILocalFuncs[222](this.SceneMediaIndex, animIndex, 0, time + 1, anim.Blend)
	_EngineFuncs[286](this.SceneMediaIndex)
end

function AnimAdd(animIndex, loop, blend, speedFactor)
	AddAnims[animIndex] = {
		IsFinished = false,
		Time = 0,
		Length = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, animIndex),
		Loop = loop,
		Blend = blend,
		SpeedFactor = speedFactor
	}
end

function HasAddAnim()
	return #AddAnims > 0
end

function IsAddAnimPlayed(animIndex)
	return AddAnims[animIndex] ~= nil
end

function AnimAddUpdate()
	for animIndex, anim in pairs(AddAnims) do
		if not anim.IsFinished then
			anim.Time = anim.Time and math.min(anim.Length, anim.Time + anim.SpeedFactor * _CScript.S0920048163272665575829650234985703984()) or 0
		end

		_FFILocalFuncs[222](this.SceneMediaIndex, animIndex, 0, anim.Time, anim.Blend)
		_EngineFuncs[286](this.SceneMediaIndex)

		if not anim.IsFinished and anim.Time == anim.Length then
			if anim.Loop then
				anim.Time = 0
			else
				anim.IsFinished = true
			end
		end
	end
end

function ClearAllAddAnim()
	AddAnims = {}
end

function ClearAllRackAddAnim(rackID)
	ClearAddAnim(this.Racks[rackID].AnimIndexes.Launch)
	ClearAddAnim(this.Racks[rackID].AnimIndexes.Fold)
	ClearAddAnim(this.Racks[rackID].AnimIndexes.Unfold)
end

function ClearAddAnim(animIndex)
	AddAnims[animIndex] = nil
end

function FinishedAnim(animIndex)
	return anim and anim.IsFinished
end
