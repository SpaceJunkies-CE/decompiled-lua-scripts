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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")

PARTICLES = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES.LUA")
SPARK_BAG = _CScript.S04260337395015127791801002349857("[M,M] SPARK.BAG")
CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")

dofile(".\\LUA\\INPUTS_HEADER.LUA")

local ParticlesParams = {
	CollisionDistance = 5,
	ParticlesLifeSpan = 400,
	IsTransparent = true,
	EmitterPositionVariance = 1,
	ParticlesPerSeconds = 100000,
	ParticlesStreak = 1,
	ParticlesRestitution = 0.8,
	IsAdditive = true,
	SelfIllumStrength = 0,
	MaxParticles = 20,
	EmitterVelocityVariance = 0,
	GLOBAL_ToneMappingFactor = 200,
	Name = "SparkS1" .. _CScript.S03770792633994897650922102349857039842514(),
	EmitterPosition = Vector4(1000, 1000, 1000) * 10,
	EmitterVelocity = Vector4(0.1, 0.05, 0.01) * 1000,
	ParticlesStartColor = Vector4(1.5, 1, 0.5, 1) * 4,
	ParticlesEndColor = Vector4(1.5, 1, 0.5, 1) * 0,
	Visual = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\FX\\Sparks\\SparkPhil.tga")
}

function InitSparks()
	SparkStack = {}
	SparkStackIndex = 1

	for i = 1, 8 do
		SparkStack[i] = {
			Emitter = {}
		}

		for k, v in pairs(ParticlesParams) do
			if isUserdataType(v) then
				SparkStack[i].Emitter[k] = v:Clone()
			else
				SparkStack[i].Emitter[k] = v
			end
		end

		SparkStack[i].Emitter.Name = "SparksCloud12" .. _CScript.S03770792633994897650922102349857039842514() .. i
		SparkStack[i].Emitter.Id = _EngineFuncs[359](PARTICLES, "CreateParticleSystem", SparkStack[i].Emitter)
		SparkStack[i].LifeTime = 0
	end
end

function EventFinishedLoaded(FinishedMedia)
	if FinishedMedia == PARTICLES then
		InitSparks()
	elseif FinishedMedia == SPARK_BAG then
		_CScript.S00351648439434560188607502349857039(SPARK_BAG, true)
	end
end

function Spark(PositionMatrix, SpeedMatrix)
	if not SparkStack then
		return
	end

	CamProxy = _EngineFuncs[354](CameraLua)

	if not CamProxy then
		return
	end

	local SizeFactor = (CamProxy.CameraMat.T - PositionMatrix.T):Norm()
	PositionMatrix.T.w = 1
	SparkStackIndex = SparkStackIndex + 1

	if SparkStackIndex > #SparkStack then
		SparkStackIndex = 1
	end

	for k, v in pairs(ParticlesParams) do
		if isUserdataType(v) then
			SparkStack[SparkStackIndex].Emitter[k] = v:Clone()
		else
			SparkStack[SparkStackIndex].Emitter[k] = v
		end
	end

	SizeFactor = SizeFactor * 0.00125 * 0.5
	SparkStack[SparkStackIndex].Emitter.ParticlesStartSize = SizeFactor
	SparkStack[SparkStackIndex].Emitter.ParticlesEndSize = SizeFactor
	SparkStack[SparkStackIndex].Emitter.EmitPosBox = PositionMatrix
	SparkStack[SparkStackIndex].Emitter.EmitSpeedBox = SpeedMatrix * 4
	SparkStack[SparkStackIndex].LifeTime = SparkStack[SparkStackIndex].Emitter.ParticlesLifeSpan * 0.5

	_EngineFuncs[359](PARTICLES, "UpdateParticleSystem", SparkStack[SparkStackIndex].Emitter.Id, SparkStack[SparkStackIndex].Emitter)
	_EngineFuncs[359](PARTICLES, "StartParticleSystem", SparkStack[SparkStackIndex].Emitter.Id)
end

function Update()
	if not SparkStack then
		return
	end

	local Numb = _CScript.S002917129185647812613225023498570(SPARK_BAG)

	for ui = 1, Numb do
		local PositionMat, SpeedMat = _EngineFuncs[389](SPARK_BAG, ui - 1)

		Spark(PositionMat, SpeedMat)
	end

	for i = 1, #SparkStack do
		if SparkStack[i].LifeTime > 0 then
			SparkStack[i].LifeTime = SparkStack[i].LifeTime - _CScript.S0920048163272665575829650234985703984()

			if SparkStack[i].LifeTime <= 0 then
				_EngineFuncs[359](PARTICLES, "StopParticleSystem", SparkStack[i].Emitter.Id)
			end
		end
	end
end

_EngineFuncs[377](100, "Update")

function End()
	return
end
