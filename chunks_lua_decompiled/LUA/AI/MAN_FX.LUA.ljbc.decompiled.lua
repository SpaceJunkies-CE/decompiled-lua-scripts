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

dofile(".\\LUA\\OBJECTS\\EXPLOSIONS.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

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

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
local ShieldSparks_GlobalDesc = {
	UseFifo = true,
	MaxParticles = 768,
	UniqueId = "ShieldFX",
	BaseName = "ShieldFX_" .. _CScript.S03770792633994897650922102349857039842514()
}
local ShieldSparks_EmissionDesc = {
	Type = 5
}
local ShieldSparks_SimulationDesc = {
	{
		Factor = 6.5e-05,
		Type = 6
	},
	{
		PostModule = true,
		Type = 0,
		Start = Vector4(1.75, 1.75, 1.75, 1),
		Mid = Vector4(0.5, 0.5, 0.5, 1),
		End = Vector4(0, 0, 0, 1)
	},
	{
		Type = 8,
		Intensity = Vector4(0, 0, 0, 0),
		Variance = Vector4(0.0002, 0.0002, 0.0002, 0)
	},
	{
		Factor = 1,
		Type = 12
	},
	{
		Variance = 0.3,
		Lerp = 1,
		Type = 18,
		DeltaPos = Vector4()
	}
}
local ShieldSparks_RenderingDesc = {
	RenderingMode = 1,
	ToneMapFactor = 30,
	DrawOrder = 1
}

function PreloadShieldFX()
	ShieldSparks_RenderingDesc.Visual = MEDIA_Preload("./DATA/Assets/FX/Sparks/SparkPhil.tga")
end

function InitShieldFX()
	ShieldSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", ShieldSparks_GlobalDesc, ShieldSparks_EmissionDesc, ShieldSparks_SimulationDesc, ShieldSparks_RenderingDesc)
end

function EndShieldFX()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", ShieldSystemId)
end

local ImpactSparks_GlobalDesc = {
	UseFifo = true,
	MaxParticles = 1024,
	UniqueId = "ImpactSparksFX",
	BaseName = "ImpactSparksFX_" .. _CScript.S03770792633994897650922102349857039842514()
}
local ImpactSparks_EmissionDesc = {
	Exponent = 0.5,
	Distance = 0,
	Aperture = 25,
	SpeedVariance = 1,
	Type = 1,
	Speed = 1.5,
	InitSizeVariance = 5,
	ParticleLifetime = 350,
	InitSize = 10,
	InitColor = Vector4(1.5, 1, 0.5, 1) * 4
}
local ImpactSparks_SimulationDesc = {
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1) * 1,
		Mid = Vector4(1, 1, 1, 1) * 0.5,
		End = Vector4(1, 1, 1, 1) * 0
	},
	{
		Factor = 3,
		Type = 12
	},
	{
		End = 1,
		Mid = 0.5,
		Start = 0.1,
		Type = 26
	},
	{
		Type = 11
	}
}
local ImpactSparks_RenderingDesc = {
	RenderingMode = 1,
	ToneMapFactor = 50,
	DrawOrder = 1,
	NearSensibility = 0.005
}

function PreloadImpactSparksFX()
	ImpactSparks_RenderingDesc.Visual = MEDIA_Preload("./DATA/Assets/FX/Sparks/SparkPhil.tga")
end

function InitImpactSparksFX()
	ImpactSparksSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", ImpactSparks_GlobalDesc, ImpactSparks_EmissionDesc, ImpactSparks_SimulationDesc, ImpactSparks_RenderingDesc)
end

function SpawnImpactSparksFX(Pos, Dir)
	local HeadMat = _EngineFuncs[352](CAMERA, 1)

	if not HeadMat then
		return
	end

	local headPos = HeadMat.T
	local dist = (headPos - Pos):Norm()
	local distFactor = 1 + 0.065 * math.max(math.log(dist - 1000), 0)
	ImpactSparks_EmissionDesc.InitColor = Vector4(1.5, 1, 0.5, 1) * 4 * distFactor
	ImpactSparks_EmissionDesc.ParticleToSpawn = 20
	ImpactSparks_EmissionDesc.Position = Pos:Clone()
	ImpactSparks_EmissionDesc.Direction = Dir:Clone()

	_EngineFuncs[384](PARTICLES_NEW, "InstantSpawnParticle", ImpactSparksSystemId, ImpactSparks_EmissionDesc)
end

function EndImpactSparksFX()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", ImpactSparksSystemId)
end

local EnergyArcGlobalDesc1 = {
	BaseName = "VectorEnergyArc",
	MaxParticles = 256
}
local EnergyArcEmissionDesc1 = {
	InitMass = 0.9,
	Exponent = 0.5,
	ParticlesPerSecond = 30,
	ParticlesPerSecondVariance = 0,
	InitRadiusVariance = 0,
	InitRadius = 1,
	InitMassVariance = 0,
	Type = 0,
	Speed = 0,
	ParticleLifetime = 800,
	InitColor = Vector4(0.1, 0.1, 1, 1),
	Position = Vector4(0, 0, 4, 1)
}
local EnergyArcSimulationDesc1 = {
	{
		Type = 0
	},
	{
		End = 0,
		Mid = 7,
		Start = 15,
		Type = 2
	},
	{
		Type = 8,
		Intensity = Vector4(0, 0, 0.0005, 0),
		Variance = Vector4(1, 1, 0, 0) * 0.002
	},
	{
		Type = 20
	},
	{
		Factor = 10,
		Type = 12
	}
}
local EnergyArcRenderingDesc1 = {
	ForceNoSorting = true,
	RenderingMode = 1,
	DrawOrder = 1,
	ToneMapFactor = 50
}
local EnergyArcGlobalDesc2 = {
	BaseName = "PointEnergyArc",
	MaxParticles = 256
}
local EnergyArcEmissionDesc2 = {
	InitMass = 0.9,
	Exponent = 0.95,
	ParticlesPerSecond = 50,
	Distance = 141.6,
	Aperture = 32,
	InitMassVariance = 0,
	ParticlesPerSecondVariance = 0,
	Type = 1,
	Speed = 0,
	ParticleLifetime = 800,
	InitColor = Vector4(0.1, 0.1, 1, 1),
	Position = Vector4(0, 0, 4, 1)
}
local EnergyArcSimulationDesc2 = {
	{
		Type = 0
	},
	{
		End = 9,
		Mid = 1,
		Start = 0,
		Type = 2
	},
	{
		Type = 7,
		PositionIntensity = Vector4(0, 0, 0, 0.0005)
	},
	{
		Type = 20
	},
	{
		Factor = 20,
		Type = 12
	}
}
local EnergyArcRenderingDesc2 = {
	ForceNoSorting = true,
	RenderingMode = 1,
	DrawOrder = 1,
	ToneMapFactor = 50
}
EnergyArc_PoolPoint = {}
EnergyArc_PoolVector = {}

function PreloadEnergyArc()
	local VisualSpark = _CScript.S04260337395015127791801002349857("./DATA/Assets/FX/Sparks/SparkPhil.tga")
	local EnergyArcSphereFBX = MEDIA_Preload("./DATA/Assets/FX/Sphere2.FBX")
	EnergyArcRenderingDesc1.Visual = VisualSpark
	EnergyArcRenderingDesc2.Visual = VisualSpark
end

function InitEnergyArc()
	for i = 1, 8 do
		EnergyArc_PoolPoint[i] = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", EnergyArcGlobalDesc2, EnergyArcEmissionDesc2, EnergyArcSimulationDesc2, EnergyArcRenderingDesc2)
		EnergyArc_PoolVector[i] = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", EnergyArcGlobalDesc1, EnergyArcEmissionDesc1, EnergyArcSimulationDesc1, EnergyArcRenderingDesc1)
	end
end

function EndEnergyArc()
	for i, v in pairs(EnergyArc_PoolVector) do
		_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", v)
	end

	for i, v in pairs(EnergyArc_PoolPoint) do
		_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", v)
	end

	EnergyArc_PoolPoint = {}
	EnergyArc_PoolVector = {}
end

function GetEnergyArcFX()
	if #EnergyArc_PoolPoint > 0 then
		local pointId = EnergyArc_PoolPoint[1]
		local vectorId = EnergyArc_PoolVector[1]

		table.remove(EnergyArc_PoolPoint, 1)
		table.remove(EnergyArc_PoolVector, 1)

		return pointId, vectorId
	else
		local pointId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", EnergyArcGlobalDesc2, EnergyArcEmissionDesc2, EnergyArcSimulationDesc2, EnergyArcRenderingDesc2)
		local vectorId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", EnergyArcGlobalDesc1, EnergyArcEmissionDesc1, EnergyArcSimulationDesc1, EnergyArcRenderingDesc1)

		return pointId, vectorId
	end
end

function ReleaseEnergyArcFX(pointId, vectorId)
	table.insert(EnergyArc_PoolPoint, pointId)
	table.insert(EnergyArc_PoolVector, vectorId)
end

local ShotParticles_GlobalDesc = {
	UseFifo = true,
	MaxParticles = 128,
	UniqueId = "ShotgunFX",
	BaseName = "SG" .. _CScript.S03770792633994897650922102349857039842514()
}
local ShotParticles_EmissionParams = {
	SpeedVariance = 5,
	ParticleLifetimeVariance = 1000,
	BufferSize = 50,
	Type = 6,
	Speed = 50,
	InitSizeVariance = 0.4,
	ParticleLifetime = 1000,
	InitSize = 1,
	InitColor = Vector4(2, 1, 1, 1)
}
local ShotParticles_SimulationParams = {
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 2),
		Mid = Vector4(1, 1, 1, 1),
		End = Vector4(0, 0, 0, 0)
	},
	{
		End = 30,
		Mid = 10,
		Start = 0,
		Type = 2
	}
}
local ShotParticles_RenderingDesc = {
	DepthSensibility = 0.05,
	GammaFactorAlpha = 2.2,
	ToneMapFactor = 35,
	GammaFactorRGB = 2.2,
	RenderingMode = 1,
	BlendTXA = true,
	DrawOrder = 1,
	TxaDuration = -1
}
local ShotCanonParticles_GlobalDesc = {
	UseFifo = true,
	MaxParticles = 64,
	UniqueId = "ShotgunCanonFX",
	BaseName = "SGCanon" .. _CScript.S03770792633994897650922102349857039842514()
}
local ShotCanonParticles_EmissionParams = {
	InitMass = 1,
	Exponent = 0.6,
	InitSizeVariance = 1,
	ParticleLifetimeVariance = 800,
	Aperture = 35,
	InitMassVariance = 0.1,
	SpeedVariance = 0.1,
	Type = 1,
	Speed = 0.6,
	ParticleToSpawn = 10,
	ParticleLifetime = 150,
	InitSize = 2,
	InitColor = Vector4(1, 2, 0.5, 1)
}
local ShotCanonParticles_SimulationParams = {
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 2),
		Mid = Vector4(1, 1, 1, 0.15),
		End = Vector4(1, 1, 1, 0)
	},
	{
		End = 1,
		Mid = 20,
		Start = 1,
		Type = 16
	}
}
local ShotCanonParticles_RenderingDesc = {
	DepthSensibility = 0.05,
	GammaFactorAlpha = 2.2,
	ToneMapFactor = 35,
	GammaFactorRGB = 2.2,
	RenderingMode = 1,
	DrawOrder = 1,
	TxaDuration = -1
}

