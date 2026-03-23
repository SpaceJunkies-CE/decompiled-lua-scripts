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

dofile(".\\LUA\\GLOBALHEADER.LUA")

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

Percent = 30
local SSAO_LOOPS = 1
MyShaderCOPYRAW = _EngineFuncs[292]("RETURN((FETCH_P(tx0,TexCoord)));")
MyShaderCOPYRAW_OOZ = _EngineFuncs[292]("\tRETURN(((FETCH_P(tx0,TexCoord).x)));\n")
MyShaderCOPYRAW_ALPHAFIX = _EngineFuncs[292]("RETURN(float4(FETCH_P(tx0,TexCoord).xyz,vector0.x));")
MyShaderBlur_SQUARE = _EngineFuncs[292]([[
#define MFETCH FETCHCLAMP_B
 	float4  DC1  = MFETCH(tx0,TexCoord + float2(0,0.0));
	float4 Radius = vector0;
	//Radius.yw *= dot(DC1.rgb,0.33333),2;
	DC1 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(0,Radius.y)));
	DC1 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(0,-Radius.y)));
	float4  DC2  = MFETCH(tx0,TexCoord + 		float2(Radius.w,0));
	DC2 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(Radius.w,Radius.y)));
	DC2 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(Radius.w,-Radius.y)));
	DC2 += MFETCH(tx0,TexCoord + 				float2(-Radius.w,0));
	DC2 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(-Radius.w,Radius.y)));
	DC2 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(-Radius.w,-Radius.y)));
	DC1 += Radius.x*DC2;//*/
	RETURN(DC1*vector0.z*vector0.z);
]])
MyShaderBlur_SQUARENOCLAMP = _EngineFuncs[292]([[
#define MFETCH FETCH_B
 	float4  DC1  = MFETCH(tx0,TexCoord + float2(0,0.0));
	float4 Radius = vector0;
	//Radius.yw *= dot(DC1.rgb,0.33333),2;
	DC1 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(0,Radius.y)));
	DC1 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(0,-Radius.y)));
	float4  DC2  = MFETCH(tx0,TexCoord + 		float2(Radius.w,0));
	DC2 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(Radius.w,Radius.y)));
	DC2 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(Radius.w,-Radius.y)));
	DC2 += MFETCH(tx0,TexCoord + 				float2(-Radius.w,0));
	DC2 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(-Radius.w,Radius.y)));
	DC2 += Radius.x * (MFETCH(tx0,TexCoord + 	float2(-Radius.w,-Radius.y)));
	DC1 += Radius.x*DC2;//*/
	RETURN(DC1*vector0.z*vector0.z);
]])

