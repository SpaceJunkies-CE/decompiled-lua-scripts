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
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_PROMPT_MESSAGE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_TIMER.LUA")

WaitingBeforeDisplayTimer = 2500
MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
MANDB = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
MAN_SPAWN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SPAWN.LUA")
MAN_LOADINGSCREEN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_LOADINGSCREEN.LUA")
MAN_FADE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FADE.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function LogOutD(...)
	_EngineFuncs[347]("##C439[LOBBY]##C999", MasterString, ...)
end

function PreloadAI()
	return
end

function InitAI(object)
	this = object
	this.NetID = _FFILocalFuncs[32](this.NetName)

	_EngineFuncs[157](this.NetID, OnReceiveDataLib)

	NetProxy = _EngineFuncs[161](this.NetID)
	NetProxy.PlayerReady = {}
	NbBot = 0
	local players = _EngineFuncs[357](MAN_PLAYER_SLOT, "GetPlayers")

	for pid, player in pairs(players) do
		if player.IsBot then
			NbBot = NbBot + 1
		end
	end

	_EngineFuncs[353](this.World, 37, _CScript.S03770792633994897650922102349857039842514())

	this.SndID = _CScript.S089407029592557573503077023498570398("LobbyManager")

	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)

	PepitoMode = true

	if PepitoMode then
		NOT_READY_STATE = "NotReady"
	else
		NOT_READY_STATE = "NotReadyV1"
	end

	WaitingTimerPerPlayersNB = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Misc", "Lobby_WaitingTimerPerPlayersNB")

	AddInput("EnterZoneA", OnEnterZoneA)
	AddInput("ExitZoneA", OnExitZoneA)
	AddInput("EnterZoneB", OnEnterZoneB)
	AddInput("ExitZoneB", OnExitZoneB)
	AddInput("GateZoneBOpened", OnGateZoneBOpened)
	AddInput("LocalPlayerEnterZoneA", OnLocalPlayerEnterZoneA)
	AddInput("LocalPlayerExitZoneA", OnLocalPlayerExitZoneA)
	AddInput("LocalPlayerEnterZoneB", OnLocalPlayerEnterZoneB)
	AddInput("LocalPlayerExitZoneB", OnLocalPlayerExitZoneB)
	AddOutput("OpenGateAB")
	AddOutput("CloseGateAB")
	AddOutput("OpenGatePod")
	AddOutput("OpenButtonGatePod")
	AddInput("GatePodOpened", OnGatePodOpened)
	AddOutput("LaunchVote")
	AddOutput("CancelVote")
	AddInput("VoteDone", OnVoteDone)
	AddInput("SequenceDone", OnSequenceDone)
	AddInput("SequenceCancel", OnSequenceCancel)
	AddOutput("OpenGateExit")
	AddOutput("CloseGateExit")
	OnChangeNbPlayer()

	NbPlayerInA = 0
	NbPlayerInB = 0
	NbPlayerInArmory = 0
	TimeLeftOnRetard = 12000
	LocalInB = false

	_EngineFuncs[353](this.World, 30, LocalInB)
	_EngineFuncs[353](this.World, 50, false)
	SetStateNetMode()
	UpdateMasterString(_CScript.S064917547925152843603234023498570398425(this.NetID))

	OldSetState = SetState

	function SetState(...)
		LogOutD("SetState: ", ...)
		OldSetState(...)
	end

	IsFriendsTeamSession = _EngineFuncs[357](MAN_NET, "IsFriendsTeamSession")

	OnLuaEnd(function ()
		ONLINE_SetPlayerStateInternal(0)
		_EngineFuncs[353](this.World, 30, false)
		_EngineFuncs[356](MAN_FADE, "StopFade", "LOBBYMAN")
	end)
	SetState(0, "Inviting")

	local lastGM = _EngineFuncs[357](MAN_GAME, "GetLastGamemode")

	LogOutD("lastGM", lastGM)

	FromReward = lastGM and lastGM ~= "TUTORIAL_FINAL_NOHUD" and lastGM ~= "LOBBY"

	_EngineFuncs[164](OnChangeNbPlayer)
	_EngineFuncs[166](OnChangeNbPlayer)
	_EngineFuncs[169](OnPlayerLeftSession)
	_EngineFuncs[377](267, "OnPlayerJoin")
	_EngineFuncs[377](268, "OnPlayerLeft")
	_EngineFuncs[159](this.NetID, OnMasterChange)
	_EngineFuncs[111](OnSessionEvent)
	_EngineFuncs[90](OnLobbyTransfer)
	_EngineFuncs[119](CheckAllPlayersAreInReadyRoom)
	ONLINE_SetPlayerStateInternal(1)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](202, "OnSpawn")
	_EngineFuncs[377](286, "OnEnterArmory")
	_EngineFuncs[377](287, "OnExitArmory")
	_EngineFuncs[377](281, "OnSessionModeChanged")
	_EngineFuncs[377](245, "OnSomeoneSpawn")
