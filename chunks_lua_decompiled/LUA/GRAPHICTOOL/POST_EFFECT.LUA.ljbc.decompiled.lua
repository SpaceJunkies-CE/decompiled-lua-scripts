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
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\Curve2D.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")

RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
DWNSCALEPERCENT = 50
BUFFER1 = _CScript.S04260337395015127791801002349857("W:%VR" .. DWNSCALEPERCENT .. " H:%VR" .. DWNSCALEPERCENT .. " B:3 T:4 Z:0 S:0 M:0 [POST EFFECT 1] VOID")
BUFFER2 = _CScript.S04260337395015127791801002349857("W:%VR" .. DWNSCALEPERCENT .. " H:%VR" .. DWNSCALEPERCENT .. " B:3 T:4 Z:0 S:0 M:0 [POST EFFECT 2] VOID")
bCMBE = false
local MAN_FADE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FADE.LUA")
MyShaderCopy = _EngineFuncs[292]("\t\tRETURN((FETCH_B(tx0,TexCoord)));\n\t")
MyShaderCopyTexCoord = _EngineFuncs[292]("\t\t\tRETURN((LOAD(tx0,TargetCoord)));\n\t\t")
WELCOM_SHDER = _EngineFuncs[292]([[
		float OoZDepth = LOAD(tx1,TargetCoord ).x;
		if (OoZDepth == 0) discard;

		float ZDepth = rcp(OoZDepth + 0.000000001);
	#define CAMERAPOS vector1
	#define SPHERECENTER vector2
	#define RADIUS abs(vector0.x)
	#define SIGN_RADIUS sign(vector0.x)
	#define COLOR vector6
		float4 World = (WorldPos-CAMERAPOS);
		float4 W2 = World*rcp(ScreenPos.z);
		World = (W2 * ZDepth + CAMERAPOS) - SPHERECENTER;
		World.w = 0;
		ZDepth = length(World.rgb) + length(cos(World.rgb * 0.08)*2.5);
		float4 C = LOAD(tx0,TargetCoord);
		TargetCoord.x = TargetCoord.x + 0.5;
		float4 C1 = LOAD(tx0,TargetCoord);
		TargetCoord.y = TargetCoord.y + 0.5;
		float4 C2 = LOAD(tx0,TargetCoord );
		float4 R = clamp(length(C-C1) + length(C-C2),0,1) * 0.5 * COLOR;

		// first wave (alpha = tron/real)
		float ZF = clamp((SIGN_RADIUS*(ZDepth - RADIUS)/(ZDepth*0.25) ),0,1);
		R.a = ZF;
		R += pow(sin(ZF*3.1415927),0.25) * float4(0.5,0.5,1,0)*120.0*R*0.25;

		// second wave (darkerning 1)
		float radius2 = RADIUS * 15;
		float v = pow(ZDepth-radius2, 1);
		float ZF2 = 1.2 - clamp((SIGN_RADIUS*(v)/(ZDepth*0.25) ),0.5,1);
		R.rgb *= ZF2;

		// third wave (darkerning 2)
		float radius3 = RADIUS * 25;
		v = pow(ZDepth-radius3, 1);
		ZF2 = 1 - clamp((SIGN_RADIUS*(v)/(ZDepth*0.25) ),0,1);
		R.rgb *= ZF2;
		//R += pow(sin(ZF2*3.1415927),0.25) * float4(0.5,0.5,1,0)*120.0*R*0.25;

		RETURN(R);
	]])
WelcomeSpatialFunc = [[
	#define TIME vector0.x
	#define SCAN_FREQUENCY 0.35
	#define SCAN_SPEED 0.5
	#define SCAN_DIST 1300
	#define SCAN_THICKNESS 250
	#define SCAN_COLOR float3(1, 0.5, 0.8)

		float4 ComputeWelcomeSpatial(float4 RIN, float3 POS, float3 DIR, float F, float4 World)
		{
			float4 R = RIN;

			// first wave (alpha = transition tron/real)
			float3 V = World.xyz - POS;
			float D = dot(V, DIR);
			float alpha = D;
			float ZF = saturate(alpha);
			R.a = ZF;
			R.rgb *= 0.35 * F;

			// scanning effect
			float cosT = (0.5 * cos(2 * 3.14159 * SCAN_FREQUENCY * TIME)) + 0.5;
			float derivativeSign = -sign((sin(2 * 3.14159 * SCAN_FREQUENCY * TIME)));
			float c = cosT;
			if (derivativeSign < 0) c = 1 - c;
			float scanFactor = derivativeSign * c;
			float DM = max(0, D);
			float scanDelta = scanFactor * SCAN_DIST - DM;
			float f = 1 - step(SCAN_THICKNESS, scanDelta);
			float value = f * max(0, scanDelta) / SCAN_THICKNESS;
			float3 scanAdd = 5 * value * SCAN_COLOR * (2 * length(R.rgb) + 0.007);

			// edge on transition
			float3 edgeColor = 0.3 * SCAN_COLOR;
			float L = 0.5;
			float3 edgeAdd = saturate(edgeColor * exp(-L * D));
			R.rgb += edgeAdd;
			R.rgb += 0.5 * scanAdd * (1 - c);

			return R;
		}
	]]
WELCOM_SHDER_SPATIAL = _EngineFuncs[292]([[
	#define CAMERAPOS vector1
	#define RADIUS 500
	#define LENGTH 3000

		float OoZDepth = LOAD(tx1,TargetCoord ).x;
		if (OoZDepth == 0) discard;

		// compute world coordinates
		float ZDepth = rcp(OoZDepth + 0.000000001);
		float4 World = (WorldPos - CAMERAPOS);
		float4 W2 = World * rcp(ScreenPos.z);
		World = (W2 * ZDepth + CAMERAPOS);
		World.w = 1;

		// tron
		float4 C = LOAD(tx0,TargetCoord);
		TargetCoord.x = TargetCoord.x + 0.5;
		float4 C1 = LOAD(tx0,TargetCoord);
		TargetCoord.y = TargetCoord.y + 0.5;
		float4 C2 = LOAD(tx0,TargetCoord );
		float4 R = clamp(length(C-C1) + length(C-C2),0,1) * 0.5 * vector6;

		// add spatial effect
		float3 POS = vector2.xyz;
		float3 DIR = normalize(vector3.xyz);
		float3 V = World.xyz - POS;
		float D = dot(V, DIR);
		float distStep = step(D, LENGTH);
		float A = length(cross(V, DIR));
		float axisStep = step(A, RADIUS);
		float f1 = distStep * axisStep;
		float4 R1 = f1 * ComputeWelcomeSpatial(R, POS, DIR, f1, World);

		/*POS = vector4.xyz;
		DIR = normalize(vector5.xyz);
		V = World.xyz - POS;
		D = dot(V, DIR);
		distStep = step(D, LENGTH);
		A = length(cross(V, DIR));
		axisStep = step(A, RADIUS);
		float f2 = distStep * axisStep;
		float4 R2 = f2 * ComputeWelcomeSpatial(R, POS, DIR, f2, World);*/

		R = f1 * R1;// + f2 * R2;

		RETURN(R);
	]], WelcomeSpatialFunc)
WELCOM_SHDER_GLOBAL = _EngineFuncs[292]([[
		float OoZDepth = LOAD(tx1,TargetCoord ).x;
		if (OoZDepth == 0) discard;

		float ZDepth = rcp(OoZDepth + 0.000000001);
	#define CAMERAPOS vector1
	#define SPHERECENTER vector2
	#define RADIUS abs(vector0.x)
	#define SIGN_RADIUS sign(vector0.x)
		float4 World = (WorldPos-CAMERAPOS);
		float4 W2 = World*rcp(ScreenPos.z);
		World = (W2 * ZDepth + CAMERAPOS) - SPHERECENTER;
		World.w = 0;
		ZDepth = length(World.rgb) + length(cos(World.rgb * 0.08)*2.5);
		float4 C = LOAD(tx0,TargetCoord);
		TargetCoord.x = TargetCoord.x + 0.5;
		float4 C1 = LOAD(tx0,TargetCoord);
		TargetCoord.y = TargetCoord.y + 0.5;
		float4 C2 = LOAD(tx0,TargetCoord );
		float4 R = clamp(length(C-C1) + length(C-C2),0,1) * 0.5 * float4(0.1,.5,1,1);

		// global blend real/tron
		float timer = vector3.x;
		R.a = timer;

		// dark wave
		//float useDark = step(0.75, timer);
		//float distFactor = 10000 * (1 - timer);
		float dist = vector3.y;
		float ZF = 1 - saturate((ZDepth - dist)/(ZDepth*0.25));
		ZF = ZF * 0.75 + 0.25;
		//R.rgb *= ZF;

		// first wave (alpha = tron/real)
		//float ZF = clamp((SIGN_RADIUS*(ZDepth - RADIUS)/(ZDepth*0.25) ),0,1);
		//R.a = ZF;
		//R += pow(sin(ZF*3.1415927),0.25) * float4(0.5,0.5,1,0)*120.0*R*0.25;

		// second wave (darkerning 1)
		//float radius2 = RADIUS * 15;
		//float v = pow(ZDepth-radius2, 1);
		//float ZF2 = 1.2 - clamp((SIGN_RADIUS*(v)/(ZDepth*0.25) ),0.5,1);
		//R.rgb *= ZF2;²

		// third wave (darkerning 2)
		//float radius3 = RADIUS * 25;
		//v = pow(ZDepth-radius3, 1);
		//ZF2 = 1 - clamp((SIGN_RADIUS*(v)/(ZDepth*0.25) ),0,1);
		//R.rgb *= ZF2;
		//R += pow(sin(ZF2*3.1415927),0.25) * float4(0.5,0.5,1,0)*120.0*R*0.25;

		RETURN(R);
	]])

function WELCOME_EFFECT(Viewport, Camera, ProjM, Stereo_X4, Center, Radius)
	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()

	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[178](ACCUMRENDER)
	_FFILocalFuncs[173](false, false)

	local QuadMat = Camera:Clone()
	QuadMat.T = QuadMat.T + QuadMat.K * -100

	_CScript.S0144022757359343881487210234985703984(ProjM, Camera, QuadMat)
	_FFILocalFuncs[176](Viewport)
	_CScript.S020514617049748632360762023498570398425146()
	_CScript.S0891183274272391766701500234985703984(0, NRENDER)
	_CScript.S0891183274272391766701500234985703984(1, ZRENDER)
	_CScript.S089301670716120038480552023498570398(0, Vector4(Radius))
	_CScript.S089301670716120038480552023498570398(2, Center)
	_CScript.S089301670716120038480552023498570398(1, Camera.T)
	_CScript.S089301670716120038480552023498570398(6, WelcomeColor or Vector4(0.01, 0.2, 0.5, 1))
	_CScript.S01181055763692645060762502349857(Vector4(-1000, -1000, 1000, 1000) * 50, WELCOM_SHDER)
end

function WELCOME_EFFECT_GLOBAL(Viewport, Camera, ProjM, Stereo_X4, Center, Radius)
	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()

	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[178](ACCUMRENDER)
	_FFILocalFuncs[173](false, false)

	local QuadMat = Camera:Clone()
	QuadMat.T = QuadMat.T + QuadMat.K * -100

	_CScript.S0144022757359343881487210234985703984(ProjM, Camera, QuadMat)
	_FFILocalFuncs[176](Viewport)
	_CScript.S020514617049748632360762023498570398425146()
	_CScript.S0891183274272391766701500234985703984(0, NRENDER)
	_CScript.S0891183274272391766701500234985703984(1, ZRENDER)
	_CScript.S089301670716120038480552023498570398(0, Vector4(Radius))
	_CScript.S089301670716120038480552023498570398(2, Center)
	_CScript.S089301670716120038480552023498570398(1, Camera.T)

	local timer = 1 - GlobalWelcomeTimer / GLOBAL_WELCOME_LIFETIME
	local dist = 50000 * (1 - math.pow(timer, 0.075))
	timer = math.pow(timer, 1.5)

	_CScript.S089301670716120038480552023498570398(3, Vector4(timer, dist, 0, 0))
	_CScript.S01181055763692645060762502349857(Vector4(-1000, -1000, 1000, 1000) * 50, WELCOM_SHDER_GLOBAL)
