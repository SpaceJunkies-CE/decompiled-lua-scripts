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
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_WIDGET.LUA")
dofile(".\\LUA\\AI\\LIB_TRAIL_PICKUP.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_SIMPLEANIM.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_EXPLOSIONS.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_QUALITY_LEVEL.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

function LogOutD(...)
	return
end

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

local trails = {}
local CoinsTrails = {}
local handSide = 1
local trailorigin = nil
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
MANNET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_HOVER_UI = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HOVER_UI.LUA")
MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
MAN_PROGRESSION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PROGRESSION.LUA")
CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
GiftLightShader = _EngineFuncs[292]([[
	float4 camPos;
	if (input.InstanceID & 1) camPos = cameraTRight;  
	else camPos = cameraTLeft;

	float2 uv = TexCoord;
	uv.y += FBX_vector1.w;
	float3 dir = WorldPos.xyz - camPos;
	float l = length(dir);
	if (l > 0)
		dir /= l;
	float angleAtt = pow(abs(dot(dir,PosNormale)),0.5);
	float intensity = 2;

	// Depth transparence
	float OoZDepth = LOAD(tx7, TargetCoord).x;
	float ZDepth = rcp(OoZDepth + 0.00000001);
	float deltaZ = ZDepth - ScreenPos.z;
	float ZSensibility = FBX_vector1.z;
	intensity *= saturate(ZSensibility * deltaZ);

	// Near transparence
	float NearSensibility = 1.0 / 100.0;
	intensity *= saturate(ScreenPos.z * NearSensibility);

	float4 CC = FETCH3_A(tx0,float3(uv,0)) * FBX_vector0 * VertexCol;
	CC.w = FETCH3_A(tx2,float3(uv,0)).z * FBX_vector0.w;
	CC.xyz = pow(CC.xyz, 2.2f);
//	CC.w *= smoothstep(FBX_vector1.x, FBX_vector1.y, angleAtt) * intensity;
	CC.w *= angleAtt * intensity;
	CC.w = pow(CC.w, 2.2f);

    // For Add alpha. (with alphapremult)
	CC.xyz *= CC.w;
//	CC.xyz = float3(1,0,0);
	CC.w = 0;

	RETURN(CC);
]])
local GiftSpark_GlobalDesc = {
	UseFifo = true,
	MaxParticles = 256,
	UniqueId = "GiftSpark",
	BaseName = "GiftSpark" .. _CScript.S03770792633994897650922102349857039842514()
}
local GiftSpark_EmissionDesc = {
	SpeedRadial = 0,
	ParticlesPerSecond = 0,
	InitRadiusVariance = 1,
	SpeedVariance = 0,
	InitAngle = 0,
	SpeedVarianceAnyDir = 0,
	Type = 0,
	ParticlesPerSecondVariance = 0,
	InitRadius = 1,
	ParticleLifetimeVariance = 500,
	InitAngleVariance = 180,
	Speed = 0.01,
	InitSizeVariance = 0,
	ParticleLifetime = 1000,
	InitSize = 10,
	Position = Vector4(),
	InitColor = Vector4(0.7, 0.5, 0.25, 1)
}
local GiftSpark_SimulationDesc = {
	{
		Type = 8,
		Intensity = Vector4(0, 0, 0, 0),
		Variance = Vector4(0.0015, 0.0015, 0.0015, 0)
	},
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1),
		Mid = Vector4(1, 1, 1, 1),
		End = Vector4(1, 1, 1, 0)
	},
	{
		End = 5,
		Mid = 5,
		Start = 5,
		Type = 16
	}
}
local GiftSpark_RenderingDesc = {
	CPLDiffuseFactor = 0,
	GammaFactorAlpha = 2.2,
	ToneMapFactor = 20,
	GammaFactorRGB = 2.2,
	DepthSensibility = 0.05,
	RenderingMode = 1,
	ForceNoSorting = false,
	DrawOrder = 1,
	TxaDuration = -1
}
IsBoxActive = false
local IntelIndex = nil
local HP = 0
local DamageInfos = {
	Damages = 0,
	Strength = 0,
	Type = "explosion"
}
local ParticlesParamsOverride = {
	MaxParticles = 64,
	ParticlesEndSize = 1,
	SelfIllumStrength = 0.3,
	ParticlesStartSize = 2,
	ParticlesEndColor = Vector4(1, 1, 0.60000002384186, 0),
	ParticlesStartColor = Vector4(1, 1, 0.60000002384186, 1)
}

function PreloadAI(object)
	this = object
	EXPLODES = MEDIA_Preload(".\\LUA\\OBJECTS\\EXPLODES.LUA")
	GraphicLists = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
	ScaleCrv = MEDIA_Preload("./DATA/CURVES/SCALE_BARREL.crv")
	InnerTreasureTexture = MEDIA_Preload("./DATA/ASSETS/GPE/LootBox/Card/SuprizeCard_basecolor.PNG")
	InnerTreasureTexture_norm = MEDIA_Preload("./DATA/ASSETS/GPE/LootBox/Card/SuprizeCard_normal.PNG")
	NeutralNormal = MEDIA_Preload("./DATA/ASSETS/TextureBank/Colours/neutral_NM.png")
	GiftIcon = MEDIA_Preload(".\\DATA\\Assets\\UI\\Menu\\Gift.png")
	IconNew = MEDIA_Preload(".\\DATA\\Assets\\UI\\NewIcon.png")
	IconCoin = MEDIA_Preload(".\\DATA\\Assets\\UI\\Menu\\Coin.png")
	LightConeFbx = MEDIA_Preload("./DATA/Assets/GPE/LootBox/LightCone.FBX")
	PARTICLES_NEW = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\PARTICLES_NEW.LUA")
	GiftSpark_RenderingDesc.Visual = MEDIA_Preload("./DATA/MAPS/Blured_Circle.tga")

	MEDIA_Preload(".\\DATA\\Assets\\GPE\\LootBox\\CubeShield.FBX")
	MEDIA_Preload(".\\DATA\\Assets\\GPE\\LootBox\\CoinsCloudRotate.FBX")
	MEDIA_Preload(".\\DATA\\Assets\\GPE\\LobbyPod\\ArrowTriangle.png")
	MEDIA_Preload(".\\DATA\\Assets\\Characters\\PLUG\\PLUG_head.FBX")
	PreloadExplosions()
	PreloadTrail()

	return MediasToPreload
end

local ClaimedGiftInstances = {}

