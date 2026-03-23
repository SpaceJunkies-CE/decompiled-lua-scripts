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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")

local CAMERA, GRAPHIC_LISTS, POST_EFFECT, FADE_MANAGER = nil
MAN_SPAWN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SPAWN.LUA")
local BaseObjectIDX, SmallPartObjectIDX, BigPartObjectIDX, SmallPartMatrix, BigPartMatrix, DistortionFieldScene, DistortionFieldObject, DistortionFieldInitMat, WallMatrix, FXSoundID, FXScanSoundID = nil

function PreloadAI()
	DistortionFieldScene = MEDIA_Preload(string.format("./DATA/Assets/Props/PRO_Teleport/GateDistortionField.FBX[%s]UNIC", _CScript.S03770792633994897650922102349857039842514()))
	CAMERA = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")
	GRAPHIC_LISTS = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
	POST_EFFECT = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\POST_EFFECT.LUA")
	FADE_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_FADE.LUA")
	MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")

	return MediasToPreload
end

function GetOverrideColor()
	return this.OverrideColorHSLA
end

function SetOverrideColor(Color)
	this.OverrideColorHSLA = Color
	this.OverrideColor = _FFILocalFuncs[116](Color)
end

function SaveGizmos()
	local saveParam = {
		OverrideColor = this.OverrideColor
	}

	return saveParam
end

function InitAI(object)
	this = object

	AddPropertyColor("OverrideColor", "GetOverrideColor", "SetOverrideColor")
	_EngineFuncs[377](100, "UpdateAI")

	BaseObjectIDX = _EngineFuncs[272](this.SceneMediaIndex, "Teleport_Socle")
	SmallPartObjectIDX = _EngineFuncs[272](this.SceneMediaIndex, "Teleport_PetiteRoue")
	BigPartObjectIDX = _EngineFuncs[272](this.SceneMediaIndex, "Teleport_GrandeRoue")
	WallObjectIDX = _EngineFuncs[272](this.SceneMediaIndex, "Teleport_Wall")
	this.Matrix = _EngineFuncs[285](this.SceneMediaIndex, BigPartObjectIDX):Clone()
	SmallPartMatrix = _EngineFuncs[285](this.SceneMediaIndex, SmallPartObjectIDX)
	BigPartMatrix = _EngineFuncs[285](this.SceneMediaIndex, BigPartObjectIDX)
	FXObjectIDX = _EngineFuncs[272](this.SceneMediaIndex, "FX")

	AddOutput("Triggered")

	if this.Matrix.J.z < 0.99 then
		_EngineFuncs[351]("[LD]Respawnator " .. this.NetName .. " not well oriented.")

		this.Matrix = _FFILocalFuncs[150](this.Matrix)
		this.Matrix = _FFILocalFuncs[122](this.Matrix, this.Matrix.J, Vector4(0, 0, 1, 1))
	end

	this.FXMatrix = _EngineFuncs[285](this.SceneMediaIndex, FXObjectIDX)
	local tr = _FFILocalFuncs[151](this.FXOffsetAxis * this.Matrix.K)
	DistortionFieldObject = _EngineFuncs[272](DistortionFieldScene, "Teleport_Wall")

	_CScript.S079415460045239319249421023498570398425146(DistortionFieldScene, true)

	WallMatrix = this.Matrix:Clone()
	local WallMatrix2 = WallMatrix:Clone()
	WallMatrix = WallMatrix * tr
	tr = _FFILocalFuncs[151](this.FXOffsetWall * this.Matrix.K)
	WallMatrix2 = WallMatrix2 * tr
	local wallmat = this.FXMatrix:Clone()
	wallmat.T = wallmat.T - wallmat.K * 3

	_CScript.S08550122798525662615856702349857039842514(DistortionFieldScene, DistortionFieldObject, wallmat)

	DistortionFieldInitMat = _EngineFuncs[285](DistortionFieldScene, DistortionFieldObject):Clone()

	InitDistortionField()

	IsSpectator = _EngineFuncs[357](MAN_NET, "IsSpectator")
	RealLocalPlayerID = PID_GetRealLocalPlayerID()
	LastFront = {}

	OnLuaEnd(function ()
		_EngineFuncs[356](FADE_MANAGER, "StopFade", "Respawnator")

		if IsRunningFX then
			StopGateFX()
		end
	end)
	_EngineFuncs[377](202, "OnPlayerSpawned")
