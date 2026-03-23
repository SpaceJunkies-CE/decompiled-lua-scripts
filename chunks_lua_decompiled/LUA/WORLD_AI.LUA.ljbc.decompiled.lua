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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\LIB_FILE.LUA")
dofile(".\\LUA\\WORLD_AI_TEMPLATES.LUA")
dofile(".\\LUA\\EDITOR\\EDITOR_MAIN.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")

local GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
local MainCamera = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
local Select = _CScript.S04260337395015127791801002349857(".\\LUA\\SELECT.LUA")
local Probelights = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\PROBELIGHTS.LUA")
local VPaint = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\VPAINT.LUA")
local fbxToRender = _CScript.S04260337395015127791801002349857("[I] WorldFbxToRender.BAG")
local fbxToRenderInter = _CScript.S04260337395015127791801002349857("[I] WorldFbxToRenderInter.BAG")
local decalsToRender = _CScript.S04260337395015127791801002349857("[I] WorldDecalsToRender.BAG")
local renderListDirty = false
local DebuggerMotion = false
local VisibilityBackup, MenuWorld, NetObject = nil
local NetMemento = {}
local LastMemento = {}
local WorldToLoad, LoadWorldRequest = nil
local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()

_EngineFuncs[353](-1, 9, 0)

local DummyMulti = {
	_CScript.S0425050575272361228949370234985703984251463(".\\LUA\\WORLD_DUMMY_MLUTI[___0].LUA"),
	_CScript.S0425050575272361228949370234985703984251463(".\\LUA\\WORLD_DUMMY_MLUTI[___1].LUA"),
	_CScript.S0425050575272361228949370234985703984251463(".\\LUA\\WORLD_DUMMY_MLUTI[___2].LUA"),
	_CScript.S0425050575272361228949370234985703984251463(".\\LUA\\WORLD_DUMMY_MLUTI[___3].LUA")
}

_EngineFuncs[358](DummyMulti[1], "MASK", 63)
_EngineFuncs[358](DummyMulti[2], "MASK", 4032)
_EngineFuncs[358](DummyMulti[3], "MASK", 258048)
_EngineFuncs[358](DummyMulti[4], "MASK", 16515072)

MotionToLua = {}
MotionRangeToLua = {}
NicknameToLua = {}
NetNameToLua = {}
NetNameToScene = {}
NetNameToPlug = {}
DeferredLinks = {}
ModuleLua = {}
ContainingModuleMemory = {}
world = {}
WorldFilePath = nil
WorldFriendlyName = nil
WorldNameLocId = nil
ManagersParams = nil
IntanciateTemplateCallback = {}
local PreloadedScenes = {}
local PreloadedTemplates = {}
local TemplatesToInstanciate = {}
local CallbacksToCall = {}
local NbSceneToLoad = 0
local InactiveScenes = {}
local InstanciateCounter = 0
local MediaLoadedCallbacks = {}
local MediaPreloadCalledCallbacks = {}
local SceneIdsToScene = {}
local SceneMediaIndexToScene = {}
local NetNameToSceneId = {}
local LuaToSceneId = {}
local SceneToDelete = {}
local OnSceneDestroy = {}
local DestroyedPermanentScenes = {}
local WorldInputOutputs = {}
local ObjectInputOutputs = {}
local ManagerList = {}
local InstanciatedSceneList = {}
local MediaToDestroy = {}
local LuaManagerSet = {}
local ManStatic = nil
ExcludedLayers = {}
WorldLayersList = {}
SceneLayers = {}
local UnloadedLinks = {}
local WorldMediaIndex = _CScript.S03770792633994897650922102349857039842514()
local IsBuildMode = _CScript.S0012161490807920329185850234985703984251463("build")
PlugSnapTransform = Matrix(Vector4(-1, 0, 0, 0), Vector4(0, -1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1))

local function World_LogOut(format, ...)
	_EngineFuncs[345](1, string.format("##C933[World]##C999 %d " .. format, _CScript.S09170199977691478543139802349857039842(), ...))
end

local function World_LogOutVerbose(format, ...)
	return
end

local function AtFrameEnd(func)
	local savedFunction = WORLD_AI_EndFrame

	function WORLD_AI_EndFrame()
		WORLD_AI_EndFrame = savedFunction

		savedFunction()
		func()
	end
end

local function CopyObject(object, excludedParams)
	local copy = {}

	for key, value in pairs(object) do
		if not excludedParams[key] then
			copy[key] = value
		end
	end

	return copy
end

local EditorSceneFields = {
	"AnchorPlugName",
	"CallbackLua",
	"CallbackOnLoad",
	"CallbackOnReplicaLoad",
	"Destroyed",
	"Destroying",
	"EditorMediaIndex",
	"Hidden",
	"Loaded",
	"Matrix",
	"MediaIndex",
	"MediaIndexList",
	"NBResourceToLoad",
	"NetId",
	"NetName",
	"OnDelete",
	"Parent",
	"ParentPlug",
	"ParentSceneId",
	"PreloadedTemplates",
	"SceneId",
	"SceneLayers",
	"TemplateName",
	"UnloadedLinks"
}
local EditorObjectFields = {
	"ChildNetName",
	"EditorMediaIndex",
	"FBX",
	"LUAMediaIndex",
	"LocalMatrix",
	"Master",
	"Matrix",
	"NetName",
	"Object",
	"ScaleFactor",
	"SceneId",
	"SceneMediaIndex",
	"SceneNetName",
	"TemplateName",
	"World"
}

local function RemoveFieldsInObject(object, fields)
	for _, field in ipairs(fields) do
		object[field] = nil
	end
end

local function IsObjectEmpty(object)
	for k, _ in pairs(object) do
		if k ~= "Name" then
			return false
		end
	end

	return true
end

function RemoveEditorFields(scene)
	RemoveFieldsInObject(scene, EditorSceneFields)

	for _, key in ipairs({
		"Objects",
		"Plugs"
	}) do
		if scene[key] ~= nil then
			local objects = {}

			for i, v in ipairs(scene[key]) do
				RemoveFieldsInObject(v, EditorObjectFields)

				if not IsObjectEmpty(v) then
					table.insert(objects, v)
				end
			end

			scene[key] = #objects > 0 and objects or nil
		end
	end
end

function UpdateSceneEditorProperties(scene)
	if scene.Loaded then
		for _, obj in ipairs(scene.Objects) do
			if obj.LUAMediaIndex ~= nil and obj.LUAMediaIndex ~= ManStatic then
				local propertiesToSave = _EngineFuncs[357](obj.LUAMediaIndex, "EditorSaveProperties")

				if propertiesToSave ~= nil then
					for propertyName, value in pairs(propertiesToSave) do
						obj[propertyName] = value
					end
				end
			end
		end
	end
end

function GetObjectBaseName(NetName)
	return string.match(NetName, ":([^:]*)$")
end

function CreateLinkFromScene(scene, ParentMatrixInv)
	ParentMatrixInv = ParentMatrixInv or Matrix()
	local name = GetObjectBaseName(scene.NetName)
	local link = {
		LinkedPlug = {
			Template = scene.TemplateName,
			AnchorPlugName = scene.AnchorPlugName
		},
		Name = name
	}

	if scene.ParentPlug == nil then
		link.SrcPlug = scene.Matrix * ParentMatrixInv
	else
		link.SrcPlug = string.match(scene.ParentPlug, ":[0-9a-f]*:(.*)")
	end

	UpdateSceneEditorProperties(scene)

	local diff = ComputeTemplateDiff(scene, GetTemplate(scene.TemplateName))

	RemoveEditorFields(diff)

	if next(diff) ~= nil then
		link.Override = diff
	end

	return link
end

local function GetLinkSortOrder(link)
	return string.format("%s|%s|%s|%s", link.Src.Object, link.Src.Slot, link.Dest.Object, link.Dest.Slot)
end

function CreateIOFromValidName(validNames, parentName)
	parentName = parentName or ""
	local inputOutputs = {}

	local function isValid(Name)
		local prefix = string.match(Name, "([^:]*):?")

		return validNames[prefix]
	end

	for _, io in ipairs(WorldInputOutputs) do
		if io.Parent == parentName and (isValid(io.Src.Object) or isValid(io.Dest.Object)) then
			table.insert(inputOutputs, {
				Src = DeepCopy(io.Src),
				Dest = DeepCopy(io.Dest)
			})
		end
	end

	table.sort(inputOutputs, function (lhs, rhs)
		return GetLinkSortOrder(lhs) < GetLinkSortOrder(rhs)
	end)

	return inputOutputs
end

function CreateIOFromValidNames(validNames, parentName)
	parentName = parentName or ""
	local inputOutputs = {}

	local function isValid(Name)
		local prefix = string.match(Name, "([^:]*):?")

		return validNames[prefix]
	end

	for _, io in ipairs(WorldInputOutputs) do
		if io.Parent == parentName and isValid(io.Src.Object) and isValid(io.Dest.Object) then
			table.insert(inputOutputs, {
				Src = DeepCopy(io.Src),
				Dest = DeepCopy(io.Dest)
			})
		end
	end

	table.sort(inputOutputs, function (lhs, rhs)
		return GetLinkSortOrder(lhs) < GetLinkSortOrder(rhs)
	end)

	return inputOutputs
end

function GetLayersToSave(sceneLayers, links)
	if sceneLayers == nil then
		return
	end

	local layers = {}

	for _, layerName in ipairs(WorldLayersList) do
		layers[layerName] = {}
	end

	for _, link in ipairs(links) do
		local layerName = sceneLayers[link.Name]

		if layerName ~= nil then
			layers[layerName] = layers[layerName] or {}

			table.insert(layers[layerName], link.Name)
		end
	end

	local emptyLayers = {}

	for layerName, sceneList in pairs(layers) do
		if next(sceneList) == nil then
			table.insert(emptyLayers, layerName)
		else
			table.sort(sceneList)
		end
	end

	for _, layerName in ipairs(emptyLayers) do
		layers[layerName] = nil
	end

	return next(layers) ~= nil and layers or nil
end

function SaveWorld()
	local filepath = WorldFilePath or "./DATA/WORLDS/Temp.wld"

	_EngineFuncs[349](string.format("Saving world to \"%s\"...", filepath))

	local validNames = {}
	local worldToSave = {
		ManagersParameters = ManagersParams,
		Links = {},
		InputOutput = {},
		FriendlyName = WorldFriendlyName,
		NameLocId = WorldNameLocId
	}

	for _, scene in ipairs(world) do
		if scene.Parent == "" and string.sub(scene.NetName, 1, 1) == ":" and string.sub(scene.NetName, 2, 2) ~= ":" then
			local link = CreateLinkFromScene(scene)

			table.insert(worldToSave.Links, link)
		end
	end

	for _, link in ipairs(UnloadedLinks) do
		table.insert(worldToSave.Links, link)
	end

	table.sort(worldToSave.Links, function (lhs, rhs)
		return lhs.Name < rhs.Name
	end)

	for _, link in ipairs(worldToSave.Links) do
		validNames[link.Name] = true
	end

	worldToSave.Layers = GetLayersToSave(SceneLayers, worldToSave.Links)
	worldToSave.InputOutput = CreateIOFromValidNames(validNames)

	DumpToFile(filepath, worldToSave)

	local folder, name = string.match(filepath, "(.*)/([^/]*)%.wld")
	local backupFilepath = string.format("%s/backup/%s_%s.wld.backup", folder, name, os.date("%y%m%d_%H%M%S"))

	DumpToFile(backupFilepath, worldToSave, false)
	_EngineFuncs[349]("World saved.")
end

local function BuildRenderList()
	for i, scene in ipairs(world) do
		if scene.Loaded and not scene.Hidden and scene.MediaIndex ~= nil then
			if scene.IsDecal then
				_EngineFuncs[391](decalsToRender, scene.MediaIndex)
			else
				_EngineFuncs[391](fbxToRender, scene.MediaIndex)
			end
		end
	end

	_CScript.S0037115301515475976860730234(fbxToRender)
	_CScript.S0037115301515475976860730234(decalsToRender)
