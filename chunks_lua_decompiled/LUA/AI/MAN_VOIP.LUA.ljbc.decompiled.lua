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

local function VOIPLogOut(...)
	_EngineFuncs[347]("##CD3D[VOIP]##C999 ", ...)
end

local function VOIPLogOutLight(...)
	_EngineFuncs[347]("##CD3D[VOIP]##C999 ", ...)
end

local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
local LUA_ManSave = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
local Microphone = _CScript.S0425050575272361228949370234985703984251463("PlayerVoice.MIC")
local VoIP = {}
local ForceVOIP = false
local LocalPeerID = -1
local TextureSize = Vector2(256, 256)
local SpeakerTextureSize, SpeakerTexture = nil
VOIPPlayers = {}

function PreloadAI()
	SpeakerTexture1 = MEDIA_Preload("./DATA/Assets/UI/INTELS/Speaker/speaker_0001.png")
	SpeakerTexture2 = MEDIA_Preload("./DATA/Assets/UI/INTELS/Speaker/speaker_0002.png")
	SpeakerTexture3 = MEDIA_Preload("./DATA/Assets/UI/INTELS/Speaker/speaker_0003.png")
	SpeakerTexture4 = MEDIA_Preload("./DATA/Assets/UI/INTELS/Speaker/speaker_0004.png")

	for peerID = 0, 5 do
		VOIPPlayers[peerID] = {
			VoiceTexture = MEDIA_Preload("VOICE W:" .. TextureSize.x .. " H:" .. TextureSize.y .. " B:4 T:0 Z:0 S:0 M:1 [VoiceOnPlayer:peer" .. peerID .. "] VOID"),
			SpeakerTexture = MEDIA_Preload("SPEAKER W:" .. TextureSize.x .. " H:" .. TextureSize.y .. " B:4 T:0 Z:0 S:0 M:1 [SpeakerOnPlayer:peer" .. peerID .. "] VOID")
		}
	end

	return MediasToPreload
end

function InitAI()
	VOIPLogOut("VOIP Manager Initialized")
	_EngineFuncs[377](7, "Render")
	_EngineFuncs[377](277, "OnTeamChanged")
	_EngineFuncs[166](UpdateLocalPeerID)
	_EngineFuncs[164](UpdateLocalPeerID)
	_EngineFuncs[165](OnLeaveSession)
	_EngineFuncs[169](OnPlayerLeave)

	LocalPeerID = _CScript.S06470345929670131697729902349857039842()

	VOIPLogOut("Local Peer ID:" .. LocalPeerID)
	_CScript.S06821499396472095140827802349857039(-1, Microphone)
	_EngineFuncs[377](100, "UpdateAI")
end

function UpdateLocalPeerID(peerID)
	LocalPeerID = peerID

	VOIPLogOut("Local Peer ID:" .. LocalPeerID)
end

function GetVOIPPlayersList()
	return VOIPPlayers
end

VOIPMutedPlayers = {}

function MutePlayer(peerID)
	VOIPPlayers[peerID].IsMuted = true
	local pid = VOIPPlayers[peerID].pid

	if pid ~= nil and pid ~= "" then
		VOIPMutedPlayers[pid] = true
	end

	VOIPLogOut("Mute PeerID: " .. peerID, pid)
	StopVOIP(peerID)
end

function UnMutePlayer(peerID)
	VOIPPlayers[peerID].IsMuted = false
	local pid = VOIPPlayers[peerID].pid

	if pid ~= nil and pid ~= "" then
		VOIPMutedPlayers[pid] = nil
	end

	VOIPLogOut("UnMute PeerID: " .. peerID, pid)
	PlayVOIP(peerID)
end

function StopVOIP(peerID)
	if peerID ~= LocalPeerID then
		VOIPLogOut("Stop VOIP for PeerID:", peerID, VOIPPlayers[peerID])

		if VOIPPlayers[peerID].SndID ~= nil then
			_CScript.S089911207579056319704596023498570(VOIPPlayers[peerID].SndID, "Stop_Emiter_Com_Team")
			_CScript.S089911207579056319704596023498570(VOIPPlayers[peerID].SndID, "Stop_Emiter_Com_Lobby")
			_CScript.S089911207579056319704596023498570(VOIPPlayers[peerID].SndID, "Stop_Emiter_Com_Enemies")
			_CScript.S089911207579056319704596023498570(VOIPPlayers[peerID].SndID, "Stop_Emiter_Com_F4All")

			VOIPPlayers[peerID].IsActive = false
		end
	end
