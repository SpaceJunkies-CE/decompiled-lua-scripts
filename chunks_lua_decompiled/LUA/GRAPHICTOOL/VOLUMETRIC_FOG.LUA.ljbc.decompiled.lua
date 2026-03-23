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

GLOBAL_SCALE = 50
GLOBAL_SCALE01 = GLOBAL_SCALE / 100
realscreenpercent = "W:%VR" .. tostring(GLOBAL_SCALE) .. " H:%VR" .. tostring(GLOBAL_SCALE) .. " "
AFOG = _CScript.S04260337395015127791801002349857(realscreenpercent .. "B:3 T:4 Z:0 S:0 M:0 [ACCUM FOG BUFFER] VOID")
CYLINDER_PROBELIGHT = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\DebugObjects\\debugCylinderCorrect.FBX")
CYLINDER_CORRECT = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\DebugObjects\\debugConeCorrect.FBX")
FOG_DiscBox = {}
local MaxBoxMesh = 10

for i = 1, MaxBoxMesh do
	FOG_DiscBox[i] = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\EngineData\\DebugObjects\\FOG_DiscBox2.FBX[VF" .. i .. "]UNIC")
end

FOG_DiscCone = {}
local MaxConeMesh = 30

for i = 1, MaxConeMesh do
	FOG_DiscCone[i] = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\EngineData\\DebugObjects\\FOG_DiscCone.FBX[VF" .. i .. "]UNIC")
end

RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
TONEMAPPING = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\TONE_MAPPING.LUA")
CASCADE_SHADOWMAP_DEFERED = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\CASCADE_SHADOWMAP_DEFERED.LUA")
GRAPHICLISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
VOLUMETRIC_FOG_BAG = _CScript.S04260337395015127791801002349857("[I,V] VOLUMETRIC_FOG_BAG.BAG")
MyShaderVolumetricFogClear = _EngineFuncs[292]("RETURN(0);")
MyShaderVolumetricFogComputeDirect = _EngineFuncs[292]("\tfloat R = -ScreenPos.z;\n\tfloat2 ScaledT = TargetCoord*1.0/" .. tostring(GLOBAL_SCALE01) .. [[
;
	float Real = rcp(-max(LOAD(tx0,ScaledT).x,0.0000001));
	R = max(Real,R);


	//R *= pow(max(dot(vector4.xyz,normalize((WorldPos-vector1).xyz))*0.5+0.5,0),0.5);
	float3 InverL = abs(LocalPos-vector3).xyz;
	InverL = InverL * rcp(max(max(InverL.x,InverL.y),InverL.z));
	float F = rcp(length(InverL));
	R *= (F);
	//R = pow(R,2.5) * 1000000;
	if (!FrontFace) R = -R;
	RETURN(R*vector0);
]])
MyShaderVolumetricFogComputeObject = _EngineFuncs[292]("\tfloat R = -ScreenPos.z;\n\tfloat2 ScaledT = TargetCoord*1.0/" .. tostring(GLOBAL_SCALE01) .. [[
;
	float Real = rcp(-max(LOAD(tx0,ScaledT).x,0.0001));

	R = max(Real,R);
	if (!FrontFace) R = -R;
	RETURN(R*vector0);
]])
MyShaderVolumetricFogComputeSpot = _EngineFuncs[292]("\tfloat R = -ScreenPos.z;\n\tfloat2 ScaledT = TargetCoord*1.0/" .. tostring(GLOBAL_SCALE01) .. [[
;
	float Real = rcp(-LOAD(tx0,ScaledT).x);
	float RZ = LocalPos.z * -0.01;


	R = max(Real,R);

	if (!FrontFace) R = -R;

	float DP = pow(max(dot(normalize(WorldPos-vector1).xyz,normalize(vector2).xyz),0),0.125*0.5);
	R = R * rcp((1-DP)*5+0.01)*0.125*0.25;
	RETURN(R*vector0);
]])
MyShaderVolumetricFogFinalCopy = _EngineFuncs[292]("\tfloat2 ScaledT = TargetCoord*" .. tostring(GLOBAL_SCALE01) .. [[
;
	float4 R = clamp((FETCH_B(tx0,ScaledT*vector0.xy)),0,1000);
	//R = pow(R,0.75)*0.1;

	//if (R > 0.5) discard;
	RETURN(R);
]])

