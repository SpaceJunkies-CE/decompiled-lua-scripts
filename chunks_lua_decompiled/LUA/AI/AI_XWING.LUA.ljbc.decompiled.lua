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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYONDAMAGE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_EASING.LUA")

MAN_ANTIPUKE = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_ANTIPUKE.LUA")
CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function PreloadAI(object)
	this = object

	return MediasToPreload
end

function InitAI(object)
	this = object
	CurrentDT = 0
	OwnerLua = nil
	OwnerNetID = nil
	OwnerPlayerID = nil
	OwnerMotionID = nil
	this.MotionID = _EngineFuncs[203](this.Matrix.T, 5)

	_EngineFuncs[195](this.MotionID, this.Mass)
	_CScript.S0600028349704561422736850234985703984251463(this.MotionID, 0.99)
	_CScript.S05810580630501412041485802349857039842514632(this.MotionID, 0.99999)
	_EngineFuncs[180](this.MotionID, false)
	_FFILocalFuncs[70](this.MotionID, true, 1)
	_FFILocalFuncs[75](this.MotionID, 1)
	_CScript.S058813552662936045669641023498570398425146(this.MotionID, Vector4(0, -250))

	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.K)
	LUA_AddFlags(2)
	LIB_Init()
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](180, "UpdateDisplayAI")
	OnLuaEnd(function ()
		_CScript.S0519022455702650213672750234985703984(this.MotionID)

		if this.SndID then
			_CScript.S0912000056649646670339030234985703984251(this.SndID)
			_CScript.S089514360032763546075073023498570398(this.SndID)
		end
	end)
	SetState(0, "Idle")
end

function OnDamage(damageInfos, isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "OnDamage", PrepareDamageForNet(damageInfos), true)
	end
end

function SetOwnerLua(ownerLua)
	if OwnerLua ~= ownerLua then
		if OwnerLua then
			_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", OwnerLua, "OnOwnerLuaDestroy")
		end

		if ownerLua then
			OwnerLua = ownerLua
			OwnerNetID = _EngineFuncs[357](ownerLua, "this", "NetID")
			OwnerPlayerID = _EngineFuncs[357](ownerLua, "this", "PlayerID")
			OwnerMotionID = LUA_GetMotionID(ownerLua)
			NetProxy.OwnerNetID = OwnerNetID
			NetProxy.OwnerPlayerID = OwnerPlayerID

			_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", ownerLua, "OnOwnerLuaDestroy", ownerLua)
		else
			OwnerLua = nil
			OwnerNetID = nil
			OwnerPlayerID = nil
			OwnerMotionID = nil
			NetProxy.OwnerNetID = OwnerNetID
			NetProxy.OwnerPlayerID = OwnerPlayerID
		end
	end
end

function UpdateAI()
	LIB_Update()

	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	StateUpdate[0]()

	if _CScript.S06640856874094908125333102349857039842(this.NetID) == false then
		DeadReconing()
	end
end

function UpdatePostMotion()
	local myMatrix = _FFILocalFuncs[78](this.MotionID)

	_EngineFuncs[286](this.SceneMediaIndex, myMatrix)
	_CScript.S09070326096332005113306202349857039842514(this.SndID, myMatrix.T, myMatrix.K)

	if IsControlled then
		ControlUpdate(CurrentDT)
	end
end

function IdleEnter()
	return
end

function IdleUpdate()
	RenderDebugSphere(_FFILocalFuncs[79](this.MotionID), 200, Vector4(1))

	local playerList = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayerList")

	for playerID, v in pairs(playerList) do
		if v.lua and (_EngineFuncs[357](v.lua, "GetCenterOfBody") - _FFILocalFuncs[79](this.MotionID)):Norm() < 200 then
			SetOwnerLua(v.lua)

			break
		end
	end

	if OwnerLua then
		SetState(0, "Controlled")
	end
end

function IdleExit()
	return
end

