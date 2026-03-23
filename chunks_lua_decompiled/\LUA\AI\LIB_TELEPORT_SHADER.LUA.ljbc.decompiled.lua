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

TeleportShaderTools = [[
float3 projectPointOnPlane( float3 myPoint, float3 planePoint, float3 planeNormal )
{
	float distPlane = dot(myPoint - planePoint, planeNormal);
	myPoint -= distPlane * planeNormal;
	return myPoint;
}

float3 intersectPlaneAndAxe( float3 axePoint, float3 axeDir, float3 planePoint, float3 planeNormal )
{
	return (dot(planeNormal, planePoint - axePoint) / (dot(planeNormal, axeDir) + 0.00001) ) * axeDir + axePoint;
}
]]
TeleportShader = _EngineFuncs[292]([[
		float4 camPos;
		if (input.InstanceID & 1) camPos = cameraTRight;  
		else camPos = cameraTLeft;

		float3 ray = normalize(WorldPos.xyz - camPos.xyz);
		uint RayCount = 5;

		float time = FBX_vector2.w;
		float width = 40;//FBX_vector3.w;
		float circleRadius = FBX_vector0.w;
		float finalInt = 0;
		float3 rightDir = FBX_vector2.xyz;
		float3 topDir = normalize(cross(FBX_vector1.xyz, FBX_vector2.xyz));
		float cylinderLength = FBX_vector1.w;
		float distFade = 0.5;

		float4 CC;
		float3 planeCenter = FBX_vector0.xyz - FBX_vector1.xyz * cylinderLength;
		float3 planePoint = intersectPlaneAndAxe(WorldPos.xyz, ray, planeCenter, FBX_vector1.xyz);
		float distToPP = distance(planePoint, planeCenter);
		float2 uv, duv;
		float timeFreq = 4;
		float spatialFreq = 2;
		uv.x = dot(planePoint - planeCenter, rightDir);
		uv.y = dot(planePoint - planeCenter, topDir);
		uv = uv * (0.4 / circleRadius) + 0.5;
		float3 normal0 = FETCH_B(tx0,uv * spatialFreq + timeFreq * time * float2(1,0.5)).xyz;
		float3 normal1 = FETCH_B(tx0,uv * spatialFreq + timeFreq * time * float2(-0.5,0.75)).xyz;
		normal0.xy = (normal0.xy * 2 - 1)*2;
		normal1.xy = (normal1.xy * 2 - 1)*2;
		float3 normal = normal0 + normal1;
		normal = normalize(normal);
		float3 reflect = -normalize(ray - normal *2* dot(ray,normal));
		float3 lightDir = float3(-0.5,-0.5,1);
		float fadeCirc = pow(saturate(1 - distToPP / circleRadius),2.0);
		CC.xyz = pow(abs(dot(reflect, lightDir)), 15) * (FBX_vector3.xyz + 0.3) * 0.17 * fadeCirc + fadeCirc * FBX_vector3.xyz * 0.05;


/*		float spatialFreq = 2.0;
		float timeFreq = 200;
		float waveAmplitude = 0.5 * 0.01;
		duv.x = cos(dot(uv, float2(10.7,7)) * spatialFreq + time * timeFreq) * waveAmplitude;
		duv.y = sin(dot(uv, float2(-5,16.6)) * spatialFreq + time * timeFreq) * waveAmplitude;
		duv.x += cos(dot(uv, float2(20.7,-11)) * spatialFreq + time * timeFreq) * waveAmplitude * 0.6;
		duv.y += sin(dot(uv, float2(13,26.6)) * spatialFreq + time * timeFreq) * waveAmplitude * 0.6;
		float distToPP = distance(planePoint, planeCenter);
		CC.xyz = FETCH_B(tx0,uv + duv * 0.6).xyz * FETCH_B(tx0,uv + duv).xyz * FETCH_B(tx0,uv + duv*2.1).xyz;
		CC.xyz = pow(CC.xyz,0.6) * 0.05 * FBX_vector3.xyz * 2;*/

		CC.w = 1;
//		CC.xyz = lerp(float3(1,1,1)*0.0, CC.xyz, pow(saturate(1 - distToPP / circleRadius),2.0));

		float circleInt = max(width - abs(distToPP - circleRadius), 0) / width;
		circleInt = pow(circleInt*0.5,3)*0.5;
		CC.xyz = lerp(CC.xyz, FBX_vector3.xyz, circleInt * saturate(1-distFade));

		for (uint i = 0; i < RayCount; i++)
		{
			float depthI = frac(float(i)/float(RayCount) + time);
			float depth = lerp(depthI, pow(depthI,1), 0.9);
			float3 circleCenter = FBX_vector0.xyz - FBX_vector1.xyz * depth * cylinderLength;
			float3 projectedPoint = intersectPlaneAndAxe(WorldPos.xyz, ray, circleCenter, FBX_vector1.xyz);
			float distToPP = distance(projectedPoint, circleCenter);
			float circleInt = max(width - abs(distToPP - circleRadius), 0) / width;
			circleInt = pow(circleInt*0.5,3)*0.5;

			circleInt *= saturate(depthI*5);
			circleInt *= saturate((1-depthI)*20);
			circleInt *= saturate(1-depth*distFade);

			finalInt = max(finalInt, circleInt);
		}

		CC.xyz = lerp(CC.xyz, FBX_vector3.xyz, finalInt);
		CC.xyz *= FBX_vector3.w * 100;

	    // Opaque
//		CC.xyz *= CC.w;
		CC.w = 0;

		RETURN(CC);
]], TeleportShaderTools)
SimpleTestShader = _EngineFuncs[292]("\t\tRETURN(float4(0,0,0,1));\n")
Teleport_Media = nil