end

Shader_MB = _EngineFuncs[292]([[
		float4 R = FETCH_B(tx0,TexCoord);
		R.a = vector0.x;
		RETURN(R);
	]])
Shader_MBAFS = _EngineFuncs[292]([[
		float4 R = FETCH_B(tx0,TexCoord);
		R.a *= vector0.x;
		RETURN(R);
	]])
Shader_MB_OS4x4 = _EngineFuncs[292]([[
		float4 R = 0;
		for (int x = 0; x < 4 ; x++)
			for (int y = 0; y < 4 ; y++)
				R += FETCH_B(tx0,TexCoord+vector1.xy * float2(x,y));
		R *= 1.0/16.0;
		R.a = vector0.x;
		RETURN(R);
	]])
Shader_MBAFS_OS4x4 = _EngineFuncs[292]([[
		float4 R = 0;
		for (int x = 0; x < 4 ; x++)
			for (int y = 0; y < 4 ; y++)
				R += FETCH_B(tx0,TexCoord+vector1.xy * float2(x,y));
		R *= 1.0/16.0;
		R.a *= vector0.x;
		RETURN(R);
	]])

function COPY_VIEWPORT(Viewport, SRC, DST, ALPHA, SCALE_DST, SCALE_SRC, AlphaFROMSRC, Oversampling4x4)
	_FFILocalFuncs[178](DST)
	_FFILocalFuncs[173](false, false)
	_FFILocalFuncs[195]()
	_CScript.S0891183274272391766701500234985703984(0, SRC)
	_FFILocalFuncs[176]()

	if not AlphaFROMSRC and ALPHA == 1 then
		_CScript.S02071769971596940578820602349857039842514()
	else
		_CScript.S020514617049748632360762023498570398425146()
	end

	_CScript.S089301670716120038480552023498570398(0, Vector4(ALPHA))

	local Size = _CScript.S043300792042873622743434023498570(SRC)
	Size.x = 1 / Size.x
	Size.y = 1 / Size.y
	local InnerT = Vector4(Size.x * Viewport.x, Size.y * Viewport.y, Size.x * Viewport.z, Size.y * Viewport.w) * SCALE_SRC

	if Oversampling4x4 then
		_CScript.S089301670716120038480552023498570398(1, Vector4(Size.x, Size.y, 0, 0))
		_CScript.S0121056688927032543407770234985(Viewport * SCALE_DST, InnerT, AlphaFROMSRC and Shader_MBAFS_OS4x4 or Shader_MB_OS4x4)
	else
		_CScript.S0121056688927032543407770234985(Viewport * SCALE_DST, InnerT, AlphaFROMSRC and Shader_MBAFS or Shader_MB)
	end

	_FFILocalFuncs[178]()
end

function SIMPLE_MOTION_BLUR_EFFECT(Viewport, Stereo_X4, DynamicOO, PreviousDynamicoo, Factor)
	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	local PreviousENDER = RL_GetACCUMRENDER_Previous()

	COPY_VIEWPORT(Viewport, PreviousENDER, ACCUMRENDER, Factor, 1, 1 * PreviousDynamicoo / DynamicOO)
end

MATRIX_SMOOTH_SHDER_BASE = [[
		float4 C = 0;
		float2 oFFSet = LOAD(tx1,TargetCoord) ;
		float AFinal = clamp(length(oFFSet) * 0.2-0.5,0,1);
		
		oFFSet *= vector0.x;
	float2 oFFSetBase = oFFSet;
		C = LOAD(tx0,TargetCoord);
		C.a = 1;
		float2 TC = TargetCoord - oFFSet*0.5;
		oFFSet *= 1 /(6.0-1.0);
		C += ReadColor(TC,oFFSetBase);	TC += oFFSet;
		C += ReadColor(TC,oFFSetBase);	TC += oFFSet;
		C += ReadColor(TC,oFFSetBase);	TC += oFFSet;

		C += ReadColor(TC,oFFSetBase);  TC += oFFSet;
		C += ReadColor(TC,oFFSetBase);	TC += oFFSet;
		C *= rcp(C.a);
		//C.r *= 0;
		C.a = ALPHA_FINAL;
		RETURN(C);//*/
	]]
MATRIX_SMOOTH_SHDER_READCOLOR = [[
	#define ALPHA_FINAL AFinal

	float4 ReadColor(float2 TC,float2 oFFSetBase)
	{
		float4 Ret = 1;

		Ret.rgb = LOAD(tx0,TC.xy).rgb;

		float2 O2 = LOAD(tx1,TC.xy).xy;
		float Factor = 1-min(length(O2-oFFSetBase)*0.125*0.125*0.75 ,0.9999);
		Ret *= Factor ;

		return Ret;//*/
	}
	]]
MATRIX_SMOOTH_SHDER_READCOLOR_Nofilter = [[
	#define ALPHA_FINAL 1

	float4 ReadColor(float2 TC,float2 oFFSetBase)
	{
		float4 Ret = 1;
		Ret.rgb = LOAD(tx0,TC.xy).rgb;
		return Ret;
	}
	]]
MATRIX_SMOOTH_SHDER = _EngineFuncs[292](MATRIX_SMOOTH_SHDER_BASE, MATRIX_SMOOTH_SHDER_READCOLOR)
MATRIX_SMOOTH_SHDER_Nofilter = _EngineFuncs[292](MATRIX_SMOOTH_SHDER_BASE, MATRIX_SMOOTH_SHDER_READCOLOR_Nofilter)
MATRIX_SMOOTH_SHDER_COMPUTE_SPEEDS = _EngineFuncs[292]([[
		float2 TCUR = TargetCoord * vector0.w;
		float OoZDepth = LOAD(tx1,TCUR).x;
		int Stencil = LOAD(tx3u,TCUR).y;
		float ZDepth = rcp(OoZDepth + 0.000000001);
		float4 Speed = 0;
		uint cvf = LOAD(itx2, TCUR).x;
		Speed.xyz = UncompressVector(cvf);
	#define CAMERAPOS vector1
	#define CAMERA_K vector5
		float4 World = (WorldPos-CAMERAPOS);
		World = World*rcp(ScreenPos.z) * ZDepth+ CAMERAPOS;
		World += Speed ;
		World.w = 1;
		float4	World1 = mul(m0,World);
		World1 *= rcp(World1.w);
		World1.xy = (World1.xy + 0.5) * (vector3.zw-vector3.xy) + vector3.xy;
		float4 C = 0;
		C.xy = (World1.xy-float2(TargetCoord.x,TargetCoord.y));
		float Attenuator = clamp(dot(CAMERA_K.xyz,normalize(World.xyz-CAMERAPOS.xyz))*1.0,0,1);
		Attenuator *= Attenuator;
		Attenuator = sqrt(1-Attenuator)*1.414;
		C.xy *= 1+pow(Attenuator,2)*vector6.x;
		/*if ((Stencil & 1) == 0)  // Dynamic detection
		{
		#define ZSTART  100
		#define ZEND  110
			float ZSelect = clamp(((ZDepth-ZSTART) /(ZEND-ZSTART)),0.0,1);

			C.xy *= ZSelect;

			World1 = mul(m1,World);
			World1 *= rcp(World1.w);
			World1.xy = (World1.xy + 0.5) * (vector3.zw-vector3.xy) + vector3.xy;
			float2 ScndM = (World1.xy-float2(TargetCoord.x,TargetCoord.y));
			ScndM *= clamp((length(ScndM.xy)-5*vector6.z)*3,0,1);
			C.xy += (1-ZSelect)*ScndM*vector6.w*0.25;

			C.xy *= 0; // FUCK !!!!!
		}

		//C.xy *= 100;
		//*/
		RETURN(C);
	]], "\t\tTexture2D<uint> itx2: register (t2);\n\t" .. Vector3DConversion)
PREVIOUSSMOOPTHM = Matrix()
PREVIOUSSMOOPTHM_HEAD = Matrix()
PREVIOUSSMOOPTHM_HEAD_2nd = Matrix()
PREVIOUSSMOOPTHM2 = Matrix()
MotBluBuf_SCALE = 0.5
local MotBluBuf_SCALE_SYMB = math.floor(100 * MotBluBuf_SCALE)
local realscreenpercent = "W:%VR" .. tostring(MotBluBuf_SCALE_SYMB) .. " H:%VR" .. tostring(MotBluBuf_SCALE_SYMB) .. " "
SYMETRYBUFFER_C1 = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:4 Z:0 S:0 M:0 [MBB1 RENDER] VOID")
SYMETRYBUFFER_C2 = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:4 Z:0 S:0 M:0 [MBB2 RENDER] VOID")
SYMETRYBUFFER_SPeeDS = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:2 T:4 Z:0 S:1 M:0 [MBBS RENDER] VOID")

