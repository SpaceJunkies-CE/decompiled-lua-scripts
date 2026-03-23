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
local Render = IncludeLib("RENDER")
local Scene = IncludeLib("SCENE")
local World = IncludeLib("WORLD")
local Command = IncludeLib("COMMAND")
local UI = IncludeLib("UI")
local lockIcon = _CScript.S04260337395015127791801002349857("./DATA/EngineData/EditorObject/lock.png")
local eyeIcon = _CScript.S04260337395015127791801002349857("./DATA/EngineData/EditorObject/eye.png")
local trashIcon = _CScript.S04260337395015127791801002349857("./DATA/EngineData/EditorObject/trash.png")

local function UpdateScroll(state, hand, deltaTime)
	local numEntries = #state.Page
	local roundedNumEntries = 2 * math.ceil(numEntries / 2)
	local numDisplayedEntries = math.min(roundedNumEntries, 10)
	local handPos = (state.Transform.T - hand.LocalTransform.T) * state.Transform.K / 4

	if handPos < -numDisplayedEntries / 2 then
		local distance = -numDisplayedEntries / 2 - handPos
		state.Scroll = state.Scroll - deltaTime * distance * 10
	end

	if handPos > numDisplayedEntries / 2 - 1 then
		local distance = handPos - (numDisplayedEntries / 2 - 1)
		state.Scroll = state.Scroll + deltaTime * distance * 10
	end

	state.Scroll = math.max(math.min(state.Scroll, numEntries - numDisplayedEntries / 2), numDisplayedEntries / 2)
	local selection = math.floor(handPos + state.Scroll + 1 + 0.5)

	if selection < 1 or numEntries < selection then
		selection = nil
	end

	return selection
end

local function RenderList(state, hand)
	local numEntries = #state.Page
	local numDisplayedEntries = math.min(numEntries, 10)
	local first = math.floor(state.Scroll - numDisplayedEntries / 2 + 1)
	local last = first + numDisplayedEntries - 1

	for index = first, last do
		local entry = state.Page[index]
		local y = (index - 1 - state.Scroll) * 4
		local cellTransform = state.Transform:Clone()
		cellTransform.T = cellTransform.T - cellTransform.K * y
		cellTransform = cellTransform * 0.125
		local color = state.Selection == index and Vector4(1, 0, 0, 1) or entry.Color or Vector4(1, 1, 1, 1)
		local label = type(entry.Label) == "function" and entry.Label(MenuOwnerHand) or entry.Label

		Render.DrawText(cellTransform * Input.Camera.LocalToGlobal, label, color)
	end
end

local function GoToInstance(File, NetName)
	local toFind = string.format("\t\t\tName = \"%s\",", NetName)
	local lineCounter = 0

	for line in io.lines(File) do
		lineCounter = lineCounter + 1

		if line == toFind then
			_FFILocalFuncs[238](File, lineCounter)

			return
		end
	end
end

local function ComputeDiskSliceMesh(mesh, innerRadius, outerRadius, angle, offset, numPoints)
	local outerAngle = angle - 2 * math.asin(offset / outerRadius)
	local innerAngle = angle - 2 * math.asin(offset / innerRadius)
	local outerStartAngle = -outerAngle / 2
	local innerStartAngle = -innerAngle / 2
	local outerDAngle = outerAngle / (numPoints - 1)
	local innerDAngle = innerAngle / (numPoints - 1)
	local pointList = {}

	for i = 0, numPoints - 1 do
		local currentOuterAngle = outerStartAngle + outerDAngle * i
		local currentInnerAngle = innerStartAngle + innerDAngle * i
		pointList[i * 2 + 2] = Vector4(math.sin(currentOuterAngle) * outerRadius, 0, math.cos(currentOuterAngle) * outerRadius, 1)
		pointList[i * 2 + 1] = Vector4(math.sin(currentInnerAngle) * innerRadius, 0, math.cos(currentInnerAngle) * innerRadius, 1)
	end

	_FFILocalFuncs[251](mesh, 0, pointList, 0, 0)
end

local function ComputeScrollBarMesh(mesh, width, height, numPoints)
	local radius = height * 0.5
	local rectWidth = width - height
	local leftCenter = -rectWidth * 0.5
	local rightCenter = rectWidth * 0.5
	local pointList = {}

	for i = 0, numPoints - 1 do
		local angle = math.pi * 0.5 * i / (numPoints - 1)
		local x = leftCenter - math.cos(angle) * radius
		local y = math.sin(angle) * radius
		pointList[i * 2 + 1] = Vector4(x, 0, -y, 1)
		pointList[i * 2 + 2] = Vector4(x, 0, y, 1)
	end

	for i = 0, numPoints - 1 do
		local angle = math.pi * 0.5 * (numPoints - i - 1) / (numPoints - 1)
		local x = rightCenter + math.cos(angle) * radius
		local y = math.sin(angle) * radius
		pointList[(numPoints + i) * 2 + 1] = Vector4(x, 0, -y, 1)
		pointList[(numPoints + i) * 2 + 2] = Vector4(x, 0, y, 1)
	end

	_FFILocalFuncs[251](mesh, 0, pointList, 0, 0)
end

local Menu = {
	Widgets = {}
}

local function InitWidget(this, idleState)
	this.Size = Vector2(56, 43)
	this.ClientSize = Vector2()
	this.UpdateFSM = {
		{},
		{}
	}
	this.IdleState = idleState
	this.NumGrab = 0
	this.LinearSpeed = Vector4()
	this.RotationSpeed = Vector4()
	this.CloseFactor = nil

	Utils.SetState(this.UpdateFSM[1], idleState, this)
	Utils.SetState(this.UpdateFSM[2], idleState, this)

	function this.Update(this, hand, deltaTime)
		return Utils.UpdateState(this.UpdateFSM[hand.Index], this, hand, deltaTime)
	end
end

local function ComputeWidgetMatrix(this, deltaTime)
	if this.NumGrab == 0 then
		this.LinearSpeed = this.LinearSpeed * 0.010000000000000009^deltaTime
		this.RotationSpeed = this.RotationSpeed * 0.010000000000000009^deltaTime
		local rotation = _FFILocalFuncs[125](this.RotationSpeed * deltaTime)
		local translation = this.Transform.T + this.LinearSpeed * deltaTime
		this.Transform = this.Transform * rotation
		this.Transform.T = translation

		if this.CloseFactor ~= nil or this.Transform.T:SqrNorm() > 6400 then
			local scaleSpeed = 2.1544346900318824e-07
			local scale = scaleSpeed^deltaTime
			this.CloseFactor = this.CloseFactor or 1
			this.CloseFactor = this.CloseFactor * scale
			this.Transform = this.Transform * scale

			if this.CloseFactor < 0.01 then
				Menu.CloseWidget(this)

				return nil
			end
		end
	end

	local globalTransform = this.Transform * Input.Camera.LocalToGlobal
	this.ClientSize = this.Size - Vector2(4, 4)
	this.ClientTransform = Utils.TranslateMatrixLocal(globalTransform, Vector4(-0.5 * this.ClientSize.x, 0, -0.5 * this.ClientSize.y))

	return globalTransform
end

