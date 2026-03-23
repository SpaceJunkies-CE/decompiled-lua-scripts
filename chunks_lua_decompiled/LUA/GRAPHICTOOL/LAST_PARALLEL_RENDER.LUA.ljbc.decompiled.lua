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

SIDEPANEL = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SIDEPANEL.LUA")
DIALOG_BOX = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX.LUA")
CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
GLOBAL_FADE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GLOBAL_FADE.LUA")
SPRITEFARM = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SPRITE_FARM.LUA")
GlobalProbe = nil
X4Factor = Vector4(1, 1, 1, 1)
local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()
local UseOverlay = PlatformIndex == 1 or PlatformIndex == 2
MyShaderCopyx2 = _EngineFuncs[292]("\tRETURN((FETCH_B(tx0,TexCoord))*2);\n")
BlackAndWhiteFactor = 0
local ShaderTransparencySpecialMain = [[
	float2 TC2 = TexCoord.xy;
	float4 C = FETCH_B(tx0,TC2);
	C *= 1.0-FBX_vector0;
	C += FBX_vector1;
	C.a *= vector2.x;
	C.a = pow(C.a, vector2.y);

#ifdef FAKE_LIGHTING
	float light = 0.55 + 0.40 * dot(PosNormale, float3(0.57735, 0.57735, -0.57735));
	C.rgb *= light;
#endif
	C.rgb *= lerp(C.a, 1, vector2.z); // Alpha premult.
	C.rgb = pow(C.rgb, vector3.x);

	RETURN(C);
	]]
local ShaderTransparencySpecial = _EngineFuncs[292](ShaderTransparencySpecialMain)
local ShaderTransparencySpecialFakeLighting = _EngineFuncs[292](ShaderTransparencySpecialMain, "#define FAKE_LIGHTING")
local ShaderGhost = _EngineFuncs[292]("\tRETURN(float4(vector2.xyz * vector2.w, vector2.w));\n\t")
local ShaderHolograph = _EngineFuncs[292]([[
#define NORMAL PosNormale
#define COLOR float3(0.1, 0.5, 1)
#define CAMDIR vector0
#define CAMPOS vector5
#define EDGE_DETECTION_FACTOR 1.5

	float4 R = 0;
	float4 D = FETCH_B(tx0, TexCoord);

	// normal
	float4 normale = 0;
	float3 EyeDir = WorldPos.xyz - CAMPOS.xyz;
	if (((length(ddx( TexCoord ))*length(ddy( TexCoord )))*100000000)<1)
		normale.rgb = PosNormale;
	else
	{
		EyeDir = -normalize(EyeDir);
		float3x3 M = cotangent_frame( PosNormale, -EyeDir, TexCoord , 1);
		normale.rgb = normalize(mul(((FETCH_B(tx1,TexCoord)).xyz - 0.5)* float3(2.0,-2,2),M));
	}

	// edge detection
	float3 C1 = ddx(normale);
	float3 C2 = ddy(normale);
	float3 holograph = saturate(length(C1) + length(C2)) * COLOR * 5;
	holograph = pow(holograph, 1);
	float aH = saturate(length(holograph));

	// composite
	float d = smoothstep(0, 1, 1 - min(EDGE_DETECTION_FACTOR * abs(dot(normale.xyz, EyeDir)), 1));

	//R.rgb = holograph * aH * 4 + COLOR2 * 0.05 * (1 - aH);
	R.rgb = holograph * aH * 4 + D * 0.25 * (1 - aH);
	//R.rgb += COLOR * d * 4;
	
	//R.rgb = normale.rgb;

	R = 0;
	float3 h = saturate(length(C1) + length(C2)) * COLOR * 1;
	R.rgb = pow(d * COLOR ,2) * 0.5;
	R.rgb += h * 0.5;
	R.rgb += D * 0.5 * max(0,1-d-h);

	R.rgb = pow(R.rgb, 2);
	R.a = 1;
	RETURN(R);
]], BumpCalc)
ShaderMesh3DBody = [[
	float4 albedo = FETCH_B(tx0,TexCoord);
	float4 prender = FETCH_B(tx2,TexCoord);

	#ifdef OVERRIDE_ALBEDO_PRENDER
		ApplySkin(albedo, prender, TexCoord2);
	#endif

	albedo *= 1.0-FBX_vector0;
	albedo += FBX_vector1;

	prender *= 1.0-FBX_vector2;
	prender += FBX_vector3;

	float3 camPos;
	if (input.InstanceID & 1) camPos = cameraTRight;
	else camPos = cameraTLeft;

	float3 lightDir = normalize(vector0.xyz);
	float3 lightCol = 10.0f * vector0.w;

	// Diffuse lighting.
	float cubeMapIntensity = 10.0f;
	float diffuse = pow((dot(PosNormale, lightDir) * 0.5 + 0.5),4) * lightCol;
	diffuse += FETCH3LOD_B(Cub0,-PosNormale,10).xyz * 0.6 * cubeMapIntensity;
	diffuse += 0.2;

	// Specular lighting.
	float3 Eye = normalize(WorldPos.xyz-camPos);
	float3 SPEC_PosNormaleMap = -normalize(Eye - PosNormale * 2.0f*dot(Eye,PosNormale));
	float LightSpec = max(dot(SPEC_PosNormaleMap,lightDir),0);

	float SMOOTHNESS = pow(1-prender.y,2);
	float specPower = exp2(10 * SMOOTHNESS + 1.528766f);
	float3 Reflexion = 0;// (0.086 * specPower + 0.25) * exp2(specPower * LightSpec - specPower) * lightCol * 0.25;

	Reflexion += FETCH3LOD_B(Cub0,-SPEC_PosNormaleMap,max( (1- SMOOTHNESS) *10.0,0)).xyz * 0.5 * cubeMapIntensity;

	float METALNESS = prender.x;
	diffuse = diffuse * max((1-METALNESS),0);
	float3 specular = max(lerp(Reflexion*0.125 , Reflexion*albedo.xyz, METALNESS ),0);

	float4 result = float4(albedo.xyz * diffuse + specular + albedo.xyz * prender.w * 0.1,1);
	float contrast = vector4.x;
	float lum = saturate(dot(result, 0.3333f)) + 0.001f;
	float wantedLum = saturate((lum - 0.5) * contrast + 0.5);
	result.xyz *= wantedLum / lum;
	result *= vector1.xyzw;

	result.xyz = pow(result.xyz,2.2)*15;

	result.xyz *= result.w;

	RETURN(result);
]]
ShaderMesh3D = _EngineFuncs[292](ShaderMesh3DBody)

