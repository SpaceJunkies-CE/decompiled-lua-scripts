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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")

function SOUND_LogOut(...)
	_EngineFuncs[349]("[MAN_SOUND]", ...)
end

MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")
WORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

local function SoundLogOut()
	return
end

local SndID = nil
local AmbientSound = {}
local PlayedAmbient = nil
local MusicSound = {}
local PlayedMusic = nil
local SoundOnPlayerBuffer = {}
local OneShotSounds = {}
local OneShotSoundsCounter = 0
local OneShotSoundsIdCounter = 0

function PreloadAI()
	MEDIA_Preload("Snd_Env.bnk")
	MEDIA_Preload("Snd_Mc.bnk")
	MEDIA_Preload("Snd_Music.bnk")
	MEDIA_Preload("Snd_Sfx.bnk")
	MEDIA_Preload("Snd_UI.bnk")
	MEDIA_Preload("Snd_Weapons.bnk")
	MEDIA_Preload("Snd_Music_Interactive.bnk")
	MEDIA_Preload("Snd_Vo.bnk")

	return MediasToPreload
end

function InitAI(obj)
	SoundLogOut("Init sound manager")

	SndID = _CScript.S089407029592557573503077023498570398("MAN:SOUND")

	PlayDefault()

	IsSpectator = _EngineFuncs[357](MAN_NET, "IsSpectator")

	if IsSpectator then
		_CScript.S09090914348596643789126702349857("STG_CasterMode", "ST_CasterMode_On")
	else
		_CScript.S09090914348596643789126702349857("STG_CasterMode", "ST_CasterMode_Off")
	end

	local hmd = _CScript.S097514829923711943842848023498570()

	if hmd == 4 then
		_CScript.S09090914348596643789126702349857("STG_ControllerName_Type", "SW_ControllerName_WindowsAR")
	elseif hmd == 3 then
		_CScript.S09090914348596643789126702349857("STG_ControllerName_Type", "SW_ControllerName_Vive")
	elseif hmd == 6 then
		OnIsPadModChanged(not INPUT_HasBothVRControllers())
		_EngineFuncs[377](304, "OnIsPadModChanged")
	else
		_CScript.S09090914348596643789126702349857("STG_ControllerName_Type", "SW_ControllerName_Rift")
	end

	_EngineFuncs[377](245, "OnPlayerSpawn")
	_EngineFuncs[377](305, "OnPlayerEnd")
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[165](OnLeaveSession)
end

function UpdateAI()
	UpdateSoundOnPlayer()
end

function UpdateOneShotSounds()
	local dt = _CScript.S0920048163272665575829650234985703984()

	for id, sound in pairs(OneShotSounds) do
		sound.LifeTime = sound.LifeTime - dt

		if sound.LifeTime <= 0 then
			_CScript.S0912000056649646670339030234985703984251(sound.SndID)
			_CScript.S089514360032763546075073023498570398(sound.SndID)

			OneShotSounds[id] = nil
			OneShotSoundsCounter = OneShotSoundsCounter - 1

			if OneShotSoundsCounter == 0 then
				_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "UpdateOneShotSounds")
			end
		end
	end
end

function UpdateSoundOnPlayer()
	if LocalPlayerMotion and LocalPlayerHeadSndID then
		local myHeadMat = _FFILocalFuncs[78](LocalPlayerMotion)

		_CScript.S09070326096332005113306202349857039842514(LocalPlayerHeadSndID, myHeadMat.T, -myHeadMat.K)

		if #SoundOnPlayerBuffer > 0 then
			for _, eventName in pairs(SoundOnPlayerBuffer) do
				LaunchSoundOnPlayer(eventName)
			end

			SoundOnPlayerBuffer = {}
		end
	end
end

function OnIsPadModChanged(ispadmode)
	if ispadmode then
		_CScript.S09090914348596643789126702349857("STG_ControllerName_Type", "SW_ControllerName_Ps4")
	else
		_CScript.S09090914348596643789126702349857("STG_ControllerName_Type", "SW_ControllerName_Move")
	end
end

function OnPlayerEnd(playerID)
	if PID_IsRealLocalPlayer(playerID) then
		SOUND_LogOut("Player ", playerID, " Ended")

		LocalPlayerMotion = nil
	end
