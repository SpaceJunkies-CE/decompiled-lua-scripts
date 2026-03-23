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
local Tools = IncludeLib("TOOLS")
local Render = IncludeLib("RENDER")
local Command = IncludeLib("COMMAND")
local World = IncludeLib("WORLD")
local Menu = IncludeLib("MENU")
local SelectionTool = IncludeLib("SELECTION")
local Camera = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
local hands = {
	{
		Color = Vector4(0.15, 0.45, 0.8, 1),
		HighColor = Vector4(0.3, 0.9, 0.8, 1)
	},
	{
		Color = Vector4(0.45, 0.1, 0.75, 1),
		HighColor = Vector4(0.9, 0.2, 0.75, 1)
	}
}

for i = 1, 2 do
	hands[i].Index = i
	hands[i].Connected = false
	hands[i].OtherHand = hands[3 - i]
	hands[i].ToolStr = "Mover"
	hands[i].RenderSettings = {
		Show = true
	}
end

Utils.SetState(hands[1], Tools.Mover.Idle, hands[1])
Utils.SetState(hands[2], Tools.Mover.Idle, hands[2])

local userMouse = {
	Color = Vector4(0.95, 0.6, 0.2, 1)
}
local worldScale = 1

function GetHands()
	return hands
end

function GetWorldScale()
	return worldScale
end

function UpdateEditor()
	local cameraProxy = _EngineFuncs[352](Camera, 0)

	if cameraProxy.IsPaused then
		RestoreDestroyedScenes()
	end

	local cameraTransform = cameraProxy.CameraMat
	local deltaTime = _CScript.S0920048163272665575829650234985703984() * 0.001
	worldScale = cameraTransform.I:Norm()
	World.Scale = worldScale
	World.HelperScale = worldScale

	if not _CScript.S09811270394213574386121902349857039() then
		World.HelperScaleNoHmd = World.HelperScaleNoHmd or 10
		World.HelperScale = World.HelperScale * World.HelperScaleNoHmd
	end

	Input.Update(hands, deltaTime)

	for i = 1, 2 do
		hands[i].DisplayHandles = nil
	end

	local cameraMat = cameraProxy.HeadtoCameraMat * cameraTransform

	World.UpdateLayers()

	if Render.HasAnyFlags(256) then
		World.UpdateIO(cameraMat, deltaTime)
	end

	local secondaryHandIndex = Menu.IsLeftHanded and 2 or 1
	local watchedLuaNetNames = World.UpdateProperties(cameraMat)

	World.UpdateWatchProperties(hands[secondaryHandIndex].Transform, secondaryHandIndex, watchedLuaNetNames)
	World.UpdateGizmos()

	local selection = World.GetSelection()

	for _, scene in ipairs(selection) do
		Render.OutlineScene(scene, Vector4(0.9, 0.9, 0.1, Menu.OutlineAlpha))
	end

	local renderProbelight = bit.band(World.GetLayerFlags(4), 1) ~= 0

	_EngineFuncs[353](-1, 18, renderProbelight)
	World.ClearHighlight()

	local capturedHand = SelectionTool.UpdateSelection()

	if cameraProxy.IsPaused then
		for _, hand in pairs(hands) do
			if hand.Connected then
				local handCaptured = capturedHand == hand

				if hand.IsIdle then
					handCaptured = Menu.UpdateWidgets(hand, deltaTime) or handCaptured
				end

				if not handCaptured then
					Utils.UpdateState(hand, deltaTime)
				end
			end
		end
	end

	World.DisplayGizmos(cameraMat)
	Menu.RenderWidgets(deltaTime)

	if hands[1].IsIdle and hands[2].IsIdle and capturedHand == nil then
		if Input.HasStickJustMoved(hands[secondaryHandIndex], Vector2(-1, 0)) then
			Command.Undo()
		elseif Input.HasStickJustMoved(hands[secondaryHandIndex], Vector2(1, 0)) then
			Command.Redo()
		end
	end

	if _CScript.S034708515391092310624239023498570398425146(90) and _CScript.S03480507761163385607547702349857039842(17) then
		Command.Undo()
	elseif _CScript.S034708515391092310624239023498570398425146(89) and _CScript.S03480507761163385607547702349857039842(17) then
		Command.Redo()
	end

	if Input.IsButtonJustPressed(hands[secondaryHandIndex], 1) and hands[secondaryHandIndex].IsIdle then
		WORLD_AI_SetNextMotionDebugMode()
	end

	local lockedList = World.GetLockedScenes()

	for _, scene in ipairs(lockedList) do
		Render.OutlineScene(scene, Vector4(0.1, 0.1, 0.1, 0))
	end

	Render.Update(hands)

	for i = 1, 2 do
		if hands[i].CurrentNode and hands[i].CurrentNode.ControllerRender then
			hands[i].CurrentNode.ControllerRender(hands[i], hands[3 - i])
		end
	end

	if Render.IsReady() then
		Render.DrawLine(Vector4(), Vector4(100000, 0, 0), 2, Vector4(1, 0, 0, 1), Vector4(1, 0, 0, 1))
		Render.DrawLine(Vector4(), Vector4(0, 100000, 0), 2, Vector4(0, 1, 0, 1), Vector4(0, 1, 0, 1))
		Render.DrawLine(Vector4(), Vector4(0, 0, 100000), 2, Vector4(0, 0, 1, 1), Vector4(0, 0, 1, 1))
	end

	if EditorParamsDirty then
		EditorParamsDirty = nil

		SaveEditorParams()
	end
