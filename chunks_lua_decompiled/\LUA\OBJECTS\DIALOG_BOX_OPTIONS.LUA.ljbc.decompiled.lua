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

local fr_to_scancode = {
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	14,
	15,
	nil,
	nil,
	nil,
	28,
	nil,
	nil,
	42,
	29,
	56,
	nil,
	58,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	1,
	nil,
	nil,
	nil,
	nil,
	57,
	73,
	81,
	79,
	71,
	57419,
	57416,
	57421,
	57424,
	nil,
	nil,
	nil,
	nil,
	83,
	83,
	nil,
	11,
	2,
	3,
	4,
	5,
	6,
	7,
	8,
	9,
	10,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	16,
	48,
	46,
	32,
	18,
	33,
	34,
	35,
	23,
	36,
	37,
	38,
	39,
	49,
	24,
	25,
	30,
	19,
	31,
	20,
	22,
	47,
	44,
	45,
	21,
	17,
	nil,
	nil,
	nil,
	nil,
	nil,
	82,
	79,
	80,
	81,
	75,
	76,
	77,
	71,
	72,
	73,
	55,
	78,
	nil,
	74,
	83,
	53,
	59,
	60,
	61,
	62,
	63,
	64,
	65,
	66,
	67,
	68,
	87,
	88,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	69,
	70,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	27,
	13,
	50,
	nil,
	51,
	52,
	40,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	43,
	26,
	41,
	53,
	nil,
	nil,
	86
}
local us_to_scancode = {
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	14,
	15,
	nil,
	nil,
	nil,
	28,
	nil,
	nil,
	42,
	29,
	56,
	nil,
	58,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	1,
	nil,
	nil,
	nil,
	nil,
	57,
	73,
	81,
	79,
	71,
	57419,
	57416,
	57421,
	57424,
	nil,
	nil,
	nil,
	nil,
	83,
	83,
	nil,
	11,
	2,
	3,
	4,
	5,
	6,
	7,
	8,
	9,
	10,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	30,
	48,
	46,
	32,
	18,
	33,
	34,
	35,
	23,
	36,
	37,
	38,
	50,
	49,
	24,
	25,
	16,
	19,
	31,
	20,
	22,
	47,
	17,
	45,
	21,
	44,
	nil,
	nil,
	nil,
	nil,
	nil,
	82,
	79,
	80,
	81,
	75,
	76,
	77,
	71,
	72,
	73,
	55,
	78,
	nil,
	74,
	83,
	53,
	59,
	60,
	61,
	62,
	63,
	64,
	65,
	66,
	67,
	68,
	87,
	88,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	69,
	70,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	39,
	13,
	51,
	12,
	52,
	53,
	41,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	43,
	27,
	40,
	nil,
	nil,
	nil,
	86
}

function fr_key_to_scancode(key)
	local res = fr_to_scancode[key]

	if not res then
		_EngineFuncs[351]("No mapping available for this key!")
	end

	return res
end

function us_key_to_scancode(key)
	local res = us_to_scancode[key]

	if not res then
		_EngineFuncs[351]("No mapping available for this key!")
	end

	return res
end

function scancode_to_key(keyboard, _scancode)
	local keytable = keyboard == "fr" and fr_to_scancode or us_to_scancode

	for key, scancode in pairs(keytable) do
		if scancode == _scancode then
			return key
		end
	end

	return nil
end

function key_to_scancode(keyboard, key)
	local keytable = keyboard == "fr" and fr_to_scancode or us_to_scancode

	return keytable[key]
end

function DBOptions_Preload()
	LUA_SidePanel = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\SIDEPANEL.LUA")
	LUA_ManAntiPuke = MEDIA_Preload(".\\LUA\\AI\\MAN_ANTIPUKE.LUA")
	LUA_PostEffect = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\POST_EFFECT.LUA")
	LUA_RenderLoop = MEDIA_Preload(".\\LUA\\RENDERLOOP.LUA")
	LUA_ManGame = MEDIA_Preload(".\\LUA\\AI\\MAN_GAME.LUA")
	LUA_Inputs = MEDIA_Preload(".\\LUA\\INPUTS_HEADER.LUA")
	LUA_GlobalFade = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\GLOBAL_FADE.LUA")
	LUA_ManNet = MEDIA_Preload(".\\LUA\\AI\\MAN_NET.LUA")
	LUA_ManFade = MEDIA_Preload(".\\LUA\\AI\\MAN_FADE.LUA")

	for _, tabitem in pairs(TabItems) do
		if tabitem.Preload then
			tabitem:Preload()
		end
	end

	ImageMicroJaugeBack = MEDIA_Preload("./DATA/Assets/UI/Menus/VolumeJaugeBack.png")
	ImageMicroJaugeFront = MEDIA_Preload("./DATA/Assets/UI/Menus/VolumeJaugeFront.png")
end

function ParseTabItemAndEntries(cbTabItem, cbEntry)
	for _, tabitem in pairs(TabItems) do
		if cbTabItem then
			cbTabItem(tabitem)
		end

		if tabitem.Entries then
			for _, entry in pairs(tabitem.Entries) do
				if cbEntry then
					cbEntry(entry)
				end
			end
		end
	end
end

function ParseEntries(tabitem, cbEntry)
	if tabitem and tabitem.Entries and cbEntry then
		for _, entry in pairs(tabitem.Entries) do
			if cbEntry then
				cbEntry(entry)
			end
		end
	end
end

DBOptions_SomethingSavedLocally = false

function DBOptions_SaveLocalSet(key, value)
	if _EngineFuncs[359](LUA_ManSave, "SAVE_LocalSetDeferred", key, value) then
		DBOptions_SomethingSavedLocally = true
		DBOptions_BeforeEventOptionsChanged = 2
	end
end

DBOptions_SomethingSaved = false

function DBOptions_SaveSet(key, value)
	if _EngineFuncs[359](LUA_ManSave, "SAVE_SetDeferred", key, value) then
		DBOptions_SomethingSaved = true
		DBOptions_BeforeEventOptionsChanged = 2
	end
end

function DBOptions_SetSaveDirty()
	DBOptions_SomethingSaved = true
	DBOptions_SomethingSavedLocally = true
end

function DBOptions_DoSave()
	if DBOptions_SomethingSavedLocally then
		DBOptions_SomethingSavedLocally = false

		_EngineFuncs[359](LUA_ManSave, "SAVE_AskForLocalSave")
	end

	if DBOptions_SomethingSaved then
		DBOptions_SomethingSaved = false

		_EngineFuncs[359](LUA_ManSave, "SAVE_AskForSave")
	end
end

function DBOptions_Init()
	FirstInitEver()
	DBOptions_OnSaveReady(true)
	_EngineFuncs[377](265, "DBOptions_OnSaveReady")
	_EngineFuncs[377](201, "DBOptions_OnMapLoaded")
end

function DBOptions_OnSaveReady(first)
	local options = {}

	if first then
		TabItemClearAllEntries()
	end

	ParseTabItemAndEntries(function (t)
		if first and t.Init then
			t:Init()
		end
	end, function (e, p)
		if e.Init then
			e:Init()
		end

		if e.GetIniValue then
			e:GetIniValue(options)

			if e.Apply then
				e.Apply(options)
			end
		end
	end)

	for _, entry in ipairs(TabItemEntriesAll) do
		if entry.ForceValueAfterSaveReady then
			entry:ForceValueAfterSaveReady()
		end
	end

	if DBOptions_BeforeEventOptionsChanged ~= nil then
		DBOptions_DoSave()

		DBOptions_BeforeEventOptionsChanged = nil

		_EngineFuncs[387](269)
	end
end

function DBOptions_OnMapLoaded()
	TabItemClearAllEntries()
	ParseTabItemAndEntries(function (t)
		if t.Init then
			t.Entries = nil

			t:Init()
		end
	end, nil)
end

function FirstInitEver()
	if _CScript.S0012161490807920329185850234985703984251463("build") then
		SetDefaultGraph(100, 100, true)

		return
	end

	local done = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "FirstInitEverDone")

	if done then
		return
	end

	DBOptions_SaveLocalSet("FirstInitEverDone", 1)

	local cpuPerf = _CScript.S0004060186494420309623450234985703()
	local gpuPerf = _CScript.S0007126940366091842183120234985703()

	if cpuPerf < 18 then
		DBOptions_SaveLocalSet("Reverb", false)
	else
		DBOptions_SaveLocalSet("Reverb", true)
	end

	SetDefaultGraph(cpuPerf, gpuPerf, true)
end

IniOptions = {}
CurOptions = {}

local function FillInitialOptions(params)
	ParseTabItemAndEntries(nil, function (e)
		if e.GetIniValue then
			e:GetIniValue(IniOptions)
		end
	end)
	GraphicsInit(IniOptions)

	CurOptions = DeepCopy(IniOptions)
end

function ValidateOptions(options)
	ParseTabItemAndEntries(nil, function (e)
		if e.SetValue then
			e.SetValue(options)
		end
	end)
	GraphicsValidate(options)
end

function CreateDlgOptionsLayout(params)
	local id = params and params.Id or DlgOptionsLayout and DlgOptionsLayout.Id or "DlgOptions"
	local prio = params and params.Priority or DlgOptionsLayout and DlgOptionsLayout.Priority or 12
	local activeTab = params and params.ActiveTab and params.ActiveTab or LastCurrentTab

	BuildTabLayout(activeTab)

	local matrixBackgroup = Matrix() * 1
	matrixBackgroup.T.z = -50
	local matrixBackframe = Matrix() * 1
	matrixBackframe.T.z = 10
	local matrixTitel = Matrix() * 1
	matrixTitel.T.z = 500
	matrixTitel.T.x = 500
	local buttonOk = BuildButtonChevrons("ButtonOk", LOC("MENUSPEC_OK"), "OnOk", nil, {
		Scale = 2,
		NavRightId = "nonav",
		NavLeftId = "nonav",
		HAlign = "right"
	})
	local buttonReset = BuildButtonChevrons("ButtonReset", LOC("MENUSPEC_DefaultValue"), "OnReset", nil, {
		HAlign = "left",
		NavLeftId = "nonav",
		NavRightId = "ButtonOk"
	})
	local bottomButtonLayout = {
		Class = "TypeGroup",
		Width = 1350,
		SubContents = {
			buttonOk
		}
	}
	result = {
		PlaySoundOnHover = "Play_UI_Menu_Button",
		Class = "TypeGroup",
		SaveLast = true,
		Id = id,
		Priority = prio,
		MatrixOffset = _FFILocalFuncs[147](Vector4(1, 1, 1, 1)),
		SubContents = {
			{
				Class = "TypeImage",
				Pow22 = true,
				Image = Media_KasperMenuBackground,
				Scale2 = Vector2(1.8, 1.65),
				EffectMatrix = matrixBackgroup
			},
			{
				Class = "TypeImage",
				Pow22 = true,
				Image = Image_BackgroundFrame,
				Color = Vector4(1, 1, 1, 1),
				Scale2 = Vector2(1.8, 1.65),
				EffectMatrix = matrixBackframe
			},
			{
				Class = "TypeGroup_V",
				RoundBorderRadius = 35,
				ExtendBorder = Vector4(20, 20, 0, 0) * 2,
				SubContents = {
					{
						Class = "TypeGroup_H",
						SubContents = {
							BuildLabelImageAndText(Media_BackTitle, LOC("MENU_OPTIONS_TITLE"), 1.4, {
								TextOffset = Vector4(0, 7, 1000, 0),
								TextColor = Vector4(1, 0.89, 0.4, 0.8)
							}),
							BuildSeparator(800, 0)
						}
					},
					TabLayout,
					bottomButtonLayout
				}
			}
		},
		ButtonOk = buttonOk,
		ButtonReset = buttonReset,
		BottomButtonsLayout = bottomButtonLayout
	}

	if IsMode2D then
		result.NoBlackened = true
	end

	result.SelectedId = "MainTab"

	return result
end

function DBOptions_Create(params)
	if TabLayout then
		TabLayout.CurrentTab = 1
	end

	DlgOptionsLayout = CreateDlgOptionsLayout(params)

	UpdateBackgroundSize()
	UpdateResetButton()

	DlgOptionsLayout.Update = "DBOptions_Update"
	DlgOptionsLayout.Callbacks = params.Callbacks

	FillInitialOptions(params)

	return DlgOptionsLayout
end

function DBOptions_Destroy()
	local tooHighGraphOptions = WarnForGraphicPerformance()
	DlgOptionsLayout = nil
	TabLayout = {}
	IniOptions = {}
	CurOptions = {}

	DBOptions_ClearEntryPulseEffect()
	DBOptions_DoSave()
	_EngineFuncs[387](269, {
		TooHighGraphOptions = tooHighGraphOptions
	})
end

function DBOptions_Update(db)
	if DBOptions_BeforeEventOptionsChanged then
		DBOptions_BeforeEventOptionsChanged = DBOptions_BeforeEventOptionsChanged - 1

		if DBOptions_BeforeEventOptionsChanged <= 0 then
			DBOptions_BeforeEventOptionsChanged = nil

			_EngineFuncs[387](269)
		end
	end

	UpdateTabLayoutContent()

	local dt = _CScript.S0920048163272665575829650234985703984()
	local newHoveredId = {}

	for i, info in pairs(HoveredIds) do
		if dt < info then
			newHoveredId[i] = info - dt
		end
	end

	HoveredIds = newHoveredId

	return DlgOptionsLayout
end

DBOptions_LocHasChanged = false

function DBOptions_OnLocChanged()
	if not DlgOptionsLayout then
		return
	end

	DBOptions_LocHasChanged = true
	local oldCallbacks = DlgOptionsLayout.Callbacks
	local oldMatrixOffset = DlgOptionsLayout.MatrixOffset
	local oldMatrixOffset2D = DlgOptionsLayout.MatrixOffset2D
	DlgOptionsLayout = CreateDlgOptionsLayout()

	UpdateBackgroundSize()

	DlgOptionsLayout.Update = "DBOptions_Update"
	DlgOptionsLayout.Callbacks = oldCallbacks
	DlgOptionsLayout.MatrixOffset = oldMatrixOffset
	DlgOptionsLayout.MatrixOffset2D = oldMatrixOffset2D
end

function DBOptions_OnIsPadModChanged(padmode)
	if not IsPS4() then
		return
	end

	EntryRoomScale.ForceValueAfterSaveReady(EntryRoomScale)
	EntryRoomScale.GetIniValue(EntryRoomScale, CurOptions)
	EntryHeadLocomotion.ForceValueAfterSaveReady(EntryHeadLocomotion)
	EntryHeadLocomotion.GetIniValue(EntryHeadLocomotion, CurOptions)
	EntryLeftHanded.ForceValueAfterSaveReady(EntryLeftHanded)
	EntryLeftHanded.GetIniValue(EntryLeftHanded, CurOptions)

	if DBOptions_TabItemPlayer then
		DBOptions_TabItemPlayer.Entries = {}

		DBOptions_TabItemPlayer.Init(DBOptions_TabItemPlayer)
	end

	if TabLayout then
		RemoveTabPictos(TabLayout)
		AddTabPictos(TabLayout, 650)
	end

	_EngineFuncs[387](269)
end

function DBOptions_OnIsRudderChanged(isRudder)
	EntryRotationMode.ForceValueAfterSaveReady(EntryRotationMode)
	EntryRotationMode.GetIniValue(EntryRotationMode, CurOptions)
	EntryRotationMode.Update(EntryRotationMode)
	EntrySmoothSensibility.Update(EntrySmoothSensibility)
