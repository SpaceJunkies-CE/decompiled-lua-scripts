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
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_PROMPT_MESSAGE.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MANDB = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
MAX_PLAYERS = 6
this = {}
PlayerByPeer = {}
local isLobbyMode = true
local IsDevMode = false

function PreloadAI(object)
	MANMENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")

	return MediasToPreload
end

local function NET_LogOut(format, ...)
	_EngineFuncs[345](1, string.format("##C388[MAN_NET]##C999 " .. format, ...))
end

function End()
	local saveString = ""
	saveString = saveString .. "PrivateSession = " .. tostring(PrivateSession)
	saveString = saveString .. "\nNET_SessionMode = '" .. (NET_SessionMode or "Quickplay") .. "'"

	_EngineFuncs[306](saveString)
end

PrivateSession = false
NET_SessionMode = "Quickplay"

_EngineFuncs[305]()

local function OnJoinSession()
	NET_LogOut("Session joined, IsPrivate=%s, Mode=%s", tostring(_CScript.S0669040634696738904303960234985703984251()), _FFILocalFuncs[35]())
	SetSessionMode(_FFILocalFuncs[35]())
	SetSessionPrivate(_CScript.S0669040634696738904303960234985703984251())

	this.Connected = true
	PlayWelcome = true
end

local function OnCreateSession()
	NET_LogOut("Session created")

	this.Connected = true
end

local function OnLeaveSession()
	NET_LogOut("Session Left")

	TimeToSync = nil
end

function OnPlayerLeaveSession(peerID)
	NET_LogOut("Player %s left", peerID)
	NETMODE_OnPlayerLeave(peerID)
end

function OnPlayerJoinSession(peerID)
	NET_LogOut("Player %s join", peerID)
	NETMODE_OnPlayerJoin(peerID)
	InvitedPlayerHasJoined(_CScript.S0651046522142578137930410234985703984251(peerID))
	PrepareSync()
end

function PrepareSync(time)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		TimeToSync = _CScript.S06610442268839753174928102349857039842() + 10000

		_EngineFuncs[156](-1, this.NetID, "PrepareSync", TimeToSync)
	end

	if time then
		TimeToSync = time
	end
end

function CheckSync()
	if TimeToSync and TimeToSync < _CScript.S06610442268839753174928102349857039842() then
		NET_LogOut("******* Synchro time = %s, actual netTime = %s, peer is %s, host is %s *******", TimeToSync, _CScript.S06610442268839753174928102349857039842(), _CScript.S06470345929670131697729902349857039842(), _CScript.S06570930242754117211710902349857039842())

		TimeToSync = nil
	end
end

function OnTeamFriendUpdateCallback(err, result)
	_EngineFuncs[349]("OnTeamFriendUpdateCallback ", err, " ", result)
end

function InitAI()
	this = {
		NbPlayer = 0,
		MaxPlayers = 1
	}

	UpdateSessionState()

	this.Connected = true
	IsSpectator = _CScript.S06701413753424859944311602349857039()
	this.SessionName = _CScript.S00140696459446418894789502349857() and "env" or ""

	if this.SessionName ~= "" then
		_EngineFuncs[166](OnJoinSession)
		_EngineFuncs[164](OnCreateSession)
		_EngineFuncs[165](OnLeaveSession)
		_EngineFuncs[169](OnPlayerLeaveSession)
		_EngineFuncs[170](OnPlayerJoinSession)
		_EngineFuncs[168](OnSpectatorJoin)
		_EngineFuncs[167](OnSpectatorLeft)
		_EngineFuncs[136](OnSessionCandidate)
		_EngineFuncs[107](OnInvitationRequestCallback)
		_EngineFuncs[106](OnInvitationCanceledCallback)
		_EngineFuncs[105](OnInvitationHideCallback)
		_EngineFuncs[111](OnSessionEventCallback)
		_EngineFuncs[94](OnSendCustomTagCallback)
		_EngineFuncs[93](OnOpenContextCallback)
		_EngineFuncs[92](OnCloseContextCallback)
		_EngineFuncs[110](OnTeamFriendUpdateCallback)
	else
		SoloMode = true
	end

	_EngineFuncs[103](OnInGameFriendsStatusCallback)
	_EngineFuncs[100](OnInvitationsToMe)
	_EngineFuncs[81](true, true)

	this.NetID = _FFILocalFuncs[32](_EngineFuncs[307]())
	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]())

	_EngineFuncs[377](100, "UpdateAI", 1)
	InitSessionMode(NET_SessionMode)
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](299, "OnMatchMakingDoorOpens")
	_EngineFuncs[109](NET_BeforeTryToJoinPlayer)
	_EngineFuncs[108](NET_TryToJoinFailed)
