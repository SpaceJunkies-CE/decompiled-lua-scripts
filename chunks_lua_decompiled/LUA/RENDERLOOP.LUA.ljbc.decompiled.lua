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

FILLRATE_TEST = _CScript.S0012161490807920329185850234985703984251463("fillratetest")
modeSimpleView = _CScript.S0012161490807920329185850234985703984251463("simpleView")
ENABLE_INSTANCIATE_STEREO_X4_DEBUG = 1

dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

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

local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()
local HMD_CORRECTION_FIX = nil

if PlatformIndex == 1 or PlatformIndex == 2 then
	VIRTUALSCALE_FACOTR = 0.3
	HMD_CORRECTION_FIX = Vector4(0.9, 1, 0.75, 0)
else
	VIRTUALSCALE_FACOTR = 0
	HMD_CORRECTION_FIX = Vector4(1, 1, 1, 0)
end

MyShaderCopyVirtualScale = _EngineFuncs[292]("\tfloat4 Dst = FETCH_P(tx0,TexCoord);\n\tRETURN(Dst);\n")
MyShaderCopyVirtualScale_Clamp = _EngineFuncs[292]([[
	float2 ClampedChnuck = min(max(TexCoord.xy,vector0.xy),vector0.zw);
	//ClampedChnuck = TexCoord;
	float4 Dst = FETCH_B(tx0,ClampedChnuck);
	RETURN(Dst);
]])
MyShaderCopyVirtualScale_Eye = _EngineFuncs[292]([[
	float2 uv = TexCoord.xy * vector0.xy + vector0.zw;
	float4 Dst = FETCH_P(tx0,uv);
//	Dst.xyz = pow(Dst.xyz, vector1.y);
	float lum = dot(Dst.xyz,0.3333);
	Dst.xyz *= pow(lum, vector1.z) / (lum+0.0001);
	Dst.xyz = saturate(Dst.xyz * vector1.x);
	RETURN(Dst);
]])
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
VIEWPORTBAG = _CScript.S04260337395015127791801002349857("VIEWPORTBAG.BAG")
TITLEFONT = _CScript.S04260337395015127791801002349857(Font_ToString(FONTS.DialogBox))
CUBEMAPCODE = _CScript.S04260337395015127791801002349857(".\\LUA\\CUBMAP.LUA")
MODECAST = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\MODECAST.LUA")
BLURCODE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\BLUR.LUA")
CASCADE_SHADOWMAP_DEFERED = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\CASCADE_SHADOWMAP_DEFERED.LUA")
SCREEN_SPACE_REFLECTIONS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SCREEN_SPACE_REFLECTIONS.LUA")
GRAPHICLISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
LENSFLARE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\LENS_FLARE.LUA")
PARTICLES = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES.LUA")
PARTICLES_NEW = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES_NEW.LUA")
RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
SKYDOME = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SKYDOME.LUA")
TONEMAPPING = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\TONE_MAPPING.LUA")
VECTOR_FLOW = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\VECTOR_FLOW.LUA")
VECTOR_FLOW2 = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\VECTOR_FLOW2.LUA")
VOLUMETRIC_FOG = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\VOLUMETRIC_FOG.LUA")
FAST_LUMS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\FAST_LUMS.LUA")
POST_EFFECT = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\POST_EFFECT.LUA")
FOG_BLUR = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\FOG_BLUR.LUA")
BLUR_GLOW_CODE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\BLUR_GLOW.LUA")
GLASS_BLUR = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GLASS_BLUR.LUA")
DEBUGMENU = _CScript.S04260337395015127791801002349857(".\\LUA\\LIB_UI.LUA")
RENDERDEBUG = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDER_DEBUG.LUA")
WORLDAI = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
PROBELIGHTS_LUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PROBELIGHTS.LUA")
SPRITEFARM = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SPRITE_FARM.LUA")
RENDEROUTLINE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_OUTLINE.LUA")
SIDEPANEL = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SIDEPANEL.LUA")
STATS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\STATS.LUA")
GLOBAL_FADE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GLOBAL_FADE.LUA")
DIALOG_BOX = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX.LUA")
AFTER_LIGHTING_OPAQUE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\AFTER_LIGHTING_OPAQUE.LUA")
AFTER_TRANSPARENCE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\AFTER_TRANSPARENCE.LUA")
LAST_PARALLEL_RENDER = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\LAST_PARALLEL_RENDER.LUA")
FREEZE_ALL = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP_FREEZEALL.LUA")
GRASS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRASS.LUA")
ZBOXES = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\ZBOXES.LUA")
MIRROR = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\MIRROR.LUA")
SCREEN_SHOTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SCREEN_SHOTS.LUA")
LIV = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\LIV.LUA")
MAN_HUD = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_HUD.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_INTEL.LUA")
MAN_ANTIPUKE = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_ANTIPUKE.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_GAME.LUA")
PRERENDER = _CScript.S04260337395015127791801002349857(".\\LUA\\MAIN_PRERENDER.LUA")
INPUTS = _CScript.S04260337395015127791801002349857(".\\LUA\\INPUTS.LUA")
DEfaultLUA_Loading = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\LOADING_SCREEN.LUA")
defaultFont = _CScript.S04260337395015127791801002349857("Arial 12 a é€ FONT")
AA_HISTORY = _CScript.S04260337395015127791801002349857("W:%VR100 H:%VR100 B:4 T:4 Z:0 S:0 M:0 [AA_HISTORY_RENDER] VOID")
PREV_AA_HISTORY = _CScript.S04260337395015127791801002349857("W:%VR100 H:%VR100 B:4 T:4 Z:0 S:0 M:0 [PREV_AA_HISTORY_RENDER] VOID")
AMBIANT_LIGHT = Vector4(0, 0, 0, 0)
VR_AZIMUTH_AMPLIFICATOR = 0
VR_PITCH_AMPLIFICATOR = 0
EditedMatrix = Matrix()
CamMat_Huge = Vector4(0)
EarthActivated = false
SkyActivated = true
VolumetricFog = true
AllowMultithread = true
AllowStandByFeature = true
COMPUTE_FAST_LUMS = true
COMPUTE_SPRITE_FARM = true
EnableOcclusion = true

dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")

MediaCreateCallBack[DEBUGMENU] = function ()
	_EngineFuncs[359](_CScript.S04490185084381500306389702349857039(), "RegisterDebug")
end

RENDER_TRANSPARENCY_SPECIAL = true
RENDER_TRANSPARENCY = true
COMPUTE_LENS_FLARES = true
ComputeZPass = false
EVAL_TONEMAPPING = 1
DesktopMat = Matrix()
GlobalDarkFlah = 1
FrozeOcclusion = false
SimpleViewFocal = 1
DRAW_GRID = false
ANIM_SPEED = 0
modeinplace = 2
PARALLAX = true
PREV_PARALLAX = true
IK_IS_ACTIVATE = 1
ANIM_BLEND = 1
ACTION1 = 0
MODE_SSAO = 1
DOF_BLUR = 0
LEVEL1_SSAO = 40
LEVEL2_SSAO = 10
SSAO_COPYMODE = false
COMPUTE_SSR = 1
MAP_SSR_FACTOR = 1
SpecularFactor = 1
NO_SKINNING = 0
NO_INSTANCING = 0
NO_LOD = 0
NO_CULLING = false
NO_SYMETRIE = 0
NO_SYMETRIE_GMATRIXES = false
NO_BACKFACE = false
ENABLE_DECALS = true
ENABLE_DECALS3D = true
ENABLE_PARITCLES = true
ENABLE_AGGREGATE = true
DISABLE_STORE_TRANSP = false
RenderDebug = false
RenderInfo = 0
RenderInfoFilter = "*"
Render_BVS = false
Render_Probelight = false
Render_Occluders = false
Render_F12_Counter = 0
DisplayLight = false
SelfIllumStrength = 0.16666666666666666
ComputeProbelights = true
Probelight_P2 = 0.37
ProbeBounceFactor = 1
ModeFast = false

if PlatformIndex == 1 or PlatformIndex == 2 then
	ModeFast_Auto = false
else
	ModeFast_Auto = true
end

FPS_PANIC = 0
ModeFast_StatTable = {
	100,
	100,
	100,
	100
}
lockRightCam = false
DynamicOsampling = 1
PreviousDynamicOsampling = DynamicOsampling
UseBlurFog = false
BlackAndWhiteFactor = 0
DockMenuToRight = false
MiniMumOversampling = 0.65
ENABLE_TEMPORAL_AA = 1
ENABLE_INSTANCIATE_STEREO = true
ENABLE_INSTANCIATE_STEREO_X4 = true
modeSimpleViewPicking = false
modeSpectator = false

if _CScript.S06701413753424859944311602349857039() then
	modeSimpleView = true
	modeSpectator = true
end

modeCapture = false
modeCaptureFull = false
VARIABLE_RESOLUTION = true
FIXED_RESOLUTION = 100
WANTED_FPS = _CScript.S011107796376004455855535023498570398()
NEW_RESOLUTION_CMD = nil
CUR_RESOLUTION_STATE = 0
CameraRightMat = Matrix()
CameraLeftMat = Matrix()
EyeLeftMat = Matrix()
EyeRightMat = Matrix()
GlobalFocaleFactor = 1
NRENDER = nil
PRENDER = nil
ARENDER = nil
ACCUMRENDER = nil
VFRENDER = nil
ACCUMRENDER_Previous = nil
ACCUMRENDER_COPY = nil
Previous_ZRENDER = nil
ZRENDER = nil

function TransformFovDegToFocaleFactor(fovDeg)
	local halfFov = fovDeg * math.pi * 0.5 / 180
	local halfTan = math.tan(halfFov)

	return halfTan / 1
end

function SetGlobalFocaleFactor(focaleFactor)
	GlobalFocaleFactor = focaleFactor

	RL_SetGlobalFocaleFactor(GlobalFocaleFactor)
end

function SetGlobalFOV(fovDeg)
	SetGlobalFocaleFactor(TransformFovDegToFocaleFactor(fovDeg))
end

_2D_MODE = _CScript.S0006146701233222143203790234985703984() == 1

if _2D_MODE then
	modeSimpleView = true

	SetGlobalFOV(75)
end

