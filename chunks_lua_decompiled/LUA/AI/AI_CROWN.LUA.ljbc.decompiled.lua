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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_TRAIL.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_PROMPT_MESSAGE.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

local function SetStateWrapper(...)
	_EngineFuncs[347]("[KING] SetState ", ...)
	SetState(...)
end

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
MAN_DETECTION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DETECTION.LUA")
HUD_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
GAME_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_HOVER_UI = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HOVER_UI.LUA")
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")
local Watchdog = nil
local KingCustomShader = _EngineFuncs[292]([[
	float4 R;

	float4 camPos;
	if (input.InstanceID & 1) camPos = cameraTRight;  
	else camPos = cameraTLeft;
	float3 Eye = normalize(WorldPos-camPos.xyz);
	float incidence = abs(dot(PosNormale,Eye.xyz));
	float distAtt = saturate(ScreenPos.z / 2000);
	R.xyz = pow(1-incidence,1) * (0.25 + distAtt * 0.3) * FBX_vector0.xyz;

	R.a = 0;
	RETURN(R);
]])
local CurrentKing, KingInfos, KingModeStartTimestamp, LocalKingModeStartTimestamp, InitialSpawnedPosition, KingScoreChunchNumber, CrownLogo, CrownLogoOff, SphereObject, CrownObject, CrownColor, CrownPassEffectPos, CrownPassEffectPosStart, CrownLogoPassFBX, HasLaunchedKingFeedback, KingTrail, KingPrompt = nil
local IsInGame = false
local FirstSpawn = true
local CrownDetectionTrigger, CrownDetectedMotions = nil
local GetMasterFromNet = false

function PreloadAI(object)
	CrownLogo = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusKing.png")
	CrownLogoOff = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusWinnerGrey.png")

	PreloadTrail()

	FontMediaIndex = MEDIA_Preload(Font_ToString(FONTS.PlayerName))

	return MediasToPreload
end

function InitAI(object)
	this = object
	InitialSpawnedPosition = this.Matrix.T:Clone()

	_EngineFuncs[353](this.World, 40, _CScript.S03770792633994897650922102349857039842514())

	this.MotionID = _FFILocalFuncs[67](this.Matrix, true)
	this.SndID = _CScript.S089407029592557573503077023498570398(this.FBX .. "." .. this.NetName .. "." .. _CScript.S04490185084381500306389702349857039())
	SphereObject = _EngineFuncs[272](this.SceneMediaIndex, "GPE_Bonus_Capsule")
	CrownObject = _EngineFuncs[272](this.SceneMediaIndex, "GPE_Crown_3D")
	CrownObjectTransp = _EngineFuncs[272](this.SceneMediaIndex, "GPE_Crown_3D_Transp")

	LIB_Init()
	SetStateNetMode()
	SetStateWrapper("main", "Countdown", InitialSpawnedPosition)

	NetProxy.CountDownStart = _CScript.S06610442268839753174928102349857039842()
	CrownColor = Vector4(0.5, 0.5, 0.5, 1)
	local params = {
		Lifetime = 1000,
		Stride = 30,
		Tiling = 1000,
		Width = 30,
		Color = Vector4(0.95, 0.7, 0.1, 1),
		Offset = Vector4(0)
	}
	KingTrail = CreateTrail(params)

	OnLuaEnd(function ()
		DestroyTrail(KingTrail)
	end)
	_CScript.S08620667089072943714790102349857039842514632527(this.SceneMediaIndex, SphereObject, KingCustomShader, Shader_Transp)
	_CScript.S090313424021853155727062023498570398425146("RTPC_UI_King_CurrentScoreUpdate", 0)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](247, "OnPlayerDied")
	_EngineFuncs[377](279, "OnTeamStatChanged")
	_EngineFuncs[377](194, "OnGameStart")
	_EngineFuncs[377](195, "OnGameFinished")
	_EngineFuncs[159](this.NetID, OnChangeMaster)

	FirstSpawn = true
end

