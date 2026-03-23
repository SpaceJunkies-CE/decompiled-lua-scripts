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
		TeamRepartition = "Parity",
		HUDScore = 3,
		ReloadOnBoundaries = true,
		DisplayOnlySelfAtEndOfMatch = true,
		TutoScoreToBeat = 100000,
		TimerStartOnEvent = true,
		HideBooster = true,
		ForcedCharacterMeshes = 3,
		IsMultiMatch = false,
		KeepHandOnMatchEnd = true,
		Type = "Game infos",
		HasInfiniteBoost = true,
		SuicideDoNotDecreaseScore = false,
		MatchMaxTime = 60000,
		KillingIsScoring = false,
		IsTutorial = true,
		RetryButton = true,
		NextMap = "E3_Solo/FromOuterSpace",
		GameMusic = {
			StartEvent = "Play_Mus_Tuto_Bootcamp_Intro",
			Name = "Mus_Tuto_Bootcamp_Intro"
		},
		CountDownSounds = {
			{
				Time = 15,
				Sound = "Play_Mus_EndOfTuto_Chrono"
			}
		}
	},
	{
		GodMode = true,
		Type = "Global player infos",
		ComunicateOnlyWithTeam = false,
		DropHeldItemOnRespawn = false,
		IsBound = false,
		IgnoreLoadoutEquipment = true,
		CharacterAttributesOverride = {
			MaxBodySpeedBooster = 1200
		},
		Equipments = {
			{
				Side = 8,
				Template = "Player_Equipment/rotatinggun",
				Type = "Pocket",
				OverideParameters = {
					Objects = {
						{
							HasInfiniteAmmo = true,
							Name = "Root"
						}
					}
				}
			}
		}
	},
	{
		Team = 0,
		TeamID = 0,
		Type = "Team infos",
		TeamVariants = {
			[0] = 3
		}
	}
}
