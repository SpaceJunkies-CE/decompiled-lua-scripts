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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\Curve2D.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_LIFEBAR.LUA")
dofile(".\\LUA\\AI\\LIB_WIDGET.LUA")
dofile(".\\LUA\\AI\\LIB_EASING.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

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

GRAPHICLISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
GAME_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
SOUND_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SOUND.LUA")
CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
LastParallelRender = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\LAST_PARALLEL_RENDER.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")

function HUD_LogOut(...)
	_EngineFuncs[345](1, "##C939[MAN_HUD]##C999 ", ...)
end

local HUD_Scene, HUD_SceneRootObject = nil
PlatformIndex = _CScript.S0009175619530171014578050234985703984251()
local HudPlatformOffset = Vector4()

if PlatformIndex == 1 or PlatformIndex == 2 then
	HudPlatformOffset = Vector4(0, 0, -6, 0)
end

local GameInfoPivotOffsetZ = -5
local GameInfoPivotOffsetY = -1
local ForceShowGameInfos = false
local GameInfoAlpha = 0.4
local GameLeftScore_HOffset = 1
local GameRightScore_HOffset = -1
local GameLeftScore_VOffset = -0.2
local GameRightScore_VOffset = -0.2
local DetectionAlpha = 0
local GameInfosScene, GameInfoRootObject, GameInfoLeftObject, GameInfoRightObject, GameInfoTimerObject, GameInfoFontIndex, GameTimerFontIndex, FontShader = nil
local LeftInfoScale = 1
local RightInfoScale = 1
CentralInfoScale = 1
local GameMode = nil
local HasGameTimer = false
local NeedToRenderGameTimer = false
local GameTimer, GameTimerTexture, GameTimerTextureToReplace, GameTimerInitMatrix, LifebarObject = nil
local LifebarOffsetZ = 0
NeedToRenderLeftScore = false
NeedToRenderRightScore = false
NeedToRenderCentralScore = false
local GameLeftInfo = 0
local GameRightInfo = 0
local GameLeftInfoTexture, GameLeftInfoTextureToReplace, GameRightInfoTexture, GameRightInfoTextureToReplace = nil
GameCentralInfo = 0
GameCentralInfoTexture = nil
GameCentralInfoTextureToReplace = nil
local IsInMenu = false
local GameIsRunning = false
local AnimLeftInfoValue = 0
local AnimRightInfoValue = 0
local LeftScoreColor, GameInfoSND, PlayingLifebarSND = nil

function GetScoreFont()
	return GameInfoFontIndex
end

function FormatCentralScore(Score)
	local left = math.modf(Score / 1000)
	local right = Score - left * 1000
	right = math_round(right, 0)
	local left_grey, left_white, right_grey, right_white = nil

	if left == 0 then
		left_grey = "000"
	elseif left < 10 then
		left_grey = "00"
	elseif left < 100 then
		left_grey = "0"
	end

	local left_white = nil

	if left > 0 then
		left_white = left
	end

	if left > 0 then
		right_grey = nil
		right_white = right

		if right < 10 then
			right_white = "00" .. right_white
		elseif right < 100 then
			right_white = "0" .. right_white
		end
	else
		right_grey = nil

		if right == 0 then
			right_grey = "00"
		elseif right < 10 then
			right_grey = "00"
		elseif right < 100 then
			right_grey = "0"
		end

		right_white = nil

		if right > 0 then
			right_white = right
		else
			right_white = 0
		end
	end

	return left_grey, left_white, right_grey, right_white
end

local FontShader = _EngineFuncs[292]([[
	float4 ReturnColor = FETCH_B(tx0,TexCoord).w * vector0.bgra;
	/*if (ReturnColor.a > 0.01)
	{
		ReturnColor = 1;
		ReturnColor.rgba *= vector0.bgra;
		ReturnColor.a = 1;
	}
	else
	{
		discard;
	}*/
    RETURN(ReturnColor);
]])

function PreloadGameInfos()
	GameInfosScene = MEDIA_Preload("./DATA/Assets/UI/HUD/GameInfos.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "] UNIC")

	_CScript.S04430930300979720401074802349857(GameInfosScene)

	BoosterTexture = MEDIA_Preload("W:560 H:124 B:4 T:0 Z:0 S:0 M:1 C:0 [BOOSTER" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	BoosterTextureToReplace = MEDIA_Preload("./DATA/Assets/UI/HUD/BoosterDummy.png")
	BoosterTextTexture = MEDIA_Preload("W:256 H:76 B:4 T:0 Z:0 S:0 M:1 C:0 [BOOSTER_TEXT" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	BoosterTextTextureToReplace = MEDIA_Preload("./DATA/Assets/UI/HUD/BoosterTextDummy.png")
	GameTimerTexture = MEDIA_Preload("W:256 H:256 B:4 T:0 Z:0 S:0 M:1 C:0 [GAMETIMER" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	GameTimerTextureToReplace = MEDIA_Preload("./DATA/Assets/UI/HUD/GameTimerTextureDummy.png")
	GameLeftInfoTexture = MEDIA_Preload("W:256 H:256 B:4 T:0 Z:0 S:0 M:1 C:0 [GAMELEFTINFO" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	GameLeftInfoTextureToReplace = MEDIA_Preload("./DATA/Assets/UI/HUD/GameLeftInfoTextureDummy.png")
	GameRightInfoTexture = MEDIA_Preload("W:256 H:256 B:4 T:0 Z:0 S:0 M:1 C:0 [GAMERIGHTINFO" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	GameRightInfoTextureToReplace = MEDIA_Preload("./DATA/Assets/UI/HUD/GameRightInfoTextureDummy.png")
	GameCentralInfoTexture = MEDIA_Preload("W:256 H:256 B:4 T:0 Z:0 S:0 M:1 C:0 [GAMECENTRALINFO" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	GameCentralInfoTextureSize = Vector2(256, 256)
	GameCentralInfoTextureToReplace = MEDIA_Preload("./DATA/Assets/UI/HUD/GameCentralInfoTextureDummy.png")
	ScoreTitleTexture = MEDIA_Preload("W:256 H:256 B:4 T:0 Z:0 S:0 M:1 C:0 [SCORETITLE" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	ScoreTitleTextureToReplace = MEDIA_Preload("./DATA/Assets/UI/HUD/ScoreTitleDummy.png")
	GameInfoFontIndex = MEDIA_Preload(Font_ToString(FONTS.GameInfo_Score))
	GameCentralInfoFontIndex = MEDIA_Preload(Font_ToString(FONTS.GameCentralInfo_Score))
	ScoreTitleFontIndex = MEDIA_Preload(Font_ToString(FONTS.GameInfo_ScoreTitle))
	GameTimerFontIndex = MEDIA_Preload(Font_ToString(FONTS.GameInfo_Timer))
	DetectionMessageFontIndex = MEDIA_Preload(Font_ToString(FONTS.GameInfo_Detection))
	DetectionMessageTexture = MEDIA_Preload("W:256 H:256 B:4 T:0 Z:0 S:0 M:1 C:0 [DETECTIONMESSAGE" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	GameInfoCurves = MEDIA_Preload("./DATA/Assets/UI/HUD/HUDCurves.crv")
	KingIcon = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusKing.png")
end

function InitGameInfosTransforms()
	GameInfoLeftLmat = _FFILocalFuncs[97](GameInfosScene, GameInfoLeftObject)
	local vec = Vector4(GameLeftScore_HOffset, GameLeftScore_VOffset, 0, 1)
	local tmat = _FFILocalFuncs[151](vec)
	GameInfoLeftLmat = GameInfoLeftLmat * tmat

	_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoLeftObject, GameInfoLeftLmat)

	GameInfoRightLmat = _FFILocalFuncs[97](GameInfosScene, GameInfoRightObject)
	vec = Vector4(GameRightScore_HOffset, GameRightScore_VOffset, 0, 1)
	tmat = _FFILocalFuncs[151](vec)
	GameInfoRightLmat = GameInfoRightLmat * tmat

	_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoRightObject, GameInfoRightLmat)

	GameInfoCenterLmat = _FFILocalFuncs[97](GameInfosScene, GameInfoCentralObject)
	GameTimerInitMatrix = _FFILocalFuncs[97](GameInfosScene, GameInfoTimerObject)
	GameAlternativeTimerInitMatrix = GameTimerInitMatrix:Clone()
	vec = Vector4(0, -4.5, -1.5, 1)
	tmat = _FFILocalFuncs[151](vec)
	GameAlternativeTimerInitMatrix = GameAlternativeTimerInitMatrix * tmat
	GameAlternativeTimerInitMatrix = GameAlternativeTimerInitMatrix * 1.6
	DetectionMessageInitMatrix = _FFILocalFuncs[97](GameInfosScene, DetectionMessageObject)
	DetectionIconInitMatrix = _FFILocalFuncs[97](GameInfosScene, DetectionIconObject)
	GameInfoSND = _CScript.S089407029592557573503077023498570398("GAME_INFO_SND")
	BoosterGaugeInitMatrix = _FFILocalFuncs[97](GameInfosScene, BoosterImageObject)
	BoosterTextInitMatrix = _FFILocalFuncs[97](GameInfosScene, BoosterTextObject)
end

Mode2D_OffsetY = 15
Mode2D_Z = 30

function UpdateGameInfosMode2D()
	local focale = _FFILocalFuncs[255](0)
	local tangentY = focale.w
	local mat2D = GameInfoLeftLmat
	mat2D.T.z = -Mode2D_Z
	mat2D.T.y = -tangentY * 0.8 * mat2D.T.z
	local refMat = mat2D:Clone()

	_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoLeftObject, mat2D)

	local REF_MAT = _EngineFuncs[285](GameInfosScene, GameInfoLeftObject)
	mat2D = GameInfoRightLmat
	mat2D.T.z = -Mode2D_Z
	mat2D.T.y = -tangentY * 0.8 * mat2D.T.z

	_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoRightObject, mat2D)

	mat2D = GameInfoCenterLmat:Clone()
	mat2D.T.z = -Mode2D_Z
	mat2D.T.y = -tangentY * 0.8 * mat2D.T.z

	_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoCentralObject, mat2D)

	mat2D = GameTimerInitMatrix:Clone()
	mat2D.T.z = -Mode2D_Z
	mat2D.T.y = -tangentY * 0.8 * mat2D.T.z

	_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoTimerObject, mat2D)

	mat2D = DetectionMessageInitMatrix:Clone()
	mat2D.T.z = -Mode2D_Z
	mat2D.T.y = -tangentY * 0.8 * mat2D.T.z

	_CScript.S0856056368962943671936970234985703984251(GameInfosScene, DetectionMessageObject, mat2D)

	mat2D = DetectionIconInitMatrix:Clone()
	mat2D.T.z = -Mode2D_Z
	mat2D.T.y = -tangentY * 0.8 * mat2D.T.z

	_CScript.S0856056368962943671936970234985703984251(GameInfosScene, DetectionIconObject, mat2D)

	mat2D = LifebarLocalInitMatrix:Clone()
	mat2D.T.z = -Mode2D_Z
	mat2D.T.y = refMat.T.y - 5

	_CScript.S0856056368962943671936970234985703984251(GameInfosScene, LifebarObject, mat2D)
end

function InitGameInfosMode2D()
	local instances = HelmetUpEdgeWidget.WidgetBinding.ForEachSubWidgets(function (widget)
		widget.WidgetBinding.LocalMatrix.T.z = 0
	end)
end

dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

local ShaderApplyNewLifebar = _EngineFuncs[292]([[
	float2 TXC = float2(1 - TexCoord.y, TexCoord.x);
	float4 sample = FETCHCLAMP_B(tx0, TXC);

	float4 R = sample;
	R.a = max(max(R.x, R.y), R.z);
	RETURN(R);
]])
local ShaderDetectionIcon = _EngineFuncs[292]([[
	float4 icon = FETCH_B(tx0, TexCoord).w;
	float4 R = icon * float4(1, 0.35, 0, 1);
	float ALPHA = saturate(FBX_vector0.x);
	R.rgb *= ALPHA;
	R.a = length(R.rgb);
	RETURN(R);
]])
local ShaderDetectionMessage = _EngineFuncs[292]([[
	float4 message = FETCH_B(tx0, TexCoord);
	float4 R = message * float4(1, 0.35, 0, 1);
	float ALPHA = saturate(FBX_vector0.x);
	R.rgb *= ALPHA;
	R.a = length(R.rgb);
	RETURN(R);
]])

function SetLifebarRatio(LifeRatio, ArmorRatio, IsLife, bNoAnim)
	SetLifebarDataRatio(LifebarData, LifeRatio, ArmorRatio, IsLife, bNoAnim)
end

function UpdateLifebar()
	UpdateLifebarData(LifebarData)
end

function OnMenuEnter()
	ForceHideHUD(true)

	IsInMenu = true
end

function OnMenuExit()
	ForceHideHUD(false)

	IsInMenu = false
end

function OnMapLoaded()
	AllyTeam = nil
	AllyTeamMedia = nil
	EnemyTeamMedia = nil
	GameMode = _EngineFuncs[357](GAME_MANAGER, "GetGameParams")
	HUDScore = GameMode.HUDScore or 0
	HUDParam1 = HUDScore == 7 and #GameMode.GunModeList or nil
	ForcePlayerIntels = GameMode.ForcePlayerIntels

	SetShowBooster(not GameMode.HideBooster)

	local showRight = HUDScore == 1 or HUDScore == 2 or HUDScore == 5 or HUDScore == 6 or HUDScore == 7
	local showLeft = showRight
	local showCentral = HUDScore == 3
	local showDominationRepartition = HUDScore == 5

	SetShowScores(showLeft, showRight, showCentral or showDominationRepartition or showKing)

	HasGameTimer = false
	GameTimer = nil
	GameLeftInfo = 0
	GameRightInfo = 0
	GameCentralInfo = 0
	LeftInfoScale = 1
	RightInfoScale = 1
	CentralInfoScale = 1
	AnimLeftInfoValue = 0
	AnimRightInfoValue = 0

	if HUDScore == 3 then
		GameTimer = 599
		OverrideTimerColor = Vector4(1, 1, 2, 1) * 0.4

		SetShowTimer(true)
		_FFILocalFuncs[213](GameInfosScene, ChronoIconObject, 4, Vector4(1, 1, 1, 1) * 0.3)

		NeedToRenderGameTimer = true
	elseif HUDScore == 5 then
		SetDominationPointCount(5)
		SetDominationRepartition(0, 0)
	end

	ResetScores()
	SetIsKing(false)
	SetIsEMPed(false)

	HUDExplosionTimer = -1
end

function OnLocalPlayerSpawned()
	return
end

function InitGameInfos()
	local result1 = _CScript.S0850075043617289165064050234985703984251(GameInfosScene, GameTimerTextureToReplace, GameTimerTexture)
	local result2 = _CScript.S0850075043617289165064050234985703984251(GameInfosScene, GameLeftInfoTextureToReplace, GameLeftInfoTexture)
	local result3 = _CScript.S0850075043617289165064050234985703984251(GameInfosScene, GameRightInfoTextureToReplace, GameRightInfoTexture)
	local result4 = _CScript.S0850075043617289165064050234985703984251(GameInfosScene, GameCentralInfoTextureToReplace, GameCentralInfoTexture)
	local result5 = _CScript.S0850075043617289165064050234985703984251(GameInfosScene, ScoreTitleTextureToReplace, ScoreTitleTexture)
	local result6 = _CScript.S0850075043617289165064050234985703984251(GameInfosScene, BoosterTextureToReplace, BoosterTexture)
	local result7 = _CScript.S0850075043617289165064050234985703984251(GameInfosScene, BoosterTextTextureToReplace, BoosterTextTexture)
	GameInfoRootObject = _EngineFuncs[272](GameInfosScene, "Pivot")
	GameInfoLeftObject = _EngineFuncs[272](GameInfosScene, "LeftGameInfo")
	GameInfoRightObject = _EngineFuncs[272](GameInfosScene, "RightGameInfo")
	GameInfoTimerObject = _EngineFuncs[272](GameInfosScene, "GameTimer")
	DetectionMessageObject = _EngineFuncs[272](GameInfosScene, "DetectionMessage")
	DetectionIconObject = _EngineFuncs[272](GameInfosScene, "DetectionIcon")
	ChronoIconObject = _EngineFuncs[272](GameInfosScene, "Chrono")
	BoosterImageObject = _EngineFuncs[272](GameInfosScene, "BoosterImage")
	BoosterTextObject = _EngineFuncs[272](GameInfosScene, "BoosterText")

	_CScript.S09141530780898188106153502349857039842514632(GameInfosScene, DetectionMessageObject, 0, 0, DetectionMessageTexture)

	NeedToRenderDetectionMessage = true
	local shaderRef = _EngineFuncs[357](LastParallelRender, "GetShaderTransparencySpecial")

	_CScript.S08620667089072943714790102349857039842514632527(GameInfosScene, DetectionIconObject, ShaderDetectionIcon, shaderRef)
	_CScript.S08620667089072943714790102349857039842514632527(GameInfosScene, DetectionMessageObject, ShaderDetectionMessage, shaderRef)
	_FFILocalFuncs[91](GameInfosScene)

	GameInfoCentralObject = _EngineFuncs[272](GameInfosScene, "CentralScore")
	ScoreMessageObject = _EngineFuncs[272](GameInfosScene, "ScoreTitle")
	NeedToRenderScoreTitle = true
	FontShader = FontShader

	InitGameInfosTransforms()
	InitNewLifebar()
	_EngineFuncs[377](279, "OnUpdateTeamStats")
	_EngineFuncs[377](194, "OnGameStart")
	_EngineFuncs[377](195, "OnGameFinished")
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](197, "OnMenuEnter")
	_EngineFuncs[377](198, "OnMenuExit")

	GAME_TIMER_PULSE_CURVE = _CScript.S0051030082172959935313410234985703(GameInfoCurves, "TimerPulse_Amplitude")

	_CScript.S08720741047313012357786202349857039842514632527(GameInfosScene, true)
end

function InitNewLifebar()
	LifebarData = CreateLifebarData()

	OnLuaEnd(function ()
		DestroyLifebar(LifebarData)
	end)

	LifebarData.SND_ID = HelmetCrackSound
	LifebarData.SND_Event = "Play_UI_Player_FullLife"
	local shaderRef = _EngineFuncs[357](LastParallelRender, "GetShaderTransparencySpecial")
	LifebarObject = _EngineFuncs[272](GameInfosScene, "Lifebar")
	LifebarLocalInitMatrix = _FFILocalFuncs[97](GameInfosScene, LifebarObject)

	_CScript.S09141530780898188106153502349857039842514632(GameInfosScene, LifebarObject, 0, 0, LifebarData.LifebarTexture)
	_CScript.S08620667089072943714790102349857039842514632527(GameInfosScene, LifebarObject, ShaderApplyNewLifebar, shaderRef)
end

function RenderNewLifebar()
	RenderLifebarData(LifebarData)
end

function AnimInfoChangedGetValue(Timer)
	local normalizedTimer = math.min(1 - Timer / 1500, 0.99)
	local normalizedValue = Curve2D_Clamped(normalizedTimer, {
		{
			0,
			0,
			0
		},
		{
			0.078,
			1,
			0
		},
		{
			0.174,
			0.502,
			0
		},
		{
			0.264,
			1,
			0
		},
		{
			0.403,
			0,
			0
		},
		{
			0.508,
			0,
			0
		},
		{
			0.621,
			1,
			0
		},
		{
			0.722,
			0.498,
			0
		},
		{
			0.808,
			1,
			0
		},
		{
			1,
			0,
			0
		}
	})
	local value = normalizedValue * 0.75

	return value
end

function UpdateGameInfoAlpha()
	if StopDetectionFeedbackTimer > 0 then
		StopDetectionFeedbackTimer = StopDetectionFeedbackTimer - _CScript.S0920048163272665575829650234985703984()
		DetectionAlpha = StopDetectionFeedbackTimer / StopDetectionFeedbackLifetime
	end

	if DetectionAlpha > 0 then
		SetForceShowGameInfos(true)
	end

	local alphaMult = 1

	if not ForceShowGameInfos then
		local playerLua = _EngineFuncs[352](WORLDIA, 44)

		if playerLua then
			for i = 1, 2 do
				local handMats = _EngineFuncs[352](playerLua, 10)

				if handMats then
					local handMat = handMats[i]
					local mat = _EngineFuncs[285](GameInfosScene, LifebarObject)
					local mat2 = mat:Clone()
					local tr = -mat.J * 2.5
					tr.w = 1
					local trm = _FFILocalFuncs[151](tr)
					mat2 = mat2 * trm
					local dist = _CScript.S038314672583596472992392023498570398425146(mat2.T, mat2.T - mat2.K, handMat.T)
					local nDist = math.min(math.max(0, dist / 20), 1)
					nDist = math.pow(nDist, 5)
					local localAphaMult = 1 * 1 / (1 + math.exp(-6 * (2 * nDist - 1))) + 0
					alphaMult = math.min(alphaMult, localAphaMult)
				end
			end
		end
	end

	ForceShowGameInfos = false
	local newGameInfoAlpha = 0.8 * alphaMult
	GameInfoAlpha = 0.8

	_FFILocalFuncs[213](GameInfosScene, DetectionMessageObject, 0, Vector4(DetectionAlpha, 0, 0, 0))
	_FFILocalFuncs[213](GameInfosScene, DetectionIconObject, 0, Vector4(DetectionAlpha, 0, 0, 0))
end

PulseTimerScaleAdd = 0
PulseDetectionScaleAdd = 0
PulseDetectionCosStartTime = -1
GameTimerText = ""
GameTimerColor = Vector4(1, 1, 1, 1)

function UpdateGameInfos()
	if not _CScript.S0427097092706268675145110234985703984251(GAME_MANAGER) then
		return
	end

	UpdateTimerAnim()

	local newGameTimer = nil

	if HasGameTimer then
		newGameTimer = math.floor(math.max(0, _EngineFuncs[357](GAME_MANAGER, "GetTimer")) / 100)
	end

	if newGameTimer ~= GameTimer then
		GameTimer = newGameTimer or GameTimer
		local seconds, ms = math.modf(GameTimer / 10)
		ms = math_round(ms * 10)
		local minutes = math.floor(seconds / 60)
		seconds = seconds % 60
		local gameTimerText = ""
		local color = Vector4(0.66, 0.832, 0.914, 1)

		if minutes < 1 and seconds < 10 then
			gameTimerText = seconds .. "." .. ms
			color = Vector4(1, 0.2, 0, 1)

			if seconds < 5 then
				color = Vector4(1, 0, 0, 1)
			end
		else
			if seconds < 10 then
				seconds = "0" .. seconds
			end

			gameTimerText = minutes .. ":" .. seconds
		end

		if gameTimerText ~= GameTimerText then
			GameTimerText = gameTimerText
			GameTimerColor = color
			NeedToRenderGameTimer = true
		end
	end

	if PulseTimerTime > 0 then
		SetForceShowGameInfos(true)

		PulseTimerTime = PulseTimerTime - _CScript.S0920048163272665575829650234985703984()
		local animRatio = 1 - PulseTimerTime / PulseTimerLifetime
		local scaleAdd = PulseTimerAmplitude * _CScript.S0050096819043057966993260234985703(GameInfoCurves, GAME_TIMER_PULSE_CURVE, animRatio)
		PulseTimerScaleAdd = scaleAdd
		local scale = 1 + PulseTimerScaleAdd
		local mat = GameTimerInitCurrentMatrix * scale

		_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoTimerObject, mat)
	end

	if not ForcePlayerIntels then
		if PulseDetectionLifetime > 0 then
			SetForceShowGameInfos(true)

			PulseDetectionLifetime = PulseDetectionLifetime - _CScript.S0920048163272665575829650234985703984()
			local animRatio = 1 - PulseDetectionLifetime / 800
			local scaleAdd = PulseDetectionAmplitude * _CScript.S0050096819043057966993260234985703(GameInfoCurves, GAME_TIMER_PULSE_CURVE, animRatio)
			PulseDetectionScaleAdd = _CScript.S026414473385570074520150023498(PulseDetectionScaleAdd, scaleAdd, 0.4)
			local scale = 1 + PulseDetectionScaleAdd
			local mat = DetectionMessageInitMatrix * scale

			_CScript.S0856056368962943671936970234985703984251(GameInfosScene, DetectionMessageObject, mat)

			mat = DetectionIconInitMatrix * scale

			_CScript.S0856056368962943671936970234985703984251(GameInfosScene, DetectionIconObject, mat)
		elseif DetectionAlpha > 0 and PulseDetectionCosStartTime < 0 then
			PulseDetectionCosStartTime = _CScript.S09231836102136961342571202349857039()
		end

		if PulseDetectionCosStartTime > 0 and StopDetectionFeedbackTimer <= 0 then
			local T = (_CScript.S09231836102136961342571202349857039() - PulseDetectionCosStartTime) * 0.001
			local F = 1
			local scaleAdd = 0.05 * math.sin(2 * math.pi * F * T)
			local scale = 1 + scaleAdd
			local mat = DetectionMessageInitMatrix * scale

			_CScript.S0856056368962943671936970234985703984251(GameInfosScene, DetectionMessageObject, mat)

			mat = DetectionIconInitMatrix * scale

			_CScript.S0856056368962943671936970234985703984251(GameInfosScene, DetectionIconObject, mat)
		end
	end

	AllyTeam = not _CScript.S06701413753424859944311602349857039() and (AllyTeam or GetPlayerTeam(PID_GetRealLocalPlayerID()))

	if AllyTeam then
		AllyTeamMedia = AllyTeamMedia or _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", AllyTeam)

		if HUDScore == 1 or HUDScore == 5 or HUDScore == 6 then
			local enemyTeam = 1 - AllyTeam
			EnemyTeamMedia = EnemyTeamMedia or _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", enemyTeam)
		end
	end

	if LeftInfoScale > 1 then
		LeftInfoScale = _CScript.S026414473385570074520150023498(LeftInfoScale, 1, 1 - math.pow(1e-07, _CScript.S0920048163272665575829650234985703984() * 0.001))
		local lmat = GameInfoLeftLmat * LeftInfoScale

		_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoLeftObject, lmat)
	end

	if RightInfoScale > 1 then
		RightInfoScale = _CScript.S026414473385570074520150023498(RightInfoScale, 1, 1 - math.pow(1e-07, _CScript.S0920048163272665575829650234985703984() * 0.001))
		local lmat = GameInfoRightLmat * RightInfoScale

		_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoRightObject, lmat)
	end

	if math_round(CentralInfoScale, 1) > 1 then
		CentralInfoScale = _CScript.S026414473385570074520150023498(CentralInfoScale, 1, 1 - math.pow(1e-07, _CScript.S0920048163272665575829650234985703984() * 0.001))
		local lmat = GameInfoCenterLmat * CentralInfoScale

		_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoCentralObject, lmat)

		if math_round(CentralInfoScale, 1) <= 1 and IsKing then
			KingStartTimer = _CScript.S09231836102136961342571202349857039()
		end
	end

	if IsKing then
		PulseDetection(5)
	end

	if CentralScoreTimer > 0 then
		CentralScoreTimer = CentralScoreTimer - _CScript.S0920048163272665575829650234985703984()
		CentralScoreAlpha = math.max(0, CentralScoreTimer / CentralScoreTime)

		if CentralScoreAlphaTarget > 0.5 then
			CentralScoreAlpha = 1 - CentralScoreAlpha
		end

		NeedToRenderScoreTitle = true
		NeedToRenderCentralScore = true

		if CentralScoreTimer <= 0 and CentralScoreAlphaTarget < 0.5 then
			SetShowCentralScore(false)
		end
	end

	UpdateLifebar()
	UpdateGameInfoAlpha()

	if HUDScore == 5 then
		for idx, data in pairs(DominationFeedbackIndexes) do
			if data.T > 0 then
				data.T = data.T - _CScript.S0920048163272665575829650234985703984()
				local nT = math.min(math.max(0, (DOMINATION_FEEDBACK_TIME - data.T) / DOMINATION_FEEDBACK_TIME), 1)
				local curve = {
					{
						0,
						0,
						1
					},
					{
						0.032,
						0.995,
						-7.011
					},
					{
						0.24,
						0.144,
						-0.525
					},
					{
						1,
						0,
						-0.004
					}
				}
				data.V = Curve2D_Clamped(nT, curve)
				NeedToRenderCentralScore = true
			end
		end
	elseif HUDScore == 6 and IsKing and math_round(CentralInfoScale, 1) <= 1 then
		NeedToRenderCentralScore = true
		local t = _CScript.S09231836102136961342571202349857039() - KingStartTimer
		local scale = math.min(math.max(0, -math.sin(6.283 * t * 0.001)), 1)
		local mat = GameInfoCenterLmat * (1 + 1 * scale)

		_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoCentralObject, mat)
	end

	if FadeInLifebarTimer >= 0 then
		FadeInLifebarTimer = FadeInLifebarTimer - _CScript.S0920048163272665575829650234985703984()
		local scale = math.min(math.max(0, FadeInLifebarTimer / LIFEBAR_FADE_IN_TIME_MS), 1)
		local mat = LifebarLocalInitMatrix:Clone() * (1 + 10 * scale)

		_CScript.S0856056368962943671936970234985703984251(GameInfosScene, LifebarObject, mat)
	elseif HUDIsInvincible then
		local scale = math.sin(7.8500000000000005 * _CScript.S09231836102136961342571202349857039() * 0.001)
		local mat = LifebarLocalInitMatrix:Clone() * (1 + 0.1 * scale)

		_CScript.S0856056368962943671936970234985703984251(GameInfosScene, LifebarObject, mat)
	end
