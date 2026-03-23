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
local World = IncludeLib("WORLD")
local undoStack = {}
local redoStack = {}

local function PushUndo(command)
	redoStack = {}

	table.insert(undoStack, command)
end

local function Undo()
	if undoStack[1] ~= nil then
		local undoCommand = table.remove(undoStack)
		local redoCommand = undoCommand()

		table.insert(redoStack, redoCommand)
	end
end

local function Redo()
	if redoStack[1] ~= nil then
		local redoCommand = table.remove(redoStack)
		local undoCommand = redoCommand()

		table.insert(undoStack, undoCommand)
	end
end

local function Execute(command, ...)
	command(...)
end

local function MakeMultiCommands(commandList)
	return function ()
		local revertCommands = Utils.Map(commandList, function (command)
			return command()
		end)

		return MakeMultiCommands(revertCommands)
	end
end

local MakeRemoveValueFromArray = nil

local function MakeAddValueToArray(array, value, pos)
	return function ()
		if pos == nil then
			table.insert(array, value)
		else
			table.insert(array, pos, value)
		end

		return MakeRemoveValueFromArray(array, pos)
	end
end

function MakeRemoveValueFromArray(array, pos)
	return function ()
		local value = table.remove(array, pos)

		return MakeAddValueToArray(array, value, pos)
	end
end

local function MakeRestoreTransform(sceneList)
	local savedData = Utils.Map(sceneList, function (scene)
		return {
			NetName = scene.NetName,
			Transform = scene.Matrix:Clone()
		}
	end)

	return function (noReload)
		local sceneList = Utils.Map(savedData, function (item)
			local scene = World.GetSceneByNetName(item.NetName)

			Utils.Assert(scene ~= nil, "Invalid NetName \"%s\"", item.NetName)

			return scene
		end)
		local command = MakeRestoreTransform(sceneList)

		for index, scene in ipairs(sceneList) do
			Scene.Move(scene, savedData[index].Transform)

			if not noReload then
				Scene.Reload(scene)
			end
		end

		return command
	end
end

local MakeDeleteObject = nil

local function MakeCreateObject(sceneList)
	local serializedData = Utils.Map(sceneList, Scene.Serialize)

	return function ()
		local sceneList = Utils.Map(serializedData, Scene.Create)

		return MakeDeleteObject(sceneList)
	end
end

function MakeDeleteObject(sceneList)
	local serializedData = Utils.Map(sceneList, Scene.Serialize)

	return function ()
		local sceneList = Utils.Map(serializedData, function (serializedScene)
			local scene = World.GetSceneByNetName(GetObjectNetName(serializedScene.Data.Name, serializedScene.Parent))

			Utils.Assert(scene ~= nil, "Invalid NetName \":%s\"", serializedScene.Data.Name)

			return scene
		end)
		local command = MakeCreateObject(sceneList)

		for _, scene in ipairs(sceneList) do
			Scene.Delete(scene)
		end

		return command
	end
end

local MakeDeleteLink = nil

local function MakeCreateLink(outputSlot, inputSlot)
	return function ()
		World.AddLink(outputSlot, inputSlot)

		return MakeDeleteLink(outputSlot, inputSlot)
	end
end

function MakeDeleteLink(outputSlot, inputSlot)
	return function ()
		World.RemoveLink(outputSlot, inputSlot)

		return MakeCreateLink(outputSlot, inputSlot)
	end
end

local function MakeRestoreGizmo(gizmo)
	local position = gizmo.GetLocalMat

	return function ()
		_EngineFuncs[349]("UNDO ", gizmo.Name)

		local command = MakeRestoreGizmo(gizmo)

		gizmo.SetLocalMat(position)

		return command
	end
end

local function MakeRestoreSelection()
	local selection = World.SerializeSelection()

	return function ()
		local command = MakeRestoreSelection()

		World.DeserializeSelection(selection)

		return command
	end
end

