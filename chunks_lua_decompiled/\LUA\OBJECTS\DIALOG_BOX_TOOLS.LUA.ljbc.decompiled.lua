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

DLGPARAMS_MenuTextSize = 0.8
DLGPARAMS_MenuHeaderTextSize = 0.9
DLGPARAMS_PlayerNameSize = 0.9

function DBTools_Preload()
	return
end

Media_BackTitle = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/FondTitre.png")
Media_BackText = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Fondtext.png")
Media_BackTextDegrad = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/LineGradient.png")
Media_BackCancel = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/FondBouton_No.png")
Media_ScrollArrow = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Fleche_ScrollBarLessBlank.png")
Media_SoundOn = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Sound_ON.png")
Media_SoundOff = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Sound_OFF.png")
Media_Friends = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Smile_FRIENDS.png")
Media_Ban = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Smile_BAN.png")
Media_BackOrange = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/FondBouton_Orange.png")
Media_BackBlue = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/FondBouton_Blu.png")
Media_Chevrons = {
	Blue = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Menu02/flecheBlu.png"),
	White = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Menu02/flecheBlanc.png"),
	Yellow = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Menu02/flechejaune.png")
}
Media_KasperMenuBackground = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/MENU02/BigFondPlayerSimple.psd")
Media_KasperTabHeadersBackground = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/MENU02/BigFondPlayerSimpleTab.png")
Media_WaitRotatingIcon = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Sound_ON.png")
Media_PS4_L1 = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Pictos/Ps4_NavArmory_LeftPanel.png")
Media_PS4_R1 = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Pictos/Ps4_NavArmory_RightPanel.png")
IsPadMode = INPUT_IsPadMode()
IsMode2D = INPUT_IsCursorMode()
PlatformIndex = _CScript.S0009175619530171014578050234985703984251()

function IsPS4()
	return PlatformIndex == 1 or PlatformIndex == 2
end

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
FONT = _CScript.S04260337395015127791801002349857(Font_ToString(FONTS.DialogBox))

function BoolToString(value)
	return value and LOC("MENUSPEC_Yes") or LOC("MENUSPEC_No")
end

function DBTools_ParseContent(content, callback)
	if not callback(content) then
		return
	end

	if content.SubContents then
		for _, child in ipairs(content.SubContents) do
			DBTools_ParseContent(child, callback)
		end
	end
end

function BuildSeparator(width, height)
	return {
		Class = "TypeGroup",
		Width = width,
		Height = height
	}
end

function BuildLabelImageAndText(image, text, textscale, moreparams)
	local result = {
		Class = "TypeGroup",
		Color = Vector4(0, 0, 0, 0),
		SubContents = {
			{
				Class = "TypeImage",
				Image = image
			},
			{
				Class = "TypeText",
				Text = text,
				Scale = textscale
			}
		}
	}

	if moreparams then
		if moreparams.TextOffset then
			result.SubContents[2].TextOffsetDraw = moreparams.TextOffset
		end

		if moreparams.TextColor then
			result.SubContents[2].Color = moreparams.TextColor
		end
	end

	return result
end

function BuildButtonImageAndText(id, image, text, cb, cbparam, moreparams)
	result = {
		Class = "TypeGroup",
		Id = id,
		Color = Vector4(0, 0, 0, 0),
		Callback = {
			FunctionName = cb,
			Param = cbparam
		},
		SubContents = {
			{
				Class = "TypeImage",
				Image = image
			},
			{
				Class = "TypeText",
				Text = text
			}
		}
	}

	if moreparams then
		if moreparams.NoExtendBorder then
			result.ExtendBorder = Vector4(0, 0, 0, 0)
		end

		if moreparams.Scale then
			result.SubContents[1].Scale = moreparams.Scale
			result.SubContents[2].Scale = moreparams.Scale
		end

		if moreparams.ImageColor then
			result.SubContents[1].Color = moreparams.ImageColor
		end

		if moreparams.ImageScale then
			result.SubContents[1].Scale = moreparams.ImageScale
		end

		if moreparams.ImageScale2 then
			result.SubContents[1].Scale2 = moreparams.ImageScale2
		end

		if moreparams.ImageShader then
			result.SubContents[1].Shader = moreparams.ImageShader
		end

		if moreparams.TextOffset then
			result.SubContents[2].TextOffsetDraw = moreparams.TextOffset
		end

		if moreparams.TextScale then
			result.SubContents[2].Scale = moreparams.TextScale
		end

		if moreparams.TextAdaptToParent then
			result.SubContents[2].AdaptToParent = moreparams.TextAdaptToParent
		end

		if moreparams.TextAdaptToParentRatio then
			result.SubContents[2].AdaptToParentRatio = moreparams.TextAdaptToParentRatio
		end

		if moreparams.TextColor then
			result.SubContents[2].TextColor = moreparams.TextColor
		end
	end

	return result
end

function BuildButtonChevrons(id, text, cb, cbparam, moreparams)
	local callback = nil

	if cb then
		callback = {
			LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
			FunctionName = cb,
			Param = cbparam
		}
	end

	local result = {
		Class = "TypeButtonChevron",
		Id = id,
		Callback = callback,
		Text = text
	}

	if moreparams then
		for key, value in pairs(moreparams) do
			result[key] = value
		end
	end

	return result
end

function BuildButtonChevronsCB(id, text, cb, moreparams)
	local callback = nil

	if cb then
		callback = {}

		for key, value in pairs(cb) do
			callback[key] = value
		end

		if not callback.LuaIndex then
			callback.LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		end
	end

	local result = {
		Class = "TypeButtonChevron",
		Id = id,
		Callback = callback,
		Text = text
	}

	if moreparams then
		for key, value in pairs(moreparams) do
			result[key] = value
		end
	end

	return result
