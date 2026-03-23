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

function WIDGET_NewTween(data, subject, onCompletedFunction)
	local tweenPlayer = NewTweenPlayer(data, subject, WIDGET_ApplyTweenKeys, WIDGET_ApplyTweenTag, onCompletedFunction)

	tweenPlayer.ProcessSubjectElement(WIDGET_GetSubWidgetByLabelPath)

	return tweenPlayer
end

function WIDGET_GetSubWidgetByLabelPath(widgetInstance, labelPath)
	return widgetInstance.WidgetBinding.GetSubWidgetByLabelPath(labelPath)
end

function WIDGET_ApplyTweenKeys(subject, keyValueTweenResults, tween)
	if not subject then
		return
	end

	local initMatrix = subject.WidgetBinding.InitLocalMatrix:Clone()
	local position, rotation, scale = nil
	local scaleFactor = keyValueTweenResults.Scale

	if scaleFactor then
		scaleFactor = scaleFactor < 0 and math.min(scaleFactor, -0.001) or math.max(scaleFactor, 0.001)
		scale = scaleFactor * _FFILocalFuncs[119](initMatrix)
	end

	local scaleAxis = keyValueTweenResults.ScaleAxis

	if scaleAxis then
		scaleAxis.x = scaleAxis.x < 0 and math.min(scaleAxis.x, -0.001) or math.max(scaleAxis.x, 0.001)
		scaleAxis.y = scaleAxis.y < 0 and math.min(scaleAxis.y, -0.001) or math.max(scaleAxis.y, 0.001)
		scaleAxis.z = scaleAxis.z < 0 and math.min(scaleAxis.z, -0.001) or math.max(scaleAxis.z, 0.001)

		if scale then
			scale = _FFILocalFuncs[211](scaleAxis, scale)
		else
			scale = _FFILocalFuncs[211](scaleAxis, _FFILocalFuncs[119](initMatrix))
		end
	end

	local rotateT = keyValueTweenResults.RotateT

	if rotateT then
		local transfoMatrix = _FFILocalFuncs[125](rotateT)
		position = transfoMatrix * initMatrix.T
	end

	local rotateA = keyValueTweenResults.RotateA

	if rotateA then
		local transfoMatrix = _FFILocalFuncs[125](rotateA)
		rotation = transfoMatrix * initMatrix
	end

	local rotateTA = keyValueTweenResults.RotateTA

	if rotateTA then
		local transfoMatrix = _FFILocalFuncs[125](rotateTA)

		if rotation then
			rotation = transfoMatrix * rotation
		else
			rotation = transfoMatrix * initMatrix
		end

		if position then
			position = transfoMatrix * position
		else
			position = transfoMatrix * initMatrix.T
		end
	end

	local translate = keyValueTweenResults.Translate

	if translate then
		if position then
			position = position + translate
		else
			position = initMatrix.T + translate
		end
	end

	local alpha = keyValueTweenResults.Alpha

	if alpha then
		subject.WidgetBinding.LocalAlpha = subject.WidgetBinding.InitLocalAlpha * alpha
	end

	if position or rotation or scale then
		position = position or subject.WidgetBinding.LocalMatrix.T
		rotation = rotation or subject.WidgetBinding.LocalMatrix
		scale = scale or _FFILocalFuncs[119](subject.WidgetBinding.LocalMatrix)
		subject.WidgetBinding.LocalMatrix = _FFILocalFuncs[146](position, _FFILocalFuncs[127](rotation), scale)
	end

	for k, v in pairs(keyValueTweenResults) do
		local widgetParam = subject[k]

		if widgetParam then
			if type(widgetParam) ~= "function" then
				subject[k] = v
			else
				widgetParam(v)
			end
		elseif string.find(k, "/", string.len(k)) then
			local splitWithSlash = {}
			local regxEverythingExceptSlash = "([^/]+)"

			for x in string.gmatch(k, regxEverythingExceptSlash) do
				local xNumber = tonumber(x)

				if xNumber then
					x = xNumber
				end

				table.insert(splitWithSlash, x)
			end

			if #splitWithSlash > 0 then
				widgetParam = subject[splitWithSlash[1]]

				if widgetParam then
					if type(widgetParam) ~= "function" then
						local tab = subject
						local key = splitWithSlash[1]

						table.remove(splitWithSlash, 1)

						while #splitWithSlash > 0 and tab do
							tab = tab[key]
							key = splitWithSlash[1]

							table.remove(splitWithSlash, 1)
						end

						if tab and tab[key] then
							tab[key] = v
						end
					else
						table.remove(splitWithSlash, 1)
						table.insert(splitWithSlash, v)
						widgetParam(table.unpack(splitWithSlash))
					end
				end
			end
		end
	end
