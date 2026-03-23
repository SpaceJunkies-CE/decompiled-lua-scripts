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
dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_TOOLS.LUA")

function isTutoGameMode()
	return GetGameParams().IsTutorial
end

function IsMainMenu()
	return GetWorldParam().Menu and GetWorldParam().Menu.StartMenu
end

local PauseMenuDisplay = {
	BackgroundImage = "Media_KasperMenuBackground",
	NoTitleImage = true,
	UpdateCallback = "Menu_Update",
	Title = "MENU_PAUSE",
	HeaderImageScale = Vector2(1.5, 1.5),
	Inputs = {
		{
			Text = "MENU_CONTINUE",
			CallBack = "OnContinue",
			SelectedIdPrio = 0
		},
		{
			Text = "MENU_RETRY",
			CallBack = "OnReload",
			IsVisible = function ()
				return GetGameParams().RetryButton and MENU_GameState_Current ~= 1
			end
		},
		{
			Separator = 20
		},
		{
			Text = "MENU_PLAYERS",
			CallBack = "OnPlayers",
			IsVisible = function ()
				if _CScript.S06961755759766206358600902349857() then
					return false
				end

				if _EngineFuncs[352](WORLDIA, 56) then
					return false
				end

				if GetWorldParam() then
					return not isTutoGameMode()
				end

				return true
			end
		},
		{
			Text = "MENU_FRIENDS",
			CallBack = "OnFriends",
			IsVisible = function ()
				if GetWorldParam() then
					if _CScript.S06961755759766206358600902349857() then
						return false
					end

					if _EngineFuncs[357](LUAMENUWORLD, "IsCurrentWorldLobby") then
						return not _EngineFuncs[357](ManNet, "IsBotPrivateSession")
					end

					return false
				end

				return true
			end
		},
		{
			Text = "MENU_SKIPTUTORIAL",
			CallBack = "OnSkipTutorial",
			IsVisible = function ()
				local tuto = isTutoGameMode()

				return tuto and not IsTutorialDone()
			end
		},
		{
			Separator = 20
		},
		{
			Text = "MENU_BACK_TO_TITLE",
			CallBack = "OnBackToTitle",
			IsVisible = function ()
				return true
			end
		}
	},
	RightHeaderIcons = {
		{
			Icon = "IconOptions",
			CallBack = "OnOptions",
			IconBackground = "BlueDisc",
			IsVisibleCallback = "MainMenu_IsIconOptionsVisible"
		},
		{
			Icon = "IconInfos",
			CallBack = "OnInformations",
			IconBackground = "BlueDisc",
			IsVisibleCallback = "MainMenu_IsIconInfosVisible"
		},
		{
			Icon = "IconRank",
			CallBack = "OnLeaderboard",
			IsVisibleCallback = "MainMenu_IsIconLeaderboardVisible",
			IsEnableCallback = "MainMenu_IsIconLeaderboardEnable",
			IconBackground = "BlueDisc"
		},
		{
			Icon = "IconInvitations",
			CallBack = "OnInvitations",
			BuildLayout = "MainMenu_BuildIconInvitations",
			IsVisibleCallback = "MainMenu_IsIconInvitationsVisible",
			IconBackground = "BlueDisc"
		},
		{
			Icon = "IconClose",
			CallBack = "OnContinue",
			IconBackground = "RedDisc",
			IconBackgroundColor = Vector4(1, 1, 1, 0.6)
		}
	},
	LeftHeaderIcons = {}
}

