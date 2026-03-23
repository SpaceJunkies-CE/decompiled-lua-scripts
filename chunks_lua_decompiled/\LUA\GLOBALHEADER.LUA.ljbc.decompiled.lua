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

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
_CScript.S0000165889121754545756310234985703984(1)

SPHERE_Radius = 800000
ZALTIMAP = 10
SUN_STRENGHT = 2
GAMMA_CORRECTION = 2.2
EARTH_RADIUS = 350000
EARTH_POSITION = Vector4(-100000, -65000, -40000, 0) * 5
MOTION_FixedDT = false

if PlatformIndex == 1 then
	GLOBAL_LOD_FACTOR = 0.02
else
	GLOBAL_LOD_FACTOR = 0.01
end

HDR_MINIF = 0.0625
SPOT_LENGTH_MUL = 3
DIRECT_SPEC_FACTOR = 0.5
PROBE_SPEC_FACTOR = 2
SUN_SPEC_SIZE = 0.5
BACKGROUNDSTREGHT = 1.5
LIGHT_MULTIPLICATOR = 1
SELF_ILLUM_FACTOR = 8
PROBELIGHTRESOLUTION = 64
POWCORRECTIONSMOOTHNESS = 2
RenderLoop_ForConstants = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP.LUA")

function RL_GetPreviousVPCamera()
	local r = _EngineFuncs[352](RenderLoop_ForConstants, 4)
	r = r or {}

	return r
end

function RL_GetAA_HISTORY()
	return _EngineFuncs[352](RenderLoop_ForConstants, 5)
end

function RL_GetPREV_AA_HISTORY()
	return _EngineFuncs[352](RenderLoop_ForConstants, 6)
end

function RL_GetTransparencyGrowParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 7)
end

function RL_GetTONEMAP_TMP0()
	return _EngineFuncs[352](RenderLoop_ForConstants, 8)
end

function RL_GetACCUM_SPEC_RENDER()
	return _EngineFuncs[352](RenderLoop_ForConstants, 9)
end

function RL_GetNRENDER()
	return _EngineFuncs[352](RenderLoop_ForConstants, 11)
end

function RL_GetPRENDER()
	return _EngineFuncs[352](RenderLoop_ForConstants, 12)
end

function RL_GetARENDER()
	return _EngineFuncs[352](RenderLoop_ForConstants, 13)
end

function RL_GetACCUMRENDER()
	return _EngineFuncs[352](RenderLoop_ForConstants, 14)
end

function RL_GetVFRENDER()
	return _EngineFuncs[352](RenderLoop_ForConstants, 15)
end

function RL_GetACCUMRENDER_Previous()
	return _EngineFuncs[352](RenderLoop_ForConstants, 16)
end

function RL_GetACCUMRENDER_COPY()
	return _EngineFuncs[352](RenderLoop_ForConstants, 17)
end

function RL_GetPrevious_ZRENDER()
	return _EngineFuncs[352](RenderLoop_ForConstants, 18)
end

function RL_GetZRENDER()
	return _EngineFuncs[352](RenderLoop_ForConstants, 19)
end

function RL_GetMostUsedGlobals()
	return _EngineFuncs[352](RenderLoop_ForConstants, 22)
end

function RL_GetPreviousDynamicOsampling()
	return _EngineFuncs[352](RenderLoop_ForConstants, 23)
end

function RL_GetSSAOParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 24)
end

function RL_GetOpaqueFogParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 25)
end

function RL_GetSSRParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 26)
end

function RL_GetBlurFogParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 27)
end

function RL_GetSkyDomeParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 28)
end

function RL_GetVolumetricFogParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 29)
end

function RL_GetPostEffectsParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 30)
end

function RL_GetFocalesCorrections()
	return _EngineFuncs[352](RenderLoop_ForConstants, 31)
end

function RL_GetPostEffectsOpaqueParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 32)
end

function RL_GetRenderUIParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 33)
end

function RL_GetDoVectorFlow()
	return _EngineFuncs[352](RenderLoop_ForConstants, 34)
end

function RL_GetSidePanelParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 35)
end

function RL_GetUpdateUIParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 36)
end

function RL_GetTransparencySpecialParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 37)
end

function RL_GetSpriteFarmParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 38)
end

function RL_GetBlackWhiteParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 39)
end

function RL_GetShadowParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 40)
end

function RL_GetPrerenderParam()
	return _EngineFuncs[352](RenderLoop_ForConstants, 41)
end

function RL_GetOverlayFocale()
	return _EngineFuncs[352](RenderLoop_ForConstants, 42)
end