end

local function MotionDebugger_HideGame()
	_EngineFuncs[349]("hideGame")

	VisibilityBackup = {}

	for i, scene in ipairs(world) do
		if scene.Loaded and scene.MediaIndex ~= nil then
			for i = 0, _CScript.S08081604352425379654006602349857039842514(scene.MediaIndex) - 1 do
				if _CScript.S08271722344273189530440202349857039(scene.MediaIndex, i) then
					table.insert(VisibilityBackup, {
						scene.MediaIndex,
						i
					})
					_FFILocalFuncs[103](scene.MediaIndex, i, true)
				end
			end
		end
	end
end

local function MotionDebugger_RestoreGame()
	for _i, visualObj in ipairs(VisibilityBackup) do
		_FFILocalFuncs[103](visualObj[1], visualObj[2], false)
	end

	VisibilityBackup = nil
end

local function MotionDebugger_Display(show)
	local index = 0
	local shapeList = _EngineFuncs[176](0)

	while shapeList ~= nil do
		for shapeIndex, shape in ipairs(shapeList) do
			if shape.SubObject == 65536 then
				RenderDebugSphere(shape.Matrix.T, shape.Scale.x, Vector4(0, 1, 0, 0))
			elseif shape.SubObject == 65537 then
				RenderDebugBox(_FFILocalFuncs[120](shape.Matrix, shape.Scale), Vector4(0, 0, 1, 0))
			elseif shape.SubObject == 65538 then
				RenderDebugCapsule(shape.Matrix.T, shape.Matrix.J * shape.Scale.y, shape.Scale.x * 2, Vector4(1, 0, 0, 0))
			elseif show then
				_CScript.S08550122798525662615856702349857039842514(shape.MediaIndex, shape.SubObject, _FFILocalFuncs[120](shape.Matrix, shape.Scale))

				if not _CScript.S08271722344273189530440202349857039(shape.MediaIndex, shape.SubObject) then
					_FFILocalFuncs[103](shape.MediaIndex, shape.SubObject, false)
				end
			else
				_FFILocalFuncs[103](shape.MediaIndex, shape.SubObject, true)
			end
		end

		index = index + 1
		shapeList = _EngineFuncs[176](index)
	end
end

function WORLD_AI_EndFrame(IsEditor)
	for _, scene in ipairs(SceneToDelete) do
		WORLD_AI_DestroyScene(scene)
	end

	SceneToDelete = {}

	WORLD_AI_DestroyPendingMedia()

	if IsEditor and _CScript.S03480507761163385607547702349857039842(17) and _CScript.S034708515391092310624239023498570398425146(83) then
		SaveWorld()
	end
end

function WORLD_AI_RegisterMotionRange(MotionLow, Size, Lua)
	_EngineFuncs[346]("WORLD_AI_RegisterMotionRange is deprecated, this is now managed by the engine")
end

function WORLD_AI_RegisterMotion(Motion, Lua)
	_EngineFuncs[346]("WORLD_AI_RegisterMotion is deprecated, this is now managed by the engine")
end

function WORLD_AI_GetLuaFromMotion(Motion)
	_EngineFuncs[346]("WORLD_AI_GetLuaFromMotion is deprecated, please use MOTION_GetLua")

	return _CScript.S053800167471736753394882023498570(Motion)
end

function WORLD_AI_GetLuaFromNetName(netName)
	return NetNameToLua[netName]
end

function WORLD_AI_GetLuaFromNetNameWithoutMapID(netName)
	return NetNameToLua[GetObjectNetName(netName)]
end

function WORLD_AI_GetLuaFromNickname(Nickname)
	return NicknameToLua[Nickname]
end

function WORLD_AI_GetSceneIdFromNetName(NetName)
	return NetNameToSceneId[NetName]
end

function WORLD_AI_GetSceneFromSceneId(SceneId)
	return SceneIdsToScene[SceneId]
end

function WORLD_AI_GetSceneFromSceneMediaIndex(SceneMediaIndex)
	return SceneMediaIndexToScene[SceneMediaIndex]
end

function SendToOrigin(sceneMediaIndex, objectRank, sceneMatrix)
	if string.find(_EngineFuncs[271](sceneMediaIndex, objectRank), "ORIGIN_") == 1 then
		_CScript.S08550122798525662615856702349857039842514(sceneMediaIndex, objectRank, sceneMatrix)
		_CScript.S0856056368962943671936970234985703984251(sceneMediaIndex, objectRank, _FFILocalFuncs[97](sceneMediaIndex, objectRank))
		_EngineFuncs[286](sceneMediaIndex)
	else
		local father = _EngineFuncs[287](sceneMediaIndex, objectRank)

		if father ~= -1 then
			SendToOrigin(sceneMediaIndex, father, sceneMatrix)
		end
	end
end

local function InitObjectMatrix(object, sceneMediaIndex, sceneMatrix, templateName)
	local objectName = object.ObjectName or object.Name

	if objectName and objectName ~= "" and sceneMediaIndex ~= nil then
		object.Object = _EngineFuncs[272](sceneMediaIndex, objectName)

		if object.Object ~= nil then
			SendToOrigin(sceneMediaIndex, object.Object, sceneMatrix)

			if object.OldMatrix ~= nil and _EngineFuncs[285](sceneMediaIndex, object.Object) == object.OldMatrix then
				object.Matrix = nil
			end
		end
	end

	if object.Matrix ~= nil then
		object.LocalMatrix = object.Matrix
		object.Matrix = object.Matrix * sceneMatrix
	elseif sceneMediaIndex == nil then
		object.Matrix = sceneMatrix * (object.ScaleFactor or 1)
		object.LocalMatrix = nil
	elseif object.Object ~= nil then
		object.LocalMatrix = _FFILocalFuncs[97](sceneMediaIndex, object.Object)
		object.Matrix = _EngineFuncs[285](sceneMediaIndex, object.Object)
	elseif objectName == nil or objectName == "" then
		object.LocalMatrix = Matrix()
		object.Matrix = sceneMatrix
	else
		_EngineFuncs[349](string.format("Object %s not found in %s (%d objects)", objectName, _EngineFuncs[295](sceneMediaIndex), _CScript.S08081604352425379654006602349857039842514(sceneMediaIndex)))

		for i = 0, _CScript.S08081604352425379654006602349857039842514(sceneMediaIndex) - 1 do
			_EngineFuncs[349](_EngineFuncs[271](sceneMediaIndex, i))
		end

		_EngineFuncs[349](objectName .. " not found")
		_EngineFuncs[351](string.format("[LD/GRAPH]%s: \"%s\" not found in %s", templateName, objectName, _EngineFuncs[295](sceneMediaIndex)))

		return false
	end

	return true
end

local function ProcessDeferredLinks(Plug, sceneMatrixInv)
	if DeferredLinks[Plug.NetName] ~= nil then
		local deferredData = DeferredLinks[Plug.NetName]
		local netName = deferredData.Link.Name ~= nil and ":" .. deferredData.Link.Name or Plug.NetName
		local params = {
			NetName = netName,
			Matrix = Plug.Matrix * sceneMatrixInv,
			AnchorPlugName = deferredData.Link.LinkedPlug.AnchorPlugName,
			Parent = deferredData.Parent
		}

		if params.Parent ~= "" then
			Plug.ChildNetName = netName
			params.ParentPlug = Plug.NetName
		end

		InstanciateTemplate(deferredData.Link.LinkedPlug.Template, params)

		DeferredLinks[Plug.NetName] = nil
	end
end

function GetObjectNetName(Name, Parent)
	if not Parent or Parent == "" then
		Parent = string.format(":%08x", NetMemento.SessionId)
	end

	return string.format("%s:%s", Parent, Name)
end

function WORLD_AI_GetMapSessionID()
	return NetMemento.SessionId
end

function InstanciateLink(Link, Parent)
	local params = nil
	Parent = Parent or ""

	if isUserdataType(Link.SrcPlug) then
		params = {
			NetName = GetObjectNetName(Link.Name, Parent),
			Matrix = Link.SrcPlug
		}
	else
		local plugNetName = GetObjectNetName(Link.SrcPlug, Parent)

		if DeferredLinks[plugNetName] == nil then
			local plug = NetNameToPlug[plugNetName]

			if plug ~= nil then
				local netName = plugNetName
				plug.ChildNetName = plugNetName
				params = {
					NetName = netName,
					Matrix = plug.LocalMatrix
				}

				if Parent ~= "" then
					plug.ChildNetName = netName
					params.ParentPlug = plug.NetName
				end
			else
				DeferredLinks[plugNetName] = {
					Link = Link,
					Parent = Parent
				}
			end
		end
	end

	if params ~= nil then
		if Link.Override ~= nil then
			local override = DeepCopy(Link.Override)

			for k, v in pairs(params) do
				override[k] = v
			end

			params = override
		end

		params.Parent = Parent
		params.AnchorPlugName = Link.LinkedPlug.AnchorPlugName
		local sceneId = InstanciateTemplate(Link.LinkedPlug.Template, params)

		return sceneId
	end
end

function InstanciateLinks(Links, Parent)
	local newSceneIds = {}

	if Links ~= nil then
		for i, link in ipairs(Links) do
			if link.LinkedPlug.Template ~= "Character" then
				local layer = nil

				if Parent == nil then
					layer = SceneLayers[link.Name]
				elseif Parent.SceneLayers ~= nil then
					layer = Parent.SceneLayers[link.Name]
				end

				if layer == nil or not ExcludedLayers[layer] then
					local sceneId = InstanciateLink(link, Parent and Parent.NetName)

					if sceneId ~= nil then
						table.insert(newSceneIds, sceneId)
					end
				elseif Parent ~= nil then
					Parent.UnloadedLinks = Parent.UnloadedLinks or {}

					table.insert(Parent.UnloadedLinks, link)
				else
					table.insert(UnloadedLinks, link)
				end
			end
		end
	end

	return newSceneIds
end

function GetSceneChild(scene, linkName)
	local childNetName = scene.NetName .. ":" .. linkName

	return NetNameToScene[childNetName]
end

local function InitializeInputOutput(IO)
	local srcObject = GetObjectNetName(IO.Src.Object, IO.Parent)
	local destObject = GetObjectNetName(IO.Dest.Object, IO.Parent)

	if not IO.Linked then
		local srcLua = NetNameToLua[srcObject]
		local destLua = NetNameToLua[destObject]

		if srcLua ~= nil and destLua ~= nil then
			_EngineFuncs[359](srcLua, "LinkOutput", IO.Src.Slot, destLua, IO.Dest.Slot)

			IO.Linked = true
		end
	end
end

local function RegisterIO(io, SrcNetName, DestNetName)
	ObjectInputOutputs[SrcNetName] = ObjectInputOutputs[SrcNetName] or {
		Inputs = {},
		Outputs = {}
	}
	ObjectInputOutputs[DestNetName] = ObjectInputOutputs[DestNetName] or {
		Inputs = {},
		Outputs = {}
	}

	for _, output in ipairs(ObjectInputOutputs[SrcNetName].Outputs) do
		if DeepCompare(output, io) then
			_EngineFuncs[351](string.format("Duplicated inputs/outputs between %s and %s", io.Src.Object, io.Dest.Object))

			return
		end
	end

	for _, input in ipairs(ObjectInputOutputs[SrcNetName].Inputs) do
		if DeepCompare(input, io) then
			_EngineFuncs[351](string.format("Duplicated inputs/outputs between %s and %s", io.Src.Object, io.Dest.Object))

			return
		end
	end

	table.insert(WorldInputOutputs, io)
	table.insert(ObjectInputOutputs[SrcNetName].Outputs, io)
	table.insert(ObjectInputOutputs[DestNetName].Inputs, io)
	InitializeInputOutput(io)
end

