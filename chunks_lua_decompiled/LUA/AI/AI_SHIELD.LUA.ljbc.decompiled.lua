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

dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_FARPULSE.LUA")
dofile(".\\LUA\\AI\\LIB_ANIMATION.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\Curve2D.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")
dofile(".\\LUA\\AI\\LIB_SCREEN.LUA")
dofile(".\\LUA\\AI\\LIB_COOLDOWN.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")
dofile(".\\LUA\\AI\\LIB_DAMAGE_BUILDER.LUA")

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

SOUND_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SOUND.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local ShieldPartShape = nil
local ShieldParts = {}
local HandleObjectList = {}
local CurrentHand = false
local PassedCooldown = false
local IsGaugeDisabled = true
local PullBackTime = 0
local PushDelta = 0
local PushDeltaFactor = 0.925
local AreTriggerOppeningAllowed = false

function SetState_Wrapper(track, ...)
	local args = {
		...
	}
	local logOutText = _CScript.S09170199977691478543139802349857039842() .. " : " .. tostring(track) .. " -> "

	for i, value in ipairs(args) do
		if i > 1 then
			logOutText = logOutText .. "\n"
		else
			logOutText = logOutText .. " "
		end

		logOutText = logOutText .. tostring(value)
	end

	_EngineFuncs[345](1, logOutText)

	if track == "FOLD" then
		-- Nothing
	end

	SetState(track, ...)
end

function DoAbsrobRebound(motionId, normal)
	local mat = _FFILocalFuncs[78](this.MotionID)
	local doabsorb = _CScript.S0993150753276578927074420234985(normal, -mat.J) > 0

	return doabsorb
end

function IsUnfolded()
	return IsInStates("FOLD", "Unfolded")
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function GetOwner()
	return NetProxy.AttachedOn or nil
end

function ProtectPlayerFromExplosions()
	return false
end

function AmIEmptyOfAmmo()
	return false
end

function IsShapeIDProtectingFromExplosion(shapeID)
	return shapeID == ShieldPartShape
end

function PreloadAI(object)
	PreloadScreen()
	PreloadShieldFX()
	PreloadWeaponLib()

	return MediasToPreload
end

function InitAI(object)
	this = object

	LUA_SetFlags(33554432)

	this.MotionUseGraphicPivot = true

	LIB_Init()
	_FFILocalFuncs[75](this.MotionID, 1)

	SnapedResponding = true

	_EngineFuncs[180](this.MotionID, true)

	PushDelta = 0
	NetProxy.CoverDist = 0
	ShieldLife = this.MaxLife

	InitPercentageScreen(ShieldLife, 0.33, ShieldLife)
	InitAnims()
	InitShield()
	InitSound()
	InitLaser()
	InitDummies()
	SetStateNetMode()
	SetState_Wrapper("FOLD", "Folded")
	SetState_Wrapper("SHIELD", "SHIELD_Off", true)
	initTeamColor(this.TeamColorNodes)
	InitShieldFX()
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")

	NetProxy.ArmDistRatio = 0
	DamageTimer = this.TimeAfterDamageToRegainShield

	_EngineFuncs[349]("[player] Shield ", _EngineFuncs[295](this.SceneMediaIndex), " Motion : ", this.MotionID)
end

function InitDummies()
	BasePoseObj = _EngineFuncs[272](this.SceneMediaIndex, "Base_Pose")
	BasePosObj = _EngineFuncs[272](this.SceneMediaIndex, "Base")
	BasePosPos = _EngineFuncs[285](this.SceneMediaIndex, BasePoseObj).T:Clone()
	BasePosSpeed = Vector4()
end

function InitLaser()
	LaserObj = _EngineFuncs[272](this.SceneMediaIndex, "Laser")

	_FFILocalFuncs[103](this.SceneMediaIndex, LaserObj, true)
end

function InitShield()
	ShieldPartsObject = _EngineFuncs[272](this.SceneMediaIndex, "Base")
	ShieldPartsObjectRef = _EngineFuncs[272](this.SceneMediaIndex, "BaseInitialPos ")
	ShieldHandleObject = _EngineFuncs[272](this.SceneMediaIndex, "Handle")

	_CScript.S052116108867009035172967023498570398425146325278481994957(this.MotionID, true)

	for i = 1, _CScript.S05490240350825544126026302349857039842514(this.MotionID) do
		local shapeid = _CScript.S0548105686626940524776540234985703984(this.MotionID, i)

		table.insert(HandleObjectList, shapeid)
	end

	local motionid, shapeID = AddMotionMesh(this.MotionID, this.SceneMediaIndex, "Base_COL", false)
	ShieldPartShape = shapeID

	_FFILocalFuncs[76](shapeID, 0, 0)

	for key, shieldPart in pairs(this.ShieldParts) do
		local object = _EngineFuncs[272](this.SceneMediaIndex, shieldPart.Name)
		local newShieldPart = {
			Object = object,
			ShapeID = shapeID
		}

		if shieldPart.SndName then
			newShieldPart.SndObject = _EngineFuncs[272](this.SceneMediaIndex, shieldPart.SndName)
			newShieldPart.SndID = _CScript.S089407029592557573503077023498570398("UMBRELLA_SHIELDPART" .. key .. "_SND_" .. _CScript.S03770792633994897650922102349857039842514())

			OnLuaEnd(function ()
				_CScript.S0912000056649646670339030234985703984251(newShieldPart.SndID)
				_CScript.S089514360032763546075073023498570398(newShieldPart.SndID)
			end)
		end

		if shieldPart.FXPartName then
			newShieldPart.LifeRatio = 1
			newShieldPart.FXPartObject = _EngineFuncs[272](this.SceneMediaIndex, shieldPart.FXPartName)
		end

		table.insert(ShieldParts, newShieldPart)
	end

	_EngineFuncs[193](this.MotionID, 5)
	_EngineFuncs[195](this.MotionID, 8, 1)
