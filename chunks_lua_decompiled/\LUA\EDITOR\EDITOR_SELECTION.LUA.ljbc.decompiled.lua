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

local Utils = IncludeLib("UTILS")
local Input = IncludeLib("INPUT")
local Menu = IncludeLib("MENU")
local Command = IncludeLib("COMMAND")
local Scene = IncludeLib("SCENE")
local World = IncludeLib("WORLD")
local Render = IncludeLib("RENDER")

local function Align(sceneList, refMatrix)
	local undoCommand = Command.MakeRestoreTransform(sceneList)
	local alignedMatrix = refMatrix:Clone()
	alignedMatrix = Utils.SnapMatrixToAxis(alignedMatrix, Vector4(1, 0, 0, 0), 0.7071, refMatrix.T)
	alignedMatrix = Utils.SnapMatrixToAxis(alignedMatrix, Vector4(0, 1, 0, 0), 0.7071, refMatrix.T)
	alignedMatrix = Utils.SnapMatrixToAxis(alignedMatrix, Vector4(0, 0, 1, 0), 0.7071, refMatrix.T)
	local globalToRef = _FFILocalFuncs[159](refMatrix)
	local transform = globalToRef * alignedMatrix

	for _, scene in ipairs(sceneList) do
		local newTransform = scene.Matrix * transform

		Scene.Move(scene, newTransform)
	end

	Command.PushUndo(undoCommand)
end

local function ResetScale(sceneList)
	local undoCommand = Command.MakeRestoreTransform(sceneList)

	for _, scene in ipairs(sceneList) do
		local newTransform = _FFILocalFuncs[120](scene.Matrix, _FFILocalFuncs[203]())

		Scene.Move(scene, newTransform)
	end

	Command.PushUndo(undoCommand)
end

local selectionFSM = {}

local function MatrixAxisHelperPick(matrix, handPos)
	local helperMat = matrix * 0.5 * World.HelperScale
	local localHand = handPos * _FFILocalFuncs[159](helperMat)
	local absLocalHand = _FFILocalFuncs[206](localHand)

	if _CScript.S0993150753276578927074420234985(absLocalHand, absLocalHand) < 4 then
		return 0
	end

	if math.max(localHand.x, localHand.y, localHand.z) > 23 then
		return 7
	end

	if math.min(localHand.x, localHand.y, localHand.z) < -3 then
		return 7
	end

	local sortedAxis = {
		{
			Flag = 1,
			Value = absLocalHand.x
		},
		{
			Flag = 2,
			Value = absLocalHand.y
		},
		{
			Flag = 4,
			Value = absLocalHand.z
		}
	}

	table.sort(sortedAxis, function (a, b)
		return b.Value < a.Value
	end)

	local detectedLocks = nil

	if sortedAxis[2].Value < 3 then
		detectedLocks = bit.bor(sortedAxis[2].Flag, sortedAxis[3].Flag)
	else
		detectedLocks = sortedAxis[3].Flag
	end

	return detectedLocks
end

local function MatrixAxisHelperDraw(matrix, lockFlags, arrow)
	local scale = World.HelperScale
	local thickness = 0.05 * scale
	local center = matrix.T
	local helperMat = matrix * 0.5 * scale
	local helperMatNoScale = helperMat

	if not arrow then
		helperMatNoScale = _FFILocalFuncs[120](matrix, _FFILocalFuncs[203]())
		helperMatNoScale = helperMatNoScale * 0.5 * scale
	end

	local color = lockFlags == 1 and Vector4(1, 1, 0, 1) * 0.8 or Vector4(1, 0, 0, 1) * 0.5
	local planeMat = helperMatNoScale * 10

	_FFILocalFuncs[153](planeMat, "J", -math.pi / 2)
	Render.DrawTriangle(planeMat, color)

	color = lockFlags == 6 and Vector4(1, 1, 0, 1) or Vector4(1, 0, 0, 1)
	local endPoint = center + helperMat.I * 20

	Render.DrawLine(center + helperMat.I * 2, endPoint, thickness, color)

	if arrow then
		Render.DrawCone(endPoint, matrix.I * scale, scale, color)
	else
		Render.DrawSphere(Utils.Sphere(endPoint, 0.5 * scale * 2), color)
	end

	color = lockFlags == 2 and Vector4(1, 1, 0, 1) * 0.8 or Vector4(0, 1, 0, 1) * 0.5
	planeMat = helperMatNoScale * 10

	_FFILocalFuncs[153](planeMat, "I", math.pi / 2)
	Render.DrawTriangle(planeMat, color)

	color = lockFlags == 5 and Vector4(1, 1, 0, 1) or Vector4(0, 1, 0, 1)
	endPoint = center + helperMat.J * 20

	Render.DrawLine(center + helperMat.J * 2, endPoint, thickness, color)

	if arrow then
		Render.DrawCone(endPoint, matrix.J * scale, scale, color)
	else
		Render.DrawSphere(Utils.Sphere(endPoint, 0.5 * scale * 2), color)
	end

	color = lockFlags == 4 and Vector4(1, 1, 0, 1) * 0.8 or Vector4(0, 0, 1, 1) * 0.5
	planeMat = helperMatNoScale * 10

	Render.DrawTriangle(planeMat, color)

	color = lockFlags == 3 and Vector4(1, 1, 0, 1) or Vector4(0, 0, 1, 1)
	endPoint = center + helperMat.K * 20

	Render.DrawLine(center + helperMat.K * 2, endPoint, thickness, color)

	if arrow then
		Render.DrawCone(endPoint, matrix.K * scale, scale, color)
	else
		Render.DrawSphere(Utils.Sphere(endPoint, 0.5 * scale * 2), color)
	end

	color = lockFlags == 0 and Vector4(1, 1, 0, 1) or Vector4(1, 1, 1, 1) * 0.5

	Render.DrawSphere(Utils.Sphere(helperMat.T, 0.5 * scale * 2), color)
end

