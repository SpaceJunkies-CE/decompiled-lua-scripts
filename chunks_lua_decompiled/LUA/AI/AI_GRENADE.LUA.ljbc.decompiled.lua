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
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_EXPLOSIONS.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")
dofile(".\\LUA\\AI\\LIB_TRAIL.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")

function SetState_Wrapper(...)
	local args = {
		...
	}
	local logOutText = "slingshot SceneId: " .. tostring(this.SceneId) .. " - "

	for key, value in pairs(args) do
		logOutText = logOutText .. " " .. tostring(value)
	end

	_EngineFuncs[345](1, logOutText)
	SetState(...)
end

function GRENADE_LogOut(...)
	_EngineFuncs[349]("[GRENADE] (", _CScript.S03770792633994897650922102349857039842514(), ") ", ...)
end

math.randomseed(_CScript.S09231836102136961342571202349857039())

MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local IsDestroyableOnDamage = true
local SeekRadius = 0
local IsLocalyGrabbable = false
local IsGrabbable = true
local DoDeadReconing = true
local IsVisible = false
local IsInHand = false
local DisplayMyself = false
local ShotDetectMotion = nil
local IsAttached = false

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function GetOwner()
	return NetProxy.Owner
end

function IsGrabForbidden()
	local result = not NetProxy.Owner or not IsGrabbable or not IsLocalyGrabbable or not IsAttached or IsInStates("Main", "Launched")

	return result
end

function isInteractionPrio()
	return IsGrabbable
end

function Is2ndHandGrab()
	return true
end

function SetIsGrabbable(value)
	GRENADE_LogOut("IsGrabbable", IsGrabbable, " => ", value)

	IsGrabbable = value
end

function SetIsDestroyableOnDamage(value)
	IsDestroyableOnDamage = value
end

function SetDoDeadReconing(value)
	DoDeadReconing = value
end

function SetPositionAndVelocity(position, velocity)
	_CScript.S06081242284398273149606002349857039842(this.MotionID, position)
	_CScript.S06021366987231127570825502349857039842514632(this.MotionID, velocity)
end

function SetIsAttached(isAttached)
	SetIsDestroyableOnDamage(false)
	SetDoDeadReconing(not isAttached)

	IsAttached = isAttached

	GRENADE_LogOut("IsAttached = ", isAttached)

	if isAttached then
		DisplayMyself = true
	else
		DisplayMyself = false
	end
end

function SetObjectMatrix(matrix)
	UpdateVisibility()
	_CScript.S060516042476841237119268023498570398(this.MotionID, matrix)
	_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, this.Object, matrix)
	_EngineFuncs[286](this.SceneMediaIndex)

	if DisplayMyself and IsVisible and NetProxy.NetHide then
		AddFBXToScene(this.SceneMediaIndex)
	end
end

function PreloadAI(obj, onlyPreload)
	GrabCircle = MEDIA_Preload(".\\DATA\\Assets\\UI\\INTELS\\ICON_Load.png")
	SphereFbx = MEDIA_Preload("1 5 2 [detectArea" .. _CScript.S03770792633994897650922102349857039842514() .. "] MODEL")
	AFTER_TRANSPARENCE = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\AFTER_TRANSPARENCE.LUA")

	PreloadExplosions()
	PreloadTrail()

	GrabMeFont = MEDIA_Preload(Font_ToString(FONTS.PlayerName))

	if not onlyPreload then
		Trail = CreateTrailAsync()

		OnLuaEnd(function ()
			DestroyTrail(Trail)
		end)
	end

	return MediasToPreload
end

function InitStates()
	SetStateNetMode()
	SetState_Wrapper("Main", "Idle")
end

function InitTimers()
	TimeToExplode = 250
	TimerLeftAfterLaunch = this.TimeBeforeExplode
end

function InitTrail()
	local objectIndex = _EngineFuncs[272](this.SceneMediaIndex, "Grenade")
	local params = {
		Tiling = 1000,
		Width = 5,
		Lifetime = 1000,
		UseNearFade = true,
		Stride = 1,
		EmitterScene = this.SceneMediaIndex,
		EmitterObject = objectIndex,
		Color = this.TrailColor
	}

	InitTrailAsync(Trail, params)
end

