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

return {
	DbDescriptor = {
		SortType = "IsDbElementBeforeByShopInfo",
		NeedShopInfo = true,
		CheckVersion = true
	},
	DbElements = {
		{
			CharacterLowResFBX = "./DATA/Assets/Characters/JUGGERNAUTS_Tin/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/JUGGERNAUTS_Tin/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_1",
			Name = "JUGGERNAUTS_TIN",
			CharacterTPL = "CharacterJuggernaught_TIN",
			HelmetTPL = "Player_Equipment/HelmetJuggernauts_TIN",
			CharacterFBX = "./DATA/Assets/Characters/JUGGERNAUTS_Tin/Character.MFBX",
			DbElementTags = {
				Release = true,
				SkipFromDemo = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/JUGGERNAUTS_Tin/LowRes/Color/JTI_GREY_Character_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_BLUE_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_RED_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREEN_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_YEL_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_PINK_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREY_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREY_Character_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUGGERNAUTS_Tin/LowRes/Color/JTI_GREY_Gloves_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_BLUE_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_RED_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREEN_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_YEL_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_PINK_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREY_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREY_Gloves_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUGGERNAUTS_Tin/LowRes/Color/JTI_GREY_Jetpack_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_BLUE_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_RED_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREEN_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_YEL_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_PINK_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_WHITE_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREY_Jetpack_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUGGERNAUTS_Tin/LowRes/Color/JTI_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_YEL_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREY_Helmet_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/JUGGERNAUTS_Tin/LowRes/Color/JTI_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_YEL_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Tin/Color/JTI_GREY_Helmet_BaseColor.png"
					}
				}
			}
		},
		{
			CharacterLowResFBX = "./DATA/Assets/Characters/JUGGERNAUTS_Cold/Character_LowRes.fbx",
			CharacterTPL = "CharacterJuggernaught_COLD",
			HelmetFBX = "./DATA/Assets/Characters/JUGGERNAUTS_Cold/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_2",
			Name = "JUGGERNAUTS_COLD",
			HelmetTPL = "Player_Equipment/HelmetJuggernauts_COLD",
			CharacterFBX = "./DATA/Assets/Characters/JUGGERNAUTS_Cold/Character.MFBX",
			CharacterTextureReferentialOffset = Vector2(-0.05, 0),
			DbElementTags = {
				Release = true,
				SkipFromDemo = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/JUGGERNAUTS_Cold/LowRes/Color/JGC_GREY_Character_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_BLUE_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_RED_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREEN_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_YELLOW_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_PINK_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREY_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREY_Character_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUGGERNAUTS_Cold/LowRes/Color/JGC_GREY_Gloves_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_BLUE_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_RED_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREEN_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_YELLOW_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_PINK_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREY_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREY_Gloves_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUGGERNAUTS_Cold/LowRes/Color/JGC_GREY_Jetpack_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_BLUE_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_RED_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREEN_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_YELLOW_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_PINK_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREY_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREY_Jetpack_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUGGERNAUTS_Cold/LowRes/Color/JGC_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_YELLOW_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREY_Helmet_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/JUGGERNAUTS_Cold/LowRes/Color/JGC_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_YELLOW_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/JUGGERNAUTS_Cold/Color/JGC_GREY_Helmet_BaseColor.png"
					}
				}
			}
		},
		{
			CharacterLowResFBX = "./DATA/Assets/Characters/KESSLER/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/KESSLER/helmet_solo.FBX",
			NameLocID = "CHARACTER_NAME_3",
			Name = "KESSLER",
			CharacterTPL = "CharacterKessler",
			HelmetTPL = "Player_Equipment/HelmetKessler",
			CharacterFBX = "./DATA/Assets/Characters/KESSLER/Character.MFBX",
			DbElementTags = {
				Release = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/KESSLER/LowRes/Color/KES_GREY_Character_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER/Color/KES_BLUE_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_RED_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREEN_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_YEL_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_PINK_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREY_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREY_Character_BaseColor.png"
					},
					["./DATA/Assets/Characters/KESSLER/LowRes/Color/KES_GREY_Gloves_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER/Color/KES_BLUE_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_RED_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREEN_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_YEL_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_PINK_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREY_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREY_Gloves_BaseColor.png"
					},
					["./DATA/Assets/Characters/KESSLER/LowRes/Color/KES_GREY_Jetpack_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER/Color/KES_BLUE_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_RED_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREEN_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_YEL_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_PINK_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREY_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREY_Jetpack_BaseColor.png"
					},
					["./DATA/Assets/Characters/KESSLER/LowRes/Color/KES_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER/Color/KES_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_YEL_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREY_Helmet_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/KESSLER/LowRes/Color/KES_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER/Color/KES_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_YEL_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER/Color/KES_GREY_Helmet_BaseColor.png"
					}
				}
			}
		},
		{
			CharacterLowResFBX = "./DATA/Assets/Characters/KESSLER_Chrome/Character_LowRes.fbx",
			CharacterTPL = "CharacterKessler_Chrome",
			HelmetFBX = "./DATA/Assets/Characters/KESSLER_Chrome/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_4",
			Name = "KESSLERCHROME",
			HelmetTPL = "Player_Equipment/HelmetKesslerChrome",
			CharacterFBX = "./DATA/Assets/Characters/KESSLER_Chrome/Character.MFBX",
			CharacterTextureReferentialOffset = Vector2(-0.03, 0),
			DbElementTags = {
				Release = true,
				SkipFromDemo = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/KESSLER_Chrome/LowRes/Color/KCH_GREY_Character_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_BLUE_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_RED_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREEN_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_YEL_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_PINK_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREY_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREY_Character_BaseColor.png"
					},
					["./DATA/Assets/Characters/KESSLER_Chrome/LowRes/Color/KCH_GREY_Gloves_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_BLUE_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_RED_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREEN_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_YEL_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_PINK_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREY_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREY_Gloves_BaseColor.png"
					},
					["./DATA/Assets/Characters/KESSLER_Chrome/LowRes/Color/KCH_GREY_Jetpack_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_BLUE_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_RED_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREEN_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_YEL_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_PINK_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREY_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREY_Jetpack_BaseColor.png"
					},
					["./DATA/Assets/Characters/KESSLER_Chrome/LowRes/Color/KCH_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_YEL_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREY_Helmet_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/KESSLER_Chrome/LowRes/Color/KCH_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_YEL_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Chrome/Color/KCH_GREY_Helmet_BaseColor.png"
					}
				}
			}
		},
		[17] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/Juggernauts/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/Juggernauts/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_17",
			Name = "JUGGERNAUTS_LIGHTBULB",
			CharacterTPL = "CharacterJuggernaught",
			HelmetTPL = "Player_Equipment/HelmetJuggernauts",
			CharacterFBX = "./DATA/Assets/Characters/Juggernauts/Character.MFBX",
			DbElementTags = {
				Release = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/Juggernauts/LowRes/Color/JUG_GREY_Character_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/Juggernauts/Color/JUG_BLUE_Character_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_RED_Character_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREEN_Character_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_YEL_Character_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_PINK_Character_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Character_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Character_BaseColor.png"
					},
					["./DATA/Assets/Characters/Juggernauts/LowRes/Color/JUG_GREY_Gloves_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/Juggernauts/Color/JUG_BLUE_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_RED_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREEN_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_YEL_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_PINK_Character_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Gloves_BaseColor.png"
					},
					["./DATA/Assets/Characters/Juggernauts/LowRes/Color/JUG_GREY_Jetpack_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/Juggernauts/Color/JUG_BLUE_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_RED_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREEN_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_YEL_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_PINK_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Jetpack_BaseColor.png"
					},
					["./DATA/Assets/Characters/Juggernauts/LowRes/Color/JUG_GREY_Helmet_Glasse_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/Juggernauts/Color/JUG_BLUE_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_RED_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREEN_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_YEL_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_PINK_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Helmet_Glasse_BaseColor.png"
					},
					["./DATA/Assets/Characters/Juggernauts/LowRes/Color/JUG_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/Juggernauts/Color/JUG_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_YEL_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Helmet_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/Juggernauts/LowRes/Color/JUG_GREY_Helmet_Glasse_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/Juggernauts/Color/JUG_BLUE_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_RED_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREEN_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_YEL_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_PINK_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Helmet_Glasse_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Helmet_Glasse_BaseColor.png"
					},
					["./DATA/Assets/Characters/Juggernauts/LowRes/Color/JUG_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/Juggernauts/Color/JUG_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_YEL_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/Juggernauts/Color/JUG_GREY_Helmet_BaseColor.png"
					}
				}
			}
		},
		[5] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/KESSLER_Hotroad/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/KESSLER_Hotroad/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_5",
			Name = "KESSLERHOTROAD",
			CharacterTPL = "CharacterKessler_HotRoad",
			HelmetTPL = "Player_Equipment/HelmetKesslerHotRoad",
			CharacterFBX = "./DATA/Assets/Characters/KESSLER_Hotroad/Character.MFBX",
			DbElementTags = {
				Release = true,
				SkipFromDemo = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/KESSLER_Hotroad/LowRes/Color/KHR_GREY_Character_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_BLUE_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_RED_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREEN_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_YEL_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_PINK_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREY_Character_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREY_Character_BaseColor.png"
					},
					["./DATA/Assets/Characters/KESSLER_Hotroad/LowRes/Color/KHR_GREY_Gloves_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_BLUE_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_RED_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREEN_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_YEL_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_PINK_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREY_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREY_Gloves_BaseColor.png"
					},
					["./DATA/Assets/Characters/KESSLER_Hotroad/LowRes/Color/KHR_GREY_Jetpack_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_BLUE_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_RED_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREEN_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_YEL_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_PINK_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREY_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREY_Jetpack_BaseColor.png"
					},
					["./DATA/Assets/Characters/KESSLER_Hotroad/LowRes/Color/KHR_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_YEL_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREY_Helmet_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/KESSLER_Hotroad/LowRes/Color/KHR_GREY_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_BLUE_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_RED_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREEN_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_YEL_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_PINK_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREY_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/KESSLER_Hotroad/Color/KHR_GREY_Helmet_BaseColor.png"
					}
				}
			}
		},
		[6] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/CRAB/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/CRAB/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_6",
			Name = "CRAB",
			CharacterTPL = "CharacterCrab",
			OverrideSND = "ST_Crab",
			HelmetTPL = "Player_Equipment/HelmetCrab",
			CharacterFBX = "./DATA/Assets/Characters/CRAB/Character.MFBX",
			DbElementTags = {
				Release = true,
				SkipFromDemo = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/CRAB/LowRes/Color/CRAB_GREY_Character_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB/Color/CRAB_BLUE_Character_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_RED_Character_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREEN_Character_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_YEL_Character_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_PINK_Character_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREY_Character_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREY_Character_BaseColor.png"
					},
					["./DATA/Assets/Characters/CRAB/LowRes/Color/CRAB_GREY_Gloves_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB/Color/CRAB_BLUE_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_RED_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREEN_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_YEL_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_PINK_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREY_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREY_Gloves_BaseColor.png"
					},
					["./DATA/Assets/Characters/CRAB/LowRes/Color/CRAB_GREY_Head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB/Color/CRAB_BLUE_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_RED_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREEN_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_YEL_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_PINK_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREY_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREY_Head_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/CRAB/LowRes/Color/CRAB_GREY_Head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB/Color/CRAB_BLUE_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_RED_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREEN_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_YEL_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_PINK_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREY_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB/Color/CRAB_GREY_Head_BaseColor.png"
					}
				}
			}
		},
		[10] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/CRAB_Cyborg/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/CRAB_Cyborg/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_10",
			Name = "CRAB_CYBORG",
			CharacterTPL = "CharacterCrabCyborg",
			OverrideSND = "ST_Crab",
			HelmetTPL = "Player_Equipment/HelmetCrabCyborg",
			CharacterFBX = "./DATA/Assets/Characters/CRAB_Cyborg/Character.MFBX",
			CharacterTextureReferentialOffset = Vector2(-0.05, 0),
			DbElementTags = {
				Release = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/CRAB_Cyborg/LowRes/Color/CRABCYB_GREY_body_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_BLUE_body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_RED_body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREEN_body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_YELLOW_body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_PINK_body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREY_body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREY_body_BaseColor.png"
					},
					["./DATA/Assets/Characters/CRAB_Cyborg/LowRes/Color/CRABCYB_GREY_arms_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_BLUE_arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_RED_arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREEN_arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_YELLOW_arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_PINK_arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREY_arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREY_arms_BaseColor.png"
					},
					["./DATA/Assets/Characters/CRAB_Cyborg/LowRes/Color/CRABCYB_GREY_head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_BLUE_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_RED_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREEN_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_YELLOW_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_PINK_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREY_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREY_head_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/CRAB_Cyborg/LowRes/Color/CRABCYB_GREY_head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_BLUE_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_RED_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREEN_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_YELLOW_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_PINK_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREY_head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_Cyborg/Color/CRABCYB_GREY_head_BaseColor.png"
					}
				}
			}
		},
		[7] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/DRAGONFLY/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/DRAGONFLY/helmet_solo.FBX",
			NameLocID = "CHARACTER_NAME_7",
			Name = "DRAGONFLY",
			CharacterTPL = "CharacterDragonfly",
			OverrideSND = "ST_HumanFemale",
			HelmetTPL = "Player_Equipment/HelmetDragonfly",
			CharacterFBX = "./DATA/Assets/Characters/DRAGONFLY/Character.MFBX",
			DbElementTags = {
				Release = true,
				SkipFromDemo = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/DRAGONFLY/LowRes/Color/DFY_GREY_Dragon_Fly_Arms_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY/Color/DFY_BLUE_Dragon_Fly_Arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_RED_Dragon_Fly_Arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREEN_Dragon_Fly_Arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_YEL_Dragon_Fly_Arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_PINK_Dragon_Fly_Arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Arms_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY/LowRes/Color/DFY_GREY_Dragon_Fly_Body_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY/Color/DFY_BLUE_Dragon_Fly_Body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_RED_Dragon_Fly_Body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREEN_Dragon_Fly_Body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_YEL_Dragon_Fly_Body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_PINK_Dragon_Fly_Body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Body_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY/LowRes/Color/DFY_GREY_Dragon_Fly_JetPack_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY/Color/DFY_BLUE_Dragon_Fly_JetPack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_RED_Dragon_Fly_JetPack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREEN_Dragon_Fly_JetPack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_YEL_Dragon_Fly_JetPack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_PINK_Dragon_Fly_JetPack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_JetPack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_JetPack_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY/LowRes/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY/Color/DFY_BLUE_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_RED_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREEN_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_YEL_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_PINK_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/DRAGONFLY/LowRes/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY/Color/DFY_BLUE_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_RED_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREEN_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_YEL_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_PINK_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png"
					}
				}
			}
		},
		[8] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/DRAGONFLY_Horn/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/DRAGONFLY_Horn/helmet_solo.FBX",
			NameLocID = "CHARACTER_NAME_8",
			Name = "DRAGONFLY_HORN",
			CharacterTPL = "CharacterDragonflyHorn",
			OverrideSND = "ST_HumanFemale",
			HelmetTPL = "Player_Equipment/HelmetDragonflyHorn",
			CharacterFBX = "./DATA/Assets/Characters/DRAGONFLY_Horn/Character.MFBX",
			CharacterTextureReferentialOffset = Vector2(0.03, 0),
			DbElementTags = {
				Release = true,
				SkipFromDemo = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/DRAGONFLY_Horn/LowRes/Color/DRFH_GREY_Dragon_fly_horn_arms_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_BLUE_Dragon_fly_horn_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_RED_Dragon_fly_horn_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREEN_Dragon_fly_horn_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_YELLOW_Dragon_fly_horn_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_PINK_Dragon_fly_horn_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREY_Dragon_fly_horn_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREY_Dragon_fly_horn_arms_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY_Horn/LowRes/Color/DRFH_GREY_Dragon_fly_horn_body_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_BLUE_Dragon_fly_horn_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_RED_Dragon_fly_horn_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREEN_Dragon_fly_horn_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_YELLOW_Dragon_fly_horn_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_PINK_Dragon_fly_horn_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREY_Dragon_fly_horn_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREY_Dragon_fly_horn_body_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY_Horn/LowRes/Color/DRFH_GREY_Dragon_fly_horn_jetpack_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_BLUE_Dragon_fly_horn_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_RED_Dragon_fly_horn_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREEN_Dragon_fly_horn_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_YELLOW_Dragon_fly_horn_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_PINK_Dragon_fly_horn_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREY_Dragon_fly_horn_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREY_Dragon_fly_horn_jetpack_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY_Horn/LowRes/Color/DRFH_GREY_Dragon_fly_horn_helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_BLUE_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_RED_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREEN_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_YELLOW_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_PINK_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREY_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREY_Dragon_fly_horn_helmet_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/DRAGONFLY_Horn/LowRes/Color/DRFH_GREY_Dragon_fly_horn_helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_BLUE_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_RED_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREEN_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_YELLOW_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_PINK_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREY_Dragon_fly_horn_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_Horn/Color/DRFH_GREY_Dragon_fly_horn_helmet_BaseColor.png"
					}
				}
			}
		},
		[11] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/JUNKER/Character_LowRes.fbx",
			CharacterTPL = "CharacterJunker",
			HelmetFBX = "./DATA/Assets/Characters/JUNKER/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_11",
			Name = "JUNKER",
			HelmetTPL = "Player_Equipment/HelmetJunker",
			CharacterFBX = "./DATA/Assets/Characters/JUNKER/Character.MFBX",
			CharacterTextureReferentialOffset = Vector2(-0.03, 0),
			DbElementTags = {
				Release = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/JUNKER/LowRes/Color/JKR_GREY_Character_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER/Color/JKR_BLUE_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_RED_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREEN_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_YEL_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_PINK_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREY_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREY_Character_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUNKER/LowRes/Color/JKR_GREY_Gloves_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER/Color/JKR_BLUE_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_RED_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREEN_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_YEL_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_PINK_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREY_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREY_Gloves_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUNKER/LowRes/Color/JKR_GREY_Jetpack_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER/Color/JKR_BLUE_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_RED_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREEN_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_YEL_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_PINK_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREY_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREY_Jetpack_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUNKER/LowRes/Color/JKR_GREY_Head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER/Color/JKR_BLUE_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_RED_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREEN_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_YEL_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_PINK_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREY_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREY_Head_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY/LowRes/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY/Color/DFY_BLUE_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_RED_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREEN_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_YEL_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_PINK_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/JUNKER/LowRes/Color/JKR_GREY_Head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER/Color/JKR_BLUE_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_RED_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREEN_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_YEL_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_PINK_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREY_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER/Color/JKR_GREY_Head_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY/LowRes/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY/Color/DFY_BLUE_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_RED_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREEN_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_YEL_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_PINK_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png"
					}
				}
			}
		},
		[12] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/JUNKER_SKULL/Character_LowRes.fbx",
			CharacterTPL = "CharacterJunkerSkull",
			HelmetFBX = "./DATA/Assets/Characters/JUNKER_SKULL/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_12",
			Name = "JUNKER_SKULL",
			HelmetTPL = "Player_Equipment/HelmetJunkerSkull",
			CharacterFBX = "./DATA/Assets/Characters/JUNKER_SKULL/Character.MFBX",
			CharacterTextureReferentialOffset = Vector2(-0.03, 0),
			DbElementTags = {
				Release = true,
				SkipFromDemo = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/JUNKER_SKULL/LowRes/Color/JKS_GREY_Character_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_BLUE_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_RED_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREEN_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_YEL_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_PINK_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREY_Character_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREY_Character_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUNKER_SKULL/LowRes/Color/JKS_GREY_Gloves_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_BLUE_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_RED_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREEN_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_YEL_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_PINK_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREY_Gloves_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREY_Gloves_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUNKER_SKULL/LowRes/Color/JKS_GREY_Jetpack_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_BLUE_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_RED_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREEN_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_YEL_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_PINK_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREY_Jetpack_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREY_Jetpack_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUNKER_SKULL/LowRes/Color/JKS_GREY_Head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_BLUE_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_RED_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREEN_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_YEL_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_PINK_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREY_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREY_Head_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY/LowRes/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY/Color/DFY_BLUE_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_RED_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREEN_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_YEL_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_PINK_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/JUNKER_SKULL/LowRes/Color/JKS_GREY_Head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_BLUE_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_RED_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREEN_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_YEL_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_PINK_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREY_Head_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_SKULL/Color/JKS_GREY_Head_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY/LowRes/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY/Color/DFY_BLUE_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_RED_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREEN_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_YEL_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_PINK_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png"
					}
				}
			}
		},
		[13] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/SQUID/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/SQUID/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_13",
			Name = "SQUID",
			CharacterTPL = "CharacterSquid",
			OverrideSND = "ST_Squid",
			HelmetTPL = "Player_Equipment/HelmetSquid",
			CharacterFBX = "./DATA/Assets/Characters/SQUID/Character.MFBX",
			CharacterTextureReferentialOffset = Vector2(-0.05, 0),
			DbElementTags = {
				Release = true,
				SkipFromDemo = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/SQUID/LowRes/Color/Grey_armor_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/SQUID/Color/Blue_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Red_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Green_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Yellow_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/PINK_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Grey_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Grey_armor_BaseColor.png"
					},
					["./DATA/Assets/Characters/SQUID/LowRes/Color/Grey_arms_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/SQUID/Color/Blue_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Red_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Green_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Yellow_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/PINK_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Grey_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Grey_arms_BaseColor.png"
					},
					["./DATA/Assets/Characters/SQUID/LowRes/Color/Grey_body_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/SQUID/Color/Blue_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Red_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Green_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Yellow_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/PINK_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Grey_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Grey_body_BaseColor.png"
					},
					["./DATA/Assets/Characters/SQUID/LowRes/Color/Grey_head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/SQUID/Color/Blue_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Red_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Green_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Yellow_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/PINK_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Grey_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Grey_head_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/SQUID/LowRes/Color/Grey_head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/SQUID/Color/Blue_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Red_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Green_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Yellow_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/PINK_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Grey_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID/Color/Grey_head_BaseColor.png"
					}
				}
			}
		},
		[14] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/JUNKER_Scavenger/Character_LowRes.fbx",
			CharacterTPL = "CharacterJunkerScavenger",
			HelmetFBX = "./DATA/Assets/Characters/JUNKER_Scavenger/helmet_solo.fbx",
			NameLocID = "CHARACTER_NAME_14",
			Name = "JUNKER_SCAVENGER",
			HelmetTPL = "Player_Equipment/HelmetJunkerScavenger",
			CharacterFBX = "./DATA/Assets/Characters/JUNKER_Scavenger/Character.MFBX",
			CharacterTextureReferentialOffset = Vector2(-0.03, 0),
			DbElementTags = {
				Release = true,
				SkipFromDemo = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/JUNKER_Scavenger/LowRes/Color/T_junkerV3_Arms_GREY_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Arms_BLUE_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Arms_RED_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Arms_GREEN_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Arms_YELLOW_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Arms_PINK_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Arms_GREY_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Arms_GREY_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUNKER_Scavenger/LowRes/Color/T_JunkerV3_Body_GREY_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Body_BLUE_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Body_RED_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Body_GREEN_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Body_YELLOW_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Body_PINK_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Body_GREY_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Body_GREY_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUNKER_Scavenger/LowRes/Color/T_JunkerV3_Jetpack_GREY_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Jetpack_BLUE_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Jetpack_RED_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Jetpack_GREEN_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Jetpack_YELLOW_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Jetpack_PINK_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Jetpack_GREY_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_JunkerV3_Jetpack_GREY_BaseColor.png"
					},
					["./DATA/Assets/Characters/JUNKER_Scavenger/LowRes/Color/T_junkerV3_Skull_GREY_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Skull_BLUE_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_skull_RED_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_skull_GREEN_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_skull_YELLOW_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Skull_PINK_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Skull_GREY_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Skull_GREY_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/JUNKER_Scavenger/LowRes/Color/T_junkerV3_Skull_GREY_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Skull_BLUE_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_skull_RED_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_skull_GREEN_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_skull_YELLOW_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Skull_PINK_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Skull_GREY_BaseColor.png",
						"./DATA/Assets/Characters/JUNKER_Scavenger/Color/T_junkerV3_Skull_GREY_BaseColor.png"
					}
				}
			}
		},
		[15] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/DRAGONFLY_TANK/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/DRAGONFLY_TANK/helmet_solo.FBX",
			NameLocID = "CHARACTER_NAME_15",
			Name = "DRAGONFLY_TEMPLAR",
			CharacterTPL = "CharacterDragonflyTemplar",
			OverrideSND = "ST_HumanFemale",
			HelmetTPL = "Player_Equipment/HelmetDragonflyTemplar",
			CharacterFBX = "./DATA/Assets/Characters/DRAGONFLY_TANK/Character.MFBX",
			DbElementTags = {
				Release = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/DRAGONFLY_TANK/LowRes/Color/DRF_TANK_Grey_arms_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Blue_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Red_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Green_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Yellow_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_PINK_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Grey_arms_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Grey_arms_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY_TANK/LowRes/Color/DRF_TANK_Grey_body_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Blue_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Red_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Green_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Yellow_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_PINK_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Grey_body_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Grey_body_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY_TANK/LowRes/Color/DRF_TANK_Grey_helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Blue_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Red_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Green_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Yellow_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_PINK_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Grey_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Grey_helmet_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY_TANK/LowRes/Color/DRF_TANK_Grey_jetpack_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Blue_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Red_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Green_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Yellow_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_PINK_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Grey_jetpack_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Grey_jetpack_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY/LowRes/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY/Color/DFY_BLUE_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_RED_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREEN_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_YEL_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_PINK_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/DRAGONFLY_TANK/LowRes/Color/DRF_TANK_Grey_helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Blue_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Red_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Green_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Yellow_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_PINK_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Grey_helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY_TANK/Color/DRF_TANK_Grey_helmet_BaseColor.png"
					},
					["./DATA/Assets/Characters/DRAGONFLY/LowRes/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/DRAGONFLY/Color/DFY_BLUE_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_RED_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREEN_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_YEL_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_PINK_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png",
						"./DATA/Assets/Characters/DRAGONFLY/Color/DFY_GREY_Dragon_Fly_Helmet_BaseColor.png"
					}
				}
			}
		},
		[16] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/CRAB_HEAVY/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/CRAB_Cyborg/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_16",
			Name = "CRAB_MANTIS",
			CharacterTPL = "CharacterCrabHeavy",
			OverrideSND = "ST_Crab",
			HelmetTPL = "Player_Equipment/HelmetCrabCyborg",
			CharacterFBX = "./DATA/Assets/Characters/CRAB_HEAVY/Character.MFBX",
			CharacterTextureReferentialOffset = Vector2(-0.05, 0),
			DbElementTags = {
				Release = true
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/CRAB_HEAVY/LowRes/Color/CRAB_H_GREY_Body_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_BLUE_Body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_RED_Body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREEN_Body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_YELLOW_Body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_PINK_Body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREY_Body_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREY_Body_BaseColor.png"
					},
					["./DATA/Assets/Characters/CRAB_HEAVY/LowRes/Color/CRAB_H_GREY_Arms_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_BLUE_Arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_RED_Arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREEN_Arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_YELLOW_Arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_PINK_Arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREY_Arms_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREY_Arms_BaseColor.png"
					},
					["./DATA/Assets/Characters/CRAB_HEAVY/LowRes/Color/CRAB_H_GREY_Head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_BLUE_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_RED_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREEN_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_YELLOW_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_PINK_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREY_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREY_Head_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/CRAB_HEAVY/LowRes/Color/CRAB_H_GREY_Head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_BLUE_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_RED_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREEN_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_YELLOW_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_PINK_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREY_Head_BaseColor.png",
						"./DATA/Assets/Characters/CRAB_HEAVY/Color/CRAB_H_GREY_Head_BaseColor.png"
					}
				}
			}
		},
		[18] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/KNOX/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/KNOX/helmet_solo.FBX",
			NameLocID = "CHARACTER_NAME_18",
			Name = "KNOX",
			CharacterTPL = "CharacterKnox",
			HelmetTPL = "Player_Equipment/HelmetKnox",
			CharacterFBX = "./DATA/Assets/Characters/KNOX/Character.MFBX",
			DbElementTags = {
				BGE = true,
				Dev = true
			},
			Textures = {
				Character = {},
				Helmet = {}
			}
		},
		[19] = {
			CharacterLowResFBX = "./DATA/Assets/Characters/SQUID_PRIMAL/Character_LowRes.fbx",
			HelmetFBX = "./DATA/Assets/Characters/SQUID_PRIMAL/Helmet_Solo.FBX",
			NameLocID = "CHARACTER_NAME_19",
			Name = "SQUID_PRIMAL",
			CharacterTPL = "CharacterSquidPrimal",
			OverrideSND = "ST_Squid",
			HelmetTPL = "Player_Equipment/HelmetSquidPrimal",
			CharacterFBX = "./DATA/Assets/Characters/SQUID_PRIMAL/Character.MFBX",
			CharacterTextureReferentialOffset = Vector2(-0.05, 0),
			DbElementTags = {
				Release = true,
				SkipFromDemo = false
			},
			Textures = {
				Character = {
					["./DATA/Assets/Characters/SQUID_PRIMAL/LowRes/Color/GREY_armor_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/SQUID_PRIMAL/Color/BLUE_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/RED_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREEN_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/YELLOW_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/PINK_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREY_armor_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREY_armor_BaseColor.png"
					},
					["./DATA/Assets/Characters/SQUID_PRIMAL/LowRes/Color/GREY_arms_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/SQUID_PRIMAL/Color/BLUE_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/RED_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREEN_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/YELLOW_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/PINK_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREY_arms_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREY_arms_BaseColor.png"
					},
					["./DATA/Assets/Characters/SQUID_PRIMAL/LowRes/Color/GREY_body_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/SQUID_PRIMAL/Color/BLUE_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/RED_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREEN_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/YELLOW_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/PINK_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREY_body_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREY_body_BaseColor.png"
					},
					["./DATA/Assets/Characters/SQUID_PRIMAL/LowRes/Color/GREY_head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/SQUID_PRIMAL/Color/BLUE_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/RED_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREEN_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/YELLOW_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/PINK_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREY_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREY_head_BaseColor.png"
					}
				},
				Helmet = {
					["./DATA/Assets/Characters/SQUID_PRIMAL/LowRes/Color/GREY_head_BaseColor_LowRes.png"] = {
						[0] = "./DATA/Assets/Characters/SQUID_PRIMAL/Color/BLUE_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/RED_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREEN_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/YELLOW_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/PINK_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREY_head_BaseColor.png",
						"./DATA/Assets/Characters/SQUID_PRIMAL/Color/GREY_head_BaseColor.png"
					}
				}
			}
		}
	}
}
