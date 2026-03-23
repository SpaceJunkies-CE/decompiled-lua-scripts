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

local INPUTSLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\INPUTS.LUA")
local Virtual_INPUTSLUA = {
	INPUTSLUA
}
local VirutC = 0

function DO_ONCE()
	for i = 1, 7 do
		local NewVirt = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\INPUTS[" .. tostring(i) .. "].LUA")
		Virtual_INPUTSLUA[#Virtual_INPUTSLUA + 1] = NewVirt
	end
end

function INPUT_SetVirtualChannel(VirutC)
	VirutC = VirutC or -1

	_FFILocalFuncs[171](VirutC)

	if DO_ONCE then
		DO_ONCE()

		DO_ONCE = nil
	end

	INPUTSLUA = Virtual_INPUTSLUA[VirutC + 1]

	if OnInputChannelChange then
		OnInputChannelChange()
	end
end

function INPUT_IsNoVR()
	return _CScript.S0006146701233222143203790234985703984() == 1
end

function INPUT_IsVR()
	return _CScript.S0006146701233222143203790234985703984() ~= 1
end

function INPUT_IsPadMode()
	return _EngineFuncs[352](INPUTSLUA, 40)
end

function INPUT_IsCursorMode()
	return _EngineFuncs[352](INPUTSLUA, 41)
end

function INPUT_IsInputTouched()
	return _EngineFuncs[352](INPUTSLUA, 44)
end

local DefaultToPad = true

function INPUT_SetDefaultToPad(padEnabled)
	DefaultToPad = padEnabled
end

function INPUT_StickGet(stick, ignorePressed)
	if INPUT_IsPadMode() then
		return _CScript.S03420257366697747288966602349857(stick - 1)
	end

	if _EngineFuncs[352](INPUTSLUA, stick + 12) then
		return _EngineFuncs[352](INPUTSLUA, stick + 36)
	end

	if DefaultToPad then
		return _CScript.S03420257366697747288966602349857(stick - 1)
	end

	return Vector2(0, 0)
end

function INPUT_EnableRumble(enable)
	_EngineFuncs[359](INPUTSLUA, "INPUT_EnableRumble", enable)
end

function INPUT_ForceGrab(tracker)
	_EngineFuncs[356](INPUTSLUA, "INPUT_ForceGrab", tracker)
end

function INPUT_ForceNoGrab(tracker)
	_EngineFuncs[356](INPUTSLUA, "INPUT_ForceNoGrab", tracker)
end

function INPUT_ForceTrig(tracker)
	_EngineFuncs[356](INPUTSLUA, "INPUT_ForceTrig", tracker)
end

function INPUT_ForceNoTrig(tracker)
	_EngineFuncs[356](INPUTSLUA, "INPUT_ForceNoTrig", tracker)
end

function INPUT_ForceJustTrig(tracker)
	_EngineFuncs[356](INPUTSLUA, "INPUT_ForceJustTrig", tracker)
end

function INPUT_RumbleSet(stick, magnitude, duration, freq)
	duration = duration or 0
	freq = freq or 1

	_EngineFuncs[356](INPUTSLUA, "INPUT_RumbleSet", stick, magnitude, duration, freq)
end

function INPUT_RumbleSetPadPS4(magnitude, duration, freq)
	duration = duration or 0
	freq = freq or 1

	_EngineFuncs[356](INPUTSLUA, "INPUT_RumbleSetPadPS4", magnitude, duration, freq)
end

function INPUT_HasVRControllers()
	return _EngineFuncs[352](INPUTSLUA, 13) or _EngineFuncs[352](INPUTSLUA, 14)
end

function INPUT_HasBothVRControllers()
	return _EngineFuncs[352](INPUTSLUA, 13) and _EngineFuncs[352](INPUTSLUA, 14)
end

function INPUT_IsButtonPressed(tracker, button, inputParams)
	if inputParams and button == 8 then
		if inputParams.ForceJustTrig or inputParams.ForceTrig then
			return true
		elseif inputParams.IgnoreTrigger then
			return false
		end
	end

	local ButtonState = _EngineFuncs[352](INPUTSLUA, tracker + 3)

	return bit.band(ButtonState, button) ~= 0
end

function INPUT_IsButtonJustPressed(tracker, button, inputParams)
	if inputParams and button == 8 then
		if inputParams.ForceJustTrig then
			return true
		elseif inputParams.IgnoreTrigger then
			return false
		end
	end

	return bit.band(_EngineFuncs[352](INPUTSLUA, tracker + 3), button) ~= 0 and bit.band(_EngineFuncs[352](INPUTSLUA, tracker + 6), button) == 0
end

function INPUT_IsButtonReleased(tracker, button)
	local ButtonState = _EngineFuncs[352](INPUTSLUA, tracker + 3)

	return bit.band(ButtonState, button) == 0
end

function INPUT_IsButtonJustReleased(tracker, button)
	return bit.band(_EngineFuncs[352](INPUTSLUA, tracker + 3), button) == 0 and bit.band(_EngineFuncs[352](INPUTSLUA, tracker + 6), button) ~= 0
end

function INPUT_IsButtonTouched(tracker, button)
	local TouchState = _EngineFuncs[352](INPUTSLUA, tracker + 15)

	return bit.band(TouchState, button) == 0
end

function INPUT_DisplayController(tracker, alpha, ghostColor, model, camera, extraModels)
	_EngineFuncs[359](INPUTSLUA, "INPUT_DisplayController", tracker, alpha, ghostColor, model, camera, extraModels)
end

function INPUT_GetMatrix(tracker)
	if _EngineFuncs[352](INPUTSLUA, tracker + 12) then
		return _EngineFuncs[352](INPUTSLUA, tracker + 18)
	else
		return nil
	end
end

function INPUT_GetVelocity(tracker)
	if _EngineFuncs[352](INPUTSLUA, tracker + 12) then
		return _EngineFuncs[352](INPUTSLUA, tracker + 21)
	else
		return Vector4()
	end
end

function INPUT_GetTrigger(tracker, inputParams)
	if inputParams then
		if inputParams.ForceJustTrig or inputParams.ForceTrig then
			return 1
		elseif inputParams.IgnoreTrigger then
			return 0
		end
	end

	return _EngineFuncs[352](INPUTSLUA, tracker + 9)
end

function INPUT_IsTracked(tracker)
	return _EngineFuncs[352](INPUTSLUA, tracker + 12)
end

function INPUT_IsControllerInHand(tracker)
	return _EngineFuncs[352](INPUTSLUA, tracker + 30)
end

function INPUT_IsControllerTracked(tracker)
	return _EngineFuncs[352](INPUTSLUA, tracker + 24)
end

function INPUT_IsAtReasonableDistance(tracker)
	return _EngineFuncs[352](INPUTSLUA, tracker + 27)
end

function INPUT_IsTrackPad(stick)
	return _EngineFuncs[352](INPUTSLUA, stick + 33)
end

function INPUT_IsShittyGrab()
	return _EngineFuncs[352](INPUTSLUA, 2)
end

function INPUT_CheckShittyGrab(device)
	return _EngineFuncs[359](INPUTSLUA, "CheckShittyGrab", device)
end

function INPUT_IsBigController()
	return _EngineFuncs[352](INPUTSLUA, 1)
end

function INPUT_IsControllerManipulated(tracker)
	if _EngineFuncs[352](INPUTSLUA, tracker + 24) and _EngineFuncs[352](INPUTSLUA, tracker + 6) ~= _EngineFuncs[352](INPUTSLUA, tracker + 3) then
		return true
	end

	return false
end

function INPUT_RudderIsPresent()
	return _EngineFuncs[352](INPUTSLUA, 43)
end

function INPUT_SetRudderIsPresent(val)
	_EngineFuncs[353](INPUTSLUA, 43, val)
end

function INPUT_RudderIsCalibrated()
	return not _EngineFuncs[352](INPUTSLUA, 42)
end

function INPUT_SetRudderIsCalibrated(val)
	_EngineFuncs[353](INPUTSLUA, 42, not val)
end

function INPUT_RudderNeedCalibration()
	if _EngineFuncs[352](INPUTSLUA, 43) then
		return _EngineFuncs[352](INPUTSLUA, 42)
	end

	return false
end

function INPUT_KeyboardMouse_GetInfos()
	return _EngineFuncs[357](INPUTSLUA, "INPUT_KeyboardMouse_Infos")
end

function INPUT_KeyboardMouse_SetInput(_index, _type, _keycode, _mousebutton)
	return _EngineFuncs[357](INPUTSLUA, "INPUT_KeyboardMouse_SetInput", _index, _type, _keycode, _mousebutton)
end

function INPUT_KeyboardMouse_GetInput(_index)
	return _EngineFuncs[357](INPUTSLUA, "INPUT_KeyboardMouse_GetInput", _index)
end

function INPUT_KeyboardMouse_GetInputText(_input)
	return _EngineFuncs[357](INPUTSLUA, "INPUT_KeyboardMouse_GetInputText", _input)
end

function INPUT_KeyboardMouse_SetDefault(_index)
	return _EngineFuncs[357](INPUTSLUA, "INPUT_KeyboardMouse_SetDefault", _index)
end

function INPUT_GetPressedInput()
	return _EngineFuncs[357](INPUTSLUA, "INPUT_GetPressedInput")
end

function INPUT_GetCursorAngles()
	return _EngineFuncs[357](INPUTSLUA, "INPUT_GetCursorAngles")
end

function INPUT_GetCursorDeltaAngles()
	return _EngineFuncs[357](INPUTSLUA, "INPUT_GetCursorDeltaAngles")
end

function INPUT_GetCursorDir(cameraMatrix)
	local angles = _EngineFuncs[357](INPUTSLUA, "INPUT_GetCursorAngles")
	local dir = Vector4(0, 0, 1)
	local dirYaw = _FFILocalFuncs[131](_FFILocalFuncs[139](Vector4(0, -angles.x)), dir)
	local dirPitch = _FFILocalFuncs[131](_FFILocalFuncs[139](Vector4(angles.y)), dir)
	dirPitch = dirPitch * dirYaw.z / dirPitch.z
	dir = Vector4(dirYaw.x, dirPitch.y, dirPitch.z)
	dir = cameraMatrix * dir

	return dir
end

function INPUT_UTILS_ProcessStickDirJustPressed(stickDir, workTable, repeatInput, minDelay)
	if not workTable.IsWaitingForReleaseHorizontal then
		workTable.IsWaitingForReleaseHorizontal = {
			Sign = 0
		}
	end

	if not workTable.IsWaitingForReleaseVertical then
		workTable.IsWaitingForReleaseVertical = {
			Sign = 0
		}
	end

	local justPressedStickDir = Vector2()
	local isWaitingForReleaseHorizontal = workTable.IsWaitingForReleaseHorizontal

	if isWaitingForReleaseHorizontal.Sign ~= 0 then
		if isWaitingForReleaseHorizontal.Sign < 0 then
			if stickDir.x > -0.4 then
				isWaitingForReleaseHorizontal.Sign = 0
			end
		elseif stickDir.x < 0.4 then
			isWaitingForReleaseHorizontal.Sign = 0
		end

		if isWaitingForReleaseHorizontal.Sign == 0 then
			isWaitingForReleaseHorizontal.RepeatDelay = nil
		elseif repeatInput and isWaitingForReleaseHorizontal.RepeatDelay < _CScript.S09231836102136961342571202349857039() - isWaitingForReleaseHorizontal.Timestamp then
			justPressedStickDir.x = isWaitingForReleaseHorizontal.Sign
			isWaitingForReleaseHorizontal.Timestamp = _CScript.S09231836102136961342571202349857039()
			isWaitingForReleaseHorizontal.RepeatDelay = math.max(isWaitingForReleaseHorizontal.RepeatDelay - 100, 100)
		end
	elseif not minDelay or not isWaitingForReleaseHorizontal.Timestamp or minDelay < _CScript.S09231836102136961342571202349857039() - isWaitingForReleaseHorizontal.Timestamp then
		if stickDir.x > 0.5 then
			justPressedStickDir.x = 1
		elseif stickDir.x < -0.5 then
			justPressedStickDir.x = -1
		end

		if justPressedStickDir.x ~= 0 then
			isWaitingForReleaseHorizontal.Sign = justPressedStickDir.x
			isWaitingForReleaseHorizontal.Timestamp = _CScript.S09231836102136961342571202349857039()
			isWaitingForReleaseHorizontal.RepeatDelay = 500
		end
	end

	local isWaitingForReleaseVertical = workTable.IsWaitingForReleaseVertical

	if isWaitingForReleaseVertical.Sign ~= 0 then
		if isWaitingForReleaseVertical.Sign < 0 then
			if stickDir.y > -0.4 then
				isWaitingForReleaseVertical.Sign = 0
			end
		elseif stickDir.y < 0.4 then
			isWaitingForReleaseVertical.Sign = 0
		end

		if isWaitingForReleaseVertical.Sign == 0 then
			isWaitingForReleaseVertical.RepeatDelay = nil
		elseif repeatInput and isWaitingForReleaseVertical.RepeatDelay < _CScript.S09231836102136961342571202349857039() - isWaitingForReleaseVertical.Timestamp then
			justPressedStickDir.y = isWaitingForReleaseVertical.Sign
			isWaitingForReleaseVertical.Timestamp = _CScript.S09231836102136961342571202349857039()
			isWaitingForReleaseVertical.RepeatDelay = math.max(isWaitingForReleaseVertical.RepeatDelay - 100, 100)
		end
	elseif not minDelay or not isWaitingForReleaseVertical.Timestamp or minDelay < _CScript.S09231836102136961342571202349857039() - isWaitingForReleaseVertical.Timestamp then
		if stickDir.y > 0.5 then
			justPressedStickDir.y = 1
		elseif stickDir.y < -0.5 then
			justPressedStickDir.y = -1
		end

		if justPressedStickDir.y ~= 0 then
			isWaitingForReleaseVertical.Sign = justPressedStickDir.y
			isWaitingForReleaseVertical.Timestamp = _CScript.S09231836102136961342571202349857039()
			isWaitingForReleaseVertical.RepeatDelay = 500
		end
	end

	return justPressedStickDir
end

function INPUT_UTILS_ProcessStickJustPressed(stick, workTable, repeatInput, minDelay)
	return INPUT_UTILS_ProcessStickDirJustPressed(INPUT_StickGet(stick), workTable, repeatInput, minDelay)
end

function INPUT_UTILS_ProcessDeadZone(input, deadZone, maxZone)
	maxZone = maxZone or 1
	input = math.min(math.max(-maxZone, input), maxZone)

	if input < -deadZone then
		input = (input + deadZone) / (maxZone - deadZone) * maxZone
	elseif deadZone < input then
		input = (input - deadZone) / (maxZone - deadZone) * maxZone
	else
		input = 0
	end

	return input
end

function INPUT_UTILS_ProcessDeadZone2(input, deadZone, maxZone)
	input = Vector2(INPUT_UTILS_ProcessDeadZone(input.x, deadZone, maxZone), INPUT_UTILS_ProcessDeadZone(input.y, deadZone, maxZone))

	return input
end

function INPUT_UTILS_MergeSticks(stickA, stickB, stickC)
	local stick = Vector2()
	local count = Vector2()

	if stickA then
		stickA = INPUT_UTILS_ProcessDeadZone2(stickA, 0.07)

		if stickA.x ~= 0 then
			stick.x = stick.x + stickA.x
			count.x = count.x + 1
		end

		if stickA.y ~= 0 then
			stick.y = stick.y + stickA.y
			count.y = count.y + 1
		end
	end

	if stickB then
		stickB = INPUT_UTILS_ProcessDeadZone2(stickB, 0.07)

		if stickB.x ~= 0 then
			stick.x = stick.x + stickB.x
			count.x = count.x + 1
		end

		if stickB.y ~= 0 then
			stick.y = stick.y + stickB.y
			count.y = count.y + 1
		end
	end

	if stickC then
		stickC = INPUT_UTILS_ProcessDeadZone2(stickC, 0.07)

		if stickC.x ~= 0 then
			stick.x = stick.x + stickC.x
			count.x = count.x + 1
		end

		if stickC.y ~= 0 then
			stick.y = stick.y + stickC.y
			count.y = count.y + 1
		end
	end

	if count.x > 1 then
		stick.x = stick.x / count.x
	end

	if count.y > 1 then
		stick.y = stick.y / count.y
	end

	return stick
end

function INPUT_GetDPadAsStick()
	local stick = Vector2()

	if INPUT_IsButtonPressed(3, 2) then
		stick.y = -1
	elseif INPUT_IsButtonPressed(3, 1) then
		stick.y = 1
	end

	if INPUT_IsButtonPressed(3, 4) then
		stick.x = -1
	elseif INPUT_IsButtonPressed(3, 8) then
		stick.x = 1
	end

	return stick
end