function MATRIX_SMOOTH_EFFECT(ViewportX, Camera, ProjM, Stereo_X4, DynamicOO, Blend, DeltaM, DeltaM2, SpeedAmp, Reduction, CenterViewAttenuation)
	Viewport = ViewportX:Clone()
	local Nofilter = false

	if SpeedAmp >= 2 then
		Nofilter = true
	end

	closeSpeedAmp = DeltaM2 and 1 or 0
	DeltaM2 = DeltaM2 or Matrix()
	CenterViewAttenuation = CenterViewAttenuation or 0
	Reduction = 1 * MotBluBuf_SCALE
	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	local PreviousENDER = SYMETRYBUFFER_C1
	local PreviousENDER2 = SYMETRYBUFFER_C2
	local VFRENDER = RL_GetVFRENDER()

	if Viewport.x == 0 then
		_FFILocalFuncs[178](PreviousENDER)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[178](PreviousENDER2)
		_FFILocalFuncs[200](true, true)
	end

	local DEST = ACCUMRENDER

	COPY_VIEWPORT(Viewport, ACCUMRENDER, PreviousENDER2, 1, Reduction, 1)

	Viewport = Viewport * Reduction
	DEST = PreviousENDER2
	local SOURCE = PreviousENDER

	if Stereo_X4 then
		Viewport.y = Viewport.y + Viewport.w * 0.5
	end

	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()

	_FFILocalFuncs[173](false, false)

	local QuadMat = Camera:Clone()
	QuadMat.T = QuadMat.T + QuadMat.K * -100
	local Radius = SpeedAmp

	_CScript.S0891183274272391766701500234985703984(1, ZRENDER)
	_CScript.S0891183274272391766701500234985703984(2, VFRENDER)
	_CScript.S0891183274272391766701500234985703984(3, _CScript.S088309003809970087851693023498570398425146325278481994(ACCUMRENDER))

	local ProjM2 = ProjM:Clone()
	ProjM2.I.x = ProjM2.I.x * 0.5
	ProjM2.K.x = ProjM2.K.x * 0.5
	ProjM2.J.y = -ProjM2.J.y * 0.5
	ProjM2.K.y = -ProjM2.K.y * 0.5
	local CamMat2 = Camera:Clone()
	CamMat2 = _FFILocalFuncs[157](DeltaM2, CamMat2)
	CamMat2.K = CamMat2.K * -1

	_CScript.S088718360999246473446838023498570398(1, _FFILocalFuncs[157](_FFILocalFuncs[159](CamMat2), ProjM2))

	CamMat2 = Camera:Clone()
	CamMat2 = _FFILocalFuncs[157](DeltaM, CamMat2)
	CamMat2.K = CamMat2.K * -1

	_CScript.S088718360999246473446838023498570398(0, _FFILocalFuncs[157](_FFILocalFuncs[159](CamMat2), ProjM2))
	_CScript.S089301670716120038480552023498570398(1, Camera.T)
	_CScript.S089301670716120038480552023498570398(2, Camera.T)
	_CScript.S089301670716120038480552023498570398(3, Viewport)
	_CScript.S089301670716120038480552023498570398(4, Viewport + Vector4(1, 1, -1, -1))
	_CScript.S089301670716120038480552023498570398(5, Camera.K * -1)
	_CScript.S089301670716120038480552023498570398(6, Vector4(CenterViewAttenuation, 0.075 / DynamicOO, DynamicOO, closeSpeedAmp))
	_CScript.S0144022757359343881487210234985703984(ProjM, Camera, QuadMat)
	_CScript.S02071769971596940578820602349857039842514()

	local FirstPass = true

	while Radius > 0.002 or DEST ~= PreviousENDER2 do
		DEST = SOURCE
		SOURCE = DEST

		_CScript.S089301670716120038480552023498570398(0, Vector4(Radius, 1, Reduction, 1 / Reduction))

		if FirstPass then
			FirstPass = false

			_FFILocalFuncs[178](SYMETRYBUFFER_SPeeDS)
			_CScript.S0891183274272391766701500234985703984(0, SOURCE)
			_FFILocalFuncs[176](Viewport)
			_CScript.S01181055763692645060762502349857(Vector4(-1000, -1000, 1000, 1000) * 50, MATRIX_SMOOTH_SHDER_COMPUTE_SPEEDS)
		end

		_FFILocalFuncs[178](DEST)
		_CScript.S0891183274272391766701500234985703984(0, SOURCE)
		_CScript.S0891183274272391766701500234985703984(1, SYMETRYBUFFER_SPeeDS)
		_FFILocalFuncs[176](Viewport)

		if Nofilter then
			_CScript.S01181055763692645060762502349857(Vector4(-1000, -1000, 1000, 1000) * 50, MATRIX_SMOOTH_SHDER_Nofilter)
		else
			_CScript.S01181055763692645060762502349857(Vector4(-1000, -1000, 1000, 1000) * 50, MATRIX_SMOOTH_SHDER)
		end

		Radius = Radius * 0.3333
	end

	if Stereo_X4 then
		_FFILocalFuncs[195]()
		_FFILocalFuncs[176]()

		local Size = _CScript.S043300792042873622743434023498570(SOURCE)
		Size.x = 1 / Size.x
		Size.y = 1 / Size.y
		local InnerT = Vector4(Size.x * Viewport.x, Size.y * Viewport.y, Size.x * Viewport.z, Size.y * Viewport.w)
		local InnerTDelta = (_FFILocalFuncs[205](InnerT) - _FFILocalFuncs[210](InnerT)) * 0.5
		local InnerTCenter = (_FFILocalFuncs[205](InnerT) + _FFILocalFuncs[210](InnerT)) * 0.5
		InnerTCenter.x = InnerTCenter.x - Stereo_X4.x * 0.125 * DynamicOO
		InnerTCenter.y = InnerTCenter.y + Stereo_X4.y * 0.25 * DynamicOO
		InnerTCenter = _FFILocalFuncs[210](InnerTCenter)
		Viewport.y = 0
		Viewport.w = Viewport.w * 0.5

		_CScript.S0121056688927032543407770234985(Viewport, InnerTCenter + _FFILocalFuncs[211](InnerTDelta, Vector4(-1 / Stereo_X4.z, -1 / Stereo_X4.w, 1 / Stereo_X4.z, 1 / Stereo_X4.w)), MyShaderCopy)

		Viewport.w = Viewport.w * 2
	end

	Viewport = Viewport * 1 / Reduction

	COPY_VIEWPORT(Viewport, PreviousENDER2, ACCUMRENDER, Blend, 1, Reduction, true)
end

PREVIOUSCAMTABLE = {}
COMPLEX_MB_MATRIX = Matrix()
EXTERNAL_AMPLIFICATOR = 1
local _2D_MODE = INPUT_IsNoVR()

function COMPLEX_MOTION_BLUR_EFFECT(Viewport, Viewport_Index, Camera, ProjM, Stereo_X4, DynamicOO, Blend, ModeFast)
	if Blend < 0.05 then
		return
	end

	SpeedAmplification = EXTERNAL_AMPLIFICATOR

	if _2D_MODE then
		Viewport_Index = 1
	end

	if Viewport_Index then
		PREVIOUSCAMTABLE[Viewport_Index] = PREVIOUSCAMTABLE[Viewport_Index] or Matrix()
		COMPLEX_MB_MATRIX_X = _FFILocalFuncs[157](Camera, _FFILocalFuncs[159](PREVIOUSCAMTABLE[Viewport_Index]))
		PREVIOUSCAMTABLE[Viewport_Index] = Camera:Clone()
	elseif Viewport.x == 0 or not SMOOTHMAT then
		SMOOTHMAT = _EngineFuncs[352](CAMERALUA, 0).HeadtoCameraMat

		if SMOOTHMAT == nil then
			return
		end

		local COMPLEX_MB_MATRIX1 = _FFILocalFuncs[157](SMOOTHMAT, _FFILocalFuncs[159](PREVIOUSSMOOPTHM_HEAD))
		COMPLEX_MB_MATRIX1.T = Vector4(0, 0, 0, 1)
		PREVIOUSSMOOPTHM_HEAD = SMOOTHMAT
		SMOOTHMAT = Camera:Clone()

		if SMOOTHMAT == nil then
			return
		end

		COMPLEX_MB_MATRIX_X = _FFILocalFuncs[157](_FFILocalFuncs[157](SMOOTHMAT, _FFILocalFuncs[159](PREVIOUSSMOOPTHM)), _FFILocalFuncs[159](COMPLEX_MB_MATRIX1))
		PREVIOUSSMOOPTHM = SMOOTHMAT
	end

	MATRIX_SMOOTH_EFFECT(Viewport, Camera, ProjM, Stereo_X4, DynamicOO, Blend, COMPLEX_MB_MATRIX_X, COMPLEX_MB_MATRIX, SpeedAmplification, Reduction, 0)
end

USER_MB_MATRIX = Matrix()

function USER_MOTION_BLUR_EFFECT(Viewport, Camera, ProjM, Stereo_X4, DynamicOO, Blend, UM, CVAmp)
	if Blend < 0.05 then
		return
	end

	SpeedAmplification = SpeedAmplification or 8
	UM.T.w = 0
	USER_MB_MATRIX = _FFILocalFuncs[157](_FFILocalFuncs[157](Camera, UM), _FFILocalFuncs[159](Camera))
	USER_MB_MATRIX.T = _FFILocalFuncs[159](Camera) * UM.T
	USER_MB_MATRIX.T.w = 1

	MATRIX_SMOOTH_EFFECT(Viewport, Camera, ProjM, Stereo_X4, DynamicOO, Blend, USER_MB_MATRIX, nil, SpeedAmplification, Reduction, CVAmp)
end

DEFFF = [[
	#define DEFFF 16
	float4 FetchDof(float2 Crd)
	{
		return FETCH_B(tx0,Crd);
	}
	]]
BLUR_SHDER_MAX = _EngineFuncs[292]([[
	discard;
		float4 C = 0;
		float2 TC = ((float2)TargetCoord)  * vector0.zw;
		float ZFactor = 0.0005/(FETCH_B(tx1,TC).x+0.00001);
		ZFactor = pow(clamp((ZFactor - 0.025) *0.5,0,1),1.0);
		float2 oFFSet = vector0.xy * vector0.zw * ZFactor;
		float4 C1 = FetchDof(TC + float2(oFFSet.x,oFFSet.y));
		float4 C2 = FetchDof(TC + float2(oFFSet.x,-oFFSet.y));
		float4 C3 = FetchDof(TC + float2(-oFFSet.x,oFFSet.y));
		float4 C4 = FetchDof(TC + float2(-oFFSet.x,-oFFSet.y));
		
		float4 Poargb = max(max(C1,C2),max(C3,C4));
		float Poa = min(1+max(max(Poargb.x,Poargb.y),Poargb.z)*100,16);
		C = pow(C1,Poa) + pow(C2,Poa) + pow(C3,Poa) + pow(C4,Poa);
		C *= 0.25;
		C = pow(C,1.0/Poa);
		C.a = clamp(ZFactor*10,0,1);
		RETURN(C);//*/
	]], DEFFF)
BLUR_SHDER_MAX_D = _EngineFuncs[292]([[
	discard;
		float4 C = 0;
		float2 TC = ((float2)TargetCoord)  * vector0.zw;
		float ZFactor = 0.0005/(FETCH_B(tx1,TC).x+0.00001);
		ZFactor =pow(clamp((ZFactor - 0.025) *0.5,0,1),1);
		float2 oFFSet = vector0.xy * vector0.zw * ZFactor * 1.414;
		float4 C1 = FetchDof(TC+ float2(oFFSet.x,0));
		float4 C2 = FetchDof(TC + float2(-oFFSet.x,0));
		float4 C3 = FetchDof(TC + float2(0,oFFSet.y));
		float4 C4 = FetchDof(TC + float2(0,-oFFSet.y));
		
		float4 Poargb = max(max(C1,C2),max(C3,C4));
		float Poa = min(1+max(max(Poargb.x,Poargb.y),Poargb.z)*100,16);
		C = pow(C1,Poa) + pow(C2,Poa) + pow(C3,Poa) + pow(C4,Poa);
		C *= 0.25;
		C = pow(C,1.0/Poa);
		C.a = clamp(ZFactor*10,0,1);
		RETURN(C);//*/
	]], DEFFF)
BLUR_SHDER_SetRadius = _EngineFuncs[292]([[
		float2 TC = ((float2)TargetCoord)  * vector0.zw;
		float ZFactor = 0.0005/(FETCH_B(tx1,TC).x+0.00001);
		ZFactor = clamp((ZFactor - 0.025) *20,0,1);
		float4 C = ZFactor;
		RETURN(C);//*/
	]])