end

TabItems = {}
TabLayout = {}
LastCurrentTab = 1

function BuildTabLayout(currentTab)
	TabLayout = {
		Height = 900,
		Class = "TypeTab",
		Id = "MainTab",
		NoHeaderBox = true,
		SubContents = {},
		Callback = {
			OnTabChanged = "OnTabChanged"
		},
		HeaderBackgroundLayout = {
			Class = "TypeImage",
			Pow22 = true,
			Image = Media_KasperTabHeadersBackground,
			Color = Vector4(1, 1, 1, 1)
		}
	}

	AddTabPictos(TabLayout, 650)

	for i, tabitem in pairs(TabItems) do
		local isvisible = true

		if tabitem.IsVisible then
			isvisible = tabitem:IsVisible()
		end

		if isvisible then
			local index = #TabLayout.SubContents + 1
			TabLayout.SubContents[index] = tabitem:GetContent()
			TabLayout.SubContents[index].TabItemIndex = i
		end
	end

	TabLayout.CurrentTab = TabLayout.CurrentTab or currentTab or 1

	OnTabChanged(TabLayout.CurrentTab)
end

function OnTabChanged(index)
	TabLayout.CurrentTab = index
	local currentTabItem = GetCurrentTabItem()

	if currentTabItem == DBOptions_TabItemGraphic and DBOptions_TabItemGraphic.HasPreset then
		TabLayout.NavDownId = "ButtonPreset_Default"
	else
		TabLayout.NavDownId = nil
	end

	UpdateBackgroundSize()
	UpdateResetButton()

	LastCurrentTab = index

	for i, tab in pairs(TabLayout.SubContents) do
		local tii = tab.TabItemIndex

		if tii and tii >= 1 and tii <= #TabItems then
			local ti = TabItems[tii]

			if ti.LeftPanel and ti.RightPanel then
				ti.LeftPanel.SubContents = {}
				ti.RightPanel.SubContents = {}
			end
		end

		tab.HeaderLayout.Color = index == i and Vector4(0, 0.68, 1, 1) or Vector4(1, 1, 1, 1)
		tab.HeaderLayout.TextOffsetDraw = index == i and Vector4(0, 0, 40, 0) or nil
		tab.HeaderLayout.TextScaleDraw = index == i and 1.2 or nil
		tab.HeaderLayout.Hilight = index == i
	end
end

function GetCurrentTabItem()
	if not TabLayout.CurrentTab or not TabLayout.SubContents then
		return nil
	end

	if TabLayout.CurrentTab < 1 or TabLayout.CurrentTab > #TabLayout.SubContents then
		return nil
	end

	local tab = TabLayout.SubContents[TabLayout.CurrentTab].TabItemIndex

	if not tab or tab < 1 or tab > #TabItems then
		return nil
	end

	return TabItems[tab]
end

function GetFirstVisibleId()
	local tabitem = GetCurrentTabItem()

	return tabitem and tabitem.Entries and tabitem.Entries[1].Id or nil
end

function UpdateTabLayoutContent()
	local ti = GetCurrentTabItem()

	if ti and ti.UpdateContent then
		ti:UpdateContent()
	end
end

function UpdateBackgroundSize()
	if not DlgOptionsLayout then
		return
	end

	local currentTabItem = GetCurrentTabItem()

	if currentTabItem == DBOptions_TabItemControlPC then
		DlgOptionsLayout.SubContents[1].Scale2 = Vector2(2.5, 1.65)
		DlgOptionsLayout.SubContents[2].Scale2 = Vector2(2.5, 1.65)
	else
		DlgOptionsLayout.SubContents[1].Scale2 = Vector2(1.8, 1.65)
		DlgOptionsLayout.SubContents[2].Scale2 = Vector2(1.8, 1.65)
	end
end

TabItemEntriesVisible = {}
TabItemEntriesAll = {}

function TabItemClearAllEntries()
	TabItemEntriesVisible = {}
	TabItemEntriesAll = {}
end