end

function OnSendCustomTagCallback(tagName, params)
	TRACK_SendTag(tagName, params)
end

function OnOpenContextCallback(contextName, contextValue, params)
	TRACK_ContextStart(contextName, contextValue, params)
end

function OnCloseContextCallback(contextName, contextValue, params)
	TRACK_ContextStop(contextName, contextValue, params)
end

function OnSpectatorJoin(peerID)
	_EngineFuncs[349]("*******************************")
	_EngineFuncs[349]("*     Spectator peer ", peerID, " joined")
	_EngineFuncs[349]("*******************************")
end

function OnSpectatorLeft(peerID)
	_EngineFuncs[349]("*******************************")
	_EngineFuncs[349]("*     Spectator peer ", peerID, " left")
	_EngineFuncs[349]("*******************************")
end

function NET_BeforeTryToJoinPlayer()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Versus")

	this.MaxPlayers = MAX_PLAYERS

	UpdateSessionState()
	_EngineFuncs[353](WORLDIA, 56, nil)
end

function NET_TryToJoinFailed()
	_EngineFuncs[349]("NET_TryToJoinFailed")

	this.MaxPlayers = 1

	UpdateSessionState()
end

function OnLoadWorld(parameters, worldName)
	if IsDevMode then
		parameters.MaxPlayers = parameters.MaxPlayers or MAX_PLAYERS
	end

	local maxPlayers = parameters.MaxPlayers or this.MaxPlayers or MAX_PLAYERS
	maxPlayers = math.min(math.max(1, maxPlayers), MAX_PLAYERS)

	UpdateSessionState()

	if maxPlayers <= 1 then
		SetSessionMode("Invalid")
	elseif NET_SessionMode == "Invalid" then
		SetSessionMode("Quickplay")
	end

	local mapId = 0
	this.AcceptCandidateSession = false

	if not isLobbyMode or parameters.IsJoinAllowed then
		mapId = _CScript.S066217942032447147764542023498570398(worldName)

		if parameters.MaxPlayers and parameters.MaxPlayers > 1 then
			this.AcceptCandidateSession = true
		end
	end

	this.AcceptInvitation = parameters.IsJoinAllowed

	if _EngineFuncs[352](WORLDIA, 56) then
		this.AcceptInvitation = true
	end

	this.MatchMakingDoorsOpens = false
	local oldMaxPlayers = this.MaxPlayers

	if maxPlayers ~= oldMaxPlayers then
		this.MaxPlayers = maxPlayers

		UpdateSessionState()

		if this.SessionName ~= "" then
			if this.MaxPlayers == 1 then
				NET_LogOut("Leave Session ##C388%s##C999 (max: %s)", this.SessionName, this.MaxPlayers)
				_CScript.S067201301771629146967911023498570398(false)

				this.Connected = true
			else
				this.Connected = false

				_CScript.S06711629747990665773996602349857039(this.SessionName, this.MaxPlayers, mapId, GetSessionMode(), IsSessionPrivate())
				NET_LogOut("Join Session ##C388%s##C999 (max: %d), %s", this.SessionName, this.MaxPlayers, IsSessionPrivate() and "private" or "public")
			end
		end
	end

	_CScript.S06840276948604969471442102349857039842514(this.MaxPlayers, mapId)
end

function OnMatchMakingDoorOpens()
	this.MatchMakingDoorsOpens = true
end

function LeaveSession()
	NET_LogOut("Leave Session ##C388%s##C999 (max: %d)", this.SessionName, this.MaxPlayers)

	if this.SessionName ~= "" and this.MaxPlayers ~= 1 or not _CScript.S06640856874094908125333102349857039842(this.NetID) then
		CancelAllPendingInvitations()
		_CScript.S067201301771629146967911023498570398(true)

		this.Connected = false
	end
end

function IsReadyAI()
	return this.Connected
end

