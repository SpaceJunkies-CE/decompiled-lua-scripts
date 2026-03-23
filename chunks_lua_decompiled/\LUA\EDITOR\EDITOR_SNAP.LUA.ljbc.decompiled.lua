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

local function IterVisible(scene)
	local objectNumber = _CScript.S08081604352425379654006602349857039842514(scene.EditorMediaIndex) - 1

	local function iter(state, rank)
		if scene.EditorMediaIndex == scene.MediaIndex then
			for i = rank + 1, objectNumber do
				if _CScript.S08271722344273189530440202349857039(scene.EditorMediaIndex, i) then
					return i
				end
			end
		end
	end

	return iter, nil, -1
end

local function GetObjectsIntersectBVList(bvList, excludedObjects)
	excludedObjects = excludedObjects or {}
	local objects = {}

	for _, scene in ipairs(world) do
		if not excludedObjects[scene] and scene.Loaded and scene.EditorMediaIndex ~= nil then
			local sceneObjects = {}

			for i in IterVisible(scene) do
				local obb = _FFILocalFuncs[98](scene.EditorMediaIndex, i)

				for _, bv in ipairs(bvList) do
					if _CScript.S004916995166159860833701023498570398425(bv, obb) then
						table.insert(sceneObjects, i)

						break
					end
				end
			end

			if next(sceneObjects) then
				objects[scene] = sceneObjects
			end
		end
	end

	return objects
end

local function ProjPointOnPlane(plane, point)
	local u = math.min(math.max(plane.I * (point - plane.T) / plane.I:SqrNorm(), -1), 1)
	local v = math.min(math.max(plane.J * (point - plane.T) / plane.J:SqrNorm(), -1), 1)

	return plane.T + plane.I * u + plane.J * v
end

local function GetSnapPlanScore(handPosition, scenePlane, worldPlane, snapDistance)
	local dot = scenePlane.K * worldPlane.K

	if math.abs(dot) < 0.96875 then
		return 0
	end

	local sceneRefPoint = handPosition + scenePlane.K * (scenePlane.T - handPosition) * scenePlane.K
	local worldRefPoint = ProjPointOnPlane(worldPlane, sceneRefPoint)
	sceneRefPoint = ProjPointOnPlane(scenePlane, worldRefPoint)
	local dist = (worldRefPoint - sceneRefPoint):Norm()

	if snapDistance < dist then
		return 0
	end

	return (snapDistance - dist) / snapDistance + scenePlane.K.x * 0.005 + 0.005 + scenePlane.K.y * 0.005 + 0.005 + scenePlane.K.z * 0.005 + 0.005
end

local ObjectPlanesCache = {}

local function GetObjectPlanes(scene, objects, minSurface)
	if ObjectPlanesCache[scene.EditorMediaIndex] == nil then
		local scenePlanes = {}
		local sceneTransformInv = _FFILocalFuncs[159](scene.Matrix)

		for i in IterVisible(scene) do
			local localToScene = _EngineFuncs[285](scene.EditorMediaIndex, i) * sceneTransformInv
			local planes = _EngineFuncs[310](scene.EditorMediaIndex, i)
			scenePlanes[i] = {}

			for _, plane in ipairs(planes) do
				table.insert(scenePlanes[i], plane * localToScene)
			end
		end

		ObjectPlanesCache[scene.EditorMediaIndex] = scenePlanes
	end

	minSurface = minSurface or 0
	local scenePlanesWorld = {}

	if objects ~= nil then
		for _, object in ipairs(objects) do
			local objectPlanes = ObjectPlanesCache[scene.EditorMediaIndex][object]

			for _, plane in ipairs(objectPlanes) do
				if minSurface <= plane.I:Norm() * plane.J:Norm() * 4 then
					table.insert(scenePlanesWorld, plane * scene.Matrix)
				end
			end
		end
	else
		for _, objectPlanes in pairs(ObjectPlanesCache[scene.EditorMediaIndex]) do
			for _, plane in ipairs(objectPlanes) do
				if minSurface <= plane.I:Norm() * plane.J:Norm() * 4 then
					table.insert(scenePlanesWorld, plane * scene.Matrix)
				end
			end
		end
	end

	return scenePlanesWorld
end

