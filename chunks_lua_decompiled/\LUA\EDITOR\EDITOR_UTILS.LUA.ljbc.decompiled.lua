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

local Coordinates = {
	"x",
	"y",
	"z"
}
local Axes = {
	"I",
	"J",
	"K"
}
local BasisAxes = {
	Vector4(1, 0, 0, 0),
	Vector4(0, 1, 0, 0),
	Vector4(0, 0, 1, 0)
}

local function Assert(condition, message, ...)
	if not condition then
		_EngineFuncs[350](1, string.format(message, ...))
	end
end

local function GreaterThan(lhs, rhs)
	return rhs < lhs
end

local function Clamp(val, rangeMin, rangeMax)
	return math.min(math.max(val, rangeMin), rangeMax)
end

local function Lerp(a, b, t)
	return a + (b - a) * t
end

local function Select(cond, ifTrue, ifFalse)
	if cond then
		return ifTrue
	else
		return ifFalse
	end
end

local function Filter(sequence, pred)
	local output = {}

	for i = 1, #sequence do
		local elem = sequence[i]

		if pred(elem) then
			table.insert(output, elem)
		end
	end

	return output
end

local function Map(sequence, func)
	local output = {}

	for i = 1, #sequence do
		output[i] = func(sequence[i])
	end

	return output
end

local function MapFilter(sequence, func)
	local output = {}

	for i = 1, #sequence do
		local value = func(sequence[i])

		if value ~= nil then
			table.insert(output, value)
		end
	end

	return output
end

local function MapSet(set, func)
	local output = {}

	for elem, value in pairs(set) do
		local elem = func(elem, value)

		if elem ~= nil then
			table.insert(output, elem)
		end
	end

	return output
end

local function Merge(sequence, func)
	local output = {}

	for i = 1, #sequence do
		local valueSequence = func(sequence[i])

		for j = 1, #valueSequence do
			table.insert(output, valueSequence[j])
		end
	end

	return output
end

local function Find(sequence, func)
	for i = 1, #sequence do
		if func(sequence[i]) then
			return sequence[i]
		end
	end

	return nil
end

local function ForEach(sequence, func)
	for i = 1, #sequence do
		func(sequence[i])
	end
end

local function Append(sequenceDst, sequenceSrc)
	for i = 1, #sequenceSrc do
		table.insert(sequenceDst, sequenceSrc[i])
	end

	return sequenceDst
end

local function Clone(sequence)
	local output = {}

	for i = 1, #sequence do
		table.insert(output, sequence[i])
	end

	return output
end

local function Accumulate(sequence, init, func)
	for i = 1, #sequence do
		init = func(init, sequence[i])
	end

	return init
end

local function Any(sequence, func)
	for i = 1, #sequence do
		if func(sequence[i]) then
			return true
		end
	end

	return false
end

local function All(sequence, func)
	for i = 1, #sequence do
		if not func(sequence[i]) then
			return false
		end
	end

	return true
end

local function GetGreatest(sequence, getValue)
	local greatestIndex, greatestElem, greatestValue = nil

	for i = 1, #sequence do
		local elem = sequence[i]
		local value = getValue(elem)

		if greatestValue == nil or greatestValue < value then
			greatestIndex = i
			greatestElem = elem
			greatestValue = value
		end
	end

	return greatestElem, greatestIndex
end

local function GetSmallest(sequence, getValue, threshold)
	local smallestIndex, smallestElem = nil
	local smallestValue = threshold

	for i = 1, #sequence do
		local elem = sequence[i]
		local value = getValue(elem)

		if smallestValue == nil or value < smallestValue then
			smallestIndex = i
			smallestElem = elem
			smallestValue = value
		end
	end

	return smallestElem, smallestIndex
end

local function IsIn(sequence, value)
	return Any(sequence, function (elem)
		return elem == value
	end)
end

local function SetFromSequence(sequence)
	local set = {}

	for i = 1, #sequence do
		set[sequence[i]] = true
	end

	return set
end

local function GetMatrixAxes(matrix)
	return {
		matrix.I,
		matrix.J,
		matrix.K
	}
end

local function PermuteMatrix(transform, i, j, k)
	return Matrix(i, j, k, Vector4(0, 0, 0, 1)) * transform
end

local function PermuteMatrixRight(transform, iDst, jDst, kDst)
	local output = Matrix()
	output[iDst] = transform.I
	output[jDst] = transform.J
	output[kDst] = transform.K
	output.T = transform.T

	return output
end

local function TranslateMatrix(transform, translation)
	return Matrix(transform.I, transform.J, transform.K, transform.T + translation)
end

