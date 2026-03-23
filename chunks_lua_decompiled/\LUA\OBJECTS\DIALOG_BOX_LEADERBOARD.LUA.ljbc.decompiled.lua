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

function DBLeaderboard_Preload()
	LUA_ManSave = MEDIA_Preload(".\\LUA\\AI\\MAN_SAVE.LUA")

	DBLeaderboard_TabItem.Preload(DBLeaderboard_TabItem)

	Image_Background = MEDIA_Preload("./DATA/Assets/UI/Menus/MENU02/BigFondPlayer2.psd")
	Image_BackgroundFrame = MEDIA_Preload("./DATA/Assets/UI/Menus/MENU02/BigFondPlayerSimpleframe.png")
	Image_BackgroundLine = MEDIA_Preload("./DATA/Assets/UI/Menus/MENU02/BanFondTexte.psd")
	Image_Winner = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusWinner.png")
	Icon_PC = MEDIA_Preload("./DATA/Assets/UI/CrossPlatformIcon.png")
end

function DBLeaderboard_CreateLayout(params)
	local id = params and params.Id or DBLeaderboard_Layout and DBLeaderboard_Layout.Id or "DlgLeaderboard"
	local prio = params and params.Priority or DBLeaderboard_Layout and DBLeaderboard_Layout.Priority or 13
	DBLeaderboard_TabLayout = DBLeaderboard_TabItem.GetContent(DBLeaderboard_TabItem)
	result = {
		SelectedId = "ButtonExit",
		PlaySoundOnHover = "Play_UI_Menu_Button",
		Class = "TypeGroup",
		Id = id,
		Priority = prio,
		MatrixOffset = _FFILocalFuncs[147](Vector4(1, 1, 1, 1)),
		Callback = {
			DoStaticScrollInput = "DBLeaderboard_DoStaticScrollInput",
			DoStaticInput = "DBLeaderboard_DoStaticInput"
		},
		SubContents = {
			{
				Class = "TypeImage",
				Pow22 = true,
				Image = Image_Background,
				Scale2 = Vector2(1.8, 1)
			},
			{
				Class = "TypeImage",
				Pow22 = true,
				Image = Image_BackgroundFrame,
				Color = Vector4(1, 1, 1, 1),
				Scale2 = Vector2(1.8, 1)
			},
			{
				Class = "TypeGroup_V",
				RoundBorderRadius = 35,
				ExtendBorder = Vector4(20, 20, 0, 0) * 2,
				SubContents = {
					{
						Class = "TypeGroup_H",
						SubContents = {
							BuildLabelImageAndText(Media_BackTitle, LOC("MENUSPEC_LEADERBOARD"), 1.4, {
								TextOffset = Vector4(0, 0, 0, 0),
								TextColor = Vector4(1, 0.89, 0.4, 0.8)
							}),
							BuildSeparator(800, 0)
						}
					},
					DBLeaderboard_TabLayout,
					BuildButtonChevrons("ButtonExit", LOC("MENU_BACK"), "DBLeaderboard_OnExit", nil, {
						Scale = 1.3,
						HAlign = "right",
						NavRightId = "nonav"
					})
				}
			}
		}
	}

	return result
end

function DBLeaderboard_DoStaticInput(id, dir, inputs)
	return DBLeaderboard_DoNav(DBLeaderboard_TabItem, id, dir, inputs)
end

function DBLeaderboard_DoStaticScrollInput(scroll)
	return DBLeaderboard_DoScroll(DBLeaderboard_TabItem, scroll)
end

function DBLeaderboard_Create(params)
	DBLeaderboard_Init()

	DBLeaderboard_Callbacks = params.Callbacks
	DBLeaderboard_Layout = DBLeaderboard_CreateLayout(params)
	DBLeaderboard_Layout.Update = "DBLeaderboard_Update"

	return DBLeaderboard_Layout
end

function DBLeaderboard_Destroy()
	DBLeaderboard_Layout = nil
	DBLeaderboard_TabLayout = {}
	DBLeaderboard_Callbacks = {}
end

function DBLeaderboard_Update(db)
	DBLeaderboard_TabItem.UpdateContent(DBLeaderboard_TabItem)

	return DBLeaderboard_Layout
