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

CommonUITransparency = false
CommonUITransparencyGamma = 1.5
CommonPreUITransparency = true
local targetArrowSize = 40
local targetArrowOffset = 65
local targetWidgetData = {
	WIDGET_HEADER,
	Label = "Target",
	WidgetType = "Base",
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Background",
			ImageWidth = 140,
			TextureName = "./DATA/Assets/UI/Circle.png",
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			Border = 0.01,
			WidgetType = "Gauge",
			Ratio = 0,
			Label = "Gauge",
			ImageWidth = 150,
			IsCircle = true,
			Thickness = 0.07,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency,
			BackgroundColor = Vector4(0.1, 0.1, 0.1, 1),
			BorderColor = Vector4()
		},
		{
			WIDGET_HEADER,
			Text = "LOBBY_Choose",
			WidgetType = "Text",
			Label = "Text",
			FontSize = 130,
			IsLocalized = true,
			Color = Vector4(1, 0.5, 0, 1),
			LocalPosition = Vector4(0, 0, 0),
			BoxSize = Vector2(110, 60),
			Alignment = TEXT_ALIGN_CENTER,
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "ArrowLeft",
			TextureName = "./DATA/Assets/UI/ArrowTarget.png",
			LocalPosition = Vector4(-targetArrowOffset - 10, 0, 0),
			ImageWidth = targetArrowSize,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "ArrowRight",
			TextureName = "./DATA/Assets/UI/ArrowTarget.png",
			LocalPosition = Vector4(targetArrowOffset + 10, 0, 0),
			LocalAngle = Vector4(0, 0, math.pi),
			ImageWidth = targetArrowSize,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "ArrowUp",
			TextureName = "./DATA/Assets/UI/ArrowTarget.png",
			LocalPosition = Vector4(0, targetArrowOffset, 0),
			LocalAngle = Vector4(0, 0, -math.pi * 0.5),
			ImageWidth = targetArrowSize,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "ArrowDown",
			TextureName = "./DATA/Assets/UI/ArrowTarget.png",
			LocalPosition = Vector4(0, -targetArrowOffset, 0),
			LocalAngle = Vector4(0, 0, math.pi * 0.5),
			ImageWidth = targetArrowSize,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		}
	},
	TweensData = {}
}
local targetLoopTweenTranslate = 10
local targetLoopTweenTime = 1
targetWidgetData.TweensData.Loop = {
	Loop = true,
	Type = "Multiple",
	Tweens = {
		{
			Element = "ArrowUp",
			Time = targetLoopTweenTime,
			Keys = {
				Translate = {
					Vector4(),
					Vector4(),
					{
						"EaseSinusoid",
						Vector4(0, targetLoopTweenTranslate)
					}
				}
			}
		},
		{
			Element = "ArrowDown",
			Time = targetLoopTweenTime,
			Keys = {
				Translate = {
					Vector4(),
					Vector4(),
					{
						"EaseSinusoid",
						Vector4(0, -targetLoopTweenTranslate)
					}
				}
			}
		},
		{
			Element = "ArrowLeft",
			Time = targetLoopTweenTime,
			Keys = {
				Translate = {
					Vector4(),
					Vector4(),
					{
						"EaseSinusoid",
						Vector4(-targetLoopTweenTranslate)
					}
				}
			}
		},
		{
			Element = "ArrowRight",
			Time = targetLoopTweenTime,
			Keys = {
				Translate = {
					Vector4(),
					Vector4(),
					{
						"EaseSinusoid",
						Vector4(targetLoopTweenTranslate)
					}
				}
			}
		}
	}
}
local team2PlayerSlotWidth = 280
local team2PlayerSlotHeight = 515
local team2PlayersPanelWidth = 2 * team2PlayerSlotWidth + 40
local team2PlayersPanelHeight = 700
local team2PlayersPanelHalfWidth = team2PlayersPanelWidth * 0.5
local team2PlayersPanelHalfHeight = team2PlayersPanelHeight * 0.5
local bracket2PlayersImageWidth = 160
local brackets2PlayersWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Brakets",
	IsVisible = false,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "TopLeft",
			TextureName = "./DATA/Assets/UI/BracketCorner.png",
			LocalPosition = Vector4(-team2PlayersPanelHalfWidth, team2PlayersPanelHalfHeight, 0),
			ImageWidth = bracket2PlayersImageWidth,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "BottomRight",
			TextureName = "./DATA/Assets/UI/BracketCorner.png",
			LocalPosition = Vector4(team2PlayersPanelHalfWidth, -team2PlayersPanelHalfHeight, 0),
			LocalAngle = Vector4(0, 0, math.pi),
			ImageWidth = bracket2PlayersImageWidth,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "TopRight",
			TextureName = "./DATA/Assets/UI/BracketCorner.png",
			LocalPosition = Vector4(team2PlayersPanelHalfWidth, team2PlayersPanelHalfHeight, 0),
			LocalAngle = Vector4(0, 0, -math.pi * 0.5),
			ImageWidth = bracket2PlayersImageWidth,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "BottomLeft",
			TextureName = "./DATA/Assets/UI/BracketCorner.png",
			LocalPosition = Vector4(-team2PlayersPanelHalfWidth, -team2PlayersPanelHalfHeight, 0),
			LocalAngle = Vector4(0, 0, math.pi * 0.5),
			ImageWidth = bracket2PlayersImageWidth,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		}
	},
	TweensData = {}
}
Team2Players1WidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Team1",
	LocalPosition = Vector4(-(team2PlayersPanelHalfWidth + 10), 0, 0),
	LocalAngle = Vector4(0, 0),
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			UITransparencyAlpha = 0.5,
			WidgetType = "Image",
			Label = "Background",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			LocalPosition = Vector4(0, 0, 0),
			ImageWidth = team2PlayersPanelWidth,
			ImageHeight = team2PlayersPanelHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Highlight",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			IsVisible = false,
			LocalPosition = Vector4(0, 0, 0),
			Color = Vector4(),
			ImageWidth = team2PlayersPanelWidth,
			ImageHeight = team2PlayersPanelHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		brackets2PlayersWidgetData,
		{
			WIDGET_HEADER,
			Text = "LOBBY_Team",
			WidgetType = "Text",
			Label = "TeamName",
			FontSize = 200,
			Alignment = 1,
			IsLocalized = true,
			Color = Vector4(1, 1, 1, 1),
			LocalPosition = Vector4(team2PlayersPanelHalfWidth - 25, 260, 0),
			BoxSize = Vector2(400, 200),
			AnchorRelativePositionFromBoxSize = Vector2(1, 0),
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			FontSize = 150,
			WidgetType = "Text",
			Label = "PlayersState",
			Alignment = 1,
			IsLocalized = true,
			Color = Vector4(1, 0.5, 0, 1),
			LocalPosition = Vector4(team2PlayersPanelHalfWidth - 25, 200, 0),
			BoxSize = Vector2(400, 200),
			AnchorRelativePositionFromBoxSize = Vector2(1, 0),
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Slot1",
			TextureName = "./DATA/Assets/UI/MENUS/TeamSlotBackground.png",
			LocalPosition = Vector4(-team2PlayerSlotWidth * 0.5, -75, 0),
			ImageWidth = team2PlayerSlotWidth,
			ImageHeight = team2PlayerSlotHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Slot2",
			TextureName = "./DATA/Assets/UI/MENUS/TeamSlotBackground.png",
			LocalPosition = Vector4(team2PlayerSlotWidth * 0.5, -75, 0),
			ImageWidth = team2PlayerSlotWidth,
			ImageHeight = team2PlayerSlotHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "Target",
			LocalPosition = Vector4(-team2PlayersPanelHalfWidth + 125, 270, 50),
			SubWidgets = {
				targetWidgetData
			}
		}
	}
}
Team2Players2WidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Team2",
	LocalPosition = Vector4(team2PlayersPanelHalfWidth + 10, 0, 0),
	LocalAngle = Vector4(0, 0),
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			UITransparencyAlpha = 0.5,
			WidgetType = "Image",
			Label = "Background",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			LocalPosition = Vector4(0, 0, 0),
			ImageWidth = team2PlayersPanelWidth,
			ImageHeight = team2PlayersPanelHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Highlight",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			IsVisible = false,
			LocalPosition = Vector4(0, 0, 0),
			Color = Vector4(),
			ImageWidth = team2PlayersPanelWidth,
			ImageHeight = team2PlayersPanelHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		brackets2PlayersWidgetData,
		{
			WIDGET_HEADER,
			Text = "LOBBY_Team",
			WidgetType = "Text",
			Label = "TeamName",
			FontSize = 200,
			Alignment = 0,
			IsLocalized = true,
			Color = Vector4(1, 1, 1, 1),
			LocalPosition = Vector4(-team2PlayersPanelHalfWidth + 25, 260, 0),
			BoxSize = Vector2(400, 200),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			FontSize = 150,
			WidgetType = "Text",
			Label = "PlayersState",
			Alignment = 0,
			IsLocalized = true,
			Color = Vector4(1, 0.5, 0, 1),
			LocalPosition = Vector4(-team2PlayersPanelHalfWidth + 25, 200, 0),
			BoxSize = Vector2(400, 200),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Slot1",
			TextureName = "./DATA/Assets/UI/MENUS/TeamSlotBackground.png",
			LocalPosition = Vector4(-team2PlayerSlotWidth * 0.5, -75, 0),
			ImageWidth = team2PlayerSlotWidth,
			ImageHeight = team2PlayerSlotHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Slot2",
			TextureName = "./DATA/Assets/UI/MENUS/TeamSlotBackground.png",
			LocalPosition = Vector4(team2PlayerSlotWidth * 0.5, -75, 0),
			ImageWidth = team2PlayerSlotWidth,
			ImageHeight = team2PlayerSlotHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "Target",
			LocalPosition = Vector4(team2PlayersPanelHalfWidth - 125, 270, 50),
			SubWidgets = {
				targetWidgetData
			}
		}
	}
}
Teams2PlayersWidgetData = {
	WIDGET_HEADER,
	Label = "Teams",
	WidgetType = "Base",
	SubWidgets = {
		Team2Players1WidgetData,
		Team2Players2WidgetData
	}
}
local team3PlayerSlotWidth = 280
local team3PlayerSlotHeight = 515
local team3PlayersPanelWidth = 3 * team3PlayerSlotWidth + 40
local team3PlayersPanelHeight = 700
local team3PlayersPanelHalfWidth = team3PlayersPanelWidth * 0.5
local team3PlayersPanelHalfHeight = team3PlayersPanelHeight * 0.5
local bracket3PlayersImageWidth = 160
local brackets3PlayersWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Brakets",
	IsVisible = false,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "TopLeft",
			TextureName = "./DATA/Assets/UI/BracketCorner.png",
			LocalPosition = Vector4(-team3PlayersPanelHalfWidth, team3PlayersPanelHalfHeight, 0),
			ImageWidth = bracket3PlayersImageWidth,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "BottomRight",
			TextureName = "./DATA/Assets/UI/BracketCorner.png",
			LocalPosition = Vector4(team3PlayersPanelHalfWidth, -team3PlayersPanelHalfHeight, 0),
			LocalAngle = Vector4(0, 0, math.pi),
			ImageWidth = bracket3PlayersImageWidth,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "TopRight",
			TextureName = "./DATA/Assets/UI/BracketCorner.png",
			LocalPosition = Vector4(team3PlayersPanelHalfWidth, team3PlayersPanelHalfHeight, 0),
			LocalAngle = Vector4(0, 0, -math.pi * 0.5),
			ImageWidth = bracket3PlayersImageWidth,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "BottomLeft",
			TextureName = "./DATA/Assets/UI/BracketCorner.png",
			LocalPosition = Vector4(-team3PlayersPanelHalfWidth, -team3PlayersPanelHalfHeight, 0),
			LocalAngle = Vector4(0, 0, math.pi * 0.5),
			ImageWidth = bracket3PlayersImageWidth,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		}
	},
	TweensData = {}
}
Team3Players1WidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Team1",
	LocalPosition = Vector4(-(team3PlayersPanelHalfWidth + 10), 0, 0),
	LocalAngle = Vector4(0, 0),
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			UITransparencyAlpha = 0.5,
			WidgetType = "Image",
			Label = "Background",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			LocalPosition = Vector4(0, 0, 0),
			ImageWidth = team3PlayersPanelWidth,
			ImageHeight = team3PlayersPanelHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Highlight",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			IsVisible = false,
			LocalPosition = Vector4(0, 0, 0),
			Color = Vector4(),
			ImageWidth = team3PlayersPanelWidth,
			ImageHeight = team3PlayersPanelHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		brackets3PlayersWidgetData,
		{
			WIDGET_HEADER,
			Text = "LOBBY_Team",
			WidgetType = "Text",
			Label = "TeamName",
			FontSize = 200,
			Alignment = 1,
			IsLocalized = true,
			Color = Vector4(1, 1, 1, 1),
			LocalPosition = Vector4(team3PlayersPanelHalfWidth - 25, 260, 0),
			BoxSize = Vector2(400, 200),
			AnchorRelativePositionFromBoxSize = Vector2(1, 0),
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			FontSize = 150,
			WidgetType = "Text",
			Label = "PlayersState",
			Alignment = 1,
			IsLocalized = true,
			Color = Vector4(1, 0.5, 0, 1),
			LocalPosition = Vector4(team3PlayersPanelHalfWidth - 25, 200, 0),
			BoxSize = Vector2(400, 200),
			AnchorRelativePositionFromBoxSize = Vector2(1, 0),
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Slot1",
			TextureName = "./DATA/Assets/UI/MENUS/TeamSlotBackground.png",
			ImageHeight = 515,
			LocalPosition = Vector4(-team3PlayerSlotWidth, -75, 0),
			ImageWidth = team3PlayerSlotWidth,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Slot2",
			TextureName = "./DATA/Assets/UI/MENUS/TeamSlotBackground.png",
			ImageHeight = 515,
			LocalPosition = Vector4(0, -75, 0),
			ImageWidth = team3PlayerSlotWidth,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Slot3",
			TextureName = "./DATA/Assets/UI/MENUS/TeamSlotBackground.png",
			ImageHeight = 515,
			LocalPosition = Vector4(team3PlayerSlotWidth, -75, 0),
			ImageWidth = team3PlayerSlotWidth,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "Target",
			LocalPosition = Vector4(-team3PlayersPanelHalfWidth + 125, 270, 50),
			SubWidgets = {
				targetWidgetData
			}
		}
	}
}
Team3Players2WidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Team2",
	LocalPosition = Vector4(team3PlayersPanelHalfWidth + 10, 0, 0),
	LocalAngle = Vector4(0, 0),
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			UITransparencyAlpha = 0.5,
			WidgetType = "Image",
			Label = "Background",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			LocalPosition = Vector4(0, 0, 0),
			ImageWidth = team3PlayersPanelWidth,
			ImageHeight = team3PlayersPanelHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Highlight",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			IsVisible = false,
			LocalPosition = Vector4(0, 0, 0),
			Color = Vector4(),
			ImageWidth = team3PlayersPanelWidth,
			ImageHeight = team3PlayersPanelHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		brackets3PlayersWidgetData,
		{
			WIDGET_HEADER,
			Text = "LOBBY_Team",
			WidgetType = "Text",
			Label = "TeamName",
			FontSize = 200,
			Alignment = 0,
			IsLocalized = true,
			Color = Vector4(1, 1, 1, 1),
			LocalPosition = Vector4(-team3PlayersPanelHalfWidth + 25, 260, 0),
			BoxSize = Vector2(400, 200),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			FontSize = 150,
			WidgetType = "Text",
			Label = "PlayersState",
			Alignment = 0,
			IsLocalized = true,
			Color = Vector4(1, 0.5, 0, 1),
			LocalPosition = Vector4(-team3PlayersPanelHalfWidth + 25, 200, 0),
			BoxSize = Vector2(400, 200),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Slot1",
			TextureName = "./DATA/Assets/UI/MENUS/TeamSlotBackground.png",
			LocalPosition = Vector4(-team3PlayerSlotWidth, -75, 0),
			ImageWidth = team3PlayerSlotWidth,
			ImageHeight = team3PlayerSlotHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Slot2",
			TextureName = "./DATA/Assets/UI/MENUS/TeamSlotBackground.png",
			LocalPosition = Vector4(0, -75, 0),
			ImageWidth = team3PlayerSlotWidth,
			ImageHeight = team3PlayerSlotHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Slot3",
			TextureName = "./DATA/Assets/UI/MENUS/TeamSlotBackground.png",
			LocalPosition = Vector4(team3PlayerSlotWidth, -75, 0),
			ImageWidth = team3PlayerSlotWidth,
			ImageHeight = team3PlayerSlotHeight,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			PreUITransparency = CommonPreUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "Target",
			LocalPosition = Vector4(team3PlayersPanelHalfWidth - 125, 270, 50),
			SubWidgets = {
				targetWidgetData
			}
		}
	}
}
Teams3PlayersWidgetData = {
	WIDGET_HEADER,
	Label = "Teams",
	WidgetType = "Base",
	SubWidgets = {
		Team3Players1WidgetData,
		Team3Players2WidgetData
	}
}
local hitTween = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.25,
			Element = "Target/Target",
			Keys = {
				Scale = {
					1,
					1,
					{
						"EaseOnePulse",
						0.5
					}
				}
			}
		},
		{
			Time = 0.15,
			Element = "Highlight",
			Keys = {
				Color = {
					Vector4(),
					Vector4(),
					{
						"EaseOnePulse",
						_FFILocalFuncs[203]() * 0.5
					}
				}
			},
			Tags = {
				Visible = true
			},
			TagsEnd = {
				Visible = false
			}
		}
	}
}
local stateChangedTween = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.25,
			Element = "PlayersState",
			Keys = {
				Scale = {
					3,
					1,
					{
						"EaseOutCubic"
					}
				},
				Alpha = {
					0,
					1,
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
local stateWarningTween = {
	Element = "PlayersState",
	Time = 1,
	Loop = true,
	Keys = {
		Alpha = {
			1,
			1,
			{
				"EaseSinusoid",
				0.75,
				0.5
			}
		}
	}
}
local teamSelectedTween = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.25,
			Element = "Brakets",
			Keys = {
				Scale = {
					1.25,
					1,
					{
						"EaseOutCubic"
					}
				},
				Alpha = {
					0,
					1,
					{
						"EaseOutCubic"
					}
				}
			},
			Tags = {
				Visible = true
			}
		}
	}
}
local teamUnselectedTween = {
	Type = "Multiple",
	Tweens = {
		{
			Element = "Brakets",
			Time = 0.1,
			Keys = {
				Scale = {
					1,
					1,
					{
						"EaseInCubic"
					}
				},
				Alpha = {
					1,
					0,
					{
						"EaseInCubic"
					}
				}
			},
			TagsEnd = {
				Visible = false
			}
		}
	}
}
Team2Players1WidgetData.TweensData.Hit = hitTween
Team2Players2WidgetData.TweensData.Hit = hitTween
Team2Players1WidgetData.TweensData.StateChanged = stateChangedTween
Team2Players2WidgetData.TweensData.StateChanged = stateChangedTween
Team2Players1WidgetData.TweensData.StateWarning = stateWarningTween
Team2Players2WidgetData.TweensData.StateWarning = stateWarningTween
Team2Players1WidgetData.TweensData.TeamSelected = teamSelectedTween
Team2Players2WidgetData.TweensData.TeamSelected = teamSelectedTween
Team2Players1WidgetData.TweensData.TeamUnselected = teamUnselectedTween
Team2Players2WidgetData.TweensData.TeamUnselected = teamUnselectedTween
Team3Players1WidgetData.TweensData.Hit = hitTween
Team3Players2WidgetData.TweensData.Hit = hitTween
Team3Players1WidgetData.TweensData.StateChanged = stateChangedTween
Team3Players2WidgetData.TweensData.StateChanged = stateChangedTween
Team3Players1WidgetData.TweensData.StateWarning = stateWarningTween
Team3Players2WidgetData.TweensData.StateWarning = stateWarningTween
Team3Players1WidgetData.TweensData.TeamSelected = teamSelectedTween
Team3Players2WidgetData.TweensData.TeamSelected = teamSelectedTween
Team3Players1WidgetData.TweensData.TeamUnselected = teamUnselectedTween
Team3Players2WidgetData.TweensData.TeamUnselected = teamUnselectedTween
PlayerPanelWidgetData = {
	WIDGET_HEADER,
	Label = "PlayerPlayer",
	WidgetType = "Base",
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			Label = "Content",
			WidgetType = "Base",
			SubWidgets = {
				{
					WIDGET_HEADER,
					ImageWidth = 280,
					WidgetType = "Image",
					Label = "Background",
					TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
					ImageHeight = 515,
					Color = Vector4(0, 0, 0, 1.25),
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma,
					PreUITransparency = CommonPreUITransparency
				},
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					Label = "Player",
					ImageWidth = 280,
					ImageHeight = 515,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma,
					PreUITransparency = CommonPreUITransparency
				},
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					Label = "Border",
					ImageWidth = 280,
					TextureName = "./DATA/Assets/UI/MENUS/PlayerPanelBorder.png",
					ImageHeight = 515,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma,
					PreUITransparency = CommonPreUITransparency
				}
			}
		}
	}
}
PlayerPanelWidgetData.TweensData.Opaque = {
	Time = 0.2,
	Element = "Content/Background",
	Keys = {
		Color = {
			Vector4(0, 0, 0, 1.25),
			Vector4(0, 0, 0, 2),
			{
				"EaseInOutCubic"
			}
		}
	}
}
PlayerPanelWidgetData.TweensData.Show = {
	Time = 0.2,
	Element = "Content",
	Keys = {
		Scale = {
			0,
			1,
			{
				"EaseOutCubic"
			}
		}
	}
}
PlayerPanelWidgetData.TweensData.ShowSlotting = {
	Time = 0.2,
	Element = "Content",
	Keys = {
		Scale = {
			0,
			1,
			{
				"EaseOutBack",
				3
			}
		}
	}
}
PlayerPanelWidgetData.TweensData.Hide = {
	Time = 0.2,
	Element = "Content",
	Keys = {
		Scale = {
			1,
			0,
			{
				"EaseInCubic"
			}
		}
	}
}
PlayerPanelWidgetData.TweensData.Ready = {
	Time = 0.75,
	Element = "Content",
	Keys = {
		Scale = {
			1,
			1,
			{
				"EaseOutElastic",
				1,
				0.3
			}
		}
	}
}
PlayerPanelWidgetData.TweensData.NotReady = {
	Time = 0.75,
	Element = "Content",
	Keys = {
		Scale = {
			1,
			1,
			{
				"EaseOutElastic",
				1,
				-0.3
			}
		}
	}
}
PlayerPanelWidgetData.TweensData.LockFromHidden = {
	Time = 0.2,
	Element = "Content",
	Keys = {
		Scale = {
			0,
			1,
			{
				"EaseOutBack",
				3
			}
		}
	}
}
PlayerPanelWidgetData.TweensData.LockFromTeamSelection = {
	Element = "Content",
	Type = "Sequence",
	Tweens = {
		{
			Time = 0.1
		},
		{
			Time = 0.2,
			Keys = {
				Scale = {
					1,
					1,
					{
						"EaseOutBack",
						3
					}
				}
			}
		}
	}
}
PlayersTeamsWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "PlayersTeams",
	LocalPosition = Vector4(0, 0, 100),
	LocalScale = Vector4(0.82, 0.82, 0.82),
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			Label = "Teams",
			WidgetType = "Base"
		},
		{
			WIDGET_HEADER,
			Label = "Players",
			WidgetType = "Base"
		}
	}
}
PlayersTeamsWidgetData.TweensData.Lock = {
	Time = 0.2,
	Element = "Players",
	Keys = {
		Scale = {
			1,
			1.05,
			{
				"EaseOutCubic"
			}
		}
	}
}
PlayersTeamsWidgetData.TweensData.TeamSelection = {
	Time = 0.2,
	Element = "Teams",
	Keys = {
		Alpha = {
			0,
			1,
			{
				"EaseInOutCubic"
			}
		}
	}
}
PlayersTeamsWidgetData.TweensData.ReadyOrNot = {
	Time = 0.2,
	Element = "Players",
	Keys = {
		Scale = {
			1,
			1.05,
			{
				"EaseInOutCubic"
			}
		}
	}
}
PlayersTeamsWidgetData.TweensData.More4Players = {
	Time = 0.2,
	Keys = {
		Scale = {
			1,
			0.85,
			{
				"EaseInOutCubic"
			}
		}
	}
}
RootWidgetData = {
	WIDGET_HEADER,
	Label = "Root",
	WidgetType = "Base"
}

return {
	RootWidgetData = RootWidgetData,
	PlayersTeamsWidgetData = PlayersTeamsWidgetData,
	PlayerPanelWidgetData = PlayerPanelWidgetData,
	Teams2PlayersWidgetData = Teams2PlayersWidgetData,
	Teams3PlayersWidgetData = Teams3PlayersWidgetData
}
