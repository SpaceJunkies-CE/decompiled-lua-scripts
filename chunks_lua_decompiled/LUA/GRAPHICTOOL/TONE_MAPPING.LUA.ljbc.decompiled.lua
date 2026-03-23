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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
_EngineFuncs[353](-1, 1, 0.001)
_EngineFuncs[353](-1, 2, 0.001)
_EngineFuncs[353](-1, 3, 0.001)

BLOOM_HIGH_QUALITY = false
LATENCY_DOWN = 0.005
LATENCY_UP = 0.15
GLOBAL_EVAL_MULTIPLICATOR = 1
BLACK_MIN = 0
NEUTRAL_POINT = 50
TONE_CURVE = 0.65
SOFT_TONE_THRESHOLD = 0.02
TONE_PIVOT = NEUTRAL_POINT * 0.0001
SOFT_TONE_OFFSET = math.pow(SOFT_TONE_THRESHOLD / TONE_PIVOT, TONE_CURVE) * TONE_PIVOT
BLOOM_INTENSITY = 0.4
BLOOM_NBR_PASSES = 7
BLOOM_STEP_MULT = 2

if BLOOM_HIGH_QUALITY == true then
	TONEMAP_CTR1 = 25
	TONEMAP_CTR2 = 15
	TONEMAP_CTR3 = 8
	BLOOM_INTENSITY = BLOOM_INTENSITY * 1.1
	BLOOM_NBR_PASSES = BLOOM_NBR_PASSES + 1
else
	TONEMAP_CTR1 = 15
	TONEMAP_CTR2 = 8
end

SATURATION = 1
BLURCODE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\BLUR.LUA")
BLUR_GLOW_CODE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\BLUR_GLOW.LUA")
NOISEMAP = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\MAPS\\BlueNoise.png")
TONEMAP = _CScript.S04260337395015127791801002349857("W:64 H:64 B:2 T:4 Z:0 S:0 M:1 [TONE MAPPING FINALBUFF] VOID")
TONEMAP_Latency = {}
TONEMAP_Latency_Previous = {}
TONEMAP_Latency_2 = {}
TONEMAP_Latency_3 = {}
TONEMAP_Latency_4 = {}
TONEMAP_TMP0 = {}
TONEMAP_TMP1 = _CScript.S04260337395015127791801002349857("W:%VR" .. tostring(TONEMAP_CTR1) .. " H:%VR" .. tostring(TONEMAP_CTR1) .. " B:3 T:4 Z:0 S:0 M:0 [TONE MAPPING TMP1] VOID")
TONEMAP_TMP2 = _CScript.S04260337395015127791801002349857("W:%VR" .. tostring(TONEMAP_CTR1) .. " H:%VR" .. tostring(TONEMAP_CTR1) .. " B:3 T:4 Z:0 S:0 M:0 [TONE MAPPING TMP2] VOID")

if BLOOM_HIGH_QUALITY == true then
	TONEMAP_TMP3 = _CScript.S04260337395015127791801002349857("W:%VR" .. tostring(TONEMAP_CTR2) .. " H:%VR" .. tostring(TONEMAP_CTR2) .. " B:3 T:4 Z:0 S:0 M:0 [TONE MAPPING TMP3] VOID")
	TONEMAP_TMP4 = _CScript.S04260337395015127791801002349857("W:%VR" .. tostring(TONEMAP_CTR2) .. " H:%VR" .. tostring(TONEMAP_CTR2) .. " B:3 T:4 Z:0 S:0 M:0 [TONE MAPPING TMP4] VOID")
	TONEMAP_TMP5 = _CScript.S04260337395015127791801002349857("W:%VR" .. tostring(TONEMAP_CTR3) .. " H:%VR" .. tostring(TONEMAP_CTR3) .. " B:3 T:4 Z:0 S:0 M:0 [TONE MAPPING TMP5] VOID")
	TONEMAP_TMP6 = _CScript.S04260337395015127791801002349857("W:%VR" .. tostring(TONEMAP_CTR3) .. " H:%VR" .. tostring(TONEMAP_CTR3) .. " B:3 T:4 Z:0 S:0 M:0 [TONE MAPPING TMP6] VOID")