end

function OnPlayerSpawn(playerID)
	if PID_IsRealLocalPlayer(playerID) then
		SOUND_LogOut("Player ", playerID, " spawned")

		local playerInfo = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayer", playerID)

		if playerInfo and playerInfo.lua then
			LocalPlayerMotion = _EngineFuncs[357](playerInfo.lua, "MotionHead")
		end

		if LocalPlayerMotion and not LocalPlayerHeadSndID then
			LocalPlayerHeadSndID = _CScript.S089407029592557573503077023498570398("MAN_SOUND:PlayerSource")
		end
	end
end

function OnLeaveSession()
	LocalPlayerMotion = nil
end

function OnMapLoaded()
	_CScript.S089911207579056319704596023498570(SndID, "Init_FadeIn_StartMap")
end

function OnDeleteWorld()
	_CScript.S0912000056649646670339030234985703984251(SndID)
end

function PlayDefault()
	SoundLogOut("PlayDefault")
	StopMusic()
end

function LaunchSoundOnPlayer(eventName)
	if LocalPlayerHeadSndID and LocalPlayerMotion then
		_CScript.S089911207579056319704596023498570(LocalPlayerHeadSndID, eventName)
	else
		table.insert(SoundOnPlayerBuffer, eventName)
		_EngineFuncs[346]("[GPP][MAN_SOUND] Tried to launch: '" .. tostring(eventName) .. "' (LocalPlayerHeadSndID does not exist)")
	end
end

function LaunchSound(eventName, pos, lifetime, rtpcs)
	rtpcs = rtpcs or {}
	OneShotSoundsCounter = OneShotSoundsCounter + 1
	OneShotSoundsIdCounter = OneShotSoundsIdCounter + 1
	local id = OneShotSoundsIdCounter
	OneShotSounds[id] = {
		SndID = _CScript.S089407029592557573503077023498570398("Man_Sound:OneShotSound:" .. id),
		LifeTime = lifetime
	}

	_CScript.S09070326096332005113306202349857039842514(OneShotSounds[id].SndID, pos, Vector4(1, 0, 0))

	for _, rtpc in pairs(rtpcs) do
		_CScript.S090802837791674067141196023498570398(OneShotSounds[id].SndID, rtpc.Name, rtpc.Value)
	end

	_CScript.S089911207579056319704596023498570(OneShotSounds[id].SndID, eventName)
	_EngineFuncs[356](MANOCCLUSOUND, "OcclusionOneShot", OneShotSounds[id].SndID, pos)

	if OneShotSoundsCounter == 1 then
		_EngineFuncs[377](100, "UpdateOneShotSounds")
	end
end

function SetMusic(name, PlayEvent, StopEvent)
	SoundLogOut("SetMusic", name, PlayEvent, StopEvent)

	MusicSound[name] = {
		Play = PlayEvent,
		Stop = StopEvent
	}
end

function PlayMusic(name)
	StopMusic()
	SoundLogOut("PlayMusic", name, MusicSound[name].Play)
	_CScript.S089911207579056319704596023498570(SndID, MusicSound[name].Play)

	PlayedMusic = name
end

function StopMusic()
	SoundLogOut("StopMusic")

	if PlayedMusic then
		if MusicSound[PlayedMusic].Stop then
			_CScript.S089911207579056319704596023498570(SndID, MusicSound[PlayedMusic].Stop)
		end

		PlayedMusic = nil
	end
end

function SetAmbientSound(name, PlayEvent, StopEvent)
	SoundLogOut("SetAmbientSound", name, PlayEvent, StopEvent)

	AmbientSound[name] = {
		Play = PlayEvent,
		Stop = StopEvent
	}
end

function PlayAmbientSound(name)
	SoundLogOut("PlayAmbientSound", name)

	if name ~= PlayedAmbient then
		StopAmbientSound()
		_CScript.S089911207579056319704596023498570(SndID, AmbientSound[name].Play)

		PlayedAmbient = name
	end
end

function StopAmbientSound()
	SoundLogOut("SoundLogOut")

	if PlayedAmbient then
		_CScript.S089911207579056319704596023498570(SndID, AmbientSound[PlayedAmbient].Stop)

		PlayedAmbient = nil
	end
end
