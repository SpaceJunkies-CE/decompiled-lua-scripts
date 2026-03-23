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
		CheckVersion = true
	},
	DbElements = {
		["Absolute Zero"] = {
			MapName = "Maps_Multi/TDM_Absolute-Zero",
			NameLocId = "WORLDNAME_AbsoluteZero",
			DisplayTexture = "./DATA/Assets/TextureBank/ScreenMenu/SCREENS MENU/Absolutezero.png",
			Weights = {
				DUEL = {
					[2.0] = 3
				},
				TEAM_DEATHMATCH = {
					[4.0] = 3,
					[6.0] = 2
				},
				KING = {
					[4.0] = 3,
					[6.0] = 2
				},
				CHIVALRY = {
					nil,
					3,
					nil,
					3,
					nil,
					2
				},
				FREEFORALL = {
					nil,
					nil,
					3,
					2,
					2,
					1
				},
				OSOK_FREEFORALL = {
					nil,
					nil,
					3,
					2,
					2,
					1
				},
				OSOK_TEAM_DEATHMATCH = {
					[2.0] = 3
				},
				GUNMODE = {
					nil,
					3,
					3,
					2,
					2,
					1
				}
			},
			DbElementTags = {
				Map3v3 = true,
				Release = true,
				SkipFromDemo = true
			}
		},
		Asteroids_Belt = {
			MapName = "Maps_Multi/TDM_AsteroidBelt",
			NameLocId = "WORLDNAME_AsteroidBelt",
			DisplayTexture = "./DATA/Assets/TextureBank/ScreenMenu/SCREENS MENU/Organicbelt.png",
			Weights = {
				DUEL = {
					[2.0] = 1
				},
				TEAM_DEATHMATCH = {
					[4.0] = 3,
					[6.0] = 3
				},
				KING = {
					[4.0] = 3,
					[6.0] = 3
				},
				CHIVALRY = {
					nil,
					1,
					nil,
					3,
					nil,
					3
				},
				FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_TEAM_DEATHMATCH = {
					[2.0] = 1
				},
				GUNMODE = {
					nil,
					1,
					3,
					3,
					3,
					3
				}
			},
			DbElementTags = {
				Map3v3 = true,
				Release = true,
				SkipFromDemo = true
			}
		},
		["Canyon Chase"] = {
			MapName = "Maps_Multi/TDM_Canyon-Chase",
			NameLocId = "WORLDNAME_CanyonChase",
			DisplayTexture = "./DATA/Assets/TextureBank/ScreenMenu/SCREENS MENU/Canyonchase.png",
			Weights = {
				DUEL = {
					[2.0] = 3
				},
				TEAM_DEATHMATCH = {
					[4.0] = 3,
					[6.0] = 1
				},
				KING = {
					[4.0] = 3,
					[6.0] = 2
				},
				CHIVALRY = {
					nil,
					3,
					nil,
					3,
					nil,
					1
				},
				FREEFORALL = {
					nil,
					nil,
					3,
					2,
					1,
					1
				},
				OSOK_FREEFORALL = {
					nil,
					nil,
					3,
					2,
					1,
					1
				},
				OSOK_TEAM_DEATHMATCH = {
					[2.0] = 3
				},
				GUNMODE = {
					nil,
					3,
					3,
					2,
					1,
					1
				}
			},
			DbElementTags = {
				Map3v3 = true,
				Release = true,
				SkipFromDemo = false
			}
		},
		["The Factory"] = {
			MapName = "Maps_Multi/TDM_TheFactory",
			NameLocId = "WORLDNAME_TheFactory",
			DisplayTexture = "./DATA/Assets/TextureBank/ScreenMenu/SCREENS MENU/Factory.png",
			Weights = {
				DUEL = {
					[2.0] = 3
				},
				TEAM_DEATHMATCH = {
					[4.0] = 3,
					[6.0] = 2
				},
				KING = {
					[4.0] = 3,
					[6.0] = 2
				},
				CHIVALRY = {
					nil,
					3,
					nil,
					3,
					nil,
					2
				},
				FREEFORALL = {
					nil,
					nil,
					3,
					2,
					2,
					1
				},
				OSOK_FREEFORALL = {
					nil,
					nil,
					3,
					2,
					2,
					1
				},
				OSOK_TEAM_DEATHMATCH = {
					[2.0] = 3
				},
				GUNMODE = {
					nil,
					3,
					3,
					2,
					2,
					1
				}
			},
			DbElementTags = {
				Map3v3 = true,
				Release = true,
				SkipFromDemo = true
			}
		},
		["Skull'N'Guns"] = {
			MapName = "Maps_Multi/TDM_Skull-N-Guns",
			NameLocId = "WORLDNAME_SkullNGuns",
			DisplayTexture = "./DATA/Assets/TextureBank/ScreenMenu/SCREENS MENU/Skullngun.png",
			Weights = {
				DUEL = {
					[2.0] = 2
				},
				TEAM_DEATHMATCH = {
					[4.0] = 3,
					[6.0] = 3
				},
				KING = {
					[4.0] = 3,
					[6.0] = 3
				},
				CHIVALRY = {
					nil,
					2,
					nil,
					3,
					nil,
					5
				},
				FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_TEAM_DEATHMATCH = {
					[2.0] = 2
				},
				GUNMODE = {
					nil,
					2,
					3,
					3,
					3,
					3
				}
			},
			DbElementTags = {
				Map3v3 = true,
				Release = true,
				SkipFromDemo = true
			}
		},
		["Dark Ice"] = {
			MapName = "Maps_Multi/TDM_DarkIce",
			NameLocId = "WORLDNAME_DarkIce",
			DisplayTexture = "./DATA/Assets/TextureBank/ScreenMenu/SCREENS MENU/DarkIce.png",
			Weights = {
				DUEL = {
					[2.0] = 2
				},
				TEAM_DEATHMATCH = {
					[4.0] = 3,
					[6.0] = 3
				},
				KING = {
					[4.0] = 3,
					[6.0] = 3
				},
				CHIVALRY = {
					nil,
					2,
					nil,
					3,
					nil,
					5
				},
				FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_TEAM_DEATHMATCH = {
					[2.0] = 2
				},
				GUNMODE = {
					nil,
					2,
					3,
					3,
					3,
					3
				}
			},
			DbElementTags = {
				Map3v3 = true,
				Release = true,
				SkipFromDemo = false
			}
		},
		["Final Destination"] = {
			MapName = "Maps_Multi/TDM_Final_Destination",
			NameLocId = "WORLDNAME_FinalDestination",
			DisplayTexture = "./DATA/Assets/TextureBank/ScreenMenu/SCREENS MENU/Finaldestination.png",
			Weights = {
				DUEL = {
					[2.0] = 1
				},
				TEAM_DEATHMATCH = {
					[4.0] = 3,
					[6.0] = 3
				},
				KING = {
					[4.0] = 3,
					[6.0] = 3
				},
				CHIVALRY = {
					nil,
					1,
					nil,
					3,
					nil,
					5
				},
				FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_TEAM_DEATHMATCH = {
					[2.0] = 1
				},
				GUNMODE = {
					nil,
					1,
					3,
					3,
					3,
					3
				}
			},
			DbElementTags = {
				Map3v3 = true,
				Release = true,
				SkipFromDemo = false
			}
		},
		["Orbital Mine"] = {
			MapName = "Maps_Multi/TDM_Orbital_Mine",
			NameLocId = "WORLDNAME_OrbitalMine",
			DisplayTexture = "./DATA/Assets/TextureBank/ScreenMenu/SCREENS MENU/Orbitalmine.png",
			Weights = {
				DUEL = {
					[2.0] = 3
				},
				TEAM_DEATHMATCH = {
					[4.0] = 3,
					[6.0] = 3
				},
				KING = {
					[4.0] = 3,
					[6.0] = 2
				},
				CHIVALRY = {
					nil,
					3,
					nil,
					3,
					nil,
					5
				},
				FREEFORALL = {
					nil,
					nil,
					3,
					2,
					2,
					2
				},
				OSOK_FREEFORALL = {
					nil,
					nil,
					3,
					2,
					2,
					2
				},
				OSOK_TEAM_DEATHMATCH = {
					[2.0] = 3
				},
				GUNMODE = {
					nil,
					3,
					3,
					2,
					2,
					2
				}
			},
			DbElementTags = {
				Map3v3 = true,
				Release = true,
				SkipFromDemo = false
			}
		},
		WareHouse = {
			MapName = "Maps_Multi/TDM_Warehouse",
			NameLocId = "WORLDNAME_WareHouse",
			DisplayTexture = "./DATA/Assets/TextureBank/ScreenMenu/SCREENS MENU/Warehouse.PNG",
			Weights = {
				DUEL = {
					[2.0] = 2
				},
				TEAM_DEATHMATCH = {
					[4.0] = 3,
					[6.0] = 3
				},
				KING = {
					[4.0] = 3,
					[6.0] = 3
				},
				CHIVALRY = {
					nil,
					2,
					nil,
					3,
					nil,
					5
				},
				FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_TEAM_DEATHMATCH = {
					[2.0] = 2
				},
				GUNMODE = {
					nil,
					2,
					3,
					3,
					3,
					3
				}
			},
			DbElementTags = {
				Map3v3 = true,
				Release = true,
				SkipFromDemo = false
			}
		},
		JailHouse = {
			MapName = "Maps_Multi/TDM_TheJail",
			NameLocId = "WORLDNAME_JailHouse",
			DisplayTexture = "./DATA/Assets/TextureBank/ScreenMenu/SCREENS MENU/JailHouse.PNG",
			Weights = {
				DUEL = {
					[2.0] = 2
				},
				TEAM_DEATHMATCH = {
					[4.0] = 3,
					[6.0] = 3
				},
				KING = {
					[4.0] = 3,
					[6.0] = 3
				},
				CHIVALRY = {
					nil,
					2,
					nil,
					3,
					nil,
					5
				},
				FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_FREEFORALL = {
					nil,
					nil,
					3,
					3,
					3,
					3
				},
				OSOK_TEAM_DEATHMATCH = {
					[2.0] = 2
				},
				GUNMODE = {
					nil,
					2,
					3,
					3,
					3,
					3
				}
			},
			DbElementTags = {
				Map3v3 = true,
				Release = true,
				SkipFromDemo = false
			}
		}
	}
}