end

function PlayVOIP(peerID)
	if peerID ~= LocalPeerID then
		local allowedToCommunicate = nil

		if ForceVOIP then
			allowedToCommunicate = true
		else
			VOIPPlayers[peerID].CommunicationAllowed = IsAllowedToCommunicateWithLocalPeer(peerID)
			allowedToCommunicate = VOIPPlayers[peerID].CommunicationAllowed == true
		end

		if not VOIPPlayers[peerID].IsMuted then
			if allowedToCommunicate == true then
				VOIPLogOut("Play ##C191TEAM ##C999VOIP for PeerID:" .. peerID .. " SndId:" .. VOIPPlayers[peerID].SndID)

				local spawnParams = _EngineFuncs[357](MAN_GAME, "GetPlayerSpawnParams", PID_GetRealPlayerIDFromPeer(peerID))

				if spawnParams.ComunicateOnlyWithTeam then
					if ForceVOIP then
						_CScript.S090004812230798216955974023498570398425146(VOIPPlayers[peerID].SndID, "Play_Emiter_Com_F4All", VOIPPlayers[peerID].VoIP)
					else
						_CScript.S090004812230798216955974023498570398425146(VOIPPlayers[peerID].SndID, "Play_Emiter_Com_Team", VOIPPlayers[peerID].VoIP)
					end
				else
					_CScript.S090004812230798216955974023498570398425146(VOIPPlayers[peerID].SndID, "Play_Emiter_Com_Lobby", VOIPPlayers[peerID].VoIP)
				end

				VOIPPlayers[peerID].IsActive = true
			else
				VOIPPlayers[peerID].IsActive = false
			end
		end
	end
end

function IsAllowedToCommunicateWithLocalPeer(peerID)
	local isOnMyTeam = not _CScript.S06701413753424859944311602349857039() and _EngineFuncs[357](MAN_PLAYER_INFO, "AreOnSameTeam", PID_GetRealPlayerIDFromPeer(LocalPeerID), PID_GetRealPlayerIDFromPeer(peerID))

	VOIPLogOut("isOnMyTeam local:" .. LocalPeerID .. " peerid:" .. peerID .. " = " .. tostring(isOnMyTeam))

	local spawnParams = _EngineFuncs[357](MAN_GAME, "GetPlayerSpawnParams", PID_GetRealPlayerIDFromPeer(peerID))

	VOIPLogOut("spawnParams:" .. tostring(spawnParams.ComunicateOnlyWithTeam == true))

	local areAllowedToComunicate = spawnParams.ComunicateOnlyWithTeam ~= true or isOnMyTeam

	return areAllowedToComunicate
end

function GetVoIP(peerID)
	if not VoIP[peerID] then
		if peerID == _CScript.S06470345929670131697729902349857039842() then
			VoIP[peerID] = Microphone
		else
			VoIP[peerID] = _CScript.S067318279091828910776882023498570398(peerID)
		end
	end

	return VoIP[peerID]
end

function InitPeerVOIP(peerID)
	StopVOIP(peerID)

	VOIPPlayers[peerID].Lua = _CScript.S0376022972781146433040980234985703984251463()
	VOIPPlayers[peerID].MotionID = LUA_GetMotionID(VOIPPlayers[peerID].Lua)
	VOIPPlayers[peerID].SndID = VOIPPlayers[peerID].SndID or _CScript.S089407029592557573503077023498570398("VOIP_" .. peerID)
	VOIPPlayers[peerID].VoIP = GetVoIP(peerID)
	VOIPPlayers[peerID].MaxDBLevel = 0
	VOIPPlayers[peerID].DBLevel = 0
	VOIPPlayers[peerID].VoiceAlpha = 0
	VOIPPlayers[peerID].IsDisplayed = false
	VOIPPlayers[peerID].StandByTime = 0
	VOIPPlayers[peerID].StandByTimer = 0
	VOIPPlayers[peerID].pid = VOIPPlayers[peerID].pid or _EngineFuncs[171](peerID)

	if VOIPMutedPlayers[VOIPPlayers[peerID].pid] then
		VOIPPlayers[peerID].IsMuted = true
	else
		VOIPPlayers[peerID].IsMuted = false

		PlayVOIP(peerID)
	end

	VOIPLogOutLight("Init PeerID: " .. peerID .. " with SndID:" .. VOIPPlayers[peerID].SndID, VOIPPlayers[peerID].pid, "Muted = ", VOIPPlayers[peerID].IsMuted)
	UpdateVoIPIfOnly2Players()
