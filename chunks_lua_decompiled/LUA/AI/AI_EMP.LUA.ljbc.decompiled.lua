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
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_FX.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_COOLDOWN.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")
dofile(".\\LUA\\AI\\LIB_SIMPLEANIM.LUA")
dofile(".\\LUA\\AI\\LIB_SCREEN.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")

local HoloObjectFbxIndex, HoloObjectCenterFbxIndex, HoloObjectScale, HoloObjectLocalMatrix, HoloObjectSize, PulseDelay, PulseStartMat, PulseRadiusThisFrame, CurrentHandSide = nil
MANHUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_POINTERRAY = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_POINTERRAY.LUA")

local function GetMyMatrix()
	return _EngineFuncs[285](this.SceneMediaIndex, this.Object)
end

function OnEquipmentPulseEnter(params)
	if this.NetID and _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[156](-1, this.NetID, "EQUIPMENT_ForceActivate", {
			ProjectileMatrix = ProjectileMatrix
		})
	end

	if params and params.ProjectileMatrix then
		ProjectileMatrix = params.ProjectileMatrix
	end

	LaunchProjectile()
end

function OnEquipmentPulseUpdate()
	return PulseLifetime - PulseDelay < 100
end

function OnEquipmentPulseExit()
	return
end

function PreloadAI(object)
	this = object
	HoloObjectFbxIndex = MEDIA_Preload(this.HoloObjectFbx .. "[Holograph" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")
	HoloObjectCenterFbxIndex = MEDIA_Preload(this.HoloObjectFbx .. "[HolographCenter" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")
	PulseCurveMediaIndex = MEDIA_Preload(this.PulseCurvePath)

	PreloadWeaponLib()
	PreloadScreen()

	return MediasToPreload
end

function InitAI(object)
	this = object

	LIB_Init()

	this.PointerHitRange = this.PointerHitRange or 50
	this.ImpactRadiusScale = this.ImpactRadiusScale or 2.5
	this.ImpactDuration = this.ImpactUp + this.ImpactIdle + this.ImpactDown

	InitEquipmentLib()
	initTeamColor(this.TeamColorNodes or {})
	InitPercentageScreen(100, 1, 100)
	_EngineFuncs[180](this.MotionID, true)

	PulseDelay = 0

	EQUIPMENT_Setup(OnEquipmentPulseEnter, OnEquipmentPulseUpdate, OnEquipmentPulseExit, this.CooldownTimer)
	SANIM_SetupAnimSetting("Idle", "Activating", false, 0.25)
	SANIM_SetupAnimSetting("Active", "Activating", true, 0.05)
	SANIM_SetupAnimSetting("IdleLoop", "IdleLoop", false, 1.5)

	LazerPointerID = _EngineFuncs[272](this.SceneMediaIndex, "LaserPoint")
	PointerRay = _EngineFuncs[359](MAN_POINTERRAY, "getNewRay", 0.2, this.PointerHitRange, Vector4(0, 0, 1) * 0.25, Vector4(0, 0, 1) * 0.1, 5, 1, {
		this.MotionID
	}, this.PointerHitRange, this.SceneMediaIndex, LazerPointerID, _FFILocalFuncs[145](Vector4(0, -1, 0), Vector4(0, 0, 1), Vector4(0, 55, 0)))
	ProjectileAnchorBoneID = _EngineFuncs[272](this.SceneMediaIndex, "EMPPOINT")
	ProjectileState = 0
	CollisionTimestamp = nil
	ProjectileRadiusScale = 0
	AlreadyEMPedPlayer = {}

	_EngineFuncs[286](HoloObjectFbxIndex, Matrix())
	_EngineFuncs[286](HoloObjectCenterFbxIndex, Matrix())

	PulseCurveIDX = _CScript.S0051030082172959935313410234985703(PulseCurveMediaIndex, this.PulseCurveName)
	PulseCurveScale = _FFILocalFuncs[18](PulseCurveMediaIndex, PulseCurveIDX)
	PulseLifetime = this.PulseLifetime
	PulseRadius = this.PulseRadius

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](180, "UpdateDisplayAI", 1)
	OnLuaEnd(function ()
		StopProjectile(false)

		if PointerRay then
			_EngineFuncs[356](MAN_POINTERRAY, "freeRay", PointerRay)
		end
	end)
end

function AmIEmptyOfAmmo()
	return false
end

function EaseInCubic(t, b, c, d)
	return c * math.pow(t / d, 3) + b
end

function EaseOutCubic(t, b, c, d)
	return c * (math.pow(t / d - 1, 3) + 1) + b
end

function EaseOnePulse(t, v1, v2, v3, duration, v2time, v2duration)
	v2duration = v2duration or 0
	duration = duration + v2duration

	if t < v2time then
		return EaseOutCubic(t, v1, v2 - v1, v2time)
	end

	local v2timeEnd = v2time + v2duration

	if t < v2timeEnd then
		return v2
	end

	return EaseInCubic(t - v2timeEnd, v2, v3 - v2, duration - v2timeEnd)
end

function SetProjectileState(state)
	if ProjectileState ~= state then
		if ProjectileState == 3 then
			CollisionTimestamp = nil
		elseif ProjectileState == 2 then
			ProjectileRadiusScale = 0
			JustLaunched = nil
		end

		if state == 1 then
			PulseRadiusThisFrame = 0
			AlreadyEMPedPlayer = {}
		elseif state == 0 then
			PulseRadiusThisFrame = 0
			AlreadyEMPedPlayer = {}
		elseif state == 2 then
			ProjectileRadiusScale = 1
			PulseRadiusThisFrame = 0
			AlreadyEMPedPlayer = {}
			JustLaunched = true
		elseif state == 3 then
			CollisionTimestamp = _CScript.S09231836102136961342571202349857039()
		end

		ProjectileState = state
	end
end

function UpdateProjectileState(dt)
	local dtfactor = dt * 90 / 1000

	if ProjectileState == 0 then
		if ProjectileRadiusScale > 0 then
			ProjectileRadiusScale = ProjectileRadiusScale * 0.95^dtfactor

			if ProjectileRadiusScale < 0.001 then
				ProjectileRadiusScale = 0
			end
		end

		if EQUIPMENT_GetState() == "Idle" then
			SetProjectileState(1)
		end
	elseif ProjectileState == 3 then
		local collisionTime = _CScript.S09231836102136961342571202349857039() - CollisionTimestamp

		if collisionTime < this.ImpactDuration then
			local t = 1

			if collisionTime < this.ImpactUp then
				t = collisionTime / this.ImpactUp
			elseif collisionTime > this.ImpactUp + this.ImpactIdle then
				t = (this.ImpactDuration - collisionTime) / this.ImpactDown
			end

			ProjectileRadiusScale = (this.ImpactRadiusScale - 1) * (math.pow(t - 1, 3) + 1) + 1
		else
			ProjectileRadiusScale = 0

			SetProjectileState(0)
		end
	elseif ProjectileState == 1 then
		if ProjectileRadiusScale < 1 then
			ProjectileRadiusScale = _CScript.S026414473385570074520150023498(1, ProjectileRadiusScale, 0.99^dtfactor)

			if ProjectileRadiusScale > 0.999 then
				ProjectileRadiusScale = 1
			end
		end

		if EQUIPMENT_GetState() ~= "Idle" then
			SetProjectileState(0)
		end
	elseif ProjectileState == 2 and ProjectileRadiusScale < 1 then
		ProjectileRadiusScale = _CScript.S026414473385570074520150023498(1, ProjectileRadiusScale, 0.99^dtfactor)

		if ProjectileRadiusScale > 0.999 then
			ProjectileRadiusScale = 1
		end
	end
end

function UpdateAI()
	local lastDt = _CScript.S0920048163272665575829650234985703984()

	if EQUIPMENT_GetState() == "Idle" and SANIM_GetCurrentAnim(0) == nil then
		SANIM_PlayAnimSetting(0, "IdleLoop")
	end

	IsNetMaster = not this.NetID or _CScript.S06640856874094908125333102349857039842(this.NetID)

	if not IsNetMaster then
		DeadReconing()
	end

	LIB_Update()
	UpdateEquipmentLib()

	if CurrentTriggerPos then
		local animIndex = SANIM_GetAnimIndexByName("AddTrigger")
		local animDuration = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, animIndex)

		_FFILocalFuncs[222](this.SceneMediaIndex, animIndex, 0, CurrentTriggerPos * animDuration + 1, 0)
	end

	updateTeamColorIllum()

	local cooldownRatio = 1

	if CurrentState.Main == "Cooldown" then
		cooldownRatio = COOLDOWN_GetElapsedRatio()
	elseif CurrentState.Main == "Active" then
		cooldownRatio = 0
	end

	SetWantedCircleRatio(cooldownRatio)
	SetWantedLoadedAmmo(cooldownRatio * 100)
	UpdateScreen()
	UpdateProjectileState(lastDt)
	ImpactAnalysis()
	UpdateProjectile()