ZTOOFFSET = [[
#define minikme ZCLEAR
		float Z_To_Offset(float Z, float ZCLEAR)
		{
		//return 1.0;
			Z -= minikme;
			float RealZ;
			if (Z > 0)
			{
			//return 1.0;
				RealZ = 0.5*min(Z *50.0,16);
			} else
			{
			//return 0.0;
				RealZ = min(-Z *50.0,16);
			}
			return pow(RealZ/4.0,2)*4.0;
		}
]]
BLUR_SHDER = _EngineFuncs[292]([[
		//discard;
//		RETURN(float4(0,0,1,0));
//		float ZCLEAR = max(LOAD(tx1,float2(vector1.z*2.0,vector1.w*2.0)).x,0.000001);
		float ZCLEAR = max(LOAD(tx2,float2(1,1)).x,0.000001);
		//float ZCLEAR = 1.0/10;
		float2 TC = ((float2)TargetCoord)  * vector0.zw;
		float2 Ratio = float2(1,1) * vector0.zw;
		float2 oFFSet = vector0.xy * 2;
	
		float Z0 = FETCH_P(tx1,(TC)).x;
		
		float Z1 = FETCH_P(tx1,(TC + Ratio*oFFSet)).x;
		oFFSet.xy = float2(oFFSet.y,-oFFSet.x);
		float Z2 = FETCH_P(tx1,(TC + Ratio*oFFSet)).x;
		oFFSet.xy = float2(oFFSet.y,-oFFSet.x);
		float Z3 = FETCH_P(tx1,(TC + Ratio*oFFSet)).x;
		oFFSet.xy = float2(oFFSet.y,-oFFSet.x);
		float Z4 = FETCH_P(tx1,(TC + Ratio*oFFSet)).x;
		
		 oFFSet = vector0.xy *0.5;//* Z_To_Offset(Z0,ZCLEAR);
		 float AFINAL = clamp((Z_To_Offset(Z0,ZCLEAR)+Z_To_Offset(Z1,ZCLEAR)+Z_To_Offset(Z2,ZCLEAR)+Z_To_Offset(Z3,ZCLEAR)+Z_To_Offset(Z4,ZCLEAR))*4.0,0.01,1);
#define POWA 10.0
#define ZTO(a) Z_To_Offset(a,ZCLEAR)
		float4 C1 = pow(FETCH_B(tx0,(TC + Ratio*oFFSet*(ZTO(Z1)))),POWA);
		oFFSet.xy = float2(oFFSet.y,-oFFSet.x);
		float4 C2 = pow(FETCH_B(tx0,(TC + Ratio*oFFSet*(ZTO(Z2)))),POWA);
		oFFSet.xy = float2(oFFSet.y,-oFFSet.x);
		float4 C3 = pow(FETCH_B(tx0,(TC + Ratio*oFFSet*(ZTO(Z3)))),POWA);
		oFFSet.xy = float2(oFFSet.y,-oFFSet.x);
		float4 C4 = pow(FETCH_B(tx0,(TC + Ratio*oFFSet*(ZTO(Z4)))),POWA);
		float4 C = 0;
		C1.xyz *= C1.a;
		C2.xyz *= C2.a;
		C3.xyz *= C3.a;
		C4.xyz *= C4.a;
		C = C1 + C2 + C3 + C4;
		C *= 1.0/C.a;
		C.rgb = pow(C.rgb,1.0/POWA)*1;
		//AFINAL = 1;
		C.a = AFINAL;//clamp(ZFactor*10,0,1);
		RETURN(C);//*/
	]], ZTOOFFSET)
FOCUS_BUFFER = _CScript.S04260337395015127791801002349857("W:4 H:4 B:1 T:3 Z:0 S:0 M:0 [FOCUSBUFF 1] VOID")
FOCUS_SHDER = _EngineFuncs[292]([[
		float4 ZCLEAR = max(LOAD(tx1,float2(vector1.z*2.0,vector1.w*2.0)).x,0.000001);
		//ZCLEAR.xyz = 1/ZWanted;//SEB!!!
		ZCLEAR.a = 0.2;
		RETURN(ZCLEAR);//*/
	]])
local XFactor = 0.5
local YFactor = 0.5
local DOFFactor = 1
local DOFDepthLocked = false

function DOF_BLUR(ViewportX, Stereo_X4, DynamicOO, Focale, DOF_BLUR_Factor)
	DOF_BLUR_Factor = DOF_BLUR_Factor * DOFFactor
	Viewport = ViewportX:Clone()
	local OverRedution = 1
	Reduction = OverRedution * MotBluBuf_SCALE
	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	local PreviousENDER = SYMETRYBUFFER_C1
	local PreviousENDER2 = SYMETRYBUFFER_C2

	_CScript.S0167054426215364986506080234985703984251("DOF_EFFECTS")

	if Viewport.x == 0 then
		_FFILocalFuncs[178](PreviousENDER)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[178](PreviousENDER2)
		_FFILocalFuncs[200](true, true)
	end

	local DEST = ACCUMRENDER

	COPY_VIEWPORT(Viewport, ACCUMRENDER, PreviousENDER2, 1, Reduction, 1, true, true)

	Viewport = Viewport * Reduction
	DEST = PreviousENDER2
	local SOURCE = PreviousENDER

	if Stereo_X4 then
		Viewport.y = Viewport.y + Viewport.w * 0.5
	end

	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()

	_FFILocalFuncs[173](false, false)
	_CScript.S0144022757359343881487210234985703984(Matrix(), Matrix(), Matrix())
	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[195]()

	Alphapourrave = Alphapourrave or 0
	Radius = DOF_BLUR_Factor * 50 * DynamicOO * OverRedution * 1 / (Focale.z - Focale.x)

	if Stereo_X4 then
		Radius = Radius * 0.5
	end

	Alphapourrave = Alphapourrave + 0.08
	local Raison = 0.75
	Radius = Radius * (1 - Raison) / (1 + Raison)
	local TargetS = _CScript.S043300792042873622743434023498570(SOURCE)
	local Ratio = (Viewport.w - Viewport.y) / (Viewport.z - Viewport.x)

	if Stereo_X4 then
		Radius = Radius * 0.25
	end

	_CScript.S089301670716120038480552023498570398(1, Vector4(Ratio, 0, (Viewport.x + Viewport.z) * 0.5, (Viewport.y + Viewport.w) * 0.5))

	local FirstPass = true
	local Odd = false
	coossss = coossss and coossss + 0.01 or 0

	while Radius > 0.03125 or DEST ~= PreviousENDER2 do
		DEST = SOURCE
		SOURCE = DEST
		local RLocalY = Radius * TargetS.y / TargetS.x
		local RadiusFF = Radius

		if Odd then
			_CScript.S089301670716120038480552023498570398(0, Vector4(RadiusFF, 0, 1 / TargetS.x, 1 / TargetS.y))
		else
			local FFFF = 0.5

			_CScript.S089301670716120038480552023498570398(0, Vector4(RadiusFF * FFFF, RadiusFF * FFFF, 1 / TargetS.x, 1 / TargetS.y))
		end

		Odd = not Odd

		if FirstPass then
			FirstPass = false

			if _CScript.S0328020060307448756251610234985703984251() ~= 0 then
				XFactor = _CScript.S0329111034408937069552850234985703().x / _CScript.S01100492263521379739287002349857039842().x
				YFactor = _CScript.S0329111034408937069552850234985703().y / _CScript.S01100492263521379739287002349857039842().y
				DOFDepthLocked = false

				if _CScript.S0328020060307448756251610234985703984251() == 2 then
					DOFDepthLocked = true
				end
			end

			if _CScript.S034507634638457621487768023498570() > 0 then
				DOFFactor = DOFFactor * 1.1
			end

			if _CScript.S034507634638457621487768023498570() < 0 then
				DOFFactor = DOFFactor / 1.1
			end

			if not DOFDepthLocked then
				_FFILocalFuncs[178](FOCUS_BUFFER)
				_FFILocalFuncs[195]()
				_CScript.S0891183274272391766701500234985703984(1, ZRENDER)
				_CScript.S089301670716120038480552023498570398(1, Vector4(Ratio, 0, (Viewport.x + Viewport.z) * XFactor * 0.5 / MotBluBuf_SCALE, (Viewport.y + Viewport.w) * YFactor * 0.5 / MotBluBuf_SCALE))
				_CScript.S020514617049748632360762023498570398425146()
				_CScript.S01181055763692645060762502349857(Vector4(0, 0, 4, 4), FOCUS_SHDER)
				_CScript.S02071769971596940578820602349857039842514()
				_CScript.S089301670716120038480552023498570398(1, Vector4(Ratio, 0, (Viewport.x + Viewport.z) * 0.5, (Viewport.y + Viewport.w) * 0.5))
			end
		end

		_FFILocalFuncs[178](DEST)
		_FFILocalFuncs[195]()
		_CScript.S0891183274272391766701500234985703984(0, SOURCE)
		_CScript.S0891183274272391766701500234985703984(1, ZRENDER)
		_CScript.S0891183274272391766701500234985703984(2, FOCUS_BUFFER)
		_CScript.S01181055763692645060762502349857(Viewport, BLUR_SHDER)

		BLUR_SHDER_MAX = BLUR_SHDER_MAX_D
		BLUR_SHDER_MAX_D = BLUR_SHDER_MAX
		Radius = Radius * Raison
	end

	if Stereo_X4 then
		_FFILocalFuncs[195]()
		_FFILocalFuncs[176]()

		local Size = _CScript.S043300792042873622743434023498570(SOURCE)
		Size.x = 1 / Size.x
		Size.y = 1 / Size.y
		local InnerT = Vector4(Size.x * Viewport.x, Size.y * Viewport.y, Size.x * Viewport.z, Size.y * Viewport.w)
		local InnerTDelta = (_FFILocalFuncs[205](InnerT) - _FFILocalFuncs[210](InnerT)) * 0.5
		local InnerTCenter = (_FFILocalFuncs[205](InnerT) + _FFILocalFuncs[210](InnerT)) * 0.5
		InnerTCenter.x = InnerTCenter.x - Stereo_X4.x * 0.125 * DynamicOO * OverRedution
		InnerTCenter.y = InnerTCenter.y + Stereo_X4.y * 0.25 * DynamicOO * OverRedution
		InnerTCenter = _FFILocalFuncs[210](InnerTCenter)
		Viewport.y = 0
		Viewport.w = Viewport.w * 0.5

		_CScript.S0121056688927032543407770234985(Viewport, InnerTCenter + _FFILocalFuncs[211](InnerTDelta, Vector4(-1 / Stereo_X4.z, -1 / Stereo_X4.w, 1 / Stereo_X4.z, 1 / Stereo_X4.w)), MyShaderCopy)

		Viewport.w = Viewport.w * 2
	end

	Viewport = Viewport * 1 / Reduction

	COPY_VIEWPORT(Viewport, PreviousENDER2, ACCUMRENDER, 1, 1, Reduction, true)
	_CScript.S00811662285112949213103702349857039842()
end

function DOF_BLUR_BAG(VIEWPORTBAG, DOF_BLUR_FACTOR)
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsProbeLight and not IsSecondaryRendering and not IsFullyInterpolated then
			if V_BB then
				_CScript.S017211659872073315674658023498570398425146(Stereo_X4)
				_CScript.S015908562463960088166909023498570398425146(V_BB, V_BB)
			end

			_CScript.S017211659872073315674658023498570398425146(false)
			DOF_BLUR(VwprtInPixels, V_BB, DynamicOsampling, Focale, DOF_BLUR_FACTOR)
			_CScript.S017211659872073315674658023498570398425146(false)
		end
	end
end

GLOBAL_WELCOME_LIFETIME = 1500
GlobalWelcomeTimer = 0
Dist = 10
DistMin = 10
DistMax = 300000
DurationFactor = 1
CallbackWelcome = nil
CallbackWelcomeArg = nil
CallbackLUAWelcome = nil
WELCOME_EFFECT_DIST_MAX = 300000
REVERSE_WELCOME_EFFECT_DIST_MAX = 5000
APPEAR_SPEED = 0.005
DISAPPEAR_SPEED = 0.003

function WelcomeCallback()
	if CallbackWelcome and CallbackLUAWelcome then
		_EngineFuncs[349]("##CF20[POST_EFFECT] CALLING WELCOME CALLBACK = ", CallbackLUAWelcome, " // ", CallbackWelcome, "##C999")
		_EngineFuncs[356](CallbackLUAWelcome, CallbackWelcome, CallbackWelcomeArg)

		CallbackWelcome = nil
		CallbackWelcomeArg = nil
		CallbackLUAWelcome = nil
	end
end