function GetShaderTransparencySpecial()
	return ShaderTransparencySpecial
end

function RenderOverlay(Viewport, HeadMat, ProjM, Camera, WorldMat)
	local AtmospherOverRide, SunDir, BACKEDBACKGROUND = RL_GetSkyDomeParam()
	local CamProxy = _EngineFuncs[352](CAMERA, 0)

	if not CamProxy then
		return
	end

	local headMat = CamProxy.HeadtoCameraMat * CamProxy.CameraMat
	local fixAlpha = 1

	_CScript.S020404203148888902198902023498570398425146325()

	if UseOverlay then
		fixAlpha = 0.4
	end

	local OverLayF = RL_GetOverlayFocale()
	local SaveProj = nil

	if OverLayF then
		SaveProj = _FFILocalFuncs[180]()

		_FFILocalFuncs[197](OverLayF, 0.001, 100)
	end

	local Numb = _CScript.S002917129185647812613225023498570(OVERLAY_TRANPS_FBX_LIST_BAG)

	for ui = 1, Numb do
		local fbx, transp, ghostColor, useZ, gammaPow = _EngineFuncs[389](OVERLAY_TRANPS_FBX_LIST_BAG, ui - 1)

		_CScript.S089301670716120038480552023498570398(2, Vector4(transp, fixAlpha, 1, 0))
		_CScript.S089301670716120038480552023498570398(3, Vector4(gammaPow))

		if ghostColor.x < 0 then
			local lum = 30 * TONEMAP_GetSoftStat()
			local lightDir = Vector4(0, -1, -1, 0) * headMat

			_FFILocalFuncs[173](true, true)
			_CScript.S089301670716120038480552023498570398(0, Vector4(lightDir.x, lightDir.y, lightDir.z, 0.1))
			_CScript.S089301670716120038480552023498570398(1, Vector4(lum, lum, lum, transp))
			_CScript.S089301670716120038480552023498570398(4, Vector4(1, 0, 0, 0))
			_FFILocalFuncs[95](fbx, ShaderMesh3D)
		else
			_FFILocalFuncs[173](false, false)
			_FFILocalFuncs[95](fbx, ShaderTransparencySpecial)
		end
	end

	if SaveProj then
		_EngineFuncs[320](SaveProj)
	end

	_CScript.S089301670716120038480552023498570398(1, HeadMat.T)
	_FFILocalFuncs[173](false, false)
	_CScript.S0206177247218623581130830234985703984251463252784()
