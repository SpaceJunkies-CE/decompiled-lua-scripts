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

dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_HOOK.LUA")
dofile(".\\LUA\\AI\\LIB_EASING.LUA")

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local Screen = nil
local Elements = {}
local WantedCircleRatio = 0
local CircleRatioDisplayed = 0
local LoadedAmmoDisplayed = 0
local WantedLoadedAmmo = 0
local AmmoInStockDisplayed = 0
local WantedAmmoInStock = 0
local WarnTimer = 0
local LowAmmoFont, GrabHand, GrabPlayerLua = nil
local Factor = 1
local DefaultTextColor = Vector4(0.6, 0.5, 0.3, 1) * Factor
local ScreenDummy = nil
local AmmoInStockTextPos = Vector2(0.75, 0.25)
local AmmoInStockTextColor = Vector4(0.68, 0.45, 0.2, 1) * Factor
local AmmoInStockTextHighlightColor = Vector4(1, 1, 0.8, 1) * Factor
local LoadedAmmoTextPos = Vector2(0.31, 0.46)
local LoadedAmmoTextColor = Vector4(0.7, 0.5, 0.2, 1) * Factor
local LogoRect = Vector4(0.55, 0.4, 0.95, 0.7)
local LogoRectAligned = Vector4(0.55, LoadedAmmoTextPos.y - 0.2, 0.95, LoadedAmmoTextPos.y + 0.2)
local Logo, FontMediaIndex, BigFontMediaIndex, ScreenMask, ScreenID, ScreenInstanceID, LoadedAmmoText, AmmoPercentageText, LoadedAmmoGauge, AmmoInStockText, LogoImg = nil
local ScreenType = 0
local MaxLoadedAmmo = nil
local UIOnOffShader = _EngineFuncs[292]([[
	float2 ModifiedTC = TexCoord.xy;
	ModifiedTC -= 0.5;
	float OnOffFactor = 1 - vector0.r;
	ModifiedTC.y *= 1+ pow(OnOffFactor*4,2);
	ModifiedTC.x *= 1- OnOffFactor*0.5;
	float CC = 1-clamp((abs(ModifiedTC.y)-0.5) * 1000,0,1);
	ModifiedTC += 0.5;

	float4 screen = FETCHCLAMP_B(tx0, ModifiedTC);
	if( ModifiedTC.x > 1 || ModifiedTC.x < 0 || ModifiedTC.y > 1 || ModifiedTC.y < 0 ){
		discard;
	}
	else
	{
		float factor = OnOffFactor*CC;
		screen.rgba *= (1 + factor*4);
		screen.rgba += factor * float4(1,1,1,1)*0.05;
		//screen = float4(1,0,0,1);
	}
	
	float4 result = float4(0,0,0,0) * OnOffFactor + screen * (1-OnOffFactor);
	
	RETURN(result);
	
]])
local GaugeShader = _EngineFuncs[292]([[
	float2 DistanceToBorder_1 = 1-abs(TexCoord-0.5) * 2;
	float thickness = vector2.r;
	float ratio = vector2.g;
#define BACKGROUNDCOLOR vector3
#define INNERCOLOR vector4
#define BORDERCOLOR vector5
	float4 color = BACKGROUNDCOLOR;
	if (DistanceToBorder_1.x < thickness|| DistanceToBorder_1.y < thickness)
	{
		color = BORDERCOLOR;
	}
	else 
	{
		float localRatio =  TexCoord.x * ( 1 + thickness ) - thickness/2;
		if( localRatio < ratio )
		{
			color = INNERCOLOR;
		}
	}
	color.rgba *= vector1.rgba;
	RETURN(color);
]])
local UICircleGaugeShader = _EngineFuncs[292]([[
	float pi = 3.14;
	
	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	
	float4 C = vector0;
	
	//circle
	float dist = length(centeredCoord);
	float lowerLimit = vector1.g;
	float upperLimit = vector1.b;
	float alpha = max(0,(dist - lowerLimit/2)) *  max(0,(upperLimit/2 - dist));
	C.a = C.a * min(1, alpha/0.0001);
	
	//ratio
	float factor = vector1.r;
	float theta = atan2(-centeredCoord.x,centeredCoord.y);
	theta += ( theta < 0 ) ? 2*pi	: 0;
	float thetaRatio = 1-(theta / (2*pi));
	float factorDist = factor - thetaRatio;
	C.rgb = C.rgb * (2.5 - 1.5 * min(1, factorDist/0.03));
	C.a = C.a * min(1, factorDist/0.001);
	
	RETURN(C);
]])
local UISimpleFlatGaugeShader = _EngineFuncs[292]([[
	float4 C = vector0;
	float factor = vector1.r;
	
	float dist = factor - TexCoord.x;
	C.rgb *= 2.5 - 1.5 * min(1, dist/0.03);
	C.a *= min(1, dist/0.001);
	
	RETURN(C);
]])
local UIImageShader = _EngineFuncs[292]([[
	float4 result = FETCHCLAMP_B(tx0, TexCoord);
	result.rgba *= vector0.rgba;
	//result.a = 1;
	RETURN(result);
]])
local UIColorShader = _EngineFuncs[292]("\tRETURN(vector0);\n")
local UISelfIllumOnOffShader = _EngineFuncs[292]([[
	float2 ModifiedTC = TexCoord.xy;
	ModifiedTC -= 0.5;
	float OnOffFactor = 1 - vector0.r;
	ModifiedTC.y *= 1+ pow(OnOffFactor*4,2);
	ModifiedTC.x *= 1- OnOffFactor*0.5;
	float CC = 1-clamp((abs(ModifiedTC.y)-0.5) * 1000,0,1);
	ModifiedTC += 0.5;

	float4 screen = float4(1,1,1,1);
	if( ModifiedTC.x > 1 || ModifiedTC.x < 0 || ModifiedTC.y > 1 || ModifiedTC.y < 0 )
	{
		screen.a = 0;
	}
	else
	{
		float factor = OnOffFactor * CC;
		screen.a *= (1 + factor*4) ;
		screen.a += factor * 1*0.05;
		screen.a *= vector0.g;
	}
	
	float4 result = float4(0,0,0,0) * OnOffFactor + screen * (1-OnOffFactor);
	
	RETURN(result);
]])