function PreloadShotgunFX()
	ShotParticles_RenderingDesc.Visual = MEDIA_Preload("./DATA/Assets/FX/ImpactSym.png")
	ShotCanonParticles_RenderingDesc.Visual = MEDIA_Preload("./DATA/MAPS/Circle.tga")
end

function InitShotgunFX()
	ShotgunSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", ShotParticles_GlobalDesc, ShotParticles_EmissionParams, ShotParticles_SimulationParams, ShotParticles_RenderingDesc)
	ShotgunCanonSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", ShotCanonParticles_GlobalDesc, ShotCanonParticles_EmissionParams, ShotCanonParticles_SimulationParams, ShotCanonParticles_RenderingDesc)
end

function EndShotgunFX()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", ShotgunSystemId)
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", ShotgunCanonSystemId)
end

local RailTrail_GlobalDesc = {
	UseFifo = true,
	MaxParticles = 1024,
	UniqueId = "RailTrail",
	BaseName = "RailTrail" .. _CScript.S03770792633994897650922102349857039842514()
}
local RailTrail_EmissionDesc = {
	Exponent = 0.8,
	ParticlesPerSecond = 0,
	SpeedVariance = 0,
	InitAngle = 0,
	Type = 8,
	ParticlesPerSecondVariance = 0,
	Distance = 1,
	Aperture = 10,
	ParticleLifetimeVariance = 1000,
	InitAngleVariance = 180,
	Speed = 0,
	InitSizeVariance = 15,
	ParticleLifetime = 3000,
	InitSize = 15,
	Position = Vector4(),
	InitColor = Vector4(0.7, 0.7, 0.7, 0.75),
	Direction = Vector4(0, 0, 1, 0)
}
local RailTrail_SimulationDesc = {
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1),
		Mid = Vector4(1, 1, 1, 1),
		End = Vector4(1, 1, 1, 0)
	},
	{
		End = 4.5,
		Start = 1,
		Type = 2
	},
	{
		Value = 0,
		TemporalVariance = 0,
		ParticuleVariance = 50,
		Type = 5
	}
}
local RailTrail_RenderingDesc = {
	CPLDiffuseFactor = 0,
	GammaFactorAlpha = 2.2,
	ToneMapFactor = 35,
	GammaFactorRGB = 2.2,
	DepthSensibility = 0.05,
	RenderingMode = 2,
	ForceNoSorting = false,
	DrawOrder = 1,
	TxaDuration = -1
}

function PreloadRailgunFX()
	RailTrail_RenderingDesc.Visual = MEDIA_Preload(".\\DATA\\Assets\\FX\\Weapons\\Raygun\\NewRayParticle\\RParticle.TXA")
end

function InitRailgunFX()
	RailTrailSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", RailTrail_GlobalDesc, RailTrail_EmissionDesc, RailTrail_SimulationDesc, RailTrail_RenderingDesc)
end

function EndRailgunFX()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", RailTrailSystemId)
end

UseMuzzleFlare_Master = true
UseMuzzleFlare_Slave = true
local MuzzlePool = {}
local MuzzleIDX = 0

dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
local MuzzleShaderCross = _EngineFuncs[292]([[
	float4 mask = FETCH_B(tx0, TexCoord);
	float4 color = FBX_vector0;
	float4 R = color * mask;
	R *= FBX_vector2.x * FBX_vector2.y;
	R.a = 0;
	RETURN(R);
]])
local MuzzleShaderBrake = _EngineFuncs[292]([[
	float3 camDir = FBX_vector3.xyz;
	float4 mask = FETCH_B(tx0, TexCoord);
	float4 color = FBX_vector1;
	float4 R = color * mask;
	float headFactor = abs(dot(camDir, PosNormale.xyz));
	R *= pow(headFactor, 3);
	R *= FBX_vector2.x * FBX_vector2.y;
	R.a = 0;
	RETURN(R);
]])

function PreloadMuzzle()
	DefaultMuzzleMask_Cross = MEDIA_Preload("./DATA/Assets/FX/MuzzleCross.png")
	DefaultMuzzleMask_Brake = MEDIA_Preload("./DATA/Assets/FX/MuzzleBrake.png")
	MuzzleBrakeScene = MEDIA_Preload("./DATA/Assets/FX/MuzzleBrake.FBX")
	MuzzleCrossScene = MEDIA_Preload("./DATA/Assets/FX/MuzzleCross.FBX")
end

function InitMuzzles()
	MuzzleBrakeIDX = _EngineFuncs[272](MuzzleBrakeScene, "UNIT_QUAD")
	MuzzleCrossIDX = _EngineFuncs[272](MuzzleCrossScene, "UNIT_QUAD")

	for i = 1, 50 do
		local entry = {
			UseCross = true,
			LengthMult = 1,
			RadiusMult = 1,
			Lifetime = -1,
			UseBrake = true,
			ColorCross = Vector4(1, 1, 1, 1),
			ColorBrake = Vector4(1, 1, 1, 1),
			MaskCross = DefaultMuzzleMask_Cross,
			MaskBrake = DefaultMuzzleMask_Brake,
			MatrixCross = Matrix(),
			MatrixBrake = Matrix(),
			QuadCross = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/FX/MuzzleCross.FBX[MUZZLE_CROSS_" .. i .. "]UNIC"),
			QuadBrake = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/FX/MuzzleBrake.FBX[MUZZLE_BRAKE_" .. i .. "]UNIC")
		}

		table.insert(MuzzlePool, entry)
		_CScript.S08620667089072943714790102349857039842514632527(entry.QuadCross, MuzzleCrossIDX, MuzzleShaderCross, Shader_Transp)
		_FFILocalFuncs[105](entry.QuadCross, MuzzleCrossIDX, 2)
		_CScript.S09141530780898188106153502349857039842514632(entry.QuadCross, MuzzleCrossIDX, 0, 0, entry.MaskCross)
		_CScript.S0863045077501208287361270234985703984251(entry.QuadCross, 0, entry.ColorCross)
		_CScript.S08620667089072943714790102349857039842514632527(entry.QuadBrake, MuzzleBrakeIDX, MuzzleShaderBrake, Shader_Transp)
		_FFILocalFuncs[105](entry.QuadBrake, MuzzleBrakeIDX, 2)
		_CScript.S09141530780898188106153502349857039842514632(entry.QuadBrake, MuzzleBrakeIDX, 0, 0, entry.MaskBrake)
		_CScript.S0863045077501208287361270234985703984251(entry.QuadBrake, 1, entry.ColorBrake)
	end
end

MUZZLE_LENS_FLARE_FACTOR = 1

function AddMuzzle(Params)
	if not UseMuzzleFlare_Master and Params.IsMaster then
		return
	end

	if not UseMuzzleFlare_Slave and not Params.IsMaster then
		return
	end

	MuzzleIDX = MuzzleIDX + 1

	if MuzzleIDX > 50 then
		MuzzleIDX = 1
	end

	local muzzle = MuzzlePool[MuzzleIDX]

	if Params.MaskCross then
		muzzle.MaskCross = Params.MaskCross

		_CScript.S09141530780898188106153502349857039842514632(muzzle.QuadCross, MuzzleCrossIDX, 0, 0, muzzle.MaskCross)
	end

	if Params.MaskBrake then
		muzzle.MaskBrake = Params.MaskBrake

		_CScript.S09141530780898188106153502349857039842514632(muzzle.QuadBrake, MuzzleBrakeIDX, 0, 0, muzzle.MaskBrake)
	end

	if Params.ColorCross then
		muzzle.ColorCross = Params.ColorCross

		_CScript.S0863045077501208287361270234985703984251(muzzle.QuadCross, 0, muzzle.ColorCross)
		_CScript.S0863045077501208287361270234985703984251(muzzle.QuadBrake, 0, muzzle.ColorCross)
	end

	if Params.ColorBrake then
		muzzle.ColorBrake = Params.ColorBrake

		_CScript.S0863045077501208287361270234985703984251(muzzle.QuadCross, 1, muzzle.ColorBrake)
		_CScript.S0863045077501208287361270234985703984251(muzzle.QuadBrake, 1, muzzle.ColorBrake)
	end

	if Params.MatrixCross then
		muzzle.MatrixCross = Params.MatrixCross
	end

	if Params.MatrixBrake then
		muzzle.MatrixBrake = Params.MatrixBrake
	end

	if Params.SceneCross then
		muzzle.SceneCross = Params.SceneCross
	end

	if Params.SceneBrake then
		muzzle.SceneBrake = Params.SceneBrake
	end

	if Params.ObjectCross then
		muzzle.ObjectCross = Params.ObjectCross
	end

	if Params.ObjectBrake then
		muzzle.ObjectBrake = Params.ObjectBrake
	end

	if Params.LengthMult then
		muzzle.LengthMult = Params.LengthMult
	end

	if Params.RadiusMult then
		muzzle.RadiusMult = Params.RadiusMult
	end

	muzzle.UseCross = Params.UseCross
	muzzle.UseBrake = Params.UseBrake
	muzzle.LensFlareIntensity = Params.LensFlareIntensity or -1
	muzzle.LensFlareOffset = Params.LensFlareOffset or Vector4(0, 0, 0, 1)
	muzzle.LensFlareOffset.w = 1
	muzzle.Offset = Params.Offset or Vector4()
	muzzle.Offset.w = 0
	muzzle.Lifetime = Params.Lifetime or 50
	muzzle.Life = Params.Lifetime

	if Params.IsMaster == nil then
		Params.IsMaster = false
	end

	muzzle.UseCenter = not Params.IsMaster
	muzzle.LensFlareIntensity = muzzle.LensFlareIntensity * MUZZLE_LENS_FLARE_FACTOR
end

math.randomseed(_CScript.S09231836102136961342571202349857039())

