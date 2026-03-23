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

PlatformIndex = _CScript.S0009175619530171014578050234985703984251()

if PlatformIndex == 1 or PlatformIndex == 2 then
	BotsNumberMax = 2
else
	BotsNumberMax = 3
end

function DBVersusAI_Create(params)
	DBVersusAI_DoLoad(params.Matchmaking)

	DlgVersusAIEntries = {
		EntryLevel,
		EntryBotsNumber
	}

	if params.Matchmaking then
		table.insert(DlgVersusAIEntries, {
			Sep = true,
			Height = 30
		})
		table.insert(DlgVersusAIEntries, EntryMatchmaking)
	end

	DlgVersusAILayout = DlgVersusAI_CreateLayout(params)
	DlgVersusAILayout.Update = "DlgVersusAI_Update"
	DlgVersusAILayout.Callbacks = params.Callbacks
	DlgVersusAILayout.SelectedId = "ButtonOk"

	return DlgVersusAILayout
end

function DBVersusAI_Destroy()
	DlgVersusAILayout = nil
	DlgVersusAIEntries = nil

	DBVersusAI_ClearEntryPulseEffect()
	DBVersusAI_DoSave()
end

function DBVersusAI_DoLoad(authorizeMatchmaking)
	DBVersusAI_Params = {
		Level = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "VersusAILevel"),
		BotsNumber = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "VersusAIBotsNumber")
	}

	if authorizeMatchmaking then
		DBVersusAI_Params.Matchmaking = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "Matchmaking")
	else
		DBVersusAI_Params.Matchmaking = false
	end

	DBVersusAI_DoValidate()
end

function DBVersusAI_DoSave()
	DBVersusAI_DoValidate()
	_EngineFuncs[357](LUA_ManSave, "SAVE_LocalSet", "VersusAILevel", DBVersusAI_Params.Level)
	_EngineFuncs[357](LUA_ManSave, "SAVE_LocalSet", "VersusAIBotsNumber", DBVersusAI_Params.BotsNumber)
	_EngineFuncs[357](LUA_ManSave, "SAVE_LocalSet", "Matchmaking", DBVersusAI_Params.Matchmaking)
end

function DBVersusAI_DoValidate()
	local lvl = DBVersusAI_Params.Level

	if lvl == nil or lvl < 1 or lvl > 3 then
		DBVersusAI_Params.Level = 1
	end

	local bots = DBVersusAI_Params.BotsNumber

	if bots == nil or bots < 1 or BotsNumberMax < bots then
		DBVersusAI_Params.BotsNumber = 1
	end

	if DBVersusAI_Params.Matchmaking == nil then
		DBVersusAI_Params.Matchmaking = true
	end
end

function DlgVersusAI_Update(db)
	DBVersusAI_FillGrid(DlgVersusAILayout.Grid, DlgVersusAIEntries)

	local dt = _CScript.S0920048163272665575829650234985703984()
	local newHoveredId = {}

	for i, info in pairs(DlgVersusAI_HoveredIds) do
		if dt < info then
			newHoveredId[i] = info - dt
		end
	end

	DlgVersusAI_HoveredIds = newHoveredId

	return DlgVersusAILayout
end