function RegisterPlayerByPeer(id)
	if id then
		this.NbPlayer = this.NbPlayer + 1

		NET_LogOut("Register player %s (%s/%s)", id, this.NbPlayer, this.MaxPlayers)

		if this.NbPlayer == this.MaxPlayers then
			-- Nothing
		end

		PlayerByPeer[id] = _CScript.S0376022972781146433040980234985703984251463()
	end
end

function GetRemainingPlayersCountToHaveAll()
	return math.max(this.MaxPlayers - this.NbPlayer, 0)
end

function UnregisterPlayerByPeer(id)
	if id then
		this.NbPlayer = this.NbPlayer - 1

		NET_LogOut("Unregister player %s (%s/%s)", id, this.NbPlayer, this.MaxPlayers)

		PlayerByPeer[id] = nil
	end
end

function GetMaxPlayers()
	return this.MaxPlayers
end

function Restart()
	_CScript.S0019156222538513234960560234985()
end

function UpdateAI()
	CheckSync()
	UpdateInvitationReceived()
	UpdateInvitationsSent()
	UpdateSessionCandidate()
	UpdatePrompt()
end

function ExecuteTrigger(event, ...)
	_EngineFuncs[387](event, ...)
end

function BroadcastTrigger(event, ...)
	ExecuteTrigger(event, ...)
	_EngineFuncs[156](-1, this.NetID, "ExecuteTrigger", event, ...)
end

local timesToJoin = nil

function OnMapLoaded()
	if PlayWelcome then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_LOBBY_WELCOME")

		PlayWelcome = false
	end

	if timesToJoin ~= nil then
		_EngineFuncs[387](288, nil, timesToJoin)

		timesToJoin = nil
	end

	_CScript.S07000244000894568829231202349857039842()
end

function OnSessionEventCallback(data)
	if data.event == "UpdateTimeToJoin" then
		_EngineFuncs[387](288, nil, data)

		timesToJoin = data
	elseif data.event == "SessionLog" then
		_EngineFuncs[349]("OnSessionEventCallback - SessionLog", data.logData)
	end
end

function UpdatePrompt()
	if PromptMessage then
		DisplayPromptMessages()
	end
end

function OnPromptEnd()
	PromptMessage = nil
end

function IsSessionPrivate()
	return PrivateSession
end

function SetSessionPrivate(private)
	NET_LogOut("SetSessionPrivate " .. tostring(private))

	if PrivateSession == private then
		return
	end

	PrivateSession = private

	if _CScript.S0668067580858340218909670234985703984() and this.SessionName ~= "" and this.MaxPlayers ~= 1 then
		if private then
			NET_LogOut("Session StopMatchMaking")
			_CScript.S068101651280477910225453023498570398425()
		else
			NET_LogOut("Session StartMatchMaking")
			_CScript.S0680072193186470569897510234985703984251()
		end
	end
end

function NET_PeerIdPlayerIsTeamFriend(peerId)
	local isFriendsTeamSession = IsFriendsTeamSession()

	_EngineFuncs[349]("[MAN_NET] NET_PeerIdPlayerIsTeamFriend - isFriendsTeamSession=", isFriendsTeamSession)

	if not isFriendsTeamSession then
		return false
	end

	_EngineFuncs[349]("[MAN_NET] NET_PeerIdPlayerIsTeamFriend - peerId=", peerId)

	if peerId == nil then
		return false
	end

	_EngineFuncs[349]("[MAN_NET] NET_PeerIdPlayerIsTeamFriend - NET_SessionState.FriendsPeers=", NET_SessionState.FriendsPeers)

	for _, id in ipairs(NET_SessionState.FriendsPeers) do
		if peerId == id then
			return true
		end
	end

	return false
end