end

DBLeaderboard_Callbacks = {}

function DBLeaderboard_OnExit(userParams, params)
	if params and params.TriggerDirection ~= nil and params.TriggerDirection ~= 0 then
		return
	end

	local cb = DBLeaderboard_Callbacks

	if cb and cb.LuaIndex and cb.OnClosed then
		_EngineFuncs[356](cb.LuaIndex, cb.OnClosed, {
			DialogResult = "OK",
			Id = DBLeaderboard_Layout.Id,
			Callbacks = cb.ChainedCallbacks
		})
	end
end

DBLeaderboard_TabItem = {
	StickScrollSpeedInit = 0.02,
	StickScrollSpeed = 0.02,
	StickScrollDir = 0,
	StickScrollAccu = 0,
	Preload = function (this)
		this.LUA_ManCard = MEDIA_Preload(".\\LUA\\AI\\MAN_CARD.LUA")
	end,
	BuildFilterButton = function (param, textId)
		return BuildButtonChevrons("LB_Filter" .. param, _EngineFuncs[28](LOC(textId)), nil, nil, {
			Scale = 0.8
		})
	end,
	GetContent = function (this)
		this.PlayerCard = {
			Class = "TypeGroup",
			Id = "PlayerCard",
			Callback = {
				Param = "User",
				FunctionName = "DBLeaderboard_OnMe"
			},
			SubContents = {
				{
					Class = "TypeImage",
					Scale = 0.5
				}
			}
		}
		this.PlayerList = {
			Class = "TypeGroup_V",
			Height = 300,
			Width = 700,
			SubContents = {}
		}
		this.ErrorSubContent = {
			{
				Class = "TypeGroup",
				Height = 300,
				Width = 640,
				SubContents = {
					{
						Class = "TypeText",
						Scale = 0.6,
						Text = LOC("NO_CONNECTION_TO_UBISERVICES")
					}
				}
			}
		}
		this.DataErrorSubContent = {
			{
				Class = "TypeGroup",
				Height = 300,
				Width = 640,
				SubContents = {
					{
						Class = "TypeText",
						Scale = 0.6,
						Text = LOC("SERVERERROR_xx")
					}
				}
			}
		}
		this.WaitRequestSubContent = {
			{
				Class = "TypeGroup",
				Height = 300,
				Width = 640,
				SubContents = {
					{
						Class = "TypeText",
						Scale = 0.6,
						Text = LOC("WAITING_SERVER_RESPONSE")
					}
				}
			}
		}
		this.NoFriendsSubContent = {
			{
				Class = "TypeGroup",
				Height = 300,
				Width = 640,
				SubContents = {
					{
						Class = "TypeText",
						Text = LOC("NET_NOFRIENDS")
					}
				}
			}
		}
		this.FilterAllButton = this.BuildFilterButton("All", "MENU_ALL_PLAYERS")
		this.FilterFriendsButton = this.BuildFilterButton("Friends", "MENU_ONLY_FRIENDS")
		this.FilterTop5 = this.BuildFilterButton("Top5", "MENU_TOP5")

		if IsPS4() then
			this.FilterAllPlatformButton = this.BuildFilterButton("AllPlatform", "MENU_ALL_PLATFORMS")
			this.FilterOnlyPSNButton = this.BuildFilterButton("PSN", "MENU_ONLY_PSN")
		end

		local fbsc = {
			this.FilterAllButton,
			{
				Class = "TypeGroup",
				Height = 20
			},
			this.FilterFriendsButton,
			{
				Class = "TypeGroup",
				Height = 20
			},
			this.FilterTop5
		}
		local fbscbottom = {
			Class = "TypeGroup",
			Height = 200
		}

		if this.FilterAllPlatformButton ~= nil then
			table.insert(fbsc, {
				Class = "TypeGroup",
				Height = 50
			})
			table.insert(fbsc, this.FilterAllPlatformButton)

			fbscbottom.Height = fbscbottom.Height - 70
		end

		if this.FilterOnlyPSNButton ~= nil then
			table.insert(fbsc, {
				Class = "TypeGroup",
				Height = 20
			})
			table.insert(fbsc, this.FilterOnlyPSNButton)

			fbscbottom.Height = fbscbottom.Height - 40
		end

		table.insert(fbsc, fbscbottom)

		this.FilterButtons = {
			Class = "TypeGroup_H",
			SubContents = {
				{
					Class = "TypeGroup_V",
					Width = 350,
					HAlignContent = "right",
					SubContents = fbsc
				},
				{
					Class = "TypeGroup",
					Width = 100
				}
			}
		}
		this.NavButtons = {
			Class = "TypeGroup_V",
			SubContents = {
				DBLeaderboard_ButtonFirst,
				DBLeaderboard_ButtonPrevious,
				BuildSeparator(10, 100),
				DBLeaderboard_ButtonNext,
				DBLeaderboard_ButtonLast
			}
		}
		this.NoErrorSubContent = {
			{
				Class = "TypeGroup",
				Height = 40
			},
			{
				Class = "TypeGroup_H",
				SubContents = {
					this.FilterButtons,
					{
						Class = "TypeGroup_V",
						HAlignContent = "left",
						SubContents = {
							{
								Class = "TypeGroup_H",
								SubContents = {
									this.PlayerList,
									this.NavButtons
								}
							},
							BuildSeparator(10, 50),
							this.PlayerCard
						}
					}
				}
			}
		}
		local sc = nil

		if DBLeaderboard_Data.ServerError then
			sc = this.ErrorSubContent
		else
			DBLeaderboard_Data.RefreshPlayersPageLayout = true
			sc = this.NoErrorSubContent
		end

		this.Layout = {
			Class = "TypeGroup_V",
			RoundBorderRadius = 10,
			ExtendBorder = Vector4(20, 20, 0, 0) * 1,
			SubContents = sc
		}

		return this.Layout
	end,
	PlayerCardEnabled = function (this)
		if DBLeaderboard_Filter == "Top5" then
			return false
		end

		if DBLeaderboard_Data.PlayerIndex == 0 then
			return false
		end

		return not DBLeaderboard_IsVisible(DBLeaderboard_Data.PlayerIndex)
	end,
	UpdateNavigationButtons = function (this)
		local enable = DBLeaderboard_Data.Current ~= nil and DBLeaderboard_Data.Current.Page > 1
		DBLeaderboard_ButtonFirst.Visible = enable
		DBLeaderboard_ButtonPrevious.Visible = enable
		enable = DBLeaderboard_Data.Current ~= nil and DBLeaderboard_Data.Current.Page < DBLeaderboard_Data.NumPages
		DBLeaderboard_ButtonNext.Visible = enable
		DBLeaderboard_ButtonLast.Visible = enable
		this.PlayerCard.Callback = nil

		if this:PlayerCardEnabled() then
			this.PlayerCard.Callback = {
				Param = "User",
				FunctionName = "DBLeaderboard_OnMe"
			}
		end
	end,
	UpdateFilterButton = function (button, param, filter, cb)
		if button == nil then
			return
		end

		if filter == param then
			button.Color = Vector4(0, 0.68, 1, 1)
			button.TextOffsetDraw = Vector4(75, 0, 40, 0)
			button.TextScaleDraw = 1.1
			button.Callback = nil
			button.Hilight = true
		else
			button.Color = Vector4(1, 1, 1, 1)
			button.TextOffsetDraw = nil
			button.TextScaleDraw = nil
			button.Callback = {
				FunctionName = cb,
				Param = param
			}
			button.Hilight = false
		end
	end,
	UpdateFilterPlayersButton = function (this, button, param)
		this.UpdateFilterButton(button, param, DBLeaderboard_Filter, "DBLeaderboard_OnChangeFilter")
	end,
	UpdateFilterPlatformButton = function (this, button, param)
		this.UpdateFilterButton(button, param, DBLeaderboard_FilterPlatform, "DBLeaderboard_OnChangeFilterPlatform")
	end,
	UpdateFilterButtons = function (this)
		this:UpdateFilterPlayersButton(this.FilterFriendsButton, "Friends")
		this:UpdateFilterPlayersButton(this.FilterAllButton, "All")
		this:UpdateFilterPlayersButton(this.FilterTop5, "Top5")
		this:UpdateFilterPlatformButton(this.FilterAllPlatformButton, "AllPlatform")
		this:UpdateFilterPlatformButton(this.FilterOnlyPSNButton, "PSN")
	end,
	UpdateStickScroll = function (this, padModeY)
		local inputY = padModeY

		if inputY == nil then
			if IsPadMode then
				return
			end

			inputY = INPUT_StickGet(1).y + INPUT_StickGet(2).y
		end

		local inputYabs = math.abs(inputY)
		local dir = 0

		if inputYabs > 0.2 then
			dir = inputY / inputYabs
		end

		if dir ~= this.StickScrollDir or dir == 0 then
			this.StickScrollDir = dir
			this.StickScrollAccu = 1 * dir * dir
			this.StickScrollSpeed = this.StickScrollSpeedInit
		end

		this.StickScrollAccu = this.StickScrollAccu + this.StickScrollSpeed * inputY * dir
		local numPages = math.floor(this.StickScrollSpeed * 50)

		if numPages < this.StickScrollAccu then
			this.StickScrollAccu = this.StickScrollAccu - numPages

			DBLeaderboard_OffsetPage(numPages * -this.StickScrollDir)

			this.StickScrollSpeed = math.min(this.StickScrollSpeed * 1.2, 0.1)
		end
	end,
	UpdateContent = function (this)
		if not this.PlayerCard.SubContents[1].Image then
			this.PlayerCard.SubContents[1].Image = _EngineFuncs[357](this.LUA_ManCard, "GetCardTexture", PID_GetRealLocalPlayerID())
		end

		if DBLeaderboard_Data.ServerError then
			this.Layout.SubContents = this.ErrorSubContent

			return
		end

		if DBLeaderboard_Data.Request then
			if not DBLeaderboard_Data.Request.Send then
				_EngineFuncs[140](DBLeaderboard_Data.Request.FirstName, DBLeaderboard_Data.Request.LastName, DBLeaderboard_Filter == "Friends", DBLeaderboard_FilterPlatform == "PSN", DBLeaderboard_OnLoaded)

				DBLeaderboard_Data.Request.Send = true
			end

			if _CScript.S09231836102136961342571202349857039() - DBLeaderboard_Data.Request.StartTime > 500 then
				DBLeaderboard_Data.Current = nil
			end
		end

		if DBLeaderboard_Data.Current ~= nil and DBLeaderboard_Data.Current.Valid == false then
			this.Layout.SubContents = this.DataErrorSubContent

			return
		end

		this.Layout.SubContents = this.NoErrorSubContent

		if DBLeaderboard_Data.Current == nil then
			this.PlayerList.SubContents = this.WaitRequestSubContent
		elseif DBLeaderboard_Data.NumNames == 0 and DBLeaderboard_Filter == "Friends" then
			this.PlayerList.SubContents = this.NoFriendsSubContent
		elseif DBLeaderboard_Data.RefreshPlayersPageLayout then
			DBLeaderboard_Data.RefreshPlayersPageLayout = false
			local result = DBLeaderboard_BuildPlayersPageLayout()

			if result ~= nil then
				this.PlayerList.SubContents = result
			else
				this.Layout.SubContents = this.DataErrorSubContent
			end
		end

		this:UpdateStickScroll()
		this:UpdateNavigationButtons()
		this:UpdateFilterButtons()

		return false
	end
}
DBLeaderboard_ButtonFirst = BuildButtonFirst("DBLeaderboard_OnFirst")