function TabItemAddEntry(tabitem, entry)
	table.insert(TabItemEntriesAll, entry)

	if entry.IsVisible ~= nil and not entry:IsVisible() then
		return
	end

	tabitem.Entries = tabitem.Entries or {}
	tabitem.Entries[#tabitem.Entries + 1] = entry
	entry.Id = tabitem.EntryFirstId + #tabitem.Entries
	TabItemEntriesVisible[entry.Id] = entry
end

function TabItemAddSeparator(tabitem, height)
	tabitem.Entries = tabitem.Entries or {}
	tabitem.Entries[#tabitem.Entries + 1] = {
		Sep = true,
		Height = height
	}
end

function OnOk(userParams, params)
	if params and params.TriggerDirection ~= nil and params.TriggerDirection ~= 0 then
		return
	end

	local cb = DlgOptionsLayout.Callbacks

	if cb and cb.LuaIndex and cb.OnOk then
		_EngineFuncs[356](cb.LuaIndex, cb.OnOk, {
			DialogResult = "OK",
			Id = DlgOptionsLayout.Id,
			Callbacks = cb.ChainedCallbacks
		})
	end
end

function OnReset(userParams, params)
	MDB_PushConfirmation({
		OnConfirm = "OnConfirmReset",
		NoButtonText = "MENUSPEC_Cancel",
		Id = "Reset_Confirmation",
		YesButtonText = "MENUSPEC_OK",
		ImageScale = 1.5,
		Message = LOC("MENUSPEC_R_U_Sure"),
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		OnCancel = NEWCB("OnCancelReset", function ()
			return
		end)
	})
end

function OnConfirmReset()
	local tabItem = GetCurrentTabItem()

	if tabItem == nil then
		return
	end

	ParseEntries(tabItem, function (entry)
		if entry.SetDefault then
			entry:SetDefault()
		elseif entry.Name ~= nil and entry.DefaultValue ~= nil and entry.SetValue then
			if CurOptions[entry.Name] ~= entry.DefaultValue then
				CurOptions[entry.Name] = entry.DefaultValue

				entry.SetValue(CurOptions)
			end

			return
		end
	end)
	UpdateResetButton()
end

function IsThereSomethingToReset(tabItem)
	if tabItem == nil or tabItem.Entries == nil then
		return false
	end

	for _, entry in pairs(tabItem.Entries) do
		if entry.IsDefault and not entry:IsDefault() then
			return true
		end

		if entry.Name ~= nil and entry.DefaultValue ~= nil and CurOptions[entry.Name] ~= entry.DefaultValue then
			return true
		end
	end

	return false
end

function UpdateResetButton()
	if not DlgOptionsLayout or IsPS4() then
		return
	end

	local currentTabItem = GetCurrentTabItem()
	local showReset = false

	if currentTabItem == DBOptions_TabItemPlayer or currentTabItem == DBOptions_TabItemControlPC then
		showReset = IsThereSomethingToReset(currentTabItem)
	end

	if showReset then
		DlgOptionsLayout.ButtonOk.NavLeftId = "ButtonReset"
		DlgOptionsLayout.BottomButtonsLayout.SubContents = {
			DlgOptionsLayout.ButtonOk,
			DlgOptionsLayout.ButtonReset
		}
	else
		DlgOptionsLayout.ButtonOk.NavLeftId = "nonav"
		DlgOptionsLayout.BottomButtonsLayout.SubContents = {
			DlgOptionsLayout.ButtonOk
		}
	end
end

function NEWCB_GetUnusedName(_name)
	local count = 0
	local name = _name

	while _G[name] ~= nil do
		name = _name .. tostring(count)
		count = count + 1
	end

	return name
end

function NEWCB_ClickOnEntry(_name, _body)
	name = NEWCB_GetUnusedName(_name)

	_G[name] = function (this, params)
		if DlgOptionsLayout == nil then
			return
		end

		_body(this, params)

		if this.SetValue then
			this.SetValue(CurOptions)
		end
	end

	return name
end

function NEWCB(_name, _body)
	name = NEWCB_GetUnusedName(_name)
	_G[name] = _body

	return name
end

HoveredIds = {}

function OnCursorHover(paramId)
	HoveredIds[paramId] = 120
end

function OnActivateEntry(entryId, triggerParam)
	local entry = TabItemEntriesVisible[entryId]

	if entry and type(entry) == "table" and entry.OnClick then
		_G[entry.OnClick](entry, triggerParam)
	end
end

function DBOptions_BuildTabItemLayout(tabLayout, nameId, params)
	if params == nil then
		params = {}
	end

	tabLayout.Panel = {
		Class = "TypeGrid",
		NavLeftId = "nonav",
		RoundBorderRadius = 35,
		NavRightId = "nonav",
		TwoColumnWithFixedSeparator = true,
		Id = "Grid" .. nameId,
		ExtendBorder = Vector4(20, 20, 0, 0) * 2,
		RowLineThickness = params.RowLineThickness == nil and 12 or params.RowLineThickness
	}
	tabLayout.Layout = {
		Class = "TypeGroup_V",
		ExtendBorder = Vector4(20, 20, 0, 0) * 2,
		SubContents = {
			tabLayout.Panel
		},
		HeaderLayout = BuildTabHeader(nameId, LOC(nameId))
	}
	tabLayout.Layout.HeaderLayout.ExtendBorder = Vector4(10, 0, 10, 0)
end

local DBOptions_SaveEntryValue = {}
local DBOptions_EntryPulseEffect = {}

function DBOptions_ClearEntryPulseEffect()
	DBOptions_SaveEntryValue = {}
	DBOptions_EntryPulseEffect = {}
end

function DBOptions_GetEntryPulseEffect(id, value)
	if DBOptions_LocHasChanged then
		DBOptions_LocHasChanged = false
		local langValue = DBOptions_SaveEntryValue[EntryTextLanguage.Id]
		local langPulse = DBOptions_EntryPulseEffect[EntryTextLanguage.Id]
		DBOptions_SaveEntryValue = {}
		DBOptions_EntryPulseEffect = {}
		DBOptions_SaveEntryValue[EntryTextLanguage.Id] = langValue
		DBOptions_EntryPulseEffect[EntryTextLanguage.Id] = langPulse
	end

	if not DBOptions_SaveEntryValue[id] then
		DBOptions_SaveEntryValue[id] = value

		return nil
	end

	local pe = DBOptions_EntryPulseEffect[id]

	if DBOptions_SaveEntryValue[id] ~= value then
		DBOptions_SaveEntryValue[id] = value

		if not pe then
			DBOptions_EntryPulseEffect[id] = {
				Time = 0
			}
			pe = DBOptions_EntryPulseEffect[id]
		elseif pe.Time > 500 then
			pe.Time = 1000 - pe.Time
		end
	elseif not pe then
		return nil
	end

	pe.Time = pe.Time + _CScript.S0920048163272665575829650234985703984() * 5

	if pe.Time > 1000 then
		DBOptions_EntryPulseEffect[id] = nil

		return nil
	end

	local f = pe.Time / 1000 - 0.5
	pe.Factor = 0.5 * (1 - 4 * f * f)

	return pe
end

local DLGPARAMS_SliderColor = Vector4(0.3, 0.3, 0.3, 1)
local CellBackgroundLeftColor = Vector4(0.058, 0.55, 0.62, 0.2)
local CellBackgroundRightColor = Vector4(0.058, 0.55, 0.62, 0.2)
local CellBackgroundRightColorActive = Vector4(1, 0.68, 0, 0.6)
local ItemSettings = {
	Enabled = {
		LabelColor = Vector4(1, 1, 1, 1),
		LabelColorWithError = Vector4(0.2, 0.2, 1, 1),
		ValueColor = Vector4(0.5, 0.5, 0.5, 1),
		ValueColorWithError = Vector4(0.2, 0.2, 0.5, 1),
		LeftBg = CellBackgroundLeftColor,
		RightBg = CellBackgroundRightColor
	},
	Disabled = {
		LabelColor = Vector4(1, 1, 1, 1) * 0.5,
		LabelColorWithError = Vector4(0, 0, 1, 1) * 0.5,
		ValueColor = Vector4(0.75, 0.75, 0.75, 0.75) * 0.5,
		ValueColorWithError = Vector4(0.4, 0.4, 0.75, 1) * 0.5,
		LeftBg = CellBackgroundLeftColor * 0.8,
		RightBg = CellBackgroundRightColor * 0.8
	},
	Active = {
		LabelColor = Vector4(0, 0.68, 1, 1),
		LabelColorWithError = Vector4(0.5, 0.5, 1, 1),
		ValueColor = Vector4(1, 1, 1, 1),
		ValueColorWithError = Vector4(0.5, 0.5, 1, 1),
		LeftBg = CellBackgroundLeftColor,
		RightBg = CellBackgroundRightColorActive
	}
}

function DBOptions_FillTabItemLayout(tabLayout)
	local sc = {}
	local rowInfos = {}
	local row = 0

	for i, entry in ipairs(tabLayout.Entries) do
		if entry.Sep then
			row = row + 1
			sc[#sc + 1] = {
				NoFocus = true,
				Class = "TypeGroup",
				GridColumn = 1,
				Height = entry.Height,
				GridRow = row
			}
		elseif entry.Visible == nil or entry.Visible then
			row = row + 1
			local tracked = HoveredIds[entry.Id]
			local disabled = entry.Enable == false
			rowInfos[row] = {
				Id = entry.Id,
				Disabled = disabled
			}
			local set, nofocus, leftBgColor, rightBgColor = nil

			if disabled then
				set = ItemSettings.Disabled
				nofocus = true
			elseif tracked then
				set = ItemSettings.Active

				if tracked < 100 then
					local r = tracked / 100
					rightBgColor = r * set.RightBg + (1 - r) * ItemSettings.Enabled.RightBg
					leftBgColor = r * set.LeftBg + (1 - r) * ItemSettings.Enabled.LeftBg
				end
			else
				set = ItemSettings.Enabled
			end

			rightBgColor = rightBgColor or set.RightBg
			leftBgColor = leftBgColor or set.LeftBg
			entry.Label = "  " .. LOC(entry.LabelId)
			sc[#sc + 1] = {
				Class = "TypeGroup",
				HAlign = "left",
				GridColumn = 1,
				HoverFXAmplitude = 0,
				Id = entry.Id .. "_label",
				GridRow = row,
				CellBackground = leftBgColor,
				Tip = entry.Tip and LOC(entry.Tip),
				NoFocus = nofocus,
				SubContents = {
					{
						Class = "TypeText",
						ExtendBorder = Vector4(20, 0, 20, 0),
						Text = entry.Label,
						Font = FONT,
						Scale = DLGPARAMS_MenuTextSize,
						Color = entry.HasError and set.LabelColorWithError or set.LabelColor,
						CharMargin = Vector4(0, -5, 0, 0)
					}
				}
			}

			if entry.MultilineLabel then
				sc[#sc].SubContents[1].HAlign = "left"
			end

			entry.DisplayValue = entry:GetDisplayValue()
			sc[#sc + 1] = {
				Class = "TypeGroup_H",
				HAlign = "left",
				GridColumn = 2,
				HoverFXAmplitude = 0,
				Id = entry.Id,
				GridRow = row,
				CellBackground = rightBgColor,
				Height = entry.LineHeight or tabLayout.LineHeight or 60,
				NoFocus = nofocus,
				SubContents = {}
			}
			local valueColor = entry.HasError and set.ValueColorWithError or set.ValueColor

			if entry.BuildRightCell then
				entry:BuildRightCell(sc[#sc], valueColor)
			else
				sc[#sc].SubContents[1] = {
					Class = "TypeText",
					ExtendBorder = Vector4(20, 0, 20, 0),
					Text = entry.DisplayValue,
					Font = FONT,
					Scale = DLGPARAMS_MenuTextSize,
					Color = valueColor,
					CharMargin = Vector4(0, -5, 0, 0)
				}
				local pulse = DBOptions_GetEntryPulseEffect(entry.Id, entry.DisplayValue)

				if pulse then
					sc[#sc].SubContents[1].TextScaleDraw = 1 + pulse.Factor
				end
			end
		end
	end

	tabLayout.Panel.SubContents = sc
	tabLayout.Panel.RowNumber = row
	tabLayout.Panel.RowInfos = rowInfos
	tabLayout.Panel.HoverFXAmplitude = 0
	tabLayout.Panel.ColumnNumber = 2
	tabLayout.Panel.Callback = {
		OnCursorHover = "OnGridCursorHover",
		FunctionName = "OnGridActivateEntry"
	}
end

function OnGridCursorHover(by, infos)
	if infos and infos.RowInfo and infos.RowInfo.Id then
		if infos.RowInfo.Disabled then
			return
		end

		OnCursorHover(infos.RowInfo.Id)
	end
end

function OnGridActivateEntry(param, infos)
	if infos and infos.RowInfo and infos.RowInfo.Id then
		if infos.RowInfo.Disabled then
			return
		end

		local entry = TabItemEntriesVisible[infos.RowInfo.Id]

		if entry and type(entry) == "table" and entry.OnClick then
			_G[entry.OnClick](entry, infos)
		end
	end

	UpdateResetButton()
end

TabItemGeneral_Enable = true

if TabItemGeneral_Enable then
	DBOptions_TabItemGeneral = {
		EntryFirstId = 100,
		Init = function (this)
			TabItemAddEntry(this, EntryTextLanguage)
			TabItemAddEntry(this, EntryVoiceLanguage)
			TabItemAddEntry(this, EntryAnnouncer)
			TabItemAddEntry(this, EntryPsnPlayerOnly)
			TabItemAddEntry(this, EntryNoVRPlayerOnly)
			TabItemAddEntry(this, EntryEnableSocialScreen)
		end,
		GetContent = function (this)
			DBOptions_BuildTabItemLayout(this, "MENUSPEC_GENERAL")

			if IsPS4() and not _CScript.S0691024585974683918083410234985703984251463() then
				this.Layout.SubContents = {
					this.Panel,
					BuildSeparator(10, 100),
					BuildButtonChevrons("ButtonUbisoftClub", LOC("MENU_LaunchUbisoftClubAuth"), "OnUbisoftClub", nil, {
						NavLeftId = "nonav",
						NavRightId = "nonav"
					})
				}
			end

			return this.Layout
		end,
		UpdateContent = function (this)
			DBOptions_FillTabItemLayout(this)

			return false
		end
	}

	table.insert(TabItems, DBOptions_TabItemGeneral)
end

function OnUbisoftClub(ubiclubParams)
	UbisoftClubParams = ubiclubParams
	local params = {
		MessageId = "MENU_UbisoftClubAuth",
		ShowWaitIcon = false,
		ShowProgressBar = false,
		Id = "FetchingData",
		ImageScale = 1.5,
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}

	MDB_PushWait(params)
	_EngineFuncs[356](LUA_ManFade, "FadeTo", 1, 100, "UbisoftClub", "OnFadeToBlackFinished", _CScript.S03770792633994897650922102349857039842514())
end

function OnFadeToBlackFinished()
	_EngineFuncs[87]()
end

function OnUbisoftClubAppClosed()
	if UbisoftClubParams ~= nil then
		if UbisoftClubParams.LuaIndex and UbisoftClubParams.OnUbisoftClubAppClosed then
			_EngineFuncs[359](UbisoftClubParams.LuaIndex, UbisoftClubParams.OnUbisoftClubAppClosed)
		end

		UbisoftClubParams = nil
	else
		if _CScript.S0691024585974683918083410234985703984251463() and DBOptions_TabItemGeneral.Layout and DBOptions_TabItemGeneral.Layout.SubContents and #DBOptions_TabItemGeneral.Layout.SubContents == 3 then
			table.remove(DBOptions_TabItemGeneral.Layout.SubContents, 3)
			table.remove(DBOptions_TabItemGeneral.Layout.SubContents, 2)
		end

		MDB_RemoveTop(true)
	end

	if LUA_ManFade then
		_EngineFuncs[356](LUA_ManFade, "FadeTo", 0, 100, "UbisoftClub")
	end
end

_EngineFuncs[86](OnUbisoftClubAppClosed)

EntryTextLanguage = {
	LabelId = "MENUSPEC_TEXT_LANGUAGE",
	OnClick = NEWCB_ClickOnEntry("OnClickTextLanguage", function (this, param)
		if param and param.TriggerDirection and param.TriggerDirection == -1 then
			CurOptions.TextLanguage = CurOptions.TextLanguage - 1

			if CurOptions.TextLanguage < 1 then
				CurOptions.TextLanguage = #LanguageLocNamesTable
			end
		else
			CurOptions.TextLanguage = CurOptions.TextLanguage + 1

			if CurOptions.TextLanguage > #LanguageLocNamesTable then
				CurOptions.TextLanguage = 1
			end
		end
	end),
	GetIniValue = function (this, options)
		options.TextLanguage = _EngineFuncs[357](MAN_LOCA, "GetTextLanguageIndex")
	end,
	SetValue = function (options)
		local curTextLanguage = _EngineFuncs[357](MAN_LOCA, "GetTextLanguageIndex")

		if curTextLanguage ~= options.TextLanguage then
			_EngineFuncs[359](MAN_LOCA, "SetTextLanguageFromIndex", options.TextLanguage)
			DBOptions_SetSaveDirty()
		end
	end,
	GetDisplayValue = function (this)
		TextLanguageShortNamesTable = TextLanguageShortNamesTable or _EngineFuncs[357](MAN_LOCA, "GetTextLanguageShortNamesTable")
		LanguageLocNamesTable = LanguageLocNamesTable or _EngineFuncs[357](MAN_LOCA, "GetTextLanguageLocNamesTable")

		return LOC(LanguageLocNamesTable[CurOptions.TextLanguage])
	end
}
EntryVoiceLanguage = {
	LabelId = "MENUSPEC_VOICE_LANGUAGE",
	OnClick = NEWCB_ClickOnEntry("OnClickVoiceLanguage", function (this, param)
		if param and param.TriggerDirection and param.TriggerDirection == -1 then
			CurOptions.VoiceLanguage = CurOptions.VoiceLanguage - 1

			if CurOptions.VoiceLanguage < 1 then
				CurOptions.VoiceLanguage = #LanguageLocNamesTable
			end
		else
			CurOptions.VoiceLanguage = CurOptions.VoiceLanguage + 1

			if CurOptions.VoiceLanguage > #LanguageLocNamesTable then
				CurOptions.VoiceLanguage = 1
			end
		end
	end),
	GetIniValue = function (this, options)
		options.VoiceLanguage = _EngineFuncs[357](MAN_LOCA, "GetVoiceLanguageIndex")
	end,
	SetValue = function (options)
		local curVoiceLanguage = _EngineFuncs[357](MAN_LOCA, "GetVoiceLanguageIndex")

		if curVoiceLanguage ~= options.VoiceLanguage then
			_EngineFuncs[359](MAN_LOCA, "SetVoiceLanguageFromIndex", options.VoiceLanguage)
			DBOptions_SetSaveDirty()
		end
	end,
	GetDisplayValue = function (this)
		VoiceTextLanguageShortNamesTable = VoiceTextLanguageShortNamesTable or _EngineFuncs[357](MAN_LOCA, "GetTextLanguageShortNamesTable")
		LanguageLocNamesTable = LanguageLocNamesTable or _EngineFuncs[357](MAN_LOCA, "GetVoiceLanguageLocNamesTable")

		return LOC(LanguageLocNamesTable[CurOptions.VoiceLanguage])
	end
}
EntryPsnPlayerOnly = {
	LabelId = "MENUSPEC_CrossPlay",
	MultilineLabel = true,
	IsVisible = function (this)
		local visible = false

		if IsPS4() and _EngineFuncs[357](LUA_ManGame, "IsMainMenu") then
			visible = true
		end

		return visible
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickPsnPlayersOnly", function (this, param)
		CurOptions.PsnPlayersOnly = not CurOptions.PsnPlayersOnly
	end),
	GetIniValue = function (this, options)
		options.PsnPlayersOnly = _CScript.S0654041046380999122574900234985703984251463252784819()
	end,
	SetValue = function (options)
		_CScript.S0678077776420734714398020234985703984251463252784819(options.PsnPlayersOnly)
	end,
	GetDisplayValue = function (this)
		if CurOptions.PsnPlayersOnly then
			return LOC("MENUSPEC_CrossPlay_OFF")
		end

		return LOC("MENUSPEC_CrossPlay_ON")
	end
}
EntryNoVRPlayerOnly = {
	LabelId = "MENUSPEC_CrossPlay",
	MultilineLabel = true,
	IsVisible = function (this)
		local visible = false

		if _EngineFuncs[357](LUA_ManGame, "IsMainMenu") and INPUT_IsNoVR() then
			visible = true
		end

		return visible
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickNoVRPlayersOnly", function (this, param)
		CurOptions.NoVRPlayersOnly = not CurOptions.NoVRPlayersOnly
	end),
	GetIniValue = function (this, options)
		options.NoVRPlayersOnly = _CScript.S0653140606698369458960420234985703984251463252784()
	end,
	SetValue = function (options)
		_CScript.S0677136936829808379928950234985703984251463252784(options.NoVRPlayersOnly)
	end,
	GetDisplayValue = function (this)
		if CurOptions.NoVRPlayersOnly then
			return LOC("MENUSPEC_CrossPlay_OFF_NOVR")
		end

		return LOC("MENUSPEC_CrossPlay_ON")
	end
}
EntryEnableSocialScreen = {
	LabelId = "MENUSPEC_EnableSocialScreen",
	IsVisible = function (this)
		return IsPS4()
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickEnableSocialScreen", function (this, param)
		CurOptions.EnableSocialScreen = not CurOptions.EnableSocialScreen
	end),
	GetIniValue = function (this, options)
		options.EnableSocialScreen = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "EnableSocialScreen")

		if options.EnableSocialScreen == nil then
			options.EnableSocialScreen = true
		end

		_CScript.S000100452807898282718956023498570398425146(options.EnableSocialScreen)
	end,
	SetValue = function (options)
		DBOptions_SaveLocalSet("EnableSocialScreen", options.EnableSocialScreen)
		DBOptions_SaveSet("EnableSocialScreen", options.EnableSocialScreen)
		_CScript.S000100452807898282718956023498570398425146(options.EnableSocialScreen)
	end,
	GetDisplayValue = function (this)
		if CurOptions.EnableSocialScreen == nil then
			CurOptions.EnableSocialScreen = true
		end

		if CurOptions.EnableSocialScreen then
			return LOC("MENUSPEC_EnableSocialScreen_off")
		else
			return LOC("MENUSPEC_EnableSocialScreen_on")
		end
	end
}
EntryRanked = {
	LabelId = "MENUSPEC_Ranked",
	OnClick = NEWCB_ClickOnEntry("OnClickRanked", function (this, param)
		CurOptions.Ranked = not CurOptions.Ranked
	end),
	GetIniValue = function (this, options)
		options.Ranked = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "Ranked")

		if options.Ranked == nil then
			options.Ranked = false
		end
	end,
	SetValue = function (options)
		DBOptions_SaveSet("Ranked", options.Ranked)
	end,
	GetDisplayValue = function (this)
		return BoolToString(CurOptions.Ranked or false)
	end
}
EntryAnnouncer = {
	LabelId = "MENUSPEC_ANNOUNCER",
	OnClick = NEWCB_ClickOnEntry("OnClickAnnouncer", function (entry, param)
		local index = entry:GetAnnouncerIndex(CurOptions.Announcer)
		index = index == #entry.Announcers and 1 or index + 1
		CurOptions.Announcer = entry.Announcers[index].Id

		_CScript.S089911207579056319704596023498570(this.SndID, entry.Announcers[index].Snd)
	end),
	Apply = function (options)
		_CScript.S090313424021853155727062023498570398425146("RTPC_Switch_VO_Character_Selection", EntryAnnouncer.GetAnnouncerRtcp(EntryAnnouncer, options.Announcer))
	end,
	GetIniValue = function (this, options)
		options.Announcer = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "Announcer")

		if options.Announcer == nil then
			options.Announcer = EntryAnnouncer.Announcers[2].Id
		end
	end,
	SetValue = function (options)
		DBOptions_SaveLocalSet("Announcer", options.Announcer)
		DBOptions_SaveSet("Announcer", options.Announcer)
		EntryAnnouncer.Apply(options)
	end,
	GetDisplayValue = function (this)
		return this:GetAnnouncerName(CurOptions.Announcer)
	end,
	Announcers = {
		{
			Rtcp = 1,
			LocId = "MENUSPEC_ANNOUNCERSERGEANT",
			Id = "Sergeant",
			Snd = "Play_DRSM_Menu_AnnouncerSelection_838"
		},
		{
			Rtcp = 2,
			LocId = "MENUSPEC_ANNOUNCERFLAMBOYANT",
			Id = "Flamboyant",
			Snd = "Play_FLAM_Menu_AnnouncerSelection_839"
		}
	},
	GetAnnouncerIndex = function (this, announcer)
		for i = 1, #EntryAnnouncer.Announcers do
			if EntryAnnouncer.Announcers[i].Id == announcer then
				return i
			end
		end

		return 1
	end,
	GetAnnouncerName = function (this, announcer)
		local index = this:GetAnnouncerIndex(announcer)

		return LOC(this.Announcers[index].LocId)
	end,
	GetAnnouncerRtcp = function (this, announcer)
		local index = this:GetAnnouncerIndex(announcer)

		return this.Announcers[index].Rtcp
	end
}
TabItemPlayer_Enable = true

if TabItemPlayer_Enable then
	DBOptions_TabItemPlayer = {
		EntryFirstId = 200,
		Init = function (this)
			TabItemAddEntry(this, EntryLeftHanded)
			TabItemAddEntry(this, EntryInvertStick)
			TabItemAddEntry(this, EntryInvertStickPSMove)
			TabItemAddEntry(this, EntryHeight)
			TabItemAddEntry(this, EntryGrabToggle)
			TabItemAddEntry(this, EntryRotationMode)
			TabItemAddEntry(this, EntrySmoothSensibility)
			TabItemAddEntry(this, EntryHeadLocomotion)
			TabItemAddEntry(this, EntryBlinder)
			TabItemAddEntry(this, EntryRoomScale)
			TabItemAddEntry(this, EntryNorthHelper)
			TabItemAddEntry(this, EntryShowHelmet)
			TabItemAddEntry(this, EntryRumble)
		end,
		IsVisible = function (this)
			if IsMode2D then
				return false
			end

			return true
		end,
		GetContent = function (this)
			DBOptions_BuildTabItemLayout(this, "MENUSPEC_PLAYER", {
				RowLineThickness = 3
			})

			return this.Layout
		end,
		UpdateContent = function (this)
			EntryNorthHelper.Enable = not CurOptions.RoomScale

			EntryRotationMode.Update(EntryRotationMode)
			EntrySmoothSensibility.Update(EntrySmoothSensibility)
			DBOptions_FillTabItemLayout(this)

			return false
		end
	}

	table.insert(TabItems, DBOptions_TabItemPlayer)