local function FormatNumberToText(input)
	local output = math.floor(input + 0.5)

	if output < 10 then
		output = "0" .. output
	end

	return tostring(output)
end

local function AmmoStockQuickUpdate()
	ResetTimer()

	Screen.DoAmmoInStockQuickUpdate = true
end

function IsScreenOn()
	return Screen.IsOn or _CScript.S06701413753424859944311602349857039() and NetProxy.ScreenIsOn
end

function AmIEmptyOfAmmo()
	return IsScreenInitialized and LoadedAmmoDisplayed ~= -1 and AmmoInStockDisplayed ~= -1 and LoadedAmmoDisplayed + AmmoInStockDisplayed == 0
end

function SetWantedLoadedAmmo(value)
	WantedLoadedAmmo = value

	_EngineFuncs[353](-1, 7, (WantedLoadedAmmo or 0) + (WantedAmmoInStock or 0))
end

function AddWantedLoadedAmmo(value)
	WantedLoadedAmmo = WantedLoadedAmmo + value
end

function RemoveWantedLoadedAmmo(value)
	WantedLoadedAmmo = WantedLoadedAmmo - value
end

function SetWantedCircleRatio(value)
	WantedCircleRatio = value
end

function SetWantedAmmoInStock(value)
	if WantedAmmoInStock then
		WantedAmmoInStock = value

		AmmoStockQuickUpdate()
	end
end

function AddWantedAmmoInStock(value)
	if WantedAmmoInStock then
		WantedAmmoInStock = WantedAmmoInStock + value
		Screen.StockMaxAddStack = Screen.StockMaxAddStack + value
	end
end

function RemoveWantedAmmoInStock(value)
	if WantedAmmoInStock then
		WantedAmmoInStock = WantedAmmoInStock - value
		Screen.StockMaxAddStack = Screen.StockMaxAddStack - value
	end
end

local TextureName = "./DATA/Assets/TextureBank/Specific/GunScreen/gunscreen_basecolor.png"

function PreloadScreen(logoName, optionalLoadedAmmoFontSize, optionalAmmoInStockFontSize)
	RenderDefered = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
	local small_font = FONTS.AmmoScreen
	local big_font = FONTS.AmmoScreenBig
	LowAmmoFont = MEDIA_Preload(Font_ToString(FONTS.PlayerName))

	if logoName then
		Logo = MEDIA_Preload(logoName)
	end

	FontMediaIndex = UIPreloadFont(small_font.Font, optionalAmmoInStockFontSize or small_font.Size, small_font.Options, small_font.Sets)
	BigFontMediaIndex = UIPreloadFont(big_font.Font, optionalLoadedAmmoFontSize or big_font.Size, big_font.Options, big_font.Sets)
	ScreenMask = MEDIA_Preload("./DATA/Assets/TextureBank/Specific/GunScreen/dirtyscreenmask.png")
	Texture = MEDIA_Preload(TextureName)
	ScreenNotifyTextureToReplace = MEDIA_Preload("W:16 H:16 M:1 B:4 T:0 Z:0 D:1 C:FFFFFFFF [stock] VOID")
	ScreenNotifyTexture = MEDIA_Preload("./DATA/Assets/TextureBank/Specific/GunScreen/ScreenWarn.png")
	ScreenNotifyModel = MEDIA_Preload("2 2 1 [LIB_SCREEN_NOTIFY_SCREEN" .. _CScript.S03770792633994897650922102349857039842514() .. "] MODEL")
end

function ResetTimer()
	if Screen then
		Screen.StockTimer = 0
		Screen.StockAddStack = 0
		Screen.StockMaxAddStack = 0
	end
end

