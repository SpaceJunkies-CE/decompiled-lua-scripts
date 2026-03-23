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
dofile(".\\LUA\\Curve2D.LUA")

PARTICLES = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES.LUA")
GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
SMOKES = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\SMOKES.LUA")

dofile(".\\LUA\\INPUTS_HEADER.LUA")

local ParticlesParams = {
	CollisionDistance = 5,
	EmitterPositionVariance = 1,
	ParticlesPerSeconds = 20,
	ParticlesEndSize = 600,
	ParticlesLifeSpan = 50,
	ParticlesRestitution = 0.8,
	IsTransparent = true,
	SelfIllumStrength = 0,
	MaxParticles = 1,
	EmitterVelocityVariance = 0,
	GLOBAL_ToneMappingFactor = 10,
	ParticlesStartSize = 36,
	Name = "Explode1" .. _CScript.S03770792633994897650922102349857039842514(),
	EmitterPosition = Vector4(1000, 1000, 1000) * 10,
	EmitterVelocity = Vector4(0.1, 0.05, 0.01) * 1000,
	ParticlesStartColor = Vector4(1, 1, 1, 1) * 1,
	ParticlesEndColor = Vector4(0, 0, 0, 1) * 1,
	ParticlesStreak = Vector4(0, 0, -1, 0),
	Visual = _CScript.S0425050575272361228949370234985703984251463("./data/assets/fx/TxaPhilippe/FireBallSmk3.txa")
}
ExplodeStack = {}
ExplodeStackIndex = 1

function InitCloudExplosion()
	for i = 1, 8 do
		ExplodeStack[i] = {
			Emitter = {}
		}

		for k, v in pairs(ParticlesParams) do
			if isUserdataType(v) then
				ExplodeStack[i].Emitter[k] = v:Clone()
			else
				ExplodeStack[i].Emitter[k] = v
			end
		end

		ExplodeStack[i].Emitter.Name = "ExplodesCloud" .. _CScript.S03770792633994897650922102349857039842514() .. i
		ExplodeStack[i].Emitter.Id = _EngineFuncs[359](PARTICLES, "CreateParticleSystem", ExplodeStack[i].Emitter)
		ExplodeStack[i].Blast = _CScript.S04260337395015127791801002349857("1 6 2 [Blast" .. i .. "] MODEL")
		ExplodeStack[i].BlastNeg = _CScript.S04260337395015127791801002349857("1 6 2 [BlastNeg" .. i .. "] MODEL")
		ExplodeStack[i].LifeTime = 0
	end
end

InitCloudExplosion()

