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

dofile(".\\LUA\\TOOLS.LUA")

PARTICLES = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES.LUA")
local ParticlesParams = {
	CollisionDistance = 3,
	ParticlesEndSize = 32,
	ParticlesStreak = 0,
	SelfIllumStrength = 0,
	ParticlesPerSeconds = 750,
	MaxParticles = 512,
	EmitterPositionVariance = 5,
	EmitterVelocityVariance = 0.01,
	ParticlesRestitution = 0,
	ParticlesLifeSpan = 500,
	ParticlesStartSize = 12,
	ParticlesStartColor = Vector4(0.8, 0.8, 0.8, 1),
	ParticlesEndColor = Vector4(0.8, 0.8, 0.8, 0),
	Visual = _CScript.S04260337395015127791801002349857("./DATA/MAPS/Blured_Circle.tga")
}
local SoundParams = {
	On = "Play_Pipe_O2_Leak",
	Off = "Stop_Pipe_O2_Leak",
	RTPCs = {}
}
local LastID = 0
local Leak = {}

local function UpdateSoundRTPCs(id)
	if Leak[id].SoundParams.RTPCs and #Leak[id].SoundParams.RTPCs > 0 then
		for _, rtpc in pairs(Leak[id].SoundParams.RTPCs) do
			_CScript.S090802837791674067141196023498570398(Leak[id].SndID, rtpc.Name, rtpc.Value)
		end
	end
end

function CreateLeak(position, velocity, particlesParams, soundParams)
	local newID = LastID + 1
	Leak[newID] = {}
	particlesParams = particlesParams or ParticlesParams
	particlesParams.EmitterPosition = position
	particlesParams.EmitterVelocity = velocity
	Leak[newID].Emitter = {}

	for k, v in pairs(particlesParams) do
		if isUserdataType(v) then
			Leak[newID].Emitter[k] = v:Clone()
		else
			Leak[newID].Emitter[k] = v
		end
	end

	Leak[newID].Emitter.Name = "MAN_LEAK:EMITTER" .. newID
	Leak[newID].EmitterID = _EngineFuncs[359](PARTICLES, "CreateParticleSystem", Leak[newID].Emitter)
	Leak[newID].SndID = _CScript.S089407029592557573503077023498570398("MAN_LEAK:LEAK" .. newID)
	Leak[newID].SoundParams = soundParams or SoundParams

	UpdateSoundRTPCs(newID)
	_CScript.S09070326096332005113306202349857039842514(Leak[newID].SndID, position, velocity:Normalize(true))

	LastID = newID

	return newID
end

function StartLeak(id)
	_EngineFuncs[359](PARTICLES, "StartParticleSystem", Leak[id].EmitterID)
	_CScript.S089911207579056319704596023498570(Leak[id].SndID, Leak[id].SoundParams.On)
end

function StopLeak(id)
	_EngineFuncs[359](PARTICLES, "StopParticleSystem", Leak[id].EmitterID)
	_CScript.S089911207579056319704596023498570(Leak[id].SndID, Leak[id].SoundParams.Off)
end

function DeleteLeak(id)
	_EngineFuncs[359](PARTICLES, "DestroyParticleSystem", Leak[id].EmitterID)
	_CScript.S089911207579056319704596023498570(Leak[id].SndID, Leak[id].SoundParams.Off)
	_CScript.S089514360032763546075073023498570398(Leak[id].SndID)

	Leak[id] = nil
end

function UpdateLeak(id, position, velocity, particlesParams, soundParams)
	if particlesParams then
		for k, v in pairs(particlesParams) do
			if isUserdataType(v) then
				Leak[id].Emitter[k] = v:Clone()
			else
				Leak[id].Emitter[k] = v
			end
		end
	end

	Leak[id].Emitter.EmitterPosition = position
	Leak[id].Emitter.EmitterVelocity = velocity

	_EngineFuncs[359](PARTICLES, "UpdateParticleSystem", Leak[id].EmitterID, Leak[id].Emitter)

	if soundParams then
		for k, v in pairs(soundParams) do
			Leak[id].SoundParams[k] = v
		end

		UpdateSoundRTPCs(id)
	end

	_CScript.S09070326096332005113306202349857039842514(Leak[id].SndID, position, velocity:Normalize(true))
end

function OnDeleteWorld()
	for id, leak in pairs(Leak) do
		DeleteLeak(id)
	end
end