function DlgVersusAI_CreateLayout(params)
	local id = params and params.Id or DlgVersusAILayout and DlgVersusAILayout.Id or "DlgVersusAI"
	local prio = params and params.Priority or DlgVersusAILayout and DlgVersusAILayout.Priority or 12
	local matrixBackgroup = Matrix() * 1
	matrixBackgroup.T.z = -50
	local matrixBackframe = Matrix() * 1
	matrixBackframe.T.z = 10
	local matrixTitel = Matrix() * 1
	matrixTitel.T.z = 500
	matrixTitel.T.x = 500
	local buttonOk = BuildButtonChevrons("ButtonOk", LOC("MENU_Go"), "DBVersusAI_OnOk", nil, {
		Scale = 2,
		NavRightId = "nonav",
		NavLeftId = "ButtonCancel"
	})
	local buttonBack = BuildButtonChevrons("ButtonCancel", LOC("MENU_BACK"), "DBVersusAI_OnCancel", nil, {
		NavLeftId = "nonav",
		NavRightId = "ButtonOk"
	})
	local bottomButtonLayout = {
		Class = "TypeGroup",
		Width = 1350,
		HAlignContent = "right",
		SubContents = {
			{
				Class = "TypeGroup_H",
				SubContents = {
					buttonBack,
					buttonOk
				}
			}
		}
	}
	local grid = {
		Class = "TypeGrid",
		NavLeftId = "nonav",
		RoundBorderRadius = 35,
		Id = "Grid",
		RowLineThickness = 12,
		NavRightId = "nonav",
		TwoColumnWithFixedSeparator = true,
		ExtendBorder = Vector4(20, 20, 0, 0) * 2
	}

	DBVersusAI_FillGrid(grid, DlgVersusAIEntries)

	local sc = {
		{
			Class = "TypeGroup_H",
			SubContents = {
				BuildLabelImageAndText(Media_BackTitle, LOC("MENU_VERSUSAI"), 1.4, {
					TextOffset = Vector4(0, 7, 1000, 0),
					TextColor = Vector4(1, 0.89, 0.4, 0.8)
				}),
				BuildSeparator(800, 10)
			}
		},
		BuildSeparator(10, 50),
		grid
	}

	if params.Matchmaking then
		table.insert(sc, {
			Class = "TypeText",
			Scale = 0.7,
			Text = LOC("VERSUSAI_MatchRequestInfo"),
			Font = FONT
		})
		table.insert(sc, BuildSeparator(10, 50))
	else
		table.insert(sc, BuildSeparator(10, 250))
	end

	table.insert(sc, bottomButtonLayout)

	local imagescale = Vector2(1.8, 0.9)
	result = {
		PlaySoundOnHover = "Play_UI_Menu_Button",
		Class = "TypeGroup",
		Id = id,
		Priority = prio,
		SubContents = {
			{
				Class = "TypeImage",
				Pow22 = true,
				Image = Media_KasperMenuBackground,
				Scale2 = imagescale,
				EffectMatrix = matrixBackgroup
			},
			{
				Class = "TypeImage",
				Pow22 = true,
				Image = Image_BackgroundFrame,
				Color = Vector4(1, 1, 1, 1),
				Scale2 = imagescale,
				EffectMatrix = matrixBackframe
			},
			{
				Class = "TypeGroup_V",
				RoundBorderRadius = 35,
				ExtendBorder = Vector4(20, 20, 0, 0) * 2,
				SubContents = sc
			}
		},
		Grid = grid,
		SelectedId = "MainTab"
	}

	return result
end

function DBVersusAI_OnOk(userParams, params)
	local params = {
		MessageId = "LOADING_SCREEN",
		ShowWaitIcon = true,
		ShowProgressBar = false,
		Id = "Loading",
		ImageScale = 1.5,
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}

	MDB_PushWait(params)
	DBVersusAI_DoSave()

	if params and params.TriggerDirection ~= nil and params.TriggerDirection ~= 0 then
		return
	end

	local cb = DlgVersusAILayout.Callbacks

	if cb and cb.LuaIndex and cb.OnOk then
		_EngineFuncs[356](cb.LuaIndex, cb.OnOk, {
			DialogResult = "OK",
			Id = DlgVersusAILayout.Id,
			Callbacks = cb.ChainedCallbacks
		})
	end
end

function DBVersusAI_OnCancel(userParams, params)
	DBVersusAI_DoSave()

	if params and params.TriggerDirection ~= nil and params.TriggerDirection ~= 0 then
		return
	end

	local cb = DlgVersusAILayout.Callbacks

	if cb and cb.LuaIndex and cb.OnClosed then
		_EngineFuncs[356](cb.LuaIndex, cb.OnClosed, {
			DialogResult = "Cancel",
			Id = DlgVersusAILayout.Id,
			Callbacks = cb.ChainedCallbacks
		})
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

function DBVersusAI_CreateCallbackClickOnEntry(_name, _body)
	name = NEWCB_GetUnusedName(_name)

	_G[name] = function (this, params)
		if DlgVersusAILayout == nil then
			return
		end

		_body(this, params)
	end

	return name
end

local DBVersusAI_SaveEntryValue = {}
local DBVersusAI_EntryPulseEffect = {}

function DBVersusAI_ClearEntryPulseEffect()
	DBVersusAI_SaveEntryValue = {}
	DBVersusAI_EntryPulseEffect = {}
end

