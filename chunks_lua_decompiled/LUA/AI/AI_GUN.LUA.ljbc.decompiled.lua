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
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_RAY.LUA")
dofile(".\\LUA\\AI\\LIB_FARPULSE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_SCREEN.LUA")
dofile(".\\LUA\\AI\\LIB_MUZZLE.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local BatteryFileName = "./DATA/Assets/Weapons/LaserGun/Battery.png"

function canEquipOnHand()
	return true
end

function SetIsOnSentry(value)
	this.IsOnSentry = value
end

function IsRotateAllowed()
	return this.IsOnSentry
end

function GetOwner()
	return NetProxy.GrabBy
end

local TEXTURESIZE = 1024
local BarrelTimer = 0
local ShotTimer = 0
local InHand = false

function PreloadEjectedBattery(this)
	PreloadTemplate(this, "Munition/SunBlasterBattery")
end

function PreloadAI(object)
	PreloadScreen(BatteryFileName)

	BaseColor = MEDIA_Preload("./DATA/Assets/Weapons/LaserGun/SendToSubstance/GravityGun_LaserGun_MAT_BaseColor.png")
	ScreenMask = MEDIA_Preload("./DATA/Assets/TextureBank/Specific/GunScreen/dirtyscreenmask.png")
	GunFont = MEDIA_Preload(Font_ToString(FONTS.PlayerName))

	PreloadEjectedBattery(object)
	PreloadWeaponLib()
	preloadReloadHelper()

	MAN_POINTERRAY = MEDIA_Preload(".\\LUA\\AI\\MAN_POINTERRAY.LUA")

	return MediasToPreload
end

function InitAI(object)
	this = object

	if this.ReplacementTexture then
		local baseColor_replacement = _CScript.S0425050575272361228949370234985703984251463(this.ReplacementTexture)

		_CScript.S0850075043617289165064050234985703984251(this.SceneMediaIndex, BaseColor, baseColor_replacement)
	end

	initRayLib(this.IsGoldenGun and 4 or 2)
	LIB_Init()
	_EngineFuncs[180](this.MotionID, true)

	this.ShootRangeNear = this.ShootRangeNear * WeaponRangeRatio
	this.ShootRangeFar = this.ShootRangeFar * WeaponRangeRatio
	this.ShootRangeMax = this.ShootRangeMax * WeaponRangeRatio

	InitCanonPos()

	MaxAmmo = this.AmmoPerLoad or 12

	InitEjectedBattery()
	InitAmmo()
	InitScreen(LoadedAmmo, this.AmmoToWarn, AmmoInStock, MaxAmmo, this.BulletsPerShot)
	InitStates()

	PointerColor = this.IsGoldenGun and Vector4(0.5, 0.5, 1) or Vector4(1, 0.5, 0.5)

	InitPointerRay()
	initTeamColor(this.TeamColorNodes)

	local muzzleObj = _EngineFuncs[272](this.SceneMediaIndex, "MuzzleFlash_TOP")
	MuzzleColor = this.IsGoldenGun and Vector4(0.3, 0.35, 1, 1) or Vector4(1, 0.35, 0.3, 1)
	Muzzle = SetIsMuzzle(this.SceneMediaIndex, muzzleObj, MuzzleColor)

	DISABLINGWP_SetCallback(OnDisablingChanged)

	if this.MaxRebound then
		SetRayNbRebound(this.MaxRebound)
	end

	if this.ListenToEmptyEvent then
		_EngineFuncs[377](291, "EmptyGun")
	end
end

TRG_MAPPING = {
	[175.0] = "UpdatePostMotion",
	[100.0] = "UpdateAI"
}

function InitStates()
	SetStateNetMode()
	SetState("Barrel", "Reloaded")
	SetState("Recoil", "NoRecoil")
end

function InitPointerRay()
	LazerPointerID = _EngineFuncs[272](this.SceneMediaIndex, this.LazerPointerName)
	PointerRay = _EngineFuncs[359](MAN_POINTERRAY, "getNewRay", 0.2, this.PointerHitRange, PointerColor * 0.25, PointerColor * 0.1, 5, 1, {
		this.MotionID
	}, this.PointerHitRange, this.SceneMediaIndex, LazerPointerID, Matrix())
end

function InitCanonPos()
	local canonId = _EngineFuncs[272](this.SceneMediaIndex, this.CanonName)
	CanonID = canonId
	this.CanonPos = _FFILocalFuncs[97](this.SceneMediaIndex, canonId).T:Clone()
	local father = _EngineFuncs[287](this.SceneMediaIndex, canonId)

	while father ~= -1 and father ~= 0 do
		local fatherMat = _FFILocalFuncs[97](this.SceneMediaIndex, father)
		this.CanonPos = fatherMat * this.CanonPos
		father = _EngineFuncs[287](this.SceneMediaIndex, father)
	end

	this.CanonPos = _FFILocalFuncs[69](this.MotionID) * this.CanonPos
end

function UpdateAI()
	if IsMaster() == false then
		DeadReconing()
	end

	LIB_Update()
	ImpactAnalysis()
	pulseObject()
	UpdateScreen()
	UpdateProxy()
	updateTeamColorIllum()
end

function UpdateProxy()
	if IsMaster() then
		if NetProxy.LoadedAmmo ~= LoadedAmmo then
			NetProxy.LoadedAmmo = LoadedAmmo
		end

		if NetProxy.AmmoInStock ~= AmmoInStock then
			NetProxy.AmmoInStock = AmmoInStock
		end
	end
end

function UpdatePostMotion()
	UpdateAnim()
	StateUpdate.Barrel()
	StateUpdate.Recoil()
	updateBulletToShot()
	LIB_UpdatePostMotion()
	AnimAddUpdate()
	_EngineFuncs[286](this.SceneMediaIndex)

	if LBW_PlayerIsRealMaster and InHand then
		drawReloadHelper()
	end

	local shouldPointerRayBeOn = NetProxy.NeedPointerRay and IsInStates("Barrel", "Reloaded") and not AmIEmptyOfAmmo() or false

	if shouldPointerRayBeOn ~= IsPointerRayOn then
		IsPointerRayOn = shouldPointerRayBeOn

		_EngineFuncs[356](MAN_POINTERRAY, "overrideRayParams", PointerRay, {
			enabled = IsPointerRayOn
		})
	end
end

function ParamsForHandGrab()
	return {
		lposShoot = Vector4(40, -10, 15),
		lposIdle = Vector4(35, -30, 30),
		PushShield = #BulletToShot > 0 or not IsInStates("Recoil", "NoRecoil")
	}
end

local CurrentAnim = nil

function SetAnim(id, pos, blend)
	CurrentAnim = {
		id = id,
		pos = pos,
		blend = blend
	}
end

function UpdateAnim()
	if CurrentAnim then
		local t = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, CurrentAnim.id) * (CurrentAnim.pos or 1)

		_FFILocalFuncs[222](this.SceneMediaIndex, CurrentAnim.id, 0, t, CurrentAnim.blend or 0.9)
	end
