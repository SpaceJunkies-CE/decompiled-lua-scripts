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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")

if false then
	dofile(".\\LUA\\AI\\AI_BODY.LUA")
else
	dofile(".\\LUA\\AI\\AI_BODY_IK.LUA")
end

dofile(".\\LUA\\AI\\LIB_O2.LUA")
dofile(".\\LUA\\AI\\LIB_PC.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
dofile(".\\LUA\\AI\\LIB_HELMET.LUA")
dofile(".\\LUA\\AI\\LIB_SPAWN.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_PLUG.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_TEAM_MEDIA.LUA")
dofile(".\\LUA\\AI\\LIB_SKIN.LUA")
dofile(".\\LUA\\AI\\LIB_3C_CMD.LUA")
LUA_SetFlags(6)

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
RENDERLOOP = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP.LUA")
MANNET = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\AI\\MAN_NET.LUA")
DEBUGMENU = _CScript.S04260337395015127791801002349857(".\\LUA\\LIB_UI.LUA")
MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")
MANHUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
LUA_ManSave = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
ANTIPUKE_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_ANTIPUKE.LUA")
FADE_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FADE.LUA")
GAME_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
INTEL_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_VOIP = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VOIP.LUA")
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")
MAN_TRC = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_TRC.LUA")
TOGGLEHOLD = true
TOGGLEONLY = false
ANCHOR_ANYWHERE = false
ANCHOR_ON_WALL = false
IsNoSnoringMode = _CScript.S0012161490807920329185850234985703984251463("nosnoring")
IsPadMode = INPUT_IsPadMode()
IsCursorMode = INPUT_IsCursorMode()
NavigateWIthPad = _CScript.S0012161490807920329185850234985703984251463("dev") or IsPadMode

function InitPadPs4()
	IsPadMode = true
	NavigateWIthPad = true
	IsMovePs4 = false
end

function InitMovePs4()
	IsPadMode = false
	NavigateWIthPad = false
	IsMovePs4 = true
end

function OnInputChannelChange()
	IsPadMode = INPUT_IsPadMode()
	IsCursorMode = INPUT_IsCursorMode()
	NavigateWIthPad = _CScript.S0012161490807920329185850234985703984251463("dev") or IsPadMode
end

local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()
IsPs4 = PlatformIndex == 1 or PlatformIndex == 2
IsGravity = _CScript.S0012161490807920329185850234985703984251463("gravity")
local CacheSaves = {}

function InitCacheOptions()
	LeftHanded_Cache = _EngineFuncs[357](LUA_ManSave, "SAVE_GetCacheSlot", "LeftHanded")
	InvertStick_Cache = _EngineFuncs[357](LUA_ManSave, "SAVE_GetCacheSlot", "InvertStick")
end

function SetPlayerHeight(height)
	ScaleInputTranslation = 180 / height

	_EngineFuncs[349]("Set Scale Input Translation to " .. ScaleInputTranslation .. " - [height = " .. height .. "cm]")
end

function MyGetHeadToCameraMatrix()
	return MyVR_GetViewMatrix()
end

internal_AimMatrix = Matrix()
internal_AimMatrix.T.w = 1
AimMatrix = Matrix()
AimMatrix.T.w = 1
BodyYaw = 0

function MyVR_GetViewMatrix()
	return IsCursorMode and AimMatrix:Clone() or _FFILocalFuncs[260]()
end

function MyVR_IsHmdMounted()
	return _CScript.S09811270394213574386121902349857039()
end

MyVR_GetViewMatrix3C = MyVR_GetViewMatrix

function PreloadAI(object)
	this = object

	preLoadSlots()
	preloadArrow()
	PreloadO2()
	PreloadBody()
	preloadSpeedStreak()
	preloadJetpack()
	preloadZZ()
	PreloadHelmet()
	preLoadCrossair()

	SpawnParams = _EngineFuncs[357](GAME_MANAGER, "GetPlayerSpawnParams", object.PlayerID)

	INVENTORY_Preload()

	return MediasToPreload
end

ConstraintConstant = {
	Freedom = "CONSTANT"
}
ConstraintFree = {
	Freedom = "FREE"
}
local ConstraintAxes = {
	I = Vector4(1, 0, 0, 1),
	J = Vector4(0, 1, 0, 1),
	K = Vector4(0, 0, 1, 1)
}

local function NewConstraint(bodyA, bodyB, axe1, axe2)
	local self = {}
	local axe1 = ConstraintAxes[axe1]
	local axe2 = ConstraintAxes[axe2]
	local constraintID = nil

	function self._update(point, constT, constR)
		constR = constR or constT

		_EngineFuncs[196](constraintID, point, axe1, axe2, constT, constT, constT, constR, constR, constR)
	end

	function self._init(point, constT, constR)
		constR = constR or constT
		constraintID = _EngineFuncs[198](bodyA, bodyB, point, axe1, axe2, constT, constT, constT, constR, constR, constR)
		self.apply = self._update
	end

	function self.delete()
		_CScript.S0482175188097168046947620234985703984251463(constraintID)

		constraintID = nil
		self.apply = self._init
	end

	self.apply = self._init

	return self
end

function updateHandBindToObject(hand)
	local bindToObject = hand.bindToObject

	if bindToObject then
		local objmat = bindToObject.motionId and _FFILocalFuncs[78](bindToObject.motionId) or _EngineFuncs[285](bindToObject.mediaId, bindToObject.node)
		hand.properMat = bindToObject.lmat * objmat
	end

	hand.bindToObject = nil
end

function updateProperHandMat(hand)
	hand.properMat = hand.bodyConstraint.getProperHandMat(hand)
end

function GetStableHandMat(side)
	local hand = Hands[side]
	local mat = hand.properMat:Clone()

	if hand.norecoil then
		local ang, rot, t = table.unpack(hand.norecoil)
		local sT = mat.T:Clone()
		mat = mat * _FFILocalFuncs[159](rot)

		_FFILocalFuncs[153](mat, "K", -ang)

		mat.T = sT - t
	end

	return mat
end

function getProperHandMat(side)
	return Hands[side].properMat
end

function initSelfHandContact()
	HandContactRatio = 1
	local handR = Hands[2]
	local handL = Hands[1]
	handR.selfColError = Vector4()
	handL.selfColError = Vector4()
end

function smoothSelfHandContact()
	local handR = Hands[2]
	local handL = Hands[1]
	local tryingtoGrab = ishandstate(handR, "TryingToGrab") or ishandstate(handL, "TryingToGrab")
	local isGrabR = ishandstate(handR, "ObjectGrabbed", "TryingToGrab") and not handR.objectGrabbed.is2ndGrab
	local isGrabL = ishandstate(handL, "ObjectGrabbed", "TryingToGrab") and not handL.objectGrabbed.is2ndGrab
	local deformR = isGrabR and LUA_IsFlagPresent(handR.objectGrabbed.lua, 33554432)
	local deformL = isGrabL and LUA_IsFlagPresent(handL.objectGrabbed.lua, 33554432)

	if deformR or deformL or not tryingtoGrab then
		local isPushed = nil
		local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local bodymat = _FFILocalFuncs[78](this.MotionID)
		local objR = isGrabR and not LUA_IsFlagPresent(handR.objectGrabbed.lua, 16777216) and handR.objectGrabbed.col or handR.col
		local objL = isGrabL and not LUA_IsFlagPresent(handL.objectGrabbed.lua, 16777216) and handL.objectGrabbed.col or handL.col
		local contact = _FFILocalFuncs[74](objR, objL):Normalize()

		if contact:Norm() > 0 and not player.isQuickRotating then
			local pR = _FFILocalFuncs[79](handR.col)
			local pL = _FFILocalFuncs[79](handL.col)
			local dpR = handR.wantedG.T - pR
			local dpL = handL.wantedG.T - pL
			local dotR = contact * dpR
			local dotL = contact * dpL

			if dotL < 0 or dotR > 0 then
				isPushed = true
				local bothGrab = isGrabR and isGrabL
				local pushL = bothGrab and dotR or isGrabR and -dotL or 0
				local pushR = bothGrab and dotL or isGrabL and -dotR or 0
				local s = isGrabL and 0.95 or 0.8
				local wantedL = pL + (dpL + pushL * contact) * (1 - s^dtfactor)
				local s = isGrabR and 0.95 or 0.8
				local wantedR = pR + (dpR + pushR * contact) * (1 - s^dtfactor)
				local errR = wantedR - handR.wantedG.T
				local errL = wantedL - handL.wantedG.T
				local pushfactor = tryingtoGrab and 5 or 0.1

				if deformR then
					local shapes = _EngineFuncs[244](objR, objL)

					_EngineFuncs[384](handR.objectGrabbed.lua, "SetPushToDeform", errR * pushfactor, shapes)
				end

				if deformL then
					local shapes = _EngineFuncs[244](objL, objR)

					_EngineFuncs[384](handL.objectGrabbed.lua, "SetPushToDeform", errL * pushfactor, shapes)
				end

				local bodymatInv = _FFILocalFuncs[159](bodymat)
				handL.selfColError = errL * bodymatInv
				handR.selfColError = errR * bodymatInv
				handL.wantedG.T = wantedL
				handR.wantedG.T = wantedR
			end
		end

		if not isPushed then
			handR.wantedG.T = handR.wantedG.T + handR.selfColError * bodymat
			handL.wantedG.T = handL.wantedG.T + handL.selfColError * bodymat
			local s = 0.95^dtfactor
			handR.selfColError = handR.selfColError * s
			handL.selfColError = handL.selfColError * s
		end
	end
end

local function NewHandConstraint(bodyA, bodyB)
	local self = {
		grabbedIndex = -1
	}
	local constraintID = nil

	function self._update(targetAinB, grabbedBody)
		local grabbedIndex = grabbedBody and grabbedBody.col or -1

		_CScript.S04891777090930710354980602349857039842514632527848199495(constraintID, targetAinB, 10, 10, 15000, 15000, grabbedIndex)

		self.targetAinB = targetAinB:Clone()
		self.grabbedIndex = grabbedIndex
		self.grabbedInATeleport = self.grabbedIndex ~= -1 and _FFILocalFuncs[78](self.grabbedIndex) * _FFILocalFuncs[159](_FFILocalFuncs[78](bodyA)) or nil
	end

	function self.teleport(handmat)
		if self.grabbedIndex ~= -1 and self.targetAinB then
			local handmat = self.targetAinB * _FFILocalFuncs[78](bodyB)
			local objmat = self.grabbedInATeleport * handmat

			_CScript.S060516042476841237119268023498570398(self.grabbedIndex, objmat)
		end
	end

	function self.getProperHandMat(hand)
		if self.grabbedIndex ~= -1 then
			if hand.objectGrabbed and hand.objectGrabbed.isSemiStatic then
				return hand.objectGrabbed.lgrabInObj * _FFILocalFuncs[78](hand.objectGrabbed.col)
			end

			if not self.enabled then
				if not self.targetGrabbedInA then
					self.disable(true)
				end

				local motionId = self.grabbedIndex
				local handmat = self.targetAinB * _FFILocalFuncs[78](bodyB)
				local objmat = self.targetGrabbedInA * handmat

				_CScript.S055503704517618969523373023498570398425146325(motionId, objmat)

				local mat = _FFILocalFuncs[69](motionId) * objmat
				local lua = _CScript.S053800167471736753394882023498570(motionId)

				_EngineFuncs[359](lua, "SetObjectGMAT", mat)
			else
				local grabmat = hand.objectGrabbed and hand.objectGrabbed.grabmat

				if grabmat then
					local motionId = self.grabbedIndex
					local objmat = grabmat * _FFILocalFuncs[78](bodyA)
					local vmat = _FFILocalFuncs[69](motionId) * objmat

					_CScript.S055503704517618969523373023498570398425146325(motionId, objmat)

					local lua = _CScript.S053800167471736753394882023498570(motionId)

					_EngineFuncs[359](lua, "SetObjectGMAT", vmat)
				end
			end
		end

		return self.enabled and _FFILocalFuncs[78](bodyA) or self.targetAinB * _FFILocalFuncs[78](bodyB)
	end

	function self._init(targetAinB, grabbedBody)
		local grabbedIndex = grabbedBody and grabbedBody.col or -1
		constraintID = _CScript.S05061312655111695314710902349857039842514632527848199495(bodyA, bodyB, targetAinB, 10, 10, 15000, 15000, grabbedIndex)
		self.apply = self._update
		self.targetAinB = targetAinB:Clone()
		self.grabbedIndex = grabbedIndex
	end

	function self.removeGrabbedBody()
		if constraintID then
			_CScript.S04831460851847398273273002349857039842514632527848199495(constraintID)
		end
	end

	function self.delete()
		_CScript.S0482175188097168046947620234985703984251463(constraintID)

		constraintID = nil
		self.apply = self._init
	end

	function self.enable()
		if not self.enabled then
			self.enabled = true
			self.targetGrabbedInA = nil
		end
	end

	function self.disable(force)
		if self.enabled or force then
			self.targetGrabbedInA = self.grabbedIndex ~= -1 and _FFILocalFuncs[78](self.grabbedIndex) * _FFILocalFuncs[159](_FFILocalFuncs[78](bodyA)) or nil
			self.enabled = false
		end
	end

	self.apply = self._init
	self.enabled = true

	return self
end

function ObjectIsLikeStatic(body, lua)
	return _CScript.S05690214918219963317751702349857039(body) or lua and lua ~= -1 and LUA_IsFlagPresent(lua, 128) or _CScript.S05661396398764535823542302349857039842(body)
end

function mirrorLeftRight(matrix)
	return Matrix(-matrix.I, matrix.J, matrix.K, matrix.T)
end

local function QUAT_Scale(q, blend)
	return _FFILocalFuncs[138](Vector4(0, 0, 0, 1), q, blend)
end

function updateHandController(pad, side, controllerside)
	local hand = Hands[side]
	local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
	local dtfactor = dt * 90 / 1000
	local errorThres = hand.isErrorCol and 5 or 10
	local errorCol = (hand.wantedG.T - _FFILocalFuncs[79](hand.col)):Norm()
	hand.isErrorCol = not IsMovePs4 and errorThres < errorCol
	local showIt = not ishandstate(hand, "TryingToGrab") and (hand.isErrorIK or hand.isErrorCol or not hand.controllerInHand)
	showIt = showIt and not player.isQuickRotating
	local alpha = showIt and 1 or 0
	hand.controllerAlpha = _CScript.S026414473385570074520150023498(hand.controllerAlpha, alpha, 1 - 0.9^dtfactor)

	if player.isQuickRotating then
		hand.controllerAlpha = 0
	end
end

function updateHandControllers()
	if not IsPadMode then
		updateHandController(PAD1, 2, -1)
		updateHandController(PAD2, 1, 1)
	end
end

function displayHandController(pad, side)
	local hand = Hands[side]

	if hand.controllerAlpha > 0.01 then
		local ghost = Vector4(1, 1, 1, 1) * 0.3
		ghost.w = ghost.w * hand.controllerAlpha

		INPUT_DisplayController(side, hand.controllerAlpha, ghost, nil, _FFILocalFuncs[78](MotionBody))
	end
end

function displayHandControllers()
	if not IsPadMode then
		displayHandController(PAD1, 2)
		displayHandController(PAD2, 1)
	end
end

function IsGrabbedBy(col)
	if Hands[2].objectGrabbed and Hands[2].objectGrabbed.col == col then
		return 2
	elseif Hands[1].objectGrabbed and Hands[1].objectGrabbed.col == col then
		return 1
	end
end

function TriggerEnemyDetection()
	if not IsMasterPlayer() then
		local motionPosition = _FFILocalFuncs[79](this.MotionID)

		_EngineFuncs[387](240, this.PlayerID, motionPosition, this.DetectionByBoostRadius, nil, 2)
	end
end

function InitNetworkMaster()
	InitNetwork()
	_CScript.S0676138148195704660232000234985703984251463252(this.NetID, false)
	_CScript.S067505953168645176842141023498570398425146(this.NetID, 20)

	NetProxy.isHmdMounted = false
	NetProxy.VR_HmdHasBeenInit = false
	NetProxy.changeOfDir = 0
	NetProxy.HandMatrix = {}
	NetProxy.isGrabbingObject = {}
	NetProxy.isPreGrabbingObject = {}
	NetProxy.grabPressed = {}
	NetProxy.forcedGesture = {}
	NetProxy.thumbup = {}
	NetProxy.point = {}
	NetProxy.EquipmentCount = 0
	NetProxy.PlayerName = this.PlayerName

	if IsMasterPlayer() then
		NetProxy.PlayerName = _EngineFuncs[352](this.World, 12)

		_EngineFuncs[353](this.World, 2, this.NetID)
	end
end

function SendHandData(side, bodyMatInverse)
	local hand = Hands[side]
	local mat = getProperHandMat(side) or _FFILocalFuncs[78](hand.col)
	NetProxy.HandMatrix[side] = mat * bodyMatInverse
	NetProxy.isGrabbingObject[side] = hand.isGrabbingObject
	NetProxy.isPreGrabbingObject[side] = hand.isPreGrabbingObject
	NetProxy.grabPressed[side] = hand.grabPressed
	NetProxy.thumbup[side] = hand.thumbup
	NetProxy.point[side] = hand.point
	NetProxy.forcedGesture[side] = hand.externalForcedGestureForNet or hand.forcedGestureForNet
	hand.forcedGestureForNet = nil
	hand.externalForcedGestureForNet = nil
end

function UpdateNetProxy()
	local headMatL = MyVR_GetViewMatrix()
	headMatL = player.isHmdMounted and headMatL or getAfkHeadmat(headMatL)
	local bodyMat = _FFILocalFuncs[78](this.MotionID)

	if BodyYaw ~= 0 then
		headMatL = headMatL * bodyMat
		bodyMat = _FFILocalFuncs[153](bodyMat, "J", BodyYaw)
		headMatL = headMatL * _FFILocalFuncs[159](bodyMat)
	end

	bodyMat.T = headMatL.T * bodyMat
	headMatL.T = Vector4()
	local bodyMatInverse = _FFILocalFuncs[159](bodyMat)
	NetProxy.Matrix = bodyMat
	NetProxy.LinearSpeed = _FFILocalFuncs[65](this.MotionID)
	NetProxy.HeadMat = headMatL

	SendHandData(1, bodyMatInverse)
	SendHandData(2, bodyMatInverse)

	NetProxy.isHmdMounted = player.isHmdMounted
	NetProxy.VR_HmdHasBeenInit = VR_HmdHasBeenInit
	NetProxy.changeOfDir = LastChangeOfDir or 0
	NetProxy.Thrust = Thrusters.Thrust
	NetProxy.isBooster = player.isBooster
	NetProxy.isThrust = player.isThrust
	NetProxy.handsReplica = _EngineFuncs[456]()
end

function OnSendDataLib(ID)
	UpdateNetProxy()
end

CurrentNetFreq = 0

function OnReceiveData(ObjectID, SentTime)
	local dt = SentTime - (LastReceivePacketTime or SentTime)
	CurrentNetFreq = dt > 0 and 1000 / dt or 20
	LastReceivePacketTime = SentTime

	OnHelmetReceiveData()

	NetProxy.Matrix = _FFILocalFuncs[122](NetProxy.Matrix, NetProxy.Matrix.J, Vector4(0, 0, 1))
end

function IsPlayer()
	return true
end

function IsMaster()
	return this.Master
end

function IsMasterPlayer()
	return this.Master and not this.IsBot
end

function GetTeam()
	return GetPlayerTeam(this.PlayerID)
end

function PlayerAddFlag(flag)
	_EngineFuncs[239](MotionHead, flag)
	_EngineFuncs[239](MotionTorso, flag)
	_EngineFuncs[239](Hands[2].col, flag)
	_EngineFuncs[239](Hands[1].col, flag)
end

function PlayerRemoveFlag(flag)
	_EngineFuncs[237](MotionHead, flag)
	_EngineFuncs[237](MotionTorso, flag)
	_EngineFuncs[237](Hands[2].col, flag)
	_EngineFuncs[237](Hands[1].col, flag)
end

function UpdateGameManagerInfos()
	_EngineFuncs[359](PLAYER_MANAGER, "SetPlayerInfos", this.PlayerID, _CScript.S03770792633994897650922102349857039842514(), NetProxy.PlayerName)
end

Hands = {
	{
		side = 1
	},
	{
		side = 2
	}
}
Hands[1].otherHand = Hands[2]
Hands[2].otherHand = Hands[1]
local otherSide = {
	[1.0] = 2,
	[2.0] = 1
}
local lmat = _FFILocalFuncs[153](_FFILocalFuncs[153](_FFILocalFuncs[153](Matrix(), "J", -math.pi / 2 - math.pi / 20), "I", -math.pi / 4), "K", math.pi / 4)
lmat.T = Vector4(-35, -50, -15, 1)
local rmat = _FFILocalFuncs[153](_FFILocalFuncs[153](_FFILocalFuncs[153](Matrix(), "J", math.pi / 2 + math.pi / 20), "I", -math.pi / 4), "K", -math.pi / 4)
rmat.T = Vector4(35, -50, -15, 1)
DefaultHandMat = {
	lmat,
	rmat
}

function getDefaultHandMat(side)
	local f = _CScript.S09231836102136961342571202349857039() * 0.0005 * math.pi
	local bodymat = _FFILocalFuncs[78](MotionBody)
	bodymat.T = Vector4()
	local dmat = DefaultHandMat[side]
	local mat = dmat * bodymat
	mat.T = mat.T + _FFILocalFuncs[79](MotionHead)

	return mat
end

function initHands()
	initHand(1)
	initHand(2)
	initSelfHandContact()
	_CScript.S0467118910236047093347400234985703984251463252784819949(Hands[2].col, Hands[1].probe)
	_CScript.S0467118910236047093347400234985703984251463252784819949(Hands[1].col, Hands[2].probe)
	_CScript.S0467118910236047093347400234985703984251463252784819949(Hands[1].col, Hands[2].col)
	_CScript.S0467118910236047093347400234985703984251463252784819949(Hands[2].probe, Hands[1].probe)
	initHandError()
end

function initHand(side)
	local hand = Hands[side]
	hand.snapbone = _EngineFuncs[272](this.SceneMediaIndex, side == 1 and "BB_L_Hand" or "BB_R_Hand")
	hand.grabPressed = false
	hand.isGrabbingObject = false
	hand.isPreGrabbingObject = false
	hand.point = false
	hand.thumbup = false
	hand.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039() .. "Hand" .. side)

	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(Hands[side].SndID)
		_CScript.S089514360032763546075073023498570398(Hands[side].SndID)
	end)

	local event = side == 2 and "Play_F_Arm_Right" or "Play_F_Arm_Left"

	if IsMasterPlayer() then
		_CScript.S089911207579056319704596023498570(hand.SndID, event)
	end

	local colLocalPos = Vector4(0, 0, -7, 0)
	hand.probe = _EngineFuncs[203](Vector4(0), 15 * Body_GetScale())

	_CScript.S0606162006387041409085600234985703(hand.probe, "3C.Hand.Probe." .. side)
	_CScript.S0463039310274708585627600234985703984(hand.probe, 30 * Body_GetScale(), 10 * Body_GetScale(), Vector4())

	local mat = Matrix()
	mat.T = Vector4(30 * Body_GetScale() * (hand.side == 1 and -1 or 1), 0, 5)

	_FFILocalFuncs[153](mat, "K", math.pi / 2)
	_CScript.S06041411153315404838122102349857039842514(hand.probe, 2, mat)
	_EngineFuncs[241](hand.probe, 0)
	_EngineFuncs[231](hand.probe, 16384)

	if not ANCHOR_ON_WALL then
		_EngineFuncs[229](hand.probe, 64)
	end

	_EngineFuncs[212](hand.probe, false)

	hand.probeLocalPos = colLocalPos
	hand.col = _EngineFuncs[203](Vector4(0, 0, 0, 1), 4 * Body_GetScale())

	_CScript.S0606162006387041409085600234985703(hand.col, "3C.Hand.Col." .. side)
	_CScript.S06100168556463127162657602349857039842514(hand.col, 0)
	_CScript.S0600028349704561422736850234985703984251463(hand.col, 0)
	_CScript.S05810580630501412041485802349857039842514632(hand.col, 0)
	_EngineFuncs[195](hand.col, HAND_MASS)
	_FFILocalFuncs[70](hand.col, true)
	_EngineFuncs[225](hand.col, 8192)
	_CScript.S052116108867009035172967023498570398425146325278481994957(hand.col, true)
	OnLuaEnd(function ()
		_CScript.S0519022455702650213672750234985703984(hand.col)
		_CScript.S0519022455702650213672750234985703984(hand.probe)
	end)

	local tensor = Matrix() * 0.7

	_CScript.S0594130125732752382139170234985703984251463(hand.col, tensor)
	_CScript.S0467118910236047093347400234985703984251463252784819949(MotionHead, hand.col)
	_CScript.S0467118910236047093347400234985703984251463252784819949(MotionTorso, hand.col)
	_CScript.S0467118910236047093347400234985703984251463252784819949(hand.col, hand.probe)
	_CScript.S0467118910236047093347400234985703984251463252784819949(MotionHead, hand.probe)
	_CScript.S0467118910236047093347400234985703984251463252784819949(MotionTorso, hand.probe)
	updateHandPos(hand)

	hand.forcedRot = Matrix()
	hand.forcedRot2 = Matrix()
	hand.forcedRot3 = Matrix()
	hand.forcedTranslation = Vector4()
	hand.forcedAngle = 0
	hand.recoilRot = Vector4()
	hand.toShoot = 0

	setHandState(hand, "HandFree")
end

function InitHandConstraints()
	local handR = Hands[2]
	local handL = Hands[1]
	handR.bodyConstraint = NewHandConstraint(handR.col, MotionBody)
	handL.bodyConstraint = NewHandConstraint(handL.col, MotionBody)
end

FrictionSND = {}

function _initBodySound(obj, name, start, stop, rtpc, rumbleSide, delayTostop, rtpcfactor)
	local snd = _CScript.S089407029592557573503077023498570398(name .. "_Friction" .. _EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())
	FrictionSND[obj] = {
		wasFriction = false,
		id = snd,
		start = start,
		stop = stop,
		rtpc = rtpc,
		rumbleSide = rumbleSide,
		delayTostop = delayTostop or 100,
		rtpcfactor = rtpcfactor or 1
	}

	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(FrictionSND[obj].id)
		_CScript.S089514360032763546075073023498570398(FrictionSND[obj].id)
	end)
end

function initBodySound()
	_initBodySound(MotionTorso, "TORSO", "Play_MC_Fol_FrictionOnWall", "Stop_MC_Fol_FrictionOnWall", "RTPC_BodyFriction")
	_initBodySound(MotionHead, "HEAD", "Play_Mc_Fol_HelmetFrictionOnWall", "Stop_Mc_Fol_HelmetFrictionOnWall", "RTPC_HelmetFriction")
	_initBodySound(Hands[1].col, "HANDL", "Play_Mc_Fol_HandFrictionOnWall", "Stop_Mc_Fol_HandFrictionOnWall", "RTPC_HandFriction", 1, 200)
	_initBodySound(Hands[2].col, "HANDR", "Play_Mc_Fol_HandFrictionOnWall", "Stop_Mc_Fol_HandFrictionOnWall", "RTPC_HandFriction", 2, 200)
	_initBodySound("ObjL", "HANDOBJL", "Play_Mc_Fol_MetalFrictionOnWall", "Stop_Mc_Fol_MetalFrictionOnWall", "RTPC_WeapontFriction", 1, 100)
	_initBodySound("ObjR", "HANDOBJR", "Play_Mc_Fol_MetalFrictionOnWall", "Stop_Mc_Fol_MetalFrictionOnWall", "RTPC_WeapontFriction", 2, 100)
end

function stopAllBodysounds()
	if IsMasterPlayer() then
		_EngineFuncs[349]("Stop all body sound")

		for _, snd in pairs(FrictionSND) do
			_CScript.S089911207579056319704596023498570(snd.id, snd.stop)

			snd.wasFriction = false
		end
	end
end

function updateBodySound()
	if IsMasterPlayer() then
		local bodyspeed = _FFILocalFuncs[65](MotionBody)

		_CScript.S090313424021853155727062023498570398425146("RTPC_MoveSpeed_Player", math.min(100 * bodyspeed:Norm() / 100, 100))
		SoundImpactAnalysis(MotionTorso, "Suit")
		SoundImpactAnalysis(MotionHead, "Helmet")
		updateBodyFrictionSound(MotionTorso, bodyspeed)
		updateBodyFrictionSound(MotionHead, bodyspeed)
		updateBodyFrictionHand(1, bodyspeed)
		updateBodyFrictionHand(2, bodyspeed)
	end
end

function updateBodyFrictionHand(side, bodyspeed)
	local hand = Hands[side]
	local keyForObj = side == 1 and "ObjL" or "ObjR"

	if ishandstate(hand, "ObjectGrabbed") then
		updateBodyFrictionSound(keyForObj, bodyspeed, hand.objectGrabbed.col)
	else
		updateBodyFrictionSound(keyForObj, bodyspeed, nil, true)
		updateBodyFrictionSound(hand.col, bodyspeed)
	end
end

function updateBodyFrictionSound(key, bodyspeed, obj, forceStop)
	obj = obj or key
	local isFriction = false
	local contact = nil

	if not forceStop then
		contact = -_FFILocalFuncs[73](obj):Normalize()
		isFriction = bodyspeed:Norm() * contact:Norm() > 0
	end

	local snd = FrictionSND[key]

	if isFriction then
		if snd.rumbleSide then
			snd.dist = (snd.dist or 0) + _FFILocalFuncs[65](obj):Norm() * _CScript.S0920048163272665575829650234985703984() * 0.001

			if snd.dist > 20 then
				INPUT_RumbleSet(snd.rumbleSide, 2, 0)

				snd.dist = snd.dist % 20
			end
		end

		local pos = _FFILocalFuncs[79](obj)

		_CScript.S09070326096332005113306202349857039842514(snd.id, pos, contact)

		local rtpc = math.min(1, _FFILocalFuncs[65](MotionBody):Norm() / 600) * 100 * snd.rtpcfactor

		_CScript.S090802837791674067141196023498570398(snd.id, snd.rtpc, rtpc)
	end

	if isFriction ~= snd.wasFriction then
		snd.timerToStop = isFriction and snd.delayTostop or snd.timerToStop - _CScript.S0920048163272665575829650234985703984()

		if isFriction or snd.timerToStop < 0 then
			local event = isFriction and snd.start or snd.stop

			_CScript.S089911207579056319704596023498570(snd.id, event)

			snd.wasFriction = isFriction
		end
	end
end

function ForceRotStick(on)
	player.forceRotStick = on
end

function isModePro()
	local ismodePro = not player.forceRotStick and _EngineFuncs[352](WORLD_AI, 15) == 3

	return ismodePro
end

function updateHands(doRotateWithHands)
	local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
	local handR = Hands[2]
	local handL = Hands[1]
	handR.dt = dt
	handL.dt = dt

	updateHandPos(handR, dt)
	updateHandPos(handL, dt)
	updateHandButton(handR)
	updateHandButton(handL)
	updateHandProbes(handL, handR)
	updateHandState(handR)
	updateHandState(handL)

	handR.dropObject = false
	handL.dropObject = false

	if handL.objectGrabbed then
		handL.objectGrabbed.inputParams = nil
	end

	if handR.objectGrabbed then
		handR.objectGrabbed.inputParams = nil
	end

	update2HandsGrab(handL, handR, dt)
	smoothSelfHandContact()
	updateHandAnim(handR)
	updateHandAnim(handL)

	local clap = Body_AnimTwoHands()

	doClapMaster(handL, handR, clap)
	updateHandBodyConstraint(handL)
	updateHandBodyConstraint(handR)
	handsGrabbedToAnchor(handL, handR, dt)
	getHandErrors(handL, handR)
	updateHandSlots(handR)
	updateHandSlots(handL)
	updateHandSound(handR, dt)
	updateHandSound(handL, dt)
end

local LastClapTime = 0
local ClapDist = 0
slot33 = 0

function _doClap(posL, posR, vl, vr, clap, sndID)
	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local s = 0.8^dtfactor
	local doclap = clap and clap > 0
	local dir = posR - posL
	local wClapdist = doclap and dir:Norm() * 0.5 * clap * 0.8 or 0
	ClapDist = _CScript.S026414473385570074520150023498(wClapdist, ClapDist, s)
	dir = dir:Normalize() * ClapDist
	posR = posR - dir
	posL = posL + dir

	if doclap then
		local t = _CScript.S09231836102136961342571202349857039()
		local dist = (posR - posL):Norm()
		local v = -(vl:Norm() + vr:Norm()) * vl:Normalize(true) * vr:Normalize(true)

		if clap > 0.5 and dist < 5 and v > 100 and t - LastClapTime > 100 then
			LastClapTime = t

			_EngineFuncs[349](_CScript.S09170199977691478543139802349857039842(), "clap")

			if IsMasterPlayer() then
				_CScript.S089911207579056319704596023498570(sndID, "Play_Fol_Colision_Hand_clap")
			end
		end
	end

	return posL, posR
end

function doClapMaster(handL, handR, clap)
	local posL = handL.wantedG.T
	local posR = handR.wantedG.T
	local vl = _FFILocalFuncs[65](handL.col)
	local vr = _FFILocalFuncs[65](handR.col)
	handL.wantedG.T, handR.wantedG.T = _doClap(handL.wantedG.T, handR.wantedG.T, vl, vr, clap, handL.SndID)
end

local LastPosL = Vector4()
local LastPosR = Vector4()

function doClapSlave(matL, matR, clap)
	local dt = _CScript.S0920048163272665575829650234985703984() * 0.001
	local s = 0.3^(dt * 90)
	local posL = matL.T:Clone()
	local posR = matR.T:Clone()
	local vposL = _FFILocalFuncs[163](LastPosL, posL, s)
	local vposR = _FFILocalFuncs[163](LastPosR, posR, s)
	local vl = (vposL - LastPosL) / dt
	local vr = (vposR - LastPosR) / dt
	LastPosL = vposL:Clone()
	LastPosR = vposR:Clone()
	matL.T, matR.T = _doClap(posL, posR, vl, vr, clap, this.SndID)

	return matL, matR
end

TwoHandsGrab = nil

local function getHandPosOnLinearConstraint(gmat, constraint, objmat, dtfactor, gmatmain, wantedG2, gmat2Init, disabled)
	local current = gmat.T + gmat2Init.T - wantedG2.T
	local min = constraint.lmin * objmat
	local max = constraint.lmax * objmat
	local seg = max - min

	if not disabled then
		local mind = (min - gmatmain.T):Norm()
		local maxd = (max - gmatmain.T):Norm()
		local toMain = current - gmatmain.T
		local d = toMain:Norm()
		local t = toMain * seg > 0 and (d - mind) / (maxd - mind) or 0
		local l2 = seg:SqrNorm()
		local t2 = l2 == 0 and 0 or (current - min) * seg / l2
		t = math.min(math.max(0, math.min(t, t2)), 1)
		speedmin = -constraint.speedpull * dtfactor
		speedmax = constraint.speedpush * dtfactor
		TwoHandsGrab.t = TwoHandsGrab.t or t
		TwoHandsGrab.t = TwoHandsGrab.t + math.min(math.max(speedmin, t - TwoHandsGrab.t), speedmax)
		TwoHandsGrab.t = math.min(math.max(0, TwoHandsGrab.t), 1)
	else
		TwoHandsGrab.t = TwoHandsGrab.t or 1
	end

	return min + seg * TwoHandsGrab.t
end

local function getHandPosOnHingeConstraint(gmat, constraint, objmat, dtfactor)
	constraint.lpivot.w = 0
	constraint.lbissect.w = 0
	local center = constraint.lcenter * objmat
	local pivot = (constraint.lpivot * objmat):Normalize()
	local bissect = constraint.lbissect * objmat
	local v = gmat.T - center
	v = v - v * pivot * pivot
	local rot = _FFILocalFuncs[126](v, bissect)
	angle = math.min(rot:Norm(), constraint.halfangle)
	local smooth = 1 - (constraint.smooth or 1)^dtfactor
	TwoHandsGrab.angle = _CScript.S026414473385570074520150023498(TwoHandsGrab.angle or angle, angle, smooth)
	rot = rot:Normalize(true) * angle

	return center + _FFILocalFuncs[125](rot) * bissect
end

TwoHandsConstraintFunction = {
	getHandPosOnLinearConstraint,
	getHandPosOnHingeConstraint
}

local function getHandPosOnConstraint(gmat, constraint, objmat, dtfactor, gmatmain, wantedG2, gmat2Init, disabled)
	local func = TwoHandsConstraintFunction[constraint.type]

	return func(gmat, constraint, objmat, dtfactor, gmatmain, wantedG2, gmat2Init, disabled)
end

function Disable2ndHandConstraint(side, disable)
	local hand = Hands[side]
	hand.disable2ndHandConstraint = disable
end

