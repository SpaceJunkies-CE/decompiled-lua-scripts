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
local Render = IncludeLib("RENDER")
local Input = IncludeLib("INPUT")

local function Get(value)
	if type(value) == "function" then
		return value()
	else
		return value
	end
end

local function ParseId(textId)
	local tokenStart, tokenEnd = string.find(textId, "##")

	if tokenEnd ~= nil then
		return string.sub(textId, 1, tokenStart - 1), string.sub(textId, tokenEnd + 1)
	end

	return textId, textId
end

local function GetState(uiContext, id)
	local state = uiContext.States[id]

	if state == nil then
		state = {}
		uiContext.States[id] = state
	end

	return state
end

local function GetTransform(uiContext, coords, depth, scale)
	depth = depth or 0
	scale = scale or Vector2(1, 1)
	local transform = Utils.TranslateMatrixLocal(uiContext.Transform, Vector4(coords.x, depth, -coords.y))

	return _FFILocalFuncs[118](transform, Vector4(scale.x, 1, scale.y))
end

local function GetCursorTransform(uiContext, offset, depth, scale)
	offset = offset or Vector2()
	local cursor = uiContext.Layout.Cursor + offset

	return GetTransform(uiContext, cursor, depth, scale)
end

local function PushLayout(uiContext, layout)
	layout.Parent = uiContext.Layout
	layout.MaxCoords = layout.StartCoords:Clone()
	layout.DrawCoordsMin = Vector2(math.max(uiContext.Layout.DrawCoordsMin.x, layout.StartCoords.x), math.max(uiContext.Layout.DrawCoordsMin.y, layout.StartCoords.y))
	layout.DrawCoordsMax = Vector2(math.min(uiContext.Layout.DrawCoordsMax.x, layout.EndCoords.x), math.min(uiContext.Layout.DrawCoordsMax.y, layout.EndCoords.y))
	uiContext.Layout = layout
end

local function ComputeEndCoords(startCoords, fillCoords, childSize)
	childSize = childSize or Vector2()
	local endCoords = fillCoords:Clone()

	if childSize.x > 0 then
		endCoords.x = startCoords.x + childSize.x
	elseif childSize.x < 0 then
		endCoords.x = fillCoords.x + childSize.x
	end

	if childSize.y > 0 then
		endCoords.y = startCoords.y + childSize.y
	elseif childSize.y < 0 then
		endCoords.y = fillCoords.y + childSize.y
	end

	return endCoords
end

local function TestButtonBehaviour(uiContext, id, minCoords, maxCoords, testDrag)
	local clicked, hovered = nil
	uiContext.Inputs.AltClicked = false

	for _, cursor in ipairs(uiContext.Inputs.Cursors) do
		if (cursor.ControlId == nil or cursor.ControlId == id) and minCoords.x <= cursor.Coords.x and cursor.Coords.x <= maxCoords.x and minCoords.y <= cursor.Coords.y and cursor.Coords.y <= maxCoords.y then
			hovered = cursor.Coords:Clone()

			if cursor.Clicked then
				clicked = cursor.Index
			end

			if cursor.AltClicked then
				uiContext.Inputs.AltClicked = true
			end
		end
	end

	return clicked, hovered
end

local function CaptureCursor(uiContext, id, cursorIndex)
	uiContext.Inputs.CapturedCursors[cursorIndex] = id
end

local function GetCapturedCursor(uiContext, id)
	for _, cursor in ipairs(uiContext.Inputs.Cursors) do
		if cursor.ControlId == id then
			return cursor
		end
	end

	return nil
end

local function GetStyle(uiContext, keepStyle)
	local style = uiContext.NextItemStyle or uiContext.Style

	if not keepStyle then
		uiContext.NextItemStyle = nil
	end

	return style
end