TEMPORAL_WELCOME_STANDARD = 0
TEMPORAL_WELCOME_REVERSE = 1
TEMPORAL_WELCOME_GLOBAL = 2
TemporalWelcomeType = TEMPORAL_WELCOME_STANDARD
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function POST_EFFECT_RESET(Params)
	local isLocalPlayerRegistred = _EngineFuncs[357](MAN_PLAYER_INFO, "IsPlayerValid", PID_GetRealLocalPlayerID())

	if not isLocalPlayerRegistred or _CScript.S06701413753424859944311602349857039() then
		TeamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", 6)
	else
		TeamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", PID_GetRealLocalPlayerID())
	end

	if TeamMedia == nil then
		TeamMedia = {
			WelcomeScan = Params.Color or Vector4(0.5, 0.5, 0.5, 1)
		}

		if Params.Color == nil then
			_EngineFuncs[346]("Team == nil, this should not happen (using grey color for welcome FX) = ", TeamMedia)
		end
	end

	Params = Params or {}

	if Params == true or Params == false then
		Params = {}
	end

	WelcomeCallback()

	CallbackWelcome = Params.CallbackFunc or nil
	CallbackWelcomeArg = Params.CallbackWelcomeArg or nil
	CallbackLUAWelcome = Params.CallbackLUA or nil
	TemporalWelcomeType = Params.Type or TEMPORAL_WELCOME_STANDARD
	DurationFactor = Params.DurationFactor or 1
	WelcomeColor = TeamMedia.WelcomeScan

	if TemporalWelcomeType == TEMPORAL_WELCOME_REVERSE then
		DistMax = Params.DistMax or REVERSE_WELCOME_EFFECT_DIST_MAX
		Dist = DistMax - 0.01
		DistMin = 0.001

		_CScript.S089911207579056319704596023498570(SndID, "Play_Gpe_Teleporter_MapTransition_Out")
	elseif TemporalWelcomeType == TEMPORAL_WELCOME_GLOBAL then
		GlobalWelcomeTimer = GLOBAL_WELCOME_LIFETIME
	elseif TemporalWelcomeType == TEMPORAL_WELCOME_STANDARD then
		DistMax = Params.DistMax or WELCOME_EFFECT_DIST_MAX
		DistMin = 0.001
		Dist = 10

		StartNewWelcomeFX()
	end
end

UniversalBlurFP = _EngineFuncs[292]("\t\tRETURN(float4(0,((float)TargetCoord.x * 0.001*vector0.z)*1,0,0)*TargetCoord.x*vector0.z*0.001);\n\t")
UniversalBlurOFFSt = _EngineFuncs[292]([[
		float4 Ret = 0;
		float2 oFFSet = LOAD(tx1,TargetCoord)*40*vector0.w ;
		Ret.a = clamp(length(oFFSet)*4-0.25,0,1);
		float2 TC = TargetCoord;
		TC *= vector0.xy;
		oFFSet *=vector0.xy;
		
		for (int i =0;i<8;i++)
		{
			TC.xy+=oFFSet.xy/8.0;
			Ret.xyz += FETCHCLAMP_B(tx0,TC.xy)/8.0;
		}
		//Ret.xy = (oFFSet*10+0.5);
		RETURN(Ret);
	]])

function UNIVERSAL_BLUR(ViewportX, Camera, ProjM, Stereo_X4, DynamicOO, CenterViewAttenuation)
	local Viewport = ViewportX:Clone()
	Reduction = 1 * MotBluBuf_SCALE
	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	local PreviousENDER = SYMETRYBUFFER_C1
	local PreviousENDER2 = SYMETRYBUFFER_C2

	if Viewport.x == 0 then
		_FFILocalFuncs[178](PreviousENDER)
		_FFILocalFuncs[200](true, true)
		_FFILocalFuncs[178](PreviousENDER2)
		_FFILocalFuncs[200](true, true)
	end

	local DEST = ACCUMRENDER

	COPY_VIEWPORT(Viewport, ACCUMRENDER, PreviousENDER2, 1, Reduction, 1)

	Viewport = Viewport * Reduction
	DEST = PreviousENDER2
	local SOURCE = PreviousENDER

	if Stereo_X4 then
		Viewport.y = Viewport.y + Viewport.w * 0.5
	end

	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()

	_FFILocalFuncs[173](false, false)

	local QuadMat = Camera:Clone()
	QuadMat.T = QuadMat.T + QuadMat.K * -100

	_CScript.S0891183274272391766701500234985703984(1, ZRENDER)
	_CScript.S0144022757359343881487210234985703984(ProjM, Camera, QuadMat)
	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[178](SYMETRYBUFFER_SPeeDS)
	_FFILocalFuncs[176](Viewport)

	local Size = _CScript.S043300792042873622743434023498570(SOURCE)
	Size.x = 1 / Size.x
	Size.y = 1 / Size.y

	_CScript.S089301670716120038480552023498570398(0, Vector4(Size.x, Size.y, 1 / DynamicOO, DynamicOO))
	_CScript.S01181055763692645060762502349857(Vector4(-1000, -1000, 1000, 1000) * 50, UniversalBlurFP)

	DEST = SOURCE
	SOURCE = DEST

	_FFILocalFuncs[178](DEST)
	_CScript.S0891183274272391766701500234985703984(0, SOURCE)
	_CScript.S0891183274272391766701500234985703984(1, SYMETRYBUFFER_SPeeDS)
	_CScript.S089301670716120038480552023498570398(0, Vector4(Size.x, Size.y, 1 / DynamicOO, DynamicOO))
	_FFILocalFuncs[176](Viewport)
	_CScript.S01181055763692645060762502349857(Vector4(-1000, -1000, 1000, 1000) * 50, UniversalBlurOFFSt)

	if Stereo_X4 then
		DEST = SOURCE
		SOURCE = DEST

		_FFILocalFuncs[178](DEST)
		_CScript.S0891183274272391766701500234985703984(0, SOURCE)
		_FFILocalFuncs[195]()
		_FFILocalFuncs[176]()
		_CScript.S01181055763692645060762502349857(Viewport, MyShaderCopyTexCoord)

		local InnerT = Vector4(Size.x * Viewport.x, Size.y * Viewport.y, Size.x * Viewport.z, Size.y * Viewport.w)
		local InnerTDelta = (_FFILocalFuncs[205](InnerT) - _FFILocalFuncs[210](InnerT)) * 0.5
		local InnerTCenter = (_FFILocalFuncs[205](InnerT) + _FFILocalFuncs[210](InnerT)) * 0.5
		InnerTCenter.x = InnerTCenter.x - Stereo_X4.x * 0.125 * DynamicOO
		InnerTCenter.y = InnerTCenter.y + Stereo_X4.y * 0.25 * DynamicOO
		InnerTCenter = _FFILocalFuncs[210](InnerTCenter)
		Viewport.y = 0
		Viewport.w = Viewport.w * 0.5

		_CScript.S0121056688927032543407770234985(Viewport, InnerTCenter + _FFILocalFuncs[211](InnerTDelta, Vector4(-1 / Stereo_X4.z, -1 / Stereo_X4.w, 1 / Stereo_X4.z, 1 / Stereo_X4.w)), MyShaderCopy)

		Viewport.w = Viewport.w * 2
	end

	Viewport = Viewport * 1 / Reduction

	COPY_VIEWPORT(Viewport, DEST, ACCUMRENDER, 1, 1, Reduction, true)
end

GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
NewWelcomeFX_StartTime = 0
NewWelcomeFX_DistanceMax = 300000
NewWelcomeFX_ShaderStep1 = _EngineFuncs[292]([[
	#define CAMERAPOS vector1
	#define SPHERECENTER vector2
	#define RADIUS abs(vector0.x)
	#define SIGN_RADIUS sign(vector0.x)
	#define TIME_FACTOR vector3.x

		float OoZDepth = LOAD(tx1,TargetCoord ).x;
		if (OoZDepth == 0) discard;

		float ZDepth = rcp(OoZDepth + 0.000000001);
		float4 World = (WorldPos-CAMERAPOS);
		float4 W2 = World*rcp(ScreenPos.z);
		World = (W2 * ZDepth + CAMERAPOS) - SPHERECENTER;
		World.w = 0;
		ZDepth = length(World.rgb) + length(cos(World.rgb * 0.08)*2.5);
		float4 C = LOAD(tx0,TargetCoord);
		TargetCoord.x = TargetCoord.x + 1.0;
		float4 C1 = LOAD(tx0,TargetCoord);
		TargetCoord.y = TargetCoord.y + 1.0;
		float4 C2 = LOAD(tx0,TargetCoord );
		float4 R = saturate(length(C-C1) + length(C-C2)) * 0.5 * vector6;

		// from dark to wire
		R.rgb *= TIME_FACTOR;
		R.rgb *= 0.5;
		R.a = 1;

		// float3 cam2worldDir = normalize(World.rgb - CAMERAPOS.rgb);
		// float d = dot(cam2worldDir, C.rgb);
		// //d = pow(saturate(d + 1), 2);
		// R.rgb = saturate(d);
		// R.rgb = C.rgb;

		//R.rgba = min(R.rgba, float4(0.01, 0.01, 0.01, 0.9));

		RETURN(R);
	]])
NewWelcomeFX_ShaderStep2 = _EngineFuncs[292]([[
	#define CAMERAPOS vector1
	#define SPHERECENTER vector2
	#define RADIUS abs(vector0.x)
	#define SIGN_RADIUS sign(vector0.x)
	#define NEAR_ALPHA vector3.x
	#define FACTOR vector0.y

		float OoZDepth = LOAD(tx1,TargetCoord ).x;
		if (OoZDepth == 0) discard;

		float ZDepth = rcp(OoZDepth + 0.000000001);
		float4 World = (WorldPos-CAMERAPOS);
		float4 W2 = World*rcp(ScreenPos.z);
		World = (W2 * ZDepth + CAMERAPOS) - SPHERECENTER;
		World.w = 0;
		ZDepth = length(World.rgb) + length(cos(World.rgb * 0.08)*2.5);
		float4 C = LOAD(tx0,TargetCoord);
		TargetCoord.x = TargetCoord.x + 1.0;
		float4 C1 = LOAD(tx0,TargetCoord);
		TargetCoord.y = TargetCoord.y + 1.0;
		float4 C2 = LOAD(tx0,TargetCoord );
		float4 R = saturate(length(C-C1) + length(C-C2)) * 0.5 * vector6;

		// first wave (alpha = tron/real)
		float ZF = saturate((SIGN_RADIUS*(ZDepth - FACTOR)/(ZDepth * 0.25)));
		float4 factor = pow(sin(ZF*3.1415927),0.25) * float4(vector6.rgb,0)*150.0*0.25;
		R.rgb += factor*R.rgb;
		R.a = clamp(ZF,0,30/(RADIUS*0.02));
		R.rgb *= 0.5;
		//R.rgb = min(R.rgb, float3(0.1, 0.1, 0.1));

	//R.r = min(R.r, 0.1);

		float dist = length(World - CAMERAPOS);
		float nearFactor = NEAR_ALPHA;
	//	R.a = clamp(R.a + nearFactor, 0, length(R.rgb));
	R.a = NEAR_ALPHA;
		RETURN(R);
	]])

dofile(".\\LUA\\Curve2D.LUA")