function update2HandsGrab(handL, handR, dt)
	local dtfactor = dt * 90 / 1000
	local bothHandHasObjectGrabbed = handL.objectGrabbed and handR.objectGrabbed

	if bothHandHasObjectGrabbed and (ishandstate(handL, "ObjectGrabbed", "TryingToGrab") and handL.objectGrabbed.is2ndGrab or ishandstate(handR, "ObjectGrabbed", "TryingToGrab") and handR.objectGrabbed.is2ndGrab) then
		local hand1, hand2 = nil

		if handL.objectGrabbed.is2ndGrab then
			hand2 = handL
			hand1 = handR
		else
			hand2 = handR
			hand1 = handL
		end

		local bodymat = _FFILocalFuncs[78](MotionBody)
		local lmat1 = hand1.wantedL
		local lmat2 = hand2.wantedL
		local constraint = hand2.objectGrabbed.constraints
		local isConstraint = constraint
		local ishand2TryingToGrab = ishandstate(hand2, "TryingToGrab")

		if not TwoHandsGrab or ishand2TryingToGrab then
			local bodymatInv = _FFILocalFuncs[159](bodymat)
			local objmat = _FFILocalFuncs[78](hand1.objectGrabbed.col)
			local lmat2 = _FFILocalFuncs[159](hand2.objectGrabbed.grabmat) * objmat * bodymatInv
			TwoHandsGrab = {
				wantedL2 = hand2.wantedL,
				lmat2 = lmat2
			}
		end

		local objmat = hand1.objectGrabbed.grabmat * hand1.wantedG
		local gmat1 = hand1.wantedG:Clone()
		local gmat2 = _FFILocalFuncs[159](hand2.objectGrabbed.grabmat) * objmat
		local t = constraint and bodymat * lmat1.T - gmat1.T or bodymat * (lmat1.T + lmat2.T) * 0.5 - (gmat1.T + gmat2.T) * 0.5
		gmat1.T = gmat1.T + t
		gmat2.T = gmat2.T + t

		if not ishand2TryingToGrab and isConstraint then
			objmat.T = objmat.T + t

			if constraint.type == 3 then
				local mediaId = _CScript.S05520507619046358271944202349857039842514(hand1.objectGrabbed.col)
				gmat2 = constraint.grablmat * _EngineFuncs[285](mediaId, constraint.node)
				hand2.bindToObject = {
					lmat = constraint.grablmat,
					mediaId = mediaId,
					node = constraint.node
				}
			else
				gmat2.T = getHandPosOnConstraint(lmat2 * bodymat, constraint, objmat, dtfactor, lmat1 * bodymat, TwoHandsGrab.wantedL2 * bodymat, TwoHandsGrab.lmat2 * bodymat, hand2.disable2ndHandConstraint)

				_EngineFuncs[359](hand1.objectGrabbed.lua, "On2ndHandLocalMove", TwoHandsGrab.t, hand2.objectGrabbed.movingNodes, hand2.side)

				hand2.bindToObject = {
					lmat = gmat2 * _FFILocalFuncs[159](objmat),
					motionId = hand2.objectGrabbed.col
				}
			end

			hand1.norecoil = nil
			hand2.norecoil = nil
		end

		hand1.wantedGError = gmat1 * _FFILocalFuncs[159](hand1.wantedG)
		hand2.wantedGError = gmat2 * _FFILocalFuncs[159](hand2.wantedG)
		hand1.wantedG = gmat1
		hand2.wantedG = gmat2
	else
		TwoHandsGrab = nil
		local smooth = 0.8^dtfactor
		handL.wantedGError = _FFILocalFuncs[156](Matrix(), handL.wantedGError or Matrix(), smooth)
		handR.wantedGError = _FFILocalFuncs[156](Matrix(), handR.wantedGError or Matrix(), smooth)
		handL.wantedG = handL.wantedGError * handL.wantedG
		handR.wantedG = handR.wantedGError * handR.wantedG
	end
end

local objectGrabbedExclusions = {}

function AddObjectGrabbedExclusion(objA, objB)
	_CScript.S0467118910236047093347400234985703984251463252784819949(objA, objB)

	objectGrabbedExclusions[objA] = objB
	objectGrabbedExclusions[objB] = objA
end

function delObjectGrabbedExclusion(objA)
	local objB = objectGrabbedExclusions[objA]

	if objB then
		_CScript.S0580085314937125031859100234985703984251463252784819949573(objA, objB)

		objectGrabbedExclusions[objA] = nil
		objectGrabbedExclusions[objB] = nil
	end
end

function SetHandRecoil(handside, angle, dpos, bodyRecoilFactor, rot, moveSight)
	local hand = Hands[handside]
	hand.forcedTranslation = dpos
	hand.forcedAngle = angle * (hand.side == 2 and 1 or -1)
	hand.recoilRot = rot
	hand.recoilMoveSight = IsCursorMode and moveSight
	RecoilSpeedToAddToBody = RecoilSpeedToAddToBody + dpos * (bodyRecoilFactor or 10)
end

function applyForcedGesture(hand, dt)
	local wantedMat = hand.wantedG:Clone()
	local forcedTranslation = Vector4()
	local forcedRot = Matrix()
	local forcedRot2 = Matrix()
	local forcedRot3 = Matrix()
	local dtfactor = dt * 90 / 1000
	local smoothR = 0.05^dtfactor
	local smoothT = 1 - 0.95^dtfactor
	local smoothA = 0.95^dtfactor
	local gesture = hand.forcedGesture

	if gesture then
		if gesture.palmDirection then
			local rot = _FFILocalFuncs[126](gesture.palmDirection, wantedMat.K * -1) * gesture.intensity
			rot = math.min(rot:Norm(), 0.5) * rot:Normalize(true)
			forcedRot = _FFILocalFuncs[125](rot)
		end

		if gesture.digitDirection then
			local handmat = wantedMat * _FFILocalFuncs[156](hand.forcedRot, forcedRot, smoothR)
			local q = _FFILocalFuncs[140](gesture.digitDirection, handmat.I * (hand.side == 2 and 1 or -1))
			forcedRot2 = _FFILocalFuncs[152](QUAT_Scale(q, gesture.intensity))
		end

		if gesture.palmPos then
			if gesture.forcedTranslationSmooth then
				smoothT = gesture.forcedTranslationSmooth^dtfactor
			end

			forcedTranslation = gesture.palmPos - wantedMat.T
		end
	end

	if hand.recoilRot then
		if not IsCursorMode then
			forcedRot3 = _FFILocalFuncs[125](hand.recoilRot)
		end

		hand.recoilRot = hand.recoilRot * 0.9^dtfactor
	end

	hand.forcedAngle = hand.forcedAngle * smoothA
	hand.recoilMoveSight = hand.recoilMoveSight and math.abs(hand.forcedAngle) > 0.01
	hand.forcedRot = _FFILocalFuncs[156](hand.forcedRot, forcedRot, smoothR)
	hand.forcedRot2 = _FFILocalFuncs[156](hand.forcedRot2, forcedRot2, smoothR)
	hand.forcedRot3 = _FFILocalFuncs[156](hand.forcedRot3, forcedRot3, smoothR)
	hand.forcedTranslation = _FFILocalFuncs[163](hand.forcedTranslation, forcedTranslation, smoothT)

	if not hand.recoilMoveSight then
		wantedMat = _FFILocalFuncs[153](wantedMat, "K", hand.forcedAngle)
	end

	local rot = hand.forcedRot * hand.forcedRot2 * hand.forcedRot3
	hand.wantedG = wantedMat * rot
	hand.wantedG.T = wantedMat.T + hand.forcedTranslation
	hand.norecoil = {
		hand.forcedAngle,
		rot,
		hand.forcedTranslation
	}
end

function SetHandForcedGesture(side, name, intensity, handFreeOnly, overrideSkeleton)
	local hand = Hands[side]

	if handFreeOnly and not ishandstate(hand, "HandFree") then
		hand.externalForcedGesture = nil
	else
		hand.externalForcedGesture = {
			name = name,
			intensity = intensity or 1
		}

		if overrideSkeleton then
			IK_OverrideSkeletonWithGesture(side)
		end
	end
end

function setHandForcedPosition(side, mat, smooth, leaveT, targetblend)
	local hand = Hands[side]
	local currentBlend = hand.forcePosition and hand.forcePosition.currentBlend or 0
	hand.forcePosition = {
		mat = mat,
		currentBlend = currentBlend,
		targetBlend = targetblend or 1,
		smooth = smooth or 0,
		leaveT = leaveT
	}
	hand.forceGrab = true
end

function updateHandForcedPosition(hand)
	local dtfactor = hand.dt * 90 / 1000
	local s = 1 - hand.forcePosition.smooth^dtfactor
	hand.forcePosition.currentBlend = _CScript.S026414473385570074520150023498(hand.forcePosition.currentBlend, hand.forcePosition.targetBlend, s)
	hand.forcePosition.targetBlend = 0
end

function setHandForceLMat(hand, mat, smooth, smoothT)
	local bodyMat = _FFILocalFuncs[78](MotionBody)
	hand.forceLMat = {
		target = mat * _FFILocalFuncs[159](bodyMat),
		current = hand.wantedL,
		smooth = smooth,
		smoothT = smoothT
	}
end

function updateHandForceLMat(hand)
	if hand.forceLMat then
		local dtfactor = hand.dt * 90 / 1000
		local smooth = hand.forceLMat.smooth^dtfactor

		if hand.forceLMat.smoothT then
			local smoothT = hand.forceLMat.smoothT^dtfactor
			local saveT = hand.forceLMat.current.T:Clone()
			hand.forceLMat.current = _FFILocalFuncs[156](hand.forceLMat.target, hand.forceLMat.current, smooth)
			hand.forceLMat.current.T = _FFILocalFuncs[163](hand.forceLMat.target.T, saveT, smoothT)
		else
			hand.forceLMat.current = _FFILocalFuncs[156](hand.forceLMat.target, hand.forceLMat.current, smooth)
		end

		local bodyMat = _FFILocalFuncs[78](MotionBody)
		hand.wantedL = hand.forceLMat.current:Clone()
		hand.wantedG = hand.wantedL * bodyMat
		hand.forceLMat = nil
	end
end

function resetHandForcePosition(hand)
	hand.forcePosition = nil
	hand.forceLMat = nil
end

function SetHandLerpFactor(side, lerpFactor)
	Hands[side].lerpFactor = lerpFactor * (IsPadMode and 0.5 or 1)
end

function SetHandEMPFactor(side, EMPFactor)
	Hands[side].EMPFactorTarget = EMPFactor
end

function updatetHandEMPFactor(side)
	local hand = Hands[side]
	local dtfactor = hand.dt * 90 / 1000
	hand.EMPFactor = _CScript.S026414473385570074520150023498(hand.EMPFactorTarget or 0, hand.EMPFactor or 0, 0.95^dtfactor)
end

function updateHandPos(hand, dt)
	local dtfactor = dt and dt * 90 / 1000
	local side = hand.side
	hand.current = _FFILocalFuncs[78](hand.col)
	local inputmat = INPUT_GetMatrix(side)

	if inputmat then
		local sign = hand.side == 1 and -1 or 1
		local ang = IsMovePs4 and 37 or 25

		_FFILocalFuncs[153](inputmat, "K", sign * ang * math.pi / 180)

		local headpos = MyVR_GetViewMatrix().T
		inputmat.T = headpos + (inputmat.T - headpos) * ScaleInputTranslation
	end

	local controllerMat = inputmat or hand.lastwantedL
	local bodyMat = _FFILocalFuncs[78](MotionBody)
	hand.controllerMat = controllerMat
	local isHandInControl = controllerMat and HmdIsOn and player.isHmdMounted and player.hasHandControl

	if hand.lastwantedL then
		hand.wantedL = controllerMat or hand.lastwantedL
		hand.wantedL.T = hand.wantedL.T * Body_GetAvatarScale()
		hand.wantedG = hand.wantedL * bodyMat
	end

	updateHandForceLMat(hand)

	if IsPs4 and not IsMovePs4 and not this.IsBot then
		local padPos = hand.wantedL and hand.wantedL.T:Clone()

		if isHandInControl and padPos then
			local posTracked = _CScript.S0350154668841874265872690234985703984251463252()
			local strechDist = _CScript.S028301459106942817821002023498570398(this.SceneMediaIndex, hand.side)
			local speed = ((hand.lastPadPos or padPos) - padPos):Norm() / _CScript.S0920048163272665575829650234985703984() * 10
			local lost = not posTracked and speed < 0.001 and strechDist > 20 and isHandCmdLoop(side)
			local keepBeingLost = not hand.isHandInControl and not posTracked

			if keepBeingLost or lost then
				isHandInControl = false
			end
		end

		hand.lastPadPos = padPos and padPos:Clone()
	else
		isHandInControl = isHandInControl and hand.controllerInHand or IsPadMode
	end

	hand.isHandInControl = isHandInControl

	if hand.lastwantedL then
		updatetHandEMPFactor(side)

		if not hand.noLerp then
			local lerpFactor = isRotatingWithTheHands() and 0 or math.max(hand.lerpFactor or 0, hand.EMPFactor or 0)
			lerpFactor = lerpFactor^dtfactor

			if lerpFactor and lerpFactor > 0.01 and hand.wasTracked then
				hand.wantedL = _FFILocalFuncs[156](hand.lastwantedL or hand.wantedL, hand.wantedL, 1 - lerpFactor)
				hand.wantedG = hand.wantedL * bodyMat
			end
		end

		hand.noLerp = false
	end

	hand.posLocal = hand.wantedL and hand.wantedL.T:Clone()

	if not hand.wantedL or not hand.isHandInControl then
		local matG = getDefaultHandMat(side)

		if hand.dt then
			if ishandstate(hand, "ObjectGrabbed") then
				DropObject(hand.side)
			end

			SetHandForcedGesture(hand.side, "flat", 0.5 + 0.05 * math.sin(_CScript.S09231836102136961342571202349857039() * 0.0005 * math.pi))
			setHandForcedPosition(hand.side, matG, 0.9)
		else
			hand.wantedG = matG
			hand.wantedL = hand.wantedG * _FFILocalFuncs[159](bodyMat)
		end
	end

	hand.wantedLNoForce = hand.wantedL:Clone()

	if hand.forcePosition then
		updateHandForcedPosition(hand)

		local saveT = hand.wantedG.T:Clone()
		hand.wantedG = _FFILocalFuncs[156](hand.wantedG, hand.forcePosition.mat, hand.forcePosition.currentBlend)

		if hand.forcePosition.leaveT then
			hand.wantedG.T = saveT
		end

		hand.wantedL = hand.wantedG * _FFILocalFuncs[159](bodyMat)

		if hand.forcePosition.currentBlend < 0.01 then
			hand.forcePosition = nil
		end
	end

	hand.lastwantedL = hand.wantedL:Clone()
	hand.wasTracked = INPUT_IsTracked(side)
	hand.probemat = hand.wantedG:Clone()

	if hand.dt then
		hand.probemat.T = hand.probemat.T + _FFILocalFuncs[65](MotionBody) * hand.dt * 0.001
	end

	hand.probemat.T = hand.probemat * hand.probeLocalPos + hand.probemat.T

	if dt then
		applyForcedGesture(hand, dt)
	end

	local dist = (hand.wantedG.T - hand.current.T):Norm()

	if dist > 50 and (not ishandstate(hand, "ObjectGrabbed", "TryingToGrab") or not hand.objectGrabbed.is2ndGrab) then
		_EngineFuncs[349]("TOO STRECH", dist, 15)

		hand.current = hand.wantedG

		_CScript.S060516042476841237119268023498570398(hand.col, hand.current)

		hand.isStreched = true
	end
end

function initHandError()
	local bodymat = _FFILocalFuncs[78](MotionBody)
	local handL = Hands[1]
	local handR = Hands[2]
	handR.lastWantedL = handR.wantedL:Clone()
	handL.lastWantedL = handL.wantedL:Clone()
	handR.lastWantedG = handR.wantedG:Clone()
	handL.lastWantedG = handL.wantedG:Clone()
	handL.controllerAlpha = 0
	handL.isErrorCol = false
	handR.controllerAlpha = 0
	handR.isErrorCol = false
end

function getHandErrors(handL, handR)
	getHandError(handL)
	getHandError(handR)
end

function getHandError(hand)
	hand.localdPos = hand.lastWantedL.T - hand.wantedL.T
	hand.errorPos = hand.current.T - hand.lastWantedG.T
	hand.lastWantedL = hand.wantedL:Clone()
	hand.lastWantedG = hand.wantedG:Clone()
end

function updateHandSound(hand, dt)
	if IsMasterPlayer() then
		SoundImpactAnalysis(hand.col, "Suit")

		local rtpc = hand.side == 2 and "RTPC_MoveSpeed_Arm_Right" or "RTPC_MoveSpeed_Arm_Left"
		local localAccNorm = hand.localdPos:Norm() / dt^2
		local param = math.min(100 * localAccNorm / 0.02, 100) * 0.4

		_CScript.S09070326096332005113306202349857039842514(hand.SndID, hand.current.T, hand.current.K)
		_CScript.S090313424021853155727062023498570398425146(rtpc, param)
	end
end

function updateSoftCol(motionBody)
	local center = _FFILocalFuncs[79](motionBody)
	local mindist = 200
	local softdir = nil
	local info = _EngineFuncs[207](motionBody, center, 200, 4096)

	if info then
		softdir = info.OtherBodyWorldPoint - center
		mindist = softdir:Norm()
	end

	if softdir then
		softdir = softdir:Normalize(true)
		local ratio = (200 - mindist) / 200
		local bodySpeed = _FFILocalFuncs[65](MotionBody)
		local dot = bodySpeed * softdir

		if dot > 0 then
			local wantedSpeed = nil

			if player.isBackward then
				wantedSpeed = bodySpeed - softdir * dot * ratio * 0.25
			else
				wantedSpeed = bodySpeed - softdir * dot * ratio * 0.08
			end

			_CScript.S06021366987231127570825502349857039842514632(MotionBody, wantedSpeed)
		end
	end
end

ExcludedFromGrab = {}

function AddExcludeFromGrabList(exludedLuas)
	for _, v in pairs(exludedLuas) do
		ExcludedFromGrab[v] = true
	end
end

function SetCurrentObjectToGrab(handside, lua, motionId, skipGrabSound, forceInHand, isequip)
	if lua then
		Hands[handside].currentObjectTograb = {
			dist = 0,
			lua = lua,
			col = motionId,
			skipGrabSound = skipGrabSound,
			requestInHand = forceInHand,
			isequip = isequip
		}

		if not IsCursorMode then
			Hands[handside].currentObjectTograb.forceInHand = forceInHand
		end
	else
		Hands[handside].currentObjectTograb = nil
	end
end

function PreventHand2ndGrab(side)
	Hands[side].prevent2ndGrab = true
end

function updateHandProbes(handL, handR)
	updateHandProbe(handL)
	updateHandProbe(handR)

	ExcludedFromGrab = {}
end

function updateHandProbe(hand)
	hand.colList = {}
	hand.objectToGrabInReach = nil
	hand.forcedGestureForNet = _EngineFuncs[304](hand.forcedGesture)
	hand.forcedGesture = nil
	hand.canAnchor = false

	if player.inMenu then
		return
	end

	local allowGrabWithNotFreeHand = IsCursorMode
	local isHandFree = ishandstate(hand, "HandFree")

	if (isHandFree or allowGrabWithNotFreeHand) and hand.sceneToMotion then
		if player.hasHandControl and not hand.canGrabSlotEnd then
			local handwanted = hand.wantedL * _FFILocalFuncs[78](MotionBody)
			local otherHand = Hands[otherSide[hand.side]]
			local otherHandLua = otherHand.objectGrabbed and otherHand.objectGrabbed.lua or nil
			local bestCandidate = hand.currentObjectTograb

			if bestCandidate and bestCandidate.lua and (_CScript.S0427097092706268675145110234985703984251(bestCandidate.lua) and _EngineFuncs[357](bestCandidate.lua, "IsGrabForbidden") or hand.objectGrabbed and hand.objectGrabbed.lua == bestCandidate.lua) then
				bestCandidate = nil
			end

			if not bestCandidate then
				local results = _EngineFuncs[206](hand.probe, handwanted.T) or {}
				local bestdist = nil
				local me = _CScript.S03770792633994897650922102349857039842514()

				for lua, info in pairs(results) do
					local col = info.MediaIndex

					if info.CurrentBodyShapeIndex == 1 then
						hand.colList[col] = true
					end

					if not ExcludedFromGrab[lua] and (not bestCandidate or bestCandidate.lua ~= lua) and (not IsCursorMode or not INVENTORY_ContainsMotion(col)) then
						local isme = lua == me
						local isPlayer = LUA_IsFlagPresent(lua, 4)
						local isSlot = isme and IsHandInteraction(col)
						local forbiden2ndGrab = hand.prevent2ndGrab and lua == otherHandLua
						local isAlreadyGrabbed = false

						if not isHandFree then
							isAlreadyGrabbed = hand.objectGrabbed and hand.objectGrabbed.lua == lua
							isAlreadyGrabbed = isAlreadyGrabbed or _EngineFuncs[357](lua, "GetOwner") == this.PlayerID
						end

						if (not isme or isSlot) and not forbiden2ndGrab and (isme or not isPlayer) and not isAlreadyGrabbed then
							local dist = (info.OtherBodyWorldPoint - handwanted.T):Norm()
							local isGrabbedByOtherHand = otherHandLua == lua

							_EngineFuncs[359](lua, "OnHandContact", hand.side, this.LUAMediaIndex)

							local isGrabForbidden = _EngineFuncs[357](lua, "IsGrabForbidden")
							local isHandInteraction = isSlot or _EngineFuncs[357](lua, "IsHandInteraction", col, this.PlayerID)
							local isInteractionPrio = _EngineFuncs[357](lua, "isInteractionPrio", hand.side, isGrabbedByOtherHand)

							if isInteractionPrio then
								dist = 0
								bestdist = nil
							end

							local isAnchor = not hand.isAnchored and isHandInteraction == 1

							if isAnchor then
								dist = (_FFILocalFuncs[79](col) - handwanted.T):Norm()
							end

							if isHandInteraction and not isGrabForbidden and (not bestdist or dist < bestdist) then
								bestdist = dist
								bestCandidate = {
									lua = lua,
									col = col,
									dist = dist,
									isAnchor = isAnchor,
									pos = info.OtherBodyWorldPoint
								}
							end
						end
					end
				end
			end

			if bestCandidate and _CScript.S0427097092706268675145110234985703984251(bestCandidate.lua) then
				if bestCandidate.isAnchor then
					hand.canAnchor = true
					hand.canAnchorPos = _FFILocalFuncs[79](bestCandidate.col)
					hand.anchorlua = bestCandidate.lua
				else
					local col = bestCandidate.col
					local lua = bestCandidate.lua
					local skipGrabSound = bestCandidate.skipGrabSound
					local forceInHand = bestCandidate.forceInHand
					local otherHand = Hands[otherSide[hand.side]]
					local isGrabbedByOtherHand = ishandstate(otherHand, "ObjectGrabbed") and otherHand.objectGrabbed.lua == lua
					local interactions = _EngineFuncs[357](lua, "GetHandInteractions", hand.current, handwanted, hand.side, isGrabbedByOtherHand, col, hand.sceneToMotion)

					if interactions then
						local bestScore, bestInteraction = nil

						for _, interaction in ipairs(interactions) do
							local interactionDir = interaction.grabmat.J
							local dot = interactionDir:Normalize() * hand.current.J:Normalize()
							local dist = 0

							if interaction.type == 0 then
								dist = (interaction.grabmat.T - hand.current.T):Norm()
							end

							local score = 10 * dot - dist

							if not bestScore or bestScore < score then
								bestScore = score
								bestInteraction = interaction
							end
						end

						if bestInteraction then
							if bestInteraction.type == 0 then
								local grab = bestInteraction.params
								grab.lua = grab.lua or lua
								grab.col = grab.col or col
								grab.skipGrabSound = grab.skipGrabSound or skipGrabSound
								grab.forceInHand = grab.forceInHand or forceInHand
								grab.constraints = bestInteraction.Constraints
								grab.is2ndGrab = bestInteraction.NeedOtherHandToGrab
								grab.globalGrabmat = bestInteraction.grabmat
								grab.nodeToHighlight = bestInteraction.nodeToHighlight
								grab.movingNodes = bestInteraction.movingNodes
								hand.objectToGrabInReach = grab
							elseif bestInteraction.type == 1 then
								local gesture = bestInteraction.params
								local probePalmDirection = _FFILocalFuncs[78](hand.probe).K

								if not gesture.palmDirection or gesture.palmDirection * probePalmDirection <= 0 then
									local intensity = gesture.intensity or 1 - bestCandidate.dist / (30 * Body_GetScale() * 2)
									gesture.intensity = math.max(0, math.min(intensity, 1))

									if gesture.decelerateBodyFactor then
										local dtfactor = hand.dt * 90 / 1000
										local v = _FFILocalFuncs[65](MotionBody) * gesture.decelerateBodyFactor^dtfactor

										_CScript.S06021366987231127570825502349857039842514632(MotionBody, v)
									end

									hand.forcedGesture = gesture
								end
							end
						end
					end
				end
			end
		end

		hand.currentObjectTograb = nil
		hand.prevent2ndGrab = nil
	end

	_CScript.S060516042476841237119268023498570398(hand.probe, hand.probemat)
end

function updateHandButton(hand)
	local side = hand.side

	if player.hasHandControl then
		hand.controllerInHand = INPUT_IsControllerInHand(side) and INPUT_IsAtReasonableDistance(side)

		if hand.forceGrab then
			hand.grabJustPressed = false
			hand.grabJustReleased = false
			hand.grabPressed = true
			hand.forceGrab = nil
		else
			hand.grabJustPressed = INPUT_IsButtonJustPressed(side, 16)
			hand.grabJustReleased = INPUT_IsButtonJustReleased(side, 16)
			hand.grabPressed = INPUT_IsButtonPressed(side, 16)
		end

		hand.triggerPressed = INPUT_IsButtonPressed(side, 8)
		hand.triggerJustPressed = INPUT_IsButtonJustPressed(side, 8)
		hand.triggerJustReleased = INPUT_IsButtonJustReleased(side, 8)
		hand.triggerPos = INPUT_GetTrigger(side)
		hand.rotatePressed = INPUT_IsButtonPressed(side, 4)

		if side == 2 then
			hand.ironsightJustPressed = INPUT_IsButtonJustPressed(3, 67108864)
			hand.ironsightPressed = INPUT_IsButtonPressed(3, 67108864)
		elseif side == 1 then
			hand.triggerGadgetJustPressed = INPUT_IsButtonJustPressed(3, 134217728)
			hand.triggerGadgetPressed = INPUT_IsButtonPressed(3, 134217728)
		end
	else
		hand.grabJustPressed = false
		hand.grabJustReleased = false
		hand.grabPressed = false
		hand.forceGrab = false
		hand.triggerPressed = false
		hand.triggerJustPressed = false
		hand.grabJustReleased = true
		hand.rotatePressed = false
		hand.rotateSign = -1

		if ROTATE_BUTTON_SWIMM then
			hand.rotatePressed = false
		end
	end
end

local HandStateFunction = {}

function updateHandState(hand, ...)
	HandStateFunction[hand.side](hand, ...)
end

local GrabStatesList = {
	ObjectGrabbedEnter = true,
	ObjectGrabbedExit = true,
	TryingToGrab = true,
	ObjectGrabbed = true,
	TryingToGrabExit = true
}

function setHandState(hand, state)
	_EngineFuncs[349](_CScript.S09170199977691478543139802349857039842(), "> " .. (hand.side == 1 and "##C00Fleft" or "##C0F0right") .. "##CFFF : " .. state .. " " .. (GrabStatesList[state] and _EngineFuncs[295](hand.objectGrabbed.lua) or ""))

	hand.state = state
	HandStateFunction[hand.side] = _G["on" .. state]
end

function setHandSideState(side, state)
	local hand = Hands[side]

	setHandState(hand, state)
end

function handChangeState(hand, newstate, ...)
	setHandState(hand, newstate)
	updateHandState(hand, ...)
end

function handSideChangeState(side, newstate, ...)
	local hand = Hands[side]

	setHandState(hand, newstate)
	updateHandState(hand, ...)
end

function ishandstate(hand, ...)
	for _, state in pairs({
		...
	}) do
		if state == hand.state then
			return true
		end
	end
end

function DropObject(side)
	local hand = Hands[side]

	_EngineFuncs[349](">> ASK Drop Object" .. (hand.side == 1 and "left" or "righ"))

	hand.dropObject = true
end

function SetCannotGrab(side)
	local hand = Hands[side]
	hand.cannotGrab = true
end

function RemoveObjectFromHandCollision(hand, object)
	_CScript.S0467118910236047093347400234985703984251463252784819949(object, hand.col)
end

function AddObjectInHandCollision(hand, object)
	_CScript.S0580085314937125031859100234985703984251463252784819949573(object, hand.col)
end

function RemoveObjectFrom3CCollisions(object)
	_CScript.S0467118910236047093347400234985703984251463252784819949(object, MotionTorso)
	_CScript.S0467118910236047093347400234985703984251463252784819949(object, MotionHead)
end

function AddObjectIn3CCollisions(object)
	_CScript.S0580085314937125031859100234985703984251463252784819949573(object, MotionTorso)
	_CScript.S0580085314937125031859100234985703984251463252784819949573(object, MotionHead)
end

function updateObjectInReach(hand, fromHandFree)
	if not fromHandFree and not IsCursorMode then
		return
	end

	local otherHand = Hands[otherSide[hand.side]]
	local otherHandObjectGrabbedCol = otherHand.objectGrabbed and otherHand.objectGrabbed.col
	local objectToGrabInReach = hand.isHandInControl and hand.objectToGrabInReach
	local isObjectInReachValid = objectToGrabInReach and _EngineFuncs[357](this.World, "WORLD_AI_MotionIsValid", objectToGrabInReach.col)
	isObjectInReachValid = isObjectInReachValid and (objectToGrabInReach.is2ndGrab or objectToGrabInReach.col ~= otherHandObjectGrabbedCol)
	isObjectInReachValid = isObjectInReachValid and not hand.cannotGrab and not player.pointingAtWatch
	hand.cannotGrab = nil
	hand.sameObjectInReach = false
	local justObjectInReachValid = isObjectInReachValid and not hand.wasObjectInReachValid
	hand.wasObjectInReachValid = isObjectInReachValid

	if isObjectInReachValid then
		if justObjectInReachValid and fromHandFree then
			INPUT_RumbleSet(hand.side, 5, 1)
		end

		objectToGrabInReach.SceneMediaIndex = objectToGrabInReach.SceneMediaIndex or LUA_GetSceneMediaIndex(objectToGrabInReach.lua)

		if objectToGrabInReach.is2ndGrab then
			if objectToGrabInReach.nodeToHighlight and IsMasterPlayer() and not IsCursorMode then
				_EngineFuncs[384](objectToGrabInReach.lua, "showOutlinedNode", objectToGrabInReach.nodeToHighlight)
			end
		else
			if hand.controllerInHand then
				notifySlotObjectInHandReach(objectToGrabInReach, hand.side)
			end

			if objectToGrabInReach.SceneMediaIndex and IsMasterPlayer() then
				_EngineFuncs[384](objectToGrabInReach.lua, "AddFBXToScene_Outlined", objectToGrabInReach.SceneMediaIndex, Vector4(1, 0, 0, 0), 1.5, nil, nil, 30)
			end
		end

		hand.sameObjectInReach = objectToGrabInReach.is2ndGrab or _EngineFuncs[357](objectToGrabInReach.lua, "Is2ndHandGrab")
	end

	return objectToGrabInReach, isObjectInReachValid
end

function onHandFree(hand)
	local framecount = _CScript.S09170199977691478543139802349857039842()

	if framecount == hand.framecount then
		_EngineFuncs[349]("Hand infinite loop broken")

		return
	end

	hand.framecount = framecount
	hand.lerpFactor = 0
	hand.wasAnchored = hand.isAnchored

	if ANCHOR_ANYWHERE or hand.canAnchor or hand.wasAnchored then
		hand.isAnchored = hand.wasAnchored and hand.grabPressed or hand.grabJustPressed
	end

	if hand.isAnchored then
		hand.anchorTranslationFactor = 1.5
		hand.forcedGesture = {
			intensity = 1,
			name = "fist"
		}
	elseif hand.canAnchor then
		RenderDebugVector(hand.wantedG.T, hand.canAnchorPos - hand.wantedG.T, Vector4(0, 1, 0, 1))
	end

	local objectToGrabInReach, isObjectInReachValid = updateObjectInReach(hand, true)

	if isObjectInReachValid then
		local grabpos = nil
		local objMat = _FFILocalFuncs[78](objectToGrabInReach.col)

		if objectToGrabInReach.pos then
			grabpos = objMat * objectToGrabInReach.pos
		else
			local grabInWorld = _FFILocalFuncs[159](_FFILocalFuncs[159](objMat) * objectToGrabInReach.mat)
			grabpos = grabInWorld.T
		end

		local dPos = grabpos - hand.current.T
		local intensity = 1 - dPos:Norm() / (30 * Body_GetScale() * 2)
		intensity = math.max(0, math.min(intensity, 1))
		local palmDirection = dPos:Normalize()
		hand.forcedGesture = {
			name = "preGrab",
			intensity = intensity,
			palmDirection = palmDirection
		}
	end

	if hand.objectGrabbedColExcluded then
		if _EngineFuncs[357](this.World, "WORLD_AI_MotionIsValid", hand.objectGrabbedColExcluded) then
			if hand.forcedGesture then
				hand.forcedGesture.palmDirection = nil
			end

			if not hand.colList[hand.objectGrabbedColExcluded] then
				AddObjectInHandCollision(hand, hand.objectGrabbedColExcluded)

				hand.objectGrabbedColExcluded = nil
			end
		else
			hand.objectGrabbedColExcluded = nil
		end
	end

	if isObjectInReachValid then
		local moveTriggerToGrab = IsMovePs4 and hand.triggerJustPressed
		local is2ndhandGrab = hand.triggerJustPressed and hand.sameObjectInReach

		if IsPadMode then
			is2ndhandGrab = false
		end

		if moveTriggerToGrab or is2ndhandGrab or hand.grabJustPressed or objectToGrabInReach.forceInHand then
			hand.grabInput = (moveTriggerToGrab or is2ndhandGrab) and "trigger" or "grab"
			hand.forceUnGrabOnGrabButton = moveTriggerToGrab and not is2ndhandGrab

			handChangeState(hand, "TryingToGrabEnter")

			objectToGrabInReach.forceInHand = nil
		end
	end
end

function getControlOfObject(hand, tryingtograb)
	local lua = hand.objectGrabbed.lua

	if lua then
		_EngineFuncs[387](205, true, lua, hand.side, hand.objectGrabbed.col, hand.col, tryingtograb, this.LUAMediaIndex)
	end
end

function releaseControlOfObject(hand)
	local lua = hand.objectGrabbed.lua

	if lua then
		_EngineFuncs[387](205, false, lua, hand.side, hand.objectGrabbed.col, hand.col)
	end
end

function onTryingToGrabEnter(hand)
	hand.grabJustPressed = false
	hand.hideError = true
	local objectInReach = hand.objectToGrabInReach
	hand.objectGrabbed = {
		lua = objectInReach.lua,
		col = objectInReach.col,
		skipGrabSound = objectInReach.skipGrabSound,
		forceInHand = objectInReach.forceInHand,
		grabmat = objectInReach.mat,
		grabpos = objectInReach.pos,
		lgrabInObj = objectInReach.lgrabInObj,
		grabGesture = objectInReach.gesture,
		grabIntensity = 1 - (objectInReach.intensity or 0),
		ConstraintMat = objectInReach.ConstraintMat,
		constraints = objectInReach.constraints,
		is2ndGrab = objectInReach.is2ndGrab,
		AnimateTrig = objectInReach.AnimateTrig,
		NoPoint = objectInReach.NoPoint,
		nodeToHighlight = objectInReach.nodeToHighlight,
		movingNodes = objectInReach.movingNodes,
		sameObjectGrabbed = hand.sameObjectInReach,
		wasOnSlot = not IsObjectHoveringInSlot(objectInReach.col)
	}
	objectInReach.forceInHand = nil

	if not hand.objectGrabbed.is2ndGrab then
		notifySlotObjectTryingToGrab(hand.objectGrabbed, hand.side)
	end

	hand.objectGrabbed.isSemiStatic = ObjectIsLikeStatic(hand.objectGrabbed.col, hand.objectGrabbed.lua)
	hand.toObjFactor = 1
	hand.timeTryingToGrab = 0

	RemoveObjectFromHandCollision(hand, hand.objectGrabbed.col)
	RemoveObjectFrom3CCollisions(hand.objectGrabbed.col)

	hand.objectGrabbedColExcluded = hand.objectGrabbed.col

	_EngineFuncs[180](hand.objectGrabbed.col, false)

	if not hand.objectGrabbed.is2ndGrab then
		getControlOfObject(hand, true)
	end

	_EngineFuncs[359](this.World, "WORLD_AI_OnLuaDestroy", hand.objectGrabbed.lua, "GrabbedObjectIsDestroyedCallback" .. hand.side, hand.objectGrabbed.col)
	handChangeState(hand, "TryingToGrab")
end