end

function OnPlayerSpawned()
	InitGateFX(this.FXMatrix.T + this.FXMatrix.K * 10, this.FXMatrix.K)
end

local NormPlayer2GateTP, Player2GateTP = nil
local FreezeFX = false

function UpdateAI()
	UpdateGateFX()
	SetBotInfoNav(_CScript.S03770792633994897650922102349857039842514(), this.Matrix.T + this.Matrix.K * -1500, 8, "RESPAWNATOR", 0)

	local allMat = PID_GetMasterPlayersMatrix()

	for pid, mat in pairs(allMat) do
		local playerMat, dir, norm = nil

		if RealLocalPlayerID == pid then
			playerMat = _EngineFuncs[352](this.World, 33)
			dir = playerMat.T - (this.Matrix.T - this.FXLength * this.Matrix.K)
			norm = dir:Norm()
			Player2GateTP = dir
			NormPlayer2GateTP = norm
		else
			playerMat = mat
			dir = playerMat.T - (this.Matrix.T - this.FXLength * this.Matrix.K)
			norm = dir:Norm()
		end

		if playerMat then
			if norm < 420 then
				local front = this.Matrix.K * dir > 0

				if LastFront[pid] and not front then
					if this.UseTeleport then
						_EngineFuncs[356](MAN_SPAWN, "GetSpawnMatrixByHost", "OnSpawnMatrixReturn", pid, nil, true, false)
					else
						_EngineFuncs[356](FADE_MANAGER, "SetFadeToBlack", 1, "Respawnator")
					end

					CallOutput("Triggered")
				end

				LastFront[pid] = front
			else
				LastFront[pid] = false
			end
		else
			LastFront[pid] = false
		end
	end
end

function OnSpawnMatrixReturn(mat, pid)
	local playerLua, playerMatLocal = nil

	if RealLocalPlayerID == pid then
		playerLua = _EngineFuncs[352](this.World, 44)

		_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_RESET", {
			DurationFactor = 0.4
		})

		local playerMat = _EngineFuncs[352](this.World, 4)
		playerMatLocal = playerMat * _FFILocalFuncs[159](this.Matrix)
		playerMatLocal.T = Vector4(0, 0, 0, 1)

		TRACK_SendTag("lockeroom.pass", {
			autoKick = 0
		})
		_EngineFuncs[356](playerLua, "LaunchApparitionVisual")
		_EngineFuncs[356](playerLua, "ReloadBooster", true)
	else
		playerLua = PID_GetLua(pid)
		playerMatLocal = Matrix()
	end

	_EngineFuncs[356](playerLua, "teleportPlayer", playerMatLocal * mat)
end