function NewBox(rewardsCount, sceneMediaIndex, motionMediaIndex, motionShapeIndex)
	local self = {
		SceneMediaIndex = sceneMediaIndex,
		MotionMediaIndex = motionMediaIndex,
		MotionShapeIndex = motionShapeIndex,
		MotionShapeID = _CScript.S0548105686626940524776540234985703984(motionMediaIndex, motionShapeIndex),
		RewardsCount = rewardsCount,
		CoreDescriptors = {},
		GoldPartObjectIndex = {},
		IsCreated = nil
	}

	if self.RewardsCount == 1 then
		table.insert(self.CoreDescriptors, {
			ObjectIndex = _EngineFuncs[272](sceneMediaIndex, "Lootbox1_Core")
		})
	elseif self.RewardsCount == 2 then
		table.insert(self.CoreDescriptors, {
			ObjectIndex = _EngineFuncs[272](sceneMediaIndex, "Lootbox2_Core")
		})
		table.insert(self.CoreDescriptors, {
			ObjectIndex = _EngineFuncs[272](sceneMediaIndex, "Lootbox2_Core001")
		})
	elseif self.RewardsCount == 4 then
		table.insert(self.CoreDescriptors, {
			ObjectIndex = _EngineFuncs[272](sceneMediaIndex, "Lootbox4_Core")
		})
		table.insert(self.CoreDescriptors, {
			ObjectIndex = _EngineFuncs[272](sceneMediaIndex, "Lootbox4_Core001")
		})
		table.insert(self.CoreDescriptors, {
			ObjectIndex = _EngineFuncs[272](sceneMediaIndex, "Lootbox4_Core002")
		})
		table.insert(self.CoreDescriptors, {
			ObjectIndex = _EngineFuncs[272](sceneMediaIndex, "Lootbox4_Core003")
		})
	end

	local objectsCount = _CScript.S08081604352425379654006602349857039842514(sceneMediaIndex)

	for objectIndex = 0, objectsCount - 1 do
		local parentObjectIndex = _EngineFuncs[287](sceneMediaIndex, objectIndex)

		for _, v in pairs(self.CoreDescriptors) do
			if parentObjectIndex == v.ObjectIndex then
				table.insert(self.GoldPartObjectIndex, objectIndex)
			end
		end
	end

	for _, v in pairs(self.CoreDescriptors) do
		_FFILocalFuncs[103](sceneMediaIndex, v.ObjectIndex, true, true)
	end

	_CScript.S0625046128640765897573080234985703984251463252784819949(self.MotionShapeID, false)
	_CScript.S0627150913714383944436520234985703984251463252784819949573(self.MotionShapeID, false)

	function self.Create()
		if self.IsCreated then
			return
		end

		for k, v in ipairs(self.CoreDescriptors) do
			v.LightConeFbx = _CScript.S04260337395015127791801002349857("./DATA/Assets/GPE/LootBox/LightCone.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. self.RewardsCount .. k .. "]UNIC")
		end

		for _, v in pairs(self.GoldPartObjectIndex) do
			_FFILocalFuncs[213](self.SceneMediaIndex, v, 3, Vector4(1, 0.1, 0, 0))
		end

		self.IsCreated = true
	end

	function self.Destroy()
		if not self.IsCreated then
			return
		end

		for _, v in pairs(self.CoreDescriptors) do
			if v.SparkId then
				_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", v.SparkId)
			end

			_EngineFuncs[296](v.LightConeFbx)
		end

		self.CoreDescriptors = {}
		self.IsCreated = nil
	end

	function self.Show()
		for _, v in pairs(self.CoreDescriptors) do
			_FFILocalFuncs[103](self.SceneMediaIndex, v.ObjectIndex, false, true)
		end

		_CScript.S0625046128640765897573080234985703984251463252784819949(self.MotionShapeID, true)
		_CScript.S0627150913714383944436520234985703984251463252784819949573(self.MotionShapeID, true)
	end

	function self.Hide()
		for _, v in pairs(self.CoreDescriptors) do
			_FFILocalFuncs[103](self.SceneMediaIndex, v.ObjectIndex, true, true)
		end

		_CScript.S0625046128640765897573080234985703984251463252784819949(self.MotionShapeID, false)
		_CScript.S0627150913714383944436520234985703984251463252784819949573(self.MotionShapeID, false)
	end

	function self.SparkExplode()
		if not self.IsCreated then
			return
		end

		for _, v in pairs(self.CoreDescriptors) do
			if v.SparkId then
				local boxMatrix = _EngineFuncs[285](self.SceneMediaIndex, v.ObjectIndex)
				GiftSpark_EmissionDesc.Position = boxMatrix.T
				GiftSpark_EmissionDesc.ParticleToSpawn = 200

				_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", v.SparkId, GiftSpark_EmissionDesc)
			end
		end
	end

	function self.LightUpdate(dt, deathRatio, explodeRatio)
		if not self.IsCreated then
			return
		end

		for _, v in pairs(self.CoreDescriptors) do
			if v.IsLightInit then
				v.LightConeTimer = v.LightConeTimer + dt * 0.001 * (this.LightScrollSpeed + 0.2 * deathRatio)

				if v.LightConeTimer > 512 then
					v.LightConeTimer = v.LightConeTimer - 512
				end

				local lum = 0.3 + 0.4 * deathRatio

				_FFILocalFuncs[213](v.LightConeFbx, 1, 1, Vector4(0, 1, 0.1, v.LightConeTimer))
				_FFILocalFuncs[213](v.LightConeFbx, 1, 0, Vector4(this.LightColor.x * lum, this.LightColor.y * lum, this.LightColor.z * lum, this.LightColor.w))

				local boxMatrix = _EngineFuncs[285](self.SceneMediaIndex, v.ObjectIndex)

				_EngineFuncs[286](v.LightConeFbx, boxMatrix)
				AddFBXToScene(v.LightConeFbx)

				local flareLum = (0.05 + 0.1 * deathRatio * explodeRatio) * 0.2

				AddLensFlare(_FFILocalFuncs[211](Vector4(flareLum, flareLum, flareLum, 1), this.LensFlareColor), boxMatrix.T)
				AddKeyLight(self.SceneMediaIndex, 2, Vector4(0, 0, 1, 0), boxMatrix.T, 0.4 * Vector4(1, 1, 1, 0), 100, false, false, 1, 1, true)
				AddKeyLight(self.SceneMediaIndex, 2, Vector4(0, 0, 1, 0), boxMatrix.T + 150 * Vector4(3, 3, 2, 0):Normalize(), 0.4 * Vector4(1, 1, 1, 0), 150, false, false, 0, 1, true)
				AddKeyLight(self.SceneMediaIndex, 2, Vector4(0, 0, 1, 0), boxMatrix.T + 150 * Vector4(-3, -3, 2, 0):Normalize(), 0.4 * Vector4(1, 1, 1, 0), 150, false, false, 0, 1, true)
			elseif _CScript.S0427097092706268675145110234985703984251(v.LightConeFbx) then
				_CScript.S08620667089072943714790102349857039842514632527(v.LightConeFbx, 1, GiftLightShader, Shader_Transp)
				_FFILocalFuncs[105](v.LightConeFbx, 0, 2)

				local lum = 1

				_FFILocalFuncs[213](v.LightConeFbx, 1, 0, Vector4(this.LightColor.x * lum, this.LightColor.y * lum, this.LightColor.z * lum, this.LightColor.w))
				_CScript.S079415460045239319249421023498570398425146(v.LightConeFbx, true)

				v.LightConeTimer = 0
				v.IsLightInit = true
			end
		end
	end

	return self