end

function UpdatePostMotion()
	LIB_UpdatePostMotion()
	UpdateProjectilePostMotion()
end

function UpdateDisplayAI()
	_EngineFuncs[286](this.SceneMediaIndex)

	MyMatrix = GetMyMatrix()

	_CScript.S09070326096332005113306202349857039842514(this.SndID, MyMatrix.T, MyMatrix.I)

	local isLaunched = ProjectileState == 2 or ProjectileState == 3

	if not isLaunched then
		ProjectileMatrix = MyMatrix:Clone()
		ProjectileMatrix.T = _EngineFuncs[285](this.SceneMediaIndex, ProjectileAnchorBoneID).T
	end

	if ProjectileRadiusScale > 0 then
		if isLaunched then
			local holoMatrix = ProjectileMatrix * math.max(PulseRadiusThisFrame, 0.001) * ProjectileRadiusScale * 2 * 0.01

			_EngineFuncs[286](HoloObjectCenterFbxIndex, holoMatrix)
			_EngineFuncs[286](HoloObjectFbxIndex, holoMatrix)

			local tone = TONEMAP_GetFixedStat()

			AddFBXToScene_VolumetricFog(HoloObjectCenterFbxIndex, Vector4(0.05, 0.05, 1, 0) * tone * 0.005)
			AddFBXToScene_Electric(HoloObjectFbxIndex, 0.5, 1.5 * ProjectileRadiusScale, nil, 1)
		else
			local holoMatrix = ProjectileMatrix * ProjectileRadiusScale * 7.5 * 2 * 0.01
			local pulseScale = (math.sin(_CScript.S09231836102136961342571202349857039() * 0.001 * math.pi * 2) + 1) * 0.5
			local sphereScale = 0.8 + 0.2 * pulseScale

			_EngineFuncs[286](HoloObjectCenterFbxIndex, holoMatrix * sphereScale)
			_EngineFuncs[286](HoloObjectFbxIndex, holoMatrix * sphereScale)

			local tone = TONEMAP_GetFixedStat()

			AddFBXToScene_VolumetricFog(HoloObjectCenterFbxIndex, Vector4(0, 0, 1, 1) * tone * (0.25 + pulseScale * 0.25))
			AddFBXToScene_Electric(HoloObjectFbxIndex, 0.5, 2, nil, 2)
		end
	end

	local shouldPointerRayBeOn = EQUIPMENT_GetState() == "Idle"

	if shouldPointerRayBeOn ~= IsPointerRayOn then
		IsPointerRayOn = shouldPointerRayBeOn

		_EngineFuncs[356](MAN_POINTERRAY, "overrideRayParams", PointerRay, {
			enabled = IsPointerRayOn
		})
	end
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnSlotAttach(slot, playerLua)
	SetOwnerLua(playerLua)