local function RenderWidget(this, deltaTime)
	local globalTransform = ComputeWidgetMatrix(this, deltaTime)

	if globalTransform == nil then
		return
	end

	local widgetColor = Vector4(0.5, 0.5, 0.5, 1)
	local selectionColor = Vector4(1, 0.725, 0.215, 1)
	local backgroundTransform = Utils.TranslateMatrixLocal(globalTransform, Vector4(0, 0.08499999999999999, 0))
	backgroundTransform = _FFILocalFuncs[118](backgroundTransform, Vector4(this.ClientSize.x, 0.15, this.ClientSize.y) * 0.5)

	Render.DrawCube(backgroundTransform, widgetColor, 4194304)

	local borderDepth = 0.15
	local borderYOffset = 0.075
	local halfSize = this.ClientSize * 0.5
	local borderColor = this.BorderColor or widgetColor

	local function drawBorder(startCoord, endCoord, radius)
		local startPos = Utils.GetPositionInLocal(globalTransform, startCoord)
		local endPos = Utils.GetPositionInLocal(globalTransform, endCoord)

		Render.DrawLine(startPos, endPos, World.Scale * radius, borderColor, borderColor, 4194304)
	end

	drawBorder(Vector4(-halfSize.x - 0.3, borderYOffset, -halfSize.y - 1), Vector4(halfSize.x + 0.3, borderYOffset, -halfSize.y - 1), 1)
	drawBorder(Vector4(-halfSize.x - 0.15, borderYOffset, -halfSize.y - 2), Vector4(-halfSize.x - 0.15, borderYOffset, halfSize.y + 0.3), 0.15)
	drawBorder(Vector4(halfSize.x + 0.15, borderYOffset, -halfSize.y - 2), Vector4(halfSize.x + 0.15, borderYOffset, halfSize.y + 0.3), 0.15)
	drawBorder(Vector4(-halfSize.x - 0.3, borderYOffset, halfSize.y + 0.15), Vector4(halfSize.x + 0.3, borderYOffset, halfSize.y + 0.15), 0.15)
end

local WidgetGrab = {
	Enter = function (state, fsm, this, hand)
		this.NumGrab = this.NumGrab + 1
		state.LocalToHand = this.Transform * _FFILocalFuncs[159](hand.LocalTransform)
		local handToLocal = _FFILocalFuncs[159](state.LocalToHand)
		state.HandCoordOffset = Vector2(handToLocal.T.x % this.Size.x - this.Size.x * 0.5, handToLocal.T.z % this.Size.y - this.Size.y * 0.5)
		state.GrabParams = {}
	end,
	Update = function (state, fsm, this, hand, deltaTime)
		if not Input.IsButtonPressed(hand, 8) then
			Utils.ChangeState(fsm, this.IdleState, this, hand)

			return true
		end

		if Input.IsButtonJustPressed(hand, 2) then
			Menu.CloseWidget(this)

			return true
		end

		local invDt = 1 / deltaTime

		if this.NumGrab == 1 then
			local newTransform = state.LocalToHand * hand.LocalTransform
			local newRotSpeed = _FFILocalFuncs[130](_FFILocalFuncs[136](_FFILocalFuncs[159](this.Transform) * newTransform)) * invDt
			local newLinearSpeed = (newTransform.T - this.Transform.T) * invDt
			this.RotationSpeed = 0.1 * newRotSpeed + this.RotationSpeed * 0.9
			this.LinearSpeed = 0.1 * newLinearSpeed + this.LinearSpeed * 0.9
			this.Transform = newTransform
		elseif hand.Index ~= 1 then
			local previousMethod = false

			if previousMethod then
				local localToWidget = _FFILocalFuncs[159](this.Transform)
				local leftState = this.UpdateFSM[1].State
				local rightState = state
				local leftHandMatrix = hand.OtherHand.LocalTransform
				local rightHandMatrix = hand.LocalTransform
				local leftHandPos = leftHandMatrix.T * localToWidget
				local rightHandPos = rightHandMatrix.T * localToWidget
				local leftHandCoord = Vector2(leftHandPos.x, leftHandPos.z) - leftState.HandCoordOffset
				local rightHandCoord = Vector2(rightHandPos.x, rightHandPos.z) - rightState.HandCoordOffset
				local offset = rightHandCoord - leftHandCoord
				this.Size = Vector2(math.max(math.abs(offset.x), 20), math.max(math.abs(offset.y), 20))
				local leftCorner = leftHandMatrix.T - Vector4(leftState.HandCoordOffset.x, 0, leftState.HandCoordOffset.y) * this.Transform
				local rightCorner = rightHandMatrix.T - Vector4(rightState.HandCoordOffset.x, 0, rightState.HandCoordOffset.y) * this.Transform
				this.Transform.T = (leftCorner + rightCorner) * 0.5
			else
				local localToWidget = _FFILocalFuncs[159](this.Transform)
				local leftHandPos = hand.OtherHand.LocalTransform.T * localToWidget
				local rightHandPos = hand.LocalTransform.T * localToWidget
				local width = math.abs(leftHandPos.x - rightHandPos.x)
				local height = math.abs(leftHandPos.z - rightHandPos.z)
				local gb = state.GrabParams

				if gb.wRatio then
					this.Size.x = math.max(width * gb.wRatio, 20)
				elseif width > 10 then
					gb.wRatio = this.Size.x / width
				end

				if gb.hRatio then
					this.Size.y = math.max(height * gb.hRatio, 20)
				elseif height > 10 then
					gb.hRatio = this.Size.y / height
				end
			end
		end

		return true
	end,
	Exit = function (state, fsm, this, hand)
		if this.NumGrab == 2 then
			local otherState = this.UpdateFSM[3 - hand.Index].State
			otherState.LocalToHand = this.Transform * _FFILocalFuncs[159](hand.OtherHand.LocalTransform)
		end

		state.GrabParams = nil
		this.NumGrab = this.NumGrab - 1
	end
}

local function UpdateWidget(fsm, this, hand)
	local widgetHandPos = hand.LocalTransform.T * _FFILocalFuncs[159](this.Transform)
	local isNear = math.abs(widgetHandPos.x) < this.Size.x * 0.5 and math.abs(widgetHandPos.z) < this.Size.y * 0.5 and math.abs(widgetHandPos.y) < 5
	local cursorCoord = Vector2(widgetHandPos.x, widgetHandPos.z) + this.ClientSize * 0.5

	if hand.Index == 1 then
		this.BorderColor = nil
	end

	if isNear then
		local isOnBorder = false
		isOnBorder = this.PickWidgetHandle and this:PickWidgetHandle(widgetHandPos) or math.abs(widgetHandPos.x) > this.ClientSize.x * 0.5 or math.abs(widgetHandPos.z) > this.ClientSize.y * 0.5

		if isOnBorder then
			this.BorderColor = hand.Color

			if Input.IsButtonJustPressed(hand, 8) then
				Utils.ChangeState(fsm, WidgetGrab, this, hand)
			end

			return true
		end

		return true, cursorCoord
	end

	return false, cursorCoord
end