end

EntryHeight = {
	Max = 240,
	LabelId = "MENUSPEC_Height",
	Min = 135,
	TextMinWidth = 100,
	Name = "PlayerSize",
	DefaultValue = 180,
	OnClick = NEWCB_ClickOnEntry("OnClickHeight", function (this, param)
		if param and param.TriggerDirection then
			CurOptions.PlayerSize = math.min(math.max(this.Min, CurOptions.PlayerSize + param.TriggerDirection), this.Max)
		end
	end),
	GetIniValue = function (this, options)
		options.PlayerSize = _EngineFuncs[352](LUA_WorldAI, 13)

		if not options.PlayerSize then
			options.PlayerSize = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "PlayerHeight") or 180

			_EngineFuncs[353](LUA_WorldAI, 13, options.PlayerSize)
		end
	end,
	SetValue = function (options)
		DBOptions_SaveSet("PlayerHeight", options.PlayerSize)
		_EngineFuncs[353](LUA_WorldAI, 13, options.PlayerSize)

		local player = _EngineFuncs[352](LUA_WorldAI, 44)

		if player then
			_EngineFuncs[356](player, "SetPlayerHeight", options.PlayerSize)
		end
	end,
	GetDisplayValue = function (this)
		this.TextMinWidth = 100
		local height1 = _EngineFuncs[357](MAN_LOCA, "MAN_LOCA_GetHeight", CurOptions.PlayerSize / 100)
		local height2 = _EngineFuncs[357](MAN_LOCA, "MAN_LOCA_GetAlternativeHeight", CurOptions.PlayerSize / 100)

		if height1 and height2 then
			this.TextMinWidth = 250

			return height1 .. " / " .. height2
		end

		return height1
	end,
	BuildRightCell = function (this, cell, color)
		cell.SubContents[1] = {
			Height = 40,
			NavReplaceId = "GridMENUSPEC_PLAYER",
			Class = "TypeSlider",
			Width = 250,
			Id = "HeightSlider",
			Min = this.Min,
			Max = this.Max,
			ExtendBorder = Vector4(20, 0, 0, 0),
			Color = DLGPARAMS_SliderColor,
			Callback = {
				OnRelease = "HeightSliderReleased",
				FunctionName = "HeightSliderSetValue"
			},
			Value = CurOptions.PlayerSize
		}
		cell.SubContents[2] = {
			Class = "TypeText",
			ExtendBorder = Vector4(20, 0, 20, 0),
			Text = this.DisplayValue,
			Font = FONT,
			Scale = DLGPARAMS_MenuTextSize,
			Color = color,
			CharMargin = Vector4(0, -5, 0, 0),
			MinWidth = this.TextMinWidth
		}
	end
}

function HeightSliderSetValue(userParam, triggerParam)
	CurOptions.PlayerSize = math.floor(triggerParam.Value)
end

function HeightSliderReleased()
	EntryHeight.SetValue(CurOptions)
end

EntryLeftHanded = {
	LabelId = "MENU_LEADINGHAND",
	Name = "LeftHanded",
	DefaultValue = false,
	IsVisible = function (this)
		if IsMode2D then
			return false
		end

		if IsPS4() and not INPUT_HasBothVRControllers() then
			return false
		end

		if _CScript.S06941634690973393223984402349857() then
			return false
		end

		return true
	end,
	ForceValueAfterSaveReady = function (this)
		if not this.IsVisible() then
			local opt = {}

			this:GetIniValue(opt)

			if opt.LeftHanded then
				this.SetValue({
					LeftHanded = false
				})
			end
		elseif IsPS4() and INPUT_HasBothVRControllers() then
			local opt = {}

			this:GetIniValue(opt)

			local leftHandedPSMove = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "LeftHandedPSMove")

			if leftHandedPSMove ~= nil and opt.LeftHanded ~= leftHandedPSMove then
				this.SetValue({
					LeftHanded = leftHandedPSMove
				})
			end
		end
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickLeftHanded", function (this, param)
		CurOptions.LeftHanded = not CurOptions.LeftHanded
	end),
	GetIniValue = function (this, options)
		options.LeftHanded = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "LeftHanded") or false
	end,
	SetValue = function (options)
		local leftHanded = options.LeftHanded or false

		DBOptions_SaveLocalSet("LeftHanded", leftHanded)
		DBOptions_SaveSet("LeftHanded", leftHanded)

		if IsPS4() and INPUT_HasBothVRControllers() then
			DBOptions_SaveLocalSet("LeftHandedPSMove", leftHanded)
			DBOptions_SaveSet("LeftHandedPSMove", leftHanded)
		end
	end,
	GetDisplayValue = function (this)
		local leftHanded = CurOptions.LeftHanded or false

		return leftHanded and LOC("MENU_LEADINGHANDLEFT") or LOC("MENU_LEADINGHANDRIGHT")
	end
}
EntryInvertStick = {
	LabelId = "MENUSPEC_StickCommands",
	Name = "InvertStick",
	DefaultValue = false,
	IsVisible = function (this)
		if IsMode2D then
			return false
		end

		if IsPS4() or IsMode2D then
			return false
		end

		return true
	end,
	ForceValueAfterSaveReady = function (this)
		if not this.IsVisible() then
			local opt = {}

			this:GetIniValue(opt)

			if opt.InvertStick then
				this.SetValue({
					InvertStick = false
				})
			end
		end
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickStickCommands", function (this, param)
		CurOptions.InvertStick = not CurOptions.InvertStick
		local soundState = CurOptions.InvertStick and "ST_Selection_Left" or "ST_Selection_Right"

		_CScript.S09090914348596643789126702349857("STG_Selection_Left_Right_Hand", soundState)
	end),
	GetIniValue = function (this, options)
		options.InvertStick = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "InvertStick") or false
		local soundState = options.InvertStick and "ST_Selection_Left" or "ST_Selection_Right"

		_CScript.S09090914348596643789126702349857("STG_Selection_Left_Right_Hand", soundState)
	end,
	SetValue = function (options)
		local invertStick = options.InvertStick or false

		DBOptions_SaveLocalSet("InvertStick", invertStick)
		DBOptions_SaveSet("InvertStick", invertStick)

		local soundState = invertStick and "ST_Selection_Left" or "ST_Selection_Right"

		_CScript.S09090914348596643789126702349857("STG_Selection_Left_Right_Hand", soundState)
	end,
	GetDisplayValue = function (this)
		local invertStick = CurOptions.InvertStick or false

		return invertStick and LOC("MENUSPEC_LeftHanded") or LOC("MENUSPEC_Standard")
	end
}
EntryInvertStickPSMove = {
	LabelId = "MENUSPEC_StickCommands_PSMove",
	Name = "InvertStickPSMove",
	DefaultValue = false,
	IsVisible = function (this)
		if IsMode2D then
			return false
		end

		return IsPS4()
	end,
	ForceValueAfterSaveReady = function (this)
		if not this.IsVisible() then
			local opt = {}

			this:GetIniValue(opt)

			if opt.InvertStickPSMove then
				this.SetValue({
					InvertStickPSMove = false
				})
			end
		end
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickStickCommandsPSMove", function (this, param)
		CurOptions.InvertStickPSMove = not CurOptions.InvertStickPSMove

		_CScript.S0354040894060132074271010234985703984251463(CurOptions.InvertStickPSMove)

		local soundState = CurOptions.InvertStickPSMove and "ST_Selection_Left" or "ST_Selection_Right"

		_CScript.S09090914348596643789126702349857("STG_Selection_Left_Right_Hand", soundState)
	end),
	GetIniValue = function (this, options)
		options.InvertStickPSMove = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "InvertStickPSMove") or false

		_CScript.S0354040894060132074271010234985703984251463(options.InvertStickPSMove)

		local soundState = options.InvertStickPSMove and "ST_Selection_Left" or "ST_Selection_Right"

		_CScript.S09090914348596643789126702349857("STG_Selection_Left_Right_Hand", soundState)
	end,
	SetValue = function (options)
		local invertStick = options.InvertStickPSMove or false

		_CScript.S0354040894060132074271010234985703984251463(invertStick)
		DBOptions_SaveLocalSet("InvertStickPSMove", invertStick)
		DBOptions_SaveSet("InvertStickPSMove", invertStick)

		local soundState = invertStick and "ST_Selection_Left" or "ST_Selection_Right"

		_CScript.S09090914348596643789126702349857("STG_Selection_Left_Right_Hand", soundState)
	end,
	GetDisplayValue = function (this)
		local invertStick = CurOptions.InvertStickPSMove or false

		return invertStick and LOC("MENUSPEC_LeftHanded") or LOC("MENUSPEC_Standard")
	end
}
EntryBlinder = {
	LabelId = "MENUSPEC_BLINDER",
	Name = "BlinderLevel",
	DefaultValue = 1,
	OnClick = NEWCB_ClickOnEntry("OnClickBlinderLevel", function (this, param)
		CurOptions.BlinderLevel = CurOptions.BlinderLevel == 0 and 1 or 0
	end),
	Apply = function (options)
		_EngineFuncs[359](LUA_ManAntiPuke, "SetBlinderLevel", options.BlinderLevel)
	end,
	GetIniValue = function (this, options)
		options.BlinderLevel = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "BlinderLevel")

		if options.BlinderLevel == nil then
			_EngineFuncs[359](LUA_ManAntiPuke, "GetBlinderLevel")
		end

		if options.BlinderLevel == nil then
			options.BlinderLevel = 1
		end
	end,
	SetValue = function (options)
		if options.BlinderLevel ~= nil then
			DBOptions_SaveLocalSet("BlinderLevel", options.BlinderLevel)
			DBOptions_SaveSet("BlinderLevel", options.BlinderLevel)
			EntryBlinder.Apply(options)
		end
	end,
	GetDisplayValue = function (this)
		if CurOptions.BlinderLevel == nil then
			return ""
		end

		return BoolToString(CurOptions.BlinderLevel == 1)
	end
}
EntryHeadLocomotion = {
	LabelId = "MENUSPEC_Locomotion",
	Name = "HeadLocomotion",
	DefaultValue = true,
	IsVisible = function (this)
		if IsMode2D then
			return false
		end

		if IsPS4() and not INPUT_HasBothVRControllers() then
			return false
		end

		return true
	end,
	ForceValueAfterSaveReady = function (this)
		if not this.IsVisible() then
			local headLocomotion = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "HeadLocomotion")

			if not headLocomotion then
				this.SetValue({
					HeadLocomotion = true
				})
			end
		elseif IsPS4() and INPUT_HasBothVRControllers() then
			local headLocomotion = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "HeadLocomotion")
			local headLocomotionPSMove = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "HeadLocomotionPSMove")

			if headLocomotionPSMove ~= nil and headLocomotion ~= headLocomotionPSMove then
				this.SetValue({
					HeadLocomotion = headLocomotionPSMove
				})
			end
		end
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickHeadLocomotion", function (this, param)
		CurOptions.HeadLocomotion = not CurOptions.HeadLocomotion
	end),
	GetIniValue = function (this, options)
		options.HeadLocomotion = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "HeadLocomotion")

		if options.HeadLocomotion == nil then
			options.HeadLocomotion = true

			DBOptions_SaveSet("HeadLocomotion", options.HeadLocomotion)
		end
	end,
	SetValue = function (options)
		DBOptions_SaveSet("HeadLocomotion", options.HeadLocomotion)

		if IsPS4() and INPUT_HasBothVRControllers() then
			DBOptions_SaveSet("HeadLocomotionPSMove", options.HeadLocomotion)
		end

		local localPlayerLua = _EngineFuncs[352](LUA_WorldAI, 44)

		if localPlayerLua then
			_EngineFuncs[356](localPlayerLua, "SetHeadLocomotion", options.HeadLocomotion)
		end
	end,
	GetDisplayValue = function (this)
		return CurOptions.HeadLocomotion and LOC("MENUSPEC_Locomotion_Head") or LOC("MENUSPEC_Locomotion_Hand")
	end
}

function EntryRoomScaleDefault()
	local hmd = _CScript.S097514829923711943842848023498570()

	return hmd == 3 or hmd == 4
end

EntryRoomScale = {
	LabelId = "MENUSPEC_RoomScale",
	Name = "RoomScale",
	DefaultValue = EntryRoomScaleDefault(),
	IsVisible = function (this)
		if IsMode2D then
			return false
		end

		if IsPS4() and not INPUT_HasBothVRControllers() then
			return false
		end

		return true
	end,
	ForceValueAfterSaveReady = function (this)
		if not this.IsVisible() then
			local roomScale = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "RoomScale")

			if roomScale then
				this.SetValue({
					RoomScale = false
				})
			end
		end
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickRoomScale", function (this, param)
		CurOptions.RoomScale = not CurOptions.RoomScale
	end),
	GetIniValue = function (this, options)
		options.RoomScale = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "RoomScale")

		if options.RoomScale == nil then
			options.RoomScale = EntryRoomScaleDefault()
		end
	end,
	SetValue = function (options)
		DBOptions_SaveSet("RoomScale", options.RoomScale)
	end,
	GetDisplayValue = function (this)
		return BoolToString(CurOptions.RoomScale)
	end
}

function EntryNorthHelperDefault()
	return IsPS4() or _CScript.S097514829923711943842848023498570() == 2
end

EntryNorthHelper = {
	LabelId = "MENUSPEC_NorthHelper",
	Tip = "MENUSPEC_NorthHelper_TOOLTIP",
	Name = "NorthHelper",
	DefaultValue = EntryNorthHelperDefault(),
	IsVisible = function (this)
		if IsMode2D then
			return false
		end

		if IsPS4() then
			return true
		end

		local hmd = _CScript.S097514829923711943842848023498570()

		return hmd == 2
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickNorthHelper", function (this, param)
		CurOptions.NorthHelper = not CurOptions.NorthHelper
	end),
	GetIniValue = function (this, options)
		options.NorthHelper = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "NorthHelper")

		if options.NorthHelper == nil then
			options.NorthHelper = EntryNorthHelperDefault()
		end
	end,
	SetValue = function (options)
		DBOptions_SaveSet("NorthHelper", options.NorthHelper)
	end,
	GetDisplayValue = function (this)
		return BoolToString(CurOptions.NorthHelper and not CurOptions.RoomScale)
	end
}

function EntryShowHelmetDefault()
	if _CScript.S0012161490807920329185850234985703984251463("offline") then
		return false
	end

	return true
end

EntryShowHelmet = {
	LabelId = "MENUSPEC_ShowHelmet",
	Name = "ShowHelmet",
	DefaultValue = EntryShowHelmetDefault(),
	IsVisible = function (this)
		if IsMode2D then
			return false
		end

		return true
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickShowHelmet", function (this, param)
		CurOptions.ShowHelmet = not CurOptions.ShowHelmet
	end),
	GetIniValue = function (this, options)
		options.ShowHelmet = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "ShowHelmet")

		if options.ShowHelmet == nil then
			options.ShowHelmet = EntryShowHelmetDefault()

			DBOptions_SaveSet("ShowHelmet", options.ShowHelmet)
		end
	end,
	SetValue = function (options)
		DBOptions_SaveSet("ShowHelmet", options.ShowHelmet)

		local localPlayerLua = _EngineFuncs[352](LUA_WorldAI, 44)

		if localPlayerLua then
			_EngineFuncs[356](localPlayerLua, "SetCanMasterHelmetBeVisible", options.ShowHelmet)
		end
	end,
	GetDisplayValue = function (this)
		return BoolToString(CurOptions.ShowHelmet)
	end
}