function InitScreen(loadedAmmo, bulletsToWarn, ammoInStock, ammoPerLoad, bulletPerShot, sceneMediaIndex, textureName)
	_EngineFuncs[353](-1, 6, (loadedAmmo or 0) + (ammoInStock or 0))

	WantedLoadedAmmo = loadedAmmo
	BulletsToWarn = bulletsToWarn or 1
	WantedAmmoInStock = ammoInStock
	AmmoPerLoad = ammoPerLoad or 1
	BulletPerShot = bulletPerShot or 1
	sceneMediaIndex = sceneMediaIndex or this.SceneMediaIndex
	textureName = textureName or TextureName

	CreateScreen(0, sceneMediaIndex, this.Object, textureName, Vector4(0, 0, 0, 1), DefaultTextColor)

	Elements[1] = {
		OriginScale = 1,
		OriginColor = AmmoInStockTextColor
	}
	Elements[2] = {
		OriginScale = 1,
		OriginColor = LoadedAmmoTextColor
	}
	Elements[3] = {
		OriginScale = 1,
		OriginColor = LoadedAmmoTextColor
	}

	AmmoStockQuickUpdate()
	HOOK_BEFORE("OnHandJustGrab", "SCREEN_OnHandJustGrab")
	HOOK_BEFORE("OnHandUngrab", "SCREEN_OnHandUngrab")

	ScreenDummy = _EngineFuncs[272](sceneMediaIndex, "AmmoScreenDummy")

	_EngineFuncs[275](ScreenNotifyModel, ScreenNotifyTextureToReplace, ScreenNotifyTexture, "D")
	_EngineFuncs[377](180, "UpdateScreenDisplayAI")
end

function InitGaugeScreen(loadedAmmo, bulletsToWarn, maxValue, sceneMediaIndex, textureName)
	WantedLoadedAmmo = loadedAmmo
	BulletsToWarn = bulletsToWarn or 1
	MaxLoadedAmmo = maxValue
	BulletPerShot = 1
	sceneMediaIndex = sceneMediaIndex or this.SceneMediaIndex
	textureName = textureName or TextureName

	CreateScreen(1, sceneMediaIndex, this.Object, textureName, Vector4(0, 0, 0, 1), DefaultTextColor)

	Elements[1] = {
		OriginScale = 1,
		OriginColor = LoadedAmmoTextColor
	}

	AmmoStockQuickUpdate()
end

function InitPercentageScreen(loadedAmmo, bulletsToWarn, maxValue, sceneMediaIndex, textureName)
	WantedLoadedAmmo = loadedAmmo
	BulletsToWarn = bulletsToWarn or 1
	MaxLoadedAmmo = maxValue
	WantedCircleRatio = 0
	BulletPerShot = 1
	sceneMediaIndex = sceneMediaIndex or this.SceneMediaIndex
	textureName = textureName or TextureName

	CreateScreen(3, sceneMediaIndex, this.Object, textureName, Vector4(0, 0, 0, 1), DefaultTextColor)

	Elements[1] = {
		OriginScale = 1,
		OriginColor = LoadedAmmoTextColor
	}

	AmmoStockQuickUpdate()
end

function InitFlatPercentageScreen(loadedAmmo, bulletsToWarn, maxValue, sceneMediaIndex, textureName)
	WantedLoadedAmmo = loadedAmmo
	BulletsToWarn = bulletsToWarn or 1
	MaxLoadedAmmo = maxValue
	WantedCircleRatio = 0
	BulletPerShot = 1
	sceneMediaIndex = sceneMediaIndex or this.SceneMediaIndex
	textureName = textureName or TextureName

	CreateScreen(4, sceneMediaIndex, this.Object, textureName, Vector4(0, 0, 0, 1), DefaultTextColor)

	Elements[1] = {
		OriginScale = 1,
		OriginColor = LoadedAmmoTextColor
	}

	AmmoStockQuickUpdate()
end

local function UpdateGauge()
	if LoadedAmmoDisplayed ~= WantedLoadedAmmo then
		LoadedAmmoDisplayed = WantedLoadedAmmo
		local bumpColor = AmmoInStockTextColor * 1.8
		bumpColor.w = AmmoInStockTextColor.w

		BumpToColor(1, bumpColor, 0.4)
		BumpToScale(1, 1.25, 0.4)

		Screen.NeedNewRender = true
	end
end

local function UpdatePercentage()
	if LoadedAmmoDisplayed ~= WantedLoadedAmmo then
		LoadedAmmoDisplayed = WantedLoadedAmmo
		local bumpColor = AmmoInStockTextColor * 1.8
		bumpColor.w = AmmoInStockTextColor.w

		BumpToColor(1, bumpColor, 0.4)
		BumpToScale(1, 1.25, 0.4)

		Screen.NeedNewRender = true
	end

	if CircleRatioDisplayed ~= WantedCircleRatio then
		CircleRatioDisplayed = WantedCircleRatio
		Screen.NeedNewRender = true
	end
end

local function LaunchLowAmmo()
	if WarnTimer == 0 then
		StartTimeWarn = _CScript.S09231836102136961342571202349857039()
	end

	WarnTimer = 2000
end