end

function ONLINE_SetPlayerStateInternal(state)
	if not _CScript.S06701413753424859944311602349857039() then
		_CScript.S07040962169096600287761902349857039842514(state)
	end
end

function OnSessionModeChanged()
	LogOutD("OnSessionModeChanged BEGIN, IsFriendsTeamSession was ", IsFriendsTeamSession)

	IsFriendsTeamSession = _EngineFuncs[357](MAN_NET, "IsFriendsTeamSession")

	LogOutD("OnSessionModeChanged END,   IsFriendsTeamSession is now ", IsFriendsTeamSession)
end

function OnLobbyTransfer(delay)
	LogOutD("OnLobbyTransfer", delay)

	delay = delay or 3000

	CreatePromptMessage("LOBBY_TRANSFER", 251, delay, nil, true)
end

function SetPlayerReadyMaster(playerID, rdy)
	NetProxy.PlayerReady[playerID] = rdy
end

function SetPlayerReady(playerID, rdy)
	if not rdy then
		NetProxy.PlayerReady[playerID] = nil
	end

	_EngineFuncs[155](this.NetID, nil, "SetPlayerReadyMaster", playerID, rdy)
end

function GetPlayerReady(slot)
	if slot then
		return NetProxy.PlayerReady[slot] and NetProxy.PlayerReady[slot] < _CScript.S06610442268839753174928102349857039842()
	else
		local pRdy = {}

		for pid, time in pairs(NetProxy.PlayerReady) do
			if time < _CScript.S06610442268839753174928102349857039842() then
				pRdy[pid] = true
			end
		end

		return pRdy
	end
end

function OnSessionEvent(data)
	LogOutD("SessionEvent", data.event)

	if data.event == "SessionStats" then
		LogOutD("SessionEvent SessionStats ", data.nbPeerJoin, " ", data.nbPeerLeave)
		_EngineFuncs[130](data.nbPeerJoin, data.nbPeerLeave)
	elseif data.event == "OpenReadyRoomDoors" then
		AllReady = false

		CheckTrackChange(0)
	elseif data.event == "CloseReadyRoomDoors" then
		AllReady = true

		CheckTrackChange(0)
	end
end

function CheckAllPlayersAreInReadyRoom()
	local allPlayersAreReady = true

	for k, v in pairs(NetProxy.PlayerReady) do
		if not v then
			allPlayersAreReady = false

			break
		end
	end

	AllReady = allPlayersAreReady
end

function OnRdyTimerFinished()
	DestroyPromptMessage(RdyDlg)

	if not PepitoMode then
		RdyDlg = CreatePromptMessage("LOBBY_YOU_READY", 13, 2000)
	end

	RdyTimer = nil

	_EngineFuncs[353](this.World, 30, LocalInB)
end

