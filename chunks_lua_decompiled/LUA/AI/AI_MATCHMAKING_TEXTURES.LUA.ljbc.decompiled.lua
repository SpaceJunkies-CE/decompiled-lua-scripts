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
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_PROMPT_MESSAGE.LUA")

TextureSizeFactor = 0.5
TextureRatio = 0.25
TextureWidth = 1024 * TextureSizeFactor
TextureHeight = TextureWidth * TextureRatio
TextureRowSeparator = 36
TextureColumnSeparator = TextureRowSeparator * 2
MatchmakingSplit = {}
RenderMode = 1
LoadingAngle = 0
LoadingAngle2 = 0
LoadingIsInverse = 0
LoadingSpeed = 3.14159
PreviousLoadingAngle = 0
ElapsedTime = 0
FormatedElapsedTime = ""
PlayersConnection = {}
PlayerCount = 4
InvitationCount = 0
CallbackTextureChanged = {}
PreviousHMDIsMounted = nil
HUDInstructionsTimer = 3000
RefreshTimer = 5000

function PreloadAI(object)
	FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
	FontIndex = MEDIA_Preload(Font_ToString(FONTS.TheCrew_80_Bold))
	LoadingTexture = MEDIA_Preload("./DATA/Assets/FX/LoadingNew.png")
	MAN_CARD = MEDIA_Preload(".\\LUA\\AI\\MAN_CARD.LUA")
	MAN_DIALOG_BOXES = MEDIA_Preload(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
	MAN_NET = MEDIA_Preload(".\\LUA\\AI\\MAN_NET.LUA")
	PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
	PlayerCount = 6
	PlayersByTeam = math.floor(PlayerCount * 0.5)
	TeamUpFriendsCount = PlayersByTeam - 1
	local c = PlayerCount - 1

	for i = 0, c do
		MatchmakingSplit[i] = {
			EstimatedTime = -1,
			FormatedEstimatedTime = "",
			IsReady = false,
			RenderTexture = MEDIA_Preload("W:" .. TextureWidth .. " H:" .. TextureHeight .. " B:4 T:0 Z:0 M:0 [MATCHMAKING_PEER_" .. tostring(i) .. "] VOID")
		}
		NoInvitationSentTexture = MEDIA_Preload("W:" .. TextureWidth .. " H:" .. TextureHeight .. " B:4 T:0 Z:0 M:0 [NO_INVITATION_SENT] VOID")
		BlackTexture = MEDIA_Preload("./DATA/Assets/TextureBank/Kits_FX/Basics/Black.png")
		RenderNoInvitationSentTexture = true
		CallbackTextureChanged[i] = {}
		FriendsTeamFriendPeerID = nil
	end

	ReadyWidth = 1024 * TextureSizeFactor
	ReadyRatio = 0.06666666666666667
	ReadyHeight = ReadyWidth * ReadyRatio
	ReadyTexture = MEDIA_Preload("W:" .. ReadyWidth .. " H:" .. ReadyHeight .. " B:4 T:0 Z:0 S:0 M:0 C:0 [ReadyTexture] VOID")
	NotReadyTexture = MEDIA_Preload("W:" .. ReadyWidth .. " H:" .. ReadyHeight .. " B:4 T:0 Z:0 S:0 M:0 C:0 [NotReadyTexture] VOID")
	MatchmakingTexture = MEDIA_Preload("W:" .. ReadyWidth .. " H:" .. ReadyHeight .. " B:4 T:0 Z:0 S:0 M:0 C:0 [MatchmakingTexture] VOID")
	InviteAFriendTexture = MEDIA_Preload("W:" .. ReadyWidth .. " H:" .. ReadyHeight .. " B:4 T:0 Z:0 S:0 M:0 C:0 [InviteAFriendTexture] VOID")
	RenderPanelTextures = true
	MegaTextureColumnCount = PlayerCount > 4 and 2 or 1
	MegaTextureLineCount = PlayerCount / MegaTextureColumnCount
	MegaTextureWidth = TextureWidth * 2 + TextureColumnSeparator
	MegaTextureHeight = (TextureHeight + ReadyHeight) * PlayersByTeam + TextureRowSeparator * (PlayersByTeam - 1)
	MatchmakingMegaTexture = MEDIA_Preload("W:" .. MegaTextureWidth .. " H:" .. MegaTextureHeight .. " B:4 T:0 Z:0 M:1 [MATCHMAKING_MEGATEXTURE] VOID")
	FriendsTeamTexture = MEDIA_Preload("W:" .. math.floor(MegaTextureWidth * 0.5) .. " H:" .. MegaTextureHeight .. " B:4 T:0 Z:0 M:1 [MATCHMAKING_TEAMSUPTEXTURE] VOID")

	_EngineFuncs[353](object.World, 42, MatchmakingMegaTexture)
	_EngineFuncs[353](object.World, 43, FriendsTeamTexture)

	FriendsTeamCurrentTexture = FriendsTeamTexture
end

function InitAI(object)
	this = object
	local c = PlayerCount - 1

	for i = 0, c do
		PlayersConnection[i] = false
	end

	IsPublicSession = _EngineFuncs[357](MAN_NET, "IsQuickplaySession")
	IsPrivateSession = _EngineFuncs[357](MAN_NET, "IsPrivateSession")
	IsBotSession = _EngineFuncs[352](this.World, 56)
	IsFriendsTeamSession = _EngineFuncs[357](MAN_NET, "IsFriendsTeamSession")
	IsDevMode = _CScript.S0012161490807920329185850234985703984251463("dev")
	IsInMenu = _EngineFuncs[357](MAN_DIALOG_BOXES, "MDB_MainMenuOpened")

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](7, "Render")
	_EngineFuncs[377](245, "OnPlayerConnect")
	_EngineFuncs[377](268, "OnPlayerDisconnect")
	_EngineFuncs[377](274, "OnInvitationListChanged")
	_EngineFuncs[377](264, "OnLanguageChange")
	_EngineFuncs[377](284, "OnArmoryTabletStateChanged")
	_EngineFuncs[377](288, "OnReceivedAvgTimeToJoin")
	_EngineFuncs[377](281, "OnSessionModeChanged")
	_EngineFuncs[377](197, "PlayerMenuEnter")
	_EngineFuncs[377](198, "PlayerMenuExit")
	AddOutput("Screen", "reference")
	AddInput("Player0Enter", function ()
		SetPlayerState(0, true)
	end)
	AddInput("Player0Exit", function ()
		SetPlayerState(0, false)
	end)
	AddInput("Player1Enter", function ()
		SetPlayerState(1, true)
	end)
	AddInput("Player1Exit", function ()
		SetPlayerState(1, false)
	end)
	AddInput("Player2Enter", function ()
		SetPlayerState(2, true)
	end)
	AddInput("Player2Exit", function ()
		SetPlayerState(2, false)
	end)
	AddInput("Player3Enter", function ()
		SetPlayerState(3, true)
	end)
	AddInput("Player3Exit", function ()
		SetPlayerState(3, false)
	end)
	AddInput("OnTeamsUpStartMatchmaking", OnTeamsUpStartMatchmaking)
	SetPanelTexts()
	UpdateTextures()