function EntryGrabToggleDefault()
	local isShittyGrab = false
	local isShittyGrabDone = false
	vrInput = _EngineFuncs[458]()

	if vrInput then
		for i, device in pairs(vrInput) do
			if device.Type ~= nil then
				isShittyGrabDone = true
				isShittyGrab = isShittyGrab or _EngineFuncs[357](LUA_Inputs, "INPUT_CheckShittyGrab", device)
			end
		end
	end

	if isShittyGrabDone then
		return isShittyGrab
	end

	return _CScript.S097514829923711943842848023498570() == 3
end

EntryGrabToggle = {
	LabelId = "MENUSPEC_GrabInput",
	Name = "GrabToggle",
	IsVisible = function (this)
		if IsMode2D then
			return false
		end

		if IsPS4() then
			return false
		end

		return true
	end,
	ForceValueAfterSaveReady = function (this)
		if not this.IsVisible() then
			local toggle = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "GrabToggle")

			if toggle then
				this.SetValue({
					GrabToggle = false
				})
			end
		end
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickGrabToggle", function (this, param)
		CurOptions.GrabToggle = not CurOptions.GrabToggle
	end),
	GetIniValue = function (this, options)
		EntryGrabToggle.DefaultValue = EntryGrabToggleDefault()
		options.GrabToggle = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "GrabToggle")

		if options.GrabToggle == nil then
			options.GrabToggle = EntryGrabToggle.DefaultValue

			DBOptions_SaveSet("GrabToggle", options.GrabToggle)
		end
	end,
	SetValue = function (options)
		DBOptions_SaveSet("GrabToggle", options.GrabToggle)
	end,
	GetDisplayValue = function (this)
		return CurOptions.GrabToggle and LOC("MENUSPEC_GrabToggle") or LOC("MENUSPEC_GrabHold")
	end
}
EntryRumble = {
	LabelId = "MENUSPEC_Rumble",
	Name = "Rumble",
	DefaultValue = true,
	OnClick = NEWCB_ClickOnEntry("OnClickRumble", function (this, param)
		CurOptions.Rumble = not CurOptions.Rumble
	end),
	GetIniValue = function (this, options)
		options.Rumble = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "Rumble")

		if options.Rumble == nil then
			options.Rumble = true
		end
	end,
	SetValue = function (options)
		DBOptions_SaveSet("Rumble", options.Rumble)
		INPUT_EnableRumble(options.Rumble)

		if options.Rumble then
			INPUT_RumbleSet(1, 20, 50, 100)
			INPUT_RumbleSet(2, 20, 50, 100)
			INPUT_RumbleSetPadPS4(20, 50, 100)
		end
	end,
	GetDisplayValue = function (this)
		return BoolToString(CurOptions.Rumble)
	end
}
EntryRotationMode = {
	LabelId = "MENUSPEC_CM",
	Name = "RotationMode",
	ForceValueAfterSaveReady = function (this)
		if IsPS4() or IsMode2D then
			local mode = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "RotationMode")

			if mode == 3 then
				this.SetValue({
					RotationMode = 1
				})
			end
		end

		if INPUT_RudderIsPresent() then
			local mode = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "RotationMode")

			if mode ~= 2 then
				this.SetValue({
					RotationMode = 2
				})
			end
		end
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickControlModel", function (this, param)
		local nextmode = CurOptions.RotationMode + 1

		if nextmode > 3 then
			nextmode = 1
		end

		if nextmode == 3 and IsPS4() then
			nextmode = 1
		end

		if nextmode == 2 then
			DlgOptionsLayout.TempParams = {
				RestoreSave = true
			}

			MDB_PushConfirmation({
				ImageScale = 1.5,
				YesButtonText = "MENUSPEC_OK",
				NoButtonText = "MENUSPEC_Cancel",
				Id = "ReverbOn_Confirmation",
				Title = LOC("TRC_WARNING"),
				Message = LOC("MENUSPEC_DISCOMFORT"),
				LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
				OnConfirm = NEWCB("OnConfirmRotationMode", function ()
					CurOptions.RotationMode = 2

					EntryRotationMode.SetValue(CurOptions)
					UpdateResetButton()
				end),
				OnCancel = NEWCB("OnCancelModeProOn", function ()
					return
				end)
			})
		else
			CurOptions.RotationMode = nextmode
		end
	end),
	GetIniValue = function (this, options)
		options.RotationMode = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "RotationMode")

		if options.RotationMode == nil then
			local promode = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "PlayerProMode")

			if promode == true then
				options.RotationMode = 3
			else
				options.RotationMode = 1
			end
		end

		if IsPS4() and options.RotationMode == 3 then
			options.RotationMode = 1
		end

		_EngineFuncs[353](LUA_WorldAI, 15, options.RotationMode)
	end,
	SetValue = function (options)
		DBOptions_SaveSet("RotationMode", options.RotationMode)
		_EngineFuncs[353](LUA_WorldAI, 15, options.RotationMode)
	end,
	ValueNames = {
		"MENUSPEC_SNAP",
		"MENUSPEC_SMOOTH",
		"MENUSPEC_Gesture"
	},
	GetDisplayValue = function (this)
		if CurOptions.RotationMode == nil or CurOptions.RotationMode < 1 or CurOptions.RotationMode > 3 then
			CurOptions.RotationMode = 1
		end

		return LOC(EntryRotationMode.ValueNames[CurOptions.RotationMode])
	end,
	Update = function (this)
		if INPUT_RudderIsPresent() then
			this:ForceValueAfterSaveReady()

			this.Enable = false
		else
			this.Enable = true
		end
	end,
	IsDefault = function (this)
		local defaultValue = INPUT_RudderIsPresent() and 2 or 1

		return CurOptions.RotationMode == defaultValue
	end,
	SetDefault = function (this)
		if not this:IsDefault() then
			local defaultValue = INPUT_RudderIsPresent() and 2 or 1
			CurOptions.RotationMode = defaultValue

			this.SetValue(CurOptions)
		end
	end
}
EntrySmoothSensibility = {
	Max = 1,
	LabelId = "MENUSPEC_SmoothSensibility",
	Min = 0,
	Name = "SmoothSensibility",
	DefaultValue = 0.75,
	OnClick = NEWCB_ClickOnEntry("OnClickSmoothSensibility", function (this, param)
		if param and param.TriggerDirection then
			CurOptions.SmoothSensibility = math.min(math.max(this.Min, CurOptions.SmoothSensibility + param.TriggerDirection / 20), this.Max)
		end
	end),
	GetIniValue = function (this, options)
		options.SmoothSensibility = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "SmoothSensibility")

		if options.SmoothSensibility == nil then
			options.SmoothSensibility = 0.75
		end

		_EngineFuncs[353](LUA_WorldAI, 54, options.SmoothSensibility)
	end,
	SetValue = function (options)
		DBOptions_SaveSet("SmoothSensibility", options.SmoothSensibility)
		_EngineFuncs[353](LUA_WorldAI, 54, options.SmoothSensibility)
	end,
	GetDisplayValue = function (this)
		return ""
	end,
	BuildRightCell = function (this, cell, color)
		this.Enable = CurOptions.RotationMode == 2
		local slider = BuildSeparator(5, 5)

		if this.Enable then
			slider = {
				Height = 40,
				NavReplaceId = "GridMENUSPEC_PLAYER",
				Class = "TypeSlider",
				Width = 250,
				Id = "SmoothSensibilitySlider",
				Min = this.Min,
				Max = this.Max * 100,
				ExtendBorder = Vector4(20, 0, 0, 0),
				Color = DLGPARAMS_SliderColor,
				Value = CurOptions.SmoothSensibility * 100,
				Callback = {
					OnRelease = "SmoothSensibilitySliderReleased",
					FunctionName = "SmoothSensibilitySliderSetValue"
				}
			}
		end

		cell.SubContents[1] = slider
	end,
	Update = function (this)
		this.Enable = CurOptions.RotationMode == 2
	end
}

function SmoothSensibilitySliderSetValue(userParam, triggerParam)
	CurOptions.SmoothSensibility = triggerParam.Value / 100
end

function SmoothSensibilitySliderReleased()
	EntrySmoothSensibility.SetValue(CurOptions)
end

local OverSamplingValues = {
	0.8,
	0.9,
	1,
	1.2,
	1.4
}

function FromOverSampling(overSampling)
	local value = overSampling or _EngineFuncs[461]()
	local bestindex = nil
	local bestdiff = 0

	for i, val in ipairs(OverSamplingValues) do
		local diff = math.abs(val - value)

		if not bestindex or diff < bestdiff then
			bestindex = i
			bestdiff = diff
		end
	end

	return bestindex
end

function DBOptions_BuildOptionYesNo(VarName, VarTitle)
	return {
		LabelId = VarTitle,
		OnClick = NEWCB_ClickOnEntry("OnClick" .. VarName, function (this, param)
			CurOptions[VarName] = not CurOptions[VarName]
		end),
		GetDisplayValue = function (this)
			return BoolToString(CurOptions[VarName])
		end,
		SetValue = function (options)
			GraphicsValidate(options)
		end
	}
end

TabItemGraphic_EntryIndex = 300
TabItemGraphic_Enable = true

if TabItemGraphic_Enable then
	DBOptions_TabItemGraphic = {
		EntryFirstId = 300,
		LineHeight = 40,
		Init = function (this)
			GraphicsLoad()

			if IsPS4() then
				TabItemAddEntry(this, EntryTemporalAA)
				TabItemAddEntry(this, EntryBrightness)

				if CurOptions ~= nil then
					CurOptions.SSR = 0
				end
			else
				TabItemAddEntry(this, DBOptions_BuildOptionYesNo("MotionBlur", "MENUSPEC_MotionBlur"))
				TabItemAddEntry(this, DBOptions_BuildOptionYesNo("SSAO", "MENUSPEC_GraphicSSAO"))
				TabItemAddEntry(this, EntrySSR)
				TabItemAddEntry(this, DBOptions_BuildOptionYesNo("ShadowBufs", "MENUSPEC_GraphicSHADOWSMAP"))
				TabItemAddEntry(this, EntryTemporalAA)
				TabItemAddEntry(this, EntryResolutionQuality)
				TabItemAddEntry(this, EntryBrightness)

				if _CScript.S097514829923711943842848023498570() ~= 2 then
					TabItemAddEntry(this, EntryFocalFactor)
				end

				if IsMode2D then
					TabItemAddEntry(this, DBOptions_BuildOptionYesNo("WaitVbl", "MENUSPEC_VSync"))
				end
			end
		end,
		GetContent = function (this)
			DBOptions_BuildTabItemLayout(this, "MENUSPEC_GRAPHICS")

			if IsPS4() then
				DBOptions_TabItemGraphic.HasPreset = false

				return this.Layout
			end

			DBOptions_TabItemGraphic.HasPreset = true
			this.PresetButtonsSubContents = {}

			this:FillButtonPresetSubContents()

			this.Layout.SubContents = {
				{
					RoundBorderRadius = 4,
					Height = 50,
					Class = "TypeGroup",
					Width = 1010,
					Color = Vector4(0.62, 0.4, 0.02, 0),
					BorderColor = Vector4(0.62, 0.4, 0.02, 0.6),
					SubContents = {
						{
							Class = "TypeText",
							Scale = 0.66,
							Text = _EngineFuncs[28](LOC("MENUSPEC_Preset")),
							Color = Vector4(0.5, 0.5, 0.5, 1)
						}
					}
				},
				{
					Class = "TypeGrid",
					RowNumber = 1,
					ColumnNumber = #this.PresetButtonsSubContents,
					SubContents = this.PresetButtonsSubContents
				},
				BuildSeparator(10, 20),
				this.Panel
			}

			return this.Layout
		end,
		UpdateContent = function (this)
			DBOptions_FillTabItemLayout(this)
			this:FillButtonPresetSubContents()

			return false
		end,
		FillButtonPresetSubContents = function (this)
			if not this.PresetButtonsSubContents then
				return
			end

			local matchDefault = MatchPreset("Default")
			local matchLow = MatchPreset("Low")
			local matchHigh = MatchPreset("High")
			local matchCustom = not matchDefault and not matchHigh and not matchLow
			this.PresetButtonsSubContents[1] = this:BuildButtonPreset("Custom", "MENUSPEC_Custom", matchCustom, false, 1)
			this.PresetButtonsSubContents[2] = this:BuildButtonPreset("Low", "MENUSPEC_Low", matchLow, true, 2)
			this.PresetButtonsSubContents[3] = this:BuildButtonPreset("Default", "MENUSPEC_GraphicAuto", matchDefault, true, 3)
			this.PresetButtonsSubContents[4] = this:BuildButtonPreset("High", "MENUSPEC_GraphicUltra", matchHigh, true, 4)
		end,
		ColorHilightOn = Vector4(1, 0.68, 0, 0.4),
		ColorHilightOff = Vector4(0.02, 0.4, 0.62, 0.6),
		BuildButtonPreset = function (this, id, locId, hilight, hascb, gridcolumn)
			result = {
				Class = "TypeGroup",
				Height = 60,
				Width = 250,
				Id = "ButtonPreset_" .. id,
				Color = Vector4(0, 0, 0, 0),
				GridColumn = gridcolumn,
				CellBackground = hilight and this.ColorHilightOn or this.ColorHilightOff,
				SubContents = {
					{
						Scale = 0.8,
						Class = "TypeText",
						AdaptToParent = true,
						Text = LOC(locId),
						ExtendBorder = Vector4(20, 20, 20, 20)
					}
				}
			}

			if hascb then
				result.Callback = {
					FunctionName = "OnButtonPreset",
					Param = id
				}
			end

			return result
		end
	}
	TabItems[#TabItems + 1] = DBOptions_TabItemGraphic
end

EntrySSR = {
	LabelId = "MENUSPEC_GraphicSSR",
	OnClick = NEWCB_ClickOnEntry("OnClickSSR", function (this, param)
		if param and param.TriggerDirection == -1 then
			CurOptions.SSR = (CurOptions.SSR + 2) % 3
		else
			CurOptions.SSR = (CurOptions.SSR + 1) % 3
		end
	end),
	SetValue = function (options)
		GraphicsValidate(options)
	end,
	SSRNameIds = {
		"MENUSPEC_None",
		"MENUSPEC_Default",
		"MENUSPEC_HIGH"
	},
	GetDisplayValue = function (this)
		return LOC(this.SSRNameIds[CurOptions.SSR + 1])
	end
}
EntryTemporalAA = {
	LabelId = "MENUSPEC_GraphicTemporalAA",
	OnClick = NEWCB_ClickOnEntry("OnClickTemporalAA", function (this, param)
		if param and param.TriggerDirection == -1 then
			CurOptions.TemporalAAValue = (CurOptions.TemporalAAValue + 2) % 3
		else
			CurOptions.TemporalAAValue = (CurOptions.TemporalAAValue + 1) % 3
		end
	end),
	SetValue = function (options)
		GraphicsValidate(options)
	end,
	NameIds = {
		"MENUSPEC_None",
		"MENUSPEC_SharpAA",
		"MENUSPEC_FullAA"
	},
	GetDisplayValue = function (this)
		return LOC(this.NameIds[CurOptions.TemporalAAValue + 1])
	end
}
EntryResolutionQuality = {
	LabelId = "MENUSPEC_ResolutionQuality",
	OnClick = NEWCB_ClickOnEntry("OnClickResolutionQuality", function (this, params)
		if params and params.TriggerDirection == -1 then
			CurOptions.ResolutionQuality = CurOptions.ResolutionQuality - 1

			if CurOptions.ResolutionQuality == 0 then
				CurOptions.ResolutionQuality = 5
			end
		else
			CurOptions.ResolutionQuality = CurOptions.ResolutionQuality + 1

			if CurOptions.ResolutionQuality > 5 then
				CurOptions.ResolutionQuality = 1
			end
		end
	end),
	NameIds = {
		"MENUSPEC_VeryLow",
		"MENUSPEC_Low",
		"MENUSPEC_HEADROTSPEEDUP_NORMAL",
		"MENUSPEC_HIGH_fem",
		"MENUSPEC_VeryHigh"
	},
	GetDisplayValue = function (this)
		return LOC(this.NameIds[CurOptions.ResolutionQuality])
	end,
	SetValue = function (options)
		GraphicsValidate(options)
	end,
	ToOverSampling = function (this, value)
		local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()

		if PlatformIndex == 0 then
			_EngineFuncs[463](OverSamplingValues[value])
		end
	end
}
EntryBrightness = {
	LabelId = "MENUSPEC_Brightness",
	Max = 1,
	Min = 0.2,
	Init = function (this)
		if IsMode2D then
			this.Max = 2
		end
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickBrightness", function (this, param)
		if param and param.TriggerDirection then
			local value = this:ValToUI(CurOptions.Brightness) + param.TriggerDirection * 5
			value = this:UIToVal(value)
			CurOptions.Brightness = math.min(math.max(0, value), 1)
		end
	end),
	ValToUI = function (this, val)
		val = math.min(math.max(this.Min, val), this.Max)
		val = 100 * (val - this.Min) / (this.Max - this.Min)

		return math.floor(val)
	end,
	UIToVal = function (this, uival)
		uival = math.min(math.max(0, uival), 100)
		uival = this.Min + uival / 100 * (this.Max - this.Min)

		return uival
	end,
	GetDisplayValue = function (this)
		if IsMode2D then
			return math.floor(CurOptions.Brightness * 100 + 0.5)
		end

		return this:ValToUI(CurOptions.Brightness)
	end,
	SetValue = function (options)
		GraphicsValidate(options)
	end,
	BuildRightCell = function (this, cell, color)
		cell.SubContents[1] = {
			Height = 40,
			NavReplaceId = "GridMENUSPEC_GRAPHICS",
			Class = "TypeSlider",
			Width = 200,
			Min = 0,
			Id = "BrightnessSlider",
			Max = 100,
			Value = this:ValToUI(CurOptions.Brightness),
			ExtendBorder = Vector4(20, 0, 0, 0),
			Color = DLGPARAMS_SliderColor,
			Callback = {
				OnRelease = "BrightnessSliderReleased",
				FunctionName = "BrightnessSliderSetValue"
			}
		}
		cell.SubContents[2] = {
			Class = "TypeText",
			MinWidth = 100,
			ExtendBorder = Vector4(20, 0, 20, 0),
			Text = this.DisplayValue,
			Font = FONT,
			Scale = DLGPARAMS_MenuTextSize,
			Color = color,
			CharMargin = Vector4(0, -5, 0, 0)
		}
	end
}