local ShaderDistortionField = _EngineFuncs[292]([[
#define RADIUS 250
#define POWER 2.5
	// samples
	float2 ttc = TexCoord * 4;
	float4 albedo = FETCH_B(tx0, ttc);
	float4 normal = FETCH_B(tx1, ttc);
	float4 mask = FETCH_B(tx2, ttc).r;

	// params
	//float time = vector0.x;
	//float freq = albedo.r;
	//float waveFactor = 0.5 * abs((1 + cos(2 * 3.14159 * freq * 0.5 * time)) * 0.5);

	// distortion
	float2 txd = TargetCoord + normal.rg * 10;
	float4 copyDist = LOAD(tx6, txd);
	float4 copy = LOAD(tx6, TargetCoord);

	// lighting
	float4 lighting = albedo * (0.1 + mask) * FBX_vector0;//float4(0.1,.5,1,1);

	// runes
	/*float2 pos1 = FBX_vector0.xy;
	float L1 = saturate(1 - length(pos1 - TexCoord));
	float P1 = pow(L1, RADIUS);*/
	float2 pos2 = FBX_vector1.xy;
	float L2 = saturate(1 - length(pos2 - TexCoord));
	float P2 = pow(L2, RADIUS);
	float2 pos3 = FBX_vector2.xy;
	float L3 = saturate(1 - length(pos3 - TexCoord));
	float P3 = pow(L3, RADIUS);
	float2 pos4 = FBX_vector3.xy;
	float L4 = saturate(1 - length(pos4 - TexCoord));
	float P4 = pow(L4, RADIUS);
	/*float2 pos5 = FBX_vector0.zw;
	float L5 = saturate(1 - length(pos5 - TexCoord));
	float P5 = pow(L5, RADIUS);*/
	float2 pos6 = FBX_vector1.zw;
	float L6 = saturate(1 - length(pos6 - TexCoord));
	float P6 = pow(L6, RADIUS);
	float2 pos7 = FBX_vector2.zw;
	float L7 = saturate(1 - length(pos7 - TexCoord));
	float P7 = pow(L7, RADIUS);
	float2 pos8 = FBX_vector3.zw;
	float L8 = saturate(1 - length(pos8 - TexCoord));
	float P8 = pow(L8, RADIUS);
	float4 runeColor = albedo * mask * POWER * float4(1, 0.5, 0.8, 1) * (/*P1 +*/ P2 + P3 + P4 + /*P5 +*/ P6 + P7 + P8);

	// result
	float blend = smoothstep(0, 1, saturate(FBX_vector0.w));
	float4 result = blend * copyDist * (albedo * 0.1 + 0.5) + 0.05 * lighting + 0.0 * mask + runeColor;
	result = blend * result + (1-blend) * copy;
	result.a = 1;

	// debug
	//result.rgb = P;
	//result.a = 0.5;

	RETURN(result);
]])
local DistortionElements = nil

math.randomseed(_CScript.S09231836102136961342571202349857039())

function GetReverseDirDistortion(Dir)
	local result = 0

	if Dir == 1 then
		result = 2
	elseif Dir == 2 then
		result = 1
	elseif Dir == 3 then
		result = 4
	else
		result = 3
	end

	return result
end

function ReinitDistortionElemt()
	local x = math.random(5, 14) * Vector2(0.0625, 0.0625).x
	local y = math.random(0, 1) * 0.5 + 0.25
	local dir = 0
	dir = y == 0 and 4 or 3
	Elmt = {
		TotalDist = 0,
		Dist = 0.125,
		Pos = Vector2(x, y),
		Dir = dir,
		InitForbiddenDir = GetReverseDirDistortion(dir),
		Speed = math.max(5e-05, math.pow(math.random() * 0.0001, 0.955))
	}

	return Elmt
end

function InitDistortionField()
	DistortionElements = {}

	for i = 1, 6 do
		local entry = ReinitDistortionElemt()

		table.insert(DistortionElements, entry)
	end
end