function BLUR(Param_int, Param_1nd, Param_2nd, Param_3nd, tilemode, Viewport)
	if Param_int == nil then
		return
	end

	if BUFF == nil then
		BUFF = {
			_CScript.S04260337395015127791801002349857("W:%VR" .. Percent .. " H:%VR" .. Percent .. " B:4 T:1 Z:0 [SubBuf1] VOID"),
			_CScript.S04260337395015127791801002349857("W:%VR" .. Percent .. " H:%VR" .. Percent .. " B:4 T:1 Z:0 [SubBuf2] VOID"),
			_CScript.S04260337395015127791801002349857("W:%VR" .. Percent .. " H:%VR" .. Percent .. " B:4 T:1 Z:0 [SubBuf3] VOID")
		}
	end

	if Param_1nd == nil then
		Param_1nd = BUFF[1]
	end

	if Param_1nd <= 0 then
		Param_1nd = BUFF[1]
	end

	if Param_2nd == nil then
		Param_2nd = BUFF[2]
	end

	if Param_2nd <= 0 then
		Param_2nd = BUFF[2]
	end

	if Param_3nd == nil then
		Param_3nd = BUFF[3]
	end

	if Param_3nd <= 0 then
		Param_3nd = BUFF[3]
	end

	MyShaderBlur = MyShaderBlur_SQUARE

	if tilemode then
		MyShaderBlur = MyShaderBlur_SQUARENOCLAMP
	end

	_FFILocalFuncs[178](Param_3nd)
	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[195]()
	_FFILocalFuncs[174](Viewport)
	_CScript.S0891183274272391766701500234985703984(0, Param_1nd)

	VSCREEN = _CScript.S043300792042873622743434023498570(Param_1nd)

	_CScript.S01181055763692645060762502349857(Vector4(0, 0, VSCREEN.x, VSCREEN.y), MyShaderCOPYRAW_OOZ)

	Delta = Param_int / VSCREEN.x
	Divis = 0.6666666666666666
	Dest = Param_2nd
	Source = Param_1nd
	Limit = 0.25 / VSCREEN.x
	Parameter = Vector4(1, Delta, 0, 0)

	_CScript.S02071769971596940578820602349857039842514()

	while Limit < Delta do
		_FFILocalFuncs[178](Dest)
		_FFILocalFuncs[174](Viewport)
		_CScript.S0891183274272391766701500234985703984(0, Source)

		Parameter.z = 1 / (1 + Parameter.x * 2)
		Parameter.w = Delta
		Parameter.y = Delta * VSCREEN.x / VSCREEN.y

		_CScript.S089301670716120038480552023498570398(0, Parameter)
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, VSCREEN.x, VSCREEN.y), MyShaderBlur)

		Delta = Delta * Divis
		Source = Dest
		Dest = Source
	end

	if Dest ~= Param_2nd then
		_FFILocalFuncs[178](Dest)
		_CScript.S02071769971596940578820602349857039842514()
		_FFILocalFuncs[195]()
		_FFILocalFuncs[174](Viewport)
		_CScript.S0891183274272391766701500234985703984(0, Source)

		VSCREEN = _CScript.S01100492263521379739287002349857039842()

		_CScript.S01181055763692645060762502349857(Vector4(0, 0, VSCREEN.x, VSCREEN.y), MyShaderCOPYRAW)
	end
end

function BLUR2(Param_int, Param_1nd, Param_2nd, tilemode, Viewport)
	if Param_int == nil then
		return
	end

	if BUFF == nil then
		BUFF = {
			_CScript.S04260337395015127791801002349857("W:%VR" .. Percent .. " H:%VR" .. Percent .. " B:4 T:1 Z:0 [SubBuf1] VOID"),
			_CScript.S04260337395015127791801002349857("W:%VR" .. Percent .. " H:%VR" .. Percent .. " B:4 T:1 Z:0 [SubBuf2] VOID")
		}
	end

	if Param_1nd == nil then
		Param_1nd = BUFF[1]
	end

	if Param_1nd <= 0 then
		Param_1nd = BUFF[1]
	end

	if Param_2nd == nil then
		Param_2nd = BUFF[2]
	end

	if Param_2nd <= 0 then
		Param_2nd = BUFF[2]
	end

	MyShaderBlur = MyShaderBlur_SQUARE

	if tilemode then
		MyShaderBlur = MyShaderBlur_SQUARENOCLAMP
	end

	VSCREEN = _CScript.S043300792042873622743434023498570(Param_1nd)
	Delta = Param_int / VSCREEN.x
	Divis = 0.6666666666666666
	Dest = Param_2nd
	Source = Param_1nd
	Limit = 0.25 / VSCREEN.x
	Parameter = Vector4(1, Delta, 0, 0)

	_CScript.S02071769971596940578820602349857039842514()

	while Limit < Delta do
		_FFILocalFuncs[178](Dest)
		_FFILocalFuncs[174](Viewport)
		_CScript.S0891183274272391766701500234985703984(0, Source)

		Parameter.z = 1 / (1 + Parameter.x * 2)
		Parameter.w = Delta
		Parameter.y = Delta * VSCREEN.x / VSCREEN.y

		_CScript.S089301670716120038480552023498570398(0, Parameter)
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, VSCREEN.x, VSCREEN.y), MyShaderBlur)

		Delta = Delta * Divis
		Source = Dest
		Dest = Source
	end

	return Source, Dest