end

function NewGift(giftData, giftIndex, position)
	local self = {
		RewardType = giftData.goodyType,
		RewardID = giftData.goodyId,
		IsDuplicate = giftData.isDuplicate,
		Cashback = giftData.cashback
	}
	self.RewardDbElement = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", self.RewardType, self.RewardID)
	self.CurrentState = 0
	self.LocalMatrix = _FFILocalFuncs[151](position)
	self.GlobalMatrix = Matrix()
	self.WidgetInstance = nil
	self.RevealTime = nil
	self.PickerNetID = nil
	self.IntelIndex = nil
	self.QualityLvl = self.RewardDbElement.ShopInfo and self.RewardDbElement.ShopInfo.QualityLvl
	self.QualityColor = QUALITY_LEVEL_GetColor(self.QualityLvl)
	self.QualityLocId = QUALITY_LEVEL_GetLocId(self.QualityLvl)
	local qualityTextColor = self.QualityColor * 2.5
	local pickupCubeFbxWidget = {
		Label = "PickupCube",
		WidgetType = "Fbx",
		PreUITransparency = true,
		AnchorScale = 250,
		FbxPath = ".\\DATA\\Assets\\GPE\\LootBox\\CubeShield.FBX",
		AnchorAngle = Vector4(-math.pi * 0.5),
		UseShaderNames = {
			{
				Name = "Pickup",
				ObjectIndexOrName = "Box001"
			}
		},
		UseShaderParams = {
			{
				Index = 0,
				ObjectIndexOrName = "Box001",
				Value = this.PickupColor * 2
			},
			{
				Index = 4,
				ObjectIndexOrName = "LevelMark",
				Value = self.QualityColor
			}
		}
	}
	local qualityTextFront = {
		FontSize = 140,
		WidgetType = "Text",
		Label = "QualityTextFront",
		SelfIllum = 0.05,
		OutlineSize = 0,
		NoBackface = true,
		IsLocalized = true,
		Text = self.QualityLocId,
		Color = qualityTextColor,
		LocalPosition = Vector4(0, -90, 130),
		BoxSize = Vector2(200, 50)
	}
	local qualityTextBack = {
		WidgetType = "Text",
		Label = "QualityTextBack",
		FontSize = 140,
		SelfIllum = 0.05,
		NoBackface = true,
		OutlineSize = 0,
		IsLocalized = true,
		Text = self.QualityLocId,
		Color = qualityTextColor,
		LocalPosition = Vector4(0, -90, -130),
		LocalAngle = Vector4(0, math.pi),
		BoxSize = Vector2(200, 50)
	}
	local pickupFbxWidget = {
		Label = "Pickup",
		WidgetType = "Base",
		SubWidgets = {
			pickupCubeFbxWidget,
			qualityTextFront,
			qualityTextBack
		}
	}
	local coinsFbxWidget = {
		Label = "Coins",
		WidgetType = "Base",
		IsVisible = false,
		SubWidgets = {
			{
				FontSize = 150,
				WidgetType = "Text",
				Text = "ARMORY_Duplicate",
				Label = "DuplicateText",
				NoBackface = true,
				SelfIllum = 0.05,
				IsLocalized = true,
				LocalPosition = Vector4(0, -60),
				BoxSize = Vector2(200, 50)
			},
			{
				FontSize = 150,
				WidgetType = "Text",
				Label = "CachbackText",
				SelfIllum = 0.05,
				NoBackface = true,
				Alignment = 0,
				Text = tostring(self.Cashback),
				LocalPosition = Vector4(-90, -90),
				LocalAngle = Vector4(0, math.pi),
				BoxSize = Vector2(200, 100)
			},
			{
				WidgetType = "Image",
				SelfIllum = 0.05,
				Label = "CoinIcon",
				NoBackface = true,
				TextureName = ".\\DATA\\Assets\\UI\\Menu\\Coin.png",
				ImageHeight = 50,
				LocalPosition = Vector4(40, -65),
				LocalAngle = Vector4(0, math.pi)
			},
			{
				WidgetType = "Image",
				SelfIllum = 0.05,
				Label = "Arrow",
				TextureName = ".\\DATA\\Assets\\GPE\\LobbyPod\\ArrowTriangle.png",
				ImageHeight = 40,
				LocalPosition = Vector4(0, -25),
				LocalAngle = Vector4(0, 0, -math.pi * 0.5)
			}
		}
	}
	local lightWidget = {
		WidgetType = "Light",
		Radius = 180,
		Label = "Light",
		OffsetToCameraDir = 140,
		LocalPosition = Vector4(),
		Color = Vector4(1, 1, 1, 1) * 0.5
	}
	local tweenData = {
		Show = {
			Time = 1,
			Keys = {
				Scale = {
					0,
					1,
					{
						"EaseOutElastic"
					}
				}
			}
		},
		Pick = {
			Time = 0.25,
			Keys = {
				Scale = {
					1,
					0,
					{
						"EaseInBack",
						3
					}
				}
			}
		},
		Coins = {
			Type = "Multiple",
			Tweens = {
				{
					Time = 0.15,
					Element = "Content",
					Keys = {
						Scale = {
							1,
							0.6,
							{
								"EaseInCubic"
							}
						},
						Translate = {
							Vector4(),
							Vector4(0, 50),
							{
								"EaseInCubic"
							}
						}
					}
				},
				{
					Time = 0.15,
					Element = "Coins",
					Keys = {
						Scale = {
							0,
							1,
							{
								"EaseOutExpo"
							}
						}
					},
					Tags = {
						Visible = true
					}
				},
				{
					Element = "Pickup/QualityTextFront",
					Time = 0.15,
					Keys = {
						Scale = {
							1,
							0,
							{
								"EaseInCubic"
							}
						}
					},
					TagsEnd = {
						Visible = false
					}
				},
				{
					Element = "Pickup/QualityTextBack",
					Time = 0.15,
					Keys = {
						Scale = {
							1,
							0,
							{
								"EaseInCubic"
							}
						}
					},
					TagsEnd = {
						Visible = false
					}
				}
			}
		}
	}
	local scale = 0.8
	local pcardSelfIllum = 0.035

	if self.RewardType == "CardIcons" then
		local texturePath = self.RewardDbElement.TexturePath
		local contentWidget = {
			Label = "Content",
			WidgetType = "Base",
			SubWidgets = {
				{
					WidgetType = "Image",
					NoBackface = true,
					Label = "Image",
					ImageHeight = 100,
					TextureName = texturePath,
					SelfIllum = pcardSelfIllum
				},
				{
					WidgetType = "Image",
					NoBackface = true,
					Label = "ImageBackface",
					ImageHeight = 100,
					TextureName = texturePath,
					SelfIllum = pcardSelfIllum,
					LocalAngle = Vector4(0, math.pi)
				}
			}
		}
		local widgetData = {
			WidgetType = "Base",
			IsVisible = false,
			LocalScale = Vector4(scale, scale, scale),
			SubWidgets = {
				pickupFbxWidget,
				contentWidget,
				self.IsDuplicate and coinsFbxWidget or nil
			},
			TweensData = tweenData
		}
		self.WidgetInstance = WIDGET_FactoryWidget(widgetData, nil, false)
	elseif self.RewardType == "CardBackgrounds" then
		local texturePath = self.RewardDbElement.TexturePath
		local contentWidget = {
			Label = "Content",
			WidgetType = "Base",
			SubWidgets = {
				{
					WidgetType = "Image",
					NoBackface = true,
					Label = "Image",
					ImageHeight = 60,
					TextureName = texturePath,
					SelfIllum = pcardSelfIllum
				},
				{
					WidgetType = "Image",
					NoBackface = true,
					Label = "ImageBackface",
					ImageHeight = 60,
					TextureName = texturePath,
					SelfIllum = pcardSelfIllum,
					LocalAngle = Vector4(0, math.pi)
				}
			}
		}
		local widgetData = {
			WidgetType = "Base",
			IsVisible = false,
			LocalScale = Vector4(scale, scale, scale),
			SubWidgets = {
				pickupFbxWidget,
				contentWidget,
				self.IsDuplicate and coinsFbxWidget or nil
			},
			TweensData = tweenData
		}
		self.WidgetInstance = WIDGET_FactoryWidget(widgetData, nil, false)
	elseif self.RewardType == "EquipmentSkins" then
		local equipmentDbElement = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", self.RewardDbElement.EquipmentID)
		local fbxWidgetData = equipmentDbElement.FbxWidgetData
		fbxWidgetData.WidgetType = "Fbx"
		fbxWidgetData.SkinID = self.RewardDbElement.SkinID
		fbxWidgetData.LocalScale = Vector4(4, 4, 4) * (equipmentDbElement.ArmoryScale or 1)
		local contentWidget = {
			Label = "Content",
			WidgetType = "Base",
			SubWidgets = {
				lightWidget,
				fbxWidgetData
			}
		}
		local widgetData = {
			WidgetType = "Base",
			IsVisible = false,
			LocalScale = Vector4(scale, scale, scale),
			SubWidgets = {
				pickupFbxWidget,
				contentWidget,
				self.IsDuplicate and coinsFbxWidget or nil
			},
			TweensData = tweenData
		}
		self.WidgetInstance = WIDGET_FactoryWidget(widgetData, nil, false)
	elseif self.RewardType == "Plugs" then
		local contentWidget = {
			Label = "Content",
			WidgetType = "Base",
			SubWidgets = {
				lightWidget,
				{
					WidgetType = "Fbx",
					Label = "FbxPlug",
					FbxPath = ".\\DATA\\Assets\\Characters\\PLUG\\PLUG_head.FBX",
					PlugIDs = {
						self.RewardID
					},
					LocalPosition = Vector4(0, -50),
					LocalAngle = Vector4(-math.pi * 0.5),
					LocalScale = Vector4(5, 5, 5)
				}
			}
		}
		local widgetData = {
			WidgetType = "Base",
			IsVisible = false,
			LocalScale = Vector4(scale, scale, scale),
			SubWidgets = {
				pickupFbxWidget,
				contentWidget,
				self.IsDuplicate and coinsFbxWidget or nil
			},
			TweensData = tweenData
		}
		self.WidgetInstance = WIDGET_FactoryWidget(widgetData, nil, false)
	elseif self.RewardType == "CharacterMeshes" then
		local contentWidget = {
			Label = "Content",
			WidgetType = "Base",
			SubWidgets = {
				lightWidget,
				{
					WidgetType = "Puppet",
					Label = "Puppet",
					CharacterMeshID = self.RewardID,
					LocalPosition = Vector4(0, -100),
					LocalAngle = Vector4(-math.pi * 0.5),
					LocalScale = Vector4(1, 1, 1)
				}
			}
		}
		local widgetData = {
			WidgetType = "Base",
			IsVisible = false,
			LocalScale = Vector4(scale, scale, scale),
			SubWidgets = {
				pickupFbxWidget,
				contentWidget,
				self.IsDuplicate and coinsFbxWidget or nil
			},
			TweensData = tweenData
		}
		self.WidgetInstance = WIDGET_FactoryWidget(widgetData, nil, false)

		self.WidgetInstance.WidgetBinding.GetSubWidgetByLabelPath("Content/Puppet").SetSourcePlayerLua(PID_GetLua(this.PlayerID))
	else
		self.WidgetInstance = WIDGET_FactoryWidget({
			WidgetType = "Base",
			TweensData = {}
		})
	end

	function self.Create()
		self.WidgetInstance.Create()

		self.IsCreated = true
	end

	function self.Destroy(fromLuaEnd)
		if self.HasTmpCoins and not fromLuaEnd then
			_EngineFuncs[356](MAN_PROGRESSION, "AddTmpCoins", self.Cashback, _CScript.S03770792633994897650922102349857039842514())

			self.HasTmpCoins = nil
		end

		self.RemoveIntel()
		self.WidgetInstance.Destroy()

		self.IsCreated = nil
	end

	function self.OnRefreshGoodies()
		if self.IsCreated and self.Cashback and self.Cashback ~= 0 and this.PlayerID == PID_GetRealLocalPlayerID() then
			_EngineFuncs[356](MAN_PROGRESSION, "RemoveTmpCoins", self.Cashback, _CScript.S03770792633994897650922102349857039842514())

			self.HasTmpCoins = true
		end
	end

	function self.UpdateState(dt)
		if self.CurrentState == 1 then
			local boost = math.max(1 - self.RevealTime / 2, 0)
			local speed = 1.5 + boost^2 * 15

			_EngineFuncs[303](self.LocalMatrix, Vector4(0, 1, 0, 0) * dt * speed)

			self.RevealTime = self.RevealTime + dt

			if self.PickerNetID and (not LastPickTimestamp or _CScript.S09231836102136961342571202349857039() - LastPickTimestamp > 200) then
				self.CurrentState = 2

				self.WidgetInstance.WidgetTweener.Play("Pick")
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Gpe_Gift_Grab")

				local playerLua = _EngineFuncs[162](self.PickerNetID)

				if playerLua then
					if self.IsDuplicate then
						SpawnCoinsTrail(playerLua, self.WidgetInstance.WidgetBinding.GlobalMatrix)
					else
						SpawnTrail(playerLua, self.GlobalMatrix.T, self.QualityColor)
					end
				end

				if self.HasTmpCoins then
					_EngineFuncs[356](MAN_PROGRESSION, "AddTmpCoins", self.Cashback, _CScript.S03770792633994897650922102349857039842514())

					self.HasTmpCoins = nil
				end

				self.RemoveIntel()

				LastPickTimestamp = _CScript.S09231836102136961342571202349857039()
			end
		elseif self.CurrentState == 2 and self.WidgetInstance.WidgetTweener.IsCompleted("Pick") then
			self.CurrentState = 3
			self.WidgetInstance.WidgetBinding.LocalIsVisible = false
		end

		self.WidgetInstance.UpdateState(dt)
	end

	function self.UpdateMatrix(parentMatrix)
		self.GlobalMatrix = self.LocalMatrix * parentMatrix

		self.WidgetInstance.UpdateMatrix(self.GlobalMatrix)
	end

	function self.Show()
		if not self.PickerNetID then
			self.CurrentState = 1
			self.RevealTime = 0
			self.WidgetInstance.WidgetBinding.LocalIsVisible = true

			self.WidgetInstance.WidgetTweener.Play("Show")
		end
	end

	function self.TryPick(playerLua, playerMatrix)
		if self.CurrentState == 1 and not self.PickerNetID then
			local dist = (playerMatrix.T - self.GlobalMatrix.T):Norm()

			if self.IsWaitingPlayerExit then
				if dist > 500 or self.RevealTime > 3 then
					if self.IsDuplicate and not self.IsTransformedToCoins then
						self.WidgetInstance.WidgetTweener.Play("Coins")

						self.IsTransformedToCoins = true
						local fbxWidget = self.WidgetInstance.WidgetBinding.GetSubWidgetByLabelPath("Pickup/PickupCube")

						fbxWidget.SetAnim(0, 20)
					end

					self.IsWaitingPlayerExit = nil
				end
			elseif dist < 500 then
				if self.RevealTime < 0.5 then
					self.IsWaitingPlayerExit = true
				else
					self.PickerNetID = LUA_GetNetID(playerLua)
				end
			elseif self.IsDuplicate and dist < 1000 and self.RevealTime > 0.5 and not self.IsTransformedToCoins then
				self.WidgetInstance.WidgetTweener.Play("Coins")

				self.IsTransformedToCoins = true
				local fbxWidget = self.WidgetInstance.WidgetBinding.GetSubWidgetByLabelPath("Pickup/PickupCube")

				fbxWidget.SetAnim(0, 20)
			end
		end
	end

	function self.Hide()
		self.RemoveIntel()

		self.CurrentState = 0
		self.WidgetInstance.WidgetBinding.LocalIsVisible = false
	end

	function self.AddIntel()
		if not self.IntelIndex and this.PlayerID == PID_GetRealLocalPlayerID() then
			local fbxWidget = self.WidgetInstance.WidgetBinding.GetSubWidgetByLabel("Fbx")

			if fbxWidget and fbxWidget.MeshMediaIndex then
				self.IntelIndex = _EngineFuncs[359](MAN_INTEL, "RegisterIntel", {
					ObjectIDX = 0,
					SceneIDX = fbxWidget.MeshMediaIndex,
					WorldOffset = Vector4(0, 0, 50),
					Text = LOC("GIFT_PICKUP"),
					OutOfViewIcon = GiftIcon
				})
			end
		end
	end

	function self.RemoveIntel()
		if self.IntelIndex then
			_EngineFuncs[359](MAN_INTEL, "UnregisterIntel", self.IntelIndex, 0)

			self.IntelIndex = nil
		end
	end

	return self