end

function BuildButtonImage(id, callback, callbackparam, image, imageshader)
	return {
		Class = "TypeGroup",
		Id = id,
		Color = Vector4(0, 0, 0, 0),
		Callback = {
			FunctionName = callback,
			Param = callbackparam
		},
		SubContents = {
			{
				Class = "TypeImage",
				Image = image,
				Shader = imageshader
			}
		}
	}
end

function BuildTabHeader(id, text, textcolor)
	return {
		Class = "TypeButtonChevron",
		CannotBeSelectedId = true,
		Id = id,
		Text = _EngineFuncs[28](text),
		Color = textcolor,
		Scale = DLGPARAMS_MenuHeaderTextSize
	}
end

function AddTabPictos(tabLayout, margin)
	if IsPS4() and not INPUT_HasBothVRControllers() then
		tabLayout.PictoLeft = Media_PS4_L1
		tabLayout.PictoRight = Media_PS4_R1

		if margin ~= nil then
			tabLayout.PictoMaxLeft = -margin
			tabLayout.PictoMinRight = margin
		end
	end
end

function RemoveTabPictos(tabLayout)
	tabLayout.PictoLeft = nil
	tabLayout.PictoRight = nil
	tabLayout.PictoMaxLeft = nil
	tabLayout.PictoMinRight = nil
end

function BuildMessageBox(params)
	local sc = {}

	if params.Title then
		sc[#sc + 1] = BuildLabelImageAndText(Media_BackTitle, params.Title, 1.5, {
			TextOffset = Vector4(0, 12, 0, 0)
		})
		sc[#sc + 1] = BuildSeparator(10, 80)
	end

	sc[#sc + 1] = {
		Class = "TypeGroup",
		Color = Vector4(0, 0, 0, 0),
		SubContents = {
			{
				Class = "TypeImage",
				Image = Media_BackText,
				Scale = params.BackgroundScale or 1
			},
			{
				Class = "TypeText",
				Text = params.Message
			}
		}
	}

	if params.Action ~= nil then
		sc[#sc + 1] = BuildButtonChevronsCB(params.Action, params.Action, {
			FunctionName = params.FunctionName,
			LuaIndex = params.LuaIndex
		})
		sc[#sc].PlaySoundOnHover = "Play_UI_Menu_Button"
	end

	local result = {
		Class = "TypeGroup_V",
		Id = params.Id or "ConfirmationDialog",
		Color = Vector4(0, 0, 0, 0),
		Priority = params.priority or 20,
		SubContents = sc
	}

	return result
end

MatrixArrowDown = Matrix(Vector4(-1, 0, 0, 0), Vector4(0, -1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1))
MatrixArrowLeft = Matrix(Vector4(0, 1, 0, 0), Vector4(-1, 0, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1))
MatrixArrowRight = Matrix(Vector4(0, -1, 0, 0), Vector4(1, 0, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1))

function BuildButtonArrow(callbackName, id, scale, effectMatrix)
	return {
		Class = "TypeGroup",
		Id = id,
		Color = Vector4(0, 0, 0, 0),
		Callback = {
			LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
			FunctionName = callbackName
		},
		SubContents = {
			{
				Class = "TypeImage",
				Image = Media_ScrollArrow,
				Scale = scale,
				EffectMatrix = effectMatrix
			}
		}
	}
end

function BuildButtonPrevious(callbackName, id, scale)
	return BuildButtonArrow(callbackName, id or "ButtonPrevious", scale or 0.7, nil)
end

function BuildButtonNext(callbackName, id, scale)
	return BuildButtonArrow(callbackName, id or "ButtonNext", scale or 0.7, MatrixArrowDown)
end

function BuildButtonArrowLeft(callbackName, id, scale)
	return BuildButtonArrow(callbackName, id or "ButtonArrowLeft", scale or 0.7, MatrixArrowLeft)
end

function BuildButtonArrowRight(callbackName, id, scale)
	return BuildButtonArrow(callbackName, id or "ButtonArrowRight", scale or 0.7, MatrixArrowRight)
end

function BuildButtonFirst(callbackName, id)
	return {
		Class = "TypeGroup",
		Id = id or "ButtonFirst",
		Callback = {
			LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
			FunctionName = callbackName
		},
		SubContents = {
			{
				Class = "TypeImage",
				Scale = 0.7,
				Image = Media_ScrollArrow
			},
			{
				Class = "TypeGroup_V",
				SubContents = {
					{
						Class = "TypeImage",
						Scale = 0.7,
						Image = Media_ScrollArrow
					},
					{
						Class = "TypeGroup",
						Height = 22.4
					}
				}
			}
		}
	}
end

function BuildButtonLast(callbackName, id)
	return {
		Class = "TypeGroup",
		Id = id or "ButtonLast",
		Color = Vector4(0, 0, 0, 0),
		Callback = {
			LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
			FunctionName = callbackName
		},
		SubContents = {
			{
				Class = "TypeImage",
				Scale = 0.7,
				Image = Media_ScrollArrow,
				EffectMatrix = MatrixArrowDown
			},
			{
				Class = "TypeGroup_V",
				SubContents = {
					{
						Class = "TypeGroup",
						Height = 22.4
					},
					{
						Class = "TypeImage",
						Scale = 0.7,
						Image = Media_ScrollArrow,
						EffectMatrix = MatrixArrowDown
					}
				}
			}
		}
	}
end
