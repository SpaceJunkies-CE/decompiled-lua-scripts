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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
local AttackedByList = {}
local TeamColor = {}
local Scale = 1
local SIlum = 0.023
local Color = Vector4(1, 1, 1, 1)
local StateSIlum = 0.023
local StateColor = Vector4(1, 1, 1, 1)
local OwnerTeam, CapturingTeam = nil
local OwnerStrength = 0
local IntelIndex, LoadGauge, Logo = nil
local RingShader = _EngineFuncs[292]([[
	#define PI2 6.2832
	#define PI 3.14159
	
	#define RADIUS pow(vector0.w * 0.5, 1.023125)
	//#define RADIUS vector0.w * 0.5
	#define BORDER vector0.w * 0.5 * 0.05
	#define ALPHA pow(1-vector0.w, 6)
	#define HALF_BORDER (BORDER * 0.5)
	#define RADIUS_MIN (RADIUS - HALF_BORDER)
	#define RADIUS_MAX (RADIUS + HALF_BORDER)
	#define ANTIALIAS 0.01
	#define COLOR_MAIN float4(1, 1, 1, 1)

	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	float radius = length(centeredCoord);
	float angle = atan2(centeredCoord.x, centeredCoord.y);
	angle += ( angle < 0 ) ? PI2 : 0;
	
	float distFromRadius = radius - RADIUS;
	float antiAliasFactor = distFromRadius < 0.0 ? 1.0 - saturate( (distFromRadius + HALF_BORDER) / -ANTIALIAS) : 1.0 - saturate( (distFromRadius - HALF_BORDER) / ANTIALIAS);

	float4 R = COLOR_MAIN;
	R.rgb = vector0.rgb;
	R *= antiAliasFactor;
	R.a *= ALPHA;

	RETURN(R);

]])
local UIGaugeShader = _EngineFuncs[292]([[
	#define COLOR_POW 0.2
	#define pi 3.14
	#define RANGE 0.01
	float4 C = FETCHCLAMP_B(tx0, TexCoord);
	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	
	float time = vector0.b;
/*
	// float noiseGrayscale = 0.5 * cos(2 * pi * time/1000) + 0.5;
	float noiseGrayscale = 0.5;
	noiseGrayscale += 0.3 * cos(2 * pi * (centeredCoord.x * 5 - centeredCoord.y * 8) + time / 200);
	noiseGrayscale += 0.1 * cos(2 * pi * (centeredCoord.x * 12 + centeredCoord.y * 16) + time / 50);
	noiseGrayscale += 0.3 * cos(2 * pi * (centeredCoord.y * 4) - time / 60);
	noiseGrayscale += 0.3 * cos(2 * pi * (centeredCoord.x * 8) - time / 500); 
	noiseGrayscale = noiseGrayscale * 0.2 + 0.2;
	RETURN(float4(noiseGrayscale,noiseGrayscale,noiseGrayscale,1));
*/

	float4 result = float4(0.6,0.6,0.6, C.a);
	
	float theta = atan2(-centeredCoord.x,-centeredCoord.y);
	theta += ( theta < 0 ) ? 2*pi	: 0;
	float thetaRatio = 1-(theta / (2*pi));

	if(thetaRatio < 0.5)
	{
		float redRatio = clamp(pow(4*thetaRatio, COLOR_POW), 0 , 1);
		result.rgb = (1-redRatio) * result.rgb + redRatio * float3(0.8, 0.1, 0);
	}
	else
	{
		float blueRatio = clamp(pow(2*(1-2*(thetaRatio-0.5)), COLOR_POW), 0 , 1);
		result.rgb = (1-blueRatio) * result.rgb + blueRatio * float3(0 , 0.1, 0.8);
	}
	
	//RETURN(float4(result));
	
	float ratio1 = vector0.r;
	float ratio2 = vector0.g;
	
	float realRatio1 = ratio1/2;
	float realRatio2 = 1-ratio2/2;

	/*float dist = abs(realRatio2 - thetaRatio);
	if(dist > 0.5)
	{
		dist = 1-dist;
	}
	float effect = 4 * (1-clamp(dist/RANGE,0,1)) * noiseGrayscale;
	*/
	
	if(realRatio1 < thetaRatio && realRatio2 > thetaRatio)
	{
		result.rgba = C.rgba;
		//result.a *= max(vector0.a,effect);
		result.a *= vector0.a;
	}
	else
	{
		result.a = C.a;
	}

	//result.rgb += effect;

	result = pow(clamp(result,0,1), 2.2);
	if (result.a < 0.001) discard;	
	
	RETURN(float4(result));
]])

