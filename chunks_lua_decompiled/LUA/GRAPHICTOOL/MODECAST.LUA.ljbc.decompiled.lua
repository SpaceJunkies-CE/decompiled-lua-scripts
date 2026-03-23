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

local MODE_IK_SLAVE = true
local WorldLoaded = false
local ModeSplit = false
local Fullscreen = false
local DrawInterface = true
local ScoreBoardDisplayRatio = 0
local ScoreBoardWantedDisplayRatio = ScoreBoardDisplayRatio
local HelpDisplayRatio = 0
local HelpWantedDisplayRatio = HelpDisplayRatio

dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\2DTOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
TITLEFONT = _CScript.S04260337395015127791801002349857(Font_ToString(FONTS.DialogBox))
MUTE = _CScript.S04260337395015127791801002349857(".\\DATA\\Assets\\UI\\MUTE.png")
LUAMENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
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
SIDEPANEL = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SIDEPANEL.LUA")
STATS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\STATS.LUA")
GLOBAL_FADE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GLOBAL_FADE.LUA")
DIALOG_BOX = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX.LUA")
BLACKHOLE = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\BLACKHOLE.LUA")
GRASS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRASS.LUA")
ZBOXES = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\ZBOXES.LUA")
MIRROR = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\MIRROR.LUA")
SCREEN_SHOTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\SCREEN_SHOTS.LUA")
MAN_HUD = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_HUD.LUA")
MAN_DETECTION = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_DETECTION.LUA")
MAN_ANTIPUKE = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_ANTIPUKE.LUA")
PLAYER_MANAGER = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_PLAYER_INFO.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_GAME.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_INTEL.LUA")
MAN_LOCA = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_LOCALIZATION.LUA")
CasterMode_Rank_2v2 = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\UI\\CasterMode\\CasterMode_Rank_2v2.png")
CasterMode_PlayerSlot_2v2 = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\UI\\CasterMode\\CasterMode_PlayerSlot_2v2.png")
CasterMode_PlayerSlot_Side = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\UI\\CasterMode\\CasterMode_PlayerSlot_Side.png")
CasterMode_PlayerSlot_Side02 = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\UI\\CasterMode\\CasterMode_PlayerSlot_Side02.png")
CasterMode_ScreenCorner = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\UI\\CasterMode\\CasterMode_ScreenCorner.png")
CasterMode_PlayerSlot = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\UI\\CasterMode\\CasterMode_PlayerSlot.png")
CasterMode_ScoreBorder = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\UI\\CasterMode\\CasterMode_ScoreBorder.png")
Crown = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/INTELS/PlayerStatusKing.png")
Logo = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\UI\\Menu\\LOGO_FINAL_TitleOnly.png")
FFABack = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\UI\\CastScoreBackground.png")
VideoTitleKEY_L = _CScript.S04260337395015127791801002349857(".\\DATA\\Assets\\TextureBank\\Video\\Intro\\LOGO_space_junkies_VR_v26_02[PO].avi")
MyShaderCopyAlpha = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	C.rgba *= vector0.x;
	RETURN(C);
]])
MyShaderCopy = _EngineFuncs[292]("\tRETURN((FETCH_B(tx0,TexCoord)));\n")
MyShaderCopyPow = _EngineFuncs[292]("\tRETURN(pow(FETCH_B(tx0,TexCoord),2.2));\n")
MyShaderCopyPowParam = _EngineFuncs[292]("\tRETURN(pow(FETCH_B(tx0,TexCoord),vector0.x));\n")
MyShaderCopyPowHalf = _EngineFuncs[292]("\tRETURN(pow(FETCH_B(tx0,TexCoord)*0.65,2.2));\n")
MyShaderCopyPow_Alpha = _EngineFuncs[292]("\tRETURN(pow(clamp(FETCH_B(tx0,TexCoord)*vector0,0,1),2.2));\n")
MyShaderSet0 = _EngineFuncs[292]("\tRETURN(vector0);\n")
MyShaderWhite = _EngineFuncs[292]("\tRETURN(1);\n")
MyShaderbORDER = _EngineFuncs[292]([[
	float BorderSiez = 4;
	float2 DistTB = 1-abs(TexCoord-0.5) * 2.03;
	if ((DistTB.x > length(ddx(TexCoord))*BorderSiez) &&
		(DistTB.y > length(ddy(TexCoord))*BorderSiez)) discard;
	//RETURN(float4(vector0.xyz,1));
	RETURN(vector0);
]])
MyCONTROLEDShaderbORDER = _EngineFuncs[292]("\tif (TexCoord.x > vector1.x && TexCoord.x < (1.0f-vector1.x) && TexCoord.y > vector1.x && TexCoord.y < (1.0f-vector1.x)) discard;\n\tRETURN(vector0);\n")
ShaderVumeter = _EngineFuncs[292]([[
		float4 r = 1;
		r.rgb *= pow(abs(sin(TexCoord.y * 3.1415927*10)),0.5);
		r.rgb = clamp(r.rgb,0,1);
		//r.rgb *= pow(sin(TexCoord.x * 3.1415927*6)*0.75+1.20,15);
		//r.rgb = clamp(r.rgb,0,1);
		
		if (TexCoord.y > 0.666) r.rgb *= float3(1,0.25,0.25);
		else  r.rgb *= float3(0.25,1,0.25);
		if (TexCoord.y < vector0.x)
			r.rgb *= 1;
		else
			r.rgb *= 0.05;
			
		r.rgb = clamp(r.rgb,0,1);
		r.rgb *= pow(abs(sin(TexCoord.x * 3.1415927*2)),0.5);
		
		
		return r;
		]])
ShaderMUTE = _EngineFuncs[292]([[
		float4 r = FETCHCLAMP_B(tx0,TexCoord * float2(1,2.0)+float2(0,-0.5));
		r.xyz = 0.25 * r.w;
		r.w = max(r.w,0.9);
		RETURN(r);
		]])
ShaderTextNameBack = _EngineFuncs[292]([[
		float4 R = vector0;
		R.a = 1;
		//discard;
		RETURN(R.rgba);
		]])
ShaderTextName = _EngineFuncs[292]([[
			float4 Color = FETCH_B(tx0,TexCoord).r;
			Color.a *= 1.5;
			Color.rgb = Color.a - Color.b;//* (1-Color.b) * 0.5;
			//discard;
			//Color = TexCoord2.y;
			RETURN(Color * vector0.bgra);
			]])
MyShaderHDecay = _EngineFuncs[292]([[
	float x = pow(TexCoord.x, vector2.r);
	float4 color = vector0 * (1-x) + vector1 * x;
	RETURN(color);
]])
local MyShaderCopyPowParamVSym = _EngineFuncs[292]([[
	float2 coord = TexCoord;
	coord.x = coord.x;
	coord.y = 1-coord.y;
	float4 C = FETCHCLAMP_B(tx0,coord);
	C.rgba *= vector1.rgba;
	RETURN(pow(C,vector0.x));
]])
local MyShaderCopyPowParamHVSym = _EngineFuncs[292]([[
	float2 coord = TexCoord;
	coord.x = 1-coord.x;
	coord.y = 1-coord.y;
	float4 C = FETCHCLAMP_B(tx0,coord);
	C.rgba *= vector1.rgba;
	RETURN(pow(C,vector0.x));
]])
local MyShaderCopyPowParamHSym = _EngineFuncs[292]([[
	float2 coord = TexCoord;
	coord.x = 1-coord.x;
	coord.y = coord.y;
	float4 C = FETCHCLAMP_B(tx0,coord);
	C.rgba *= vector1.rgba;
	RETURN(pow(C,vector0.x));
]])
Microphon0 = {
	_CScript.S04260337395015127791801002349857("PLAYERVOICE.MIC"),
	_CScript.S04260337395015127791801002349857("PLAYERVOICE.MIC"),
	_CScript.S04260337395015127791801002349857("PLAYERVOICE.MIC"),
	_CScript.S04260337395015127791801002349857("PLAYERVOICE.MIC")
}
Microphon0 = {
	_CScript.S04260337395015127791801002349857("NET_0.STRM"),
	_CScript.S04260337395015127791801002349857("NET_1.STRM"),
	_CScript.S04260337395015127791801002349857("NET_2.STRM"),
	_CScript.S04260337395015127791801002349857("NET_3.STRM")
}

local function LOCALIZE_SP(FuckingString)
	LocaRdy = LocaRdy or _EngineFuncs[357](MAN_LOCA, "this", "LocaDB")

	if not LocaRdy then
		return ""
	end

	return LOC(FuckingString)
end

local Modefast = false
local GLOBALSCALE_X = 0.77
local ScaleLowX = 0.7
local ScaleLowY = 0.75
local Swap = {
	0,
	1,
	2,
	3
}
local CameraPrevious = {}
local CameraPreviousFocale = {}
local SwapAvaliableSlots = {
	0,
	1,
	2,
	3
}
local PlayerIDBySwapIndex = {}
local SwapIndexByPlayerID = {}
local SwapTime = 0
local SpeedTran = 400
local CameraMode = {
	1,
	1,
	1,
	1
}
local PreviousCameraMode = {
	1,
	1,
	1,
	1
}
local ShoulderCam = 0.75
local OptimForgetViewport = 2
local VOIP_Mute = true
local TrigEffect = {}
local LifeIndice = {}
local FixedCamera = nil
local FixedCameraZOOM = 1
local CameraFollowTheFirst = true
local CurrentFollowedTeam, CurrentFollowedPlayer = nil
local IamInTheRewards = false
local ForceFullScoreboard = false
local isLobby = false
local ADDITIONAL_ViewportsSRC1 = {}
local PostRetreivedCameras = {}
local PostRetreivedCameras2 = {}
local CameraSpeeds = {}
local CameraISRegistered = false
local GameMode, GameEndInfos = nil
local ScoreLayouts = {
	{
		-1,
		0
	},
	{
		0,
		-1,
		1
	},
	{
		-1,
		0,
		1,
		2
	},
	{
		2,
		0,
		-1,
		1,
		3
	}
}
local HelpTexts = {
	{
		"MODECAST_CONTROL",
		"MODECAST_SPACE",
		"MODECAST_TAB",
		"MODECAST_F",
		"MODECAST_I",
		"MODECAST_H",
		"MODECAST_T",
		"MODECAST_Y",
		"MODECAST_PLUS",
		"MODECAST_MINUS"
	},
	{
		"MODECAST_0",
		"MODECAST_1",
		"MODECAST_2",
		"MODECAST_3",
		"MODECAST_4",
		"MODECAST_5",
		"MODECAST_SHIFT5",
		"MODECAST_6",
		"MODECAST_7",
		"MODECAST_8"
	}
}