function RL_GetViewportsFocale()
	return _EngineFuncs[352](RenderLoop_ForConstants, 43)
end

function RL_GetGlobalFocaleFactor()
	return _EngineFuncs[352](RenderLoop_ForConstants, 44)
end

function RL_SetTransparencyGrowParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 7, ...)
end

function RL_SetTONEMAP_TMP0(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 8, ...)
end

function RL_SetGlobalsV(Stereo_X4, DynamicOsampling, modeSpectator, PreviousDynamicOsampling)
	_EngineFuncs[353](RenderLoop_ForConstants, 22, Stereo_X4, DynamicOsampling, modeSpectator)
	_EngineFuncs[353](RenderLoop_ForConstants, 23, PreviousDynamicOsampling)
end

function RL_SetSSAOParam(MODE_SSAO, LEVEL1_SSAO, LEVEL2_SSAO, SSAO_COPYMODE)
	_EngineFuncs[353](RenderLoop_ForConstants, 24, MODE_SSAO, LEVEL1_SSAO, LEVEL2_SSAO, SSAO_COPYMODE)
end

function RL_SetOpaqueFogParam(SpecularFactor, AMBIANT_LIGHT, V_BB1, V_BB2)
	_EngineFuncs[353](RenderLoop_ForConstants, 25, SpecularFactor, AMBIANT_LIGHT, V_BB1, V_BB2)
end

function RL_SetSSRParam(SSRFactor)
	_EngineFuncs[353](RenderLoop_ForConstants, 26, SSRFactor)
end

function RL_SetBlurFogParam(UseBlurFog, VP1, VP2, V1_BB, V2_BB, DOOsmpl, Stereo_X4, modeSimpleView)
	_EngineFuncs[353](RenderLoop_ForConstants, 27, UseBlurFog, VP1, VP2, V1_BB, V2_BB, DOOsmpl, Stereo_X4, modeSimpleView)
end

function RL_SetSkyDomeParam(AtmospherOverRide, SunDir, BACKEDBACKGROUND)
	_EngineFuncs[353](RenderLoop_ForConstants, 28, AtmospherOverRide, SunDir, BACKEDBACKGROUND)
end

function RL_SetVolumetricFogParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 29, ...)
end

function RL_SetPostEffectsParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 30, ...)
end

function RL_SetFocalesCorrections(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 31, ...)
end

function RL_SetPostEffectsOpaqueParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 32, ...)
end

function RL_SetRenderUIParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 33, ...)
end

function RL_SetPreviousVPCamera(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 4, ...)
end

function RL_SetDoVectorFlow(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 34, ...)
end

function RL_SetSidePanelParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 35, ...)
end

function RL_SetUpdateUIParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 36, ...)
end

function RL_SetTransparencySpecialParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 37, ...)
end

function RL_SetSpriteFarmParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 38, ...)
end

function RL_SetBlackWhiteParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 39, ...)
end

function RL_SetShadowParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 40, ...)
end

function RL_SetPrerenderParam(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 41, ...)
end

function RL_SetOverlayFocale(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 42, ...)
end

function RL_SetViewportsFocale(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 43, ...)
end

function RL_SetGlobalFocaleFactor(...)
	_EngineFuncs[353](RenderLoop_ForConstants, 44, ...)
end

TONEMAPPING_FOR_STATS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\TONE_MAPPING.LUA")

function TONEMAP_GetStat()
	return _EngineFuncs[352](TONEMAPPING_FOR_STATS, 1) or 0.01
end

function TONEMAP_GetFixedStat()
	return _EngineFuncs[352](TONEMAPPING_FOR_STATS, 2) or 0.01
end

function TONEMAP_GetSoftStat()
	return _EngineFuncs[352](TONEMAPPING_FOR_STATS, 3) or 0.01
end

function CreateCostlyResource(woldIA)
	local CostlyRessourceCount = _EngineFuncs[352](WORLDIA, 24) or 0

	_EngineFuncs[353](WORLDIA, 24, CostlyRessourceCount + 1)
end

function ForceReduceVarRes(woldIA)
	_EngineFuncs[353](woldIA, 25, -25)
end

function ForceChangeVarRes(woldIA, valAdd)
	_EngineFuncs[353](woldIA, 25, valAdd)
end

VISIBILITY_SECTOR = _CScript.S0425050575272361228949370234985703984251463("VISIBILITY_SECTOR.SCT")
VISIBILITY_ZBOXES = _CScript.S0425050575272361228949370234985703984251463("VISIBILITY_ZBOXES.SCT")
POST_EFFECT_BAG = _CScript.S0425050575272361228949370234985703984251463("[M,F,F] POST_EFFECT.BAG")

