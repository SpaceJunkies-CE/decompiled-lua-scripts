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

RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
BLURCODE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\BLUR.LUA")
VECTOR_FLOW = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\VECTOR_FLOW.LUA")
CASCADE_SHADOWMAP_DEFERED = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\CASCADE_SHADOWMAP_DEFERED.LUA")
SCREEN_SPACE_REFLECTIONS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SCREEN_SPACE_REFLECTIONS.LUA")
FOG_BLUR = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\FOG_BLUR.LUA")
RENDERLOOP = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP.LUA")
SKYDOME = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SKYDOME.LUA")
POST_EFFECT = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\POST_EFFECT.LUA")
local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()
FogParam = Vector4(0, 0, 0.5, 0)
FogColor = Vector4(1, 1, 1, 0)
SKYSTRENGHT = 1.5
BACKGROUND_MAT = Matrix()
MyShaderFog = _EngineFuncs[292]([[
		float OoZDepth = -LOAD(tx0,TargetCoord).x;
		float ZDepth;
		if (OoZDepth == 0) ZDepth = 1000000;
		else
			ZDepth  = abs(rcp(OoZDepth));
		ZDepth = max(ZDepth - vector0.y, 0);
		float density = vector0.x * 0.0001;
		float fog = saturate(1 - 1.0f/pow(2.71828,ZDepth*density));
		fog = min(fog, vector0.z);
		RETURN(float4(vector1.xyz * 0.01, fog));
]])
FogDefine = "#define USE_FOG\n"
ApplyFogAndSky = [[
		float4 color;
		float OoZDepth = -LOAD(tx0,TargetCoord).x;
		float ZDepth;
		//discard;
		if (OoZDepth == 0)
		{
	//		float4 albedo = LOAD(tx1,TargetCoord);
			float3 camPos;
			if (input.InstanceID & 1) camPos = cameraTRight;  
			else camPos = cameraTLeft; 	
			color = FETCH3_B(Cub0,mul(float4(WorldPos.xyz-camPos.xyz,0),m3)) * vector2.w;
			//color = 0.5;
	        ZDepth = 1000000;
#ifdef USE_FOG
	        float fog = vector0.z;
			color.xyz = lerp(color.xyz, vector1.xyz * 0.01, fog);
#endif
			color.w = 1;
		}
		else
		{
#ifdef USE_FOG
			ZDepth  = abs(rcp(OoZDepth));
			ZDepth = max(ZDepth - vector0.y, 0);
			float density = vector0.x * 0.0001;
			float fog = saturate(1 - 1.0f/pow(2.71828,ZDepth*density));
			fog = min(fog, vector0.z);
			color.xyz = vector1.xyz * 0.01;
			color.w = fog;
#else
			color = 0;
#endif
		}

		RETURN(color);

]]
ShaderApplySky = _EngineFuncs[292](ApplyFogAndSky)
ShaderApplyFogAndSky = _EngineFuncs[292](ApplyFogAndSky, FogDefine)

function OpaqueFog(CamMat, Viewport, Focale, ProjM, CamMat_Huge, SpecularFactor, AmbiantLight, IsProbeLight)
	_CScript.S0167054426215364986506080234985703984251("FogAndSky")

	local ACCRENDER = RL_GetACCUMRENDER()

	if not ACCRENDER then
		return
	end

	local ZRENDER = RL_GetZRENDER()
	local ACCUMRENDER_COPY = RL_GetACCUMRENDER_COPY()

	_FFILocalFuncs[178](ACCRENDER)
	_FFILocalFuncs[173](false, false)

	local QuadMinMax = Focale * 200000

	_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, Matrix())
	_EngineFuncs[257]()
	_FFILocalFuncs[176](Viewport)

	BACKEDBACKGROUND = _EngineFuncs[352](CASCADE_SHADOWMAP_DEFERED, 12)
	BACKGROUND_FOR_PROBE = _EngineFuncs[352](CASCADE_SHADOWMAP_DEFERED, 11)

	if IsProbeLight and BACKGROUND_FOR_PROBE then
		_FFILocalFuncs[109](0, BACKGROUND_FOR_PROBE)
	else
		_FFILocalFuncs[109](0, BACKEDBACKGROUND)
	end

	local shader = ShaderApplySky

	if FogParam.x > 0 then
		shader = ShaderApplyFogAndSky
	end

	_CScript.S020514617049748632360762023498570398425146()
	_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
	_CScript.S089301670716120038480552023498570398(0, FogParam)
	_CScript.S089301670716120038480552023498570398(1, FogColor)
	_CScript.S089301670716120038480552023498570398(2, Vector4(CamMat.T.x, CamMat.T.y, CamMat.T.z, SKYSTRENGHT * 0.5))
	_CScript.S088718360999246473446838023498570398(3, BACKGROUND_MAT)

	local BoxMatrix = Matrix() * 10000
	BoxMatrix.I = BoxMatrix.I * -1
	BoxMatrix.T = CamMat.T * 1

	_CScript.S00710207675048437432248402349(BoxMatrix, shader)
	_CScript.S00811662285112949213103702349857039842()
