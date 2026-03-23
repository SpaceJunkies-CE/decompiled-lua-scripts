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
local Menu = IncludeLib("MENU")
local Input = IncludeLib("INPUT")
local Scene = IncludeLib("SCENE")
local World = IncludeLib("WORLD")
local Render = IncludeLib("RENDER")
local Command = IncludeLib("COMMAND")
local SelectionTool = IncludeLib("SELECTION")

dofile(".\\LUA\\EDITOR\\EDITOR_SNAP.LUA")

local jackInModel = {
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\JackInPlug.FBX[1]UNIC"),
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\JackInPlug.FBX[2]UNIC")
}
local jackOutModel = {
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\JackOutPlug.FBX[1]UNIC"),
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\JackOutPlug.FBX[2]UNIC")
}
local winchModel = {
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Winch.FBX[1]UNIC"),
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Winch.FBX[2]UNIC")
}
local hookModel = {
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Hook.FBX[1]UNIC"),
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Hook.FBX[2]UNIC")
}
local tweezersModel = {
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Tweezers.FBX[1]UNIC"),
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Tweezers.FBX[2]UNIC")
}
local selectButton = {
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Buttons\\Select.FBX[1]UNIC"),
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Buttons\\Select.FBX[2]UNIC")
}
local menuButton = {
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Buttons\\Menu.FBX[1]UNIC"),
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Buttons\\Menu.FBX[2]UNIC")
}
local trashButton = {
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Buttons\\Trash.FBX[1]UNIC"),
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Buttons\\Trash.FBX[2]UNIC")
}
local duplicateButton = {
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Buttons\\Duplicate.FBX[1]UNIC"),
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Buttons\\Duplicate.FBX[2]UNIC")
}
local exitButton = {
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Buttons\\Exit.FBX[1]UNIC"),
	_CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Buttons\\Exit.FBX[2]UNIC")
}
local HelperTipImages = {
	Back = _CScript.S04260337395015127791801002349857("./DATA/EngineData/EditorObject/WhiteCircle.png"),
	Move = _CScript.S04260337395015127791801002349857("./DATA/EngineData/EditorObject/HelperMove.png"),
	Scale = _CScript.S04260337395015127791801002349857("./DATA/EngineData/EditorObject/HelperScale.png"),
	Rotate = _CScript.S04260337395015127791801002349857("./DATA/EngineData/EditorObject/HelperRotate.png")
}

local function TransformSceneList(sceneList, transform)
	for _, scene in ipairs(sceneList) do
		Scene.Move(scene, scene.Matrix * transform)
		Scene.Reload(scene)
	end
end

local Tools = {}
local MultiSelection = {
	Enter = function (state, hand, nextState)
		state.nextState = nextState
		state.addMode = not Input.IsButtonPressed(hand, 8)
		state.undoCommand = Command.MakeRestoreSelection()
		state.selectionHasChanged = false
	end,
	Update = function (state, hand, deltaTime)
		if Input.IsButtonJustPressed(hand, 8) then
			state.addMode = not state.addMode
		end

		if not Input.IsButtonPressed(hand, 1) then
			Utils.ChangeState(hand, state.nextState, not state.addMode)

			return
		end

		if Input.IsButtonJustPressed(hand, 2) then
			state.selectionHasChanged = true

			World.ClearSelection()

			local allScene = World.GetAllScenes()

			World.AddToSelection(allScene)

			return
		end

		local selectionSphere = Utils.Sphere(hand.Transform.T, 3 * World.Scale)

		Render.DrawSphere(selectionSphere, state.addMode and Vector4(0.3, 0.3, 0, 0.5) or Vector4(0, 0, 0.3, 0.5))

		local sceneList = World.GetScenesInSphere(selectionSphere)

		if #sceneList > 0 then
			state.selectionHasChanged = true

			if state.addMode then
				World.AddToSelection(sceneList)
			else
				World.RemoveFromSelection(sceneList)
			end
		end
	end,
	Exit = function (state, hand)
		if state.selectionHasChanged then
			Command.PushUndo(state.undoCommand)
		end
	end
}
local Mover = {}

