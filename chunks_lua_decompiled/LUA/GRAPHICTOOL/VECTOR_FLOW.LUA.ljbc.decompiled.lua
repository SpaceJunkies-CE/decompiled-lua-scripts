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

VECTORF_SHADER = _EngineFuncs[292]([[
	float4 History = 0;
	/************************/
	/* Compute Screen Speed */
	/************************/
	float2 TCoor_X4 = TargetCoord;
	float OoOoZDepth = max((LOAD(tx0,TCoor_X4).x),0.0000001);
	float OoZDepth = rcp(-OoOoZDepth);
	float4 World = (WorldPos-vector1);
	float zScale = length(vector2.xyz);
	World = ((World*zScale*zScale/dot(World.xyz,vector2.xyz)) * OoZDepth)+vector1;

	uint cvf = LOAD(itx2, TCoor_X4).x;
	float3 Speed1 = UncompressVector(cvf);
	float4 World1 = float4(World.xyz - Speed1,1);

	World1 = mul(m0,World1);
	History.z = ((World1.z)+ History.z+1);


	World1 *= rcp(World1.w);

	World1.w = 0;
	World1.xy += float2(0.5,0.5);
	World1.xy *= vector4.zw;
	World1.xy += vector4.xy;
	World1.xy *= vector5.xy;

	History.xy = (World1.xy-TCoor_X4.xy)*vector6.xy;

	/************************/
	/* Compute Screen Recover in alpha */
	/************************/
	float4 FirstSpeed = History;
#define EQ 0.75
	float OoZ1 = FETCH_B(tx0,(TCoor_X4)*vector6.xy).x;
	OoZ1 = max(OoZ1,FETCH_B(tx0,(TCoor_X4+float2(-EQ,-EQ))*vector6.xy).x);
	OoZ1 = max(OoZ1,FETCH_B(tx0,(TCoor_X4+float2(-EQ,EQ))*vector6.xy).x);
	OoZ1 = max(OoZ1,FETCH_B(tx0,(TCoor_X4+float2(EQ,-EQ))*vector6.xy).x);
	OoZ1 = max(OoZ1,FETCH_B(tx0,(TCoor_X4+float2(EQ,EQ))*vector6.xy).x);
	float2 PreviousCoord = TCoor_X4.xy * vector6.xy  + FirstSpeed;
	float OoZ2 = FETCH_B(tx1,PreviousCoord*vector3.y).x;
	OoZ1 = min(max(abs(OoZ1),0.00001),1000000);
	OoZ2 = min(max(abs(OoZ2),0.00001),1000000);
	OoZ1 = rcp(rcp(OoZ1)+FirstSpeed.z);
	if (((OoZ2 - OoZ1) > 0.0001) )
		History.a = 1;
	else
		History.a = clamp(FETCH_B(tx3,PreviousCoord*vector3.y).a * 0.5,0,1);
	RETURN(History);
]], "\tTexture2D<uint> itx2: register (t2);\n" .. Vector3DConversion)

