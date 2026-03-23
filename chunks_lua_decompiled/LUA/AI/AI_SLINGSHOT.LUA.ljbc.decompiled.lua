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
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_FARPULSE.LUA")
dofile(".\\LUA\\AI\\LIB_ANIMATION.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")
dofile(".\\LUA\\AI\\LIB_SCREEN.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")
math.randomseed(_CScript.S09231836102136961342571202349857039())

function ANIM_Set_Wrapper(...)
	local args = {
		...
	}
	local logOutText = ""

	for key, value in pairs(args) do
		logOutText = logOutText .. " " .. tostring(value)
	end

	ANIM_Set(...)
end

function SetState_Wrapper(...)
	local args = {
		...
	}
	local logOutText = ""

	for key, value in pairs(args) do
		logOutText = "slingshot " .. logOutText .. " " .. tostring(value)
	end

	SLINGSHOT_LogOut(_CScript.S09170199977691478543139802349857039842(), logOutText)
	SetState(...)
end

function SLINGSHOT_LogOut(...)
	_EngineFuncs[349]("[SLINGSHOT] ", ...)
end

local IsShootDisabled = false
local PadForceRatio = 1
local LerpedAnimRatio = 0
local GoalRatio = nil
local StretchingFactor = 1
local LastlocalHolderMat = Matrix()
local LastSpawnTime = 0
local AnimTimer = 0
local TimerBeforeSpawn = 0
local ObjContainedCount = 10
local SpawnedObjCount = 0
local BaseColor = Vector4(0.8, 0.8, 0.1, 1)
local CanReload = false
OldHeadAttachMat = Matrix()
local ObjectOwner = nil
local ReadyToGrab = false
local IsGrabbed = false
local AimLocalOffset = Vector4(0, 20, 5, 1)
local Original_IsHandInteraction = IsHandInteraction

function IsHandInteraction(...)
	local isProxy = not IsInStates("Anim", "Spawn") and ReadyToGrab and not SpawningObject and Object and Object.IsAttached and IsGrabbed

	if isProxy then
		return _EngineFuncs[359](Object.LUA, "IsHandInteraction", ...)
	else
		return Original_IsHandInteraction(...)
	end
end

local Original_GetHandInteractions = GetHandInteractions

function GetHandInteractions(handmat, handwantedmat, handside, isGrabbedByOtherHand, col, sceneToMotion)
	if not IsInStates("Anim", "Spawn") and ReadyToGrab and not SpawningObject and Object and Object.IsAttached and IsGrabbed then
		local interactions = _EngineFuncs[359](Object.LUA, "GetHandInteractions", handmat, handwantedmat, handside, false, Object.MotionID, sceneToMotion)

		for _, interaction in ipairs(interactions) do
			interaction.params.lua = Object.LUA
			interaction.params.col = Object.MotionID
		end

		return interactions
	else
		return Original_GetHandInteractions(handmat, handwantedmat, handside, isGrabbedByOtherHand, col, sceneToMotion)
	end
end

function PreloadAI(object)
	ARC = MEDIA_Preload(".\\LUA\\AI\\MAN_ARCS.LUA")
	MAN_POINTERRAY = MEDIA_Preload(".\\LUA\\AI\\MAN_POINTERRAY.LUA")
	TEXTSCREEN_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_TEXTSCREEN.LUA")
	Stretch1 = MEDIA_Preload("./DATA/Assets/UI/logo_slingshot/stretch1.png")
	Stretch2 = MEDIA_Preload("./DATA/Assets/UI/logo_slingshot/stretch2.png")
	Stretch3 = MEDIA_Preload("./DATA/Assets/UI/logo_slingshot/stretch3.png")

	PreloadScreen("./DATA/Assets/UI/logo_slingshot/LogoGrenade.png")
	PreloadTemplate(object, object.ObjectToSpawn)
	PreloadWeaponLib()

	return MediasToPreload
end

function InitDummies()
	Rope = _EngineFuncs[272](this.SceneMediaIndex, "Grenade_Belt")
	AttachRight = _EngineFuncs[272](this.SceneMediaIndex, "Slingshot_RightBaseAttatchPoint")
	AttachLeft = _EngineFuncs[272](this.SceneMediaIndex, "Slingshot_LeftBaseAttatchPoint")
	local attachPosR = _EngineFuncs[285](this.SceneMediaIndex, AttachRight).T
	local attachPosL = _EngineFuncs[285](this.SceneMediaIndex, AttachLeft).T
	OriginLocalPos = _FFILocalFuncs[159](this.Matrix) * (attachPosR + attachPosL) * 0.5
	Grenade = _EngineFuncs[272](this.SceneMediaIndex, "Grenade")
	local spawnPosId = _EngineFuncs[272](this.SceneMediaIndex, "GrenadeSpawn")
	local spawnMat = _EngineFuncs[285](this.SceneMediaIndex, spawnPosId)
	SpawnLocalMat = spawnMat * _FFILocalFuncs[159](_FFILocalFuncs[78](this.MotionID))
	SpawnLocalMat = _FFILocalFuncs[150](SpawnLocalMat)
	GrenadeHolder = _EngineFuncs[272](this.SceneMediaIndex, "Grenade_Holder")
	HeadAttachRef = _EngineFuncs[272](this.SceneMediaIndex, "Box032")
	HeadAttachRefParent = _EngineFuncs[287](this.SceneMediaIndex, HeadAttachRef)
	HeadPivotPoint = _EngineFuncs[272](this.SceneMediaIndex, "HeadPoint")
	HeadMovingPartsV = _EngineFuncs[272](this.SceneMediaIndex, "HeadMovingPartsV")
	HeadMovingPartsVParent = _EngineFuncs[287](this.SceneMediaIndex, HeadMovingPartsV)
	AttachRef = {
		AttachLeft,
		[2] = AttachRight
	}
	RopeAttach = {
		_EngineFuncs[272](this.SceneMediaIndex, "DUM_Left_Pivot"),
		[2] = _EngineFuncs[272](this.SceneMediaIndex, "DUM_Right_Pivot")
	}
	RopeSoftAttach = {
		_EngineFuncs[272](this.SceneMediaIndex, "DUM_Left_Back"),
		[2] = _EngineFuncs[272](this.SceneMediaIndex, "DUM_Right_Back")
	}
	HolderAttach = {
		_EngineFuncs[272](this.SceneMediaIndex, "DUM_Left_Front"),
		[2] = _EngineFuncs[272](this.SceneMediaIndex, "DUM_Right_Front")
	}
	HolderAttachLocalMat = {
		_FFILocalFuncs[97](this.SceneMediaIndex, HolderAttach[1]),
		[2] = _FFILocalFuncs[97](this.SceneMediaIndex, HolderAttach[2])
	}
	RopeSoftAttachLocalMat = {
		_FFILocalFuncs[97](this.SceneMediaIndex, RopeSoftAttach[1]),
		[2] = _FFILocalFuncs[97](this.SceneMediaIndex, RopeSoftAttach[2])
	}
	GrenadeIds = {}

	for _, name in pairs(this.GrenadeName) do
		table.insert(GrenadeIds, _EngineFuncs[272](this.SceneMediaIndex, name))
	end