end

MyShaderBlur_SSAO_H = _EngineFuncs[292]([[
		float  DC1,DC2;
		float ZPlocal,Factor;
#define MYFETCH FETCH_B

		float RadiusFactor = 2.0;
		float SSAOFacotr_X = vector0.y *RadiusFactor * 1.0;
		float SSAOFacotr_Y = vector0.w *RadiusFactor * 1.0;

		float ZP = MYFETCH(tx0,TexCoord).x;

		ZPlocal = ZP;
		DC1  = ZPlocal;
		ZPlocal = (MYFETCH(tx0,TexCoord + float2(SSAOFacotr_X,SSAOFacotr_Y))).x;
		DC1 += vector0.x * ZPlocal;
		ZPlocal = (MYFETCH(tx0,TexCoord + float2(-SSAOFacotr_X,-SSAOFacotr_Y))).x;
		DC1 += vector0.x * ZPlocal;
		DC1 = DC1*vector0.z;
		Factor = 1.0;
/*		if (TexCoord.x < 0.5)
			Factor -= min(abs((1.0/ZP - 1.0/DC1) )*(50.0)*vector1.x*ZP,1.0);
		else*/
		{
			Factor -= pow(min(abs((1.0/ZP - 1.0/DC1) )*10.0*vector1.x*ZP,1.0),0.5);
			Factor*=Factor;
		}
		
		
		DC1 = (1.0 - Factor) * ZP + Factor * DC1;
		RETURN(DC1);
]], "#pragma Target_IsR32(0)")
MyShaderBlur_SSAO_H_STEREO = _EngineFuncs[292]([[
		float  DC1,DC2;
		float ZPlocal,Factor;
#define MYFETCH FETCH_B

		float RadiusFactor = 2.0;
		if (TexCoord.y > 0.5 * vector1.x) RadiusFactor = 1;
		float SSAOFacotr_X = vector0.y *RadiusFactor * 1.0;
		float SSAOFacotr_Y = vector0.w *RadiusFactor * 1.0;

		float ZP = MYFETCH(tx0,TexCoord).x;

		ZPlocal = ZP;
		DC1  = ZPlocal;
		ZPlocal = (MYFETCH(tx0,TexCoord + float2(SSAOFacotr_X,SSAOFacotr_Y))).x;
		DC1 += vector0.x * ZPlocal;
		ZPlocal = (MYFETCH(tx0,TexCoord + float2(-SSAOFacotr_X,-SSAOFacotr_Y))).x;
		DC1 += vector0.x * ZPlocal;
		DC1 = DC1*vector0.z;
		Factor = 1.0;
		
//		Factor -= min(abs((1.0/ZP - 1.0/DC1) )*(50.0)*vector1.x*ZP,1.0);
		Factor -= pow(min(abs((1.0/ZP - 1.0/DC1) )*10.0*vector1.x*ZP,1.0),0.5);
		Factor*=Factor;
		
		//Factor*=Factor;
		DC1 = (1.0 - Factor) * ZP + Factor * DC1;
		RETURN(DC1);
]], "#pragma Target_IsR32(0)")
MyShaderBlur_DIFF = _EngineFuncs[292]([[
#define FTCH(a,b) FETCH_B(a,b)
		float2 ooTexCoord = TexCoord * vector2.zw;
		float PreciseZ = FTCH(tx2,ooTexCoord).x;
		float2 CorrectedTC = ooTexCoord;
#define SCLE 1.0f
//#define FTCH(a,b) FETCHLOD_B(a,b,0)
		float2 TC1 = ooTexCoord + float2(vector0.x,vector0.y)*SCLE;
		float Error1 = abs(FTCH(tx1,TC1).x - PreciseZ);
		float2 TC2 = ooTexCoord + float2(vector0.x,-vector0.y)*SCLE;
		float Error2 = abs(FTCH(tx1,TC2).x - PreciseZ);
		float2 TC3 = ooTexCoord + float2(-vector0.x,vector0.y)*SCLE;
		float Error3 = abs(FTCH(tx1,TC3).x - PreciseZ);
		float2 TC4 = ooTexCoord + float2(-vector0.x,-vector0.y)*SCLE;
		float Error4 = abs(FTCH(tx1,TC4).x - PreciseZ);
		float Error = abs(FTCH(tx1,ooTexCoord).x - PreciseZ);

		if (Error1 > Error2){Error1 = Error2;TC1 = TC2;}
		if (Error3 > Error4){Error3 = Error4;TC3 = TC4;}
		if (Error1 > Error3){Error1 = Error3;TC1 = TC3;}
		if (Error1 < Error)	{CorrectedTC = TC1;}


		//RETURN(abs((FETCH_B(tx2,ooTexCoord).x-FETCH_B(tx1,ooTexCoord).x)*8));
		float ZOriginal = FTCH(tx1,CorrectedTC).x;
		float ZBlured = FTCH(tx0,CorrectedTC).x;
		//RETURN(cos(ZBlured*4.0) * 0.5 + 0.5);
		float Ret = ZOriginal-ZBlured;
		Ret /= ZOriginal ;
		Ret *= 8.0*vector1.x;
		Ret += 0.9995;
		Ret = max(min(Ret,1.0),0.0001f);

		Ret *= Ret;
		Ret *= Ret;
		//Ret = sqrt(Ret);
//Ret = sqrt(Ret);
//Ret = sqrt(Ret);
		float4 RetC;

		float2 blurUV = TexCoord;
		if (vector0.z > 0)
		{
			if (TexCoord.y < 0.5)
			{
				if (TexCoord.x < 0.5)
				{
					blurUV = lerp(vector3.xy, vector3.zw, saturate(TexCoord * 2.0f));
				}
				else
				{
					blurUV = lerp(vector4.xy, vector4.zw, saturate( (TexCoord - float2(0.5,0)) * 2.0f ) );
				}
			}
			else
			{
				blurUV.y = (blurUV.y - 0.5) * 2.0f;
			}
		}

		float3 prevLum = FETCH_B(tx3,blurUV).xyz;
		float thresholdSSS = 0.005;
		float factorSSS = 1.0 / (1.0 + (max(dot(prevLum,0.33333) - thresholdSSS,0) * 50.0) );
		float SSSSS = min(FETCH_B(tx4,ooTexCoord).z,1)*vector0.w;
		RetC.xyz = prevLum * SSSSS * factorSSS;
		RetC.a = saturate(1.0-(Ret*vector2.x/* - dot(RetC.xyz, 0.33333)*/+SSSSS));

/* No SSS
		RetC.xyz = 0;
		RetC.a = saturate(1.0-(Ret*vector2.x));*/
		RETURN(RetC);
]])
MyShaderCOPY_ZSSAO = _EngineFuncs[292]("RETURN(FETCH_B(tx0,TexCoord).x);", "#pragma Target_IsR32(0)")
TONEMAPPING = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\TONE_MAPPING.LUA")