function UpdateMuzzles()
	local HeadMat = _EngineFuncs[352](CAMERA, 1)

	if not HeadMat then
		return
	end

	local headDir = -HeadMat.K
	local headPos = HeadMat.T
	local tmf = TONEMAP_GetSoftStat()

	for i = 1, 50 do
		local muzzle = MuzzlePool[i]

		if muzzle.Lifetime > 0 then
			muzzle.Lifetime = muzzle.Lifetime - _CScript.S0920048163272665575829650234985703984()
			local lifeRatio = math.max(0, muzzle.Lifetime / muzzle.Life)

			if muzzle.Lifetime <= 0 then
				muzzle.Lifetime = -1
			end

			local lensFlareMat, lensFlareColor = nil

			if muzzle.UseBrake then
				local mat = muzzle.MatrixBrake

				if muzzle.SceneBrake and muzzle.ObjectBrake and _CScript.S0427097092706268675145110234985703984251(muzzle.SceneBrake) then
					mat = _EngineFuncs[285](muzzle.SceneBrake, muzzle.ObjectBrake)
				end

				if mat ~= nil then
					mat = mat:Clone()
					local offsetPos = Vector4()

					if muzzle.Offset then
						offsetPos = mat * muzzle.Offset
					end

					mat = mat * muzzle.RadiusMult
					mat.T = mat.T + offsetPos
					local dist = (headPos - mat.T):Norm()
					local attenuation = math.min(math.pow(dist / 50, 4), 1)

					_CScript.S08550122798525662615856702349857039842514(muzzle.QuadBrake, MuzzleBrakeIDX, mat)
					_CScript.S0863045077501208287361270234985703984251(muzzle.QuadBrake, 2, Vector4(lifeRatio, tmf * 150 * attenuation))
					_CScript.S0863045077501208287361270234985703984251(muzzle.QuadBrake, 3, headDir)
					AddFBXToScene(muzzle.QuadBrake)
				end

				lensFlareMat = mat
				lensFlareColor = muzzle.ColorBrake
			end

			if muzzle.UseCross then
				local mat = muzzle.MatrixCross

				if muzzle.SceneCross and muzzle.ObjectCross and _CScript.S0427097092706268675145110234985703984251(muzzle.SceneCross) then
					mat = _EngineFuncs[285](muzzle.SceneCross, muzzle.ObjectCross)
				end

				if mat ~= nil then
					mat = mat:Clone()
					local offsetPos = Vector4()

					if muzzle.Offset then
						offsetPos = mat * muzzle.Offset
					end

					mat.I = mat.I * muzzle.RadiusMult
					mat.J = mat.J * muzzle.LengthMult
					mat.K = mat.K * muzzle.RadiusMult
					mat.T = mat.T + offsetPos
					local dist = (headPos - mat.T):Norm()
					local attenuation = math.min(math.pow(dist / 50, 4), 1)

					_CScript.S08550122798525662615856702349857039842514(muzzle.QuadCross, MuzzleCrossIDX, mat)
					_CScript.S0863045077501208287361270234985703984251(muzzle.QuadCross, 2, Vector4(lifeRatio, tmf * 150 * attenuation))
					AddFBXToScene(muzzle.QuadCross)
				end

				lensFlareColor = muzzle.ColorCross
				lensFlareMat = mat
			end

			if lensFlareMat and muzzle.LensFlareIntensity > 0 then
				local pos = lensFlareMat * muzzle.LensFlareOffset
				local dist = (headPos - pos):Norm()
				local attenuation = 2 / (0.03 * dist)

				if attenuation > 1 then
					attenuation = math.pow(0.03 * dist / 2, 2)
				end

				AddLensFlare(attenuation * muzzle.LensFlareIntensity * tmf * 150 * 2 * lensFlareColor * 0.1, pos, muzzle.UseCenter)
			end
		end
	end
end

local FlagParticles_GlobalDesc = {
	UseFifo = true,
	UniqueId = "FlagParticlesFX",
	MaxParticles = 512,
	BaseName = "FlagParticlesFX_" .. _CScript.S03770792633994897650922102349857039842514(),
	BVMin = Vector4(-1500, -1500, -3000),
	BVMax = Vector4(1500, 1500, 3000)
}
local FlagParticles_EmissionDesc = {
	SpeedVariance = 0.4,
	InitRadius = 100,
	ParticlesPerSecond = 150,
	InitRadiusVariance = 0,
	ParticleLifetimeVariance = 1000,
	InitAngle = 0,
	InitAngleVariance = 180,
	Type = 0,
	Speed = 0.7000000000000001,
	InitSizeVariance = 25,
	ParticleLifetime = 2000,
	InitSize = 65
}
local FlagParticles_SimulationDesc = {
	{
		Probability1 = 0.33,
		Type = 4,
		Probability2 = 0.12,
		Probability3 = 0.33,
		Color1 = Vector4(1, 0.05, 0, 0.5) * 2,
		Color2 = Vector4(0.2, 1, 0, 0.5) * 2,
		Color3 = Vector4(0, 0.2, 1, 0.5) * 2
	},
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1),
		Mid = Vector4(1, 1, 1, 1),
		End = Vector4(1, 1, 1, 0)
	},
	{
		Type = 11
	},
	{
		Factor = 0.0003,
		Type = 6
	},
	{
		ForceFactor = 0.2,
		Type = 19
	},
	{
		CollisionDistance = 200,
		CollisionDelay = 0,
		Type = 9,
		CollisionRestitution = 0,
		KillAfterCol = false
	}
}
local FlagParticles_RenderingDesc = {
	DepthSensibility = 0.5,
	RenderingMode = 1,
	ToneMapFactor = 15,
	GammaFactorRGB = 2.2,
	RandomOffsetTXA = 5,
	BlendTXA = true,
	DrawOrder = 1,
	TxaDuration = FlagParticles_EmissionDesc.ParticleLifetime * 0.4
}

function PreloadFlagParticles()
	FlagParticles_RenderingDesc.Visual = MEDIA_Preload("./DATA/Assets/FX/Confetti/Confetti/Confettilongpaper0000.TXA")
end

function InitFlagParticles()
	FlagParticlesSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", FlagParticles_GlobalDesc, FlagParticles_EmissionDesc, FlagParticles_SimulationDesc, FlagParticles_RenderingDesc)
end

function StartFlagParticles(color, pos)
	local simuDesc = {
		{
			Type = 4,
			Color1 = color,
			Color2 = color,
			Color3 = color
		}
	}

	_EngineFuncs[356](PARTICLES_NEW, "UpdateParticleSystem", FlagParticlesSystemId, nil, simuDesc)

	FlagParticles_EmissionDesc.ParticleToSpawn = FlagParticles_GlobalDesc.MaxParticles
	FlagParticles_EmissionDesc.Position = pos

	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", FlagParticlesSystemId, FlagParticles_EmissionDesc)
end

function EndFlagParticles()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", FlagParticlesSystemId)
end

local CrownParticles_GlobalDesc = {
	UseFifo = true,
	UniqueId = "CrownParticlesFX",
	MaxParticles = 64,
	BaseName = "CrownParticlesFX_" .. _CScript.S03770792633994897650922102349857039842514(),
	BVMin = Vector4(-1500, -1500, -3000),
	BVMax = Vector4(1500, 1500, 3000)
}
local CrownParticles_EmissionDesc = {
	SpeedVariance = 0.4,
	InitRadius = 100,
	ParticlesPerSecond = 150,
	InitRadiusVariance = 0,
	ParticleLifetimeVariance = 1000,
	InitAngle = 90,
	InitAngleVariance = 0,
	Type = 0,
	Speed = 0.7000000000000001,
	InitSizeVariance = 25,
	ParticleLifetime = 2000,
	InitSize = 65
}
local CrownParticles_SimulationDesc = {
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1),
		Mid = Vector4(1, 1, 1, 1),
		End = Vector4(1, 1, 1, 0)
	},
	{
		Factor = 0.0003,
		Type = 6
	},
	{
		ForceFactor = 0.2,
		Type = 19
	},
	{
		CollisionDistance = 200,
		CollisionDelay = 0,
		Type = 9,
		CollisionRestitution = 0,
		KillAfterCol = false
	}
}
local CrownParticles_RenderingDesc = {
	DepthSensibility = 0.5,
	RenderingMode = 1,
	ToneMapFactor = 15,
	GammaFactorRGB = 2.2,
	DrawOrder = 1
}

function PreloadCrownParticles()
	CrownParticles_RenderingDesc.Visual = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusKing.png")
end

function InitCrownParticles()
	CrownParticlesSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", CrownParticles_GlobalDesc, CrownParticles_EmissionDesc, CrownParticles_SimulationDesc, CrownParticles_RenderingDesc)
end

function StartCrownParticles(pos)
	CrownParticles_EmissionDesc.ParticleToSpawn = CrownParticles_GlobalDesc.MaxParticles
	CrownParticles_EmissionDesc.Position = pos

	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", CrownParticlesSystemId, CrownParticles_EmissionDesc)
end

function EndCrownParticles()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", CrownParticlesSystemId)
end

local Confetti_GlobalDesc = {
	UseFifo = true,
	UniqueId = "ConfettiFX",
	MaxParticles = 2048,
	BaseName = "ConfettiFX_" .. _CScript.S03770792633994897650922102349857039842514(),
	BVMin = Vector4(-1500, -1500, -3000),
	BVMax = Vector4(1500, 1500, 3000)
}
local Confetti_EmissionDesc = {
	InitSizeVariance = 10,
	ParticlesPerSecond = 150,
	InitAngleVariance = 180,
	ParticleLifetimeVariance = 10000,
	InitAngle = 0,
	Type = 7,
	ParticleLifetime = 20000,
	InitSize = 35,
	Position = Vector4(10897, -15989, 3200, 1),
	Length = Vector4(400, 0, 0, 0),
	Height = Vector4(0, 1200, 0, 0),
	Width = Vector4(0, 0, 1500, 0)
}
local Confetti_SimulationDesc = {
	{
		Probability1 = 0.33,
		Type = 4,
		Probability2 = 0.12,
		Probability3 = 0.33,
		Color1 = Vector4(1, 0.05, 0, 0.5) * 2,
		Color2 = Vector4(0.2, 1, 0, 0.5) * 2,
		Color3 = Vector4(0, 0.2, 1, 0.5) * 2
	},
	{
		Type = 8,
		Intensity = Vector4(0, 0, -1e-06, 0),
		Variance = Vector4(0.0001, 0.0001, 0.0001, 0)
	},
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1),
		Mid = Vector4(1, 1, 1, 1),
		End = Vector4(1, 1, 1, 0)
	},
	{
		Factor = 0.0003,
		Type = 6
	},
	{
		ForceFactor = 0.2,
		Type = 19
	},
	{
		CollisionDistance = 200,
		CollisionDelay = 0,
		Type = 9,
		CollisionRestitution = 0,
		KillAfterCol = false
	}
}
local Confetti_RenderingDesc = {
	RandomOffsetTXA = 5,
	ToneMapFactor = 15,
	GammaFactorRGB = 2.2,
	DepthSensibility = 0.5,
	RenderingMode = 2,
	ForceNoSorting = false,
	BlendTXA = true,
	DrawOrder = 1,
	TxaDuration = Confetti_EmissionDesc.ParticleLifetime * 0.4
}

function PreloadConfetti()
	Confetti_RenderingDesc.Visual = MEDIA_Preload("./DATA/Assets/FX/Confetti/Confetti/Confettilongpaper0000.TXA")
end

function InitConfetti()
	ConfettiSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", Confetti_GlobalDesc, Confetti_EmissionDesc, Confetti_SimulationDesc, Confetti_RenderingDesc)
	local pos = Vector4(10897, -15989, 3800, 1)
end