function MODECAST_Init()
	if _CScript.S06701413753424859944311602349857039() then
		_EngineFuncs[377](180, "MODECAST_RetreiveCamerasREgistered")

		CameraISRegistered = true
	end

	_EngineFuncs[377](201, "MODECAST_WorldLoaded")
	_EngineFuncs[377](267, "OnPlayerRegistered")
	_EngineFuncs[377](268, "OnPlayerUnregistered")
	_EngineFuncs[377](196, "OnGameEnded")
	_EngineFuncs[377](201, "OnMapIsLoaded")
	_EngineFuncs[377](266, "OnGamemodeInitialized")
	_EngineFuncs[377](247, "OnPlayerDied")
	_EngineFuncs[377](279, "OnTeamStatChanged")
end

function MODECAST_RetreiveCamerasREgistered()
	if WorldLoaded then
		PostRetreivedCameras2 = {}
		local listOfPlayers = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayerList")

		for i, player in pairs(listOfPlayers) do
			local swapIndex = SwapIndexByPlayerID[i]
			local matOculus = _EngineFuncs[357](player.lua, "Body_GetSpectatorHeadMatrix")
			CameraSpeeds[swapIndex] = _EngineFuncs[357](player.lua, "GetSlaveBodySpeed") or CameraSpeed[swapIndex]

			if matOculus then
				PostRetreivedCameras2[swapIndex] = matOculus
			else
				local playerMotion = LUA_GetMotionID(player.lua)
				local mat = _FFILocalFuncs[78](playerMotion)
				PostRetreivedCameras2[swapIndex] = mat
			end
		end
	end
end

function MODECAST_RetreiveCameras()
	if not CameraISRegistered then
		MODECAST_RetreiveCamerasREgistered()
	end

	PostRetreivedCameras2 = PostRetreivedCameras
	PostRetreivedCameras = PostRetreivedCameras2
	CurrentPlayerPlayerID = nil
	CurrentPlayerLUA = nil
end

function MODECAST_WorldLoaded()
	WorldLoaded = true
	isLobby = _EngineFuncs[357](LUAMENUWORLD, "IsCurrentWorldLobby")
end

