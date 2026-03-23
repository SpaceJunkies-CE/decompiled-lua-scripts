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

VignetteInfo = {
	Tuto = {
		Text = "MENU_TUTORIAL",
		Name = "Tuto",
		Desc = "MENU_TUTORIALALL_DESC",
		Color = Vector4(0.20392156862745098, 0.9294117647058824, 0.7725490196078432, 1)
	},
	Bootcamp = {
		Text = "MENU_BOOTCAMP",
		Name = "Bootcamp",
		Param = "Maps_Tutorials/Tuto_Part3",
		Desc = "MENU_TUTORIAL_DESC",
		Color = Vector4(0.20784313725490197, 0.48627450980392156, 0, 1)
	},
	PostureSitting = {
		Text = "MENU_POSTURESITTING",
		Name = "PostureSitting",
		Desc = "MENU_POSTURESITTING_DESC",
		Color = Vector4(0.7686274509803922, 0.4470588235294118, 0.26666666666666666, 1.5),
		SaveKeysValues = {
			{
				Value = "Sitting",
				Key = "Posture"
			}
		}
	},
	PostureStanding = {
		Text = "MENU_POSTURESTANDING",
		Name = "PostureStanding",
		Desc = "MENU_POSTURESTANDING_DESC",
		Color = Vector4(0.7686274509803922, 0.4470588235294118, 0.26666666666666666, 1.5),
		SaveKeysValues = {
			{
				Value = "Standing",
				Key = "Posture"
			}
		}
	},
	SittingTracking180 = {
		Text = "MENU_TRACKING180",
		Name = "SittingTracking180",
		Desc = "MENU_TRACKING180_DESC",
		Color = Vector4(0.7686274509803922, 0.4470588235294118, 0.26666666666666666, 1.5),
		SaveKeysValues = {
			{
				Value = "180",
				Key = "Tracking"
			},
			{
				Value = false,
				Key = "RoomScale"
			},
			{
				Value = true,
				Key = "NorthHelper"
			}
		}
	},
	SittingTracking360 = {
		Text = "MENU_TRACKING360",
		Name = "SittingTracking360",
		Desc = "MENU_TRACKING360_DESC",
		Color = Vector4(0.7686274509803922, 0.4470588235294118, 0.26666666666666666, 1.5),
		SaveKeysValues = {
			{
				Value = "360",
				Key = "Tracking"
			},
			{
				Value = true,
				Key = "RoomScale"
			},
			{
				Value = false,
				Key = "NorthHelper"
			}
		}
	},
	StandingTracking180 = {
		Text = "MENU_TRACKING180",
		Name = "StandingTracking180",
		Desc = "MENU_TRACKING180_DESC",
		Color = Vector4(0.7686274509803922, 0.4470588235294118, 0.26666666666666666, 1.5),
		SaveKeysValues = {
			{
				Value = "180",
				Key = "Tracking"
			},
			{
				Value = false,
				Key = "RoomScale"
			},
			{
				Value = true,
				Key = "NorthHelper"
			}
		}
	},
	StandingTracking360 = {
		Text = "MENU_TRACKING360",
		Name = "StandingTracking360",
		Desc = "MENU_TRACKING360_DESC",
		Color = Vector4(0.7686274509803922, 0.4470588235294118, 0.26666666666666666, 1.5),
		SaveKeysValues = {
			{
				Value = "360",
				Key = "Tracking"
			},
			{
				Value = true,
				Key = "RoomScale"
			},
			{
				Value = false,
				Key = "NorthHelper"
			}
		}
	},
	LeadingHandLeft = {
		Text = "MENU_LEADINGHANDLEFT",
		Name = "LeadingHandLeft",
		Desc = "MENU_LEADINGHANDLEFT_DESC",
		Color = Vector4(0.7686274509803922, 0.4470588235294118, 0.26666666666666666, 1.5),
		SaveKeysValues = {
			{
				Value = true,
				Key = "LeftHanded"
			}
		}
	},
	LeadingHandRight = {
		Text = "MENU_LEADINGHANDRIGHT",
		Name = "LeadingHandRight",
		Desc = "MENU_LEADINGHANDRIGHT_DESC",
		Color = Vector4(0.7686274509803922, 0.4470588235294118, 0.26666666666666666, 1.5),
		SaveKeysValues = {
			{
				Value = false,
				Key = "LeftHanded"
			}
		}
	}
}

