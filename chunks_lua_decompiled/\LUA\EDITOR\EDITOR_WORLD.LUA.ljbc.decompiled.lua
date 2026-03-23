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
local Scene = IncludeLib("SCENE")
local Render = IncludeLib("RENDER")
local World = nil
local editorFbxToRender = _CScript.S04260337395015127791801002349857("[I] WorldEditorFbxToRender.BAG")
local PropertyWidget, EditedPrefab = nil
local ModifiedPrefab = {}
local Layers = {}
local EditableScenes = {}
local VisibleScenes = {}
local DynamicScenes = {}
local LockedScenes = {}
local GizmoEditableScenes = {}
local PropertyEditableScenes = {}
local UserLayersFlags = {}
LayersDirty = true

for layer = 1, 8 do
	if layer == 3 or layer == 4 then
		Layers[layer] = 0
	elseif layer == 8 then
		Layers[layer] = 1
	else
		Layers[layer] = bit.bor(1, 2)
	end
end

local function GetLockedScenes()
	return LockedScenes
end

function PushEditorBag()
	_FFILocalFuncs[90](editorFbxToRender)
	_CScript.S0033056205402434052592580234985(FBX_LIST_BAG, editorFbxToRender)
end

local function BuildEditorRenderList()
	for i, scene in ipairs(VisibleScenes) do
		if scene.EditorMediaIndex ~= nil then
			_EngineFuncs[391](editorFbxToRender, scene.EditorMediaIndex)
		end
	end

	_CScript.S0037115301515475976860730234(editorFbxToRender)
end

local function IsSceneInRoot(scene)
	local parent = NetNameToScene[scene.Parent]

	return parent == EditedPrefab
end

local function IsSceneInRootHierarchy(scene)
	while scene ~= nil do
		local parent = NetNameToScene[scene.Parent]

		if parent == EditedPrefab then
			return true
		end

		scene = parent
	end

	return false
end

local function GetLayerFlags(layer)
	if type(layer) == "string" then
		if UserLayersFlags[layer] == nil then
			UserLayersFlags[layer] = bit.bor(1, 2)
		end

		return UserLayersFlags[layer]
	else
		return Layers[layer]
	end
end

local function SetLayerFlags(layer, flags)
	if type(layer) == "string" then
		UserLayersFlags[layer] = flags
	else
		Layers[layer] = flags
	end

	LayersDirty = true

	SetEditorParamsDirty()
end

local function GetLayerFlagsList()
	local flagsList = {}

	for layer = 1, 7 do
		flagsList[layer] = Layers[layer]
	end

	for layer, flags in pairs(UserLayersFlags) do
		flagsList[layer] = flags
	end

	return flagsList
end

local function GetLayersList()
	return WorldLayersList
end

local function GetUniqueLayerName(name)
	local layerSet = {}

	for _, layerName in ipairs(WorldLayersList) do
		layerSet[layerName] = true
	end

	local counter = 1
	local uniqueName = name

	while true do
		if not layerSet[uniqueName] then
			return uniqueName
		end

		counter = counter + 1
		uniqueName = string.format("%s #%s", name, counter)
	end
end

local function CreateNewLayer(name)
	local layerName = GetUniqueLayerName(name)

	table.insert(WorldLayersList, layerName)
	table.sort(WorldLayersList)
end

local function DeleteLayer(name)
	for i, layerName in ipairs(WorldLayersList) do
		if layerName == name then
			for objectName, objLayerName in pairs(SceneLayers) do
				if objLayerName == layerName then
					SceneLayers[objectName] = nil
				end
			end

			table.remove(WorldLayersList, i)
			table.sort(WorldLayersList)

			LayersDirty = true

			return
		end
	end
end

local function GetLayerObjectList(layerName)
	local sceneLayers = EditedPrefab == nil and SceneLayers or EditedPrefab.SceneLayers
	local objectList = {}

	for objectName, objLayerName in pairs(sceneLayers) do
		if objLayerName == layerName then
			table.insert(objectList, objectName)
		end
	end

	return objectList
end

local function AddSceneListToLayer(layerName, sceneList)
	local sceneLayers = nil

	if EditedPrefab == nil then
		sceneLayers = SceneLayers
	else
		sceneLayers = EditedPrefab.SceneLayers or {}
		EditedPrefab.SceneLayers = sceneLayers
	end

	local newLayerName = layerName ~= "-Default-" and layerName or nil

	for _, scene in ipairs(sceneList) do
		local baseName = GetObjectBaseName(scene.NetName)
		sceneLayers[baseName] = newLayerName
	end

	LayersDirty = true
end

local function IsLayerUnloaded(layerName)
	return ExcludedLayers[layerName]
end

local function LoadLayer(layerName)
	WORLD_AI_LoadLayer(layerName)
end

local function RenameLayer(oldLayerName, newLayerName)
	for index, layerName in ipairs(WorldLayersList) do
		if layerName == oldLayerName then
			table.remove(WorldLayersList, index)

			break
		end
	end

	newLayerName = GetUniqueLayerName(newLayerName)

	table.insert(WorldLayersList, newLayerName)
	table.sort(WorldLayersList)

	for objectName, objLayerName in pairs(SceneLayers) do
		if objLayerName == oldLayerName then
			SceneLayers[objectName] = newLayerName
		end
	end

	if ExcludedLayers[oldLayerName] then
		ExcludedLayers[oldLayerName] = nil
		ExcludedLayers[newLayerName] = true
	end

	UserLayersFlags[newLayerName] = UserLayersFlags[oldLayerName]
	UserLayersFlags[oldLayerName] = nil
	LayersDirty = true

	SaveEditorParams()
end

local function GetRootScene(scene)
	while scene ~= nil do
		local parent = NetNameToScene[scene.Parent]

		if parent == nil or parent == EditedPrefab then
			return scene
		end

		scene = parent
	end

	return nil
end

local function GetNearestScene(referencePoint, excludedScenes, excludedPoint)
	_CScript.S07370095462542705278295602349857("Get Nearest Scene")

	local sceneList = {}
	local layerFlags = bit.bor(1, 2)
	local minSize = 2 * World.Scale
	excludedScenes = excludedScenes or {}

	for _, scene in ipairs(EditableScenes) do
		if not excludedScenes[scene] and Scene.ContainsPointFast(scene, referencePoint, minSize) and (not excludedPoint or not Scene.ContainsPointFast(scene, excludedPoint, minSize)) and Scene.ContainsPointPrecise(scene, referencePoint, minSize) then
			table.insert(sceneList, scene)
		end
	end

	local smallest = GetRootScene(Utils.GetSmallest(sceneList, Scene.GetVolume))

	_CScript.S0739085425373811416208320234985()

	return smallest