function DoAbsrobRebound()
	return true, 0
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function IsHost()
	return _CScript.S0668067580858340218909670234985703984()
end

function HasInteractionWithExplosions()
	return true
end

function PreloadAI(object)
	LoadGauge = MEDIA_Preload(".\\DATA\\Assets\\UI\\INTELS\\GAUGE_Flag.png")
	Logo = MEDIA_Preload(".\\DATA\\Assets\\UI\\INTELS\\Flag.png")
	FontMediaIndex = MEDIA_Preload(Font_ToString(FONTS.PlayerName))
end

function InitAI(object)
	this = object
	this.Restitution = this.Restitution or 0.8

	InitNetworkSimple()
	InitMotions()
	_EngineFuncs[353](this.LUAMediaIndex, 0, this)
	_EngineFuncs[223](this.MotionStaticID, 8388608)
	_FFILocalFuncs[213](this.SceneMediaIndex, this.Object, 0, Vector4(1, 1, 1, 0))
	SetStateNetMode()

	if this.StartSpawned then
		SetState("main", "Spawned")
	else
		SetState("main", "Idle")
	end

	_EngineFuncs[377](100, "UpdateAI")
	_FFILocalFuncs[213](this.SceneMediaIndex, this.Object, 1, Vector4(1, 1, 1, 1))
	_FFILocalFuncs[213](this.SceneMediaIndex, this.Object, 3, Vector4(0, 0, 0, 0.023))

	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. ":" .. _CScript.S04490185084381500306389702349857039() .. ":Flag")

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.J)
	UpdateRTPC()
	_EngineFuncs[359](MAN_GAME, "RegisterFlag", this.NetID, _CScript.S03770792633994897650922102349857039842514())
end

function UpdateAI()
	LIB_Update()
	UpdateNetProxy()
	UpdateState("main")
end

function UpdateNetProxy()
	if not IsMaster() then
		return
	end

	NetProxy.CapturingTeam = TeamToNet(CapturingTeam)
	NetProxy.OwnerTeam = TeamToNet(OwnerTeam)
	NetProxy.OwnerStrength = OwnerStrength
end

function AttackedEffectUpdate()
	for shooterTeam, timestamp in pairs(AttackedByList) do
		local timeElapsed = _CScript.S06610442268839753174928102349857039842() - timestamp

		if timeElapsed >= 3000 then
			_EngineFuncs[356](MAN_GAME, "OnFlagStopBeingAttacked", this.NetID)

			AttackedByList[shooterTeam] = nil

			_EngineFuncs[356](MAN_INTEL, "SetNotifyIntel", IntelIndex, false)
		end
	end
end

function IdleEnter()
	_FFILocalFuncs[103](this.SceneMediaIndex, this.Object, true, true)
	_CScript.S059506694240800257508524023498570398425(this.MotionStaticID, false)
	SetIntel(0)
end

function IdleUpdate()
	return
end

function WaitBeforeSpawnEnter()
	if IsMaster() then
		NetProxy.WaitBeforeSpawnStartTimestamp = _CScript.S06610442268839753174928102349857039842()
	end
end

function WaitBeforeSpawnUpdate()
	local timeElapsed = _CScript.S06610442268839753174928102349857039842() - NetProxy.WaitBeforeSpawnStartTimestamp
	local timeleft = 1500 - timeElapsed

	SetIntel(3, math.floor((timeleft + 1000) / 1000))

	if IsMaster() and timeElapsed >= 1500 then
		SetState("main", "Spawned")
	end
end

function SpawnedEnter()
	SetIntel(1)
	_FFILocalFuncs[103](this.SceneMediaIndex, this.Object, false, true)
	_CScript.S059506694240800257508524023498570398425(this.MotionStaticID, true)
end