_CScript.S00351648439434560188607502349857039(POST_EFFECT_BAG, true)

function ADD_MATRIX_SMOOTH_EFFECT(MatrixToSet, Blend, CVAmp)
	_EngineFuncs[391](POST_EFFECT_BAG, MatrixToSet, Blend or 1, CVAmp or 0)
end

DIALOG_HEADER = [[
#undef RETURN
float4 RetDialog(VS_OUT input,float4 Color,int2 TargCoord)
{
	if (vector7.z)
	{
		float2 TC = ((float2)TargCoord) * vector6.z + vector6.xy;
		float ZBUFFER = LOAD(tx4,TC);
		//if (rcp(ScreenPos.z) < ZBUFFER) Color.a *= 0.125*0.25;
		if (rcp(ScreenPos.z) < ZBUFFER) Color.a *= 0.5;
	}

	// Disapear effect -------------------------------------------
	float2 TxCord = LocalPos.xy*0.002;
	TxCord.x = TxCord.x * 0.1;
	float4 R = pow(FETCH_B(tx6,2*(TxCord+float2(cos(vector7.x)*100.05,cos(vector7.x)*50.03546))),4)*0.5*2;
	R *= pow(cos(TxCord.y*15.0+vector7.x*0.02) * 0.33 + 0.5,1);
	R *= float4(0.5,0.5,1,0);
	R.a = 1.0;
	float Disapear = clamp(1-vector7.y,0,1);
	float Noise = (1-Disapear) * Disapear * 4;
	Color.a *= clamp(Disapear*2-0.5,0,1);
	Color.rgb *= 1- Noise; 
	Color.rgb += R.rgb * Noise;
	// </Disapear effect ------------------------------------------
	
	return Color;
}
#define RETURN(C__) return(RetDialog(input,C__,TargetCoord));
]]
DIALOG_BOXES_BAG = _CScript.S0425050575272361228949370234985703984251463("DIALOG_BOXES_BAG.BAG")

function ADD_DialogBox(Descriptor, priority)
	Descriptor.LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	Descriptor.Hash = _EngineFuncs[363]()
	Descriptor.Priority = Descriptor.Priority or priority or 0
	Descriptor.DisplayFlags = Descriptor.DisplayFlags or 0

	_EngineFuncs[391](DIALOG_BOXES_BAG, Descriptor)

	Descriptor.TempParams = nil
end

function ADD_TRCDialogBox(Descriptor)
	Descriptor.LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	Descriptor.Hash = _EngineFuncs[363]()
	Descriptor.Priority = 255
	Descriptor.DisplayFlags = Descriptor.DisplayFlags or 0

	_EngineFuncs[391](DIALOG_BOXES_BAG, Descriptor)

	Descriptor.TempParams = nil
end

DBGLOGON = {}

function DBGLOG(Tag, ...)
	return
end

HOT_NEWS_BAG = _CScript.S0425050575272361228949370234985703984251463("[T] HOT_NEWS.BAG")

_CScript.S00351648439434560188607502349857039(HOT_NEWS_BAG, true)

function ADD_HOT_NEWS(Text)
	_EngineFuncs[391](HOT_NEWS_BAG, Text)
end

LENS_FLARE_STACK = _CScript.S04260337395015127791801002349857("[V,V] LENS_FLARE_STACK.BAG")

function AddLensFlare(Color, Position3D, UseCenter)
	if UseCenter == nil then
		UseCenter = true
	end

	Color.w = UseCenter == true and 1 or 0

	_EngineFuncs[391](LENS_FLARE_STACK, Color, Position3D)
end

VolumetricFog_ForConstants = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\VOLUMETRIC_FOG.LUA")
SPOTLIGTHSHAFT_BAG = _CScript.S0425050575272361228949370234985703984251463("SPOTLIGTHSHAFT.BAG")

_CScript.S00351648439434560188607502349857039(SPOTLIGTHSHAFT_BAG, true)

function AddSpotLightShaftFog(Color_, Matrix_, Fov_, ZbufferResIndex_, Range_, ShaftParam2_)
	if Range_ ~= 0 then
		_EngineFuncs[391](SPOTLIGTHSHAFT_BAG, Color_, Matrix_, Fov_, ZbufferResIndex_, Range_, ShaftParam2_)
	end
end