function UpdateDistortionField()
	local p = 0
	local vectorShader = Vector4()

	for k = 1, 6 do
		local elmt = DistortionElements[k]
		local disp = elmt.Speed * _CScript.S0920048163272665575829650234985703984()
		local dispVector = Vector2()

		if elmt.Dir == 1 then
			dispVector.x = disp
		elseif elmt.Dir == 2 then
			dispVector.x = -disp
		elseif elmt.Dir == 3 then
			dispVector.y = -disp
		else
			dispVector.y = disp
		end

		elmt.Pos = elmt.Pos + dispVector
		elmt.Dist = elmt.Dist - disp
		elmt.TotalDist = elmt.TotalDist + disp

		if elmt.TotalDist > 1 or elmt.Pos.x < 0.25 or elmt.Pos.y < 0.25 or elmt.Pos.x > 0.75 or elmt.Pos.y > 0.75 then
			DistortionElements[k] = ReinitDistortionElemt()
		elseif elmt.Dist < 0 then
			elmt.Dist = 0.125
			local forbiddenDir = GetReverseDirDistortion(elmt.Dir)
			local first = true

			while forbiddenDir == elmt.Dir or elmt.InitForbiddenDir == elmt.Dir or first do
				elmt.Dir = math.random(1, 4)
				first = false
			end
		end

		if p == 0 then
			vectorShader.x = elmt.Pos.y
			vectorShader.y = elmt.Pos.x
		else
			local vectorIDX = (k - 1) / 2 + 0.5
			vectorShader.z = elmt.Pos.y
			vectorShader.w = elmt.Pos.x

			_CScript.S0863045077501208287361270234985703984251(DistortionFieldScene, vectorIDX, vectorShader)

			vectorShader = Vector4()
		end

		p = (p + 1) % 2
	end

	local playerMat = _EngineFuncs[352](this.World, 10)

	if playerMat then
		local mat = _EngineFuncs[285](DistortionFieldScene, DistortionFieldObject)
		local gate2player = (playerMat.T - mat.T):Normalize(true)
		gate2player.w = 1
		local dist = (playerMat.T - mat.T):Norm()

		if TeamMedia then
			local blendFactor = dist / 400
			local value = TeamMedia.DistortionBaseFX:Clone()
			value.w = blendFactor

			_CScript.S0863045077501208287361270234985703984251(DistortionFieldScene, 0, value)
		end

		local sight = mat.K
		local dot = _CScript.S0993150753276578927074420234985(gate2player, sight)

		if dot < 0 then
			local isPlayerNear = dist < 300

			if isPlayerNear then
				if _CScript.S0993150753276578927074420234985(DistortionFieldInitMat.K, sight) > 0 then
					PlayerIsInFX = true

					_CScript.S089911207579056319704596023498570(FXOmniSoundID, "Play_Gpe_TeleporterLobby_Entry")

					local params = {
						Color = this.OverrideColor or TeamMedia.WelcomeFX * 0.5
					}

					_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_SPATIAL_WELCOME", WelcomeSpatialID, params)
				else
					PlayerIsInFX = false

					_CScript.S089911207579056319704596023498570(FXOmniSoundID, "Play_Gpe_TeleporterLobby_Exit")

					local params = {
						Color = this.OverrideColor or TeamMedia.WelcomeFX
					}

					_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_SPATIAL_WELCOME", WelcomeSpatialID, params)
				end
			end

			local vectorT = -mat.T
			local matT = _FFILocalFuncs[151](vectorT)
			mat = mat * matT
			local vectorR = Vector4(0, 0, 1, 0) * math.pi
			local matR = _FFILocalFuncs[125](vectorR)
			mat = mat * matR
			matT = _FFILocalFuncs[151](-vectorT)
			mat = mat * matT

			_CScript.S08550122798525662615856702349857039842514(DistortionFieldScene, DistortionFieldObject, mat)
		end
	end

	AddFBXToScene_FinalDraw(DistortionFieldScene, ShaderDistortionField)
end

