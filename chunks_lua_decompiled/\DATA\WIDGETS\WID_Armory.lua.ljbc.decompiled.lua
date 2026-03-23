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

local function TransformCylindricToCartesianCoord(angle, distance, height)
	return Vector4(math.sin(angle) * distance, height, -math.cos(angle) * distance)
end

EquipmentAnchorAngle = _FFILocalFuncs[130](_FFILocalFuncs[132](_FFILocalFuncs[139](Vector4(-math.pi * 0.5, 0, 0)), _FFILocalFuncs[139](Vector4(0, 0, -math.pi * 0.5))))
CommonSelfIllum = 0.01
CommonUITransparency = true
CommonUITransparencyGamma = 1.5
PlayerCardUITransparency = false
RingAnchorAngle = _FFILocalFuncs[130](_FFILocalFuncs[132](_FFILocalFuncs[139](Vector4(0, math.pi * 0.5)), _FFILocalFuncs[139](Vector4(0, 0, -math.pi * 0.5))))
HorizontalScrollBarRadius = 40
HorizontalScrollBarData = {
	WIDGET_HEADER,
	HandAnchorTemplateName = "Armory/ScrollBarAnchor",
	WidgetType = "ScrollBar",
	MainFbxNodesCount = 5,
	IsHorizontalAxis = true,
	IsTriggerZoneArc = true,
	TriggerZoneArcAngle = math.pi * 0.75,
	TriggerZoneArcRadius = HorizontalScrollBarRadius,
	TriggerZoneBottomTopFrontBack = Vector4(15, 29, 24, 5),
	LocalAngle = Vector4(0, 0, -math.pi * 0.5),
	LocalPosition = Vector4(0, -15, 0),
	MainFbxNodesSpacing = math.pi / 7,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Main",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/ScrollRingnode.fbx",
			AnchorAngle = RingAnchorAngle,
			BonesLocalPositionFactor = HorizontalScrollBarRadius / 40,
			LocalPosition = Vector4(0, 0, 0)
		},
		{
			WIDGET_HEADER,
			IsVisibleInMirror = false,
			WidgetType = "Fbx",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/RingHolder.fbx",
			Label = "Main",
			AnchorAngle = RingAnchorAngle,
			BonesLocalPositionFactor = HorizontalScrollBarRadius / 40,
			LocalPosition = Vector4(-15, 0, 0),
			UseShaderNames = {
				{
					Name = "Additive"
				}
			}
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Arrows",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/Arrows.fbx",
			IsVisibleInMirror = false,
			LocalPosition = Vector4(0, 0, 0),
			AnchorAngle = RingAnchorAngle
		}
	}
}
CharacterItemWidgetData = {
	WIDGET_HEADER,
	SlotWidgetLabel = "Slot",
	MainTemplatePointerOverScale = 0.2,
	WidgetType = "Item",
	IsLockedIfUsed = false,
	MainWidgetLabel = "Main",
	MainTemplatePointerOverTranslation = Vector4(0, 4, 10),
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Template",
			Label = "Main",
			TemplateName = "Armory/CharacterTablet",
			AnchorAngle = Vector4(-math.pi * 0.5),
			AnchorOffset = Vector4(0, -12, 4)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Slot",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/itemPlinth.fbx",
			AnchorAngle = Vector4(-math.pi * 0.5),
			LocalPosition = Vector4(0, -12)
		}
	}
}
CharacterMenuWidgetData = {
	WIDGET_HEADER,
	EllipseRadiusI = 60,
	MainItemRowOrColOffset = 3,
	ColCount = 5,
	EllipseRadiusK = 60,
	Label = "CharacterMenu",
	CanScrollLoop = true,
	RowCount = 1,
	ExtraRightColCount = 1.4,
	AreItemsOrientedByColAngle = true,
	ExtraLeftColCount = 1.4,
	TriggerZoneHysteresisTolerence = 1.05,
	WidgetType = "Menu",
	RowSpacing = 0,
	RowOffset = 0,
	IsHorizontalLayout = true,
	UseHorizontalPositionAsAngle = true,
	LocalPosition = Vector4(0, -25, -1),
	ItemsOffset = Vector4(0, 0, 0),
	ColSpacing = math.pi / 7,
	ItemTriggerZoneLeftBottomBack = Vector4(-10, -10, -20),
	ItemTriggerZoneRightTopFront = Vector4(10, 15, 28),
	ItemPatternsWidgetData = {
		Default = {
			WidgetData = CharacterItemWidgetData
		}
	},
	SubWidgets = {
		HorizontalScrollBarData
	}
}
EquipmentItemWidgetData = {
	WIDGET_HEADER,
	SlotWidgetLabel = "Slot",
	MainTemplatePointerOverScale = 0.2,
	WidgetType = "Item",
	MainWidgetLabel = "Main",
	MainTemplatePointerOverTranslation = Vector4(0, 4, 10),
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Template",
			Label = "Main",
			TemplateName = "Armory/EquipmentTablet",
			AnchorAngle = Vector4(-math.pi * 0.5),
			AnchorOffset = Vector4(0, -12)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Slot",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/itemPlinth.fbx",
			AnchorAngle = Vector4(-math.pi * 0.5),
			LocalPosition = Vector4(0, -12)
		}
	}
}
EquipmentMenuWidgetData = {
	WIDGET_HEADER,
	EllipseRadiusI = 60,
	MainItemRowOrColOffset = 3,
	ColCount = 5,
	EllipseRadiusK = 60,
	Label = "EquipmentMenu",
	CanScrollLoop = true,
	RowCount = 1,
	ExtraRightColCount = 1.4,
	AreItemsOrientedByColAngle = true,
	ExtraLeftColCount = 1.4,
	TriggerZoneHysteresisTolerence = 1.05,
	WidgetType = "Menu",
	RowSpacing = 0,
	RowOffset = 0,
	IsHorizontalLayout = true,
	UseHorizontalPositionAsAngle = true,
	LocalPosition = Vector4(0, -25, -1),
	ItemsOffset = Vector4(0, 0, 0),
	ColSpacing = math.pi / 7,
	ItemTriggerZoneLeftBottomBack = Vector4(-11, -10, -20),
	ItemTriggerZoneRightTopFront = Vector4(11, 15, 28),
	ItemPatternsWidgetData = {
		Default = {
			WidgetData = EquipmentItemWidgetData
		}
	},
	SubWidgets = {
		HorizontalScrollBarData
	}
}
ChallengeItemWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Item",
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			FontSize = 16,
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "Title",
			Alignment = 0,
			LocalPosition = Vector4(0, 1),
			BoxSize = Vector2(74, 10),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Gauge",
			Label = "Gauge",
			ImageWidth = 40,
			Thickness = 0.05,
			LocalPosition = Vector4(-17, -2, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 18,
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "Ratio",
			Alignment = 0,
			LocalPosition = Vector4(25, -4),
			BoxSize = Vector2(40, 10),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			ImageWidth = 5,
			Label = "Arrow",
			TextureName = ".\\DATA\\Assets\\GPE\\LobbyPod\\ArrowTriangle.png",
			LocalPosition = Vector4(19, -2, 0),
			Color = Vector4(1, 1, 1, 1) * 0.5,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 18,
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "RewardText",
			Alignment = 0,
			Color = Vector4(255, 127, 0, 255) / 255,
			LocalPosition = Vector4(43, -4),
			BoxSize = Vector2(40, 10),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			Text = "PROGRESSION_Completed",
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "Completed",
			IsLocalized = true,
			IsVisible = false,
			FontSize = 15,
			Color = Vector4(0, 1, 0, 1),
			LocalPosition = Vector4(-17, -1.5),
			BoxSize = Vector2(40, 10),
			Alignment = TEXT_ALIGN_CENTER,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	}
}
ChallengeItemWidgetData.TweensData.Completed = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.5,
			Element = "Completed",
			Tags = {
				Visible = true
			},
			Keys = {
				Scale = {
					0,
					1,
					{
						"EaseOutBack",
						5
					}
				}
			}
		},
		{
			Time = 0.5,
			Element = "Gauge",
			Keys = {
				Thickness = {
					0.05,
					0.11,
					{
						"EaseOutBack"
					}
				},
				Ratio = {
					1,
					1
				},
				MainColor = {
					Vector4(1, 1, 1, 1),
					Vector4(0.3, 0.3, 0.3, 1)
				}
			}
		}
	}
}
ChallengeMenuWidgetData = {
	WIDGET_HEADER,
	MainItemRowOrColOffset = 2,
	ColCount = 1,
	Label = "ChallengeMenu",
	CanScrollLoop = false,
	RowCount = 3,
	AreItemsOrientedByColAngle = false,
	ExtraRightColCount = 2,
	ExtraLeftColCount = 2,
	TriggerZoneHysteresisTolerence = 1.05,
	WidgetType = "Menu",
	ColSpacing = 0,
	RowSpacing = 15,
	RowOffset = 0,
	IsHorizontalLayout = false,
	UseHorizontalPositionAsAngle = false,
	LocalPosition = Vector4(0, 8, 0),
	LocalAngle = Vector4(0, -math.pi * 0.18),
	ItemsOffset = Vector4(0, -26, -150),
	ItemTriggerZoneLeftBottomBack = Vector4(-11, -10, -20),
	ItemTriggerZoneRightTopFront = Vector4(11, 15, 27),
	ItemPatternsWidgetData = {
		Default = {
			WidgetData = ChallengeItemWidgetData
		}
	},
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Background",
			ImageWidth = 80,
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			ImageHeight = 60,
			LocalPosition = Vector4(0, -25, -150),
			Color = Vector4(0.05, 0.06, 0.07, 0.3),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "ChallengeTitle",
			LocalPosition = Vector4(0, 0, -150),
			SubWidgets = {
				{
					WIDGET_HEADER,
					Text = "ARMORY_DailyChallenges",
					WidgetType = "Text",
					PixelsByCm = 6,
					Label = "Title",
					FontSize = 22,
					Alignment = 0,
					IsLocalized = true,
					LocalPosition = Vector4(0, -2),
					Color = Vector4(255, 127, 0, 255) / 255,
					BoxSize = Vector2(74, 10),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				}
			}
		}
	}
}
ProgressionMenuWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "ProgressionMenu",
	LocalPosition = Vector4(0, 8, 0),
	LocalAngle = Vector4(0, math.pi * 0.18),
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Background",
			ImageWidth = 80,
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			ImageHeight = 60,
			LocalPosition = Vector4(0, -25, -150),
			Color = Vector4(0.05, 0.06, 0.07, 0.3),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "ProgressionTitle",
			LocalPosition = Vector4(0, 0, -150),
			SubWidgets = {
				{
					WIDGET_HEADER,
					FontSize = 22,
					WidgetType = "Text",
					PixelsByCm = 6,
					Label = "Text",
					Alignment = 0,
					LocalPosition = Vector4(0, -2),
					Color = Vector4(78, 191, 171, 255) / 255,
					BoxSize = Vector2(74, 10),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				}
			}
		},
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "ProgressionContent",
			LocalPosition = Vector4(0, -17, -150),
			SubWidgets = {
				{
					WIDGET_HEADER,
					WidgetType = "Gauge",
					ChunkCount = 10,
					Label = "Gauge",
					ImageWidth = 60,
					Thickness = 0.05,
					LocalPosition = Vector4(-7, -6, 0),
					MainColor = Vector4(255, 127, 0, 255) / 255,
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					Label = "FullBar",
					TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
					IsVisible = false,
					ImageWidth = 62,
					ImageHeight = 14,
					LocalPosition = Vector4(-6, -6, 0),
					Color = Vector4(1, 1, 1, 0.75),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma,
					UseVRCameraCorrection = CommonUseVRCameraCorrection
				},
				{
					WIDGET_HEADER,
					Text = "PROGRESSION_Level",
					WidgetType = "Text",
					PixelsByCm = 6,
					Label = "LevelText",
					FontSize = 50,
					Alignment = 0,
					IsLocalized = true,
					LocalPosition = Vector4(0, -3),
					BoxSize = Vector2(74, 50),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					ImageWidth = 5,
					Label = "Arrow",
					TextureName = ".\\DATA\\Assets\\GPE\\LobbyPod\\ArrowTriangle.png",
					LocalPosition = Vector4(26, -6, 0),
					Color = Vector4(1, 1, 1, 1) * 0.5,
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					ImageWidth = 6,
					Label = "RewardIcon",
					TextureName = ".\\DATA\\Assets\\UI\\LootBoxIcon.png",
					LocalPosition = Vector4(32, -6, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma,
					SubWidgets = {
						{
							WIDGET_HEADER,
							FontSize = 18,
							WidgetType = "Text",
							PixelsByCm = 6,
							Label = "Quantity",
							LocalPosition = Vector4(5, 0),
							BoxSize = Vector2(50, 25),
							SelfIllum = CommonSelfIllum,
							UITransparency = CommonUITransparency,
							UITransparencyGamma = CommonUITransparencyGamma
						}
					}
				},
				{
					WIDGET_HEADER,
					FontSize = 18,
					WidgetType = "Text",
					PixelsByCm = 6,
					Label = "LevelPoints",
					Alignment = 1,
					LocalPosition = Vector4(23, -2.5),
					BoxSize = Vector2(74, 50),
					AnchorRelativePositionFromBoxSize = Vector2(1, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					FontSize = 50,
					WidgetType = "Text",
					PixelsByCm = 6,
					Label = "Number",
					IsVisible = false,
					LocalPosition = Vector4(0, 0),
					Color = Vector4(78, 191, 171, 255) / 255,
					BoxSize = Vector2(100, 50),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				}
			}
		},
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "LootBoxCount",
			LocalPosition = Vector4(0, -36, -150),
			SubWidgets = {
				{
					WIDGET_HEADER,
					Text = "0",
					WidgetType = "Text",
					PixelsByCm = 6,
					Label = "Text",
					FontSize = 28,
					Alignment = 0,
					LocalPosition = Vector4(0, -3),
					BoxSize = Vector2(55, 20),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					ImageWidth = 6,
					Label = "Icon",
					TextureName = ".\\DATA\\Assets\\UI\\LootBoxIcon.png",
					LocalPosition = Vector4(-32, 0, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				}
			}
		},
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "CoinsCount",
			LocalPosition = Vector4(0, -47, -150),
			SubWidgets = {
				{
					WIDGET_HEADER,
					Text = "0",
					WidgetType = "Text",
					PixelsByCm = 6,
					Label = "Text",
					FontSize = 28,
					Alignment = 0,
					LocalPosition = Vector4(0, -3),
					BoxSize = Vector2(55, 20),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					ImageWidth = 6,
					Label = "Icon",
					TextureName = ".\\DATA\\Assets\\UI\\Coin.png",
					LocalPosition = Vector4(-32, 0, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				}
			}
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "PlayerCard",
			ImageWidth = 80,
			ImageHeight = 20,
			LocalPosition = Vector4(0, -75, -150),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	}
}
ProgressionBarXPFillingTweenData = {
	Time = 10,
	Element = "ProgressionContent/Gauge",
	Keys = {
		Ratio = {
			0,
			1
		}
	}
}
ProgressionBarXPFullTweenData = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.25,
			Element = "ProgressionContent/FullBar",
			Tags = {
				Visible = true
			},
			TagsOut = {
				Visible = false
			},
			Keys = {
				ScaleAxis = {
					Vector4(1, 0, 1),
					Vector4(1, 0, 1),
					{
						"EaseOnePulse",
						Vector4(0, 1, 0),
						0.05
					}
				},
				Alpha = {
					0,
					0,
					{
						"EaseOnePulse",
						0.75,
						0.1
					}
				}
			}
		},
		{
			Time = 0.5,
			Element = "ProgressionContent/LevelText",
			Keys = {
				Translate = {
					Vector4(),
					Vector4(),
					{
						"EaseOnePulse",
						Vector4(0, 0, 50)
					}
				},
				SetColor = {
					Vector4(78, 191, 171, 255) / 255,
					Vector4(1, 1, 1, 1),
					{
						"EaseInExpo"
					}
				}
			}
		}
	}
}
ProgressionMenuWidgetData.TweensData.FillingXP = ProgressionBarXPFillingTweenData
ProgressionMenuWidgetData.TweensData.FullXP = ProgressionBarXPFullTweenData
HomePanelWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "HomeMenu",
	LocalPosition = Vector4(),
	LocalAngle = Vector4(),
	TweensData = {},
	SubWidgets = {
		ProgressionMenuWidgetData,
		ChallengeMenuWidgetData
	}
}
local tweenDurationScale = 1
local tweenDelay = 0.15 * tweenDurationScale
local tweenDuration = 0.4 * tweenDurationScale
local leftTweenKeys = {
	RotateTA = {
		Vector4(0, math.pi * 0.25),
		Vector4(),
		{
			"EaseOutBack"
		}
	}
}
local rightTweenKeys = {
	RotateTA = {
		Vector4(0, -math.pi * 0.25),
		Vector4(),
		{
			"EaseOutBack"
		}
	}
}
HomePanelWidgetData.TweensData.Showing = {
	Type = "Multiple",
	Tweens = {
		{
			Element = "ProgressionMenu",
			Type = "Simple",
			Time = tweenDuration,
			Keys = leftTweenKeys
		},
		{
			Element = "ChallengeMenu",
			Type = "Simple",
			Time = tweenDuration,
			Keys = rightTweenKeys
		}
	}
}
CardBackgroundScrollBarRadius = 45
CardBackgroundScrollBarData = {
	WIDGET_HEADER,
	HandAnchorTemplateName = "Armory/ScrollBarAnchor",
	WidgetType = "ScrollBar",
	MainFbxNodesCount = 5,
	IsHorizontalAxis = true,
	IsTriggerZoneArc = true,
	TriggerZoneArcAngle = math.pi * 0.75,
	TriggerZoneArcRadius = CardBackgroundScrollBarRadius,
	TriggerZoneBottomTopFrontBack = Vector4(4, 14, 26, -5),
	LocalAngle = Vector4(0, 0, -math.pi * 0.5),
	LocalPosition = Vector4(0, -8, 0),
	MainFbxNodesSpacing = math.pi / 6,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Main",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/ScrollRingnode.fbx",
			AnchorAngle = RingAnchorAngle,
			BonesLocalPositionFactor = CardBackgroundScrollBarRadius / 40,
			LocalPosition = Vector4(0, 0, 0)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/RingHolder.fbx",
			Label = "Main",
			AnchorAngle = RingAnchorAngle,
			BonesLocalPositionFactor = CardBackgroundScrollBarRadius / 40,
			LocalPosition = Vector4(-13, 0, 0),
			UseShaderNames = {
				{
					Name = "Additive"
				}
			}
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Arrows",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/Arrows.fbx",
			IsVisibleInMirror = false,
			LocalPosition = Vector4(0, 0, 0),
			AnchorAngle = RingAnchorAngle
		}
	}
}
CardIconScrollBarRadius = 40
CardIconScrollBarData = {
	WIDGET_HEADER,
	HandAnchorTemplateName = "Armory/ScrollBarAnchor",
	WidgetType = "ScrollBar",
	MainFbxNodesCount = 5,
	IsHorizontalAxis = true,
	IsTriggerZoneArc = true,
	TriggerZoneArcAngle = math.pi * 0.75,
	TriggerZoneArcRadius = CardIconScrollBarRadius,
	TriggerZoneBottomTopFrontBack = Vector4(12, 15, 26, -5),
	LocalAngle = Vector4(0, 0, -math.pi * 0.5),
	LocalPosition = Vector4(0, -8, 0),
	MainFbxNodesSpacing = math.pi / 6,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Main",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/ScrollRingnode.fbx",
			AnchorAngle = RingAnchorAngle,
			BonesLocalPositionFactor = CardIconScrollBarRadius / 40,
			LocalPosition = Vector4(0, 0, 0)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/RingHolder.fbx",
			Label = "Main",
			AnchorAngle = RingAnchorAngle,
			BonesLocalPositionFactor = CardIconScrollBarRadius / 40,
			LocalPosition = Vector4(-11, 0, 0),
			UseShaderNames = {
				{
					Name = "Additive"
				}
			}
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Arrows",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/Arrows.fbx",
			IsVisibleInMirror = false,
			LocalPosition = Vector4(0, 0, 0),
			AnchorAngle = RingAnchorAngle
		}
	}
}
CardIconItemWidgetData = {
	WIDGET_HEADER,
	SlotWidgetLabel = "Slot",
	MainTemplatePointerOverScale = 0.4,
	WidgetType = "Item",
	IsLockedIfUsed = false,
	MainWidgetLabel = "Main",
	MainTemplatePointerOverTranslation = Vector4(0, 4, 5),
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Template",
			Label = "Main",
			TemplateName = "Armory/PlayerCardIconTablet",
			AnchorAngle = Vector4(-math.pi * 0.5),
			AnchorOffset = Vector4(0, -7, 4)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Slot",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/itemPlinth.fbx",
			AnchorAngle = Vector4(-math.pi * 0.5),
			LocalPosition = Vector4(0, -7, 2)
		}
	}
}
CardIconMenuWidgetData = {
	WIDGET_HEADER,
	EllipseRadiusI = 53,
	MainItemRowOrColOffset = 3,
	ColCount = 5,
	EllipseRadiusK = 53,
	Label = "CardIconMenu",
	CanScrollLoop = true,
	RowCount = 1,
	ExtraRightColCount = 4,
	AreItemsOrientedByColAngle = true,
	ExtraLeftColCount = 4,
	TriggerZoneHysteresisTolerence = 1.05,
	WidgetType = "Menu",
	RowSpacing = 0,
	RowOffset = 0,
	IsHorizontalLayout = true,
	UseHorizontalPositionAsAngle = true,
	LocalPosition = Vector4(0, -20, 0),
	ItemsOffset = Vector4(0, 0, 0),
	ColSpacing = math.pi / 6,
	ItemTriggerZoneLeftBottomBack = Vector4(-11, -6, -20),
	ItemTriggerZoneRightTopFront = Vector4(11, 8, 24),
	ItemPatternsWidgetData = {
		Default = {
			WidgetData = CardIconItemWidgetData
		}
	},
	SubWidgets = {
		CardIconScrollBarData
	}
}
CardBackgroundItemWidgetData = {
	WIDGET_HEADER,
	SlotWidgetLabel = "Slot",
	MainTemplatePointerOverScale = 0.4,
	WidgetType = "Item",
	IsLockedIfUsed = false,
	MainWidgetLabel = "Main",
	MainTemplatePointerOverTranslation = Vector4(0, 3, 5),
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Template",
			Label = "Main",
			TemplateName = "Armory/PlayerCardBkgTablet",
			AnchorAngle = Vector4(-math.pi * 0.5),
			AnchorOffset = Vector4(0, -7, 4)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Slot",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/itemPlinth.fbx",
			AnchorAngle = Vector4(-math.pi * 0.5),
			LocalPosition = Vector4(0, -7, 2)
		}
	}
}
CardBackgroundMenuWidgetData = {
	WIDGET_HEADER,
	EllipseRadiusI = 60,
	MainItemRowOrColOffset = 3,
	ColCount = 5,
	EllipseRadiusK = 60,
	Label = "CardBackgroundMenu",
	CanScrollLoop = true,
	RowCount = 1,
	ExtraRightColCount = 4,
	AreItemsOrientedByColAngle = true,
	ExtraLeftColCount = 4,
	TriggerZoneHysteresisTolerence = 1.05,
	WidgetType = "Menu",
	RowSpacing = 0,
	RowOffset = 0,
	IsHorizontalLayout = true,
	UseHorizontalPositionAsAngle = true,
	LocalPosition = Vector4(0, 2, 0),
	ItemsOffset = Vector4(0, 0, 0),
	ColSpacing = math.pi / 6,
	ItemTriggerZoneLeftBottomBack = Vector4(-13, -8, -20),
	ItemTriggerZoneRightTopFront = Vector4(13, 10, 28),
	ItemPatternsWidgetData = {
		Default = {
			WidgetData = CardBackgroundItemWidgetData
		}
	},
	SubWidgets = {
		CardBackgroundScrollBarData
	}
}
CardMenuWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Menu",
	Label = "CardMenu",
	LocalPosition = Vector4(0, -15, -1),
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "CardImage",
			UITransparencyGamma = 1,
			ImageWidth = 80,
			ImageHeight = 20,
			LocalPosition = Vector4(0, 17, -110),
			SelfIllum = CommonSelfIllum,
			UITransparency = PlayerCardUITransparency
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "CardIcon",
			UITransparencyGamma = 1,
			ImageWidth = 20,
			ImageHeight = 20,
			LocalPosition = Vector4(-22.5, 17, -110),
			SelfIllum = CommonSelfIllum,
			UITransparency = PlayerCardUITransparency
		},
		CardIconMenuWidgetData,
		CardBackgroundMenuWidgetData
	}
}
VerticalScrollBarData = {
	WIDGET_HEADER,
	HandAnchorTemplateName = "Armory/ScrollBarAnchor",
	MainFbxNodesAreDisplayed = true,
	IsTriggerZoneArc = false,
	MainFbxNodesCount = 0,
	DisplacementToAxisFactor = 1,
	WidgetType = "ScrollBar",
	MainFbxNodesSpacing = 22,
	IsHorizontalAxis = false,
	TriggerZoneLeftBottomBack = Vector4(-20, -30, -20),
	TriggerZoneRightTopFront = Vector4(14, 30, 35),
	LocalAngle = Vector4(0, 0, 0),
	LocalPosition = Vector4(0, 0, -40),
	MainFbxNodesOffset = Vector4(0, 10),
	SubWidgets = {
		{
			WIDGET_HEADER,
			BonesLocalPositionFactor = 0.35,
			WidgetType = "Fbx",
			Label = "Main",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/ScrollRingstraightnode.fbx",
			AnchorAngle = RingAnchorAngle,
			LocalPosition = Vector4(0, 0, 0)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Arrows",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/Arrows.fbx",
			IsVisibleInMirror = false,
			LocalPosition = Vector4(0, 0, 0),
			AnchorAngle = RingAnchorAngle
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Foreground",
			ImageWidth = -25,
			TextureName = ".\\DATA\\Assets\\GPE\\LobbyPod\\MirrorStatSlotEdge.png",
			ImageHeight = 12.5,
			LocalPosition = Vector4(13, -0.5, 0),
			LocalAngle = Vector4(),
			Color = Vector4(1, 1, 1, 1),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	}
}
TabChoiceAngleRotation = Vector4(0, 1.1, 0)
TabContentAngleRotation = Vector4(0, -0.52)
TabChoiceMenuData = {
	WIDGET_HEADER,
	MainItemRowOrColOffset = 2,
	ColCount = 1,
	RowCount = 3,
	CanScrollLoop = true,
	UseVerticalPositionAsAngle = false,
	AreItemsOrientedByRowAngle = false,
	SnapOnScrolling = true,
	TriggerZoneHysteresisTolerence = 1.05,
	Label = "ChoiceMenu",
	IsHorizontalLayout = false,
	WidgetType = "Menu",
	ColSpacing = 0,
	RowSpacing = 22,
	ExtraTopRowCount = 3,
	ScrollingTransitionRadiusScale = 0,
	ExtraBottomRowCount = 3,
	LocalAngle = TabChoiceAngleRotation + Vector4(0, -0.45, 0),
	LocalPosition = _FFILocalFuncs[125](TabChoiceAngleRotation) * Vector4(0, 0, -15) + Vector4(0, -20),
	ItemsOffset = Vector4(2.5, -2, -40),
	ItemTriggerZoneLeftBottomBack = Vector4(),
	ItemTriggerZoneRightTopFront = Vector4(),
	ScrollingTransitionItemsOffset = Vector4(0, 0, 5),
	EllipseRadiusI = VerticalScrollBarRadius,
	EllipseRadiusK = VerticalScrollBarRadius,
	SubWidgets = {
		VerticalScrollBarData
	}
}
CharacterPlugItemWidgetData = {
	WIDGET_HEADER,
	SlotWidgetLabel = "Slot",
	MainTemplatePointerOverScale = 0.2,
	WidgetType = "Item",
	IsLockedIfUsed = false,
	MainWidgetLabel = "Main",
	MainTemplatePointerOverTranslation = Vector4(0, 4, 10),
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Template",
			Label = "Main",
			TemplateName = "Armory/PlugTablet",
			AnchorAngle = Vector4(-math.pi * 0.5),
			AnchorOffset = Vector4(0, -12)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Slot",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/itemPlinth.fbx",
			AnchorAngle = Vector4(-math.pi * 0.5),
			LocalPosition = Vector4(0, -12)
		}
	}
}
CharacterPlugMenuWidgetData = {
	WIDGET_HEADER,
	EllipseRadiusI = 60,
	MainItemRowOrColOffset = 3,
	ColCount = 5,
	EllipseRadiusK = 60,
	Label = "CharacterPlugMenu",
	CanScrollLoop = true,
	RowCount = 1,
	ExtraRightColCount = 3,
	AreItemsOrientedByColAngle = true,
	ExtraLeftColCount = 3,
	TriggerZoneHysteresisTolerence = 1.05,
	WidgetType = "Menu",
	RowSpacing = 0,
	RowOffset = 0,
	IsHorizontalLayout = true,
	UseHorizontalPositionAsAngle = true,
	LocalPosition = Vector4(0, -25, -1),
	ItemsOffset = Vector4(0, 0, 0),
	ColSpacing = math.pi / 7,
	ItemTriggerZoneLeftBottomBack = Vector4(-11, -10, -20),
	ItemTriggerZoneRightTopFront = Vector4(11, 15, 28),
	ItemPatternsWidgetData = {
		Default = {
			WidgetData = CharacterPlugItemWidgetData
		}
	},
	SubWidgets = {
		HorizontalScrollBarData
	}
}
CharacterSkinItemWidgetData = {
	WIDGET_HEADER,
	SlotWidgetLabel = "Slot",
	MainTemplatePointerOverScale = 0.2,
	WidgetType = "Item",
	IsLockedIfUsed = false,
	MainWidgetLabel = "Main",
	MainTemplatePointerOverTranslation = Vector4(0, 4, 10),
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Template",
			Label = "Main",
			TemplateName = "Armory/CharacterSkinTablet",
			AnchorAngle = Vector4(-math.pi * 0.5),
			AnchorOffset = Vector4(0, -12, 4)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Slot",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/itemPlinth.fbx",
			AnchorAngle = Vector4(-math.pi * 0.5),
			LocalPosition = Vector4(0, -12, 2)
		}
	}
}
CharacterSkinMenuWidgetData = {
	WIDGET_HEADER,
	EllipseRadiusI = 60,
	IsHorizontalLayout = true,
	ColCount = 4,
	EllipseRadiusK = 60,
	CanScrollLoop = true,
	ExtraLeftColCount = 2,
	Label = "CharacterSkinMenu",
	RowOffset = 0,
	ExtraRightColCount = 2,
	AreItemsOrientedByColAngle = true,
	TriggerZoneHysteresisTolerence = 1.05,
	WidgetType = "Menu",
	RowSpacing = 0,
	RowCount = 1,
	UseHorizontalPositionAsAngle = true,
	LocalPosition = Vector4(0, -25, -1),
	ItemsOffset = Vector4(0, 0, 0),
	ColSpacing = math.pi / 7,
	ItemTriggerZoneLeftBottomBack = Vector4(-10, -10, -20),
	ItemTriggerZoneRightTopFront = Vector4(10, 15, 28),
	ItemPatternsWidgetData = {
		Default = {
			WidgetData = CharacterSkinItemWidgetData
		}
	},
	SubWidgets = {
		HorizontalScrollBarData
	}
}
CharacterCustoMenuWidgetData = {
	WIDGET_HEADER,
	Label = "CharacterCustoMenu",
	ContentCount = 2.8,
	WidgetType = "Tab",
	ContentSpacing = 24,
	ChoiceItemWidgetData = {
		WIDGET_HEADER,
		FontSize = 50,
		WidgetType = "Text",
		Label = "ChoiceText",
		Alignment = 0,
		LocalScale = Vector4(0.15, 0.15, 0.15),
		Color = Vector4(78, 191, 171, 255) / 255,
		AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
		SelfIllum = CommonSelfIllum,
		UITransparency = CommonUITransparency,
		UITransparencyGamma = CommonUITransparencyGamma
	},
	ChoiceItemTextWidgetLabelPath = {
		"ChoiceText"
	},
	EntriesList = {
		{
			ChoiceNameText = "Characters",
			ContentWidgetData = CharacterMenuWidgetData,
			ContentLocalPosition = _FFILocalFuncs[125](TabContentAngleRotation) * Vector4(0, -25, -1),
			ContentLocalAngle = TabContentAngleRotation
		},
		{
			ChoiceNameText = "Accessories",
			ContentWidgetData = CharacterPlugMenuWidgetData,
			ContentLocalPosition = _FFILocalFuncs[125](TabContentAngleRotation) * Vector4(0, -25, -1),
			ContentLocalAngle = TabContentAngleRotation
		},
		{
			ChoiceNameText = "Skins",
			ContentWidgetData = CharacterSkinMenuWidgetData,
			ContentLocalPosition = _FFILocalFuncs[125](TabContentAngleRotation) * Vector4(0, -25, -1),
			ContentLocalAngle = TabContentAngleRotation
		}
	},
	SubWidgets = {
		TabChoiceMenuData
	}
}
EquipmentSkinItemWidgetData = {
	WIDGET_HEADER,
	SlotWidgetLabel = "Slot",
	MainTemplatePointerOverScale = 0.2,
	WidgetType = "Item",
	IsLockedIfUsed = false,
	MainWidgetLabel = "Main",
	MainTemplatePointerOverTranslation = Vector4(0, 4, 10),
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Template",
			Label = "Main",
			TemplateName = "Armory/EquipmentSkinTablet",
			AnchorAngle = Vector4(-math.pi * 0.5),
			AnchorOffset = Vector4(0, -12)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Slot",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/itemPlinth.fbx",
			AnchorAngle = Vector4(-math.pi * 0.5),
			LocalPosition = Vector4(0, -12)
		}
	}
}
EquipmentSkinSelectedWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "EquipmentSkinSelected",
	LocalScale = Vector4(1, 1, 1),
	LocalPosition = Vector4(0, -270, 100),
	SubWidgets = {
		{
			WIDGET_HEADER,
			IsHiddenInFirstPersonView = true,
			WidgetType = "Fbx",
			IsVisibleInMirror = true,
			Label = "Fbx"
		},
		{
			WIDGET_HEADER,
			WidgetType = "Light",
			Radius = 100,
			Label = "Light",
			LocalPosition = Vector4(0, -50, -50),
			Color = Vector4(1, 1, 1, 1) * 0.3
		}
	},
	TweensData = {},
	TweensData = {
		Show = {
			Time = 0.15,
			Keys = {
				Translate = {
					Vector4(-200),
					Vector4(),
					{
						"EaseOutCubic"
					}
				}
			}
		},
		Change = {
			Time = 0.3,
			Element = "Fbx",
			Keys = {
				["SetFbxVector/" .. tostring(3) .. "/"] = {
					Vector4(),
					Vector4(),
					{
						"EaseOnePulse",
						_FFILocalFuncs[203]() * 0.1
					}
				}
			}
		}
	}
}
EquipmentSkinScrollBarData = {
	WIDGET_HEADER,
	HandAnchorTemplateName = "Armory/ScrollBarAnchor",
	WidgetType = "ScrollBar",
	MainFbxNodesCount = 3,
	IsHorizontalAxis = true,
	IsTriggerZoneArc = true,
	TriggerZoneArcAngle = math.pi * 0.75,
	TriggerZoneArcRadius = HorizontalScrollBarRadius,
	TriggerZoneBottomTopFrontBack = Vector4(15, 29, 24, 5),
	LocalAngle = Vector4(0, 0, -math.pi * 0.5),
	LocalPosition = Vector4(0, -15, 0),
	MainFbxNodesSpacing = math.pi / 6,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Main",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/ScrollRingnode.fbx",
			AnchorAngle = RingAnchorAngle,
			BonesLocalPositionFactor = HorizontalScrollBarRadius / 40,
			LocalPosition = Vector4(0, 0, 0)
		},
		{
			WIDGET_HEADER,
			IsVisibleInMirror = false,
			WidgetType = "Fbx",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/RingHolder.fbx",
			Label = "Main",
			AnchorAngle = RingAnchorAngle,
			BonesLocalPositionFactor = HorizontalScrollBarRadius / 40,
			LocalPosition = Vector4(-15, 0, 0),
			UseShaderNames = {
				{
					Name = "Additive"
				}
			}
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Arrows",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/Arrows.fbx",
			IsVisibleInMirror = false,
			LocalPosition = Vector4(0, 0, 0),
			AnchorAngle = RingAnchorAngle
		}
	}
}
EquipmentSkinMenuWidgetData = {
	WIDGET_HEADER,
	EllipseRadiusI = 60,
	MainItemRowOrColOffset = 1,
	ColCount = 3,
	EllipseRadiusK = 60,
	Label = "EquipmentSkinMenu",
	CanScrollLoop = true,
	ExtraRightColCount = 2,
	RowCount = 1,
	AreItemsOrientedByColAngle = true,
	TriggerZoneHysteresisTolerence = 1.05,
	ExtraLeftColCount = 0.75,
	WidgetType = "Menu",
	RowSpacing = 0,
	RowOffset = 0,
	IsHorizontalLayout = true,
	UseHorizontalPositionAsAngle = true,
	LocalPosition = Vector4(0, -25, -1),
	HeadReferentialOffset = TabContentAngleRotation.y,
	ItemsOffset = Vector4(0, 0, 0),
	ColSpacing = math.pi / 6,
	ItemTriggerZoneLeftBottomBack = Vector4(-11, -10, -20),
	ItemTriggerZoneRightTopFront = Vector4(11, 15, 28),
	ItemPatternsWidgetData = {
		Default = {
			WidgetData = EquipmentSkinItemWidgetData
		}
	},
	SubWidgets = {
		EquipmentSkinScrollBarData
	}
}
EquipmentsCustoMenuWidgetData = {
	WIDGET_HEADER,
	Label = "EquipmentsCustoMenu",
	ContentCount = 2.8,
	WidgetType = "Tab",
	ContentSpacing = 35,
	ChoiceItemWidgetData = {
		WIDGET_HEADER,
		FontSize = 50,
		WidgetType = "Text",
		Label = "ChoiceText",
		Alignment = 0,
		IsLocalized = true,
		LocalScale = Vector4(0.15, 0.15, 0.15),
		BoxSize = Vector2(150, 50),
		Color = Vector4(78, 191, 171, 255) / 255,
		AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
		SelfIllum = CommonSelfIllum,
		UITransparency = CommonUITransparency,
		UITransparencyGamma = CommonUITransparencyGamma
	},
	ChoiceItemTextWidgetLabelPath = {
		"ChoiceText"
	},
	ContentPatternsWidgetData = {
		EquipmentSkin = {
			ContentWidgetData = EquipmentSkinMenuWidgetData,
			ContentLocalPosition = _FFILocalFuncs[125](TabContentAngleRotation) * Vector4(0, -25, -1),
			ContentLocalAngle = TabContentAngleRotation
		}
	},
	SubWidgets = {
		TabChoiceMenuData
	}
}
HelperWidgetScale = 1.5
HelperWidgetTextWidth = 50 * HelperWidgetScale
HelperWidgetTextHeight = 25 * HelperWidgetScale
HelperWidgetTextHalfWidth = HelperWidgetTextWidth * 0.5
HelperWidgetTextFontSize = 18 * HelperWidgetScale
HelperWidgetTextPixelsByCm = 8
HelperWidgetTextColor = Vector4(1, 1, 1, 1)
HelperWidgetTextAlpha = 0.5
HelperWidgetPictoAlpha = 0.75
HelperWidgetPictoWidth = 10 * HelperWidgetScale
HelperWidgetPictoYOffset = 2 * HelperWidgetScale
HelperWidgetPictoFbxSelfIllum = 0
HelperWidgetPictoImageSelfIllum = CommonSelfIllum
HelperWidgetPictoFbxAnchorAngle = Vector4(0, 0, math.pi)
HelperWidgetRotation = math.pi * 0.2
HelperWidgetDeep = 180
HelperWidgetYOffset = 30
LeftHelperWidgetRotation = math.pi * 0.18
RightHelperWidgetRotation = math.pi * 0.25
UpHelperWidgetRotation = math.pi * 0.1
LeftHelperWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Item",
	Label = "LeftHelper",
	LocalPosition = TransformCylindricToCartesianCoord(LeftHelperWidgetRotation, HelperWidgetDeep, HelperWidgetYOffset),
	LocalAngle = Vector4(0, -1, 0) * LeftHelperWidgetRotation,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Text",
			Label = "Text",
			Alignment = 0,
			FontSize = HelperWidgetTextFontSize,
			Color = HelperWidgetTextColor,
			PixelsByCm = HelperWidgetTextPixelsByCm,
			BoxSize = Vector2(HelperWidgetTextWidth, HelperWidgetTextHeight),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyAlpha = HelperWidgetTextAlpha,
			UITransparencyGamma = CommonUITransparencyGamma,
			LocalPosition = Vector4(HelperWidgetTextHalfWidth, 0, 0, 1)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Picto",
			TextureName = 1,
			ImageWidth = HelperWidgetPictoWidth,
			LocalPosition = Vector4(-4 * HelperWidgetScale, HelperWidgetPictoYOffset, 0, 1),
			SelfIllum = HelperWidgetPictoImageSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UITransparencyAlpha = HelperWidgetPictoAlpha
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Quad",
			UseShaderName = "SimpleQuad",
			ImageWidth = 50,
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			IsVisible = false,
			LocalPosition = Vector4(15, 24, 0, 1),
			SelfIllum = HelperWidgetPictoImageSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UITransparencyAlpha = HelperWidgetPictoAlpha
		}
	}
}
RightHelperWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Item",
	Label = "RightHelper",
	LocalPosition = TransformCylindricToCartesianCoord(RightHelperWidgetRotation, HelperWidgetDeep, HelperWidgetYOffset),
	LocalAngle = Vector4(0, -1, 0) * RightHelperWidgetRotation,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Text",
			Label = "Text",
			Alignment = 0,
			FontSize = HelperWidgetTextFontSize,
			Color = HelperWidgetTextColor,
			PixelsByCm = HelperWidgetTextPixelsByCm,
			BoxSize = Vector2(HelperWidgetTextWidth, HelperWidgetTextHeight),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UITransparencyAlpha = HelperWidgetTextAlpha,
			LocalPosition = Vector4(HelperWidgetTextHalfWidth, 0, 0, 1)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Picto",
			TextureName = 2,
			ImageWidth = HelperWidgetPictoWidth,
			LocalPosition = Vector4(-4 * HelperWidgetScale, HelperWidgetPictoYOffset, 0, 1),
			SelfIllum = HelperWidgetPictoImageSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UITransparencyAlpha = HelperWidgetPictoAlpha
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Quad",
			UseShaderName = "SimpleQuad",
			ImageWidth = 50,
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			IsVisible = false,
			LocalPosition = Vector4(15, 24, 0, 1),
			SelfIllum = HelperWidgetPictoImageSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UITransparencyAlpha = HelperWidgetPictoAlpha
		}
	}
}
UpHelperWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Item",
	Label = "UpHelper",
	LocalPosition = TransformCylindricToCartesianCoord(UpHelperWidgetRotation, HelperWidgetDeep, HelperWidgetYOffset),
	LocalAngle = Vector4(0, -1, 0) * UpHelperWidgetRotation,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Text",
			Label = "Text",
			Text = "ARMORY_LobbyButton",
			Alignment = 0,
			IsLocalized = true,
			FontSize = HelperWidgetTextFontSize,
			Color = HelperWidgetTextColor,
			PixelsByCm = HelperWidgetTextPixelsByCm,
			BoxSize = Vector2(HelperWidgetTextWidth, HelperWidgetTextHeight),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UITransparencyAlpha = HelperWidgetTextAlpha,
			LocalPosition = Vector4(HelperWidgetTextHalfWidth, 0, 0, 1)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Picto",
			TextureName = 3,
			ImageWidth = HelperWidgetPictoWidth,
			LocalPosition = Vector4(-4 * HelperWidgetScale, HelperWidgetPictoYOffset, 0, 1),
			SelfIllum = HelperWidgetPictoImageSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UITransparencyAlpha = HelperWidgetPictoAlpha
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Quad",
			UseShaderName = "SimpleQuad",
			ImageWidth = 50,
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			IsVisible = false,
			LocalPosition = Vector4(15, 24, 0, 1),
			SelfIllum = HelperWidgetPictoImageSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UITransparencyAlpha = HelperWidgetPictoAlpha
		}
	}
}
ContextHelpersWidgetData = {
	WIDGET_HEADER,
	Label = "ContextHelpersWidgetData",
	WidgetType = "Menu",
	SubWidgets = {
		UpHelperWidgetData,
		LeftHelperWidgetData,
		RightHelperWidgetData
	},
	TweensData = {}
}
ContextHelpersWidgetData.TweensData.Showing = {
	Time = 0.3,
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
PlayerSpeakerWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "PlayerSpeakerWidgetData",
	IsVisible = false,
	LocalPosition = TransformCylindricToCartesianCoord(UpHelperWidgetRotation + 0.05, HelperWidgetDeep + 125, HelperWidgetYOffset + 40),
	LocalAngle = Vector4(0, -1, 0) * (UpHelperWidgetRotation + 0.05),
	SubWidgets = {
		{
			WIDGET_HEADER,
			UITransparencyAlpha = 0.5,
			WidgetType = "Image",
			ImageWidth = 6,
			Label = "Picto",
			LocalPosition = Vector4(-4, 3, 0, 1),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			UITransparencyAlpha = 0.5,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "Name",
			FontSize = 35,
			Alignment = 0,
			BoxSize = Vector2(100, 50),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			LocalPosition = Vector4(50, 0, 0, 1)
		}
	},
	TweensData = {}
}
PlayerSpeakersWidgetData = {
	WIDGET_HEADER,
	Label = "PlayerSpeakersWidgetData",
	WidgetType = "Base",
	SubWidgets = {
		PlayerSpeakerWidgetData
	}
}
PlayerSpeakerWidgetData.TweensData.Showing = {
	Time = 0.3,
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
CoinsCounterRotationAngle = math.pi * 0.2
CoinsCounterWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "CoinsCounter",
	LocalPosition = TransformCylindricToCartesianCoord(CoinsCounterRotationAngle, 180, 12),
	LocalAngle = Vector4(0, -1, 0) * CoinsCounterRotationAngle,
	SubWidgets = {
		{
			WIDGET_HEADER,
			FontSize = 35,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "Text",
			Alignment = 0,
			Color = Vector4(255, 127, 0, 255) / 255,
			BoxSize = Vector2(100, 50),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			LocalPosition = Vector4(50, 0, 0, 1)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Picto",
			ImageWidth = 6,
			TextureName = ".\\DATA\\Assets\\UI\\Coin.png",
			LocalPosition = Vector4(-4, 3, 0, 1),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	},
	TweensData = {}
}
CoinsCounterWidgetData.TweensData.Hiding = {
	Time = 0.15,
	TagsEnd = {
		Visible = false
	},
	Keys = {
		Alpha = {
			1,
			0,
			{
				"EaseInCubic"
			}
		}
	}
}
CoinsCounterWidgetData.TweensData.Change = {
	Time = 0.3,
	Keys = {
		Scale = {
			1,
			1,
			{
				"EaseOnePulse",
				1
			}
		}
	}
}
CoinsCounterWidgetData.TweensData.Showing = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0.1
		},
		{
			Time = 0.5,
			Tags = {
				Visible = true
			},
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
	}
}
CoinsCounterWidgetData.TweensData.Shop = {
	Time = 0.25,
	Keys = {
		Translate = {
			Vector4(),
			_FFILocalFuncs[125](Vector4(0, -CoinsCounterRotationAngle)) * Vector4(0, -10, 70),
			{
				"EaseInOutCubic"
			}
		},
		Scale = {
			1,
			1.5,
			{
				"EaseInOutCubic"
			}
		}
	}
}
CharacterPanelPositionAngle = math.pi * 0
CharacterPanelPositionDistance = 140
CharacterPanelBackgroundOffset = Vector4(0, 0, -10)
CharacterPanelSlotColor = Vector4(1, 1, 1, 1)
CharacterPanelSlotBackgroundAlpha = 0.25
CharacterSelectedWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "CharacterSelected",
	LocalPosition = TransformCylindricToCartesianCoord(CharacterPanelPositionAngle, CharacterPanelPositionDistance, 5),
	LocalAngle = Vector4(0, -1, 0) * CharacterPanelPositionAngle,
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "Background",
			LocalPosition = Vector4(-5),
			SubWidgets = {
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					Label = "SlotEdge",
					ImageWidth = 100,
					TextureName = ".\\DATA\\Assets\\GPE\\LobbyPod\\MirrorStatSlotEdge.png",
					ImageHeight = 50,
					LocalPosition = Vector4(15, 2.5),
					LocalAngle = Vector4(),
					Color = Vector4(78, 191, 171, 255) / 255,
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					UITransparencyAlpha = 0.25,
					WidgetType = "Image",
					ImageWidth = 100,
					Label = "SlotBackground",
					TextureName = ".\\DATA\\Assets\\GPE\\LobbyPod\\MirrorStatSlotBackground.png",
					ImageHeight = 50,
					LocalPosition = Vector4(15, 2.5, -5),
					LocalAngle = Vector4(),
					Color = Vector4(78, 191, 171, 255) / 255,
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					Text = "Character",
					WidgetType = "Text",
					Label = "CharacterName",
					FontSize = 20,
					Alignment = 1,
					Color = Vector4(78, 191, 171, 255) / 255,
					LocalPosition = Vector4(56, -1, 0.1),
					AnchorRelativePositionFromBoxSize = Vector2(1, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					Text = "Skin",
					WidgetType = "Text",
					Label = "SkinName",
					FontSize = 20,
					Alignment = 1,
					Color = Vector4(1, 1, 1, 1),
					LocalPosition = Vector4(56, -8, 0.1),
					AnchorRelativePositionFromBoxSize = Vector2(1, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					FontSize = 20,
					WidgetType = "Text",
					Label = "Speed",
					Text = "CHARACTER_SPEC_SPEED",
					Alignment = 1,
					IsLocalized = true,
					Color = Vector4(1, 1, 1, 1),
					LocalPosition = Vector4(56, -18, 0.1),
					AnchorRelativePositionFromBoxSize = Vector2(1, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					FontSize = 20,
					WidgetType = "Text",
					Label = "Health",
					Text = "CHARACTER_SPEC_HEALTH",
					Alignment = 1,
					IsLocalized = true,
					Color = Vector4(1, 1, 1, 1),
					LocalPosition = Vector4(56, -25, 0.1),
					AnchorRelativePositionFromBoxSize = Vector2(1, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					FontSize = 20,
					WidgetType = "Text",
					Label = "Stamina",
					Text = "ARMORY_STAT_Stamina",
					Alignment = 1,
					IsLocalized = true,
					Color = Vector4(1, 1, 1, 1),
					LocalPosition = Vector4(56, -32, 0.1),
					AnchorRelativePositionFromBoxSize = Vector2(1, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				}
			}
		}
	}
}
CharacterSelectedWidgetData.TweensData.Showing = {
	Time = 0.4,
	Keys = {
		RotateTA = {
			Vector4(0, -math.pi * 0.25),
			Vector4(),
			{
				"EaseOutBack"
			}
		}
	}
}
PanelTitleWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Title",
	LocalPosition = TransformCylindricToCartesianCoord(-math.pi * 0.15, 150, 32),
	LocalAngle = Vector4(0, math.pi * 0.15),
	SubWidgets = {
		{
			WIDGET_HEADER,
			FontSize = 55,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "Text",
			Color = Vector4(78, 191, 171, 255) / 255,
			BoxSize = Vector2(100, 25),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	}
}
CapsuleBackgroundFbxWidgetData = {
	WIDGET_HEADER,
	IsVisibleInMirror = false,
	WidgetType = "Fbx",
	Label = "BackgroundMesh",
	FbxPath = "./DATA/Assets/GPE/LobbyPod/BackGroundLayer.FBX",
	UseShaderNames = {
		{
			Name = "Additive"
		}
	}
}
CapsuleBackgroundWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "CapsuleBackground",
	LocalPosition = Vector4(0, 0, 0),
	SubWidgets = {
		CapsuleBackgroundFbxWidgetData,
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Main",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/MenuRing.FBX",
			IsVisibleInMirror = false,
			AnchorAngle = RingAnchorAngle,
			LocalPosition = Vector4(0, 70, 0)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/3ddotgrid.FBX",
			Label = "3dgrid",
			IsVisibleInMirror = false,
			LocalPosition = Vector4(0, 0, 0),
			UseShaderNames = {
				{
					Name = "Additive"
				}
			}
		}
	}
}
LockerRoomBackgroundWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "LockerRoomBackground",
	LocalPosition = Vector4(0, 0, 0),
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			Label = "Main",
			IsVisibleInMirror = false,
			FbxPath = "./DATA/Assets/GPE/LobbyPod/MenuRingLockerRoom.FBX",
			LocalPosition = Vector4(0, -80, 0),
			LocalScale = Vector4(1, 2, 1)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			FbxPath = "./DATA/Assets/GPE/LobbyPod/3ddotgrid.FBX",
			Label = "3dgrid",
			IsVisibleInMirror = false,
			LocalPosition = Vector4(0, 0, 0),
			UseShaderNames = {
				{
					Name = "Additive"
				}
			}
		},
		{
			WIDGET_HEADER,
			WidgetType = "Light",
			Label = "Light",
			Radius = 200,
			Color = Vector4(1, 1, 1, 1) * 0.1,
			LocalPosition = Vector4(0, -40, 0)
		}
	}
}
SlotHelperCommonSelfIllum = CommonSelfIllum
local upSlotOffset = Vector4(0, 0, 200)
LeftUpSlotHelperWidgetData = {
	WIDGET_HEADER,
	Label = "LeftUpSlotHelper",
	WidgetType = "Base",
	SubWidgets = {
		{
			WIDGET_HEADER,
			IsVisibleInMirror = true,
			WidgetType = "Image",
			UseShaderName = "SimpleAdditive",
			ImageWidth = -55,
			Label = "EquipmentSlot",
			TextureName = "./DATA/Assets/UI/HUD/HUD_EquipmentCornerUp_Edge.png",
			IsHiddenInFirstPersonView = true,
			ImageHeight = 55,
			LocalPosition = TransformCylindricToCartesianCoord(-0.3, 150, 5) + upSlotOffset,
			LocalAngle = Vector4(0, -1, 0) * -0,
			Color = Vector4(1, 1, 1, 1) * 0.5,
			SubWidgets = {
				{
					WIDGET_HEADER,
					IsVisibleInMirror = true,
					WidgetType = "Image",
					ImageWidth = -55,
					UseShaderName = "SimpleAdditive",
					TextureName = "./DATA/Assets/UI/HUD/HUD_EquipmentCornerUp_Background.png",
					IsHiddenInFirstPersonView = true,
					ImageHeight = 55,
					LocalPosition = Vector4(0, 0, 0),
					Color = Vector4(1, 1, 1, 1) * 0.25
				}
			}
		},
		{
			WIDGET_HEADER,
			IsHiddenInFirstPersonView = true,
			WidgetType = "Fbx",
			IsVisibleInMirror = true,
			Label = "EquipmentFbx",
			LocalPosition = TransformCylindricToCartesianCoord(-0.22, 170, -3) + upSlotOffset,
			LocalScale = Vector4(0.8, 0.8, 0.8),
			LocalAngle = Vector4(0, -1, 0) * -0
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "EquipmentLink",
			ImageWidth = 20,
			TextureName = "./DATA/Assets/GPE/LobbyPod/EquipmentLink.png",
			LocalPosition = TransformCylindricToCartesianCoord(-0.65, 160, -5),
			LocalAngle = Vector4(0, -1, 0) * -0.6,
			Color = Vector4(1, 1, 1, 1),
			SelfIllum = HelperWidgetPictoImageSelfIllum,
			UITransparency = CommonUITransparency
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "EquipmentText",
			Text = "WWWWWWWWWWWWWWWW",
			Alignment = 1,
			LocalPosition = TransformCylindricToCartesianCoord(-0.67, 159.9, -7.5),
			LocalAngle = Vector4(0, -1, 0) * -0.6,
			Color = Vector4(78, 191, 171, 255) / 255,
			AnchorRelativePositionFromBoxSize = Vector2(1, 0),
			BoxSize = Vector2(100, 25),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 25,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "EquipmentDescription",
			Text = "WWWWWWWWWWWWWWWW",
			Alignment = 1,
			LocalPosition = TransformCylindricToCartesianCoord(-0.67, 160, -13),
			LocalAngle = Vector4(0, -1, 0) * -0.6,
			Color = Vector4(1, 1, 1, 1),
			AnchorRelativePositionFromBoxSize = Vector2(1, 0),
			BoxSize = Vector2(100, 25),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			IsHiddenInFirstPersonView = true,
			WidgetType = "Image",
			Label = "Forbidden",
			ImageWidth = 18,
			IsVisibleInMirror = true,
			TextureName = "./DATA/Assets/UI/RedCross.png",
			LocalPosition = TransformCylindricToCartesianCoord(-0.2, 180, -3) + upSlotOffset,
			LocalAngle = Vector4(0, math.pi, 0)
		}
	}
}
RightUpSlotHelperWidgetData = {
	WIDGET_HEADER,
	Label = "RightUpSlotHelper",
	WidgetType = "Base",
	SubWidgets = {
		{
			WIDGET_HEADER,
			IsVisibleInMirror = true,
			WidgetType = "Image",
			UseShaderName = "SimpleAdditive",
			ImageWidth = 55,
			Label = "EquipmentSlot",
			TextureName = "./DATA/Assets/UI/HUD/HUD_EquipmentCornerUp_Edge.png",
			IsHiddenInFirstPersonView = true,
			ImageHeight = 55,
			LocalPosition = TransformCylindricToCartesianCoord(0.3, 150, 5) + upSlotOffset,
			LocalAngle = Vector4(0, -1, 0) * -0,
			Color = Vector4(1, 1, 1, 1) * 0.5,
			SubWidgets = {
				{
					WIDGET_HEADER,
					IsVisibleInMirror = true,
					WidgetType = "Image",
					ImageWidth = 55,
					UseShaderName = "SimpleAdditive",
					TextureName = "./DATA/Assets/UI/HUD/HUD_EquipmentCornerUp_Background.png",
					IsHiddenInFirstPersonView = true,
					ImageHeight = 55,
					LocalPosition = Vector4(0, 0, 0),
					Color = Vector4(1, 1, 1, 1) * 0.25
				}
			}
		},
		{
			WIDGET_HEADER,
			IsHiddenInFirstPersonView = true,
			WidgetType = "Fbx",
			Label = "EquipmentFbx",
			IsVisibleInMirror = true,
			LocalPosition = TransformCylindricToCartesianCoord(0.22, 170, -3) + upSlotOffset,
			LocalAngle = Vector4(0, -1, 0) * 0,
			LocalScale = Vector4(0.8, 0.8, 0.8)
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "EquipmentLink",
			TextureName = "./DATA/Assets/GPE/LobbyPod/EquipmentLink.png",
			ImageWidth = -20,
			ImageHeight = 2.5,
			LocalPosition = TransformCylindricToCartesianCoord(0.65, 160, -5),
			LocalAngle = Vector4(0, -1, 0) * 0.6,
			Color = Vector4(1, 1, 1, 1),
			SelfIllum = HelperWidgetPictoImageSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "EquipmentText",
			Text = "WWWWWWWWWWWWWWWW",
			Alignment = 0,
			LocalPosition = TransformCylindricToCartesianCoord(0.67, 159.9, -7.5),
			LocalAngle = Vector4(0, -1, 0) * 0.6,
			Color = Vector4(78, 191, 171, 255) / 255,
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			BoxSize = Vector2(100, 25),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 25,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "EquipmentDescription",
			Text = "WWWWWWWWWWWWWWWW",
			Alignment = 0,
			LocalPosition = TransformCylindricToCartesianCoord(0.67, 160, -13),
			LocalAngle = Vector4(0, -1, 0) * 0.6,
			Color = Vector4(1, 1, 1, 1),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			BoxSize = Vector2(100, 25),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			IsHiddenInFirstPersonView = true,
			WidgetType = "Image",
			Label = "Forbidden",
			ImageWidth = 18,
			IsVisibleInMirror = true,
			TextureName = "./DATA/Assets/UI/RedCross.png",
			LocalPosition = TransformCylindricToCartesianCoord(0.2, 180, -3) + upSlotOffset,
			LocalAngle = Vector4(0, math.pi, 0)
		}
	}
}
MirrorItemsPositionAngle = math.pi * 0.18
MirrorItemsPositionDistance = 150
MirrorItemsRotationAngle = math.pi * 0.18
MirrorItemsBackgroundOffset = Vector4(0, 0, -10)
MirrorItemsTextColor = Vector4(78, 191, 171, 255) / 255
MirrorItemsValueColor = Vector4(1, 1, 1, 1)
MirrorItemsSlotColor = Vector4(1, 1, 1, 1)
MirrorItemsSlotBackgroundAlpha = 0.15
MirrorItemsSlotEdgeAlpha = 0.5
MirrorStatsPlayerCardWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Item",
	Label = "PlayerCard",
	MainTemplatePointerOverScale = 0.2,
	SlotWidgetLabel = "Image",
	LocalPosition = TransformCylindricToCartesianCoord(-MirrorItemsPositionAngle - 0.02, MirrorItemsPositionDistance, 2),
	LocalAngle = Vector4(0, -1, 0) * -MirrorItemsRotationAngle,
	TriggerZoneLeftBottomBack = Vector4(-50, -10, -10),
	TriggerZoneRightTopFront = Vector4(50, 15, 10),
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Image",
			ImageWidth = 60,
			ImageHeight = 15,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = PlayerCardUITransparency
		}
	}
}
MirrorStatsBlockAWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "BlockA",
	LocalPosition = TransformCylindricToCartesianCoord(-MirrorItemsPositionAngle, MirrorItemsPositionDistance, 14),
	LocalAngle = Vector4(0, -1, 0) * -MirrorItemsRotationAngle,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Background",
			ImageWidth = 80,
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			ImageHeight = 22,
			LocalPosition = Vector4(0, -12, 0),
			Color = Vector4(0.05, 0.06, 0.07, 0.3),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			Text = "ARMORY_STAT_TimePlayed",
			WidgetType = "Text",
			PixelsByCm = 8,
			IsLocalized = true,
			Label = "TimePlayed",
			Alignment = 0,
			FontSize = 30,
			LocalPosition = Vector4(-8, -8),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "TimePlayedVal",
			Alignment = 1,
			LocalPosition = Vector4(7, -8),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			Text = "ARMORY_STAT_TraveledDistance",
			WidgetType = "Text",
			PixelsByCm = 8,
			IsLocalized = true,
			Label = "TraveledDistance",
			Alignment = 0,
			FontSize = 30,
			LocalPosition = Vector4(-8, -14),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "TraveledDistanceVal",
			Alignment = 1,
			LocalPosition = Vector4(7, -14),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			Text = "ARMORY_STAT_TotalWin",
			WidgetType = "Text",
			PixelsByCm = 8,
			IsLocalized = true,
			Label = "TotalWin",
			Alignment = 0,
			FontSize = 30,
			LocalPosition = Vector4(-8, -20),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "TotalWinVal",
			Alignment = 1,
			LocalPosition = Vector4(7, -20),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	}
}
MirrorStatsBlockBWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "BlockB",
	LocalPosition = TransformCylindricToCartesianCoord(-MirrorItemsPositionAngle, MirrorItemsPositionDistance, -14),
	LocalAngle = Vector4(0, -1, 0) * -MirrorItemsRotationAngle,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Background",
			ImageWidth = 80,
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			ImageHeight = 16,
			LocalPosition = Vector4(0, -8, 0),
			Color = Vector4(0.05, 0.06, 0.07, 0.3),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			Text = "ARMORY_STAT_TotalKill",
			WidgetType = "Text",
			PixelsByCm = 8,
			IsLocalized = true,
			Label = "TotalKill",
			Alignment = 0,
			FontSize = 30,
			LocalPosition = Vector4(-8, -8),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "TotalKillVal",
			Alignment = 1,
			LocalPosition = Vector4(7, -8),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			Text = "ARMORY_STAT_TotalDeath",
			WidgetType = "Text",
			PixelsByCm = 8,
			IsLocalized = true,
			Label = "TotalDeath",
			Alignment = 0,
			FontSize = 30,
			LocalPosition = Vector4(-8, -14),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "TotalDeathVal",
			Alignment = 1,
			LocalPosition = Vector4(7, -14),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	}
}
MirrorStatsBlockCWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "BlockC",
	LocalPosition = TransformCylindricToCartesianCoord(-MirrorItemsPositionAngle, MirrorItemsPositionDistance, -35),
	LocalAngle = Vector4(0, -1, 0) * -MirrorItemsRotationAngle,
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Background",
			ImageWidth = 80,
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			ImageHeight = 50,
			LocalPosition = Vector4(0, -25, 0),
			Color = Vector4(0.05, 0.06, 0.07, 0.3),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "MedalIcon1",
			ImageWidth = 10,
			LocalPosition = Vector4(-36, -6, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 20,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalName1",
			Alignment = 0,
			IsLocalized = true,
			LocalPosition = Vector4(-31, -8),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(22, 10),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalVal1",
			Text = "0",
			Alignment = 1,
			LocalPosition = Vector4(-34, -9),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "MedalIcon2",
			ImageWidth = 10,
			LocalPosition = Vector4(-36, -15, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 20,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalName2",
			Alignment = 0,
			IsLocalized = true,
			LocalPosition = Vector4(-31, -17),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(22, 10),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalVal2",
			Text = "0",
			Alignment = 1,
			LocalPosition = Vector4(-34, -18),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "MedalIcon3",
			ImageWidth = 10,
			LocalPosition = Vector4(-36, -24, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 20,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalName3",
			Alignment = 0,
			IsLocalized = true,
			LocalPosition = Vector4(-31, -26),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(22, 10),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalVal3",
			Text = "0",
			Alignment = 1,
			LocalPosition = Vector4(-34, -27),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "MedalIcon4",
			ImageWidth = 10,
			LocalPosition = Vector4(-36, -34, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 20,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalName4",
			Alignment = 0,
			IsLocalized = true,
			LocalPosition = Vector4(-31, -36),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(22, 10),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalVal4",
			Text = "0",
			Alignment = 1,
			LocalPosition = Vector4(-34, -37),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "MedalIcon5",
			ImageWidth = 10,
			LocalPosition = Vector4(-36, -44, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 20,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalName5",
			Alignment = 0,
			IsLocalized = true,
			LocalPosition = Vector4(-31, -46),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(22, 10),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalVal5",
			Text = "0",
			Alignment = 1,
			LocalPosition = Vector4(-34, -47),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "MedalIcon6",
			ImageWidth = 10,
			LocalPosition = Vector4(5, -6, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 20,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalName6",
			Alignment = 0,
			IsLocalized = true,
			LocalPosition = Vector4(10, -8),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(22, 10),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalVal6",
			Text = "0",
			Alignment = 1,
			LocalPosition = Vector4(7, -9),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "MedalIcon7",
			ImageWidth = 10,
			LocalPosition = Vector4(5, -15, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 20,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalName7",
			Alignment = 0,
			IsLocalized = true,
			LocalPosition = Vector4(10, -17),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(22, 10),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalVal7",
			Text = "0",
			Alignment = 1,
			LocalPosition = Vector4(7, -18),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "MedalIcon8",
			ImageWidth = 10,
			LocalPosition = Vector4(5, -24, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 20,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalName8",
			Alignment = 0,
			IsLocalized = true,
			LocalPosition = Vector4(10, -26),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(22, 10),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalVal8",
			Text = "0",
			Alignment = 1,
			LocalPosition = Vector4(7, -27),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "MedalIcon9",
			ImageWidth = 10,
			LocalPosition = Vector4(5, -34, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 20,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalName9",
			Alignment = 0,
			IsLocalized = true,
			LocalPosition = Vector4(10, -36),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(22, 10),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalVal9",
			Text = "0",
			Alignment = 1,
			LocalPosition = Vector4(7, -37),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "MedalIcon10",
			ImageWidth = 10,
			LocalPosition = Vector4(5, -44, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 20,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalName10",
			Alignment = 0,
			IsLocalized = true,
			LocalPosition = Vector4(10, -46),
			LocalAngle = Vector4(),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(22, 10),
			AnchorRelativePositionFromBoxSize = Vector2(-1, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "MedalVal10",
			Text = "0",
			Alignment = 1,
			LocalPosition = Vector4(7, -47),
			LocalAngle = Vector4(),
			Color = MirrorItemsValueColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	}
}
MirrorStatsBlockCWidgetData.TweensData.SwitchOut = {
	Time = 1,
	Type = "Simple",
	Keys = {
		Alpha = {
			1,
			0,
			{
				"EaseInCubic"
			}
		}
	}
}
MirrorStatsBlockCWidgetData.TweensData.SwitchIn = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0.1,
			Type = "Simple"
		},
		{
			Time = 1,
			Type = "Simple",
			Keys = {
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
MirrorStatsBlockCWidgetData.TweensData.Loop = {
	Time = 3,
	Type = "Simple"
}
MirrorStatsFavoriteMapWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "FavoriteMap",
	LocalPosition = TransformCylindricToCartesianCoord(MirrorItemsPositionAngle, MirrorItemsPositionDistance, -82),
	LocalAngle = Vector4(0, -1, 0) * MirrorItemsRotationAngle,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "Background",
			LocalPosition = MirrorItemsBackgroundOffset,
			SubWidgets = {
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					Label = "Image",
					ImageWidth = 46,
					LocalPosition = Vector4(12, 0, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				},
				{
					WIDGET_HEADER,
					FontSize = 30,
					WidgetType = "Text",
					PixelsByCm = 8,
					Label = "Text",
					Alignment = 0,
					IsLocalized = true,
					LocalPosition = Vector4(20, -10),
					LocalAngle = Vector4(),
					Color = MirrorItemsValueColor,
					BoxSize = Vector2(60, 15),
					AnchorRelativePositionFromBoxSize = Vector2(0, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				}
			}
		},
		{
			WIDGET_HEADER,
			Text = "ARMORY_STAT_FavoriteMap",
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "Text",
			FontSize = 30,
			Alignment = 1,
			IsLocalized = true,
			LocalPosition = Vector4(-45, -5, 0),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	}
}
MirrorStatsFavoriteGadgetWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "FavoriteGadget",
	LocalPosition = TransformCylindricToCartesianCoord(MirrorItemsPositionAngle, MirrorItemsPositionDistance, 2),
	LocalAngle = Vector4(0, -1, 0) * MirrorItemsRotationAngle,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "Background",
			LocalPosition = MirrorItemsBackgroundOffset,
			SubWidgets = {
				{
					WIDGET_HEADER,
					IsVisibleInMirror = false,
					WidgetType = "Fbx",
					Label = "Fbx",
					LocalPosition = Vector4(10, 2),
					LocalScale = Vector4(0.8, 0.8, 0.8),
					AnchorAngle = EquipmentAnchorAngle,
					AnchorOffset = Vector4(1.5, 0.5, 0)
				}
			}
		},
		{
			WIDGET_HEADER,
			Text = "ARMORY_STAT_FavoriteGadget",
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "Text",
			FontSize = 30,
			Alignment = 1,
			IsLocalized = true,
			LocalPosition = Vector4(-45, -5, 0),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	}
}
MirrorStatsDeadliestWeaponWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "DeadliestWeapon",
	LocalPosition = TransformCylindricToCartesianCoord(MirrorItemsPositionAngle, MirrorItemsPositionDistance, -26),
	LocalAngle = Vector4(0, -1, 0) * MirrorItemsRotationAngle,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "Background",
			LocalPosition = MirrorItemsBackgroundOffset,
			SubWidgets = {
				{
					WIDGET_HEADER,
					IsVisibleInMirror = false,
					WidgetType = "Fbx",
					Label = "Fbx",
					LocalPosition = Vector4(10, 2),
					LocalScale = Vector4(0.7, 0.7, 0.7),
					AnchorAngle = EquipmentAnchorAngle,
					AnchorOffset = Vector4(-5, 0, 0)
				}
			}
		},
		{
			WIDGET_HEADER,
			Text = "ARMORY_STAT_DeadliestWeapon",
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "Text",
			FontSize = 30,
			Alignment = 1,
			IsLocalized = true,
			LocalPosition = Vector4(-45, -5, 0),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	}
}
MirrorStatsFavoriteFighterWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "FavoriteFighter",
	LocalPosition = TransformCylindricToCartesianCoord(MirrorItemsPositionAngle, MirrorItemsPositionDistance, -54),
	LocalAngle = Vector4(0, -1, 0) * MirrorItemsRotationAngle,
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "Background",
			LocalPosition = MirrorItemsBackgroundOffset,
			SubWidgets = {
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					Label = "Image",
					ImageWidth = 50,
					LocalPosition = Vector4(10, 0, 0),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				}
			}
		},
		{
			WIDGET_HEADER,
			Text = "ARMORY_STAT_FavoriteFighter",
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "Text",
			FontSize = 30,
			Alignment = 1,
			IsLocalized = true,
			LocalPosition = Vector4(-45, -5, 0),
			Color = MirrorItemsTextColor,
			BoxSize = Vector2(60, 15),
			AnchorRelativePositionFromBoxSize = Vector2(0, 0),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		}
	}
}
MirrorStatsWidgetData = {
	WIDGET_HEADER,
	Label = "Background",
	WidgetType = "Base",
	TweensData = {},
	SubWidgets = {
		MirrorStatsBlockAWidgetData,
		MirrorStatsBlockBWidgetData,
		MirrorStatsBlockCWidgetData,
		MirrorStatsFavoriteGadgetWidgetData,
		MirrorStatsDeadliestWeaponWidgetData,
		MirrorStatsFavoriteFighterWidgetData,
		MirrorStatsFavoriteMapWidgetData
	}
}
MirrorMenuData = {
	WIDGET_HEADER,
	Label = "MirrorPanel",
	WidgetType = "Base",
	SubWidgets = {
		{
			WidgetType = "Mirror",
			Label = "Mirror",
			UseCamera = true,
			LocalPosition = Vector4(0, -25, -130),
			SubWidgets = {
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					UseShaderName = "SimpleAdditive",
					Label = "MirrorBackground",
					TextureName = "./DATA/Assets/GPE/LobbyPod/MirrorGradient.png",
					LocalPosition = Vector4(0, 0, -1),
					LocalScale = Vector4(2, 2, 2),
					Color = Vector4(1, 1, 1, -0.01)
				}
			}
		},
		{
			WIDGET_HEADER,
			IsHiddenInFirstPersonView = true,
			WidgetType = "Image",
			ImageWidth = 5000,
			Label = "SubjectBackground",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			LocalPosition = Vector4(0, 0, 500),
			Color = Vector4(0, 0, 0, 1)
		}
	},
	TweensData = {}
}
MirrorMenuData.TweensData.Showing = {
	Time = 0.2,
	Type = "Simple",
	Keys = {
		Translate = {
			Vector4(0, -300),
			Vector4(),
			{
				"EaseOutCubic"
			}
		}
	},
	Tags = {
		Visible = true
	}
}
MirrorMenuData.TweensData.Hiding = {
	Time = 0.2,
	Type = "Simple",
	Keys = {
		Translate = {
			Vector4(),
			Vector4(0, -300),
			{
				"EaseInCubic"
			}
		}
	},
	TagsEnd = {
		Visible = false
	}
}
MirrorMenuData.TweensData.QuickShowing = {
	Time = 0.15,
	Type = "Simple",
	Keys = {
		Translate = {
			Vector4(0, -300),
			Vector4(),
			{
				"EaseOutCubic"
			}
		}
	},
	Tags = {
		Visible = true
	}
}
MirrorMenuData.TweensData.QuickHiding = {
	Time = 0.1,
	Type = "Simple",
	Keys = {
		Translate = {
			Vector4(),
			Vector4(0, -300),
			{
				"EaseInCubic"
			}
		}
	},
	TagsEnd = {
		Visible = false
	}
}
MirrorMenuData.TweensData.DefaultSetting = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.15,
			Element = "Mirror",
			Type = "Simple",
			Keys = {
				CameraLocalPosition = {
					Vector4(),
					Vector4(0, -40, -200),
					{
						"EaseOutCubic"
					}
				},
				CameraLocalAngle = {
					Vector4(),
					Vector4(),
					{
						"EaseOutCubic"
					}
				},
				CameraFocaleFactor = {
					1,
					0.2,
					{
						"EaseOutCubic"
					}
				},
				SetBottomLeft = {
					Vector2(),
					Vector2(-40, -80),
					{
						"EaseOutCubic"
					}
				},
				SetTopRight = {
					Vector2(),
					Vector2(40, 70),
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.15,
			Element = "Mirror/MirrorBackground",
			Type = "Simple",
			Keys = {
				Color = {
					Vector4(),
					Vector4(1, 1, 1, -0.01),
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
MirrorMenuData.TweensData.EquipmentSetting = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.15,
			Element = "Mirror",
			Type = "Simple",
			Keys = {
				CameraLocalPosition = {
					Vector4(),
					Vector4(0, 0, -150),
					{
						"EaseOutCubic"
					}
				},
				CameraLocalAngle = {
					Vector4(),
					Vector4(),
					{
						"EaseOutCubic"
					}
				},
				CameraFocaleFactor = {
					1,
					0.2,
					{
						"EaseOutCubic"
					}
				},
				SetBottomLeft = {
					Vector2(),
					Vector2(-100, -20),
					{
						"EaseOutCubic"
					}
				},
				SetTopRight = {
					Vector2(),
					Vector2(100, 70),
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.15,
			Element = "Mirror/MirrorBackground",
			Type = "Simple",
			Keys = {
				Color = {
					Vector4(),
					Vector4(1, 1, 1, -0.01),
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
MirrorMenuData.TweensData.HelmetPlugSetting = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.15,
			Element = "Mirror",
			Type = "Simple",
			Keys = {
				CameraLocalPosition = {
					Vector4(),
					Vector4(-85, 0, -60),
					{
						"EaseOutCubic"
					}
				},
				CameraLocalAngle = {
					Vector4(),
					Vector4(0, 0.4),
					{
						"EaseOutCubic"
					}
				},
				CameraFocaleFactor = {
					1,
					0.2,
					{
						"EaseOutCubic"
					}
				},
				SetBottomLeft = {
					Vector2(),
					Vector2(-60, -20),
					{
						"EaseOutCubic"
					}
				},
				SetTopRight = {
					Vector2(),
					Vector2(60, 70),
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.15,
			Element = "Mirror/MirrorBackground",
			Type = "Simple",
			Keys = {
				Color = {
					Vector4(),
					Vector4(1, 1, 1, -0.01),
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
MirrorMenuData.TweensData.StatSetting = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.15,
			Element = "Mirror",
			Type = "Simple",
			Keys = {
				CameraLocalPosition = {
					Vector4(),
					Vector4(0, -40, -200),
					{
						"EaseOutCubic"
					}
				},
				CameraLocalAngle = {
					Vector4(),
					Vector4(),
					{
						"EaseOutCubic"
					}
				},
				CameraFocaleFactor = {
					1,
					0.2,
					{
						"EaseOutCubic"
					}
				},
				SetBottomLeft = {
					Vector2(),
					Vector2(-40, -80),
					{
						"EaseOutCubic"
					}
				},
				SetTopRight = {
					Vector2(),
					Vector2(40, 70),
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.15,
			Element = "Mirror/MirrorBackground",
			Type = "Simple",
			Keys = {
				Color = {
					Vector4(),
					Vector4(1, 1, 1, -0.01),
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
local angle = Vector4(0, math.pi * 0.25)
local pos = _FFILocalFuncs[125](angle) * Vector4(0, 0, -550) + Vector4(0, -155, 0)
MirrorMenuData.TweensData.CharacterSetting = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.15,
			Element = "Mirror",
			Type = "Simple",
			Keys = {
				CameraLocalPosition = {
					Vector4(),
					pos,
					{
						"EaseOutCubic"
					}
				},
				CameraLocalAngle = {
					Vector4(),
					angle,
					{
						"EaseOutCubic"
					}
				},
				CameraFocaleFactor = {
					1,
					0.4,
					{
						"EaseOutCubic"
					}
				},
				SetBottomLeft = {
					Vector2(),
					Vector2(-60, -80),
					{
						"EaseOutCubic"
					}
				},
				SetTopRight = {
					Vector2(),
					Vector2(60, 70),
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.15,
			Element = "Mirror/MirrorBackground",
			Type = "Simple",
			Keys = {
				Color = {
					Vector4(),
					Vector4(1, 1, 1, -0.01),
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
MirrorMenuData.TweensData.WeaponsCustoSetting = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.15,
			Element = "Mirror",
			Type = "Simple",
			Keys = {
				CameraLocalPosition = {
					Vector4(),
					Vector4(0, -265, -100),
					{
						"EaseOutCubic"
					}
				},
				CameraLocalAngle = {
					Vector4(),
					Vector4(),
					{
						"EaseOutCubic"
					}
				},
				CameraFocaleFactor = {
					1,
					0.2,
					{
						"EaseOutCubic"
					}
				},
				SetBottomLeft = {
					Vector2(),
					Vector2(-60, -30),
					{
						"EaseOutCubic"
					}
				},
				SetTopRight = {
					Vector2(),
					Vector2(60, 60),
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.15,
			Element = "Mirror/MirrorBackground",
			Type = "Simple",
			Keys = {
				Color = {
					Vector4(),
					Vector4(1, 1, 1, -0.02),
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
local tweenDurationScale = 1
local tweenDelay = 0.15 * tweenDurationScale
local tweenDuration = 0.4 * tweenDurationScale
local leftTweenKeys = {
	RotateTA = {
		Vector4(0, math.pi * 0.25),
		Vector4(),
		{
			"EaseOutBack"
		}
	}
}
local rightTweenKeys = {
	RotateTA = {
		Vector4(0, -math.pi * 0.25),
		Vector4(),
		{
			"EaseOutBack"
		}
	}
}
MirrorStatsWidgetData.TweensData.Showing = {
	Type = "Multiple",
	Tweens = {
		{
			Element = "BlockA",
			Type = "Sequence",
			Tweens = {
				{
					Time = 0,
					Tags = {
						Visible = false
					}
				},
				{
					Type = "Simple",
					Time = tweenDuration,
					Keys = leftTweenKeys,
					Tags = {
						Visible = true
					}
				}
			}
		},
		{
			Element = "BlockB",
			Type = "Sequence",
			Tweens = {
				{
					Time = tweenDelay * 1,
					Tags = {
						Visible = false
					}
				},
				{
					Type = "Simple",
					Time = tweenDuration,
					Keys = leftTweenKeys,
					Tags = {
						Visible = true
					}
				}
			}
		},
		{
			Element = "BlockC",
			Type = "Sequence",
			Tweens = {
				{
					Time = tweenDelay * 2,
					Tags = {
						Visible = false
					}
				},
				{
					Type = "Simple",
					Time = tweenDuration,
					Keys = leftTweenKeys,
					Tags = {
						Visible = true
					}
				}
			}
		},
		{
			Element = "FavoriteGadget",
			Type = "Sequence",
			Tweens = {
				{
					Time = tweenDelay * 3,
					Tags = {
						Visible = false
					}
				},
				{
					Type = "Simple",
					Time = tweenDuration,
					Keys = rightTweenKeys,
					Tags = {
						Visible = true
					}
				}
			}
		},
		{
			Element = "DeadliestWeapon",
			Type = "Sequence",
			Tweens = {
				{
					Time = tweenDelay * 4,
					Tags = {
						Visible = false
					}
				},
				{
					Type = "Simple",
					Time = tweenDuration,
					Keys = rightTweenKeys,
					Tags = {
						Visible = true
					}
				}
			}
		},
		{
			Element = "FavoriteFighter",
			Type = "Sequence",
			Tweens = {
				{
					Time = tweenDelay * 5,
					Tags = {
						Visible = false
					}
				},
				{
					Type = "Simple",
					Time = tweenDuration,
					Keys = rightTweenKeys,
					Tags = {
						Visible = true
					}
				}
			}
		},
		{
			Element = "FavoriteMap",
			Type = "Sequence",
			Tweens = {
				{
					Time = tweenDelay * 6,
					Tags = {
						Visible = false
					}
				},
				{
					Type = "Simple",
					Time = tweenDuration,
					Keys = rightTweenKeys,
					Tags = {
						Visible = true
					}
				}
			}
		}
	}
}

return {
	CapsuleBackgroundWidgetData = CapsuleBackgroundWidgetData,
	LockerRoomBackgroundWidgetData = LockerRoomBackgroundWidgetData,
	PanelTitleWidgetData = PanelTitleWidgetData,
	ContextHelpersWidgetData = ContextHelpersWidgetData,
	MirrorMenuData = MirrorMenuData,
	CoinsCounterWidgetData = CoinsCounterWidgetData,
	PlayerSpeakersWidgetData = PlayerSpeakersWidgetData,
	LeftUpSlotHelperWidgetData = LeftUpSlotHelperWidgetData,
	RightUpSlotHelperWidgetData = RightUpSlotHelperWidgetData,
	CharacterSelectedWidgetData = CharacterSelectedWidgetData,
	MirrorStatsWidgetData = MirrorStatsWidgetData,
	HomePanelWidgetData = HomePanelWidgetData,
	EquipmentSkinSelectedWidgetData = EquipmentSkinSelectedWidgetData,
	EquipmentMenuWidgetData = EquipmentMenuWidgetData,
	CharacterMenuWidgetData = CharacterMenuWidgetData,
	CardMenuWidgetData = CardMenuWidgetData,
	CharacterCustoMenuWidgetData = CharacterCustoMenuWidgetData,
	EquipmentsCustoMenuWidgetData = EquipmentsCustoMenuWidgetData,
	CharacterPlugMenuWidgetData = CharacterPlugMenuWidgetData
}