end

local function GetScenesInSphere(sphere)
	local sceneList = {}
	local layerFlags = bit.bor(1, 2)

	for _, scene in ipairs(EditableScenes) do
		if Scene.IntersectSphereFast(scene, sphere) and Scene.IntersectSpherePrecise(scene, sphere) then
			table.insert(sceneList, scene)
		end
	end

	return Utils.Map(sceneList, GetRootScene)
end

local function GetAllScenes()
	local copy = {}

	AppendTable(copy, EditableScenes)

	return copy
end

local function GetSceneByNetName(netName)
	return NetNameToScene[netName]
end

local function GetUniqueName(baseName, parentName, forbiddenNames)
	parentName = parentName or ""
	forbiddenNames = forbiddenNames or {}
	local netName = GetObjectNetName(baseName, parentName)

	if forbiddenNames[baseName] == nil and GetSceneByNetName(netName) == nil then
		return baseName
	end

	local counter = 1

	while true do
		netName = GetObjectNetName(baseName .. counter, parentName)

		if forbiddenNames[baseName .. counter] == nil and GetSceneByNetName(netName) == nil then
			return baseName .. counter
		end

		counter = counter + 1
	end
end

local function DuplicateScenes(sceneList)
	local newNames = {}
	local reservedNames = {}

	Utils.Map(sceneList, function (scene)
		local baseName = string.match(scene.TemplateName, "([^/]+)$")
		local newName = GetUniqueName(baseName, EditedPrefab and EditedPrefab.NetName, reservedNames)
		reservedNames[newName] = true
		newNames[GetObjectBaseName(scene.NetName)] = newName
	end)

	local newSceneList = Utils.Map(sceneList, function (scene)
		local layerName = Scene.GetUserlayer(scene)
		local scene = Scene.Duplicate(scene, newNames)

		if EditedPrefab ~= nil then
			local parentMatrixInv = _FFILocalFuncs[159](EditedPrefab.Matrix)
			local link = CreateLinkFromScene(scene, parentMatrixInv, EditedPrefab.NetName)

			table.insert(EditedPrefab.Links, link)
		end

		AddSceneListToLayer(layerName, {
			scene
		})

		return scene
	end)

	return newSceneList
end

local function TemplateMatch(filename)
	return string.match(filename, "(.*)%.[Tt][Pp][Ll]")
end

local function templateMatchLowerCase(filename)
	return string.match(string.lower(filename), "(.*)%.tpl")
end

local function GetTemplateList(prefix, lowerCase)
	local list = _EngineFuncs[259]("./DATA/TEMPLATES/" .. prefix)

	return Utils.MapFilter(list, lowerCase and templateMatchLowerCase or TemplateMatch)
end

local function Instanciate(templateName, transform)
	if EditedPrefab ~= nil then
		local dependencies = GetChildrenTemplates(templateName)

		if EditedPrefab.TemplateName == templateName or dependencies[EditedPrefab.TemplateName] == true then
			_EngineFuncs[351](string.format("Fail to add \"%s\" in prefab \"%s\" to avoid cyclic dependency", templateName, EditedPrefab.TemplateName))

			return nil
		end

		local netName = GetObjectNetName(GetUniqueName(string.match(templateName, "([^/]+)$"), EditedPrefab.NetName), EditedPrefab.NetName)
		local prefabMatrixInv = _FFILocalFuncs[159](EditedPrefab.Matrix)
		params = {
			NetName = netName,
			Matrix = transform * prefabMatrixInv,
			Parent = EditedPrefab.NetName
		}
	else
		local netName = GetObjectNetName(GetUniqueName(string.match(templateName, "([^/]+)$")), "")
		params = {
			Parent = "",
			NetName = netName,
			Matrix = transform
		}
	end

	local sceneId = InstanciateTemplate(templateName, params)
	local scene = WORLD_AI_GetSceneFromSceneId(sceneId)

	if EditedPrefab ~= nil then
		local parentMatrixInv = _FFILocalFuncs[159](EditedPrefab.Matrix)
		local link = CreateLinkFromScene(scene, parentMatrixInv, EditedPrefab.NetName)

		table.insert(EditedPrefab.Links, link)
	end

	return scene
end

local selectionLast = nil
local selection = {}

local function AddToSelection(sceneList)
	for _, scene in ipairs(sceneList) do
		selection[scene.NetName] = true
		selectionLast = scene.NetName
	end
end

local function RemoveFromSelection(sceneList)
	for _, scene in ipairs(sceneList) do
		selection[scene.NetName] = nil
	end
end

local function ClearSelection()
	selection = {}
end

local function GetSelection()
	return Utils.MapSet(selection, function (netName)
		local scene = GetSceneByNetName(netName)

		return scene ~= nil and scene.Loaded and scene or nil
	end)
end

local function SelectionIsEmpty()
	for _, _ in pairs(selection) do
		return false
	end

	return true
end

local function IsSelected(scene)
	return selection[scene.NetName] ~= nil
end

local function SerializeSelection()
	local serializedSel = Utils.MapSet(selection, function (netName)
		return netName
	end)

	return {
		serializedSel,
		selectionLast
	}
end

local function DeserializeSelection(serialized)
	selection = {}
	local netNames = serialized[1]

	for i = 1, #netNames do
		selection[netNames[i]] = true
	end

	selectionLast = serialized[2]
end

local highlight = {}

local function ClearHighlight()
	highlight = {}
end

local function RegisterHighlight(netName, color)
	if netName then
		highlight[netName] = {
			Color = color
		}
	end
end

local function GetHighlightColor(netName)
	if not netName or not highlight[netName] then
		return nil
	end

	return highlight[netName].Color
end

