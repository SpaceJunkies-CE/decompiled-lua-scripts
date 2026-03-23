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
	{
		IsMultiMatch = true,
		UpdateLeaderBoard = true,
		NoBackToTitle = true,
		EqualScoreIsDraw = true,
		SuddenDeathOnDraw = false,
		TeamRepartition = "OnePlayerTeam",
		HUDScore = 1,
		CharacterStat = true,
		KeepHandOnMatchEnd = true,
		Type = "Game infos",
		ExcludeLayer = "-GUNMODE-EXCLUDE-",
		ForceVOIPWhenOnly2Players = true,
		WeaponStat = false,
		GadgetStat = false,
		ForbidEquipmentPanel = true,
		SuicideDoNotDecreaseScore = false,
		MatchMaxTime = 300000,
		KillingIsScoring = true,
		NextMap = "",
		MaxScore = {
			default = 15,
			[6.0] = 25
		},
		CountDownSounds = {
			{
				Sound = "Play_UI_VO_MatchAnnounce_30SecLeft",
				Text = "GAMEMODE_30_S_LEFT",
				Time = 30
			},
			{
				Time = 30,
				Sound = "Play_Mus_EndOfMatch_Chrono"
			},
			{
				Sound = "Play_UI_VO_MatchAnnounce_10SecLeft",
				Text = "GAMEMODE_10_S_LEFT",
				Time = 10
			}
		}
	},
	{
		DropHeldItemOnRespawn = false,
		GodMode = false,
		Instructions = "GAMEFLOW_READY_PLAYER",
		IgnoreLoadoutEquipment = true,
		InstructionsSnd = true,
		Type = "Global player infos",
		ComunicateOnlyWithTeam = true,
		TeamObjectives = {
			8
		},
		ArmoryTemplate = {
			Template = "Armory/Armory",
			OverideParameters = {
				Objects = {
					{
						IsLockerRoom = true,
						Name = "Armory"
					}
				}
			}
		},
		ArmoryEquipment = {
			Template = "Armory/ArmoryTablet",
			Type = "Watch",
			OverideParameters = {
				Objects = {
					{
						IsLockerRoom = true,
						Name = "RootNode"
					}
				}
			}
		},
		Equipments = {
			{
				Side = 3,
				Template = "Player_Equipment/lightsaber",
				Type = "Pocket",
				OverideParameters = {}
			},
			{
				Side = 4,
				Template = "Player_Equipment/Shield",
				Type = "Pocket",
				OverideParameters = {}
			},
			{
				Side = 8,
				Template = "Player_Equipment/Infinite/Bow_infinite",
				Type = "Pocket",
				OverideParameters = {}
			}
		}
	},
	{
		Team = 0,
		Type = "Team infos",
		TeamID = TEAM_MEDIA_COLOR_BLUE,
		TeamVariants = {
			[0] = TEAM_MEDIA_MESH_KESSLERCHROME,
			TEAM_MEDIA_MESH_KESSLERHOTROAD
		}
	},
	{
		Team = 1,
		Type = "Team infos",
		TeamID = TEAM_MEDIA_COLOR_RED,
		TeamVariants = {
			[0] = TEAM_MEDIA_MESH_JUGGERNAUTS,
			TEAM_MEDIA_MESH_JUGGERNAUTS_TIN
		}
	}
}
