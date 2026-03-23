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

function NewWidgetTabInstance(tabData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	tabData = tabData or {}
	self.WidgetType = "Tab"
	self.WidgetData = tabData
	self.WidgetBinding = NewWidgetBinding(self, tabData.Label)

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride or tabData.IsVisible, alphaOverride or tabData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(tabData.LocalPosition, tabData.LocalAngle, tabData.LocalScale, isVisibleOverride or tabData.IsVisible, alphaOverride or tabData.Alpha)
	end

	if tabData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, tabData.TweensData)
	end

	self.WidgetBinding.AddSubWidgetsData(tabData.SubWidgets)

	self.ChoiceMenuLabel = tabData.ChoiceMenuLabel or "ChoiceMenu"
	self.ChoiceItemWidgetData = tabData.ChoiceItemWidgetData
	self.ChoiceItemTextWidgetLabelPath = tabData.ChoiceItemTextWidgetLabelPath
	self.ContentSpacing = tabData.ContentSpacing or 0
	self.ContentCount = tabData.ContentCount or 1
	self.HalfVisibleRange = ((tabData.ContentCount or 1) - 1) * (tabData.ContentSpacing or 0) * 0.5
	self.DefaultItemIndex = tabData.DefaultItemIndex or 1
	self.OnContentWidgetSetupCallback = nil
	self.OnContentWidgetClearCallback = nil
	self.OnControlledEntryCallback = nil
	self.IsJustCreated = false
	self.IsControlEnabled = false
	self.ContentEntriesList = {}
	self.ControlledContentEntry = nil
	self.PulseTweensList = {}

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:TabCreate")

		if self.WidgetData.EntriesList then
			self.AddEntriesData(self.WidgetData.EntriesList)
		end

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()

		local choiceMenuWidgetInstance = self.GetChoiceMenuWidgetInstance()

		if choiceMenuWidgetInstance then
			choiceMenuWidgetInstance.SetMainItemIndex(self.DefaultItemIndex)

			choiceMenuWidgetInstance.IgnoreItemSelection = true
		end

		self.IsJustCreated = true

		self.WidgetBinding.Create()
	end

	function self.Destroy()
		if self.OnContentWidgetClearCallback then
			for k, v in ipairs(self.ContentEntriesList) do
				if v.WidgetInstance then
					self.OnContentWidgetClearCallback(v.WidgetInstance)
				end
			end
		end

		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:TabDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		_CScript.S0739085425373811416208320234985()
	end

	function self.IsReady()
		return self.WidgetBinding.AreSubWidgetsReady()
	end

	function self.GetChoiceMenuWidgetInstance()
		return self.WidgetBinding.GetSubWidgetByLabel(self.ChoiceMenuLabel)
	end

	function self.AddEntryData(choiceNameText, contentWidgetData, contentMatrixOverride, contentLabelSuffix)
		local choiceMenuWidget = self.GetChoiceMenuWidgetInstance()
		local choiceItemWidget = choiceMenuWidget.AddItemData(self.ChoiceItemWidgetData)

		if choiceItemWidget and self.ChoiceItemTextWidgetLabelPath then
			local choiceTextWidget = choiceItemWidget.WidgetBinding.GetSubWidgetByLabelPath(self.ChoiceItemTextWidgetLabelPath)

			if choiceTextWidget then
				choiceTextWidget.SetText(choiceNameText)
			end
		end

		table.insert(self.ContentEntriesList, {
			WidgetData = contentWidgetData,
			ChoiceItemWidget = choiceItemWidget,
			MatrixOverride = contentMatrixOverride,
			ContentPosition = -(#self.ContentEntriesList) * self.ContentSpacing,
			ContentLabelSuffix = contentLabelSuffix
		})

		return choiceItemWidget
	end

	function self.AddEntriesData(entriesDataList)
		local choiceMenuWidgetInstance = self.GetChoiceMenuWidgetInstance()

		repeat
			for _, v in pairs(entriesDataList) do
				local contentMatrixOverride = nil

				if v.ContentLocalPosition or v.ContentLocalAngle or v.ContentLocalScale then
					contentMatrixOverride = _FFILocalFuncs[146](v.ContentLocalPosition or Vector4(), v.ContentLocalAngle, v.ContentLocalScale)
				end

				self.AddEntryData(v.ChoiceNameText, v.ContentWidgetData, contentMatrixOverride, v.ContentLabelSuffix)
			end
		until not choiceMenuWidgetInstance or not choiceMenuWidgetInstance.CanScrollLoop or not choiceMenuWidgetInstance.IsItemNeededToLoopProperly()
	end

	function self.AddEntryFromPattern(choiceNameText, contentPatternName, contentLabelSuffix)
		local contentPatternData = self.WidgetData.ContentPatternsWidgetData and self.WidgetData.ContentPatternsWidgetData[contentPatternName] or nil

		if contentPatternData then
			local contentMatrixOverride = nil

			if contentPatternData.ContentLocalPosition or contentPatternData.ContentLocalAngle or contentPatternData.ContentLocalScale then
				contentMatrixOverride = _FFILocalFuncs[146](contentPatternData.ContentLocalPosition or Vector4(), contentPatternData.ContentLocalAngle, contentPatternData.ContentLocalScale)
			end

			return self.AddEntryData(choiceNameText, contentPatternData.ContentWidgetData, contentMatrixOverride, contentLabelSuffix)
		end

		return nil
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:TabUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		if self.IsJustCreated then
			if self.WidgetBinding.ParentWidget == nil or self.WidgetBinding.ParentWidget.WidgetType ~= "Menu" and self.WidgetBinding.ParentWidget.WidgetType ~= "Tab" then
				self.SetIsControlEnabled(true)
			end

			self.IsJustCreated = false
		end

		self.UpdateChoice()
		self.UpdatePulse(dt)
		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.UpdateMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:TabUpdateMatrix")
		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsMatrix()
	end

	function self.UpdateChoice()
		local choiceMenuWidgetInstance = self.GetChoiceMenuWidgetInstance()

		if choiceMenuWidgetInstance then
			local itemIndex, progressCursor = choiceMenuWidgetInstance.GetMainItemIndex()
			local scrollPosition = (itemIndex - 1 + progressCursor * 0.5) * self.ContentSpacing
			local canLoop = choiceMenuWidgetInstance.CanScrollLoop

			for k, v in ipairs(self.ContentEntriesList) do
				local contentPosition = scrollPosition + v.ContentPosition

				if canLoop then
					contentPosition = self.ComputeLoopContentPosition(contentPosition)
				end

				if not v.WidgetInstance and self.IsContentPositionInCreateRange(contentPosition, false) then
					v.WidgetInstance = self.WidgetBinding.AddSubWidgetData(v.WidgetData, v.MatrixOverride)

					if v.ContentLabelSuffix then
						v.WidgetInstance.WidgetBinding.Label = v.WidgetInstance.WidgetBinding.Label .. v.ContentLabelSuffix
					end

					if self.OnContentWidgetSetupCallback and v.WidgetInstance then
						self.OnContentWidgetSetupCallback(v.WidgetInstance)
					end
				elseif v.WidgetInstance and not self.IsContentPositionInCreateRange(contentPosition, true) then
					if self.OnContentWidgetClearCallback and v.WidgetInstance then
						self.OnContentWidgetClearCallback(v.WidgetInstance)
					end

					self.WidgetBinding.RemoveSubWidget(v.WidgetInstance)

					v.WidgetInstance = nil
				end

				if self.ChoiceItemTextWidgetLabelPath then
					local alpha = EaseLinear(math.max(1 - v.ChoiceItemWidget.BlendToExtraVisibleRange, 0), 0, 0.5, 1)

					if itemIndex == k then
						alpha = EaseInCubic(1 - math.abs(progressCursor), 0.5, 1, 1)
					end

					local choiceTextWidget = v.ChoiceItemWidget.WidgetBinding.GetSubWidgetByLabelPath(self.ChoiceItemTextWidgetLabelPath)

					if choiceTextWidget then
						choiceTextWidget.UITransparencyAlpha = (choiceTextWidget.WidgetData.UITransparencyAlpha or 1) * alpha
					end
				end

				if v.WidgetInstance then
					local visibilityCursor = math.min(math.abs(contentPosition) / self.HalfVisibleRange, 1)
					visibilityCursor = EaseInExpo(visibilityCursor, 0, 1, 1)
					local forwardOffset = visibilityCursor * -70
					local posOffset = choiceMenuWidgetInstance.IsHorizontalLayout and Vector4(contentPosition, 0, forwardOffset) or Vector4(0, contentPosition, forwardOffset)
					v.WidgetInstance.WidgetBinding.LocalMatrix.T = v.WidgetInstance.WidgetBinding.InitLocalMatrix.T + posOffset

					v.WidgetInstance.WidgetBinding.SetLocalScale(_FFILocalFuncs[119](v.WidgetInstance.WidgetBinding.InitLocalMatrix) * math.max(1 - visibilityCursor, 0.05))
				end
			end

			if self.IsControlEnabled then
				local absProgressCursor = math.abs(progressCursor)
				local candidateContentEntry = self.ContentEntriesList[itemIndex]

				if absProgressCursor < 0.1 or candidateContentEntry == self.ControlledContentEntry and absProgressCursor < 0.2 then
					if candidateContentEntry ~= self.ControlledContentEntry then
						if math.abs(choiceMenuWidgetInstance.ScrollingSpeed) < 10 then
							self.SetControlledContentEntry(candidateContentEntry)
						else
							self.SetControlledContentEntry(nil)
						end
					end
				else
					self.SetControlledContentEntry(nil)
				end
			end
		end
	end

	function self.ComputeLoopContentPosition(contentPosition)
		local maxContentIndex = #self.ContentEntriesList - 1

		if maxContentIndex > 0 then
			local contentRange = (maxContentIndex + 1) * self.ContentSpacing
			contentPosition = math.fmod(contentPosition, contentRange)

			if contentPosition > contentRange * 0.5 then
				contentPosition = contentPosition - contentRange
			elseif contentPosition < contentRange * -0.5 then
				contentPosition = contentPosition + contentRange
			end
		end

		return contentPosition
	end

	function self.IsContentPositionInCreateRange(contentPosition, withAntiHysteresisTolerence)
		local halfRange = self.HalfVisibleRange

		if withAntiHysteresisTolerence then
			halfRange = halfRange + 1
		end

		if contentPosition <= halfRange and contentPosition >= -halfRange then
			return true
		end

		return false
	end

	function self.IsAnItemSelected(itemWidgetTypeOnly)
		local menuWidgets = {}

		self.WidgetBinding.GetSubWidgetsByType("Menu", menuWidgets)

		if #menuWidgets > 0 then
			for _, v in ipairs(menuWidgets) do
				if v.IsAnItemSelected(itemWidgetTypeOnly) then
					return true
				end
			end
		end

		return false
	end

	function self.GetSelectedItemInstance(handSide)
		local menuWidgets = {}

		self.WidgetBinding.GetSubWidgetsByType("Menu", menuWidgets)

		if #menuWidgets > 0 then
			for _, v in pairs(menuWidgets) do
				local itemInstance = v.GetSelectedItemInstance(handSide)

				if itemInstance then
					return itemInstance
				end
			end
		end

		return nil
	end

	function self.GetPointedItemInstance(handSide)
		local menuWidgets = {}

		self.WidgetBinding.GetSubWidgetsByType("Menu", menuWidgets)

		if #menuWidgets > 0 then
			for _, v in pairs(menuWidgets) do
				local itemInstance = v.GetPointedItemInstance(handSide)

				if itemInstance then
					return itemInstance
				end
			end
		end

		return nil
	end

	function self.UpdateInput(deltaTime, userLua, controllerInput, pauseControl, pointersContext)
		_CScript.S07370095462542705278295602349857("Widget:TabUpdateInput")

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

		local menuWidgets = {}

		self.WidgetBinding.GetSubWidgetsByType("Menu", menuWidgets)

		if #menuWidgets > 0 then
			for _, v in ipairs(menuWidgets) do
				v.UpdateInput(deltaTime, userLua, controllerInput, pauseControl, pointersContext)
			end
		end

		_CScript.S0739085425373811416208320234985()
	end

	function self.SetIsControlEnabled(isControlEnabled)
		if isControlEnabled ~= self.IsControlEnabled then
			local choiceMenuWidgetInstance = self.GetChoiceMenuWidgetInstance()

			if choiceMenuWidgetInstance then
				choiceMenuWidgetInstance.SetIsControlEnabled(isControlEnabled)
			end

			if not isControlEnabled then
				self.SetControlledContentEntry(nil)
			end

			self.IsControlEnabled = isControlEnabled
		end
	end

	function self.SetControlledContentEntry(contentEntry)
		if self.ControlledContentEntry ~= contentEntry then
			if self.ControlledContentEntry then
				if self.OnControlledEntryCallback then
					self:OnControlledEntryCallback(self.ControlledContentEntry, false)
				end

				if self.ControlledContentEntry.WidgetInstance and self.ControlledContentEntry.WidgetInstance.SetIsControlEnabled then
					self.ControlledContentEntry.WidgetInstance.SetIsControlEnabled(false)
				end
			end

			self.ControlledContentEntry = contentEntry

			if contentEntry then
				if contentEntry.WidgetInstance and contentEntry.WidgetInstance.SetIsControlEnabled then
					contentEntry.WidgetInstance.SetIsControlEnabled(true)
				end

				if self.OnControlledEntryCallback then
					self:OnControlledEntryCallback(contentEntry, true)
				end

				if self.ChoiceItemTextWidgetLabelPath then
					local choiceTextWidget = contentEntry.ChoiceItemWidget.WidgetBinding.GetSubWidgetByLabelPath(self.ChoiceItemTextWidgetLabelPath)

					if choiceTextWidget then
						local pulseTween = NewTweenPlayer({
							Time = 0.3,
							Keys = {
								S = {
									1,
									1,
									{
										"EaseOnePulse",
										0.3
									}
								}
							}
						}, choiceTextWidget, function (subject, keyValueTweenResults)
							subject.WidgetBinding.SetLocalScale(_FFILocalFuncs[119](subject.WidgetBinding.InitLocalMatrix) * keyValueTweenResults.S)
						end)

						pulseTween.Play()
						table.insert(self.PulseTweensList, pulseTween)
					end
				end
			end
		end
	end

	function self.UpdatePulse(dt)
		for k, v in ipairs(self.PulseTweensList) do
			if v.Update(dt) then
				table.remove(self.PulseTweensList, k)

				break
			end
		end
	end

	function self.GetStateMemory()
		local choiceMenuWidget = self.GetChoiceMenuWidgetInstance()

		if choiceMenuWidget then
			return {
				DefaultItemIndex = choiceMenuWidget.GetMainItemIndex()
			}
		end

		return nil
	end

	function self.SetStateMemory(stateMemory)
		self.DefaultItemIndex = stateMemory.DefaultItemIndex
	end

	return self
end

function PreloadWidgetTabData(widgetData)
	if widgetData.ChoiceItemWidgetData then
		WIDGET_PreloadWidget(widgetData.ChoiceItemWidgetData)
	end

	if widgetData.ContentPatternsWidgetData then
		for _, v in pairs(widgetData.ContentPatternsWidgetData) do
			WIDGET_PreloadWidget(v.ContentWidgetData)
		end
	end

	if widgetData.EntriesList then
		for _, v in pairs(widgetData.EntriesList) do
			WIDGET_PreloadWidget(v.ContentWidgetData)
		end
	end
end

WIDGET_RegisterWidgetType("Tab", NewWidgetTabInstance, PreloadWidgetTabData)