local function UpdateLayers()
	_CScript.S07370095462542705278295602349857("Update layers")

	if LayersDirty then
		EditableScenes = {}
		VisibleScenes = {}
		DynamicScenes = {}
		LockedScenes = {}
		GizmoEditableScenes = {}
		PropertyEditableScenes = {}
		local sceneList = world

		for _, scene in ipairs(sceneList) do
			local layer = Scene.GetLayer(scene)

			if layer ~= nil then
				local layerFlags = Layers[layer]
				local userLayer = Scene.GetUserlayer(scene)

				if userLayer ~= nil then
					layerFlags = bit.band(layerFlags, GetLayerFlags(userLayer))
				end

				if bit.band(layerFlags, 1) ~= 0 then
					table.insert(VisibleScenes, scene)

					if bit.band(layerFlags, 2) ~= 0 then
						if IsSceneInRootHierarchy(scene) then
							table.insert(EditableScenes, scene)

							local gizmoList = Scene.GetGizmos(scene, IsSelected(scene), highlight)

							if gizmoList[1] ~= nil then
								table.insert(GizmoEditableScenes, scene)
							end

							local luaList = Scene.GetLuaWithProperties(scene)

							if luaList[1] ~= nil then
								table.insert(PropertyEditableScenes, scene)
							end
						end

						if layer ~= 1 then
							table.insert(DynamicScenes, scene)
						end
					else
						table.insert(LockedScenes, scene)
					end
				end
			end
		end

		BuildEditorRenderList()

		LayersDirty = false
	end

	for _, scene in ipairs(DynamicScenes) do
		local luaList = Scene.GetAIs(scene)
		local isSelected = IsSelected(scene)
		local highlightColor = GetHighlightColor(scene.NetName)

		for _, lua in ipairs(luaList) do
			_EngineFuncs[356](lua.MediaIndex, "DrawEditor", IsSelected(scene), highlightColor)
		end
	end

	_CScript.S0739085425373811416208320234985()
end

local function GetLastSelectedMatrix()
	local scene = GetSceneByNetName(selectionLast)

	return scene.Matrix:Clone()
end

local IOObjects = {
	Inputs = {},
	Outputs = {},
	Links = {}
}
local UnfoldHistory = {}

local function SlotTransform(objectTransform, unfoldFactor, index, side, numSlots)
	local sign = index % 2 * 2 - 1
	local rank = math.floor(index / 2) * sign
	local center = objectTransform.T:Clone()
	local xOffset = objectTransform.I * side * 6 * World.Scale
	local yOffset = objectTransform.K * (side * -0.25 + rank) * 3 * World.Scale
	local position = center + xOffset + yOffset

	return Matrix(objectTransform.I * side, objectTransform.J * side, objectTransform.K, Utils.Lerp(center, position, unfoldFactor))
end

local function GetUnfoldFactor(objectTransform, cameraMatrix, deltaTime, prevUnfoldFactor)
	local distThreshold = 80 * World.Scale
	local sqrDistThreshold = distThreshold * distThreshold
	local deltaUnfold = World.Scale < 50 and (objectTransform.T - cameraMatrix.T):SqrNorm() < sqrDistThreshold and 1 or -1

	return Utils.Clamp(prevUnfoldFactor + deltaTime * deltaUnfold / 0.125, 0, 1)
end

local function UpdateIO(cameraMatrix, deltaTime)
	_CScript.S07370095462542705278295602349857("Update IO")

	IOObjects = {
		Inputs = {},
		Outputs = {},
		Links = {}
	}
	local up = Utils.GetNearestBasisAxis(cameraMatrix.J)
	local layerFlags = bit.bor(1, 2)
	local inputRefs = {}

	for _, scene in ipairs(DynamicScenes) do
		local luaList = Scene.GetAIs(scene)

		for _, lua in ipairs(luaList) do
			local inputs, outputs = Scene.GetObjectInputsOutputs(lua.MediaIndex)

			if inputs ~= nil then
				local objectTransform = Scene.GetObjectIOTransform(lua.MediaIndex, cameraMatrix, up)
				local unfoldFactor = GetUnfoldFactor(objectTransform, cameraMatrix, deltaTime, UnfoldHistory[lua.MediaIndex] or 0)
				UnfoldHistory[lua.MediaIndex] = unfoldFactor
				local numInputs = #inputs
				local numOutputs = #outputs

				if unfoldFactor <= 0.2 then
					Render.DrawSphere(Utils.Sphere(objectTransform.T, World.Scale), Vector4(0.9, 0.9, 0.9, 0.8), 256)
				else
					local height = math.max(numInputs, numOutputs) + 1.5
					local transform = _FFILocalFuncs[118](objectTransform, Vector4(6 * World.Scale, World.Scale, 1.5 * height * World.Scale) * unfoldFactor)
					local quadTrs = transform:Clone()
					quadTrs.T = quadTrs.T - quadTrs.I + quadTrs.K
					quadTrs = quadTrs * 2

					Render.DrawQuad(quadTrs, Vector4(0.9, 0.9, 0.9, 0.8), Vector4(0.9, 0.9, 0.9, 0.8), 256)

					local textTransform = transform:Clone()
					textTransform = _FFILocalFuncs[120](textTransform, _FFILocalFuncs[203]() * World.Scale * 0.06)
					textTransform.T = transform.T + transform.K * (transform.K:Norm() - 0.5 * World.Scale) / transform.K:Norm()

					Render.DrawText(textTransform, lua.Name, Vector4(0, 0, 1, 1), 4, 256)
				end

				for index, ioObject in ipairs(inputs) do
					ioObject.Transform = SlotTransform(objectTransform, unfoldFactor, index, -1, numInputs)
					ioObject.UnFolded = unfoldFactor > 0.2

					table.insert(IOObjects.Inputs, ioObject)

					if ioObject.UnFolded then
						Render.DrawSlot(ioObject.Transform, ioObject.SlotName, "Inputs", World.Scale, 0)
					end

					inputRefs[ioObject.Id] = ioObject
				end

				for index, ioObject in ipairs(outputs) do
					ioObject.Transform = SlotTransform(objectTransform, unfoldFactor, index, 1, numOutputs)
					ioObject.UnFolded = unfoldFactor > 0.2

					table.insert(IOObjects.Outputs, ioObject)

					if ioObject.UnFolded then
						Render.DrawSlot(ioObject.Transform, ioObject.SlotName, "Outputs", World.Scale, 0)
					end
				end
			end
		end
	end

	for _, ioObject in ipairs(IOObjects.Outputs) do
		for _, link in ipairs(ioObject.Links) do
			local dest = inputRefs[link.Id]

			if dest ~= nil then
				local linkCRC = _CScript.S066217942032447147764542023498570398(ioObject.Id .. "|" .. dest.Id)
				local r = bit.band(linkCRC, 255) / 255
				local g = bit.band(bit.rshift(linkCRC, 8), 255) / 255
				local b = bit.band(bit.rshift(linkCRC, 16), 255) / 255
				local linkColor = Vector4(r, g, b, 1)

				table.insert(IOObjects.Links, {
					Src = ioObject,
					Dest = dest
				})
				Render.DrawLine(ioObject.Transform.T, dest.Transform.T, 0.25 * World.Scale, linkColor, linkColor, 0)
			end
		end
	end

	_CScript.S0739085425373811416208320234985()