end

InstantAddAnims = {}
AddAnims = {}

function AnimAddSet(animIndex, factor)
	table.insert(InstantAddAnims, {
		Index = animIndex,
		Factor = factor
	})
end

function AnimAdd(animIndex, loop, blend, speedFactor)
	AddAnims[animIndex] = {
		Time = 0,
		Length = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, animIndex),
		Loop = loop,
		Blend = blend,
		SpeedFactor = speedFactor
	}
end

function AnimAddUpdate()
	for animIndex, anim in pairs(AddAnims) do
		anim.Time = anim.Time and math.min(anim.Length, anim.Time + anim.SpeedFactor * _CScript.S0920048163272665575829650234985703984()) or 0

		_FFILocalFuncs[222](this.SceneMediaIndex, animIndex, 0, anim.Time, 1 - anim.Blend)
		_EngineFuncs[286](this.SceneMediaIndex)

		if anim.Time == anim.Length then
			if anim.Loop then
				anim.Time = 0
			else
				AddAnims[animIndex] = nil
			end
		end
	end

	for _, anim in pairs(InstantAddAnims) do
		local time = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, anim.Index)

		_FFILocalFuncs[222](this.SceneMediaIndex, anim.Index, 0, anim.Factor * time + 1, 0)
		_EngineFuncs[286](this.SceneMediaIndex)
	end

	InstantAddAnims = {}
