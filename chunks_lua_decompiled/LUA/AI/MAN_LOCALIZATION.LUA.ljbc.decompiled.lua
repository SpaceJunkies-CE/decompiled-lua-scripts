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
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")

MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")

function LogOutLoca(...)
	_EngineFuncs[345](1, "##C5ff[LOC]", ...)
end

ShortToTrack = {
	KR = "kr-KR",
	DE = "de-DE",
	ZH = "zh-HK",
	CH = "zh-CN",
	ES = "es-ES",
	FR = "fr-FR",
	JA = "ja-JP",
	EN = "en-US"
}

function GetShortNameFromIso3166(wantedIso3166)
	for iso639, iso3166 in pairs(ShortToTrack) do
		if iso3166 == wantedIso3166 then
			return iso639
		end
	end

	return nil
end

function InitAI()
	this = {
		TextLanguageShortNamesTable = {
			"EN",
			"FR",
			"ES",
			"DE",
			"CH",
			"ZH",
			"KR",
			"JA"
		},
		TextLanguageParams = {
			EN = {
				Scale = 1,
				FractionSeparatorIsComa = false,
				HeightInMeter = false,
				Keyboard = "us",
				ThousandSeparator = ","
			},
			FR = {
				Scale = 1,
				FractionSeparatorIsComa = true,
				HeightInMeter = true,
				Keyboard = "fr",
				ThousandSeparator = " "
			},
			ES = {
				Scale = 1,
				FractionSeparatorIsComa = true,
				HeightInMeter = true,
				Keyboard = "us",
				ThousandSeparator = " "
			},
			DE = {
				Scale = 1,
				FractionSeparatorIsComa = true,
				HeightInMeter = true,
				Keyboard = "us",
				ThousandSeparator = " "
			},
			CH = {
				Scale = 0.7,
				FractionSeparatorIsComa = true,
				HeightInMeter = true,
				Keyboard = "us",
				ThousandSeparator = ","
			},
			ZH = {
				Scale = 0.7,
				FractionSeparatorIsComa = true,
				HeightInMeter = true,
				Keyboard = "us",
				ThousandSeparator = ","
			},
			KR = {
				Scale = 0.7,
				FractionSeparatorIsComa = false,
				HeightInMeter = true,
				Keyboard = "us",
				ThousandSeparator = ","
			},
			JA = {
				Scale = 0.7,
				FractionSeparatorIsComa = true,
				HeightInMeter = true,
				Keyboard = "us",
				ThousandSeparator = ","
			}
		},
		VoiceLanguagesTable = {
			{
				short = "EN",
				long = "English(US)"
			},
			{
				short = "FR",
				long = "French(France)"
			},
			{
				short = "ES",
				long = "Spanish(Spain)"
			},
			{
				short = "DE",
				long = "German"
			},
			{
				nameLocId = "LANGUAGE_CH_AUDIO",
				short = "CH",
				long = "Chinese(PRC)"
			},
			{
				nameLocId = "LANGUAGE_ZH_AUDIO",
				short = "ZH",
				long = "Chinese(HK)"
			},
			{
				short = "KR",
				long = "Korean"
			},
			{
				short = "JA",
				long = "Japanese"
			}
		}
	}
	this.defaultLanguageShortName = this.TextLanguageShortNamesTable[1]
	this.currentLanguageShortName = ""
	this.defaultVoiceLanguageShortName = this.VoiceLanguagesTable[1].short
	this.currentVoiceLanguageShortName = ""
	this.LocaDBDev = dofile(".\\LUA\\LOCA_DB.LUA")
	this.LocaDBEnglish = dofile(".\\LUA\\LOCALIZATION\\language_en.LUA")
	this.LocaDB = dofile(".\\LUA\\LOCALIZATION\\language_" .. this.defaultVoiceLanguageShortName .. ".LUA")

	for k, shortName in pairs(this.TextLanguageShortNamesTable) do
		_CScript.S037109171887928465112493023498570398(".\\LUA\\LOCALIZATION\\language_" .. shortName .. ".LUA")
	end

	_EngineFuncs[377](265, "OnSaveReady")
	OnSaveReady()
end