function OnNotRdyTimerFinished()
	DestroyPromptMessage(RdyDlg)

	RdyDlg = CreatePromptMessage("LOBBY_YOU_NOT_READY", 13, 2000)

	_EngineFuncs[353](this.World, 30, LocalInB)

	NotRdyTimer = nil
end

function CheckReadyRoom()
	if LocalInReadyRoom then
		if not LocalInB and LocalInA then
			LocalInReadyRoom = false

			if RdyTimer then
				TIMER_Destroy(RdyTimer)
			else
				NotRdyTimer = TIMER_Create(OnNotRdyTimerFinished, nil, 1000, false)
			end

			RdyTimer = nil

			SetPlayerReady(PID_GetRealLocalPlayerID())
			ONLINE_SetPlayerStateInternal(1)
		end
	elseif not LocalInA and LocalInB then
		LocalInReadyRoom = true

		if NotRdyTimer then
			TIMER_Destroy(NotRdyTimer)
		else
			RdyTimer = TIMER_Create(OnRdyTimerFinished, nil, 1000, false)
		end

		NotRdyTimer = nil

		SetPlayerReady(PID_GetRealLocalPlayerID(), 1000 + _CScript.S06610442268839753174928102349857039842())
		ONLINE_SetPlayerStateInternal(2)
	end
end

function OnLocalPlayerEnterZoneA(pid)
	if PID_IsRealLocalPlayer(pid) then
		LocalInA = true

		CheckReadyRoom()
	end
end

function OnLocalPlayerExitZoneA(pid)
	if PID_IsRealLocalPlayer(pid) then
		LocalInA = false

		CheckReadyRoom()
	end
end

function OnLocalPlayerEnterZoneB(pid)
	if PID_IsRealLocalPlayer(pid) then
		LocalInB = true

		CheckReadyRoom()
	else
		SetPlayerReady(pid, 0)
	end
end

function OnLocalPlayerExitZoneB(pid)
	if PID_IsRealLocalPlayer(pid) then
		LocalInB = false

		CheckReadyRoom()
	else
		SetPlayerReady(pid)
	end
end

function TeamUpFull()
	if IsFriendsTeamSession then
		local nbPerTeam = {}
		local playerOnlineTeam = _EngineFuncs[112]()

		for profil, team in pairs(playerOnlineTeam) do
			nbPerTeam[team] = (nbPerTeam[team] or 0) + 1
		end

		local refNb = 0
		local nbTeam = 0

		for team, nb in pairs(nbPerTeam) do
			if nbTeam == 0 then
				refNb = nb
			elseif refNb ~= nb then
				return false
			end

			nbTeam = nbTeam + 1
		end

		return nbTeam >= 2 and refNb >= 2
	end

	return false
end

function OnVoteDone()
	VoteDone = true
end

function OnSequenceCancel()
	SequenceDone = false

	_EngineFuncs[353](this.World, 50, false)
end

function OnSequenceDone()
	SequenceDone = true

	_EngineFuncs[353](this.World, 50, not IsFriendsTeamSession)

	if not IsFriendsTeamSession then
		local teams = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeams")

		_EngineFuncs[88](teams)
	end
end

function UpdateAI()
	LIB_Update()
	UpdateState(0)
	DisplayPromptMessages()
end

function OnChangeNbPlayer(adjust)
	NbPlayer = _CScript.S06480850196831883486609502349857039() + NbBot

	LogOutD("OnChangeNbPlayer", NbPlayer, NbBot)
end

function OnSpawn()
	if not _CScript.S06701413753424859944311602349857039() then
		LocalPlayerSpawn = true
	end

	OnChangeNbPlayer()
end

NeedWelcome = {}

function OnPlayerJoin(pid)
	if not PID_IsMaster(pid) then
		NeedWelcome[pid] = true

		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_LOBBY_JOINING")
	end

	if PID_IsBot(pid) then
		NbBot = NbBot + 1
	end

	OnChangeNbPlayer()