function handTestStretch(hand)
	if not IsPadMode then
		local strechDist = _CScript.S028301459106942817821002023498570398(this.SceneMediaIndex, hand.side)

		if strechDist > 20 and hand.objectGrabbed.is2ndGrab then
			_EngineFuncs[349]("DROP 2nd Hand Since the arm is too streched")
			INPUT_RumbleSet(hand.side, 10, 1)

			hand.dropObject = true
		end
	end
end

function onTryingToGrab(hand)
	local OBJECTtoHANDsmooth = 0.9
	local HANDtoOBJECTsmooth = 0.1
	local HANDtoOBJECTsmoothStatic = 0.9

	if IsCursorMode then
		OBJECTtoHANDsmooth = 0.2
		HANDtoOBJECTsmooth = 0.1
	end

	updateObjectInReach(hand)
	_EngineFuncs[359](hand.objectGrabbed.lua, "OnHandGrabbed", hand.side, hand.objectGrabbed.col, hand.col, _CScript.S04490185084381500306389702349857039(), true, 0, hand.objectGrabbed.inputParams)

	local dtfactor = hand.dt * 90 / 1000
	hand.timeTryingToGrab = hand.timeTryingToGrab + hand.dt
	local dAngle = Vector4()
	local dPos = Vector4()
	local targetObjmat = nil
	local handCurrent = hand.current:Clone()
	local objectCol = hand.objectGrabbed.col
	local wObjectInHand = hand.objectGrabbed.grabmat
	local objMat = _FFILocalFuncs[77](objectCol)
	local secondHandGrab = hand.objectGrabbed.is2ndGrab
	local isSemiStatic = hand.objectGrabbed.isSemiStatic

	if isSemiStatic or secondHandGrab then
		local GrabInObject = _FFILocalFuncs[159](wObjectInHand)
		targetObjmat = GrabInObject * objMat
		dPos = targetObjmat.T - handCurrent.T

		if isSemiStatic then
			local palmPos = handCurrent.T + dPos * (1 - (1 - HANDtoOBJECTsmoothStatic)^dtfactor)
			hand.forcedGesture = {
				intensity = 1,
				name = hand.objectGrabbed.grabGesture,
				palmPos = palmPos
			}
		end
	else
		local grabpos = hand.objectGrabbed.grabpos

		if wObjectInHand then
			targetObjmat = wObjectInHand * handCurrent
		elseif grabpos then
			local objToGrabPos = objMat * grabpos - objMat.T
			local q = _FFILocalFuncs[140](hand.current.K, objToGrabPos)
			targetObjmat = objMat * _FFILocalFuncs[152](q)
			targetObjmat.T = objMat.T - (objMat * grabpos - handCurrent.T)
		end

		local ratio = 1 - (1 - OBJECTtoHANDsmooth)^dtfactor

		if not hand.objectConstraint and not hand.objectGrabbed.is2ndGrab and _CScript.S0562105453697151581281310234985703984251463252784819949(hand.objectGrabbed.col) then
			_EngineFuncs[349](_CScript.S09170199977691478543139802349857039842(), "create hand-obj Constraint in tryingtograb")

			hand.objectConstraint = NewConstraint(hand.col, hand.objectGrabbed.col, "I", "K")
		end

		if hand.objectConstraint then
			local mat = _FFILocalFuncs[156](objMat, targetObjmat, ratio)

			_CScript.S060516042476841237119268023498570398(objectCol, mat)
			hand.objectConstraint.apply(objMat.T, ConstraintConstant)
			_CScript.S060516042476841237119268023498570398(objectCol, objMat)
		end

		MO_SetVelocity(objectCol, targetObjmat, true, ratio)

		local v = _FFILocalFuncs[65](objectCol)

		_CScript.S06021366987231127570825502349857039842514632(objectCol, v + _FFILocalFuncs[65](MotionBody))

		dAngle = _FFILocalFuncs[130](_FFILocalFuncs[132](_FFILocalFuncs[137](_FFILocalFuncs[136](objMat)), _FFILocalFuncs[136](targetObjmat)))
		dPos = objMat.T - targetObjmat.T
		hand.toObjFactor = hand.toObjFactor * HANDtoOBJECTsmooth^dtfactor
		local handOnObjPos = (hand.objectGrabbed.lgrabInObj * objMat).T
		local palmPos = handOnObjPos + _FFILocalFuncs[65](MotionBody) * hand.dt * 0.001
		hand.forcedGesture = {
			intensity = 1,
			name = "preGrab",
			palmPos = palmPos,
			forcedTranslationSmooth = hand.toObjFactor
		}
	end

	handTestStretch(hand)

	if hand.dropObject then
		_EngineFuncs[349]("object was asked to be dropped")
		handChangeState(hand, "TryingToGrabExit")
	else
		local grabPressed = hand[hand.grabInput .. "Pressed"]
		local objectHasReachedHand = dAngle:Norm() < 0.2 and dPos:Norm() < 5 or hand.objectGrabbed.forceInHand

		if not grabPressed or hand.timeTryingToGrab > 1000 or objectHasReachedHand then
			local objNetID = LUA_GetNetID(hand.objectGrabbed.lua)
			local isMaster = not objNetID or _CScript.S06640856874094908125333102349857039842(objNetID)

			if objectHasReachedHand and isMaster then
				if isSemiStatic then
					hand.wantedG = targetObjmat
				elseif not secondHandGrab then
					hand.objectGrabbed.grabObjmat = targetObjmat
				end

				handChangeState(hand, "ObjectGrabbedEnter")
			else
				_EngineFuncs[349]((hand.side == 1 and "##C00Fleft" or "##C0F0right") .. "##CFFF : " .. "The object " .. _FFILocalFuncs[80](objectCol))

				if not isMaster then
					_EngineFuncs[349]("IS NOT MASTER: SO I CAN'T GRAB IT ==> It's NOT a 3C BUG")
				elseif hand.timeTryingToGrab > 1000 then
					_EngineFuncs[349]("Was too long to grab")
				elseif not grabPressed then
					_EngineFuncs[349]("was dropped because Grab was released")
				end

				handChangeState(hand, "TryingToGrabExit")
			end
		end
	end
end

function onTryingToGrabExit(hand)
	if hand.objectGrabbed then
		_EngineFuncs[180](hand.objectGrabbed.col, true)

		hand.hideError = false

		if hand.objectGrabbed.col then
			if hand.objectGrabbed.is2ndGrab then
				_CScript.S06021366987231127570825502349857039842514632(hand.objectGrabbed.col, Vector4())
			else
				_CScript.S06021366987231127570825502349857039842514632(hand.objectGrabbed.col, _FFILocalFuncs[65](MotionBody))
				_CScript.S058202966575216521117465023498570398425146325(hand.objectGrabbed.col, Vector4())
				_EngineFuncs[359](hand.objectGrabbed.lua, "OnHandUngrab", hand.side, hand.objectGrabbed.col, hand.col, _CScript.S04490185084381500306389702349857039(), _FFILocalFuncs[63](hand.objectGrabbed.col))
			end
		end

		if hand.objectGrabbed.lua then
			_EngineFuncs[359](this.World, "WORLD_AI_UnregisterOnLuaDestroy", hand.objectGrabbed.lua, "GrabbedObjectIsDestroyedCallback" .. hand.side)
		end

		if not hand.objectGrabbed.is2ndGrab then
			notifySlotObjectTryingToGrabFail(hand.objectGrabbed, hand.side)
		end

		_EngineFuncs[349]("TRYINGTOGRAB FAILED !!!!!!!!!!!!!")

		if not hand.objectGrabbed.is2ndGrab then
			AddObjectIn3CCollisions(hand.objectGrabbed.col)
			releaseControlOfObject(hand)
		end
	end

	if hand.objectConstraint then
		hand.objectConstraint.delete()

		hand.objectConstraint = nil
	end

	hand.objectGrabbed = nil

	handChangeState(hand, "HandFree")
end

function excludeWithObjsOwnByPlayer(col)
	objs = GetObjectsOwnedByPlayer()

	for obj in pairs(objs) do
		if obj ~= col then
			_CScript.S046500774556823524562035023498570398425146325278481994957(col, obj)
		end
	end
end

function onObjectGrabbedEnter(hand)
	excludeWithObjsOwnByPlayer(hand.objectGrabbed.col)

	if not hand.objectGrabbed.is2ndGrab then
		getControlOfObject(hand, false)
	end

	hand.timegrabbed = _CScript.S09231836102136961342571202349857039()
	hand.grabJustPressed = false
	hand.objectGrabbed.isSemiStatic = ObjectIsLikeStatic(hand.objectGrabbed.col, hand.objectGrabbed.lua)
	hand.objectGrabbed.netId = LUA_GetNetID(hand.objectGrabbed.lua)

	if not hand.objectGrabbed.is2ndGrab then
		if _CScript.S0562105453697151581281310234985703984251463252784819949(hand.objectGrabbed.col) and not hand.objectGrabbed.wasOnSlot then
			hand.dropObject = true
		end

		notifySlotObjectInHand(hand.objectGrabbed, hand.side)

		local objmat = _FFILocalFuncs[77](hand.objectGrabbed.col)

		if hand.objectGrabbed.grabObjmat then
			_CScript.S060516042476841237119268023498570398(hand.objectGrabbed.col, hand.objectGrabbed.grabObjmat)
			updateHandBodyConstraint(hand)
			hand.bodyConstraint.disable(true)
		end

		if not hand.objectConstraint then
			_EngineFuncs[349](_CScript.S09170199977691478543139802349857039842(), "create hand-obj Constraint")

			hand.objectConstraint = NewConstraint(hand.col, hand.objectGrabbed.col, "I", "K")
		end

		local point = hand.objectGrabbed.ConstraintMat and (hand.objectGrabbed.ConstraintMat * objmat).T or hand.current.T

		hand.objectConstraint.apply(point, ConstraintConstant, ConstraintConstant)
		_CScript.S060516042476841237119268023498570398(hand.objectGrabbed.col, objmat)
	end

	hand.ForceAverageVelocity = nil
	hand.averageVelocity = Vector4()
	hand.ForceAverageW = nil
	hand.averageW = Vector4()

	if _FFILocalFuncs[170]() ~= -1 then
		_EngineFuncs[359](hand.objectGrabbed.lua, "INPUT_SetVirtualChannel", _FFILocalFuncs[170]())
	end

	local grabSound = "Play_Mc_Fol_HandGrab"

	if not hand.objectGrabbed.is2ndGrab then
		local result = _EngineFuncs[359](hand.objectGrabbed.lua, "OnHandJustGrab", hand.side, _CScript.S03770792633994897650922102349857039842514(), this.PlayerID)

		if result then
			grabSound = result.OverrideGrabSound or grabSound
		end

		hand.objectGrabbed.forceHold = result and result.ForceHold
	else
		local result = _EngineFuncs[359](hand.objectGrabbed.lua, "On2ndHandJustGrab", hand.side, hand.objectGrabbed.movingNodes, hand.objectGrabbed.grabmat)

		if result then
			grabSound = result.OverrideGrabSound or grabSound
		end
	end

	if not hand.objectGrabbed.skipGrabSound then
		if IsMasterPlayer() then
			_CScript.S089911207579056319704596023498570(hand.SndID, grabSound)
		end

		local volume = _CScript.S05690214918219963317751702349857039(hand.objectGrabbed.col) and 3000 or _EngineFuncs[209](hand.objectGrabbed.col)

		_CScript.S090802837791674067141196023498570398(hand.SndID, "RTPC_ObjectSize", volume^0.3333333333333333)
	end

	hand.hideError = false

	handChangeState(hand, "ObjectGrabbed")
end

local function computeObjectAverageVelocity(hand)
	if not _CScript.S05690214918219963317751702349857039(hand.objectGrabbed.col) then
		local dtfactor = hand.dt * 90 / 1000
		local newV = _FFILocalFuncs[78](MotionBody) * INPUT_GetVelocity(hand.side)

		if IsGravity then
			factor = 1 + math.min(1, newV:Norm() / 200) * 7
		else
			factor = 1 + math.min(1, newV:Norm() / 200) * 3
		end

		newV = _FFILocalFuncs[65](MotionBody) + newV * factor
		hand.averageVelocity = _FFILocalFuncs[163](newV, hand.averageVelocity, 0.95^dtfactor)
		hand.averageW = _FFILocalFuncs[163](_FFILocalFuncs[63](hand.objectGrabbed.col), hand.averageW, 0.5^dtfactor)
	end
end

function onObjectGrabbed(hand)
	updateObjectInReach(hand)

	if hand.isStreched then
		_EngineFuncs[212](hand.objectGrabbed.col, false)

		hand.isStreched = false
	else
		_EngineFuncs[212](hand.objectGrabbed.col, true)
	end

	local wtrigpos = hand.objectGrabbed.AnimateTrig and (hand.point and -1 or hand.triggerPos) or 0
	hand.trigpos = _CScript.S026414473385570074520150023498(hand.trigpos or 0, wtrigpos, wtrigpos > 0.01 and 1 or 0.3)
	hand.forcedGesture = {
		name = hand.objectGrabbed.grabGesture,
		intensity = hand.objectGrabbed.grabIntensity,
		trigpos = hand.trigpos
	}

	if hand.objectConstraint then
		hand.objectConstraint.apply(nil, ConstraintConstant, ConstraintConstant)
	end

	handTestStretch(hand)
	computeObjectAverageVelocity(hand)

	hand.objectGrabbed.isSemiStatic = ObjectIsLikeStatic(hand.objectGrabbed.col, hand.objectGrabbed.lua)

	if hand.objectGrabbed.isSemiStatic then
		_CScript.S06021366987231127570825502349857039842514632(MotionBody, Vector4())
	end

	if not hand.objectGrabbed.is2ndGrab then
		local handGrabReturn = _EngineFuncs[359](hand.objectGrabbed.lua, "OnHandGrabbed", hand.side, hand.objectGrabbed.col, hand.col, _CScript.S04490185084381500306389702349857039(), false, math.max(0, hand.trigpos), hand.objectGrabbed.inputParams)

		if handGrabReturn then
			if handGrabReturn.SpeedToAddToBody then
				SpeedToAddToBody = SpeedToAddToBody + handGrabReturn.SpeedToAddToBody
			end

			if handGrabReturn.Intensity then
				hand.objectGrabbed.grabIntensity = 1 - handGrabReturn.Intensity
			end
		end
	else
		local otherHand = Hands[otherSide[hand.side]]

		if otherHand.state ~= "ObjectGrabbed" then
			hand.dropObject = true
		end
	end

	local isMaster = not hand.objectGrabbed.netId or _CScript.S06640856874094908125333102349857039842(hand.objectGrabbed.netId)

	if not isMaster then
		_EngineFuncs[349]("DROP Object Since I'm not Master Anymore")

		hand.dropObject = true
	end

	if hand.dropObject then
		_EngineFuncs[349]("Drop Object " .. (hand.side == 1 and "left" or "righ") .. " " .. _EngineFuncs[295](_CScript.S053800167471736753394882023498570(hand.objectGrabbed.col)))
		handChangeState(hand, "ObjectGrabbedExit")
	else
		local grabPressed = hand[hand.grabInput .. "Pressed"]
		local grabJustPressed = hand[hand.grabInput .. "JustPressed"]
		local grabJustReleased = hand[hand.grabInput .. "JustReleased"]

		if hand.forceUnGrabOnGrabButton then
			grabPressed = hand.grabPressed
			grabJustPressed = hand.grabJustPressed
			grabJustReleased = hand.grabJustReleased
		end

		if TOGGLEHOLD and not hand.objectGrabbed.sameObjectGrabbed and not hand.objectGrabbed.forceHold then
			local toggleRelease = grabJustPressed
			local released = toggleRelease

			if not TOGGLEONLY then
				released = holdReleased or toggleRelease
			end

			if released then
				grabJustPressed = false

				handChangeState(hand, "ObjectGrabbedExit")
			end
		elseif not grabPressed then
			handChangeState(hand, "ObjectGrabbedExit")
		end
	end
end

function onObjectGrabbedExit(hand)
	if hand.objectGrabbed then
		if hand.objectGrabbed.lua == Slots[2].objectLua or hand.objectGrabbed.lua == Slots[1].objectLua then
			hand.lastWeaponGrabbedLua = hand.objectGrabbed.lua
		end

		if not hand.objectGrabbed.is2ndGrab then
			if _EngineFuncs[357](this.World, "WORLD_AI_MotionIsValid", hand.objectGrabbed.col) then
				_EngineFuncs[180](hand.objectGrabbed.col, true)

				if not _CScript.S05690214918219963317751702349857039(hand.objectGrabbed.col) then
					computeObjectAverageVelocity(hand)

					local obj = hand.objectGrabbed.col

					_CScript.S06021366987231127570825502349857039842514632(obj, hand.ForceAverageVelocity or hand.averageVelocity)
					_CScript.S058202966575216521117465023498570398425146325(obj, hand.ForceAverageW or hand.averageW)

					hand.ForceAverageVelocity = nil
					hand.ForceAverageW = nil
				end
			end

			if hand.objectConstraint then
				hand.objectConstraint.delete()

				hand.objectConstraint = nil
			end

			hand.bodyConstraint.removeGrabbedBody()

			hand.colList[hand.objectGrabbed.col] = true

			AddObjectIn3CCollisions(hand.objectGrabbed.col)

			hand.trigpos = 0

			if hand.objectGrabbed.lua and not isMotionInSlot(hand.objectGrabbed.col) then
				_EngineFuncs[356](hand.objectGrabbed.lua, "SetInSpace")
			end

			_EngineFuncs[359](hand.objectGrabbed.lua, "OnHandUngrab", hand.side, hand.objectGrabbed.col, hand.col, _CScript.S04490185084381500306389702349857039(), _FFILocalFuncs[63](hand.objectGrabbed.col))
			notifySlotObjectOutOfHand(hand.objectGrabbed, hand.side)
			releaseControlOfObject(hand)
		else
			_EngineFuncs[359](hand.objectGrabbed.lua, "On2ndHandJustUnGrab", hand.side, hand.objectGrabbed.movingNodes)
		end

		_EngineFuncs[359](this.World, "WORLD_AI_UnregisterOnLuaDestroy", hand.objectGrabbed.lua, "GrabbedObjectIsDestroyedCallback" .. hand.side)
	end

	hand.objectGrabbed = nil

	updateHandBodyConstraint(hand)
	handChangeState(hand, "HandFree")
end

function GrabbedObjectIsDestroyedCallback(side, object)
	local hand = Hands[side]

	_EngineFuncs[349]("obj in HAND detruit", _FFILocalFuncs[80](object))

	if hand.state == "ObjectGrabbed" then
		handChangeState(hand, "ObjectGrabbedExit")
	else
		_EngineFuncs[349]("Obj destroyed tryingtograb exit ")
		handChangeState(hand, "TryingToGrabExit")
	end
end

_G["GrabbedObjectIsDestroyedCallback" .. 1] = function (...)
	GrabbedObjectIsDestroyedCallback(1, ...)
end

_G["GrabbedObjectIsDestroyedCallback" .. 2] = function (...)
	GrabbedObjectIsDestroyedCallback(2, ...)
end

function updateHandBodyConstraint(hand)
	local mat = hand.wantedG * _FFILocalFuncs[159](_FFILocalFuncs[78](MotionBody))

	if ishandstate(hand, "ObjectGrabbed", "ObjectGrabbedEnter") and not hand.objectGrabbed.is2ndGrab then
		hand.bodyConstraint.apply(mat, hand.objectGrabbed)
	else
		hand.bodyConstraint.apply(mat, nil)
	end
end

function updateHandAnim(hand)
	local bodymat = _FFILocalFuncs[78](MotionBody)
	hand.isGrabbingObject = hand.state == "ObjectGrabbed"
	local forcedGesture = hand.externalForcedGesture or hand.forcedGesture
	hand.externalForcedGestureForNet = _EngineFuncs[304](hand.externalForcedGesture)
	hand.externalForcedGesture = nil
	hand.isPreGrabbingObject = false
	hand.thumbup = hand.grabPressed and not INPUT_IsButtonTouched(hand.side, 64)
	hand.point = hand.grabPressed and not INPUT_IsButtonTouched(hand.side, 128)

	if IsMovePs4 then
		hand.point = not hand.grabPressed and hand.triggerPressed
		hand.thumbup = hand.grabPressed and hand.triggerPressed
	end

	if hand.isGrabbingObject and hand.objectGrabbed.NoPoint then
		hand.point = false
	end

	Body_AnimHand(hand.wantedL, hand.side, bodymat, hand.isPreGrabbingObject, hand.isGrabbingObject, hand.grabPressed, forcedGesture, hand.thumbup, hand.point, MyVR_GetViewMatrix())
end

function preloadArrow()
	ArrowSprite = MEDIA_Preload(".\\DATA\\Assets\\UI\\Rot_Arrow.png")
end

local ArrowAlpha = {
	[-1.0] = 0,
	[1.0] = 0
}

local function _showArrow(handpos, headpos, rotdir, wantedAlpha, smooth)
	ArrowAlpha[rotdir] = ArrowAlpha[rotdir] * smooth + wantedAlpha * (1 - smooth)

	if ArrowAlpha[rotdir] > 0.01 then
		local factor = math.min(RotateWithTheHandW:Norm() / 2, 1)
		factor = RotateWithTheHandW * Vector4(0, 0, 1, 0) * rotdir < 0 and factor or 0
		local tsec = _CScript.S09231836102136961342571202349857039() * 0.001
		local angle = math.sin(1.5 * tsec * math.pi * 2) * math.pi / 50
		angle = -(math.pi / 13) - angle * (1 - factor)
		local fwd = _FFILocalFuncs[125](Vector4(0, 0, 1, 0) * angle * rotdir) * (handpos - headpos)
		local pos = headpos + fwd + fwd:Normalize() * 0 + Vector4(0, 0, 1, 0) * 0
		local color = _FFILocalFuncs[163](Vector4(1, 0, 0, 1), Vector4(0, 1, 0, 1), factor)
		pos.w = 1.5 + 1.5 * factor

		Draw2DSprite(pos, ArrowSprite, color * ArrowAlpha[rotdir], true, Vector4(0, 0, rotdir, 1))
	end
end

function showHandRotArrow(hand, headmat, dtfactor, enabled)
	local headpos = headmat.T + headmat * Vector4(0, 0, 10, 0)
	local handpos = _FFILocalFuncs[79](hand.col)
	local smooth = 0.9^dtfactor
	local enabled = enabled and isModePro() and 1 or 0
	local alphaLeft = enabled * (hand.rotateWithHand and hand.wantedRotdir ~= -1 and 1 or 0)

	_showArrow(handpos, headpos, 1, alphaLeft, smooth)

	local alphaRight = enabled * (hand.rotateWithHand and hand.wantedRotdir ~= 1 and 1 or 0)

	_showArrow(handpos, headpos, -1, alphaRight, smooth)
end

function initRotateWithTheHands()
	RotateWithTheHandW = Vector4()
	DecelerateRotateWithTheHands = true
end

function rotateWithTheHands()
	local left_handed = _EngineFuncs[352](LUA_ManSave, InvertStick_Cache)
	local dt = _CScript.S0920048163272665575829650234985703984()
	local handR = Hands[left_handed and 1 or 2]

	rotateWithTheHand(handR, dt)

	if DecelerateRotateWithTheHands then
		local dtfactor = dt * 90 / 1000
		RotateWithTheHandW = RotateWithTheHandW * 0.5^dtfactor
	end

	if RotateWithTheHandW:Norm() > 0.01 then
		player.isQuickRotating = true

		fixHandConstraints(true)
		rotateBodyAroundTheHead(RotateWithTheHandW)
	else
		player.isQuickRotating = false

		fixHandConstraints(false)
	end
end

function isRotatingWithTheHands()
	return Hands[2].rotateWithHand
end

function rotateWithTheHand(hand, dt)
	local isTrackPad = INPUT_IsTrackPad(hand.side)
	local rotatepressed = hand.rotatePressed
	local stick = INPUT_StickGet(hand.side)

	if isTrackPad then
		rotatepressed = rotatepressed and stick:Norm() < 0.3
	end

	local stickx = stick.x
	local isStickRot = math.abs(stickx) > 0.6 and not rotatepressed

	if isTrackPad then
		isStickRot = isStickRot and INPUT_IsButtonPressed(hand.side, 4)
	end

	local isRot = rotatepressed or isStickRot
	local isForced = hand.forcePosition and hand.forcePosition.currentBlend > 0.001
	hand.rotateWithHand = isRot
	DecelerateRotateWithTheHands = true

	if hand.rotateWithHand then
		hand.wantedRotdir = isStickRot and (stickx > 0 and 1 or -1) or nil
		local vertical = Vector4(0, 1, 0, 0)
		local rotaxis = Vector4(0, 0, 1, 0)
		hand.headposRef = hand.headposRef or MyGetHeadToCameraMatrix().T:Clone()
		local handpos = hand.posLocal
		local headToHand = handpos - hand.headposRef
		headToHand.y = 0
		hand.lastHeadToHand = hand.lastHeadToHand or headToHand
		local q = _FFILocalFuncs[126](hand.lastHeadToHand, headToHand)
		hand.lastHeadToHand = headToHand:Clone()
		local rotdir = q * vertical > 0 and 1 or -1
		local rot = rotaxis * q:Norm() * rotdir
		rot = rot * -2

		if not hand.wantedRotdir or rotdir == hand.wantedRotdir then
			local invdtSec = 1000 / dt
			RotateWithTheHandW = rot * invdtSec
			DecelerateRotateWithTheHands = false
		end

		if hand.state == "HandFree" then
			if hand.rotateSign == -1 then
				hand.forcedGesture = {
					intensity = 0.9,
					name = "point"
				}
			else
				local i = math.min((RotateWithTheHandW:Norm() - 1) * 0.3 + 0.6, 1)
				hand.forcedGesture = {
					name = "renaissance",
					intensity = i
				}
			end
		end
	else
		hand.lastHeadToHand = nil
		hand.headposRef = nil
	end
end

function initRotateBodyAroundTheHead()
	AngularSpeedAroundTheHead = Vector4()

	initRotateWithTheHands()
end

function rotateBodyAroundTheHead(w)
	AngularSpeedAroundTheHead = AngularSpeedAroundTheHead + w
end

function updateRotateBodyAroundTheHead()
	local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
	local dtfactor = dt * 90 / 1000
	local theta = AngularSpeedAroundTheHead * dt / 1000
	theta = theta:Normalize(true) * (theta:Norm() % (math.pi * 2))
	local rot = _FFILocalFuncs[125](theta)

	_CScript.S058202966575216521117465023498570398425146325(MotionBody, AngularSpeedAroundTheHead)

	local bodymat = _FFILocalFuncs[78](MotionBody)
	local vrView = MyVR_GetViewMatrix()
	local neckPos = vrView.T + vrView.K * 7 * Body_GetScale()
	local nBodymat = bodymat * rot
	nBodymat.T = nBodymat.T + bodymat * neckPos - nBodymat * neckPos

	_CScript.S06081242284398273149606002349857039842(MotionBody, nBodymat.T)

	AngularSpeedAroundTheHead = Vector4()
end

function correctBodymat(mat)
	mat.J = Vector4(0, 0, 1)
	mat.I.z = 0
	mat.I = mat.I:Normalize(true)
	mat.K = mat.I^mat.J

	return mat
end

function rotateBodyAroundTheHeadAng(rot)
	local handR = Hands[2]
	local handL = Hands[1]

	if not handR.isAnchored or not handL.isAnchored then
		theta = rot:Normalize(true) * (rot:Norm() % (math.pi * 2))
		local rot = _FFILocalFuncs[125](theta)
		local bodymat = _FFILocalFuncs[78](MotionBody)
		local vrView = MyVR_GetViewMatrix()
		local neckPos = vrView.T + vrView.K * 7 * Body_GetScale()

		if handR.isAnchored then
			neckPos = handR.wantedL.T
		elseif handL.isAnchored then
			neckPos = handL.wantedL.T
		end

		local nBodymat = bodymat * rot
		nBodymat.T = nBodymat.T + bodymat * neckPos - nBodymat * neckPos
		nBodymat = correctBodymat(nBodymat)

		_CScript.S06081242284398273149606002349857039842(MotionBody, nBodymat.T)
		_CScript.S058202966575216521117465023498570398425146325(MotionBody, theta * 1000 / _CScript.S0920048163272665575829650234985703984())
	end
end

function initRotateBodyWithTheStick()
	RotStickImpulseDone = false
	RotStick = nil
end

function fixHandConstraints(disable)
	local handR = Hands[2]
	local handL = Hands[1]

	if disable then
		handR.bodyConstraint.disable()
		handL.bodyConstraint.disable()
	else
		handR.bodyConstraint.enable()
		handL.bodyConstraint.enable()
	end
end

function getRotStickTargetAngle(sign)
	local bodymat = _FFILocalFuncs[78](MotionBody)
	local mydir = -bodymat.K
	mydir.z = 0
	local angleToAxisI = _FFILocalFuncs[126](mydir, Vector4(1)).z
	local target = angleToAxisI + math.pi / 4 * sign
	target = math.floor(0.5 + target / (math.pi / 4)) * math.pi / 4

	return target - angleToAxisI
end

function rotateBodyWithCursor(enabled)
	local euler = MATRIX_ToEulerAnglesRPY(internal_AimMatrix)
	local input = INPUT_StickGet(2) * player.GlobalFOV / 75
	local yawDelta = input.x
	euler.y = euler.y + yawDelta
	local pitchDelta = -input.y
	local wantedPitch = math.min(math.max(-math.pi * 0.49, euler.x + pitchDelta), math.pi * 0.45)
	euler.x = euler.x + wantedPitch - euler.x
	internal_AimMatrix = MATRIX_FromEulerAnglesRPY(euler)
	internal_AimMatrix.T.w = 1
	AimMatrix = internal_AimMatrix:Clone()
	local handR = Hands[2]
	local handL = Hands[1]

	if handR.recoilMoveSight then
		AimMatrix = _FFILocalFuncs[153](AimMatrix, "I", -handR.forcedAngle)
	end

	if handL.recoilMoveSight then
		AimMatrix = _FFILocalFuncs[153](AimMatrix, "I", -handL.forcedAngle)
	end

	fixHandConstraints(true)

	IsHeadLocomotion = true
end

function rotateBodyWithTheStick(enabled)
	local left_NavControl = _EngineFuncs[352](LUA_ManSave, InvertStick_Cache)
	local rside = left_NavControl and 1 or 2
	local iright = left_NavControl and 0 or 1
	local rStick = INPUT_StickGet(rside)

	if NavigateWIthPad then
		local rStickP = _CScript.S03420257366697747288966602349857(iright)
		rStick = math.abs(rStickP.x) < math.abs(rStick.x) and rStick or rStickP
	end

	if INPUT_IsTrackPad(rside) and not INPUT_IsButtonPressed(rside, 4) then
		rStick = Vector2()
	end

	if NavigateWithrudder then
		local axes = _EngineFuncs[26]()

		if axes then
			local rStickRudder = Vector2(axes.Rotation, 0)
			rStick = Vector2(math.abs(rStick.x) < math.abs(axes.Rotation) and axes.Rotation or rStick.x, 0)
		end
	end

	local rot = -rStick.x
	local sign = rot > 0 and 1 or -1

	if NavigateWithrudder or _EngineFuncs[352](WORLD_AI, 15) == 2 then
		if enabled then
			local sensibility = _EngineFuncs[352](WORLD_AI, 54) or 0.75
			sensibility = sensibility + 0.25
			local dt = _CScript.S0920048163272665575829650234985703984() * 0.001
			rot = NavigateWithrudder and rot or getCalibratedInput(rot)
			rot = rot * math.pi * 2 * sensibility * dt
			SmoothRot = _CScript.S026414473385570074520150023498(SmoothRot or 0, rot, 0.5^(dt * 90))
			player.isQuickRotating = math.abs(rot) > 0.01

			rotateBodyAroundTheHeadAng(SmoothRot * Vector4(0, 0, 1))
			fixHandConstraints(true)
		else
			SmoothRot = 0
		end
	else
		if enabled then
			local updown = math.abs(rStick.y)
			local triggerRot = (IsMovePs4 or NavigateWithrudder or updown < 0.5) and math.abs(rot) > 0.7

			if triggerRot and not RotStickImpulseDone then
				local target = getRotStickTargetAngle(sign)
				RotStick = {
					ratio = 1,
					angle = 0,
					bodymat = _FFILocalFuncs[78](MotionBody),
					target = target,
					sign = sign,
					timestamp = _CScript.S09231836102136961342571202349857039()
				}
			end

			RotStickImpulseDone = triggerRot
		end

		if RotStick then
			local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
			local dtfactor = dt * 90 / 1000
			local angletarget = RotStick.target * RotStick.ratio
			local angle = _CScript.S026414473385570074520150023498(angletarget, RotStick.angle, 0.77^dtfactor)
			local speed = _FFILocalFuncs[65](MotionBody):Norm()
			local ratioV = math.min(math.max(0, (speed - 600) / (MaxBodySpeedBooster - 600)), 1)
			local rotstickMaxW = 0.4 - ratioV * 0.33
			local maxv = rotstickMaxW * dtfactor
			local dangle = math.min(math.max(-maxv, angle - RotStick.angle), maxv)
			RotStick.angle = RotStick.angle + dangle

			rotateBodyAroundTheHeadAng(dangle * Vector4(0, 0, 1))

			local angleleft = math.abs(RotStick.angle - angletarget)
			local rotdone = angleleft < 0.0001
			player.isQuickRotating = not rotdone

			if rotdone then
				RotStick = nil
			end
		else
			player.isQuickRotating = false

			if not player.isAnchored then
				_CScript.S058202966575216521117465023498570398425146325(MotionBody, Vector4())
			end
		end

		fixHandConstraints(player.isQuickRotating)
	end
end

local function fixHandMatrix(hand, matL, bodymat)
	_CScript.S06021366987231127570825502349857039842514632(hand.col, Vector4())
	_CScript.S058202966575216521117465023498570398425146325(hand.col, Vector4())

	hand.wantedG = hand.anchor.handMatG:Clone()
	hand.wantedG.T = hand.wantedG.T
	local actualBodymat = _FFILocalFuncs[78](MotionBody)
	hand.wantedG = _FFILocalFuncs[122](hand.wantedG, bodymat.K, actualBodymat.K)
	hand.wantedL = hand.wantedG * _FFILocalFuncs[159](bodymat)
	hand.current = hand.wantedG:Clone()

	_CScript.S060516042476841237119268023498570398(hand.col, hand.current)
	updateHandBodyConstraint(hand)
end

local lastContactOnBody = {}

local function fixSpeedOncontact()
	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local smooth = 0.1^dtfactor
	local handR = Hands[2]
	local handL = Hands[1]
	local isGrabR = ishandstate(handR, "ObjectGrabbed", "TryingToGrab") and not handR.objectGrabbed.is2ndGrab
	local isGrabL = ishandstate(handL, "ObjectGrabbed", "TryingToGrab") and not handL.objectGrabbed.is2ndGrab
	local objR = isGrabR and handR.objectGrabbed.col or handR.col
	local objL = isGrabL and handL.objectGrabbed.col or handL.col
	local newlastContactOnBody = {}
	local ispushed = false
	local v = _FFILocalFuncs[65](MotionBody)

	for _, obj in ipairs({
		MotionTorso,
		MotionHead,
		objR,
		objL
	}) do
		local contact = -_FFILocalFuncs[72](obj)

		if contact:Norm() > 0 then
			contact = contact:Normalize()
			local last = lastContactOnBody[obj] or contact
			contact = contact * _FFILocalFuncs[125](_FFILocalFuncs[126](last, contact) * smooth)
			newlastContactOnBody[obj] = contact

			RenderDebugVector(Hands[2].wantedG.T, contact * 100, Vector4(0, 1, 0, 1))

			local push = math.max(0, v * contact)
			ispushed = ispushed or push > 0
			v = v - push * contact
		end
	end

	lastContactOnBody = newlastContactOnBody

	if ispushed then
		v = math.min(v:Norm(), 300) * v:Normalize(true)
	end

	_CScript.S06021366987231127570825502349857039842514632(MotionBody, v)
end

local function oneHandGrabbedToAnchor(hand, bodymat, dt)
	if hand.isAnchored then
		local handMatL = hand.wantedL
		local toWorld = bodymat:Clone()
		toWorld.T = Vector4()

		if not hand.anchor or hand.canRotateBody and not hand.anchor.inRotation then
			bodymat.T = bodymat.T - Vector4(0, 0, 20)
			hand.anchor = {
				handMatL = handMatL:Clone(),
				inRotation = hand.canRotateBody,
				handMatG = handMatL * bodymat,
				bodymat = bodymat:Clone(),
				toWorld = toWorld:Clone(),
				localrot = Matrix(),
				v = _FFILocalFuncs[65](MotionBody)
			}
		end

		local anchor = hand.anchor
		anchor.inRotation = hand.canRotateBody

		if hand.canRotateBody then
			local forward = Vector4(0, 0, -1)
			local newForward = _FFILocalFuncs[159](anchor.handMatL) * handMatL * forward
			newForward.y = 0
			local qrot = _FFILocalFuncs[126](forward, newForward:Normalize())
			local localrot = _FFILocalFuncs[125](qrot * 0.75)
			local dtfactor = dt * 90 / 1000
			anchor.localrot = _FFILocalFuncs[156](anchor.localrot, localrot, 0.3^dtfactor)
			bodymat = anchor.localrot * anchor.bodymat
		end

		bodymat.T = anchor.bodymat.T + anchor.toWorld * anchor.handMatL.T - toWorld * anchor.handMatL.T
		bodymat.T = bodymat.T - toWorld * (handMatL.T - anchor.handMatL.T) * hand.anchorTranslationFactor
		local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local body = anchor.bodymat
		local matG = anchor.handMatG
		body.T = body.T + (hand.canAnchorPos - matG.T) * (1 - 0.8^dtfactor)
		matG.T = matG.T + (hand.canAnchorPos - matG.T) * (1 - 0.8^dtfactor)

		MO_SetVelocity(MotionBody, bodymat, true, 1)

		player.thrown = true

		fixHandMatrix(hand, hand.anchor.handMatL, hand.anchor.bodymat)
	else
		hand.anchor = nil
	end
