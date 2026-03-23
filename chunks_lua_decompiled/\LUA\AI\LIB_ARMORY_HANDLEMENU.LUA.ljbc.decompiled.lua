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

function NewMenuItem(itemIndex, scrollingPosition, itemStrategy, itemValue)
	local self = {
		ItemIndex = itemIndex,
		ScrollingPosition = scrollingPosition or 0,
		ItemStrategy = itemStrategy,
		ItemValue = itemValue,
		IsCreated = false,
		IsSelected = false,
		IsGrabbed = false,
		OpeningCursor = 0,
		LocalMatrix = Matrix(),
		IsEmpty = itemStrategy == nil
	}

	function self.Create()
		if not self.IsCreated then
			if self.ItemStrategy and self.ItemStrategy.Create then
				self.ItemStrategy.Create(self)
			end

			self.IsCreated = true
		end
	end

	function self.Destroy()
		if self.IsCreated then
			if self.ItemStrategy and self.ItemStrategy.Destroy then
				self.ItemStrategy.Destroy(self)
			end

			self.IsCreated = false
		end
	end

	function self.UpdateState(dt, strategyParams)
		if not self.IsCreated then
			return
		end

		if self.ItemStrategy and self.ItemStrategy.UpdateState then
			self.ItemStrategy.UpdateState(self, dt, strategyParams)
		end
	end

	function self.UpdateMatrix(parentMatrix)
		if not self.IsCreated then
			return
		end

		if self.ItemStrategy and self.ItemStrategy.UpdateMatrix then
			local finalMatrix = self.LocalMatrix * parentMatrix

			self.ItemStrategy.UpdateMatrix(self, finalMatrix)
		end
	end

	function self.Select(fromInit)
		if not self.IsSelected then
			self.IsSelected = true

			if self.ItemStrategy and self.ItemStrategy.Select then
				self.ItemStrategy.Select(self, fromInit)
			end

			self.CreateOrDestroy()
		end
	end

	function self.Unselect()
		if self.IsSelected then
			self.IsSelected = false

			if self.ItemStrategy and self.ItemStrategy.Unselect then
				self.ItemStrategy.Unselect(self, fromInit)
			end

			self.CreateOrDestroy()
		end
	end

	function self.SetIsUsed(isUsed)
		if self.IsUsed ~= isUsed then
			self.IsUsed = isUsed
		end
	end

	function self.SetIsLocked(isLocked)
		if self.IsLocked ~= isLocked then
			self.IsLocked = isLocked
		end
	end

	function self.SetOpeningCursor(openingCursor)
		if self.OpeningCursor ~= openingCursor then
			self.OpeningCursor = openingCursor

			self.CreateOrDestroy()
		end
	end

	function self.CreateOrDestroy()
		if self.OpeningCursor > 0 or self.IsSelected then
			self.Create()
		else
			self.Destroy()
		end
	end

	function self.IsReady()
		return self.ItemStrategy == nil or self.ItemStrategy.IsReady == nil or self.ItemStrategy.IsReady()
	end

	return self
end

