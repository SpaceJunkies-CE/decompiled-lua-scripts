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
dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_RAY.LUA")
dofile(".\\LUA\\AI\\LIB_FARPULSE.LUA")
dofile(".\\LUA\\AI\\LIB_ANIMATION.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_BRAINLESSPOOL.LUA")
dofile(".\\LUA\\Curve2D.LUA")
dofile(".\\LUA\\AI\\LIB_SCREEN.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")
dofile(".\\LUA\\AI\\LIB_FLEX.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")
dofile(".\\LUA\\AI\\LIB_MUZZLE.LUA")
dofile(".\\LUA\\AI\\LIB_VISOR.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function SetIsOnSentry(value)
	this.IsOnSentry = value
end

function IsRotateAllowed()
	return this.IsOnSentry
end

function GetOwner()
	return NetProxy.GrabBy
end

function PreloadAI(object)
	CameraLua = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")
	TEXTSCREEN_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_TEXTSCREEN.LUA")
	MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")
	RotateCrv = MEDIA_Preload("./DATA/CURVES/GatlingRotate.crv")

	PreloadScreen("./DATA/Assets/Weapons/Minigun/bullet.png", 100)

	ShellFBX = MEDIA_Preload("./DATA/Assets/Weapons/Minigun/minigunv1_bullet.FBX[Gatling" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")

	_CScript.S04430930300979720401074802349857(ShellFBX)
	PreloadWeaponLib()
	preloadGrabNodeToOutline()

	return MediasToPreload
end

function InitAI(object)
	this = object

	if this.ReplacementTexture then
		local baseColor_replacement = _CScript.S0425050575272361228949370234985703984251463(this.ReplacementTexture)

		_CScript.S0850075043617289165064050234985703984251(this.SceneMediaIndex, BaseColor, baseColor_replacement)
	end

	RumbleAccEnvCrvIndex = _CScript.S0051030082172959935313410234985703(RotateCrv, "RUMBLE_ENV_ACC")
	RumbleDecEnvCrvIndex = _CScript.S0051030082172959935313410234985703(RotateCrv, "RUMBLE_ENV_DEC")
	RumbleEngineCrvIndex = _CScript.S0051030082172959935313410234985703(RotateCrv, "RUMBLE_ENGINE")
	CanonDummy = _EngineFuncs[272](this.SceneMediaIndex, "CanonDummy")

	initRayLib(1)

	SHOT_Sound = nil
	RotateSpeed = 0
	RotateAngle = 0
	LastRotateSpeed = 0
	HelperCurrentScale = 0

	LIB_Init()
	_EngineFuncs[180](this.MotionID, true)

	this.ShootRangeNear = this.ShootRangeNear * WeaponRangeRatio
	this.ShootRangeFar = this.ShootRangeFar * WeaponRangeRatio
	this.ShootRangeMax = this.ShootRangeMax * WeaponRangeRatio
	this.canonId = _EngineFuncs[272](this.SceneMediaIndex, this.CanonName)
	BarrelId = _EngineFuncs[272](this.SceneMediaIndex, this.BarrelName)
	BarrelMat = _FFILocalFuncs[97](this.SceneMediaIndex, BarrelId)
	MuzzleObj = _EngineFuncs[272](this.SceneMediaIndex, "Muzzleflash")

	_FFILocalFuncs[103](this.SceneMediaIndex, MuzzleObj, true)

	MuzzleTime = 0
	MuzzleMat = _FFILocalFuncs[97](this.SceneMediaIndex, MuzzleObj)
	MuzzleMat.T = MuzzleMat.T + Vector4(0, -4, 5)

	_FFILocalFuncs[213](this.SceneMediaIndex, MuzzleObj, 0, Vector4(1, 1, 1))
	_FFILocalFuncs[213](this.SceneMediaIndex, MuzzleObj, 1, Vector4(1, 0.5, 1))

	CableFlex = AddFlex("cablemiddle", 4, 500, 20)

	ANIM_AddTransition(4, 3, 0)
	ANIM_AddTransition(3, 4, 1)
	ANIM_AddTransition(2, 4, 1)

	TriggerAnimIndex = 5
	TriggerAnimDuration = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, TriggerAnimIndex)
	TriggerAnimPos = 0
	InputTrigger = 0
	NetProxy.CanonRaiseWanted = 0
	LightFactor = 0
	this.BulletCapacity = this.BulletCapacity or 400

	if this.BulletCapacity == -1 then
		InfiniteAmmo = true
		LoadedAmmo = 100

		InitScreen(-1, -1)
	else
		LoadedAmmo = this.InitalLoadedAmmo or 140

		InitScreen(LoadedAmmo, this.AmmoToWarn)
	end

	ShellDummy = _EngineFuncs[272](this.SceneMediaIndex, "expulsedshell")
	BulletObj = {}

	for i, name in ipairs(this.Bullets) do
		BulletObj[i] = _EngineFuncs[272](this.SceneMediaIndex, name)
	end

	BulletNb = #BulletObj
	local motionShell = CreateMotionMeshSingle(ShellFBX, "bullet", "CAPSULE_Bullet_COL")

	_CScript.S06100168556463127162657602349857039842514(motionShell, 1)
	_CScript.S05901583589869485025239402349857039842(motionShell, 0)
	_FFILocalFuncs[75](motionShell, 1073741824)

	local objShell = _EngineFuncs[272](ShellFBX, "bullet")

	InitPool(ShellFBX, objShell, motionShell, 40, "Play_Sfx_Colision_Bullet")

	RedCurrent = 0
	RedWanted = 0
	CanonObj = {}

	for i, name in ipairs(this.Canons) do
		CanonObj[i] = _EngineFuncs[272](this.SceneMediaIndex, name)
	end

	CanonNb = #CanonObj

	initTeamColor(this.TeamColorNodes)
	_CScript.S085716635018470844396306023498570398(this.SceneMediaIndex, 0.9)
	SetStateNetMode()
	SetState(0, "Idle")

	HandleNode = {
		_EngineFuncs[272](this.SceneMediaIndex, "2ndHandle_R"),
		_EngineFuncs[272](this.SceneMediaIndex, "Box001")
	}

	DISABLINGWP_SetCallback(OnDisablingChanged)
end

TRG_MAPPING = {
	[175.0] = "PostMotion",
	[100.0] = "UpdateAI",
	[180.0] = "DisplayIA"
}

function UpdateAI()
	DT = _CScript.S0920048163272665575829650234985703984() / 1000

	if _CScript.S06640856874094908125333102349857039842(this.NetID) == false then
		DeadReconing()
	end

	LIB_Update()
	ImpactAnalysis()
	pulseObject()
	UpdateScreen()
	UpdatePool()
	UpdateBarrelColor()
	updateTeamColorIllum()
end

function PostMotion()
	MyMatrix = _FFILocalFuncs[78](this.MotionID)

	ANIM_Update()
	StateUpdate[0]()

	if MuzzleTime > 0 then
		MuzzleTime = MuzzleTime - 1

		_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, MuzzleObj, MuzzleLmat)
	end

	RotateBarrel()
	_FFILocalFuncs[222](this.SceneMediaIndex, TriggerAnimIndex, 0, TriggerAnimPos * TriggerAnimDuration, 0)
	updateCanonRaise()
	updateHandles()
	_EngineFuncs[286](this.SceneMediaIndex)
	AddFBXToScene(ShellFBX)
	LIB_UpdatePostMotion()