function StartConfetti(TeamMedia, param)
	if not TeamMedia then
		_EngineFuncs[351]("Could not set confetti color (specified TeamMedia is nil)")

		return
	end

	local simuDesc = {
		{
			Type = 4,
			Color1 = TeamMedia.ConfettiColor1,
			Color2 = TeamMedia.ConfettiColor2,
			Color3 = TeamMedia.ConfettiColor3
		}
	}

	_EngineFuncs[356](PARTICLES_NEW, "UpdateParticleSystem", ConfettiSystemId, nil, simuDesc)
	_CScript.S089911207579056319704596023498570(SndID, "Play_Sfx_BackToLobby_PartyJingle")

	if param then
		Confetti_EmissionDesc.ParticleToSpawn = param.ParticleToSpawn or Confetti_GlobalDesc.MaxParticles
		Confetti_EmissionDesc.Position = param.Position or Vector4(10897, -15989, 3200, 1)
		Confetti_EmissionDesc.Length = param.Length or Vector4(400, 0, 0, 0)
		Confetti_EmissionDesc.Height = param.Height or Vector4(0, 1200, 0, 0)
		Confetti_EmissionDesc.Width = param.Width or Vector4(0, 0, 1500, 0)
	else
		Confetti_EmissionDesc.ParticleToSpawn = Confetti_GlobalDesc.MaxParticles
		Confetti_EmissionDesc.Position = Vector4(10897, -15989, 3200, 1)
		Confetti_EmissionDesc.Length = Vector4(400, 0, 0, 0)
		Confetti_EmissionDesc.Height = Vector4(0, 1200, 0, 0)
		Confetti_EmissionDesc.Width = Vector4(0, 0, 1500, 0)
	end

	if ConfettiIsFrozen then
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", ConfettiSystemId, false)

		ConfettiIsFrozen = false
	end

	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", ConfettiSystemId, Confetti_EmissionDesc)
end

function StopConfetti()
	if not ConfettiIsFrozen then
		ConfettiIsFrozen = true

		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", ConfettiSystemId, true)
	end
end

function EndConfetti()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", ConfettiSystemId)
end

local Ball_GlobalDesc = {
	UseFifo = true,
	UniqueId = "BallFX",
	MaxParticles = 768,
	BaseName = "BallFX_" .. _CScript.S03770792633994897650922102349857039842514(),
	BVMin = Vector4(-1500, -1500, -3000),
	BVMax = Vector4(1500, 1500, 3000)
}
local Ball_EmissionDesc = {
	InitSizeVariance = 10,
	InitRadius = 20,
	ParticlesPerSecond = 150,
	ParticleLifetimeVariance = 1500,
	InitRadiusVariance = 10,
	InitMassVariance = 0.01,
	SpeedVariance = 6,
	InitAngle = 0,
	InitAngleVariance = 180,
	Type = 0,
	Speed = 0,
	ParticleLifetime = 750,
	InitSize = 35,
	Position = Vector4(10897, -15989, 3200, 1)
}
local Ball_SimulationDesc = {
	{
		Probability1 = 0.33,
		Type = 4,
		Probability2 = 0.12,
		Probability3 = 0.33,
		Color1 = Vector4(1, 0.05, 0, 0.5) * 2,
		Color2 = Vector4(0.2, 1, 0, 0.5) * 2,
		Color3 = Vector4(0, 0.2, 1, 0.5) * 2
	},
	{
		Type = 8,
		Intensity = Vector4(0, 0, -1e-06, 0),
		Variance = Vector4(0.0001, 0.0001, 0.0001, 0) * 2
	},
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1),
		Mid = Vector4(1, 1, 1, 1),
		End = Vector4(1, 1, 1, 0)
	},
	{
		Factor = 0.001,
		Type = 6
	}
}
local Ball_RenderingDesc = {
	RandomOffsetTXA = 5,
	ToneMapFactor = 15,
	GammaFactorRGB = 2.2,
	DepthSensibility = 0.5,
	RenderingMode = 2,
	ForceNoSorting = false,
	BlendTXA = true,
	DrawOrder = 1,
	TxaDuration = Confetti_EmissionDesc.ParticleLifetime * 0.4
}
local BallTrait_GlobalDesc = {
	UseFifo = true,
	UniqueId = "BallTrait",
	MaxParticles = 50,
	BaseName = "BallTraitFX_" .. _CScript.S03770792633994897650922102349857039842514(),
	BVMin = Vector4(-1500, -1500, -3000),
	BVMax = Vector4(1500, 1500, 3000)
}
local BallTrait_EmissionDesc = {
	InitSizeVariance = 0,
	InitRadius = 20,
	ParticlesPerSecond = 150,
	ParticleLifetimeVariance = 0,
	InitRadiusVariance = 20,
	InitMassVariance = 0.05,
	SpeedVariance = 3,
	InitAngle = 0,
	InitAngleVariance = 180,
	Type = 0,
	Speed = 0,
	ParticleLifetime = 500,
	InitSize = 10,
	Position = Vector4(10897, -15989, 3200, 1)
}
local BallTrait_SimulationDesc = {
	{
		Probability1 = 0.33,
		Type = 4,
		Probability2 = 0.12,
		Probability3 = 0.33,
		Color1 = Vector4(1, 0.05, 0, 0.5) * 2,
		Color2 = Vector4(0.2, 1, 0, 0.5) * 2,
		Color3 = Vector4(0, 0.2, 1, 0.5) * 2
	},
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1) * 2,
		End = Vector4(1, 1, 1, 1) * 0
	},
	{
		Factor = 0.001,
		Type = 6
	},
	{
		Factor = 10,
		Type = 12
	}
}
local BallTrait_RenderingDesc = {
	RandomOffsetTXA = 5,
	ToneMapFactor = 15,
	GammaFactorRGB = 2.2,
	DepthSensibility = 0.5,
	RenderingMode = 1,
	ForceNoSorting = false,
	BlendTXA = true,
	DrawOrder = 1,
	TxaDuration = Confetti_EmissionDesc.ParticleLifetime * 0.4
}

function PreloadBall()
	Ball_RenderingDesc.Visual = MEDIA_Preload("./DATA/Assets/FX/Confetti/Confetti/Confettilongpaper0000.TXA")
	BallTrait_RenderingDesc.Visual = _CScript.S04260337395015127791801002349857("./DATA/MAPS/Blured_Circle.tga")
end

function InitBall()
	BallSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", Ball_GlobalDesc, Ball_EmissionDesc, Ball_SimulationDesc, Ball_RenderingDesc)
	BallTraitSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", BallTrait_GlobalDesc, BallTrait_EmissionDesc, BallTrait_SimulationDesc, BallTrait_RenderingDesc)
end

function StartBall(Position)
	_CScript.S089911207579056319704596023498570(SndID, "Play_SFX_LobbyQuidditch_Score")

	Ball_EmissionDesc.Position = Position or Vector4(10897, -15989, 3200, 1)
	local cam = _EngineFuncs[352](WORLDIA, 10)
	local dist = (cam.T - Ball_EmissionDesc.Position):Norm()
	local n = math.min(dist / 1250, 1)
	n = math.pow(n, 1.5)
	local count = math.floor(n * (Ball_GlobalDesc.MaxParticles - 6) + 6)
	Ball_EmissionDesc.ParticleToSpawn = count
	count = math.floor(n * (BallTrait_GlobalDesc.MaxParticles - 2) + 2)
	BallTrait_EmissionDesc.ParticleToSpawn = count
	BallTrait_EmissionDesc.Position = Position or Vector4(10897, -15989, 3200, 1)

	if BallIsFrozen then
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", BallSystemId, false)
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", BallTraitSystemId, false)

		BallIsFrozen = false
	end

	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", BallSystemId, Ball_EmissionDesc)
	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", BallTraitSystemId, BallTrait_EmissionDesc)
end

function StopBall()
	if not BallIsFrozen then
		BallIsFrozen = true

		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", BallSystemId, true)
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", BallTraitSystemId, true)
	end
end

function EndBall()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", BallSystemId)
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", BallTraitSystemId)
end

local Shop_GlobalDesc = {
	UseFifo = true,
	UniqueId = "ShopFX",
	MaxParticles = 50,
	BaseName = "ShopFX_" .. _CScript.S03770792633994897650922102349857039842514(),
	BVMin = Vector4(-300, -300, -300),
	BVMax = Vector4(300, 300, 300)
}
local Shop_EmissionDesc = {
	InitSizeVariance = 2,
	InitRadius = 20,
	ParticlesPerSecond = 10,
	ParticleLifetimeVariance = 1500,
	InitRadiusVariance = 10,
	InitMassVariance = 0.01,
	SpeedVariance = 3,
	InitAngle = 0,
	InitAngleVariance = 180,
	Type = 0,
	Speed = 0,
	ParticleLifetime = 750,
	InitSize = 3,
	Position = Vector4(10897, -15989, 3200, 1)
}
local Shop_SimulationDesc = {
	{
		Probability1 = 0.33,
		Type = 4,
		Probability2 = 0.12,
		Probability3 = 0.33,
		Color1 = Vector4(0.5, 1, 1, 0.5) * 2,
		Color2 = Vector4(0.8, 1, 1, 0.5) * 2,
		Color3 = Vector4(0, 0.5, 0.5, 0.5) * 2
	},
	{
		Type = 8,
		Intensity = Vector4(0, 0, -1e-06, 0),
		Variance = Vector4(0.0001, 0.0001, 0.0001, 0) * 2
	},
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1),
		Mid = Vector4(1, 1, 1, 1),
		End = Vector4(1, 1, 1, 0)
	},
	{
		Factor = 0.001,
		Type = 6
	}
}
local Shop_RenderingDesc = {
	RandomOffsetTXA = 5,
	ToneMapFactor = 15,
	GammaFactorRGB = 2.2,
	DepthSensibility = 0.5,
	RenderingMode = 2,
	ForceNoSorting = false,
	BlendTXA = true,
	DrawOrder = 1,
	TxaDuration = Confetti_EmissionDesc.ParticleLifetime * 0.4
}
local ShopTrait_GlobalDesc = {
	UseFifo = true,
	UniqueId = "ShopTrait",
	MaxParticles = 50,
	BaseName = "ShopTraitFX_" .. _CScript.S03770792633994897650922102349857039842514(),
	BVMin = Vector4(-300, -300, -300),
	BVMax = Vector4(300, 300, 300)
}
local ShopTrait_EmissionDesc = {
	InitSizeVariance = 0,
	InitRadius = 20,
	ParticlesPerSecond = 10,
	ParticleLifetimeVariance = 0,
	InitRadiusVariance = 20,
	InitMassVariance = 0.05,
	SpeedVariance = 3,
	InitAngle = 0,
	InitAngleVariance = 180,
	Type = 0,
	Speed = 0,
	ParticleLifetime = 500,
	InitSize = 1,
	Position = Vector4(10897, -15989, 3200, 1)
}
local ShopTrait_SimulationDesc = {
	{
		Probability1 = 0.33,
		Type = 4,
		Probability2 = 0.12,
		Probability3 = 0.33,
		Color1 = Vector4(0.5, 1, 1, 0.5),
		Color2 = Vector4(0.8, 1, 1, 0.5),
		Color3 = Vector4(0, 0.5, 0.5, 0.5)
	},
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1) * 2,
		End = Vector4(1, 1, 1, 1) * 0
	},
	{
		Factor = 0.001,
		Type = 6
	},
	{
		Factor = 10,
		Type = 12
	}
}
local ShopTrait_RenderingDesc = {
	RandomOffsetTXA = 5,
	ToneMapFactor = 15,
	GammaFactorRGB = 2.2,
	DepthSensibility = 0.5,
	RenderingMode = 1,
	ForceNoSorting = false,
	BlendTXA = true,
	DrawOrder = 1,
	TxaDuration = Confetti_EmissionDesc.ParticleLifetime * 0.4
}