local function PushLayoutFlowV(uiContext, id, size)
	local startCoords = uiContext.Layout.Cursor:Clone()
	local endCoords = ComputeEndCoords(startCoords, uiContext.Layout.MaxItemCoords, size)
	endCoords.x = endCoords.x - 1
	local endLayout = nil

	if id ~= nil then
		local state = GetState(uiContext, id)
		local scroll = state.Scroll or 0
		startCoords.y = startCoords.y - scroll

		function endLayout(layout)
			local style = GetStyle(uiContext, true)
			local scrollX = endCoords.x
			local scrollbarStart = Vector2(scrollX, layout.DrawCoordsMin.y)
			local displayHeight = layout.DrawCoordsMax.y - layout.DrawCoordsMin.y
			local layoutHeight = layout.MaxCoords.y - layout.StartCoords.y
			local scrollbarEnd = Vector2(endCoords.x + 1, layout.DrawCoordsMax.y)

			if displayHeight < layoutHeight then
				local handleSize = displayHeight * displayHeight / layoutHeight
				local cursorIndex, cursorCoord = nil
				local capturedCursor = GetCapturedCursor(uiContext, id)

				if capturedCursor and capturedCursor.Pressed then
					cursorIndex = capturedCursor.Index
					cursorCoord = capturedCursor.Coords
				else
					cursorIndex, cursorCoord = TestButtonBehaviour(uiContext, id, scrollbarStart, scrollbarEnd)
				end

				if cursorIndex then
					CaptureCursor(uiContext, id, cursorIndex)

					local ratio = (cursorCoord.y - handleSize * 0.5 - scrollbarStart.y) / displayHeight
					scroll = ratio * layoutHeight
				end

				local handleColor = Vector4(0.8, 0.8, 0.8, 1)

				if cursorCoord then
					handleColor = style.SelectionColor
				end

				scroll = math.max(0, math.min(scroll, layoutHeight - displayHeight))
				state.Scroll = scroll
				local handlePos = displayHeight * scroll / layoutHeight
				local scrollbarTransform = GetTransform(uiContext, scrollbarStart, 0)

				Render.DrawUIQuad(scrollbarTransform, Vector2(1, displayHeight), Vector4(0.2, 0.2, 0.2, 1), 0.3)

				local handleTransform = GetTransform(uiContext, Vector2(scrollX, handlePos), -0.25)

				Render.DrawUIQuad(handleTransform, Vector2(1, handleSize), handleColor, 0.3, Vector4(0.2, 0.2, 0.2, 1), 0.2)
			else
				state.Scroll = 0
			end

			layout.MaxCoords = scrollbarEnd
		end
	end

	PushLayout(uiContext, {
		StartCoords = startCoords:Clone(),
		EndCoords = endCoords:Clone(),
		Cursor = startCoords:Clone(),
		MaxItemCoords = endCoords:Clone(),
		FillCoords = Vector2(startCoords.x, endCoords.y),
		MoveCursor = function (layout, itemSize)
			layout.Cursor.y = layout.Cursor.y + itemSize.y
			layout.FillCoords.x = math.max(layout.FillCoords.x, layout.StartCoords.x + itemSize.x)
		end,
		EndLayout = endLayout
	})
end

local function PushLayoutFlowH(uiContext, size)
	local startCoords = uiContext.Layout.Cursor
	local endCoords = ComputeEndCoords(startCoords, uiContext.Layout.MaxItemCoords, size)

	PushLayout(uiContext, {
		StartCoords = startCoords:Clone(),
		EndCoords = endCoords:Clone(),
		Cursor = startCoords:Clone(),
		MaxItemCoords = endCoords:Clone(),
		FillCoords = Vector2(endCoords.x, startCoords.y),
		MoveCursor = function (layout, itemSize)
			layout.Cursor.x = layout.Cursor.x + itemSize.x
			layout.FillCoords.y = math.max(layout.FillCoords.y, layout.StartCoords.x + itemSize.y)
		end
	})
end

local function NextItem(uiContext, itemSize)
	local layout = uiContext.Layout
	local itemMaxCoords = layout.Cursor + itemSize
	layout.MaxCoords.x = math.max(layout.MaxCoords.x, itemMaxCoords.x)
	layout.MaxCoords.y = math.max(layout.MaxCoords.y, itemMaxCoords.y)

	layout:MoveCursor(itemSize)
end

local function PopLayout(uiContext)
	if uiContext.Layout.Parent == nil then
		_EngineFuncs[351]("[Editor] Trying to pop an empty layout stack")

		return
	end

	if uiContext.Layout.EndLayout then
		uiContext.Layout:EndLayout()
	end

	local layoutSize = uiContext.Layout.MaxCoords - uiContext.Layout.Parent.Cursor
	uiContext.Layout = uiContext.Layout.Parent

	if uiContext.Layout.Parent ~= nil then
		NextItem(uiContext, layoutSize)
	end