function PreloadMenu()
	ManDialogBoxes = MEDIA_Preload(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
	ManFade = MEDIA_Preload(".\\LUA\\AI\\MAN_FADE.LUA")
	ManNet = MEDIA_Preload(".\\LUA\\AI\\MAN_NET.LUA")
	SoundManager = MEDIA_Preload(".\\LUA\\AI\\MAN_SOUND.LUA")
	WorldAI = MEDIA_Preload(".\\LUA\\WORLD_AI.LUA")
	LogoFinal = MEDIA_Preload("./DATA/Assets/UI/Menu/LOGO_FINAL_TitleOnly.png")
	Image_BackgroundFrame = MEDIA_Preload("./DATA/Assets/UI/Menus/MENU02/BigFondPlayerSimpleframe.png")
	MenuIcon = {
		IconExit = MEDIA_Preload("./DATA/Assets/UI/Menus/icon_exit.png"),
		IconClose = MEDIA_Preload("./DATA/Assets/UI/Menus/icon_close.png"),
		IconOptions = MEDIA_Preload("./DATA/Assets/UI/Menus/icon_gear.png"),
		IconInfos = MEDIA_Preload("./DATA/Assets/UI/Menus/icon_info.png"),
		IconInvitations = MEDIA_Preload("./DATA/Assets/UI/Menus/icon_message.png"),
		IconRank = MEDIA_Preload("./DATA/Assets/UI/Menus/icon_rank.png"),
		RedDisc = MEDIA_Preload("./DATA/Assets/UI/Menus/Watch/Watch02/Cerclerouge.png"),
		BlueDisc = MEDIA_Preload("./DATA/Assets/UI/Menus/Watch/Watch02/Cercle.png"),
		WhiteCircle = MEDIA_Preload("./DATA/Assets/UI/Menus/Watch/Watch02/CercleBlanc.png")
	}
	MenuImages = {
		Quickplay = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/Speed.png"),
		FriendsTeam = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/FriendTeam.png"),
		Private = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/Private.png"),
		Tutorial = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/Tuto.png"),
		VersusAI = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/VersusAI.png")
	}
	IconWarning = MEDIA_Preload("./DATA/Assets/UI/MENUS/Warning.png")
end

MenuState_Current = 3
MenuState = {
	{
		Update = function (state)
			PSPlusParams = nil

			if GetWorldParam().Menu and GetWorldParam().Menu.Music then
				local m = GetWorldParam().Menu.Music

				_EngineFuncs[359](SoundManager, "SetMusic", m.Name, m.PlayEvent, m.StopEvent)
				_EngineFuncs[359](SoundManager, "PlayMusic", m.Name)
			end

			return 3
		end
	},
	{
		First = function (state)
			ForceOpenPauseMenu = nil
		end,
		Update = function (state)
			if FadeOutParams then
				return 12
			end

			if _CScript.S095209712121016804594074023498570398425146325278() == 0 then
				local enterMenu = ForceOpenPauseMenu or MenuButtonIsPressed(true)

				if enterMenu then
					return 11
				end
			end
		end
	},
	{
		CanOpenMenu = false,
		First = function (state)
			state.CanOpenMenu = _EngineFuncs[357](ManDialogBoxes, "MDB_CanOpenMenu")
		end,
		Update = function (state)
			if FadeOutParams then
				return 12
			end

			if state.CanOpenMenu then
				if IsMainMenu() then
					return 4
				else
					return 2
				end
			end
		end
	},
	{
		First = function (state)
			state.LanguageChoice = _EngineFuncs[357](ManDialogBoxes, "MDB_PushLanguageChoice")
		end,
		Update = function (state)
			state.LanguageChoice = state.LanguageChoice and not _EngineFuncs[357](ManDialogBoxes, "MDB_LanguageChoiceDone")

			if not state.LanguageChoice then
				return 5
			end
		end
	},
	{
		First = function (state)
			state.HealthWarning = _EngineFuncs[357](ManDialogBoxes, "MDB_PushEpilepsieWarning")
		end,
		Update = function (state)
			state.HealthWarning = state.HealthWarning and not _EngineFuncs[357](ManDialogBoxes, "MDB_EpilepsieWarningDone")

			if not state.HealthWarning then
				if IsPS4() then
					if NeedToDoUbisoftClub() then
						_EngineFuncs[349]("[UbisoftClub] goto MENUSTATE_UbisoftClub")

						return 14
					else
						return 10
					end
				end

				if INPUT_IsNoVR() then
					return 10
				end

				return 7
			end
		end
	},
	{},
	{
		First = function (state)
			state.PostureChoice = _EngineFuncs[357](ManDialogBoxes, "MDB_PushPostureChoice")
		end,
		Update = function (state)
			state.PostureChoice = state.PostureChoice and not _EngineFuncs[357](ManDialogBoxes, "MDB_PostureChoiceDone")

			if not state.PostureChoice then
				return 8
			end
		end
	},
	{
		First = function (state)
			state.TrackingChoice = _EngineFuncs[357](ManDialogBoxes, "MDB_PushTrackingChoice")
		end,
		Update = function (state)
			state.TrackingChoice = state.TrackingChoice and not _EngineFuncs[357](ManDialogBoxes, "MDB_TrackingChoiceDone")

			if not state.TrackingChoice then
				if _CScript.S06941634690973393223984402349857() then
					return 10
				end

				return 9
			end
		end
	},
	{
		First = function (state)
			state.LeadingHandChoice = _EngineFuncs[357](ManDialogBoxes, "MDB_PushLeadingHandChoice")
		end,
		Update = function (state)
			state.LeadingHandChoice = state.LeadingHandChoice and not _EngineFuncs[357](ManDialogBoxes, "MDB_LeadingHandChoiceDone")

			if not state.LeadingHandChoice then
				return 10
			end
		end
	},
	{
		First = function (state)
			if INPUT_IsNoVR() then
				_EngineFuncs[357](ManDialogBoxes, "MDB_FinishHeightChoice")
			else
				_EngineFuncs[356](ManDialogBoxes, "MDB_PushHeightChoice")
			end
		end,
		Update = function (state)
			if _EngineFuncs[357](ManDialogBoxes, "MDB_HeightChoiceDone") then
				if GetWorldParam().Menu then
					if IsMapAReload() then
						OnStartTuto()
					else
						return 11
					end
				end

				if ForceOpenPauseMenu then
					return 11
				end

				return 2
			end
		end
	},
	{
		First = function (state)
			ForceOpenPauseMenu = nil

			if GetWorldParam().Menu then
				AddMenu(GetWorldParam().Menu)
			elseif not _EngineFuncs[357](ManDialogBoxes, "MDB_MainMenuEnterDone") then
				AddMenu(PauseMenuDisplay)
			end

			if GetWorldParam().GameMode == "BOOT_CAMP_TUTORIAL" then
				PauseTimer("Menu")
			end

			_CScript.S0699071828235825829137490234985703984251463252()

			if IsMainMenu() and _CScript.S071301098510249311168210023498570398425146325278481() then
				_CScript.S07180981841522120798285802349857039842514632527848199495()
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Versus")
				ButtonCallback({
					fname = "LaunchLobby",
					NetSessionMode = "Private"
				})
			end
		end,
		Update = function (state)
			local menuOpened = _EngineFuncs[357](ManDialogBoxes, "MDB_MainMenuEnterDone")

			if not menuOpened then
				return 2
			end

			if PSPlusParams ~= nil then
				if PSPlusParams.Result ~= nil then
					local result = PSPlusParams.Result
					PSPlusParams = nil

					_EngineFuncs[356](ManDialogBoxes, "MDB_Remove", "FetchingData")

					if FadeOutParams.fname == "OnVersusAI" then
						FadeOutParams.params = {
							{
								MatchmakingVersusAI = result
							}
						}
						result = true
					end

					if result then
						ButtonCallback(FadeOutParams)
					else
						FadeOutParams = nil
					end
				end

				return
			end

			local canLeaveMenu = _EngineFuncs[357](ManDialogBoxes, "MDB_CanLeaveMenu")

			if canLeaveMenu then
				isPressed, mode = MenuButtonIsPressed(false)

				if isPressed then
					local leaveFirst = IsMainMenu()

					if mode == "back" then
						_EngineFuncs[356](ManDialogBoxes, "MDB_RemoveTop", leaveFirst)
					elseif leaveFirst then
						_EngineFuncs[356](ManDialogBoxes, "MDB_RemoveAllButFirst")

						return nil
					else
						return 2
					end
				end
			end
		end,
		Last = function (state)
			RemoveMenu()

			if GetWorldParam().GameMode == "BOOT_CAMP_TUTORIAL" then
				StartTimer("Menu")
			end
		end
	},
	{
		Update = function (state)
			if not FadeOutParams then
				return 2
			end

			if FadeOutParams.done then
				return
			end

			FadeOutParams.Time = (FadeOutParams.Time or 0) - _CScript.S0920048163272665575829650234985703984()

			if FadeOutParams.Time < 0 then
				FadeOutParams.done = true

				ButtonCallback(FadeOutParams)
				RemoveMenu()
			end
		end
	},
	{
		First = function (state)
			local luaPlayer = _EngineFuncs[352](WorldAI, 44)

			if luaPlayer then
				_EngineFuncs[356](luaPlayer, "SetBind", true, "PSPlus")
			end

			_EngineFuncs[356](ManFade, "FadeTo", 1, 100, "PSPlus")
			_EngineFuncs[356](ManDialogBoxes, "MDB_LockMenuOff", "PSPlus", true)
			_CScript.S071703512979909700689486023498570398425146325()

			PSPlusParams = {}
		end,
		Update = function (state)
			if PSPlusParams then
				if PSPlusParams.Result ~= nil then
					local result = PSPlusParams.Result
					PSPlusParams = nil

					if result then
						ButtonCallback(FadeOutParams)

						return 12
					elseif FadeOutParams.FromBootcamp then
						BackToTitle()
					else
						_EngineFuncs[356](ManFade, "StopFade", "PSPlus")

						FadeOutParams = nil

						return 11
					end
				end

				return
			end
		end
	},
	{
		UbisoftClubAppRunning = false,
		TerminateOnlyWhenLinked = true,
		UbisoftClubAppAsking = false,
		First = function (state)
			state.GotoNextState = false

			if not state.TerminateOnlyWhenLinked then
				state.UbisoftClubAppAsking = true
				local params = {
					OnCancel = "OnCancelUbisoftClub",
					MessageId = "MENU_PubUbisoftClub",
					Priority = 200,
					YesButtonText = "MENU_LaunchUbisoftClubAuth",
					NoButtonText = "MENU_SKIP",
					SeparatorBetweenButton = 50,
					ImageScale = 3.2,
					OnConfirm = "OnConfirmUbisoftClub",
					MessageScale = 0.9,
					Id = "PubUbisoftClub",
					LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
					ImageColor = Vector4(1, 1, 1, 1) * 0.5
				}

				_EngineFuncs[356](ManDialogBoxes, "MDB_PushConfirmation", params)
			end
		end,
		Update = function (state)
			if state.GotoNextState then
				return 10
			end

			if state.UbisoftClubAppRunning or state.UbisoftClubAppAsking then
				return
			end

			if state.TerminateOnlyWhenLinked and NeedToDoUbisoftClub() then
				state.UbisoftClubAppAsking = true
				local params = {
					OnConfirm = "OnConfirmUbisoftClub",
					MessageId = "MENU_UbisoftClubCompulsory",
					Id = "UbisoftClubCompulsory",
					YesButtonText = "MENU_LaunchUbisoftClubAuth",
					ImageScale = 3.2,
					LuaIndex = _CScript.S03770792633994897650922102349857039842514()
				}

				_EngineFuncs[356](ManDialogBoxes, "MDB_PushConfirmation", params)

				return
			end

			_EngineFuncs[349]("[UbisoftClub] End menu state, has account linked = ", _CScript.S0691024585974683918083410234985703984251463())
			_EngineFuncs[356](ManDialogBoxes, "MDB_RemoveAll")

			state.GotoNextState = true
		end
	}
}

function NeedToDoUbisoftClub()
	if false then
		return false
	end

	if not _CScript.S06970529875535561209909902349857039() then
		return false
	end

	if _CScript.S0691024585974683918083410234985703984251463() then
		return false
	end

	if MenuState[14].TerminateOnlyWhenLinked then
		return true
	else
		return _EngineFuncs[357](ManDialogBoxes, "IsFirstLaunch")
	end
end

function OnConfirmUbisoftClub()
	_EngineFuncs[349]("[UbisoftClub] Launch appli")

	MenuState[14].UbisoftClubAppAsking = false
	MenuState[14].UbisoftClubAppRunning = true

	_EngineFuncs[356](ManDialogBoxes, "OnUbisoftClub", {
		OnUbisoftClubAppClosed = "OnEndUbisoftClub",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	})
end

function OnEndUbisoftClub()
	_EngineFuncs[349]("[UbisoftClub] End appli")

	MenuState[14].UbisoftClubAppRunning = false
end

function OnCancelUbisoftClub()
	MenuState[14].UbisoftClubAppAsking = false

	MenuState_Set(10)
end

function MenuState_Update()
	local state = MenuState[MenuState_Current]

	MenuState_Set(state:Update())
end

function MenuState_Set(nextState)
	if nextState and nextstate ~= MenuState_Current then
		state = MenuState[MenuState_Current]

		if state.Last then
			state.Last(state)
		end

		MenuState_Current = nextState
		state = MenuState[MenuState_Current]

		if state.First then
			state.First(state)
		end
	end
end

function InitMenus()
	MENU_GameState_Current = 1

	_EngineFuncs[377](194, "MENU_OnGameStart")
	_EngineFuncs[377](195, "MENU_OnGameFinished")
	_EngineFuncs[377](199, "MENU_OnCanOpenMenuChanged")
	_EngineFuncs[377](197, "MENU_Opened")
	_EngineFuncs[377](275, "MENU_ReceivedInvitationChanged")
	_EngineFuncs[377](276, "MENU_NeedToRebuildDialogBox")
	_EngineFuncs[377](269, "MENU_OnOptionsChanged")
	_EngineFuncs[377](265, "MENU_OnSaveReady")

	OnSaveReadyReceived = _EngineFuncs[357](MAN_SAVE, "IsSaveReady")
	FadeOutParams = nil
	MenuState_Current = 1
	UsePad = INPUT_IsPadMode()

	_EngineFuncs[118](BackToTitleOnNetworkError)
end

function MENU_OnSaveReady()
	OnSaveReadyReceived = true
end

function MENU_OnGameStart(timer)
	MENU_GameState_Current = 2
end

function MENU_OnGameFinished()
	MENU_GameState_Current = 3
end

function MENU_NeedToRebuildDialogBox()
	Menu_Update_NeedToRebuildDialogBox = true
end

function MENU_OnOptionsChanged(_params)
	if _params and type(_params) == "table" and _params.TooHighGraphOptions and _EngineFuncs[357](ManDialogBoxes, "MDB_CanOpenMenu") then
		local params = {
			OnConfirm = "OnConfirmTooHighGraphicOptions",
			MessageId = "MENUSPEC_GRAPHICOPTIONS_TOOHIGH",
			NoButtonText = "MENUSPEC_GRAPHICOPTIONS_RESTOREDEFAULT",
			Id = "HighGraphicOptions_Confirmation",
			OnCancel = "OnCancelTooHighGraphicOptions",
			SeparatorBetweenButton = 50,
			ImageScale = 1.5,
			LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		}

		_EngineFuncs[356](ManDialogBoxes, "MDB_PushConfirmation", params)
	end
end

function OnConfirmTooHighGraphicOptions()
	return
end

function OnCancelTooHighGraphicOptions()
	_EngineFuncs[356](ManDialogBoxes, "ApplyDefaultPreset")
end

function MenuButtonIsPressed(toEnter)
	local mode = "all"
	buttonJustPressed = (_CScript.S034708515391092310624239023498570398425146(27) or INPUT_IsButtonJustPressed(1, 32) or INPUT_IsButtonJustPressed(2, 32)) and not _CScript.S06701413753424859944311602349857039()

	if not buttonJustPressed and (UsePad or IsPS4()) then
		buttonJustPressed = buttonJustPressed or INPUT_IsButtonJustPressed(3, 16)

		if not buttonJustPressed and IsPS4() and not toEnter then
			mode = "back"
			buttonJustPressed = buttonJustPressed or _CScript.S033705302763454753626508023498570398425146325(_CScript.S033503870755217853504897023498570398425146())
		end
	end

	if buttonJustPressed then
		if not _EngineFuncs[357](ManDialogBoxes, "MDB_CanOpenMenu") then
			return false
		end

		if _EngineFuncs[357](ManDialogBoxes, "MDB_InteractionLocked") then
			return false
		end

		if not toEnter and _EngineFuncs[357](ManDialogBoxes, "MDB_WaitDialogInProgress") then
			return false
		end
	end

	return buttonJustPressed, buttonJustPressed and mode or nil
end

local enableOnlineRestriction = false
local oldEnableOnlineRestriction = enableOnlineRestriction

function UpdateOnlineRestrictionEnabled()
	enableOnlineRestriction = not _CScript.S06961755759766206358600902349857() and (not _CScript.S06970529875535561209909902349857039() or not OnSaveReadyReceived)

	if oldEnableOnlineRestriction ~= enableOnlineRestriction then
		oldEnableOnlineRestriction = enableOnlineRestriction
		Menu_Update_NeedToRebuildDialogBox = true
	end
end

function UpdateMenus()
	UpdateOnlineRestrictionEnabled()

	PreviousHadHelmet = HadHelmet or false
	HadHelmet = _CScript.S09811270394213574386121902349857039()

	if PreviousHadHelmet and not HadHelmet then
		ForceOpenPauseMenu = true
	end

	if HasFocus == nil then
		PreviousHasFocus = true
	else
		PreviousHasFocus = HasFocus
	end

	HasFocus = _CScript.S097802477155943668214853023498570398()

	if IsPS4() and not HadHelmet then
		HasFocus = false
	end

	if not HasFocus then
		if PreviousHasFocus then
			NotFocusTimer = 200
		elseif NotFocusTimer then
			NotFocusTimer = NotFocusTimer - _CScript.S0920048163272665575829650234985703984()

			if NotFocusTimer <= 0 then
				ForceOpenPauseMenu = true
				NotFocusTimer = nil
			end
		end
	end

	if ForceOpenPauseMenu and HasFocus and HadHelmet then
		ForceOpenPauseMenu = nil
	end

	if PreviousHasFocus ~= HasFocus then
		_EngineFuncs[357](ManDialogBoxes, "MDB_LockInteraction", not HasFocus)
	end

	MenuState_Update()
end

function AddMenu(menu)
	if not menu then
		return
	end

	local alreadyOpened = _EngineFuncs[357](ManDialogBoxes, "MDB_MainMenuOpened")

	if alreadyOpened then
		return
	end

	local db = BuildDialogBoxFromMenu(menu)

	_EngineFuncs[356](ManDialogBoxes, "MDB_Push", db)
	_EngineFuncs[356](ManDialogBoxes, "MDB_OnMainMenuOpened")
end

function AddMenuPlayers(showFriends, evenifmenuisopen)
	if not evenifmenuisopen then
		local alreadyOpened = _EngineFuncs[357](ManDialogBoxes, "MDB_MainMenuOpened")

		if alreadyOpened then
			return
		end
	end

	local params = {
		Id = "LibMenu_DialogFriends",
		Priority = 16,
		ShowFriends = showFriends
	}

	_EngineFuncs[356](ManDialogBoxes, "MDB_PushPlayers", params)
	_EngineFuncs[356](ManDialogBoxes, "MDB_OnMainMenuOpened")
end

function AddMenuInvitations(evenifmenuisopen)
	if not evenifmenuisopen then
		local alreadyOpened = _EngineFuncs[357](ManDialogBoxes, "MDB_MainMenuOpened")

		if alreadyOpened then
			return
		end
	end

	OnInvitations()
	_EngineFuncs[356](ManDialogBoxes, "MDB_OnMainMenuOpened")
end

function RemoveMenu()
	_EngineFuncs[356](ManDialogBoxes, "MDB_OnMainMenuClosed")
end

function DoConfirmationDialog(textId, cb, moreparams)
	local params = {
		OnCancel = "DoConfirmationDialogCancel",
		Id = "LibMenu_Confirmation",
		MessageId = textId,
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		OnConfirm = cb
	}

	if moreparams then
		for id, value in pairs(moreparams) do
			params[id] = value
		end
	end

	_EngineFuncs[356](ManDialogBoxes, "MDB_PushConfirmation", params)
end

function DoConfirmationDialogCancel()
	return
end

function MENU_Opened()
	if MenuState_Current == 2 then
		MenuState_Set(11)
	end
end

function MENU_OnCanOpenMenuChanged(value)
	if PSPlusParams ~= nil then
		return
	end

	MenuState[3].CanOpenMenu = true

	if not value then
		MenuState_Set(3)
	end
end

MENU_ReceivedInvitations = 0

function MENU_ReceivedInvitationChanged(value)
	MENU_ReceivedInvitations = value
end

function IsTutorialDone()
	local tutodone = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "TutorialDone")

	if tutodone == nil then
		return false
	end

	return tutodone
