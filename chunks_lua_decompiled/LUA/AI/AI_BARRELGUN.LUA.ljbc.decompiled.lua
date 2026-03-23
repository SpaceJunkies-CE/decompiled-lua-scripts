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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_RAY.LUA")
dofile(".\\LUA\\AI\\LIB_FARPULSE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_ANIMATION.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")
dofile(".\\LUA\\AI\\LIB_SCREEN.LUA")
dofile(".\\LUA\\AI\\LIB_MUZZLE.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")
dofile(".\\LUA\\AI\\LIB_VISOR.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
math.randomseed(_CScript.S09231836102136961342571202349857039())

PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function SetStateWrapper(...)
	_EngineFuncs[349]("[Barrelgun] SetState ", ...)
	SetState(...)
end

function canEquipOnHand()
	return true
end

local ShotTimer = 0
local InHand, GrabBy = nil
local NextShootSide = 2
local SpeedFactor = 0
local RotatingRatio = 0
local ExpandRatio = 0
local PlayEmptyShot = false

function GetOwner()
	return GrabBy
end

function PreloadAI(object)
	VisorFBX = MEDIA_Preload("./DATA/Assets/Weapons/DoubleBarrel/DBarrel_Screen.FBX[DBScreen" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")

	PreloadScreen("./DATA/Assets/Weapons/DoubleBarrel/LogoDB.png", 80)
	PreloadWeaponLib()

	return MediasToPreload
end

function InitAI(object)
	this = object

	initRayLib(3)
	RayLibSetNoRing()
	SetRayLightRadius(200)
	SetRayNbRebound(3)
	LIB_Init()
	_EngineFuncs[180](this.MotionID, true)

	CanonDummy = _EngineFuncs[272](this.SceneMediaIndex, "CanonDummy")
	ScreenDummy = _EngineFuncs[272](this.SceneMediaIndex, "ScreenDummy")

	InitCanons()

	MaxAmmo = this.AmmoPerLoad or AMMO_PER_LOAD
	InputTrigger = 0
	InputTriggerPressed = false
	InputTriggerJustPressed = false

	InitAmmo()
	InitStates()
	initTeamColor(this.TeamColorNodes)
	InitScreen(LoadedAmmo, this.AmmoToWarn)
	InitRecoil()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_DoubleBarrel_Turn")
	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_DoubleBarrel_RateOfFire", 0)
	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_DoubleBarrel_RotationSpeed", 0)
	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_DoubleBarrel_Ammunition", 100)

	MuzzleTop = SetIsMuzzle(this.SceneMediaIndex, _EngineFuncs[272](this.SceneMediaIndex, "MuzzleFlash_TOP"), Vector4(0.5, 0.5, 1, 1))
	MuzzleBottom = SetIsMuzzle(this.SceneMediaIndex, _EngineFuncs[272](this.SceneMediaIndex, "MuzzleFlash_BOTTOM"), Vector4(0.5, 0.5, 1, 1))

	DISABLINGWP_SetCallback(OnDisablingChanged)
	InitMuzzleFx()

	this.ShootRangeNear = this.ShootRangeNear * WeaponRangeRatio
	this.ShootRangeFar = this.ShootRangeFar * WeaponRangeRatio
	this.ShootRangeMax = this.ShootRangeMax * WeaponRangeRatio
end

TRG_MAPPING = {
	[175.0] = "UpdatePostMotion",
	[100.0] = "UpdateAI",
	[180.0] = "UpdateDisplayAI"
}

function InitStates()
	SetStateNetMode()
	SetStateWrapper("GunF", "InSpawnerAnim")
end

function InitCanons()
	UpCanonId = _EngineFuncs[272](this.SceneMediaIndex, this.UpCanonName)
	DownCanonId = _EngineFuncs[272](this.SceneMediaIndex, this.DownCanonName)
end

function InitRecoil()
	RecoilTimerTop = 0
	RecoilTimerBottom = 0
	DoRecoilTop = false
	DoRecoilBottom = false
	TimeToDoRecoil = 2 * this.TimeBetweenAutomaticShot
end

function UpdateAI()
	if not IsMaster() then
		DeadReconing()
	end

	ImpactAnalysis()
	updateTeamColorIllum()
	pulseObject()
	UpdateScreen()
	UpdateMuzzle()
	UpdateProxy()
	LIB_Update()
end

function UpdateDisplayAI()
	LIB_UpdateDisplay()
end

function UpdateProxy()
	if IsMaster() then
		if NetProxy.LoadedAmmo ~= LoadedAmmo then
			NetProxy.LoadedAmmo = LoadedAmmo
		end

		if NetProxy.HandScale ~= HandScale then
			NetProxy.HandScale = HandScale
		end

		if NetProxy.GrabBy ~= GrabBy then
			NetProxy.GrabBy = GrabBy or false
		end
	end
end

function ZeroToNil(value)
	if value == 0 then
		return nil
	else
		return value
	end
end

function UpdatePostMotion()
	ANIM_Update()
	UpdateRecoils()
	StateUpdate.GunF()
	_EngineFuncs[286](this.SceneMediaIndex)
	LIB_UpdatePostMotion()
end

function UpdateRecoils()
	if DoRecoilTop then
		RecoilTimerTop = RecoilTimerTop + _CScript.S0920048163272665575829650234985703984()
		local recoilFactor = 1 - math.min(1, RecoilTimerTop / TimeToDoRecoil)

		AnimAddSet(5, recoilFactor)

		if TimeToDoRecoil < RecoilTimerTop then
			DoRecoilTop = false
			RecoilTimerTop = 0
		end
	else
		AnimAddSet(5, 0)
	end

	if DoRecoilBottom then
		RecoilTimerBottom = RecoilTimerBottom + _CScript.S0920048163272665575829650234985703984()
		local recoilFactor = 1 - math.min(1, RecoilTimerBottom / TimeToDoRecoil)

		AnimAddSet(4, recoilFactor)

		if TimeToDoRecoil < RecoilTimerBottom then
			DoRecoilBottom = false
			RecoilTimerBottom = 0
		end
	else
		AnimAddSet(4, 0)
	end
end

function LaunchRecoilOnTop()
	DoRecoilTop = true
	RecoilTimerTop = 0
end

function LaunchRecoilOnBottom()
	DoRecoilBottom = true
	RecoilTimerBottom = 0
end

function InSpawnerAnimEnter()
	ANIM_Set(0)
	ANIM_SetRatio(0)
	ANIM_SetSpeedFactor(0)
end

function InSpawnerAnimUpdate()
	return
end

function InSpawnerAnimExit()
	return
end

function ExpandEnter()
	ANIM_Set(0)
	ANIM_SetRatio(ExpandRatio)
	ANIM_SetSpeedFactor(2)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_DoubleBarrel_SwapIn")
end

function ExpandUpdate()
	ExpandRatio = ANIM_GetRatio()

	if ANIM_IsFinished() then
		SetStateWrapper("GunF", "Idle")
	end
end

function ExpandExit()
	SpeedFactor = 0
end

function InHandEnter()
	ANIM_Set(1, true, true)

	NetProxy.WantedSpeedRatio = 0

	ANIM_SetRatio(RotatingRatio)
	ANIM_SetSpeedFactor(SpeedFactor)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_DoubleBarrel_SwapIn")
	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_DoubleBarrel_RotationSpeed", SpeedFactor * 100)

	IsJustInHand = true
end

function InHandUpdate()
	if IsMaster() and CurrentHand then
		local sign = CurrentHand == 2 and -1 or 1
		NetProxy.WantedSpeedRatio = (DISABLINGWP_IsDisabled() or InputTriggerPressed and not IsJustInHand) and 0 or sign * InputTrigger
		local pressed = InputTriggerJustPressed

		if pressed then
			if not DISABLINGWP_IsDisabled() and LoadedAmmo ~= 0 then
				SetStateWrapper("GunF", "Gunfiering")
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_DoubleBarrel_EmptyShot")
			end
		end
	end

	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	ExpandRatio = _CScript.S026414473385570074520150023498(0, ExpandRatio, 0.8^dtfactor)

	AnimAddSet(0, ExpandRatio)
	UpdateRotation()

	IsJustInHand = false
end

function UpdateRotation()
	if NetProxy.WantedSpeedRatio then
		local dt = _CScript.S0920048163272665575829650234985703984()
		SpeedFactor = DampIIR(SpeedFactor, NetProxy.WantedSpeedRatio, 500, dt)

		ANIM_SetSpeedFactor(SpeedFactor * 0.5)
		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_DoubleBarrel_RotationSpeed", math.abs(SpeedFactor) * 100)

		RotatingRatio = ANIM_GetRatio()
	end
end

function GunfieringEnter()
	ANIM_Set(1, true, true)
	ANIM_SetRatio(RotatingRatio)
	ANIM_SetSpeedFactor(SpeedFactor)

	NetProxy.ShootBullet = 0

	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_DoubleBarrel_RotationSpeed", SpeedFactor * 100)

	if LoadedAmmo == -1 or LoadedAmmo > 0 then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_DoubleBarrel_Shot")

		PlayEmptyShot = false
	else
		PlayEmptyShot = true
	end
end

function GunfieringUpdate()
	local salveRatio = math.min(NetProxy.ShootBullet / this.BulletSalve, 1)^this.ExpandPow
	ExpandRatio = 0 + math.min(salveRatio, 1) * 1

	AnimAddSet(0, ExpandRatio)

	if IsMaster() then
		local sign = CurrentHand == 2 and -1 or 1
		NetProxy.WantedSpeedRatio = sign * InputTrigger * 4 * (1 - salveRatio)
		local automaticShotTrigger = InputTriggerPressed and ShotTimer <= 0

		if InputTriggerPressed then
			ShotTimer = ShotTimer - _CScript.S0920048163272665575829650234985703984()
		end

		local salvoDone = this.BulletSalveMax <= NetProxy.ShootBullet
		local shotRatioBase = this.TimeBetweenAutomaticShot + salveRatio * (this.TimeBetweenAutomaticShotMax - this.TimeBetweenAutomaticShot)

		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_DoubleBarrel_RateOfFire", 100 * shotRatioBase / this.TimeBetweenAutomaticShotMax)

		if automaticShotTrigger then
			NetProxy.ShootBullet = NetProxy.ShootBullet + 1

			Shot()

			if this.IsAutomatic then
				ShotTimer = shotRatioBase + ShotTimer
			end
		end

		if salvoDone then
			SetStateWrapper("GunF", "SalvoDone")
		elseif not InputTriggerPressed or DISABLINGWP_IsDisabled() then
			SetStateWrapper("GunF", "InHand")
		end
	end

	UpdateRotation()

	if LoadedAmmo ~= -1 and LoadedAmmo <= 0 and LastLoadedAmmo > 0 then
		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_DoubleBarrel_Shot")

		PlayEmptyShot = true
	end

	LastLoadedAmmo = LoadedAmmo
	local ammoRatio = math.min(1, LoadedAmmo / MaxAmmo)

	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_DoubleBarrel_Ammunition", ammoRatio * 100)
end

function GunfieringExit()
	ShotTimer = 0
	MaxAmmo = LoadedAmmo

	if not PlayEmptyShot then
		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_DoubleBarrel_Shot")
	end
end

function SalvoDoneEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_DoubleBarrel_Shot")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_DoubleBarrel_HandGrab")

	local sign = CurrentHand == 2 and -1 or 1
	NetProxy.WantedSpeedRatio = sign * 0
end

function SalvoDoneUpdate()
	if IsMaster() and (not InputTriggerPressed or DISABLINGWP_IsDisabled()) then
		SetStateWrapper("GunF", "InHand")
	end

	AnimAddSet(6, 1)
	UpdateRotation()
end

function IdleEnter()
	ANIM_Set(1, true, true)
	ANIM_SetRatio(RotatingRatio)
	ANIM_SetSpeedFactor(SpeedFactor)
	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_DoubleBarrel_RotationSpeed", SpeedFactor * 100)
end

function IdleUpdate()
	local dt = _CScript.S0920048163272665575829650234985703984()
	SpeedFactor = DampIIR(SpeedFactor, 0, 100, dt)

	ANIM_SetSpeedFactor(SpeedFactor)
	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_DoubleBarrel_RotationSpeed", SpeedFactor * 100)

	RotatingRatio = ANIM_GetRatio()
end

function AnimAddSet(animIndex, factor)
	local time = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, animIndex)

	_FFILocalFuncs[222](this.SceneMediaIndex, animIndex, 0, factor * time + 1, 0)
	_EngineFuncs[286](this.SceneMediaIndex)