local GrenadeAreaShader = _EngineFuncs[292]([[
#define CAMPOS vector3

	float4 R = 0;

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

	// geometric edge
	float f0 = abs(dot(normale.xyz, EyeDir));
	float f = 1 - min(0.85 * f0, 1);
	float d = smoothstep(0, 1, f);
	R.rgb = d * float3(0.8, 0.3, 0.05)*0.05*0.35;

	f = 1 - min(5 * f0, 1);
	d = smoothstep(0, 1, f);
	R.rgb += d * float3(1, 0.3, 0.05)*0.25*0.35;

	R.rgb *= vector4.x;
	R.a = 0;

	RETURN(R);
]], BumpCalc)

function InitAI(object)
	this = object
	local properties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", this.WeaponID, "ProjectileProperties") or {}

	for k, v in pairs(properties) do
		this[k] = v
	end

	this.CCD = true
	this.MotionUseGraphicPivot = true

	LIB_Init()
	_FFILocalFuncs[75](this.MotionID, 2097152)
	_EngineFuncs[239](this.MotionID, 16384)
	_EngineFuncs[180](this.MotionID, true)
	_CScript.S0600028349704561422736850234985703984251463(this.MotionID, 0)

	ShotDetectMotion = _EngineFuncs[203](this.Matrix.T, this.ShotDetectRadius)

	_FFILocalFuncs[75](ShotDetectMotion, 2097152)
	_EngineFuncs[239](ShotDetectMotion, 16384)
	_CScript.S05971493582223676467391502349857039842514(ShotDetectMotion, true)
	_CScript.S059506694240800257508524023498570398425(ShotDetectMotion, false)
	_CScript.S0606162006387041409085600234985703(ShotDetectMotion, "GrenadeShotDetectMotion")
	OnLuaEnd(function ()
		if ShotDetectMotion then
			GRENADE_LogOut(" deleted ShotDetectMotion : ", ShotDetectMotion)
			_CScript.S0519022455702650213672750234985703984(ShotDetectMotion)
		end
	end)
	InitTimers()
	InitStates()
	InitTrail()
	initTeamColor(this.TeamColorNodes)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](180, "UpdateDisplayAI")
	_CScript.S079117637734994658582474023498570398425146(this.SceneMediaIndex)
	Hide()
	UpdateNetProxy()
	LUA_SetFlags(16777216)

	local shaderEdge = _EngineFuncs[357](AFTER_TRANSPARENCE, "GetShaderEdge")

	_CScript.S08620667089072943714790102349857039842514632527(SphereFbx, 0, GrenadeAreaShader, shaderEdge)

	this.SpecialSndID = _CScript.S089407029592557573503077023498570398(this.FBX .. "." .. this.NetName .. "." .. _CScript.S04490185084381500306389702349857039() .. ".SPECIAL")

	OnLuaEnd(function ()
		if this.SpecialSndID then
			_CScript.S0912000056649646670339030234985703984251(this.SpecialSndID)
			_CScript.S089514360032763546075073023498570398(this.SpecialSndID)
		end
	end)
end

function UpdateDisplayAI()
	if SlingshotMotionID and SlingshotSpawnLocalMat then
		local matrix = _FFILocalFuncs[78](SlingshotMotionID)
		local grenadeMat = SlingshotSpawnLocalMat * matrix

		if IsAttached and not DetachForGrab then
			SetObjectMatrix(grenadeMat)
		end

		UpdateSelfIllum()
		DrawHelper(grenadeMat)
	end
end

function UpdatePostMotion()
	LIB_UpdatePostMotion()
	_EngineFuncs[286](this.SceneMediaIndex)

	local mat = _FFILocalFuncs[78](this.MotionID)

	if ShotDetectMotion then
		_CScript.S060516042476841237119268023498570398(ShotDetectMotion, mat)
	end

	if IsInStates("Main", "Launched") and DetectionRadius then
		mat.I = DetectionRadius * mat.I
		mat.J = DetectionRadius * mat.J
		mat.K = DetectionRadius * mat.K

		_EngineFuncs[286](SphereFbx, mat)
		AddFBXToScene_Edge(SphereFbx, 0, Vector4(1, 0.3, 0, 0.5) * 0.05, nil, 0.85)
	end

	LIB_UpdatePostMotion()
end