function ExplodeCloud(Postion, Force, PeakColor, BottomColor, LifeTime, NumberOFSparks, ParticlesParamsOverride)
	Force = 1.5
	Postion.w = 1
	LifeTime = LifeTime or 1.2
	ParticlesParamsOverride = ParticlesParamsOverride or {}
	ParticlesParamsOverride = {}
	CamProxy = _EngineFuncs[354](CameraLua)

	if CamProxy and CamProxy.CameraMat and CamProxy.HeadtoCameraMat then
		HeadMat = CamProxy.HeadtoCameraMat * CamProxy.CameraMat
		ExplodeStackIndex = ExplodeStackIndex + 1

		if ExplodeStackIndex > #ExplodeStack then
			ExplodeStackIndex = 1
		end

		for k, v in pairs(ParticlesParams) do
			if isUserdataType(v) then
				ExplodeStack[ExplodeStackIndex].Emitter[k] = v:Clone()
			else
				ExplodeStack[ExplodeStackIndex].Emitter[k] = v
			end
		end

		for k, v in pairs(ParticlesParamsOverride) do
			if isUserdataType(v) then
				ExplodeStack[ExplodeStackIndex].Emitter[k] = v:Clone()
			else
				ExplodeStack[ExplodeStackIndex].Emitter[k] = v
			end
		end

		ExplodeStack[ExplodeStackIndex].Emitter.Name = "ExplosionEmitterCloud" .. _CScript.S03770792633994897650922102349857039842514() .. ExplodeStackIndex
		ExplodeStack[ExplodeStackIndex].Emitter.EmitterPosition = Postion
		local velocityNorm = 5 * Force * 0.05
		ExplodeStack[ExplodeStackIndex].Emitter.EmitterVelocity = (HeadMat.T - Postion):Normalize() * velocityNorm * 0
		ExplodeStack[ExplodeStackIndex].Emitter.EmitterVelocityVariance = velocityNorm * 0
		ExplodeStack[ExplodeStackIndex].Emitter.ParticlesLifeSpan = 800 * LifeTime
		ExplodeStack[ExplodeStackIndex].Emitter.EmitPosBox = Matrix() * 0.05
		ExplodeStack[ExplodeStackIndex].Emitter.EmitSpeedBox = Matrix() * 0.4
		ExplodeStack[ExplodeStackIndex].Emitter.EmitSpeedBox.T = HeadMat.K:Normalize() * 0
		ExplodeStack[ExplodeStackIndex].Emitter.EmitPosBox.T = Postion
		ExplodeStack[ExplodeStackIndex].LifeTimeMax = LifeTime
		ExplodeStack[ExplodeStackIndex].LifeTime = LifeTime
		ExplodeStack[ExplodeStackIndex].torchDir = HeadMat.K:Normalize()
		ExplodeStack[ExplodeStackIndex].torchPos = Postion
		ExplodeStack[ExplodeStackIndex].torchDir.w = 1.5

		_EngineFuncs[359](PARTICLES, "UpdateParticleSystem", ExplodeStack[ExplodeStackIndex].Emitter.Id, ExplodeStack[ExplodeStackIndex].Emitter)
		_EngineFuncs[359](PARTICLES, "StartParticleSystem", ExplodeStack[ExplodeStackIndex].Emitter.Id)

		local SmokeMat = Matrix() * 150
		SmokeMat.T = Postion

		_EngineFuncs[359](SMOKES, "Smoke", SmokeMat)

		SmokeMat = SmokeMat * 0.25

		AddSpark(SmokeMat, Matrix() * 2)
	end
end

function UpdateCloud()
	for i = 1, #ExplodeStack do
		if ExplodeStack[i].LifeTime > 0 then
			local lifeRatio = ExplodeStack[i].LifeTime / ExplodeStack[i].LifeTimeMax
			local LigthLife2 = math.sin(((lifeRatio / 2 + 0.5) * 0.98)^6 * math.pi * 1)
			LigthLife2 = LigthLife2 * LigthLife2
			local lightColor = Vector4(1, 0.5, 0.25, 1) * 2.5 * LigthLife2
			local direction = ExplodeStack[i].torchDir:Clone()
			direction.w = 1
			local lightColorSpot = Vector4(1, 0.5, 0.25, 1) * 8 * Curve2D_Clamped(1 - lifeRatio, {
				{
					0,
					1
				},
				{
					0,
					1
				},
				{
					0,
					0,
					1
				},
				{
					0.043,
					0.997,
					0
				},
				{
					0.156,
					0.098,
					0.134
				},
				{
					1,
					0,
					0.008
				}
			})
			lightColorSpot.w = 2 * lifeRatio

			_EngineFuncs[359](GraphicLists, "AddLight", 1, direction, ExplodeStack[i].torchPos, lightColorSpot, 400000, true, false)

			ExplodeStack[i].LifeTime = ExplodeStack[i].LifeTime - _CScript.S0920048163272665575829650234985703984() * 0.002

			if ExplodeStack[i].LifeTime <= 0 then
				_EngineFuncs[359](PARTICLES, "StopParticleSystem", ExplodeStack[i].Emitter.Id)
			end

			local Age = (1 - ExplodeStack[i].LifeTime / ExplodeStack[i].LifeTimeMax) * 1

			if Age > 0 and Age < 1 then
				local BlastMat = Matrix() * Age^0.6 * 450
				BlastMat.T = ExplodeStack[i].torchPos:Clone()
				BlastMat.T.w = 1

				_EngineFuncs[286](ExplodeStack[i].Blast, BlastMat)

				local BlastCol = lightColor * (1 - Age^1) * 0.005 * TONEMAP_GetStat() * 3

				_EngineFuncs[359](GraphicLists, "AddFBXToScene_VolumetricFog", ExplodeStack[i].Blast, BlastCol)

				BlastMat = BlastMat * -0.92

				_EngineFuncs[286](ExplodeStack[i].BlastNeg, BlastMat)
				_EngineFuncs[359](GraphicLists, "AddFBXToScene_VolumetricFog", ExplodeStack[i].BlastNeg, BlastCol)
			end
		end
	end
