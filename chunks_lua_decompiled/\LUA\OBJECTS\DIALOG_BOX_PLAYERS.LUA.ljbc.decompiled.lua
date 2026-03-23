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

local function DBPlayers_LogOut(format, ...)
	return
end

function DBPlayers_Preload()
	MAN_PLAYER_INFO = MEDIA_Preload(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
	MAN_VOIP = MEDIA_Preload(".\\LUA\\AI\\MAN_VOIP.LUA")
	MAN_NET = MEDIA_Preload(".\\LUA\\AI\\MAN_NET.LUA")
	Media_ButtonRed = MEDIA_Preload("./DATA/Assets/UI/Menus/FondBouton_Red.png")
	Media_ButtonOrange = MEDIA_Preload("./DATA/Assets/UI/Menus/FondBouton_Orange.png")
	Media_ButtonViolet = MEDIA_Preload("./DATA/Assets/UI/Menus/FondBouton_Violet.png")
end

local CURRENT_PLAYERS_TAB_INDEX = 1
local RECENT_PLAYERS_TAB_INDEX = 2
local FRIENDS_TAB_INDEX = 3
DBPlayers_Params = nil

function DBPlayers_Create(params)
	_EngineFuncs[377](245, "DBPlayers_OnPlayerConnect")
	_EngineFuncs[377](268, "DBPlayers_OnPlayerDisconnect")
	_EngineFuncs[377](276, "DBPlayers_OnFriendsListChanged")

	DBPlayers_Params = params
	DBPlayers_Params.UPlayIsHere = _CScript.S096204632302639148134476023498570398425146()
	AllPlayerInfos = {}
	AllPlayerLines = {}
	CurrentPlayersList = {}
	RecentPlayersList = {}
	local startPage = CURRENT_PLAYERS_TAB_INDEX

	if params.ShowFriends and not _EngineFuncs[359](ManNet, "IsQuickplaySession") then
		startPage = FRIENDS_TAB_INDEX
	end

	BuildMainLayout(startPage)

	DBPlayers_Layout.NotUpdated = nil
	DBPlayers_AlternateDB = nil
	DBPlayers_AlternateDBNext = nil

	return DBPlayers_Layout
end

function DBPlayers_Destroy()
	if DBPlayers_Params.ShowFriends then
		DBFriends_Destroy()

		FriendsTabLayout = nil
	end

	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "DBPlayers_OnPlayerConnect")
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "DBPlayers_OnPlayerDisconnect")
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "DBPlayers_OnFriendsListChanged")

	DBPlayers_Params = nil
	DBPlayers_Layout = nil
	DBPlayers_TabLayout = nil
	DBPlayers_AlternateDB = nil
	DBPlayers_AlternateDBNext = nil
	CurrentPlayersTabLayout = nil
	RecentPlayersTabLayout = nil
	CurrentPlayersList = nil
	RecentPlayersList = nil
end

DBPlayers_NeedRebuild = false

function DBPlayers_Update()
	if DBPlayers_Params.ShowFriends then
		local headerlayout = FriendsTabLayout.HeaderLayout
		local newdb = DBFriends_Update(DBFriends_Layout)

		if newdb then
			FriendsTabLayout = DBFriends_Layout

			BuildTab_FinalizeFriends(true)

			DBPlayers_TabLayout.SubContents = {
				CurrentPlayersTabLayout,
				RecentPlayersTabLayout,
				FriendsTabLayout
			}
			DBPlayers_Layout.NotUpdated = true
		end

		FriendsTabLayout.HeaderLayout = headerlayout
	end

	DBPlayers_UpdateLastInvit()

	if DBPlayers_NeedRebuild then
		DBPlayers_NeedRebuild = false

		BuildMainLayout(DBPlayers_TabLayout.CurrentTab)
	end

	if DBPlayers_AlternateDB ~= nil then
		if DBPlayers_CloseAlternateDB then
			DBPlayers_AlternateDB = nil
			DBPlayers_AlternateDBOpened = nil
			DBPlayers_CloseAlternateDB = nil
			DBPlayers_Layout.NotUpdated = true

			BuildMainLayout(DBPlayers_TabLayout.CurrentTab)
		elseif not DBPlayers_AlternateDBOpened then
			DBPlayers_AlternateDBOpened = true

			BuildMainLayout(DBPlayers_TabLayout.CurrentTab)

			DBPlayers_Layout.NotUpdated = true
		end
	end

	if DBPlayers_Layout.NotUpdated then
		DBPlayers_Layout.NotUpdated = nil

		return DBPlayers_Layout
	end
end

function DBPlayers_OnPlayerConnect()
	DBPlayers_NeedRebuild = true
end

function DBPlayers_OnPlayerDisconnect()
	DBPlayers_NeedRebuild = true
end

function DBPlayers_OnFriendsListChanged()
	if not DBPlayers_Layout then
		return
	end

	for _, recentPlayer in pairs(RecentPlayersList) do
		recentPlayer.CanAskFriend = nil
		recentPlayer.CrossplayRelationShipAsked = nil
		recentPlayer.CanAskFriend = DBPlayers_CanAskFriend(recentPlayer)
	end

	DBPlayers_NeedRebuild = true
end

AllPlayerLines = {}