function PreloadShop()
	Shop_RenderingDesc.Visual = MEDIA_Preload("./DATA/Assets/FX/Confetti/Confetti/Confettilongpaper0000.TXA")
	ShopTrait_RenderingDesc.Visual = _CScript.S04260337395015127791801002349857("./DATA/MAPS/Blured_Circle.tga")
end

function InitShop()
	ShopSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", Shop_GlobalDesc, Shop_EmissionDesc, Shop_SimulationDesc, Shop_RenderingDesc)
	ShopTraitSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", ShopTrait_GlobalDesc, ShopTrait_EmissionDesc, ShopTrait_SimulationDesc, ShopTrait_RenderingDesc)
end

function StartShop(Position)
	Shop_EmissionDesc.Position = Position or Vector4(10897, -15989, 3200, 1)
	local n = 1
	local count = math.floor(n * (Shop_GlobalDesc.MaxParticles - 6) + 6)
	Shop_EmissionDesc.ParticleToSpawn = count
	count = math.floor(n * (ShopTrait_GlobalDesc.MaxParticles - 2) + 2)
	ShopTrait_EmissionDesc.ParticleToSpawn = count
	ShopTrait_EmissionDesc.Position = Position or Vector4(10897, -15989, 3200, 1)

	if ShopIsFrozen then
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", ShopSystemId, false)
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", ShopTraitSystemId, false)

		ShopIsFrozen = false
	end

	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", ShopSystemId, Shop_EmissionDesc)
	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", ShopTraitSystemId, ShopTrait_EmissionDesc)
end

function StopShop()
	if not ShopIsFrozen then
		ShopIsFrozen = true

		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", ShopSystemId, true)
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", ShopTraitSystemId, true)
	end
end

function EndShop()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", ShopSystemId)
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", ShopTraitSystemId)
end

local PEBBLES_PARTICLES_COUNT_1 = 250
local PEBBLES_PARTICLES_COUNT_2 = 50
local Pebbles_GlobalDesc = {
	UniqueId = "PebblesFX",
	BaseName = "Pebbles" .. _CScript.S03770792633994897650922102349857039842514(),
	BVMin = Vector4(-1000, -1000, -1000),
	BVMax = Vector4(1000, 1000, 1000)
}
local Pebbles_EmissionDesc = {
	Exponent = 1,
	ParticlesPerSecond = 50000,
	InitRadiusVariance = 500,
	InitAgeFactor = 0,
	SpeedVariance = 0,
	InitAngle = 0,
	SpeedVarianceAnyDir = 0.00025,
	Type = 0,
	ParticlesPerSecondVariance = 0,
	InitRadius = 500,
	Aperture = 40,
	ParticleLifetimeVariance = 5000,
	InitAngleVariance = 180,
	Speed = 0,
	InitSizeVariance = 0,
	ParticleLifetime = 30000,
	InitSize = 6,
	MaxParticles = PEBBLES_PARTICLES_COUNT_1,
	Position = Vector4(),
	InitColor = Vector4(1, 0.8, 0.7, 1)
}
local Pebbles_SimulationDesc = {
	{
		DistEndFade = 1100,
		DistBeginFade = 800,
		Type = 17,
		SphereCenter = Vector4()
	},
	{
		Value = 0,
		TemporalVariance = 0,
		ParticuleVariance = 1,
		Type = 5
	},
	{
		ForceFactor = 0.05,
		OnTouch_AgeFactor = 1,
		Type = 19
	},
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1),
		Mid = Vector4(1, 1, 1, 1),
		End = Vector4(1, 1, 1, 0)
	}
}
local Pebbles_RenderingDesc = {
	NearSensibility = 0.005,
	GammaFactorAlpha = 2.2,
	ToneMapFactor = 20,
	GammaFactorRGB = 2.2,
	RandomOffsetTXA = 0.5,
	DepthSensibility = 0.05,
	RenderingMode = 2,
	ForceNoSorting = true,
	BlendTXA = true,
	DrawOrder = 1,
	TxaDuration = 2000
}

function PreloadPebblesFX()
	Pebbles_RenderingDesc.Visual = MEDIA_Preload("./DATA/Assets/FX/Peebles/IceChunkA/Ice_A-0000.TXA")
	PebblesMedia = {
		[Pebbles_RenderingDesc.Visual] = 1
	}
end

function InitPebblesFX()
	Pebbles_EmissionDesc.MaxParticles = PEBBLES_PARTICLES_COUNT_1
	PebblesSystemId1 = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", Pebbles_GlobalDesc, Pebbles_EmissionDesc, Pebbles_SimulationDesc, Pebbles_RenderingDesc)
	Pebbles_GlobalDesc.UniqueId = "PebblesFX2"
	Pebbles_EmissionDesc.MaxParticles = PEBBLES_PARTICLES_COUNT_1
	PebblesSystemId2 = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", Pebbles_GlobalDesc, Pebbles_EmissionDesc, Pebbles_SimulationDesc, Pebbles_RenderingDesc)
	Pebbles_GlobalDesc.UniqueId = "PebblesFX3"
	Pebbles_EmissionDesc.MaxParticles = PEBBLES_PARTICLES_COUNT_1
	PebblesSystemId3 = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", Pebbles_GlobalDesc, Pebbles_EmissionDesc, Pebbles_SimulationDesc, Pebbles_RenderingDesc)

	_EngineFuncs[356](PARTICLES_NEW, "StartParticleSystem", PebblesSystemId1)
	_EngineFuncs[356](PARTICLES_NEW, "StartParticleSystem", PebblesSystemId2)
	_EngineFuncs[356](PARTICLES_NEW, "StartParticleSystem", PebblesSystemId3)
end

local LastCamPos = nil

function UpdatePebblesFX()
	if PebblesSystemId1 and PebblesSystemId2 and PebblesSystemId3 then
		local cam = _EngineFuncs[352](WORLDIA, 4)

		if cam then
			if LastCamPos then
				local delta = cam.T - LastCamPos
				delta.w = 0
				local EmiterCenter = cam.T:Clone() + 27 * delta
				EmiterCenter.w = 1
				Pebbles_EmissionDesc.Position = EmiterCenter
				Pebbles_SimulationDesc[1].SphereCenter = EmiterCenter
				local emit = {
					Position = EmiterCenter
				}
				local simu = {
					{
						DistEndFade = 600,
						DistBeginFade = 500,
						Type = 17,
						SphereCenter = EmiterCenter
					}
				}

				_EngineFuncs[384](PARTICLES_NEW, "UpdateParticleSystem", PebblesSystemId1, emit, simu)
				_EngineFuncs[384](PARTICLES_NEW, "UpdateParticleSystem", PebblesSystemId2, emit, simu)
				_EngineFuncs[384](PARTICLES_NEW, "UpdateParticleSystem", PebblesSystemId3, emit, simu)
			end

			LastCamPos = cam.T:Clone()
		end
	end
end

function HidePebbles(bHide)
	if HasPebbles1 then
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", PebblesSystemId1, bHide)
	end

	if HasPebbles2 then
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", PebblesSystemId2, bHide)
	end

	if HasPebbles3 then
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", PebblesSystemId3, bHide)
	end
end

function EndPebblesFX()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", PebblesSystemId1)
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", PebblesSystemId2)
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", PebblesSystemId3)
end

local Anchoring_GlobalDesc = {
	UniqueId = "AnchoringFX",
	BaseName = "Anchoring" .. _CScript.S03770792633994897650922102349857039842514(),
	BVMin = Vector4(-1000, -1000, -1000),
	BVMax = Vector4(1000, 1000, 1000)
}
local Anchoring_EmissionDesc = {
	MaxParticles = 150,
	Exponent = 1,
	ParticlesPerSecond = 50000,
	InitRadiusVariance = 50,
	InitAgeFactor = 0,
	SpeedVariance = 0,
	InitAngle = 0,
	SpeedVarianceAnyDir = 0.00025,
	Type = 0,
	ParticlesPerSecondVariance = 0,
	InitRadius = 100,
	Aperture = 40,
	ParticleLifetimeVariance = 5000,
	InitAngleVariance = 180,
	Speed = 0,
	InitSizeVariance = 0,
	ParticleLifetime = 30000,
	InitSize = 0.3,
	Position = Vector4(),
	InitColor = Vector4(1, 0.8, 0.7, 1)
}
local Anchoring_SimulationDesc = {
	{
		DistEndFade = 120,
		DistBeginFade = 80,
		Type = 17,
		SphereCenter = Vector4()
	},
	{
		Value = 0,
		TemporalVariance = 0,
		ParticuleVariance = 1,
		Type = 5
	},
	{
		ForceFactor = 0.05,
		OnTouch_AgeFactor = 1,
		Type = 19
	},
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 0.45),
		Mid = Vector4(1, 1, 1, 0.45),
		End = Vector4(1, 1, 1, 0)
	},
	{
		Type = 23,
		Value = Vector4(1, 1, 1, 1)
	}
}
local Anchoring_RenderingDesc = {
	NearSensibility = 0.005,
	GammaFactorAlpha = 2.2,
	ToneMapFactor = 20,
	GammaFactorRGB = 2.2,
	RandomOffsetTXA = 0.5,
	DepthSensibility = 0.05,
	RenderingMode = 2,
	ForceNoSorting = true,
	BlendTXA = true,
	DrawOrder = 1,
	TxaDuration = 2000
}

function PreloadAnchoringFX()
	Anchoring_RenderingDesc.Visual = MEDIA_Preload("./DATA/MAPS/Blured_Circle.tga")
end

function InitAnchoringFX()
	AnchoringSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", Anchoring_GlobalDesc, Anchoring_EmissionDesc, Anchoring_SimulationDesc, Anchoring_RenderingDesc)

	_EngineFuncs[356](PARTICLES_NEW, "StartParticleSystem", AnchoringSystemId)
end

local LastCamPos = nil
local AnchoringCutThreshold = 1.5
local AnchoringFadeInTimer = -1
local AnchoringIsCutting = false
local AnchoringFadeInTime = 100

function UpdateAnchoringFX()
	if AnchoringSystemId then
		local cam = _EngineFuncs[352](WORLDIA, 10)

		if cam then
			if LastCamPos then
				local delta = cam.T - LastCamPos
				delta.w = 0
				local lifetime = Anchoring_EmissionDesc.ParticlesPerSecond
				local variance = Anchoring_EmissionDesc.ParticlesPerSecondVariance

				if AnchoringCutThreshold < delta:Norm() then
					lifetime = 1
					variance = 1
					AnchoringIsCutting = true
				elseif AnchoringIsCutting then
					AnchoringIsCutting = false
					AnchoringFadeInTimer = AnchoringFadeInTime
				end

				local globalColorMult = 1

				if AnchoringFadeInTimer > 0 then
					AnchoringFadeInTimer = AnchoringFadeInTimer - _CScript.S0920048163272665575829650234985703984()
					globalColorMult = math.min(math.max(0, 1 - AnchoringFadeInTimer / AnchoringFadeInTime), 1)
					globalColorMult = math.pow(globalColorMult, 0.5)
				end

				local EmiterCenter = cam.T:Clone() + 0 * delta
				EmiterCenter.w = 1
				local a = Anchoring_SimulationDesc[1].DistBeginFade
				local b = Anchoring_SimulationDesc[1].DistEndFade
				local emit = {
					Position = EmiterCenter,
					ParticlesPerSecond = lifetime,
					ParticlesPerSecondVariance = variance
				}
				local simu = {
					{
						Type = 17,
						SphereCenter = EmiterCenter,
						DistBeginFade = a,
						DistEndFade = b
					},
					{
						Type = 23,
						Value = Vector4(1, 1, 1, globalColorMult)
					}
				}
				local render = {
					NearSensibility = 0.01 / (0.4 * delta:Norm() + 0.2)
				}

				_EngineFuncs[384](PARTICLES_NEW, "UpdateParticleSystem", AnchoringSystemId, emit, simu, render)
			end

			LastCamPos = cam.T:Clone()
		end
	end