function COMPUTE_VF_PROJECTED(PreviousCam, CamMatS, ProjM, Viewport, u, OvrSmp, PreviousOvrSmp, ModeCopy, Stereo_X4, FocaleX4)
	local PreviousENDER = RL_GetACCUMRENDER_Previous()

	if not PreviousENDER then
		return
	end

	local ZRENDER = RL_GetZRENDER()
	local PrevZRENDER = RL_GetPrevious_ZRENDER()
	local VFRENDER = RL_GetVFRENDER()
	local AA_HISTORY = RL_GetAA_HISTORY()
	local PREV_AA_HISTORY = RL_GetPREV_AA_HISTORY()

	_FFILocalFuncs[178](AA_HISTORY)

	local SYMETRYBUFFERSIZE = _CScript.S01100492263521379739287002349857039842()

	_CScript.S0167054426215364986506080234985703984251("VectorFlows")

	local LoopX4 = 1
	local CurrentFocaleX4 = Vector4(0, 0, 1, 1)
	local CamMat = CamMatS:Clone()
	CamMat.T = Vector4(0, 0, 0, 1)

	if Stereo_X4 then
		Viewport.y = Viewport.y * 0.5
		Viewport.w = Viewport.w * 0.5
		CurrentFocaleX4 = FocaleX4
		LoopX4 = 2
	end

	while LoopX4 ~= 0 do
		_FFILocalFuncs[176](Viewport)

		local VS_Factor = PreviousOvrSmp / OvrSmp

		_FFILocalFuncs[173](false, false)

		local QuadMat = CamMat:Clone()
		QuadMat.T = QuadMat.T + QuadMat.K * -4000
		local ProjM2 = ProjM:Clone()
		ProjM2.I.x = ProjM2.I.x * CurrentFocaleX4.z
		ProjM2.K.x = ProjM2.K.x + CurrentFocaleX4.x
		ProjM2.J.y = ProjM2.J.y * CurrentFocaleX4.w
		ProjM2.K.y = ProjM2.K.y + CurrentFocaleX4.y

		_CScript.S0144022757359343881487210234985703984(ProjM2, CamMat, QuadMat)

		local Alpha = 0.7

		if ModeCopy then
			Alpha = 0
		end

		_CScript.S089301670716120038480552023498570398(1, CamMat.T)
		_CScript.S089301670716120038480552023498570398(2, CamMat.K)
		_CScript.S089301670716120038480552023498570398(3, Vector4(1 / OvrSmp, VS_Factor, SYMETRYBUFFERSIZE.x, SYMETRYBUFFERSIZE.y))
		_CScript.S089301670716120038480552023498570398(4, Vector4(Viewport.x / SYMETRYBUFFERSIZE.x, Viewport.y / SYMETRYBUFFERSIZE.y, (Viewport.z - Viewport.x) / SYMETRYBUFFERSIZE.x, (Viewport.w - Viewport.y) / SYMETRYBUFFERSIZE.y))
		_CScript.S089301670716120038480552023498570398(5, Vector4(SYMETRYBUFFERSIZE.x, SYMETRYBUFFERSIZE.y, 0, Alpha))
		_CScript.S089301670716120038480552023498570398(6, Vector4(1 / SYMETRYBUFFERSIZE.x, 1 / SYMETRYBUFFERSIZE.y, 0, 0))
		_CScript.S089301670716120038480552023498570398(7, CurrentFocaleX4)
		_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
		_CScript.S0891183274272391766701500234985703984(1, PrevZRENDER)
		_CScript.S0891183274272391766701500234985703984(2, VFRENDER)
		_CScript.S0891183274272391766701500234985703984(3, PREV_AA_HISTORY)

		local CamMat2 = PreviousCam:Clone()
		CamMat2.T = PreviousCam.T - CamMatS.T
		CamMat2.K = CamMat2.K * -1
		local CamMatInvers = _FFILocalFuncs[159](CamMat2)
		ProjM2.I.x = ProjM2.I.x * 0.5
		ProjM2.K.x = ProjM2.K.x * 0.5
		ProjM2.J.y = -ProjM2.J.y * 0.5
		ProjM2.K.y = -ProjM2.K.y * 0.5

		_CScript.S088718360999246473446838023498570398(0, _FFILocalFuncs[157](CamMatInvers, ProjM2))
		_CScript.S02071769971596940578820602349857039842514()
		_CScript.S0117110023938341411416670234985703(Vector4(-1, -1, 1, 1) * 150000, VECTORF_SHADER)
		_CScript.S02071769971596940578820602349857039842514()

		LoopX4 = LoopX4 - 1
		Viewport.y = Viewport.y + Viewport.w
		Viewport.w = Viewport.w * 2
		CurrentFocaleX4 = Vector4(0, 0, 1, 1)
	end

	_CScript.S00811662285112949213103702349857039842()
end

function COMPUTE_VF_PROJECTED_BAG(VIEWPORTBAG)
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	local PreviousDynamicOsampling = RL_GetPreviousDynamicOsampling()
	local PreviousViewportsCamera = RL_GetPreviousVPCamera()

	_CScript.S0167054426215364986506080234985703984251("Project Vector Flow")

	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsProbeLight and not IsSecondaryRendering and PreviousViewportsCamera[u] then
			COMPUTE_VF_PROJECTED(PreviousViewportsCamera[u], Camera, ProjM, VwprtInPixels, u, DynamicOsampling, PreviousDynamicOsampling, IsFullyInterpolated, Stereo_X4, V_BB)
		end
	end

	_CScript.S00811662285112949213103702349857039842()
end

function End()
	return
end
