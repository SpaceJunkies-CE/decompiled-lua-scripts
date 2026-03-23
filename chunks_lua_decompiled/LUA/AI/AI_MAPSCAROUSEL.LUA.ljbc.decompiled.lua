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
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_PROMPT_MESSAGE.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile("./LUA/AI/LIB_HOLOGRAM.LUA")
dofile(".\\LUA\\AI\\LIB_DATABASES_UTILS.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
dofile(".\\LUA\\AI\\LIB_WIDGET.LUA")
dofile(".\\LUA\\AI\\LIB_MAPSCAROUSEL_PLAYERSTEAMS.LUA")
dofile(".\\LUA\\Curve2D.LUA")

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local WORLDAI = _CScript.S04260337395015127791801002349857("./LUA/WORLD_AI.LUA")
local MAN_NET = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_NET.LUA")
local MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local MAN_PLAYER_SLOT = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_SLOT.LUA")
WID_MapsCarousel = dofile(".\\DATA\\WIDGETS\\WID_MapsCarousel.lua")
local GamemodeDescriptions = {
	{
		TeamRepartition = "Elo",
		Name = "DUEL",
		IconPath = "./DATA/Assets/UI/GamemodeDuelIcon.png",
		AllowBots = true
	},
	{
		IsTeamForbidden = true,
		AllowBots = true,
		Name = "FREEFORALL",
		TeamRepartition = "OnePlayerTeam",
		IconPath = "./DATA/Assets/UI/GamemodeFfaIcon.png"
	},
	{
		TeamRepartition = "Elo",
		Name = "TEAM_DEATHMATCH",
		IconPath = "./DATA/Assets/UI/GamemodeTdmIcon.png"
	},
	{
		TeamRepartition = "Elo",
		Name = "KING",
		IconPath = "./DATA/Assets/UI/GamemodeKingIcon.png"
	},
	{
		IsTeamForbidden = true,
		Name = "GUNMODE",
		IconPath = "./DATA/Assets/UI/GamemodeTdmGunRush.png",
		TeamRepartition = "OnePlayerTeam"
	},
	{
		TeamRepartition = "Elo",
		Name = "CHIVALRY",
		IconPath = "./DATA/Assets/UI/GamemodeTdmIcon.png"
	},
	{
		IsTeamForbidden = true,
		Name = "OSOK_FREEFORALL",
		IconPath = "./DATA/Assets/UI/GamemodeOneShot.png",
		TeamRepartition = "OnePlayerTeam"
	},
	{
		TeamRepartition = "Elo",
		Name = "OSOK_TEAM_DEATHMATCH",
		IconPath = "./DATA/Assets/UI/GamemodeOneShot.png",
		NeededPlayersCount = {
			2,
			4,
			6
		}
	},
	[10] = {
		IsTeamForbidden = true,
		Name = "CHIVALRY_FFA",
		IconPath = "./DATA/Assets/UI/GamemodeTdmIcon.png",
		TeamRepartition = "OnePlayerTeam"
	}
}
local Panels = {}
local Maps = {}

function PreloadAI(object)
	this = object
	this.NetworkSimple = true

	WIDGET_PreloadWidgets(WID_MapsCarousel)

	MapsList = _EngineFuncs[357](MAN_DATABASES, "GetDbElements", "Maps")

	for friendlyName, map in pairs(MapsList) do
		local newMap = {
			FriendlyName = friendlyName,
			MapName = map.MapName,
			NameLocId = map.NameLocId,
			DisplayTexture = map.DisplayTexture,
			Weights = map.Weights,
			IsBotForbidden = map.IsBotForbidden
		}

		if map.DisplayTexture ~= nil then
			newMap.TextureIndex = MEDIA_Preload(map.DisplayTexture)
		end

		table.insert(Maps, newMap)
	end

	PanelGaugeTextureSize = Vector2(256, 256)
	PanelGaugeTextureIndex = MEDIA_Preload("W:" .. PanelGaugeTextureSize.x .. " H:" .. PanelGaugeTextureSize.y .. " B:4 T:0 Z:0 S:0 M:1 C:00000000 [CarouselGauge" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	BackgroundScene = MEDIA_Preload("./DATA/Assets/Props/Tvscreen/MapsCarouselBackground.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "] UNIC")
	ArrowTextureMediaIndex = MEDIA_Preload("./DATA/Assets/UI/ArrowTarget.png")
	TitleTextureMediaIndex = MEDIA_Preload("./DATA/Assets/UI/MENUS/BanFondTexteMenu.png")
	NotReadyTextureMediaIndex = MEDIA_Preload("./DATA/Assets/UI/MENUS/TeamSlotBackground.png")
	ReadyTextureMediaIndex = MEDIA_Preload("./DATA/Assets/UI/MENUS/ReadyBackground.png")

	for _, v in pairs(GamemodeDescriptions) do
		if v.IconPath then
			v.IconMediaIndex = MEDIA_Preload(v.IconPath)
		end
	end

	PanelScreenTextureSize = Vector2(2048, 942) * 0.5

	for i = 1, 4 do
		panel = {
			ScreenFbxMediaIndex = MEDIA_Preload(this.PanelObjectFBX .. "[CarouselPanel" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. i .. "]UNIC"),
			ScreenTextureIndex = MEDIA_Preload("W:" .. PanelScreenTextureSize.x .. " H:" .. PanelScreenTextureSize.y .. " B:4 T:0 Z:0 S:0 M:1 C:00000000 [CarouselPanel" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. i .. "] VOID"),
			ForwardScreenFbxMediaIndex = MEDIA_Preload(this.PanelObjectFBX .. "[ForwardCarouselPanel" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. i .. "]UNIC"),
			ForwardScreenTextureIndex = MEDIA_Preload("W:" .. PanelScreenTextureSize.x .. " H:" .. PanelScreenTextureSize.y .. " B:4 T:0 Z:0 S:0 M:1 C:00000000 [ForwardCarouselPanel" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. i .. "] VOID")
		}

		table.insert(Panels, panel)
	end

	EmptyPanelBackgroundTextureIndex = MEDIA_Preload(this.EmptyPanelTextureName)
	EmptyPanelTextureIndex = MEDIA_Preload("W:" .. PanelScreenTextureSize.x .. " H:" .. PanelScreenTextureSize.y .. " B:4 T:0 Z:0 S:0 M:1 C:00000000 [CarouselEmptyPanel" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	OtherMapPanelBackgroundTextureIndex = MEDIA_Preload(this.OtherMapPanelTextureName)
	OtherMapPanelTextureIndex = MEDIA_Preload("W:" .. PanelScreenTextureSize.x .. " H:" .. PanelScreenTextureSize.y .. " B:4 T:0 Z:0 S:0 M:1 C:00000000 [CarouselOtherMapPanel" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	ScreenMapFontMediaIndex = MEDIA_Preload(Font_ToString(FONTS.WidgetsDefault))
	ScreenReadyFontMediaIndex = MEDIA_Preload(Font_ToString(FONTS.GameInfo_ScoreTitle))
	ReadyPanelBackgroundTextureIndex = MEDIA_Preload(this.ReadyBackgroundTextureName)
	ReadyPanelMeshIndex = MEDIA_Preload(this.PanelObjectFBX .. "[" .. _CScript.S03770792633994897650922102349857039842514() .. ":Player]UNIC")
	ReadyPanelTextureIndex = MEDIA_Preload("W:" .. PanelScreenTextureSize.x .. " H:" .. PanelScreenTextureSize.y .. " B:4 T:0 Z:0 S:0 M:1 C:00000000 [CarouselReadyPanel" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	PlayerScreenTextureSize = Vector2(PanelScreenTextureSize.x * 0.25, PanelScreenTextureSize.y) * 2

	PreloadHologram()

	return MediasToPreload
end

function InitAI(object)
	this = object
	this.NetworkSimple = true

	LIB_Init()

	IsTeamUpSession = _EngineFuncs[357](MAN_NET, "IsFriendsTeamSession")
	IsPrivateSession = _EngineFuncs[357](MAN_NET, "IsSessionPrivate")
	IsBotMode = _EngineFuncs[352](this.World, 56)
	CanUseOtherMapPanel = true
	this.MotionID = _FFILocalFuncs[67](this.Matrix, true)

	_EngineFuncs[353](-1, 3, this.MotionID)

	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.I)

	RootWidget = WIDGET_FactoryWidget(WID_MapsCarousel.RootWidgetData)

	RootWidget.Create()
	InitPlayersTeamsPanel(RootWidget, 6)

	NetProxy = NetProxy or {}
	CurrentMapKey = nil
	CurrentPageIndex = nil
	CurrentShuffledMapsKeys = nil
	CurrentUseOtherMapPanel = nil
	CurrentRematchMapsKey = nil
	CurrentShuffleVersion = 0
	CurrentPlayersCount = nil
	CurrentRealPlayersCount = nil
	CurrentPlayersCountTimestamp = nil
	CurrentVoteCountMax = nil
	CurrentMapsCountByPage = nil
	CurrentMapsPageCanLoop = nil
	VoteMapKeyBySlotID = nil
	VotesCountByMapKey = nil
	VoteVersion = 0
	EndOfVoteTimestamp = nil
	EndOfVoteCountdown = nil
	EndOfVoteResolutionMapCandidates = nil
	EndOfVoteResolutionMapKey = nil
	EndOfVoteResolutionTimestamp = nil
	EndOfVoteResolutionTickRepartition = nil
	AreMapsOnPanelsDirty = false
	IsCurrentSelectedPanelDirty = false
	IsLocked = false
	LockingCursor = nil
	IsMapSelected = false
	IsEnabled = false
	IsDisplayed = false
	DisplayState = 0
	MapDisplayCursor = 0
	ReadyDisplayCursor = 0
	IsVoteLocked = false
	IsVoteLockedTime = nil
	HighlightedMapKey = nil
	CurrentPageSwitchTime = nil
	IsReadyPanelTextureDirty = nil
	this.PanelDiagonalOffset = Vector4(470, 220)
	this.PanelScale = 0.68
	this.PanelBoxShapeExtents = Vector4(460, 210, 100)
	this.ForwardPanelOffset = 100
	local panelRotationQuat = _FFILocalFuncs[132](_FFILocalFuncs[139](Vector4(-math.pi * 0.5)), _FFILocalFuncs[139](Vector4(0, 0, math.pi * 0.5)))
	PanelRotationMatrix = _FFILocalFuncs[152](panelRotationQuat)

	if TitleTextureMediaIndex then
		TitleTextureSize = _CScript.S043300792042873622743434023498570(TitleTextureMediaIndex)
	end

	if NotReadyTextureMediaIndex then
		NotReadyTextureSize = _CScript.S043300792042873622743434023498570(NotReadyTextureMediaIndex)
	end

	Panels[1].LocalPosition = Vector4(-this.PanelDiagonalOffset.x, this.PanelDiagonalOffset.y) * this.PanelScale
	Panels[2].LocalPosition = Vector4(this.PanelDiagonalOffset.x, this.PanelDiagonalOffset.y) * this.PanelScale
	Panels[3].LocalPosition = Vector4(-this.PanelDiagonalOffset.x, -this.PanelDiagonalOffset.y) * this.PanelScale
	Panels[4].LocalPosition = Vector4(this.PanelDiagonalOffset.x, -this.PanelDiagonalOffset.y) * this.PanelScale

	for index, panel in ipairs(Panels) do
		panel.DisplayedMapKey = nil
		panel.BorderObjectIndex = _EngineFuncs[272](panel.ScreenFbxMediaIndex, this.PanelBorderObjectName)
		panel.ScreenObjectIndex = _EngineFuncs[272](panel.ScreenFbxMediaIndex, this.PanelScreenObjectName)

		_FFILocalFuncs[105](panel.ScreenFbxMediaIndex, panel.ScreenObjectIndex, 0)
		_CScript.S09141530780898188106153502349857039842514632(panel.ScreenFbxMediaIndex, panel.ScreenObjectIndex, 0, 0, panel.ScreenTextureIndex)
		_FFILocalFuncs[103](panel.ScreenFbxMediaIndex, panel.BorderObjectIndex, true, true)
		_FFILocalFuncs[105](panel.ForwardScreenFbxMediaIndex, panel.ScreenObjectIndex, 0)
		_CScript.S09141530780898188106153502349857039842514632(panel.ForwardScreenFbxMediaIndex, panel.ScreenObjectIndex, 0, 0, panel.ForwardScreenTextureIndex)
		_FFILocalFuncs[103](panel.ForwardScreenFbxMediaIndex, panel.BorderObjectIndex, true, true)

		panel.HitFeedbackTime = nil
		local matrix = PanelRotationMatrix * this.Matrix
		matrix.T = this.Matrix.T + this.Matrix * panel.LocalPosition
		matrix.T.w = 1

		_EngineFuncs[286](panel.ScreenFbxMediaIndex, matrix * this.PanelScale)

		matrix.T = matrix.T + this.Matrix.K * this.ForwardPanelOffset

		_EngineFuncs[286](panel.ForwardScreenFbxMediaIndex, matrix * this.PanelScale)
		_CScript.S04680681243568705433678902349857039842(this.MotionID, this.PanelBoxShapeExtents * this.PanelScale, _FFILocalFuncs[151](panel.LocalPosition - Vector4(0, 0, this.PanelBoxShapeExtents.z * 0.5)))

		panel.ShapeIndex = _CScript.S05490240350825544126026302349857039842514(this.MotionID)
	end

	this.ReadyPanelLocalScale = this.ReadyPanelLocalScale or 1.7
	ReadyPanelBorderObjectIndex = _EngineFuncs[272](ReadyPanelMeshIndex, this.PanelBorderObjectName)
	ReadyPanelScreenObjectIndex = _EngineFuncs[272](ReadyPanelMeshIndex, this.PanelScreenObjectName)

	_CScript.S09141530780898188106153502349857039842514632(ReadyPanelMeshIndex, ReadyPanelScreenObjectIndex, 0, 0, ReadyPanelTextureIndex)
	_FFILocalFuncs[105](ReadyPanelMeshIndex, ReadyPanelScreenObjectIndex, 0)
	_FFILocalFuncs[103](ReadyPanelMeshIndex, ReadyPanelBorderObjectIndex, true, true)

	local matrix = PanelRotationMatrix * this.Matrix * this.ReadyPanelLocalScale
	matrix.T = this.Matrix.T + this.Matrix * Vector4(0, -15)
	matrix.T.w = 1

	_EngineFuncs[286](ReadyPanelMeshIndex, matrix)
	SetDisplayState(1)
	AddInput("Launch", LaunchMap)
	AddInput("Enable", Enable)
	AddInput("Disable", Disable)
	AddInput("Lock", OnDoorOpen)
	AddOutput("OnMapSelected")
	AddOutput("OnMapUnselected")
	AddOutput("OnSequenceDone")
	AddOutput("OnSequenceCancel")
	OnInputLinked("Enable", OnEnableInputLinked)
	OnInputLinked("Previous", OnButtonInputLinked)
	OnInputLinked("Next", OnButtonInputLinked)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](7, "UpdateRender")
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](245, "OnPlayerConnect")
	_EngineFuncs[377](268, "OnPlayerDisconnect")
	_EngineFuncs[377](280, "OnPlayerChangedTeam")
	_EngineFuncs[377](264, "OnLanguageChange")

	BackgroundIDX = _EngineFuncs[272](BackgroundScene, "Background")
	local params = {
		BackgroundSceneIDX = BackgroundScene,
		BackgroundObjectIDX = BackgroundIDX
	}

	ApplyHologramOn(params)

	local mat = this.Matrix:Clone()
	mat.T.z = mat.T.z - 30
	mat.T.y = mat.T.y + 0

	_EngineFuncs[286](BackgroundScene, mat)

	this.SceneMediaIndex = ReadyPanelMeshIndex

	_EngineFuncs[353](-1, 4, this.SceneMediaIndex)

	this.Object = 0

	_FFILocalFuncs[84](this.SceneMediaIndex, 4)
	OnLuaEnd(function ()
		_CScript.S0519022455702650213672750234985703984(this.MotionID)
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)

		if RootWidget then
			RootWidget.Destroy()
		end
	end)
end

function OnMapLoaded()
	if IsMapSelected then
		CallOutput("OnMapSelected")
	else
		CallOutput("OnMapUnselected")
	end
end

function OnEnableInputLinked(outputLua)
	if _EngineFuncs[357](outputLua, "this", "LUA") == "AI_LOBBY_MANAGER" then
		LobbyManagerLua = outputLua
	end
end

function OnButtonInputLinked(outputLua)
	local hideButtons = true

	if hideButtons then
		_EngineFuncs[356](outputLua, "Hide")
	end
end

function OnDoorOpen()
	SetIsDoorOpen(true)
end

function SetIsDoorOpen(doorOpen)
	IsDoorOpen = doorOpen
end

function OnDamage(damageInfos, isNet)
	if not IsDoorOpen and (not damageInfos.NbRebound or damageInfos.NbRebound == 0) then
		if not IsLocked and CurrentPageIndex and IsDisplayed and not IsPageSwitching() and EndOfVoteResolutionMapKey == nil and not IsVoteLocked then
			local hitPanel = nil

			if damageInfos.CurrentMotionShape then
				for _, panel in pairs(Panels) do
					if panel.ShapeIndex == damageInfos.CurrentMotionShape then
						hitPanel = panel

						break
					end
				end
			elseif damageInfos.ExplosionCenter then
				local localExplosionPosition = _FFILocalFuncs[158](this.Matrix) * damageInfos.ExplosionCenter

				if localExplosionPosition.x < 0 then
					if localExplosionPosition.y < 0 then
						hitPanel = Panels[3]
					else
						hitPanel = Panels[1]
					end
				elseif localExplosionPosition.y < 0 then
					hitPanel = Panels[4]
				else
					hitPanel = Panels[2]
				end

				damageInfos.CurrentMotionShape = hitPanel.ShapeIndex
			end

			if hitPanel and hitPanel.DisplayedMapKey then
				if not IsVoteLocked and _CScript.S06640856874094908125333102349857039842(this.NetID) then
					AddVoteMapKeyAtPlayerID(damageInfos.Owner, hitPanel.DisplayedMapKey)
				end

				if not isNet then
					_EngineFuncs[156](-1, this.NetID, "OnDamage", PrepareDamageForNet(damageInfos), true)

					hitPanel.HitFeedbackTime = 0
				end
			end
		elseif DisplayState == 9 then
			OnDamagePlayersTeams(damageInfos)

			if not isNet then
				_EngineFuncs[156](-1, this.NetID, "OnDamage", PrepareDamageForNet(damageInfos), true)
			end
		end
	end
end

function OnLanguageChange()
	LOC_CleanCache()

	IsReadyPanelTextureDirty = true
	AreMapsOnPanelsDirty = true

	OnLanguageChangePlayersTeams()
end

function Enable()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		SetIsEnabled(true)
		SetPlayersCount(GetConnectedPlayersCount(), _EngineFuncs[357](MAN_PLAYER_SLOT, "GetPlayersCount"), _CScript.S06610442268839753174928102349857039842())
	end
end

function Disable()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		SetPlayersCount(nil, nil, _CScript.S06610442268839753174928102349857039842())
		SetIsEnabled(false)
		SetIsDisplayed(false)
	end
end

function ZeroToNil(netProxyValue)
	return netProxyValue ~= 0 and netProxyValue or nil
end

function UpdateAI()
	LIB_Update()

	CurrentDT = _CScript.S0920048163272665575829650234985703984()

	if RootWidget then
		RootWidget.UpdateState(CurrentDT * 0.001)
		RootWidget.UpdateMatrix(this.Matrix)
	end

	UpdatePlayersTeams(CurrentDT * 0.001)
	UpdateMapToLaunch()
	UpdateDisplayState(CurrentDT)
	UpdateVoteLock(CurrentDT)
	UpdateMapsOnPanels()
	UpdateDisplayedPanels(CurrentDT)
	DisplayPromptMessages()
end

function OnReceiveData(ObjectID, SentTime)
	CanUseOtherMapPanel = NetProxy.CanUseOtherMapPanel
	IsTeamUpSession = NetProxy.IsTeamUpSession
	IsPrivateSession = NetProxy.IsPrivateSession
	IsBotMode = NetProxy.IsBotMode

	SetIsDoorOpen(NetProxy.IsDoorOpen)
	SetPlayersCount(ZeroToNil(NetProxy.CurrentPlayersCount), ZeroToNil(NetProxy.CurrentRealPlayersCount), ZeroToNil(NetProxy.CurrentPlayersCountTimestamp))
	SetShuffledMapsKeys(ZeroToNil(NetProxy.ShuffledMapsKeys), ZeroToNil(NetProxy.RematchMapsKey), ZeroToNil(NetProxy.UseOtherMapPanel), ZeroToNil(NetProxy.ShuffleVersion))
	SetCurrentPageIndex(ZeroToNil(NetProxy.SelectedPageIndex))
	SetCurrentMapKey(ZeroToNil(NetProxy.SelectedMapKey))
	SetVotesCount(ZeroToNil(NetProxy.VoteMapKeyBySlotID), ZeroToNil(NetProxy.VoteVersion))
	SetEndOfVoteTimestamp(ZeroToNil(NetProxy.EndOfVoteTimestamp))
	SetEndOfVoteResolution(ZeroToNil(NetProxy.EndOfVoteResolutionMapKey), ZeroToNil(NetProxy.EndOfVoteResolutionMapCandidates), ZeroToNil(NetProxy.EndOfVoteResolutionTimestamp))
	SetIsVoteLocked(NetProxy.IsVoteLocked)
	SetIsLocked(NetProxy.IsLocked)
	SetIsEnabled(NetProxy.IsEnabled)
	SetIsDisplayed(NetProxy.IsDisplayed)
	OnReceiveDataPlayersTeams(ObjectID, SentTime)
end

function OnSendData()
	NetProxy.CanUseOtherMapPanel = CanUseOtherMapPanel
	NetProxy.IsTeamUpSession = IsTeamUpSession
	NetProxy.IsPrivateSession = IsPrivateSession
	NetProxy.IsBotMode = IsBotMode
	NetProxy.IsDoorOpen = IsDoorOpen
	NetProxy.CurrentPlayersCount = CurrentPlayersCount or 0
	NetProxy.CurrentRealPlayersCount = CurrentRealPlayersCount or 0
	NetProxy.CurrentPlayersCountTimestamp = CurrentPlayersCountTimestamp or 0
	NetProxy.ShuffledMapsKeys = CurrentShuffledMapsKeys or 0
	NetProxy.UseOtherMapPanel = CurrentUseOtherMapPanel or 0
	NetProxy.RematchMapsKey = CurrentRematchMapsKey or 0
	NetProxy.ShuffleVersion = CurrentShuffleVersion or 0
	NetProxy.SelectedPageIndex = CurrentPageIndex or 0
	NetProxy.SelectedMapKey = CurrentMapKey or 0
	NetProxy.VoteMapKeyBySlotID = VoteMapKeyBySlotID or 0
	NetProxy.VoteVersion = VoteVersion or 0
	NetProxy.EndOfVoteTimestamp = EndOfVoteTimestamp or 0
	NetProxy.EndOfVoteResolutionMapKey = EndOfVoteResolutionMapKey or 0
	NetProxy.EndOfVoteResolutionMapCandidates = EndOfVoteResolutionMapCandidates or 0
	NetProxy.EndOfVoteResolutionTimestamp = EndOfVoteResolutionTimestamp or 0
	NetProxy.IsVoteLocked = IsVoteLocked
	NetProxy.IsLocked = IsLocked
	NetProxy.IsEnabled = IsEnabled
	NetProxy.IsDisplayed = IsDisplayed

	OnSendDataPlayersTeams(ObjectID, SentTime)
end

function GetMapKeyFromMapIndexAndGamemodeId(mapKey, gamemodeID)
	return bit.bor(mapKey, bit.lshift(gamemodeID, 16))
end

function GetMapIndexAndGamemodeIdFromMapKey(mapKey)
	return bit.band(mapKey, 65535), bit.rshift(mapKey, 16)
end

function GetGamemodeIdFromGamemodeName(gamemodeName)
	for k, v in pairs(GamemodeDescriptions) do
		if v.Name == gamemodeName then
			return k
		end
	end

	return 0
end

function ShuffleMaps(playersCount, realPlayersCount)
	playersCount = math.min(math.max(2, playersCount), 6)
	local remainingMapsIndex = {}
	local totalWeight = 0

	for k, v in ipairs(Maps) do
		if v.Weights then
			for gamemodeName, weightByPlayersCount in pairs(v.Weights) do
				local gamemodeId = GetGamemodeIdFromGamemodeName(gamemodeName)
				local gamemode = GamemodeDescriptions[gamemodeId]

				if not gamemode then
					_EngineFuncs[351]("Gamemode " .. gamemodeName .. " not found or not allowed!")
				elseif (not IsTeamUpSession or not gamemode.IsTeamForbidden) and (not IsBotMode or gamemode.AllowBots and not v.IsBotForbidden) then
					local weight = weightByPlayersCount[playersCount]

					if weight then
						table.insert(remainingMapsIndex, {
							MapIndex = k,
							GamemodeName = gamemodeName,
							GamemodeId = gamemodeId,
							FriendlyName = v.FriendlyName,
							Weight = weight,
							MapKey = GetMapKeyFromMapIndexAndGamemodeId(k, gamemodeId)
						})

						totalWeight = totalWeight + weight
					end
				end
			end
		end
	end

	local shuffledMapsIndex = {}
	local remainingTotalWeight = totalWeight
	local rematchMapKey = nil
	local rematchMapName, rematchGamemodeName = _EngineFuncs[357](MAN_GAME, "GetRematchMapName")

	if rematchMapName and rematchGamemodeName then
		for k, v in ipairs(remainingMapsIndex) do
			if v.FriendlyName == rematchMapName and v.GamemodeName == rematchGamemodeName then
				rematchMapKey = v.MapKey
				remainingTotalWeight = remainingTotalWeight - v.Weight

				table.insert(shuffledMapsIndex, {
					MapKey = rematchMapKey,
					MapIndex = v.MapIndex,
					GamemodeId = v.gamemodeId
				})
				table.remove(remainingMapsIndex, k)

				break
			end
		end
	end

	while #remainingMapsIndex > 0 do
		local dice = _CScript.S038008516405868987927969023498() * remainingTotalWeight
		local previousWeightSum = 0

		for k, v in ipairs(remainingMapsIndex) do
			if previousWeightSum <= dice and dice <= previousWeightSum + v.Weight then
				remainingTotalWeight = remainingTotalWeight - v.Weight

				table.insert(shuffledMapsIndex, {
					MapKey = v.MapKey,
					MapIndex = v.MapIndex,
					GamemodeId = v.gamemodeId
				})
				table.remove(remainingMapsIndex, k)

				break
			else
				previousWeightSum = previousWeightSum + v.Weight
			end
		end
	end

	local canUseOtherMapPanel = CanUseOtherMapPanel and #shuffledMapsIndex > 4
	local mapsCountByPage = canUseOtherMapPanel and 3 or 4
	local resultMapsIndex = {}

	for k, v in ipairs(shuffledMapsIndex) do
		local currPage = math.floor((k - 1) / mapsCountByPage)
		local isMapAlreadyInPage = false

		for i = currPage * mapsCountByPage + 1, k - 1 do
			if shuffledMapsIndex[i].MapIndex == v.MapIndex then
				isMapAlreadyInPage = true

				break
			end
		end

		if isMapAlreadyInPage then
			for i = (currPage + 1) * mapsCountByPage + 1, #shuffledMapsIndex do
				local isMapValid = true

				for j = currPage * mapsCountByPage + 1, k do
					if shuffledMapsIndex[i].MapIndex == shuffledMapsIndex[j].MapIndex then
						isMapValid = false

						break
					end
				end

				if isMapValid then
					shuffledMapsIndex[k] = shuffledMapsIndex[i]
					shuffledMapsIndex[i] = v
					v = shuffledMapsIndex[k]
				end
			end
		end

		table.insert(resultMapsIndex, v.MapKey)
	end

	local firstPageIndex = nil

	if #resultMapsIndex > 0 then
		firstPageIndex = 1
	end

	SetShuffledMapsKeys(resultMapsIndex, rematchMapKey, canUseOtherMapPanel, _CScript.S06610442268839753174928102349857039842())
	SetCurrentPageIndex(firstPageIndex)
	SetVotesCount(nil, nil)
	SetCurrentMapKey(nil)
end

function SetShuffledMapsKeys(shuffledMapsKeys, rematchMapKey, useOtherMapPanel, shuffleVersion)
	if shuffleVersion ~= CurrentShuffleVersion then
		CurrentShuffledMapsKeys = shuffledMapsKeys
		CurrentUseOtherMapPanel = useOtherMapPanel
		CurrentRematchMapsKey = rematchMapKey
		CurrentShuffleVersion = shuffleVersion
		CurrentMapsCountByPage = nil
		CurrentMapsPageCanLoop = nil

		if CurrentShuffledMapsKeys then
			if useOtherMapPanel then
				CurrentMapsCountByPage = 3
				CurrentMapsPageCanLoop = CurrentMapsCountByPage < #CurrentShuffledMapsKeys
			else
				CurrentMapsCountByPage = 4
				CurrentMapsPageCanLoop = false
			end
		end

		AreMapsOnPanelsDirty = true
	end
end

function SetCurrentPageIndex(pageIndex)
	if CurrentPageIndex ~= pageIndex then
		CurrentPageIndex = pageIndex
		AreMapsOnPanelsDirty = true

		if DisplayState == 6 then
			CurrentPageSwitchTime = 0
		else
			CurrentPageSwitchTime = nil
		end
	end
end

function SetCurrentMapKey(mapKey)
	if CurrentMapKey ~= mapKey then
		CurrentMapKey = mapKey
		IsCurrentSelectedPanelDirty = true

		if DisplayState == 6 then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Carousel_DoorOpen")
		end

		SetIsMapSelected(CurrentMapKey ~= nil and CurrentMapKey > 0 and IsEnabled)
	end
end

function SetIsLocked(isLocked)
	if IsLocked ~= isLocked then
		IsLocked = isLocked

		if IsLocked then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Carousel_MapFullScreen")

			if CurrentMapKey and CurrentMapKey > 0 then
				local mapIndex, gamemodeId = GetMapIndexAndGamemodeIdFromMapKey(CurrentMapKey)
				local mapToLaunch = Maps[mapIndex]
				local mapSoundName = "Play_Vo_Match_Map_" .. string.gsub(mapToLaunch.NameLocId, "WORLDNAME_", "")

				_EngineFuncs[349](mapSoundName)
				_CScript.S089911207579056319704596023498570(this.SndID, mapSoundName)
				_EngineFuncs[356](MAN_GAME, "SetNextGamemode", GamemodeDescriptions[gamemodeId].Name)

				LockedMapKey = CurrentMapKey
				LockedGameMode = GamemodeDescriptions[gamemodeId]
				LockedMapTeamRepartition = IsTeamUpSession and "ServerSide" or LockedGameMode.TeamRepartition
			end
		end
	end
end

function SetIsMapSelected(isMapSelected)
	if IsMapSelected ~= isMapSelected then
		IsMapSelected = isMapSelected

		if IsMapSelected then
			CallOutput("OnMapSelected")
		else
			CallOutput("OnMapUnselected")
		end
	end
end

function Reset()
	_EngineFuncs[349]("AI_MAPCAROUSEL Reset")

	CurrentPlayersCount = nil
	CurrentRealPlayersCount = nil
	CurrentPlayersCountTimestamp = nil
	CurrentVoteCountMax = nil
	ReadyPlayersEnterTimestamp = nil

	SetShuffledMapsKeys(nil, nil, nil, nil)
	SetCurrentPageIndex(nil)
	SetCurrentMapKey(nil)
	SetVotesCount(nil, nil)
	SetEndOfVoteTimestamp(nil)
	SetEndOfVoteResolution(nil, nil, nil)
	SetIsVoteLocked(false)
	SetIsLocked(false)
	SetIsDisplayed(false)
	SetIsSequenceDone(false)
	SetIsMapSelected(false)
	SetHighlightedMapKey(nil)
end

function SetPlayersCount(playersCount, realPlayersCount, timestamp)
	if playersCount ~= CurrentPlayersCount then
		_EngineFuncs[349]("AI_MAPCAROUSEL SetPlayersCount", playersCount, realPlayersCount, timestamp)
		Reset()

		CurrentPlayersCount = playersCount
		CurrentPlayersCountTimestamp = timestamp
		CurrentRealPlayersCount = realPlayersCount

		if realPlayersCount then
			CurrentVoteCountMax = 10

			if realPlayersCount <= 1 then
				CurrentVoteCountMax = 10
			elseif realPlayersCount == 2 then
				CurrentVoteCountMax = 20
			elseif realPlayersCount >= 5 then
				CurrentVoteCountMax = 31
			elseif realPlayersCount >= 3 then
				CurrentVoteCountMax = 21
			end

			ShuffleMaps(playersCount, realPlayersCount)
			SetEndOfVoteTimestamp(_CScript.S06610442268839753174928102349857039842() + 12000 + 250)
			SetEndOfVoteResolution(nil, nil, nil)
		end
	end
end

function SetIsEnabled(isEnabled)
	if IsEnabled ~= isEnabled then
		IsEnabled = isEnabled
	end
end

function SetIsDisplayed(isDisplayed)
	if IsDisplayed ~= isDisplayed then
		IsDisplayed = isDisplayed
	end
end

function SetEndOfVoteTimestamp(endOfVoteTimestamp)
	if EndOfVoteTimestamp ~= endOfVoteTimestamp then
		EndOfVoteTimestamp = endOfVoteTimestamp
		EndOfVoteCountdown = nil

		if endOfVoteTimestamp then
			EndOfVoteCountdown = math.max((endOfVoteTimestamp - _CScript.S06610442268839753174928102349857039842()) * 0.001, 0)
		end

		IsReadyPanelTextureDirty = true
	end
end

function SetEndOfVoteResolution(endOfVoteResolutionMapKey, endOfVoteResolutionMapCandidates, endOfVoteResolutionTimestamp)
	if EndOfVoteResolutionMapKey ~= endOfVoteResolutionMapKey or EndOfVoteResolutionTimestamp ~= endOfVoteResolutionTimestamp then
		EndOfVoteResolutionMapCandidates = endOfVoteResolutionMapCandidates
		EndOfVoteResolutionMapKey = endOfVoteResolutionMapKey
		EndOfVoteResolutionTimestamp = endOfVoteResolutionTimestamp
		EndOfVoteResolutionTickRepartition = nil

		if endOfVoteResolutionMapKey then
			EndOfVoteResolutionTickRepartition = {}
			local lastIndexInCandidates = nil

			for k, v in ipairs(endOfVoteResolutionMapCandidates) do
				if v == endOfVoteResolutionMapKey then
					lastIndexInCandidates = k

					break
				end
			end

			local mapKeyOrder = {}
			local prevMapKeyInCandidates = lastIndexInCandidates

			for i = 1, 14 do
				table.insert(mapKeyOrder, endOfVoteResolutionMapCandidates[prevMapKeyInCandidates])

				prevMapKeyInCandidates = prevMapKeyInCandidates - 1

				if prevMapKeyInCandidates < 1 then
					prevMapKeyInCandidates = #endOfVoteResolutionMapCandidates
				end
			end

			local curveSampleSize = 0.07692307692307693
			local curveSampleCursor = 0

			for i = 1, 14 do
				if curveSampleCursor >= 1 then
					table.insert(EndOfVoteResolutionTickRepartition, {
						endOfVoteResolutionTimestamp,
						endOfVoteResolutionMapKey,
						curveSampleCursor
					})
				else
					local durationFactor = Curve2D_Clamped(curveSampleCursor, {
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
							0.315
						},
						{
							0.774,
							0.401,
							0.963
						},
						{
							1,
							1,
							3.999
						}
					})
					local tickTimestamp = endOfVoteResolutionTimestamp - 3000 + 3000 * durationFactor
					local mapKey = mapKeyOrder[14 - (i - 1)]

					table.insert(EndOfVoteResolutionTickRepartition, {
						tickTimestamp,
						mapKey,
						curveSampleCursor
					})
				end

				curveSampleCursor = curveSampleCursor + curveSampleSize
			end

			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Carousel_RandomStart")
		end
	end