local function UpdateLoadedAmmo()
	if LoadedAmmoDisplayed ~= WantedLoadedAmmo then
		if WantedLoadedAmmo < LoadedAmmoDisplayed and WantedLoadedAmmo ~= -1 and AmmoInStockDisplayed ~= -1 and WantedLoadedAmmo + AmmoInStockDisplayed <= BulletsToWarn then
			LaunchLowAmmo()
		end

		LoadedAmmoDisplayed = WantedLoadedAmmo
		local color = nil

		if WantedLoadedAmmo == -1 or BulletsToWarn < WantedLoadedAmmo then
			color = LoadedAmmoTextColor
		else
			color = Vector4(1, 0.01, 0.01, 1)
		end

		FadeToColor(1, color, 0.5)

		if WantedLoadedAmmo == 0 then
			PulseToColor(1, Vector4(1, 0.4, 0.4, 1), 0.5, 0.5, true)
			PulseToScale(1, 1.05, 0.5, 0.5, true)
		else
			StopPulseColor(1)
			StopPulseScale(1)
		end

		local ammoInStockTextbumpColor = color * 1.8
		ammoInStockTextbumpColor.w = 1

		BumpToColor(1, ammoInStockTextbumpColor, 0.4)
		BumpToScale(1, 1.05, 0.4)

		Screen.NeedNewRender = true
	end
end

WarnScale = 0
WarnColor = Vector4()
WarnFactor = 0

function UpdateScreenDisplayAI()
	if AmIEmptyOfAmmo() then
		WarnTimer = 0
	end

	if WarnTimer > 0 and GrabHand and GrabPlayerLua and ScreenDummy then
		local time = _CScript.S09231836102136961342571202349857039() - StartTimeWarn
		local timeRatio = time % 300 / 300
		local finalScale = this.WarnPulseScale or 2.5
		local scaleFactor = _CScript.S026414473385570074520150023498(1, finalScale, timeRatio^0.6666666666666666)
		local mat = _EngineFuncs[285](this.SceneMediaIndex, ScreenDummy)
		local height = 4.5
		local width = 4.5
		mat.I = mat.I * width * scaleFactor
		local tempJ = mat.J:Clone()
		mat.J = -mat.K * height * scaleFactor
		mat.K = tempJ
		local finalHeight = this.WarnPulseHeight or 2.5
		mat.T = mat.T + timeRatio * finalHeight * mat.K

		if INPUT_IsCursorMode() then
			mat.J = 0.4 * mat.J
			mat.I = 0.4 * mat.I
		end

		_EngineFuncs[286](ScreenNotifyModel, mat)
		AddFBXToScene_UI_Transparency(ScreenNotifyModel, (1 - timeRatio)^2)
	end
end

local function UpdateAmmoInStock()
	if WantedAmmoInStock and AmmoInStockDisplayed ~= WantedAmmoInStock then
		local dt = _CScript.S0920048163272665575829650234985703984()
		Screen.StockTimer = Screen.StockTimer - dt / 1000

		if Screen.StockTimer <= 0 then
			local dtfactor = dt * 90 / 1000
			local prefactor = (math.abs(Screen.StockAddStack) / math.abs(Screen.StockMaxAddStack))^0.1
			Screen.StockTimer = _CScript.S026414473385570074520150023498(0.2, 0.05, prefactor^dtfactor)
			local stockDelta = nil

			if WantedAmmoInStock - AmmoInStockDisplayed > 0 then
				if Screen.DoAmmoInStockQuickUpdate then
					stockDelta = WantedAmmoInStock - AmmoInStockDisplayed
				else
					stockDelta = 1

					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_AmmunitionCounterUp")
					PulseToColor(3, AmmoInStockTextHighlightColor, 0.2, 0.1)
					PulseToScale(3, 1.3, 0.2, 0.1)
				end
			else
				stockDelta = WantedAmmoInStock - AmmoInStockDisplayed

				if not Screen.DoAmmoInStockQuickUpdate then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_AmmunitionCounterDown")
					PulseToColor(3, Vector4(1, 0.01, 0.01, 1), 0.2, 0.1)
					PulseToScale(3, 1.3, 0.2, 0.1)
				end
			end

			Screen.StockAddStack = Screen.StockAddStack + stockDelta
			AmmoInStockDisplayed = AmmoInStockDisplayed + stockDelta

			_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_AmmunitionCounter", math.abs(Screen.StockAddStack))

			local maxAmmo = AmmoPerLoad

			if WantedAmmoInStock <= maxAmmo and WantedAmmoInStock >= 0 then
				FadeToColor(3, Vector4(1, 0.01, 0.01, 1), 0.5)
			else
				FadeToColor(3, AmmoInStockTextColor, 0.5)
			end

			if WantedAmmoInStock == 0 then
				PulseToColor(3, Vector4(1, 0.4, 0.4, 1), 0.5, 0.5, true)
			else
				StopPulseColor(3)
			end

			if WantedAmmoInStock - AmmoInStockDisplayed == 0 then
				ResetTimer()
			end

			BumpToColor(3, AmmoInStockTextHighlightColor, 0.4)
			BumpToScale(3, 1.05, 0.4)

			Screen.DoAmmoInStockQuickUpdate = false
			Screen.NeedNewRender = true
		end
	end
end