end

function OnPlayerDestroyed(peerID)
	VOIPLogOut("OnPlayerDestroyed ", peerID)

	VOIPPlayers[peerID].Lua = nil
	VOIPPlayers[peerID].MotionID = nil
	VOIPPlayers[peerID].DBLevel = 0
	VOIPPlayers[peerID].VoiceAlpha = 0
end

function OnLeaveSession()
	for peerID = 0, 5 do
		OnPlayerLeave(peerID)
	end
end

function OnPlayerLeave(peerID)
	VOIPLogOutLight("OnPlayerLeave PeerID: " .. peerID)
	StopVOIP(peerID)
	UpdateVoIPIfOnly2Players()

	if VOIPPlayers[peerID].SndID then
		_CScript.S089514360032763546075073023498570398(VOIPPlayers[peerID].SndID)
	end

	local voiceTexture = VOIPPlayers[peerID].VoiceTexture
	local speakerTexture = VOIPPlayers[peerID].SpeakerTexture
	VOIPPlayers[peerID] = {
		VoiceTexture = voiceTexture,
		SpeakerTexture = speakerTexture
	}
end

function OnTeamChanged()
	VOIPLogOut("OnTeamChanged")

	if not UpdateVoIPIfOnly2Players() then
		ForceUpdatePlay()
	end
end

function UpdateVoIPIfOnly2Players()
	local nbPlayers = 0
	local currentGameInfos = _EngineFuncs[357](MAN_GAME, "GetGameParams")
	local specialComGamemode = false
	local allowEnemiesCom = false

	if currentGameInfos ~= nil then
		specialComGamemode = currentGameInfos.ForceVOIPWhenOnly2Players == true
		allowEnemiesCom = currentGameInfos.AllowEnemiesCom
	end

	local players = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayerList")

	if specialComGamemode then
		for _, _ in pairs(players) do
			nbPlayers = nbPlayers + 1
		end

		VOIPLogOut("UpdateVoIPIfOnly2Players - Is Special Game Mode!")
		VOIPLogOut("UpdateVoIPIfOnly2Players - Nb Players:" .. nbPlayers)
	else
		VOIPLogOut("UpdateVoIPIfOnly2Players - Not Special Game Mode, move along!")
	end

	if _CScript.S06701413753424859944311602349857039() then
		ForceVOIP = true
	elseif specialComGamemode and nbPlayers == 2 or allowEnemiesCom then
		if not ForceVOIP then
			ForceVOIP = true

			VOIPLogOut("UpdateVoIPIfOnly2Players - ForceVOIP On")
			ForceUpdatePlay(players)

			return true
		end
	elseif ForceVOIP then
		ForceVOIP = false

		VOIPLogOut("UpdateVoIPIfOnly2Players - ForceVOIP OFF")
		ForceUpdatePlay(players)

		return true
	end
end

function ForceUpdatePlay(players)
	VOIPLogOut("ForceUpdatePlay")

	for peerID, voip in pairs(VOIPPlayers) do
		if peerID ~= LocalPeerID and voip.SndID and not voip.IsMuted then
			StopVOIP(peerID)
			PlayVOIP(peerID)
		end
	end
end