function MODECAST_ComputeViewports(ViewportsSRC1, DynamicOsampling)
	ADDITIONAL_ViewportsSRC1 = {}

	if not _CScript.S03701129948986181191568602349857039842514() or not WorldLoaded then
		return ViewportsSRC1
	end

	local listOfPlayers = {}
	local gListOfPlayer = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayerList")

	for playerID, playerInfos in pairs(gListOfPlayer) do
		listOfPlayers[SwapIndexByPlayerID[playerID]] = playerInfos
	end

	if listOfPlayers and not listOfPlayers[0] and not listOfPlayers[1] and not listOfPlayers[2] and not listOfPlayers[3] then
		return ViewportsSRC1
	end

	_FFILocalFuncs[178]()

	local viewportSize = _CScript.S01100492263521379739287002349857039842()
	local NewScaleLowX = GLOBALSCALE_X

	if Fullscreen and not ModeSplit then
		NewScaleLowX = 1
	end

	local dtFactor = _CScript.S0920048163272665575829650234985703984() * 90 * 0.001
	ScaleLowX = _CScript.S026414473385570074520150023498(NewScaleLowX, ScaleLowX, 0.7^dtFactor)
	ScaleLowY = 0.75
	local Max = ViewportsSRC1[1].Vwprt * 1

	if Swap and Swap[1] and Swap[2] and listOfPlayers[Swap[1]] and listOfPlayers[Swap[2]] then
		-- Nothing
	end

	listOfPlayers[3] = listOfPlayers[Swap[4]]
	listOfPlayers[2] = listOfPlayers[Swap[3]]
	listOfPlayers[1] = listOfPlayers[Swap[2]]
	listOfPlayers[0] = listOfPlayers[Swap[1]]
	PostRetreivedCameras[3] = PostRetreivedCameras[Swap[4]]
	PostRetreivedCameras[2] = PostRetreivedCameras[Swap[3]]
	PostRetreivedCameras[1] = PostRetreivedCameras[Swap[2]]
	PostRetreivedCameras[0] = PostRetreivedCameras[Swap[1]]
	CameraSpeeds[3] = CameraSpeeds[Swap[4]]
	CameraSpeeds[2] = CameraSpeeds[Swap[3]]
	CameraSpeeds[1] = CameraSpeeds[Swap[2]]
	CameraSpeeds[0] = CameraSpeeds[Swap[1]]
	local F1 = viewportSize.y / (viewportSize.x * ScaleLowX * ScaleLowX)
	ViewportsSRC1[1].Focale = Vector4(-2, -2 * F1, 2, 2 * F1) * 0.75
	ViewportsSRC1[1].Vwprt.z = ViewportsSRC1[1].Vwprt.z * ScaleLowX

	if listOfPlayers[0] then
		_EngineFuncs[357](listOfPlayers[0].lua, "IKBODY_BehaveLikeMasterCharacter", not MODE_IK_SLAVE)

		CurrentPlayerLUA = listOfPlayers[0].lua
		CurrentPlayerPlayerID = _EngineFuncs[352](CurrentPlayerLUA, 24)

		if PreviousPID ~= CurrentPlayerPlayerID then
			_EngineFuncs[387](252, CurrentPlayerPlayerID)

			PreviousPID = CurrentPlayerPlayerID
		end
	end

	if listOfPlayers[1] then
		_EngineFuncs[357](listOfPlayers[1].lua, "IKBODY_BehaveLikeMasterCharacter", false)
	end

	if listOfPlayers[2] then
		_EngineFuncs[357](listOfPlayers[2].lua, "IKBODY_BehaveLikeMasterCharacter", false)
	end

	if listOfPlayers[3] then
		_EngineFuncs[357](listOfPlayers[3].lua, "IKBODY_BehaveLikeMasterCharacter", false)
	end

	local NumberOfPlayer = 0

	for i, player in pairs(listOfPlayers) do
		NumberOfPlayer = NumberOfPlayer + 1
	end

	function CUT_V(i1, i2)
		ViewportsSRC1[i1].Focale = _FFILocalFuncs[211](ViewportsSRC1[i1].Focale, Vector4(1, 0.4, 1, 0.4))
		ViewportsSRC1[i2] = DeepCopy(ViewportsSRC1[i1])
		ViewportsSRC1[i1].Vwprt.y = (ViewportsSRC1[i1].Vwprt.y + ViewportsSRC1[i1].Vwprt.w) * 0.5
		ViewportsSRC1[i2].Vwprt.w = ViewportsSRC1[i1].Vwprt.y
	end

	function CUT_H(i1, i2)
		ViewportsSRC1[i1].Focale = _FFILocalFuncs[211](ViewportsSRC1[i1].Focale, Vector4(1, 2.5, 1, 2.5))
		ViewportsSRC1[i2] = DeepCopy(ViewportsSRC1[i1])
		ViewportsSRC1[i1].Vwprt.x = (ViewportsSRC1[i1].Vwprt.z + ViewportsSRC1[i1].Vwprt.x) * 0.5
		ViewportsSRC1[i2].Vwprt.z = ViewportsSRC1[i1].Vwprt.x
	end

	local Ratio1 = ViewportsSRC1[1].Vwprt.w / ViewportsSRC1[1].Vwprt.z

	if CameraMode[1] == 0 then
		ViewportsSRC1[1].NearClip = 20
	end

	if ScaleLowX < 0.99 then
		if NumberOfPlayer > 1 then
			if ModeSplit then
				ScaleLowX = 1
				ViewportsSRC1[1].Vwprt.z = DynamicOsampling

				if NumberOfPlayer == 2 then
					ViewportsSRC1[1].Focale = _FFILocalFuncs[211](ViewportsSRC1[1].Focale, Vector4(1, 0.7, 1, 0.7))

					CUT_H(1, 2)
				else
					CUT_V(1, 2)
				end
			else
				ViewportsSRC1[2] = DeepCopy(ViewportsSRC1[1])
				ViewportsSRC1[2].Vwprt.x = Max.z * ScaleLowX
				ViewportsSRC1[2].Vwprt.z = Max.z
				ViewportsSRC1[2].Vwprt.w = Max.w * ScaleLowY
				ScaleLowY = ScaleLowY - 0.25
				ViewportsSRC1[2].Vwprt.y = Max.w * ScaleLowY
			end
		end

		if NumberOfPlayer > 2 then
			if ModeSplit then
				CUT_H(2, 3)

				if NumberOfPlayer == 3 then
					ViewportsSRC1[1].Focale = _FFILocalFuncs[211](ViewportsSRC1[1].Focale, Vector4(1, 2.5, 1, 2.5))
					ViewportsSRC1[1].Vwprt.z = (ViewportsSRC1[1].Vwprt.z + ViewportsSRC1[1].Vwprt.x) * 0.5
				end
			else
				ViewportsSRC1[3] = DeepCopy(ViewportsSRC1[1])
				ViewportsSRC1[3].Vwprt.x = Max.z * ScaleLowX
				ViewportsSRC1[3].Vwprt.z = Max.z
				ViewportsSRC1[3].Vwprt.w = Max.w * ScaleLowY
				ScaleLowY = ScaleLowY - 0.25
				ViewportsSRC1[3].Vwprt.y = Max.w * ScaleLowY
			end
		end

		if NumberOfPlayer > 3 then
			if ModeSplit then
				CUT_H(1, 4)
			else
				ViewportsSRC1[4] = DeepCopy(ViewportsSRC1[1])
				ViewportsSRC1[4].Vwprt.x = Max.z * ScaleLowX
				ViewportsSRC1[4].Vwprt.z = Max.z
				ViewportsSRC1[4].Vwprt.w = Max.w * ScaleLowY
				ScaleLowY = ScaleLowY - 0.25
				ViewportsSRC1[4].Vwprt.y = Max.w * ScaleLowY
			end
		end
	end

	if _CScript.S0427097092706268675145110234985703984251(POST_EFFECT) then
		_EngineFuncs[358](POST_EFFECT, "EXTERNAL_AMPLIFICATOR", 1)
	end

	local VPi = 1

	for i, player in pairs(listOfPlayers) do
		if ViewportsSRC1[VPi] then
			ViewportsSRC1[VPi].Camera = PostRetreivedCameras[i]
			ViewportsSRC1[VPi].CamSpeed = CameraSpeeds[i]

			if CameraMode[VPi] > 4 then
				CameraMode[VPi] = 1
			end

			local TTTTT = Vector4(-1.35, 8.25, 0, 0)

			if CameraMode[VPi] and CameraMode[VPi] == 0 then
				ViewportsSRC1[VPi].Focale = ViewportsSRC1[VPi].Focale * 1
				ViewportsSRC1[VPi].Camera.T = ViewportsSRC1[VPi].Camera.T + ViewportsSRC1[VPi].Camera.J * TTTTT.x + ViewportsSRC1[VPi].Camera.K * TTTTT.y
			elseif CameraMode[VPi] and CameraMode[VPi] ~= 0 then
				PreviousCams = PreviousCams or {}
				ViewportsSRC1[VPi].Camera = ViewportsSRC1[VPi].Camera or Matrix()
				PreviousCams[VPi] = PreviousCams[VPi] or ViewportsSRC1[VPi].Camera
				local BlendF = 0.75
				local QuatCam = _FFILocalFuncs[136](_FFILocalFuncs[157](PreviousCams[VPi], _FFILocalFuncs[159](ViewportsSRC1[VPi].Camera)))
				QuatCam.w = 1
				local NQuaTC = QuatCam:Norm()
				local BlendF = (NQuaTC - 0.221) * 5.5

				if BlendF < 0.15 then
					BlendF = 0.15
				end

				if BlendF > 0.7 then
					BlendF = 0.7
				end

				if CameraMode[VPi] == 2 or CameraMode[VPi] == 3 then
					BlendF = 1
				end

				BlendF = 1 - BlendF
				BlendF = BlendF^(_CScript.S0920048163272665575829650234985703984() / 100)
				local SaveT = PreviousCams[VPi].T * 1
				PreviousCams[VPi] = _FFILocalFuncs[156](ViewportsSRC1[VPi].Camera, PreviousCams[VPi], BlendF)
				PreviousCams[VPi].T = ViewportsSRC1[VPi].Camera.T * 1

				if CameraMode[VPi] == 1 then
					local speed = ViewportsSRC1[VPi].CamSpeed or Vector4(0, 0, 0, 0)
					PreviousCams[VPi].T = PreviousCams[VPi].T - Vector4(speed.x * 0.05, speed.y * 0.05, speed.z * 0.01)
				end

				local NDistNorm = PreviousCams[VPi].T - ViewportsSRC1[VPi].Camera.T
				local DisMax = 50
				local NDist = NDistNorm:Norm() / DisMax

				if NDist > 1 then
					NDistNorm:Normalize()

					NDistNorm = NDistNorm * (NDist - 1) * DisMax
					PreviousCams[VPi].T = PreviousCams[VPi].T - NDistNorm
				end

				ViewportsSRC1[VPi].Camera = PreviousCams[VPi]:Clone()
				local mati = ViewportsSRC1[VPi].Camera

				if CameraMode[VPi] == 4 then
					if modelookat6 then
						local Taget = mati.T:Clone()
						FixedCamera.K = FixedCamera.T - Taget

						FixedCamera.K:Normalize()

						FixedCamera.I = Vector4(0, 0, 1, 1)^FixedCamera.K

						FixedCamera.I:Normalize()

						FixedCamera.J = FixedCamera.K^FixedCamera.I
						FixedCamera = _FFILocalFuncs[160](FixedCamera)
						local Distance = 500 / (FixedCamera.T - Taget):Norm()

						if Distance > 1 then
							Distance = 1
						end

						if Distance < 0.125 then
							Distance = 0.125
						end

						ViewportsSRC1[VPi].Focale = ViewportsSRC1[VPi].Focale * Distance
					else
						local TF = 16 * _CScript.S0920048163272665575829650234985703984() / 1000
						local SpeedFactor = 20

						if _CScript.S03361168572239815025719602349857039842(6) then
							SpeedFactor = SpeedFactor * 4

							if _CScript.S0427097092706268675145110234985703984251(POST_EFFECT) then
								_EngineFuncs[358](POST_EFFECT, "EXTERNAL_AMPLIFICATOR", 2)
							end
						end

						FixedCamera.T = FixedCamera.T + FixedCamera.I * _CScript.S03420257366697747288966602349857(0).x * TF * SpeedFactor
						FixedCamera.T = FixedCamera.T + FixedCamera.K * _CScript.S03420257366697747288966602349857(0).y * -TF * SpeedFactor

						if _CScript.S03361168572239815025719602349857039842(8) then
							FixedCamera.T = FixedCamera.T + FixedCamera.J * -TF * 0.25 * SpeedFactor
						end

						if _CScript.S03361168572239815025719602349857039842(9) then
							FixedCamera.T = FixedCamera.T + FixedCamera.J * -TF * -0.25 * SpeedFactor
						end

						_FFILocalFuncs[153](FixedCamera, "Z", _CScript.S03420257366697747288966602349857(1).x * TF * -0.1 * FixedCameraZOOM * SpeedFactor * 0.05)
						_FFILocalFuncs[153](FixedCamera, "I", _CScript.S03420257366697747288966602349857(1).y * TF * 0.04 * FixedCameraZOOM * SpeedFactor * 0.05)

						FixedCameraZOOM = FixedCameraZOOM * (1 + (_CScript.S03441405621797361966629902349857039842514632() / 256 - _CScript.S0340128913532145078621310234985703984251463() / 256) * 0.01)
						ViewportsSRC1[VPi].Focale = ViewportsSRC1[VPi].Focale * FixedCameraZOOM
					end

					ViewportsSRC1[VPi].Camera = FixedCamera:Clone()
				elseif CameraMode[VPi] == 2 then
					_FFILocalFuncs[153](ViewportsSRC1[VPi].Camera, "J", 3.125)
					_FFILocalFuncs[153](ViewportsSRC1[VPi].Camera, "I", -0.2)

					ViewportsSRC1[VPi].Camera.T = mati.T + mati.K * 120 * ShoulderCam
				elseif CameraMode[VPi] == 3 then
					_FFILocalFuncs[153](ViewportsSRC1[VPi].Camera, "I", -0.3)

					ViewportsSRC1[VPi].Camera.T = mati.T + ((mati.K * 5 + mati.J * 20) * 2 + mati.I * 0) * 0.75
					ViewportsSRC1[VPi].Focale = ViewportsSRC1[VPi].Focale * 1
				else
					_FFILocalFuncs[153](ViewportsSRC1[VPi].Camera, "I", -0.125)

					ViewportsSRC1[VPi].Camera.T = mati.T + (mati.K * 120 + mati.J * 20 + mati.I * 50) * ShoulderCam
				end
			end

			if SwapTime < SpeedTran and CameraPrevious[VPi] then
				if _CScript.S0427097092706268675145110234985703984251(POST_EFFECT) then
					_EngineFuncs[358](POST_EFFECT, "EXTERNAL_AMPLIFICATOR", 2)
				end

				local BlenSS = SwapTime / SpeedTran
				local BlenSS_T = math.min(BlenSS * 1, 1)
				local BlenSS_R = math.max(BlenSS * 1.3 - 0.3, 0)
				BlenSS_R = BlenSS_R^3 * -2 + BlenSS_R^2 * 3
				BlenSS_T = BlenSS_T^3 * -2 + BlenSS_T^2 * 3
				local SaveT = ViewportsSRC1[VPi].Camera.T:Clone()
				ViewportsSRC1[VPi].Camera = _FFILocalFuncs[156](CameraPrevious[VPi], ViewportsSRC1[VPi].Camera, BlenSS_R)
				ViewportsSRC1[VPi].Camera.T = _FFILocalFuncs[163](CameraPrevious[VPi].T, SaveT, BlenSS_T)
				ViewportsSRC1[VPi].Focale = _FFILocalFuncs[163](CameraPreviousFocale[VPi], ViewportsSRC1[VPi].Focale, BlenSS_T)
			else
				CameraPrevious[VPi] = ViewportsSRC1[VPi].Camera * 1
				CameraPreviousFocale[VPi] = ViewportsSRC1[VPi].Focale * 1
			end

			local R = (ViewportsSRC1[VPi].Vwprt.z - ViewportsSRC1[VPi].Vwprt.x) / (ViewportsSRC1[VPi].Vwprt.w - ViewportsSRC1[VPi].Vwprt.y)
			ViewportsSRC1[VPi].Focale = _FFILocalFuncs[211](ViewportsSRC1[VPi].Focale, Vector4(1, R, 1, R))
			ADDITIONAL_ViewportsSRC1[VPi] = {
				Text = player.Name
			}
		end

		VPi = VPi + 1
	end

	local OoDynamicOsampling = 1 / DynamicOsampling

	for i = 1, #ViewportsSRC1 do
		local Ratio2 = (ViewportsSRC1[i].Vwprt.w - ViewportsSRC1[i].Vwprt.y) / (ViewportsSRC1[i].Vwprt.z - ViewportsSRC1[i].Vwprt.x) / Ratio1
		Ratio2 = (1 + Ratio2) / 2
		ViewportsSRC1[i].Focale.x = ViewportsSRC1[i].Focale.x * 1 / Ratio2
		ViewportsSRC1[i].Focale.z = ViewportsSRC1[i].Focale.z * 1 / Ratio2
		ViewportsSRC1[i].Focale.y = ViewportsSRC1[i].Focale.y * Ratio2
		ViewportsSRC1[i].Focale.w = ViewportsSRC1[i].Focale.w * Ratio2
		ViewportsSRC1[i].VwprtFull = ViewportsSRC1[i].Vwprt * OoDynamicOsampling
	end

	_EngineFuncs[353](-1, 0, ViewportsSRC1[1].Camera)

	SwapTime = SwapTime + _CScript.S0920048163272665575829650234985703984()
	ViewportsSRC = DeepCopy(ViewportsSRC1)

	if Modefast then
		ViewportsSRC1[OptimForgetViewport] = ViewportsSRC1[OptimForgetViewport + 1]
		ViewportsSRC1[OptimForgetViewport + 1] = ViewportsSRC1[OptimForgetViewport + 2]
		ViewportsSRC1[OptimForgetViewport + 2] = ViewportsSRC1[OptimForgetViewport + 3]
		OptimForgetViewport = OptimForgetViewport + 1

		if OptimForgetViewport > 4 then
			OptimForgetViewport = 2
		end
	end

	return ViewportsSRC1