end

function OnHandJustGrab(hand, playerLUA)
	SetOwnerLua(playerLUA)

	NetProxy.IsGrabbed = true
	CurrentHandSide = hand

	setTeamColorFromPlayer(GetOwner())
	switchTeamColorIllum(true)
	ToggleScreen(true)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Emp_Grab")
end

function OnHandGrabbed(hand, _, _, playerID, tryingtograb, trigpos, inputParams)
	NET_SetMasterPrio(10)

	CurrentHandSide = hand
	CurrentTriggerPos = trigpos

	if INPUT_IsButtonJustPressed(hand, 8, inputParams) then
		local success = EQUIPMENT_TryToActive()

		if not success then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Emp_Unavailable")
			LBW_LaunchShakeHand(hand)
		end
	end
end

function OnHandUngrab(hand, constraint, motionHand)
	NetProxy.IsGrabbed = false

	ToggleScreen(false)
	switchTeamColorIllum(false)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Emp_Release")

	CurrentTriggerPos = nil
end

function OnDisablingChanged(disabled)
	switchTeamColorIllum(not disabled)
end

function LaunchProjectile()
	if PulseDelay <= 0 then
		this.ProjectileSndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039() .. "Projectile")

		_CScript.S09070326096332005113306202349857039842514(this.ProjectileSndID, ProjectileMatrix.T, ProjectileMatrix.I)
		_CScript.S089911207579056319704596023498570(this.ProjectileSndID, _CScript.S06640856874094908125333102349857039842(this.NetID) and "Play_Wea_Emp_Activation" or "Play_Wea_Emp_3dPlayer_Activation")

		PulseDelay = PulseLifetime
		PulseStartMat = ProjectileMatrix:Clone()
		local linearVelocity = nil

		if this.PulseDisplacementSpeedCmBySec then
			linearVelocity = ProjectileMatrix.K:Normalize(true) * this.PulseDisplacementSpeedCmBySec * 0.001
		end

		if IsNetMaster and linearVelocity then
			ProjectileMotionID = _EngineFuncs[203](ProjectileMatrix.T - ProjectileMatrix.K:Normalize(true) * 15, 10)

			_CScript.S0600028349704561422736850234985703984251463(ProjectileMotionID, 0)
			_CScript.S06021366987231127570825502349857039842514632(ProjectileMotionID, linearVelocity * 1000)
			_FFILocalFuncs[70](ProjectileMotionID, true)
			_EngineFuncs[212](ProjectileMotionID, false)

			local myPlayer = _EngineFuncs[357](MAN_PLAYER_INFO, "GetValidPlayer", GetOwner())

			if myPlayer ~= nil and myPlayer.lua ~= nil then
				local excludedMotionIds = _EngineFuncs[357](myPlayer.lua, "GetAllConnectedMotionIDs")

				for k, v in pairs(excludedMotionIds) do
					if _CScript.S056312136831578213000559023498570398(v) then
						_CScript.S0467118910236047093347400234985703984251463252784819949(ProjectileMotionID, v)
					end
				end
			end
		end

		ProjectileLinearVelocity = linearVelocity

		SetProjectileState(2)
	end