local VisualRotationOffsets = {}
local VisualPositionOffsets = {}
local CameraRotationOffset = Vector4()
local VisualLocalPosition = Vector4()

function ComputeSpeed(currentSpeed, targetSpeed, accel, decel, brake, damp, dt, debugParams)
	local newSpeed = currentSpeed
	local targetAccel = 0
	local CursorAccel = 0

	if currentSpeed ~= targetSpeed then
		if currentSpeed ~= 0 and targetSpeed * currentSpeed <= 0 then
			if targetSpeed < currentSpeed then
				targetAccel = -brake
				CursorAccel = -1
			else
				targetAccel = brake
				CursorAccel = 1
			end

			if debugParams then
				_EngineFuncs[349]("brake")
			end
		elseif math.abs(targetSpeed) < math.abs(currentSpeed) then
			if targetSpeed < currentSpeed then
				targetAccel = -decel
				CursorAccel = -1
			else
				targetAccel = decel
				CursorAccel = 1
			end

			if debugParams then
				_EngineFuncs[349]("decel")
			end
		else
			if targetSpeed < currentSpeed then
				targetAccel = -accel
				CursorAccel = -1
			else
				targetAccel = accel
				CursorAccel = 1
			end

			if debugParams then
				_EngineFuncs[349]("accel")
			end
		end

		newSpeed = targetAccel * dt + currentSpeed

		if targetAccel >= 0 and targetSpeed < newSpeed or targetAccel < 0 and newSpeed < targetSpeed then
			if debugParams then
				_EngineFuncs[349]("damp", currentSpeed, targetSpeed, newSpeed, damp)
			end

			newSpeed = DampIIR(currentSpeed, targetSpeed, damp, dt)

			if targetAccel ~= 0 then
				CursorAccel = (newSpeed - currentSpeed) / dt / math.abs(targetAccel)
			end

			if debugParams then
				_EngineFuncs[349]("damp", currentSpeed, targetSpeed, newSpeed)
			end
		end
	end

	return newSpeed, CursorAccel, math.abs(targetAccel)
end

function ComputeSpeedToReachTarget(currentSpeed, currentPos, targetPos, maxSpeed, accel, decel, brake, damp, dt)
	local newSpeed = 0
	local targetAccel = 0
	local CursorAccel = 0

	if currentPos ~= targetPos then
		local targetSpeed = (targetPos - currentPos) / dt
		targetSpeed = math.min(math.abs(targetSpeed), maxSpeed) * MATH_SignFactor(targetSpeed)
		newSpeed, CursorAccel, targetAccel = ComputeSpeed(currentSpeed, targetSpeed, accel, decel, brake, damp, dt)
		local dampSpeed = (DampIIR(currentPos, targetPos, damp, dt) - currentPos) / dt

		if newSpeed * dampSpeed > 0 and math.abs(dampSpeed) < math.abs(newSpeed) then
			newSpeed = dampSpeed

			if targetAccel ~= 0 then
				CursorAccel = (newSpeed - currentSpeed) / dt / targetAccel
			end
		end
	end

	return newSpeed, CursorAccel, targetAccel
end

function SnapInput(input, deadZone, maxZone)
	maxZone = maxZone or 1
	input = math.min(math.max(-maxZone, input), maxZone)

	if math.abs(input) < deadZone then
		input = 0
	elseif input < 0 then
		input = (input + deadZone) / (maxZone - deadZone) * maxZone
	else
		input = (input - deadZone) / (maxZone - deadZone) * maxZone
	end

	return input
end

function SnapInput2(input, deadZone, maxZone)
	input.x = SnapInput(input.x, deadZone, maxZone)
	input.y = SnapInput(input.y, deadZone, maxZone)

	return input
end

function SnapInput3(input, deadZone, maxZone)
	input.x = SnapInput(input.x, deadZone, maxZone)
	input.y = SnapInput(input.y, deadZone, maxZone)
	input.z = SnapInput(input.z, deadZone, maxZone)

	return input
