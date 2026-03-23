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
dofile(".\\LUA\\TOOLS.LUA")

BUTTON_TEST_1 = {
	Digging = true,
	SceneStr = "./data/assets/art_test/environement_dev/test_assets_3ddecals/patch_03/crater_02/crater_02.fbx",
	ZOffset = 0,
	ZScale = 1,
	Lvl = 1
}
BUTTON_TEST_2 = {
	Digging = false,
	SceneStr = "./data/assets/art_test/environement_dev/test_assets_3ddecals/patch_06/grass_01.fbx",
	ZOffset = 0,
	ZScale = 0.5,
	Lvl = 2
}
ENABLE_DECALS3D = true
RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
ZBOXEBAG_RENDER = _CScript.S0425050575272361228949370234985703984251463("ZBOXES RENDER.BAG")

_CScript.S00351648439434560188607502349857039(ZBOXEBAG_RENDER, true)

GRES = 256
RRR0_TMP = _CScript.S04260337395015127791801002349857("W:" .. GRES .. " H:" .. GRES .. " B:4 T:3 Z:1 M:1 S:1 [ZBOXES__ __ZNTMP] VOID")
ZBOXES = {}
local NormaleMacro = [[
		float3 NormalMapFetch = (FETCH_B(tx1,TexCoord).xyz - 0.5)*float3(2.0,-2,2) ;
		// Philippe avoid close to camera bug	
		if ((length(ddx( TexCoord ))*length(ddy( TexCoord ))) == 0)
			NormalMapFetch.xyz = PosNormale;
		else 
		{
			float3 EyeDir = WorldPos.xyz - vector5.xyz;
			EyeDir = -normalize(EyeDir);
			float3x3 M = cotangent_frame( PosNormale, -EyeDir, TexCoord , 1);
			NormalMapFetch.xyz = normalize(mul(NormalMapFetch,M));
		}
]]
local RotateFunction = [[
    float4 ExtractFrom2Edges(float3 Src, float3 Dst)
    {
        float4 me = 1;
        me.xyz = cross(Dst,Src).xyz;
        if (length(me) > 0.0)
        {
            me.w = length(Dst)*length(Src) + dot(Src,Dst);
            me = normalize(me);
        }
        else 
			me = float4(0,0,0,1) ;
		return me;
    }
	float3 RotateNormale(float3 RefAxis,float3 Axis,float3 p1 /* -> Aka normale to turn */)
	{
		float4 Q;
		Q = ExtractFrom2Edges(Axis,RefAxis);
	
        float4 p2;
        p2.x = Q.w*Q.w*p1.x + 2 * Q.y*Q.w*p1.z - 2 * Q.z*Q.w*p1.y + Q.x*Q.x*p1.x + 2 * Q.y*Q.x*p1.y + 2 * Q.z*Q.x*p1.z - Q.z*Q.z*p1.x - Q.y*Q.y*p1.x;
        p2.y = 2 * Q.x*Q.y*p1.x + Q.y*Q.y*p1.y + 2 * Q.z*Q.y*p1.z + 2 * Q.w*Q.z*p1.x - Q.z*Q.z*p1.y + Q.w*Q.w*p1.y - 2 * Q.x*Q.w*p1.z - Q.x*Q.x*p1.y;
        p2.z = 2 * Q.x*Q.z*p1.x + 2 *Q.y*Q.z*p1.y + Q.z*Q.z*p1.z - 2 * Q.w*Q.y*p1.x - Q.y*Q.y*p1.z + 2 * Q.w*Q.x*p1.y - Q.x*Q.x*p1.z + Q.w*Q.w*p1.z;
        p2.w = 1.0f;
        return p2;
	}
]]
local MRT_STRUCT_PREC = [[
 
#undef RETURN_TYPE
struct RT__ {
	float4 normale,albedo,lightcoef;
};
#define RETURN_TYPE RT__
]]
MyShaderPostT = _EngineFuncs[292]([[
	float4 R = FETCHCLAMP_P(tx0,TexCoord);
#define Offst  0.028
	float R2 = FETCHCLAMP_P(tx0,TexCoord+float2(0,Offst)).w;
	float R3 = FETCHCLAMP_P(tx0,TexCoord+float2(Offst,0)).w;
	float R4 = FETCHCLAMP_P(tx0,TexCoord-float2(0,Offst)).w;
	float R5 = FETCHCLAMP_P(tx0,TexCoord-float2(Offst,0)).w;
	float Mi = min(R.w,min(min(R2,R3),min(R4,R5)));
	float Ma = max(R.w,max(max(R2,R3),max(R4,R5)));
	Mi = 1-clamp((Ma-Mi) * 10 - 1.1,0,1);
	float DT0 = clamp(10*(1-length(2*TexCoord.xy-1)),0,1);
	DT0 = 1;
	R.z *= Mi*DT0;
	RETURN(R);
]])
MyShaderZPassLight = _EngineFuncs[292]([[
	RETURN_TYPE Color;
	float2 MM = (float2)TargetCoord;
	Color.normale.w = -ScreenPos.z - 0.05*0 ;
	]] .. NormaleMacro .. [[
	Color.normale.xyz = NormalMapFetch.xyz;
//	Color.normale.xyz = PosNormale.xyz;
	Color.normale.xyz = Color.normale.xyz * 0.5 + 0.5;
	Color.lightcoef = FETCH_B(tx2,TexCoord);// * vector0 +  vector1;
	Color.lightcoef.w *= 0.25;
	
	
	Color.albedo = FETCH_B(tx0,TexCoord);
	if (Color.albedo.a < 0.5 ) discard;
	Color.albedo.a = 1;
	RETURN(Color);
]], BumpCalc .. MRT_STRUCT_PREC)
MyShaderColor = _EngineFuncs[292]("\tRETURN(float4(0,0,0,-10000));\n")
ShaderOpaque = _EngineFuncs[292]([[
	RETURN_TYPE MRTV;
	MRTV.albedo = FETCH_B(tx0,TexCoord);
	//MRTV.albedo = FETCH_B(tx0,TexCoord).bgra * 1.5;	MRTV.albedo.r *= 0.5;
	float Z = rcp(ScreenPos.z);
	MRTV.z = Z;
	MRTV.normale = 0;
	]] .. NormaleMacro .. [[
	float2 UVDecal = (mul(m2,WorldPos)*0.5+0.5).xy;
	float4 PREV_albedo = FETCH_B(tx4,UVDecal);
	if (PREV_albedo.a<0.99) discard;
	float4 PREV_Prender = FETCH_B(tx5,UVDecal);
	float4 NormalMapFetchBack = FETCHLOD_B(tx3,UVDecal,MRTV.albedo.a*8);
	NormalMapFetchBack.xyz = NormalMapFetchBack.xyz * 2 - 1;
	//NormalMapFetchBack.z= sqrt(1.0-dot(NormalMapFetchBack.xy,NormalMapFetchBack.xy))*sign(NormalMapFetchBack.z);
	
	NormalMapFetchBack.xyz = NormalMapFetchBack.xyz * 0.5 + 0.5;
//DispMat
	float Depth = -(dot(WorldPos.xyz-vector5.xyz,vector4.xyz)+(NormalMapFetchBack.w*vector4.w));
	float Mul = pow(clamp(abs((Depth * rcp(vector6.x))),0,1),1);
	Mul = MRTV.albedo.a;
	//
	
	//Mul = 1;
	
	MRTV.albedo *= 1.0-FBX_vector0;
	MRTV.albedo += FBX_vector1;
	
	NormalMapFetch.z = NormalMapFetch.z * vector6.w;
	NormalMapFetch = RotateNormale(vector4,NormalMapFetch,NormalMapFetchBack.xyz * 2 - 1);
	
	MRTV.normale.xyz = NormalMapFetch.xyz * 0.5 + 0.5;
	MRTV.lightcoef =   FETCH_B(tx2,TexCoord);
	
	MRTV.lightcoef *= 1.0-FBX_vector2;
	MRTV.lightcoef += FBX_vector3;
	
	
	MRTV.Wpeed = WorldSpeed;
	
	//MRTV.albedo = (MRTV.albedo + 1 ) * 0.5;
	MRTV.albedo = lerp(PREV_albedo,MRTV.albedo,Mul);
	MRTV.lightcoef = lerp(PREV_Prender,MRTV.lightcoef,Mul);
	MRTV.lightcoef = lerp(PREV_Prender,MRTV.lightcoef,Mul);
	MRTV.normale.xyz = lerp(NormalMapFetchBack.xyz,MRTV.normale.xyz,Mul);
	
	
	RETURN(MRTV);
]], MRT_STRUCT .. BumpCalc .. RotateFunction)
ShaderOpaquePush = _EngineFuncs[292]("\tif (LOAD(tx7,TargetCoord).x != vector7.x) discard;\n\tRETURN(0);\n")
MyShaderZCopy = _EngineFuncs[292]("\tRETURN(vector7.x);\n")
DontSkip = 100