function OnReceiveDetectionResult(detectionResults, hasDetectedPlayer)
	if hasDetectedPlayer and IsInStates("Main", "Launched") then
		ExplodeDirectly()
		_EngineFuncs[349](tostring(_CScript.S03770792633994897650922102349857039842514()) .. " exploded due to player in detection zone")
	end
end

function UpdateAI()
	if not IsMaster() and DoDeadReconing then
		DeadReconing()
	end

	LIB_Update()

	if not NetProxy.Owner and IsInHand then
		_EngineFuncs[356](PlayerLUA, "DropObject", Hand)
	end

	local mat = _FFILocalFuncs[78](this.MotionID)

	_CScript.S09070326096332005113306202349857039842514(this.SndID, mat.T, mat.I)
	StateUpdate.Main()
	updateTeamColorIllum()

	if IsMaster() then
		UpdateNetProxy()
	end

	UpdateVisibility()
end

local UpdatedVisibility = nil

function UpdateVisibility()
	if IsMaster() then
		if IsVisible and not DisplayMyself and (UpdatedVisibility == nil or UpdatedVisibility == true) then
			NET_HideMe(false)

			UpdatedVisibility = false
		elseif (not IsVisible or DisplayMyself) and not UpdatedVisibility then
			NET_HideMe(true)

			UpdatedVisibility = true
		end
	end
end

function UpdateSelfIllum()
	if SelfIllumTimer and SelfIllumTimer < 1000 then
		SelfIllumTimer = SelfIllumTimer + _CScript.S0920048163272665575829650234985703984()
		local selfIllumRatio = 1 - math.min(1, SelfIllumTimer / 1000)^0.125
		local tone = TONEMAP_GetSoftStat() * 100

		_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 3, Vector4(0, 0, 0, tone * 0.1 * selfIllumRatio))

		local pos = _EngineFuncs[285](this.SceneMediaIndex, this.Object).T
		local cam = _EngineFuncs[352](this.World, 10)
		local dist = (cam.T - pos):Norm()
		local ratio = math.min(math.max(0, SelfIllumTimer / 800), 1)
		local radius = 15 * ratio^0.16666666666666666
		local r2 = radius^2
		local d = r2 / dist
		local ra2 = r2 - d^2

		if ra2 >= 0 then
			local ra = math.sqrt(ra2)
			local da = dist - d
			pos.w = 50 * ra / da
			local color = Vector4(1, 1, 1, 0.8)
			color.w = color.w * 1 - ratio

			Draw2DSprite(pos, GrabCircle, color, true)
		end
	end
end

function IdleEnter()
	SetIsGrabbable(true)
end

function IdleUpdate()
	return
end

function IdleExit()
	SetIsGrabbable(false)
end

function LaunchedEnter()
	if IsMaster() then
		NET_SetMasterPrio(10)

		NetProxy.LaunchTime = _CScript.S06610442268839753174928102349857039842()
		NetProxy.LaunchSpeed = _FFILocalFuncs[65](this.MotionID):Norm()
	end

	StartTrail(Trail)

	LauchTimer = 0

	if IsMaster() then
		UpdateContactDetections()
	end

	_EngineFuncs[212](this.MotionID, false)

	local mat = _FFILocalFuncs[78](this.MotionID)

	_CScript.S09070326096332005113306202349857039842514(this.SpecialSndID, mat.T, Vector4(1))
	_CScript.S089911207579056319704596023498570(this.SpecialSndID, "Play_Wea_Slingshot_GrenadeBeep")
end

function LaunchedUpdate()
	local myMat = _FFILocalFuncs[78](this.MotionID)

	if IsMaster() then
		NET_SetMasterPrio(10)

		DetectionRadius = _CScript.S026414473385570074520150023498(this.StartDetectionRadius, this.EndDetectionRadius, math.min(math.max(0, LauchTimer / this.DetectionRadiusGrowTime), 1))
		LauchTimer = LauchTimer + _CScript.S0920048163272665575829650234985703984()

		LaunchArePlayersInDetectionAreaOfMotionBody(this.MotionID, DetectionRadius, NetProxy.Owner)
		UpdateContactDetections()

		TimerLeftAfterLaunch = TimerLeftAfterLaunch - _CScript.S0920048163272665575829650234985703984()
		local timeElapsed = _CScript.S06610442268839753174928102349857039842() - NetProxy.LaunchTime
		local dist = timeElapsed / 1000 * NetProxy.LaunchSpeed

		if TimerLeftAfterLaunch <= 0 or dist >= 100 * this.DistBeforeExplode then
			LaunchExplode()
		end
	end

	local myVelocity = _FFILocalFuncs[65](this.MotionID)
	local dir = nil

	if myVelocity:Norm() > 0 then
		dir = myVelocity:Normalize(true)
	else
		dir = Vector4(1)
	end

	_CScript.S09070326096332005113306202349857039842514(this.SpecialSndID, myMat.T, dir)
