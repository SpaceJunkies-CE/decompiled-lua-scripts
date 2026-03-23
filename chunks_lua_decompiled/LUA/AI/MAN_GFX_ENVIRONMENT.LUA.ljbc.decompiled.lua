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

dofile(".\\LUA\\AI\\LIB_AI.LUA")

local this = {}

function PreloadAI(object)
	CASCADE_SHADOWMAP_DEFERED = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\CASCADE_SHADOWMAP_DEFERED.LUA")
	SUN = MEDIA_Preload(".\\LUA\\OBJECTS\\SUN.LUA")
	FOG_BLUR = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\FOG_BLUR.LUA")
	RENDERLOOP = MEDIA_Preload(".\\LUA\\RENDERLOOP.LUA")
	TONEMAP = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\TONE_MAPPING.LUA")
	VOLUMETRIC_FOG = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\VOLUMETRIC_FOG.LUA")
	AFTER_LIGHTING_OPAQUE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\AFTER_LIGHTING_OPAQUE.LUA")

	return MediasToPreload
end

function EventFinishedLoaded(finished)
	if finished == this.NewCubeMapIndex then
		this.NewCubeMapIndex = nil

		_EngineFuncs[359](CASCADE_SHADOWMAP_DEFERED, "SetCubeMap", finished)

		if this.CubeMapIndex ~= nil then
			_EngineFuncs[296](this.CubeMapIndex)
		end

		this.CubeMapIndex = finished
	end

	if finished == this.NewCubeMapForProbeIndex then
		this.NewCubeMapForProbeIndex = nil

		_EngineFuncs[359](CASCADE_SHADOWMAP_DEFERED, "SetCubeMapForProbe", finished)

		if this.CubeMapForProbeIndex ~= nil then
			_EngineFuncs[296](this.CubeMapForProbeIndex)
		end

		this.CubeMapForProbeIndex = finished
	end
end

local function SetFogBlur(fogEnable, fogIntensity, fogColor, alphaMax, addBright, FogMaxZ)
	_EngineFuncs[359](RENDERLOOP, "SetBlurFog", fogEnable)

	if fogEnable then
		_EngineFuncs[359](FOG_BLUR, "BlurFog_SetFogIntensity", fogIntensity)
		_EngineFuncs[359](FOG_BLUR, "BlurFog_SetAlphaMax", alphaMax)
		_EngineFuncs[359](FOG_BLUR, "BlurFog_SetColor", fogColor)
		_EngineFuncs[359](FOG_BLUR, "BlurFog_SetAddBright", addBright)
		_EngineFuncs[359](FOG_BLUR, "BlurFog_SetBlurSize", 20)
		_EngineFuncs[359](FOG_BLUR, "BlurFog_SetMaxZ", FogMaxZ)
	end
end

function SetAtmospherEnable(bValue, CenterRadiusW)
	this.EarthEnable = bValue
	this.EarthCenterRadiusW = CenterRadiusW

	_EngineFuncs[353](RENDERLOOP, 10, this.EarthEnable, this.Atmosphere_Color, this.Atmosphere_Strength, this.Atmosphere_Thickness, this.Atmosphere_SecondPass)
	_EngineFuncs[358](RENDERLOOP, "AtmospherOverRide", this.EarthCenterRadiusW or false)
end

