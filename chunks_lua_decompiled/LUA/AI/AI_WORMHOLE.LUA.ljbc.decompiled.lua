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
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_TELEPORT_SHADER.LUA")

local CAMERA, GRAPHIC_LISTS, POST_EFFECT, FADE_MANAGER = nil
MAN_SPAWN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SPAWN.LUA")
MAN_BOT = _CScript.S04260337395015127791801002349857("./LUA/BOT/MAN_BOT.LUA")
MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")
local SmallPartObjectIDX, BigPartObjectIDX, SmallPartMatrix, BigPartMatrix, DistortionFieldScene, DistortionFieldObject, DistortionFieldInitMat, WallMatrix, FXSoundID, FXScanSoundID = nil

function PreloadAI()
	DistortionFieldScene = MEDIA_Preload(string.format("./DATA/Assets/Props/PRO_Teleport/GateDistortionField.FBX[%s]UNIC", _CScript.S03770792633994897650922102349857039842514()))
	CAMERA = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")
	GRAPHIC_LISTS = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
	POST_EFFECT = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\POST_EFFECT.LUA")
	FADE_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_FADE.LUA")

	return MediasToPreload
end

function DoAbsrobRebound()
	return true
end

function InitAI(object)
	this = object
	this.MotionStatic = true
	this.TeleportShaderColor = this.Color

	LIB_Init()
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[357](MAN_BOT, "register_poi", this.LUAMediaIndex, this.SceneMediaIndex, 1)

	this.Matrix = _EngineFuncs[285](this.SceneMediaIndex, this.Object):Clone()
	SmallPartMatrix = _EngineFuncs[285](this.SceneMediaIndex, this.Object):Clone()

	AddOutput("Me", "reference")
	AddInput("OtherWormHole", LinkToOther, "reference")
	AddOutput("Triggered")

	this.FXMatrix = _EngineFuncs[285](this.SceneMediaIndex, this.Object):Clone()
	WallMatrix = this.Matrix:Clone()
	LastFront = {}

	if this.ColoredNodes then
		for k, coloredNode in ipairs(this.ColoredNodes) do
			local objRank = _EngineFuncs[272](this.SceneMediaIndex, coloredNode)

			if objRank then
				_FFILocalFuncs[213](this.SceneMediaIndex, objRank, 4, this.Color)
			else
				_EngineFuncs[351]("Cannot found " .. coloredNode)
			end
		end
	end

	if _FFILocalFuncs[150](this.Matrix).J.z < 0.99 then
		_EngineFuncs[351]("Teleport " .. this.NetName .. " not well oriented.")
	end

	InitGateFX(this.FXMatrix.T + this.FXMatrix.K * 10, this.FXMatrix.K)
end

function DrawEditor()
	local mat = _FFILocalFuncs[99](this.SceneMediaIndex)

	RenderDebugVector(mat.T, mat.J * 300, Vector4(0, 0, 1, 1))
end

function LinkToOther(other, stop)
	Other = {
		LUA = other
	}
	Other.Matrix = _EngineFuncs[357](Other.LUA, "this", "Matrix")

	_FFILocalFuncs[153](Other.Matrix, "J", math.pi)

	if not stop then
		_EngineFuncs[356](Other.LUA, "LinkToOther", this.LUAMediaIndex, true)
	end
end

local NormPlayer2GateTP, Player2GateTP = nil
local FreezeFX = false