function UpdateAI()
	LIB_Update()
	UpdateColor()
	UpdateState("main")
	DisplayPromptMessages()
end

function UpdateColor()
	local colorFactor = 15 * TONEMAP_GetFixedStat()

	_FFILocalFuncs[213](this.SceneMediaIndex, SphereObject, 0, CrownColor * colorFactor)
end

function UpdateCrownRotation()
	local time = _CScript.S09231836102136961342571202349857039()
	local mat = this.Matrix:Clone()

	_FFILocalFuncs[153](mat, "K", math.pi / 4 * time * 0.001)

	mat.T = mat.T + Vector4(0, 0, 5) * math.cos(math.pi / 2 * time * 0.001)
	mat.I = mat.I * 2 * 100
	mat.J = mat.J * 2 * 100
	mat.K = mat.K * 2 * 100

	_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, CrownObject, mat)
	_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, CrownObjectTransp, mat)
	_CScript.S07840624901410160186188502349857039842514632527(this.SceneMediaIndex, CrownObject)
end

function OnGameStart()
	IsInGame = true
end

function OnGameFinished()
	IsInGame = false
end

function OnChangeMaster(id, oldMaster, newMaster)
	_EngineFuncs[347]("[KING]OnChangeMaster", ": id = ", id, ", oldMaster = ", oldMaster, ", newMaster = ", newMaster, ", MasterPrio = ", NetProxy.MasterPrio)

	if IsMaster() then
		_EngineFuncs[347]("[KING] You became master (peerID = ", _CScript.S06470345929670131697729902349857039842(), ")")
	else
		GetMasterFromNet = false

		_EngineFuncs[347]("[KING] Peer (= ", _CScript.S064917547925152843603234023498570398425(this.NetID), ") became master")
	end
end

function OnTeamStatChanged(EventID, TeamID, NewTeamStats, OldTeamStats)
	_CScript.S090313424021853155727062023498570398425146("RTPC_UI_King_CurrentScoreUpdate", NewTeamStats.Score)
end

function OnPlayerDied(playerID, deadEnterInfos)
	_EngineFuncs[347]("[KING] OnPlayerDied ", playerID, deadEnterInfos, CurrentKing)

	if IsMaster() and PID_IsMaster(CurrentKing) and IsInStates("main", "HasKing") then
		if playerID == CurrentKing then
			_EngineFuncs[347]("[KING] OnKingDied ", playerID, CurrentKing)
			OnKingDied(deadEnterInfos)
		elseif deadEnterInfos.Shooter == CurrentKing then
			OnKingKilledPlayer(playerID, deadEnterInfos)
		end
	end
end

function OnKingDied(deadEnterInfos)
	_EngineFuncs[347]("[KING] OnKingDied ", deadEnterInfos)

	local killer, killerIsEnnemy = GetKillerForKing(CurrentKing, deadEnterInfos)

	_EngineFuncs[347]("[KING] final killer ", killer)

	local pos = nil

	if deadEnterInfos.Type ~= 12 then
		pos = deadEnterInfos.PositionOfDeath:Clone()
	end

	TryGiveKing(killer, deadEnterInfos.TimeStamp, pos, killerIsEnnemy)
end