function DBVersusAI_GetEntryPulseEffect(id, value)
	if not DBVersusAI_SaveEntryValue[id] then
		DBVersusAI_SaveEntryValue[id] = value

		return nil
	end

	local pe = DBVersusAI_EntryPulseEffect[id]

	if DBVersusAI_SaveEntryValue[id] ~= value then
		DBVersusAI_SaveEntryValue[id] = value

		if not pe then
			DBVersusAI_EntryPulseEffect[id] = {
				Time = 0
			}
			pe = DBVersusAI_EntryPulseEffect[id]
		elseif pe.Time > 500 then
			pe.Time = 1000 - pe.Time
		end
	elseif not pe then
		return nil
	end

	pe.Time = pe.Time + _CScript.S0920048163272665575829650234985703984() * 5

	if pe.Time > 1000 then
		DBVersusAI_EntryPulseEffect[id] = nil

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
		ValueColor = Vector4(0.5, 0.5, 0.5, 1),
		LeftBg = CellBackgroundLeftColor,
		RightBg = CellBackgroundRightColor
	},
	Active = {
		LabelColor = Vector4(0, 0.68, 1, 1),
		ValueColor = Vector4(1, 1, 1, 1),
		LeftBg = CellBackgroundLeftColor,
		RightBg = CellBackgroundRightColorActive
	}
}