end

local AnchorBothHand = nil

function handsGrabbedToAnchor(handL, handR, dt)
	local bodymat = _FFILocalFuncs[78](MotionBody)
	local handR = Hands[2]
	local handL = Hands[1]

	if handR.isAnchored and handL.isAnchored then
		handR.anchor = nil
		handL.anchor = nil
		local posl = handL.wantedL.T
		local posr = handR.wantedL.T
		local pivot = (posl - posr):Normalize()
		local mid = (posl + posr) * 0.5
		local toWorld = bodymat:Clone()
		toWorld.T = Vector4()

		if not AnchorBothHand then
			AnchorBothHand = {
				mid = mid:Clone(),
				pivot = pivot:Clone(),
				matl = handL.wantedL:Clone(),
				matr = handR.wantedL:Clone(),
				bodymat = bodymat:Clone(),
				toWorld = toWorld:Clone(),
				localrot = Matrix()
			}
		end

		AnchorBothHand.pivot.y = 0
		pivot.y = 0
		local qrot = _FFILocalFuncs[126](AnchorBothHand.pivot, pivot)
		local angle = qrot:Norm() * 1
		local localrot = _FFILocalFuncs[125](qrot:Normalize() * angle)
		local dtfactor = dt * 90 / 1000
		AnchorBothHand.localrot = _FFILocalFuncs[156](AnchorBothHand.localrot, localrot, 0.9^dtfactor)
		bodymat = AnchorBothHand.localrot * AnchorBothHand.bodymat
		bodymat.T = AnchorBothHand.bodymat.T + AnchorBothHand.toWorld * AnchorBothHand.mid - toWorld * AnchorBothHand.mid
		bodymat.T = bodymat.T - toWorld * (mid - AnchorBothHand.mid)

		MO_SetVelocity(MotionBody, bodymat, true)
		fixHandMatrix(handL, AnchorBothHand.matl, AnchorBothHand.bodymat)
		fixHandMatrix(handR, AnchorBothHand.matr, AnchorBothHand.bodymat)
	else
		AnchorBothHand = nil

		oneHandGrabbedToAnchor(handR, bodymat, dt)
		oneHandGrabbedToAnchor(handL, bodymat, dt)
	end

	player.isAnchored = handR.isAnchored or handL.isAnchored

	if player.isAnchored then
		fixSpeedOncontact()
	else
		lastContactOnBody = {}
	end

	if handR.wasAnchored ~= handR.isAnchored then
		_EngineFuncs[387](205, handR.isAnchored, handR.anchorlua, handR.side)
	end

	if handL.wasAnchored ~= handL.isAnchored then
		_EngineFuncs[387](205, handL.isAnchored, handL.anchorlua, handL.side)
	end

	if not player.isAnchored and player.thrown then
		local v = _FFILocalFuncs[65](MotionBody)

		_CScript.S06021366987231127570825502349857039842514632(MotionBody, v * 3)

		player.thrown = false
	end
end

TorsoHalfLength = (IsGravity and 45 or 40) * Body_GetScale()
ConstraintHead = {
	Stiffness = 1000000000000.0,
	Damping = 0.1,
	Freedom = "CONSTANT"
}
ConstraintTorso = {
	Stiffness = 1000000000000.0,
	Damping = 0.1,
	Freedom = "CONSTANT"
}

function teleportTorso(headToBodyMatrix, bodymat)
	local torsomat = bodymat:Clone()
	torsomat.T = (headToBodyMatrix * bodymat).T - torsomat * Vector4(0, TorsoHalfLength + 20 * Body_GetScale() * 2, 0)

	_CScript.S060516042476841237119268023498570398(MotionTorso, torsomat)
	_CScript.S06021366987231127570825502349857039842514632(MotionTorso, Vector4())
	_CScript.S058202966575216521117465023498570398425146325(MotionTorso, Vector4())
	TorsoBodyConstraint.apply(torsomat.T, ConstraintTorso)
	_CScript.S060516042476841237119268023498570398(MotionSoftCol, torsomat)
end

function updateTorso(headToBodyMatrix)
	local bodymat = _FFILocalFuncs[78](MotionBody)
	local torsoMatWant = bodymat:Clone()
	torsoMatWant.T = (headToBodyMatrix * bodymat).T - torsoMatWant * Vector4(0, TorsoHalfLength + 20 * Body_GetScale() * 2, 0)

	if IsGravity and HelmetAltitude then
		local dz = HelmetAltitude - headToBodyMatrix.T.y
		torsoMatWant.T.z = torsoMatWant.T.z + math.max(dz, 0)
	end

	local torsoMatCurrent = _FFILocalFuncs[78](MotionTorso)

	_CScript.S060516042476841237119268023498570398(MotionTorso, torsoMatWant)
	TorsoBodyConstraint.apply(torsoMatCurrent.T, ConstraintTorso)
	_CScript.S060516042476841237119268023498570398(MotionTorso, torsoMatCurrent)
	_CScript.S060516042476841237119268023498570398(MotionSoftCol, torsoMatCurrent)
end

SightMat = Matrix()

function SetSndObjectForcedPosition(position)
	SndObjectForcedPosition = position
end

function teleportHead(headToBodyMatrix, bodymat)
	local headMatWant = headToBodyMatrix * bodymat

	_CScript.S060516042476841237119268023498570398(MotionHead, headMatWant)
	_CScript.S06021366987231127570825502349857039842514632(MotionHead, Vector4())
	_CScript.S058202966575216521117465023498570398425146325(MotionHead, Vector4())
	HeadBodyConstraint.apply(headMatWant.T, ConstraintHead)
end

function updateHead(headToBodyMatrix)
	local bodymat = _FFILocalFuncs[78](MotionBody)
	local headMatWant = headToBodyMatrix * bodymat
	SightMat = headMatWant:Clone()
	local headMatCurrent = _FFILocalFuncs[78](MotionHead)

	_CScript.S060516042476841237119268023498570398(MotionHead, headMatWant)
	HeadBodyConstraint.apply(headMatWant.T, ConstraintHead)
	_CScript.S060516042476841237119268023498570398(MotionHead, headMatCurrent)

	if SndObjectForcedPosition then
		_CScript.S09070326096332005113306202349857039842514(this.SndID, SndObjectForcedPosition, headMatWant.K)
	else
		_CScript.S09070326096332005113306202349857039842514(this.SndID, headMatWant.T, headMatWant.K)
	end

	_EngineFuncs[212](MotionHead, not IsBound())

	return headMatWant
end

function RemoveBodyCol(off)
	_EngineFuncs[210](MotionTorso, not off)
	_EngineFuncs[210](MotionHead, not off)

	if this.Master then
		_EngineFuncs[210](Hands[2].col, not off)
		_EngineFuncs[210](Hands[1].col, not off)
	end
end

function initTorsoSlave()
	MotionTorso = _EngineFuncs[201](Vector4(), TorsoHalfLength, 30 * Body_GetScale() * 2.5)

	_CScript.S0606162006387041409085600234985703(MotionTorso, "3C.Torso.Slave")
	_CScript.S06100168556463127162657602349857039842514(MotionTorso, 1)
	_FFILocalFuncs[75](MotionTorso, 4096)
	_EngineFuncs[225](MotionTorso, 0)
	_EngineFuncs[195](MotionTorso, 100000)
	OnLuaEnd(function ()
		_CScript.S0519022455702650213672750234985703984(MotionTorso)
	end)
end

function updateTorsoSlave(headmat, bodymat)
	local torsomat = bodymat:Clone()
	torsomat.T = headmat.T - torsomat * Vector4(0, TorsoHalfLength + 20 * Body_GetScale() * 2, -10)

	_CScript.S060516042476841237119268023498570398(MotionTorso, torsomat)
	_CScript.S06021366987231127570825502349857039842514632(MotionTorso, Vector4())
	_CScript.S058202966575216521117465023498570398425146325(MotionTorso, Vector4())
end

function initHeadSlave()
	MotionHead = _EngineFuncs[203](Vector4(), 20 * Body_GetScale())

	_CScript.S0606162006387041409085600234985703(MotionHead, "3C.Head.Slave")
	_CScript.S06100168556463127162657602349857039842514(MotionHead, 0)
	_FFILocalFuncs[75](MotionHead, 4096)
	_EngineFuncs[212](MotionHead, false)
	_EngineFuncs[225](MotionHead, 0)
	OnLuaEnd(function ()
		_CScript.S0519022455702650213672750234985703984(MotionHead)
	end)
end

function updateHeadSlave(headmat)
	_CScript.S060516042476841237119268023498570398(MotionHead, headmat)
	_CScript.S06021366987231127570825502349857039842514632(MotionHead, Vector4())
	_CScript.S058202966575216521117465023498570398425146325(MotionHead, Vector4())
end

function InitECG()
	ECGMult = 1
end

function updateECGValue()
	if IsMasterPlayer() then
		local dtfactor = MOTION_FixedDT and 1 or _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local life = OxygenCall("GetRatio") or 0
		ECGMult = _CScript.S026414473385570074520150023498(ECGMult, 1, 0.01^dtfactor)

		_EngineFuncs[353](WORLD_AI, 16, ECGMult * life^0.5)
	end
end

function notifyPlayerDamage(damage)
	ECGMult = 0.2
end

function notifyPlayerDead()
	if IsMasterPlayer() then
		ECGMult = 0.5

		_EngineFuncs[353](WORLD_AI, 16, 0)
	end

	_CScript.S06021366987231127570825502349857039842514632(MotionBody, Vector4())

	for obj, _ in pairs(GetObjectsOwnedByPlayer()) do
		_CScript.S06021366987231127570825502349857039842514632(obj, Vector4())
	end

	if IsPadMode then
		local handL = Hands[1]
		local handR = Hands[2]
		handR.grabHandleDone = false
		handL.grabHandleDone = false
	end

	stopAllBodysounds()
end

function InitBooster()
	local gameParam = _EngineFuncs[352](GAME_MANAGER, 0)
	BOOSTER_MAXTIME = gameParam.HasInfiniteBoost and 3600000 or PlayerBoostTime
	BOOSTER_COOLDOWN = PlayerBoostCooldown
	BoostGaugeSize = 0
	BoostGaugeAmp = 9
	BoostOffAmp = 1.4
	TimeToLimitThrust = 0
	BoostTimeLeft = 0
	BoostCoolDown = 700
	BOOSTlpos = nil
end

function ReloadBooster(donotplaySnd)
	if not donotplaySnd and not this.IsBot and IsMasterPlayer() then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Boost_Available")
	end

	BoostGaugeSize = 0
	BoostGaugeAmp = 9
	BoostTimeLeft = BOOSTER_MAXTIME
end

function stopBooster(stop, slowThrustRatio)
	if stop then
		BoostTimeLeft = 0
		BoostCoolDown = 10000
		SlowThrust = slowThrustRatio
	else
		BoostTimeLeft = BOOSTER_MAXTIME
		BoostCoolDown = BOOSTER_COOLDOWN
		SlowThrust = nil
	end
end

function GetBoostRatio()
	return BoostTimeLeft / BOOSTER_MAXTIME
end

function GetBoostCoolDownRatio()
	return BoostCoolDown / BOOSTER_COOLDOWN
end

function updateBoost(askBooster)
	local isJustAskBooster = askBooster and not WasBoosterAsked
	WasBoosterAsked = askBooster
	BoostInUse = askBooster

	if BoostTimeLeft > 0 and askBooster then
		BoostTimeLeft = math.max(0, BoostTimeLeft - _CScript.S0920048163272665575829650234985703984())

		if BoostTimeLeft == 0 then
			player.askBoosterUnavailable = true
			BoostCoolDown = BOOSTER_COOLDOWN
			BoostOffAmp = 1.4
		end
	elseif BoostTimeLeft > 0 then
		BoostTimeLeft = math.min(BoostTimeLeft + BOOSTER_MAXTIME / BoosterRefillTime * _CScript.S0920048163272665575829650234985703984(), BOOSTER_MAXTIME)
	else
		if askBooster and not WasBooster and not this.IsBot then
			if IsMasterPlayer() then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Jetpack_Boost_Unavailable")
			end

			BoostOffAmp = 1.4
		end

		local lastBoostCoolDown = BoostCoolDown
		BoostCoolDown = math.max(0, BoostCoolDown - _CScript.S0920048163272665575829650234985703984())

		if lastBoostCoolDown > 900 and BoostCoolDown <= 900 and not this.IsBot and IsMasterPlayer() then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Boost_Available_Loading")
		end

		if BoostCoolDown == 0 then
			BoostTimeLeft = BOOSTER_MAXTIME
			BoostGaugeSize = 0
			BoostGaugeAmp = 9
		end
	end

	WasBooster = askBooster
	player.boosterLeftPercent = BoostTimeLeft / BOOSTER_MAXTIME * 100

	return BoostTimeLeft > 0 and askBooster
end

function UpdateMasterHUD()
	if not IsBound() then
		local dtfactor = MOTION_FixedDT and 1 or _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local smoothBoing = 0.95^dtfactor
		local smoothScale = 0.85^dtfactor
		local revol = 2 * math.pi * _CScript.S09231836102136961342571202349857039() * 0.001
		BoostTxtSize = _CScript.S026414473385570074520150023498(BoostInUse and 1.4 or 0, BoostTxtSize or 0, smoothScale)
		BoostScale = _CScript.S026414473385570074520150023498(BoostInUse and 2.5 or BoostTimeLeft == BOOSTER_MAXTIME and 0.5 or 1.25, BoostScale or 0.5, smoothScale)
		local isBoostDepleted = BoostTimeLeft == 0

		if isBoostDepleted then
			local textcolor = Vector4(1, 0.005, 0.005, 1) * (0.7 + 0.3 * math.sin(2 * revol))
			textcolor.w = 1
			BoostOffAmp = BoostOffAmp * smoothBoing
			local txtscale = 1.4 + BoostOffAmp * math.sin(5 * revol)
			local percent = 1 - BoostCoolDown / BOOSTER_COOLDOWN

			_EngineFuncs[384](MANHUD, "SetBoosterGauge", {
				BkgAlpha = 0.3,
				Color = Vector4(1, 0.005, 0.005, 1) - Vector4(0, 0, 0, 0.7),
				Ratio = percent,
				Text = LOC("THREEC_HUD_BOOST_OFFLINE"),
				TextScale = txtscale,
				TextColor = textcolor
			})
		else
			local percent = BoostTimeLeft / BOOSTER_MAXTIME
			local color = _FFILocalFuncs[163](Vector4(1, 0.005, 0.005, 1), Vector4(1, 0.5, 0, 1), percent^3)
			color = color * (WasBooster and 0.8 + 0.2 * math.sin(2 * revol) or 1)
			color.w = 1
			local textColor = color * 3
			textColor.w = 1
			BoostGaugeAmp = BoostGaugeAmp * smoothBoing
			local boing = BoostGaugeAmp + 0.5 * BoostGaugeAmp * math.sin(5 * revol)
			local scale = BoostScale * (1 + boing)

			_EngineFuncs[384](MANHUD, "SetBoosterGauge", {
				BkgAlpha = 0.3,
				Color = color,
				Ratio = percent,
				GaugeScale = scale,
				Text = LOC("THREEC_HUD_BOOST"),
				TextScale = BoostTxtSize,
				TextColor = textColor
			})
		end
	end
end

dofile(".\\LUA\\AI\\LIB_TRAIL.LUA")

Thrusters = {
	WasBooster = false,
	WasThrust = false,
	Thrust = Vector4()
}

function preloadJetpack()
	if IsMasterPlayer() then
		return
	end

	PreloadTrail()
end

function startJetpack()
	if IsMasterPlayer() then
		return
	end

	StartTrail(Thrusters.RightTrailID)
	StartTrail(Thrusters.LeftTrailID)
end

function stopJetpack()
	if IsMasterPlayer() then
		return
	end

	StopTrail(Thrusters.RightTrailID)
	StopTrail(Thrusters.LeftTrailID)
end

function endJetpack()
	if IsMasterPlayer() then
		return
	end

	DestroyTrail(Thrusters.RightTrailID)
	DestroyTrail(Thrusters.LeftTrailID)
end

function initJetpack()
	Thrusters.Snd = _CScript.S089407029592557573503077023498570398(this.NetName .. ".Thrusters.Snd")

	if not IsMasterPlayer() then
		_EngineFuncs[356](MANOCCLUSOUND, "OcclusionRegister", this.LUAMediaIndex, Thrusters.Snd)
	end

	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(Thrusters.Snd)
		_CScript.S089514360032763546075073023498570398(Thrusters.Snd)
		endJetpack()
	end)
	initThrusterSound()

	if IsMasterPlayer() then
		return
	end

	local objectIndexR = _EngineFuncs[272](this.SceneMediaIndex, "Thruster_Down_R")
	local objectIndexL = _EngineFuncs[272](this.SceneMediaIndex, "Thruster_Down_L")
	local params = {
		FadeInLength = 25,
		Stride = 20,
		Lifetime = 2000,
		UseNearFade = true,
		Tesselation = 3,
		EmitterScene = this.SceneMediaIndex,
		EmitterObject = objectIndexR,
		Color = TeamMedia.TrailStartColor
	}

	if _CScript.S0009175619530171014578050234985703984251() == 1 then
		params.Stride = 100
	end

	Thrusters.RightTrailID = CreateTrail(params)
	params.EmitterObject = objectIndexL
	Thrusters.LeftTrailID = CreateTrail(params)
end

function updateJetpackColor()
	if IsMasterPlayer() then
		return
	end

	SetTrailColor(Thrusters.RightTrailID, TeamMedia.TrailStartColor)
	SetTrailColor(Thrusters.LeftTrailID, TeamMedia.TrailStartColor)
end

function getCalibratedInput(val, neutral, max)
	neutral = neutral or 0.102
	max = max or 1
	local recalibre = math.min(math.max(0, (math.abs(val) - neutral) / (max - neutral)), 1)

	return recalibre * (val >= 0 and 1 or -1)
end

function getCalibratedInput2D(dir, neutral, max)
	neutral = neutral or 0.102
	max = max or 1
	dir.x = getCalibratedInput(dir.x, neutral, max)
	dir.y = getCalibratedInput(dir.y, neutral, max)

	return dir
end

function flattenSightMatHorizontally(mat)
	local mat = mat:Clone()
	mat.I.z = 0
	mat.K.z = 0
	mat.J.x = 0
	mat.J.y = 0
	mat.I = mat.I:Normalize()
	mat.J = mat.J:Normalize()
	mat.K = mat.K:Normalize()

	return mat
end

IsHeadLocomotion = false

function SetHeadLocomotion(enable)
	IsHeadLocomotion = enable
end

function initHeadLocomotion()
	IsHeadLocomotion = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "HeadLocomotion")
end

function BindOnVehicle(lua, bodymat)
	player.vehicle = lua

	teleportPlayer(bodymat)
end

function updateBindOnVehicle()
	if player.vehicle then
		local mat, lmat, rmat = _EngineFuncs[357](player.vehicle, "GetVehicleMat")

		if lmat then
			setHandForcedPosition(1, lmat, 0.8)
		end

		if rmat then
			setHandForcedPosition(2, rmat, 0.8)
		end

		MO_SetVelocity(MotionBody, mat, true)
		_CScript.S0600028349704561422736850234985703984251463(MotionBody, 0)
		_EngineFuncs[212](MotionTorso, false)
	else
		_EngineFuncs[212](MotionTorso, true)
	end
end

function initJetpackThrust()
	FirstBoostClick = nil
	player.wasThrust = false
end

function jetpackThrust()
	local thrust = nil
	player.wasThrust = player.isThrust
	player.isThrust = false
	player.isBooster = false
	player.askBoosterUnavailable = false
	player.isDrifting = false
	SightMat = MyVR_GetViewMatrix() * _FFILocalFuncs[78](MotionBody)

	if not IsBound() then
		local isClickCtrl = false
		local isTouchCtrl = INPUT_IsTrackPad(1)
		local left_NavControl = _EngineFuncs[352](LUA_ManSave, InvertStick_Cache)
		local lside = left_NavControl and 2 or 1
		local rside = left_NavControl and 1 or 2
		local thrustL = Hands[lside].wasTracked and INPUT_StickGet(lside) or Vector2()
		local thrustR = Hands[rside].wasTracked and INPUT_StickGet(rside) or Vector2()

		if IsCursorMode then
			thrustR = Vector2()

			if _CScript.S03361168572239815025719602349857039842(15) then
				thrustR.y = 1
			elseif _CScript.S03361168572239815025719602349857039842(13) then
				thrustR.y = -1
			end
		end

		if NavigateWIthPad then
			local ileft = left_NavControl and 1 or 0
			local iright = left_NavControl and 0 or 1
			local thrustLP = _CScript.S03420257366697747288966602349857(ileft)
			local thrustRP = _CScript.S03420257366697747288966602349857(iright)
			thrustL = thrustLP:Norm() < thrustL:Norm() and thrustL or thrustLP
			thrustR = thrustRP:Norm() < thrustR:Norm() and thrustR or thrustRP
		end

		local doNeutralZone = true

		if NavigateWithrudder then
			local axes = _EngineFuncs[26]()

			if axes then
				local thrustLRud = Vector2(axes.LeftRight, axes.ForwardBackward)
				thrustL = thrustLRud:Norm() < thrustL:Norm() and thrustL or thrustLRud
				doNeutralZone = false
			end
		end

		if isClickCtrl then
			local isThrustL = INPUT_IsButtonPressed(lside, 4)
			local isThrustR = INPUT_IsButtonPressed(rside, 4)
			thrustR = isThrustR and thrustR or Vector2()
			thrustL = isThrustL and thrustL or Vector2()
		end

		local keepboosting = Thrusters.WasBooster and thrustL:Norm() > (isTouchCtrl and 0.5 or 0.9) and not IsCursorMode

		if player.boostOnly then
			thrustL = Vector2()
			thrustR.y = 0
		end

		thrustR.x = 0
		thrustLRaw = thrustL:Clone()
		local neutral = isTouchCtrl and 0.5
		local max = isTouchCtrl and 0.9

		if doNeutralZone then
			thrustL = getCalibratedInput2D(thrustL, neutral, max) or thrustL
		end

		thrustR.y = getCalibratedInput(thrustR.y, neutral, max)
		local isBackward = thrustL.y < -0.3
		local isStrafing = thrustL.y < 0.5 and math.abs(thrustL.x) > 0.5
		local isBooster = nil

		if isClickCtrl then
			if INPUT_IsButtonJustPressed(lside, 4) then
				local t = _CScript.S09231836102136961342571202349857039()
				isBooster = FirstBoostClick and t - FirstBoostClick < 300

				_EngineFuncs[349]("2nd Boostclick", isBooster, FirstBoostClick and t - FirstBoostClick)

				FirstBoostClick = not isBooster and t
			elseif not INPUT_IsButtonTouched(lside, 4) then
				_EngineFuncs[349]("reset Boostclick")

				FirstBoostClick = nil
			end

			if INPUT_IsButtonJustPressed(lside, 4) and thrustLRaw:Norm() < 0.8 then
				isBooster = true
				FirstBoostClick = nil
			end

			keepboosting = Thrusters.WasBooster and INPUT_IsButtonPressed(lside, 4)
		else
			isBooster = false

			if not this.IsBot then
				isBooster = isBooster or INPUT_IsButtonPressed(lside, 4)
				isBooster = isBooster or INPUT_IsButtonPressed(lside, 2)
				isBooster = isBooster or INPUT_IsButtonPressed(lside, 1)
				isBooster = isBooster or INPUT_IsButtonPressed(rside, 2)
				isBooster = isBooster or INPUT_IsButtonPressed(rside, 1)
			end

			if NavigateWithrudder then
				local axes = _EngineFuncs[26]()
				isBooster = isBooster or axes and axes.ForwardBackward > 0.6
			end

			if NavigateWIthPad then
				isBooster = isBooster or _CScript.S03361168572239815025719602349857039842(6)

				if isBooster then
					Hands[lside].wasTracked = true
				end

				isBooster = isBooster or _CScript.S03361168572239815025719602349857039842(12)
			end
		end

		isBooster = isBooster and not isBackward and not isStrafing
		isBooster = isBooster or keepboosting

		if not NavigateWIthPad then
			isBooster = isBooster and Hands[lside].wasTracked
		end

		isBooster = isBooster and not player.pointingAtWatch

		if isBooster then
			thrustL = thrustL:Norm() < 0.5 and Vector2(0, 1) or thrustL:Normalize()
		end

		isBooster = updateBoost(isBooster)

		if isBooster then
			thrustL = thrustL:Norm() < 0.5 and Vector2(0, 1) or thrustL:Normalize()
		end

		thrustL.y = -thrustL.y * (thrustL.y < 0 and 1 or 1)

		if not IsHeadLocomotion then
			local lefthanded = _EngineFuncs[352](LUA_ManSave, InvertStick_Cache)
			local side = lefthanded and 2 or 1
			local sign = lefthanded and -1 or 1
			local bodymat = _FFILocalFuncs[78](MotionBody)
			SightMat = Hands[side].wantedLNoForce * bodymat

			_FFILocalFuncs[153](SightMat, "J", sign * math.pi / 2)
		end

		local sightMatH = flattenSightMatHorizontally(SightMat)

		if IsGravity then
			local onFloor = _FFILocalFuncs[73](MotionTorso).z > 0.1 and not player.isAnchored
			local askJump = false

			if askJump then
				if not player.wasJumping and onFloor then
					player.jumpTimer = 100
				else
					player.jumpTimer = player.jumpTimer - _CScript.S0920048163272665575829650234985703984()
				end
			else
				player.jumpTimer = 0
			end

			player.wasJumping = askJump
			thrustR.y = math.max(0, player.jumpTimer > 0 and 1 or 0)
			local isFalling = _FFILocalFuncs[65](MotionBody).z < 0
			thrustL = thrustL * (onFloor and 1 or isFalling and 0.5 or 0.1)
			thrust = sightMatH * Vector4(thrustL.x * 0.5, thrustR.y * 2, thrustL.y)

			if onFloor then
				local v = _FFILocalFuncs[65](MotionBody)

				_CScript.S06021366987231127570825502349857039842514632(MotionBody, Vector4(v.x, v.y))
			end
		else
			thrust = SightMat * Vector4(0, 0, thrustL.y)
			thrust = thrust + sightMatH * Vector4(thrustL.x * 0.5)
			thrust = thrust + Vector4(0, 0, thrustR.y * 0.5, 0)
		end

		local thrustIntensity = isBooster and 5000 or 7000

		if IsCursorMode then
			if isBooster then
				thrustIntensity = 15000
			else
				thrustIntensity = 21000
			end
		end

		local finalThrust = thrust * thrustIntensity

		if IsGravity then
			finalThrust.z = thrust.z * 7000
		end

		local isThrust = finalThrust:Norm() > 0
		local speed = _FFILocalFuncs[65](MotionBody)
		local changeOfDir = 0
		local w = _FFILocalFuncs[63](MotionBody).z

		if math.abs(w) > 0.5 then
			if w > 0 then
				changeOfDir = 7
			else
				changeOfDir = 8
			end
		elseif isThrust then
			local x = math.abs(thrustL.x)
			local y = math.abs(thrustL.y)
			local z = math.abs(thrustR.y)
			local changeTable = {
				[x] = thrustL.x > 0 and 6 or 5,
				[y] = thrustL.y > 0 and 2 or 1,
				[z] = thrustR.y > 0 and 3 or 4
			}
			changeOfDir = changeTable[math.max(x, y, z)]
		end

		if changeOfDir ~= (LastChangeOfDir or 0) then
			On_change_of_dir(changeOfDir)
		end

		LastChangeOfDir = changeOfDir

		if isThrust then
			local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
			local dtfactor = dt * 90 / 1000
			local dtsec = dt * 0.001
			speed = speed + finalThrust * dtsec
			local maxBodySpeed = isBooster and MaxBodySpeedBooster or 600

			if IsGravity then
				maxBodySpeed = maxBodySpeed * (isBooster and 0.45 or 0.5)
			end

			maxBodySpeed = maxBodySpeed * (ForceMaxBodySpeedRatio or 1) * PlayerSpeedRatio
			LastMaxBodySpeed = LastMaxBodySpeed or maxBodySpeed
			local brakeFromBoost = maxBodySpeed < LastMaxBodySpeed

			if brakeFromBoost then
				local s = (ForceBrakeFromBoost or 0.99)^dtfactor
				maxBodySpeed = _CScript.S026414473385570074520150023498(LastMaxBodySpeed, maxBodySpeed, 1 - s)
			end

			LastMaxBodySpeed = maxBodySpeed
			maxBodySpeed = maxBodySpeed * (SlowThrust and SlowThrust or 1)

			if IsGravity then
				local s = Vector4(speed.x, speed.y)
				s = s:Normalize(true) * math.min(s:Norm(), maxBodySpeed)
				speed.z = speed.z > 0 and math.min(speed.z, 600) or speed.z
				speed = Vector4(s.x, s.y, speed.z)
			else
				speed = speed:Normalize(true) * math.min(speed:Norm(), maxBodySpeed)
			end

			if not isBooster and not brakeFromBoost then
				speed = _FFILocalFuncs[159](sightMatH) * speed

				if not IsGravity then
					speed.y = speed.y > 0 and math.min(speed.y, 600) or math.max(speed.y, -600)
				end

				speed.x = speed.x > 0 and math.min(speed.x, 600) or math.max(speed.x, -600)
				speed = sightMatH * speed
			end

			if IsGravity then
				local d = _FFILocalFuncs[62](MotionBody)
				d.x = (1 - d.x)^dtsec
				d.x = d.x > 0 and d.x or 1
				d.y = (1 - d.y)^dtsec
				d.y = d.y > 0 and d.y or 1
				d.z = (1 - d.z)^dtsec
				d.z = d.z > 0 and d.z or 1
				speed = Vector4(speed.x / d.x, speed.y / d.y, speed.z / d.z)
			else
				local damp = (1 - BODYdamp)^dtsec
				damp = damp > 0 and damp or 1
				speed = speed / damp
			end
		end

		ForceMaxBodySpeed = nil
		ForceBrakeFromBoost = nil

		_CScript.S06021366987231127570825502349857039842514632(MotionBody, speed)

		player.isThrust = isThrust
		player.isBooster = isBooster
		player.isStrafing = isStrafing
		player.isBackward = isBackward
	else
		FirstBoostClick = nil
	end

	_EngineFuncs[353](this.World, 7, player.isBooster and (INPUT_IsButtonPressed(1, 4) and 2 or 1) or 0)

	Thrusters.Thrust = thrust or Vector4(0)
end

function SetForceMaxBodySpeedRatio(ratio, brake)
	ForceMaxBodySpeedRatio = ratio
	ForceBrakeFromBoost = brake
end

function JetpackFeedback()
	if Thrusters.WasThrust ~= player.isThrust then
		if player.isThrust then
			startTruster()
		else
			stopTruster()
		end
	end

	if player.isThrust then
		UpdateThrusterFeedbacks()
	end

	local thrust = Thrusters.Thrust or Vector4(0)
	local rtpc = math.min(thrust:Norm() * 100, 100)

	_EngineFuncs[353](this.World, 6, rtpc)
	_CScript.S090802837791674067141196023498570398(Thrusters.Snd, "RTPC_Jetpack", rtpc)
	_CScript.S090802837791674067141196023498570398(Thrusters.Snd, "RTPC_JetpackDrift", rtpc)

	if player.boosterLeftPercent then
		_CScript.S090802837791674067141196023498570398(Thrusters.Snd, "RTPC_JetpackBoost_Limit", player.boosterLeftPercent)
	end

	Thrusters.WasBooster = player.isBooster
	Thrusters.WasThrust = player.isThrust
	Thrusters.WasDrifting = player.isDrifting
end

function initThrusterSound()
	if IsMasterPlayer() then
		Play_Jetpack = "Play_Jetpack"
		Play_Jetpack_Boost = "Play_Jetpack_Boost_Start"
		Stop_Jetpack = "Stop_Jetpack"
		Stop_Jetpack_Boost = "Play_Jetpack_Boost_Stop"
		Play_Jetpack_Drift = "Play_Sfx_Jetpack_Boost_Drift"
		Stop_Jetpack_Drift = "Stop_Sfx_Jetpack_Boost_Drift"
	else
		local isAnAlly = not _CScript.S06701413753424859944311602349857039() and _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", this.PlayerID, PID_GetRealLocalPlayerID())

		if isAnAlly then
			Play_Jetpack = "Play_Sfx_3DAllies_Jetpack_Lp"
			Play_Jetpack_Boost = "Play_Sfx_3DAllies_Jetpack_Boost_Lp"
			Stop_Jetpack = "Stop_Sfx_3DAllies_Jetpack_Lp"
			Stop_Jetpack_Boost = "Stop_Sfx_3DAllies_Jetpack_Boost_Lp"
		else
			Play_Jetpack = "Play_Sfx_3DEnemy_Jetpack_Lp"
			Play_Jetpack_Boost = "Play_Sfx_3DEnemy_Jetpack_Boost_Lp"
			Stop_Jetpack = "Stop_Sfx_3DEnemy_Jetpack_Lp"
			Stop_Jetpack_Boost = "Stop_Sfx_3DEnemy_Jetpack_Boost_Lp"
		end
	end

	Thrusters.lastBoostStart = _CScript.S09231836102136961342571202349857039() - 3000

	_EngineFuncs[377](252, "OnCasterChangedFollowedPeer")
end

local function playThrusterSound(snd)
	if snd then
		_CScript.S089911207579056319704596023498570(Thrusters.Snd, snd)
	end
end

function OnCasterChangedFollowedPeer(playerID)
	if Thrusters.WasBooster then
		playThrusterSound(Stop_Jetpack_Boost)
	end

	if Thrusters.WasThrust then
		playThrusterSound(Stop_Jetpack)
	end

	local isAnAlly = _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", this.PlayerID, playerID)

	if isAnAlly then
		Play_Jetpack = "Play_Sfx_3DAllies_Jetpack_Lp"
		Play_Jetpack_Boost = "Play_Sfx_3DAllies_Jetpack_Boost_Lp"
		Stop_Jetpack = "Stop_Sfx_3DAllies_Jetpack_Lp"
		Stop_Jetpack_Boost = "Stop_Sfx_3DAllies_Jetpack_Boost_Lp"
	else
		Play_Jetpack = "Play_Sfx_3DEnemy_Jetpack_Lp"
		Play_Jetpack_Boost = "Play_Sfx_3DEnemy_Jetpack_Boost_Lp"
		Stop_Jetpack = "Stop_Sfx_3DEnemy_Jetpack_Lp"
		Stop_Jetpack_Boost = "Stop_Sfx_3DEnemy_Jetpack_Boost_Lp"
	end

	if Thrusters.WasBooster then
		playThrusterSound(Play_Jetpack_Boost)
	end

	if Thrusters.WasThrust then
		playThrusterSound(Play_Jetpack)
	end
end

function startTruster()
	playThrusterSound(Play_Jetpack)
end

function UpdateThrusterFeedbacks()
	local direction = Thrusters.Thrust:Normalize(true)
	direction.w = 100000
	local matR = _EngineFuncs[285](this.SceneMediaIndex, _EngineFuncs[272](this.SceneMediaIndex, "Thruster_Down_R"))
	local matL = _EngineFuncs[285](this.SceneMediaIndex, _EngineFuncs[272](this.SceneMediaIndex, "Thruster_Down_L"))
	local v = _FFILocalFuncs[65](MotionBody)
	local currentSpeed = v:Norm()
	local v = _FFILocalFuncs[65](MotionBody)
	local currentSpeed = v:Norm()

	_CScript.S09070326096332005113306202349857039842514(Thrusters.Snd, (matR.T + matL.T) * 0.5, direction)

	if Thrusters.WasBooster ~= player.isBooster then
		if player.isBooster then
			playThrusterSound(Stop_Jetpack)
			playThrusterSound(Play_Jetpack_Boost)
		else
			playThrusterSound(Stop_Jetpack_Boost)
			playThrusterSound(Play_Jetpack)
		end
	end

	if not this.IsBot and player.askBoosterUnavailable then
		playThrusterSound("Play_Sfx_Jetpack_Boost_Overload")
	end

	if Thrusters.WasDrifting ~= player.isDrifting then
		if player.isDrifting then
			playThrusterSound(Play_Jetpack_Drift)
		else
			playThrusterSound(Stop_Jetpack_Drift)
		end
	end

	if player.isBooster then
		TriggerEnemyDetection()
	end