function RenderNewWelcomeFX(Viewport, Camera, ProjM, Center)
	local shader = NewWelcomeFX_ShaderStep1
	local timer = _CScript.S09231836102136961342571202349857039() - NewWelcomeFX_StartTime
	local step1Lifetime = 500 * DurationFactor
	local step2Lifetime = 3000 * DurationFactor

	if timer < step1Lifetime then
		local normalizedTimer = timer / step1Lifetime
		local fadeFactor = 1 - math.pow(normalizedTimer, 3)
		shader = NewWelcomeFX_ShaderStep1
		timeFactor = math.pow(normalizedTimer, 2)

		_CScript.S089301670716120038480552023498570398(3, Vector4(timeFactor))
	elseif step1Lifetime <= timer and timer < step1Lifetime + step2Lifetime then
		local normalizedTimer = (timer - step1Lifetime) / step2Lifetime
		shader = NewWelcomeFX_ShaderStep2
		local distFactor = Curve2D_Clamped(normalizedTimer, {
			{
				0,
				1
			},
			{
				0,
				1
			},
			{
				0,
				0,
				0.001
			},
			{
				0.576,
				0.017,
				0.084
			},
			{
				0.757,
				0.229,
				2.192
			},
			{
				1,
				1,
				3.996
			}
		}) * NewWelcomeFX_DistanceMax
		local distFactor2 = math.pow(normalizedTimer, 2) * 10000 + 200

		_CScript.S089301670716120038480552023498570398(0, Vector4(distFactor, distFactor2))

		local alpha = math.min(math.max(0, 1 - math.pow(normalizedTimer, 1)), 1)

		_CScript.S089301670716120038480552023498570398(3, Vector4(alpha))
	else
		WelcomeCallback()

		return
	end

	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()

	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[178](ACCUMRENDER)
	_FFILocalFuncs[173](false, false)

	local QuadMat = Camera:Clone()
	QuadMat.T = QuadMat.T + QuadMat.K * -100

	_CScript.S0144022757359343881487210234985703984(ProjM, Camera, QuadMat)
	_FFILocalFuncs[176](Viewport)
	_CScript.S020514617049748632360762023498570398425146()
	_CScript.S0891183274272391766701500234985703984(0, NRENDER)
	_CScript.S0891183274272391766701500234985703984(1, ZRENDER)
	_CScript.S089301670716120038480552023498570398(2, Center)
	_CScript.S089301670716120038480552023498570398(1, Camera.T)
	_CScript.S089301670716120038480552023498570398(6, WelcomeColor or Vector4(0.01, 0.2, 0.5, 1))
	_CScript.S01181055763692645060762502349857(Vector4(-1000, -1000, 1000, 1000) * 50, shader)
end

SndID = _CScript.S089407029592557573503077023498570398("PostEffectSND")

function StartNewWelcomeFX(DistMax)
	NewWelcomeFX_DistanceMax = DistMax or 200000
	NewWelcomeFX_StartTime = _CScript.S09231836102136961342571202349857039()

	_CScript.S089911207579056319704596023498570(SndID, "Play_Gpe_Teleporter_MapTransition_In")
	_EngineFuncs[356](MAN_FADE, "SetFadeToBlack", 1, "WelcomeFX")
	_EngineFuncs[356](MAN_FADE, "FadeTo", 0, 1000, "WelcomeFX", "OnFadeEnd", _CScript.S03770792633994897650922102349857039842514())
end

function OnFadeEnd()
	_EngineFuncs[356](MAN_FADE, "StopFade", "WelcomeFX")
end

local SCANs = {}
local SCAN_IDX = 0
local SCAN_COUNT = 2
local SCAN_BURST_COUNT = 1
local SCAN_BURST_DELTA_RADIUS = 100
local SCAN_REVERSE_FBXs = {}

function PreloadSCANs()
	SCAN_SPHERE_TEXTURE = _CScript.S04260337395015127791801002349857("./DATA/Assets/TextureBank/Kits_FX/Kits_Hexa/Hexa_FX_BaseColor.png")

	for i = 1, SCAN_COUNT do
		for j = 1, SCAN_BURST_COUNT do
			local fbx = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/FX/TwoSidedSphereFX.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "_" .. i .. "_" .. j .. "].UNIC")
			SCAN_REVERSE_FBXs[(i - 1) * SCAN_BURST_COUNT + j] = fbx
		end
	end
end

PreloadSCANs()

function StartSCAN(Position, CurveMedia, CurveName, Lifetime, Radius, IsMaster, Color, HalfFOV, Direction)
	SCAN_IDX = SCAN_IDX + 1

	if SCAN_COUNT < SCAN_IDX then
		SCAN_IDX = 1
	end

	local curveIDX = _CScript.S0051030082172959935313410234985703(CurveMedia, CurveName)
	local scale = _FFILocalFuncs[18](CurveMedia, curveIDX)
	HalfFOV = HalfFOV or 0.5
	Direction = Direction or Vector4(1, 0, 0, 0)
	local mat = _FFILocalFuncs[151](Position) * 10
	local scan = {
		LastRadius = 0,
		Lifetime = Lifetime,
		LifetimeMax = Lifetime,
		RadiusMax = Radius,
		Position = Position,
		TMF = TONEMAP_GetSoftStat() * 350,
		CurveMedia = CurveMedia,
		CurveIDX = curveIDX,
		MatInit = mat:Clone(),
		IsMaster = IsMaster,
		Color = Color or Vector4(0.1, 1, 0.8, 1),
		HalfFOV = HalfFOV,
		Direction = Direction
	}
	SCANs[SCAN_IDX] = scan
	local sphereStartIndex = (SCAN_IDX - 1) * SCAN_BURST_COUNT + 1
	local sphereLastIndex = SCAN_IDX * SCAN_BURST_COUNT

	for i = sphereStartIndex, sphereLastIndex do
		local reverseFbx = SCAN_REVERSE_FBXs[i]
		local idx = _EngineFuncs[272](reverseFbx, "Sphere")

		_CScript.S08550122798525662615856702349857039842514(reverseFbx, idx, mat)
	end
end

local SCANShader = _EngineFuncs[292]([[
	#define CAMERAPOS vector1
	#define CENTER float4(vector2.xyz, 1)
	#define TIME_MS vector0.x
	#define TIME_NORMALIZED vector0.y
	#define RADIUS vector0.z
	#define RADIUS_MAX vector0.w
	#define TMF vector3.x
	#define SCAN_COLOR vector4
	#define RADIUS_DERIVATIVE vector3.y
	#define FADE vector3.z
	#define HALF_FOV vector5.w
	#define INV_RADIUS vector6.w

		// get world pos of current quad pixel
		float OoZDepth = -LOAD(tx1, TargetCoord).x + 0.000000001;
		float4 camera_t = CAMERAPOS;
		float4 world = (WorldPos - camera_t);
		float ZDepth = rcp(OoZDepth);
		float4 W2 = world * -rcp(ScreenPos.z);
		world = (camera_t + W2 * ZDepth);
		world.w = 1;

		// laplacien on normal buffer
		float delta = 0.5;
		float4 C = LOAD(tx0, TargetCoord);
		TargetCoord.x = TargetCoord.x + delta;
		float4 C1 = LOAD(tx0, TargetCoord);
		TargetCoord.y = TargetCoord.y + delta;
		float4 C2 = LOAD(tx0, TargetCoord );
		float4 laplacien = ((C1 - C) + (C2 - C)) / delta;
		float L = length(laplacien);

		// scan area
		float dist = length(CENTER - world.xyz);
		float behindScanFrontier = step(0, (RADIUS - dist));
		
		float margin = abs(RADIUS - dist);
		float scanThickness = 5000 * RADIUS_DERIVATIVE;
		float N = 1 - saturate(margin / scanThickness);
		float frontier1 = smoothstep(0, 1, N) * 0.25 * behindScanFrontier;
		scanThickness = 100 * RADIUS_DERIVATIVE;
		N = 1 - saturate(margin / scanThickness);
		float frontier2 = smoothstep(0, 1, N) * 1;

		float4 scan1 = /*float4(0.1, 1, 0.8, 1)*/ SCAN_COLOR * L * 0.25 * frontier1;
		float4 scan2 = /*float4(0.1, 1, 0.8, 1)*/ SCAN_COLOR * L * 0.25 * frontier2;
		float4 scan = scan1 + scan2;
		float scanFactor = 3 * frontier1 + 2 * frontier2;

		float globalFade = pow(saturate(1 - TIME_NORMALIZED), 0.8);

		float4 R = float4(scan.xyz, scanFactor * globalFade) * FADE;
		float3 P = world.xyz;
		float3 C0 = vector6.xyz;
		float3 O = vector2.xyz;
		float3 CP = P - C0;
		float3 nOP = normalize(P - O);
		float3 nOC = normalize(C0 - O);
		float angle = acos(dot(nOP, nOC));
		float frontierFactor = 0.2 * HALF_FOV * INV_RADIUS;
		float internalFrontier = HALF_FOV - frontierFactor;
		float externalFrontier = HALF_FOV + frontierFactor;
		float baseFactor = 0.01;
		float factor = saturate(baseFactor + 0.2 * smoothstep(internalFrontier, HALF_FOV, angle));
		factor *= smoothstep(externalFrontier, HALF_FOV, angle);
		factor *= saturate(angle / HALF_FOV);
		float angleCut = vector5.w;
		float coneFactor = step(angle, angleCut);
		R.a *= coneFactor;
		R += globalFade * factor * SCAN_COLOR * behindScanFrontier;

		RETURN(R);
	]])
local SCAN_SPHERE_SHADER = _EngineFuncs[292]([[
	#define FADE vector0.x
	#define SCAN_COLOR vector4

	#define TMF vector3.x
	#define CAMERAPOS vector1
	#define EDGE_DETECTION_FACTOR 1.5
	#define FRONTIER_FACTOR vector3.y
	#define DIRECTION normalize(vector5.xyz)
	#define HALF_FOV vector5.w
	#define C vector6.xyz
	#define O vector2.xyz
	#define P WorldPos.xyz
	#define INV_RADIUS vector6.w

	float3 CP = P - C;
	float3 nOP = normalize(P - O);
	float3 nOC = normalize(C - O);
	float angle = acos(dot(nOP, nOC));
	float frontierFactor = 0.2 * HALF_FOV * INV_RADIUS;
	float internalFrontier = HALF_FOV - frontierFactor;
	float externalFrontier = HALF_FOV + frontierFactor;
	float baseFactor = 0.02;
	baseFactor *= 1 / HALF_FOV;
	float factor = saturate(baseFactor + 0.2 * smoothstep(internalFrontier, HALF_FOV, angle));
	factor *= smoothstep(externalFrontier, HALF_FOV, angle);
	factor *= saturate(angle / HALF_FOV);
	float A = 0.1;
	RETURN(min(INV_RADIUS, 0.5) * TMF * factor * SCAN_COLOR);
]])