function SetTheDirectLightShaftFog(DirecL)
	if DirecL then
		local ForFog = {
			GodRays = DirecL.GodRays,
			Color = DirecL.Color
		}

		for iiii = 1, #DirecL do
			ForFog[iiii] = {
				LightCameras = DirecL[iiii].LightCameras,
				LIGHZBUFF1_Colors = DirecL[iiii].LIGHZBUFF1_Colors,
				ProjZ = DirecL[iiii].ProjZ
			}
		end

		_EngineFuncs[353](VolumetricFog_ForConstants, 10, ForFog)
	else
		_EngineFuncs[353](VolumetricFog_ForConstants, 10, nil)
	end
end

function GetTheDirectLightShaftFog()
	return _EngineFuncs[352](VolumetricFog_ForConstants, 11)
end

function SwapTheDirectLightShaftFog()
	local Swap = _EngineFuncs[352](VolumetricFog_ForConstants, 10)

	_EngineFuncs[353](VolumetricFog_ForConstants, 11, Swap)
end

function Draw2DSprite(Position3d, media, Color, ZTest, UpAxis, Shader, Offset, Flags)
	if media == nil then
		_EngineFuncs[351]("Draw2DSprite: Invalid media index")

		return
	end

	UpAxis = UpAxis or Vector4(0, 0, 1, 1)
	Offset = Offset or Vector4(0, 0, 0, 0)
	Flags = Flags or 0
	local Shdr = Shader or -1

	if PERSISTANCE_HKEY then
		_EngineFuncs[390](SPRITEFARM_STACK, PERSISTANCE_HKEY, PERSISTANCE_TIME, Position3d, Color, Offset, UpAxis, "", media, Shdr, ZTest, true, Flags)

		PERSISTANCE_HKEY = PERSISTANCE_HKEY + 1
	else
		_EngineFuncs[391](SPRITEFARM_STACK, Position3d, Color, Offset, UpAxis, "", media, Shdr, ZTest, true, Flags)
	end
end

function Draw2DSprite_CAMERASPACE(Position3d, media, Color, ZTest, UpAxis, Shader, Offset, Flags)
	local C = Position3d:Clone()
	C.w = -C.w

	Draw2DSprite(C, media, Color, ZTest, UpAxis, Shader, Offset, Flags)
end

IMPOSTOR_STACK = _CScript.S0425050575272361228949370234985703984251463("[V,M,I,I,I] IMPOSTOR_STACK.BAG")

_CScript.S00351648439434560188607502349857039(IMPOSTOR_STACK, true)

function DrawImpostor(Position3d, WORLDMATRIX, mAlbedo, mNrmale, mPrender)
	if PERSISTANCE_HKEY then
		_EngineFuncs[390](IMPOSTOR_STACK, PERSISTANCE_HKEY, PERSISTANCE_TIME, Position3d, WORLDMATRIX, mAlbedo, mNrmale, mPrender)

		PERSISTANCE_HKEY = PERSISTANCE_HKEY + 1
	else
		_EngineFuncs[391](IMPOSTOR_STACK, Position3d, WORLDMATRIX, mAlbedo, mNrmale, mPrender)
	end
end

SPRITEFARM_STACK = _CScript.S04260337395015127791801002349857("[V,V,V,V,T,I,I,B,B,I] SPRITEFARM_STACK.BAG")

function Draw2DText(Position3d, Text, Color, ZTest, Offset, Font2Use, UpAxis)
	if Text == nil then
		_EngineFuncs[351]("Draw2DText: Invalid text")

		return
	end

	Offset = Offset or Vector4(25, 25, 0, 1)
	Font2Use = Font2Use or -1
	UpAxis = UpAxis or Vector4(0, 0, 1, 1)
	local Shdr = -1

	if PERSISTANCE_HKEY then
		_EngineFuncs[390](SPRITEFARM_STACK, PERSISTANCE_HKEY, PERSISTANCE_TIME, Position3d, Color, Offset, UpAxis, Text, Font2Use, Shdr, ZTest, false, 0)

		PERSISTANCE_HKEY = PERSISTANCE_HKEY + 1
	else
		_EngineFuncs[391](SPRITEFARM_STACK, Position3d, Color, Offset, UpAxis, Text, Font2Use, Shdr, ZTest, false, 0)
	end
end

function Draw2DText_CAMERASPACE(Position3d, Text, Color, ZTest, Offset, Font2Use, UpAxis)
	local C = Position3d:Clone()
	C.w = -C.w

	Draw2DText(C, Text, Color, ZTest, Offset, Font2Use, UpAxis)
end

function Draw2DTextInScreenSpace(screenX, screenY, text, color, scale)
	if not WORLDIA then
		WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
	end

	local camMatrix = _EngineFuncs[352](WORLDIA, 10)

	if camMatrix ~= nil then
		local maxScreenSize = 200
		local position3d = camMatrix.T + camMatrix.I * screenX * maxScreenSize + camMatrix.J * screenY * maxScreenSize + camMatrix.K * -500
		position3d.w = scale or 0.75
		local zTest = false
		local offset = Vector4()
		color = color or Vector4(1, 0, 0, 1)

		Draw2DText(position3d, text, color, zTest, offset)
	end