function BrightnessSliderSetValue(userParam, triggerParam)
	CurOptions.Brightness = EntryBrightness.UIToVal(EntryBrightness, triggerParam.Value)

	_EngineFuncs[358](LUA_GlobalFade, "BrightnessValue", CurOptions.Brightness)
end

function BrightnessSliderReleased()
	GraphicsValidate(CurOptions)
end

EntryFocalFactor = {
	LabelId = "MENUSPEC_FocalFactor",
	Min = 0,
	Max = 1,
	OnClick = NEWCB_ClickOnEntry("OnClickFocalFactor", function (this, param)
		if param and param.TriggerDirection then
			local value = this:ValToUI(CurOptions.FocalFactor) + param.TriggerDirection * 5
			value = this:UIToVal(value)
			CurOptions.FocalFactor = math.min(math.max(0, value), 1)
		end
	end),
	ValToUI = function (this, val)
		val = math.min(math.max(this.Min, val), this.Max)
		val = 100 * (val - this.Min) / (this.Max - this.Min)

		return math.floor(val)
	end,
	UIToVal = function (this, uival)
		uival = math.min(math.max(0, uival), 100)
		uival = this.Min + uival / 100 * (this.Max - this.Min)

		return uival
	end,
	GetDisplayValue = function (this)
		return this:ValToUI(CurOptions.FocalFactor)
	end,
	SetValue = function (options)
		GraphicsValidate(options)
	end,
	BuildRightCell = function (this, cell, color)
		cell.SubContents[1] = {
			Height = 40,
			Class = "TypeSlider",
			Width = 200,
			Min = 0,
			Id = "FocalFactorSlider",
			Max = 100,
			Value = this:ValToUI(CurOptions.FocalFactor),
			ExtendBorder = Vector4(20, 0, 0, 0),
			Color = DLGPARAMS_SliderColor,
			Callback = {
				OnRelease = "FocalFactorSliderReleased",
				FunctionName = "FocalFactorSliderSetValue"
			}
		}
		cell.SubContents[2] = {
			Class = "TypeText",
			MinWidth = 100,
			ExtendBorder = Vector4(20, 0, 20, 0),
			Text = this.DisplayValue,
			Font = FONT,
			Scale = DLGPARAMS_MenuTextSize,
			Color = color,
			CharMargin = Vector4(0, -5, 0, 0)
		}
	end
}

function FocalFactorSliderSetValue(userParam, triggerParam)
	CurOptions.FocalFactor = EntryFocalFactor.UIToVal(EntryFocalFactor, triggerParam.Value)

	GraphicsValidate(CurOptions)
end

function FocalFactorSliderReleased()
	GraphicsValidate(CurOptions)
end

function SetDefaultGraph(cpuPerf, gpuPerf, doValidate)
	IOptions = {
		ShadowBufs = cpuPerf >= 15 and gpuPerf >= 0.95,
		SSAO = gpuPerf >= 0.95,
		SSR = cpuPerf >= 15 and gpuPerf >= 1 and 1 or 0,
		TemporalAAValue = gpuPerf >= 0.85 and 2 or 0,
		ResolutionQuality = FromOverSampling(gpuPerf),
		MotionBlur = false,
		DynamicResolution = true
	}

	if doValidate then
		GraphicsValidate(IOptions)
	end

	for key, val in pairs(IOptions) do
		GraphicsOptionsPreset.Default[key] = val
	end
end

GraphicsOptionsPreset = {
	Low = {
		DynamicResolution = true,
		SSR = 0,
		TemporalAAValue = 0,
		SSAO = false,
		ShadowBufs = false,
		ResolutionQuality = 2,
		MotionBlur = false
	},
	Default = {
		NotInit = true
	},
	High = {
		DynamicResolution = true,
		SSR = 2,
		TemporalAAValue = 2,
		SSAO = true,
		ShadowBufs = true,
		ResolutionQuality = 4,
		MotionBlur = true
	}
}

function OnButtonPreset(param)
	if param == "Default" then
		SetDefaultGraph(_CScript.S0004060186494420309623450234985703(), _CScript.S0007126940366091842183120234985703(), true)
	end

	local preset = GraphicsOptionsPreset[param]

	if not preset then
		return
	end

	for i, val in pairs(preset) do
		CurOptions[i] = val
	end

	GraphicsValidate(CurOptions)
end

function ApplyDefaultPreset()
	SetDefaultGraph(_CScript.S0004060186494420309623450234985703(), _CScript.S0007126940366091842183120234985703(), true)

	local preset = GraphicsOptionsPreset[param]

	if not preset then
		return
	end

	GraphicsValidate(preset)
end

function MatchPreset(presetName)
	if presetName == "Default" and GraphicsOptionsPreset.Default.NotInit then
		GraphicsOptionsPreset.Default.NotInit = nil

		SetDefaultGraph(_CScript.S0004060186494420309623450234985703(), _CScript.S0007126940366091842183120234985703(), false)
	end

	local preset = GraphicsOptionsPreset[presetName]

	if not preset then
		return false
	end

	for i, val in pairs(preset) do
		if CurOptions[i] ~= val then
			return false
		end
	end

	return true
end

function WarnForGraphicPerformance()
	if GraphicsOptionsPreset.Default.NotInit then
		GraphicsOptionsPreset.Default.NotInit = nil

		SetDefaultGraph(_CScript.S0004060186494420309623450234985703(), _CScript.S0007126940366091842183120234985703(), false)
	end

	local preset = GraphicsOptionsPreset.Default

	if not preset then
		return false
	end

	local result = false

	for i, val in pairs(preset) do
		local valtest = false

		if CurOptions[i] and (IniOptions[i] == nil or CurOptions[i] ~= IniOptions[i]) then
			if type(val) == "boolean" then
				if not val and CurOptions[i] then
					valtest = true
				end
			else
				valtest = val < CurOptions[i]
			end
		end

		result = result or valtest
	end

	return result
end

function GraphicsLoad()
	local IOptions = {
		MotionBlur = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "MotionBlur"),
		SSAO = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "SSAO"),
		SSR = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "SSR"),
		ShadowBufs = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "ShadowBufs"),
		TemporalAAValue = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "TemporalAAValue")
	}

	if IOptions.TemporalAAValue == nil then
		local oldTemporalAA = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "TemporalAA")

		if oldTemporalAA ~= nil then
			IOptions.TemporalAAValue = oldTemporalAA and 2 or 0
		end
	end

	IOptions.DynamicResolution = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "DynamicResolution")
	IOptions.DynamicResolution = true
	IOptions.ResolutionQuality = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "ResolutionQuality")
	IOptions.Brightness = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "Brightness") or 1

	if _CScript.S097514829923711943842848023498570() ~= 2 then
		IOptions.FocalFactor = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "FocalFactor2") or 0
	end

	if IsMode2D then
		IOptions.WaitVbl = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "WaitVbl")

		if IOptions.WaitVbl == nil then
			IOptions.WaitVbl = true
		end
	end

	GraphicsValidate(IOptions)
end

function GraphicsValidate(IOptions)
	if IOptions.MotionBlur ~= nil then
		_EngineFuncs[358](LUA_PostEffect, "bCMBE", IOptions.MotionBlur)
		DBOptions_SaveLocalSet("MotionBlur", IOptions.MotionBlur)
	end

	if IOptions.ShadowBufs ~= nil then
		_EngineFuncs[358](LUA_RenderLoop, "SHADOW", IOptions.ShadowBufs and true)
		DBOptions_SaveLocalSet("ShadowBufs", IOptions.ShadowBufs)
	end

	if IOptions.SSAO ~= nil then
		_EngineFuncs[358](LUA_RenderLoop, "MODE_SSAO", IOptions.SSAO and 1 or 0)
		DBOptions_SaveLocalSet("SSAO", IOptions.SSAO)
	end

	if IOptions.SSR ~= nil then
		if IsPS4() then
			IOptions.SSR = 0
		end

		_EngineFuncs[358](LUA_RenderLoop, "COMPUTE_SSR", IOptions.SSR)
		DBOptions_SaveLocalSet("SSR", IOptions.SSR)
	end

	if IOptions.TemporalAAValue ~= nil then
		_EngineFuncs[358](LUA_RenderLoop, "ENABLE_TEMPORAL_AA", IOptions.TemporalAAValue / 2)
		DBOptions_SaveLocalSet("TemporalAAValue", IOptions.TemporalAAValue)
	end

	if IOptions.DynamicResolution ~= nil then
		local val = 100

		if IOptions.DynamicResolution then
			val = 0
		end

		_EngineFuncs[358](LUA_RenderLoop, "NEW_RESOLUTION_CMD", val)
		DBOptions_SaveLocalSet("DynamicResolution", IOptions.DynamicResolution)
	end

	if IOptions.ResolutionQuality ~= nil then
		EntryResolutionQuality.ToOverSampling(EntryResolutionQuality, IOptions.ResolutionQuality)
		DBOptions_SaveLocalSet("ResolutionQuality", IOptions.ResolutionQuality)
	end

	if IOptions.Brightness ~= nil then
		if tonumber(IOptions.Brightness) == nil then
			IOptions.Brightness = 1
		end

		if IsMode2D then
			IOptions.Brightness = math.min(math.max(0.2, IOptions.Brightness), 2)
		else
			IOptions.Brightness = math.min(math.max(0.2, IOptions.Brightness), 1)
		end

		DBOptions_SaveLocalSet("Brightness", IOptions.Brightness)
		_EngineFuncs[358](LUA_GlobalFade, "BrightnessValue", IOptions.Brightness)
	end

	if IsMode2D and IOptions.WaitVbl ~= nil then
		DBOptions_SaveLocalSet("WaitVbl", IOptions.WaitVbl)
		_EngineFuncs[335](IOptions.WaitVbl)
	end

	local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()

	if PlatformIndex == 0 and _CScript.S097514829923711943842848023498570() ~= 2 and IOptions.FocalFactor ~= nil then
		if tonumber(IOptions.FocalFactor) == nil then
			IOptions.FocalFactor = 0
		end

		DBOptions_SaveLocalSet("FocalFactor2", IOptions.FocalFactor)
		_EngineFuncs[358](LUA_RenderLoop, "VIRTUALSCALE_FACOTR", IOptions.FocalFactor)
	end
end

function GraphicsInit(IOptions)
	IOptions.MotionBlur = _EngineFuncs[359](LUA_PostEffect, "bCMBE")
	IOptions.SSAO = _EngineFuncs[357](LUA_RenderLoop, "MODE_SSAO") == 1 and true or false
	IOptions.SSR = math.min(math.max(0, math.floor(0.49 + _EngineFuncs[357](LUA_RenderLoop, "COMPUTE_SSR"))), 2)
	IOptions.ShadowBufs = _EngineFuncs[357](LUA_RenderLoop, "SHADOW")
	local value = _EngineFuncs[357](LUA_RenderLoop, "ENABLE_TEMPORAL_AA")
	IOptions.TemporalAAValue = math.min(math.max(0, math.floor(value * 2 + 0.5)), 2)
	local res = _EngineFuncs[357](LUA_RenderLoop, "CUR_RESOLUTION_STATE")
	IOptions.DynamicResolution = res ~= 100
	IOptions.ResolutionQuality = FromOverSampling()
	IOptions.Brightness = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "Brightness") or 1

	if _CScript.S097514829923711943842848023498570() ~= 2 then
		IOptions.FocalFactor = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "FocalFactor2") or 0
	end

	if IsMode2D then
		IOptions.WaitVbl = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "WaitVbl")

		if IOptions.WaitVbl == nil then
			IOptions.WaitVbl = true
		end
	end
end

TabItemAudio_Enable = true