end

function RENDER_TRANPARENCY_PREUI(Viewport, HeadMat, ProjM, Camera, WorldMat, SecondaryTarget)
	_CScript.S089301670716120038480552023498570398(1, HeadMat.T)
	_FFILocalFuncs[109](0, GlobalProbe)
	_CScript.S0144022757359343881487210234985703984(ProjM, Camera, WorldMat)

	if SecondaryTarget then
		_FFILocalFuncs[178](SecondaryTarget)
	else
		_CScript.S01641708550801850494754502349857039842514()
	end

	_FFILocalFuncs[176](Viewport)
	_CScript.S0206177247218623581130830234985703984251463252784()
	_CScript.S01241184565433540774304202349857039842514(false)
	_FFILocalFuncs[173](false, true)

	local Numb = _CScript.S002917129185647812613225023498570(PRE_UI_TRANPS_FBX_LIST_BAG)

	for ui = 1, Numb do
		local fbx, rgbMult, saturateFactor, alphaMult, gammaPow, fadeBorder = _EngineFuncs[389](PRE_UI_TRANPS_FBX_LIST_BAG, ui - 1)

		_CScript.S089301670716120038480552023498570398(2, Vector4(rgbMult, saturateFactor, alphaMult, gammaPow))
		_CScript.S089301670716120038480552023498570398(1, Vector4(fadeBorder))
		_FFILocalFuncs[95](fbx, PreUITranspShader)
	end

	_CScript.S02071769971596940578820602349857039842514()
end

function RENDER_TRANPARENCY_SPECIAL(Viewport, HeadMat, ProjM, Camera, WorldMat, SecondaryTarget)
	_CScript.S089301670716120038480552023498570398(1, HeadMat.T)
	_FFILocalFuncs[109](0, GlobalProbe)
	_CScript.S0144022757359343881487210234985703984(ProjM, Camera, WorldMat)

	if UseOverlay then
		_FFILocalFuncs[178](_CScript.S010115555553703186363194023498570398425146325())
		_FFILocalFuncs[176](Viewport)
		_FFILocalFuncs[200](true, true)
		RenderOverlay(Viewport, HeadMat, ProjM, Camera, WorldMat)
	end

	if SecondaryTarget then
		_FFILocalFuncs[178](SecondaryTarget)
	else
		_CScript.S01641708550801850494754502349857039842514()
	end

	_FFILocalFuncs[176](Viewport)
	_CScript.S0206177247218623581130830234985703984251463252784()
	_CScript.S01241184565433540774304202349857039842514(false)
	_FFILocalFuncs[173](false, true)

	local secondPass = {}
	local Numb = _CScript.S002917129185647812613225023498570(UI_TRANPS_FBX_LIST_BAG)

	for ui = 1, Numb do
		local fbx, transp, ghostColor, useZ, gammaPow, objectIDX = _EngineFuncs[389](UI_TRANPS_FBX_LIST_BAG, ui - 1)

		_CScript.S089301670716120038480552023498570398(2, Vector4(transp, 1, 0, 0))
		_CScript.S089301670716120038480552023498570398(3, Vector4(gammaPow))

		if ghostColor.w > 0 then
			_CScript.S089301670716120038480552023498570398(2, ghostColor)
			_FFILocalFuncs[173](false, useZ, true)
			_FFILocalFuncs[95](fbx, ShaderGhost)
			table.insert(secondPass, {
				fbx,
				transp,
				ghostColor,
				useZ,
				gammaPow,
				objectIDX
			})
		elseif ghostColor.x < 0 then
			local lum = 30 * TONEMAP_GetSoftStat()
			local lightDir = Vector4(0, -1, -1, 0) * HeadMat

			_FFILocalFuncs[173](true, true)
			_CScript.S089301670716120038480552023498570398(0, Vector4(lightDir.x, lightDir.y, lightDir.z, 0.1))
			_CScript.S089301670716120038480552023498570398(1, Vector4(lum, lum, lum, transp))
			_CScript.S089301670716120038480552023498570398(4, Vector4(1, 0, 0, 0))
			_FFILocalFuncs[95](fbx, ShaderMesh3D)
		else
			_FFILocalFuncs[173](false, useZ)
			_FFILocalFuncs[95](fbx, ShaderTransparencySpecial, objectIDX)
		end
	end

	local Numb = #secondPass

	for ui = 1, Numb do
		local fbx, transp, ghostColor, useZ, gammaPow, objectIDX = table.unpack(secondPass[ui])

		_CScript.S089301670716120038480552023498570398(2, Vector4(transp, 1, 0, 0))
		_CScript.S089301670716120038480552023498570398(3, Vector4(gammaPow))
		_FFILocalFuncs[173](true, useZ)
		_FFILocalFuncs[95](fbx, ShaderTransparencySpecialFakeLighting)
	end

	if not UseOverlay then
		RenderOverlay(Viewport, HeadMat, ProjM, Camera, WorldMat)
	end

	_FFILocalFuncs[173](true, true)
	_FFILocalFuncs[172](false)

	local Numb = _CScript.S002917129185647812613225023498570(HOLOGRAPH_FBX_LIST_BAG)

	for ui = 1, Numb do
		local fbx = _EngineFuncs[389](HOLOGRAPH_FBX_LIST_BAG, ui - 1)

		_CScript.S089301670716120038480552023498570398(0, -headMat.K)
		_CScript.S089301670716120038480552023498570398(5, headMat.T)
		_FFILocalFuncs[95](fbx, ShaderHolograph)
	end

	_CScript.S02071769971596940578820602349857039842514()