end

function UpdateProjectile()
	if ProjectileState == 2 or ProjectileState == 3 then
		local isLaunched = false
		local pulseRadiusThisFrame = PulseRadiusThisFrame
		local projectileMatrix = ProjectileMatrix:Clone()
		local radius = pulseRadiusThisFrame * ProjectileRadiusScale
		local speed = 0
		local dir = nil

		if PulseDelay > 0 then
			isLaunched = true
			pulseRadiusThisFrame = PulseRadius * _CScript.S0050096819043057966993260234985703(PulseCurveMediaIndex, PulseCurveIDX, math.max(1 - PulseDelay / PulseLifetime, 0))
			radius = pulseRadiusThisFrame * ProjectileRadiusScale
			projectileMatrix.T = PulseStartMat.T:Clone()

			if ProjectileLinearVelocity then
				projectileMatrix.T = projectileMatrix.T + ProjectileLinearVelocity * (PulseLifetime - PulseDelay)
				speed = ProjectileLinearVelocity:Norm()
				direction = ProjectileLinearVelocity:Normalize(true)
			end
		end

		local hasCollision = false

		if IsNetMaster and pulseRadiusThisFrame > 0 then
			local myPlayer = _EngineFuncs[357](MAN_PLAYER_INFO, "GetValidPlayer", GetOwner())

			if myPlayer ~= nil and myPlayer.lua ~= nil then
				if speed > 0 and direction then
					CollisionQuery = {
						Origin = projectileMatrix.T:Clone(),
						Query = _FFILocalFuncs[55](projectileMatrix.T, direction, speed * _CScript.S0920048163272665575829650234985703984(), radius, 512, 4)
					}
				else
					CollisionQuery = {
						Origin = projectileMatrix.T:Clone(),
						Query = _FFILocalFuncs[46](projectileMatrix.T, radius, 512, 4)
					}
				end
			end

			if not hasCollision and isLaunched and ProjectileMotionID then
				local collisionInfos = _EngineFuncs[213](ProjectileMotionID)

				if #collisionInfos > 0 then
					hasCollision = true
				end
			end
		end

		if this.ProjectileSndID then
			local playerMat = _EngineFuncs[352](this.World, 4) or Matrix()
			local posDiff = playerMat.T - projectileMatrix.T
			local distance = math.max(posDiff:Norm() - radius, 0)

			if _CScript.S0993150753276578927074420234985(posDiff, PulseStartMat.K) < 0 then
				distance = -distance
			end

			_CScript.S09070326096332005113306202349857039842514(this.ProjectileSndID, projectileMatrix.T, projectileMatrix.I)
			_CScript.S090802837791674067141196023498570398(this.ProjectileSndID, "RTPC_Emp_Distance_Player", distance * 0.01)
		end

		ProjectileMatrix = projectileMatrix
		PulseRadiusThisFrame = pulseRadiusThisFrame

		if isLaunched then
			local newDelay = JustLaunched and PulseDelay or PulseDelay - _CScript.S0920048163272665575829650234985703984()

			if newDelay > 0 and not hasCollision then
				PulseDelay = newDelay
			else
				StopProjectile(hasCollision)
			end
		end
	end

	JustLaunched = nil