function AddInputOutputList(InputOutputs, Parent)
	Parent = Parent or ""

	for _, io in ipairs(InputOutputs) do
		local ioCopy = DeepCopy(io)
		ioCopy.Parent = Parent
		local srcObject = GetObjectNetName(ioCopy.Src.Object, Parent)
		local destObject = GetObjectNetName(ioCopy.Dest.Object, Parent)

		RegisterIO(ioCopy, srcObject, destObject)
	end
end

function AddInputOutputLink(SrcNetName, SrcSlot, DestNetName, DestSlot, Parent)
	Parent = Parent or ""
	local srcRelName = string.match(SrcNetName, GetObjectNetName("(.*)", Parent))
	local destRelName = string.match(DestNetName, GetObjectNetName("(.*)", Parent))

	if srcRelName ~= nil and destRelName ~= nil then
		local io = {
			Parent = Parent,
			Src = {
				Object = srcRelName,
				Slot = SrcSlot
			},
			Dest = {
				Object = destRelName,
				Slot = DestSlot
			}
		}

		RegisterIO(io, SrcNetName, DestNetName)
	end
end

local function RemoveIOInTable(Table, RefIO)
	for index, io in ipairs(Table) do
		if io.Parent == RefIO.Parent and io.Src.Object == RefIO.Src.Object and io.Src.Slot == RefIO.Src.Slot and io.Dest.Object == RefIO.Dest.Object and io.Dest.Slot == RefIO.Dest.Slot then
			table.remove(Table, index)

			return
		end
	end
end

function RemoveInputOutputLink(SrcNetName, SrcSlot, DestNetName, DestSlot, Parent)
	Parent = Parent or ""
	local srcRelName = string.match(SrcNetName, GetObjectNetName("(.*)", Parent))
	local destRelName = string.match(DestNetName, GetObjectNetName("(.*)", Parent))

	if srcRelName ~= nil and destRelName ~= nil then
		local io = {
			Parent = Parent,
			Src = {
				Object = srcRelName,
				Slot = SrcSlot
			},
			Dest = {
				Object = destRelName,
				Slot = DestSlot
			}
		}

		RemoveIOInTable(WorldInputOutputs, io)
		RemoveIOInTable(ObjectInputOutputs[SrcNetName].Outputs, io)
		RemoveIOInTable(ObjectInputOutputs[DestNetName].Inputs, io)

		local srcLua = NetNameToLua[SrcNetName]
		local destLua = NetNameToLua[DestNetName]

		if srcLua ~= nil and destLua ~= nil then
			_EngineFuncs[359](srcLua, "RemoveLink", SrcSlot, destLua, DestSlot)
			_EngineFuncs[359](destLua, "InputUnlinked", DestSlot, srcLua)
		end
	end
end

function HideSpecialObjects(sceneMediaIndex)
	for objectIndex = 0, _CScript.S08081604352425379654006602349857039842514(sceneMediaIndex) - 1 do
		local objectName = _EngineFuncs[271](sceneMediaIndex, objectIndex)

		if objectName ~= nil and (string.match(objectName, "_COL$") ~= nil or string.match(objectName, "_CVX$") ~= nil or string.match(objectName, "_CLOTH$") ~= nil or string.match(objectName, "_HIDE$") ~= nil or string.match(objectName, "_GRAB$") ~= nil) then
			_FFILocalFuncs[103](sceneMediaIndex, objectIndex, true)
		end
	end
end

function KeepObjectList(sceneMediaIndex, objectList)
	local objectListIndexes = {}

	for _, objectName in ipairs(objectList) do
		table.insert(objectListIndexes, _EngineFuncs[272](sceneMediaIndex, objectName))

		local colIndex = _EngineFuncs[272](sceneMediaIndex, objectName .. "_COL")

		if colIndex ~= nil then
			table.insert(objectListIndexes, colIndex)
		end
	end

	_FFILocalFuncs[212](sceneMediaIndex, objectListIndexes, 1)
end

local function RegisterSpecialObjects(sceneMediaIndex)
	local onDelete = {}
	local FirstPass = true

	for objectIndex = 0, _CScript.S08081604352425379654006602349857039842514(sceneMediaIndex) - 1 do
		local objectName = _EngineFuncs[271](sceneMediaIndex, objectIndex)

		if string.match(objectName, "_DECAL$") ~= nil then
			_FFILocalFuncs[105](sceneMediaIndex, objectIndex, 4)

			if FirstPass then
				_EngineFuncs[391](DECALS_BAG_LINKEDFBX, sceneMediaIndex, false)
				table.insert(onDelete, function ()
					return
				end)

				FirstPass = false
			end
		end

		if string.match(objectName, "_3DDECAL$") ~= nil then
			local objectName = _EngineFuncs[271](sceneMediaIndex, objectIndex)
			local B = string.find(objectName, "_")

			if B then
				_FFILocalFuncs[103](sceneMediaIndex, objectIndex, true)
				Add_3DDecal(string.sub(objectName, 0, B - 1), _FFILocalFuncs[98](sceneMediaIndex, objectIndex))
			end
		end

		if string.match(objectName, "_SECTOR$") ~= nil then
			_FFILocalFuncs[103](sceneMediaIndex, objectIndex, true)

			local id = _FFILocalFuncs[3](VISIBILITY_SECTOR, _FFILocalFuncs[98](sceneMediaIndex, objectIndex))

			table.insert(onDelete, function ()
				_CScript.S087814618363527349020005023498570398(VISIBILITY_SECTOR, id)
			end)
		end

		if string.match(objectName, "_PLANET$") ~= nil then
			local Mat = _FFILocalFuncs[98](sceneMediaIndex, objectIndex)
			local X = Mat.T:Clone()
			X.w = Mat.I:Norm()

			_EngineFuncs[356](ManEnvironment, "SetAtmospherEnable", true, X)
			table.insert(onDelete, function ()
				return
			end)
		end

		if string.match(objectName, "_PROBE$") ~= nil then
			local probelightId = _EngineFuncs[359](Probelights, "AddProbeLightFromFbx", sceneMediaIndex, objectIndex, objectName, true)

			table.insert(onDelete, function ()
				_EngineFuncs[359](Probelights, "RemoveProbeLight", probelightId)
			end)
		end

		if string.match(objectName, "_VPAINT") ~= nil then
			_EngineFuncs[356](VPaint, "ApplyVPaint", sceneMediaIndex, objectIndex, objectName)
		end
	end

	return onDelete[1] ~= nil and onDelete or nil
end

local function isAncestor(sceneMediaIndex, objectIndex, ancestorIndex)
	if objectIndex == ancestorIndex then
		return true
	end

	local father = _EngineFuncs[287](sceneMediaIndex, objectIndex)

	if father == nil then
		return false
	else
		return isAncestor(sceneMediaIndex, father, ancestorIndex)
	end
end

local function GetVolume(scene)
	if scene.Loaded and not scene.Hidden and scene.MediaIndex ~= nil then
		local volumeMax = 0

		for i = 0, _CScript.S08081604352425379654006602349857039842514(scene.MediaIndex) - 1 do
			local bvMin, bvMax = _EngineFuncs[283](scene.MediaIndex, i)

			if bvMax ~= nil then
				local extends = bvMax - bvMin
				local volume = extends.x * extends.y * extends.z
				volumeMax = math.max(volumeMax, volume)
			end
		end

		return volumeMax
	end

	return 0
end

local function CallInstanciateCallback(scene, callback)
	local luaMediaIndex = nil

	if scene.Objects[1] ~= nil then
		luaMediaIndex = scene.Objects[1].LUAMediaIndex
	end

	local lua, func = nil

	if callback.Template ~= nil then
		local preloadData = PreloadedTemplates[callback.Template]

		if preloadData ~= nil then
			lua = preloadData.CallbackLua
			func = callback.IsMaster and preloadData.CallbackOnLoad or preloadData.CallbackOnReplicaLoad or preloadData.CallbackOnLoad
		end
	else
		lua = callback.LUA
		func = callback.Function
	end

	if lua ~= nil and func ~= nil then
		local valid = LuaManagerSet[lua] ~= nil

		if not valid then
			local luaSceneId = LuaToSceneId[lua]

			if luaSceneId ~= nil then
				local luaScene = SceneIdsToScene[luaSceneId]
				valid = luaScene ~= nil and luaScene.Loaded
			end
		end

		if valid then
			World_LogOutVerbose("Call %s:%s for scene %s(%s)", _EngineFuncs[295](lua) or lua, func, scene.NetName, scene.SceneId)
			_EngineFuncs[356](lua, func, scene.SceneId, luaMediaIndex, callback.Param)
		else
			World_LogOutVerbose("Delay call for lua %s:%s for scene %s(%s)", _EngineFuncs[295](lua) or lua, func, scene.NetName, scene.SceneId)

			CallbacksToCall[lua] = CallbacksToCall[lua] or {}
			callback.Scene = scene

			table.insert(CallbacksToCall, callback)
		end
	end
end

local function ActivateAllScenes()
	local initByRank = {}

	if not MapLoadedCalled then
		_CScript.S0742072526330903499128140234985()
	end

	table.sort(InactiveScenes, function (lhs, rhs)
		return lhs.NetName < rhs.NetName
	end)

	for _, scene in ipairs(InactiveScenes) do
		scene.Loaded = true

		for _, object in ipairs(scene.Objects) do
			if object.LUAMediaIndex ~= nil then
				initByRank[object.LUA] = initByRank[object.LUA] or {}

				table.insert(initByRank[object.LUA], object)
			end
		end
	end

	local order = dofile("./LUA/AI/INIT_ORDER.LUA")

	for _, lua in ipairs(order) do
		local objectList = initByRank[lua] or {}

		for _, object in ipairs(objectList) do
			if object.LUAMediaIndex == ManStatic then
				_EngineFuncs[359](ManStatic, "CreateObject", object)
			else
				_EngineFuncs[359](object.LUAMediaIndex, "InitAI", object)
			end
		end

		initByRank[lua] = nil
	end

	for _, objectList in pairs(initByRank) do
		for _, object in ipairs(objectList) do
			if object.LUAMediaIndex == ManStatic then
				_EngineFuncs[359](ManStatic, "CreateObject", object)
			else
				_EngineFuncs[359](object.LUAMediaIndex, "InitAI", object)
			end

			if CallbacksToCall[object.LUAMediaIndex] ~= nil then
				local callbackList = CallbacksToCall[object.LUAMediaIndex]
				CallbacksToCall[object.LUAMediaIndex] = nil

				for _, callback in ipairs(callbackList) do
					CallInstanciateCallback(callback.Scene, callback)
				end
			end
		end
	end

	for _, scene in ipairs(InactiveScenes) do
		for _, object in ipairs(scene.Objects) do
			if ObjectInputOutputs[object.NetName] ~= nil then
				for _, io in ipairs(ObjectInputOutputs[object.NetName].Inputs or {}) do
					InitializeInputOutput(io)
				end

				for _, io in ipairs(ObjectInputOutputs[object.NetName].Outputs or {}) do
					InitializeInputOutput(io)
				end
			end
		end
	end

	for _, scene in ipairs(InactiveScenes) do
		local callback = IntanciateTemplateCallback[scene.SceneId]

		if callback then
			CallInstanciateCallback(scene, callback)

			IntanciateTemplateCallback[scene.SceneId] = nil
		end
	end

	InactiveScenes = {}

	if not MapLoadedCalled then
		LoadWorldRequest = nil
		MapLoadedCalled = true

		_EngineFuncs[387](201, NetMemento.SessionId, WorldFriendlyName)

		if not _CScript.S06640856874094908125333102349857039842(NetObject) then
			_EngineFuncs[155](NetObject, nil, "OnPeerLoadWorld", _CScript.S06470345929670131697729902349857039842(), NetMemento.SessionId)
		end

		_CScript.S0072005525207176097357950234985703984251()
		_EngineFuncs[381](201)
	end

	renderListDirty = true
	LayersDirty = true
end