end

function getPlayerSpeed()
	return _EngineFuncs[352](LBW_PlayerLUA, 14)
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandJustGrab(hand, playerLUA, playerID)
	GrabBy = playerID
	GrabByTeam = GetPlayerTeam(GrabBy)
	NetProxy.LastGrabBy = GrabBy
	InHand = hand
	NetProxy.GrabbedHand = hand

	SetStateWrapper("GunF", "InHand")
	SetHandScale(playerLUA, hand, this.ScaleFactor)
	SetIsVisible(true)
	setTeamColorFromPlayer(GrabBy)

	return {
		OverrideGrabSound = "Play_Wea_DoubleBarrel_HandGrab"
	}
end

function SetHandScale(playerLUA, hand, handScale)
	HandScale = handScale ~= nil and handScale or 0

	if not playerLUA or not hand then
		_EngineFuncs[351]("[GPP][MORGAN] One of these values is nil: ", playerLUA, hand)
	else
		_EngineFuncs[356](playerLUA, "SetHandScale", hand, handScale)
	end
end

function OnHandGrabbed(hand, _, _, playerID, tryingtograb, trigpos, inputParams)
	NET_SetMasterPrio(10)

	InputTrigger = INPUT_GetTrigger(hand, inputParams)
	InputTriggerPressed = INPUT_IsButtonPressed(hand, 8, inputParams)
	InputTriggerJustPressed = INPUT_IsButtonJustPressed(hand, 8, inputParams)

	AnimAddSet(3, trigpos)

	CurrentHand = hand

	if not tryingtograb and IsInStates("GunF", "Idle") then
		SetStateWrapper("GunF", "InHand")
	end