end

function OnTeamsUpStartMatchmaking()
	FriendsTeamCurrentTexture = MatchmakingMegaTexture
end

function End()
	if Dlg then
		DestroyPromptMessage(Dlg)

		Dlg = nil
	end
end

function PlayerMenuEnter()
	IsInMenu = true
end

function PlayerMenuExit()
	IsInMenu = false
end

function SetPlayerState(PeerID, IsEnter)
	MatchmakingSplit[PeerID].IsReady = IsEnter

	UpdateTextures()
end

function RegisterCallbackTextureChanged(callbackName, peerID, lua)
	table.insert(CallbackTextureChanged[peerID], {
		CallbackName = callbackName,
		LUA = lua
	})
end

function OnPlayerConnect(playerID)
	local slot = playerID
	PlayersConnection[slot] = true

	OnReceivedAvgTimeToJoin(nil)

	if MatchmakingSplit and MatchmakingSplit[slot] then
		MatchmakingSplit[slot].PlayerCard = _EngineFuncs[357](MAN_CARD, "GetCardTexture", playerID)
	end

	UpdateTextures()

	ElapsedTime = 0

	_EngineFuncs[349]("SCREEN OnPlayerConnect playerID = ", playerID)
	_EngineFuncs[349]("SCREEN OnPlayerConnect PlayersConnection = ", PlayersConnection)
	_EngineFuncs[349]("SCREEN OnPlayerConnect MatchmakingSplit = ", MatchmakingSplit)