end

function Menu_Update()
	Menu_Update_InvitationCount = Menu_Update_InvitationCount or MENU_ReceivedInvitations

	if Menu_Update_InvitationCount ~= MENU_ReceivedInvitations then
		Menu_Update_InvitationCount = MENU_ReceivedInvitations

		return BuildDialogBoxFromMenu(GetWorldParam().Menu or PauseMenuDisplay)
	end

	if Menu_Update_NeedToRebuildDialogBox then
		Menu_Update_NeedToRebuildDialogBox = nil

		return BuildDialogBoxFromMenu(GetWorldParam().Menu or PauseMenuDisplay)
	end

	return nil
end

function OnContinue()
	RemoveMenu()
end

function MainMenu_IsButtonStartTutoVisible()
	return not IsTutorialDone()
end

function OnStartTuto()
	RemoveMenu()

	GetWorldParam().Menu = nil

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Start")
	_EngineFuncs[387](207)
end

function MainMenu_IsVignetteVersusAIVisible()
	return IsTutorialDone()
end

function OnVersusAI(_params)
	local params = {
		Id = "LibMenu_DialogVersusAI",
		Priority = 13
	}

	if _params and _params.MatchmakingVersusAI == false then
		params.Matchmaking = false
	else
		params.Matchmaking = true
	end

	params.Callbacks = {
		OnOk = "LaunchVersusAI",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}

	_EngineFuncs[356](ManDialogBoxes, "MDB_PushVersusAI", params)
