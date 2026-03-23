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

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")

GRAPHICLISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")

function LaunchTypeError(functionName, screenId, textId)
	_EngineFuncs[351]("Wrong type element : Tried to use " .. tostring(functionName) .. " on screen " .. tostring(screenId) .. " element " .. tostring(textId))
end

local UIFontShaderBase = [[
	float4 C = FETCHCLAMP_P(tx0,TexCoord);

	float4 inside = vector0.rgba;
	inside.rgba *= C.a;

	float4 finalColor = inside;
	
	//RETURN( C.rrrr);//horizontal
	//RETURN( C.gggg);//vertical
	//RETURN( C.bbbb);//border
	//RETURN( C.aaaa);//plain color
]]
local UIFontShaderBorder = [[

	float4 border = float4(0,0,0,1);//vector0.rgba;
	border.rgba *= C.b;
	finalColor = finalColor * (1-border.a) + border;
]]
local UIFontShaderVGradient = [[

	float4 vGradient = (C.g + 1.0) * 0.5 * C.g;
	vGradient = lerp(vGradient*2,lerp((vGradient+1.0)*0.5,vGradient*0.5,smoothstep(0.58,0.65,1-C.g)),smoothstep(0.25,0.35,C.g));

	finalColor.rgb *= vGradient;

]]
local UIFontShaderHGradient = [[

	float4 hGradient = (C.b + 1.0) * 0.5 * C.b;
	hGradient = lerp(hGradient*2,lerp((hGradient+1.0)*0.5,hGradient*0.5,smoothstep(0.58,0.65,1-C.b)),smoothstep(0.25,0.35,C.b));

	finalColor.rgb *= hGradient;

]]
local DefaultShader = _EngineFuncs[292](UIFontShaderBase .. "RETURN(finalColor);")
local UIImageShader = _EngineFuncs[292]([[
	float4 result = FETCHCLAMP_B(tx0, TexCoord);
	result.rgba *= vector0.rgba;
	//result.a = 1;
	RETURN(result);
]])
local UIColorShader = _EngineFuncs[292]("\tfloat4 result = vector0.rgba;\n\tRETURN(result);\n")
local ReplacementShader = _EngineFuncs[292]([[
	float2 ModifiedTC = TexCoord.xy;
	ModifiedTC -= 0.5;
	float OnOffFactor = 1- FBX_vector1.r;
	ModifiedTC.y *= 1 + pow(OnOffFactor*8,2);
	ModifiedTC.x *= 1 - OnOffFactor*0.5;
	float CC = 1-clamp((abs(ModifiedTC.y)-0.5) * 1000,0,1);
	ModifiedTC += 0.5;
	
	float4 screen = FETCHCLAMP_B(tx1, ModifiedTC);
	float factor = OnOffFactor*CC;
	screen.rgba *= (1 + factor*4) ;
	screen.a *= FBX_vector0.r;
	screen.rgba += factor * float4(1,1,1,1)*0.05;
	
	float4 OffbackGround = FETCHCLAMP_B(tx0, TexCoord);
	float4 result = OffbackGround * OnOffFactor + screen * (1-OnOffFactor);
	// result.rgb *= 0.1;
	result.a = screen.a;
	RETURN(result);
	//RETURN(float4(0, 0.1, 0, 1));
	
]])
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
local ScreenCounter = 0
local Screens = {}
local ScreensRenderQueries = {}

function ToScreen(screenID, vector, scale)
	local screen = Screens[screenID]
	scale = scale or 1
	local screenVector = vector:Clone()
	screenVector.x = vector.x * screen.TextureSize.x
	screenVector.y = vector.y * screen.TextureSize.y
	screenVector.z = vector.z * screen.TextureSize.x
	screenVector.w = vector.w * screen.TextureSize.y
	local center = Vector2(screenVector.x + screenVector.z, screenVector.y + screenVector.w) / 2
	local size = Vector2(screenVector.z - screenVector.x, screenVector.w - screenVector.y)
	size = size * scale
	local vectorRet = Vector4(center.x - size.x / 2, center.y - size.y / 2, center.x + size.x / 2, center.y + size.y / 2)

	return vectorRet