local function AddPlugToScene(scene, plugName)
	for _, plug in ipairs(scene.Plugs) do
		if plug.Name == plugName then
			return
		end
	end

	table.insert(scene.Plugs, {
		Name = plugName
	})
end

local function AreManagersReady(logNotReady)
	for _, manager in ipairs(ManagerList) do
		local ready = _EngineFuncs[357](manager.MediaIndex, "IsReadyAI")

		if ready ~= nil and not ready then
			if logNotReady then
				World_LogOut("Manager %s is not ready", _EngineFuncs[295](manager.MediaIndex))
			end

			return false
		end
	end

	return true
end

local function InitializeScene(scene)
	NbSceneToLoad = NbSceneToLoad - 1
	scene.NBResourceToLoad = nil

	if scene.Matrix == nil then
		scene.Matrix = Matrix()

		if scene.Position ~= nil then
			scene.Matrix.T = scene.Position
		end
	end

	if scene.Parent ~= nil and scene.Parent ~= "" then
		local parentScene = NetNameToScene[scene.Parent]
		scene.Matrix = scene.Matrix * parentScene.Matrix
	end

	if scene.MediaIndex ~= nil then
		if scene.ObjectsToKeep then
			KeepObjectList(scene.MediaIndex, scene.ObjectsToKeep)
		end

		HideSpecialObjects(scene.MediaIndex)
		_CScript.S086108144691481835442471023498570398425(scene.MediaIndex)

		for _, object in ipairs(scene.Objects) do
			if object.ScaleFactor ~= nil then
				_EngineFuncs[351](string.format("Object \"%s\" scale factor is deprecated, apply the scale factor to the scene", scene.NetName))

				scene.ScaleFactor = object.ScaleFactor
			end
		end

		if scene.ScaleFactor ~= nil then
			_CScript.S0856056368962943671936970234985703984251(scene.MediaIndex, 0, _FFILocalFuncs[97](scene.MediaIndex, 0) * scene.ScaleFactor)
		end

		for i = 0, _CScript.S08081604352425379654006602349857039842514(scene.MediaIndex) - 1 do
			local objectName = _EngineFuncs[271](scene.MediaIndex, i)

			if objectName == nil then
				_EngineFuncs[351](string.format("The object %s of the scene %s has no name", i, _EngineFuncs[295](scene.MediaIndex)))

				break
			end

			if string.match(objectName, "^NODE_") ~= nil or string.match(objectName, "_NODE_?%d*$") ~= nil then
				scene.Plugs = scene.Plugs or {}

				AddPlugToScene(scene, objectName)
			end
		end

		if scene.AnchorPlugName ~= nil then
			local plugIndex = _EngineFuncs[272](scene.MediaIndex, scene.AnchorPlugName)
			local plugMatrix = nil

			if plugIndex ~= nil then
				plugMatrix = _EngineFuncs[285](scene.MediaIndex, plugIndex)
			else
				for _, plug in ipairs(scene.Plugs or {}) do
					if plug.Name == scene.AnchorPlugName then
						plugMatrix = plug.Matrix
					end
				end
			end

			if plugMatrix ~= nil then
				scene.Matrix = _FFILocalFuncs[159](plugMatrix) * PlugSnapTransform * scene.Matrix
			else
				_EngineFuncs[349](string.format("Plug %s not found in %s", scene.AnchorPlugName, _EngineFuncs[295](scene.MediaIndex)))
			end

			if scene.Parent == "" then
				scene.AnchorPlugName = nil
			end
		end

		local decal_mask = scene.DecalMask or 1

		_FFILocalFuncs[84](scene.MediaIndex, decal_mask)
		_EngineFuncs[286](scene.MediaIndex, scene.Matrix)

		scene.OnDelete = RegisterSpecialObjects(scene.MediaIndex)
	end

	if scene.MediaIndexList ~= nil then
		for index, sceneMediaIndex in pairs(scene.MediaIndexList) do
			if index ~= 1 then
				HideSpecialObjects(sceneMediaIndex)
				_EngineFuncs[286](sceneMediaIndex, scene.Matrix)

				if scene.ScaleFactor ~= nil then
					_CScript.S0856056368962943671936970234985703984251(sceneMediaIndex, 0, _FFILocalFuncs[97](sceneMediaIndex, 0) * scene.ScaleFactor)
				end
			end
		end
	end

	if scene.ScaleFactor ~= nil then
		for _, object in ipairs(scene.Objects) do
			object.ScaleFactor = scene.ScaleFactor
		end
	end

	if scene.EditorMediaIndex ~= nil and scene.EditorMediaIndex ~= scene.MediaIndex then
		HideSpecialObjects(scene.EditorMediaIndex)

		if scene.ScaleFactor ~= nil then
			_CScript.S0856056368962943671936970234985703984251(scene.EditorMediaIndex, 0, _FFILocalFuncs[97](scene.EditorMediaIndex, 0) * scene.ScaleFactor)
		end

		_EngineFuncs[286](scene.EditorMediaIndex, scene.Matrix)
	end

	for _, plug in ipairs(scene.Plugs or {}) do
		plug.NetName = scene.NetName .. ":" .. plug.Name

		InitObjectMatrix(plug, scene.MediaIndex, scene.Matrix, scene.TemplateName)

		NetNameToPlug[plug.NetName] = plug
	end

	for _, object in ipairs(scene.Objects) do
		InitObjectMatrix(object, scene.MediaIndex, scene.Matrix, scene.TemplateName)

		if object.LUAMediaIndex ~= nil then
			NetNameToLua[object.NetName] = object.LUAMediaIndex

			if object.LUAMediaIndex ~= ManStatic then
				LuaToSceneId[object.LUAMediaIndex] = object.SceneId
			end
		elseif object.MotionStaticMeshName ~= nil then
			local objectIndex = _EngineFuncs[272](scene.MediaIndex, object.MotionStaticMeshName)
			object.MotionStaticID = _EngineFuncs[200](scene.MediaIndex, objectIndex)
		end

		if object.Nickname then
			NicknameToLua[object.Nickname] = object.LUAMediaIndex
		end
	end

	local sceneMatrixInv = _FFILocalFuncs[159](scene.Matrix)

	for _, plug in ipairs(scene.Plugs or {}) do
		ProcessDeferredLinks(plug, sceneMatrixInv)
	end

	table.insert(InactiveScenes, scene)
end

local DeletePreloadTemplate = nil

local function DeletePreloadScene(Scene)
	for _, object in ipairs(Scene.Objects) do
		if object.LUAMediaIndex and object.LUAMediaIndex ~= ManStatic then
			_EngineFuncs[296](object.LUAMediaIndex)
		end
	end

	if Scene.MediaIndex ~= nil then
		_EngineFuncs[296](Scene.MediaIndex)
	end

	if Scene.EditorMediaIndex ~= nil and Scene.EditorMediaIndex ~= Scene.MediaIndex then
		_EngineFuncs[296](Scene.EditorMediaIndex)
	end

	if Scene.PreloadedTemplates ~= nil then
		for _, preloadData in ipairs(Scene.PreloadedTemplates) do
			DeletePreloadTemplate(preloadData)
		end
	end

	SceneIdsToScene[Scene.SceneId] = nil
end

function DeletePreloadTemplate(PreloadData)
	local normalizedName = string.lower(PreloadData.TemplateName)
	local model = PreloadedScenes[normalizedName]
	model.Preloaders[PreloadData.TemplateId] = nil

	if next(model.Preloaders) == nil then
		DeletePreloadScene(model)

		PreloadedScenes[normalizedName] = nil
	end

	PreloadedTemplates[PreloadData.TemplateId] = nil
end

function GetLuasFromScene(scene)
	local retValue = {}

	for i, v in ipairs(scene.Objects) do
		table.insert(retValue, v.LUAMediaIndex)
	end

	return retValue
end

local function FinalizeResourceLoad(owner, initFunc)
	owner.NBResourceToLoad = owner.NBResourceToLoad - 1

	if owner.NBResourceToLoad == 0 and initFunc ~= nil then
		initFunc(owner)
	end
end

function WORLD_AI_OnPreloadCalled(mediaIndex, dependencies)
	MediaPreloadCalledCallbacks[mediaIndex](dependencies)

	MediaPreloadCalledCallbacks[mediaIndex] = nil
end

local function RegisterResourceLoadCallback(owner, mediaIndex, initFunc, object)
	if MediaLoadedCallbacks[mediaIndex] == nil then
		MediaLoadedCallbacks[mediaIndex] = {}
	end

	local onlyPreload = initFunc == nil
	owner.NBResourceToLoad = owner.NBResourceToLoad + 1

	local function callback(index)
		if not owner.Destroying and not owner.Destroyed then
			local hasPreload = false

			if object ~= nil then
				_EngineFuncs[353](index, 4, object.SceneMediaIndex)

				hasPreload = _CScript.S037817656647857412027535023498570(index, "PreloadAIFromWorld")

				_EngineFuncs[383](178, index, "PreloadAIFromWorld", object, onlyPreload)
			end

			if hasPreload then
				MediaPreloadCalledCallbacks[index] = function (dependencies)
					for _, dep in ipairs(dependencies) do
						if _CScript.S04231257737446043585826702349857039842514(dep) then
							RegisterResourceLoadCallback(owner, dep, initFunc)
						else
							_EngineFuncs[351](string.format("Invalid dependency %s for the resource \"%s\"", dep, _EngineFuncs[295](index)))
						end
					end

					FinalizeResourceLoad(owner, initFunc)
				end
			else
				FinalizeResourceLoad(owner, initFunc)
			end
		end
	end

	table.insert(MediaLoadedCallbacks[mediaIndex], callback)
end

local function LoadAIResource(scene, resourceName, object)
	local mediaIndex = _CScript.S04260337395015127791801002349857(resourceName)

	RegisterResourceLoadCallback(scene, mediaIndex, InitializeScene, object)

	return mediaIndex
end

local function PreloadAIResource(scene, resourceName, object)
	local mediaIndex = _CScript.S04260337395015127791801002349857(resourceName)

	RegisterResourceLoadCallback(scene, mediaIndex, nil, object)

	return mediaIndex
end

local nextSceneId = 0

local function GetNewSceneId()
	nextSceneId = nextSceneId + 1

	return nextSceneId
end

local function CopyObjectParamsFromScene(object, scene, name)
	object.SceneNetName = scene.NetName
	object.TemplateName = scene.TemplateName
	object.NetName = scene.NetName .. ":" .. name
	object.SceneMediaIndex = scene.MediaIndex
	object.EditorMediaIndex = scene.EditorMediaIndex
	object.SceneId = scene.SceneId
	object.World = WorldMediaIndex

	if scene.FBX ~= nil and type(scene.FBX) == "table" then
		object.FBX = scene.FBX[1]
	else
		object.FBX = scene.FBX
	end

	object.Master = scene.Master
	object.MasterPeerID = scene.MasterPeerID
end

local function ParseLayers(layerList)
	local layerSet = {}
	WorldLayersList = {
		"-Default-",
		"-Duel-",
		"-FFA-",
		"-TDM-",
		"-KING-",
		"-GUNMODE-EXCLUDE-",
		"-GUNMODE-",
		"-DOMINATION-",
		"-OSOK-",
		"-OSOK-EXCLUDE-",
		"-CHIVALRY-",
		"-PAYLOAD-"
	}

	for _, layerName in ipairs(WorldLayersList) do
		layerSet[layerName] = true
	end

	SceneLayers = {}

	if layerList ~= nil then
		for layerName, sceneList in pairs(layerList) do
			if not layerSet[layerName] then
				layerSet[layerName] = true

				table.insert(WorldLayersList, layerName)
			end

			for _, sceneName in ipairs(sceneList) do
				SceneLayers[sceneName] = layerName
			end
		end
	end

	table.sort(WorldLayersList)
end