NET_SessionModeParams = {
	Invalid = {
		Private = true,
		CanInvite = function ()
			return false, "NET_CANTINVITEFORNOW"
		end
	},
	Quickplay = {
		Private = false,
		CanInvite = function ()
			return false, "NET_QUICKPLAY_CANTINVITE"
		end
	},
	FriendsTeam = {
		Private = true,
		CanInvite = function ()
			if this.MatchMakingDoorsOpens then
				return false, "NET_CANTINVITEFORNOW"
			end

			if NET_SessionState.TeamFriendsSize <= #NET_SessionState.FriendsPeers then
				return false, "NET_FRIENDSTEAM_TEAMCOMPLETE"
			end

			return true
		end,
		PulseInvite = function ()
			if this.MatchMakingDoorsOpens then
				return false
			end

			if NET_SessionState.TeamFriendsSize < _CScript.S06480850196831883486609502349857039() then
				return false
			end

			if NET_SessionState.TeamFriendsSize <= #NET_SessionState.FriendsPeers then
				return false
			end

			if GetPendingInvitationsCount() > 0 then
				return false
			end

			return true
		end,
		OnPlayerJoin = function (peerID)
			if not _CScript.S0668067580858340218909670234985703984() then
				return
			end

			if #NET_SessionState.FriendsPeers < NET_SessionState.TeamFriendsSize then
				for _, id in ipairs(NET_SessionState.FriendsPeers) do
					if id == peerID then
						return
					end
				end

				table.insert(NET_SessionState.FriendsPeers, peerID)
			end
		end,
		OnPlayerLeave = function (peerID)
			if not _CScript.S0668067580858340218909670234985703984() then
				return
			end

			newTable = {}

			for _, id in ipairs(NET_SessionState.FriendsPeers) do
				if id ~= peerID then
					table.insert(newTable, id)
				end
			end

			NET_SessionState.FriendsPeers = newTable
		end
	},
	Private = {
		Private = true,
		CanInvite = function ()
			if _EngineFuncs[352](WORLDIA, 56) then
				return false, "NET_VSAI_CANTINVITE"
			end

			if _CScript.S06480850196831883486609502349857039() == this.MaxPlayers then
				return false, "NET_CANTINVITE_SESSIONFULL"
			end

			if _CScript.S06881100669775033264920402349857039842514() == 2 then
				return false, "NET_CANTINVITE_INREADYROOM"
			end

			return true
		end
	},
	BotPublic = {
		Private = false,
		CanInvite = function ()
			return false, "NET_VSAI_CANTINVITE"
		end
	},
	BotPrivate = {
		Private = true,
		CanInvite = function ()
			return false, "NET_VSAI_CANTINVITE"
		end
	}
}
NET_SessionState = {}

function ValidateSessionMode(_mode)
	if _mode == nil or NET_SessionModeParams[_mode] == nil then
		return "Quickplay"
	end

	return _mode
end

function UpdateSessionState()
	NET_SessionState = NET_SessionState or {}
	NET_SessionState.TeamFriendsSize = math.max(0, math.floor(this.MaxPlayers / 2) - 1)
	NET_SessionState.FriendsPeers = NET_SessionState.FriendsPeers or {}
end

function InitSessionMode(_mode)
	NET_LogOut("InitSessionMode " .. NET_SessionMode)

	NET_SessionMode = ValidateSessionMode(_mode)

	SetSessionPrivate(NET_SessionModeParams[NET_SessionMode].Private)
	UpdateSessionState()

	NET_SessionState.FriendsPeers = {}
end

function SetSessionMode(_mode)
	_mode = ValidateSessionMode(_mode)

	if NET_SessionMode == _mode then
		return
	end

	NET_SessionMode = _mode

	NET_LogOut("SetSessionMode " .. NET_SessionMode)
	SetSessionPrivate(NET_SessionModeParams[NET_SessionMode].Private)
	UpdateSessionState()

	NET_SessionState.FriendsPeers = {}

	_CScript.S06790003957641130264387102349857039842(NET_SessionMode)
	_EngineFuncs[387](281, NET_SessionMode)
end

function GetSessionMode()
	NET_SessionMode = ValidateSessionMode(NET_SessionMode)

	return NET_SessionMode
end

function IsQuickplaySession()
	return NET_SessionMode == "Quickplay"
end

function IsFriendsTeamSession()
	return NET_SessionMode == "FriendsTeam"
end

function IsPrivateSession()
	return NET_SessionMode == "Private"
end

function IsBotPublicSession()
	return NET_SessionMode == "BotPublic"
end

function IsBotPrivateSession()
	return NET_SessionMode == "BotPrivate"
end

function NETMODE_CanInvite()
	if NET_SessionMode == nil or NET_SessionModeParams[NET_SessionMode] == nil then
		return false
	end

	local ci = NET_SessionModeParams[NET_SessionMode].CanInvite

	if ci then
		return ci()
	end