function BuildVignette(vig)
	return {
		Enabled = true,
		TextScale = 1,
		Class = "TypeVignette",
		PlaySoundOnHover = "Play_UI_Menu_Button",
		DescScale = 0.5,
		Id = "Vignette" .. vig.Name,
		Color = vig.Color,
		BorderColor = vig.Color,
		Text = _EngineFuncs[28](LOC(vig.Text)),
		Desc = LOC(vig.Desc),
		CharMargin = Vector4(0, -5, 0, 10),
		Image = vig.Image,
		Icon = vig.Icon,
		Callback = {
			FunctionName = "DBTuto_OnButtonStartTuto",
			LuaIndex = _CScript.S03770792633994897650922102349857039842514(),
			Param = vig.Param
		}
	}
end

function DBTuto_Preload()
	LUA_ManGame = MEDIA_Preload(".\\LUA\\AI\\MAN_GAME.LUA")
	VignetteInfo.Tuto.Image = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/Tuto.png")
	VignetteInfo.Bootcamp.Image = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/bootcamp.png")
end

local GetBootcampScoreAsked = false

function DBTuto_CreateLayout(params)
	local id = params and params.Id or DBTuto_Layout and DBTuto_Layout.Id or "DlgTutorial"
	local prio = params and params.Priority or DBTuto_Layout and DBTuto_Layout.Priority or 13
	DBTuto_Layout = {
		RoundBorderRadius = 35,
		Update = "DBTuto_Update",
		PlaySoundOnHover = "Play_UI_Menu_Button",
		Class = "TypeGroup_V",
		SelectedId = "ButtonExit",
		Id = id,
		Priority = prio,
		MatrixOffset = _FFILocalFuncs[147](Vector4(1, 1, 1, 1)),
		ExtendBorder = Vector4(20, 20, 0, 0) * 2,
		SubContents = {
			BuildLabelImageAndText(Media_BackTitle, LOC("MENU_TUTORIAL"), 1.4, {
				TextOffset = Vector4(0, 7, 0, 0)
			}),
			BuildSeparator(10, 70),
			DBTuto_BuildContent(),
			BuildSeparator(10, 200),
			BuildButtonChevrons("ButtonExit", LOC("MENU_BACK"), "DBTuto_Exit")
		}
	}
end

function DBTuto_Create(params)
	DBTuto_Callbacks = params.Callbacks

	DBTuto_CreateLayout(params)

	return DBTuto_Layout
end

function DBTuto_Destroy()
	DBTuto_Layout = nil
end

function DBTuto_Update(db)
	DBTuto_UpdateContent()

	return DBTuto_Layout
end

DBTuto_Callbacks = {}

function DBTuto_Exit()
	if DBTuto_Callbacks and DBTuto_Callbacks.LuaIndex and DBTuto_Callbacks.OnClosed then
		_EngineFuncs[356](DBTuto_Callbacks.LuaIndex, DBTuto_Callbacks.OnClosed, {
			DialogResult = "OK",
			Id = DBTuto_Layout.Id,
			Callbacks = DBTuto_Callbacks.ChainedCallbacks
		})
	end
end

function DBTuto_BuildContent()
	GetBootcampScoreAsked = false
	DBTuto_Layout.VignetteTuto = BuildVignette(VignetteInfo.Tuto)
	DBTuto_Layout.VignetteBoot = BuildVignette(VignetteInfo.Bootcamp)

	return {
		Class = "TypeGroup_H",
		DrawHoveredAfter = true,
		SubContents = {
			DBTuto_Layout.VignetteTuto,
			DBTuto_Layout.VignetteBoot
		}
	}
end

function DBTuto_UpdateContent()
	if not GetBootcampScoreAsked and _CScript.S0698069154485937693892070234985703() then
		_EngineFuncs[115](DBTuto_OnGetBootcampScore)

		GetBootcampScoreAsked = true
	end

	if DBTuto_RefreshBootCampScore then
		DBTuto_RefreshBootCampScore = nil

		if DBTuto_BootCamScore == nil then
			DBTuto_Layout.VignetteBoot.Text = nil
		else
			DBTuto_Layout.VignetteBoot.UpText = LOC("GAME_BestScore") .. ": " .. LOCfloat(tostring(DBTuto_BootCamScore))
		end

		return false
	end
end

function DBTuto_OnGetBootcampScore(error, value)
	if not error then
		DBTuto_BootCamScore = value.score
	else
		DBTuto_BootCamScore = nil
	end

	DBTuto_RefreshBootCampScore = true
end

function DBTuto_OnButtonStartTuto(map)
	if map == nil then
		_EngineFuncs[356](LUA_ManGame, "OnStartTuto")
	else
		local params = {
			MessageId = "LOADING_SCREEN",
			ShowWaitIcon = true,
			ShowProgressBar = false,
			Id = "Loading",
			ImageScale = 1.5,
			LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		}

		MDB_PushWait(params)
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Bootcamp")
		_EngineFuncs[356](LUA_ManGame, "RestartToMap", map)
	end
end