end

function stopTruster()
	playThrusterSound(Stop_Jetpack)

	if Thrusters.WasBooster then
		playThrusterSound(Stop_Jetpack_Boost)
	end

	if Thrusters.WasDrifting then
		playThrusterSound(Stop_Jetpack_Drift)
	end
end

local Box_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 LDir = normalize(Param1.xyz); \t\tfloat3 HDir = normalize(Param2.xyz); \t\tfloat3 WDir = cross(HDir, LDir); \t\tfloat L = Param2.x * 0.5; \t\tfloat H = Param2.y * 0.5; \t\tfloat W = Param2.z * 0.5;  \t\tp.Position = Position.xyz + LDir * NormalizedRandValues2.x * length(Param1.xyz) + HDir * NormalizedRandValues2.y * length(Param2.xyz) + WDir * NormalizedRandValues2.z * length(Param3.xyz); \t\tp.Velocity = (Speed + SpeedVariance * p.RandomSeed) * NormalizedRandValues1;  \t\treturn true; \t} "

function BoxInitFunction(EmissionDesc)
	EmissionDesc.Length = EmissionDesc.Length or Vector4(100, 0, 0, 0)
	EmissionDesc.Height = EmissionDesc.Height or Vector4(0, 100, 0, 0)
	EmissionDesc.Width = EmissionDesc.Width or Vector4(0, 0, 100, 0)
	EmissionDesc.ShaderFunction = Box_EmissionShaderFunction
end

function BoxUpdateFunction(EmissionDesc)
	EmissionDesc.Param1 = EmissionDesc.Length
	EmissionDesc.Param2 = EmissionDesc.Height
	EmissionDesc.Param3 = EmissionDesc.Width
end

local BoxSurface_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 LDir = Param1.xyz; \t\tfloat3 HDir = Param2.xyz; \t\tfloat3 WDir = Param3.xyz;  \t\tfloat p1 = Param1.w; \t\tfloat p2 = Param2.w; \t\tfloat P = abs(NormalizedRandValues1.x);  \t\tfloat faceIsLW = step(p1, P); \t\tfloat faceIsHW = step(p2, P);  \t\tfloat3 dir1 = 0; \t\tfloat3 dir2 = 0; \t\tfloat3 dir3 = 0; \t\tif (faceIsHW) \t\t{ \t\t\tdir1 = HDir; \t\t\tdir2 = WDir; \t\t\tdir3 = LDir; \t\t} \t\telse if (faceIsLW) \t\t{ \t\t\tdir1 = LDir; \t\t\tdir2 = WDir; \t\t\tdir3 = HDir; \t\t} \t\telse \t\t{ \t\t\tdir1 = LDir; \t\t\tdir2 = HDir; \t\t\tdir3 = WDir; \t\t}  \t\tfloat3 boxPos = NormalizedRandValues1.y * dir1 + NormalizedRandValues1.z * dir2 + (2 * step(0, NormalizedRandValues1.x) - 1) * dir3;  \t\tp.Position = Position.xyz + boxPos; \t\tp.Velocity = (Speed + SpeedVariance * p.RandomSeed) * NormalizedRandValues2;  \t\treturn true; \t} "

function BoxSurfaceInitFunction(EmissionDesc)
	EmissionDesc.Length = EmissionDesc.Length or Vector4(100, 0, 0, 0)
	EmissionDesc.Height = EmissionDesc.Height or Vector4(0, 100, 0, 0)
	EmissionDesc.Width = EmissionDesc.Width or Vector4(0, 0, 100, 0)
	EmissionDesc.ShaderFunction = BoxSurface_EmissionShaderFunction
end

function BoxSurfaceUpdateFunction(EmissionDesc)
	EmissionDesc.Param1 = EmissionDesc.Length
	EmissionDesc.Param2 = EmissionDesc.Height
	EmissionDesc.Param3 = EmissionDesc.Width
	local LengthN = EmissionDesc.Length:Norm()
	local HeightN = EmissionDesc.Height:Norm()
	local WidthN = EmissionDesc.Width:Norm()
	local area1 = LengthN * HeightN
	local area2 = LengthN * WidthN
	local area3 = HeightN * WidthN
	local sum = area1 + area2 + area3
	area1 = area1 / sum
	area2 = area2 / sum
	area3 = area3 / sum
	EmissionDesc.Param1.w = area1
	EmissionDesc.Param2.w = area1 + area2
end

local Omni_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 position = Position.xyz; \t\tfloat velocity = Speed; \t\tfloat velocityVariance = SpeedVariance; \t\tfloat initRadius = Param2.z; \t\tfloat initRadiusVariance = Param2.w; \t\tfloat velocityVarianceAnyDir = Param2.y; \t\tinitRadius = initRadius + NormalizedRandValues2.y * initRadiusVariance;  \t\tfloat3 velocityDir = normalize(NormalizedRandValues1); \t\tfloat deltaVelocity = velocityVariance * NormalizedRandValues2.x; \t\tfloat velocityNorm = velocity + deltaVelocity;  \t\tp.Position = position + initRadius * velocityDir; \t\tp.Velocity = velocityNorm * velocityDir + NormalizedRandValues2 * velocityVarianceAnyDir;  \t\tfloat3 radialVector = velocityDir; \t\tfloat3 normalizedRandom = normalize(NormalizedRandValues2); \t\tfloat3 dir1 = cross(radialVector, normalizedRandom); \t\tfloat speedRadial = Param2.x; \t\tfloat3 radialSpeed = speedRadial * normalize(dir1); \t    p.Velocity += radialSpeed;  \t    p.Velocity += Param1.xyz;  \t\treturn true; \t} "

function OmniInitFunction(EmissionDesc)
	EmissionDesc.InitRadius = EmissionDesc.InitRadius or 0
	EmissionDesc.InitRadiusVariance = EmissionDesc.InitRadiusVariance or 0
	EmissionDesc.SpeedVarianceAnyDir = EmissionDesc.SpeedVarianceAnyDir or 0
	EmissionDesc.SpeedRadial = EmissionDesc.SpeedRadial or 0
	EmissionDesc.SpeedOffset = EmissionDesc.SpeedOffset or Vector4()
	EmissionDesc.ShaderFunction = Omni_EmissionShaderFunction
end

function OmniUpdateFunction(EmissionDesc)
	EmissionDesc.Param1 = EmissionDesc.SpeedOffset
	EmissionDesc.Param2 = Vector4(EmissionDesc.SpeedRadial, EmissionDesc.SpeedVarianceAnyDir, EmissionDesc.InitRadius, EmissionDesc.InitRadiusVariance)
end

local Triangle_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 pos = Position.xyz; \t\tfloat3 dir = Direction.xyz; \t\tfloat3 dir2 = Direction2.xyz; \t\tfloat3 dir3 = Param2.xyz; \t\tfloat vel = Speed; \t\tfloat velVar = SpeedVariance; \t\tfloat edge1 = Param1.x; \t\tfloat edge2 = Param1.y;   \t\tfloat a1 = pow(abs(NormalizedRandValues1.x), 0.9); \t\tfloat a2 = (1 - a1) * abs(NormalizedRandValues1.y); \t\ta2 = pow(a2, max(0.6, a1)); \t\tfloat3 P = pos + edge1 * a1 * dir2 + edge2 * a2 * dir3;  \t\tfloat3 v = (vel + velVar) * dir;  \t\tp.Position = P; \t\tp.Velocity = v;  \t\treturn true; \t} "

function TriangleInitFunction(EmissionDesc)
	EmissionDesc.Edge1 = EmissionDesc.Edge1 or 100
	EmissionDesc.Edge2 = EmissionDesc.Edge2 or 100
	EmissionDesc.Angle = EmissionDesc.Angle or 60
	EmissionDesc.ShaderFunction = Triangle_EmissionShaderFunction
end

function TriangleUpdateFunction(EmissionDesc)
	local axisAngle = EmissionDesc.Direction * math.rad(EmissionDesc.Angle)
	local mat = _FFILocalFuncs[125](axisAngle)
	local dir3 = mat * EmissionDesc.Direction2
	EmissionDesc.Param1 = Vector4(EmissionDesc.Edge1, EmissionDesc.Edge2, EmissionDesc.Angle, 0)
	EmissionDesc.Param2 = dir3
end

local Cylinder_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 position = Position.xyz; \t\tfloat3 direction = Direction.xyz; \t\tfloat velocity = Speed; \t\tfloat velocityVariance = SpeedVariance; \t\tfloat deltaVelocity = velocityVariance * NormalizedRandValues2.x; \t\tfloat velocityNorm = abs(velocity + deltaVelocity);  \t\tfloat exponent = Param2.w; \t\tfloat maxRadius = Param2.z; \t\tfloat radius = maxRadius;/*abs(maxRadius * pow(abs(NormalizedRandValues2.y), exponent));*/  \t\tfloat exponentHeight = Param2.x; \t\tfloat maxHeight = Param2.y; \t\tfloat height = sign(NormalizedRandValues1.y) * abs(maxHeight * pow(abs(NormalizedRandValues1.y), 1 - exponentHeight));  \t\t/* construct orthonormal base using dir */ \t\tfloat3 v = normalize(direction + float3(0.1, 0.1, 0.1)); \t\tfloat3 ortho1 = normalize(cross(direction, v)); \t\tfloat3 ortho2 = normalize(cross(direction, ortho1)); \t\tfloat angle = NormalizedRandValues2.z * 2 * 3.1416; \t\tfloat3 dirCircle = cos(angle) * ortho1 + sin(angle) * ortho2;  \t\tp.Position = position + radius * dirCircle + height * direction;  \t\tfloat internalSpeedNorm = Param3.x; \t\tfloat3 internalDir = normalize(position - p.Position); \t\tfloat3 internalSpeed = internalSpeedNorm * internalDir;  \t\tfloat radialSpeedNorm = Param3.y; \t\tfloat3 radialDir = cross(internalDir, direction); \t\tfloat3 radialSpeed = radialSpeedNorm * radialDir;  \t\tp.Velocity = velocityNorm * direction + internalSpeed + radialSpeed;  \t\treturn true; \t} "

function CylinderInitFunction(EmissionDesc)
	EmissionDesc.Radius = EmissionDesc.Radius or 100
	EmissionDesc.RadiusExponent = EmissionDesc.RadiusExponent or 1
	EmissionDesc.HeightExponent = EmissionDesc.HeightExponent or 1
	EmissionDesc.Height = EmissionDesc.Height or 100
	EmissionDesc.Exponent = EmissionDesc.Exponent or 1
	EmissionDesc.InternalSpeed = EmissionDesc.InternalSpeed or 0
	EmissionDesc.RadialSpeed = EmissionDesc.RadialSpeed or 0
	EmissionDesc.ShaderFunction = Cylinder_EmissionShaderFunction
end

function CylinderUpdateFunction(EmissionDesc)
	EmissionDesc.Param2 = Vector4(EmissionDesc.HeightExponent, EmissionDesc.Height, EmissionDesc.Radius, EmissionDesc.RadiusExponent)
	EmissionDesc.Param3 = Vector4(EmissionDesc.InternalSpeed, EmissionDesc.RadialSpeed, 0, 0)
end

local Circle_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 position = Position.xyz; \t\tfloat3 direction = Direction.xyz; \t\tfloat velocity = Speed; \t\tfloat velocityVariance = SpeedVariance; \t\tfloat deltaVelocity = velocityVariance * NormalizedRandValues2.x; \t\tfloat velocityNorm = abs(velocity + deltaVelocity);  \t\tfloat exponent = Param2.w; \t\tfloat maxRadius = Param2.z; \t\tfloat radius = abs(maxRadius * pow(NormalizedRandValues2.y, exponent)); \t\tradius = abs(maxRadius * pow(abs(NormalizedRandValues2.y), exponent));  \t\t/* construct orthonormal base using dir */ \t\tfloat3 v = normalize(direction + float3(0.1, 0.1, 0.1)); \t\tfloat3 ortho1 = cross(direction, v); \t\tfloat3 ortho2 = cross(direction, ortho1); \t\tfloat angle = NormalizedRandValues2.z * 2 * 3.1416; \t\tfloat3 dirCircle = cos(angle) * ortho1 + sin(angle) * ortho2;  \t\tp.Position = position + radius * dirCircle; \t\tp.Velocity = velocityNorm * direction;  \t\treturn true; \t} "

function CircleInitFunction(EmissionDesc)
	EmissionDesc.Radius = EmissionDesc.Radius or 100
	EmissionDesc.Exponent = EmissionDesc.Exponent or 1
	EmissionDesc.ShaderFunction = Circle_EmissionShaderFunction
end

function CircleUpdateFunction(EmissionDesc)
	EmissionDesc.Param2 = Vector4(0, 0, EmissionDesc.Radius, EmissionDesc.Exponent)
end

local Vector_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 position = Position.xyz; \t\tfloat3 direction = Direction.xyz; \t\tfloat velocity = Speed; \t\tfloat velocityVariance = SpeedVariance; \t\tfloat deltaVelocity = velocityVariance * NormalizedRandValues2.x; \t\tfloat velocityNorm = velocity + deltaVelocity;  \t\tp.Velocity = velocityNorm * direction; \t\tp.Position = position;  \t\treturn true; \t} "

function VectorInitFunction(EmissionDesc)
	EmissionDesc.ShaderFunction = Vector_EmissionShaderFunction
end

function VectorUpdateFunction(EmissionDesc)
	return
end

local Conical_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat3 position = Position.xyz; \t\tfloat velocity = Speed; \t\tfloat velocityVariance = SpeedVariance; \t\tfloat3 direction = Direction.xyz;  \t\tfloat deltaVelocity = velocityVariance * NormalizedRandValues2.x; \t\tfloat velocityNorm = velocity + deltaVelocity;  \t\t/* construct orthonormal base using cone dir as Z */ \t\tfloat3 v = normalize(direction + float3(0.1, 0.1, 0.1)); \t\tfloat3 ortho1 = cross(direction, v); \t\tfloat3 ortho2 = cross(direction, ortho1);  \t\t/* generate random velocity vector */ \t\tfloat apertureSin = Param1.x; \t\tfloat apertureCos = Param1.y; \t\tfloat3 randomBase = NormalizedRandValues2.y * ortho1 + NormalizedRandValues2.z * ortho2; \t\trandomBase = normalize(randomBase) * apertureSin; \t\tfloat exponent = Param2.w; \t\trandomBase = pow(abs(NormalizedRandValues1.x), exponent) * randomBase; \t\trandomBase = randomBase + apertureCos * direction; \t\tfloat3 velocityDir = normalize(randomBase);  \t\tp.Velocity = velocityNorm * velocityDir; \t\tfloat initDistance = Param2.z; \t\tp.Position = position + velocityDir * initDistance;  \t\treturn true; \t} "

function ConicalInitFunction(EmissionDesc)
	EmissionDesc.Aperture = EmissionDesc.Aperture or 40
	EmissionDesc.Exponent = EmissionDesc.Exponent or 1
	EmissionDesc.Distance = EmissionDesc.Distance or 0
	EmissionDesc.ShaderFunction = Conical_EmissionShaderFunction
end

function ConicalUpdateFunction(EmissionDesc)
	local apertureRadians = math.rad(EmissionDesc.Aperture)
	local apertureSin = math.sin(apertureRadians)
	local apertureCos = math.cos(apertureRadians)
	EmissionDesc.Param1 = Vector4(apertureSin, apertureCos, 0, 0)
	EmissionDesc.Param2 = Vector4(0, 0, EmissionDesc.Distance, EmissionDesc.Exponent)
end

local Buffer_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tint bufferSize = Param1.x; \t\tint idx = (ParticleID % bufferSize) * 3; \t\tfloat3 normal = normalize(Buffer_PosNormalSpeed[idx + 1].xyz); \t\tp.Position = Buffer_PosNormalSpeed[idx] + normal * 15; \t\t/*float3 incident = Buffer_PosNormalSpeed[idx + 2].xyz;*/ \t\tfloat3 initSpeed = Buffer_PosNormalSpeed[idx + 2].xyz; \t\tfloat deltaSpeed = SpeedVariance * NormalizedRandValues2.x; \t\tfloat speed = Speed + deltaSpeed; \t\t/*float3 dir = reflect(incident, normal);*/ \t\tp.Velocity = normal * speed + initSpeed; \t\tfloat distPos = length(Position - p.Position); \t\tfloat distFactor = max(0.3, log(distPos * 0.01 * 0.6)); \t\tp.Color *= distFactor; \t\tdistFactor = max(0.6, 0.6 * log(distPos * 0.01 * 0.6)); \t\t/*p.Size *= 1.5;*/  \t\treturn true; \t} "
local Buffer_AdditionalShaderCBuffer_Start = " \tcbuffer Buffer_AdditionalCBuffer : register(b3) { float4 Buffer_PosNormalSpeed[ "

function BufferPreloadFunction(System, EmissionDesc)
	local name = "BufferEmitter_" .. System.GlobalDesc.Name
	local size = EmissionDesc.BufferSize * 16 * 3
	System.Buffers.AdditionalBuffer = _CScript.S04260337395015127791801002349857(string.format("%sAdditionalParams[W:%d H:1 B:0 U:4].VOID", name, size))
	EmissionDesc.BufferSize = EmissionDesc.BufferSize or 1
	local bufSize = EmissionDesc.BufferSize * 3
	EmissionDesc.AdditionalShaderCBuffer = Buffer_AdditionalShaderCBuffer_Start .. bufSize .. "]; };\n"
end

function BufferInitFunction(EmissionDesc)
	EmissionDesc.ShaderFunction = Buffer_EmissionShaderFunction

	if not EmissionDesc.BufferValues then
		EmissionDesc.BufferValues = {}
		local c = EmissionDesc.BufferSize

		for i = 1, c do
			table.insert(EmissionDesc.BufferValues, Vector4(0, 0, 0, 1))
			table.insert(EmissionDesc.BufferValues, Vector4(0, 0, 1, 0))
			table.insert(EmissionDesc.BufferValues, Vector4(0, 0, 0, 0))
		end
	end
end

function BufferUpdateFunction(EmissionDesc, Buffers)
	_FFILocalFuncs[107](Buffers.AdditionalBuffer, EmissionDesc.BufferValues)
	_CScript.S088602365184432216965997023498570398(3, Buffers.AdditionalBuffer)

	EmissionDesc.Param1 = Vector4(EmissionDesc.BufferSize)
end

local Segment_EmissionShaderFunction = " \tbool InitParticle(inout Particle p, int ParticleID, float3 NormalizedRandValues1, float3 NormalizedRandValues2, int2 Range) \t{ \t\tfloat relPos = float(ParticleID - Range.x) / float(Range.y);  \t\tfloat3 position = lerp(Param1.xyz, Param2.xyz, relPos);  \t\tp.Position = position; \t\tp.Velocity = float3(0,0,0);  \t\treturn true; \t} "

function SegmentInitFunction(EmissionDesc)
	EmissionDesc.StartPoint = EmissionDesc.StartPoint or Vector4(0, 0, 0, 1)
	EmissionDesc.EndPoint = EmissionDesc.EndPoint or Vector4(0, 0, 0, 1)
	EmissionDesc.ShaderFunction = Segment_EmissionShaderFunction
end

function SegmentUpdateFunction(EmissionDesc)
	EmissionDesc.Param1 = EmissionDesc.StartPoint
	EmissionDesc.Param2 = EmissionDesc.EndPoint
end

local function IsSingletonSimulationModule(ModuleType)
	if ModuleType == 7 then
		return false
	end

	return true
end

local GlobalColorMult_SimulationShaderFunction = " \tvoid GlobalColorMult(inout SimuGlobalParam globalParam) \t{ \t\tglobalParam.SimuColor *= GlobalColorMultValue; \t} "

function GlobalColorMult_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Value = ModuleDesc.Value or Vector4(1, 1, 1, 1)
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. GlobalColorMult_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "GlobalColorMult(globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 GlobalColorMultValue;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, ModuleDesc.Value)
end

function GlobalColorMult_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Value then
		SimulationParams[StartSlot] = ModuleDesc.Value
	end
end

local SetPositions_SimulationShaderFunction = " \tvoid SetPositions(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 colorRight = lerp(ColorMid, ColorEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 colorLeft = lerp(ColorStart, ColorMid, ParticleTimeRatio * 2); \t\tp.Color = colorRight * right + colorLeft * left; \t} "

function SetPositions_Init(ModuleDesc, SimulationInit, SimulationParams)
	BufferPos = ModuleDesc.BufferPos or {}
	ModuleDesc.End = ModuleDesc.End or Vector4(1, 1, 1, 1)
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5

	if ModuleDesc.PostModule then
		SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. PostColorLinear_SimulationShaderFunction
		SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "SetPositions(p, particleTimeRatio);"
	end

	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 ColorStart; float4 ColorMid; float4 ColorEnd;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 48

	table.insert(SimulationParams, ModuleDesc.Start)
	table.insert(SimulationParams, ModuleDesc.Mid)
	table.insert(SimulationParams, ModuleDesc.End)
end

function SetPositions_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot] = ModuleDesc.Start
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot + 2] = ModuleDesc.End
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot + 1] = ModuleDesc.Mid
	else
		SimulationParams[StartSlot + 1] = (SimulationParams[StartSlot] + SimulationParams[StartSlot + 2]) * 0.5
	end
end

local ColorLinear_SimulationShaderFunction = " \tvoid ColorLinear(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 colorRight = lerp(ColorMid, ColorEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 colorLeft = lerp(ColorStart, ColorMid, ParticleTimeRatio * 2); \t\tp.Color = colorRight * right + colorLeft * left; \t} "
local PostColorLinear_SimulationShaderFunction = " \tvoid PostColorLinear(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 colorRight = lerp(ColorMid, ColorEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 colorLeft = lerp(ColorStart, ColorMid, ParticleTimeRatio * 2); \t\tp.Color *= colorRight * right + colorLeft * left; \t} "

function ColorLinear_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or Vector4(1, 1, 1, 1)
	ModuleDesc.End = ModuleDesc.End or Vector4(1, 1, 1, 1)
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5

	if ModuleDesc.PostModule then
		SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. PostColorLinear_SimulationShaderFunction
		SimulationInit.ShaderFunctionMainPost = SimulationInit.ShaderFunctionMainPost .. "PostColorLinear(p, particleTimeRatio);"
	else
		SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. ColorLinear_SimulationShaderFunction
		SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ColorLinear(p, particleTimeRatio);"
	end

	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 ColorStart; float4 ColorMid; float4 ColorEnd;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 48

	table.insert(SimulationParams, ModuleDesc.Start)
	table.insert(SimulationParams, ModuleDesc.Mid)
	table.insert(SimulationParams, ModuleDesc.End)
end

function ColorLinear_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot] = ModuleDesc.Start
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot + 2] = ModuleDesc.End
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot + 1] = ModuleDesc.Mid
	else
		SimulationParams[StartSlot + 1] = (SimulationParams[StartSlot] + SimulationParams[StartSlot + 2]) * 0.5
	end
end

local Fade_SimulationShaderFunction = " \tvoid FadeInOut(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat timeFromBegin = p.Lifetime - p.Age; \t\tfloat timeFromEnd = p.Age; \t\tfloat fade = 1; \t\tfloat fadeAngle = FadeAxis.w; \t\tfloat3 axis = normalize(FadeAxis.xyz); \t\tfloat3 pos2particle = normalize(p.Position - FadePos.xyz); \t\tfloat currentAngle = acos(dot(axis, pos2particle)); \t\tfloat diff = fadeAngle - currentAngle; \t\tif (timeFromBegin < FadeInTime) \t\t{ \t\t\tfade = min(fade, timeFromBegin / FadeInTime); \t\t} \t\tif (timeFromEnd < FadeOutTime) \t\t{ \t\t\tfade = min(fade, timeFromEnd / FadeOutTime); \t\t} \t\tif (currentAngle < fadeAngle) \t\t{ \t\t\tfade *= pow(currentAngle/fadeAngle, 3); \t\t} \t\tp.Color.w *= fade; \t} "

function Fade_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.FadeInTime = ModuleDesc.FadeInTime or 0
	ModuleDesc.FadeOutTime = ModuleDesc.FadeOutTime or 0
	ModuleDesc.FadeAxis = ModuleDesc.FadeAxis or Vector4()
	ModuleDesc.FadePos = ModuleDesc.FadePos or Vector4()
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. Fade_SimulationShaderFunction
	SimulationInit.ShaderFunctionMainPost = SimulationInit.ShaderFunctionMainPost .. "FadeInOut(p, particleTimeRatio);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float FadeInTime; float FadeOutTime; float2 FadePadding; float4 FadeAxis; float4 FadePos;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 48

	table.insert(SimulationParams, Vector4(ModuleDesc.FadeInTime, ModuleDesc.FadeOutTime, 0, 0))
	table.insert(SimulationParams, ModuleDesc.FadeAxis)
	table.insert(SimulationParams, ModuleDesc.FadePos)
end

function Fade_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.FadeInTime then
		SimulationParams[StartSlot].x = ModuleDesc.FadeInTime
	end

	if ModuleDesc.FadeOutTime then
		SimulationParams[StartSlot].y = ModuleDesc.FadeOutTime
	end

	if ModuleDesc.FadeAxis then
		SimulationParams[StartSlot + 1] = ModuleDesc.FadeAxis
	end

	if ModuleDesc.FadePos then
		SimulationParams[StartSlot + 2] = ModuleDesc.FadePos
	end
end

local ColorMultiplier_SimulationShaderFunction = " \tvoid ColorMultiplier(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 colorMultiplierRight = lerp(ColorMultiplierMid, ColorMultiplierEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 colorMultiplierLeft = lerp(ColorMultiplierStart, ColorMultiplierMid, ParticleTimeRatio * 2); \t\tp.Color *= (colorMultiplierRight * right + colorMultiplierLeft * left); \t} "

function ColorMultiplier_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or Vector4(1, 1, 1, 1)
	ModuleDesc.End = ModuleDesc.End or Vector4(1, 1, 1, 1)
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. ColorMultiplier_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ColorMultiplier(p, particleTimeRatio);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 ColorMultiplierStart; float4 ColorMultiplierMid; float4 ColorMultiplierEnd;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 48

	table.insert(SimulationParams, ModuleDesc.Start)
	table.insert(SimulationParams, ModuleDesc.Mid)
	table.insert(SimulationParams, ModuleDesc.End)
end

function ColorMultiplier_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot] = ModuleDesc.Start
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot + 1] = ModuleDesc.Mid
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot + 2] = ModuleDesc.End
	end
end

local MaxDistanceTraveled_SimulationShaderFunction = " \tvoid CheckMaxDistanceTraveled(inout Particle p, float ParticleTimeRatio) \t{ \t\tif (p.DistanceTraveled < 0) \t\t\tp.Age = -1.0; \t} "

function MaxDistanceTraveled_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.MaxDistance = ModuleDesc.MaxDistance or 1000000
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. MaxDistanceTraveled_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "CheckMaxDistanceTraveled(p, particleTimeRatio);"
end

function MaxDistanceTraveled_Update(ModuleDesc, SimulationParams, StartSlot)
	return
end

local TrueColorMultiplier_SimulationShaderFunction = " \tvoid ColorMultiplier(inout Particle p, float ParticleTimeRatio, inout SimuGlobalParam globalParam) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 colorMultiplierRight = lerp(ColorMultiplierMid, ColorMultiplierEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 colorMultiplierLeft = lerp(ColorMultiplierStart, ColorMultiplierMid, ParticleTimeRatio * 2); \t\tglobalParam.SimuColor = (colorMultiplierRight * right + colorMultiplierLeft * left); \t} "

function TrueColorMultiplier_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or Vector4(1, 1, 1, 1)
	ModuleDesc.End = ModuleDesc.End or Vector4(1, 1, 1, 1)
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. TrueColorMultiplier_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ColorMultiplier(p, particleTimeRatio, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 ColorMultiplierStart; float4 ColorMultiplierMid; float4 ColorMultiplierEnd;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 48

	table.insert(SimulationParams, ModuleDesc.Start)
	table.insert(SimulationParams, ModuleDesc.Mid)
	table.insert(SimulationParams, ModuleDesc.End)
end

function TrueColorMultiplier_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot] = ModuleDesc.Start
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot + 1] = ModuleDesc.Mid
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot + 2] = ModuleDesc.End
	end
end

local ConstraintSphere_SimulationShaderFunction = " \tvoid ConstraintSphere(inout Particle p, float ParticleTimeRatio, inout SimuGlobalParam globalParam) \t{ \t\tfloat dist = length(p.Position.xyz - SphereCenter.xyz); \t\tfloat alpha = saturate(dist * Fade.x + Fade.y); \t\tglobalParam.SimuColor.w *= alpha; \t\tif (alpha == 0) \t\t{ \t\t\tp.Age = -1; \t\t} \t} "

function ConstraintSphere_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.SphereCenter = ModuleDesc.SphereCenter or Vector4(0, 0, 0, 1)
	ModuleDesc.DistBeginFade = ModuleDesc.DistBeginFade or 100
	ModuleDesc.DistEndFade = ModuleDesc.DistEndFade or 200
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. ConstraintSphere_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ConstraintSphere(p, particleTimeRatio, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 SphereCenter; float4 Fade;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 32

	table.insert(SimulationParams, ModuleDesc.SphereCenter)

	local a = -1 / (ModuleDesc.DistEndFade - ModuleDesc.DistBeginFade)
	local b = ModuleDesc.DistEndFade / (ModuleDesc.DistEndFade - ModuleDesc.DistBeginFade)

	table.insert(SimulationParams, Vector4(a, b, 0, 0))
end

function ConstraintSphere_Update(ModuleDesc, SimulationParams, StartSlot)
	ModuleDesc.SphereCenter = ModuleDesc.SphereCenter or Vector4(0, 0, 0, 1)
	ModuleDesc.DistBeginFade = ModuleDesc.DistBeginFade or 100
	ModuleDesc.DistEndFade = ModuleDesc.DistEndFade or 200
	SimulationParams[StartSlot] = ModuleDesc.SphereCenter
	local a = -1 / (ModuleDesc.DistEndFade - ModuleDesc.DistBeginFade)
	local b = ModuleDesc.DistEndFade / (ModuleDesc.DistEndFade - ModuleDesc.DistBeginFade)
	SimulationParams[StartSlot + 1] = Vector4(a, b, 0, 0)
end

local ExternalForces_SimulationShaderFunction = " \tstruct FORCE \t{ \t\tfloat3 Center; \t\tfloat Radius; \t\tfloat3 Direction; \t\tfloat ExternalForcesUnused1; \t};  \tcbuffer DataExternalForces : register(b2) \t{ \t\tFORCE forceTable[4]; \t};  \tvoid ExternalForces(inout Particle p, inout SimuGlobalParam globalParam) \t{ \t\t[unroll] for (uint i = 0; i < 4; i++) \t\t{ \t\t\tFORCE force = forceTable[i]; \t\t\tfloat dist = length(p.Position.xyz - force.Center.xyz); \t\t\tfloat radius = force.Radius; \t\t\t[flatten]if (dist<radius) \t\t\t{ \t\t\t\tfloat intensity = saturate(2 - dist / radius); \t\t\t\tglobalParam.SimuAcceleration += force.Direction * intensity * ForceFactor * DeltaTime * 0.0001f; \t\t\t\tp.AgeFactor = OnTouch_AgeFactor; \t\t\t} \t\t} \t} "

function ExternalForces_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.ForceFactor = ModuleDesc.ForceFactor or 1
	ModuleDesc.OnTouch_AgeFactor = ModuleDesc.OnTouch_AgeFactor or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. ExternalForces_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ExternalForces(p, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float ForceFactor; float OnTouch_AgeFactor; float2 ExternalForcesUnused3;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.ForceFactor, ModuleDesc.OnTouch_AgeFactor, 0, 0))
end

function ExternalForces_Update(ModuleDesc, SimulationParams, StartSlot)
	ModuleDesc.ForceFactor = ModuleDesc.ForceFactor or 1
	ModuleDesc.OnTouch_AgeFactor = ModuleDesc.OnTouch_AnimSOnTouch_AgeFactorpeedFactor or 0
	SimulationParams[StartSlot] = Vector4(ModuleDesc.ForceFactor, ModuleDesc.OnTouch_AgeFactor, 0, 0)
end

local DeltaPos_SimulationShaderFunction = " \tvoid DeltaPos(in Particle p, inout SimuGlobalParam globalParam) \t{ \t\tfloat L = DeltaPosition.w; \t\tfloat particleVariance = DeltaPositionVariance.x * abs(p.RandomSeed); \t\tL = saturate(L * (1 - particleVariance)); \t\tglobalParam.DeltaPos = lerp(0, DeltaPosition.xyz, L); \t} "

function DeltaPos_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.DeltaPos = ModuleDesc.DeltaPos or Vector4()
	ModuleDesc.Lerp = ModuleDesc.Lerp or 1
	ModuleDesc.Variance = ModuleDesc.Variance or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. DeltaPos_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "DeltaPos(p, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 DeltaPosition; float4 DeltaPositionVariance;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 32
	local v = ModuleDesc.DeltaPos:Clone()
	v.w = ModuleDesc.Lerp

	table.insert(SimulationParams, v)
	table.insert(SimulationParams, Vector4(ModuleDesc.Variance, 0, 0, 0))
end

function DeltaPos_Update(ModuleDesc, SimulationParams, StartSlot)
	local v = SimulationParams[StartSlot]

	if ModuleDesc.DeltaPos then
		v.x = ModuleDesc.DeltaPos.x
		v.y = ModuleDesc.DeltaPos.y
		v.z = ModuleDesc.DeltaPos.z
	end

	if ModuleDesc.Lerp then
		v.w = ModuleDesc.Lerp
	end

	if ModuleDesc.Variance then
		SimulationParams[StartSlot + 1].x = ModuleDesc.Variance
	end
end

local ColorRandom_SimulationShaderFunction = " \tvoid ColorRandom(inout Particle p) \t{ \t\tfloat MarkerEnd1 = ColorRandomMarkers.x; \t\tfloat MarkerEnd2 = ColorRandomMarkers.y; \t\tfloat seed = (p.RandomSeed + 1) * 0.5; \t\tif(seed > MarkerEnd2) \t\t{ \t\t\tp.Color = ColorRandom3; \t\t} \t\telse if(seed > MarkerEnd1) \t\t{ \t\t\tp.Color = ColorRandom2; \t\t} \t\telse \t\t{ \t\t\tp.Color = ColorRandom1; \t\t} \t} "
local PostColorRandom_SimulationShaderFunction = " \tvoid PostColorRandom(inout Particle p) \t{ \t\tfloat MarkerEnd1 = ColorRandomMarkers.x; \t\tfloat MarkerEnd2 = ColorRandomMarkers.y; \t\tfloat seed = (p.RandomSeed + 1) * 0.5; \t\tif(seed > MarkerEnd2) \t\t{ \t\t\tp.Color *= ColorRandom3; \t\t} \t\telse if(seed > MarkerEnd1) \t\t{ \t\t\tp.Color *= ColorRandom2; \t\t} \t\telse \t\t{ \t\t\tp.Color *= ColorRandom1; \t\t} \t} "

function ColorRandom_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Color1 = ModuleDesc.Color1 or Vector4(1, 1, 1, 1)
	ModuleDesc.Color2 = ModuleDesc.Color2 or Vector4(1, 1, 1, 1)
	ModuleDesc.Color3 = ModuleDesc.Color3 or Vector4(1, 1, 1, 1)
	ModuleDesc.Probability1 = ModuleDesc.Probability1 or 0
	ModuleDesc.Probability2 = (ModuleDesc.Probability2 or 0) * 1
	ModuleDesc.Probability3 = (ModuleDesc.Probability3 or 0) * 1
	local probabilitySum = ModuleDesc.Probability1 + ModuleDesc.Probability2 + ModuleDesc.Probability3

	if probabilitySum <= 0 then
		return
	end

	local markerEnd1 = ModuleDesc.Probability1 / probabilitySum
	local markerEnd2 = markerEnd1 + ModuleDesc.Probability2 / probabilitySum
	local markers = Vector4(markerEnd1, markerEnd2, 0, 0)

	if ModuleDesc.PostModule then
		SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. PostColorRandom_SimulationShaderFunction
		SimulationInit.ShaderFunctionMainPost = SimulationInit.ShaderFunctionMainPost .. "PostColorRandom(p);"
	else
		SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. ColorRandom_SimulationShaderFunction
		SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "ColorRandom(p);"
	end

	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 ColorRandom1; float4 ColorRandom2; float4 ColorRandom3; float4 ColorRandomMarkers;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 64

	table.insert(SimulationParams, ModuleDesc.Color1)
	table.insert(SimulationParams, ModuleDesc.Color2)
	table.insert(SimulationParams, ModuleDesc.Color3)
	table.insert(SimulationParams, markers)
end