function RenderSCANs(Viewport, Camera, ProjM, WorldMat)
	_CScript.S0167054426215364986506080234985703984251("SCAN")

	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()

	_FFILocalFuncs[178](ACCUMRENDER)

	local time = _CScript.S09231836102136961342571202349857039()
	local dT = _CScript.S0920048163272665575829650234985703984()
	local QuadMat = Camera:Clone()
	QuadMat.T = QuadMat.T + QuadMat.K * -100

	for IDX, scan in pairs(SCANs) do
		if scan.Lifetime >= 0 then
			local spawnSphere = false

			if Viewport.x == 0 then
				scan.Lifetime = scan.Lifetime - dT
			end

			local nT = math.min(math.max(0, 1 - scan.Lifetime / scan.LifetimeMax), 1)
			local nR = _CScript.S0050096819043057966993260234985703(scan.CurveMedia, scan.CurveIDX, nT)
			local radius = scan.RadiusMax * nR
			local position = scan.Position
			local derivative = (radius - scan.LastRadius) / dT

			if Viewport.x > 0 then
				scan.LastRadius = radius
			end

			local s = nT - 0.5
			local fade = 4 * (0.25 - s * s)

			_CScript.S020514617049748632360762023498570398425146()
			_FFILocalFuncs[173](false, false)
			_CScript.S0144022757359343881487210234985703984(ProjM, Camera, QuadMat)
			_FFILocalFuncs[176](Viewport)
			_CScript.S089301670716120038480552023498570398(1, Camera.T)
			_CScript.S0891183274272391766701500234985703984(1, ZRENDER)
			_CScript.S0891183274272391766701500234985703984(0, NRENDER)
			_CScript.S089301670716120038480552023498570398(0, Vector4(time, nT, radius, scan.RadiusMax))
			_CScript.S089301670716120038480552023498570398(2, Vector4(position.x, position.y, position.z, radius))
			_CScript.S089301670716120038480552023498570398(3, Vector4(scan.TMF, derivative, fade, 0))
			_CScript.S089301670716120038480552023498570398(4, scan.Color)

			local c = scan.Position + radius * scan.Direction

			_CScript.S089301670716120038480552023498570398(6, Vector4(c.x, c.y, c.z, 100 / (radius + 0.01)))
			_CScript.S089301670716120038480552023498570398(5, Vector4(1, 0, 0, scan.HalfFOV))
			_CScript.S01181055763692645060762502349857(Vector4(-1000, -1000, 1000, 1000) * 50, SCANShader)
			_CScript.S089301670716120038480552023498570398(0, Vector4(fade))

			local mat = scan.MatInit * radius * 0.1

			_CScript.S0891183274272391766701500234985703984(0, SCAN_SPHERE_TEXTURE)
			_CScript.S089301670716120038480552023498570398(1, Camera.T)
			_CScript.S0201042675899702849330190234985703984251()
			_CScript.S0144022757359343881487210234985703984(ProjM, Camera, WorldMat)
			_CScript.S0115108789149661153419190234985703984(true)
			_FFILocalFuncs[173](false, true)
			_CScript.S089301670716120038480552023498570398(3, Vector4(scan.TMF, scan.IsMaster and 1 or 0, 0, 0))

			local sphereStartIndex = (IDX - 1) * SCAN_BURST_COUNT + 1
			local sphereLastIndex = IDX * SCAN_BURST_COUNT

			for i = sphereStartIndex, sphereLastIndex do
				local radiusIDX = (i - IDX * SCAN_BURST_COUNT) * -1
				local radius2 = radius - radiusIDX * SCAN_BURST_DELTA_RADIUS

				if radius2 > 0 then
					mat = scan.MatInit * radius2 * 0.1
					local reverseFbx = SCAN_REVERSE_FBXs[sphereStartIndex]
					local idx = _EngineFuncs[272](reverseFbx, "Sphere")

					_CScript.S08550122798525662615856702349857039842514(reverseFbx, idx, mat)
					_FFILocalFuncs[95](reverseFbx, SCAN_SPHERE_SHADER)
					_CScript.S0115108789149661153419190234985703984(false)
				end
			end
		end
	end

	_CScript.S00811662285112949213103702349857039842()
end

local ELECTRIC_NOISE = _CScript.S04260337395015127791801002349857("W:32 H:1024 B:1 T:0 Z:0 C:N V:32 [ELEC_NOISE] VOID")
local EMP_Func = [[
float FetchHarmonique(float3 world, float speed, float scale, float depth)
{
	float TimeMS = vector0.x;
	float res = 0;
	float threshold = 50 / scale;
	[branch]if (depth < threshold)
	{
		res = FETCH3LOD_B(Volum0, world * scale + TimeMS * speed, 0).x;
		res *= saturate( (1 - (depth / threshold)) * 10);
	}
	return res;
}
]]
local EMPShader2 = _EngineFuncs[292]([[
#define CAMERAPOS vector1
#define CENTER float4(vector2.xyz, 1)
#define TIME_MS vector0.x
#define TIME_NORMALIZED vector0.y
#define RADIUS vector0.z
#define RADIUS_MAX vector0.w
#define TMF vector3.x
#define SCAN_COLOR float4(0.1, 1, 0.8, 1)
#define RADIUS_DERIVATIVE vector3.y
//#define FADE vector3.z

	// get world pos of current quad pixel
	float OoZDepth = LOAD(tx1, TargetCoord).x + 0.000000001;
	float4 camera_t = CAMERAPOS;
	float4 world = (WorldPos - camera_t);
	float ZDepth = rcp(OoZDepth);
	float4 W2 = world * rcp(ScreenPos.z);
	world = (camera_t + W2 * ZDepth);
	world.w = 1;

	float dist = length(CENTER.xyz - world.xyz);
	float margin = abs(RADIUS - dist);
	float isInArea = step(dist, RADIUS);
	float firstStep = step(TIME_NORMALIZED, 0.5);
	float fade1 = smoothstep(0, 0.5, TIME_NORMALIZED);
	float fade2 = 1 - smoothstep(0.5, 1, TIME_NORMALIZED);
	float fade = fade1 * firstStep + fade2 * (1 - firstStep);

	// border
	float4 scanColor = float4(0.1, 0.5, 1, 1);
	float scanThickness = 100 * RADIUS_DERIVATIVE;
	float borderDelta = pow(1 - saturate(margin / scanThickness), 2);
	float4 edgeScan = borderDelta * scanColor;
	edgeScan.rgb *= 0.1;
	edgeScan.a = 0;

	// edge noise
	float2 txc = TexCoord.xy * 1000 + float2(0.0546234, 0.0856786) * TIME_MS * 0.1;
//	float sampleNoise = FETCH_B(tx2, txc) * 0.5;
	float sampleNoise = FetchHarmonique(world.xyz, 0.0005, 0.025, ZDepth);
	float noiseThickness = 1000 * RADIUS_DERIVATIVE;
	borderDelta = pow(1 - saturate(max(0, margin) / noiseThickness), 1.5);
	float4 edgeNoise = sampleNoise * scanColor * isInArea * borderDelta * 0.04;
	float noiseFade = pow(fade, 0.5);
	edgeNoise.a = 0;

	// edge elec
	float speed = 0.5;
	float tiling = 0.5;
	float sampleNoise1 = FetchHarmonique(world.xyz, 0.0001 * speed, 0.15 * 0.0015 * tiling, ZDepth);
	float sampleNoise2 = FetchHarmonique(world.xyz, 0.00025 * speed, 0.15 * 0.005 * tiling, ZDepth);
	float sampleNoise3 = FetchHarmonique(world.xyz, 0.0002 * speed, 0.15 * 0.01 * tiling, ZDepth);
	float sampleNoise4 = FetchHarmonique(world.xyz, 0.0002 * speed, 0.15 * 0.03 * tiling, ZDepth);
	float temp = sampleNoise1 * 1 + sampleNoise2 * 0.4 + sampleNoise3 * 0.2 + sampleNoise4 * 0.1;
	temp /= (1 + 0.5 + 0.25 + 0.125);
	float4 edgeElec = pow(1 - (2 * abs(temp.r - 0.5)), 30);
	edgeElec = pow(edgeElec, 8);
	edgeElec *= scanColor;
	edgeElec *= isInArea * borderDelta;
	edgeElec.rgb *= 1.5;
	edgeElec.a = 0;

	float4 R = edgeScan * fade * TMF;
	R += edgeNoise * noiseFade * TMF;
	R += edgeElec * fade * TMF;

	float globalFade = pow(saturate(1 - TIME_NORMALIZED), 0.8);
	R *= globalFade;

	RETURN(R);
]], EMP_Func)
local EMP_SPHERE_SHADER2 = _EngineFuncs[292]([[
#define TIME vector0.z
#define TIME_NORMALIZED vector0.x
#define FADE vector0.y
#define ELECTRIC_COLOR float4(0.1, 0.5, 1, 1)

#define TMF vector3.x
#define CAMERAPOS vector1
#define EDGE_DETECTION_FACTOR 2.2
#define EDGE_DETECTION_FACTOR_COLOR float4(0.1, 0.5, 1, 1)
#define FRONTIER_FACTOR vector3.y

	// edge
	float3 cam2worldDir = normalize(WorldPos.xyz - CAMERAPOS.xyz);
	float d = smoothstep(0, 1, 1 - min(EDGE_DETECTION_FACTOR * abs(dot(PosNormale, cam2worldDir)), 1));
	float4 edgeDetection = d * EDGE_DETECTION_FACTOR_COLOR;
	edgeDetection.a = 0;

	// noise
	float2 txc = (TexCoord.xy * clamp(TIME_NORMALIZED, 0.45, 1) * 10) + float2(0.0546234, 0.0856786) * TIME * 0.1;
	float sum = FETCH_B(tx0, txc) * 0.5;
	txc = (TexCoord.xy * clamp(TIME_NORMALIZED, 0.45, 1) * 4) + float2(0.0546234, 0.0856786) * TIME * 0.05;
	sum += FETCH_B(tx0, txc) * 1;
	txc = (TexCoord.xy * clamp(TIME_NORMALIZED, 0.45, 1) * 7.5) + float2(0.0546234, 0.0856786) * TIME * 0.075;
	sum += FETCH_B(tx0, txc) * 0.75;
	sum /= 2.25;
	float4 frontNoise = sum * 0.0075 * ELECTRIC_COLOR;
	frontNoise.a = 0;

	// elec
	//float3 worldPos = WorldPos.xyz;
	//float tiling = 0.025;
	//float speed = 0.00;
	//float3 sampleDir = worldPos * tiling * 0.0015 + TIME * speed * 0.001;
	//float sampleNoise1 = FETCH3LOD_B(Volum0, sampleDir, 0);
	//sampleDir = worldPos * tiling * 0.005 + TIME * speed * 0.001;
	//float sampleNoise2 = FETCH3LOD_B(Volum0, sampleDir, 0);
	//sampleDir = worldPos * tiling * 0.01 + TIME * speed * 0.001;
	//float sampleNoise3 = FETCH3LOD_B(Volum0, sampleDir, 0);
	//sampleDir = worldPos * tiling * 0.03 + TIME * speed * 0.001;
	//float sampleNoise4 = FETCH3LOD_B(Volum0, sampleDir, 0);
	//float temp = sampleNoise1 * 1 + sampleNoise2 * 0.4 + sampleNoise3 * 0.2 + sampleNoise4 * 0.1;
	//temp /= (1 + 0.5 + 0.25 + 0.125);
	//float4 edgeElec = pow(1 - (2 * abs(temp.r - 0.5)), 30);
	//edgeElec = pow(edgeElec, 8);
	//edgeElec *= ELECTRIC_COLOR;
	//edgeElec.rgb *= 1.5;
	//edgeElec.a = 0;

	float4 R = edgeDetection * 0.05 * FADE;
	R += frontNoise * FADE * 0.8;
	//R += edgeElec * 0.03 * FADE;
	R *= TMF;
	R.a = 0;
	RETURN(R);
]])
local EMP_SPHERE_NOISE = nil
local EMPs = {}
local EMP_FBXs = {}
local EMP_REVERSE_FBXs = {}
local EMP_IDX = 0
local EMP_COUNT = 2

function PreloadEMPs()
	EMP_SPHERE_NOISE = _CScript.S04260337395015127791801002349857(".\\DATA\\MAPS\\noise_2d.png")

	for i = 1, EMP_COUNT do
		local fbx = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/FX/NewSphere.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "_" .. i .. "].UNIC")
		EMP_FBXs[i] = fbx
		fbx = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/FX/NewSphereRevert.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "_" .. i .. "].UNIC")
		EMP_REVERSE_FBXs[i] = fbx
	end
end

PreloadEMPs()