end

function DisplayIA()
	LIB_UpdateDisplay()
end

function UpdateBarrelColor()
	if RedCurrent > 0 or RedWanted > 0 then
		RedWanted = math.min(1, math.max(0, RedWanted - DT * 0.1))
		RedCurrent = _CScript.S026414473385570074520150023498(RedCurrent, RedWanted, DT * 2)

		if RedWanted == 0 and RedCurrent < 0.01 then
			RedCurrent = 0
		end

		local red = Curve2D_Clamped(RedCurrent, {
			{
				0,
				1
			},
			{
				0,
				1
			},
			{
				0,
				0,
				0
			},
			{
				0.2,
				0,
				0
			},
			{
				0.892,
				0.672,
				0
			},
			{
				1,
				1,
				0
			}
		})
		local yellow = Curve2D_Clamped(RedCurrent, {
			{
				0,
				1
			},
			{
				0,
				1
			},
			{
				0,
				0,
				0
			},
			{
				0.7,
				0,
				0
			},
			{
				1,
				0.2,
				0
			}
		})
		local vmul = Vector4(red, red, red, red)
		local vadd = Vector4(red, yellow, 0, 0)
		local vmulpm = Vector4(0, 0, 0, red * 0.1)
		local vaddpm = Vector4(0, 0, 0, red * 0.1)

		for i, obj in ipairs(CanonObj) do
			_FFILocalFuncs[213](this.SceneMediaIndex, obj, 0, vmul)
			_FFILocalFuncs[213](this.SceneMediaIndex, obj, 1, vadd)
			_FFILocalFuncs[213](this.SceneMediaIndex, obj, 2, vmulpm)
			_FFILocalFuncs[213](this.SceneMediaIndex, obj, 3, vaddpm)
		end
	end
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function IdleEnter()
	ANIM_Set(4)
	ANIM_SetSpeedFactor(ANIM_GetDuration() / 500)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Gatling_Swap_In")
	_EngineFuncs[356](MANOCCLUSOUND, "OcclusionUnregister", this.LUAMediaIndex, this.SndID)
	ToggleScreen(false)