local function GetPositionHelperLocks(matrix, handPos)
	local helperMat = matrix * 0.5 * World.HelperScale
	local detectedLocks = nil
	local helperLocalHand = handPos * _FFILocalFuncs[159](helperMat)
	local absLocalHand = _FFILocalFuncs[206](helperLocalHand)

	if absLocalHand.x < 1 and absLocalHand.y < 1 and absLocalHand.z < 1 then
		return 0
	end

	if helperLocalHand.x < -3 or helperLocalHand.x > 20 or helperLocalHand.y < -3 or helperLocalHand.y > 20 or helperLocalHand.z < -3 or helperLocalHand.z > 20 then
		return 7
	end

	local sortedAxis = {
		{
			Axis = "I",
			Value = absLocalHand.x
		},
		{
			Axis = "J",
			Value = absLocalHand.y
		},
		{
			Axis = "K",
			Value = absLocalHand.z
		}
	}

	table.sort(sortedAxis, function (a, b)
		return b.Value < a.Value
	end)

	local lowAxis = sortedAxis[3].Axis

	if lowAxis == "I" then
		detectedLocks = 1
	elseif lowAxis == "J" then
		detectedLocks = 2
	else
		detectedLocks = 4
	end

	if helperLocalHand.x > 5 or helperLocalHand.y > 5 or helperLocalHand.z > 5 then
		local midAxis = sortedAxis[2].Axis

		if midAxis == "I" then
			detectedLocks = bit.bor(detectedLocks, 1)
		elseif midAxis == "J" then
			detectedLocks = bit.bor(detectedLocks, 2)
		else
			detectedLocks = bit.bor(detectedLocks, 4)
		end
	end

	return detectedLocks
end

local function DrawPositionHelper(matrix, lockFlags)
	local scale = World.HelperScale
	local thickness = 0.05 * scale
	local center = matrix.T
	local helperMat = matrix * 0.5 * scale
	local color = nil

	if lockFlags == 0 then
		Render.DrawCube(helperMat, Vector4(1, 1, 0, 1))
	else
		Render.DrawCube(helperMat, Vector4(1, 1, 1, 1) * 0.5)
	end

	color = Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(1, 0, 0, 1), lockFlags == 0 or bit.band(lockFlags, 1) ~= 0)
	local endPoint = center + helperMat.I * 20
	local planePoint = center + helperMat.I * 5

	Render.DrawLine(planePoint, planePoint + helperMat.J * 5, thickness, Utils.ColorSelect(color, Vector4(1, 0, 0, 1), bit.band(lockFlags, 2) ~= 0))
	Render.DrawLine(planePoint, planePoint + helperMat.K * 5, thickness, Utils.ColorSelect(color, Vector4(1, 0, 0, 1), bit.band(lockFlags, 4) ~= 0))
	Render.DrawLine(center + helperMat.I * 3, endPoint, thickness, color)
	Render.DrawCone(endPoint, matrix.I * scale, scale, color)

	color = Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 1, 0, 1), lockFlags == 0 or bit.band(lockFlags, 2) ~= 0)
	endPoint = center + helperMat.J * 20
	planePoint = center + helperMat.J * 5

	Render.DrawLine(planePoint, planePoint + helperMat.I * 5, thickness, Utils.ColorSelect(color, Vector4(0, 1, 0, 1), bit.band(lockFlags, 1) ~= 0))
	Render.DrawLine(planePoint, planePoint + helperMat.K * 5, thickness, Utils.ColorSelect(color, Vector4(0, 1, 0, 1), bit.band(lockFlags, 4) ~= 0))
	Render.DrawLine(center + helperMat.J * 3, endPoint, thickness, color)
	Render.DrawCone(endPoint, matrix.J * scale, scale, color)

	color = Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 0, 1, 1), lockFlags == 0 or bit.band(lockFlags, 4) ~= 0)
	endPoint = center + helperMat.K * 20
	planePoint = center + helperMat.K * 5

	Render.DrawLine(planePoint, planePoint + helperMat.I * 5, thickness, Utils.ColorSelect(color, Vector4(0, 0, 1, 1), bit.band(lockFlags, 1) ~= 0))
	Render.DrawLine(planePoint, planePoint + helperMat.J * 5, thickness, Utils.ColorSelect(color, Vector4(0, 0, 1, 1), bit.band(lockFlags, 2) ~= 0))
	Render.DrawLine(center + helperMat.K * 3, endPoint, thickness, color)
	Render.DrawCone(endPoint, matrix.K * scale, scale, color)
end

local function GetScaleHelperLocks(matrix, handPos)
	local norm = Input.Camera.Transform.T - matrix.T

	norm:Normalize()

	local helperMat = matrix * 0.5 * World.HelperScale

	if norm * matrix.I < 0 then
		helperMat.I = -helperMat.I
	end

	if norm * matrix.J < 0 then
		helperMat.J = -helperMat.J
	end

	if norm * matrix.K < 0 then
		helperMat.K = -helperMat.K
	end

	local centerToHand = handPos - matrix.T
	local helperLocalHand = handPos * _FFILocalFuncs[159](helperMat)

	if helperLocalHand.x < 0 or helperLocalHand.x > 20 or helperLocalHand.y < 0 or helperLocalHand.y > 20 or helperLocalHand.z < 0 or helperLocalHand.z > 20 then
		return 7
	end

	local manahttanDist = helperLocalHand.x + helperLocalHand.y + helperLocalHand.z

	if manahttanDist < 10 then
		return 0
	end

	local detectedLocks = nil
	local sortedAxis = {
		{
			Axis = "I",
			Value = helperLocalHand.x
		},
		{
			Axis = "J",
			Value = helperLocalHand.y
		},
		{
			Axis = "K",
			Value = helperLocalHand.z
		}
	}

	table.sort(sortedAxis, function (a, b)
		return b.Value < a.Value
	end)

	local lowAxis = sortedAxis[3].Axis

	if lowAxis == "I" then
		detectedLocks = 1
	elseif lowAxis == "J" then
		detectedLocks = 2
	else
		detectedLocks = 4
	end

	if manahttanDist > 15 then
		local midAxis = sortedAxis[2].Axis

		if midAxis == "I" then
			detectedLocks = bit.bor(detectedLocks, 1)
		elseif midAxis == "J" then
			detectedLocks = bit.bor(detectedLocks, 2)
		else
			detectedLocks = bit.bor(detectedLocks, 4)
		end
	end

	return detectedLocks
end