end

function NewCoinsTrail(originMatrix, playerLua)
	local self = {
		OriginMatrix = originMatrix,
		PlayerLua = playerLua,
		BonesLocalMatrix = {},
		CoinsFbx = nil,
		IsFbxSetup = false,
		Timelife = 0,
		TargetOffset = Vector4(-7, -15, -70)
	}

	function self.Create()
		CoinsTrailsUID = CoinsTrailsUID == nil and 0 or CoinsTrailsUID + 1
		self.CoinsFbx = _CScript.S04260337395015127791801002349857(".\\DATA\\Assets\\GPE\\LootBox\\CoinsCloudRotate.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. CoinsTrailsUID .. "]UNIC")
	end

	function self.Destroy()
		if self.CoinsFbx then
			_EngineFuncs[296](self.CoinsFbx)
		end
	end

	function self.UpdateState(dt)
		if self.CoinsFbx then
			if not self.IsFbxSetup then
				if _CScript.S0427097092706268675145110234985703984251(self.CoinsFbx) then
					local matrix = self.OriginMatrix:Clone()
					matrix = _FFILocalFuncs[153](matrix, "I", -math.pi * 0.5) * 30

					_EngineFuncs[286](self.CoinsFbx, matrix)

					local bonesGlobalMatrix = {}
					local bonesCount = _CScript.S08081604352425379654006602349857039842514(self.CoinsFbx)

					for i = 1, bonesCount - 1 do
						table.insert(bonesGlobalMatrix, _EngineFuncs[285](self.CoinsFbx, i))
					end

					local headMatrix = _EngineFuncs[352](self.PlayerLua, 7)

					if headMatrix then
						headMatrix.T = headMatrix.T + headMatrix * self.TargetOffset

						_EngineFuncs[286](self.CoinsFbx, headMatrix)

						for k, v in pairs(bonesGlobalMatrix) do
							_CScript.S08550122798525662615856702349857039842514(self.CoinsFbx, k, v)
							table.insert(self.BonesLocalMatrix, _FFILocalFuncs[97](self.CoinsFbx, k))
						end
					end

					self.IsFbxSetup = true
				end
			else
				local isCompleted = true
				self.Timelife = self.Timelife + dt

				for k, v in pairs(self.BonesLocalMatrix) do
					local matrix = v:Clone()
					local duration = k * 0.04
					local cursor = self.Timelife / duration

					if cursor > 1 then
						_FFILocalFuncs[103](self.CoinsFbx, k, true)
					else
						matrix.T = EaseLinear(cursor, v.T, -v.T, 1)
						matrix.T.w = 1
						local scale = math.max(0.35, 1 - EaseOutCubic(cursor, 0, 1, 1))

						_CScript.S0856056368962943671936970234985703984251(self.CoinsFbx, k, matrix * scale)

						isCompleted = false
					end
				end

				self.IsCompleted = isCompleted
			end
		end
	end

	function self.UpdateMatrix()
		if not self.IsFbxSetup then
			return
		end

		local headMatrix = _EngineFuncs[352](self.PlayerLua, 7)

		if headMatrix then
			headMatrix.T = headMatrix.T + headMatrix * self.TargetOffset

			_EngineFuncs[286](self.CoinsFbx, headMatrix)
			AddFBXToScene(self.CoinsFbx)
		end
	end

	return self