function OnLoadWorld(params)
	local newCubeMap = params.CubeMap or ".\\DATA\\MAPS\\Cubemap\\Cubemap_Orion_02.dds"
	newCubeMap = _FFILocalFuncs[111](newCubeMap)

	if newCubeMap ~= this.CubeMap then
		if this.NewCubeMapIndex ~= nil then
			_EngineFuncs[296](this.NewCubeMapIndex)
		end

		this.CubeMap = newCubeMap
		this.NewCubeMapIndex = _CScript.S04260337395015127791801002349857(this.CubeMap)
	end

	if params.CubeMapForProbe ~= nil then
		local newCubeMapForProbe = _FFILocalFuncs[111](params.CubeMapForProbe)

		if newCubeMapForProbe ~= this.CubeMapForProbe then
			if this.NewCubeMapForProbeIndex ~= nil then
				_EngineFuncs[296](this.NewCubeMapForProbeIndex)
			end

			this.CubeMapForProbe = newCubeMapForProbe
			this.NewCubeMapForProbeIndex = _CScript.S04260337395015127791801002349857(this.CubeMapForProbe)
		end
	end

	if params.SunPosition ~= nil then
		this.SunMat = _FFILocalFuncs[146](Vector4(), params.SunPosition)
	end

	this.SunEnable = params.SunEnable
	this.EarthEnable = params.EarthEnable == nil or params.EarthEnable
	this.SunSpeed = params.Speed
	this.SunColor = params.SunColor
	this.SunGodRays = params.SunGodRays
	this.CubeMapStrength = params.CubeMapStrength
	this.Atmosphere_Color = params.Atmosphere_Color
	this.Atmosphere_Strength = params.Atmosphere_Strength
	this.Atmosphere_Thickness = params.Atmosphere_Thickness
	this.Atmosphere_SecondPass = params.Atmosphere_SecondPass
	this.ProbeBounceFactor = params.ProbeBounceFactor or 1
	this.AmbiantLight = params.AmbiantLight or Vector4()
	this.SSAO_M = params.SSAO_M or 40
	this.SSAO_Radius = params.SSAO_Radius or 10
	this.Map_SSR_Factor = params.Map_SSR_Factor or 1
	this.FogParam = params.FogParam or Vector4(0, 0, 0.5, 0)
	this.FogColor = params.FogColor or Vector4(1, 1, 1, 0)
	this.GlobalBrightness = params.GlobalBrightness
	this.ToneFactor = params.ToneFactor

	_EngineFuncs[359](VOLUMETRIC_FOG, "Reset")
	_EngineFuncs[359](SUN, "SetParameters", this.SunMat, this.SunSpeed, this.SunEnable, this.EarthEnable, this.SunColor, this.SunGodRays)
	_EngineFuncs[358](RENDERLOOP, "SkyActivated", this.EarthEnable, this.Atmosphere_Color, this.Atmosphere_Strength, this.Atmosphere_Thickness, this.Atmosphere_SecondPass)
	_EngineFuncs[353](RENDERLOOP, 10, this.EarthEnable, this.Atmosphere_Color, this.Atmosphere_Strength, this.Atmosphere_Thickness, this.Atmosphere_SecondPass)
	_EngineFuncs[358](RENDERLOOP, "AtmospherOverRide", this.EarthCenterRadiusW or false)
	_EngineFuncs[358](RENDERLOOP, "ProbeBounceFactor", this.ProbeBounceFactor)
	_EngineFuncs[358](RENDERLOOP, "AMBIANT_LIGHT", this.AmbiantLight)
	_EngineFuncs[358](RENDERLOOP, "LEVEL1_SSAO", math.min(math.max(0, this.SSAO_M), 200))
	_EngineFuncs[358](RENDERLOOP, "LEVEL2_SSAO", math.min(math.max(4, this.SSAO_Radius), 32))
	_EngineFuncs[358](RENDERLOOP, "MAP_SSR_FACTOR", math.min(math.max(0, this.Map_SSR_Factor), 1))
	_EngineFuncs[358](TONEMAP, "GLOBAL_EVAL_MULTIPLICATOR", this.GlobalBrightness or 1)
	_EngineFuncs[358](TONEMAP, "TONE_CURVE", this.ToneFactor or 0.65)

	if params.CubeMapPosition ~= nil then
		this.CubeMapMat = _FFILocalFuncs[146](Vector4(), params.CubeMapPosition)
	end

	this.CubeMapFollowSun = params.CubeMapFollowSun

	_EngineFuncs[359](CASCADE_SHADOWMAP_DEFERED, "SetCubeMapPosition", this.CubeMapMat, this.CubeMapFollowSun)
	_EngineFuncs[358](CASCADE_SHADOWMAP_DEFERED, "SKYSTRENGHT", this.CubeMapStrength or 1.5)
	_EngineFuncs[358](AFTER_LIGHTING_OPAQUE, "SKYSTRENGHT", this.CubeMapStrength or 1.5)
	_EngineFuncs[358](AFTER_LIGHTING_OPAQUE, "FogParam", this.FogParam)
	_EngineFuncs[358](AFTER_LIGHTING_OPAQUE, "FogColor", this.FogColor)

	this.FogBlurEnable = params.FogBlurEnable ~= nil and params.FogBlurEnable
	this.FogBlurColor = params.FogBlurColor or Vector4(1, 1, 1, 1)
	this.FogBlurIntensity = params.FogBlurIntensity or 0.1
	this.FogBlurAlphaMax = params.FogBlurAlphaMax or 0.5
	this.FogBlurAddBright = params.FogBlurAddBright or 0
	this.FogBlurMaxZ = params.FogBlurMaxZ or 200000

	SetFogBlur(this.FogBlurEnable, this.FogBlurIntensity, this.FogBlurColor, this.FogBlurAlphaMax, this.FogBlurAddBright, this.FogBlurMaxZ)
end
