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

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
local MANHUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local KillLogsTexture = nil
local KillLogsTextureWidth = 800
local KillLogsTextureHeight = 300
local KillLogsSafeborderSize = 3
local KillLogsWidth = KillLogsTextureWidth - 2 * KillLogsSafeborderSize
local KillLogsHeight = KillLogsTextureHeight - 2 * KillLogsSafeborderSize
local TimeDisplayed = 5000
local RatioDisappear = 0.5
local RatioAppear = 0.05
local MinimumWidth = 300
local Borders = 20
local MaxLines = 1
local TextScale = 1.5
local KillDatas = {}
local PlayerIconSize = Vector2(50, 50)
local WeaponIconSize = Vector2(250, 250)
local IngameScreenWidth = 15
local LineHeight = KillLogsHeight / MaxLines
local LineWidthBase = WeaponIconSize.x + Borders
local IsSpectator = nil
local CanShowKillLogs = true

function ToScreen(vector, scale)
	scale = scale or 1
	local screenVector = vector:Clone()
	screenVector.x = vector.x * KillLogsWidth
	screenVector.y = vector.y * KillLogsHeight
	screenVector.z = vector.z * KillLogsWidth
	screenVector.w = vector.w * KillLogsHeight
	local center = Vector2(screenVector.x + screenVector.z, screenVector.y + screenVector.w) / 2
	local size = Vector2(screenVector.z - screenVector.x, screenVector.w - screenVector.y)
	size = size * scale
	local vectorRet = Vector4(center.x - size.x * 0.5, center.y - size.y * 0.5, center.x + size.x * 0.5, center.y + size.y * 0.5)

	return vectorRet
end

local FontShader = _EngineFuncs[292]([[
	float alpha = vector0.a;
	float4 C = FETCHCLAMP_B(tx0,TexCoord);
#define BS 3
	float Border = 1-clamp(pow(C.g/BS-0.5,6),0,1);
	C.a = C.r;
	C.rgb = C.a-Border*1.0;
	C.a += Border*100;
	C.rgb *= vector0.rgb;
	C.rgb = C.bgr;
	C = clamp(C,0,1);
	C.a *= alpha;
	//RETURN(pow(C,2.2));
	RETURN(C);
]])
local PlainColorShader = _EngineFuncs[292]([[
	float4 R = vector0;
	R.a = 1;
	RETURN(R);
]])
local AlphaImageShader = _EngineFuncs[292]([[
	float4 result = vector0.a;
	float4 img = FETCHCLAMP_B(tx0, TexCoord);
	result.a = img.a * vector0.a;
	float gamma = vector1.r;
	RETURN(pow(result,gamma));
]])
local ImageShader = _EngineFuncs[292]([[
	float a = vector0.a;
	float4 result = FETCHCLAMP_B(tx0, TexCoord);
	float gamma = vector1.r;
	result.a *= a;
	RETURN(pow(result,gamma));
]])

