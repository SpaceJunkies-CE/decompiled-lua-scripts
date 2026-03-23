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
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")

local function TRC_LogOut(...)
	_EngineFuncs[345](1, "##CD0F[TRC]##C999 ", ...)
end

MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_LOCA = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_LOCALIZATION.LUA")
MAN_DIALOG_BOXES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
WORLD_AI = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
m_MessageBox = nil
m_MessageBoxParams = nil
m_CurrentFailID = 0
m_CurrentResolution = 2

function PreloadAI()
	RudderImage = MEDIA_Preload(".\\DATA\\Assets\\UI\\MENUS\\RudderCalibration.png")
	Media_BackText = MEDIA_Preload("./DATA/Assets/UI/Menus/Fondtext.png")
end

function InitAI()
	TRC_LogOut("TRC Manager Initialized")
	SetStateOffline("Popup")
	SetState("Popup", "PopupInactive")
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](264, "OnLanguageChange")

	m_MessageBox = nil
	m_MessageBoxParams = nil

	_EngineFuncs[377](265, "OnSaveReady")
end

function OnSaveReady()
	local appReason = _FFILocalFuncs[110]()
	local quitReason = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "QuitReason")

	if quitReason or appReason then
		TRACK_SendTag("last.quit", {
			Reason = quitReason,
			AppReason = appReason
		})
		_EngineFuncs[356](MAN_SAVE, "SAVE_LocalSet", "QuitReason", nil)
	end
end

function UpdateAI()
	StateUpdate.Popup()
end

function OnLanguageChange()
	if m_MessageBox ~= nil and m_MessageBoxParams ~= nil then
		if m_MessageBoxParams.TitleId then
			m_MessageBoxParams.Title = LOC(m_MessageBoxParams.TitleId, m_MessageBoxParams.Param)
		end

		m_MessageBoxParams.Message = LOC(m_MessageBoxParams.MessageId)
		m_MessageBox = _EngineFuncs[359](MAN_DIALOG_BOXES, "BuildMessageBox", m_MessageBoxParams)
	end
end

function IsTRCPopupEnabled()
	return m_MessageBox ~= nil
end

function IsPS4()
	local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()

	return PlatformIndex == 1 or PlatformIndex == 2
end

function BuildPopupMessageForRudder()
	m_MessageBox = {
		Class = "TypeGroup",
		Priority = 255,
		AllowInteraction = false,
		Id = "TrcMessage",
		SubContents = {
			{
				Class = "TypeImage",
				Pow22 = true,
				Scale = 4.5,
				Image = Media_BackText
			},
			{
				Class = "TypeImage",
				Pow22 = true,
				Image = RudderImage
			},
			{
				Class = "TypeText",
				Text = LOC("TRC_RUDDER_BIP"),
				TextOffsetDraw = Vector4(210, 210, 0, 0)
			},
			{
				Class = "TypeText",
				Text = LOC("TRC_RUDDER_RELAX"),
				TextOffsetDraw = Vector4(0, -220, 0, 0)
			}
		}
	}
end

function BuildPopupMessage(trcFailId)
	local popUpTitle, popUpMessage = nil
	local popUpParam = ""

	if trcFailId == 65537 then
		popUpMessage = "TRC_PSVR_HEADSET_OFF"
		m_CurrentResolution = 3
	elseif trcFailId == 65538 then
		BuildPopupMessageForRudder()

		return
	else
		popUpTitle = _FFILocalFuncs[27](trcFailId)
		popUpMessage = _FFILocalFuncs[26](trcFailId)
		popUpParam = _FFILocalFuncs[25](trcFailId)
		m_CurrentResolution = _CScript.S0955147143106880346204390234985703984(trcFailId)
	end

	if string.find(popUpMessage, "NO_CONNECTION") then
		_EngineFuncs[356](MAN_SAVE, "SAVE_LocalSet", "QuitReason", "NO_CONNECTION")
	end

	local popUpTitleLoca = nil

	if popUpTitle then
		popUpTitleLoca = LOC(popUpTitle)
	end

	local popUpMessageLoca = LOC(popUpMessage, popUpParam)

	TRC_LogOut("##C00F -----------------------------------")
	TRC_LogOut("##C00F New TRC FAIL :")
	TRC_LogOut("##C00F Title: " .. (popUpTitleLoca or "no title"))
	TRC_LogOut("##C00F Message:" .. popUpMessageLoca)
	TRC_LogOut("##C00F -----------------------------------")

	local buttonText = "UNSUPPORTED BUTTON"

	if m_CurrentResolution == 0 then
		buttonText = LOC("TRC_EXIT_APPLICATION_BUTTON")
	elseif m_CurrentResolution == 1 then
		buttonText = LOC("TRC_RETURN_MAIN_MENU_BUTTON")
	elseif m_CurrentResolution == 2 then
		buttonText = LOC("TRC_OK_BUTTON")
	elseif m_CurrentResolution == 3 then
		buttonText = nil
	elseif m_CurrentResolution == 4 then
		buttonText = LOC("MENU_UbisoftClubAuth")
	end

	m_MessageBoxParams = {
		BackgroundScale = 2,
		FunctionName = "MessageBoxCallback",
		Id = "TrcMessage",
		TitleId = popUpTitle,
		Title = popUpTitleLoca,
		MessageId = popUpMessage,
		Param = popupParam,
		Message = popUpMessageLoca,
		Action = buttonText,
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}
	m_MessageBox = _EngineFuncs[359](MAN_DIALOG_BOXES, "BuildMessageBox", m_MessageBoxParams)
