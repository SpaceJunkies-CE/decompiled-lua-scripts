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

local Visor_RedPointWidth = 10
local Visor_RedCircleRadius = 200
local Visor_RedCircleWidth = 5
local Visor_RedIntensity = 4
VisorModeDefault = 1
VisorMode3Layers = 2
VisorMode2Layers = 3
LayerDist = {}
LayerScale = {}
LayerRot = {}
FirstLayerPos = Vector4(0, 0, 0)
LayerDist[1] = 50
LayerDist[2] = 100
LayerDist[3] = 10000
LayerScale[1] = 100
LayerScale[2] = 100
LayerScale[3] = 100
LayerRot[1] = 0
LayerRot[2] = 0
LayerRot[3] = 0
ScreenScale = 1
CurVisorMode = nil
ShaderTools = [[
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

float distAxeAndPoint(float3 myPoint, float3 axePoint, float3 axeDir)
{
	float3 m2a = axePoint - myPoint;
	return length(cross(axeDir,m2a)) / length(axeDir);
}

float2 ComputeLayerUV(float4 worldPos, float3 layerPoint, float3 ray, float3 canonDir, float3 visorPlaneI, float3 visorPlaneJ, float scale, float angle )
{
	// Layer 0
	float3 projPoint = intersectPlaneAndAxe( worldPos.xyz, ray, layerPoint, canonDir );
	float2 uv, uv2;
	uv.x = dot(projPoint - layerPoint, visorPlaneI);
	uv.y = dot(projPoint - layerPoint, visorPlaneJ);
	float s,c;
	sincos(angle * 3.14159265 * 2, s, c);
	uv2.x = uv.x * c + uv.y *s;
	uv2.y = uv.x * -s + uv.y *c;
	uv = (uv2 / scale) + 0.5;
	return uv;
}

float ComputeUVClamp(float2 uv)
{
	uv = abs(uv - 0.5);
	if (max(uv.x, uv.y) > 0.5) return 0.0f;
	return 1.0f;
}

]]
VisorShaderDefault = _EngineFuncs[292]([[
		float3 redPoint = FBX_vector0.xyz + FBX_vector2.xyz * FBX_vector3.z;
		float toneMapFactor = FBX_vector0.w;
		float3 visorPlaneI = FBX_vector1.xyz;
		float3 redDir = FBX_vector2.xyz;
		float3 visorPlaneJ = cross(visorPlaneI, redDir);
		float4 R = FETCH_B(tx0,TexCoord);
		R.xyz *= 0.5 * float3(0.5,0.6,1);
		R.a = 1;

		// Compute red point.
		float4 camPos;
		if (input.InstanceID & 1) camPos = cameraTRight;  
		else camPos = cameraTLeft;
		float3 ray = normalize(WorldPos.xyz - camPos.xyz);

		float l = length(ray);
		if (l > 0)
			ray /= l;
		float angleAtt = pow(abs(dot(ray,PosNormale)),4);
		R.xyz *= angleAtt;
		float3 projPoint = intersectPlaneAndAxe( WorldPos.xyz, ray, redPoint, redDir );
		float2 uv;
		uv.x = dot(projPoint - redPoint, visorPlaneI);
		uv.y = dot(projPoint - redPoint, visorPlaneJ);
		float redDist = length(uv);
		float scaleRed = FBX_vector3.z / 10000;
		float pointWidth = ]] .. Visor_RedPointWidth .. " * scaleRed;\n\t\tfloat circleradius = " .. Visor_RedCircleRadius .. " * scaleRed;\n\t\tfloat circleWidth =  " .. Visor_RedCircleWidth .. [[
 * scaleRed;
		float redInt = saturate(2 - (redDist / pointWidth)) * 2;
		redInt += saturate(2 - abs(redDist - circleradius) / circleWidth);
		if (dot(ray, FBX_vector2.xyz) < 0)
			redInt = 0;

		R.xyz += redInt * float3(0.2,0,0) * ]] .. Visor_RedIntensity .. [[
;
		R.xyz *= R.w * toneMapFactor ;
		R.w = 0;

		RETURN(R);
]], ShaderTools)
VisorShaderNoRedDot = _EngineFuncs[292]([[
		float toneMapFactor = FBX_vector0.w;
		float4 R = FETCH_B(tx0,TexCoord);
		R.xyz *= 0.15 * float3(0.5,0.6,1);
		R.a = 1;



		
		R.xyz *= R.w * toneMapFactor;
		R.w = 0;

		RETURN(R);
]], ShaderTools)
VisorShader3Layers = _EngineFuncs[292]([[
		float3 layerPoint0 = FBX_vector0.xyz + FBX_vector2.xyz * FBX_vector3.x;
		float3 layerPoint1 = FBX_vector0.xyz + FBX_vector2.xyz * FBX_vector3.y;
		float3 layerPoint2 = FBX_vector0.xyz + FBX_vector2.xyz * FBX_vector3.z;
		float toneMapFactor = FBX_vector0.w;
		float3 visorPlaneI = FBX_vector1.xyz;
		float3 redDir = FBX_vector2.xyz;
		float3 visorPlaneJ = cross(visorPlaneI, redDir);
		float4 R = FETCH_B(tx0,TexCoord);
		float layerAngle0 = frac(FBX_vector1.w);
		float layerScale0 = (FBX_vector1.w - layerAngle0) * 0.1;
		float layerAngle1 = frac(FBX_vector2.w);
		float layerScale1 = (FBX_vector2.w - layerAngle1) * 0.1;
		float layerAngle2 = frac(FBX_vector3.w);
		float layerScale2 = (FBX_vector3.w - layerAngle2) * 0.1;
		R.xyz *= 0.05 * float3(0.5,0.6,1);
		R.a = 1;

		// Compute ray vector.
		float4 camPos;
		if (input.InstanceID & 1) camPos = cameraTRight;  
		else camPos = cameraTLeft;
		float3 ray = normalize(WorldPos.xyz - camPos.xyz);

		float2 uv;
		float4 layerCol;
		float layerInt = 0.1;
		// Layer 0
		uv = ComputeLayerUV(WorldPos, layerPoint0, ray, redDir, visorPlaneI, visorPlaneJ, layerScale0, layerAngle0 );
		layerCol = FETCH_B(tx1,uv);
		R.xyz += layerCol.xyz * layerCol.w * layerInt * ComputeUVClamp(uv);
		// Layer 1
		uv = ComputeLayerUV(WorldPos, layerPoint1, ray, redDir, visorPlaneI, visorPlaneJ, layerScale1, layerAngle1 );
		layerCol = FETCH_B(tx2,uv);
		R.xyz += layerCol.xyz * layerCol.w * layerInt * ComputeUVClamp(uv);
		// Layer 2
		uv = ComputeLayerUV(WorldPos, layerPoint2, ray, redDir, visorPlaneI, visorPlaneJ, layerScale2, layerAngle2 );
		layerCol = FETCH_B(ParallaxMap,uv);
		R.xyz += layerCol.xyz * layerCol.w * layerInt * ComputeUVClamp(uv);

		R.xyz *= R.w;// * toneMapFactor;
		R.w = 0;

		RETURN(R);
]], ShaderTools)
VisorShader2Layers = _EngineFuncs[292]([[
		float3 visorPlaneI = FBX_vector1.xyz;
		float3 redDir = FBX_vector2.xyz;
		float3 visorPlaneJ = cross(visorPlaneI, redDir);
		float3 layerPoint0 = FBX_vector0.xyz + visorPlaneI * FBX_vector3.x + visorPlaneJ * FBX_vector3.y + redDir * FBX_vector3.z;
		float3 layerPoint1 = FBX_vector0.xyz + redDir * FBX_vector3.w;
		float toneMapFactor = FBX_vector0.w;
		float4 R = FETCH_B(tx0,TexCoord);
		float layerAngle0 = frac(FBX_vector1.w);
		float layerScale0 = (FBX_vector1.w - layerAngle0) * 0.1;
		float layerAngle1 = frac(FBX_vector2.w);
		float layerScale1 = (FBX_vector2.w - layerAngle1) * 0.1;
		R.xyz *= float3(0.5,0.6,1) * 0.5;
		R.w = length(R.xyz);

		// Compute ray vector.
		float4 camPos;
		if (input.InstanceID & 1) camPos = cameraTRight;  
		else camPos = cameraTLeft;
		float3 ray = normalize(WorldPos.xyz - camPos.xyz);

		float2 uv;
		float4 layerCol;
		float layerInt = 0.5;
		// Layer 0
		uv = ComputeLayerUV(WorldPos, layerPoint0, ray, redDir, visorPlaneI, visorPlaneJ, layerScale0, layerAngle0 );
		layerCol = FETCHCLAMP_B(tx1,uv);
		layerCol.xyz *= layerCol.w;
		R.xyz = lerp(R.xyz, layerCol.xyz, layerCol.w);
//		R.xyz += layerCol.xyz * layerInt;
		R.w += layerCol.w;
		// Layer 1
		uv = ComputeLayerUV(WorldPos, layerPoint1, ray, redDir, visorPlaneI, visorPlaneJ, layerScale1 * (FBX_vector3.w / 10000), layerAngle1 );
		layerCol = FETCHCLAMP_B(tx2,uv);
		layerCol.xyz *= layerCol.w;
		R.xyz = lerp(R.xyz, layerCol.xyz, layerCol.w);
//		R.xyz += layerCol.xyz * layerCol.w * layerInt;
		R.w += layerCol.w;

		R.xyz *= R.w;// * toneMapFactor;
//		R.w = 0;

		RETURN(R);
]], ShaderTools)
local VisorObject, MyVisorFBX = nil
local IsVisible = true
local UseSeparateFBX = false