end

function OnHandUngrab(hand, constraints, motionHand, playerLUA)
	InHand = false
	GrabBy = nil
	InputTrigger = 0
	InputTriggerPressed = false
	InputTriggerJustPressed = false

	SetHandScale(playerLUA, hand)
	SetIsVisible(false)
	SetStateWrapper("GunF", "Expand")
end

function OnDisablingChanged(disabled)
	ToggleScreen(not disabled)
	switchTeamColorIllum(not disabled)
end

function ParamsForHandGrab()
	return {
		rot = -math.pi / 4,
		rotShoot = -math.pi / 3,
		rotIronsight = -math.pi / 3
	}
end

function InitAmmo()
	LoadedAmmo = this.HasInfiniteAmmo and -1 or this.initAmmo
	MaxAmmo = LoadedAmmo
	AmmoInStock = 0
	DamageByBullet = this.DamageByBullet
end

function UseAmmo()
	if LoadedAmmo == -1 then
		return true
	elseif LoadedAmmo > 0 then
		RemoveAmmoInStock(1)

		return true
	else
		return false
	end
end

function GetAmmoInStock()
	return LoadedAmmo
end

function AddAmmoInStock(value)
	if value == -1 or LoadedAmmo == -1 then
		LoadedAmmo = -1
	else
		local ammoToAdd = math.min(this.MaxAmmo - LoadedAmmo, value)

		if ammoToAdd > 0 then
			LoadedAmmo = LoadedAmmo + ammoToAdd

			AddWantedLoadedAmmo(ammoToAdd)
		end
	end

	MaxAmmo = LoadedAmmo