end

function EndAnchoringFX()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", AnchoringSystemId)
end

local RocketTrailFX_GlobalDesc = {
	UseFifo = true,
	MaxParticles = 64,
	UniqueId = "RocketTrailFX",
	BaseName = "RocketTrailFX" .. _CScript.S03770792633994897650922102349857039842514()
}
local RocketTrailFX_EmissionParams = {
	InitMass = 1,
	Exponent = 0.6,
	InitSizeVariance = 5,
	ParticleLifetimeVariance = 800,
	Aperture = 15,
	InitMassVariance = 0.1,
	SpeedVariance = 0.1,
	Type = 1,
	Speed = 0.3,
	ParticleToSpawn = 10,
	ParticleLifetime = 2500,
	InitSize = 250,
	InitColor = Vector4(1, 0.5, 0.5, 5)
}
local RocketTrailFX_SimulationParams = {
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1),
		Mid = Vector4(1, 1, 1, 1),
		End = Vector4(1, 1, 1, 0)
	},
	{
		End = 2.5,
		Start = 1,
		Type = 2
	},
	{
		Value = 0,
		TemporalVariance = 0,
		ParticuleVariance = 30,
		Type = 5
	}
}
local RocketTrailFX_RenderingDesc = {
	DepthSensibility = 0.05,
	GammaFactorAlpha = 2.2,
	ToneMapFactor = 35,
	GammaFactorRGB = 2.2,
	RenderingMode = 1,
	DrawOrder = 1,
	TxaDuration = -1
}

function PreloadRocketTrailFX()
	RocketTrailFX_RenderingDesc.Visual = MEDIA_Preload("./DATA/Assets/FX/Explosions/Fire03/xFire3.txa")
end

function InitRocketTrailFX()
	RocketTrailFXSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", RocketTrailFX_GlobalDesc, RocketTrailFX_EmissionParams, RocketTrailFX_SimulationParams, RocketTrailFX_RenderingDesc)
end

function EndRocketTrailFX()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", RocketTrailFXSystemId)
end

local DbSkins = dofile(".\\DATA\\DATABASES\\DB_Skins.lua")
local SKIN_SHADER_TRANSP_FAKE_LIGHT = [[
	float gamma = vector0.x;
	float illum = vector0.y;
	float4 Albedo = FETCH_B(tx0,TexCoord);
	Albedo.rgb = pow(Albedo.rgb, 2.2);
	Albedo.xyz *= pow(dot(PosNormale.xyz, normalize(vector1.xyz)) * 0.5 + illum, 4) * 2.0;
	Albedo.xyz = saturate(Albedo.xyz);
	

	float2 txc2 = TexCoord2 * Scene_vector2.xy;
	float skinFactor = 1 - saturate((Albedo.a - 0.9) / 0.1);
	float4 skinPatternAlbedo = FETCH_B(Scene_texture0, txc2);
	skinPatternAlbedo.rgb = pow(skinPatternAlbedo.rgb, 2.2);
	Albedo.rgb = lerp(Albedo.rgb, skinPatternAlbedo.rgb * Scene_vector0.rgb, skinFactor * Scene_vector2.z);

	Albedo.a = 1;

	RETURN(Albedo);
]]

function PreloadSkin()
	if _CScript.S0012161490807920329185850234985703984251463("build") then
		for _, v in pairs(DbSkins.DbElements) do
			MEDIA_Preload(v.Albedo)

			if v.Prender ~= nil then
				MEDIA_Preload(v.Prender)
			end
		end
	end

	ShaderSkin = CreateShaderOpaqueVariant(SKIN_SHADER)
	ShaderSkinTranspFakeLight = _EngineFuncs[292](SKIN_SHADER_TRANSP_FAKE_LIGHT)
end

function ApplySkinID(sceneMediaIndex, skinID)
	_CScript.S08620667089072943714790102349857039842514632527(sceneMediaIndex, -1, ShaderSkin, Shader_Opaque[1])

	local skin = DbSkins.DbElements[skinID] or {}
	local debugParams = DbSkins.DbElements.DEBUG

	if debugParams then
		skin = DbSkins.DbElements[debugParams.Skin]
	end

	if skin.Albedo then
		skin.AlbedoMedia = skin.AlbedoMedia or _CScript.S04260337395015127791801002349857(skin.Albedo)

		_CScript.S0867062688769552188421350234985703984251463(sceneMediaIndex, 0, skin.AlbedoMedia)
	end

	if skin.Prender then
		skin.PrenderMedia = skin.PrenderMedia or _CScript.S04260337395015127791801002349857(skin.Prender)

		_CScript.S0867062688769552188421350234985703984251463(sceneMediaIndex, 1, skin.PrenderMedia)
	end

	_CScript.S086813098043804875088019023498570398425146(sceneMediaIndex, 0, skin.AlbedoMultiplier or Vector4(1, 1, 1, 1))
	_CScript.S086813098043804875088019023498570398425146(sceneMediaIndex, 1, skin.PrenderMultiplier or Vector4(1, 1, 1, 1))

	local tiling = skin.Tiling or Vector4(1, 1, 1, 1)
	tiling.z = skin.AlbedoMedia and 1 or 0
	tiling.w = skin.PrenderMedia and 1 or 0

	_CScript.S086813098043804875088019023498570398425146(sceneMediaIndex, 2, tiling)
end

function OnLoadWorld(parameters)
	local pebblesVisual1 = parameters.AnchoringVisual1
	local pebblesVisual2 = parameters.AnchoringVisual2
	local pebblesVisual3 = parameters.AnchoringVisual3
	local pebblesTxaDuration1 = parameters.AnchoringTxaDuration1 or 4000
	local pebblesTxaDuration2 = parameters.AnchoringTxaDuration2 or 4000
	local pebblesTxaDuration3 = parameters.AnchoringTxaDuration3 or 4000
	local pebblesSize1 = parameters.AnchoringSize1 or 6
	local pebblesSize2 = parameters.AnchoringSize2 or 6
	local pebblesSize3 = parameters.AnchoringSize3 or 6
	local pebblesSizeVariance1 = parameters.AnchoringSizeVariance1 or 6
	local pebblesSizeVariance2 = parameters.AnchoringSizeVariance2 or 6
	local pebblesSizeVariance3 = parameters.AnchoringSizeVariance3 or 6
	local pebblesMultFactor1 = parameters.AnchoringMultFactor1 or 1
	local pebblesMultFactor2 = parameters.AnchoringMultFactor2 or 1
	local pebblesMultFactor3 = parameters.AnchoringMultFactor3 or 1
	local pebblesCount1 = math.abs(parameters.AnchoringCount1 or PEBBLES_PARTICLES_COUNT_1)
	local pebblesCount2 = math.abs(parameters.AnchoringCount2 or 0)
	local pebblesCount3 = math.abs(parameters.AnchoringCount3 or 0)
	local pebblesMaxParticles1 = pebblesCount1
	local pebblesMaxParticles2 = pebblesCount2
	local pebblesMaxParticles3 = pebblesCount3
	HasPebbles1 = false
	HasPebbles2 = false
	HasPebbles3 = false

	for media, _ in pairs(PebblesMedia) do
		_EngineFuncs[296](media)
	end

	PebblesMedia = {}

	if not pebblesVisual1 or pebblesMaxParticles1 <= 0 then
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", PebblesSystemId1, true)
	else
		local media = _CScript.S04260337395015127791801002349857(pebblesVisual1)
		PebblesMedia[media] = 1

		_EngineFuncs[356](PARTICLES_NEW, "UpdateParticleSystem", PebblesSystemId1, {
			MaxParticles = pebblesMaxParticles1,
			InitSize = pebblesSize1,
			InitSizeVariance = pebblesSizeVariance1
		}, nil, {
			Visual = media,
			TxaDuration = pebblesTxaDuration1,
			ToneMapFactor = 20 * pebblesMultFactor1
		})
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", PebblesSystemId1, false)

		HasPebbles1 = true
	end

	if not pebblesVisual2 or pebblesMaxParticles2 <= 0 then
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", PebblesSystemId2, true)
	else
		local media = _CScript.S04260337395015127791801002349857(pebblesVisual2)
		PebblesMedia[media] = 1

		_EngineFuncs[356](PARTICLES_NEW, "UpdateParticleSystem", PebblesSystemId2, {
			MaxParticles = pebblesMaxParticles2,
			InitSize = pebblesSize2,
			InitSizeVariance = pebblesSizeVariance2
		}, nil, {
			Visual = media,
			TxaDuration = pebblesTxaDuration2,
			ToneMapFactor = 20 * pebblesMultFactor2
		})
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", PebblesSystemId2, false)

		HasPebbles2 = true
	end

	if not pebblesVisual3 or pebblesMaxParticles3 <= 0 then
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", PebblesSystemId3, true)
	else
		local media = _CScript.S04260337395015127791801002349857(pebblesVisual3)
		PebblesMedia[media] = 1

		_EngineFuncs[356](PARTICLES_NEW, "UpdateParticleSystem", PebblesSystemId3, {
			MaxParticles = pebblesMaxParticles3,
			InitSize = pebblesSize3,
			InitSizeVariance = pebblesSizeVariance3
		}, nil, {
			Visual = media,
			TxaDuration = pebblesTxaDuration3,
			ToneMapFactor = 20 * pebblesMultFactor3
		})
		_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", PebblesSystemId3, false)

		HasPebbles3 = true
	end

	StopConfetti()
end

function PreloadAI()
	PARTICLES_NEW = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES_NEW.LUA")

	PreloadExplosionsFX()
	PreloadShieldFX()
	PreloadEnergyArc()
	PreloadShotgunFX()
	PreloadMuzzle()
	PreloadConfetti()
	PreloadBall()
	PreloadShop()
	PreloadFlagParticles()
	PreloadCrownParticles()
	PreloadPebblesFX()
	PreloadAnchoringFX()
	PreloadRailgunFX()
	PreloadRocketTrailFX()
	PreloadSkin()
	PreloadParticleVoxelFX()
	PreloadParticleLevelUpFX()
	PreloadAttraction()
	PreloadRayLight()
	PreloadImpactSparksFX()

	return MediasToPreload
end

