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

function NewWidgetItemInstance(itemData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	itemData = itemData or {}
	self.WidgetType = "Item"
	self.WidgetData = itemData
	self.WidgetBinding = NewWidgetBinding(self, itemData.Label)

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride or itemData.IsVisible, alphaOverride or itemData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(itemData.LocalPosition, itemData.LocalAngle, itemData.LocalScale, isVisibleOverride or itemData.IsVisible, alphaOverride or itemData.Alpha)
	end

	if itemData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, itemData.TweensData)
	end

	self.WidgetBinding.AddSubWidgetsData(itemData.SubWidgets)

	self.ItemIndex = nil
	self.ColPosition = nil
	self.RowPosition = nil
	self.TriggerZoneLeftBottomBack = itemData.TriggerZoneLeftBottomBack or Vector4(-10, -10, -10)
	self.TriggerZoneRightTopFront = itemData.TriggerZoneRightTopFront or Vector4(10, 10, 10)
	self.TriggerZoneHysteresisTolerence = itemData.TriggerZoneHysteresisTolerence or 1.05
	self.PointerOverBlendInDuration = itemData.PointerOverBlendInDuration or 1
	self.PointerOverBlendOutDuration = itemData.PointerOverBlendOutDuration or 1
	self.MainTemplateLabel = itemData.MainTemplateLabel or "Main"
	self.SlotWidgetLabel = itemData.SlotWidgetLabel
	self.RespawnMainTemplateAfterSelected = itemData.RespawnMainTemplateAfterSelected
	self.MainTemplatePointerOverRotation = itemData.MainTemplatePointerOverRotation
	self.MainTemplatePointerOverScale = itemData.MainTemplatePointerOverScale
	self.MainTemplatePointerOverTranslation = itemData.MainTemplatePointerOverTranslation
	self.MainTemplateIdleRotationSpeed = itemData.MainTemplateIdleRotationSpeed
	self.MainTemplateIdleHoveringTranslation = itemData.MainTemplateIdleHoveringTranslation
	self.MainTemplateIdleHoveringSpeed = itemData.MainTemplateIdleHoveringSpeed
	self.SlotFbxPointerOverAnimId = itemData.MainTemplateIdleHoveringSpeed
	self.IsMainTemplateHiddenOnLocked = itemData.IsMainTemplateHiddenOnLocked
	self.IsLockedIfUsed = itemData.IsLockedIfUsed
	self.OnPointerOverCallback = nil
	self.OnItemSelectedCallback = nil
	self.OnItemToggleCallback = nil
	self.ItemValue = itemData.ItemValue
	self.IsPointerOverByHand = {}
	self.IsPointerOver = false
	self.IsSelectedByHand = {}
	self.IsSelected = false
	self.IsToggle = false
	self.IsUsed = false
	self.IsUsedParams = nil
	self.BlendToExtraVisibleRange = -1
	self.PointerOverBlend = 0
	self.PointerOverTween = nil
	self.Lifetime = 0
	self.IsSpawned = true
	self.LockReasons = {}
	self.TriggerZoneOffset = Vector4()
	self.MainTemplateWidgetInstance = self.WidgetBinding.GetSubWidgetByLabel(self.MainTemplateLabel)
	self.SlotWidgetInstance = self.WidgetBinding.GetSubWidgetByLabel(self.SlotWidgetLabel)

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:ItemCreate")

		if self.MainTemplateWidgetInstance then
			self.MainTemplateWidgetInstance.OnSpawnedCallback = self.OnMainTemplateSpawned
		end

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.Create()
	end

	function self.Destroy()
		if self.RespawnMainTemplateAfterSelected and self.IsSelected then
			local mainTemplateWidgetInstance = self.GetMainTemplateWidgetInstance()

			if mainTemplateWidgetInstance then
				mainTemplateWidgetInstance.ForgetSpawn()
			end
		end

		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:ItemDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		self.PointerOverTween = nil

		self.Unspawn()
		_CScript.S0739085425373811416208320234985()
	end

	function self.IsReady()
		return self.WidgetBinding.AreSubWidgetsReady()
	end

	function self.GetMainTemplateWidgetInstance()
		return self.MainTemplateWidgetInstance
	end

	function self.GetSlotWidgetInstance()
		return self.SlotWidgetInstance
	end

	function self.ApplyTransformationOnWidget(widgetInstance, T, R, S)
		if widgetInstance then
			if R then
				local rotation = _FFILocalFuncs[127](widgetInstance.WidgetBinding.InitLocalMatrix)

				if initRotation:SqrNorm() ~= 0 then
					local currentQuat = _FFILocalFuncs[139](rotation)
					local rotationQuat = _FFILocalFuncs[139](R)
					rotation = _FFILocalFuncs[130](_FFILocalFuncs[132](currentQuat, rotationQuat))
				else
					rotation = R
				end

				widgetInstance.WidgetBinding.SetLocalAngle(rotation)
			end

			if S then
				local scale = _FFILocalFuncs[119](widgetInstance.WidgetBinding.InitLocalMatrix)
				scale = scale + Vector4(S, S, S)

				widgetInstance.WidgetBinding.SetLocalScale(scale)
			end

			if T then
				local translation = widgetInstance.WidgetBinding.InitLocalMatrix.T
				translation = translation + T

				widgetInstance.WidgetBinding.SetLocalPosition(translation)
			end
		end
	end

	function self.OnUpdatePointerOverTween(subject, keyValueResults)
		subject.ApplyTransformationOnWidget(subject.GetMainTemplateWidgetInstance(), keyValueResults.T, keyValueResults.R, keyValueResults.S)
		subject.ApplyTransformationOnWidget(subject.GetSlotWidgetInstance(), keyValueResults.T, keyValueResults.R, keyValueResults.S)
	end

	function self.SetIsPointerOver(pointerOver)
		if self.IsPointerOver ~= pointerOver then
			local tweenInstructions = {}

			if self.MainTemplatePointerOverRotation then
				local currentRotation = Vector4()

				if self.PointerOverTween and self.PointerOverTween.KeyValueTweenResults and self.PointerOverTween.KeyValueTweenResults.R then
					currentRotation = self.PointerOverTween.KeyValueTweenResults.R
				end

				tweenInstructions.R = {
					currentRotation,
					pointerOver and self.MainTemplatePointerOverRotation or Vector4(),
					{
						"EaseOutCubic"
					}
				}
			end

			if self.MainTemplatePointerOverScale then
				local currentScale = 0

				if self.PointerOverTween and self.PointerOverTween.KeyValueTweenResults and self.PointerOverTween.KeyValueTweenResults.S then
					currentScale = self.PointerOverTween.KeyValueTweenResults.S
				end

				tweenInstructions.S = {
					currentScale,
					pointerOver and self.MainTemplatePointerOverScale or 0,
					{
						"EaseOutBack"
					}
				}
			end

			if self.MainTemplatePointerOverTranslation then
				local currentTranslation = Vector4()

				if self.PointerOverTween and self.PointerOverTween.KeyValueTweenResults and self.PointerOverTween.KeyValueTweenResults.T then
					currentTranslation = self.PointerOverTween.KeyValueTweenResults.T
				end

				tweenInstructions.T = {
					currentTranslation,
					pointerOver and self.MainTemplatePointerOverTranslation or Vector4(),
					{
						"EaseOutCubic"
					}
				}
			end

			self.PointerOverTween = NewTweenPlayer({
				Time = pointerOver and 1 - self.PointerOverBlend or self.PointerOverBlend,
				Keys = tweenInstructions
			}, self, self.OnUpdatePointerOverTween)

			self.PointerOverTween.Play()

			if self.OnPointerOverCallback then
				self:OnPointerOverCallback(pointerOver)
			end

			self.IsPointerOver = pointerOver
		end
	end

	function self.IsPointInTriggerZone(point, withAntiHysteresisTolerence)
		if not self.WidgetBinding.GlobalIsVisible or self.IsLocked() or self.BlendToExtraVisibleRange >= 0.5 then
			return false
		end

		if withAntiHysteresisTolerence then
			local triggerZoneLeftBottomBack = self.TriggerZoneLeftBottomBack * self.TriggerZoneHysteresisTolerence + self.TriggerZoneOffset
			local triggerZoneRightTopFront = self.TriggerZoneRightTopFront * self.TriggerZoneHysteresisTolerence + self.TriggerZoneOffset

			return IsPointInBox(point, self.WidgetBinding.GlobalMatrix, triggerZoneLeftBottomBack, triggerZoneRightTopFront)
		end

		local triggerZoneLeftBottomBack = self.TriggerZoneLeftBottomBack + self.TriggerZoneOffset
		local triggerZoneRightTopFront = self.TriggerZoneRightTopFront + self.TriggerZoneOffset

		return IsPointInBox(point, self.WidgetBinding.GlobalMatrix, triggerZoneLeftBottomBack, triggerZoneRightTopFront)
	end

	function self.IsRayIntersectedTriggerZone(rayOrigin, rayDir, withAntiHysteresisTolerence)
		if not self.WidgetBinding.GlobalIsVisible or self.IsLocked() or self.BlendToExtraVisibleRange >= 0.5 then
			return false
		end

		local pos, dist = _EngineFuncs[265](rayOrigin, rayDir, self.WidgetBinding.GlobalMatrix.T, -self.WidgetBinding.GlobalMatrix.K)

		if not pos then
			return false
		end

		if withAntiHysteresisTolerence then
			local triggerZoneLeftBottomBack = self.TriggerZoneLeftBottomBack * self.TriggerZoneHysteresisTolerence + self.TriggerZoneOffset
			local triggerZoneRightTopFront = self.TriggerZoneRightTopFront * self.TriggerZoneHysteresisTolerence + self.TriggerZoneOffset
			local isPointInRect = IsPointInRect(pos, self.WidgetBinding.GlobalMatrix, triggerZoneLeftBottomBack, triggerZoneRightTopFront)

			return isPointInRect
		end

		local triggerZoneLeftBottomBack = self.TriggerZoneLeftBottomBack + self.TriggerZoneOffset
		local triggerZoneRightTopFront = self.TriggerZoneRightTopFront + self.TriggerZoneOffset
		local isPointInRect = IsPointInRect(pos, self.WidgetBinding.GlobalMatrix, triggerZoneLeftBottomBack, triggerZoneRightTopFront)

		return isPointInRect
	end

	function self.IsObjectLuaOwner(objectLua)
		local templateInstance = self.GetMainTemplateWidgetInstance()

		if templateInstance and objectLua == templateInstance.Lua then
			return true
		end

		return false
	end

	function self.GetOwnedObjectLua(handSide)
		local templateInstance = self.GetMainTemplateWidgetInstance()

		if templateInstance then
			return templateInstance.Lua, templateInstance.MotionID
		end

		return nil
	end

	function self.SetIsSelectedByHand(handSide, handSelected)
		if self.IsSelectedByHand[handSide] ~= handSelected then
			self.IsSelectedByHand[handSide] = handSelected

			self.SetIsSelected(self.IsSelectedByHand[1] or self.IsSelectedByHand[2])
		end
	end

	function self.SetIsPointerOverByHand(handSide, handPointerOver)
		if self.IsPointerOverByHand[handSide] ~= handPointerOver then
			self.IsPointerOverByHand[handSide] = handPointerOver

			self.SetIsPointerOver(self.IsPointerOverByHand[1] or self.IsPointerOverByHand[2])

			local mainTemplateWidgetInstance = self.GetMainTemplateWidgetInstance()

			if mainTemplateWidgetInstance and mainTemplateWidgetInstance.Lua then
				_EngineFuncs[356](mainTemplateWidgetInstance.Lua, "SetIsPointerOverByHand", self.IsPointerOverByHand)
			end
		end
	end

	function self.SetIsSelected(selected)
		if selected ~= self.IsSelected then
			local mainTemplateWidgetInstance = self.GetMainTemplateWidgetInstance()

			if mainTemplateWidgetInstance then
				mainTemplateWidgetInstance.SetSkipTemplateMatrix(selected)

				if self.RespawnMainTemplateAfterSelected and not selected then
					mainTemplateWidgetInstance.ForgetSpawn()
					mainTemplateWidgetInstance.Spawn()
				end
			end

			if self.OnItemSelectedCallback then
				self:OnItemSelectedCallback(selected)
			end

			self.IsSelected = selected
		end
	end

	function self.SetIsToggle(isToggle)
		if self.IsToggle ~= isToggle then
			if self.OnItemToggleCallback then
				self:OnItemToggleCallback(isToggle)
			end

			self.IsToggle = isToggle
		end
	end

	function self.SetIsUsed(isUsed, isUsedParams)
		if self.IsUsed ~= isUsed or self.IsUsedParams ~= isUsedParams then
			local mainTemplateWidgetInstance = self.GetMainTemplateWidgetInstance()

			if self.IsUsed ~= isUsed then
				if self.IsMainTemplateHiddenOnUsed and mainTemplateWidgetInstance then
					mainTemplateWidgetInstance.WidgetBinding.LocalIsVisible = not isUsed
				end

				if self.IsLockedIfUsed then
					if isUsed then
						self.AddLockReason("Used")
					else
						self.RemoveLockReason("Used")
					end
				end
			end

			if mainTemplateWidgetInstance.Lua then
				_EngineFuncs[356](mainTemplateWidgetInstance.Lua, "SetIsUsed", isUsed, isUsedParams)
			end

			self.IsUsed = isUsed
			self.IsUsedParams = isUsedParams
		end
	end

	function self.AddLockReason(lockReasonString)
		table.insert(self.LockReasons, lockReasonString)
	end

	function self.RemoveLockReason(lockReasonString)
		for k, v in ipairs(self.LockReasons) do
			if v == lockReasonString then
				table.remove(self.LockReasons, k)

				break
			end
		end
	end

	function self.IsLocked()
		return #self.LockReasons > 0
	end

	function self.SetBlendToExtraVisibleRange(blend)
		self.BlendToExtraVisibleRange = blend
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:ItemUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		local newLifetime = self.Lifetime + dt
		local isPointerOverBlending = false
		local blendDt = dt

		if self.IsPointerOver and self.PointerOverBlend < 1 then
			if self.PointerOverBlendInDuration > 0 then
				blendDt = dt / self.PointerOverBlendInDuration
				self.PointerOverBlend = math.min(self.PointerOverBlend + blendDt, 1)
			else
				self.PointerOverBlend = 1
			end

			isPointerOverBlending = true
		elseif not self.IsPointerOver and self.PointerOverBlend > 0 then
			if self.PointerOverBlendOutDuration > 0 then
				blendDt = dt / self.PointerOverBlendOutDuration
				self.PointerOverBlend = math.max(self.PointerOverBlend - blendDt, 0)
			else
				self.PointerOverBlend = 0
			end

			isPointerOverBlending = true
		end

		if self.PointerOverTween and self.PointerOverTween.Update(blendDt) and not self.IsPointerOver then
			self.PointerOverTween = nil
		end

		if self.SlotFbxPointerOverAnimId and isPointerOverBlending then
			local slotWidgetInstance = self.GetSlotWidgetInstance()

			if slotWidgetInstance then
				slotWidgetInstance.SetAnim(self.SlotFbxPointerOverAnimId, 0, nil, nil, self.PointerOverBlend)
			end
		end

		local mainTemplateWidgetInstance = self.GetMainTemplateWidgetInstance()

		if mainTemplateWidgetInstance then
			if self.MainTemplateIdleRotationSpeed then
				local currentQuat = _FFILocalFuncs[136](mainTemplateWidgetInstance.WidgetBinding.LocalMatrix)
				local rotationQuat = _FFILocalFuncs[139](self.MainTemplateIdleRotationSpeed * dt)
				local localAngle = _FFILocalFuncs[130](_FFILocalFuncs[132](currentQuat, rotationQuat))

				mainTemplateWidgetInstance.WidgetBinding.SetLocalAngle(localAngle)
			end

			if self.MainTemplateIdleHoveringTranslation then
				local prevTranslation = math.sin(math.pi * 2 * (self.MainTemplateIdleHoveringSpeed or 1) * self.Lifetime) * self.MainTemplateIdleHoveringTranslation
				local newTranslation = math.sin(math.pi * 2 * (self.MainTemplateIdleHoveringSpeed or 1) * newLifetime) * self.MainTemplateIdleHoveringTranslation
				local offset = newTranslation - prevTranslation
				local localPosition = mainTemplateWidgetInstance.WidgetBinding.LocalMatrix.T + offset

				mainTemplateWidgetInstance.WidgetBinding.SetLocalPosition(localPosition)
			end
		end

		self.Lifetime = newLifetime

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.UpdateMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:ItemUpdateMatrix")

		if self.WidgetBinding.LocalIsVisible and parentIsVisible then
			self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)
		else
			self.WidgetBinding.UpdateGlobalMatrix(nil, parentIsVisible, parentAlpha)
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsMatrix()

		if DEBUG_DISPLAY_TRIGGER_ZONE and self.WidgetBinding.GlobalIsVisible then
			local color = _FFILocalFuncs[163](Vector4(1, 0, 0, 1), Vector4(0, 1, 0, 1), self.PointerOverBlend)
			local triggerZoneLeftBottomBack = self.TriggerZoneLeftBottomBack + self.TriggerZoneOffset
			local triggerZoneRightTopFront = self.TriggerZoneRightTopFront + self.TriggerZoneOffset

			RenderDebugBoxLine(color, self.WidgetBinding.GlobalMatrix, triggerZoneLeftBottomBack, triggerZoneRightTopFront)
			RenderDebugMatrix(self.WidgetBinding.GlobalMatrix * 0.1)
		end
	end

	function self.Spawn()
		if not self.IsSpawned then
			self.WidgetBinding.ForEachSubWidgets(SpawnTemplateWidget)

			self.IsSpawned = true
		end
	end

	function self.Unspawn()
		if self.IsSpawned then
			self.WidgetBinding.ForEachSubWidgets(UnspawnTemplateWidget)

			self.IsSpawned = false
		end
	end

	function self.OnMainTemplateSpawned(templateWidgetInstance)
		_EngineFuncs[356](templateWidgetInstance.Lua, "SetIsUsed", self.IsUsed, self.IsUsedParams)
		_EngineFuncs[356](templateWidgetInstance.Lua, "SetIsPointerOverByHand", self.IsPointerOverByHand)
	end

	return self
end

function SpawnTemplateWidget(widget)
	if widget.WidgetType == "Template" then
		widget.Spawn()
	end
end

function UnspawnTemplateWidget(widget)
	if widget.WidgetType == "Template" then
		widget.Unspawn()
	end
end

WIDGET_RegisterWidgetType("Item", NewWidgetItemInstance, nil)