end

function FinishedAnim(animIndex)
	return not AddAnims[animIndex]
end

function NoRecoilUpdate()
	AnimAddSet(6, 1)
end

function RecoilBackEnter()
	AnimAdd(5, false, 1, _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, 5) / 10)
end

function RecoilBackUpdate()
	if FinishedAnim(5) then
		SetState("Recoil", "RecoilBase")
	end
end

function RecoilBaseEnter()
	AnimAdd(6, false, 1, _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, 6) / 200)
end

function RecoilBaseUpdate()
	if FinishedAnim(6) then
		SetState("Recoil", "NoRecoil")
	end
end

function OpenEnter()
	local factor = NetProxy.QuickReload and 0.5 or 1

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_ReloadedOpen")
	SetAnim(1, 0, 0)

	BarrelTimer = 500
	WaitBeforeEjectTimer = factor * 0
end

function OpenUpdate()
	local dt = _CScript.S0920048163272665575829650234985703984()

	SetAnim(1, 1, 0.8)

	BarrelTimer = BarrelTimer - dt

	if IsMaster() then
		if BarrelTimer <= 0 then
			WaitBeforeEjectTimer = WaitBeforeEjectTimer - dt

			if WaitBeforeEjectTimer <= 0 then
				SetState("Barrel", "Eject")
			end
		end

		if InHand and TestCloseMovements() then
			NetProxy.ForceClose = true
		end
	end
end

function EjectEnter()
	local factor = NetProxy.QuickReload and 0.5 or 1

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_Ammunition_Eject")
	SetAnim(2, 0, 0)

	BarrelTimer = 50
	LastBatteryMat = _EngineFuncs[285](this.SceneMediaIndex, BatteryDummy)
end

function EjectUpdate()
	BarrelTimer = BarrelTimer - _CScript.S0920048163272665575829650234985703984()

	SetAnim(2, 1 - BarrelTimer / 50, 0)

	local hasNoAmmoLeft = LoadedAmmo == 0 and AmmoInStock == 0

	if IsMaster() and InHand and not hasNoAmmoLeft and TestCloseMovements() then
		NetProxy.ForceClose = true
	end

	if BarrelTimer <= 0 then
		if BatteryDummy and LastBatteryMat then
			local batteryMat = _EngineFuncs[285](this.SceneMediaIndex, BatteryDummy)
			local batteryLMat = batteryMat * _FFILocalFuncs[159](_EngineFuncs[285](this.SceneMediaIndex, this.Object))
			local dt = _CScript.S0920048163272665575829650234985703984() / 1000
			local linearVelocity = (batteryMat.T - LastBatteryMat.T) / dt
			local angularVelocity = _FFILocalFuncs[127](_FFILocalFuncs[159](LastBatteryMat) * batteryMat) / dt
			angularVelocity.w = 0
			batteryMat = _FFILocalFuncs[150](batteryMat)

			EjectBattery(batteryMat, linearVelocity, angularVelocity, batteryLMat)

			LastBatteryMat = nil
		end

		if IsMaster() then
			if hasNoAmmoLeft then
				SetState("Barrel", "EmptyBattery")
			else
				SetState("Barrel", "GetNewBattery")
			end
		end
	elseif BatteryDummy then
		LastBatteryMat = _EngineFuncs[285](this.SceneMediaIndex, BatteryDummy)
	end
end

function EmptyBatteryEnter()
	SetAnim(3, 0, 0)
end

function EmptyBatteryUpdate()
	return
end

function EmptyBatteryExit()
	return
end

function GetNewBatteryEnter()
	local factor = NetProxy.QuickReload and 0.5 or 1

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_Ammunition_Loaded")
	SetAnim(3, 0, 0)

	BarrelTimer = 25
	local inStock = GetAmmoInStock()

	if not NetProxy.ForceClose then
		ReloadArrowTScale = (inStock > 0 or inStock == -1) and 1 or 0
		ReloadArrowScale = (inStock > 0 or inStock == -1) and 5 or ReloadArrowScale
	end