function SSAO_NORMALEMAP(Param_MediaSource, Param_MediaSource_SSSSS, Strenght, RadiusScreen, TranparencyCopy, globalTone, Viewport, DESTRENDERTARGET, DynamicResolution, Stereo)
	Strenght = Strenght * 0.65

	if globalTone == nil then
		globalTone = 1
	end

	if Param_MediaSource == nil then
		return
	end

	if Param_MediaSource <= 0 then
		return
	end

	_CScript.S0167054426215364986506080234985703984251("SSAO")
	_CScript.S016109674915421321626244023498570398425146325(0, 0)

	local TONEMAP_TMP0 = RL_GetTONEMAP_TMP0()

	if TONEMAP_TMP0 == nil then
		_CScript.S00811662285112949213103702349857039842()

		return
	end

	LLPercent = Percent

	if ZBUFF == nil then
		ZBUFF = {
			_CScript.S04260337395015127791801002349857("W:%VR35 H:%VR35 B:1 T:3 Z:0 M:0 [ZBUFSSAOBuf1] VOID"),
			_CScript.S04260337395015127791801002349857("W:%VR35 H:%VR35 B:1 T:3 Z:0 M:0 [ZBUFSSAOBuf2] VOID"),
			_CScript.S04260337395015127791801002349857("W:%VR35 H:%VR35 B:1 T:3 Z:0 M:0 [ZBUFSSAOBuf3] VOID")
		}
	end

	if DESTRENDERTARGET then
		FinalSize = Vector2(_CScript.S043300792042873622743434023498570(DESTRENDERTARGET).x, _CScript.S043300792042873622743434023498570(DESTRENDERTARGET).y)
		FinalSize = FinalSize * DynamicResolution

		if Stereo then
			FinalSize.x = FinalSize.x * 0.5
		end
	else
		FinalSize = _CScript.S01100492263521379739287002349857039842()
	end

	_FFILocalFuncs[173](false, false)
	_FFILocalFuncs[172](false, false, 0)

	local uDisc = 1
	local uDiscStrenght = 1

	for u = 1, SSAO_LOOPS do
		_CScript.S089301670716120038480552023498570398(1, Vector4(Strenght * 0.01 * uDiscStrenght, 0, 0, 0))

		uDiscStrenght = uDiscStrenght * 1.2

		_EngineFuncs[317]()
		_EngineFuncs[322]()
		_CScript.S02071769971596940578820602349857039842514()

		local MyShaderBlur = MyShaderBlur_SSAO_H
		local DynRes = Vector4(DynamicResolution, DynamicResolution, DynamicResolution, DynamicResolution)

		if Stereo then
			MyShaderBlur = MyShaderBlur_SSAO_H_STEREO
			DynRes.x = DynamicResolution * 0.5
			DynRes.z = DynamicResolution * 0.5
		end

		_CScript.S0891183274272391766701500234985703984(0, Param_MediaSource)
		_FFILocalFuncs[178](ZBUFF[3])

		local VSCREEN = _CScript.S043300792042873622743434023498570(ZBUFF[3])
		local SSAOViewport = _FFILocalFuncs[211](Vector4(0, 0, VSCREEN.x, VSCREEN.y), DynRes)

		_CScript.S089301670716120038480552023498570398(0, Vector4(1 / VSCREEN.x, 1 / VSCREEN.y, 0, 0))
		_FFILocalFuncs[195]()
		_FFILocalFuncs[174](SSAOViewport)
		_CScript.S012011197771252570501030023498570(Vector4(0, 0, VSCREEN.x, VSCREEN.y), Vector4(0, 0, 1, 1), MyShaderCOPY_ZSSAO)

		local Delta = 0.5 * RadiusScreen / VSCREEN.x
		local Divis = 0.5
		local Dest = ZBUFF[2]
		local Source = ZBUFF[1]
		local First = true
		local Limit = 0.125 / VSCREEN.x
		local Parameter = Vector4(1, Delta, 0, 0)

		while Limit < Delta do
			_FFILocalFuncs[178](Dest)

			if First == true then
				First = false

				_CScript.S0891183274272391766701500234985703984(0, ZBUFF[3])
			else
				_CScript.S0891183274272391766701500234985703984(0, Source)
			end

			Parameter.z = 1 / (1 + Parameter.x * 2)
			Parameter.w = 0
			Parameter.y = Delta * VSCREEN.x / VSCREEN.y

			_CScript.S089301670716120038480552023498570398(0, Parameter)
			_CScript.S089301670716120038480552023498570398(1, Vector4(DynamicResolution, 0, 0, 0))
			_FFILocalFuncs[174](SSAOViewport)
			_CScript.S012011197771252570501030023498570(Vector4(0, 0, VSCREEN.x, VSCREEN.y), Vector4(0, 0, 1, 1), MyShaderBlur)

			Source = Dest
			Dest = Source

			_FFILocalFuncs[178](Dest)
			_CScript.S0891183274272391766701500234985703984(0, Source)

			Parameter.z = 1 / (1 + Parameter.x * 2)
			Parameter.w = Delta * VSCREEN.x / VSCREEN.y
			Parameter.y = 0

			_CScript.S089301670716120038480552023498570398(0, Parameter)
			_CScript.S089301670716120038480552023498570398(1, Vector4(DynamicResolution, 0, 0, 0))
			_FFILocalFuncs[174](SSAOViewport)
			_CScript.S012011197771252570501030023498570(Vector4(0, 0, VSCREEN.x, VSCREEN.y), Vector4(0, 0, 1, 1), MyShaderBlur)

			Delta = Delta * Divis
			Source = Dest
			Dest = Source
		end

		_FFILocalFuncs[178](DESTRENDERTARGET)
		_FFILocalFuncs[195]()
		_CScript.S0891183274272391766701500234985703984(0, Source)
		_CScript.S0891183274272391766701500234985703984(1, ZBUFF[3])
		_CScript.S0891183274272391766701500234985703984(2, Param_MediaSource)
		_CScript.S0891183274272391766701500234985703984(3, TONEMAP_TMP0)
		_CScript.S0891183274272391766701500234985703984(4, Param_MediaSource_SSSSS)

		local vector0 = Vector4(1 / VSCREEN.x, 1 / VSCREEN.y, 0, 0.5)

		if Stereo then
			vector0.z = 1
		end

		if _CScript.S06701413753424859944311602349857039() then
			vector0.w = 0
		end

		_CScript.S089301670716120038480552023498570398(0, vector0)
		_CScript.S089301670716120038480552023498570398(1, Vector4(Strenght * 0.01 * uDisc / SSAO_LOOPS, 0, 0, 0))

		local umul = 1

		if Stereo then
			umul = 0.5
		end

		_CScript.S089301670716120038480552023498570398(2, Vector4(globalTone, umul, DynRes.x, DynRes.y))

		if TranparencyCopy then
			_CScript.S02071769971596940578820602349857039842514()
		else
			_CScript.S0206177247218623581130830234985703984251463252784()
		end

		TranparencyCopy = nil

		if Stereo then
			local F1, F2 = RL_GetFocalesCorrections()
			local Oox = 0.25 * -F1.x / (F1.z - F1.x)
			local Ooy = 0.5 * -F1.y / (F1.w - F1.y)
			F1 = Vector4(Oox, Ooy, Oox, Ooy) + Vector4(-0.125, -0.25, 0.125, 0.25) * 0.5
			Oox = 0.25 * -F2.x / (F2.z - F2.x)
			Ooy = 0.5 * -F2.y / (F2.w - F2.y)
			F2 = Vector4(Oox, Ooy, Oox, Ooy) + Vector4(0.375, -0.25, 0.625, 0.25) * 0.5
			F1 = F1 * 2
			F2 = F2 * 2

			_CScript.S089301670716120038480552023498570398(3, F1)
			_CScript.S089301670716120038480552023498570398(4, F2)
		end

		_FFILocalFuncs[174](Vector4(0, 0, FinalSize.x, FinalSize.y))
		_CScript.S0117110023938341411416670234985703(Vector4(0, 0, FinalSize.x, FinalSize.y), MyShaderBlur_DIFF)

		RadiusScreen = RadiusScreen * 2
		uDisc = uDisc * 1
	end

	_FFILocalFuncs[178]()
	_FFILocalFuncs[195]()
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S00811662285112949213103702349857039842()
end