end

function LaunchVersusAI()
	ButtonCallback({
		fname = "LaunchLobbyVersusAI"
	})
end

function MainMenu_IsButtonTutorialVisible()
	return IsTutorialDone()
end

function OnTutorial()
	local params = {
		Id = "LibMenu_DialogTutorial",
		Priority = 13
	}

	_EngineFuncs[356](ManDialogBoxes, "MDB_PushTutorial", params)
end

function MainMenu_IsButtonTutoDemoVisible()
	return false
end

function MainMenu_IsVignetteTutorialVisible()
	return IsTutorialDone()
end

function OnSkipTutorial()
	DoConfirmationDialog("MENU_CONFIRMATION_SKIPTUTORIAL", "OnConfirmSkipTutorial", {
		ImageScale = 3.2
	})
end

function OnConfirmSkipTutorial()
	_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "TutorialDone", true)
	OnConfirmBackToTitle()
end

function MainMenu_IsVignetteQuickPlayVisible()
	if not IsTutorialDone() then
		return false
	end

	local versussounddone = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "VersusAvailableSoundPlayed")

	if not versussounddone then
		_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "VersusAvailableSoundPlayed", true)
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_VO_TutoBoot_Unlock_Mode")
	end

	return true
end

function MainMenu_IsVignetteQuickPlayEnable()
	return not enableOnlineRestriction