end

local function GetNearestSlot(referencePoint, slotType, excludedSlots)
	excludedSlots = excludedSlots or {}
	local distThreshold = 10 * World.Scale
	local sqrDistThreshold = distThreshold * distThreshold
	local validObjects = Utils.Filter(IOObjects[slotType], function (ioObject)
		return ioObject.UnFolded and not excludedSlots[ioObject.Id]
	end)

	return Utils.GetSmallest(validObjects, function (ioObject)
		return (ioObject.Transform.T - referencePoint):SqrNorm()
	end, sqrDistThreshold)
end

local function GetNearestLink(referencePoint)
	local distThreshold = 10 * World.Scale

	return Utils.GetSmallest(IOObjects.Links, function (link)
		return _CScript.S00480573113814701929954102349857039842514632(referencePoint, link.Src.Transform.T, link.Dest.Transform.T)
	end, distThreshold)
end

local function AddLink(outputSlot, inputSlot)
	if EditedPrefab then
		AddInputOutputLink(outputSlot.ObjectNetName, outputSlot.SlotName, inputSlot.ObjectNetName, inputSlot.SlotName, EditedPrefab.NetName)

		local validNames = {}

		for _, link in ipairs(EditedPrefab.Links) do
			validNames[link.Name] = true
		end

		EditedPrefab.InputOutput = CreateIOFromValidNames(validNames, EditedPrefab.NetName)
	else
		AddInputOutputLink(outputSlot.ObjectNetName, outputSlot.SlotName, inputSlot.ObjectNetName, inputSlot.SlotName)
	end
end

local function RemoveLink(outputSlot, inputSlot)
	if EditedPrefab then
		RemoveInputOutputLink(outputSlot.ObjectNetName, outputSlot.SlotName, inputSlot.ObjectNetName, inputSlot.SlotName, EditedPrefab.NetName)

		local validNames = {}

		for _, link in ipairs(EditedPrefab.Links) do
			validNames[link.Name] = true
		end

		EditedPrefab.InputOutput = CreateIOFromValidNames(validNames, EditedPrefab.NetName)
	else
		RemoveInputOutputLink(outputSlot.ObjectNetName, outputSlot.SlotName, inputSlot.ObjectNetName, inputSlot.SlotName)
	end
end

local GizmoObjects = {}

local function UpdateGizmos()
	_CScript.S07370095462542705278295602349857("Update Gizmo")

	for _, scene in ipairs(GizmoEditableScenes) do
		local gizmoList = Scene.GetGizmos(scene, IsSelected(scene), highlight)

		if gizmoList[1] ~= nil then
			Utils.Append(GizmoObjects, gizmoList)
		end
	end

	for _, gizmoObject in ipairs(GizmoObjects) do
		local objectTransform = gizmoObject.SceneMat
		local localMatrix = gizmoObject.GetLocalMat
		local globalMatrix = localMatrix * objectTransform
		gizmoObject.Transform = globalMatrix
	end

	_CScript.S0739085425373811416208320234985()
end

local function DisplayGizmos(cameraMat)
	_CScript.S07370095462542705278295602349857("Display Gizmos")

	for _, gizmoObject in ipairs(GizmoObjects) do
		local distance = _CScript.S10000117817941295821743802349857(cameraMat.T - gizmoObject.Transform.T)

		if distance < 75 * World.Scale then
			local sphere = Utils.Sphere(gizmoObject.Transform.T, gizmoObject.Size * World.Scale)

			Render.DrawSphere(sphere, gizmoObject.Color)
		end
	end

	_CScript.S0739085425373811416208320234985()
end

local function GetNearestGizmo(referencePoint)
	_CScript.S07370095462542705278295602349857("Get Nearest Gizmo")

	local distThreshold = 2 * World.Scale
	local sqrDistThreshold = distThreshold * distThreshold
	local smallest = Utils.GetSmallest(GizmoObjects, function (gizmoObject)
		return (gizmoObject.Transform.T - referencePoint):SqrNorm()
	end, sqrDistThreshold)

	_CScript.S0739085425373811416208320234985()

	return smallest
end

local function FindGizmo(luaNetName, name)
	return Utils.Find(GizmoObjects, function (gizmoObject)
		return gizmoObject.NetName == luaNetName and gizmoObject.Name == name
	end)
end

local function AddWatchTitle(uiTransform, uiPos, text, clickCallBack)
	local backgroundColor = Vector4(0, 1, 0, 1) - Vector4(0, 0, 0, 1) * 0.7
	local matLocal = Utils.Watch(uiTransform, uiPos)

	Render.DrawQuad(_FFILocalFuncs[118](matLocal, Vector4(300, 1, 20, 1)), backgroundColor, backgroundColor)

	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(150, 0, -18, 0))

	Render.DrawText(matLocal, text, Vector4(1, 1, 1, 1), 1)

	if clickCallBack then
		local gizmoLocalPos = uiPos + Vector4(290, 0, -10, 0)
		local gizmoLocalMat = _FFILocalFuncs[151](gizmoLocalPos)
		local closeGizmo = {
			Size = 0.5,
			Name = "Exit",
			Label = "Close",
			SceneMat = uiTransform,
			Color = Vector4(1, 0, 1, 1),
			GetLocalMat = gizmoLocalMat,
			Transform = gizmoLocalMat * uiTransform,
			Click = clickCallBack
		}

		Utils.Append(GizmoObjects, {
			closeGizmo
		})
	end

	return -Vector4(0, 0, 25, 0)
end

local function AddWatchHeader(uiTransform, uiPos, text)
	local backgroundColor = Vector4(0.5, 0.5, 0.5, 0.3)
	local matLocal = Utils.Watch(uiTransform, uiPos)

	Render.DrawQuad(_FFILocalFuncs[118](matLocal, Vector4(300, 1, 20, 1)), backgroundColor, backgroundColor)

	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(2, 0, -18, 0))

	Render.DrawText(matLocal, "##I2" .. text, Vector4(1, 1, 1, 1), 2)

	return -Vector4(0, 0, 20, 0)
end