end

local PlayerScoreForCamera = {}
local PlayerJustDead = {}
local PreviousPlayerScoreForCamera = {}
local PlayerRankDisplayScale = {}
local TriggerSort = 10
local PlayersStats = {}

function __DrawScoreAtPos(teamID, pos)
	return
end

function __DrawTimeAtPos(pos)
	return
end

function MODECAST_2DPass(ViewportsSRC__, DynamicOsampling)
	if not _CScript.S03701129948986181191568602349857039842514() or not WorldLoaded then
		return ViewportsSRC__
	end

	local hasTimer = _EngineFuncs[357](MAN_GAME, "HasTimer")
	local Timer = nil

	if hasTimer then
		Timer = _EngineFuncs[357](MAN_GAME, "GetTimer")
	end

	PlayersStats = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayersStats")
	local Teams = _EngineFuncs[357](PLAYER_MANAGER, "GetTeams")
	local TeamsStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")
	local GListOfPlayers = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayerList")
	local InfKills = _EngineFuncs[357](PLAYER_MANAGER, "GetKillLogsTexture")
	local PlayerInfos = {}
	local TeamsInfos = {}
	local numberOfPlayers = 0
	local DefaultPlayerInfos = {
		Score = 0
	}
	local DefaultTeamInfos = {
		Score = 0,
		UIColor = Vector4(0.5, 0.5, 0.5, 1)
	}
	local NumberOfTeam = 0

	if Teams then
		for teamID, _ in pairs(Teams) do
			local teamInfos = TeamsInfos[teamID]

			if teamInfos then
				NumberOfTeam = NumberOfTeam + 1
			else
				teamInfos = {}

				for k, v in pairs(DefaultTeamInfos) do
					teamInfos[k] = v
				end
			end

			local teamMedia = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", teamID)
			teamInfos.Score = TeamsStats[teamID].Score or teamInfos.Score
			local color = teamMedia and teamMedia.ScoreboardColor
			teamInfos.UIColor = color or teamInfos.UIColor
			teamInfos.TeamRank = _EngineFuncs[357](PLAYER_MANAGER, "GetGameplayTeamRank", teamID)

			if not teamInfos.TeamRank then
				_EngineFuncs[351]("[MODECAST] no rank for team " .. tostring(TeamID))
			end

			TeamsInfos[teamID] = teamInfos
		end
	end

	local CurrentKing = _EngineFuncs[357](MAN_GAME, "GetCurrentKing")

	if GListOfPlayers then
		for playerID, GplayerInfos in pairs(GListOfPlayers) do
			local playerInfos = PlayerInfos[playerID]

			if not playerInfos then
				playerInfos = {}

				for k, v in pairs(DefaultPlayerInfos) do
					playerInfos[k] = v
				end
			end

			playerInfos.Name = GplayerInfos.Name
			local currentTeamID = GetPlayerTeam(playerID)
			playerInfos.TeamID = currentTeamID
			playerInfos.Score = _EngineFuncs[357](PLAYER_MANAGER, "GetScore", playerID) or playerInfos.Score
			playerInfos.PeerID = PID_IsRealLocalPlayer(playerID) and PID_GetPeerMaster(playerID) or nil
			local infos = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayer", playerID)

			if infos then
				local lifebarData = _EngineFuncs[357](MAN_INTEL, "GetLifebarDataSlave3C", infos.lua)

				if lifebarData then
					playerInfos.LifebarTexture = lifebarData.LifebarTexture
				end
			end

			if CurrentKing and CurrentKing == playerID then
				playerInfos.IsKing = true
				TeamsInfos[currentTeamID].IsKing = true
			end

			local playerJustDead = PlayerJustDead[playerID] or 0
			local JustDead = PlayersStats[playerID].Death - PlayersStats[playerID].Suicide - playerJustDead
			TrigEffect[playerID] = (TrigEffect[playerID] or 1) + JustDead
			local PSFC = (playerInfos.Score - JustDead) * 1000
			PlayerJustDead[playerID] = PlayersStats[playerID].Death - PlayersStats[playerID].Suicide
			PlayerScoreForCamera[playerID] = PlayerScoreForCamera[playerID] * 0.98 + (PSFC - PreviousPlayerScoreForCamera[playerID]) * 0.02
			PreviousPlayerScoreForCamera[playerID] = PSFC
			local rank = TeamsInfos[currentTeamID].TeamRank
			local goal = rank == 1 and 1.25 or 1
			local dtFactor = _CScript.S0920048163272665575829650234985703984() * 90 * 0.001
			PlayerRankDisplayScale[playerID] = _CScript.S026414473385570074520150023498(PlayerRankDisplayScale[playerID], goal, 0.7^dtFactor)
			PlayerInfos[playerID] = playerInfos
			numberOfPlayers = numberOfPlayers + 1
		end
	end

	IamInTheRewards = GameMode == "REWARD"
	local viewportSize = _CScript.S01100492263521379739287002349857039842()

	_FFILocalFuncs[241](-1)
	_EngineFuncs[335](true)
	__DRW_TextSetFont(TITLEFONT)
	__DRW_TextSetScale(1, 1)

	if ModeSplit then
		__DRW_TextSetScale(0.75, 0.75)
	end

	_FFILocalFuncs[173](false, false)
	_FFILocalFuncs[195]()

	local ViewporScale = Vector4(viewportSize.x, viewportSize.y, viewportSize.x, viewportSize.y) * 1 / DynamicOsampling

	_CScript.S020514617049748632360762023498570398425146()

	if ViewportsSRC then
		for i = 1, #ViewportsSRC do
			local playerID = PlayerIDBySwapIndex[Swap[i]]

			if ADDITIONAL_ViewportsSRC1[i] and playerID then
				local M = _FFILocalFuncs[211](ViewportsSRC[i].Vwprt, ViewporScale)
				local PID = 202236193 + i

				if GListOfPlayers[playerID] and GListOfPlayers[playerID].lua then
					local PlayerHealth = _EngineFuncs[357](GListOfPlayers[playerID].lua, "GetOxygenRatio")
					TrigEffect[playerID] = TrigEffect[playerID] * 0.95

					if LifeIndice[playerID] - (PlayerHealth or 1) > 0.01 then
						TrigEffect[playerID] = math.max(TrigEffect[playerID], (LifeIndice[playerID] - (PlayerHealth or 1)) * 15 - TrigEffect[playerID] * 1)

						if TrigEffect[playerID] < 0 then
							TrigEffect[playerID] = 0
						end
					end

					if TrigEffect[playerID] > 1 then
						TrigEffect[playerID] = 1
					end

					LifeIndice[playerID] = PlayerHealth or 1

					_EngineFuncs[349]("test ", i, TrigEffect[playerID])
					_EngineFuncs[356](SIDEPANEL, "Compute_DeathEffect_From_ModeCast", M, ViewportsSRC[i].Vwprt * 1 / DynamicOsampling, TrigEffect[playerID])
					_CScript.S020514617049748632360762023498570398425146()
				end

				if ModeSplit then
					_CScript.S089301670716120038480552023498570398(0, Vector4(0, 0, 0, 1))
					_CScript.S089301670716120038480552023498570398(1, Vector4(0.01))
					_CScript.S01181055763692645060762502349857(M, MyCONTROLEDShaderbORDER)

					M = GetRectByRatio(M, Vector4(0.01, 0.01, 0.99, 0.99))
				end

				local teamID = PlayerInfos and PlayerInfos[playerID] and PlayerInfos[playerID].TeamID

				if teamID and DrawInterface and not GameEndInfos then
					local teamColor = TeamsInfos[PlayerInfos[playerID].TeamID].UIColor:Clone()

					if ModeSplit then
						if numberOfPlayers == 2 then
							local teamInfos = TeamsInfos[teamID]
							local scoreRect = GetRectByRatio(M, Vector4(0.4, 0.85, 0.6, 1))

							if teamInfos.IsKing then
								local crownRect = GetRectByRatio(scoreRect, Vector4(0.3, 0.6, 0.7, 1))

								DrawImageInsideRect(crownRect, Crown, false)
							end

							local crownTextRect = GetRectByRatio(scoreRect, Vector4(0, 0.1, 1, 0.7))

							DrawTextInsideRect(crownTextRect, tostring(teamInfos.Score), nil, 2 * teamInfos.UIColor)
						end
					elseif not isLobby and not IamInTheRewards and not ForceFullScoreboard and i == 1 then
						local cornerRect = GetRectByRatio(M, Vector4(0, 0, 0.08, 0.08))

						DrawImageInsideRect(cornerRect, CasterMode_ScreenCorner, false, nil, nil, 1, nil, nil, teamColor, 2)

						cornerRect = GetRectByRatio(M, Vector4(0, 0.92, 0.08, 1))

						DrawImageInsideRect(cornerRect, CasterMode_ScreenCorner, false, nil, nil, 1, nil, MyShaderCopyPowParamVSym, teamColor, 0)

						cornerRect = GetRectByRatio(M, Vector4(0.92, 0.92, 1, 1))

						DrawImageInsideRect(cornerRect, CasterMode_ScreenCorner, false, nil, nil, 1, nil, MyShaderCopyPowParamHVSym, teamColor, 1)

						cornerRect = GetRectByRatio(M, Vector4(0.92, 0, 1, 0.08))

						DrawImageInsideRect(cornerRect, CasterMode_ScreenCorner, false, nil, nil, 1, nil, MyShaderCopyPowParamHSym, teamColor, 3)

						local scoreRect = GetRectByRatio(M, Vector4(0, 0.85, 1, 1))
						local barRect = GetRectByRatio(scoreRect, Vector4(0.325, 0, 0.675, 0.2))

						DrawImageInsideRect(barRect, CasterMode_ScoreBorder, true, nil, nil, 1, nil, nil, teamColor)

						if numberOfPlayers % 2 == 1 then
							if Timer then
								local timeRect = GetRectByRatio(scoreRect, Vector4(0.2, 0, 0.35, 0.7))

								DrawTimerRect(Timer, timeRect)
							end

							local pointer = 0.4

							for _, teamInfos in pairs(TeamsInfos) do
								local ratio = Vector4(pointer, 0, pointer + 0.05, 1)
								local teamRect = GetRectByRatio(scoreRect, ratio)

								if teamInfos.IsKing then
									local crownRect = GetRectByRatio(teamRect, Vector4(0.2, 0.6, 0.8, 1))

									DrawImageInsideRect(crownRect, Crown, false)
								end

								local crownTextRect = GetRectByRatio(teamRect, Vector4(0, 0.1, 1, 0.7))

								DrawTextInsideRect(crownTextRect, tostring(teamInfos.Score), nil, 2 * teamInfos.UIColor)

								pointer = pointer + 0.15
							end
						else
							if Timer then
								local timeRect = GetRectByRatio(scoreRect, Vector4(0.4, 0.2, 0.6, 0.8))

								DrawTimerRect(Timer, timeRect)
							end

							for drawnTeamID, teamInfos in pairs(TeamsInfos) do
								local ratio = nil
								local width = 0.07

								if drawnTeamID == 0 then
									local base = 0.4
									ratio = Vector4(base - width, 0, base, 1)
								elseif drawnTeamID == 1 then
									local base = 0.6
									ratio = Vector4(base, 0, base + width, 1)
								elseif drawnTeamID == 2 then
									local base = 0.3
									ratio = Vector4(base - width, 0, base, 1)
								elseif drawnTeamID == 3 then
									local base = 0.7
									ratio = Vector4(base, 0, base + width, 1)
								end

								if ratio then
									local teamRect = GetRectByRatio(scoreRect, ratio)

									if teamInfos.IsKing then
										local crownRect = GetRectByRatio(teamRect, Vector4(0.2, 0.6, 0.8, 1))

										DrawImageInsideRect(crownRect, Crown, false)
									end

									local crownTextRect = GetRectByRatio(teamRect, Vector4(0, 0.1, 1, 0.7))

									DrawTextInsideRect(crownTextRect, tostring(teamInfos.Score), nil, 2 * teamInfos.UIColor)
								end
							end
						end
					end

					if PlayerInfos[playerID].LifebarTexture and not isLobby then
						local lifeRect = GetRectByRatio(M, Vector4(0.33, 0.65, 0.66, 1))

						DrawImageInsideRect(lifeRect, PlayerInfos[playerID].LifebarTexture, false, nil, nil, 1, true)
					end

					if ModeSplit and numberOfPlayers > 2 then
						local ratio, shader = nil
						local width = 0.3
						local heigh = 0.3
						local align = 1

						if i == 1 then
							if numberOfPlayers == 3 then
								ratio = Vector4(0, 1 - heigh, width, 1)
							else
								ratio = Vector4(1 - width, 1 - heigh, 1, 1)
							end
						elseif i == 2 then
							ratio = Vector4(1 - width, 1 - heigh, 1, 1)
						elseif i == 3 then
							ratio = Vector4(0, 1 - heigh, width, 1)
						elseif i == 4 then
							ratio = Vector4(0, 1 - heigh, width, 1)
						end

						if ratio.x < 0.5 then
							shader = MyShaderCopyPowParamHSym
							align = 0
						end

						local playerInfoRect = GetRectByRatio(M, ratio)
						playerInfoRect = DrawImageInsideRect(playerInfoRect, CasterMode_PlayerSlot_2v2, false, nil, nil, 1, nil, shader, teamColor, align)
						local colorFactor = 0.2
						local nameColor = Vector4(1, 1, 1, 1)
						local color = teamColor * colorFactor
						color.w = 1
						local playerNameRect = GetRectByRatio(playerInfoRect, Vector4(0, 0.66, 1, 1))

						DrawTextInsideRect(playerNameRect, PlayerInfos[playerID].Name, nil, nameColor, false, 0.8)

						if i == 1 or ModeSplit then
							local kills = PlayerInfos[playerID].Score
							local killsText = nil

							if GameMode == "KING" then
								if kills == 0 then
									killsText = "0 " .. LOCALIZE_SP("MENUSPEC_ZeroPoints")
								elseif kills == 1 then
									killsText = "1 " .. LOCALIZE_SP("MENUSPEC_Onepoint")
								else
									killsText = tostring(kills) .. " " .. LOCALIZE_SP("MENUSPEC_Points")
								end
							elseif kills == 0 then
								killsText = "0 " .. LOCALIZE_SP("MENUSPEC_ZeroKills")
							elseif kills == 1 then
								killsText = "1 " .. LOCALIZE_SP("MENUSPEC_OneKills")
							else
								killsText = tostring(kills) .. " " .. LOCALIZE_SP("MENUSPEC_Kills")
							end

							local death = PlayersStats[playerID].Death
							local deathText = nil

							if death == 0 then
								deathText = "0 " .. LOCALIZE_SP("MENUSPEC_ZeroDeath")
							elseif death == 1 then
								deathText = "1 " .. LOCALIZE_SP("MENUSPEC_OneDeath")
							else
								deathText = tostring(death) .. " " .. LOCALIZE_SP("MENUSPEC_Death")
							end

							local ScoreColor = Vector4(0.7, 0.7, 0.7, 1)
							local ScoreBackColor = teamColor * colorFactor * 0.5
							ScoreBackColor.w = 1
							local playerNameCrownRectTop = GetRectByRatio(playerInfoRect, Vector4(0, 0.33, 1, 0.66))

							DrawTextInsideRect(playerNameCrownRectTop, killsText, nil, ScoreColor, false, 0.8)

							local playerNameCrownRectBottom = GetRectByRatio(playerInfoRect, Vector4(0, 0, 1, 0.33))

							DrawTextInsideRect(playerNameCrownRectBottom, deathText, nil, ScoreColor, false, 0.8)
						end

						local PlayerRank = TeamsInfos[teamID].TeamRank
						local scale = PlayerRankDisplayScale[playerID] or 1
						local Str = string.upper(GetRankToTextShort(PlayerRank))
						local color = teamColor * colorFactor * 0.4
						color.w = 1
						local ratio = nil

						if i == 1 then
							if numberOfPlayers == 3 then
								ratio = Vector4(1 - 0.2 * scale, 0, 1, 0.2 * scale)
							else
								ratio = Vector4(0, 0, 0.2 * scale, 0.2 * scale)
							end
						elseif i == 2 then
							ratio = Vector4(0, 1 - 0.2 * scale, 0.2 * scale, 1)
						elseif i == 3 then
							ratio = Vector4(1 - 0.2 * scale, 1 - 0.2 * scale, 1, 1)
						elseif i == 4 then
							ratio = Vector4(1 - 0.2 * scale, 0, 1, 0.2 * scale)
						end

						local shader = nil
						local textRatio = Vector4(0.4, 0.4, 0.875, 0.875)
						local align = 1

						if ratio.y < 0.5 and ratio.x < 0.5 then
							shader = MyShaderCopyPowParamHVSym
							textRatio = Vector4(0.125, 0.125, 0.6, 0.6)
							align = 2
						elseif ratio.y < 0.5 then
							shader = MyShaderCopyPowParamVSym
							textRatio = Vector4(0.4, 0.125, 0.875, 0.6)
							align = 3
						elseif ratio.x < 0.5 then
							shader = MyShaderCopyPowParamHSym
							textRatio = Vector4(0.125, 0.4, 0.6, 0.875)
							align = 0
						end

						local playerRankRect = GetRectByRatio(M, ratio)
						playerRankRect = DrawImageInsideRect(playerRankRect, CasterMode_Rank_2v2, false, nil, nil, 1, nil, shader, teamColor, align)
						local playerInsideRankRect = GetRectByRatio(playerRankRect, textRatio)

						DrawTextInsideRect(playerInsideRankRect, Str, nil, Vector4(1, 1, 1, 1), false, 0.8)

						if PlayerInfos[playerID].IsKing then
							local crownRect = GetRectByRatio(M, Vector4(0.45, 0.85, 0.55, 1))

							DrawImageInsideRect(crownRect, Crown, false)
						end
					else
						local playerInfoRectRatio = nil

						if i == 1 or ModeSplit then
							playerInfoRectRatio = Vector4(0.25, 0, 0.75, 0.15)
							local playerInfoRect = GetRectByRatio(M, playerInfoRectRatio)
							local colorFactor = 0.6
							local playerRankRect = GetRectByRatio(playerInfoRect, Vector4(0, 0, 0.25, 1))
							local PlayerRank = TeamsInfos[teamID].TeamRank
							local Str = GetRankToTextShort(PlayerRank)
							local color = teamColor * colorFactor * 0.4
							color.w = 1
							local ratioTextBack = nil

							if i == 1 or ModeSplit then
								ratioTextBack = 0.5
							else
								ratioTextBack = 0.8
							end

							local realplayerRankRect = DrawImageInsideRect(playerRankRect, CasterMode_PlayerSlot, false, nil, nil, 1, nil, nil, teamColor, 3)
							local playerRankTextRect = GetRectByRatio(realplayerRankRect, Vector4(0.3, 0.1, 1, 0.9))

							DrawTextInsideRect(playerRankTextRect, Str, nil, Vector4(1, 1, 1, 1), false, ratioTextBack)

							local backRect = GetRectByRatio(playerInfoRect, Vector4(0.24, 0, 1, 1))
							backRect.w = realplayerRankRect.w

							DrawRect(backRect, teamColor, MyShaderHDecay, {
								Vector = {
									Vector4(0, 0, 0, 1),
									Vector4(0.8)
								}
							})

							local playerNameRectRatio = nil

							if i == 1 or ModeSplit then
								playerNameRectRatio = Vector4(0.025, 0.475, 1, 0.975)
							else
								playerNameRectRatio = Vector4(0.025, 0.025, 1, 0.975)
							end

							local playerNameRect = GetRectByRatio(backRect, playerNameRectRatio)
							local color = teamColor * colorFactor
							color.w = 1

							DrawRect(playerNameRect, color, MyShaderHDecay, {
								Vector = {
									Vector4(0, 0, 0, 1),
									Vector4(0.5)
								}
							})

							local nameColor = Vector4(1, 1, 1, 1)

							DrawTextInsideRect(playerNameRect, string.upper(PlayerInfos[playerID].Name), nil, nameColor, false)

							local kills = PlayerInfos[playerID].Score
							local killsText = nil

							if GameMode == "KING" then
								if kills == 0 then
									killsText = "0 " .. LOCALIZE_SP("MENUSPEC_ZeroPoints")
								elseif kills == 1 then
									killsText = "1 " .. LOCALIZE_SP("MENUSPEC_Onepoint")
								else
									killsText = tostring(kills) .. " " .. LOCALIZE_SP("MENUSPEC_Points")
								end
							elseif kills == 0 then
								killsText = "0 " .. LOCALIZE_SP("MENUSPEC_ZeroKills")
							elseif kills == 1 then
								killsText = "1 " .. LOCALIZE_SP("MENUSPEC_OneKills")
							else
								killsText = tostring(kills) .. " " .. LOCALIZE_SP("MENUSPEC_Kills")
							end

							local death = PlayersStats[playerID].Death
							local deathText = nil

							if death == 0 then
								deathText = "0 " .. LOCALIZE_SP("MENUSPEC_ZeroDeath")
							elseif death == 1 then
								deathText = "1 " .. LOCALIZE_SP("MENUSPEC_OneDeath")
							else
								deathText = tostring(death) .. " " .. LOCALIZE_SP("MENUSPEC_Death")
							end

							local textKillDeath = killsText .. " - " .. deathText
							local ScoreColor = Vector4(0.7, 0.7, 0.7, 1)
							local ScoreBackColor = teamColor * colorFactor * 0.5
							ScoreBackColor.w = 1
							local playerScoreRect = GetRectByRatio(backRect, Vector4(0.025, 0.1, 1, 0.425))

							DrawRect(playerScoreRect, ScoreBackColor, MyShaderHDecay, {
								Vector = {
									Vector4(0, 0, 0, 1),
									Vector4(0.2)
								}
							})

							local height = playerScoreRect.w - playerScoreRect.y

							if PlayerInfos[playerID].IsKing then
								local crownRect = Vector4(playerScoreRect.x + 0.5 * height, playerScoreRect.y, playerScoreRect.x + 1.5 * height, playerScoreRect.w)

								DrawImageInsideRect(crownRect, Crown, false, nil, 0.8)
							end

							local finalScoreRect = Vector4(playerScoreRect.x + 1.5 * height, playerScoreRect.y, playerScoreRect.z, playerScoreRect.w)

							DrawTextInsideRect(finalScoreRect, string.upper(textKillDeath), nil, ScoreColor, false, 0.8)
						else
							local playerInfoRect = GetRectByRatio(M, Vector4(0, 0, 1, 0.15))
							local slotRect = GetRectByRatio(playerInfoRect, Vector4(0.15, 0, 1, 0.8))

							DrawImageInsideRect(slotRect, CasterMode_PlayerSlot_Side, true, nil, nil, 1, nil, nil, teamColor)

							local slotUpRect = GetRectByRatio(playerInfoRect, Vector4(0.15, 0.8, 1, 1))

							DrawImageInsideRect(slotUpRect, CasterMode_PlayerSlot_Side02, true, nil, nil, 1, nil, nil, teamColor)

							if PlayerInfos[playerID].IsKing then
								local crownRect = GetRectByRatio(slotRect, Vector4(0, 0, 0.1, 1))

								DrawImageInsideRect(crownRect, Crown, false, nil, 0.8)
							end

							local nameColor = Vector4(1, 1, 1, 1)
							local nameRect = GetRectByRatio(slotRect, Vector4(0.1, 0, 0.7, 1))

							DrawTextInsideRect(nameRect, string.upper(PlayerInfos[playerID].Name), nil, nameColor, false)

							local playerRankRect = GetRectByRatio(playerInfoRect, Vector4(0, 0, 0.15, 0.8))
							local PlayerRank = TeamsInfos[teamID].TeamRank
							local Str = GetRankToTextShort(PlayerRank)
							local ratioTextBack = nil

							if i == 1 or ModeSplit then
								ratioTextBack = 0.5
							else
								ratioTextBack = 0.8
							end

							local colorFactor = 0.3
							local color = colorFactor * teamColor
							color.w = 1

							DrawTextInsideRect(playerRankRect, Str, color, Vector4(1, 1, 1, 1), false, ratioTextBack)
						end

						if i == 1 and not ModeSplit and InfKills then
							local playerInfoRect = GetRectByRatio(M, Vector4(0.2, 0.2, 0.8, 0.35))

							DrawImageInsideRect(playerInfoRect, InfKills, false, nil, nil, 1)
						end
					end
				end

				if ScaleLowX < 0.99 and i > 1 and not ModeSplit then
					_CScript.S089301670716120038480552023498570398(0, Vector4(0))

					if _EngineFuncs[451]() == PID then
						_CScript.S089301670716120038480552023498570398(0, Vector4(1, 0, 0, 1))
					end

					_FFILocalFuncs[241](PID)
					_CScript.S01181055763692645060762502349857(M, MyShaderbORDER)
				end

				if _EngineFuncs[446](PID) == 1 then
					if i ~= 1 then
						SwapTime = 0
						SpeedTran = 500
						CameraMode[i] = CameraMode[1]
						CameraMode[1] = CameraMode[i]
						Swap[i] = Swap[1]
						Swap[1] = Swap[i]
						CameraFollowTheFirst = false
						NewFirst = nil
					end
				end

				if not ModeSplit then
					__DRW_TextSetScale(0.5, 0.5)
				end
			end
		end
	end

	_FFILocalFuncs[241](0)
	_FFILocalFuncs[195]()
	_CScript.S02071769971596940578820602349857039842514()

	local viewportRect = Vector4(0, 0, viewportSize.x, viewportSize.y)
	local ScoreboardTexture = _EngineFuncs[357](PLAYER_MANAGER, "GetScoreboardTexture")
	LBBox = Vector4(viewportSize.x * ScaleLowX, viewportSize.y - viewportSize.x * (1 - ScaleLowX) * 0.7, viewportSize.x * 1, viewportSize.y)

	if not ModeSplit and ScaleLowX < 1 then
		local sideRect = GetRectByRatio(viewportRect, Vector4(ScaleLowX, 0, 1, ScaleLowY))
		local scoreRect = GetRectByRatio(viewportRect, Vector4(ScaleLowX, 0.75, 1, 1))

		DrawImageInsideRect(scoreRect, FFABack, true)
		DrawRect(sideRect, Vector4(0, 0, 0, 1))
	end

	local logoRectRatio = Vector4(0, 0.85, 0.15, 1)
	local logoAling = 0

	if GameEndInfos then
		if ModeSplit and numberOfPlayers == 3 then
			local sideRect = GetRectByRatio(viewportRect, Vector4(0.5, 0.5, 1, 1))

			DrawImageInsideRect(sideRect, FFABack, true)
		end

		local reasonRect = GetRectByRatio(viewportRect, Vector4(0.25, 0.55, 0.75, 0.65))
		local winnerRect = GetRectByRatio(viewportRect, Vector4(0.25, 0.25, 0.75, 0.5))

		if GameEndInfos.OnGiveUp then
			local text = nil

			if GameEndInfos.OnNoMatch then
				text = LOC("GAME_NoEnemies")
			else
				text = LOC("GAME_NoMoreEnemies")
			end

			DrawTextInsideRect(reasonRect, text, nil, Vector4(1, 1, 1, 1), false)
		elseif GameEndInfos.TimeFinished then
			DrawTextInsideRect(reasonRect, LOC("GAMEFLOW_TIME_OVER"), nil, Vector4(1, 1, 1, 1), false)
		elseif GameEndInfos.ReachedMaxScore then
			DrawTextInsideRect(reasonRect, LOC("GAMEFLOW_MAX_SCORE_REACHED"), nil, Vector4(1, 1, 1, 1), false)
		elseif GameEndInfos.ReachedFinalGun then
			DrawTextInsideRect(reasonRect, LOC("GAMEFLOW_TIME_OVER"), nil, Vector4(1, 1, 1, 1), false)
		end

		if GameEndInfos.WinningteamID then
			local name = GameEndInfos.TeamMedia.TeamName
			local color = TeamsInfos[GameEndInfos.WinningteamID].UIColor:Clone()
			local textColor = "##C" .. tostring(math.floor(10 * color.x)) .. tostring(math.floor(10 * color.y)) .. tostring(math.floor(10 * color.z))

			DrawTextInsideRect(winnerRect, LOC("GAMEFLOW_TEAM_WIN", textColor .. name .. "##CC"), nil, Vector4(1, 1, 1, 1), false)
		else
			DrawTextInsideRect(winnerRect, LOC("GAMEFLOW_TEAM_WIN", name), nil, Vector4(1, 1, 1, 1), false)
		end
	elseif ModeSplit then
		if numberOfPlayers == 2 then
			if DrawInterface and Timer then
				local timeRect = GetRectByRatio(viewportRect, Vector4(0.45, 0.8, 0.55, 1))

				DrawTimerRect(Timer, timeRect)
			end
		elseif numberOfPlayers == 3 then
			logoRectRatio = Vector4(0.85, 0.85, 1, 1)
			logoAling = 1
			local sideRect = GetRectByRatio(viewportRect, Vector4(0.5, 0.5, 1, 1))

			DrawImageInsideRect(sideRect, FFABack, true)

			if DrawInterface then
				if Timer then
					local timeRect = GetRectByRatio(sideRect, Vector4(0.4, 0.7, 0.6, 0.9))

					DrawTimerRect(Timer, timeRect)
				end

				if ScoreboardTexture then
					local scoreRect = GetRectByRatio(sideRect, Vector4(0.2, 0.3, 0.8, 0.7))

					DrawImageInsideRect(scoreRect, ScoreboardTexture, false)
				end

				if InfKills then
					local killRect = GetRectByRatio(sideRect, Vector4(0.2, 0, 0.8, 0.3))

					DrawImageInsideRect(killRect, InfKills, false, nil, nil, 1)
				end
			end
		elseif numberOfPlayers == 4 and DrawInterface then
			logoRectRatio = Vector4(0.85, 0, 1, 0.15)
			logoAling = 3
		end
	end

	local logoRect = GetRectByRatio(viewportRect, logoRectRatio)

	DrawImageInsideRect(logoRect, Logo, false, nil, nil, nil, nil, nil, nil, logoAling)

	if DrawInterface then
		_CScript.S02071769971596940578820602349857039842514()
		__DRW_TextSetScale(1, 1)

		local showFPSCounter = true
		showFPSCounter = _CScript.S00161259982962008807096102349857039842514()

		if showFPSCounter then
			_CScript.S020514617049748632360762023498570398425146()
			__DRW_TextSetScale(0.7, 0.7)
			_FFILocalFuncs[186](Vector4(viewportSize.x + 1, 0, 0, 0), Vector4(0, 0, 0, 1), tostring(math.floor(_CScript.S0915175020539237645347040234985703984251463252() + 0.5)))
			_FFILocalFuncs[186](Vector4(viewportSize.x, 1, 0, 0), Vector4(1, 1, 1, 1), tostring(math.floor(_CScript.S0915175020539237645347040234985703984251463252() + 0.5)), ShaderTextName)
			__DRW_TextSetScale(1, 1)
			_CScript.S02071769971596940578820602349857039842514()
		end
	end

	if ScoreboardTexture then
		local ScoreS = _CScript.S043300792042873622743434023498570(ScoreboardTexture)

		if not IamInTheRewards and not ForceFullScoreboard then
			local viewportSize = _CScript.S01100492263521379739287002349857039842()
			local widthSize = viewportSize.x * (1 - GLOBALSCALE_X)
			ScoreS = Vector2(widthSize, ScoreS.y * widthSize / ScoreS.x)
		else
			ScoreS = ScoreS * GLOBALSCALE_X
		end

		if IamInTheRewards or ForceFullScoreboard then
			_FFILocalFuncs[200](true, true)
			__DRW_TextSetScale(1, 1)
			_CScript.S0891183274272391766701500234985703984(0, Logo)
			_CScript.S020514617049748632360762023498570398425146()

			local TexQ = Vector4(0, 0, viewportSize.x, viewportSize.y)
			TexQ = _FFILocalFuncs[204](TexQ) * 0.25 + TexQ * 0.75
			TexQ.y = TexQ.y + viewportSize.y * 0.125
			TexQ.w = TexQ.w + viewportSize.y * 0.125

			_CScript.S01181055763692645060762502349857(TexQ, MyShaderCopyPowHalf)
			_CScript.S02071769971596940578820602349857039842514()

			ScoreS = ScoreS * 0.5
		end

		if DrawInterface then
			if not ModeSplit then
				if ScaleLowX < 1 then
					local scoreRect = GetRectByRatio(viewportRect, Vector4(ScaleLowX, 0.75, 1, 1))

					DrawImageInsideRect(scoreRect, ScoreboardTexture, true, nil, 0.9, 1, true, nil, nil)
				end
			elseif ScoreBoardDisplayRatio > 0 or IamInTheRewards or ForceFullScoreboard then
				local scoreboardRect = Vector4(viewportSize.x * 0.5 - ScoreS.x, viewportSize.y * 0.5 - ScoreS.y, viewportSize.x * 0.5 + ScoreS.x, viewportSize.y * 0.5 + ScoreS.y)
				local ratio = ScoreBoardDisplayRatio

				if IamInTheRewards or ForceFullScoreboard then
					ratio = 1
				else
					scoreboardRect = GetRectByRatio(scoreboardRect, Vector4(0.25, 0.25, 0.75, 0.75))
				end

				_CScript.S020514617049748632360762023498570398425146()
				_CScript.S0891183274272391766701500234985703984(0, ScoreboardTexture)
				_CScript.S089301670716120038480552023498570398(0, Vector4(ratio))
				_CScript.S01181055763692645060762502349857(scoreboardRect, MyShaderCopyAlpha)
				_CScript.S02071769971596940578820602349857039842514()
			end
		end
	end

	if not GListOfPlayers or not GListOfPlayers[0] and not GListOfPlayers[1] and not GListOfPlayers[2] and not GListOfPlayers[3] then
		_FFILocalFuncs[200](true, true)
		__DRW_TextSetScale(1, 1)
		_CScript.S0891183274272391766701500234985703984(0, Logo)
		_CScript.S020514617049748632360762023498570398425146()

		local TexQ = Vector4(0, 0, viewportSize.x, viewportSize.y)
		TexQ = _FFILocalFuncs[204](TexQ) * 0.25 + TexQ * 0.75
		TexQ.y = TexQ.y + viewportSize.y * 0.125
		TexQ.w = TexQ.w + viewportSize.y * 0.125

		_CScript.S01181055763692645060762502349857(TexQ, MyShaderCopyPow)

		local CosS = math.cos(_CScript.S09231836102136961342571202349857039() * 0.004) * 0.35 + 0.65

		_FFILocalFuncs[188](Vector4(viewportSize.x, viewportSize.y * 0.75, 0, 0) * 0.5, Vector4(1, 1, 1, 1) * CosS, "Caster mode\nWaiting for players", ShaderTextName)
		__DRW_TextSetFont(TITLEFONT)
	end

	if VideoTitle then
		local videoPos = _CScript.S0432002568582527070657160234985703984(VideoTitle)
		local Duration = _CScript.S0430114641657120388363460234985703984(VideoTitle)

		if videoPos > Duration - 50 then
			_CScript.S0440059822092758519006350234985(VideoTitle)
		end

		_FFILocalFuncs[195]()
		_FFILocalFuncs[176]()
		_CScript.S020514617049748632360762023498570398425146()
		_CScript.S02071769971596940578820602349857039842514()
		_CScript.S0891183274272391766701500234985703984(0, VideoTitle)
		_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, (_CScript.S09231836102136961342571202349857039() - VideoTitle_Timer) / 250))
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, viewportSize.x, viewportSize.y), MyShaderCopyPow_Alpha)
		_CScript.S02071769971596940578820602349857039842514()
	end

	if HelpDisplayRatio > 0 then
		local helpRect = GetRectByRatio(viewportRect, Vector4(0.1, 0.1, 0.9, 0.9))
		local alpha = _CScript.S026414473385570074520150023498(0, 0.9, HelpDisplayRatio^3)

		DrawRect(helpRect, Vector4(0, 0, 0, alpha))

		local text = LOC("MODECAST_Help")
		local titleRect = GetRectByRatio(helpRect, Vector4(0.4, 0.8, 0.6, 0.9))
		local textColor = Vector4(1, 1, 1, alpha)

		DrawTextInsideRect(titleRect, text, nil, textColor, false)

		local pagesRect = GetRectByRatio(helpRect, Vector4(0, 0, 1, 0.8))
		local numberOfPage = #HelpTexts

		for pageID, page in ipairs(HelpTexts) do
			local pageRect = GetRectByRatio(pagesRect, Vector4((pageID - 1) / numberOfPage, 0, pageID / numberOfPage, 1))
			local innerPageRect = GetRectByRatio(pageRect, Vector4(0.05, 0.05, 0.95, 0.95))
			local numberOfLine = #page

			for textID, text in ipairs(page) do
				local lineRect = GetRectByRatio(innerPageRect, Vector4(0, 1 - textID / numberOfLine, 1, 1 - (textID - 1) / numberOfLine))

				DrawTextInsideRect(lineRect, LOC(text), nil, textColor, false)
			end
		end
	end

	local LauchEffectTransotion = false

	if not ModeSplit then
		if _CScript.S034708515391092310624239023498570398425146(32) then
			CameraMode[1] = CameraMode[1] + 1

			if CameraMode[1] == 4 then
				CameraMode[1] = CameraMode[1] + 1
			end

			if CameraMode[1] == 5 then
				CameraMode[1] = 1
			end

			LauchEffectTransotion = true
		end

		if _CScript.S034708515391092310624239023498570398425146(101) or _CScript.S034708515391092310624239023498570398425146(53) then
			if CameraMode[1] ~= 4 then
				if not FixedCamera or _CScript.S03480507761163385607547702349857039842(16) then
					FixedCamera = ViewportsSRC[1].Camera:Clone()
				end

				PreviousCameraMode[1] = CameraMode[1]
				CameraMode[1] = 4
			else
				CameraMode[1] = PreviousCameraMode[1]
			end

			LauchEffectTransotion = true
		elseif _CScript.S034708515391092310624239023498570398425146(102) or _CScript.S034708515391092310624239023498570398425146(54) then
			CameraMode[1] = 3
			LauchEffectTransotion = true
		elseif _CScript.S034708515391092310624239023498570398425146(103) or _CScript.S034708515391092310624239023498570398425146(55) then
			CameraMode[1] = 2
			LauchEffectTransotion = true
		elseif _CScript.S034708515391092310624239023498570398425146(104) or _CScript.S034708515391092310624239023498570398425146(56) then
			CameraMode[1] = 1
			LauchEffectTransotion = true
		end
	end

	if LauchEffectTransotion then
		if CameraMode[1] ~= 4 then
			CameraMode[4] = CameraMode[1]
			CameraMode[3] = CameraMode[1]
			CameraMode[2] = CameraMode[1]
		end

		SwapTime = 0
		SpeedTran = 350
	end

	if CameraMode[1] == 2 and Fullscreen and not ModeSplit then
		_EngineFuncs[349](FixedCameraZOOM)
		_EngineFuncs[358](_CScript.S0376022972781146433040980234985703984251463(), "DOF_BLUR", 0)
	elseif CameraMode[1] == 4 and Fullscreen and not ModeSplit then
		_EngineFuncs[358](_CScript.S0376022972781146433040980234985703984251463(), "DOF_BLUR", 1)
	else
		_EngineFuncs[358](_CScript.S0376022972781146433040980234985703984251463(), "DOF_BLUR", 0)
	end

	if _CScript.S034708515391092310624239023498570398425146(107) then
		ShoulderCam = ShoulderCam / 1.1
	end

	if _CScript.S034708515391092310624239023498570398425146(109) then
		ShoulderCam = ShoulderCam * 1.1
	end

	local NewChngeRequest = -1
	local currentFollowedPlayer = PlayerIDBySwapIndex[Swap[1]]
	local currentFollowedTeam = nil

	if currentFollowedPlayer and PlayerInfos[currentFollowedPlayer] then
		currentFollowedTeam = PlayerInfos[currentFollowedPlayer].TeamID
	end

	if not ModeSplit then
		if (_CScript.S034708515391092310624239023498570398425146(97) or _CScript.S034708515391092310624239023498570398425146(49)) and PlayerIDBySwapIndex[0] then
			NewChngeRequest = 0
			CameraFollowTheFirst = false
			NewFirst = nil
			CameraMode[1] = PreviousCameraMode[1]
		elseif (_CScript.S034708515391092310624239023498570398425146(98) or _CScript.S034708515391092310624239023498570398425146(50)) and PlayerIDBySwapIndex[1] then
			NewChngeRequest = 1
			CameraFollowTheFirst = false
			NewFirst = nil
			CameraMode[1] = PreviousCameraMode[1]
		elseif (_CScript.S034708515391092310624239023498570398425146(99) or _CScript.S034708515391092310624239023498570398425146(51)) and PlayerIDBySwapIndex[2] then
			NewChngeRequest = 2
			CameraFollowTheFirst = false
			NewFirst = nil
			CameraMode[1] = PreviousCameraMode[1]
		elseif (_CScript.S034708515391092310624239023498570398425146(100) or _CScript.S034708515391092310624239023498570398425146(52)) and PlayerIDBySwapIndex[3] then
			NewChngeRequest = 3
			CameraFollowTheFirst = false
			NewFirst = nil
			CameraMode[1] = PreviousCameraMode[1]
		elseif _CScript.S034708515391092310624239023498570398425146(84) then
			if currentFollowedPlayer and currentFollowedTeam then
				local candidateTeam = nil
				local hasPassCurrentTeam = false

				for teamID, _ in pairs(TeamsInfos) do
					if teamID ~= currentFollowedTeam then
						if not candidateTeam or hasPassCurrentTeam then
							candidateTeam = teamID

							if hasPassCurrentTeam then
								break
							end
						end
					else
						hasPassCurrentTeam = true
					end
				end

				if candidateTeam then
					local playerToFollow = nil

					for playerID, _ in pairs(Teams[candidateTeam]) do
						playerToFollow = playerID

						break
					end

					if playerToFollow then
						NewChngeRequest = SwapIndexByPlayerID[playerToFollow]
						CameraFollowTheFirst = false
					end
				end
			end
		elseif _CScript.S034708515391092310624239023498570398425146(89) then
			if currentFollowedPlayer and currentFollowedTeam then
				local candidatePlayer = nil
				local hasPassPlayer = false

				for playerID, _ in pairs(Teams[currentFollowedTeam]) do
					candidatePlayer = candidatePlayer or playerID

					if currentFollowedPlayer ~= playerID then
						if hasPassPlayer then
							candidatePlayer = playerID

							break
						end
					else
						hasPassPlayer = true
					end
				end

				if candidatePlayer then
					NewChngeRequest = SwapIndexByPlayerID[candidatePlayer]
					CameraFollowTheFirst = false
					NewFirst = nil
				end
			end
		elseif _CScript.S034708515391092310624239023498570398425146(48) or _CScript.S034708515391092310624239023498570398425146(96) or _CScript.S034708515391092310624239023498570398425146(65) then
			CameraFollowTheFirst = true
		end
	end

	if not ModeSplit and _CScript.S034708515391092310624239023498570398425146(70) then
		Fullscreen = not Fullscreen
	end

	if _CScript.S034708515391092310624239023498570398425146(73) then
		DrawInterface = not DrawInterface
	end

	if ModeSplit and numberOfPlayers <= 1 then
		ModeSplit = false
	end

	if _CScript.S034708515391092310624239023498570398425146(72) then
		ForceFullScoreboard = not ForceFullScoreboard
	end

	_EngineFuncs[358](_CScript.S0376022972781146433040980234985703984251463(), "COMPUTE_SPRITE_FARM", DrawInterface)

	if _CScript.S034708515391092310624239023498570398425146(77) then
		VOIP_Mute = not VOIP_Mute

		if not VOIP_Mute then
			_CScript.S090313424021853155727062023498570398425146("RTPC_MenuOption_VoiceChatVolume", 100)
		else
			_CScript.S090313424021853155727062023498570398425146("RTPC_MenuOption_VoiceChatVolume", 0)
		end
	end

	if _CScript.S034708515391092310624239023498570398425146(9) then
		ScoreBoardWantedDisplayRatio = ScoreBoardWantedDisplayRatio == 0 and 1 or 0
	end

	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	ScoreBoardDisplayRatio = _CScript.S026414473385570074520150023498(ScoreBoardWantedDisplayRatio, ScoreBoardDisplayRatio, 0.85^dtfactor)
	HelpWantedDisplayRatio = _CScript.S03480507761163385607547702349857039842(17) and 1 or 0
	HelpDisplayRatio = _CScript.S026414473385570074520150023498(HelpWantedDisplayRatio, HelpDisplayRatio, 0.65^dtfactor)

	if TriggerSort then
		TriggerSort = TriggerSort - 1
	end

	if NewFirst then
		if TriggerSort == 0 then
			_EngineFuncs[349]("test swap ", NewFirst)

			Swap[NewFirst] = Swap[1]
			Swap[1] = Swap[NewFirst]
			SwapTime = 0
			SpeedTran = 600
			NewFirst = nil
		end
	elseif NewChngeRequest ~= -1 and Swap[1] ~= NewChngeRequest then
		for i = 1, 4 do
			if Swap[i] == NewChngeRequest then
				Swap[i] = Swap[1]
				Swap[1] = Swap[i]
				SwapTime = 0
				SpeedTran = 600
			end
		end
	end

	_EngineFuncs[353](WORLDAI, 29, CurrentPlayerPlayerID)
	_EngineFuncs[359](MAN_DETECTION, "SetCastMode", true, CurrentPlayerLUA)
	__DRW_TextSetFont(TITLEFONT)
	__DRW_TextSetScale(1, 1)
	_FFILocalFuncs[241](0)
