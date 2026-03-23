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

function COMBUF_ACCEPT_Context()
	return _CScript.S006810334025628906725786023498570398425()
end

function COMBUF_ACCEPT_Combuf()
	return not _CScript.S037500975251845704011988023498570()
end

LuaExecute = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\LUA_Execute[" .. _CScript.S03770792633994897650922102349857039842514() .. "].LUA")

if _CScript.S06701413753424859944311602349857039() then
	function COMBUF_ACCEPT_Context()
		return false
	end

	function COMBUF_ACCEPT_Combuf()
		return false
	end
end

function COMBUF_Start()
	return
end

function COMBUF_Stop()
	return
end

function COMBUF_Play()
	return
end

function COMBUF_Flush()
	return
end

function COMBUF_Enabled()
	return false
end

function COMBUF_OverRideFunc(OverLoadFunc, EventNum, Priority)
	return
end

if COMBUF_ACCEPT_Context() then
	CmdListId = -1

	function COMBUF_Start()
		_CScript.S007007456185567545496257023498570398425146325278()
	end

	function COMBUF_Stop()
		CmdListId = _CScript.S0082129670598960665737560234985703984251463252()
	end

	function COMBUF_Play()
		_CScript.S008302202484073618720893023498570398425146(CmdListId)
	end

	function COMBUF_Flush()
		return
	end

	function COMBUF_Enabled()
		return true
	end
elseif COMBUF_ACCEPT_Combuf() then
	DEFBAGTEST = _CScript.S0425050575272361228949370234985703984251463("DEFBAGTEST[" .. _CScript.S03770792633994897650922102349857039842514() .. "].BAG")
	local CB_functionList = {
		"DRW_SetRenderTargetCubeMap",
		"DRW_Stencil_SetState",
		"DRW_ResourceStatUpdate",
		"SCENE_RenderFreezeSwapContext",
		"DRW_SetDecalRenderFilter",
		"SCENE_RenderBAG",
		"SCENE_OcclusionCullingBAG",
		"SCENE_RenderBAG_ShaderList",
		"DRW_SetOclusionCullingMode",
		"DRW_Render_SetDisplacementTexture",
		"DRW_QuadTexOT",
		"DRW_QuadTex",
		"DRW_QuadOriented",
		"DRW_Text_RightAligned",
		"DRW_Text_HCentered",
		"DRW_Text_VCentered",
		"DRW_Text_HVCentered",
		"DRW_QuadFullOT",
		"DRW_NoSetTexture0",
		"DRW_QuadFull",
		"DRW_StereoStart_Only_V",
		"DRW_SetStereoFocale_X4",
		"DRW_SetTemporalAAFinalAdd",
		"DRW_SetVisibilitySurfaceCulling",
		"DRW_StereoStart",
		"DRW_StereoStop",
		"SCENE_Render",
		"PICK_SetID",
		"SHADER_SetVector",
		"SHADER_SetTexture",
		"SHADER_SetMatrix",
		"SHADER_SetTextureCub",
		"DRW_Transparency_Copy",
		"DRW_Transparency_Hide",
		"DRW_Transparency_Alpha",
		"DRW_SetTargetList",
		"DRW_SetRenderTargetDepthBuffer",
		"DRW_Transparency_Mul",
		"SECTOR_RenderTest",
		"DRW_Transparency_Add",
		"DRW_Transparency_AlphaPremult",
		"DRW_Text",
		"DRW_TextSetFont",
		"DRW_TextSetScale",
		"DRW_ZBuffer",
		"DRW_ClearRenderTarget",
		"DRW_SetRenderTarget",
		"DRW_SetClipping",
		"DRW_AddRenderTarget",
		"DRW_SetProjPerPixels",
		"DRW_SetMatrix_WORLD",
		"DRW_SetMatrix_CAMERA",
		"DRW_SetMatrix_PROJ",
		"DRW_SetMatrix_PCW",
		"DRW_SetProjPerspectiv",
		"DRW_SetViewPort",
		"DRW_Render_NoCulling",
		"DRW_Render_NoBackFace",
		"DRW_Render_ZSlopeDirect",
		"DRW_Render_ZSlopeSpot",
		"DRW_Render_BackFaceInvert",
		"DRW_Render_Wired",
		"DRW_Reset",
		"DRW_SetRequireObjectFlags",
		"DRW_EndDebugMarker",
		"DRW_StartDebugMarker",
		"HUGE_SetCameraHugeCoord",
		"LUA_CALL"
	}
	local functionPtr = {}
	local functionPtrRevert = {}

	for i = 1, #CB_functionList do
		functionPtr[i] = 0

		if _G[CB_functionList[i]] then
			functionPtr[i] = _G[CB_functionList[i]]
			functionPtrRevert[LUA_Func_To_ID(_G[CB_functionList[i]])] = CB_functionList[i]
		end
	end

	function COMBUF_Start()
		for i = 1, #CB_functionList do
			_G[CB_functionList[i]] = function (...)
				_EngineFuncs[391](DEFBAGTEST, LUA_Func_To_ID(functionPtr[i]))
				_EngineFuncs[391](DEFBAGTEST, ...)
			end
		end
	end

	function COMBUF_Stop()
		for i = 1, #CB_functionList do
			_G[CB_functionList[i]] = functionPtr[i]
		end

		_CScript.S0037115301515475976860730234(DEFBAGTEST)
	end

	function COMBUF_Play()
		_EngineFuncs[357](LuaExecute, "Run", DEFBAGTEST)
	end

	function COMBUF_Flush()
		_CScript.S0037115301515475976860730234(DEFBAGTEST)
		COMBUF_Play()
	end

	function COMBUF_Enabled()
		return true
	end
end

if COMBUF_Enabled() then
	function COMBUF_OverRideFunc(OverLoadFunc, EventNum, Priority)
		HasBeenTriggered = false

		if COMBUF_Enabled() then
			_G[OverLoadFunc .. "_3nd"] = _G[OverLoadFunc]

			_G[OverLoadFunc .. "_2nd"] = function (...)
				if HasBeenTriggered == false then
					COMBUF_Start()

					GlobalRet = _G[OverLoadFunc .. "_3nd"](...)

					COMBUF_Stop()

					HasBeenTriggered = true
				end
			end

			_EngineFuncs[377](EventNum, OverLoadFunc .. "_2nd", Priority or 2147483648.0)

			_G[OverLoadFunc] = function (...)
				if HasBeenTriggered == true then
					COMBUF_Play()
				else
					_G[OverLoadFunc .. "_3nd"](...)
				end

				HasBeenTriggered = false

				return GlobalRet
			end
		end
	end