function DBVersusAI_FillGrid(grid, entries)
	local sc = {}
	local rowInfos = {}
	local row = 0

	for i, entry in ipairs(entries) do
		row = row + 1

		if entry.Sep then
			table.insert(sc, {
				NoFocus = true,
				Class = "TypeGroup",
				GridColumn = 1,
				Height = entry.Height,
				GridRow = row
			})
		else
			local tracked = DlgVersusAI_HoveredIds[entry.Id]
			rowInfos[row] = {
				Disabled = false,
				Id = entry.Id
			}
			local set = ItemSettings.Enabled
			local leftBgColor, rightBgColor = nil

			if tracked then
				set = ItemSettings.Active

				if tracked < 100 then
					local r = tracked / 100
					rightBgColor = r * set.RightBg + (1 - r) * ItemSettings.Enabled.RightBg
					leftBgColor = r * set.LeftBg + (1 - r) * ItemSettings.Enabled.LeftBg
				end
			end

			rightBgColor = rightBgColor or set.RightBg
			leftBgColor = leftBgColor or set.LeftBg
			entry.Label = "  " .. LOC(entry.LabelId)

			table.insert(sc, {
				HAlign = "left",
				GridColumn = 1,
				Class = "TypeGroup",
				HoverFXAmplitude = 0,
				Id = entry.Id .. "_label",
				GridRow = row,
				CellBackground = leftBgColor,
				SubContents = {
					{
						Class = "TypeText",
						ExtendBorder = Vector4(20, 0, 20, 0),
						Text = entry.Label,
						Font = FONT,
						Scale = DLGPARAMS_MenuTextSize,
						Color = set.LabelColor,
						CharMargin = Vector4(0, -5, 0, 0)
					}
				}
			})

			if entry.MultilineLabel then
				sc[#sc].SubContents[1].HAlign = "left"
			end

			entry.DisplayValue = entry:GetDisplayValue()

			table.insert(sc, {
				Height = 60,
				Class = "TypeGroup_H",
				HAlign = "left",
				GridColumn = 2,
				HoverFXAmplitude = 0,
				Id = entry.Id,
				GridRow = row,
				CellBackground = rightBgColor,
				SubContents = {}
			})

			if entry.BuildRightCell then
				entry:BuildRightCell(sc[#sc], set.ValueColor)
			else
				sc[#sc].SubContents[1] = {
					Class = "TypeText",
					ExtendBorder = Vector4(20, 0, 20, 0),
					Text = entry.DisplayValue,
					Font = FONT,
					Scale = DLGPARAMS_MenuTextSize,
					Color = set.ValueColor,
					CharMargin = Vector4(0, -5, 0, 0)
				}
				local pulse = DBVersusAI_GetEntryPulseEffect(entry.Id, entry.DisplayValue)

				if pulse then
					sc[#sc].SubContents[1].TextScaleDraw = 1 + pulse.Factor
				end
			end
		end
	end

	grid.SubContents = sc
	grid.RowNumber = row
	grid.RowInfos = rowInfos
	grid.HoverFXAmplitude = 0
	grid.ColumnNumber = 2
	grid.Callback = {
		OnCursorHover = "DBVersusAI_OnGridCursorHover",
		FunctionName = "DBVersusAI_OnGridActivateEntry"
	}
end

DlgVersusAI_HoveredIds = {}

function DBVersusAI_OnGridCursorHover(by, infos)
	if infos and infos.RowInfo and infos.RowInfo.Id then
		if infos.RowInfo.Disabled then
			return
		end

		DlgVersusAI_HoveredIds[infos.RowInfo.Id] = 120
	end
end

function DBVersusAI_OnGridActivateEntry(param, infos)
	if infos and infos.RowInfo and infos.RowInfo.Id then
		if infos.RowInfo.Disabled then
			return
		end

		for _, entry in ipairs(DlgVersusAIEntries) do
			if entry.Id == infos.RowInfo.Id and entry.OnClick then
				_G[entry.OnClick](entry, infos)
			end
		end
	end
end

EntryLevel = {
	LabelId = "VERSUSAI_Level",
	Id = "Level",
	OnClick = DBVersusAI_CreateCallbackClickOnEntry("OnClickLevel", function (this, params)
		if params then
			if params.TriggerDirection == 1 then
				DBVersusAI_Params.Level = DBVersusAI_Params.Level + 1

				if DBVersusAI_Params.Level > 3 then
					DBVersusAI_Params.Level = 1
				end
			elseif params.TriggerDirection == -1 then
				DBVersusAI_Params.Level = DBVersusAI_Params.Level - 1

				if DBVersusAI_Params.Level < 1 then
					DBVersusAI_Params.Level = 3
				end
			end
		end
	end),
	GetDisplayValue = function (this)
		return ""
	end,
	Button = function (text, param, color)
		local textScaleDraw = nil

		if DBVersusAI_Params.Level == param then
			local pulse = DBVersusAI_GetEntryPulseEffect(EntryLevel.Id, param)

			if pulse then
				textScaleDraw = 1 + pulse.Factor / 2
			end
		end

		return {
			Class = "TypeButton",
			Radio = true,
			Text = text,
			Checked = DBVersusAI_Params.Level == param,
			CheckboxSize = Vector4(30, 30, 0, 0),
			Callback = {
				FunctionName = "EntryLevel_RadioButtonClick",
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
		cell.SubContents[2] = this.Button(LOC("VERSUSAI_LevelEasy"), 1, color)
		cell.SubContents[3] = BuildSeparator(20, 10)
		cell.SubContents[4] = this.Button(LOC("VERSUSAI_LevelMedium"), 2, color)
		cell.SubContents[5] = BuildSeparator(20, 10)
		cell.SubContents[6] = this.Button(LOC("VERSUSAI_LevelHard"), 3, color)
		cell.SubContents[7] = BuildSeparator(20, 10)
	end
}

function EntryLevel_RadioButtonClick(param)
	DBVersusAI_Params.Level = param
end

EntryBotsNumber = {
	LabelId = "VERSUSAI_BotsNumber",
	TextMinWidth = 100,
	Min = 1,
	Id = "BotsNumber",
	DefaultValue = 1,
	Max = BotsNumberMax,
	OnClick = DBVersusAI_CreateCallbackClickOnEntry("OnClickBotsNumber", function (this, param)
		if param and param.TriggerDirection then
			DBVersusAI_Params.BotsNumber = math.min(math.max(this.Min, DBVersusAI_Params.BotsNumber + param.TriggerDirection), this.Max)
		end
	end),
	GetDisplayValue = function (this)
		this.TextMinWidth = 100

		return tostring(DBVersusAI_Params.BotsNumber)
	end,
	BuildRightCell = function (this, cell, color)
		cell.SubContents[1] = {
			Height = 40,
			NavReplaceId = "Grid",
			Class = "TypeSlider",
			Width = 250,
			Id = "BotsNumberSlider",
			Min = this.Min,
			Max = this.Max,
			ExtendBorder = Vector4(20, 0, 0, 0),
			Color = DLGPARAMS_SliderColor,
			Callback = {
				FunctionName = "EntryBotsNumber_SliderSetValue"
			},
			Value = DBVersusAI_Params.BotsNumber
		}
		cell.SubContents[2] = {
			Class = "TypeText",
			ExtendBorder = Vector4(20, 0, 20, 0),
			Text = this.DisplayValue,
			Font = FONT,
			Scale = DLGPARAMS_MenuTextSize,
			Color = color,
			CharMargin = OPTIONS_CHARMARGIN,
			MinWidth = this.TextMinWidth
		}
	end
}

function EntryBotsNumber_SliderSetValue(userParam, triggerParam)
	DBVersusAI_Params.BotsNumber = math.min(math.max(1, math.floor(triggerParam.Value + 0.4999)), BotsNumberMax)
end

EntryMatchmaking = {
	Id = "Matchmaking",
	LabelId = "VERSUSAI_MatchRequest",
	OnClick = DBVersusAI_CreateCallbackClickOnEntry("OnClickMatchmaking", function (this, params)
		DBVersusAI_Params.Matchmaking = not DBVersusAI_Params.Matchmaking
	end),
	GetDisplayValue = function (this)
		return DBVersusAI_Params.Matchmaking and LOC("MENU_On") or LOC("MENU_Off")
	end
}
