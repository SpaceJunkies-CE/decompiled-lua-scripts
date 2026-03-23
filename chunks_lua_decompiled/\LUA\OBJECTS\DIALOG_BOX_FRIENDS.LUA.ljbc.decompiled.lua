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

local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function DBFriends_Preload()
	ManNet = MEDIA_Preload(".\\LUA\\AI\\MAN_NET.LUA")
	Image_Background = MEDIA_Preload("./DATA/Assets/UI/Menus/MENU02/BigFondPlayer.psd")
	Image_BackgroundLineWhite = MEDIA_Preload("./DATA/Assets/UI/Menus/MENU02/BanFondTexteWhite.psd")
	Image_BackgroundFrame = MEDIA_Preload("./DATA/Assets/UI/Menus/MENU02/BigFondPlayerSimpleframe.png")
	Image_FriendSource = {
		steam = MEDIA_Preload("./DATA/Assets/UI/Menus/steam_logo_PNG.png"),
		oculus = MEDIA_Preload("./DATA/Assets/UI/Menus/Oculus_logo_PNG.png"),
		uplay = MEDIA_Preload("./DATA/Assets/UI/Menus/Club-logo.png")
	}
end

local DBFriends_List = {}

local function GetFriendInfo(index)
	if index > #DBFriends_List then
		return nil
	end

	return DBFriends_List[index]
end

local function GetFriendsList()
	DBFriends_List = _EngineFuncs[357](ManNet, "AllFriends")
	local invitations = _EngineFuncs[357](ManNet, "ReceivedInvitations")
	local filteredList = {}

	if IsPS4() then
		local hasOther = false
		local hasPSN = false

		for _, friend in ipairs(DBFriends_List) do
			if friend.IsDirectPSN then
				hasPSN = true
			else
				hasOther = true
			end
		end

		DBFriend_ShowOnlyPSNUsefull = hasOther and hasPSN

		if DBFriend_ShowOnlyPSNUsefull and DBFriend_ShowOnlyPSN then
			for _, friend in ipairs(DBFriends_List) do
				if friend.IsDirectPSN then
					table.insert(filteredList, friend)
				end
			end

			DBFriends_List = filteredList
		end
	end

	filteredList = {}

	if invitations then
		local invitPerPid = {}

		for _, invit in pairs(invitations) do
			invitPerPid[invit.UbiId] = invit
		end

		for _, friend in ipairs(DBFriends_List) do
			friend.JoinableSession = invitPerPid[friend.UbiId]

			if friend.JoinableSession then
				filteredList[#filteredList + 1] = friend
			end
		end
	end

	if DBFriends_Params.OnlyInvitations then
		DBFriends_List = filteredList
	end

	local filterNullName = false

	for _, playerInfo in ipairs(DBFriends_List) do
		if playerInfo.UplayName ~= nil then
			playerInfo.Name = playerInfo.UplayName
		end

		if playerInfo.Name == nil then
			filterNullName = true
		end
	end

	if filterNullName then
		local newList = {}

		for _, playerInfo in ipairs(DBFriends_List) do
			table.insert(newList, playerInfo)
		end

		DBFriends_List = newList
	end

	table.sort(DBFriends_List, function (x, y)
		if x.ProfileId ~= nil and y.ProfileId == nil then
			return true
		end

		if x.ProfileId == nil and y.ProfileId ~= nil then
			return false
		end

		if x.Status ~= y.Status then
			return x.Status < y.Status
		end

		return _EngineFuncs[28](x.Name) < _EngineFuncs[28](y.Name)
	end)
end

DBFriends_Params = nil

function DBFriends_Create(params)
	DBFriends_Params = params
	DBFriends_Params.LinePerPage = 3
	DBFriends_Params.CurrentPage = 0
	DBFriends_Params.NumPages = 0
	DBFriends_Params.UPlayIsHere = _CScript.S096204632302639148134476023498570398425146()
	DBFriends_Params.CanAcceptInvitation = _EngineFuncs[357](ManNet, "AcceptInvitationNotification")
	DBFriends_Params.CanSendInvitation = _EngineFuncs[357](ManNet, "CanSendInvitation")

	DBFriends_BuildLayout()

	DBFriends_Layout.NotUpdated = nil

	_EngineFuncs[377](274, "DBFriends_OnActionThatNeedRebuild")
	_EngineFuncs[377](275, "DBFriends_OnActionThatNeedRebuild")
	_EngineFuncs[377](276, "DBFriends_OnFriendsList_Changed")
	_EngineFuncs[377](267, "DBFriends_OnActionThatNeedRebuild")
	_EngineFuncs[377](268, "DBFriends_OnActionThatNeedRebuild")

	return DBFriends_Layout
end

function DBFriends_Destroy()
	DBFriends_Params = nil
	DBFriends_Layout = nil

	DBFriends_ClearLayout()
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "DBFriends_OnActionThatNeedRebuild")
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "DBFriends_OnFriendsList_Changed")
end

