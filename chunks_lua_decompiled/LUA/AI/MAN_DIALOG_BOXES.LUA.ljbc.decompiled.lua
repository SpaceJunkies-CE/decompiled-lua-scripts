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
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_TOOLS.LUA")
dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_FRIENDS.LUA")
dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_PLAYERS.LUA")
dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_OPTIONS.LUA")
dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_LEADERBOARD.LUA")
dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_INFORMATIONS.LUA")
dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_TUTORIAL.LUA")
dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_VERSUSAI.LUA")
dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_CONFIRMATION.LUA")

MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")

function PreloadAI()
	DBTools_Preload()
	DBPlayers_Preload()
	DBFriends_Preload()
	DBOptions_Preload()
	DBInfos_Preload()
	DBLeaderboard_Preload()
	DBTuto_Preload()
	DBGenVig_Preload()
	DBHeight_Preload()

	LUA_WorldAI = MEDIA_Preload(".\\LUA\\WORLD_AI.LUA")
	LUA_LoadingScreen = MEDIA_Preload(".\\LUA\\OBJECTS\\LOADING_SCREEN.LUA")
	LUA_ManSave = MEDIA_Preload(".\\LUA\\AI\\MAN_SAVE.LUA")
	LUA_ManMenuWorld = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")

	return MediasToPreload
end

function InitAI(obj)
	this = {
		SndID = _CScript.S089407029592557573503077023498570398("MAN_DIALOG_BOXES")
	}

	_EngineFuncs[377](100, "MDB_UpdateAI")
	_EngineFuncs[377](201, "MDB_OnMapLoaded")
	_EngineFuncs[377](202, "MDB_OnLocalPlayerSpawned")
	_EngineFuncs[377](263, "MDB_OnBeforeWorldDestroy")
	_EngineFuncs[377](264, "MDB_OnLocChanged")
	_EngineFuncs[377](304, "MDB_OnIsPadModChanged")
	_EngineFuncs[377](303, "MDB_OnIsRudderChanged")
end

MDB_SaveReady = false

function UpdateSaveReady()
	if not _EngineFuncs[359](LUA_ManSave, "IsReadyAI") then
		return
	end

	MDB_SaveReady = true

	DBOptions_Init()
	_EngineFuncs[353](LUA_WorldAI, 31, true)
end

MDB_DisplayOnlyTop = true