local function ParseSceneLayers(scene)
	if scene.Layers then
		local worldLayersDirty = false
		local layerSet = {}

		for _, layerName in ipairs(WorldLayersList) do
			layerSet[layerName] = true
		end

		scene.SceneLayers = {}

		for layerName, sceneList in pairs(scene.Layers) do
			if not layerSet[layerName] then
				layerSet[layerName] = true

				table.insert(WorldLayersList, layerName)

				worldLayersDirty = true
			end

			for _, sceneName in ipairs(sceneList) do
				scene.SceneLayers[sceneName] = layerName
			end
		end

		if worldLayersDirty then
			table.sort(WorldLayersList)
		end
	end
end

function WORLD_AI_LoadScene(scene, Callback)
	scene.NBResourceToLoad = 0

	if NetNameToSceneId[scene.NetName] ~= nil then
		_EngineFuncs[351](string.format("A scene with the NetName \"%s\" already exists", scene.NetName))

		return
	end

	table.insert(world, scene)

	NbSceneToLoad = NbSceneToLoad + 1
	local objectNameList = {}
	scene.SceneId = GetNewSceneId()
	SceneIdsToScene[scene.SceneId] = scene
	NetNameToScene[scene.NetName] = scene
	NetNameToSceneId[scene.NetName] = scene.SceneId

	if scene.FBX ~= nil then
		if type(scene.FBX) == "table" then
			scene.MediaIndexList = {}

			for index, fbx in pairs(scene.FBX) do
				local mediaIndex = LoadAIResource(scene, string.format("%s[%s,%s]UNIC", fbx, scene.NetName, index))
				scene.MediaIndexList[index] = mediaIndex

				_CScript.S04430930300979720401074802349857(mediaIndex)

				SceneMediaIndexToScene[mediaIndex] = scene
			end

			scene.MediaIndex = scene.MediaIndexList[1]
		else
			local ext = string.find(scene.FBX, ".WFBX")

			if ext ~= nil then
				local NameNoExt = string.sub(scene.FBX, 1, ext - 1)
				scene.MediaIndex = LoadAIResource(scene, string.format("%s[%s]%s", NameNoExt, scene.NetName, ".WFBX"))
			else
				scene.MediaIndex = LoadAIResource(scene, string.format("%s[%s]UNIC", scene.FBX, scene.NetName))
			end

			SceneMediaIndexToScene[scene.MediaIndex] = scene

			_CScript.S04430930300979720401074802349857(scene.MediaIndex)
		end
	end

	if scene.EditorFbx ~= nil then
		scene.EditorMediaIndex = LoadAIResource(scene, string.format("%s[E:%s]UNIC", scene.EditorFbx, scene.NetName))
		SceneMediaIndexToScene[scene.EditorMediaIndex] = scene

		_CScript.S04430930300979720401074802349857(scene.EditorMediaIndex)
	else
		scene.EditorMediaIndex = scene.MediaIndex
	end

	local objectNameList = {}
	scene.Objects = scene.Objects or {}

	for rank, object in ipairs(scene.Objects) do
		if object.LUA then
			local name = object.Name or tostring(rank)

			if objectNameList[name] ~= nil then
				name = string.format("%s%d", object.Name, rank)
			end

			objectNameList[name] = true

			CopyObjectParamsFromScene(object, scene, name)

			if object.LUA == "AI_STATIC" then
				object.LUAMediaIndex = ManStatic
			else
				object.LUAMediaIndex = LoadAIResource(scene, string.format(".\\LUA\\AI\\%s[%s].LUA", object.LUA, object.NetName), object)
			end
		end
	end

	if scene.IsDecal then
		_FFILocalFuncs[85](scene.MediaIndex, scene.DecalMask or 1)
	end

	IntanciateTemplateCallback[scene.SceneId] = Callback

	ParseSceneLayers(scene)

	if scene.Links ~= nil then
		InstanciateLinks(scene.Links, scene)
	end

	if scene.InputOutput ~= nil then
		AddInputOutputList(scene.InputOutput, scene.NetName)
	end

	if scene.NBResourceToLoad == 0 then
		InitializeScene(scene)
	end

	return scene.SceneId
end

function WORLD_AI_AddScene(scene, Callback)
	return WORLD_AI_LoadScene(scene, Callback)
end

local function InstanciateTemplateLocal(TemplateId, InstanceId, InitialMatrix, isMaster, delayReplication)
	delayReplication = delayReplication or nil
	local preloadData = PreloadedTemplates[TemplateId]

	if preloadData == nil then
		if isMaster then
			_EngineFuncs[351]("Unknown template id to instanciate: ", TemplateId)
		else
			TemplatesToInstanciate[TemplateId] = TemplatesToInstanciate[TemplateId] or {}

			table.insert(TemplatesToInstanciate[TemplateId], {
				TemplateId,
				InstanceId,
				InitialMatrix
			})
		end

		return nil
	end

	local netName = string.format("%s:%s", preloadData.NetName, InstanceId)

	if NetNameToSceneId[netName] ~= nil then
		return nil
	end

	local params = preloadData.Params ~= nil and _EngineFuncs[304](preloadData.Params) or {}
	params.Matrix = InitialMatrix
	params.NetName = netName
	params.MasterPeerID = isMaster and _CScript.S06470345929670131697729902349857039842() or InstanceId % 8
	local callback = {
		Template = TemplateId,
		IsMaster = isMaster,
		Param = InstanceId
	}
	local sceneId = InstanciateTemplate(preloadData.TemplateName, params, callback)
	InstanciatedSceneList[netName] = {
		TemplateId,
		InstanceId,
		InitialMatrix,
		delayReplication
	}

	return sceneId
end

local function PreloadScene(TemplateName)
	local normalizedName = string.lower(TemplateName)
	local scene = PreloadedScenes[normalizedName]

	if scene ~= nil then
		return scene
	end

	local template = GetTemplate(TemplateName)

	if template == nil then
		error(string.format("The template \"%s\" doesn't exist", TemplateName))

		return nil
	end

	scene = _EngineFuncs[304](template)
	scene.TemplateName = TemplateName
	scene.NBResourceToLoad = 0
	scene.NetName = string.format("*%s", TemplateName)
	scene.NetId = _CScript.S066217942032447147764542023498570398(scene.NetName)
	scene.SceneId = GetNewSceneId()
	scene.Preloaders = {}
	PreloadedScenes[normalizedName] = scene
	SceneIdsToScene[scene.SceneId] = scene

	if scene.FBX ~= nil then
		if type(scene.FBX) == "table" then
			scene.MediaIndexList = {}

			for index, fbx in pairs(scene.FBX) do
				scene.MediaIndexList[index] = PreloadAIResource(scene, string.format("%s[%s,%s]UNIC", fbx, scene.NetName, index))
			end
		else
			scene.MediaIndex = PreloadAIResource(scene, string.format("%s[%s]UNIC", scene.FBX, scene.NetName))
		end
	end

	if scene.EditorFbx ~= nil then
		scene.EditorMediaIndex = PreloadAIResource(scene, string.format("%s[E:%s]UNIC", scene.EditorFbx, scene.NetName))
	end

	local objectNameList = {}
	scene.Objects = scene.Objects or {}

	for rank, object in ipairs(scene.Objects) do
		if object.LUA and object.LUA ~= "AI_STATIC" then
			local name = object.Name or tostring(rank)

			if objectNameList[name] ~= nil then
				name = string.format("%s%d", object.Name, rank)
			end

			objectNameList[name] = true

			CopyObjectParamsFromScene(object, scene, name)

			object.LUAMediaIndex = PreloadAIResource(scene, string.format(".\\LUA\\AI\\%s[%s].LUA", object.LUA, object.NetName), object)
		end
	end

	return scene
end

function WORLD_AI_PreloadTemplate(PreloadData)
	local netName = ""

	if PreloadData.ManagerNetName == nil then
		local parent = SceneIdsToScene[PreloadData.ParentSceneId]

		if parent == nil then
			_EngineFuncs[351](string.format("Invalid parent id: %s while preloading %s", PreloadData.ParentSceneId, PreloadData.TemplateName))
			_EngineFuncs[349](PreloadData)

			return
		end

		parent.PreloadedTemplates = parent.PreloadedTemplates or {}

		table.insert(parent.PreloadedTemplates, PreloadData)

		local index = #parent.PreloadedTemplates
		netName = string.format("*%s:%s:%s", parent.NetName, PreloadData.TemplateName, index)
	else
		netName = string.format("*%s:%s", PreloadData.ManagerNetName, PreloadData.TemplateName)
	end

	local templateId = _CScript.S066217942032447147764542023498570398(netName)
	local model = PreloadScene(PreloadData.TemplateName)

	if model == nil then
		return
	end

	PreloadData.NetName = netName
	PreloadData.TemplateId = templateId
	PreloadedTemplates[templateId] = PreloadData
	model.Preloaders[templateId] = true

	if TemplatesToInstanciate[templateId] ~= nil then
		for _, object in ipairs(TemplatesToInstanciate[templateId]) do
			local _, instanceId, initialMatrix = table.unpack(object)

			InstanciateTemplateLocal(templateId, instanceId, initialMatrix, false)
		end

		TemplatesToInstanciate[templateId] = nil
	end

	return templateId
end

function OnPeerInstanciateTemplate(PeerSessionId, TemplateId, InstanceId, InitialMatrix)
	if PeerSessionId ~= NetMemento.SessionId then
		return
	end

	InstanciateTemplateLocal(TemplateId, InstanceId, InitialMatrix, false)
	_EngineFuncs[156](-1, NetObject, "InstanciateTemplateReplica", NetMemento.SessionId, TemplateId, InstanceId, InitialMatrix)
end

function InstanciateTemplateReplica(MasterSessionId, TemplateId, InstanceId, InitialMatrix)
	if MasterSessionId == NetMemento.SessionId then
		InstanciateTemplateLocal(TemplateId, InstanceId, InitialMatrix, false)
	end
end

function InstanciateTemplateList(MasterSessionId, ObjectList)
	if MasterSessionId == NetMemento.SessionId then
		for _, object in ipairs(ObjectList) do
			local templateId, instanceId, initialMatrix = table.unpack(object)

			InstanciateTemplateLocal(templateId, instanceId, initialMatrix, false)
		end
	end
end

function InstanciateTemplateNet(TemplateId, InitialMatrix, delayReplication)
	local instanceId = InstanciateCounter * 8 + _CScript.S06470345929670131697729902349857039842()
	InstanciateCounter = InstanciateCounter + 1
	local sceneId = InstanciateTemplateLocal(TemplateId, instanceId, InitialMatrix, true, delayReplication)

	if not delayReplication then
		if _CScript.S06640856874094908125333102349857039842(NetObject) then
			_EngineFuncs[156](-1, NetObject, "InstanciateTemplateReplica", NetMemento.SessionId, TemplateId, instanceId, InitialMatrix)
		else
			_EngineFuncs[155](NetObject, nil, "OnPeerInstanciateTemplate", NetMemento.SessionId, TemplateId, instanceId, InitialMatrix)
		end
	end

	return sceneId
end

function ReplicateTemplateNet(SceneId)
	local scene = SceneIdsToScene[SceneId]

	if scene == nil then
		_EngineFuncs[351](string.format("Can't replicate an instanciated template: the scene with id \"%s\" was not found", SceneId))

		return
	end

	local instanciatedScene = InstanciatedSceneList[scene.NetName]

	if instanciatedScene == nil then
		_EngineFuncs[351](string.format("Can't replicate an instanciated template: the scene \"%s\" (%s) is not instanciated", scene.NetName, SceneId))

		return
	end

	local templateId, instanceId, initialMatrix, delayReplication = table.unpack(instanciatedScene)

	if not delayReplication then
		_EngineFuncs[346](string.format("Can't replicate an instanciated template: the scene \"%s\" (%s) is already replicated", scene.NetName, SceneId))

		return
	end

	instanciatedScene[4] = false

	if _CScript.S06640856874094908125333102349857039842(NetObject) then
		_EngineFuncs[156](-1, NetObject, "InstanciateTemplateReplica", NetMemento.SessionId, templateId, instanceId, initialMatrix)
	else
		_EngineFuncs[155](NetObject, nil, "OnPeerInstanciateTemplate", NetMemento.SessionId, templateId, instanceId, initialMatrix)
	end