function InitVisor()
	if VisorFBX then
		MyVisorFBX = VisorFBX
		UseSeparateFBX = true
	else
		MyVisorFBX = this.SceneMediaIndex
	end

	VisorObject = _EngineFuncs[272](MyVisorFBX, VisorName or "HoloScreen")

	if VisorObject then
		if UseSeparateFBX then
			_FFILocalFuncs[105](MyVisorFBX, VisorObject, 1)
		else
			_FFILocalFuncs[105](MyVisorFBX, VisorObject, 2)
		end
	end

	SetVisorMode(VisorModeDefault)
	SetIsVisible(false)
end

function SetIsVisible(_newValue)
	if VisorObject and _newValue ~= IsVisible then
		IsVisible = _newValue

		_FFILocalFuncs[103](MyVisorFBX, VisorObject, not IsVisible, true)
	end
end

function SetScreenScale(_newValue)
	ScreenScale = _newValue
end

local CrosshairTarget = {}

function UpdateVisor()
	if VisorObject and (ScreenDummy or CanonDummy) and IsVisible then
		local canonMatrix = _FFILocalFuncs[150](_EngineFuncs[285](this.SceneMediaIndex, CanonDummy or ScreenDummy))
		local toneMapFactor = TONEMAP_GetFixedStat() * 60
		local scaleRot0 = math.floor(LayerScale[1] * 10 + 0.5) + LayerRot[1]
		local scaleRot1 = math.floor(LayerScale[2] * 10 + 0.5) + LayerRot[2]
		local scaleRot2 = math.floor(LayerScale[3] * 10 + 0.5) + LayerRot[3]
		local targetDist = LayerDist[3]
		local targetDir = Vector4(canonMatrix.J.x, canonMatrix.J.y, canonMatrix.J.z, scaleRot1)

		if CrosshairTarget.Target then
			targetDist = (CrosshairTarget.Target - canonMatrix.T):Norm()
			targetDir = CrosshairTarget.Target - canonMatrix.T

			targetDir:Normalize()

			targetDir.w = scaleRot1

			if CurVisorMode == VisorMode2Layers and CrosshairTarget.IronsightCursor <= 0.1 then
				targetDir.w = 0
			end
		end

		_FFILocalFuncs[213](MyVisorFBX, VisorObject, 0, Vector4(canonMatrix.T.x, canonMatrix.T.y, canonMatrix.T.z, INPUT_IsNoVR() and toneMapFactor * 0.4 or toneMapFactor))
		_FFILocalFuncs[213](MyVisorFBX, VisorObject, 1, Vector4(canonMatrix.I.x, canonMatrix.I.y, canonMatrix.I.z, scaleRot0))
		_FFILocalFuncs[213](MyVisorFBX, VisorObject, 2, targetDir)

		if CurVisorMode == VisorMode2Layers then
			_FFILocalFuncs[213](MyVisorFBX, VisorObject, 3, Vector4(FirstLayerPos.x, FirstLayerPos.y, FirstLayerPos.z, targetDist))
		else
			_FFILocalFuncs[213](MyVisorFBX, VisorObject, 3, Vector4(LayerDist[1], LayerDist[2], targetDist, scaleRot2))
		end
	end

	CrosshairTarget.Target = nil
	CrosshairTarget.IronsightCursor = nil
