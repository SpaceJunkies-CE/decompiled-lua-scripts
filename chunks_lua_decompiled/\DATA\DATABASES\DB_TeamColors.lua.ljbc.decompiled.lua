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
	DbElements = {
		[0] = {
			LogoArrow = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_ARROW_BLUE.png",
			TeamName = "Blue",
			BodySelfIllum = 1,
			LogoPlayerAsleep = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ASLEEP_BLUE.png",
			LogoPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ICON_SQUARE_BLUE.png",
			TeamTagIndex = 7,
			LogoDeadPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_DEAD_BLUE.png",
			GunModeTimeToSliceSound = "Play_Vo_GunMode_BlueTimeToSlice",
			LifebarBorderColor = Vector4(0, 0.02, 1, 1),
			IntelColorFactor = Vector4(0.01, 0.3, 0.8, 1),
			ThrusterColor = Vector4(0, 0.8, 0.8, 1),
			HUDColor = Vector4(0, 0.4, 0.8, 1),
			UIColor = Vector4(0, 0.8, 0.8, 1),
			UIBackgroundColor = Vector4(0, 0.4, 1, 1),
			ScoreboardColor = Vector4(0.01, 0.45, 0.65, 1),
			ForceFieldColor = Vector4(0, 0.1, 0.8, 1),
			ForceFieldColor2 = Vector4(0.2, 0.5, 0.7, 1) * 1.1,
			ForceFieldDamageColor = Vector4(0.5, 0.5, 0.8, 1),
			RopeColor = Vector4(0, 0.39, 0.98, 1),
			LightSaberColor = Vector4(0.1, 0.49, 1, 1),
			TrailStartColor = Vector4(0.45, 0.75, 0.95, 1) * 1.2,
			LifebarBackground = Vector4(0, 0.2, 0.42, 1),
			LifebarForeground = Vector4(0.27, 0.74, 0.93, 1),
			LifebarOutline = Vector4(0.27, 0.74, 0.93, 1),
			DisappearColor = Vector4(0.1, 0.1, 0.8, 1) * 0.6,
			ArmorColor = Vector4(0.1, 0.3, 0.8, 1) * 1.2,
			ConfettiColor1 = Vector4(0.1, 0.1, 1, 1),
			ConfettiColor2 = Vector4(0.1, 0.35, 1, 1),
			ConfettiColor3 = Vector4(0.1, 0.7, 1, 1),
			WelcomeFX = Vector4(0.01, 0.2, 0.5, 1),
			WelcomeScan = Vector4(0.01, 0.1, 0.2, 1),
			DistortionBaseFX = Vector4(0.1, 0.5, 1, 1),
			ScanColor = Vector4(0.02, 0.4, 1, 1),
			ArianeBase = Vector4(0, 0.025, 0.06, 0.3),
			ArianePulse = Vector4(0.2, 0.2, 1, 0.5) * 1,
			ArrowColor = Vector4(0, 0.4, 1, 1),
			HUDDominationInner = Vector4(0, 0, 1, 1),
			HUDDominationOuter = Vector4(0, 0.4, 1, 1)
		},
		{
			LogoArrow = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_ARROW_RED.png",
			TeamName = "Red",
			BodySelfIllum = 1,
			LogoPlayerAsleep = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ASLEEP_RED.png",
			LogoPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ICON_SQUARE_RED.png",
			TeamTagIndex = 6,
			TeamLogo = "./DATA/Assets/UI/TEAMMEDIA/Logos/Team-Kess.png",
			LogoDeadPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_DEAD_RED.png",
			GunModeTimeToSliceSound = "Play_Vo_GunMode_RedTimeToSlice",
			LifebarBorderColor = Vector4(1, 0, 0, 1),
			IntelColorFactor = Vector4(1, 0.001, 0.001, 1),
			ThrusterColor = Vector4(0.8, 0.1, 0, 1),
			HUDColor = Vector4(0.8, 0.01, 0, 1),
			UIColor = Vector4(0.8, 0.1, 0, 1),
			UIBackgroundColor = Vector4(0.8, 0.3, 0.2, 1),
			ScoreboardColor = Vector4(0.562, 0.01, 0.01, 1),
			ForceFieldColor = Vector4(0.8, 0.1, 0, 1),
			ForceFieldColor2 = Vector4(0.7, 0.5, 0.2, 1),
			ForceFieldDamageColor = Vector4(0.8, 0.5, 0.2, 1) * 0.6,
			RopeColor = Vector4(0.707, 0, 0, 1),
			LightSaberColor = Vector4(0.807, 0.1, 0.1, 1),
			TrailStartColor = Vector4(1, 0.4, 0.2, 1) * 1.2,
			LifebarBackground = Vector4(0.41, 0, 0, 1),
			LifebarForeground = Vector4(1, 0.4, 0.4, 1),
			LifebarOutline = Vector4(1, 0.4, 0.4, 1),
			DisappearColor = Vector4(1, 0.1, 0.1, 1) * 0.6,
			ArmorColor = Vector4(0.8, 0.1, 0.05, 1) * 0.8,
			ConfettiColor1 = Vector4(1, 0.05, 0.02, 1),
			ConfettiColor2 = Vector4(1, 0.15, 0.01, 1),
			ConfettiColor3 = Vector4(1, 0.25, 0.01, 1),
			WelcomeFX = Vector4(0.5, 0, 0, 1),
			WelcomeScan = Vector4(0.1, 0.005, 0.005, 1),
			DistortionBaseFX = Vector4(0.5, 0.1, 0, 1),
			ScanColor = Vector4(1, 0.01, 0, 1),
			ArianeBase = Vector4(0.04, 0.005, 0, 0.3),
			ArianePulse = Vector4(1, 0.2, 0.2, 0.5) * 1,
			ArrowColor = Vector4(1, 0.2, 0, 1),
			HUDDominationInner = Vector4(1, 0, 0, 1),
			HUDDominationOuter = Vector4(1, 0.4, 0, 1)
		},
		{
			LogoArrow = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_ARROW_GREEN.png",
			TeamName = "Green",
			BodySelfIllum = 0.9,
			LogoPlayerAsleep = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ASLEEP_GREEN.png",
			LogoPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ICON_SQUARE_GREEN.png",
			TeamTagIndex = 7,
			LogoDeadPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_DEAD_GREEN.png",
			GunModeTimeToSliceSound = "Play_Vo_GunMode_RedTimeToSlice",
			LifebarBorderColor = Vector4(0, 1, 0, 1),
			IntelColorFactor = Vector4(0.1, 0.6, 0.05, 1),
			ThrusterColor = Vector4(0.1, 0.6, 0, 1),
			HUDColor = Vector4(0.005, 0.5, 0, 1),
			UIColor = Vector4(0.1, 0.6, 0, 1),
			UIBackgroundColor = Vector4(0.3, 0.8, 0.2, 1),
			ScoreboardColor = Vector4(0.18, 0.52, 0.18, 1),
			ForceFieldColor = Vector4(0.1, 0.6, 0, 1),
			ForceFieldColor2 = Vector4(0.5, 0.7, 0.2, 1),
			ForceFieldDamageColor = Vector4(0.5, 0.8, 0.2, 1) * 0.6,
			RopeColor = Vector4(0, 0.7, 0, 1),
			LightSaberColor = Vector4(0.1, 0.8, 0.1, 1),
			TrailStartColor = Vector4(0.2, 0.65, 0.2, 1) * 1.2,
			LifebarBackground = Vector4(0, 0.1, 0, 1),
			LifebarForeground = Vector4(0.4, 1, 0.4, 1),
			LifebarOutline = Vector4(0.4, 1, 0.4, 1),
			DisappearColor = Vector4(0.1, 1, 0.1, 1) * 0.6,
			ArmorColor = Vector4(0.01, 0.7, 0.05, 1) * 0.6,
			ConfettiColor1 = Vector4(0.1, 1, 0.1, 1),
			ConfettiColor2 = Vector4(0.1, 1, 0.4, 1),
			ConfettiColor3 = Vector4(0.4, 1, 0.1, 1),
			WelcomeFX = Vector4(0, 0.4, 0, 1),
			WelcomeScan = Vector4(0.005, 0.1, 0.005, 1),
			DistortionBaseFX = Vector4(0, 0.5, 0, 1),
			ScanColor = Vector4(0, 1, 0.7, 1),
			ArianeBase = Vector4(0, 0.03, 0.01, 0.3),
			ArianePulse = Vector4(0.2, 1, 0.2, 0.5) * 1,
			ArrowColor = Vector4(0, 1, 0.2, 1)
		},
		{
			LogoArrow = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_ARROW_YELLOW.png",
			TeamName = "Yellow",
			BodySelfIllum = 0.9,
			LogoPlayerAsleep = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ASLEEP_YELLOW.png",
			LogoPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ICON_SQUARE_YELLOW.png",
			TeamTagIndex = 6,
			TeamLogo = "./DATA/Assets/UI/TEAMMEDIA/Logos/Team-Kess.png",
			LogoDeadPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_DEAD_YELLOW.png",
			GunModeTimeToSliceSound = "Play_Vo_GunMode_YellowTimeToSlice",
			LifebarBorderColor = Vector4(1, 1, 0, 1),
			IntelColorFactor = Vector4(1, 0.95, 0.01, 1),
			ThrusterColor = Vector4(0.65, 0.5, 0, 1),
			HUDColor = Vector4(0.65, 0.52, 0, 1),
			UIColor = Vector4(0.65, 0.5, 0, 1),
			UIBackgroundColor = Vector4(0.65, 0.5, 0.2, 1),
			ScoreboardColor = Vector4(0.793, 0.582, 0, 1),
			ForceFieldColor = Vector4(0.65, 0.5, 0, 1),
			ForceFieldColor2 = Vector4(0.8, 0.4, 0.2, 1),
			ForceFieldDamageColor = Vector4(0.65, 0.5, 0.2, 1) * 0.6,
			RopeColor = Vector4(0.707, 0.606, 0, 1),
			LightSaberColor = Vector4(0.807, 0.706, 0.1, 1),
			TrailStartColor = Vector4(0.65, 0.5, 0.05, 1) * 1.2,
			LifebarBackground = Vector4(0.25, 0.075, 0, 1),
			LifebarForeground = Vector4(0.7, 0.62, 0, 1),
			LifebarOutline = Vector4(0.7, 0.62, 0, 1),
			DisappearColor = Vector4(1, 0.85, 0.1, 1) * 0.6,
			ArmorColor = Vector4(0.9, 0.55, 0.01, 1) * 0.6,
			ConfettiColor1 = Vector4(1, 1, 0.05, 1),
			ConfettiColor2 = Vector4(1, 1, 0.25, 1),
			ConfettiColor3 = Vector4(1, 1, 0.5, 1),
			WelcomeFX = Vector4(0.4, 0.4, 0, 1),
			WelcomeScan = Vector4(0.15, 0.15, 0.005, 1),
			DistortionBaseFX = Vector4(0.5, 0.5, 0, 1),
			ScanColor = Vector4(0.8, 0.8, 0, 1),
			ArianeBase = Vector4(0.065, 0.055, 0.025, 0.3),
			ArianePulse = Vector4(1, 0.8, 0.2, 0.5) * 1,
			ArrowColor = Vector4(1, 1, 0.1, 1)
		},
		{
			LogoArrow = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_ARROW_BLUE.png",
			TeamName = "Pink",
			BodySelfIllum = 1,
			LogoPlayerAsleep = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ASLEEP_BLUE.png",
			LogoPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ICON_SQUARE_BLUE.png",
			TeamTagIndex = 7,
			LogoDeadPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_DEAD_BLUE.png",
			GunModeTimeToSliceSound = "Play_Vo_GunMode_BlueTimeToSlice",
			LifebarBorderColor = Vector4(0.8, 0.1, 1, 1),
			IntelColorFactor = Vector4(0.8, 0.1, 1, 1),
			ThrusterColor = Vector4(1, 0.1, 1, 1),
			HUDColor = Vector4(0.8, 0.1, 1, 1),
			UIColor = Vector4(0.8, 0.1, 1, 1),
			UIBackgroundColor = Vector4(0.8, 0.1, 1, 1),
			ScoreboardColor = Vector4(0.6, 0.1, 0.9, 1),
			ForceFieldColor = Vector4(0.8, 0.1, 1, 1),
			ForceFieldColor2 = Vector4(0.8, 0.1, 1, 1) * 1.1,
			ForceFieldDamageColor = Vector4(1, 0.1, 1, 1),
			RopeColor = Vector4(1, 0.1, 1, 1),
			LightSaberColor = Vector4(1, 0.1, 1, 1),
			TrailStartColor = Vector4(0.9, 0.1, 1, 1) * 1.2,
			LifebarBackground = Vector4(0.7, 0.1, 1, 1),
			LifebarForeground = Vector4(1, 0.1, 1, 1),
			LifebarOutline = Vector4(0.5, 0.05, 0.8, 1),
			DisappearColor = Vector4(1, 0.1, 1, 1) * 1,
			ArmorColor = Vector4(0.9, 0.1, 1, 1) * 1.2,
			ConfettiColor1 = Vector4(0.5, 0.05, 1, 1),
			ConfettiColor2 = Vector4(0.75, 0.1, 1, 1),
			ConfettiColor3 = Vector4(1, 0.1, 1, 1),
			WelcomeFX = Vector4(0.5, 0.1, 0.8, 1) * 1,
			WelcomeScan = Vector4(0.5, 0.1, 0.8, 1) * 0.2,
			DistortionBaseFX = Vector4(0.7, 0.1, 1, 1) * 0.5,
			ScanColor = Vector4(0.9, 0.1, 1, 1),
			ArianeBase = Vector4(0.4, 0.05, 8, 1) * 0.3,
			ArianePulse = Vector4(1, 0.1, 1, 1),
			ArrowColor = Vector4(0.9, 0.1, 1, 1),
			HUDDominationInner = Vector4(0, 0, 1, 1),
			HUDDominationOuter = Vector4(0, 0.4, 1, 1)
		},
		{
			LogoArrow = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_ARROW_GREY.png",
			TeamName = "Grey",
			BodySelfIllum = 1,
			LogoPlayerAsleep = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ASLEEP_GREY.png",
			LogoPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ICON_SQUARE_GREY.png",
			TeamTagIndex = 6,
			TeamLogo = "./DATA/Assets/UI/TEAMMEDIA/Logos/Team-Kess.png",
			LogoDeadPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_DEAD_GREY.png",
			GunModeTimeToSliceSound = "Play_Vo_GunMode_WhiteTimeToSlice",
			LifebarBorderColor = Vector4(1, 1, 1, 1),
			IntelColorFactor = Vector4(0.5, 0.5, 0.5, 1),
			ThrusterColor = Vector4(0.5, 0.5, 0.5, 1),
			HUDColor = Vector4(0.5, 0.5, 0.5, 1),
			UIColor = Vector4(0.5, 0.5, 0.5, 1),
			UIBackgroundColor = Vector4(0.5, 0.5, 0.5, 1),
			ScoreboardColor = Vector4(0.5, 0.5, 0.5, 1),
			ForceFieldColor = Vector4(0.75, 0.75, 0.75, 1),
			ForceFieldColor2 = Vector4(0.5, 0.5, 0.5, 1),
			ForceFieldDamageColor = Vector4(0.5, 0.5, 0.5, 1) * 0.6,
			RopeColor = Vector4(0.75, 0.75, 0.75, 1),
			LightSaberColor = Vector4(0.85, 0.85, 0.85, 1),
			TrailStartColor = Vector4(0.5, 0.5, 0.5, 1) * 1.2,
			LifebarBackground = Vector4(0.5, 0.5, 0.5, 1),
			LifebarForeground = Vector4(0.5, 0.5, 0.5, 1),
			LifebarOutline = Vector4(0.5, 0.5, 0.5, 1),
			DisappearColor = Vector4(0.5, 0.5, 0.5, 1) * 0.6,
			ArmorColor = Vector4(0.5, 0.5, 0.5, 1) * 0.6,
			ConfettiColor1 = Vector4(1, 1, 1, 1),
			ConfettiColor2 = Vector4(0.65, 0.65, 0.65, 1),
			ConfettiColor3 = Vector4(0.25, 0.25, 0.25, 1),
			WelcomeFX = Vector4(0.5, 0.5, 0.5, 1),
			WelcomeScan = Vector4(0.15, 0.15, 0.15, 1),
			DistortionBaseFX = Vector4(0.5, 0.5, 0.5, 1),
			ScanColor = Vector4(0.8, 0.8, 0.8, 1),
			ArianeBase = Vector4(0.02, 0.02, 0.02, 1),
			ArianePulse = Vector4(0.5, 0.5, 0.5, 1) * 2,
			ArrowColor = Vector4(0.5, 0.5, 0.5, 1),
			HUDDominationInner = Vector4(1, 1, 1, 1),
			HUDDominationOuter = Vector4(1, 1, 1, 1)
		},
		[6] = {
			LogoArrow = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_ARROW_GREY.png",
			TeamName = "Grey",
			BodySelfIllum = 1,
			LogoPlayerAsleep = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ASLEEP_GREY.png",
			LogoPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ICON_SQUARE_GREY.png",
			TeamTagIndex = 6,
			TeamLogo = "./DATA/Assets/UI/TEAMMEDIA/Logos/Team-Kess.png",
			LogoDeadPlayer = "./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_DEAD_GREY.png",
			GunModeTimeToSliceSound = "Play_Vo_GunMode_WhiteTimeToSlice",
			LifebarBorderColor = Vector4(1, 1, 1, 1),
			IntelColorFactor = Vector4(0.5, 0.5, 0.5, 1),
			ThrusterColor = Vector4(0.5, 0.5, 0.5, 1),
			HUDColor = Vector4(0.5, 0.5, 0.5, 1),
			UIColor = Vector4(0.5, 0.5, 0.5, 1),
			UIBackgroundColor = Vector4(0.5, 0.5, 0.5, 1),
			ScoreboardColor = Vector4(0.5, 0.5, 0.5, 1),
			ForceFieldColor = Vector4(0.75, 0.75, 0.75, 1),
			ForceFieldColor2 = Vector4(0.5, 0.5, 0.5, 1),
			ForceFieldDamageColor = Vector4(0.5, 0.5, 0.5, 1) * 0.6,
			RopeColor = Vector4(0.75, 0.75, 0.75, 1),
			LightSaberColor = Vector4(0.85, 0.85, 0.85, 1),
			TrailStartColor = Vector4(0.5, 0.5, 0.5, 1) * 1.2,
			LifebarBackground = Vector4(0.5, 0.5, 0.5, 1),
			LifebarForeground = Vector4(0.5, 0.5, 0.5, 1),
			LifebarOutline = Vector4(0.5, 0.5, 0.5, 1),
			DisappearColor = Vector4(0.5, 0.5, 0.5, 1) * 0.6,
			ArmorColor = Vector4(0.5, 0.5, 0.5, 1) * 0.6,
			ConfettiColor1 = Vector4(1, 1, 1, 1),
			ConfettiColor2 = Vector4(0.65, 0.65, 0.65, 1),
			ConfettiColor3 = Vector4(0.25, 0.25, 0.25, 1),
			WelcomeFX = Vector4(0.5, 0.5, 0.5, 1),
			WelcomeScan = Vector4(0.15, 0.15, 0.15, 1),
			DistortionBaseFX = Vector4(0.5, 0.5, 0.5, 1),
			ScanColor = Vector4(0.8, 0.8, 0.8, 1),
			ArianeBase = Vector4(0.02, 0.02, 0.02, 1),
			ArianePulse = Vector4(0.5, 0.5, 0.5, 1) * 2,
			ArrowColor = Vector4(0.5, 0.5, 0.5, 1)
		}
	}
}