function DBLeaderboard_OnFirst()
	DBLeaderboard_SetPage(1, false, "up")
end

DBLeaderboard_ButtonPrevious = BuildButtonPrevious("DBLeaderboard_OnPrevious")

function DBLeaderboard_OnPrevious()
	DBLeaderboard_OffsetPage(-1, "up")
end

DBLeaderboard_ButtonNext = BuildButtonNext("DBLeaderboard_OnNext")

function DBLeaderboard_OnNext()
	DBLeaderboard_OffsetPage(1, "down")
end

function DBLeaderboard_OffsetPage(offset, userNav)
	DBLeaderboard_SetPage(DBLeaderboard_GetCurrentPageAfterRequestDone() + offset, false, userNav)
end

DBLeaderboard_ButtonLast = BuildButtonLast("DBLeaderboard_OnLast")

function DBLeaderboard_OnLast()
	DBLeaderboard_SetPage(DBLeaderboard_Data.NumPages, false, "down")
end

function DBLeaderboard_OnMe(param)
	DBLeaderboard_SetPageWithPlayerIndex(DBLeaderboard_Data.PlayerIndex)

	if param == "User" then
		DBLeaderboard_Data.IdToSelect = "ButtonExit"
	end

	if DBLeaderboard_Data.IdToSelect ~= nil and DBLeaderboard_Layout then
		DBLeaderboard_Layout.TempParams = DBLeaderboard_Layout.TempParams or {}
		DBLeaderboard_Layout.TempParams.SetStaticId = DBLeaderboard_Data.IdToSelect
		DBLeaderboard_Data.IdToSelect = nil
	end
