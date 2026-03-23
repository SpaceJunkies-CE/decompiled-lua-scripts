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

dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_EASING.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")
dofile(".\\LUA\\AI\\LIB_COOLDOWN.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

local MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
local MAN_ARC = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_ARCS.LUA")
local MAN_HUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
local WALL_TEMPLATE_PATH = "Breakables/BRK_Wall"
local WALL_TEMPLATE = _EngineFuncs[388]("./DATA/TEMPLATES/" .. WALL_TEMPLATE_PATH .. ".tpl")
local TabletToWallDist = 300
local GhostShader = _EngineFuncs[292]([[
	float4 R = 0;
	float3 COLOR = FBX_vector0.rgb;// float3(0, 0.5, 1);
	float DIST_FADE = 100;
	float dist = length(cameraTLeft.xyz - WorldPos.xyz);
	float distFactor = saturate(dist/DIST_FADE);
	float4 prender = FETCH_B(tx2, TexCoord);
	R.rgb = prender.w * COLOR * 0.1;
	R.rgb *= distFactor;
	R.a = 0;
	RETURN(R);
]])
local ReadyFeedbackTimer = -1
local READY_FEEDBACK_TIME = 500
local WallAvailableCount = 0
local BuiltWallSceneIDs = {}
local BuiltWallSceneIdToLUA = {}

function AddWall(Matrix)
	WallAvailableCount = WallAvailableCount - 1
	local wallSceneID = InstanciateTemplateNet(this.World, WallTemplateID, Matrix)

	COOLDOWN_Start(this.CooldownDuration)
	table.insert(BuiltWallSceneIDs, wallSceneID)
	_EngineFuncs[356](this.World, "WORLD_AI_OnDestroy", wallSceneID, "OnWallDestroyed")

	if WallAvailableCount < 0 then
		local deletedWallSceneID = BuiltWallSceneIDs[1]

		table.remove(BuiltWallSceneIDs, 1)
		_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", deletedWallSceneID)
	end
end

function OnWallDestroyed(SceneID)
	WallAvailableCount = WallAvailableCount + 1

	for i, sceneID in pairs(BuiltWallSceneIDs) do
		if sceneID == SceneID then
			table.remove(BuiltWallSceneIDs, i)
		end
	end
end

function PreloadAI(object)
	this = object

	PreloadWeaponLib()

	GhostModel = MEDIA_Preload(WALL_TEMPLATE.FBX .. "[" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")
	WallTemplateID = PreloadTemplate(this, WALL_TEMPLATE_PATH, {
		Objects = {
			{
				Life = EquipmentProperties.WallLife
			}
		}
	}, OnLureSpawned)

	return MediasToPreload
end

function InitAI(object)
	this = object

	LIB_Init()
	COOLDOWN_AddCallback(OnCooldownChange)

	local objectsToKeep = {}
	local c = _CScript.S08081604352425379654006602349857039842514(GhostModel) - 1

	for i = 1, c do
		_FFILocalFuncs[105](GhostModel, i, 2)
		_CScript.S08620667089072943714790102349857039842514632527(GhostModel, i, GhostShader, Shader_Transp)

		local objectName = _EngineFuncs[271](GhostModel, i)

		if not string.find(objectName, "_COL") and not string.find(objectName, "_MAIN") and not string.find(objectName, "_STAY") then
			table.insert(objectsToKeep, i)
		end
	end

	_FFILocalFuncs[212](GhostModel, objectsToKeep)
	_CScript.S0863045077501208287361270234985703984251(GhostModel, 0, Vector4(0, 0.5, 1, 1))
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")

	WallAvailableCount = this.AllowedWallsCountMax
	WantToBuildWall = false
end

function UpdateAI()
	LIB_Update()

	if IsGrabbed and CurrentHandMatrix then
		WantToBuildWall = INPUT_IsButtonJustPressed(CurrentHand, 8)
		local isReady = IsReady()
		local readyFeedbackScale = 1

		if ReadyFeedbackTimer >= 0 then
			ReadyFeedbackTimer = ReadyFeedbackTimer - _CScript.S0920048163272665575829650234985703984()
			readyFeedbackScale = 1 + 0.35 * math.pow(math.min(math.max(0, ReadyFeedbackTimer / READY_FEEDBACK_TIME), 1), 3)
		end

		GhostMatrix = CurrentHandMatrix:Clone()
		GhostMatrix.T = GhostMatrix.T + GhostMatrix.I * TabletToWallDist
		GhostMatrix = GhostMatrix * readyFeedbackScale

		if WantToBuildWall or _CScript.S09170199977691478543139802349857039842() % 2 == 0 then
			local query = _FFILocalFuncs[40](GhostMatrix, Vector4(40, 125, 125, 1))
			local results = _EngineFuncs[182]()
			LastBuildableResult = results[query] == nil and true or false
		end

		local feedbackColor = isReady and Vector4(0, 0.5, 1, 1) or Vector4(1, 0.2, 0, 0)

		_CScript.S0863045077501208287361270234985703984251(GhostModel, 0, feedbackColor)
		_EngineFuncs[286](GhostModel, GhostMatrix)
		AddFBXToScene(GhostModel)

		if _CScript.S06640856874094908125333102349857039842(this.NetID) and WantToBuildWall and isReady then
			AddWall(GhostMatrix)
		end
	end
end

function IsReady()
	return not DISABLINGWP_IsDisabled() and not COOLDOWN_IsInCooldown() and LastBuildableResult
end

function UpdatePostMotion()
	LIB_UpdatePostMotion()

	CurrentHandMatrix = _FFILocalFuncs[78](this.MotionID)
	CurrentHandMatrix = _FFILocalFuncs[153](CurrentHandMatrix, "K", math.pi * 0.5)
end

function OnCooldownChange(isInCooldown, isCooldownPaused, totalTime, elapsedTime, wasInCooldown, wasCooldownPaused)
	if isInCooldown ~= wasInCooldown then
		if isInCooldown then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Loading")
		else
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Lure_Loading")
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Loading_End")
		end
	end

	if not isInCooldown then
		ReadyFeedbackTimer = READY_FEEDBACK_TIME
	end
end

function SetOwnerLua(ownerLua)
	if OwnerLua ~= ownerLua then
		OwnerLua = ownerLua

		if ownerLua then
			OwnerNetID = LUA_GetNetID(ownerLua)
			OwnerPeerID = _CScript.S064917547925152843603234023498570398425(OwnerNetID)
		else
			OwnerNetID = nil
			OwnerPeerID = nil
		end
	end
end

function SetIsGrabbed(isGrabbed)
	if IsGrabbed ~= isGrabbed then
		IsGrabbed = isGrabbed

		if isGrabbed then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Grab")
		else
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Release")
		end
	end
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandJustGrab(hand, playerLua)
	SetOwnerLua(playerLua)
	SetIsGrabbed(true)
end

function OnHandGrabbed(hand, _, _, playerLua, tryingtograb, trigpos, inputParams)
	NET_SetMasterPrio(10)

	PlayerLUA = playerLua
	local ownerProxy = _EngineFuncs[352](playerLua, 0)
	CurrentHand = hand
	WantToBuildWall = INPUT_IsButtonJustPressed(CurrentHand, 8, inputParams)
end

function OnHandUngrab(hand, constraint, motionHand)
	SetIsGrabbed(false)

	WantToBuildWall = false
end