DBFriends_NeedRebuild = false

function DBFriends_Update()
	if DBFriends_TimerBeforeNeedRebuild then
		DBFriends_TimerBeforeNeedRebuild = DBFriends_TimerBeforeNeedRebuild - _CScript.S0920048163272665575829650234985703984()

		if DBFriends_TimerBeforeNeedRebuild < 0 then
			DBFriends_TimerBeforeNeedRebuild = nil
			DBFriends_NeedRebuild = true
		end
	end

	if DBFriends_NeedRebuild then
		DBFriends_NeedRebuild = false

		DBFriends_BuildLayout()
	else
		if DBFriends_FriendsListLayout then
			local refresh = DBFriend_UpdateInvitedFriends(DBFriends_FriendsListLayout)

			if DBFriend_UpdateProfileIds(DBFriends_FriendsListLayout) then
				DBFriends_BuildFriendPage(DBFriends_FriendsListLayout)

				refresh = true
			end

			if refresh then
				DBFriends_Layout.NotUpdated = true
			end
		end

		if DBFriends_FriendsListLayout and DBFriends_FriendsListLayout.NeedUpdate then
			DBFriends_FriendsListLayout.NeedUpdate = nil
			DBFriends_Layout.NotUpdated = true
		end
	end

	if DBFriends_Layout and DBFriends_Layout.NotUpdated then
		DBFriends_Layout.NotUpdated = nil

		return DBFriends_Layout
	end
end

function DBFriends_BuildInfoPanel(_textId)
	local mat = Matrix() * 1
	mat.T.x = -300
	mat.T.y = -350

	return {
		RoundBorderRadius = 20,
		Class = "TypeGroup",
		Color = Vector4(0.2, 0.2, 0.5, 1) * 0.9,
		EffectMatrix = mat,
		SubContents = {
			{
				Class = "TypeText",
				Scale = 0.7,
				ExtendBorder = _FFILocalFuncs[203]() * 40,
				Text = LOC(_textId)
			}
		}
	}
end

function DBFriends_BuildLayout()
	DBFriends_ClearLayout()

	local panelInfo = nil
	local titleId = "MENU_FRIENDS"

	if DBFriends_Params.OnlyInvitations then
		titleId = "MENU_INVITATIONS"

		DBFriends_BuildFriendsLayout()

		if not DBFriends_Params.CanAcceptInvitation then
			panelInfo = DBFriends_BuildInfoPanel("MENUSPEC_CannotJoinInReadyRoom")
		end
	else
		local canInvite, msgId = _EngineFuncs[359](ManNet, "NETMODE_CanInvite")

		DBFriends_BuildFriendsLayout(canInvite)

		if #DBFriends_List > 0 and msgId then
			panelInfo = DBFriends_BuildInfoPanel(msgId)
		end
	end

	local exitButton = nil

	if not DBFriends_Params.NoExitButton then
		local params, cb = nil

		if not DBFriends_Params.JoiningPlayer and DBFriends_Params.Callbacks then
			params = {
				Scale = 2,
				HAlign = "right",
				LuaIndex = DBFriends_Params.Callbacks.LuaIndex,
				OnClosed = DBFriends_Params.Callbacks.OnClosed
			}
			cb = "DBFriends_OnExit"
		end

		exitButton = BuildButtonChevrons("ButtonExit", LOC("GAME_EXIT"), cb, params, {
			Scale = 2,
			HAlign = "right"
		})
	end

	local scsc = {}

	if not DBFriends_Params.NoTitle then
		table.insert(scsc, {
			Class = "TypeGroup_H",
			SubContents = {
				BuildLabelImageAndText(Media_BackTitle, _EngineFuncs[28](LOC(titleId)), 1.4, {
					TextOffset = Vector4(0, 7, 0, 0),
					TextColor = Vector4(1, 0.89, 0.4, 0.8)
				}),
				BuildSeparator(800, 0)
			}
		})
	end

	table.insert(scsc, {
		Class = "TypeGroup",
		SubContents = {
			{
				Class = "TypeImage",
				Pow22 = true,
				Image = Image_Background,
				Scale2 = Vector2(1.5, 0.8),
				Color = Vector4(1, 1, 1, 0)
			},
			DBFriends_FriendsLayout
		}
	})

	if exitButton then
		table.insert(scsc, exitButton)
	end

	local sc = {}
	local matrixBackgroup = Matrix() * 1
	matrixBackgroup.T.z = -50
	local matrixBackframe = Matrix() * 1
	matrixBackframe.T.z = 10

	if not DBFriends_Params.NoBackground then
		table.insert(sc, {
			Class = "TypeImage",
			Pow22 = true,
			Image = Image_Background,
			Scale2 = Vector2(2, 1.1),
			EffectMatrix = matrixBackgroup
		})
		table.insert(sc, {
			Class = "TypeImage",
			Pow22 = true,
			Image = Image_BackgroundFrame,
			Color = Vector4(1, 1, 1, 1),
			Scale2 = Vector2(2, 1.1),
			EffectMatrix = matrixBackframe
		})
	end

	table.insert(sc, {
		Class = "TypeGroup_V",
		RoundBorderRadius = 35,
		ExtendBorder = Vector4(20, 20, 0, 0) * 2,
		SubContents = scsc
	})

	if panelInfo then
		table.insert(sc, panelInfo)
	end

	local oldMatrixOffset = Matrix()
	local oldMatrixOffset2D = nil

	if DBFriends_Layout ~= nil then
		oldMatrixOffset = DBFriends_Layout.MatrixOffset or Matrix()
		oldMatrixOffset2D = DBFriends_Layout.MatrixOffset2D
	end

	DBFriends_Layout = {
		Update = "DBFriends_Update",
		PlaySoundOnHover = "Play_UI_Menu_Button",
		Class = "TypeGroup",
		NotUpdated = true,
		SelectedId = "ButtonExit",
		Id = DBFriends_Params.Id or "DBFriends",
		Priority = DBFriends_Params.Priority or 15,
		MatrixOffset = oldMatrixOffset,
		MatrixOffset2D = oldMatrixOffset2D,
		SubContents = sc
	}

	if DBFriend_UseScrollView then
		DBFriends_Layout.Callback = {
			OnEndFocused = "DBFriends_OnEnd",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		}

		if DBFriends_Params.IdToSelect then
			DBFriends_Layout.TempParams = DBFriends_Layout.TempParams or {}
			DBFriends_Layout.TempParams.SetStaticId = DBFriends_Params.IdToSelect
		end
	end