function StartEMP(SourceMediaIndex, Position, CurveMedia, CurveName, Lifetime, Radius, LinearVelocity)
	EMP_IDX = EMP_IDX + 1

	if EMP_COUNT < EMP_IDX then
		EMP_IDX = 1
	end

	local curveIDX = _CScript.S0051030082172959935313410234985703(CurveMedia, CurveName)
	local scale = _FFILocalFuncs[18](CurveMedia, curveIDX)
	local mat = _FFILocalFuncs[151](Position) * 10
	local emp = {
		LastRadius = 0,
		SourceMediaIndex = SourceMediaIndex,
		Lifetime = Lifetime,
		LifetimeMax = Lifetime,
		RadiusMax = Radius,
		Position = Position,
		TMF = TONEMAP_GetFixedStat() * 500,
		CurveMedia = CurveMedia,
		CurveIDX = curveIDX,
		MatInit = mat:Clone(),
		LinearVelocity = LinearVelocity
	}

	_EngineFuncs[349](emp)

	EMPs[EMP_IDX] = emp
	local fbx = EMP_FBXs[EMP_IDX]
	local reverseFbx = EMP_REVERSE_FBXs[EMP_IDX]
	local idx = _EngineFuncs[272](fbx, "Sphere")

	_CScript.S08550122798525662615856702349857039842514(fbx, idx, mat)
	_CScript.S08550122798525662615856702349857039842514(reverseFbx, idx, mat)
end

function StopEMP(SourceMediaIndex)
	for k, v in pairs(EMPs) do
		if v.SourceMediaIndex == SourceMediaIndex then
			EMPs[k] = nil

			break
		end
	end
end

function RenderScreenSpaceEMPs(Viewport, Camera, ProjM, WorldMat)
	_CScript.S0167054426215364986506080234985703984251("EMP")

	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()

	_CScript.S0201042675899702849330190234985703984251()
	_FFILocalFuncs[178](ACCUMRENDER)

	local QuadMat = Camera:Clone()
	QuadMat.T = QuadMat.T + QuadMat.K * -100
	local time = _CScript.S09231836102136961342571202349857039()
	local dT = _CScript.S0920048163272665575829650234985703984()

	for IDX, emp in pairs(EMPs) do
		if emp.Lifetime >= 0 then
			if Viewport.x == 0 then
				emp.Lifetime = emp.Lifetime - dT

				if emp.LinearVelocity then
					emp.Position = emp.Position + emp.LinearVelocity * dT
				end
			end

			local nT = math.min(math.max(0, 1 - emp.Lifetime / emp.LifetimeMax), 1)
			local nR = _CScript.S0050096819043057966993260234985703(emp.CurveMedia, emp.CurveIDX, nT)
			local radius = emp.RadiusMax * nR
			local position = emp.Position
			local derivative = (radius - emp.LastRadius) / dT

			if Viewport.x > 0 then
				emp.LastRadius = radius
			end

			_FFILocalFuncs[173](false, false)
			_CScript.S0144022757359343881487210234985703984(ProjM, Camera, QuadMat)
			_FFILocalFuncs[176](Viewport)
			_CScript.S089301670716120038480552023498570398(1, Camera.T)
			_FFILocalFuncs[108](0, ELECTRIC_NOISE)
			_CScript.S0891183274272391766701500234985703984(0, NRENDER)
			_CScript.S0891183274272391766701500234985703984(1, ZRENDER)
			_CScript.S0891183274272391766701500234985703984(2, EMP_SPHERE_NOISE)
			_CScript.S089301670716120038480552023498570398(0, Vector4(time, nT, radius, emp.RadiusMax))
			_CScript.S089301670716120038480552023498570398(2, Vector4(position.x, position.y, position.z, radius))
			_CScript.S089301670716120038480552023498570398(3, Vector4(emp.TMF, derivative, 0, 0))
			_CScript.S01181055763692645060762502349857(Vector4(-1000, -1000, 1000, 1000) * 50, EMPShader2)

			local mat = emp.MatInit * radius * 0.1
			mat.T = position

			_CScript.S0891183274272391766701500234985703984(0, EMP_SPHERE_NOISE)
			_CScript.S089301670716120038480552023498570398(1, Camera.T)
			_CScript.S0144022757359343881487210234985703984(ProjM, Camera, WorldMat)
			_CScript.S0115108789149661153419190234985703984(true)
			_FFILocalFuncs[173](false, true)

			local s = nT - 0.5
			local fade = 4 * (0.25 - s * s)

			_CScript.S089301670716120038480552023498570398(0, Vector4(nT, fade, time, 0))

			local playerToCenterDist = (position - Camera.T):Norm()
			local playerIsWithinEMP = playerToCenterDist <= radius

			if playerIsWithinEMP then
				local reverseFbx = EMP_REVERSE_FBXs[IDX]
				local idx = _EngineFuncs[272](reverseFbx, "Sphere")

				_CScript.S08550122798525662615856702349857039842514(reverseFbx, idx, mat)
				_FFILocalFuncs[95](reverseFbx, EMP_SPHERE_SHADER2)
			else
				local fbx = EMP_FBXs[IDX]
				local idx = _EngineFuncs[272](fbx, "Sphere")

				_CScript.S08550122798525662615856702349857039842514(fbx, idx, mat)
				_FFILocalFuncs[95](fbx, EMP_SPHERE_SHADER2)
			end

			_CScript.S0115108789149661153419190234985703984(false)
		end
	end

	_CScript.S00811662285112949213103702349857039842()
end

USE_SPATIAL_WELCOME = false
SpatialWelcomeIndex = 1
SpatialWelcomeParams = {}

function AddSpatialWelcome()
	local ID = SpatialWelcomeIndex
	local entry = {
		State = false,
		Position = Vector4(0, 0, 0, 1),
		Dir = Vector4(1, 0, 0, 0),
		Color = Vector4(0.01, 0.06, 0.2, 1)
	}

	table.insert(SpatialWelcomeParams, entry)

	return ID
end

function POST_EFFECT_SPATIAL_WELCOME(ID, Params)
	local params = SpatialWelcomeParams[ID]

	if not params then
		return
	end

	if Params.State ~= nil then
		params.State = Params.State
	elseif params.State == nil then
		params.State = false
	end

	params.Position = Params.Position or params.Position or Vector4(0, 0, 0, 1)
	params.Dir = Params.Dir or params.Dir or Vector4(1, 0, 0, 0)
	params.Color = Params.Color or params.Color or Vector4(0.01, 0.2, 0.5, 1)
	local count = #SpatialWelcomeParams

	for i = 1, count do
		USE_SPATIAL_WELCOME = SpatialWelcomeParams[i].State

		if USE_SPATIAL_WELCOME then
			return
		end
	end
end

CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")

local function RenderSpatialWelcome(Viewport, Camera, ProjM, Stereo_X4, Center)
	local CamProxy = _EngineFuncs[352](CAMERA, 0)
	IsEditorMode = not CamProxy or not CamProxy.IsGameMode
	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()

	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[178](ACCUMRENDER)
	_FFILocalFuncs[173](false, false)

	local QuadMat = Camera:Clone()
	QuadMat.T = QuadMat.T + QuadMat.K * -100

	_CScript.S0144022757359343881487210234985703984(ProjM, Camera, QuadMat)
	_FFILocalFuncs[176](Viewport)
	_CScript.S020514617049748632360762023498570398425146()
	_CScript.S0891183274272391766701500234985703984(0, NRENDER)
	_CScript.S0891183274272391766701500234985703984(1, ZRENDER)
	_CScript.S089301670716120038480552023498570398(0, Vector4(_CScript.S09231836102136961342571202349857039() * 0.001))
	_CScript.S089301670716120038480552023498570398(1, Camera.T)

	local count = #SpatialWelcomeParams
	local idx = 2
	local params = nil
	params = SpatialWelcomeParams[1] or {
		Color = Vector4(0.01, 0.06, 0.2, 1),
		Position = Vector4(0, 0, 0, 1),
		Dir = Vector4(1, 0, 0, 0)
	}

	_CScript.S089301670716120038480552023498570398(idx, params.Position)
	_CScript.S089301670716120038480552023498570398(idx + 1, params.Dir)
	_CScript.S089301670716120038480552023498570398(6, params.Color)

	idx = idx + 2

	_CScript.S01181055763692645060762502349857(Vector4(-1000, -1000, 1000, 1000) * 50, WELCOM_SHDER_SPATIAL)
end

function POST_EFFECTS_OPAQUE(WorldMat, Viewport, Camera, ProjM, DynamicOO, Stereo_X4, PerviouDynamicOO, ModeFast)
	_CScript.S0167054426215364986506080234985703984251("POST_EFFECTS_OPAQUE")

	if USE_SPATIAL_WELCOME then
		RenderSpatialWelcome(Viewport, Camera, ProjM, Stereo_X4, Camera.T)
	end

	if TemporalWelcomeType == TEMPORAL_WELCOME_REVERSE and DistMin < Dist then
		if Viewport.x == 0 then
			Dist = math.max(0, Dist - _CScript.S0920048163272665575829650234985703984() * DISAPPEAR_SPEED * math.pow(math.abs(Dist), 0.94))
		end

		if DistMin < Dist then
			WELCOME_EFFECT(Viewport, Camera, ProjM, Stereo_X4, Camera.T, Dist)
		else
			WelcomeCallback()
		end
	elseif TemporalWelcomeType == TEMPORAL_WELCOME_STANDARD and Dist < DistMax then
		RenderNewWelcomeFX(Viewport, Camera, ProjM, Camera.T)
	elseif TemporalWelcomeType == TEMPORAL_WELCOME_GLOBAL and GlobalWelcomeTimer > 0 then
		if Viewport.x == 0 then
			GlobalWelcomeTimer = GlobalWelcomeTimer - _CScript.S0920048163272665575829650234985703984()
		end

		if GlobalWelcomeTimer > 0 then
			WELCOME_EFFECT_GLOBAL(Viewport, Camera, ProjM, Stereo_X4, Camera.T, Dist)
		else
			WelcomeCallback()
		end
	end

	RenderSCANs(Viewport, Camera, ProjM, WorldMat)
	RenderScreenSpaceEMPs(Viewport, Camera, ProjM, WorldMat)
	_CScript.S00811662285112949213103702349857039842()
end

function POST_EFFECTS_OPAQUE_BAG(VIEWPORTBAG, PreviousDynamicOsampling, WorldMat, FastModeFrame)
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsProbeLight then
			if V_BB then
				_CScript.S017211659872073315674658023498570398425146(Stereo_X4)
				_CScript.S015908562463960088166909023498570398425146(V_BB, V_BB)
			end

			POST_EFFECTS_OPAQUE(WorldMat, VwprtInPixels, Camera, ProjM, DynamicOsampling, V_BB, PreviousDynamicOsampling, FastModeFrame)
			_CScript.S017211659872073315674658023498570398425146(false)
		end
	end
end

function POST_EFFECTS(WorldMat, Viewport, Viewport_Index, Camera, ProjM, DynamicOO, Stereo_X4, PerviouDynamicOO, ModeFast, IsSecondaryRendering)
	_CScript.S0167054426215364986506080234985703984251("POST_EFFECTS")
	_CScript.S017211659872073315674658023498570398425146(false)

	if (bCMBE or EXTERNAL_AMPLIFICATOR > 1) and not IsSecondaryRendering then
		COMPLEX_MOTION_BLUR_EFFECT(Viewport, Viewport_Index, Camera, ProjM, Stereo_X4, DynamicOO, 1, ModeFast)
	end

	_CScript.S00811662285112949213103702349857039842()
end

function POST_EFFECTS_BAG(VIEWPORTBAG, Stereo_X4, WorldMat, DynamicOsampling, PreviousDynamicOsampling, FastModeFrame, modeSpectator)
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsProbeLight then
			if V_BB then
				_CScript.S017211659872073315674658023498570398425146(Stereo_X4)
				_CScript.S015908562463960088166909023498570398425146(V_BB, V_BB)
			end

			local VPI = u

			if not modeSpectator then
				VPI = nil
			end

			POST_EFFECTS(WorldMat, VwprtInPixels, VPI, Camera, ProjM, DynamicOsampling, V_BB, PreviousDynamicOsampling, FastModeFrame, IsSecondaryRendering)
			_CScript.S017211659872073315674658023498570398425146(false)
		end
	end
end