function UpdateScreen()
	if Screen.Type == 1 then
		UpdateGauge()
	elseif Screen.Type == 3 or Screen.Type == 4 then
		UpdatePercentage()
	else
		UpdateLoadedAmmo()
		UpdateAmmoInStock()
	end

	IsScreenInitialized = true

	UpdateEffects()

	if _CScript.S04350071488714791214867002349857039842514632(Screen.Texture) and (Screen.NeedNewRender or IsScreenOn()) then
		if not Screen.IsPreUpdateRegistered then
			_EngineFuncs[377](7, "RenderScreen", 1)

			Screen.IsPreUpdateRegistered = true
		end
	elseif Screen.IsPreUpdateRegistered then
		_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "RenderScreen")

		Screen.IsPreUpdateRegistered = false
	end
end

function UpdateEffects()
	if IsScreenOn() then
		if Screen.DoTurnOnAnim then
			Screen.OnOffTimer = math.min(150, Screen.OnOffTimer + _CScript.S0920048163272665575829650234985703984())
			Screen.NeedNewRender = true

			if Screen.OnOffTimer == 150 then
				Screen.DoTurnOnAnim = false
			end
		end
	elseif Screen.DoShutDownAnim then
		Screen.OnOffTimer = math.max(0, Screen.OnOffTimer - _CScript.S0920048163272665575829650234985703984())
		Screen.NeedNewRender = true

		if Screen.OnOffTimer == 0 then
			Screen.DoShutDownAnim = false
		end
	end

	Screen.OnOffFactor = _CScript.S06701413753424859944311602349857039() and 1 or math.min(math.max(0, Screen.OnOffTimer / 150), 1)

	for elementId, element in pairs(Elements) do
		element.Color = element.OriginColor

		if element.ColorFade then
			element.ColorFade.Timer = element.ColorFade.Timer - _CScript.S0920048163272665575829650234985703984() / 1000
			local factor = 1 - math.max(0, element.ColorFade.Timer / element.ColorFade.Time)
			element.Color = _FFILocalFuncs[163](element.OriginColor, element.ColorFade.Color, factor^0.3333333333333333)

			if element.ColorFade.Timer <= 0 then
				element.OriginColor = element.ColorFade.Color
				element.Color = element.ColorFade.Color
				element.ColorFade = nil
			end

			Screen.NeedNewRender = true
		end

		if element.PulseColor then
			local factor = 1 - element.PulseColor.Timer / element.PulseColor.Time
			local pulseFactor = element.PulseColor.Factor
			local cosPeriod, delta = nil

			if factor < pulseFactor then
				cosPeriod = 4 * pulseFactor
				delta = -math.pi / 2
			else
				cosPeriod = 4 * (1 - pulseFactor)
				delta = math.pi / 2 - 2 * math.pi / cosPeriod
			end

			lerpFactor = math.cos(factor * 2 * math.pi / cosPeriod + delta)
			element.Color = _FFILocalFuncs[163](element.OriginColor, element.PulseColor.Color, lerpFactor)
			element.PulseColor.Timer = element.PulseColor.Timer - _CScript.S0920048163272665575829650234985703984() / 1000

			if element.PulseColor.Timer <= 0 then
				if element.PulseColor.Cycle then
					element.PulseColor.Timer = element.PulseColor.Time
				else
					StopPulseColor(elementId)
				end
			end

			Screen.NeedNewRender = true
		end

		if element.ColorBump then
			element.ColorBump.Timer = element.ColorBump.Timer - _CScript.S0920048163272665575829650234985703984() / 1000
			local factor = 1 - math.max(0, element.ColorBump.Timer / element.ColorBump.Time)

			if element.ColorBump.Color ~= nil and element.Color ~= nil and element.Color == nil then
				-- Nothing
			end

			element.Color = _FFILocalFuncs[163](element.ColorBump.Color, element.Color, factor^3)

			if element.ColorBump.Timer <= 0 then
				element.ColorBump = nil
			end

			Screen.NeedNewRender = true
		end

		element.Scale = element.OriginScale

		if element.PulseScale then
			local factor = 1 - element.PulseScale.Timer / element.PulseScale.Time
			local pulseFactor = element.PulseScale.Factor
			local cosPeriod, delta = nil

			if factor < pulseFactor then
				cosPeriod = 4 * pulseFactor
				delta = -math.pi / 2
			else
				cosPeriod = 4 * (1 - pulseFactor)
				delta = math.pi / 2 - 2 * math.pi / cosPeriod
			end

			lerpFactor = math.cos(factor * 2 * math.pi / cosPeriod + delta)
			element.Scale = _CScript.S026414473385570074520150023498(element.OriginScale, element.PulseScale.Scale, lerpFactor)
			element.PulseScale.Timer = element.PulseScale.Timer - _CScript.S0920048163272665575829650234985703984() / 1000

			if element.PulseScale.Timer <= 0 then
				if element.PulseScale.Cycle then
					element.PulseScale.Timer = element.PulseScale.Time
				else
					StopPulseScale(elementId)
				end
			end

			Screen.NeedNewRender = true
		end

		if element.ScaleBump then
			element.ScaleBump.Timer = element.ScaleBump.Timer - _CScript.S0920048163272665575829650234985703984() / 1000
			local factor = 1 - math.max(0, element.ScaleBump.Timer / element.ScaleBump.Time)
			element.Scale = _CScript.S026414473385570074520150023498(element.ScaleBump.Scale, element.Scale, factor^0.3333333333333333)

			if element.ScaleBump.Timer <= 0 then
				element.ScaleBump = nil
			end

			Screen.NeedNewRender = true
		end
	end