end

function SetIsVoteLocked(isVoteLocked)
	if IsVoteLocked ~= isVoteLocked then
		IsVoteLocked = isVoteLocked

		if IsVoteLocked then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Carousel_MapFullScreen")

			IsVoteLockedTime = 0
		end
	end
end

function SetVotesCount(voteMapKeyBySlotID, voteVersion)
	if voteVersion ~= VoteVersion then
		VoteMapKeyBySlotID = voteMapKeyBySlotID
		VoteVersion = voteVersion
		VotesCountByMapKey = nil

		if VoteMapKeyBySlotID then
			VotesCountByMapKey = {}

			for _, itMapKeyList in pairs(VoteMapKeyBySlotID) do
				for _, itMapKey in pairs(itMapKeyList) do
					if not VotesCountByMapKey[itMapKey] then
						VotesCountByMapKey[itMapKey] = 0
					end

					VotesCountByMapKey[itMapKey] = VotesCountByMapKey[itMapKey] + 1
				end
			end
		end

		for _, panel in ipairs(Panels) do
			local newVotesCount = nil

			if panel.DisplayedMapKey then
				newVotesCount = VotesCountByMapKey and VotesCountByMapKey[panel.DisplayedMapKey] or 0
			end

			if newVotesCount ~= panel.VotesCount then
				if not panel.VotesCount or panel.VotesCount < newVotesCount then
					panel.VotesCountChangeTime = 0
				end

				panel.VotesCount = newVotesCount
				panel.IsForwardScreenMapTextureDirty = true
			end
		end
	end