function TryGiveKing(potentialNewKing, timestamp, lastKingPosition, killerIsEnnemy)
	_EngineFuncs[347]("[KING] TryGiveKing potentialNewKing = ", potentialNewKing, " timestamp = ", timestamp, " lastKingPosition = ", lastKingPosition, " killerIsEnnemy ", killerIsEnnemy, " CurrentKing ", CurrentKing)

	if killerIsEnnemy == nil then
		killerIsEnnemy = not _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", CurrentKing, potentialNewKing)
	end

	local isKillOutsideArea = nil

	if lastKingPosition then
		if _EngineFuncs[357](GAME_MANAGER, "GetNumberOfGameArea") == 0 then
			isKillOutsideArea = false
		else
			local area = _EngineFuncs[357](GAME_MANAGER, "FindPointGameArea", lastKingPosition)
			isKillOutsideArea = not area
		end
	else
		isKillOutsideArea = true
	end

	local kingDeathPosition = nil

	if not isKillOutsideArea and (not potentialNewKing or killerIsEnnemy) then
		kingDeathPosition = lastKingPosition
	end

	_EngineFuncs[347]("[KING] kingDeathPosition ", kingDeathPosition, " isKillOutsideArea ", isKillOutsideArea, " killerIsEnnemy ", killerIsEnnemy)

	local newKing = nil

	if potentialNewKing then
		local killerInfos = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayer", potentialNewKing)
		local isKillerAlive = _EngineFuncs[352](killerInfos.lua, 17)

		if isKillerAlive then
			local isNewKingInLocker = _EngineFuncs[357](MAN_VAR, "GetPlayerInLockerRoom", potentialNewKing)

			if not isNewKingInLocker then
				newKing = potentialNewKing
			else
				_EngineFuncs[347]("[KING] possible king is in locker")

				kingDeathPosition = nil
			end
		else
			_EngineFuncs[347]("[KING] possible king is dead")

			kingDeathPosition = nil
		end
	end

	if newKing then
		_EngineFuncs[347]("[KING] new king ", newKing)

		local pos = nil

		if newKing ~= CurrentKing then
			pos = CrownPassEffectPos or lastKingPosition
		end

		local infos = {
			King = newKing,
			CrownPassEffectPos = pos,
			TimeStamp = timestamp
		}

		NET_SetMasterPrio(10)

		local newKingPeerID = PID_GetPeerMaster(newKing)

		_EngineFuncs[347]("[KING] NET_GiveMaster ", newKing, " peer ", newKingPeerID)
		_CScript.S0663127888125375963576500234985703(this.NetID, newKingPeerID)
		_EngineFuncs[155](this.NetID, nil, "NetGiveMaster", infos)
	else
		_EngineFuncs[347]("[KING] respawn crown")
		SetStateWrapper("main", "Spawned", kingDeathPosition)
	end
end

function NetGiveMaster(infos)
	_EngineFuncs[347]("[KING] NetGiveMaster ", infos)

	if PID_IsMaster(infos.King) then
		local localPlayerLUA = _EngineFuncs[352](this.World, 44)
		local isAlive = _EngineFuncs[352](localPlayerLUA, 17)

		if isAlive then
			NetProxy.CurrentKing = infos.King
			NetProxy.KingModeStartTimestamp = infos.TimeStamp
			NetProxy.CrownPassEffectPos = infos.CrownPassEffectPos or false
			GetMasterFromNet = true

			NET_SetMasterPrio(10)
		else
			local seenPlayers = {}
			local killer, killerIsEnnemy = nil
			local lastKiller = infos.King
			local deadEnterInfos = _EngineFuncs[357](localPlayerLUA, "GetLastDeathInfos")

			while not isAlive do
				killer, killerIsEnnemy = GetKillerForKing(lastKiller, deadEnterInfos)
				local killerLUA = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayer", killer).lua
				isAlive = _EngineFuncs[352](killerLUA, 17)

				if isAlive then
					local pos = nil

					if deadEnterInfos.Type ~= 12 then
						pos = deadEnterInfos.PositionOfDeath:Clone()
					end

					TryGiveKing(killer, deadEnterInfos.TimeStamp, pos, killerIsEnnemy)
				elseif seenPlayers[killer] then
					SetStateWrapper("main", "Spawned")

					break
				else
					seenPlayers[killer] = true
					lastKiller = killer
					deadEnterInfos = _EngineFuncs[357](killerLUA, "GetLastDeathInfos")
				end
			end
		end
	end
end

function OnKingKilledPlayer(playerID, deadEnterInfos)
	if KingModeStartTimestamp < deadEnterInfos.TimeStamp then
		local areOnSameTeam = _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", playerID, CurrentKing)

		if not areOnSameTeam and IsInGame then
			_EngineFuncs[356](PLAYER_MANAGER, "NetAddScore", CurrentKing, 5, nil, deadEnterInfos.TimeStamp)
			_EngineFuncs[356](MAN_HOVER_UI, "addHoverUI", deadEnterInfos.PositionOfDeath, LOC("KING_Plus_x_points", 5), Vector4(1, 1, 0, 1), 3)
		end
	end