local function AddWatchCheckBox(uiTransform, uiPos, text, property)
	local backgroundColor = Vector4(0.2, 0.2, 0.2, 0.3)
	local matLocal = Utils.Watch(uiTransform, uiPos)

	Render.DrawQuad(_FFILocalFuncs[118](matLocal, Vector4(300, 1, 20, 1)), backgroundColor, backgroundColor)

	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(2, 0, -18, 0))

	Render.DrawText(matLocal, text, Vector4(1, 1, 1, 1), 2)

	local gizmoLocalPos = uiPos + Vector4(290, 0, -10, 0)
	local gizmoLocalMat = _FFILocalFuncs[151](gizmoLocalPos)
	local gizmoColor = nil

	if property.Value == nil then
		gizmoColor = Vector4(1, 1, 1, 1) * 0.4
	elseif property.Value == false then
		gizmoColor = Vector4(1, 0, 0, 1)
	else
		gizmoColor = Vector4(0, 1, 0, 1)
	end

	local propertyGizmo = {
		Size = 1.1,
		SceneMat = uiTransform:Clone(),
		Name = text,
		Label = tostring(property.Value),
		Color = gizmoColor,
		GetLocalMat = gizmoLocalMat,
		Transform = gizmoLocalMat * uiTransform,
		Click = function ()
			for _, setter in ipairs(property.SetterList) do
				setter(not property.Value)
			end
		end
	}

	Utils.Append(GizmoObjects, {
		propertyGizmo
	})

	return -Vector4(0, 0, 25, 0)
end

local function AddWatchSlider(uiTransform, uiPos, text, property)
	local backgroundColor = Vector4(0.2, 0.2, 0.2, 0.3)
	local matLocal = Utils.Watch(uiTransform, uiPos)

	Render.DrawQuad(_FFILocalFuncs[118](matLocal, Vector4(300, 1, 20, 1)), backgroundColor, backgroundColor)

	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(2, 0, -18, 0))

	Render.DrawText(matLocal, text, Vector4(1, 1, 1, 1), 2)

	local startUIpos = uiPos + Vector4(140, 0, -10, 0)
	local endUIpos = uiPos + Vector4(290, 0, -10, 0)
	local startTrs = Utils.Watch(uiTransform, startUIpos)
	local endTrs = Utils.Watch(uiTransform, endUIpos)

	Render.DrawLine(startTrs.T, endTrs.T, 0.1, Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1))

	local gizmoColor, valueUIpos = nil

	if property.Value == nil then
		gizmoColor = Vector4(1, 1, 1, 1) * 0.4
		valueUIpos = _FFILocalFuncs[163](startUIpos, endUIpos, 0.5)
	else
		gizmoColor = Vector4(0, 0, 1, 1)
		local ratio = (property.Value - property.Range.x) / (property.Range.y - property.Range.x)
		valueUIpos = _FFILocalFuncs[163](startUIpos, endUIpos, ratio)
	end

	local gizmoLocalMat = _FFILocalFuncs[151](valueUIpos)
	local propertyGizmo = {
		Size = 1.1,
		SceneMat = uiTransform,
		Name = text,
		Label = property.Value and string.format("%g", property.Value),
		Color = gizmoColor,
		GetLocalMat = gizmoLocalMat,
		Transform = gizmoLocalMat * uiTransform,
		SetLocalMat = function (localMat)
			local ratio = (localMat.T.x - startUIpos.x) / (endUIpos.x - startUIpos.x)
			ratio = math.min(math.max(0, ratio), 1)
			local newValue = _CScript.S026414473385570074520150023498(property.Range.x, property.Range.y, ratio)

			if property.Range.z > 0 then
				newValue = math.floor(newValue / property.Range.z + 0.5) * property.Range.z
			end

			for _, setter in ipairs(property.SetterList) do
				setter(newValue)
			end
		end
	}

	Utils.Append(GizmoObjects, {
		propertyGizmo
	})

	return -Vector4(0, 0, 25, 0)
end