end

function InitAI()
	WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")

	_EngineFuncs[377](7, "Render", 1)
	_EngineFuncs[377](100, "UpdateMAN", 1)
end

function ScreenAnnexeRenderQuery(id)
	ScreensRenderQueries[id] = true
end

function ApplyScreenOn(screenId, sceneId, sceneMediaIndex, objectId, textureName, alpha)
	local screen = Screens[screenId]
	alpha = alpha or 1
	screen.InstancesCounter = screen.InstancesCounter + 1
	screen.InstancesIndex = screen.InstancesIndex + 1
	local textureToReplace = _CScript.S0425050575272361228949370234985703984251463(textureName)

	_EngineFuncs[275](sceneMediaIndex, textureToReplace, screen.Texture, "D")
	_EngineFuncs[275](sceneMediaIndex, textureToReplace, screen.SelfIllum, "S")

	local objectInfos = {
		SceneId = sceneId,
		SceneMediaIndex = sceneMediaIndex,
		Object = objectId,
		BaseTexture = textureToReplace,
		AlphaMult = alpha
	}
	screen.Instances[screen.InstancesIndex] = objectInfos

	ScreenAnnexeRenderQuery(screenId)

	if sceneId then
		_EngineFuncs[359](WORLDIA, "WORLD_AI_OnDestroy", sceneId, "DestroyScreen", ScreenCounter, screen.InstancesIndex)
	end

	return screen.InstancesIndex
end

function CreateScreen(textureSize, fontMediaIndex, backgroundColor, textColor, adjustToTonemapping, isTransparent)
	ScreenCounter = ScreenCounter + 1
	local onTexture = _CScript.S0425050575272361228949370234985703984251463("TEXTSCREEN W:" .. textureSize.x .. " H:" .. textureSize.y .. " B:4 T:0 Z:0 S:0 M:1 [TEXT_SCREEN_ON_TEXTURE" .. ScreenCounter .. "] VOID")

	_CScript.S04430930300979720401074802349857(onTexture)

	local texture = _CScript.S0425050575272361228949370234985703984251463("TEXTSCREEN W:" .. textureSize.x .. " H:" .. textureSize.y .. " B:4 T:0 Z:0 S:0 M:1 [TEXT_SCREEN_TEXTURE" .. ScreenCounter .. "] VOID")

	_CScript.S04430930300979720401074802349857(texture)

	local selfIllum = _CScript.S0425050575272361228949370234985703984251463("TEXTSCREEN W:" .. textureSize.x .. " H:" .. textureSize.y .. " B:4 T:0 Z:0 S:0 M:1 [TEXT_SCREEN_SELFILLUM" .. ScreenCounter .. "] VOID")

	_CScript.S04430930300979720401074802349857(selfIllum)

	Screens[ScreenCounter] = {
		InstancesCounter = 0,
		DoTonemappingUpdate = true,
		DoShutDownAnim = false,
		InstancesIndex = 0,
		DoTurnOnAnim = false,
		ElementCounter = 0,
		DisplayedOnce = false,
		OnOffTimer = 0,
		ID = ScreenCounter,
		Instances = {},
		IsTransparent = isTransparent or false,
		OnTexture = onTexture,
		Texture = texture,
		TextureSize = textureSize,
		SelfIllum = selfIllum,
		Elements = {},
		Layers = {},
		FontMediaIndex = fontMediaIndex,
		BackgroundColor = backgroundColor,
		TextColor = textColor
	}

	SetScreenIsOn(ScreenCounter, false)

	return ScreenCounter
end

function GetTexture(screenId)
	local screen = Screens[screenId]

	return screen.OnTexture
end

function DestroyScreen(screenId, instanceId)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	screen.InstancesCounter = screen.InstancesCounter - 1
	screen.Instances[instanceId] = nil

	if screen.InstancesCounter == 0 then
		if screen.SceneID then
			_EngineFuncs[359](WORLDIA, "WORLD_AI_UnregisterOnDestroy", screen.SceneID, "DestroyScreen")
		end

		_EngineFuncs[296](screen.Texture)
		_EngineFuncs[296](screen.OnTexture)
		_EngineFuncs[296](screen.SelfIllum)

		Screens[screenId] = nil
	end