end

function LastParallelRender(VIEWPORTBAG, HeadMat)
	local Stereo_X4, DynamicOsampling, modeSpectator = RL_GetMostUsedGlobals()
	local MouseCoordScale, MouseCoordOffset, HeadMat, EditorMode, GlobalFadeColor = RL_GetUpdateUIParam()
	local ZRENDER = RL_GetZRENDER()

	_EngineFuncs[452](MouseCoordScale, MouseCoordOffset)

	local ENABLE_INSTANCIATE_STEREO_X4_Local = Stereo_X4
	X4Factor = Vector4(1, 1, 1, 1)

	if Stereo_X4 then
		Stereo_X4 = false
		X4Factor = Vector4(2, 1, 2, 1)
	end

	_CScript.S07370095462542705278295602349857("SPECIAL TRANSPARENCY")

	local RenderTranspSpecial, WorldMat, WORLD_PICKID, localProbe = RL_GetTransparencySpecialParam()
	GlobalProbe = localProbe

	if RenderTranspSpecial then
		_FFILocalFuncs[241](WORLD_PICKID)

		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)
			local secondary_has_depth = IsSecondaryRendering and bit.band(Flags, 1) ~= 0

			if not IsProbeLight and (not IsSecondaryRendering or secondary_has_depth) then
				_CScript.S0167054426215364986506080234985703984251("PRE UI TRANSPARENCY")

				if StereoMode == 1 then
					_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, false)

					VwprtInPixels.x = VwprtInPixels.x * 2
					VwprtInPixels.z = VwprtInPixels.z * 2
				end

				if StereoMode ~= 2 then
					local viewport = nil
					local secondary = IsSecondaryRendering

					if secondary then
						local size = _CScript.S043300792042873622743434023498570(secondary)
						viewport = Vector4(0, 0, size.x, size.y)
					else
						viewport = _FFILocalFuncs[211](VwprtInPixels, X4Factor) * 1 / DynamicOsampling
					end

					_EngineFuncs[281](Vector4(Camera.T.x, Camera.T.y, Camera.T.z, GLOBAL_LOD_FACTOR / Fov))
					RENDER_TRANPARENCY_PREUI(viewport, HeadMat, ProjM, Camera, WorldMat, secondary)
				end

				_FFILocalFuncs[173](true, true)
				_CScript.S02071769971596940578820602349857039842514()
				_FFILocalFuncs[241](0)
				_CScript.S00811662285112949213103702349857039842()

				if StereoMode == 1 then
					_CScript.S0173082592622400078466750234985703()
				end
			end
		end
	end

	_CScript.S0739085425373811416208320234985()

	local COMPUTE_SPRITE_FARM = RL_GetSpriteFarmParam()

	if COMPUTE_SPRITE_FARM then
		_CScript.S0167054426215364986506080234985703984251("SpriteFarm")
		_CScript.S07380971227376869513807302349857039(3, "SpriteFarm")

		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)
			local secondary = IsSecondaryRendering
			local secondary_depth = secondary and bit.band(Flags, 1) ~= 0

			if not IsProbeLight and StereoMode ~= 2 and (not secondary or secondary_depth) then
				local viewport, head_camera = nil

				if StereoMode == 1 then
					_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

					VwprtInPixels.x = VwprtInPixels.x * 2
					VwprtInPixels.z = VwprtInPixels.z * 2
					viewport = _FFILocalFuncs[211](VwprtInPixels, X4Factor) / DynamicOsampling
					head_camera = modeSpectator and Camera or HeadMat

					_EngineFuncs[359](SPRITEFARM, "SPRITEFARM_COMPUTE_ALL", ZRENDER, Camera, head_camera, ProjM, viewport, StencilV, 1 / DynamicOsampling, ENABLE_INSTANCIATE_STEREO_X4_Local, secondary)
					_CScript.S0173082592622400078466750234985703()
				else
					if not secondary then
						viewport = _FFILocalFuncs[211](VwprtInPixels, X4Factor) / DynamicOsampling
						head_camera = modeSpectator and Camera or HeadMat
					else
						viewport = VwprtInPixels
						head_camera = Camera
					end

					_EngineFuncs[359](SPRITEFARM, "SPRITEFARM_COMPUTE_ALL", ZRENDER, Camera, head_camera, ProjM, viewport, StencilV, 1 / DynamicOsampling, ENABLE_INSTANCIATE_STEREO_X4_Local, secondary)
				end
			end
		end

		_CScript.S0740123054989234860206930234985703(3)
		_CScript.S00811662285112949213103702349857039842()
	end

	_CScript.S07370095462542705278295602349857("SPECIAL TRANSPARENCY")

	if RenderTranspSpecial then
		_FFILocalFuncs[241](WORLD_PICKID)

		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)
			local secondary_has_depth = IsSecondaryRendering and bit.band(Flags, 1) ~= 0

			if not IsProbeLight and (not IsSecondaryRendering or secondary_has_depth) then
				_CScript.S0167054426215364986506080234985703984251("Special Transparency")

				if StereoMode == 1 then
					_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, false)

					VwprtInPixels.x = VwprtInPixels.x * 2
					VwprtInPixels.z = VwprtInPixels.z * 2
				end

				if StereoMode ~= 2 then
					local viewport = nil
					local secondary = IsSecondaryRendering

					if secondary then
						local size = _CScript.S043300792042873622743434023498570(secondary)
						viewport = Vector4(0, 0, size.x, size.y)
					else
						viewport = _FFILocalFuncs[211](VwprtInPixels, X4Factor) * 1 / DynamicOsampling
					end

					_EngineFuncs[281](Vector4(Camera.T.x, Camera.T.y, Camera.T.z, GLOBAL_LOD_FACTOR / Fov))
					RENDER_TRANPARENCY_SPECIAL(viewport, HeadMat, ProjM, Camera, WorldMat, secondary)
				end

				_FFILocalFuncs[173](true, true)
				_CScript.S02071769971596940578820602349857039842514()
				_FFILocalFuncs[241](0)
				_CScript.S00811662285112949213103702349857039842()

				if StereoMode == 1 then
					_CScript.S0173082592622400078466750234985703()
				end
			end
		end
	end

	_CScript.S0739085425373811416208320234985()
	_CScript.S0167054426215364986506080234985703984251("Global fade")
	_EngineFuncs[359](GLOBAL_FADE, "GLOBAL_FADE", GlobalFadeColor)
	_CScript.S00811662285112949213103702349857039842()

	local SomethingIsDraw = false
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsProbeLight and not IsSecondaryRendering then
			if StereoMode == 1 then
				_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

				VwprtInPixels.x = VwprtInPixels.x * 2
				VwprtInPixels.z = VwprtInPixels.z * 2
			end

			if StereoMode ~= 2 then
				SomethingIsDraw = _EngineFuncs[359](DIALOG_BOX, "UpdateUI3D", ZRENDER, Camera, HeadMat, ProjM, _FFILocalFuncs[211](VwprtInPixels, X4Factor) / DynamicOsampling, StencilV, 1 / DynamicOsampling, ENABLE_INSTANCIATE_STEREO_X4_Local, EditorMode)
			end

			if StereoMode == 1 then
				_CScript.S0173082592622400078466750234985703()
			end
		end
	end

	local Dest = 0

	if SomethingIsDraw then
		Dest = 0.5
	end

	BlackAndWhiteFactor = Dest * 0.025 + BlackAndWhiteFactor * 0.975

	_EngineFuncs[452]()

	local WindowSize = _CScript.S0112003957209353014246120234985703984()
	local FRAMBUFSIZEG = _CScript.S021707539534492259773153023498570398()
	local useSidePanel, WindowTexCoordMin, WindowTexCoordMax = RL_GetSidePanelParam()
	local FYR = 1

	if useSidePanel then
		_CScript.S07380971227376869513807302349857039(27, "sidePanel")
		_EngineFuncs[359](SIDEPANEL, "FILL_SIDE_PANEL", WindowSize, math.floor(100 * DynamicOsampling * _EngineFuncs[461]()), FYR, WindowTexCoordMin, WindowTexCoordMax)
		_CScript.S0740123054989234860206930234985703(27)
	else
		_CScript.S0167054426215364986506080234985703984251("Copy To Mirror")
		_CScript.S01370349980932428440062002349857039842514632()
		_FFILocalFuncs[178]()
		_FFILocalFuncs[176]()
		_EngineFuncs[317]()
		_EngineFuncs[322]()
		_CScript.S02071769971596940578820602349857039842514()

		local proj = Matrix()
		proj.J.y = -1

		_EngineFuncs[320](proj)
		_FFILocalFuncs[173](false, false)
		_CScript.S0891183274272391766701500234985703984(0, _CScript.S0106180621662201491198260234985703984251())
		_CScript.S0121056688927032543407770234985(Vector4(-1, -1 * FYR, 1, 1 * FYR), Vector4(WindowTexCoordMin.x, WindowTexCoordMin.y, WindowTexCoordMax.x, WindowTexCoordMax.y), MyShaderCopyx2)
		_CScript.S00811662285112949213103702349857039842()
	end

	return BlackAndWhiteFactor