end

function OnPlayerDisconnect(playerID)
	PlayersConnection[playerID] = false

	OnReceivedAvgTimeToJoin(nil)
	UpdateTextures()

	ElapsedTime = 0

	_EngineFuncs[349]("SCREEN OnPlayerDisconnect playerID = ", playerID)
	_EngineFuncs[349]("SCREEN OnPlayerDisconnect PlayersConnection = ", PlayersConnection)
	_EngineFuncs[349]("SCREEN OnPlayerDisconnect MatchmakingSplit = ", MatchmakingSplit)
end

LastData = nil

function OnReceivedAvgTimeToJoin(Error, Data)
	Data = Data or LastData
	LastData = Data
	local failed = Error or Data == nil or Data.times == nil or type(Data.times) ~= "table" or #Data.times == 0
	local c = PlayerCount - 1
	local dataIDX = 1

	for i = 0, c do
		if not PlayersConnection[i] then
			if failed or not Data.times[dataIDX] then
				MatchmakingSplit[i].EstimatedTime = -1
			else
				MatchmakingSplit[i].EstimatedTime = Data.times[dataIDX]
			end

			dataIDX = dataIDX + 1
		else
			MatchmakingSplit[i].EstimatedTime = 0
		end
	end
end

function OnSessionModeChanged()
	IsPublicSession = _EngineFuncs[357](MAN_NET, "IsQuickplaySession")
	IsPrivateSession = _EngineFuncs[357](MAN_NET, "IsPrivateSession")
	IsBotSession = _EngineFuncs[352](this.World, 56)
	IsFriendsTeamSession = _EngineFuncs[357](MAN_NET, "IsFriendsTeamSession")
end

function OnInvitationListChanged(Count)
	InvitationCount = Count
	HUDInstructionsTimer = 60000
	ElapsedTime = 0

	UpdateTextures()
end

ArmoryTabletState = nil

function OnArmoryTabletStateChanged(state)
	ArmoryTabletState = state
end

local LanguageScale = 1

function SetPanelTexts()
	LanguageScale = LOCrelativeScale()
	ReadyText = LOC("LOBBY_Ready")
	NotReadyText = LOC("LOBBY_NotReady")
	MatchmakingText = LOC("LOBBY_Matchmaking")
	InviteAFriendText = LOC("LOBBY_InviteAFriend")
	RenderPanelTextures = true
end

function OnLanguageChange()
	LOC_CleanCache()
	SetPanelTexts()

	RenderNoInvitationSentTexture = true
end

function UpdateReadyStates()
	LobbyManagerLUA = LobbyManagerLUA or _EngineFuncs[352](this.World, 37)

	if LobbyManagerLUA then
		local needUpdateTextures = false
		local states = _EngineFuncs[357](LobbyManagerLUA, "GetPlayerReady")
		local c = PlayerCount - 1

		for i = 0, c do
			local newState = states[i] or false

			if newState ~= MatchmakingSplit[i].IsReady then
				MatchmakingSplit[i].IsReady = newState
				needUpdateTextures = true
			end
		end

		if needUpdateTextures then
			UpdateTextures()
		end
	end
end