end

local TimerAnimState = -1
local TimerAnimTimer = -1
OverrideTimerColor = nil

function StartTimerAnimation()
	TimerAnimState = 1
	TimerAnimTimer = 750
	TimerAnimStartMatrix = GameTimerInitCurrentMatrix

	_FFILocalFuncs[213](GameInfosScene, ChronoIconObject, 4, Vector4(1, 1, 1, 1))

	OverrideTimerColor = nil
	NeedToRenderGameTimer = true
end

function UpdateTimerAnim()
	if TimerAnimState > -1 then
		if TimerAnimTimer > 0 then
			TimerAnimTimer = TimerAnimTimer - _CScript.S0920048163272665575829650234985703984()

			if TimerAnimTimer <= 0 then
				TimerAnimState = TimerAnimState + 1

				if TimerAnimState > 3 then
					TimerAnimTimer = -1

					_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoTimerObject, GameTimerInitCurrentMatrix)
				elseif TimerAnimState == 1 then
					TimerAnimTimer = 750
				elseif TimerAnimState == 2 then
					TimerAnimTimer = 500
				elseif TimerAnimState == 3 then
					TimerAnimTimer = 250
				end
			end
		end

		if TimerAnimState == 0 then
			-- Nothing
		elseif TimerAnimState == 1 then
			local scale = EaseOutElastic(1 - TimerAnimTimer / 750, 1, 1, 1, 15, 1)
			local m = TimerAnimStartMatrix:Clone() * scale * 0.5

			_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoTimerObject, m)

			TimerAnimCurrentMat = m
		elseif TimerAnimState == 2 then
			-- Nothing
		elseif TimerAnimState == 3 then
			local m = _FFILocalFuncs[156](TimerAnimCurrentMat, GameTimerInitCurrentMatrix, 1 - TimerAnimTimer / 250)

			_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoTimerObject, m)
		end
	end
end

function UpdatePreRenderGameInfos(headMat)
	local v = headMat.K:Clone() * GameInfoPivotOffsetZ
	v = headMat.K:Clone() * -14
	local m = _FFILocalFuncs[151](v)
	local pivotMat = headMat:Clone() * m
	v = pivotMat.J:Clone() * GameInfoPivotOffsetY
	v = pivotMat.J:Clone() * -1
	m = _FFILocalFuncs[151](v)
	pivotMat = pivotMat * m

	if HudGlobalOffset then
		pivotMat.T = pivotMat.T + HudGlobalOffset
	end

	pivotMat.T = pivotMat.T + HudPlatformOffset
	m = _EngineFuncs[285](GameInfosScene, LifebarObject)
	local dir = headMat.T - m.T
	dir.w = 0

	_CScript.S09070326096332005113306202349857039842514(GameInfoSND, m.T, dir)
	_CScript.S08550122798525662615856702349857039842514(GameInfosScene, GameInfoRootObject, pivotMat)
	_EngineFuncs[286](GameInfosScene)

	if not ForceHide then
		AddFBXToScene_Overlay_Transparency(GameInfosScene, GameInfoAlpha)
	end
end

function OnGameStart()
	GameIsRunning = true
	HasGameTimer = HUDScore ~= 5 and HUDScore ~= 6 and _EngineFuncs[357](GAME_MANAGER, "HasTimer")

	if HUDScore == 3 then
		StartTimerAnimation()
	else
		SetShowTimer(HasGameTimer)
	end
end

function OnGameFinished()
	GameIsRunning = false

	SetShowLifebar(false)
	SetShowTimer(false)
	SetShowScores(false, false, false)
	SetShowBooster(false)
end

function OnDeleteWorld()
	GameLeftInfo = 0
	GameRightInfo = 0
	GameCentralInfo = 0
	GameTimer = nil

	_CScript.S04430930300979720401074802349857(GameTimerTexture)
	_CScript.S04430930300979720401074802349857(GameLeftInfoTexture)
	_CScript.S04430930300979720401074802349857(GameRightInfoTexture)
	_CScript.S04430930300979720401074802349857(GameCentralInfoTexture)

	if ACTIVATE_CRACK_SYSTEM then
		_CScript.S0912000056649646670339030234985703984251(HelmetCrackSound)
	end
end

local EventTeamstatsChangedID = 0

function OnUpdateTeamStats(EventID, TeamID, NewTeamStats, OldTeamStats)
	if _CScript.S06701413753424859944311602349857039() then
		return
	end

	if EventID < EventTeamstatsChangedID then
		return
	end

	EventTeamstatsChangedID = EventID
	local masterPlayerID = PID_GetRealLocalPlayerID()
	local masterTeamID = GetPlayerTeam(masterPlayerID)
	local playSND = nil

	if HUDScore == 2 then
		if TeamID == masterTeamID and GameRightInfo ~= NewTeamStats.Score then
			GameRightInfo = NewTeamStats.Score
			NeedToRenderRightScore = true
			RightInfoScale = 60
			playSND = "Play_UI_MatchScore_TeamUp"
		end

		local masterRank = NewTeamStats.Rank

		if TeamID ~= masterTeamID then
			local teamsStats = _EngineFuncs[359](MAN_PLAYER_INFO, "GetTeamsStats")
			local masterTeamStats = teamsStats[masterTeamID]

			if masterTeamStats then
				masterRank = masterTeamStats.Rank
			else
				masterRank = 1
			end
		end

		local newGameLeftInfo = masterRank

		if GameLeftInfo ~= newGameLeftInfo then
			LeftInfoScale = 60
			playSND = "Play_UI_MatchScore_TeamUp"
		end

		GameLeftInfo = newGameLeftInfo
		NeedToRenderLeftScore = true
	elseif HUDScore == 7 then
		if TeamID == masterTeamID and GameRightInfo ~= NewTeamStats.GunModeLevel then
			GameRightInfo = NewTeamStats.GunModeLevel
			NeedToRenderRightScore = true
			RightInfoScale = 60
			playSND = "Play_UI_MatchScore_TeamUp"
		end

		local masterRank = NewTeamStats.Rank

		if TeamID ~= masterTeamID then
			local teamsStats = _EngineFuncs[359](MAN_PLAYER_INFO, "GetTeamsStats")
			local masterTeamStats = teamsStats[masterTeamID]

			if masterTeamStats then
				masterRank = masterTeamStats.Rank
			else
				masterRank = 1
			end
		end

		local newGameLeftInfo = masterRank

		if GameLeftInfo ~= newGameLeftInfo then
			LeftInfoScale = 60
			playSND = "Play_UI_MatchScore_TeamUp"
		end

		GameLeftInfo = newGameLeftInfo
		NeedToRenderLeftScore = true
	elseif HUDScore == 6 or HUDScore == 1 or HUDScore == 5 then
		if masterTeamID == TeamID and GameLeftInfo ~= NewTeamStats.Score then
			local useExtraScale = NewTeamStats.Score - GameLeftInfo > 1
			GameLeftInfo = NewTeamStats.Score
			NeedToRenderLeftScore = true

			if HUDScore == 1 then
				playSND = "Play_UI_MatchScore_TeamUp"
				LeftInfoScale = 60
			elseif HUDScore == 6 or HUDScore == 5 then
				playSND = "Play_UI_Score_TeamUp"
				LeftInfoScale = 4.5

				if useExtraScale and HUDScore == 6 then
					LeftInfoScale = LeftInfoScale * 5
				end
			end
		elseif masterTeamID ~= TeamID and NewTeamStats and GameRightInfo ~= NewTeamStats.Score then
			GameRightInfo = NewTeamStats.Score
			NeedToRenderRightScore = true

			if HUDScore == 1 then
				playSND = "Play_UI_MatchScore_EnemyUp"
				RightInfoScale = 60
			elseif HUDScore == 6 or HUDScore == 5 then
				playSND = "Play_UI_Score_EnemyUp"
				RightInfoScale = 4.5
			end
		end
	elseif HUDScore == 3 then
		if GameCentralInfo ~= NewTeamStats.Score then
			GameCentralInfo = NewTeamStats.Score
			NeedToRenderCentralScore = true
			CentralInfoScale = 3
			playSND = "Play_UI_Tuto_ScoreUp"
		end
	elseif HUDScore == 4 and GameCentralInfo ~= NewTeamStats.Score then
		GameCentralInfo = NewTeamStats.Score
		NeedToRenderCentralScore = true
		CentralInfoScale = 3
		playSND = "Play_UI_Tuto_ScoreUp"
	end

	if playSND then
		_CScript.S089911207579056319704596023498570(GameInfoSND, playSND)
	end
end

function ToScreen(vector, w, h)
	vectorRet = vector:Clone()
	vectorRet.x = vector.x * w
	vectorRet.y = vector.y * h
	vectorRet.z = vector.z * w
	vectorRet.w = vector.w * h

	return vectorRet
end