end

_ShowTimer_ = _CScript.S0012161490807920329185850234985703984251463("ShowTimer")

dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\2DTOOLS.LUA")

WORLD_AI = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
SELECT_LUA = _CScript.S04260337395015127791801002349857(".\\LUA\\SELECT.LUA")
BLINDER_LUA = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_ANTIPUKE.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
POST_EFFECT = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\POST_EFFECT.LUA")
MAN_LOCA = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_LOCALIZATION.LUA")
MAN_LOADINGSCREEN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_LOADINGSCREEN.LUA")
SPECTATORLIGTHAMPLIFIER = 1.5
_2D_MODE = INPUT_IsNoVR()

function LOCALIZE_SP(FuckingString)
	LocaRdy = LocaRdy or _EngineFuncs[357](MAN_LOCA, "this", "LocaDB")

	if not LocaRdy then
		return ""
	end

	return LOC(FuckingString)
end

local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()
local IsPs4 = PlatformIndex == 1 or PlatformIndex == 2
local UseOverlay = IsPs4
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
FONT = _CScript.S04260337395015127791801002349857(Font_ToString(FONTS.Announcer))
FONT_NAME = _CScript.S04260337395015127791801002349857(Font_ToString(FONTS.PlayerName))
ModeDoubleView = false
ModePlayerPro = nil
BACKGROUND_FORMULAE = [[
float4 BACKGROUND_FORMULAE(float2 TargetCoord)
{
	float4 RetC = vector4;
/*		RetC +=
			( + cos((TargetCoord.x*0.008+TargetCoord.y*0.015)*1)
			+ cos((TargetCoord.x*0.002+TargetCoord.y*0.0112)*1) + 2)*0.25
			* 0.21;*/
			RetC.a = 1;
	return pow(RetC,2.2)*1;
}
]]
HOTNEWSBACKSHADER = _EngineFuncs[292]("\tRETURN(float4(0,0,0,0.7));\n\t")
WHITESDR = _EngineFuncs[292]("\tRETURN(BACKGROUND_FORMULAE(TargetCoord).bgra);\n\t", BACKGROUND_FORMULAE)
ZEROSHADER = _EngineFuncs[292]("RETURN(0);", BACKGROUND_FORMULAE)
SHADER_ONE_COLOR = _EngineFuncs[292]("RETURN(vector0);")
DISCREETBOXOVRS = _EngineFuncs[292]([[
	float4 C5R = vector1;
	if (TexCoord.y*2 > vector0.x) C5R *= 0.65;
	if (abs(TexCoord.y*2.0-vector0.x)<0.04) C5R *= 2;
	RETURN(C5R);
	]])