end

function InitSound()
	MainSoundID = this.SndID
	EnergySoundID = _CScript.S089407029592557573503077023498570398("UMBRELLA_ENERGY_SND_" .. _CScript.S03770792633994897650922102349857039842514())

	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(EnergySoundID)
		_CScript.S089514360032763546075073023498570398(EnergySoundID)
	end)

	EnergySoundObject = _EngineFuncs[272](this.SceneMediaIndex, "Base")
end

function UpdateAI()
	if not IsMaster() then
		DeadReconing()
	end

	updateTeamColorIllum()
	ImpactAnalysis()
	UpdateSound()
	UpdateScreen()
	pulseObject()
	UpdateLife()
	StateUpdate.SHIELD()
	LIB_Update()
	UpdateNetProxy()
end

function UpdateNetProxy()
	if NetProxy.ShieldLife ~= ShieldLife then
		NetProxy.ShieldLife = ShieldLife
	end
end

function UpdateLife()
	if not IsMaster() then
		return
	end

	local dt = _CScript.S0920048163272665575829650234985703984()
	local wasGaugeDisabled = IsGaugeDisabled
	local lastTimer = DamageTimer
	DamageTimer = DamageTimer + dt

	if lastTimer < 200 and DamageTimer >= 200 then
		local elapsedTime = DamageTimer - 200
		local totalTime = this.TimeAfterDamageToRegainShield - 200

		COOLDOWN_Start(totalTime, elapsedTime)
	end

	if COOLDOWN_IsInCooldown() then
		local ratio = COOLDOWN_GetElapsedRatio()

		SetWantedCircleRatio(ratio)

		if PID_IsRealLocalPlayer(NetProxy.AttachedOn) then
			_CScript.S090802837791674067141196023498570398(EnergySoundID, "RTPC_Wea_UmbrellaShield_Loading", 100 * ratio)
		end

		IsGaugeDisabled = false
	else
		if not IsGaugeDisabled then
			SetWantedCircleRatio(0)

			IsGaugeDisabled = true
			PassedCooldown = true
		end

		if PassedCooldown then
			if this.RepairPointBySeconds == -1 then
				ShieldLife = this.MaxLife
			else
				ShieldLife = math.min(this.MaxLife, ShieldLife + this.RepairPointBySeconds * dt / 1000)
			end
		end
	end

	if PID_IsRealLocalPlayer(NetProxy.AttachedOn) and wasGaugeDisabled ~= IsGaugeDisabled then
		if IsGaugeDisabled then
			PlaySound("Stop_Wea_UmbrellaShield_Loading", 0)
			PlaySound("Play_Wea_UmbrellaShield_Loading_End", 0)
		else
			PlaySound("Play_Wea_UmbrellaShield_Loading", 0)
		end
	end

	SetWantedLoadedAmmo(ShieldLife)
end

function UpdateSound()
	local mat = _EngineFuncs[285](this.SceneMediaIndex, EnergySoundObject)

	_CScript.S09070326096332005113306202349857039842514(EnergySoundID, mat.T, -mat.K)

	for _, shieldPart in pairs(ShieldParts) do
		if shieldPart.SndID then
			local mat = _EngineFuncs[285](this.SceneMediaIndex, shieldPart.SndObject)

			_CScript.S09070326096332005113306202349857039842514(shieldPart.SndID, mat.T, -mat.I)
		end
	end
end

function UpdatePostMotion()
	UpdateAnims()

	UmbrellaMatrix = _FFILocalFuncs[78](this.MotionID)

	_CScript.S07840624901410160186188502349857039842514632527(this.SceneMediaIndex, ShieldPartsObject)
	_EngineFuncs[286](this.SceneMediaIndex)

	if IsMaster() and PlayerLUA and CurrentHand then
		local handcol = _EngineFuncs[352](PlayerLUA, 9)
		local otherHand = CurrentHand == 2 and 1 or 2
		local wCol = handcol[otherHand]
		local shapeList = _EngineFuncs[244](this.MotionID, wCol)
		local collide = false

		for shapeID, _ in pairs(shapeList) do
			if shapeID == ShieldPartShape then
				collide = true

				break
			end
		end

		if not collide then
			local shapeList = _EngineFuncs[244](this.MotionID, ArmMotion)

			for shapeID, _ in pairs(shapeList) do
				if shapeID == ShieldPartShape then
					collide = true

					break
				end
			end

			if not collide then
				local shapeList = _EngineFuncs[244](this.MotionID, ForearmMotion)

				for shapeID, _ in pairs(shapeList) do
					if shapeID == ShieldPartShape then
						collide = true

						break
					end
				end
			end
		end

		if collide then
			local test = 150 * _CScript.S0920048163272665575829650234985703984() / 1000

			SetShieldPushDelta(test, 0.9)
		end
	end

	UpdateOpenShield()
	StateUpdate.FOLD()
	LIB_UpdatePostMotion()
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) / (factor + dt)
end