function OnSaveReady()
	local languageShortName = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "Language") or this.defaultLanguageShortName

	if string.len(languageShortName) > 2 then
		languageShortName = this.defaultLanguageShortName
	end

	if GetTextLanguageIndex(languageShortName) == 0 then
		languageShortName = this.defaultLanguageShortName
	end

	SetLanguageFromShortName(languageShortName)

	local voiceLanguageShortName = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "VoiceLanguage") or this.defaultVoiceLanguageShortName

	if string.len(voiceLanguageShortName) > 2 then
		voiceLanguageShortName = this.defaultVoiceLanguageShortName
	end

	if GetVoiceLanguageIndex(voiceLanguageShortName) == 0 then
		voiceLanguageShortName = this.defaultVoiceLanguageShortName
	end

	SetVoiceLanguageFromShortName(voiceLanguageShortName)
end

function SetLanguageFromShortName(newLanguage, params)
	if string.lower(newLanguage) ~= string.lower(this.currentLanguageShortName) then
		LogOutLoca("TEXT (OASIS): " .. newLanguage)

		this.LocaDB = dofile(".\\LUA\\LOCALIZATION\\language_" .. string.lower(newLanguage) .. ".LUA")

		if this.LocaDB == nil and newLanguage ~= this.defaultLanguageShortName then
			SetLanguageFromShortName(this.defaultLanguageShortName)
		end

		this.currentLanguageShortName = newLanguage
		this.currentLanguageParams = this.TextLanguageParams[this.currentLanguageShortName]
		local lang = string.lower(newLanguage)

		_CScript.S02281495440371704980983602349857039(lang)
		_CScript.S0927116639285081164058460234985703984251(lang)
		_CScript.S005307577209384081612750023498570398425146325(lang)

		if params and params.Save == "now" then
			_EngineFuncs[359](MAN_SAVE, "SAVE_LocalSet", "Language", newLanguage)
			_EngineFuncs[359](MAN_SAVE, "SAVE_Set", "Language", newLanguage)
		elseif params and params.Save == "deferred" then
			_EngineFuncs[359](MAN_SAVE, "SAVE_LocalSetDeferred", "Language", newLanguage)
			_EngineFuncs[359](MAN_SAVE, "SAVE_SetDeferred", "Language", newLanguage)
		end

		OnTextLanguageChange()
	end
end

function SetLanguageFromIso3166(iso3166)
	local shortName = GetShortNameFromIso3166(iso3166)

	LogOutLoca("SetLanguageFromIso3166", shortName, "=>", shortName)

	if shortName == nil then
		return false
	end

	SetLanguageFromShortName(shortName, {
		Save = "now"
	})
	SetVoiceLanguageFromShortName(shortName, {
		Save = "now"
	})

	return true
end

function SetVoiceLanguageFromShortName(newLanguage, params)
	local longName = GetVoiceLongNameFromShortName(newLanguage)

	if longName ~= nil then
		if string.upper(newLanguage) ~= string.upper(this.currentVoiceLanguageShortName) then
			_CScript.S09040646384832353825756802349857039(longName)
			LogOutLoca("VOICE (WWISE):" .. longName)

			this.currentVoiceLanguageShortName = newLanguage

			if params and params.Save == "now" then
				_EngineFuncs[356](MAN_SAVE, "SAVE_LocalSet", "VoiceLanguage", newLanguage)
				_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "VoiceLanguage", newLanguage)
			elseif params and params.Save == "deferred" then
				_EngineFuncs[356](MAN_SAVE, "SAVE_LocalSetDeferred", "VoiceLanguage", newLanguage)
				_EngineFuncs[356](MAN_SAVE, "SAVE_SetDeferred", "VoiceLanguage", newLanguage)
			end

			_CScript.S092810362399888141039054023498570398425146325(newLanguage)
		end
	else
		LogOutLoca("VOICE (WWISE): Unsupported language: " .. newLanguage .. " keeping current: " .. this.currentVoiceLanguageShortName)
	end
end

function GetVoiceLongNameFromShortName(shortName)
	local longName = nil

	for k, v in pairs(this.VoiceLanguagesTable) do
		if v ~= nil and v.short == shortName and v.long ~= nil then
			longName = v.long
		end
	end

	return longName
end

function GetTextLanguageShortName()
	return this.currentLanguageShortName
end

function GetTextLanguageIndex(shortName)
	name = string.upper(shortName or this.currentLanguageShortName)

	for i, registerName in ipairs(this.TextLanguageShortNamesTable) do
		if string.upper(registerName) == name then
			return i
		end
	end

	return 0
end

function GetVoiceLanguageIndex(shortName)
	name = string.upper(shortName or this.currentVoiceLanguageShortName)

	for i, lang in ipairs(this.VoiceLanguagesTable) do
		if string.upper(lang.short) == name then
			return i
		end
	end

	return 0
end