function UpdateTextures()
	local c = PlayerCount - 1
	local invitCount = InvitationCount
	local invitCountFriendsTeam = math.min(invitCount, 1)
	local friendsTeamIsFriend = true

	for i = 0, c do
		if PlayersConnection[i] then
			MatchmakingSplit[i].Texture = MatchmakingSplit[i].PlayerCard

			if MatchmakingSplit[i].IsReady then
				MatchmakingSplit[i].PanelTexture = ReadyTexture
			else
				MatchmakingSplit[i].PanelTexture = NotReadyTexture
			end
		elseif IsPublicSession then
			MatchmakingSplit[i].Texture = MatchmakingSplit[i].RenderTexture
			MatchmakingSplit[i].PanelTexture = MatchmakingTexture
		elseif IsBotSession then
			MatchmakingSplit[i].Texture = BlackTexture
			MatchmakingSplit[i].PanelTexture = BlackTexture
		elseif IsPrivateSession then
			if invitCount > 0 then
				MatchmakingSplit[i].Texture = MatchmakingSplit[i].RenderTexture
				invitCount = invitCount - 1
				MatchmakingSplit[i].PanelTexture = InviteAFriendTexture
			else
				MatchmakingSplit[i].Texture = NoInvitationSentTexture
				MatchmakingSplit[i].PanelTexture = InviteAFriendTexture
			end
		elseif DisplayInvite then
			MatchmakingSplit[i].IsFriend = true

			if invitCountFriendsTeam > 0 then
				MatchmakingSplit[i].Texture = MatchmakingSplit[i].RenderTexture
				invitCountFriendsTeam = invitCountFriendsTeam - 1
				MatchmakingSplit[i].PanelTexture = InviteAFriendTexture
			else
				MatchmakingSplit[i].Texture = NoInvitationSentTexture
				MatchmakingSplit[i].PanelTexture = InviteAFriendTexture
			end
		else
			MatchmakingSplit[i].Texture = MatchmakingSplit[i].RenderTexture
			MatchmakingSplit[i].PanelTexture = MatchmakingTexture
		end

		local callbacks = CallbackTextureChanged[i]
		local c2 = #callbacks

		for j = 1, c2 do
			_EngineFuncs[356](callbacks[j].LUA, callbacks[j].CallbackName, MatchmakingSplit[i].Texture, MatchmakingSplit[i].PanelTexture)
		end
	end
end

function UpdateAI()
	LoadingAngle = LoadingAngle + _CScript.S0920048163272665575829650234985703984() * LoadingSpeed * 0.001
	LoadingAngle = LoadingAngle % 6.28318
	LoadingAngle2 = LoadingAngle - 3.14159

	if LoadingAngle2 < PreviousLoadingAngle then
		LoadingIsInverse = LoadingIsInverse + 1
		LoadingIsInverse = LoadingIsInverse % 2
	end

	PreviousLoadingAngle = LoadingAngle2

	if IsPublicSession then
		local c = PlayerCount - 1

		for i = 0, c do
			local data = MatchmakingSplit[i]

			if data.EstimatedTime < 0 then
				data.FormatedEstimatedTime = ""
			else
				local oldEstimatedTime = data.EstimatedTime
				data.EstimatedTime = math.max(0, data.EstimatedTime - _CScript.S0920048163272665575829650234985703984())

				if data.EstimatedTime > 600000 then
					data.FormatedEstimatedTime = "> 10 min"
				else
					data.FormatedEstimatedTime = FormatTime(data.EstimatedTime)
				end
			end
		end
	elseif IsPrivateSession or IsFriendsTeamSession and InvitationCount > 0 then
		ElapsedTime = ElapsedTime + _CScript.S0920048163272665575829650234985703984()
		FormatedElapsedTime = FormatTime(ElapsedTime)
	end

	if _CScript.S09811270394213574386121902349857039() then
		RenderMode = 1
	else
		RenderMode = 0
	end

	if not _CScript.S09811270394213574386121902349857039() and not IsInMenu and not IsDevMode and not _CScript.S06701413753424859944311602349857039() then
		local dialog = {
			Id = "Matchmaking",
			Priority = 4,
			Class = "TypeGroup_V",
			AllowInteraction = false,
			SubContents = {}
		}
		local image = MatchmakingMegaTexture

		if IsFriendsTeamSession then
			image = FriendsTeamCurrentTexture
		end

		table.insert(dialog.SubContents, {
			Class = "TypeImage",
			Image = image
		})
		ADD_DialogBox(dialog)
	end

	if IsFriendsTeamSession and not IsDevMode then
		DisplayInvite = _EngineFuncs[357](MAN_NET, "NETMODE_PulseInvite")

		if DisplayInvite then
			if ArmoryTabletState == "Activated" or IsInMenu then
				if Dlg then
					DestroyPromptMessage(Dlg)

					Dlg = nil
				end
			else
				HUDInstructionsTimer = HUDInstructionsTimer - _CScript.S0920048163272665575829650234985703984()

				if HUDInstructionsTimer < 0 then
					DestroyPromptMessage(Dlg)

					Dlg = CreatePromptMessage("LOBBY_INVITE_A_FRIEND", 13, 3000)
					HUDInstructionsTimer = 60000
				end
			end
		end
	end

	DisplayPromptMessages()

	RefreshTimer = RefreshTimer - _CScript.S0920048163272665575829650234985703984()

	if RefreshTimer < 0 then
		RefreshTimer = 5000
	end

	UpdateReadyStates()