end

function UpdateContactDetections()
	if IsMaster() then
		local myMatrix = _FFILocalFuncs[78](this.MotionID)
		local myVelocity = _FFILocalFuncs[65](this.MotionID)
		local dir = myVelocity:Normalize(true)
		local speed = myVelocity:Norm()
		local dt = _CScript.S0920048163272665575829650234985703984() * 0.001
		local motionCollisionQuery = nil
		local replaceOnContactToExplode = false

		if speed <= 0 then
			motionCollisionQuery = _FFILocalFuncs[47](myMatrix.T, this.CollisionDetectionRadius, 1000, 4294967295.0, 1073741824)
		else
			motionCollisionQuery = _FFILocalFuncs[54](myMatrix.T, dir, speed * dt, this.CollisionDetectionRadius, 1000, 4294967295.0, 1073741824)
			replaceOnContactToExplode = true
		end

		local motionRayCastResults = _EngineFuncs[182]()[motionCollisionQuery]

		if motionRayCastResults ~= nil then
			local motionRayCastResultsNumber = #motionRayCastResults

			if motionRayCastResultsNumber > 0 then
				local hasOneTriggeringDetectionPosition, triggeringMotion = nil

				for _, motionCollisionReport in pairs(motionRayCastResults) do
					hasOneTriggeringDetectionPosition = motionCollisionReport.HitPoint + motionCollisionReport.Normal * 10

					for _, nonTriggeringMotionID in pairs(NonTriggeringMotionIDs) do
						if nonTriggeringMotionID == motionCollisionReport.MediaIndex then
							hasOneTriggeringDetectionPosition = nil

							break
						end
					end

					if hasOneTriggeringDetectionPosition then
						triggeringMotion = motionCollisionReport.MediaIndex

						break
					end
				end

				if hasOneTriggeringDetectionPosition then
					if replaceOnContactToExplode then
						_CScript.S06081242284398273149606002349857039842(this.MotionID, hasOneTriggeringDetectionPosition)
						_CScript.S06021366987231127570825502349857039842514632(this.MotionID, Vector4(0))
					end

					_EngineFuncs[349]("contact Explosion due to ", _FFILocalFuncs[80](triggeringMotion))
					ExplodeDirectly()
				end
			end
		end
	end
end

function LaunchedExit()
	StopTrail(Trail)
	_EngineFuncs[212](this.MotionID, true)
	_CScript.S089911207579056319704596023498570(this.SpecialSndID, "Stop_Wea_Slingshot_GrenadeBeep")
end

function WaitBeforeExplodeEnter()
	SetIsDestroyableOnDamage(false)

	if ShotDetectMotion then
		_CScript.S0519022455702650213672750234985703984(ShotDetectMotion)

		ShotDetectMotion = nil
	end
end

function WaitBeforeExplodeUpdate()
	if IsMaster() then
		NET_SetMasterPrio(10)

		if TimeToExplode <= 0 then
			SetState_Wrapper("Main", "Exploding")
		end

		TimeToExplode = TimeToExplode - _CScript.S0920048163272665575829650234985703984()
	end
end

function ExplodingEnter()
	if IsMaster() then
		NET_SetMasterPrio(10)
	end

	if ShotDetectMotion then
		_CScript.S0519022455702650213672750234985703984(ShotDetectMotion)

		ShotDetectMotion = nil
	end

	TimerBeforeDestruction = 1000

	SetIsDestroyableOnDamage(false)
	_EngineFuncs[212](this.MotionID, false)

	if IsMaster() then
		GRENADE_LogOut("Hide ")
		NET_HideMe(true)

		local rocketMat = _FFILocalFuncs[78](this.MotionID)

		if rocketMat.T == Vector4(0, 0, 0, 1) then
			_EngineFuncs[351]("[GPP]A grenade exploded at world origin(may be strange, JIRA:VR-3603)")
		end

		local infosForDamages = {}

		if NetProxy.PositionOfActivation then
			infosForDamages.PositionOfShot = NetProxy.PositionOfActivation
		end

		DoFireworkExplosion(rocketMat, this.CenterExplosionRadius, this.ExplosionRadius, this.MinDmg, this.MaxDmg, this.DmgPow, nil, nil, infosForDamages)
	end