end

function AddVoteMapKeyAtPlayerID(playerID, mapKey)
	local slotID = PID_GetPlayerSlot(playerID)

	if not slotID then
		return
	end

	if not VoteMapKeyBySlotID then
		VoteMapKeyBySlotID = {}
	end

	if not VoteMapKeyBySlotID[slotID] then
		VoteMapKeyBySlotID[slotID] = {}
	end

	local isVoteChanged = #VoteMapKeyBySlotID[slotID] < 10

	if not isVoteChanged then
		for _, v in pairs(VoteMapKeyBySlotID[slotID]) do
			if v ~= mapKey then
				isVoteChanged = true

				break
			end
		end
	end

	if isVoteChanged then
		if #VoteMapKeyBySlotID[slotID] >= 10 then
			local indexToRemove = 1

			for k, v in ipairs(VoteMapKeyBySlotID[slotID]) do
				if v ~= mapKey then
					indexToRemove = k

					break
				end
			end

			table.remove(VoteMapKeyBySlotID[slotID], indexToRemove)
		end

		if #VoteMapKeyBySlotID[slotID] < 10 then
			table.insert(VoteMapKeyBySlotID[slotID], mapKey)
		end

		VotesCountByMapKey = {}

		for _, itMapKeyList in pairs(VoteMapKeyBySlotID) do
			for _, itMapKey in pairs(itMapKeyList) do
				if not VotesCountByMapKey[itMapKey] then
					VotesCountByMapKey[itMapKey] = 0
				end

				VotesCountByMapKey[itMapKey] = VotesCountByMapKey[itMapKey] + 1
			end
		end

		VoteVersion = _CScript.S06610442268839753174928102349857039842()

		for _, panel in ipairs(Panels) do
			local newVotesCount = nil

			if panel.DisplayedMapKey then
				newVotesCount = VotesCountByMapKey and VotesCountByMapKey[panel.DisplayedMapKey] or 0
			end

			if newVotesCount ~= panel.VotesCount then
				if not panel.VotesCount or panel.VotesCount < newVotesCount then
					panel.VotesCountChangeTime = 0
				end

				panel.VotesCount = newVotesCount
				panel.IsForwardScreenMapTextureDirty = true

				if panel.VotesCount and CurrentVoteCountMax <= panel.VotesCount then
					LockVote(panel.DisplayedMapKey)
				end
			end
		end
	end