end

function SetCrosshairTarget(target, origin, ironsightCursor)
	CrosshairTarget.Target = target
	CrosshairTarget.IronsightCursor = ironsightCursor
end

function UpdateVisorDisplayAI()
	UpdateVisor()

	if ScreenScale ~= 0 and UseSeparateFBX and IsVisible then
		local screenMat = _EngineFuncs[285](this.SceneMediaIndex, ScreenDummy)

		if ScreenScale ~= 1 then
			screenMat.I = ScreenScale * screenMat.I:Normalize(true)
			screenMat.J = ScreenScale * screenMat.J:Normalize(true)
			screenMat.K = ScreenScale * screenMat.K:Normalize(true)
		end

		_CScript.S08550122798525662615856702349857039842514(MyVisorFBX, VisorObject, screenMat)
		AddFBXToScene_Pre_UI_Transparency(MyVisorFBX)
	end
end

function SetVisorLayerTexture(layerIndex, texIndex)
	if layerIndex == 0 then
		_CScript.S09141530780898188106153502349857039842514632(MyVisorFBX, VisorObject, 0, 2, texIndex)
	elseif layerIndex == 1 then
		_CScript.S09141530780898188106153502349857039842514632(MyVisorFBX, VisorObject, 0, 1, texIndex)
	elseif layerIndex == 2 then
		_CScript.S09141530780898188106153502349857039842514632(MyVisorFBX, VisorObject, 0, 3, texIndex)
	end