WHITESDR_1 = _EngineFuncs[292]("RETURN(vector4*2.0);")
BORDERSHADER = _EngineFuncs[292]([[

	float2 DistanceToBorder_1 = 1-abs(TexCoord-0.5) * 2;
	float DistanceToBorder = 0.0;
	DistanceToBorder_1 	= float2(DistanceToBorder_1.x/length(ddx( TexCoord.x )  ),DistanceToBorder_1.y/length(ddy( TexCoord.y )));
	DistanceToBorder_1 = min(DistanceToBorder_1*0.5/vector3.x,1);
	float4 R = float4(TexCoord,0,0);
	DistanceToBorder = 1-length(1-DistanceToBorder_1);
#define INNERCOLOR vector4
#define BORDERCOLOR vector5
	if (DistanceToBorder<0) discard;
	DistanceToBorder *= vector3.x / 1;
	float4 RColor = 0;
	if (DistanceToBorder<2)
		RColor = float4(BORDERCOLOR.r,BORDERCOLOR.g,BORDERCOLOR.b,DistanceToBorder);
	else
	{
		DistanceToBorder  = DistanceToBorder - 1;
		DistanceToBorder = 1-clamp((1-DistanceToBorder),0,1);
		RColor = lerp(BORDERCOLOR,INNERCOLOR,DistanceToBorder);
	}
	RETURN(pow(RColor.bgra,2.2));
]], BACKGROUND_FORMULAE)
COLORSHADER = _EngineFuncs[292]([[
	float4 R = pow(vector4,2.2);
	R.a = 1;
	RETURN(R.bgra);
]], BACKGROUND_FORMULAE)
TESTURECOLORSHADER = _EngineFuncs[292]([[
	float4 R = pow(vector4*FETCH_B(tx0,TexCoord),2.2);
	//R.a = clamp(R.a*2,0,1);
	RETURN(R.bgra);
]], BACKGROUND_FORMULAE)
HEART_MEM_A = _CScript.S04260337395015127791801002349857("W:512 H:64 B:4 T:4 Z:0 M:0 Q:0 [EEG ODD] VOID")
HEART_MEM_B = _CScript.S04260337395015127791801002349857("W:512 H:64 B:4 T:4 Z:0 M:0 Q:0 [EEG EVEN] VOID")
SHADER_ECG = _EngineFuncs[292]([[
	float4 FColor = 0;
	float XX = abs(TexCoord.x-vector0.w);
	if (XX > 3.f/512.0f)
	{
		FColor = FETCH_B(tx0,TexCoord + float2((vector0.z *.25 + .045)/512,0))* .997;//(1-pow(1-XX,15));//9992;
	} else
	{
		//float D = TexCoord.x;
		float DY = vector0.y;
		float R = 0;
		#define SubSteps 4.0f
		for (int Counter = 0; Counter<SubSteps;Counter++)
		{
			R += abs(DY-TexCoord.y);
			DY += (vector0.x - vector0.y) / SubSteps;
		}
		FColor=pow(1-clamp(R/SubSteps,0,1),16);
		FColor.b*=0.65;
		FColor.r*=vector0.z*1+0.5;
		FColor *= 1.5;
	}
	//if YCos
	FColor.a=1;
RETURN(FColor);
]])
SHADER_ECG_COPY = _EngineFuncs[292]([[
	float4 FColor = pow(FETCH_B(tx0,TexCoord),4);
	float time = vector1.x;
	FColor +=(sin(TexCoord.y * 3000. + 5. * time) + sin(TexCoord.y * 120. + 2. * time)) * .001;
	RETURN(FColor);
]])
SHADOW_BORDERSHADER = _EngineFuncs[292]([[

	float2 DistanceToBorder_1 = 1-abs(TexCoord-0.5) * 2;
	float DistanceToBorder = 0.0;
	DistanceToBorder_1 	= float2(DistanceToBorder_1.x/length(ddx( TexCoord.x )  ),DistanceToBorder_1.y/length(ddy( TexCoord.y )));
	DistanceToBorder_1 = min(DistanceToBorder_1*vector3.y*0.5,1);
	float4 R = float4(TexCoord,0,0);
	DistanceToBorder = 1-length(1-DistanceToBorder_1);
	if (DistanceToBorder<0) discard;
	DistanceToBorder *= vector3.x / 1;
	float4 RColor = 0;
	RColor.a = pow(clamp(DistanceToBorder*4*vector3.y * 1,0,1),0.7)*0.95 ;

	RETURN(RColor);
]], BACKGROUND_FORMULAE)
LOGOSHADER = _EngineFuncs[292]("\tfloat4 R = pow(FETCH_B(tx0,TexCoord),2.2);\n\tRETURN(R);\n")
SCORESHADER = _EngineFuncs[292]([[
	float4 R = pow(FETCH_B(tx1,TexCoord),2.2);
	R.a = vector0.x;
	RETURN(R);
]])
CASTERSHADER = _EngineFuncs[292]([[
    float4 color = vector0;
    
    float dist      = length(TexCoord.xy - float2(0.5, 0.5));
    float pixelSize = ddx(TexCoord.x);
    float radius    = 0.5 - pixelSize;
    float alpha     = smoothstep(radius, radius - pixelSize, dist);
    
    return float4(color.rgb, color.a * alpha);
]])
LOGOSHADER_SHADOW = _EngineFuncs[292]([[
	float4 R = pow(FETCHLOD_B(tx0,TexCoord,8),2.2);
	R.rgb = 0;
	RETURN(R);
]])
FONSHADER = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	float4 C2 = C;
	C.rgb = (C.g + 1.0) * 0.5;
	//C.g += C.b * (1-C.g);
	C.rgb *= C.a;
	//C.a = 1;
	//C.rgb += C2 * C2.a;
	RETURN(C*vector0);
]], DIALOG_HEADER)
FONSHADER_FPS = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	//float4 C2 = C;
	//C.rgb = (C.g + 1.0) * 0.5;
	C.a = C.r;
	C.rgb = C.a;
	//C.g += C.b * (1-C.g);
	//C.rgb *= C.a;
	//C.a = 1;
	//C.rgb += C2 * C2.a;
	RETURN(C*vector0);
]])
FONSHADER_NAME = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	float4 C2 = C;
	C.rgb = (C.g + 1.0) * 0.5;
	//C.g += C.b * (1-C.g);
	C.rgb *= C.a;
	//C.a = 1;
	//C.rgb += C2 * C2.a;
	C.rgb *= min(C2.g,1-C2.b);