end

function DBFriends_OnExit(param)
	if param and param.LuaIndex and param.OnClosed then
		_EngineFuncs[356](param.LuaIndex, param.OnClosed, {
			Id = DBFriends_Layout.Id
		})
	end
end

function DBFriends_OnEnd(inputs, staticId)
	if not IsPadMode or not staticId or not DBFriends_Params or not DBFriends_Params.Selected then
		return
	end

	DBFriends_Params.IdToSelect = nil
	result, command, profileId, index = DBFriends_SplitButtonName(staticId)

	if result and index ~= DBFriends_Params.Selected then
		local buttonName = DBFriends_BuildButtonName(command, DBFriends_List[DBFriends_Params.Selected].UbiId, DBFriends_Params.Selected)
		local stateLayout = DBFriends_FriendsListLayout.SubContents[DBFriends_Params.Selected].StateLayout
		local idToSelect = nil

		if stateLayout then
			DBTools_ParseContent(stateLayout, function (c)
				if idToSelect == buttonName then
					return false
				end

				if c.Class == "TypeButtonChevron" then
					idToSelect = c.Id

					return false
				end

				return true
			end)
		end

		DBFriends_Params.IdToSelect = idToSelect

		return {
			NewStaticId = idToSelect
		}
	end
end

function DBFriends_OnButtonGotFocus(param, buttonid)
	if not IsPadMode then
		return
	end

	DBFriends_SetSelected(param.Index)
end

function DBFriend_UpdateInvitedFriend(line)
	if not line.InvitationState then
		return false
	end

	if not line.ProfileId then
		return false
	end

	local isInvited, info = _EngineFuncs[357](ManNet, "GetPlayerInvitationInfo", line.ProfileId)

	if info == nil or info.State == line.InvitationState and info.SecondsLeft == line.InvitationTimeLeft then
		return false
	end

	line.InvitationState = info.State
	line.InvitationTimeLeft = info.SecondsLeft
	local text, color, bttext, btcallbackname = nil

	if info.State == "pending" then
		text = "INVITATIONSTATUS_Sending"
		color = Vector4(0, 0, 1, 1)
		bttext = "MENUSPEC_Cancel"
		btcallbackname = "DBFriends_OnInvitationStateCancel"
	elseif info.State == "waiting" then
		text = "INVITATIONSTATUS_WaitingAnswer"
		color = Vector4(0, 1, 0, 1)
		bttext = "MENUSPEC_Cancel"
		btcallbackname = "DBFriends_OnInvitationStateCancel"
	elseif info.State == "error" then
		text = "INVITATIONSTATUS_Error"
		color = Vector4(0.8, 0.2, 0.2, 1)
		bttext = "MENUSPEC_OK"
		btcallbackname = "DBFriends_OnInvitationStateOk"
	elseif info.State == "canceled" then
		text = "INVITATIONSTATUS_Canceled"
		color = Vector4(0.8, 0.2, 0.2, 1)
	elseif info.State == "accepted" then
		text = "INVITATIONSTATUS_Accepted"
		color = Vector4(0, 1, 0, 1)
		bttext = "MENUSPEC_OK"
		btcallbackname = "DBFriends_OnInvitationStateOk"
	else
		return false
	end

	if line.Index == DBFriends_Params.Selected then
		color = color * 2
	end

	line.StateText.Text = LOC(text) .. " (" .. tostring(info.SecondsLeft) .. ")"

	if bttext and line.StateButton then
		line.StateButton.Text = LOC(bttext)
		line.StateButton.Callback.FunctionName = btcallbackname
	else
		line.StateLayout.SubContents[2] = nil
		line.StateButton = nil
	end

	line.SubContents[1].Color = color

	return true