else
	TONEMAP_TMP3 = _CScript.S04260337395015127791801002349857("W:%VR" .. tostring(TONEMAP_CTR2) .. " H:%VR" .. tostring(TONEMAP_CTR2) .. " B:3 T:4 Z:0 S:0 M:0 [TONE MAPPING TMP3] VOID")
	TONEMAP_TMP4 = _CScript.S04260337395015127791801002349857("W:%VR" .. tostring(TONEMAP_CTR2) .. " H:%VR" .. tostring(TONEMAP_CTR2) .. " B:3 T:4 Z:0 S:0 M:0 [TONE MAPPING TMP4] VOID")
	TONEMAP_TMP5 = nil
	TONEMAP_TMP6 = nil
end

function AllocateBuffers(vpIndex)
	local tmp0String = "W:%VR" .. tostring(TONEMAP_CTR1) .. " H:%VR" .. tostring(TONEMAP_CTR1) .. " B:3 T:4 Z:0 S:0 M:0 [TONE MAPPING TMP0 VP" .. tostring(vpIndex) .. "] VOID"
	local latencyString1 = "W:16 H:8 B:3 T:3 Z:0 S:0 M:0 L:1 [TONE MAPPING FINALBUFFLatc 1 VP" .. tostring(vpIndex) .. "] VOID"
	local latencyString2 = "W:16 H:8 B:3 T:3 Z:0 S:0 M:0 L:1 [TONE MAPPING FINALBUFFLatc 2 VP" .. tostring(vpIndex) .. "] VOID"
	local latencyString3 = "W:16 H:8 B:3 T:3 Z:0 S:0 M:0 L:1 [TONE MAPPING FINALBUFFLatc 3 VP" .. tostring(vpIndex) .. "] VOID"
	local latencyString4 = "W:16 H:8 B:3 T:3 Z:0 S:0 M:0 L:1 [TONE MAPPING FINALBUFFLatc 4 VP" .. tostring(vpIndex) .. "] VOID"
	local latencyString5 = "W:16 H:8 B:3 T:3 Z:0 S:0 M:0 L:1 [TONE MAPPING FINALBUFFLatc 5 VP" .. tostring(vpIndex) .. "] VOID"

	if vpIndex == 1 then
		TONEMAP_TMP0[vpIndex] = _CScript.S04260337395015127791801002349857(tmp0String)
		TONEMAP_Latency[vpIndex] = _CScript.S04260337395015127791801002349857(latencyString1)
		TONEMAP_Latency_Previous[vpIndex] = _CScript.S04260337395015127791801002349857(latencyString2)
		TONEMAP_Latency_2[vpIndex] = _CScript.S04260337395015127791801002349857(latencyString3)
		TONEMAP_Latency_3[vpIndex] = _CScript.S04260337395015127791801002349857(latencyString4)
		TONEMAP_Latency_4[vpIndex] = _CScript.S04260337395015127791801002349857(latencyString5)
	else
		TONEMAP_TMP0[vpIndex] = _CScript.S0425050575272361228949370234985703984251463(tmp0String)
		TONEMAP_Latency[vpIndex] = _CScript.S0425050575272361228949370234985703984251463(latencyString1)
		TONEMAP_Latency_Previous[vpIndex] = _CScript.S0425050575272361228949370234985703984251463(latencyString2)
		TONEMAP_Latency_2[vpIndex] = _CScript.S0425050575272361228949370234985703984251463(latencyString3)
		TONEMAP_Latency_3[vpIndex] = _CScript.S0425050575272361228949370234985703984251463(latencyString4)
		TONEMAP_Latency_4[vpIndex] = _CScript.S0425050575272361228949370234985703984251463(latencyString5)
	end
end

AllocateBuffers(1)
_EngineFuncs[377](201, "OnMapLoaded")

DelayBeforeLatency = 0

function OnMapLoaded()
	DelayBeforeLatency = 1000
end

function EventFinishedLoaded(finished)
	if (finished == TONEMAP or finished == TONEMAP_Latency[1] or finished == TONEMAP_Latency_Previous[1] or finished == TONEMAP_Latency_2[1] or finished == TONEMAP_Latency_3[1] or finished == TONEMAP_Latency_4[1] or finished == TONEMAP_TMP0[1] or finished == TONEMAP_TMP1 or finished == TONEMAP_TMP2 or finished == TONEMAP_TMP3 or finished == TONEMAP_TMP4 or finished == TONEMAP_TMP5 or finished == TONEMAP_TMP6) and finished ~= nil then
		_CScript.S0167054426215364986506080234985703984251("ToneMapping EndLoad")
		_CScript.S01360732760123114066574602349()
		_FFILocalFuncs[178](finished)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[178]()
		_CScript.S00811662285112949213103702349857039842()
	end