end

function InitAmmo()
	ObjContainedCount = this.InitalAmmoInStock or ObjContainedCount

	UpdateDisplayedGrenade()
end

function InitStates()
	SetStateNetMode()
	SetState_Wrapper("Anim", "Empty")
	SetState_Wrapper(0, "Idle")
end

function InitAnims()
	ANIM_Set_Wrapper(1, true)
	ANIM_SetSpeedFactor(0)
end

function IsSlingshot()
	return true
end

function InitAI(object)
	this = object
	this.MotionUseGraphicPivot = true

	LIB_Init()
	_EngineFuncs[180](this.MotionID, true)
	InitDummies()
	InitAmmo()
	InitStates()
	InitScreen(ObjContainedCount, this.AmmoToWarn)
	initTeamColor(this.TeamColorNodes)
	_FFILocalFuncs[103](this.SceneMediaIndex, Grenade, true)
	DisplayRopes(false)
	DISABLINGWP_SetCallback(OnDisablingChanged)
	UpdateNetProxy()
	ANIM_LogOutList()

	LazerPointerID = _EngineFuncs[272](this.SceneMediaIndex, "AimPointRef")

	CreatePointerRay()

	AimLocalOffset = this.AimLocalOffset or AimLocalOffset
end

TRG_MAPPING = {
	[175.0] = "UpdatePostMotion",
	[100.0] = "UpdateAI"
}

function UpdateAI()
	if not IsMaster() then
		DeadReconing()
	end

	ImpactAnalysis()
	LIB_Update()
	pulseObject()
	StateUpdate[0]()
	StateUpdate.Anim()
	updateTeamColorIllum()
	UpdateScreen()

	if IsMaster() then
		UpdateNetProxy()
	end
end

function UpdateHead()
	local myMatrix = _FFILocalFuncs[78](this.MotionID)
	local grenadeHolderMat = _EngineFuncs[285](this.SceneMediaIndex, GrenadeHolder)
	local HeadPivotPointMat = _EngineFuncs[285](this.SceneMediaIndex, HeadPivotPoint)
	local headAttachPosRef = nil

	if not this.UseDirectDirectionForHead then
		headAttachPosRef = SpawnLocalMat * myMatrix
	else
		headAttachPosRef = _EngineFuncs[285](this.SceneMediaIndex, HeadAttachRef):Clone()

		if this.AimStableOnGrab then
			headAttachPosRef.T = _EngineFuncs[285](this.SceneMediaIndex, this.Object) * AimLocalOffset
		else
			headAttachPosRef.T = headAttachPosRef * AimLocalOffset
		end
	end

	local headDelta = headAttachPosRef.T - grenadeHolderMat.T
	local headLocalForward = nil

	if headDelta:Norm() ~= 0 then
		headLocalForward = headDelta * _FFILocalFuncs[159](myMatrix)
	else
		headLocalForward = Vector4(0, 1, 0, 0)
	end

	local stretch = headLocalForward:Norm()
	headLocalForward.z = math.min(math.max(-this.HeadVerticalAngleClamp, headLocalForward.z), this.HeadVerticalAngleClamp)
	headLocalForward = headLocalForward * math.min(math.max(0, stretch), 100) / 40
	local headForward = (headLocalForward * myMatrix):Normalize()
	local headUp = myMatrix.K
	local headAttachMat = _FFILocalFuncs[145](headForward, headUp, HeadPivotPointMat.T)

	if IsInStates("Anim", "Restart") then
		local animRatio = math.min(1, AnimTimer / 500)
		local globalOldHeadAttachMat = OldHeadAttachMat * _EngineFuncs[285](this.SceneMediaIndex, HeadAttachRefParent)
		headAttachMat = _FFILocalFuncs[156](globalOldHeadAttachMat, myMatrix, animRatio)
		headAttachMat.T = HeadPivotPointMat.T
	else
		local ratio = (headLocalForward:Norm() - 25) / 45
		ratio = math.min(math.max(0, ratio), 1)

		if not this.UseDirectDirectionForHead then
			headAttachMat = _FFILocalFuncs[156](myMatrix, headAttachMat, ratio)
		elseif stretch < 3 then
			headAttachMat = myMatrix:Clone()
		end

		headAttachMat.T = HeadPivotPointMat.T
		OldHeadAttachMat = headAttachMat * _FFILocalFuncs[159](_EngineFuncs[285](this.SceneMediaIndex, HeadAttachRefParent))
	end

	local visualTransformScale = _FFILocalFuncs[69](this.MotionID).J:Norm()
	headAttachMat = headAttachMat * visualTransformScale
	local localHeadAttachRefMat = headAttachMat * _FFILocalFuncs[159](_EngineFuncs[285](this.SceneMediaIndex, HeadAttachRefParent))
	local localHeadMovingPartsVMat = headAttachMat * _FFILocalFuncs[159](_EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsVParent))
	local localHeadPivotPointMat = _FFILocalFuncs[97](this.SceneMediaIndex, HeadPivotPoint)
	localHeadAttachRefMat.T = localHeadPivotPointMat.T
	localHeadMovingPartsVMat.T = localHeadPivotPointMat.T

	_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, HeadAttachRef, localHeadAttachRefMat)
	_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, HeadMovingPartsV, localHeadMovingPartsVMat)
	_EngineFuncs[286](this.SceneMediaIndex)
end