end

function MainMenu_IsVignetteFriendTeamVisible()
	if _CScript.S06961755759766206358600902349857() then
		return false
	end

	if not IsTutorialDone() then
		return false
	end

	return true
end

function MainMenu_IsVignetteFriendTeamEnable()
	local result = _EngineFuncs[357](ManNet, "GetNumberOfFriendsOnline")

	return not enableOnlineRestriction and result ~= nil and result > 0
end

function MainMenu_IsVignettePrivateVisible()
	if _CScript.S06961755759766206358600902349857() then
		return false
	end

	if not IsTutorialDone() then
		return false
	end

	return true
end

function MainMenu_IsVignettePrivateEnable()
	local result = _EngineFuncs[357](ManNet, "GetNumberOfFriendsOnline")

	return not enableOnlineRestriction and result ~= nil and result > 0
end

function OnReload()
	PauseTimer("Reload")

	FadeOutParams = {
		Time = 150,
		fname = "Reload"
	}

	RemoveMenu()
end

LUAMENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")

function OnBackToTitle()
	local isLobby = _EngineFuncs[357](LUAMENUWORLD, "IsCurrentWorldLobby")
	local isInGame = GetGameParams().NoBackToTitle
	local text = nil
	local addParams = {}

	if isInGame then
		if _CScript.S06941634690973393223984402349857() or _EngineFuncs[352](WorldAI, 56) then
			text = "MENU_CONFIRMATION_BACKTOTILE"
		else
			text = "MENU_CONFIRMATION_BACKTOTILEFROMGAME"
			addParams.ImageScale = 3.2
		end
	elseif isLobby then
		local teamLocked = _EngineFuncs[352](WorldAI, 50)

		if teamLocked and _EngineFuncs[352](WorldAI, 56) then
			teamLocked = false
		end

		if teamLocked then
			text = "MENU_CONFIRMATION_BACKTOTILEFROMGAME"
			addParams.ImageScale = 3.2
		else
			text = "MENU_CONFIRMATION_BACKFROMLOBBY"
		end
	elseif isTutoGameMode() then
		text = "MENU_CONFIRMATION_BACKFROMTUTO"
	else
		text = "MENU_CONFIRMATION_BACKTOTILE"
	end

	DoConfirmationDialog(text, "OnConfirmBackToTitle", addParams)
end

function OnConfirmBackToTitle()
	FadeOutParams = {
		Time = 250,
		fname = "BackToTitle"
	}

	RemoveMenu()
end

function BackToTitle()
	if not IsMainMenu() then
		RestartToMap()
	end
end

function BackToTitleOnNetworkError(forceBack)
	if IsMainMenu() then
		_EngineFuncs[356](ManDialogBoxes, "MDB_RemoveAllButFirst")

		return
	end

	if forceBack then
		RestartToMap()

		return
	end

	if isTutoGameMode() then
		return
	end

	local botmode = _EngineFuncs[352](WORLDIA, 56)

	if botmode then
		return
	end

	if not _CScript.S06970529875535561209909902349857039() then
		RestartToMap()
	end