end

local function PushLayoutColumns(uiContext)
	local columns = uiContext.Columns
	local startCoords = uiContext.Layout.Cursor
	local endCoords = columns.EndCoords

	PushLayout(uiContext, {
		Column = 1,
		StartCoords = startCoords:Clone(),
		EndCoords = endCoords,
		Cursor = startCoords:Clone(),
		MaxItemCoords = Vector2(startCoords.x + columns.Size[1], endCoords.y),
		FillCoords = Vector2(startCoords.x + columns.Size[1], startCoords.y),
		MoveCursor = function (layout, itemSize)
			layout.Column = layout.Column + 1
			layout.Cursor.x = layout.MaxItemCoords.x
			layout.Cursor.y = layout.StartCoords.y
			layout.MaxItemCoords.x = layout.MaxItemCoords.x + (columns.Size[layout.Column] or 0)
			layout.FillCoords.x = layout.MaxItemCoords.x
			layout.FillCoords.y = math.max(layout.FillCoords.y, layout.StartCoords.y + itemSize.y)
		end
	})
end

local function BeginColumns(uiContext, columnsSize, size)
	local startCoords = uiContext.Layout.Cursor
	local endCoords = ComputeEndCoords(startCoords, uiContext.Layout.MaxItemCoords, size)
	local relSizeSum = 0
	local absSizeSum = 0

	for _, size in ipairs(columnsSize) do
		if size < 0 then
			relSizeSum = relSizeSum - size
		else
			absSizeSum = absSizeSum + size
		end
	end

	local remainingSize = math.max(endCoords.x - startCoords.x - absSizeSum, 0)
	local absColumnsSize = {}

	for i, size in ipairs(columnsSize) do
		if size < 0 then
			absColumnsSize[i] = remainingSize * -size / relSizeSum
		else
			absColumnsSize[i] = size
		end
	end

	uiContext.Columns = {
		RowIndex = 0,
		Parent = uiContext.Columns,
		Size = absColumnsSize,
		EndCoords = endCoords
	}
end

local function EndColumns(uiContext)
	PopLayout(uiContext)

	uiContext.Columns = uiContext.Columns.Parent
end

local function NewRow(uiContext)
	if uiContext.Columns.RowIndex ~= 0 then
		PopLayout(uiContext)
	end

	uiContext.Columns.RowIndex = uiContext.Columns.RowIndex + 1

	PushLayoutColumns(uiContext)
end

local function Begin(uiContext, transform, size)
	uiContext.Inputs.CapturedCursors = {}
	uiContext.Transform = Utils.TranslateMatrixLocal(transform, Vector4(uiContext.Margin, 0, -uiContext.Margin))
	local endCoords = Vector2(math.max(size.x - 2 * uiContext.Margin, 0), math.max(size.y - 2 * uiContext.Margin, 0))
	uiContext.Layout = {
		StartCoords = Vector2(),
		EndCoords = endCoords:Clone(),
		Cursor = Vector2(),
		MaxItemCoords = endCoords:Clone(),
		DrawCoordsMin = Vector2(),
		DrawCoordsMax = endCoords:Clone()
	}
	uiContext.Indent = 0

	PushLayoutFlowV(uiContext)

	if false then
		local sizeX = math.floor(endCoords.x)
		local sizeY = math.floor(endCoords.y)

		for i = 0, sizeX do
			if i <= sizeY then
				local transform = GetCursorTransform(uiContext, Vector2(0, i))

				Render.DrawLine(transform.T, transform.T + transform.I * endCoords.x, 0.05, Vector4(0, 0, 0, 1), Vector4(0, 0, 0, 1))
			end

			local transform = GetCursorTransform(uiContext, Vector2(i, 0))

			Render.DrawLine(transform.T, transform.T - transform.K * endCoords.y, 0.05, Vector4(0, 0, 0, 1), Vector4(0, 0, 0, 1))
		end
	end
end

local function End(uiContext)
	PopLayout(uiContext)

	if uiContext.Layout.Parent ~= nil then
		_EngineFuncs[351]("[Editor] One or more layout have not been correctly unstacked")
	end

	if false then
		for _, cursor in ipairs(uiContext.Inputs.Cursors) do
			local transform = GetCursorTransform(uiContext, cursor.coords, -0.2)

			RenderDebugMatrix(transform)
		end
	end

	uiContext.Inputs.Cursors = {}