end

function FreezeEditor()
	Render.SwapRenderQueue()
end

function RenderEditor()
	Render.Execute()
end

_EngineFuncs[332]("TPL", function (filename)
	local template = string.match(string.gsub(filename, "\\", "/"), "DATA/TEMPLATES/(.*)%.tpl")
	local spawnPoint = _FFILocalFuncs[239]()

	if _EngineFuncs[449]() == nil then
		local cameraProxy = _EngineFuncs[352](Camera, 0)
		local cameraMat = cameraProxy.HeadtoCameraMat * cameraProxy.CameraMat
		spawnPoint = cameraMat.T + (spawnPoint - cameraMat.T) * 0.01
	end

	CreateTemplateInstance(template, _FFILocalFuncs[151](spawnPoint))
end)

local function GetToolStr(hand)
	return
end

function SetEditorParamsDirty()
	EditorParamsDirty = true
end

function SaveEditorParams()
	local saveParams = {
		layers = {},
		layers = World.GetLayerFlagsList(),
		Options = {}
	}
	saveParams.Options.SnapZAxis = Menu.SnapZAxis
	saveParams.Options.SnapXYAxes = Menu.SnapXYAxes
	saveParams.Options.SnapGrid = Menu.SnapGrid
	saveParams.Options.SnapGridStep = Menu.SnapGridStep
	saveParams.Options.DefaultSnapPlug = Menu.DefaultSnapPlug
	saveParams.Options.DefaultSnapVertex = Menu.DefaultSnapVertex
	saveParams.Options.OutlineAlpha = Menu.OutlineAlpha
	saveParams.Options.IsLeftHanded = Menu.IsLeftHanded
	saveParams.Options.SnapRotationStep = Menu.SnapRotationStep
	saveParams.Options.SnapScaleStep = Menu.SnapScaleStep
	saveParams.Options.ScaleStepGlobal = Menu.ScaleStepGlobal
	saveParams.Hands = {}

	for i = 1, 2 do
		saveParams.Hands[i] = {
			Tool = hands[i].ToolStr
		}
	end

	saveParams.WidgetSettings = {}

	for name, widget in pairs(Menu.Widgets) do
		if widget.Settings ~= nil then
			saveParams.WidgetSettings[name] = widget.Settings
		end
	end

	saveParams.WorldPath = WorldFilePath

	DumpToFile("./LUA/Editor.sav", saveParams, false)
end

function LoadEditorParams()
	local saveParams = _EngineFuncs[305]("./LUA/Editor.sav")

	if saveParams then
		for layer, flags in pairs(saveParams.layers or {}) do
			World.SetLayerFlags(layer, flags)
		end

		for key, value in pairs(saveParams.Options or {}) do
			Menu[key] = value
		end

		if saveParams.Hands ~= nil then
			for i = 1, 2 do
				local toolStr = saveParams.Hands[i].Tool

				Menu.SetTool(hands[i], toolStr)
			end
		end

		for widget, settings in pairs(saveParams.WidgetSettings or {}) do
			Menu.Widgets[widget].Settings = DeepCopy(settings)
		end
	end

	Menu.SnapGridStep = Menu.SnapGridStep or Vector4(100, 100, 100)
	Menu.SnapRotationStep = Menu.SnapRotationStep or 5
	Menu.SnapScaleStep = Menu.SnapScaleStep or 10
	Menu.ScaleStepGlobal = Menu.ScaleStepGlobal or false
	Menu.SnapGrid = Menu.SnapGrid or false
end

LoadEditorParams()