SmmallAdd = 0.1
MyShaderBlur_SSSSS_B = _EngineFuncs[292]([[
#define MFETCH FETCHCLAMP_B
	float4  DC1,DC2;
	float WZ;
	float WZ0 = MFETCH(tx1,TexCoord).x;
	if (WZ0 == 0)  RETURN(MFETCH(tx0,TexCoord));
	float4 Radius = (vector0/1.414f) * 0.0005 *  WZ0 ;
#define SmmallAdd ]] .. SmmallAdd .. [[
 * WZ0

	WZ = 1.0f/(abs(WZ0 - MFETCH(tx1,TexCoord+float2(Radius.w,0)).x)+SmmallAdd);
	DC2 = float4((MFETCH(tx0,TexCoord + 	float2(Radius.w,0))).xyz,1) * WZ;
	WZ = 1.0f/(abs(WZ0 - MFETCH(tx1,TexCoord+float2(0,-Radius.y)).x)+SmmallAdd);
	DC2 += float4((MFETCH(tx0,TexCoord + 	float2(0,-Radius.y))).xyz,1) * WZ;
	WZ = 1.0f/(abs(WZ0 - MFETCH(tx1,TexCoord+float2(-Radius.w,0)).x)+SmmallAdd);
	DC2 += float4((MFETCH(tx0,TexCoord + 	float2(-Radius.w,0))).xyz,1) * WZ;
	WZ = 1.0f/(abs(WZ0 - MFETCH(tx1,TexCoord+float2(0,Radius.y)).x)+SmmallAdd);
	DC2 += float4((MFETCH(tx0,TexCoord + 	float2(0,Radius.y))).xyz,1) * WZ;
	RETURN(DC2*1.0/DC2.w);
]])