end

function IdleUpdate()
	if IsMaster() and CurrentHand ~= nil then
		SetState(0, "InHand")
	end
end

function IdleExit()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Gatling_Swap_Out")
end

function InHandEnter()
	ANIM_Set(3)
	ANIM_SetSpeedFactor(ANIM_GetDuration() / 1000)

	Shooting = false
	Screen = false

	if not IsMaster() then
		_EngineFuncs[356](MANOCCLUSOUND, "OcclusionRegister", this.LUAMediaIndex, this.SndID)
	end
end

function InHandUpdate()
	if IsMaster() then
		if not Screen and (ANIM_GetCurrent() == 3 or ANIM_GetRatio() > 0.3) then
			Screen = true
		end

		UpdateFlex(CableFlex)

		if CurrentHand == nil then
			SetState(0, "Idle")
		elseif not DISABLINGWP_IsDisabled() then
			if (ANIM_GetCurrent() ~= 0 or ANIM_GetRatio() > 0.5) and InputTrigger > 0.15 then
				SetState(0, "Shooting")
			end
		elseif INPUT_IsButtonJustPressed(CurrentHand, 8) then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Gatling_EmptyShot")
		end
	end
end

function InHandExit()
	return
end

function SetShotSound(on)
	if on then
		if not ShotSound then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Gatling_Shot_Lp")

			ShotSound = true
		end
	elseif ShotSound then
		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Gatling_Shot_Lp")

		ShotSound = false
	end
end

function ShootingEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Gatling_Turn_Lp")

	NextBullet = 0

	ANIM_SetRatio(1)

	NeedEjectShell = false
	TimeShootBegun = _CScript.S09231836102136961342571202349857039()
end