end

function OnSomeoneSpawn(pid)
	if NeedWelcome[pid] then
		if not PID_IsMaster(pid) then
			if _EngineFuncs[357](MAN_NET, "NET_PeerIdPlayerIsTeamFriend", PID_GetPeerMaster(pid)) then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_LOBBY_JOIN_TEAM")
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_LOBBY_JOIN")
			end
		end

		NeedWelcome[pid] = nil
	end
end

function GoToReloadIfNeeded()
	if ReloadEnabled or NbPlayer <= NbPlayerInB then
		SetState(0, "WaitingForReload", _CScript.S06610442268839753174928102349857039842())
		LogOutD(string.format("GoToReloadIfNeeded Reload RE=%s, NbB=%s, NbP=%s, Peer=%s, Host=%s", ReloadEnabled, NbPlayerInB, NbPlayer, _CScript.S06470345929670131697729902349857039842(), _CScript.S06570930242754117211710902349857039842()))
	else
		CheckTrackChange(0)
		LogOutD(string.format("GoToReloadIfNeeded Noreload RE=%s, NbB=%s, NbP=%s, Peer=%s, Host=%s", ReloadEnabled, NbPlayerInB, NbPlayer, _CScript.S06470345929670131697729902349857039842(), _CScript.S06570930242754117211710902349857039842()))
	end
end

function OnPlayerLeft(pid, slot, wasRealPlayer, wasMaster)
	SetPlayerReadyMaster(pid)
	OnChangeNbPlayer()
	GoToReloadIfNeeded()
end

function OnPlayerLeftSession()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_LOBBY_PLAYER_LEFT")
end

function UpdateMasterString(newMaster)
	MasterString = newMaster ~= -1 and newMaster == _CScript.S06470345929670131697729902349857039842() and "*" or " "
end

function OnMasterChange(id, oldMaster, newMaster)
	UpdateMasterString(newMaster)
	LogOutD("OnMasterChange", oldMaster, newMaster)

	if oldMaster < 8 then
		OnChangeNbPlayer()
		GoToReloadIfNeeded()
		CheckTrackChange(0)
	end
end

function OnEnterZoneA(nb)
	NbPlayerInA = nb

	CheckTrackChange(0)
end

function OnExitZoneA(nb)
	NbPlayerInA = nb

	CheckTrackChange(0)
end

function OnEnterZoneB(nb)
	NbPlayerInB = nb

	CheckTrackChange(0)
end

function OnExitZoneB(nb)
	NbPlayerInB = nb

	CheckTrackChange(0)
end

function OnGateZoneBOpened()
	ZoneBOpened = true
end

function OnGatePodOpened()
	GatePodOpened = true
end

function IsGatePodOpened()
	return GatePodOpened
end

function OnEnterArmory(playerID)
	NbPlayerInArmory = NbPlayerInArmory + 1
end

function OnExitArmory(playerID)
	NbPlayerInArmory = NbPlayerInArmory - 1

	CheckTrackChange(0)
end

function InvitingEnter()
	LogOutD("InvitingEnter")

	PodButtonClosed = true
end

function InvitingUpdate()
	CheckTrackChange(0)
end

local function IsAnotherTeamPresent()
	local playerOnlineTeam = _EngineFuncs[112]()

	if not playerOnlineTeam then
		return false
	end

	local profileID = _CScript.S068905163742241586328543023498570398425()

	if not profileID then
		return false
	end

	local myTeam = playerOnlineTeam[profileID]

	if not myTeam then
		return false
	end

	for profil, team in pairs(playerOnlineTeam) do
		if team ~= myTeam then
			return true
		end
	end

	return false
end