end

function OnPeerLoadWorld(PeerId, PeerSessionId)
	if PeerSessionId ~= NetMemento.SessionId then
		return
	end

	local objectList = {}

	for _, object in pairs(InstanciatedSceneList) do
		if not object[4] then
			table.insert(objectList, object)
		end
	end

	_EngineFuncs[156](PeerId, NetObject, "InstanciateTemplateList", NetMemento.SessionId, objectList)
end

local function DestroyTemplateInstance(TemplateId, InstanceId)
	local preloadData = PreloadedTemplates[TemplateId]

	if preloadData == nil then
		return
	end

	local netName = string.format("%s:%s", preloadData.NetName, InstanceId)
	local sceneId = NetNameToSceneId[netName]

	if sceneId == nil then
		return
	end

	WORLD_AI_RegisterDestroy(sceneId)
end

function OnPeerDestroyTemplate(TemplateId, InstanceId)
	DestroyTemplateInstance(TemplateId, InstanceId)
	_EngineFuncs[156](-1, NetObject, "DestroyTemplateReplica", TemplateId, InstanceId)
end

function DestroyTemplateReplica(TemplateId, InstanceId)
	DestroyTemplateInstance(TemplateId, InstanceId)
end

local function IsSceneLoaded(SceneId)
	if SceneIdsToScene[SceneId] == nil then
		_EngineFuncs[351](string.format("Invalid scene id: %d", SceneId))
	end

	return SceneIdsToScene[SceneId].Loaded
end

function WORLD_AI_IsLoaded(SceneId)
	if type(SceneId) == "table" then
		for _, id in ipairs(SceneId) do
			if not IsSceneLoaded(id) then
				return false
			end
		end

		return true
	else
		return IsSceneLoaded(SceneId)
	end
end

function WORLD_AI_LuaIsLoaded(luaMediaIndex)
	if luaMediaIndex == nil then
		return false
	end

	local sceneId = LuaToSceneId[luaMediaIndex]

	return sceneId ~= nil and IsSceneLoaded(sceneId)
end

function EventFinishedLoaded(FinishedMedia)
	if MediaLoadedCallbacks[FinishedMedia] then
		for _, callback in ipairs(MediaLoadedCallbacks[FinishedMedia]) do
			callback(FinishedMedia)
		end

		MediaLoadedCallbacks[FinishedMedia] = nil
	end
end

local function RemoveSceneFromInactives(scene)
	if not scene.Loaded then
		for index, loadingScene in ipairs(InactiveScenes) do
			if loadingScene == scene then
				table.remove(InactiveScenes, index)

				return
			end
		end

		NbSceneToLoad = NbSceneToLoad - 1
	end
end

local function CallOnDestroy(sceneId, callAsynchronously)
	local callbacks = DeepCopy(OnSceneDestroy[sceneId] or {})
	OnSceneDestroy[sceneId] = nil
	local callFunc = callAsynchronously and _EngineFuncs[356] or _EngineFuncs[359]

	for luaMediaIndex, callbackList in pairs(callbacks) do
		for callback, parameters in pairs(callbackList) do
			if _CScript.S0427097092706268675145110234985703984251(luaMediaIndex) then
				for _, params in ipairs(parameters) do
					callFunc(luaMediaIndex, callback, table.unpack(params))
				end
			end
		end
	end

	local scene = SceneIdsToScene[sceneId]

	for _, link in ipairs(scene.Links or {}) do
		local name = link.Name or link.SrcPlug
		local childNetName = scene.NetName .. ":" .. name
		local child = NetNameToScene[childNetName]

		if child ~= nil then
			CallOnDestroy(child.SceneId, callAsynchronously)
		end
	end
end

function WORLD_AI_RegisterDestroy(sceneId)
	local scene = SceneIdsToScene[sceneId]

	if scene ~= nil then
		table.insert(SceneToDelete, scene)

		if scene.Parent == "" then
			table.insert(DestroyedPermanentScenes, CreateLinkFromScene(scene))
		end

		scene.Destroying = true

		CallOnDestroy(sceneId, true)
	end
end

function RestoreDestroyedScenes()
	InstanciateLinks(DestroyedPermanentScenes)

	DestroyedPermanentScenes = {}
end

function WORLD_AI_OnDestroy(sceneId, callback, ...)
	OnSceneDestroy[sceneId] = OnSceneDestroy[sceneId] or {}
	local callerMediaIndex = _CScript.S0376022972781146433040980234985703984251463()

	if callback == nil then
		_EngineFuncs[351]("Invalid nil callback registered")
	else
		local params = {
			...
		}
		OnSceneDestroy[sceneId][callerMediaIndex] = OnSceneDestroy[sceneId][callerMediaIndex] or {}
		local parameters = OnSceneDestroy[sceneId][callerMediaIndex][callback] or {}

		table.insert(parameters, next(params) and params or {
			sceneId
		})

		OnSceneDestroy[sceneId][callerMediaIndex][callback] = parameters
	end
end

function WORLD_AI_OnLuaDestroy(luaMediaIndex, callback, ...)
	local sceneId = LuaToSceneId[luaMediaIndex]

	if sceneId == nil then
		_EngineFuncs[351](string.format("Can't register a destruction callback for the lua media index %d (%s)", luaMediaIndex, _EngineFuncs[295](luaMediaIndex)))

		return
	end

	if next({
		...
	}) then
		WORLD_AI_OnDestroy(sceneId, callback, ...)
	else
		WORLD_AI_OnDestroy(sceneId, callback, luaMediaIndex)
	end
end

function WORLD_AI_OnMotionDestroy(motionIndex, callback, ...)
	local luaMediaIndex = _CScript.S053800167471736753394882023498570(motionIndex)

	if luaMediaIndex == nil then
		_EngineFuncs[351](string.format("Can't register a destruction callback for the motion index %d", motionIndex))
	end

	if next({
		...
	}) then
		WORLD_AI_OnLuaDestroy(luaMediaIndex, callback, ...)
	else
		WORLD_AI_OnLuaDestroy(luaMediaIndex, callback, motionIndex)
	end
end

function WORLD_AI_UnregisterOnDestroy(sceneId, callback)
	local callerMediaIndex = _CScript.S0376022972781146433040980234985703984251463()

	if OnSceneDestroy[sceneId] ~= nil and OnSceneDestroy[sceneId][callerMediaIndex] ~= nil then
		OnSceneDestroy[sceneId][callerMediaIndex][callback] = nil
	end
end

function WORLD_AI_UnregisterOnLuaDestroy(luaMediaIndex, callback)
	local sceneId = LuaToSceneId[luaMediaIndex]

	if sceneId ~= nil then
		WORLD_AI_UnregisterOnDestroy(sceneId, callback)
	end
end

function WORLD_AI_UnregisterOnMotionDestroy(motionIndex, callback)
	local luaMediaIndex = _CScript.S053800167471736753394882023498570(motionIndex)

	if luaMediaIndex ~= nil then
		WORLD_AI_UnregisterOnLuaDestroy(luaMediaIndex, callback)
	end
end

function WORLD_AI_ExcludeLayer(layerName)
	if not IsBuildMode then
		ExcludedLayers[layerName] = true
	end
end

function WORLD_AI_LoadLayer(layerName)
	ExcludedLayers[layerName] = nil
	local newUnloadedList = {}

	for _, link in ipairs(UnloadedLinks) do
		local layer = SceneLayers[link.Name]

		if layer == layerName then
			InstanciateLink(link)
		else
			table.insert(newUnloadedList, link)
		end
	end

	UnloadedLinks = newUnloadedList

	for _, scene in ipairs(world) do
		if scene.UnloadedLinks ~= nil then
			local newUnloadedList = {}

			for _, link in ipairs(scene.UnloadedLinks) do
				local layer = scene.SceneLayers[link.Name]

				if layer == layerName then
					InstanciateLink(link, scene.NetName)
				else
					table.insert(newUnloadedList, link)
				end
			end

			scene.UnloadedLinks = newUnloadedList
		end
	end
end

function WORLD_AI_DisplayScene(sceneId, visible)
	local result = false
	local scene = SceneIdsToScene[sceneId]

	if scene == nil then
		_EngineFuncs[346](string.format("[World] Invalid scene id (%s) to hide/display", sceneId))

		return
	end

	local hidden = not visible or nil

	if hidden ~= scene.Hidden then
		scene.Hidden = hidden
		renderListDirty = true
		LayersDirty = true
		result = true
	end

	return result
end

function WORLD_AI_IsSceneDisplayed(sceneId)
	local scene = SceneIdsToScene[sceneId]

	if scene == nil then
		error("Invalid scene to display")
	end

	return not scene.Hidden
end

function WORLD_AI_SetNextMotionDebugMode()
	if MapLoadedCalled then
		if DebuggerMotion == true then
			DebuggerMotion = false

			MotionDebugger_Display(false)
			MotionDebugger_RestoreGame()
		else
			DebuggerMotion = true

			MotionDebugger_HideGame()
		end
	end
end

function WORLD_AI_SceneIsValid(sceneId)
	local scene = SceneIdsToScene[sceneId]

	return scene ~= nil and not scene.Destroying
end

function WORLD_AI_LuaIsValid(luaMediaIndex)
	local sceneId = LuaToSceneId[luaMediaIndex]

	return sceneId ~= nil and WORLD_AI_SceneIsValid(sceneId)
end

function WORLD_AI_Lua2Scene(luaMediaIndex)
	local sceneId = LuaToSceneId[luaMediaIndex]

	if not sceneId then
		return nil
	end

	local scene = SceneIdsToScene[sceneId]

	if scene == nil or scene.Destroying then
		return nil
	end

	return scene
end

function WORLD_AI_MotionIsValid(motionIndex)
	local luaMediaIndex = _CScript.S053800167471736753394882023498570(motionIndex)

	return luaMediaIndex ~= nil and WORLD_AI_LuaIsValid(luaMediaIndex)
end

function WORLD_AI_ChangeSceneMedia(sceneId, FBXIndex)
	local scene = SceneIdsToScene[sceneId]

	if scene.MediaIndexList == nil or scene.MediaIndexList[FBXIndex] == nil then
		_EngineFuncs[351](string.format("Invalid fbx index (%s) for the scene \"%s\"", FBXIndex, scene.NetName))

		return nil
	end

	scene.MediaIndex = scene.MediaIndexList[FBXIndex]

	_EngineFuncs[286](scene.MediaIndex, scene.Matrix)

	renderListDirty = true

	return scene.MediaIndex
end

function WORLD_AI_GetFBXIndexList(sceneId)
	local scene = SceneIdsToScene[sceneId]
	local output = {}

	if scene.MediaIndexList ~= nil then
		for index, _ in pairs(scene.MediaIndexList) do
			output[index] = true
		end
	end

	return output
end