local function UpdateGizmoScale(hand, selection)
	return false

	local aabb = World.GetAABBFromList(selection)
	local center = _FFILocalFuncs[151](aabb.Center)
	local sqrDistance = (hand.Transform.T - aabb.Center):SqrNorm()
	local distThreshold = 3 * World.Scale
	local uniformSelected = sqrDistance < distThreshold * distThreshold
	local anySelected = uniformSelected
	local stateChanged = false
	local axes = {
		Vector4(1, 0, 0, 0),
		Vector4(0, 1, 0, 0),
		Vector4(0, 0, 1, 0)
	}

	for i = 1, 3 do
		local baseAxis = axes[i]
		local axis = baseAxis * 8 * World.Scale
		local selected = not anySelected and _CScript.S00480573113814701929954102349857039842514632(hand.Transform.T, center.T, center.T + axis) < distThreshold
		local color = Vector4(baseAxis.x, baseAxis.y, baseAxis.z, 1)
		local width = 0.5

		if selected then
			color = hand.Color
			width = 0.75
			anySelected = true

			if selected and Input.IsButtonJustPressed(hand, 8) then
				Utils.ChangeState(hand, Mover.GrabScale, center.T, baseAxis, baseAxis, selection)

				stateChanged = true
			end
		end

		Render.DrawHandle(center, axis, width * World.Scale, color)
	end

	if uniformSelected then
		Render.DrawCube(center * 1.5 * World.Scale, hand.Color)

		if Input.IsButtonJustPressed(hand, 8) then
			Utils.ChangeState(hand, Mover.GrabScale, center.T, Vector4(0, 0, 1, 0), Vector4(1, 1, 1), selection)

			stateChanged = true
		end
	else
		Render.DrawCube(center * 1 * World.Scale, Vector4(0.875, 0.875, 0.875, 1))
	end

	return stateChanged
end