end

function COMBUF_ACCEPT_Context()
	return _CScript.S006810334025628906725786023498570398425()
end

function COMBUF_ACCEPT_Combuf()
	return not _CScript.S037500975251845704011988023498570()
end

LuaExecute = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\LUA_Execute[" .. _CScript.S03770792633994897650922102349857039842514() .. "].LUA")

if _CScript.S06701413753424859944311602349857039() then
	function COMBUF_ACCEPT_Context()
		return false
	end

	function COMBUF_ACCEPT_Combuf()
		return false
	end
end

function COMBUF_Start()
	return
end

function COMBUF_Stop()
	return
end

function COMBUF_Play()
	return
end

function COMBUF_Flush()
	return
end

function COMBUF_Enabled()
	return false
end

function COMBUF_OverRideFunc(OverLoadFunc, EventNum, Priority)
	return
end

if COMBUF_ACCEPT_Context() then
	CmdListId = -1

	function COMBUF_Start()
		_CScript.S007007456185567545496257023498570398425146325278()
	end

	function COMBUF_Stop()
		CmdListId = _CScript.S0082129670598960665737560234985703984251463252()
	end

	function COMBUF_Play()
		_CScript.S008302202484073618720893023498570398425146(CmdListId)
	end

	function COMBUF_Flush()
		return
	end

	function COMBUF_Enabled()
		return true
	end
