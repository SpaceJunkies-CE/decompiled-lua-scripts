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

local function IncludeLib(LibName)
	local varName = "Lib" .. LibName
	local lib = _G[varName]

	if lib == nil then
		_G[varName] = false
		lib = dofile(string.format(".\\LUA\\EDITOR\\EDITOR_%s.LUA", LibName))
		_G[varName] = lib
	elseif lib == false then
		error("Cyclic inclusion in editor libs")
	end

	return lib
end

dofile(".\\LUA\\INPUTS_HEADER.LUA")

local World = IncludeLib("WORLD")
local CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")

local function UpdateHand(hand, cameraMat, deltaTime)
	local controllerMatrix = INPUT_GetMatrix(hand.Index)
	hand.Connected = controllerMatrix ~= nil

	if not hand.Connected then
		return
	end

	if controllerMatrix then
		local offset = (hand.RenderSettings.AnchorOffset or Vector4(-4, 4, -1)) * 1
		offset.w = 1

		if hand.Index == 2 then
			offset.x = -offset.x
		end

		controllerMatrix.T = controllerMatrix * offset
	end

	hand.LocalTransform = controllerMatrix
	hand.Transform = controllerMatrix * cameraMat * 1 / World.Scale
	local lastVelocity = hand.Velocity or Vector4()
	local lastAcceleration = hand.Acceleration or Vector4()
	hand.Velocity = INPUT_GetVelocity(hand.Index)
	hand.Acceleration = (hand.Velocity - lastVelocity) / deltaTime
	hand.Jerk = (hand.Acceleration - lastAcceleration):Norm() / deltaTime
	local lastStick = hand.Stick or Vector2()
	hand.Stick = INPUT_StickGet(hand.Index)
	hand.StickJustMove = lastStick:Norm() < 0.5 and hand.Stick:Norm() >= 0.5
end

local Camera = {}

local function Update(hands, deltaTime)
	local cameraProxy = _EngineFuncs[354](CameraLua)
	Camera.LocalToGlobal = cameraProxy.CameraMat
	Camera.LocalTransform = cameraProxy.HeadtoCameraMat
	Camera.Transform = cameraProxy.HeadtoCameraMat * cameraProxy.CameraMat

	for i = 1, 2 do
		UpdateHand(hands[i], cameraProxy.CameraMat, deltaTime)
	end
end

local function IsButtonPressed(hand, button)
	return INPUT_IsButtonPressed(hand.Index, button)
end

local function IsButtonJustPressed(hand, button)
	if not hand then
		return false
	end

	return INPUT_IsButtonJustPressed(hand.Index, button)
end

local function Rumble(hand, magnitude, duration)
	return INPUT_RumbleSet(hand.Index, magnitude, duration)
end

local function HasStickJustMoved(hand, dir)
	return hand.StickJustMove and hand.Stick:Normalize(true) * dir:Normalize(true) > 0.70710678
end

return {
	Update = Update,
	IsButtonPressed = IsButtonPressed,
	IsButtonJustPressed = IsButtonJustPressed,
	HasStickJustMoved = HasStickJustMoved,
	Rumble = Rumble,
	Camera = Camera
}