local function DrawScaleHelper(matrix, lockFlags)
	local scale = World.HelperScale
	local thickness = 0.05 * scale
	local center = matrix.T
	local norm = Input.Camera.Transform.T - matrix.T

	norm:Normalize()

	local helperMat = matrix * 0.5 * scale

	if norm * matrix.I < 0 then
		helperMat.I = -helperMat.I
	end

	if norm * matrix.J < 0 then
		helperMat.J = -helperMat.J
	end

	if norm * matrix.K < 0 then
		helperMat.K = -helperMat.K
	end

	local color = nil
	color = Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(1, 0, 0, 1), bit.band(lockFlags, 1) ~= 0)
	local endPoint = center + helperMat.I * 20
	local planePoint = center + helperMat.I * 15
	local fullPoint = center + helperMat.I * 10

	Render.DrawLine(fullPoint, center + (helperMat.I + helperMat.J) * 0.5 * 10, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(1, 0, 0, 1), lockFlags ~= 4 and lockFlags ~= 0))
	Render.DrawLine(fullPoint, center + (helperMat.I + helperMat.K) * 0.5 * 10, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(1, 0, 0, 1), lockFlags ~= 2 and lockFlags ~= 0))
	Render.DrawLine(planePoint, center + (helperMat.I + helperMat.J) * 0.5 * 15, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(1, 0, 0, 1), lockFlags ~= 4))
	Render.DrawLine(planePoint, center + (helperMat.I + helperMat.K) * 0.5 * 15, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(1, 0, 0, 1), lockFlags ~= 2))
	Render.DrawLine(center, fullPoint, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(1, 0, 0, 1), bit.band(lockFlags, 1) ~= 0))
	Render.DrawLine(fullPoint, endPoint, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(1, 0, 0, 1), lockFlags == 0 or bit.band(lockFlags, 1) ~= 0))

	color = Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 1, 0, 1), bit.band(lockFlags, 2) ~= 0)
	endPoint = center + helperMat.J * 20
	planePoint = center + helperMat.J * 15
	fullPoint = center + helperMat.J * 10

	Render.DrawLine(fullPoint, center + (helperMat.J + helperMat.I) * 0.5 * 10, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 1, 0, 1), lockFlags ~= 4 and lockFlags ~= 0))
	Render.DrawLine(fullPoint, center + (helperMat.J + helperMat.K) * 0.5 * 10, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 1, 0, 1), lockFlags ~= 1 and lockFlags ~= 0))
	Render.DrawLine(planePoint, center + (helperMat.J + helperMat.I) * 0.5 * 15, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 1, 0, 1), lockFlags ~= 4))
	Render.DrawLine(planePoint, center + (helperMat.J + helperMat.K) * 0.5 * 15, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 1, 0, 1), lockFlags ~= 1))
	Render.DrawLine(center, fullPoint, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 1, 0, 1), bit.band(lockFlags, 2) ~= 0))
	Render.DrawLine(fullPoint, endPoint, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 1, 0, 1), lockFlags == 0 or bit.band(lockFlags, 2) ~= 0))

	color = Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 0, 1, 1), bit.band(lockFlags, 4) ~= 0)
	endPoint = center + helperMat.K * 20
	planePoint = center + helperMat.K * 15
	fullPoint = center + helperMat.K * 10

	Render.DrawLine(fullPoint, center + (helperMat.K + helperMat.I) * 0.5 * 10, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 0, 1, 1), lockFlags ~= 2 and lockFlags ~= 0))
	Render.DrawLine(fullPoint, center + (helperMat.K + helperMat.J) * 0.5 * 10, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 0, 1, 1), lockFlags ~= 1 and lockFlags ~= 0))
	Render.DrawLine(planePoint, center + (helperMat.K + helperMat.I) * 0.5 * 15, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 0, 1, 1), lockFlags ~= 2))
	Render.DrawLine(planePoint, center + (helperMat.K + helperMat.J) * 0.5 * 15, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 0, 1, 1), lockFlags ~= 1))
	Render.DrawLine(center, fullPoint, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 0, 1, 1), bit.band(lockFlags, 4) ~= 0))
	Render.DrawLine(fullPoint, endPoint, thickness, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 0, 1, 1), lockFlags == 0 or bit.band(lockFlags, 4) ~= 0))
end

local function GetRotationHelperLocks(matrix, handPos)
	local scale = World.HelperScale
	local helperMat = matrix * scale
	local helperToHand = (handPos - matrix.T) / scale
	local distToHelper = helperToHand:Norm()

	if distToHelper < 1 then
		return bit.bor(7, 8)
	end

	if distToHelper < 11 and distToHelper > 8 then
		local sortedAxis = {
			{
				Axis = "I",
				Value = math.abs(helperToHand * helperMat.I)
			},
			{
				Axis = "J",
				Value = math.abs(helperToHand * helperMat.J)
			},
			{
				Axis = "K",
				Value = math.abs(helperToHand * helperMat.K)
			}
		}

		table.sort(sortedAxis, function (a, b)
			return b.Value < a.Value
		end)

		local lowAxis = sortedAxis[3].Axis

		if lowAxis == "I" then
			return bit.bor(2, 4)
		elseif lowAxis == "J" then
			return bit.bor(1, 4)
		else
			return bit.bor(1, 2)
		end
	end

	return 7
end

local function DrawRotationHelper(matrix, lockFlags)
	local scale = World.HelperScale
	local thickness = 0.05 * scale
	local center = matrix.T
	local helperMat = matrix * scale * 2
	local norm = Input.Camera.Transform.T - matrix.T

	norm:Normalize()

	local rotationX = _FFILocalFuncs[145](matrix.I, matrix.I^norm, center) * scale
	local rotationY = _FFILocalFuncs[145](matrix.J, matrix.J^norm, center) * scale
	local rotationZ = _FFILocalFuncs[145](matrix.K, matrix.K^norm, center) * scale

	Render.DrawLine(center, center + helperMat.I, thickness, Vector4(1, 0, 0, 1))
	Render.DrawHalfCircle(rotationX, 1, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(1, 0, 0, 1), bit.band(lockFlags, 1) ~= 0))
	Render.DrawLine(center, center + helperMat.J, thickness, Vector4(0, 1, 0, 1))
	Render.DrawHalfCircle(rotationY, 1, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 1, 0, 1), bit.band(lockFlags, 2) ~= 0))
	Render.DrawLine(center, center + helperMat.K, thickness, Vector4(0, 0, 1, 1))
	Render.DrawHalfCircle(rotationZ, 1, Utils.ColorSelect(Vector4(1, 1, 0, 1), Vector4(0, 0, 1, 1), bit.band(lockFlags, 4) ~= 0))

	local textMat = _FFILocalFuncs[145](center - Input.Camera.Transform.T, Vector4(0, 0, 1), center) * World.Scale * 0.1

	Render.DrawText(textMat, "[Align]", Utils.ColorSelect(Vector4(1, 1, 1, 1), Vector4(1, 1, 0, 1), bit.band(lockFlags, 8) ~= 0), 4)
	Render.DrawCircle(matrix.T, norm, scale, Vector4(1, 1, 1, 1) * 0.5 + Vector4(0, 0, 0, 1) * 0.5)
end