local function TranslateMatrixLocal(transform, localTranslation)
	return TranslateMatrix(transform, localTranslation * transform)
end

local function GetPositionInLocal(transform, coordinates)
	return transform.T + coordinates * transform
end

local function GetNearestAxis(axes, dir)
	local axis = GetGreatest(axes, function (axis)
		return math.abs(axis * dir)
	end)

	return axis * dir >= 0 and axis or -axis
end

local function GetNearestBasisAxis(dir)
	return GetNearestAxis(BasisAxes, dir)
end

local function GetPerpendicular(dir)
	local coord = GetSmallest(Coordinates, function (coord)
		return math.abs(dir[coord])
	end, math.huge)

	if coord == "x" then
		return Vector4(0, dir.z, -dir.y, 0)
	elseif coord == "y" then
		return Vector4(dir.z, 0, -dir.x, 0)
	else
		return Vector4(dir.y, -dir.x, 0, 0)
	end
end

local function SnapMatrixToAxis(transform, refAxis, threshold, rotationCenter)
	local axisOrder = {
		Vector4(0, 0, 1, 0),
		Vector4(1, 0, 0, 0),
		Vector4(0, 1, 0, 0),
		Vector4(0, 0, 1, 0),
		Vector4(1, 0, 0, 0)
	}

	for i = 1, #Axes do
		local axis = Axes[i]
		local normalizedAxis = transform[axis]:Normalize(true)
		local cosAngle = normalizedAxis * refAxis

		if threshold < math.abs(cosAngle) then
			local sign = cosAngle < 0 and -1 or 1
			local axis2 = Axes[i % 3 + 1]
			local axis3 = Axes[(i + 1) % 3 + 1]
			local newTransform = _FFILocalFuncs[145](refAxis * sign, transform[axis2], transform.T)
			newTransform = PermuteMatrixRight(newTransform, axis3, axis, axis2)
			newTransform = _FFILocalFuncs[118](newTransform, _FFILocalFuncs[119](transform))

			if rotationCenter ~= nil then
				local newCenter = rotationCenter * _FFILocalFuncs[159](transform) * newTransform
				newTransform.T = newTransform.T + rotationCenter - newCenter
			end

			return newTransform
		end
	end

	return transform
end

local function TransformFromTwoPoints(srcPoint, dstPoint, anchors)
	local numAnchors = #anchors

	if numAnchors == 0 then
		local offset = dstPoint - srcPoint

		return _FFILocalFuncs[151](offset)
	elseif numAnchors == 1 then
		local pivot = anchors[1]
		local srcAxis = srcPoint - pivot
		local dstAxis = dstPoint - pivot

		return _FFILocalFuncs[151](-pivot) * _FFILocalFuncs[152](_FFILocalFuncs[140](dstAxis, srcAxis)) * _FFILocalFuncs[151](pivot)
	else
		local pivot = anchors[1]
		local axis = (anchors[2] - pivot):Normalize(true)
		local srcAxis = _FFILocalFuncs[124](srcPoint - pivot, axis)
		local dstAxis = _FFILocalFuncs[124](dstPoint - pivot, axis)

		return _FFILocalFuncs[151](-pivot) * _FFILocalFuncs[152](_FFILocalFuncs[140](dstAxis, srcAxis)) * _FFILocalFuncs[151](pivot)
	end
end

local function AABBFromBounds(bvMin, bvMax)
	local center = (bvMax + bvMin) * 0.5
	local extends = (bvMax - bvMin) * 0.5

	return {
		Center = center,
		Extends = extends
	}
end

local function AABBFromPointList(pointList)
	local bvMin = pointList[1]
	local bvMax = pointList[1]

	for _, point in ipairs(pointList) do
		bvMin = _FFILocalFuncs[162](bvMin, point)
		bvMax = _FFILocalFuncs[161](bvMax, point)
	end

	return AABBFromBounds(bvMin, bvMax)
end

local function Sphere(center, radius)
	return {
		Center = center,
		Radius = radius
	}
end

local function IntersectPointAABB(point, aabb)
	local distance = point - aabb.Center

	return math.abs(distance.x) <= aabb.Extends.x and math.abs(distance.y) <= aabb.Extends.y and math.abs(distance.z) <= aabb.Extends.z
end

local function IntersectSphereAABB(sphere, aabb)
	local distance = sphere.Center - aabb.Center

	return math.abs(distance.x) <= aabb.Extends.x + sphere.Radius and math.abs(distance.y) <= aabb.Extends.y + sphere.Radius and math.abs(distance.z) <= aabb.Extends.z + sphere.Radius
end

local function Watch(transform, uiPos)
	return _FFILocalFuncs[151](uiPos) * transform
end

