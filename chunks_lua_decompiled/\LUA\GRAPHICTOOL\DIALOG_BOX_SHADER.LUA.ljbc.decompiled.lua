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

dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

ShaderColor = _EngineFuncs[292]("\t RETURN(vector0);\n\t ", DIALOG_HEADER)
ShaderColorBorderFade = _EngineFuncs[292]([[
	float4 C = vector0;
	// Border fade
	if (vector5.y>0)
	{
		float2 r = saturate((1 - abs(TexCoord.xy - 0.5) * 2.0f) * vector5.y);
		C.w *= r.x * r.y;
	}
	RETURN(C);
	]], DIALOG_HEADER)
ShaderColorPow = _EngineFuncs[292]("\t RETURN(pow(vector0, 2.2));\n\t ", DIALOG_HEADER)
LaserShader = _EngineFuncs[292]([[
	float4 mycolor = FETCH_B(tx0,TexCoord);
	mycolor.a = mycolor.r;
	float distFactor = saturate( 1 - distance(TexCoord.xy, float2(0.75,0.5)) );
	mycolor.xyz *= 1 + vector0.x * distFactor;
	RETURN(pow(mycolor,2.2));
]])
ShaderCopyMesh3D = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx8,TargetCoord * vector0.xy);
//	C.xw += 0.5;
	RETURN(C);
]])
ShaderCopyMesh3D2 = _EngineFuncs[292]("\tfloat4 C = FETCH_B(tx0,TexCoord);\n\tRETURN(C);\n")
FontLaserShader = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	float noiseScale = 1;
	float noise = FETCH_B(tx1,TexCoord.xy * float2(noiseScale * 0.05, noiseScale*0.5)).x;
	noise = (noise * 2.0f - 1.0f) * 0.1;
	float burn;
	if (TexCoord2.y < vector3.x + noise)
	{
		burn = vector2.x;
	}
	else if (TexCoord2.y < vector3.y + noise)
	{
		burn = vector2.y;
	}
	else
	{
		burn = vector2.z;
	}

