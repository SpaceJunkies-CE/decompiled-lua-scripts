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
local RandomTex = _CScript.S04260337395015127791801002349857("ParticleNewRandom[W:128 H:128 C:N B:4].VOID")
local PROBELIGHTS_LUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PROBELIGHTS.LUA")
local MaxExternalForces = 4
local ParticleUseRandomLinear = [[
	#define USE_RANDOM_LINEAR

	uint RandInt(inout uint2 seed)
	{
		seed.xy = seed.xy * 214013L + 2531011L;
		return ((seed.x >> 16) & 0xFFFFL) | (seed.y & 0xFFFF0000L);
		/* seed.x = seed.x * 214013L + 2531011L;
		return seed.x;*/
	}

	float RandFlt(inout uint2 seed)
	{
		uint res = RandInt(seed);
		return res * ( 1.0f / 0xffffffffUL );
	}

	float4 RandFlt4(inout uint2 seed)
	{
		float4 res;
		res.x = RandInt(seed) * ( 1.0f / 0xFFFFFFFFUL );
		res.y = RandInt(seed) * ( 1.0f / 0xFFFFFFFFUL );
		res.z = RandInt(seed) * ( 1.0f / 0xFFFFFFFFUL );
		res.w = RandInt(seed) * ( 1.0f / 0xFFFFFFFFUL );
		return res;
	}
]]
local ParticleUseMesh = "\t#define UseMeshes\n"
local ParticlesDrawStruct = [[
	struct ParticleDraw
	{
		float4  Color;
		float 	TimeRatio;
		float 	ID;
		float   Pad[2];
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

		float Lifetime;
		float RandomSeed;
		float Angle; // in radians, around Z axis in billboard space
		float Mass;

		float4 Color;

		float3 VisualOffset; // offset for rendering, in billboard space, centered on particle (z > 0 = get away from the camera)
		float DistanceTraveled;

		float3 Streak;
		float AgeFactor;
	};
]]
local ParticlesStructSize = 96
local Shader_Tansp_Particle_Base = [[
	float particleID = Draw[input.InstanceID/4].ID;

	float MyZ = ScreenPos.z;
	float fIdx = Draw[input.InstanceID/4].TimeRatio;

	float fTxaFrameRatio = fIdx * vector2.y;
 	float4 color = Draw[input.InstanceID/4].Color;
 	float TMF = vector0.x;
	color.rgb = color.rgb * TMF;

	float randomOffsetAnim = vector3.y;
	uint elements = vector2.x;
	int txaCurrentIDX = int(fTxaFrameRatio*elements + particleID * randomOffsetAnim);
	txaCurrentIDX = txaCurrentIDX % elements;
	float4 Tcolor = FETCH3CLAMP_B(tx0, float3(TexCoord.xy, txaCurrentIDX));

#ifdef USE_TXA_BLENDING
	float clampTXA = step((vector2.y - 1) * 1.001 / vector2.y, fIdx);
	int txaNextIDX = txaCurrentIDX + 1;
	txaNextIDX = lerp(txaNextIDX % elements, min(elements - 1, (uint)txaNextIDX), clampTXA);
	float4 TcolorNext = FETCH3CLAMP_B(tx0, float3(TexCoord.xy, txaNextIDX));
	float animRatio = frac(fTxaFrameRatio * elements);
	Tcolor = lerp(Tcolor, TcolorNext, animRatio);
#endif

	float GammaFactorRGB = vector2.z;
	Tcolor.rgb = pow(Tcolor.rgb, GammaFactorRGB);
	color *= Tcolor;

	float blendingIsAlpha = vector3.x;

#ifdef USE_CLOSEST_PROBE_LIGTH
	float CPLDiffuseFactor = vector0.z;
	float3 CPLDiffuseSample = GetEnvDiffuse(-PosNormale.xyz).xyz;
	float3 CPLDiffuseResult = CPLDiffuseSample * CPLDiffuseFactor;
	color.rgb += CPLDiffuseResult;
	if(blendingIsAlpha > 0.5)
		color.rgb += color.a * CPLDiffuseResult;
	else
		color.rgb += CPLDiffuseResult;
#endif

#ifdef USE_DEPTH_SENSIBILITY
	float OoZDepth = LOAD(tx4, TargetCoord).x;
	float ZDepth = rcp(OoZDepth + 0.00000001);
	float deltaZ = ZDepth - MyZ;
	float ZSensibility = vector0.w;
	color.a *= saturate(ZSensibility * deltaZ);
#endif

#ifdef ADD_BG_BLUR
	color.rgb += FETCHLOD_B(tx8,TargetCoord * vector1.xy,vector1.w).rgb * vector1.z;
#endif

	// Near sensibility
	float NearDisapear = 10;
	float NearSensibility = vector0.y;
	color.a *= saturate((length(ScreenPos.xyz) - NearDisapear) * NearSensibility);

	// Blending
	float GammaFactorAlpha = vector2.w;
	color.a = pow(color.a, GammaFactorAlpha);
	float4 result = float4(color.rgb * color.a, blendingIsAlpha * color.a);

	RETURN(result);
]]
local EmissionParams = [[
	cbuffer EmissionParams : register(b2)
	{
		// common to all emission types
		float ParticleLifetime;
		float ParticleLifetimeVariance;
		float InitSize;
		float InitAngle;

		float InitMass;
		float InitMassVariance;
		float InitSizeVariance;
		float InitAngleVariance;

		float4 InitColor;
		float4 Position; // main position in world space
		float4 Direction; // main direction (if used) in world space
		float4 Direction2; // secondary direction (if used) in world space
		float4 InitSpeed;
		float Speed; // in m/s
		float SpeedVariance; // in m/s
		float MaxParticles;
		float ParticleCount;
		float4 InitStreak;
		float4 VarianceStreak;
		float MaxDistanceTraveled;
		float EmitRandSeed0;
		float EmitRandSeed1;
		float InitAgeFactor;
		float FrameEmitIndex;
		float3 Padding0;

		// specific to emission type
		float4 Param1;
		float4 Param2;
		float4 Param3;
	};
]]
local EmissionParamsSize = 240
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
		float 	RandSeed0;
		float 	RandSeed1;
	};
]]
local FrameParamsSize = 192
local EmitParticleFifo = "\t#define EMIT_FIFO\n"
local EmitParticlesMain = [[
#ifdef USE_RANDOM_LINEAR
// Random without noise texture
	uint2 randSeed = uint2(EmitRandSeed0 * 0xffffffff, EmitRandSeed1 * 0xffffffff) + dispatchThreadID.x * dispatchThreadID.x * 214013L + 2531011L;

	float4 randValues = RandFlt4(randSeed);
	float4 randValues2 = RandFlt4(randSeed);
	float4 randValues3 = RandFlt4(randSeed);
#else

// random generation with texture
	float2 randUV = float2(0.00142478412, 0.0137954812) * dispatchThreadID.x + float2(RandSeed0, RandSeed1);
	float2 randUV2 = float2(0.0137954812, 0.00142478412) * dispatchThreadID.x + float2(RandSeed0*3, RandSeed1*3);
	float2 randUV3 = float2(0.0011124644, 0.03867454254) * dispatchThreadID.x + float2(RandSeed0*5, RandSeed1*5);
	float4 randValues = Random.SampleLevel(SamplerLinear, randUV, 0).xyzw; // Replace SamplerLinear by SamplerPoint to get an homogene random
	float4 randValues2 = Random.SampleLevel(SamplerLinear, randUV2, 0).xyzw;
	float4 randValues3 = Random.SampleLevel(SamplerLinear, randUV3, 0).xyzw;
#endif

	float4 normalizedRand = randValues * 2 - 1;
	float4 normalizedRand2 = randValues2 * 2 - 1;
	float4 normalizedRand3 = randValues3 * 2 - 1;

	// test if particle slot is available
	if (dispatchThreadID.x < MaxParticles)
	{
		int particleIndex = dispatchThreadID.x;
#ifdef EMIT_FIFO
		uint StartParticleIndex = uint(ParticleCount);
		particleIndex += StartParticleIndex;
#else
		uint MaxParticleToSpawn = uint(ParticleCount);
		if (Particles[particleIndex].Age <= 0)
		{
			// test if particle can spawn this frame (counter decrementation will make it cycle to hightest value)
			uint curCount;
			InterlockedAdd(Counter[uint(FrameEmitIndex)],1,curCount);
			if(curCount < MaxParticleToSpawn)
			{
#endif
				// common init
				Particle p = (Particle)0;
				p.Age = ParticleLifetime + max(0, abs(normalizedRand.x) * ParticleLifetimeVariance);
				p.Lifetime = p.Age;
				p.Size = max(0.00001, InitSize + InitSizeVariance * normalizedRand3.z);
				p.Color = InitColor;
				p.Angle = radians(InitAngle + InitAngleVariance * normalizedRand3.y);
				p.Position = 0;
				p.Velocity = 0;
				p.VisualOffset = 0;
				p.Mass = max(0.00001, InitMass + InitMassVariance * normalizedRand3.w);
				p.RandomSeed = normalizedRand.y;
				p.Streak = InitStreak.xyz;
				p.Streak += VarianceStreak.xyz * (randValues.xyz * 2.0f - 1.0f);
				p.DistanceTraveled = MaxDistanceTraveled;
				p.AgeFactor = InitAgeFactor;

				// custom init
				float3 unusedRandom1 = normalizedRand2.xyz;
				float3 unusedRandom2 = float3(normalizedRand.zw, normalizedRand2.w);
#ifdef EMIT_FIFO
				bool result = InitParticle(p, particleIndex, unusedRandom1, unusedRandom2, int2(StartParticleIndex, MaxParticles));
#else
				bool result = InitParticle(p, particleIndex, unusedRandom1, unusedRandom2, int2(0, 0));
#endif
				p.Velocity += InitSpeed.xyz;
				if (result)
				{
					Particles[particleIndex] = p;
				}
#ifndef EMIT_FIFO
			}
		}
#endif
	}
]]
local EmitParticlesDeclaration = [[
	RWStructuredBuffer<Particle>	Particles		: register(u0);
	RWStructuredBuffer<uint>		Counter			: register(u1);
	Texture2D 						Random			: register(t0);
	SamplerState					SamplerLinear 	: register(s0);
	SamplerState					SamplerPoint 	: register(s1);
]]
local ComputeParticleMatrixShader = [[
	matrix ComputeParticleMatrix(float3 Streak, float3 Position, float Size, float Angle, float3 VisualOffset)
	{
		float cosA = cos(Angle);
		float sinA = sin(Angle);
		float3 forward = normalize(CameraPos.xyz - Position);
		float3 CI = normalize(cross(forward, float3(0, 0.1231, 1.0)));
		float3 CJ = cross(forward, CI);
		float3 right = cosA * CI + sinA * CJ;
		float3 up = sinA * CI - cosA * CJ;

		/*float3 pivotFromTopLeftToCenter = Size * float3(0.5, 0.5, 0);
		float3 deltaVisualPosition =
		(-VisualOffset.x + pivotFromTopLeftToCenter.x) * right
		+ (VisualOffset.y + pivotFromTopLeftToCenter.y) * up
		- VisualOffset.z * forward;*/
		float3 visualPosition = Position;// + deltaVisualPosition;

		float3 NormalizedStreak = Streak * rcp(length(Streak) + 0.00001);

		matrix transform;
		transform[0] = float4(up * Size + NormalizedStreak * dot(Streak, up), 0);
		transform[1] = float4(right * Size + NormalizedStreak * dot(Streak, right), 0);
		transform[2] = float4(forward * Size + NormalizedStreak * dot(Streak, forward), 0);
		transform[3] = float4(visualPosition, 1);

		return transpose(transform);
	}

	matrix ComputeMeshMatrix(float3 Streak, float3 Position, float Size, float Angle, float3 VisualOffset)
	{
		float cosA = cos(Angle);
		float sinA = sin(Angle);
		float3 forward = normalize(Streak + 0.000001);
		float3 CI = normalize(cross(forward, float3(0, 0.1231, 1.0)));
		float3 CJ = cross(forward, CI);
		float3 right = cosA * CI + sinA * CJ;
		float3 up = sinA * CI - cosA * CJ;

		matrix transform;
		transform[0] = float4(up * Size, 0);
		transform[1] = float4(right * Size, 0);
		transform[2] = float4(forward * Size, 0);
		transform[3] = float4(Position, 1);

		return transpose(transform);
	}
]]
local SimulationParamsStart = [[
	// Global parameters usable for any simulation module.
	struct SimuGlobalParam
	{
		float4 SimuColor;
		float3 DeltaPos;
		float SimuSize;
		float3 SimuAcceleration;
		float SimuAgeFactor;
	};

	cbuffer Simulation : register(b1)
	{
]]
local SimulationParamsEnd = "\t};\n"
local SimulationMainStart = [[
#ifdef USE_RANDOM_LINEAR
// Random without noise texture
	uint2 randSeed = uint2(RandSeed0 * 0xffffffff, RandSeed1 * 0xffffffff) + dispatchThreadID.x * dispatchThreadID.x * 214013L + 2531011L;
	float4 randValues = RandFlt4(randSeed);
#else

// random generation with texture
	float2 randUV = float2(0.04672413833, 0.0032457231) * groupThreadID.x +
					float2(0.00142478412, 0.0137954812) * dispatchThreadID.x +
					float2(0.00242324321, 0.0035345373) * Time;
	float4 randValues = Random.SampleLevel(SamplerLinear, randUV, 0).xyzw;
#endif

	float4 normalizedRand = randValues * 2 - 1;

	// common module arguments
	uint particleID = dispatchThreadID.x;
	Particle p = Particles[particleID];

	if(p.Age > 0.0f)
	{	
		float particleTimeRatio = saturate(1.0f - (p.Age / p.Lifetime));

		// simulation pre module stack
		SimuGlobalParam globalParam;
		globalParam.SimuColor = float4(1,1,1,1);
		globalParam.DeltaPos = float3(0, 0, 0);
		globalParam.SimuSize = 1;
		globalParam.SimuAcceleration = 0;
		globalParam.SimuAgeFactor = 1;
]]
local SimulationMainMid = [[
		// new position
		float3 move = p.Velocity * DeltaTime + 0.5 * globalParam.SimuAcceleration * DeltaTime * DeltaTime;
		p.DistanceTraveled -= length(move);
		p.Position += move;
		p.Velocity += globalParam.SimuAcceleration * DeltaTime;
		float age = p.Age;
		p.Age = max(p.Age - globalParam.SimuAgeFactor * p.AgeFactor * DeltaTime, 0);
		Particles[dispatchThreadID.x] = p;

		// restore age for simulation
		p.Age = age;

		// simulation post module stack
]]
local SimulationMainEnd = [[
		// from simulation to draw
		#ifdef UseMeshes
        matrix particleMatrix           = ComputeMeshMatrix(p.Streak, p.Position + globalParam.DeltaPos, p.Size * globalParam.SimuSize, p.Angle, p.VisualOffset);
		#else
        matrix particleMatrix           = ComputeParticleMatrix(p.Streak, p.Position + globalParam.DeltaPos, p.Size * globalParam.SimuSize, p.Angle, p.VisualOffset);
        #endif
		Transforms[particleID]          = particleMatrix;
		Draw[particleID].Color          = p.Color * globalParam.SimuColor;
		Draw[particleID].TimeRatio      = particleTimeRatio;
		Draw[particleID].ID 			= particleID;

        SortParams[particleID].Depth    = -length(CameraPos.xyz-(particleMatrix._m03_m13_m23));
		SortParams[particleID].Index    = particleID;
	}
	else
	{
		Transforms[particleID]          = matrix(
                                        float4(0.0, 0,    0,    0),
                                        float4(0,    0.0, 0,    0),
                                        float4(0,    0,    0.0, 0),
                                        float4(0,    0,    0,    1));

        Draw[particleID].Color          = float4(0,0,0,0);
		Draw[particleID].TimeRatio      = -1.0f;
		Draw[particleID].ID 			= particleID;

        SortParams[particleID].Depth    = 0;
        SortParams[particleID].Index    = particleID;
	}
]]
local SimulateParticlesDeclaration = [[
	RWStructuredBuffer<Particle>		Particles       : register(u0);
    RWStructuredBuffer<matrix>          Transforms      : register(u1);
	RWStructuredBuffer<ParticleDraw>	Draw            : register(u2);
    RWStructuredBuffer<ParticleSort>    SortParams      : register(u3);
	Texture2D							ZBuffer         : register(t0);
	Texture2D							NormalMap       : register(t1);
	Texture2D 							Random          : register(t2);
	SamplerState						SamplerLinear   : register(s0);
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
    RWStructuredBuffer<ParticleSort>    SortOrder       : register(u0);
    RWStructuredBuffer<matrix>          TransformsSrc    : register(u1);
    RWStructuredBuffer<matrix>          TransformsDst    : register(u2);
    RWStructuredBuffer<ParticleDraw>    DrawSrc : register(u3);
    RWStructuredBuffer<ParticleDraw>    DrawDst : register(u4);
]]
local SortParticlesCopy = [[
    uint dstIndex = dispatchThreadID.x;
    uint srcIndex = SortOrder[dstIndex].Index;
    TransformsDst[dstIndex] = TransformsSrc[srcIndex];
    DrawDst[dstIndex]       = DrawSrc[srcIndex];
]]
local SortParticlesShader = _EngineFuncs[291](Vector4(512), SortParticlesMain, SortParticlesDefines .. SortParams .. ParticlesSortStruct .. SortParticlesMainDecl)
local SortParticlesTransposeShader = _EngineFuncs[291](Vector4(16, 16), SortParticlesTranspose, SortParticlesDefines .. SortParams .. ParticlesSortStruct .. SortParticlesTransposeDecl)
local SortParticlesCopyShader = _EngineFuncs[291](Vector4(512), SortParticlesCopy, ParticlesSortStruct .. ParticlesDrawStruct .. SortParticlesCopyDecl)
local FrameParamsBuffer = _CScript.S04260337395015127791801002349857(string.format("FrameParams[W:%d H:1 B:0 U:4].VOID", FrameParamsSize))
local CountersBuffer = _CScript.S04260337395015127791801002349857(string.format("CountersBuffer[W:4 H:128 B:0 U:1].VOID"))
local ParticleSystems = {}
local UniqueHash = {}
local ParticleSystemRendering_Opaque = {}
local ParticleSystemRendering_Transparent = {}

local function NeedToBeSorted(System)
	if System.RenderingDesc.ForceNoSorting == true then
		return false
	end

	local renderingMode = System.RenderingDesc.RenderingMode

	if renderingMode == 0 or renderingMode == 1 then
		return false
	else
		return true
	end
end

local InitOnlyEmissionParams = {
	Type = 0,
	ShapeFunction = 0
}

local function UpdateEmissionDesc(System, EmissionDesc)
	for k, v in pairs(EmissionDesc) do
		if InitOnlyEmissionParams[k] ~= nil then
			-- Nothing
		elseif isUserdataType(v) then
			System.EmissionDesc[k] = v:Clone()
		else
			System.EmissionDesc[k] = v
		end
	end

	System.EmissionDesc.TypeUpdateFunction(System.EmissionDesc, System.Buffers)

	System.EmissionDesc.ParticlesPerSecond = math.max(0, System.EmissionDesc.ParticlesPerSecond)
	System.EmissionDesc.ParticleAccumulation = System.EmissionDesc.ParticleAccumulation or 0

	if EmissionDesc.MaxParticles then
		System.EmissionDesc.MaxParticles = math.min(EmissionDesc.MaxParticles, System.GlobalDesc.MaxParticles)
	end

	System.EmissionDesc.Dirty = true
end

local function UpdateSimulationDesc(System, SimulationDesc)
	local moduleCount = #SimulationDesc
	local params = System.SimulationDesc.Params

	for i = 1, moduleCount do
		local moduleDesc = SimulationDesc[i]
		local moduleType = moduleDesc.Type
		local startSlot = System.SimulationDesc.TypeToSlot[moduleType]

		if startSlot then
			if moduleType == 0 then
				ColorLinear_Update(moduleDesc, params, startSlot)
			elseif moduleType == 1 then
				MaxDistanceTraveled_Update(moduleDesc, params, startSlot)
			elseif moduleType == 1 then
				ColorMultiplier_Update(moduleDesc, params, startSlot)
			elseif moduleType == 21 then
				TrueColorMultiplier_Update(moduleDesc, params, startSlot)
			elseif moduleType == 10 then
				Fade_Update(moduleDesc, params, startSlot)
			elseif moduleType == 17 then
				ConstraintSphere_Update(moduleDesc, params, startSlot)
			elseif moduleType == 2 then
				SizeLinear_Update(moduleDesc, params, startSlot)
			elseif moduleType == 4 then
				ColorRandom_Update(moduleDesc, params, startSlot)
			elseif moduleType == 5 then
				RotationSpeed_Update(moduleDesc, params, startSlot)
			elseif moduleType == 6 then
				Damping_Update(moduleDesc, params, startSlot)
			elseif moduleType == 24 then
				LinearDamping_Update(moduleDesc, params, startSlot)
			elseif moduleType == 7 then
				PointForce_Update(moduleDesc, params, startSlot)
			elseif moduleType == 8 then
				VectorForce_Update(moduleDesc, params, startSlot)
			elseif moduleType == 11 then
				SpeedAlignment_Update(moduleDesc, params, startSlot)
			elseif moduleType == 12 then
				SpeedStreak_Update(moduleDesc, params, startSlot)
			elseif moduleType == 13 then
				UniformSpeedStreak_Update(moduleDesc, params, startSlot)
			elseif moduleType == 14 then
				SizeSphereMultiplier_Update(moduleDesc, params, startSlot)
			elseif moduleType == 15 then
				VectorAlignment_Update(moduleDesc, params, startSlot)
			elseif moduleType == 16 then
				LinearSpeedStreak_Update(moduleDesc, params, startSlot)
			elseif moduleType == 18 then
				DeltaPos_Update(moduleDesc, params, startSlot)
			elseif moduleType == 19 then
				ExternalForces_Update(moduleDesc, params, startSlot)
			elseif moduleType == 20 then
				LocalMatrix_Update(moduleDesc, params, startSlot)
			elseif moduleType == 9 then
				Collision_Update(moduleDesc, params, startSlot)
			elseif moduleType == 23 then
				GlobalColorMult_Update(moduleDesc, params, startSlot)
			elseif moduleType == 25 then
				AgeFactor_Update(moduleDesc, params, startSlot)
			elseif moduleType == 26 then
				SizeMultiplier_Update(moduleDesc, params, startSlot)
			end
		end
	end

	System.SimulationDesc.Dirty = true
end

local RenderingDefaultVisual = _CScript.S04260337395015127791801002349857(string.format("./DATA/Assets/FX/NoParticle.tga"))

local function RemoveFromRenderingTable(System)
	local renderingTable = nil

	if System.RenderingDesc.RenderingMode == 0 then
		renderingTable = ParticleSystemRendering_Opaque
	elseif System.RenderingDesc.RenderingMode ~= nil then
		renderingTable = ParticleSystemRendering_Transparent
	end

	if renderingTable ~= nil then
		local id = System.GlobalDesc.Id
		local oldDrawOrder = System.RenderingDesc.DrawOrder
		local subRenderingTable = renderingTable[oldDrawOrder] or {}

		for i, system in ipairs(subRenderingTable) do
			if system.GlobalDesc.Id == id then
				local count = #subRenderingTable
				subRenderingTable[i] = subRenderingTable[count]
				subRenderingTable[count] = nil

				break
			end
		end
	end
end

local RenderingShaders = {}

local function CreateRenderingShaders()
	local useBlur = ""
	local useCPL = ""
	local useDepthSensibility = ""
	local useBlendTXA = ""

	for blur = 0, 1 do
		useBlur = blur > 0 and "\t\t\t#define ADD_BG_BLUR\n\t\t" or ""

		for CPL = 0, 1 do
			useCPL = CPL > 0 and "\t\t\t\t#define USE_CLOSEST_PROBE_LIGTH\n\t\t\t" or ""

			for depthSensibility = 0, 1 do
				useDepthSensibility = depthSensibility > 0 and "\t\t\t\t\t#define USE_DEPTH_SENSIBILITY\n\t\t\t\t" or ""

				for blendTXA = 0, 1 do
					useBlendTXA = blendTXA > 0 and "\t\t\t\t\t\t#define USE_TXA_BLENDING\n\t\t\t\t\t" or ""
					local featuresDefines = useBlur .. useCPL .. useDepthSensibility .. useBlendTXA

					if not RenderingShaders[CPL] then
						RenderingShaders[CPL] = {}
					end

					if not RenderingShaders[CPL][depthSensibility] then
						RenderingShaders[CPL][depthSensibility] = {}
					end

					if not RenderingShaders[CPL][depthSensibility][blendTXA] then
						RenderingShaders[CPL][depthSensibility][blendTXA] = {}
					end

					RenderingShaders[blur][CPL][depthSensibility][blendTXA] = _EngineFuncs[292](Shader_Tansp_Particle_Base, featuresDefines .. ParticlesDrawStruct .. GetEnv .. "\t\t\t\t\tStructuredBuffer<ParticleDraw> Draw: register(t3);\n\t\t\t\t\t")
				end
			end
		end
	end
end

CreateRenderingShaders()

local function UpdateRenderingDesc(System, RenderingDesc)
	if RenderingDesc.MeshParticle then
		System.RenderingDesc.Model = RenderingDesc.Model
		System.RenderingDesc.TxaFrameCount = 1
		System.RenderingDesc.MeshParticle = true
	else
		System.RenderingDesc.Visual = RenderingDesc.Visual or System.RenderingDesc.Visual or RenderingDefaultVisual
		System.RenderingDesc.TxaFrameCount = _CScript.S0870067317036919463492260234985703984251463252784(System.RenderingDesc.Visual)

		_FFILocalFuncs[88](System.RenderingDesc.Model, 0, System.RenderingDesc.Visual)
	end

	System.RenderingDesc.ToneMapFactor = RenderingDesc.ToneMapFactor or System.RenderingDesc.ToneMapFactor or 10
	System.RenderingDesc.SelfIllumFactor = RenderingDesc.SelfIllumFactor or System.RenderingDesc.SelfIllumFactor or 0.1
	System.RenderingDesc.CPLDiffuseFactor = RenderingDesc.CPLDiffuseFactor or System.RenderingDesc.CPLDiffuseFactor or 0
	System.RenderingDesc.AddBGBlur = RenderingDesc.AddBGBlur or System.RenderingDesc.AddBGBlur or 0
	System.RenderingDesc.BGBlurMips = RenderingDesc.BGBlurMips or System.RenderingDesc.BGBlurMips or 1
	System.RenderingDesc.TxaDuration = RenderingDesc.TxaDuration or System.RenderingDesc.TxaDuration or -1
	System.RenderingDesc.DepthSensibility = RenderingDesc.DepthSensibility or System.RenderingDesc.DepthSensibility or 0.01
	System.RenderingDesc.GammaFactorRGB = RenderingDesc.GammaFactorRGB or System.RenderingDesc.GammaFactorRGB or 1
	System.RenderingDesc.GammaFactorAlpha = RenderingDesc.GammaFactorAlpha or System.RenderingDesc.GammaFactorAlpha or 1
	System.RenderingDesc.NearSensibility = RenderingDesc.NearSensibility or System.RenderingDesc.NearSensibility or 0.01
	System.RenderingDesc.Hide = RenderingDesc.Hide or System.RenderingDesc.Hide or false
	System.RenderingDesc.BlendTXA = RenderingDesc.BlendTXA or System.RenderingDesc.BlendTXA or false
	System.RenderingDesc.RandomOffsetTXA = RenderingDesc.RandomOffsetTXA or System.RenderingDesc.RandomOffsetTXA or 0

	if System.RenderingDesc.TxaFrameCount == 1 then
		System.RenderingDesc.BlendTXA = false
	end

	if RenderingDesc.ForceNoSorting ~= nil then
		System.RenderingDesc.ForceNoSorting = RenderingDesc.ForceNoSorting
	elseif System.RenderingDesc.ForceNoSorting == nil then
		System.RenderingDesc.ForceNoSorting = true
	end

	local oldDrawOrder = System.RenderingDesc.DrawOrder
	local newDrawOrder = RenderingDesc.DrawOrder or System.RenderingDesc.DrawOrder or 1
	local oldRenderingMode = System.RenderingDesc.RenderingMode
	local newRenderingMode = RenderingDesc.RenderingMode or System.RenderingDesc.RenderingMode or 2

	if oldDrawOrder == newDrawOrder and oldRenderingMode == newRenderingMode then
		return
	end

	System.RenderingDesc.RenderingMode = newRenderingMode
	System.RenderingDesc.DrawOrder = newDrawOrder

	RemoveFromRenderingTable(System)

	renderingTable = ParticleSystemRendering_Opaque

	if System.RenderingDesc.RenderingMode ~= 0 then
		renderingTable = ParticleSystemRendering_Transparent
	end

	renderingTable[System.RenderingDesc.DrawOrder] = renderingTable[System.RenderingDesc.DrawOrder] or {}

	table.insert(renderingTable[System.RenderingDesc.DrawOrder], System)

	local useCPL = System.RenderingDesc.CPLDiffuseFactor > 0 and 1 or 0
	local useDepthSensibility = System.RenderingDesc.DepthSensibility >= 0 and 1 or 0
	local useBlendTXA = System.RenderingDesc.BlendTXA and 1 or 0
	local useBlur = System.RenderingDesc.AddBGBlur > 0 and 1 or 0
	local shaderToUse = RenderingShaders[useBlur][useCPL][useDepthSensibility][useBlendTXA]
	System.RenderingDesc.Shader = shaderToUse
end

function PreloadEmitter(System, EmissionDesc)
	if EmissionDesc.Type == 6 then
		BufferPreloadFunction(System, EmissionDesc)
	end
end

function InitEmissionDesc(EmissionDesc)
	EmissionDesc.ParticlesPerSecond = EmissionDesc.ParticlesPerSecond or 100
	EmissionDesc.ParticlesPerSecondVariance = EmissionDesc.ParticlesPerSecondVariance or 0
	EmissionDesc.ParticleLifetime = EmissionDesc.ParticleLifetime or 1000
	EmissionDesc.ParticleLifetimeVariance = EmissionDesc.ParticleLifetimeVariance or 0
	EmissionDesc.InitColor = EmissionDesc.InitColor or Vector4(1, 1, 1, 1)
	EmissionDesc.InitSize = EmissionDesc.InitSize or 1
	EmissionDesc.InitSpeed = EmissionDesc.InitSpeed or Vector4(0, 0, 0, 0)
	EmissionDesc.InitAngle = EmissionDesc.InitAngle or 0
	EmissionDesc.InitMass = EmissionDesc.InitMass or 0.1
	EmissionDesc.InitMassVariance = EmissionDesc.InitMassVariance or 0
	EmissionDesc.InitSizeVariance = EmissionDesc.InitSizeVariance or 0
	EmissionDesc.InitAngleVariance = EmissionDesc.InitAngleVariance or 0
	EmissionDesc.Position = EmissionDesc.Position or Vector4()
	EmissionDesc.Direction = EmissionDesc.Direction or Vector4(0, 0, 1, 0)
	EmissionDesc.Direction.w = 0
	EmissionDesc.Direction2 = EmissionDesc.Direction2 or Vector4(1, 0, 0, 0)
	EmissionDesc.Direction2.w = 0
	EmissionDesc.AnchorScene = EmissionDesc.AnchorScene or nil
	EmissionDesc.AnchorObject = EmissionDesc.AnchorObject or nil
	EmissionDesc.AnchorDirection = EmissionDesc.AnchorDirection or "K"
	EmissionDesc.Speed = EmissionDesc.Speed or 0
	EmissionDesc.SpeedVariance = EmissionDesc.SpeedVariance or 0
	EmissionDesc.InitStreak = EmissionDesc.InitStreak or Vector4()
	EmissionDesc.VarianceStreak = EmissionDesc.VarianceStreak or Vector4(0, 0, 0, 0)
	EmissionDesc.MaxDistanceTraveled = EmissionDesc.MaxDistanceTraveled or 1000000
	EmissionDesc.ParticleAccumulation = 0
	EmissionDesc.InitAgeFactor = EmissionDesc.InitAgeFactor or 1
	EmissionDesc.TypeUpdateFunction = nil

	if EmissionDesc.Type == 0 then
		EmissionDesc.TypeUpdateFunction = OmniUpdateFunction

		OmniInitFunction(EmissionDesc)
	elseif EmissionDesc.Type == 5 then
		EmissionDesc.TypeUpdateFunction = TriangleUpdateFunction

		TriangleInitFunction(EmissionDesc)
	elseif EmissionDesc.Type == 1 then
		EmissionDesc.TypeUpdateFunction = ConicalUpdateFunction

		ConicalInitFunction(EmissionDesc)
	elseif EmissionDesc.Type == 2 then
		EmissionDesc.TypeUpdateFunction = VectorUpdateFunction

		VectorInitFunction(EmissionDesc)
	elseif EmissionDesc.Type == 3 then
		EmissionDesc.TypeUpdateFunction = CircleUpdateFunction

		CircleInitFunction(EmissionDesc)
	elseif EmissionDesc.Type == 4 then
		EmissionDesc.TypeUpdateFunction = CylinderUpdateFunction

		CylinderInitFunction(EmissionDesc)
	elseif EmissionDesc.Type == 6 then
		EmissionDesc.TypeUpdateFunction = BufferUpdateFunction

		BufferInitFunction(EmissionDesc)
	elseif EmissionDesc.Type == 7 then
		EmissionDesc.TypeUpdateFunction = BoxUpdateFunction

		BoxInitFunction(EmissionDesc)
	elseif EmissionDesc.Type == 8 then
		EmissionDesc.TypeUpdateFunction = SegmentUpdateFunction

		SegmentInitFunction(EmissionDesc)
	elseif EmissionDesc.Type == 9 then
		EmissionDesc.TypeUpdateFunction = BoxSurfaceUpdateFunction

		BoxSurfaceInitFunction(EmissionDesc)
	end

	EmissionDesc.Param1 = Vector4()
	EmissionDesc.Param2 = Vector4()
	EmissionDesc.Param3 = Vector4()
end

function InitSimulationDesc(SimulationDesc)
	local useForces = false
	local simulationInit = {
		ShaderFunctionDeclarations = "",
		ShaderFunctionMain = "",
		ShaderFunctionMainPost = "",
		ShaderBuffer = "",
		ShaderBufferSize = 0
	}
	local simulationInternal = {
		Dirty = true,
		Shader = "",
		Params = {},
		TypeToSlot = {}
	}
	local moduleCount = #SimulationDesc

	for i = 1, moduleCount do
		local moduleDesc = SimulationDesc[i]
		local moduleType = moduleDesc.Type
		local startSlot = math.floor(simulationInit.ShaderBufferSize / 16) + 1
		simulationInternal.TypeToSlot[moduleType] = startSlot

		if moduleType == 0 then
			ColorLinear_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 1 then
			MaxDistanceTraveled_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 1 then
			ColorMultiplier_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 21 then
			TrueColorMultiplier_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 17 then
			ConstraintSphere_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 10 then
			Fade_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 2 then
			SizeLinear_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 4 then
			ColorRandom_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 5 then
			RotationSpeed_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 6 then
			Damping_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 24 then
			LinearDamping_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 7 then
			PointForce_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 8 then
			VectorForce_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 11 then
			SpeedAlignment_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 12 then
			SpeedStreak_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 13 then
			UniformSpeedStreak_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 14 then
			SizeSphereMultiplier_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 15 then
			VectorAlignment_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 16 then
			LinearSpeedStreak_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 18 then
			DeltaPos_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 19 then
			ExternalForces_Init(moduleDesc, simulationInit, simulationInternal.Params)

			useForces = true
		elseif moduleType == 20 then
			LocalMatrix_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 9 then
			Collision_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 23 then
			GlobalColorMult_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 25 then
			AgeFactor_Init(moduleDesc, simulationInit, simulationInternal.Params)
		elseif moduleType == 26 then
			SizeMultiplier_Init(moduleDesc, simulationInit, simulationInternal.Params)
		end
	end

	return simulationInit, simulationInternal, useForces
end

function CreateParticleSystem(GlobalDesc, EmissionDesc, SimulationDesc, RenderingDesc, Caller, OnSleepCallback, ...)
	if not GlobalDesc then
		_EngineFuncs[351]("CreateParticleSystem requires GlobalDesc")

		return
	end

	if GlobalDesc.UniqueId ~= nil then
		local id = UniqueHash[GlobalDesc.UniqueId]

		if id ~= nil then
			local system = ParticleSystems[id]
			system.GlobalDesc.RefCount = system.GlobalDesc.RefCount + 1

			return id
		else
			UniqueHash[GlobalDesc.UniqueId] = #ParticleSystems + 1
		end
	end

	if not EmissionDesc or not RenderingDesc then
		_EngineFuncs[351]("CreateParticleSystem requires EmissionDesc and RenderingDesc tables")

		return
	end

	InitEmissionDesc(EmissionDesc)

	if not EmissionDesc.TypeUpdateFunction then
		_EngineFuncs[351]("CreateParticleSystem requires a valid EmissionDesc.Type member")

		return
	end

	SimulationDesc = SimulationDesc or {}

	CreateCostlyResource(WORLDIA)

	local simulationInit, simulationInternal, useForces = InitSimulationDesc(SimulationDesc)
	local system = {
		GlobalDesc = {},
		EmissionDesc = {},
		RenderingDesc = {},
		Buffers = {},
		InstantSpawn = {},
		SimulationDesc = simulationInternal
	}
	local id = #ParticleSystems + 1
	system.GlobalDesc.Id = id
	GlobalDesc.BaseName = GlobalDesc.BaseName or "GeneratedName" .. tostring(id)
	system.GlobalDesc.Name = "PARTICLES_NEW_" .. _CScript.S03770792633994897650922102349857039842514() .. "_" .. GlobalDesc.BaseName .. "_" .. tostring(id)
	system.GlobalDesc.EmitParticles = false
	system.GlobalDesc.UseExternalForces = useForces
	system.GlobalDesc.UniqueId = GlobalDesc.UniqueId
	system.GlobalDesc.SleepingTime = GlobalDesc.SleepingTime or 0
	system.GlobalDesc.SleepCallbackCalled = GlobalDesc.SleepCallbackCalled or false
	system.GlobalDesc.Sleeping = true

	if Caller ~= nil and OnSleepCallback ~= nil then
		local onSleepCallbackArguments = {
			...
		}

		function system.GlobalDesc.OnSleepCallback()
			_EngineFuncs[359](Caller, OnSleepCallback, id, unpack(onSleepCallbackArguments))
		end
	end

	local maxParticles = EmissionDesc.MaxParticles or GlobalDesc.MaxParticles or 64
	local bufferSize = math.floor(maxParticles)
	local d = math.floor(bufferSize / 64)
	local m = bufferSize % 64
	bufferSize = d * 64

	if m > 0 then
		bufferSize = bufferSize + 64
	end

	system.GlobalDesc.MaxParticles = maxParticles
	system.GlobalDesc.BufferSize = bufferSize
	system.GlobalDesc.BVMin = GlobalDesc.BVMin
	system.GlobalDesc.BVMax = GlobalDesc.BVMax
	system.GlobalDesc.UseFifo = GlobalDesc.UseFifo
	system.GlobalDesc.UseRandomLinear = GlobalDesc.UseRandomLinear
	system.GlobalDesc.FifoIndex = 0
	system.GlobalDesc.RefCount = 1

	PreloadEmitter(system, EmissionDesc)

	EmissionDesc.MaxParticles = maxParticles

	UpdateEmissionDesc(system, EmissionDesc)

	local useMeshes = ""

	if RenderingDesc.MeshParticle == true then
		useMeshes = ParticleUseMesh
	end

	local useRandomLinear = ""

	if GlobalDesc.UseRandomLinear == true then
		useRandomLinear = ParticleUseRandomLinear
	end

	local emitParticlesFunctions = useMeshes .. useRandomLinear .. ParticlesStruct .. FrameParams .. EmitParticlesDeclaration .. EmissionParams

	if GlobalDesc.UseFifo == true then
		emitParticlesFunctions = EmitParticleFifo .. emitParticlesFunctions
	end

	local emissionFunction = EmissionDesc.ShaderFunction
	local emissionAdditionalCBuffers = EmissionDesc.AdditionalShaderCBuffer or ""
	emitParticlesFunctions = emissionAdditionalCBuffers .. emitParticlesFunctions .. emissionFunction
	system.EmitShader = _EngineFuncs[291](Vector4(64), EmitParticlesMain, emitParticlesFunctions)
	local simulationMainShader = SimulationMainStart .. simulationInit.ShaderFunctionMain .. SimulationMainMid .. simulationInit.ShaderFunctionMainPost .. SimulationMainEnd
	local simulationShaderBuffer = useMeshes .. useRandomLinear .. ParticlesStruct .. ParticlesDrawStruct .. ParticlesSortStruct .. FrameParams .. SimulationParamsStart .. simulationInit.ShaderBuffer .. SimulationParamsEnd .. SimulateParticlesDeclaration .. ComputeParticleMatrixShader
	system.SimulationDesc.Shader = _EngineFuncs[291](Vector4(64), simulationMainShader, simulationShaderBuffer .. simulationInit.ShaderFunctionDeclarations)
	local PName = system.GlobalDesc.Name .. "_" .. tostring(EmissionDesc.MaxParticles)
	system.Buffers.Particles = _CScript.S04260337395015127791801002349857(string.format("%sParticles[W:%d H:%d B:0 U:1].VOID", PName, ParticlesStructSize, bufferSize))
	system.Buffers.EmissionParams = _CScript.S04260337395015127791801002349857(string.format("%sEmissionParams[W:%d H:1 B:0 U:5].VOID", PName, EmissionParamsSize))
	system.Buffers.SortParams = _CScript.S04260337395015127791801002349857(string.format("%sSortParams[W:%d H:1 B:0 U:5].VOID", PName, SortParamsSize))
	system.Buffers.Transforms = _CScript.S04260337395015127791801002349857(string.format("%sTransforms[W:64 H:%d B:0 U:1].VOID", PName, bufferSize))
	system.Buffers.TransformsTemp = _CScript.S04260337395015127791801002349857(string.format("%sTransformsTemp[W:64 H:%d B:0 U:1].VOID", PName, bufferSize))
	system.Buffers.Draw = _CScript.S04260337395015127791801002349857(string.format("%sDraw[W:32 H:%d B:0 U:1].VOID", PName, bufferSize))
	system.Buffers.DrawTemp = _CScript.S04260337395015127791801002349857(string.format("%sDrawTemp[W:32 H:%d B:0 U:1].VOID", PName, bufferSize))
	system.Buffers.SortBuffer1 = _CScript.S04260337395015127791801002349857(string.format("%sSortBuffer1[W:8 H:%d B:0 U:1].VOID", PName, bufferSize))
	system.Buffers.SortBuffer2 = _CScript.S04260337395015127791801002349857(string.format("%sSortBuffer2[W:8 H:%d B:0 U:1].VOID", PName, bufferSize))
	system.Buffers.SimulationParams = _CScript.S04260337395015127791801002349857(string.format("%sSimulationParams[W:%d H:1 B:0 U:4].VOID", PName, math.max(16, simulationInit.ShaderBufferSize)))
	system.Buffers.ExternalForcesBuffer = _CScript.S04260337395015127791801002349857(string.format("%sExternalForces[W:%d H:1 B:0 U:4].VOID", PName, MaxExternalForces * 32))

	if RenderingDesc.MeshParticle ~= true then
		system.RenderingDesc.Model = _CScript.S0425050575272361228949370234985703984251463(string.format("1 1 5 [PARTICLES_NEW_" .. tostring(id) .. "RenderinDefaultModel] MODEL"))
	end

	UpdateRenderingDesc(system, RenderingDesc)

	ParticleSystems[id] = system

	return id
end

local asyncCommands = {}

local function Async(command)
	table.insert(asyncCommands, command)
end

function InstantSpawnParticle(Id, EmissionDesc)
	if ParticleSystems[Id] == nil then
		_EngineFuncs[351]("[GPP]Invalid particles Id to instant spawn = " .. tostring(Id))
	else
		Async(function ()
			local system = ParticleSystems[Id]

			if system ~= nil then
				table.insert(system.InstantSpawn, EmissionDesc)
			end
		end)
	end
end

local function DestroyResources(System)
	_EngineFuncs[296](System.Buffers.Particles)
	_EngineFuncs[296](System.Buffers.EmissionParams)
	_EngineFuncs[296](System.Buffers.SortParams)
	_EngineFuncs[296](System.Buffers.Transforms)
	_EngineFuncs[296](System.Buffers.TransformsTemp)
	_EngineFuncs[296](System.Buffers.Draw)
	_EngineFuncs[296](System.Buffers.DrawTemp)
	_EngineFuncs[296](System.Buffers.SortBuffer1)
	_EngineFuncs[296](System.Buffers.SortBuffer2)
	_EngineFuncs[296](System.Buffers.SimulationParams)
	_EngineFuncs[296](System.Buffers.ExternalForcesBuffer)

	if System.RenderingDesc.MeshParticle ~= true then
		_EngineFuncs[296](System.RenderingDesc.Model)
	end
end

function DestroyParticleSystem(id)
	if ParticleSystems[id] == nil then
		_EngineFuncs[351]("[GPP]Invalid particles id to destroy")
	else
		local system = ParticleSystems[id]
		system.GlobalDesc.RefCount = system.GlobalDesc.RefCount - 1

		if system.GlobalDesc.RefCount <= 0 then
			Async(function ()
				local system = ParticleSystems[id]

				RemoveFromRenderingTable(system)
				DestroyResources(system)

				ParticleSystems[id] = nil

				if system.GlobalDesc.UniqueId ~= nil then
					UniqueHash[system.GlobalDesc.UniqueId] = nil
				end
			end)
		end
	end
end

function LogParticlesDesc(Id, GlobalDesc, LogEmission, LogSimulation, LogRendering)
	if ParticleSystems[Id] == nil then
		_EngineFuncs[351]("[GPP]Invalid particles Id to update = " .. tostring(Id))
	else
		local logGlobal, logEmission, logSimulation, logRendering = nil
		local system = ParticleSystems[Id]

		if system ~= nil then
			if GlobalDesc then
				logGlobal = system.GlobalDesc
			end

			if LogEmission then
				logEmission = system.EmissionDesc
			end

			if LogSimulation then
				logSimulation = system.SimulationDesc
			end

			if LogRendering then
				logRendering = system.RenderingDesc
			end

			_EngineFuncs[349]("ParticlesNew LogOut", Id, logGlobal, logEmission, logSimulation, logRendering)
		end
	end
end

function UpdateParticleSystem(Id, EmissionDesc, SimulationDesc, RenderingDesc)
	if ParticleSystems[Id] == nil then
		_EngineFuncs[351]("[GPP]Invalid particles Id to update = " .. tostring(Id))
	else
		Async(function ()
			local system = ParticleSystems[Id]

			if system ~= nil then
				if EmissionDesc then
					UpdateEmissionDesc(system, EmissionDesc)
				end

				if SimulationDesc then
					UpdateSimulationDesc(system, SimulationDesc)
				end

				if RenderingDesc then
					UpdateRenderingDesc(system, RenderingDesc)
				end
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
				ParticleSystems[id].GlobalDesc.EmitParticles = true
			end
		end)
	end
end

function FreezeParticleSystem(id, bFreeze)
	if ParticleSystems[id] == nil then
		_EngineFuncs[351]("Invalid particles id to freeze")
	else
		Async(function ()
			if ParticleSystems[id] ~= nil then
				bFreeze = bFreeze or false
				ParticleSystems[id].GlobalDesc.EmitParticles = not bFreeze
				ParticleSystems[id].GlobalDesc.Sleeping = bFreeze
				ParticleSystems[id].RenderingDesc.Hide = bFreeze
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
				ParticleSystems[id].GlobalDesc.EmitParticles = false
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
math.randomseed(_CScript.S09231836102136961342571202349857039())

function UpdateSystemAnchor(EmissionDesc)
	if EmissionDesc.AnchorScene ~= nil and EmissionDesc.AnchorObject ~= nil then
		local mat = _EngineFuncs[285](EmissionDesc.AnchorScene, EmissionDesc.AnchorObject)
		local pos = mat.T:Clone()
		local dir, dir2 = nil

		if EmissionDesc.AnchorDirection == "I" then
			dir = mat.I:Clone()
			dir2 = mat.J:Clone()
		elseif EmissionDesc.AnchorDirection == "J" then
			dir = mat.J:Clone()
			dir2 = mat.K:Clone()
		else
			dir = mat.K:Clone()
			dir2 = mat.I:Clone()
		end

		EmissionDesc.Position = pos
		EmissionDesc.Direction = dir
		EmissionDesc.Direction2 = dir2
		EmissionDesc.Dirty = true
	end
end

function UpdateEmissionConstBuffer(v, EmissionDesc, startIndex, Number)
	_EngineFuncs[290](v.Buffers.EmissionParams, {
		EmissionDesc.ParticleLifetime,
		EmissionDesc.ParticleLifetimeVariance,
		EmissionDesc.InitSize,
		EmissionDesc.InitAngle,
		EmissionDesc.InitMass,
		EmissionDesc.InitMassVariance,
		EmissionDesc.InitSizeVariance,
		EmissionDesc.InitAngleVariance,
		EmissionDesc.InitColor,
		EmissionDesc.Position,
		EmissionDesc.Direction,
		EmissionDesc.Direction2,
		EmissionDesc.InitSpeed,
		EmissionDesc.Speed,
		EmissionDesc.SpeedVariance,
		Number,
		startIndex,
		EmissionDesc.InitStreak,
		EmissionDesc.VarianceStreak,
		Vector4(EmissionDesc.MaxDistanceTraveled, math.random(), math.random(), EmissionDesc.InitAgeFactor),
		Vector4(FrameEmitIndex, 0, 0, 0),
		EmissionDesc.Param1,
		EmissionDesc.Param2,
		EmissionDesc.Param3
	})
end

function EmitParticles(v, EmissionDesc)
	UpdateSystemAnchor(EmissionDesc)
	_CScript.S088602365184432216965997023498570398(0, FrameParamsBuffer)
	_CScript.S0891183274272391766701500234985703984(0, RandomTex)

	local particlesToBeSpawnedThisFrame = 0

	if EmissionDesc.ParticleToSpawn ~= nil then
		local integral, fractional = math.modf(EmissionDesc.ParticleToSpawn)

		if math.random() < fractional then
			integral = integral + 1
		end

		particlesToBeSpawnedThisFrame = integral
	else
		local particlePerSecond = math.max(0, EmissionDesc.ParticlesPerSecond + EmissionDesc.ParticlesPerSecondVariance * (math.random() * 2 - 1))
		local ParticlesPerFrame = particlePerSecond * _CScript.S0920048163272665575829650234985703984() / 1000
		local integral, fractional = math.modf(ParticlesPerFrame)
		particlesToBeSpawnedThisFrame = integral
		EmissionDesc.ParticleAccumulation = EmissionDesc.ParticleAccumulation + fractional

		if EmissionDesc.ParticleAccumulation > 0 then
			particlesToBeSpawnedThisFrame = particlesToBeSpawnedThisFrame + 1
			EmissionDesc.ParticleAccumulation = EmissionDesc.ParticleAccumulation - 1
		end
	end

	if v.GlobalDesc.UseFifo == true then
		if v.EmissionDesc.MaxParticles < v.GlobalDesc.FifoIndex + particlesToBeSpawnedThisFrame then
			v.GlobalDesc.FifoIndex = 0
		end

		UpdateEmissionConstBuffer(v, EmissionDesc, v.GlobalDesc.FifoIndex, particlesToBeSpawnedThisFrame)
		_CScript.S016210335211682723924362023498(0, v.Buffers.Particles, -1)

		v.GlobalDesc.FifoIndex = v.GlobalDesc.FifoIndex + particlesToBeSpawnedThisFrame

		_CScript.S088602365184432216965997023498570398(2, v.Buffers.EmissionParams)
		_CScript.S00761259512179749102132402349857(Vector4((particlesToBeSpawnedThisFrame + 64 - 1) / 64), v.EmitShader)
	else
		UpdateEmissionConstBuffer(v, EmissionDesc, particlesToBeSpawnedThisFrame, v.EmissionDesc.MaxParticles)
		_CScript.S016210335211682723924362023498(0, v.Buffers.Particles, -1)
		_CScript.S016210335211682723924362023498(1, CountersBuffer, -1)
		_CScript.S088602365184432216965997023498570398(2, v.Buffers.EmissionParams)
		_CScript.S00761259512179749102132402349857(Vector4(v.GlobalDesc.BufferSize / 64), v.EmitShader)

		FrameEmitIndex = FrameEmitIndex + 1
	end
end

function ClearParticleCmds()
	for i, v in pairs(ParticleSystems) do
		if #v.InstantSpawn > 0 then
			v.InstantSpawn = {}
		end
	end
end

function SimulateParticles(Camera, Proj, ZBuffer, NormalMap, FrameBufferScale, GamePaused)
	_CScript.S07380971227376869513807302349857039(11, "ParticulesNew")
	_CScript.S0167054426215364986506080234985703984251("ParticlesNew Simulation")

	local CameraCopy = Matrix(Camera.I, Camera.J, -Camera.K, Camera.T)
	local CameraInv = _FFILocalFuncs[159](CameraCopy)
	local time = _CScript.S09231836102136961342571202349857039()
	local deltaTime = _CScript.S0920048163272665575829650234985703984()

	if GamePaused then
		deltaTime = 0

		_CScript.S00811662285112949213103702349857039842()
		_CScript.S0740123054989234860206930234985703(11)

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
		math.random(),
		math.random()
	})

	PrevCameraPos = CameraCopy.T:Clone()

	_CScript.S00741694763589800289619102349857(CountersBuffer)

	FrameEmitIndex = 0

	for i, v in pairs(ParticleSystems) do
		local emitNow = false

		if v.GlobalDesc.EmitParticles then
			EmitParticles(v, v.EmissionDesc)

			emitNow = true
		end

		if #v.InstantSpawn > 0 then
			local j = 1

			while j <= #v.InstantSpawn do
				emitDesc = v.InstantSpawn[j]
				local delay = emitDesc.Delay or 0
				emitDesc.Delay = delay - deltaTime

				if delay <= 0 then
					InitEmissionDesc(emitDesc)
					emitDesc.TypeUpdateFunction(emitDesc, v.Buffers)
					EmitParticles(v, emitDesc)

					emitNow = true

					table.remove(v.InstantSpawn, j)
				else
					j = j + 1
				end
			end
		end

		if emitNow then
			v.GlobalDesc.SleepCallbackCalled = false
			v.GlobalDesc.Sleeping = false
			v.GlobalDesc.SleepingTime = math.max(v.GlobalDesc.SleepingTime, time + v.EmissionDesc.ParticleLifetime + math.abs(v.EmissionDesc.ParticleLifetimeVariance))
		elseif not v.GlobalDesc.SleepCallbackCalled and v.GlobalDesc.SleepingTime <= time then
			v.GlobalDesc.Sleeping = true
			v.GlobalDesc.SleepCallbackCalled = true

			if v.GlobalDesc.OnSleepCallback then
				v.GlobalDesc.OnSleepCallback()
			end
		end

		if v.SimulationDesc.Dirty then
			v.SimulationDesc.Dirty = false

			_FFILocalFuncs[107](v.Buffers.SimulationParams, v.SimulationDesc.Params)
		end

		if not v.GlobalDesc.Sleeping then
			_CScript.S088602365184432216965997023498570398(0, FrameParamsBuffer)
			_CScript.S088602365184432216965997023498570398(1, v.Buffers.SimulationParams)

			if v.GlobalDesc.UseExternalForces == true then
				local BVMin = v.GlobalDesc.BVMin + v.EmissionDesc.Position
				local BVMax = v.GlobalDesc.BVMax + v.EmissionDesc.Position
				local spheres = _EngineFuncs[16](BVMin, BVMax, MaxExternalForces)

				_FFILocalFuncs[107](v.Buffers.ExternalForcesBuffer, spheres)
				_CScript.S088602365184432216965997023498570398(2, v.Buffers.ExternalForcesBuffer)
			end

			_CScript.S0891183274272391766701500234985703984(0, ZBuffer)
			_CScript.S0891183274272391766701500234985703984(1, NormalMap)
			_CScript.S0891183274272391766701500234985703984(2, RandomTex)
			_CScript.S016210335211682723924362023498(0, v.Buffers.Particles, -1)
			_CScript.S016210335211682723924362023498(1, v.Buffers.Transforms, -1)
			_CScript.S016210335211682723924362023498(2, v.Buffers.Draw, -1)
			_CScript.S016210335211682723924362023498(3, v.Buffers.SortBuffer1, -1)
			_CScript.S00761259512179749102132402349857(Vector4(v.GlobalDesc.BufferSize / 64), v.SimulationDesc.Shader)

			if NeedToBeSorted(v) then
				local numParticles = v.GlobalDesc.BufferSize
				local numBlocks = numParticles / 512
				local level = 2

				while level <= 512 do
					_EngineFuncs[289](v.Buffers.SortParams, "iiii", {
						level,
						level,
						512,
						numBlocks
					})
					_CScript.S088602365184432216965997023498570398(0, v.Buffers.SortParams)
					_CScript.S016210335211682723924362023498(0, v.Buffers.SortBuffer1, -1)
					_CScript.S00761259512179749102132402349857(Vector4(numBlocks), SortParticlesShader)

					level = level * 2
				end

				while level <= numParticles do
					_EngineFuncs[289](v.Buffers.SortParams, "iiii", {
						level / 512,
						level % numParticles / 512,
						512,
						numBlocks
					})
					_CScript.S088602365184432216965997023498570398(0, v.Buffers.SortParams)
					_CScript.S0891183274272391766701500234985703984(0, v.Buffers.SortBuffer1)
					_CScript.S016210335211682723924362023498(0, v.Buffers.SortBuffer2, -1)
					_CScript.S00761259512179749102132402349857(Vector4(512, numBlocks) / 16, SortParticlesTransposeShader)
					_CScript.S016210335211682723924362023498(0, v.Buffers.SortBuffer2, -1)
					_CScript.S00761259512179749102132402349857(Vector4(numParticles / 512), SortParticlesShader)
					_EngineFuncs[289](v.Buffers.SortParams, "iiii", {
						512,
						level,
						numBlocks,
						512
					})
					_CScript.S088602365184432216965997023498570398(0, v.Buffers.SortParams)
					_CScript.S0891183274272391766701500234985703984(0, v.Buffers.SortBuffer2)
					_CScript.S016210335211682723924362023498(0, v.Buffers.SortBuffer1, -1)
					_CScript.S00761259512179749102132402349857(Vector4(numBlocks, 512) / 16, SortParticlesTransposeShader)
					_CScript.S016210335211682723924362023498(0, v.Buffers.SortBuffer1, -1)
					_CScript.S00761259512179749102132402349857(Vector4(numParticles / 512), SortParticlesShader)

					level = level * 2
				end

				_CScript.S016210335211682723924362023498(0, v.Buffers.SortBuffer1, -1)
				_CScript.S016210335211682723924362023498(1, v.Buffers.Transforms, -1)
				_CScript.S016210335211682723924362023498(2, v.Buffers.TransformsTemp, -1)
				_CScript.S016210335211682723924362023498(3, v.Buffers.Draw, -1)
				_CScript.S016210335211682723924362023498(4, v.Buffers.DrawTemp, -1)
				_CScript.S00761259512179749102132402349857(Vector4(numParticles / 512), SortParticlesCopyShader)

				v.Buffers.TransformsTemp = v.Buffers.Transforms
				v.Buffers.Transforms = v.Buffers.TransformsTemp
				v.Buffers.DrawTemp = v.Buffers.Draw
				v.Buffers.Draw = v.Buffers.DrawTemp
			end
		end
	end

	_CScript.S00811662285112949213103702349857039842()
	_CScript.S0740123054989234860206930234985703(11)