local function BeautifyText(text)
	text = string.gsub(text, "_", " ")

	return string.gsub(text, "([^- ])([A-Z][a-z])", "%1 %2")
end

local function PairsOrdered(map, sortingFunction)
	local a = {}

	for n in pairs(map) do
		table.insert(a, n)
	end

	table.sort(a, sortingFunction)

	local i = 0

	local function iter()
		i = i + 1

		if a[i] == nil then
			return nil
		else
			return a[i], map[a[i]]
		end
	end

	return iter
end

local function SetState(fsm, newNode, ...)
	fsm.CurrentNode = newNode
	fsm.State = {}

	if newNode.Enter ~= nil then
		newNode.Enter(fsm.State, fsm, ...)
	end
end

local function ChangeState(fsm, newNode, ...)
	if fsm.CurrentNode.Exit ~= nil then
		fsm.CurrentNode.Exit(fsm.State, fsm, ...)
	end

	SetState(fsm, newNode, ...)
end

local function UpdateState(fsm, ...)
	return fsm.CurrentNode.Update(fsm.State, fsm, ...)
end

local function InterLineLine(A, u, B, v, threshold)
	local w = u^v
	local AB = B - A
	local distance = math.abs(w * AB / w:Norm())

	if threshold < distance then
		return false, nil, distance
	end

	local n = w^v
	local d = AB * n / (u * n)

	return true, d, distance
end

local function InterLineLineNoThreshold(A, u, B, v)
	local w = u^v
	local AB = B - A
	local n = w^v
	local d = AB * n / (u * n)

	return d
end

local function InterLineAxis(A, u, B, v, threshold, length)
	local result, d = InterLineLine(A, u, B, v, threshold)

	return result and d >= 0 and d <= length, d
end

local function InterLinePlane(A, u, B, v)
	local AB = B - A
	local d = -(AB * u / (v * u))
	local P = B + d * v

	return d, (P - A):Norm()
end

local function InterLineCircle(A, n, i, j, B, v, min, max)
	local AB = B - A
	local d = -(AB * n / (v * n))
	local P = B + d * v
	local AP = P - A
	local dist = AP:Norm()

	if min and (dist < min or max < dist) then
		return false
	end

	local cosangle = AP * i / (dist * i:Norm())
	local angle = math.acos(cosangle)
	local cosangle = AP * j / (dist * j:Norm())

	if cosangle < 0 then
		angle = -angle
	end

	return true, d, dist, angle
end

local function ColorSelect(colorFalse, colorTrue, boolValue)
	return _FFILocalFuncs[163](colorFalse, colorTrue, boolValue and 1 or 0)
end

return {
	Assert = Assert,
	GreaterThan = GreaterThan,
	Clamp = Clamp,
	Lerp = Lerp,
	Select = Select,
	Filter = Filter,
	Map = Map,
	MapFilter = MapFilter,
	MapSet = MapSet,
	Merge = Merge,
	Find = Find,
	ForEach = ForEach,
	Append = Append,
	Clone = Clone,
	Accumulate = Accumulate,
	Any = Any,
	All = All,
	GetGreatest = GetGreatest,
	GetSmallest = GetSmallest,
	IsIn = IsIn,
	SetFromSequence = SetFromSequence,
	PairsOrdered = PairsOrdered,
	GetMatrixAxes = GetMatrixAxes,
	PermuteMatrix = PermuteMatrix,
	PermuteMatrixRight = PermuteMatrixRight,
	TranslateMatrix = TranslateMatrix,
	TranslateMatrixLocal = TranslateMatrixLocal,
	GetPositionInLocal = GetPositionInLocal,
	GetNearestAxis = GetNearestAxis,
	GetNearestBasisAxis = GetNearestBasisAxis,
	SnapMatrixToAxis = SnapMatrixToAxis,
	TransformFromTwoPoints = TransformFromTwoPoints,
	GetPerpendicular = GetPerpendicular,
	AABBFromBounds = AABBFromBounds,
	AABBFromPointList = AABBFromPointList,
	MergeAABB = MergeAABB,
	Sphere = Sphere,
	IntersectPointAABB = IntersectPointAABB,
	IntersectSphereAABB = IntersectSphereAABB,
	Watch = Watch,
	BeautifyText = BeautifyText,
	SetState = SetState,
	ChangeState = ChangeState,
	UpdateState = UpdateState,
	InterLineLine = InterLineLine,
	InterLineLineNoThreshold = InterLineLineNoThreshold,
	InterLineAxis = InterLineAxis,
	InterLinePlane = InterLinePlane,
	InterLineCircle = InterLineCircle,
	ColorSelect = ColorSelect
}