local function RecenterWorld()
	local sceneList = world
	local snappedSceneList = {}
	local playerAreaAABB = {}
	local playAreaBounds = {
		BvMin = Vector4(math.huge, math.huge, math.huge, math.huge),
		BvMax = -Vector4(math.huge, math.huge, math.huge, math.huge)
	}
	local worldCenter = Vector4()
	local worldCount = 0
	local bestAABB = {
		Center = Vector4(),
		Extends = Vector4()
	}

	for _, scene in ipairs(sceneList) do
		local layer = Scene.GetLayer(scene)

		if layer and layer ~= 8 then
			table.insert(snappedSceneList, scene)

			local addToBarycenterCompute = false

			for _, object in ipairs(scene.Objects) do
				if object.LUA == "AI_GAME_AREA" then
					addToBarycenterCompute = true
				end
			end

			if addToBarycenterCompute then
				table.insert(playerAreaAABB, Scene.GetAABB(scene))

				local aabb = Scene.GetAABB(scene)
				worldCenter = worldCenter + scene.Matrix.T
				worldCount = worldCount + 1
			end
		end
	end

	if worldCount > 0 then
		local matrixCount = 0
		local ponderationAcc = 0
		local rotationList = {}

		for _, scene in ipairs(snappedSceneList) do
			if scene.EditorMediaIndex then
				local sceneAABB = Scene.GetAABB(scene)

				for _, aabb in ipairs(playerAreaAABB) do
					if Utils.IntersectPointAABB(sceneAABB.Center, aabb) then
						local alignedMatrix = scene.Matrix:Clone()
						alignedMatrix = Utils.SnapMatrixToAxis(alignedMatrix, Vector4(1, 0, 0, 0), 0.7071, alignedMatrix.T)
						alignedMatrix = Utils.SnapMatrixToAxis(alignedMatrix, Vector4(0, 1, 0, 0), 0.7071, alignedMatrix.T)
						alignedMatrix = Utils.SnapMatrixToAxis(alignedMatrix, Vector4(0, 0, 1, 0), 0.7071, alignedMatrix.T)
						local globalToRef = _FFILocalFuncs[159](scene.Matrix)
						local transform = alignedMatrix * globalToRef
						transform.K = Vector4(0, 0, 1, 0)
						local flatRotation = _FFILocalFuncs[148](transform)
						flatRotation.T = Vector4(0, 0, 0, 1)
						local quatTransform = _FFILocalFuncs[136](flatRotation)
						local size = sceneAABB.Extends:Norm()
						matrixCount = matrixCount + 1

						table.insert(rotationList, {
							Quat = quatTransform,
							Size = size
						})

						ponderationAcc = ponderationAcc + size
					end
				end
			end
		end

		local neutralRotation = _FFILocalFuncs[136](Matrix())
		local rotationAccumul = neutralRotation:Clone()

		for _, info in ipairs(rotationList) do
			rotationAccumul = _FFILocalFuncs[132](rotationAccumul, _FFILocalFuncs[138](neutralRotation, info.Quat, info.Size / ponderationAcc))
		end

		local matrixAccumul = _FFILocalFuncs[152](rotationAccumul)
		matrixAccumul.K = Vector4(0, 0, 1, 0)
		local flatRotation = _FFILocalFuncs[148](matrixAccumul)
		flatRotation.T = Vector4(0, 0, 0, 1)
		worldCenter = worldCenter * 1 / worldCount
		local undoCommand = MakeRestoreTransform(snappedSceneList)

		for _, scene in ipairs(snappedSceneList) do
			local newTransform = scene.Matrix * flatRotation
			newTransform.T = newTransform.T - worldCenter
			newTransform.T.w = 1

			Scene.Move(scene, newTransform)
		end

		_EngineFuncs[349](ManagersParams)

		local gfxEnvMan = ManagersParams.MAN_GFX_ENVIRONMENT

		if gfxEnvMan ~= nil then
			if gfxEnvMan.SunPosition ~= nil then
				local oldSunPos = _FFILocalFuncs[146](Vector4(), gfxEnvMan.SunPosition)
				local newSunPos = oldSunPos * flatRotation
				gfxEnvMan.SunPosition = _FFILocalFuncs[127](newSunPos)
			end

			if gfxEnvMan.CubeMapPosition ~= nil then
				local oldCubemapPos = _FFILocalFuncs[146](Vector4(), gfxEnvMan.CubeMapPosition)
				local newCubemapPos = oldCubemapPos * flatRotation
				gfxEnvMan.CubeMapPosition = _FFILocalFuncs[127](newCubemapPos)
			end
		end

		PushUndo(undoCommand)
	else
		_EngineFuncs[349]("No Game Area Found")
	end
end

return {
	PushUndo = PushUndo,
	Undo = Undo,
	Redo = Redo,
	Execute = Execute,
	RecenterWorld = RecenterWorld,
	MakeMultiCommands = MakeMultiCommands,
	MakeAddValueToArray = MakeAddValueToArray,
	MakeRemoveValueFromArray = MakeRemoveValueFromArray,
	MakeRestoreTransform = MakeRestoreTransform,
	MakeCreateObject = MakeCreateObject,
	MakeDeleteObject = MakeDeleteObject,
	MakeCreateLink = MakeCreateLink,
	MakeDeleteLink = MakeDeleteLink,
	MakeRestoreGizmo = MakeRestoreGizmo,
	MakeRestoreSelection = MakeRestoreSelection
}