end

function ExplodingUpdate()
	if IsMaster() then
		NET_SetMasterPrio(10)
	end

	TimerBeforeDestruction = TimerBeforeDestruction - _CScript.S0920048163272665575829650234985703984()

	if TimerBeforeDestruction <= 0 then
		GRENADE_LogOut(" destroyed itself(explosion)")
		_EngineFuncs[359](this.World, "WORLD_AI_RegisterDestroy", this.SceneId)
	end
end

function LaunchExplode()
	SetState_Wrapper("Main", "WaitBeforeExplode")
end

function ExplodeDirectly()
	SetState_Wrapper("Main", "Exploding")
end

function Defuse()
	SetState_Wrapper("Main", "Idle")
	InitTimers()

	NetProxy.Owner = nil

	_EngineFuncs[359](LaunchedBy, "UnregisterLaunchedObjectByLua", this.LUAMediaIndex)
end

function Hide()
	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)

	IsVisible = false
end

function Show()
	_CScript.S059506694240800257508524023498570398425(this.MotionID, true)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Slingshot_Ammunition_Fx")

	SelfIllumTimer = 0
	FlashTone = math.max(0.15, 150 * _EngineFuncs[352](this.World, 11))
	IsVisible = true
end

function SetOwner(owner)
	NetProxy.Owner = owner or false
	LBW_PlayerID = owner

	if owner then
		setTeamColorFromPlayer(owner)
	end

	IsLocalyGrabbable = owner and PID_IsMaster(owner) or false
end

function SetSlingshot(weaponID, owner, motionID, slingshotLUA, spawnLocalMat, isInHand)
	if isInHand then
		SetOwner(owner)
	end

	SlingshotMotionID = motionID
	SlingshotLUA = slingshotLUA

	RegisterDeathCB(SlingshotLUA, "OnSlingshotIsDestroyed")

	SlingshotSpawnLocalMat = spawnLocalMat
	this.WeaponID = weaponID

	if isInHand then
		SwitchLightOn(true)
	end
end

function SwitchLightOn(isOn)
	if isOn then
		switchTeamColorIllum(true)
	else
		switchTeamColorIllum(false)
	end
end

function OnShootEnter(owner, position, velocity)
	_CScript.S06021366987231127570825502349857039842514632(this.MotionID, velocity)

	if ShotDetectMotion then
		_CScript.S059506694240800257508524023498570398425(ShotDetectMotion, true)
	end

	SetOwner(owner)

	if IsMaster() then
		NetProxy.PositionOfActivation = _FFILocalFuncs[79](this.MotionID)
	end

	NonTriggeringMotionIDs = _EngineFuncs[357](SlingshotLUA, "GetProjectileNonExplosionTriggerableMotionIDs")

	if SlingshotMotionID then
		_CScript.S0467118910236047093347400234985703984251463252784819949(SlingshotMotionID, this.MotionID)
	end

	for _, motionPart in pairs(NonTriggeringMotionIDs) do
		if _CScript.S056312136831578213000559023498570398(motionPart) then
			_CScript.S0467118910236047093347400234985703984251463252784819949(motionPart, this.MotionID)
		end
	end

	SetIsDestroyableOnDamage(true)
	SetState_Wrapper("Main", "Launched")
	GRENADE_LogOut(" is Launched")
	RemoveHelper(true)
end

function OnSlingshotIsDestroyed(lua)
	SlingshotMotionID = motionID
	SlingshotLUA = slingshotLUA
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandJustGrab(hand, playerLUA)
	GRENADE_LogOut("OnHandJustGrab")

	IsInHand = true
	Hand = hand
	PlayerLUA = playerLUA

	_EngineFuncs[356](SlingshotLUA, "OnGrenadeJustGrabbed", _CScript.S03770792633994897650922102349857039842514())