local GameInfoBackgroundShader = _EngineFuncs[292]([[
	float delta = abs(0.5 - TexCoord.y) * abs(0.5 - TexCoord.x);
	float alpha = pow(delta - 1, 2);
	float4 result = vector0;
	result.a *= alpha;
	RETURN(result);
]])
local GameInfoCircleShader = _EngineFuncs[292]([[
	float4 R = 0;
	float2 center = vector0.xy;
	float radius = vector0.z;
	float2 dPos = center.xy - ScreenPos.xy;
	float l = length(dPos);
	float4 colorInner = vector1;
	float4 colorOuter = vector2;
	float limit1 = 0.78;
	float limit2 = 0.93;
	float x = l/radius;
	if (x < limit1) { R = colorInner; }
	else if (x < limit2) { R = lerp(colorInner, colorOuter, (x-limit1)/(limit2-limit1)); }
	else if (x < 1) { R = colorOuter; R.a = lerp(1, 0, (x-limit2)/(1-limit2)); }
	else if (x >= 1) { discard; }
	RETURN(R);
]])
local GameInfoKingShader = _EngineFuncs[292]([[
	float4 R = float4(1, 0, 0, 1);
	float4 sample = FETCH_B(tx0, TexCoord);
	R = sample;
	R.a *= vector0.x;
	RETURN(R);
]])
local BoosterShader = _EngineFuncs[292]([[
#define MEDIA_RATIO vector0.y
#define WIDTH_RATIO vector0.z
#define RADIUS 0.68
#define WIDTH WIDTH_RATIO/MEDIA_RATIO
#define BORDER 0.0075

#define EPSILON 0.0015
#define BORDER_COLOR 0

	float4 R = 0;
	float2 C = float2(0.5, -0.55);
	float2 P = TexCoord.xy;
	P.y /= MEDIA_RATIO;
	float2 CP = P - C;
	float L = length(CP);
	R.rgb = vector1.rgb;
	R.a = 1;

	float a = 1/(EPSILON);
	float b = 1 - (RADIUS)/EPSILON;
	float aa = smoothstep(0, 1, saturate(a*L+b));
	if (L < RADIUS) { R.rgb = lerp(BORDER_COLOR, vector1.rgb, aa); }

	a = -1/EPSILON;
	b = 1 + (RADIUS+WIDTH)/EPSILON;
	aa = smoothstep(0, 1, saturate(a*L+b));
	if (L > (RADIUS+WIDTH)) { R.rgb = lerp(BORDER_COLOR, vector1.rgb, aa); }

	a = 1/EPSILON;
	b = 1 - (RADIUS-BORDER)/EPSILON;
	aa = smoothstep(0, 1, a*L+b);
	if (L < RADIUS-BORDER) { R.a = aa; }

	a = -1/EPSILON;
	b = 1 + (RADIUS+WIDTH+BORDER)/EPSILON;
	aa = smoothstep(0, 1, a*L+b);
	if (L > (RADIUS+WIDTH+BORDER)) { R.a = aa; }

#define GLOBAL_ANGLE 3.14159*0.35

	float2 Cx = float2(1, 0);
	float angle = acos(dot(Cx, normalize(CP)));
	float startAngle = (3.14159 - GLOBAL_ANGLE)*0.5;
	float stopAngle = 3.14159 - startAngle;

#define BOOST_RATIO vector0.x
	float currentAngle = lerp(startAngle, stopAngle, BOOST_RATIO);

	if (angle < startAngle) { R.a = 0; }
	if (angle > stopAngle) { R.a = 0; }
	if (angle < currentAngle) { R.rgb = 0; }

	RETURN(R);
]])
local GaugeParams = {
	Text = "",
	Show = true,
	Ratio = 1,
	Color = Vector4(1, 1, 1, 1)
}

function SetBoosterGauge(Params)
	BoostGaugeWidget.Color = Params.Color or Vector4(1, 1, 1, 1)

	_CScript.S0863045077501208287361270234985703984251(BoostGaugeWidget.MeshMediaIndex, 1, Vector4(Params.Ratio or 1, Params.BkgAlpha))

	if Params.GaugeScale then
		local gaugeMatrix = BoostGaugeWidget.WidgetBinding.LocalMatrix
		gaugeMatrix.J = gaugeMatrix.J:Normalize() * Params.GaugeScale
	end

	if Params.TextScale then
		BoostTextWidget.WidgetBinding.LocalMatrix = _FFILocalFuncs[120](BoostTextWidget.WidgetBinding.LocalMatrix, _FFILocalFuncs[203]() * math.max(Params.TextScale, 0.01))
	end

	BoostTextWidget.SetText(Params.Text)
	BoostTextWidget.SetColor(Params.TextColor or Vector4(1, 1, 1, 1))
end

function RenderGameInfos()
	_CScript.S0201042675899702849330190234985703984251()

	local currentFont = _CScript.S017905355350214736570639023498570398425146()

	_CScript.S018708812555776940187910023498570398(1, 1)

	if NeedToRenderGameTimer and GameTimer then
		NeedToRenderGameTimer = false

		_FFILocalFuncs[16](GameTimerFontIndex)
		_FFILocalFuncs[178](GameTimerTexture)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[195]()
		_FFILocalFuncs[188](ToScreen(Vector4(0.5, 0.5, 0, 0), 256, 256), OverrideTimerColor or GameTimerColor, GameTimerText, FontShader)
	end

	if NeedToRenderDetectionMessage then
		NeedToRenderDetectionMessage = false

		_FFILocalFuncs[16](DetectionMessageFontIndex)
		_FFILocalFuncs[178](DetectionMessageTexture)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[195]()

		local text = LOC("HUD_Detected")

		_FFILocalFuncs[188](ToScreen(Vector4(0.5, 0.5, 0, 0), 256, 256), Vector4(1, 1, 1, 1), text, FontShader)
	end

	if HUDScore == 0 then
		return
	end

	if not GameLeftInfo and not GameRightInfo and not GameCentralInfo then
		return
	end

	_FFILocalFuncs[16](GameInfoFontIndex)

	if not AllyTeamMedia then
		return
	end

	local leftUIColor = AllyTeamMedia.HUDColor
	local rightUIColor = AllyTeamMedia.HUDColor

	if HUDScore == 1 or HUDScore == 5 or HUDScore == 6 then
		if not EnemyTeamMedia then
			return
		end

		rightUIColor = EnemyTeamMedia.HUDColor
	end

	if NeedToRenderLeftScore then
		local score = tostring(GameLeftInfo)

		if HUDScore == 2 or HUDScore == 7 then
			local suffix = LOC("HUD_First")
			LeftScoreColor = Vector4(0.8, 0.605, 0.188, 1)

			if GameLeftInfo == 2 then
				suffix = LOC("HUD_Second")
				LeftScoreColor = Vector4(0.5, 0.5, 0.5, 1)
			elseif GameLeftInfo == 3 then
				suffix = LOC("HUD_Third")
				LeftScoreColor = Vector4(0.47, 0.227, 0.078, 1)
			elseif GameLeftInfo >= 4 then
				suffix = LOC("HUD_Fourth")
				LeftScoreColor = Vector4(0.15, 0.2, 0.05, 1)
			end

			score = tostring(GameLeftInfo) .. "##E" .. suffix .. "##E"
		end

		NeedToRenderLeftScore = false

		_FFILocalFuncs[178](GameLeftInfoTexture)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[195]()
		_FFILocalFuncs[188](ToScreen(Vector4(0.5, 0.5, 0, 0), 256, 256), LeftScoreColor or leftUIColor, score, FontShader)
	end

	if NeedToRenderRightScore then
		NeedToRenderRightScore = false

		_FFILocalFuncs[178](GameRightInfoTexture)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[195]()

		local scale = 1

		if HUDScore == 7 then
			_FFILocalFuncs[188](ToScreen(Vector4(0.45, 0.5, 0, 0), 256, 256), rightUIColor, tostring(GameRightInfo), FontShader)
			_CScript.S018708812555776940187910023498570398(0.7, 0.7)
			_FFILocalFuncs[188](ToScreen(Vector4(0.6799999999999999, 0.46, 0, 0), 256, 256), rightUIColor, "/", FontShader)
			_CScript.S018708812555776940187910023498570398(0.6, 0.6)
			_FFILocalFuncs[188](ToScreen(Vector4(0.83, 0.425, 0, 0), 256, 256), rightUIColor, tostring(HUDParam1), FontShader)
			_CScript.S018708812555776940187910023498570398(1, 1)
		else
			_FFILocalFuncs[188](ToScreen(Vector4(0.5, 0.5, 0, 0), 256, 256), rightUIColor, tostring(GameRightInfo), FontShader)
		end
	end

	if NeedToRenderScoreTitle then
		NeedToRenderScoreTitle = false

		_FFILocalFuncs[16](ScoreTitleFontIndex)
		_FFILocalFuncs[178](ScoreTitleTexture)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[195]()

		local text = LOC("HUD_Score")

		_FFILocalFuncs[188](ToScreen(Vector4(0.5, 0.5, 0, 0), 256, 256), Vector4(0.15, 0.15, 0.2, CentralScoreAlpha), text, FontShader)
	end

	if NeedToRenderCentralScore then
		NeedToRenderCentralScore = false

		_FFILocalFuncs[16](GameCentralInfoFontIndex)
		_FFILocalFuncs[178](GameCentralInfoTexture)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[195]()

		local text = ""

		if HUDScore == 3 then
			local left_grey, left_white, right_grey, right_white = FormatCentralScore(GameCentralInfo)

			if left_grey then
				text = "##C112" .. left_grey
			end

			if left_white then
				text = text .. "##CFFF" .. left_white
			end

			text = text .. " "

			if right_grey then
				text = text .. "##C112" .. right_grey
			end

			if right_white then
				text = text .. "##CFFF" .. right_white
			end

			_CScript.S018708812555776940187910023498570398(1, 1)
		elseif HUDScore == 4 then
			local score = math.min(GameCentralInfo, ScoreToReach or 1000)
			text = score .. "/##S060" .. (ScoreToReach or 1000)

			_CScript.S018708812555776940187910023498570398(0.9, 0.9)
		end

		if HUDScore == 5 then
			if DominationPointCount and DominationLeftCount and DominationRightCount then
				local renderLastIndex = nil

				for i = 1, DominationPointCount do
					if not renderLastIndex and DominationFeedbackIndexes[i] and DominationFeedbackIndexes[i].T > 0 then
						renderLastIndex = i
					else
						RenderDominationPoint(i)
					end
				end

				if renderLastIndex then
					RenderDominationPoint(renderLastIndex)
				end
			end
		elseif HUDScore == 6 then
			_CScript.S0891183274272391766701500234985703984(0, KingIcon)

			local width = 0.25 * GameCentralInfoTextureSize.x
			local height = 0.2 * GameCentralInfoTextureSize.x
			local centerX = 0.5 * GameCentralInfoTextureSize.x
			local centerY = 0.5 * GameCentralInfoTextureSize.y
			local x = centerX - 0.5 * width
			local y = centerY - 0.5 * height

			_CScript.S089301670716120038480552023498570398(0, Vector4(CentralScoreAlpha))
			_CScript.S01181055763692645060762502349857(Vector4(x, y, x + width, y + height), GameInfoKingShader)
		else
			_FFILocalFuncs[188](ToScreen(Vector4(0.5, 0.5, 0, 0), 256, 256), Vector4(1, 1, 1, CentralScoreAlpha), text, FontShader)
			_CScript.S018708812555776940187910023498570398(1, 1)
		end
	end

	_CScript.S018708812555776940187910023498570398(1, 1)
	_FFILocalFuncs[178]()
	_FFILocalFuncs[16](currentFont)
	_CScript.S02071769971596940578820602349857039842514()
end

function RenderDominationPoint(Index)
	local i = Index
	local pointRadius = 0.1 * GameCentralInfoTextureSize.x
	local pointDist = 0.045 * GameCentralInfoTextureSize.x
	local startPx = DominationPointCount / 2 * pointRadius + (DominationPointCount - 1) / 2 * pointDist
	local allyLimit = DominationLeftCount
	local neutralLimit = allyLimit + DominationPointCount - DominationRightCount - DominationLeftCount
	local px = (i - 1) * (pointRadius + pointDist)
	local a = GameCentralInfoTextureSize.x * 0.5 - startPx + px
	local c = GameCentralInfoTextureSize.y * 0.475 - pointRadius * 0.5
	local renderingRadius = 0.5 * pointRadius
	local viewportSize = pointRadius
	local renderingCenterX = a + 0.5 * pointRadius
	local renderingCenterY = c + 0.5 * pointRadius

	if DominationFeedbackIndexes[i] and DominationFeedbackIndexes[i].T > 0 then
		local sizeFactor = DOMINATION_FEEDBACK_AMPLITUDE
		local currentRadius = pointRadius * (1 + DominationFeedbackIndexes[i].V * sizeFactor)
		local currentViewportSize = viewportSize * (1 + sizeFactor)
		local deltaViewportSize = currentViewportSize - viewportSize
		renderingRadius = 0.5 * currentRadius
		viewportSize = currentViewportSize
		a = a - 0.5 * deltaViewportSize
		c = c - 0.5 * deltaViewportSize
	end

	_CScript.S089301670716120038480552023498570398(0, Vector4(renderingCenterX, renderingCenterY, renderingRadius, 0))

	local colorInner, colorOuter = nil

	if i <= allyLimit then
		colorInner = AllyTeamMedia.HUDDominationInner
		colorOuter = AllyTeamMedia.HUDDominationOuter
	elseif i <= neutralLimit then
		colorInner = Vector4(0.25, 0.25, 0.25, 1)
		colorOuter = Vector4(1, 1, 1, 1)
	else
		colorInner = EnemyTeamMedia.HUDDominationInner
		colorOuter = EnemyTeamMedia.HUDDominationOuter
	end

	_CScript.S089301670716120038480552023498570398(1, colorInner)
	_CScript.S089301670716120038480552023498570398(2, colorOuter)
	_CScript.S01181055763692645060762502349857(Vector4(a, c, a + viewportSize, c + viewportSize), GameInfoCircleShader)
end

IsEMPed = false

function SetIsEMPed(bIsEMPed)
	IsEMPed = bIsEMPed
end

local DegradationStepCount = nil
local HelmetCrackTextures = {}
local HelmetCrackOpacity, HelmetCrackDistortion, HelmetCrackDepth, HelmetCrackDebugAlbedoAlpha, HelmetCrackDebugDistortion, HelmetCrackDebugDepth, TestPMAlbedo, TestPMNormalHeight, HelmetCrackScene, HelmetCrackObject = nil
local CurrentO2 = 100
local CurrentState = 0
local BordersCrackStateCount = 0
local HelmetCrackState = {}
HelmetCrackSound = nil
local CurrentCenterCrackOffset = nil
local HelmetCracksRefreshRender = true

math.randomseed(_CScript.S09231836102136961342571202349857039())

local InitCrackTexturesShader = _EngineFuncs[292]([[
	float4 result = float4(0, 0, 0, 1);

	/*float2 scale = 2;
	float2 inverseScale = 1 / scale;
	float2 offset = 0.5;
	float2 newTexcoord = inverseScale * TexCoord + 0.5 - offset * inverseScale;
	result = FETCHCLAMP_B(tx0, newTexcoord);*/

	RETURN(result);
]])
local HelmetCrackShader = _EngineFuncs[292]([[
	//float2 scale = 0.6;
	//float2 inverseScale = 1 / scale;
	//float2 offset = vector0.xy;
	//float2 newTexcoord = inverseScale * TexCoord + 0.5 - offset * inverseScale;
	//float2 newTexcoord = TexCoord + 0.5 - offset;
	float4 sample = FETCHCLAMP_B(tx0, TexCoord);

	RETURN(sample);
]])

dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

Shader_Transp_Final = _EngineFuncs[292]([[
		float4 result = float4(0, 1, 1, 1);

		// Parallax new texcoord
		//float3 eyePositionWorld =  vector1.xyz;
		float2 newTexCoord = TexCoord; //SteepParallax(TexCoord, eyePositionWorld, PosNormale, WorldPos, 0.0125);

		// Samples
		float4 albedoAlpha = FETCH_B(tx0, newTexCoord);
		float2 distOffset = FETCH_B(tx2, newTexCoord).xy;

		// Glass dist
		float glassFactor = albedoAlpha.a;
		float2 glassDist = glassFactor * -20;

		// Cracks dist
		float cracksFactor = albedoAlpha.r;
		float2 cracksDist = distOffset * 50;

		// Result dist
		float2 distCoord = TargetCoord + /*glassDist +*/ cracksDist;
		float4 resultDist = LOAD(tx6, distCoord);

		// Glass spec
		float2 toneCoord = (float2)TargetCoord.xy * vector2.xy;
		float4 glowP = (FETCH_B(tx5, toneCoord));
		float specGlassFactor = pow(max(0, (glassFactor - cracksFactor)), 0.7);
		float4 specGlassGlow = pow(glowP, 0.969);
		float4 specGlass = specGlassGlow * specGlassFactor;

		// Crack spec
		float distCrackFactor = distOffset;
		float specCrackFactor = pow(distCrackFactor, 2);
		float4 specCrackGlow = pow(glowP, 0.5);
		float4 specCrack = specCrackFactor * specCrackGlow;

		// Dirty
		// float4 dirtyMap = FETCH_B(tx7, newTexCoord);
		// float dirtyFactor = pow(max(0, (glassFactor - cracksFactor)), 0.7);
		// float4 dirtyGlow = pow(glowP, 0.65);
		// float4 dirty = dirtyMap * dirtyFactor * dirtyGlow * glassFactor;

		// Diode alert 
		float3 diodeColor = FBX_vector0.xyz;
		float diodePow = FBX_vector0.w;
		float diodeFactor = pow(length(TexCoord - 0.5), diodePow);
		diodeFactor *= (specGlassFactor * 0.75  + specCrackFactor * 10);
		float3 diodeLight = diodeColor * diodeFactor*2;

		// Center fade
		//float distCenter = length(2 * (TexCoord.xy - 0.5));
		//float fadeFactor = pow(distCenter, 2);

		//result.rgb = resultDist * 5 + specGlass * 0.1 + diodeLight * 7 + specCrack * 0.1;
		//result.rgb *= (1 + 0 * fadeFactor);
		//float w = 2.5;
		//result /= w;

		result.rgb = resultDist + diodeLight + specCrack * 0.1;
		result.a = 1;

//result = 0;
//result.ra = fadeFactor * 1;
//result.rg = TargetCoord.xy * 0.01;
//result.a = 1;

		RETURN(result);
]], BumpCalc .. Parallax)
ShaderPS4 = _EngineFuncs[292]([[
	// Diode alert 
	float3 diodeColor = FBX_vector0.xyz;
	float diodeFactor = pow(length(TexCoord - 0.5), 1.5);
	float3 diodeLight = diodeColor * diodeFactor*2;
	float4 R = 0;
	R.rgb = diodeLight;
	RETURN(R);
]])
local NeedToInitCrackTextures = false
local IsHelmetCracksInit = false

function InitCrackTextures()
	NeedToInitCrackTextures = true
end

