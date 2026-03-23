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

function NewWidgetMenuInstance(menuData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	menuData = menuData or {}
	self.WidgetType = "Menu"
	self.WidgetData = menuData
	self.WidgetBinding = NewWidgetBinding(self, menuData.Label)

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride or menuData.IsVisible, alphaOverride or menuData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(menuData.LocalPosition, menuData.LocalAngle, menuData.LocalScale, isVisibleOverride or menuData.IsVisible, alphaOverride or menuData.Alpha)
	end

	if menuData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, menuData.TweensData)
	end

	self.WidgetBinding.AddSubWidgetsData(menuData.SubWidgets)

	self.IsHorizontalLayout = menuData.IsHorizontalLayout or false
	self.UseHorizontalPositionAsAngle = menuData.UseHorizontalPositionAsAngle or false
	self.UseVerticalPositionAsAngle = menuData.UseVerticalPositionAsAngle or false
	self.AreItemsOrientedByColAngle = menuData.AreItemsOrientedByColAngle or false
	self.AreItemsOrientedByRowAngle = menuData.AreItemsOrientedByRowAngle or false
	self.SnapOnScrolling = menuData.SnapOnScrolling or false
	self.CanScrollLoop = menuData.CanScrollLoop or false
	self.PadScrollSpeed = menuData.PadScrollSpeed or math.pi
	self.CanToggleItem = menuData.CanToggleItem or false
	self.ItemsOffset = menuData.ItemsOffset or Vector4()
	self.ColOffset = menuData.ColOffset or 0
	self.RowOffset = menuData.RowOffset or 0
	self.ColSpacing = menuData.ColSpacing or 0
	self.RowSpacing = menuData.RowSpacing or 0
	self.HeadReferentialOffset = menuData.HeadReferentialOffset or 0
	self.HalfVerticalVisibleRange = ((menuData.RowCount or 1) - 1) * self.RowSpacing * 0.5
	self.TopExtraVisibleRange = (menuData.ExtraTopRowCount or 0) * self.RowSpacing
	self.BottomExtraVisibleRange = (menuData.ExtraBottomRowCount or 0) * self.RowSpacing
	self.MinRowCountToLoop = (menuData.RowCount or 0) + (menuData.ExtraTopRowCount or 0) + (menuData.ExtraBottomRowCount or 0)
	self.HalfHorizontalVisibleRange = ((menuData.ColCount or 1) - 1) * self.ColSpacing * 0.5
	self.LeftExtraVisibleRange = (menuData.ExtraLeftColCount or 0) * self.ColSpacing
	self.RightExtraVisibleRange = (menuData.ExtraRightColCount or 0) * self.ColSpacing
	self.MinColCountToLoop = (menuData.ColCount or 0) + (menuData.ExtraLeftColCount or 0) + (menuData.ExtraRightColCount or 0)
	self.ExtraTopBlendRange = menuData.ExtraTopBlendRange or self.TopExtraVisibleRange
	self.ExtraBottomBlendRange = menuData.ExtraBottomBlendRange or self.BottomExtraVisibleRange
	self.ExtraLeftBlendRange = menuData.ExtraLeftBlendRange or self.LeftExtraVisibleRange
	self.ExtraRightBlendRange = menuData.ExtraRightBlendRange or self.RightExtraVisibleRange
	self.MainItemRowOrColOffset = menuData.MainItemRowOrColOffset
	self.ItemTriggerZoneLeftBottomBack = menuData.ItemTriggerZoneLeftBottomBack
	self.ItemTriggerZoneRightTopFront = menuData.ItemTriggerZoneRightTopFront
	self.TriggerZoneHysteresisTolerence = menuData.TriggerZoneHysteresisTolerence
	self.ItemPointerOverBlendInDuration = 0.08
	self.ItemPointerOverBlendOutDuration = 0.08
	self.ScrollingTransitionIntroDuration = 0.1
	self.ScrollingTransitionOutroDuration = 0.1
	self.ScrollingTransitionRadiusScale = menuData.ScrollingTransitionRadiusScale or 0.08
	self.ScrollingTransitionItemsOffset = menuData.ScrollingTransitionItemsOffset or Vector4()
	self.ScrollingItems = {}
	self.ScrollingHorizontalPosition = 0
	self.ScrollingVerticalPosition = 0
	self.ScrollingHorizontalPreviousPosition = 0
	self.ScrollingVerticalPreviousPosition = 0
	self.ScrollingSpeed = 0
	self.IsVerticalScrolling = false
	self.VerticalScrollingAmount = 0
	self.VerticalDragScrolling = NewDragScrolling(self.UseVerticalPositionAsAngle)
	self.IsHorizontalScrolling = false
	self.HorizontalScrollingAmount = 0
	self.HorizontalDragScrolling = NewDragScrolling(self.UseHorizontalPositionAsAngle)
	self.PointedItemInstances = {}
	self.SelectedItemInstances = {}
	self.MaxRowIndex = 0
	self.MaxColIndex = 0
	self.IsScrolling = false
	self.ScrollingTransitionCursor = 0
	self.ScrollingTransitionScaling = 1
	self.ScrollingTransitionOffset = Vector4()
	self.SpawnedItemsCount = 0
	self.IsItemsMatrixDirty = false
	self.IsAnItemsAddedThisFrame = false
	self.IsJustCreated = false
	self.SndID = nil
	self.IsControlEnabled = false
	self.CurrentControlledSubMenuInstance = nil
	self.PadInputWorkTable = {}
	self.ObjectToGrabUserBySide = {}
	self.UseMinimumSpawningRange = false
	self.StaticItems = {}
	self.ScrollBarWidgets = {}
	self.MenuWidgets = {}

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:MenuCreate")

		self.SndID = _CScript.S089407029592557573503077023498570398("WidgetMenu" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID)

		_CScript.S09070326096332005113306202349857039842514(self.SndID, this.Matrix.T, this.Matrix.K)

		if self.WidgetData.ItemsList then
			self.AddItemsData(self.WidgetData.ItemsList)
		end

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()

		self.IsJustCreated = true

		self.WidgetBinding.Create()
		self.WidgetBinding.GetSubWidgetsByType("ScrollBar", self.ScrollBarWidgets)
		self.WidgetBinding.GetSubWidgetsByType("Menu", self.MenuWidgets)
		self.AddStaticItems()
	end

	function self.Destroy()
		if self.ObjectToGrabUserBySide[1] then
			_EngineFuncs[356](self.ObjectToGrabUserBySide[1], "SetCurrentObjectToGrab", 1, nil)
		end

		if self.ObjectToGrabUserBySide[2] then
			_EngineFuncs[356](self.ObjectToGrabUserBySide[2], "SetCurrentObjectToGrab", 2, nil)
		end

		for _, v in pairs(self.ScrollingItems) do
			if not v.WidgetBinding.ParentWidget and v.WidgetBinding.IsCreated then
				v.Destroy()
			end
		end

		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:MenuDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		self.ScrollingItems = {}

		_CScript.S0912000056649646670339030234985703984251(self.SndID)
		_CScript.S089514360032763546075073023498570398(self.SndID)

		self.SndID = nil

		_CScript.S0739085425373811416208320234985()
	end

	function self.AddItemsData(itemsDataList)
		for _, v in ipairs(itemsDataList) do
			self.AddItemData(v)
		end
	end

	function self.AddItemData(widgetData, itemLabelSuffix)
		local widgetInstance = WIDGET_FactoryWidget(widgetData)

		return self.AddItem(widgetInstance, itemLabelSuffix)
	end

	function self.AddItems(itemsList)
		for _, v in ipairs(itemsList) do
			self.AddItem(v)
		end
	end

	function self.AddItemFromPattern(itemPatternName, itemLabelSuffix)
		local itemPatternData = self.WidgetData.ItemPatternsWidgetData and self.WidgetData.ItemPatternsWidgetData[itemPatternName] or nil

		if itemPatternData then
			local itemWidgetInstance = self.AddItemData(itemPatternData.WidgetData, itemLabelSuffix)

			return itemWidgetInstance
		end

		return nil
	end

	function self.AddItem(widgetInstance, itemLabelSuffix)
		local colOffset = self.ColSpacing
		local leftPosition = -self.HalfHorizontalVisibleRange
		local topPosition = self.HalfVerticalVisibleRange
		local itemIndex = #self.ScrollingItems + 1
		local colIndex, rowIndex = nil

		if self.IsHorizontalLayout then
			rowIndex = (itemIndex - 1) % self.WidgetData.RowCount
			colIndex = math.floor((itemIndex - 1) / self.WidgetData.RowCount)
		else
			colIndex = (itemIndex - 1) % self.WidgetData.ColCount
			rowIndex = math.floor((itemIndex - 1) / self.WidgetData.ColCount)
		end

		self.MaxRowIndex = math.max(self.MaxRowIndex, rowIndex)
		self.MaxColIndex = math.max(self.MaxColIndex, colIndex)
		local colPosition = leftPosition + colOffset * colIndex
		local rowPosition = topPosition + rowIndex * -self.RowSpacing
		widgetInstance = widgetInstance or NewWidgetItemInstance()
		local itemInstance = nil

		if widgetInstance.WidgetType == "Item" then
			itemInstance = widgetInstance
			itemInstance.ItemIndex = itemIndex
			itemInstance.ColPosition = colPosition
			itemInstance.RowPosition = rowPosition

			if self.ItemTriggerZoneLeftBottomBack then
				itemInstance.TriggerZoneLeftBottomBack = self.ItemTriggerZoneLeftBottomBack
			end

			if self.ItemTriggerZoneRightTopFront then
				itemInstance.TriggerZoneRightTopFront = self.ItemTriggerZoneRightTopFront
			end

			if self.TriggerZoneHysteresisTolerence then
				itemInstance.TriggerZoneHysteresisTolerence = self.TriggerZoneHysteresisTolerence
			end

			if self.ItemPointerOverBlendInDuration then
				itemInstance.PointerOverBlendInDuration = self.ItemPointerOverBlendInDuration
			end

			if self.ItemPointerOverBlendOutDuration then
				itemInstance.PointerOverBlendOutDuration = self.ItemPointerOverBlendOutDuration
			end
		else
			itemInstance = NewWidgetItemInstance()
			itemInstance.ItemIndex = itemIndex
			itemInstance.ColPosition = colPosition
			itemInstance.RowPosition = rowPosition

			if self.ItemTriggerZoneLeftBottomBack then
				itemInstance.TriggerZoneLeftBottomBack = self.ItemTriggerZoneLeftBottomBack
			end

			if self.ItemTriggerZoneRightTopFront then
				itemInstance.TriggerZoneRightTopFront = self.ItemTriggerZoneRightTopFront
			end

			if self.TriggerZoneHysteresisTolerence then
				itemInstance.TriggerZoneHysteresisTolerence = self.TriggerZoneHysteresisTolerence
			end

			if self.ItemPointerOverBlendInDuration then
				itemInstance.PointerOverBlendInDuration = self.ItemPointerOverBlendInDuration
			end

			if self.ItemPointerOverBlendOutDuration then
				itemInstance.PointerOverBlendOutDuration = self.ItemPointerOverBlendOutDuration
			end

			itemInstance.WidgetBinding.AddSubWidget(widgetInstance)
		end

		if itemLabelSuffix then
			itemInstance.WidgetBinding.Label = itemInstance.WidgetBinding.Label .. itemLabelSuffix
		end

		self.WidgetBinding.AddSubWidget(itemInstance)

		if itemInstance.IsSpawned then
			self.SpawnedItemsCount = self.SpawnedItemsCount + 1
		end

		self.HideItem(itemInstance)
		self.UnspawnItem(itemInstance)
		table.insert(self.ScrollingItems, itemInstance)

		self.IsAnItemsAddedThisFrame = true

		return itemInstance
	end

	function self.ClearItems()
		for _, v in pairs(self.ScrollingItems) do
			if v.WidgetBinding.ParentWidget then
				self.UnspawnItem(v)
				self.WidgetBinding.RemoveSubWidget(v)
			elseif v.WidgetBinding.IsCreated then
				v.Destroy()
			end
		end

		self.MaxRowIndex = 0
		self.MaxColIndex = 0
		self.ScrollingItems = {}
		self.ScrollingHorizontalPosition = 0
		self.ScrollingVerticalPosition = 0
		self.ScrollingHorizontalPreviousPosition = 0
		self.ScrollingVerticalPreviousPosition = 0
		self.ScrollingSpeed = 0
	end

	function self.AddStaticItems()
		if #self.StaticItems == 0 then
			local itemWidgets = {}

			self.WidgetBinding.GetSubWidgetsByType("Item", itemWidgets)

			for _, v in pairs(itemWidgets) do
				if v.ItemIndex == nil then
					table.insert(self.StaticItems, v)
				end
			end
		end
	end

	function self.IsItemNeededToLoopProperly()
		if not self.CanScrollLoop then
			return false
		end

		if self.IsHorizontalLayout then
			return self.MaxColIndex + 1 < self.MinColCountToLoop
		end

		return self.MaxRowIndex + 1 < self.MinRowCountToLoop
	end

	function self.SpawnItem(itemInstance)
		if not itemInstance.WidgetBinding.ParentWidget then
			self.WidgetBinding.AddSubWidget(itemInstance)

			if not itemInstance.IsSpawned then
				itemInstance.Spawn()

				self.SpawnedItemsCount = self.SpawnedItemsCount + 1
			end
		end
	end

	function self.UnspawnItem(itemInstance)
		if itemInstance.WidgetBinding.ParentWidget then
			if itemInstance.IsSpawned then
				itemInstance.Unspawn()

				for key, value in ipairs(self.SelectedItemInstances) do
					if itemInstance == value then
						self.SelectItemInstance(key, nil)
					end
				end

				for key, value in ipairs(self.PointedItemInstances) do
					if itemInstance == value then
						if self.ObjectToGrabUserBySide[key] then
							_EngineFuncs[356](self.ObjectToGrabUserBySide[key], "SetCurrentObjectToGrab", key, nil)
						end

						self.SetPointedItemInstance(key, nil)
					end
				end

				self.SpawnedItemsCount = self.SpawnedItemsCount - 1
			end

			self.WidgetBinding.RemoveSubWidget(itemInstance, true)
		end
	end

	function self.ShowItem(itemInstance)
		local blendToExtraVisbleRange = self.ComputeBlendToExtraVisibleRange(itemInstance)

		itemInstance.SetBlendToExtraVisibleRange(blendToExtraVisbleRange)
		self.ComputeItemLocalMatrix(itemInstance, self.ScrollingHorizontalPosition, self.ScrollingVerticalPosition)

		itemInstance.WidgetBinding.LocalIsVisible = true
	end

	function self.HideItem(itemInstance)
		itemInstance.SetBlendToExtraVisibleRange(-1)

		itemInstance.WidgetBinding.LocalMatrix = Matrix()
		itemInstance.WidgetBinding.LocalIsVisible = false
	end

	function self.IsReady()
		return self.WidgetBinding.AreSubWidgetsReady()
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:MenuUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		if self.IsJustCreated then
			if self.WidgetBinding.ParentWidget == nil or self.WidgetBinding.ParentWidget.WidgetType ~= "Menu" and self.WidgetBinding.ParentWidget.WidgetType ~= "Tab" then
				self.SetIsControlEnabled(true)
			end

			self.IsJustCreated = false
		else
			_CScript.S07370095462542705278295602349857("Widget:MenuUpdateStateScrollingTransition")

			local isInScrollingTransition = false

			if self.IsScrolling and self.ScrollingTransitionCursor < 1 then
				self.ScrollingTransitionCursor = math.min(self.ScrollingTransitionCursor + dt / self.ScrollingTransitionIntroDuration, 1)
				isInScrollingTransition = true
			elseif not self.IsScrolling and self.ScrollingTransitionCursor > 0 then
				self.ScrollingTransitionCursor = math.max(self.ScrollingTransitionCursor - dt / self.ScrollingTransitionOutroDuration, 0)
				isInScrollingTransition = true
			end

			if isInScrollingTransition then
				self.ScrollingTransitionScaling = EaseInOutCubic(self.ScrollingTransitionCursor, 1, -self.ScrollingTransitionRadiusScale, 1)
				self.ScrollingTransitionOffset = EaseInOutCubic(self.ScrollingTransitionCursor, 0, 1, 1) * self.ScrollingTransitionItemsOffset
				self.IsItemsMatrixDirty = true
			end

			_CScript.S0739085425373811416208320234985()
			_CScript.S07370095462542705278295602349857("Widget:MenuUpdateStateItemsMatrix")

			if self.IsAnItemsAddedThisFrame then
				self.SetScrollingPosition(self.ScrollingHorizontalPosition, self.ScrollingVerticalPosition, true)

				self.IsAnItemsAddedThisFrame = false
			end

			if self.IsItemsMatrixDirty then
				for _, v in pairs(self.ScrollingItems) do
					if v.WidgetBinding.LocalIsVisible then
						self.ComputeItemLocalMatrix(v, self.ScrollingHorizontalPosition, self.ScrollingVerticalPosition)
					end
				end

				self.IsItemsMatrixDirty = false
			end

			_CScript.S0739085425373811416208320234985()
		end

		_CScript.S07370095462542705278295602349857("Widget:MenuUpdateStateScrollingSpeed")

		if dt ~= 0 then
			local horizontalScrollingSpeed = 0
			local verticalScrollingSpeed = 0

			if self.ScrollingHorizontalPreviousPosition ~= self.ScrollingHorizontalPosition then
				horizontalScrollingSpeed = (self.ScrollingHorizontalPosition - self.ScrollingHorizontalPreviousPosition) / dt
				self.ScrollingHorizontalPreviousPosition = self.ScrollingHorizontalPosition
			end

			if self.ScrollingVerticalPreviousPosition ~= self.ScrollingVerticalPosition then
				verticalScrollingSpeed = (self.ScrollingVerticalPosition - self.ScrollingVerticalPreviousPosition) / dt
				self.ScrollingVerticalPreviousPosition = self.ScrollingVerticalPosition
			end

			local scrollingSpeed = verticalScrollingSpeed

			if self.IsHorizontalLayout then
				scrollingSpeed = horizontalScrollingSpeed
			end

			if scrollingSpeed ~= self.ScrollingSpeed then
				if scrollingSpeed ~= 0 and self.ScrollingSpeed == 0 then
					_CScript.S089911207579056319704596023498570(self.SndID, "Play_UI_Menu_Armory_Wheel_Selection")
				elseif scrollingSpeed == 0 and self.ScrollingSpeed ~= 0 then
					_CScript.S089911207579056319704596023498570(self.SndID, "Stop_UI_Menu_Armory_Wheel_Selection")
				end

				local speedRtpc = scrollingSpeed

				if self.IsHorizontalLayout and self.UseHorizontalPositionAsAngle or not self.IsHorizontalLayout and self.UseVerticalPositionAsAngle then
					speedRtpc = scrollingSpeed * 10
				end

				_CScript.S090802837791674067141196023498570398(self.SndID, "RTPC_ArmoryWheel_Speed", speedRtpc)

				self.ScrollingSpeed = scrollingSpeed
			end
		end

		_CScript.S0739085425373811416208320234985()
		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.UpdateMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:MenuUpdateMatrix")
		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsMatrix()
	end

	function self.ComputeLoopColPosition(colPosition)
		if self.MaxColIndex > 0 then
			local colRange = (self.MaxColIndex + 1) * self.ColSpacing
			colPosition = math.fmod(colPosition, colRange)

			if colPosition > colRange * 0.5 then
				colPosition = colPosition - colRange
			elseif colPosition < colRange * -0.5 then
				colPosition = colPosition + colRange
			end
		end

		return colPosition
	end

	function self.ComputeLoopRowPosition(rowPosition)
		if self.MaxRowIndex > 0 then
			local rowRange = (self.MaxRowIndex + 1) * self.RowSpacing
			rowPosition = math.fmod(rowPosition, rowRange)

			if rowPosition > rowRange * 0.5 then
				rowPosition = rowPosition - rowRange
			elseif rowPosition < rowRange * -0.5 then
				rowPosition = rowPosition + rowRange
			end
		end

		return rowPosition
	end

	function self.ComputeItemLocalMatrix(itemInstance, scrollingHorizontalPosition, scrollingVerticalPosition)
		local rowPosition = itemInstance.RowPosition + scrollingVerticalPosition
		local colPosition = itemInstance.ColPosition + scrollingHorizontalPosition

		if self.CanScrollLoop then
			rowPosition = self.ComputeLoopRowPosition(rowPosition)
			colPosition = self.ComputeLoopColPosition(colPosition)
		end

		local radiusScale = self.ScrollingTransitionScaling
		local triggerZoneOffset = Vector4()
		local offsetX = 0

		if self.UseHorizontalPositionAsAngle then
			if colPosition < -self.HalfHorizontalVisibleRange then
				offsetX = -math.abs(colPosition + self.HalfHorizontalVisibleRange) * self.WidgetData.EllipseRadiusI * radiusScale
				colPosition = -self.HalfHorizontalVisibleRange
				angleRotation = -self.HalfHorizontalVisibleRange
			elseif self.HalfHorizontalVisibleRange < colPosition then
				offsetX = math.abs(colPosition - self.HalfHorizontalVisibleRange) * self.WidgetData.EllipseRadiusI * radiusScale
				colPosition = self.HalfHorizontalVisibleRange
				angleRotation = self.HalfHorizontalVisibleRange
			end

			local triggerZoneOffsetCursor = math.abs(colPosition - self.HeadReferentialOffset) / (math.pi * 0.333)
			triggerZoneOffset.z = -triggerZoneOffsetCursor * 10
		end

		local offsetY = 0

		if self.UseVerticalPositionAsAngle then
			if rowPosition < -self.HalfVerticalVisibleRange then
				offsetY = -math.abs(rowPosition + self.HalfVerticalVisibleRange) * self.WidgetData.EllipseRadiusI * radiusScale
				rowPosition = -self.HalfVerticalVisibleRange
				angleRotation = -self.HalfVerticalVisibleRange
			elseif self.HalfVerticalVisibleRange < rowPosition then
				offsetY = math.abs(rowPosition - self.HalfVerticalVisibleRange) * self.WidgetData.EllipseRadiusI * radiusScale
				rowPosition = self.HalfVerticalVisibleRange
				angleRotation = self.HalfVerticalVisibleRange
			end
		elseif not self.IsHorizontalLayout then
			if rowPosition < -self.HalfVerticalVisibleRange then
				rowPosition = -self.HalfVerticalVisibleRange + (rowPosition + self.HalfVerticalVisibleRange) / self.RowSpacing * self.RowSpacing * 0.1
			elseif self.HalfVerticalVisibleRange < rowPosition then
				rowPosition = self.HalfVerticalVisibleRange + (rowPosition - self.HalfVerticalVisibleRange) / self.RowSpacing * self.RowSpacing * 0.1
			end
		end

		local scale = 1

		if self.IsHorizontalLayout then
			scale = EaseOutCubic(1 - itemInstance.BlendToExtraVisibleRange, 0.1, 0.9, 1)
		end

		rowPosition = rowPosition + self.RowOffset
		colPosition = colPosition + self.ColOffset
		local x = colPosition
		local y = rowPosition
		local z = 0

		if self.UseHorizontalPositionAsAngle then
			x = math.sin(colPosition) * self.WidgetData.EllipseRadiusI * radiusScale
			z = -math.cos(colPosition) * self.WidgetData.EllipseRadiusK * radiusScale
		end

		if self.UseVerticalPositionAsAngle then
			y = math.sin(rowPosition) * self.WidgetData.EllipseRadiusI * radiusScale
			z = -math.cos(rowPosition) * self.WidgetData.EllipseRadiusK * radiusScale
		end

		local localPosition = Vector4(x + offsetX, y + offsetY, z)
		local localMatrix = nil

		if self.UseHorizontalPositionAsAngle and self.AreItemsOrientedByColAngle and self.UseVerticalPositionAsAngle and self.AreItemsOrientedByRowAngle then
			localMatrix = _FFILocalFuncs[125](Vector4(rowPosition, -colPosition))
		elseif self.UseHorizontalPositionAsAngle and self.AreItemsOrientedByColAngle then
			localMatrix = _FFILocalFuncs[125](Vector4(0, -colPosition))
		elseif self.UseVerticalPositionAsAngle and self.AreItemsOrientedByRowAngle then
			localMatrix = _FFILocalFuncs[125](Vector4(rowPosition))
		else
			localMatrix = Matrix()
		end

		localMatrix = localMatrix * scale
		localMatrix.T = localPosition + self.ItemsOffset + self.ScrollingTransitionOffset
		itemInstance.TriggerZoneOffset = triggerZoneOffset
		itemInstance.WidgetBinding.LocalMatrix = localMatrix
	end

	function self.IsItemInSpawningPositionRange(itemInstance, withAntiHysteresisTolerence)
		local halfVerticalRange = self.HalfVerticalVisibleRange
		local halfHorizontalRange = self.HalfHorizontalVisibleRange

		if withAntiHysteresisTolerence then
			halfVerticalRange = halfVerticalRange + 1
			halfHorizontalRange = halfHorizontalRange + 1
		end

		local topPosition = halfVerticalRange
		local bottomPosition = -halfVerticalRange
		local rightPosition = halfHorizontalRange
		local leftPosition = -halfHorizontalRange

		if not self.UseMinimumSpawningRange then
			local extraRowSpacing = self.RowSpacing * 2
			local extraColSpacing = self.ColSpacing * 2
			topPosition = topPosition + self.TopExtraVisibleRange + extraRowSpacing
			bottomPosition = bottomPosition - self.BottomExtraVisibleRange - extraRowSpacing
			rightPosition = rightPosition + self.RightExtraVisibleRange + extraColSpacing
			leftPosition = leftPosition - self.LeftExtraVisibleRange - extraColSpacing
		end

		local rowPosition = self.ScrollingVerticalPosition + itemInstance.RowPosition

		if self.CanScrollLoop then
			rowPosition = self.ComputeLoopRowPosition(rowPosition)
		end

		if rowPosition <= topPosition and bottomPosition <= rowPosition then
			local colPosition = self.ScrollingHorizontalPosition + itemInstance.ColPosition

			if self.CanScrollLoop then
				colPosition = self.ComputeLoopColPosition(colPosition)
			end

			if colPosition <= rightPosition and leftPosition <= colPosition then
				return true
			end
		end

		return false
	end

	function self.SetUseMinimumSpawningRange(useMinimumSpawningRange)
		if self.UseMinimumSpawningRange ~= useMinimumSpawningRange then
			self.UseMinimumSpawningRange = useMinimumSpawningRange
			self.IsAnItemsAddedThisFrame = true
		end
	end

	function self.IsItemInVisiblePositionRange(itemInstance, withAntiHysteresisTolerence)
		local halfVerticalRange = self.HalfVerticalVisibleRange
		local halfHorizontalRange = self.HalfHorizontalVisibleRange

		if withAntiHysteresisTolerence then
			halfVerticalRange = halfVerticalRange + 1
			halfHorizontalRange = halfHorizontalRange + 0.01
		end

		local rowPosition = self.ScrollingVerticalPosition + itemInstance.RowPosition

		if self.CanScrollLoop then
			rowPosition = self.ComputeLoopRowPosition(rowPosition)
		end

		if rowPosition <= halfVerticalRange + self.TopExtraVisibleRange and rowPosition >= -(halfVerticalRange + self.BottomExtraVisibleRange) then
			local colPosition = self.ScrollingHorizontalPosition + itemInstance.ColPosition

			if self.CanScrollLoop then
				colPosition = self.ComputeLoopColPosition(colPosition)
			end

			if colPosition <= halfHorizontalRange + self.RightExtraVisibleRange and colPosition >= -(halfHorizontalRange + self.LeftExtraVisibleRange) then
				return true
			end
		end

		return false
	end

	function self.ComputeBlendToExtraVisibleRange(itemInstance)
		local verticalHalfRange = self.HalfVerticalVisibleRange
		local rowPosition = self.ScrollingVerticalPosition + itemInstance.RowPosition

		if self.CanScrollLoop then
			rowPosition = self.ComputeLoopRowPosition(rowPosition)
		end

		local verticalBlend = 1

		if rowPosition > verticalHalfRange + self.ExtraTopBlendRange then
			verticalBlend = 1
		elseif verticalHalfRange < rowPosition and self.ExtraTopBlendRange > 0 then
			verticalBlend = (rowPosition - verticalHalfRange) / self.ExtraTopBlendRange
		elseif rowPosition >= -verticalHalfRange then
			verticalBlend = 0
		elseif rowPosition > -(verticalHalfRange + self.ExtraBottomBlendRange) and self.ExtraBottomBlendRange > 0 then
			verticalBlend = -(rowPosition + verticalHalfRange) / self.ExtraBottomBlendRange
		end

		local horizontalHalfRange = self.HalfHorizontalVisibleRange
		local colPosition = self.ScrollingHorizontalPosition + itemInstance.ColPosition

		if self.CanScrollLoop then
			colPosition = self.ComputeLoopColPosition(colPosition)
		end

		local horizontalBlend = 1

		if colPosition < -(horizontalHalfRange + self.ExtraLeftBlendRange) then
			horizontalBlend = 1
		elseif colPosition < -horizontalHalfRange and self.ExtraLeftBlendRange > 0 then
			horizontalBlend = -(colPosition + horizontalHalfRange) / self.ExtraLeftBlendRange
		elseif colPosition <= horizontalHalfRange then
			horizontalBlend = 0
		elseif colPosition < horizontalHalfRange + self.ExtraRightBlendRange and self.ExtraRightBlendRange > 0 then
			horizontalBlend = (colPosition - horizontalHalfRange) / self.ExtraRightBlendRange
		end

		return math.max(verticalBlend, horizontalBlend)
	end

	function self.SetScrollingPosition(horizontalPosition, verticalPosition, forceComputing)
		if self.ScrollingVerticalPosition == verticalPosition and self.ScrollingHorizontalPosition == horizontalPosition and not forceComputing then
			return
		end

		_CScript.S07370095462542705278295602349857("Widget:MenuUpdateScrollingPosition")

		self.ScrollingVerticalPosition = verticalPosition
		self.ScrollingHorizontalPosition = horizontalPosition

		for _, v in pairs(self.ScrollingItems) do
			_CScript.S07370095462542705278295602349857("Widget:MenuUpdateScrollingPositionRange")

			if v.WidgetBinding.LocalIsVisible then
				if not self.IsItemInVisiblePositionRange(v, true) then
					self.HideItem(v)
				end
			elseif self.IsItemInSpawningPositionRange(v, false) then
				self.SpawnItem(v)

				if self.IsItemInVisiblePositionRange(v, false) then
					self.ShowItem(v)
				end
			elseif not self.IsItemInSpawningPositionRange(v, true) then
				self.HideItem(v)
				self.UnspawnItem(v)
			end

			_CScript.S0739085425373811416208320234985()
			_CScript.S07370095462542705278295602349857("Widget:MenuUpdateScrollingPositionExtraRange")

			if v.WidgetBinding.LocalIsVisible then
				v.SetBlendToExtraVisibleRange(self.ComputeBlendToExtraVisibleRange(v))
			end

			_CScript.S0739085425373811416208320234985()
		end

		self.IsItemsMatrixDirty = true

		_CScript.S0739085425373811416208320234985()
	end

	function self.GetStateMemory()
		return {
			ScrollingHorizontalPosition = self.ScrollingHorizontalPosition,
			ScrollingVerticalPosition = self.ScrollingVerticalPosition
		}
	end

	function self.SetStateMemory(stateMemory)
		self.SetScrollingPosition(stateMemory.ScrollingHorizontalPosition, stateMemory.ScrollingVerticalPosition)
	end

	function self.SetMainItemIndex(itemIndex)
		if self.IsHorizontalLayout then
			local scrollingPosition = -self.ColSpacing * (itemIndex - 1)

			if self.MainItemRowOrColOffset then
				scrollingPosition = scrollingPosition + (self.MainItemRowOrColOffset - 1) * self.ColSpacing
			end

			self.SetScrollingPosition(scrollingPosition, self.ScrollingVerticalPosition)
		else
			local scrollingPosition = self.RowSpacing * (itemIndex - 1)

			if self.MainItemRowOrColOffset then
				scrollingPosition = scrollingPosition - (self.MainItemRowOrColOffset - 1) * self.RowSpacing
			end

			self.SetScrollingPosition(self.ScrollingHorizontalPosition, scrollingPosition)
		end
	end

	function self.GetMainItemIndex()
		local itemIndex, progressCursor = nil

		if self.IsHorizontalLayout then
			local scrollingPosition = -self.ScrollingHorizontalPosition

			if self.MainItemRowOrColOffset then
				scrollingPosition = scrollingPosition + (self.MainItemRowOrColOffset - 1) * self.ColSpacing
			end

			itemIndex = scrollingPosition / self.ColSpacing + 1
		else
			local scrollingPosition = -self.ScrollingVerticalPosition

			if self.MainItemRowOrColOffset then
				scrollingPosition = scrollingPosition - (self.MainItemRowOrColOffset - 1) * self.RowSpacing
			end

			itemIndex = scrollingPosition / -self.RowSpacing + 1
		end

		if itemIndex then
			itemIndex = math.fmod(itemIndex - 1, #self.ScrollingItems)

			if itemIndex < 0 then
				itemIndex = itemIndex + #self.ScrollingItems
			end

			local roundIndex = math_round(itemIndex)
			progressCursor = (itemIndex - roundIndex) / 0.5

			if roundIndex >= #self.ScrollingItems then
				roundIndex = roundIndex - #self.ScrollingItems
			end

			itemIndex = roundIndex + 1
		end

		return itemIndex, progressCursor
	end

	function self.ComputePointedItemInstanceWithMainIndex()
		if self.IgnoreItemSelection then
			return nil
		end

		local mainItemIndex = self.GetMainItemIndex()

		if mainItemIndex then
			local itemWidget = self.ScrollingItems[mainItemIndex]

			if itemWidget then
				return itemWidget
			end
		end

		return nil
	end

	function self.ComputePointedItemInstanceWithPoint(currentPointedItemInstance, pointerMatrix)
		local point = pointerMatrix.T
		local itemWidget = nil

		if not self.IgnoreItemSelection then
			for _, v in pairs(self.StaticItems) do
				if v.IsPointInTriggerZone(point, currentPointedItemInstance == v) then
					itemWidget = v

					break
				end
			end

			if not itemWidget then
				for _, v in pairs(self.ScrollingItems) do
					if v.IsPointInTriggerZone(point, currentPointedItemInstance == v) then
						itemWidget = v

						break
					end
				end
			end
		end

		local scrollbarWidget = nil

		for _, v in ipairs(self.ScrollBarWidgets) do
			if v.IsPointInTriggerZone(point, currentPointedItemInstance == v) then
				scrollbarWidget = v

				break
			end
		end

		if scrollbarWidget and itemWidget then
			if pointerMatrix.I.z > 0 then
				return itemWidget
			end

			local secondaryPoint = pointerMatrix * Vector4(30, 0, 0, 1)

			if itemWidget.IsPointInTriggerZone(secondaryPoint, currentPointedItemInstance == itemWidget) then
				return itemWidget
			end

			return scrollbarWidget
		end

		if itemWidget then
			return itemWidget
		end

		if scrollbarWidget then
			return scrollbarWidget
		end

		return nil
	end

	function self.ComputePointedItemInstanceWithRay(currentPointedItemInstance, rayOrigin, rayDir)
		if currentPointedItemInstance ~= nil and currentPointedItemInstance.IsRayIntersectedTriggerZone(rayOrigin, rayDir, true) then
			return currentPointedItemInstance
		end

		if not self.IgnoreItemSelection then
			for _, v in pairs(self.StaticItems) do
				if v.IsRayIntersectedTriggerZone(rayOrigin, rayDir) then
					return v
				end
			end

			for _, v in pairs(self.ScrollingItems) do
				if v.IsRayIntersectedTriggerZone(rayOrigin, rayDir) then
					return v
				end
			end
		end

		for _, v in ipairs(self.ScrollBarWidgets) do
			if v.IsRayIntersectedTriggerZone(rayOrigin, rayDir) then
				return v
			end
		end

		return nil
	end

	function self.SetPointedItemInstance(handSide, itemInstance)
		if self.PointedItemInstances[handSide] ~= itemInstance then
			if self.PointedItemInstances[handSide] then
				self.PointedItemInstances[handSide].SetIsPointerOverByHand(handSide, false)
			end

			if itemInstance then
				if not itemInstance.IsPointerOver then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Armory_Selection")
				end

				itemInstance.SetIsPointerOverByHand(handSide, true)
			end

			self.PointedItemInstances[handSide] = itemInstance
		end
	end

	function self.SetPointedItemInstances(leftHandItemInstance, rightHandItemInstance)
		if self.PointedItemInstances[1] ~= leftHandItemInstance then
			if self.PointedItemInstances[1] then
				self.PointedItemInstances[1].SetIsPointerOverByHand(1, false)
			end

			if leftHandItemInstance then
				if not leftHandItemInstance.IsPointerOver then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Armory_Selection")
				end

				leftHandItemInstance.SetIsPointerOverByHand(1, true)
			end

			self.PointedItemInstances[1] = leftHandItemInstance
		end

		if self.PointedItemInstances[2] ~= rightHandItemInstance then
			if self.PointedItemInstances[2] then
				self.PointedItemInstances[2].SetIsPointerOverByHand(2, false)
			end

			if rightHandItemInstance then
				if not rightHandItemInstance.IsPointerOver then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Armory_Selection")
				end

				rightHandItemInstance.SetIsPointerOverByHand(2, true)
			end

			self.PointedItemInstances[2] = rightHandItemInstance
		end
	end

	function self.ComputeSelectedItemInstance(handSide, grabbedObjectLua)
		if grabbedObjectLua ~= nil and self.PointedItemInstances[handSide] and self.PointedItemInstances[handSide].GetOwnedObjectLua(handSide) == grabbedObjectLua then
			return self.PointedItemInstances[handSide]
		end

		return nil
	end

	function self.SelectItemInstance(handSide, itemInstance)
		if self.SelectedItemInstances[handSide] ~= itemInstance then
			if self.SelectedItemInstances[handSide] then
				self.SelectedItemInstances[handSide].SetIsSelectedByHand(handSide, false)
			end

			if itemInstance then
				if not itemInstance.IsSelected and itemInstance.WidgetType == "Item" then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Armory_Validation")
				end

				itemInstance.SetIsSelectedByHand(handSide, true)
			end

			self.SelectedItemInstances[handSide] = itemInstance
		end
	end

	function self.IsSidePointerUsed(handSide)
		return self.PointedItemInstances[handSide] or self.SelectedItemInstances[handSide]
	end

	function self.IsAnItemSelected(itemWidgetTypeOnly)
		if self.SelectedItemInstances[1] ~= nil and (not itemWidgetTypeOnly or self.SelectedItemInstances[1].WidgetType == "Item") or self.SelectedItemInstances[2] ~= nil and (not itemWidgetTypeOnly or self.SelectedItemInstances[2].WidgetType == "Item") then
			return true
		end

		if #self.MenuWidgets > 0 then
			for _, v in pairs(self.MenuWidgets) do
				if v.IsAnItemSelected(itemWidgetTypeOnly) then
					return true
				end
			end
		end

		return false
	end

	function self.GetSelectedItemInstance(handSide)
		if self.SelectedItemInstances[handSide] then
			return self.SelectedItemInstances[handSide]
		end

		if #self.MenuWidgets > 0 then
			for _, v in pairs(self.MenuWidgets) do
				local itemInstance = v.GetSelectedItemInstance(handSide)

				if itemInstance then
					return itemInstance
				end
			end
		end

		return nil
	end

	function self.GetPointedItemInstance(handSide)
		if self.PointedItemInstances[handSide] then
			return self.PointedItemInstances[handSide]
		end

		if #self.MenuWidgets > 0 then
			for _, v in pairs(self.MenuWidgets) do
				local itemInstance = v.GetPointedItemInstance(handSide)

				if itemInstance then
					return itemInstance
				end
			end
		end

		return nil
	end

	function self.UpdateInput(deltaTime, userLua, controllerInput, pauseControl, pointersContext)
		_CScript.S07370095462542705278295602349857("Widget:MenuUpdateInput")

		local headMatrix = controllerInput.HeadMatrix
		local leftTrackerMatrix = controllerInput.LeftTrackerMatrix
		local rightTrackerMatrix = controllerInput.RightTrackerMatrix
		local leftGrabbedObjectLua = controllerInput.LeftGrabbedObjectLua
		local rightGrabbedObjectLua = controllerInput.RightGrabbedObjectLua
		local leftStick = controllerInput.LeftStick
		local rightStick = controllerInput.RightStick
		local dpadStick = controllerInput.DpadStick
		local cancelButton = controllerInput.CancelButton
		local cursorMatrix = controllerInput.CursorMatrix
		local cursorDeltaAngles = controllerInput.CursorDeltaAngles
		local cursorJustPressed = controllerInput.CursorJustPressed
		local cursorPressed = controllerInput.CursorPressed
		local cursorJustReleased = controllerInput.CursorJustReleased

		if pauseControl then
			leftTrackerMatrix, rightTrackerMatrix = nil
			leftStick, rightStick, dpadStick, cancelButton, cursorMatrix, cursorDeltaAngles, cursorJustPressed, cursorPressed, cursorJustReleased = nil
		end

		if not pointersContext then
			pointersContext = {
				PointedItemInstances = {},
				SelectedItemInstances = {}
			}
			pointersContext.PointedItemInstances[1] = self.GetPointedItemInstance(1)
			pointersContext.PointedItemInstances[2] = self.GetPointedItemInstance(2)
			pointersContext.SelectedItemInstances[1] = self.GetSelectedItemInstance(1)
			pointersContext.SelectedItemInstances[2] = self.GetSelectedItemInstance(2)
		end

		local wasDragStarted = self.HorizontalDragScrolling.DragIsStarted() or self.VerticalDragScrolling.DragIsStarted()
		local excludedObjectsFromGrab = {}
		local objectToGrabUserBySide = {}
		local padJustPressSign = nil

		if INPUT_IsPadMode() and not INPUT_IsCursorMode() then
			if pointersContext.SelectedItemInstances[1] or pointersContext.SelectedItemInstances[2] then
				self.PadInputWorkTable = {}
			elseif rightStick and leftStick then
				local mergedStick = INPUT_UTILS_MergeSticks(leftStick, rightStick, dpadStick)
				padJustPressSign = INPUT_UTILS_ProcessStickDirJustPressed(mergedStick, self.PadInputWorkTable, true)
			end
		end

		_CScript.S07370095462542705278295602349857("Widget:MenuUpdateInputSubMenus")

		if #self.MenuWidgets > 0 then
			if self.IsControlEnabled and padJustPressSign then
				self.SelectControlledSubMenuInstance(self.MenuWidgets, padJustPressSign)
			end

			for _, v in pairs(self.MenuWidgets) do
				v.UpdateInput(deltaTime, userLua, controllerInput, pauseControl, pointersContext)
			end
		end

		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Widget:MenuUpdateInputScrolling")

		if self.IsControlEnabled and INPUT_IsPadMode() then
			if INPUT_IsCursorMode() then
				if cursorDeltaAngles then
					local posInCursorRef = _FFILocalFuncs[159](headMatrix) * (self.WidgetBinding.GlobalMatrix.T - headMatrix.T)

					if self.IsHorizontalLayout then
						local delta = cursorDeltaAngles.x

						if self.UseHorizontalPositionAsAngle then
							local angleFactor = (self.WidgetData.EllipseRadiusK + posInCursorRef:Norm()) / self.WidgetData.EllipseRadiusK
							delta = delta * angleFactor
						else
							delta = delta * posInCursorRef:Norm()
						end

						local isDragging = cursorJustPressed and self.PointedItemInstances[2] or cursorPressed and self.IsScrolling

						self.UpdateScrolling(deltaTime, isDragging and delta or nil, nil, false)
					else
						local delta = cursorDeltaAngles.y

						if self.UseVerticalPositionAsAngle then
							local angleFactor = (self.WidgetData.EllipseRadiusK + posInCursorRef:Norm()) / self.WidgetData.EllipseRadiusK
							delta = delta * angleFactor
						else
							delta = delta * posInCursorRef:Norm()
						end

						local isDragging = cursorJustPressed and self.PointedItemInstances[2] or cursorPressed and self.IsScrolling

						self.UpdateScrolling(deltaTime, nil, isDragging and delta or nil, false)
					end
				end
			else
				if padJustPressSign then
					if self.IsHorizontalLayout then
						if math.abs(padJustPressSign.x) > 0 then
							self.HorizontalDragScrolling.DragWithSnap(self.ScrollingHorizontalPosition, -self.ColSpacing * padJustPressSign.x)
						end
					elseif math.abs(padJustPressSign.y) > 0 then
						self.VerticalDragScrolling.DragWithSnap(self.ScrollingVerticalPosition, -self.RowSpacing * padJustPressSign.y)
					end
				end

				self.UpdateScrolling(deltaTime, nil, nil, false)
			end
		end

		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Widget:MenuUpdateInputScrollbar")

		if #self.ScrollBarWidgets > 0 then
			if self.IsControlEnabled and not INPUT_IsPadMode() then
				_CScript.S07370095462542705278295602349857("Widget:MenuUpdateInputScrollbarDelta")

				local verticalScrollingDeltaSum = 0
				local verticalScrollingDeltaCount = 0
				local horizontalScrollingDeltaSum = 0
				local horizontalScrollingDeltaCount = 0
				local ignoreScrolling = self.IsAnItemSelected(true)

				for _, v in pairs(self.ScrollBarWidgets) do
					local scrollingDetla = v.UpdateInput(leftTrackerMatrix, rightTrackerMatrix, ignoreScrolling)

					if scrollingDetla then
						if v.IsHorizontalAxis then
							horizontalScrollingDeltaSum = horizontalScrollingDeltaSum + scrollingDetla
							horizontalScrollingDeltaCount = horizontalScrollingDeltaCount + 1
						else
							verticalScrollingDeltaSum = verticalScrollingDeltaSum + scrollingDetla
							verticalScrollingDeltaCount = verticalScrollingDeltaCount + 1
						end
					end
				end

				local verticalScrollingDelta = nil

				if verticalScrollingDeltaCount > 0 then
					verticalScrollingDelta = verticalScrollingDeltaSum * 1 / verticalScrollingDeltaCount
				end

				local horizontalScrollingDelta = nil

				if horizontalScrollingDeltaCount > 0 then
					horizontalScrollingDelta = horizontalScrollingDeltaSum * 1 / horizontalScrollingDeltaCount
				end

				_CScript.S0739085425373811416208320234985()
				_CScript.S07370095462542705278295602349857("Widget:MenuUpdateInputScrolling")

				if ignoreScrolling then
					self.UpdateScrolling(deltaTime, nil, nil, true)
				else
					self.UpdateScrolling(deltaTime, horizontalScrollingDelta, verticalScrollingDelta)
				end

				_CScript.S0739085425373811416208320234985()
			end

			_CScript.S07370095462542705278295602349857("Widget:MenuUpdateInputScrollbarApply")

			for _, v in pairs(self.ScrollBarWidgets) do
				if v.IsHorizontalAxis then
					v.UpdateAxis(self.ScrollingHorizontalPosition, self.ScrollingTransitionCursor)
				else
					v.UpdateAxis(self.ScrollingVerticalPosition, self.ScrollingTransitionCursor)
				end

				local leftHandAnchor = v.HandAnchors[1]

				if leftHandAnchor.Lua then
					table.insert(excludedObjectsFromGrab, leftHandAnchor.Lua)

					if leftHandAnchor.IsGrabbed then
						_EngineFuncs[356](userLua, "SetHandForcedGesture", 1, "fist", 1)
					end
				end

				local rightHandAnchor = v.HandAnchors[2]

				if rightHandAnchor.Lua then
					table.insert(excludedObjectsFromGrab, rightHandAnchor.Lua)

					if rightHandAnchor.IsGrabbed then
						_EngineFuncs[356](userLua, "SetHandForcedGesture", 2, "fist", 1)
					end
				end
			end

			_CScript.S0739085425373811416208320234985()
		end

		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Widget:MenuUpdateSelection")
		self.UpdateSelection(deltaTime, headMatrix, leftTrackerMatrix, rightTrackerMatrix, cursorMatrix, leftGrabbedObjectLua, rightGrabbedObjectLua, pointersContext)
		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Widget:MenuUpdateInputApply")

		for _, v in pairs(self.ScrollingItems) do
			local mainTemplateWidgetInstance = v.GetMainTemplateWidgetInstance()

			if mainTemplateWidgetInstance and mainTemplateWidgetInstance.Lua then
				table.insert(excludedObjectsFromGrab, mainTemplateWidgetInstance.Lua)
			end
		end

		_EngineFuncs[356](userLua, "AddExcludeFromGrabList", excludedObjectsFromGrab)

		local cursorJustClicked = nil

		if INPUT_IsCursorMode() and not self.IgnoreItemSelection then
			if pauseControl or cancelButton or not cursorPressed and not cursorJustReleased then
				self.CursorJustPressedTimestamp = nil
			elseif cursorJustPressed then
				self.CursorJustPressedTimestamp = _CScript.S09231836102136961342571202349857039()
			end

			if cursorJustReleased and self.CursorJustPressedTimestamp and _CScript.S09231836102136961342571202349857039() - self.CursorJustPressedTimestamp < 150 and not wasDragStarted and not self.HorizontalDragScrolling.DragIsStarted() and not self.VerticalDragScrolling.DragIsStarted() then
				cursorJustClicked = true
			elseif cursorJustPressed then
				if self.SelectedItemInstances[1] and not _EngineFuncs[357](self.SelectedItemInstances[1].GetMainTemplateWidgetInstance().Lua, "HasCursorInputFocus") then
					cancelButton = true
					self.CursorJustPressedTimestamp = nil
				end

				if self.SelectedItemInstances[2] and not _EngineFuncs[357](self.SelectedItemInstances[2].GetMainTemplateWidgetInstance().Lua, "HasCursorInputFocus") then
					cancelButton = true
					self.CursorJustPressedTimestamp = nil
				end
			end
		end

		if cancelButton then
			if self.SelectedItemInstances[1] then
				_EngineFuncs[356](userLua, "DropObject", 1)
			end

			if self.SelectedItemInstances[2] then
				_EngineFuncs[356](userLua, "DropObject", 2)
			end
		elseif not pauseControl then
			local leftPointedItemInstance = self.PointedItemInstances[1]

			if leftPointedItemInstance ~= nil and not self.SelectedItemInstances[1] then
				local lua, motionID = leftPointedItemInstance.GetOwnedObjectLua(1)

				if lua and motionID then
					_EngineFuncs[356](userLua, "SetCurrentObjectToGrab", 1, lua, motionID, true, cursorJustClicked and 2)

					objectToGrabUserBySide[1] = userLua
				end
			end

			local rightPointedItemInstance = self.PointedItemInstances[2]

			if rightPointedItemInstance ~= nil and not self.SelectedItemInstances[2] then
				local lua, motionID = rightPointedItemInstance.GetOwnedObjectLua(2)

				if lua and motionID then
					_EngineFuncs[356](userLua, "SetCurrentObjectToGrab", 2, lua, motionID, true, cursorJustClicked and 2)

					objectToGrabUserBySide[2] = userLua
				end
			end
		end

		self.ObjectToGrabUserBySide[1] = objectToGrabUserBySide[1]
		self.ObjectToGrabUserBySide[2] = objectToGrabUserBySide[2]

		_CScript.S0739085425373811416208320234985()
		_CScript.S0739085425373811416208320234985()
	end

	function self.UpdateSelection(deltaTime, headMatrix, leftTrackerMatrix, rightTrackerMatrix, cursorMatrix, leftGrabbedObjectLua, rightGrabbedObjectLua, pointersContext)
		_CScript.S07370095462542705278295602349857("Widget:ComputePointedItem")

		local leftPointedItemInstance = self.PointedItemInstances[1]
		local rightPointedItemInstance = self.PointedItemInstances[2]
		local updateLeftContext, updateRightContext = nil

		if self.IsControlEnabled then
			if not pointersContext.PointedItemInstances[1] or pointersContext.PointedItemInstances[1] == self.PointedItemInstances[1] then
				if not self.SelectedItemInstances[1] or not self.SelectedItemInstances[1].IsObjectLuaOwner(leftGrabbedObjectLua) then
					if INPUT_IsCursorMode() then
						leftPointedItemInstance = nil
					elseif INPUT_IsPadMode() then
						leftPointedItemInstance = self.ComputePointedItemInstanceWithMainIndex()
					elseif leftTrackerMatrix ~= nil then
						leftPointedItemInstance = self.ComputePointedItemInstanceWithPoint(leftPointedItemInstance, leftTrackerMatrix)
					end
				end

				updateLeftContext = true
			else
				leftPointedItemInstance = nil
			end

			if not pointersContext.PointedItemInstances[2] or pointersContext.PointedItemInstances[2] == self.PointedItemInstances[2] then
				if not self.SelectedItemInstances[2] or not self.SelectedItemInstances[2].IsObjectLuaOwner(rightGrabbedObjectLua) then
					if INPUT_IsCursorMode() then
						rightPointedItemInstance = cursorMatrix and self.ComputePointedItemInstanceWithRay(rightPointedItemInstance, cursorMatrix.T, -cursorMatrix.K)
					elseif INPUT_IsPadMode() then
						rightPointedItemInstance = self.ComputePointedItemInstanceWithMainIndex()
					elseif rightTrackerMatrix ~= nil then
						rightPointedItemInstance = self.ComputePointedItemInstanceWithPoint(rightPointedItemInstance, rightTrackerMatrix)
					end
				end

				updateRightContext = true
			else
				rightPointedItemInstance = nil
			end

			local isInScrollingOutro = self.ScrollingTransitionCursor > 0 and not self.IsScrolling

			if isInScrollingOutro then
				if self.PointedItemInstances[1] == nil then
					leftPointedItemInstance = nil
				end

				if self.PointedItemInstances[2] == nil then
					rightPointedItemInstance = nil
				end
			end
		else
			if self.SelectedItemInstances[1] and not self.SelectedItemInstances[1].IsObjectLuaOwner(leftGrabbedObjectLua) then
				leftPointedItemInstance = nil
				updateLeftContext = true
			end

			if self.SelectedItemInstances[2] and not self.SelectedItemInstances[2].IsObjectLuaOwner(rightGrabbedObjectLua) then
				rightPointedItemInstance = nil
				updateRightContext = true
			end
		end

		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Widget:ApplyPointedItem")
		self.SetPointedItemInstances(leftPointedItemInstance, rightPointedItemInstance)
		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Widget:ApplySelectedItem")
		self.SelectItemInstance(1, self.ComputeSelectedItemInstance(1, leftGrabbedObjectLua))
		self.SelectItemInstance(2, self.ComputeSelectedItemInstance(2, rightGrabbedObjectLua))
		_CScript.S0739085425373811416208320234985()

		if updateLeftContext then
			pointersContext.PointedItemInstances[1] = self.PointedItemInstances[1]
			pointersContext.SelectedItemInstances[1] = self.SelectedItemInstances[1]
		end

		if updateRightContext then
			pointersContext.PointedItemInstances[2] = self.PointedItemInstances[2]
			pointersContext.SelectedItemInstances[2] = self.SelectedItemInstances[2]
		end
	end

	function self.UpdateScrolling(deltaTime, horizontalScrollingDelta, verticalScrollingDelta, isCanceled)
		if not self.WidgetData.ColCount or not self.WidgetData.RowCount then
			return
		end

		local isVerticalScrolling = verticalScrollingDelta ~= nil
		local verticalScrollingDelta = verticalScrollingDelta or 0

		if isVerticalScrolling then
			if not self.IsVerticalScrolling then
				self.VerticalScrollingAmount = 0

				self.VerticalDragScrolling.DragReset(self.VerticalScrollingAmount)
			else
				self.VerticalScrollingAmount = self.VerticalScrollingAmount + verticalScrollingDelta

				self.VerticalDragScrolling.DragMove(self.VerticalScrollingAmount)
			end
		elseif self.IsVerticalScrolling then
			self.VerticalDragScrolling.DragEnd(self.VerticalScrollingAmount)

			self.VerticalScrollingAmount = 0
		end

		local minPos = 0
		local maxPos = math.max(self.MaxRowIndex - self.WidgetData.RowCount + 1, minPos) * self.RowSpacing

		if self.CanScrollLoop then
			minPos = -9999999
			maxPos = 9999999
		end

		local snapDist = 0

		if self.SnapOnScrolling then
			snapDist = self.RowSpacing
		end

		if isCanceled then
			self.VerticalDragScrolling.DragCancel()
		end

		local scrollingVerticalPosition = self.VerticalDragScrolling.DragUpdate(self.ScrollingVerticalPosition, minPos, maxPos, snapDist, deltaTime)
		local isHorizontalScrolling = horizontalScrollingDelta ~= nil
		local horizontalScrollingDelta = horizontalScrollingDelta or 0

		if isHorizontalScrolling then
			if not self.IsHorizontalScrolling then
				self.HorizontalScrollingAmount = 0

				self.HorizontalDragScrolling.DragReset(self.HorizontalScrollingAmount)
			else
				self.HorizontalScrollingAmount = self.HorizontalScrollingAmount + horizontalScrollingDelta

				self.HorizontalDragScrolling.DragMove(self.HorizontalScrollingAmount)
			end
		elseif self.IsHorizontalScrolling then
			self.HorizontalDragScrolling.DragEnd(self.HorizontalScrollingAmount)

			self.HorizontalScrollingAmount = 0
		end

		local minPos = 0
		local maxPos = -math.max(self.MaxColIndex - self.WidgetData.ColCount + 1, minPos) * self.ColSpacing

		if self.CanScrollLoop then
			minPos = 9999999
			maxPos = -9999999
		end

		local snapDist = 0

		if self.SnapOnScrolling then
			snapDist = self.ColSpacing
		end

		if isCanceled then
			self.HorizontalDragScrolling.DragCancel()
		end

		local scrollingHorizontalPosition = self.HorizontalDragScrolling.DragUpdate(self.ScrollingHorizontalPosition, maxPos, minPos, snapDist, deltaTime)

		self.SetIsScrolling(isHorizontalScrolling, isVerticalScrolling)
		self.SetScrollingPosition(scrollingHorizontalPosition, scrollingVerticalPosition)
	end

	function self.SetIsScrolling(isHorizontalScrolling, isVerticalScrolling)
		self.IsHorizontalScrolling = isHorizontalScrolling
		self.IsVerticalScrolling = isVerticalScrolling
		self.IsScrolling = isHorizontalScrolling or isVerticalScrolling
	end

	function self.SetIsControlEnabled(isControlEnabled)
		if isControlEnabled ~= self.IsControlEnabled then
			for _, v in pairs(self.ScrollBarWidgets) do
				v.SetIsControlEnabled(isControlEnabled)
			end

			if not INPUT_IsPadMode() or INPUT_IsCursorMode() or not isControlEnabled then
				for _, v in pairs(self.MenuWidgets) do
					v.SetIsControlEnabled(isControlEnabled)
				end
			end

			if not isControlEnabled then
				self.UpdateScrolling(0, nil, nil, true)
				self.SetPointedItemInstances(self.SelectedItemInstances[1], self.SelectedItemInstances[2])
			else
				self.PadInputWorkTable = {}

				self.SetUseMinimumSpawningRange(false)
			end

			self.IsControlEnabled = isControlEnabled
		end
	end

	function self.SetControlledSubMenuInstance(subMenuInstance)
		if subMenuInstance ~= self.CurrentControlledSubMenuInstance then
			if self.CurrentControlledSubMenuInstance then
				self.CurrentControlledSubMenuInstance.SetIsControlEnabled(false)
			end

			if subMenuInstance then
				subMenuInstance.SetIsControlEnabled(true)
			end

			self.CurrentControlledSubMenuInstance = subMenuInstance
		end
	end

	function self.SelectControlledSubMenuInstance(subMenuWidgets, inputSign)
		if not self.CurrentControlledSubMenuInstance then
			if self.IsHorizontalLayout then
				local minX, subMenu = nil

				for _, v in pairs(subMenuWidgets) do
					if not minX or v.WidgetBinding.LocalMatrix.T.x < minX then
						subMenu = v
					end
				end

				self.SetControlledSubMenuInstance(subMenu)
			else
				local maxY, subMenu = nil

				for _, v in pairs(subMenuWidgets) do
					if not maxY or maxY < v.WidgetBinding.LocalMatrix.T.y then
						subMenu = v
					end
				end

				self.SetControlledSubMenuInstance(subMenu)
			end
		elseif self.IsHorizontalLayout then
			if inputSign.x ~= 0 then
				local currentX = self.CurrentControlledSubMenuInstance.WidgetBinding.LocalMatrix.T.x
				local closestX, subMenu = nil

				for _, v in pairs(subMenuWidgets) do
					local testedX = v.WidgetBinding.LocalMatrix.T.x

					if inputSign.x > 0 and currentX < testedX and (not closestX or testedX < closestX) or inputSign.x < 0 and testedX < currentX and (not closestX or closestX < testedX) then
						closestX = testedX
						subMenu = v
					end
				end

				if subMenu then
					self.SetControlledSubMenuInstance(subMenu)
				end
			end
		elseif inputSign.y ~= 0 then
			local currentY = self.CurrentControlledSubMenuInstance.WidgetBinding.LocalMatrix.T.y
			local closestY, subMenu = nil

			for _, v in pairs(subMenuWidgets) do
				local testedY = v.WidgetBinding.LocalMatrix.T.y

				if inputSign.y > 0 and currentY < testedY and (not closestY or testedY < closestY) or inputSign.y < 0 and testedY < currentY and (not closestY or closestY < testedY) then
					closestY = testedY
					subMenu = v
				end
			end

			if subMenu then
				self.SetControlledSubMenuInstance(subMenu)
			end
		end
	end

	return self
end

function NewDragScrolling(isAngle)
	local self = {
		MovingTotalDelta = 0,
		MovingCurrentDelta = 0,
		MovingDuration = 0,
		MovingStart = false,
		MovingTransitionLast = -1,
		MovingTransitionType = -1,
		MovingTargetDist = 0,
		MovingTargetTime = 0,
		MovingTransitionCursor = -1,
		MovingTransitionDist = 0,
		MovingCurrentPos = 0,
		MovingSpeed = 0,
		DampingBezierValA = 0,
		DampingBezierValB = 0.75,
		DampingBezierValC = 1,
		DampingBezierValD = 1,
		ClampMomentumDist = false
	}

	if isAngle then
		self.MomentumFriction = 0.006
		self.DampingOutsideFactor = 2
		self.DragBounceNorm = 0.2
		self.DragBounceTime = 0.3
		self.MaxLaunchSpeed = 8
		self.MinLaunchSpeed = 1
		self.DragStartNorm = 0.01
	else
		self.MomentumFriction = 0.1
		self.DampingOutsideFactor = 3
		self.DragBounceNorm = 8
		self.DragBounceTime = 0.3
		self.MaxLaunchSpeed = 250
		self.MinLaunchSpeed = 10
		self.DragStartNorm = 0.1
	end

	if INPUT_IsCursorMode() then
		self.MomentumFriction = self.MomentumFriction * 2.5
	elseif INPUT_IsPadMode() then
		self.MomentumFriction = self.MomentumFriction * 5
	end

	function self.DragReset(pos)
		self.MovingSpeed = 0
		self.MovingCurrentPos = pos
		self.MovingTotalDelta = 0
		self.MovingCurrentDelta = 0
		self.MovingDuration = 0
		self.MovingStart = false
		self.MovingTransitionLast = -1
		self.MovingTransitionType = -1
		self.MovingTransitionCursor = -1
		self.MovingTransitionDist = 0
		self.MovingTargetDist = 0
		self.MovingTargetTime = 0
	end

	function self.DragCancel()
		self.MovingTransitionLast = -1
		self.MovingTransitionType = -1
		self.MovingTransitionCursor = -1
		self.MovingTransitionDist = 0
		self.MovingTargetDist = 0
		self.MovingTargetTime = 0
	end

	function self.DragMove(pos)
		local move = pos - self.MovingCurrentPos
		self.MovingCurrentPos = pos
		self.MovingTransitionType = -1
		self.MovingTransitionCursor = -1
		self.MovingTransitionDist = 0
		self.MovingTargetDist = 0
		self.MovingTargetTime = 0
		self.MovingTotalDelta = self.MovingTotalDelta + move

		if self.MovingStart then
			self.MovingCurrentDelta = move
		elseif self.DragStartNorm < math.abs(self.MovingTotalDelta) then
			self.MovingStart = true
		end

		return self.MovingStart
	end

	function self.DragEnd(pos)
		local move = pos - self.MovingCurrentPos
		self.MovingCurrentPos = pos

		if self.MovingStart then
			self.MovingCurrentDelta = move
			self.MovingTotalDelta = self.MovingTotalDelta + move
			self.MovingStart = false

			return true
		end

		self.MovingSpeed = 0
		self.MovingCurrentDelta = 0
		self.MovingTotalDelta = 0

		return false
	end

	function self.DragIsStarted()
		return self.MovingStart
	end

	function self.TransitionIsJustEnd()
		local isJustEnd = self.MovingTransitionLast ~= -1 and self.MovingTransitionType == -1 and self.MovingTransitionCursor == 1

		return isJustEnd
	end

	function self.TransitionIsProgressing()
		return self.MovingTransitionType ~= -1
	end

	function self.DragUpdate(currPos, minPos, maxPos, snapDist, dt)
		local newPos = currPos
		local transitionTypeLast = self.MovingTransitionType

		if self.MovingTransitionType == 0 and currPos > minPos - self.DragBounceNorm and currPos < maxPos + self.DragBounceNorm or self.MovingTransitionType == 2 or self.MovingTransitionType == 1 then
			if self.MovingTargetTime ~= 0 then
				self.MovingTransitionCursor = self.MovingTransitionCursor + dt / self.MovingTargetTime
			else
				self.MovingTransitionCursor = 1
			end

			if self.MovingTransitionCursor >= 1 then
				self.MovingTransitionType = -1
				self.MovingTransitionCursor = 1
			end

			local newDist = self.GetDampingBezierPoint(self.MovingTransitionCursor) * self.MovingTargetDist
			local deltaDist = newDist - self.MovingTransitionDist
			self.MovingTransitionDist = newDist
			newPos = currPos + deltaDist
		elseif not self.MovingStart and self.MinLaunchSpeed < math.abs(self.MovingSpeed) then
			if minPos < currPos and currPos < maxPos then
				local maxDistLower = math.abs(minPos - currPos) + self.DragBounceNorm
				local maxDistUpper = math.abs(maxPos - currPos) + self.DragBounceNorm
				self.MovingTargetDist, self.MovingTargetTime = self.MomentumSpeed(self.MovingSpeed, maxDistLower, maxDistUpper, self.MaxLaunchSpeed)

				if snapDist ~= 0 then
					local snapTargetDist = self.Round((self.MovingTargetDist + currPos) / snapDist) * snapDist - currPos
					self.MovingTargetDist, self.MovingTargetTime = self.MomentumSpeed(self.MovingSpeed, maxDistLower, maxDistUpper, self.MaxLaunchSpeed, snapTargetDist)
				end

				self.MovingTransitionCursor = 0
				self.MovingTransitionType = 0
			end

			self.MovingSpeed = 0
			self.MovingCurrentDelta = 0
			self.MovingTotalDelta = 0
		elseif not self.MovingStart then
			local transitionType = 1
			local cursor = 0
			local factor = 1

			if currPos < minPos then
				self.MovingTransitionType = transitionType
				self.MovingTransitionCursor = 0
				self.MovingTransitionDist = 0
				self.MovingTargetDist = minPos - currPos
				self.MovingTargetTime = self.DragBounceTime * math.abs(self.MovingTargetDist) / self.DragBounceNorm
			elseif maxPos < currPos then
				self.MovingTransitionType = transitionType
				self.MovingTransitionCursor = 0
				self.MovingTransitionDist = 0
				self.MovingTargetDist = maxPos - currPos
				self.MovingTargetTime = self.DragBounceTime * math.abs(self.MovingTargetDist) / self.DragBounceNorm
			elseif snapDist ~= 0 then
				local snapTargetDist = self.Round(currPos / snapDist) * snapDist - currPos

				if math.abs(snapTargetDist) > 0.01 then
					self.MovingTransitionType = transitionType
					self.MovingTransitionCursor = 0
					self.MovingTransitionDist = 0
					self.MovingTargetDist = snapTargetDist
					self.MovingTargetTime = self.DragBounceTime * math.abs(self.MovingTargetDist) / self.DragBounceNorm
				end
			end
		else
			if dt ~= 0 then
				self.MovingSpeed = self.MovingCurrentDelta / dt
			end

			newPos = currPos + self.MovingCurrentDelta

			if self.DragBounceNorm ~= 0 then
				if newPos < minPos then
					local dampingOffset = ((currPos - minPos) * self.DampingOutsideFactor + self.MovingCurrentDelta) / self.DampingOutsideFactor
					newPos = minPos + math.max(dampingOffset, -self.DragBounceNorm)
				elseif maxPos < newPos then
					local dampingOffset = ((currPos - maxPos) * self.DampingOutsideFactor + self.MovingCurrentDelta) / self.DampingOutsideFactor
					newPos = maxPos + math.min(dampingOffset, self.DragBounceNorm)
				end
			end
		end

		self.MovingTransitionLast = transitionTypeLast
		self.MovingDuration = self.MovingDuration + dt

		return newPos
	end

	function self.DragTo(currPos, wantedPos)
		local targetDist = wantedPos - currPos
		local abstargetDist = math.abs(targetDist)
		self.MovingTargetDist, self.MovingTargetTime = self.MomentumDist(targetDist, abstargetDist, abstargetDist)
		self.MovingTransitionCursor = 0
		self.MovingTransitionType = 2
		self.MovingTransitionDist = 0
	end

	function self.DragWithSnap(currPos, snapDist)
		local snappedPos = self.Round(currPos / snapDist) * snapDist
		local targetPos = snappedPos + snapDist

		self.DragTo(currPos, targetPos)
	end

	function self.MomentumSpeed(speed, maxDistLower, maxDistUpper, maxSpeed, forcedDist)
		local friction = self.MomentumFriction
		local absSpeed = math.abs(speed)

		if maxSpeed then
			absSpeed = math.min(absSpeed, maxSpeed)
		end

		local newDist = absSpeed * absSpeed / friction / 1000

		if forcedDist then
			newDist = math.abs(forcedDist)
		end

		if self.ClampMomentumDist then
			if speed > 0 and maxDistUpper < newDist then
				absSpeed = absSpeed * maxDistUpper / newDist
				newDist = maxDistUpper
			elseif speed < 0 and maxDistLower < newDist then
				absSpeed = absSpeed * maxDistLower / newDist
				newDist = maxDistLower
			end
		end

		if speed < 0 then
			newDist = -newDist
		end

		local bezierSpeedScale = self.GetDampingBezierTangent(0) * math.abs(newDist)
		local bezierTimeScale = bezierSpeedScale / absSpeed
		local newTime = bezierTimeScale

		return newDist, newTime
	end

	function self.MomentumDist(dist, maxDistLower, maxDistUpper)
		local speed = math.sqrt(math.abs(dist) * 1000 * self.MomentumFriction)

		if dist < 0 then
			speed = -speed
		end

		return self.MomentumSpeed(speed, maxDistLower, maxDistUpper)
	end

	function self.GetDampingBezierPoint(cursor)
		local res = self.DampingBezierValA * math.pow(1 - cursor, 3) + self.DampingBezierValB * 3 * math.pow(1 - cursor, 2) * cursor + self.DampingBezierValC * 3 * (1 - cursor) * cursor * cursor + self.DampingBezierValD * math.pow(cursor, 3)

		return res
	end

	function self.GetDampingBezierTangent(cursor)
		local invCursor = 1 - cursor
		local res = 3 * (self.DampingBezierValA * -invCursor * invCursor + self.DampingBezierValB * invCursor * (invCursor - 2 * cursor) + self.DampingBezierValC * cursor * (2 * invCursor - cursor) + self.DampingBezierValD * cursor * cursor)

		return res
	end

	function self.Round(num, numDecimalPlaces)
		local mult = 10^(numDecimalPlaces or 0)

		return math.floor(num * mult + 0.5) / mult
	end

	return self
end

function PreloadWidgetMenuData(widgetData)
	if widgetData.ItemsList then
		for _, v in pairs(widgetData.ItemsList) do
			WIDGET_PreloadWidget(v)
		end
	end

	if widgetData.ItemPatternsWidgetData then
		for _, v in pairs(widgetData.ItemPatternsWidgetData) do
			WIDGET_PreloadWidget(v.WidgetData)
		end
	end
end

WIDGET_RegisterWidgetType("Menu", NewWidgetMenuInstance, PreloadWidgetMenuData)