function UpdatePlayerLine(playerInfo)
	local profileId = playerInfo.ProfileID

	if not AllPlayerLines[profileId] then
		return
	end

	line = AllPlayerLines[profileId]
	local canAskFriend = playerInfo.CanAskFriend
	local friendGroup = nil
	local hasFriendButton = false

	if DBPlayers_Params.UPlayIsHere and playerInfo.CanAskFriend then
		friendGroup = BuildButtonImage("ButtonFriends" .. tostring(line.Index), "DBPlayers_OnFriendButtonClicked", profileId, Media_Friends)
		friendGroup.Callback.LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		friendGroup.Callback.OnGotStaticFocus = "DBPlayer_OnButtonGotFocus"
		friendGroup.NavRightId = "ButtonBan" .. tostring(line.Index)
		friendGroup.NavLeftId = line.ShowMuteButton and "ButtonMute" .. tostring(line.Index) or "nonav"
		hasFriendButton = true
	else
		friendGroup = BuildSeparator(60)
	end

	line.Layout.ButtonsGroup[3] = friendGroup

	if line.ShowMuteButton then
		local muteGroup = BuildButtonImage("ButtonMute" .. tostring(index), "DBPlayers_OnMuteButtonClicked", playerInfo.ProfileID, playerInfo.IsMuted and Media_SoundOff or Media_SoundOn)
		muteGroup.Callback.LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		muteGroup.Callback.OnGotStaticFocus = "DBPlayer_OnButtonGotFocus"
		muteGroup.NavRightId = (hasFriendButton and "ButtonFriends" or "ButtonBan") .. tostring(index)
		muteGroup.NavLeftId = "nonav"
		line.Layout.ButtonsGroup[1] = muteGroup
	end

	DBPlayers_Layout.NotUpdated = true
end

function BuildPlayerLine(playerListLayout, playerInfo, hilight)
	local index = #playerListLayout.SubContents + 1
	showMuteButton = playerInfo.OwnerList == "current"
	local canAskFriend = playerInfo.CanAskFriend
	local friendGroup = nil
	local hasFriendButton = false

	if DBPlayers_Params.UPlayIsHere and canAskFriend then
		friendGroup = BuildButtonImage("ButtonFriends" .. tostring(index), "DBPlayers_OnFriendButtonClicked", playerInfo.ProfileID, Media_Friends)
		friendGroup.Callback.LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		friendGroup.Callback.OnGotStaticFocus = "DBPlayer_OnButtonGotFocus"
		friendGroup.NavRightId = "ButtonBan" .. tostring(index)
		friendGroup.NavLeftId = showMuteButton and "ButtonMute" .. tostring(index) or "nonav"
		hasFriendButton = true
	else
		friendGroup = BuildSeparator(60)
	end

	local muteGroup = nil

	if showMuteButton then
		muteGroup = BuildButtonImage("ButtonMute" .. tostring(index), "DBPlayers_OnMuteButtonClicked", playerInfo.ProfileID, playerInfo.IsMuted and Media_SoundOff or Media_SoundOn)
		muteGroup.Callback.LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		muteGroup.Callback.OnGotStaticFocus = "DBPlayer_OnButtonGotFocus"
		muteGroup.NavRightId = (hasFriendButton and "ButtonFriends" or "ButtonBan") .. tostring(index)
		muteGroup.NavLeftId = "nonav"
	else
		muteGroup = BuildSeparator(10)
	end

	local reportGroup = BuildButtonImage("ButtonBan" .. tostring(index), "DBPlayers_OnReportButtonClicked", playerInfo.ProfileID, Media_Ban)
	reportGroup.Callback.LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	reportGroup.Callback.OnGotStaticFocus = "DBPlayer_OnButtonGotFocus"
	reportGroup.NavRightId = "nonav"

	if hasFriendButton then
		reportGroup.NavLeftId = "ButtonFriends" .. tostring(index)
	elseif showMuteButton then
		reportGroup.NavLeftId = "ButtonMute" .. tostring(index)
	else
		reportGroup.NavLeftId = "nonav"
	end

	local color = hilight and Vector4(2, 2, 2, 1) or Vector4(0.5, 0.5, 0.5, 1)
	local PlayerLineLayout = {
		Class = "TypeGroup",
		SubContents = {
			{
				Class = "TypeImage",
				Scale = 0.9,
				Image = Media_BackText,
				Color = color
			},
			{
				Class = "TypeGroup_H",
				SubContents = {
					muteGroup,
					{
						HAlignContent = "left",
						Class = "TypeGroup",
						Width = 500,
						ExtendBorder = Vector4(20, 0, 0, 0),
						SubContents = {
							{
								Class = "TypeImage",
								Scale2 = Vector2(0.8, 2),
								Image = Media_BackTextDegrad,
								Color = Vector4(0, 0, 0, 1)
							},
							{
								Class = "TypeText",
								ExtendBorder = Vector4(20, 0, 0, 0),
								Text = playerInfo.Name,
								Scale = DLGPARAMS_PlayerNameSize,
								Color = Vector4(1, 1, 1, 1)
							}
						}
					},
					friendGroup,
					reportGroup
				}
			}
		}
	}
	PlayerLineLayout.ButtonsGroup = PlayerLineLayout.SubContents[2].SubContents

	table.insert(playerListLayout.SubContents, PlayerLineLayout)

	AllPlayerLines[playerInfo.ProfileID] = {
		Layout = PlayerLineLayout,
		ShowMuteButton = showMuteButton,
		Index = index
	}
end