function InitAI()
	InitExplosionsFX()
	InitShieldFX()
	InitEnergyArc()
	InitShotgunFX()
	InitMuzzles()
	InitConfetti()
	InitBall()
	InitShop()
	InitFlagParticles()
	InitCrownParticles()
	InitPebblesFX()
	InitAnchoringFX()
	InitRailgunFX()
	InitRocketTrailFX()
	InitParticleVoxelFX()
	InitParticleLevelUpFX()
	InitSpawnFX()
	InitAttraction()
	InitRayLight()
	InitImpactSparksFX()

	SndID = _CScript.S089407029592557573503077023498570398("MAN_FX")

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](180, "DisplayAI")
end

MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function DisplayAI()
	UpdateMuzzles()
end

function UpdateAI()
	UpdateExplosionsFX()
	UpdateRayLight()
	UpdatePebblesFX()
	UpdateAnchoringFX()
	UpdateSpawnFX()
	UpdateAttraction()
end

function End()
	EndExplosionsFX()
	EndShieldFX()
	EndEnergyArc()
	EndShotgunFX()
	EndConfetti()
	EndBall()
	EndShop()
	EndFlagParticles()
	EndCrownParticles()
	EndPebblesFX()
	EndAnchoringFX()
	EndRailgunFX()
	EndRocketTrailFX()
	EndParticleVoxelFX()
	EndParticleLevelUpFX()
	EndImpactSparksFX()
end

local GlobalDescVoxel = {
	UseFifo = true,
	UseRandomLinear = true,
	UniqueId = "BreakableVoxel",
	MaxParticles = 2560,
	BVMin = Vector4(-1000, -1000, -1000),
	BVMax = Vector4(1000, 1000, 1000)
}
local EmissionDescVoxel = {
	InitAngle = 0,
	ParticleLifetime = 800,
	ParticlesPerSecond = 0,
	Type = 9,
	ParticlesPerSecondVariance = 0,
	ParticleLifetimeVariance = 700,
	InitAngleVariance = 0,
	Position = Vector4()
}
local SimulationDescVoxel = {
	{
		Probability1 = 0.33,
		Type = 4,
		Probability2 = 0.33,
		Probability3 = 0.33,
		Color1 = Vector4(1, 1, 1, 1) * 2,
		Color2 = Vector4(0.3, 0.3, 0.3, 1) * 2,
		Color3 = Vector4(0.6, 0.6, 0.6, 1) * 2
	},
	{
		Type = 8,
		Intensity = Vector4(0, 0, -1e-06, 0),
		Variance = Vector4(0.0001, 0.0001, 0.0001, 0)
	},
	{
		Type = 21,
		Start = Vector4(1, 1, 1, 1),
		Mid = Vector4(1, 1, 1, 1),
		End = Vector4(1, 1, 1, 0) * 0
	},
	{
		Factor = 2,
		Type = 12
	},
	{
		CollisionDistance = 100,
		CollisionRestitution = 0,
		Type = 9
	}
}
local RenderingDescVoxel = {
	ToneMapFactor = 1.6,
	GammaFactorAlpha = 2.2,
	NearSensibility = 0.05,
	GammaFactorRGB = 2.2,
	CPLDiffuseFactor = 0,
	DepthSensibility = 0.05,
	RenderingMode = 1,
	DrawOrder = 1,
	TxaDuration = 2000
}

function PreloadParticleVoxelFX()
	RenderingDescVoxel.Visual = MEDIA_Preload("./DATA/MAPS/Blured_Circle.tga")
end

function InitParticleVoxelFX()
	ParticleVoxelID = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", GlobalDescVoxel, EmissionDescVoxel, SimulationDescVoxel, RenderingDescVoxel)
end

function EndParticleVoxelFX()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", ParticleVoxelID)
end

function AddParticuleVoxel(bv, particleCount, scale)
	particleCount = particleCount or 500
	scale = scale or 1
	EmissionDescVoxel.Position = bv.T
	EmissionDescVoxel.ParticleToSpawn = particleCount
	EmissionDescVoxel.Length = bv.I
	EmissionDescVoxel.Height = bv.J
	EmissionDescVoxel.Width = bv.K
	EmissionDescVoxel.InitSize = 0.6 * scale
	EmissionDescVoxel.InitSizeVariance = 0.05 * scale
	EmissionDescVoxel.Speed = 0.05 * scale
	EmissionDescVoxel.SpeedVariance = 0.02 * scale
	EmissionDescVoxel.SpeedVarianceAnyDir = 0.02 * scale
	EmissionDescVoxel.InitColor = Vector4(1, 1, 1, 1) * 2

	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", ParticleVoxelID, EmissionDescVoxel)
end

local GlobalDescLevelUp = {
	UseFifo = true,
	UseRandomLinear = true,
	UniqueId = "LevelUp",
	MaxParticles = 256,
	BVMin = Vector4(-1000, -1000, -1000),
	BVMax = Vector4(1000, 1000, 1000)
}
local EmissionDescLevelUp = {
	InitRadiusVariance = 55,
	ParticlesPerSecond = 0,
	InitRadius = 0,
	ParticleLifetimeVariance = 2000,
	InitAngle = 90,
	InitAngleVariance = 0,
	Type = 4,
	ParticlesPerSecondVariance = 0,
	ParticleLifetime = 1000,
	Position = Vector4()
}
local SimulationDescLevelUp = {
	{
		End = 1000,
		Mid = 800,
		Start = 0,
		Type = 2
	},
	{
		Type = 21,
		Start = Vector4(1, 0.1, 0, 1) * 1,
		Mid = Vector4(1, 0.6, 0.1, 1) * 0.5,
		End = Vector4(1, 0.8, 4, 0) * 0
	}
}
local RenderingDescLevelUp = {
	ToneMapFactor = 1.6,
	GammaFactorAlpha = 2.2,
	NearSensibility = 0.05,
	GammaFactorRGB = 2.2,
	CPLDiffuseFactor = 0,
	DepthSensibility = 0.05,
	RenderingMode = 1,
	DrawOrder = 1,
	TxaDuration = 2000,
	Offset = Vector2(0, -0)
}
local GlobalDescXP = {
	UseFifo = true,
	UseRandomLinear = true,
	UniqueId = "XPGain",
	MaxParticles = 256,
	BVMin = Vector4(-1000, -1000, -1000),
	BVMax = Vector4(1000, 1000, 1000)
}
local EmissionDescXP = {
	InitRadiusVariance = 55,
	ParticlesPerSecond = 0,
	InitRadius = 0,
	ParticleLifetimeVariance = 2000,
	InitAngle = 90,
	InitAngleVariance = 0,
	Type = 0,
	ParticlesPerSecondVariance = 0,
	ParticleLifetime = 1000,
	Position = Vector4()
}
local SimulationDescXP = {
	{
		End = 1,
		Mid = 0.4,
		Start = 0.4,
		Type = 2
	},
	{
		Type = 8,
		Intensity = Vector4(0, 0, 1e-05, 0),
		Variance = Vector4(0.0001, 0.0001, 0.0001, 0)
	},
	{
		Type = 21,
		Start = Vector4(1, 0.1, 0, 1) * 1,
		Mid = Vector4(1, 0.4, 0.1, 1) * 0.5,
		End = Vector4(1, 0.8, 4, 0) * 0
	},
	{
		End = 30,
		Mid = 10,
		Start = 1,
		Type = 16
	},
	{
		FadeOutTime = 1,
		FadeInTime = 200,
		Type = 10
	}
}
local RenderingDescXP = {
	ToneMapFactor = 1.6,
	GammaFactorAlpha = 2.2,
	NearSensibility = 0.05,
	GammaFactorRGB = 2.2,
	CPLDiffuseFactor = 0,
	DepthSensibility = 0.05,
	RenderingMode = 1,
	DrawOrder = 1,
	TxaDuration = 2000,
	Offset = Vector2(0, -0)
}

function PreloadParticleLevelUpFX()
	RenderingDescLevelUp.Visual = MEDIA_Preload("./DATA/Assets/FX/LevelUp.png")
	RenderingDescXP.Visual = MEDIA_Preload("./DATA/MAPS/Blured_Circle.tga")
end

function InitParticleLevelUpFX()
	ParticleLevelUpID = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", GlobalDescLevelUp, EmissionDescLevelUp, SimulationDescLevelUp, RenderingDescLevelUp)
	ParticleXPID = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", GlobalDescXP, EmissionDescXP, SimulationDescXP, RenderingDescXP)
end

function EndParticleLevelUpFX()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", ParticleLevelUpID)
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", ParticleXPID)
end

function AddParticuleLevelUp(CharacterScene, bv)
	SetCharacterScene(CharacterScene)

	for i = 1, 200 do
		SpawnGainFX()
	end

	local obj = _EngineFuncs[272](CharacterScene, "BB_M_Spine")
	local mat = _EngineFuncs[285](CharacterScene, obj):Clone()
	mat.T = mat.T + mat.K * 15
	mat.T = mat.T - mat.J * 15
	particleCount = 11
	scale = 1
	EmissionDescLevelUp.Position = mat.T
	EmissionDescLevelUp.ParticleToSpawn = particleCount
	EmissionDescLevelUp.Length = mat.I
	EmissionDescLevelUp.Height = mat.J
	EmissionDescLevelUp.Width = mat.K
	EmissionDescLevelUp.InitSize = scale * 0.1
	EmissionDescLevelUp.InitSizeVariance = 0.05 * scale
	EmissionDescLevelUp.InitColor = Vector4(1, 1, 1, 1) * 2
	EmissionDescLevelUp.Radius = 42
	EmissionDescLevelUp.Height = 1
	EmissionDescLevelUp.RadiusExponent = 20
	EmissionDescLevelUp.ParticleLifetime = 1000
	EmissionDescLevelUp.ParticleLifetimeVariance = 1500
	EmissionDescLevelUp.Delay = 150

	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", ParticleLevelUpID, EmissionDescLevelUp)

	EmissionDescLevelUp.Radius = 40
	EmissionDescLevelUp.Height = 15
	EmissionDescLevelUp.RadiusExponent = 20
	EmissionDescLevelUp.InitSize = scale * 0.4
	EmissionDescLevelUp.InitSizeVariance = 0.1 * scale
	EmissionDescLevelUp.Delay = 75

	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", ParticleLevelUpID, EmissionDescLevelUp)

	EmissionDescLevelUp.Radius = 20
	EmissionDescLevelUp.Height = 20
	EmissionDescLevelUp.RadiusExponent = 20
	EmissionDescLevelUp.InitSize = scale * 0.8
	EmissionDescLevelUp.InitSizeVariance = 0.4 * scale
	EmissionDescLevelUp.Delay = 0

	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", ParticleLevelUpID, EmissionDescLevelUp)

	EmissionDescLevelUp.Radius = 1
	EmissionDescLevelUp.Height = 1
	EmissionDescLevelUp.RadiusExponent = 20
	EmissionDescLevelUp.InitSize = scale * 1.6
	EmissionDescLevelUp.InitSizeVariance = 0
	EmissionDescLevelUp.ParticleLifetime = 1500
	EmissionDescLevelUp.ParticleLifetimeVariance = 0
	EmissionDescLevelUp.ParticleToSpawn = 1
	EmissionDescLevelUp.Delay = 0

	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", ParticleLevelUpID, EmissionDescLevelUp)
end

local RunningXP = false
local CurrentCharacterScene = nil
local GainXPdT = 15
local GainFXTimer = -1
local GainFXRefMat = nil