function UpdateRope(side)
	local matrix = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV)
	local originalMat = matrix:Clone()
	local ropeAttachID = RopeAttach[side]
	local ropeSoftAttachID = RopeSoftAttach[side]
	local holderAttachID = HolderAttach[side]
	local AttachRefID = AttachRef[side]
	local localHolderMat = HolderAttachLocalMat[side]
	local localRopeSoftAttachMat = RopeSoftAttachLocalMat[side]
	local attachPosRef = _EngineFuncs[285](this.SceneMediaIndex, AttachRefID)
	local grenadeHolderMat = _EngineFuncs[285](this.SceneMediaIndex, GrenadeHolder)
	local holderMat = localHolderMat * grenadeHolderMat
	local delta = attachPosRef.T - holderMat.T
	local deltaDir = delta:Normalize(true)
	local localForward = (deltaDir * _FFILocalFuncs[159](matrix)):Normalize()
	localForward.x = 0

	if localForward:Norm() < 0.5 then
		localForward = Vector4(0, 1, 0, 0)
	end

	local forward = (localForward * matrix):Normalize()
	local up = (attachPosRef.I^forward):Normalize()
	local attachMat = _FFILocalFuncs[145](forward, up, attachPosRef.T)

	_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, ropeAttachID, attachMat)
	_CScript.S07840624901410160186188502349857039842514632527(this.SceneMediaIndex, ropeAttachID)

	local softAttachPos = attachMat * localRopeSoftAttachMat.T
	delta = softAttachPos - holderMat.T
	localForward = delta * _FFILocalFuncs[159](matrix)
	forward = (localForward * matrix):Normalize()
	StretchingFactor = math.max(StretchingFactor, 0.7)
	local softAttachMat = _FFILocalFuncs[145](forward, up, softAttachPos)
	softAttachMat.K = softAttachMat.K * StretchingFactor
	softAttachMat.I = softAttachMat.I * StretchingFactor

	_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, ropeSoftAttachID, softAttachMat)
	_CScript.S07840624901410160186188502349857039842514632527(this.SceneMediaIndex, ropeSoftAttachID)

	holderMat = _FFILocalFuncs[145](forward, softAttachMat.K, holderMat.T)
	holderMat.K = holderMat.K * StretchingFactor
	holderMat.I = holderMat.I * StretchingFactor

	_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, holderAttachID, holderMat)
	_CScript.S07840624901410160186188502349857039842514632527(this.SceneMediaIndex, holderAttachID)
end

function UpdateHolder()
	if not IsInStates("Anim", "Empty") then
		local matrix = _EngineFuncs[285](this.SceneMediaIndex, this.Object)
		local isGrenadeAttached = IsGrenadeInHolder

		if Object then
			local pos = (SpawnLocalMat * matrix).T
			local objPos = _FFILocalFuncs[79](Object.MotionID)
			local dist = (objPos - pos):Norm()
			isGrenadeAttached = IsGrenadeInHolder and dist <= 200
		end

		local attachPosR = _EngineFuncs[285](this.SceneMediaIndex, AttachRight).T
		local attachPosL = _EngineFuncs[285](this.SceneMediaIndex, AttachLeft).T
		local armCenter = (attachPosR + attachPosL) * 0.5
		local holderMat = SpawnLocalMat * matrix

		if Object and isGrenadeAttached then
			if Object.IsAttached then
				holderMat = SpawnLocalMat * matrix
			else
				holderMat = _FFILocalFuncs[78](Object.MotionID)
			end
		else
			local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
			local s = 0.1^dtfactor
			local wantedMat = SpawnLocalMat * matrix
			local axisAngle = _FFILocalFuncs[127](LastlocalHolderMat)
			axisAngle = _FFILocalFuncs[163](axisAngle, Vector4(0), s)
			holderMat = _FFILocalFuncs[125](axisAngle) * wantedMat
			local nextHolderPos = _FFILocalFuncs[163](LastlocalHolderMat.T, Vector4(0, 0, 0, 1), s)
			nextHolderPos = math.min(200, nextHolderPos:Norm()) * nextHolderPos:Normalize(true)
			nextHolderPos.w = 1
			holderMat.T = nextHolderPos * wantedMat
		end

		LastlocalHolderMat = holderMat * _FFILocalFuncs[159](SpawnLocalMat * matrix)

		_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, GrenadeHolder, holderMat)
		_CScript.S07840624901410160186188502349857039842514632527(this.SceneMediaIndex, GrenadeHolder)
	end
end

function UpdateRopes()
	_EngineFuncs[286](this.SceneMediaIndex)
	UpdateHolder()
	UpdateRope(2)
	UpdateRope(1)
end

function UpdatePointer()
	if PointerRay then
		if IsRayOn then
			if IsMaster() or _CScript.S06701413753424859944311602349857039() then
				local fromPos, dir = _getShotParams()
				AimOrigin = fromPos:Clone()
				local aimPos = nil

				if this.AimStableOnGrab then
					aimPos = _EngineFuncs[285](this.SceneMediaIndex, this.Object) * AimLocalOffset
				else
					aimPos = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV) * AimLocalOffset
				end

				AimDirection = (aimPos - fromPos):Normalize()
				AimDist = (aimPos - fromPos):Norm()
			elseif NetProxy.RayHitPoint then
				AimOrigin = GetOtherHandCenter()

				if AimOrigin then
					AimDirection = (NetProxy.RayHitPoint - AimOrigin):Normalize()
				end
			end

			if AimOrigin and AimDirection then
				local up = AimDirection.z > 0.9 and Vector4(1, 0, 0) or Vector4(0, 0, 1)
				local mat = _FFILocalFuncs[145](AimDirection, up, AimOrigin)

				_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, LazerPointerID, mat)

				if IsMaster() then
					NetProxy.RayHitPoint = laserPointerHitPoint or AimOrigin + AimDirection * 5000
				end
			end
		else
			NetProxy.RayHitPoint = false
		end
	end
end

function UpdatePostMotion()
	local matrix = _FFILocalFuncs[78](this.MotionID)

	LIB_UpdatePostMotion()

	local updateVisuals = true
	local cameraMat = _EngineFuncs[352](this.World, 10)

	if cameraMat then
		local distance = (matrix.T - cameraMat.T):Norm()

		if distance > 10000 then
			updateVisuals = false
		end
	else
		updateVisuals = false
	end

	UpdateHead()

	if updateVisuals then
		ANIM_Update()
		_EngineFuncs[286](this.SceneMediaIndex)
	end

	UpdateRopes()
	UpdatePointer()

	if PlayerLUA then
		local fromPos = _getShotParams()
		local aimPos = nil

		if this.AimStableOnGrab then
			aimPos = _EngineFuncs[285](this.SceneMediaIndex, this.Object) * AimLocalOffset
		else
			aimPos = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV) * AimLocalOffset
		end

		local direction = (aimPos - fromPos):Normalize()
		local dist = (aimPos - fromPos):Norm()
		local aimInfo = {
			fromPos = fromPos:Clone(),
			dir = direction:Clone(),
			dist = dist,
			toPos = aimPos:Clone()
		}

		_EngineFuncs[353](-1, 8, aimInfo)
	end

	if IsInStates(0, "Aim") then
		AimUpdatePostMotion()
	end
end