function SpawnedUpdate()
	AttackedEffectUpdate()

	local ratio = math.min(math.max(0, OwnerStrength / this.DamageToValidateTeam), 1)
	local ratio1 = 0
	local ratio2 = 0

	if CapturingTeam == 1 then
		ratio1 = ratio
	else
		ratio2 = ratio
	end

	drawCircle(ratio1, ratio2, true)
	UpdateCircle()

	local dt = _CScript.S0920048163272665575829650234985703984()
	local dtFactor = dt * 90 / 1000
	this.Matrix = _FFILocalFuncs[143](this.Matrix)
	this.Matrix = _FFILocalFuncs[118](this.Matrix, Vector4(Scale, Scale, Scale, 0))
	this.Matrix.T.w = 1

	_EngineFuncs[286](this.SceneMediaIndex, this.Matrix)

	Scale = _CScript.S026414473385570074520150023498(Scale, 1, 0.1^dtFactor)

	_FFILocalFuncs[213](this.SceneMediaIndex, this.Object, 3, Vector4(0, 0, 0, SIlum))

	SIlum = _CScript.S026414473385570074520150023498(SIlum, StateSIlum, 0.05^dtFactor)

	_FFILocalFuncs[213](this.SceneMediaIndex, this.Object, 1, Color)

	Color = _FFILocalFuncs[163](Color, StateColor, 0.01^dtFactor)

	if _CScript.S034708515391092310624239023498570398425146(67) then
		LaunchCircle()
	elseif _CScript.S034708515391092310624239023498570398425146(68) then
		local damageInfos = {
			Damages = 1000,
			Owner = _CScript.S06470345929670131697729902349857039842()
		}

		OnDamage(damageInfos)
	end
end

function OnDamage(damageInfos, isNet)
	if not isNet then
		_EngineFuncs[349](PrepareDamageForNet(damageInfos))
		_EngineFuncs[156](-1, this.NetID, "OnDamage", PrepareDamageForNet(damageInfos), true)
	end

	local shooterTeam = GetPlayerTeam(damageInfos.Owner)
	local localTeam = GetPlayerTeam(_CScript.S06470345929670131697729902349857039842())

	if OwnerTeam ~= shooterTeam then
		if not AttackedByList[shooterTeam] then
			_EngineFuncs[356](MAN_GAME, "OnFlagIsAttacked", this.NetID)

			if shooterTeam ~= localTeam and IntelIndex then
				local shooterTeamColor = GetTeamColor(shooterTeam)
				local params = {
					ScaleMultiplier = 1.75,
					Frequency = 0.75,
					ColorA = StateColor,
					ColorB = shooterTeamColor
				}

				_EngineFuncs[356](MAN_INTEL, "SetNotifyIntel", IntelIndex, true, params)
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_DominationMode_CapturePoint_Contested")
			end
		end

		AttackedByList[shooterTeam] = _CScript.S06610442268839753174928102349857039842()
	end

	Scale = 1.5
	SIlum = 0.04

	if IsMaster() then
		ApplyShoot(damageInfos.Damages, shooterTeam)
	end
end

function OnReceiveData()
	local netCapturingTeam = NetToTeam(NetProxy.CapturingTeam)

	if netCapturingTeam ~= CapturingTeam then
		CapturingTeam = netCapturingTeam
	end

	local netOwnerTeam = NetToTeam(NetProxy.OwnerTeam)

	if netOwnerTeam ~= OwnerTeam then
		SetFlagOwner(netOwnerTeam)
	end

	if NetProxy.OwnerStrength ~= OwnerStrength then
		OwnerStrength = NetProxy.OwnerStrength

		UpdateRTPC()
	end
end

function Reset(isNet)
	if IsMaster() then
		AttackedByList = {}
		OwnerTeam = nil
		CapturingTeam = nil
		OwnerStrength = 0
		Scale = 1
		SIlum = 0.023
		Color = Vector4(1, 1, 1, 1)
		StateSIlum = 0.023
		StateColor = Vector4(1, 1, 1, 1)
	elseif not isNet then
		_EngineFuncs[156](-1, this.NetID, "Reset", true)
	end
end

function Spawn(isNet)
	if IsMaster() and IsInStates("main", "Idle") then
		SetState("main", "WaitBeforeSpawn")
	elseif not isNet then
		_EngineFuncs[156](-1, this.NetID, "Spawn", true)
	end
end