#define BS 4
	float Border = 1-clamp(pow(C.g/BS-0.5,6),0,1);
	float BorderA = 1-clamp(pow(C.g/BS-0.8,6),0,1);
	C.a = C.r;
	C.rgb = C.a-Border * (1.0 - 1.5 * saturate(burn-1));
	C.a = saturate(C.a + BorderA*20);
	C.rgba *= vector0.rgba;
	C.rgb *= burn;
	C.a *= saturate(burn);
	C.rgb = pow(clamp(C.bgr,0,1),2.2);
	

	RETURN(C);
	//RETURN(clamp(C,0,1));
]], DIALOG_HEADER)
ShaderMesh3DBody = [[
	float4 albedo = FETCH_B(tx0,TexCoord) * vector1.xyzw;
	float4 prender = FETCH_B(tx2,TexCoord);

	float3 camPos;
	if (input.InstanceID & 1) camPos = cameraTRight;
	else camPos = cameraTLeft;

	float3 normale = 0;
	if (((length(ddx( TexCoord ))*length(ddy( TexCoord )))*100000000)<1)
		normale = PosNormale;
	else
	{
		float3 EyeDir = WorldPos.xyz - camPos;
		EyeDir = -normalize(EyeDir);
		float3x3 M = cotangent_frame( PosNormale, -EyeDir, TexCoord , 1);
		normale = normalize(mul(((FETCH_B(tx1,TexCoord)).xyz - 0.5)* float3(2.0,-2,2),M));
	}

	#ifdef OVERRIDE_ALBEDO_PRENDER
		ApplySkin(albedo, prender, TexCoord2);
	#endif

	albedo *= 1.0-FBX_vector0;
	albedo += FBX_vector1;

	prender *= 1.0-FBX_vector2;
	prender += FBX_vector3;

	float3 lightDir = normalize(vector0.xyz);
	float3 lightCol = 10.0f * vector0.w;

	// Diffuse lighting.
	float3 diffuse = pow((dot(normale, lightDir) * 0.5 + 0.5),4) * lightCol;
	diffuse += vector2.xyz;

	// Specular lighting.
	float3 Eye = normalize(WorldPos.xyz-camPos);
	float3 SPEC_PosNormaleMap = -normalize(Eye - normale * 2.0f*dot(Eye,normale));
	float LightSpec = max(dot(SPEC_PosNormaleMap,lightDir),0);

	float SMOOTHNESS = pow(1-prender.y,2);
	float specPower = exp2(10 * SMOOTHNESS + 1.528766f);
	float3 Reflexion = (0.086 * specPower + 0.25) * exp2(specPower * LightSpec - specPower);

	Reflexion += FETCH3LOD_B(Cub0,-SPEC_PosNormaleMap,max( (1- SMOOTHNESS) *10.0,0)).xyz * 0.6;

	float METALNESS = prender.x;
	diffuse = diffuse * max((1-METALNESS),0);
	float3 specular = max(lerp(Reflexion*0.125 , Reflexion*albedo.xyz, METALNESS ),0) * lightCol;

	float4 result = float4(albedo.xyz * diffuse + specular + albedo.xyz * prender.w * 0.1,vector1.w);
	float contrast = vector2.w;
	float lum = saturate(dot(result, 0.3333f)) + 0.001f;
	float wantedLum = saturate((lum - 0.5) * contrast + 0.5);
	result.xyz *= wantedLum / lum;

	result.xyz = pow(result.xyz,2.2);

	float Disapear = clamp(1-vector7.y,0,1);
	result.a *= clamp(Disapear*2-0.5,0,1);

	RETURN(result);
]]
ShaderMesh3D = _EngineFuncs[292](ShaderMesh3DBody, BumpCalc)
ShaderMesh3D_Skin = _EngineFuncs[292](ShaderMesh3DBody, SKIN_SHADER .. BumpCalc)
ShaderFragment_Clip = [[
	/*
	if ((LocalPos.x < vector3.x) || (LocalPos.x > vector3.z))
		discard;
	if ((LocalPos.y < vector3.y) || (LocalPos.y > vector3.w))
		discard;
		*/
		
	float alphamul = 1;
	if (LocalPos.x < vector3.x)
		alphamul *= max(0,1 - (vector3.x - LocalPos.x) / 20);
	else if (LocalPos.x > vector3.z)
		alphamul *= max(0, 1 - (LocalPos.x - vector3.z) / 20);

	if (LocalPos.y < vector3.y)
		alphamul *= max(0,1 - (vector3.y - LocalPos.y) / 20);
	else if (LocalPos.y > vector3.w)
		alphamul *= max(0, 1 - (LocalPos.y - vector3.w) / 20);

	if (alphamul == 0)
		discard;
]]
DefaultShaderFont = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
#define BS 0.5
	float Border = 1-clamp(pow(C.g*BS-0.75,4),0,1);
	C.a = C.r;
	C.rgb = C.a-Border*1.0;
	C.a += Border;
	C *= vector0;
	C.rgb = saturate(C.rgb);
	C.rgb *= C.rgb;
	RETURN(C);
	]], DIALOG_HEADER)
ShaderFontClip = _EngineFuncs[292](ShaderFragment_Clip .. [[
	float4 C = FETCH_B(tx0,TexCoord);
#define BS 0.5
	float Border = 1-clamp(pow(C.g*BS-0.75,4),0,1);
	C.a = C.r;
	C.rgb = C.a-Border*1.0;
	C.a += Border;
	C *= vector0;
	C.rgb = saturate(C.rgb);
	C.rgb *= C.rgb;
	C.a *= alphamul;
	RETURN(C);
	]], DIALOG_HEADER)