end

function DBLeaderboard_OnChangeFilter(param)
	if DBLeaderboard_Filter == param then
		return
	end

	DBLeaderboard_Filter = param
	local nextId = "LB_Filter"

	if param == "Friends" then
		nextId = nextId .. "Top5"
	elseif param == "All" then
		nextId = nextId .. "Friends"
	else
		nextId = nextId .. "All"
	end

	DBLeaderboard_Init(nextId)
end

function DBLeaderboard_OnChangeFilterPlatform(param)
	if DBLeaderboard_FilterPlatform == param then
		return
	end

	DBLeaderboard_FilterPlatform = param
	local nextId = "LB_Filter"

	if param == "AllPlatform" then
		nextId = nextId .. "PSN"
	else
		nextId = nextId .. "AllPlatform"
	end

	DBLeaderboard_Init(nextId)
end

function DBLeaderboard_BuildPlayersPageLayout()
	local cur = DBLeaderboard_Data.Current
	cur.Valid = cur.FirstName >= 1 and cur.FirstName <= DBLeaderboard_Data.NumNames
	cur.Valid = cur.Valid and cur.LastName >= 1 and cur.LastName <= DBLeaderboard_Data.NumNames
	cur.Valid = cur.Valid and cur.FirstName <= cur.LastName and cur.LastName - cur.FirstName <= DBLeaderboard_Data.NumNamesPerPage

	if not cur.Valid then
		return nil
	end

	local LayoutBackLineScale = Vector2(1.4, 1)
	local LayoutBackLine = {
		Class = "TypeImage",
		Pow22 = true,
		Image = Image_BackgroundLine,
		Scale2 = LayoutBackLineScale
	}
	local LayoutBackLinePlayer = {
		Class = "TypeImage",
		Pow22 = true,
		Image = Image_BackgroundLine,
		Color = Vector4(0.5, 1, 0.5, 1),
		Scale2 = LayoutBackLineScale
	}
	result = {}

	for i = cur.FirstName, cur.LastName do
		local lineBackground = i == DBLeaderboard_Data.PlayerIndex and LayoutBackLinePlayer or LayoutBackLine
		local rank = 0
		local name = "???"
		local platform = "pc"
		local indexInList = i - cur.FirstName + 1

		if DBLeaderboard_Data.Players[indexInList] then
			rank = DBLeaderboard_Data.Players[indexInList].Rank
			name = DBLeaderboard_Data.Players[indexInList].Name
			platform = DBLeaderboard_Data.Players[indexInList].Platform or platform
		else
			cur.Valid = false

			return nil
		end

		local lineContent = {}
		local widthrank = 100

		if rank == 1 then
			table.insert(lineContent, {
				Class = "TypeGroup",
				Width = 70,
				SubContents = {
					{
						Class = "TypeImage",
						Scale = 0.5,
						Image = Image_Winner,
						Color = Vector4(1, 1, 1, 0.8)
					}
				}
			})

			widthrank = 30
		end

		table.insert(lineContent, {
			Class = "TypeGroup",
			HAlignContent = "right",
			Width = widthrank,
			SubContents = {
				{
					Class = "TypeText",
					Scale = 0.8,
					Text = tostring(rank)
				}
			}
		})

		if IsPS4() then
			if platform == "pc" then
				table.insert(lineContent, {
					Class = "TypeGroup",
					Width = 20
				})
				table.insert(lineContent, {
					Class = "TypeImage",
					Image = Icon_PC,
					Color = Vector4(1, 1, 1, 0.8),
					Size = Vector2(50, 50)
				})
			else
				table.insert(lineContent, {
					Class = "TypeGroup",
					Width = 70
				})
			end
		end

		table.insert(lineContent, {
			Class = "TypeGroup",
			Width = 20
		})
		table.insert(lineContent, {
			Class = "TypeText",
			Scale = 0.8,
			Text = name
		})
		table.insert(result, {
			HAlign = "left",
			Height = 60,
			HAlignContent = "left",
			Class = "TypeGroup",
			SubContents = {
				lineBackground,
				{
					Class = "TypeGroup_H",
					SubContents = lineContent
				}
			}
		})
	end

	return result