end

function IsPageSwitching()
	return CurrentPageSwitchTime and CurrentPageSwitchTime <= 500
end

function UpdateMapsOnPanels()
	if IsPageSwitching() and CurrentPageSwitchTime <= 250 or DisplayState == 11 then
		return
	end

	if AreMapsOnPanelsDirty then
		for index, panel in ipairs(Panels) do
			panel.DisplayedMapKey = nil
			panel.DisplayedMapIndex = nil
			panel.DisplayedGamemodeId = nil
			panel.HitFeedbackTime = nil
			panel.MapTextureIndex = EmptyPanelTextureIndex
			panel.IsScreenMapTextureDirty = true
			panel.IsForwardScreenMapTextureDirty = true
			panel.VotesCount = nil
			panel.VotesCountChangeTime = nil
			panel.VotesCountGaugeCursor = nil
			panel.LockingCursor = nil
		end

		if CurrentPageIndex ~= nil and CurrentShuffledMapsKeys ~= nil and #CurrentShuffledMapsKeys > 0 then
			local pageIndexFromZero = CurrentPageIndex - 1
			local pagesCount = math.floor((#CurrentShuffledMapsKeys - 1) / CurrentMapsCountByPage) + 1

			if CurrentMapsPageCanLoop or pageIndexFromZero >= 0 and pageIndexFromZero < pagesCount then
				local firstShuffledMapKeyFromZero = pageIndexFromZero * CurrentMapsCountByPage

				if CurrentMapsPageCanLoop then
					firstShuffledMapKeyFromZero = math.fmod(firstShuffledMapKeyFromZero, #CurrentShuffledMapsKeys)

					if firstShuffledMapKeyFromZero < 0 then
						firstShuffledMapKeyFromZero = firstShuffledMapKeyFromZero + #CurrentShuffledMapsKeys
					end
				end

				local panelIndex = 1
				local shuffleMapKey = firstShuffledMapKeyFromZero + 1

				while panelIndex <= CurrentMapsCountByPage do
					local panel = Panels[panelIndex]
					local mapKey = CurrentShuffledMapsKeys[shuffleMapKey]
					local mapIndex, gamemodeId = GetMapIndexAndGamemodeIdFromMapKey(mapKey)
					panel.DisplayedMapKey = mapKey
					panel.DisplayedMapIndex = mapIndex
					panel.DisplayedGamemodeId = gamemodeId
					panel.MapTextureIndex = Maps[mapIndex].TextureIndex
					panel.IsScreenMapTextureDirty = true
					panel.IsForwardScreenMapTextureDirty = true
					panel.VotesCount = VotesCountByMapKey and VotesCountByMapKey[mapKey] or 0
					panelIndex = panelIndex + 1
					shuffleMapKey = shuffleMapKey + 1

					if shuffleMapKey > #CurrentShuffledMapsKeys then
						if CurrentMapsPageCanLoop then
							shuffleMapKey = 1
						else
							break
						end
					end
				end

				if CurrentUseOtherMapPanel and CurrentMapsPageCanLoop then
					local panel = Panels[4]
					panel.DisplayedMapKey = -1
					panel.MapTextureIndex = OtherMapPanelBackgroundTextureIndex
					panel.IsScreenMapTextureDirty = true
					panel.IsForwardScreenMapTextureDirty = true
					panel.VotesCount = VotesCountByMapKey and VotesCountByMapKey[-1] or 0
				end
			end
		end
	end

	if AreMapsOnPanelsDirty or IsCurrentSelectedPanelDirty then
		for _, panel in ipairs(Panels) do
			if CurrentMapKey and panel.DisplayedMapKey == CurrentMapKey then
				_FFILocalFuncs[103](panel.ScreenFbxMediaIndex, panel.BorderObjectIndex, false, true)
			else
				_FFILocalFuncs[103](panel.ScreenFbxMediaIndex, panel.BorderObjectIndex, true, true)
			end
		end
	end

	AreMapsOnPanelsDirty = false
	IsCurrentSelectedPanelDirty = false
end

function UpdateDisplayedPanels(dt)
	local isInReadyDisplayState = DisplayState == 1 or DisplayState == 2 or DisplayState == 3 or DisplayState == 4
	local isInMapDisplayState = DisplayState == 5 or DisplayState == 6 or DisplayState == 7 or DisplayState == 8 or DisplayState == 9 or DisplayState == 10 or DisplayState == 11
	local isInTeamDisplayState = MapsAndTeamTime or DisplayState == 10

	AddFBXToScene_Pre_UI_Transparency(ReadyPanelMeshIndex, 1.5)

	if isInMapDisplayState then
		local displayScale = EaseOutCubic(MapDisplayCursor, 0.01, 0.99, 1)
		local switchScale = nil

		if IsPageSwitching() then
			local newPageSwitchTime = CurrentPageSwitchTime + dt

			if newPageSwitchTime <= 250 then
				switchScale = EaseInCubic(newPageSwitchTime, 1, -0.99, 250)
			else
				if CurrentPageSwitchTime <= 250 then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Carousel_Appear")
				end

				switchScale = EaseOutCubic(newPageSwitchTime - 250, 0.01, 0.99, 250)
			end

			if CurrentPageSwitchTime > 500 then
				CurrentPageSwitchTime = nil
			else
				CurrentPageSwitchTime = newPageSwitchTime
			end
		end

		for _, panel in ipairs(Panels) do
			local forwardPanelOffset = Vector4(0, 0, this.ForwardPanelOffset)
			local brightness = 3
			local contrast = 0.5
			local alpha = 1
			local localScale = displayScale
			local localPosition = panel.LocalPosition

			if LockingCursor then
				if panel.DisplayedMapKey == CurrentMapKey then
					localScale = LockingCursor * 2
					localPosition = panel.LocalPosition * (1 - LockingCursor)
					forwardPanelOffset.y = -110 * LockingCursor
					forwardPanelOffset.z = this.ForwardPanelOffset * (1 - LockingCursor)
					panel.LockingCursor = LockingCursor

					if DisplayState == 7 or DisplayState == 8 or DisplayState == 9 then
						panel.IsForwardScreenMapTextureDirty = true
					end
				else
					localScale = math.max(1 - LockingCursor, 0.01)
					localPosition = panel.LocalPosition + panel.LocalPosition * LockingCursor
					forwardPanelOffset.z = this.ForwardPanelOffset * (1 - LockingCursor)
				end
			end

			if panel.VotesCountChangeTime then
				if panel.VotesCountChangeTime <= 250 then
					panel.IsForwardScreenMapTextureDirty = true
				end

				panel.VotesCountChangeTime = panel.VotesCountChangeTime + dt
			end

			if panel.HitFeedbackTime then
				panel.HitFeedbackTime = panel.HitFeedbackTime + dt
				local cursor = math.min(panel.HitFeedbackTime / 200, 1)
				brightness = 3 + (1 - cursor) * 5
				contrast = 0.7
				forwardPanelOffset.z = forwardPanelOffset.z * EaseOutBack(cursor, 0, 1, 1, 3)

				if panel.HitFeedbackTime >= 200 then
					panel.HitFeedbackTime = nil
				end
			elseif LockingCursor and LockingCursor >= 1 then
				local targetBrightness = 0.25

				if MapsLockedEnterTimestamp and _CScript.S09231836102136961342571202349857039() - MapsLockedEnterTimestamp > 250 then
					local wait = 750
					local time = _CScript.S09231836102136961342571202349857039() - MapsLockedEnterTimestamp - 250

					if wait < time then
						local cursor = (time - wait) / (1000 - wait)
						brightness = brightness * EaseOutCubic(cursor, 1, targetBrightness - 1, 1)
					end
				else
					brightness = brightness * targetBrightness
				end
			elseif EndOfVoteResolutionMapCandidates then
				local isMapCandidate = false

				for _, v in pairs(EndOfVoteResolutionMapCandidates) do
					if panel.DisplayedMapKey == v then
						isMapCandidate = true

						break
					end
				end

				if isMapCandidate then
					brightness = 3
				else
					brightness = 0.30000000000000004
					alpha = 0.1
				end
			else
				brightness = 3
			end

			if localScale then
				local matrix = PanelRotationMatrix * this.Matrix * localScale
				matrix.T = this.Matrix.T + this.Matrix * localPosition
				matrix.T.w = 1

				_EngineFuncs[286](panel.ScreenFbxMediaIndex, matrix * this.PanelScale)

				if localForwardPosition then
					matrix.T = matrix.T + this.Matrix * localForwardPosition
				end

				matrix.T = matrix.T + this.Matrix * forwardPanelOffset

				_EngineFuncs[286](panel.ForwardScreenFbxMediaIndex, matrix * this.PanelScale)
			end

			if switchScale and panel.DisplayedMapKey ~= -1 then
				local matrix = PanelRotationMatrix * this.Matrix * switchScale
				matrix.T = this.Matrix.T + this.Matrix * localPosition
				matrix.T.w = 1

				_EngineFuncs[286](panel.ScreenFbxMediaIndex, matrix * this.PanelScale)

				matrix.T = matrix.T + this.Matrix * forwardPanelOffset

				_EngineFuncs[286](panel.ForwardScreenFbxMediaIndex, matrix * this.PanelScale)
			end

			AddFBXToScene_Pre_UI_Transparency(panel.ScreenFbxMediaIndex, brightness * 0.5, contrast)
			AddFBXToScene_UI_Transparency(panel.ForwardScreenFbxMediaIndex, alpha, Vector4(), true, 1.5)
		end
	end

	RenderHologram(BackgroundScene, nil, 3, 0, 0.5)
end

function LaunchMap(net)
	_EngineFuncs[347]("AI_MAPCAROUSEL", "LaunchMap", net, _CScript.S06640856874094908125333102349857039842(this.NetID))

	if not IsEnabled then
		_EngineFuncs[351]("[GPP] We are trying to launch a map from a disabled carousel.")

		return
	end

	if not LockedMapKey or LockedMapKey <= 0 then
		_EngineFuncs[351]("[GPP] We are trying to launch an invalid map, that should not be possible.")

		return
	end

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		NetProxy.Launch = _CScript.S06610442268839753174928102349857039842() + 1000
	else
		_EngineFuncs[156](_CScript.S064917547925152843603234023498570398425(this.NetID), this.NetID, "LaunchMap", true)
	end

	if not net then
		local mapIndex, gamemodeId = GetMapIndexAndGamemodeIdFromMapKey(LockedMapKey)
		local mapToLaunch = Maps[mapIndex]
		local lockedMapName = mapToLaunch.NameLocId
		local lockedMapTexture = mapToLaunch.DisplayTexture
		local gamemodeName = GamemodeDescriptions[gamemodeId].Name

		_EngineFuncs[356](MAN_NET, "BroadcastTrigger", 270, gamemodeName, lockedMapName, lockedMapTexture)
	end
end

function LockMap()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		if not CurrentMapKey or CurrentMapKey <= 0 then
			_EngineFuncs[351]("[GPP] We are trying to lock an invalid map, that should not be possible.")

			return
		end

		SetIsLocked(true)
	end
end

function LockVote(mapKey)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		if mapKey then
			SetCurrentMapKey(mapKey)
		else
			local winnerMapKey, winnerMapScore = nil

			for _, panel in ipairs(Panels) do
				local mapScore = VotesCountByMapKey and VotesCountByMapKey[panel.DisplayedMapKey] or 0

				if not winnerMapScore or winnerMapScore < mapScore then
					winnerMapKey = panel.DisplayedMapKey
					winnerMapScore = mapScore
				end
			end

			local mapKeyCandidates = {}

			for k, panel in ipairs(Panels) do
				local mapScore = VotesCountByMapKey and VotesCountByMapKey[panel.DisplayedMapKey] or 0

				if mapScore == winnerMapScore and panel.DisplayedMapKey and panel.DisplayedMapKey > 0 then
					table.insert(mapKeyCandidates, panel.DisplayedMapKey)
				end
			end

			if #mapKeyCandidates <= 1 then
				SetCurrentMapKey(winnerMapKey)
			else
				winnerMapKey = mapKeyCandidates[_CScript.S037914944699461331861121023498570(#mapKeyCandidates)]

				SetEndOfVoteResolution(winnerMapKey, mapKeyCandidates, _CScript.S06610442268839753174928102349857039842() + 3000)
			end
		end

		SetIsVoteLocked(true)
	end
end

function OtherMap()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		SetCurrentPageIndex(CurrentPageIndex + 1)
		SetCurrentMapKey(nil)
		SetVotesCount(nil, nil)
		SetEndOfVoteTimestamp(_CScript.S06610442268839753174928102349857039842() + 12000 + 250)
		SetIsVoteLocked(false)
	end
end

function UpdateVoteLock(dt)
	if IsEnabled then
		if IsVoteLocked then
			if not IsLocked then
				if not CurrentMapKey and EndOfVoteResolutionTickRepartition then
					if #EndOfVoteResolutionTickRepartition > 0 then
						if EndOfVoteResolutionTickRepartition[1][1] < _CScript.S06610442268839753174928102349857039842() then
							SetHighlightedMapKey(EndOfVoteResolutionTickRepartition[1][2])
							_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Carousel_RandomSelection")
							table.remove(EndOfVoteResolutionTickRepartition, 1)
						end
					elseif EndOfVoteResolutionTimestamp <= _CScript.S06610442268839753174928102349857039842() then
						SetCurrentMapKey(EndOfVoteResolutionMapKey)
					end
				else
					IsVoteLockedTime = IsVoteLockedTime + dt

					if IsVoteLockedTime < 1000 then
						-- Nothing
					elseif CurrentMapKey == -1 then
						OtherMap()
					else
						LockMap()
					end
				end
			end
		elseif EndOfVoteTimestamp and EndOfVoteCountdown then
			local newCountdown = math.max((EndOfVoteTimestamp - _CScript.S06610442268839753174928102349857039842()) * 0.001, 0)
			IsReadyPanelTextureDirty = true
			EndOfVoteCountdown = newCountdown

			if EndOfVoteCountdown <= 0 then
				LockVote()
			end
		end
	end
end

function UpdateMapToLaunch()
	if NetProxy.Launch ~= nil and NetProxy.Launch <= _CScript.S06610442268839753174928102349857039842() then
		local mapIndex, gamemodeId = GetMapIndexAndGamemodeIdFromMapKey(NetProxy.SelectedMapKey)
		local mapToLaunch = Maps[mapIndex]
		local gamemodeDescription = GamemodeDescriptions[gamemodeId]

		if mapToLaunch ~= nil and LastLunch ~= NetProxy.Launch then
			_EngineFuncs[356](MAN_GAME, "SetRematchMapName", mapToLaunch.FriendlyName, gamemodeDescription.Name)

			local mapName = mapToLaunch.MapName

			_EngineFuncs[359](WORLDAI, "WORLD_AI_ChangeWorld", mapName)

			LastLunch = NetProxy.Launch
		else
			_EngineFuncs[349]("AI_CAROUSEL UpdateMapToLaunch", mapToLaunch, LastLunch, NetProxy.Launch)
		end
	end
end

function SetHighlightedMapKey(mapKey)
	if mapKey ~= HighlightedMapKey then
		for _, panel in ipairs(Panels) do
			if HighlightedMapKey and panel.DisplayedMapKey == mapKey then
				_FFILocalFuncs[103](panel.ScreenFbxMediaIndex, panel.BorderObjectIndex, false, true)
			else
				_FFILocalFuncs[103](panel.ScreenFbxMediaIndex, panel.BorderObjectIndex, true, true)
			end
		end

		HighlightedMapKey = mapKey
	end
end

function ShowTeamDialogBox()
	local teamID = not _CScript.S06701413753424859944311602349857039() and GetPlayerTeam(PID_GetRealLocalPlayerID()) or nil

	if teamID then
		local localTeam = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", teamID)
		local textColor = "##C" .. tostring(math.floor(10 * localTeam.HUDColor.x)) .. tostring(math.floor(10 * localTeam.HUDColor.y)) .. tostring(math.floor(10 * localTeam.HUDColor.z))
		local text = LOC("LOBBY_YouAreTeamColor")
		text = string.gsub(text, "#AllyTeam", textColor .. LOC(localTeam.TeamName) .. "##CC ")

		CreatePromptMessageStr(text, 14, 2000, nil, nil, true)
	end
end

function CoordToPanelScreenFromAbsolute(vector, isSquareBasedOnWidth)
	local vectorRet = vector:Clone()
	local invTextureSize = Vector2(PanelScreenTextureSize.x ~= 0 and 1 / PanelScreenTextureSize.x or 999999999, PanelScreenTextureSize.y ~= 0 and 1 / PanelScreenTextureSize.y or 999999999)

	if isSquareBasedOnWidth then
		vectorRet.x = vector.x * invTextureSize.x
		vectorRet.y = (vector.y - (PanelScreenTextureSize.y - PanelScreenTextureSize.x) * 0.5) * invTextureSize.x
		vectorRet.z = vector.z * invTextureSize.x
		vectorRet.w = (vector.w - (PanelScreenTextureSize.y - PanelScreenTextureSize.x) * 0.5) * invTextureSize.x
	else
		vectorRet.x = vector.x * invTextureSize.x
		vectorRet.y = vector.y * invTextureSize.y
		vectorRet.z = vector.z * invTextureSize.x
		vectorRet.w = vector.w * invTextureSize.y
	end

	return vectorRet
end

function CoordToPanelScreen(vector, isSquareBasedOnWidth)
	local vectorRet = vector:Clone()

	if isSquareBasedOnWidth then
		vectorRet.x = vector.x * PanelScreenTextureSize.x
		vectorRet.y = vector.y * PanelScreenTextureSize.x + (PanelScreenTextureSize.y - PanelScreenTextureSize.x) * 0.5
		vectorRet.z = vector.z * PanelScreenTextureSize.x
		vectorRet.w = vector.w * PanelScreenTextureSize.x + (PanelScreenTextureSize.y - PanelScreenTextureSize.x) * 0.5
	else
		vectorRet.x = vector.x * PanelScreenTextureSize.x
		vectorRet.y = vector.y * PanelScreenTextureSize.y
		vectorRet.z = vector.z * PanelScreenTextureSize.x
		vectorRet.w = vector.w * PanelScreenTextureSize.y
	end

	return vectorRet
end

ImageShader = _EngineFuncs[292]([[
	float4 result = FETCHCLAMP_B(tx0, TexCoord);
	result *= vector0.rgba;
	RETURN(result);
]])
DefaultFontShader = _EngineFuncs[292]([[
		float4 ReturnColor = FETCH_B(tx0,TexCoord);
		
		ReturnColor.a = vector0.a * ReturnColor.r;
		ReturnColor.rgb = vector0.bgr * ReturnColor.r;

        RETURN(ReturnColor);
		]])
OutlinedFontShader = _EngineFuncs[292]([[
	#define OUTLINE_SIZE vector1.x
	#define OUTLINE_SIZE_INV vector1.y

	float4 ReturnColor = FETCH_B(tx0,TexCoord);
	float DistanceToBorderPixels = ReturnColor.g;

	float BorderFactor = clamp((OUTLINE_SIZE - DistanceToBorderPixels) * OUTLINE_SIZE_INV, 0, 1);
	BorderFactor = pow(BorderFactor, 0.5);

	ReturnColor.rgb = vector2.bgr * BorderFactor;
	ReturnColor.a = vector2.a * BorderFactor;

	RETURN(ReturnColor);
]])
FontShader = _EngineFuncs[292]([[
	float4 sample = FETCH_B(tx0,TexCoord);
	float4 ReturnColor = sample.w * vector0.bgra;

    RETURN(ReturnColor);
]])

function RenderTextOutlined(coords, color, text, alignment, scale, outlineColor, outlineSize)
	outlineSize = outlineSize or 25
	outlineColor = outlineColor or Vector4(0, 0, 0, 1)
	alignment = alignment or 3
	scale = scale or 1

	_CScript.S018708812555776940187910023498570398(scale, scale)

	if text and scale > 0 then
		if alignment == 3 then
			if outlineColor and outlineSize and outlineSize > 0 then
				_CScript.S089301670716120038480552023498570398(1, Vector4(outlineSize * scale, 1 / (outlineSize * scale)))
				_CScript.S089301670716120038480552023498570398(2, outlineColor)
				_FFILocalFuncs[188](coords, outlineColor, text, OutlinedFontShader)
			end

			_FFILocalFuncs[188](coords, color, text, DefaultFontShader)
		elseif alignment == 1 then
			if outlineColor and outlineSize and outlineSize > 0 then
				_CScript.S089301670716120038480552023498570398(1, Vector4(outlineSize * scale, 1 / (outlineSize * scale)))
				_CScript.S089301670716120038480552023498570398(2, outlineColor)
				_FFILocalFuncs[186](coords, outlineColor, text, OutlinedFontShader)
			end

			_FFILocalFuncs[186](coords, color, text, DefaultFontShader)
		elseif alignment == 0 then
			if outlineColor and outlineSize and outlineSize > 0 then
				_CScript.S089301670716120038480552023498570398(1, Vector4(outlineSize * scale, 1 / (outlineSize * scale)))
				_CScript.S089301670716120038480552023498570398(2, outlineColor)
				_FFILocalFuncs[191](coords, outlineColor, text, OutlinedFontShader)
			end

			_FFILocalFuncs[191](coords, color, text, DefaultFontShader)
		elseif alignment == 2 then
			if outlineColor and outlineSize and outlineSize > 0 then
				_CScript.S089301670716120038480552023498570398(1, Vector4(outlineSize * scale, 1 / (outlineSize * scale)))
				_CScript.S089301670716120038480552023498570398(2, outlineColor)
				_FFILocalFuncs[190](coords, outlineColor, text, OutlinedFontShader)
			end

			_FFILocalFuncs[190](coords, color, text, DefaultFontShader)
		end
	end

	_CScript.S018708812555776940187910023498570398(1, 1)
end

local CircleGaugeShader = _EngineFuncs[292]([[
	#define PI2 6.2832
	#define PI 3.14159
	#define RADIUS_MIN vector1.y * 0.5
	#define RADIUS_MAX vector1.z * 0.5
	#define RADIUS (RADIUS_MAX + RADIUS_MIN) * 0.5
	#define HALF_BORDER (RADIUS_MAX - RADIUS)
	#define ANTIALIAS 0.01
	#define COLOR_MAIN vector0
	#define COLOR_BACKGROUND vector2
	#define RATIO vector1.x

	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	float radius = length(centeredCoord);
	float angle = atan2(centeredCoord.x, centeredCoord.y);
	angle += ( angle < 0 ) ? PI2 : 0;
	
	float distFromRadius = radius - RADIUS;
	float antiAliasFactor = distFromRadius < 0.0 ? 1.0 - saturate( (distFromRadius + HALF_BORDER) / -ANTIALIAS) : 1.0 - saturate( (distFromRadius - HALF_BORDER) / ANTIALIAS);

	float angleMax = RATIO * PI2;
	float4 R = (angle < angleMax ? COLOR_MAIN : COLOR_BACKGROUND ) * antiAliasFactor;

	RETURN(R);

]])
local LineGaugeShader = _EngineFuncs[292]([[
	#define COLOR_MAIN vector0
	#define COLOR_BACKGROUND vector2
	#define HALF_WIDTH vector1.y * 0.5
	#define HALF_THICKNESS vector1.z * 0.5
	#define RATIO vector1.x

	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	float coordRatio = (centeredCoord.x + HALF_WIDTH) / (HALF_WIDTH * 2.0);

	float4 R = (coordRatio < RATIO ? COLOR_MAIN : COLOR_BACKGROUND );
	R = coordRatio>=0 && coordRatio<=1 ? R : float4(0, 0, 0, 0);
	R = abs(centeredCoord.y) < HALF_THICKNESS ? R : float4(0, 0, 0, 0);

	RETURN(R);
]])

local function PreloadStrings()
	local backupFont = _CScript.S017905355350214736570639023498570398425146()

	_FFILocalFuncs[16](ScreenMapFontMediaIndex)
	_CScript.S019505629981053456114327023498570398425146("0123456789")
	_CScript.S019505629981053456114327023498570398425146(LOC("LOBBY_VoteCountdown"))
	_CScript.S019505629981053456114327023498570398425146(LOC("LOBBY_Rematch"))
	_CScript.S019505629981053456114327023498570398425146(LOC("LOBBY_Votes"))
	_CScript.S019505629981053456114327023498570398425146(LOC("LOBBY_ComingSoon"))

	for _, v in ipairs(Maps) do
		local text = v.NameLocId and LOC(v.NameLocId) or v.MapName

		_CScript.S019505629981053456114327023498570398425146(text)
	end

	_FFILocalFuncs[16](backupFont)
end

function DLogOut(...)
	return
end

function UpdateRender()
	if not IsFirstRenderDone then
		FirstRender()

		IsFirstRenderDone = true
	end

	WIDGET_UpdateWidgetsToRender()
	_CScript.S07370095462542705278295602349857("MapCarousel:TitlePanel")

	if IsReadyPanelTextureDirty then
		DLogOut("ReadyPanel")

		local isInReadyDisplayState = DisplayState == 1 or DisplayState == 2 or DisplayState == 3 or DisplayState == 4
		local isInMapDisplayState = DisplayState == 5 or DisplayState == 6 or DisplayState == 7 or DisplayState == 8 or DisplayState == 9 or DisplayState == 10 or DisplayState == 11
		local backupFont = _CScript.S017905355350214736570639023498570398425146()

		_FFILocalFuncs[178](ReadyPanelTextureIndex)
		_FFILocalFuncs[200](true, true, _FFILocalFuncs[203]() * 0)
		_FFILocalFuncs[195]()
		_CScript.S020404203148888902198902023498570398425146325()

		local alpha = 1

		if DisplayState == 1 then
			alpha = ReadyDisplayCursor
		elseif DisplayState == 11 then
			alpha = MapDisplayCursor
		end

		if not IsEnabled then
			_FFILocalFuncs[16](ScreenMapFontMediaIndex)

			local coords = CoordToPanelScreen(Vector4(0.5, 0.3), true)

			RenderTextOutlined(coords:Clone(), Vector4(1, 1, 1, 1) * alpha, LOC("LOBBY_WaitingForMorePLayers"), nil, 0.3)
		end

		if isInMapDisplayState and EndOfVoteCountdown then
			local bottomCursor = LockingCursor and 1 - LockingCursor or MapDisplayCursor
			local center = Vector2(0.5, 0.31)
			local halfSize = Vector2(0.5, 0.5)
			local width = 0.78
			local thickness = 0.004

			_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1) * bottomCursor)
			_CScript.S089301670716120038480552023498570398(2, Vector4(1, 1, 1, 1) * 0.4 * bottomCursor)
			_CScript.S089301670716120038480552023498570398(1, Vector4(EndOfVoteCountdown * 1000 / 12000, width, thickness))
			_CScript.S0891183274272391766701500234985703984(0, PanelGaugeTextureIndex)
			_CScript.S01181055763692645060762502349857(CoordToPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), LineGaugeShader)
			_FFILocalFuncs[16](ScreenMapFontMediaIndex)

			local text = LOC("LOBBY_ShortVoteCountdown")
			local endOfVoteCountdown = math.min(math.ceil(EndOfVoteCountdown), 12)

			if bottomCursor >= 1 then
				text = string.gsub(text, "#X", "##S130" .. Font_ColorToTagString(Vector4(1, 1, 0, 1)) .. endOfVoteCountdown .. "##CC##SS")

				RenderTextOutlined(CoordToPanelScreen(Vector4(center.x, center.y - 0.015), true), Vector4(1, 1, 1, 1), text, nil, 0.2)
			else
				text = string.gsub(text, "#X", "##S130" .. endOfVoteCountdown .. "##SS")

				RenderTextOutlined(CoordToPanelScreen(Vector4(center.x, center.y - 0.015), true), Vector4(1, 1, 1, 1) * bottomCursor, text, nil, 0.2)
			end
		end

		_CScript.S02071769971596940578820602349857039842514()
		_FFILocalFuncs[178]()
		_FFILocalFuncs[16](backupFont)

		if _CScript.S0422116440983058901552820234985703984251463252() then
			IsReadyPanelTextureDirty = nil
		end
	end

	_CScript.S0739085425373811416208320234985()

	for k, panel in ipairs(Panels) do
		_CScript.S07370095462542705278295602349857("MapCarousel:MapBackgroundPanel")

		if panel.IsScreenMapTextureDirty then
			DLogOut("ScreenMapBackground", k)

			panel.IsScreenMapTextureDirty = nil

			_FFILocalFuncs[178](panel.ScreenTextureIndex)
			_FFILocalFuncs[200](true, true, Vector4())
			_FFILocalFuncs[195]()
			_CScript.S020404203148888902198902023498570398425146325()

			if panel.MapTextureIndex then
				_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
				_CScript.S0891183274272391766701500234985703984(0, panel.MapTextureIndex)
				_CScript.S01181055763692645060762502349857(CoordToPanelScreen(Vector4(0, 0, 1, 1)), ImageShader)
			end

			_CScript.S02071769971596940578820602349857039842514()
			_FFILocalFuncs[178]()
		end

		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("MapCarousel:MapForegroundPanel")

		if panel.IsForwardScreenMapTextureDirty then
			DLogOut("ScreenMapForeground", k)

			panel.IsForwardScreenMapTextureDirty = nil
			local backupFont = _CScript.S017905355350214736570639023498570398425146()

			_FFILocalFuncs[178](panel.ForwardScreenTextureIndex)
			_FFILocalFuncs[200](true, true, Vector4())
			_FFILocalFuncs[195]()
			_CScript.S020404203148888902198902023498570398425146325()

			if panel.DisplayedMapKey then
				if TitleTextureMediaIndex then
					local titleTextureAlpha = 1

					if panel.LockingCursor then
						titleTextureAlpha = EaseInOutCubic(panel.LockingCursor, 1, -1, 1)
					end

					if titleTextureAlpha > 0 then
						local center = Vector4(0.5, 0.305)
						local width = 1.25
						local halfSize = Vector4(width, width * TitleTextureSize.y / TitleTextureSize.x) * 0.5

						_CScript.S089301670716120038480552023498570398(0, Vector4(0.4, 0.4, 0.5, 0.6 * titleTextureAlpha))
						_CScript.S0891183274272391766701500234985703984(0, TitleTextureMediaIndex)
						_CScript.S01181055763692645060762502349857(CoordToPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), ImageShader)

						center = Vector4(0.5, 0.365)
						width = 1
						halfSize = Vector4(1, 0.006) * 0.5

						_CScript.S089301670716120038480552023498570398(0, Vector4(0.4, 0.4, 0.4, titleTextureAlpha))
						_CScript.S0891183274272391766701500234985703984(0, TitleTextureMediaIndex)
						_CScript.S01181055763692645060762502349857(CoordToPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), ImageShader)

						center.x = -0.15

						_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, titleTextureAlpha))
						_CScript.S01181055763692645060762502349857(CoordToPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), ImageShader)
					end
				end

				local iconSize = Vector4(0.2, 0.2)
				local iconOffset = Vector4(-0.11, -0.02)
				local titleX = 0.12
				local gamemodeX = 0.25
				local titleY = 0.28
				local gamemodeY = 0.62
				local iconY = gamemodeY + iconOffset.y
				local iconX = gamemodeX + iconOffset.x

				if panel.DisplayedMapKey > 0 then
					local mapDescription = Maps[panel.DisplayedMapIndex]
					local gamemodeDescription = GamemodeDescriptions[panel.DisplayedGamemodeId]

					_FFILocalFuncs[16](ScreenMapFontMediaIndex)

					local titleText = mapDescription.NameLocId and LOC(mapDescription.NameLocId) or mapDescription.MapName
					local titleScale = 0.6
					local gamemodeText = LOC("GAMEMODE_" .. gamemodeDescription.Name)
					local gamemodeScale = 0.55
					local gamemodeAlpha = 1

					if panel.LockingCursor then
						local targetIconScale = 0.3
						iconOffset = Vector2(-0.04, 0.025)
						iconSize = iconSize * _CScript.S026414473385570074520150023498(1, targetIconScale, panel.LockingCursor)
						gamemodeAlpha = EaseOutExpo(panel.LockingCursor, 1, -1, 1)
						iconY = EaseInOutCubic(panel.LockingCursor, iconY, titleY + iconOffset.y - iconY, 1)
						local cursor = 0

						if DisplayState == 8 or DisplayState == 9 or DisplayState == 10 then
							cursor = 1
						elseif MapsLockedEnterTimestamp and _CScript.S09231836102136961342571202349857039() - MapsLockedEnterTimestamp > 250 then
							local time = _CScript.S09231836102136961342571202349857039() - MapsLockedEnterTimestamp - 250
							cursor = math.min(time / 300, 1)
						end

						if cursor > 0 then
							local targetTitleScale = 0.6
							local quickCursor = math.min(cursor * 3, 1)
							titleScale = _CScript.S026414473385570074520150023498(titleScale, titleScale * targetTitleScale, quickCursor)
							local titleExtendAbsolute = _FFILocalFuncs[185](titleText)
							local titleExtendRelative = CoordToPanelScreenFromAbsolute(titleExtendAbsolute, true)
							local iconOffsetX = -iconOffset.x - iconSize.x * 0.5
							local totalExtendRelative = iconSize.x + iconOffsetX + titleExtendRelative.z * titleScale
							local centeredLeft = 0.5 - totalExtendRelative * 0.5
							local targetTitleX = centeredLeft + iconSize.x + iconOffsetX
							titleX = EaseOutBack(cursor, titleX, targetTitleX - titleX, 1)
							iconX = titleX + iconOffset.x
							iconY = titleY + iconOffset.y
						end
					end

					local coords = CoordToPanelScreen(Vector4(titleX, titleY), true)
					local color = Vector4(1, 0.5, 0, 1)

					RenderTextOutlined(coords:Clone(), color:Clone(), titleText, 0, titleScale)

					local gamemodeCoords = CoordToPanelScreen(Vector4(gamemodeX, gamemodeY), true)
					local gamemodeColor = Vector4(1, 1, 1, gamemodeAlpha)

					RenderTextOutlined(gamemodeCoords:Clone(), gamemodeColor:Clone(), gamemodeText, 0, gamemodeScale, Vector4(0, 0, 0, gamemodeAlpha))

					if gamemodeDescription.IconMediaIndex then
						local center = Vector4(iconX, iconY)
						local halfSize = iconSize * 0.5

						_CScript.S0891183274272391766701500234985703984(0, gamemodeDescription.IconMediaIndex)
						_CScript.S01181055763692645060762502349857(CoordToPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), ImageShader)
					end

					if panel.DisplayedMapKey == CurrentRematchMapsKey then
						_FFILocalFuncs[16](ScreenMapFontMediaIndex)
						RenderTextOutlined(CoordToPanelScreen(Vector4(0.04, 0.45), true), Vector4(0.5, 0.5, 0.5, gamemodeAlpha), LOC("LOBBY_Rematch"), 0, 0.5, Vector4(0, 0, 0, gamemodeAlpha))
					end
				elseif panel.DisplayedMapKey == -1 then
					_FFILocalFuncs[16](ScreenMapFontMediaIndex)

					local coords = CoordToPanelScreen(Vector4(titleX, 0.28), true)
					local color = Vector4(1, 0.5, 0, 1)
					local text = LOC("LOBBY_OtherMap")

					RenderTextOutlined(coords:Clone(), color:Clone(), text, 0, 0.6)
				end
			end

			if panel.DisplayedMapKey and panel.VotesCount and CurrentVoteCountMax and (not IsLocked or panel.LockingCursor and panel.LockingCursor < 1) then
				local alpha = panel.LockingCursor and 1 - panel.LockingCursor or 1
				local center = Vector2(0.75, 0.5)
				local voteGaugeRatio = panel.VotesCount / CurrentVoteCountMax
				local animatedGaugeRatio = DampIIR(panel.VotesCountGaugeCursor or 0, voteGaugeRatio, 0.05, CurrentDT * 0.001)
				local scale = 0.85 + EaseInQuad(animatedGaugeRatio, 0, 0.5, 1)

				if panel.VotesCountChangeTime and panel.VotesCountChangeTime < 250 then
					scale = scale + EaseOnePulse(panel.VotesCountChangeTime, 0, 0, 250, 0.2)
				end

				if math.abs(voteGaugeRatio - animatedGaugeRatio) < 0.001 then
					animatedGaugeRatio = voteGaugeRatio
				else
					panel.IsForwardScreenMapTextureDirty = true
				end

				panel.VotesCountGaugeCursor = animatedGaugeRatio
				panel.IsForwardScreenMapTextureDirty = true
				local halfSize = Vector2(0.3, 0.3) * 0.5 * scale

				_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
				_CScript.S089301670716120038480552023498570398(2, Vector4(0.65, 0.7, 0.75, 0.7) * alpha)
				_CScript.S089301670716120038480552023498570398(1, Vector4(animatedGaugeRatio, 0.7, 0.85) * alpha)
				_CScript.S0891183274272391766701500234985703984(0, PanelGaugeTextureIndex)
				_CScript.S01181055763692645060762502349857(CoordToPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), CircleGaugeShader)
				_CScript.S020404203148888902198902023498570398425146325()
				_CScript.S089301670716120038480552023498570398(0, Vector4(0.05, 0.1, 0.15, 0.8) * alpha)
				_CScript.S089301670716120038480552023498570398(2, Vector4(0.05, 0.1, 0.15, 0.8) * alpha)
				_CScript.S089301670716120038480552023498570398(1, Vector4(1, 0, 0.67))
				_CScript.S0891183274272391766701500234985703984(0, PanelGaugeTextureIndex)
				_CScript.S01181055763692645060762502349857(CoordToPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), CircleGaugeShader)
				_FFILocalFuncs[16](ScreenMapFontMediaIndex)

				local color = Vector4(0.8, 0.3, 0, 1)

				RenderTextOutlined(CoordToPanelScreen(Vector4(center.x, center.y + 0.05 * scale), true), color * 2, tostring(panel.VotesCount), nil, 0.8 * scale)
				RenderTextOutlined(CoordToPanelScreen(Vector4(center.x, center.y - 0.03 * scale), true), color * 2, LOC("LOBBY_Votes"), nil, 0.5 * scale)

				if not IsVoteLocked then
					local arrowOffset = 0.12
					arrowOffset = arrowOffset + math.sin(_CScript.S09231836102136961342571202349857039() * 0.001 * math.pi * 2) * 0.02
					arrowOffset = arrowOffset * scale
					local arrowCenter = center - Vector2(arrowOffset, 0)
					local arrowHalfSize = Vector2(0.07, 0.07) * 0.5 * scale
					local arrowAbsoluteHalfSize = CoordToPanelScreen(Vector4(arrowHalfSize.x, arrowHalfSize.y), true)
					arrowAbsoluteHalfSize = Vector4(arrowAbsoluteHalfSize.x - arrowAbsoluteHalfSize.z, arrowAbsoluteHalfSize.y - arrowAbsoluteHalfSize.w)
					local arrowColor = Vector4(1, 1, 1, 1) * alpha
					arrowColor.w = 1

					_CScript.S089301670716120038480552023498570398(0, arrowColor)
					_CScript.S0891183274272391766701500234985703984(0, ArrowTextureMediaIndex)
					_CScript.S01181055763692645060762502349857(CoordToPanelScreen(Vector4(arrowCenter.x - arrowHalfSize.x, arrowCenter.y - arrowHalfSize.y, arrowCenter.x + arrowHalfSize.x, arrowCenter.y + arrowHalfSize.y), true), ImageShader)

					local rightArrowMatrix = Matrix()
					local rightArrowCenter = center + Vector2(arrowOffset, 0)
					rightArrowMatrix = _FFILocalFuncs[153](rightArrowMatrix, "K", math.pi)
					rightArrowMatrix.I = rightArrowMatrix.I * arrowAbsoluteHalfSize.x
					rightArrowMatrix.J = rightArrowMatrix.J * arrowAbsoluteHalfSize.y
					rightArrowMatrix.T = CoordToPanelScreen(Vector4(rightArrowCenter.x, rightArrowCenter.y), true)

					_CScript.S011912027277264899300866023498570398(rightArrowMatrix, ImageShader)

					local topArrowMatrix = Matrix()
					local topArrowCenter = center + Vector2(0, arrowOffset)
					topArrowMatrix = _FFILocalFuncs[153](topArrowMatrix, "K", -math.pi * 0.5)
					topArrowMatrix.I = topArrowMatrix.I * arrowAbsoluteHalfSize.x
					topArrowMatrix.J = topArrowMatrix.J * arrowAbsoluteHalfSize.y
					topArrowMatrix.T = CoordToPanelScreen(Vector4(topArrowCenter.x, topArrowCenter.y), true)

					_CScript.S011912027277264899300866023498570398(topArrowMatrix, ImageShader)

					local bottomArrowMatrix = Matrix()
					local bottomArrowCenter = center + Vector2(0, -arrowOffset)
					bottomArrowMatrix = _FFILocalFuncs[153](bottomArrowMatrix, "K", math.pi * 0.5)
					bottomArrowMatrix.I = bottomArrowMatrix.I * arrowAbsoluteHalfSize.x
					bottomArrowMatrix.J = bottomArrowMatrix.J * arrowAbsoluteHalfSize.y
					bottomArrowMatrix.T = CoordToPanelScreen(Vector4(bottomArrowCenter.x, bottomArrowCenter.y), true)

					_CScript.S011912027277264899300866023498570398(bottomArrowMatrix, ImageShader)
				end
			end

			_CScript.S02071769971596940578820602349857039842514()
			_CScript.S018708812555776940187910023498570398(1, 1)
			_FFILocalFuncs[16](backupFont)
		end

		_CScript.S0739085425373811416208320234985()
	end

	_CScript.S07370095462542705278295602349857("MapCarousel:PlayerPanel")
	DrawPlayersTeams()
	_CScript.S0739085425373811416208320234985()