function SSAO(Param_MediaSource, Param_MediaSource_SSSSS, Strenght, RadiusScreen, TranparencyCopy, globalTone, Viewport, DESTRENDERTARGET, DynamicResolution, Stereo)
	if Strenght >= 1 then
		SSAO_NORMALEMAP(Param_MediaSource, Param_MediaSource_SSSSS, Strenght, RadiusScreen, TranparencyCopy, globalTone, Viewport, DESTRENDERTARGET, DynamicResolution, Stereo)
	end
end

function Box2dGrow(MinMaxDest, MinMaxSrc)
	if MinMaxDest.x < MinMaxSrc.x then
		MinMaxDest.x = MinMaxSrc.x
	end

	if MinMaxDest.y < MinMaxSrc.y then
		MinMaxDest.y = MinMaxSrc.y
	end

	if MinMaxSrc.z < MinMaxDest.z then
		MinMaxDest.z = MinMaxSrc.z
	end

	if MinMaxSrc.w < MinMaxDest.w then
		MinMaxDest.w = MinMaxSrc.w
	end
end

cout = 0

function SSAO_BAG(VIEWPORTBAG)
	MODE_SSAO, LEVEL1_SSAO, LEVEL2_SSAO, SSAO_COPYMODE = RL_GetSSAOParam()

	if MODE_SSAO == 1 then
		local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
		local ZRENDER = RL_GetZRENDER()
		local PRENDER = RL_GetPRENDER()
		local ACCUMRENDER = RL_GetACCUMRENDER()
		ViewportInPexlFull = nil
		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

			if not IsProbeLight and not IsFullyInterpolated and not IsSecondaryRendering then
				if not ViewportInPexlFull then
					ViewportInPexlFull = VwprtInPixels
				else
					Box2dGrow(ViewportInPexlFull, VwprtInPixels)
				end
			end
		end

		if ViewportInPexlFull then
			SSAO(ZRENDER, PRENDER, LEVEL1_SSAO, LEVEL2_SSAO, SSAO_COPYMODE, 1, ViewportInPexlFull, ACCUMRENDER, DynamicOsampling, Stereo_X4)
		end
	end
end

function End()
	return
end