end

function DBLeaderboard_DoNav(this, id, dir, inputs)
	return
end

function DBLeaderboard_DoScroll(this, scroll)
	this:UpdateStickScroll(scroll.y)
end

DBLeaderboard_Data = {}
DBLeaderboard_Filter = "All"
DBLeaderboard_FilterPlatform = "AllPlatform"

function DBLeaderboard_ResetData()
	DBLeaderboard_Data.Players = {}
	DBLeaderboard_Data.Current = nil
	DBLeaderboard_Data.Request = nil
	DBLeaderboard_Data.NextRequest = nil
	DBLeaderboard_Data.NumNames = 0
	DBLeaderboard_Data.NumNamesAll = 0
	DBLeaderboard_Data.NumPages = 0
	DBLeaderboard_Data.PlayerIndex = nil
	DBLeaderboard_Data.PlayerIndexAll = nil
	DBLeaderboard_Data.ServerError = false
	DBLeaderboard_Data.IdToSelect = nil
end

function DBLeaderboard_Init(_idToSelect)
	DBLeaderboard_ResetData()

	DBLeaderboard_Data.IdToSelect = _idToSelect
	_, DBLeaderboard_Data.PlayerIndexAll, _ = _EngineFuncs[357](LUA_ManSave, "GetElo")

	_EngineFuncs[129](DBLeaderboard_OnLeaderboardEntriesCountSuccess, DBLeaderboard_Filter == "Friends", DBLeaderboard_FilterPlatform == "PSN")
