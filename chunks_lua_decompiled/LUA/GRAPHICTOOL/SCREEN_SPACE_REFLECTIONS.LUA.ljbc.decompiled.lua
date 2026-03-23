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

function EventFinishedLoaded(FinishedMedia)
	return
end

function SetViewport(Viewport)
	local GLOBAL_SCALE_X = 100
	local GLOBAL_SCALE_Y = 100
	Viewport.x = Viewport.x * GLOBAL_SCALE_X / 100
	Viewport.y = Viewport.y * GLOBAL_SCALE_Y / 100
	Viewport.z = Viewport.z * GLOBAL_SCALE_X / 100
	Viewport.w = Viewport.w * GLOBAL_SCALE_Y / 100

	_FFILocalFuncs[176](Viewport)
end

GLOBAL_SCALE = 100
realscreenpercent = "W:%VR" .. tostring(50) .. " H:%VR" .. tostring(50) .. " "
SYMETRYBUFFER = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:4 Z:0 S:0 M:2 [SSR RENDER] VOID")
SYMETRYBUFFER_TMP = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:4 Z:0 S:0 M:2 [SSR RENDER_TMP] VOID")
SYMETRYBUFFER_Z = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:1 T:4 Z:0 S:0 M:0 [SSR RENDER ZBUF] VOID")
SYMETRYBUFFER_RESULT = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:4 T:4 Z:0 S:0 M:0 [SSR RENDER RESULT] VOID")
MyShaderLOD_O2 = _EngineFuncs[292]([[
	float4 Ret = FETCHLOD_B(tx0,TexCoord,vector0.x) ;
	Ret.a = 0;
	RETURN(Ret) ;
]])
MyShaderLOD_Copy = _EngineFuncs[292]([[
	float4 Ret = FETCHLOD_B(tx0,TexCoord,vector0.x) ;
	Ret.a = 0;
	RETURN(Ret) ;
]])

function ComputeBlurryLOD(TextureSrc, TextureTmp)
	local TextSize = _CScript.S043300792042873622743434023498570(TextureSrc)
	local Max = math.min(TextSize.x, TextSize.y)
	local ViewportInPixels = Vector4(0, 0, TextSize.x, TextSize.y)

	_CScript.S01360732760123114066574602349()
	_FFILocalFuncs[178](TextureTmp)
	_FFILocalFuncs[176]()
	_FFILocalFuncs[195]()
	_FFILocalFuncs[173](false, false)
	_EngineFuncs[317]()
	_EngineFuncs[322]()
	_CScript.S02071769971596940578820602349857039842514()

	ViewportInPixels = ViewportInPixels * 0.5
	local u = 1

	while Max > 16 do
		_CScript.S015502021963777908158051023498570398425146(TextureTmp, u)
		_CScript.S0891183274272391766701500234985703984(0, TextureSrc)
		_CScript.S089301670716120038480552023498570398(0, Vector4(u - 1))
		_CScript.S0117110023938341411416670234985703(ViewportInPixels, MyShaderLOD_O2)
		_CScript.S015502021963777908158051023498570398425146(TextureSrc, u)
		_CScript.S0891183274272391766701500234985703984(0, TextureTmp)
		_CScript.S089301670716120038480552023498570398(0, Vector4(u))
		_CScript.S0117110023938341411416670234985703(ViewportInPixels, MyShaderLOD_Copy)

		ViewportInPixels = ViewportInPixels * 0.5

		_CScript.S015502021963777908158051023498570398425146(TextureSrc, u + 1)
		_CScript.S0891183274272391766701500234985703984(0, TextureTmp)
		_CScript.S089301670716120038480552023498570398(0, Vector4(u))
		_CScript.S0117110023938341411416670234985703(ViewportInPixels, MyShaderLOD_O2)

		Max = Max / 4
		u = u + 2
		ViewportInPixels = ViewportInPixels * 0.5
	end

	_FFILocalFuncs[178]()
end