end

function MainMenu_IsIconOptionsVisible()
	return true
end

function OnOptions()
	local params = {
		Id = "LibMenu_DialogOptions",
		Priority = 12
	}

	_EngineFuncs[356](ManDialogBoxes, "MDB_PushOptions", params)
end

function MainMenu_IsIconInfosVisible()
	return true
end

function OnInformations()
	local params = {
		Id = "LibMenu_DialogInformations",
		Priority = 13
	}

	_EngineFuncs[356](ManDialogBoxes, "MDB_PushInformations", params)
end

function MainMenu_IsIconLeaderboardVisible()
	return not _CScript.S06961755759766206358600902349857() and IsTutorialDone()
end

function MainMenu_IsIconLeaderboardEnable()
	return not enableOnlineRestriction
end

function OnLeaderboard()
	local params = {
		Id = "LibMenu_DialogLeaderboard",
		Priority = 13
	}

	_EngineFuncs[356](ManDialogBoxes, "MDB_PushLeaderboard", params)
end

function MainMenu_BuildIconInvitations(result)
	if MENU_ReceivedInvitations > 0 then
		local text = MENU_ReceivedInvitations > 9 and "9+" or tostring(MENU_ReceivedInvitations)
		result.SubContents[3] = {
			Class = "TypeImage",
			Id = "InvitPulse",
			Pow22 = true,
			Image = MenuIcon.WhiteCircle,
			Size = result.SubContents[1].Size * 0.92,
			Pulse = {
				OffWhenHovered = "IconInvitations"
			}
		}
		result.SubContents[4] = {
			Class = "TypeText",
			Scale = 1.2,
			Id = "InvitNumber",
			Text = text,
			Color = Vector4(0.1, 0.1, 0.8, 4),
			TextOffsetDraw = Vector4(30, -20, 0, 0),
			Pulse = {
				OffWhenHovered = "IconInvitations"
			}
		}
	else
		result.Callback = nil
		result.SubContents[1].Color = Vector4(0.5, 0.5, 0.5, 1)
		result.SubContents[2].Color = Vector4(0.5, 0.5, 0.5, 1)
	end

	return result
end

function MainMenu_IsIconInvitationsVisible()
	if not _EngineFuncs[359](ManNet, "AcceptInvitationNotification") then
		return false
	end

	MENU_ReceivedInvitations = _EngineFuncs[357](ManNet, "ReceivedInvitation_Number")

	return true
end

function OnInvitations()
	local invitations = _EngineFuncs[357](ManNet, "ReceivedInvitations")
	local params = {
		Id = "LibMenu_DialogFriends",
		Priority = 16,
		OnlyInvitations = true,
		Invitations = invitations
	}

	_EngineFuncs[356](ManDialogBoxes, "MDB_PushFriends", params)
end

function OnPlayers()
	local params = {
		Id = "LibMenu_DialogPlayers",
		Priority = 15,
		ConfirmDBInPlace = false
	}

	_EngineFuncs[356](ManDialogBoxes, "MDB_PushPlayers", params)
end

function OnFriends()
	local params = {
		Id = "LibMenu_DialogFriends",
		Priority = 16
	}

	_EngineFuncs[356](ManDialogBoxes, "MDB_PushFriends", params)
end

function MainMenu_IsIconExitVisible()
	if IsPS4() then
		return false
	end

	return true
end

function OnQuit()
	DoConfirmationDialog("MENU_CONFIRMATION_QUITGAME", "OnConfirmQuitGame")
end

function OnConfirmQuitGame()
	FadeOutParams = {
		Time = 250,
		fname = "QuitGame"
	}

	_EngineFuncs[356](ManFade, "FadeTo", 1, 200, "quitgame")
	_EngineFuncs[359](SoundManager, "StopMusic")
	RemoveMenu()
end

function QuitGame()
	_EngineFuncs[334]()
end

function ButtonCallback(params)
	_EngineFuncs[349]("ButtonCallback", params)

	if params == nil then
		return
	end

	if IsPS4() and ManNet and params.fname and not params.PSPlusDone then
		local psplusReason, psplusState = nil

		if params.fname == "LaunchLobby" then
			psplusReason = "lobby"
			psplusState = 13
		else
			if params.fname == "OnInvitations" then
				local botmode = _EngineFuncs[352](WORLDIA, 56)

				if IsMainMenu() or botmode or isTutoGameMode() then
					psplusReason = "invit"
				end
			elseif params.fname == "OnVersusAI" then
				psplusReason = "versusAI"
			end

			if psplusReason ~= nil then
				local params = {
					MessageId = "FETCHING_DATA_FROM_SERVER",
					ShowWaitIcon = true,
					ShowProgressBar = false,
					Id = "FetchingData",
					ImageScale = 1.5,
					LuaIndex = _CScript.S03770792633994897650922102349857039842514()
				}

				_EngineFuncs[356](ManDialogBoxes, "MDB_PushWait", params)
				_CScript.S071703512979909700689486023498570398425146325()

				PSPlusParams = {}
			end
		end

		if psplusReason ~= nil then
			FadeOutParams = DeepCopy(params)
			FadeOutParams.PSPlusDone = true
			FadeOutParams.PSPlusState = psplusState

			if psplusState then
				MenuState_Set(psplusState)
			end

			return
		end
	end

	if IsPS4() and NeedToDoUbisoftClub() and (params.fname == "LaunchLobby" or params.fname == "OnInvitations") then
		MenuState_Set(14)

		return
	end

	if params.RemoveMenu then
		RemoveMenu()
	end

	if params.SelectSound then
		_CScript.S089911207579056319704596023498570(this.SndID, params.SelectSound)
	end

	if params.FadeOutTime then
		FadeOutParams = {
			Time = params.FadeOutTime,
			LuaToCall = params.LuaToCall,
			fname = params.fname,
			params = params.params,
			StartNetSessionPrivate = params.StartNetSessionPrivate,
			NetSessionMode = params.NetSessionMode,
			PSPlusDone = params.PSPlusDone
		}

		return
	end

	if ManNet and params.fname and params.fname == "LaunchLobby" then
		_EngineFuncs[356](ManNet, "SetSessionMode", params.NetSessionMode)
	end

	if not params.LuaToCall or params.LuaToCall == _CScript.S03770792633994897650922102349857039842514() then
		_G[params.fname](table.unpack(params.params or {}))
	else
		_EngineFuncs[356](params.LuaToCall, params.fname, table.unpack(params.params or {}))
	end
