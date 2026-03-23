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

local function IterObjects(scene)
	local objectRankMax = scene.EditorMediaIndex ~= nil and _CScript.S08081604352425379654006602349857039842514(scene.EditorMediaIndex) - 1 or -1

	local function iter(state, rank)
		for i = rank + 1, objectRankMax do
			if _CScript.S08271722344273189530440202349857039(scene.EditorMediaIndex, i) then
				return i
			end
		end
	end

	return iter, nil, -1
end

local function GetBounds(scene)
	return _FFILocalFuncs[86](scene.EditorMediaIndex), _FFILocalFuncs[87](scene.EditorMediaIndex)
end

local function GetAABB(scene)
	local bvMin, bvMax = GetBounds(scene)

	return Utils.AABBFromBounds(bvMin, bvMax)
end

local function GetVolume(scene)
	local sceneVolume = 0

	for objectIndex in IterObjects(scene) do
		local obb = _FFILocalFuncs[98](scene.EditorMediaIndex, objectIndex)
		local objectVolume = obb.I:Norm() * obb.J:Norm() * obb.K:Norm()
		sceneVolume = sceneVolume + objectVolume
	end

	return sceneVolume
end

local function GetAIs(scene)
	if not scene.Loaded then
		return {}
	end

	return Utils.MapFilter(scene.Objects, function (object)
		return object.LUAMediaIndex and {
			MediaIndex = object.LUAMediaIndex,
			Name = object.LUA
		}
	end)
end

local function ContainsPointFast(scene, point, minSize)
	if scene.EditorMediaIndex == nil then
		return false
	end

	_CScript.S07370095462542705278295602349857("Compute AABB")

	local aabb = GetAABB(scene)

	if minSize ~= nil then
		aabb.Extends = _FFILocalFuncs[161](aabb.Extends, Vector4(minSize, minSize, minSize))
	end

	_CScript.S0739085425373811416208320234985()

	return Utils.IntersectPointAABB(point, aabb)
end

local function ContainsPointPrecise(scene, point, minSize)
	minSize = minSize or 0
	local minExtends = Vector4(minSize, minSize, minSize)

	for objectIndex in IterObjects(scene) do
		local obb = _FFILocalFuncs[98](scene.EditorMediaIndex, objectIndex, minExtends)
		local obbInv = _FFILocalFuncs[159](obb)
		local localPoint = point * obbInv

		if math.abs(localPoint.x) <= 1 and math.abs(localPoint.y) <= 1 and math.abs(localPoint.z) <= 1 then
			return true
		end
	end

	return false
end

local function IntersectSphereFast(scene, sphere)
	if scene.EditorMediaIndex == nil then
		return false
	end

	local aabb = GetAABB(scene)

	return Utils.IntersectSphereAABB(sphere, aabb)
end

local function IntersectSpherePrecise(scene, sphere)
	for objectIndex in IterObjects(scene) do
		local obb = _FFILocalFuncs[98](scene.EditorMediaIndex, objectIndex)
		obb.I = obb.I * (obb.I:Norm() + sphere.Radius) / obb.I:Norm()
		obb.J = obb.J * (obb.J:Norm() + sphere.Radius) / obb.J:Norm()
		obb.K = obb.K * (obb.K:Norm() + sphere.Radius) / obb.K:Norm()
		local obbInv = _FFILocalFuncs[159](obb)
		local localPoint = sphere.Center * obbInv

		if math.abs(localPoint.x) <= 1 and math.abs(localPoint.y) <= 1 and math.abs(localPoint.z) <= 1 then
			return true
		end
	end

	return false
end

local function GetObjectDistanceToPoint(scene, objectIndex, point)
	local bvMin, bvMax = _EngineFuncs[284](scene.EditorMediaIndex, objectIndex)
	local toAABB = _FFILocalFuncs[162](bvMin - point, point - bvMax)
	local dist = toAABB:Norm()

	if toAABB.x <= 0 and toAABB.y <= 0 and toAABB.z <= 0 then
		dist = -dist
	end

	return dist
end

local function GetNearestObject(scene, point)
	local nearestObject, nearestDist = nil

	for objectIndex in IterObjects(scene) do
		local dist = GetObjectDistanceToPoint(scene, objectIndex, point)

		if nearestDist == nil or dist < nearestDist then
			nearestObject = objectIndex
			nearestDist = dist
		end
	end

	return nearestObject
end