function _getShotParams()
	local attachPosR = _EngineFuncs[285](this.SceneMediaIndex, AttachRight).T
	local attachPosL = _EngineFuncs[285](this.SceneMediaIndex, AttachLeft).T
	local fromPos = nil

	if Object then
		fromPos = _EngineFuncs[285](Object.SceneMediaIndex, Object.Object).T
	elseif IsMaster() then
		local handCol = _EngineFuncs[352](PlayerLUA, 9)

		if handCol then
			fromPos = _FFILocalFuncs[78](handCol[OtherHand]) * Vector4(0, 0, -5, 1)
		else
			fromPos = Vector4(0, 0, 0, 1)
		end
	else
		local handMat = _EngineFuncs[352](PlayerLUA, 8)

		if handMat then
			fromPos = handMat[OtherHand] * Vector4(0, 0, -5, 1)
		else
			fromPos = Vector4(0, 0, 0, 1)
		end
	end

	local toPos = nil

	if this.AimStableOnGrab then
		toPos = _EngineFuncs[285](this.SceneMediaIndex, this.Object) * AimLocalOffset
	else
		toPos = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV) * AimLocalOffset
	end

	local dir = toPos - fromPos
	local dist = dir:Norm()

	dir:Normalize()

	return fromPos, dir, dist, toPos
end

function GetOtherHandCenter()
	local handCenter = nil

	if IsMaster() then
		local handCol = _EngineFuncs[352](PlayerLUA, 9)
		handCenter = _FFILocalFuncs[78](handCol[OtherHand]) * Vector4(0, 0, -5, 1)
	else
		local handMat = _EngineFuncs[352](PlayerLUA, 8)

		if handMat then
			handCenter = handMat[OtherHand] * Vector4(0, 0, -5, 1)
		end
	end

	return handCenter
end

function GetOwner()
	return NetProxy.GrabBy
end

function isObjectReleasedByRubber(dir, dist)
	local frontDir = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV).J
	local onFrontDist = frontDir * dir * dist

	return onFrontDist < -this.MunitionRadius
end

function isObjectThrownByRubber(dir, dist)
	local frontDir = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV).J
	local onFrontDist = frontDir * dir * dist

	return this.DeployLength < onFrontDist
end

local function ExcludeObjsFromCollision_BEGIN(...)
	ExcludedFromCollision = {
		...
	}

	for _, obj in ipairs(ExcludedFromCollision) do
		if obj then
			_CScript.S0467118910236047093347400234985703984251463252784819949(Object.MotionID, obj)
		end
	end
end

local function ExcludeObjsFromCollision_END()
	for _, obj in ipairs(ExcludedFromCollision) do
		_CScript.S0580085314937125031859100234985703984251463252784819949573(Object.MotionID, obj)
	end

	ExcludedFromCollision = {}
end

function UpdateDisplayedGrenade()
	for key, id in pairs(GrenadeIds) do
		local isHidden = ObjContainedCount <= key

		_FFILocalFuncs[103](this.SceneMediaIndex, id, isHidden, true)
	end
end

function DisplayRopes(doDisplay)
	_FFILocalFuncs[103](this.SceneMediaIndex, Rope, not doDisplay)

	DisplayRope = doDisplay
end

function DisplayScreen()
	local objmat = _FFILocalFuncs[78](this.MotionID)
	local mat = objmat:Clone() * 3

	_CScript.S04120815170287079325687302349857039842514632527848199(mat, Vector4(0, math.pi / 2, 0))
	_CScript.S04120815170287079325687302349857039842514632527848199(mat, Vector4(0, 0, math.pi / 2))
	_CScript.S04120815170287079325687302349857039842514632527848199(mat, Vector4(-math.pi / 8, 0, 0))

	mat.T = objmat.T + objmat * Vector4(28, -10, -1.5)

	_EngineFuncs[286](Screen_Scene, mat)
	AddFBXToScene(Screen_Scene)
end

function FormatNumberToText(input)
	local output = input

	if input < 10 then
		output = "0" .. output
	end

	return output
end

function IdleEnter()
	if SpawningObject then
		return
	end

	if Object and not Object.IsAttached then
		AttachObj()
	end
end

function IdleUpdate()
	if SpawningObject then
		return
	end
end

function IdleExit()
	if SpawningObject then
		return
	end
end

function WaitGrabGrenadeEnter()
	if SpawningObject then
		return
	end

	if IsMaster() and IsInStates("Anim", "Empty") and ObjContainedCount ~= 0 then
		SetState_Wrapper("Anim", "AnimIdle")
	end

	if Object and not Object.IsAttached then
		AttachObj()
	end
end

function WaitGrabGrenadeUpdate()
	if SpawningObject then
		return
	end

	if IsMaster() and Object and Object.IsGrabbed then
		SetState_Wrapper(0, "Aim")
	end
end

function CreatePointerRay()
	local pointerRadius = 0.5

	if IsMaster() then
		pointerRadius = 0.1
	end

	local objectToExclude = nil

	if PlayerLUA then
		objectToExclude = _EngineFuncs[357](PlayerLUA, "Body_GetAllMotion")

		table.insert(objectToExclude, this.MotionID)

		if Object then
			table.insert(objectToExclude, Object.MotionID)
		end

		local headcol = _EngineFuncs[352](PlayerLUA, 11)

		if headcol then
			local handcol = _EngineFuncs[352](PlayerLUA, 9)
			local torsocol = _EngineFuncs[352](PlayerLUA, 12)

			table.insert(objectToExclude, handcol[Hand])
			table.insert(objectToExclude, handcol[OtherHand])
			table.insert(objectToExclude, headcol)
			table.insert(objectToExclude, torsocol)
		end
	else
		objectToExclude = {
			this.MotionID
		}
	end

	if not PointerRay then
		PointerRay = _EngineFuncs[359](MAN_POINTERRAY, "getNewRay", pointerRadius, 5000, Vector4(1, 0.5, 0.5) * 0.25, Vector4(1, 0.5, 0.5) * 0.1, 5, 1, objectToExclude, 5000, this.SceneMediaIndex, LazerPointerID, Matrix())
	else
		_EngineFuncs[356](MAN_POINTERRAY, "overrideRayParams", PointerRay, {
			radius = pointerRadius
		})
		_EngineFuncs[356](MAN_POINTERRAY, "updateGoThrough", PointerRay, objectToExclude)
	end
end

function AimEnter()
	IsRayOn = false

	_EngineFuncs[356](MAN_POINTERRAY, "overrideRayParams", PointerRay, {
		enabled = IsRayOn
	})

	LastDist = 0
	LastDistRumble = 0

	if not SpawningObject then
		DetachObj()
	end

	DeployAnimRatio = 0
	ThrowAnimRatio = 0
end