end

function OpaqueFog_BAG(VIEWPORTBAG, SpecularFactor, AMBIANT_LIGHT, V_BB1, V_BB2)
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	BACKGROUND_MAT = _EngineFuncs[352](CASCADE_SHADOWMAP_DEFERED, 10) or Matrix()
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsFullyInterpolated then
			if StereoMode == 1 then
				_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

				VwprtInPixels.x = VwprtInPixels.x * 2
				VwprtInPixels.z = VwprtInPixels.z * 2
			end

			if StereoMode ~= 2 then
				OpaqueFog(Camera, VwprtInPixels, Focale, ProjM, nil, SpecularFactor, AMBIANT_LIGHT, IsProbeLight)
			end

			if StereoMode == 1 then
				_CScript.S0173082592622400078466750234985703()
			end
		end
	end
end

function RENDER_TRANPARENCY_FINAL_UI(Viewport, DynamicOO)
	_CScript.S0167054426215364986506080234985703984251("Render Transparency Distortion")
	_FFILocalFuncs[176](Viewport)

	ACCUMRENDER = RL_GetACCUMRENDER()
	ACCUM_SPEC_RENDER = RL_GetACCUM_SPEC_RENDER()

	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S0214118559794320167219600234985703984251463(true)
	_EngineFuncs[315](ACCUM_SPEC_RENDER, ACCUMRENDER, Viewport)
	_FFILocalFuncs[178](ACCUMRENDER)
	_FFILocalFuncs[176](Viewport)
	_CScript.S020514617049748632360762023498570398425146()
	_CScript.S0214118559794320167219600234985703984251463(true)
	_FFILocalFuncs[173](false, true)

	local TONEMAP_TMP0 = RL_GetTONEMAP_TMP0()
	local Numb = _CScript.S002917129185647812613225023498570(FBX_LIST_BAG_2)

	for ui = 1, Numb do
		local fbx, shader = _EngineFuncs[389](FBX_LIST_BAG_2, ui - 1)

		_CScript.S0891183274272391766701500234985703984(6, ACCUM_SPEC_RENDER)

		if TONEMAP_TMP0 then
			_CScript.S0891183274272391766701500234985703984(5, TONEMAP_TMP0)

			local FRAMBUFSIZEG = _CScript.S01100492263521379739287002349857039842()
			local V2 = Vector4(1 / FRAMBUFSIZEG.x, 1 / FRAMBUFSIZEG.y) * 1 / DynamicOO

			_CScript.S089301670716120038480552023498570398(2, V2)
		end

		local v0 = Vector4(_CScript.S09231836102136961342571202349857039() * 0.001, 0, 0, 0)

		_CScript.S089301670716120038480552023498570398(0, v0)
		_FFILocalFuncs[95](fbx, shader)
	end

	_CScript.S0214118559794320167219600234985703984251463(false)
	_CScript.S00811662285112949213103702349857039842()
end