end

function RemoveAmmoInStock(value)
	if LoadedAmmo ~= -1 then
		if value == -1 then
			LoadedAmmo = 0
		else
			local ammoToRemove = math.min(LoadedAmmo, value)

			if ammoToRemove > 0 then
				LoadedAmmo = LoadedAmmo - ammoToRemove

				RemoveWantedLoadedAmmo(ammoToRemove)
			end
		end
	end
end

function SetAmmoInStock(value)
	local ammoToSet = math.min(this.MaxAmmo, value)
	LoadedAmmo = ammoToSet
	MaxAmmo = ammoToSet

	SetWantedLoadedAmmo(ammoToSet)
end

function SetAndAddAmmoInStock(setValue, addValue)
	SetAmmoInStock(setValue)
	AddAmmoInStock(addValue)
end

function TriggerEnemyDetection(owner)
	local motionPosition = _FFILocalFuncs[79](this.MotionID)

	_EngineFuncs[387](240, owner, motionPosition, this.DetectionByShotRadius)
end

ShotLight = true

function InitMuzzleFx()
	MuzzleFbx = {
		[0] = _EngineFuncs[272](this.SceneMediaIndex, "B_DBarrel_UP_Canon"),
		_EngineFuncs[272](this.SceneMediaIndex, "B_DBarrel_DOWN_Canon")
	}