end

function GetNewBatteryUpdate()
	BarrelTimer = BarrelTimer - _CScript.S0920048163272665575829650234985703984()

	SetAnim(3, 1, 0.8)

	if BarrelTimer <= 0 and IsMaster() then
		if NetProxy.ForceClose then
			SetState("Barrel", "Close")

			NetProxy.ForceClose = false
		elseif NetProxy.QuickReload then
			SetState("Barrel", "WillClose")
		elseif InHand and TestCloseMovements() then
			SetState("Barrel", "Close")
		end
	end
end

function GetNewBatteryExit()
	ReloadArrowTScale = 0
end

function WillCloseEnter()
	TimeBeforeClosing = 1000
end

function WillCloseUpdate()
	if not InHand then
		TimeBeforeClosing = TimeBeforeClosing - _CScript.S0920048163272665575829650234985703984()
	end

	if TimeBeforeClosing < 0 or InHand and TestCloseMovements() then
		SetState("Barrel", "Close")
	end
end

function CloseEnter()
	local factor = NetProxy.QuickReload and 0.5 or 1

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_ReloadedClose")
	SetAnim(4, 0, 0)

	BarrelTimer = INPUT_IsCursorMode() and 300 or 100
end

function CloseUpdate()
	BarrelTimer = BarrelTimer - _CScript.S0920048163272665575829650234985703984()

	SetAnim(4, 1, 0.65)

	if BarrelTimer <= 0 and IsMaster() then
		NetProxy.QuickReload = false

		SetState("Barrel", "Reloading")
	end
end

function ReloadingEnter()
	NbRecoil = NetProxy.NbRecoils or 0
end

function ReloadingUpdate()
	if IsInStates("Recoil", "NoRecoil") then
		if NbRecoil == 0 then
			SetState("Barrel", "Reloaded")
		else
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_ReloadedRecoil")
			SetState("Recoil", "RecoilBack")

			NbRecoil = NbRecoil - 1
		end
	end
end

function ReloadedEnter()
	if IsMaster() then
		reload()
	end
end

function ReloadedUpdate()
	return
end

function TestCloseMovements()
	local pitchW = _FFILocalFuncs[78](this.MotionID).I * _FFILocalFuncs[63](this.MotionID)
	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local triggeringPitch = 5 * dtfactor

	return triggeringPitch <= math.abs(pitchW)
end

function NeedToReload()
	return LoadedAmmo == 0 and (AmmoInStock > 0 or AmmoInStock == -1)
end

function getPlayerSpeed()
	return _EngineFuncs[352](PlayerLUA, 14)
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandJustGrab(hand, playerLUA, playerID)
	PlayerLUA = playerLUA
	NetProxy.GrabBy = playerID
	NetProxy.LastGrabBy = NetProxy.GrabBy
	TimeBeforeClosing = 1000

	setTeamColorFromPlayer(NetProxy.GrabBy)

	NetProxy.NeedPointerRay = true

	_EngineFuncs[356](playerLUA, "SetHandLerpFactor", hand, this.HandLerp)
	_EngineFuncs[356](MAN_POINTERRAY, "setRayColorFactor", PointerRay, INPUT_IsCursorMode() and PID_IsRealLocalPlayer(playerID) and 0.1 or nil)

	return {
		OverrideGrabSound = "Play_Wea_Laser_HandGrab"
	}
end

function OnHandGrabbed(hand, _, _, playerID, tryingtograb, trigpos, inputParams)
	NET_SetMasterPrio(10)

	if not tryingtograb then
		InHand = hand

		AnimAddSet(7, trigpos)

		local justPressed = INPUT_IsButtonJustPressed(hand, 8, inputParams)
		local pressed = INPUT_IsButtonPressed(hand, 8, inputParams)
		local reloadInput = INPUT_IsButtonJustPressed(3, 16384, inputParams)
		local automaticShotTrigger = this.IsAutomatic and pressed and ShotTimer <= 0

		if justPressed or automaticShotTrigger then
			Shot()

			if this.IsAutomatic then
				ShotTimer = this.TimeBetweenAutomaticShot + (this.BulletsPerShot - 1) * this.TimeBetweenSalveBullets + ShotTimer
			end
		end

		if pressed then
			ShotTimer = ShotTimer - _CScript.S0920048163272665575829650234985703984() / 1000
		end

		local reload = reloadInput and MaxAmmo - LoadedAmmo > 0 and MaxAmmo > 1

		if INPUT_IsVR() then
			reload = reload and AmmoInStock > 0
		end

		if reload then
			SetState("Barrel", "GetNewBattery")
		end
	end