end

function SnapInputMatrixYPR(inputMatrix, deadZoneEuler, maxZoneEuler)
	local inputEuler = MATRIX_ToEulerAnglesYPR(inputMatrix)
	inputEuler.x = SnapInput(inputEuler.x, deadZoneEuler.z, maxZoneEuler.x)
	inputEuler.y = SnapInput(inputEuler.y, deadZoneEuler.y, maxZoneEuler.y)
	inputEuler.z = SnapInput(inputEuler.z, deadZoneEuler.z, maxZoneEuler.z)

	return MATRIX_FromEulerAnglesYPR(inputEuler), inputEuler
end

function LimitSpeed(currentPos, currentSpeed, minPos, maxPos, dt)
	local limitedSpeed = currentSpeed
	local expectedPos = currentPos + currentSpeed * dt

	if minPos > expectedPos then
		limitedSpeed = (minPos - currentPos) / dt
	elseif maxPos < expectedPos then
		limitedSpeed = (maxPos - currentPos) / dt
	end

	return limitedSpeed
end

function ControlledEnter()
	IsControlled = true

	_EngineFuncs[356](OwnerLua, "SetBind", true, "Drone")
	_EngineFuncs[356](OwnerLua, "HideMasterHelmet", true)
	_EngineFuncs[356](MAN_ANTIPUKE, "SetCanOOB", false)

	VisualRotationOffsets[1] = Vector4()
	VisualPositionOffsets[1] = Vector4()
	CameraRotationOffset = Vector4()
	local droneMatrix = _FFILocalFuncs[78](this.MotionID)
	local pos = droneMatrix.T:Clone()

	_CScript.S04030343374357280107299802349857039(droneMatrix)

	droneMatrix.T = pos

	_CScript.S060516042476841237119268023498570398(this.MotionID, droneMatrix)

	local upAxis = Vector4(0, 0, 1)
	local sightDir = _FFILocalFuncs[124](droneMatrix.J, upAxis)
	ReferentialMatrix = _FFILocalFuncs[145](sightDir, upAxis, droneMatrix.T)
	AimMatrix = Matrix()
	AimAngularSpeed = Vector4()
	CameraMatrix = ComputeCameraMatrixFromReferential()
	VisualLocalPosition = Vector4()

	_CScript.S0983013588339511329563180234985()
	_CScript.S0600028349704561422736850234985703984251463(this.MotionID, 0.5)
	_CScript.S05810580630501412041485802349857039842514632(this.MotionID, 0.5)
	_CScript.S058202966575216521117465023498570398425146325(this.MotionID, Vector4())
end

function ControlledUpdate()
	return
end

function ControlledExit()
	IsControlled = false

	_EngineFuncs[356](OwnerLua, "SetBind", false, "Drone")
	_EngineFuncs[356](OwnerLua, "HideMasterHelmet", false)
end

function MATRIX_ToEulerAnglesYPR(m)
	local euler = Vector4()
	euler.x = math.asin(-m.J.z)

	if euler.x < math.pi * 0.5 then
		if euler.x > -math.pi * 0.5 then
			euler.y = math.atan2(m.I.z, m.K.z)
			euler.z = math.atan2(m.J.x, m.J.y)
		else
			local fRmY = math.atan2(-m.I.y, m.I.x)
			euler.z = 0
			euler.y = euler.y - fRmY
		end
	else
		local fRpY = math.atan2(-m.I.y, m.I.x)
		euler.z = 0
		euler.y = fRpY - euler.y
	end

	return euler
end

function QUAT_ToEulerAnglesYPR(q)
	return MATRIX_ToEulerAnglesYPR(_FFILocalFuncs[152](q))
end