end

function CountdownEnter(pos)
	pos = pos or GetSpawnMatrix() or InitialSpawnedPosition

	SetCrownPassEffectPos(nil)

	if pos then
		SetPosition(pos)
	end

	local params = {
		Text = "",
		OutOfViewBothTextLogo = true,
		Scale = 1,
		MaxDistanceFactor = 1.25,
		HideArrow = true,
		MinDistanceFactor = 0.5,
		Icon = -1,
		OccludedText = -1,
		OutOfViewText = -1,
		SceneIDX = this.SceneMediaIndex,
		ObjectIDX = this.Object,
		WorldOffset = Vector4(0, 0, 0),
		OutOfViewIcon = CrownLogoOff,
		OccludedIcon = CrownLogoOff
	}
	CrownIntelIndex = _EngineFuncs[359](MAN_INTEL, "RegisterIntel", params)

	_FFILocalFuncs[103](this.SceneMediaIndex, SphereObject, false)
	_FFILocalFuncs[103](this.SceneMediaIndex, CrownObject, true)
	_FFILocalFuncs[103](this.SceneMediaIndex, CrownObjectTransp, false)
	_CScript.S090313424021853155727062023498570398425146("RTPC_UI_King_CurrentScoreUpdate", 0)

	CrownColor = Vector4(0.5, 0.5, 0.5, 1)
end

function CountdownUpdate()
	local timeElapsed = _CScript.S06610442268839753174928102349857039842() - NetProxy.CountDownStart
	local countdownMS = math.max(0, 25000 - timeElapsed)
	local countdown = math.min(math.max(math.ceil(countdownMS * 0.001), 0), 25000)
	local text = LOC("INTEL_SpawnIn", countdown)

	if not IsCrownOccluded() then
		local cosFactor = math.cos(2 * math.pi * timeElapsed / 1000 + math.pi / 2)
		local pos = this.Matrix.T - this.Matrix.K * (140 + cosFactor * 3)

		DisplayText(text, pos)

		local instructionPos = this.Matrix.T + this.Matrix.K * (140 + cosFactor * 3)
		local instructionText = LOC("INTEL_REACH")

		DisplayText(instructionText, instructionPos)
	end

	UpdateCrownRotation()

	local params = {
		OutOfViewText = text,
		OccludedText = text
	}

	_EngineFuncs[356](MAN_INTEL, "UpdateIntelParams", CrownIntelIndex, params)

	if timeElapsed > 25000 and IsMaster() then
		SetStateWrapper("main", "Spawned", this.Matrix.T:Clone())
	end
end

function CountdownExit()
	ClearIntel()
end

function SpawnedEnter(pos)
	pos = pos or GetSpawnMatrix() or InitialSpawnedPosition

	SetCrownPassEffectPos(nil)

	if pos then
		SetPosition(pos)
	end

	local params = {
		Text = "",
		OutOfViewBothTextLogo = true,
		Scale = 1,
		MaxDistanceFactor = 1.25,
		HideArrow = true,
		MinDistanceFactor = 0.5,
		Icon = -1,
		OutOfViewText = -1,
		SceneIDX = this.SceneMediaIndex,
		ObjectIDX = this.Object,
		WorldOffset = Vector4(0, 0, 0),
		OutOfViewIcon = CrownLogo,
		OccludedText = LOC("INTEL_CAPTURE"),
		OccludedIcon = CrownLogo
	}
	CrownIntelIndex = _EngineFuncs[359](MAN_INTEL, "RegisterIntel", params)

	_FFILocalFuncs[103](this.SceneMediaIndex, SphereObject, false)
	_FFILocalFuncs[103](this.SceneMediaIndex, CrownObject, false)
	_FFILocalFuncs[103](this.SceneMediaIndex, CrownObjectTransp, true)

	CrownColor = Vector4(0.6, 0.3, 0, 1)
	CrownDetectionTrigger = _EngineFuncs[178](this.Matrix, true, OnEnterCrownDetectionTrigger, OnLeaveCrownDetectionTrigger)

	_CScript.S0637145848623933151587270234985703984251463(CrownDetectionTrigger, Vector4(), 100)

	CrownDetectedMotions = {}

	if FirstSpawn then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_Match_CrownSpawn")

		FirstSpawn = false
	else
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_Match_CrownRespawn")
	end

	_CScript.S090313424021853155727062023498570398425146("RTPC_UI_King_CurrentScoreUpdate", 0)