end

function OnMapIsLoaded()
	GameEndInfos = nil
end

function OnGameEnded(gameEndInfos, gameMode, isInSuddenDeath)
	GameEndInfos = gameEndInfos
	BestTeamScore = nil
	TriggerSort = nil
	NewFirst = nil
end

function OnPlayerRegistered(playerID)
	for _, playerIdWatched in pairs(PlayerIDBySwapIndex) do
		if playerIdWatched == playerID then
			return
		end
	end

	local slotID = table.remove(SwapAvaliableSlots, 1)

	if slotID then
		local firstFreeSwap, slotIDSwap = nil

		for i = 1, #Swap do
			if not firstFreeSwap and not PlayerIDBySwapIndex[Swap[i]] then
				firstFreeSwap = i
			end

			if Swap[i] == slotID then
				slotIDSwap = i
			end
		end

		if firstFreeSwap ~= slotIDSwap then
			Swap[slotIDSwap] = Swap[firstFreeSwap]
			Swap[firstFreeSwap] = Swap[slotIDSwap]
		end

		PlayerIDBySwapIndex[slotID] = playerID
		SwapIndexByPlayerID[playerID] = slotID
		LifeIndice[playerID] = 1
		PlayerScoreForCamera[playerID] = 0
		PreviousPlayerScoreForCamera[playerID] = 0
		PlayerRankDisplayScale[playerID] = 1
	end