end

local MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")

function AddSpark(PosMatrix, SpeedMatrix)
	_EngineFuncs[384](MAN_FX, "SpawnImpactSparksFX", PosMatrix.T, SpeedMatrix.T)
end

GRENADE_EXPLOSION_BAG = _CScript.S04260337395015127791801002349857("[V,F] GRENADE_EXPLOSION.BAG")

function AddGrenadeExplosion(Position, Radius)
	_EngineFuncs[391](GRENADE_EXPLOSION_BAG, Position, Radius)
end

FAST_LUMS_STACK = _CScript.S0425050575272361228949370234985703984251463("[V,V,V,V,I,B,B] FAST_LUMS_STACK.BAG")

function AddFastLight(Type, Center_RadiusW, Color, Direction, ActivInProbeLight, DoSpecular, ClippingVector)
	if ActivInProbeLight == nil then
		ActivInProbeLight = true
	end

	if DoSpecular == nil then
		DoSpecular = true
	end

	if PERSISTANCE_HKEY then
		_EngineFuncs[390](FAST_LUMS_STACK, PERSISTANCE_HKEY, PERSISTANCE_TIME, Center_RadiusW, Color, Direction, ClippingVector or Vector4(0, 0, -1, 100000), Type, ActivInProbeLight, DoSpecular)

		PERSISTANCE_HKEY = PERSISTANCE_HKEY + 1
	else
		_EngineFuncs[391](FAST_LUMS_STACK, Center_RadiusW, Color, Direction, ClippingVector or Vector4(0, 0, -1, 100000), Type, ActivInProbeLight, DoSpecular)
	end
end

FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I] FBX_LIST.BAG")
FBX_LIST_BAG_TRANSP = _CScript.S0425050575272361228949370234985703984251463("[I] FBX_LIST_TRANSP.BAG")

function AddFBXToScene(fbx)
	_CScript.S08431272407465994956286902349857039842(fbx)

	if PERSISTANCE_HKEY then
		_EngineFuncs[390](FBX_LIST_BAG, PERSISTANCE_HKEY, PERSISTANCE_TIME, fbx)

		PERSISTANCE_HKEY = PERSISTANCE_HKEY + 1
	else
		_EngineFuncs[391](FBX_LIST_BAG, fbx)
	end
end

function AddFBXToSceneNoFreeze(fbx)
	_EngineFuncs[391](FBX_LIST_BAG, fbx)
end

function AddFBXListToScene(fbxList)
	for _, fbx in ipairs(fbxList) do
		AddFBXToScene(fbx)
	end
end

FBX_LIST_BAG_2 = _CScript.S0425050575272361228949370234985703984251463("[I,I] FBX_LIST_2.BAG")

function AddFBXToScene_FinalDraw(fbx, shader)
	_CScript.S08431272407465994956286902349857039842(fbx)
	_EngineFuncs[391](FBX_LIST_BAG_2, fbx, shader)
end

DECALS_BAG = _CScript.S0425050575272361228949370234985703984251463("[I,B] DECALS_LIST.BAG")
DECALS_BAG_LINKEDFBX = _CScript.S0425050575272361228949370234985703984251463("[I,B] Decals bags Linked FBXS.BAG")

function AddFBXToScene_Decals(fbx, AlphaInAlbedo)
	local MMIn, MMax = _EngineFuncs[283](fbx)
	local M = Matrix()
	M.T = (MMIn + MMax) * 0.5
	M.T.w = 1

	_CScript.S08431272407465994956286902349857039842(fbx)
	_EngineFuncs[391](DECALS_BAG, fbx, AlphaInAlbedo == true)
end

function AddFBXListToScene_Decal(decal_list)
	for _, fbx in ipairs(decal_list) do
		AddFBXToScene_Decals(fbx)
	end
end

ZBOXEBAG_CREATION = _CScript.S0425050575272361228949370234985703984251463("ZBOXES CREATE.BAG")

_CScript.S00351648439434560188607502349857039(ZBOXEBAG_CREATION, false)

function Add_3DDecal(Lvl, SceneName, ZScale, ZOffset, Digging, DecalMatrix, UNICNUM)
	_EngineFuncs[391](ZBOXEBAG_CREATION, Lvl, SceneName, ZScale, ZOffset, Digging, DecalMatrix, UNICNUM or -1)
end