end

function MuzzleFX(muzzleId)
	local fbx = MuzzleFbx[muzzleId]

	AddMuzzle({
		LengthMult = 0.4,
		UseCross = true,
		RadiusMult = 0.325,
		LensFlareIntensity = 1.75,
		Lifetime = 50,
		UseBrake = true,
		ColorCross = Vector4(0.5, 0.5, 1, 1) * 0.5 * 0.3,
		ColorBrake = Vector4(0.5, 0.5, 1, 1) * 0.8 * 0.3,
		SceneBrake = this.SceneMediaIndex,
		SceneCross = this.SceneMediaIndex,
		ObjectBrake = fbx,
		ObjectCross = fbx,
		LensFlareOffset = Vector4(0, 63, 0, 0),
		IsMaster = IsMaster()
	})
end

function Shot(side, owner, isNet)
	local myMat = _FFILocalFuncs[78](this.MotionID)

	if IsMaster() then
		CerberusLogPlayerUseWeapon(myMat.J)
	end

	if not isNet then
		if InHand then
			local inverseMat = _FFILocalFuncs[159](myMat)
			local needShotEffect = false
			local team = GrabByTeam

			if this.SceneMediaIndex == 0 then
				_EngineFuncs[351]("[GPP]DoubleBarrel SCENE_GetGMatrix -> wanted SceneMediaIndex is 0")
			end

			local currentSide = NextShootSide

			if NextShootSide == 2 and UseAmmo() then
				NextShootSide = 1
				local upCanonMat = _EngineFuncs[285](this.SceneMediaIndex, UpCanonId)
				local upCanonLocalMat = upCanonMat * inverseMat

				NeedToCreateRay(this.MotionID, upCanonLocalMat.T, upCanonLocalMat.J, true, DamageByBullet, this.ShootRangeMax, this.RaySpeed, getPlayerSpeed(), team, ShotLight)

				needShotEffect = true

				MuzzleFX(0)
				LaunchRecoilOnTop()
			elseif NextShootSide == 1 and UseAmmo() then
				NextShootSide = 2
				local downCanonMat = _EngineFuncs[285](this.SceneMediaIndex, DownCanonId)
				local downCanonLocalMat = downCanonMat * inverseMat

				NeedToCreateRay(this.MotionID, downCanonLocalMat.T, downCanonLocalMat.J, true, DamageByBullet, this.ShootRangeMax, this.RaySpeed, getPlayerSpeed(), team, ShotLight)

				needShotEffect = true

				MuzzleFX(1)
				LaunchRecoilOnBottom()
			end

			TRACK_Shoot()

			ShotLight = not ShotLight

			if needShotEffect then
				INPUT_RumbleSet(InHand, 10, 15, 0.5)

				local canonDir = Vector4(0, 1, 0, 0)
				local dpos = myMat * canonDir * -this.RecoilTranslation

				_EngineFuncs[384](LBW_PlayerLUA, "SetHandRecoil", InHand, this.RecoilAngle, dpos)
				_EngineFuncs[156](-1, this.NetID, "Shot", currentSide, GetOwner(), true)
			end
		end
	else
		TriggerEnemyDetection(owner)

		if side == 2 then
			MuzzleFX(0)
			LaunchRecoilOnTop()
		elseif side == 1 then
			MuzzleFX(1)
			LaunchRecoilOnBottom()
		end
	end
end

function OnReceiveData()
	if NetProxy.GrabBy and NetProxy.GrabBy ~= GrabBy then
		GrabBy = NetProxy.GrabBy or nil
	end

	if NetProxy.HandScale and NetProxy.HandScale ~= HandScale and GrabBy then
		HandScale = NetProxy.HandScale
		local player = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayer", GrabBy)

		if player then
			SetHandScale(player.lua, NetProxy.GrabbedHand, ZeroToNil(HandScale))
		else
			_EngineFuncs[351]("[GPP] unkown player peer " .. tostring(GrabBy))
		end
	end

	if NetProxy.LoadedAmmo and NetProxy.LoadedAmmo ~= LoadedAmmo then
		LoadedAmmo = NetProxy.LoadedAmmo

		SetAmmoInStock(LoadedAmmo)
	end
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) / (factor + dt)
end