end

function SetVisorLayerPos(layerIndex, dist, scale, rot)
	layerIndex = layerIndex + 1

	if layerIndex <= 3 then
		LayerDist[layerIndex] = dist
		LayerScale[layerIndex] = scale
		local integral, fractional = math.modf(rot / 360)
		LayerRot[layerIndex] = fractional
	end
end

function SetVisorFirstLayerPos(pos, scale, rot)
	FirstLayerPos = pos:Clone()
	LayerScale[1] = scale
	local integral, fractional = math.modf(rot / 360)
	LayerRot[1] = fractional
end

function SetVisorMode(mode)
	local originalShader = Shader_Transp

	if UseSeparateFBX then
		originalShader = PreUITranspShader
	end

	if VisorObject and CurVisorMode ~= mode then
		CurVisorMode = mode

		if CurVisorMode == VisorModeDefault then
			_CScript.S08620667089072943714790102349857039842514632527(MyVisorFBX, VisorObject, VisorShaderDefault, originalShader)
		elseif CurVisorMode == VisorMode2Layers then
			_CScript.S08620667089072943714790102349857039842514632527(MyVisorFBX, VisorObject, VisorShader2Layers, originalShader)
		elseif CurVisorMode == VisorShaderNoRedDot then
			_CScript.S08620667089072943714790102349857039842514632527(MyVisorFBX, VisorObject, VisorShaderNoRedDot, originalShader)
		else
			_CScript.S08620667089072943714790102349857039842514632527(MyVisorFBX, VisorObject, VisorShader3Layers, originalShader)
		end
	end
end

LIB_AddToUpdateDisplay(UpdateVisorDisplayAI)
LIB_AddToInit(InitVisor)