end

function OnHandUngrab(hand, constraints, motionHand, _, w)
	NetProxy.NeedPointerRay = false
	InHand = false
	NetProxy.GrabBy = nil
	local quickReloadDisabled = DISABLINGWP_IsDisabled() and not DISABLINGWP_IsDisabledOnlyByReason(1)

	if not quickReloadDisabled and not IsInStates("Barrel", "Open") and (AmmoInStock > 0 or AmmoInStock == -1) and w:Norm() > 5 then
		SetState("Barrel", "Open")

		NetProxy.QuickReload = true
		NetProxy.ForceClose = true
		NetProxy.NbRecoils = 0
	end
end

function OnDisablingChanged(disabled)
	ToggleScreen(not disabled)
	switchTeamColorIllum(not disabled)
end

function ParamsForShakeCmd()
	return {
		reload = true,
		shake = IsInStates("Barrel", "GetNewBattery") and not IsInStates("Barrel", "Close")
	}
end

function preloadReloadHelper()
	local uid = "RELOAD HELPER" .. _CScript.S03770792633994897650922102349857039842514()
	ReloadArrow = MEDIA_Preload(".\\DATA\\Assets\\UI\\Arrow\\arrow_curved.fbx" .. "[" .. uid .. "].UNIC")
	ReloadArrowScale = 0
	ReloadArrowTScale = 0
end

function drawReloadHelper()
	if INPUT_IsCursorMode() then
		-- Nothing
	else
		ReloadArrowScale = _CScript.S026414473385570074520150023498(ReloadArrowScale, InHand and ReloadArrowTScale or 0, 0.1)

		if ReloadArrowScale > 0.01 then
			local scale = 10
			local mat = _FFILocalFuncs[153](_FFILocalFuncs[78](this.MotionID), "I", math.pi / 2)
			local center = mat.T + mat * Vector4(0, 10, 10)
			local dir = mat * Vector4(0, 0, 25)
			local sin = math.sin(2 * math.pi * _CScript.S09231836102136961342571202349857039() * 0.001 * 1.5)
			local rot = _FFILocalFuncs[125](mat.I * (math.pi / 8 + sin * math.pi / 8))
			dir = rot * dir
			mat = mat * rot
			mat.T = center - dir
			mat.T.w = 1
			mat = mat * 10
			mat.K = mat.K * 0.25
			mat.I = mat.I * 0.5

			_FFILocalFuncs[102](ReloadArrow, -1, 4)

			local color = Vector4(1, 0, 0, 1)

			_CScript.S0863045077501208287361270234985703984251(ReloadArrow, 4, Vector4(1, 0, 0, 1))

			local tone = TONEMAP_GetFixedStat() * 5

			_CScript.S0863045077501208287361270234985703984251(ReloadArrow, 5, Vector4(1, 1, 1))
			_CScript.S0863045077501208287361270234985703984251(ReloadArrow, 3, Vector4(0, 0, 0, tone))
			_CScript.S08550122798525662615856702349857039842514(ReloadArrow, 0, mat * ReloadArrowScale)
			_EngineFuncs[286](ReloadArrow)
			AddFBXToScene(ReloadArrow)

			local pos = mat.T + mat.J * 0.75
			pos.w = math.min(ReloadArrowScale, 1)

			Draw2DText(pos, LOC("SUNBLASTER_SHAKE"), Vector4(1, 0, 0, 1), true, Vector4(), GunFont)
		end
	end
end

local BatteryMem = {}