function InvitingChangeState()
	if IsFriendsTeamSession and IsAnotherTeamPresent() then
		LogOutD("InvitingChangeState", IsFriendsTeamSession, IsAnotherTeamPresent())
		SetState(0, "NotReadyNoPlayer")
	end

	if not IsFriendsTeamSession or GatePodOpened or FromReward then
		LogOutD("InvitingChangeState", IsFriendsTeamSession, GatePodOpened, FromReward)
		SetState(0, "NotReadyNoPlayer")
	end

	if PodButtonClosed and NbPlayerInA > 1 then
		PodButtonClosed = false

		CallOutput("OpenButtonGatePod")
	end
end

function InvitingExit()
	CallOutput("OpenGatePod")
	_EngineFuncs[387](299)
	_EngineFuncs[91]()
end

function NotReadyNoPlayerEnter()
	LogOutD("NotReadyNoPlayerEnter")
	CallOutput("CloseGateExit")
	CallOutput("CancelVote")
	CallOutput("CloseGateAB")
end

function NotReadyNoPlayerUpdate()
	CheckTrackChange(0)
end

function ShouldOpenABDoor()
	return NbPlayer >= 2 and not IsFriendsTeamSession or TeamUpFull()
end

function NotReadyNoPlayerChangeState()
	if ShouldOpenABDoor() then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_LOBBY_READY_ROOM")
		SetState(0, NOT_READY_STATE)
	end
end

function NotReadyNoPlayerExit()
	return
end

function StartTP()
	_EngineFuncs[356](MAN_FADE, "FadeTo", 1, 250, "LOBBYMAN", "OnFadeToBlackFinished", _CScript.S03770792633994897650922102349857039842514())
end

function OnFadeBackFinished()
	return
end

function OnFadeToBlackFinished()
	local playerLua = _EngineFuncs[352](this.World, 44)
	local playerMat = _EngineFuncs[352](this.World, 4)
	playerMat.T = Vector4(6252, -16038, 3158, 1)

	if LUA_IsFlagPresent(playerLua, 16) then
		_EngineFuncs[356](playerLua, "CloseArmory", playerMat.T)
	else
		_EngineFuncs[356](playerLua, "teleportPlayer", playerMat)
	end

	_EngineFuncs[356](playerLua, "LaunchApparitionVisual")
	_EngineFuncs[356](MAN_FADE, "FadeTo", 0, 250, "LOBBYMAN", "OnFadeBackFinished", _CScript.S03770792633994897650922102349857039842514())
end

function NotReadyV1Enter()
	CallOutput("CloseGateExit")
	CallOutput("CancelVote")
	CallOutput("OpenGateAB")

	DelayShoutOnRetard = 0
	LaunchVoteOnLeft = false
	PromptRetard = nil
end

function NotReadyV1Update()
	if LocalPlayerSpawn then
		if _CScript.S06881100669775033264920402349857039842514() == 1 and NbPlayerInB > NbPlayer / 2 and ShouldOpenABDoor() then
			DelayShoutOnRetard = DelayShoutOnRetard + TIME_GetAI_DT()

			if TimeLeftOnRetard < 10000 and not PromptRetard then
				PromptRetard = CreatePromptMessage("LOBBY_TELEPORT_IN_READYROOM", 240, TimeLeftOnRetard, StartTP, true)
			end

			TimeLeftOnRetard = TimeLeftOnRetard - TIME_GetAI_DT() * 1000

			if DelayShoutOnRetard > 30 then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_LOBBY_TIMETOPLAY")

				DelayShoutOnRetard = 0
			end
		else
			DestroyPromptMessage(PromptRetard)

			DelayShoutOnRetard = 0
			PromptRetard = nil
		end
	end
end

function NotReadyV1ChangeState()
	LogOutD("NotReadyChangeState", NbPlayer, NbPlayerInA, NbPlayerInB, NbPlayerInArmory, AllReady, IsFriendsTeamSession)

	if not ShouldOpenABDoor() and NbPlayerInB == 0 then
		SetState(0, "NotReadyNoPlayer")
	elseif AllReady and NbPlayer >= 2 and TeamUpFull() then
		SetState(0, "ReadyDelay", _CScript.S06610442268839753174928102349857039842() + 100)
	end