local FX_Elec_GlobalDesc = {
	MaxParticles = 1024,
	BaseName = "TeleportPodInC" .. _CScript.S03770792633994897650922102349857039842514()
}
local FX_Elec_EmissionDesc = {
	InitMass = 1,
	Height = 5,
	RadiusExponent = 0,
	InitMassVariance = 0,
	Radius = 150,
	SpeedVariance = 0,
	ParticlesPerSecond = 1024,
	InitAngle = 0,
	ParticlesPerSecondVariance = 0,
	HeightExponent = 0.2,
	ParticleLifetimeVariance = 1000,
	InitAngleVariance = 180,
	Speed = 0,
	InitSizeVariance = 15,
	ParticleLifetime = 200,
	InitSize = 25,
	InitColor = Vector4(1, 1, 0, 1),
	Position = Vector4(),
	Direction = Vector4(0, 0, 1, 0),
	Type = EMISSION_CYLINDER
}
local FX_Elec_SimulationDesc = {
	{
		Probability1 = 0.33,
		Probability2 = 0.33,
		Probability3 = 0.33,
		Type = SIMULATION_COLOR_RANDOM,
		Color1 = Vector4(0.1, 0.4, 3, 1) * 2.5,
		Color2 = Vector4(0.1, 0.4, 3, 1) * 1.2,
		Color3 = Vector4(0.1, 0.4, 3, 1) * 1
	},
	{
		Type = SIMULATION_COLOR_MULTIPLIER,
		Start = Vector4(1, 1, 1, 0.9) * 0.9,
		Mid = Vector4(1, 1, 1, 0.7) * 0.85,
		End = Vector4(1, 1, 1, 0.1) * 0.2
	}
}
local FX_Elec_RenderingDesc = {
	TXADuration = 10000,
	ToneMapFactor = 50,
	ForceNoSorting = true,
	DrawOrder = 2,
	RenderingMode = RENDERING_MODE_TRANSPARENCY_ALPHA
}
local FX_Elec = nil
local FX_Sparks_GlobalDesc = {
	MaxParticles = 256,
	BaseName = "TeleportPodInD" .. _CScript.S03770792633994897650922102349857039842514()
}
local FX_Sparks_EmissionDesc = {
	InitMass = 1,
	Height = 5,
	RadiusExponent = 0,
	ParticlesPerSecond = 30,
	Radius = 150,
	SpeedVariance = 0,
	ParticleLifetimeVariance = 0,
	InitAngle = 0,
	InternalSpeed = 0.01,
	ParticlesPerSecondVariance = 5,
	HeightExponent = 0.4,
	InitMassVariance = 0,
	RadialSpeed = 0.025,
	InitAngleVariance = 180,
	Speed = 0,
	ParticleLifetime = 2800,
	InitColor = Vector4(1, 1, 0, 1),
	Position = Vector4(),
	Direction = Vector4(0, 0, 1, 0),
	Type = EMISSION_CYLINDER
}
local FX_Sparks_SimulationDesc = {
	{
		Type = SIMULATION_COLOR_LINEAR,
		Start = Vector4(0.1, 0.4, 3, 1) * 0,
		Mid = Vector4(0.1, 1, 3, 1) * 3,
		End = Vector4(0.1, 0.4, 3, 1) * 0
	},
	{
		Type = SIMULATION_POINT_FORCE,
		PositionIntensity = Vector4()
	},
	{
		Type = SIMULATION_VECTOR_FORCE,
		Intensity = Vector4(),
		Variance = Vector4()
	},
	{
		End = 20,
		Mid = 2.5,
		Start = 1,
		Type = SIMULATION_SIZE_LINEAR
	},
	{
		End = 1,
		Mid = 30,
		Start = 0,
		Type = SIMULATION_LINEAR_SPEED_STREAK
	}
}
local FX_Sparks_RenderingDesc = {
	ForceNoSorting = true,
	ToneMapFactor = 10,
	DrawOrder = 2,
	RenderingMode = RENDERING_MODE_TRANSPARENCY_ADD
}
WelcomeSpatialID = nil

function InitGateFX(Position, Direction)
	if InitedFX then
		return
	end

	InitedFX = true
	FXOmniSoundID = _CScript.S089407029592557573503077023498570398("GateFX_Omni_" .. _CScript.S03770792633994897650922102349857039842514())
	FXSoundID = _CScript.S089407029592557573503077023498570398("GateFX_" .. _CScript.S03770792633994897650922102349857039842514())
	FXScanSoundID = _CScript.S089407029592557573503077023498570398("GateScanFX_" .. _CScript.S03770792633994897650922102349857039842514())

	_CScript.S09070326096332005113306202349857039842514(FXSoundID, WallMatrix.T, WallMatrix.K)
	_CScript.S09070326096332005113306202349857039842514(FXScanSoundID, WallMatrix.T, WallMatrix.K)

	WelcomeSpatialID = _EngineFuncs[359](POST_EFFECT, "AddSpatialWelcome")

	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(FXOmniSoundID)
		_CScript.S0912000056649646670339030234985703984251(FXSoundID)
		_CScript.S0912000056649646670339030234985703984251(FXScanSoundID)
		_CScript.S089514360032763546075073023498570398(FXOmniSoundID)
		_CScript.S089514360032763546075073023498570398(FXSoundID)
		_CScript.S089514360032763546075073023498570398(FXScanSoundID)
	end)
	_CScript.S079117637734994658582474023498570398425146(this.SceneMediaIndex)
end

local IsRunningFX = false

function StopGateFX()
	local params = {
		State = false
	}

	_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_SPATIAL_WELCOME", WelcomeSpatialID, params)
	_EngineFuncs[356](FADE_MANAGER, "StopFade", "Respawnator")
	_CScript.S089911207579056319704596023498570(FXSoundID, "Stop_Gpe_Teleporter_Idle")

	IsRunningFX = false
