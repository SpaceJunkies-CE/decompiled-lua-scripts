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
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")

RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
BLURCODE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\BLUR.LUA")
TONE_MAPPING = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\TONE_MAPPING.LUA")
FOG_BLUR_INTENSITY = 0.3
FOG_BLUR_ALPHA_MAX = 0.85
FOG_BLUR_COLOR = Vector4(0.8, 1, 0.9, 1)
FOG_BLUR_ADDBRIGHT = 0
FOG_BLUR_SIZE = 5
FOG_BLUR_MAXZ = 200000
MyShaderCopySimple = _EngineFuncs[292]("\t\tRETURN(FETCH_B(tx0,TexCoord));\n")
ApplyFogShader = _EngineFuncs[292]([[
	float4 blurColor = FETCH_B(tx1,TexCoord);
	float ZDepth = rcp(LOAD(tx0,TargetCoord ).x + 0.000000001);
	float fogAlpha = 1-1/exp(ZDepth*0.0001 * vector0.x);
	fogAlpha = clamp(fogAlpha,0,vector0.y);
	if (ZDepth > vector0.w) fogAlpha = 0;
	return float4(blurColor.xyz * (1 + fogAlpha*vector0.z) * vector1.xyz, fogAlpha);
]])
FOG_BLUR_TMP0 = _CScript.S04260337395015127791801002349857("W:%VR7 H:%VR14 B:3 T:4 Z:0 S:0 M:0 [FOG BLUR TMP0] VOID")
FOG_BLUR_TMP1 = _CScript.S04260337395015127791801002349857("W:%VR7 H:%VR14 B:3 T:4 Z:0 S:0 M:0 [FOG BLUR TMP1] VOID")

function BlurFog_SetFogIntensity(Intensity)
	FOG_BLUR_INTENSITY = Intensity
end

function BlurFog_SetAlphaMax(AlphaMax)
	FOG_BLUR_ALPHA_MAX = AlphaMax
end

function BlurFog_SetColor(Color)
	FOG_BLUR_COLOR = Color
end

function BlurFog_SetAddBright(AddBright)
	FOG_BLUR_ADDBRIGHT = AddBright
end

function BlurFog_SetBlurSize(Size)
	FOG_BLUR_SIZE = Size
end

function BlurFog_SetMaxZ(MaxZ)
	FOG_BLUR_MAXZ = MaxZ
end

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

function BLUR2(Param_int, Param_1nd, Param_2nd)
	MyShaderBlur = MyShaderBlur_SQUARE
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