Mover.Idle = {
	Enter = function (state, hand)
		hand.IsIdle = true
		hand.RenderSettings = {
			Show = true,
			ExtraModels = {
				tool = tweezersModel[hand.Index],
				ButtonA = selectButton[hand.Index],
				ButtonB = trashButton[hand.Index],
				Thumb = menuButton[hand.Index]
			},
			AnchorOffset = Vector4(-5, 4, -1)
		}
	end,
	Update = function (state, hand, deltaTime)
		local nearestGizmo = World.GetNearestGizmo(hand.Transform.T)

		if nearestGizmo ~= nil then
			World.RegisterHighlight(nearestGizmo.SceneNetName, hand.Color)
			Render.DrawSphere(Utils.Sphere(nearestGizmo.Transform.T, nearestGizmo.Size * 1.3 * World.Scale), hand.Color * 0.5)

			if nearestGizmo.Label ~= nil then
				if nearestGizmo.Lua ~= nil then
					local textMat = _FFILocalFuncs[145](nearestGizmo.Transform.T - Input.Camera.Transform.T, Vector4(0, 0, 1), nearestGizmo.Transform.T) * World.Scale * 0.1

					Render.DrawText(textMat, nearestGizmo.Label, Vector4(1, 1, 1, 1), 2)
				else
					local textMat = nearestGizmo.Transform:Clone()
					textMat.T = textMat.T - textMat.J * 10 + textMat.I * 10

					Render.DrawText(textMat, nearestGizmo.Label, Vector4(1, 1, 1, 1), 2)
				end
			end

			if Input.IsButtonJustPressed(hand, 8) then
				if nearestGizmo.Click ~= nil then
					nearestGizmo.Click()
				end

				if nearestGizmo.SetLocalMat ~= nil then
					Utils.ChangeState(hand, Mover.GrabGizmo, nearestGizmo)

					return
				end
			end
		else
			local selection = World.GetSelection()

			if selection[1] ~= nil and UpdateGizmoScale(hand, selection) then
				return true
			end

			local otherHandGrab = nil
			local excludedScenes = {}

			if hand.OtherHand.CurrentNode == Mover.Grab then
				if hand.OtherHand.State.Grabbed[2] ~= nil then
					excludedScenes = Utils.SetFromSequence(hand.OtherHand.State.Grabbed)
				else
					otherHandGrab = hand.OtherHand.State.Grabbed[1]
				end
			end

			local nearestScene = World.GetNearestScene(hand.Transform.T, excludedScenes, Menu.SafeSelection and Input.Camera.Transform.T)

			if nearestScene ~= state.LastOveredScene then
				if not Input.IsButtonPressed(hand, 16) then
					Input.Rumble(hand, 3, 50)
				end

				state.LastOveredScene = nearestScene
			end

			if nearestScene ~= nil then
				local overedSceneList = {
					nearestScene
				}

				if nearestScene ~= nil and nearestScene ~= otherHandGrab and World.IsSelected(nearestScene) then
					overedSceneList = selection
				end

				World.RegisterHighlight(nearestScene.NetName, hand.Color)
				Render.OutlineScene(nearestScene, Vector4(hand.Color.x, hand.Color.y, hand.Color.z, Menu.OutlineAlpha))

				if Input.IsButtonJustPressed(hand, 8) then
					if nearestScene == otherHandGrab then
						Utils.ChangeState(hand, Mover.ScaleTwoHands, nearestScene)

						return
					else
						Utils.ChangeState(hand, Mover.Grab, overedSceneList, locksTransform)

						return
					end
				end

				if Input.IsButtonJustPressed(hand, 1) then
					Command.PushUndo(Command.MakeRestoreSelection())

					if World.IsSelected(nearestScene) then
						World.RemoveFromSelection({
							nearestScene
						})
					else
						World.AddToSelection({
							nearestScene
						})
					end

					state.SelectTime = _CScript.S09231836102136961342571202349857039()
				end
			elseif Input.IsButtonJustPressed(hand, 1) then
				state.SelectTime = -_CScript.S09231836102136961342571202349857039()
			end
		end

		local mainHandIndex = Menu.IsLeftHanded and 1 or 2

		if hand.Index == mainHandIndex then
			if Input.HasStickJustMoved(hand, Vector2(0, 1)) then
				SelectionTool.SetMoveMode(2)
			elseif Input.HasStickJustMoved(hand, Vector2(1, 0)) then
				SelectionTool.SetMoveMode(1)
			elseif Input.HasStickJustMoved(hand, Vector2(0, -1)) then
				SelectionTool.SetMoveMode(3)
			elseif Input.HasStickJustMoved(hand, Vector2(-1, 0)) then
				SelectionTool.SetMoveMode(0)
			end
		end

		if state.SelectTime then
			if Input.IsButtonPressed(hand, 1) then
				local current = _CScript.S09231836102136961342571202349857039()

				if current - math.abs(state.SelectTime) > 400 then
					Utils.ChangeState(hand, MultiSelection, Mover.Idle)

					return
				end
			else
				if state.SelectTime < 0 then
					Command.PushUndo(Command.MakeRestoreSelection())
					World.ClearSelection()
				end

				state.SelectTime = nil
			end
		end

		if Input.IsButtonJustPressed(hand, 4) then
			hand.RenderSettings.ExtraModels.Thumb = exitButton[hand.Index]

			Menu.OpenMain(hand, Mover.Idle)

			return
		end
	end,
	ControllerRender = function (hand, otherHand)
		if not hand.RenderSettings.Show then
			return
		end

		if not World.SelectionIsEmpty() then
			local mainHandIndex = Menu.IsLeftHanded and 1 or 2
			local mainHand = hand.Index == mainHandIndex and hand or otherHand

			if not mainHand.RenderSettings.Show then
				return
			end

			local matrix = hand.Index == mainHandIndex and hand.Transform or otherHand.Transform

			if matrix == nil then
				return
			end

			local iconScale = 0.5
			local oOiconScale = 1 / iconScale
			matrix = matrix * iconScale * World.Scale

			_FFILocalFuncs[153](matrix, "K", 5 * math.pi / 4)

			local center = matrix * Vector4(5.4, -1.7, 1.25, iconScale) * oOiconScale
			local centerBack = matrix * Vector4(5.4, -1.6, 1.25, iconScale) * oOiconScale

			_FFILocalFuncs[153](matrix, "J", -math.pi / 16)

			local moveMode = SelectionTool.GetMoveMode()
			local axisMul = 1.2 * oOiconScale
			local iconColor = Vector4(0.5, 1, 0.5, 1)

			local function drawicon(_mode, _icon, offsetAxis)
				local colorMul = moveMode == _mode and 0.9 or 0.5
				matrix.T = centerBack + offsetAxis * axisMul

				Render.DrawUITexture(matrix * 1.5, HelperTipImages.Back, iconColor * colorMul)

				matrix.T = center + offsetAxis * axisMul

				Render.DrawUITexture(matrix, _icon, iconColor)
			end

			drawicon(1, HelperTipImages.Move, matrix.K)
			drawicon(3, HelperTipImages.Scale, matrix.I)
			drawicon(2, HelperTipImages.Rotate, -matrix.I)
		end
	end,
	Exit = function (state, hand)
		hand.IsIdle = false
	end
}
Mover.Grab = {
	Enter = function (state, hand, scenesToGrab, locksTransform)
		state.Grabbed = scenesToGrab
		state.SceneToHand = {}
		state.SceneStartMatrix = {}
		state.HandStart = hand.Transform
		state.HandLocalStart = hand.LocalTransform
		state.LocksTransform = locksTransform
		local globalToHand = _FFILocalFuncs[159](hand.Transform)

		for i, scene in ipairs(scenesToGrab) do
			Scene.ResetObjects(scene, hand.Transform.T)

			state.SceneStartMatrix[i] = scene.Matrix
			state.SceneToHand[i] = scene.Matrix * globalToHand
		end

		_, state.MainIndex = Utils.GetGreatest(scenesToGrab, function (scene)
			return Scene.GetLayer(scene) == 1 and Scene.GetVolume(scene) or 0
		end)

		if state.MainIndex == nil then
			_, state.MainIndex = Utils.GetGreatest(scenesToGrab, Scene.GetVolume)
		end

		state.UndoCommand = Command.MakeRestoreTransform(state.Grabbed)
		hand.RenderSettings.Show = false
	end,
	Update = function (state, hand, deltaTime)
		if not Input.IsButtonPressed(hand, 8) then
			Utils.ChangeState(hand, Mover.Idle)

			return
		end

		if Input.IsButtonJustPressed(hand, 2) then
			Command.Execute(state.UndoCommand, true)

			state.UndoCommand = Command.MakeCreateObject(state.Grabbed)

			Utils.ForEach(state.Grabbed, Scene.Delete)

			state.Grabbed = {}

			Utils.ChangeState(hand, Mover.Idle)

			return
		end

		if Input.IsButtonJustPressed(hand, 4) then
			local duplicatedScenes = World.DuplicateScenes(state.Grabbed)
			local command = Command.MakeDeleteObject(duplicatedScenes)

			Command.PushUndo(command)
		end

		local baseTransform = hand.Transform

		if Menu.SnapXYAxes then
			local snappedMatrix = state.SceneToHand[state.MainIndex] * hand.Transform
			snappedMatrix = Utils.SnapMatrixToAxis(snappedMatrix, Vector4(1, 0, 0, 0), 0.96875, hand.Transform.T)
			snappedMatrix = Utils.SnapMatrixToAxis(snappedMatrix, Vector4(0, 1, 0, 0), 0.96875, hand.Transform.T)
			baseTransform = _FFILocalFuncs[159](state.SceneToHand[state.MainIndex]) * snappedMatrix
		end

		if Menu.SnapZAxis then
			local snappedMatrix = Utils.SnapMatrixToAxis(state.SceneToHand[state.MainIndex] * baseTransform, Vector4(0, 0, 1, 0), 0.96875, hand.Transform.T)
			baseTransform = _FFILocalFuncs[159](state.SceneToHand[state.MainIndex]) * snappedMatrix
		end

		for i, scene in ipairs(state.Grabbed) do
			local newTransform = state.SceneToHand[i] * baseTransform

			Scene.Move(scene, newTransform)
		end

		local plugList = Utils.Merge(state.Grabbed, Scene.GetPlugs)
		local grabbedSet = Utils.SetFromSequence(state.Grabbed)

		if plugList[1] ~= nil then
			if Input.IsButtonPressed(hand, 1) ~= Menu.DefaultSnapPlug then
				local plugSnapPair, nearPlugs = World.FindPlugsSnap(plugList, grabbedSet)

				if plugSnapPair ~= nil then
					local snapTransform = Scene.GetPlugTransform(plugSnapPair.Src, plugSnapPair.Dst)

					for i, scene in ipairs(state.Grabbed) do
						Scene.Move(scene, scene.Matrix * snapTransform)
					end

					Render.DrawPlug(plugSnapPair.Src.Matrix, World.Scale)
					Render.DrawPlug(plugSnapPair.Dst.Matrix, World.Scale)
				else
					for _, plug in ipairs(plugList) do
						Render.DrawPlug(plug.Matrix, World.Scale)
					end

					for _, plug in ipairs(nearPlugs) do
						Render.DrawPlug(plug.Matrix, World.Scale)
					end
				end
			end
		elseif state.Grabbed[2] == nil and Input.IsButtonPressed(hand, 1) ~= Menu.DefaultSnapVertex then
			local scene = state.Grabbed[1]
			local newMatrix = SnapMatrixToObjects(hand.Transform.T, state.Grabbed[1], grabbedSet)

			if newMatrix ~= nil then
				Scene.Move(scene, newMatrix)
			end
		end
	end,
	Exit = function (state, hand)
		Command.PushUndo(state.UndoCommand)

		hand.RenderSettings.Show = true

		Utils.ForEach(state.Grabbed, Scene.Reload)
	end
}
Mover.ScaleTwoHands = {
	Enter = function (state, hand, scene)
		local otherHand = hand.OtherHand
		state.Scene = scene
		state.Distance = (hand.Transform.T - otherHand.Transform.T):Norm() / World.Scale
		state.OrigTransform = otherHand.State.SceneToHand[1]
		state.AxisModeTimer = 0
	end,
	Update = function (state, hand, deltaTime)
		local otherHand = hand.OtherHand

		if otherHand.CurrentNode ~= Mover.Grab or otherHand.State.Grabbed[1] ~= state.Scene then
			Utils.ChangeState(hand, Mover.Idle)

			return
		end

		if not Input.IsButtonPressed(hand, 8) then
			Utils.ChangeState(hand, Mover.Idle)

			return
		end

		local handDir = hand.Transform.T - otherHand.Transform.T
		local newDistance = handDir:Norm() / World.Scale
		local scale = newDistance / state.Distance

		handDir:Normalize()

		state.AxisModeTimer = state.AxisModeTimer - deltaTime

		if Input.IsButtonPressed(hand, 1) then
			state.AxisModeTimer = 0.25
		end

		if state.AxisModeTimer > 0 then
			local scene = state.Scene
			local axes = {
				scene.Matrix.I,
				scene.Matrix.J,
				scene.Matrix.K
			}
			local indexes = {
				1,
				2,
				3
			}
			local axis = Utils.GetGreatest(indexes, function (i)
				return math.abs(handDir * axes[i]:Normalize(true))
			end)
			local scaleVec = {
				1,
				1,
				1,
				[axis] = scale
			}
			local handPosition = _FFILocalFuncs[159](state.OrigTransform).T
			local translation = _FFILocalFuncs[151](handPosition)
			local translationInv = _FFILocalFuncs[151](-handPosition)
			local scaleMatrix = _FFILocalFuncs[147](Vector4(table.unpack(scaleVec)))
			otherHand.State.SceneToHand[1] = translationInv * scaleMatrix * translation * state.OrigTransform

			return
		end

		otherHand.State.SceneToHand[1] = state.OrigTransform * _FFILocalFuncs[147](Vector4(scale, scale, scale))
	end
}
Mover.WaitSpawn = {
	Enter = function (state, hand, sceneList)
		state.SceneList = sceneList
	end,
	Update = function (state, hand, deltaTime)
		if not Input.IsButtonPressed(hand, 8) then
			Utils.ChangeState(hand, Mover.Idle)

			return
		end

		if Utils.All(state.SceneList, Scene.IsLoaded) then
			Utils.ChangeState(hand, Mover.Grab, state.SceneList)

			return
		end
	end
}
Mover.GrabGizmo = {
	Enter = function (state, hand, gizmoToGrab)
		state.Grabbed = {
			NetName = gizmoToGrab.NetName,
			Name = gizmoToGrab.Name
		}
		state.GizmoToHand = gizmoToGrab.Transform * _FFILocalFuncs[159](hand.Transform)
		state.UndoCommand = Command.MakeRestoreGizmo(gizmoToGrab)
		hand.RenderSettings.Show = false
	end,
	Update = function (state, hand, deltaTime)
		local grabbedGizmo = World.FindGizmo(state.Grabbed.NetName, state.Grabbed.Name)

		if grabbedGizmo == nil then
			Utils.ChangeState(hand, Mover.Idle)

			return
		end

		World.RegisterHighlight(grabbedGizmo.SceneNetName, hand.Color)

		local objectTransform = grabbedGizmo.SceneMat
		local oldLocalMatrix = grabbedGizmo.GetLocalMat
		local globalMatrix = oldLocalMatrix * objectTransform

		Render.DrawSphere(Utils.Sphere(grabbedGizmo.Transform.T, grabbedGizmo.Size * 1.3 * World.Scale), hand.Color * 0.5)

		if grabbedGizmo.Lua ~= nil then
			local textMat = _FFILocalFuncs[145](grabbedGizmo.Transform.T - Input.Camera.Transform.T, Vector4(0, 0, 1), grabbedGizmo.Transform.T) * World.Scale * 0.1

			Render.DrawText(textMat, grabbedGizmo.Label, Vector4(1, 1, 1, 1), 2)
		else
			local textMat = grabbedGizmo.Transform:Clone()
			textMat.T = textMat.T - textMat.J * 10 + textMat.I * 10

			Render.DrawText(textMat, grabbedGizmo.Label, Vector4(1, 1, 1, 1), 2)
		end

		local newPosition = state.GizmoToHand * hand.Transform * _FFILocalFuncs[159](grabbedGizmo.SceneMat)

		grabbedGizmo.SetLocalMat(newPosition)

		if not Input.IsButtonPressed(hand, 8) then
			Utils.ChangeState(hand, Mover.Idle)

			return
		end
	end,
	Exit = function (state, hand)
		local grabbedGizmo = World.FindGizmo(state.Grabbed.NetName, state.Grabbed.Name)

		if grabbedGizmo ~= nil then
			Command.PushUndo(state.UndoCommand)
		end

		hand.RenderSettings.Show = true
	end
}
Mover.GrabScale = {
	Enter = function (state, hand, origin, handAxis, scaleAxis, sceneList)
		state.SceneList = sceneList
		state.Origin = _FFILocalFuncs[151](origin)
		state.SceneTransforms = {}
		state.HandAxis = handAxis
		state.ScaleAxis = scaleAxis
		state.ScaleAxisInverse = Vector4(1, 1, 1) - scaleAxis
		local baseTransform = _FFILocalFuncs[151](-origin)

		for i, scene in ipairs(sceneList) do
			Scene.ResetObjects(scene, origin)

			state.SceneTransforms[i] = scene.Matrix * baseTransform
		end

		state.UndoCommand = Command.MakeRestoreTransform(state.SceneList)
		hand.RenderSettings.Show = false
	end,
	Update = function (state, hand, deltaTime)
		if not Input.IsButtonPressed(hand, 8) then
			Utils.ChangeState(hand, Mover.Idle)

			return
		end

		local distance = (hand.Transform.T - state.Origin.T) * state.HandAxis / World.Scale
		local scale = 2^(distance * 0.1)
		local baseTransform = _FFILocalFuncs[147](state.ScaleAxis * scale + state.ScaleAxisInverse) * state.Origin

		for i, scene in ipairs(state.SceneList) do
			local newTransform = state.SceneTransforms[i] * baseTransform

			Scene.Move(scene, newTransform)
		end
	end,
	Exit = function (state, hand)
		Command.PushUndo(state.UndoCommand)

		hand.RenderSettings.Show = true

		Utils.ForEach(state.SceneList, Scene.Reload)
	end
}
local Linker = {}
Linker.Idle = {
	Enter = function (state, hand)
		hand.IsIdle = true
		hand.RenderSettings = {
			Show = true,
			ExtraModels = {
				tool = jackInModel[hand.Index]
			},
			AnchorOffset = Vector4(-3.5, 3.5, -1)
		}
	end,
	Update = function (state, hand, deltaTime)
		Render.SetFlags(256)

		if Input.IsButtonJustPressed(hand, 4) then
			Menu.OpenMain(hand, Linker.Idle)

			return
		end

		if Input.IsButtonPressed(hand, 2) then
			local nearestLink = World.GetNearestLink(hand.Transform.T)

			if nearestLink ~= nil then
				Render.DrawLine(nearestLink.Src.Transform.T, nearestLink.Dest.Transform.T, 0.25 * World.Scale, Vector4(1, 1, 0, 1), Vector4(1, 1, 0, 1), 256)

				if Input.IsButtonJustPressed(hand, 8) then
					local command = Command.MakeCreateLink(nearestLink.Src, nearestLink.Dest)

					Command.PushUndo(command)
					World.RemoveLink(nearestLink.Src, nearestLink.Dest)

					return
				end
			end
		else
			local nearestOutput = World.GetNearestSlot(hand.Transform.T, "Outputs")

			if nearestOutput ~= nil then
				Render.DrawCone(nearestOutput.Transform.T, nearestOutput.Transform.I * 2 * World.Scale, World.Scale, Vector4(1, 1, 0, 1), 256)

				if Input.IsButtonJustPressed(hand, 8) then
					Utils.ChangeState(hand, Linker.DragLink, nearestOutput)

					return
				end
			end
		end
	end,
	Exit = function (state, hand)
		hand.IsIdle = false

		Render.UnsetFlags(256)
	end
}
Linker.DragLink = {
	Enter = function (state, hand, output)
		state.Output = output
		hand.RenderSettings = {
			Show = true,
			ExtraModels = {
				tool = jackOutModel[hand.Index]
			}
		}
	end,
	Update = function (state, hand, deltaTime)
		Render.SetFlags(256, 512)

		local excludedSlots = Utils.SetFromSequence(Utils.Map(state.Output.Links, function (ioObject)
			return ioObject.Id
		end))
		state.Input = World.GetNearestSlot(hand.Transform.T, "Inputs", excludedSlots)

		if state.Input ~= nil then
			Render.DrawLine(state.Output.Transform.T, state.Input.Transform.T, 0.25 * World.Scale, Vector4(0.9, 0.1, 0.1, 1), Vector4(0.1, 0.1, 0.9, 1))
			Render.DrawCone(state.Input.Transform.T, state.Input.Transform.I * 2 * World.Scale, World.Scale, hand.Color, 256)
		else
			Render.DrawLine(state.Output.Transform.T, hand.Transform.T, 0.25 * World.Scale, Vector4(0.9, 0.1, 0.1, 1), Vector4(0.1, 0.1, 0.9, 1))
		end

		if not Input.IsButtonPressed(hand, 8) then
			Utils.ChangeState(hand, Linker.Idle)

			return
		end
	end,
	Exit = function (state, hand)
		if state.Input ~= nil then
			World.AddLink(state.Output, state.Input)

			local command = Command.MakeDeleteLink(state.Output, state.Input)

			Command.PushUndo(command)
		end

		Render.UnsetFlags(256, 512)
	end
}
local Welder = {}
Welder.Idle = {
	Enter = function (state, hand, addMode, anchorList)
		state.addMode = addMode == nil or addMode
		state.EnterTime = _CScript.S09231836102136961342571202349857039()
		state.anchorList = anchorList or {}
		hand.RenderSettings = {
			Show = true,
			ExtraModels = {
				tool = hookModel[hand.Index]
			}
		}
		hand.IsIdle = true
	end,
	Update = function (state, hand, deltaTime)
		if Input.IsButtonJustPressed(hand, 4) then
			Menu.OpenMain(hand, Welder.Idle)

			return
		end

		local nearestScene = World.GetNearestScene(hand.Transform.T, excludedScenes)

		if nearestScene ~= nil then
			Render.OutlineScene(nearestScene, Vector4(hand.Color.x, hand.Color.y, hand.Color.z, Menu.OutlineAlpha))

			if Input.IsButtonJustPressed(hand, 1) then
				Command.PushUndo(Command.MakeRestoreSelection())

				if World.IsSelected(nearestScene) then
					World.RemoveFromSelection({
						nearestScene
					})

					state.SelectTime = -_CScript.S09231836102136961342571202349857039()
				else
					World.AddToSelection({
						nearestScene
					})

					state.SelectTime = _CScript.S09231836102136961342571202349857039()
				end
			end
		end

		if state.SelectTime and Input.IsButtonPressed(hand, 1) then
			local current = _CScript.S09231836102136961342571202349857039()

			if current - math.abs(state.SelectTime) > 200 then
				Utils.ChangeState(hand, MultiSelection, state.SelectTime > 0, Welder.Idle)

				return
			end
		else
			state.SelectTime = nil
		end

		for _, anchor in ipairs(state.anchorList) do
			Render.DrawSphere(Utils.Sphere(anchor, World.Scale * 0.5), hand.Color)
		end

		local selection = World.ExtendsSceneList(World.GetSelection())
		local nearestVertex = World.GetNearestVertexFromList(hand.Transform.T, selection)

		if nearestVertex ~= nil then
			Render.DrawSphere(Utils.Sphere(nearestVertex, World.Scale * 1), hand.Color)

			if Input.IsButtonJustPressed(hand, 8) then
				Utils.ChangeState(hand, Welder.Grab, state.anchorList, nearestVertex)
			end
		end
	end,
	Exit = function (state, hand)
		hand.IsIdle = false
	end
}
Welder.Grab = {
	Enter = function (state, hand, anchorList, vertexSrc)
		state.anchorList = anchorList
		state.vertexSrc = vertexSrc
		hand.RenderSettings = {
			Show = true,
			ExtraModels = {
				tool = winchModel[hand.Index]
			}
		}
	end,
	Update = function (state, hand, deltaTime)
		local nearestVertex = World.GetNearestVertex(hand.Transform.T)

		if nearestVertex ~= nil then
			Render.DrawLine(state.vertexSrc, nearestVertex, World.Scale * 0.125, hand.Color, hand.Color)
			Render.DrawSphere(Utils.Sphere(nearestVertex, World.Scale * 1), hand.Color)
		else
			Render.DrawLine(state.vertexSrc, hand.Transform.T, World.Scale * 0.125, hand.Color, hand.Color)
		end

		if not Input.IsButtonPressed(hand, 8) then
			if nearestVertex ~= nil then
				local selection = World.GetSelection()
				local transform = Utils.TransformFromTwoPoints(state.vertexSrc, nearestVertex, state.anchorList)
				local commandList = {
					Command.MakeRestoreTransform(selection)
				}

				TransformSceneList(selection, transform)

				if #state.anchorList == 2 then
					local removedAnchor = table.remove(state.anchorList, 1)

					table.insert(commandList, Command.MakeAddValueToArray(state.anchorList, removedAnchor, 1))
				end

				table.insert(state.anchorList, nearestVertex)
				table.insert(commandList, Command.MakeRemoveValueFromArray(state.anchorList))

				local command = Command.MakeMultiCommands(commandList)

				Command.PushUndo(command)
			end

			Utils.ChangeState(hand, Welder.Idle, nil, state.anchorList)

			return
		end
	end
}
Tools.Mover = Mover
Tools.Linker = Linker
Tools.Welder = Welder

Menu.AddTool(Tools.Mover.Idle, "Mover")
Menu.AddTool(Tools.Linker.Idle, "Linker")
Menu.AddTool(Tools.Welder.Idle, "Welder")

Menu.Grab = Tools.Mover.WaitSpawn

return Tools