end

function UpdateProjectilePostMotion()
	if CollisionQuery then
		local hasCollision = false
		local results = _EngineFuncs[181]({
			CollisionQuery.Query
		})

		for query, result in pairs(results) do
			local myOwner = GetOwner()

			for _, pulseResult in pairs(result) do
				local affectedLUA = _CScript.S053800167471736753394882023498570(pulseResult.MediaIndex)

				if affectedLUA ~= nil and AlreadyEMPedPlayer[affectedLUA] == nil and ProjectileMatrix and (LUA_IsFlagPresent(affectedLUA, 4) or LUA_IsFlagPresent(affectedLUA, 64)) and (this.IsSelfFireEnabled or myPlayer.lua ~= affectedLUA) then
					local damageDir = pulseResult.HitPoint - CollisionQuery.Origin
					local DamageInfos = {
						HeadshotMultiplicator = 1,
						Type = 10,
						CurrentMotionID = pulseResult.MediaIndex,
						CurrentMotionShape = pulseResult.ShapeIndex,
						Position = pulseResult.HitPoint,
						Normal = pulseResult.Normal,
						SourceNetID = this.NetID,
						Owner = myOwner,
						Incidence = -pulseResult.Normal,
						WeaponID = this.WeaponID
					}

					LBW_SendDamage(affectedLUA, DamageInfos)

					if _EngineFuncs[352](this.World, 48) then
						TRP_ValidTrophy(29)
					end

					AlreadyEMPedPlayer[affectedLUA] = true
					hasCollision = true
				end
			end
		end

		if hasCollision then
			StopProjectile(true)
		end

		CollisionQuery = nil
	end
end

function StopProjectile(hasCollision, fromNet)
	if PulseDelay > 0 then
		if not fromNet then
			_EngineFuncs[156](-1, this.NetID, "StopProjectile", hasCollision, true)
		end

		if hasCollision then
			_CScript.S089911207579056319704596023498570(this.ProjectileSndID, "Play_Wea_Emp_Explode")
			SetProjectileState(3)
		else
			SetProjectileState(0)
		end

		if this.ProjectileSndID then
			if not IsNetMaster then
				_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Emp_3dPlayer_Activation")
			end

			_CScript.S089514360032763546075073023498570398(this.ProjectileSndID)

			this.ProjectileSndID = nil
		end

		PulseDelay = 0

		if ProjectileMotionID then
			_CScript.S0519022455702650213672750234985703984(ProjectileMotionID)

			ProjectileMotionID = nil
		end
	end