local function SnapToPlane(sceneTransform, origin, scenePlaneLocal, worldPlane, excludedDirs, exactPos)
	local scenePlaneWorld = scenePlaneLocal * sceneTransform
	local worldNormal = worldPlane.K * scenePlaneWorld.K < 0 and -worldPlane.K or worldPlane.K
	local quat = _FFILocalFuncs[140](worldNormal, scenePlaneWorld.K)

	if exactPos then
		local newMatrix = sceneTransform * _FFILocalFuncs[151](-scenePlaneWorld.T) * _FFILocalFuncs[152](quat) * _FFILocalFuncs[151](worldPlane.T)

		return newMatrix
	else
		local newMatrix = sceneTransform * _FFILocalFuncs[151](-origin) * _FFILocalFuncs[152](quat) * _FFILocalFuncs[151](origin)
		local restrictedNormal = worldNormal

		for _, dir in ipairs(excludedDirs) do
			restrictedNormal = restrictedNormal - restrictedNormal * dir * dir

			restrictedNormal:Normalize()
		end

		local sceneCenterWorld = scenePlaneLocal.T * newMatrix
		local worldPlaneDot = worldNormal * worldPlane.T
		local sceneDot = worldNormal * sceneCenterWorld
		local restrictedDot = restrictedNormal * worldNormal
		local offset = (worldPlaneDot - sceneDot) / restrictedDot
		newMatrix.T = newMatrix.T + offset * restrictedNormal

		return newMatrix
	end
end

local function IsPlaneValid(plane, excludedDirs)
	for _, dir in ipairs(excludedDirs) do
		if math.abs(plane.K * dir) > math.sqrt(2) / 2 then
			return false
		end
	end

	return true
end

local function GetBestPlanePair(handPosition, sceneTransform, scenePlanes, worldPlanes, excludedDirs)
	local bestPlanPair = nil
	local bestScore = 0

	for _, scenePlane in ipairs(scenePlanes) do
		for _, worldPlane in ipairs(worldPlanes) do
			if IsPlaneValid(worldPlane, excludedDirs) then
				local score = GetSnapPlanScore(handPosition, scenePlane * sceneTransform, worldPlane, 5 * GetWorldScale())

				if bestScore < score then
					bestPlanPair = {
						scenePlane = scenePlane,
						worldPlane = worldPlane
					}
					bestScore = score
				end
			end
		end
	end

	return bestPlanPair
end

local function SnapToPlanesList(handPosition, scene, worldPlanes)
	local scenePlanes = GetObjectPlanes(scene)
	local sceneTransformInv = _FFILocalFuncs[159](scene.Matrix)

	for index, plane in ipairs(scenePlanes) do
		scenePlanes[index] = plane * sceneTransformInv
	end

	local excludedDirs = {}
	local sceneTransform = nil

	while true do
		local localToWorld = sceneTransform or scene.Matrix
		local pair = GetBestPlanePair(handPosition, localToWorld, scenePlanes, worldPlanes, excludedDirs)

		if pair == nil then
			break
		end

		sceneTransform = SnapToPlane(localToWorld, handPosition, pair.scenePlane, pair.worldPlane, excludedDirs, false)

		table.insert(excludedDirs, pair.worldPlane.K)
	end

	return sceneTransform
end

local function SnapToObjectsList(handPosition, scene, worldObjects)
	local minSurface = 0

	for i in IterVisible(scene) do
		local bvMin, bvMax = _EngineFuncs[283](scene.EditorMediaIndex, i)
		local size = bvMax - bvMin
		local surfaceX = size.y * size.z
		local surfaceY = size.z * size.x
		local surfaceZ = size.x * size.y
		minSurface = math.max(minSurface, math.min(surfaceX, surfaceY, surfaceZ))
	end

	local worldPlanes = {}

	for scene, objects in pairs(worldObjects) do
		AppendTable(worldPlanes, GetObjectPlanes(scene, objects, minSurface * 0.1))
	end

	return SnapToPlanesList(handPosition, scene, worldPlanes)
end

function SnapMatrixToObjects(handPosition, scene, excludedObjects)
	local sceneBoxes = {}
	local scaledSceneBoxes = {}

	for i in IterVisible(scene) do
		local obb = _FFILocalFuncs[98](scene.EditorMediaIndex, i)

		table.insert(sceneBoxes, obb)
		table.insert(scaledSceneBoxes, obb * 2)
	end

	local objectList = GetObjectsIntersectBVList(scaledSceneBoxes, excludedObjects)

	return SnapToObjectsList(handPosition, scene, objectList)
end