function MATRIX_FromEulerAnglesYPR(euler)
	local fCos = math.cos(euler.y)
	local fSin = math.sin(euler.y)
	local kYMat = Matrix(Vector4(fCos, 0, fSin), Vector4(0, 1, 0), Vector4(-fSin, 0, fCos), Vector4())
	fCos = math.cos(euler.x)
	fSin = math.sin(euler.x)
	local kXMat = Matrix(Vector4(1, 0, 0), Vector4(0, fCos, -fSin), Vector4(0, fSin, fCos), Vector4())
	fCos = math.cos(euler.z)
	fSin = math.sin(euler.z)
	local kZMat = Matrix(Vector4(fCos, -fSin, 0), Vector4(fSin, fCos, 0), Vector4(0, 0, 1), Vector4())

	return kYMat * kXMat * kZMat
end

function QUAT_FromEulerAnglesYPR(euler)
	return _FFILocalFuncs[136](MATRIX_FromEulerAnglesYPR(euler))
end

function MATH_SignFactor(float)
	if float < 0 then
		return -1
	elseif float > 0 then
		return 1
	end

	return 0
end

function MATH_AngleSnapPI2(angle)
	if angle > -math.pi * 2 and angle <= math.pi * 2 then
		return angle
	end

	return math.fmod(angle, math.pi * 2)
end

function MATH_AngleSnapPI(angle)
	if angle > -math.pi and angle < math.pi then
		return angle
	end

	angle = MATH_AngleSnapPI2(angle)

	if math.pi < angle then
		angle = angle - math.pi * 2
	elseif angle < -math.pi then
		angle = angle + math.pi * 2
	end

	return angle
end

function SnapYaw(yaw)
	yaw = math_round(yaw / (math.pi * 0.25)) * math.pi * 0.25

	return yaw
end