function CreateMesh(motionName)
	this.MotionStaticMeshObj = _EngineFuncs[272](this.SceneMediaIndex, motionName)

	if this.MotionStaticMeshObj == nil then
		_EngineFuncs[351](string.format("[LD/Graph] Invalid static mesh \"%s\" in fbx \"%s\"", motionName, _EngineFuncs[295](this.SceneMediaIndex)))

		return
	end

	if this.MotionStaticMeshObj >= 0 then
		this.MotionStaticID = _EngineFuncs[200](this.SceneMediaIndex, this.MotionStaticMeshObj)

		if type(this.Restitution) == "string" then
			_EngineFuncs[346](this.TemplateName .. ": Restitution is a number don't need quote")
			_CScript.S06100168556463127162657602349857039842514(this.MotionStaticID, tonumber(this.Restitution))
		else
			_CScript.S06100168556463127162657602349857039842514(this.MotionStaticID, this.Restitution)
		end

		if _CScript.S0570065284999050885572730234985703(this.MotionStaticID) then
			OnLuaEnd(function ()
				_CScript.S0519022455702650213672750234985703984(this.MotionStaticID)
			end)
			_CScript.S0606162006387041409085600234985703(this.MotionStaticID, this.NetName)
			_FFILocalFuncs[75](this.MotionStaticID, 64)
			_CScript.S057101816236185959385433023498570398425146(this.MotionStaticID, this.SceneMediaIndex, this.MotionStaticMeshObj)

			if this.NoCollision then
				_EngineFuncs[212](this.MotionStaticID, false)
			end
		end
	end
end

function InitMotions()
	if this.AllObj then
		for i = 1, _CScript.S08081604352425379654006602349857039842514(this.SceneMediaIndex) - 1 do
			local motionid = _EngineFuncs[200](this.SceneMediaIndex, i)

			if motionid > 0 then
				_CScript.S06100168556463127162657602349857039842514(motionid, 0.9)
				OnLuaEnd(function ()
					_CScript.S0519022455702650213672750234985703984(motionid)
				end)
				_CScript.S0606162006387041409085600234985703(motionid, this.NetName)
				_FFILocalFuncs[75](motionid, 64)

				if this.NoCollision then
					_EngineFuncs[212](motionid, false)
				end
			end
		end
	else
		if not this.MotionStaticMeshName then
			this.MotionStaticMeshName = {}

			for i = 0, _CScript.S08081604352425379654006602349857039842514(this.SceneMediaIndex) - 1 do
				local objName = _EngineFuncs[271](this.SceneMediaIndex, i)

				if string.find(objName, "_COL") then
					table.insert(this.MotionStaticMeshName, objName)
				end
			end
		end

		if type(this.MotionStaticMeshName) == "string" then
			CreateMesh(this.MotionStaticMeshName)
		elseif type(this.MotionStaticMeshName) == "table" then
			for i, meshname in ipairs(this.MotionStaticMeshName) do
				CreateMesh(meshname)
			end
		end
	end
end

local CircleTimestamp, CircleColor = nil

function LaunchCircle()
	CircleTimestamp = _CScript.S09231836102136961342571202349857039()
	CircleColor = StateColor

	_EngineFuncs[356](MAN_FX, "StartFlagParticles", StateColor, this.Matrix.T)
end

function UpdateCircle()
	if CircleTimestamp then
		local timeElapsed = _CScript.S09231836102136961342571202349857039() - CircleTimestamp
		local factor = math.min(math.max(0, timeElapsed / 600), 1)
		local pos = this.Matrix.T
		local cam = _EngineFuncs[352](this.World, 10)
		local dist = (cam.T - pos):Norm()
		local radius = 100
		local color = Vector4(CircleColor.x, CircleColor.y, CircleColor.z, factor)
		pos.w = 400 * radius / dist

		Draw2DSprite(pos, LoadGauge, color, true, nil, RingShader)

		if factor == 1 then
			CircleTimestamp = nil
		end
	end
end

function drawCircle(ratio1, ratio2, ztest)
	local pos = this.Matrix.T
	local cam = _EngineFuncs[352](this.World, 10)
	local dist = (cam.T - pos):Norm()
	local radius = 100
	ratio1 = ratio1 < 1 and ratio1 / 2 or 1
	ratio2 = ratio2 < 1 and ratio2 / 2 or 1
	local color = Vector4(ratio1, ratio2, _CScript.S09231836102136961342571202349857039(), 0.2)
	pos.w = 40 * radius / dist

	Draw2DSprite(pos, LoadGauge, color, ztest, nil, UIGaugeShader)
end