end

function DBLeaderboard_OnLeaderboardEntriesCountSuccess(hasFailed, result)
	if hasFailed then
		DBLeaderboard_ResetData()

		DBLeaderboard_Data.ServerError = true
	else
		DBLeaderboard_Data.NumNames = DBLeaderboard_Filter == "Top5" and math.min(5, result.count) or result.count
		DBLeaderboard_Data.PlayerIndex = DBLeaderboard_Filter == "Friends" and result.indexInFriendLb or DBLeaderboard_Data.PlayerIndexAll

		if DBLeaderboard_Data.PlayerIndex == nil and DBLeaderboard_Data.NumNames == nil then
			DBLeaderboard_Data.ServerError = true

			return
		elseif DBLeaderboard_Data.PlayerIndex == nil then
			DBLeaderboard_Data.PlayerIndex = 0
		end

		DBLeaderboard_Data.NumNamesPerPage = 5
		DBLeaderboard_Data.NumPages = math.ceil(DBLeaderboard_Data.NumNames / 5)

		DBLeaderboard_OnMe()
	end
end

function DBLeaderboard_OnLoaded(hasFailed, result)
	local refreshPage = true

	if hasFailed then
		DBLeaderboard_ResetData()

		DBLeaderboard_Data.ServerError = true
	else
		for i, player in pairs(result.entries) do
			DBLeaderboard_Data.Players[i] = {
				Rank = player[1],
				Name = player[3],
				Score = math.floor(player[2] + 0.5),
				Platform = player[4]
			}
		end

		if DBLeaderboard_Filter == "Friends" then
			local playerIndex = 0

			if result.indexInFriendLb ~= nil then
				playerIndex = result.indexInFriendLb
			end

			if playerIndex > 0 and DBLeaderboard_Data.PlayerIndex ~= playerIndex then
				DBLeaderboard_Data.PlayerIndex = playerIndex

				if DBLeaderboard_Data.Request.GotoPlayer then
					local maxrank = DBLeaderboard_Data.Request.Page * DBLeaderboard_Data.NumNamesPerPage
					local minrank = maxrank - DBLeaderboard_Data.NumNamesPerPage + 1

					if playerIndex < minrank or maxrank < playerIndex then
						DBLeaderboard_OnMe()

						refreshPage = false
					end
				end
			end
		elseif DBLeaderboard_Data.PlayerIndexAll ~= result.rank then
			DBLeaderboard_Data.PlayerIndexAll = result.rank
			DBLeaderboard_Data.PlayerIndex = result.rank

			if DBLeaderboard_Data.Request and DBLeaderboard_Data.Request.GotoPlayer then
				local minrank = result.entries[1][1]
				local maxrank = result.entries[#result.entries][1]

				if result.rank < minrank or maxrank < result.rank then
					DBLeaderboard_OnMe()

					refreshPage = false
				end
			end
		end

		if DBLeaderboard_Layout and DBLeaderboard_Data.Request and DBLeaderboard_Data.Request.UserNav then
			if DBLeaderboard_Data.Request.UserNav == "up" and DBLeaderboard_Data.Request.Page == 1 then
				DBLeaderboard_Layout.TempParams = DBLeaderboard_Layout.TempParams or {}
				DBLeaderboard_Layout.TempParams.SetStaticId = "ButtonNext"
			end

			if DBLeaderboard_Data.Request.UserNav == "down" and DBLeaderboard_Data.Request.Page == DBLeaderboard_Data.NumPages then
				DBLeaderboard_Layout.TempParams = DBLeaderboard_Layout.TempParams or {}
				DBLeaderboard_Layout.TempParams.SetStaticId = "ButtonPrevious"
			end
		end

		DBLeaderboard_Data.Current = DBLeaderboard_Data.Request
		DBLeaderboard_Data.Request = DBLeaderboard_Data.NextRequest
		DBLeaderboard_Data.NextRequest = nil
	end

	DBLeaderboard_Data.RefreshPlayersPageLayout = refreshPage
end

function DBLeaderboard_GetCurrentPageAfterRequestDone()
	if DBLeaderboard_Data.NextRequest ~= nil then
		return DBLeaderboard_Data.NextRequest.Page
	end

	if DBLeaderboard_Data.Request ~= nil then
		return DBLeaderboard_Data.Request.Page
	end

	if DBLeaderboard_Data.Current ~= nil then
		return DBLeaderboard_Data.Current.Page
	end

	return 1
end

function DBLeaderboard_BuildRequest(page, gotoPlayer, userNav)
	return {
		Page = page,
		GotoPlayer = gotoPlayer,
		FirstName = 1 + (page - 1) * DBLeaderboard_Data.NumNamesPerPage,
		LastName = math.min(page * DBLeaderboard_Data.NumNamesPerPage, DBLeaderboard_Data.NumNames),
		StartTime = _CScript.S09231836102136961342571202349857039(),
		UserNav = userNav
	}
end

function DBLeaderboard_SetPage(page, gotoPlayer, userNav)
	page = math.min(math.max(1, page), DBLeaderboard_Data.NumPages)

	if page == 0 then
		page = 1
	end

	if DBLeaderboard_Data.Request then
		DBLeaderboard_Data.NextRequest = DBLeaderboard_BuildRequest(page, gotoPlayer, userNav)

		return
	end

	if DBLeaderboard_Data.Current and DBLeaderboard_Data.Current.Page == page then
		return
	end

	DBLeaderboard_Data.Request = DBLeaderboard_BuildRequest(page, gotoPlayer, userNav)
end

function DBLeaderboard_SetPageWithPlayerIndex(index)
	if not index then
		return
	end

	local page = 1 + math.floor((index - 1) / DBLeaderboard_Data.NumNamesPerPage)

	DBLeaderboard_SetPage(page, true)
end

function DBLeaderboard_IsVisible(index)
	if not index then
		return false
	end

	if not DBLeaderboard_Data.Current then
		return false
	end

	return DBLeaderboard_Data.Current.FirstName <= index and index <= DBLeaderboard_Data.Current.LastName
end