local SelectionMover = {
	MoverMode = 0
}
SelectionMover.Idle = {
	Enter = function (state)
		return
	end,
	Update = function (state, selectionFSM)
		local selection = World.GetSelection()

		if selection[1] ~= nil then
			local nextLocksFlags = 7
			local locksTransform = _FFILocalFuncs[150](World.GetLastSelectedMatrix())
			local accumulator = Vector4()

			Utils.ForEach(selection, function (scene)
				accumulator = accumulator + scene.Matrix.T
			end)

			locksTransform.T = accumulator * 1 / #selection
			local bestHand = nil
			local hands = GetHands()

			if hands[1].IsIdle and hands[2].IsIdle then
				local mainHandIndex = Menu.IsLeftHanded and 1 or 2
				local handsOrdered = {
					hands[mainHandIndex],
					hands[3 - mainHandIndex]
				}

				for _i, hand in ipairs(handsOrdered) do
					if hand.Transform then
						if SelectionMover.MoverMode == 1 then
							local overLocksFlags = MatrixAxisHelperPick(locksTransform, hand.Transform.T)

							if overLocksFlags ~= 7 then
								nextLocksFlags = overLocksFlags
								bestHand = hand

								break
							end
						elseif SelectionMover.MoverMode == 2 then
							local overLocksFlags = GetRotationHelperLocks(locksTransform, hand.Transform.T)

							if overLocksFlags ~= 7 then
								nextLocksFlags = overLocksFlags
								bestHand = hand

								break
							end
						elseif SelectionMover.MoverMode == 3 then
							local overLocksFlags = MatrixAxisHelperPick(locksTransform, hand.Transform.T)

							if overLocksFlags ~= 7 then
								nextLocksFlags = overLocksFlags
								bestHand = hand

								break
							end
						end
					end
				end
			end

			local mouseTriggerHelper = false
			local mouseParams = nil

			if not bestHand then
				nextLocksFlags, mouseTriggerHelper, mouseParams = SelectionMover_IdleMouse(locksTransform)
			end

			if SelectionMover.MoverMode == 1 then
				MatrixAxisHelperDraw(locksTransform, nextLocksFlags, true)
			elseif SelectionMover.MoverMode == 2 then
				DrawRotationHelper(locksTransform, nextLocksFlags)
			elseif SelectionMover.MoverMode == 3 then
				MatrixAxisHelperDraw(locksTransform, nextLocksFlags, false)
			end

			if SelectionMover.MoverMode ~= 0 and nextLocksFlags ~= 7 and Input.IsButtonJustPressed(bestHand, 8) then
				if SelectionMover.MoverMode == 1 then
					Utils.ChangeState(selectionFSM, SelectionMover.Translate, bestHand, selection, locksTransform, nextLocksFlags)
				elseif SelectionMover.MoverMode == 2 then
					if bit.band(nextLocksFlags, 8) ~= 0 then
						Align(selection, locksTransform)
					else
						Utils.ChangeState(selectionFSM, SelectionMover.Rotate, bestHand, selection, locksTransform, nextLocksFlags)
					end
				elseif bit.band(nextLocksFlags, 8) ~= 0 then
					ResetScale(selection)
				else
					Utils.ChangeState(selectionFSM, SelectionMover.Scale, bestHand, selection, locksTransform, nextLocksFlags)
				end

				return bestHand
			end

			if mouseTriggerHelper then
				if SelectionMover.MoverMode == 1 then
					Utils.ChangeState(selectionFSM, SelectionMover.TranslateWithMouse, selection, locksTransform, nextLocksFlags, mouseParams)
				elseif SelectionMover.MoverMode == 2 then
					Utils.ChangeState(selectionFSM, SelectionMover.RotateWithMouse, selection, locksTransform, nextLocksFlags, mouseParams)
				else
					Utils.ChangeState(selectionFSM, SelectionMover.ScaleWithMouse, selection, locksTransform, nextLocksFlags, mouseParams)
				end

				return
			end

			return
		end

		SelectionMover_IdleMouse(nil)
	end,
	Exit = function (state, selectionFSM)
		return
	end
}
SelectionMover.Translate = {
	Enter = function (state, selectionFSM, hand, scenesToGrab, locksTransform, locksFlags)
		state.Hand = hand
		state.LocksFlags = locksFlags
		state.Grabbed = scenesToGrab
		state.SceneToHand = {}
		state.SceneStartMatrix = {}
		state.HandStart = hand.Transform
		state.HandLocalStart = hand.LocalTransform
		state.LocksTransform = locksTransform
		local gridStep = Menu.SnapGrid and Menu.SnapGridStep

		if gridStep then
			local gridLockPos = Vector4(math.floor(locksTransform.T.x / gridStep.x + 0.5) * gridStep.x, math.floor(locksTransform.T.y / gridStep.y + 0.5) * gridStep.y, math.floor(locksTransform.T.z / gridStep.z + 0.5) * gridStep.z, 1)
			state.GridLocksTransform = _FFILocalFuncs[118](_FFILocalFuncs[151](gridLockPos), gridStep * 0.2)
		end

		local globalToHand = _FFILocalFuncs[159](hand.Transform)

		for i, scene in ipairs(scenesToGrab) do
			Scene.ResetObjects(scene, hand.Transform.T)

			state.SceneStartMatrix[i] = scene.Matrix
			state.SceneToHand[i] = scene.Matrix * globalToHand
		end

		state.UndoCommand = Command.MakeRestoreTransform(state.Grabbed)
		hand.RenderSettings.Show = false
	end,
	Update = function (state, selectionFSM)
		if not Input.IsButtonPressed(state.Hand, 8) then
			Utils.ChangeState(selectionFSM, SelectionMover.Idle)

			return state.Hand
		end

		if Input.IsButtonJustPressed(state.Hand, 2) then
			Command.Execute(state.UndoCommand, true)

			state.UndoCommand = Command.MakeCreateObject(state.Grabbed)

			Utils.ForEach(state.Grabbed, Scene.Delete)

			state.Grabbed = {}

			Utils.ChangeState(selectionFSM, SelectionMover.Idle)

			return state.Hand
		end

		if Input.IsButtonJustPressed(state.Hand, 4) then
			local duplicatedScenes = World.DuplicateScenes(state.Grabbed)
			local command = Command.MakeDeleteObject(duplicatedScenes)

			Command.PushUndo(command)
		end

		local baseTransform = state.Hand.Transform
		local handMove = state.Hand.Transform.T - state.HandStart.T
		local constrainedMove = handMove * _FFILocalFuncs[159](state.LocksTransform)

		if bit.band(state.LocksFlags, 1) ~= 0 then
			constrainedMove.x = 0
		end

		if bit.band(state.LocksFlags, 2) ~= 0 then
			constrainedMove.y = 0
		end

		if bit.band(state.LocksFlags, 4) ~= 0 then
			constrainedMove.z = 0
		end

		baseTransform = state.HandStart:Clone()
		baseTransform.T = baseTransform.T + constrainedMove * state.LocksTransform
		local helperMatrix = state.LocksTransform:Clone()
		helperMatrix.T = helperMatrix.T + constrainedMove * state.LocksTransform

		MatrixAxisHelperDraw(helperMatrix, state.LocksFlags, true)

		local gridStep = Menu.SnapGrid and Menu.SnapGridStep

		if gridStep then
			local gridMat = state.GridLocksTransform:Clone()
			local LockMoveUp = 2

			if Utils.GetNearestBasisAxis(state.LocksTransform.K) * Vector4(0, 0, 1, 0) ~= 0 then
				LockMoveUp = 4
			elseif Utils.GetNearestBasisAxis(state.LocksTransform.I) * Vector4(0, 0, 1, 0) ~= 0 then
				LockMoveUp = 1
			end

			if bit.band(state.LocksFlags, LockMoveUp) ~= 0 then
				Render.DrawGrid(gridMat)
				_FFILocalFuncs[153](gridMat, "I", math.pi)
				Render.DrawGrid(gridMat)
			else
				local gridMat = state.GridLocksTransform:Clone()

				_FFILocalFuncs[153](gridMat, "I", math.pi * 0.5)
				Render.DrawGrid(gridMat)
				_FFILocalFuncs[153](gridMat, "I", math.pi)
				Render.DrawGrid(gridMat)
			end
		end

		for i, scene in ipairs(state.Grabbed) do
			local newTransform = state.SceneToHand[i] * baseTransform

			if gridStep then
				local snapPos = Vector4(math.floor(newTransform.T.x / gridStep.x + 0.5) * gridStep.x, math.floor(newTransform.T.y / gridStep.y + 0.5) * gridStep.y, math.floor(newTransform.T.z / gridStep.z + 0.5) * gridStep.z, 1)
				newTransform.T = snapPos
			end

			Scene.Move(scene, newTransform)

			if #state.Grabbed == 1 then
				local translation = state.SceneStartMatrix[i].T - newTransform.T
				local textMat = _FFILocalFuncs[145](newTransform.T - Input.Camera.Transform.T, Vector4(0, 0, 1), newTransform.T) * World.Scale * 0.1

				Render.DrawText(textMat, "x=" .. string.format("%.2f", translation.x) .. "\ny=" .. string.format("%.2f", translation.y) .. "\nz=" .. string.format("%.2f", translation.z), Vector4(1, 0.7, 0.7, 1))
			end
		end

		return state.Hand
	end,
	Exit = function (state, selectionFSM)
		Command.PushUndo(state.UndoCommand)

		state.Hand.RenderSettings.Show = true

		Utils.ForEach(state.Grabbed, Scene.Reload)

		return state.Hand
	end
}
SelectionMover.Rotate = {
	Enter = function (state, selectionFSM, hand, scenesToGrab, locksTransform, locksFlags)
		state.Hand = hand
		state.LocksFlags = locksFlags
		state.Grabbed = scenesToGrab
		state.SceneToHelper = {}
		state.SceneStartMatrix = {}
		state.LocksTransform = locksTransform
		local globalToHelper = _FFILocalFuncs[159](locksTransform)
		local localRotation = Matrix()
		local localStartHandPos = hand.Transform.T * globalToHelper

		if state.LocksFlags == bit.bor(2, 4) then
			localStartHandPos.x = 0

			localStartHandPos:Normalize()

			localRotation.J = Vector4(0, localStartHandPos.z, -localStartHandPos.y)
			localRotation.K = Vector4(0, localStartHandPos.y, localStartHandPos.z)
		elseif state.LocksFlags == bit.bor(1, 4) then
			localStartHandPos.y = 0

			localStartHandPos:Normalize()

			localRotation.I = Vector4(localStartHandPos.x, 0, localStartHandPos.z)
			localRotation.K = Vector4(-localStartHandPos.z, 0, localStartHandPos.x)
		elseif state.LocksFlags == bit.bor(1, 2) then
			localStartHandPos.z = 0

			localStartHandPos:Normalize()

			localRotation.I = Vector4(localStartHandPos.y, -localStartHandPos.x, 0)
			localRotation.J = Vector4(localStartHandPos.x, localStartHandPos.y, 0)
		end

		state.HandStartLocksTransform = localRotation * locksTransform

		for i, scene in ipairs(scenesToGrab) do
			Scene.ResetObjects(scene, hand.Transform.T)

			state.SceneStartMatrix[i] = scene.Matrix
			state.SceneToHelper[i] = scene.Matrix * globalToHelper
		end

		state.UndoCommand = Command.MakeRestoreTransform(state.Grabbed)
		hand.RenderSettings.Show = false
	end,
	Update = function (state, selectionFSM)
		if not Input.IsButtonPressed(state.Hand, 8) then
			Utils.ChangeState(selectionFSM, SelectionMover.Idle)

			return state.Hand
		end

		if Input.IsButtonJustPressed(state.Hand, 2) then
			Command.Execute(state.UndoCommand, true)

			state.UndoCommand = Command.MakeCreateObject(state.Grabbed)

			Utils.ForEach(state.Grabbed, Scene.Delete)

			state.Grabbed = {}

			Utils.ChangeState(selectionFSM, SelectionMover.Idle)

			return state.Hand
		end

		if Input.IsButtonJustPressed(state.Hand, 4) then
			local duplicatedScenes = World.DuplicateScenes(state.Grabbed)
			local command = Command.MakeDeleteObject(duplicatedScenes)

			Command.PushUndo(command)
		end

		local localMove = state.Hand.Transform.T * _FFILocalFuncs[159](state.HandStartLocksTransform)
		local localRotation = Matrix()

		if state.LocksFlags == bit.bor(2, 4) then
			localMove.x = 0
			local normalized = localMove:Normalize(true)
			localRotation.J = Vector4(0, normalized.z, -normalized.y)
			localRotation.K = Vector4(0, normalized.y, normalized.z)
		elseif state.LocksFlags == bit.bor(1, 4) then
			localMove.y = 0
			local normalized = localMove:Normalize(true)
			localRotation.I = Vector4(normalized.x, 0, normalized.z)
			localRotation.K = Vector4(-normalized.z, 0, normalized.x)
		elseif state.LocksFlags == bit.bor(1, 2) then
			localMove.z = 0
			local normalized = localMove:Normalize(true)
			localRotation.I = Vector4(normalized.y, -normalized.x, 0)
			localRotation.J = Vector4(normalized.x, normalized.y, 0)
		end

		local helperMatrix = localRotation * state.LocksTransform

		DrawRotationHelper(helperMatrix, state.LocksFlags)

		if Menu.SnapRotationStep > 0 then
			local rotationStep = Menu.SnapRotationStep * math.pi / 180
			local axisAngleRot = _FFILocalFuncs[127](localRotation)
			axisAngleRot.x = math.floor(axisAngleRot.x / rotationStep + 0.5) * rotationStep
			axisAngleRot.y = math.floor(axisAngleRot.y / rotationStep + 0.5) * rotationStep
			axisAngleRot.z = math.floor(axisAngleRot.z / rotationStep + 0.5) * rotationStep
			localRotation = _FFILocalFuncs[125](axisAngleRot)
		end

		local newMatrix = localRotation * state.LocksTransform
		local angle = _FFILocalFuncs[127](localRotation)
		local textMat = _FFILocalFuncs[145](state.LocksTransform.T - Input.Camera.Transform.T, Vector4(0, 0, 1), state.LocksTransform.T) * World.Scale * 0.1

		Render.DrawText(textMat, "x=" .. string.format("%.2f", angle.x * 180 / math.pi) .. "\ny=" .. string.format("%.2f", angle.y * 180 / math.pi) .. "\nz=" .. string.format("%.2f", angle.z * 180 / math.pi), Vector4(1, 0.7, 0.7, 1))

		for i, scene in ipairs(state.Grabbed) do
			local newTransform = state.SceneToHelper[i] * newMatrix

			Scene.Move(scene, newTransform)
		end

		return state.Hand
	end,
	Exit = function (state, selectionFSM)
		Command.PushUndo(state.UndoCommand)

		state.Hand.RenderSettings.Show = true

		Utils.ForEach(state.Grabbed, Scene.Reload)

		return state.Hand
	end
}
SelectionMover.Scale = {
	Enter = function (state, selectionFSM, hand, scenesToGrab, locksTransform, locksFlags)
		state.Hand = hand
		state.LocksFlags = locksFlags
		state.Grabbed = scenesToGrab
		state.SceneToHelper = {}
		state.SceneStartMatrix = {}
		state.ScaleInit = {}
		state.HandStart = hand.Transform
		state.HandLocalStart = hand.LocalTransform
		state.LocksTransform = locksTransform
		local globalToHelper = _FFILocalFuncs[159](locksTransform)

		for i, scene in ipairs(scenesToGrab) do
			Scene.ResetObjects(scene, hand.Transform.T)

			if Menu.ScaleStepGlobal then
				state.ScaleInit[i] = Vector4(0, 0, 0, 0)
				state.ScaleInit[i].x = _CScript.S10000117817941295821743802349857(scene.Matrix.I) - 1
				state.ScaleInit[i].y = _CScript.S10000117817941295821743802349857(scene.Matrix.J) - 1
				state.ScaleInit[i].z = _CScript.S10000117817941295821743802349857(scene.Matrix.K) - 1
				state.LocksTransform = _FFILocalFuncs[143](state.LocksTransform)
				state.SceneStartMatrix[i] = _FFILocalFuncs[143](scene.Matrix)
			else
				state.SceneStartMatrix[i] = scene.Matrix
			end

			state.SceneToHelper[i] = state.SceneStartMatrix[i] * globalToHelper
		end

		state.UndoCommand = Command.MakeRestoreTransform(state.Grabbed)
		hand.RenderSettings.Show = false
	end,
	Update = function (state, selectionFSM)
		if not Input.IsButtonPressed(state.Hand, 8) then
			Utils.ChangeState(selectionFSM, SelectionMover.Idle)

			return state.Hand
		end

		if Input.IsButtonJustPressed(state.Hand, 2) then
			Command.Execute(state.UndoCommand, true)

			state.UndoCommand = Command.MakeCreateObject(state.Grabbed)

			Utils.ForEach(state.Grabbed, Scene.Delete)

			state.Grabbed = {}

			Utils.ChangeState(selectionFSM, SelectionMover.Idle)

			return state.Hand
		end

		if Input.IsButtonJustPressed(state.Hand, 4) then
			local duplicatedScenes = World.DuplicateScenes(state.Grabbed)
			local command = Command.MakeDeleteObject(duplicatedScenes)

			Command.PushUndo(command)
		end

		local handMove = state.Hand.Transform.T - state.HandStart.T
		local scaleRef = Vector4()

		if bit.band(state.LocksFlags, 1) == 0 then
			scaleRef = scaleRef + state.LocksTransform.I
		end

		if bit.band(state.LocksFlags, 2) == 0 then
			scaleRef = scaleRef + state.LocksTransform.J
		end

		if bit.band(state.LocksFlags, 4) == 0 then
			scaleRef = scaleRef + state.LocksTransform.K
		end

		local scaleDistance = handMove * scaleRef / World.HelperScale
		local scaleFactor = math.exp(scaleDistance * 0.1)

		if Menu.ScaleStepGlobal then
			scaleFactor = 1 + scaleDistance * 0.2
		end

		local constrainedScale = Vector4(scaleFactor, scaleFactor, scaleFactor, 0)

		if bit.band(state.LocksFlags, 1) ~= 0 then
			constrainedScale.x = 1
		end

		if bit.band(state.LocksFlags, 2) ~= 0 then
			constrainedScale.y = 1
		end

		if bit.band(state.LocksFlags, 4) ~= 0 then
			constrainedScale.z = 1
		end

		local helperMatrixOrigin = state.LocksTransform:Clone()

		MatrixAxisHelperDraw(helperMatrixOrigin, state.LocksFlags, false)

		helperMatrix = _FFILocalFuncs[118](helperMatrixOrigin, constrainedScale)

		if Menu.SnapScaleStep > 0 then
			local scaleFactorStep = Menu.SnapScaleStep * 0.01
			constrainedScale.x = 1 + math.floor((constrainedScale.x - 1) / scaleFactorStep + 0.5) * scaleFactorStep
			constrainedScale.y = 1 + math.floor((constrainedScale.y - 1) / scaleFactorStep + 0.5) * scaleFactorStep
			constrainedScale.z = 1 + math.floor((constrainedScale.z - 1) / scaleFactorStep + 0.5) * scaleFactorStep
			helperMatrix = _FFILocalFuncs[118](helperMatrixOrigin, constrainedScale)
		end

		for i, scene in ipairs(state.Grabbed) do
			local newTransform = state.SceneToHelper[i] * helperMatrix

			if Menu.ScaleStepGlobal then
				newTransform = state.SceneToHelper[i] * helperMatrixOrigin
				newTransform = _FFILocalFuncs[143](newTransform)
				newTransform = _FFILocalFuncs[118](newTransform, _FFILocalFuncs[161](constrainedScale + state.ScaleInit[i], Vector4(0.05, 0.05, 0.05, 0)))
			end

			Scene.Move(scene, newTransform)

			if #state.Grabbed == 1 then
				local scale = _FFILocalFuncs[119](newTransform)
				local textMat = _FFILocalFuncs[145](newTransform.T - Input.Camera.Transform.T, Vector4(0, 0, 1), newTransform.T) * World.Scale * 0.1

				Render.DrawText(textMat, "x=" .. string.format("%.2f", scale.x) .. "\ny=" .. string.format("%.2f", scale.y) .. "\nz=" .. string.format("%.2f", scale.z), Vector4(1, 0.7, 0.7, 1))
			end
		end

		return state.Hand
	end,
	Exit = function (state, selectionFSM)
		Command.PushUndo(state.UndoCommand)

		state.Hand.RenderSettings.Show = true

		Utils.ForEach(state.Grabbed, Scene.Reload)

		return state.Hand
	end
}