function SetupBuffers()
	if RENDERLUA then
		NRENDER = _EngineFuncs[359](RENDERLUA, "NRENDER")
		PRENDER = _EngineFuncs[359](RENDERLUA, "PRENDER")
		ARENDER = _EngineFuncs[359](RENDERLUA, "ARENDER")
		ACCUMRENDER = _EngineFuncs[359](RENDERLUA, "ACCUMRENDER")
		VFRENDER = _EngineFuncs[359](RENDERLUA, "VFRENDER")
		ACCUMRENDER_Previous = _EngineFuncs[359](RENDERLUA, "ACCUMRENDER_Previous")
		ACCUMRENDER_COPY = _EngineFuncs[359](RENDERLUA, "ACCUMRENDER_COPY")
		Previous_ZRENDER = _EngineFuncs[359](RENDERLUA, "Previous_ZRENDER")
		ZRENDER = _EngineFuncs[359](RENDERLUA, "ZRENDER")
		ACCUM_SPEC_RENDER = _EngineFuncs[359](RENDERLUA, "ACCUM_SPEC_RENDER")
		TONEMAP_TMP0 = _EngineFuncs[359](TONEMAPPING, "TONEMAP_TMP0")

		RL_SetTONEMAP_TMP0(TONEMAP_TMP0[1])
		_EngineFuncs[353](RenderLoop_ForConstants, 9, ACCUM_SPEC_RENDER)
		_EngineFuncs[353](RenderLoop_ForConstants, 11, NRENDER)
		_EngineFuncs[353](RenderLoop_ForConstants, 12, PRENDER)
		_EngineFuncs[353](RenderLoop_ForConstants, 13, ARENDER)
		_EngineFuncs[353](RenderLoop_ForConstants, 14, ACCUMRENDER)
		_EngineFuncs[353](RenderLoop_ForConstants, 15, VFRENDER)
		_EngineFuncs[353](RenderLoop_ForConstants, 16, ACCUMRENDER_Previous)
		_EngineFuncs[353](RenderLoop_ForConstants, 17, ACCUMRENDER_COPY)
		_EngineFuncs[353](RenderLoop_ForConstants, 18, Previous_ZRENDER)
		_EngineFuncs[353](RenderLoop_ForConstants, 19, ZRENDER)
	end
end

function ForceSpectatorCamera(enabled)
	if not enabled then
		if modeSpectator then
			modeSimpleView = oldModeSimpleView or false
		end

		modeSpectator = false
	else
		oldModeSimpleView = modeSimpleView
		modeSimpleView = true
		modeSpectator = true
	end
end

BENCHMARK_MODE = false

function Halton(i, base)
	x = 1 / base
	v = 0

	while i > 0 do
		v = v + x * (i % base)
		i = math.floor(i / base)
		x = x / base
	end

	return v * 1 - 0.5
end

tempAA = {}

for k = 1, 64 do
	tempAA[k] = {
		Halton(k, 2),
		Halton(k, 3)
	}
end

ModeFastVarResFactor = 0
OoParityMode = true
FastRotateTime = 0
FastTransTime = 0
LastCameraDir = nil
LastCameraTrans = nil

function DynamicOverSamplingHeuristic()
	if NEW_RESOLUTION_CMD ~= nil then
		if NEW_RESOLUTION_CMD == 0 then
			VARIABLE_RESOLUTION = true
		else
			VARIABLE_RESOLUTION = false
			FIXED_RESOLUTION = NEW_RESOLUTION_CMD
		end

		CUR_RESOLUTION_STATE = NEW_RESOLUTION_CMD
		NEW_RESOLUTION_CMD = nil
	elseif VARIABLE_RESOLUTION then
		CUR_RESOLUTION_STATE = 0
	else
		CUR_RESOLUTION_STATE = FIXED_RESOLUTION
	end

	if PlatformIndex ~= 1 and PlatformIndex ~= 2 then
		local CurCameraDir = -HeadMat.K:Normalize(true)

		if LastCameraDir then
			local newTime = _CScript.S09231836102136961342571202349857039()
			local cross = LastCameraDir^CurCameraDir
			local sinAngle = _CScript.S10000117817941295821743802349857(cross)

			if sinAngle > 0.05 and newTime > FastRotateTime + 500 then
				FastRotateTime = newTime
				VolatileDynamicOsampling = VolatileDynamicOsampling - 0.15
			end
		end

		LastCameraDir = CurCameraDir
	end

	CurTeleport = false
	local CurCameraTrans = HeadMat.T

	if LastCameraTrans then
		local newTime = _CScript.S09231836102136961342571202349857039()
		local dist = _CScript.S10000117817941295821743802349857(LastCameraTrans - CurCameraTrans)

		if dist > 500 and newTime > FastTransTime + 500 then
			FastTransTime = newTime
			VolatileDynamicOsampling = VolatileDynamicOsampling - 0.15
			CurTeleport = true
		end
	end

	LastCameraTrans = CurCameraTrans
	local chgVarRes = _EngineFuncs[352](WORLDAI, 25)

	if chgVarRes ~= nil and chgVarRes ~= 0 then
		VolatileDynamicOsampling = VolatileDynamicOsampling + chgVarRes * 0.01

		_EngineFuncs[353](WORLDAI, 25, 0)
	end

	local FRAMBUFSIZEG = _CScript.S021707539534492259773153023498570398()
	VolatileDynamicOsampling = VolatileDynamicOsampling or 1
	local PreviousOO = VolatileDynamicOsampling
	local VDOO = 4 * FRAMBUFSIZEG.x / _CScript.S0384120835177331799937850234(FRAMBUFSIZEG.x, FRAMBUFSIZEG.y)
	local Mult = math.floor(128 / VDOO)

	if Mult > 0 then
		VDOO = VDOO * Mult
	end

	if BENCHMARK_MODE then
		VolatileDynamicOsampling = 1
	elseif VARIABLE_RESOLUTION then
		local WANTED_MS = 9 * WANTED_FPS / 90
		local THRESHOLD = 0.5
		local GPULOAD = _CScript.S068509484125982967773179023498570398425()
		local GPUStandardDeviation = _CScript.S009311396834302633588121023498570398425146325278481()
		local WANTED_PERCENT = nil

		if PlatformIndex == 0 then
			GPULOAD = GPULOAD * WANTED_FPS / _CScript.S09160201608555833597128002349857039842()
			WANTED_PERCENT = math.min(math.max(50, 85 - GPUStandardDeviation * 5), 100)
		else
			WANTED_PERCENT = math.min(math.max(50, 90 - GPUStandardDeviation * 3), 100)
		end

		if GPULOAD > 0 then
			local coef = ModeFastVarResFactor * 0.1 + 1
			local GPUTIME_DLT = math.abs(GPULOAD * coef - WANTED_PERCENT) * 0.25
			GPUTIME_DLT = GPUTIME_DLT - THRESHOLD

			if GPUTIME_DLT < 0 then
				GPUTIME_DLT = 0
			end

			GPUTIME_DLT = GPUTIME_DLT * 0.0125 * 1

			if WANTED_PERCENT < GPULOAD * coef then
				VolatileDynamicOsampling = VolatileDynamicOsampling * (1 - GPUTIME_DLT)
			else
				VolatileDynamicOsampling = VolatileDynamicOsampling * (GPUTIME_DLT * 0.25 * 0.5 + 1)
			end
		else
			local GPUTIME = _CScript.S0092078627288721860892570234985703()
			local GPUTIME_DLT = math.abs(GPUTIME - WANTED_MS)
			GPUTIME_DLT = GPUTIME_DLT - 0.05

			if GPUTIME_DLT < 0 then
				GPUTIME_DLT = 0
			end

			GPUTIME_DLT = GPUTIME_DLT * 0.0125 * 2

			if WANTED_MS < GPUTIME then
				VolatileDynamicOsampling = VolatileDynamicOsampling * (1 - GPUTIME_DLT)
			else
				VolatileDynamicOsampling = VolatileDynamicOsampling * (GPUTIME_DLT * 0.125 * 0.25 + 1)
			end
		end

		if VolatileDynamicOsampling < MiniMumOversampling then
			VolatileDynamicOsampling = MiniMumOversampling
		end

		if VolatileDynamicOsampling > 1 then
			VolatileDynamicOsampling = 1
		end
	else
		VolatileDynamicOsampling = FIXED_RESOLUTION / 100
	end

	local Ret = math.floor(FRAMBUFSIZEG.x * VolatileDynamicOsampling / VDOO)
	MiniVolatile = MiniVolatile or Ret
	PrevRetLimitUp = PrevRetLimitUp or Ret
	Ret = Ret * VDOO / FRAMBUFSIZEG.x

	if Ret > 1 then
		Ret = 1
	end

	return Ret
end

BlocFastMode = 0
LastModeFastLength = 0
FastModeUsed = false
FastModeFrame = false

function FastModeHeuristic()
	Reference_GPU_Time = Reference_GPU_Time or 1
	PreviousModeFast = ModeFast
	local dt = _CScript.S0920048163272665575829650234985703984()

	if ModeFast or ModeFast_Auto then
		FastCounterTest = FastCounterTest or 0
		FastCounterTest = FastCounterTest + 1

		if FastCounterTest > 1 then
			FastCounterTest = 0
		end

		if modeSimpleView then
			Reference_GPU_Time = 1
		end

		ModeFast_StatTable[3] = nil

		table.insert(ModeFast_StatTable, 1, WANTED_FPS / (1 / (dt * 0.001)))

		if FastCounterTest > 0 and BlocFastMode == 0 then
			if Reference_GPU_Time > 1.2 and not Render_BVS and RenderInfo == 0 then
				ModeFast = true
			else
				ModeFast = false
			end
		else
			Reference_GPU_Time = ModeFast_StatTable[1]

			if Reference_GPU_Time < ModeFast_StatTable[2] then
				Reference_GPU_Time = ModeFast_StatTable[2]
			end

			if Reference_GPU_Time < ModeFast_StatTable[3] then
				Reference_GPU_Time = ModeFast_StatTable[3]
			end

			if not ModeFast_Auto then
				Reference_GPU_Time = 2
			end
		end
	end

	FastModeUsed = ModeFast and BlocFastMode == 0
	FastModeFrame = FastModeUsed and FastCounterTest > 0

	if FastModeUsed then
		TEMPORAL_AA_INIBITOR = 1
	else
		if TEMPORAL_AA_INIBITOR then
			TEMPORAL_AA_INIBITOR = TEMPORAL_AA_INIBITOR - 1
		end

		if TEMPORAL_AA_INIBITOR == 0 then
			TEMPORAL_AA_INIBITOR = nil
		end
	end

	ModeFastVarResFactor = ModeFastVarResFactor * 0.75

	if FastModeUsed then
		ModeFastVarResFactor = ModeFastVarResFactor + 1
	end

	if BlocFastMode > 0 then
		BlocFastMode = BlocFastMode - dt

		if BlocFastMode < 0 then
			BlocFastMode = 0
		end
	end

	if FastModeUsed and ModeFast_Auto then
		LastModeFastLength = LastModeFastLength + dt

		if LastModeFastLength > 250 then
			BlocFastMode = 10000
		end
	else
		LastModeFastLength = 0
	end
end

UITable = {
	DRAW_WIRED = 0,
	SHADOW = true,
	DRAW_GRID = false,
	FLASH_MATTEST = 1,
	DRAW_BV = 0,
	DRAW_INFO = 0,
	ANIMATE = 1
}
SHADOW_LIGHTS = true
SHADOW = true
local DemoMode = false
local NoErrorMode = false

function GetDrawGrid()
	return DRAW_GRID
end

function SetDrawGrid(val)
	DRAW_GRID = val
end

function SetRenderDebug(val)
	RenderDebug = val
end

function GetSSAOMode()
	return MODE_SSAO
end