end

function DBFriend_UpdateInvitedFriends(layout)
	local refresh = false

	for i = 1, #layout.SubContents do
		local line = layout.SubContents[i]

		if DBFriend_UpdateInvitedFriend(line) then
			refresh = true
		end
	end

	return refresh
end

function DBFriend_UpdateProfileIds(layout)
	local refresh = false

	for i, line in ipairs(layout.SubContents) do
		local playerInfo = DBFriends_List[line.Index]

		if not playerInfo then
			return false
		end

		if playerInfo.ProfileId ~= line.ProfileId then
			refresh = true
		end
	end

	return refresh
end

DBFriend_UseScrollView = true
DBFriend_ShowOnlyPSN = false
DBFriend_ShowOnlyPSNUsefull = false

function DBFriends_ClearLayout()
	DBFriends_FriendsLayout = nil
	DBFriends_FriendsScrollListLayout = nil
	DBFriends_FriendsListLayout = nil
	DBFriends_FriendsListNavigationLayout = nil
end

function DBFriends_BuildFriendsLayout(canInvit)
	if canInvit == nil then
		-- Nothing
	end

	DBFriends_Params.CanInvit = canInvit
	DBFriends_FriendsListNavigationLayout = {
		Class = "TypeGroup_V",
		ExtendBorder = Vector4(20, 20, 0, 0),
		SubContents = {}
	}
	DBFriends_FriendsListLayout = {
		Class = "TypeGroup_V",
		ExtendBorder = Vector4(20, 20, 0, 0),
		SubContents = {}
	}

	GetFriendsList()

	DBFriends_FriendsLayout = {
		Class = "TypeGroup_H",
		SubContents = {}
	}
	DBFriends_FriendsScrollListLayout = nil
	DBFriend_UseScrollView = true

	if DBFriend_UseScrollView then
		DBFriends_FriendsLayout.Class = "TypeGroup_V"
		DBFriends_FriendsScrollListLayout = {
			Height = 440,
			Class = "TypeScrollView",
			Width = 1040,
			CannotBeSelectedId = true,
			VOffset = DBFriends_Params.ScrollOffset or 0,
			SubContents = {
				DBFriends_FriendsListLayout
			},
			Callback = {
				FunctionName = "DBFriends_OnScrollList",
				LuaIndex = _CScript.S03770792633994897650922102349857039842514()
			}
		}

		if IsPS4() and DBFriend_ShowOnlyPSNUsefull then
			local checkbox = {
				HAlign = "left",
				Class = "TypeGroup_H",
				SubContents = {
					{
						Class = "TypeButton",
						Scale = 0.7,
						Id = "OnlyPSNButton",
						HoverFXAmplitude = 0,
						Checked = DBFriend_ShowOnlyPSN,
						Color = Vector4(1, 1, 1, 1) / 2,
						ColorCheckbox = Vector4(1, 1, 1, 1) * 0.9,
						ColorBackground = Vector4(0, 0, 0, 0),
						ExtendBorder = Vector4(20, 0, 0, 0),
						CheckboxSize = Vector4(28, 28, 0, 0),
						Text = LOC("MENU_ONLY_PSN"),
						Callback = {
							FunctionName = "OnClickOnlyPSN",
							LuaIndex = _CScript.S03770792633994897650922102349857039842514()
						}
					}
				}
			}

			table.insert(DBFriends_FriendsLayout.SubContents, checkbox)
		end

		table.insert(DBFriends_FriendsLayout.SubContents, DBFriends_FriendsScrollListLayout)

		if IsPadMode and INPUT_IsVR() then
			DBFriends_Params.Selected = DBFriends_Params.Selected or 1
		end
	else
		DBFriends_FriendsListLayout.Height = 440

		table.insert(DBFriends_FriendsLayout.SubContents, DBFriends_FriendsListNavigationLayout)
		table.insert(DBFriends_FriendsLayout.SubContents, DBFriends_FriendsListLayout)
	end

	DBFriends_Params.NumPages = math.ceil(#DBFriends_List / DBFriends_Params.LinePerPage)

	DBFriends_UpdateFriendsListNavigation()
	DBFriends_BuildFriendPage(DBFriends_FriendsListLayout)
end

function OnClickOnlyPSN(p1, p2)
	DBFriend_ShowOnlyPSN = not DBFriend_ShowOnlyPSN
	DBFriends_NeedRebuild = true
end

function DBFriends_OnScrollList(userParam, scrollParam)
	if not DBFriend_UseScrollView then
		return
	end

	if DBFriends_FriendsScrollListLayout == nil or scrollParam == nil then
		return
	end

	if DBFriends_Params.ScrollOffset == nil then
		DBFriends_Params.ScrollOffset = 0
	end

	if IsPadMode then
		if DBFriends_Params.Selected then
			if scrollParam.JustUp and DBFriends_Params.Selected > 1 then
				DBFriends_SetSelected(DBFriends_Params.Selected - 1, scrollParam.VScrollInfo, DBFriends_FriendsScrollListLayout)
			end

			if scrollParam.JustDown and DBFriends_Params.Selected < DBFriends_Params.Number then
				DBFriends_SetSelected(DBFriends_Params.Selected + 1, scrollParam.VScrollInfo, DBFriends_FriendsScrollListLayout)
			end
		elseif scrollParam.DecalY then
			DBFriends_Params.ScrollOffset = math.min(math.max(0, DBFriends_Params.ScrollOffset + scrollParam.DecalY), 1)
			DBFriends_NeedRebuild = true
		end

		if scrollParam.IsCaptured and scrollParam.Y then
			DBFriends_Params.ScrollOffset = scrollParam.Y
			DBFriends_NeedRebuild = true
		end
	else
		if scrollParam.Y then
			DBFriends_Params.ScrollOffset = scrollParam.Y
		end

		if scrollParam.DecalY then
			DBFriends_Params.ScrollOffset = math.min(math.max(0, DBFriends_Params.ScrollOffset + scrollParam.DecalY), 1)
		end

		DBFriends_NeedRebuild = true
	end
end

function DBFriends_SetSelected(index, scrollInfo, layout)
	if not IsPadMode then
		return
	end

	if INPUT_IsNoVR() then
		return
	end

	DBFriends_Params.Selected = index

	if scrollInfo ~= nil then
		local number = DBFriends_Params.Number
		local height = scrollInfo.size + scrollInfo.inrange
		local heightperline = height / number
		local ymin = (index - 1) * heightperline
		local ymax = index * heightperline
		local offset = layout.VOffset * scrollInfo.inrange

		if ymax > offset + scrollInfo.size then
			offset = ymax - scrollInfo.size
			DBFriends_Params.ScrollOffset = offset / scrollInfo.inrange
		elseif ymin < offset then
			offset = ymin
			DBFriends_Params.ScrollOffset = offset / scrollInfo.inrange
		end
	end

	DBFriends_NeedRebuild = true
end

local function GetPresenceStatusName(status)
	local textId = "PRESENCESTATUS_Unknown"

	if status == 0 then
		textId = "PRESENCESTATUS_InGame"
	end

	if status == 1 then
		textId = "PRESENCESTATUS_Online"
	end

	if status == 2 then
		textId = "PRESENCESTATUS_Away"
	end

	if status == 3 then
		textId = "PRESENCESTATUS_Offline"
	end

	return LOC(textId)
end

local function GetColorFromPresenceStatus(status)
	if status == 0 then
		return Vector4(0, 0, 1, 1)
	end

	if status == 1 then
		return Vector4(0.7, 0.2, 0.7, 1)
	end

	if status == 2 then
		return Vector4(0.3, 0.3, 0.3, 1)
	end

	if status == 3 then
		return Vector4(0.3, 0.3, 0.3, 1)
	end

	return Vector4(0.3, 0.3, 0.3, 1)
end

local function IsInvitable(playerInfo)
	if playerInfo.Status == 3 then
		return false
	end

	return true
end

local function GetLineColor(playerInfo, isInGame, isInvited, hasInvited)
	if not playerInfo.ProfileId then
		return Vector4(1, 0, 0, 1)
	end

	if hasInvited then
		return Vector4(0, 0.7, 1, 1)
	end

	if isInGame then
		return Vector4(0.7, 0.8, 1, 1)
	end

	return GetColorFromPresenceStatus(playerInfo.Status)
end

function DBFriends_BuildLine_PlayerInfo(playerInfo)
	return {
		{
			Class = "TypeText",
			Scale = 0.5,
			Text = GetPresenceStatusName(playerInfo.Status)
		}
	}
end

function DBFriends_BuildButtonName(command, profileId, index)
	return "Button" .. command .. ":" .. profileId .. ":" .. index
end

function DBFriends_SplitButtonName(name)
	if name:sub(1, 6) == "Button" then
		local index = name:find(":")

		if index ~= nil then
			local command = name:sub(7, index - 1)
			local subname = name:sub(index + 1)
			index = subname:find(":")

			if index ~= nil then
				return true, command, subname:sub(1, index - 1), tonumber(subname:sub(index + 1))
			end
		end
	end

	return false
end

local function DBFriends_BuildButton(command, text, callback, index, playerInfo)
	local name = DBFriends_BuildButtonName(command, playerInfo.UbiId, index)
	local params = {
		Index = index,
		UbiId = playerInfo.UbiId,
		Name = playerInfo.Name,
		JoinableSession = playerInfo.JoinableSession
	}
	local button = BuildButtonChevrons(name, LOC(text), callback, params, {
		Scale = 0.7
	})
	button.NavLeftId = "nonav"
	button.NavRightId = "nonav"

	if IsPadMode then
		button.Callback.OnGotStaticFocus = "DBFriends_OnButtonGotFocus"
	end

	return button
end

function DBFriends_LineForNoProfileId(friendIndex, playerInfo)
	local info = {
		{
			Class = "TypeText",
			Scale = 0.5,
			Text = LOC("PRESENCESTATUS_NoGameProfile")
		}
	}
	local state = nil

	if DBFriends_Params.CanInvit and playerInfo.UbiId then
		if _EngineFuncs[359](ManNet, "UPlayInvitationAlreadySent", playerInfo.UbiId) then
			table.insert(info, {
				Class = "TypeText",
				Scale = 0.5,
				Text = ", " .. LOC("NET_UPLAYINVITATION_AlreadySent")
			})
		else
			state = DBFriends_BuildButton("Invite", "NET_UPLAYINVITATION", "DBFriends_OnInvite", friendIndex, playerInfo)
		end
	end

	return info, state
end

function DBFriends_BuildLine(playerListLayout, friendIndex, playerInfo, playerJoined)
	local isInGame = false
	local hasInvited = false
	local isInvited = false

	if playerInfo.ProfileId then
		isInGame = playerJoined[playerInfo.ProfileId]
		hasInvited = playerInfo.JoinableSession ~= nil
		isInvited = _EngineFuncs[357](ManNet, "IsPlayerInvited", playerInfo.ProfileId)
	end

	local color = GetLineColor(playerInfo, isInGame, isInvited, hasInvited)

	if friendIndex == DBFriends_Params.Selected then
		color = color * 2
	end

	local stateLayout, stateText, stateButton, playerInfoLayout = nil

	if not playerInfo.ProfileId then
		playerInfoLayout, stateLayout = DBFriends_LineForNoProfileId(friendIndex, playerInfo)
	elseif isInGame then
		isInvited = false
		playerInfoLayout = {
			{
				Class = "TypeText",
				Scale = 0.5,
				Text = LOC("PRESENCESTATUS_InLobbyWithYou")
			}
		}
	elseif hasInvited then
		isInvited = false
		stateLayout = {
			Class = "TypeGroup_H",
			SubContents = {}
		}
		local btJoin = nil

		if DBFriends_Params.CanAcceptInvitation then
			btJoin = DBFriends_BuildButton("Join", "NET_JOIN", "DBFriends_OnJoin", friendIndex, playerInfo)

			table.insert(stateLayout.SubContents, btJoin)
			table.insert(stateLayout.SubContents, BuildSeparator(20, 10))
		end

		local btRefuse = DBFriends_BuildButton("Refuse", "NET_REJECTINVITATION", "DBFriends_OnReject", friendIndex, playerInfo)

		if btJoin then
			btRefuse.NavLeftId = btJoin.Id
			btJoin.NavRightId = btRefuse.Id
		end

		table.insert(stateLayout.SubContents, btRefuse)

		playerInfoLayout = DBFriends_BuildLine_PlayerInfo(playerInfo)
	elseif not DBFriends_Params.CanInvit then
		isInvited = false
		playerInfoLayout = DBFriends_BuildLine_PlayerInfo(playerInfo)
	elseif isInvited then
		local btState = DBFriends_BuildButton("State", "MENUSPEC_OK", "DBFriends_OnInvitationStateOk", friendIndex, playerInfo)
		stateLayout = {
			Class = "TypeGroup_V",
			SubContents = {
				{
					Text = "???",
					Class = "TypeText",
					Scale = 0.8
				},
				btState
			}
		}
		stateText = stateLayout.SubContents[1]
		stateButton = stateLayout.SubContents[2]
		playerInfoLayout = DBFriends_BuildLine_PlayerInfo(playerInfo)
	else
		if DBFriends_Params.CanSendInvitation and IsInvitable(playerInfo) then
			stateLayout = DBFriends_BuildButton("Invite", "NET_INVITE", "DBFriends_OnInvite", friendIndex, playerInfo)
		end

		playerInfoLayout = DBFriends_BuildLine_PlayerInfo(playerInfo)
	end

	if stateLayout then
		stateLayout.HAlign = "right"
		stateLayout.GridColumn = 2
	end

	table.insert(playerInfoLayout, 1, BuildSeparator(50, 10))

	local playerName = playerInfo.Name
	local otherName = nil
	local source = "none"
	local image = nil

	if IsPS4() then
		if playerInfo.Source == "psn" then
			if playerInfo.OtherId then
				playerName = playerInfo.OtherUserName
			else
				image = "uplay"
				playerName = playerInfo.OtherUserName
				otherName = playerInfo.UplayName
			end
		else
			image = "uplay"
			playerName = playerInfo.UplayName
		end
	else
		source = playerInfo.Source

		if source == "steam" or source == "oculus" then
			image = source
			playerName = playerInfo.UplayName
			otherName = playerInfo.OtherUserName
		end

		if source == "psn" then
			otherName = playerInfo.UplayName
			playerName = playerInfo.OtherUserName
			image = "uplay"
		end
	end

	local playerSubContent = {}

	table.insert(playerSubContent, {
		Class = "TypeText",
		Text = playerName,
		Scale = DLGPARAMS_PlayerNameSize
	})

	local otherNameSC = {}

	if otherName then
		table.insert(otherNameSC, BuildSeparator(50, 10))
		table.insert(otherNameSC, {
			Class = "TypeText",
			Scale = 0.5,
			Text = otherName,
			Color = Vector4(1, 1, 1, 1) * 0.8
		})
	end

	if image and Image_FriendSource[image] then
		if otherName then
			table.insert(otherNameSC, BuildSeparator(30, 10))
		else
			table.insert(otherNameSC, BuildSeparator(50, 10))
		end

		table.insert(otherNameSC, {
			Class = "TypeImage",
			Pow22 = true,
			Scale = 0.25,
			Image = Image_FriendSource[image]
		})
	end

	if #otherNameSC > 0 then
		table.insert(playerSubContent, {
			Class = "TypeGroup_H",
			SubContents = otherNameSC
		})
	end

	table.insert(playerSubContent, {
		Class = "TypeGroup_H",
		SubContents = playerInfoLayout
	})

	local PlayerLineLayout = {
		Class = "TypeGroup",
		Width = 980,
		Index = friendIndex,
		ProfileId = playerInfo.ProfileId,
		UbiId = playerInfo.UbiId,
		StateLayout = stateLayout,
		StateText = stateText,
		StateButton = stateButton,
		SubContents = {
			{
				Class = "TypeImage",
				Pow22 = true,
				Image = Image_BackgroundLineWhite,
				Color = color,
				Scale2 = Vector2(1.7, 2.5)
			},
			{
				HAlign = "left",
				HAlignContent = "left",
				Class = "TypeGroup_V",
				ExtendBorder = Vector4(50, 0, 0, 0),
				SubContents = playerSubContent
			},
			stateLayout or BuildSeparator(10, 10)
		}
	}

	table.insert(playerListLayout.SubContents, PlayerLineLayout)

	if isInvited then
		PlayerLineLayout.InvitationState = "none"

		DBFriend_UpdateInvitedFriend(PlayerLineLayout)
	end
end

function DBFriends_BuildFriendPage(layout)
	if DBFriends_Params.JoiningPlayer then
		local text = LOC("NET_JOININGPLAYER", DBFriends_Params.JoiningPlayer)
		layout.Height = nil
		layout.SubContents = {
			{
				Class = "TypeText",
				ExtendBorder = Vector4(20, 20, 0, 0),
				Text = text,
				Color = Vector4(1, 1, 1, 1)
			}
		}

		return
	end

	if #DBFriends_List == 0 then
		local textId = DBFriends_Params.OnlyInvitations and "NET_NOINVITATIONS" or "NET_NOFRIENDS"
		layout.Height = nil
		layout.SubContents = {
			{
				Class = "TypeText",
				ExtendBorder = Vector4(20, 20, 0, 0),
				Text = LOC(textId),
				Color = Vector4(1, 1, 1, 1)
			}
		}

		return
	end

	local first = DBFriends_Params.CurrentPage * DBFriends_Params.LinePerPage + 1

	if first > #DBFriends_List then
		DBFriends_OnPreviousPage()

		return
	end

	local playerInGame = {}
	local gamePlayersList = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayerList")

	for playerID, playerInfo in pairs(gamePlayersList) do
		if playerInfo ~= nil then
			local peerID = PID_GetPeerMaster(playerID)

			if peerID ~= nil then
				local profileId = _CScript.S0651046522142578137930410234985703984251(peerID)

				if profileId then
					_EngineFuncs[356](ManNet, "EndCurrentStateOfPendingInvitation", profileId)

					playerInGame[profileId] = playerInfo.Name or "..."
				end
			end
		end
	end

	layout.SubContents = {}
	local last = math.min(first + DBFriends_Params.LinePerPage - 1, #DBFriends_List)

	if DBFriend_UseScrollView then
		first = 1
		last = #DBFriends_List
		DBFriends_Params.Number = #DBFriends_List
	end

	for i = first, last do
		DBFriends_BuildLine(layout, i, DBFriends_List[i], playerInGame)
	end
end

function DBFriends_UpdateFriendsListNavigation()
	local sc = {}

	if DBFriends_Params.NumPages > 1 then
		sc = {
			BuildButtonFirst("DBFriends_OnFirstPage"),
			BuildButtonPrevious("DBFriends_OnPreviousPage"),
			BuildSeparator(10, 200),
			BuildButtonNext("DBFriends_OnNextPage"),
			BuildButtonLast("DBFriends_OnLastPage")
		}
		sc[1].Visible = DBFriends_Params.CurrentPage > 0
		sc[2].Visible = DBFriends_Params.CurrentPage > 0
		sc[4].Visible = DBFriends_Params.CurrentPage < DBFriends_Params.NumPages - 1
		sc[5].Visible = DBFriends_Params.CurrentPage < DBFriends_Params.NumPages - 1
	end

	DBFriends_FriendsListNavigationLayout.SubContents = sc
end

function DBFriends_OnPreviousPage()
	if DBFriends_Params.CurrentPage > 0 then
		DBFriends_Params.CurrentPage = DBFriends_Params.CurrentPage - 1
		DBFriends_NeedRebuild = true
	end
end

function DBFriends_OnNextPage()
	if DBFriends_Params.CurrentPage < DBFriends_Params.NumPages - 1 then
		DBFriends_Params.CurrentPage = DBFriends_Params.CurrentPage + 1
		DBFriends_NeedRebuild = true
	end
end

function DBFriends_OnFirstPage()
	DBFriends_Params.CurrentPage = 0
	DBFriends_NeedRebuild = true
end

function DBFriends_OnLastPage()
	DBFriends_Params.CurrentPage = DBFriends_Params.NumPages - 1
	DBFriends_NeedRebuild = true
end

function DBFriends_OnJoin(params, p1)
	if p1 and p1.TriggerDirection ~= nil and p1.TriggerDirection ~= 0 then
		return
	end

	if not params then
		return
	end

	local jp = params.JoinableSession

	if not jp then
		return
	end

	local numpeers = _CScript.S06480850196831883486609502349857039()

	if numpeers > 1 then
		params = {
			OnCancel = "OnLeaveOthersCancel",
			OnConfirm = "OnLeaveOthersConfirm",
			Id = "ManNet_Confirmation",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
			CallbacksParam = jp,
			Message = LOC("NET_LEAVEOTHERPLAYER")
		}

		MDB_PushConfirmation(params)
	else
		OnLeaveOthersConfirm(jp)
	end
end

function OnLeaveOthersCancel()
	return
end

function OnLeaveOthersConfirm(params)
	_EngineFuncs[102](params.sessionId, params.profileId, DBFriends_OnJoinReport)

	DBFriends_Params.JoiningPlayer = params.senderName
	DBFriends_NeedRebuild = true
end

function DBFriends_OnJoinReport(err, result)
	DBFriends_Params.JoiningPlayer = nil

	if not err then
		_EngineFuncs[359](ManNet, "NET_BeforeTryToJoinPlayer")
	else
		local msgId = "SERVERERROR_xx"
		local txtAdd = ""

		if err.errCode == 27 then
			msgId = "SERVERERROR_27"
		elseif err.errCode == 32 then
			msgId = "SERVERERROR_32"
		else
			txtAdd = " (" .. tostring(err.errCode) .. ")"
		end

		params = {
			OnConfirm = "OnLeaveOthersCancel",
			Id = "JoinReportError",
			YesButtonText = "MENUSPEC_OK",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
			Message = LOC(msgId) .. txtAdd
		}

		MDB_PushConfirmation(params)
	end
end

function DBFriends_OnReject(params, p1)
	if p1 and p1.TriggerDirection ~= nil and p1.TriggerDirection ~= 0 then
		return
	end

	_EngineFuncs[356](ManNet, "OnInvitationRequestCancel", {
		profileId = params.JoinableSession.profileId
	})
end

function DBFriends_OnInvite(params, p1)
	if p1 and p1.TriggerDirection ~= nil and p1.TriggerDirection ~= 0 then
		return
	end

	info = GetFriendInfo(params.Index)

	if info then
		local params = {
			TimeOut = 300,
			Name = info.Name,
			UbiId = info.UbiId,
			ProfileId = info.ProfileId,
			OtherId = info.OtherId,
			OtherUserName = info.OtherUserName
		}

		_EngineFuncs[359](ManNet, "SendInvitation", params)
	end
end

function DBFriends_OnInvitationStateOk(params, p1)
	if p1 and p1.TriggerDirection ~= nil and p1.TriggerDirection ~= 0 then
		return
	end

	info = GetFriendInfo(params.Index)

	if not info then
		return
	end

	_EngineFuncs[359](ManNet, "EndCurrentStateOfPendingInvitation", info.ProfileId)
end

function DBFriends_OnInvitationStateCancel(params, p1)
	if p1 and p1.TriggerDirection ~= nil and p1.TriggerDirection ~= 0 then
		return
	end

	local info = GetFriendInfo(params.Index)

	if info == nil then
		return
	end

	_EngineFuncs[359](ManNet, "CancelPendingInvitation", info.ProfileId)
end

function DBFriends_OnActionThatNeedRebuild()
	DBFriends_TimerBeforeNeedRebuild = 60
end

function DBFriends_OnFriendsList_Changed(listName)
	DBFriends_TimerBeforeNeedRebuild = 500
end