end

function OnEnterCrownDetectionTrigger(motionList, luaList)
	local players = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayerList")

	for playerID, playerInfo in pairs(players) do
		if PID_IsMaster(playerID) then
			local localPlayerLua = playerInfo.lua

			if localPlayerLua then
				for key, motionID in pairs(motionList) do
					if luaList[key] and luaList[key] == localPlayerLua and bit.band(_EngineFuncs[243](motionID), 4) > 0 then
						CrownDetectedMotions[motionID] = luaList[key]
					end
				end
			end
		end
	end
end

function OnLeaveCrownDetectionTrigger(motionList, luaList)
	for key, motionID in pairs(motionList) do
		CrownDetectedMotions[motionID] = nil
	end
end

function SpawnedUpdate()
	if not IsCrownOccluded() then
		local timeElapsed = _CScript.S06610442268839753174928102349857039842() - NetProxy.CountDownStart
		local cosFactor = math.cos(2 * math.pi * timeElapsed / 1000 + math.pi / 2)
		local instructionPos = this.Matrix.T + this.Matrix.K * (140 + cosFactor * 3)
		local instructionText = LOC("INTEL_CAPTURE")

		DisplayText(instructionText, instructionPos)
	end

	UpdateCrownRotation()
	UpdateProximitySensor()
end

function SpawnedExit()
	_CScript.S0519022455702650213672750234985703984(CrownDetectionTrigger)

	CrownDetectionTrigger = nil
	CrownDetectedMotions = {}

	ClearIntel()
end

function UpdateProximitySensor()
	local players = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayerList")

	for playerID, playerInfo in pairs(players) do
		if PID_IsMaster(playerID) then
			local localPlayerLUA = playerInfo.lua

			if localPlayerLUA then
				local isAlive = _EngineFuncs[352](localPlayerLUA, 17)

				if isAlive then
					local hasLocalPlayerInside = false

					for _, _ in pairs(CrownDetectedMotions) do
						hasLocalPlayerInside = true

						break
					end

					if hasLocalPlayerInside then
						NET_SetMasterPrio(5)

						if IsMaster() then
							SetStateWrapper("main", "HasKing", {
								IsPickuped = true,
								King = playerID,
								TimeStamp = _CScript.S06610442268839753174928102349857039842()
							})
						end
					end
				end
			end
		end
	end
end

function HasKingEnter(infos)
	_EngineFuncs[347]("[KING] HasKingEnter ", infos)
	_CScript.S081711314575663194671414023498570(this.SceneMediaIndex)

	CurrentKing = infos.King
	KingInfos = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayer", CurrentKing)
	KingModeStartTimestamp = infos.TimeStamp
	LocalKingModeStartTimestamp = _CScript.S06610442268839753174928102349857039842()

	if infos.CrownPassEffectPos then
		CrownPassEffectPosStart = CrownPassEffectPos or infos.CrownPassEffectPos or nil
	end

	KingScoreChunchNumber = 0

	if IsMaster() then
		NetProxy.CurrentKing = CurrentKing
		NetProxy.KingModeStartTimestamp = KingModeStartTimestamp
		NetProxy.CrownPassEffectPos = infos.CrownPassEffectPos or false

		if not PID_IsMaster(CurrentKing) then
			local currentKingPeerID = PID_GetPeerMaster(CurrentKing)

			_EngineFuncs[347]("[KING] NET_GiveMaster ", CurrentKing, " peer ", currentKingPeerID)
			_CScript.S0663127888125375963576500234985703(this.NetID, currentKingPeerID)
			NET_SetMasterPrio(5)
		else
			NET_SetMasterPrio(10)
		end
	end

	local kingTeamID = GetPlayerTeam(CurrentKing)

	_EngineFuncs[356](GAME_MANAGER, "SetCurrentKing", CurrentKing)

	local teamScore = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamStats", kingTeamID).Score

	_CScript.S090313424021853155727062023498570398425146("RTPC_UI_King_CurrentScoreUpdate", teamScore)

	HasLaunchedKingFeedback = false

	if infos.IsPickuped then
		CrownPassEffectPosStart = nil

		LaunchKingFeedbacks()
	end

	Watchdog = 0
	KillLogTimer = 0