end

function OnClaimedGiftChange(newGift)
	for _, v in pairs(ClaimedGiftInstances) do
		v.Destroy()
	end

	if CurrentBox then
		CurrentBox.Hide()
	end

	ClaimedGiftInstances = {}
	local giftsCount = #newGift
	local offset = 160
	local giftPositions = {}

	if giftsCount == 1 then
		giftPositions[1] = Vector4()
	elseif giftsCount == 2 then
		giftPositions[1] = Vector4(-offset)
		giftPositions[2] = Vector4(offset)
	elseif giftsCount == 4 then
		giftPositions[1] = Vector4(-offset, -offset)
		giftPositions[2] = Vector4(offset, -offset)
		giftPositions[3] = Vector4(-offset, offset)
		giftPositions[4] = Vector4(offset, offset)
	elseif giftsCount == 3 then
		giftPositions[1] = Vector4(-offset, -offset)
		giftPositions[2] = Vector4(offset, -offset)
		giftPositions[3] = Vector4(-offset, offset)
	end

	for k, v in ipairs(newGift) do
		local position = giftPositions[k] or Vector()
		local giftInstance = NewGift(v, k, position)

		giftInstance.Create()
		table.insert(ClaimedGiftInstances, giftInstance)
	end

	CurrentBox = BoxByRewardsCount[giftsCount]

	CurrentBox.Create()

	if NetProxy.status == 0 then
		SetState(0, "Showing")
	elseif NetProxy.status == 1 then
		SetState(0, "Reveal")
	else
		SetState(0, "Hidden")
	end