end

function DrawParticlesOpaque()
	_CScript.S07380971227376869513807302349857039(15, "ParticulesNew - DrawOpaque")
	_CScript.S012700772532371879436125023498570398(1)
	_CScript.S0125110427719419049688350234985703984251(true)

	for order, t in ipairs(ParticleSystemRendering_Opaque) do
		local count = #t

		for i = 1, count do
			local system = t[i]

			if system and not system.GlobalDesc.Sleeping and not system.RenderingDesc.Hide then
				_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, system.RenderingDesc.SelfIllumFactor))
				_CScript.S089301670716120038480552023498570398(1, Vector4(0, 0, 0, 0))

				local txaDuration = system.RenderingDesc.TxaDuration

				if system.RenderingDesc.TxaDuration < 0 then
					txaDuration = system.EmissionDesc.ParticleLifetime / math.abs(system.RenderingDesc.TxaDuration)
				end

				_CScript.S0891183274272391766701500234985703984(3, system.Buffers.Draw)
				_CScript.S0847149635078849574642820234985703984251(system.RenderingDesc.Model, Shader_Opaque_Particle, system.Buffers.Transforms, system.GlobalDesc.BufferSize)
			end
		end
	end

	_CScript.S012700772532371879436125023498570398(0)
	_CScript.S0125110427719419049688350234985703984251(false)
	_CScript.S0740123054989234860206930234985703(15)