end

MyShaderCopySimple = _EngineFuncs[292]("\t\tRETURN(FETCH_B(tx0,TexCoord));\n")
MyShaderCombineBlurs = _EngineFuncs[292]([[
 		float average = pow(vector0.w,0.5);
 		float4 color0 = FETCH_B(tx0,TexCoord) * vector0.x;
 		float4 color1 = FETCH_B(tx1,TexCoord) * vector0.y;
 		float4 color2 = FETCH_B(tx2,TexCoord) * vector0.z;
 		float3 bloom = color0.xyz * vector0.x*6.0 + color1.xyz * vector0.y*6 + color2.xyz * vector0.z*6;
// 		float3 bloom = max(max(color0.xyz * vector0.x*2.0, color1.xyz * vector0.y*4), color2.xyz * vector0.z*8);
 		bloom = pow(bloom,1.0) * average * 10;
		bloom = lerp(dot(bloom.xyz,0.33333),bloom,0.5);
 		return (float4(bloom*0.08,0));
 ]])
MyShaderGlowFirstCopy = _EngineFuncs[292]([[
		float3 CC0 = max(FETCH_B(tx0,TexCoord + float2(-0.25,-0.25) * vector0.zw),0).xyz;
		float3 CC1 = max(FETCH_B(tx0,TexCoord + float2(-0.25,0.25) * vector0.zw),0).xyz;
		float3 CC2 = max(FETCH_B(tx0,TexCoord + float2(0.25,-0.25) * vector0.zw),0).xyz;
		float3 CC3 = max(FETCH_B(tx0,TexCoord + float2(0.25,0.25) * vector0.zw),0).xyz;
		float3 CC = (CC0 + CC1 + CC2 + CC3) * 0.25;
/*		float3 CC = 0;
		for (int y = -2; y <= 2; y++)
		{
			for (int x = -2; x <= 2; x++)
			{
				CC += max(FETCH_B(tx0,TexCoord + float2(sign(x) * 0.5 * (abs(x) *2 -1) / 4.0,sign(y) * 0.5 * (abs(y) *2 -1) / 4.0) * vector0.zw),0).xyz;
			}
		}
		CC *= 1.0 / 25;*/
/*		float3 CC0 = max(FETCH_B(tx0,TexCoord + float2(-0.333,-0.333) * vector0.zw),0).xyz;
		float3 CC1 = max(FETCH_B(tx0,TexCoord + float2(-0.333,0.333) * vector0.zw),0).xyz;
		float3 CC2 = max(FETCH_B(tx0,TexCoord + float2(0.333,-0.333) * vector0.zw),0).xyz;
		float3 CC3 = max(FETCH_B(tx0,TexCoord + float2(0.333,0.333) * vector0.zw),0).xyz;
		float3 CC4 = max(FETCH_B(tx0,TexCoord + float2(-0.333,0.0) * vector0.zw),0).xyz;
		float3 CC5 = max(FETCH_B(tx0,TexCoord + float2(0.333,0.0) * vector0.zw),0).xyz;
		float3 CC6 = max(FETCH_B(tx0,TexCoord + float2(0.0,-0.333) * vector0.zw),0).xyz;
		float3 CC7 = max(FETCH_B(tx0,TexCoord + float2(0.0,0.333) * vector0.zw),0).xyz;
		float3 CC8 = max(FETCH_B(tx0,TexCoord + float2(0.0,0.0) * vector0.zw),0).xyz;
		float3 CC = (CC0 + CC1 + CC2 + CC3 + CC4 + CC5 + CC6 + CC7 + CC8) / 9;*/

		float3 Filter;
		Filter.xy = abs(TexCoord*vector0.x-0.5) * 2.0;
		Filter.z = Filter.x;
		Filter.xy = saturate((1 - Filter.xy*float2(1.25,1))*float2(5,5));
		Filter.z = saturate(Filter.z * 10);
		Filter.xyz = max(Filter.xyz, vector1.x);
		CC.rgb *= (Filter.x * Filter.y * Filter.z);

/*		float2 Filter = abs(TexCoord*vector0.x-0.5) * 2.0;
		Filter.x = abs(Filter.x-0.5) * 2.0;
		float Mult = max(Filter.x,Filter.y);
		Mult = clamp(9-Mult*10,0,1);
		CC.rgb *= Mult;*/
//		CC.rgb *= lerp(Mult,1,0.5);

		CC.rgb = max(CC.rgb-vector0.y,0);
		RETURN(float4(CC,1));
]])
MyShaderAlphaHalf = _EngineFuncs[292]([[
		float4 CC = max(FETCH_B(tx0,TexCoord),0);
		CC .a = 0.5;
		RETURN(CC);
]])
POW_EVAL_TONE = 0.45
MyShaderCopyGlobalGlow = _EngineFuncs[292]([[
	float4 mycolor = max(FETCH_B(tx0,(TexCoord)),0);
//	float GlobalStat = log(max(max(mycolor.r,mycolor.g),mycolor.b)+0.000001);
	float GlobalStat = log(max(dot(mycolor.xyz,1.0/3.0),0.001) * 1.8);
	return float4(GlobalStat, GlobalStat*GlobalStat, 0, 0);
]])
MyShaderLatency = _EngineFuncs[292]([[
//		float4 Current  = exp(FETCH_B(tx0,(TexCoord)));
		float4 Current  = exp(FETCHLOD_P(tx0,(TexCoord),5));
		float4 Previous = FETCH_B(tx1,(TexCoord));

		float latency = vector0.x;
		if (Previous.x>Current.x)
			latency = vector0.y;
		float4 Ret = lerp(Previous,Current,latency);
		Ret.z = Current.x;
		Ret = clamp(Ret,0.0000001, 0.5);
		RETURN(Ret);
]], "#pragma Target_IsABGR32(0)")
local ToneMappingOutput = [[
#undef RETURN_TYPE
#undef RETURN_SEMANTIC

struct ToneMappingOutput
{
	float4	Color : SV_Target;
	float	Depth : SV_Depth;
};

float toneCurve(float v)
{
	float pivot = ]] .. NEUTRAL_POINT .. [[
 * (1/ 10000.0f);
	float ToneCurve = vector3.y;
	return pow(v/pivot,ToneCurve)*pivot;
}

#define LuminanceSaturation ]] .. SATURATION .. [[

// Exponential mapping
float3 ToneMapLog(float3 color)
{
	float pixelLuminance = dot(color, 1.0/3.0);
    float LINEAR = 0.5;
	float toneMappedLuminance = log(pixelLuminance/LINEAR + 1) * LINEAR;
	return toneMappedLuminance * pow(color / (pixelLuminance+0.000001), LuminanceSaturation);
}

#define RETURN_TYPE ToneMappingOutput
#define RETURN_SEMANTIC
]]
MyShaderCopyToneMapping = _EngineFuncs[292]([[
 #define GLOBAL_EVAL vector4.x
	ToneMappingOutput output;
	float Noise = 0;
	float4 GlobalStat = FETCH_B(tx1,float2(0.5,0.5));
	float4 GlowT = FETCH_B(tx2,(TexCoord));
	float2 OriginalTexCoord = (TexCoord*vector6.zw + vector6.xy) * vector3.x;
	float4 Original = max(FETCH_B(tx0,OriginalTexCoord),0)+Noise/64.0f;


	float GlobalStatAverage = GlobalStat.x;
	GlobalStatAverage = toneCurve(GlobalStatAverage);
	GlobalStatAverage = GlobalStatAverage/(GLOBAL_EVAL);
	Original.xyz = (Original.xyz + GlowT.xyz*float3(0.8,0.6,1)*]] .. BLOOM_INTENSITY .. [[
) / GlobalStatAverage;
//	Original.xyz = ToneMapLog(Original.xyz);

	float4 Ret = Original;

	float blackMin = vector3.z;
	Ret.xyz = (Ret.xyz + blackMin) / (1 + blackMin);

	Ret.a = 0;
	Ret = pow(Ret,]] .. GAMMA_CORRECTION .. [[
);

//	Ret = clamp(Ret,0,4);

//FINAL_MUL_FILTER
	output.Color = Ret;//clamp(Ret*vector0,0,1);
	output.Color.rgb = lerp(dot(output.Color.rgb,0.333333),output.Color.rgb,1-vector5.x);//clamp(Ret*vector0,0,1);
//FINAL_BLEND_FILTER
	//output.Color = clamp(lerp(output.Color,vector2,vector2.a),0,1);
	//output.Color.a =1;
	//output.Color = clamp(Ret*vector0,0,1);
	float Depth = FETCH_P(tx3, OriginalTexCoord).x;
	output.Depth = Depth;
    output.Color.rgb += (FETCH_P(tx4, ScreenPos.xy/256.0 + vector1.xy).rgb * 2 - 1) / 512;
	//if (output.Color.r < LOWLIMIMT) output.Color.rgb = pow(output.Color.rgb* (1.0f/LOWLIMIMT),2.0)*LOWLIMIMT;
	///output.
	//output.Color = pow(output.Color,0.25);
	RETURN(output);
]], ToneMappingOutput)