end

function HasKingUpdate()
	if CurrentKing ~= NetProxy.CurrentKing then
		HasKingExit()
		HasKingEnter({
			King = NetProxy.CurrentKing,
			TimeStamp = NetProxy.KingModeStartTimestamp,
			CrownPassEffectPos = NetProxy.CrownPassEffectPos,
			IsPickuped = not GetMasterFromNet
		})

		GetMasterFromNet = false
	end

	if KillLogTimer then
		if KillLogTimer > 500 then
			_EngineFuncs[356](PLAYER_MANAGER, "AddKingToLogDisplay", CurrentKing)

			KillLogTimer = nil
		else
			KillLogTimer = KillLogTimer + _CScript.S0920048163272665575829650234985703984()
		end
	end

	if CrownPassEffectPosStart and KingModeStartTimestamp then
		local kingPos = _EngineFuncs[352](KingInfos.lua, 23)
		local kingModeTimer = _CScript.S06610442268839753174928102349857039842() - LocalKingModeStartTimestamp
		local localTimerBuffer = 800 + KingModeStartTimestamp - LocalKingModeStartTimestamp

		if kingModeTimer < localTimerBuffer then
			local nextCrownPassEffectPos = _FFILocalFuncs[163](CrownPassEffectPosStart, kingPos, math.min(math.max(0, kingModeTimer / localTimerBuffer), 1)^0.5)

			SetCrownPassEffectPos(nextCrownPassEffectPos)
		else
			LaunchKingFeedbacks()
			SetCrownPassEffectPos(nil)
		end
	end

	if IsMaster() then
		if not PID_IsMaster(CurrentKing) then
			NET_SetMasterPrio(5)

			Watchdog = Watchdog + _CScript.S0920048163272665575829650234985703984()

			if Watchdog >= 2000 then
				SetStateWrapper("main", "Spawned")
			end

			return
		elseif _EngineFuncs[352](KingInfos.lua, 17) then
			NET_SetMasterPrio(10)
		end

		local kingModeTimer = _CScript.S06610442268839753174928102349857039842() - KingModeStartTimestamp

		if kingModeTimer >= 800 then
			local timerWithoutBuffer = kingModeTimer - 800
			local newKingScoreChunchNumber = math.floor(timerWithoutBuffer / 1500)

			if KingScoreChunchNumber < newKingScoreChunchNumber and 1 > 0 then
				if IsInGame then
					_EngineFuncs[356](PLAYER_MANAGER, "NetAddScore", CurrentKing, 1, nil, _CScript.S06610442268839753174928102349857039842())
				end

				KingScoreChunchNumber = newKingScoreChunchNumber
			end
		end
	else
		Watchdog = 0
	end
end

function HasKingExit()
	RemoveKingFeedbacks()
	_EngineFuncs[356](GAME_MANAGER, "SetCurrentKing", nil)

	CurrentKing = nil
	KingInfos = nil
	KingModeStartTimestamp = nil
	KingScoreChunchNumber = nil
end