function ShootingUpdate()
	local rotInc = NetProxy.TwoHandGrab and this.RotateSpeedIncrease2Hands or this.RotateSpeedIncrease
	RotateSpeed = math.min(1, RotateSpeed + (rotInc + this.RotateSpeedDecrease) * DT)

	if IsMaster() then
		UpdateFlex(CableFlex)

		if ANIM_IsFinished() then
			if NeedEjectShell then
				EjectShell()

				NeedEjectShell = false
			end

			if not CurrentHand then
				SetState(0, "InHand")
			elseif DISABLINGWP_IsDisabled() or InputTrigger < 0.1 then
				SetState(0, "InHand")
			elseif RotateSpeed >= 0.8 then
				if InputTrigger < 0.95 then
					ANIM_Set(3)
					ANIM_SetRatio(1)
					SetShotSound(false)

					NetProxy.NotShoting = true
				elseif LoadedAmmo <= 0 then
					ANIM_Set(2)
					ANIM_SetRatio(0)
					ANIM_SetSpeedFactor(ANIM_GetDuration() / (this.BulletInterval * 1000))
					PulseLoadedAmmoDisplay()
					SetShotSound(false)

					NetProxy.NotShoting = false
				else
					LaunchBullet()
					Muzzle()

					NeedEjectShell = true

					SetShotSound(true)

					NetProxy.NotShoting = false
				end
			end
		end
	elseif ANIM_IsFinished() then
		if NeedEjectShell then
			EjectShell()

			NeedEjectShell = false
		end

		if RotateSpeed >= 0.8 then
			if NetProxy.NotShoting then
				ANIM_Set(3)
				ANIM_SetRatio(1)
				SetShotSound(false)
			elseif LoadedAmmo <= 0 then
				ANIM_Set(2)
				ANIM_SetRatio(0)
				ANIM_SetSpeedFactor(ANIM_GetDuration() / (this.BulletInterval * 1000))
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Gatling_EmptyShot")
				SetShotSound(false)
			else
				Muzzle()
				ANIM_Set(2)
				ANIM_SetRatio(0)
				ANIM_SetSpeedFactor(ANIM_GetDuration() / (this.BulletInterval * 1000))
				_EngineFuncs[387](240, GetOwner(), MyMatrix.T, this.DetectionByShotRadius)

				NeedEjectShell = true

				SetShotSound(true)
			end
		end
	end

	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Wea_Gatling_Rotation", RotateSpeed * 100)

	LastShellMat = _EngineFuncs[285](this.SceneMediaIndex, ShellDummy)
end

function ShootingExit()
	SetShotSound(false)
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Gatling_Turn_Lp")
end

function Muzzle()
	MuzzleTime = 3
	local mat = MuzzleMat:Clone()
	local angle = math.pi / 4 * CanonIndex
	local d = _FFILocalFuncs[153](Matrix(), "K", angle).I
	mat.T = mat.T + d * 3
	MuzzleLmat = _FFILocalFuncs[153](mat, "J", math.random(2 * math.pi))

	AddMuzzle({
		LengthMult = 0.6,
		UseCross = true,
		RadiusMult = 0.25,
		LensFlareIntensity = 2.75,
		Lifetime = 50,
		UseBrake = true,
		ColorCross = Vector4(1, 0.5, 1, 1) * 0.5 * 0.12,
		ColorBrake = Vector4(1, 0.5, 1, 1) * 0.4 * 0.12,
		SceneBrake = this.SceneMediaIndex,
		SceneCross = this.SceneMediaIndex,
		ObjectBrake = MuzzleObj,
		ObjectCross = MuzzleObj,
		LensFlareOffset = Vector4(0, 20, -10, 0),
		IsMaster = IsMaster()
	})
end

function RotateBarrel()
	local mat = _FFILocalFuncs[97](this.SceneMediaIndex, BarrelId)

	_FFILocalFuncs[153](mat, "K", RotateAngle)

	RotateAngle = (RotateAngle + RotateSpeed * 20 * DT) % (math.pi * 2)
	RotateSpeed = math.max(0, RotateSpeed - this.RotateSpeedDecrease * DT)

	_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, BarrelId, mat)

	if CurrentHand ~= nil then
		local mag = nil
		local engine = _CScript.S0050096819043057966993260234985703(RotateCrv, RumbleEngineCrvIndex, RotateAngle / (math.pi * 2) * 2 % 1)

		if RotateSpeed > 0.01 then
			if LastRotateSpeed < RotateSpeed then
				mag = _CScript.S0050096819043057966993260234985703(RotateCrv, RumbleAccEnvCrvIndex, RotateSpeed)
			else
				mag = _CScript.S0050096819043057966993260234985703(RotateCrv, RumbleDecEnvCrvIndex, RotateSpeed)
			end

			mag = math.max(mag, engine * mag * 3)

			INPUT_RumbleSet(CurrentHand, mag * 10, 11, 0.5)

			if SecondHand then
				INPUT_RumbleSet(SecondHand, mag * 10, 11, 0.5)
			end
		end
	end

	LastRotateSpeed = RotateSpeed
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandJustGrab(hand, playerLUA, playerID)
	NetProxy.GrabBy = playerID
	NetProxy.LastGrabBy = NetProxy.GrabBy
	PlayerLUA = playerLUA

	setTeamColorFromPlayer(NetProxy.GrabBy)

	CurrentHand = hand
	OtherHand = CurrentHand == 2 and 1 or 2

	SetIsVisible(true)
	_EngineFuncs[356](playerLUA, "SetHandLerpFactor", hand, this.HandLerp)

	return {
		OverrideGrabSound = "Play_Wea_Gatling_HandGrab"
	}