end

local ParticlesShardParams = {
	CollisionDistance = 5,
	EmitterPositionVariance = 100,
	ParticlesStreak = 1,
	ParticlesPerSeconds = 200000000,
	ParticlesLifeSpan = 4000,
	ParticlesRestitution = 0.8,
	SelfIllumStrength = 0,
	MaxParticles = 256,
	EmitterVelocityVariance = 1,
	ParticlesEndSize = 40,
	ParticlesStartSize = 4.4,
	Name = "Explode" .. _CScript.S03770792633994897650922102349857039842514(),
	EmitterPosition = Vector4(-50, 100, -30),
	EmitterVelocity = Vector4(0.1, 0.05, 0.01),
	ParticlesStartColor = Vector4(0, 0, 0, 1),
	ParticlesEndColor = Vector4(0.2, 0.2, 0.2, 0),
	Visual = _CScript.S04260337395015127791801002349857("./DATA/MAPS/Circle.tga")
}
ExplodeShardStack = {}
ExplodeShardStackIndex = 1

function InitShardExplosion()
	for i = 1, 8 do
		ExplodeShardStack[i] = {
			Emitter = {}
		}

		for k, v in pairs(ParticlesShardParams) do
			if isUserdataType(v) then
				ExplodeShardStack[i].Emitter[k] = v:Clone()
			else
				ExplodeShardStack[i].Emitter[k] = v
			end
		end

		ExplodeShardStack[i].Emitter.Name = "ExplodesSpark" .. _CScript.S03770792633994897650922102349857039842514() .. i
		ExplodeShardStack[i].Emitter.Id = _EngineFuncs[359](PARTICLES, "CreateParticleSystem", ExplodeShardStack[i].Emitter)
	end
end

InitShardExplosion()