end

function PulseLoadedAmmoDisplay(time, factor)
	local bumpTime = time or 0.4
	local bumpFactor = factor or 0.9

	BumpToColor(1, Vector4(1, 0.8, 0.8, 1), bumpTime)
	BumpToScale(1, 1.3, bumpTime)
end

function ToggleScreen(isOn)
	local stateChanged = false

	if isOn ~= nil then
		if Screen.IsOn ~= isOn then
			Screen.IsOn = isOn
			stateChanged = true
			Screen.DoTurnOnAnim = isOn
			Screen.DoShutDownAnim = not isOn
		else
			_EngineFuncs[346]("Screen was alrerady " .. tostring(isOn and "ON" or "OFF"))
		end
	else
		Screen.IsOn = not Screen.IsOn
		stateChanged = true
	end

	NetProxy.ScreenIsOn = isOn == true

	if stateChanged and Screen.IsInit then
		if Screen.IsOn then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_ScreenGen_On")
		else
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_ScreenGen_Off")
		end
	end
end

function BumpToColor(elementId, color, time)
	local element = Elements[elementId]
	element.ColorBump = {
		Color = color,
		Time = time,
		Timer = time
	}
end

function BumpToScale(elementId, scale, time)
	local element = Elements[elementId]
	element.ScaleBump = {
		Scale = scale,
		Time = time,
		Timer = time
	}
end

function FadeToColor(elementId, color, time)
	local element = Elements[elementId]
	element.ColorFade = {
		Color = color or element.Color,
		Time = time,
		Timer = time
	}
end

function PulseToColor(elementId, color, time, pulseFactor, cycle)
	local element = Elements[elementId]

	if not element.PulseColor or cycle then
		element.PulseColor = {
			Color = color,
			Time = time,
			Timer = time,
			Factor = pulseFactor,
			Cycle = cycle
		}
	end
end

function StopPulseColor(elementId)
	local element = Elements[elementId]
	element.PulseColor = nil
	element.ColorBump = nil
end

function PulseToScale(elementId, scale, time, pulseFactor, cycle)
	local element = Elements[elementId]

	if not element.PulseScale or cycle then
		element.PulseScale = {
			Scale = scale,
			Time = time,
			Timer = time,
			Factor = pulseFactor,
			Cycle = cycle
		}
	end
end

function StopPulseScale(elementId)
	local element = Elements[elementId]
	element.PulseScale = nil
	element.ScaleBump = nil
end