ShaderFontNoOutline = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	C.a = C.r;
	C.rgb = C.a;
	C *= vector0;
	RETURN(pow(C,2.2));
	]], DIALOG_HEADER)
ShaderImage = _EngineFuncs[292]([[
	float4 C = FETCHCLAMP_B(tx0,TexCoord)*vector0;
	// Border fade
	if (vector5.y>0)
	{
		float2 r = saturate((1 - abs(TexCoord.xy - 0.5) * 2.0f) * vector5.y);
		C.w *= r.x * r.y;
	}

	RETURN(C);
	]], DIALOG_HEADER)
ShaderImageClip = _EngineFuncs[292](ShaderFragment_Clip .. [[
	float4 C = FETCHCLAMP_B(tx0,TexCoord)*vector0;
	C.a *= alphamul;

	// Border fade
	if (vector5.y>0)
	{
		float2 r = saturate((1 - abs(TexCoord.xy - 0.5) * 2.0f) * vector5.y);
		C.w *= r.x * r.y;
	}

	RETURN(C);
	]], DIALOG_HEADER)
ShaderImagePow = _EngineFuncs[292]([[
	float4 C = FETCHCLAMP_B(tx0,TexCoord)*vector0;

	// Border fade
	if (vector5.y>0)
	{
		float2 r = saturate((1 - abs(TexCoord.xy - 0.5) * 2.0f) * vector5.y);
		C.w *= r.x * r.y;
	}

	RETURN(pow(C,2.2));
	]], DIALOG_HEADER)
ShaderImagePowBW = _EngineFuncs[292]([[
	float4 C = FETCHCLAMP_B(tx0,TexCoord)*vector0;
	float bw = 0.21 * C.z + 0.72 * C.y + 0.07 * C.x;
	float4 CBW = float4(bw,bw,bw,C.a);
	C = (CBW * vector5.x) + (C * (1-vector5.x));

	// Border fade
	if (vector5.y>0)
	{
		float2 r = saturate((1 - abs(TexCoord.xy - 0.5) * 2.0f) * vector5.y);
		C.w *= r.x * r.y;
	}

	RETURN(pow(C,2.2));
	]], DIALOG_HEADER)
ShaderImageClipPow = _EngineFuncs[292](ShaderFragment_Clip .. [[
	float4 C = FETCHCLAMP_B(tx0,TexCoord)*vector0;
	C.a *= alphamul;

	// Border fade
	if (vector5.y>0)
	{
		float2 r = saturate((1 - abs(TexCoord.xy - 0.5) * 2.0f) * vector5.y);
		C.w *= r.x * r.y;
	}

	RETURN(pow(C,2.2));
	]], DIALOG_HEADER)
ShaderImageStereo = _EngineFuncs[292]([[
	float2 TC = TexCoord;
	TC.x *= 0.5;
	if  (!(input.InstanceID & 1)) TC.x += 0.5;
	float4 CL = FETCH_B(tx0,TC);
	RETURN(pow(CL*vector0,2.2) );
	]], DIALOG_HEADER)
ShaderImageStereoClip = _EngineFuncs[292](ShaderFragment_Clip .. [[
	float2 TC = TexCoord;
	TC.x *= 0.5;
	if  (!(input.InstanceID & 1)) TC.x += 0.5;
	float4 CL = FETCH_B(tx0,TC);
	CL *= vector0;
	CL.a *= alphamul;
	RETURN(pow(CL,2.2) );
	]], DIALOG_HEADER)
ShaderImageStereo2TX = _EngineFuncs[292]([[
	float2 TC = TexCoord;
	float4 CL;
	if (input.InstanceID & 1) 
		CL = FETCH_B(tx1,TC);
	else
		CL = FETCH_B(tx0,TC);
	RETURN(pow(CL*vector0,2.2) );
	]], DIALOG_HEADER)