end

function OnHandGrabbed(hand, constraints, motionHand, playerId, tryingToGrab)
	if tryingToGrab and not IsGrabForbidden() and not DetachForGrab then
		DetachForGrab = true

		GRENADE_LogOut("DetachForGrab")
	end

	if SlingshotMotionID then
		if tryingToGrab and not HasExcludedSlignshot then
			_CScript.S0467118910236047093347400234985703984251463252784819949(SlingshotMotionID, this.MotionID)

			HasExcludedSlignshot = true
		elseif not tryingToGrab and HasExcludedSlignshot then
			_CScript.S0580085314937125031859100234985703984251463252784819949573(SlingshotMotionID, this.MotionID)

			HasExcludedSlignshot = false
		end
	end

	NET_SetMasterPrio(10)
end

function OnHandUngrab(hand, constraints, motionHand)
	DetachForGrab = false

	GRENADE_LogOut("not DetachForGrab")

	IsInHand = false
	Hand = nil
	PlayerLUA = nil

	if SlingshotLUA then
		_EngineFuncs[356](SlingshotLUA, "OnGrenadeUngrab", _CScript.S03770792633994897650922102349857039842514())
	end
end

function ParamsFor2ndHandGrab()
	return {
		isGrenade = true,
		rot = 0,
		lposShoot = Vector4(0, 0, 20),
		lposIdle = Vector4(0, 0, 20)
	}
end

function DoAbsrobRebound()
	return true
end

function OnDamage(damageInfos, isNet)
	GRENADE_LogOut("Grenade took damage: ", damageInfos)

	if IsMaster() and not IsDestroyableOnDamage then
		_EngineFuncs[346]("[GPP]The grenade has been shot while not destroyable")

		return
	end
end

function SphereVolume(radius)
	return 1.3333333333333333 * math.pi * radius^2
end

function AddHelper(text)
	local currentAlpha = Helper and Helper.currentAlpha or 0
	Helper = {
		TargetAlpha = 1,
		CurrentAlpha = currentAlpha,
		Text = text
	}
end

function RemoveHelper(isInstantaneous)
	if Helper then
		if isInstantaneous then
			Helper = nil
		else
			Helper.TargetAlpha = 0
		end
	end
end

local function GetDistFromCamera(pos)
	local cam = _EngineFuncs[352](this.World, 10)

	return (cam.T - pos):Norm()
end

function DrawHelper(mat)
	if Helper then
		local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local s = 0.8^dtfactor
		Helper.CurrentAlpha = Helper.CurrentAlpha * s + Helper.TargetAlpha * (1 - s)

		if IsVisible and not IsInHand then
			local pos = mat.T
			pos.w = 2
			local alpha = Helper.CurrentAlpha
			local s = math.sin(_CScript.S09231836102136961342571202349857039() * 1 * math.pi / 1000)
			alpha = alpha * (math.abs(s) * 0.5 + 0.5)
			local color = Vector4(1, 1, 1, alpha)

			Draw2DText(pos, Helper.Text, color, false, Vector4(0, 60, 0, 0), GrabMeFont)
		end
	end
end

function UpdateNetProxy()
	if TimeToExplode ~= NetProxy.TimeToExplode then
		NetProxy.TimeToExplode = TimeToExplode
	end

	if TimerLeftAfterLaunch ~= NetProxy.TimerLeftAfterLaunch then
		NetProxy.TimerLeftAfterLaunch = TimerLeftAfterLaunch
	end
end

function OnReceiveData()
	if NetProxy.TimeToExplode ~= TimeToExplode then
		TimeToExplode = NetProxy.TimeToExplode
	end

	if NetProxy.TimerLeftAfterLaunch ~= TimerLeftAfterLaunch then
		TimerLeftAfterLaunch = NetProxy.TimerLeftAfterLaunch
	end

	if this.WeaponID ~= NetProxy.WeaponID then
		this.WeaponID = NetProxy.WeaponID or this.WeaponID
	end
end

function EnableShootOnce()
	_EngineFuncs[356](SlingshotLUA, "EnableShootOnce")
end

function DisableShootOnce()
	_EngineFuncs[356](SlingshotLUA, "DisableShootOnce")
end

function IsArmoryWatchForbidden()
	return true
end
