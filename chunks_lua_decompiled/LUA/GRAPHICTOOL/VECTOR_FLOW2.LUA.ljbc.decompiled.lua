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

CONV_RGB_YCoCg = [[
float3 RgbToYCoCg(float3 Rgb)
{
	float3 YCoCg;

	YCoCg.y = Rgb.x - Rgb.z;
	float tmp = Rgb.z + YCoCg.y/2;
	YCoCg.z = Rgb.y - tmp;
	YCoCg.x = tmp + YCoCg.z/2;

/*	YCoCg.x = dot(Rgb, float3(1.0/4,1.0/2,1.0/4));
	YCoCg.y = dot(Rgb, float3(-1.0/4,1.0/2,-1.0/4));
	YCoCg.z = dot(Rgb, float3(1.0/2,0,-1.0/2));*/
	return YCoCg;
}

float3 YCoCgToRgb(float3 YCoCg)
{
	float3 Rgb;

	float tmp = YCoCg.x - YCoCg.z/2;
	Rgb.y = YCoCg.z + tmp;
	Rgb.z = tmp - YCoCg.y/2;
	Rgb.x = Rgb.z + YCoCg.y;

/*	Rgb.x = dot(YCoCg, float3(1,-1,1));
	Rgb.y = dot(YCoCg, float3(1,1,0));
	Rgb.z = dot(YCoCg, float3(1,-1,-1));*/
	return Rgb;
}

]]
VECTORF_SHADER_TAA_ONLY = _EngineFuncs[292]([[
/*
	*****************************************************
	This will only use vetor computed in VECTORF_SHADER
	by getting the previous color (tx1)
	Previous color is used to "cut" history from
	zbuffer structure
	*****************************************************
*/

	float2 TCoor_X4 = TargetCoord.xy;
	float4 FirstSpeed = LOAD(tx0, TargetCoord.xy);

	float2 PreviousCoord = float2(TCoor_X4.xy);
	PreviousCoord *= vector0.xy;
	PreviousCoord += FirstSpeed.xy;

	float4 CoolorResult;
	float2 Clamped = (PreviousCoord)*vector0.z;
	Clamped = max(Clamped,vector1.xy+vector0.xy*2);
	Clamped = min(Clamped,vector1.zw-vector0.xy*2);

	float4 PreviousVectorSpeed = FETCH_B(tx2,Clamped);
	float PreviousSpeed = pow(length(PreviousVectorSpeed.xy-FirstSpeed.xy),2);
	

	float3 NewColor = LOAD(tx3,TargetCoord.xy).xyz;
	float3 NewColorYCoCg = RgbToYCoCg(NewColor).xyz;
	float3 NewColor1 = LOAD(tx3,int2(TargetCoord.xy + int2(-1,-1))).xyz;
	float3 NewColor2 = LOAD(tx3,int2(TargetCoord.xy + int2(1,-1))).xyz;
	float3 NewColor3 = LOAD(tx3,int2(TargetCoord.xy + int2(-1,1))).xyz;
	float3 NewColor4 = LOAD(tx3,int2(TargetCoord.xy + int2(1,1))).xyz;

	NewColor1 = RgbToYCoCg(NewColor1);
	NewColor2 = RgbToYCoCg(NewColor2);
	NewColor3 = RgbToYCoCg(NewColor3);
	NewColor4 = RgbToYCoCg(NewColor4);

	float3 minCol = min(min(min(NewColor1, NewColor2), min(NewColor3, NewColor4)), NewColorYCoCg);
	float3 maxCol = max(max(max(NewColor1, NewColor2), max(NewColor3, NewColor4)), NewColorYCoCg);

	NewColor1 = LOAD(tx3,int2(TargetCoord.xy + int2(-2,0))).xyz;
	NewColor2 = LOAD(tx3,int2(TargetCoord.xy + int2(2,0))).xyz;
	NewColor3 = LOAD(tx3,int2(TargetCoord.xy + int2(0,-2))).xyz;
	NewColor4 = LOAD(tx3,int2(TargetCoord.xy + int2(0,2))).xyz;

	NewColor1 = RgbToYCoCg(NewColor1);
	NewColor2 = RgbToYCoCg(NewColor2);
	NewColor3 = RgbToYCoCg(NewColor3);
	NewColor4 = RgbToYCoCg(NewColor4);
 
	minCol = min(min(min(NewColor1, NewColor2), min(NewColor3, NewColor4)), minCol);
	maxCol = max(max(max(NewColor1, NewColor2), max(NewColor3, NewColor4)), maxCol);

	CoolorResult = FETCHCLAMP_B(tx1,Clamped) ;
	CoolorResult = clamp(CoolorResult,0.0,10.0  );
	CoolorResult.a = clamp(
		0.8
		-PreviousVectorSpeed.a*0-vector2.x
		+vector0.w*10000
		-PreviousSpeed*0	,0,1);
		
		
	/* ============================================================ */
	/* Sharpen filtering => Begin */
	float2 Offset = 0;
	Offset.x = ddx(TexCoord.x);
	Offset.y = ddy(TexCoord.y)*2.0;
	float4 Blur = FETCHCLAMP_B(tx1,Clamped + Offset) ;
	Blur += FETCHCLAMP_B(tx1,Clamped - Offset) ;
	Offset.x = -Offset.x;
	Blur += FETCHCLAMP_B(tx1,Clamped + Offset) ;
	Blur += FETCHCLAMP_B(tx1,Clamped - Offset) ;
	Blur *= 0.25f;
	CoolorResult.xyz += (CoolorResult.xyz-Blur.xyz) * 0.15;
	CoolorResult.xyz = clamp(CoolorResult.xyz,0.0,10.0);
	/* Sharpen filtering => End */
	/* ============================================================ */
		

	// Debug Draw Vector Fields
	 //CoolorResult.a += clamp(length(PreviousVectorSpeed.xy-FirstSpeed.xy)*150,0,1);
	 //CoolorResult.xy += (PreviousVectorSpeed-FirstSpeed).xy*50;
	//*/

	NewColor = lerp(NewColor, CoolorResult.xyz, CoolorResult.a);
	NewColor = YCoCgToRgb(clamp(RgbToYCoCg(NewColor), minCol, maxCol));
	
/*	NewColor = 0;
	NewColor.xy = abs(FirstSpeed.xy*5000.0);*/

	RETURN(float4(NewColor,1));
]], CONV_RGB_YCoCg)
VECTORF_SHADER_TAA = _EngineFuncs[292]([[
/*
	*****************************************************
	This will only use vetor computed in VECTORF_SHADER
	by getting the previous color (tx1)
	Previous color is used to "cut" history from
	zbuffer structure
	*****************************************************
*/

	float2 TCoor_X4 = TargetCoord;
	float4 FirstSpeed = FETCH_B(tx0,float2(TCoor_X4.xy)*vector0.xy);

	float2 PreviousCoord = float2(TCoor_X4.xy);
	PreviousCoord *= vector0.xy;
	PreviousCoord += FirstSpeed;

	float4 CoolorResult;
	float2 Clamped = (PreviousCoord)*vector0.z;
	Clamped = max(Clamped,vector1.xy+vector0.xy*2);
	Clamped = min(Clamped,vector1.zw-vector0.xy*2);

	float4 PreviousVectorSpeed = FETCH_B(tx2,Clamped);
	float PreviousSpeed = pow(length(PreviousVectorSpeed.xy-FirstSpeed.xy),2);
	

	CoolorResult = FETCHCLAMP_B(tx1,Clamped) ;
	CoolorResult = clamp(CoolorResult,0.0,10.0  );
	CoolorResult.a = clamp(
		0.80
		-PreviousVectorSpeed.a*0-vector2.x
		+vector0.w*10000
		-PreviousSpeed*0	,0,1);;

	// Debug Draw Vector Fields
	 //CoolorResult.a += clamp(length(PreviousVectorSpeed.xy-FirstSpeed.xy)*150,0,1);
	 //CoolorResult.xy += (PreviousVectorSpeed-FirstSpeed).xy*50;
	//*/
	RETURN(CoolorResult);
]])