function SetPosition(newPos)
	local mat = Matrix()
	mat.T = newPos
	this.Matrix = mat:Clone()
	mat.I = mat.I * 2 * 100
	mat.J = mat.J * 2 * 100
	mat.K = mat.K * 2 * 100

	_EngineFuncs[286](this.SceneMediaIndex, mat)
	_CScript.S09070326096332005113306202349857039842514(this.SndID, mat.T, mat.I)
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function DisplayPrompt(text)
	if KingPrompt then
		DestroyPromptMessage(KingPrompt)
	end

	KingPrompt = CreatePromptMessageStr(text, 13, 2000, ClearMessage, false, true)
end

function ClearMessage(promptID)
	if KingPrompt == promptID then
		KingPrompt = nil
	end
end

function DisplayText(text, pos)
	local cameraMatrix = _EngineFuncs[352](this.World, 10)
	local dist = (cameraMatrix.T - pos):Norm()
	pos.w = 500 / dist
	local color = Vector4(1, 1, 1, 1)
	color.w = math.min(math.max(0, (dist - 100) / 250), 1)

	Draw2DText(pos, text, color, true, Vector4(), FontMediaIndex)
end

function SetCrownPassEffectPos(pos)
	if not CrownPassEffectPos and pos then
		StartTrail(KingTrail)
		_FFILocalFuncs[103](this.SceneMediaIndex, SphereObject, false)
		_FFILocalFuncs[103](this.SceneMediaIndex, CrownObject, false)
		_FFILocalFuncs[103](this.SceneMediaIndex, CrownObjectTransp, true)
	elseif not pos and CrownPassEffectPos then
		StopTrail(KingTrail)
		_CScript.S081711314575663194671414023498570(this.SceneMediaIndex)
	end

	if pos then
		local mat = Matrix()
		mat.T = pos
		mat.I = mat.I * 2 * 25
		mat.J = mat.J * 2 * 25
		mat.K = mat.K * 2 * 25

		_EngineFuncs[286](this.SceneMediaIndex, mat)
		SetTrailParams(KingTrail, {
			Offset = pos
		})
	end

	CrownPassEffectPos = pos
end

function IsCrownOccluded()
	local headMat = _EngineFuncs[352](CAMERALUA, 1)
	local dir = (this.Matrix.T - headMat.T):Normalize()
	local dist = (this.Matrix.T - headMat.T):Norm()
	local excludeFlags = bit.bor(4, 32, 2048, 4096, 1073741824, 512, 1024, 2, 1048576)
	local queryID = _FFILocalFuncs[57](headMat.T, dir, dist, 1, bit.bnot(bit.bor(1048576, 1073741824, 268435456, 8192)) - 32, excludeFlags)
	local result = _EngineFuncs[182]()
	local count = result[queryID] and #result[queryID] or 0

	return count > 0
end

function ClearIntel()
	if CrownIntelIndex then
		_EngineFuncs[359](MAN_INTEL, "UnregisterIntel", CrownIntelIndex, 0)

		CrownIntelIndex = nil
	end
end

function LaunchKingFeedbacks()
	if HasLaunchedKingFeedback then
		return
	end

	local kingTeamID = GetPlayerTeam(CurrentKing)

	if not PID_IsRealLocalPlayer(CurrentKing) then
		if KingInfos and KingInfos.lua then
			local pos = _EngineFuncs[352](KingInfos.lua, 23)

			_EngineFuncs[356](MAN_FX, "StartCrownParticles", pos)
			_EngineFuncs[356](MAN_DETECTION, "ForceDetection", KingInfos.lua, true)
		end

		_EngineFuncs[356](MAN_INTEL, "SetSlave3CStatus", CurrentKing, 3)

		if KingInfos and KingInfos.lua then
			local areOnSameTeam = _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", CurrentKing, PID_GetRealLocalPlayerID())

			if areOnSameTeam then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_King_TeamMateHasCrown")
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_King_EnemyHasCrown")
			end

			if kingTeamID == 0 then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_Match_CrownBlueTeam")
			elseif kingTeamID == 1 then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_Match_CrownRedTeam")
			end
		end
	else
		if KingInfos and KingInfos.lua then
			_EngineFuncs[356](KingInfos.lua, "LaunchPlayerBonusForKing", this.ArmorPercentage)
		end

		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_Match_CrownGet")
		_EngineFuncs[356](HUD_MANAGER, "SetIsKing", true)
	end

	HasLaunchedKingFeedback = true