function InitEjectedBattery()
	local batteryDummyName = "B_SUNblaster_Battery_Out"
	BatteryDummy = _EngineFuncs[272](this.SceneMediaIndex, batteryDummyName)
	BatteryVisual = _EngineFuncs[272](this.SceneMediaIndex, "SUNblasterbattery")
end

function EjectBattery(batteryMat, linearVelocity, angularVelocity, batteryLMat)
	if BatteryDummy then
		BatteryCounter = BatteryCounter and BatteryCounter + 1 or 0
		local overideParameters = {
			Objects = {
				{
					Name = "SUNblasterbattery",
					InitalLinearVelocity = linearVelocity,
					InitalAngularVelocity = angularVelocity,
					Lmat = batteryLMat,
					LScene = this.SceneMediaIndex,
					LObj = this.Object
				}
			}
		}
		local sceneID = InstanciateTemplate(this.World, this.NetName .. ":Battery:" .. BatteryCounter, "Munition/SunBlasterBattery", batteryMat, overideParameters, "EjectedBatterySpawn")
	end
end

function EjectedBatterySpawn(sceneID, lua)
	return
end

function InitAmmo()
	if this.IsGoldenGun then
		-- Nothing
	end

	LoadedAmmo = this.InitalLoadedAmmo or 12
	AmmoInStock = this.InitalAmmoInStock or -1
end

function EmptyGun()
	SetAmmoInStock(0)

	LoadedAmmo = 0

	SetWantedLoadedAmmo(0)
end

function HasAmmo()
	return LoadedAmmo > 0
end

function UseAmmo()
	if HasAmmo() then
		LoadedAmmo = LoadedAmmo - 1

		RemoveWantedLoadedAmmo(1)

		if LoadedAmmo == 0 then
			SetState("Barrel", "Open")

			NetProxy.NbRecoils = 0
		end

		return true
	else
		return false
	end
end

function GetAmmoInStock()
	return AmmoInStock + LoadedAmmo
end

function AddAmmoInStock(value)
	if value == -1 or AmmoInStock == -1 then
		AmmoInStock = -1
	else
		local ammoToAdd = math.min(this.MaxAmmoInStock - AmmoInStock, value)

		if ammoToAdd > 0 then
			AmmoInStock = AmmoInStock + ammoToAdd

			AddWantedAmmoInStock(ammoToAdd)
		end
	end
end

function RemoveAmmoInStock(value)
	if AmmoInStock ~= -1 then
		if value == -1 then
			AmmoInStock = 0
		elseif value > 0 then
			local ammoToRemove = math.min(AmmoInStock, value)

			if ammoToRemove > 0 then
				AmmoInStock = AmmoInStock - ammoToRemove

				RemoveWantedAmmoInStock(ammoToRemove)
			end
		end
	end
end

function SetAmmoInStock(value)
	local ammoToSet = math.min(this.MaxAmmoInStock, value)
	AmmoInStock = ammoToSet

	SetWantedAmmoInStock(ammoToSet)
end

function SetAndAddAmmoInStock(setValue, addValue)
	SetAmmoInStock(setValue)
	AddAmmoInStock(addValue)
end

function reload()
	local missingAmmo = MaxAmmo - LoadedAmmo
	local ammoTakenInStock = missingAmmo

	if AmmoInStock ~= -1 then
		ammoTakenInStock = math.min(missingAmmo, AmmoInStock)

		RemoveAmmoInStock(ammoTakenInStock)
	end

	LoadedAmmo = LoadedAmmo + ammoTakenInStock

	AddWantedLoadedAmmo(ammoTakenInStock)
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function TriggerEnemyDetection()
	local motionPosition = _FFILocalFuncs[79](this.MotionID)

	_EngineFuncs[387](240, NetProxy.LastGrabBy, motionPosition, this.DetectionByShotRadius)
end

function MuzzleFX()
	AddMuzzle({
		LengthMult = 0.625,
		UseCross = true,
		RadiusMult = 0.25,
		LensFlareIntensity = 6.5,
		Lifetime = 50,
		UseBrake = true,
		ColorCross = MuzzleColor * 0.5 * 0.15,
		ColorBrake = MuzzleColor * 0.4 * 0.15,
		SceneBrake = this.SceneMediaIndex,
		SceneCross = this.SceneMediaIndex,
		ObjectBrake = CanonID,
		ObjectCross = CanonID,
		LensFlareOffset = Vector4(0, 15, 0, 0),
		IsMaster = IsMaster()
	})