function BuildMainLayout(openedTabIndex)
	DBPlayers_LogOut("BuildMainLayout")

	AllPlayerLines = {}

	CleanOwnerList()

	CurrentPlayersTabLayout = BuildTab_CurrentPlayers(openedTabIndex == CURRENT_PLAYERS_TAB_INDEX)
	RecentPlayersTabLayout = BuildTab_RecentPlayers(openedTabIndex == RECENT_PLAYERS_TAB_INDEX)
	FriendsTabLayout = BuildTab_Friends(openedTabIndex == FRIENDS_TAB_INDEX)
	local sc = {
		CurrentPlayersTabLayout,
		RecentPlayersTabLayout
	}

	if FriendsTabLayout then
		table.insert(sc, FriendsTabLayout)
	end

	local tabInfos = nil

	if openedTabIndex == CURRENT_PLAYERS_TAB_INDEX then
		tabInfos = CurrentPlayers_Info
	elseif openedTabIndex == RECENT_PLAYERS_TAB_INDEX then
		tabInfos = RecentPlayers_Info
	end

	DBPlayers_TabLayout = {
		NoHeaderBox = true,
		Class = "TypeTab",
		Id = "MainTab",
		SubContents = sc,
		Callback = {
			OnTabChanged = "DBPlayers_OnTabChanged",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		},
		BackgroundLayout = {
			Class = "TypeGroup"
		}
	}

	AddTabPictos(DBPlayers_TabLayout, 650)

	DBPlayers_TabLayout.CurrentTab = openedTabIndex
	local matrixBackgroup = Matrix() * 1
	matrixBackgroup.T.z = -50
	local matrixBackframe = Matrix() * 1
	matrixBackframe.T.z = 10
	local sc = {
		{
			Class = "TypeImage",
			Pow22 = true,
			Image = Image_Background2,
			Scale2 = Vector2(1.8, 1.1),
			EffectMatrix = matrixBackgroup
		},
		{
			Class = "TypeImage",
			Pow22 = true,
			Image = Image_BackgroundFrame,
			Scale2 = Vector2(1.8, 1.1),
			EffectMatrix = matrixBackframe
		}
	}

	if DBPlayers_AlternateDB then
		table.insert(sc, DBPlayers_AlternateDB)
	else
		local scsc = {
			{
				Class = "TypeGroup_H",
				SubContents = {
					BuildLabelImageAndText(Media_BackTitle, LOC("MENU_PLAYERS"), 1.4, {
						TextOffset = Vector4(0, 7, 0, 0),
						TextColor = Vector4(1, 0.89, 0.4, 0.8)
					}),
					BuildSeparator(800, 0)
				}
			},
			DBPlayers_TabLayout
		}

		if not DBPlayers_Params.NoExitButton then
			table.insert(scsc, BuildButtonChevrons("ButtonExit", LOC("GAME_EXIT"), "DBPlayers_OnExit", {
				LuaIndex = DBPlayers_Params.Callbacks.LuaIndex,
				OnClosed = DBPlayers_Params.Callbacks.OnClosed
			}, {
				Scale = 2,
				HAlign = "right"
			}))
		else
			table.insert(scsc, BuildSeparator(10, 65))
		end

		table.insert(sc, {
			RoundBorderRadius = 35,
			Class = "TypeGroup_V",
			Color = Vector4(0, 0, 0, 0),
			ExtendBorder = Vector4(20, 20, 0, 0) * 2,
			SubContents = scsc
		})
	end

	local oldMatrixOffset = Matrix()
	local oldMatrixOffset2D = nil

	if DBPlayers_Layout ~= nil then
		oldMatrixOffset = DBPlayers_Layout.MatrixOffset or Matrix()
		oldMatrixOffset2D = DBPlayers_Layout.MatrixOffset2D
	end

	DBPlayers_Layout = {
		Update = "DBPlayers_Update",
		PlaySoundOnHover = "Play_UI_Menu_Button",
		Class = "TypeGroup",
		NotUpdated = true,
		SelectedId = "MainTab",
		Id = DBPlayers_Params.Id or "DlgPlayers",
		Priority = DBPlayers_Params.Priority or 15,
		MatrixOffset = oldMatrixOffset,
		MatrixOffset2D = oldMatrixOffset2D,
		Callback = {
			OnEndFocused = "DBPlayers_OnEnd",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		},
		SubContents = sc
	}

	if tabInfos and tabInfos.IdToSelect then
		DBPlayers_Layout.TempParams = DBPlayers_Layout.TempParams or {}
		DBPlayers_Layout.TempParams.SetStaticId = tabInfos.IdToSelect
	end

	DBPlayers_OnTabChanged(DBPlayers_TabLayout.CurrentTab)
end

function DBPlayers_OnExit(param)
	if param and param.LuaIndex and param.OnClosed then
		_EngineFuncs[356](param.LuaIndex, param.OnClosed, {
			Id = DBPlayers_Layout.Id
		})
	end
end

function DBPlayers_AnalyseButtonName(name)
	if name:sub(7, 9) == "Ban" then
		return "ButtonBan", tonumber(name:sub(10))
	elseif name:sub(7, 13) == "Friends" then
		return "ButtonFriends", tonumber(name:sub(14))
	elseif name:sub(7, 10) == "Mute" then
		return "ButtonMute", tonumber(name:sub(11))
	end
end

function PlayerLineHasButton(list, index, name)
	if not list or not list.SubContents or index < 1 or index > #list.SubContents then
		return false
	end

	local sc = list.SubContents[index].ButtonsGroup

	for _, child in ipairs(sc) do
		if child.Id == name then
			return true
		end
	end

	return false