function SelectionMover_IdleMouse(locksTransform)
	local zoom = _CScript.S034507634638457621487768023498570()

	if zoom ~= 0 and _CScript.S03480507761163385607547702349857039842(17) then
		SelectionMover.MoverMode = (SelectionMover.MoverMode + zoom / math.abs(zoom) + 4) % 4
	end

	if zoom ~= 0 and _CScript.S03480507761163385607547702349857039842(16) then
		World.HelperScaleNoHmd = math.min(math.max(1, (World.HelperScaleNoHmd or 10) * (zoom < 0 and 0.9 or 1.1)), 50)
	end

	local detectedLocks = 7
	local pos, dir, matProj, matCam, clipping = _EngineFuncs[448]()
	local length = World.HelperScale

	if locksTransform then
		if SelectionMover.MoverMode == 1 or SelectionMover.MoverMode == 3 then
			local nearX, dx = Utils.InterLineAxis(locksTransform.T, locksTransform.I, pos, dir, length * 2, length * 10)
			local nearY, dy = Utils.InterLineAxis(locksTransform.T, locksTransform.J, pos, dir, length * 2, length * 10)
			local nearZ, dz = Utils.InterLineAxis(locksTransform.T, locksTransform.K, pos, dir, length * 2, length * 10)

			if nearX then
				detectedLocks = bit.band(detectedLocks, bit.bnot(1))
			end

			if nearY then
				detectedLocks = bit.band(detectedLocks, bit.bnot(2))
			end

			if nearZ then
				detectedLocks = bit.band(detectedLocks, bit.bnot(4))
			end

			if detectedLocks ~= 7 and _CScript.S03301605155551538477247802349857039842514() == 1 then
				return detectedLocks, true, {
					distanceX = dx,
					distanceY = dy,
					distanceZ = dz,
					mousePos = pos:Clone(),
					mouseDir = dir:Clone(),
					rayProj = matProj:Clone(),
					rayCam = matCam:Clone(),
					rayClipping = clipping:Clone()
				}
			end
		elseif SelectionMover.MoverMode == 2 then
			local Axis = Vector4(1, 0, 0, 1)
			local N = locksTransform.I
			local I = locksTransform.J
			local J = locksTransform.K
			local result, d, dist, angle = Utils.InterLineCircle(locksTransform.T, N, I, J, pos, dir, length * 9, length * 11)

			if result then
				detectedLocks = 6
			else
				Axis = Vector4(0, 1, 0, 1)
				N = locksTransform.J
				I = locksTransform.K
				J = locksTransform.I
				result, d, dist, angle = Utils.InterLineCircle(locksTransform.T, N, I, J, pos, dir, length * 9, length * 11)

				if result then
					detectedLocks = 5
				else
					Axis = Vector4(0, 0, 1, 1)
					N = locksTransform.K
					I = locksTransform.I
					J = locksTransform.J
					result, d, dist, angle = Utils.InterLineCircle(locksTransform.T, N, I, J, pos, dir, length * 9, length * 11)

					if result then
						detectedLocks = 3
					end
				end
			end

			if detectedLocks ~= 7 and _CScript.S03301605155551538477247802349857039842514() == 1 then
				return detectedLocks, true, {
					startAngle = angle,
					rotateAxis = Axis:Clone(),
					circleN = N:Clone(),
					circleI = I:Clone(),
					circleJ = J:Clone(),
					mousePos = pos:Clone(),
					mouseDir = dir:Clone(),
					rayProj = matProj:Clone(),
					rayCam = matCam:Clone(),
					rayClipping = clipping:Clone()
				}
			end
		end
	end

	local mediaPicked = _EngineFuncs[449]()
	local scenePicked = WORLD_AI_GetSceneFromSceneMediaIndex(mediaPicked)

	if _CScript.S03301605155551538477247802349857039842514() == 1 then
		local undoCommand = Command.MakeRestoreSelection()
		local isSelectionChanged = false

		if not _CScript.S03480507761163385607547702349857039842(17) then
			World.ClearSelection()

			isSelectionChanged = true
		end

		if scenePicked then
			if World.IsSelected(scenePicked) then
				World.RemoveFromSelection({
					scenePicked
				})

				isSelectionChanged = true
			else
				World.AddToSelection({
					scenePicked
				})

				isSelectionChanged = true
			end
		end

		if isSelectionChanged then
			Command.PushUndo(undoCommand)
		end
	end

	if scenePicked then
		color = Vector4(0.2, 0.2, 0.2, 0.005)

		if World.IsSelected(scenePicked) then
			color = Vector4(0.2, 0.2, 0, 0.005)
		end

		Render.OutlineScene(scenePicked, color)
	end

	return detectedLocks, false, nil