local function GetNearestVertex(scene, point, sqrRadius)
	local nearestVertex = nil
	local nearestSqrDist = sqrRadius

	for objectIndex in IterObjects(scene) do
		local vertex = _FFILocalFuncs[164](scene.EditorMediaIndex, objectIndex, point)
		local vertexSqrDist = (vertex - point):SqrNorm()

		if nearestSqrDist == nil or vertexSqrDist < nearestSqrDist then
			nearestVertex = vertex
			nearestSqrDist = vertexSqrDist
		end
	end

	return nearestVertex, nearestSqrDist
end

local function MoveToObjectTransform(scene, objectIndex, objectToGlobal)
	local oldMatrix = _EngineFuncs[285](scene.EditorMediaIndex, objectIndex)
	local transform = _FFILocalFuncs[159](oldMatrix) * objectToGlobal
	scene.Matrix = scene.Matrix * transform

	_EngineFuncs[286](scene.EditorMediaIndex, scene.Matrix)
end

local function Move(scene, newTransform)
	scene.Matrix = newTransform

	if scene.EditorMediaIndex ~= nil then
		_EngineFuncs[286](scene.EditorMediaIndex, scene.Matrix)
	end

	if scene.Plugs ~= nil then
		for _, plug in ipairs(scene.Plugs) do
			if plug.Matrix ~= nil then
				if plug.Object ~= nil then
					plug.Matrix = _EngineFuncs[285](scene.EditorMediaIndex, plug.Object)
				elseif plug.LocalMatrix ~= nil then
					plug.Matrix = plug.LocalMatrix * scene.Matrix
				end
			end
		end
	end

	for _, link in ipairs(scene.Links or {}) do
		if link.Name ~= nil then
			local child = GetSceneChild(scene, link.Name)

			if child ~= nil then
				local childMatrix = link.SrcPlug * scene.Matrix

				Move(child, childMatrix)
			end
		end
	end
end

local function ResetLocalTransform(scene)
	for objectIndex in IterObjects(scene) do
		_CScript.S07840624901410160186188502349857039842514632527(scene.EditorMediaIndex, objectIndex)
	end

	if scene.MediaIndex == scene.EditorMediaIndex then
		for _, object in ipairs(scene.Objects) do
			if object.Object ~= nil and object.LocalMatrix ~= nil then
				_CScript.S0856056368962943671936970234985703984251(scene.EditorMediaIndex, object.Object, object.LocalMatrix)
			end
		end
	end

	_EngineFuncs[286](scene.EditorMediaIndex, scene.Matrix)
end

local function ResetObjects(scene, refPoint)
	if scene.EditorMediaIndex ~= nil then
		local nearestObject = GetNearestObject(scene, refPoint)

		if nearestObject ~= nil then
			local objectMatrix = _EngineFuncs[285](scene.EditorMediaIndex, nearestObject)

			ResetLocalTransform(scene)
			MoveToObjectTransform(scene, nearestObject, objectMatrix)
		else
			ResetLocalTransform(scene)
		end
	end
end

local function GetChilds(scene)
	return Utils.MapFilter(scene.Links or {}, function (link)
		if link.Name ~= nil then
			return GetSceneChild(scene, link.Name)
		end
	end)
end

local layerAIs = {
	[3] = {
		"AI_LIGHT",
		"AI_NEON",
		"AI_NEON_LITE",
		"AI_LIGHT_FULL"
	},
	[4] = {
		"AI_PROBELIGHT"
	},
	[5] = {
		"AI_TRIGGERAREA",
		"AI_OBJECT_CLOUD"
	},
	[6] = {
		"AI_3DDECALS"
	},
	[7] = {
		"AI_GAME_AREA"
	}
}
local aiToLayer = {}

for layer, aiList in pairs(layerAIs) do
	for _, ai in ipairs(aiList) do
		aiToLayer[ai] = layer
	end
end

local function GetLayer(scene)
	if not scene.Loaded then
		return nil
	end

	if scene.Parent == nil then
		return 8
	end

	if scene.DecalMask == 8 then
		return 6
	end

	local layer = 1

	for _, object in ipairs(scene.Objects) do
		if object.LUA ~= nil then
			if aiToLayer[object.LUA] ~= nil then
				return aiToLayer[object.LUA]
			elseif object.LUA ~= "AI_STATIC" then
				layer = 2
			end
		end
	end

	return layer
end

local function GetUserlayer(scene)
	local baseName = GetObjectBaseName(scene.NetName)

	return SceneLayers[baseName] or "-Default-"
end