function RenderWired(Shader)
	_CScript.S02071769971596940578820602349857039842514()

	for key, ZB2U in pairs(ZBOXES) do
		_FFILocalFuncs[172](false, false, 8)
		_EngineFuncs[324](ZB2U.Tex[1], ZB2U.DispMat)
		_FFILocalFuncs[95](ZB2U.Scene, Shader)
	end

	_EngineFuncs[324]()
end

function RenderBV(mode, Render_Occluders)
	local SectorI = 0

	for key, ZB2U in pairs(ZBOXES) do
		if not Render_Occluders then
			_EngineFuncs[277](ZB2U.Scene, Matrix())
		else
			if _CScript.S08770844876209257382402902349857039(VISIBILITY_ZBOXES, SectorI, 1) then
				_EngineFuncs[277](ZB2U.Scene, Matrix())
			end

			SectorI = SectorI + 1
		end
	end
end

ZRENDER_REF = {}

function RenderOccluders(Channel)
	return
end

function Render(ShaderToUSe, DrawOcclusionIndex)
	if not ENABLE_DECALS3D then
		return
	end

	local L = _EngineFuncs[467]()
	local V = _FFILocalFuncs[175]()
	local Z = _CScript.S0105070095851617249921360234985703984251463252()
	local P = _FFILocalFuncs[180]()
	local C = _FFILocalFuncs[182]()
	local W = _FFILocalFuncs[179]()

	if #L > 2 and ShaderToUSe ~= MyShaderZPassLight then
		ShaderToUSe = ShaderOpaque
	end

	_CScript.S07380971227376869513807302349857039(16, "Decals 3D")

	local ZInverted = _CScript.S02190284854836588532901002349857039842514()
	local HideC, HideA = _EngineFuncs[330]()
	local ZSize = _CScript.S043300792042873622743434023498570(L[1])
	local Hash = ZSize.x * 16384 + ZSize.y

	if ZRENDER_REF[Hash] == nil then
		ZRENDER_REF[Hash] = _CScript.S0425050575272361228949370234985703984251463("W:" .. ZSize.x .. " H:" .. ZSize.y .. "B:1 T:4 Z:0 S:1 M:0 [ZRENDER 4 ZBOXES] VOID")
	end

	local IsDirectLigth = P.T.w == 1 and ZSize.x <= 1024 and HideC

	if firstPass then
		ZBUFINDEX = 0
		firstPass = nil
	end

	_CScript.S02071769971596940578820602349857039842514()

	local SectorI = 0
	local Numb = _CScript.S002917129185647812613225023498570(ZBOXEBAG_RENDER)

	for ui = 1, Numb do
		local iMat, DispMat, DiggMat, Ref, MatT, Scene, Tex1, Tex2, Tex3, ZScale, Lvl, Digging = _EngineFuncs[389](ZBOXEBAG_RENDER, ui - 1)

		if DrawOcclusionIndex then
			if _CScript.S08770844876209257382402902349857039(VISIBILITY_ZBOXES, SectorI, DrawOcclusionIndex) then
				Lvl = 100000
			end

			SectorI = SectorI + 1
		end

		if Lvl < DontSkip then
			_FFILocalFuncs[172](false, false, 8)
			_EngineFuncs[324](Tex1, DispMat)
			_CScript.S088718360999246473446838023498570398(2, iMat)
			_CScript.S0891183274272391766701500234985703984(3, Tex1)
			_CScript.S0891183274272391766701500234985703984(4, Tex2)
			_CScript.S0891183274272391766701500234985703984(5, Tex3)
			_CScript.S089301670716120038480552023498570398(4, Ref)
			_CScript.S089301670716120038480552023498570398(5, MatT)
			_CScript.S089301670716120038480552023498570398(6, Vector4(20, 0, 0, 0.5 / ZScale))

			if Digging then
				ZBUFINDEX = ZBUFINDEX + 2
				local UnicV = ZBUFINDEX / 256

				_CScript.S089301670716120038480552023498570398(7, Vector4(UnicV, UnicV, UnicV, UnicV))
				_FFILocalFuncs[178](ZRENDER_REF[Hash])
				_CScript.S01541255087485613657120902349857039842514632527848(Z)
				_CScript.S02081439170481309821005802349857039842514(false, false)
				_FFILocalFuncs[176](V)
				_FFILocalFuncs[174]()

				if _CScript.S0409160190479558369058190234985703984251(DiggMat * 1.02, C.T) then
					DiggMat = DiggMat * 1.02
				end

				if not IsDirectLigth and _CScript.S0409160190479558369058190234985703984251(DiggMat, C.T) then
					_FFILocalFuncs[173](false, true, not ZInverted)
					_CScript.S00710207675048437432248402349(DiggMat * -1, MyShaderZCopy)
				else
					_FFILocalFuncs[173](false, true, ZInverted)
					_CScript.S00710207675048437432248402349(DiggMat, MyShaderZCopy)
				end

				_CScript.S02081439170481309821005802349857039842514(HideC, HideA)
				_EngineFuncs[468](L)
				_CScript.S01541255087485613657120902349857039842514632527848(Z)
				_FFILocalFuncs[172](true, false, 8)
				_FFILocalFuncs[176](V)
				_FFILocalFuncs[173](true, false, ZInverted)
				_CScript.S0891183274272391766701500234985703984(7, ZRENDER_REF[Hash])
				_FFILocalFuncs[95](Scene, ShaderOpaquePush)
				_EngineFuncs[468](L)
				_FFILocalFuncs[176](V)
				_CScript.S01541255087485613657120902349857039842514632527848(Z)
				_FFILocalFuncs[173](true, true, ZInverted)
			else
				_FFILocalFuncs[172](true, false, 8)
			end

			_FFILocalFuncs[95](Scene, ShaderToUSe)
		end
	end

	_EngineFuncs[324]()
	_FFILocalFuncs[172](true, false, 0)
	_CScript.S0740123054989234860206930234985703(16)