function ExplodeShard(Postion, Force, PeakColor, BottomColor, LifeTime, NumberOFSparks, ParticlesParamsOverride)
	PeakColor = PeakColor or Vector4(1, 0.5, 0.25, 0.5)
	BottomColor = BottomColor or Vector4(1, 0, 0, 0.5)
	LifeTime = LifeTime or 1
	NumberOFSparks = NumberOFSparks or math.floor(math.random(1, 4))
	ParticlesParamsOverride = ParticlesParamsOverride or {}
	CamProxy = _EngineFuncs[354](CameraLua)

	if CamProxy and CamProxy.CameraMat and CamProxy.HeadtoCameraMat then
		HeadMat = CamProxy.HeadtoCameraMat * CamProxy.CameraMat
		ExplodeShardStackIndex = ExplodeShardStackIndex + 1

		if ExplodeShardStackIndex > #ExplodeShardStack then
			ExplodeShardStackIndex = 1
		end

		for k, v in pairs(ParticlesShardParams) do
			if isUserdataType(v) then
				ExplodeShardStack[ExplodeShardStackIndex].Emitter[k] = v:Clone()
			else
				ExplodeShardStack[ExplodeShardStackIndex].Emitter[k] = v
			end
		end

		for k, v in pairs(ParticlesParamsOverride) do
			if isUserdataType(v) then
				ExplodeShardStack[ExplodeShardStackIndex].Emitter[k] = v:Clone()
			else
				ExplodeShardStack[ExplodeShardStackIndex].Emitter[k] = v
			end
		end

		ExplodeShardStack[ExplodeShardStackIndex].Emitter.Name = "ExplosionEmitterSpark" .. _CScript.S03770792633994897650922102349857039842514() .. ExplodeShardStackIndex
		ExplodeShardStack[ExplodeShardStackIndex].Emitter.EmitterPosition = Postion
		local velocityNorm = 50 * Force
		ExplodeShardStack[ExplodeShardStackIndex].Emitter.EmitterVelocity = Vector4(0)
		ExplodeShardStack[ExplodeShardStackIndex].Emitter.EmitterVelocityVariance = velocityNorm
		ExplodeShardStack[ExplodeShardStackIndex].Emitter.ParticlesLifeSpan = 2 * LifeTime * 1000
		PeakColor.w = Force
		BottomColor.w = Force
		ExplodeShardStack[ExplodeShardStackIndex].NumberOFSparks = NumberOFSparks
		ExplodeShardStack[ExplodeShardStackIndex].MaxLifeTime = LifeTime
		ExplodeShardStack[ExplodeShardStackIndex].LifeTime = LifeTime
		ExplodeShardStack[ExplodeShardStackIndex].LigthPeakColor = PeakColor
		ExplodeShardStack[ExplodeShardStackIndex].LigthBottomColor = BottomColor
		ExplodeShardStack[ExplodeShardStackIndex].Range = (HeadMat.T - Postion):Norm() * 10
		ExplodeShardStack[ExplodeShardStackIndex].torchDir = (HeadMat.T - Postion):Normalize()
		ExplodeShardStack[ExplodeShardStackIndex].torchPos = Postion
		ExplodeShardStack[ExplodeShardStackIndex].torchDir.w = 1.5

		_EngineFuncs[359](PARTICLES, "StopParticleSystem", ExplodeShardStack[ExplodeShardStackIndex].Emitter.Id)
		_EngineFuncs[359](PARTICLES, "UpdateParticleSystem", ExplodeShardStack[ExplodeShardStackIndex].Emitter.Id, ExplodeShardStack[ExplodeShardStackIndex].Emitter)
		_EngineFuncs[359](PARTICLES, "StartParticleSystem", ExplodeShardStack[ExplodeShardStackIndex].Emitter.Id)
	end
end

function UpdateShards()
	for i = 1, #ExplodeShardStack do
		if ExplodeShardStack[i].LifeTime and ExplodeShardStack[i].LifeTime > 0 then
			local lifeRatio = ExplodeShardStack[i].LifeTime / ExplodeShardStack[i].MaxLifeTime
			local LigthLife2 = math.sin(((lifeRatio / 2 + 0.5) * 0.98)^14 * math.pi * ExplodeShardStack[i].NumberOFSparks)
			LigthLife2 = LigthLife2 * LigthLife2
			local lightColor = _FFILocalFuncs[163](ExplodeShardStack[i].LigthBottomColor, ExplodeShardStack[i].LigthPeakColor, LigthLife2) * 1.5 * LigthLife2

			_EngineFuncs[359](GraphicLists, "AddLight", 1, ExplodeShardStack[i].torchDir, ExplodeShardStack[i].torchPos, lightColor, ExplodeShardStack[i].Range, true)

			ExplodeShardStack[i].LifeTime = ExplodeShardStack[i].LifeTime - _CScript.S0920048163272665575829650234985703984()

			if ExplodeShardStack[i].LifeTime <= 0 then
				_EngineFuncs[359](PARTICLES, "StopParticleSystem", ExplodeShardStack[i].Emitter.Id)

				ExplodeShardStack[i].LifeTime = nil
			end
		end
	end
end

function Explode(Postion, Force, PeakColor, BottomColor, LifeTime, NumberOFSparks, ParticlesParamsOverride, Type)
	local explosionFunction = "Explode" .. (Type or "Cloud")

	_G[explosionFunction](Postion, Force, PeakColor, BottomColor, LifeTime, NumberOFSparks, ParticlesParamsOverride)
end

function Update()
	UpdateCloud()
	UpdateShards()
end

_EngineFuncs[377](100, "Update")

function End()
	return
end