end

local function GetNextStyle(uiContext)
	if uiContext.NextItemStyle == nil then
		uiContext.NextItemStyle = {
			BackgroundColor = uiContext.Style.BackgroundColor,
			BorderColor = uiContext.Style.BorderColor,
			SelectionColor = uiContext.Style.SelectionColor,
			FontColor = uiContext.Style.FontColor,
			FontSize = uiContext.Style.FontSize
		}
	end

	return uiContext.NextItemStyle
end

local function SetNextItemFontColor(uiContext, color)
	local style = GetNextStyle(uiContext)
	style.FontColor = color
end

local function SetNextItemFontSize(uiContext, size)
	local style = GetNextStyle(uiContext)
	style.FontSize = size
end

local function SetNextItemDefaultCollapsed(uiContext, collapsed)
	local style = GetNextStyle(uiContext)
	style.DefaultCollapsed = collapsed
end

local function Pulse(uiContext, minValue, maxValue, Freq)
	local ratio = math.sin(_CScript.S09231836102136961342571202349857039() * 0.002 * math.pi) * 0.5 + 0.5

	return minValue + (maxValue - minValue) * ratio
end

local function ComputeControlSize(uiContext, size)
	local startCoords = uiContext.Layout.Cursor
	local endCoords = ComputeEndCoords(startCoords, uiContext.Layout.FillCoords, size)

	return endCoords - startCoords
end

local function IsInDrawRect(uiContext, itemSize)
	local itemStartCoords = uiContext.Layout.Cursor
	local itemEndCoords = itemStartCoords + itemSize
	local rectStartCoords = uiContext.Layout.DrawCoordsMin
	local rectEndCoords = uiContext.Layout.DrawCoordsMax

	return itemStartCoords.x <= rectEndCoords.x and rectStartCoords.x <= itemEndCoords.x and itemStartCoords.y <= rectEndCoords.y and rectStartCoords.y <= itemEndCoords.y
end

local function Spacing(uiContext, size, count)
	local itemSize = ComputeControlSize(uiContext, size)

	for _ = 1, count or 1 do
		NextItem(uiContext, itemSize)
	end
end

local function Text(uiContext, text)
	local style = GetStyle(uiContext)
	local scale = style.FontSize * Render.GetFontNorm()
	local textSize = Render.GetTextSize(text) * scale
	local itemSize = Vector2(textSize.x, style.FontSize)

	if IsInDrawRect(uiContext, itemSize) then
		local textTransform = GetCursorTransform(uiContext, Vector2(0, style.FontSize), 0, Vector2(scale, scale))

		Render.DrawText(textTransform, text, style.FontColor, 2, bit.bor(4194304, 8388608))
	end

	NextItem(uiContext, itemSize)
end

local function Button(uiContext, size, text)
	local style = GetStyle(uiContext)
	local padding = Vector2(uiContext.ButtonPadding, uiContext.ButtonPadding)
	local itemSize = ComputeControlSize(uiContext, size)
	local clicked = false
	local hovered = false

	if IsInDrawRect(uiContext, itemSize) then
		local buttonSize = itemSize - padding * 2
		clicked, hovered = TestButtonBehaviour(uiContext, nil, uiContext.Layout.Cursor, uiContext.Layout.Cursor + itemSize)
		local depth = -0.25
		local color = style.BackgroundColor

		if hovered then
			depth = depth + Pulse(uiContext, 0, -1, 0.5)
			color = style.SelectionColor
		end

		local buttonTransform = GetCursorTransform(uiContext, padding, depth)

		Render.DrawUIQuad(buttonTransform, buttonSize, color, uiContext.ButtonRadius, style.BorderColor, uiContext.ButtonBorder)

		if text then
			if type(text) == "string" then
				local textSize = math.min(buttonSize.y - 2 * uiContext.ButtonMargin, style.FontSize)
				local scale = textSize * Render.GetFontNorm()
				local textTransform = GetCursorTransform(uiContext, Vector2(itemSize.x * 0.5, (itemSize.y + textSize) * 0.5), depth - 0.01, Vector2(scale, scale))

				Render.DrawText(textTransform, text, style.FontColor, 1, bit.bor(4194304, 8388608))
			else
				local iconTransform = GetCursorTransform(uiContext, itemSize * 0.5, depth - 0.01)

				Render.DrawUITexture(iconTransform, text, style.FontColor)
			end
		end
	end

	NextItem(uiContext, itemSize)

	return clicked, hovered