end

function OnPlayerRegistred(playerID)
	if this.PlayerSlotID == PID_GetPlayerSlot(playerID) then
		this.PlayerID = playerID

		if PID_IsRealLocalPlayer(playerID) then
			_EngineFuncs[356](MAN_VAR, "RegisterLocalPlayerGift", _CScript.S03770792633994897650922102349857039842514())
		end
	end
end

function OnPlayerUnregistred(playerID)
	if playerID == this.PlayerID then
		Hide()

		this.PlayerID = nil

		if PID_IsRealLocalPlayer(playerID) then
			_EngineFuncs[356](MAN_VAR, "UnregisterLocalPlayerGift", _CScript.S03770792633994897650922102349857039842514())
		end
	end
end

local function IntelRefresh(zOffset)
	if IntelIndex == nil and this.PlayerID then
		if this.PlayerID == PID_GetRealLocalPlayerID() then
			if IsInStates(0, "Reveal") then
				IntelIndex = _EngineFuncs[359](MAN_INTEL, "RegisterIntel", {
					ObjectIDX = 0,
					SceneIDX = this.SceneMediaIndex,
					WorldOffset = Vector4(0, 0, zOffset),
					Text = LOC("GIFT_PICKUP"),
					OutOfViewIcon = GiftIcon
				})
			else
				IntelIndex = _EngineFuncs[359](MAN_INTEL, "RegisterIntel", {
					ObjectIDX = 0,
					SceneIDX = this.SceneMediaIndex,
					WorldOffset = Vector4(0, 0, zOffset),
					Text = LOC("GIFT_SHOOTME"),
					OutOfViewIcon = GiftIcon
				})
			end
		else
			local gamePlayersList = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayerList")

			if gamePlayersList[this.PlayerID] and gamePlayersList[this.PlayerID].Name then
				IntelIndex = _EngineFuncs[359](MAN_INTEL, "RegisterIntel", {
					ObjectIDX = 0,
					SceneIDX = this.SceneMediaIndex,
					WorldOffset = Vector4(0, 0, zOffset),
					Text = gamePlayersList[this.PlayerID].Name,
					OutOfViewIcon = GiftIcon
				})
			end
		end
	end
end

local function IntelRemove()
	if IntelIndex then
		_EngineFuncs[359](MAN_INTEL, "UnregisterIntel", IntelIndex, 0)

		IntelIndex = nil
	end
end

function IsThrowable()
	return true
end

function HasInteractionWithExplosions()
	return true
end

BoxAvailableNotifDone = false
BoxByRewardsCount = {}
CurrentBox = nil

function InitAI(object)
	this = object
	this.PlayerSlotID = this.PlayerID
	this.PlayerID = nil

	_CScript.S085716635018470844396306023498570398(this.SceneMediaIndex, 0.5)
	_CScript.S079117637734994658582474023498570398425146(this.SceneMediaIndex)
	_FFILocalFuncs[84](this.SceneMediaIndex, 2)

	this.HidingDuration = this.HidingDuration or 0.1
	this.ExplosionRadius = this.ExplosionRadius or 100
	this.RespawnAfterExplosionCooldown = this.RespawnAfterExplosionCooldown
	this.ExplosionMinDamage = this.ExplosionMinDamage or 1
	this.ExplosionMaxDamage = this.ExplosionMaxDamage or 1
	this.PickupColor = Vector4(1, 1, 0.9, 1) * 0.4
	HidingDuration = this.HidingDuration
	ShowingCursor = 1
	ShowingTransitionOriginMatrix = this.Matrix:Clone()
	RespawnAfterExplosionCooldownEndTimestamp = nil

	AddOutput("Me", "reference")
	LIB_Init()

	BoxByRewardsCount[1] = NewBox(1, this.SceneMediaIndex, this.MotionID, 1)
	BoxByRewardsCount[2] = NewBox(2, this.SceneMediaIndex, this.MotionID, 2)
	BoxByRewardsCount[4] = NewBox(4, this.SceneMediaIndex, this.MotionID, 3)
	BoxByRewardsCount[3] = BoxByRewardsCount[4]
	SparkId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", GiftSpark_GlobalDesc, GiftSpark_EmissionDesc, GiftSpark_SimulationDesc, GiftSpark_RenderingDesc)
	NetProxy.birthDate = nil
	NetProxy.status = 2
	NetProxy.claimedGift = nil
	this.DamageRadius = this.DamageRadius or 500
	DamageInfos.ExplosionRadius = this.DamageRadius
	InitMatrix = _FFILocalFuncs[78](this.MotionID)
	VisualTransform = _FFILocalFuncs[69](this.MotionID)

	LUA_SetFlags(2)

	this.TimeToExplodeAfterDamage = this.TimeToExplodeAfterDamage or 0.2

	SetState(0, "Hidden")
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](180, "UpdateDisplayAI")
	_EngineFuncs[377](251, "OnEditorExit")
	_EngineFuncs[377](250, "OnEditorEnter")
	_EngineFuncs[377](7, "UpdateRender")
	_EngineFuncs[377](267, "OnPlayerRegistred")
	_EngineFuncs[377](268, "OnPlayerUnregistred")

	local playerID = PID_GetPlayerIDFromSlot(this.PlayerSlotID)

	if playerID then
		this.PlayerID = playerID

		if PID_IsRealLocalPlayer(playerID) then
			_EngineFuncs[356](MAN_VAR, "RegisterLocalPlayerGift", _CScript.S03770792633994897650922102349857039842514())
		end
	end

	if _EngineFuncs[352](this.World, 28) then
		OnEditorEnter()
	end

	OnLuaEnd(function ()
		if SparkId then
			_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", SparkId)
		end

		IntelRemove()

		if this.PlayerID == PID_GetRealLocalPlayerID() then
			_EngineFuncs[356](MAN_VAR, "UnregisterLocalPlayerGift", _CScript.S03770792633994897650922102349857039842514())

			if IsInStates(0, "Idle") then
				_EngineFuncs[123](OnRefreshGoodies)
			end
		end

		for _, v in pairs(ClaimedGiftInstances) do
			v.Destroy(true)
		end

		for _, trail in pairs(trails) do
			trail.Destroy()
		end

		for _, trail in pairs(CoinsTrails) do
			trail.Destroy()
		end

		for _, v in pairs(BoxByRewardsCount) do
			v.Destroy()
		end
	end)