function UpdateOpenShield()
	local dt = _CScript.S0920048163272665575829650234985703984()
	local dtfactor = dt * 90 * 0.001
	local s = 0.15^dtfactor
	local shieldPartMat = _EngineFuncs[285](this.SceneMediaIndex, ShieldPartsObject)
	local animWmat = _EngineFuncs[285](this.SceneMediaIndex, ShieldPartsObject)

	if PID_IsRealLocalPlayer(NetProxy.AttachedOn) and IsInStates("FOLD", "Unfolded") and PlayerTorso then
		local playerTorsoMat = _FFILocalFuncs[78](PlayerTorso)
		local torsoInverse = _FFILocalFuncs[159](playerTorsoMat)
		local animWLocalMat = animWmat * torsoInverse
		local shieldPartLocalMat = shieldPartMat * torsoInverse
		local umbrellaLocalMatrix = UmbrellaMatrix * torsoInverse

		if not LastShieldPartMat then
			LastShieldPartMat = animWLocalMat
		end

		local dist = (animWLocalMat.T - umbrellaLocalMatrix.T):Norm()
		shieldPartLocalMat.T = DampIIR(LastShieldPartMat.T, shieldPartLocalMat.T, 0.04, dt * 0.001)
		shieldPartLocalMat.T = umbrellaLocalMatrix.T + shieldPartLocalMat.J * dist
		shieldPartLocalMat.T.w = 1
		LastShieldPartMat = shieldPartLocalMat:Clone()
		shieldPartMat = shieldPartLocalMat * playerTorsoMat

		_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, ShieldPartsObject, shieldPartMat)
	else
		LastShieldPartMat = nil
	end

	_CScript.S0629047619861210291798220234985703984251463252(ShieldPartShape, shieldPartMat * _FFILocalFuncs[159](_FFILocalFuncs[78](this.MotionID)))
	_EngineFuncs[286](this.SceneMediaIndex)
end

function SHIELD_OnEnter()
	SetShieldIsOn(true)
	PlaySound("Play_Wea_UmbrellaShield_Start", 0)
end

function SHIELD_OnUpdate()
	for _, shieldPart in pairs(ShieldParts) do
		if shieldPart.LifeRatio then
			shieldPart.LifeRatio = ShieldLife / this.MaxLife
		end
	end
end

function SHIELD_OffEnter(isInit)
	SetShieldIsOn(false)

	if not isInit then
		if ShieldLife > 0 then
			PlaySound("Play_Wea_UmbrellaShield_Stop", 0)
		else
			PlaySound("Stop_Wea_UmbrellaShield_Idle", 0)
		end
	end
end

function SHIELD_OffUpdate()
	if SnapedResponding then
		_EngineFuncs[212](this.MotionID, false)

		SnapedResponding = false
	end
end

function SHIELD_OffExit()
	SnapedResponding = true

	if NetProxy.GrabBy then
		_EngineFuncs[212](this.MotionID, true)
	else
		_EngineFuncs[212](this.MotionID, NoSnapedResponding)
	end
end

local FoldTimer = FOLD_TIME

function UnfoldedEnter()
	FoldTimer = 0

	if PID_IsMaster(NetProxy.AttachedOn) and ShieldLife > 0 then
		SetState_Wrapper("SHIELD", "SHIELD_On")
	end

	_FFILocalFuncs[103](this.SceneMediaIndex, LaserObj, false)
end

function UnfoldedUpdate()
	if PID_IsMaster(NetProxy.AttachedOn) and IsInStates("SHIELD", "SHIELD_Off") and ShieldLife > 0 then
		SetState_Wrapper("SHIELD", "SHIELD_On")
	end

	UpdateShieldFX()

	if PID_IsMaster(NetProxy.AttachedOn) then
		UpdateShieldCollisionWithPlayer()
	end
end

function UnfoldedExit()
	_FFILocalFuncs[103](this.SceneMediaIndex, LaserObj, true)
end

function FoldedEnter()
	FoldTimer = 400

	StopShockFX()
end

function FoldedUpdate()
	return
end

function FoldingEnter()
	if PID_IsMaster(NetProxy.AttachedOn) and not IsInStates("SHIELD", "SHIELD_Off") then
		SetState_Wrapper("SHIELD", "SHIELD_Off")
	end

	CallDeathCB()
	PlaySound("Play_Wea_UmbrellaShield_SwapIn", 0)