if TabItemAudio_Enable then
	TabItems[#TabItems + 1] = {
		EntryFirstId = 400,
		Init = function (this)
			TabItemAddEntry(this, EntryMainVolume)
			TabItemAddEntry(this, EntryMusicVolume)
			TabItemAddEntry(this, EntrySFXVolume)
			TabItemAddEntry(this, EntryReverb)
			TabItemAddSeparator(this, 30)
			TabItemAddEntry(this, EntryChannelVoice)

			local spectator = _EngineFuncs[357](LUA_ManNet, "IsSpectator")

			TabItemAddEntry(this, spectator and EntrySpectatorVoiceVolume or EntryVoiceVolume)
			TabItemAddEntry(this, EntryMicroVolume)
		end,
		GetContent = function (this)
			DBOptions_BuildTabItemLayout(this, "MENUSPEC_AUDIO")

			return this.Layout
		end,
		UpdateContent = function (this)
			EntrySFXVolume.Enable = CurOptions.MainVolumeOn == true
			EntryMusicVolume.Enable = CurOptions.MainVolumeOn == true
			local channel = CurOptions.ChannelVoice ~= "None"
			EntryMicroVolume.Enable = channel
			EntryVoiceVolume.Enable = channel

			DBOptions_FillTabItemLayout(this)

			return false
		end
	}
end

function GetAudioVolumeIniValue(name, defaultVolumeOn, defaultVolume)
	local volumeOn = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", name .. "VolumeOn")

	if volumeOn == nil then
		volumeOn = defaultVolumeOn
	end

	local volume = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", name .. "Volume")

	if volume == nil then
		volume = defaultVolume
	end

	return volumeOn, volume
end

function ApplyAudioVolume(options, name, rtcp, muteOnChannelNone)
	local volume = options[name .. "Volume"]

	if not options[name .. "VolumeOn"] then
		volume = 0
	end

	if muteOnChannelNone and options.ChannelVoice == "None" then
		volume = 0
	end

	_CScript.S090313424021853155727062023498570398425146(rtcp, volume)
end

function SaveAudioVolume(options, name, rtcp, muteOnChannelNone)
	ApplyAudioVolume(options, name, rtcp, muteOnChannelNone)
	DBOptions_SaveLocalSet(name .. "Volume", options[name .. "Volume"])
	DBOptions_SaveLocalSet(name .. "VolumeOn", options[name .. "VolumeOn"])
end

function AddVolumeLayout(entry, owner, color)
	owner.SubContents[1] = {
		Text = "",
		Class = "TypeButton",
		NavReplaceId = "GridMENUSPEC_AUDIO",
		HoverFXAmplitude = 0,
		Id = entry.Id .. "check",
		Checked = CurOptions[entry.Name .. "VolumeOn"],
		Color = color,
		ColorCheckbox = color,
		ColorBackground = Vector4(0, 0, 0, 0),
		ExtendBorder = Vector4(20, 0, 0, 0),
		CheckboxSize = Vector4(28, 28, 0, 0)
	}

	if not CurOptions[entry.Name .. "VolumeOn"] then
		return
	end

	if entry.Enable == false then
		return
	end

	owner.SubContents[2] = {
		Height = 40,
		NavReplaceId = "GridMENUSPEC_AUDIO",
		Class = "TypeSlider",
		Width = 250,
		Min = 0,
		Max = 100,
		Id = entry.Name .. "VolumeSlider",
		ExtendBorder = Vector4(0, 0, 0, 0),
		Value = CurOptions[entry.Name .. "Volume"],
		Color = DLGPARAMS_SliderColor,
		Callback = {
			FunctionName = entry.Name .. "VolumeSetValue",
			OnRelease = entry.Name .. "VolumeSliderReleased",
			Param = entry
		}
	}
	owner.SubContents[3] = {
		Class = "TypeText",
		MinWidth = 100,
		ExtendBorder = Vector4(20, 0, 20, 0),
		Text = entry.DisplayValue,
		Font = FONT,
		Scale = DLGPARAMS_MenuTextSize,
		Color = color,
		CharMargin = Vector4(0, -5, 0, 0)
	}
end

function BuildAudioVolumeEntry(locId, name, rtpc, muteOnChannelNone)
	return {
		LabelId = locId,
		Name = name,
		OnClick = NEWCB_ClickOnEntry("OnClick" .. name .. "Volume", function (this, params)
			if params and params.TriggerDirection == 1 or params.TriggerDirection == -1 then
				if CurOptions[name .. "VolumeOn"] then
					CurOptions[name .. "Volume"] = math.min(math.max(0, CurOptions[name .. "Volume"] + params.TriggerDirection), 100)

					this.SetValue(CurOptions)
				end
			else
				CurOptions[name .. "VolumeOn"] = not CurOptions[name .. "VolumeOn"]
			end

			this.Apply(CurOptions)
		end),
		Apply = function (options)
			ApplyAudioVolume(options, name, rtpc, muteOnChannelNone)
		end,
		GetIniValue = function (this, options)
			options[name .. "VolumeOn"], options[name .. "Volume"] = GetAudioVolumeIniValue(name, true, 100)
		end,
		SetValue = function (options)
			SaveAudioVolume(options, name, rtpc, muteOnChannelNone)
		end,
		GetDisplayValue = function (this)
			return tostring(CurOptions[name .. "Volume"])
		end,
		BuildRightCell = function (this, cell, color)
			AddVolumeLayout(this, cell, color)
		end
	}
end

EntryMainVolume = BuildAudioVolumeEntry("MENUSPEC_MAINVOLUME", "Main", "RTPC_OptionMenu_MainVolume", false)

function MainVolumeSetValue(userParam, triggerParam)
	if not triggerParam then
		return
	end

	CurOptions.MainVolume = math.min(math.max(0, math.floor(triggerParam.Value + 0.5)), 100)

	if triggerParam.IsCaptured then
		EntryMainVolume.Apply(CurOptions)
	else
		EntryMainVolume.SetValue(CurOptions)
	end
end

function MainVolumeSliderReleased()
	EntryMainVolume.SetValue(CurOptions)
end

EntryMusicVolume = BuildAudioVolumeEntry("MENUSPEC_MUSICVOLUME", "Music", "RTPC_OptionMenu_MusicVolume", false)

function MusicVolumeSetValue(userParam, triggerParam)
	if not triggerParam then
		return
	end

	CurOptions.MusicVolume = math.min(math.max(0, math.floor(triggerParam.Value + 0.5)), 100)

	if triggerParam.IsCaptured then
		EntryMusicVolume.Apply(CurOptions)
	else
		EntryMusicVolume.SetValue(CurOptions)
	end
end

function MusicVolumeSliderReleased()
	EntryMusicVolume.SetValue(CurOptions)
end

EntrySFXVolume = BuildAudioVolumeEntry("MENUSPEC_SFXVOLUME", "SFX", "RTPC_OptionMenu_Sfx_Volume", false)

function SFXVolumeSetValue(userParam, triggerParam)
	if not triggerParam then
		return
	end

	CurOptions.SFXVolume = math.min(math.max(0, math.floor(triggerParam.Value + 0.5)), 100)

	if triggerParam.IsCaptured then
		EntrySFXVolume.Apply(CurOptions)
	else
		EntrySFXVolume.SetValue(CurOptions)
	end
end

function SFXVolumeSliderReleased()
	EntrySFXVolume.SetValue(CurOptions)
end

EntryMicroVolume = BuildAudioVolumeEntry("MENUSPEC_MICROVOLUME", "Micro", "RTPC_MenuOption_MicroVolume", true)

function EntryMicroVolume.GetIniValue(this, options)
	options.MicroVolumeOn = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "MicroVolumeOn")

	if options.MicroVolumeOn == nil then
		options.MicroVolumeOn = true
	end

	options.MicroVolume = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "MicroVolume")

	if options.MicroVolume == nil then
		options.MicroVolume = math.min(math.max(0, math.floor(_CScript.S04540634160188796442817202349857039() * 100 + 0.5)), 100)
	end

	EntryMicroVolume.Apply(options)
end

function EntryMicroVolume.Apply(options)
	if options.MicroVolume ~= nil then
		_CScript.S04570813999372466342159502349857039(options.MicroVolume / 100)
	end

	local microOn = options.MicroVolumeOn

	if options.ChannelVoice == "None" then
		microOn = false
	end

	if microOn ~= nil then
		_CScript.S045617458013646462806717023498(microOn)
	end

	DBOptions_SaveLocalSet("MicroVolume", options.MicroVolume)
	DBOptions_SaveLocalSet("MicroVolumeOn", options.MicroVolumeOn)
end

ShaderGauge = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	if (abs(TexCoord.x - vector4.z) < 0.005)
	{
		if (vector4.z < 0.1) C.w *= vector4.z * 10;
		C.xyz = 0;
	}
	else if (TexCoord.x > vector4.x) discard;
	
	RETURN(C);
	]], DIALOG_HEADER)

function EntryMicroVolume.BuildRightCell(this, cell, color)
	cell.SubContents[1] = {
		HAlign = "left",
		GridRow = 1,
		GridColumn = 1,
		Height = 47,
		Class = "TypeGroup_H",
		SubContents = {}
	}

	AddVolumeLayout(this, cell.SubContents[1], color)

	if CurOptions.MicroVolumeOn and this.Enable ~= false then
		local minDB = -30
		local volume = _CScript.S08971644324691412708872302349857039842514(_CScript.S045307280373820975941005023498570398425())
		local volumeDB = 10 * math.log(volume) / math.log(10)
		local volumeFactor = math.max(0, math.min(1, (volumeDB - minDB) / -minDB))

		if PeakVolume == nil or PeakVolume < volumeFactor then
			PeakVolume = volumeFactor
			PeakVolumeTimer = 0
		else
			PeakVolumeTimer = PeakVolumeTimer + _CScript.S0920048163272665575829650234985703984()

			if PeakVolumeTimer > 1000 then
				PeakVolume = PeakVolume * 0.99 + volumeFactor * 0
			end
		end

		cell.SubContents[2] = {
			HAlign = "left",
			GridRow = 2,
			Class = "TypeGroup_H",
			GridColumn = 1,
			SubContents = {
				{
					Class = "TypeGroup",
					Width = 38,
					Height = 10
				},
				{
					Class = "TypeGroup",
					SubContents = {
						{
							Class = "TypeImage",
							Image = ImageMicroJaugeBack,
							Color = Vector4(0.5, 0.5, 0.5, 1),
							Size = Vector2(240, 32)
						},
						{
							Class = "TypeImage",
							Image = ImageMicroJaugeFront,
							Size = Vector2(240, 32),
							Shader = ShaderGauge,
							ShaderArgs = {
								Vec4 = Vector4(volumeFactor, 0, PeakVolume, 0)
							}
						}
					}
				}
			}
		}
		cell.SubContents[3] = {
			Class = "TypeGroup",
			GridRow = 3,
			Height = 10,
			GridColumn = 1,
			Width = 38
		}
	else
		cell.SubContents[1].GridRow = 2
		cell.SubContents[2] = {
			Class = "TypeGroup",
			GridRow = 1,
			Height = 21,
			GridColumn = 1,
			Width = 38
		}
		cell.SubContents[3] = {
			Class = "TypeGroup",
			GridRow = 3,
			Height = 21,
			GridColumn = 1,
			Width = 38
		}
	end

	cell.Class = "TypeGrid"
	cell.ColumnNumber = 1
	cell.RowNumber = #cell.SubContents
end

function MicroVolumeSetValue(userParam, triggerParam)
	if not triggerParam then
		return
	end

	CurOptions.MicroVolume = math.floor(triggerParam.Value)

	if triggerParam.IsCaptured then
		EntryMicroVolume.Apply(CurOptions)
	else
		EntryMicroVolume.SetValue(CurOptions)
	end
end

function MicroVolumeSliderReleased()
	EntryMicroVolume.SetValue(CurOptions)
end

EntryVoiceVolume = BuildAudioVolumeEntry("MENUSPEC_VOICECHATVOLUME", "Voice", "RTPC_MenuOption_VoiceChatVolume", true)

function VoiceVolumeSetValue(userParam, triggerParam)
	if not triggerParam then
		return
	end

	CurOptions.VoiceVolume = math.floor(triggerParam.Value)

	if triggerParam.IsCaptured then
		EntryVoiceVolume.Apply(CurOptions)
	else
		EntryVoiceVolume.SetValue(CurOptions)
	end
end

function VoiceVolumeSliderReleased()
	EntryVoiceVolume.SetValue(CurOptions)
end

EntrySpectatorVoiceVolume = BuildAudioVolumeEntry("MENUSPEC_VOICECHATVOLUME", "SpectatorVoice", "RTPC_MenuOption_VoiceChatVolume", true)

function EntrySpectatorVoiceVolume.GetIniValue(this, options)
	options.SpectatorVoiceVolumeOn, options.SpectatorVoiceVolume = GetAudioVolumeIniValue("SpectatorVoice", false, 0)
end

function SpectatorVoiceVolumeSetValue(userParam, triggerParam)
	if not triggerParam then
		return
	end

	CurOptions.SpectatorVoiceVolume = math.floor(triggerParam.Value)

	if triggerParam.IsCaptured then
		EntrySpectatorVoiceVolume.Apply(CurOptions)
	else
		EntrySpectatorVoiceVolume.SetValue(CurOptions)
	end
end

function SpectatorVoiceVolumeSliderReleased()
	EntrySpectatorVoiceVolume.SetValue(CurOptions)
end