end

function OnHandGrabbed(hand, _, _, playerID, tryingtograb, trigpos, inputParams)
	NET_SetMasterPrio(10)

	if not tryingtograb then
		CurrentHand = hand
		TriggerAnimPos = trigpos
	end

	if CurrentHand then
		InputTrigger = INPUT_GetTrigger(CurrentHand, inputParams)
	end
end

function OnHandUngrab(hand, constraints, motionHand, playerLUA)
	NetProxy.GrabBy = nil
	CurrentHand = nil

	SetIsVisible(false)

	InputTrigger = 0
end

function On2ndHandJustGrab(side, nodes, grabmat)
	NetProxy.TwoHandGrab = true
	SecondHand = side
	NetProxy.CanonRaiseWanted = 1

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Gatling_Handle_Grab")
end

function On2ndHandJustUnGrab(side, nodes)
	NetProxy.TwoHandGrab = false
	SecondHand = nil
	NetProxy.CanonRaiseWanted = 0
end

function OnDisablingChanged(disabled)
	ToggleScreen(not disabled)
	switchTeamColorIllum(not disabled)
end

function ParamsFor2ndHandGrab()
	return {
		grabhandle = true,
		holdHandle = true,
		lposShoot = Vector4(25, -15, 0),
		lposIdle = Vector4(35, -25, 5)
	}
end

function updateHandles()
	if IsMaster() then
		NetProxy.CurrentHand = CurrentHand
	end

	_updateHandle(2, 8)
	_updateHandle(1, 7)
end

function _updateHandle(side, anim)
	local to = NetProxy.CurrentHand == side and 1 or 0
	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local t = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, anim) * to

	_FFILocalFuncs[222](this.SceneMediaIndex, anim, 0, t, 0.9^dtfactor)
end

function updateCanonRaise()
	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local t = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, 6) * NetProxy.CanonRaiseWanted

	_FFILocalFuncs[222](this.SceneMediaIndex, 6, 0, t, 0.8^dtfactor)
end

function getPlayerSpeed()
	return _EngineFuncs[352](LBW_PlayerLUA, 14)
end

CanonIndex = 0