function SetSSAOMode(val)
	MODE_SSAO = val
end

AtmospherOverRide = nil

function SetSkydome(enable, OverRidVect_RadiusW)
	SkyActivated = enable == nil or enable
	AtmospherOverRide = OverRidVect_RadiusW

	if not SkyActivated then
		AtmospherOverRide = nil

		_EngineFuncs[359](CASCADE_SHADOWMAP_DEFERED, "SetBlackBackGround")
	end
end

function SetBlurFog(enable)
	UseBlurFog = enable
end

function SetSimpleViewFocal(fov)
	SimpleViewFocal = fov
end

function GetViewportTest()
	return modeSimpleView
end

function SetViewportTest(val)
	modeSimpleView = false

	if val == 1 or val == true then
		modeSimpleView = true
	end

	ENABLE_INSTANCIATE_STEREO = not modeSimpleView
	ENABLE_INSTANCIATE_STEREO_X4 = not modeSimpleView
end

function GetShadowLights()
	return SHADOW_LIGHTS
end

function SetShadowLights(val)
	SHADOW_LIGHTS = val
end

function GetShadowEnable()
	return SHADOW
end

function SetShadowEnable(val)
	SHADOW = val
end

HeadMat_Out = Matrix()
HeadMat = Matrix()
EditorMode = false
GamePaused = false
BotSpyMat = nil

function SetRenderCamera(CamMatrix, Mode)
	HeadMat = CamMatrix

	if BotSpyMat then
		HeadMat = BotSpyMat
		HeadMat.T = HeadMat.T + HeadMat.J * 20 + HeadMat.K * 60 + HeadMat.I * 60

		_FFILocalFuncs[153](HeadMat, "I", -0.2)
		SetGlobalFocaleFactor(1)
	end

	EditorMode = Mode
end

function SetModeCapture(val, full)
	modeCapture = val
	modeCaptureFull = full

	_EngineFuncs[356](MAN_HUD, "ForceHideHUD", modeCapture)
	_EngineFuncs[356](MAN_INTEL, "ForceHideIntels", modeCapture)
	_EngineFuncs[356](MAN_ANTIPUKE, "ForceHideBlinders", modeCapture)
	_EngineFuncs[356](MAN_GAME, "CaptureModeChanged", modeCapture)

	local playerLUA = _EngineFuncs[352](WORLDAI, 44)

	if playerLUA then
		if modeCaptureFull and not modeSpectator then
			_EngineFuncs[356](playerLUA, "HideHelmet")
		else
			_EngineFuncs[356](playerLUA, "ShowHelmet")
		end
	end
end

function FreezeAll(go)
	if not _CScript.S03701129948986181191568602349857039842514() then
		return
	end

	_CScript.S07380971227376869513807302349857039(27, "======= FREEZEALL =======")

	GamePaused = not go

	_EngineFuncs[387](188, "//", not GamePaused, modeSpectator, EditorMode, HeadMat, ENABLE_AGGREGATE, modeSimpleViewPicking)
	_CScript.S0215117396319475208367910234985703984251()
	_CScript.S006706061956243018566056023498570398425146()
	_EngineFuncs[359](GRASS, "FreezeGrass")
	_EngineFuncs[359](GRASS, "Grass_AddSphere", HeadMat.T, 200)

	if _CScript.S0427097092706268675145110234985703984251(GRASS) then
		_EngineFuncs[359](GRASS, "SetGrassParameters")
	end

	_EngineFuncs[381](188)
	_CScript.S0218093593787926786541540234985703984251()
	_CScript.S0740123054989234860206930234985703(27)

	local mat, mode = _EngineFuncs[357](CAMERALUA, "GetRenderingCam")

	SetRenderCamera(mat, mode)

	if OldGameCamera ~= nil then
		CorrectivVRC = _FFILocalFuncs[159](OldGameCamera) * mat
	end

	OldGameCamera = _EngineFuncs[352](WORLDAI, 10)

	RL_SetPrerenderParam(HeadMat, CopyProj)
end

Angle = 0
MyShaderCopy = _EngineFuncs[292]("\tRETURN((FETCH_B(tx0,TexCoord)));\n")
MyShaderSet0 = _EngineFuncs[292]("\tRETURN(vector0);\n")
MyShaderCopyToMirror = _EngineFuncs[292]("\tRETURN((FETCHCLAMP_B(tx0,(TexCoord+float2(0,-0.5)) * float2(0.5,1.0) + float2(0,0.5))));\n")
WorldMat = Matrix()

_EngineFuncs[305]()

if BENCHMARK_MODE then
	ModeFast = false
	ModeFast_Auto = false
	VARIABLE_RESOLUTION = false
end

function RenderParameter(Viewport, ScreenViewport, Camera, rightCamera, Camera_Huge, PID, ProjM, u, IsProbeLight, IsSecondaryRendering, SecondaryRequireFlags, StencilIndex, DrawOcclusionIndex)
	_CScript.S01641708550801850494754502349857039842514()
	_FFILocalFuncs[176](Viewport)
	_FFILocalFuncs[173](true, true)

	WorldMat = Camera:Clone()
	WorldMat.T = WorldMat.T + WorldMat.K * -100000

	_CScript.S0144022757359343881487210234985703984(ProjM, Camera, WorldMat)
	_FFILocalFuncs[241](PID)

	local SelfIllumStrengthLocal = SelfIllumStrength

	if IsProbeLight then
		SelfIllumStrengthLocal = SelfIllumStrengthLocal * 1
	end

	if IsSecondaryRendering then
		_CScript.S015815983420902845475680023498570398425146325(SecondaryRequireFlags)
	else
		_CScript.S015815983420902845475680023498570398425146325(1)
	end

	_EngineFuncs[359](RENDERLUA, "RENDER_OPAQUE", Viewport, ScreenViewport, SelfIllumStrengthLocal, ComputeZPass, DrawOcclusionIndex, IsProbeLight)
	_CScript.S014217847586933109595928023498570398425146325(0)
	_CScript.S015815983420902845475680023498570398425146325(0)
	_FFILocalFuncs[241](0)
end

function RegisterDebug()
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Debug", "Render BVS", "Render_BVS", "Render_BVS", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Debug", "Lock Right Camera", "lockRightCam", "lockRightCam", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Debug", "Draw Grid", "GetDrawGrid", "SetDrawGrid", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Debug", "Draw Wired", "DrawWired", "DrawWired", RENDERLUA)
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Debug", "Render Debug", "RenderDebug", "RenderDebug", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Debug", "Render Infos", "RenderInfo", "RenderInfo", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Debug", "Render Infos Filter", "RenderInfoFilter", "RenderInfoFilter", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Debug", "LUA Multithread", "AllowMultithread", "AllowMultithread", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "VR Mode", "GetViewportTest", "SetViewportTest", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "No Skinning", "NO_SKINNING", "NO_SKINNING", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "No Instancing", "NO_INSTANCING", "NO_INSTANCING", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "No LOD", "NO_LOD", "NO_LOD", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "No Culling", "NO_CULLING", "NO_CULLING", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "No Backface", "NO_BACKFACE", "NO_BACKFACE", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Shadow Lights", "GetShadowLights", "SetShadowLights", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Shadow Enable", "GetShadowEnable", "SetShadowEnable", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Transparency", "RENDER_TRANSPARENCY", "RENDER_TRANSPARENCY", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Transparency Special", "RENDER_TRANSPARENCY_SPECIAL", "RENDER_TRANSPARENCY_SPECIAL", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Lens Flares", "COMPUTE_LENS_FLARES", "COMPUTE_LENS_FLARES", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Display Light", "DisplayLight", "DisplayLight", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Luminosity", "GLOBAL_DARK", "GLOBAL_DARK", _CScript.S04490185084381500306389702349857039(), 0, 2)
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "SSAO", "GetSSAOMode", "SetSSAOMode", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "SSAO Copy Mode", "SSAO_COPYMODE", "SSAO_COPYMODE", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Probe Lights", "ComputeProbelights", "ComputeProbelights", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "SelfIllumStrength", "SelfIllumStrength", "SelfIllumStrength", _CScript.S04490185084381500306389702349857039(), 0, 1, 0.05)
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Temporal AA", "ENABLE_TEMPORAL_AA", "ENABLE_TEMPORAL_AA", _CScript.S04490185084381500306389702349857039(), 0, 1, 0.5)
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Cascade Shadowmap Defered", "CASCADE_SHADOWMAP_DEFERED", "CASCADE_SHADOWMAP_DEFERED", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "SSR", "COMPUTE_SSR", "COMPUTE_SSR", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Fast Mode", "ModeFast", "ModeFast", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "ComputeZPass", "ComputeZPass", "ComputeZPass", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Aggregate", "ENABLE_AGGREGATE", "ENABLE_AGGREGATE", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "EnableOcclusion", "EnableOcclusion", "EnableOcclusion", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "FrozeOcclusion", "FrozeOcclusion", "FrozeOcclusion", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Stereo X4", "ENABLE_INSTANCIATE_STEREO_X4", "ENABLE_INSTANCIATE_STEREO_X4", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Render", "Variable resolution", "VARIABLE_RESOLUTION", "VARIABLE_RESOLUTION", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Scene", "Activated Sky", "SkyActivated", "SkyActivated", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "Scene", "Activate Earth", "EarthActivated", "EarthActivated", _CScript.S04490185084381500306389702349857039())
end

MRT_STRUCT_Depth = [[
#undef RETURN_TYPE
struct RT__ {
    float4 Colour   : SV_Target;
//    float Depth     : SV_Depth;
};
#define RETURN_TYPE RT__
#undef RETURN_SEMANTIC
#define RETURN_SEMANTIC
]]
MyShaderCopy_Color_And_Z = _EngineFuncs[292]([[
	RETURN_TYPE M;
	M.Colour 	= FETCH_B(tx0,TexCoord);
//	M.Depth 	= FETCH_P(tx1,TexCoord).x;
	RETURN(M);
]], MRT_STRUCT_Depth)
MRT_STRUCT_Resolve = [[
#undef RETURN_TYPE
struct RT__ {
    float4 Colour  : SV_Target0;
    float TrueDepth     : SV_Depth;
};
#define RETURN_TYPE RT__
#undef RETURN_SEMANTIC
#define RETURN_SEMANTIC
]]
MyShaderCopy_X4_Outer = _EngineFuncs[292]([[
	RETURN_TYPE M;
	float2 TC = TexCoord;
#define FETCH_COLOR(t,a) 	FETCH_B(t,a)
#define FETCH_Z(t,a) 	FETCH_P(t,a)
	TC.y += vector2.y;
	TC.xy *= 0.5;
	M.Colour = FETCH_COLOR(tx0,TC);
	M.TrueDepth = FETCH_Z(tx1,TC).x;
	RETURN(M);
]], MRT_STRUCT_Resolve)
MyShaderCopy_X4_Inner = _EngineFuncs[292]([[
	RETURN_TYPE M;
	float2 UV = (TexCoord.xy*float2(0.25,0.5)+vector1.xy)*vector2.xy;
	float4 RetColor = FETCH_P(tx0,UV);
	float RetZ = FETCH_P(tx1,UV).x;
	
	float2 MM = max(abs(TexCoord.xy-0.5)*10.0-4.0,0);]] .. "float BORDERF = max(MM.x,MM.y);" .. [[
	if (BORDERF > 0.0) 
	{
		BORDERF = clamp(BORDERF*1.05 , 0,1);
		// Border blending 
		MM = (float2)TargetCoord;
		//MM =(MM * vector2.zw)*vector2.xy*2+float2(0,0.5)*vector2.xy;
		MM =(MM * vector2.zw )*0.5+float2(0,0.5)*vector2.xy;
		RetColor=  lerp(RetColor,FETCH_P(tx0,MM),BORDERF) * vector1.w;
		RetZ = lerp(RetZ,FETCH_P(tx1,MM).x,BORDERF);
	}

	M.Colour = RetColor;
	M.TrueDepth = RetZ;
	RETURN(M);
]], MRT_STRUCT_Resolve)
TestVectorFlow = _EngineFuncs[292]([[
	uint cvf = LOAD(itx0, TargetCoord.xy).x;
	float3 vf = UncompressVector(cvf);
	return float4(vf.xyz * 0.1f + 0.1,1);
]], "\tTexture2D<uint> itx0: register (t0);\n" .. Vector3DConversion)