function PreloadCrackSystem()
	HelmetCrackScene = MEDIA_Preload("./DATA/Assets/UI/HUD/GlassFX.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")

	if PlatformIndex ~= 1 and PlatformIndex ~= 2 then
		HelmetCrackOpacity = MEDIA_Preload("W:" .. 1024 .. " H:" .. 1024 .. " B:3 T:0 Z:0 M:1 [HELMET_CRACKS_OPACITY" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
		HelmetCrackDistortion = MEDIA_Preload("W:" .. 1024 .. " H:" .. 1024 .. " B:3 T:0 Z:0 M:1 [HELMET_CRACKS_DISTORTION" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
		HelmetCrackDepth = MEDIA_Preload("W:" .. 1024 .. " H:" .. 1024 .. " B:3 T:0 Z:0 M:1 [HELMET_CRACKS_DEPTH" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")

		for i = 1, 1 do
			local crackTextures = {}

			for j = 1, 3 do
				local opacityPath = "./DATA/ASSETS/FX/HELMET_CRACKS/" .. "Crack" .. i .. "_0" .. j .. "_Opacity.PNG"
				local distortionPath = "./DATA/ASSETS/FX/HELMET_CRACKS/" .. "Crack" .. i .. "_0" .. j .. "_Distortion.PNG"
				local depthPath = "./DATA/ASSETS/FX/HELMET_CRACKS/" .. "Crack" .. i .. "_0" .. j .. "_Depth.PNG"
				local opacity = MEDIA_Preload(opacityPath)
				local distortion = MEDIA_Preload(distortionPath)
				local depth = MEDIA_Preload(depthPath)
				local stepTextures = {
					Opacity = opacity,
					Distortion = distortion,
					Depth = depth
				}
				crackTextures[j] = stepTextures
			end

			HelmetCrackTextures[i] = crackTextures
		end
	end
end

function InitCrackSystem()
	HelmetCrackObject = _EngineFuncs[272](HelmetCrackScene, "HELMET_CRACK")

	_FFILocalFuncs[102](HelmetCrackScene, -1, 2)

	if PlatformIndex ~= 1 and PlatformIndex ~= 2 then
		_CScript.S09141530780898188106153502349857039842514632(HelmetCrackScene, HelmetCrackObject, 0, 0, HelmetCrackOpacity)
		_CScript.S09141530780898188106153502349857039842514632(HelmetCrackScene, HelmetCrackObject, 0, 1, HelmetCrackDistortion)
		_CScript.S09141530780898188106153502349857039842514632(HelmetCrackScene, HelmetCrackObject, 0, 3, HelmetCrackDepth)
	end

	local bordersCount = 8
	local bordersCrackStepCount = 2
	local bordersCrackStateCount = bordersCount * bordersCrackStepCount
	local centerCrackStateCount = 3
	DegradationStepCount = bordersCrackStateCount + centerCrackStateCount
	BordersCrackStateCount = bordersCrackStateCount
	HelmetCrackSound = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039() .. "HelmetCrack")

	InitCrackTextures()

	IsHelmetCracksInit = true

	for l = 1, 3 do
		local lineTiles = {}

		for c = 1, 3 do
			local helmetCrackTile = {
				CrackID = 0,
				Step = 0
			}
			lineTiles[c] = helmetCrackTile
		end

		HelmetCrackState[l] = lineTiles
	end

	_CScript.S08720741047313012357786202349857039842514632527(HelmetCrackScene, true)

	if PlatformIndex == 1 or PlatformIndex == 2 then
		_CScript.S08620667089072943714790102349857039842514632527(HelmetCrackScene, HelmetCrackObject, ShaderPS4, Shader_Transp)
	end
end

function UpdatePreRenderCrackSystem(pivotMatrix)
	local matrix = pivotMatrix:Clone()
	local scaleMatrix = _FFILocalFuncs[147](Vector4(1.8, 1.8, 1, 1))
	matrix = scaleMatrix * matrix

	_CScript.S08550122798525662615856702349857039842514(HelmetCrackScene, HelmetCrackObject, matrix)

	if CurrentState > 0 then
		if PlatformIndex == 1 or PlatformIndex == 2 then
			AddFBXToScene(HelmetCrackScene)
		else
			AddFBXToScene_FinalDraw(HelmetCrackScene, Shader_Transp_Final)
		end
	end
end

function GetHelmetCrackBorderMinState()
	local currentBorderStep = 2

	for l = 1, 3 do
		for c = 1, 3 do
			if l ~= 2 or c ~= 2 then
				local helmetCrackTile = HelmetCrackState[l][c]
				currentBorderStep = math.min(currentBorderStep, helmetCrackTile.Step)
			end
		end
	end

	if currentBorderStep == 2 then
		return false
	else
		return currentBorderStep
	end

	return currentBorderStep
end

function DamageHelmetCrack()
	local currentBorderStep = GetHelmetCrackBorderMinState()
	local bordersAreFullyCracked = currentBorderStep == false

	if not bordersAreFullyCracked then
		local freeBorderTiles = {}

		for l = 1, 3 do
			local lines = {}

			for c = 1, 3 do
				if l ~= 2 or c ~= 2 then
					local helmetCrackTile = HelmetCrackState[l][c]

					if helmetCrackTile.Step == currentBorderStep then
						table.insert(freeBorderTiles, {
							LineIndex = l,
							ColumnIndex = c
						})
					end
				end
			end
		end

		local index = math.random(1, #freeBorderTiles)
		local tile = freeBorderTiles[index]
		local lineIndex = tile.LineIndex
		local columnIndex = tile.ColumnIndex

		if currentBorderStep == 0 then
			local crackID = math.random(1, 1)
			HelmetCrackState[lineIndex][columnIndex].CrackID = crackID
			HelmetCrackState[lineIndex][columnIndex].Step = 1
		else
			HelmetCrackState[lineIndex][columnIndex].Step = HelmetCrackState[lineIndex][columnIndex].Step + 1
		end
	end
end

function GetHelmetCrackBorderMaxState()
	local currentBorderStep = 0

	for l = 1, 3 do
		for c = 1, 3 do
			if l ~= 2 or c ~= 2 then
				local helmetCrackTile = HelmetCrackState[l][c]
				currentBorderStep = math.max(currentBorderStep, helmetCrackTile.Step)
			end
		end
	end

	if currentBorderStep == 0 then
		return false
	else
		return currentBorderStep
	end

	return currentBorderStep
end

function RepairHelmetCrack()
	local currentBorderStep = GetHelmetCrackBorderMaxState()
	local bordersAreFullyRepaired = currentBorderStep == false

	if bordersAreFullyRepaired then
		return
	end

	local centerIsFullyRepaired = HelmetCrackState[2][2].Step == 0

	if not centerIsFullyRepaired then
		local centerTile = HelmetCrackState[2][2]

		if centerTile.Step == 1 then
			HelmetCrackState[2][2].CrackID = 0
			HelmetCrackState[2][2].Step = 0
			CurrentCenterCrackOffset = nil
		else
			centerTile.Step = centerTile.Step - 1
		end
	else
		local freeBorderTiles = {}

		for l = 1, 3 do
			local lines = {}

			for c = 1, 3 do
				if l ~= 2 or c ~= 2 then
					local helmetCrackTile = HelmetCrackState[l][c]

					if helmetCrackTile.Step == currentBorderStep then
						table.insert(freeBorderTiles, {
							LineIndex = l,
							ColumnIndex = c
						})
					end
				end
			end
		end

		local index = math.random(1, #freeBorderTiles)
		local tile = freeBorderTiles[index]
		local lineIndex = tile.LineIndex
		local columnIndex = tile.ColumnIndex

		if currentBorderStep == 1 then
			HelmetCrackState[lineIndex][columnIndex].CrackID = 0
			HelmetCrackState[lineIndex][columnIndex].Step = 0
		else
			HelmetCrackState[lineIndex][columnIndex].Step = HelmetCrackState[lineIndex][columnIndex].Step - 1
		end
	end
end

MaxLife = 400

function SetHUDMaxLifeArmor(_MaxLife, _MaxArmor)
	MaxLife = _MaxLife or 400

	SetMaxLifeArmor(LifebarData, MaxLife, _MaxArmor or 400)
end

function UpdateHelmetCrack(newO2, isContinuous)
	if false then
		return
	end

	local deltaO2 = math.abs(newO2 - CurrentO2) * MaxLife
	CurrentO2 = newO2
	local criticalStepNormalized = 0.3
	local coeff = DegradationStepCount / (criticalStepNormalized - 1)
	local offset = DegradationStepCount
	local state = math.floor(math.min(coeff * (CurrentO2 - criticalStepNormalized) + offset, DegradationStepCount))

	if CurrentState == state then
		return
	end

	HelmetCracksRefreshRender = true
	local deltaState = state - CurrentState
	local deltaStateCount = math.abs(deltaState)

	if PlatformIndex ~= 1 and PlatformIndex ~= 2 then
		for i = 1, deltaStateCount do
			if deltaState > 0 then
				DamageHelmetCrack()
			elseif deltaState < 0 then
				RepairHelmetCrack()
			end
		end
	end

	if deltaState > 0 then
		local soundLevel = nil

		if deltaO2 > 200 then
			soundLevel = "SW_Helmet_Crack_Lvl3"
		elseif deltaO2 >= 100 then
			soundLevel = "SW_Helmet_Crack_Lvl3"
		elseif deltaO2 >= 40 then
			soundLevel = "SW_Helmet_Crack_Lvl2"
		else
			soundLevel = "SW_Helmet_Crack_Lvl1"
		end

		if not isContinuous and soundLevel then
			_CScript.S091018356426200983377963023498570(HelmetCrackSound, "SWG_O2_Level", soundLevel)
			_CScript.S089911207579056319704596023498570(HelmetCrackSound, "Play_Mc_Sfx_HelmetBreak")
		end
	elseif deltaState < 0 then
		-- Nothing
	end

	CurrentState = state
end

function GetTextureCrackOffset(line, column)
	local result = Vector4()

	if line == 1 then
		result.y = 0.15
	elseif line == 2 then
		result.y = 0.5
	elseif line == 3 then
		result.y = 0.75
	end

	if column == 1 then
		result.x = 0.2
	elseif column == 2 then
		result.x = 0.5
	elseif column == 3 then
		result.x = 0.75
	end

	if line == 2 and column == 2 then
		if CurrentCenterCrackOffset == nil then
			local minR = 0.4
			local maxR = 0.6
			local range = maxR - minR
			local x = math.random() * range + minR
			local y = math.random() * range + minR
			CurrentCenterCrackOffset = Vector4(x, y, 0, 0)
		end

		result = CurrentCenterCrackOffset
	end

	return result
end

function RenderHelmetCrackTextures()
	if PlatformIndex == 1 or PlatformIndex == 2 then
		return
	end

	_CScript.S0167054426215364986506080234985703984251("RenderHelmetCrackTextures")

	if NeedToInitCrackTextures then
		for map = 1, 3 do
			local rtt = nil

			if map == 1 then
				rtt = HelmetCrackOpacity
			elseif map == 2 then
				rtt = HelmetCrackDistortion
			else
				rtt = HelmetCrackDepth
			end

			_FFILocalFuncs[178](rtt)
			_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 1))
			_FFILocalFuncs[195]()
			_CScript.S01181055763692645060762502349857(Vector4(0, 0, 1024, 1024), InitCrackTexturesShader)
			_FFILocalFuncs[178]()
		end

		NeedToInitCrackTextures = false
	elseif IsHelmetCracksInit and HelmetCracksRefreshRender then
		for map = 1, 3 do
			local rtt = nil

			if map == 1 then
				rtt = HelmetCrackOpacity
			elseif map == 2 then
				rtt = HelmetCrackDistortion
			else
				rtt = HelmetCrackDepth
			end

			_FFILocalFuncs[178](rtt)
			_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 1))
			_CScript.S020217321934537662089901023498570398425146325278()
			_FFILocalFuncs[195]()

			for l = 1, 3 do
				for c = 1, 3 do
					local offset = GetTextureCrackOffset(l, c)
					local state = HelmetCrackState[l][c]
					local crackID = state.CrackID
					local step = state.Step

					if step > 0 then
						if map == 1 then
							source = HelmetCrackTextures[crackID][step].Opacity
						elseif map == 2 then
							source = HelmetCrackTextures[crackID][step].Distortion
						else
							source = HelmetCrackTextures[crackID][step].Depth
						end

						local size = 716.8
						local halfSize = size * 0.5
						offset = offset * 1024
						offset.x = offset.x - halfSize
						offset.y = offset.y - halfSize

						_CScript.S089301670716120038480552023498570398(0, offset)
						_CScript.S0891183274272391766701500234985703984(0, source)
						_CScript.S01181055763692645060762502349857(Vector4(offset.x, offset.y, offset.x + size, offset.y + size), HelmetCrackShader)
					end
				end
			end

			_CScript.S02071769971596940578820602349857039842514()
		end

		_FFILocalFuncs[178]()

		HelmetCracksRefreshRender = false
	end

	_CScript.S00811662285112949213103702349857039842()
end

local ElectricShader = _EngineFuncs[292]([[
	float time = FBX_vector0.x;
	float speed = 0.5;
	float tiling = 5;

	// low frequencies
	float2 txc = TexCoord.xy * 0.0065 * tiling + float2(1, 1) * time * 0.000014 * speed;
	float low = FETCH_B(tx0, txc);
	float sum = low;
	txc = TexCoord.xy * 0.0075 * tiling + float2(-0.15, 0.75) * time * 0.00002 * speed;
	sum += 0.5 * FETCH_B(tx0, txc);

	// hight frequencies
	txc = TexCoord.xy * 0.01 * tiling + float2(-0.38, -0.4) * time * 0.00015 * speed;
	sum += 0.4 * FETCH_B(tx0, txc);
	txc = TexCoord.xy * 0.03 * tiling + float2(0.1, -0.2) * time * 0.0002 * speed;
	sum += 0.35 * FETCH_B(tx0, txc);
	sum /= (1 + 0.5 + 0.4 + 0.35);

	float4 R = pow(1 - (2 * abs(sum - 0.5)), 30);
	R = pow(R, 3);
	R *= float4(0.1, 0.1, 1, 1);
	float4 burst = R * pow(low, 4);
	R = R * 0.5 + burst * 15;
	
	R.a = length(R.rbg);

	// radial mask
	float mask = saturate(2 * (0.5 - length(float2(TexCoord.x, TexCoord.y * 1.3) - 0.5)));
	mask = pow(1 - mask, 12);
	R *= 30;
	R *= mask;
	//R = 1 - mask;
	//R.a = mask * 2;
	RETURN(R);
]])

function PreloadHUDFX()
	GlassFXScene = MEDIA_Preload("./DATA/Assets/UI/HUD/GlassFX.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "GlassFX]UNIC")
	GlassFXOutScene = MEDIA_Preload("./DATA/Assets/UI/HUD/GlassFXOUT.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "GlassFX]UNIC")
	DirtyMask = MEDIA_Preload("./DATA/Assets/Characters/Textures/Helmet_DIRT_Transparency.png")
	ELECTRIC_NOISE = MEDIA_Preload(".\\DATA\\MAPS\\noise_2d.png")
	ExplosionTxt = MEDIA_Preload("DATA/Assets/FX/Explosions/Fire03/xFire3.txa")

	PreloadFeedback3D()
end

function InitHUDFX()
	HUDFX_objectIDX = _EngineFuncs[272](GlassFXScene, "HELMET_CRACK")
	HUDFX_OUT_objectIDX = _EngineFuncs[272](GlassFXOutScene, "HELMET_CRACK_OUT")

	_CScript.S09141530780898188106153502349857039842514632(GlassFXScene, HUDFX_objectIDX, 0, 0, ELECTRIC_NOISE)
	_CScript.S09141530780898188106153502349857039842514632(GlassFXOutScene, HUDFX_OUT_objectIDX, 0, 0, ExplosionTxt)

	local shaderRef = _EngineFuncs[357](LastParallelRender, "GetShaderTransparencySpecial")

	_FFILocalFuncs[105](GlassFXScene, HUDFX_objectIDX, 1)
	_CScript.S08620667089072943714790102349857039842514632527(GlassFXScene, HUDFX_objectIDX, ElectricShader, shaderRef)
	_FFILocalFuncs[105](GlassFXOutScene, HUDFX_OUT_objectIDX, 1)
	_CScript.S08620667089072943714790102349857039842514632527(GlassFXOutScene, HUDFX_OUT_objectIDX, ExplosionShader, shaderRef)
	_CScript.S08720741047313012357786202349857039842514632527(GlassFXScene, true)
	_CScript.S08720741047313012357786202349857039842514632527(GlassFXOutScene, true)

	ExplosionTxtSize = _CScript.S0870067317036919463492260234985703984251463252784(ExplosionTxt)

	InitFeedback3D()
end

function UpdateHUDFX(PivotMatrix)
	local matrix = PivotMatrix:Clone()
	local scaleMatrix = _FFILocalFuncs[147](Vector4(1.8, 1.8, 1, 1))
	matrix = scaleMatrix * matrix

	_CScript.S08550122798525662615856702349857039842514(GlassFXScene, HUDFX_objectIDX, matrix)
	_CScript.S08550122798525662615856702349857039842514(GlassFXOutScene, HUDFX_OUT_objectIDX, matrix)

	if IsEMPed then
		_FFILocalFuncs[213](GlassFXScene, HUDFX_objectIDX, 0, Vector4(_CScript.S09231836102136961342571202349857039() % 100000, 1, 0, 1))
		AddFBXToScene_Overlay_Transparency(GlassFXScene, 1)
	end

	if HUDExplosionTimer > 0 then
		local idx = (1 - HUDExplosionTimer / HUDExplosionLifetime) * ExplosionTxtSize

		_FFILocalFuncs[213](GlassFXOutScene, HUDFX_OUT_objectIDX, 0, Vector4(idx, 1, 0, 1))
		AddFBXToScene_Overlay_Transparency(GlassFXOutScene, 1)

		HUDExplosionTimer = HUDExplosionTimer - _CScript.S0920048163272665575829650234985703984()
	end
end

ExplosionShader = _EngineFuncs[292]([[
	float4 tx = FETCH3_B(tx0, float3(TexCoord * 1, FBX_vector0.x));
	float4 R = tx;

	// radial mask
	float mask = saturate(2 * (0.5 - length(float2(TexCoord.x, TexCoord.y * 1.3) - 0.5)));
	mask = pow(1 - mask, 6);
	R.rgb *= 5;
	R *= mask;

	R *= float4(1, 0.5, 0.1, 1);
	R.a = 0;

	RETURN(R);
]])
HUDExplosionTimer = -1
HUDExplosionLifetime = 500

function LaunchExplosionFX()
	HUDExplosionTimer = HUDExplosionLifetime
end

local DiodeAlertBlinkState = false
local DiodeAlertNeedReinit = false
local DiodeAlertFrequency = 0
local DiodeAlertHalfFrequency = false
local DiodeAlertColor = Vector4(0, 0, 0, 1)

function UpdateDiodeAlert(newO2)
	if newO2 > 0.5 then
		DiodeAlertBlinkState = false

		return
	end

	DiodeAlertBlinkState = true
	DiodeAlertNeedReinit = true
	DiodeAlertHalfFrequency = false

	if newO2 < 0.2 then
		DiodeAlertColor = Vector4(1, 0, 0, 1)
		DiodeAlertFrequency = 0.5
	else
		DiodeAlertFrequency = 0.7
		DiodeAlertColor = Vector4(0, 0, 0, 1)
		DiodeAlertHalfFrequency = true
	end
end

function UpdateDiodeAlertLight()
	if DiodeAlertBlinkState then
		local CamProxy = _EngineFuncs[352](CAMERA, 0)

		if not CamProxy then
			return
		end

		local pivotMatrix = CamProxy.HeadtoCameraMat * CamProxy.CameraMat
		local position = pivotMatrix.T + pivotMatrix.K * -10
		local blinkFactor = 1
		local tone = TONEMAP_GetSoftStat() * 10
		local diodePow = 1.5

		if not INPUT_IsVR() then
			tone = TONEMAP_GetSoftStat() * 7
			diodePow = 1.3888888888888886 * RL_GetGlobalFocaleFactor() + 0.7305555555555558
		end

		local color = tone * DiodeAlertColor * blinkFactor * 0.45

		_EngineFuncs[359](GRAPHICLISTS, "AddLight", 2, Vector4(), position, color, 30, false, false)

		local value = tone * DiodeAlertColor * blinkFactor * 0.45
		value.w = diodePow

		_CScript.S0863045077501208287361270234985703984251(HelmetCrackScene, 0, value)
	elseif DiodeAlertNeedReinit then
		_CScript.S0863045077501208287361270234985703984251(HelmetCrackScene, 0, Vector4(0, 0, 0, 1))

		DiodeAlertNeedReinit = false
	end