end

function NETMODE_PulseInvite()
	if NET_SessionMode == nil or NET_SessionModeParams[NET_SessionMode] == nil then
		return false
	end

	local pi = NET_SessionModeParams[NET_SessionMode].PulseInvite

	if pi then
		return pi()
	end

	return false
end

function NETMODE_OnPlayerJoin(peerID)
	if NET_SessionMode == nil or NET_SessionModeParams[NET_SessionMode] == nil then
		return
	end

	local opj = NET_SessionModeParams[NET_SessionMode].OnPlayerJoin

	if opj then
		opj(peerID)
	end
end

function NETMODE_OnPlayerLeave(peerID)
	if NET_SessionMode == nil or NET_SessionModeParams[NET_SessionMode] == nil then
		return
	end

	local opl = NET_SessionModeParams[NET_SessionMode].OnPlayerLeave

	if opl then
		opl(peerID)
	end
end

function AcceptInvitationNotification()
	local playerState = _CScript.S06881100669775033264920402349857039842514()

	if playerState == 2 then
		return false
	end

	if playerState ~= 1 and this.MaxPlayers > 1 then
		return false
	end

	return true
end

function CanSendInvitation()
	local playerState = _CScript.S06881100669775033264920402349857039842514()

	if playerState == 2 then
		return false
	end

	return true
end

function UpdateSessionCandidate()
	if IgnoreSessionCandidateTimer then
		IgnoreSessionCandidateTimer = IgnoreSessionCandidateTimer - _CScript.S0920048163272665575829650234985703984()

		if IgnoreSessionCandidateTimer <= 0 then
			IgnoreSessionCandidateTimer = nil
		end
	end
end

function OnSessionCandidate(err, result)
	SessionInvitId = result.invitId
	SessionCandidateTime = _CScript.S09231836102136961342571202349857039()

	NET_LogOut("Session candidate error=" .. tostring(err), "result=", result)

	local messageCodeToDisplay = nil

	if result.isForBalancing ~= nil and result.isForBalancing == true then
		messageCodeToDisplay = "ASK_JOIN_SESSION_BALANCE"
	else
		messageCodeToDisplay = "ASK_JOIN_SESSION"
	end

	params = {
		OnConfirm = "OnSessionCandidateConfirm",
		OnCancel = "OnSessionCandidateCancel",
		Id = "ManNet_Confirmation",
		TimeOut = 20000,
		ImageScale = 1.7,
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		Message = LOC(messageCodeToDisplay)
	}

	_EngineFuncs[359](MANDB, "MDB_PushConfirmation", params)
end

function OnSessionCandidateCancel()
	if SessionInvitId == nil then
		return
	end

	NET_LogOut("Cancel " .. SessionInvitId)
	_EngineFuncs[131](OnSessionCandidateResultReport, SessionInvitId, false)

	SessionInvitId = nil
	IgnoreSessionCandidateTimer = 5000
end

function OnSessionCandidateConfirm()
	if SessionInvitId == nil then
		return
	end

	NET_LogOut("Accept " .. SessionInvitId)
	_EngineFuncs[131](OnSessionCandidateResultReport, SessionInvitId, true)

	SessionInvitId = nil
end

function OnSessionCandidateResultReport(err, result)
	if err then
		NET_LogOut("OnSessionCandidateResultReport err = " .. tostring(err.errCode))

		local msgId = "SERVERERROR_xx"

		if err.errCode == 27 then
			msgId = "SERVERERROR_27"
		elseif err.errCode == 34 then
			msgId = "SERVERERROR_34"
		end

		params = {
			OnConfirm = "OnEmptyFunction",
			Id = "CandidateReportError",
			YesButtonText = "MENUSPEC_OK",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
			Message = LOC(msgId)
		}

		_EngineFuncs[359](MANDB, "MDB_PushConfirmation", params)

		return
	end
end

function OnEmptyFunction()
	return
end

AllFriends = {}

function OnInGameFriendsStatusCallback(err, result)
	AllFriends = result

	if type(AllFriends) ~= "table" then
		AllFriends = {}
	end

	_EngineFuncs[387](276, "FriendList")
end

function GetNumberOfFriendsOnline()
	if AllFriends then
		return #AllFriends
	else
		return 0
	end