end

function SetScreenIsOn(screenId, isOn)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	screen.IsOn = isOn

	ScreenAnnexeRenderQuery(screenId)

	if screen.IsOn == false then
		screen.DoShutDownAnim = true
		screen.DoTurnOnAnim = false
	else
		screen.DoTurnOnAnim = true
		screen.DoShutDownAnim = false
	end
end

function GetMaxLayer(screenId)
	local screen = Screens[screenId]
	local maxLayer = 0

	for layerId, _ in pairs(screen.Layers) do
		if maxLayer < layerId then
			maxLayer = layerId or maxLayer
		end
	end

	return maxLayer
end

function AddElementInLayer(screenId, layerId, elementId)
	local screen = Screens[screenId]

	if screen.Elements[elementId].Layer then
		RemoveElementFromLayer(screenId, screen.Elements[elementId].Layer, elementId)
	end

	screen.Elements[elementId].Layer = layerId

	if not screen.Layers[layerId] then
		screen.Layers[layerId] = {}
	end

	screen.Layers[layerId][elementId] = true
end

function GetElementLayer(screenId, elementId)
	local screen = Screens[screenId]

	return screen.Elements[elementId].Layer
end

function RemoveElementFromLayer(screenId, layerId, elementId)
	local screen = Screens[screenId]
	screen.Layers[layerId][elementId] = nil
	local objectNumInLayer = 0

	for _, _ in pairs(screen.Layers[layerId]) do
		objectNumInLayer = objectNumInLayer + 1
	end

	if objectNumInLayer == 0 then
		screen.Layers[layerId] = nil
	end
end

function AddText(screenId, pos, text, fontMediaIndex, color, scale, effects)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local textId = Screens[screenId].ElementCounter
	screen.ElementCounter = Screens[screenId].ElementCounter + 1
	local shaderText, shader = nil
	local displayFunction = _FFILocalFuncs[188]

	if effects then
		shaderText = UIFontShaderBase

		if bit.band(effects, 2) > 0 then
			shaderText = shaderText .. UIFontShaderHGradient
		elseif bit.band(effects, 4) > 0 then
			shaderText = shaderText .. UIFontShaderVGradient
		end

		if bit.band(effects, 1) > 0 then
			shaderText = shaderText .. UIFontShaderBorder
		end

		shaderText = shaderText .. "RETURN(finalColor);"
		shader = _EngineFuncs[292](shaderText)

		if bit.band(effects, 8) > 0 then
			displayFunction = _FFILocalFuncs[186]
		elseif bit.band(effects, 16) > 0 then
			displayFunction = _FFILocalFuncs[189]
		end
	else
		shader = DefaultShader
	end

	screen.Elements[textId] = {
		Type = 2,
		Position = pos,
		Text = text,
		FontMediaIndex = fontMediaIndex,
		Color = color or screen.TextColor,
		OriginColor = color or screen.TextColor,
		OriginScale = scale or 1,
		Scale = scale or 1,
		Shader = shader,
		DisplayFunction = displayFunction
	}

	ScreenAnnexeRenderQuery(screenId)

	local newLayer = GetMaxLayer(screenId) + 1

	AddElementInLayer(screenId, newLayer, textId)

	return textId
end

function SetTextPosition(screenId, textId, pos)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local text = screen.Elements[textId]

	if text.Type ~= 2 then
		LaunchTypeError("SetTextPosition", screenId, textId)

		return
	end

	text.Position = pos

	ScreenAnnexeRenderQuery(screenId)
end

function SetTextValue(screenId, textId, value)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local text = screen.Elements[textId]

	if text.Type ~= 2 then
		LaunchTypeError("SetTextValue", screenId, textId)

		return
	end

	text.Text = value

	ScreenAnnexeRenderQuery(screenId)
end

function AddOffTexture(screenId, media)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local imageId = Screens[screenId].ElementCounter
	screen.OffTexture = media

	ScreenAnnexeRenderQuery(screenId)
end