end

function FoldingUpdate()
	FoldTimer = FoldTimer + _CScript.S0920048163272665575829650234985703984()

	if PID_IsMaster(NetProxy.AttachedOn) and FoldTimer > 400 then
		SetState_Wrapper("FOLD", "Folded")
	end
end

function UnfoldingEnter()
	PlaySound("Play_Wea_UmbrellaShield_SwapOut", 0)
end

function UnfoldingUpdate()
	FoldTimer = FoldTimer - _CScript.S0920048163272665575829650234985703984()

	if PID_IsMaster(NetProxy.AttachedOn) and FoldTimer < 0 then
		SetState_Wrapper("FOLD", "Unfolded")
	end
end

function OnReceiveData(ObjectID, SentTime)
	if NetProxy.ShieldLife and NetProxy.ShieldLife ~= ShieldLife then
		local previousLife = ShieldLife
		ShieldLife = NetProxy.ShieldLife

		SetWantedLoadedAmmo(ShieldLife)

		if ShieldLife < previousLife then
			ApplyShockFX()
		end

		if ShieldLife == 0 and previousLife > 0 then
			PlaySound("Play_Wea_UmbrellaShield_Destroyed", 0)

			for _, shieldPart in pairs(ShieldParts) do
				if shieldPart.LifeRatio then
					shieldPart.LifeRatio = ShieldLife / this.MaxLife

					if shieldPart.LifeRatio and ShieldLife == 0 then
						DestroyShieldFX(shieldPart)
					end
				end
			end
		end
	end
end

SHOCK_TIMER = 300

function ApplyShockFX()
	for key, shieldPart in pairs(ShieldParts) do
		shieldPart.ShockTimer = SHOCK_TIMER
	end
end

function StopShockFX()
	for key, shieldPart in pairs(ShieldParts) do
		shieldPart.ShockTimer = -1

		_FFILocalFuncs[213](this.SceneMediaIndex, shieldPart.Object, 3, Vector4(0))
	end
end

function OnDamage(damageInfos, isNet)
	if ShieldLife > 0 and (isNet or damageInfos.Type == 1 or damageInfos.Type == 14 or ShieldPartShape == _CScript.S0548105686626940524776540234985703984(damageInfos.CurrentMotionID, damageInfos.CurrentMotionShape)) then
		if not isNet then
			if damageInfos.DamagesDetail then
				local damageSum = 0

				for _, damage in pairs(damageInfos.DamagesDetail) do
					if damage.CurrentMotionID then
						damageSum = damageSum + damage.Value
					end
				end

				damageInfos.Damages = damageSum
			end

			damageInfos.DamagesDetail = nil

			if damageInfos.WeaponID == 12 then
				damageInfos.Damages = damageInfos.Damages * this.ShotgunMult
			elseif damageInfos.WeaponID == 5 then
				damageInfos.Damages = damageInfos.Damages * this.RailgunMult
			elseif damageInfos.Type == 1 then
				damageInfos.Damages = damageInfos.Damages * this.ExplosionsMult
			end

			_EngineFuncs[156](-1, this.NetID, "OnDamage", damageInfos, true)
		end

		local previousLife = ShieldLife
		local ShieldLifePrev = math.max(0, ShieldLife - damageInfos.Damages)

		if PID_IsRealLocalPlayer(NetProxy.AttachedOn) then
			if CurrentHand then
				local dpos = (-damageInfos.Incidence or _FFILocalFuncs[78](this.MotionID).J) * -10

				_EngineFuncs[384](PlayerLUA, "SetHandRecoil", CurrentHand, 0, dpos, 0)
			end

			_EngineFuncs[353](this.World, 45, _EngineFuncs[352](this.World, 45) + previousLife - ShieldLifePrev)
		end

		if PID_IsMaster(NetProxy.AttachedOn) then
			ShieldLife = ShieldLifePrev

			if ShieldLife == 0 then
				SetState_Wrapper("SHIELD", "SHIELD_Off")
			end

			ResetDamageTimer()
		end

		if ShieldLife == 0 and previousLife > 0 then
			PlaySound("Play_Wea_UmbrellaShield_Destroyed", 0)

			for _, shieldPart in pairs(ShieldParts) do
				if shieldPart.LifeRatio then
					shieldPart.LifeRatio = ShieldLifePrev / this.MaxLife

					if PID_IsRealLocalPlayer(NetProxy.AttachedOn) and shieldPart.LifeRatio then
						DestroyShieldFX(shieldPart)
					end
				end
			end
		else
			ApplyShockFX()
		end

		local sndEvent = nil

		if PID_IsRealLocalPlayer(NetProxy.AttachedOn) then
			sndEvent = "Play_Wea_UmbrellaShield_Hit"
		else
			sndEvent = "Play_Shield_Hit_3d_Players"
		end

		_EngineFuncs[356](SOUND_MANAGER, "LaunchSound", sndEvent, damageInfos.Position, 4000, {})

		PassedCooldown = false
	end