end

local CooldownTimer, EnterEffectCallback, UpdateEffectCallback, OwnerLua, OwnerNetID, OwnerPlayerID = nil

function GetOwner()
	return OwnerPlayerID
end

function IsGrabbed()
	return NetProxy.IsGrabbed
end

function SetOwnerLua(ownerLua)
	if OwnerLua ~= ownerLua then
		if OwnerLua then
			OwnerLua = nil
			OwnerNetID = nil
			OwnerPlayerID = nil
			NetProxy.GrabBy = nil
		end

		if ownerLua then
			OwnerLua = ownerLua
			OwnerNetID = LUA_GetNetID(ownerLua)
			OwnerPlayerID = _EngineFuncs[357](ownerLua, "this", "PlayerID")
			NetProxy.GrabBy = OwnerNetID
		end
	end
end

function EQUIPMENT_Setup(enterCallback, updateCallback, exitCallback, cooldownDelay)
	EnterEffectCallback = enterCallback
	UpdateEffectCallback = updateCallback
	ExitEffectCallback = exitCallback
	CooldownTimer = cooldownDelay
end

function EQUIPMENT_GetState()
	return CurrentState.Main
end

function EQUIPMENT_ForceActivate(params)
	if not _CScript.S06640856874094908125333102349857039842(this.NetID) then
		SetState("Main", "Active", params)
	end
end

function EQUIPMENT_TryToActive()
	if CurrentState.Main == "Idle" then
		SetState("Main", "Active")

		return true
	end

	return false
end

function OffEnter()
	return
end

function OffUpdate()
	if NetProxy.GrabBy ~= nil and not DISABLINGWP_IsDisabled() then
		if COOLDOWN_IsInCooldown() then
			SetState("Main", "Cooldown")
		else
			SetState("Main", "Idle")
		end
	end
end

function IdleEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Emp_Tesla_Idle")
	SANIM_PlayAnimSetting(0, "Idle")
end

function IdleExit()
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Emp_Tesla_Idle")
end

function IdleUpdate()
	if NetProxy.GrabBy == nil or DISABLINGWP_IsDisabled() then
		SetState("Main", "Off")
	end
end

function ActiveEnter(params)
	SANIM_PlayAnimSetting(0, "Active")

	if EnterEffectCallback then
		EnterEffectCallback(params)
	end

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[356](MANHUD, "NotifyEquipmentActivated", _CScript.S04490185084381500306389702349857039(), true)
	end
end

function ActiveExit()
	if ExitEffectCallback then
		ExitEffectCallback()
	end

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[356](MANHUD, "NotifyEquipmentActivated", _CScript.S04490185084381500306389702349857039(), false)
	end
end

function ActiveUpdate()
	if not UpdateEffectCallback or UpdateEffectCallback() == false then
		COOLDOWN_Start(CooldownTimer or 0)
	end

	if COOLDOWN_IsInCooldown() then
		SetState("Main", "Cooldown")
	end
end

function CooldownEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Emp_Loading")
end

function CooldownExit()
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Emp_Loading")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Emp_Loading_End")

	if NetProxy.IsGrabbed then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Emp_Available")
	end
end

function CooldownUpdate()
	if not COOLDOWN_IsInCooldown() then
		if NetProxy.GrabBy == nil or DISABLINGWP_IsDisabled() then
			SetState("Main", "Off")
		else
			SetState("Main", "Idle")
		end
	end
end

function InitEquipmentLib()
	SetState("Main", "Off")
end

function UpdateEquipmentLib()
	if NetProxy and NetProxy.GrabBy ~= OwnerNetID then
		if NetProxy.GrabBy then
			local ownerLua = _EngineFuncs[162](NetProxy.GrabBy)

			if ownerLua then
				SetOwnerLua(ownerLua)
			end
		else
			SetOwnerLua(nil)
		end
	end

	StateUpdate.Main()
end