function ControlUpdate(dt)
	this.ForwardSpeedMax = 5000
	this.ForwardAccel = this.ForwardSpeedMax / 1
	this.ForwardBrake = this.ForwardSpeedMax / 2
	this.ForwardDamp = 0.2
	this.BackwardSpeedMax = 500
	this.VerticalSpeedMax = 500
	this.VerticalAccel = this.VerticalSpeedMax / 0.025
	this.VerticalBrake = this.VerticalSpeedMax / 0.025
	this.VerticalDamp = 0.2
	this.LateralSpeedMax = 500
	this.LateralAccel = this.LateralSpeedMax / 0.05
	this.LateralBrake = this.LateralSpeedMax / 0.1
	this.LateralDamp = 0.2
	this.YawSpeedMax = math.pi * 0.25
	this.YawAccel = this.YawSpeedMax / 0.5
	this.YawBrake = this.YawSpeedMax / 0.5
	this.YawDamp = 0.1
	this.PitchSpeedMax = math.pi * 0.1
	this.PitchAccel = this.PitchSpeedMax / 0.5
	this.PitchBrake = this.PitchSpeedMax / 0.5
	this.PitchDamp = 0.1
	this.PitchAngleBottom = math.pi * 0.1
	this.PitchAngleTop = math.pi * 0.1
	this.SpeedLimitFactor = 1.2
	this.VisualRollAngleMax = math.pi * 0.05
	this.VisualRollAngleDamping = 0.15
	this.VisualPitchAngleMax = math.pi * 0.005
	this.VisualPitchAngleDamping = 0.25
	this.VisualYawAngleMax = math.pi * 0.005
	this.VisualYawAngleDamping = 0.25
	this.VisualOffset = Vector4(0, 0, -20)
	this.CameraRollDamping = 0.25
	this.CameraPitchDamping = 0.5
	this.CameraPitchWeight = 0.9
	this.CameraRollWeight = 1
	local currentReferentialMatrix = _FFILocalFuncs[78](this.MotionID)
	local currentReferentialInvMatrix = _FFILocalFuncs[159](currentReferentialMatrix)
	local currentReferentialEuler = MATRIX_ToEulerAnglesYPR(currentReferentialMatrix)
	local lookInput = SnapInput2(INPUT_StickGet(2), 0.2)
	local moveInput = SnapInput2(INPUT_StickGet(1), 0.2)
	lookInput.y = -lookInput.y
	local inputCameraMatrix = ReferentialMatrix:Clone()
	inputCameraMatrix = _FFILocalFuncs[260]() * _FFILocalFuncs[153](inputCameraMatrix, "I", math.pi / 2)
	inputCameraMatrix = _FFILocalFuncs[153](inputCameraMatrix, "I", -math.pi / 2)
	local cameraInputMatrix = inputCameraMatrix
	local cameraInputEuler = MATRIX_ToEulerAnglesYPR(inputCameraMatrix * currentReferentialInvMatrix)
	local cameraInputInvMatrix = _FFILocalFuncs[159](cameraInputMatrix)
	local cameraToLookRange = Vector2(math.pi * 0.15, math.pi * 0.1)
	local cameraToLook = Vector2(math.min(math.max(-1, cameraInputEuler.z * 1 / cameraToLookRange.x), 1), math.min(math.max(-1, -cameraInputEuler.x * 1 / cameraToLookRange.y), 1))
	local yawInput = cameraToLook.x * lookInput.x > 0 and lookInput.x * math.max(math.abs(cameraToLook.x), 0.25) or lookInput.x * 0.25
	local pitchInput = lookInput.y
	local thrustMatrix = Matrix(currentReferentialMatrix.I, currentReferentialMatrix.J, currentReferentialMatrix.K, currentReferentialMatrix.T)
	local thrustInvMatrix = _FFILocalFuncs[159](thrustMatrix)
	local currentLinearVelocity = _FFILocalFuncs[65](this.MotionID)
	local currentLocalLinearVelocity = thrustInvMatrix * currentLinearVelocity
	local thrustRatio = math.abs(currentLocalLinearVelocity.y) / this.ForwardSpeedMax
	local currentAngularVelocity = _FFILocalFuncs[63](this.MotionID)
	local currentLocalAngularVelocity = currentReferentialInvMatrix * currentAngularVelocity
	currentAngularVelocity = -Vector4(currentLocalAngularVelocity.x, currentLocalAngularVelocity.y, currentAngularVelocity.z)
	local defaultAngularSpeedLimit = 0.1
	currentAngularVelocity.x = math.min(math.max(-this.PitchSpeedMax * this.SpeedLimitFactor, currentAngularVelocity.x), this.PitchSpeedMax * this.SpeedLimitFactor)
	currentAngularVelocity.y = math.min(math.max(-defaultAngularSpeedLimit, currentAngularVelocity.y), defaultAngularSpeedLimit)
	currentAngularVelocity.z = math.min(math.max(-this.YawSpeedMax * this.SpeedLimitFactor, currentAngularVelocity.z), this.YawSpeedMax * this.SpeedLimitFactor)
	local stabilizationRollSpeed = -currentReferentialEuler.y * 0.9 / dt
	local angularSpeedRatio = math.max(EaseOutCubic(math.min(thrustRatio * 2, 1), 0, 1, 1), 0.1)
	local targetPitchSpeed = pitchInput * this.PitchSpeedMax * angularSpeedRatio
	local newPitchSpeed = ComputeSpeed(currentAngularVelocity.x, targetPitchSpeed, this.PitchAccel, this.PitchBrake, this.PitchBrake, this.PitchDamp, dt)
	newPitchSpeed = LimitSpeed(currentReferentialEuler.x, newPitchSpeed, -this.PitchAngleTop, this.PitchAngleBottom, dt)
	local targetYawSpeed = yawInput * this.YawSpeedMax * angularSpeedRatio
	local newYawSpeed = ComputeSpeed(currentAngularVelocity.z, targetYawSpeed, this.YawAccel, this.YawBrake, this.YawBrake, this.YawDamp, dt)
	local newAngularVelocity = Vector4(newPitchSpeed, stabilizationRollSpeed, newYawSpeed)
	local expectedReferentialEuler = currentReferentialEuler + newAngularVelocity * dt
	local expectedReferentialMatrix = MATRIX_FromEulerAnglesYPR(expectedReferentialEuler)
	expectedReferentialMatrix.T = currentReferentialMatrix.T:Clone()
	newAngularVelocity = -MATRIX_ToEulerAnglesYPR(currentReferentialInvMatrix * expectedReferentialMatrix) / dt
	currentLocalLinearVelocity.x = math.min(math.max(-this.LateralSpeedMax * this.SpeedLimitFactor, currentLocalLinearVelocity.x), this.LateralSpeedMax * this.SpeedLimitFactor)
	currentLocalLinearVelocity.y = math.min(math.max(-this.BackwardSpeedMax * this.SpeedLimitFactor, currentLocalLinearVelocity.y), this.ForwardSpeedMax * this.SpeedLimitFactor)
	currentLocalLinearVelocity.z = math.min(math.max(-this.VerticalSpeedMax * this.SpeedLimitFactor, currentLocalLinearVelocity.z), this.VerticalSpeedMax * this.SpeedLimitFactor)
	local newLocalLinearVelocity = Vector4()
	local newLocalLinearAccelCursorAccel = Vector4()
	local newLocalLinearAcceltargetAccel = Vector4()
	local targetForwardSpeed = moveInput.y < 0 and moveInput.y * this.BackwardSpeedMax or moveInput.y * this.ForwardSpeedMax
	newLocalLinearVelocity.y, newLocalLinearAccelCursorAccel.y, newLocalLinearAcceltargetAccel.y = ComputeSpeed(currentLocalLinearVelocity.y, targetForwardSpeed, this.ForwardAccel, this.ForwardBrake, this.ForwardBrake, this.ForwardDamp, dt)
	newLocalLinearVelocity.x, newLocalLinearAccelCursorAccel.x, newLocalLinearAcceltargetAccel.x = ComputeSpeed(currentLocalLinearVelocity.x, moveInput.x * this.LateralSpeedMax, this.LateralAccel, this.LateralBrake, this.LateralBrake, this.LateralDamp, dt)
	newLocalLinearVelocity.z, newLocalLinearAccelCursorAccel.z, newLocalLinearAcceltargetAccel.z = ComputeSpeed(currentLocalLinearVelocity.z, 0 * this.VerticalSpeedMax, this.VerticalAccel, this.VerticalBrake, this.VerticalBrake, this.VerticalDamp, dt)
	local newLinearVelocity = thrustMatrix * newLocalLinearVelocity
	local rollCursorAccelFromYawInput = targetYawSpeed / this.YawSpeedMax
	local rollCursorAccelFromLateralInput = moveInput.x * 0.25
	local rollCursorAccel = rollCursorAccelFromYawInput + rollCursorAccelFromLateralInput
	rollCursorAccel = EaseOutCubic(math.min(math.abs(rollCursorAccel), 1), 0, 1, 1) * MATH_SignFactor(rollCursorAccel)
	local newLookRoll = DampIIR(VisualRotationOffsets[1].y, -this.VisualRollAngleMax * rollCursorAccel, this.VisualRollAngleDamping, dt)
	local yawCursorAccel = yawInput
	yawCursorAccel = EaseOutCubic(math.abs(yawCursorAccel), 0, 1, 1) * MATH_SignFactor(yawCursorAccel)
	local newLookYaw = DampIIR(VisualRotationOffsets[1].z, this.VisualYawAngleMax * yawCursorAccel, this.VisualYawAngleDamping, dt)
	local pitchCursorAccel = pitchInput
	pitchCursorAccel = EaseOutCubic(math.abs(pitchCursorAccel), 0, 1, 1) * MATH_SignFactor(pitchCursorAccel)
	local newLookPitch = DampIIR(VisualRotationOffsets[1].x, this.VisualPitchAngleMax * pitchCursorAccel, this.VisualPitchAngleDamping, dt)
	VisualRotationOffsets[1] = Vector4(newLookPitch, newLookRoll, newLookYaw)
	CameraRotationOffset = Vector4(-currentReferentialEuler.x * (1 - this.CameraPitchWeight), newLookRoll * this.CameraRollWeight, 0)
	VisualPositionOffsets[1] = this.VisualOffset
	ReferentialMatrix = currentReferentialMatrix
	VisualLocalPosition = Vector4()
	local localTargetCameraMatrix = ComputeCameraMatrixFromReferential() * currentReferentialInvMatrix
	local localCurrentCameraMatrix = CameraMatrix * currentReferentialInvMatrix
	local localTargetCameraEuler = MATRIX_ToEulerAnglesYPR(localTargetCameraMatrix)
	local localCurrentCameraEuler = MATRIX_ToEulerAnglesYPR(localCurrentCameraMatrix)
	localTargetCameraEuler.x = DampIIR(localCurrentCameraEuler.x, localTargetCameraEuler.x, this.CameraPitchDamping, dt)
	localTargetCameraEuler.y = DampIIR(localCurrentCameraEuler.y, localTargetCameraEuler.y, this.CameraRollDamping, dt)
	localTargetCameraEuler.z = DampIIR(localCurrentCameraEuler.z, 0, 0, dt)
	localTargetCameraMatrix = MATRIX_FromEulerAnglesYPR(localTargetCameraEuler)
	CameraMatrix = localTargetCameraMatrix * currentReferentialMatrix

	_EngineFuncs[286](this.SceneMediaIndex, ComputeDroneMatrixFromReferential() * 0.5)
	MOTION_SetAngularVelocityIgnoringDamp(this.MotionID, newAngularVelocity, dt)
	MOTION_SetLinearVelocityIgnoringDamp(this.MotionID, newLinearVelocity, dt)