end

function GetCurrentFailID()
	local id = _CScript.S095209712121016804594074023498570398425146325278()

	if id == 0 then
		if IsPS4() and not _CScript.S09811270394213574386121902349857039() then
			id = 65537
		end

		if id == 0 and INPUT_RudderNeedCalibration() then
			local allowRudderMsg = _EngineFuncs[352](MAN_DIALOG_BOXES, 0) == 0

			if allowRudderMsg then
				local LocalPlayer = _EngineFuncs[352](WORLD_AI, 44)

				if LocalPlayer then
					allowRudderMsg = _EngineFuncs[352](LocalPlayer, 17)
				end

				if allowRudderMsg then
					id = 65538
				end
			end
		end
	end

	_EngineFuncs[353](-1, 0, id)

	return id
end

function PopupInactiveEnter()
	return
end

function PopupInactiveUpdate()
	m_CurrentFailID = GetCurrentFailID()

	if m_CurrentFailID ~= 0 then
		BuildPopupMessage(m_CurrentFailID)
		SetState("Popup", "PopupActive")
	end
end

function PopupInactiveExit()
	return
end

function PopupActiveEnter()
	local LocalPlayer = _EngineFuncs[352](WORLD_AI, 44)

	if LocalPlayer then
		_EngineFuncs[356](LocalPlayer, "SetBind", true, "TrcPopup")
	end
end

function PopupActiveUpdate()
	local currFailID = GetCurrentFailID()

	if m_CurrentFailID ~= currFailID then
		if currFailID ~= 0 then
			m_CurrentFailID = currFailID

			BuildPopupMessage(m_CurrentFailID)
		else
			m_MessageBox = nil
			m_MessageBoxParams = nil

			_EngineFuncs[356](MAN_SAVE, "SAVE_LocalSet", "QuitReason", nil)
			SetState("Popup", "PopupInactive")
		end
	end

	if m_MessageBox ~= nil then
		ADD_TRCDialogBox(m_MessageBox)
	end
end

function PopupActiveExit()
	local LocalPlayer = _EngineFuncs[352](WORLD_AI, 44)

	if LocalPlayer then
		_EngineFuncs[356](LocalPlayer, "SetBind", false, "TrcPopup")
	end
end

function MessageBoxCallback(bQuitApplication)
	if m_CurrentFailID < 65536 and _CScript.S09570821423754743567864802349857039842514(m_CurrentFailID) == false then
		TRC_LogOut("Trying to close an inexisting TRC fail, Id=" .. m_CurrentFailID)
	end

	SetState("Popup", "PopupInactive")

	if m_CurrentResolution == 0 then
		_EngineFuncs[334]()
	elseif m_CurrentResolution == 1 then
		if not _EngineFuncs[357](MAN_GAME, "IsMainMenu") then
			_EngineFuncs[356](MAN_GAME, "AskRestartToMapAtTime", nil, _CScript.S06610442268839753174928102349857039842() + 6000, true)
		end
	elseif m_CurrentResolution == 4 then
		_EngineFuncs[349]("[MAN_TRC] MessageBoxCallback - Launch Club button selected")
		_EngineFuncs[87]()
	end
end