function MDB_UpdateAI()
	if not MDB_SaveReady then
		UpdateSaveReady()

		return
	end

	MDB_MainMenuUpdate()

	if LUA_LoadingScreen and not _CScript.S06701413753424859944311602349857039() then
		local loadingscreen = (not _EngineFuncs[352](LUA_LoadingScreen, 0) or false) and true

		MDB_LockMenuOff("LoadingScreen", loadingscreen)
	end

	if not MDB_CanOpenMenu then
		return
	end

	MDB_MsgUpdate()
	_EngineFuncs[353](-1, 0, #MDB_Stack)

	if #MDB_Stack == 0 then
		return
	end

	if MDB_DisplayOnlyTop then
		local i = #MDB_Stack
		local db = MDB_Stack[i]
		local resultUpdate = nil

		if db.Update and _G[db.Update] then
			resultUpdate = _G[db.Update](db)
		elseif db.Callback and db.Callback.LuaIndex and db.Callback.Update then
			resultUpdate = _EngineFuncs[359](db.Callback.LuaIndex, db.Callback.Update)
		end

		if resultUpdate ~= nil and MDB_Stack[i] ~= nil then
			MDB_Stack[i] = resultUpdate
			db = resultUpdate
			db.AlreadySent = nil
		end

		local allowInteraction = true

		if not _EngineFuncs[352](LUA_DialogBox, 1) then
			allowInteraction = not MDB_InteractionLocked
		end

		if allowInteraction ~= db.AllowInteraction then
			db.AllowInteraction = allowInteraction
			db.AlreadySent = nil
		end

		if db.AlreadySent then
			db = {
				KeepOld = true,
				Id = db.Id
			}
		else
			db.AlreadySent = true
		end

		ADD_DialogBox(db)
	else
		for i = 1, #MDB_Stack do
			local db = MDB_Stack[i]

			if db.Update and _G[db.Update] then
				MDB_Stack[i] = _G[db.Update](db) or db
			end
		end

		for i, db in pairs(MDB_Stack) do
			ADD_DialogBox(db)
		end
	end
end

function MDB_OnMapLoaded()
	if _CScript.S06701413753424859944311602349857039() then
		MDB_SetCanOpenMenu(true)

		return
	end

	MDB_OpenFriendsAfterMapLoaded = nil

	MDB_ResetAllLockMenu()
	MDB_LockMenuOff("Main", true)
	MDB_RemoveAll()

	if _CScript.S0668067580858340218909670234985703984() then
		local isLobby = _EngineFuncs[357](LUA_ManMenuWorld, "IsCurrentWorldLobby")

		if isLobby then
			local isFriendsTeam = _EngineFuncs[357](ManNet, "IsFriendsTeamSession")

			if isFriendsTeam then
				local playerCount = 6
				playerCount = _CScript.S0012161490807920329185850234985703984251463("3v3") and 6 or 4
				local friendNeeded = math.floor(playerCount * 0.5) - 1

				if _CScript.S06480850196831883486609502349857039() <= friendNeeded then
					MDB_OpenFriendsAfterMapLoaded = true
				end
			end
		end
	end
end

function MDB_OnLocalPlayerSpawned()
	MDB_LockMenuOff("Main", false)
end

function MDB_OnBeforeWorldDestroy()
	MDB_LockMenuOff("Main", true)
end

function MDB_OnMainMenuOpened()
	MDB_MainMenuOpened = true
end

function MDB_OnMainMenuClosed()
	MDB_RemoveAll()

	MDB_MainMenuOpened = false
end

function MDB_OnLocChanged()
	AILIB_OnLanguageChange()

	for i, db in pairs(MDB_Stack) do
		if db.UpdateLoc then
			MDB_UpdateLoc(db)
		end
	end

	DBOptions_OnLocChanged()
end

function MDB_UpdateLoc(content)
	if content.TextNotLoc then
		content.Text = _EngineFuncs[28](LOC(content.TextNotLoc))
	end

	if content.DescNotLoc then
		content.Desc = LOC(content.DescNotLoc)
	end

	if content.SubContents then
		for key, sc in pairs(content.SubContents) do
			MDB_UpdateLoc(sc)
		end
	end
end

function MDB_OnIsPadModChanged(ispadmode)
	IsPadMode = ispadmode

	DBInfos_OnIsPadModChanged(ispadmode)
	DBOptions_OnIsPadModChanged(ispadmode)
end

function MDB_OnIsRudderChanged(isRudder)
	DBOptions_OnIsRudderChanged(isRudder)
end

local DBParams = dofile(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX_PARAMS.LUA")
MDB_Stack = {}

function MDB_StackDebugDisplay(text)
	_EngineFuncs[349](text)

	for i, db in ipairs(MDB_Stack) do
		_EngineFuncs[349]("MDB_Stack[", i, "] = ", db.Id)
	end
end

function MDB_RefreshSentState()
	for _, db in ipairs(MDB_Stack) do
		db.AlreadySent = nil
	end
end

function MDB_Push(db)
	if not db then
		return
	end

	if DBParams then
		if DBParams.ManDialogBoxScale2D then
			db.MatrixOffset2D = (db.MatrixOffset or Matrix()) * DBParams.ManDialogBoxScale2D
		end

		if DBParams.ManDialogBoxScale then
			db.MatrixOffset = (db.MatrixOffset or Matrix()) * DBParams.ManDialogBoxScale
		end
	end

	MDB_Stack[#MDB_Stack + 1] = db

	MDB_RefreshSentState()
end

function MDB_Pop(_doCB)
	if #MDB_Stack == 0 then
		return
	end

	if _doCB then
		local cb = MDB_Stack[#MDB_Stack].Callbacks

		if cb and cb.LuaIndex and cb.OnRemoved then
			_EngineFuncs[356](cb.LuaIndex, cb.OnRemoved)
		end
	end

	MDB_Stack[#MDB_Stack] = nil

	MDB_RefreshSentState()
end

function MDB_IsTop(id)
	if #MDB_Stack == 0 then
		return
	end

	return MDB_Stack[#MDB_Stack].Id == id
end

function MDB_Remove(id)
	if MDB_IsTop(id) then
		MDB_Pop(false)
	end

	local newStack = {}

	for i = 1, #MDB_Stack do
		if MDB_Stack[i].Id ~= id then
			table.insert(newStack, MDB_Stack[i])
		end
	end

	MDB_Stack = newStack

	MDB_RefreshSentState()
end

function MDB_RemoveAll()
	while #MDB_Stack > 0 do
		MDB_Pop(true)
	end
end

function MDB_RemoveAllButFirst()
	while #MDB_Stack > 1 do
		MDB_Pop(true)
	end

	MDB_RefreshSentState()
end

function MDB_RemoveTop(leaveFirst)
	local num = leaveFirst and 1 or 0

	if num < #MDB_Stack then
		MDB_Pop(true)
	end

	MDB_RefreshSentState()
end

MDB_InteractionLocked = false

function MDB_LockInteraction(lock)
	MDB_InteractionLocked = lock
end

function MDB_WaitDialogInProgress()
	if #MDB_Stack == 0 then
		return false
	end

	return MDB_Stack[#MDB_Stack].IsWaitDialog
end

function MDB_OpenOrUpdate(_db)
	for i, dbinstack in ipairs(MDB_Stack) do
		if dbinstack.Id == _db.Id then
			MDB_Stack[i] = _db

			return
		end
	end

	MDB_RemoveAll()
	MDB_Push(_db)
	MDB_OnMainMenuOpened()
end

MDB_MsgStack = {}
MDB_MsgId = 0
MDB_MsgPushRequest = nil

function MDB_MsgPush(text, id)
	if not MDB_CanOpenMenu then
		MDB_MsgPushRequest = {
			Text = text,
			Id = id
		}

		return
	end

	if id == nil then
		MDB_MsgId = MDB_MsgId + 1
		id = "MsgBox" .. tostring(MDB_MsgId)
	end

	local db = DBMsg_CreateLayout({
		Id = id,
		Message = text
	})
	db.AnimTimer = 0
	db.Animation = "Start"
	db.LinkTo = "MenuID"
	db.MatrixOffset = Matrix() * 1
	db.Blend = {
		Ratio = 3000,
		Mode = 3,
		ZeroDistance = 25,
		DiffMultiplier = Vector4(1, 1, 2, 1),
		ConstraintBoxMul = Vector4(10, 5, 0, 0)
	}

	MDB_MsgAnimation.Init(db, MDB_MsgAnimation[db.Animation])

	MDB_MsgStack[#MDB_MsgStack + 1] = db
end

function MDB_MsgPop()
	MDB_MsgStack[#MDB_MsgStack] = nil
end

function MDB_MsgIsTop(id)
	if #MDB_MsgStack == 0 then
		return
	end

	return MDB_MsgStack[#MDB_MsgStack].Id == id
end

function MDB_MsgRemove(id)
	if MDB_IsTop(id) then
		MDB_MsgPop()
	end

	local newStack = {}

	for i = 1, #MDB_MsgStack do
		if MDB_MsgStack[i].Id ~= id then
			table.insert(newStack, MDB_MsgStack[i])
		end
	end

	MDB_MsgStack = newStack
end

function MDB_MsgRemoveAll()
	MDB_MsgStack = {}
end

MDB_MsgAnimation = {
	Start = {
		Time = 0,
		Next = "Appear",
		ScaleEnd = 10,
		PosEnd = Vector2(0, 0),
		ColorEnd = Vector4()
	},
	Appear = {
		ScaleEnd = 1,
		Next = "Stay",
		Time = 500,
		ScaleBump = true,
		ColorEnd = Vector4(1, 1, 1, 2)
	},
	Stay = {
		Time = 1000,
		Next = "Disappear"
	},
	Disappear = {
		ScaleEnd = 0.1,
		Time = 300,
		ColorEnd = Vector4(0, 0, 0, 0)
	},
	ComputePosition = function (db, anim, ratio)
		ratio = 3 * ratio * ratio - 2 * ratio * ratio * ratio
		local pos = db.AnimPosEnd * ratio + db.AnimPosStart * (1 - ratio)

		return Vector4(pos.x, pos.y, 0, 1)
	end,
	ComputeScale = function (db, anim, ratio)
		if anim.ScaleBump then
			ratio = 3.5 * ratio * ratio - 2.5 * ratio * ratio * ratio
		end

		return db.AnimScaleEnd * ratio + db.AnimScaleStart * (1 - ratio)
	end,
	ComputeColor = function (db, anim, ratio)
		return db.AnimColorEnd * ratio + db.AnimColorStart * (1 - ratio)
	end,
	Compute = function (db, anim)
		local ratio = math.min(math.max(0, db.AnimTimer / anim.Time), 1)
		db.MatrixOffset = Matrix() * MDB_MsgAnimation.ComputeScale(db, anim, ratio)
		db.MatrixOffset.T = MDB_MsgAnimation.ComputePosition(db, anim, ratio)
		db.MatrixOffset.T.z = 50
		db.SubContents[1].Color = MDB_MsgAnimation.ComputeColor(db, anim, ratio)
		db.SubContents[2].Color = db.SubContents[1].Color
	end,
	Init = function (db, anim)
		if anim.Init then
			anim.Init(db, anim)
		end

		db.AnimPosEnd = anim.PosEnd or db.AnimPosEnd
		db.AnimColorEnd = anim.ColorEnd or db.AnimColorEnd
		db.AnimScaleEnd = anim.ScaleEnd or db.AnimScaleEnd
	end
}

function MDB_MsgUpdate()
	if MDB_MsgPushRequest then
		local req = MDB_MsgPushRequest
		MDB_MsgPushRequest = nil

		MDB_MsgPush(req.Text, req.Id)
	end

	local newStack = {}
	local count = 0

	for i, db in pairs(MDB_MsgStack) do
		if count >= 1 then
			table.insert(newStack, db)
		else
			local anim = MDB_MsgAnimation[db.Animation]
			db.AnimTimer = db.AnimTimer + _CScript.S0920048163272665575829650234985703984()

			if anim.Time < db.AnimTimer then
				db.AnimTimer = db.AnimTimer - anim.Time

				if not anim.Next then
					anim = nil
				else
					db.Animation = anim.Next
					anim = MDB_MsgAnimation[db.Animation]
					db.AnimPosStart = db.AnimPosEnd
					db.AnimColorStart = db.AnimColorEnd
					db.AnimScaleStart = db.AnimScaleEnd

					MDB_MsgAnimation.Init(db, anim)
				end
			end

			if anim then
				MDB_MsgAnimation.Compute(db, anim)
				table.insert(newStack, db)
				ADD_DialogBox(db)

				count = count + 1
			end
		end
	end

	MDB_MsgStack = newStack
end

MDB_CanOpenMenu = false

function MDB_SetCanOpenMenu(value)
	if MDB_CanOpenMenu == value then
		return
	end

	MDB_CanOpenMenu = value

	if not MDB_CanOpenMenu and MDB_MainMenuOpened then
		MDB_RemoveAll()
	end

	if MDB_CanOpenMenu and MDB_OpenFriendsAfterMapLoaded then
		MDB_OpenFriendsAfterMapLoaded = nil

		MDB_PushFriends({
			Id = "DialogFriends",
			Priority = 16
		})
		MDB_OnMainMenuOpened()
	end

	_EngineFuncs[387](199, value)
end

MDB_CanLeaveMenu = true

function MDB_SetCanLeaveMenu(value)
	if MDB_CanLeaveMenu == value then
		return
	end

	MDB_CanLeaveMenu = value
end

MDB_LockMenuOffReasons = {
	Main = true
}

function MDB_LockMenuOff(reason, value)
	if value then
		if MDB_LockMenuOffReasons[reason] then
			return
		end

		MDB_LockMenuOffReasons[reason] = true
	else
		if not MDB_LockMenuOffReasons[reason] then
			return
		end

		MDB_LockMenuOffReasons[reason] = nil
	end

	local count = 0

	for _ in pairs(MDB_LockMenuOffReasons) do
		count = count + 1
	end

	local canOpen = count == 0

	MDB_SetCanOpenMenu(count == 0)
end

MDB_LockMenuOnReasons = {}

function MDB_LockMenuOn(reason, value)
	MDB_LockMenuOnReasons[reason] = value and true or nil
	local count = 0

	for _ in pairs(MDB_LockMenuOnReasons) do
		count = count + 1
	end

	local canLeave = count == 0

	MDB_SetCanLeaveMenu(count == 0)
end

function MDB_ResetAllLockMenu()
	local lockToKeep = {
		Main = MDB_LockMenuOffReasons.Main,
		LoadingScreen = MDB_LockMenuOffReasons.LoadingScreen
	}
	MDB_LockMenuOffReasons = lockToKeep
	MDB_LockMenuOnReasons = {}
end

function MDB_LockMenuDump()
	_EngineFuncs[349]("Menu Lock off reasons :", MDB_LockMenuOffReasons)
	_EngineFuncs[349]("Menu Lock on reasons :", MDB_LockMenuOnReasons)
end

MDB_MainMenuEnterDone = false
MDN_MainMenuBindDone = false
MDB_MainMenuOpened = false
MDB_MainMenuLockInertia = 0

function MDB_MainMenuUpdate()
	if MDB_MainMenuOpened and #MDB_Stack == 0 then
		MDB_MainMenuOpened = false
	end

	local lockDetected = MDB_MainMenuOpened or MDB_MenuOpening

	if not lockDetected then
		for i, db in pairs(MDB_Stack) do
			if db.LockPlayer then
				lockDetected = true
			end
		end
	end

	if lockDetected then
		MDB_MainMenuLockInertia = 30
	elseif MDB_MainMenuLockInertia > 0 then
		MDB_MainMenuLockInertia = MDB_MainMenuLockInertia - 1
		lockDetected = true
	end

	if lockDetected then
		if not MDB_MainMenuEnterDone then
			_EngineFuncs[387](197)

			MDB_MainMenuEnterDone = true
		end

		if not MDN_MainMenuBindDone then
			if _EngineFuncs[352](LUA_WorldAI, 56) then
				_EngineFuncs[356](MAN_GAME, "LockPlayers", true, true)

				MDN_MainMenuBindDone = true
			else
				local LocalPlayer = _EngineFuncs[352](LUA_WorldAI, 44)

				if LocalPlayer then
					_EngineFuncs[356](LocalPlayer, "SetBind", true, "Menu")

					MDN_MainMenuBindDone = true
				end
			end
		end
	else
		if MDB_MainMenuEnterDone then
			_EngineFuncs[387](198)

			MDB_MainMenuEnterDone = false
		end

		if MDN_MainMenuBindDone then
			if _EngineFuncs[352](LUA_WorldAI, 56) then
				_EngineFuncs[356](MAN_GAME, "LockPlayers", false, true)

				MDN_MainMenuBindDone = false
			else
				local localPlayer = _EngineFuncs[352](LUA_WorldAI, 44)

				if localPlayer then
					_EngineFuncs[356](localPlayer, "SetBind", false, "Menu")

					MDN_MainMenuBindDone = false
				end
			end
		end
	end
end

function IsFirstLaunch()
	return _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "PlayerHeight") == nil
end

MDB_EpilepsieWarningDone = false

function MDB_PushEpilepsieWarning()
	if MDB_EpilepsieWarningDone then
		return false
	end

	local msgId = "WARNING_before_playing"

	if IsPS4() then
		msgId = "WARNING_before_playing_PS4"
	elseif INPUT_IsNoVR() then
		msgId = "WARNING_before_playing_NoVR"
	end

	local params = {
		Priority = 200,
		OnConfirm = "MDB_OnEpilepsieWarningOk",
		YesButtonText = "MENUSPEC_OK",
		ImageScale = 3.2,
		SelectedId = "ButtonYes",
		MessageScale = 0.9,
		Id = "EpilepsieWarning",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		Message = LOC(msgId),
		ImageColor = Vector4(1, 1, 1, 1) * 0.5
	}

	if not IsPS4() and _EngineFuncs[357](MAN_LOCA, "GetTextLanguageShortName") == "KR" then
		params.ImageScale = 4.5
	end

	local db = DBConfirmation_CreateLayout(params)
	local panelInfo = {
		Class = "TypeGroup",
		RoundBorderRadius = 20,
		Color = _FFILocalFuncs[203]() * 0.3,
		SubContents = {
			{
				Class = "TypeText",
				Scale = 0.8,
				ExtendBorder = _FFILocalFuncs[203]() * 40,
				Text = LOC("MENUSPEC_HealthWarningHelp")
			}
		}
	}

	table.insert(db.SubContents, BuildSeparator(10, 50))
	table.insert(db.SubContents, panelInfo)
	MDB_Push(db)

	return true
end

function MDB_OnEpilepsieWarningOk()
	MDB_EpilepsieWarningDone = true

	MDB_Remove("EpilepsieWarning")
end

MDB_PostureChoiceDone = false

function MDB_PushPostureChoice()
	MDB_PostureChoiceDone = not IsFirstLaunch()

	if MDB_PostureChoiceDone then
		return false
	end

	local params = {
		SelectedId = "PostureSitting",
		Id = "PostureChoice",
		Priority = 200,
		OnClosed = "MDB_OnPostureChoiceClosed",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		Vignettes = {
			"PostureSitting",
			"PostureStanding"
		}
	}
	db = DBGenVig_Create(params)

	if not db then
		return false
	end

	db.LockPlayer = true

	MDB_Push(db)

	return true
end

function MDB_OnPostureChoiceClosed()
	MDB_PostureChoiceDone = true

	MDB_Remove("PostureChoice")
end

MDB_TrackingChoiceDone = false

function MDB_PushTrackingChoice()
	MDB_TrackingChoiceDone = not IsFirstLaunch()

	if MDB_TrackingChoiceDone then
		return false
	end

	local vignettes, default = nil

	if _EngineFuncs[359](LUA_ManSave, "SAVE_Get", "Posture") == "Sitting" then
		vignettes = {
			"SittingTracking180",
			"SittingTracking360"
		}
		default = "SittingTracking180"
	else
		vignettes = {
			"StandingTracking180",
			"StandingTracking360"
		}
		default = "StandingTracking360"
	end

	local params = {
		Id = "TrackingChoice",
		Priority = 200,
		OnClosed = "MDB_OnTrackingChoiceClosed",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		Vignettes = vignettes,
		SelectedId = default
	}
	db = DBGenVig_Create(params)

	if not db then
		return false
	end

	db.LockPlayer = true

	MDB_Push(db)

	return true
end

function MDB_OnTrackingChoiceClosed()
	MDB_TrackingChoiceDone = true

	MDB_Remove("TrackingChoice")
end

MDB_LeadingHandChoiceDone = false

function MDB_PushLeadingHandChoice()
	MDB_LeadingHandChoiceDone = not IsFirstLaunch()

	if MDB_LeadingHandChoiceDone then
		return false
	end

	local params = {
		SelectedId = "LeadingHandRight",
		Id = "LeadingHandChoice",
		Priority = 200,
		OnClosed = "MDB_OnLeadingHandChoiceClosed",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		Vignettes = {
			"LeadingHandLeft",
			"LeadingHandRight"
		}
	}
	db = DBGenVig_Create(params)

	if not db then
		return false
	end

	db.LockPlayer = true

	MDB_Push(db)

	return true
end

function MDB_OnLeadingHandChoiceClosed()
	MDB_LeadingHandChoiceDone = true

	MDB_Remove("LeadingHandChoice")
end

MDB_HeightChoiceDone = false

function MDB_PushHeightChoice()
	MDB_HeightChoiceDone = not IsFirstLaunch()

	if MDB_HeightChoiceDone then
		return false
	end

	local params = {
		Id = "HeightChoice",
		Priority = 200,
		OnClosed = "MDB_OnHeightChoiceClosed",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}
	db = DBHeight_Create(params)
	db.LockPlayer = true

	MDB_Push(db)

	return true
end

function MDB_OnHeightChoiceClosed()
	MDB_HeightChoiceDone = true

	MDB_Remove("HeightChoice")
end

function MDB_FinishHeightChoice()
	_EngineFuncs[357](LUA_ManSave, "SAVE_Set", "PlayerHeight", 180)

	MDB_HeightChoiceDone = true
end

MDB_LanguageChoiceDone = false
MDB_LanguageSavedValue = nil

function MDB_PushLanguageChoice()
	MDB_LanguageSavedValue = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "Language")

	if MDB_LanguageSavedValue ~= nil then
		_EngineFuncs[349]("##C808[MDB]##C999 Lang found in save : ", MDB_LanguageSavedValue)

		MDB_LanguageChoiceDone = true
	else
		MDB_LanguageChoiceDone = _EngineFuncs[357](MAN_LOCA, "SetLanguageFromIso3166", _EngineFuncs[313]())
	end

	if MDB_LanguageChoiceDone then
		return false
	end

	MDB_Push(MDB_BuildLanguageChoice())

	return true
end

function MDB_UpdateLanguageChoice(db)
	local textLanguage = _EngineFuncs[357](MAN_LOCA, "GetTextLanguageIndex")

	if db.TextLanguage ~= textLanguage then
		return MDB_BuildLanguageChoice()
	end

	return db
end

function MDB_BuildLanguageChoice()
	local textLanguage = _EngineFuncs[357](MAN_LOCA, "GetTextLanguageIndex")
	local LanguageLocNamesTable = _EngineFuncs[357](MAN_LOCA, "GetTextLanguageLocNamesTable")
	local text = LOC(LanguageLocNamesTable[textLanguage])
	local btprev = BuildButtonArrowLeft("MDB_OnPreviousLanguage", "PrevLanguage", 2)
	btprev.HoverFXAmplitude = 5
	local btnext = BuildButtonArrowRight("MDB_OnNextLanguage", "NextLanguage", 2)
	btnext.HoverFXAmplitude = 5
	local bttext = BuildButtonImageAndText("Language", nil, text, "MDB_Test", nil, {
		TextScale = 2,
		TextOffset = Vector4(0, 8, 0, 0)
	})
	bttext.Width = 700
	bttext.Height = 200
	local panelInfo = {
		Class = "TypeGroup",
		RoundBorderRadius = 20,
		Color = _FFILocalFuncs[203]() * 0.3,
		SubContents = {
			{
				Class = "TypeText",
				Scale = 0.5,
				ExtendBorder = _FFILocalFuncs[203]() * 40,
				Text = LOC("MENUSPEC_LanguageHelp")
			}
		}
	}
	bttext.HoverFXAmplitude = 3
	bttext.NavLeftId = "nonav"
	bttext.NavRightId = "nonav"
	local btok = BuildButtonChevrons("ButtonOk", LOC("MENUSPEC_OK"), "MDB_OnValidateLanguageChoice", nil, {
		Scale = 2
	})

	return {
		SelectedId = "Language",
		Update = "MDB_UpdateLanguageChoice",
		LockPlayer = true,
		Id = "LanguageChoice",
		Class = "TypeGroup_V",
		Priority = DialogBoxPrio_LanguageChoice,
		TextLanguage = textLanguage,
		SubContents = {
			{
				Class = "TypeGroup_H",
				SubContents = {
					btprev,
					bttext,
					btnext
				}
			},
			BuildSeparator(10, 50),
			btok,
			BuildSeparator(10, 50),
			panelInfo
		}
	}
end

function MDB_Test(a, params)
	if params.TriggerDirection == 1 then
		MDB_OnNextLanguage()
	elseif params.TriggerDirection == -1 then
		MDB_OnPreviousLanguage()
	else
		MDB_OnValidateLanguageChoice()
	end
end

function MDB_OnValidateLanguageChoice()
	MDB_LanguageChoiceDone = true

	MDB_Remove("LanguageChoice")

	if MDB_LanguageSavedValue ~= _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "Language") then
		_EngineFuncs[359](LUA_ManSave, "SAVE_AskForLocalSave")
		_EngineFuncs[359](LUA_ManSave, "SAVE_AskForSave")
	end
end

function MDB_OnNextLanguage()
	local textLanguage = _EngineFuncs[357](MAN_LOCA, "GetTextLanguageIndex")
	local LanguageLocNamesTable = _EngineFuncs[357](MAN_LOCA, "GetTextLanguageLocNamesTable")
	textLanguage = textLanguage + 1

	if textLanguage > #LanguageLocNamesTable then
		textLanguage = 1
	end

	_EngineFuncs[359](MAN_LOCA, "SetTextLanguageFromIndex", textLanguage)
end

function MDB_OnPreviousLanguage()
	local textLanguage = _EngineFuncs[357](MAN_LOCA, "GetTextLanguageIndex")
	local LanguageLocNamesTable = _EngineFuncs[357](MAN_LOCA, "GetTextLanguageLocNamesTable")
	textLanguage = textLanguage - 1

	if textLanguage < 1 then
		textLanguage = #LanguageLocNamesTable
	end

	_EngineFuncs[359](MAN_LOCA, "SetTextLanguageFromIndex", textLanguage)
end

function MDB_CreateConfirmation(params)
	local newparams = DeepCopy(params)
	newparams.Id = newparams.Id or "ConfirmationDialog"
	newparams.Priority = newparams.Priority or 20
	newparams.LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	newparams.OnConfirm = "MDB_OnConfirm"

	if params.OnCancel then
		newparams.OnCancel = "MDB_OnCancel"
	end

	newparams.CallbacksParam = {
		Id = newparams.Id,
		LuaIndex = params.LuaIndex,
		OnConfirm = params.OnConfirm,
		OnCancel = params.OnCancel,
		CallbacksParam = params.CallbacksParam
	}

	return DBConfirmation_CreateLayout(newparams)
end

function MDB_PushConfirmation(params)
	MDB_Push(MDB_CreateConfirmation(params))
end

function MDB_OnConfirm(params)
	MDB_Remove(params.Id)

	if params.LuaIndex and params.OnConfirm then
		_EngineFuncs[359](params.LuaIndex, params.OnConfirm, params.CallbacksParam)
	end
end

function MDB_OnCancel(params)
	MDB_Remove(params.Id)

	if params.LuaIndex and params.OnCancel then
		_EngineFuncs[359](params.LuaIndex, params.OnCancel, params.CallbacksParam)
	end
end

function MDB_PushWait(params)
	local newparams = DeepCopy(params)
	newparams.Id = newparams.Id or "WaitDialog"
	newparams.Priority = newparams.Priority or 21

	MDB_Push(DBWait_CreateLayout(newparams))
end

function MDB_PushOptions(params)
	local newparams = DeepCopy(params)
	newparams.Callbacks = {
		OnRemoved = "MDB_OptionsRemoved",
		OnOk = "MDB_OptionsClosed",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}

	MDB_Push(DBOptions_Create(newparams))
end

function MDB_OptionsClosed(params)
	MDB_Remove(params.Id)
	DBOptions_Destroy()
end

function MDB_OptionsRemoved()
	DBOptions_Destroy()
end

function MDB_PushInformations(params)
	local newparams = DeepCopy(params)
	newparams.Callbacks = {
		OnClosed = "MDB_InformationsClosed",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		ChainedCallbacks = params.Callbacks
	}

	MDB_Push(DBInfos_Create(newparams))
end

function MDB_InformationsClosed(params)
	MDB_Remove(params.Id)

	if params.Callbacks and params.Callbacks.OnClosed then
		_EngineFuncs[359](params.Callbacks.LuaIndex or _CScript.S03770792633994897650922102349857039842514(), params.Callbacks.OnClosed, params)
	end

	DBInfos_Destroy()
end

function MDB_PushLeaderboard(params)
	local newparams = DeepCopy(params)
	newparams.Callbacks = {
		OnClosed = "MDB_LeaderboardClosed",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		ChainedCallbacks = params.Callbacks
	}

	MDB_Push(DBLeaderboard_Create(newparams))
end

function MDB_LeaderboardClosed(params)
	MDB_Remove(params.Id)

	if params.Callbacks and params.Callbacks.OnClosed then
		_EngineFuncs[359](params.Callbacks.LuaIndex or _CScript.S03770792633994897650922102349857039842514, params.Callbacks.OnClosed, params)
	end

	DBLeaderboard_Destroy()
end

function MDB_PushTutorial(params)
	local newparams = DeepCopy(params)
	newparams.Callbacks = {
		OnClosed = "MDB_TutorialClosed",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}

	MDB_Push(DBTuto_Create(newparams))
end

function MDB_TutorialClosed(params)
	MDB_Remove(params.Id)

	if params.Callbacks and params.Callbacks.OnClosed then
		_EngineFuncs[359](params.Callbacks.LuaIndex or _CScript.S03770792633994897650922102349857039842514(), params.Callbacks.OnClosed, params)
	end

	DBTuto_Destroy()
end

function MDB_PushVersusAI(params)
	local newparams = DeepCopy(params)
	newparams.Callbacks = {
		OnClosed = "MDB_VersusAICancel",
		OnOk = "MDB_VersusAILaunch",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		ChainedCallbacks = params.Callbacks
	}

	MDB_Push(DBVersusAI_Create(newparams))
end

function MDB_VersusAICancel(params)
	MDB_Remove(params.Id)

	if params.Callbacks and params.Callbacks.OnClosed then
		_EngineFuncs[359](params.Callbacks.LuaIndex or _CScript.S03770792633994897650922102349857039842514, params.Callbacks.OnClosed, params)
	end

	DBVersusAI_Destroy()
end

function MDB_VersusAILaunch(params)
	if params.Callbacks and params.Callbacks.OnOk then
		_EngineFuncs[359](params.Callbacks.LuaIndex or _CScript.S03770792633994897650922102349857039842514, params.Callbacks.OnOk, params)
	end
end

function MDB_PushPlayers(params)
	local newparams = DeepCopy(params)
	newparams.Callbacks = {
		OnClosed = "MDB_PlayersClosed",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		ChainedCallbacks = params.Callbacks
	}

	MDB_Push(DBPlayers_Create(newparams))
end

function MDB_PlayersClosed(params)
	MDB_Remove(params.Id)

	if params.Callbacks and params.Callbacks.OnClosed then
		_EngineFuncs[359](params.Callbacks.LuaIndex or _CScript.S03770792633994897650922102349857039842514(), params.Callbacks.OnClosed, params)
	end

	DBPlayers_Destroy()
end

function MDB_PushFriends(params)
	local newparams = DeepCopy(params)
	newparams.Callbacks = {
		OnClosed = "MDB_FriendsClosed",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		ChainedCallbacks = params.Callbacks
	}

	MDB_Push(DBFriends_Create(newparams))
end

function MDB_FriendsClosed(params)
	MDB_Remove(params.Id)

	if params.Callbacks and params.Callbacks.OnClosed then
		_EngineFuncs[359](params.Callbacks.LuaIndex or _CScript.S03770792633994897650922102349857039842514(), params.Callbacks.OnClosed, params)
	end

	DBFriends_Destroy()
end