local function AddWatchColorPicker(uiTransform, uiPos, text, property)
	local backgroundColor = Vector4(0.2, 0.2, 0.2, 0.3)
	local matLocal = Utils.Watch(uiTransform, uiPos)

	Render.DrawQuad(_FFILocalFuncs[118](matLocal, Vector4(300, 1, 75, 1)), backgroundColor, backgroundColor)

	local hslValue = property.Value or Vector4(0, 0, 1, 0)
	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(2, 0, -18, 0))

	Render.DrawText(matLocal, "    Hue", Vector4(1, 1, 1, 1), 2)

	local rangeHue = Vector4(0, 1, 0.01, 0)
	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(140, 0, -3, 0))

	Render.DrawQuad(_FFILocalFuncs[118](matLocal, Vector4(50, 1, 14, 1)), Vector4(1, 0, 0, 1), Vector4(0, 1, 0, 1))

	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(190, 0, -3, 0))

	Render.DrawQuad(_FFILocalFuncs[118](matLocal, Vector4(50, 1, 14, 1)), Vector4(0, 1, 0, 1), Vector4(0, 0, 1, 1))

	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(240, 0, -3, 0))

	Render.DrawQuad(_FFILocalFuncs[118](matLocal, Vector4(50, 1, 14, 1)), Vector4(0, 0, 1, 1), Vector4(1, 0, 0, 1))

	local startUIpos = uiPos + Vector4(140, 0, -10, 0)
	local endUIpos = uiPos + Vector4(290, 0, -10, 0)
	local gizmoColor = Vector4(0, 0, 1, 1)
	local ratio = (hslValue.x - rangeHue.x) / (rangeHue.y - rangeHue.x)
	local valueUIpos = _FFILocalFuncs[163](startUIpos, endUIpos, ratio)
	local propertyHue = {
		Size = 1.1,
		SceneMat = uiTransform,
		Name = text .. ":Hue",
		Label = string.format("%g", hslValue.x),
		Color = gizmoColor,
		GetLocalMat = _FFILocalFuncs[151](valueUIpos),
		SetLocalMat = function (localMat)
			local ratio = (localMat.T.x - startUIpos.x) / (endUIpos.x - startUIpos.x)
			ratio = math.min(math.max(0, ratio), 1)
			hslValue.x = _CScript.S026414473385570074520150023498(rangeHue.x, rangeHue.y, ratio)

			if rangeHue.z > 0 then
				hslValue.x = math.floor(hslValue.x / rangeHue.z + 0.5) * rangeHue.z
			end

			for _, setter in ipairs(property.SetterList) do
				setter(hslValue)
			end
		end
	}
	uiPos = uiPos - Vector4(0, 0, 25, 0)
	local rangeSL = Vector4(0, 1, 0.01, 0)
	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(2, 0, -18, 0))

	Render.DrawText(matLocal, "    Saturation", Vector4(1, 1, 1, 1), 2)

	local maxSaturationColor = _FFILocalFuncs[116](Vector4(hslValue.x, 1, hslValue.z, 1))
	local minSaturationColor = _FFILocalFuncs[116](Vector4(hslValue.x, 0, hslValue.z, 1))
	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(140, 0, -3, 0))

	Render.DrawQuad(_FFILocalFuncs[118](matLocal, Vector4(150, 1, 14, 1)), minSaturationColor, maxSaturationColor)

	startUIpos = uiPos + Vector4(140, 0, -10, 0)
	endUIpos = uiPos + Vector4(290, 0, -10, 0)
	ratio = (hslValue.y - rangeSL.x) / (rangeSL.y - rangeSL.x)
	valueUIpos = _FFILocalFuncs[163](startUIpos, endUIpos, ratio)
	local propertySaturation = {
		Size = 1.1,
		SceneMat = uiTransform,
		Name = text .. ":Saturation",
		Label = string.format("%g", hslValue.y),
		Color = gizmoColor,
		GetLocalMat = _FFILocalFuncs[151](valueUIpos),
		SetLocalMat = function (localMat)
			local ratio = (localMat.T.x - startUIpos.x) / (endUIpos.x - startUIpos.x)
			ratio = math.min(math.max(0, ratio), 1)
			hslValue.y = _CScript.S026414473385570074520150023498(rangeSL.x, rangeSL.y, ratio)

			if rangeSL.z > 0 then
				hslValue.y = math.floor(hslValue.y / rangeSL.z + 0.5) * rangeSL.z
			end

			for _, setter in ipairs(property.SetterList) do
				setter(hslValue)
			end
		end
	}
	uiPos = uiPos - Vector4(0, 0, 25, 0)
	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(2, 0, -18, 0))

	Render.DrawText(matLocal, "    Lightness", Vector4(1, 1, 1, 1), 2)

	matLocal = Utils.Watch(uiTransform, uiPos + Vector4(140, 0, -3, 0))

	Render.DrawQuad(_FFILocalFuncs[118](matLocal, Vector4(150, 1, 14, 1)), Vector4(0, 0, 0, 1), Vector4(1, 1, 1, 1))

	startUIpos = uiPos + Vector4(140, 0, -10, 0)
	endUIpos = uiPos + Vector4(290, 0, -10, 0)
	ratio = (hslValue.z - rangeSL.x) / (rangeSL.y - rangeSL.x)
	valueUIpos = _FFILocalFuncs[163](startUIpos, endUIpos, ratio)
	local propertyLightness = {
		Size = 1.1,
		SceneMat = uiTransform,
		Name = text .. ":Lightness",
		Label = string.format("%g", hslValue.z),
		Color = gizmoColor,
		GetLocalMat = _FFILocalFuncs[151](valueUIpos),
		SetLocalMat = function (localMat)
			local ratio = (localMat.T.x - startUIpos.x) / (endUIpos.x - startUIpos.x)
			ratio = math.min(math.max(0, ratio), 1)
			hslValue.z = _CScript.S026414473385570074520150023498(rangeSL.x, rangeSL.y, ratio)

			if rangeSL.z > 0 then
				hslValue.z = math.floor(hslValue.z / rangeSL.z + 0.5) * rangeSL.z
			end

			for _, setter in ipairs(property.SetterList) do
				setter(hslValue)
			end
		end
	}

	Utils.Append(GizmoObjects, {
		propertyHue,
		propertySaturation,
		propertyLightness
	})

	return -Vector4(0, 0, 80, 0)
end

local WatchProperties = {}

local function UpdateWatchProperties(handTransform, handIndex, watchedLuaNetNames)
	_CScript.S07370095462542705278295602349857("Update Watch")

	WatchProperties = {}

	if handTransform == nil then
		return
	end

	if watchedLuaNetNames[1] == nil then
		PropertyWidget = nil
	else
		PropertyWidget = PropertyWidget or false
	end

	local handGearMat = Matrix(handTransform.J, handTransform.K, handTransform.I, handTransform.T)
	local offset = handTransform * Vector4(3, -3, -5) * World.Scale
	handGearMat.T = handGearMat.T + offset
	handGearMat = handGearMat * 0.02 * World.Scale

	if PropertyWidget == nil then
		Render.DrawGear(handGearMat, Vector4(1, 1, 1, 1) * 0.8)
		_CScript.S0739085425373811416208320234985()

		return
	elseif PropertyWidget == false then
		Render.DrawGear(handGearMat, Vector4(0, 1, 0, 1) * 0.8)

		local openGizmo = {
			Size = 0.5,
			Name = "Open",
			Label = "Open Properties",
			SceneMat = handGearMat,
			Color = Vector4(0, 1, 0, 1),
			GetLocalMat = _FFILocalFuncs[151](Vector4(3, -3, -5)),
			Click = function ()
				PropertyWidget = true
			end
		}

		Utils.Append(GizmoObjects, {
			openGizmo
		})
		_CScript.S0739085425373811416208320234985()

		return
	end

	local instancesCount = 0
	local watchedList = Utils.MapFilter(watchedLuaNetNames, function (luaNetName)
		return NetNameToLua[luaNetName]
	end)

	for _, lua in ipairs(watchedList) do
		local propertyList = Scene.GetProperties(lua)

		for _, instanceProperty in pairs(propertyList) do
			local propertyName = instanceProperty.Name

			if WatchProperties[propertyName] ~= nil then
				if WatchProperties[propertyName].TypeValue ~= instanceProperty.TypeValue then
					_EngineFuncs[351]("Property type mismatch" .. propertyName)
				end

				if WatchProperties[propertyName].Range ~= instanceProperty.Range then
					_EngineFuncs[351]("Property range mismatch" .. propertyName)
				end

				if WatchProperties[propertyName].Value ~= nil and WatchProperties[propertyName].Value ~= instanceProperty.Value then
					WatchProperties[propertyName].Value = nil
				end

				table.insert(WatchProperties[propertyName].SetterList, instanceProperty.SetValue)
			else
				WatchProperties[propertyName] = {
					TypeValue = instanceProperty.TypeValue,
					Value = instanceProperty.Value,
					Range = instanceProperty.Range,
					SetterList = {
						instanceProperty.SetValue
					}
				}
			end
		end

		instancesCount = instancesCount + 1
	end

	if instancesCount > 0 then
		local UiOffset = Vector4(30, 0, 100, 0)
		local UiTransform = handTransform:Clone()

		if handIndex == 2 then
			_FFILocalFuncs[153](UiTransform, "J", math.pi)

			UiOffset = Vector4(-330, 0, 100, 0)
		end

		local watchLuaFile = watchedList[1] and _EngineFuncs[357](watchedList[1], "this", "LUA")
		local objectTransform = Scene.GetObjectWatchTransform(UiTransform) * World.Scale
		local watchUiPos = UiOffset
		watchUiPos = watchUiPos + AddWatchTitle(objectTransform, watchUiPos, "Settings " .. watchLuaFile .. " (" .. instancesCount .. ")", function ()
			PropertyWidget = false
		end)

		for _propertyName, propertyObj in Utils.PairsOrdered(WatchProperties, function (a, b)
			return a < b
		end) do
			if propertyObj.TypeValue == type(true) then
				watchUiPos = watchUiPos + AddWatchCheckBox(objectTransform, watchUiPos, _propertyName, propertyObj)
			elseif propertyObj.TypeValue == type(0.1) then
				watchUiPos = watchUiPos + AddWatchSlider(objectTransform, watchUiPos, _propertyName, propertyObj)
			elseif propertyObj.TypeValue == "Color" then
				watchUiPos = watchUiPos + AddWatchHeader(objectTransform, watchUiPos, _propertyName)
				watchUiPos = watchUiPos + AddWatchColorPicker(objectTransform, watchUiPos, _propertyName, propertyObj)
			else
				_EngineFuncs[351]("Property " .. _propertyName .. " of type " .. propertyObj.TypeValue .. " is not yet supported")
			end
		end
	end

	_CScript.S0739085425373811416208320234985()