end

InvitationsSent = {}
UPlayInvitationsSent = {}

function UpdateOneInvitationSent(invit)
	invit.Timer = invit.Timer - _CScript.S0920048163272665575829650234985703984() * 0.001

	if invit.State == "pending" then
		if invit.Timer < 0 then
			invit.State = "error"
			invit.Timer = 10
		end
	elseif invit.State == "waiting" then
		if invit.Timer < 0 then
			invit.State = "remove"
		end
	elseif invit.State == "error" then
		if invit.Timer < 0 then
			invit.State = "remove"
		end
	elseif invit.State == "canceled" then
		if invit.Timer < 0 then
			invit.State = "remove"
		end
	elseif invit.State == "accepted" and invit.Timer < 0 then
		invit.State = "remove"
	end
end

function UpdateInvitationsSent()
	local invit2remove = nil

	for profileId, invit in pairs(InvitationsSent) do
		UpdateOneInvitationSent(invit)

		if invit.State == "remove" then
			invit2remove = profileId
		end
	end

	if invit2remove ~= nil then
		InvitationsSent[invit2remove] = nil

		_EngineFuncs[387](274, GetPendingInvitationsCount())
	end
end

function IsPlayerInvited(profileId)
	return InvitationsSent[profileId] ~= nil
end

function InvitedPlayerHasJoined(profileId)
	local info = InvitationsSent[profileId]

	if not info then
		return false
	end

	info.State = "remove"
end

function GetPlayerInvitationInfo(profileId)
	local info = InvitationsSent[profileId]

	if not info then
		return false
	end

	return true, {
		State = info.State,
		SecondsLeft = math.ceil(info.Timer)
	}
end

function HasPendingInvitations()
	for profileId, invit in pairs(InvitationsSent) do
		return true
	end

	return false
end

function GetPendingInvitationsCount()
	local count = 0

	for _, _ in pairs(InvitationsSent) do
		count = count + 1
	end

	return count
end

function UPlayInvitationAlreadySent(ubiId)
	return UPlayInvitationsSent[ubiId]
end

function CancelPendingInvitation(profileId)
	if InvitationsSent[profileId] == nil then
		return
	end

	InvitationsSent[profileId].State = "canceled"
	InvitationsSent[profileId].Timer = 10
	local host = _CScript.S068905163742241586328543023498570398425()

	DBGLOG("INVIT", "ONLINE_CancelInvitation", host, "=>", profileId, "canceled by host")
	_EngineFuncs[137](host, profileId, true, CancelPendingInvitationReport)
end

function CancelPendingInvitationReport(err, result)
	DBGLOG("INVIT", "CancelPendingInvitationReport err=", err, "result=", result)
end

function CancelAllPendingInvitations()
	for inviteeId, _ in pairs(InvitationsSent) do
		CancelPendingInvitation(inviteeId)
	end

	_EngineFuncs[387](274, GetPendingInvitationsCount())
end

function OnInvitationCanceledCallback(err, result)
	if err or not result then
		return
	end

	if not result.profileId then
		return
	end

	if InvitationsSent[result.profileId] == nil then
		return
	end

	InvitationsSent[result.profileId].State = "canceled"
	InvitationsSent[result.profileId].Timer = 10
end

function OnInvitationHideCallback(err, result)
	if err or not result then
		return
	end

	if not result.profileId then
		return
	end

	if InvitationsSent[result.profileId] == nil then
		return
	end

	InvitationsSent[result.profileId].State = "canceled"
	InvitationsSent[result.profileId].Timer = 0
end

function EndCurrentStateOfPendingInvitation(profileId)
	if InvitationsSent[profileId] == nil then
		return
	end

	InvitationsSent[profileId].Timer = 0
end

function SendInvitation(params)
	if not params then
		return
	end

	params.SessionId = _CScript.S065802449859014768061418023498570398()
	params.TimeOut = params.TimeOut or 300

	if params.UbiId then
		DBGLOG("INVIT", "UPLAY_InviteToGame", params.UbiId)

		UPlayInvitationsSent[params.UbiId] = true

		_EngineFuncs[79](params.SessionId)
		_EngineFuncs[78](params.UbiId)
	end

	if params.ProfileId then
		DBGLOG("INVIT", "ONLINE_SendInvitation to", params.Name, params.ProfileId)
		_EngineFuncs[76](params.SessionId, params.UbiId, params.TimeOut, params.OtherUserName, params.OtherId, LOC("PLAYTOGETHER_INVITATION_MSG"), SendInvitationReport)

		LastProfileId = params.ProfileId
		InvitationsSent[params.ProfileId] = {
			Timer = 10,
			State = "pending",
			UbiId = params.UbiId,
			Name = params.Name,
			TimeOut = params.TimeOut
		}
	end

	_EngineFuncs[387](274, GetPendingInvitationsCount())