end

function Update(HeadMat, Enable, DrawDebug)
	ENABLE_DECALS3D = Enable
	firstPass = true
	NeedUpdate = NeedUpdate or 0
	local DestructT = {}
	local MusTR = false
	local Numb = _CScript.S002917129185647812613225023498570(ZBOXEBAG_DESTRUCTION)

	for ui = 1, Numb do
		UNICNUM = _EngineFuncs[389](ZBOXEBAG_DESTRUCTION, ui - 1)
		DestructT[UNICNUM] = true
		MusTR = true
	end

	if MusTR then
		ZBOXES2 = {}

		for key, TheZB in pairs(ZBOXES) do
			if DestructT[TheZB.UNICNUM] then
				_EngineFuncs[296](TheZB.Scene)
				_EngineFuncs[296](TheZB.Tex[1])
				_EngineFuncs[296](TheZB.Tex[2])
				_EngineFuncs[296](TheZB.Tex[3])
			else
				ZBOXES2[#ZBOXES2 + 1] = TheZB
			end
		end

		ZBOXES = ZBOXES2
		ZBOXES2 = nil
	end

	if _CScript.S0421012323750561136601410234985703984251463() then
		_CScript.S0037115301515475976860730234(ZBOXEBAG_CREATION)

		local Numb = _CScript.S002917129185647812613225023498570(ZBOXEBAG_CREATION)

		for ui = 1, Numb do
			local Lvl, SceneName, ZScale, ZOffset, Digging, DecalMatrix, UNICNUM = _EngineFuncs[389](ZBOXEBAG_CREATION, ui - 1)

			if DecalMatrix then
				ZBox2Crt = {}
				local FBXMATRIX = DecalMatrix * 1
				FBXMATRIX.T = DecalMatrix.T * 1
				FBXMATRIX.K = FBXMATRIX.K * 1
				FBXMATRIX = FBXMATRIX * 2
				ZBox2Crt.Lvl = Lvl
				ZBox2Crt.ZScale = ZScale
				ZBox2Crt.ZOffset = ZOffset
				ZBox2Crt.Digging = Digging
				ZBox2Crt.Scene = _CScript.S0425050575272361228949370234985703984251463(SceneName .. "[kjalkjlkj" .. tostring(UNICNUM or #ZBOXES) .. "]UNIC")
				ZBox2Crt.UNICNUM = UNICNUM

				_EngineFuncs[286](ZBox2Crt.Scene, FBXMATRIX)
				_FFILocalFuncs[84](ZBox2Crt.Scene, 8)
				_CScript.S081407207448478937743603023498570398(ZBox2Crt.Scene, DecalMatrix.K)
				_CScript.S08431272407465994956286902349857039842(ZBox2Crt.Scene)

				ZBox2Crt.Tex = {
					_CScript.S0425050575272361228949370234985703984251463("W:" .. GRES .. " H:" .. GRES .. " B:4 T:4 Z:0 M:1 S:1 [ZBOXES ZN " .. tostring(UNICNUM or #ZBOXES) .. "] VOID"),
					_CScript.S0425050575272361228949370234985703984251463("W:" .. GRES .. " H:" .. GRES .. " B:4 T:0 Z:0 M:1 S:1 [ZBOXES AL " .. tostring(UNICNUM or #ZBOXES) .. "] VOID"),
					_CScript.S0425050575272361228949370234985703984251463("W:" .. GRES .. " H:" .. GRES .. " B:4 T:0 Z:0 M:1 S:1 [ZBOXES PR " .. tostring(UNICNUM or #ZBOXES) .. "] VOID")
				}
				ZBox2Crt.Mat = DecalMatrix:Clone()
				ZBox2Crt.iMat = _FFILocalFuncs[159](DecalMatrix)
				ZBox2Crt.DispMat = ZBox2Crt.iMat:Clone()
				ZBox2Crt.DispMat.I.z = ZBox2Crt.Mat.K.x
				ZBox2Crt.DispMat.J.z = ZBox2Crt.Mat.K.y
				ZBox2Crt.DispMat.K.z = ZBox2Crt.Mat.K.z
				ZBox2Crt.DispMat.I.w = 1
				ZBox2Crt.DispMat.K.w = ZBox2Crt.ZScale
				ZBox2Crt.DispMat.J.w = ZBox2Crt.ZOffset * ZBox2Crt.ZScale
				ZBox2Crt.DispMat.T.w = 4
				ZBox2Crt.Ref = ZBox2Crt.Mat.J^ZBox2Crt.Mat.I

				ZBox2Crt.Ref:Normalize()

				ZBox2Crt.Ref.w = ZBox2Crt.Mat.K * ZBox2Crt.Ref * -1
				ZBox2Crt.DiggMat = ZBox2Crt.Mat * 0.7
				ZBox2Crt.DiggMat.K = ZBox2Crt.Mat.K * 0.95
				ZBOXES[#ZBOXES + 1] = ZBox2Crt
				NeedUpdate = 5
			end
		end
	end

	for key, TheZB in pairs(ZBOXES) do
		_CScript.S08431272407465994956286902349857039842(TheZB.Scene)
		_CScript.S0846143143819496137321380234985703984251463252784(TheZB.Scene)
	end

	if NeedUpdate > 0 then
		NeedUpdate = NeedUpdate - 1

		table.sort(ZBOXES, function (a, b)
			return a.Lvl < b.Lvl
		end)
		table.sort(ZBOXES, function (a, b)
			return a.Lvl < b.Lvl
		end)
		_CScript.S0874010673591921468288330234985703984(VISIBILITY_ZBOXES, 0)

		for key, TheZB in pairs(ZBOXES) do
			_FFILocalFuncs[178](RRR0_TMP)
			_FFILocalFuncs[200](true, true)
			_FFILocalFuncs[178](TheZB.Tex[2])
			_FFILocalFuncs[200](true, true)
			_FFILocalFuncs[178](TheZB.Tex[3])
			_FFILocalFuncs[200](true, true)
			_FFILocalFuncs[178](RRR0_TMP)
			_FFILocalFuncs[177](TheZB.Tex[2])
			_FFILocalFuncs[177](TheZB.Tex[3])
			_FFILocalFuncs[3](VISIBILITY_ZBOXES, TheZB.Mat, 0)
			_FFILocalFuncs[176]()
			_CScript.S02071769971596940578820602349857039842514()
			_CScript.S01241184565433540774304202349857039842514(false)
			_CScript.S0144022757359343881487210234985703984(_FFILocalFuncs[199](1, -1, 1), Matrix(), Matrix())
			_FFILocalFuncs[173](false, false, false)
			_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1), MyShaderColor)
			_CScript.S0144022757359343881487210234985703984(_FFILocalFuncs[199](1, -1, 1), TheZB.Mat, Matrix())
			_FFILocalFuncs[173](true, true, false)

			local KDir = TheZB.Mat.K:Clone()

			KDir:Normalize()
			_CScript.S089301670716120038480552023498570398(4, KDir)
			_CScript.S089301670716120038480552023498570398(6, Vector4(2, 1, 1, 1))

			DontSkip = TheZB.Lvl

			_EngineFuncs[357](RENDERLUA, "RENDER_WORLD", {
				MyShaderZPassLight
			}, nil, nil, true)

			DontSkip = 100

			_FFILocalFuncs[178](TheZB.Tex[1])
			_FFILocalFuncs[176]()
			_CScript.S02071769971596940578820602349857039842514()
			_CScript.S01241184565433540774304202349857039842514(false)
			_CScript.S0144022757359343881487210234985703984(_FFILocalFuncs[199](1, -1, 1), Matrix(), Matrix())
			_FFILocalFuncs[173](false, false, false)
			_CScript.S0891183274272391766701500234985703984(0, RRR0_TMP)
			_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1), MyShaderPostT)
		end
	end

	for key, ZB2U in pairs(ZRENDER_REF) do
		_FFILocalFuncs[178](ZB2U)
		_FFILocalFuncs[200](true, false)
	end

	local NoZBoxes = true

	for key, ZB2U in pairs(ZBOXES) do
		_EngineFuncs[391](ZBOXEBAG_RENDER, ZB2U.iMat, ZB2U.DispMat, ZB2U.DiggMat, ZB2U.Ref, ZB2U.Mat.T, ZB2U.Scene, ZB2U.Tex[1], ZB2U.Tex[2], ZB2U.Tex[3], ZB2U.ZScale, ZB2U.Lvl, ZB2U.Digging)

		NoZBoxes = false
	end

	_EngineFuncs[353](-1, 0, NoZBoxes)
	_FFILocalFuncs[178]()
end

function ZBDestroyWorld()
	for key, ZB2U in pairs(ZBOXES) do
		_EngineFuncs[296](ZB2U.Scene)
		_EngineFuncs[296](ZB2U.Tex[1])
		_EngineFuncs[296](ZB2U.Tex[2])
		_EngineFuncs[296](ZB2U.Tex[3])
	end

	_CScript.S0037115301515475976860730234(ZBOXEBAG_RENDER)
	_CScript.S0037115301515475976860730234(ZBOXEBAG_RENDER)
	_CScript.S0037115301515475976860730234(ZBOXEBAG_CREATION)
	_CScript.S0037115301515475976860730234(ZBOXEBAG_CREATION)
	_CScript.S0037115301515475976860730234(ZBOXEBAG_DESTRUCTION)
	_CScript.S0037115301515475976860730234(ZBOXEBAG_DESTRUCTION)

	ZBOXES = {}
end

_EngineFuncs[377](263, "ZBDestroyWorld")

function End()
	return
end