function ResolveX4(Viewport, V1_BB, V2_BB, Zbuff, DestBuff, AccumSave, DOOsmpl)
	_CScript.S0167054426215364986506080234985703984251("Resolve X4")

	local SizeZBuf = _CScript.S043300792042873622743434023498570(Zbuff)
	local Multiplier = DOOsmpl
	local UVCoords = Vector4(Viewport.x * 4, Viewport.y, Viewport.z * 4, Viewport.w)
	local Size = Vector4(0, 0, SizeZBuf.x, SizeZBuf.y) * Multiplier

	_FFILocalFuncs[178](DestBuff)
	_EngineFuncs[317]()
	_EngineFuncs[322]()
	_CScript.S02071769971596940578820602349857039842514()

	local LocalOversampling = 1 / DOOsmpl
	local OoOversampling = DOOsmpl

	_FFILocalFuncs[195]()
	_FFILocalFuncs[173](true, false)
	_CScript.S0891183274272391766701500234985703984(0, AccumSave)
	_CScript.S0891183274272391766701500234985703984(1, _CScript.S088415925969664529209780023498570398425146325278(Zbuff))
	_CScript.S089301670716120038480552023498570398(0, Vector4(V1_BB.x * -0.125 + 0.125, V1_BB.y * 0.25 + 0.75, 4 * V1_BB.z, 2 * V1_BB.w))
	_CScript.S089301670716120038480552023498570398(1, Vector4(V2_BB.x * -0.125 + 0.375, V2_BB.y * 0.25 + 0.75, 4 * V2_BB.z, 2 * V2_BB.w))
	_CScript.S089301670716120038480552023498570398(2, Vector4(LocalOversampling, OoOversampling, Viewport.w, 1 / (Viewport.w * Viewport.w)))
	_FFILocalFuncs[174](Size)

	local vecSize = Vector4(Size.z, Size.w, Size.z, Size.w)
	local Magic1 = Vector4(0.5, 0.5, 0.5, 0.5) - _FFILocalFuncs[210](Vector4(V1_BB.x, V1_BB.y * -1)) * 0.5 + Vector4(-1 / V1_BB.z, -1 / V1_BB.w, 1 / V1_BB.z, 1 / V1_BB.w) * 0.5
	Magic1 = _FFILocalFuncs[211](Magic1, Vector4(0.5, 1, 0.5, 1))
	local Magic2 = Vector4(0.5, 0.5, 0.5, 0.5) - _FFILocalFuncs[210](Vector4(V2_BB.x, V2_BB.y * -1)) * 0.5 + Vector4(-1 / V2_BB.z, -1 / V2_BB.w, 1 / V2_BB.z, 1 / V2_BB.w) * 0.5
	Magic2 = _FFILocalFuncs[211](Magic2, Vector4(0.5, 1, 0.5, 1)) + Vector4(0.5, 0, 0.5, 0)

	_CScript.S012011197771252570501030023498570(Size, UVCoords, MyShaderCopy_X4_Outer)

	local vpInner = _FFILocalFuncs[211](vecSize, Magic1)

	_CScript.S089301670716120038480552023498570398(1, Vector4(0, 0, 0, ENABLE_INSTANCIATE_STEREO_X4_DEBUG))
	_CScript.S089301670716120038480552023498570398(2, Vector4(OoOversampling, OoOversampling, 1 / SizeZBuf.x, 1 / SizeZBuf.y))
	_FFILocalFuncs[174](Vector4(0, 0, SizeZBuf.x * 0.5, SizeZBuf.y) * OoOversampling)
	_CScript.S01181055763692645060762502349857(vpInner, MyShaderCopy_X4_Inner)

	vpInner = _FFILocalFuncs[211](vecSize, Magic2)

	_CScript.S089301670716120038480552023498570398(1, Vector4(0.25, 0, 0, ENABLE_INSTANCIATE_STEREO_X4_DEBUG))
	_FFILocalFuncs[174](Vector4(SizeZBuf.x * 0.5, 0, SizeZBuf.x, SizeZBuf.y) * OoOversampling)
	_CScript.S01181055763692645060762502349857(vpInner, MyShaderCopy_X4_Inner)
	_FFILocalFuncs[174]()
	_CScript.S00811662285112949213103702349857039842()
end

function ResolveX4_Reverse(V1_BB, V2_BB, BuffDst, BuffSrc)
	_CScript.S0167054426215364986506080234985703984251("Resolve X4 Reverse")
	_FFILocalFuncs[178](BuffSrc)

	local Size = _CScript.S01100492263521379739287002349857039842()

	_EngineFuncs[317]()
	_EngineFuncs[322]()
	_FFILocalFuncs[195]()
	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[173](false, false)
	_CScript.S0891183274272391766701500234985703984(0, BuffDst)
	_CScript.S01181055763692645060762502349857(Vector4(0, Size.y * 0.5, Size.x * 0.5, Size.y), MyShaderCopy)
	_CScript.S0121056688927032543407770234985(Vector4(0, Size.y * 0, Size.x * 0.25, Size.y * 0.5), Vector4(0.25, 0.5, 0.25, 0.5) - _FFILocalFuncs[210](Vector4(V1_BB.x * 0.5, V1_BB.y * -1)) * 0.5 + Vector4(-0.5 / V1_BB.z, -1 / V1_BB.w, 0.5 / V1_BB.z, 1 / V1_BB.w) * 0.5, MyShaderCopy)
	_CScript.S0121056688927032543407770234985(Vector4(Size.x * 0.25, Size.y * 0, Size.x * 0.5, Size.y * 0.5), Vector4(0.25, 0.5, 0.25, 0.5) - _FFILocalFuncs[210](Vector4(V2_BB.x * 0.5, V2_BB.y * -1)) * 0.5 + Vector4(-0.5 / V2_BB.z + 1, -1 / V2_BB.w, 0.5 / V2_BB.z + 1, 1 / V2_BB.w) * 0.5, MyShaderCopy)
	_FFILocalFuncs[178](BuffDst)
	_FFILocalFuncs[195]()
	_CScript.S0891183274272391766701500234985703984(0, BuffSrc)
	_CScript.S01181055763692645060762502349857(Vector4(0, 0, Size.x, Size.y), MyShaderCopy)
	_CScript.S00811662285112949213103702349857039842()
end

CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
ProbeViewports = {}
SunDir = Vector4(-1, 0, 0, 0)
InitLoopDone = false