function AfterLightingOpaquePass(VIEWPORTBAG, HeadMat)
	_EngineFuncs[359](VECTOR_FLOW, "COMPUTE_VF_PROJECTED_BAG", VIEWPORTBAG)
	_EngineFuncs[359](BLURCODE, "SSAO_BAG", VIEWPORTBAG)

	local SpecularFactor, AMBIANT_LIGHT, V_BB1, V_BB2 = RL_GetOpaqueFogParam()

	if V_BB1 then
		_CScript.S015908562463960088166909023498570398425146(V_BB1, V_BB2)
	end

	OpaqueFog_BAG(VIEWPORTBAG, SpecularFactor, AMBIANT_LIGHT, V_BB1, V_BB2)

	local UseBlurFog, VP1, VP2, V1_BB, V2_BB, DOOsmpl, Stereo_X4, modeSimpleView = RL_GetBlurFogParam()

	_EngineFuncs[359](FOG_BLUR, "DoBlurFog", UseBlurFog, VP1, VP2, V1_BB, V2_BB, DOOsmpl, Stereo_X4, modeSimpleView)

	local AtmospherOverRide, SunDir, BACKEDBACKGROUND = RL_GetSkyDomeParam()

	if AtmospherOverRide then
		local SkyActivated, Atmosphere_Color, Atmosphere_Strength, Atmosphere_Thickness, Atmosphere_SecondPass = _EngineFuncs[352](RENDERLOOP, 10)

		if SkyActivated then
			SPHERE_Radius = AtmospherOverRide.w * 1.015
			SpherifyParam = AtmospherOverRide * 1
			SKYDOME_ATM_SIZE = SPHERE_Radius * (Atmosphere_Thickness or 0.12)
			SKYDOME_ATM_DENSITY = Atmosphere_Strength or 1
			SKYDOME_ATM_COLOR = Atmosphere_Color or Vector4(0.15, 0.5, 1, 1)
			Atmosphere_SecondPass = Atmosphere_SecondPass or 0

			_EngineFuncs[359](SKYDOME, "SkyDome_BAG", VIEWPORTBAG, SunDir, SpherifyParam, SPHERE_Radius, Atmosphere_SecondPass, SKYDOME_ATM_DENSITY, SKYDOME_ATM_SIZE, SKYDOME_ATM_COLOR, BACKEDBACKGROUND)
		end
	end

	_EngineFuncs[359](SCREEN_SPACE_REFLECTIONS, "SSR_BAG", VIEWPORTBAG)
	_FFILocalFuncs[178](ACCUMRENDER)
	_EngineFuncs[392](10)

	local GamePaused, PreviousDynamicOsampling, WorldMat, FastModeFrame = RL_GetPostEffectsOpaqueParam()

	_CScript.S016109674915421321626244023498570398425146325(0, 0)

	if not GamePaused then
		_EngineFuncs[359](POST_EFFECT, "POST_EFFECTS_OPAQUE_BAG", VIEWPORTBAG, PreviousDynamicOsampling, WorldMat, FastModeFrame)
	end

	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	local RENDER_TRANSPARENCY, probeClosest, PickId = RL_GetRenderUIParam()

	_CScript.S07370095462542705278295602349857("Render UI")
	_CScript.S0167054426215364986506080234985703984251("Render UI")

	if RENDER_TRANSPARENCY and not _CScript.S0031004936946881910786590234985(FBX_LIST_BAG_2) then
		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

			if not IsProbeLight then
				_CScript.S089301670716120038480552023498570398(7, Vector4(u, u, u, u))
				_FFILocalFuncs[178]()
				_FFILocalFuncs[176](VwprtInPixels)
				_FFILocalFuncs[173](false, true)
				_CScript.S0144022757359343881487210234985703984(ProjM, Camera, WorldMat)
				_FFILocalFuncs[109](0, probeClosest)

				if Stereo_X4 then
					_CScript.S015908562463960088166909023498570398425146(V1_BB, V2_BB)
				end

				_FFILocalFuncs[241](PickId)

				if StereoMode == 1 then
					_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

					VwprtInPixels.x = VwprtInPixels.x * 2
					VwprtInPixels.z = VwprtInPixels.z * 2
				end

				if StereoMode ~= 2 then
					if IsSecondaryRendering then
						_CScript.S015815983420902845475680023498570398425146325(RequireFlags)
					end

					_CScript.S016109674915421321626244023498570398425146325(UAAX, UAAY)
					RENDER_TRANPARENCY_FINAL_UI(VwprtInPixels, DynamicOsampling)
					_CScript.S014217847586933109595928023498570398425146325(0)
					_CScript.S015815983420902845475680023498570398425146325(0)
				end

				if StereoMode == 1 then
					_CScript.S0173082592622400078466750234985703()
				end

				_FFILocalFuncs[173](true, true)
				_FFILocalFuncs[241](0)
			end
		end
	end

	_CScript.S00811662285112949213103702349857039842()
	_CScript.S0739085425373811416208320234985()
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

COMBUF_OverRideFunc("AfterLightingOpaquePass", 185)