function UpdateAI()
	for peer, voip in pairs(VOIPPlayers) do
		if voip.MotionID then
			local mat = _FFILocalFuncs[78](voip.MotionID)
			local camMatrix = _EngineFuncs[352](WORLDIA, 10)

			if camMatrix then
				local Dist = mat.T - camMatrix.T
				voip.StandByTime = 1000 / Dist:Norm()
				voip.StandByTime = math.floor(4 - voip.StandByTime * 4)
				voip.StandByTime = math.min(math.max(voip.StandByTime, 0), 4)
				voip.StandByTimer = voip.StandByTimer + _CScript.S0920048163272665575829650234985703984() * 0.001
			end

			_CScript.S09070326096332005113306202349857039842514(voip.SndID, mat.T, -mat.K)
		else
			voip.StandByTimer = 0
			voip.StandByTime = 0
		end
	end

	local microOn = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "MicroVolumeOn")

	if microOn == nil then
		microOn = true
	end

	_CScript.S045617458013646462806717023498(_CScript.S09811270394213574386121902349857039() and microOn)
	UpdateVoiceAlpha()
end

function UpdateVoiceAlpha()
	local dtFactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local speakerCache = {}

	for peerID, voip in pairs(VOIPPlayers) do
		if voip.VoIP and voip.IsActive then
			local newDBLevel = math.min(math.max(0, 6 * _CScript.S08971644324691412708872302349857039842514(voip.VoIP)), 1)
			local lastDBLevel = voip.DBLevel

			if voip.DBLevel <= newDBLevel then
				voip.DBLevel = newDBLevel
			else
				voip.DBLevel = _CScript.S026414473385570074520150023498(newDBLevel, voip.DBLevel, 0.9^dtFactor)
			end

			voip.MaxDBLevel = _CScript.S026414473385570074520150023498(0, voip.MaxDBLevel, 0.995^dtFactor)
			voip.MaxDBLevel = math.max(voip.DBLevel, voip.MaxDBLevel)
			voip.DBRatio = voip.MaxDBLevel > 0 and math.min(math.max(0, voip.DBLevel / voip.MaxDBLevel), 1) or 0

			if voip.DBLevel > 0.05 then
				voip.VoiceAlpha = 1

				if not voip.IsDisplayed then
					_EngineFuncs[387](294, peerID)

					voip.IsDisplayed = true
				end
			else
				voip.VoiceAlpha = _CScript.S026414473385570074520150023498(0, voip.VoiceAlpha, 0.05^dtFactor)

				if voip.IsDisplayed and voip.VoiceAlpha <= 0.02 then
					_EngineFuncs[387](295, peerID)

					voip.IsDisplayed = false
				end
			end

			local tex = nil

			if voip.DBRatio > 0.9 then
				tex = SpeakerTexture4
			elseif voip.DBRatio > 0.6 then
				tex = SpeakerTexture3
			elseif voip.DBRatio > 0.3 then
				tex = SpeakerTexture2
			else
				tex = SpeakerTexture1
			end

			speakerCache[peerID] = {
				Media = tex,
				Alpha = voip.VoiceAlpha
			}
		else
			speakerCache[peerID] = {
				Alpha = 0,
				Media = SpeakerTexture1
			}
		end
	end

	_EngineFuncs[353](-1, 6, speakerCache)
end

local ShaderSpeakLevel = _EngineFuncs[292]([[

	#define PI 3.14
	#define BS 8
	float dbLevel = vector0.x;
	float time = vector0.y;
	float alpha = vector0.z;
	
	float x = TexCoord.x;
	float borderDecay = 5*pow((2*x*(1-x)),2);
	float curve = cos(2 * PI * (time + 5000 * x)/600);
	curve = (curve * dbLevel * borderDecay * 0.5) + 0.5;
	
	float dist = (curve - TexCoord.y);
	float factor = clamp((16 - 5000*pow(dist, 2))*alpha,0,1);
	float4 C = float4(1,1,1,factor);
	
	RETURN(C);
]])
local ShaderSpeaker = _EngineFuncs[292]([[
	/*float dbLevel = vector0.x;
	float time = vector0.y;*/
	float alpha = vector0.z;
	
	float4 C = FETCHCLAMP_B(tx0, TexCoord);
	C.a *= clamp(alpha,0,1);
	
	RETURN(C);
]])