end

function OnSlotAttach(plug, playerLUA)
	NetProxy.AttachedOn = _EngineFuncs[352](playerLUA, 24)
	local playerLifepoints = _EngineFuncs[352](playerLUA, 20)
	ShieldLife = this.MaxLife

	InitPercentageScreen(ShieldLife, 0.33, ShieldLife)
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

local ArmIndexList = {
	{
		forearm = 19,
		arm = 16
	},
	[2] = {
		forearm = 18,
		arm = 15
	}
}

function OnHandJustGrab(hand, playerLUA, playerID)
	NetProxy.GrabBy = playerID
	PlayerLUA = playerLUA

	if INPUT_IsPadMode() then
		LUA_AddFlags(2048)
	end

	if IsMaster() then
		_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", PlayerLUA, "OnPlayerDestroyed")
	end

	local otherHand = CurrentHand == 2 and 1 or 2
	ArmMotion = _EngineFuncs[357](playerLUA, "Body_GetMotionFromBone", ArmIndexList[otherHand].arm)
	ForearmMotion = _EngineFuncs[357](playerLUA, "Body_GetMotionFromBone", ArmIndexList[otherHand].forearm)

	setTeamColorFromPlayer(NetProxy.GrabBy)

	TimeToUnfold = 100

	_CScript.S0627150913714383944436520234985703984251463252784819949573(ShieldPartShape, true)

	return {
		OverrideGrabSound = "Play_Wea_Shield_HandGrab"
	}
end

function OnHandGrabbed(hand, _, handCol, playerLUA, tryingtograb, trigpos)
	NET_SetMasterPrio(10)

	NetProxy.GrabBy = _EngineFuncs[352](playerLUA, 24)

	if not tryingtograb then
		local centerOfPlayer = _EngineFuncs[352](playerLUA, 23)
		local handPos = _FFILocalFuncs[79](handCol)
		local distFromCenter = (centerOfPlayer - handPos):Norm()
		NetProxy.ArmDistRatio = math.min(math.max(0, math.max(0, distFromCenter - 20) / 50), 1)
	end

	local orderToOpen = true

	if AreTriggerOppeningAllowed then
		orderToOpen = INPUT_IsButtonPressed(hand, 8)
	end

	local handleMatrix = _FFILocalFuncs[78](this.MotionID)
	local shieldPartPos = handleMatrix.T + handleMatrix.J * 50
	local u = shieldPartPos - handleMatrix.T
	local dir = u:Normalize(true)
	local dist = u:Norm()
	local query = _FFILocalFuncs[57](handleMatrix.T, dir, dist, 1, 320)
	local results = _EngineFuncs[182]()
	local canBeOpen = true

	if results[query] then
		canBeOpen = false
	end

	if not orderToOpen or DISABLINGWP_IsDisabled() or ShieldLife == 0 or not canBeOpen then
		if not IsInStates("FOLD", "Folded") and not IsInStates("FOLD", "Folding") then
			SetState_Wrapper("FOLD", "Folding")
		end
	elseif not tryingtograb and not IsInStates("FOLD", "Unfolded", "Unfolding") then
		TimeToUnfold = TimeToUnfold - _CScript.S0920048163272665575829650234985703984()

		if TimeToUnfold <= 0 then
			ToggleScreen(true)
			switchTeamColorIllum(true)
			SetState_Wrapper("FOLD", "Unfolding")
		end
	end

	if not tryingtograb then
		WantToBeOpen = nil
		CurrentHand = hand
		PlayerTorso = _EngineFuncs[352](playerLUA, 12)
	end
end

function OnHandUngrab(hand, constraints, motionHand)
	CurrentHand = false
	PlayerTorso = nil
	NetProxy.GrabBy = false
	ArmMotion = nil
	ForearmMotion = nil

	if IsMaster() then
		_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", PlayerLUA, "OnPlayerDestroyed")
	end

	local currentFoldState = CurrentState.FOLD

	if currentFoldState == "Unfolded" or currentFoldState == "Unfolding" then
		SetState_Wrapper("FOLD", "Folding")
		ToggleScreen(false)
		switchTeamColorIllum(false)
	end

	LUA_RemoveFlags(2048)

	WantToBeOpen = nil
end

function OnDisablingChanged(disabled)
	ToggleScreen(not disabled)
	switchTeamColorIllum(not disabled)
end

local lposShoot = Vector4(35, -30, 0)
local lposIdle = Vector4(35, -40, 100)

function ParamsForHandGrab()
	return {
		juggleUp = true,
		triggerSmooth = 0.5,
		rotSmooth = 0.75,
		bodyaim = true,
		shieldEquipped = true,
		lposShoot = lposShoot,
		lposIdle = lposIdle,
		isUnfolded = IsUnfolded()
	}
end

function InitAnims()
	ANIM_Init()
	ANIM_Set(0)
end