function ColorRandom_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Color1 then
		SimulationParams[StartSlot] = ModuleDesc.Color1
	end

	if ModuleDesc.Color2 then
		SimulationParams[StartSlot + 1] = ModuleDesc.Color2
	end

	if ModuleDesc.Color3 then
		SimulationParams[StartSlot + 2] = ModuleDesc.Color3
	end

	local markers = nil

	if ModuleDesc.Probability1 and ModuleDesc.Probability2 and ModuleDesc.Probability3 then
		local probabilitySum = ModuleDesc.Probability1 + ModuleDesc.Probability2 + ModuleDesc.Probability3

		if probabilitySum <= 0 then
			return
		end

		local markerEnd1 = ModuleDesc.Probability1 / probabilitySum
		local markerEnd2 = markerEnd1 + ModuleDesc.Probability2 / probabilitySum
		markers = Vector4(markerEnd1, markerEnd2, 0, 0)
		SimulationParams[StartSlot + 3] = markers
	end
end

local SizeLinear_SimulationShaderFunction = " \tvoid SizeLinear(inout Particle p, float ParticleTimeRatio, inout SimuGlobalParam globalParam) \t{ \t\tfloat startSizeDelta = p.RandomSeed * SizeStartVariance; \t\tfloat startSize = SizeStart + startSizeDelta; \t\tfloat endSizeDelta = p.RandomSeed * SizeEndVariance; \t\tfloat endSize = SizeEnd + endSizeDelta; \t\tfloat midSizeDelta = p.RandomSeed * SizeMidVariance; \t\tfloat midSize = SizeMid + midSizeDelta;  \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 sizeRight = lerp(midSize, endSize, ParticleTimeRatio * 2 - 1); \t\tfloat4 sizeLeft = lerp(startSize, midSize, ParticleTimeRatio * 2); \t\tglobalParam.SimuSize = sizeRight * right + sizeLeft * left; \t} "

function SizeLinear_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or 10
	ModuleDesc.End = ModuleDesc.End or 10
	ModuleDesc.StartVariance = ModuleDesc.StartVariance or 0
	ModuleDesc.EndVariance = ModuleDesc.EndVariance or 0
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5
	ModuleDesc.MidVariance = ModuleDesc.MidVariance or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. SizeLinear_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "SizeLinear(p, particleTimeRatio, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float SizeStart; float SizeEnd; float SizeStartVariance; float SizeEndVariance; float SizeMid; float SizeMidVariance; float2 SizeLinearPad;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 32
	local entry = Vector4(ModuleDesc.Start, ModuleDesc.End, ModuleDesc.StartVariance, ModuleDesc.EndVariance)

	table.insert(SimulationParams, entry)

	entry = Vector4(ModuleDesc.Mid, ModuleDesc.MidVariance, 0, 0)

	table.insert(SimulationParams, entry)
end

function SizeLinear_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot].x = ModuleDesc.Start
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot].y = ModuleDesc.End
	end

	if ModuleDesc.StartVariance then
		SimulationParams[StartSlot].z = ModuleDesc.StartVariance
	end

	if ModuleDesc.EndVariance then
		SimulationParams[StartSlot].w = ModuleDesc.EndVariance
	end

	SimulationParams[StartSlot + 1].x = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5

	if ModuleDesc.MidVariance then
		SimulationParams[StartSlot + 1].y = ModuleDesc.MidVariance
	end
end

local SizeMultiplier_SimulationShaderFunction = " \tvoid SizeMultiplier(inout Particle p, float ParticleTimeRatio, inout SimuGlobalParam globalParam) \t{ \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat4 sizeRight = lerp(SizeMultiplierMid, SizeMultiplierEnd, ParticleTimeRatio * 2 - 1); \t\tfloat4 sizeLeft = lerp(SizeMultiplierStart, SizeMultiplierMid, ParticleTimeRatio * 2); \t\tglobalParam.SimuSize = globalParam.SimuSize * (sizeRight * right + sizeLeft * left); \t} "

function SizeMultiplier_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or 1
	ModuleDesc.End = ModuleDesc.End or 1
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. SizeMultiplier_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "SizeMultiplier(p, particleTimeRatio, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float SizeMultiplierStart; float SizeMultiplierMid; float SizeMultiplierEnd; float SizeMultiplierPad;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16
	local entry = Vector4(ModuleDesc.Start, ModuleDesc.Mid, ModuleDesc.End, 0)

	table.insert(SimulationParams, entry)
end

function SizeMultiplier_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot].x = ModuleDesc.Start
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot].z = ModuleDesc.Mid
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot].y = ModuleDesc.End
	end
end

local Damping_SimulationShaderFunction = " \tvoid Damping(inout Particle p, inout SimuGlobalParam globalParam) \t{ \t\t/* quadratic friction model : F = -DampingFactor.x * v² * 1/mass */ \t\tfloat factor = DampingFactor.x * length(p.Velocity) * (1 / p.Mass); \t\tfactor = min(factor, 0.99); \t\tfloat3 F = - factor * p.Velocity; \t\tglobalParam.SimuAcceleration += F; \t} "

function Damping_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Factor = ModuleDesc.Factor or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. Damping_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "Damping(p, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 DampingFactor;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.Factor, 0, 0, 0))
end

function Damping_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Factor then
		SimulationParams[StartSlot].x = ModuleDesc.Factor
	end
end

local LinearDamping_SimulationShaderFunction = " \tvoid LinearDamping(inout Particle p, inout SimuGlobalParam globalParam) \t{ \t\t/* quadratic friction model : F = -DampingFactor.x * v² * 1/mass */ \t\tfloat factor = DampingFactor.x * (1 / p.Mass); \t\tfactor = min(factor, 0.99); \t\tfloat3 F = - factor * p.Velocity; \t\tglobalParam.SimuAcceleration += F; \t} "

function LinearDamping_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Factor = ModuleDesc.Factor or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. LinearDamping_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "LinearDamping(p, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 DampingFactor;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.Factor, 0, 0, 0))
end

function LinearDamping_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Factor then
		SimulationParams[StartSlot].x = ModuleDesc.Factor
	end
end

local VectorForce_SimulationShaderFunction = " \tvoid VectorForce(inout Particle p, float4 NormalizedRand, inout SimuGlobalParam globalParam) \t{ \t\tfloat3 F = VectorForceIntensity.xyz + NormalizedRand.xyz * VectorForceVariance.xyz; \t\tF *= (1 / p.Mass); \t\tglobalParam.SimuAcceleration += F; \t} "

function VectorForce_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Intensity = ModuleDesc.Intensity or Vector4()
	ModuleDesc.Variance = ModuleDesc.Variance or Vector4()
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. VectorForce_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "VectorForce(p, normalizedRand, globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 VectorForceIntensity; float4 VectorForceVariance;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 32

	table.insert(SimulationParams, ModuleDesc.Intensity)
	table.insert(SimulationParams, ModuleDesc.Variance)
end

function VectorForce_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Intensity then
		SimulationParams[StartSlot] = ModuleDesc.Intensity
	end

	if ModuleDesc.Variance then
		SimulationParams[StartSlot + 1] = ModuleDesc.Variance
	end
end

local PointForce_SimulationShaderFunction = " \tvoid PointForce(inout Particle p, float4 NormalizedRand, float4 _PointForcePositionIntensity, inout SimuGlobalParam globalParam) \t{ \t\tfloat3 particle2center = _PointForcePositionIntensity.xyz - p.Position; \t\tfloat3 F = normalize(particle2center) * _PointForcePositionIntensity.w; \t\tglobalParam.SimuAcceleration += F; \t} "

function PointForce_Init(ModuleDesc, SimulationInit, SimulationParams, ContainModule)
	local moduleIndex = 1
	local globalName = "PointForcePositionIntensity" .. tostring(moduleIndex)
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. PointForce_SimulationShaderFunction
	ModuleDesc.PositionIntensity = ModuleDesc.PositionIntensity or Vector4()
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "PointForce(p, normalizedRand, " .. globalName .. ", globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 " .. globalName .. ";"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, ModuleDesc.PositionIntensity)
end

function PointForce_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.PositionIntensity then
		SimulationParams[StartSlot] = ModuleDesc.PositionIntensity
	end
end

local Collision_SimulationShaderFunction = " void Collision(inout Particle p) { \t\tfloat3 newPosition = p.Position + p.Velocity * DeltaTime; \t\tfloat4 cameraPos = mul(Camera, float4(newPosition, 1.0)); \t\tfloat4 screenPos = mul(Proj, cameraPos); \t\tfloat3 normalizedScreenPos = screenPos.xyz / screenPos.w; \t\tfloat2 clipPos = float2(normalizedScreenPos.x, -normalizedScreenPos.y) * 0.5 + 0.5; \t\tif ( (p.Lifetime - p.Age) > CollisionDelay) \t\t{ \t\t\tif(clipPos.x >= 0.0 && clipPos.y >= 0.0 && clipPos.x <= 1.0 && clipPos.y <= 1.0 ) \t\t\t{ \t\t\t\tfloat2 uv = FrameBufferScale.xy * clipPos + FrameBufferScale.zw; \t\t\t\tfloat z = 1.0f / ZBuffer.SampleLevel(SamplerLinear, uv, 0).x; \t\t\t\t \t\t\t\tif((z < cameraPos.z) && (z + CollisionDistance > cameraPos.z)) \t\t\t\t{ \t\t\t\t\tfloat3 normal = normalize(NormalMap.SampleLevel(SamplerLinear, uv, 0).xyz * 2 - 1); \t\t\t\t\tp.Velocity = reflect(p.Velocity, normal) * CollisionRestitution; \t\t\t\t\tp.Age += CollisionKillFactor; \t\t\t\t} \t\t\t} \t\t} \t} "

function Collision_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.CollisionDistance = ModuleDesc.CollisionDistance or 0
	ModuleDesc.CollisionRestitution = ModuleDesc.CollisionRestitution or 1
	ModuleDesc.KillAfterCol = ModuleDesc.KillAfterCol or false
	ModuleDesc.CollisionDelay = ModuleDesc.CollisionDelay or false
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. Collision_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "Collision(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float CollisionDistance; float CollisionRestitution; float CollisionKillFactor; float CollisionDelay;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16
	local killFactor = 0

	if ModuleDesc.KillAfterCol == true then
		killFactor = -1000000
	end

	table.insert(SimulationParams, Vector4(ModuleDesc.CollisionDistance, ModuleDesc.CollisionRestitution, killFactor, ModuleDesc.CollisionDelay))
end

function Collision_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.CollisionDistance then
		SimulationParams[StartSlot].x = ModuleDesc.CollisionDistance
	end

	if ModuleDesc.CollisionRestitution then
		SimulationParams[StartSlot].y = ModuleDesc.CollisionRestitution
	end

	if ModuleDesc.KillAfterCol == true then
		SimulationParams[StartSlot].z = -1000000
	else
		SimulationParams[StartSlot].z = 0
	end

	if ModuleDesc.CollisionDelay then
		SimulationParams[StartSlot].w = ModuleDesc.CollisionDelay
	end
end

local RotationSpeed_SimulationShaderFunction = " \tvoid RotationSpeed(inout Particle p, float4 NormalizedRand) \t{ \t\tfloat angleTemporalVariance = RotationSpeedTemporalVariance * NormalizedRand.w; \t\tfloat angleParticuleVariance = RotationSpeedParticuleVariance * p.RandomSeed; \t\tfloat variance = angleTemporalVariance + angleParticuleVariance; \t\tfloat rotationSpeed = radians(RotationSpeedValue + variance); \t\tp.Angle += rotationSpeed * (DeltaTime * 0.001); \t} "

function RotationSpeed_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Value = ModuleDesc.Value or 0
	ModuleDesc.TemporalVariance = ModuleDesc.TemporalVariance or 0
	ModuleDesc.ParticuleVariance = ModuleDesc.ParticuleVariance or 0
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. RotationSpeed_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "RotationSpeed(p, normalizedRand);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float RotationSpeedValue; float RotationSpeedTemporalVariance; float RotationSpeedParticuleVariance; float RotationSpeedPadding;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.Value, ModuleDesc.TemporalVariance, ModuleDesc.ParticuleVariance, 0))
end

function RotationSpeed_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Value then
		SimulationParams[StartSlot].x = ModuleDesc.Value
	end

	if ModuleDesc.TemporalVariance then
		SimulationParams[StartSlot].y = ModuleDesc.TemporalVariance
	end

	if ModuleDesc.ParticuleVariance then
		SimulationParams[StartSlot].z = ModuleDesc.ParticuleVariance
	end
end

local VectorAlignement_SimulationShaderFunction = " \tvoid VectorAlignment(inout Particle p) \t{ \t\t/* billboard space */ \t\tfloat3 forward = normalize(CameraPos.xyz - p.Position); \t\tfloat3 CI = normalize(cross(forward, float3(0, 0.1231, 1.0))); \t\tfloat3 CJ = cross(forward, CI);  \t\t/* determine speed angle in billboard space */ \t\tfloat2 alignmentBillboardProj = float2(dot(AlignmentVector.xyz, CI), dot(AlignmentVector.xyz, CJ)); \t\talignmentBillboardProj = normalize(alignmentBillboardProj); \t\tfloat arccos = acos(alignmentBillboardProj.x); \t\tfloat sinFactor = step(0, alignmentBillboardProj.y) * 2 - 1; \t\tp.Angle = sinFactor * arccos; \t} "

function VectorAlignment_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Vector = ModuleDesc.Vector or Vector4()
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. VectorAlignement_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "VectorAlignment(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 AlignmentVector;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, ModuleDesc.Vector)
end

function VectorAlignment_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Vector then
		SimulationParams[StartSlot] = ModuleDesc.Vector
	end
end

local SpeedAlignement_SimulationShaderFunction = " \tvoid SpeedAlignment(inout Particle p) \t{ \t\t/* billboard space */ \t\tfloat3 forward = normalize(CameraPos.xyz - p.Position); \t\tfloat3 CI = normalize(cross(forward, float3(0, 0.1231, 1.0))); \t\tfloat3 CJ = cross(forward, CI);  \t\t/* determine speed angle in billboard space */ \t\tfloat2 speedBillboardProj = float2(dot(p.Velocity, CI), dot(p.Velocity, CJ)); \t\tspeedBillboardProj = normalize(speedBillboardProj); \t\tfloat arccos = acos(speedBillboardProj.x); \t\tfloat sinFactor = step(0, speedBillboardProj.y) * 2 - 1; \t\tp.Angle = sinFactor * arccos; \t} "

function SpeedAlignment_Init(ModuleDesc, SimulationInit, SimulationParams)
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. SpeedAlignement_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "SpeedAlignment(p);"
end

local SpeedStreak_SimulationShaderFunction = " \tvoid SpeedStreak(inout Particle p) \t{ \t\tp.Streak = -p.Velocity * (1000 / 90) * StreakFactor.x; \t} "

function SpeedStreak_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Factor = ModuleDesc.Factor or 1
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. SpeedStreak_SimulationShaderFunction
	SimulationInit.ShaderFunctionMainPost = SimulationInit.ShaderFunctionMainPost .. "SpeedStreak(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 StreakFactor;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.Factor, 0, 0, 0))
end

function SpeedStreak_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Factor then
		SimulationParams[StartSlot].x = ModuleDesc.Factor
	end
end

local LinearSpeedStreak_SimulationShaderFunction = " \tvoid LinearSpeedStreak(inout Particle p, float ParticleTimeRatio) \t{ \t\tfloat startFactor = LinearStreakFactors.x; \t\tfloat midFactor = LinearStreakFactors.y; \t\tfloat endFactor = LinearStreakFactors.z;  \t\tfloat right = step(0.5, ParticleTimeRatio); \t\tfloat left = 1 - right; \t\tfloat factorRight = lerp(midFactor, endFactor, ParticleTimeRatio * 2 - 1); \t\tfloat factorLeft = lerp(startFactor, midFactor, ParticleTimeRatio * 2); \t\tfloat factor = factorRight * right + factorLeft * left;  \t\tfloat3 nextPosition = p.Position + p.Velocity * DeltaTime; \t\tfloat3 currentPosition = p.Position; \t\tp.Streak = (currentPosition - nextPosition) * factor; \t} "

function LinearSpeedStreak_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or 1
	ModuleDesc.End = ModuleDesc.End or 1
	ModuleDesc.Mid = ModuleDesc.Mid or (ModuleDesc.Start + ModuleDesc.End) * 0.5
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. LinearSpeedStreak_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "LinearSpeedStreak(p, particleTimeRatio);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 LinearStreakFactors;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, Vector4(ModuleDesc.Start, ModuleDesc.Mid, ModuleDesc.End, 0))
end

function LinearSpeedStreak_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot].x = ModuleDesc.Start
	end

	if ModuleDesc.End then
		SimulationParams[StartSlot].z = ModuleDesc.End
	end

	if ModuleDesc.Mid then
		SimulationParams[StartSlot] = ModuleDesc.Mid
	else
		SimulationParams[StartSlot] = (SimulationParams[StartSlot].x + SimulationParams[StartSlot].z) * 0.5
	end
end

local UniformSpeedStreak_SimulationShaderFunction = " \tvoid UniformSpeedStreak(inout Particle p) \t{ \t\tfloat3 nextPosition = p.Position + p.Velocity * DeltaTime; \t\tfloat3 currentPosition = p.Position; \t\tp.Streak = UniformStreakValue.xyz; \t} "

function UniformSpeedStreak_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Value = ModuleDesc.Value or Vector4(0, 0, 1, 0)
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. UniformSpeedStreak_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "UniformSpeedStreak(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 UniformStreakValue;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16

	table.insert(SimulationParams, ModuleDesc.Value)
end

function UniformSpeedStreak_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Value then
		SimulationParams[StartSlot] = ModuleDesc.Value
	end
end

local SizeSphereMultiplier_SimulationShaderFunction = " \tvoid SizeSphereMultiplier(inout Particle p) \t{ \t\tfloat distCenterParticle = length(p.Position - SizeSphereMultiplierPosition); \t\tfloat startSize = SizeSphereMultiplierParams.x; \t\tfloat coeffSize = SizeSphereMultiplierParams.y; \t\tfloat factor = startSize + distCenterParticle * coeffSize; \t\tp.Size = factor; \t} "

function SizeSphereMultiplier_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Start = ModuleDesc.Start or 0.1
	ModuleDesc.Coeff = ModuleDesc.Coeff or 10
	ModuleDesc.Position = ModuleDesc.Position or Vector4()
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. SizeSphereMultiplier_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "SizeSphereMultiplier(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 SizeSphereMultiplierParams; float4 SizeSphereMultiplierPosition;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 32
	local entry = Vector4(ModuleDesc.Start, ModuleDesc.Coeff, 0, 0)

	table.insert(SimulationParams, entry)
	table.insert(SimulationParams, ModuleDesc.Position)
end

function SizeSphereMultiplier_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Start then
		SimulationParams[StartSlot].x = ModuleDesc.Start
	end

	if ModuleDesc.Coeff then
		SimulationParams[StartSlot].y = ModuleDesc.Coeff
	end

	if ModuleDesc.Position then
		SimulationParams[StartSlot + 1] = ModuleDesc.Position
	end
end

local LocalMatrix_SimulationShaderFunction = " \tvoid LocalMatrix(inout Particle p) \t{ \t\tfloat4 currentPos = float4(p.Position, 1); \t\tp.Position = mul(currentPos, LocalMat).xyz; \t\tfloat4 currentSpeed = float4(p.Velocity, 0); \t\tp.Velocity = mul(currentSpeed, LocalMat).xyz; \t} "

function LocalMatrix_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Value = ModuleDesc.Value or Matrix()
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. LocalMatrix_SimulationShaderFunction
	SimulationInit.ShaderFunctionMainPost = SimulationInit.ShaderFunctionMainPost .. "LocalMatrix(p);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "matrix LocalMat;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 64
	local m = _FFILocalFuncs[144](ModuleDesc.Value)

	table.insert(SimulationParams, m.I:Clone())
	table.insert(SimulationParams, m.J:Clone())
	table.insert(SimulationParams, m.K:Clone())
	table.insert(SimulationParams, m.T:Clone())
end

function LocalMatrix_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Value then
		local m = _FFILocalFuncs[144](ModuleDesc.Value)
		SimulationParams[StartSlot] = m.I:Clone()
		SimulationParams[StartSlot + 1] = m.J:Clone()
		SimulationParams[StartSlot + 2] = m.K:Clone()
		SimulationParams[StartSlot + 3] = m.T:Clone()
	end
end

local AgeFactor_SimulationShaderFunction = " \tvoid AgeFactor(inout SimuGlobalParam globalParam) \t{ \t\tglobalParam.SimuAgeFactor *= AgeFactorParams.x; \t} "

function AgeFactor_Init(ModuleDesc, SimulationInit, SimulationParams)
	ModuleDesc.Value = ModuleDesc.Value or 1
	SimulationInit.ShaderFunctionDeclarations = SimulationInit.ShaderFunctionDeclarations .. AgeFactor_SimulationShaderFunction
	SimulationInit.ShaderFunctionMain = SimulationInit.ShaderFunctionMain .. "AgeFactor(globalParam);"
	SimulationInit.ShaderBuffer = SimulationInit.ShaderBuffer .. "float4 AgeFactorParams;"
	SimulationInit.ShaderBufferSize = SimulationInit.ShaderBufferSize + 16
	local entry = Vector4(ModuleDesc.Value, 0, 0, 0)

	table.insert(SimulationParams, entry)
end

function AgeFactor_Update(ModuleDesc, SimulationParams, StartSlot)
	if ModuleDesc.Value then
		SimulationParams[StartSlot].x = ModuleDesc.Value
	end
end

local PARTICLES_NEW = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PARTICLES_NEW.LUA")
local SpeedStreak = {}
local SpeedStreak_GlobalDesc = {
	MaxParticles = 256,
	BaseName = "SpeedStreakNew" .. _CScript.S03770792633994897650922102349857039842514()
}
local SpeedStreak_EmissionDesc = {
	InitRadius = 70,
	ParticlesPerSecond = 10,
	ParticlesPerSecondVariance = 0,
	InitRadiusVariance = 10,
	Type = 0,
	Speed = 0,
	ParticleLifetime = 400,
	InitColor = Vector4(1, 1, 1, 1),
	Position = Vector4()
}
local SpeedStreak_SimulationDesc = {
	{
		End = 6,
		Start = 0,
		Type = 2
	},
	{
		Type = 0,
		Start = Vector4(0.2, 0.2, 0.2, 1),
		End = Vector4(0, 0, 0, 0)
	},
	{
		Type = 13,
		Value = Vector4(0, 0, 0, 0)
	}
}
local SpeedStreak_RenderingDesc = {
	RenderingMode = 2,
	CPLDiffuseFactor = 0,
	ToneMapFactor = 80,
	ForceNoSorting = true,
	DrawOrder = 1
}

function preloadSpeedStreak()
	SpeedStreak_RenderingDesc.Visual = MEDIA_Preload("./DATA/ASSETS/FX/SpeedStreak/SpeedStreak.TGA")
end

function initSpeedStreak()
	SpeedStreak.current = _EngineFuncs[359](PARTICLES_NEW, "CreateParticleSystem", SpeedStreak_GlobalDesc, SpeedStreak_EmissionDesc, SpeedStreak_SimulationDesc, SpeedStreak_RenderingDesc)

	_EngineFuncs[384](PARTICLES_NEW, "StartParticleSystem", SpeedStreak.current)
	OnLuaEnd(function ()
		endSpeedStreak()
	end)
end

function endSpeedStreak()
	_EngineFuncs[384](PARTICLES_NEW, "DestroyParticleSystem", SpeedStreak.current)
end

function DisableSpeedStreak(Disable)
	if IsMaster() then
		if Disable then
			_EngineFuncs[384](PARTICLES_NEW, "StopParticleSystem", SpeedStreak.current)
		else
			_EngineFuncs[384](PARTICLES_NEW, "StartParticleSystem", SpeedStreak.current)
		end
	end
end

function updateSpeedStreak(CameraSight)
	local dt = (MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()) / 1000
	local v = _FFILocalFuncs[65](MotionBody)
	local speedNorm = v:Norm()
	local speedNormRatio = speedNorm / 600
	local clampedSpeedNormRatio = math.min(speedNormRatio, 1)
	local frameDisp = v / 90
	local frameDispNorm = frameDisp:Norm()
	local frameDispNormalized = frameDisp:Clone():Normalize()

	if frameDispNorm < 0.01 then
		frameDispNormalized = Vector4()
	end

	local sightFactor = math.min(math.abs(math.min(_CScript.S0993150753276578927074420234985(CameraSight, frameDispNormalized) - 1, -0.5)) + 0.5, 2)
	local factorColorLinear = Vector4()
	local factorUniformSpeedStreak = Vector4()
	local factorSizeLinear = 1
	local particlesPerSecond = 1
	local boostFactor = 2

	if player.isBooster and math_round(clampedSpeedNormRatio, 0) > 0 then
		factorColorLinear = Vector4(1, 1, 1, 0.07)
		factorUniformSpeedStreak = frameDispNormalized * 120 * boostFactor
		factorSizeLinear = 2
		particlesPerSecond = 50 * boostFactor
	else
		factorColorLinear = Vector4(1, 1, 1, clampedSpeedNormRatio) * 0.3 * sightFactor
		factorUniformSpeedStreak = frameDispNormalized * 75 * clampedSpeedNormRatio
		factorSizeLinear = 1 * clampedSpeedNormRatio * sightFactor
		particlesPerSecond = 25 * sightFactor
	end

	SightMat = MyVR_GetViewMatrix() * _FFILocalFuncs[78](MotionBody)
	local emissionDesc = {
		ParticlesPerSecond = particlesPerSecond,
		Position = SightMat.T - SightMat.K * 50 + 20 * v * 0.011111111111111112
	}
	local simulationDesc = {
		{
			Type = 0,
			Start = factorColorLinear
		},
		{
			Type = 13,
			Value = factorUniformSpeedStreak
		},
		{
			Start = 0,
			Type = 2,
			End = factorSizeLinear
		}
	}

	_EngineFuncs[384](PARTICLES_NEW, "UpdateParticleSystem", SpeedStreak.current, emissionDesc, simulationDesc)
end

player = {}
BoundHandsReasons = {}

function SetPlayerHasHandControl(on, reason)
	if this.Master then
		reason = reason or "no reason specified"
		BoundHandsReasons[reason] = not on and true or nil
		local count = 0

		for _ in pairs(BoundHandsReasons) do
			count = count + 1
		end

		player.hasHandControl = count <= 0
	end
end

ARC = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_ARCS.LUA")
local rotSlotUpR = _FFILocalFuncs[153](_FFILocalFuncs[153](Matrix(), "K", math.pi / 2), "I", -math.pi / 4)
local rotSlotUpL = _FFILocalFuncs[153](_FFILocalFuncs[153](Matrix(), "K", -math.pi / 2), "I", -math.pi / 4)
local rotjack = _FFILocalFuncs[153](_FFILocalFuncs[153](Matrix(), "J", -math.pi / 2), "K", math.pi / 2)
local rotjackl = _FFILocalFuncs[153](_FFILocalFuncs[153](Matrix(), "J", math.pi / 2), "K", math.pi / 2)
Slots = {
	{
		nodetach = true,
		colRadius = 20,
		showRope = true,
		no = 1,
		bone = "Cableplug_R_Leg",
		collpos = Vector4(-10, -20, 10),
		pos = Vector4(10, 10, 1),
		lrotbone = _FFILocalFuncs[153](_FFILocalFuncs[153](Matrix(), "J", -math.pi / 2), "I", math.pi / 2),
		jackpos = Vector4(-10, -2, 12),
		lrotjack = rotjack,
		helperlpos = Vector4(15, -10, -30)
	},
	{
		nodetach = true,
		colRadius = 20,
		showRope = true,
		no = 2,
		bone = "Cableplug_L_Leg",
		collpos = Vector4(-20, -10, 10),
		pos = Vector4(10, 10, 1),
		lrotbone = _FFILocalFuncs[153](_FFILocalFuncs[153](Matrix(), "I", math.pi), "J", -math.pi / 2),
		jackpos = Vector4(-10, 2, 12),
		lrotjack = rotjackl,
		helperlpos = Vector4(-15, -10, -30)
	},
	{
		nodetach = true,
		colRadius = 10,
		hide = true,
		no = 3,
		bone = "BB_M_Head",
		stayHorizontal = true,
		collpos = Vector4(-20, 0, 0, 0),
		pos = Vector4(-20, 0, 0, 0),
		lrotbone = rotSlotUpR,
		jackpos = Vector4(-10, -10, 0),
		lrotjack = Matrix(),
		helperlpos = Vector4(15, 0, -30)
	},
	{
		nodetach = true,
		colRadius = 10,
		hide = true,
		no = 4,
		bone = "BB_M_Head",
		stayHorizontal = true,
		collpos = Vector4(20, 0, 0, 0),
		pos = Vector4(20, 0, 0, 0),
		lrotbone = rotSlotUpL,
		jackpos = Vector4(10, -10, 0),
		lrotjack = Matrix(),
		helperlpos = Vector4(-15, 0, -30)
	}
}
ObjInSlots = {}
ObjInSlotsLastFrame = {}
ObjInHandSide = {}
TplInHands = {}
HideInSlots = {
	[3.0] = true,
	[4.0] = true
}
ToslotMap = {
	down = {
		[1.0] = 2,
		[2.0] = 1
	},
	up = {
		[1.0] = 4,
		[2.0] = 3
	}
}
local SlotPlugMap = {
	[1.0] = "Plug_R_Leg",
	[2.0] = "Plug_L_Leg"
}
local SlotRopeMap = {
	[1.0] = "Cableplug_R_Leg",
	[2.0] = "Cableplug_L_Leg"
}
SlotCols = {}

function IsHandInteraction(col)
	return SlotCols[col] ~= nil
end

function GetHandInteractions(handmat, handwantedmat, handside, isGrabbedByOtherHand, col, sceneToMotion)
	local slot = SlotCols[col]
	local lua = slot.objectLua

	if lua then
		local motionId = slot.motionId
		local interactions = _EngineFuncs[359](lua, "GetHandInteractions", handmat, handwantedmat, handside, isGrabbedByOtherHand, motionId, sceneToMotion)

		for _, interaction in ipairs(interactions) do
			interaction.params.lua = lua
			interaction.params.col = motionId
		end

		return interactions
	end
end

function preLoadSlots()
	for i, slot in ipairs(Slots) do
		local uid = _CScript.S03770792633994897650922102349857039842514() .. slot.no
		slot.fbx = MEDIA_Preload("1 4 2 [SLOT" .. uid .. "]MODEL")
		slot.fbxNeg = MEDIA_Preload("1 4 2 [SLOTNEG" .. uid .. "]MODEL")
		slot.fbxAnchor = MEDIA_Preload("1 4 2 [AnchorSLOT" .. uid .. "]MODEL")
		slot.fbxObjAnchor = MEDIA_Preload("./DATA/Assets/Art_test/SPORT_CORRIDOR_LOIC/plug_jack.FBX[" .. uid .. "]UNIC")
		slot.fbxArrow = MEDIA_Preload(".\\DATA\\Assets\\UI\\Arrow\\arrow_highlight.fbx" .. "[" .. uid .. "].UNIC")
		slot.snd = _CScript.S089407029592557573503077023498570398("SND" .. uid)

		OnLuaEnd(function ()
			_CScript.S0912000056649646670339030234985703984251(slot.snd)
			_CScript.S089514360032763546075073023498570398(slot.snd)
		end)
	end
end

function initSlots()
	RopeColor = TeamMedia.RopeColor or Vector4(1, 0.1, 0.1, 1)
	SlotRefBone = _EngineFuncs[272](this.SceneMediaIndex, "BB_M_Hips")
	SLOT_HIDEBONE_DTC = _EngineFuncs[272](this.SceneMediaIndex, "BB_M_Spine1")

	for i, slot in ipairs(Slots) do
		slot.tradius = 0
		slot.radius = 0
		slot.ropeBound = 1
		slot.couldAttach = {}
		slot.currentlpos = slot.pos:Clone()
		slot.ropeIllum = 0

		_CScript.S0863045077501208287361270234985703984251(slot.fbxArrow, 4, Vector4(1, 0, 0, 1))
		_CScript.S0863045077501208287361270234985703984251(slot.fbxArrow, 5, Vector4(1, 1, 1))
		_CScript.S0863045077501208287361270234985703984251(slot.fbxAnchor, 0, Vector4(1, 1, 1, 1))
		_CScript.S0863045077501208287361270234985703984251(slot.fbxAnchor, 1, RopeColor)
		_FFILocalFuncs[102](slot.fbxAnchor, -1, 4)

		slot.colForGrab = _EngineFuncs[203](slot.pos, slot.colRadius)

		_EngineFuncs[212](slot.colForGrab, false)
		_EngineFuncs[241](slot.colForGrab, 16384)
		_EngineFuncs[233](slot.colForGrab, 0)
		_CScript.S0606162006387041409085600234985703(slot.colForGrab, "SLOT For Grab" .. slot.no)

		SlotCols[slot.colForGrab] = slot
		slot.jackillum = _EngineFuncs[272](slot.fbxObjAnchor, "plug_jack_emissive")

		_FFILocalFuncs[213](slot.fbxObjAnchor, slot.jackillum, 0, _FFILocalFuncs[203]() - RopeColor)

		slot.bone = slot.bone and _EngineFuncs[272](this.SceneMediaIndex, slot.bone)
		slot.isUp = slot.no == 3 or slot.no == 4

		function getplug(map)
			local bone = map[slot.no]

			if bone then
				return _EngineFuncs[272](this.SceneMediaIndex, bone)
			end
		end

		slot.ropeNode = getplug(SlotRopeMap)
	end
end

function ReinitSlots()
	for _, slot in ipairs(Slots) do
		slot.ropeBound = 1

		if slot.motionId then
			_CScript.S060516042476841237119268023498570398(slot.motionId, getTargetMatOnSlot(slot))

			slot.hovering = 3
			slot.followHanded = followHanded
		end
	end
end

function ObjectsBackToSlot()
	for _, slot in ipairs(Slots) do
		slot.hovering = 3
	end
end

function addObjectToSlot(slot, motionId, doSwitch)
	if IsMaster() then
		_EngineFuncs[347]("[SLOTS] add object " .. _FFILocalFuncs[80](motionId) .. " in " .. slot.no)
	end

	if slot.objectLua then
		_EngineFuncs[356](slot.objectLua, "SetInSpace", true)
		RemoveObjectFrom3CCollisions(slot.motionId)

		local objmat = _FFILocalFuncs[78](slot.motionId)
		local sight = MyVR_GetViewMatrix() * _FFILocalFuncs[78](MotionBody)
		local fwd = sight.T - sight.K * 200
		local tofwd = (fwd - objmat.T):Normalize()
		local v = _FFILocalFuncs[65](MotionBody) * 1.1 + tofwd * 200

		_CScript.S06021366987231127570825502349857039842514632(slot.motionId, v)

		local w = _FFILocalFuncs[63](MotionBody) + objmat * Vector4(1, 0, 1) * 2

		_CScript.S058202966575216521117465023498570398425146325(slot.motionId, w)
	end

	local oldMotionId = emptySlot(slot)

	removeObjectFromSlot(motionId)

	ObjInSlots[motionId] = slot.no
	slot.motionId = motionId
	slot.objectBound = {
		lpos = Vector4(),
		ldir = Vector4(0, 0, 1, 0)
	}
	slot.AutoDetachWhenGrabbed = nil
	local lua = _CScript.S053800167471736753394882023498570(motionId)

	if lua then
		_EngineFuncs[384](MAN_STAT, "OnAttachEquipment", slot.no, lua)
		_EngineFuncs[356](lua, "SetOnPC")
		_EngineFuncs[359](this.World, "WORLD_AI_OnMotionDestroy", motionId, "removeObjectFromSlot")

		slot.objectBound = _EngineFuncs[357](lua, "this", "InventoryBind") or slot.objectBound

		if slot.objectBound.node then
			_EngineFuncs[359](lua, "RecOmputeHIE")

			local objmat = _EngineFuncs[285](slot.objectBound.mediaIndex, slot.objectBound.object)
			local mat = _EngineFuncs[285](slot.objectBound.mediaIndex, slot.objectBound.node) * _FFILocalFuncs[159](objmat)
			local scale = (mat.I:Norm() + mat.J:Norm() + mat.K:Norm()) / 3
			mat.T = mat.T * 1 / scale
			mat = _FFILocalFuncs[153](mat, "J", -math.pi / 2)
			mat = _FFILocalFuncs[153](mat, "K", math.pi)
			slot.objectBound = {
				lpos = mat.T:Clone(),
				ldir = mat.I,
				lmat = mat
			}
		else
			slot.objectBound.lmat = _FFILocalFuncs[122](Matrix(), Vector4(0, 0, 1), slot.objectBound.ldir)
			slot.objectBound.lmat.T = slot.objectBound.lpos:Clone()
		end

		slot.objectBound.lpos.w = 0
		slot.objectLua = lua
		slot.AutoDetachWhenGrabbed = _EngineFuncs[357](lua, "this", "AutoDetachFromSlotWhenGrabbed")

		INVENTORY_NotifyEquipmentChangeOnSlot(slot.no, lua)
		_EngineFuncs[356](lua, "OnSlotAttach", slot.no, _CScript.S03770792633994897650922102349857039842514())
	end

	slot.ropeBound = 2
	slot.ropeToObjRatio = 0
	slot.objlmat = nil
	slot.globalPos = getSlotGlobalPos(slot)

	if doSwitch then
		local slotNoOfObject = ObjInSlotsLastFrame[motionId]

		if slotNoOfObject then
			local otherSlot = Slots[slotNoOfObject]

			if oldMotionId then
				addObjectToSlot(otherSlot, oldMotionId, false)

				otherSlot.hovering = slot.hovering
				otherSlot.objlmat = slot.objlmat
				otherSlot.objlv = slot.objlv
				otherSlot.objlvback = slot.objlvback
				otherSlot.objlw = slot.objlw
				otherSlot.blendToSlot = slot.blendToSlot
				otherSlot.forceShowHelperTime = 1000
				slot.helperscale = 0
			end
		end
	end

	slot.needToplaySoundWhenAttached = true