EntryReverb = {
	LabelId = "MENUSPEC_AUDIOREVERB",
	Tip = "MENUSPEC_AUDIOREVERB_TOOLTIP",
	IsVisible = function (this)
		if IsPS4() then
			return false
		end

		return true
	end,
	ForceValueAfterSaveReady = function (this)
		if not this.IsVisible() then
			local opt = {}

			this:GetIniValue(opt)

			if opt.Reverb then
				this.SetValue({
					Reverb = false
				})
			end
		end
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickReverb", function (this, params)
		if not CurOptions.Reverb then
			DlgOptionsLayout.TempParams = {
				RestoreSave = true
			}

			MDB_PushConfirmation({
				NoButtonText = "MENUSPEC_Cancel",
				Id = "ReverbOn_Confirmation",
				YesButtonText = "MENUSPEC_OK",
				ImageScale = 1.5,
				Message = LOC("MENUSPEC_AUDIOREVERB_ConfirmOn"),
				LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
				OnConfirm = NEWCB("OnConfirmReverbOn", function ()
					CurOptions.Reverb = true

					EntryReverb.SetValue(CurOptions)
				end),
				OnCancel = NEWCB("OnCancelReverbOn", function ()
					return
				end)
			})
		else
			CurOptions.Reverb = false
		end
	end),
	Apply = function (options)
		_CScript.S090313424021853155727062023498570398425146("RTPC_ReverbEngine_On", options.Reverb and 1 or 0)
		_CScript.S090313424021853155727062023498570398425146("RTPC_ReflectionEngine_On", options.Reverb and 1 or 0)
	end,
	GetIniValue = function (this, options)
		options.Reverb = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "Reverb")

		if options.Reverb == nil then
			options.Reverb = false
		end
	end,
	SetValue = function (options)
		DBOptions_SaveLocalSet("Reverb", options.Reverb)
		_CScript.S090313424021853155727062023498570398425146("RTPC_ReverbEngine_On", options.Reverb and 1 or 0)
		_CScript.S090313424021853155727062023498570398425146("RTPC_ReflectionEngine_On", options.Reverb and 1 or 0)
	end,
	GetDisplayValue = function (this)
		return BoolToString(CurOptions.Reverb)
	end
}
EntryChannelVoice = {
	LabelId = "MENUSPEC_VOICECHATCHANNEL",
	Apply = function (options)
		if options.MicroVolume ~= nil then
			EntryMicroVolume.Apply(options)
		end

		EntryVoiceVolume.Apply(options)

		local teammate = 100

		if options.ChannelVoice == "Teammate" then
			teammate = 0
		end

		_CScript.S090313424021853155727062023498570398425146("RTPC_MenuOption_TeamMate_Only", teammate)
	end,
	OnClick = NEWCB_ClickOnEntry("OnClickChannelVoice", function (this, params)
		if params then
			if params.TriggerDirection == 1 then
				if CurOptions.ChannelVoice == "All" then
					CurOptions.ChannelVoice = "Teammate"
				elseif CurOptions.ChannelVoice == "Teammate" then
					CurOptions.ChannelVoice = "None"
				else
					CurOptions.ChannelVoice = "All"
				end

				EntryChannelVoice.SetValue(CurOptions)
			elseif params.TriggerDirection == -1 then
				if CurOptions.ChannelVoice == "All" then
					CurOptions.ChannelVoice = "None"
				elseif CurOptions.ChannelVoice == "Teammate" then
					CurOptions.ChannelVoice = "All"
				else
					CurOptions.ChannelVoice = "Teammate"
				end

				EntryChannelVoice.SetValue(CurOptions)
			end
		end
	end),
	GetIniValue = function (this, options)
		options.ChannelVoice = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "ChannelVoice") or "All"
	end,
	SetValue = function (options)
		DBOptions_SaveLocalSet("ChannelVoice", options.ChannelVoice)
		EntryChannelVoice.Apply(options)
	end,
	GetDisplayValue = function (this)
		return ""
	end,
	Button = function (text, param, color)
		local textScaleDraw = nil

		if CurOptions.ChannelVoice == param then
			local pulse = DBOptions_GetEntryPulseEffect(EntryChannelVoice.Id, param)

			if pulse then
				textScaleDraw = 1 + pulse.Factor / 2
			end
		end

		return {
			Class = "TypeButton",
			Radio = true,
			Text = text,
			Checked = CurOptions.ChannelVoice == param,
			CheckboxSize = Vector4(30, 30, 0, 0),
			Callback = {
				FunctionName = "RadioButtonChannelVoiceClick",
				Param = param
			},
			ExtendBorder = Vector4(0, 0, 0, 0),
			Color = color,
			ColorBackground = Vector4(0, 0, 0, 0),
			ColorCheckbox = color,
			Font = FONT,
			Scale = DLGPARAMS_MenuTextSize,
			TextScaleDraw = textScaleDraw
		}
	end,
	BuildRightCell = function (this, cell, color)
		cell.SubContents[1] = BuildSeparator(10, 10)
		cell.SubContents[2] = this.Button(LOC("MENUSPEC_VOICES_ALL"), "All", color)
		cell.SubContents[3] = BuildSeparator(20, 10)
		cell.SubContents[4] = this.Button(LOC("MENUSPEC_VOICES_TEAMMATE"), "Teammate", color)
		cell.SubContents[5] = BuildSeparator(20, 10)
		cell.SubContents[6] = this.Button(LOC("MENUSPEC_VOICES_NONE"), "None", color)
		cell.SubContents[7] = BuildSeparator(20, 10)
	end
}

function RadioButtonChannelVoiceClick(id)
	CurOptions.ChannelVoice = id

	EntryChannelVoice.SetValue(CurOptions)
end

TabItemControlPC_Enable = IsMode2D

if TabItemControlPC_Enable then
	DBOptions_TabItemControlPC = {
		EntryFirstId = 500,
		Init = function (this, options)
			local list = INPUT_KeyboardMouse_GetInfos()

			for i, info in ipairs(list) do
				local entry = PCControl_CreateEntry(i, info)

				TabItemAddEntry(this, entry)
			end

			TabItemAddEntry(this, EntryMouseSensibility)
			TabItemAddEntry(this, EntryInvertY)

			this.EntriesMove = {}
			this.EntriesEquip = {}
			this.EntriesBottom = {}

			for _, entry in ipairs(this.Entries) do
				if not entry.InputInfo then
					table.insert(this.EntriesBottom, entry)
				elseif entry.InputInfo.Category == "move" then
					table.insert(this.EntriesMove, entry)
				else
					table.insert(this.EntriesEquip, entry)
				end
			end
		end,
		GetContent = function (this)
			this.GridCommandMove = {
				Class = "TypeGrid",
				NavLeftId = "nonav",
				RoundBorderRadius = 35,
				Id = "GridControlMove",
				RowLineThickness = 5,
				NavRightId = "nonav",
				TwoColumnWithFixedSeparator = true,
				ExtendBorder = Vector4(20, 20, 0, 0) * 2
			}
			this.GridCommandEquip = {
				Class = "TypeGrid",
				NavLeftId = "nonav",
				RoundBorderRadius = 35,
				Id = "GridControlEquip",
				RowLineThickness = 5,
				NavRightId = "nonav",
				TwoColumnWithFixedSeparator = true,
				ExtendBorder = Vector4(20, 20, 0, 0) * 2
			}
			this.GridCommandBottom = {
				Class = "TypeGrid",
				NavLeftId = "nonav",
				RoundBorderRadius = 35,
				Id = "GridControlBottom",
				RowLineThickness = 5,
				NavRightId = "nonav",
				TwoColumnWithFixedSeparator = true,
				ExtendBorder = Vector4(20, 20, 0, 0) * 2
			}
			this.Layout = {
				Class = "TypeGroup_V",
				SubContents = {
					{
						Class = "TypeGroup_H",
						SubContents = {
							this.GridCommandMove,
							BuildSeparator(20, 10),
							this.GridCommandEquip
						}
					},
					this.GridCommandBottom
				},
				HeaderLayout = BuildTabHeader("MENUSPEC_CONTROLS", LOC("MENUSPEC_CONTROLS"))
			}
			this.Layout.HeaderLayout.ExtendBorder = Vector4(10, 0, 10, 0)

			return this.Layout
		end,
		UpdateContent = function (this)
			local list = INPUT_KeyboardMouse_GetInfos()
			local perText = {}
			local perTextMulti = {}

			for i, info in ipairs(list) do
				local text = info.Type

				if text == "key" then
					text = text .. tostring(info.KeyCode)
				elseif text == "mouse" then
					text = text .. tostring(info.MouseButton)
				end

				if perText[text] == nil then
					perText[text] = {}
				else
					perTextMulti[text] = perText[text]
				end

				table.insert(perText[text], i)
			end

			for _, entry in ipairs(this.Entries) do
				if entry.InputInfo then
					local text = entry.InputInfo.Type

					if text == "key" then
						text = text .. tostring(entry.InputInfo.KeyCode)
					elseif text == "mouse" then
						text = text .. tostring(entry.InputInfo.MouseButton)
					end

					entry.HasError = perTextMulti[text] ~= nil
				end
			end

			local entries = this.Entries
			this.Entries = this.EntriesMove
			this.Panel = this.GridCommandMove

			DBOptions_FillTabItemLayout(this)

			this.Entries = this.EntriesEquip
			this.Panel = this.GridCommandEquip

			DBOptions_FillTabItemLayout(this)

			this.Entries = this.EntriesBottom
			this.Panel = this.GridCommandBottom

			DBOptions_FillTabItemLayout(this)

			this.Entries = entries
			this.Panel = nil

			return false
		end
	}

	table.insert(TabItems, DBOptions_TabItemControlPC)
end

EntryMouseSensibility = {
	Max = 1,
	LabelId = "MOUSE_Sensibility",
	Min = 0,
	Name = "MouseSensibility",
	DefaultValue = 0.5,
	OnClick = NEWCB_ClickOnEntry("OnClickMouseSensibility", function (this, param)
		if param and param.TriggerDirection then
			CurOptions.MouseSensibility = math.min(math.max(this.Min, CurOptions.MouseSensibility + param.TriggerDirection / 20), this.Max)
		end
	end),
	GetIniValue = function (this, options)
		options.MouseSensibility = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "MouseSensibility")

		if options.MouseSensibility == nil then
			options.MouseSensibility = EntryMouseSensibility.DefaultValue
		end

		_EngineFuncs[353](LUA_WorldAI, 55, options.MouseSensibility)
	end,
	SetValue = function (options)
		DBOptions_SaveSet("MouseSensibility", options.MouseSensibility)
		_EngineFuncs[353](LUA_WorldAI, 55, options.MouseSensibility)
	end,
	GetDisplayValue = function (this)
		return ""
	end,
	BuildRightCell = function (this, cell, color)
		slider = {
			Height = 40,
			Class = "TypeSlider",
			Width = 250,
			Id = "MouseSensibilitySlider",
			Min = this.Min,
			Max = this.Max * 100,
			ExtendBorder = Vector4(20, 0, 0, 0),
			Color = DLGPARAMS_SliderColor,
			Value = CurOptions.MouseSensibility * 100,
			Callback = {
				OnRelease = "MouseSensibilitySliderReleased",
				FunctionName = "MouseSensibilitySliderSetValue"
			}
		}
		cell.SubContents[1] = slider
	end
}
EntryInvertY = {
	LabelId = "INVERT_Y_AXIS",
	Name = "InvertY",
	DefaultValue = false,
	OnClick = NEWCB_ClickOnEntry("OnClickInvertY", function (this, param)
		CurOptions.InvertY = not CurOptions.InvertY
	end),
	GetIniValue = function (this, options)
		options.InvertY = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "InvertY")

		if options.InvertY == nil then
			options.InvertY = false
		end

		_EngineFuncs[353](LUA_WorldAI, 57, options.InvertY)
	end,
	SetValue = function (options)
		DBOptions_SaveSet("InvertY", options.InvertY)
		_EngineFuncs[353](LUA_WorldAI, 57, options.InvertY)
	end,
	GetDisplayValue = function (this)
		return BoolToString(CurOptions.InvertY)
	end
}

function MouseSensibilitySliderSetValue(userParam, triggerParam)
	CurOptions.MouseSensibility = triggerParam.Value / 100
end

function MouseSensibilitySliderReleased()
	EntryMouseSensibility.SetValue(CurOptions)
	UpdateResetButton()
end

function PCControl_CreateEntry(index, info)
	return {
		Name = "Input" .. info.Text,
		InputIndex = index,
		InputInfo = info,
		LabelId = info.Text,
		InputName = info.Text,
		OnClick = NEWCB_ClickOnEntry("OnClickInput" .. tostring(index), function (this, param)
			PCControl_OnClick(this)
		end),
		Apply = function (options)
			return
		end,
		GetIniValue = function (this, options)
			PCControl_GetIniValue(this, options)
		end,
		GetDisplayValue = function (this)
			return PCControl_GetText(CurOptions, this.InputName)
		end,
		IsDefault = function (this)
			local info = this.InputInfo

			if info.DefaultType ~= info.Type then
				return false
			end

			if info.DefaultType == "key" then
				return info.KeyCode == info.DefaultKeyCode
			end

			if info.DefaultType == "mouse" then
				return info.MouseButton == info.DefaultMouseButton
			end

			return true
		end,
		SetDefault = function (this)
			if not this:IsDefault() then
				this.InputInfo = INPUT_KeyboardMouse_SetDefault(this.InputIndex)
				CurOptions.PCControls[this.InputName].Type = this.InputInfo.Type
				CurOptions.PCControls[this.InputName].KeyCode = this.InputInfo.KeyCode
				CurOptions.PCControls[this.InputName].MouseButton = this.InputInfo.MouseButton

				_EngineFuncs[357](LUA_ManSave, "SAVE_LocalSet", "PCControls", CurOptions.PCControls)
				_EngineFuncs[357](LUA_ManSave, "SAVE_LocalSet", "PCControlsVersion", CurOptions.PCControlsVersion)
			end
		end
	}
end

function PCControl_GetIniValue(_entry, _options)
	if not _options.PCControls or not _options.PCControlsVersion then
		_options.PCControls = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "PCControls") or {}
		_options.PCControlsVersion = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "PCControlsVersion")
	end

	if _options.PCControlsVersion ~= 2 then
		_options.PCControls = {}
		_options.PCControlsVersion = 2
	end

	local input = _entry.InputName

	if _options.PCControls[input] then
		if not _options.PCControls[input].Type then
			_options.PCControls[input] = nil
		elseif _options.PCControls[input].Type == "key" then
			if not _options.PCControls[input].KeyCode then
				_options.PCControls[input] = nil
			end
		elseif _options.PCControls[input].Type == "mouse" then
			if not _options.PCControls[input].MouseButton then
				_options.PCControls[input] = nil
			end
		else
			_options.PCControls[input] = nil
		end
	end

	if not _options.PCControls[input] then
		_options.PCControls[input] = {
			Type = _entry.InputInfo.DefaultType,
			KeyCode = _entry.InputInfo.DefaultKeyCode,
			MouseButton = _entry.InputInfo.DefaultMouseButton
		}
	end

	local data = _options.PCControls[input]
	_entry.InputInfo = INPUT_KeyboardMouse_SetInput(_entry.InputIndex, data.Type, data.KeyCode, data.MouseButton)
end

function PCControl_GetText(_options, _input)
	local input = _options.PCControls[_input]

	return INPUT_KeyboardMouse_GetInputText(input)
end

function PCControl_OnItemGotFocus(p1, p2, p3)
	PCControl_HoverInputZone = true
end

function PCControl_Update(db)
	if PCControl_HoverInputZone then
		PCControl_HoverInputZone = nil
		local input = INPUT_GetPressedInput()

		if input ~= nil then
			PCControl_ChosenInput = input
			db.MessageTextControl.Text = INPUT_KeyboardMouse_GetInputText(input)

			return db
		end
	end
end

function PCControl_OnOk(entryId)
	if PCControl_ChosenInput == nil then
		return
	end

	local entry = TabItemEntriesVisible[entryId]

	if entry == nil or entry.InputInfo == nil then
		return
	end

	local info = entry.InputInfo
	local diff = false

	if PCControl_ChosenInput.Type ~= info.Type then
		diff = true
	elseif info.Type == "key" and info.KeyCode ~= PCControl_ChosenInput.KeyCode then
		diff = true
	elseif info.Type == "mouse" and info.MouseButton ~= PCControl_ChosenInput.MouseButton then
		diff = true
	end

	if diff then
		CurOptions.PCControls[entry.InputName] = PCControl_ChosenInput
		entry.InputInfo = INPUT_KeyboardMouse_SetInput(entry.InputIndex, PCControl_ChosenInput.Type, PCControl_ChosenInput.KeyCode, PCControl_ChosenInput.MouseButton)

		_EngineFuncs[357](LUA_ManSave, "SAVE_LocalSet", "PCControls", CurOptions.PCControls)
		_EngineFuncs[357](LUA_ManSave, "SAVE_LocalSet", "PCControlsVersion", CurOptions.PCControlsVersion)
		UpdateResetButton()
	end

	PCControl_ChosenInput = nil
end

function PCControl_OnClick(entry)
	PCControl_ChosenInput = nil
	local db = MDB_CreateConfirmation({
		Update = "PCControl_Update",
		OnConfirm = "PCControl_OnOk",
		ImageScale = 1,
		YesButtonText = "MENUSPEC_OK",
		NoButtonText = "MENUSPEC_Cancel",
		Id = "ReverbOn_Confirmation",
		Title = LOC("MENU_CHOOSEINPUT"),
		Message = entry:GetDisplayValue(),
		LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
		OnCancel = NEWCB("PCControl_OnCancel", function ()
			return
		end),
		CallbacksParam = entry.Id
	})
	db.SubContents[2].Id = "clickzone"
	db.SubContents[2].Callback = {
		OnCursorHover = "PCControl_OnItemGotFocus",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}

	MDB_Push(db)
end