function AimUpdate()
	if not PlayerLUA then
		return
	end

	if not SpawningObject and Object then
		local fromPos, dir, dist, toPos = _getShotParams()
		local originPos = nil

		if this.AimStableOnGrab then
			originPos = _EngineFuncs[285](this.SceneMediaIndex, this.Object) * AimLocalOffset
		else
			originPos = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV) * AimLocalOffset
		end

		local originDist = (originPos - fromPos):Norm()
		local originDir = (originPos - fromPos):Normalize(true)
		IsThrowable = isObjectThrownByRubber(originDir, originDist)
		local frontDir = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV).J
		local originDistOnJ = frontDir * (originPos - fromPos)

		if not originPos or not fromPos or not frontDir then
			_EngineFuncs[351]("[GPP][MORGAN]One of these value is nil: ", originPos, fromPos, frontDir)
		end

		local wasOn = IsRayOn

		if IsThrowable then
			IsRayOn = true
		else
			IsRayOn = false
		end

		if wasOn ~= IsRayOn then
			_EngineFuncs[356](MAN_POINTERRAY, "overrideRayParams", PointerRay, {
				enabled = IsRayOn
			})

			if IsRayOn then
				_EngineFuncs[356](Object.LUA, "OnAimEnter")
			else
				_EngineFuncs[356](Object.LUA, "OnAimExit")
			end
		end

		local positiveOriginDistOnJ = math.max(0, originDistOnJ)
		local distFactor = positiveOriginDistOnJ / (100 + this.MunitionRadius * 2)
		local distPercentage = 100 * distFactor

		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Wea_SlingShot_HandDistance", distPercentage)

		local dt = _CScript.S0920048163272665575829650234985703984() / 1000
		local speedFactor = math.abs(LastDist - positiveOriginDistOnJ) / dt

		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Wea_Slingshot_HandSpeed", speedFactor)

		LastDist = positiveOriginDistOnJ

		if IsMaster() then
			local color1 = _FFILocalFuncs[163](Vector4(0), BaseColor, math.max(0, math.min(1, distFactor / 0.39)))
			local color2 = _FFILocalFuncs[163](Vector4(0), BaseColor, math.max(0, math.min(1, distFactor / 0.39 - 0.3)))
			local color3 = _FFILocalFuncs[163](Vector4(0), BaseColor, math.max(0, math.min(1, distFactor / 0.39 - 0.63)))

			_EngineFuncs[356](TEXTSCREEN_MANAGER, "SetColor", ScreenID, Stretch1Img, color1)
			_EngineFuncs[356](TEXTSCREEN_MANAGER, "SetColor", ScreenID, Stretch2Img, color2)
			_EngineFuncs[356](TEXTSCREEN_MANAGER, "SetColor", ScreenID, Stretch3Img, color3)

			if math.abs(dist - LastDistRumble) > 3 then
				INPUT_RumbleSet(OtherHand, 1, 0)

				LastDistRumble = dist
			end
		end
	end
end

function AimUpdatePostMotion()
	if not PlayerLUA then
		return
	end

	if not SpawningObject and Object and IsMaster() and Object and not Object.IsGrabbed then
		if IsThrowable and not IsShootDisabled then
			local originPos = nil

			if this.AimStableOnGrab then
				originPos = _EngineFuncs[285](this.SceneMediaIndex, this.Object) * AimLocalOffset
			else
				originPos = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV) * AimLocalOffset
			end

			local frontDir = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV).J
			local delta = originPos - _EngineFuncs[285](this.SceneMediaIndex, this.Object) * SpawnLocalMat.T
			local onFrontDelta = frontDir * delta
			local originDist = Object.AimDist - onFrontDelta
			local originDir = Object.AimDirection
			local velocity = nil

			if INPUT_IsPadMode() then
				velocity = _CScript.S026414473385570074520150023498(this.MinImpulse, this.MaxImpulse, PadForceRatio) * originDir:Normalize(true)
			else
				velocity = _CScript.S026414473385570074520150023498(this.MinImpulse, this.MaxImpulse, math.min(math.max(0, originDist / 65), 1)^this.ImpulsePow) * originDir:Normalize(true)
			end

			_EngineFuncs[349]("[SLINGSHOT] Shoot ", velocity)

			local shootInfos = {
				Velocity = velocity,
				Position = Object.AimOrigin,
				Dist = originDist
			}

			SetState_Wrapper(0, "Shoot", shootInfos)
		else
			IsShootDisabled = false

			SetState_Wrapper(0, "WaitGrabGrenade")
		end
	end
end

function AimExit()
	if IsMaster() then
		_EngineFuncs[356](TEXTSCREEN_MANAGER, "SetColor", ScreenID, Stretch1Img, Vector4(0))
		_EngineFuncs[356](TEXTSCREEN_MANAGER, "SetColor", ScreenID, Stretch2Img, Vector4(0))
		_EngineFuncs[356](TEXTSCREEN_MANAGER, "SetColor", ScreenID, Stretch3Img, Vector4(0))
	end

	IsRayOn = false

	_EngineFuncs[356](MAN_POINTERRAY, "overrideRayParams", PointerRay, {
		enabled = IsRayOn
	})

	IsThrowable = nil
end

function ShootMandatoryReplicationCall()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Slingshot_Shot")
end

function ShootEnter(shootInfos)
	ShootMandatoryReplicationCall()
	_EngineFuncs[156](-1, this.NetID, "ShootMandatoryReplicationCall")
	ANIM_SetRatio(0)

	if SpawningObject then
		_EngineFuncs[351]("[SLINGSHOT]Shooting a not spawned grenade")

		return
	end

	LastLaunchedObjectOwner = GetOwner()

	_EngineFuncs[356](Object.LUA, "OnShootEnter", LastLaunchedObjectOwner, shootInfos.Position, shootInfos.Velocity, shootInfos.Dist)
	CerberusLogPlayerUseWeapon(shootInfos.Velocity:Normalize(true))

	if IsMaster() then
		TRACK_Shoot()

		if ObjContainedCount ~= -1 then
			ObjContainedCount = ObjContainedCount - 1

			RemoveWantedLoadedAmmo(1)
		end

		NetProxy.ShootTime = _CScript.S06610442268839753174928102349857039842()

		DisplayRopes(false)
	end

	ClearObject()
end

function MakeNoise(peerID)
	if IsMaster() then
		_EngineFuncs[156](-1, this.NetID, "MakeNoise", _CScript.S06470345929670131697729902349857039842())
	else
		local myMatrix = _FFILocalFuncs[78](this.MotionID)

		_EngineFuncs[387](240, peerID, myMatrix.T:Clone(), this.DetectionByShotRadius)
	end
end

function ShootUpdate()
	if IsMaster() then
		if PlayerLUA then
			SetState_Wrapper(0, "WaitGrabGrenade")
		else
			SetState_Wrapper(0, "Idle")
		end
	end

	IsGrenadeInHolder = false