function LaunchBullet()
	TRACK_Shoot()

	if not InfiniteAmmo then
		LoadedAmmo = LoadedAmmo - 1

		SetWantedLoadedAmmo(LoadedAmmo)
	end

	LightFactor = 1

	INPUT_RumbleSet(CurrentHand, 10, 15, 0.5)
	ANIM_Set(2)
	ANIM_SetRatio(0)
	ANIM_SetSpeedFactor(ANIM_GetDuration() / (this.BulletInterval * 1000))

	if LoadedAmmo < BulletNb then
		_FFILocalFuncs[103](this.SceneMediaIndex, BulletObj[LoadedAmmo + 1], true)
	end

	local canonDir = Vector4(0, 1, 0, 0)
	local duration = _CScript.S09231836102136961342571202349857039() - TimeShootBegun
	local spreadfactor = math.min(duration / this.TimeSpread, 1)

	if NetProxy.TwoHandGrab then
		spreadfactor = spreadfactor * this.TwoHandSpread
	end

	if PlayerLUA then
		local dpos = MyMatrix * canonDir * -this.RecoilTranslation
		local mat = _FFILocalFuncs[78](this.MotionID)
		local recoilRot = mat.K * _FFILocalFuncs[125](mat.J * math.random() * math.pi * 2) * math.random() * this.SpreadRadius * spreadfactor

		_EngineFuncs[384](PlayerLUA, "SetHandRecoil", CurrentHand, -math.pi / 20 * spreadfactor, dpos, this.RecoildBody, recoilRot, true)
	end

	local canonDir = canonDir
	local angle = math.pi / 4 * CanonIndex
	CanonIndex = CanonIndex + 1
	local d = _FFILocalFuncs[153](Matrix(), "J", -angle).I
	local canonPos = _EngineFuncs[285](this.SceneMediaIndex, this.canonId).T * _FFILocalFuncs[159](_FFILocalFuncs[78](this.MotionID)) - Vector4(0, 0, 4)
	local pos = canonPos + d * 3

	CerberusLogPlayerUseWeapon(canonDir)

	local team = GetPlayerTeam(NetProxy.GrabBy)

	NeedToCreateRay(this.MotionID, pos, canonDir, false, this.DamageByBullet, this.ShootRangeMax, this.RaySpeed, getPlayerSpeed(), team, false)
	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Wea_Gatling_Ammunition", LoadedAmmo / this.AmmoPerLoad * 100)

	RedWanted = RedWanted + 0.02
end

function canEquipOnHand()
	return true
end

function OnReceiveData()
	if NetProxy.LoadedAmmo then
		LoadedAmmo = NetProxy.LoadedAmmo

		SetWantedLoadedAmmo(LoadedAmmo)
	end
end

function OnSendData()
	if NetProxy.LoadedAmmo ~= LoadedAmmo then
		NetProxy.LoadedAmmo = LoadedAmmo
	end
end

function End()
	return
end

function GetAmmoInStock()
	return LoadedAmmo
end

function AddAmmoInStock(value)
	LoadedAmmo = math.min(LoadedAmmo + value, this.BulletCapacity)

	SetWantedLoadedAmmo(LoadedAmmo)
end

function SetAmmoInStock(value)
	LoadedAmmo = math.max(math.min(value, this.BulletCapacity), 0)

	SetWantedLoadedAmmo(LoadedAmmo)
end

function SetAndAddAmmoInStock(setValue, addValue)
	SetAmmoInStock(setValue)
	AddAmmoInStock(addValue)
end

function EjectShell()
	if ShellDummy and LastShellMat then
		local shellMat = _EngineFuncs[285](this.SceneMediaIndex, ShellDummy)
		shellMat = _FFILocalFuncs[150](shellMat)
		local linearVelocity = (shellMat.T - LastShellMat.T) / DT
		linearVelocity = linearVelocity + MyMatrix.I * (math.random() * 50 + 50)
		local angularVelocity = _FFILocalFuncs[130](_FFILocalFuncs[136](_FFILocalFuncs[159](LastShellMat) * shellMat)) / DT * (math.random() * 0.7 + 0.3)
		angularVelocity.w = 0

		SpawnPool(shellMat, linearVelocity, angularVelocity)

		if LoadedAmmo <= 0 then
			_FFILocalFuncs[103](this.SceneMediaIndex, ShellDummy, true)
		end

		LastShellMat = nil
	end
end

function UpdateLight()
	local mat = _EngineFuncs[285](this.SceneMediaIndex, this.canonId)
	local dirlight = -mat.K:Clone()
	dirlight.w = 30
	mat.T.w = 2000

	AddFastLight(3, mat.T, Vector4(1, 1, 1) * 0.1 * LightFactor, dirlight, false)

	LightFactor = _CScript.S026414473385570074520150023498(LightFactor, 0, DT * 5)
end

HandleHelpers = {
	Vector4(2, 0, 0),
	Vector4(2, 0, 0)
}