end

function FirstRender()
	PreloadStrings()

	local backupFont = _CScript.S017905355350214736570639023498570398425146()

	_FFILocalFuncs[178](EmptyPanelTextureIndex)
	_FFILocalFuncs[200](true, true, Vector4())
	_FFILocalFuncs[195]()
	_CScript.S020404203148888902198902023498570398425146325()
	_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
	_CScript.S0891183274272391766701500234985703984(0, EmptyPanelBackgroundTextureIndex)
	_CScript.S01181055763692645060762502349857(CoordToPanelScreen(Vector4(0, 0, 1, 1)), ImageShader)
	_FFILocalFuncs[16](ScreenMapFontMediaIndex)
	_CScript.S018708812555776940187910023498570398(0.75, 0.75)
	RenderTextOutlined(CoordToPanelScreen(Vector4(0.5, 0.5), true), Vector4(1, 1, 1, 1), LOC("LOBBY_ComingSoon"))
	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[178]()
	_CScript.S018708812555776940187910023498570398(1, 1)
	_FFILocalFuncs[16](backupFont)
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) / (factor + dt)
end

function SetIsSequenceDone(sequenceDone)
	if sequenceDone ~= IsSequenceDone then
		if sequenceDone then
			CallOutput("OnSequenceDone")
		else
			CallOutput("OnSequenceCancel")
		end

		IsSequenceDone = sequenceDone
	end