ZBOXEBAG_DESTRUCTION = _CScript.S0425050575272361228949370234985703984251463("ZBOXES DESTRUCT.BAG")

_CScript.S00351648439434560188607502349857039(ZBOXEBAG_DESTRUCTION, true)

function delete_3DDecal(UNICNUM)
	_EngineFuncs[391](ZBOXEBAG_DESTRUCTION, UNICNUM)
end

VOLUMETRIC_FOG_BAG = _CScript.S0425050575272361228949370234985703984251463("[I,V] VOLUMETRIC_FOG_BAG.BAG")

function AddFBXToScene_VolumetricFog(fbx, Color)
	_CScript.S08431272407465994956286902349857039842(fbx)
	_EngineFuncs[391](VOLUMETRIC_FOG_BAG, fbx, Color)
end

function AddFBXListToScene_VolumetricFog(fbxList)
	for _, fbxList in ipairs(fbxList) do
		AddFBXToScene_VolumetricFog(table.unpack(fbxList))
	end
end

OUTLINED_FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I,V,V,V,F,B] OUTLINED_FBX_LIST_BAG.BAG")

function AddFBXToScene_OutlinedWithoutFreeze(fbx, color, Thickness, ColorHiden, ColorEffect, ZBias, DoTransparency)
	color = color or Vector4(1, 0, 0, 0)
	ColorEffect = ColorEffect or Vector4(0.5, 0.5, 1, 1)
	ColorEffect.w = ZBias or 0

	_EngineFuncs[391](OUTLINED_FBX_LIST_BAG, fbx, color, ColorHiden or Vector4(0, 0, 0, 0), ColorEffect, Thickness or 1, DoTransparency or false)
end

function AddFBXToScene_Outlined(fbx, color, Thickness, ColorHiden, ColorEffect, ZBias, DoTransparency)
	_CScript.S08431272407465994956286902349857039842(fbx)
	AddFBXToScene_OutlinedWithoutFreeze(fbx, color, Thickness, ColorHiden, ColorEffect, ZBias, DoTransparency)
end

DISAPPEARBAG = _CScript.S0425050575272361228949370234985703984251463("[I,F,V] DISAPEARBAG.BAG")

_CScript.S00351648439434560188607502349857039(DISAPPEARBAG, true)

function SCENE_SetDisappear(SceneIndx, Factor, Color)
	if _CScript.S08111002665966614388933202349857039842514632527848199495(SceneIndx) == true then
		_CScript.S08431272407465994956286902349857039842(SceneIndx)
		_EngineFuncs[391](DISAPPEARBAG, SceneIndx, 1 - Factor, Color or Vector4(0.5, 0.5, 1, 1))
	else
		_CScript.S0863045077501208287361270234985703984251(SceneIndx, 0, Vector4(0, 0, 0, 0))
		_CScript.S0863045077501208287361270234985703984251(SceneIndx, 1, Vector4(0, 0, 0, 0))
		_CScript.S08620667089072943714790102349857039842514632527(SceneIndx, -1, -1, -1)
	end
end

UI_TRANPS_FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I,F,V,B,F,I?] UI_TRANPS_FBX_LIST_BAG.BAG")

function AddFBXToScene_UI_Transparency(fbx, transp, ghostColor, useZ, gammaPow, objectIDX)
	_CScript.S08431272407465994956286902349857039842(fbx)
	_EngineFuncs[391](UI_TRANPS_FBX_LIST_BAG, fbx, transp, ghostColor or Vector4(), useZ or true, gammaPow or 1, objectIDX)
end

OVERLAY_TRANPS_FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I,F,V,B,F] OVERLAY_TRANPS_FBX_LIST_BAG.BAG")

function AddFBXToScene_Overlay_Transparency(fbx, transp, ghostColor, useZ, gammaPow)
	_CScript.S08431272407465994956286902349857039842(fbx)
	_EngineFuncs[391](OVERLAY_TRANPS_FBX_LIST_BAG, fbx, transp, ghostColor or Vector4(), useZ or true, gammaPow or 1)
end

PRE_UI_TRANPS_FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I,F,F,F,F,F] PRE_UI_TRANPS_FBX_LIST_BAG.BAG")

function AddFBXToScene_Pre_UI_Transparency(fbx, rgbMult, saturateFactor, alphaMult, gammaPow, fadeBorder)
	_CScript.S08431272407465994956286902349857039842(fbx)
	_EngineFuncs[391](PRE_UI_TRANPS_FBX_LIST_BAG, fbx, rgbMult or 1, saturateFactor or 1, alphaMult or 0, gammaPow or 2.2, fadeBorder and 1 or 0)
end