function DBGenVig_Preload()
	VignetteInfo.PostureSitting.Image = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/RoomScale_SIT.png")
	VignetteInfo.PostureStanding.Image = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/RoomScale_StandUp.png")
	VignetteInfo.SittingTracking180.Image = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/RoomScale_SIT180.png")
	VignetteInfo.SittingTracking360.Image = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/RoomScale_SIT360.png")
	VignetteInfo.StandingTracking180.Image = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/RoomScale_StandUp180.png")
	VignetteInfo.StandingTracking360.Image = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/RoomScale_StandUp360.png")
	VignetteInfo.LeadingHandLeft.Image = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/roomScaleIconsRIGHTHAND.png")
	VignetteInfo.LeadingHandRight.Image = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/roomScaleIconsLEFTHAND.png")
end

function DBGenVig_CreateLayout(params)
	local id = params and params.Id or DBGenVig_Layout and DBGenVig_Layout.Id or "DBGenVig"
	local prio = params and params.Priority or DBGenVig_Layout and DBGenVig_Layout.Priority or 13

	if not params.Vignettes then
		return
	end

	local vignettes = {}

	for _, name in ipairs(params.Vignettes) do
		local vig = VignetteInfo[name]

		if vig then
			table.insert(vignettes, vig)
		end
	end

	if #vignettes == 0 then
		return
	end

	local sc = {}

	if params.Title then
		table.insert(sc, BuildLabelImageAndText(Media_BackTitle, LOC(params.Title), 1.4, {
			TextOffset = Vector4(0, 7, 0, 0)
		}))
		table.insert(sc, BuildSeparator(10, 70))
	end

	table.insert(sc, DBGenVig_BuildContent(vignettes))

	local selectedId = "vignette" .. vignettes[1].Name

	if params.SelectedId ~= nil then
		selectedId = "Vignette" .. params.SelectedId
	end

	DBGenVig_Layout = {
		RoundBorderRadius = 35,
		PlaySoundOnHover = "Play_UI_Menu_Button",
		Class = "TypeGroup_V",
		Id = id,
		Priority = prio,
		MatrixOffset = _FFILocalFuncs[147](Vector4(1, 1, 1, 1)),
		ExtendBorder = Vector4(20, 20, 0, 0) * 2,
		SubContents = sc,
		SelectedId = selectedId
	}
end

function DBGenVig_Create(params)
	DBGenVig_Params = params

	DBGenVig_CreateLayout(params)

	return DBGenVig_Layout
end

function DBGenVig_Destroy()
	DBGenVig_Params = nil
	DBGenVig_Layout = nil
end

function DBGenVig_OnVignetteClick(param)
	if param.SaveKeysValues then
		for _, pair in ipairs(param.SaveKeysValues) do
			_EngineFuncs[359](LUA_ManSave, "SAVE_LocalSet", pair.Key, pair.Value)
			_EngineFuncs[359](LUA_ManSave, "SAVE_Set", pair.Key, pair.Value)
		end
	end

	_EngineFuncs[356](DBGenVig_Params.LuaIndex, DBGenVig_Params.OnClosed)
end

function DBGenVig_BuildContent(vignettes)
	local sc = {}

	for i, vig in ipairs(vignettes) do
		local elem = BuildVignette(vig)
		elem.Callback.FunctionName = "DBGenVig_OnVignetteClick"
		elem.Callback.Param = vig

		table.insert(sc, elem)
	end

	return {
		Class = "TypeGroup_H",
		DrawHoveredAfter = true,
		SubContents = sc
	}
end

function DBHeight_Preload()
	DBHeight_Image = MEDIA_Preload("./DATA/Assets/UI/MENUS/Images Menu/Height.psd")
end