function Render()
	local voiceChannelMuted = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "ChannelVoice") == "None"
	local voiceVolumeIsOn = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "VoiceVolumeOn") ~= false

	for peerID, voip in pairs(VOIPPlayers) do
		if voip.VoIP and voip.IsActive then
			if voip.StandByTime <= voip.StandByTimer and (not voip.LastVoiceDBRenderedValue or voip.LastVoiceDBRenderedValue ~= voip.DBLevel or voip.LastVoiceAlphaRenderedValue ~= voip.VoiceAlpha) then
				_CScript.S01360732760123114066574602349()
				_FFILocalFuncs[178](voip.VoiceTexture)
				_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 0))
				_FFILocalFuncs[173](false, false)
				_FFILocalFuncs[195]()
				_CScript.S02081439170481309821005802349857039842514(false, false)
				_CScript.S020514617049748632360762023498570398425146()
				_CScript.S089301670716120038480552023498570398(0, Vector4(voip.DBLevel, _CScript.S09231836102136961342571202349857039(), voip.VoiceAlpha, 0))

				if voiceVolumeIsOn and not voiceChannelMuted then
					_CScript.S01181055763692645060762502349857(Vector4(0, 0, TextureSize.x, TextureSize.y), ShaderSpeakLevel)
				end

				_CScript.S02081439170481309821005802349857039842514(false, false)
				_FFILocalFuncs[178]()
				_CScript.S02071769971596940578820602349857039842514()

				voip.StandByTimer = 0
				voip.LastVoiceDBRenderedValue = voip.DBLevel
				voip.LastVoiceAlphaRenderedValue = voip.VoiceAlpha
			end

			if voip.DBRatio then
				local tex = nil

				if voip.DBRatio > 0.9 then
					tex = SpeakerTexture4
				elseif voip.DBRatio > 0.6 then
					tex = SpeakerTexture3
				elseif voip.DBRatio > 0.3 then
					tex = SpeakerTexture2
				else
					tex = SpeakerTexture1
				end

				if not voip.LastSpeakerDBRenderedTex or voip.LastSpeakerDBRenderedTex ~= tex or voip.LastSpeakerAlphaRenderedValue ~= voip.VoiceAlpha then
					_CScript.S01360732760123114066574602349()
					_FFILocalFuncs[178](voip.SpeakerTexture)
					_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 0))
					_FFILocalFuncs[173](false, false)
					_FFILocalFuncs[195]()
					_CScript.S089301670716120038480552023498570398(0, Vector4(voip.DBLevel, _CScript.S09231836102136961342571202349857039(), voip.VoiceAlpha, 0))
					_CScript.S0891183274272391766701500234985703984(0, tex)
					_CScript.S01181055763692645060762502349857(Vector4(0, 0, TextureSize.x, TextureSize.y), ShaderSpeaker)
					_CScript.S02081439170481309821005802349857039842514(false, false)
					_FFILocalFuncs[178]()
					_CScript.S02071769971596940578820602349857039842514()

					voip.LastSpeakerDBRenderedTex = tex
					voip.LastSpeakerAlphaRenderedValue = voip.VoiceAlpha
				end
			end

			voip.IsDrawn = true
		elseif voip.IsDrawn then
			_CScript.S01360732760123114066574602349()
			_FFILocalFuncs[178](voip.VoiceTexture)
			_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 0))
			_FFILocalFuncs[178](voip.SpeakerTexture)
			_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 0))

			voip.LastSpeakerDBRenderedTex = nil
			voip.LastSpeakerAlphaRenderedValue = nil
			voip.LastVoiceDBRenderedValue = nil
			voip.LastVoiceAlphaRenderedValue = nil
			voip.IsDrawn = false
		end
	end
end

function GetSpeakerTexture(peerID)
	return VOIPPlayers[peerID].SpeakerTexture
end

function GetVoiceLineTexture(peerID)
	if not peerID or not VOIPPlayers[peerID] or not VOIPPlayers[peerID].VoiceTexture then
		_EngineFuncs[351]("[VoiceTexture]error on peer ", peerID)
		_EngineFuncs[349]("VOIPPlayers[peerID]=", VOIPPlayers[peerID])
	end

	return VOIPPlayers[peerID].VoiceTexture
end