function Display_Probe_VolumetricFog(RENDERLUA, CamMat, ScreenViewport, Viewport, Focale, ProjM, Problight, ProbeLightFactor, IsProbeLight)
	local ACCRENDER = RL_GetACCUMRENDER()

	if not ACCRENDER then
		return
	end

	_FFILocalFuncs[173](false, false)

	local ZRENDER = RL_GetZRENDER()

	if not ZRENDER then
		return
	end

	local PROBLIGHT_A = _EngineFuncs[359](CASCADE_SHADOWMAP_DEFERED, "PROBLIGHT_A")

	_FFILocalFuncs[178](AFOG)
	_FFILocalFuncs[176](Viewport * GLOBAL_SCALE01)
	_FFILocalFuncs[200](true, false)
	_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, Matrix())
	_CScript.S02071769971596940578820602349857039842514()

	if Problight and Problight[1] then
		for i = 1, #Problight do
			_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
			_FFILocalFuncs[109](0, PROBLIGHT_A[i])

			local PLM = Matrix()
			PLM = Problight[i]

			_CScript.S0115108789149661153419190234985703984(true)
			_CScript.S01241184565433540774304202349857039842514(true)
			_CScript.S0201042675899702849330190234985703984251()
			_CScript.S0115108789149661153419190234985703984(true)

			Strength = 4e-05

			_CScript.S089301670716120038480552023498570398(0, Vector4(Strength))
			_CScript.S089301670716120038480552023498570398(1, CamMat.T)
			_CScript.S089301670716120038480552023498570398(2, PLM.T - CamMat.T)
			_EngineFuncs[286](CYLINDER_PROBELIGHT, PLM)
			_FFILocalFuncs[95](CYLINDER_PROBELIGHT, MyShaderVolumetricFogComputeDirect)
		end
	end

	_CScript.S0115108789149661153419190234985703984(false)
	_CScript.S01241184565433540774304202349857039842514(false)
	_FFILocalFuncs[178](ACCRENDER)
	_FFILocalFuncs[176](Viewport)

	local QuadMat = CamMat:Clone()
	QuadMat.T = QuadMat.T + QuadMat.K * -4000

	_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, QuadMat)
	_CScript.S0206177247218623581130830234985703984251463252784()
	_CScript.S0891183274272391766701500234985703984(0, AFOG)
	_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1) * 150000, MyShaderVolumetricFogFinalCopy)
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S01241184565433540774304202349857039842514(false)
end