end

local function MouseOpDone()
	return bit.band(_CScript.S0328020060307448756251610234985703984251(), 1) == 0
end

local function MouseOpCanceled(state, selectionFSM)
	return false

	if bit.band(_CScript.S0328020060307448756251610234985703984251(), 2) ~= 0 then
		Command.Execute(state.UndoCommand, true)

		state.UndoCommand = Command.MakeCreateObject(state.Grabbed)

		Utils.ForEach(state.Grabbed, Scene.Delete)

		state.Grabbed = {}

		return true
	end

	return false
end

local function MouseOpAxisProjValues(state)
	local result, pos, dir = _EngineFuncs[447](state.Mouse.rayProj, state.Mouse.rayCam, state.Mouse.rayClipping)

	if not result then
		return false
	end

	local dx = nil

	if bit.band(state.LocksFlags, 1) == 0 then
		dx = Utils.InterLineLineNoThreshold(state.LocksTransform.T, state.LocksTransform.I, pos, dir)
	end

	local dy = nil

	if bit.band(state.LocksFlags, 2) == 0 then
		dy = Utils.InterLineLineNoThreshold(state.LocksTransform.T, state.LocksTransform.J, pos, dir)
	end

	local dz = nil

	if bit.band(state.LocksFlags, 4) == 0 then
		dz = Utils.InterLineLineNoThreshold(state.LocksTransform.T, state.LocksTransform.K, pos, dir)
	end

	return true, dx, dy, dz