function CreateScreen(screenType, sceneMediaIndex, objectId, textureName, backgroundColor, textColor)
	local textureToReplace = _CScript.S0425050575272361228949370234985703984251463(textureName)
	local textureSize = Vector2(256, 256)
	local onTexture = _CScript.S04260337395015127791801002349857("TEXTSCREEN W:" .. textureSize.x .. " H:" .. textureSize.y .. " B:4 T:0 Z:0 S:0 M:1 [LIB_SCREEN_ON_TEXTURE" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	local texture = _CScript.S04260337395015127791801002349857("TEXTSCREEN W:" .. textureSize.x .. " H:" .. textureSize.y .. " B:4 T:0 Z:0 S:0 M:1 [LIB_SCREEN_TEXTURE" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	local selfIllum = _CScript.S04260337395015127791801002349857("TEXTSCREEN W:" .. textureSize.x .. " H:" .. textureSize.y .. " B:4 T:0 Z:0 S:0 M:1 [LIB_SCREEN_SELFILLUM" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	Screen = {
		DoTurnOnAnim = false,
		OnOffTimer = 0,
		StockMaxAddStack = 0,
		StockTimer = 0,
		NeedNewRender = true,
		DoShutDownAnim = false,
		StockAddStack = 0,
		IsInit = false,
		DisplayedOnce = false,
		Type = screenType,
		OnTexture = onTexture,
		Texture = texture,
		TextureSize = textureSize,
		SelfIllum = selfIllum,
		BackgroundColor = backgroundColor,
		TextColor = textColor
	}

	ToggleScreen(false)
	_EngineFuncs[275](sceneMediaIndex, textureToReplace, Screen.Texture, "D")
	_EngineFuncs[275](sceneMediaIndex, textureToReplace, Screen.SelfIllum, "S")

	Screen.IsInit = true
end

function ToScreen(vector, scale)
	scale = scale or 1
	local screenVector = vector:Clone()
	screenVector.x = vector.x * Screen.TextureSize.x
	screenVector.y = vector.y * Screen.TextureSize.y
	screenVector.z = vector.z * Screen.TextureSize.x
	screenVector.w = vector.w * Screen.TextureSize.y
	local center = Vector2(screenVector.x + screenVector.z, screenVector.y + screenVector.w) / 2
	local size = Vector2(screenVector.z - screenVector.x, screenVector.w - screenVector.y)
	size = size * scale
	local vectorRet = Vector4(center.x - size.x / 2, center.y - size.y / 2, center.x + size.x / 2, center.y + size.y / 2)

	return vectorRet
end

local function UpdateScreenDisplay()
	_CScript.S01360732760123114066574602349()
	_FFILocalFuncs[178](Screen.OnTexture)
	_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 1))
	_FFILocalFuncs[173](false, false)
	_FFILocalFuncs[195]()
	UIBackupDefaultFont()
	_CScript.S02081439170481309821005802349857039842514(false, true)
	_CScript.S020514617049748632360762023498570398425146()

	local backgroundRect = ToScreen(Vector4(0, 0, 1, 1))

	_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
	_CScript.S0891183274272391766701500234985703984(0, Texture)
	_CScript.S01181055763692645060762502349857(backgroundRect, UIImageShader)

	if Screen.Type == 1 then
		local rect = ToScreen(Vector4(0, 0, 0.9, 1), 1)
		local color = Elements[1].Color or Vector4(1, 1, 1, 1)
		local thickness = 0.025
		local backgroundRect = ToScreen(Vector4(0, 1 - thickness, 0.9, 1))

		_CScript.S089301670716120038480552023498570398(0, color)
		_CScript.S01181055763692645060762502349857(backgroundRect, UIColorShader)

		local backgroundRect = ToScreen(Vector4(0, 0, 0.9, thickness))

		_CScript.S089301670716120038480552023498570398(0, color)
		_CScript.S01181055763692645060762502349857(backgroundRect, UIColorShader)

		local backgroundRect = ToScreen(Vector4(0.9 - thickness, 0, 0.9, 1))

		_CScript.S089301670716120038480552023498570398(0, color)
		_CScript.S01181055763692645060762502349857(backgroundRect, UIColorShader)

		local factor = LoadedAmmoDisplayed / MaxLoadedAmmo
		local gaugeValue = _CScript.S026414473385570074520150023498(0, 0.9 - 2 * thickness, factor)
		local backgroundRect = ToScreen(Vector4(0, 2 * thickness, gaugeValue, 1 - 2 * thickness))

		_CScript.S089301670716120038480552023498570398(0, color * 0.8)
		_CScript.S01181055763692645060762502349857(backgroundRect, UIColorShader)

		if factor == 1 then
			local endGaugeColor = color
			local backgroundRect = ToScreen(Vector4(0.9, 0, 1, 1))

			_CScript.S089301670716120038480552023498570398(0, endGaugeColor)
			_CScript.S01181055763692645060762502349857(backgroundRect, UIColorShader)
		end
	elseif Screen.Type == 3 then
		_FFILocalFuncs[16](FontMediaIndex)

		local textColor = Elements[1].Color or Vector4(1, 1, 1, 1)

		if CircleRatioDisplayed ~= 0 then
			local circleRect = ToScreen(Vector4(0, 0, 1, 1))

			_CScript.S089301670716120038480552023498570398(0, textColor)
			_CScript.S089301670716120038480552023498570398(1, Vector4(CircleRatioDisplayed, 0.8, 0.9))
			_CScript.S01181055763692645060762502349857(circleRect, UICircleGaugeShader)
		end

		local rect = ToScreen(Vector4(0.5, 0.5, 0.5, 0.5))
		local scale = Elements[1].Scale or 1

		_CScript.S018708812555776940187910023498570398(scale, scale)

		local invertedColor = Vector4(textColor.z, textColor.y, textColor.x, textColor.w)

		_FFILocalFuncs[188](rect, invertedColor, tostring(math.floor(100 * LoadedAmmoDisplayed / MaxLoadedAmmo)) .. "%")
		_CScript.S018708812555776940187910023498570398(1, 1)
	elseif Screen.Type == 4 then
		_FFILocalFuncs[16](FontMediaIndex)

		local textColor = Elements[1].Color

		if CircleRatioDisplayed ~= 0 then
			local flatRect = ToScreen(Vector4(0, 0, 1, 0.2))
			local pulseRatioThreshold = 0.7
			local pulseRatio = math.min(math.max(0, (CircleRatioDisplayed - pulseRatioThreshold) / (1 - pulseRatioThreshold)), 1)
			local pseudoTime = 0.5 * CircleRatioDisplayed + 0.5 * pulseRatio^2
			local pulseValue = math.sin(80 * math.pi * pseudoTime)
			local color = (0.8 + 0.2 * pulseValue) * textColor
			color.w = 1

			_CScript.S089301670716120038480552023498570398(0, color)
			_CScript.S089301670716120038480552023498570398(1, Vector4(CircleRatioDisplayed, 0.8, 0.9))
			_CScript.S01181055763692645060762502349857(flatRect, UISimpleFlatGaugeShader)
		end

		local rect = ToScreen(Vector4(0.5, 0.6, 0.5, 0.6))
		local scale = Elements[1].Scale or 1

		_CScript.S018708812555776940187910023498570398(scale, scale)

		local invertedColor = Vector4(textColor.z, textColor.y, textColor.x, textColor.w)

		_FFILocalFuncs[188](rect, invertedColor, tostring(math.floor(100 * LoadedAmmoDisplayed / MaxLoadedAmmo)) .. "%")
		_CScript.S018708812555776940187910023498570398(1, 1)
	else
		local logoRect = nil

		if WantedAmmoInStock then
			logoRect = ToScreen(LogoRect, Elements[2].Scale)
		else
			logoRect = ToScreen(LogoRectAligned, Elements[2].Scale)
		end

		_CScript.S089301670716120038480552023498570398(0, Elements[2].Color or Vector4(1, 1, 1, 1))
		_CScript.S0891183274272391766701500234985703984(0, Logo)
		_CScript.S01181055763692645060762502349857(logoRect, UIImageShader)
		_FFILocalFuncs[16](BigFontMediaIndex)

		local rect = ToScreen(Vector4(LoadedAmmoTextPos.x, LoadedAmmoTextPos.y, LoadedAmmoTextPos.x, LoadedAmmoTextPos.y))
		local textColor = Elements[1].Color or Vector4(1, 1, 1, 1)
		local text = LoadedAmmoDisplayed == -1 and "∞" or FormatNumberToText(LoadedAmmoDisplayed / BulletPerShot)
		local invertedColor = Vector4(textColor.z, textColor.y, textColor.x, textColor.w)
		local scale = 0.9

		_CScript.S018708812555776940187910023498570398(scale, scale)

		local extend = _FFILocalFuncs[185](text)
		local maxSize = logoRect.x

		if Screen.TextureSize.x < extend.z + maxSize then
			scale = scale * maxSize / extend.z
		end

		scale = Elements[1].Scale * scale

		_CScript.S018708812555776940187910023498570398(scale, scale)
		_FFILocalFuncs[188](rect, invertedColor, text)
		_CScript.S018708812555776940187910023498570398(1, 1)

		if WantedAmmoInStock then
			_FFILocalFuncs[16](FontMediaIndex)

			local rect = ToScreen(Vector4(AmmoInStockTextPos.x, AmmoInStockTextPos.y, AmmoInStockTextPos.x, AmmoInStockTextPos.y))
			local textColor = Elements[3].Color or Vector4(1, 1, 1, 1)
			local invertedColor = Vector4(textColor.z, textColor.y, textColor.x, textColor.w)
			local text = AmmoInStockDisplayed == -1 and "∞" or FormatNumberToText(AmmoInStockDisplayed / BulletPerShot)
			local scale = Elements[3].Scale or 1

			_CScript.S018708812555776940187910023498570398(scale, scale)
			_FFILocalFuncs[188](rect, invertedColor, tostring(text))
			_CScript.S018708812555776940187910023498570398(1, 1)
		end
	end

	_FFILocalFuncs[178](Screen.Texture)
	_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 1))
	_CScript.S0891183274272391766701500234985703984(0, Texture)
	_CScript.S01181055763692645060762502349857(backgroundRect, UIImageShader)
	_CScript.S089301670716120038480552023498570398(0, Vector4(Screen.OnOffFactor or 1))
	_CScript.S0891183274272391766701500234985703984(0, Screen.OnTexture)
	_CScript.S01181055763692645060762502349857(backgroundRect, UIOnOffShader)
	_CScript.S02081439170481309821005802349857039842514(false, false)
	_FFILocalFuncs[178]()
	UIRestoreDefaultFont()
	_CScript.S02071769971596940578820602349857039842514()