end

function FormatTime(TimeMS)
	local seconds = math.modf(TimeMS / 1000)
	local minutes = math.floor(seconds / 60)
	seconds = seconds % 60
	local m = tostring(minutes)

	if minutes < 10 then
		m = "0" .. m
	end

	local s = tostring(seconds)

	if seconds < 10 then
		s = "0" .. s
	end

	local formattedTime = m .. ":" .. s

	return formattedTime
end

local QuadShader = _EngineFuncs[292]([[
	float thresholdAngle = vector0.x;
	float aaAngle = thresholdAngle + 0.1;
	float inverse =  vector0.y;
	float2 txc = (TexCoord.xy - 0.5) * 2;
	txc.xy = float2(-txc.y, -txc.x);
	txc = normalize(txc);
	float currentAngle = acos(txc.x);
	float isSinPos = step(0, txc.y);
	currentAngle *= (2 * isSinPos - 1);
	float aa = 1 - saturate(aaAngle - currentAngle);
	float draw = step(thresholdAngle, currentAngle);
	float4 sample = FETCH_B(tx0, TexCoord.xy);
	sample *= ((int)draw ^ (int)inverse);
	RETURN(sample * 1);
]])
local CopyShader = _EngineFuncs[292]([[
	float4 sample = FETCH_P(tx0, TexCoord.xy*vector1.xy);
	//sample = float4(1, 0, 0, 1);
	sample.a = 1;
	RETURN(sample);
]])
local ColorShader = _EngineFuncs[292]([[
	float4 sample = vector0;
	sample.a = 1;
	RETURN(sample);
]])
local FontShader = _EngineFuncs[292]([[
	float4 sample = FETCH_B(tx0, TexCoord);
	float4 R = vector0.bgra;
	R.a = sample.a;
	//R.rgb *= vector0.x;
    RETURN(R);
]])

function ToScreen(vector2, w, h)
	vectorRet = Vector4()
	vectorRet.x = vector2.x * w
	vectorRet.y = vector2.y * h

	return vectorRet
end