function COMPUTE_VF(PreviousCam, CamMat, ProjM, Viewport, u, OvrSmp, PreviousOvrSmp, ModeCopy, Stereo_X4, FocaleX4)
	CurrentFocaleX4 = Vector4(1, 1, 1, 1)
	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	local PreviousENDER = RL_GetACCUMRENDER_Previous()
	local ZRENDER = RL_GetZRENDER()
	local PrevZRENDER = RL_GetPrevious_ZRENDER()

	_CScript.S0167054426215364986506080234985703984251("VectorFlows")

	local AA_HISTORY = RL_GetAA_HISTORY()
	local PREV_AA_HISTORY = RL_GetPREV_AA_HISTORY()
	ModeCopy = ModeCopy and 1 or 0
	PreviousModeCopy = 0
	local usedShader = nil
	local needSwap = false

	if ModeCopy == 1 or PreviousModeCopy == 1 then
		usedShader = VECTORF_SHADER_TAA

		_CScript.S020514617049748632360762023498570398425146()
		_FFILocalFuncs[178](ACCUMRENDER)
	else
		ACCUMRENDER_COPY = RL_GetACCUMRENDER_COPY()
		usedShader = VECTORF_SHADER_TAA_ONLY

		_FFILocalFuncs[178](ACCUMRENDER_COPY)
		_CScript.S0891183274272391766701500234985703984(3, ACCUMRENDER)
		_CScript.S02071769971596940578820602349857039842514()

		needSwap = true
	end

	local LoopX4 = 1

	if Stereo_X4 then
		Viewport.y = Viewport.y * 0.5
		Viewport.w = Viewport.w * 0.5
		LoopX4 = 2
	end

	while LoopX4 ~= 0 do
		_FFILocalFuncs[176](Viewport)
		_FFILocalFuncs[173](false, false)

		local QuadMat = CamMat:Clone()
		QuadMat.T = QuadMat.T + QuadMat.K * -4000

		_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, QuadMat)

		local SYMETRYBUFFERSIZE = _CScript.S01100492263521379739287002349857039842()

		_CScript.S0891183274272391766701500234985703984(0, AA_HISTORY)
		_CScript.S0891183274272391766701500234985703984(1, PreviousENDER)
		_CScript.S0891183274272391766701500234985703984(2, PREV_AA_HISTORY)

		local Clip = _FFILocalFuncs[211](Viewport * PreviousOvrSmp / OvrSmp, _FFILocalFuncs[210](Vector4(1 / SYMETRYBUFFERSIZE.x, 1 / SYMETRYBUFFERSIZE.y, 0, 0)))

		_CScript.S089301670716120038480552023498570398(0, Vector4(1 / SYMETRYBUFFERSIZE.x, 1 / SYMETRYBUFFERSIZE.y, PreviousOvrSmp / OvrSmp, ModeCopy))
		_CScript.S089301670716120038480552023498570398(1, Clip)
		_CScript.S089301670716120038480552023498570398(2, Vector4(PreviousModeCopy))
		_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1) * 150000, usedShader)

		LoopX4 = LoopX4 - 1
		Viewport.y = Viewport.y + Viewport.w
		Viewport.w = Viewport.w * 2
	end

	_CScript.S00811662285112949213103702349857039842()
	_CScript.S02071769971596940578820602349857039842514()

	if Viewport.x ~= 0 then
		-- Nothing
	end

	return needSwap
end

function COMPUTE_VF_BAG(VIEWPORTBAG, Stereo_X4, DynamicOsampling, PreviousDynamicOsampling)
	local PreviousViewportsCamera = RL_GetPreviousVPCamera()
	needSwap = false
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsProbeLight and not IsSecondaryRendering and PreviousViewportsCamera[u] then
			needSwap = COMPUTE_VF(PreviousViewportsCamera[u], Camera, ProjM, VwprtInPixels, u, DynamicOsampling, PreviousDynamicOsampling, IsFullyInterpolated, Stereo_X4, V_BB)
		end
	end

	return needSwap
end