local function GetObjectIOTransform(luaMediaIndex, cameraMatrix, up)
	local objectTransform = _EngineFuncs[357](luaMediaIndex, "this", "Matrix")

	Utils.Assert(objectTransform ~= nil, "Can't retrieve the matrix for the object %d (%s)", luaMediaIndex, _EngineFuncs[295](luaMediaIndex))

	objectTransform = _FFILocalFuncs[143](objectTransform)
	local toCamera = (objectTransform.T - cameraMatrix.T):Normalize(true)
	local axes = Utils.GetMatrixAxes(objectTransform)
	axes = Utils.Filter(axes, function (axis)
		return math.abs(axis * up) < 0.99
	end)
	local forward = Utils.GetNearestAxis(axes, toCamera)

	return _FFILocalFuncs[145](forward, up, objectTransform.T)
end

local function ConvertIO(objectNetName, ioList, processLinks)
	local ios = {}

	for slotName, info in pairs(ioList or {}) do
		local ioObject = {
			ObjectNetName = objectNetName,
			SlotName = slotName,
			Position = Vector4(),
			Id = string.format("%s|%s", objectNetName, slotName)
		}

		if processLinks then
			ioObject.Links = Utils.Map(info, function (link)
				local netName = _EngineFuncs[357](link.Dest, "this", "NetName")

				return {
					DestNetName = netName,
					SlotName = link.Slot,
					Id = string.format("%s|%s", netName, link.Slot)
				}
			end)
		end

		table.insert(ios, ioObject)
	end

	return ios
end

local function GetObjectInputsOutputs(luaMediaIndex)
	local inputs = _EngineFuncs[357](luaMediaIndex, "InputsDesc")
	local outputs = _EngineFuncs[357](luaMediaIndex, "OutputsDesc")

	if inputs == nil and outputs == nil then
		return nil
	end

	local objectNetName = _EngineFuncs[357](luaMediaIndex, "this", "NetName")

	return ConvertIO(objectNetName, inputs, false), ConvertIO(objectNetName, outputs, true)
end

local function GetPlugs(scene)
	return scene.Plugs or {}
end

local function GetPlugTransform(srcPlug, dstPlug)
	local matrix = srcPlug.Matrix
	matrix = Utils.SnapMatrixToAxis(matrix, dstPlug.Matrix.I, 0.7071, matrix.T)
	matrix = Utils.SnapMatrixToAxis(matrix, dstPlug.Matrix.J, 0.7071, matrix.T)
	matrix = Utils.SnapMatrixToAxis(matrix, dstPlug.Matrix.K, 0.7071, matrix.T)
	matrix.T = dstPlug.Matrix.T

	return _FFILocalFuncs[159](srcPlug.Matrix) * matrix
end

local function GetGizmos(scene, isSelected, highlight)
	if not scene.Loaded then
		return {}
	end

	local gizmoList = {}
	local color = Vector4(1, 0, 0, 1)

	if isSelected then
		color = Vector4(1, 1, 0, 1)
	elseif highlight and highlight[scene.NetName] then
		color = highlight[scene.NetName].Color
	end

	local sceneLuaList = Utils.MapFilter(scene.Objects, function (object)
		return object.LUAMediaIndex and {
			NetName = object.NetName,
			LuaMediaIndex = object.LUAMediaIndex,
			LuaFile = object.LUA
		}
	end)

	for _, luaInfos in ipairs(sceneLuaList) do
		local gizmos = _EngineFuncs[357](luaInfos.LuaMediaIndex, "GizmosPoint")
		local gizmosPoints = Utils.MapSet(gizmos or {}, function (name, callbacks)
			if callbacks.isVisible and not _EngineFuncs[357](luaInfos.LuaMediaIndex, callbacks.isVisible) then
				return nil
			end

			return {
				Size = 0.5,
				SceneMat = scene.Matrix,
				SceneNetName = scene.NetName,
				Lua = luaInfos.LuaMediaIndex,
				NetName = luaInfos.NetName,
				Name = name,
				Label = name,
				Color = color,
				GetLocalMat = _EngineFuncs[357](luaInfos.LuaMediaIndex, callbacks.getLocalMat),
				SetLocalMat = callbacks.setLocalMat and function (localMat)
					_EngineFuncs[356](luaInfos.LuaMediaIndex, callbacks.setLocalMat, localMat)
				end,
				Click = callbacks.on_click and function ()
					_EngineFuncs[356](luaInfos.LuaMediaIndex, callbacks.on_click)
				end
			}
		end)

		Utils.Append(gizmoList, gizmosPoints)
	end

	return gizmoList
end

local function GetLuaWithProperties(scene)
	if not scene.Loaded then
		return {}
	end

	local luaWithProperties = Utils.MapFilter(scene.Objects, function (object)
		return object.LUAMediaIndex and _EngineFuncs[357](object.LUAMediaIndex, "Properties") and {
			NetName = object.NetName,
			LuaMediaIndex = object.LUAMediaIndex,
			LuaFile = object.LUA
		}
	end)

	return luaWithProperties