AnnexeRenderDirty_BAG = _CScript.S0425050575272361228949370234985703984251463("[I] AnnexeRenderDirty.BAG")

function AnnexeRenderQuery(LuaMediaIndex)
	_EngineFuncs[391](AnnexeRenderDirty_BAG, LuaMediaIndex)
end

AdditionalRenderTexture_BAG = _CScript.S0425050575272361228949370234985703984251463("[M,V,I,F,I,I] AdditionalRenderTexture.BAG")

_CScript.S00351648439434560188607502349857039(AdditionalRenderTexture_BAG, true)

function AddRenderTexture(Camera, Focale, MediaTextureIndex, NearClip, Flags, RequireFlags)
	NearClip = NearClip or 1
	Flags = Flags or 0
	RequireFlags = RequireFlags or 2

	_EngineFuncs[391](AdditionalRenderTexture_BAG, Camera, Focale, MediaTextureIndex, NearClip, Flags, RequireFlags)
end

GL = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
SPOT_LUMS_STACK = _CScript.S0425050575272361228949370234985703984251463("[I,I,V,V,V,F,B,B,F,F?] SPOT_LUMS_STACK.BAG")

function AddKeyLight(HKEY, Type, Dir, Pos, Color, FarClip, ShadowBuff, EmitInProbeLight, FallOff, GodRaysFactor, DoSpecular)
	if Type == 2 or Type == 3 then
		AddFastLight(Type, Vector4(Pos.x, Pos.y, Pos.z, FarClip), Color, Dir, EmitInProbeLight, DoSpecular)

		return
	end

	if ShadowBuff == nil then
		ShadowBuff = true
	end

	if EmitInProbeLight == nil then
		EmitInProbeLight = true
	end

	if FallOff == nil then
		FallOff = 0.9
	end

	if Type == 1 then
		_EngineFuncs[391](SPOT_LUMS_STACK, HKEY, Type, Dir, Pos, Color, FarClip * SPOT_LENGTH_MUL, ShadowBuff, EmitInProbeLight, FallOff, GodRaysFactor)
	else
		_EngineFuncs[391](SPOT_LUMS_STACK, HKEY, Type, Dir, Pos, Color, FarClip, ShadowBuff, EmitInProbeLight, FallOff, GodRaysFactor)
	end
end

function AddLight(Type, Dir, Pos, Color, FarClip, ShadowBuff, EmitInProbeLight, FallOff, GodRaysFactor)
	AddKeyLight(_EngineFuncs[363](), Type, Dir, Pos, Color, FarClip, ShadowBuff, EmitInProbeLight, FallOff, GodRaysFactor)
end

function AddLightList(lightList)
	for _, light in ipairs(lightList) do
		AddLight(table.unpack(light))
	end
end

ELECTRIC_FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I,I,F,V,F,F] ELECTRIC_FBX_LIST_BAG.BAG")

function AddFBXToScene_Electric(Scene, Grow, Tiling, Color, Speed)
	Grow = Grow or 0.5
	Tiling = Tiling or 1
	Speed = Speed or 1
	Color = Color or Vector4(0.1, 0.1, 1, 1)

	_CScript.S08431272407465994956286902349857039842(Scene)
	_EngineFuncs[391](ELECTRIC_FBX_LIST_BAG, Scene, 0, -Grow, Color, Tiling, Speed)
end

FORCE_FIELD_FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I,I,F,V,V,V,F,F] FORCE_FIELD_LIST_BAG.BAG")

function AddFBXToScene_ForceField(Scene, Grow, Tiling, Speed, MainColor, ArcColor, Position)
	Grow = Grow or 0.5
	Tiling = Tiling or 1
	Speed = Speed or 1
	MainColor = MainColor or Vector4(0.1, 0.1, 1, 1)
	ArcColor = ArcColor or Vector4(0.1, 0.1, 1, 1)

	if Position ~= nil then
		Position.w = 1
	else
		Position = Vector4(0, 0, 0, 0)
	end

	_CScript.S08431272407465994956286902349857039842(Scene)
	_EngineFuncs[391](FORCE_FIELD_FBX_LIST_BAG, Scene, 0, -Grow, MainColor, ArcColor, Position, Tiling, Speed)
end

EDGE_FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I,I,F,V,V,F,F] EDGE_FBX_LIST_BAG.BAG")