end

function DBPlayers_OnEnd(inputs, staticId)
	if INPUT_IsNoVR() then
		return
	end

	if not IsPadMode or not staticId or not DBPlayers_TabLayout then
		return
	end

	local info, layout = nil

	if DBPlayers_TabLayout.CurrentTab == CURRENT_PLAYERS_TAB_INDEX then
		info = CurrentPlayers_Info
		layout = CurrentPlayersTabLayout
	elseif DBPlayers_TabLayout.CurrentTab == RECENT_PLAYERS_TAB_INDEX then
		info = RecentPlayers_Info
		layout = RecentPlayersTabLayout
	else
		return
	end

	info.IdToSelect = nil
	name, index = DBPlayers_AnalyseButtonName(staticId)

	if name and index ~= info.Selected then
		local buttonName = name .. tostring(info.Selected)

		if not PlayerLineHasButton(layout.ListPlayers, info.Selected, buttonName) then
			buttonName = "ButtonBan" .. tostring(info.Selected)
		end

		info.IdToSelect = buttonName

		return {
			NewStaticId = buttonName
		}
	end
end

function SwapTab_NoPlayer(tablayout, message)
	tablayout.Class = "TypeGroup"
	tablayout.Height = 500
	tablayout.SubContents = {
		{
			Class = "TypeText",
			Text = LOC(message)
		}
	}
end

function OnScrollPlayersList(p1, p2)
	local infos, layout = nil

	if p1 == "current" then
		infos = CurrentPlayers_Info
		layout = CurrentPlayersTabLayout
	elseif p1 == "recent" then
		infos = RecentPlayers_Info
		layout = RecentPlayersTabLayout
	else
		return
	end

	if layout == nil or p2 == nil then
		return
	end

	if IsPadMode then
		if infos.Selected then
			if p2.JustUp and infos.Selected > 1 then
				SetSelectedPlayer(infos, infos.Selected - 1, p2.VScrollInfo, layout)
			end

			if p2.JustDown and infos.Selected < infos.Number then
				SetSelectedPlayer(infos, infos.Selected + 1, p2.VScrollInfo, layout)
			end
		else
			local oldvalue = layout.VOffset

			if p2.DecalY then
				layout.VOffset = math.min(math.max(0, layout.VOffset + p2.DecalY), 1)
			end

			if layout.VOffset ~= oldvalue then
				DBPlayers_Layout.NotUpdated = true
			end
		end

		if p2.IsCaptured and p2.Y then
			layout.VOffset = p2.Y
			DBPlayers_Layout.NotUpdated = true
		end
	else
		local oldvalue = layout.VOffset

		if p2.Y then
			layout.VOffset = p2.Y
		end

		if p2.DecalY then
			layout.VOffset = math.min(math.max(0, layout.VOffset + p2.DecalY), 1)
		end

		if layout.VOffset ~= oldvalue then
			DBPlayers_Layout.NotUpdated = true
		end
	end
end

function SetSelectedPlayer(listinfo, index, scrollInfo, layout)
	if INPUT_IsNoVR() then
		return
	end

	listinfo.Selected = index

	if scrollInfo ~= nil then
		local number = listinfo.Number
		local height = scrollInfo.size + scrollInfo.inrange
		local heightperline = height / number
		local ymin = (index - 1) * heightperline
		local ymax = index * heightperline
		local offset = layout.VOffset * scrollInfo.inrange

		if ymax > offset + scrollInfo.size then
			offset = ymax - scrollInfo.size
			listinfo.ScrollOffset = offset / scrollInfo.inrange
		elseif ymin < offset then
			offset = ymin
			listinfo.ScrollOffset = offset / scrollInfo.inrange
		end
	end

	DBPlayers_NeedRebuild = true
end

AllPlayerInfos = {}

function RegisterPlayerInfo(playerInfo, owner)
	local pi = AllPlayerInfos[playerInfo.ProfileID]

	if not pi then
		playerInfo.OwnerList = owner
		AllPlayerInfos[playerInfo.ProfileID] = playerInfo

		return playerInfo
	end

	pi.IsMuted = playerInfo.IsMuted
	pi.ProfileID = playerInfo.ProfileID
	pi.pid = playerInfo.pid
	pi.Crossplay = playerInfo.Crossplay

	if pi.OwnerList == "" then
		pi.OwnerList = owner
	elseif pi.OwnerList ~= owner then
		if owner == "recent" then
			return nil
		end

		pi.OwnerList = "current"
	end

	return pi
end

function CleanOwnerList()
	for _, pi in pairs(AllPlayerInfos) do
		pi.OwnerList = ""
	end
end