end

MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function StartGateFX()
	local playerID = nil

	if IsSpectator then
		playerID = _EngineFuncs[352](this.World, 29)
	elseif not TeamMedia then
		playerID = RealLocalPlayerID
	end

	if IsSpectator or not TeamMedia then
		TeamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", playerID)
	end

	local params = {
		State = true,
		Position = this.FXMatrix.T,
		Dir = -this.FXMatrix.K,
		Color = this.OverrideColor or TeamMedia.WelcomeFX
	}

	_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_SPATIAL_WELCOME", WelcomeSpatialID, params)
	_CScript.S089911207579056319704596023498570(FXSoundID, "Play_Gpe_Teleporter_Idle")

	IsRunningFX = true

	_CScript.S0863045077501208287361270234985703984251(DistortionFieldScene, 0, TeamMedia.DistortionBaseFX)
end

local IsDarkening = false
local TriggerSNDScan = false

function UpdateGateFX()
	if not InitedFX then
		return
	end

	if FreezeFX then
		return
	end

	if this.PlayerID ~= nil and RealLocalPlayerID ~= this.PlayerID then
		return
	end

	local isVisible = _CScript.S08111002665966614388933202349857039842514632527848199495(this.SceneMediaIndex)
	local playerMat = _EngineFuncs[352](this.World, 10)

	if playerMat then
		local cylinderAxis = SmallPartMatrix.K
		local cylinderRadius = 1000
		local cylinderLength = 3000
		local cylinderMat = SmallPartMatrix:Clone()
		local playerPosInCylinder = playerMat.T - cylinderMat.T
		playerPosInCylinder.w = 1
		local dX = math.abs(_CScript.S0993150753276578927074420234985(playerPosInCylinder, cylinderMat.I))
		local dY = math.abs(_CScript.S0993150753276578927074420234985(playerPosInCylinder, cylinderMat.J))
		local dZ = math.abs(_CScript.S0993150753276578927074420234985(playerPosInCylinder, cylinderMat.K))
		local isInCylinder = dZ < cylinderLength and dX < cylinderRadius and dY < cylinderRadius
		isVisible = isVisible or isInCylinder
	end

	if isVisible and not IsRunningFX then
		StartGateFX()
	elseif not isVisible and IsRunningFX then
		StopGateFX()
	end

	if not IsRunningFX then
		return
	end

	UpdateDistortionField()

	if NormPlayer2GateTP then
		local distPlayerToAxis = (Player2GateTP^this.Matrix.K):Norm()

		if NormPlayer2GateTP < 1100 and distPlayerToAxis < 700 then
			local darkfactor = 1.01 - NormPlayer2GateTP / 1100
			darkfactor = math.min(math.max(0, darkfactor), 1)
			darkfactor = math.pow(darkfactor, 0.75)

			_EngineFuncs[356](FADE_MANAGER, "SetFadeToBlack", darkfactor, "Respawnator")

			IsDarkening = true
		elseif IsDarkening and NormPlayer2GateTP > 1100 then
			_EngineFuncs[356](FADE_MANAGER, "StopFade", "Respawnator")

			IsDarkening = false
		end
	end

	local time = _CScript.S09231836102136961342571202349857039() * 0.001
	local freq = 0.35
	local phasis = 1.256636
	local cosT = math.cos(6.28318 * freq * time + phasis)

	if cosT > 0 and not TriggerSNDScan then
		TriggerSNDScan = true

		_CScript.S089911207579056319704596023498570(FXScanSoundID, "Play_Gpe_Teleporter_Impulses")
	elseif cosT < 0 and TriggerSNDScan then
		TriggerSNDScan = false
	end

	if NormPlayer2GateTP and PlayerIsInFX then
		local rtpc = 1 - NormPlayer2GateTP / this.FXLength
		rtpc = math.min(math.max(0, rtpc), 1)

		_CScript.S090802837791674067141196023498570398(FXOmniSoundID, "RTPC_Gpe_TeleporterLobby_FadeOut", rtpc)
	end
end