function AddFBXToScene_Edge(Scene, Grow, Color, Position, EdgeFactor, ObjectIDX, _Speed)
	Grow = Grow or 0.5
	Color = Color or Vector4(0.1, 0.1, 1, 1)
	EdgeFactor = EdgeFactor or 1
	_Speed = _Speed or 0

	if Position ~= nil then
		Position.w = 1
	else
		Position = Vector4(0, 0, 0, 0)
	end

	ObjectIDX = ObjectIDX or -1

	_CScript.S08431272407465994956286902349857039842(Scene)
	_EngineFuncs[391](EDGE_FBX_LIST_BAG, Scene, ObjectIDX, -Grow, Color, Position, EdgeFactor, _Speed)
end

HOLOGRAM_FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I,I,F,V,F,F,I] HOLOGRAM_FBX_LIST_BAG.BAG")

function AddFBXToScene_Hologram(Scene, _Color, _EdgeFactor, _ObjectIDX, _NoiseTiling, _NoiseIntensity, _Offset)
	_Offset = _Offset or Scene
	_Color = _Color or Vector4(0.2, 0.4, 1, 1)
	_EdgeFactor = _EdgeFactor or 1
	_NoiseTiling = _NoiseTiling or 1
	_NoiseIntensity = _NoiseIntensity or 1
	_ObjectIDX = _ObjectIDX or -1

	_CScript.S08431272407465994956286902349857039842(Scene)
	_EngineFuncs[391](HOLOGRAM_FBX_LIST_BAG, Scene, _ObjectIDX, _EdgeFactor, _Color, _NoiseTiling, _NoiseIntensity, _Offset)
end

HOLOGRAPH_FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I] HOLOGRAPH_FBX_LIST_BAG.BAG")

function AddFBXToScene_Holograph(Scene)
	_CScript.S08431272407465994956286902349857039842(Scene)
	_EngineFuncs[391](HOLOGRAPH_FBX_LIST_BAG, Scene)
end

SPRITE3D_FBX_LIST_BAG = _CScript.S0425050575272361228949370234985703984251463("[I,F] SPRITE3D_FBX_LIST_BAG.BAG")

function AddFBXToScene_Sprite3D(Scene, TranspMult)
	_EngineFuncs[391](SPRITE3D_FBX_LIST_BAG, Scene, TranspMult)
end

BOT_INFONAV = _CScript.S0425050575272361228949370234985703984251463("BOT_INFONAV.BAG")

_CScript.S00351648439434560188607502349857039(BOT_INFONAV, true)

function SetBotInfoNav(UnicIndex, Pos3D, Type, SubType, ReadyTimer, TeamID)
	_EngineFuncs[390](BOT_INFONAV, UnicIndex, 20, UnicIndex, Pos3D.x, Pos3D.y, Pos3D.z, Type, SubType or "", ReadyTimer or 0, TeamID or 0)
end

DECAL_BAG = _CScript.S0425050575272361228949370234985703984251463("DECALPOOL.BAG")

function AskDecalFunction(functionID, ...)
	_EngineFuncs[391](DECAL_BAG, functionID, {
		...
	})
end

function StandByThis(HowLong)
	PERSISTANCE_HKEY = _CScript.S03770792633994897650922102349857039842514() * 256 * 256 + _EngineFuncs[370]() * 256
	HowLong = math.min(math.max(HowLong, 0), 7)
	PERSISTANCE_TIME = _EngineFuncs[372](HowLong) + 1

	return PERSISTANCE_TIME
end

function StandByThis_Lod(Center, Radius)
	local camMatrix = _EngineFuncs[352](WORLDIA, 10)

	if camMatrix ~= nil then
		local Dist = Center - camMatrix.T
		local Imp = 2 * Radius / Dist:Norm()
		Imp = math.floor(7 - Imp * 16)
		Imp = math.min(math.max(Imp, 0), 7)
		local R = StandByThis(Imp)

		return R
	elseif PERSISTANCE_HKEY then
		PERSISTANCE_HKEY = _CScript.S03770792633994897650922102349857039842514() * 256 * 256 + _EngineFuncs[370]() * 256
	end

	return 0
end

MAN_TROPHY = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_TROPHY.LUA")

function TRP_ValidTrophy(trp, inc)
	_EngineFuncs[359](MAN_TROPHY, "IncrementTrophyValue", trp, inc)
end

function Disassembler(Func)
	Dump = Dump or require("jit.bc")
	F = {
		flush = function ()
			return
		end,
		write = function (Slf, Txt)
			Txt = string.gsub(Txt, "\n", " ")
			Txt = string.gsub(Txt, "CALL", "##C00FCALL##CFFF")
			Txt = string.gsub(Txt, "GGET", "##C0FFGGET##CFFF")
			Txt = string.gsub(Txt, "GSET", "##C0FFGSET##CFFF")

			_EngineFuncs[349](Txt)
		end
	}

	Dump.dump(Func, F)
end