end

function NotReadyV1Exit()
	DestroyPromptMessage(PromptRetard)
end

function NotReadyEnter()
	CallOutput("CloseGateExit")
	CallOutput("CancelVote")
	CallOutput("OpenGateAB")

	LaunchVoteOnLeft = false
end

function NotReadyUpdate()
	CheckTrackChange(0)
end

function NotReadyChangeState()
	if not ShouldOpenABDoor() and NbPlayerInB == 0 then
		LogOutD("NotReadyChangeState", NbPlayer, NbPlayerInA, NbPlayerInB, NbPlayerInArmory, AllReady, IsFriendsTeamSession)
		SetState(0, "NotReadyNoPlayer")
	elseif NbPlayerInB > 0 then
		LogOutD("NotReadyChangeState", NbPlayer, NbPlayerInA, NbPlayerInB, NbPlayerInArmory, AllReady, IsFriendsTeamSession)
		SetState(0, "NotReadyTimed", {
			TimeToTP = _CScript.S06610442268839753174928102349857039842(),
			WaitingTimer = GetWaitingTime()
		})
	end
end

function NotReadyExit()
	DestroyPromptMessage(PromptRetard)
end

function NotReadyTimedEnter(params)
	CallOutput("CloseGateExit")

	WaitingTimer = params.WaitingTimer
	TimeToTP = params.TimeToTP
	ForceTP = false
	PromptTP = nil
	OtherRdyDlg = nil
end

function NotReadyTimedUpdate()
	if not OtherRdyDlg and _CScript.S06610442268839753174928102349857039842() - TimeToTP > 1000 then
		local pid, time = next(NetProxy.PlayerReady)

		if pid then
			if PID_IsRealLocalPlayer(pid) then
				OtherRdyDlg = CreatePromptMessage("LOBBY_YOU_READY", 13, 2000)
			else
				local name = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayer", pid)
				name = name and name.Name or ""
				OtherRdyDlg = CreatePromptMessageStr(LOC("LOBBY_SOMEONE_READY", name), 13, 2000)
			end
		end
	end

	if not PromptTP and WaitingBeforeDisplayTimer < _CScript.S06610442268839753174928102349857039842() - TimeToTP then
		PromptTP = CreatePromptMessage("LOBBY_TELEPORT_IN_READYROOM", 240, TimeToTP + WaitingTimer - _CScript.S06610442268839753174928102349857039842(), OnNotReadyTimedFinished, true)
	end
end

function OnNotReadyTimedFinished()
	ForceTP = true

	CheckTrackChange(0)
end

function NotReadyTimedChangeState()
	if ForceTP then
		SetState(0, "ForceTeleport")
	elseif NbPlayerInB == 0 then
		SetState(0, NOT_READY_STATE)
	elseif AllReady then
		SetState(0, "ForceTeleport")
	end
end

function NotReadyTimedExit()
	DestroyPromptMessage(PromptTP)
	DestroyPromptMessage(OtherRdyDlg)
end

function ForceTeleportEnter()
	CallOutput("CloseGateExit")
	CallOutput("CloseGateAB")

	ClosedGateAB = true
	TPAsked = false
	TimerToStayInThisState = _CScript.S06610442268839753174928102349857039842() + 1000
end

function ForceTeleportUpdate()
	local playerLua = _EngineFuncs[352](this.World, 44)

	if not TPAsked and (LocalInA or not LocalInB) and _EngineFuncs[357](this.World, "WORLD_AI_LuaIsLoaded", playerLua) then
		StartTP()
		LogOutD("StartTP", TPAsked, LocalInA, LocalInB, _EngineFuncs[357](this.World, "WORLD_AI_LuaIsLoaded", playerLua))

		TPAsked = true
	end

	CheckTrackChange(0)
