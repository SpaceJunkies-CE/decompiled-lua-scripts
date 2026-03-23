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

USE_TEAM_BANNER = true

function Font_ColorToTagString(color)
	local numToHex = {
		"0",
		"1",
		"2",
		"3",
		"4",
		"5",
		"6",
		"7",
		"8",
		"9",
		"A",
		"B",
		"C",
		"D",
		"E",
		"F"
	}
	local tag = "##C" .. numToHex[math.floor(15 * color.x) + 1] .. numToHex[math.floor(15 * color.y) + 1] .. numToHex[math.floor(15 * color.z) + 1]

	return tag
end

CommonSelfIllum = 0.01
CommonUITransparency = true
CommonUITransparencyGamma = 1.5
CommonUseVRCameraCorrection = false
ReasonXPWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "ReasonXP",
	LocalPosition = Vector4(0, 13, 0),
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "Text",
			OutlineSize = 0,
			FontSize = 30,
			Text = "#XpName " .. Font_ColorToTagString(Vector4(255, 127, 0, 255) / 255) .. "##S120 +#XpCount XP",
			LocalPosition = Vector4(0, 0),
			BoxSize = Vector2(120, 10),
			Alignment = TEXT_ALIGN_CENTER,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		}
	}
}
BarXPWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "BarXP",
	LocalPosition = Vector4(0, 0, 0),
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			Text = "#XpCount XP",
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "XpReward",
			OutlineSize = 0,
			IsLocalized = false,
			FontSize = 26,
			LocalPosition = Vector4(0, -9),
			BoxSize = Vector2(50, 20),
			Alignment = TEXT_ALIGN_CENTER,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		},
		{
			WIDGET_HEADER,
			WidgetType = "Gauge",
			Label = "Gauge",
			Ratio = 0.6,
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			ChunkCount = 10,
			ImageWidth = 150,
			Thickness = 0.05,
			LocalPosition = Vector4(0, -1, 0),
			MainColor = Vector4(255, 127, 0, 255) / 255,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "CurrentLevel",
			OutlineSize = 0,
			Alignment = 0,
			LocalPosition = Vector4(-50, 3),
			BoxSize = Vector2(50, 50),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		},
		{
			WIDGET_HEADER,
			FontSize = 30,
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "NextLevel",
			OutlineSize = 0,
			Alignment = 1,
			LocalPosition = Vector4(50, 3),
			BoxSize = Vector2(50, 50),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		},
		{
			WIDGET_HEADER,
			FontSize = 26,
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "XpInLevel",
			OutlineSize = 0,
			Alignment = 1,
			LocalPosition = Vector4(50, -12),
			BoxSize = Vector2(50, 20),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		},
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "FullBar",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			IsVisible = false,
			ImageWidth = 100,
			ImageHeight = 15,
			LocalPosition = Vector4(0, 0, 0),
			Color = Vector4(1, 1, 1, 0.75),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		}
	}
}
ReachedLevelWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "ReachedLevel",
	LocalPosition = Vector4(0, -20, 0),
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Background",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			ImageWidth = 150,
			ImageHeight = 14,
			LocalPosition = Vector4(0, 40, 0),
			Color = Vector4(0.05, 0.06, 0.07, 0.8),
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		},
		{
			WIDGET_HEADER,
			Text = "PROGRESSION_ReachedLevel",
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "Text",
			OutlineSize = 0,
			IsLocalized = true,
			FontSize = 45,
			Color = Vector4(255, 127, 0, 255) / 255,
			LocalPosition = Vector4(0, 40),
			BoxSize = Vector2(74, 10),
			Alignment = TEXT_ALIGN_CENTER,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		},
		{
			WIDGET_HEADER,
			FontSize = 300,
			WidgetType = "Text",
			Label = "Number",
			PixelsByCm = 6,
			OutlineSize = 0,
			Color = Vector4(255, 127, 0, 255) / 255,
			LocalPosition = Vector4(0, 42),
			BoxSize = Vector2(200, 200),
			Alignment = TEXT_ALIGN_CENTER,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		}
	}
}
LootBoxWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "LootBox",
	LocalPosition = Vector4(0, -37, 0),
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			WidgetType = "Image",
			Label = "Background",
			TextureName = "./DATA/Assets/TextureBank/Colours/10.png",
			ImageWidth = 150,
			ImageHeight = 14,
			LocalPosition = Vector4(0, 57, 0),
			Color = Vector4(255, 127, 0, 255) / 255,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		},
		{
			WIDGET_HEADER,
			Text = "PROGRESSION_LootBox",
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "Text",
			OutlineSize = 0,
			IsLocalized = true,
			FontSize = 45,
			Color = Vector4(0, 0, 0, 1),
			LocalPosition = Vector4(0, 57),
			BoxSize = Vector2(74, 10),
			Alignment = TEXT_ALIGN_CENTER,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		}
	}
}
CountdownWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Countdown",
	LocalPosition = Vector4(0, -55, 0),
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			FontSize = 50,
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "Text",
			OutlineSize = 0,
			LocalPosition = Vector4(0, -65),
			BoxSize = Vector2(300, 300),
			Alignment = TEXT_ALIGN_CENTER,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			UseVRCameraCorrection = CommonUseVRCameraCorrection
		}
	}
}
RewardWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	LocalPosition = Vector4(0, -75, -250),
	TweensData = {},
	SubWidgets = {
		ReasonXPWidgetData,
		BarXPWidgetData,
		ReachedLevelWidgetData,
		LootBoxWidgetData,
		CountdownWidgetData
	}
}
LootBoxFbxWidgetData = {
	WIDGET_HEADER,
	FbxPath = ".\\DATA\\Assets\\GPE\\LootBox\\LootBoxs.FBX",
	WidgetType = "Fbx",
	AnchorScale = 0.25,
	AnchorAngle = Vector4(-math.pi * 0.5),
	HiddenObjectIndexOrNames = {
		"Lootbox2_Core",
		"Lootbox2_Core001",
		"Lootbox4_Core",
		"Lootbox4_Core001",
		"Lootbox4_Core002",
		"Lootbox4_Core003"
	}
}
LootBoxBase1WidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Box1",
	IsVisible = false,
	SubWidgets = {
		LootBoxFbxWidgetData
	},
	TweensData = {},
	LocalPosition = Vector4(-1, 0, 80),
	LocalAngle = Vector4(0, -30, 0)
}
LootBoxBase2WidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Box2",
	IsVisible = false,
	SubWidgets = {
		LootBoxFbxWidgetData
	},
	TweensData = {},
	LocalPosition = Vector4(-60, 0, 10),
	LocalAngle = Vector4(0, 10, 0)
}
LootBoxBase3WidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Box3",
	IsVisible = false,
	SubWidgets = {
		LootBoxFbxWidgetData
	},
	TweensData = {},
	LocalPosition = Vector4(30, 0, -40),
	LocalAngle = Vector4(0, 20, 0)
}
LootBoxBase4WidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "Box4",
	IsVisible = false,
	SubWidgets = {
		LootBoxFbxWidgetData
	},
	TweensData = {},
	LocalPosition = Vector4(80, 0, 40),
	LocalAngle = Vector4(0, -35, 0)
}
LootBoxWorldWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	Label = "LootBoxWorld",
	LocalPosition = Vector4(0, -190, -290),
	SubWidgets = {
		LootBoxBase1WidgetData,
		LootBoxBase2WidgetData,
		LootBoxBase3WidgetData,
		LootBoxBase4WidgetData
	},
	TweensData = {}
}
local lootBoxTweenShow = {
	Time = 1,
	Tags = {
		Visible = true
	},
	Keys = {
		Translate = {
			Vector4(0, 300),
			Vector4(),
			{
				"EaseOutBounce"
			}
		}
	}
}
local lootBoxTweenHide = {
	Time = 0.5,
	TagsEnd = {
		Visible = false
	},
	Keys = {
		Translate = {
			Vector4(),
			Vector4(0, -300),
			{
				"EaseInCubic"
			}
		}
	}
}
LootBoxBase1WidgetData.TweensData.Show = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0,
			Tags = {
				Visible = false
			}
		},
		lootBoxTweenShow,
		{
			Time = 0.9
		},
		lootBoxTweenHide
	}
}
LootBoxBase2WidgetData.TweensData.Show = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0.25,
			Tags = {
				Visible = false
			}
		},
		lootBoxTweenShow,
		{
			Time = 0.9
		},
		lootBoxTweenHide
	}
}
LootBoxBase3WidgetData.TweensData.Show = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0.5,
			Tags = {
				Visible = false
			}
		},
		lootBoxTweenShow,
		{
			Time = 0.8
		},
		lootBoxTweenHide
	}
}
LootBoxBase4WidgetData.TweensData.Show = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0.75,
			Tags = {
				Visible = false
			}
		},
		lootBoxTweenShow,
		{
			Time = 0.7
		},
		lootBoxTweenHide
	}
}
LootBoxWorldWidgetData.TweensData.Hide = {
	Type = "Sequence",
	Tweens = {}
}
TeamBannerWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Fbx",
	Label = "TeamBanner",
	PreUITransparency = true,
	FbxPath = ".\\DATA\\Assets\\GPE\\LobbyPod\\WinnerPlaneAnimated.FBX",
	LocalPosition = Vector4(0, 0, 0),
	UseShaderNames = {
		{
			Name = "AdditiveUI"
		}
	},
	Color = Vector4(0.2, 0.4, 0.8, 1) * 7,
	TweensData = {}
}
TeamBannerWidgetData.TweensData.Neutral = {
	Time = 0.25,
	Keys = {
		TeamColor = {
			Vector4(),
			Vector4(1, 1, 1, 1),
			{
				"EaseInOutCubic"
			}
		}
	}
}
TeamBannerWidgetData.TweensData.Pulse = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0.25
		},
		{
			Time = 2,
			Keys = {
				TeamAlpha = {
					1,
					5,
					{
						"EaseOutElastic"
					}
				}
			}
		}
	}
}
TeamBannerWidgetData.TweensData.Fade = {
	Time = 0.5,
	Keys = {
		Alpha = {
			1,
			1,
			{
				"EaseOnePulse",
				-0.75,
				0.25
			}
		}
	}
}
MainWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	LocalPosition = Vector4(0, 0, 0),
	SubWidgets = {
		TeamBannerWidgetData,
		{
			WIDGET_HEADER,
			WidgetType = "Base",
			Label = "PlayerSlots",
			LocalPosition = Vector4(0, -210, -420)
		},
		LootBoxWorldWidgetData
	},
	TweensData = {}
}
PlayerSlotLevelWidgetData = {
	WIDGET_HEADER,
	Label = "Level",
	WidgetType = "Base",
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			Text = "PROGRESSION_Level",
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "CurrLevel",
			IsLocalized = true,
			OutlineSize = 0,
			FontSize = 60,
			LocalPosition = Vector4(0, 190, 20),
			BoxSize = Vector2(80, 25),
			Alignment = TEXT_ALIGN_CENTER,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			SubWidgets = {
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					ImageWidth = 12,
					Label = "UpIcon",
					TextureName = ".\\DATA\\Assets\\UI\\LevelUpIcon.png",
					LocalPosition = Vector4(10, -1),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				}
			}
		}
	}
}
PlayerSlotWidgetData = {
	WIDGET_HEADER,
	WidgetType = "Base",
	TweensData = {},
	SubWidgets = {
		{
			WIDGET_HEADER,
			IsVisibleInMirror = true,
			WidgetType = "Puppet",
			Label = "Puppet",
			SimulateSpeedOnSourcePlayer = true,
			AnchorAngle = Vector4(-math.pi * 0.5),
			LocalPosition = Vector4(0, 0),
			PlugIDs = {}
		},
		{
			WIDGET_HEADER,
			FontSize = 50,
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "Name",
			OutlineSize = 15,
			LocalPosition = Vector4(0, 202, 20),
			BoxSize = Vector2(80, 20),
			Alignment = TEXT_ALIGN_CENTER,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma,
			SubWidgets = {
				{
					WIDGET_HEADER,
					WidgetType = "Image",
					Label = "Speaker",
					ImageWidth = 24,
					LocalPosition = Vector4(0, 12.5),
					SelfIllum = CommonSelfIllum,
					UITransparency = CommonUITransparency,
					UITransparencyGamma = CommonUITransparencyGamma
				}
			}
		},
		{
			WIDGET_HEADER,
			Text = "INTEL_Winner",
			WidgetType = "Text",
			PixelsByCm = 6,
			Label = "Winner",
			OutlineSize = 15,
			FontSize = 50,
			IsLocalized = true,
			LocalPosition = Vector4(0, 190, 20),
			BoxSize = Vector2(80, 20),
			Alignment = TEXT_ALIGN_CENTER,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			FontSize = 100,
			WidgetType = "Text",
			PixelsByCm = 8,
			Label = "Rank",
			OutlineSize = 15,
			LocalPosition = Vector4(0, -25, 20),
			BoxSize = Vector2(100, 50),
			Alignment = TEXT_ALIGN_CENTER,
			SelfIllum = CommonSelfIllum,
			UITransparency = CommonUITransparency,
			UITransparencyGamma = CommonUITransparencyGamma
		},
		{
			WIDGET_HEADER,
			WidgetType = "Fbx",
			PreUITransparency = true,
			FbxPath = ".\\DATA\\Assets\\GPE\\LobbyPod\\playercircle.FBX",
			Label = "Circle",
			LocalPosition = Vector4(0, -25, 20),
			UseShaderNames = {
				{
					Name = "AdditiveUI"
				}
			}
		},
		PlayerSlotLevelWidgetData
	}
}
RewardWidgetData.TweensData.Open = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0
		},
		{
			Time = 0.3,
			Keys = {
				Scale = {
					0,
					1,
					{
						"EaseOutBack"
					}
				}
			}
		}
	}
}
RewardWidgetData.TweensData.Hide = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.1,
			Element = "ReasonXP",
			Keys = {
				Alpha = {
					1,
					0,
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.1,
			Element = "BarXP",
			Keys = {
				Alpha = {
					1,
					0,
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.1,
			Element = "ReachedLevel",
			Keys = {
				Alpha = {
					1,
					0,
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.1,
			Element = "LootBox",
			Keys = {
				Alpha = {
					1,
					0,
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
RewardWidgetData.TweensData.Close = {
	Time = 0.1,
	Keys = {
		A = {
			1,
			0,
			{
				"EaseInCubic"
			}
		}
	}
}
BarXPWidgetData.TweensData.Filling = {
	Time = 10,
	Element = "Gauge",
	Keys = {
		Ratio = {
			0,
			1
		}
	}
}
BarXPWidgetData.TweensData.Full = {
	Time = 0.25,
	Element = "FullBar",
	Tags = {
		Visible = true
	},
	TagsEnd = {
		Visible = false
	},
	Keys = {
		ScaleAxis = {
			Vector4(2.2, 1.2, 1),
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
				0.6,
				0.1
			}
		}
	}
}
BarXPWidgetData.TweensData.HideLevel = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 1,
			Element = "CurrentLevel",
			Keys = {
				Alpha = {
					1,
					0,
					{
						"EaseInCubic"
					}
				}
			}
		},
		{
			Time = 1,
			Element = "NextLevel",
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
	}
}
ReasonXPWidgetData.TweensData.SwitchOut = {
	Time = 0.25,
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
ReasonXPWidgetData.TweensData.SwitchIn = {
	Time = 0.25,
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
}
ReachedLevelWidgetData.TweensData.Intro = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.5,
			Keys = {
				Scale = {
					0,
					1,
					{
						"EaseOutQuart",
						10
					}
				}
			}
		},
		{
			Time = 0.75,
			Element = "Number",
			Keys = {
				Scale = {
					0,
					2,
					{
						"EaseOutQuart",
						8
					}
				},
				Alpha = {
					0.35,
					0
				}
			}
		}
	}
}
ReachedLevelWidgetData.TweensData.Main = {
	Time = 0.5
}
ReachedLevelWidgetData.TweensData.Outro = {
	Time = 0.25,
	Element = "Number",
	Keys = {
		Alpha = {
			0,
			0,
			{
				"EaseOutExpo"
			}
		}
	}
}
LootBoxWidgetData.TweensData.Intro = {
	Time = 0.25,
	Keys = {
		Scale = {
			0,
			1,
			{
				"EaseOutQuart",
				8
			}
		}
	}
}
LootBoxWidgetData.TweensData.Main = {
	Time = 0.5
}
LootBoxWidgetData.TweensData.Outro = {
	Time = 1.5
}
CountdownWidgetData.TweensData.Intro = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0,
			Tags = {
				Visible = false
			}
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
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
RewardWidgetData.TweensData.HideXP = {
	Type = "Multiple",
	Tweens = {
		{
			Element = "ReasonXP",
			Time = 0.1,
			TagsEnd = {
				Visible = false
			},
			Keys = {
				Alpha = {
					1,
					0,
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Element = "BarXP",
			Time = 0.1,
			TagsEnd = {
				Visible = false
			},
			Keys = {
				Alpha = {
					1,
					0,
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Element = "ReachedLevel",
			Time = 0.1,
			TagsEnd = {
				Visible = false
			},
			Keys = {
				Alpha = {
					1,
					0,
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
local backgroundPosition = Vector4(0, 0, -250)
local advancedPosition = Vector4(0, 0, not USE_TEAM_BANNER and 100 or 0)
local foregroundPosition = Vector4(-110, -10, 200)
local foregroundAngle = Vector4(0, math.pi * 0.2, 0)
local backgroundSelfIllum = -1
local backgroundAlpha = 0.1
PlayerSlotWidgetData.TweensData.WinnerShow = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0.25
		},
		{
			Time = 0.5,
			Element = "Winner",
			Tags = {
				Visible = true
			},
			Keys = {
				Scale = {
					0,
					1.2,
					{
						"EaseOutElastic",
						5
					}
				}
			}
		}
	}
}
PlayerSlotWidgetData.TweensData.WinnerHide = {
	Time = 0.25,
	Element = "Winner",
	TagsOut = {
		Visible = false
	},
	Keys = {
		Alpha = {
			1,
			0,
			{
				"EaseOutCubic"
			}
		}
	}
}
PlayerSlotWidgetData.TweensData.RankHide = {
	Time = 0.25,
	Element = "Rank",
	TagsOut = {
		Visible = false
	},
	Keys = {
		Alpha = {
			1,
			0,
			{
				"EaseOutCubic"
			}
		}
	}
}
PlayerSlotLevelWidgetData.TweensData.LevelShow = {
	Time = 0.25,
	Tags = {
		Visible = true
	},
	Keys = {
		Alpha = {
			0,
			1,
			{
				"EaseInCubic"
			}
		}
	}
}
PlayerSlotLevelWidgetData.TweensData.LevelUp = {
	Time = 0.75,
	Element = "CurrLevel",
	Keys = {
		Scale = {
			0,
			1,
			{
				"EaseOutElastic",
				2
			}
		}
	}
}
PlayerSlotWidgetData.TweensData.GoToAdvancedFromIdle = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.5,
			Keys = {
				Translate = {
					Vector4(),
					advancedPosition,
					{
						"EaseInOutCubic"
					}
				}
			}
		}
	}
}
PlayerSlotWidgetData.TweensData.GoToBackgroundFromIdle = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.5,
			Keys = {
				Translate = {
					Vector4(),
					backgroundPosition,
					{
						"EaseInOutCubic"
					}
				}
			}
		},
		{
			Time = 0.4,
			Keys = {
				Alpha = {
					1,
					backgroundAlpha,
					{
						"EaseInOutCubic"
					}
				}
			}
		},
		{
			Time = 0.4,
			Element = "Puppet",
			Keys = {
				["SetFbxVector/" .. tostring(3) .. "/"] = {
					Vector4(),
					Vector4(0, 0, 0, backgroundSelfIllum),
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.4,
			Element = "Puppet",
			Keys = {
				["SetFbxVector/" .. tostring(4) .. "/"] = {
					Vector4(1, 1, 1, 1),
					Vector4(0, 0, 0, 0),
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
PlayerSlotWidgetData.TweensData.GoToBackgroundFromAdvanced = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.5,
			Keys = {
				Translate = {
					advancedPosition,
					backgroundPosition,
					{
						"EaseInOutCubic"
					}
				}
			}
		},
		{
			Time = 0.4,
			Keys = {
				Alpha = {
					1,
					backgroundAlpha,
					{
						"EaseInOutCubic"
					}
				}
			}
		},
		{
			Time = 0.4,
			Element = "Puppet",
			Keys = {
				["SetFbxVector/" .. tostring(3) .. "/"] = {
					Vector4(),
					Vector4(0, 0, 0, backgroundSelfIllum),
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.4,
			Element = "Puppet",
			Keys = {
				["SetFbxVector/" .. tostring(4) .. "/"] = {
					Vector4(1, 1, 1, 1),
					Vector4(0, 0, 0, 0),
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
PlayerSlotWidgetData.TweensData.GoToForgroundFromAdvanced = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.5,
			Keys = {
				Translate = {
					advancedPosition,
					foregroundPosition,
					{
						"EaseInOutCubic"
					}
				}
			}
		},
		{
			Type = "Sequence",
			Tweens = {
				{
					Time = 0.5,
					Keys = {
						RotateA = {
							Vector4(),
							foregroundAngle,
							{
								"EaseInOutCubic"
							}
						}
					}
				}
			}
		}
	}
}
PlayerSlotWidgetData.TweensData.GoToForgroundFromIdle = {
	Time = 0.5,
	Keys = {
		Translate = {
			Vector4(),
			foregroundPosition,
			{
				"EaseInOutCubic"
			}
		},
		RotateA = {
			Vector4(),
			foregroundAngle,
			{
				"EaseInOutCubic"
			}
		}
	}
}
PlayerSlotWidgetData.TweensData.GoToIdleFromBackground = {
	Type = "Multiple",
	Tweens = {
		{
			Time = 0.5,
			Keys = {
				Translate = {
					backgroundPosition,
					Vector4(),
					{
						"EaseInOutCubic"
					}
				}
			}
		},
		{
			Time = 0.4,
			Keys = {
				Alpha = {
					backgroundAlpha,
					1,
					{
						"EaseInOutCubic"
					}
				}
			}
		},
		{
			Time = 0.4,
			Element = "Puppet",
			Keys = {
				["SetFbxVector/" .. tostring(3) .. "/"] = {
					Vector4(0, 0, 0, backgroundSelfIllum),
					Vector4(),
					{
						"EaseOutCubic"
					}
				}
			}
		},
		{
			Time = 0.4,
			Element = "Puppet",
			Keys = {
				["SetFbxVector/" .. tostring(4) .. "/"] = {
					Vector4(0, 0, 0, 0),
					Vector4(1, 1, 1, 1),
					{
						"EaseOutCubic"
					}
				}
			}
		}
	}
}
PlayerSlotWidgetData.TweensData.GoToIdleFromForground = {
	Time = 0.5,
	Keys = {
		Translate = {
			foregroundPosition,
			Vector4(),
			{
				"EaseInOutCubic"
			}
		},
		RotateA = {
			foregroundAngle,
			Vector4(),
			{
				"EaseInOutCubic"
			}
		}
	}
}

return {
	RewardWidgetData = RewardWidgetData,
	MainWidgetData = MainWidgetData,
	PlayerSlotWidgetData = PlayerSlotWidgetData
}