end

function UpdateAI()
	MyDT = TIME_GetAI_DT()

	if _CScript.S06640856874094908125333102349857039842(this.NetID) == false then
		if _CScript.S056312136831578213000559023498570398(this.MotionID) then
			DeadReconing()
		else
			_CScript.S060516042476841237119268023498570398(this.MotionID, NetProxy.Matrix)
		end
	end

	LIB_Update()
	StateUpdate[0]()
	_EngineFuncs[286](this.SceneMediaIndex)
	ImpactAnalysis()
	UpdateTrailsState(MyDT)
	UpdateTrailMatrix()

	if not IsInStates(0, "Hidden") then
		for _, v in pairs(ClaimedGiftInstances) do
			v.UpdateState(MyDT)
		end
	end
end

function UpdateDisplayAI()
	if not IsInStates(0, "Hidden") then
		local referentialMatrix = _FFILocalFuncs[153](_FFILocalFuncs[99](this.SceneMediaIndex), "I", math.pi * 0.5)
		referentialMatrix.T = _EngineFuncs[285](this.SceneMediaIndex, this.Object).T

		for _, v in pairs(ClaimedGiftInstances) do
			v.UpdateMatrix(referentialMatrix)
		end
	end
end

function UpdateRender()
	WIDGET_UpdateWidgetsToRender()
end

function OnEditorEnter()
	_CScript.S061217402718069490757081023498570398425146325(this.MotionID, VisualTransform)
	_CScript.S060516042476841237119268023498570398(this.MotionID, this.Matrix)

	Editor_ObjectWasShown = _EngineFuncs[357](this.World, "WORLD_AI_IsSceneDisplayed", this.SceneId)

	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, true)

	local box = BoxByRewardsCount[1]

	for _, v in pairs(box.CoreDescriptors) do
		_FFILocalFuncs[103](this.SceneMediaIndex, v.ObjectIndex, false, true)
	end
end

function OnEditorExit()
	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, Editor_ObjectWasShown)

	local box = BoxByRewardsCount[1]

	for _, v in pairs(box.CoreDescriptors) do
		_FFILocalFuncs[103](this.SceneMediaIndex, v.ObjectIndex, true, true)
	end
end

function SpawnTrail(playerLua, trailOrigin, color)
	local headMatrix = _EngineFuncs[352](playerLua, 7)
	local trailLeft = NewTrailInstance({
		Color = color
	})

	trailLeft.Create()
	trailLeft.Start(trailOrigin, playerLua, headMatrix, false, true)
	table.insert(trails, trailLeft)

	local trailRight = NewTrailInstance({
		Color = color
	})

	trailRight.Create()
	trailRight.Start(trailOrigin, playerLua, headMatrix, true, true)
	table.insert(trails, trailRight)
end

function SpawnCoinsTrail(playerLua, originMatrix)
	local coinsTrail = NewCoinsTrail(originMatrix, playerLua)

	coinsTrail.Create()
	table.insert(CoinsTrails, coinsTrail)
end

function UpdateTrailsState(dt)
	local i = 1

	while i <= #trails do
		local trailInstance = trails[i]

		if trailInstance.IsCompleted then
			trailInstance.Destroy()
			table.remove(trails, i)
		else
			trailInstance.UpdateState(dt)

			i = i + 1
		end
	end

	i = 1

	while i <= #CoinsTrails do
		local trailInstance = CoinsTrails[i]

		if trailInstance.IsCompleted then
			trailInstance.Destroy()
			table.remove(CoinsTrails, i)
		else
			trailInstance.UpdateState(dt)

			i = i + 1
		end
	end
end

function UpdateTrailMatrix()
	for _, v in pairs(trails) do
		local headMatrix = _EngineFuncs[352](v.PickerLua, 7)

		if headMatrix then
			v.UpdateMatrix(headMatrix)
		end
	end

	for _, v in pairs(CoinsTrails) do
		v.UpdateMatrix()
	end
end

function Hide(isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "Hide", true)
	end

	NetProxy.status = 2

	if not IsInStates(0, "Hidden") then
		SetState(0, "Hiding")
	end
end

function Show(gift, isNet)
	if not gift or not gift.rewards or #gift.rewards == 0 then
		return
	end

	if not _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[156](_CScript.S064917547925152843603234023498570398425(this.NetID), this.NetID, "Show", gift)
	else
		BirthDate = _CScript.S06610442268839753174928102349857039842()
		NetProxy.birthDate = BirthDate
		NetProxy.status = 0
		NetProxy.claimedGift = gift.rewards
		NetProxy.pickerNetIDs = {}

		OnClaimedGiftChange(gift.rewards)
	end
end

function DoAbsrobRebound(body, hitnormal, owner)
	return owner == this.PlayerID, 0
end

function OnReceiveData(ObjectID, SentTime)
	if BirthDate ~= NetProxy.birthDate then
		BirthDate = NetProxy.birthDate

		OnClaimedGiftChange(NetProxy.claimedGift)
	end

	for k, v in ipairs(ClaimedGiftInstances) do
		v.PickerNetID = NetProxy.pickerNetIDs[k]
	end
end

function OnSendData()
	for k, v in ipairs(ClaimedGiftInstances) do
		NetProxy.pickerNetIDs[k] = v.PickerNetID
	end
end

function OnDamage(damageInfos, isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "OnDamage", PrepareDamageForNet(damageInfos), true)
	end

	if HP > 0 and damageInfos.Owner == this.PlayerID then
		HP = math.max(HP - damageInfos.Damages, 0)

		if HP == 0 then
			Owner = damageInfos.Owner

			Explode(this.TimeToExplodeAfterDamage, Owner)
			SANIM_SetCurrentAnim(0, 0, false, true, 1)
		else
			local hpRatio = math.min(math.max(0, HP / 200), 1)

			SANIM_SetCurrentAnim(0, 0, false, true, 1 - hpRatio)
			_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Gift_LifePoint", hpRatio)
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MiniGame_HitGift")
		end
	end
end

function ExplodeNet(timeToExplode)
	GoExplode = true
	HP = 0
end

function Explode(timeToExplode, ownerPlayerID)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[156](-1, this.NetID, "ExplodeNet", timeToExplode)
		ExplodeNet(timeToExplode)
	end
end