function WORLD_AI_DestroyScene(scene, recursive, isWorldDestroy)
	if scene.Destroyed then
		return
	end

	scene.Destroyed = true

	if scene.PreloadedTemplates ~= nil then
		for _, preloadData in ipairs(scene.PreloadedTemplates) do
			DeletePreloadTemplate(preloadData)
		end
	end

	recursive = recursive == nil or recursive

	if recursive then
		for _, link in ipairs(scene.Links or {}) do
			local name = link.Name or link.SrcPlug
			local childNetName = scene.NetName .. ":" .. name
			local child = NetNameToScene[childNetName]

			if child ~= nil then
				WORLD_AI_DestroyScene(child, true, isWorldDestroy)
			end
		end
	end

	local needRemoveIO = false

	if not isWorldDestroy then
		local ioCount = #WorldInputOutputs

		for index = ioCount, 1, -1 do
			local io = WorldInputOutputs[index]
			local srcNetName = GetObjectNetName(string.match(io.Src.Object, "([^:]*):?"), io.Parent)
			local dstNetName = GetObjectNetName(string.match(io.Dest.Object, "([^:]*):?"), io.Parent)

			if io.Parent == scene.NetName or srcNetName == scene.NetName or dstNetName == scene.NetName then
				table.remove(WorldInputOutputs, index)

				needRemoveIO = true
			end
		end
	end

	for _, onDelete in ipairs(scene.OnDelete or {}) do
		onDelete()
	end

	RemoveSceneFromInactives(scene)

	for _, object in ipairs(scene.Objects) do
		if object.LUA then
			if scene.Loaded and ObjectInputOutputs[object.NetName] ~= nil then
				for _, io in ipairs(ObjectInputOutputs[object.NetName].Inputs) do
					local srcNetName = GetObjectNetName(io.Src.Object, io.Parent)
					local srcLua = NetNameToLua[srcNetName]

					if srcLua ~= nil then
						_EngineFuncs[359](srcLua, "RemoveLink", io.Src.Slot, object.LUAMediaIndex, io.Dest.Slot)
					end

					if ObjectInputOutputs[srcNetName] then
						RemoveIOInTable(ObjectInputOutputs[srcNetName].Outputs, io)
					end
				end

				for _, io in ipairs(ObjectInputOutputs[object.NetName].Outputs) do
					local destNetName = GetObjectNetName(io.Dest.Object, io.Parent)
					local destLua = NetNameToLua[destNetName]

					if destLua ~= nil then
						_EngineFuncs[359](destLua, "InputUnlinked", io.Dest.Slot, object.LUAMediaIndex)
					end

					if ObjectInputOutputs[destNetName] then
						RemoveIOInTable(ObjectInputOutputs[destNetName].Inputs, io)
					end
				end

				if needRemoveIO then
					ObjectInputOutputs[object.NetName] = nil
				end
			end

			if object.LUAMediaIndex == ManStatic then
				_EngineFuncs[359](ManStatic, "DeleteObject", scene.SceneId)
			else
				table.insert(MediaToDestroy, object.LUAMediaIndex)

				LuaToSceneId[object.LUAMediaIndex] = nil
			end

			ContainingModuleMemory[object.LUAMediaIndex] = nil
			NetNameToLua[object.NetName] = nil

			if object.Nickname then
				NicknameToLua[object.Nickname] = nil
			end

			if object.LUA == "AI_MODULE" then
				ModuleLua[object.Nickname] = nil
			end
		elseif object.MotionStaticID ~= nil then
			_CScript.S0519022455702650213672750234985703984(object.MotionStaticID)
		end
	end

	for _, plug in ipairs(scene.Plugs or {}) do
		if plug.NetName ~= nil then
			NetNameToPlug[plug.NetName] = nil
		end
	end

	if scene.MediaIndexList ~= nil then
		for _, sceneMediaIndex in pairs(scene.MediaIndexList) do
			SceneMediaIndexToScene[sceneMediaIndex] = nil

			table.insert(MediaToDestroy, sceneMediaIndex)
		end
	elseif scene.MediaIndex ~= nil then
		SceneMediaIndexToScene[scene.MediaIndex] = nil

		table.insert(MediaToDestroy, scene.MediaIndex)
	end

	if scene.EditorMediaIndex ~= nil and scene.EditorMediaIndex ~= scene.MediaIndex then
		SceneMediaIndexToScene[scene.EditorMediaIndex] = nil

		table.insert(MediaToDestroy, scene.EditorMediaIndex)
	end

	NetNameToScene[scene.NetName] = nil

	for i, worldScene in ipairs(world) do
		if worldScene == scene then
			table.remove(world, i)

			break
		end
	end

	if InstanciatedSceneList[scene.NetName] ~= nil then
		local templateId, instanceId = table.unpack(InstanciatedSceneList[scene.NetName])
		InstanciatedSceneList[scene.NetName] = nil

		if _CScript.S06640856874094908125333102349857039842(NetObject) then
			_EngineFuncs[156](-1, NetObject, "DestroyTemplateReplica", templateId, instanceId)
		else
			_EngineFuncs[155](NetObject, nil, "OnPeerDestroyTemplate", templateId, instanceId)
		end
	end

	OnSceneDestroy[scene.SceneId] = nil
	SceneIdsToScene[scene.SceneId] = nil
	NetNameToSceneId[scene.NetName] = nil
	renderListDirty = true
	LayersDirty = true
end

function WORLD_AI_DestroyPendingMedia()
	local mediaIndexList = MediaToDestroy
	MediaToDestroy = {}

	for _, mediaIndex in ipairs(mediaIndexList) do
		_EngineFuncs[296](mediaIndex)
	end
end

function WORLD_AI_GetSceneChildren(SceneId)
	local children = {}
	local scene = SceneIdsToScene[SceneId]

	if scene ~= nil then
		for _, plug in ipairs(scene.Plugs or {}) do
			local childSceneId = NetNameToSceneId[plug.NetName]

			if childSceneId ~= nil then
				table.insert(children, childSceneId)
			end
		end
	end

	return children
end

function WORLD_AI_GetSceneChildrenComponents(SceneId, LuaType)
	local children = WORLD_AI_GetSceneChildren(SceneId)
	local mediaIndexes = {}

	for _, child in ipairs(children) do
		local scene = SceneIdsToScene[child]

		if scene.Loaded then
			for _, obj in ipairs(scene.Objects) do
				if obj.LUA ~= nil and (LuaType == nil or obj.LUA == LuaType) then
					table.insert(mediaIndexes, obj.LUAMediaIndex)
				end
			end
		end
	end

	return mediaIndexes
end

function End()
	_EngineFuncs[349]("End World")

	for _, scene in ipairs(world) do
		for _, object in ipairs(scene.Objects) do
			if object.LUA == nil and object.MotionStaticID ~= nil then
				_CScript.S0519022455702650213672750234985703984(object.MotionStaticID)
			end
		end
	end
end

function GetMainCamera()
	return MainCamera
end

function WORLD_AI_RegisterModule(Nickname, LuaMediaIndex)
	ModuleLua[Nickname] = LuaMediaIndex
end

function WORLD_AI_WhereIs(objectLua)
	local thisSceneMediaIndex = LUA_GetSceneMediaIndex(objectLua)
	local thisObject = _EngineFuncs[357](objectLua, "this", "Object")
	local position = _EngineFuncs[285](thisSceneMediaIndex, thisObject).T
	local lastModule = ContainingModuleMemory[objectLua]

	if lastModule and _EngineFuncs[357](lastModule, "IsInArea", position) then
		return lastModule
	end

	for moduleNickname, module in pairs(ModuleLua) do
		local isInArea = _EngineFuncs[357](module, "IsInArea", position)

		if isInArea then
			ContainingModuleMemory[objectLua] = module

			return module
		elseif isInArea == nil then
			return nil
		end
	end

	return 0
end

function WORLD_AI_SetTransform(sceneId, mat)
	local scene = SceneIdsToScene[sceneId]

	if scene ~= nil then
		_EngineFuncs[286](scene.EditorMediaIndex, mat)

		scene.Matrix = mat
	end
end

local function getFriendlyName(worldName)
	local friendlyName = string.match(worldName, "([^/]*)$")
	friendlyName = string.gsub(friendlyName, "TDM_", "")
	friendlyName = string.gsub(friendlyName, "_", " ")
	friendlyName = string.gsub(friendlyName, "[0-9]+", " %1 ")
	friendlyName = string.gsub(friendlyName, "([^- ])([A-Z])", "%1 %2")

	return friendlyName
end

local function LoadWorld(worldName)
	World_LogOut("Load ##C933%s", worldName)

	MapLoadedCalled = false
	LoadWorldRequest = nil
	local worldPath = string.format("./DATA/WORLDS/%s.wld", worldName)
	local loadedWorld = _EngineFuncs[388](worldPath)

	if loadedWorld == nil then
		_EngineFuncs[351](string.format("Can't load world \"%s\"", worldName))

		return
	end

	WorldFilePath = worldPath
	WorldFriendlyName = loadedWorld.FriendlyName
	WorldNameLocId = loadedWorld.NameLocId
	local friendlyName = nil
	friendlyName = loadedWorld.NameLocId and LOC(loadedWorld.NameLocId) or loadedWorld.FriendlyName or getFriendlyName(worldName)

	_EngineFuncs[353](Select, 15, friendlyName)
	_EngineFuncs[353](Select, 16, loadedWorld.FriendlyName or getFriendlyName(worldName))
	_EngineFuncs[353](-1, 38, WorldNameLocId)

	if World_OnLanguageChangedRegistered == nil then
		_EngineFuncs[377](264, "WORLD_OnLanguageChanged")

		World_OnLanguageChangedRegistered = true
	end

	ExcludedLayers = {}

	ParseLayers(loadedWorld.Layers)
	WORLD_AI_ExcludeLayer("Dev")

	local managerParameters = loadedWorld.ManagersParameters or {}
	ManagersParams = managerParameters

	for _, manager in ipairs(ManagerList) do
		local parameters = managerParameters[manager.Name] or {}

		_EngineFuncs[359](manager.MediaIndex, "OnLoadWorld", parameters, worldName, NetMemento.SessionId)
	end

	if loadedWorld.Links == nil then
		InstanciateLinks(loadedWorld)
	else
		InstanciateLinks(loadedWorld.Links)
	end

	if loadedWorld.InputOutput ~= nil then
		AddInputOutputList(loadedWorld.InputOutput)
	end
end

function WORLD_OnLanguageChanged()
	CacheLoc = {}

	if WorldNameLocId then
		_EngineFuncs[353](Select, 15, LOC(WorldNameLocId))
	end
end

local function DeleteAllObjects(OnDeletionCompleted)
	while world[1] ~= nil do
		CallOnDestroy(world[1].SceneId, false)
		WORLD_AI_DestroyScene(world[1], false, true)
	end

	SceneToDelete = {}

	AtFrameEnd(function ()
		WORLD_AI_DestroyPendingMedia()
		AtFrameEnd(OnDeletionCompleted)
	end)
end

local function DeleteCurrentWorld(OnDeletionCompleted)
	World_LogOut("Delete current world")
	_EngineFuncs[381](178)
	_EngineFuncs[385](263)
	DeleteAllObjects(function ()
		ObjectInputOutputs = {}
		WorldInputOutputs = {}
		TemplatesToInstanciate = {}
		UnloadedLinks = {}

		for _, manager in ipairs(ManagerList) do
			_EngineFuncs[359](manager.MediaIndex, "OnDeleteWorld")
		end

		_CScript.S0479085694890685467010180234985703()
		OnDeletionCompleted()
	end)
end

local function RegisterBuildProcess()
	local savedFunction = WORLD_AI_Update

	function WORLD_AI_Update(...)
		if not MapLoadedCalled or not _CScript.S0421012323750561136601410234985703984251463() then
			RestartCooldown = 1000
		end

		RestartCooldown = RestartCooldown - _CScript.S0920048163272665575829650234985703984()

		if RestartCooldown < 0 then
			_CScript.S0019156222538513234960560234985()
		end

		savedFunction(...)
	end
end

local function GetWorldToLoad()
	local worldToLoad = _EngineFuncs[359](MenuWorld, "GetLastLoaded")

	if not _CScript.S00140696459446418894789502349857() then
		local mapListFile = _EngineFuncs[443]("worldList")

		if mapListFile ~= nil then
			local mapList = dofile(mapListFile)

			if mapList[1] ~= nil then
				local mapIndex = _CScript.S001012517448802216162554023498570398425()
				local numMaps = #mapList

				if IsBuildMode and mapIndex >= #mapList then
					_EngineFuncs[334]()
				else
					mapIndex = mapIndex % numMaps + 1

					if mapList[mapIndex] ~= nil then
						worldToLoad = mapList[mapIndex]
					end
				end

				if IsBuildMode then
					RegisterBuildProcess()
				end
			end
		end
	end

	return worldToLoad
