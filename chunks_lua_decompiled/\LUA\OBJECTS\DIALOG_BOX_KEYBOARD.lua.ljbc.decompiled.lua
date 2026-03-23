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

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
FONT_NAME = _CScript.S04260337395015127791801002349857(Font_ToString(FONTS.DialogBox))
LUA_DIALOG_BOX = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX.LUA")
KeyboardStates = {
	Letters = true,
	Shift = false,
	Langage = "EN",
	ReturnIsOk = false
}
KeyboardFR = {
	spaceName = "espace",
	line2 = "qsdfghjklm",
	line1 = "azertyuiop",
	returnName = "retour",
	line3 = "wxcvbn'"
}
KeyboardENG = {
	spaceName = "space",
	line2 = "asdfghjkl'",
	line1 = "qwertyuiop",
	returnName = "return",
	line3 = "zxcvbnm"
}
Lines = {}
LinesControls = {}
CurrentLine = 1
LineColor = Vector4(0, 0, 0, 1)

function Lines_Init(text)
	CurrentLine = 1
	Lines = {
		text
	}

	UpdateLinesControl()
end

function AllLines()
	local result = ""

	for i = 1, #Lines - 1 do
		result = result .. Lines[i] .. "\n"
	end

	result = result .. Lines[#Lines]

	return result
end

function Lines_AddChar(char)
	if DlgParams.MaxLength > 0 and string.len(Lines[CurrentLine]) == DlgParams.MaxLength then
		return
	end

	Lines[CurrentLine] = Lines[CurrentLine] .. char
	LinesControls[CurrentLine].Text = Lines[CurrentLine]

	if #Lines == 1 then
		TextScrollView.HOffset = 1
	end

	OnModified()
end

function Lines_Back()
	if string.len(Lines[CurrentLine]) == 0 then
		if CurrentLine == 1 then
			return
		end

		Lines[CurrentLine] = nil
		CurrentLine = CurrentLine - 1

		UpdateLinesControl()
	end

	Lines[CurrentLine] = string.sub(Lines[CurrentLine], 0, string.len(Lines[CurrentLine]) - 1)
	LinesControls[CurrentLine].Text = Lines[CurrentLine]

	OnModified()
end

function Lines_AddCR()
	CurrentLine = CurrentLine + 1
	Lines[CurrentLine] = ""
	TextScrollView.VOffset = 1
	TextScrollView.HOffset = 0

	UpdateLinesControl()
	OnModified()
end

function UpdateLinesControl()
	local needupdate = false

	for i = 1, #Lines do
		if i > #LinesControls or not LinesControls[i] then
			LinesControls[i] = {
				Class = "TypeText",
				Scale = 1,
				Text = Lines[i],
				Color = LineColor
			}
			needupdate = true
		else
			LinesControls[i].Text = Lines[i]
		end
	end

	while #LinesControls > #Lines do
		LinesControls[#LinesControls] = nil
		needupdate = true
	end

	if needupdate then
		TextScrollView.SubContents[1].SubContents = LinesControls
	end
end

TextScrollView = {
	RoundBorderRadius = 16,
	Class = "TypeScrollView",
	Id = "TextScrollView",
	HOffset = 0,
	VOffset = 0,
	ExtendBorder = Vector4(8, 8, 0, 0) * 2,
	Callback = {
		FunctionName = "TextScrollViewSetValue"
	},
	SubContents = {
		{
			Class = "TypeGroup_V",
			HAlignContent = "left",
			SubContents = LinesControls
		}
	}
}

function TextScrollViewSetValue(userParam, triggerParam)
	if triggerParam.X then
		TextScrollView.HOffset = value.X
	end

	if triggerParam.Y then
		TextScrollView.VOffset = value.Y
	end
end

function GetTextScrollView()
	if not DlgParams.DualPane and DlgParams.DisplayText then
		TextScrollView.Color = Vector4(0, 0, 0, 0)
		TextScrollView.Height = 48
	else
		TextScrollView.Color = Vector4(1, 1, 1, 1)
		TextScrollView.Height = 100
	end

	if DlgParams.OnlyDigit then
		TextScrollView.Width = 150
	else
		TextScrollView.Width = 500
	end

	return TextScrollView
end

function SetKey(Code)
	Lines_AddChar(Code)
end

function Backspace()
	Lines_Back()
end

function Return()
	Lines_AddCR()
end

function Shift()
	KeyboardStates.Shift = not KeyboardStates.Shift

	BuildKeyboard()
end

function SwapKeyboard()
	KeyboardStates.Letters = not KeyboardStates.Letters

	BuildKeyboard()
end

function OnOk()
	Open = false

	if DlgParams.OnClosed then
		_EngineFuncs[359](DlgParams.LuaIndex, DlgParams.OnClosed, AllLines())
	end
end

function OnCancel()
	Open = false

	if DlgParams.OnClosed then
		_EngineFuncs[359](DlgParams.LuaIndex, DlgParams.OnClosed, nil)
	end
end

function OnModified()
	if DlgParams.OnModified then
		_EngineFuncs[359](DlgParams.LuaIndex, DlgParams.OnModified, AllLines())
	end
end

function KeyItem(Code)
	return {
		Height = 50,
		Scale = 0.7,
		Class = "TypeButton",
		Width = 50,
		Text = Code,
		Color = Vector4(0.2, 0.2, 0.2, 0.8),
		ExtendBorder = Extend,
		Callback = {
			FunctionName = "SetKey",
			Param = Code
		}
	}
end

function BuildKeyItems(letters, table)
	table = table or {}

	for i = 1, string.len(letters) do
		table[#table + 1] = KeyItem(string.sub(letters, i, i))
	end

	return table
end

Keyboard = {
	Class = "TypeGroup_V"
}

function BuildKeyboardWithParams(params)
	local str1, str2, str3 = nil

	if KeyboardStates.Letters then
		str1 = KeyboardStates.Shift and string.upper(params.line1) or params.line1
		str2 = KeyboardStates.Shift and string.upper(params.line2) or params.line2
		str3 = KeyboardStates.Shift and string.upper(params.line3) or params.line3
	else
		str1 = "1234567890"
		str2 = "-+*/:()&[]"
		str3 = ".,;?!'" .. "\""
	end

	local line1 = {
		Class = "TypeGroup_H",
		SubContents = BuildKeyItems(str1)
	}
	local line2 = {
		Class = "TypeGroup_H",
		SubContents = BuildKeyItems(str2)
	}
	local line3 = {
		{
			Text = "shift",
			Height = 50,
			Class = "TypeButton",
			Width = 75,
			Scale = 0.5,
			Color = KeyboardStates.Shift and Vector4(0.5, 0.5, 0.5, 0.8) or Vector4(0.33, 0.33, 0.33, 0.8),
			ExtendBorder = Extend,
			Callback = {
				FunctionName = "Shift"
			}
		}
	}

	BuildKeyItems(str3, line3)

	line3[#line3 + 1] = {
		Text = "back",
		Height = 50,
		Class = "TypeButton",
		Width = 75,
		Scale = 0.5,
		Color = Vector4(0.33, 0.33, 0.33, 0.8),
		ExtendBorder = Extend,
		Callback = {
			FunctionName = "Backspace"
		}
	}
	line3 = {
		Class = "TypeGroup_H",
		SubContents = line3
	}
	local line4 = {
		{
			Height = 50,
			Scale = 0.5,
			Class = "TypeButton",
			Width = 125,
			Text = KeyboardStates.Letters and "_123" or "ABC",
			Color = Vector4(0.33, 0.33, 0.33, 0.8),
			Callback = {
				FunctionName = "SwapKeyboard"
			}
		},
		{
			Height = 50,
			Scale = 0.5,
			Class = "TypeButton",
			Width = 150,
			Text = params.spaceName,
			Color = Vector4(0.2, 0.2, 0.2, 0.8),
			Callback = {
				Param = " ",
				FunctionName = "SetKey"
			}
		},
		KeyItem("@"),
		KeyItem(".")
	}

	if KeyboardStates.ReturnIsOk then
		line4[#line4 + 1] = {
			Text = "OK",
			Height = 50,
			Scale = 0.5,
			Class = "TypeButton",
			Width = 125,
			Color = Vector4(0.33, 0.33, 0.33, 0.8),
			Callback = {
				FunctionName = "OnOk"
			}
		}
	else
		line4[#line4 + 1] = {
			Height = 50,
			Scale = 0.5,
			Class = "TypeButton",
			Width = 125,
			Text = params.returnName,
			Color = Vector4(0.33, 0.33, 0.33, 0.8),
			Callback = {
				FunctionName = "Return"
			}
		}
	end

	line4 = {
		Class = "TypeGroup_H",
		SubContents = line4
	}

	if not DlgParams.DualPane and DlgParams.DisplayText then
		LineColor = Vector4(0.9, 0.9, 0.9, 1)
		Keyboard.SubContents = {
			GetTextScrollView(),
			line1,
			line2,
			line3,
			line4
		}
	else
		Keyboard.SubContents = {
			line1,
			line2,
			line3,
			line4
		}
	end
end

function BuildDigitKeyboard()
	local line1 = {
		Class = "TypeGroup_H",
		SubContents = BuildKeyItems("123")
	}
	local line2 = {
		Class = "TypeGroup_H",
		SubContents = BuildKeyItems("456")
	}
	local line3 = {
		Class = "TypeGroup_H",
		SubContents = BuildKeyItems("789")
	}
	local line4 = {
		Class = "TypeGroup_H",
		SubContents = BuildKeyItems(" 0 ")
	}
	line4.SubContents[1].Text = "<-"
	line4.SubContents[1].Callback = {
		FunctionName = "Backspace"
	}
	line4.SubContents[3].Text = "OK"
	line4.SubContents[3].Callback = {
		FunctionName = "OnOk"
	}

	if not DlgParams.DualPane and DlgParams.DisplayText then
		LineColor = Vector4(0.9, 0.9, 0.9, 1)
		Keyboard.SubContents = {
			GetTextScrollView(),
			line1,
			line2,
			line3,
			line4
		}
	else
		Keyboard.SubContents = {
			line1,
			line2,
			line3,
			line4
		}
	end
end

function BuildKeyboard()
	KeyboardPanel.Color = DlgParams.Color

	if DlgParams.OnlyDigit then
		BuildDigitKeyboard()

		return
	end

	if KeyboardStates.Langage == "fr" or KeyboardStates.Langage == "FR" then
		BuildKeyboardWithParams(KeyboardFR)

		return
	end

	BuildKeyboardWithParams(KeyboardENG)
end

TitleTextControl = {
	Scale = 1,
	Text = "",
	Class = "TypeText",
	Color = Vector4(0, 1, 1, 1),
	ExtendBorder = Vector4(20, 20, 0, 0) * 2
}
ButtonOK = {
	Scale = 0.7,
	Text = "OK",
	Class = "TypeButton",
	Color = Vector4(0.33, 0.33, 0.33, 0.8),
	Callback = {
		FunctionName = "OnOK"
	}
}
ButtonCancel = {
	Scale = 0.7,
	Text = "Cancel",
	Class = "TypeButton",
	Color = Vector4(0.33, 0.33, 0.33, 0.8),
	Callback = {
		FunctionName = "OnCancel"
	}
}
Separator = {
	Class = "TypeGroup_V",
	MinHeight = 10,
	Color = Vector4(0, 0, 0, 1),
	SubContents = {}
}
UpperLayout = {
	RoundBorderRadius = 15,
	Class = "TypeGroup_V",
	Width = 540,
	Color = Vector4(0.2, 0.2, 0.2, 0.99),
	SubContents = {
		TitleTextControl,
		TextScrollView,
		Separator,
		{
			Class = "TypeGroup_H",
			Color = Vector4(0, 1, 0, 1),
			SubContents = {
				ButtonCancel,
				ButtonOK
			}
		},
		Separator
	}
}
UpperPanel = {
	RoundBorderRadius = 15,
	MinHeight = 75,
	Class = "TypeGroup_V",
	Width = 540,
	Color = Vector4(0.2, 0.2, 0.2, 0.99),
	SubContents = {
		UpperLayout
	}
}
KeyboardPanel = {
	RoundBorderRadius = 15,
	Class = "TypeGroup_V",
	Color = Vector4(0.2, 0, 0.2, 0.99),
	ExtendBorder = Vector4(20, 20, 0, 0),
	SubContents = {
		Keyboard
	}
}
DialogLayout = {
	Id = "Keyboard",
	Class = "TypeGroup_V",
	MatrixOffset = Matrix(),
	SubContents = {
		UpperPanel,
		Separator,
		KeyboardPanel
	}
}
Open = false
Priority = 17

function CompleteDlgParams(params)
	params.Text = params.Text or ""
	params.DualPane = params.DualPane or false
	params.Multiline = params.Multiline or false
	params.OnlyDigit = params.OnlyDigit or false
	params.DisplayText = params.DisplayText == nil or params.DisplayText
	params.MatrixOffset = params.MatrixOffset or Matrix()
	params.MaxLength = params.MaxLength or 0
	params.DisplayFlags = params.DisplayFlags or nil
	params.Color = params.Color or Vector4(0.2, 0.2, 0.2, 0.99)

	if not params.LuaIndex then
		params.OnClosed = nil
		params.OnModified = nil
	end

	return params
end

function OpenKeyboard(priority, params)
	Open = true

	CreateKeyboard(priority, params)
end

function CreateKeyboard(priority, params)
	DlgParams = CompleteDlgParams(params)
	Priority = priority or 17
	KeyboardStates.Langage = params.Langage
	KeyboardStates.ReturnIsOk = not params.Multiline
	DialogLayout.DisplayFlags = DlgParams.DisplayFlags
	DialogLayout.OwnerId = params.OwnerId

	if not DlgParams.DualPane then
		DialogLayout.SubContents = {
			KeyboardPanel
		}
	else
		DialogLayout.SubContents = {
			UpperPanel,
			Separator,
			KeyboardPanel
		}
		UpperLayout.SubContents = {}

		if DlgParams.Title then
			TitleTextControl.Text = DlgParams.Title
			UpperLayout.SubContents[#UpperLayout.SubContents + 1] = TitleTextControl
		end

		if DlgParams.DisplayText then
			if #UpperLayout.SubContents == 0 then
				UpperLayout.SubContents[#UpperLayout.SubContents + 1] = Separator
			end

			UpperLayout.SubContents[#UpperLayout.SubContents + 1] = GetTextScrollView()
			UpperLayout.SubContents[#UpperLayout.SubContents + 1] = Separator
		end

		if params.Multiline then
			UpperLayout.SubContents[#UpperLayout.SubContents + 1] = {
				Class = "TypeGroup_H",
				Color = Vector4(0, 0, 0, 1),
				SubContents = {
					ButtonCancel,
					ButtonOK
				}
			}
			UpperLayout.SubContents[#UpperLayout.SubContents + 1] = Separator
		end
	end

	DialogLayout.MatrixOffset = DlgParams.MatrixOffset

	BuildKeyboard()
	Lines_Init(DlgParams.Text)

	return DialogLayout
end

function CloseKeyboard()
	OnOk()
end

function SetText(text)
	Lines_Init(text or "")
end

function UpdateIA()
	if Open then
		if DialogLayout.OwnerId then
			ownerOpened = _EngineFuncs[359](LUA_DIALOG_BOX, "IsOpened", DialogLayout.OwnerId)

			if not ownerOpened then
				CloseKeyboard()

				return
			end
		end

		ADD_DialogBox(DialogLayout, Priority)
	end
end

_EngineFuncs[377](100, "UpdateIA")

function End()
	return
end