end

SelectionMover.TranslateWithMouse = {
	Enter = function (state, selectionFSM, scenesToGrab, locksTransform, locksFlags, mouseParams)
		state.LocksFlags = locksFlags
		state.Grabbed = scenesToGrab
		state.SceneStartMatrix = {}
		state.Mouse = mouseParams
		state.LocksTransform = locksTransform:Clone()

		for i, scene in ipairs(scenesToGrab) do
			state.SceneStartMatrix[i] = scene.Matrix
		end

		state.UndoCommand = Command.MakeRestoreTransform(state.Grabbed)
	end,
	Update = function (state, selectionFSM)
		if MouseOpDone() or MouseOpCanceled(state, selectionFSM) then
			Utils.ChangeState(selectionFSM, SelectionMover.Idle)

			return
		end

		local result, dx, dy, dz = MouseOpAxisProjValues(state)

		if not result then
			return
		end

		local offset = Vector4(0, 0, 0, 0)

		if dx then
			offset = (dx - state.Mouse.distanceX) * state.LocksTransform.I
		end

		if dy then
			offset = offset + (dy - state.Mouse.distanceY) * state.LocksTransform.J
		end

		if dz then
			offset = offset + (dz - state.Mouse.distanceZ) * state.LocksTransform.K
		end

		for i, scene in ipairs(state.Grabbed) do
			local newTransform = state.SceneStartMatrix[i]:Clone()
			newTransform.T = newTransform.T + offset

			Scene.Move(scene, newTransform)
		end

		local helperMatrix = state.LocksTransform:Clone()
		helperMatrix.T = helperMatrix.T + offset

		MatrixAxisHelperDraw(helperMatrix, state.LocksFlags, true)
	end,
	Exit = function (state, selectionFSM)
		Command.PushUndo(state.UndoCommand)
		Utils.ForEach(state.Grabbed, Scene.Reload)
	end
}
SelectionMover.ScaleWithMouse = {
	Enter = function (state, selectionFSM, scenesToGrab, locksTransform, locksFlags, mouseParams)
		state.LocksFlags = locksFlags
		state.Grabbed = scenesToGrab
		state.SceneStartMatrix = {}
		state.SceneToHelper = {}
		state.Mouse = mouseParams
		state.LocksTransform = locksTransform:Clone()
		local globalToHelper = _FFILocalFuncs[159](locksTransform)

		for i, scene in ipairs(scenesToGrab) do
			state.SceneStartMatrix[i] = scene.Matrix
			state.SceneToHelper[i] = scene.Matrix * globalToHelper
		end

		state.UndoCommand = Command.MakeRestoreTransform(state.Grabbed)
	end,
	Update = function (state, selectionFSM)
		if MouseOpDone() or MouseOpCanceled(state, selectionFSM) then
			Utils.ChangeState(selectionFSM, SelectionMover.Idle)

			return
		end

		local result, dx, dy, dz = MouseOpAxisProjValues(state)

		if not result then
			return
		end

		local scale = Vector4(1, 1, 1, 0)

		if dx then
			scale.x = dx / state.Mouse.distanceX
		end

		if dy then
			scale.y = dy / state.Mouse.distanceY
		end

		if dz then
			scale.z = dz / state.Mouse.distanceZ
		end

		local helperMatrix = state.LocksTransform:Clone()
		helperMatrix = _FFILocalFuncs[118](helperMatrix, scale)

		MatrixAxisHelperDraw(helperMatrix, state.LocksFlags, false)

		for i, scene in ipairs(state.Grabbed) do
			local newTransform = state.SceneToHelper[i] * helperMatrix

			Scene.Move(scene, newTransform)
		end
	end,
	Exit = function (state, selectionFSM)
		Command.PushUndo(state.UndoCommand)
		Utils.ForEach(state.Grabbed, Scene.Reload)
	end
}
SelectionMover.RotateWithMouse = {
	Enter = function (state, selectionFSM, scenesToGrab, locksTransform, locksFlags, mouseParams)
		state.LocksFlags = locksFlags
		state.Grabbed = scenesToGrab
		state.SceneStartMatrix = {}
		state.SceneToHelper = {}
		state.Mouse = mouseParams
		state.LocksTransform = locksTransform:Clone()
		local globalToHelper = _FFILocalFuncs[159](locksTransform)

		for i, scene in ipairs(scenesToGrab) do
			state.SceneStartMatrix[i] = scene.Matrix
			state.SceneToHelper[i] = scene.Matrix * globalToHelper
		end

		state.UndoCommand = Command.MakeRestoreTransform(state.Grabbed)
	end,
	Update = function (state, selectionFSM)
		if MouseOpDone() or MouseOpCanceled(state, selectionFSM) then
			Utils.ChangeState(selectionFSM, SelectionMover.Idle)

			return
		end

		local result, pos, dir = _EngineFuncs[447](state.Mouse.rayProj, state.Mouse.rayCam, state.Mouse.rayClipping)

		if not result then
			return
		end

		local result, d, dist, angle = Utils.InterLineCircle(state.LocksTransform.T, state.Mouse.circleN, state.Mouse.circleI, state.Mouse.circleJ, pos, dir)

		if not result then
			return
		end

		local rotate = _FFILocalFuncs[125](state.Mouse.rotateAxis:Normalize() * (angle - state.Mouse.startAngle))
		local helperMatrix = rotate * state.LocksTransform

		DrawRotationHelper(helperMatrix, state.LocksFlags)

		for i, scene in ipairs(state.Grabbed) do
			local newTransform = state.SceneToHelper[i] * helperMatrix

			Scene.Move(scene, newTransform)
		end
	end,
	Exit = function (state, selectionFSM)
		Command.PushUndo(state.UndoCommand)
		Utils.ForEach(state.Grabbed, Scene.Reload)
	end
}

Utils.SetState(selectionFSM, SelectionMover.Idle)

local function UpdateSelection()
	return Utils.UpdateState(selectionFSM)
end

local function SetMoveMode(mode)
	SelectionMover.MoverMode = mode
end

local function GetMoveMode()
	return SelectionMover.MoverMode
end

return {
	UpdateSelection = UpdateSelection,
	SetMoveMode = SetMoveMode,
	GetMoveMode = GetMoveMode
}