function TONEMAP_TEXTURE_READ(Coordinate)
	return
end

LastAverageValue = 1000000

function TONEMAP_TEXTURE_COMPUTE(vpIndex, vpRelCoords, DynamicOsampling, GLOBAL_EVAL, BlackWhiteFactor, UseStereo, CurTeleport)
	local AccumRender = RL_GetACCUMRENDER()
	local blackWhiteFactorFromGameplay = RL_GetBlackWhiteParam() or 0
	BlackWhiteFactor = BlackWhiteFactor or 0
	BlackWhiteFactor = math.min(math.max(0, math.max(BlackWhiteFactor, blackWhiteFactorFromGameplay)), 1)

	if not AccumRender then
		return
	end

	_CScript.S0167054426215364986506080234985703984251("Tone mapping")
	_CScript.S007901049882239850494492023498570398425146325(true)

	if TONEMAP_TMP0[vpIndex] == nil then
		AllocateBuffers(vpIndex)
	end

	local FRAMBUFSIZEG = _CScript.S021707539534492259773153023498570398()
	local TONEMAPSIZE = _CScript.S043300792042873622743434023498570(TONEMAP_TMP0[vpIndex])
	local ACCUMSIZE = _CScript.S043300792042873622743434023498570(AccumRender)
	local Cor = 1 / DynamicOsampling

	_FFILocalFuncs[178](TONEMAP_TMP0[vpIndex])
	_FFILocalFuncs[176]()
	_FFILocalFuncs[195]()
	_FFILocalFuncs[173](false, false)
	_EngineFuncs[317]()
	_EngineFuncs[322]()
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S0891183274272391766701500234985703984(0, AccumRender)
	_CScript.S089301670716120038480552023498570398(0, Vector4(Cor, 0 * LastAverageValue, 1 / TONEMAPSIZE.x, 1 / TONEMAPSIZE.y))

	local FirstCopyVec1 = Vector4(1, 0, 0, 0)

	if UseStereo and _CScript.S096410510619639500969119023498570398425(vpRelCoords, Vector4(0, 0, 1, 1), 0.0001) then
		FirstCopyVec1 = Vector4(0, 0, 0, 0)
	end

	_CScript.S089301670716120038480552023498570398(1, FirstCopyVec1)
	_CScript.S012011197771252570501030023498570(Vector4(0, 0, TONEMAPSIZE.x, TONEMAPSIZE.y), vpRelCoords * DynamicOsampling, MyShaderGlowFirstCopy)

	local ToneBlurImage, ToneBlurImageTmp = _EngineFuncs[359](BLUR_GLOW_CODE, "BLUR", BLOOM_NBR_PASSES, BLOOM_STEP_MULT, TONEMAP_TMP0[vpIndex], TONEMAP_TMP1, TONEMAP_TMP2, TONEMAP_TMP3, TONEMAP_TMP4, TONEMAP_TMP5, TONEMAP_TMP6)

	_FFILocalFuncs[178](TONEMAP)
	_FFILocalFuncs[195]()
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S0891183274272391766701500234985703984(0, ToneBlurImage)
	_CScript.S089301670716120038480552023498570398(0, Vector4(10000))
	_CScript.S012011197771252570501030023498570(Vector4(0, 0, _CScript.S043300792042873622743434023498570(TONEMAP).x, _CScript.S043300792042873622743434023498570(TONEMAP).y), Vector4(0, 0, 1, 1), MyShaderCopyGlobalGlow)

	TONEMAP_Latency[vpIndex] = TONEMAP_Latency_4[vpIndex]
	TONEMAP_Latency_Previous[vpIndex] = TONEMAP_Latency[vpIndex]
	TONEMAP_Latency_2[vpIndex] = TONEMAP_Latency_Previous[vpIndex]
	TONEMAP_Latency_3[vpIndex] = TONEMAP_Latency_2[vpIndex]
	TONEMAP_Latency_4[vpIndex] = TONEMAP_Latency_3[vpIndex]

	_FFILocalFuncs[178](TONEMAP_Latency[vpIndex])
	_FFILocalFuncs[176]()
	_FFILocalFuncs[195]()
	_FFILocalFuncs[173](false, false)
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S0891183274272391766701500234985703984(0, TONEMAP)
	_CScript.S0891183274272391766701500234985703984(1, TONEMAP_Latency_Previous[vpIndex])

	if vpIndex == 1 then
		if CurTeleport then
			DelayBeforeLatency = 100
		end

		if DelayBeforeLatency > 0 then
			DelayBeforeLatency = DelayBeforeLatency - _CScript.S0920048163272665575829650234985703984()

			if DelayBeforeLatency < 0 then
				DelayBeforeLatency = 0
			end
		end
	end

	if DelayBeforeLatency > 0 then
		_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1))
	else
		_CScript.S089301670716120038480552023498570398(0, Vector4(LATENCY_DOWN, LATENCY_UP))
	end

	_CScript.S0117110023938341411416670234985703(Vector4(0, 0, 16, 8), MyShaderLatency)

	if vpIndex == 1 and _CScript.S0427097092706268675145110234985703984251(TONEMAP_Latency_4[vpIndex]) then
		local BeforeToneColor = _FFILocalFuncs[114](TONEMAP_Latency_4[vpIndex], 8, 4)
		LastAverageValue = BeforeToneColor.z

		_EngineFuncs[353](-1, 1, LastAverageValue)

		local fixedTMF = math.pow(LastAverageValue / TONE_PIVOT, TONE_CURVE) * TONE_PIVOT

		_EngineFuncs[353](-1, 2, fixedTMF)

		local softTMF = fixedTMF

		if SOFT_TONE_OFFSET < softTMF then
			local dif = (softTMF - SOFT_TONE_OFFSET) * 10000
			softTMF = SOFT_TONE_OFFSET + math.log(dif + 1) * 0.0001
		end

		_EngineFuncs[353](-1, 3, softTMF)
	end

	_CScript.S01641708550801850494754502349857039842514()
	_FFILocalFuncs[176]()
	_FFILocalFuncs[195]()
	_FFILocalFuncs[173](true, false)
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S0891183274272391766701500234985703984(0, AccumRender)
	_CScript.S0891183274272391766701500234985703984(1, TONEMAP_Latency[vpIndex])
	_CScript.S0891183274272391766701500234985703984(2, TONEMAP_TMP2)
	_CScript.S0891183274272391766701500234985703984(3, _CScript.S088415925969664529209780023498570398425146325278(AccumRender))

	if INPUT_IsNoVR() then
		BLACK_MIN = 0.05
	else
		BLACK_MIN = 0
	end

	_CScript.S089301670716120038480552023498570398(3, Vector4(DynamicOsampling, TONE_CURVE, BLACK_MIN))
	_CScript.S089301670716120038480552023498570398(4, Vector4(GLOBAL_EVAL_MULTIPLICATOR * GLOBAL_EVAL / 10))
	_CScript.S089301670716120038480552023498570398(1, _FFILocalFuncs[201]())
	_CScript.S089301670716120038480552023498570398(5, Vector4(BlackWhiteFactor))
	_CScript.S089301670716120038480552023498570398(6, Vector4(vpRelCoords.x, vpRelCoords.y, vpRelCoords.z - vpRelCoords.x, vpRelCoords.w - vpRelCoords.y))
	_CScript.S0891183274272391766701500234985703984(4, NOISEMAP)

	local vpPixelCoords = _FFILocalFuncs[211](vpRelCoords, Vector4(FRAMBUFSIZEG.x, FRAMBUFSIZEG.y, FRAMBUFSIZEG.x, FRAMBUFSIZEG.y))

	_CScript.S0121056688927032543407770234985(vpPixelCoords, Vector4(0, 0, 1, 1), MyShaderCopyToneMapping)
	_FFILocalFuncs[173](false, false)
	_CScript.S00811662285112949213103702349857039842()
end