function GetAllCurrentPlayers()
	local allPlayerInfos = {}
	local gamePlayersList = _EngineFuncs[357](MAN_PLAYER_INFO, "GetValidPlayerList")
	local voipPlayersList = _EngineFuncs[357](MAN_VOIP, "GetVOIPPlayersList")
	local localPeerId = _CScript.S06470345929670131697729902349857039842()
	local localPeerIsPS4 = _CScript.S06650977162563864517976402349857039(localPeerId)

	for playerId, playerInfo in pairs(gamePlayersList) do
		local peerID = PID_GetPeerMaster(playerId)

		if peerID ~= nil and peerID ~= localPeerId and playerInfo ~= nil then
			if voipPlayersList[peerID] ~= nil and voipPlayersList[peerID].IsMuted == true then
				playerInfo.IsMuted = true
			else
				playerInfo.IsMuted = false
			end

			playerInfo.PeerID = peerID
			playerInfo.ProfileID = _CScript.S0651046522142578137930410234985703984251(playerInfo.PeerID)
			playerInfo.pid = _EngineFuncs[171](playerInfo.PeerID)
			playerInfo.Crossplay = localPeerIsPS4 ~= _CScript.S06650977162563864517976402349857039(playerInfo.PeerID)
			playerInfo = RegisterPlayerInfo(playerInfo, "current")
			playerInfo.CanAskFriend = DBPlayers_CanAskFriend(playerInfo)

			table.insert(allPlayerInfos, playerInfo)
		end
	end

	return allPlayerInfos
end

function BuildTab_CurrentPlayers(selected)
	local line2Select = nil

	if INPUT_IsVR() then
		if CurrentPlayers_Info ~= nil then
			line2Select = RecentPlayers_Info.Selected
		elseif IsPadMode then
			line2Select = 1
		end
	end

	local headerLayout = nil

	if CurrentPlayersTabLayout then
		headerLayout = CurrentPlayersTabLayout.HeaderLayout
	else
		headerLayout = BuildTabHeader("TabHeaderPlayers", LOC("MENU_SESSIONPLAYERS"), selected and Vector4(0, 0.68, 1, 1) or Vector4(1, 1, 1, 1))
		CurrentPlayers_Info = {
			Id = "current",
			ScrollOffset = 0,
			Number = 0,
			Selected = line2Select
		}
	end

	CurrentPlayersList = GetAllCurrentPlayers()
	CurrentPlayers_Info.Number = #CurrentPlayersList
	local returnedLayout = {
		Height = 420,
		Class = "TypeScrollView",
		Width = 780,
		CannotBeSelectedId = true,
		ExtendBorder = Vector4(20, 20, 0, 0) * 4,
		HeaderLayout = headerLayout,
		Callback = {
			Param = "current",
			FunctionName = "OnScrollPlayersList",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		},
		VOffset = CurrentPlayers_Info.ScrollOffset,
		SubContents = {
			{
				Class = "TypeGroup_V",
				SubContents = {}
			}
		}
	}
	returnedLayout.ListPlayers = returnedLayout.SubContents[1]

	for i, playerInfo in ipairs(CurrentPlayersList) do
		BuildPlayerLine(returnedLayout.SubContents[1], playerInfo, i == CurrentPlayers_Info.Selected)
	end

	if #CurrentPlayersList == 0 then
		SwapTab_NoPlayer(returnedLayout, "MENU_SO_ALONE_SESSION")
	end

	return returnedLayout
end

function BuildTab_RecentPlayers(selected)
	local headerLayout = nil

	if RecentPlayersTabLayout then
		headerLayout = RecentPlayersTabLayout.HeaderLayout
	else
		headerLayout = BuildTabHeader("TabHeaderRecent", LOC("MENU_RECENT_PLAYERS"), selected and Vector4(0, 0.68, 1, 1) or Vector4(1, 1, 1, 1), 400)
		RecentPlayers_Info = {
			Id = "recent",
			Number = 0,
			ScrollOffset = 0,
			Selected = 0
		}

		if INPUT_IsNoVR() then
			RecentPlayers_Info.Selected = nil
		elseif IsPadMode then
			RecentPlayers_Info.Selected = 1
		end
	end

	local returnedLayout = {
		Height = 420,
		Class = "TypeScrollView",
		Width = 780,
		CannotBeSelectedId = true,
		ExtendBorder = Vector4(20, 20, 0, 0) * 4,
		HeaderLayout = headerLayout,
		Callback = {
			Param = "recent",
			FunctionName = "OnScrollPlayersList",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		},
		VOffset = RecentPlayers_Info.ScrollOffset,
		SubContents = {
			{
				Class = "TypeGroup_V",
				SubContents = {}
			}
		}
	}
	returnedLayout.ListPlayers = returnedLayout.SubContents[1]
	RecentPlayersList = {}

	if HistoryPlayers then
		for _, pi in ipairs(HistoryPlayers) do
			playerInfo = RegisterPlayerInfo(pi, "recent")

			if playerInfo ~= nil then
				table.insert(RecentPlayersList, playerInfo)

				playerInfo.CanAskFriend = DBPlayers_CanAskFriend(playerInfo)
			end
		end
	end

	for i, recentPlayer in ipairs(RecentPlayersList) do
		recentPlayer.OwnerList = "recent"

		BuildPlayerLine(returnedLayout.SubContents[1], recentPlayer, i == RecentPlayers_Info.Selected)
	end

	RecentPlayers_Info.Number = #RecentPlayersList

	if RecentPlayers_Info.Number == 0 then
		SwapTab_NoPlayer(returnedLayout, "MENU_SO_ALONE_RECENT")
	end

	return returnedLayout
end

function BuildTab_Friends(selected)
	if not DBPlayers_Params.ShowFriends then
		return
	end

	if FriendsTabLayout == nil then
		DBFriends_Create({
			NoBackground = true,
			NoTitle = true,
			NoExitButton = true
		})

		FriendsTabLayout = DBFriends_Layout

		BuildTab_FinalizeFriends(selected)
	end

	return FriendsTabLayout
end