function UpdateAnims()
	local animRatio = 1 - FoldTimer / 400

	ANIM_SetRatio(animRatio)
	ANIM_Update()

	local wantedDist = _CScript.S026414473385570074520150023498(this.ShieldMinDistance, this.ShieldMaxDistance, NetProxy.ArmDistRatio)
	local dist = _CScript.S026414473385570074520150023498(0, wantedDist, math.min(math.max(0, animRatio), 1))
	local shieldMat = _EngineFuncs[285](this.SceneMediaIndex, ShieldPartsObject)
	local shieldMatbase = _EngineFuncs[285](this.SceneMediaIndex, ShieldPartsObjectRef)
	shieldMatbase.I = shieldMatbase.I:Normalize(true) * shieldMat.I:Norm()
	shieldMatbase.J = shieldMatbase.J:Normalize(true) * shieldMat.J:Norm()
	shieldMatbase.K = shieldMatbase.K:Normalize(true) * shieldMat.K:Norm()

	if IsMaster() then
		NetProxy.CoverDist = dist + PushDelta
	end

	shieldMatbase.T = shieldMatbase.T + shieldMatbase.J * math.min(NetProxy.CoverDist, 150)

	_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, ShieldPartsObject, shieldMatbase)

	if PID_IsRealLocalPlayer(NetProxy.AttachedOn) then
		local dt = _CScript.S0920048163272665575829650234985703984()

		if PullBackTime > 0 then
			PullBackTime = PullBackTime - dt
		else
			local dtfactor = dt * 90 * 0.001
			PushDelta = PushDelta * PushDeltaFactor^dtfactor
		end
	end
end

function AnimAddSet(animIndex, factor)
	local time = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, animIndex)

	_FFILocalFuncs[222](this.SceneMediaIndex, animIndex, 0, factor * time + 1, 0)
	_EngineFuncs[286](this.SceneMediaIndex)
end

function SetPushToDeform(vect, shapes)
	if shapes[ShieldPartShape] then
		local shieldPartMat = _EngineFuncs[285](this.SceneMediaIndex, ShieldPartsObject)
		local vectOnJ = vect * shieldPartMat.J

		SetShieldPushDelta(vectOnJ, 0.9)

		PullBackTime = 1000
	end
end

function SetShieldPushDelta(delta, returnToZeroFactor)
	PushDelta = PushDelta + math.max(0, delta)
	PushDeltaFactor = returnToZeroFactor or PushDeltaFactor
	PullBackTime = 1000
end

function SetShieldIsOn(isOn)
	if isOn then
		if PID_IsMaster(NetProxy.AttachedOn) then
			_FFILocalFuncs[76](ShieldPartShape, 2, 0)
		else
			_FFILocalFuncs[76](ShieldPartShape, 0, 0)

			for _, shapeID in pairs(HandleObjectList) do
				_FFILocalFuncs[76](ShieldPartShape, 0, 0)
			end
		end

		_EngineFuncs[224](ShieldPartShape, bit.bor(1, 2147483648.0, 2), bit.bnot(2147483650.0))
	else
		_FFILocalFuncs[76](ShieldPartShape, 0, 0)

		for _, shapeID in pairs(HandleObjectList) do
			_FFILocalFuncs[76](shapeID, 1)
		end
	end

	for _, shieldPart in pairs(ShieldParts) do
		_FFILocalFuncs[103](this.SceneMediaIndex, shieldPart.Object, not isOn)
	end
end

function ResetDamageTimer(timeStamp)
	if not timeStamp then
		timeStamp = _CScript.S06610442268839753174928102349857039842()

		_EngineFuncs[156](-1, this.NetID, "ResetDamageTimer", timeStamp)
	end

	DamageTimer = math.max(0, _CScript.S06610442268839753174928102349857039842() - timeStamp)
end

function PlaySound(EventName, ShieldPartIndex)
	ShieldPartIndex = ShieldPartIndex or -1

	if ShieldPartIndex < 0 then
		_CScript.S089911207579056319704596023498570(MainSoundID, EventName)
	elseif ShieldPartIndex == 0 then
		_CScript.S089911207579056319704596023498570(EnergySoundID, EventName)
	else
		local shieldPartDesc = ShieldPartsDesc[ShieldPartIndex]

		if shieldPartDesc then
			_CScript.S089911207579056319704596023498570(shieldPartDesc.SndID, EventName)
		end
	end
end

local HitLua = {}
local HitMotion = {}