end

function MOTION_SetAngularVelocityIgnoringDamp(motionID, velocity, dt)
	local damp = (1 - _CScript.S05230252195820251043768302349857039842514632(motionID))^dt
	local v = velocity / damp

	_CScript.S058202966575216521117465023498570398425146325(motionID, v)
end

function MOTION_SetLinearVelocityIgnoringDamp(motionID, velocity, dt)
	local damp = (1 - _CScript.S0534034319627637748006770234985703984251463(motionID))^dt
	local v = velocity / damp

	_CScript.S06021366987231127570825502349857039842514632(motionID, v)
end

function ComputeDroneMatrixFromReferential()
	local referentialEuler = MATRIX_ToEulerAnglesYPR(ReferentialMatrix)

	for _, v in pairs(VisualRotationOffsets) do
		referentialEuler = referentialEuler + v
	end

	local droneMatrix = MATRIX_FromEulerAnglesYPR(referentialEuler)
	droneMatrix.T = ReferentialMatrix.T:Clone()
	local translationMatrix = _FFILocalFuncs[156](ReferentialMatrix, CameraMatrix, 0.3)

	for _, v in pairs(VisualPositionOffsets) do
		droneMatrix.T = droneMatrix.T + translationMatrix * v
	end

	return droneMatrix
end

function ComputeCameraMatrixFromReferential()
	local cameraEuler = MATRIX_ToEulerAnglesYPR(ReferentialMatrix)
	cameraEuler = cameraEuler + CameraRotationOffset
	local cameraMatrix = MATRIX_FromEulerAnglesYPR(cameraEuler)
	cameraMatrix.T = ReferentialMatrix.T

	return cameraMatrix
end

function CameraUpdate()
	if not IsControlled then
		return
	end

	local cameraMatrix = CameraMatrix:Clone()

	_FFILocalFuncs[153](cameraMatrix, "I", math.pi / 2)
	_EngineFuncs[359](CAMERALUA, "SetGameCamMat", cameraMatrix)
end

function UpdateDisplayAI()
	CameraUpdate()
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) / (factor + dt)
end