end

local LifeSystemScene, LifeSystemRootObject, LifeSystemSupportScene, LifeSystemSupportRootObject, LifeSystemTexture, LifeSystemTextureToReplace = nil
local TargetO2 = 1
local CurrentAlpha = 0
local PlayTransition = false
local TransitionTimeStart = 0

function SetTargetO2(targetO2)
	TargetO2 = targetO2
	PlayTransition = true
	TransitionTimeStart = _CScript.S09231836102136961342571202349857039()
end

function PreloadLifeSystemLight()
	LifeSystemScene = MEDIA_Preload("./DATA/ASSETS/CHARACTERS/HELMET_LIFESYSTEM.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")

	_CScript.S04430930300979720401074802349857(LifeSystemScene)

	LifeSystemSupportScene = MEDIA_Preload("./DATA/ASSETS/CHARACTERS/HELMET_LIFESYSTEMSUPPORT.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")

	_CScript.S04430930300979720401074802349857(LifeSystemSupportScene)

	LifeSystemTexture = MEDIA_Preload("W:16 H:16 B:3 T:0 Z:0 M:1 [LIFESYSTEM" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	LifeSystemTextureToReplace = MEDIA_Preload("./DATA/ASSETS/CHARACTERS/TEXTURES/HELMET_LIFESYSTEM.FBM/LIFESYSTEM.PNG")
end

function InitLifeSystemLight()
	LifeSystemRootObject = _EngineFuncs[272](LifeSystemScene, "LIFE_SYSTEM")
	LifeSystemSupportRootObject = _EngineFuncs[272](LifeSystemSupportScene, "LIFE_SYSTEM_SUPPORT")
	local result = _CScript.S0850075043617289165064050234985703984251(LifeSystemScene, LifeSystemTextureToReplace, LifeSystemTexture)
end

function UpdatePreRenderLifeSystemLight(pivotMatrix)
	_CScript.S08550122798525662615856702349857039842514(LifeSystemScene, LifeSystemRootObject, pivotMatrix)
	_CScript.S08550122798525662615856702349857039842514(LifeSystemSupportScene, LifeSystemSupportRootObject, pivotMatrix)

	local currentAlpha = CurrentAlpha
	local currentTime = _CScript.S09231836102136961342571202349857039()

	if PlayTransition then
		local animTime = currentTime - TransitionTimeStart
		local animTimeNormalized = animTime / 100
		local offset = Curve2D_Clamped(TargetO2, {
			{
				0,
				1,
				-3.13
			},
			{
				0.191,
				0.999,
				-3.174
			},
			{
				0.299,
				0.496,
				-1.685
			},
			{
				1,
				0,
				0
			}
		})

		if animTimeNormalized > 1 then
			CurrentAlpha = offset
			PlayTransition = false
		else
			CurrentAlpha = Curve2D_Clamped(animTimeNormalized, {
				{
					0,
					0,
					1
				},
				{
					0.01,
					0.998,
					-2.009
				},
				{
					0.067,
					0.499,
					-6.153
				},
				{
					0.151,
					0.25,
					-0.858
				},
				{
					1,
					0,
					0
				}
			}) + offset
		end
	end

	local isCritical = TargetO2 < 0.2

	if isCritical then
		local factor = math.cos(2 * math.pi * 3 * 0.001 * currentTime) * 0.5
		currentAlpha = 0.5 + factor
	end

	AddFBXToScene_Overlay_Transparency(LifeSystemScene, 1)
end

local FontShaderForDialogBox = _EngineFuncs[292]("\tfloat4 ReturnColor = FETCH_B(tx0,TexCoord).w * vector0.bgra;\n    RETURN(ReturnColor);\n", DIALOG_HEADER)
local TEXTSCREEN_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_TEXTSCREEN.LUA")
local Screens = {}
local FontMediaIndex = nil

function PreloadScreens()
	FontMediaIndex = MEDIA_Preload(Font_ToString(FONTS.HUD))
end

function UpdateScreens(CameraMat, HeadMat)
	local dt = _CScript.S0920048163272665575829650234985703984()

	for _, screen in pairs(Screens) do
		if screen.IsOn then
			local relativeMat = nil

			if screen.RelativeMode == 1 then
				relativeMat = HeadMat
			elseif screen.RelativeMode == 2 then
				relativeMat = CameraMat
			end

			local finalRelativeMat = relativeMat

			if screen.Lag > 0 then
				local previousRelativeMat = _FFILocalFuncs[150](_EngineFuncs[285](screen.Scene, screen.Object))
				local previousQuat = _FFILocalFuncs[136](previousRelativeMat)
				local targetQuat = _FFILocalFuncs[136](relativeMat)
				local lagQuat = _FFILocalFuncs[138](previousQuat, targetQuat, dt / (screen.Lag * 1000))
				finalRelativeMat = _FFILocalFuncs[152](lagQuat)
				finalRelativeMat.T = relativeMat.T
			end

			local appearFactor = 1 - screen.AppearTimer / 500
			local localMatrix = screen.LocalMatrix:Clone()
			localMatrix.T = Vector4(localMatrix.T.x, localMatrix.T.y, _CScript.S026414473385570074520150023498(0, localMatrix.T.z, appearFactor^3))
			screen.AppearTimer = math.max(0, screen.AppearTimer - _CScript.S0920048163272665575829650234985703984())

			if screen.DisapearTimer then
				if screen.DisapearTimer <= 0 then
					screen.IsOn = false
				end

				local disappearFactor = 1 - screen.DisapearTimer / 500
				screen.DisapearingTransparency = _CScript.S026414473385570074520150023498(Vector4(1, 1, 1, 0.8).w, 0, disappearFactor)
				screen.DisapearTimer = math.max(0, screen.DisapearTimer - _CScript.S0920048163272665575829650234985703984())
			end

			screenMat = localMatrix * finalRelativeMat
			screenMat.I = screenMat.I * screen.Size
			screenMat.J = screenMat.J * screen.Size

			if screen.DialogBox then
				screen.DialogBox.MatrixOffset.T.z = 1000 * (1 - appearFactor) + screen.DialogBox.PositionOffset.z
				screen.DialogBox.MatrixOffset.T.y = -200 * (1 - appearFactor) + screen.DialogBox.PositionOffset.y
				screen.DialogBox.Transparency = screen.DisapearingTransparency * screen.Transparency

				ADD_DialogBox(screen.DialogBox, 10)
			end

			_CScript.S08550122798525662615856702349857039842514(screen.Scene, screen.Object, screenMat)
			AddFBXToScene_UI_Transparency(screen.Scene, screen.DisapearingTransparency * screen.Transparency, nil, true)
		end
	end
end

function CreateNewScreen(size, position, relativeMode, timelag, optionalFontMediaIndex)
	local screen_id = #Screens + 1
	local screen_Scene = _CScript.S0425050575272361228949370234985703984251463("2 2 1 [HUD_SCREEN" .. screen_id .. "] MODEL")

	_CScript.S08720741047313012357786202349857039842514632527(screen_Scene, true)

	local screen_Object = 0
	local textureToReplace = "W:16 H:16 M:1 B:4 T:0 Z:0 D:1 C:FFFFFFFF [stock] VOID"
	local matrix = Matrix()
	position.w = 1
	matrix.T = position
	local defaultBackgroundColor = Vector4(0, 0, 0, 0)
	local textColor = Vector4(1, 1, 1, 0.8):Clone()
	textColor.w = 1
	local textureSize = Vector2(16, 16) * 64
	local textScreenID = _EngineFuncs[359](TEXTSCREEN_MANAGER, "CreateScreen", textureSize, optionalFontMediaIndex or FontMediaIndex, defaultBackgroundColor, textColor, nil, true)
	local screenInstanceID = _EngineFuncs[359](TEXTSCREEN_MANAGER, "ApplyScreenOn", textScreenID, nil, screen_Scene, 0, textureToReplace, 1)

	_EngineFuncs[356](TEXTSCREEN_MANAGER, "SetScreenIsOn", textScreenID, true)

	Screens[screen_id] = {
		IsOn = false,
		Transparency = 1,
		AppearTimer = 0,
		Scene = screen_Scene,
		Object = screen_Object,
		TextScreenID = textScreenID,
		InstanceID = screenInstanceID,
		LocalMatrix = matrix,
		Size = size,
		Lag = timelag or 0,
		RelativeMode = relativeMode or 1,
		Texts = {},
		DisapearingTransparency = Vector4(1, 1, 1, 0.8).w
	}
	local positionOffset = Vector4((position.x - 50) * 10, (position.y - 50) * 10, (position.z + 50) * 13, 0)
	local matrix = Matrix():Clone()
	matrix.T.x = positionOffset.x
	matrix.T.y = positionOffset.y
	matrix.T.z = positionOffset.z
	Screens[screen_id].DialogBox = {
		RoundBorderRadius = 35,
		Class = "TypeGroup_V",
		AllowInteraction = false,
		Id = "Screen" .. screen_id,
		Color = Vector4(0, 0, 0, 0),
		ExtendBorder = Vector4(20, 20, 0, 0) * 2,
		MatrixOffset = matrix:Clone(),
		PositionOffset = positionOffset:Clone(),
		OptionalFontIndex = optionalFontMediaIndex,
		SubContents = {}
	}
	Screens[screen_id].TextID2SubContentIndex = {}

	return screen_id
end

function ScreenAppearFromBehind(screenID, soundOverride)
	local screen = Screens[screenID]
	soundOverride = soundOverride or "Play_UI_Hud_MatchStart"

	if soundOverride ~= "" then
		_EngineFuncs[356](SOUND_MANAGER, "LaunchSoundOnPlayer", soundOverride)
	end

	screen.AppearTimer = 500
	screen.DisapearTimer = nil
	screen.DisapearingTransparency = Vector4(1, 1, 1, 0.8).w
	screen.IsOn = true
end

function DestroyScreen(screenId)
	local screen = Screens[screenId]

	_EngineFuncs[359](TEXTSCREEN_MANAGER, "DestroyScreen", screen.TextScreenID, screen.InstanceID)
	_EngineFuncs[296](screen.Scene)

	Screens[screenId] = nil
end

function ScreenFadeDisappear(screenID)
	local screen = Screens[screenID]
	screen.DisapearTimer = 500
end

function ScreenAppear(screenID)
	local screen = Screens[screenID]
	screen.AppearTimer = 0
	screen.DisapearTimer = nil
	screen.DisapearingTransparency = Vector4(1, 1, 1, 0.8).w
	screen.IsOn = true
end

function ScreenDisappear(screenID)
	local screen = Screens[screenID]
	screen.DisapearTimer = 0
	screen.IsOn = false
end

function ScreenSetTransparency(screenID, transparency)
	local screen = Screens[screenID]
	screen.Transparency = transparency
end

function ScreenAddText(screenId, text, color, pos, effects)
	local screen = Screens[screenId]
	pos = pos or Vector2(0.5, 0.5)
	local textID = _EngineFuncs[359](TEXTSCREEN_MANAGER, "AddText", screen.TextScreenID, pos, text, nil, color, nil, effects)
	screen.Texts[textID] = {
		Color = color
	}
	screen.DisapearTimer = nil
	screen.DisapearingTransparency = Vector4(1, 1, 1, 0.8).w

	if screen.DialogBox then
		screen.DialogBox.SubContents[#screen.DialogBox.SubContents + 1] = {
			Class = "TypeGroup",
			Color = Vector4(0, 0, 0, 0),
			ExtendBorder = Vector4(0, 0, 0, 0),
			SubContents = {
				{
					Scale = 1,
					Class = "TypeText",
					Text = "" .. (text or ""),
					Color = color or screen.TextColor or Vector4(1, 1, 1, 0.8),
					Font = screen.DialogBox.OptionalFontIndex or FontMediaIndex,
					Shader = FontShaderForDialogBox
				}
			}
		}
		screen.TextID2SubContentIndex[textID] = #screen.DialogBox.SubContents
	end

	return textID
end

function ScreenSetText(screenID, textID, text, color)
	local screen = Screens[screenID]

	if color then
		screen.Texts[textID].Color = color

		_EngineFuncs[359](TEXTSCREEN_MANAGER, "SetColor", screen.TextScreenID, textID, color)
	end

	screen.DisapearTimer = nil
	screen.DisapearingTransparency = Vector4(1, 1, 1, 0.8).w

	_EngineFuncs[359](TEXTSCREEN_MANAGER, "SetTextValue", screen.TextScreenID, textID, text)

	if screen.DialogBox then
		local index = screen.TextID2SubContentIndex[textID]

		if index then
			screen.DialogBox.SubContents[index].SubContents[1].Text = "" .. (text or "")

			if color then
				screen.DialogBox.SubContents[index].SubContents[1].Color = color
			end
		end
	end
end

function ScreenSetTextEffectCallback(screenID, textID, callbackInfo)
	local screen = Screens[screenID]

	if screen.DialogBox then
		local index = screen.TextID2SubContentIndex[textID]

		if index then
			screen.DialogBox.SubContents[index].EffectCallback = callbackInfo
		end
	end
end

local MAN_CARD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_CARD.LUA")

function ScreenAddPlayerCard(screenId, playercardid, color)
	local screen = Screens[screenId]

	if screen.DialogBox then
		TextureIndex = _EngineFuncs[357](MAN_CARD, "GetCardTexture", playercardid)
		screen.DialogBox.SubContents[#screen.DialogBox.SubContents + 1] = {
			Class = "TypeImage",
			Scale = 1,
			Image = TextureIndex,
			Color = color or Vector4(1, 1, 1, 1)
		}

		return #screen.DialogBox.SubContents
	end

	return 0
end

function ScreenSetPlayerCard(screenId, imageId, playercardid, color)
	local screen = Screens[screenId]

	if screen.DialogBox and imageId and imageId <= #screen.DialogBox.SubContents then
		screen.DialogBox.SubContents[imageId].Image = _EngineFuncs[357](MAN_CARD, "GetCardTexture", playercardid)

		if color then
			screen.DialogBox.SubContents[imageId].Color = color
		end
	end
end

function ScreenSetTextScale(screenID, textID, size)
	local screen = Screens[screenID]

	_EngineFuncs[359](TEXTSCREEN_MANAGER, "SetElementScale", screen.TextScreenID, textID, size)

	screen.DisapearTimer = nil
	screen.DisapearingTransparency = Vector4(1, 1, 1, 0.8).w

	if screen.DialogBox then
		local index = screen.TextID2SubContentIndex[textID]

		if index then
			screen.DialogBox.SubContents[index].SubContents[1].Scale = size
		end
	end
end

function ScreenSetHorizontal(screenID)
	local screen = Screens[screenID]

	if screen.DialogBox then
		screen.DialogBox.Class = "TypeGroup_H"
	end
end

local IsEditorMode = false

function PreloadAI()
	WORLDIA = MEDIA_Preload(".\\LUA\\WORLD_AI.LUA")

	PreloadCrackSystem()
	PreloadGameInfos()
	PreloadScreens()
	PreloadHUDFX()
	PreloadEquipmentSlots()

	return MediasToPreload
end

function InitAI(object)
	this = object

	InitCrackSystem()
	InitGameInfos()
	OnLuaEnd(function ()
		_CScript.S089514360032763546075073023498570398(HelmetCrackSound)
	end)
	InitHUDFX()
	InitEquipmentSlots()
	_EngineFuncs[377](175, "UpdateAI", 2147483648.0)
	_EngineFuncs[377](7, "Render")
	_EngineFuncs[377](51, "UpdateCamMatrix")
	_EngineFuncs[377](202, "OnLocalPlayerSpawned")
	_EngineFuncs[377](264, "OnLanguageChanged")
end

function UpdateAI()
	updateHudGlobalOffset()

	local CamProxy = _EngineFuncs[352](CAMERA, 0)

	if not CamProxy then
		return
	end

	IsEditorMode = not CamProxy or not CamProxy.IsGameMode

	if IsEditorMode then
		return
	end

	local pivotMatrix = CamProxy.HeadtoCameraMat * CamProxy.CameraMat

	if ACTIVATE_AR_HUD then
		UpdateLifeSystem()
	end

	UpdateDiodeAlertLight()
	UpdateGameInfos()
	UpdatePreRenderGameInfos(pivotMatrix)
	UpdateEquipmentSlotsLogic()
	UpdateEquipmentSlotsMatrix(pivotMatrix)
	UpdatePreRenderCrackSystem(pivotMatrix)
	UpdateHUDFX(pivotMatrix)

	if not LocalScreenMat then
		UpdateLocalScreenMat(pivotMatrix, CamProxy.CameraMat)
	else
		local IRLmat = LocalScreenMat * CamProxy.CameraMat

		UpdateScreens(IRLmat, pivotMatrix)
	end
end

function OnLanguageChanged()
	LOC_CleanCache()

	NeedToRenderScoreTitle = true
	NeedToRenderDetectionMessage = true
	NeedToRenderLeftScore = true
end

function Render()
	if IsEditorMode then
		return
	end

	RenderHelmetCrackTextures()
	RenderGameInfos()
	RenderNewLifebar()
	WIDGET_UpdateWidgetsToRender()
end

function UpdateCamMatrix()
	local CamProxy = _EngineFuncs[352](CAMERA, 0)

	if not CamProxy then
		return
	end

	local pivotMatrix = CamProxy.HeadtoCameraMat * CamProxy.CameraMat

	UpdateFeedback3D(pivotMatrix)
end

function UpdateLocalScreenMat(headMat, cameraMat)
	if headMat == nil then
		local CamProxy = _EngineFuncs[352](CAMERA, 0)

		if not CamProxy then
			return
		end

		cameraMat = CamProxy.CameraMat
		headMat = CamProxy.HeadtoCameraMat * cameraMat
	end

	local playerLua = _EngineFuncs[352](WORLDIA, 44)

	if playerLua then
		local torsocol = _EngineFuncs[352](playerLua, 12)

		if torsocol then
			local torsoMat = _FFILocalFuncs[78](torsocol)
			torsoMat.T = torsoMat.T + Vector4(0, 0, 60)
			local refForward = headMat.K:Clone()
			refForward.z = 0

			refForward:Normalize()

			local refMat = _FFILocalFuncs[145](Vector4(0, 0, 1, 0), refForward, headMat.T)
			LocalScreenMat = refMat * _FFILocalFuncs[159](cameraMat)
		end
	end
end

function UpdateLifeStateFeedback(lifeRatio, armorRatio, isContinuous, isLife, bNoAnim)
	UpdateHelmetCrack(lifeRatio, isContinuous)
	UpdateDiodeAlert(lifeRatio)
	SetLifebarRatio(lifeRatio, armorRatio, isLife, bNoAnim)
end

function HideHelmetCracks(Hide)
	Hide = Hide or false

	_FFILocalFuncs[103](HelmetCrackScene, HelmetCrackObject, Hide)
end

function SetForceShowGameInfos(Value)
	ForceShowGameInfos = Value
end

PulseTimerLifetime = -1
PulseTimerTime = -1
PulseTimerAmplitude = 2

function PulseTimer(Amplitude, Time)
	PulseTimerTime = Time or 800
	PulseTimerLifetime = PulseTimerTime
	PulseTimerAmplitude = Amplitude or 2
end

function LaunchFeedbackCentral()
	CentralInfoScale = 225
end

CurrentDetectionType = 0
CurrentDetectionParams = nil
PulseDetectionLifetime = -1
PulseDetectionAmplitude = 3
local IconVisual = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/HUD/HUD_visible_256_noborder.png")
local IconShot = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/HUD/HUD_shot_256_noborder.png")
local IconBoost = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/HUD/HUD_boost_256_noborder.png")
local IconSonar = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/HUD/HUD_sonar_256_noborder.png")
local IconKing = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/HUD/HUD_king_256_noborder.png")

function PulseDetection(Type, params)
	CurrentDetectionType = Type
	CurrentDetectionParams = params
	local iconMedia = nil

	if Type == 3 then
		iconMedia = IconVisual
	elseif Type == 2 then
		iconMedia = IconBoost
	elseif Type == 1 then
		iconMedia = IconShot
	elseif Type == 4 then
		iconMedia = IconSonar
		local playerLua = _EngineFuncs[352](WORLDIA, 44)

		if playerLua then
			local playerSndId = _EngineFuncs[357](playerLua, "this", "SndID")

			if playerSndId then
				_CScript.S089911207579056319704596023498570(playerSndId, "Play_Mc_Sfx_SonarHit")
			end
		end
	elseif Type == 5 then
		iconMedia = IconKing
	end

	if not iconMedia then
		return
	end

	_CScript.S09141530780898188106153502349857039842514632(GameInfosScene, DetectionIconObject, 0, 0, iconMedia)

	if DetectionAlpha <= 0 then
		PulseDetectionLifetime = 800

		_CScript.S089911207579056319704596023498570(GameInfoSND, "Play_UI_Mc_Detected")
	end

	PulseDetectionAmplitude = 3
	DetectionAlpha = 1
	StopDetectionFeedbackTimer = -1
	PulseDetectionCosStartTime = -1
end

STOP_DETECTION_FEEDBACK_LIFETIME = 600
StopDetectionFeedbackLifetime = -1
StopDetectionFeedbackTimer = -1

function StopDetectionFeedback()
	StopDetectionFeedbackLifetime = STOP_DETECTION_FEEDBACK_LIFETIME

	if CurrentDetectionParams then
		StopDetectionFeedbackLifetime = CurrentDetectionParams.Time.y
	end

	StopDetectionFeedbackTimer = StopDetectionFeedbackLifetime
	CurrentDetectionType = 0
	CurrentDetectionParams = nil
end

LIFEBAR_FADE_IN_TIME_MS = 250
HUDIsInvincible = false
FadeInLifebarTimer = -1

function SetInvincibilityState(IsInvincible)
	SetInvincibleFeedback(LifebarData, IsInvincible)

	if HUDIsInvincible and not IsInvincible then
		FadeInLifebarTimer = LIFEBAR_FADE_IN_TIME_MS
	end

	HUDIsInvincible = IsInvincible
end

function GetLifebarData()
	return LifebarData
end

function SetHudGlobalOffset(offset)
	HudGlobalOffset = (HudGlobalOffset or Vector4()) + offset:Normalize(true) * 2.5
	local maxnorm = math.min(HudGlobalOffset:Norm(), 5)
	HudGlobalOffset = HudGlobalOffset:Normalize(true) * maxnorm
end

function updateHudGlobalOffset()
	if HudGlobalOffset then
		local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		HudGlobalOffset = HudGlobalOffset * 0.95^dtfactor

		if HudGlobalOffset:Norm() < 0.01 then
			HudGlobalOffset = nil
		end
	end
end

HUD_SLOT_CooldownIconPath = "./DATA/Assets/UI/INTELS/Intel_Gun/Surprise/Icon_Gun_Load_Surprise.png"
HUD_SLOT_CornerUpEdgePath = "./DATA/Assets/UI/HUD/HUD_EquipmentCornerUp_Edge.png"
HUD_SLOT_CornerUpBackgroundPath = "./DATA/Assets/UI/HUD/HUD_EquipmentCornerUp_Background.png"
HUD_SLOT_CornerDownEdgePath = "./DATA/Assets/UI/HUD/HUD_EquipmentCornerDown_Edge.png"
HUD_SLOT_CornerDownBackgroundPath = "./DATA/Assets/UI/HUD/HUD_EquipmentCornerDown_Background.png"
HUD_SLOT_HelmetUpEdgePath = "./DATA/Assets/UI/HUD/HUD_HelmetUp_Edge.png"
HUD_SLOT_HelmetUpBackgroundPath = "./DATA/Assets/UI/HUD/HUD_HelmetUp_Background.png"
HUD_SLOT_BoostEdgePath = "./DATA/Assets/UI/HUD/HUD_Boost_Edge.png"
HUD_SLOT_BoostGaugePath = "./DATA/Assets/UI/HUD/HUD_Boost_Gauge.png"
HUD_SLOT_ForbiddenIconPath = "./DATA/Assets/UI/RedCross.png"
EquipmentSlotRootWidget = nil
EquipmentSlots = {}
local FbxSideAngleOffset = math.pi
local FbxSideTransfoMatrixBySide = {
	_FFILocalFuncs[125](Vector4(0, -math.pi - FbxSideAngleOffset, 0)),
	_FFILocalFuncs[125](Vector4(0, FbxSideAngleOffset, 0))
}
local IconUngrabbedAxisAngleBySide = {
	Vector4(0, 0, -0.35),
	Vector4(0, 0, 0.35)
}
local IconGrabbedAxisAngleBySide = {
	Vector4(0, 0, 0.15),
	Vector4(0, 0, -0.15)
}
HudEllipsoidTransfoMatrix = _FFILocalFuncs[125](Vector4(1, 0, 0) * math.pi * -0.5) * _FFILocalFuncs[125](Vector4(0, 1, 0) * math.pi * 0.5)

function HudTransformPolarCoordToMatrix(angleAroundJ, angleAroundI)
	local matrix = Matrix()

	if angleAroundI < 0 then
		matrix = _FFILocalFuncs[153](matrix, "J", -angleAroundJ)
		matrix = _FFILocalFuncs[153](matrix, "I", angleAroundI)
	else
		matrix = _FFILocalFuncs[153](matrix, "I", angleAroundI)
		matrix = _FFILocalFuncs[153](matrix, "J", -angleAroundJ)
	end

	local scale = 1
	matrix.T.x = math.cos(angleAroundI) * math.cos(-angleAroundJ) * 55 * scale
	matrix.T.y = math.cos(angleAroundI) * math.sin(-angleAroundJ) * 50 * scale
	matrix.T.z = math.sin(angleAroundI) * 40 * scale
	matrix.T = HudEllipsoidTransfoMatrix * matrix.T

	return matrix
end

function HudRenderDebugEllipsoid(parentMatrix, color)
	local rowRange = math.pi * 0.5
	local colRange = math.pi * 0.5
	local rowStart = -rowRange * 0.5
	local colStart = -colRange * 0.5
	local rowCount = 20
	local colCount = 20
	local rowAngleOffset = rowRange / rowCount
	local colAngleOffset = colRange / colCount
	local row = 0

	while rowCount >= row do
		local col = 0

		while colCount >= col do
			local matrix = HudTransformPolarCoordToMatrix(colStart + col * colAngleOffset, rowStart + row * rowAngleOffset)
			local position = parentMatrix * matrix.T
			position.w = 0

			RenderDebugSphere(position, 0.25, color)

			col = col + 1
		end

		row = row + 1
	end
end

function NewEquipmentSlot(slotId, sideId, isUp, defaultPolarPosition, switchPolarPosition, imageScale, zOffset)
	local self = {}

	function self.RenderDebugSlotBox(parentMatrix, color)
		local localMatrix = HudTransformPolarCoordToMatrix(self.DefaultPolarPosition.x, self.DefaultPolarPosition.y)
		local globalMatrix = localMatrix * parentMatrix
		local halfSize = Vector4(5, 3, 0)

		RenderDebugBoxLine(color, globalMatrix, -halfSize, halfSize)
	end

	local slotMatrix = HudTransformPolarCoordToMatrix(defaultPolarPosition.x, defaultPolarPosition.y)
	local slotLocalPosition = slotMatrix.T
	local slotLocalAngle = _FFILocalFuncs[127](slotMatrix)
	local ungrabbedAxisAngle = IconUngrabbedAxisAngleBySide[sideId]
	local grabbedAxisAngle = IconGrabbedAxisAngleBySide[sideId]
	local ungrabbedDeepOffset = Vector4(0, 0, -3.5)
	local grabbedDeepOffset = Vector4(0, 0, 0)
	self.ImageScale = imageScale or 1
	self.SlotId = slotId
	self.SideId = sideId
	self.StateId = 0
	self.StateTime = 0
	self.DefaultPolarPosition = defaultPolarPosition
	self.ZOffset = zOffset or 0
	local slotImageSize = -14
	local slotImageOffset = Vector4()
	local slotEdgePath = HUD_SLOT_CornerDownEdgePath
	local slotBackgroundPath = HUD_SLOT_CornerDownBackgroundPath
	local fakeLightDirection = Vector4(-2, 2, -1)

	if isUp then
		slotEdgePath = HUD_SLOT_CornerUpEdgePath
		slotBackgroundPath = HUD_SLOT_CornerUpBackgroundPath
		slotImageOffset.x = -0.7
		slotImageOffset.y = 1.5
		slotImageOffset.z = 0
	else
		slotImageOffset.y = -3
		slotImageOffset.z = 0
		slotImageSize = -18
	end

	if sideId == 2 then
		slotImageSize = -slotImageSize
		slotImageOffset.x = -slotImageOffset.x
		fakeLightDirection.x = -fakeLightDirection.x
	end

	self.SlotEdgeWidget = NewWidgetImageInstance({
		UITransparency = true,
		UseVRCameraCorrection = true,
		TextureName = slotEdgePath,
		ImageWidth = slotImageSize * self.ImageScale,
		ImageHeight = math.abs(slotImageSize) * self.ImageScale,
		LocalPosition = slotLocalPosition + slotImageOffset,
		LocalAngle = slotLocalAngle
	})
	self.SlotBackgroundWidget = NewWidgetImageInstance({
		UITransparency = true,
		UseVRCameraCorrection = true,
		TextureName = slotBackgroundPath,
		ImageWidth = slotImageSize * self.ImageScale,
		ImageHeight = math.abs(slotImageSize) * self.ImageScale
	})
	self.GaugeWidget = NewWidgetImageInstance({
		UseVRCameraCorrection = true,
		UseShaderName = "SimpleGauge",
		UITransparency = true,
		IsVisible = false,
		TextureName = HUD_SLOT_CooldownIconPath,
		ImageWidth = 8 * self.ImageScale,
		LocalPosition = slotLocalPosition,
		LocalAngle = slotLocalAngle
	})

	self.SlotEdgeWidget.WidgetBinding.AddSubWidget(self.SlotBackgroundWidget)

	self.FbxWidget = NewWidgetFbxInstance({
		RenderInTextureFocal = 0.5,
		OutlineEnabled = true,
		RenderInTextureWithPostEffect = true,
		RenderInTextureFakeLightIllum = 0.5,
		IsVisible = true,
		RenderInTexture = true,
		LocalPosition = Vector4(0, 0, -70, 1),
		OutlineColor = Vector4(1, 1, 1, 0) * 0.5,
		RenderInTextureFakeLightDirection = fakeLightDirection
	})
	self.ImageWidget = NewWidgetImageInstance({
		UseVRCameraCorrection = true,
		UITransparency = true,
		IsVisible = true,
		TextureName = self.FbxWidget.RenderTextureName,
		ImageWidth = 14 * self.ImageScale,
		ImageHeight = 14 * self.ImageScale,
		LocalPosition = slotLocalPosition,
		LocalAngle = slotLocalAngle
	})
	self.IconWidgetReferentialMatrix = HudTransformPolarCoordToMatrix(defaultPolarPosition.x, defaultPolarPosition.y)
	self.GrabbedTransfoMatrix = _FFILocalFuncs[151](ungrabbedDeepOffset)
	self.SlotBackgroundWidget.WidgetBinding.LocalMatrix.T = ungrabbedDeepOffset
	self.GaugeWidget.WidgetBinding.LocalMatrix.T = self.GaugeWidget.WidgetBinding.InitLocalMatrix.T + self.GaugeWidget.WidgetBinding.InitLocalMatrix * ungrabbedDeepOffset
	self.SideTransfoMatrix = nil
	self.IsVisible = false
	self.CurrentEquipmentLua = nil
	self.SwitchEquipmentLua = nil
	self.IsPendingSwitchEquipment = false
	self.EmphasisRemainingTime = 0
	self.GrabHelperRemainingTime = 0
	self.UseGrabHelper = false
	self.TeamColor = Vector4(1, 1, 1, 1)
	self.PlayedPulseTime = nil
	self.IsGrabbed = false
	self.HasCooldown = false
	self.IsInCooldown = false
	self.IsCooldownPaused = false
	self.CooldownElapsedTime = nil
	self.CooldownTotalTime = nil
	self.CooldownPulse = nil
	self.IsEMPed = false
	self.IsExploding = false
	self.IsActivated = false
	self.IsBlocked = false
	local switchOutTweenData = {
		Time = 0.15,
		Keys = {
			PolarDisplacement = {
				defaultPolarPosition,
				switchPolarPosition,
				{
					"EaseInCubic"
				}
			}
		}
	}
	self.SwitchOutTween = NewTweenPlayer(switchOutTweenData, self, function (subject, keyValueTweenResults)
		subject.IconWidgetReferentialMatrix = HudTransformPolarCoordToMatrix(keyValueTweenResults.PolarDisplacement.x, keyValueTweenResults.PolarDisplacement.y)
		subject.GaugeWidget.WidgetBinding.LocalMatrix = subject.IconWidgetReferentialMatrix:Clone()
		subject.ImageWidget.WidgetBinding.LocalMatrix = subject.IconWidgetReferentialMatrix:Clone()

		if subject.GrabbedTransfoMatrix then
			subject.ImageWidget.WidgetBinding.LocalMatrix = subject.GrabbedTransfoMatrix * subject.ImageWidget.WidgetBinding.LocalMatrix
		end
	end)
	local switchInTweenData = {
		Time = 0.15,
		Keys = {
			PolarDisplacement = {
				switchPolarPosition,
				defaultPolarPosition,
				{
					"EaseOutCubic"
				}
			}
		}
	}
	self.SwitchInTween = NewTweenPlayer(switchInTweenData, self, function (subject, keyValueTweenResults)
		subject.IconWidgetReferentialMatrix = HudTransformPolarCoordToMatrix(keyValueTweenResults.PolarDisplacement.x, keyValueTweenResults.PolarDisplacement.y)
		subject.GaugeWidget.WidgetBinding.LocalMatrix = subject.IconWidgetReferentialMatrix:Clone()
		subject.ImageWidget.WidgetBinding.LocalMatrix = subject.IconWidgetReferentialMatrix:Clone()

		if subject.GrabbedTransfoMatrix then
			subject.ImageWidget.WidgetBinding.LocalMatrix = subject.GrabbedTransfoMatrix * subject.ImageWidget.WidgetBinding.LocalMatrix
		end
	end)
	local cooldownEndTweenData = {
		Time = 1,
		Keys = {
			Scale = {
				1,
				1,
				{
					"EaseOutElastic",
					1.25
				}
			},
			AlphaCursor = {
				1,
				0,
				{
					"EaseInOutExpo"
				}
			}
		}
	}
	self.CooldownEndTween = NewTweenPlayer(cooldownEndTweenData, self, function (subject, keyValueTweenResults)
		local scale = keyValueTweenResults.Scale
		local vecScale = Vector4(scale, scale, scale)

		subject.GaugeWidget.WidgetBinding.SetLocalScale(vecScale)
		subject.ImageWidget.WidgetBinding.SetLocalScale(vecScale)

		local alphaCursor = keyValueTweenResults.AlphaCursor

		_CScript.S0863045077501208287361270234985703984251(self.GaugeWidget.MeshMediaIndex, 1, self.TeamColor * 1 * alphaCursor)
		_CScript.S0863045077501208287361270234985703984251(self.GaugeWidget.MeshMediaIndex, 2, self.TeamColor * 0.05 * alphaCursor)
	end)
	local simpleScaleTweenData = {
		Time = 0.4,
		Keys = {
			Scale = {
				1,
				1,
				{
					"EaseOnePulse",
					2
				}
			}
		}
	}
	self.SimpleScaleTween = NewTweenPlayer(simpleScaleTweenData, self, function (subject, keyValueTweenResults)
		local scale = keyValueTweenResults.Scale
		local vecScale = Vector4(scale, scale, scale)

		subject.GaugeWidget.WidgetBinding.SetLocalScale(vecScale)
		subject.ImageWidget.WidgetBinding.SetLocalScale(vecScale)
	end)
	local emphasisAlphaTweenData = {
		Time = 1,
		Keys = {
			Alpha = {
				1.25,
				1.25,
				{
					"EaseInOutCubic"
				}
			},
			ColorFactor = {
				1.5,
				1.5,
				{
					"EaseInOutCubic"
				}
			}
		}
	}
	self.EmphasisAlphaTweenSpeed = 1
	self.EmphasisAlphaTween = NewTweenPlayer(emphasisAlphaTweenData, self, function (subject, keyValueTweenResults)
		local alpha = keyValueTweenResults.Alpha
		local colorFactor = keyValueTweenResults.ColorFactor
		local vecAlpha = Vector4(colorFactor, colorFactor, colorFactor, alpha)

		if subject.ImageWidget.MeshMediaIndex and subject.ImageWidget.IsReady() then
			_CScript.S0863045077501208287361270234985703984251(subject.ImageWidget.MeshMediaIndex, 4, vecAlpha)
		end
	end)
	local grabHelperTweenData = {
		Time = 0.4,
		Keys = {
			Scale = {
				1,
				1,
				{
					"EaseOnePulse",
					1
				}
			}
		}
	}
	self.GrabHelperTween = NewTweenPlayer(grabHelperTweenData, self, function (subject, keyValueTweenResults)
		local scale = keyValueTweenResults.Scale
		local vecScale = Vector4(scale, scale, scale)

		subject.GaugeWidget.WidgetBinding.SetLocalScale(vecScale)
		subject.ImageWidget.WidgetBinding.SetLocalScale(vecScale)
	end)
	local grabbedTweenData = {
		Time = 0.25,
		Keys = {
			AxisAngle = {
				ungrabbedAxisAngle,
				grabbedAxisAngle,
				{
					"EaseInOutBack",
					10
				}
			},
			DeepOffset = {
				ungrabbedDeepOffset,
				grabbedDeepOffset,
				{
					"EaseInOutBack",
					15
				}
			}
		}
	}
	self.GrabbedTween = NewTweenPlayer(grabbedTweenData, self, function (subject, keyValueTweenResults)
		local deepOffset = keyValueTweenResults.DeepOffset
		subject.GrabbedTransfoMatrix = _FFILocalFuncs[151](deepOffset)
		subject.SlotBackgroundWidget.WidgetBinding.LocalMatrix.T = deepOffset
		subject.GaugeWidget.WidgetBinding.LocalMatrix.T = subject.GaugeWidget.WidgetBinding.InitLocalMatrix.T + subject.GaugeWidget.WidgetBinding.InitLocalMatrix * deepOffset
		subject.ImageWidget.WidgetBinding.LocalMatrix = subject.IconWidgetReferentialMatrix:Clone()

		if subject.GrabbedTransfoMatrix then
			subject.ImageWidget.WidgetBinding.LocalMatrix = subject.GrabbedTransfoMatrix * subject.ImageWidget.WidgetBinding.LocalMatrix
		end
	end)

	function self.Create()
		self.SlotEdgeWidget.Create()
		self.GaugeWidget.Create()
		self.FbxWidget.Create()
		self.ImageWidget.Create()
		self.SetState(1)
	end

	function self.Destroy()
		self.GaugeWidget.Destroy()
		self.ImageWidget.Destroy()
		self.FbxWidget.Destroy()
		self.SlotEdgeWidget.Destroy()
	end

	function self.Tick(reason, params)
		if reason == 1 then
			if not self.UseGrabHelper and params.IsSlotted then
				self.TryEmphasis(6, 0.001)
			end

			self.SetUseGrabHelper(true)

			self.GrabHelperRemainingTime = math.max(self.GrabHelperRemainingTime, 0.001)
		elseif reason == 2 then
			self.SetSwitchEquipment(params.ObjectLua)
		elseif reason == 10 then
			self.SetIsGrabbed(true)
			self.TryEmphasis(2, 5)
			self.PlayPulse()
		elseif reason == 11 then
			self.SetIsGrabbed(false)
			self.TryEmphasis(2, 5)
		elseif reason == 3 then
			self.SetIsInCooldown(true, params.ElapsedTime, params.TotalTime)
			self.SetIsCooldownPaused(params.IsCooldownPaused)
			self.TryEmphasis(2, 5)
			self.PlayPulse()
		elseif reason == 4 then
			self.SetIsInCooldown(false)
			self.SetIsCooldownPaused(params.IsCooldownPaused)
			self.TryEmphasis(5, 5)
		elseif reason == 5 then
			self.SetIsInCooldown(params.IsInCooldown, params.ElapsedTime, params.TotalTime)
			self.SetIsCooldownPaused(params.IsCooldownPaused)
		elseif reason == 6 then
			self.SetIsEMPed(true)
			self.TryEmphasis(2, 5)
		elseif reason == 7 then
			self.SetIsEMPed(false)
			self.TryEmphasis(2, 5)
		elseif reason == 8 then
			self.SetIsExploding(true)
			self.TryEmphasis(2, 5)
		elseif reason == 9 then
			self.SetIsExploding(false)
			self.TryEmphasis(2, 5)
		elseif reason == 12 then
			self.SetIsActivated(true)
			self.TryEmphasis(2, 5)
		elseif reason == 13 then
			self.SetIsActivated(false)
			self.TryEmphasis(2, 5)
		elseif reason == 14 then
			self.TryEmphasis(7, 5)
		elseif reason == 15 then
			-- Nothing
		end
	end

	function self.TryEmphasis(state, emphasisDuration)
		self.EmphasisRemainingTime = math.max(self.EmphasisRemainingTime, emphasisDuration)

		if self.StateId == 1 or self.StateId == 2 then
			self.SetState(state)
		end
	end

	function self.PlayPulse()
		self.PlayedPulseTime = 0
	end

	function self.SetState(state)
		if state ~= self.StateId then
			if self.StateId == 0 then
				self.IsVisible = true
			elseif self.StateId == 5 then
				self.GaugeWidget.WidgetBinding.LocalIsVisible = self.IsInCooldown or self.IsActivated
			elseif self.StateId == 1 then
				self.EmphasisAlphaTween.Resume()
				self.EmphasisAlphaTween.SetReverse(true)

				self.EmphasisAlphaTweenSpeed = 1
			end

			if state == 3 then
				self.SwitchOutTween.Play()
			elseif state == 4 then
				self.SwitchInTween.Play()
			elseif state == 5 then
				self.GaugeWidget.WidgetBinding.LocalIsVisible = true

				self.CooldownEndTween.Play()
			elseif state == 6 then
				self.GrabHelperTween.Play()
			elseif state == 7 then
				self.SimpleScaleTween.Play()
			elseif state == 0 then
				self.IsVisible = false
			elseif state == 1 then
				self.EmphasisAlphaTween.Resume()
				self.EmphasisAlphaTween.SetReverse(false)

				self.EmphasisAlphaTweenSpeed = 10
			end

			self.StateId = state
			self.StateTime = 0
		end
	end

	function self.UpdateState(playerLua, teamMedia, dt)
		self.TeamColor = teamMedia and teamMedia.HUDColor or Vector4(1, 1, 1, 1)
		self.SlotEdgeWidget.Color = self.TeamColor * 10
		self.SlotEdgeWidget.Color.w = 0.05
		self.SlotBackgroundWidget.Color = self.TeamColor * 10
		self.SlotBackgroundWidget.Color.w = 0.01

		if self.GaugeWidget.WidgetBinding.GlobalIsVisible then
			_CScript.S0863045077501208287361270234985703984251(self.GaugeWidget.MeshMediaIndex, 1, self.TeamColor * 1)
			_CScript.S0863045077501208287361270234985703984251(self.GaugeWidget.MeshMediaIndex, 2, self.TeamColor * 0.05)
		end

		if self.IsInCooldown then
			if not self.IsCooldownPaused then
				self.CooldownElapsedTime = self.CooldownElapsedTime + dt
			end

			if self.CooldownTotalTime <= self.CooldownElapsedTime then
				_CScript.S0863045077501208287361270234985703984251(self.GaugeWidget.MeshMediaIndex, 0, Vector4(1, 0.45, 0.035))

				self.CooldownPulse = 0
			else
				local pulseAccelerationCursorThreshold = 0.7
				local cursor = self.CooldownElapsedTime / self.CooldownTotalTime
				local pulseTime = self.CooldownElapsedTime

				if pulseAccelerationCursorThreshold < cursor then
					local pulseAccelerationCursorRange = 1 - pulseAccelerationCursorThreshold
					pulseTime = pulseTime + EaseInCubic(cursor - pulseAccelerationCursorThreshold, 0, pulseAccelerationCursorRange, pulseAccelerationCursorRange) * 2 * self.CooldownTotalTime
				end

				local pulseValue = math.sin(pulseTime * math.pi * 2)

				_CScript.S0863045077501208287361270234985703984251(self.GaugeWidget.MeshMediaIndex, 0, Vector4(cursor, 0.45, 0.02 + pulseValue * 0.015))

				self.CooldownPulse = pulseValue
			end
		elseif self.IsActivated then
			_CScript.S0863045077501208287361270234985703984251(self.GaugeWidget.MeshMediaIndex, 0, Vector4(0, 0.45, 0.015))
		end

		if self.PlayedPulseTime then
			self.PlayedPulseTime = self.PlayedPulseTime + dt
			self.SlotBackgroundWidget.Color.w = EaseOnePulse(self.PlayedPulseTime, self.SlotBackgroundWidget.Color.w, self.SlotBackgroundWidget.Color.w, 0.4, 1)

			if self.PlayedPulseTime > 0.4 then
				self.PlayedPulseTime = nil
			end
		end

		if self.GrabHelperRemainingTime > 0 then
			self.GrabHelperRemainingTime = math.max(self.GrabHelperRemainingTime - dt, 0)
		else
			self.SetUseGrabHelper(false)
		end

		self.GrabbedTween.Update(dt)

		if self.StateId == 1 then
			if self.IsPendingSwitchEquipment then
				self.TryEmphasis(3, 5)
				self.PlayPulse()
			end
		elseif self.StateId == 2 then
			if self.IsPendingSwitchEquipment then
				self.TryEmphasis(3, 5)
				self.PlayPulse()
			else
				self.EmphasisRemainingTime = self.EmphasisRemainingTime - dt

				if self.EmphasisRemainingTime <= 0 then
					self.EmphasisRemainingTime = 0

					self.SetState(1)
				end
			end
		elseif self.StateId == 3 then
			if self.SwitchOutTween.Update(dt) then
				self.SetIsGrabbed(false)
				self.SetHasCooldown(false)
				self.SetIsInCooldown(false)
				self.SetIsCooldownPaused(false)
				self.SetIsEMPed(false)
				self.SetIsExploding(false)
				self.SetIsActivated(false)
				self.FbxWidget.WidgetBinding.RemoveAllSubWidgets()
				self.ImageWidget.WidgetBinding.RemoveAllSubWidgets()

				local fbxWidgetData = {}
				local fbxDefaultAnim, onSetupFbxWidget, skinID = nil
				local isGrabbed = false
				local hasCooldown = false
				local isInCooldown = false
				local cooldownElapsedTime, cooldownTotalTime = nil
				local isEMPed = false
				local isExploding = false
				local isActivated = false
				local sideTransfoAngle, sideTransfoMatrix, isForbidden = nil

				if self.SwitchEquipmentLua then
					local leftGrabbedObjectLua, rightGrabbedObjectLua = nil

					if playerLua then
						local grabbedObject = _EngineFuncs[357](playerLua, "GetGrabbedObject", 1)

						if grabbedObject then
							leftGrabbedObjectLua = grabbedObject.lua
						end

						local grabbedObject = _EngineFuncs[357](playerLua, "GetGrabbedObject", 2)

						if grabbedObject then
							rightGrabbedObjectLua = grabbedObject.lua
						end

						if self.SwitchEquipmentLua == leftGrabbedObjectLua or self.SwitchEquipmentLua == rightGrabbedObjectLua then
							isGrabbed = true
						end
					end

					isInCooldown, cooldownElapsedTime, cooldownTotalTime = _EngineFuncs[357](self.SwitchEquipmentLua, "COOLDOWN_IsInCooldownWithTimes")
					local equipmentEMPed = _EngineFuncs[357](self.SwitchEquipmentLua, "EMPSENSITIVE_IsEMPed")

					if equipmentEMPed then
						isEMPed = true
					end

					local equipmentExploding = _EngineFuncs[357](self.SwitchEquipmentLua, "IsInStates", "EXPLODEWP_state", "EXPLODEWP_CanExplode")

					if equipmentExploding then
						isExploding = true
					end

					local weaponID = _EngineFuncs[357](self.SwitchEquipmentLua, "this", "WeaponID")

					if weaponID then
						local weaponInfo = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", weaponID)

						if weaponInfo then
							fbxWidgetData = weaponInfo.FbxWidgetData
							fbxDefaultAnim = fbxWidgetData.DefaultAnim
							fbxSubWidgets = weaponInfo.FbxSubWidgets
							onSetupFbxWidget = weaponInfo.OnSetupFbxWidget

							if weaponInfo.FbxUseSideTransfoMatrix then
								sideTransfoMatrix = FbxSideTransfoMatrixBySide[self.SideId]
								sideTransfoAngle = _FFILocalFuncs[127](sideTransfoMatrix)
							end

							if weaponInfo.RightSideAnim and self.SideId == 2 then
								fbxDefaultAnim = weaponInfo.RightSideAnim

								if fbxWidgetData.AnchorOffset then
									fbxWidgetData.AnchorOffset.z = -fbxWidgetData.AnchorOffset.z
								end
							end
						end
					end

					isForbidden = _EngineFuncs[357](self.SwitchEquipmentLua, "IsForbidden")
				end

				local anchorOffset = fbxWidgetData.AnchorOffset
				local anchorAngle = fbxWidgetData.AnchorAngle
				local anchorScale = fbxWidgetData.AnchorScale

				if isForbidden then
					self.ImageWidget.WidgetBinding.AddSubWidgetData({
						UITransparency = true,
						WidgetType = "Image",
						UseVRCameraCorrection = true,
						IsVisible = true,
						TextureName = HUD_SLOT_ForbiddenIconPath,
						ImageWidth = 6 * self.ImageScale,
						ImageHeight = 6 * self.ImageScale
					})
				end

				self.FbxWidget.SetFbxPath(fbxWidgetData.FbxPath, anchorOffset, anchorAngle, anchorScale, skinID)
				self.FbxWidget.WidgetBinding.AddSubWidgetsData(fbxWidgetData.SubWidgets)
				self.FbxWidget.SetAnimParams(fbxDefaultAnim)
				self.FbxWidget.WidgetBinding.SetLocalAngle(sideTransfoAngle or Vector4())

				self.SideTransfoMatrix = sideTransfoMatrix

				if onSetupFbxWidget then
					onSetupFbxWidget(self.FbxWidget, teamMedia)
				end

				self.SetCurrentEquipment(self.SwitchEquipmentLua)
				self.SetIsGrabbed(isGrabbed)
				self.SetHasCooldown(hasCooldown)
				self.SetIsInCooldown(isInCooldown, cooldownElapsedTime, cooldownTotalTime)
				self.SetIsEMPed(isEMPed)
				self.SetIsExploding(isExploding)
				self.SetState(4)

				self.IsPendingSwitchEquipment = false
			end
		elseif self.StateId == 4 then
			if self.SwitchInTween.Update(dt) then
				self.SetState(2)
			end
		elseif self.StateId == 5 then
			if self.CooldownEndTween.Update(dt) then
				self.SetState(2)
			end
		elseif self.StateId == 6 then
			if self.GrabHelperTween.Update(dt) then
				self.SetState(2)
			end
		elseif self.StateId == 7 and self.SimpleScaleTween.Update(dt) then
			self.SetState(2)
		end

		self.SlotEdgeWidget.UpdateState(dt)
		self.ImageWidget.UpdateState(dt)
		self.GaugeWidget.UpdateState(dt)
		self.FbxWidget.UpdateState(dt)
		self.FbxWidget.UpdateMatrix()
	end

	function self.UpdateMatrix(parentMatrix)
		local matrix = parentMatrix:Clone()
		matrix.T = matrix * Vector4(0, 0, self.ZOffset, 1)

		self.SlotEdgeWidget.UpdateMatrix(matrix, self.IsVisible)
		self.GaugeWidget.UpdateMatrix(matrix, self.IsVisible)
		self.ImageWidget.UpdateMatrix(matrix, self.IsVisible)
	end

	function self.SetCurrentEquipment(equipmentLua, fromDestroy)
		if self.CurrentEquipmentLua ~= equipmentLua then
			if self.CurrentEquipmentLua and not fromDestroy then
				_EngineFuncs[356](WORLDIA, "WORLD_AI_UnregisterOnLuaDestroy", self.CurrentEquipmentLua, "CurrentEquipmentOnLuaDestroy")
			end

			if equipmentLua then
				_EngineFuncs[356](WORLDIA, "WORLD_AI_OnLuaDestroy", equipmentLua, "CurrentEquipmentOnLuaDestroy", self.SlotId, equipmentLua)
			end

			self.CurrentEquipmentLua = equipmentLua
		end
	end

	function self.SetSwitchEquipment(equipmentLua, fromDestroy)
		if self.SwitchEquipmentLua ~= equipmentLua then
			if self.SwitchEquipmentLua and not fromDestroy then
				_EngineFuncs[356](WORLDIA, "WORLD_AI_UnregisterOnLuaDestroy", self.SwitchEquipmentLua, "SwitchEquipmentOnLuaDestroy")
			end

			if equipmentLua then
				_EngineFuncs[356](WORLDIA, "WORLD_AI_OnLuaDestroy", equipmentLua, "SwitchEquipmentOnLuaDestroy", self.SlotId, equipmentLua)
			end

			self.SwitchEquipmentLua = equipmentLua
			self.IsPendingSwitchEquipment = true
		end
	end

	function self.SetUseGrabHelper(val)
		if self.UseGrabHelper ~= val then
			if val then
				self.FbxWidget.SetOutlineEnabled(self.FbxWidget.OutlineEnabled, Vector4(1))
			else
				self.FbxWidget.SetOutlineEnabled(self.FbxWidget.OutlineEnabled, Vector4(1, 1, 1, 0) * 0.5)
			end

			self.UseGrabHelper = val
		end
	end

	function self.SetIsGrabbed(val)
		self.IsGrabbed = val

		self.GrabbedTween.Resume()
		self.GrabbedTween.SetReverse(not val)
	end

	function self.SetHasCooldown(val)
		self.HasCooldown = val
	end

	function self.SetIsActivated(val)
		self.IsActivated = val

		self.SetIsBlocked(self.IsInCooldown or self.IsActivated or self.IsEMPed)

		self.GaugeWidget.WidgetBinding.LocalIsVisible = self.IsInCooldown or self.IsActivated
	end

	function self.SetIsBlocked(val)
		if self.IsBlocked ~= val then
			self.IsBlocked = val

			if val then
				self.FbxWidget.SetRenderInTextureFakeLight(0)
			else
				self.FbxWidget.SetRenderInTextureFakeLight(0.5)
			end
		end
	end

	function self.SetIsInCooldown(val, elapsedTime, totalTime)
		self.IsInCooldown = val

		if val then
			self.CooldownElapsedTime = elapsedTime * 0.001
			self.CooldownTotalTime = totalTime * 0.001
			self.CooldownPulse = 0
		else
			self.CooldownElapsedTime = nil
			self.CooldownTotalTime = nil
			self.CooldownPulse = nil
		end

		self.SetIsBlocked(self.IsInCooldown or self.IsActivated or self.IsEMPed)

		self.GaugeWidget.WidgetBinding.LocalIsVisible = self.IsInCooldown or self.IsActivated
	end

	function self.SetIsCooldownPaused(val)
		self.IsCooldownPaused = val
	end

	function self.SetIsEMPed(val)
		if self.IsEMPed ~= val then
			self.FbxWidget.SetRenderInTextureEMPed(val)

			self.IsEMPed = val

			self.SetIsBlocked(self.IsInCooldown or self.IsActivated or self.IsEMPed)
		end
	end

	function self.SetIsExploding(val)
		if self.IsExploding ~= val then
			self.FbxWidget.SetRenderInTextureExploding(val)

			self.IsExploding = val
		end
	end

	return self
end

function CurrentEquipmentOnLuaDestroy(slotId, lua)
	if lua == EquipmentSlots[slotId].CurrentEquipmentLua then
		EquipmentSlots[slotId].SetCurrentEquipment(nil, true)
	end
end

function SwitchEquipmentOnLuaDestroy(slotId, lua)
	if lua == EquipmentSlots[slotId].SwitchEquipmentLua then
		EquipmentSlots[slotId].SetSwitchEquipment(nil, true)
	end
end

function PreloadEquipmentSlots()
	MEDIA_Preload(HUD_SLOT_CooldownIconPath)
	MEDIA_Preload(HUD_SLOT_CornerUpEdgePath)
	MEDIA_Preload(HUD_SLOT_CornerUpBackgroundPath)
	MEDIA_Preload(HUD_SLOT_CornerDownEdgePath)
	MEDIA_Preload(HUD_SLOT_CornerDownBackgroundPath)
	MEDIA_Preload(HUD_SLOT_HelmetUpEdgePath)
	MEDIA_Preload(HUD_SLOT_HelmetUpBackgroundPath)
	MEDIA_Preload(HUD_SLOT_BoostEdgePath)
	MEDIA_Preload(HUD_SLOT_BoostGaugePath)
	MEDIA_Preload(HUD_SLOT_ForbiddenIconPath)
end

function InitEquipmentSlots()
	local upZOffset = 0
	local downZOffset = -10
	EquipmentSlots[3] = NewEquipmentSlot(3, 2, true, Vector4(0.38, 0.4), Vector4(0.38, 0.8), 1, upZOffset)
	EquipmentSlots[4] = NewEquipmentSlot(4, 1, true, Vector4(-0.38, 0.4), Vector4(-0.38, 0.8), 1, upZOffset)
	EquipmentSlots[1] = NewEquipmentSlot(1, 2, false, Vector4(0.45, 0.25), Vector4(0.8, 0.22), 0.7, downZOffset)
	EquipmentSlots[2] = NewEquipmentSlot(2, 1, false, Vector4(-0.45, 0.25), Vector4(-0.8, 0.22), 0.7, downZOffset)
	AreEquipmentSlotsVisible = true
	EquipmentSlotsHideReason = {}

	for _, v in pairs(EquipmentSlots) do
		v.Create()
	end

	local helmetUpMatrix = HudTransformPolarCoordToMatrix(0, 0.53)
	local helmetUpPosition = helmetUpMatrix.T
	local helmetUpAngle = _FFILocalFuncs[127](helmetUpMatrix)
	local helmetUpWidth = 35
	HelmetUpEdgeWidget = NewWidgetImageInstance({
		UITransparency = true,
		UseVRCameraCorrection = true,
		TextureName = HUD_SLOT_HelmetUpEdgePath,
		ImageWidth = helmetUpWidth,
		LocalPosition = helmetUpPosition,
		LocalAngle = helmetUpAngle
	})
	HelmetUpBackgroundWidget = NewWidgetImageInstance({
		UITransparency = true,
		UseVRCameraCorrection = true,
		TextureName = HUD_SLOT_HelmetUpBackgroundPath,
		ImageWidth = helmetUpWidth,
		LocalPosition = Vector4(0, 0, -3.5)
	})

	HelmetUpEdgeWidget.WidgetBinding.AddSubWidget(HelmetUpBackgroundWidget)
	HelmetUpEdgeWidget.Create()

	local boostMatrix = HudTransformPolarCoordToMatrix(0, 0.55)
	local boostPosition = boostMatrix.T
	local boostAngle = _FFILocalFuncs[127](boostMatrix)
	local boostWidth = 35
	BoostEdgeWidget = NewWidgetImageInstance({
		UITransparency = true,
		UseVRCameraCorrection = true,
		TextureName = HUD_SLOT_BoostEdgePath,
		ImageWidth = boostWidth,
		LocalPosition = boostPosition,
		LocalAngle = boostAngle
	})
	BoostGaugeWidget = NewWidgetImageInstance({
		UITransparency = true,
		UseVRCameraCorrection = true,
		UseShaderName = "GaugeMask",
		TextureName = HUD_SLOT_BoostGaugePath,
		ImageWidth = boostWidth * 0.63,
		LocalPosition = Vector4(0, 0.75, 0)
	})
	BoostTextWidget = NewWidgetTextInstance({
		FontSize = 50,
		PixelsByCm = 40,
		UITransparency = true,
		UseVRCameraCorrection = true,
		OutlineSize = 20,
		LocalPosition = Vector4(0, 0.9, 1),
		BoxSize = Vector2(10, 5),
		OutlineColor = Vector4(0, 0, 0, 1)
	})

	BoostEdgeWidget.WidgetBinding.AddSubWidget(BoostGaugeWidget)
	BoostEdgeWidget.WidgetBinding.AddSubWidget(BoostTextWidget)
	BoostEdgeWidget.Create()
end

function DeinitEquipmentSlots()
	HelmetUpEdgeWidget.Destroy()
	BoostEdgeWidget.Destroy()

	for _, v in pairs(EquipmentSlots) do
		v.Destroy()
	end

	EquipmentSlots = {}
end

function UpdateEquipmentSlotsLogic()
	local playerLua = _EngineFuncs[352](WORLDIA, 44)

	if playerLua then
		local playerID = PID_GetRealLocalPlayerID()
		local teamMedia = playerID ~= -1 and GetPlayerTeam(playerID) and _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", playerID) or nil
		local dt = _CScript.S0920048163272665575829650234985703984() * 0.001

		for _, v in pairs(EquipmentSlots) do
			v.UpdateState(playerLua, teamMedia, dt)
		end

		HelmetUpEdgeWidget.Color = (teamMedia and teamMedia.HUDColor or Vector4(1, 1, 1, 1)) * 10
		HelmetUpEdgeWidget.Color.w = 0.05
		HelmetUpBackgroundWidget.Color = (teamMedia and teamMedia.HUDColor or Vector4(1, 1, 1, 1)) * 10
		HelmetUpBackgroundWidget.Color.w = 0.01

		HelmetUpEdgeWidget.UpdateState(dt)

		BoostEdgeWidget.Color = (teamMedia and teamMedia.HUDColor or Vector4(1, 1, 1, 1)) * 10
		BoostEdgeWidget.Color.w = 0.05

		BoostEdgeWidget.UpdateState(dt)
	end
end

function UpdateEquipmentSlotsMatrix(pivotMatrix)
	if not ForceHide or ForceShowSlots and not IsInMenu then
		local parentMatrix = pivotMatrix:Clone()
		parentMatrix.T = pivotMatrix.T + pivotMatrix * Vector4(0, 1, -3)

		if HudGlobalOffset then
			parentMatrix.T = parentMatrix.T + HudGlobalOffset
		end

		parentMatrix.T = parentMatrix.T + HudPlatformOffset

		if AreEquipmentSlotsVisible and #EquipmentSlotsHideReason == 0 then
			for _, v in pairs(EquipmentSlots) do
				v.UpdateMatrix(parentMatrix)
			end
		end

		if ShowLifebar or ShowTimer or ShowCentralScore then
			HelmetUpEdgeWidget.UpdateMatrix(parentMatrix)
		end

		if ShowBooster then
			BoostEdgeWidget.UpdateMatrix(parentMatrix)
		end
	end
end

function GetEquipmentSlotIconMatrix(objectLua)
	for _, v in pairs(EquipmentSlots) do
		if v.SwitchEquipmentLua == objectLua then
			return v.ImageWidget.WidgetBinding.GlobalMatrix, v.ImageWidget.ImageWidth, v.ImageWidget.ImageHeight
		end
	end

	return nil, nil, nil
end

function NotifyEquipmentShowHelper(slotId, isSlotted)
	if EquipmentSlots[slotId] then
		EquipmentSlots[slotId].Tick(1, {
			IsSlotted = isSlotted
		})
	end
end

function NotifyEquipmentChangeOnSlot(slotId, objectLua)
	if EquipmentSlots[slotId] then
		EquipmentSlots[slotId].Tick(2, {
			ObjectLua = objectLua
		})
	end
end

function NotifyEquipmentActivated(objectLua, beginOrEnd)
	for _, v in pairs(EquipmentSlots) do
		if v.CurrentEquipmentLua == objectLua then
			if beginOrEnd then
				v.Tick(12)

				break
			end

			v.Tick(13)

			break
		end
	end
end

function NotifyEquipmentCooldown(objectLua, isInCooldown, isCooldownPaused, totalTime, elapsedTime, wasInCooldown, wasCooldownPaused)
	for _, v in pairs(EquipmentSlots) do
		if v.CurrentEquipmentLua == objectLua then
			if isInCooldown and wasInCooldown then
				v.Tick(3, {
					ElapsedTime = elapsedTime,
					TotalTime = totalTime,
					IsCooldownPaused = isCooldownPaused
				})

				break
			end

			if isInCooldown ~= wasInCooldown then
				if isInCooldown then
					v.Tick(3, {
						ElapsedTime = elapsedTime,
						TotalTime = totalTime,
						IsCooldownPaused = isCooldownPaused
					})

					break
				end

				v.Tick(4, {
					IsCooldownPaused = isCooldownPaused
				})

				break
			end

			if isCooldownPaused ~= wasCooldownPaused then
				v.Tick(5, {
					IsInCooldown = isInCooldown,
					ElapsedTime = elapsedTime,
					TotalTime = totalTime,
					IsCooldownPaused = isCooldownPaused
				})
			end

			break
		end
	end
end

function NotifyEquipmentEMPed(objectLua, beginOrEnd)
	for _, v in pairs(EquipmentSlots) do
		if v.CurrentEquipmentLua == objectLua then
			if beginOrEnd then
				v.Tick(6)

				break
			end

			v.Tick(7)

			break
		end
	end
end

function NotifyEquipmentExploding(objectLua, beginOrEnd)
	for _, v in pairs(EquipmentSlots) do
		if v.CurrentEquipmentLua == objectLua then
			if beginOrEnd then
				v.Tick(8)

				break
			end

			v.Tick(9)

			break
		end
	end
end

function NotifyEquipmentGrabbed(objectLua, isGrabbed)
	for _, v in pairs(EquipmentSlots) do
		if v.CurrentEquipmentLua == objectLua then
			if isGrabbed then
				v.Tick(10)

				break
			end

			v.Tick(11)

			break
		end
	end
end

function NotifyArmorySelection(objectLua)
	for _, v in pairs(EquipmentSlots) do
		if v.CurrentEquipmentLua == objectLua then
			v.Tick(14)

			break
		end
	end
end

function NotifyEquipmentSkinChanged(objectLua, skinID)
	for _, v in pairs(EquipmentSlots) do
		if v.CurrentEquipmentLua == objectLua then
			v.Tick(15, {
				SkinID = skinID
			})

			break
		end
	end
end

function SetEquipmentSlotsVisible(isVisible)
	AreEquipmentSlotsVisible = isVisible
end

function AddEquipmentSlotsHideReason(reason)
	RemoveEquipmentSlotsHideReason(reason)
	table.insert(EquipmentSlotsHideReason, reason)
end

function RemoveEquipmentSlotsHideReason(reason)
	for k, v in ipairs(EquipmentSlotsHideReason) do
		if v == reason then
			table.remove(EquipmentSlotsHideReason, k)

			break
		end
	end
end

function ResetScores()
	GameRightInfo = 0
	GameCentralInfo = 0
	GameTimerInitCurrentMatrix = GameTimerInitMatrix:Clone()
	NeedToRenderLeftScore = true
	NeedToRenderRightScore = true
	NeedToRenderCentralScore = true

	if HUDScore == 2 or HUDScore == 7 then
		LeftScoreColor = Vector4(0.8, 0.605, 0.188, 1)
		GameLeftInfo = 1

		if HUDScore == 7 then
			GameRightInfo = 1
		end
	elseif HUDScore == 1 or HUDScore == 5 or HUDScore == 6 then
		LeftScoreColor = nil
		GameLeftInfo = 0
	elseif HUDScore == 3 then
		GameTimerInitCurrentMatrix = GameAlternativeTimerInitMatrix:Clone()
	end

	_CScript.S0856056368962943671936970234985703984251(GameInfosScene, GameInfoTimerObject, GameTimerInitCurrentMatrix)
end

ShowTimer = false
ShowLifebar = false
ShowLeftScore = false
ShowRightScore = false
ShowCentralScore = false
ShowBooster = false

function ResetShowHUD()
	_CScript.S081711314575663194671414023498570(GameInfosScene)

	if ShowLifebar then
		_FFILocalFuncs[103](GameInfosScene, LifebarObject, false)
		_FFILocalFuncs[103](GameInfosScene, DetectionMessageObject, false)
		_FFILocalFuncs[103](GameInfosScene, DetectionIconObject, false)
	end

	if ShowTimer then
		_FFILocalFuncs[103](GameInfosScene, GameInfoTimerObject, false)

		if HUDScore == 3 then
			_FFILocalFuncs[103](GameInfosScene, ChronoIconObject, false)
		end
	end

	if ShowLeftScore then
		_FFILocalFuncs[103](GameInfosScene, GameInfoLeftObject, false)
	end

	if ShowRightScore then
		_FFILocalFuncs[103](GameInfosScene, GameInfoRightObject, false)
	end

	if ShowCentralScore then
		_FFILocalFuncs[103](GameInfosScene, GameInfoCentralObject, false)

		if HUDScore ~= 5 and HUDScore ~= 6 then
			_FFILocalFuncs[103](GameInfosScene, ScoreMessageObject, false)
		end
	end

	if ShowBooster and ShowBoosterGauge then
		_FFILocalFuncs[103](GameInfosScene, BoosterImageObject, false)
	end

	if ShowBooster and ShowBoosterText then
		_FFILocalFuncs[103](GameInfosScene, BoosterTextObject, false)
	end
end

function SetShowBooster(Show)
	if ShowBooster ~= Show then
		ShowBooster = Show

		ResetShowHUD()
	end
end

function SetShowBooster3C(ShowGauge, ShowText)
	if ShowBoosterGauge ~= ShowGauge then
		ShowBoosterGauge = ShowGauge

		ResetShowHUD()
	end

	if ShowBoosterText ~= ShowText then
		ShowBoosterText = ShowText

		ResetShowHUD()
	end
end

function SetShowLifebar(Show)
	ShowLifebar = Show

	ResetShowHUD()
end

function SetShowTimer(Show)
	ShowTimer = Show

	ResetShowHUD()
end

function SetShowScores(ShowLeft, ShowRight, ShowCentral)
	ShowLeftScore = ShowLeft
	ShowRightScore = ShowRight
	ShowCentralScore = ShowCentral

	ResetShowHUD()
end

CENTRAL_SCORE_FADE_TIME = 2000
CentralScoreAlpha = 1
CentralScoreAlphaTarget = 1
CentralScoreTimer = -1
CentralScoreTime = CENTRAL_SCORE_FADE_TIME

function SetScoreToReach(scoreToReach)
	ScoreToReach = scoreToReach
	NeedToRenderCentralScore = true
end

function SetShowCentralScore(ShowCentral, bFade, _time)
	if not ShowCentral and not bFade then
		ShowCentralScore = false
	else
		ShowCentralScore = true
	end

	ResetShowHUD()

	CentralScoreAlpha = 1
	CentralScoreTimer = -1

	if bFade then
		CentralScoreAlpha = 1
		CentralScoreAlphaTarget = ShowCentral and 1 or 0
		CentralScoreTime = _time or CENTRAL_SCORE_FADE_TIME
		CentralScoreTimer = CentralScoreTime
	end
end

HideHUDReasons = {}

function ForceHideHUD(Hide, reason)
	reason = reason or "no reason specified"
	HideHUDReasons[reason] = Hide and true or nil
	local count = 0

	for _ in pairs(HideHUDReasons) do
		count = count + 1
	end

	ForceHide = count > 0

	if ForceHide then
		if _CScript.S0427097092706268675145110234985703984251(GameInfosScene) then
			_CScript.S081711314575663194671414023498570(GameInfosScene)
		end
	else
		ResetShowHUD()
	end
end

function ForceHideHUDExceptSlots(Hide, reason)
	ForceHideHUD(Hide, reason)

	ForceShowSlots = Hide

	_EngineFuncs[349]("tutu", ForceHide, ForceShowSlots)
end

function SetDominationPointCount(Count)
	DominationPointCount = Count
end

DOMINATION_FEEDBACK_TIME = 1250
DOMINATION_FEEDBACK_AMPLITUDE = 3.25
DominationLeftCount = 0
DominationRightCount = 0
DominationFeedbackIndexes = {}

function SetDominationRepartition(AllyCount, EnemyCount)
	local Left = AllyCount or DominationLeftCount
	local Right = EnemyCount or DominationRightCount

	if not DominationPointCount then
		_EngineFuncs[351]("Total domination point count has not been set - call 'SetDominationPointCount' before")

		return
	end

	if DominationPointCount < Left + Right then
		_EngineFuncs[351]("(Left + Right) > DominationPointCount")

		return
	end

	if DominationLeftCount ~= Left or DominationRightCount ~= Right then
		NeedToRenderCentralScore = true
	else
		return
	end

	local newLeft = math.abs(DominationLeftCount - Left)
	local newRight = math.abs(DominationRightCount - Right)
	local offset = math.min(Left, DominationLeftCount)

	for i = offset + 1, offset + newLeft do
		DominationFeedbackIndexes[i] = {
			V = 0,
			T = DOMINATION_FEEDBACK_TIME
		}
	end

	offset = math.min(Right, DominationRightCount)

	for i = offset + 1, offset + newRight do
		DominationFeedbackIndexes[DominationPointCount - i + 1] = {
			V = 0,
			T = DOMINATION_FEEDBACK_TIME
		}
	end

	DominationLeftCount = Left
	DominationRightCount = Right
	DominationNeutralCount = DominationPointCount - Right - Left
end

IsKing = false
KingStartTimer = 0

function SetIsKing(bIsKing)
	if IsKing == bIsKing then
		return
	end

	IsKing = bIsKing
	NeedToRenderCentralScore = true

	if IsKing then
		LaunchFeedbackCentral()

		KingStartTimer = _CScript.S09231836102136961342571202349857039()

		StartFeedback3D()
	else
		StopFeedback3D()
		StopDetectionFeedback()
	end

	SetShowCentralScore(IsKing, true, IsKing and 0 or 1500)
end

local Feedback3D_GlobalDesc = {
	UseFifo = true,
	UseRandomLinear = true,
	UniqueId = "Feedback3D",
	MaxParticles = 2560,
	BaseName = "Feedback3D_" .. _CScript.S03770792633994897650922102349857039842514()
}
local Feedback3D_EmissionDesc = {
	InitRadiusVariance = 50,
	ParticlesPerSecond = 50,
	InitRadius = 100,
	InitAngle = 90,
	Type = 0,
	Speed = 0,
	InitSizeVariance = 3,
	ParticleLifetime = 800,
	InitSize = 8,
	SpeedOffset = Vector4(0, 0.02, 0, 1),
	InitColor = Vector4(1, 1, 1, 1) * 1.25
}
local Feedback3D_SimulationDesc = {
	{
		FadeOutTime = 400,
		FadeInTime = 50,
		Type = 10
	},
	{
		End = 1,
		Start = 0.8,
		Type = 2
	},
	{
		Type = 20
	}
}
local Feedback3D_RenderingDesc = {
	RenderingMode = 1,
	ToneMapFactor = 4,
	DrawOrder = 1
}

function PreloadFeedback3D()
	Feedback3D_KingVisual = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusKing.png")
	PARTICLES_NEW = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\PARTICLES_NEW.LUA")
end

function InitFeedback3D()
	Feedback3D_SystemId = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", Feedback3D_GlobalDesc, Feedback3D_EmissionDesc, Feedback3D_SimulationDesc, Feedback3D_RenderingDesc)

	OnLuaEnd(function ()
		_EngineFuncs[356](PARTICLES_NEW, "DestroyParticleSystem", Feedback3D_SystemId)
	end)
end

function StartFeedback3D()
	if IsUsingFeedback3D then
		return
	end

	IsUsingFeedback3D = true
	Feedback3D_RenderingDesc.Visual = Feedback3D_KingVisual

	_EngineFuncs[356](PARTICLES_NEW, "UpdateParticleSystem", Feedback3D_SystemId, nil, nil, Feedback3D_RenderingDesc)
	_EngineFuncs[356](PARTICLES_NEW, "StartParticleSystem", Feedback3D_SystemId)
end

function StopFeedback3D()
	if not IsUsingFeedback3D then
		return
	end

	IsUsingFeedback3D = false

	_EngineFuncs[356](PARTICLES_NEW, "StopParticleSystem", Feedback3D_SystemId)
end

function UpdateFeedback3D(Matrix)
	if not IsUsingFeedback3D then
		return
	end

	Matrix.T = Matrix.T - Matrix.K * 50
	local fadeAxis = Vector4(0, 0, -1, 0)
	fadeAxis.w = 0.5
	local simulationDesc = {
		{
			Type = 20,
			Value = Matrix
		},
		{
			Type = 10,
			FadePos = Vector4(0, 0, 0, 1),
			FadeAxis = fadeAxis
		}
	}

	_EngineFuncs[356](PARTICLES_NEW, "UpdateParticleSystem", Feedback3D_SystemId, nil, simulationDesc)
end