end

local function UpdateProperties(cameraMat)
	local unselectedCandidates = {}
	local selectedCandidates = {}
	GizmoObjects = {}
	local luaFiles = {}

	for _, scene in ipairs(PropertyEditableScenes) do
		local luaList = Scene.GetLuaWithProperties(scene)

		if luaList[1] ~= nil then
			if IsSelected(scene) then
				if luaList[1].LuaFile ~= luaFiles[1] then
					table.insert(luaFiles, luaList[1].LuaFile)
				end

				table.insert(selectedCandidates, luaList[1])
			else
				table.insert(unselectedCandidates, luaList[1])
			end
		end
	end

	local luaFilesCount = #luaFiles
	local isSameLuas = luaFilesCount == 1
	local gearMat = _FFILocalFuncs[118](cameraMat, Vector4(0.01, 0.01, 1e-05, 0))

	for _, luaInfo in ipairs(unselectedCandidates) do
		local matrix = gearMat:Clone()
		matrix.T = Scene.GetObjectIOTransform(luaInfo.LuaMediaIndex, cameraMat, Vector4(0, 0, 1)).T

		if luaFilesCount == 0 then
			Render.DrawGear(matrix, Vector4(0, 1, 0, 1) * 0.8)
		elseif luaFilesCount == 1 then
			local color = Utils.ColorSelect(Vector4(1, 1, 1, 1), Vector4(0, 1, 0, 1), luaInfo.LuaFile == luaFiles[1])

			Render.DrawGear(matrix, color * 0.8)
		else
			Render.DrawGear(matrix, Vector4(1, 1, 1, 1) * 0.8)
		end
	end

	for _, luaInfo in ipairs(selectedCandidates) do
		local matrix = gearMat:Clone()
		matrix.T = Scene.GetObjectIOTransform(luaInfo.LuaMediaIndex, cameraMat, Vector4(0, 0, 1)).T
		local color = Utils.ColorSelect(Vector4(1, 1, 1, 1), Vector4(1, 1, 0, 1), isSameLuas)

		Render.DrawGear(matrix, color * 0.8)
	end

	if isSameLuas then
		return Utils.MapFilter(selectedCandidates, function (luaInfo)
			return luaInfo.NetName
		end)
	else
		return {}
	end
end

local function SavePrefab(sceneList, prefabMatrix, prefabPath, prefabNetName)
	local prefabMatrixInv = _FFILocalFuncs[159](prefabMatrix)
	local links = Utils.Map(sceneList, function (scene)
		return CreateLinkFromScene(scene, prefabMatrixInv, prefabNetName)
	end)

	table.sort(links, function (lhs, rhs)
		return lhs.Name < rhs.Name
	end)

	local validNames = {}

	for _, link in ipairs(links) do
		validNames[link.Name] = true
	end

	local ioList = CreateIOFromValidNames(validNames, prefabNetName)
	local layers = GetLayersToSave(EditedPrefab.SceneLayers, links)
	local prefab = {
		Links = links,
		Layers = layers,
		InputOutput = ioList
	}

	SaveTemplate(prefabPath, prefab)

	return links
end

local function CreatePrefab(sceneList)
	local biggest = Utils.GetGreatest(sceneList, Scene.GetVolume)
	local prefabMatrix = _FFILocalFuncs[143](biggest.Matrix)
	local templateList = GetTemplateList("Prefab/", true)
	local prefabName = "Prefab"
	local counter = 1

	while Utils.IsIn(templateList, string.lower(prefabName)) do
		prefabName = string.format("Prefab%d", counter)
		counter = counter + 1
	end

	SavePrefab(sceneList, prefabMatrix, "Prefab/" .. prefabName)
end

local function ExtendsSceneList(sceneList)
	local outputList = Utils.Clone(sceneList)

	for _, scene in ipairs(outputList) do
		Utils.Append(outputList, Scene.GetChilds(scene))
	end

	return outputList
end

local function EditPrefab(scene)
	table.insert(ModifiedPrefab, scene)

	EditedPrefab = scene
	LayersDirty = true

	ClearSelection()
end

local function Save()
	for _, prefab in ipairs(ModifiedPrefab) do
		local sceneList = Scene.GetChilds(prefab)
		prefab.Links = SavePrefab(sceneList, prefab.Matrix, prefab.TemplateName, prefab.NetName)
	end

	SaveWorld()
end

local function GetNearestVertexFromList(referencePoint, sceneList)
	local distThreshold = 6 * World.Scale
	local sphereThreshold = Utils.Sphere(referencePoint, distThreshold)
	local sqrDistThreshold = distThreshold * distThreshold
	local nearScenes = Utils.Filter(sceneList, function (scene)
		return Scene.IntersectSphereFast(scene, sphereThreshold)
	end)
	local nearVertices = Utils.Map(nearScenes, function (scene)
		local vertex, sqrDist = Scene.GetNearestVertex(scene, referencePoint, sqrDistThreshold)

		return {
			vertex,
			sqrDist
		}
	end)
	local elem = Utils.GetSmallest(nearVertices, function (elem)
		return elem[2]
	end)

	return elem ~= nil and elem[1] or nil