function DBHeight_CreateLayout(params)
	local id = params and params.Id or DBHeight_Layout and DBHeight_Layout.Id or "DBGenVig"
	local prio = params and params.Priority or DBHeight_Layout and DBHeight_Layout.Priority or 13
	local sc = {}

	if params.Title then
		table.insert(sc, BuildLabelImageAndText(Media_BackTitle, LOC(params.Title), 1.4, {
			TextOffset = Vector4(0, 7, 0, 0)
		}))
		table.insert(sc, BuildSeparator(10, 70))
	end

	local slider = {
		CheckAlwaysStaticScroll = true,
		Height = 380,
		Class = "TypeSlider",
		Width = 40,
		Min = 135,
		NavLeftId = "ButtonOk",
		Id = "HeightSlider",
		Orientation = "vertical",
		NavRightId = "ButtonOk",
		Max = 240,
		ExtendBorder = Vector4(0, 0, 0, 0),
		Color = Vector4(0.5, 0.5, 0.5, 1),
		Callback = {
			FunctionName = "DBHeight_SliderSetValue"
		},
		Value = DBHeight_Params.Height
	}
	local text = {
		HAlign = "right",
		Class = "TypeText",
		VAlign = "top",
		Text = LOCheight(DBHeight_Params.Height / 100),
		ExtendBorder = Vector4(20, 10, 20, 20)
	}
	local image = {
		Class = "TypeImage",
		VAlign = "bottom",
		Image = DBHeight_Image,
		Size = DBHeight_ImageSize
	}
	local group = {
		Class = "TypeGroup_V",
		SubContents = {
			{
				Class = "TypeGroup_H",
				Color = Vector4(0.2, 0.1, 0, 1),
				SubContents = {
					BuildSeparator(20, 420),
					slider,
					{
						Class = "TypeGroup",
						Width = 400,
						Height = 400,
						SubContents = {
							{
								Height = 380,
								Class = "TypeGroup",
								Width = 380,
								Color = Vector4(0.2, 0.2, 0.086, 1),
								BorderColor = Vector4(0.2, 0.2, 0.086, 1),
								SubContents = {
									image,
									text
								}
							}
						}
					}
				}
			},
			{
				Scale = 0.7,
				Class = "TypeText",
				ExtendBorder = Vector4(20, 20, 20, 20),
				Text = LOC("MENU_HEIGHT_HELPER")
			}
		}
	}

	table.insert(sc, group)
	table.insert(sc, BuildSeparator(10, 70))
	table.insert(sc, BuildButtonChevrons("ButtonOk", LOC("MENUSPEC_OK"), "DBHeight_OnOk", nil, {
		Scale = 2
	}))

	DBHeight_Layout = {
		RoundBorderRadius = 35,
		PlaySoundOnHover = "Play_UI_Menu_Button",
		Class = "TypeGroup_V",
		Update = "DBHeight_Update",
		SelectedId = "ButtonOk",
		Id = id,
		Priority = prio,
		MatrixOffset = _FFILocalFuncs[147](Vector4(1, 1, 1, 1)),
		ExtendBorder = Vector4(20, 20, 0, 0) * 2,
		SubContents = sc,
		HeightSlider = slider,
		HeightText = text,
		HeightImage = image
	}
end

function DBHeight_ImageSize()
	local sizemin = 150
	local sizemax = 300
	local f = (DBHeight_Params.Height - 135) / 105
	local size = sizemin + f * (sizemax - sizemin)

	return Vector2(size, size)
end

function DBHeight_SliderSetValue(userParam, params)
	if params.TriggerDirection then
		if params.TriggerDirection == 0 then
			DBHeight_OnOk()
		else
			DBHeight_Params.Height = math.min(math.max(135, DBHeight_Params.Height - params.TriggerDirection), 240)
		end
	elseif params.Value then
		DBHeight_Params.Height = math.floor(params.Value)
	end
end

function DBHeight_OnOk()
	_EngineFuncs[356](LUA_ManSave, "SAVE_Set", "PlayerHeight", DBHeight_Params.Height)
	_EngineFuncs[353](LUA_WorldAI, 13, DBHeight_Params.Height)

	local player = _EngineFuncs[352](LUA_WorldAI, 44)

	if player then
		_EngineFuncs[356](player, "SetPlayerHeight", DBHeight_Params.Height)
	end

	_EngineFuncs[356](DBHeight_Params.LuaIndex, DBHeight_Params.OnClosed)
end

function DBHeight_Create(params)
	DBHeight_Params = params
	DBHeight_Params.Height = DBHeight_Params.Height or 180

	DBHeight_CreateLayout(params)

	return DBHeight_Layout
end

function DBHeight_Destroy()
	DBHeight_Params = nil
	DBHeight_Layout = nil
end

function DBHeight_Update(db)
	DBHeight_Layout.HeightSlider.Value = DBHeight_Params.Height
	local h1 = LOCheight(DBHeight_Params.Height / 100)
	local h2 = LOCalternativeHeight(DBHeight_Params.Height / 100)
	DBHeight_Layout.HeightText.Text = h1 and h2 and h1 .. " / " .. h2 or h1
	DBHeight_Layout.HeightImage.Size = DBHeight_ImageSize()

	return DBHeight_Layout
end

function DBHeight_OnVignetteClick(param)
	if param.SaveKeysValues then
		for _, pair in ipairs(param.SaveKeysValues) do
			_EngineFuncs[359](LUA_ManSave, "SAVE_LocalSet", pair.Key, pair.Value)
			_EngineFuncs[359](LUA_ManSave, "SAVE_Set", pair.Key, pair.Value)
		end
	end

	_EngineFuncs[356](DBHeight_Params.LuaIndex, DBHeight_Params.OnClosed)
end