function Render()
	local currentFont = _CScript.S017905355350214736570639023498570398425146()

	if RenderNoInvitationSentTexture then
		RenderNoInvitationSentTexture = false

		_FFILocalFuncs[178](NoInvitationSentTexture)
		_FFILocalFuncs[200](true, false, Vector4(0, 0, 0, 1))
		_FFILocalFuncs[195]()
		_CScript.S020514617049748632360762023498570398425146()
		_FFILocalFuncs[16](FontIndex)
		_CScript.S018708812555776940187910023498570398(0.5 * TextureSizeFactor, 0.5 * TextureSizeFactor)
		_FFILocalFuncs[188](ToScreen(Vector2(0.5, 0.5), TextureWidth, TextureHeight), Vector4(0, 0.8, 1, 1), LOC("NET_NOINVITATIONSENT"), FontShader)
		_CScript.S018708812555776940187910023498570398(1, 1)
		_FFILocalFuncs[178]()
	end

	local c = PlayerCount - 1

	for i = 0, c do
		local data = MatchmakingSplit[i]

		if data.Texture == data.RenderTexture then
			local centerLoading = data.EstimatedTime < 0

			_FFILocalFuncs[178](data.RenderTexture)
			_FFILocalFuncs[200](true, false, Vector4(0, 0, 0, 1))
			_FFILocalFuncs[195]()
			_CScript.S020514617049748632360762023498570398425146()
			_FFILocalFuncs[16](FontIndex)
			_CScript.S089301670716120038480552023498570398(0, Vector4(LoadingAngle2, LoadingIsInverse, 0, 0))
			_CScript.S0891183274272391766701500234985703984(0, LoadingTexture)

			local text = LOC("LOBBY_EstimatedTime")
			local time = data.FormatedEstimatedTime
			local color = Vector4(1, 0.8, 0, 1)

			if IsPrivateSession or IsFriendsTeamSession and InvitationCount > 0 and data.IsFriend then
				text = LOC("LOBBY_ElapsedTime")
				time = FormatedElapsedTime
				color = Vector4(0, 0.8, 1, 1)
				centerLoading = false
			end

			local xOffset = centerLoading and 0.4 or 0.1

			_CScript.S01181055763692645060762502349857(Vector4(TextureWidth * xOffset, TextureHeight * 0.1, TextureHeight * 0.8 + TextureWidth * xOffset, TextureHeight * 0.9), QuadShader)
			_CScript.S018708812555776940187910023498570398(0.5 * TextureSizeFactor, 0.5 * TextureSizeFactor)

			if not centerLoading then
				_FFILocalFuncs[186](ToScreen(Vector2(1 - xOffset, 0.62), TextureWidth, TextureHeight), color, text, FontShader)
			end

			_CScript.S018708812555776940187910023498570398(1 * TextureSizeFactor, 1 * TextureSizeFactor)

			if not centerLoading then
				_FFILocalFuncs[186](ToScreen(Vector2(1 - xOffset, 0.12), TextureWidth, TextureHeight), Vector4(1, 1, 1, 1), time, FontShader)
			end

			_CScript.S018708812555776940187910023498570398(1, 1)
			_FFILocalFuncs[178]()
		end
	end

	if RenderPanelTextures then
		RenderPanelTextures = false

		_FFILocalFuncs[16](ReadyFont)
		_FFILocalFuncs[178](ReadyTexture)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[195]()
		_CScript.S020514617049748632360762023498570398425146()
		_CScript.S018708812555776940187910023498570398(0.75 * LanguageScale * TextureSizeFactor, 0.75 * LanguageScale * TextureSizeFactor)
		_FFILocalFuncs[188](ToScreen(Vector4(0.5, 0.58, 0, 0), ReadyWidth, ReadyHeight), Vector4(0, 1, 0, 1), ReadyText, FontShader)
		_FFILocalFuncs[178](NotReadyTexture)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[188](ToScreen(Vector4(0.5, 0.58, 0, 0), ReadyWidth, ReadyHeight), Vector4(1, 0, 0, 1), NotReadyText, FontShader)
		_FFILocalFuncs[178](MatchmakingTexture)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[188](ToScreen(Vector4(0.5, 0.58, 0, 0), ReadyWidth, ReadyHeight), Vector4(1, 1, 1, 1), MatchmakingText, FontShader)
		_FFILocalFuncs[178](InviteAFriendTexture)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[188](ToScreen(Vector4(0.5, 0.58, 0, 0), ReadyWidth, ReadyHeight), Vector4(1, 1, 1, 1), InviteAFriendText, FontShader)
		_CScript.S018708812555776940187910023498570398(1, 1)
	end

	_FFILocalFuncs[178](MatchmakingMegaTexture)
	_FFILocalFuncs[200](true, true)
	_FFILocalFuncs[195]()
	_CScript.S020514617049748632360762023498570398425146()

	local slotIDX = 0
	local separatorOutlineRatio = 0.04

	for i = 0, c do
		if PlayersConnection[i] and MatchmakingSplit[i].Texture then
			local X = slotIDX < PlayersByTeam and 0 or TextureWidth + TextureColumnSeparator
			local rowIDX = slotIDX % PlayersByTeam
			local Y = MegaTextureHeight - rowIDX * ((MegaTextureHeight - TextureRowSeparator * (PlayersByTeam - 1)) / PlayersByTeam + TextureRowSeparator)
			local data = MatchmakingSplit[i]
			local xOffset = TextureColumnSeparator * (1 - separatorOutlineRatio * 0.5) * 0.25

			if PlayersByTeam <= slotIDX then
				xOffset = -xOffset
			end

			_CScript.S0891183274272391766701500234985703984(0, data.PanelTexture)
			_CScript.S089301670716120038480552023498570398(1, Vector4(1, 1, 1, 1))
			_CScript.S01181055763692645060762502349857(Vector4(X + xOffset, Y - ReadyHeight, X + xOffset + TextureWidth, Y), CopyShader)
			_CScript.S0891183274272391766701500234985703984(0, data.Texture)
			_CScript.S01181055763692645060762502349857(Vector4(X + xOffset, Y - ReadyHeight - TextureHeight, X + xOffset + TextureWidth, Y - ReadyHeight), CopyShader)

			slotIDX = slotIDX + 1
		end
	end

	for i = 0, c do
		if not PlayersConnection[i] then
			local X = slotIDX < PlayersByTeam and 0 or TextureWidth + TextureColumnSeparator
			local rowIDX = slotIDX % PlayersByTeam
			local Y = MegaTextureHeight - rowIDX * ((MegaTextureHeight - TextureRowSeparator * (PlayersByTeam - 1)) / PlayersByTeam + TextureRowSeparator)
			local data = MatchmakingSplit[i]
			local xOffset = TextureColumnSeparator * (1 - separatorOutlineRatio * 0.5) * 0.25

			if PlayersByTeam <= slotIDX then
				xOffset = -xOffset
			end

			_CScript.S089301670716120038480552023498570398(1, Vector4(1, 1, 1, 1))
			_CScript.S0891183274272391766701500234985703984(0, data.PanelTexture)
			_CScript.S01181055763692645060762502349857(Vector4(X + xOffset, Y - ReadyHeight, X + xOffset + TextureWidth, Y), CopyShader)
			_CScript.S0891183274272391766701500234985703984(0, data.Texture)
			_CScript.S01181055763692645060762502349857(Vector4(X + xOffset, Y - ReadyHeight - TextureHeight, X + xOffset + TextureWidth, Y - ReadyHeight), CopyShader)

			slotIDX = slotIDX + 1
		end
	end

	local outlineColor = Vector4(0.5, 0.5, 0.5, 1)
	local X = TextureWidth + TextureColumnSeparator * (0.5 - separatorOutlineRatio * 0.5)
	local Y = MegaTextureHeight
	local data = MatchmakingSplit[i]

	_CScript.S089301670716120038480552023498570398(0, outlineColor)
	_CScript.S01181055763692645060762502349857(Vector4(X, Y - MegaTextureHeight, X + TextureColumnSeparator * separatorOutlineRatio, Y), ColorShader)

	slotIDX = slotIDX + 1

	if IsFriendsTeamSession then
		_FFILocalFuncs[178](FriendsTeamTexture)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[195]()
		_CScript.S02071769971596940578820602349857039842514()
		_CScript.S0891183274272391766701500234985703984(0, MatchmakingMegaTexture)
		_CScript.S089301670716120038480552023498570398(1, Vector4(0.99, 1, 1, 1))
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, MegaTextureWidth, MegaTextureHeight), CopyShader)
	end

	_FFILocalFuncs[178]()
	_FFILocalFuncs[16](currentFont)
end

function GetMatchmakingTexture(PeerID)
	if PeerID then
		return MatchmakingSplit[PeerID].Texture
	else
		return MatchmakingMegaTexture
	end
end