function NewMenu(menuData)
	local self = {
		MenuData = menuData or {}
	}
	self.MenuData.ShowingDuration = self.MenuData.ShowingDuration or 0.25
	self.MenuData.HiddingDuration = self.MenuData.HiddingDuration or 0.25
	self.MenuData.OpeningDuration = self.MenuData.OpeningDuration or 0.15
	self.MenuData.ClosingDuration = self.MenuData.ClosingDuration or 0.15
	self.MenuData.ItemsScrollingRadius = self.MenuData.ItemsScrollingRadius or 8
	self.MenuData.ItemsCountOnCircle = self.MenuData.ItemsCountOnCircle or 3
	self.MenuData.ItemsScrollingSpacing = math.pi * 2 / self.MenuData.ItemsCountOnCircle
	self.MenuItems = {}
	self.SelectedItem = nil
	self.UsedItem = nil
	self.ItemsScrollingPosition = 0
	self.ItemsScrollingTargetPosition = 0
	self.SelectedCursor = 0
	self.ShowingCursor = 0
	self.OpeningCursor = 0
	self.MenuState = "Hidden"
	self.IsWaitingForRelaseStick = {}
	self.ShowIntention = nil
	self.OpenIntention = nil
	self.SelectedItemWhenOpened = nil

	function self.AddItem(itemStrategy, itemValue)
		local item = NewMenuItem(#self.MenuItems + 1, #self.MenuItems * self.MenuData.ItemsScrollingSpacing, itemStrategy, itemValue)

		table.insert(self.MenuItems, item)

		return item
	end

	function self.Destroy()
		for _, v in pairs(self.MenuItems) do
			v.Destroy()
		end
	end

	function self.SetShowIntention(wantToShow)
		self.ShowIntention = wantToShow
	end

	function self.SetOpenIntention(wantToOpen)
		self.OpenIntention = wantToOpen
	end

	function self.SelectItem(item, moveSign)
		if self.SelectedItem ~= item then
			if self.SelectedItem then
				self.SelectedItem.Unselect()
			end

			local isInstant = moveSign == 0

			if item then
				item.Select(isInstant)
			end

			local targetScrollingPosition = 0

			if item then
				targetScrollingPosition = -item.ScrollingPosition
			end

			if isInstant then
				self.SetItemsScrollingTargetPosition(targetScrollingPosition, true)
				self.SetSelectedCursor(1)
			else
				local totalRange = #self.MenuItems * self.MenuData.ItemsScrollingSpacing
				local halfRange = totalRange * 0.5
				local scrollingPositionModulo = math.fmod(self.ItemsScrollingPosition, totalRange)
				local targetDistanceModulo = targetScrollingPosition - scrollingPositionModulo

				if targetDistanceModulo < -halfRange then
					targetDistanceModulo = targetDistanceModulo + totalRange
				elseif halfRange < targetDistanceModulo then
					targetDistanceModulo = targetDistanceModulo - totalRange
				end

				targetScrollingPosition = self.ItemsScrollingPosition + targetDistanceModulo
				moveSign = moveSign or targetDistanceModulo < 0 and 1 or -1

				if moveSign < 0 then
					if targetDistanceModulo < 0 then
						targetScrollingPosition = targetScrollingPosition + totalRange
					end
				elseif targetDistanceModulo > 0 then
					targetScrollingPosition = targetScrollingPosition - totalRange
				end

				self.SetItemsScrollingTargetPosition(targetScrollingPosition)
				self.SetSelectedCursor(0)
			end

			self.SelectedItem = item

			if self.OnItemSelected then
				self.OnItemSelected(item)
			end
		end
	end

	function self.SelectDefaultItem(itemValue)
		local defaultItem = self.MenuItems[1]

		if itemValue then
			for _, v in pairs(self.MenuItems) do
				if v.ItemValue == itemValue then
					defaultItem = v

					break
				end
			end
		end

		if defaultItem and defaultItem.IsLocked then
			for _, v in pairs(self.MenuItems) do
				if not v.IsLocked then
					defaultItem = v

					break
				end
			end
		end

		self.SelectItem(defaultItem, 0)
	end

	function self.SetUsedItem(item)
		if self.UsedItem ~= item then
			if self.UsedItem then
				self.UsedItem.SetIsUsed(false)
			end

			if item then
				item.SetIsUsed(true)
			end

			self.UsedItem = item
		end
	end

	function self.SetItemsScrollingPosition(scrollingPosition, applyOnTargetScrollingTargetPosition)
		if self.ItemsScrollingPosition ~= scrollingPosition then
			self.ItemsScrollingPosition = scrollingPosition

			self.ComputeItemsLocalMatrix()
		end
	end

	function self.SetItemsScrollingTargetPosition(scrollingTargetPosition, applyOnScrollingPosition)
		if self.ItemsScrollingTargetPosition ~= scrollingTargetPosition or applyOnScrollingPosition and self.ItemsScrollingPosition ~= scrollingTargetPosition then
			self.ItemsScrollingTargetPosition = scrollingTargetPosition

			if applyOnScrollingPosition then
				self.SetItemsScrollingPosition(scrollingTargetPosition)
			end
		end
	end

	function self.UpdateItemsScrollingPosition(dt)
		if self.SelectedItem and self.ItemsScrollingTargetPosition ~= self.ItemsScrollingPosition then
			if math.abs(self.ItemsScrollingPosition - self.ItemsScrollingTargetPosition) < 0.01 then
				self.SetItemsScrollingPosition(self.ItemsScrollingTargetPosition)
			else
				self.SetItemsScrollingPosition(DampIIR(self.ItemsScrollingPosition, self.ItemsScrollingTargetPosition, 0.075, dt))
			end
		end
	end

	function self.ComputeLoopScrollingPosition(scrollingPosition)
		if #self.MenuItems > 0 then
			local scrollingRange = #self.MenuItems * self.MenuData.ItemsScrollingSpacing
			scrollingPosition = math.fmod(scrollingPosition, scrollingRange)

			if scrollingPosition > scrollingRange * 0.5 then
				scrollingPosition = scrollingPosition - scrollingRange
			elseif scrollingPosition < scrollingRange * -0.5 then
				scrollingPosition = scrollingPosition + scrollingRange
			end
		end

		return scrollingPosition
	end

	function self.ComputeItemsLocalMatrix()
		local growingScrollingRange = math.pi * 1.75
		local radiusScale = self.OpeningCursor

		for k, v in pairs(self.MenuItems) do
			local scrollingPosition = self.ComputeLoopScrollingPosition(self.ItemsScrollingPosition + v.ScrollingPosition)
			local itemScale = 1 - math.max(0, math.abs(scrollingPosition) / growingScrollingRange)
			local ellipseRatio = 0.75
			local localPosition = Vector4(math.sin(scrollingPosition) * self.MenuData.ItemsScrollingRadius, -math.cos(scrollingPosition) * self.MenuData.ItemsScrollingRadius * ellipseRatio)
			localPosition.y = localPosition.y + self.MenuData.ItemsScrollingRadius * ellipseRatio
			local localMatrix = Matrix()
			localMatrix.T = localPosition * radiusScale
			localMatrix.T.z = EaseOutExpo(1 - itemScale, 0, 1, 1) * 5
			v.LocalMatrix = localMatrix * EaseInExpo(math.max(itemScale, 0.01), 0.6, 0.4, 1)
		end
	end

	function self.AreItemsReady()
		for _, v in pairs(self.MenuItems) do
			if not v.IsReady() then
				return false
			end
		end

		return true
	end

	function self.SetSelectedCursor(selectedCursor)
		if self.SelectedCursor ~= selectedCursor then
			if self.OnSelectedCursorChange then
				self.OnSelectedCursorChange(selectedCursor, self.SelectedCursor)
			end

			self.SelectedCursor = selectedCursor
		end
	end

	function self.SetShowingCursor(showingCursor)
		if self.ShowingCursor ~= showingCursor then
			if self.OnShowingCursorChange then
				self.OnShowingCursorChange(showingCursor, self.ShowingCursor)
			end

			self.ShowingCursor = showingCursor
		end
	end

	function self.SetOpeningCursor(openingCursor)
		if self.OpeningCursor ~= openingCursor then
			if self.OnOpeningCursorChange then
				self.OnOpeningCursorChange(openingCursor, self.OpeningCursor)
			end

			for _, v in pairs(self.MenuItems) do
				v.SetOpeningCursor(openingCursor)
			end

			self.OpeningCursor = openingCursor

			self.ComputeItemsLocalMatrix()
		end
	end

	function self.TryNavigateToRight()
		if self.SelectedItem and #self.MenuItems > 1 then
			local itemIndex = self.SelectedItem.ItemIndex + 1

			for i = 1, #self.MenuItems do
				if itemIndex > #self.MenuItems then
					itemIndex = 1
				end

				if not self.MenuItems[itemIndex].IsEmpty then
					break
				else
					itemIndex = itemIndex + 1
				end
			end

			if self.SelectedItem.ItemIndex ~= itemIndex then
				self.SelectItem(self.MenuItems[itemIndex], 1)
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Armory_Character_Switch")
			end
		end
	end

	function self.TryNavigateToLeft()
		if self.SelectedItem and #self.MenuItems > 1 then
			local itemIndex = self.SelectedItem.ItemIndex - 1

			for i = 1, #self.MenuItems do
				if itemIndex < 1 then
					itemIndex = #self.MenuItems
				end

				if not self.MenuItems[itemIndex].IsEmpty then
					break
				else
					itemIndex = itemIndex - 1
				end
			end

			if self.SelectedItem.ItemIndex ~= itemIndex then
				self.SelectItem(self.MenuItems[itemIndex], -1)
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Armory_Character_Switch")
			end
		end
	end

	function self.SetMenuState(state)
		if state ~= self.MenuState then
			if state == "Hidden" then
				self.SetShowingCursor(0)
				self.SetOpeningCursor(0)
			elseif state == "Showing" then
				-- Nothing
			elseif state == "Shown" then
				self.SetShowingCursor(1)
				self.SetOpeningCursor(0)
			elseif state == "Opening" then
				self.SetOpeningCursor(math.max(self.OpeningCursor, 0.01))
			elseif state == "Opened" then
				self.IsWaitingForRelaseStick = {}

				self.SetOpeningCursor(1)

				self.SelectedItemWhenOpened = self.SelectedItem
			elseif state == "Closing" then
				if self.UsedItem then
					self.SelectItem(self.UsedItem)
				elseif self.SelectedItem and self.SelectedItem.IsLocked then
					self.SelectItem(self.SelectedItemWhenOpened)
				end
			elseif state == "Hidding" then
				-- Nothing
			end

			self.MenuState = state
		end
	end

	function self.UpdateMenuState(dt, hand, params)
		if self.MenuState == "Hidden" then
			if self.ShowIntention and self.SelectedItem and self.SelectedItem.IsReady() then
				self.SetMenuState("Showing")
			end
		elseif self.MenuState == "Showing" then
			if self.MenuData.ShowingDuration ~= 0 then
				self.SetShowingCursor(math.min(self.ShowingCursor + dt / self.MenuData.ShowingDuration, 1))
			else
				self.SetShowingCursor(1)
			end

			if not self.ShowIntention then
				self.SetMenuState("Hidding")
			elseif self.ShowingCursor >= 1 then
				self.SetMenuState("Shown")
			end
		elseif self.MenuState == "Shown" then
			self.UpdateItemsScrollingPosition(dt)

			if not self.ShowIntention or not self.SelectedItem or not self.SelectedItem.IsReady() then
				self.SetMenuState("Hidding")
			elseif self.OpenIntention then
				self.SetMenuState("Opening")
			end
		elseif self.MenuState == "Opening" then
			if self.AreItemsReady() then
				if self.MenuData.OpeningDuration ~= 0 then
					self.SetOpeningCursor(math.min(self.OpeningCursor + dt / self.MenuData.OpeningDuration, 1))
				else
					self.SetOpeningCursor(1)
				end
			end

			if not self.OpenIntention then
				self.SetMenuState("Closing")
			elseif self.OpeningCursor >= 1 then
				self.SetMenuState("Opened")
			end
		elseif self.MenuState == "Opened" then
			self.UpdateMenuInput(dt, hand)
			self.UpdateItemsScrollingPosition(dt)

			if not self.OpenIntention then
				self.SetMenuState("Closing")
			end
		elseif self.MenuState == "Closing" then
			if self.MenuData.ClosingDuration ~= 0 then
				self.SetOpeningCursor(math.max(self.OpeningCursor - dt / self.MenuData.ClosingDuration, 0))
			else
				self.SetOpeningCursor(0)
			end

			self.UpdateItemsScrollingPosition(dt)

			if self.OpenIntention then
				self.SetMenuState("Opening")
			elseif self.OpeningCursor <= 0 then
				self.SetMenuState("Shown")
			end
		elseif self.MenuState == "Hidding" then
			if self.MenuData.HiddingDuration ~= 0 then
				self.SetShowingCursor(math.max(self.ShowingCursor - dt / self.MenuData.HiddingDuration, 0))
			else
				self.SetShowingCursor(0)
			end

			if self.ShowingCursor <= 0 then
				self.SetMenuState("Hidden")
			end
		end

		for _, v in pairs(self.MenuItems) do
			v.UpdateState(dt, params)
		end

		if self.SelectedItem and self.SelectedCursor < 1 then
			self.SetSelectedCursor(math.min(self.SelectedCursor + dt / 0.25, 1))
		end
	end

	function self.UpdateMenuMatrix(parentMatrix)
		for _, v in pairs(self.MenuItems) do
			v.UpdateMatrix(parentMatrix)
		end
	end

	function self.UpdateMenuInput(dt, hand)
		if hand and _CScript.S095209712121016804594074023498570398425146325278() == 0 then
			local stickInput = nil

			if INPUT_IsPadMode() then
				stickInput = INPUT_UTILS_MergeSticks(INPUT_StickGet(1), INPUT_StickGet(2), INPUT_GetDPadAsStick())
			else
				stickInput = INPUT_StickGet(hand)

				if INPUT_IsTrackPad(hand) then
					stickInput = INPUT_IsButtonPressed(hand, 4) and stickInput or Vector4()
				end
			end

			stickInput = INPUT_UTILS_ProcessStickDirJustPressed(stickInput, self.IsWaitingForRelaseStick, false)

			if stickInput.x < 0 then
				self.TryNavigateToLeft()
			elseif stickInput.x > 0 then
				self.TryNavigateToRight()
			end
		end
	end

	return self
end