end

function WIDGET_ApplyTweenTag(subject, keyValueTweenTags, tween)
	if not subject then
		return
	end

	local visible = keyValueTweenTags.Visible

	if visible ~= nil then
		subject.WidgetBinding.LocalIsVisible = visible
	end
end

function ComputeControllerInput(userLua, userMotionID)
	local handMat = _EngineFuncs[352](userLua, 10)
	local headMatrix = _EngineFuncs[352](userLua, 7)
	local userMatrix = _FFILocalFuncs[78](userMotionID or LUA_GetMotionID(userLua))
	local leftTrackerMatrix = nil
	local useLeftScrolling = false
	local useLeftGrab = false

	if INPUT_IsControllerInHand(1) and handMat then
		leftTrackerMatrix = handMat[1]

		if leftTrackerMatrix ~= nil then
			leftTrackerMatrix = leftTrackerMatrix * userMatrix
			leftTrackerMatrix = _FFILocalFuncs[153](leftTrackerMatrix, "J", math.pi)
			leftTrackerMatrix.T = leftTrackerMatrix.T + leftTrackerMatrix * Vector4(0, 0, 3)
		end
	end

	local rightTrackerMatrix = nil
	local useRightScrolling = false
	local useRightGrab = false

	if INPUT_IsControllerInHand(2) and handMat then
		rightTrackerMatrix = handMat[2]

		if rightTrackerMatrix ~= nil then
			rightTrackerMatrix = rightTrackerMatrix * userMatrix
			rightTrackerMatrix.T = rightTrackerMatrix.T + rightTrackerMatrix * Vector4(0, 0, -3)
		end
	end

	local leftGrabbedObjectLua = nil
	local grabbedObject = _EngineFuncs[357](userLua, "GetGrabbedObject", 1)

	if grabbedObject then
		leftGrabbedObjectLua = grabbedObject.lua
		useLeftGrab = true
	end

	local rightGrabbedObjectLua = nil
	local grabbedObject = _EngineFuncs[357](userLua, "GetGrabbedObject", 2)

	if grabbedObject then
		rightGrabbedObjectLua = grabbedObject.lua
		useRightGrab = true
	end

	local leftStick = INPUT_StickGet(1)
	local rightStick = INPUT_StickGet(2)
	local dpadStick = INPUT_GetDPadAsStick()
	local cancelButton = INPUT_IsPadMode() and INPUT_IsButtonJustPressed(3, _CScript.S0333145725008355098001950234985703984251463()) or nil
	local controllerInput = {
		HeadMatrix = headMatrix,
		LeftTrackerMatrix = leftTrackerMatrix,
		RightTrackerMatrix = rightTrackerMatrix,
		LeftGrabbedObjectLua = leftGrabbedObjectLua,
		RightGrabbedObjectLua = rightGrabbedObjectLua,
		LeftStick = leftStick,
		RightStick = rightStick,
		DpadStick = dpadStick,
		CancelButton = cancelButton
	}

	if INPUT_IsCursorMode() then
		controllerInput.CursorDeltaAngles = INPUT_GetCursorDeltaAngles()
		controllerInput.CursorMatrix = _FFILocalFuncs[122](headMatrix, headMatrix.K, INPUT_GetCursorDir(headMatrix))
		controllerInput.CursorPressed = INPUT_IsButtonPressed(2, 8)
		controllerInput.CursorJustPressed = INPUT_IsButtonJustPressed(2, 8)
		controllerInput.CursorJustReleased = INPUT_IsButtonJustReleased(2, 8)
	end

	return controllerInput
end