function BuildTab_FinalizeFriends(selected)
	FriendsTabLayout.Height = 420
	FriendsTabLayout.Width = 780
	FriendsTabLayout.HeaderLayout = BuildTabHeader("TabHeaderFriends", LOC("MENU_FRIENDS"), selected and Vector4(0, 0.68, 1, 1) or Vector4(1, 1, 1, 1), 400)
end

function DBPlayers_OnRecentPlayersListReceived(hasFailed, result)
	HistoryPlayers = {}

	if hasFailed then
		DBPlayers_LogOut("DBPlayers_OnRecentPlayersListReceived FAILED!")
	else
		DBPlayers_LogOut("DBPlayers_OnRecentPlayersListReceived SUCCESS!")

		RecentPlayersList = {}

		for _, player in pairs(result.data) do
			local playerInfo = {
				Name = player[1],
				pid = player[2],
				ProfileID = player[3],
				Crossplay = not player[4]
			}

			table.insert(HistoryPlayers, playerInfo)
		end

		DBPlayers_NeedRebuild = true
	end
end

function DBPlayers_OnTabChanged(index)
	local sel = index == CURRENT_PLAYERS_TAB_INDEX

	if CurrentPlayersTabLayout then
		CurrentPlayersTabLayout.HeaderLayout.Color = sel and Vector4(0, 0.68, 1, 1) or Vector4(1, 1, 1, 1)
		CurrentPlayersTabLayout.HeaderLayout.TextOffsetDraw = sel and Vector4(0, 0, 40, 0) or nil
		CurrentPlayersTabLayout.HeaderLayout.TextScaleDraw = sel and 1.2 or nil
		CurrentPlayersTabLayout.HeaderLayout.Hilight = sel
	end

	sel = index == RECENT_PLAYERS_TAB_INDEX

	if RecentPlayersTabLayout then
		RecentPlayersTabLayout.HeaderLayout.Color = sel and Vector4(0, 0.68, 1, 1) or Vector4(1, 1, 1, 1)
		RecentPlayersTabLayout.HeaderLayout.TextOffsetDraw = sel and Vector4(0, 0, 40, 0) or nil
		RecentPlayersTabLayout.HeaderLayout.TextScaleDraw = sel and 1.2 or nil
		RecentPlayersTabLayout.HeaderLayout.Hilight = sel
	end

	sel = index == FRIENDS_TAB_INDEX

	if FriendsTabLayout then
		FriendsTabLayout.HeaderLayout.Color = sel and Vector4(0, 0.68, 1, 1) or Vector4(1, 1, 1, 1)
		FriendsTabLayout.HeaderLayout.TextOffsetDraw = sel and Vector4(0, 0, 40, 0) or nil
		FriendsTabLayout.HeaderLayout.TextScaleDraw = sel and 1.2 or nil
		FriendsTabLayout.HeaderLayout.Hilight = sel
	end

	if DBPlayers_TabLayout then
		if DBPlayers_TabLayout.CurrentTab ~= index then
			DBPlayers_TabLayout.CurrentTab = index

			if DBPlayers_TabLayout.CurrentTab == RECENT_PLAYERS_TAB_INDEX and HistoryPlayers == nil then
				DBPlayers_LogOut("Switching to Recent Players - Request list from server...")
				_EngineFuncs[122](DBPlayers_OnRecentPlayersListReceived)
			end
		end

		DBPlayers_Layout.NotUpdated = true
	end
end

function DBPlayer_OnButtonGotFocus(profileId, buttonid)
	if IsPadMode then
		local playerInfo = AllPlayerInfos[profileId]

		if playerInfo == nil then
			return
		end

		local list, infos = nil

		if playerInfo.OwnerList == "current" then
			list = CurrentPlayersList
			infos = CurrentPlayers_Info
		elseif playerInfo.OwnerList == "recent" then
			list = RecentPlayersList
			infos = RecentPlayers_Info
		else
			return
		end

		infos.LastButtonFocus = buttonid

		for i, pi in ipairs(list) do
			if pi.ProfileID == playerInfo.ProfileID then
				SetSelectedPlayer(infos, i)

				break
			end
		end
	end
end

function DBPlayers_OnMuteButtonClicked(profileId, p1, p2)
	if p1 and p1.TriggerDirection ~= nil and p1.TriggerDirection ~= 0 then
		return
	end

	local playerInfo = AllPlayerInfos[profileId]

	if playerInfo == nil then
		return
	end

	_EngineFuncs[359](MAN_VOIP, playerInfo.IsMuted and "UnMutePlayer" or "MutePlayer", playerInfo.PeerID)

	local gamePlayersList = _EngineFuncs[357](MAN_PLAYER_INFO, "GetValidPlayerList")

	for playerId, _ in pairs(gamePlayersList) do
		local peerID = PID_GetPeerMaster(playerId)

		if profileId == _CScript.S0651046522142578137930410234985703984251(peerID) then
			local voipPlayersList = _EngineFuncs[357](MAN_VOIP, "GetVOIPPlayersList")

			if voipPlayersList[peerID] ~= nil and voipPlayersList[peerID].IsMuted == true then
				playerInfo.IsMuted = true
			else
				playerInfo.IsMuted = false
			end
		end
	end

	UpdatePlayerLine(playerInfo)
end

function DBPlayers_ConfirmationParams(messageId, cb, playerInfo)
	return {
		OnCancel = "DBPlayers_OnConfirmCancel",
		Id = "Players_Confirmation",
		ImageScale = 1.8,
		Message = LOC(messageId, playerInfo and playerInfo.Name or ""),
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		OnConfirm = cb,
		CallbacksParam = playerInfo.ProfileID
	}