ShaderImageStereo2TXClip = _EngineFuncs[292](ShaderFragment_Clip .. [[
	float2 TC = TexCoord;
	float4 CL;
	if (input.InstanceID & 1) 
		CL = FETCH_B(tx1,TC);
	else
		CL = FETCH_B(tx0,TC);
	CL*=vector0;
	CL.a *= alphamul;
	RETURN(pow(CL,2.2) );
	]], DIALOG_HEADER)
ShaderCursor = _EngineFuncs[292]([[
	float2 TC = abs(TexCoord * 2 - 1);
	if (length(TC) > 1) discard;
	if (length(TC) < 0.8) discard;
 	RETURN(vector0);
	]], DIALOG_HEADER)
ShaderCursorCross = _EngineFuncs[292]([[
	float2 TC = abs(TexCoord * 2 - 1);
	float l = length(TC);
	if (l > 1) discard;
	if (l < 0.8 && min(TC.x,TC.y) > 0.0625) discard;
 	RETURN(vector0 * l);
	]], DIALOG_HEADER)
ShaderCursorTouch = _EngineFuncs[292]([[
	float2 TC = abs(TexCoord * 2 - 1);
	float LTC = clamp((length(TC) - 0.1) * (10/9),0,1);
	if (LTC >= 1) discard;
	if (LTC <= 0.0) discard;
	float4 R = vector0*pow(abs(sin(LTC*3.1415927*4+vector1.x*0.01)),4)*sin(LTC*3.1415927);
	 RETURN(R);
	 ]], DIALOG_HEADER)
ShaderClear = _EngineFuncs[292]([[
	float4 R = float4(0,0,0,0);
	//discard;
	R .a = min(vector5.x*2,0.98);
	RETURN(R);
	]])
ShaderBackBaseString = [[
	float2 TxCrd =  TexCoord;
	//TxCrd.x = max(TxCrd.x,0.5);
	float2 DistanceToBorder_1 = clamp(1-abs(TxCrd-0.5) * 2,0,1);
	float DistanceToBorder = 0.0;
	float BORDERRADIUS = vector1.x;
	float4 INNERCOLOR = vector0;
	float4 BORDERCOLOR = vector2;
	INNERCOLOR.a = clamp(INNERCOLOR.a,0,1);
	BORDERCOLOR.a = clamp(BORDERCOLOR.a,0,1);
	DistanceToBorder_1 	= float2(DistanceToBorder_1.x/length(ddx( TxCrd.x )  ),DistanceToBorder_1.y/length(ddy( TxCrd.y )));
	DistanceToBorder_1 = min(DistanceToBorder_1*0.5/BORDERRADIUS,1);
	float4 R = float4(TxCrd,0,0);
	DistanceToBorder = 1-length(1-DistanceToBorder_1);
	if (DistanceToBorder<0) discard;
	DistanceToBorder *= 0.5*BORDERRADIUS / 1;
	float4 RColor = 0;
	if (DistanceToBorder<2)
		RColor = float4(BORDERCOLOR.r,BORDERCOLOR.g,BORDERCOLOR.b,INNERCOLOR.a*DistanceToBorder);
	else
	{
		DistanceToBorder  = DistanceToBorder - 1;
		DistanceToBorder = 1-clamp((1-DistanceToBorder),0,1);
		RColor = lerp(BORDERCOLOR,INNERCOLOR,INNERCOLOR.a*DistanceToBorder);
	}
	RETURN(pow(RColor.bgra,2.2));
]]
ShaderBack = _EngineFuncs[292](ShaderBackBaseString, DIALOG_HEADER)
ShaderBackClip = _EngineFuncs[292](ShaderFragment_Clip .. ShaderBackBaseString, DIALOG_HEADER)
ShaderBackInterneClip = _EngineFuncs[292]("\tif ((LocalPos.x > vector4.x) && (LocalPos.x < vector4.z) && (LocalPos.y > vector4.y) && (LocalPos.y < vector4.w))\n\t\tdiscard;\n\t" .. ShaderBackBaseString, DIALOG_HEADER)