function SetCharacterScene(CharacterScene)
	CurrentCharacterScene = CharacterScene
	local refBone = _EngineFuncs[272](CurrentCharacterScene, "BB_M_Neck")
	GainFXRefMat = _EngineFuncs[285](CurrentCharacterScene, refBone)
	local vec = Vector4(0.35 * _CScript.S0993150753276578927074420234985(GainFXRefMat.K, Vector4(1, 0, 0, 0)), 0.35 * _CScript.S0993150753276578927074420234985(GainFXRefMat.K, Vector4(0, 1, 0, 0)), 0.8, 0) * 1e-05
	local simuDesc = {
		{
			Type = 8,
			Intensity = vec,
			Variance = Vector4(0.0001, 0.0001, 0.0001, 0)
		}
	}

	_EngineFuncs[356](PARTICLES_NEW, "UpdateParticleSystem", ParticleXPID, nil, simuDesc)
end

function PickUpCharacterBone()
	local result = -1
	local boneName = "BB_L_Arm"
	local boneCount = 26
	local i = math.random(1, boneCount)

	if i == 2 then
		boneName = "BB_L_Foot"
	elseif i == 3 then
		boneName = "BB_L_ForeArm"
	elseif i == 4 then
		boneName = "BB_L_Hand"
	elseif i == 5 then
		boneName = "BB_L_Leg"
	elseif i == 6 then
		boneName = "BB_L_Shoulder"
	elseif i == 7 then
		boneName = "BB_L_ToeBase"
	elseif i == 8 then
		boneName = "BB_L_UpLeg"
	elseif i == 9 then
		boneName = "BB_M_Head"
	elseif i == 10 then
		boneName = "BB_M_Hips"
	elseif i == 11 then
		boneName = "BB_M_Neck"
	elseif i == 12 then
		boneName = "BB_M_Neck1"
	elseif i == 13 then
		boneName = "BB_M_Spine"
	elseif i == 14 then
		boneName = "BB_M_Spine1"
	elseif i == 15 then
		boneName = "BB_M_Spine2"
	elseif i == 16 then
		boneName = "BB_PX_L_Hand"
	elseif i == 17 then
		boneName = "BB_PX_R_Hand"
	elseif i == 18 then
		boneName = "BB_R_Arm"
	elseif i == 19 then
		boneName = "BB_R_Foot"
	elseif i == 20 then
		boneName = "BB_R_ForeArm"
	elseif i == 21 then
		boneName = "BB_R_Hand"
	elseif i == 22 then
		boneName = "BB_R_Leg"
	elseif i == 23 then
		boneName = "BB_R_Shoulder"
	elseif i == 24 then
		boneName = "BB_R_ToeBase"
	elseif i == 25 then
		boneName = "BB_R_UpLeg"
	end

	result = _EngineFuncs[272](CurrentCharacterScene, boneName)

	return result
end

function SpawnGainFX()
	local boneObject, refBone = PickUpCharacterBone()
	local mat = _EngineFuncs[285](CurrentCharacterScene, boneObject)
	EmissionDescXP.Position = mat.T
	EmissionDescXP.ParticleToSpawn = 1
	EmissionDescXP.InitSize = 10
	EmissionDescXP.InitSizeVariance = 1
	EmissionDescXP.InitColor = Vector4(1, 1, 1, 1) * 2
	EmissionDescXP.InitRadius = 10
	EmissionDescXP.InitRadiusVariance = 0
	EmissionDescXP.ParticleLifetime = 1000
	EmissionDescXP.ParticleLifetimeVariance = 500
	EmissionDescXP.Delay = 0

	_EngineFuncs[356](PARTICLES_NEW, "InstantSpawnParticle", ParticleXPID, EmissionDescXP)
end

local SpawnFxList = nil

function InitSpawnFX()
	SpawnFxList = {}
end

function UpdateSpawnFX()
	for sceneMediaIndex, infos in pairs(SpawnFxList) do
		local timeElapsed = _CScript.S09231836102136961342571202349857039() - infos.SpawnStartTime
		local ratio = 1 - math.min(math.max(0, timeElapsed / infos.TimeToSpawn), 1)

		SCENE_SetDisappear(sceneMediaIndex, ratio)

		if infos.TimeToSpawn < timeElapsed then
			SpawnFxList[sceneMediaIndex] = nil
		end
	end
end

function AddSpawnFX(sceneMediaIndex, timeToSpawn)
	SpawnFxList[sceneMediaIndex] = {
		SpawnStartTime = _CScript.S09231836102136961342571202349857039(),
		TimeToSpawn = timeToSpawn
	}
end

local Attraction_GlobalDesc = {
	UseFifo = true,
	UniqueId = "AttractionFX",
	MaxParticles = 256,
	BaseName = "AttractionFX_" .. _CScript.S03770792633994897650922102349857039842514(),
	BVMin = Vector4(-1500, -1500, -3000),
	BVMax = Vector4(1500, 1500, 3000)
}
local Attraction_EmissionDesc = {
	InitMass = 1,
	InitRadius = 200,
	ParticlesPerSecond = 50,
	ParticleLifetimeVariance = 0,
	InitRadiusVariance = 0,
	InitSizeVariance = 5,
	SpeedVariance = 0,
	InitMassVariance = 0,
	InitAngle = 0,
	InitAngleVariance = 180,
	Type = 0,
	Speed = 0,
	ParticleLifetime = 1500,
	InitSize = 10,
	Position = Vector4(0, 0, 0, 1)
}
local Attraction_SimulationDesc = {
	{
		Probability1 = 0.33,
		Type = 4,
		Probability2 = 0.12,
		Probability3 = 0.33,
		Color1 = Vector4(0.1, 0.4, 1, 0.5) * 1,
		Color2 = Vector4(0.1, 0.6, 1, 0.5) * 1,
		Color3 = Vector4(0.1, 0.8, 1, 0.5) * 1
	},
	{
		Type = 7,
		PositionIntensity = Vector4(0, 0, 0, 0.0001)
	},
	{
		FadeOutTime = 75,
		FadeInTime = 15,
		Type = 10
	},
	{
		Type = 20
	},
	{
		Type = 25
	}
}
local Attraction_RenderingDesc = {
	RandomOffsetTXA = 5,
	ToneMapFactor = 20,
	GammaFactorRGB = 1,
	DepthSensibility = 0.5,
	RenderingMode = 1,
	ForceNoSorting = false,
	BlendTXA = true,
	DrawOrder = 1,
	TxaDuration = Confetti_EmissionDesc.ParticleLifetime * 0.4
}

function PreloadAttraction()
	Attraction_RenderingDesc.Visual = MEDIA_Preload("./DATA/Assets/FX/Sparks/SparkPhil.tga")
end

function InitAttraction()
	AttractionSystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", Attraction_GlobalDesc, Attraction_EmissionDesc, Attraction_SimulationDesc, Attraction_RenderingDesc)
end

function StartAttraction(Position, bSceneIDX, bObjectIDX, bRadius, bSizeFactor, bForceFactor, bInitSpeed)
	Attraction_Position = Position or Vector4(10897, -15989, 3200, 1)
	Attraction_SceneIDX = bSceneIDX
	Attraction_ObjectIDX = bObjectIDX
	local vec = Attraction_EmissionDesc.Position:Clone()
	local forceFactor = bForceFactor or 1
	vec.w = 5e-05 * forceFactor
	local radius = bRadius or Attraction_EmissionDesc.InitRadius
	local speed = (bInitSpeed or 0) * 0.01
	local T = (math.pow(speed * speed + 2 * vec.w * radius / Attraction_EmissionDesc.InitMass, 0.5) - speed) * Attraction_EmissionDesc.InitMass / vec.w
	local sizeFactor = bSizeFactor or 1
	local emit = {
		InitRadius = radius,
		ParticleLifetime = T,
		InitSize = sizeFactor * Attraction_EmissionDesc.InitSize,
		InitSizeVariance = sizeFactor * Attraction_EmissionDesc.InitSizeVariance,
		Speed = -speed
	}
	local simuDesc = {
		{
			Type = 7,
			PositionIntensity = vec
		},
		{
			Type = 20,
			Value = _FFILocalFuncs[151](Attraction_Position)
		},
		{
			Value = 1,
			Type = 25
		}
	}

	_EngineFuncs[356](PARTICLES_NEW, "UpdateParticleSystem", AttractionSystemId, emit, simuDesc)
	_EngineFuncs[356](PARTICLES_NEW, "FreezeParticleSystem", AttractionSystemId, false)
	_EngineFuncs[356](PARTICLES_NEW, "StartParticleSytem", AttractionSystemId)
	UpdateAttraction()
end

function UpdateAttraction()
	if Attraction_SceneIDX and Attraction_ObjectIDX then
		local m = _EngineFuncs[285](Attraction_SceneIDX, Attraction_ObjectIDX)
		local simuDesc = {
			{
				Type = 20,
				Value = m:Clone()
			}
		}

		_EngineFuncs[384](PARTICLES_NEW, "UpdateParticleSystem", AttractionSystemId, nil, simuDesc)
	end
end

function StopAttraction(bAgeFactor)
	Attraction_SceneIDX = nil
	Attraction_ObjectIDX = nil
	local simu = {
		{
			Type = 25,
			Value = bAgeFactor or 1
		}
	}

	_EngineFuncs[356](PARTICLES_NEW, "UpdateParticleSystem", AttractionSystemId, nil, simu)
	_EngineFuncs[356](PARTICLES_NEW, "StopParticleSystem", AttractionSystemId, true)
end

function EndAttraction()
	_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", AttractionSystemId)
end

local RayLightPool = {}
local RayLightPoolIDX = 0

function PreloadRayLight()
	RAY_LIGHT_BAG = MEDIA_Preload("[V,V,V,F] RAY_LIGHT.BAG")
end

function InitRayLight()
	_CScript.S00351648439434560188607502349857039(RAY_LIGHT_BAG, true)
end

function UpdateRayLight()
	local c = _CScript.S002917129185647812613225023498570(RAY_LIGHT_BAG)

	for i = 1, c do
		local pos, dir, color, lifetime = _EngineFuncs[389](RAY_LIGHT_BAG, i - 1)
		RayLightPoolIDX = RayLightPoolIDX + 1

		if RayLightPoolIDX > 10 then
			RayLightPoolIDX = 1
		end

		RayLightPool[RayLightPoolIDX] = {
			Pos = pos,
			Dir = dir:Normalize(true),
			L = dir:Norm(),
			Color = color,
			T = lifetime or 100,
			Lifetime = lifetime or 100
		}
	end

	local camPos = _EngineFuncs[352](WORLDIA, 10).T

	for i = 1, 10 do
		local rayLight = RayLightPool[i]

		if rayLight and rayLight.T > 0 then
			rayLight.T = rayLight.T - _CScript.S0920048163272665575829650234985703984()
			local color = rayLight.Color * math.max(0, rayLight.T / (Lifetime or 100)) * TONEMAP_GetSoftStat() * 150
			local dist = (camPos - rayLight.Pos):Norm()

			AddFastLight(3, rayLight.Pos, color * 0.05, Vector4(rayLight.Dir.x, rayLight.Dir.y, rayLight.Dir.z, rayLight.L), false)
		end
	end
end