function RenderDebugRect(color, rectGlobalMatrix, rectBottomLeft, rectTopRight)
	local halfSize = (rectTopRight - rectBottomLeft) * 0.5
	local bottomLeft = rectGlobalMatrix.T + rectGlobalMatrix * rectBottomLeft
	local topRight = rectGlobalMatrix.T + rectGlobalMatrix * rectTopRight
	local rectMatrix = rectGlobalMatrix:Clone()
	rectMatrix.I = rectMatrix.I * halfSize.x
	rectMatrix.J = rectMatrix.J * halfSize.y
	rectMatrix.K = rectMatrix.K * halfSize.z
	rectMatrix.T = (bottomLeft + topRight) * 0.5
	local renderDebugParams = {
		Thickness = 0.001,
		NoArrow = true
	}

	RenderDebugBox(rectMatrix, color, 0, renderDebugParams)

	return bottomLeft, topRight
end

function RenderDebugArc(color, arcGlobalMatrix, radius, angle, thickness, bottomTopFrontBack)
	local angleSampling = 0.5
	local cylinderCount = math.ceil(angle / angleSampling)
	local angleOffset = angle / cylinderCount
	local startAngle = -angle * 0.5

	for i = 1, cylinderCount do
		local minAngle = startAngle + (i - 1) * angleOffset
		local maxAngle = startAngle + i * angleOffset

		if bottomTopFrontBack then
			local frontRadius = (radius - bottomTopFrontBack.z) * thickness
			local backRadius = (radius + bottomTopFrontBack.w) * thickness
			local bottomOffset = bottomTopFrontBack.x * thickness
			local heightOffset = Vector4((bottomTopFrontBack.y + bottomTopFrontBack.x) * thickness)
			local frontBottomLeft = Vector4(bottomOffset, math.sin(minAngle) * frontRadius, -math.cos(minAngle) * frontRadius)
			local frontBottomRight = Vector4(bottomOffset, math.sin(maxAngle) * frontRadius, -math.cos(maxAngle) * frontRadius)
			local backBottomLeft = Vector4(bottomOffset, math.sin(minAngle) * backRadius, -math.cos(minAngle) * backRadius)
			local backBottomRight = Vector4(bottomOffset, math.sin(maxAngle) * backRadius, -math.cos(maxAngle) * backRadius)
			local frontTopLeft = frontBottomLeft - heightOffset
			local frontTopRight = frontBottomRight - heightOffset
			local backTopLeft = backBottomLeft - heightOffset
			local backTopRight = backBottomRight - heightOffset
			frontBottomLeft = arcGlobalMatrix.T + arcGlobalMatrix * frontBottomLeft
			frontBottomRight = arcGlobalMatrix.T + arcGlobalMatrix * frontBottomRight
			backBottomLeft = arcGlobalMatrix.T + arcGlobalMatrix * backBottomLeft
			backBottomRight = arcGlobalMatrix.T + arcGlobalMatrix * backBottomRight
			frontTopLeft = arcGlobalMatrix.T + arcGlobalMatrix * frontTopLeft
			frontTopRight = arcGlobalMatrix.T + arcGlobalMatrix * frontTopRight
			backTopLeft = arcGlobalMatrix.T + arcGlobalMatrix * backTopLeft
			backTopRight = arcGlobalMatrix.T + arcGlobalMatrix * backTopRight
			local renderDebugParams = {
				Thickness = 0.001,
				NoArrow = true
			}

			RenderDebugVector(frontBottomLeft, frontBottomRight - frontBottomLeft, color, 0, renderDebugParams)
			RenderDebugVector(frontBottomRight, frontTopRight - frontBottomRight, color, 0, renderDebugParams)
			RenderDebugVector(frontTopRight, frontTopLeft - frontTopRight, color, 0, renderDebugParams)
			RenderDebugVector(frontTopLeft, frontBottomLeft - frontTopLeft, color, 0, renderDebugParams)
			RenderDebugVector(backBottomLeft, backBottomRight - backBottomLeft, color, 0, renderDebugParams)
			RenderDebugVector(backBottomRight, backTopRight - backBottomRight, color, 0, renderDebugParams)
			RenderDebugVector(backTopRight, backTopLeft - backTopRight, color, 0, renderDebugParams)
			RenderDebugVector(backTopLeft, backBottomLeft - backTopLeft, color, 0, renderDebugParams)
			RenderDebugVector(frontBottomLeft, backBottomLeft - frontBottomLeft, color, 0, renderDebugParams)
			RenderDebugVector(frontBottomRight, backBottomRight - frontBottomRight, color, 0, renderDebugParams)
			RenderDebugVector(frontTopRight, backTopRight - frontTopRight, color, 0, renderDebugParams)
			RenderDebugVector(frontTopLeft, backTopLeft - frontTopLeft, color, 0, renderDebugParams)
		else
			local centerAngle = _CScript.S026414473385570074520150023498(minAngle, maxAngle, 0.5)
			local minPos = Vector4(0, math.sin(minAngle) * radius, -math.cos(minAngle) * radius)
			local maxPos = Vector4(0, math.sin(maxAngle) * radius, -math.cos(maxAngle) * radius)
			local centerPos = Vector4(0, math.sin(centerAngle) * radius, -math.cos(centerAngle) * radius)
			local size = (maxPos - minPos):Norm()
			local initMatrix = _FFILocalFuncs[125](Vector4(centerAngle))
			initMatrix.T = centerPos
			initMatrix.J = initMatrix.J * size * 0.5
			initMatrix.I = initMatrix.I * thickness * 0.5
			initMatrix.K = initMatrix.K * thickness * 0.5
			initMatrix = initMatrix * arcGlobalMatrix

			RenderDebugCylinder(initMatrix, color)
		end
	end