end

function ShootExit()
	if IsMaster() then
		SetState_Wrapper("Anim", "Restart")
	end
end

local FirstSpawn = true

function SpawnEnter()
	AnimTimer = 0
	TimerBeforeSpawn = 0
	ReadyToGrab = false
end

function SpawnUpdate()
	if FirstSpawn or TimerBeforeSpawn < this.DeadTime then
		TimerBeforeSpawn = TimerBeforeSpawn + _CScript.S0920048163272665575829650234985703984()

		if FirstSpawn or this.DeadTime <= TimerBeforeSpawn then
			_FFILocalFuncs[103](this.SceneMediaIndex, Grenade, false)
			_EngineFuncs[349]("[Grenade]", _CScript.S03770792633994897650922102349857039842514(), " fake grenade is displayed")
			ANIM_Set_Wrapper(3)
			ANIM_SetRatio(0)
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Slingshot_AmmunitionLoaded")

			if FirstSpawn then
				TimerBeforeSpawn = this.DeadTime
				AnimTimer = this.AnimAmmoSpawnDuration or 250
				FirstSpawn = false
			end

			if IsMaster() then
				SpawnedObjCount = SpawnedObjCount + 1

				SpawnObject(SpawnedObjCount)
			end
		end
	else
		local animRatio = math.min(1, AnimTimer / (this.AnimAmmoSpawnDuration or 250))

		ANIM_SetRatio(animRatio)

		AnimTimer = AnimTimer + _CScript.S0920048163272665575829650234985703984()

		if IsMaster() and animRatio == 1 then
			SetState_Wrapper("Anim", "AnimIdle")
		end
	end
end

function SpawnExit()
	ReadyToGrab = true

	if not SpawningObject and Object then
		_EngineFuncs[356](Object.LUA, "Show")
	end

	_FFILocalFuncs[103](this.SceneMediaIndex, Grenade, true)
	_EngineFuncs[349]("[Grenade]", _CScript.S03770792633994897650922102349857039842514(), " fake grenade is hidden")

	if IsMaster() then
		DisplayRopes(true)

		if Hand then
			INPUT_RumbleSet(Hand, 20, 50, 0.2)
		end
	end
end

function AnimIdleEnter()
	return
end

function AnimIdleUpdate()
	if IsMaster() then
		if IsInStates(0, "Aim") then
			local fromPos, dir, dist = _getShotParams()
			local originPos = _EngineFuncs[285](this.SceneMediaIndex, this.Object) * SpawnLocalMat.T
			local originDist = (originPos - fromPos):Norm()
			local originDir = (originPos - fromPos):Normalize(true)
			local isThrowable = isObjectThrownByRubber(originDir, originDist)

			if isThrowable then
				SetState_Wrapper("Anim", "Stretching")
			else
				SetState_Wrapper("Anim", "Deploying")
			end
		elseif ObjContainedCount == 0 then
			SetState_Wrapper("Anim", "Empty")
		else
			TrySpawnObject()
		end
	end
end

function EmptyEnter()
	ANIM_Set_Wrapper(4)
	ANIM_SetSpeedFactor(0)
	ANIM_SetRatio(0)

	AnimTimer = 0

	_CScript.S07840624901410160186188502349857039842514632527(this.SceneMediaIndex, GrenadeHolder)
end

function EmptyUpdate()
	local animRatio = math.min(1, AnimTimer / 250)

	ANIM_SetRatio((1 + math.cos(2 * math.pi * AnimTimer / 2000)) / 2)
	ANIM_SetRatio(animRatio)

	AnimTimer = AnimTimer + _CScript.S0920048163272665575829650234985703984()
end

function DeployingEnter(startRatio)
	startRatio = startRatio or 0

	ANIM_Set_Wrapper(1)
	ANIM_SetSpeedFactor(0)
	ANIM_SetRatio(startRatio)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Slingshot_TensionMetal_Lp")
end

function DeployingUpdate()
	if not IsInStates(0, "Aim") then
		if IsMaster() then
			SetState_Wrapper("Anim", "Restart", LastAnimRatio)
		end
	else
		local fromPos, dir, dist = _getShotParams()
		local originPos = _EngineFuncs[285](this.SceneMediaIndex, this.Object) * SpawnLocalMat.T
		local originDist = (originPos - fromPos):Norm()
		local originDir = (originPos - fromPos):Normalize(true)
		local isThrowable = isObjectThrownByRubber(originDir, originDist)
		local frontDir = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV).J
		local originDistOnJ = frontDir * (originPos - fromPos)
		local animRatio = 0

		if frontDir * originDir > 0 then
			animRatio = math.min(1, originDistOnJ / this.DeployLength)
		end

		ANIM_SetRatio(animRatio)

		LastAnimRatio = animRatio

		if IsMaster() and isThrowable then
			SetState_Wrapper("Anim", "Stretching")
		end
	end
end

function DeployingExit()
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Slingshot_TensionMetal_Lp")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Slingshot_Armed")
end

function StretchingEnter(startRatio)
	StartRatio = startRatio or 0
	LastAnimRatio = StartRatio

	ANIM_Set_Wrapper(2)
	ANIM_SetSpeedFactor(0)
	ANIM_SetRatio(StartRatio)
	_CScript.S089911207579056319704596023498570(this.SndID, this.StretchSoundPlay or "Play_Wea_Slingshot_Tension")
end

function StretchingUpdate()
	if not IsInStates(0, "Aim") then
		if IsMaster() then
			SetState_Wrapper("Anim", "Restart", LastAnimRatio)
		end
	else
		local fromPos, dir, dist = _getShotParams()
		local originPos = _EngineFuncs[285](this.SceneMediaIndex, this.Object) * SpawnLocalMat.T
		local originDist = (originPos - fromPos):Norm()
		local originDir = (originPos - fromPos):Normalize(true)
		local isThrowable = isObjectThrownByRubber(originDir, originDist)
		local frontDir = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV).J
		local originDistOnJ = frontDir * (originPos - fromPos)
		local animRatio = math.max(0, math.min(1, (originDistOnJ - this.DeployLength) / 100))
		StretchingFactor = 1 - animRatio

		ANIM_SetRatio(animRatio)

		LastAnimRatio = animRatio

		if IsMaster() and not isThrowable then
			SetState_Wrapper("Anim", "Deploying", 1)
		end
	end
end

function StretchingExit()
	StretchingFactor = 1

	_CScript.S089911207579056319704596023498570(this.SndID, this.StretchSoundStop or "Stop_Wea_Slingshot_Tension")
end