function InitDoLoop()
	if not _EngineFuncs[352](DEfaultLUA_Loading, 0) then
		return
	end

	_EngineFuncs[371](AllowStandByFeature)

	InitLoopDone = true

	_CScript.S01130838515031865401393502349857039842514632527()

	if not NRENDER then
		SetupBuffers()
	end

	if modeSimpleView then
		ENABLE_INSTANCIATE_STEREO = false
		ENABLE_INSTANCIATE_STEREO_X4 = false
	end

	_EngineFuncs[353](WORLDAI, 34, SHADOW)

	local WindowSize = _CScript.S0112003957209353014246120234985703984()
	local FRAMBUFSIZEG = _CScript.S021707539534492259773153023498570398()
	PreviousDynamicOsampling = DynamicOsampling
	DynamicOsampling = DynamicOverSamplingHeuristic()

	if modeSimpleView then
		local maxDynO = (FRAMBUFSIZEG.x - 513) / FRAMBUFSIZEG.x

		if maxDynO < DynamicOsampling then
			DynamicOsampling = maxDynO
		end
	end

	if FILLRATE_TEST then
		DynamicOsampling = 0.25
		DynamicOsampling = DynamicOsampling
	end

	WindowTexCoordMin = Vector2(0, 0)
	WindowTexCoordMax = Vector2(1, 1)
	MouseCoordScale = Vector2(DynamicOsampling * FRAMBUFSIZEG.x * (WindowTexCoordMax.x - WindowTexCoordMin.x) / WindowSize.x, DynamicOsampling * FRAMBUFSIZEG.y * (WindowTexCoordMax.y - WindowTexCoordMin.y) / WindowSize.y)
	MouseCoordOffset = Vector2(DynamicOsampling * FRAMBUFSIZEG.x * WindowTexCoordMin.x, DynamicOsampling * FRAMBUFSIZEG.y * WindowTexCoordMin.y)
	StereoMouseCoordScale = MouseCoordScale:Clone()
	StereoMouseCoordOffset = MouseCoordOffset:Clone()

	if not ENABLE_INSTANCIATE_STEREO_X4 and ENABLE_INSTANCIATE_STEREO then
		StereoMouseCoordScale.x = StereoMouseCoordScale.x * 2
		StereoMouseCoordOffset.x = StereoMouseCoordOffset.x * 2
	end

	FPS_PANIC = FPS_PANIC * 0.95

	if _CScript.S0915175020539237645347040234985703984251463252() < 87 then
		FPS_PANIC = 1
	end

	local SHADOW_QUALITY_FREQUENCY = 1

	if DynamicOsampling > 0.95 or modeSpectator or modeSimpleView then
		SHADOW_QUALITY_FREQUENCY = 2
	end

	if PlatformIndex == 1 or PlatformIndex == 2 then
		SHADOW_QUALITY_FREQUENCY = 1
	end

	RL_SetShadowParam(SHADOW, SHADOW_QUALITY_FREQUENCY)

	RenderParams = _EngineFuncs[357](GRAPHICLISTS, "RenderParams")
	local FocaleLeft = _FFILocalFuncs[255](0) * GlobalFocaleFactor
	local FocaleRight = _FFILocalFuncs[255](1) * GlobalFocaleFactor
	OriginaleFocal_L = FocaleLeft * 1
	OriginaleFocal_R = FocaleRight * 1

	if VIRTUALSCALE_FACOTR > 0.005 then
		VIRTUALSCALE_L = _FFILocalFuncs[163](_FFILocalFuncs[203](), Vector4(0.6, 0.6, 0.6, 0.6), VIRTUALSCALE_FACOTR)
		local VIRTUALSCALE_R = Vector4(VIRTUALSCALE_L.z, VIRTUALSCALE_L.y, VIRTUALSCALE_L.x, VIRTUALSCALE_L.w)
		FocaleLeft = _FFILocalFuncs[211](FocaleLeft, VIRTUALSCALE_L)
		FocaleRight = _FFILocalFuncs[211](FocaleRight, VIRTUALSCALE_R)

		_CScript.S0985053624781694745232510234985703984251463(VIRTUALSCALE_L, VIRTUALSCALE_R)
	else
		VIRTUALSCALE_L = nil
	end

	RL_SetFocalesCorrections(FocaleLeft, FocaleRight)

	ENABLE_INSTANCIATE_STEREO_X4_Local = ENABLE_INSTANCIATE_STEREO_X4
	Stereo_X4 = ENABLE_INSTANCIATE_STEREO_X4_Local
	ViewportsSRC = {}
	ForceRecomputeLod = false
	SectorActivate = true

	if modeSimpleView then
		ViewportsSRC[1] = {
			VwprtFull = Vector4(0, 0, WindowTexCoordMax.x, WindowTexCoordMax.y)
		}
		ViewportsSRC[1].Vwprt = ViewportsSRC[1].VwprtFull * DynamicOsampling
		ViewportsSRC[1].Camera = _FFILocalFuncs[156](CameraLeftMat, CameraRightMat, 0.5)
		ViewportsSRC[1].Focale = FocaleLeft * SimpleViewFocal

		if modeSpectator then
			ForceRecomputeLod = true
			SectorActivate = false

			SetModeCapture(true, true)

			ViewportsSRC = _EngineFuncs[359](MODECAST, "MODECAST_ComputeViewports", ViewportsSRC, DynamicOsampling) or ViewportsSRC
		end

		MiniMumOversampling = 0.65
	else
		MiniMumOversampling = 0.75
		modeSpectator = false
		local offX = 0.5

		for x = 0, 1 do
			local XFactor = 0.5

			if Stereo_X4 then
				XFactor = 0.25
			end

			ViewportsSRC[#ViewportsSRC + 1] = {
				VwprtFull = Vector4(x * XFactor, 0, (x + 1) * XFactor, WindowTexCoordMax.y),
				Vwprt = Vector4(x * XFactor, 0, (x + 1) * XFactor, WindowTexCoordMax.y) * DynamicOsampling
			}
		end

		ViewportsSRC[1].Camera = nil
		ViewportsSRC[1].Focale = FocaleLeft:Clone()
		ViewportsSRC[2].Camera = nil
		ViewportsSRC[2].Focale = FocaleRight:Clone()
	end

	FastModeHeuristic()

	SpherifyParam = HeadMat.T:Clone()
	SpherifyParam.w = SPHERE_Radius

	if ComputeProbelights then
		_CScript.S07380971227376869513807302349857039(7, "Probe lights")

		local editorRenderProbelight = EditorMode and _EngineFuncs[352](WORLDAI, 18)
		ProbeViewports = _EngineFuncs[359](PROBELIGHTS_LUA, "GetProbelightViewport", HeadMat, editorRenderProbelight or Render_Probelight)

		_CScript.S0740123054989234860206930234985703(7)
	end

	RL_SetGlobalsV(Stereo_X4, DynamicOsampling, modeSpectator, PreviousDynamicOsampling)

	Viewports = {}

	for u = 1, #ViewportsSRC do
		if (ViewportsSRC[u].Vwprt.z - ViewportsSRC[u].Vwprt.x) * (ViewportsSRC[u].Vwprt.y - ViewportsSRC[u].Vwprt.w) < 0 and ViewportsSRC[u].Vwprt.x < 0.99 and ViewportsSRC[u].Vwprt.y < 0.99 then
			Viewports[#Viewports + 1] = ViewportsSRC[u]
		end
	end

	if FastModeFrame and Viewports[2] then
		Viewports[1].IsFullyInterpolated = true
		Viewports[2].IsFullyInterpolated = true
	end

	if ENABLE_INSTANCIATE_STEREO then
		ViewportsSRC[1].StereoMode = 1

		if ViewportsSRC[2] then
			ViewportsSRC[2].StereoMode = 2
		end
	end

	if ComputeProbelights then
		for u = 1, #ProbeViewports do
			Viewports[#Viewports + 1] = ProbeViewports[u]
		end

		ProbeViewports = {}
	end

	local Numb = _CScript.S002917129185647812613225023498570(AdditionalRenderTexture_BAG)
	local aty = 1
	local probe_x_side = 128 / FRAMBUFSIZEG.x
	local probe_y_side = 128 / FRAMBUFSIZEG.y

	for uiui = 1, Numb do
		local RT_Camera, RT_Focale, RT_MediaTextureIndex, RT_Near, RT_Flags, RT_RequireFlags = _EngineFuncs[389](AdditionalRenderTexture_BAG, uiui - 1)
		local SS = _CScript.S043300792042873622743434023498570(RT_MediaTextureIndex)

		if SS then
			local x0 = 1 - SS.x / FRAMBUFSIZEG.x
			local x1 = 1
			local y0 = aty - SS.y / FRAMBUFSIZEG.y
			local y1 = aty
			aty = y0
			local has_error = false

			if aty < probe_y_side then
				x0 = x0 - probe_x_side
				x1 = x1 - probe_x_side

				if x0 < 0.5 then
					_EngineFuncs[351]("Clipping with 4X!")

					has_error = true
				end

				if y0 < 0 then
					_EngineFuncs[351]("Additional render target does not fit")

					has_error = true
				end
			end

			if not has_error then
				local NewVPort = {
					Camera = RT_Camera,
					Vwprt = Vector4(x0, y0, x1, y1)
				}
				NewVPort.VwprtFull = NewVPort.Vwprt
				NewVPort.NearClip = RT_Near
				NewVPort.Focale = RT_Focale
				NewVPort.IsSecondaryRendering = RT_MediaTextureIndex
				NewVPort.Flags = RT_Flags
				NewVPort.RequireFlags = RT_RequireFlags
				Viewports[#Viewports + 1] = NewVPort

				if bit.band(RT_Flags, 2) ~= 0 then
					NewVPort.Camera = _EngineFuncs[359](LIV, "ComputeCamera")
				end
			end
		end
	end

	for u = 1, #Viewports do
		Viewports[u].VwprtInPixels = Vector4(FRAMBUFSIZEG.x * Viewports[u].Vwprt.x, FRAMBUFSIZEG.y * Viewports[u].Vwprt.y, FRAMBUFSIZEG.x * Viewports[u].Vwprt.z, FRAMBUFSIZEG.y * Viewports[u].Vwprt.w)
		Viewports[u].StencilV = u
		Viewports[u].StencilV = u

		if u < 3 then
			Viewports[u].StencilV = Viewports[1].StencilV
		end
	end

	kBase = kBase or 1
	kBase = kBase + 1

	if kBase >= #tempAA then
		kBase = 1
	end

	if Stereo_X4 then
		local ratio = 0.5
		local viewportSize = Viewports[1].VwprtInPixels * 0.5
		local focale1 = Viewports[1].Focale
		local center1X = math_round((focale1.z + focale1.x) / (focale1.z - focale1.x) * viewportSize.z) / viewportSize.z
		local center1Y = math_round((focale1.w + focale1.y) / (focale1.w - focale1.y) * viewportSize.w) / viewportSize.w
		Viewports[1].V_BB = Vector4(center1X, -center1Y, 1 / ratio, 1 / ratio)
		local focale2 = Viewports[2].Focale
		local center2X = math_round((focale2.z + focale2.x) / (focale2.z - focale2.x) * viewportSize.z) / viewportSize.z
		local center2Y = math_round((focale2.w + focale2.y) / (focale2.w - focale2.y) * viewportSize.w) / viewportSize.w
		Viewports[2].V_BB = Vector4(center2X, -center2Y, 1 / ratio, 1 / ratio)
	end

	UAAX = 1
	UAAY = 1

	if Stereo_X4 then
		UAAY = UAAY * 2
	end

	for u = 1, #Viewports do
		Viewports[u].UAAX = 0
		Viewports[u].UAAY = 0

		if not Viewports[u].IsProbeLight then
			local nearClip = Viewports[u].NearClip or 1
			Viewports[u].ProjM = _FFILocalFuncs[196](Viewports[u].Focale, nearClip, 3000000)
			Viewports[u].Fov = 2 / (Viewports[u].Focale.z - Viewports[u].Focale.x)

			if ENABLE_TEMPORAL_AA > 0 and not TEMPORAL_AA_INIBITOR and not Viewports[u].IsSecondaryRendering then
				Viewports[u].UAAX = UAAX * tempAA[kBase][1] / (Viewports[u].VwprtInPixels.z - Viewports[u].VwprtInPixels.x) * ENABLE_TEMPORAL_AA
				Viewports[u].UAAY = UAAY * tempAA[kBase][2] / (Viewports[u].VwprtInPixels.w - Viewports[u].VwprtInPixels.y) * ENABLE_TEMPORAL_AA
			end
		else
			local Cy = (Viewports[u].Vwprt.w - Viewports[u].Vwprt.y) / (Viewports[u].Vwprt.z - Viewports[u].Vwprt.x)
			Cy = 1
			Viewports[u].Focale = Vector4(-1, -Cy, 1, Cy)
			Viewports[u].ProjM = _FFILocalFuncs[196](Viewports[u].Focale, Viewports[u].NearClip, 3000000)
			Viewports[u].Fov = 1
		end
	end

	local tmpfocaly = WindowSize.y / WindowSize.x
	CopyProj = _FFILocalFuncs[196](Vector4(-1, -tmpfocaly, 1, tmpfocaly), 10, 3000000)
	EyeLeftMat = _FFILocalFuncs[256](0)
	EyeRightMat = _FFILocalFuncs[256](1)
	CameraLeftMat = _FFILocalFuncs[157](EyeLeftMat, HeadMat)

	if not lockRightCam then
		CameraRightMat = _FFILocalFuncs[157](EyeRightMat, HeadMat)
	end

	if not _CScript.S0980157656226505489813460234985703() then
		local IPD = 0
		CameraRightMat.T = CameraRightMat.T + CameraRightMat.I * IPD
		CameraLeftMat.T = CameraLeftMat.T + CameraLeftMat.I * -IPD
	end

	if modeSimpleView then
		if not modeSpectator then
			ViewportsSRC[1].Camera = _FFILocalFuncs[156](CameraLeftMat, CameraRightMat, 0.5)
		end
	else
		ViewportsSRC[1].Camera = CameraLeftMat:Clone()
		ViewportsSRC[2].Camera = CameraRightMat:Clone()
	end

	for u = 1, #Viewports do
		if Viewports[u].StereoMode == 1 then
			Viewports[u].ProjM2 = Viewports[u + 1].ProjM
			Viewports[u].Camera2 = Viewports[u + 1].Camera
		end

		_EngineFuncs[391](VIEWPORTBAG, true, Viewports[u].StencilV, Viewports[u].StereoMode, Viewports[u].V_BB, Viewports[u].PLSFI, Viewports[u].Camera2, Viewports[u].ProjM2, Viewports[u].NearClip, Viewports[u].IsProbeLight, Viewports[u].VwprtInPixels, Viewports[u].VwprtFull, Viewports[u].Vwprt, Viewports[u].Camera, Viewports[u].Fov, Viewports[u].IsFullyInterpolated, Viewports[u].UAAX, Viewports[u].ProjM, Viewports[u].UAAY, Viewports[u].IsSecondaryRendering, Viewports[u].Focale, Viewports[u].Flags, Viewports[u].RequireFlags)
	end

	_CScript.S0037115301515475976860730234(VIEWPORTBAG)
	RL_SetSSAOParam(MODE_SSAO, LEVEL1_SSAO, LEVEL2_SSAO * Viewports[1].Fov * DynamicOsampling, SSAO_COPYMODE)
	RL_SetOpaqueFogParam(SpecularFactor, AMBIANT_LIGHT, Viewports[1].V_BB, Viewports[2] and Viewports[2].V_BB)
	RL_SetSSRParam(COMPUTE_SSR * MAP_SSR_FACTOR)
	RL_SetBlurFogParam(UseBlurFog, Viewports[1].VwprtFull, Viewports[2] and Viewports[2].VwprtFull, Viewports[1].V_BB, Viewports[2] and Viewports[2].V_BB, DynamicOsampling, Stereo_X4, modeSimpleView)
	RL_SetSkyDomeParam(AtmospherOverRide, SunDir, _EngineFuncs[359](CASCADE_SHADOWMAP_DEFERED, "BACKEDBACKGROUND"))
	RL_SetVolumetricFogParam(VolumetricFog, Viewports[1].V_BB, Viewports[2] and Viewports[2].V_BB)
	RL_SetPostEffectsParam(GamePaused, Stereo_X4, WorldMat, DynamicOsampling, PreviousDynamicOsampling, FastModeFrame, modeSpectator, COMPUTE_LENS_FLARES, ComputeProbelights)
	RL_SetPostEffectsOpaqueParam(GamePaused, PreviousDynamicOsampling, WorldMat, FastModeFrame)
	RL_SetRenderUIParam(RENDER_TRANSPARENCY, _EngineFuncs[359](PROBELIGHTS_LUA, "PROBLIGHT_CLOSEST"), 0)
	RL_SetTransparencyGrowParam(RENDER_TRANSPARENCY, WorldMat)
	RL_SetDoVectorFlow(ENABLE_TEMPORAL_AA > 0 and not TEMPORAL_AA_INIBITOR and not _2D_MODE or FastModeUsed)
	RL_SetSidePanelParam(not modeSpectator and not _2D_MODE and not modeSimpleView and (DemoMode or not EditorMode), WindowTexCoordMin, WindowTexCoordMax)
	RL_SetUpdateUIParam(MouseCoordScale, MouseCoordOffset, HeadMat, EditorMode, RenderParams.GlobalFadeColor)
	RL_SetTransparencySpecialParam(RENDER_TRANSPARENCY and RENDER_TRANSPARENCY_SPECIAL, WorldMat, 0, _EngineFuncs[359](PROBELIGHTS_LUA, "PROBLIGHT_CLOSEST"))
	RL_SetSpriteFarmParam(COMPUTE_SPRITE_FARM)
	RL_SetOverlayFocale(_2D_MODE and Vector4(-1, -1, 1, 0.5))
	RL_SetViewportsFocale({
		ViewportsSRC[1].Focale,
		ViewportsSRC[2] and ViewportsSRC[2].Focale
	})

	PREV_AA_HISTORY = AA_HISTORY
	AA_HISTORY = PREV_AA_HISTORY

	_EngineFuncs[353](RenderLoop_ForConstants, 5, AA_HISTORY)
	_EngineFuncs[353](RenderLoop_ForConstants, 6, PREV_AA_HISTORY)
end

_EngineFuncs[377](187, "InitDoLoop", 2147483648.0)

local function RemoveSecondaryViewports(Viewports, KeepIfDepth)
	local new_viewports = {}

	for _, vp in ipairs(Viewports) do
		if not vp.IsSecondaryRendering then
			new_viewports[#new_viewports + 1] = vp
		elseif KeepIfDepth and bit.band(vp.Flags, 1) ~= 0 then
			new_viewports[#new_viewports + 1] = vp
		end
	end

	return new_viewports
end

local function MakeViewportsBag(Viewports)
	for u = 1, #Viewports do
		_EngineFuncs[391](VIEWPORTBAG, true, Viewports[u].StencilV, Viewports[u].StereoMode, Viewports[u].V_BB, Viewports[u].PLSFI, Viewports[u].Camera2, Viewports[u].ProjM2, Viewports[u].NearClip, Viewports[u].IsProbeLight, Viewports[u].VwprtInPixels, Viewports[u].VwprtFull, Viewports[u].Vwprt, Viewports[u].Camera, Viewports[u].Fov, Viewports[u].IsFullyInterpolated, Viewports[u].UAAX, Viewports[u].ProjM, Viewports[u].UAAY, Viewports[u].IsSecondaryRendering, Viewports[u].Focale, Viewports[u].Flags, Viewports[u].RequireFlags)
	end

	_CScript.S0037115301515475976860730234(VIEWPORTBAG)
end

function DoLoop()
	if not _EngineFuncs[352](DEfaultLUA_Loading, 0) then
		_EngineFuncs[359](PARTICLES_NEW, "ClearParticleCmds")

		return
	end

	_CScript.S07380971227376869513807302349857039(28, "BEFORE GRAPHIC TASKS")

	if not _CScript.S03701129948986181191568602349857039842514() then
		return
	end

	local FRAMBUFSIZEG = _CScript.S021707539534492259773153023498570398()

	_CScript.S07380971227376869513807302349857039(26, "Draw WAIT ----")
	_EngineFuncs[381](187)
	_CScript.S0740123054989234860206930234985703(26)

	if not InitLoopDone then
		InitDoLoop()

		InitLoopDone = false
	end

	_CScript.S00840603647023759281155102349857039842514(ForceRecomputeLod)
	_CScript.S014010937576493323977159023498570398425(SectorActivate)

	if CorrectivVRC then
		_EngineFuncs[319](CorrectivVRC)
	end

	_CScript.S0740123054989234860206930234985703(28)
	_EngineFuncs[387](185, VIEWPORTBAG, HeadMat)

	local Features = "Shadow:" .. tostring(SHADOW) .. "  Res:" .. tostring(math_round(DynamicOsampling, 2)) .. "  SSR:" .. tostring(COMPUTE_SSR)

	_CScript.S07330371588379960670107702349857(Features)
	_CScript.S0167054426215364986506080234985703984251("Renderloop Init")
	_CScript.S01360732760123114066574602349()
	_CScript.S007817939080939347952396023498570398425(EnableOcclusion and _EngineFuncs[357](GRAPHICLISTS, "GetOcclusionEnabled"))
	_CScript.S007711339581147918997280023498570398425(ENABLE_AGGREGATE and not modeSimpleViewPicking)
	_EngineFuncs[325](DISABLE_STORE_TRANSP)
	_CScript.S0085090398145763269270200234985703984251(FrozeOcclusion)
	_CScript.S03741525731714636100536802349857039842514632(AllowMultithread)
	_CScript.S01360732760123114066574602349()
	_CScript.S00811662285112949213103702349857039842()

	if PARALLAX ~= PREV_PARALLAX then
		_EngineFuncs[359](RENDERLUA, "EnableParallax", PARALLAX)

		PREV_PARALLAX = PARALLAX
	end

	_CScript.S0167054426215364986506080234985703984251("ClearViewportAccum")

	for u = 1, #Viewports do
		_EngineFuncs[359](RENDERLUA, "RENDER_VIEWPORT_LAYOUT", Viewports[u].VwprtInPixels, Viewports[u].StencilV, Viewports[u].Focale, Viewports[u].ModeDisc)
	end

	_CScript.S00811662285112949213103702349857039842()

	if Stereo_X4 then
		_CScript.S015908562463960088166909023498570398425146(Viewports[1].V_BB, Viewports[2].V_BB)
	end

	_EngineFuncs[452](StereoMouseCoordScale, StereoMouseCoordOffset)
	_CScript.S013902498820587084288519023498570398425146(true)
	_EngineFuncs[316](0, 0)
	_CScript.S0130040467168231568150300234985703984(NO_SKINNING)
	_CScript.S0126092985491385779480290234985703984251463(NO_INSTANCING)
	_CScript.S012700772532371879436125023498570398(NO_LOD)
	_CScript.S0125110427719419049688350234985703984251(NO_CULLING)
	_CScript.S01241184565433540774304202349857039842514(NO_BACKFACE)

	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		_EngineFuncs[281](Vector4(HeadMat.T.x, HeadMat.T.y, HeadMat.T.z, GLOBAL_LOD_FACTOR))
		_FFILocalFuncs[96](HeadMat.K * 0.6)

		if modeSpectator then
			local LODFOCALEFACTOR = math.min(Focale.z - Focale.x, Focale.w - Focale.y)
			LODFOCALEFACTOR = LODFOCALEFACTOR * 0.125

			_EngineFuncs[281](Vector4(Camera.T.x, Camera.T.y, Camera.T.z, 0.007 * LODFOCALEFACTOR))
			_FFILocalFuncs[96](Camera.K * 0.6)
		end

		if StereoMode == 1 then
			rightCamera = Camera2

			_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

			VwprtInPixels.x = VwprtInPixels.x * 2
			VwprtInPixels.z = VwprtInPixels.z * 2
			Vwprt.x = Vwprt.x * 2
			Vwprt.z = Vwprt.z * 2
		end

		if StereoMode ~= 2 then
			local DrawOcclusionIndex = u

			if u ~= 1 then
				DrawOcclusionIndex = nil
			end

			_CScript.S016109674915421321626244023498570398425146325(UAAX, UAAY)

			if IsProbeLight then
				_EngineFuncs[392](10)
			end

			if not IsProbeLight and not IsSecondaryRendering and not modeSpectator then
				_CScript.S01601643776005205845712602349857039842514(FBX_LIST_BAG_TRANSP)
			end

			RenderParameter(VwprtInPixels, Vwprt, Camera, rightCamera, CamMat_Huge, 0, ProjM, u, IsProbeLight, IsSecondaryRendering, RequireFlags, u, DrawOcclusionIndex)
			_EngineFuncs[392]()
			_CScript.S01601643776005205845712602349857039842514(-1)
		end

		if StereoMode == 1 then
			_CScript.S0173082592622400078466750234985703()
		end

		_CScript.S013902498820587084288519023498570398425146(false)
	end

	_CScript.S013902498820587084288519023498570398425146(true)
	_CScript.S016109674915421321626244023498570398425146325(0, 0)

	if modeSpectator then
		_EngineFuncs[281](Vector4(Viewports[1].Camera.T.x, Viewports[1].Camera.T.y, Viewports[1].Camera.T.z, 0.007 + FPS_PANIC * 0.008))
		_FFILocalFuncs[96](Viewports[1].Camera.K * 0.6)
	end

	_EngineFuncs[452](MouseCoordScale, MouseCoordOffset)

	if ENABLE_DECALS then
		_FFILocalFuncs[172](false)
		_EngineFuncs[359](RENDERLUA, "RENDER_DECALS_BAG", VIEWPORTBAG, SelfIllumStrength, HeadMat)
	end

	_EngineFuncs[381](51)

	if ENABLE_PARITCLES then
		_CScript.S07380971227376869513807302349857039(22, "Particules")

		local frameBufferScale = Vector4(1, 1, 0, 0) * DynamicOsampling

		if not modeSimpleView then
			frameBufferScale.x = frameBufferScale.x * 0.5
		end

		if Stereo_X4 then
			frameBufferScale = frameBufferScale * 0.5
			frameBufferScale.w = frameBufferScale.y
		end

		_EngineFuncs[359](PARTICLES, "SimulateParticles", Viewports[1].Camera, Viewports[1].ProjM, ZRENDER, NRENDER, frameBufferScale, GamePaused)
		_EngineFuncs[359](PARTICLES_NEW, "SimulateParticles", Viewports[1].Camera, Viewports[1].ProjM, ZRENDER, NRENDER, frameBufferScale, GamePaused)
		_FFILocalFuncs[96](HeadMat.K * 0.6)
		_EngineFuncs[359](RENDERLUA, "RENDER_PARTICLES_BAG", VIEWPORTBAG)
		_CScript.S0740123054989234860206930234985703(22)
	end

	_CScript.S0125110427719419049688350234985703984251(NO_CULLING)
	_EngineFuncs[281](Vector4(HeadMat.T.x, HeadMat.T.y, HeadMat.T.z, GLOBAL_LOD_FACTOR))
	_FFILocalFuncs[96]()
	_CScript.S016109674915421321626244023498570398425146325(0, 0)
	_CScript.S013902498820587084288519023498570398425146(false)
	_CScript.S07380971227376869513807302349857039(6, "Light prepass + probeligth apply")
	_EngineFuncs[392](10)
	_EngineFuncs[359](PROBELIGHTS_LUA, "ApplyProbeLightDeffered_BAG", VIEWPORTBAG, Probelight_P2, ProbeBounceFactor, AMBIANT_LIGHT)
	_CScript.S0740123054989234860206930234985703(6)
	_EngineFuncs[392]()
	_FFILocalFuncs[241](0)

	if COMPUTE_FAST_LUMS then
		_CScript.S07380971227376869513807302349857039(2, "FastLums")
		_EngineFuncs[359](FAST_LUMS, "Display_FAST_LUMS_BAG", VIEWPORTBAG)
		_CScript.S0740123054989234860206930234985703(2)
	end

	_CScript.S016109674915421321626244023498570398425146325(0, 0)
	_CScript.S07380971227376869513807302349857039(26, "Draw WAIT ----")
	_EngineFuncs[381](185)
	_EngineFuncs[381](186)
	_CScript.S0740123054989234860206930234985703(26)
	_EngineFuncs[359](PRERENDER, "PreRender")
	_CScript.S016109674915421321626244023498570398425146325(0, 0)

	SunDir = Vector4(-1, 0, 0, 0)

	if SHADOW_LIGHTS then
		_CScript.S07380971227376869513807302349857039(5, "Shadows precompute + Draw ----")

		SunDir = _EngineFuncs[359](CASCADE_SHADOWMAP_DEFERED, "Light_Compute_Everything", VIEWPORTBAG, HeadMat, SHADOW, SHADOW_QUALITY_FREQUENCY) or Vector4(-1, 0, 0, 0)

		if Stereo_X4 then
			_CScript.S015908562463960088166909023498570398425146(Viewports[1].V_BB, Viewports[2].V_BB)
		end

		_CScript.S0125110427719419049688350234985703984251(NO_CULLING)
		_CScript.S0740123054989234860206930234985703(5)
	end

	_EngineFuncs[392]()
	_CScript.S013902498820587084288519023498570398425146(true)
	_EngineFuncs[359](AFTER_LIGHTING_OPAQUE, "AfterLightingOpaquePass", VIEWPORTBAG)
	_FFILocalFuncs[178](ACCUMRENDER)
	_EngineFuncs[392](10)
	_CScript.S016109674915421321626244023498570398425146325(0, 0)

	if RENDER_TRANSPARENCY then
		if _CScript.S00900587601248957450198002349857039842() then
			_EngineFuncs[359](GLASS_BLUR, "DoGLassBlur", Viewports[1].VwprtFull, Viewports[2].VwprtFull, Viewports[1].V_BB, Viewports[2].V_BB, DynamicOsampling, Stereo_X4, modeSimpleView)
		end

		local ClosestProbr = _EngineFuncs[359](PROBELIGHTS_LUA, "PROBLIGHT_CLOSEST")

		if Stereo_X4 then
			_CScript.S015908562463960088166909023498570398425146(Viewports[1].V_BB, Viewports[2].V_BB)
		end

		_FFILocalFuncs[241](0)
		_EngineFuncs[359](RENDERLUA, "RENDER_TRANPARENCY_BAG", VIEWPORTBAG, WorldMat, ClosestProbr)
	end

	local needSwap = _EngineFuncs[359](AFTER_TRANSPARENCE, "AfterTransparencePass", VIEWPORTBAG)

	if needSwap == true then
		_CScript.S0176147497652194213424680234985703984251(ACCUMRENDER, ACCUMRENDER_COPY)
	end

	_CScript.S016109674915421321626244023498570398425146325(0, 0)
	_FFILocalFuncs[178](ACCUMRENDER)

	if Stereo_X4 then
		_CScript.S015908562463960088166909023498570398425146(Viewports[1].V_BB, Viewports[2].V_BB)
	end

	local PreviousViewportsCamera = {}
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)
		PreviousViewportsCamera[u] = Camera
	end

	RL_SetPreviousVPCamera(PreviousViewportsCamera)
	_CScript.S016109674915421321626244023498570398425146325(0, 0)

	if ENABLE_TEMPORAL_AA > 0 and DOF_BLUR ~= 0 and not GamePaused then
		_EngineFuncs[359](POST_EFFECT, "DOF_BLUR_BAG", VIEWPORTBAG, DOF_BLUR)
	end

	if Stereo_X4 then
		_CScript.S0176147497652194213424680234985703984251(ACCUMRENDER, ACCUMRENDER_Previous)
		ResolveX4(Viewports[1].Vwprt, Viewports[1].V_BB, Viewports[2].V_BB, ACCUMRENDER, ACCUMRENDER_COPY, ACCUMRENDER_Previous, DynamicOsampling)
		_CScript.S017502467562164516592228023498570398425146325278(ACCUMRENDER, ACCUMRENDER_COPY)

		Stereo_X4 = false

		RL_SetGlobalsV(Stereo_X4, DynamicOsampling, modeSpectator, PreviousDynamicOsampling)

		Viewports[1].VwprtInPixels.x = Viewports[1].VwprtInPixels.x * 2
		Viewports[1].VwprtInPixels.z = Viewports[1].VwprtInPixels.z * 2
		Viewports[2].VwprtInPixels.x = Viewports[2].VwprtInPixels.x * 2
		Viewports[2].VwprtInPixels.z = Viewports[2].VwprtInPixels.z * 2
		Viewports[1].Vwprt.x = Viewports[1].Vwprt.x * 2
		Viewports[1].Vwprt.z = Viewports[1].Vwprt.z * 2
		Viewports[2].Vwprt.x = Viewports[2].Vwprt.x * 2
		Viewports[2].Vwprt.z = Viewports[2].Vwprt.z * 2
	else
		_EngineFuncs[359](RENDERLUA, "SAVE_PREVIOUS_RENDER", nil, DynamicOsampling, Stereo_X4)
		RL_SetGlobalsV(Stereo_X4, DynamicOsampling, modeSpectator, PreviousDynamicOsampling)
	end

	Viewports = RemoveSecondaryViewports(Viewports, true)

	MakeViewportsBag(Viewports)

	if modeSpectator then
		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

			if not IsProbeLight and not IsSecondaryRendering then
				Vwprt = Vwprt * 1 / DynamicOsampling

				_EngineFuncs[359](TONEMAPPING, "TONEMAP_TEXTURE_COMPUTE", u, Vwprt, DynamicOsampling, EVAL_TONEMAPPING, BlackAndWhiteFactor, ENABLE_INSTANCIATE_STEREO, true)
			end
		end
	else
		_EngineFuncs[359](TONEMAPPING, "TONEMAP_TEXTURE_COMPUTE", 1, Vector4(0, 0, 1, 1), DynamicOsampling, EVAL_TONEMAPPING, BlackAndWhiteFactor, ENABLE_INSTANCIATE_STEREO, CurTeleport)
	end

	_CScript.S0167054426215364986506080234985703984251("Render Outline")
	_EngineFuncs[359](RENDEROUTLINE, "RENDER_OUTLINE_BAG", VIEWPORTBAG, WorldMat)
	_CScript.S00811662285112949213103702349857039842()

	Viewports = RemoveSecondaryViewports(Viewports, false)

	MakeViewportsBag(Viewports)
	_CScript.S00861250827790044747916502349857039842514()

	if RenderInfo ~= 0 then
		_FFILocalFuncs[16](defaultFont)
		_FFILocalFuncs[241](0)

		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

			if not IsProbeLight then
				_CScript.S01641708550801850494754502349857039842514()
				_FFILocalFuncs[176](VwprtInPixels * 1 / DynamicOsampling)
				_CScript.S0144022757359343881487210234985703984(ProjM, Camera, WorldMat)
				_EngineFuncs[359](RENDERLUA, "RENDER_INFO", ProjM, Camera, RenderInfo, RenderInfoFilter)
			end
		end

		_FFILocalFuncs[241](0)
	end

	if Render_BVS or Render_Occluders then
		_FFILocalFuncs[241](12634816)

		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

			if not IsProbeLight then
				_CScript.S01641708550801850494754502349857039842514()
				_FFILocalFuncs[176](VwprtInPixels * 1 / DynamicOsampling)
				_CScript.S0144022757359343881487210234985703984(ProjM, Camera, WorldMat)
				_EngineFuncs[327](true)
				_EngineFuncs[359](RENDERLUA, "RENDER_BV", Render_Occluders)
				_EngineFuncs[327](false)
			end
		end

		_FFILocalFuncs[241](0)
	end

	if EditorMode then
		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

			if not IsProbeLight then
				_CScript.S0167054426215364986506080234985703984251("EDitor render")
				_CScript.S01641708550801850494754502349857039842514()
				_FFILocalFuncs[176](VwprtInPixels * 1 / DynamicOsampling)
				_CScript.S0144022757359343881487210234985703984(ProjM, Camera, Matrix())
				_EngineFuncs[359](WORLDAI, "RenderEditor")
				_CScript.S00811662285112949213103702349857039842()
			end
		end
	end

	_EngineFuncs[452]()

	BlackAndWhiteFactor = _EngineFuncs[359](LAST_PARALLEL_RENDER, "LastParallelRender", VIEWPORTBAG)

	_EngineFuncs[359](ZBOXES, "Update", HeadMat, ENABLE_DECALS3D)
	_CScript.S013902498820587084288519023498570398425146(false)
	_EngineFuncs[359](LIV, "ComposeLIVTexture")

	local showErrors = true

	_CScript.S013902498820587084288519023498570398425146(true)

	if modeSpectator then
		_EngineFuncs[359](MODECAST, "MODECAST_2DPass", ViewportsSRC, DynamicOsampling)
	end

	_EngineFuncs[359](DIALOG_BOX, "UpdateUI2D", CopyProj, Matrix())
	_CScript.S013902498820587084288519023498570398425146(false)
	_FFILocalFuncs[16]()
	_FFILocalFuncs[16](defaultFont)

	if modeSimpleView and _CScript.S09811270394213574386121902349857039() then
		local OffMatrix = Matrix()

		if _2D_MODE then
			_FFILocalFuncs[259]()
			_FFILocalFuncs[258](VR_AZIMUTH_AMPLIFICATOR)
			_FFILocalFuncs[257](VR_PITCH_AMPLIFICATOR)
		else
			_FFILocalFuncs[259](OffMatrix)
			_FFILocalFuncs[258](0)
			_FFILocalFuncs[257](0)
		end
	else
		_FFILocalFuncs[259]()
		_FFILocalFuncs[258](VR_AZIMUTH_AMPLIFICATOR)
		_FFILocalFuncs[257](VR_PITCH_AMPLIFICATOR)
	end

	_CScript.S0167054426215364986506080234985703984251("Engine UI")
	_FFILocalFuncs[16](defaultFont)
	_FFILocalFuncs[176]()
	_FFILocalFuncs[178]()
	_FFILocalFuncs[195]()
	_FFILocalFuncs[173](false, false)
	_CScript.S02071769971596940578820602349857039842514()

	local viewportSize = _CScript.S01100492263521379739287002349857039842()
	local TexVPos = _CScript.S01100492263521379739287002349857039842().y - 20
	local FntH = _FFILocalFuncs[15]()
	local MediaPicked, ObjectIndex = _EngineFuncs[449]()
	modeSimpleViewPicking = false

	_FFILocalFuncs[16](defaultFont)
	_CScript.S00811662285112949213103702349857039842()
	_FFILocalFuncs[16](defaultFont)

	if DemoMode then
		showErrors = EditorMode
	end

	if NoErrorMode then
		showErrors = false
	end

	_EngineFuncs[342](showErrors)
	_FFILocalFuncs[241](0)
	_CScript.S0167054426215364986506080234985703984251("Timeline")
	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[16](defaultFont)
	_EngineFuncs[359](STATS, "UpdateStats", DynamicOsampling, FastModeUsed)
	_EngineFuncs[353](WORLDAI, 20, math.floor(100 * DynamicOsampling))
	_CScript.S00811662285112949213103702349857039842()

	if EditorMode then
		local label = GamePaused and "EDITOR" or "EDITOR - Play"

		for u = 1, 2 do
			_CScript.S00801741106935183936674902349857039842514632(u == 1)

			local textSize = 1.5

			_EngineFuncs[317](_FFILocalFuncs[179]() * textSize)
			_FFILocalFuncs[190](Vector4(0.5 * viewportSize.x / textSize, 0.92 * viewportSize.y / textSize, 0, 1), Vector4(0, 0, 1, 1), label)
		end
	end

	if VIRTUALSCALE_L and PlatformIndex ~= 1 and PlatformIndex ~= 2 then
		_FFILocalFuncs[241](0)

		local TMP = ACCUMRENDER_COPY

		_CScript.S01360732760123114066574602349()
		_FFILocalFuncs[178](TMP)
		_EngineFuncs[317]()
		_EngineFuncs[322]()
		_CScript.S02071769971596940578820602349857039842514()
		_FFILocalFuncs[195]()
		_FFILocalFuncs[173](false, false)
		_CScript.S0891183274272391766701500234985703984(0, _CScript.S0106180621662201491198260234985703984251())
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, FRAMBUFSIZEG.x, FRAMBUFSIZEG.y), MyShaderCopyVirtualScale)
		_CScript.S01641708550801850494754502349857039842514()

		local RTS = _CScript.S01100492263521379739287002349857039842()

		_FFILocalFuncs[195]()
		_EngineFuncs[317]()
		_EngineFuncs[322]()
		_FFILocalFuncs[173](false, false)
		_CScript.S0891183274272391766701500234985703984(0, TMP)

		local MD = Vector4(-RTS.x * 0.5, -RTS.y, RTS.x * 0.5, RTS.y) * 0.5
		local MC = Vector4(RTS.x * 0.5, RTS.y, RTS.x * 0.5, RTS.y) * 0.5
		local TD = Vector4(-0.25, -0.5, 0.25, 0.5)
		local TC = Vector4(0.25, 0.5, 0.25, 0.5)
		local Eclamp = Vector4(0.5, 1, -0.5, -1) * 0.01

		_CScript.S089301670716120038480552023498570398(0, Vector4(0, 0, 0.5, 1) + Eclamp)
		_CScript.S089301670716120038480552023498570398(1, HMD_CORRECTION_FIX)

		local ScaleX = 2 / (VIRTUALSCALE_L.z + VIRTUALSCALE_L.x)
		local ScaleY = 2 / (VIRTUALSCALE_L.w + VIRTUALSCALE_L.y)
		local AddX = (VIRTUALSCALE_L.x - VIRTUALSCALE_L.z) * 0.125 * ScaleX
		local AddY = (VIRTUALSCALE_L.y - VIRTUALSCALE_L.w) * 0.25 * ScaleY
		local OFSX = (OriginaleFocal_L.x + OriginaleFocal_L.z) / (OriginaleFocal_L.x - OriginaleFocal_L.z)
		AddX = AddX - OFSX * (ScaleX - 1) * 0.25
		local OFSY = (OriginaleFocal_L.y + OriginaleFocal_L.w) / (OriginaleFocal_L.y - OriginaleFocal_L.w)
		AddY = AddY - OFSY * (ScaleY - 1) * 0.5
		local OOVSC = Vector4(ScaleX, ScaleY, ScaleX, ScaleY)
		local OOVSC_ADD = Vector4(AddX, AddY, AddX, AddY)

		_CScript.S0121056688927032543407770234985(MC + MD, TC + OOVSC_ADD + _FFILocalFuncs[211](TD, OOVSC), MyShaderCopyVirtualScale_Clamp)

		MC = MC + Vector4(RTS.x * 0.5, 0, RTS.x * 0.5, 0)
		TC = TC + Vector4(0.5, 0, 0.5, 0)

		_CScript.S089301670716120038480552023498570398(0, Vector4(0.5, 0, 1, 1) + Eclamp)

		local OOVSC_R = Vector4(OOVSC.z, OOVSC.y, OOVSC.x, OOVSC.w)
		local OOVSC_ADD_R = Vector4(-AddX, AddY, -AddX, AddY)

		_CScript.S0121056688927032543407770234985(MC + MD, TC + OOVSC_ADD_R + _FFILocalFuncs[211](TD, OOVSC_R), MyShaderCopyVirtualScale_Clamp)
		_FFILocalFuncs[178]()
	end

	_CScript.S0176147497652194213424680234985703984251(ZRENDER, Previous_ZRENDER)

	BotSpyMat = nil
end

function FinalizeVRBuffer()
	local FRAMBUFSIZEG = _CScript.S021707539534492259773153023498570398()

	if PlatformIndex == 1 or PlatformIndex == 2 then
		local BrightnessValue = 1

		if _CScript.S03701129948986181191568602349857039842514() then
			BrightnessValue = _EngineFuncs[357](GLOBAL_FADE, "BrightnessValue")
		end

		_CScript.S0167054426215364986506080234985703984251("Separate eyes")
		_FFILocalFuncs[241](0)
		_CScript.S01651787978641145258576502349857039842514632(false)
		_EngineFuncs[317]()
		_EngineFuncs[322]()
		_CScript.S02071769971596940578820602349857039842514()
		_FFILocalFuncs[195]()
		_FFILocalFuncs[173](false, false)
		_CScript.S0891183274272391766701500234985703984(0, _CScript.S0106180621662201491198260234985703984251())
		_CScript.S089301670716120038480552023498570398(0, Vector4(0.5, 1, 0, 1))

		local vec1 = HMD_CORRECTION_FIX:Clone()
		vec1.x = vec1.x * BrightnessValue

		_CScript.S089301670716120038480552023498570398(1, vec1)
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, FRAMBUFSIZEG.x * 0.5, FRAMBUFSIZEG.y), MyShaderCopyVirtualScale_Eye)
		_CScript.S01651787978641145258576502349857039842514632(true)
		_CScript.S089301670716120038480552023498570398(0, Vector4(0.5, 1, 0.5, 1))
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, FRAMBUFSIZEG.x * 0.5, FRAMBUFSIZEG.y), MyShaderCopyVirtualScale_Eye)
		_CScript.S00811662285112949213103702349857039842()
	end