end

function RenderDebugBoxLine(color, globalMatrix, boxMin, boxMax)
	local frontBottomLeft = globalMatrix.T + globalMatrix * boxMin
	local frontBottomRight = globalMatrix.T + globalMatrix * Vector4(boxMax.x, boxMin.y, boxMin.z)
	local frontTopRight = globalMatrix.T + globalMatrix * Vector4(boxMax.x, boxMax.y, boxMin.z)
	local frontTopLeft = globalMatrix.T + globalMatrix * Vector4(boxMin.x, boxMax.y, boxMin.z)
	local backBottomLeft = globalMatrix.T + globalMatrix * Vector4(boxMin.x, boxMin.y, boxMax.z)
	local backBottomRight = globalMatrix.T + globalMatrix * Vector4(boxMax.x, boxMin.y, boxMax.z)
	local backTopRight = globalMatrix.T + globalMatrix * boxMax
	local backTopLeft = globalMatrix.T + globalMatrix * Vector4(boxMin.x, boxMax.y, boxMax.z)
	local renderDebugParams = {
		Thickness = 0.001,
		NoArrow = true
	}

	RenderDebugVector(frontBottomLeft, frontBottomRight - frontBottomLeft, color, 0, renderDebugParams)
	RenderDebugVector(frontBottomRight, frontTopRight - frontBottomRight, color, 0, renderDebugParams)
	RenderDebugVector(frontTopRight, frontTopLeft - frontTopRight, color, 0, renderDebugParams)
	RenderDebugVector(frontTopLeft, frontBottomLeft - frontTopLeft, color, 0, renderDebugParams)
	RenderDebugVector(backBottomLeft, backBottomRight - backBottomLeft, color, 0, renderDebugParams)
	RenderDebugVector(backBottomRight, backTopRight - backBottomRight, color, 0, renderDebugParams)
	RenderDebugVector(backTopRight, backTopLeft - backTopRight, color, 0, renderDebugParams)
	RenderDebugVector(backTopLeft, backBottomLeft - backTopLeft, color, 0, renderDebugParams)
	RenderDebugVector(frontBottomLeft, backBottomLeft - frontBottomLeft, color, 0, renderDebugParams)
	RenderDebugVector(frontBottomRight, backBottomRight - frontBottomRight, color, 0, renderDebugParams)
	RenderDebugVector(frontTopRight, backTopRight - frontTopRight, color, 0, renderDebugParams)
	RenderDebugVector(frontTopLeft, backTopLeft - frontTopLeft, color, 0, renderDebugParams)
end

function IsPointInArc(point, arcGlobalMatrix, radius, angle, thickness, bottomTopFrontBack)
	local projPosition, projAngle, isInside = GetPointProjInArc(point, arcGlobalMatrix, radius, angle, thickness, bottomTopFrontBack)

	if isInside then
		return true, projPosition, projAngle
	end

	return false, projPosition, projAngle
end