end

local TONEMAPPING = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\TONE_MAPPING.LUA")

function DrawParticlesTransp(ZRENDER, DynamicOO)
	_CScript.S07380971227376869513807302349857039(12, "ParticulesNew - DrawTransp")
	_CScript.S012700772532371879436125023498570398(1)
	_CScript.S0125110427719419049688350234985703984251(true)
	_CScript.S0206177247218623581130830234985703984251463252784()

	local FRAMBUFSIZEG = _CScript.S01100492263521379739287002349857039842()
	local TMF = (TONEMAP_GetFixedStat() or 0.5) * 2

	if TMF == 0 then
		TMF = 0.0001
	end

	local OoTMF = 1 / TMF

	for order, t in ipairs(ParticleSystemRendering_Transparent) do
		local count = #t

		for i = 1, count do
			local system = t[i]

			if system and not system.GlobalDesc.Sleeping and not system.RenderingDesc.Hide then
				local txaDuration = system.RenderingDesc.TxaDuration

				if system.RenderingDesc.TxaDuration < 0 then
					txaDuration = system.EmissionDesc.ParticleLifetime / math.abs(system.RenderingDesc.TxaDuration)
				end

				_CScript.S089301670716120038480552023498570398(0, Vector4((system.RenderingDesc.ToneMapFactor or OoTMF) * TMF, system.RenderingDesc.NearSensibility or 0.01, system.RenderingDesc.CPLDiffuseFactor, system.RenderingDesc.DepthSensibility))
				_CScript.S089301670716120038480552023498570398(1, Vector4(1 / FRAMBUFSIZEG.x, 1 / FRAMBUFSIZEG.y, system.RenderingDesc.AddBGBlur, system.RenderingDesc.BGBlurMips))
				_CScript.S089301670716120038480552023498570398(2, Vector4(system.RenderingDesc.TxaFrameCount, system.EmissionDesc.ParticleLifetime / txaDuration, system.RenderingDesc.GammaFactorRGB, system.RenderingDesc.GammaFactorAlpha))

				local blendingIsAlpha = 1

				if system.RenderingDesc.RenderingMode == 1 then
					blendingIsAlpha = 0
				end

				local CPL = _EngineFuncs[359](PROBELIGHTS_LUA, "PROBLIGHT_CLOSEST")

				if CPL then
					_FFILocalFuncs[109](0, CPL)
				end

				_CScript.S089301670716120038480552023498570398(3, Vector4(blendingIsAlpha, system.RenderingDesc.RandomOffsetTXA, 0, 0))
				_CScript.S0891183274272391766701500234985703984(3, system.Buffers.Draw)
				_CScript.S0891183274272391766701500234985703984(4, ZRENDER)
				_CScript.S0847149635078849574642820234985703984251(system.RenderingDesc.Model, system.RenderingDesc.Shader, system.Buffers.Transforms, system.GlobalDesc.BufferSize)
			end
		end
	end

	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S012700772532371879436125023498570398(0)
	_CScript.S0125110427719419049688350234985703984251(false)
	_CScript.S0740123054989234860206930234985703(12)
end

function End()
	for i, v in ipairs(ParticleSystems) do
		DestroyResources(v)
	end

	ParticleSystems = nil
	ParticleSystemRendering_Opaque = nil
	ParticleSystemRendering_Transparent = nil
end