function PreloadKillLogs()
	KillLogsImage = MEDIA_Preload(".\\DATA\\Assets\\UI\\KillLogPlaceholder.png")
	CrownLogo = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusKing.png")
	HeadShotLogo = MEDIA_Preload("./DATA/Assets/UI/GravityGun_Crosshairs.png")
	CrushLogo = MEDIA_Preload("./DATA/Assets/UI/KillLog/CRUSHED.png")
	OutOfAreaLogo = MEDIA_Preload("./DATA/Assets/UI/KillLog/OUTZONE.png")
	KillLogsFontIndex = MEDIA_Preload(Font_ToString(FONTS.Intel_Alternatif))
	KillLogsTexture = MEDIA_Preload("W:" .. KillLogsTextureWidth .. " H:" .. KillLogsTextureHeight .. " B:4 T:0 Z:0 S:0 M:1 C:0 [KILLLOGS" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	KillLogsScreen = MEDIA_Preload("2 2 0 [KILLOGS_SCREEN] MODEL")
	KillLogsScreenTextureToReplace = MEDIA_Preload("W:16 H:16 M:1 B:4 T:0 Z:0 D:1 C:FFFFFFFF [stock] VOID")
end

function GetKillLogsTexture()
	return KillLogsTexture
end

function InitKillLogs()
	_EngineFuncs[275](KillLogsScreen, KillLogsScreenTextureToReplace, KillLogsTexture, "D")
	_CScript.S08720741047313012357786202349857039842514632527(KillLogsScreen, true)

	IsSpectator = _CScript.S06701413753424859944311602349857039()
	IsMouse = _CScript.S0012161490807920329185850234985703984251463("mouse")

	_EngineFuncs[377](197, "OnMenuEnter")
	_EngineFuncs[377](198, "OnMenuExit")
end

function OnMenuEnter()
	HideKillLogs("menu")
end

function OnMenuExit()
	ShowKillLogs("menu")
end

function UpdatePreCamKillLogs()
	local headMat = _EngineFuncs[352](CameraLua, 1)

	if headMat and not IsSpectator and CanShowKillLogs then
		local KillLogsMat = headMat:Clone()
		local ingameScreenHeight = IngameScreenWidth * KillLogsHeight / KillLogsWidth
		local scale = KillDatas and KillDatas[1] and KillDatas[1].Scale or 1
		ingameScreenWidth = IngameScreenWidth * scale
		local ingameScreenHeight = ingameScreenHeight * scale
		local delta = KillDatas and KillDatas[1] and KillDatas[1].Delta or Vector4(0)
		local lpos = Vector4(0, 10, -60) + delta

		if IsMouse then
			local windowSize = _CScript.S0112003957209353014246120234985703984()
			lpos = lpos + Vector4(0, 46.46 * windowSize.y / windowSize.x - 15, 0)
		end

		KillLogsMat.T = KillLogsMat.T + headMat * lpos
		KillLogsMat.I = KillLogsMat.I * ingameScreenWidth
		KillLogsMat.J = KillLogsMat.J * ingameScreenHeight

		_CScript.S08550122798525662615856702349857039842514(KillLogsScreen, 0, KillLogsMat)
		AddFBXToScene_UI_Transparency(KillLogsScreen, 1, Vector4())
	end
end

function UpdateKillLogs()
	for key, killLine in ipairs(KillDatas) do
		local timeElapsed = _CScript.S09231836102136961342571202349857039() - killLine.Timestamp

		if TimeDisplayed <= timeElapsed then
			table.remove(KillDatas, key)

			NeedToRenderKillLogs = true
		end
	end

	if #KillDatas > 0 then
		UpdatePreCamKillLogs()
	end

	local c = #KillDatas

	for lineNumber = c, 1, -1 do
		local lineDatas = KillDatas[lineNumber]
		local timeElapsed = _CScript.S09231836102136961342571202349857039() - lineDatas.Timestamp

		if timeElapsed < RatioDisappear * TimeDisplayed then
			lineDatas.LineAlpha = 1
		else
			local time = RatioDisappear * TimeDisplayed - timeElapsed
			local totalTime = RatioDisappear * (1 - TimeDisplayed)
			local factor = math.min(math.max(0, time / totalTime), 1)
			lineDatas.LineAlpha = _CScript.S026414473385570074520150023498(1, 0, factor^1.5)
			NeedToRenderKillLogs = true
		end

		lineDatas.InitialDelta = lineDatas.InitialDelta or lineDatas.Delta
		lineDatas.Delta = lineDatas.InitialDelta * math.min(math.max(0, 1 - timeElapsed / (RatioAppear * TimeDisplayed)), 1)^0.3333333333333333
		lineDatas.InitialScale = lineDatas.InitialScale or lineDatas.Scale
		lineDatas.Scale = _CScript.S026414473385570074520150023498(1, lineDatas.InitialScale, math.min(math.max(0, 1 - timeElapsed / (RatioAppear * TimeDisplayed)), 1)^0.3333333333333333)
	end
end

local ColorList = {
	Vector4(1, 0, 0, 1),
	Vector4(1, 0.5, 0, 1),
	Vector4(1, 1, 0, 1),
	Vector4(1, 0, 1, 1),
	Vector4(0, 1, 0, 1)
}
NeedToRenderKillLogs = false

function RenderKillLogs()
	if not NeedToRenderKillLogs then
		return
	end

	NeedToRenderKillLogs = false

	_FFILocalFuncs[178](KillLogsTexture)
	_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 0))
	_FFILocalFuncs[195]()
	_CScript.S020404203148888902198902023498570398425146325()
	_FFILocalFuncs[16](KillLogsFontIndex)

	local c = #KillDatas

	for lineNumber = c, 1, -1 do
		_CScript.S018708812555776940187910023498570398(TextScale, TextScale)

		local lineDatas = KillDatas[lineNumber]
		local lineAlpha = lineDatas.LineAlpha
		local lineBottomPos = (#KillDatas - lineNumber) * LineHeight
		local lineMidHeight = KillLogsSafeborderSize + lineBottomPos + LineHeight * 0.5

		if lineDatas.King then
			local kingExtent = _FFILocalFuncs[185](name or lineDatas.KingName)
			local lineTotalWidth = LineWidthBase + kingExtent.z
			local pixelOverflow = 0

			if KillLogsWidth < lineTotalWidth then
				pixelOverflow = lineTotalWidth - KillLogsWidth
			end

			local kingTextScale = nil

			if pixelOverflow > 0 then
				kingTextScale = TextScale * (kingExtent.z - pixelOverflow) / kingExtent.z
			else
				kingTextScale = TextScale
			end

			_CScript.S018708812555776940187910023498570398(kingTextScale, TextScale)

			local kingExtent = _FFILocalFuncs[185](lineDatas.KingName)
			lineTotalWidth = LineWidthBase + kingExtent.z
			local sideBorder = math.floor(math.max(0, KillLogsWidth - lineTotalWidth) / 2)
			local cursor = KillLogsSafeborderSize + sideBorder
			local crownColor = Vector4(1, 0, 1, 1)
			crownColor.w = lineAlpha

			_CScript.S089301670716120038480552023498570398(0, crownColor)
			_CScript.S089301670716120038480552023498570398(1, Vector4(1))
			_CScript.S0891183274272391766701500234985703984(0, CrownLogo)

			local newWeaponIconSize = 0.5 * WeaponIconSize
			local weaponIconRect = Vector4(cursor, lineMidHeight - newWeaponIconSize.y * 0.5, cursor + newWeaponIconSize.x, lineMidHeight + newWeaponIconSize.y * 0.5)
			cursor = cursor + newWeaponIconSize.x + Borders
			weaponIconRect = weaponIconRect + Vector4(0, kingExtent.w / 6, 0, kingExtent.w / 6)

			_CScript.S01181055763692645060762502349857(weaponIconRect, ImageShader)

			local kingRect = Vector4(cursor + kingExtent.z, lineMidHeight + kingExtent.w / 6, cursor + kingExtent.z, lineMidHeight + kingExtent.w / 6)
			local kingColor = lineDatas.KingColor:Clone()
			kingColor.w = lineAlpha

			_FFILocalFuncs[187](kingRect, kingColor, lineDatas.KingName, FontShader)
		else
			local killedExtent = _FFILocalFuncs[185](name or lineDatas.KilledName)
			local lineTotalWidth = LineWidthBase + killedExtent.z
			local killerExtent = nil
			local killedRatio = 1

			if not lineDatas.IsASuicide then
				killerExtent = _FFILocalFuncs[185](name or lineDatas.KillerName)
				lineTotalWidth = killerExtent.z + Borders + lineTotalWidth
				killedRatio = killedExtent.z / (killedExtent.z + killerExtent.z)
			end

			local pixelOverflow = 0

			if KillLogsWidth < lineTotalWidth then
				pixelOverflow = lineTotalWidth - KillLogsWidth
			end

			local killedTextScale, killerTextScale = nil

			if pixelOverflow > 0 then
				killedTextScale = TextScale * (killedExtent.z - killedRatio * pixelOverflow) / killedExtent.z

				if not lineDatas.IsASuicide then
					killerTextScale = TextScale * (killerExtent.z - (1 - killedRatio) * pixelOverflow) / killerExtent.z
				end
			else
				killedTextScale = TextScale

				if not lineDatas.IsASuicide then
					killerTextScale = TextScale
				end
			end

			_CScript.S018708812555776940187910023498570398(killedTextScale, TextScale)

			local killedExtent = _FFILocalFuncs[185](name or lineDatas.KilledName)
			lineTotalWidth = LineWidthBase + killedExtent.z

			if not lineDatas.IsASuicide then
				_CScript.S018708812555776940187910023498570398(killerTextScale, TextScale)

				killerExtent = _FFILocalFuncs[185](name or lineDatas.KillerName)
				lineTotalWidth = killerExtent.z + Borders + lineTotalWidth
			end

			local sideBorder = math.floor(math.max(0, KillLogsWidth - lineTotalWidth) / 2)
			local cursor = KillLogsSafeborderSize + sideBorder

			if not lineDatas.IsASuicide then
				_CScript.S018708812555776940187910023498570398(killerTextScale, TextScale)

				local killerRect = Vector4(cursor + killerExtent.z, lineMidHeight + killerExtent.w / 6, cursor + killerExtent.z, lineMidHeight + killerExtent.w / 6)
				cursor = cursor + killerExtent.z + Borders
				local killerColor = lineDatas.KillerColor:Clone()
				killerColor.w = lineAlpha

				_FFILocalFuncs[187](killerRect, killerColor, name or lineDatas.KillerName, FontShader)
			end

			local weaponIconRect = Vector4(cursor, lineMidHeight - WeaponIconSize.y * 0.5, cursor + WeaponIconSize.x, lineMidHeight + WeaponIconSize.y * 0.5)

			if lineDatas.IsHeadshot then
				local weaponColor = Vector4(1, 0, 1, 1)
				weaponColor.w = lineAlpha

				_CScript.S089301670716120038480552023498570398(0, weaponColor)
				_CScript.S089301670716120038480552023498570398(1, Vector4(lineDatas.IconGamma))
				_CScript.S0891183274272391766701500234985703984(0, HeadShotLogo)
				_CScript.S01181055763692645060762502349857(weaponIconRect, ImageShader)
			end

			local weaponColor = Vector4(1, 0, 1, 1)
			weaponColor.w = lineAlpha

			_CScript.S089301670716120038480552023498570398(0, weaponColor)
			_CScript.S089301670716120038480552023498570398(1, Vector4(lineDatas.IconGamma))
			_CScript.S0891183274272391766701500234985703984(0, lineDatas.WeaponIcon or KillLogsImage)

			cursor = cursor + WeaponIconSize.x + Borders

			_CScript.S01181055763692645060762502349857(weaponIconRect, ImageShader)
			_CScript.S018708812555776940187910023498570398(killedTextScale, TextScale)

			local killedRect = Vector4(cursor + killedExtent.z, lineMidHeight + killedExtent.w / 6, cursor + killedExtent.z, lineMidHeight + killedExtent.w / 6)
			local killedColor = lineDatas.KilledColor:Clone()
			killedColor.w = lineAlpha

			_FFILocalFuncs[187](killedRect, killedColor, name or lineDatas.KilledName, FontShader)
		end
	end

	_FFILocalFuncs[178]()
	_FFILocalFuncs[16]()
	_CScript.S018708812555776940187910023498570398(1, 1)
end

local HideReason = {}

function HideKillLogs(reason)
	HideReason[reason] = true
	CanShowKillLogs = false
end

function ShowKillLogs(reason)
	HideReason[reason] = nil
	local hasReason = false

	for _, _ in pairs(HideReason) do
		hasReason = true

		break
	end

	CanShowKillLogs = not hasReason
end

function AddKingToLogDisplay(newKing)
	local kingTeamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", newKing)
	local kingPlayerInfos = _EngineFuncs[357](MAN_PLAYER_INFO, "GetValidPlayer", newKing)
	local killInfos = {
		Prio = 10,
		Scale = 2,
		LineAlpha = 1,
		Timestamp = _CScript.S09231836102136961342571202349857039(),
		King = newKing,
		KingColor = kingTeamMedia.UIColor,
		KingName = kingPlayerInfos.Name,
		Delta = Vector4(0, -20, -20)
	}

	AddLineToLogDisplay(killInfos)
end

function AddKillToLogDisplay(killed, killer, weaponID, damageType, isHeadshot)
	local killedTeamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", killed)
	local killedPlayerInfos = _EngineFuncs[357](MAN_PLAYER_INFO, "GetValidPlayer", killed)
	local killInfos = {
		LineAlpha = 1,
		Scale = 1,
		IconGamma = 2.2,
		Timestamp = _CScript.S09231836102136961342571202349857039(),
		Killed = killed,
		IsHeadshot = isHeadshot,
		KilledColor = killedTeamMedia.UIColor,
		KilledName = killedPlayerInfos.Name,
		Delta = Vector4(0, 0, -10)
	}

	if damageType == 12 or damageType == 13 then
		killInfos.WeaponIcon = OutOfAreaLogo
	elseif damageType == 4 then
		killInfos.WeaponIcon = CrushLogo
	elseif weaponID then
		local iconMediaIndex, isReady = _EngineFuncs[357](MAN_DATABASES, "DB_EQUIPMENTS_GetEquipmentTextureMediaIndex", weaponID)

		if iconMediaIndex and isReady then
			killInfos.WeaponIcon = iconMediaIndex
			killInfos.IconGamma = 1
		elseif iconMediaIndex then
			_EngineFuncs[351]("[GPP] Weapon's icon(" .. tostring(weaponID) .. ") does not exist in icons system!")
		else
			_EngineFuncs[351]("[GPP] Weapon's icon(" .. tostring(weaponID) .. ") seems not to be ready for display!")
		end
	end

	if killer and killed ~= killer then
		local killerPlayerInfos = _EngineFuncs[357](MAN_PLAYER_INFO, "GetValidPlayer", killer)
		killInfos.Killer = killer
		killInfos.KillerName = killerPlayerInfos.Name
		local killerTeamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", killer)
		killInfos.KillerColor = killerTeamMedia.UIColor
	else
		killInfos.IsASuicide = true
	end

	AddLineToLogDisplay(killInfos)
end

function AddLineToLogDisplay(struct)
	if MaxLines == 1 and KillDatas[1] then
		local lastdata = KillDatas[1]

		if lastdata.Prio and (not struct.Prio or struct.Prio < lastdata.Prio) then
			return
		end
	end

	table.insert(KillDatas, struct)

	NeedToRenderKillLogs = true

	if MaxLines < #KillDatas then
		table.remove(KillDatas, 1)
	end
end