//	C.rgb=vector0.rgb;
	C.rgb = (1-C2.b)*lerp(C.rgb*2,lerp((C.rgb+1.0)*0.5,C.rgb*0.5,smoothstep(0.58,0.65,1-C2.g)),smoothstep(0.25,0.35,C2.g));
	C.rgb = lerp(vector0.rgb,C.rgb,0.5);//*/
	//C.rgb = C2.a;
	RETURN(pow(C,1.2));
]])
FONSHADER_SHADOW = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	C.rgb = 0;
	RETURN(C);
]])
FONSHADER_HOTNEWS = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	float degrade = pow(1-TexCoord2.y, 1.1);
	float4 C2 = C;
	C.a = C.r;
	C.rgb = C.a * degrade;
	//C.rgb = (C.g + 1.0) * 0.5;
	//C.g += C.b * (1-C.g);
	//C.rgb *= 1-C2.g;
	//C.a = 1;
	//C.rgb += C2 * C2.a;
	//C.a *= pow(clamp(min(TargetCoord.x,(vector1.x - TargetCoord.x))*0.005,0,1),2.2);
	RETURN(C*vector0);
]])
FONSHADER_HOTNEWS_SHADOW = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	C.a = C.r;
	C.rbg = 0;
	RETURN(C);
]])
MyShaderJauge = _EngineFuncs[292]([[
	float4 CCCC = float4(1,0,0,0);
	float2 Tl = abs(TexCoord-0.5) * 2;
	if (Tl.x < 0.98)
if 	(Tl.y < 0.9)
	{
		if (vector0.x < TexCoord.x) CCCC = 0;
	}
	CCCC.a = 1;

	RETURN(CCCC);
]])
local FunctionFetch_Bino = [[

	float4 FetchColorBinocular(float2 _TexCoord)
	{
		float4 CCCC;
	float DXs = 0.575;
		float2 TC = _TexCoord * float2(2.0*DXs,1);
	#define ovrlap 0.001
		float Angle = TC.y * 200 + TC.x*0;
		float OvrLapDixt = TC.x + (sin(Angle)-sin(Angle*2)/(2*2)+sin(Angle*4)/(4*4)-sin(Angle*8)/(8*8))*0.003 - DXs*0.5;
		if (abs(OvrLapDixt) < ovrlap)
		{
			float BLD = ((TC.x - DXs*0.5) + ovrlap) * 0.5/ovrlap;

			CCCC = 1-lerp(FETCHCLAMP_B(tx0,TC),FETCHCLAMP_B(tx0,TC+float2((1-DXs)*1.0,0)),BLD) * 0.5 ;
		}
		else

		if (OvrLapDixt > 0)
			CCCC = FETCHCLAMP_B(tx0,TC+float2((1-DXs)*1.0,0));
		else
			CCCC = FETCHCLAMP_B(tx0,TC);
		return CCCC;

	}
]]
local FunctionFetch_Mono = "\tfloat4 FetchColorBinocular(float2 _TexCoord)\t{\t\treturn FETCHCLAMP_B(tx0,_TexCoord)*1.5;\t}  "
local FunctionFetch_Overlay = [[
	float4 FetchColorBinocular(float2 _TexCoord)
	{
		float4 overlay = FETCHCLAMP_B(tx2,_TexCoord);
		float4 background = FETCHCLAMP_B(tx0,_TexCoord)*1.5;
		background.xyz = lerp(background.xyz, overlay.xyz, overlay.w);
		return background;
	}
]]
MyShaderCopyToMirrorEffect_Body = [[
	float2 TC = 0;
	float2 TxCord = TexCoord;

	float EFFECT_INTENSITY = min(vector0.x,0.7);
	float DEATH_INTENSITY = pow(max(vector0.x-1,0),0.5);
	//DEATH_INTENSITY = 2;
#define TIME vector0.y
#define VPRT_UV vector1
	float4 Noise = pow(FETCH_B(tx1,2*(TxCord+float2(cos(TIME)*100.05,cos(TIME)*50.03546))),4);
	//float2
	TxCord.x = lerp(TxCord.x,(vector1.x+vector1.z)*0.5,0.1*DEATH_INTENSITY);
	TxCord.y = lerp(TxCord.y,(vector1.y+vector1.w)*0.5,-1500*pow(DEATH_INTENSITY,16));
	float2 Diff = clamp(TxCord.xy,vector1.xy,vector1.zw);
	float OutOfScpe = min(length(Diff-TxCord.xy)*10,1);
	float Amp = pow((cos((TIME)*40))*EFFECT_INTENSITY*2,2)*0.35;
	//TC.y = TC.y + cos(TxCord.y*280) * 0.5;
	TC.x = sin(TIME*3.5)*0.06;
	TC.y = cos(TIME*3.5)*0.06;
	TC *= Amp;//*pow(length(TxCord.y-0.5)*2+1,4);
	float4 CCCC = float4(1,0,0,1)*FetchColorBinocular(TxCord+TC);
	CCCC += float4(0,1,0,1)*FetchColorBinocular(TxCord+TC*-1);
	CCCC += float4(0,0,1,1)*FetchColorBinocular(TxCord+TC.yx);

	float BlendNoise = pow(EFFECT_INTENSITY,4);
	TC.x+=cos(TIME*10);
	TC.y+=cos(TIME*2);

	OutOfScpe *= 0.5;
	OutOfScpe = clamp(OutOfScpe + DEATH_INTENSITY,0,1);
	CCCC*=(1-OutOfScpe)*float4(1+EFFECT_INTENSITY*(cos(EFFECT_INTENSITY*12)+0.5)*2,1+EFFECT_INTENSITY*(cos(EFFECT_INTENSITY*16)+0.5)*2,1,1);

	//Noise *= pow(BlendNoise,3)*1.5;
	float Y=TexCoord.y*4+(TIME)*0.02;
	Y = pow(clamp((cos(Y*10.5)-0.25),0,1),0.5);
	Noise*=Y*0.5+0.5;
	//Noise *= pow(DEATH_INTENSITY,20);

	CCCC = lerp(CCCC,CCCC.g*Y,Y*BlendNoise)+DEATH_INTENSITY*(1-OutOfScpe)*0.25;
	CCCC *= 1-pow(DEATH_INTENSITY,20);
	CCCC += (Noise*0.25+pow(1-OutOfScpe,8)*DEATH_INTENSITY*0.1)*BlendNoise;

	//CCCC = lerp(Noise*0.25,CCCC,max(1-DEATH_INTENSITY,0));

	CCCC.a = 0;

	// VPRT_UV
	CCCC.rgb *= ]] .. SPECTATORLIGTHAMPLIFIER .. ";\n\tRETURN(CCCC);\n"
local ShaderCopyPowParamCutAlpha = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	C.rgba *= vector1.rgba;
	if(C.r < 0.1 && C.g < 0.1 && C.b < 0.1)
	{
		C.a = 0;
	}
	RETURN(pow(C,vector0.x));
]])
local ShaderLightSaber = _EngineFuncs[292]([[
	float4 sample = FETCH_B(tx0,TexCoord);
	float4 R = sample;
	R.rgb = sample.r * vector1;
	R.rgb += sample.g * (1-sample.r);
	R.a = sample.a;
	RETURN(pow(R,vector0.x));
]])
MyShaderCopyToMirror = _EngineFuncs[292]("RETURN(FetchColorBinocular(TexCoord) * (cos(TexCoord.y * 800 - vector0.y/*TIME*/*0.25)*0.0+" .. SPECTATORLIGTHAMPLIFIER .. ") );", FunctionFetch_Mono)
MyShaderCopyToMirrorEffect = _EngineFuncs[292](MyShaderCopyToMirrorEffect_Body, FunctionFetch_Mono)
MyShaderCopyToMirror_Overlay = _EngineFuncs[292]("RETURN(FetchColorBinocular(TexCoord) * (cos(TexCoord.y * 800 - vector0.y/*TIME*/*0.25)*0.0+" .. SPECTATORLIGTHAMPLIFIER .. ") );", FunctionFetch_Overlay)
MyShaderCopyToMirrorEffect_Overlay = _EngineFuncs[292](MyShaderCopyToMirrorEffect_Body, FunctionFetch_Overlay)
MyShaderCopyToMirror_Bino = _EngineFuncs[292]("RETURN(FetchColorBinocular(TexCoord) * (cos(TexCoord.y * 800 - vector0.y/*TIME*/*0.25)*0.15+" .. SPECTATORLIGTHAMPLIFIER .. ") );", FunctionFetch_Bino)
MyShaderCopyToMirrorEffect_Bino = _EngineFuncs[292](MyShaderCopyToMirrorEffect_Body, FunctionFetch_Bino)
Logo = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\assets\\ui\\menu\\logo_final_titleonly.png")
LogoPersos = Logo
CartouchePN = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\ASSETS MODE SPECTATOR\\Cartouche_Perso\\CartouchesNames.png")
Background = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\assets\\ui\\SidePanel\\SidePanel_background.png")
NoiseMap = _CScript.S04260337395015127791801002349857(".\\DATA\\MAPS\\noise_2d.png")
LifeIndice = 1
Trig = 0
TrigAbsorber = 1
InfoIsDeadCounter = 0