function Display_Light_VolumetricFog(RENDERLUA, vpi, CamMat, ScreenViewport, Viewport, Focale, ProjM, IsProbeLight)
	local ACCRENDER = RL_GetACCUMRENDER()

	if not ACCRENDER then
		return
	end

	_FFILocalFuncs[173](false, false)

	local ZRENDER = RL_GetZRENDER()

	if not ZRENDER then
		return
	end

	_FFILocalFuncs[178](AFOG)
	_FFILocalFuncs[176](Viewport * GLOBAL_SCALE01)

	if vpi == 1 then
		_FFILocalFuncs[200](true, false)
	end

	_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, Matrix())
	_CScript.S0201042675899702849330190234985703984251()
	_FFILocalFuncs[173](false, false)
	_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1) * 0.01)
	_CScript.S01241184565433540774304202349857039842514(true)

	if _FFILocalFuncs[5]({
		VOLUMETRIC_FOG_BAG,
		ZRENDER,
		MyShaderVolumetricFogComputeObject
	}) then
		for Resource, Color in function ()
			return _EngineFuncs[389](VOLUMETRIC_FOG_BAG)
		end, nil, nil do
			_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
			_CScript.S089301670716120038480552023498570398(0, Color)
			_CScript.S0115108789149661153419190234985703984(true)
			_FFILocalFuncs[95](Resource, MyShaderVolumetricFogComputeObject)
			_EngineFuncs[349]("Pass")
		end
	end

	if not IsProbeLight then
		local VPTRBN = _CScript.S002917129185647812613225023498570(SPOTLIGTHSHAFT_BAG)
		local ConeIndex = 1

		for u = 1, VPTRBN do
			local Color, PosMatrix, Fov, ZbufferResIndex, Range, ShaftParam2 = _EngineFuncs[389](SPOTLIGTHSHAFT_BAG, u - 1)
			Range = Range * 5
			local LightCamera = PosMatrix * Range
			LightCamera.K = LightCamera.K * -1
			LightCamera.I = LightCamera.I * 0.79 / Fov
			LightCamera.J = LightCamera.J * 0.79 / Fov

			_FFILocalFuncs[160](LightCamera)
			_CScript.S0891183274272391766701500234985703984(0, ZRENDER)

			local Strength = 0.015 * Color.w
			local LightDir = PosMatrix.K:Clone()
			LightDir = LightDir:Normalize()
			local DP = CamMat.K * LightDir * -0.5 + 0.5
			Strength = Strength * DP

			_CScript.S0115108789149661153419190234985703984(true)
			_CScript.S01241184565433540774304202349857039842514(true)

			local OneOverDistance = math.min(1, 1000 / (LightCamera.T - CamMat.T):Norm())
			OneOverDistance = OneOverDistance * math.max((DP - 0.5) * 2, 0)

			_CScript.S089301670716120038480552023498570398(0, Color * Strength * -0.02 * OneOverDistance)
			_CScript.S089301670716120038480552023498570398(1, CamMat.T)
			_CScript.S089301670716120038480552023498570398(2, LightCamera.T - CamMat.T)
			_EngineFuncs[286](FOG_DiscCone[ConeIndex], LightCamera)
			_EngineFuncs[323](ZbufferResIndex, Vector4(0.01 / Range, 0, 0.1, 1), ShaftParam2)
			_CScript.S08431272407465994956286902349857039842(FOG_DiscCone[ConeIndex])
			_CScript.S0846143143819496137321380234985703984251463252784(FOG_DiscCone[ConeIndex])
			_FFILocalFuncs[95](FOG_DiscCone[ConeIndex], MyShaderVolumetricFogComputeSpot)

			ConeIndex = ConeIndex + 1
		end

		TheDirectLight = GetTheDirectLightShaftFog()

		if TheDirectLight then
			local BoxIndex = 1
			local ParralelLight = TheDirectLight

			for u = 1, #ParralelLight do
				if u == 3 or u == 4 then
					_CScript.S0891183274272391766701500234985703984(0, ZRENDER)

					local PLM = _FFILocalFuncs[158](ParralelLight[u].LightCameras) * 0.02
					local LightDirection = PLM.K:Clone()

					LightDirection:Normalize()

					local DotToLight = math.min(math.max(0, CamMat.K * LightDirection * -1 + 0.5), 1)
					local Strength = 4e-06 * u * u * u * u * DotToLight * TheDirectLight.Color.w
					Strength = Strength * TheDirectLight.GodRays
					local ToLightOffsetMove = 40
					local ScaleToLight = 0.5 * u * 0.1
					PLM.K = PLM.K * ScaleToLight
					PLM.T = PLM.T + PLM.K * ToLightOffsetMove

					_CScript.S0115108789149661153419190234985703984(true)
					_CScript.S01241184565433540774304202349857039842514(true)
					_CScript.S0201042675899702849330190234985703984251()
					_CScript.S012700772532371879436125023498570398(0)
					_CScript.S089301670716120038480552023498570398(0, TheDirectLight.Color * Strength * 0.1)
					_CScript.S089301670716120038480552023498570398(1, CamMat.T)
					_CScript.S089301670716120038480552023498570398(2, PLM.T - CamMat.T)

					local CameraEmbeded = _FFILocalFuncs[158](PLM) * CamMat.T

					_CScript.S089301670716120038480552023498570398(3, CameraEmbeded)
					_CScript.S089301670716120038480552023498570398(4, LightDirection)
					_FFILocalFuncs[160](PLM)
					_EngineFuncs[286](FOG_DiscBox[BoxIndex], PLM)
					_CScript.S08431272407465994956286902349857039842(FOG_DiscBox[BoxIndex])
					_CScript.S0846143143819496137321380234985703984251463252784(FOG_DiscBox[BoxIndex])

					local parallelZBuf = _CScript.S088415925969664529209780023498570398425146325278(ParralelLight[u].LIGHZBUFF1_Colors)

					_CScript.S0891183274272391766701500234985703984(1, parallelZBuf)
					_EngineFuncs[323](parallelZBuf, Vector4(-50 / ScaleToLight, 50 - ToLightOffsetMove, 0.25 * PLM.K:Norm(), 0), ParralelLight[u].ProjZ)
					_FFILocalFuncs[95](FOG_DiscBox[BoxIndex], MyShaderVolumetricFogComputeDirect)

					BoxIndex = BoxIndex + 1
				end
			end
		end
	end

	_CScript.S0173082592622400078466750234985703()
	_EngineFuncs[327](false)
	_EngineFuncs[323]()
	_EngineFuncs[327](false)
	_FFILocalFuncs[178](ACCRENDER)
	_FFILocalFuncs[173](false, false)
	_FFILocalFuncs[176](Viewport)

	local QuadMat = CamMat:Clone()
	QuadMat.T = QuadMat.T + QuadMat.K * -4000

	_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, QuadMat)
	_CScript.S0201042675899702849330190234985703984251()

	local Resize = _CScript.S043300792042873622743434023498570(AFOG)

	_CScript.S089301670716120038480552023498570398(0, Vector4(1 / Resize.x, 1 / Resize.y))
	_CScript.S0891183274272391766701500234985703984(0, AFOG)
	_CScript.S02081439170481309821005802349857039842514(false, true)
	_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1) * 150000, MyShaderVolumetricFogFinalCopy)
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S02081439170481309821005802349857039842514(false, false)
	_CScript.S01241184565433540774304202349857039842514(false)
	_CScript.S0115108789149661153419190234985703984(false)