function AddImage(screenId, rect, media)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local imageId = Screens[screenId].ElementCounter
	screen.ElementCounter = Screens[screenId].ElementCounter + 1
	screen.Elements[imageId] = {
		OriginScale = 1,
		Type = 1,
		Scale = 1,
		Rect = rect,
		Media = media,
		OriginColor = Vector4(1, 1, 1, 1),
		Color = Vector4(1, 1, 1, 1)
	}

	ScreenAnnexeRenderQuery(screenId)

	local newLayer = GetMaxLayer(screenId) + 1

	AddElementInLayer(screenId, newLayer, imageId)

	return imageId
end

function SetImageRect(screenId, imageId, rect)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local image = screen.Elements[imageId]

	if image.Type ~= 1 then
		LaunchTypeError("SetImageRect", screenId, imageId)

		return
	end

	image.Rect = rect

	ScreenAnnexeRenderQuery(screenId)
end

function SetImageMedia(screenId, imageId, media)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local image = screen.Elements[imageId]

	if image.Type ~= 1 then
		LaunchTypeError("SetImageRect", screenId, imageId)

		return
	end

	image.Media = media

	ScreenAnnexeRenderQuery(screenId)
end

function AddGauge(screenId, rect, insideColor, outsideColor, backgroundColor, ratio, thickness)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local gaugeId = Screens[screenId].ElementCounter
	screen.ElementCounter = Screens[screenId].ElementCounter + 1
	screen.Elements[gaugeId] = {
		OriginScale = 1,
		Scale = 1,
		Type = 3,
		Rect = rect,
		InsideColor = insideColor,
		OutsideColor = outsideColor,
		BackgroundColor = backgroundColor,
		Ratio = ratio,
		Thickness = thickness,
		OriginColor = Vector4(1, 1, 1, 1),
		Color = Vector4(1, 1, 1, 1)
	}

	ScreenAnnexeRenderQuery(screenId)

	local newLayer = GetMaxLayer(screenId) + 1

	AddElementInLayer(screenId, newLayer, gaugeId)

	return gaugeId
end

function SetGaugeRatio(screenId, gaugeId, ratio)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local gauge = screen.Elements[gaugeId]

	if gauge.Type ~= 3 then
		LaunchTypeError("SetGaugeRatio", screenId, gaugeId)

		return
	end

	gauge.Ratio = ratio

	ScreenAnnexeRenderQuery(screenId)
end

function SetGaugeThickness(screenId, gaugeId, thickness)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local gauge = screen.Elements[gaugeId]

	if gauge.Type ~= 3 then
		LaunchTypeError("SetGaugeThickness", screenId, gaugeId)

		return
	end

	gauge.Thickness = thickness

	ScreenAnnexeRenderQuery(screenId)
end

function SetGaugeInsideColor(screenId, gaugeId, insideColor)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local gauge = screen.Elements[gaugeId]

	if gauge.Type ~= 3 then
		LaunchTypeError("SetGaugeInsideColor", screenId, gaugeId)

		return
	end

	gauge.InsideColor = insideColor

	ScreenAnnexeRenderQuery(screenId)
end

function SetGaugeOutsideColor(screenId, gaugeId, outsideColor)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local gauge = screen.Elements[gaugeId]

	if gauge.Type ~= 3 then
		LaunchTypeError("SetGaugeOutsideColor", screenId, gaugeId)

		return
	end

	gauge.OutsideColor = outsideColor

	ScreenAnnexeRenderQuery(screenId)
end

function SetGaugeBackgroundColor(screenId, gaugeId, backgroundColor)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local gauge = screen.Elements[gaugeId]

	if gauge.Type ~= 3 then
		LaunchTypeError("SetGaugeBackgroundColor", screenId, gaugeId)

		return
	end

	gauge.BackgroundColor = backgroundColor

	ScreenAnnexeRenderQuery(screenId)
end

function DeleteElement(screenId, elementId)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	RemoveElementFromLayer(screenId, screen.Elements[elementId].Layer, elementId)

	screen.Elements[elementId] = nil

	ScreenAnnexeRenderQuery(screenId)
end

function SetColor(screenId, elementId, color)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local element = screen.Elements[elementId]
	element.Color = color
	element.OriginColor = color

	ScreenAnnexeRenderQuery(screenId)