end

function SendInvitationReport(err, result)
	DBGLOG("INVIT", "SendInvitationReport err=", err, "result=", result)

	if type(err) == "table" then
		result = err
		err = true
	end

	if InvitationsSent[LastProfileId].State ~= "pending" then
		return
	end

	if err or not result or result.invitationSent ~= true then
		InvitationsSent[LastProfileId].State = "error"
		InvitationsSent[LastProfileId].Timer = 10
	else
		InvitationsSent[LastProfileId].State = "waiting"
		InvitationsSent[LastProfileId].Timer = InvitationsSent[LastProfileId].TimeOut
		InvitationsSent[LastProfileId].InvitId = result.invitId
	end

	_EngineFuncs[387](274, GetPendingInvitationsCount())
end

ReceivedInvitation_CheckTimer = 0
ReceivedInvitation_Number = 0
ReceivedInvitations = {}

function UpdateInvitationReceived()
	local invit = 0

	if _CScript.S06970529875535561209909902349857039() then
		invit = #ReceivedInvitations
	end

	if invit ~= ReceivedInvitation_Number then
		ReceivedInvitation_Number = invit

		_EngineFuncs[387](275, ReceivedInvitation_Number)
	end
end

function OnInvitationsToMe(err, result)
	_EngineFuncs[349]("OnInvitationsToMe", err, result)

	if err or not result then
		return
	end

	if IsSpectator and _CScript.S065802449859014768061418023498570398() > 0 then
		for k, v in pairs(result) do
			_EngineFuncs[101](v.sessionId, 0)
		end

		return
	end

	local oldInvit = {}

	for i, invit in ipairs(ReceivedInvitations) do
		oldInvit[invit.profileId] = invit
	end

	local newInvit = nil
	ReceivedInvitations = {}

	for k, v in pairs(result) do
		table.insert(ReceivedInvitations, v)

		if not oldInvit[k] then
			newInvit = v
		end
	end

	if newInvit and AcceptInvitationNotification() then
		_EngineFuncs[359](MANDB, "MDB_MsgPush", LOC("NOTIFY_INVITED_BY_SHORT", newInvit.senderName))
	end

	UpdateInvitationReceived()
end

function AcceptInvitationRequest()
	return false
end

function OnInvitationRequestCallback(err, result)
	_EngineFuncs[349]("[MAN_NET] OnInvitationRequest ", err, result)

	if not AcceptInvitationRequest() then
		return
	end

	if err or not result then
		return
	end

	params = {
		OnCancel = "OnInvitationRequestCancel",
		OnConfirm = "OnInvitationRequestConfirm",
		Id = "ManNet_Confirmation",
		TimeOut = 20000,
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		CallbacksParam = result,
		Message = LOC("NOTIFY_INVITED_BY", result.senderName)
	}

	_EngineFuncs[359](MANDB, "MDB_PushConfirmation", params)
end

function OnInvitationRequestCancel(params)
	local invitee = _CScript.S068905163742241586328543023498570398425()

	DBGLOG("INVIT", "ONLINE_CancelInvitation", params.profileId, "=>", invitee, "canceled by invitee")
	_EngineFuncs[137](params.profileId, invitee, false, CancelPendingInvitationReport)

	ReceivedInvitation_CheckTimer = 50
end

function OnCancelInvitationReport(err, result)
	return
end

function OnInvitationRequestConfirm(params)
	if params.profileId == 0 then
		_EngineFuncs[349]("[MAN_NET] OnInvitationRequestConfirm - sessionId=", params.sessionId, " profileId=", params.profileId)
	end

	_EngineFuncs[102](params.sessionId, params.profileId, DBFriends_OnJoinReport)
end

function DBFriends_OnJoinReport(err, result)
	return
end