end

local function SetSessionInformations(mapName, sessionId)
	NetMemento.MapName = mapName
	NetMemento.SessionId = sessionId
	LastMemento = DeepCopy(NetMemento)
end

local function GetNewSessionId()
	return _CScript.S06550322730289548292053402349857039()
end

local function FadeToBlackThenExec(callback)
	AtFrameEnd(function ()
		_EngineFuncs[359](GraphicLists, "SetGlobalFadeColor", Vector4(0, 0, 0, 1))
		AtFrameEnd(callback)
	end)
end

local function ReloadWorld()
	_EngineFuncs[349]("****** Reload World ******")

	LoadWorldRequest = nil

	DeleteCurrentWorld(function ()
		if _CScript.S06640856874094908125333102349857039842(NetObject) then
			SetSessionInformations(NetMemento.MapName, GetNewSessionId())
		end

		AtFrameEnd(function ()
			LoadWorld(NetMemento.MapName)
		end)
	end)
end

function WORLD_AI_ReloadWorld()
	FadeToBlackThenExec(ReloadWorld)
end

function WORLD_AI_ChangeWorld(newWorld)
	World_LogOut("Ask to load world \"%s\"", newWorld)

	if not _CScript.S00140696459446418894789502349857() and IsBuildMode then
		return
	end

	if not _CScript.S06640856874094908125333102349857039842(NetObject) then
		_EngineFuncs[346]("Only the host can change the current map")

		LoadWorldRequest = newWorld

		return
	end

	LoadWorldRequest = nil

	if WorldToLoad ~= nil then
		_EngineFuncs[346](string.format("Change world was called during a world transition. OldWorld: %s, NewWorld: %s", WorldToLoad, newWorld))

		WorldToLoad = newWorld
	else
		WorldToLoad = newWorld

		_EngineFuncs[359](MenuWorld, "SetCurrentWorld", newWorld)

		for _, manager in ipairs(ManagerList) do
			_EngineFuncs[359](manager.MediaIndex, "OnBeforeChangeWorld")
		end

		FadeToBlackThenExec(function ()
			DeleteCurrentWorld(function ()
				SetSessionInformations(WorldToLoad, GetNewSessionId())

				WorldToLoad = nil

				AtFrameEnd(function ()
					LoadWorld(NetMemento.MapName)
				end)
			end)
		end)
	end
end

local function OnMementoReceive()
	if NbManagerToLoad == 0 and NetMemento.MapName ~= LastMemento.MapName or NetMemento.SessionId ~= LastMemento.SessionId then
		_EngineFuncs[359](MenuWorld, "SetCurrentWorld", NetMemento.MapName)

		for _, manager in ipairs(ManagerList) do
			_EngineFuncs[359](manager.MediaIndex, "OnBeforeChangeWorld")
		end

		WORLD_AI_ReloadWorld()
	end

	LastMemento = DeepCopy(NetMemento)
end

local function OnMasterChange(objectNetId, oldMaster, newMaster)
	if newMaster == _CScript.S06470345929670131697729902349857039842() and LoadWorldRequest ~= nil then
		WORLD_AI_ChangeWorld(LoadWorldRequest)
	end
end

local lastPadButtonX = false
local loadingLogTimer = nil

function WORLD_AI_Update(IsEditor)
	if renderListDirty then
		renderListDirty = false

		BuildRenderList()
	end

	WORLD_AI_HierarchyUpdate()

	if IsEditor then
		PushEditorBag()
	else
		_CScript.S0033056205402434052592580234985(fbxToRenderInter, fbxToRender)
		_CScript.S0037115301515475976860730234(fbxToRenderInter)
		_CScript.S0839064668145479675379560234985703984251463(fbxToRenderInter)
		_CScript.S0033056205402434052592580234985(FBX_LIST_BAG, fbxToRenderInter)

		if DummyMulti then
			_EngineFuncs[387](189, fbxToRenderInter)
			_FFILocalFuncs[90](fbxToRenderInter, 4278190080.0)
			_EngineFuncs[381](189)
		else
			_FFILocalFuncs[90](fbxToRenderInter)
		end
	end

	_FFILocalFuncs[90](decalsToRender)
	_CScript.S0033056205402434052592580234985(DECALS_BAG, decalsToRender)

	if next(InactiveScenes) ~= nil and NbSceneToLoad == 0 and AreManagersReady() then
		loadingLogTimer = nil

		ActivateAllScenes()
	end
end

local function InitializeManager(info)
	NbManagerToLoad = NbManagerToLoad - 1

	if NbManagerToLoad == 0 then
		_CScript.S0742072526330903499128140234985()

		for _, manager in ipairs(ManagerList) do
			_EngineFuncs[359](manager.MediaIndex, "InitAI")

			LuaManagerSet[manager.MediaIndex] = true
		end

		if _CScript.S06640856874094908125333102349857039842(NetObject) then
			SetSessionInformations(GetWorldToLoad(), GetNewSessionId())
			LoadWorld(NetMemento.MapName)
		elseif NetMemento.MapName ~= nil then
			LoadWorld(NetMemento.MapName)
		end

		_EngineFuncs[377](180, "WORLD_AI_Update", 2147483649.0)
	end
end

HierarchiesList = {}

function WORLD_AI_HierarchyCreate(fbxChild, objectChild, fbxFather, objectFather, matrix)
	local key = "" .. fbxChild .. ":" .. objectChild
	HierarchiesList[key] = {
		FbxChild = fbxChild,
		ObjectChild = objectChild,
		FbxFather = fbxFather,
		ObjectFather = objectFather,
		MatrixTrans = matrix
	}
end

function WORLD_AI_HierarchyDelete(fbxChild, objectChild)
	local key = "" .. fbxChild .. ":" .. objectChild
	HierarchiesList[key] = nil
end

function WORLD_AI_HierarchyUpdate()
	for key, hierarchy in pairs(HierarchiesList) do
		if _CScript.S0427097092706268675145110234985703984251(hierarchy.FbxChild) and _CScript.S0427097092706268675145110234985703984251(hierarchy.FbxFather) then
			_CScript.S08550122798525662615856702349857039842514(hierarchy.FbxChild, hierarchy.ObjectChild, _EngineFuncs[285](hierarchy.FbxFather, hierarchy.ObjectFather) * hierarchy.MatrixTrans)
			_EngineFuncs[286](hierarchy.FbxChild)
			_CScript.S08431272407465994956286902349857039842(hierarchy.FbxChild)
		else
			HierarchiesList[key] = nil
		end
	end
end

local function LoadManager(managerName)
	NbManagerToLoad = NbManagerToLoad or 0
	NbManagerToLoad = NbManagerToLoad + 1
	local mediaIndex = _CScript.S04260337395015127791801002349857(managerName)
	local name = string.match(managerName, ".*\\([^\\]*)%.LUA")

	table.insert(ManagerList, {
		Name = name,
		MediaIndex = mediaIndex
	})

	local owner = {
		NBResourceToLoad = 0,
		mediaIndex = mediaIndex
	}

	RegisterResourceLoadCallback(owner, mediaIndex, InitializeManager, {
		World = WorldMediaIndex
	})

	return mediaIndex
end

local function LoadAllManagers()
	world = {}
	DeferredLinks = {}

	LoadManager(".\\LUA\\AI\\MAN_TRC.LUA")
	LoadManager(".\\LUA\\AI\\MAN_SAVE.LUA")
	LoadManager(".\\LUA\\AI\\MAN_LOCALIZATION.LUA")

	MenuWorld = LoadManager(".\\LUA\\AI\\MAN_MENUWORLD.LUA")

	LoadManager(".\\LUA\\AI\\MAN_DATABASES.LUA")
	LoadManager(".\\LUA\\AI\\MAN_LOADINGSCREEN.LUA")
	LoadManager(".\\LUA\\AI\\MAN_NET.LUA")
	LoadManager(".\\LUA\\AI\\MAN_ANTIPUKE.LUA")
	LoadManager(".\\LUA\\AI\\MAN_RAY.LUA")
	LoadManager(".\\LUA\\AI\\MAN_POINTERRAY.LUA")
	LoadManager(".\\LUA\\AI\\MAN_SPEEDPOOL.LUA")
	LoadManager(".\\LUA\\AI\\MAN_ECHO.LUA")
	LoadManager(".\\LUA\\AI\\MAN_TEXTSCREEN.LUA")
	LoadManager(".\\LUA\\AI\\MAN_HUD.LUA")
	LoadManager(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
	LoadManager(".\\LUA\\AI\\MAN_PLAYER_SLOT.LUA")
	LoadManager(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
	LoadManager(".\\LUA\\AI\\MAN_GAME.LUA")
	LoadManager(".\\LUA\\AI\\MAN_VOIP.LUA")
	LoadManager(".\\LUA\\AI\\MAN_FADE.LUA")
	LoadManager(".\\LUA\\AI\\MAN_SOUND.LUA")
	LoadManager(".\\LUA\\AI\\MAN_DAMAGELOCATOR.LUA")
	LoadManager(".\\LUA\\AI\\MAN_IMPACT.LUA")
	LoadManager(".\\LUA\\AI\\MAN_INTEL.LUA")
	LoadManager(".\\LUA\\AI\\MAN_LEAK.LUA")
	LoadManager(".\\LUA\\AI\\MAN_DEADBODY.LUA")
	LoadManager(".\\LUA\\BOT\\MAN_BOT.LUA")
	LoadManager(".\\LUA\\AI\\MAN_HOVER_UI.LUA")
	LoadManager(".\\LUA\\AI\\MAN_SPECTATOR.LUA")
	LoadManager(".\\LUA\\AI\\MAN_SPAWN.LUA")
	LoadManager(".\\LUA\\AI\\MAN_DECALPOOL.LUA")
	LoadManager(".\\LUA\\AI\\MAN_EXPLOSIONS.LUA")
	LoadManager(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")
	LoadManager(".\\LUA\\AI\\MAN_FX.LUA")
	LoadManager(".\\LUA\\AI\\MAN_ARCS.LUA")
	LoadManager(".\\LUA\\AI\\MAN_DETECTION.LUA")
	LoadManager(".\\LUA\\AI\\MAN_FLUID.LUA")
	LoadManager(".\\LUA\\AI\\MAN_VAR.LUA")
	LoadManager(".\\LUA\\AI\\MAN_RANK.LUA")
	LoadManager(".\\LUA\\AI\\MAN_CARD.LUA")
	LoadManager(".\\LUA\\AI\\MAN_MEDAL.LUA")
	LoadManager(".\\LUA\\AI\\MAN_NORTH.LUA")
	LoadManager(".\\LUA\\AI\\MAN_KICK.LUA")
	LoadManager(".\\LUA\\AI\\MAN_STAT.LUA")
	LoadManager(".\\LUA\\AI\\MAN_TROPHY.LUA")
	LoadManager(".\\LUA\\AI\\MAN_LIGHT_POOL.LUA")
	LoadManager(".\\LUA\\AI\\MAN_UBI_EVENTS.LUA")
	LoadManager(".\\LUA\\AI\\MAN_PROGRESSION.LUA")
	LoadManager(".\\LUA\\AI\\MAN_TRAIL.LUA")
	LoadManager(".\\LUA\\AI\\MAN_BULLSHIT.LUA")

	ManStatic = LoadManager(".\\LUA\\AI\\MAN_STATIC.LUA")
	ManEnvironment = LoadManager(".\\LUA\\AI\\MAN_GFX_ENVIRONMENT.LUA")
end

local function InitializeWorld()
	NetObject = _FFILocalFuncs[32]("World")
	NetMemento = _EngineFuncs[161](NetObject)

	_EngineFuncs[157](NetObject, OnMementoReceive)
	_EngineFuncs[159](NetObject, OnMasterChange)
	LoadAllManagers()
end

InitializeWorld()