end

function FadeToColor(screenId, elementId, color, time)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local element = screen.Elements[elementId]
	element.ColorFade = {
		Color = color or element.Color,
		Time = time,
		Timer = time
	}
end

function PulseToColor(screenId, elementId, color, time, pulseFactor, cycle)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local element = screen.Elements[elementId]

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

function BumpToColor(screenId, elementId, color, time)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local element = screen.Elements[elementId]
	element.ColorBump = {
		Color = color,
		Time = time,
		Timer = time
	}
end

function StopPulseColor(screenId, elementId)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local element = screen.Elements[elementId]
	element.ColorBump = nil
	element.PulseColor = nil
end

function SetElementScale(screenId, elementId, value)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local element = screen.Elements[elementId]
	element.Scale = value
	element.OriginScale = value

	ScreenAnnexeRenderQuery(screenId)
end

function PulseToScale(screenId, elementId, scale, time, pulseFactor, cycle)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local element = screen.Elements[elementId]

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

function BumpToScale(screenId, elementId, scale, time)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local element = screen.Elements[elementId]
	element.ScaleBump = {
		Scale = scale,
		Time = time,
		Timer = time
	}
end

function StopPulseScale(screenId, elementId)
	local screen = Screens[screenId]

	if not screen then
		return
	end

	local element = screen.Elements[elementId]
	element.PulseScale = nil
	element.ScaleBump = nil
end

function UpdateMAN()
	local dtFactor = _CScript.S0920048163272665575829650234985703984() * 0.09

	for screenId, screen in pairs(Screens) do
		if screen.IsOn then
			screen.UpdateOnOff = true

			if screen.DoTurnOnAnim then
				screen.OnOffTimer = math.min(150, screen.OnOffTimer + _CScript.S0920048163272665575829650234985703984())

				ScreenAnnexeRenderQuery(screenId)

				if screen.OnOffTimer == 150 then
					screen.DoTurnOnAnim = false
				end
			end
		elseif screen.DoShutDownAnim then
			screen.UpdateOnOff = true
			screen.OnOffTimer = math.max(0, screen.OnOffTimer - _CScript.S0920048163272665575829650234985703984())

			ScreenAnnexeRenderQuery(screenId)

			if screen.OnOffTimer == 0 then
				screen.DoShutDownAnim = false
			end
		else
			screen.UpdateOnOff = false
		end

		screen.OnOffFactor = math.min(math.max(0, screen.OnOffTimer / 150), 1)

		for elementId, element in pairs(screen.Elements) do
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

				ScreenAnnexeRenderQuery(screenId)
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
						StopPulseColor(screenId, elementId)
					end
				end

				ScreenAnnexeRenderQuery(screenId)
			end

			if element.ColorBump then
				element.ColorBump.Timer = element.ColorBump.Timer - _CScript.S0920048163272665575829650234985703984() / 1000
				local factor = 1 - math.max(0, element.ColorBump.Timer / element.ColorBump.Time)
				element.Color = _FFILocalFuncs[163](element.ColorBump.Color, element.Color, factor^3)

				if element.ColorBump.Timer <= 0 then
					element.ColorBump = nil
				end

				ScreenAnnexeRenderQuery(screenId)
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
						StopPulseScale(screenId, elementId)
					end
				end

				ScreenAnnexeRenderQuery(screenId)
			end

			if element.ScaleBump then
				element.ScaleBump.Timer = element.ScaleBump.Timer - _CScript.S0920048163272665575829650234985703984() / 1000
				local factor = 1 - math.max(0, element.ScaleBump.Timer / element.ScaleBump.Time)
				element.Scale = _CScript.S026414473385570074520150023498(element.ScaleBump.Scale, element.Scale, factor^0.3333333333333333)

				if element.ScaleBump.Timer <= 0 then
					element.ScaleBump = nil
				end

				ScreenAnnexeRenderQuery(screenId)
			end
		end
	end
end