end

function ForceTeleportChangeState()
	if AllReady and TimerToStayInThisState < _CScript.S06610442268839753174928102349857039842() then
		SetState(0, "Vote")
	end
end

function ForceTeleportExit()
	return
end

function ReadyDelayEnter(timeToClose)
	CloseAt = timeToClose
	ClosedGateAB = false
end

function ReadyDelayUpdate()
	if CloseAt <= _CScript.S06610442268839753174928102349857039842() and not ClosedGateAB then
		CallOutput("CloseGateAB")

		ClosedGateAB = true
	end

	CheckTrackChange(0)
end

function ReadyDelayChangeState()
	if NbPlayerInA > 0 or NbPlayerInArmory > 0 or not AllReady then
		SetState(0, NOT_READY_STATE)
	elseif _CScript.S06610442268839753174928102349857039842() >= CloseAt + 400 then
		SetState(0, "Vote")
	end
end

function ReadyDelayExit()
	return
end

function VoteEnter()
	CallOutput("CloseGateAB")

	ClosedGateAB = true

	CallOutput("LaunchVote")

	NbPlayerOnVote = NbPlayer
	ReloadEnabled = true
	VoteDone = false
	SequenceDone = false

	TeleportBots()
end

function VoteUpdate()
	CheckTrackChange(0)
end

function VoteExit()
	return
end

function VoteChangeState()
	if not AllReady then
		CallOutput("CancelVote")
		SetState(0, NOT_READY_STATE)
	elseif VoteDone then
		SetState(0, "Ready")
	end
end

function ReadyEnter()
	return
end

function ReadyUpdate()
	if SequenceDone then
		if not OpenedGateExit then
			CallOutput("OpenGateExit")

			OpenedGateExit = true
		end
	elseif OpenedGateExit then
		CallOutput("CloseGateExit")

		OpenedGateExit = false
	end
end

function ReadyExit()
	OpenedGateExit = nil
end

function ReadyChangeState()
	if ZoneBOpened then
		SetState(0, "Locked")
	end
end

function LockedEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_LOBBY_GATE_OPEN")
	CallOutput("CloseGateAB")
end

function LockedUpdate()
	return
end

function LockedExit()
	return
end

function OnPromptEnd()
	_EngineFuncs[356](MAN_SPAWN, "ClearPlayerSpawnPosBis")
	_EngineFuncs[356](MAN_GAME, "Reload")
end

function WaitingForReloadEnter(time)
	TimeToReload = time + 3500

	_EngineFuncs[356](MAN_LOADINGSCREEN, "Interrupt")
	CallOutput("CancelVote")

	PromptMessage = CreatePromptMessage("RELOADLOBBY_IN", 251, TimeToReload - _CScript.S06610442268839753174928102349857039842(), OnPromptEnd, true)

	_EngineFuncs[356](_EngineFuncs[352](this.World, 44), "SetBind", true, "MAN_LoadingScreen")
end

function WaitingForReloadUpdate()
	return
end

function WaitingForReloadExit()
	return
end

function WaitingForReloadState()
	return
end

function OnReceiveData(ObjectID, SentTime)
	return
end

function OnReceiveDataLib(ObjectID, SentTime)
	OnReceiveData(ObjectID, SentTime)
end

function GetReadyNbPlayers()
	return NbPlayerInB
end

function TeleportBots()
	local playerMasterList = PID_GetMasterPlayersMatrix()

	for pid, mat in pairs(playerMasterList) do
		if not PID_IsRealLocalPlayer(pid) then
			local botLua = PID_GetLua(pid)
			mat.T = Vector4(6252, -16038, 3158, 1)

			_EngineFuncs[356](botLua, "teleportPlayer", mat)
		end
	end
end

function GetWaitingTime()
	return (WaitingTimerPerPlayersNB[NbPlayer] or 10) * 1000 + 3000
end