end

function OnPlayerUnregistered(playerID)
	local swapID = nil

	for watchedSwapID, watchedPlayerID in pairs(PlayerIDBySwapIndex) do
		if playerID == watchedPlayerID then
			swapID = watchedSwapID

			break
		end
	end

	if swapID then
		PlayerIDBySwapIndex[swapID] = nil
		SwapIndexByPlayerID[playerID] = nil

		table.insert(SwapAvaliableSlots, swapID)
		table.sort(SwapAvaliableSlots, IsLower)

		LifeIndice[playerID] = nil
		PlayerScoreForCamera[playerID] = nil
		PreviousPlayerScoreForCamera[playerID] = nil
		PlayerRankDisplayScale[playerID] = nil
		local newSwap = {}
		local hasSeenSwapID = false

		for i = 1, #Swap do
			if i == #Swap then
				newSwap[i] = swapID
			else
				if Swap[i] == swapID then
					hasSeenSwapID = true
				end

				if hasSeenSwapID then
					local index = i % #Swap + 1
					newSwap[i] = Swap[index]
				else
					newSwap[i] = Swap[i]
				end
			end
		end

		Swap = newSwap
	end
end

function OnPlayerDied(playerID, deathInfo)
	if CameraFollowTheFirst and Swap[1] == SwapIndexByPlayerID[playerID] and deathInfo.Shooter then
		for key, id in pairs(Swap) do
			if SwapIndexByPlayerID[deathInfo.Shooter] == id then
				NewFirst = key

				break
			end
		end

		TriggerSort = 5
	end
end

function OnTeamStatChanged(eventTeamstatsChangedID, teamID, newTeamStats, oldTeamStats)
	if false and (BestTeamScore == nil or BestTeamScore < newTeamStats.Score) then
		BestTeamScore = newTeamStats.Score
		local maxDelta = 0
		local maxDeltaPlayer = nil

		if newTeamStats.PlayerScore then
			for playerID, score in pairs(newTeamStats.PlayerScore) do
				if not maxDeltaPlayer or not oldTeamStats.PlayerScore[playerID] or oldTeamStats.PlayerScore[playerID] < score then
					local delta = score - (oldTeamStats.PlayerScore[playerID] or 0)

					if maxDelta < delta then
						maxDelta = delta
						maxDeltaPlayer = playerID
					end
				end
			end

			if maxDeltaPlayer then
				for key, id in pairs(Swap) do
					if SwapIndexByPlayerID[maxDeltaPlayer] == id then
						NewFirst = key

						break
					end
				end

				TriggerSort = 5
			end
		end
	end
end

function OnGamemodeInitialized(gameMode, currentGameInfos)
	GameMode = gameMode
end

function IsLower(a, b)
	return a <= b
end

MODECAST_Init()