function RestartEnter(startRatio)
	StartRatio = startRatio or 1
	LastAnimRatio = StartRatio

	ANIM_Set_Wrapper(1)
	ANIM_SetSpeedFactor(0)
	ANIM_SetRatio(StartRatio)

	AnimTimer = (1 - StartRatio) * 500
end

function RestartUpdate()
	local dt = _CScript.S0920048163272665575829650234985703984()
	AnimTimer = AnimTimer + dt
	local animRatio = 1 - math.min(1, AnimTimer / 500)

	ANIM_SetRatio(animRatio)

	if animRatio < 0.001 and IsMaster() then
		SetState_Wrapper("Anim", "AnimIdle")
	end
end

function TrySpawnObject()
	if not Object and not SpawningObject then
		local timeSinceLastSpawn = _CScript.S06610442268839753174928102349857039842() - LastSpawnTime

		if timeSinceLastSpawn >= 50 then
			local canSpawnNewGrenade = false

			if ObjContainedCount > 0 then
				canSpawnNewGrenade = true
			elseif ObjContainedCount == -1 then
				canSpawnNewGrenade = true
			end

			if canSpawnNewGrenade and CanReload then
				SetState_Wrapper("Anim", "Spawn")
			end
		end
	end
end

function SpawnObject(id)
	local matrix = _FFILocalFuncs[78](this.MotionID)
	local grenadeMat = SpawnLocalMat * matrix
	local objectNetName = this.NetName .. ":spawned:" .. id

	SLINGSHOT_LogOut("spawn ", objectNetName)

	local sceneID = InstanciateTemplate(this.World, objectNetName, this.ObjectToSpawn, grenadeMat, nil, "OnObjSpawn")
	SpawningObject = true
	LastSpawnTime = _CScript.S06610442268839753174928102349857039842()
end

function OnObjSpawn(sceneID)
	local scene = _EngineFuncs[357](this.World, "WORLD_AI_GetSceneFromSceneId", sceneID)
	local lua = scene.Objects[1].LUAMediaIndex
	local netName = scene.Objects[1].LUAMediaIndex
	local objMotion = LUA_GetMotionID(lua)
	local objMediaSceneIndex = scene.Objects[1].SceneMediaIndex
	local objObject = scene.Objects[1].Object

	_EngineFuncs[356](lua, "SetSlingshot", this.WeaponID, GetOwner(), this.MotionID, _CScript.S03770792633994897650922102349857039842514(), SpawnLocalMat, Hand ~= nil)

	if IsInStates(0, "Shoot") then
		_EngineFuncs[356](lua, "OnShootEnter", LastLaunchedObjectOwner)
	end

	Object = {
		IsGrabbed = false,
		MotionID = objMotion,
		LUA = lua,
		SceneID = sceneID,
		SceneMediaIndex = objMediaSceneIndex,
		Object = objObject
	}
	IsGrenadeInHolder = true

	if not IsInStates("Anim", "Spawn") then
		_EngineFuncs[356](Object.LUA, "Show")
	end

	if IsInStates(0, "Idle", "WaitGrabGrenade") then
		AttachObj()
	end

	_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", lua, "OnObjectDestroyed", sceneID)

	SpawningObject = false

	UpdateDisplayedGrenade()
end

function OnObjectDestroyed(sceneID)
	if Object and sceneID == Object.SceneID then
		Object = nil

		SLINGSHOT_LogOut("Object = nil")
	end
end

function ClearObject()
	Object = nil

	SLINGSHOT_LogOut("Object = nil")
end

function ParamsFor2ndHandGrab()
	local obj = not IsInStates("Anim", "Spawn") and ReadyToGrab and not SpawningObject and Object and Object.IsAttached and Object.MotionID or nil

	return {
		mainHandReleaseObj = true,
		upoffset = -20,
		obj = obj,
		lposShoot = Vector4(55, -25, 10),
		lposIdle = Vector4(55, -25, 10),
		rot = -math.pi / 3,
		rotShoot = -math.pi / 3
	}
end

function ParamsForHandGrab()
	return {
		waitFor2ndHand = true,
		lposShoot = Vector4(35, -30, 30),
		lposIdle = Vector4(35, -30, 30)
	}
end

function HandCmdGetPivotPoint()
	local aimPos = nil

	if this.AimStableOnGrab then
		aimPos = _EngineFuncs[285](this.SceneMediaIndex, this.Object) * AimLocalOffset
	else
		aimPos = _EngineFuncs[285](this.SceneMediaIndex, HeadMovingPartsV) * AimLocalOffset
	end

	return {
		Pos = aimPos * _FFILocalFuncs[159](_FFILocalFuncs[78](this.MotionID)),
		Radius = this.Ps4Radius
	}
end

function AttachObj()
	if Object and not Object.IsAttached then
		SLINGSHOT_LogOut("AttachObj")
		_EngineFuncs[212](Object.MotionID, false)
		_EngineFuncs[356](Object.LUA, "SetIsAttached", true)

		if IsInStates(0, "WaitGrabGrenade") then
			ShowObjectHelper()
		end

		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_SlingShot_Equip_Mine")

		Object.IsAttached = true
	end
end

function DetachObj()
	if Object and Object.IsAttached then
		SLINGSHOT_LogOut("DetachObj")
		_EngineFuncs[212](Object.MotionID, true)
		_EngineFuncs[356](Object.LUA, "SetIsAttached", false)
		_CScript.S089911207579056319704596023498570(this.SndID, this.UnequipSound or "Play_Wea_SlingShot_Unquip_Mine")

		Object.IsAttached = false
	end
end

function AddAmmoInStock(value)
	if value == -1 or ObjContainedCount == -1 then
		ObjContainedCount = -1
	else
		local ammoToAdd = math.min(this.MaxAmmo - ObjContainedCount, value)

		if ammoToAdd > 0 then
			ObjContainedCount = ObjContainedCount + ammoToAdd

			AddWantedLoadedAmmo(ammoToAdd)
		end
	end
end

function SetAmmoInStock(value)
	local ammoToSet = math.min(this.MaxAmmo, value)
	ObjContainedCount = ammoToSet

	SetWantedLoadedAmmo(ammoToSet)
end

function GetAmmoInStock()
	return ObjContainedCount
end

function SetAndAddAmmoInStock(setValue, addValue)
	SetAmmoInStock(setValue)
	AddAmmoInStock(addValue)
end

function ShowObjectHelper()
	if PID_IsRealLocalPlayer(NetProxy.GrabBy) and Object and not INPUT_IsCursorMode() then
		_EngineFuncs[356](Object.LUA, "AddHelper", LOC("SLINGSHOT_GrabMe"))
	end
end

function HideObjectHelper()
	if Object then
		_EngineFuncs[356](Object.LUA, "RemoveHelper")
	end