MyShaderCopy = _EngineFuncs[292]("\tfloat2 TargetCoordRescale = TargetCoord*vector0.xy + vector0.zw;\n\tRETURN(FETCH_B(tx0,TargetCoordRescale));\n")
SSR_PRECOPY = _EngineFuncs[292]("\tRETURN(FETCH_B(tx0,TexCoord));\n")
SSR_PRECOPY_P = _EngineFuncs[292]("\tRETURN(FETCH_P(tx0,TexCoord));\n")
local SSR_SHADER_BODY = [[
	float2 TargetCoordRescale = TargetCoord*vector0.xy + vector0.zw;

	float4 Result = 0;

	float OoZDepth = (-LOAD(tx0,TargetCoord).x);
	if (OoZDepth == 0) discard;

	float4 Horizontdirection ;
	float4 World = (WorldPos-vector1);

	float DZ = rcp(OoZDepth);


	float3 Eye = normalize((World/dot(World.xyz,vector2.xyz)) * DZ);
	float3 Nrmal = normalize((LOAD(tx1,TargetCoordRescale)-0.5).xyz);
	float3 SPEC_PosNormaleMap = normalize(Eye - Nrmal * 2.0f*dot(Eye,Nrmal)*1);

	float4 PRender = LOAD(tx3,TargetCoordRescale);
	 float Coef = clamp(dot(Eye,SPEC_PosNormaleMap.xyz),0,1);
	float SMOOTHNESS = 1-clamp(pow(1-PRender.y,]] .. POWCORRECTIONSMOOTHNESS .. [[
),0,1);
	float METALNESS = PRender.x;


//		Coef *= pow(PRender.y,1.5);
//		Coef = max(Coef-0.1,0)*1.0/0.9;
	//if (Coef <= 0.05) discard;
//		if (Coef <= 0.01) discard;
	Coef = clamp(pow(Coef,2),0,1);
	//Coef *= 0.5;


	Coef *= vector7.x;
	Coef *= min(1.25-SMOOTHNESS,1);//SSRFactor
	Coef *= (METALNESS+1.0) * (1.0 / 2.0);
	Coef = saturate(Coef);

	if (Coef <= 0.01) discard;
	World = ((World/dot(World.xyz,vector2.xyz)) * DZ);

	Horizontdirection.xyz = World.xyz - Nrmal*dot(Nrmal,(World).xyz) * 2;
	Horizontdirection += vector1;

	Horizontdirection.w = 1;
	float4 ScreenSpaceHorizontdirection = mul(m0,Horizontdirection);
	ScreenSpaceHorizontdirection *= 1.0/ScreenSpaceHorizontdirection.w;
	ScreenSpaceHorizontdirection+=0.5;
	//ScreenSpaceHorizontdirection.y += 0.5;
	ScreenSpaceHorizontdirection.xy *= vector5.xy;
	ScreenSpaceHorizontdirection.xy += vector5.zw;
	//ScreenSpaceHorizontdirection.y *= 0.5;


	float4 Base = (TargetCoord*vector3);
	//Base.x *= 0.5;

	ScreenSpaceHorizontdirection -= Base;
	Base.z = OoZDepth;
	ScreenSpaceHorizontdirection.z = -OoZDepth;
	Base.w = 0;
	ScreenSpaceHorizontdirection.w = 1;
	float4 Base2 = Base;
	//ScreenSpaceHorizontdirection.y *= 0.5;
	float LLZ = 0;

	[unroll] for (int t = 0; t< STEPS1; t++)
	{
		ScreenSpaceHorizontdirection /= STEPS2;
		//ScreenSpaceHorizontdirection*=0;
		[loop] for (int u = 0 ; u < STEPS2-1 ; u ++)
		{
			float2 Base4 = (Base+ScreenSpaceHorizontdirection).xy;
			float LocalOoz = -FETCHCLAMPLOD_B(tx0,Base4.xy,0).x;
			if(OoZDepth > LocalOoz*0.999) discard;
			//if(Base.z > OoZDepth*0.99) RETURN(0);
			if (
				(LocalOoz >= Base.z+ScreenSpaceHorizontdirection.z))
			{
				Result.w += 1;
				LLZ = LocalOoz;
				Base+=ScreenSpaceHorizontdirection;
				OoZDepth+=ScreenSpaceHorizontdirection.z / STEPS2;
			} else					break;
		}
	}


	float2 Distance2Center = (Base.xy*vector6.y*vector4.xy+vector4.zw);
	Distance2Center.x = max(abs(Distance2Center.x),abs(Distance2Center.y));
	float Dist2Border = clamp((1-Distance2Center.x*2)*5,0,1);

	if (LLZ<OoZDepth) Coef = 0.0f;
	//float4 R = FETCH_B(tx2,Base);R.a = 1;	R.g = 0;	 RETURN(R);
	Coef *= Dist2Border;
//	if (Coef <= 0.01) discard;

	float4 World2 = (WorldPos-vector1);
	World2 = ((World2/dot(World2.xyz,vector2.xyz)) * rcp(Base.z));


	DZ = clamp(length(World.xyz-World2.xyz)*0.0005,0,1);
	SMOOTHNESS *= 1+DZ * 2;
	SMOOTHNESS *= 4;
	SMOOTHNESS = clamp(SMOOTHNESS,0,5);
	Result = FETCHLOD_B(tx2,Base.xy,SMOOTHNESS);
	//Result *= FETCH_B(tx2,Base2.xy);
//		Result =DZ;
	//Coef = 1;
	//Result =  FETCH_B(tx2,Base2.xy);
	Result = max(Result,0);
	Result.w = Coef ;

	RETURN(Result);
]]
SSR_SHADER_HIGH = _EngineFuncs[292](SSR_SHADER_BODY, "#define STEPS1 3\n#define STEPS2 32\n")
SSR_SHADER_MEDIUM = _EngineFuncs[292](SSR_SHADER_BODY, "#define STEPS1 3\n#define STEPS2 16\n")
SSR_SHADER = SSR_SHADER_MEDIUM