function SetTextLanguageFromIndex(newIndex)
	LogOutLoca("SetLanguage from Index:" .. newIndex)

	if newIndex ~= 0 and newIndex ~= nil and newIndex <= #this.TextLanguageShortNamesTable then
		SetLanguageFromShortName(this.TextLanguageShortNamesTable[newIndex], {
			Save = "deferred"
		})
	end
end

function SetVoiceLanguageFromIndex(newIndex)
	if newIndex ~= 0 and newIndex ~= nil and newIndex <= #this.VoiceLanguagesTable then
		SetVoiceLanguageFromShortName(this.VoiceLanguagesTable[newIndex].short, {
			Save = "deferred"
		})
	end
end

function GetTextLanguageShortNamesTable()
	return this.TextLanguageShortNamesTable
end

function GetTextLanguageLocNamesTable()
	if TextLanguageLocNamesTable == nil then
		TextLanguageLocNamesTable = {}
		local i = 1

		while i <= #this.TextLanguageShortNamesTable do
			TextLanguageLocNamesTable[i] = "LANGUAGE_" .. string.upper(this.TextLanguageShortNamesTable[i])
			i = i + 1
		end
	end

	return TextLanguageLocNamesTable
end

function GetVoiceLanguageLocNamesTable()
	if VoiceLanguageLocNamesTable == nil then
		local otherLocId = {}

		for _, info in ipairs(this.VoiceLanguagesTable) do
			if info.nameLocId then
				otherLocId[info.short] = info.nameLocId
			end
		end

		VoiceLanguageLocNamesTable = {}

		for i, short in ipairs(this.TextLanguageShortNamesTable) do
			if otherLocId[short] ~= nil then
				table.insert(VoiceLanguageLocNamesTable, otherLocId[short])
			else
				table.insert(VoiceLanguageLocNamesTable, "LANGUAGE_" .. short)
			end
		end
	end

	return VoiceLanguageLocNamesTable
end

function OnTextLanguageChange()
	_EngineFuncs[387](264)
end

function MAN_LOCA_GetNumber(value)
	local params = this.currentLanguageParams

	if params then
		if params.ThousandSeparator then
			local newval = ""
			local index = string.find(value, "%.")

			if index == nil then
				index = string.len(value) + 1
			end

			if index > 4 then
				newval = string.sub(value, index - 3)
				index = index - 4

				while index > 3 do
					newval = string.sub(value, index - 2, index) .. params.ThousandSeparator .. newval
					index = index - 3
				end

				value = string.sub(value, 1, index) .. params.ThousandSeparator .. newval
			end
		end

		if params.FractionSeparatorIsComa then
			value = string.gsub(value, "%.", ",")
		end
	end

	return value
end

function MAN_LOCA_GetHeight(value, params)
	if this.currentLanguageParams and not this.currentLanguageParams.HeightInMeter then
		local feet = value * 3.28084
		local roundFeet = math.floor(feet)

		if params and params.NoInch then
			return string.format("%d'", roundFeet)
		else
			local inch = math.floor((feet - roundFeet) * 12)

			return string.format("%d'%d''", roundFeet, inch)
		end
	end

	local stringValue = nil

	if params and params.NoCm then
		stringValue = string.format("%d", math.floor(value))
	else
		stringValue = string.format("%.2f", value)
	end

	stringValue = MAN_LOCA_GetNumber(stringValue)

	return stringValue .. " " .. MAN_LOCA_GetText("MENU_UNITMETER")
end

function MAN_LOCA_GetKeyboardType()
	if this.currentLanguageParams and this.currentLanguageParams.Keyboard then
		return this.currentLanguageParams.Keyboard
	end

	return "us"
end

function MAN_LOCA_GetAlternativeHeight(value)
	if this.currentLanguageParams and not this.currentLanguageParams.HeightInMeter then
		local stringValue = string.format("%.2f", value)
		stringValue = MAN_LOCA_GetNumber(stringValue)

		return stringValue .. " " .. MAN_LOCA_GetText("MENU_UNITMETER")
	end

	return nil
end

function MAN_LOCA_GetRelativeScale()
	if this.currentLanguageParams then
		return this.currentLanguageParams.Scale or 1
	end
end

function MAN_LOCA_GetText(txt_key)
	local text = this.LocaDB[txt_key]

	if text == nil then
		text = this.LocaDBEnglish[txt_key]

		if text == nil then
			text = this.LocaDBDev[txt_key]

			if text == nil then
				text = txt_key
			end
		end
	end

	return text
end