function SetShowingCursor(showingCursor)
	if showingCursor ~= ShowingCursor then
		ShowingCursor = showingCursor
	end
end

function HidingEnter()
	LogOutD("Hidding")
	SetShowingCursor(1)
	IntelRemove()

	if CurrentBox then
		CurrentBox.Hide()
	end
end

function HidingUpdate()
	local hidingDone = false
	NetProxy.status = 2

	if HidingDuration > 0 then
		SetShowingCursor(math.max(ShowingCursor - MyDT / HidingDuration, 0))

		hidingDone = ShowingCursor <= 0
	else
		SetShowingCursor(0)

		hidingDone = true
	end

	SCENE_SetDisappear(this.SceneMediaIndex, 1 - ShowingCursor)

	if hidingDone then
		SetState(0, "Hidden")
	end
end

function HidingExit()
	return
end

function HiddenEnter()
	LogOutD("Hidden")

	IsBoxActive = false

	SetShowingCursor(0)
	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, false)
	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)
	IntelRemove()

	for _, v in pairs(ClaimedGiftInstances) do
		v.Hide()
	end
end

function HiddenUpdate()
	return
end

function HiddenExit()
	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, true)
	_CScript.S059506694240800257508524023498570398425(this.MotionID, true)
end

local ShowingDuration = 1

function ShowingEnter()
	LogOutD("Showing")

	for _, trail in pairs(trails) do
		trail.Destroy()
	end

	trails = {}

	for _, trail in pairs(CoinsTrails) do
		trail.Destroy()
	end

	CoinsTrails = {}
	ShowingDuration = 1 - 0.001 * (_CScript.S06610442268839753174928102349857039842() - NetProxy.birthDate)

	_CScript.S060516042476841237119268023498570398(this.MotionID, InitMatrix)
	_CScript.S061217402718069490757081023498570398425146325(this.MotionID, VisualTransform)
	SetShowingCursor(0)

	IsBoxActive = true

	SANIM_SetCurrentAnim(0, 0, false, true, 0)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MiniGame_Gift_Appear")
	IntelRemove()

	if CurrentBox then
		CurrentBox.Show()
	end
end

function ShowingUpdate()
	local showingDone = false

	if ShowingDuration > 0 then
		SetShowingCursor(math.min(ShowingCursor + MyDT / ShowingDuration, 1))

		showingDone = ShowingCursor >= 1
	else
		SetShowingCursor(1)

		showingDone = true
	end

	SCENE_SetDisappear(this.SceneMediaIndex, 1 - ShowingCursor)

	if showingDone then
		SetState(0, "Idle")
	end
end

function ShowingExit()
	return
end

local ExplodeTimer = 800

function IdleEnter()
	LogOutD("Idle")
	SetShowingCursor(1)

	GoExplode = false
	IsBoxActive = true
	ExplodeTimer = 800

	if CurrentBox then
		CurrentBox.Show()
	end

	_CScript.S058202966575216521117465023498570398425146325(this.MotionID, Vector4())
	_CScript.S05810580630501412041485802349857039842514632(this.MotionID, 0.2)
	_CScript.S059506694240800257508524023498570398425(this.MotionID, true)
	_EngineFuncs[286](this.SceneMediaIndex)

	HP = 200

	SANIM_SetCurrentAnim(0, 0, false, true, 0)
	IntelRemove()
	IntelRefresh(80)
end

function LightFXDisplay()
	local deathRatio = 1 - HP / 200
	local explodeRatio = math.max(ExplodeTimer / 800, 0)

	if CurrentBox then
		CurrentBox.LightUpdate(_CScript.S0920048163272665575829650234985703984(), deathRatio, explodeRatio)
	end
end

function IdleUpdate()
	MyMatrix = _FFILocalFuncs[78](this.MotionID)

	_CScript.S0475070078152821076788520234985703984251463252(this.MotionID, Vector4(0, 0, 0.01, 0))
	IntelRefresh(80)
	LightFXDisplay()

	if GoExplode then
		GoExplode = false

		SetState(0, "Explosion")
	end
end

function IdleExit()
	IntelRemove()
	_EngineFuncs[123](OnRefreshGoodies)
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Gpe_Explosive_Barrel_Idle")
end

function OnRefreshGoodies(err, result)
	for _, v in pairs(ClaimedGiftInstances) do
		v.OnRefreshGoodies()
	end

	if err then
		_EngineFuncs[349]("RefreshGoodies err :", err)

		return
	end
end

function ExplodeFXDisplay()
	if ExplodeTimer == 800 and SparkId then
		local boxMatrix = _EngineFuncs[285](this.SceneMediaIndex, this.Object)
		GiftSpark_EmissionDesc.Position = boxMatrix.T
		GiftSpark_EmissionDesc.ParticleToSpawn = 200

		_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", SparkId, GiftSpark_EmissionDesc)
	end

	ExplodeTimer = ExplodeTimer - _CScript.S0920048163272665575829650234985703984()
end

local stateTime = nil

function ExplosionEnter()
	LogOutD("Explosion")

	ShowingCursor = 0
	stateTime = 0
	ExplodeTimer = 800
	Owner = nil
	DamageInfos.Source = nil
	IsBoxActive = false

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MiniGame_GetGift")
	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)
	CallDeathCB()
end

function ExplosionUpdate()
	stateTime = stateTime + MyDT
	NetProxy.status = 1
	local scale = math.max(1 - stateTime / 0.5, 0)

	if scale > 0 then
		_CScript.S061217402718069490757081023498570398425146325(this.MotionID, VisualTransform * scale)
	end

	ExplodeFXDisplay()
	LightFXDisplay()

	if ExplodeTimer < 0 then
		SetState(0, "Reveal")
	end
end

function ExplosionExit()
	return
end

function RevealEnter()
	LogOutD("Reveal")

	IsBoxActive = false

	if CurrentBox then
		CurrentBox.Hide()
	end

	for _, v in pairs(ClaimedGiftInstances) do
		v.Show()
	end
end

function RevealUpdate()
	if this.PlayerID == PID_GetRealLocalPlayerID() then
		local playerLua = _EngineFuncs[352](this.World, 44)
		local playerMat = _EngineFuncs[352](this.World, 33)

		if playerLua and playerMat then
			for _, v in pairs(ClaimedGiftInstances) do
				v.TryPick(playerLua, playerMat)
			end
		end

		local dist = playerMat.T - _EngineFuncs[285](this.SceneMediaIndex, this.Object).T

		if dist:Norm() < 1000 then
			IntelRemove()
		elseif dist:Norm() > 1200 then
			local zOffset = 80

			if #ClaimedGiftInstances == 4 then
				zOffset = 120
			end

			IntelRefresh(zOffset)
		end
	end

	local rewardsTaken = true

	for _, v in pairs(ClaimedGiftInstances) do
		if v.CurrentState ~= 3 then
			rewardsTaken = false
		end
	end

	if rewardsTaken then
		Hide()
	end
end

function RevealExit()
	IntelRemove()
end