end

function launchBullet()
	if InHand then
		if not DISABLINGWP_IsDisabled() and IsInStates("Barrel", "Reloaded") and UseAmmo() then
			TRACK_Shoot()
			SetState("Recoil", "RecoilBack")
			INPUT_RumbleSet(InHand, 10, 50, 0.5)

			local canonDir = Vector4(0, 1, 0, 0)

			if PlayerLUA then
				local dpos = _FFILocalFuncs[78](this.MotionID) * canonDir * -this.RecoilTranslation

				_EngineFuncs[384](PlayerLUA, "SetHandRecoil", InHand, this.RecoilAngle, dpos, this.RecoilMult)
			end

			local team = GetPlayerTeam(NetProxy.GrabBy)

			NeedToCreateRay(this.MotionID, this.CanonPos, canonDir, true, this.DamageByBullet, this.ShootRangeMax, this.RaySpeed, getPlayerSpeed(), team)
			MuzzleFX()
		else
			INPUT_RumbleSet(InHand, 5, 50, 0.01)
			PulseLoadedAmmoDisplay()
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_Empty_Burst")
		end
	end
end

BulletToShot = {}
BulletFeedbackToShot = {}

function updateBulletToShot()
	if #BulletToShot ~= 0 then
		local dtsec = _CScript.S0920048163272665575829650234985703984() / 1000
		local time = table.remove(BulletToShot) - dtsec

		if time < 0 then
			launchBullet()
		else
			table.insert(BulletToShot, time)
		end
	end

	for timeStamp, infos in pairs(BulletFeedbackToShot) do
		if timeStamp < _CScript.S06610442268839753174928102349857039842() then
			if infos.HasAmmo and not infos.IsDisabled and infos.IsReloaded then
				MuzzleFX()
				TriggerEnemyDetection()
			else
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_Empty_Burst")
			end

			BulletFeedbackToShot[timeStamp] = nil
		end
	end
end

function Shot(timeStamp, infos)
	local canonDir = Vector4(0, 1, 0, 0)

	CerberusLogPlayerUseWeapon(_FFILocalFuncs[78](this.MotionID) * canonDir)

	if LoadedAmmo > 0 then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_Shot")
	else
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Laser_Empty")
	end

	if IsMaster() then
		if #BulletToShot == 0 then
			local bulletTab = {}

			for i = 1, this.BulletsPerShot do
				if i == this.BulletsPerShot then
					table.insert(bulletTab, 0)
				else
					table.insert(bulletTab, this.TimeBetweenSalveBullets)
				end
			end

			BulletToShot = bulletTab

			_EngineFuncs[156](-1, this.NetID, "Shot", _CScript.S06610442268839753174928102349857039842(), {
				HasAmmo = HasAmmo(),
				IsDisabled = DISABLINGWP_IsDisabled(),
				IsReloaded = IsInStates("Barrel", "Reloaded")
			})
		end
	else
		BulletFeedbackToShot = {}

		for i = 1, this.BulletsPerShot do
			BulletFeedbackToShot[_CScript.S06610442268839753174928102349857039842() + (i - 1) * this.TimeBetweenSalveBullets * 1000] = infos
		end
	end
end

function OnReceiveData()
	if NetProxy.LoadedAmmo and NetProxy.LoadedAmmo ~= LoadedAmmo then
		LoadedAmmo = NetProxy.LoadedAmmo

		SetWantedLoadedAmmo(LoadedAmmo)
	end

	if NetProxy.AmmoInStock and NetProxy.AmmoInStock ~= AmmoInStock then
		AmmoInStock = NetProxy.AmmoInStock

		SetWantedAmmoInStock(AmmoInStock)
	end
end

function End()
	if PointerRay then
		_EngineFuncs[356](MAN_POINTERRAY, "freeRay", PointerRay)
	end
end