end

function RemoveKingFeedbacks()
	if CurrentKing then
		if not PID_IsRealLocalPlayer(CurrentKing) then
			local playerInfos = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayer", CurrentKing)

			if playerInfos and playerInfos.lua then
				_EngineFuncs[356](MAN_DETECTION, "ForceDetection", playerInfos.lua, false)
			end

			_EngineFuncs[356](MAN_INTEL, "SetSlave3CStatus", CurrentKing, 0)
		else
			_EngineFuncs[356](HUD_MANAGER, "SetIsKing", false)
		end
	end
end

function GetKillerForKing(deadPlayerID, deadEnterInfos)
	local killer = deadEnterInfos.Shooter
	local killerIsEnnemy = killer and not _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", deadPlayerID, killer)

	if not killer or not killerIsEnnemy then
		local playersGivingDamages = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayerGivingDamageSince", deadPlayerID, 10000, deadEnterInfos.TimeStamp)
		local bestHitTime, newKiller = nil
		local newKillerIsEnnemy = false

		for _, playerGivingDamages in pairs(playersGivingDamages) do
			local areOnSameTeam = _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", deadPlayerID, playerGivingDamages.playerID)

			_EngineFuncs[349]("[KING] test player ", playerGivingDamages.playerID, " giving damage at ", playerGivingDamages.HitTime, " is in same team = ", areOnSameTeam, " is killer nenemy = ", newKillerIsEnnemy)

			if (not bestHitTime or bestHitTime < playerGivingDamages.HitTime) and playerGivingDamages.playerID ~= deadPlayerID and (not areOnSameTeam or not newKillerIsEnnemy) then
				_EngineFuncs[349]("[KING] new best")

				bestHitTime = playerGivingDamages.HitTime
				newKiller = playerGivingDamages.playerID
				newKillerIsEnnemy = not areOnSameTeam
			end
		end

		if newKiller then
			killer = newKiller
			killerIsEnnemy = newKillerIsEnnemy
		end
	end

	return killer, killerIsEnnemy
end

function End()
	ClearIntel()
	RemoveKingFeedbacks()
end

Spawners = {}

function AddSpawner(name, pos)
	Spawners[name] = {
		Pos = pos
	}
end

function FuncSortSpawner(spw1, spw2)
	return spw2.Dist < spw1.Dist
end

function GetSpawnMatrix()
	local bestSpawn = nil
	local playerPos = {}
	local spawnersDist = {}
	local nbSortedSpawners = 0
	local time = _CScript.S06610442268839753174928102349857039842()
	local tagSpawn = {
		pID = playerID,
		tID = teamID,
		r = respawn,
		ms = masterSpawner
	}
	players = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayerList")

	for playID, player in pairs(players) do
		player.Pos = _FFILocalFuncs[79](LUA_GetMotionID(player.lua))
	end

	for k, spawner in pairs(Spawners) do
		local shortestDist = 10000000

		for i, player in pairs(players) do
			local pos = player.Pos
			local dist = (pos - spawner.Pos):Norm()

			if dist < shortestDist then
				shortestDist = dist
			end
		end

		table.insert(spawnersDist, {
			Dist = shortestDist,
			Spawner = spawner,
			SID = k
		})

		nbSortedSpawners = nbSortedSpawners + 1
	end

	if nbSortedSpawners > 0 then
		table.sort(spawnersDist, FuncSortSpawner)

		bestSpawn = spawnersDist[1].Spawner
	else
		bestSpawn = {}

		_EngineFuncs[351](string.format("No crown spawner"))
	end

	return bestSpawn.Pos and bestSpawn.Pos:Clone()
end