function SetupPLayerPicture()
	local l__ = _EngineFuncs[357](MAN_LOADINGSCREEN, "GetPlayerImages")

	if LogoPersos then
		_EngineFuncs[296](LogoPersos)
	end

	LogoPersos = nil

	if l__ then
		LogoPersos = _CScript.S04260337395015127791801002349857(l__)
	end
end

_EngineFuncs[377](277, "SetupPLayerPicture")
_EngineFuncs[377](202, "SetupPLayerPicture")

function OnMapLoaded()
	PlayerZize = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "PlayerHeight") or 180

	_EngineFuncs[353](WORLD_AI, 13, PlayerZize)

	PlayerName = _FFILocalFuncs[30]() or _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "PlayerName") or ""

	_EngineFuncs[353](WORLD_AI, 12, PlayerName)
end

_EngineFuncs[377](201, "OnMapLoaded")

function UpdatePlayerName()
	PlayerName = _FFILocalFuncs[30]()
end

_EngineFuncs[120](UpdatePlayerName)

function Compute_DeathEffect_From_ModeCast(Viewport, TextC, Effect)
	_CScript.S0891183274272391766701500234985703984(0, _CScript.S0106180621662201491198260234985703984251())
	_CScript.S0891183274272391766701500234985703984(1, NoiseMap)

	local VPRT_UV = TextC:Clone()
	Focale0, Focale1 = RL_GetFocalesCorrections()
	local AverageFocale = (Focale0 + Focale1) * 0.5
	AverageFocale = (_FFILocalFuncs[204](AverageFocale) - AverageFocale) * 0.5
	local AverageFocaleY = AverageFocale.y
	AverageFocaleY = 1 / AverageFocaleY
	local VPRT_UVCenter = (VPRT_UV + _FFILocalFuncs[204](VPRT_UV)) * 0.5
	VPRT_UV = (VPRT_UV - _FFILocalFuncs[204](VPRT_UVCenter)) * AverageFocaleY + VPRT_UVCenter

	_CScript.S089301670716120038480552023498570398(1, VPRT_UV)
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S089301670716120038480552023498570398(0, Vector4(Effect, _CScript.S09170199977691478543139802349857039842()))
	_CScript.S0121056688927032543407770234985(Viewport, TextC, MyShaderCopyToMirrorEffect)
end

MagicFocaleFactor = 0.83

if _CScript.S0009175619530171014578050234985703984251() == 1 then
	MagicFocaleFactor = 0.87
end