function SSR(Viewport, CamMat, ProjM, QuadMinMax, SSRFactor, variableres, StereoX4)
	if not SSRFactor then
		return
	end

	if SSRFactor == 0 then
		return
	end

	_CScript.S0167054426215364986506080234985703984251("SSR")

	local ViewportSaved = Viewport:Clone()
	local ACCRENDER = RL_GetACCUMRENDER()

	if not ACCRENDER then
		return
	end

	local ARENDER = RL_GetARENDER()
	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()
	local PRENDER = RL_GetPRENDER()
	local SYMETRYBUFFERSIZE = _CScript.S043300792042873622743434023498570(SYMETRYBUFFER)
	local SRCBUFFERSIZE = _CScript.S043300792042873622743434023498570(ACCRENDER)
	local ViewportAdd = Vector4(0)

	if StereoX4 then
		Viewport.w = Viewport.w * 0.5
		ViewportAdd = Vector4(0, 0.5, 0, 0.5) * variableres
	end

	_FFILocalFuncs[178](SYMETRYBUFFER)
	_FFILocalFuncs[176]()
	_FFILocalFuncs[195]()
	_FFILocalFuncs[173](false, false)
	_EngineFuncs[317]()
	_EngineFuncs[322]()
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S0891183274272391766701500234985703984(0, ACCRENDER)

	local symScale = SYMETRYBUFFERSIZE.x / SRCBUFFERSIZE.x
	local VprtS = symScale / variableres

	if StereoX4 then
		VprtS = VprtS * 2
	end

	local finalQuad = Viewport * VprtS

	_FFILocalFuncs[174](finalQuad)
	_CScript.S012011197771252570501030023498570(finalQuad, ViewportAdd + _FFILocalFuncs[211](Viewport, _FFILocalFuncs[210](Vector4(1 / SRCBUFFERSIZE.x, 1 / SRCBUFFERSIZE.y))), SSR_PRECOPY)
	_FFILocalFuncs[178](SYMETRYBUFFER_Z)
	_CScript.S089301670716120038480552023498570398(0, Vector4(1))
	_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
	_CScript.S012011197771252570501030023498570(finalQuad, ViewportAdd + _FFILocalFuncs[211](Viewport, _FFILocalFuncs[210](Vector4(1 / SRCBUFFERSIZE.x, 1 / SRCBUFFERSIZE.y))), SSR_PRECOPY_P)
	ComputeBlurryLOD(SYMETRYBUFFER, SYMETRYBUFFER_TMP)
	_FFILocalFuncs[178](SYMETRYBUFFER_RESULT)

	if Viewport.x == 0 then
		_FFILocalFuncs[200](true, true)
	end

	Viewport = finalQuad
	local QuadMat = CamMat:Clone()
	QuadMat.T = QuadMat.T + QuadMat.K * -1000

	_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, QuadMat)

	local Fy = (Viewport.w - Viewport.y) / (Viewport.z - Viewport.x)

	_CScript.S0891183274272391766701500234985703984(0, SYMETRYBUFFER_Z)
	_CScript.S0891183274272391766701500234985703984(1, NRENDER)
	_CScript.S0891183274272391766701500234985703984(2, SYMETRYBUFFER)
	_CScript.S0891183274272391766701500234985703984(3, PRENDER)

	if not StereoX4 then
		_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 0, 0) * variableres / symScale)
	else
		_CScript.S089301670716120038480552023498570398(0, Vector4(0.5, 0.5, 0, Viewport.w / 2) * variableres / symScale)
	end

	_CScript.S089301670716120038480552023498570398(1, CamMat.T)
	_CScript.S089301670716120038480552023498570398(2, CamMat.K)

	local ZoomFac = 1

	_CScript.S089301670716120038480552023498570398(3, Vector4(1 / SYMETRYBUFFERSIZE.x, 1 / SYMETRYBUFFERSIZE.y))

	local Recenter = Vector4(ZoomFac * 1 * SYMETRYBUFFERSIZE.x / (Viewport.z - Viewport.x), 1, -2 * Viewport.x / (ZoomFac * SYMETRYBUFFERSIZE.x) - 0.5, -0 * Viewport.y / (ZoomFac * SYMETRYBUFFERSIZE.y) - 0.5)

	_CScript.S089301670716120038480552023498570398(4, Recenter)
	_CScript.S089301670716120038480552023498570398(6, Vector4(1, 1))

	local Scaler = Vector4((Viewport.z - Viewport.x) / SYMETRYBUFFERSIZE.x, (Viewport.w - Viewport.y) / SYMETRYBUFFERSIZE.y, Viewport.x / SYMETRYBUFFERSIZE.x, Viewport.y / SYMETRYBUFFERSIZE.y)

	_CScript.S089301670716120038480552023498570398(5, Scaler)
	_CScript.S089301670716120038480552023498570398(7, Vector4(SSRFactor))

	local CamMat2 = CamMat:Clone()
	CamMat2.K = CamMat2.K * -1
	local CamMatInvers = _FFILocalFuncs[159](CamMat2)
	ProjM.I.x = ProjM.I.x * 0.5
	ProjM.K.x = ProjM.K.x * 0.5
	ProjM.J.y = -ProjM.J.y * 0.5
	ProjM.K.y = -ProjM.K.y * 0.5

	_CScript.S088718360999246473446838023498570398(0, _FFILocalFuncs[157](CamMatInvers, ProjM))
	_FFILocalFuncs[176](Viewport)
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S0117110023938341411416670234985703(Vector4(-1, -1, 1, 1) * 5000, SSR_SHADER)
	_FFILocalFuncs[178](ACCRENDER)
	_CScript.S0891183274272391766701500234985703984(0, SYMETRYBUFFER_RESULT)
	_CScript.S020514617049748632360762023498570398425146()
	_CScript.S02081439170481309821005802349857039842514(false, true)

	local FinalFaFac = 1

	if StereoX4 then
		ViewportSaved = _FFILocalFuncs[211](Vector4(1, 0.5, 1, 0.5), ViewportSaved)
		FinalFaFac = 2
		ViewportSaved.y = ViewportSaved.y + ViewportSaved.w
		ViewportSaved.w = ViewportSaved.w + ViewportSaved.w

		SetViewport(ViewportSaved)

		local FinalFactor = FinalFaFac / (_CScript.S043300792042873622743434023498570(ACCRENDER).x * variableres)
		local FinalFactorY = FinalFaFac / (_CScript.S043300792042873622743434023498570(ACCRENDER).y * variableres)

		_CScript.S089301670716120038480552023498570398(0, Vector4(FinalFactor, FinalFactorY, 0, -0))
		_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1) * 5000, MyShaderCopy)

		ViewportSaved.w = ViewportSaved.w * 0.5
		ViewportSaved.y = ViewportSaved.y - ViewportSaved.w
		local V0 = Vector4(FinalFactor / StereoX4.z, FinalFactorY / StereoX4.w, 0.125 + StereoX4.x * -0.25 + 1.5 * FinalFactor * ViewportSaved.x, 0.25 + StereoX4.y * 0.5)

		if ViewportSaved.x ~= 0 then
			V0.z = V0.z + 0.5
		end

		_CScript.S089301670716120038480552023498570398(0, V0)
		_FFILocalFuncs[176](ViewportSaved)
		_CScript.S0117110023938341411416670234985703(Vector4(-1, -1, 1, 1) * 5000, MyShaderCopy)
	else
		SetViewport(ViewportSaved)

		local FinalFactor = 1 / (_CScript.S043300792042873622743434023498570(ACCRENDER).x * variableres)
		local FinalFactorY = 1 / (_CScript.S043300792042873622743434023498570(ACCRENDER).y * variableres)

		_CScript.S089301670716120038480552023498570398(0, Vector4(FinalFactor, FinalFactorY, 0, -0))
		_CScript.S0117110023938341411416670234985703(Vector4(-1, -1, 1, 1) * 5000, MyShaderCopy)
	end

	_CScript.S02081439170481309821005802349857039842514(false, false)
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S00811662285112949213103702349857039842()
end

function SSR_BAG(VIEWPORTBAG)
	SSRFactor = RL_GetSSRParam()

	if SSRFactor > 0.01 then
		local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

			if not IsFullyInterpolated and not IsProbeLight and not IsSecondaryRendering then
				SSR(VwprtInPixels, Camera, ProjM, Vector4(0, 0, 10000, 10000), SSRFactor, DynamicOsampling, V_BB)
			end
		end
	end
end