elseif COMBUF_ACCEPT_Combuf() then
	DEFBAGTEST = _CScript.S0425050575272361228949370234985703984251463("DEFBAGTEST[" .. _CScript.S03770792633994897650922102349857039842514() .. "].BAG")
	local CB_functionList = {
		"DRW_SetRenderTargetCubeMap",
		"DRW_Stencil_SetState",
		"DRW_ResourceStatUpdate",
		"SCENE_RenderFreezeSwapContext",
		"DRW_SetDecalRenderFilter",
		"SCENE_RenderBAG",
		"SCENE_OcclusionCullingBAG",
		"SCENE_RenderBAG_ShaderList",
		"DRW_SetOclusionCullingMode",
		"DRW_Render_SetDisplacementTexture",
		"DRW_QuadTexOT",
		"DRW_QuadTex",
		"DRW_QuadOriented",
		"DRW_Text_RightAligned",
		"DRW_Text_HCentered",
		"DRW_Text_VCentered",
		"DRW_Text_HVCentered",
		"DRW_QuadFullOT",
		"DRW_NoSetTexture0",
		"DRW_QuadFull",
		"DRW_StereoStart_Only_V",
		"DRW_SetStereoFocale_X4",
		"DRW_SetTemporalAAFinalAdd",
		"DRW_SetVisibilitySurfaceCulling",
		"DRW_StereoStart",
		"DRW_StereoStop",
		"SCENE_Render",
		"PICK_SetID",
		"SHADER_SetVector",
		"SHADER_SetTexture",
		"SHADER_SetMatrix",
		"SHADER_SetTextureCub",
		"DRW_Transparency_Copy",
		"DRW_Transparency_Hide",
		"DRW_Transparency_Alpha",
		"DRW_SetTargetList",
		"DRW_SetRenderTargetDepthBuffer",
		"DRW_Transparency_Mul",
		"SECTOR_RenderTest",
		"DRW_Transparency_Add",
		"DRW_Transparency_AlphaPremult",
		"DRW_Text",
		"DRW_TextSetFont",
		"DRW_TextSetScale",
		"DRW_ZBuffer",
		"DRW_ClearRenderTarget",
		"DRW_SetRenderTarget",
		"DRW_SetClipping",
		"DRW_AddRenderTarget",
		"DRW_SetProjPerPixels",
		"DRW_SetMatrix_WORLD",
		"DRW_SetMatrix_CAMERA",
		"DRW_SetMatrix_PROJ",
		"DRW_SetMatrix_PCW",
		"DRW_SetProjPerspectiv",
		"DRW_SetViewPort",
		"DRW_Render_NoCulling",
		"DRW_Render_NoBackFace",
		"DRW_Render_ZSlopeDirect",
		"DRW_Render_ZSlopeSpot",
		"DRW_Render_BackFaceInvert",
		"DRW_Render_Wired",
		"DRW_Reset",
		"DRW_SetRequireObjectFlags",
		"DRW_EndDebugMarker",
		"DRW_StartDebugMarker",
		"HUGE_SetCameraHugeCoord",
		"LUA_CALL"
	}
	local functionPtr = {}
	local functionPtrRevert = {}

	for i = 1, #CB_functionList do
		functionPtr[i] = 0

		if _G[CB_functionList[i]] then
			functionPtr[i] = _G[CB_functionList[i]]
			functionPtrRevert[LUA_Func_To_ID(_G[CB_functionList[i]])] = CB_functionList[i]
		end
	end

	function COMBUF_Start()
		for i = 1, #CB_functionList do
			_G[CB_functionList[i]] = function (...)
				_EngineFuncs[391](DEFBAGTEST, LUA_Func_To_ID(functionPtr[i]))
				_EngineFuncs[391](DEFBAGTEST, ...)
			end
		end
	end

	function COMBUF_Stop()
		for i = 1, #CB_functionList do
			_G[CB_functionList[i]] = functionPtr[i]
		end

		_CScript.S0037115301515475976860730234(DEFBAGTEST)
	end

	function COMBUF_Play()
		_EngineFuncs[357](LuaExecute, "Run", DEFBAGTEST)
	end

	function COMBUF_Flush()
		_CScript.S0037115301515475976860730234(DEFBAGTEST)
		COMBUF_Play()
	end

	function COMBUF_Enabled()
		return true
	end
end

if COMBUF_Enabled() then
	function COMBUF_OverRideFunc(OverLoadFunc, EventNum, Priority)
		HasBeenTriggered = false

		if COMBUF_Enabled() then
			_G[OverLoadFunc .. "_3nd"] = _G[OverLoadFunc]

			_G[OverLoadFunc .. "_2nd"] = function (...)
				if HasBeenTriggered == false then
					COMBUF_Start()

					GlobalRet = _G[OverLoadFunc .. "_3nd"](...)

					COMBUF_Stop()

					HasBeenTriggered = true
				end
			end

			_EngineFuncs[377](EventNum, OverLoadFunc .. "_2nd", Priority or 2147483648.0)

			_G[OverLoadFunc] = function (...)
				if HasBeenTriggered == true then
					COMBUF_Play()
				else
					_G[OverLoadFunc .. "_3nd"](...)
				end

				HasBeenTriggered = false

				return GlobalRet
			end
		end
	end
end

COMBUF_OverRideFunc("LastParallelRender", 185)