function UpdateShieldCollisionWithPlayer()
	if ShieldLife > 0 then
		local collisionInfos = _EngineFuncs[214](this.MotionID)

		for key, value in pairs(collisionInfos) do
			if ShieldPartShape ~= value.CurrentShapeId then
				collisionInfos[key] = nil
			end
		end

		for luaInMem, _ in pairs(HitLua) do
			local isLuaStillInContact = false

			for _, info in pairs(collisionInfos) do
				local body = info.MediaIndex
				local lua = _CScript.S053800167471736753394882023498570(body)

				if lua == luaInMem then
					isLuaStillInContact = true

					break
				end
			end

			if not isLuaStillInContact then
				HitLua[luaInMem] = nil
			end
		end

		for bodyInMem, _ in pairs(HitMotion) do
			local isMotionStillInContact = false

			for _, info in pairs(collisionInfos) do
				local body = info.MediaIndex

				if body == bodyInMem then
					isMotionStillInContact = true

					break
				end
			end

			if not isMotionStillInContact then
				HitMotion[bodyInMem] = nil
			end
		end

		for _, info in pairs(collisionInfos) do
			local body = info.MediaIndex
			local lua = _CScript.S053800167471736753394882023498570(body)
			local currentBodyLinearVelocity = _FFILocalFuncs[64](this.MotionID, info.CurrentBodyLocalPoint)
			local otherBodyLinearVelocity = _FFILocalFuncs[64](body, info.OtherBodyLocalPoint)
			local velocityDelta = (currentBodyLinearVelocity - otherBodyLinearVelocity):Norm()

			if lua and lua ~= PlayerLUA and velocityDelta >= 400 and not HitMotion[body] and not HitLua[lua] then
				local isHitByShield = _EngineFuncs[357](lua, "IsHitByShield")
				local isPlayerFlag = LUA_IsFlagPresent(lua, 4)
				local isACollisionableObject = not isPlayerFlag and isHitByShield
				local isAnAlivePlayer = false

				if not isACollisionableObject and isPlayerFlag then
					isAnAlivePlayer = _EngineFuncs[352](lua, 17)
				end

				if isACollisionableObject or isAnAlivePlayer then
					ResetDamageTimer()

					if not _EngineFuncs[357](lua, "DoTakeMultipleDamageOnExplosion") then
						HitLua[lua] = true
					else
						HitMotion[body] = true
					end

					local weaponPos = _FFILocalFuncs[79](this.MotionID)
					local doAbsrobRebound, hp = _EngineFuncs[357](lua, "DoAbsrobRebound")

					_EngineFuncs[349]("[Shield] Hit on " .. tostring(_FFILocalFuncs[80](this.MotionID)))

					hp = hp or ShieldLife
					local maxDamage = math.min(this.MaxDamage, hp)
					local damagesToDo = maxDamage
					local damageStructure = CreateDefaultDamageStructure(11, damagesToDo, this.NetID, GetOwner(), this.WeaponID)

					SetDamageStructureIsPhysical(damageStructure, info.OtherBodyWorldPoint, weaponPos, body, info.OtherBodyShapeIndex)
					SetDamageStructureSetMultiplicators(damageStructure, this.BodyMultiplicators)
					SetDamageStructureHasVelocityImpulse(damageStructure, info.CurrentBodyLinearVelocity)
					LBW_SendDamage(lua, damageStructure)
					CerberusLogPlayerUseWeapon()

					ShieldLife = math.max(0, ShieldLife - damagesToDo)

					if ShieldLife == 0 then
						SetState_Wrapper("SHIELD", "SHIELD_Off")

						if PID_IsRealLocalPlayer(NetProxy.AttachedOn) then
							PlaySound("Play_Wea_UmbrellaShield_Destroyed", 0)

							for _, shieldPart in pairs(ShieldParts) do
								DestroyShieldFX(shieldPart)
							end
						end
					end
				end
			end
		end
	else
		HitLua = {}
		HitMotion = {}
	end
end

local NoiseMap = nil
local ShaderShieldPart = _EngineFuncs[292]([[
#define TMF FBX_vector0.x
#define TIME FBX_vector0.y
#define TEAM_COLOR FBX_vector1 * 2
#define TEAM_COLOR2 FBX_vector1 * 2 * float4(0.5, 0.5, 1, 1)
#define LIFE FBX_vector0.z
#define DAMAGE_FACTOR FBX_vector0.w
#define DAMAGE_COLOR FBX_vector2
#define SHOCK_FACTOR FBX_vector3.x
#define ALPHA_OFFSET FBX_vector3.y
#define COLOR_FACTOR FBX_vector3.w

	// samples
	float2 txc = TexCoord.xy * 2 + float2(0.0546234, 0.0856786) * TIME * 0.1;
	float4 noise = FETCH_B(tx0, txc);
	float2 txc2 = TexCoord.xy * 0.075 + float2(-0.07672231, -0.01975372) * TIME * 0.00005;
	float4 noise2 = FETCH_B(tx0, txc2);
	float2 txc3 = TexCoord.xy * 0.025 + float2(0.015897, 0.09952) * TIME * 0.00001;
	float4 noise3 = FETCH_B(tx0, txc3);

	// base color
	float4 R = 0.1 * noise * TEAM_COLOR2;
	R += 2.0 * noise2 * TEAM_COLOR;
	R += 1.5 * noise3 * TEAM_COLOR;
	R += TEAM_COLOR2 * 1.5;
	R /= (0.1+2.0+1.5+1.5);

	// damage sign
	float4 damageSign = 1.75 * noise * DAMAGE_COLOR;
	R = lerp(damageSign, R, LIFE);

	// impact feedback
	float4 impact = 3 * noise * SHOCK_FACTOR * DAMAGE_COLOR;
	R += impact;

	R *= TMF * COLOR_FACTOR;
	R.a = 0;
	RETURN(R);
]])

dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

function PreloadShieldFX()
	NoiseMap = MEDIA_Preload(".\\DATA\\MAPS\\noise_2d.png")
	PARTICLES_NEW = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES_NEW.LUA")
end

function InitShieldFX()
	for _, shieldPart in pairs(ShieldParts) do
		if shieldPart.LifeRatio then
			local objectIDX = shieldPart.Object

			_CScript.S08620667089072943714790102349857039842514632527(this.SceneMediaIndex, objectIDX, ShaderShieldPart, Shader_Transp)
			_CScript.S09141530780898188106153502349857039842514632(this.SceneMediaIndex, objectIDX, 0, 0, NoiseMap)
		end
	end

	ShieldSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", {
		UniqueId = "ShieldFX"
	})

	OnLuaEnd(function ()
		EndShieldFX()
	end)
end

local Sparks_EmissionDesc = {
	InitMass = 0.1,
	Edge1 = 40,
	ParticlesPerSecond = 0,
	Angle = 60,
	InitMassVariance = 0.1,
	ParticleLifetimeVariance = 0,
	Edge2 = 40,
	InitAngle = 0,
	Speed = 0,
	SpeedVariance = 0,
	Type = 5,
	ParticlesPerSecondVariance = 0,
	InitSizeVariance = 2,
	ParticleLifetime = 1250,
	InitSize = 5,
	Position = Vector4()
}

function DestroyShieldFX(shieldPart)
	if shieldPart.LifeRatio then
		local mat = _EngineFuncs[285](this.SceneMediaIndex, shieldPart.FXPartObject)
		local playerID = NetProxy.AttachedOn

		if not playerID then
			return
		end

		TeamMedia = TeamMedia or _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", NetProxy.AttachedOn)
		local color2 = TeamMedia.ForceFieldDamageColor:Clone()
		local edge1 = shieldPart.Edge1 or 40
		local edge2 = shieldPart.Edge2 or 40
		Sparks_EmissionDesc.ParticleToSpawn = 40
		Sparks_EmissionDesc.Position = mat.T
		Sparks_EmissionDesc.Direction = mat.K
		Sparks_EmissionDesc.Direction2 = mat.I
		Sparks_EmissionDesc.Edge1 = edge1
		Sparks_EmissionDesc.Edge2 = edge2
		Sparks_EmissionDesc.InitSpeed = shieldPart.CurSpeed
		Sparks_EmissionDesc.InitColor = color2

		_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", ShieldSystemId, Sparks_EmissionDesc)
	end
end

function UpdateShieldFX()
	for key, shieldPart in pairs(ShieldParts) do
		if shieldPart.LifeRatio then
			local mat = _EngineFuncs[285](this.SceneMediaIndex, shieldPart.FXPartObject)
			local newPos = mat.T:Clone()

			if shieldPart.LastPos then
				shieldPart.CurSpeed = (newPos - shieldPart.LastPos) / _CScript.S0920048163272665575829650234985703984()
			else
				shieldPart.CurSpeed = Vector4(0, 0, 0, 0)
			end

			shieldPart.LastPos = newPos
			local objectIDX = shieldPart.Object
			local shockFactor = 0

			if shieldPart.ShockTimer and shieldPart.ShockTimer > 0 then
				shieldPart.ShockTimer = shieldPart.ShockTimer - _CScript.S0920048163272665575829650234985703984()
				local ratio = math.max(0, shieldPart.ShockTimer) / SHOCK_TIMER
				shockFactor = ratio * ratio
			end

			_FFILocalFuncs[213](this.SceneMediaIndex, objectIDX, 3, Vector4(shockFactor, this.AlphaOffset, 0, INPUT_IsNoVR() and 0.25 or 1))

			local tmf = TONEMAP_GetSoftStat() * 4
			local time = _CScript.S09231836102136961342571202349857039()

			_FFILocalFuncs[213](this.SceneMediaIndex, objectIDX, 0, Vector4(tmf, time, shieldPart.LifeRatio, 0))

			TeamMedia = TeamMedia or _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", NetProxy.AttachedOn)
			local color1 = TeamMedia.ForceFieldColor
			local color2 = TeamMedia.ForceFieldDamageColor

			_FFILocalFuncs[213](this.SceneMediaIndex, objectIDX, 1, color1)
			_FFILocalFuncs[213](this.SceneMediaIndex, objectIDX, 2, color2)
		end
	end
end

function EndShieldFX()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", ShieldSystemId)
end

function OnChangeTeamAdditional()
	TeamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", NetProxy.AttachedOn)
end

function OnPlayerDestroyed()
	SetState_Wrapper("FOLD", "Folded")
	SetState_Wrapper("SHIELD", "SHIELD_Off", true)

	PlayerLUA = nil
end

function Fold()
	if not IsInStates("FOLD", "Folded") then
		SetState_Wrapper("FOLD", "Folding")
	end
end

function Unfold()
	if not IsInStates("FOLD", "Unfolded") then
		SetState_Wrapper("FOLD", "Unfolding")
	end
end