end

local function GetProperties(luaMediaIndex)
	local watchParams = _EngineFuncs[357](luaMediaIndex, "Properties")

	return Utils.MapSet(watchParams or {}, function (name, callbacks)
		return {
			Lua = luaMediaIndex,
			Name = name,
			TypeValue = callbacks.typeValue,
			Value = _EngineFuncs[357](luaMediaIndex, callbacks.getValue),
			Range = callbacks.getRange and _EngineFuncs[357](luaMediaIndex, callbacks.getRange),
			SetValue = function (value)
				_EngineFuncs[356](luaMediaIndex, callbacks.setValue, value)
			end
		}
	end)
end

local function GetObjectWatchTransform(handTransform)
	return _FFILocalFuncs[145](-handTransform.I, handTransform.J, handTransform.T) * 0.1
end

local function IsLoaded(scene)
	return scene.Loaded
end

local function Create(serializedScene)
	local sceneId = InstanciateLink(serializedScene.Data, serializedScene.Parent)

	Utils.Assert(sceneId ~= nil, "Can't create scene \":%s\"", serializedScene.Data.Name)
	AddInputOutputList(serializedScene.Io, serializedScene.Parent)

	return WORLD_AI_GetSceneFromSceneId(sceneId)
end

local function Delete(scene)
	WORLD_AI_DestroyScene(scene)
	WORLD_AI_DestroyPendingMedia()
end

local function Serialize(scene)
	local name = GetObjectBaseName(scene.NetName)
	local validName = {
		[name] = true
	}
	local ioList = CreateIOFromValidName(validName, scene.Parent)

	if scene.Parent ~= "" then
		local parent = NetNameToScene[scene.Parent]

		if parent == nil then
			_EngineFuncs[351]("Parent not in netNameToScene")
		end

		local parentMatrixInv = _FFILocalFuncs[159](parent.Matrix)

		return {
			Data = CreateLinkFromScene(scene, parentMatrixInv, scene.Parent),
			Io = ioList,
			Parent = scene.Parent
		}
	else
		return {
			Parent = "",
			Data = CreateLinkFromScene(scene),
			Io = ioList
		}
	end
end

local function Duplicate(scene, newNames)
	local serializedScene = Serialize(scene)
	serializedScene.Data.Name = newNames[serializedScene.Data.Name]

	for index, io in ipairs(serializedScene.Io) do
		local baseSrc, suffixSrc = string.match(io.Src.Object, "([^:]*)(:.*)")
		local newSrc = newNames[baseSrc]

		if newSrc then
			io.Src.Object = newSrc .. suffixSrc
		end

		local baseDest, suffixDest = string.match(io.Dest.Object, "([^:]*)(:.*)")
		local newDest = newNames[baseDest]

		if newDest then
			io.Dest.Object = newDest .. suffixDest
		end

		if newDest and newSrc and serializedScene.Data.Name == newDest then
			table.remove(serializedScene.Io, index)
		end
	end

	return Create(serializedScene)
end

local function Reload(scene)
	local serializedScene = Serialize(scene)

	Delete(scene)

	return Create(serializedScene)
end

return {
	IterObjects = IterObjects,
	GetBounds = GetBounds,
	GetAABB = GetAABB,
	GetVolume = GetVolume,
	GetAIs = GetAIs,
	ContainsPointFast = ContainsPointFast,
	ContainsPointPrecise = ContainsPointPrecise,
	IntersectSphereFast = IntersectSphereFast,
	IntersectSpherePrecise = IntersectSpherePrecise,
	GetNearestVertex = GetNearestVertex,
	MoveToObjectTransform = MoveToObjectTransform,
	Move = Move,
	ResetLocalTransform = ResetLocalTransform,
	ResetObjects = ResetObjects,
	GetChilds = GetChilds,
	GetLayer = GetLayer,
	GetUserlayer = GetUserlayer,
	GetObjectIOTransform = GetObjectIOTransform,
	GetObjectInputsOutputs = GetObjectInputsOutputs,
	GetPlugs = GetPlugs,
	GetPlugTransform = GetPlugTransform,
	GetGizmos = GetGizmos,
	GetLuaWithProperties = GetLuaWithProperties,
	GetProperties = GetProperties,
	GetObjectWatchTransform = GetObjectWatchTransform,
	IsLoaded = IsLoaded,
	Create = Create,
	Delete = Delete,
	DeleteByNetName = DeleteByNetName,
	Serialize = Serialize,
	Duplicate = Duplicate,
	Reload = Reload
}