function DoBlurFog(UseBlurFog, VP1, VP2, V1_BB, V2_BB, DOOsmpl, Stereo_X4, modeSimpleView)
	if UseBlurFog == true then
		local ACCUMRENDER = RL_GetACCUMRENDER()
		local ZRENDER = RL_GetZRENDER()
		local ACCUMSIZE = _CScript.S043300792042873622743434023498570(ACCUMRENDER)
		local BLURSIZE = _CScript.S043300792042873622743434023498570(FOG_BLUR_TMP0)
		local ViewportFullPixel = Vector4(ACCUMSIZE.x, ACCUMSIZE.y, ACCUMSIZE.x, ACCUMSIZE.y)

		_CScript.S0167054426215364986506080234985703984251("Fog Blur")

		if Stereo_X4 and modeSimpleView == false then
			local ViewportHL = VP1 * DOOsmpl
			local ViewportBL = VP1 * DOOsmpl
			local ViewportHR = VP2 * DOOsmpl
			local ViewportBR = VP2 * DOOsmpl
			ViewportHL.w = (ViewportHL.y + ViewportHL.w) * 0.5
			ViewportBL.y = ViewportHL.w
			ViewportHR.w = (ViewportHR.y + ViewportHR.w) * 0.5
			ViewportBR.y = ViewportHR.w
			local Magic1 = Vector4(0.5, 0.5, 0.5, 0.5) - _FFILocalFuncs[210](Vector4(V1_BB.x, V1_BB.y * -1)) * 0.5 + Vector4(-1 / V1_BB.z, -1 / V1_BB.w, 1 / V1_BB.z, 1 / V1_BB.w) * 0.5
			local Magic2 = Vector4(0.5, 0.5, 0.5, 0.5) - _FFILocalFuncs[210](Vector4(V2_BB.x, V2_BB.y * -1)) * 0.5 + Vector4(-1 / V2_BB.z, -1 / V2_BB.w, 1 / V2_BB.z, 1 / V2_BB.w) * 0.5

			_FFILocalFuncs[178](FOG_BLUR_TMP0)
			_FFILocalFuncs[176]()
			_FFILocalFuncs[195]()
			_FFILocalFuncs[173](false, false)
			_CScript.S02071769971596940578820602349857039842514()
			_CScript.S0891183274272391766701500234985703984(0, ACCUMRENDER)
			_CScript.S0121056688927032543407770234985(Vector4(0, 0, BLURSIZE.x, BLURSIZE.y), ViewportBL, MyShaderCopySimple)

			FOG_BLUR_TMP0, FOG_BLUR_TMP1 = BLUR2(FOG_BLUR_SIZE, FOG_BLUR_TMP0, FOG_BLUR_TMP1)

			_FFILocalFuncs[178](ACCUMRENDER)
			_FFILocalFuncs[176]()
			_FFILocalFuncs[195]()
			_FFILocalFuncs[173](false, false)
			_CScript.S020514617049748632360762023498570398425146()
			_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
			_CScript.S0891183274272391766701500234985703984(1, FOG_BLUR_TMP0)
			_CScript.S089301670716120038480552023498570398(0, Vector4(FOG_BLUR_INTENSITY, FOG_BLUR_ALPHA_MAX, FOG_BLUR_ADDBRIGHT, FOG_BLUR_MAXZ))
			_CScript.S089301670716120038480552023498570398(1, FOG_BLUR_COLOR)
			_CScript.S0121056688927032543407770234985(_FFILocalFuncs[211](ViewportBL, ViewportFullPixel), Vector4(0, 0, 1, 1), ApplyFogShader)
			_CScript.S0121056688927032543407770234985(_FFILocalFuncs[211](ViewportHL, ViewportFullPixel), Magic1, ApplyFogShader)
			_FFILocalFuncs[178](FOG_BLUR_TMP0)
			_FFILocalFuncs[176]()
			_FFILocalFuncs[195]()
			_FFILocalFuncs[173](false, false)
			_CScript.S02071769971596940578820602349857039842514()
			_CScript.S0891183274272391766701500234985703984(0, ACCUMRENDER)
			_CScript.S0121056688927032543407770234985(Vector4(0, 0, BLURSIZE.x, BLURSIZE.y), ViewportBR, MyShaderCopySimple)

			FOG_BLUR_TMP0, FOG_BLUR_TMP1 = BLUR2(FOG_BLUR_SIZE, FOG_BLUR_TMP0, FOG_BLUR_TMP1)

			_FFILocalFuncs[178](ACCUMRENDER)
			_FFILocalFuncs[176]()
			_FFILocalFuncs[195]()
			_FFILocalFuncs[173](false, false)
			_CScript.S020514617049748632360762023498570398425146()
			_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
			_CScript.S0891183274272391766701500234985703984(1, FOG_BLUR_TMP0)
			_CScript.S089301670716120038480552023498570398(0, Vector4(FOG_BLUR_INTENSITY, FOG_BLUR_ALPHA_MAX, FOG_BLUR_ADDBRIGHT, FOG_BLUR_MAXZ))
			_CScript.S089301670716120038480552023498570398(1, FOG_BLUR_COLOR)
			_CScript.S0121056688927032543407770234985(_FFILocalFuncs[211](ViewportBR, ViewportFullPixel), Vector4(0, 0, 1, 1), ApplyFogShader)
			_CScript.S0121056688927032543407770234985(_FFILocalFuncs[211](ViewportHR, ViewportFullPixel), Magic2, ApplyFogShader)
		else
			local ViewportL = VP1 * DOOsmpl
			local ViewportR = VP2 * DOOsmpl

			_FFILocalFuncs[178](FOG_BLUR_TMP0)
			_FFILocalFuncs[176]()
			_FFILocalFuncs[195]()
			_FFILocalFuncs[173](false, false)
			_CScript.S02071769971596940578820602349857039842514()
			_CScript.S0891183274272391766701500234985703984(0, ACCUMRENDER)
			_CScript.S0121056688927032543407770234985(Vector4(0, 0, BLURSIZE.x, BLURSIZE.y), ViewportL, MyShaderCopySimple)

			FOG_BLUR_TMP0, FOG_BLUR_TMP1 = BLUR2(FOG_BLUR_SIZE, FOG_BLUR_TMP0, FOG_BLUR_TMP1)

			_FFILocalFuncs[178](ACCUMRENDER)
			_FFILocalFuncs[176]()
			_FFILocalFuncs[195]()
			_FFILocalFuncs[173](false, false)
			_CScript.S020514617049748632360762023498570398425146()
			_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
			_CScript.S0891183274272391766701500234985703984(1, FOG_BLUR_TMP0)
			_CScript.S089301670716120038480552023498570398(0, Vector4(FOG_BLUR_INTENSITY, FOG_BLUR_ALPHA_MAX, FOG_BLUR_ADDBRIGHT, FOG_BLUR_MAXZ))
			_CScript.S089301670716120038480552023498570398(1, FOG_BLUR_COLOR)
			_CScript.S0121056688927032543407770234985(_FFILocalFuncs[211](ViewportL, ViewportFullPixel), Vector4(0, 0, 1, 1), ApplyFogShader)

			if modeSimpleView == false then
				_FFILocalFuncs[178](FOG_BLUR_TMP0)
				_FFILocalFuncs[176]()
				_FFILocalFuncs[195]()
				_FFILocalFuncs[173](false, false)
				_CScript.S02071769971596940578820602349857039842514()
				_CScript.S0891183274272391766701500234985703984(0, ACCUMRENDER)
				_CScript.S0121056688927032543407770234985(Vector4(0, 0, BLURSIZE.x, BLURSIZE.y), ViewportR, MyShaderCopySimple)

				FOG_BLUR_TMP0, FOG_BLUR_TMP1 = BLUR2(FOG_BLUR_SIZE, FOG_BLUR_TMP0, FOG_BLUR_TMP1)

				_FFILocalFuncs[178](ACCUMRENDER)
				_FFILocalFuncs[176]()
				_FFILocalFuncs[195]()
				_FFILocalFuncs[173](false, false)
				_CScript.S020514617049748632360762023498570398425146()
				_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
				_CScript.S0891183274272391766701500234985703984(1, FOG_BLUR_TMP0)
				_CScript.S089301670716120038480552023498570398(0, Vector4(FOG_BLUR_INTENSITY, FOG_BLUR_ALPHA_MAX, FOG_BLUR_ADDBRIGHT, FOG_BLUR_MAXZ))
				_CScript.S089301670716120038480552023498570398(1, FOG_BLUR_COLOR)
				_CScript.S0121056688927032543407770234985(_FFILocalFuncs[211](ViewportR, ViewportFullPixel), Vector4(0, 0, 1, 1), ApplyFogShader)
			end
		end

		_CScript.S00811662285112949213103702349857039842()
	end
end