end

function SetDisplayState(displayState)
	if DisplayState ~= displayState then
		if DisplayState == 3 then
			ReadyPlayersEnterTimestamp = nil
		elseif DisplayState == 7 then
			MapsLockedEnterTimestamp = nil
		elseif DisplayState == 8 then
			MapsAndTeamEnterTimestamp = nil
			MapsAndTeamTime = nil
		elseif DisplayState == 9 then
			MapsAndTeamSelectionEnterTimestamp = nil
		elseif DisplayState == 11 then
			LockingCursor = nil
		elseif DisplayState == 10 then
			LockingCursor = nil
		end

		DisplayState = displayState

		if displayState == 1 then
			_EngineFuncs[349]("MAPCAROUSEL STATE", _CScript.S09231836102136961342571202349857039() * 0.001, "CAROUSEL_DISPLAY_STATE_ReadyIntro")
			ShowPlayersReadyOrNot()

			IsReadyPanelTextureDirty = true
		elseif displayState == 2 then
			_EngineFuncs[349]("MAPCAROUSEL STATE", _CScript.S09231836102136961342571202349857039() * 0.001, "CAROUSEL_DISPLAY_STATE_PlayerPanels")

			IsReadyPanelTextureDirty = true
			ReadyDisplayCursor = 1
		elseif displayState == 3 then
			_EngineFuncs[349]("MAPCAROUSEL STATE", _CScript.S09231836102136961342571202349857039() * 0.001, "CAROUSEL_DISPLAY_STATE_ReadyPlayers")

			ReadyDisplayCursor = 1
			ReadyPlayersEnterTimestamp = _CScript.S09231836102136961342571202349857039()
		elseif displayState == 4 then
			_EngineFuncs[349]("MAPCAROUSEL STATE", _CScript.S09231836102136961342571202349857039() * 0.001, "CAROUSEL_DISPLAY_STATE_ReadyOutro")
			HidePlayersReadyOrNot()

			IsReadyPanelTextureDirty = true
		elseif displayState == 5 then
			_EngineFuncs[349]("MAPCAROUSEL STATE", _CScript.S09231836102136961342571202349857039() * 0.001, "CAROUSEL_DISPLAY_STATE_MapsIntro")

			IsReadyPanelTextureDirty = true

			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Carousel_Appear")
		elseif displayState == 6 then
			_EngineFuncs[349]("MAPCAROUSEL STATE", _CScript.S09231836102136961342571202349857039() * 0.001, "CAROUSEL_DISPLAY_STATE_MapsSelection")

			MapDisplayCursor = 1
		elseif displayState == 7 then
			_EngineFuncs[349]("MAPCAROUSEL STATE", _CScript.S09231836102136961342571202349857039() * 0.001, "CAROUSEL_DISPLAY_STATE_MapsLocked")

			MapsLockedEnterTimestamp = _CScript.S09231836102136961342571202349857039()
			LockingCursor = 0
		elseif displayState == 8 then
			_EngineFuncs[349]("MAPCAROUSEL STATE", _CScript.S09231836102136961342571202349857039() * 0.001, "CAROUSEL_DISPLAY_STATE_MapsAndTeam")

			MapsAndTeamEnterTimestamp = _CScript.S09231836102136961342571202349857039()
		elseif displayState == 9 then
			_EngineFuncs[349]("MAPCAROUSEL STATE", _CScript.S09231836102136961342571202349857039() * 0.001, "CAROUSEL_DISPLAY_STATE_MapsAndTeamSelection")
			ShowTeamSelection()

			MapsAndTeamSelectionEnterTimestamp = _CScript.S09231836102136961342571202349857039()
		elseif displayState == 10 then
			_EngineFuncs[349]("MAPCAROUSEL STATE", _CScript.S09231836102136961342571202349857039() * 0.001, "CAROUSEL_DISPLAY_STATE_MapsValidated")
			SetIsSequenceDone(true)
		elseif displayState == 11 then
			_EngineFuncs[349]("MAPCAROUSEL STATE", _CScript.S09231836102136961342571202349857039() * 0.001, "CAROUSEL_DISPLAY_STATE_MapsOutro")
			HidePlayersTeams()
		end
	end