end

function BuildIconButton(icon)
	if icon.IsVisible and not icon.IsVisible() then
		return nil
	end

	if icon.IsVisibleCallback and _G[icon.IsVisibleCallback] and not _G[icon.IsVisibleCallback]() then
		return nil
	end

	local scale = icon.Scale or 1
	local sc = {}

	if icon.IconBackground then
		table.insert(sc, {
			Pow22 = true,
			Class = "TypeImage",
			Image = MenuIcon[icon.IconBackground],
			Size = Vector2(100, 100) * scale * 0.88,
			Color = icon.IconBackgroundColor or Vector4(1, 1, 1, 1)
		})
	end

	table.insert(sc, {
		Class = "TypeImage",
		Pow22 = true,
		Image = MenuIcon[icon.Icon],
		Size = Vector2(100, 100) * scale
	})

	local result = {
		Class = "TypeGroup",
		PlaySoundOnHover = "Play_UI_Menu_Button",
		Id = icon.Icon,
		Callback = {
			FunctionName = "ButtonCallback",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
			Param = {
				fname = icon.CallBack
			}
		},
		SubContents = sc
	}

	if icon.IsEnableCallback and _G[icon.IsEnableCallback] and not _G[icon.IsEnableCallback]() then
		result.Callback = nil
		sc[1].Color = Vector4(0.5, 0.5, 0.5, 1)
		sc[2].Color = Vector4(0.5, 0.5, 0.5, 1)
	end

	if icon.BuildLayout and _G[icon.BuildLayout] then
		result = _G[icon.BuildLayout](result)
	end

	return result
end