end

LastOnOffFactor = nil

local function UpdateSelfIllum()
	_CScript.S0167054426215364986506080234985703984251("LIB_SCREEN_SELFILLUM")

	local tone = math.max(0.15, 30 * _EngineFuncs[352](this.World, 11))

	_FFILocalFuncs[178](Screen.SelfIllum)
	_FFILocalFuncs[200](true, true)
	_FFILocalFuncs[195]()
	_CScript.S020514617049748632360762023498570398425146()

	local backgroundRect = ToScreen(Vector4(0, 0, 1, 1))

	_CScript.S089301670716120038480552023498570398(0, Vector4(Screen.OnOffFactor or 1, tone))
	_CScript.S01181055763692645060762502349857(backgroundRect, UISelfIllumOnOffShader)
	_FFILocalFuncs[178]()
	_CScript.S02071769971596940578820602349857039842514()

	LastOnOffFactor = Screen.OnOffFactor

	_CScript.S00811662285112949213103702349857039842()
end

function RenderScreen()
	if Screen.NeedNewRender then
		_CScript.S0167054426215364986506080234985703984251("LIB_SCREEN")
		UpdateScreenDisplay()

		Screen.NeedNewRender = false

		_CScript.S00811662285112949213103702349857039842()
	end

	if IsScreenOn() or Screen.DoTurnOnAnim or Screen.DoShutDownAnim then
		UpdateSelfIllum()
	end
end

function SCREEN_OnHandJustGrab(hand, playerLua)
	GrabHand = hand
	GrabPlayerLua = playerLua
end

function SCREEN_OnHandUngrab()
	GrabHand = nil
	GrabPlayerLua = nil
end