local function UpdateSelfIllum(screenID)
	_CScript.S0167054426215364986506080234985703984251("MAN_TEXTSCREEN")

	local screen = Screens[screenID]

	if screen.SelfIllum then
		local tone = math.max(0.15, 30 * _EngineFuncs[352](WORLDIA, 11))

		_FFILocalFuncs[178](screen.SelfIllum)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[195]()
		_CScript.S020514617049748632360762023498570398425146()

		local backgroundRect = ToScreen(screenID, Vector4(0, 0, 1, 1))

		_CScript.S089301670716120038480552023498570398(0, Vector4(screen.OnOffFactor, tone))
		_CScript.S01181055763692645060762502349857(backgroundRect, UISelfIllumOnOffShader)
		_FFILocalFuncs[178]()
		_CScript.S02071769971596940578820602349857039842514()
	end

	_CScript.S00811662285112949213103702349857039842()
end

local function UpdateScreen(screenID)
	_CScript.S0167054426215364986506080234985703984251("MAN_TEXTSCREEN")

	local screen = Screens[screenID]

	_CScript.S01360732760123114066574602349()
	_FFILocalFuncs[178](screen.OnTexture)

	local clearAlpha = 1

	if screen.IsTransparent then
		clearAlpha = 0
	end

	_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, clearAlpha))
	_FFILocalFuncs[173](false, false)
	_FFILocalFuncs[195]()
	UIBackupDefaultFont()

	if not screen.IsTransparent then
		_CScript.S02081439170481309821005802349857039842514(false, true)
	end

	_CScript.S020514617049748632360762023498570398425146()

	for layerId, layer in pairs(screen.Layers) do
		for elementId, _ in pairs(layer) do
			element = screen.Elements[elementId]

			if element.Type == 1 then
				local rect = ToScreen(screenID, element.Rect, element.Scale)

				_CScript.S089301670716120038480552023498570398(0, element.Color)
				_CScript.S0891183274272391766701500234985703984(0, element.Media)
				_CScript.S01181055763692645060762502349857(rect, UIImageShader)
			elseif element.Type == 2 then
				_FFILocalFuncs[16](element.FontMediaIndex or screen.FontMediaIndex)

				local textColor = element.EffectColor or element.Color or screen.TextColor
				local rect = ToScreen(screenID, Vector4(element.Position.x, element.Position.y, element.Position.x, element.Position.y))
				local scale = element.EffectSize or element.Scale

				if scale then
					_CScript.S018708812555776940187910023498570398(scale, scale)
				end

				local invertedColor = Vector4(textColor.z, textColor.y, textColor.x, textColor.w)

				element.DisplayFunction(rect, invertedColor, tostring(element.Text), element.Shader)

				if scale then
					_CScript.S018708812555776940187910023498570398(1, 1)
				end
			elseif element.Type == 3 then
				local rect = ToScreen(screenID, element.Rect, element.Scale)

				_CScript.S089301670716120038480552023498570398(1, element.Color)
				_CScript.S089301670716120038480552023498570398(2, Vector4(element.Thickness, element.Ratio))
				_CScript.S089301670716120038480552023498570398(3, element.BackgroundColor)
				_CScript.S089301670716120038480552023498570398(4, element.InsideColor)
				_CScript.S089301670716120038480552023498570398(5, element.OutsideColor)
				_CScript.S01181055763692645060762502349857(rect, GaugeShader)
			end
		end
	end

	_FFILocalFuncs[178](screen.Texture)
	_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, clearAlpha))

	local backgroundRect = ToScreen(screenID, Vector4(0, 0, 1, 1))

	if screen.OffTexture then
		_CScript.S0891183274272391766701500234985703984(0, screen.OffTexture)
		_CScript.S01181055763692645060762502349857(backgroundRect, UIImageShader)
	end

	_CScript.S089301670716120038480552023498570398(0, Vector4(screen.OnOffFactor))
	_CScript.S0891183274272391766701500234985703984(0, screen.OnTexture)
	_CScript.S01181055763692645060762502349857(backgroundRect, UIOnOffShader)

	if not screen.IsTransparent then
		_CScript.S02081439170481309821005802349857039842514(false, false)
	end

	_FFILocalFuncs[178]()
	UIRestoreDefaultFont()
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S00811662285112949213103702349857039842()
end

function Render()
	return
end

InitAI()