function BuildDialogBoxFromMenu(menu)
	local sc = {}
	local separatorAfterTitle = nil

	if menu.HeadLogo or menu.Title or menu.LeftHeaderIcons or menu.RightHeaderIcons then
		local headerCSC = {}

		if menu.HeadLogo then
			headerCSC[#headerCSC + 1] = {
				Class = "TypeImage",
				Scale = 0.8,
				Pow22 = true,
				Image = LogoFinal
			}
		end

		if menu.Title and menu.Title ~= "" then
			if menu.NoTitleImage then
				headerCSC[#headerCSC + 1] = {
					Scale = 1.5,
					Class = "TypeText",
					Text = LOC(menu.Title),
					TextNotLoc = menu.Title,
					TextOffsetDraw = Vector4(-400, 4, 40, 0),
					Color = Vector4(1, 0.89, 0.4, 0.99)
				}
			else
				headerCSC[#headerCSC + 1] = BuildLabelImageAndText(Media_BackTitle, LOC(menu.Title), 1.5, {
					TextOffset = Vector4(0, 8, 0, 0)
				})
				headerCSC[#headerCSC].SubContents[2].TextNotLoc = menu.Title
			end

			separatorAfterTitle = BuildSeparator(10, 60)
		end

		local LWidth = 0
		local headerLSC = {}

		if menu.LeftHeaderIcons then
			for _, icon in ipairs(menu.LeftHeaderIcons) do
				local iconLayout = BuildIconButton(icon)

				if iconLayout ~= nil then
					headerLSC[#headerLSC + 1] = iconLayout
					LWidth = LWidth + 20 + Vector2(100, 100).x
				end
			end

			headerLSC[#headerLSC + 1] = BuildSeparator(20, 10)
		end

		local RWidth = 0
		local headerRSC = {
			[#headerRSC + 1] = BuildSeparator(20, 10)
		}

		if menu.RightHeaderIcons then
			for _, icon in ipairs(menu.RightHeaderIcons) do
				local iconLayout = BuildIconButton(icon)

				if iconLayout ~= nil then
					headerRSC[#headerRSC + 1] = iconLayout
					RWidth = RWidth + 20 + Vector2(100, 100).x
				end
			end
		end

		local headerSC = {}

		table.insert(headerSC, {
			Class = "TypeGroup_H",
			SubContents = headerLSC
		})

		if LWidth < RWidth then
			table.insert(headerSC, BuildSeparator(RWidth - LWidth, 10))
		end

		table.insert(headerSC, {
			Class = "TypeGroup_V",
			SubContents = headerCSC
		})

		if RWidth < LWidth then
			table.insert(headerSC, BuildSeparator(LWidth - RWidth, 10))
		end

		table.insert(headerSC, {
			Class = "TypeGroup_H",
			SubContents = headerRSC
		})

		sc[#sc + 1] = {
			Class = "TypeGroup",
			SubContents = {
				{
					Class = "TypeImage",
					Pow22 = true,
					Image = Media_KasperTabHeadersBackground,
					Scale2 = menu.HeaderImageScale or Vector2(2.2, 1.5)
				},
				{
					Class = "TypeGroup_H",
					SubContents = headerSC
				}
			}
		}
	end

	if separatorAfterTitle then
		sc[#sc + 1] = separatorAfterTitle
	end

	local selectedId = nil
	local selectedIdPrio = 10000

	for i = 1, #menu.Inputs do
		local input = menu.Inputs[i]
		local visible = true

		if input.IsVisible then
			visible = input.IsVisible()
		elseif input.IsVisibleCallback and _G[input.IsVisibleCallback] then
			visible = _G[input.IsVisibleCallback]()
		end

		if visible then
			local entry = nil

			if input.Separator then
				entry = BuildSeparator(10, input.Separator)
			else
				entry = BuildButtonChevrons("entry_" .. input.Text, _EngineFuncs[28](LOC(input.Text)))
				entry.TextNotLoc = input.Text
				entry.PlaySoundOnHover = "Play_UI_Menu_Button"
				entry.ExtendBorder = Vector4(20, 20, 20, 20)
				entry.Callback = {
					FunctionName = "ButtonCallback",
					LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
					Param = {
						inputIndex = i,
						fname = input.CallBack,
						params = input.CallBackParam,
						SelectSound = input.SelectSound,
						RemoveMenu = input.RemoveMenu,
						FadeOutTime = input.FadeOutTime,
						StartNetSessionPrivate = input.StartNetSessionPrivate,
						NetSessionMode = input.NetSessionMode
					}
				}
			end

			table.insert(sc, entry)

			if entry.Id and input.SelectedIdPrio and input.SelectedIdPrio < selectedIdPrio then
				selectedId = entry.Id
				selectedIdPrio = input.SelectedIdPrio
			end
		end
	end

	if menu.Vignettes then
		local vigLayout = {
			Class = "TypeGroup_H",
			DrawHoveredAfter = true,
			SubContents = {}
		}

		for _, vig in ipairs(menu.Vignettes) do
			local vigVisible = true

			if vig.IsVisible and not vig.IsVisible() then
				vigVisible = false
			end

			if vig.IsVisibleCallback and _G[vig.IsVisibleCallback] and not _G[vig.IsVisibleCallback]() then
				vigVisible = false
			end

			if vigVisible then
				local callback = {
					FunctionName = "ButtonCallback",
					LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
					Param = {
						fname = vig.CallBack,
						params = vig.CallBackParam,
						SelectSound = vig.SelectSound,
						RemoveMenu = vig.RemoveMenu,
						FadeOutTime = vig.FadeOutTime,
						StartNetSessionPrivate = vig.StartNetSessionPrivate,
						NetSessionMode = vig.NetSessionMode
					}
				}
				local desctext = vig.Desc
				local enabled = true

				if vig.IsEnableCallback and _G[vig.IsEnableCallback] then
					enabled = _G[vig.IsEnableCallback]()

					if not enabled then
						if enableOnlineRestriction and vig.DescWhenOffline then
							desctext = vig.DescWhenOffline
						elseif vig.DescWhenDisabled then
							desctext = vig.DescWhenDisabled
						end

						callback = nil
					end
				end

				local entry = {
					TextScale = 1,
					Class = "TypeVignette",
					DescScale = 0.5,
					PlaySoundOnHover = "Play_UI_Menu_Button",
					Id = "Vignette" .. vig.Text,
					Color = vig.Color,
					BorderColor = vig.Color,
					Text = _EngineFuncs[28](LOC(vig.Text)),
					TextNotLoc = vig.Text,
					Desc = desctext and LOC(desctext) or nil,
					DescNotLoc = desctext,
					CharMargin = Vector4(0, 0, 0, 5),
					Image = MenuImages[vig.Image],
					Icon = MenuIcon[vig.Icon],
					Enabled = enabled,
					Callback = callback
				}

				table.insert(vigLayout.SubContents, entry)

				if vig.SelectedIdPrio and vig.SelectedIdPrio < selectedIdPrio then
					selectedId = entry.Id
					selectedIdPrio = vig.SelectedIdPrio
				end
			end
		end

		if #vigLayout.SubContents > 4 then
			for _, vig in ipairs(vigLayout.SubContents) do
				vig.Width = 375
				vig.Height = 420
			end
		end

		table.insert(sc, vigLayout)
	end

	if IsMainMenu() then
		table.insert(sc, {
			Scale = 0.7,
			TextNotLoc = "COPYRIGHT",
			Class = "TypeText",
			ExtendBorder = _FFILocalFuncs[203]() * 40,
			Text = LOC("COPYRIGHT"),
			TextOffsetDraw = Vector4(0, -230, 0)
		})
	end

	local db = {
		Priority = 11,
		Class = "TypeGroup_V",
		UpdateLoc = true,
		Id = menu.Id or "MenuID",
		Color = Vector4(0, 0, 0, 0),
		SubContents = sc,
		SelectedId = selectedId
	}
	local matrixpauzebackground = Matrix() * 1
	matrixpauzebackground.T.z = -30
	matrixpauzebackground.T.y = -111
	local matrixpauzebackgroundframe = Matrix() * 1
	matrixpauzebackgroundframe.T.z = 30
	matrixpauzebackgroundframe.T.y = -111

	if menu.BackgroundImage then
		db.Class = "TypeGroup"
		db.SubContents = {
			{
				Class = "TypeImage",
				Pow22 = true,
				Image = Media_KasperMenuBackground,
				Scale2 = Vector2(1.6, 0.95),
				EffectMatrix = matrixpauzebackground
			},
			{
				Class = "TypeImage",
				Pow22 = true,
				Image = Image_BackgroundFrame,
				Scale2 = Vector2(1.6, 0.95),
				EffectMatrix = matrixpauzebackgroundframe
			},
			{
				Class = "TypeGroup_V",
				SubContents = sc
			}
		}
	end

	if menu.UpdateCallback and _G[menu.UpdateCallback] then
		db.Callback = {
			LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
			Update = menu.UpdateCallback
		}
	end

	db.MatrixOffset = Matrix():Clone()
	db.MatrixOffset.T.y = menu.HeadLogo and 100 or 50

	return db
end

function OnPlayStationPlusClosed()
	if PSPlusParams == nil then
		return
	end

	PSPlusParams = {
		Result = _CScript.S071605982414116421615808023498570398425() and not enableOnlineRestriction
	}

	if PSPlusParams.Result == nil then
		PSPlusParams.Result = true
	end

	if MenuState_Current == 13 then
		_EngineFuncs[356](ManDialogBoxes, "MDB_LockMenuOff", "PSPlus", false)

		local luaPlayer = _EngineFuncs[352](WorldAI, 44)

		if luaPlayer then
			_EngineFuncs[356](luaPlayer, "SetBind", false, "PSPlus")
		end
	end
end

_EngineFuncs[75](OnPlayStationPlusClosed)

function OnPlayStationPlayTogetherHostEvent(result, list)
	_CScript.S07180981841522120798285802349857039842514632527848199495()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Versus")
	ButtonCallback({
		fname = "LaunchLobby",
		NetSessionMode = "Private"
	})
end

_EngineFuncs[71](OnPlayStationPlayTogetherHostEvent)