end

function OnHandJustGrab(hand, playerLUA, playerID)
	EnableShootOnce()
	NET_SetMasterPrio(10)

	NetProxy.GrabBy = playerID
	IsGrabbed = true

	if Object then
		_EngineFuncs[356](Object.LUA, "SetOwner", NetProxy.GrabBy)
		_EngineFuncs[356](Object.LUA, "SwitchLightOn", true)

		ObjectOwner = NetProxy.GrabBy
	end

	ShowObjectHelper()
	ToggleScreen(true)
	setTeamColorFromPlayer(NetProxy.GrabBy)
	switchTeamColorIllum(true)

	if this.HandLerp then
		_EngineFuncs[356](playerLUA, "SetHandLerpFactor", hand, this.HandLerp)
	end

	if PointerRay then
		_EngineFuncs[356](MAN_POINTERRAY, "setRayColorFactor", PointerRay, INPUT_IsCursorMode() and PID_IsRealLocalPlayer(playerID) and 0.1 or nil)
	end

	return {
		OverrideGrabSound = "Play_Wea_SlingShot_HandGrab"
	}
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandGrabbed(hand, constraints, motionHand, playerLUA, isTryingToGrab)
	NET_SetMasterPrio(10)

	if IsInStates(0, "Idle") and not isTryingToGrab then
		Hand = hand
		OtherHand = Hand == 2 and 1 or 2
		PlayerLUA = playerLUA

		CreatePointerRay()
		SetState_Wrapper(0, "WaitGrabGrenade")

		PlayerNetID = LUA_GetNetID(playerLUA)
	end
end

function OnHandUngrab()
	HideObjectHelper()

	if Object then
		if Object and Object.IsGrabbed then
			_EngineFuncs[356](PlayerLUA, "DropObject", OtherHand)
		end

		_EngineFuncs[356](Object.LUA, "SwitchLightOn", false)
		_EngineFuncs[356](Object.LUA, "SetOwner", nil)

		ObjectOwner = nil
	end

	PlayerNetID = nil
	Hand = nil
	OtherHand = nil
	PlayerLUA = nil
	IsGrabbed = false

	switchTeamColorIllum(false)
	ToggleScreen(false)

	if not IsInStates(0, "Shoot") then
		SetState_Wrapper(0, "Idle")
	end
end

function OnDisablingChanged(disabled)
	ToggleScreen(not disabled)
	switchTeamColorIllum(not disabled)

	CanReload = not disabled
end

function OnGrenadeJustGrabbed(grenadeLUA)
	SLINGSHOT_LogOut("OnGrenadeJustGrabbed ", grenadeLUA, Object and Object.LUA == grenadeLUA)

	if Object and Object.LUA == grenadeLUA then
		Object.IsGrabbed = true
	end
end

function OnGrenadeUngrab(grenadeLUA)
	SLINGSHOT_LogOut("OnGrenadeUngrab ", grenadeLUA, Object and Object.LUA == grenadeLUA)

	if Object and Object.LUA == grenadeLUA then
		Object.IsGrabbed = false
		Object.AimOrigin = AimOrigin
		Object.AimDirection = AimDirection
		Object.AimDist = AimDist
	end
end

function UpdateNetProxy()
	if Object and Object.IsAttached ~= NetProxy.ObjectIsAttached then
		NetProxy.ObjectIsAttached = Object.IsAttached
	end

	if SpawnedObjCount ~= NetProxy.SpawnedObjCount then
		NetProxy.SpawnedObjCount = SpawnedObjCount
	end

	if PlayerNetID ~= NetProxy.PlayerNetID then
		NetProxy.PlayerNetID = PlayerNetID

		_EngineFuncs[349]("[GPP]##C951SLINGSHOT##C999 Sending PlayerNetID " .. tostring(NetProxy.PlayerNetID))
	end

	if Hand ~= NetProxy.HandSide then
		NetProxy.HandSide = Hand
	end

	if ObjContainedCount ~= NetProxy.ObjContainedCount then
		NetProxy.ObjContainedCount = ObjContainedCount
	end

	if DisplayRope ~= NetProxy.DisplayRope then
		NetProxy.DisplayRope = DisplayRope
	end
end

function OnReceiveData()
	if SpawnedObjCount < NetProxy.SpawnedObjCount then
		if Object then
			DetachObj()
		end

		SpawnedObjCount = NetProxy.SpawnedObjCount

		SpawnObject(SpawnedObjCount)
	end

	if Object and Object.IsAttached ~= NetProxy.ObjectIsAttached then
		if NetProxy.ObjectIsAttached then
			AttachObj()
		else
			DetachObj()
		end
	end

	if NetProxy.PlayerNetID ~= PlayerNetID then
		PlayerNetID = NetProxy.PlayerNetID
		PlayerLUA = _EngineFuncs[162](PlayerNetID)

		CreatePointerRay()
	end

	if NetProxy.HandSide ~= Hand then
		Hand = NetProxy.HandSide
		OtherHand = Hand == 2 and 1 or 2
	end

	if NetProxy.ObjContainedCount and ObjContainedCount ~= NetProxy.ObjContainedCount then
		ObjContainedCount = NetProxy.ObjContainedCount

		SetWantedLoadedAmmo(ObjContainedCount)
	end

	if NetProxy.DisplayRope ~= nil and DisplayRope ~= NetProxy.DisplayRope then
		DisplayRopes(NetProxy.DisplayRope)

		DisplayRope = NetProxy.DisplayRope
	end
end

function End()
	if Object then
		_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", Object.SceneID)
	end

	if PointerRay then
		_EngineFuncs[356](MAN_POINTERRAY, "freeRay", PointerRay)

		PointerRay = nil
	end
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function GetProjectileNonExplosionTriggerableMotionIDs()
	local resultList = {}

	if PlayerLUA ~= nil then
		resultList = _EngineFuncs[357](PlayerLUA, "Body_GetAllMotion")

		table.insert(resultList, this.MotionID)

		local headcol = _EngineFuncs[352](PlayerLUA, 11)

		if headcol then
			table.insert(resultList, headcol)
		end

		local handcol = _EngineFuncs[352](PlayerLUA, 9)

		if handcol then
			table.insert(resultList, handcol[1])
			table.insert(resultList, handcol[2])
		end

		local torsocol = _EngineFuncs[352](PlayerLUA, 12)

		if torsocol then
			table.insert(resultList, torsocol)
		end
	end

	return resultList
end

function EnableShootOnce()
	IsShootDisabled = false
end

function DisableShootOnce()
	IsShootDisabled = true
end

function SetPadForceRatio(value)
	PadForceRatio = math.min(math.max(0, value), 1)
end