end

function IsLoadingFinished()
	local allFinished = _CScript.S03701129948986181191568602349857039842514()
	allFinished = allFinished and _EngineFuncs[357](RENDERLUA, "IsLoadingFinished")

	return allFinished
end

function SaveParams()
	local BigString = ""
	BigString = WriteTable(BigString .. "\nFocale = ", Focale)
	BigString = WriteTable(BigString .. "\nUITable = ", UITable)
	BigString = WriteTable(BigString .. "\nEditedMatrix = ", EditedMatrix)
	BigString = WriteTable(BigString .. "\nRenderDebug = ", RenderDebug)
	BigString = WriteTable(BigString .. "\nModeFast = ", ModeFast)
	BigString = WriteTable(BigString .. "\nDockMenuToRight = ", DockMenuToRight)
	BigString = WriteTable(BigString .. "\nCUR_RESOLUTION_STATE = ", CUR_RESOLUTION_STATE)
	BigString = WriteTable(BigString .. "\nENABLE_TEMPORAL_AA = ", ENABLE_TEMPORAL_AA)
	BigString = WriteTable(BigString .. "\nSHADOW = ", SHADOW)
	BigString = WriteTable(BigString .. "\nCOMPUTE_SSR = ", COMPUTE_SSR)
	BigString = WriteTable(BigString .. "\nMODE_SSAO = ", MODE_SSAO)

	_EngineFuncs[306](BigString)
end

function End()
	SaveParams()
end