end

function UpdateDisplayState(dt)
	if DisplayState == 1 then
		ReadyDisplayCursor = ReadyDisplayCursor + dt / 250
		IsReadyPanelTextureDirty = true

		if ReadyDisplayCursor >= 1 then
			ReadyDisplayCursor = 1

			SetDisplayState(2)
		end
	elseif DisplayState == 2 then
		if CurrentPlayersCount then
			SetDisplayState(3)
		end
	elseif DisplayState == 3 then
		if not IsEnabled then
			SetDisplayState(4)
		elseif ReadyPlayersEnterTimestamp then
			if _CScript.S09231836102136961342571202349857039() - ReadyPlayersEnterTimestamp > 1000 then
				ReadyPlayersEnterTimestamp = nil

				if _CScript.S06640856874094908125333102349857039842(this.NetID) then
					SetIsDisplayed(true)
				end
			end
		elseif IsDisplayed then
			SetDisplayState(4)
		end
	elseif DisplayState == 4 then
		ReadyDisplayCursor = ReadyDisplayCursor - dt / 250
		IsReadyPanelTextureDirty = true

		if not IsEnabled then
			SetDisplayState(1)
		elseif ReadyDisplayCursor <= 0 then
			ReadyDisplayCursor = 0

			SetDisplayState(5)
		end
	elseif DisplayState == 5 then
		MapDisplayCursor = MapDisplayCursor + dt / 250

		if MapDisplayCursor >= 1 then
			MapDisplayCursor = 1

			SetDisplayState(6)
		end
	elseif DisplayState == 6 then
		if not CurrentPlayersCount or not IsEnabled or not IsDisplayed then
			SetDisplayState(11)
		elseif IsLocked then
			SetDisplayState(7)
		end
	elseif DisplayState == 7 then
		LockingCursor = LockingCursor + dt / 250
		IsReadyPanelTextureDirty = true

		if not CurrentPlayersCount or not IsEnabled or not IsDisplayed then
			SetDisplayState(11)
		elseif LockingCursor >= 1 then
			LockingCursor = 1

			if _CScript.S09231836102136961342571202349857039() - MapsLockedEnterTimestamp > 1250 then
				if IsPrivateSession and not IsTeamUpSession and CurrentPlayersCount >= 4 and not LockedGameMode.IsTeamForbidden then
					SetDisplayState(9)
				else
					_EngineFuncs[356](MAN_PLAYER_INFO, "ReloadTeam", LockedMapTeamRepartition)
					SetDisplayState(8)
				end
			end
		end
	elseif DisplayState == 8 then
		if not CurrentPlayersCount or not IsEnabled or not IsDisplayed then
			SetDisplayState(11)
		elseif MapsAndTeamEnterTimestamp then
			if PlayerChangedTeamTimestamp and PlayerChangedTeamTimestamp >= CurrentPlayersCountTimestamp - 100 or _CScript.S09231836102136961342571202349857039() - MapsAndTeamEnterTimestamp > 2500 then
				MapsAndTeamEnterTimestamp = nil
				MapsAndTeamTime = 0

				LockPlayersTeams()
			end
		elseif MapsAndTeamTime then
			MapsAndTeamTime = MapsAndTeamTime + dt

			if MapsAndTeamTime >= 500 then
				MapsAndTeamTime = nil

				SetDisplayState(10)
			end
		end
	elseif DisplayState == 9 then
		if not CurrentPlayersCount or not IsEnabled or not IsDisplayed then
			SetDisplayState(11)
		elseif IsDoorOpen then
			_EngineFuncs[356](MAN_PLAYER_INFO, "ReloadTeam", "KeepTeam")
			LockPlayersTeams()
			SetDisplayState(10)
		end
	elseif DisplayState == 10 then
		if not CurrentPlayersCount or not IsEnabled or not IsDisplayed then
			SetDisplayState(11)
		end
	elseif DisplayState == 11 then
		MapDisplayCursor = MapDisplayCursor - dt / 250

		if MapDisplayCursor <= 0 then
			MapDisplayCursor = 0

			if IsEnabled then
				SetDisplayState(1)
			else
				SetDisplayState(1)
			end
		end
	end
end