end

local function GetNearestVertex(referencePoint)
	return GetNearestVertexFromList(referencePoint, VisibleScenes)
end

local function GetCellId(vecCoord)
	return math.floor(vecCoord.x) + math.floor(vecCoord.y) * 16384 + math.floor(vecCoord.z) * 16384 * 16384
end

local function AddToGrid(grid, id, elem)
	grid[id] = grid[id] or {}

	table.insert(grid[id], elem)
end

local function FindPlugsSnap(plugList, excludedScenes)
	if plugList[1] == nil then
		return nil
	end

	excludedScenes = excludedScenes or {}
	local snapDistance = 5 * World.Scale
	local plugPosList = Utils.Map(plugList, function (plug)
		return plug.Matrix.T
	end)
	local plugAABB = Utils.AABBFromPointList(plugPosList)
	plugAABB.Extends = plugAABB.Extends + Vector4(snapDistance, snapDistance, snapDistance)
	local grid = {}
	local layerFlags = bit.bor(1, 2)
	local nearPlugs = {}

	for _, scene in ipairs(EditableScenes) do
		if not excludedScenes[scene] then
			for _, worldPlug in ipairs(Scene.GetPlugs(scene)) do
				if Utils.IntersectPointAABB(worldPlug.Matrix.T, plugAABB) then
					local cellVec = (worldPlug.Matrix.T - plugAABB.Center) / snapDistance

					AddToGrid(grid, GetCellId(cellVec + Vector4(-0.5, -0.5, -0.5)), worldPlug)
					AddToGrid(grid, GetCellId(cellVec + Vector4(-0.5, -0.5, 0.5)), worldPlug)
					AddToGrid(grid, GetCellId(cellVec + Vector4(-0.5, 0.5, -0.5)), worldPlug)
					AddToGrid(grid, GetCellId(cellVec + Vector4(-0.5, 0.5, 0.5)), worldPlug)
					AddToGrid(grid, GetCellId(cellVec + Vector4(0.5, -0.5, -0.5)), worldPlug)
					AddToGrid(grid, GetCellId(cellVec + Vector4(0.5, -0.5, 0.5)), worldPlug)
					AddToGrid(grid, GetCellId(cellVec + Vector4(0.5, 0.5, -0.5)), worldPlug)
					AddToGrid(grid, GetCellId(cellVec + Vector4(0.5, 0.5, 0.5)), worldPlug)
					table.insert(nearPlugs, worldPlug)
				end
			end
		end
	end

	local sqrSnapDistance = snapDistance * snapDistance
	local plugSnapPair = nil

	for _, plug in ipairs(plugList) do
		local cellVec = (plug.Matrix.T - plugAABB.Center) / snapDistance

		for _, worldPlug in ipairs(grid[GetCellId(cellVec)] or {}) do
			local sqrDistance = (plug.Matrix.T - worldPlug.Matrix.T):SqrNorm()

			if sqrDistance < sqrSnapDistance then
				sqrSnapDistance = sqrDistance
				plugSnapPair = {
					Src = plug,
					Dst = worldPlug
				}
			end
		end
	end

	return plugSnapPair, nearPlugs
end

local function GetAABBFromList(sceneList)
	local bvMin, bvMax = Scene.GetBounds(sceneList[1])

	for i = 2, #sceneList do
		local sceneMin, sceneMax = Scene.GetBounds(sceneList[i])
		bvMin = _FFILocalFuncs[162](bvMin, sceneMin)
		bvMax = _FFILocalFuncs[161](bvMax, sceneMax)
	end

	return Utils.AABBFromBounds(bvMin, bvMax)
end

World = {
	Scale = 1,
	UpdateLayers = UpdateLayers,
	GetLayerFlags = GetLayerFlags,
	SetLayerFlags = SetLayerFlags,
	GetLayerFlagsList = GetLayerFlagsList,
	GetLayersList = GetLayersList,
	CreateNewLayer = CreateNewLayer,
	GetLayerObjectList = GetLayerObjectList,
	AddSceneListToLayer = AddSceneListToLayer,
	IsLayerUnloaded = IsLayerUnloaded,
	LoadLayer = LoadLayer,
	RenameLayer = RenameLayer,
	DeleteLayer = DeleteLayer,
	GetNearestScene = GetNearestScene,
	GetScenesInSphere = GetScenesInSphere,
	GetSceneByNetName = GetSceneByNetName,
	GetUniqueName = GetUniqueName,
	DuplicateScenes = DuplicateScenes,
	GetAllScenes = GetAllScenes,
	GetTemplateList = GetTemplateList,
	Instanciate = Instanciate,
	AddToSelection = AddToSelection,
	RemoveFromSelection = RemoveFromSelection,
	ClearSelection = ClearSelection,
	GetSelection = GetSelection,
	SelectionIsEmpty = SelectionIsEmpty,
	IsSelected = IsSelected,
	GetLastSelectedMatrix = GetLastSelectedMatrix,
	SerializeSelection = SerializeSelection,
	DeserializeSelection = DeserializeSelection,
	ClearHighlight = ClearHighlight,
	RegisterHighlight = RegisterHighlight,
	UpdateIO = UpdateIO,
	GetNearestSlot = GetNearestSlot,
	GetNearestLink = GetNearestLink,
	AddLink = AddLink,
	RemoveLink = RemoveLink,
	UpdateGizmos = UpdateGizmos,
	DisplayGizmos = DisplayGizmos,
	GetNearestGizmo = GetNearestGizmo,
	FindGizmo = FindGizmo,
	UpdateWatchProperties = UpdateWatchProperties,
	UpdateProperties = UpdateProperties,
	CreatePrefab = CreatePrefab,
	ExtendsSceneList = ExtendsSceneList,
	EditPrefab = EditPrefab,
	Save = Save,
	GetNearestVertexFromList = GetNearestVertexFromList,
	GetNearestVertex = GetNearestVertex,
	FindPlugsSnap = FindPlugsSnap,
	GetAABBFromList = GetAABBFromList,
	GetLockedScenes = GetLockedScenes,
	AddWatchCheckBox = AddWatchCheckBox,
	AddWatchTitle = AddWatchTitle,
	AddWatchHeader = AddWatchHeader,
	AddWatchSlider = AddWatchSlider
}

return World