end

local function TreeSpacing(uiContext)
	uiContext.Layout.Cursor.x = uiContext.Layout.Cursor.x + uiContext.Indent
end

local function TreeNode(uiContext, textId)
	local text, id = ParseId(textId)
	local state = GetState(uiContext, id)
	local style = GetStyle(uiContext)
	local startCoords = uiContext.Layout.Cursor:Clone()
	local endCoords = Vector2(uiContext.Layout.MaxItemCoords.x, startCoords.y + style.FontSize)
	local collapsed = state.collapsed

	if collapsed == nil then
		collapsed = style.DefaultCollapsed
	end

	local scale = style.FontSize * Render.GetFontNorm()
	local textSize = Render.GetTextSize(text) * scale
	local itemSize = Vector2(textSize.x, style.FontSize)

	uiContext:TreeSpacing()

	if IsInDrawRect(uiContext, itemSize) then
		local clicked, hovered = TestButtonBehaviour(uiContext, id, uiContext.Layout.Cursor, uiContext.Layout.Cursor + itemSize)

		if clicked then
			collapsed = not collapsed
		end

		local fontColor = style.FontColor

		if hovered then
			fontColor = style.SelectionColor
		end

		local textTransform = GetCursorTransform(uiContext, Vector2(0, style.FontSize), 0, Vector2(scale, scale))

		Render.DrawText(textTransform, text, fontColor, 2, bit.bor(4194304, 8388608))
	end

	NextItem(uiContext, itemSize)

	if not collapsed then
		uiContext.Indent = uiContext.Indent + 2
	end

	state.collapsed = collapsed

	return not collapsed
end

local function PopTreeNode(uiContext)
	uiContext.Indent = uiContext.Indent - 2
end

local function ProcessInputCursor(uiContext, hand, cursor, onlyIfCaptured)
	if not onlyIfCaptured or uiContext.Inputs.CapturedCursors[hand.Index] ~= nil then
		local cursor = {
			Index = hand.Index,
			Coords = cursor - Vector2(uiContext.Margin, uiContext.Margin),
			Clicked = Input.IsButtonJustPressed(hand, 8),
			Pressed = Input.IsButtonPressed(hand, 8),
			AltClicked = Input.IsButtonJustPressed(hand, 4),
			ControlId = uiContext.Inputs.CapturedCursors[hand.Index]
		}

		table.insert(uiContext.Inputs.Cursors, cursor)

		return true
	end

	return false
end

local function IsAltClicked(uiContext)
	return uiContext.Inputs.AltClicked
end

local function CreateContext()
	local uiContext = {
		Margin = 1,
		ButtonRadius = 0.25,
		Indent = 0,
		ButtonBorder = 0.15,
		ButtonPadding = 0.05,
		ButtonMargin = 0.25,
		Style = {
			FontSize = 2,
			DefaultCollapsed = true,
			BackgroundColor = Vector4(0.8, 0.8, 0.8, 1),
			BorderColor = Vector4(0.2, 0.2, 0.2, 1),
			SelectionColor = Vector4(1, 0.725, 0.215, 1),
			FontColor = Vector4(0, 0, 0, 1)
		},
		Inputs = {
			AltClicked = false,
			CapturedCursors = {},
			Cursors = {}
		},
		States = {},
		Begin = Begin,
		End = End,
		PushLayoutFlowV = PushLayoutFlowV,
		PushLayoutFlowH = PushLayoutFlowH,
		PopLayout = PopLayout,
		BeginColumns = BeginColumns,
		EndColumns = EndColumns,
		NewRow = NewRow,
		SetNextItemFontColor = SetNextItemFontColor,
		SetNextItemFontSize = SetNextItemFontSize,
		SetNextItemDefaultCollapsed = SetNextItemDefaultCollapsed,
		Pulse = Pulse,
		Spacing = Spacing,
		Text = Text,
		Button = Button,
		TreeSpacing = TreeSpacing,
		TreeNode = TreeNode,
		PopTreeNode = PopTreeNode,
		ProcessInputCursor = ProcessInputCursor,
		IsAltClicked = IsAltClicked
	}

	return uiContext
end

return {
	CreateContext = CreateContext
}