function FILL_SIDE_PANEL(WindowSize, SuperSampling, FYR, WindowTexCoordMin, WindowTexCoordMax)
	local CurrentFontInUse = FONT
	local windowRect = Vector4(0, 0, WindowSize.x, WindowSize.y)

	if not PASSED and not _CScript.S0421012323750561136601410234985703984251463() then
		if not _CScript.S0427097092706268675145110234985703984251(MAN_LOCA) then
			return
		end

		return true
	end

	PASSED = true

	_CScript.S0167054426215364986506080234985703984251("Side Panel")

	local ShadowOffset = Vector4(4, -4, 0, 0)
	NID = 64654

	_CScript.S0706107747040897203476520234985(true)
	_FFILocalFuncs[178]()
	_CScript.S02071769971596940578820602349857039842514()
	__DRW_TextSetFont(FONT)
	__DRW_TextSetScale(1, 1)
	_FFILocalFuncs[195]()

	local XRa = WindowSize.y / 2.5
	XRa = XRa / WindowSize.x

	if XRa > 0.25 then
		XRa = 0.25
	end

	if _2D_MODE then
		XRa = 0
	end

	Viewport = Vector4(WindowSize.x * (1 - XRa), 0, WindowSize.x, WindowSize.y)
	local Info = _EngineFuncs[352](WORLD_AI, 8)

	if not Info then
		Info = {
			Color = Vector4(0.25, 0.25, 0.25, 1)
		}
	end

	local Color = Vector4(Info.Color.z, Info.Color.y, Info.Color.x, Info.Color.w)
	Color.w = 1

	_CScript.S089301670716120038480552023498570398(4, Color * 0.25 * 0)
	_CScript.S01181055763692645060762502349857(windowRect, WHITESDR)
	_FFILocalFuncs[241](NID)
	_CScript.S089301670716120038480552023498570398(0, Vector4(Trig, _CScript.S09170199977691478543139802349857039842()))
	_CScript.S0891183274272391766701500234985703984(0, _CScript.S0106180621662201491198260234985703984251())
	_CScript.S0891183274272391766701500234985703984(1, NoiseMap)

	local proj = Matrix()
	proj.J.y = -1

	_EngineFuncs[320](proj)

	FYR = FYR * (1 - XRa) * 0.8
	local STU = ModeDoubleView and MyShaderCopyToMirror_Bino or MyShaderCopyToMirror

	if Trig > 0.01 then
		STU = ModeDoubleView and MyShaderCopyToMirrorEffect_Bino or MyShaderCopyToMirrorEffect
	end

	if ModeDoubleView then
		if Trig > 0.01 then
			STU = MyShaderCopyToMirrorEffect_Bino
		else
			STU = MyShaderCopyToMirror_Bino
		end
	elseif UseOverlay then
		_CScript.S0891183274272391766701500234985703984(2, _CScript.S010115555553703186363194023498570398425146325())

		if Trig > 0.01 then
			STU = MyShaderCopyToMirrorEffect_Overlay
		else
			STU = MyShaderCopyToMirror_Overlay
		end
	elseif Trig > 0.01 then
		STU = MyShaderCopyToMirrorEffect
	else
		STU = MyShaderCopyToMirror
	end

	local VPRT_UV = Vector4(WindowTexCoordMin.x * 0.5, WindowTexCoordMin.y, WindowTexCoordMax.x * 0.495, WindowTexCoordMax.y)
	local GameViewPanel = Vector4(0, WindowSize.y * 0, WindowSize.x * (1 - XRa), WindowSize.y)
	Focale0, Focale1 = RL_GetFocalesCorrections()
	local VRFocale = (Focale0 + Focale1) * 0.5
	local VRFocaleCentr = (VRFocale + _FFILocalFuncs[204](VRFocale)) * 0.5
	local Ratio = GameViewPanel.w / GameViewPanel.z * FYR * 2 * 1.1
	local SpectatorFocale = Vector4(-1, -Ratio - 0.1, 1, Ratio - 0.1) * MagicFocaleFactor
	VPRT_UV = Vector4(0.5 * (SpectatorFocale.x - VRFocale.x) / (VRFocale.z - VRFocale.x), (SpectatorFocale.y - VRFocale.y) / (VRFocale.w - VRFocale.y), 0.5 * (SpectatorFocale.z - VRFocale.x) / (VRFocale.z - VRFocale.x), (SpectatorFocale.w - VRFocale.y) / (VRFocale.w - VRFocale.y))

	_FFILocalFuncs[174](GameViewPanel)

	if _2D_MODE then
		_CScript.S0121056688927032543407770234985(Vector4(-1, -1, 1, 1), Vector4(0, 0, 1, 1), STU)
	else
		_CScript.S089301670716120038480552023498570398(1, VPRT_UV)
		_CScript.S0121056688927032543407770234985(Vector4(-1, -2 * FYR, 1 - XRa * 2, 2 * FYR), VPRT_UV, STU)
	end

	_FFILocalFuncs[174]()
	_FFILocalFuncs[241](0)

	NID = NID + 1

	_FFILocalFuncs[195]()
	_FFILocalFuncs[174]()
	_CScript.S02071769971596940578820602349857039842514()

	local WATERMARK = _EngineFuncs[270]()

	if WATERMARK then
		_CScript.S0201042675899702849330190234985703984251()
		__DRW_TextSetScale(3, 3)

		local ScreenCenter = Vector4(WindowSize.x * (1 - XRa) * 0.5, WindowSize.y * 0.5, 0, 1)
		local WorldM = Matrix()
		WorldM = _FFILocalFuncs[154](WorldM, "Z", 0.5, ScreenCenter)

		_EngineFuncs[317](WorldM)
		_FFILocalFuncs[188](ScreenCenter, Vector4(0.5, 1, 0.5, 1) * 0.02, WATERMARK, FONSHADER)
		_EngineFuncs[317]()
	end

	local teamColor = Info.Color
	local teamColorTransp = teamColor:Clone()
	teamColorTransp.w = 0.05

	DrawImageInsideRect(Viewport, Background, true, nil, nil, nil, false, nil, teamColor)

	local viewportRect = GetRectByRatio(Viewport, Vector4(0.01, 0, 1, 1))
	local LastLogoPersos = LogoPersos or _EngineFuncs[352](WORLD_AI, 32) or Logo

	if not _CScript.S0427097092706268675145110234985703984251(LastLogoPersos) then
		LastLogoPersos = Logo
	end

	local logoRect = GetRectByRatio(viewportRect, Vector4(-0.1, 0.7, 1.1, 1))

	DrawImageInsideRect(logoRect, LastLogoPersos, false)

	local YY = Viewport.w

	_FFILocalFuncs[241](NID)

	function EnlargeBox(Box, Factor)
		return _FFILocalFuncs[163](_FFILocalFuncs[204](Box), Box, Factor)
	end

	if Info.PlayerCardTexture then
		local cartoucheRect = GetRectByRatio(viewportRect, Vector4(0, 0.6, IsPs4 and 0.7 or 1, 0.7))

		DrawImageInsideRect(cartoucheRect, Info.PlayerCardTexture, true, nil, nil, 1)
	end

	if _EngineFuncs[446](NID) == 1 then
		_EngineFuncs[356](MAN_GAME, "ShowOptions", params)
	end

	_FFILocalFuncs[241](0)

	NID = NID + 1

	if Info.LeaderboardTexture then
		local leaderboardRect = GetRectByRatio(viewportRect, Vector4(0, 0.3, 1, 0.55))

		DrawImageInsideRect(leaderboardRect, Info.LeaderboardTexture, true, teamColorTransp, nil, nil, false, ShaderCopyPowParamCutAlpha)

		local heartRect = GetRectByRatio(viewportRect, Vector4(0, 0.05, 1, 0.25))
		local fragDeathRect = GetRectByRatio(heartRect, Vector4(0, 0.3, 1, 0.7))
		local fragRect = GetRectByRatio(fragDeathRect, Vector4(0, 0, 0.25, 1))
		local killRect = GetRectByRatio(fragDeathRect, Vector4(0.5, 0, 0.75, 1))
		InfoKillNumbersBump = InfoKillNumbersBump or 1
		InfoDeathBump = InfoDeathBump or 1
		LastInfoKillNumbers = LastInfoKillNumbers or Info.KillNumbers
		LastInfoDeath = LastInfoDeath or Info.Death
		LastLifeIndice = LastLifeIndice or LifeIndice

		if LastInfoKillNumbers ~= Info.KillNumbers then
			InfoKillNumbersBump = 1.5
		end

		if LastInfoDeath ~= Info.Death then
			InfoDeathBump = 1.5
		end

		LastInfoKillNumbers = Info.KillNumbers
		LastInfoDeath = Info.Death
		LastLifeIndice = LifeIndice
		Trig = Trig * 0.95

		if Info.IsDead then
			if InfoIsDeadCounter > 0 then
				Trig = Trig / 0.95
				Trig = Trig * 0.9 + 0.2
			end

			InfoIsDeadCounter = InfoIsDeadCounter - 1
		else
			InfoIsDeadCounter = 40

			if LifeIndice - (Info.LocalPlayerLifeRatio or 1) > 0.01 then
				Trig = math.max(Trig, (LifeIndice - (Info.LocalPlayerLifeRatio or 1)) * 15 - Trig * 500)

				if Trig < 0 then
					Trig = 0
				end
			end

			if Trig > 1 then
				Trig = 1
			end
		end

		LifeIndice = Info.LocalPlayerLifeRatio or 1
		local QuadLifeColor = Vector4(0.3, 0.3, 0.3, 1) * 0.5
		QuadLifeColor.w = 1

		_CScript.S089301670716120038480552023498570398(5, Vector4(0, 0, 0, 1))
		_CScript.S089301670716120038480552023498570398(4, QuadLifeColor)
		_CScript.S089301670716120038480552023498570398(3, Vector4(10))

		TimMS = TimMS or 0
		LifeEcg = _EngineFuncs[352](WORLD_AI, 16) or 0

		for i = 1, 4 do
			TimMS = TimMS + 0.25 * _CScript.S0920048163272665575829650234985703984() * (1.5 - LifeEcg * 1)
			HEART_MEM_B = HEART_MEM_A
			HEART_MEM_A = HEART_MEM_B
			local Offset = TimMS * 0.0003
			local YCos = math.cos(TimMS * 0.065 * 1 * 0.58)
			YCos = YCos * (math.sin(TimMS * 0.065 * 0.125) * 0.5 + 0.5)^4
			YCos = LifeEcg < 0.01 and 0 or YCos * (2 - LifeEcg)
			YCos = YCos * 0.25 + 0.5
			PreviousYCos = PreviousYCos or YCos
			local red = 1 - LifeEcg
			PreviousRed = _CScript.S026414473385570074520150023498(PreviousRed or red, red, 0.1)

			_CScript.S089301670716120038480552023498570398(0, Vector4(YCos, PreviousYCos, PreviousRed, Offset - math.floor(Offset)))

			PreviousYCos = YCos

			_CScript.S02071769971596940578820602349857039842514()

			local Prev = _FFILocalFuncs[178](HEART_MEM_A)

			_FFILocalFuncs[195]()

			local S = _CScript.S043300792042873622743434023498570(HEART_MEM_A)

			_CScript.S0891183274272391766701500234985703984(0, HEART_MEM_B)
			_CScript.S01181055763692645060762502349857(Vector4(0, 0, S.x, S.y), SHADER_ECG)
		end

		_FFILocalFuncs[178](Prev)
		_FFILocalFuncs[195]()
		_CScript.S0201042675899702849330190234985703984251()
		_CScript.S089301670716120038480552023498570398(1, Vector4(TimMS * 0.001))
		_CScript.S0891183274272391766701500234985703984(0, HEART_MEM_A)
		_CScript.S01181055763692645060762502349857(heartRect, SHADER_ECG_COPY)
		DrawRect(fragDeathRect, teamColorTransp)

		if Info.GunModeLevel then
			local imgRect = GetRectByRatio(fragDeathRect, Vector4(0, 0, 0.5, 1))
			local textRect = GetRectByRatio(fragDeathRect, Vector4(0.5, 0, 1, 1))
			local level = math.min(Info.GunModeLevel, Info.NumberOfGuns)

			DrawTextInsideRect(textRect, level .. "/" .. Info.NumberOfGuns, nil, nil, false, 0.7 * InfoKillNumbersBump)

			local mainRect, secondRect = nil

			if Info.GunMedia.SecondHand then
				mainRect = GetRectByRatio(imgRect, Vector4(0, 0, 0.5, 1))
				secondRect = GetRectByRatio(imgRect, Vector4(0.5, 0, 1, 1))
			else
				mainRect = imgRect
			end

			local shader, color = nil

			if Info.GunMedia.MainHand.UseTeamColor then
				shader = ShaderLightSaber
				color = teamColor
			end

			DrawImageInsideRect(mainRect, Info.GunMedia.MainHand.MediaID, nil, nil, nil, 2.2, nil, shader, color)

			if Info.GunMedia.SecondHand then
				if Info.GunMedia.SecondHand.UseTeamColor then
					shader = ShaderLightSaber
					color = teamColor
				else
					shader, color = nil
				end

				DrawImageInsideRect(secondRect, Info.GunMedia.SecondHand.MediaID, nil, nil, nil, 2.2, nil, shader, color)
			end
		else
			DrawTextInsideRect(fragRect, LOCALIZE_SP("MENUSPEC_Kills"), nil, nil, false, 0.7)
			DrawTextInsideRect(killRect, LOCALIZE_SP("MENUSPEC_Death"), nil, nil, false, 0.7)

			local fragCountRect = GetRectByRatio(fragDeathRect, Vector4(0.25, 0, 0.5, 1))

			DrawTextInsideRect(fragCountRect, NumberToTextHundredForamted(Info.KillNumbers), nil, nil, false, 0.7 * InfoKillNumbersBump)

			local deathCountRect = GetRectByRatio(fragDeathRect, Vector4(0.75, 0, 1, 1))

			DrawTextInsideRect(deathCountRect, NumberToTextHundredForamted(Info.Death), nil, nil, false, 0.7 * InfoDeathBump)

			local dtFactor = _CScript.S0920048163272665575829650234985703984() * 90 * 0.001
			InfoDeathBump = _CScript.S026414473385570074520150023498(InfoDeathBump, 1, 0.01^dtFactor)
			InfoKillNumbersBump = _CScript.S026414473385570074520150023498(InfoKillNumbersBump, 1, 0.01^dtFactor)
		end
	end

	_CScript.S02071769971596940578820602349857039842514()

	HOTNEWSIZE = HOTNEWSIZE or 0
	HOTNEWSIZE = HOTNEWSIZE * 0.95
	local HotNewsDTB = 0

	__DRW_TextSetScale(1, 0.9)

	local HotNewsQuad = Vector4(0, 0, WindowSize.x * (1 - XRa), HOTNEWSIZE + HotNewsDTB)
	HOTNEWString = HOTNEWString or {
		{
			Str = "",
			Ext = Vector4(0)
		}
	}
	HOTNEWStringTime = HOTNEWStringTime or 80000
	local WitdhEnd = HotNewsQuad.z

	while HOTNEWString[1] and HOTNEWString[1].Ext.z <= 0 do
		table.remove(HOTNEWString, 1)
	end

	for i = 1, #HOTNEWString do
		HOTNEWString[i].Ext.x = HOTNEWString[i].Ext.x - _CScript.S0920048163272665575829650234985703984() * 0.6
		HOTNEWString[i].Ext.z = HOTNEWString[i].Ext.z - _CScript.S0920048163272665575829650234985703984() * 0.6

		if WitdhEnd < HOTNEWString[i].Ext.z then
			WitdhEnd = HOTNEWString[i].Ext.z
		end

		HOTNEWSIZE = HOTNEWString[i].Ext.w * 1.5
	end

	local Numb = _CScript.S002917129185647812613225023498570(HOT_NEWS_BAG)

	for ui = 1, Numb do
		local NEwTex = _EngineFuncs[389](HOT_NEWS_BAG, ui - 1)
		NEwTex = " - " .. NEwTex
		local Extnd = __DRW_Text_GetExtend(NEwTex) + Vector4(WitdhEnd, 0, WitdhEnd, 0)
		WitdhEnd = Extnd.z
		HOTNEWString[#HOTNEWString + 1] = {
			Str = NEwTex,
			Ext = Extnd
		}
	end

	HOTNEWStringTime = HOTNEWStringTime + _CScript.S0920048163272665575829650234985703984()

	_FFILocalFuncs[195]()
	_CScript.S020514617049748632360762023498570398425146()
	_FFILocalFuncs[174](HotNewsQuad)

	local HotTCenter = (HotNewsQuad + _FFILocalFuncs[204](HotNewsQuad)) * 0.5

	_CScript.S089301670716120038480552023498570398(3, Vector4(20))
	_CScript.S01181055763692645060762502349857(HotNewsQuad, HOTNEWSBACKSHADER)
	_CScript.S089301670716120038480552023498570398(1, Vector4(HotNewsQuad.z, 0, 0, 0))

	for i = 1, #HOTNEWString do
		HotTCenter.x = HOTNEWString[i].Ext.x

		_FFILocalFuncs[189](HotTCenter + ShadowOffset, Color * 2, "##C000" .. HOTNEWString[i].Str, FONSHADER_HOTNEWS)
		_FFILocalFuncs[189](HotTCenter, Color * 2, HOTNEWString[i].Str, FONSHADER_HOTNEWS)
	end

	_FFILocalFuncs[174]()

	local bannerRect = GetRectByRatio(windowRect, Vector4(0, 0.92, 1 - XRa, 1))

	DrawRect(bannerRect, Vector4(0, 0, 0, 0.8))

	local TitleText = LOCALIZE_SP("MENUSPEC_LiveStreamingFrom") .. " " .. (_EngineFuncs[352](SELECT_LUA, 15) or "?")
	local Extd = __DRW_Text_GetExtend(TitleText)

	_CScript.S020514617049748632360762023498570398425146()
	__DRW_TextSetScale(0.5, 1)
	_FFILocalFuncs[189](Vector4(WindowSize.x * 0.15, (bannerRect.y + bannerRect.w) * 0.5, 0, 1) + ShadowOffset, Color, TitleText, FONSHADER_HOTNEWS_SHADOW)
	_FFILocalFuncs[189](Vector4(WindowSize.x * 0.15, (bannerRect.y + bannerRect.w) * 0.5, 0, 1), Color, TitleText, FONSHADER_HOTNEWS)
	_FFILocalFuncs[174]()
	_CScript.S0891183274272391766701500234985703984(0, Logo)
	_CScript.S020514617049748632360762023498570398425146()

	local LogoSize = _CScript.S043300792042873622743434023498570(Logo)
	local LogoRatio = LogoSize.y / LogoSize.x
	local LogoWindow = Vector4(0, 0, WindowSize.x * 0.1, WindowSize.y) * 1.5
	LogoWindow.w = LogoWindow.z * LogoRatio
	LogoWindow.y = WindowSize.y - LogoWindow.w
	LogoWindow.w = WindowSize.y

	_CScript.S01181055763692645060762502349857(LogoWindow + ShadowOffset * 4, LOGOSHADER_SHADOW)
	_CScript.S01181055763692645060762502349857(LogoWindow, LOGOSHADER)

	Viewport.w = Viewport.w * 0.8 + Viewport.y
	local showFPSCounter = true
	local ScaleFont = Vector2(1, 1) * 0.002 * (Viewport.z - Viewport.x)

	if _CScript.S0915175020539237645347040234985703984251463252() < _CScript.S011107796376004455855535023498570398() - 3 then
		_FFILocalFuncs[186](Vector4(Viewport.z - 10, Viewport.y, 0, 0), Vector4(0, 0, 0.5, 1), "_")
	end

	showFPSCounter = true

	if showFPSCounter then
		ScaleFont = ScaleFont * 0.6

		__DRW_TextSetScale(ScaleFont.x * 0.85, ScaleFont.y * 0.85)

		local ___Color = Vector4(0.25, 0.25, 0.75, 0.35)

		if _CScript.S0915175020539237645347040234985703984251463252() + 0.5 > _CScript.S011107796376004455855535023498570398() - 2 then
			___Color = Vector4(0.25, 0.75, 0.25, 0.35)
		end

		local FpsTex = tostring(math.floor(_CScript.S0915175020539237645347040234985703984251463252() + 0.5)) .. " "
		local VV = __DRW_Text_GetExtend("8888")

		_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
		_FFILocalFuncs[186](Vector4(Viewport.z - 20, 10, 0, 0), ___Color, FpsTex, FONSHADER_FPS)
		_CScript.S089301670716120038480552023498570398(0, Vector4((SuperSampling / 100 - 0.8) * 5))
		_CScript.S089301670716120038480552023498570398(1, ___Color)
		_CScript.S01181055763692645060762502349857(Vector4(Viewport.z - 10, 5, Viewport.z - 2, VV.w + 15), DISCREETBOXOVRS)
	end

	if _ShowTimer_ then
		__DRW_TextSetScale(ScaleFont.x * 1.25, ScaleFont.y * 1.25)
		_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))

		local text = os.date("%X", os.time())
		local extent = _FFILocalFuncs[185](text)

		_FFILocalFuncs[186](Vector4(Viewport.z, WindowSize.y - extent.w, 0, 0), Color, text, FONSHADER_FPS)
	end

	if _CScript.S066714088377062776967586023498570398425() then
		local casterLogoSize = 30
		local casterPos = Vector2(Viewport.x + 10, 10)

		_CScript.S089301670716120038480552023498570398(0, Vector4(0.8, 0, 0, 1))
		_CScript.S01181055763692645060762502349857(Vector4(casterPos.x, casterPos.y, casterPos.x + casterLogoSize, casterPos.y + casterLogoSize), CASTERSHADER)
	end

	__DRW_TextSetScale(1, 1)
	_FFILocalFuncs[241](0)
	_CScript.S0706107747040897203476520234985(false)
	_CScript.S00811662285112949213103702349857039842()

	return false
end