function ApplyShoot(damages, shooterTeam)
	if IsMaster() then
		if not CapturingTeam or CapturingTeam == shooterTeam then
			OwnerStrength = math.min(OwnerStrength + damages, this.DamageToValidateTeam)

			UpdateRTPC()

			if not CapturingTeam then
				CapturingTeam = shooterTeam
			end

			if OwnerStrength == this.DamageToValidateTeam then
				SetFlagOwner(shooterTeam)
			end
		else
			local originalOwnerStrength = OwnerStrength
			OwnerStrength = math.max(OwnerStrength - damages, 0)

			UpdateRTPC()

			if OwnerStrength == 0 then
				CapturingTeam = nil
				local damageLeftToDo = math.max(damages - originalOwnerStrength, 0)

				if damageLeftToDo > 0 then
					ApplyShoot(damageLeftToDo, shooterTeam)
				end
			end
		end
	end
end

function AddScore(teamID, score)
	if IsHost() then
		_EngineFuncs[356](PLAYER_MANAGER, "AddScore", nil, score, teamID)
	else
		_EngineFuncs[155](this.NetID, nil, "AddScore", teamID, score)
	end
end

local LastIntelType = nil

function SetIntel(intelType, additionalText)
	if IntelIndex and LastIntelType ~= intelType then
		_EngineFuncs[356](MAN_INTEL, "UnregisterIntel", IntelIndex, 0)
	end

	if intelType ~= 0 then
		local text, intel = nil

		if intelType == 1 then
			text = LOC("INTEL_CAPTURE")
		elseif intelType == 2 then
			text = LOC("INTEL_Defend")
		elseif intelType == 3 then
			text = LOC("INTEL_SpawnIn", additionalText)
			intel = Logo
		end

		local params = {
			HideArrow = true,
			NearFade = true,
			PulseFreq = 1.5,
			Scale = 1,
			MinDistanceFactor = 0.5,
			MaxDistanceFactor = 1.25,
			PulseAmp = 0,
			Color = StateColor,
			SceneIDX = this.SceneMediaIndex,
			ObjectIDX = this.Object,
			Icon = intel,
			Text = text
		}

		if LastIntelType == intelType then
			_EngineFuncs[356](MAN_INTEL, "UpdateIntelParams", IntelIndex, params)
		else
			IntelIndex = _EngineFuncs[359](MAN_INTEL, "RegisterIntel", params)
		end
	end

	LastIntelType = intelType
end

function SetFlagOwner(ownerTeam)
	if OwnerTeam ~= ownerTeam then
		OwnerTeam = ownerTeam

		if ownerTeam then
			StateSIlum = 0.03
			SIlum = 0.2
			StateColor = GetTeamColor(ownerTeam)
			Color = StateColor

			LaunchCircle()
		else
			StateSIlum = 0.023
			SIlum = 0.023
			StateColor = Vector4(1, 1, 1, 1)
			Color = StateColor
		end

		local intel = nil

		if OwnerTeam then
			local localTeam = GetPlayerTeam(_CScript.S06470345929670131697729902349857039842())

			if OwnerTeam == localTeam then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_DominationMode_PointCaptured")
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_DominationMode_PointLost")
			end

			if OwnerTeam and OwnerTeam ~= localTeam then
				intel = 1
			else
				intel = 2
			end
		else
			intel = 0
		end

		SetIntel(intel)

		if not this.StartSpawned then
			SetState("main", "Idle")
		end

		AttackedByList = {}

		_EngineFuncs[356](MAN_GAME, "OnFlagStopBeingAttacked", this.NetID)
		_EngineFuncs[356](MAN_GAME, "OnFlagChangeOwner", this.NetID, OwnerTeam)
	end
end

function UpdateRTPC()
	if CapturingTeam and OwnerStrength then
		local localTeam = GetPlayerTeam(_CScript.S06470345929670131697729902349857039842())
		local sign = CapturingTeam == localTeam and 1 or -1

		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_UI_CapturePoint_GaugeCompletion", 50 + sign * 50 * math.min(math.max(0, OwnerStrength / this.DamageToValidateTeam), 1))
	else
		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_UI_CapturePoint_GaugeCompletion", 50)
	end
end

function GetTeamColor(teamID)
	if not TeamColor[teamID] then
		local teamMedias = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", teamID)
		TeamColor[teamID] = teamMedias.ForceFieldColor
	end

	return TeamColor[teamID]
end

function TeamToNet(teamID)
	return teamID or -1
end

function NetToTeam(netTeamID)
	return netTeamID ~= -1 and netTeamID or nil
end

function End()
	if IntelIndex then
		_EngineFuncs[356](MAN_INTEL, "UnregisterIntel", IntelIndex)
	end
end