end

function emptySlot(slot)
	local motionId = slot.motionId

	if motionId then
		_EngineFuncs[359](this.World, "WORLD_AI_UnregisterOnMotionDestroy", motionId, "removeObjectFromSlot")
		_EngineFuncs[212](slot.motionId, true)

		if not ObjInHandSide[motionId] then
			removeSnapedBoneObj(slot.objectLua)
		end

		_EngineFuncs[356](slot.objectLua, "OnSlotDetach", slot.no, _CScript.S03770792633994897650922102349857039842514())

		ObjInSlots[motionId] = nil
		slot.motionId = nil
		slot.objectLua = nil
		slot.ropeBound = 0
		slot.forceShowHelperTime = nil
		slot.followHanded = nil
		slot.needToplaySoundWhenAttached = false

		INVENTORY_NotifyEquipmentChangeOnSlot(slot.no, nil)

		return motionId
	end
end

function removeObjectFromSlot(motionId)
	local slotNo = ObjInSlots[motionId]

	if IsMaster() then
		_EngineFuncs[347]("remove object " .. _FFILocalFuncs[80](motionId) .. " from ", slotNo)
	end

	local slot = slotNo and Slots[slotNo]

	if slot then
		emptySlot(slot)
	end
end

function TOBEREPLACED_NetDdestroyObject(netName)
	local sceneID = _EngineFuncs[357](WORLDIA, "WORLD_AI_GetSceneIdFromNetName", netName)

	_EngineFuncs[356](WORLDIA, "WORLD_AI_RegisterDestroy", sceneID)
end

function TOBEREPLACED_DestroyObject(lua)
	if lua then
		local netName = _EngineFuncs[357](lua, "this", "SceneNetName")

		TOBEREPLACED_NetDdestroyObject(netName)
		_EngineFuncs[156](-1, this.NetID, "TOBEREPLACED_NetDdestroyObject", netName)
	end
end

WeaponClasses = {
	"AI_GUN",
	"AI_BARRELGUN",
	"AI_SLINGSHOT",
	"AI_GRAVITYGUN",
	"AI_SHOTGUN",
	"AI_GATLING",
	"AI_RAILGUN",
	"AI_PROJECTILELAUNCHER",
	"AI_WORMGUN",
	"AI_ARMORY"
}
IsClassWeapons = {}

for _, class in pairs(WeaponClasses) do
	IsClassWeapons[class] = true
end

EquipClasses = {
	"AI_LIGHTSABER",
	"AI_WHIP",
	"AI_HOLOGRAPH",
	"AI_EMP",
	"AI_SHIELD",
	"AI_MEDKIT",
	"AI_SONAR",
	"AI_SATANSHEAL",
	"AI_LURETABLET",
	"AI_DRONECOMMAND",
	"AI_BGE_GRENADE"
}
IsClassEquips = {}

for _, class in pairs(EquipClasses) do
	IsClassEquips[class] = true
end

function getClassFromLua(lua)
	return _EngineFuncs[357](lua, "this", "LUA"):upper()
end

function getTemplateFromLua(lua)
	return string.upper(_EngineFuncs[357](lua, "this", "TemplateName"))
end

function isMotionInSlot(motionId)
	return ObjInSlots[motionId]
end

function isSlotUp(no)
	local slot = Slots[no]

	return slot and slot.isUp
end

function isObjInSlot(no)
	local slot = Slots[no]

	return slot and slot.motionId
end

function IsObjectHoveringInSlot(motionId)
	local slotNo = ObjInSlots[motionId]
	local slot = slotNo and Slots[slotNo]

	if slot then
		return slot.hovering < 3
	end
end

function notifySlotObjectTryingToGrab(object, side)
	local slotNo = ObjInSlots[object.col]
	local slot = slotNo and Slots[slotNo]

	if slot then
		_EngineFuncs[349]("notifySlotObjectTryingToGrab " .. (side == 1 and "##C00Fleft" or "##C0F0right") .. "##CFFF : ", slot.no)

		slot.hovering = 4
	end
end

function notifySlotObjectTryingToGrabFail(object, side)
	local slotNo = ObjInSlots[object.col]
	local slot = slotNo and Slots[slotNo]

	if slot then
		slot.hovering = 0

		_EngineFuncs[349]("notifySlotObjectTryingToGrabFail " .. (side == 1 and "##C00Fleft" or "##C0F0right") .. "##CFFF : ", slot.no)
	end
end

function notifySlotObjectInHandReach(object, side)
	local slotNo = ObjInSlots[object.col]
	local slot = slotNo and Slots[slotNo]

	if slot then
		slot.inHandReach = true
	end
end

function notifySlotObjectInHand(object, side)
	if LUA_IsFlagPresent(object.lua, 67108864) then
		_EngineFuncs[356](object.lua, "SetOnPC")

		return
	end

	_EngineFuncs[349]("slot notify grab " .. (side == 1 and "##C00Fleft" or "##C0F0right") .. "##CFFF : ", _FFILocalFuncs[80](object.col), object.col)

	if not object.isSemiStatic then
		local motionId = object.col
		ObjInHandSide[motionId] = side

		for _, slot in pairs(Slots) do
			if slot.AutoDetachWhenGrabbed and slot.motionId == motionId then
				removeObjectFromSlot(motionId)
			end
		end

		local class = getClassFromLua(object.lua)
		TplInHands[side] = class

		if not ObjInSlots[motionId] then
			if IsClassWeapons[class] then
				local sideToAttach = side == 1 and 2 or 1

				if IsCursorMode then
					local objectLuaToKeep = Hands[side].lastWeaponGrabbedLua
					local otherSlot = side == 1 and 1 or 2

					if objectLuaToKeep and Slots[otherSlot].objectLua ~= objectLuaToKeep then
						sideToAttach = otherSlot
					end
				end

				local slotToAttach = Slots[sideToAttach]

				if slotToAttach.objectLua then
					local otherSideSlot = Slots[otherSide[sideToAttach]]
					local otherEmpty = otherSideSlot and not otherSideSlot.motionId

					if not otherEmpty and getTemplateFromLua(slotToAttach.objectLua) == getTemplateFromLua(object.lua) then
						TOBEREPLACED_DestroyObject(slotToAttach.objectLua)
					elseif otherEmpty or ObjInHandSide[slotToAttach.motionId] == sideToAttach then
						addObjectToSlot(otherSideSlot, slotToAttach.motionId)

						otherSideSlot.hovering = 3
					end
				end

				addObjectToSlot(slotToAttach, motionId)
			elseif IsClassEquips[class] then
				local sideToAttach = side == 1 and 4 or 3
				local slotToAttach = Slots[sideToAttach]

				if slotToAttach.objectLua then
					TOBEREPLACED_DestroyObject(slotToAttach.objectLua)
				end

				addObjectToSlot(slotToAttach, motionId)
			end
		else
			local isWeapon = IsClassWeapons[class]
			local isEquip = IsClassEquips[class]
			local needswitch = isWeapon

			if IsPadMode then
				needswitch = needswitch or isEquip
			end

			if IsCursorMode then
				needswitch = false
			end

			if needswitch then
				local sideToAttach = ToslotMap[isWeapon and "down" or "up"][side]

				if ObjInSlots[motionId] ~= sideToAttach then
					local slot = Slots[sideToAttach]

					addObjectToSlot(slot, motionId, true)
				end
			end
		end
	end

	INVENTORY_NotifyEquipmentGrabbed(object.lua, true)
end

function notifySlotObjectOutOfHand(object, side)
	_EngineFuncs[349]("notify slot ungrab " .. (side == 1 and "##C00Fleft" or "##C0F0right") .. "##CFFF : ", _FFILocalFuncs[80](object.col), object.col)

	if not object.isSemiStatic then
		local motionId = object.col
		local isObjMaster = not object.netId or _CScript.S06640856874094908125333102349857039842(object.netId)

		if not isObjMaster then
			detachFromSlot(motionId)
		else
			ObjInHandSide[motionId] = nil
			TplInHands[side] = nil
			local slotNo = ObjInSlots[object.col]
			local slot = slotNo and Slots[slotNo]

			if slot then
				slot.objlmat = nil
				slot.hovering = 0
			end

			INVENTORY_NotifyEquipmentGrabbed(object.lua, false)
		end
	end
end

function GetTPLInHands()
	local objects = {}

	for _, tpl in pairs(TplInHands) do
		objects[tpl] = true
	end

	return objects
end

function teleportSlots(bodymat)
	for _, slot in pairs(Slots) do
		if slot.motionId then
			slot.testRopeLengthImunity = true
			local objmat = _FFILocalFuncs[78](slot.motionId)
			objmat = objmat * _FFILocalFuncs[159](_FFILocalFuncs[78](MotionBody)) * bodymat

			_CScript.S060516042476841237119268023498570398(slot.motionId, objmat)
		end
	end
end

function getRopeEndMat(slot, slotmat, smooth)
	local dtfactor = MOTION_FixedDT and 1 or _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local ropeBound = slot.ropeBound
	local bodymat = _FFILocalFuncs[78](MotionBody)
	local bodymatInv = _FFILocalFuncs[159](_FFILocalFuncs[78](MotionBody))

	if ropeBound == 0 and slot.ropeLEndMat then
		slot.ropeToObjRatio = slot.ropeToObjRatio * 0.99^dtfactor

		return slot.ropeLEndMat * bodymat
	elseif ropeBound == 2 then
		local objmat = _FFILocalFuncs[78](slot.motionId)
		local mat = slot.objectBound.lmat * objmat
		slot.ropeToObjRatio = 1 - (1 - slot.ropeToObjRatio) * 0.85^dtfactor
		slot.ropeLEndMat = mat * bodymatInv

		return mat
	elseif ropeBound == 3 then
		local side = slot.ropeBoundHandSide
		local handmat = _FFILocalFuncs[78](Hands[side].col)
		handmat.T = handmat.T - handmat * Vector4(0, -3, 0)
		local mat = _FFILocalFuncs[153](handmat, "I", -math.pi / 2)
		slot.ropeLEndMat = mat * bodymatInv
		slot.ropeToObjRatio = 1

		return mat
	end
end

function getJackMat(slot)
	if slot.ropeNode then
		local mat = _EngineFuncs[285](this.SceneMediaIndex, slot.ropeNode)

		_FFILocalFuncs[153](mat, "K", math.pi)

		return mat
	elseif slot.jackpos then
		local mat = _EngineFuncs[285](this.SceneMediaIndex, slot.bone)
		mat = slot.lrotjack * mat
		mat.T = mat.T + mat * slot.jackpos

		return mat
	else
		local m0 = _FFILocalFuncs[153](Matrix(), "K", math.pi / 2)
		m0.T = slot.globalPos:Clone()

		return m0
	end
end

function displayRope(slot, smooth)
	if slot.ropeBound ~= 1 then
		local m0 = getJackMat(slot)
		local m1 = getRopeEndMat(slot, m0, smooth)
		local dist = (m1.T - m0.T):Norm() * slot.ropeToObjRatio

		if dist < 1 then
			if not slot.motionId or slot.ropeBound == 0 then
				slot.ropeBound = 1
			end
		elseif not slot.testRopeLengthImunity and not slot.hideObject then
			slot.displayarcParams = {
				m0,
				m1,
				dist
			}

			if slot.motionId and slot.ropeColorIn and slot.ropeColorIn > 0.01 then
				local mediaId = _CScript.S05520507619046358271944202349857039842514(slot.motionId)
				local color = RopeColor * 0.5 * slot.ropeColorIn

				AddFBXToScene_ForceField(mediaId, 0.1, 0.5, 2, color, color * 5)
			end
		end

		if slot.testRopeLengthImunity and dist < 300 then
			slot.testRopeLengthImunity = false
		end
	end
end

function UpdateMasterDisplayAI()
	UpdateDisplayArc()
	UpdateKillCam()
end

function UpdateDisplayArc()
	for _, slot in pairs(Slots) do
		local params = slot.displayarcParams

		if params then
			local dtfactor = MOTION_FixedDT and 1 or _CScript.S0920048163272665575829650234985703984() * 90 / 1000
			local m0, m1, dist = table.unpack(params)
			m0.K = m0.K * dist * 0.5
			m1.K = m1.K * dist * 1
			local objInHand = slot.motionId and ObjInHandSide[slot.motionId] or slot.ropeBound == 3
			local wIllum = objInHand and 0.2 or 0
			slot.ropeIllum = _CScript.S026414473385570074520150023498(slot.ropeIllum, wIllum, 1 - 0.9^dtfactor)
			slot.ropeColorIn = _CScript.S026414473385570074520150023498(slot.ropeColorIn or 0, 0, 1 - 0.9^dtfactor)
			local endmat = _EngineFuncs[359](ARC, "DisplayArcMat", m0, m1, RopeColor, 0.005, slot.ropeIllum, slot.ropeToObjRatio, slot.ropeColorIn * RopeColor)

			_CScript.S09070326096332005113306202349857039842514(slot.snd, endmat.T, Vector4(0, 0, 1, 1))
			_FFILocalFuncs[213](slot.fbxObjAnchor, slot.jackillum, 2, Vector4(1, 1, 1, slot.ropeIllum))

			local color = _FFILocalFuncs[163](_FFILocalFuncs[203](), RopeColor, slot.ropeColorIn^dtfactor)

			_CScript.S0863045077501208287361270234985703984251(slot.fbxObjAnchor, 4, color)
			_CScript.S0863045077501208287361270234985703984251(slot.fbxObjAnchor, 3, Vector4(0, 0, 0, slot.ropeColorIn * 0.1))
			_EngineFuncs[286](slot.fbxObjAnchor, endmat * 2)
			AddFBXToScene(slot.fbxObjAnchor)

			slot.displayarcParams = nil

			if slot.needToplaySoundWhenAttached and slot.ropeToObjRatio > 0.99 then
				slot.needToplaySoundWhenAttached = false

				if IsMasterPlayer() then
					_CScript.S089911207579056319704596023498570(slot.snd, "Play_Mc_Fol_AttachEquipment")
				end

				slot.ropeColorIn = 2
			end
		end
	end
end

function getGlobalBindPos(slot)
	local mat = _FFILocalFuncs[78](slot.motionId)

	return mat.T + mat * slot.objectBound.lpos
end

function testReleaseRope(slot)
	if slot.ropeBound == 3 then
		local hand = Hands[slot.ropeBoundHandSide]

		if hand.grabJustReleased then
			slot.ropeBound = 0
		end
	end
end

function updateHandSlots(hand)
	for _, slot in pairs(Slots) do
		if slot.ropeBound == 3 and slot.ropeBoundHandSide == hand.side then
			hand.forcedGesture = {
				intensity = 1,
				name = "fist"
			}
		end
	end
end

function detachFromSlot(motionId)
	if IsMaster() then
		_EngineFuncs[347]("[SLOTS] detachFromSlot ", motionId)
	end

	local slotNo = ObjInSlots[motionId]
	local slot = slotNo and Slots[slotNo]

	if slot then
		removeObjectFromSlot(slot.motionId)

		if IsMasterPlayer() then
			_CScript.S089911207579056319704596023498570(slot.snd, "Play_Mc_Fol_DesattachedEquipement")
		end
	end
end

function attachToHand(no, lua)
	local motionId = nil
	no, motionId = attachToSlot(no, lua, true)

	if no and motionId then
		local side = (no == 1 or no == 3) and 2 or 1
		local hand = Hands[side]

		if not ishandstate(hand, "ObjectGrabbed", "TryingToGrab") then
			local isGrabbedByOtherHand = false
			local interactions = _EngineFuncs[357](lua, "GetHandInteractions", nil, nil, hand.side, isGrabbedByOtherHand, motionId, hand.sceneToMotion, true)
			local targetObjmat = interactions[1].params.mat * hand.properMat
			local v = _FFILocalFuncs[65](MotionBody)
			targetObjmat.T = targetObjmat.T + v * _CScript.S0920048163272665575829650234985703984() * 0.001

			_CScript.S060516042476841237119268023498570398(motionId, targetObjmat)
			excludeWithObjsOwnByPlayer(motionId)

			local isEquip = no == 3 or no == 4

			SetCurrentObjectToGrab(side, lua, motionId, false, true, isEquip)
		end
	end
end

function attachToSlot(no, lua, blendToSlot, doSwitch)
	if this.Master then
		_EngineFuncs[347]("[SLOTS] attachToSlot ", no, _EngineFuncs[295](lua), blendToSlot)

		local followHanded = nil

		if no == 8 then
			local lefthanded = _EngineFuncs[352](LUA_ManSave, LeftHanded_Cache)
			no = lefthanded and 2 or 1
			followHanded = true
		end

		local slot = Slots[no]

		if slot then
			local motionId = LUA_GetMotionID(lua)

			if motionId then
				addObjectToSlot(slot, motionId, doSwitch)

				slot.needToplaySoundWhenAttached = false
				slot.followHanded = followHanded

				if blendToSlot then
					slot.hovering = 2
				else
					_CScript.S060516042476841237119268023498570398(motionId, getTargetMatOnSlot(slot))

					slot.hovering = 3
				end

				return no, motionId
			else
				_EngineFuncs[351]("[SLOTS]Can't find this.MotionID")
			end
		end
	end
end

function SlotOnChangeLeftHanded(lefthanded)
	local slotR = Slots[1]
	local slotL = Slots[2]

	if lefthanded and slotR.followHanded and not slotL.motionId then
		addObjectToSlot(slotL, slotR.motionId)

		slotL.followHanded = true
	elseif not lefthanded and slotL.followHanded and not slotR.motionId then
		addObjectToSlot(slotR, slotL.motionId)

		slotR.followHanded = true
	end
end

function isSlotFull(no)
	if no == 8 then
		local lefthanded = _EngineFuncs[352](LUA_ManSave, LeftHanded_Cache)
		no = lefthanded and 2 or 1
	end

	local slot = Slots[no]

	return slot and slot.motionId
end

function getTargetMatOnSlot(slot)
	local mat = _EngineFuncs[285](this.SceneMediaIndex, slot.bone)
	mat = slot.lrotbone * mat
	mat = _FFILocalFuncs[150](mat)
	mat.T = slot.globalPos - mat * slot.objectBound.lpos
	mat.T.w = 1

	return mat
end

function _getSlotAnchor(slot)
	local mat = _EngineFuncs[285](this.SceneMediaIndex, slot.bone)

	if slot.stayHorizontal then
		mat.I.z = 0

		mat.I:Normalize()

		mat.K.z = 0

		mat.K:Normalize()

		mat.J = Vector4(0, 0, 1)
	end

	return mat
end

function getSlotGlobalPos(slot)
	local anchor = _getSlotAnchor(slot)
	local pos = anchor.T + anchor * slot.currentlpos

	return pos, anchor
end

function updateSlotColPos(slot)
	local anchor = _getSlotAnchor(slot)
	pos = anchor.T + anchor * slot.collpos

	_CScript.S06081242284398273149606002349857039842(slot.colForGrab, pos)
end

function showSlotHelper(slot, inhand)
	thumbShown = false

	if slot.objectLua then
		local motionId = slot.motionId
		local objpos = _FFILocalFuncs[79](motionId)
		local sight = MyVR_GetViewMatrix() * _FFILocalFuncs[78](MotionBody)
		local inscreen = math.acos((sight.T - objpos):Normalize(true) * sight.K) / math.pi > 0.3
		local show = slot.inHandReach or slot.hovering ~= 3

		if slot.forceShowHelperTime and slot.forceShowHelperTime > 0 then
			show = true
			slot.forceShowHelperTime = slot.forceShowHelperTime - _CScript.S0920048163272665575829650234985703984()
		end

		show = show and not inhand

		if slot.inHandReach then
			INVENTORY_NotifyEquipmentShowHelper(slot.no, slot.hovering == 3)
		end

		slot.inHandReach = false
	end

	return thumbShown
end

function _showArrowHelper(slot, sight, helperpos, objpos, scale)
	local dir = (objpos - helperpos):Normalize(true)
	local k = dir^sight.I
	local mat = Matrix(dir^k * 2, dir * 4, k, helperpos + dir * 6) * scale
	local tone = TONEMAP_GetFixedStat() * 4

	_CScript.S0863045077501208287361270234985703984251(slot.fbxArrow, 3, Vector4(1, 1, 1, tone))
	_CScript.S08550122798525662615856702349857039842514(slot.fbxArrow, 0, mat)
	_EngineFuncs[286](slot.fbxArrow)
	AddFBXToScene(slot.fbxArrow)
end

function ShowJackHelper(motionId, scale)
	local side = ObjInHandSide[motionId]

	if side then
		local slotNo = ObjInSlots[motionId]
		local slot = slotNo and Slots[slotNo]

		if slot then
			local jackmat = slot.objectBound.lmat * _FFILocalFuncs[78](motionId)
			local jackpos = jackmat.T
			local dpos = Vector4(1 * (side == 2 and 1 or -1), 1, -1)
			local t = 2 * math.pi * _CScript.S09231836102136961342571202349857039() * 0.001
			local helperpos = jackpos - jackmat * dpos * (12 + 4 * math.sin(t * 1.5))
			local sight = MyVR_GetViewMatrix() * _FFILocalFuncs[78](MotionBody)

			_showArrowHelper(slot, sight, helperpos, jackpos, scale * 4)
		end
	end
end

function setReplicatePos(slot)
	if slot.objectLua then
		targetmat = _FFILocalFuncs[78](slot.motionId)
		local bone = SlotRefBone
		local lmat = targetmat * _FFILocalFuncs[159](_EngineFuncs[285](this.SceneMediaIndex, bone))
		local hide = false

		if slot.hide and slot.hovering == 3 then
			bone = SLOT_HIDEBONE_DTC
			lmat = Matrix() * 0.01
			hide = true
		end

		addSnapedBoneObj(slot.objectLua, bone, lmat)
	end
end

function GetObjectsOwnedByPlayer()
	local objects = {}

	for _, slot in pairs(Slots) do
		if slot.motionId then
			objects[slot.motionId] = true
		end
	end

	for motionId, _ in pairs(ObjInHandSide) do
		objects[motionId] = true
	end

	return objects
end

function DropObjectNotOwnedByPlayer()
	local objects = {}

	for _, slot in pairs(Slots) do
		if slot.motionId then
			objects[slot.motionId] = true
		end
	end

	for motionId, side in pairs(ObjInHandSide) do
		if not objects[motionId] then
			DropObject(side)
		end
	end
end

function updateSlots()
	Hands[1].canGrabSlotEnd = false
	Hands[2].canGrabSlotEnd = false
	local dtfactor = MOTION_FixedDT and 1 or _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local smooth = 0.9^dtfactor
	ObjInSlotsLastFrame = {}

	for k, v in pairs(ObjInSlots) do
		ObjInSlotsLastFrame[k] = v
	end

	for _, slot in pairs(Slots) do
		slot.globalPos = getSlotGlobalPos(slot)

		updateSlotColPos(slot)
		testReleaseRope(slot)

		if slot.motionId then
			RemoveObjectFrom3CCollisions(slot.motionId)

			if slot.objectLua then
				_EngineFuncs[384](slot.objectLua, "NET_SetMasterPrio", 10)
			end

			slot.bindPos = getGlobalBindPos(slot)
			slot.hideObject = false
			local handSide = ObjInHandSide[slot.motionId]

			if handSide then
				_EngineFuncs[212](slot.motionId, true)

				local otherHand = Hands[otherSide[handSide]]
				slot.objlmat = nil
				slot.hovering = 0
				slot.helperscale = 0
			else
				_EngineFuncs[212](slot.motionId, false)

				if slot.hovering == 4 then
					-- Nothing
				elseif slot.hovering == 3 then
					local targetmat = getTargetMatOnSlot(slot)

					MO_SetVelocity(slot.motionId, targetmat, true)

					slot.hideObject = HideInSlots[slot.no]
					local mat = _FFILocalFuncs[69](slot.motionId) * targetmat

					_EngineFuncs[384](slot.objectLua, "SetObjectGMAT", mat)
					_CScript.S055503704517618969523373023498570398425146325(slot.motionId, targetmat)
					_EngineFuncs[212](slot.motionId, false)
				else
					if not slot.objlmat then
						local invmat = _FFILocalFuncs[159](_FFILocalFuncs[78](MotionBody))
						slot.objlmat = _FFILocalFuncs[78](slot.motionId) * invmat
						slot.objlv = (_FFILocalFuncs[65](slot.motionId) - _FFILocalFuncs[65](MotionBody)) * invmat
						slot.objlvback = -slot.objlv:Clone() * 0.15
						slot.objlw = _FFILocalFuncs[63](slot.motionId) * invmat
						slot.vnormMinToBrake = 0.9
						slot.brakeFactor = 0.2
						slot.vbackFactor = 0.5
						slot.blendBackFactor = slot.isUp and 1.1 or 1.05
						slot.hovering = 0
					end

					local bodymat = _FFILocalFuncs[78](MotionBody)
					local dtsec = _CScript.S0920048163272665575829650234985703984() * 0.001
					local pos = slot.objlmat.T + slot.objlv * dtsec
					local rot = _FFILocalFuncs[125](slot.objlw * dtsec)
					local lcm = _FFILocalFuncs[61](slot.motionId)
					lcm.w = 0
					local oldcm = slot.objlmat * lcm
					slot.objlmat = slot.objlmat * rot
					slot.objlmat.T = pos + oldcm - slot.objlmat * lcm
					local mat = slot.objlmat * bodymat

					MO_SetVelocity(slot.motionId, mat, true)
					_CScript.S055503704517618969523373023498570398425146325(slot.motionId, mat)

					local mat = _FFILocalFuncs[69](slot.motionId) * mat

					_EngineFuncs[384](slot.objectLua, "SetObjectGMAT", mat)

					slot.objlw = slot.objlw * 0.99^dtfactor
					local vnorm = slot.objlv:Norm()

					if slot.vnormMinToBrake < vnorm and slot.hovering == 0 then
						slot.objlv = slot.objlv * slot.brakeFactor^dtfactor
					elseif slot.hovering ~= 2 then
						slot.hovering = 1
						slot.objlv = _FFILocalFuncs[163](slot.objlv, slot.objlvback, 1 - 0.95^dtfactor)

						if vnorm > slot.objlvback:Norm() * slot.vbackFactor then
							slot.hovering = 2
							slot.blendToSlot = slot.isUp and 0.005 or 0.001
						end
					else
						slot.objlv = slot.objlv * 0.9
						local ltargetmat = getTargetMatOnSlot(slot) * _FFILocalFuncs[159](bodymat)
						slot.objlmat = _FFILocalFuncs[156](slot.objlmat, ltargetmat, 1 - (1 - slot.blendToSlot)^dtfactor)
						slot.blendToSlot = math.min(slot.blendToSlot * slot.blendBackFactor^dtfactor, 1)
						local err = (ltargetmat.T - slot.objlmat.T):Norm()

						if err < 0.001 then
							slot.hovering = 3
						end
					end
				end

				local v = _FFILocalFuncs[65](slot.motionId) + _FFILocalFuncs[65](MotionBody)

				_CScript.S06021366987231127570825502349857039842514632(slot.motionId, v)
				setReplicatePos(slot)
			end

			local thumbShown = showSlotHelper(slot, handSide)
			local showObject = thumbShown or not slot.hideObject

			if slot.objectLua then
				_EngineFuncs[384](slot.objectLua, "SetDisplayDisablingReasons", 2, not showObject)
			end
		end

		if slot.showRope then
			displayRope(slot, 0.05^dtfactor)
		end
	end
end

function OnPadModeChanged(isPadMode)
	if isPadMode then
		InitPadPs4()
	else
		InitMovePs4()
	end
end

function InitAIMaster()
	INPUT_SetDefaultToPad(false)
	updateToggleGrab()
	UpdateRumble()

	MotionHead = _EngineFuncs[203](Vector4(), 20 * Body_GetScale())

	_CScript.S0606162006387041409085600234985703(MotionHead, "3C.Head")
	_CScript.S052116108867009035172967023498570398425146325278481994957(MotionHead, true)
	_CScript.S06100168556463127162657602349857039842514(MotionHead, 0)
	_CScript.S05810580630501412041485802349857039842514632(MotionHead, 0.9999)
	_CScript.S0600028349704561422736850234985703984251463(MotionHead, 0)
	_EngineFuncs[195](MotionHead, HEAD_MASS)
	_FFILocalFuncs[70](MotionHead, true)
	_EngineFuncs[241](MotionHead, 0)
	_EngineFuncs[225](MotionHead, 0)

	MotionTorso = _EngineFuncs[201](Vector4(), TorsoHalfLength, 30 * Body_GetScale())

	_CScript.S0606162006387041409085600234985703(MotionTorso, "3C.Torso")
	_CScript.S052116108867009035172967023498570398425146325278481994957(MotionTorso, true)
	_CScript.S06100168556463127162657602349857039842514(MotionTorso, 0)
	_CScript.S05810580630501412041485802349857039842514632(MotionTorso, 1)
	_CScript.S0600028349704561422736850234985703984251463(MotionTorso, 0)
	_EngineFuncs[195](MotionTorso, TORSO_MASS)
	_FFILocalFuncs[70](MotionTorso, true)
	_EngineFuncs[231](MotionTorso, 4096)
	_EngineFuncs[225](MotionTorso, 0)

	MotionSoftCol = _EngineFuncs[203](Vector4(), 200)

	_EngineFuncs[212](MotionSoftCol, false)
	_CScript.S0606162006387041409085600234985703(MotionSoftCol, "3C.SOFTCOL")
	_EngineFuncs[233](MotionSoftCol, 320)
	_EngineFuncs[241](MotionSoftCol, 0)
	_CScript.S0467118910236047093347400234985703984251463252784819949(MotionTorso, MotionHead)
	_CScript.S0467118910236047093347400234985703984251463252784819949(MotionTorso, MotionSoftCol)

	if IsGravity then
		_CScript.S05960996397635075782004002349857039842514632527(MotionBody, false)
		_CScript.S05901583589869485025239402349857039842(MotionTorso, 0)
		_CScript.S06100168556463127162657602349857039842514(MotionTorso, 0)
	end

	OnLuaEnd(function ()
		_CScript.S0519022455702650213672750234985703984(MotionHead)
		_CScript.S0519022455702650213672750234985703984(MotionTorso)
	end)
	initJetpackThrust()
	initHeadLocomotion()
	InitECG()
	initHands()
	Body_HideObjects(true, "HEAD_S", "JAW", "JAW_DOWN", "L_ENV_S", "R_ENV_S", "L_IRIS", "R_IRIS", "cagoule", "CAGOULE")
	createPlayer(this.InitialMatrix)

	HeadBodyConstraint = NewConstraint(MotionBody, MotionHead, "I", "K")
	TorsoBodyConstraint = NewConstraint(MotionBody, MotionTorso, "I", "K")

	InitHandConstraints()

	if IsMasterPlayer() then
		_EngineFuncs[353](this.World, 44, _CScript.S03770792633994897650922102349857039842514())
		_EngineFuncs[353](this.World, 3, this.SceneMediaIndex)
		OnLuaEnd(function ()
			_EngineFuncs[353](this.World, 44, nil)
			_EngineFuncs[353](this.World, 3, nil)
		end)
	end

	InitNetworkMaster()
	SpawnPlayerMaster()

	if IsMasterPlayer() then
		_EngineFuncs[353](this.World, 4, _FFILocalFuncs[78](MotionBody))
		_EngineFuncs[353](this.World, 33, _FFILocalFuncs[78](MotionHead))
		_EngineFuncs[353](this.World, 35, _FFILocalFuncs[78](MotionBody))
		_EngineFuncs[356](ANTIPUKE_MANAGER, "InitAntipuke", MotionHead, MotionTorso, TorsoHalfLength, this.SceneMediaIndex)
	end

	_EngineFuncs[353](-1, 25, _FFILocalFuncs[78](MotionBody))
	UpdateNetProxy()

	PlayerSpeedRatio = _EngineFuncs[357](MAN_VAR, "WorldParameter", "PlayerSpeedRatio") or 1

	_EngineFuncs[305](".\\LUA\\AI\\Gameplay.sav")

	ReadyToSave = true

	_EngineFuncs[359](DEBUGMENU, "AddItemInCategory", "GamePlay", "OVERRIDE_GOD_MODE", "OVERRIDE_GOD_MODE", "OVERRIDE_GOD_MODE", _CScript.S04490185084381500306389702349857039(), 0, 2, 1)
	OnLuaEnd(function ()
		_EngineFuncs[359](DEBUGMENU, "RemoveItemInCategory", "GamePlay", "OVERRIDE_GOD_MODE", _CScript.S04490185084381500306389702349857039())
	end)
	InitAddedBodyVelocity()
	initSpeedStreak()
	initBodySound()
	initRotateBodyAroundTheHead()

	MasterRecoil = Vector4()

	_EngineFuncs[377](197, "PlayerMenuEnter")
	_EngineFuncs[377](198, "PlayerMenuExit")
	_EngineFuncs[377](284, "PlayerWatchChanged")
	_EngineFuncs[377](269, "OnOptionsChanged")

	if not this.IsBot then
		_EngineFuncs[377](282, "OnHmdOn")
		_EngineFuncs[377](283, "OnHmdOff")
	end

	CursorModeProperties = _EngineFuncs[357](MAN_DATABASES, "GetCommonElement", "Equipments", "CursorModeProperties")
end

HmdIsOn = true

function OnHmdOn()
	local headToCameraMat = MyGetHeadToCameraMatrix()
	headToCameraMat.T = headToCameraMat.T * Body_GetScale()
	HelmetAltitude = headToCameraMat.T.y
	HmdIsOn = true
end

function OnHmdOff()
	HelmetAltitude = nil
	HmdIsOn = false
end

function PlayerWatchChanged(state)
	if state == "Activated" then
		player.pointingAtWatch = true
	elseif state == "Disactivating" or state == "Closed" then
		player.pointingAtWatch = false
	end
end

function PlayerMenuEnter()
	player.inMenu = true

	DropObject(1)
	DropObject(2)
	_EngineFuncs[349]("Menu enter")
end

function PlayerMenuExit()
	player.inMenu = false

	_EngineFuncs[349]("Menu exit")
end

function OnOptionsChanged()
	local lefthanded = _EngineFuncs[352](LUA_ManSave, LeftHanded_Cache)

	SlotOnChangeLeftHanded(lefthanded)
	updateToggleGrab()
	UpdateRumble()
end

function updateToggleGrab()
	local savedGrab = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "GrabToggle")

	if savedGrab == nil then
		savedGrab = INPUT_IsShittyGrab()
	end

	TOGGLEHOLD = savedGrab
end

function UpdateRumble()
	local IsRumbleEnabled = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "Rumble")

	if IsRumbleEnabled == nil then
		IsRumbleEnabled = true
	end

	INPUT_EnableRumble(IsRumbleEnabled)
end

function InitAddedBodyVelocity()
	SpeedToAddToBody = Vector4()
	DamageSpeedToAddToBody = Vector4()
	RecoilSpeedToAddToBody = Vector4()
	MasterRecoil = Vector4()
end

function updateBodyRecoil(recoil, min, max, smooth)
	recoil = recoil + (DamageSpeedToAddToBody or Vector4()):Normalize(true) * min
	recoil = recoil:Normalize(true) * math.min(recoil:Norm(), max)
	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000

	return recoil * smooth^dtfactor
end

function computeFinalBodyVelocity()
	if IsBound() or player.disableThrust then
		MasterRecoil = Vector4()
	else
		local v = _FFILocalFuncs[65](MotionBody)
		v = v + SpeedToAddToBody + RecoilSpeedToAddToBody

		_CScript.S06021366987231127570825502349857039842514632(MotionBody, v)

		if IsMasterPlayer() and DamageSpeedToAddToBody:Norm() > 0 then
			SetHelmetRecoil(DamageSpeedToAddToBody)
			_EngineFuncs[384](MANHUD, "SetHudGlobalOffset", DamageSpeedToAddToBody)
		end

		MasterRecoil = updateBodyRecoil(MasterRecoil, 2, 5, 0.99)
	end

	SpeedToAddToBody = Vector4()
	RecoilSpeedToAddToBody = Vector4()
	DamageSpeedToAddToBody = Vector4()
end

VR_HmdHasBeenInit = true

function isRotDisabled()
	return IsBound() or player.boostOnly or IsRotationDisabled
end

NavigateWithrudder = false