function UpdateAI()
	LIB_Update()
	SetBotInfoNav(_CScript.S03770792633994897650922102349857039842514(), this.Matrix.T + this.Matrix.K * -200, 1, "TELEPORT", 0)

	local allMat = PID_GetMasterPlayersMatrix()

	for pid, mat in pairs(allMat) do
		local playerMat, dir, norm = nil

		if PID_IsRealLocalPlayer(pid) then
			playerMat = _EngineFuncs[352](this.World, 33)
			dir = playerMat.T - (this.Matrix.T - 70 * this.Matrix.K)
			norm = dir:Norm()
			Player2GateTP = dir
			NormPlayer2GateTP = norm
		else
			playerMat = mat
			dir = playerMat.T - (this.Matrix.T - 70 * this.Matrix.K)
			norm = dir:Norm()
		end

		if playerMat then
			if norm < 400 then
				local front = this.Matrix.K * dir > 0

				if LastFront[pid] and not front then
					if Other.Matrix then
						local playerMatLocal = mat * _FFILocalFuncs[159](this.Matrix)
						playerMatLocal.T = Vector4(0, 0, 50, 1)
						local playerLua = PID_GetLua(pid)

						if PID_IsRealLocalPlayer(pid) then
							_CScript.S089911207579056319704596023498570(FXSoundID, "Play_Gpe_Teleporter_Teleported")
							TRACK_SendTag("teleport.use", {
								teleportId = _CScript.S066217942032447147764542023498570398(this.NetName),
								teleportPos = this.Matrix.T
							})
							_EngineFuncs[387](297, pid)
							TriggerTeleportPostProcess()
						end

						_EngineFuncs[356](playerLua, "teleportPlayer", playerMatLocal * Other.Matrix)
						_EngineFuncs[356](playerLua, "LaunchApparitionVisual")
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

local ShaderDistortionFieldBase = [[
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
	float4 colorBackground = COLOR * 2;
	colorBackground.a = 1;
	float4 lighting = albedo * (0.1 + mask) * colorBackground;//float4(0.1,.5,1,1);

	// runes
	float2 pos1 = FBX_vector0.xy;
	float L1 = saturate(1 - length(pos1 - TexCoord));
	float P1 = pow(L1, RADIUS);
	float2 pos2 = FBX_vector1.xy;
	float L2 = saturate(1 - length(pos2 - TexCoord));
	float P2 = pow(L2, RADIUS);
	float2 pos3 = FBX_vector2.xy;
	float L3 = saturate(1 - length(pos3 - TexCoord));
	float P3 = pow(L3, RADIUS);
	float2 pos4 = FBX_vector3.xy;
	float L4 = saturate(1 - length(pos4 - TexCoord));
	float P4 = pow(L4, RADIUS);
	float2 pos5 = FBX_vector0.zw;
	float L5 = saturate(1 - length(pos5 - TexCoord));
	float P5 = pow(L5, RADIUS);
	float2 pos6 = FBX_vector1.zw;
	float L6 = saturate(1 - length(pos6 - TexCoord));
	float P6 = pow(L6, RADIUS);
	float2 pos7 = FBX_vector2.zw;
	float L7 = saturate(1 - length(pos7 - TexCoord));
	float P7 = pow(L7, RADIUS);
	float2 pos8 = FBX_vector3.zw;
	float L8 = saturate(1 - length(pos8 - TexCoord));
	float P8 = pow(L8, RADIUS);
	float4 runeColor = albedo * mask * POWER * COLOR * (P1 + P2 + P3 + P4 + P5 + P6 + P7 + P8);

	// result
	float4 result = 1 * copyDist * (albedo * 0.1 + 0.5) + 0.05 * lighting + 0.0 * mask    + runeColor;
	result.a = 1;

	// debug
	//result.rgb = P;
	//result.a = 0.5;

	RETURN(result);
]]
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
	CreateDistortionFieldShader()

	DistortionElements = {}

	for i = 1, 8 do
		local entry = ReinitDistortionElemt()

		table.insert(DistortionElements, entry)
	end
end

function UpdateDistortionField()
	local p = 0
	local vectorShader = Vector4()

	for k = 1, 8 do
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

	local playerMat = _EngineFuncs[352](this.World, 4)

	if playerMat then
		local mat = _EngineFuncs[285](DistortionFieldScene, DistortionFieldObject)
		local gate2player = (playerMat.T - mat.T):Normalize(true)
		gate2player.w = 1
		local sight = mat.K
		local dot = _CScript.S0993150753276578927074420234985(gate2player, sight)

		if dot < 0 then
			local vectorT = -mat.T
			local matT = _FFILocalFuncs[151](vectorT)
			mat = mat * matT
			local vectorR = Vector4(0, 0, 1, 0) * 3.14159
			local matR = _FFILocalFuncs[125](vectorR)
			mat = mat * matR
			matT = _FFILocalFuncs[151](-vectorT)
			mat = mat * matT

			_CScript.S08550122798525662615856702349857039842514(DistortionFieldScene, DistortionFieldObject, mat)
		end
	end

	AddFBXToScene_FinalDraw(DistortionFieldScene, ShaderDistortionField)