function PreloadTeleportShader()
	if this.TeleportShaderTexture ~= nil then
		TeleportTexture = _CScript.S04260337395015127791801002349857(this.TeleportShaderTexture)
	else
		TeleportTexture = _CScript.S04260337395015127791801002349857("./DATA/Assets/fx/glow-lazers.tga")
	end
end

function SetTeleportShader()
	Teleport_Media = this.SceneMediaIndex
	Teleport_ObjIndex = _EngineFuncs[272](this.SceneMediaIndex, this.TeleportShaderObject)
	Teleport_AnimSpeed = -0.025
	local radius = 300
	local depth = 2000
	local circleWidth = 40
	local color = this.TeleportShaderColor or Vector4(0, 0.8, 1, 1)

	_CScript.S08620667089072943714790102349857039842514632527(Teleport_Media, Teleport_ObjIndex, TeleportShader, Shader_Transp)
	_FFILocalFuncs[105](Teleport_Media, Teleport_ObjIndex, 2)
	_CScript.S079117637734994658582474023498570398425146(Teleport_Media)
	_CScript.S09141530780898188106153502349857039842514632(Teleport_Media, Teleport_ObjIndex, 0, 0, TeleportTexture)

	position = _EngineFuncs[285](Teleport_Media, Teleport_ObjIndex)
	local circleCenter = position.T:Clone()
	circleCenter.w = radius
	local circleNormal = position.K:Normalize()
	circleNormal.w = depth
	Teleport_Right = position.I:Normalize()
	Teleport_Right.w = _CScript.S09231836102136961342571202349857039() * 0.001 * Teleport_AnimSpeed % 100
	Teleport_Col = color
	Teleport_Col.w = TONEMAP_GetFixedStat()

	_FFILocalFuncs[213](Teleport_Media, Teleport_ObjIndex, 0, circleCenter)
	_FFILocalFuncs[213](Teleport_Media, Teleport_ObjIndex, 1, circleNormal)
	_FFILocalFuncs[213](Teleport_Media, Teleport_ObjIndex, 2, Teleport_Right)
	_FFILocalFuncs[213](Teleport_Media, Teleport_ObjIndex, 3, Teleport_Col)
end

function UpdateTeleportShader()
	if Teleport_Media ~= nil then
		Teleport_Right.w = _CScript.S09231836102136961342571202349857039() * 0.001 * Teleport_AnimSpeed % 100
		Teleport_Col.w = TONEMAP_GetFixedStat()

		_FFILocalFuncs[213](Teleport_Media, Teleport_ObjIndex, 2, Teleport_Right)
		_FFILocalFuncs[213](Teleport_Media, Teleport_ObjIndex, 3, Teleport_Col)
	end
end

LIB_AddToPreload(PreloadTeleportShader)
LIB_AddToUpdate(UpdateTeleportShader)
LIB_AddToInit(SetTeleportShader)