function updateRudder()
	local s = _CScript.S074411836755844837522922023498570398425()
	NavigateWithrudder = s == 6 or s == 253
	local hmdMounted = _CScript.S09811270394213574386121902349857039() and _CScript.S097802477155943668214853023498570398()
	NavigateWithrudder = NavigateWithrudder and hmdMounted

	if NavigateWithrudder then
		_CScript.S07460029423724162686497402349857039842(3, 0.2, 0.8, 1.5)
	end
end

function updateRotationCtrl()
	local rotdisabled = isRotDisabled()

	if IsCursorMode then
		rotateBodyWithCursor(not rotdisabled)
	elseif isModePro() then
		if not rotdisabled then
			rotateWithTheHands()
		end

		updateRotateBodyAroundTheHead()
	else
		rotateBodyWithTheStick(not rotdisabled)
	end
end

function UpdateAIMaster()
	if IsMasterPlayer() then
		updateRudder()
		UpdateMasterHUD()
	end

	m_IsPopUpActive = _EngineFuncs[352](MAN_TRC, 0) ~= 0

	if IsPadMode then
		updatePadControl()
	end

	updateECGValue()

	local hasVRControllers = INPUT_HasVRControllers()

	if RecoilSpeedToAddToBody:Norm() > 0 then
		StopDampImmunity = 100
	end

	if player.isThrust then
		BODYdamp = player.isBooster and 0.999 or 0.999
	else
		local speed = _FFILocalFuncs[65](MotionBody):Norm()
		BODYdamp = speed < 50 and not StopDampImmunity and RecoilSpeedToAddToBody and 1 or IsGravity and 0.999999 or 0.9999
	end

	if StopDampImmunity then
		StopDampImmunity = StopDampImmunity - _CScript.S0920048163272665575829650234985703984()
	end

	if IsBound() then
		BODYdamp = BoundDamp
	end

	if player.isAnchored or player.vehicle then
		BODYdamp = 0
	end

	if IsGravity and not player.isAnchored then
		if not _CScript.S0562105453697151581281310234985703984251463252784819949(MotionTorso) then
			BODYdamp = 0
		end

		_CScript.S05840164122408074331395002349857039842514632527(MotionBody, Vector4(BODYdamp, BODYdamp, 0))
	else
		_CScript.S0600028349704561422736850234985703984251463(MotionBody, BODYdamp)
	end

	local mass = IsBound() and 10000 or BODY_MASS
	local tensor = _FFILocalFuncs[60](MotionBody)

	_EngineFuncs[195](MotionBody, mass)
	_CScript.S0594130125732752382139170234985703984251463(MotionBody, tensor)

	local headMat = _FFILocalFuncs[78](MotionHead)
	local camera = _EngineFuncs[354](CAMERALUA)

	if _FFILocalFuncs[170]() ~= -1 then
		camera.HeadtoCameraMat = MyVR_GetViewMatrix() * 1
		camera.CameraMat = _FFILocalFuncs[78](MotionBody)
	end

	if IsPadMode and IsCursorMode then
		updateRotationCtrl()
		updateBothHandCmds()
		updateHands(doRotateWithHands)
	else
		updateHands(doRotateWithHands)
		updateRotationCtrl()
	end

	_EngineFuncs[353](this.World, 14, player.isQuickRotating)
	updateBodySound()

	if not player.disableThrust then
		jetpackThrust()
	end

	computeFinalBodyVelocity()

	if not player.isAnchored and not player.vehicle then
		updateSoftCol(MotionSoftCol)
	end

	if player.disableThrust then
		local v = _FFILocalFuncs[65](MotionBody)
		local dtfactor = MOTION_FixedDT and 1 or _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		v = v * 0.95^dtfactor

		_CScript.S06021366987231127570825502349857039842514632(MotionBody, v)
	end

	UpdateBindRequest()

	if IsBound() then
		_CScript.S058202966575216521117465023498570398425146325(MotionBody, Vector4())
	end

	updateHandControllers()

	local bodyMat = _FFILocalFuncs[78](MotionBody)

	_EngineFuncs[353](-1, 25, bodyMat)

	if IsMasterPlayer() then
		_EngineFuncs[353](this.World, 4, bodyMat)
		_EngineFuncs[353](this.World, 33, _FFILocalFuncs[78](MotionHead))
	end

	if not player.disableThrust then
		updateSpeedStreak(-camera.CameraMat.K)
	end

	updateFeetPos()
end

local LfootLast, RfootLast, FootCtrl = nil

function updateFeetPos(hidden)
	local bodymat = _FFILocalFuncs[78](MotionBody)
	local sight = MyVR_GetViewMatrix() * bodymat
	local hips = getHipsMatrixGlobal()
	local hipsToHead = (hips.T - sight.T):Norm()
	local rfoot, ar = getFeetPosFromHand(hips, hipsToHead, 1)
	local lfoot, al = getFeetPosFromHand(hips, hipsToHead, 2)
	local smooth = 0.95^(_CScript.S0920048163272665575829650234985703984() * 90 / 1000)
	RfootLast = _FFILocalFuncs[163](rfoot, RfootLast or rfoot, smooth)
	LfootLast = _FFILocalFuncs[163](lfoot, LfootLast or lfoot, smooth)
	local isMounted = nil

	if IsMasterPlayer() then
		isMounted = player.isHmdMounted
	else
		isMounted = NetProxy.isHmdMounted
	end

	if IsCursorMode and IsMasterPlayer() then
		FootCtrl = 0
	else
		local smooth = 0.97^(_CScript.S0920048163272665575829650234985703984() * 90 / 1000)
		FootCtrl = _CScript.S026414473385570074520150023498(isMounted and 1 or 0, FootCtrl or 0, smooth)
	end

	local matr = _FFILocalFuncs[153](Matrix(), "I", ar)
	matr.T = rfoot
	local matl = _FFILocalFuncs[153](Matrix(), "I", al)
	matl.T = lfoot

	updateBodyBeforeMotionWithLegLocalToHips(hidden, matr, matl, FootCtrl)
end

function getFeetPosFromHand(hips, hipsToHead, side)
	local sign = side == 1 and -1 or 1
	local hmat = IsMaster() and Hands[side].wantedG or HandMatSlave[side] * _FFILocalFuncs[78](MotionBody)
	local hipsToHand = hips.T - hmat.T
	local crouch = 0.5 * (math.min(math.max(0, (hipsToHead - 60) / 20), 1) + math.min(math.max(0, (hipsToHand:Norm() - 20) / 100), 1))
	local up = -(math.min(crouch, 1) * 70 + 20)
	local left = Vector4(hips.I.x, hips.I.y):Normalize()
	left = sign * math.max(15, sign * left * hipsToHand * 0.7)
	local front = Vector4(hips.K.x, hips.K.y):Normalize()
	front = 20 + front * hipsToHand * 0.7
	up = up + math.abs(math.min(front / 25, 1)) * 20
	local foot = Vector4(left, up, front)

	return foot:Normalize(true) * math.min(foot:Norm(), 80), -(-math.pi / 10 + math.pi / 4 * (front - 10) / 30)
end

function DisableRotation(off)
	IsRotationDisabled = off
end

BoundReasons = {}
BoundReasonsRequest = {}
BoundDamp = 0

function SetBind(on, reason, damping)
	if this.Master then
		reason = reason or "no reason specified"
		BoundReasonsRequest[reason] = nil
		BoundReasons[reason] = on and true or nil
		local count = 0

		for _ in pairs(BoundReasons) do
			count = count + 1
		end

		m_IsBound = count > 0

		if not m_IsBound then
			BoundDamp = 0
		else
			damping = damping or 1
			BoundDamp = on and math.max(BoundDamp, damping) or BoundDamp
		end
	end
end

function AddBindRequest(on, reason, frames)
	if not this.Master then
		return
	end

	BoundReasonsRequest[reason] = {
		On = on,
		FrameCounter = frames
	}
end

function UpdateBindRequest()
	if not this.Master then
		return
	end

	for reason, request in pairs(BoundReasonsRequest) do
		request.FrameCounter = request.FrameCounter - 1

		if request.FrameCounter <= 0 then
			SetBind(request.On, reason)

			BoundReasonsRequest[reason] = nil
		end
	end
end

function SetBoostOnly(on)
	player.boostOnly = on
end

function IsBound()
	return m_IsBound ~= nil and m_IsBound == true or m_IsPopUpActive
end

function DisableThrust(disable)
	player.disableThrust = disable
end

function preLoadCrossair()
	CrossHair = MEDIA_Preload("./DATA/Assets/UI/crosshair.png")
end

function drawCrossHair(target, color)
	target.w = 0.4 * player.GlobalFOV / 75

	Draw2DSprite(target, CrossHair, color or Vector4(1, 1, 1, 1), false)
end

math.randomseed(_CScript.S09231836102136961342571202349857039())

local ZZ = {
	alpha = 0,
	timeBeforeEmit = 0,
	toDisplay = {},
	phi = math.random(math.pi * 2)
}

function preloadZZ()
	ZZ_Font = MEDIA_Preload(Font_ToString(FONTS.PlayerName))
end

function displayZZ(headmat, alpha)
	local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
	local dtfactor = dt * 90 / 1000
	local camera = _EngineFuncs[354](CAMERALUA)
	local sight = camera.HeadtoCameraMat * camera.CameraMat
	local sight = _FFILocalFuncs[122](sight, sight.J, Vector4(0, 0, 1))
	local zTXT = LOC("SNORING_PLAYER_AFK")
	local dist = (sight.T - headmat.T):Norm()
	local scale = 100 / dist
	alpha = alpha * (scale > 0.1 and 1 or 0)
	local s = 1 - 0.9^dtfactor
	ZZ.alpha = _CScript.S026414473385570074520150023498(ZZ.alpha, alpha, s)

	if ZZ.alpha < 0.01 then
		ZZ.timeBeforeEmit = 0
		ZZ.toDisplay = {}
	else
		ZZ.timeBeforeEmit = ZZ.timeBeforeEmit - dt

		if ZZ.timeBeforeEmit < 0 then
			ZZ.timeBeforeEmit = 500 + math.random(-1, 1) * 250

			table.insert(ZZ.toDisplay, 0)
		end

		local color = Vector4(1, 1, 1, 0) * 0.5

		for i, time in pairs(ZZ.toDisplay) do
			time = math.min(time + dt, 5000)
			local t = time * 0.001
			local up = t * 10
			local t = t * math.pi * 2
			local side = 15 * math.sin(t * 0.1) * math.cos(ZZ.phi + t * 0.3)
			local pos = headmat.T + headmat * Vector4(0, 0, -15) + sight * Vector4(side, up, side * 0.1, 0)
			local t = time / 5000
			pos.w = 1.5 * scale * (1 + 2 * t^2)
			local alpha = (t < 0.3 and t or t > 0.7 and 1 - t or 1) / 0.3
			color.w = ZZ.alpha * alpha^0.7

			Draw2DText(pos, zTXT, color, true, Vector4(), ZZ_Font, Vector4(0, 0, 1, i))

			ZZ.toDisplay[i] = time < 5000 and time or nil
		end
	end
end

function UpdateJustAfterPostMotion()
	if IsMasterPlayer() then
		_EngineFuncs[353](this.World, 35, _FFILocalFuncs[78](MotionBody))
	end

	local handR = Hands[2]
	local handL = Hands[1]

	updateProperHandMat(handR)
	updateProperHandMat(handL)
	updateHandBindToObject(handR)
	updateHandBindToObject(handL)
	_EngineFuncs[353](-1, 8, {
		handL.properMat,
		handR.properMat
	})
	_EngineFuncs[353](-1, 9, {
		handL.col,
		handR.col
	})
	_EngineFuncs[353](-1, 10, {
		handL.controllerMat,
		handR.controllerMat
	})
	_EngineFuncs[353](-1, 27, {
		handL.objectGrabbed and handL.objectGrabbed.lua,
		handR.objectGrabbed and handR.objectGrabbed.lua
	})
end

function getAfkHeadmat(headmatL)
	local afkHeadmat = _FFILocalFuncs[153](Matrix(), "I", -math.pi / 4)
	afkHeadmat.T = headmatL.T:Clone()

	return afkHeadmat
end

function UpdateMasterPostMotion()
	UpdateOxygenPostMotion()

	if Is3CActive() then
		if IsPadMode then
			if IsCursorMode then
				updateCrossHair()
			else
				updateBothHandCmds()
			end
		end

		local bodymat = _FFILocalFuncs[78](MotionBody)
		local headmat = _FFILocalFuncs[78](MotionHead)
		local currentSpeed = _FFILocalFuncs[65](MotionBody)
		local dtfactor = MOTION_FixedDT and 1 or _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local handR = Hands[2]
		local handL = Hands[1]

		if not IsPadMode and IsMasterPlayer() then
			displayHandControllers()
		end

		player.isHmdMounted = MyVR_IsHmdMounted() or IsNoSnoringMode

		if player.isHmdMounted and not VR_HmdHasBeenInit then
			_EngineFuncs[349]("HMD Auto Recenter - reset Body Hips")
			IKBODY_reset_under_head()

			VR_HmdHasBeenInit = true
		end

		if not player.isHmdMounted and VR_HmdHasBeenInit then
			VR_HmdHasBeenInit = false
		end

		bodymat.T = bodymat.T - MasterRecoil
		local headmat = MyVR_GetViewMatrix() * bodymat
		local forceSpeed = _EngineFuncs[352](-1, 22)

		if forceSpeed then
			currentSpeed = forceSpeed * 3
		end

		_EngineFuncs[353](-1, 22, nil)

		local bodymatIK = bodymat

		if INPUT_IsCursorMode() then
			local headSight = headmat.K:Clone()
			headSight.z = 0
			local bodySight = bodymat.K:Clone()
			bodySight.z = 0
			local rot = _FFILocalFuncs[126](headSight, bodySight)
			BodyYaw = rot.z
			bodymatIK = _FFILocalFuncs[153](bodymatIK:Clone(), "J", BodyYaw)
		end

		handR.sceneToMotion, handL.sceneToMotion = updateBody(bodymatIK, headmat, handR.properMat, mirrorLeftRight(handL.properMat), currentSpeed)

		if IsMasterPlayer() and not this.IsBot then
			_EngineFuncs[359](CAMERALUA, "SetGameCamMat", IsCursorMode and AimMatrix * bodymat or bodymat)
		end

		local headToCameraMat = MyGetHeadToCameraMatrix()
		headToCameraMat.T = headToCameraMat.T * Body_GetScale()
		local left_handed = _EngineFuncs[352](LUA_ManSave, InvertStick_Cache)

		showHandRotArrow(left_handed and handL or handR, headToCameraMat * bodymat, dtfactor, not isRotDisabled())

		local afkHead = _FFILocalFuncs[153](Matrix(), "I", -math.pi / 4)
		local headmat = player.isHmdMounted and headToCameraMat or getAfkHeadmat(headToCameraMat)
		local headMatG = updateHead(headmat)

		updateTorso(headmat)
		_CScript.S07370095462542705278295602349857("updateSlots")
		updateSlots()
		updateSnapedBoneObjs()
		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("updateHelmet&Cache")
		UpdateHelmet()
		_EngineFuncs[353](-1, 7, headMatG)
		_EngineFuncs[353](-1, 11, MotionHead)
		_EngineFuncs[353](-1, 12, MotionTorso)
		_EngineFuncs[353](-1, 13, MotionBody)
		_EngineFuncs[353](-1, 14, _FFILocalFuncs[65](MotionBody))
		_EngineFuncs[353](-1, 15, _FFILocalFuncs[63](MotionBody))
		_EngineFuncs[353](-1, 16, MyVR_GetViewMatrix() * _FFILocalFuncs[78](MotionBody))
		UpdateOxygenCache()
		_CScript.S0739085425373811416208320234985()
	end
end

SnapedBoneObjs = {}

function addSnapedBoneObj(lua, bone, lmat)
	SnapedBoneObjs[lua] = {
		bone = bone,
		lmat = lmat,
		peer = this.NetID
	}
end

function removeSnapedBoneObj(lua)
	SnapedBoneObjs[lua] = {
		bone = -1
	}
end

function updateSnapedBoneObjs()
	for lua, params in pairs(SnapedBoneObjs) do
		_EngineFuncs[384](lua, "SuperSetSnapedBone", params.bone, params.lmat, params.peer)
	end

	SnapedBoneObjs = {}
end

function VR_HmdHasBeenInitChange()
	if NetProxy.isHmdMounted then
		_EngineFuncs[349]("Slave Reset Body Hips")
		IKBODY_reset_under_head()
	end
end

function OnSlaveChangeDir()
	On_change_of_dir(NetProxy.changeOfDir)
end

function OnReceiveDataLib(ObjectID, SentTime)
	if next(NetProxy) == nil then
		return
	end

	MasterTime = SentTime

	NET_CheckMaster(this.MasterPrio)

	this.MasterPrio = 0

	if NetProxy.ReplicationFrozen then
		return
	end

	CheckProxyChange()
	ReceiveSpecialVar()
	OnReceiveData(ObjectID, SentTime)
end

function InitNetworkSlave()
	InitNetwork()
	_CScript.S0676138148195704660232000234985703984251463252(this.NetID, false)
	AddCallbackOnNetProxyChange(VR_HmdHasBeenInitChange, "VR_HmdHasBeenInit")
	AddCallbackOnNetProxyChange(OnSlaveChangeDir, "changeOfDir")
	SetDeadReconingMaxForce(4000)

	for k, v in pairs(this.NetProxyInit) do
		NetProxy[k] = v
	end

	_EngineFuncs[359](MAN_VOIP, "InitPeerVOIP", this.MasterPeerID, this.SndID)
end

HandMatSlave = {}

function getNetSmooth(dt)
	local smooth = _CScript.S06701413753424859944311602349857039() and 0.2 or 0.2
	local dtfactor = dt * (_CScript.S06701413753424859944311602349857039() and 60 or 90) / 1000
	local netfactor = _CScript.S06701413753424859944311602349857039() and 1 or 20 / CurrentNetFreq

	return 1 - ((1 - smooth)^netfactor)^dtfactor
end

function UpdateHandSlave(side, smooth)
	HandMatSlave[side] = _FFILocalFuncs[156](HandMatSlave[side], NetProxy.HandMatrix[side], smooth)

	Body_AnimHand(HandMatSlave[side], side, NetProxy.Matrix, NetProxy.isPreGrabbingObject[side], NetProxy.isGrabbingObject[side], NetProxy.grabPressed[side], NetProxy.forcedGesture[side], NetProxy.thumbup[side], NetProxy.point[side], HeadMatSlave)
end

function UpdateHeadSlave(smooth)
	HeadMatSlave = _FFILocalFuncs[156](HeadMatSlave, NetProxy.HeadMat, smooth)
end

function InitAISlave()
	InitNetworkSlave()

	HeadMatSlave = NetProxy.HeadMat
	HandMatSlave[1] = NetProxy.HandMatrix[1]
	HandMatSlave[2] = NetProxy.HandMatrix[2]
	SlaveRecoil = Vector4()
	SlaveSpeed = Vector4()

	Body_HideObjects(true, "HEAD_S", "JAW", "JAW_DOWN", "L_ENV_S", "R_ENV_S", "L_IRIS", "R_IRIS", "cagoule", "CAGOULE")

	local bodyMat = NetProxy.Matrix:Clone()

	initTorsoSlave()
	initHeadSlave()
	createPlayer(bodyMat)
	_CScript.S085716635018470844396306023498570398(this.SceneMediaIndex, 0.5)
	_EngineFuncs[356](MANOCCLUSOUND, "OcclusionRegister", this.LUAMediaIndex, this.SndID)
end

function GetSlaveBodySpeed()
	return SlaveSpeed
end

function UpdateAISlavePreMotion()
	local hidden = false

	if not _CScript.S06701413753424859944311602349857039() and not _EngineFuncs[352](-1, 6) then
		hidden = not _CScript.S08111002665966614388933202349857039842514632527848199495(this.SceneMediaIndex)
	end

	_EngineFuncs[353](-1, 6, false)
	updateFeetPos(hidden)
end

function UpdateAISlave()
	local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
	local netsmooth = getNetSmooth(dt)
	local teleport = (NetProxy.Matrix.T - _FFILocalFuncs[79](MotionBody)):Norm() > 200

	if teleport then
		teleportPlayer(NetProxy.Matrix)
		_EngineFuncs[349]("teleport " .. this.NetName)
	else
		local masterSpeedNorm = math.max(100, SlaveSpeed:Norm())
		local oldv = _FFILocalFuncs[65](MotionBody)

		MO_SetVelocity(MotionBody, NetProxy.Matrix, true, netsmooth)

		local v = _FFILocalFuncs[65](MotionBody)
		v = v:Normalize(true) * math.min(masterSpeedNorm, v:Norm())
		v = _FFILocalFuncs[163](oldv, v, netsmooth)

		_CScript.S06021366987231127570825502349857039842514632(MotionBody, v)
	end

	UpdateHandSlave(1, netsmooth)
	UpdateHandSlave(2, netsmooth)

	local clap = Body_AnimTwoHands()
	local handLmat, handRmat = doClapSlave(HandMatSlave[1], HandMatSlave[2], clap)

	UpdateHeadSlave(netsmooth)

	local params = _CScript.S06701413753424859944311602349857039() and {
		5,
		10,
		0.95
	} or {
		30,
		60,
		0.95
	}
	SlaveRecoil = updateBodyRecoil(SlaveRecoil, table.unpack(params))
	DamageSpeedToAddToBody = Vector4()
	local bodyMat = _FFILocalFuncs[78](MotionBody)
	SlaveSpeed = _FFILocalFuncs[163](SlaveSpeed, NetProxy.LinearSpeed, netsmooth)
	local speed = SlaveSpeed * (_CScript.S06701413753424859944311602349857039() and 0.75 or 1)
	local bodymatForHead = bodyMat:Clone()
	bodymatForHead.T = bodymatForHead.T + SlaveRecoil * 1
	local headMatG = HeadMatSlave * bodymatForHead
	local bodymatForHand = bodyMat:Clone()
	bodymatForHand.T = bodymatForHand.T + SlaveRecoil * 0.75
	local handRmatG = handRmat * bodymatForHand
	local handLmatG = mirrorLeftRight(handLmat * bodymatForHand)
	speed = _EngineFuncs[352](-1, 22) or speed

	_EngineFuncs[353](-1, 22, nil)
	updateBody(bodyMat, headMatG, handRmatG, handLmatG, speed)

	local isSnoring = IsAlive() and not NetProxy.isHmdMounted

	displayZZ(headMatG, isSnoring and 1 or 0)

	if isSnoring ~= WasSnoring then
		_CScript.S089911207579056319704596023498570(this.SndID, isSnoring and "Play_Mc_Snore_Lp" or "Stop_Mc_Snore_Lp")
	end

	WasSnoring = isSnoring

	_EngineFuncs[384](INTEL_MANAGER, "SetSlave3CAwokeState", _CScript.S03770792633994897650922102349857039842514(), NetProxy.isHmdMounted)

	local handRMat = HandMatSlave[2] * bodyMat
	local handLMat = HandMatSlave[1] * bodyMat

	_EngineFuncs[353](-1, 8, {
		handLMat,
		handRMat
	})
	_EngineFuncs[353](-1, 7, headMatG)
	_EngineFuncs[353](-1, 13, MotionBody)
	_EngineFuncs[353](-1, 25, bodyMat)
	UpdateOxygenCache()
	_CScript.S09070326096332005113306202349857039842514(this.SndID, headMatG.T, headMatG.K)
	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_OculusOnHead", NetProxy.isHmdMounted and 1 or 0)
	updateTorsoSlave(headMatG, bodyMat)
	updateHeadSlave(headMatG)

	Thrusters.Thrust = NetProxy.Thrust
	player.isBooster = NetProxy.isBooster
	player.isThrust = NetProxy.isThrust

	UpdateHelmet()
end

HAND_MASS = 6
BODY_MASS = 60
TORSO_MASS = 5
HEAD_MASS = 10

function createPlayer(bodyMat)
	local correctedBodyMat = bodyMat:Clone()

	if IsMasterPlayer() then
		correctedBodyMat.T = 2 * correctedBodyMat.T - (MyVR_GetViewMatrix() * correctedBodyMat).T
	end

	_CScript.S060516042476841237119268023498570398(MotionBody, correctedBodyMat)

	if this.Master then
		_CScript.S060516042476841237119268023498570398(MotionHead, bodyMat)
		_CScript.S060516042476841237119268023498570398(MotionTorso, bodyMat)
		_CScript.S060516042476841237119268023498570398(MotionSoftCol, bodyMat)
		_CScript.S060516042476841237119268023498570398(Hands[1].col, getDefaultHandMat(1))
		_CScript.S060516042476841237119268023498570398(Hands[2].col, getDefaultHandMat(2))
	end

	initBody(bodyMat)
	initSlots()
	initRotateBodyWithTheStick()
end

function teleportPlayer(bodyMat)
	_EngineFuncs[349](_CScript.S09170199977691478543139802349857039842(), "teleport")

	if this.Master then
		bodyMat.T = 2 * bodyMat.T - (MyVR_GetViewMatrix() * bodyMat).T
	end

	if this.Master then
		teleportSlots(bodyMat)
	end

	_CScript.S060516042476841237119268023498570398(MotionBody, bodyMat)
	_CScript.S058202966575216521117465023498570398425146325(MotionBody, Vector4())
	_CScript.S06021366987231127570825502349857039842514632(MotionBody, Vector4())

	if this.Master then
		InitAddedBodyVelocity()

		local headToCameraMat = MyGetHeadToCameraMatrix()
		headToCameraMat.T = headToCameraMat.T * Body_GetScale()

		teleportHead(headToCameraMat, bodyMat)
		teleportTorso(headToCameraMat, bodyMat)

		local handL = Hands[1]
		local matl = handL.wantedL * bodyMat

		_CScript.S060516042476841237119268023498570398(handL.col, matl)
		handL.bodyConstraint.teleport(matl)
		resetHandForcePosition(handL)
		_CScript.S06021366987231127570825502349857039842514632(handL.col, Vector4())
		_CScript.S058202966575216521117465023498570398425146325(handL.col, Vector4())

		if handL.objectGrabbed then
			_CScript.S06021366987231127570825502349857039842514632(handL.objectGrabbed.col, Vector4())
			_CScript.S058202966575216521117465023498570398425146325(handL.objectGrabbed.col, Vector4())
		end

		local handR = Hands[2]
		local matr = handR.wantedL * bodyMat

		_CScript.S060516042476841237119268023498570398(handR.col, matr)
		handR.bodyConstraint.teleport(matr)
		resetHandForcePosition(handR)
		_CScript.S06021366987231127570825502349857039842514632(handR.col, Vector4())
		_CScript.S058202966575216521117465023498570398425146325(handR.col, Vector4())

		if handR.objectGrabbed then
			_CScript.S06021366987231127570825502349857039842514632(handR.objectGrabbed.col, Vector4())
			_CScript.S058202966575216521117465023498570398425146325(handR.objectGrabbed.col, Vector4())
		end

		initHandError()
		initRotateBodyAroundTheHead()
		initRotateBodyWithTheStick()
		_EngineFuncs[349]("teleport player", _CScript.S09170199977691478543139802349857039842())

		player.teleportFrame = _CScript.S09170199977691478543139802349857039842()
	end

	teleportBody(bodyMat)
end

function InitAI(object)
	InitCacheOptions()

	object.CharacterTeamMediaMeshID = this.CharacterTeamMediaMeshID
	this = object

	SetPlayerHeight(_EngineFuncs[352](this.World, 13))

	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())

	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)
	Body_HideObjects(true, "HELMET_1_S", "HELMET_2_S", "HANDS_S")

	MotionBody = _EngineFuncs[203](Vector4(), 10)

	_CScript.S0606162006387041409085600234985703(MotionBody, "3C.Body")
	_CScript.S05810580630501412041485802349857039842514632(MotionBody, 0)
	_CScript.S0600028349704561422736850234985703984251463(MotionBody, 0)
	_EngineFuncs[195](MotionBody, BODY_MASS)

	MotionBodyInertiaTensorRot = _FFILocalFuncs[60](MotionBody)
	MotionBodyInertiaTensorNoRot = Matrix() * 1000000000000.0

	_CScript.S0594130125732752382139170234985703984251463(MotionBody, MotionBodyInertiaTensorNoRot)
	_EngineFuncs[212](MotionBody, false)
	_EngineFuncs[210](MotionBody, false)
	_EngineFuncs[241](MotionBody, 0)
	_EngineFuncs[233](MotionBody, 0)
	OnLuaEnd(function ()
		_CScript.S0519022455702650213672750234985703984(MotionBody)
	end)

	this.MotionID = MotionBody

	_EngineFuncs[353](-1, 3, this.MotionID)

	local peerID = this.MasterPeerID

	if peerID == -1 then
		_EngineFuncs[351]("NE DEVRAIT JAMAIS ARRIVER, APPELER JOEL")

		return
	end

	if SpawnParams == nil then
		_EngineFuncs[351]("Si tu as ajouté un character.tpl à la main dans ta map, enlève le")

		return
	end

	InitialEquipmentSpawn = true

	InitTeamMedia()
	initJetpack()
	SetPlayerSpecs()

	if this.Master then
		InitAIMaster()
	else
		InitAISlave()
	end

	InitArmory()
	INVENTORY_Init()
	PLUG_Init()
	SKIN_Init()

	if IsMasterPlayer() then
		_EngineFuncs[356](MANHUD, "SetHUDMaxLifeArmor", PlayerMaxOxygen, PlayerMaxArmor)
	end

	UpdateGameManagerInfos()

	if this.Master then
		_EngineFuncs[377](100, "UpdateAI", 2147483648.0)
		_EngineFuncs[377](150, "UpdatePostAI")
		_EngineFuncs[377](176, "UpdateJustAfterPostMotion")
		_EngineFuncs[377](175, "UpdateMasterPostMotion", 2147483648.0)

		if not this.IsBot then
			_EngineFuncs[377](180, "UpdateMasterDisplayAI")
		end
	else
		_EngineFuncs[377](100, "UpdateAISlavePreMotion")
		_EngineFuncs[377](175, "UpdateAI", 2147483648.0)
	end

	InitOxygen()
	InitHelmet()
	UpdateCharacterTeamMedia()

	if not IsMasterPlayer() then
		local playerTeamID = GetPlayerTeam(this.PlayerID)
		local isOnMyTeam = _CScript.S06701413753424859944311602349857039() or _EngineFuncs[359](PLAYER_MANAGER, "AreOnSameTeam", this.PlayerID, PID_GetRealLocalPlayerID())
		local playerName = NetProxy.PlayerName or this.PlayerName
		local helmetRootObjectIndex = _EngineFuncs[272](this.SceneMediaIndex, "BB_M_Head")
		local positionOffset = Vector4(0, 0, 25, 0)

		_EngineFuncs[359](INTEL_MANAGER, "RegisterSlave3C", {
			PlayerName = playerName,
			TeamID = playerTeamID,
			IsOnMyTeam = isOnMyTeam,
			LuaIndexAI3C = _CScript.S03770792633994897650922102349857039842514(),
			SceneMediaIndex = this.SceneMediaIndex,
			ObjectIndex = helmetRootObjectIndex,
			PositionOffset = positionOffset,
			PeerID = this.PlayerID,
			MaxLife = PlayerMaxOxygen,
			MaxArmor = PlayerMaxArmor,
			IsBot = this.IsBot
		})
		OnLuaEnd(function ()
			_EngineFuncs[359](INTEL_MANAGER, "UnregisterSlave3C", _CScript.S03770792633994897650922102349857039842514())
		end)
	end

	_EngineFuncs[377](194, "OnGameStart")
	_EngineFuncs[356](MANNET, "RegisterPlayerByPeer", peerID)
	OnLuaEnd(function ()
		_EngineFuncs[359](MANNET, "UnregisterPlayerByPeer", peerID)
	end)
end

function SetPlayerSpecs()
	MaxBodySpeedBooster = 1000
	PlayerMaxOxygen = 400
	PlayerMaxArmor = 400
	PlayerBoostTime = 120
	PlayerBoostCooldown = 3
	BoosterRefillTime = 12

	if CharacterFamilyParam and CharacterFamilyParam.CharacterAttributes then
		local attr = CharacterFamilyParam.CharacterAttributes
		BoosterRefillTime = attr.BoosterRefillTime or BoosterRefillTime
		MaxBodySpeedBooster = attr.MaxBodySpeedBooster or MaxBodySpeedBooster
		PlayerMaxOxygen = attr.PlayerMaxOxygen or PlayerMaxOxygen
		PlayerMaxArmor = attr.PlayerMaxArmor or PlayerMaxArmor
		PlayerBoostTime = attr.PlayerBoostTime or PlayerBoostTime
		PlayerBoostCooldown = attr.PlayerBoostCooldown or PlayerBoostCooldown
	end

	if SpawnParams.CharacterAttributesOverride then
		local attr = SpawnParams.CharacterAttributesOverride
		MaxBodySpeedBooster = attr.MaxBodySpeedBooster or MaxBodySpeedBooster
		BoosterRefillTime = attr.BoosterRefillTime or BoosterRefillTime
		PlayerMaxOxygen = attr.PlayerMaxOxygen or PlayerMaxOxygen
		PlayerMaxArmor = attr.PlayerMaxArmor or PlayerMaxArmor
		PlayerBoostTime = attr.PlayerBoostTime or PlayerBoostTime
		PlayerBoostCooldown = attr.PlayerBoostCooldown or PlayerBoostCooldown
	end

	PlayerBoostTime = PlayerBoostTime * 1000
	PlayerBoostCooldown = PlayerBoostCooldown * 1000
	BoosterRefillTime = BoosterRefillTime * 1000

	if this.Master then
		_EngineFuncs[353](WORLD_AI, 26, PlayerMaxOxygen)
		_EngineFuncs[353](WORLD_AI, 27, MaxBodySpeedBooster)
	end
end

function OnGameStart()
	if SpawnParams then
		SetBind(SpawnParams.IsBound == true, "SPAWNPARAM_INIT_BIND")
	else
		SetBind(false, "SPAWNPARAM_INIT_BIND")
	end
end

function UpdatePostAI()
	UpdateAddVelocityToBodyPostIA()
	updateBindOnVehicle()
end

function UpdateAI()
	if this.Master then
		if Is3CActive() then
			UpdateAIMaster()
		end
	else
		UpdateAISlave()
	end

	_CScript.S07370095462542705278295602349857("NOT_3C")
	SendVisualEvent()
	UpdateOxygen()
	JetpackFeedback()
	PLUG_Update()
	_CScript.S0739085425373811416208320234985()

	local bodyMat = _FFILocalFuncs[78](MotionBody)
	local teamID = GetPlayerTeam(this.PlayerID)

	SetBotInfoNav(_CScript.S03770792633994897650922102349857039842514(), _FFILocalFuncs[79](MotionHead), 9, _CScript.S03770792633994897650922102349857039842514(), 0, teamID)
	_CScript.S022600479255960681235999023498570398425146325(this.MasterPeerID, bodyMat, GetLifeWithPickups(), 0)
end

function SendVisualEvent()
	local bodyMat = _FFILocalFuncs[78](MotionBody)

	_EngineFuncs[386](190, bodyMat * 2000, {
		Type = "PLAYER",
		Sender = _CScript.S03770792633994897650922102349857039842514(),
		Position = bodyMat.T,
		Team = _CScript.S064917547925152843603234023498570398425(this.NetID),
		Alive = IsAlive()
	})
end

function End()
	EndOxygen()
	endBody()

	if ReadyToSave then
		local str = ""

		_EngineFuncs[306](str, ".\\LUA\\AI\\Gameplay.sav")
	end

	_EngineFuncs[359](PLAYER_MANAGER, "SetPlayerInfos", this.PlayerID, nil, nil)
	_EngineFuncs[359](MAN_VOIP, "OnPlayerDestroyed", this.MasterPeerID)

	if IsCursorMode and IsMasterPlayer() then
		_EngineFuncs[356](RENDERLOOP, "SetGlobalFOV", 75)
	end
end

function GetGrabbedObject(side)
	return Hands[side].state ~= "HandFree" and Hands[side].objectGrabbed or nil
end

function IsAcceleratingRotationWithTheHands()
	if isRotatingWithTheHands() and not DecelerateRotateWithTheHands and RotateWithTheHandW:Norm() > 3 then
		return true
	end

	return false
end

function IsBoosting()
	if player == nil or player.isBooster == nil then
		return false
	else
		return player.isBooster
	end
end

function GetSlotGlobalPosFromIndex(slotIndex)
	local slot = Slots[slotIndex]

	return getSlotGlobalPos(slot)
end

function GetSlotObjectLua(slotIndex)
	local slot = Slots[slotIndex]

	return slot and slot.objectLua
end

local VelocitiesToAddToBodyPostIA = {}

function AddVelocityToBodyPostIA(v)
	table.insert(VelocitiesToAddToBodyPostIA, v)
end

function UpdateAddVelocityToBodyPostIA()
	if #VelocitiesToAddToBodyPostIA > 0 then
		local finalV = Vector4(0)

		for _, v in pairs(VelocitiesToAddToBodyPostIA) do
			finalV = finalV + v
		end

		VelocitiesToAddToBodyPostIA = {}

		_CScript.S06021366987231127570825502349857039842514632(MotionBody, finalV)
	end
end