end

function DBPlayers_OnConfirmCancel(playerInfo)
	DBPlayers_CloseAlternateDB = DBPlayers_AlternateDBOpened
end

function ComputeCanAskFriend(pi, relation)
	if DBPlayers_LastInvitationSent == pi.ProfileID then
		return false
	end

	if relation == 1 then
		return false
	end

	if relation == 2 then
		return false
	end

	return true
end

function DBPlayers_CanAskFriend(pi)
	if pi.CanAskFriend == nil then
		pi.CanAskFriend = false
	end

	if pi.Crossplay then
		if not pi.CrossplayRelationShipAsked then
			pi.CrossplayRelationShipAsked = true

			_EngineFuncs[82](pi.ProfileID, DBPlayers_CanAskFriendReport, pi.pid)
		end

		return pi.CanAskFriend
	end

	local relation = _CScript.S0690081910148001770672520234985703984251463252(pi.pid, pi.ProfileID)

	return ComputeCanAskFriend(pi, relation)
end

function DBPlayers_CanAskFriendReport(hasfailed, profileId, relationship)
	if hasFailed or profileId == nil then
		return
	end

	local playerInfo = AllPlayerInfos[profileId]

	if not playerInfo then
		return
	end

	playerInfo.CanAskFriend = ComputeCanAskFriend(playerInfo, relationship)

	UpdatePlayerLine(playerInfo)
end

DBPlayers_LastInvitationSent = nil
DBPlayers_LastInvitationEllapseTime = nil

function DBPlayers_UpdateLastInvit()
	if not DBPlayers_LastInvitationSent or not DBPlayers_LastInvitationEllapseTime then
		return
	end

	if DBPlayers_LastInvitationEllapseTime < _CScript.S09231836102136961342571202349857039() then
		DBPlayers_LastInvitationSent = nil
		DBPlayers_LastInvitationEllapseTime = nil
	end
end

function DBPlayers_OnFriendButtonClicked(profileId, p1)
	if p1 and p1.TriggerDirection ~= nil and p1.TriggerDirection ~= 0 then
		return
	end

	local playerInfo = AllPlayerInfos[profileId]

	if playerInfo == nil then
		return
	end

	if DBPlayers_Params.ConfirmDBInPlace then
		DBPlayers_AlternateDB = MDB_CreateConfirmation(DBPlayers_ConfirmationParams("MENU_ADD_TO_FRIENDS", "DBPlayers_OnAddFriendOK", playerInfo))
	else
		MDB_PushConfirmation(DBPlayers_ConfirmationParams("MENU_ADD_TO_FRIENDS", "DBPlayers_OnAddFriendOK", playerInfo))
	end
end

function DBPlayers_OnAddFriendOK(profileId)
	MDB_LockMenuOn("FriendRequest", true)

	local playerInfo = AllPlayerInfos[profileId]

	if playerInfo == nil then
		return
	end

	if playerInfo.Crossplay then
		_EngineFuncs[84](profileId, DBPlayers_RequestFriendshipCallback, playerInfo.pid)

		playerInfo.CanAskFriend = false

		UpdatePlayerLine(playerInfo)
	else
		_EngineFuncs[83](playerInfo.Name, DBPlayers_RequestFriendshipCallback)
	end

	DBPlayers_LastInvitationSent = playerInfo.ProfileID
	local params = {
		Id = "Players_Confirmation",
		Message = LOC("MENU_FRIENDREQUEST_INPROGRESS"),
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}

	if DBPlayers_Params.ConfirmDBInPlace then
		DBPlayers_AlternateDB = DBWait_CreateLayout(params)
		DBPlayers_AlternateDBOpened = false
	else
		MDB_PushWait(params)
	end
end

function DBPlayers_RequestFriendshipCallback(hasFailed, result)
	MDB_Remove("Players_Confirmation")

	local msgLocId = hasFailed and "MENU_FRIENDREQUEST_FAIL" or "MENU_FRIENDREQUEST_SUCCESS"
	local params = {
		OnConfirm = "DBPlayers_OnConfirmCancel",
		Id = "PlayerRequestReport",
		YesButtonText = "MENUSPEC_OK",
		Message = LOC(msgLocId),
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}

	if hasFailed then
		DBPlayers_LastInvitationSent = nil
	else
		DBPlayers_LastInvitationEllapseTime = _CScript.S09231836102136961342571202349857039() + 5000
	end

	if DBPlayers_Params.ConfirmDBInPlace then
		DBPlayers_AlternateDB = MDB_CreateConfirmation(params)
		DBPlayers_AlternateDBOpened = false
	else
		MDB_PushConfirmation(params)
	end

	MDB_LockMenuOn("FriendRequest", false)
end