end

function CreateDistortionFieldShader()
	local color = "float4(" .. this.Color.x .. ", " .. this.Color.y .. ", " .. this.Color.z .. ", " .. this.Color.w .. ")"
	ShaderDistortionField = _EngineFuncs[292](ShaderDistortionFieldBase, "#define COLOR " .. color)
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
local FX_Sparks, WelcomeSpatialID = nil

function InitGateFX(Position, Direction)
	FXSoundID = _CScript.S089407029592557573503077023498570398("GateFX_" .. _CScript.S03770792633994897650922102349857039842514())

	_EngineFuncs[356](MANOCCLUSOUND, "OcclusionRegister", this.LUAMediaIndex, FXSoundID)
	_CScript.S089911207579056319704596023498570(FXSoundID, "Play_Gpe_MapTeleporter_Idle_Lp")

	FXScanSoundID = _CScript.S089407029592557573503077023498570398("GateScanFX_" .. _CScript.S03770792633994897650922102349857039842514())

	_CScript.S09070326096332005113306202349857039842514(FXSoundID, WallMatrix.T, WallMatrix.K)
	_CScript.S09070326096332005113306202349857039842514(FXScanSoundID, WallMatrix.T, WallMatrix.K)
	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(FXSoundID)
		_CScript.S0912000056649646670339030234985703984251(FXScanSoundID)
		_CScript.S089514360032763546075073023498570398(FXSoundID)
		_CScript.S089514360032763546075073023498570398(FXScanSoundID)
	end)
end

local IsRunningFX = false

function StopGateFX()
	local params = {
		State = false
	}

	_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_SPATIAL_WELCOME", WelcomeSpatialID, params)
	_CScript.S089911207579056319704596023498570(FXSoundID, "Stop_Gpe_MapTeleporter_Idle_Lp")

	IsRunningFX = false
end

function StartGateFX()
	local params = {
		State = true,
		Position = WallMatrix.T,
		Dir = -this.Matrix.K
	}

	_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_SPATIAL_WELCOME", WelcomeSpatialID, params)

	IsRunningFX = true
end

local IsDarkening = false
local TriggerSNDScan = false

function UpdateGateFX()
	if FreezeFX then
		return
	end

	if NormPlayer2GateTP then
		local distPlayerToAxis = (Player2GateTP^this.Matrix.K):Norm()

		if NormPlayer2GateTP < 1100 and distPlayerToAxis < 700 then
			IsDarkening = true
		elseif IsDarkening and NormPlayer2GateTP > 1100 then
			_EngineFuncs[356](FADE_MANAGER, "SetFadeToBlack", 0)

			IsDarkening = false
		end
	end

	local playerMat = _EngineFuncs[352](this.World, 4)

	if playerMat then
		local distPlayer2Gate = (playerMat.T - SmallPartMatrix.T):Norm()

		if distPlayer2Gate < 4000 and not IsRunningFX then
			StartGateFX()
		elseif distPlayer2Gate > 4000 and IsRunningFX then
			StopGateFX()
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
end

function SetFreezeFX(Freeze)
	FreezeFX = Freeze

	if FreezeFX then
		_EngineFuncs[356](FADE_MANAGER, "SetFadeToBlack", 1)
	else
		_EngineFuncs[356](FADE_MANAGER, "StopFade")
	end
end

function TriggerTeleportPostProcess()
	_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_RESET", {
		DurationFactor = 0.5
	})
end

function End()
	if IsRunningFX then
		StopGateFX()
	end
end