end

function Display_VolumetricFog(RENDERLUA, u, CamMat, ScreenViewport, Viewport, Focale, ProjM, IsProbeLight)
	_CScript.S0167054426215364986506080234985703984251("FOG Volumetric")

	local GLOBAL_SCALE_X = 100
	local GLOBAL_SCALE_Y = 100
	Viewport.x = Viewport.x * GLOBAL_SCALE_X / 100
	Viewport.y = Viewport.y * GLOBAL_SCALE_Y / 100
	Viewport.z = Viewport.z * GLOBAL_SCALE_X / 100
	Viewport.w = Viewport.w * GLOBAL_SCALE_Y / 100

	_FFILocalFuncs[176](Viewport)
	Display_Light_VolumetricFog(RENDERLUA, u, CamMat, ScreenViewport, Viewport, Focale, ProjM, IsProbeLight)
	_CScript.S00811662285112949213103702349857039842()
end

function Apply_VolumFog_BAG(VIEWPORTBAG)
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsProbeLight then
			if V_BB then
				_CScript.S017211659872073315674658023498570398425146(Stereo_X4)
				_CScript.S015908562463960088166909023498570398425146(V_BB, V_BB)
			end

			_CScript.S016109674915421321626244023498570398425146325(UAAX, UAAY)
			Display_VolumetricFog(RENDERLUA, u, Camera, Vwprt, VwprtInPixels, Focale, ProjM, IsProbeLight)
			_CScript.S017211659872073315674658023498570398425146(false)
		end
	end
end