function DBPlayers_OnReportButtonClicked(profileId, p1)
	if p1 and p1.TriggerDirection ~= nil and p1.TriggerDirection ~= 0 then
		return
	end

	local playerInfo = AllPlayerInfos[profileId]

	if playerInfo == nil then
		return
	end

	DBPlayers_LogOut("OnReportButtonClicked: " .. playerInfo.Name)

	local addParams = {
		ImageColor = Vector4(1, 1, 1, 0.4),
		TextOffset = Vector4(0, 8, 0, 0)
	}
	db = {
		SelectedId = "ButtonBack",
		Priority = 19,
		PlaySoundOnHover = "Play_UI_Menu_Button",
		Class = "TypeGroup_V",
		Id = "ReportDialogBox",
		Color = Vector4(0, 0, 0, 0),
		SubContents = {
			BuildLabelImageAndText(Media_BackTitle, playerInfo.Name, 1.5, {
				TextOffset = Vector4(0, 8, 0, 0)
			}),
			BuildButtonImageAndText("ButtonHarrassement", Media_ButtonRed, LOC("MENU_PLAYERS_HARASSEMENT"), "DBPlayers_OnReportHarassement", playerInfo.ProfileID, addParams),
			BuildButtonImageAndText("ButtonCheating", Media_ButtonOrange, LOC("MENU_PLAYERS_CHEATING"), "DBPlayers_OnReportCheating", playerInfo.ProfileID, addParams),
			BuildButtonImageAndText("ButtonInactivity", Media_ButtonViolet, LOC("MENU_PLAYERS_INACTIVITY"), "DBPlayers_OnReportInactivity", playerInfo.ProfileID, addParams),
			BuildButtonChevrons("ButtonBack", LOC("MENU_BACK"), "DBPlayers_OnReportExit")
		}
	}

	if DBPlayers_Params.ConfirmDBInPlace then
		for i = 2, 4 do
			db.SubContents[i].Callback.LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		end

		DBPlayers_AlternateDB = db
		DBPlayers_AlternateDBOpened = false
	else
		MDB_Push(db)
	end
end

function DBPlayers_OnReportExit()
	if DBPlayers_Params.ConfirmDBInPlace then
		DBPlayers_CloseAlternateDB = DBPlayers_AlternateDBOpened
	else
		MDB_Remove("ReportDialogBox")
	end
end

function DBPlayers_OnReportHarassement(profileId)
	local playerInfo = AllPlayerInfos[profileId]

	if playerInfo == nil then
		return
	end

	local params = DBPlayers_ConfirmationParams("MENU_REPORT_HARASSMENT", "DBPlayers_OnConfirmHarassement", playerInfo)

	if DBPlayers_Params.ConfirmDBInPlace then
		DBPlayers_AlternateDB = MDB_CreateConfirmation(params)
		DBPlayers_AlternateDBOpened = false
	else
		MDB_PushConfirmation(params)
	end
end

function DBPlayers_OnConfirmHarassement(profileId)
	local playerInfo = AllPlayerInfos[profileId]

	if playerInfo == nil then
		return
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Report_Player")
	DBPlayers_LogOut("Report Harassement" .. playerInfo.Name)
	DBPlayers_SendReport(playerInfo, 1, "MENU_REPORT_HARRASSEMENTSENT")
end

function DBPlayers_OnReportCheating(profileId)
	local playerInfo = AllPlayerInfos[profileId]

	if playerInfo == nil then
		return
	end

	local params = DBPlayers_ConfirmationParams("MENU_REPORT_CHEAT", "DBPlayers_OnConfirmCheating", playerInfo)

	if DBPlayers_Params.ConfirmDBInPlace then
		DBPlayers_AlternateDB = MDB_CreateConfirmation(params)
		DBPlayers_AlternateDBOpened = false
	else
		MDB_PushConfirmation(params)
	end
end

function DBPlayers_OnConfirmCheating(profileId)
	local playerInfo = AllPlayerInfos[profileId]

	if playerInfo == nil then
		return
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Report_Player")
	DBPlayers_LogOut("Report Cheating" .. playerInfo.Name)
	DBPlayers_SendReport(playerInfo, 2, "MENU_REPORT_CHEATINGSENT")
end

function DBPlayers_OnReportInactivity(profileId)
	local playerInfo = AllPlayerInfos[profileId]

	if playerInfo == nil then
		return
	end

	local params = DBPlayers_ConfirmationParams("MENU_REPORT_INACTIVITY", "DBPlayers_OnConfirmInactivity", playerInfo)

	if DBPlayers_Params.ConfirmDBInPlace then
		DBPlayers_AlternateDB = MDB_CreateConfirmation(params)
		DBPlayers_AlternateDBOpened = false
	else
		MDB_PushConfirmation(params)
	end
end

function DBPlayers_OnConfirmInactivity(profileId)
	local playerInfo = AllPlayerInfos[profileId]

	if playerInfo == nil then
		return
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Report_Player")
	DBPlayers_LogOut("Report Inactivity" .. playerInfo.Name)
	DBPlayers_SendReport(playerInfo, 3, "MENU_REPORT_INACTIVITYSENT")
end

function DBPlayers_SendReport(playerInfo, reportType, msg)
	local reportParams = {
		pln = playerInfo.Name,
		pid = playerInfo.pid,
		profileId = playerInfo.ProfileID,
		type = reportType
	}

	_EngineFuncs[132](Report_CB, reportParams)

	local params = {
		OnConfirm = "DBPlayers_OnReportExit",
		Id = "Players_Confirmation",
		YesButtonText = "MENUSPEC_OK",
		Message = LOC(msg),
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}

	if DBPlayers_Params.ConfirmDBInPlace then
		DBPlayers_AlternateDB = MDB_CreateConfirmation(params)
		DBPlayers_AlternateDBOpened = false
	else
		MDB_PushConfirmation(params)
	end
end

function Report_CB(err, res)
	_EngineFuncs[349]("Report_CB : Error = ", err, "Result = ", res)
end