Menu.Widgets.Browser = {
	Open = function (this, transform)
		this.Settings = this.Settings or {}
		this.Transform = transform
		this.Items = {}
		this.ScrollMesh = Render.GetNewDynMesh()
		this.ScrollSize = nil
		this.ScrollItem = {
			IsScroll = true
		}

		InitWidget(this, this.HandIdle)
		this:OpenFolder(this.Settings.CurrentFolder, this.Settings.ScrollRatio)
	end,
	Clean = function (this)
		for _, item in ipairs(this.Items) do
			if item.Mesh then
				_EngineFuncs[296](item.Mesh)
			end
		end

		this.Items = {}
	end,
	OpenFolder = function (this, root, ratio)
		this:Clean()

		this.Settings.CurrentFolder = root or ""
		this.Settings.ScrollRatio = ratio or 0
		this.ModelRotation = 0
		local labelMaxSize = 6.5 / (0.05 * Render.FontScale)
		this.RootEntry = nil

		if root ~= "" then
			local parent = string.match(root, "(.*[/\\])[^/\\]") or ""
			this.RootEntry = {
				Label = "../",
				IsFolder = true,
				Path = parent
			}

			table.insert(this.Items, this.RootEntry)
		end

		local subCategories = GetTemplateSubCategories(root)

		table.sort(subCategories)

		for _, subCat in ipairs(subCategories) do
			table.insert(this.Items, {
				IsFolder = true,
				Label = _EngineFuncs[331](Render.Font, Utils.BeautifyText(subCat), labelMaxSize),
				Path = root .. subCat .. "/"
			})
		end

		local templateList = World.GetTemplateList(root)

		table.sort(templateList, function (lhs, rhs)
			return string.upper(lhs) < string.upper(rhs)
		end)

		for _, template in ipairs(templateList) do
			table.insert(this.Items, {
				Label = _EngineFuncs[331](Render.Font, Utils.BeautifyText(template), labelMaxSize),
				Path = root .. string.lower(template)
			})
		end

		SetEditorParamsDirty()
	end,
	UnloadColumns = function (this, startColumn, endColumn, layout)
		local currentFrame = _CScript.S09170199977691478543139802349857039842()

		for column = startColumn, endColumn do
			local numRow = math.min(layout.numItems - column * layout.gridHeight, layout.gridHeight)

			for row = 0, numRow - 1 do
				local itemIndex = row + column * layout.gridHeight + 1
				local item = this.Items[itemIndex]

				if item.Mesh ~= nil and item.LastDisplayedFrame < currentFrame - 5 and _CScript.S0427097092706268675145110234985703984251(item.Mesh) then
					_EngineFuncs[296](item.Mesh)

					item.Mesh = nil
					item.Transform = nil
				end
			end
		end
	end,
	GetItem = function (this, layout, column, row)
		if this.RootEntry ~= nil and row == 0 and column == 0 then
			return this.RootEntry
		else
			local itemIndex = row + (layout.firstColumn + column) * layout.gridHeight + 1

			return this.Items[itemIndex]
		end
	end,
	ComputeLayout = function (this)
		local numItems = #this.Items
		local gridWidth = math.floor(this.ClientSize.x / 8)
		local gridHeight = math.floor((this.ClientSize.y - 3) / 8)
		local maxNumColumns = math.ceil(numItems / gridHeight)
		local numColumns = math.min(maxNumColumns, gridWidth)
		local maxScroll = math.max(maxNumColumns - gridWidth, 0)
		local scroll = this.Settings.ScrollRatio * maxScroll
		local firstColumn = math.floor(scroll + 0.5)
		local gridSize = Vector2(8 * gridWidth, 8 * gridHeight)
		local gridOffset = (this.ClientSize - gridSize) * 0.5 + Vector2(0, 1.5)
		local scrollCursorSize = gridWidth / maxNumColumns * gridSize.x

		return {
			numItems = numItems,
			gridWidth = gridWidth,
			gridHeight = gridHeight,
			maxNumColumns = maxNumColumns,
			numColumns = numColumns,
			maxScroll = maxScroll,
			firstColumn = firstColumn,
			gridSize = gridSize,
			gridOffset = gridOffset,
			scrollCursorSize = scrollCursorSize
		}
	end,
	Render = function (this, deltaTime)
		RenderWidget(this, deltaTime)

		local layout = this:ComputeLayout()
		local firstLoadedColumn = math.max(layout.firstColumn - 1, 0)
		local lastLoadedColumn = math.min(layout.firstColumn + layout.numColumns - 1 + 1)
		local currentFrame = _CScript.S09170199977691478543139802349857039842()

		this:UnloadColumns(0, firstLoadedColumn - 1, layout)
		this:UnloadColumns(lastLoadedColumn + 1, layout.maxNumColumns - 1, layout)

		local titleTransform = Utils.TranslateMatrixLocal(this.ClientTransform, Vector4(this.ClientSize.x * 0.5, -1, this.ClientSize.y - 2))

		Render.DrawText(titleTransform * 0.08, this.Settings.CurrentFolder, Vector4(0, 0, 0, 1))

		if layout.maxScroll > 0 then
			if this.ScrollSize ~= layout.gridSize.x then
				ComputeScrollBarMesh(this.ScrollMesh, layout.gridSize.x, 2.5, 5)

				this.ScrollSize = layout.gridSize.x
			end

			local scrollBarTransform = Utils.TranslateMatrixLocal(this.ClientTransform, Vector4(this.ClientSize.x * 0.5, 0, 1.75))
			local color = this.ScrollItem.SelectColor or Vector4(0.3, 0.3, 0.3, 1)

			Render.DrawMesh(scrollBarTransform, this.ScrollMesh, color, 4194304)

			local scrollCursorPos = (layout.gridSize.x - layout.scrollCursorSize) * layout.firstColumn / layout.maxScroll + layout.scrollCursorSize * 0.5 + layout.gridOffset.x
			local scrollCursorTransform = Utils.TranslateMatrixLocal(this.ClientTransform, Vector4(scrollCursorPos, 0, 1.75))
			local scale = (this.CloseFactor or 1) * World.Scale
			local height = 2.5
			color = color * 0.35
			color.w = 1

			Render.DrawCappedLine(scrollCursorTransform.T - scrollCursorTransform.I * (layout.scrollCursorSize * 0.5 - height * 0.5), scrollCursorTransform.T + scrollCursorTransform.I * (layout.scrollCursorSize * 0.5 - height * 0.5), height * 0.5 * scale, color, color, 4194304)
		end

		for column = firstLoadedColumn, lastLoadedColumn do
			local numRow = math.min(layout.numItems - column * layout.gridHeight, layout.gridHeight)

			for row = 0, numRow - 1 do
				local itemIndex = row + column * layout.gridHeight + 1
				local item = this.Items[itemIndex]

				if not item.IsFolder then
					if item.Mesh == nil then
						local template = GetTemplate(item.Path)

						if template ~= nil then
							local meshPath = template.FBX or template.EditorFbx

							if meshPath ~= nil then
								item.Mesh = _CScript.S04260337395015127791801002349857(string.format("%s[EditorBrowesrMesh%s]UNIC", meshPath, itemIndex))
								item.ObjectsToKeep = template.ObjectsToKeep
								item.LastDisplayedFrame = 0
							end
						end
					elseif _CScript.S0427097092706268675145110234985703984251(item.Mesh) and item.Transform == nil then
						if item.ObjectsToKeep then
							KeepObjectList(item.Mesh, item.ObjectsToKeep)
						end

						HideSpecialObjects(item.Mesh)
						_EngineFuncs[286](item.Mesh, Matrix())

						local bvMin = _FFILocalFuncs[86](item.Mesh)
						local bvMax = _FFILocalFuncs[87](item.Mesh)
						local aabb = Utils.AABBFromBounds(bvMin, bvMax)

						if aabb.Extends.x ~= 0 or aabb.Extends.y ~= 0 or aabb.Extends.z ~= 0 then
							local size = 2 * math.max(aabb.Extends.x, aabb.Extends.y, aabb.Extends.z)
							local scale = 6.5 / size
							item.Transform = _FFILocalFuncs[147](Vector4(scale, scale, scale))
							item.Transform.T = -aabb.Center * scale
							item.Transform.T.w = 1
						else
							item.Transform = Matrix()
						end
					end
				end
			end
		end

		local gridTransform = Utils.TranslateMatrixLocal(this.ClientTransform, Vector4(layout.gridOffset.x, 0, layout.gridOffset.y))
		local itemOffset = 0.25
		this.ModelRotation = this.ModelRotation + deltaTime * 1
		local rotTransform = _FFILocalFuncs[125](Vector4(0, 0, this.ModelRotation))

		for column = 0, layout.numColumns - 1 do
			local columnIndex = column + layout.firstColumn
			local numRow = math.min(layout.numItems - columnIndex * layout.gridHeight, layout.gridHeight)

			for row = 0, numRow - 1 do
				local stencilIndex = row + column * layout.gridHeight + 1
				local xOffset = column * 8
				local yOffset = (layout.gridHeight - row - 1) * 8
				local caseTransform = Utils.TranslateMatrixLocal(gridTransform, Vector4(xOffset + itemOffset, 0, yOffset + itemOffset))
				local itemTransform = Utils.TranslateMatrixLocal(caseTransform, Vector4(3.75, 3.75, 3.75))
				local item = this:GetItem(layout, column, row)
				local maskTransform = Utils.TranslateMatrixLocal(caseTransform * 7.5, Vector4(0, 0, 1))
				local maskColor = item.SelectColor or Vector4(0, 0, 0, 1)

				Render.DrawMask(maskTransform, maskColor, stencilIndex)

				if item.Mesh ~= nil and _CScript.S0427097092706268675145110234985703984251(item.Mesh) and item.Transform ~= nil then
					item.LastDisplayedFrame = currentFrame

					Render.DrawMesh(item.Transform * rotTransform * itemTransform, item.Mesh, Vector4(1, 1, 1, 1), bit.bor(8388608, stencilIndex))
				end

				local textTransform = Utils.TranslateMatrixLocal(itemTransform, Vector4(0, -4.75, -1))
				local color = item.IsFolder and Vector4(1, 1, 0, 1) or Vector4(1, 1, 1, 1)

				Render.DrawText(textTransform * 0.05, item.Label, color, 1)
			end
		end
	end,
	Close = function (this)
		this:Clean()
		Render.ReleaseDynMesh(this.ScrollMesh)
	end,
	HandIdle = {
		Update = function (state, fsm, this, hand)
			local isNear, handCoord = UpdateWidget(fsm, this, hand)
			local oldSelected = state.Selected

			if state.Selected ~= nil then
				state.Selected.SelectColor = nil
				state.Selected = nil
			end

			if isNear and handCoord ~= nil then
				local layout = this:ComputeLayout()
				local gridCoord = handCoord - layout.gridOffset
				local handSelection = Vector2(math.floor(gridCoord.x / 8), math.floor((layout.gridSize.y - gridCoord.y) / 8))

				if handSelection.x >= 0 and handSelection.y >= 0 and handSelection.x < layout.gridWidth and handSelection.y < layout.gridHeight then
					state.Selected = this:GetItem(layout, handSelection.x, handSelection.y)
				elseif layout.maxScroll > 0 and handCoord.y < 3 then
					state.Selected = this.ScrollItem
				end

				if oldSelected ~= state.Selected then
					Input.Rumble(hand, 2, 50)
				end

				if state.Selected ~= nil then
					state.Selected.SelectColor = hand.Color
				end

				if Input.IsButtonJustPressed(hand, 8) and state.Selected ~= nil then
					if state.Selected.IsFolder then
						this:OpenFolder(state.Selected.Path)
					elseif state.Selected.IsScroll then
						Utils.ChangeState(fsm, this.HandScroll, this, hand)
					else
						local newSceneList = {
							World.Instanciate(state.Selected.Path, hand.Transform)
						}
						local command = Command.MakeDeleteObject(newSceneList)

						Command.PushUndo(command)
						Utils.ChangeState(hand, Menu.Grab, newSceneList)
					end
				end

				return true
			end

			return isNear
		end
	},
	HandScroll = {
		Update = function (state, fsm, this, hand)
			local layout = this:ComputeLayout()

			if layout.maxScroll == 0 or not Input.IsButtonPressed(hand, 8) then
				Utils.ChangeState(fsm, this.HandIdle, this, hand)

				this.ScrollItem.SelectColor = nil

				return true
			end

			local offset = (hand.LocalTransform.T - this.Transform.T) * this.Transform.I
			this.Settings.ScrollRatio = Utils.Clamp(offset / (layout.gridSize.x - layout.scrollCursorSize) + 0.5, 0, 1)

			SetEditorParamsDirty()

			local newFirstColumn = math.floor(this.Settings.ScrollRatio * layout.maxScroll + 0.5)

			if newFirstColumn ~= layout.firstColumn then
				Input.Rumble(hand, 3, 50)
			end

			return true
		end
	}
}
local LayerNames = {
	"Static",
	"Actors",
	"Lights",
	"ProbeLights",
	"Triggers",
	"3d Decals",
	"Game areas"
}
Menu.Widgets.Layers = {
	Open = function (this, transform)
		this.Transform = transform

		InitWidget(this, this.HandIdle)

		this.UIContext = UI.CreateContext()
		this.layerDelete = nil
	end,
	Clean = function (this)
		return
	end,
	DisplayLayerControls = function (this, layerName, isDeletable)
		local flags = World.GetLayerFlags(layerName)
		local isUnlocked = bit.band(flags, 2) ~= 0
		local isVisible = bit.band(flags, 1) ~= 0
		local disabledColor = Vector4(0.7, 0.7, 0.7, 1)
		local enabledColor = Vector4(0.1, 0.1, 0.1, 1)

		this.UIContext:SetNextItemFontColor(isVisible and enabledColor or disabledColor)

		if this.UIContext:Button(Vector2(0, 2), eyeIcon) then
			flags = bit.bxor(flags, 1)

			World.SetLayerFlags(layerName, flags)
		end

		this.UIContext:SetNextItemFontColor(isUnlocked and disabledColor or enabledColor)

		if this.UIContext:Button(Vector2(0, 2), lockIcon) then
			flags = bit.bxor(flags, 2)

			World.SetLayerFlags(layerName, flags)
		end

		if isDeletable then
			local isDeleteEnable = this.layerDelete == layerName

			this.UIContext:SetNextItemFontColor(isDeleteEnable and Vector4(1, 0, 0, 1) or disabledColor)

			if this.UIContext:Button(Vector2(0, 2), trashIcon) then
				if isDeleteEnable then
					World.DeleteLayer(layerName)
				else
					this.layerDelete = layerName
				end
			end
		end
	end,
	Render = function (this, deltaTime)
		RenderWidget(this, deltaTime)

		local uiTransform = Utils.TranslateMatrixLocal(this.ClientTransform, Vector4(0, 0, this.ClientSize.y))

		this.UIContext:Begin(uiTransform, this.ClientSize)
		this.UIContext:PushLayoutFlowV("LayerList", Vector2(0, -2))
		this.UIContext:BeginColumns({
			2,
			2,
			2,
			1,
			-1
		})
		this.UIContext:NewRow()
		this.UIContext:Spacing(nil, 4)
		this.UIContext:SetNextItemDefaultCollapsed(false)

		if this.UIContext:TreeNode("Engine layers") then
			for layer = 1, 8 do
				if LayerNames[layer] ~= nil then
					this.UIContext:NewRow()
					this:DisplayLayerControls(layer)
					this.UIContext:Spacing()
					this.UIContext:TreeSpacing()
					this.UIContext:Text(LayerNames[layer])
				end
			end

			this.UIContext:PopTreeNode()
		end

		local selection = World.GetSelection()
		local selectionNotEmpty = next(selection) ~= nil

		this.UIContext:NewRow()
		this.UIContext:Spacing(nil, 4)
		this.UIContext:SetNextItemDefaultCollapsed(false)

		if this.UIContext:TreeNode("World") then
			for _, layerName in ipairs(World.GetLayersList()) do
				this.UIContext:NewRow()

				local displayName = layerName == this.OldName and this.NewName or layerName
				local isCustomLayer = string.match(layerName, "[^-](.*)[-$]") == nil

				if World.IsLayerUnloaded(layerName) then
					this.UIContext:Spacing(nil, 4)
					this.UIContext:PushLayoutFlowH()
					this.UIContext:TreeSpacing()
					this.UIContext:SetNextItemFontColor(Vector4(0.2, 0.2, 0.2, 1))
					this.UIContext:Text(displayName .. " (unloaded)")

					if this.UIContext:Button(Vector2(4, 2), "Load") then
						World.LoadLayer(layerName)
					end

					this.UIContext:PopLayout()
				else
					this:DisplayLayerControls(layerName, isCustomLayer)

					if not isCustomLayer then
						this.UIContext:Spacing(nil, 1)
					end

					this.UIContext:Spacing()
					this.UIContext:PushLayoutFlowH()

					local objectList = World.GetLayerObjectList(layerName)

					if next(objectList) ~= nil then
						displayName = string.format("%s (%s)##%s", displayName, #objectList, layerName)
					end

					local unfolded = this.UIContext:TreeNode(displayName)

					if isCustomLayer and this.UIContext:IsAltClicked() then
						this:OpenKeyboard(layerName)
					end

					if selectionNotEmpty then
						this.UIContext:Spacing(Vector2(0.5, 0))

						if this.UIContext:Button(Vector2(2, 2), "+") then
							World.AddSceneListToLayer(layerName, selection)
						end
					end

					this.UIContext:PopLayout()

					if unfolded then
						table.sort(objectList)

						for _, objectName in ipairs(objectList) do
							this.UIContext:NewRow()
							this.UIContext:Spacing(nil, 3)
							this.UIContext:TreeSpacing()
							this.UIContext:SetNextItemFontSize(1.5)
							this.UIContext:Text(objectName)
						end

						this.UIContext:PopTreeNode()
					end
				end
			end

			this.UIContext:PopTreeNode()
		end

		this.UIContext:EndColumns()
		this.UIContext:PopLayout()

		if this.UIContext:Button(Vector2(6, 2), "Add layer") then
			World.CreateNewLayer("New Layer")
		end

		this.UIContext:End()

		if this.Keyboard then
			local M = this.ClientTransform:Clone()
			M = _FFILocalFuncs[153](M, "I", 0.8)
			M.T = M.T + M.I * this.ClientSize.x * 0.5
			M.T = M.T - M.J * 7
			M = M * 0.05
			this.Keyboard.MatrixOffset = M

			ADD_DialogBox(this.Keyboard, 100)
		end
	end,
	Close = function (this)
		this:Clean()
	end,
	OpenKeyboard = function (this, layerName)
		local params = {
			MaxLength = 50,
			DualView = false,
			Language = "en",
			DisplayFlags = 5,
			Multiline = false,
			OnModified = "OnLayerRenameModified",
			OnClosed = "OnLayerRenameClosed",
			OnlyDigit = false,
			DisplayText = false,
			Text = layerName,
			MatrixOffset = Matrix(),
			Color = Vector4(0.9, 0.9, 0.9, 1),
			LuaIndex = _CScript.S03770792633994897650922102349857039842514()
		}
		this.Keyboard = CreateKeyboard(17, params)
		this.OldName = layerName
		this.NewName = layerName
	end,
	HandIdle = {
		Update = function (state, fsm, this, hand)
			local isNear, handCoord = UpdateWidget(fsm, this, hand)

			if handCoord ~= nil then
				isNear = this.UIContext:ProcessInputCursor(hand, Vector2(handCoord.x, this.ClientSize.y - handCoord.y), not isNear)
			end

			return isNear
		end
	}
}

function OnLayerRenameModified(text)
	local this = Menu.Widgets.Layers
	this.NewName = text
end

function OnLayerRenameClosed()
	local this = Menu.Widgets.Layers

	World.RenameLayer(this.OldName, this.NewName)

	this.Keyboard = nil
	this.OldName = nil
	this.NewName = nil
end

local function BuildButton(text, checked, cb)
	return {
		Class = "TypeButton",
		Scale = 0.5,
		Text = text,
		Checked = checked,
		Color = Vector4(0.5, 0.5, 0.8, 0.9),
		ColorBackground = checked == nil and Vector4(0.2, 0.2, 0.2, 1) or Vector4(0, 0, 0, 0),
		Callback = {
			FunctionName = cb
		}
	}
end

local function GetWorldScenes(widget)
	widget.Scenes = {}

	for netname, scene in pairs(NetNameToScene) do
		cleanName = string.match(netname, ":[0-9a-fA-F]*:(.*)")

		if cleanName ~= nil then
			local index = #widget.Scenes + 1
			widget.Scenes[index] = {
				Name = netname,
				CleanName = cleanName
			}
		end
	end

	table.sort(widget.Scenes, function (x, y)
		return x.CleanName < y.CleanName
	end)

	for i = 1, #widget.Scenes do
		widget.Scenes[i].Index = i
	end
end

Menu.Widgets.ListScene = {
	Mode = "select & zoom",
	TextFilter = "",
	Filter = function (this)
		if this.TextFilter == "" then
			return this.Scenes
		end

		local filteredScenes = {}

		for i = 1, #this.Scenes do
			if string.find(this.Scenes[i].Name, this.TextFilter) then
				filteredScenes[#filteredScenes + 1] = this.Scenes[i]
			end
		end

		return filteredScenes
	end,
	UpdateSceneButtons = function (this, scenes)
		local num = #scenes
		local totalsize = num * 25.3
		local sizeview = this.ScrollView.Height
		local sizebefore = this.ScrollView.VOffset * (totalsize - sizeview)
		local linebefore = math.floor(sizebefore / 25.3)
		local linein = math.ceil(sizeview / 25.3) + 1
		local lineafter = num - linebefore - linein
		this.SceneButtons = {}
		local start = 1
		local index = 1

		if linebefore > 0 then
			this.SceneButtons[1] = {
				Class = "TypeGroup",
				Width = 10,
				Height = linebefore * 25.3
			}
			index = 2
			start = linebefore + 1
		end

		local last = math.min(start + linein, #scenes)

		for i = start, last do
			this.SceneButtons[index] = {
				Scale = 0.4,
				Class = "TypeButton",
				Text = scenes[i].CleanName,
				ExtendBorder = Vector4(0, 0, 0, 0),
				Color = Vector4(0.6, 0.6, 0.6, 1),
				ColorBackground = Vector4(0, 0, 0, 0),
				Callback = {
					FunctionName = "OnClickScene",
					Param = scenes[i].Index
				}
			}
			index = index + 1
		end

		if lineafter > 0 then
			this.SceneButtons[#this.SceneButtons] = {
				Class = "TypeGroup",
				Width = 10,
				Height = lineafter * 25.3
			}
		end

		this.ScrollView.SubContents[1].SubContents = this.SceneButtons
	end,
	Open = function (this, transform)
		InitWidget(this, this.HandIdle)

		this.Transform = transform
		this.Size = Vector2(32, 43)
		this.Closing = false

		GetWorldScenes(this)

		this.ScenesFilter = this:Filter()
		this.ScrollView = {
			Class = "TypeScrollView",
			VOffset = 0,
			Id = "ListSceneScrollView",
			RoundBorderRadius = 4,
			Color = Vector4(0, 0, 0, 0.8),
			ExtendBorder = Vector4(0, 0, 0, 0),
			Callback = {
				FunctionName = "OnScrollList"
			},
			SubContents = {
				{
					Class = "TypeGroup_V",
					HAlignContent = "left"
				}
			}
		}
		this.CheckBoxMultiSel = BuildButton("Multi sel", false, "OnClickMultiSel")
		this.ButtonMode = BuildButton(this.Mode, nil, "OnClickMode")
		this.ButtonFilterDisplay = BuildButton("+", nil, "OnClickFilterGroupDisplay")
		this.GroupFilter = {
			Class = "TypeGroup_H",
			Visible = false,
			SubContents = {
				BuildButton("Filter: ", nil, "OnOpenKeyboard"),
				{
					Class = "TypeText",
					Width = 200,
					Scale = 0.5,
					Text = this.TextFilter
				},
				BuildButton("Clear", nil, "OnClearFilter")
			}
		}
		this.DialogBox = {
			Id = "ListScene",
			DisplayFlags = 5,
			Class = "TypeGroup_V",
			MatrixOffset = Matrix(),
			ExtendBorder = Vector4(20, 20, 0, 0),
			Color = Vector4(0.6, 0.2, 0.6, 0.5),
			SubContents = {
				this.ScrollView,
				{
					Class = "TypeGroup_H",
					ExtendBorder = Vector4(0, 20, 0, 0),
					SubContents = {
						BuildButton("Clear sel", nil, "OnClickClearSelection"),
						this.CheckBoxMultiSel,
						this.ButtonMode,
						this.ButtonFilterDisplay
					}
				}
			}
		}

		_EngineFuncs[377](263, "OnBeforeWorldDestroy")
	end,
	Clean = function (this)
		this.Closing = true

		_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "OnBeforeWorldDestroy")

		this.Scenes = {}
		this.SceneButtons = {}
	end,
	PickWidgetHandle = function (this, handPos)
		local ymax = this.ClientSize.y * 0.5
		ymax = ymax - (this.Size.y - this.ClientSize.y) * 0.25
		this.IsOnBorder = ymax < -handPos.z

		return this.IsOnBorder
	end,
	UpdateSelection = function (this)
		for i = 1, #this.SceneButtons do
			local button = this.SceneButtons[i]

			if button.Callback then
				local indexScene = button.Callback.Param
				local scene = NetNameToScene[this.Scenes[indexScene].Name]
				button.Color = World.IsSelected(scene) and Vector4(0.6, 1, 0.6, 1) or Vector4(0.5, 0.5, 0.8, 0.9)
			end
		end
	end,
	Render = function (this, deltaTime)
		ComputeWidgetMatrix(this, deltaTime)

		local M = this.ClientTransform:Clone()

		if not this.Closing then
			local widgetColor = this.IsOnBorder and Vector4(0.9, 0.8, 0.9, 1) or Vector4(0.3, 0.2, 0.3, 1)

			Render.DrawLine(M.T, M.T + M.I * this.ClientSize.x, World.Scale, widgetColor, widgetColor, 4194304)

			M.T = M.T + M.I * this.ClientSize.x / 2 + M.K * this.ClientSize.y / 2
			this.DialogBox.MatrixOffset = M
			this.DialogBox.MatrixOffset = _FFILocalFuncs[153](this.DialogBox.MatrixOffset, "I", 1.57)
			this.DialogBox.MatrixOffset = this.DialogBox.MatrixOffset * 0.05
			this.DialogBox.Width = this.ClientSize.x * 20 - 20
			this.DialogBox.Height = this.ClientSize.y * 20 - 20
			this.ScrollView.Width = this.DialogBox.Width - 20
			this.ScrollView.Height = this.DialogBox.Height - (this.GroupFilter.Visible and 150 or 100)

			this:UpdateSceneButtons(this.ScenesFilter)
			this:UpdateSelection()
		end

		ADD_DialogBox(this.DialogBox, 100)

		if this.Keyboard then
			local M = this.ClientTransform:Clone()
			M = _FFILocalFuncs[153](M, "I", 0.8)
			M.T = M.T + M.I * this.ClientSize.x / 2
			M.T = M.T - M.J * 6
			M = M * 0.05
			this.Keyboard.MatrixOffset = M

			ADD_DialogBox(this.Keyboard, 100)
		end
	end,
	Close = function (this)
		this:Clean()
	end,
	HandIdle = {
		Update = function (state, fsm, this, hand)
			this.IsOnBorder = false
			local isNear, handCoord = UpdateWidget(fsm, this, hand)
			local oldSelected = state.Selected

			if state.Selected ~= nil then
				state.Selected.SelectColor = nil
				state.Selected = nil
			end

			return isNear
		end
	}
}

function OnBeforeWorldDestroy()
	Menu.CloseWidget(Menu.Widgets.ListScene)
end

function OnClickFilterGroupDisplay()
	local widget = Menu.Widgets.ListScene
	widget.GroupFilter.Visible = not widget.GroupFilter.Visible

	if widget.GroupFilter.Visible then
		widget.ScrollView.Height = widget.DialogBox.Height - 150
		widget.ButtonFilterDisplay.Text = "-"
		widget.DialogBox.SubContents[#widget.DialogBox.SubContents + 1] = widget.GroupFilter
	else
		widget.ScrollView.Height = widget.DialogBox.Height - 100
		widget.ButtonFilterDisplay.Text = "+"
		widget.DialogBox.SubContents[#widget.DialogBox.SubContents] = nil
	end
end

function OnScrollList(p1, p2)
	if p2 then
		if p2.Y then
			Menu.Widgets.ListScene.ScrollView.VOffset = p2.Y
		end

		if p2.DecalY then
			Menu.Widgets.ListScene.ScrollView.VOffset = math.min(math.max(0, Menu.Widgets.ListScene.ScrollView.VOffset + p2.DecalY), 1)
		end
	end
end

local CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")

function OnClickScene(index)
	local widget = Menu.Widgets.ListScene
	local scene = NetNameToScene[widget.Scenes[index].Name]

	if not scene then
		return
	end

	local select = widget.Mode == "select" or widget.Mode == "select & zoom"
	local zoom = widget.Mode == "zoom" or widget.Mode == "select & zoom"

	if select then
		if not Menu.Widgets.ListScene.CheckBoxMultiSel.Checked then
			World.ClearSelection()
			World.AddToSelection({
				scene
			})
		elseif World.IsSelected(scene) then
			World.RemoveFromSelection({
				scene
			})

			zoom = false
		else
			World.AddToSelection({
				scene
			})
		end
	end

	if zoom then
		local radius = 100

		if scene.MediaIndex then
			local bvmin, bvmax = _EngineFuncs[283](scene.MediaIndex)

			if bvmin and bvmax then
				radius = math.sqrt((bvmax - bvmin) * (bvmax - bvmin) / 12)
			end
		end

		local cameraMat = Input.Camera.Transform
		local matrix = cameraMat:Clone()
		matrix.T = scene.Matrix.T + 10 * radius * cameraMat.K / math.sqrt(World.Scale)

		_EngineFuncs[359](CameraLua, "SetEditorCamMat", matrix)
	end
end

function OnClickClearSelection()
	World.ClearSelection()
end

function OnClickMultiSel()
	Menu.Widgets.ListScene.CheckBoxMultiSel.Checked = not Menu.Widgets.ListScene.CheckBoxMultiSel.Checked
end

function OnClickMode()
	local widget = Menu.Widgets.ListScene

	if widget.Mode == "select" then
		widget.Mode = "zoom"
	elseif widget.Mode == "zoom" then
		widget.Mode = "select & zoom"
	else
		widget.Mode = "select"
	end

	widget.ButtonMode.Text = widget.Mode
end

dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_KEYBOARD.lua")

function OnOpenKeyboard()
	local widget = Menu.Widgets.ListScene
	local params = {
		MaxLength = 50,
		DualView = false,
		Language = "en",
		DisplayFlags = 5,
		Multiline = false,
		OnModified = "OnFilterTextModified",
		OnClosed = "OnFilterKeyboardClosed",
		OnlyDigit = false,
		DisplayText = false,
		Text = widget.TextFilter or "",
		MatrixOffset = widget.DialogBox.MatrixOffset,
		Color = Vector4(0.6, 0.2, 0.6, 0.5),
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}
	widget.Keyboard = CreateKeyboard(17, params)
end

function OnClearFilter()
	local widget = Menu.Widgets.ListScene
	widget.TextFilter = ""
	widget.GroupFilter.SubContents[2].Text = ""
	widget.ScenesFilter = widget:Filter()
end

function OnFilterTextModified(text)
	local widget = Menu.Widgets.ListScene
	widget.TextFilter = text
	widget.GroupFilter.SubContents[2].Text = text
	widget.ScenesFilter = widget:Filter()
end

function OnFilterKeyboardClosed()
	local widget = Menu.Widgets.ListScene
	widget.Keyboard = nil
end

local OpenedWidgets = {}

function Menu.OpenWidget(widget)
	for _, openedWidget in ipairs(OpenedWidgets) do
		if openedWidget == widget then
			return
		end
	end

	local origin = Input.Camera.LocalTransform.T - Input.Camera.LocalTransform.K * 40
	local forward = Input.Camera.LocalTransform.K
	local transform = _FFILocalFuncs[145](Vector4(0, 1, 0), forward, origin)
	transform = Utils.PermuteMatrix(transform, Vector4(1, 0, 0, 0), -Vector4(0, 0, 1, 0), Vector4(0, 1, 0, 0))

	widget:Open(transform)
	table.insert(OpenedWidgets, widget)
end

function Menu.CloseWidget(widget)
	for i, openedWidget in ipairs(OpenedWidgets) do
		if openedWidget == widget then
			table.remove(OpenedWidgets, i)
			widget:Close()

			return
		end
	end
end

function Menu.UpdateWidgets(hand, deltaTime)
	local handCaptured = false

	for _, widget in ipairs(OpenedWidgets) do
		handCaptured = handCaptured or widget:Update(hand, deltaTime)
	end

	return handCaptured
end

function Menu.RenderWidgets(deltaTime)
	for _, widget in ipairs(OpenedWidgets) do
		widget:Render(deltaTime)
	end
end

local function AddEntry(page, label, action, color)
	table.insert(page, {
		Label = label,
		Action = action,
		Color = color
	})
end

local PageCommands = {
	{
		Label = "Save",
		Action = function (hand)
			World.Save()
		end
	},
	{
		Label = "Recenter",
		Action = function (hand)
			_CScript.S0983013588339511329563180234985()
			Utils.ChangeState(hand, hand.State.ReturnState)
		end
	},
	{
		Label = "Restart",
		Action = function (hand)
			_CScript.S0019156222538513234960560234985()
		end
	}
}
local PageTools = {}
local PageEditSelection = {}
local PageMain = {
	{
		Label = "Browser",
		Action = function (hand)
			Menu.OpenWidget(Menu.Widgets.Browser)
			Utils.ChangeState(hand, hand.State.ReturnState)
		end
	},
	{
		Label = "Commands",
		Action = function (hand)
			Utils.ChangeState(hand, Menu.Disk, hand.State.ReturnState, PageCommands)
		end
	},
	{
		Label = "Layers",
		Action = function (hand)
			Menu.OpenWidget(Menu.Widgets.Layers)
			Utils.ChangeState(hand, hand.State.ReturnState)
		end
	},
	{
		Label = "Tools",
		Action = function (hand)
			Utils.ChangeState(hand, Menu.Disk, hand.State.ReturnState, PageTools)
		end
	},
	{
		Label = "Options",
		Action = function (hand)
			Utils.ChangeState(hand, Menu.List, hand.State.ReturnState, hand.State.Transform)
		end
	},
	{
		Label = "Scenes",
		Action = function (hand)
			Menu.OpenWidget(Menu.Widgets.ListScene)
			Utils.ChangeState(hand, hand.State.ReturnState)
		end
	},
	{
		Label = "Edit",
		Action = function (hand)
			Utils.ChangeState(hand, Menu.Disk, hand.State.ReturnState, PageEditSelection)
		end
	}
}
local ToolList = {}

function Menu.SetTool(hand, name)
	if ToolList[name] ~= nil then
		hand.ToolStr = name

		Utils.ChangeState(hand, ToolList[name])
	end
end

function Menu.AddTool(firstState, name)
	ToolList[name] = firstState

	AddEntry(PageTools, name, function (hand)
		Menu.SetTool(hand, name)
		SaveEditorParams()
	end)
end

Menu.List = {
	Enter = function (state, hand, returnState, transform)
		if transform ~= nil then
			state.Transform = transform
		else
			local forward = hand.LocalTransform.T - Input.Camera.LocalTransform.T
			state.Transform = _FFILocalFuncs[145](Vector4(0, 1, 0), forward, hand.LocalTransform.T)
			state.Transform = Utils.PermuteMatrix(state.Transform, -Vector4(1, 0, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 1, 0, 0))
		end

		state.ReturnState = returnState
	end,
	Update = function (state, hand, deltaTime)
		local UIPos = Vector4(-150, 0, 120)
		local UITrs = state.Transform * Input.Camera.LocalToGlobal * 0.1
		UIPos = UIPos + World.AddWatchTitle(UITrs, UIPos, "Options")
		UIPos = UIPos + World.AddWatchHeader(UITrs, UIPos, "Snap")
		UIPos = UIPos + World.AddWatchCheckBox(UITrs, UIPos, "  Vertex", {
			Value = Menu.DefaultSnapVertex,
			SetterList = {
				function (value)
					Menu.DefaultSnapVertex = value
				end
			}
		})
		UIPos = UIPos + World.AddWatchCheckBox(UITrs, UIPos, "  Plug", {
			Value = Menu.DefaultSnapPlug,
			SetterList = {
				function (value)
					Menu.DefaultSnapPlug = value
				end
			}
		})
		UIPos = UIPos + World.AddWatchCheckBox(UITrs, UIPos, "  Z Axis", {
			Value = Menu.SnapZAxis,
			SetterList = {
				function (value)
					Menu.SnapZAxis = value
				end
			}
		})
		UIPos = UIPos + World.AddWatchCheckBox(UITrs, UIPos, "  XY Axes", {
			Value = Menu.SnapXYAxes,
			SetterList = {
				function (value)
					Menu.SnapXYAxes = value
				end
			}
		})
		UIPos = UIPos + World.AddWatchSlider(UITrs, UIPos, "  Rotation step " .. Menu.SnapRotationStep .. "°", {
			Value = Menu.SnapRotationStep,
			Range = Vector4(0, 90, 5),
			SetterList = {
				function (value)
					Menu.SnapRotationStep = value
				end
			}
		})
		UIPos = UIPos + World.AddWatchSlider(UITrs, UIPos, "  Scale step " .. Menu.SnapScaleStep .. "%", {
			Value = Menu.SnapScaleStep,
			Range = Vector4(0, 100, 5),
			SetterList = {
				function (value)
					Menu.SnapScaleStep = value
				end
			}
		})
		UIPos = UIPos + World.AddWatchCheckBox(UITrs, UIPos, "  Grid", {
			Value = Menu.SnapGrid,
			SetterList = {
				function (value)
					Menu.SnapGrid = value
				end
			}
		})
		UIPos = UIPos + World.AddWatchCheckBox(UITrs, UIPos, "  ScaleStepGlobal", {
			Value = Menu.ScaleStepGlobal,
			SetterList = {
				function (value)
					Menu.ScaleStepGlobal = value
				end
			}
		})
		local sliderValue = Menu.SnapGridStep.x / 100 + 3

		if Menu.SnapGridStep.x < 100 then
			sliderValue = Menu.SnapGridStep.x / 25
		end

		UIPos = UIPos + World.AddWatchSlider(UITrs, UIPos, "  GridStep " .. Menu.SnapGridStep.x / 100 .. " m", {
			Value = sliderValue,
			Range = Vector4(-3, 53, 1),
			SetterList = {
				function (value)
					if value < 1 then
						local step = 5 * (4 + value)
						Menu.SnapGridStep = Vector4(step, step, step)
					elseif value < 4 then
						Menu.SnapGridStep = 25 * Vector4(value, value, value)
					else
						Menu.SnapGridStep = 100 * Vector4(value - 3, value - 3, value - 3)
					end
				end
			}
		})
		UIPos = UIPos + World.AddWatchHeader(UITrs, UIPos, "Misc")
		UIPos = UIPos + World.AddWatchSlider(UITrs, UIPos, "Selection highlight", {
			Value = Menu.OutlineAlpha,
			Range = Vector4(0, 0.5, 0.0125),
			SetterList = {
				function (value)
					Menu.OutlineAlpha = value
				end
			}
		})
		UIPos = UIPos + World.AddWatchCheckBox(UITrs, UIPos, "Safe Selection", {
			Value = Menu.SafeSelection,
			SetterList = {
				function (value)
					Menu.SafeSelection = value
				end
			}
		})
		UIPos = UIPos + World.AddWatchCheckBox(UITrs, UIPos, Menu.IsLeftHanded and "Main hand : Left side" or "Main hand : Right side", {
			Value = Menu.IsLeftHanded,
			SetterList = {
				function (value)
					Menu.IsLeftHanded = value
				end
			}
		})

		if state.GrabbedGizmo and Input.IsButtonPressed(hand, 8) then
			local objectTransform = state.GrabbedGizmo.SceneMat
			local oldLocalMatrix = state.GrabbedGizmo.GetLocalMat
			local globalMatrix = oldLocalMatrix * objectTransform
			local newGlobalPosition = state.GizmoToHand * hand.Transform
			local newPosition = newGlobalPosition * _FFILocalFuncs[159](state.GrabbedGizmo.SceneMat)

			state.GrabbedGizmo.SetLocalMat(newPosition)
			Render.DrawSphere(Utils.Sphere(state.GrabbedGizmo.Transform.T, state.GrabbedGizmo.Size * 1.3 * World.Scale), hand.Color * 0.5)
		else
			state.GrabbedGizmo = nil
			local nearestGizmo = World.GetNearestGizmo(hand.Transform.T)

			if nearestGizmo ~= nil then
				Render.DrawSphere(Utils.Sphere(nearestGizmo.Transform.T, nearestGizmo.Size * 1.3 * World.Scale), hand.Color * 0.5)

				if nearestGizmo.Label ~= nil then
					local textMat = nearestGizmo.Transform:Clone()
					textMat.T = textMat.T - textMat.J * 10 + textMat.I * 10

					Render.DrawText(textMat, nearestGizmo.Label, Vector4(1, 1, 1, 1), 2)
				end

				if Input.IsButtonJustPressed(hand, 8) then
					if nearestGizmo.Click ~= nil then
						nearestGizmo.Click()
					end

					if nearestGizmo.SetLocalMat ~= nil then
						state.GrabbedGizmo = nearestGizmo
						state.GizmoToHand = nearestGizmo.Transform * _FFILocalFuncs[159](hand.Transform)
					end
				end
			end
		end

		if Input.IsButtonJustPressed(hand, 4) then
			Utils.ChangeState(hand, state.ReturnState)

			return
		end
	end,
	Exit = function (state, hand)
		SaveEditorParams()
	end
}
local DiskNumEntries = {
	2,
	2,
	3,
	4,
	8,
	8,
	8,
	8
}

local function IntegerHaltonSeq(index, base)
	local value = 0

	while index > 0 do
		base = base / 2
		value = value + index % 2 * base
		index = math.floor(index / 2)
	end

	return math.ceil(value)
end

Menu.Disk = {
	Enter = function (state, hand, returnState, page)
		state.NumEntries = DiskNumEntries[#page]
		state.Page = {}

		for index = 1, state.NumEntries do
			state.Page[index] = page[IntegerHaltonSeq(index - 1, state.NumEntries) + 1] or {}
		end

		local forward = hand.LocalTransform.T - Input.Camera.LocalTransform.T
		state.Transform = _FFILocalFuncs[145](forward, Vector4(0, 1, 0), hand.LocalTransform.T)
		state.ReturnState = returnState
		state.Selection = 0
		state.Mesh = Render.GetNewDynMesh()

		ComputeDiskSliceMesh(state.Mesh, 5, 20, 2 * math.pi / state.NumEntries, 1, 72 / state.NumEntries)
	end,
	Update = function (state, hand, deltaTime)
		if Input.IsButtonJustPressed(hand, 4) then
			Utils.ChangeState(hand, state.ReturnState)

			return
		end

		local oldSelection = state.Selection
		state.Selection = 0
		local handDir = _FFILocalFuncs[124](hand.LocalTransform.T - state.Transform.T, state.Transform.J)
		local dist = handDir:SqrNorm()

		if handDir:SqrNorm() > 25 then
			handDir:Normalize()

			local handCos = handDir * state.Transform.K
			local handSin = state.Transform.K^handDir * state.Transform.J
			local handAngle = math.atan2(handSin, handCos)
			state.Selection = math.floor(state.NumEntries * handAngle / (2 * math.pi) + 0.5)
			state.Selection = (state.Selection < 0 and state.Selection + state.NumEntries or state.Selection) + 1

			if state.Page[state.Selection].Action == nil then
				state.Selection = 0
			end
		end

		if state.Selection ~= oldSelection then
			Input.Rumble(hand, 3, 50)
		end

		for i = 0, state.NumEntries - 1 do
			local entry = state.Page[i + 1]
			local transform = state.Transform * Input.Camera.LocalToGlobal
			local rotation = i * 2 * math.pi / state.NumEntries

			_FFILocalFuncs[153](transform, "J", rotation)

			local selected = state.Selection == i + 1
			local color = Vector4(1, 1, 1, 1)
			local textColor = Vector4(0, 0, 0, 1)

			if entry.Action == nil then
				color = Vector4(0.125, 0.125, 0.125, 0.5)
				textColor = Vector4(0.1, 0.1, 0.1, 1)
			elseif selected then
				color = Vector4(1, 1, 0, 1)
				textColor = Vector4(0, 0, 0, 1)
			end

			Render.DrawMesh(transform, state.Mesh, color)

			if entry.Label ~= nil then
				if state.NumEntries <= 4 then
					local localTextTransform = _FFILocalFuncs[146](Vector4(0, 0, 12.5), Vector4(0, -rotation, 0), Vector4(0.1, 0.1, 0.1))

					Render.DrawText(localTextTransform * transform, entry.Label, textColor, 1)
				elseif i <= state.NumEntries / 2 then
					local localTextTransform = _FFILocalFuncs[146](Vector4(0.8, 0, 6), Vector4(0, -math.pi / 2, 0), Vector4(0.1, 0.1, 0.1))

					Render.DrawText(localTextTransform * transform, entry.Label, textColor, 2)
				else
					local localTextTransform = _FFILocalFuncs[146](Vector4(-0.8, 0, 6), Vector4(0, math.pi / 2, 0), Vector4(0.1, 0.1, 0.1))

					Render.DrawText(localTextTransform * transform, entry.Label, textColor, 3)
				end
			end
		end

		if state.Selection ~= 0 and Input.IsButtonJustPressed(hand, 8) then
			local action = state.Page[state.Selection].Action

			action(hand)

			return
		end
	end,
	Exit = function (state, hand)
		Render.ReleaseDynMesh(state.Mesh)
	end
}
Menu.SnapZAxis = true
Menu.SnapXYAxes = false
Menu.DefaultSnapPlug = true
Menu.DefaultSnapVertex = false
Menu.OutlineAlpha = 0.0625
Menu.SafeSelection = true
Menu.IsLeftHanded = false

function Menu.OpenMain(hand, returnState)
	local page = Utils.Append({}, PageMain)
	local gotoAction, duplicateSelectionAction, prefabAction = nil
	local nearestScene = World.GetNearestScene(hand.Transform.T, nil, Menu.SafeSelection and Input.Camera.Transform.T)

	if nearestScene ~= nil then
		function gotoAction(hand)
			local gotoPage = {}
			local netName = GetObjectBaseName(nearestScene.NetName)
			local templateName = nearestScene.TemplateName
			local parentFilePath = WorldFilePath

			if nearestScene.Parent ~= "" then
				local parent = NetNameToScene[nearestScene.Parent]
				parentFilePath = GetTemplateFilePath(parent.TemplateName)
			end

			AddEntry(gotoPage, string.format("Instance:\n\"%s\"", netName), function (hand)
				GoToInstance(parentFilePath, netName)
				Utils.ChangeState(hand, hand.State.ReturnState)
			end)

			local templateAction = nil

			if templateName ~= nil then
				function templateAction(hand)
					GoToTemplate(templateName)
					Utils.ChangeState(hand, hand.State.ReturnState)
				end
			end

			AddEntry(gotoPage, "Template", templateAction)
			Utils.ChangeState(hand, Menu.Disk, hand.State.ReturnState, gotoPage)
		end
	end

	local selection = World.GetSelection()

	if #selection > 1 or nearestScene ~= nil and nearestScene.Links ~= nil then
		function prefabAction(hand)
			local createAction, editAction = nil

			if #selection > 1 then
				function createAction(hand)
					World.CreatePrefab(selection)
					Utils.ChangeState(hand, hand.State.ReturnState)
				end
			end

			if nearestScene ~= nil and nearestScene.Links ~= nil then
				function editAction(hand)
					Command.PushUndo(Command.MakeRestoreSelection())
					World.EditPrefab(nearestScene)
					Utils.ChangeState(hand, hand.State.ReturnState)
				end
			end

			local prefabPage = {}

			AddEntry(prefabPage, "Create Prefab", createAction)
			AddEntry(prefabPage, "Edit Prefab", editAction)
			Utils.ChangeState(hand, Menu.Disk, hand.State.ReturnState, prefabPage)
		end
	end

	if #selection > 0 then
		function duplicateSelectionAction(hand)
			local duplicatedScenes = World.DuplicateScenes(selection)
			local commandList = {
				Command.MakeRestoreSelection(),
				Command.MakeDeleteObject(duplicatedScenes)
			}

			Command.PushUndo(Command.MakeMultiCommands(commandList))
			World.ClearSelection()
			World.AddToSelection(duplicatedScenes)
			Utils.ChangeState(hand, hand.State.ReturnState)
		end
	end

	PageEditSelection = {}

	AddEntry(PageEditSelection, "Duplicate", duplicateSelectionAction)
	AddEntry(PageEditSelection, "Go To", gotoAction)
	AddEntry(PageEditSelection, "Optimize", function (hand)
		Command.RecenterWorld()
	end)
	AddEntry(page, "Prefab", prefabAction)
	Utils.ChangeState(hand, Menu.Disk, returnState, page)
end

return Menu