function GetPointProjInArc(point, arcGlobalMatrix, radius, angle, thickness, bottomTopFrontBack)
	local pointLocalPosition = point

	if arcGlobalMatrix then
		pointLocalPosition = _FFILocalFuncs[158](arcGlobalMatrix) * (point - arcGlobalMatrix.T)
	end

	local projPosOnArc = Vector4(0, radius)
	local projAngleOnArc = 0
	local dirOnPlan = Vector4(0, pointLocalPosition.y, pointLocalPosition.z)
	local dirOnPlanNorm = dirOnPlan:Norm()

	if dirOnPlanNorm > 0 then
		dirOnPlan = dirOnPlan * 1 / dirOnPlanNorm
		projAngleOnArc = -math.atan2(dirOnPlan.y, dirOnPlan.z) + math.pi
		projPosOnArc = Vector4(0, math.sin(projAngleOnArc) * radius, -math.cos(projAngleOnArc) * radius)

		if projAngleOnArc > 6.2832 then
			projAngleOnArc = projAngleOnArc - 6.2832
		elseif projAngleOnArc < -6.2832 then
			projAngleOnArc = projAngleOnArc + 6.2832
		end

		if math.pi < projAngleOnArc then
			projAngleOnArc = projAngleOnArc - 6.2832
		elseif projAngleOnArc < -math.pi then
			projAngleOnArc = projAngleOnArc + 6.2832
		end

		if bottomTopFrontBack then
			local hDist = (Vector4(0, pointLocalPosition.y, pointLocalPosition.z) - projPosOnArc):Norm()
			local vDist = pointLocalPosition.x - projPosOnArc.x
			local bottomRange = bottomTopFrontBack.x * thickness
			local topRange = bottomTopFrontBack.y * thickness
			local frontRange = bottomTopFrontBack.z * thickness
			local backRange = bottomTopFrontBack.w * thickness

			if vDist < bottomRange and vDist > -topRange and (dirOnPlanNorm <= radius and hDist < frontRange or radius < dirOnPlanNorm and hDist < backRange) and projAngleOnArc > -(angle * 0.5) and projAngleOnArc < angle * 0.5 then
				return projPosOnArc, projAngleOnArc, true
			end
		else
			local projOnArcSqrDist = (pointLocalPosition - projPosOnArc):SqrNorm()
			local halfThickness = thickness * 0.5

			if projOnArcSqrDist <= halfThickness * halfThickness and projAngleOnArc > -(angle * 0.5) and projAngleOnArc < angle * 0.5 then
				return projPosOnArc, projAngleOnArc, true
			end
		end
	end

	return projPosOnArc, projAngleOnArc, false
end

function IsPointInRect(point, rectGlobalMatrix, rectBottomLeft, rectTopRight)
	local pointLocalPosition = point

	if rectGlobalMatrix then
		pointLocalPosition = _FFILocalFuncs[158](rectGlobalMatrix) * (point - rectGlobalMatrix.T)
	end

	if rectBottomLeft.x < pointLocalPosition.x and rectBottomLeft.y < pointLocalPosition.y and pointLocalPosition.x < rectTopRight.x and pointLocalPosition.y < rectTopRight.y then
		return true
	end

	return false
end

function IsPointInBox(point, boxGlobalMatrix, boxBottomLeftBack, boxTopRightFront)
	local pointLocalPosition = point

	if boxGlobalMatrix then
		pointLocalPosition = _FFILocalFuncs[158](boxGlobalMatrix) * (point - boxGlobalMatrix.T)
	end

	if boxBottomLeftBack.x < pointLocalPosition.x and boxBottomLeftBack.y < pointLocalPosition.y and boxBottomLeftBack.z < pointLocalPosition.z and pointLocalPosition.x < boxTopRightFront.x and pointLocalPosition.y < boxTopRightFront.y and pointLocalPosition.z < boxTopRightFront.z then
		return true
	end

	return false
end

function TransformCylindricToCartesianCoord(cylindricPosition)
	local angle = cylindricPosition.x
	local distance = cylindricPosition.y
	local height = cylindricPosition.z

	return Vector4(math.sin(angle) * distance, height, -math.cos(angle) * distance)
end

function TransformCartesianToCylindricCoord(cartesianPosition)
	local dir = Vector2(cartesianPosition.x, cartesianPosition.z)
	local distance = dir:Norm()
	local height = cartesianPosition.y
	dir = dir:Normalize()
	local angle = math.atan2(dir.x, -dir.y)

	return Vector4(angle, distance, height)
end
