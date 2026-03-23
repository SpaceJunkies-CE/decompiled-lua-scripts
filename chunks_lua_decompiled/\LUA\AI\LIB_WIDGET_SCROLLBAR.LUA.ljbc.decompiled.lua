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

function NewWidgetScrollBarInstance(scrollBarData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	scrollBarData = scrollBarData or {}
	self.WidgetType = "ScrollBar"
	self.WidgetData = scrollBarData
	self.WidgetBinding = NewWidgetBinding(self, scrollBarData.Label)

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride or scrollBarData.IsVisible, alphaOverride or scrollBarData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(scrollBarData.LocalPosition, scrollBarData.LocalAngle, scrollBarData.LocalScale, isVisibleOverride or scrollBarData.IsVisible, alphaOverride or scrollBarData.Alpha)
	end

	if scrollBarData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, scrollBarData.TweensData)
	end

	self.WidgetBinding.AddSubWidgetsData(scrollBarData.SubWidgets)

	self.HandAnchorTemplateName = scrollBarData.HandAnchorTemplateName
	self.HandAnchorOverideParameters = scrollBarData.HandAnchorOverideParameters
	self.IsHorizontalAxis = scrollBarData.IsHorizontalAxis or false
	self.DisplacementToAxisFactor = scrollBarData.DisplacementToAxisFactor or 1
	self.PointerOverPulseDuration = scrollBarData.PointerOverPulseDuration or 0.25
	self.PointerOverBlendInDuration = scrollBarData.PointerOverBlendInDuration or 0.1
	self.PointerOverBlendOutDuration = scrollBarData.PointerOverBlendOutDuration or 0.1
	self.ControlEnabledBlendInDuration = scrollBarData.ControlEnabledBlendInDuration or 0.1
	self.ControlEnabledBlendOutDuration = scrollBarData.ControlEnabledBlendOutDuration or 0.1
	self.IsTriggerZoneArc = scrollBarData.IsTriggerZoneArc or false
	self.TriggerZoneHysteresisTolerence = scrollBarData.TriggerZoneHysteresisTolerence or 1.01
	self.TriggerZoneLeftBottomBack = scrollBarData.TriggerZoneLeftBottomBack or Vector4(-7.5, -20, -20)
	self.TriggerZoneRightTopFront = scrollBarData.TriggerZoneRightTopFront or Vector4(7.5, 20, 20)
	self.TriggerZoneArcAngle = scrollBarData.TriggerZoneArcAngle or math.pi * 0.5
	self.TriggerZoneArcRadius = scrollBarData.TriggerZoneArcRadius or 50
	self.TriggerZoneArcThickness = scrollBarData.TriggerZoneArcThickness or 1
	self.TriggerZoneBottomTopFrontBack = scrollBarData.TriggerZoneBottomTopFrontBack
	self.MainFbxLabel = scrollBarData.MainFbxLabel or "Main"
	self.MainFbxNodeName = scrollBarData.MainFbxNodeName or "DotNode"
	self.MainFbxNodesCount = scrollBarData.MainFbxNodesCount
	self.MainFbxNodesSpacing = scrollBarData.MainFbxNodesSpacing or 0
	self.MainFbxArcRadius = scrollBarData.MainFbxArcRadius or self.TriggerZoneArcRadius
	self.MainFbxNodesScale = scrollBarData.MainFbxNodesScale or 0.75
	self.MainFbxNodesOffset = scrollBarData.MainFbxNodesOffset or Vector4()
	self.ArrowsFbxLabel = scrollBarData.ArrowsFbxLabel or "Arrows"
	self.ArrowsFbxLeftNodeName = scrollBarData.ArrowsFbxLeftNodeName or "LeftArrow"
	self.ArrowsFbxRightNodeName = scrollBarData.ArrowsFbxLeftNodeName or "RightArrow"
	self.ArrowsFbxBaseNodeName = scrollBarData.ArrowsFbxLeftNodeName or "Base"
	self.ArrowsPositionOffset = scrollBarData.ArrowsPositionOffset or scrollBarData.IsTriggerZoneArc and {
		-math.pi * 0.25,
		math.pi * 0.25
	} or {
		Vector4(-10, 9),
		Vector4(12.5, 9)
	}
	self.ArrowsPulseSpeed = scrollBarData.ArrowsPulseSpeed or 1
	self.ArrowsPulseScale = scrollBarData.ArrowsPulseScale or 0.25
	self.ForegroundImageLabel = scrollBarData.ForegroundImageLabel or "Foreground"
	self.IsPointerOverByHand = {}
	self.IsPointerOver = false
	self.IsSelectedByHand = {}
	self.IsSelected = false
	self.HandAnchors = {
		{
			IsOverBlendingCursor = 0
		},
		{
			IsOverBlendingCursor = 0
		}
	}
	self.PointerOverPulseCursor = 0
	self.IsSelectedTime = nil
	self.IsControlEnabled = false
	self.ControlEnabledBlendCursor = 0
	self.IsOutlineEnabled = false
	self.LastScrollingGlobalDelta = nil
	self.IsMainFbxSetup = false
	self.MainFbxNodesObjectIndex = {}
	self.IsArrowsFbxSetup = false
	self.ArrowsFbxNodesInfosBySide = {
		{
			BaseNode = {},
			SideNodes = {}
		},
		{
			BaseNode = {},
			SideNodes = {}
		}
	}

	if GlobalWidgetScrollBarInstances == nil then
		GlobalWidgetScrollBarInstances = {}
	end

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:ScrollbarCreate")
		table.insert(GlobalWidgetScrollBarInstances, self)
		self.SpawnHandAnchors()

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.Create()
	end

	function self.Destroy()
		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:ScrollbarDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		self.UnspawnHandAnchors()

		for i = 1, #GlobalWidgetScrollBarInstances do
			if GlobalWidgetScrollBarInstances[i] == self then
				table.remove(GlobalWidgetScrollBarInstances, i)

				break
			end
		end

		_CScript.S0739085425373811416208320234985()
	end

	function self.IsReady()
		return not self.IsSpawning() and self.WidgetBinding.AreSubWidgetsReady()
	end

	function self.IsSpawning()
		return self.HandAnchorSceneID ~= nil and self.HandAnchorMotionID == nil
	end

	function self.SpawnHandAnchors()
		local leftHandAnchor = self.HandAnchors[1]

		if not leftHandAnchor.SceneID then
			GlobalSpawnCounter = GlobalSpawnCounter + 1
			local netName = this.NetName .. ":" .. GlobalSpawnCounter
			local templateName = self.HandAnchorTemplateName
			local overideParameters = self.HandAnchorOverideParameters
			leftHandAnchor.SceneID = InstanciateTemplate(this.World, netName, templateName, Matrix(), overideParameters, "OnScrollBarHandAnchorTemplateSpawned")
			leftHandAnchor.Lua = nil
			leftHandAnchor.MotionID = nil
			leftHandAnchor.IsGrabbed = false
		end

		local rightHandAnchor = self.HandAnchors[2]

		if not rightHandAnchor.SceneID then
			GlobalSpawnCounter = GlobalSpawnCounter + 1
			local netName = this.NetName .. ":" .. GlobalSpawnCounter
			local templateName = self.HandAnchorTemplateName
			local overideParameters = self.HandAnchorOverideParameters
			rightHandAnchor.SceneID = InstanciateTemplate(this.World, netName, templateName, Matrix(), overideParameters, "OnScrollBarHandAnchorTemplateSpawned")
			rightHandAnchor.Lua = nil
			rightHandAnchor.MotionID = nil
			rightHandAnchor.IsGrabbed = false
		end
	end

	function self.UnspawnHandAnchors()
		local leftHandAnchor = self.HandAnchors[1]

		if leftHandAnchor.SceneID then
			_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", leftHandAnchor.SceneID)

			leftHandAnchor.SceneID = nil
			leftHandAnchor.Lua = nil
			leftHandAnchor.MotionID = nil
			leftHandAnchor.IsGrabbed = nil
		end

		local rightHandAnchor = self.HandAnchors[2]

		if rightHandAnchor.SceneID then
			_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", rightHandAnchor.SceneID)

			rightHandAnchor.SceneID = nil
			rightHandAnchor.Lua = nil
			rightHandAnchor.MotionID = nil
			rightHandAnchor.IsGrabbed = nil
		end
	end

	function OnScrollBarHandAnchorTemplateSpawned(sceneID, lua)
		for _, sceneInstance in pairs(GlobalWidgetScrollBarInstances) do
			if sceneInstance.OnScrollBarHandAnchorTemplateSpawned(sceneID, lua) then
				return
			end
		end
	end

	function self.OnScrollBarHandAnchorTemplateSpawned(sceneID, lua)
		local leftHandAnchor = self.HandAnchors[1]
		local rightHandAnchor = self.HandAnchors[2]

		if sceneID == leftHandAnchor.SceneID then
			leftHandAnchor.Lua = lua
			leftHandAnchor.MotionID = LUA_GetMotionID(lua)

			_EngineFuncs[212](leftHandAnchor.MotionID, false)

			return true
		elseif sceneID == rightHandAnchor.SceneID then
			rightHandAnchor.Lua = lua
			rightHandAnchor.MotionID = LUA_GetMotionID(lua)

			_EngineFuncs[212](rightHandAnchor.MotionID, false)

			return true
		end

		return false
	end

	function self.GetMainFbxWidgetInstance()
		return self.WidgetBinding.GetSubWidgetByLabel(self.MainFbxLabel)
	end

	function self.GetArrowsFbxWidgetInstance()
		return self.WidgetBinding.GetSubWidgetByLabel(self.ArrowsFbxLabel)
	end

	function self.GetForegroundImageWidgetInstance()
		return self.WidgetBinding.GetSubWidgetByLabel(self.ForegroundImageLabel)
	end

	function self.IsObjectLuaOwner(objectLua)
		if self.HandAnchors[1].Lua == objectLua or self.HandAnchors[2].Lua == objectLua then
			return true
		end

		return false
	end

	function self.GetOwnedObjectLua(handSide)
		return self.HandAnchors[handSide].Lua, self.HandAnchors[handSide].MotionID
	end

	function self.SetPointerOverPulseCursor(pulseCursor)
		if self.PointerOverPulseCursor ~= pulseCursor then
			self.PointerOverPulseCursor = pulseCursor
			local mainFbxWidgetInstance = self.GetMainFbxWidgetInstance()

			if mainFbxWidgetInstance and mainFbxWidgetInstance.IsMeshSetup and mainFbxWidgetInstance.MeshMediaIndex then
				for objectIndex = 2, _CScript.S08081604352425379654006602349857039842514(mainFbxWidgetInstance.MeshMediaIndex) - 1 do
					local localMatrix = _FFILocalFuncs[97](mainFbxWidgetInstance.MeshMediaIndex, objectIndex)
					local scale = EaseOnePulse(pulseCursor, 0, 0, 1, 1)
					local isNode = false

					for _, v in pairs(self.MainFbxNodesObjectIndex) do
						if v == objectIndex then
							isNode = true

							break
						end
					end

					if isNode then
						_CScript.S0856056368962943671936970234985703984251(mainFbxWidgetInstance.MeshMediaIndex, objectIndex, _FFILocalFuncs[143](localMatrix) * (self.MainFbxNodesScale + scale * 1.5))
					else
						_CScript.S0856056368962943671936970234985703984251(mainFbxWidgetInstance.MeshMediaIndex, objectIndex, _FFILocalFuncs[120](_FFILocalFuncs[143](localMatrix), Vector4(1, 1, 1 + scale * 3, 1)))
					end
				end
			end
		end
	end

	function self.SetIsSelectedByHand(handSide, handSelected)
		if self.IsSelectedByHand[handSide] ~= handSelected then
			self.IsSelectedByHand[handSide] = handSelected
			self.HandAnchors[handSide].IsGrabbed = handSelected

			if handSelected then
				self.HandAnchors[handSide].IsGrabbedTime = 0
			end

			self.SetIsSelected(self.IsSelectedByHand[1] or self.IsSelectedByHand[2])
		end
	end

	function self.SetIsPointerOverByHand(handSide, handPointerOver)
		if self.IsPointerOverByHand[handSide] ~= handPointerOver then
			self.IsPointerOverByHand[handSide] = handPointerOver

			self.SetIsPointerOver(self.IsPointerOverByHand[1] or self.IsPointerOverByHand[2])
		end
	end

	function self.SetIsPointerOver(pointerOver)
		if self.IsPointerOver ~= pointerOver then
			self.SetOutlineEnabled(pointerOver and not self.IsSelected)

			if pointerOver then
				self.SetPointerOverPulseCursor(0)
			end

			self.IsPointerOver = pointerOver
		end
	end

	function self.SetIsSelected(selected)
		if self.IsSelected ~= selected then
			if selected then
				self.IsSelectedTime = 0
			else
				self.IsSelectedTime = nil
			end

			self.SetOutlineEnabled(self.IsPointerOver and not selected)

			self.IsSelected = selected
		end
	end

	function self.SetOutlineEnabled(enabled)
		if self.IsOutlineEnabled ~= enabled then
			self.IsOutlineEnabled = enabled
			local fbxColor = self.GetFbxColor()
			local mainFbxWidgetInstance = self.GetMainFbxWidgetInstance()

			if mainFbxWidgetInstance and mainFbxWidgetInstance.IsMeshSetup and mainFbxWidgetInstance.MeshMediaIndex then
				_CScript.S0863045077501208287361270234985703984251(mainFbxWidgetInstance.MeshMediaIndex, 4, fbxColor)
			end

			local arrowsFbxWidgetInstance = self.GetArrowsFbxWidgetInstance()

			if arrowsFbxWidgetInstance and arrowsFbxWidgetInstance.IsMeshSetup and arrowsFbxWidgetInstance.MeshMediaIndex then
				_CScript.S0863045077501208287361270234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, 4, fbxColor)
			end

			local foregroundImageWidgetInstance = self.GetForegroundImageWidgetInstance()

			if foregroundImageWidgetInstance then
				foregroundImageWidgetInstance.Color = fbxColor
			end
		end
	end

	function self.SetControlEnabledBlendCursor(blendCursor)
		if self.ControlEnabledBlendCursor ~= blendCursor then
			self.ControlEnabledBlendCursor = blendCursor
			local fbxColor = self.GetFbxColor()
			local mainFbxWidgetInstance = self.GetMainFbxWidgetInstance()

			if mainFbxWidgetInstance and mainFbxWidgetInstance.IsMeshSetup and mainFbxWidgetInstance.MeshMediaIndex then
				_CScript.S0863045077501208287361270234985703984251(mainFbxWidgetInstance.MeshMediaIndex, 4, fbxColor)
			end

			local arrowsFbxWidgetInstance = self.GetArrowsFbxWidgetInstance()

			if arrowsFbxWidgetInstance and arrowsFbxWidgetInstance.IsMeshSetup and arrowsFbxWidgetInstance.MeshMediaIndex then
				_CScript.S0863045077501208287361270234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, 4, fbxColor)
			end

			local foregroundImageWidgetInstance = self.GetForegroundImageWidgetInstance()

			if foregroundImageWidgetInstance then
				foregroundImageWidgetInstance.Color = fbxColor
			end
		end
	end

	function self.SetIsControlEnabled(isControlEnabled)
		if isControlEnabled ~= self.IsControlEnabled then
			self.IsControlEnabled = isControlEnabled
		end
	end

	function self.GetFbxColor()
		local color = Vector4(1, 1, 1, 1)

		if self.IsOutlineEnabled then
			color = Vector4(1, 0, 0, 1)
		end

		color = color * _CScript.S026414473385570074520150023498(0.25, 1, self.ControlEnabledBlendCursor)

		return color
	end

	function self.IsPointInTriggerZone(point, withAntiHysteresisTolerence)
		if not self.WidgetBinding.GlobalIsVisible then
			return false
		end

		if self.IsTriggerZoneArc then
			local triggerZoneArcAngle = self.TriggerZoneArcAngle
			local triggerZoneArcThickness = self.TriggerZoneArcThickness

			if withAntiHysteresisTolerence then
				triggerZoneArcAngle = triggerZoneArcAngle * self.TriggerZoneHysteresisTolerence
				triggerZoneArcThickness = triggerZoneArcThickness * self.TriggerZoneHysteresisTolerence
			end

			local isInside, projPos, projAngle = IsPointInArc(point, self.WidgetBinding.GlobalMatrix, self.TriggerZoneArcRadius, triggerZoneArcAngle, triggerZoneArcThickness, self.TriggerZoneBottomTopFrontBack)

			if isInside then
				return true
			end
		else
			local triggerZoneLeftBottomBack = self.TriggerZoneLeftBottomBack
			local triggerZoneRightTopFront = self.TriggerZoneRightTopFront

			if withAntiHysteresisTolerence then
				triggerZoneLeftBottomBack = triggerZoneLeftBottomBack * self.TriggerZoneHysteresisTolerence
				triggerZoneRightTopFront = triggerZoneRightTopFront * self.TriggerZoneHysteresisTolerence
			end

			if IsPointInBox(point, self.WidgetBinding.GlobalMatrix, triggerZoneLeftBottomBack, triggerZoneRightTopFront) then
				return true
			end
		end

		return false
	end

	function self.IsRayIntersectedTriggerZone(rayOrigin, rayDir, withAntiHysteresisTolerence)
		if not self.WidgetBinding.GlobalIsVisible then
			return false
		end

		if self.IsTriggerZoneArc then
			return false
		end

		local pos, dist = _EngineFuncs[265](rayOrigin, rayDir, self.WidgetBinding.GlobalMatrix.T, -self.WidgetBinding.GlobalMatrix.K)

		if not pos then
			return false
		end

		if withAntiHysteresisTolerence then
			local triggerZoneLeftBottomBack = self.TriggerZoneLeftBottomBack * self.TriggerZoneHysteresisTolerence
			local triggerZoneRightTopFront = self.TriggerZoneRightTopFront * self.TriggerZoneHysteresisTolerence
			local isPointInRect = IsPointInRect(pos, self.WidgetBinding.GlobalMatrix, triggerZoneLeftBottomBack, triggerZoneRightTopFront)

			return isPointInRect
		end

		local triggerZoneLeftBottomBack = self.TriggerZoneLeftBottomBack
		local triggerZoneRightTopFront = self.TriggerZoneRightTopFront
		local isPointInRect = IsPointInRect(pos, self.WidgetBinding.GlobalMatrix, triggerZoneLeftBottomBack, triggerZoneRightTopFront)

		return isPointInRect
	end

	function self.UpdateInput(leftTrackerMatrix, rightTrackerMatrix, ignoreScrolling)
		_CScript.S07370095462542705278295602349857("Widget:ScrollbarUpdateInput")

		local globalMatrix = self.WidgetBinding.GlobalMatrix
		local handsScrollAxisDelta = {}
		local leftAxisPosition = nil

		if self.IsPointerOverByHand[1] and leftTrackerMatrix ~= nil then
			local leftPointLocalPosition = _FFILocalFuncs[158](globalMatrix) * (leftTrackerMatrix.T - globalMatrix.T)
			leftAxisPosition = self.LocalToAxisPosition(leftPointLocalPosition)

			if self.IsSelectedByHand[1] and self.HandAnchors[1].IsOverAxisPosition then
				handsScrollAxisDelta[1] = leftAxisPosition - self.HandAnchors[1].IsOverAxisPosition
			end

			self.HandAnchors[1].IsOverAxisPosition = leftAxisPosition
		else
			self.HandAnchors[1].IsOverAxisPosition = nil
		end

		local rightAxisPosition = nil

		if self.IsPointerOverByHand[2] and rightTrackerMatrix ~= nil then
			local rightPointLocalPosition = _FFILocalFuncs[158](globalMatrix) * (rightTrackerMatrix.T - globalMatrix.T)
			rightAxisPosition = self.LocalToAxisPosition(rightPointLocalPosition)

			if self.IsSelectedByHand[2] and self.HandAnchors[2].IsOverAxisPosition then
				handsScrollAxisDelta[2] = rightAxisPosition - self.HandAnchors[2].IsOverAxisPosition
			end

			self.HandAnchors[2].IsOverAxisPosition = rightAxisPosition
		else
			self.HandAnchors[2].IsOverAxisPosition = nil
		end

		self.HandAnchors[1].TrackerMatrix = leftTrackerMatrix
		self.HandAnchors[2].TrackerMatrix = rightTrackerMatrix
		local deltaSum = 0
		local deltaCount = 0

		for i = 1, #handsScrollAxisDelta do
			if handsScrollAxisDelta[i] then
				deltaSum = deltaSum + handsScrollAxisDelta[i] * self.DisplacementToAxisFactor
				deltaCount = deltaCount + 1
			end
		end

		if deltaCount > 0 then
			self.LastScrollingGlobalDelta = deltaSum / deltaCount
		else
			self.LastScrollingGlobalDelta = nil
		end

		_CScript.S0739085425373811416208320234985()

		return self.LastScrollingGlobalDelta
	end

	function self.UpdateAxis(axisValue, scrollingTransitionCursor)
		local mainFbxWidgetInstance = self.GetMainFbxWidgetInstance()

		if mainFbxWidgetInstance and mainFbxWidgetInstance.IsMeshSetup and #self.MainFbxNodesObjectIndex > 0 then
			local range = self.MainFbxNodesSpacing * math.max(#self.MainFbxNodesObjectIndex - 1, 0)
			local offset = math.fmod(axisValue - self.MainFbxNodesSpacing * 0.5, self.MainFbxNodesSpacing)

			if offset > 0 then
				offset = offset - self.MainFbxNodesSpacing
			end

			offset = offset + self.MainFbxNodesSpacing * 0.5
			local left = -range * 0.5 - offset

			for i = 1, #self.MainFbxNodesObjectIndex do
				local matrix = Matrix()

				if self.IsTriggerZoneArc then
					local nodeAngle = left + (i - 1) * self.MainFbxNodesSpacing
					local localPosition = Vector4(math.sin(nodeAngle) * self.MainFbxArcRadius, 0, -math.cos(nodeAngle) * self.MainFbxArcRadius)
					matrix = _FFILocalFuncs[146](localPosition, Vector4(0, -nodeAngle))
				else
					matrix.T.x = left + (i - 1) * self.MainFbxNodesSpacing
				end

				matrix.T = matrix.T + self.MainFbxNodesOffset
			end

			local pmapMultiply = Vector4(1, 1, 1, EaseOutCubic(scrollingTransitionCursor, 1, 1.5, 1))

			_CScript.S0863045077501208287361270234985703984251(mainFbxWidgetInstance.MeshMediaIndex, 5, pmapMultiply)

			local arrowsFbxWidgetInstance = self.GetArrowsFbxWidgetInstance()

			if arrowsFbxWidgetInstance and arrowsFbxWidgetInstance.IsMeshSetup and arrowsFbxWidgetInstance.MeshMediaIndex then
				_CScript.S0863045077501208287361270234985703984251(mainFbxWidgetInstance.MeshMediaIndex, 5, pmapMultiply)
			end
		end
	end

	function self.GetTargetHandMatrix(handSide)
		local targetHandMatrix = self.WidgetBinding.GlobalMatrix:Clone()
		local axisPos = 0

		if self.IsTriggerZoneArc then
			axisPos = self.HandAnchors[handSide].IsOverAxisPosition
			targetHandMatrix.T = targetHandMatrix.T + targetHandMatrix * self.AxisToLocalPosition(axisPos)

			if handSide == 2 then
				targetHandMatrix = _FFILocalFuncs[153](targetHandMatrix, "J", math.pi * 0.5)
				targetHandMatrix = _FFILocalFuncs[153](targetHandMatrix, "I", math.pi)
				targetHandMatrix = _FFILocalFuncs[153](targetHandMatrix, "K", -axisPos)
			else
				targetHandMatrix = _FFILocalFuncs[153](targetHandMatrix, "J", math.pi * -0.5)
				targetHandMatrix = _FFILocalFuncs[153](targetHandMatrix, "K", -axisPos)
			end
		else
			axisPos = self.HandAnchors[handSide].IsOverAxisPosition
			targetHandMatrix.T = targetHandMatrix.T + targetHandMatrix * self.AxisToLocalPosition(axisPos)

			if handSide == 2 then
				targetHandMatrix = _FFILocalFuncs[153](targetHandMatrix, "J", math.pi * 0.5)
			else
				targetHandMatrix = _FFILocalFuncs[153](targetHandMatrix, "J", math.pi * -0.5)
			end
		end

		return targetHandMatrix
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:ScroolbarUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		if self.HandAnchors[1].MotionID then
			_EngineFuncs[212](self.HandAnchors[1].MotionID, false)
		end

		if self.HandAnchors[2].MotionID then
			_EngineFuncs[212](self.HandAnchors[2].MotionID, false)
		end

		if not self.IsMainFbxSetup then
			local mainFbxWidgetInstance = self.GetMainFbxWidgetInstance()

			if mainFbxWidgetInstance and mainFbxWidgetInstance.IsMeshSetup then
				if self.MainFbxNodesScale > 0 and self.MainFbxNodesCount and self.MainFbxNodesCount > 0 and mainFbxWidgetInstance.MeshMediaIndex then
					local nodeObjectIndex = _EngineFuncs[272](mainFbxWidgetInstance.MeshMediaIndex, self.MainFbxNodeName)

					table.insert(self.MainFbxNodesObjectIndex, nodeObjectIndex)

					if self.MainFbxNodesCount > 1 then
						local firstDuplicateObjectIndex = _EngineFuncs[393](mainFbxWidgetInstance.MeshMediaIndex, nodeObjectIndex, self.MainFbxNodesCount - 1, false)

						if firstDuplicateObjectIndex > 0 then
							for i = 1, self.MainFbxNodesCount - 1 do
								table.insert(self.MainFbxNodesObjectIndex, firstDuplicateObjectIndex + i - 1)
							end
						end
					end
				end

				local fbxColor = self.GetFbxColor()

				_CScript.S0863045077501208287361270234985703984251(mainFbxWidgetInstance.MeshMediaIndex, 4, fbxColor)

				local foregroundImageWidgetInstance = self.GetForegroundImageWidgetInstance()

				if foregroundImageWidgetInstance then
					foregroundImageWidgetInstance.Color = fbxColor
				end

				self.IsMainFbxSetup = true
			end
		end

		if not self.IsArrowsFbxSetup then
			local arrowsFbxWidgetInstance = self.GetArrowsFbxWidgetInstance()

			if arrowsFbxWidgetInstance and arrowsFbxWidgetInstance.IsMeshSetup then
				if arrowsFbxWidgetInstance.MeshMediaIndex then
					local leftNodeIndex = _EngineFuncs[272](arrowsFbxWidgetInstance.MeshMediaIndex, self.ArrowsFbxLeftNodeName)
					local rightNodeIndex = _EngineFuncs[272](arrowsFbxWidgetInstance.MeshMediaIndex, self.ArrowsFbxRightNodeName)
					local baseNodeIndex = _EngineFuncs[272](arrowsFbxWidgetInstance.MeshMediaIndex, self.ArrowsFbxBaseNodeName)
					local leftHandArrowNodesInfos = self.ArrowsFbxNodesInfosBySide[1]
					local rightHandArrowNodesInfos = self.ArrowsFbxNodesInfosBySide[2]

					if leftNodeIndex then
						local localMatrix = _FFILocalFuncs[97](arrowsFbxWidgetInstance.MeshMediaIndex, leftNodeIndex)
						local scrollbarMatrix = Matrix()

						if self.IsTriggerZoneArc then
							local nodeAngle = self.ArrowsPositionOffset[1]
							scrollbarMatrix = _FFILocalFuncs[153](localMatrix:Clone(), "K", -nodeAngle)
							scrollbarMatrix = _FFILocalFuncs[153](scrollbarMatrix, "I", math.pi * 0.5)
							scrollbarMatrix.T = Vector4(math.sin(nodeAngle) * self.MainFbxArcRadius, 0, -math.cos(nodeAngle) * self.MainFbxArcRadius, 1)
						else
							scrollbarMatrix.T = self.ArrowsPositionOffset[1]
							scrollbarMatrix.T.w = 1
						end

						_CScript.S0856056368962943671936970234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, leftNodeIndex, scrollbarMatrix)

						leftHandArrowNodesInfos.SideNodes[1] = {
							ObjectIndex = leftNodeIndex,
							InitialMatrix = localMatrix,
							ScrollbarMatrix = scrollbarMatrix
						}
					end

					if rightNodeIndex then
						local localMatrix = _FFILocalFuncs[97](arrowsFbxWidgetInstance.MeshMediaIndex, rightNodeIndex)
						local scrollbarMatrix = Matrix()

						if self.IsTriggerZoneArc then
							local nodeAngle = self.ArrowsPositionOffset[2]
							scrollbarMatrix = _FFILocalFuncs[153](localMatrix:Clone(), "K", -nodeAngle)
							scrollbarMatrix = _FFILocalFuncs[153](scrollbarMatrix, "I", math.pi * 0.5)
							scrollbarMatrix.T = Vector4(math.sin(nodeAngle) * self.MainFbxArcRadius, 0, -math.cos(nodeAngle) * self.MainFbxArcRadius, 1)
						else
							scrollbarMatrix.T = self.ArrowsPositionOffset[2]
							scrollbarMatrix.T.w = 1
						end

						_CScript.S0856056368962943671936970234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, rightNodeIndex, scrollbarMatrix)

						leftHandArrowNodesInfos.SideNodes[2] = {
							ObjectIndex = rightNodeIndex,
							InitialMatrix = localMatrix,
							ScrollbarMatrix = scrollbarMatrix
						}
					end

					if baseNodeIndex then
						local localMatrix = _FFILocalFuncs[97](arrowsFbxWidgetInstance.MeshMediaIndex, baseNodeIndex)
						local scrollbarMatrix = localMatrix:Clone()

						if leftNodeIndex and rightNodeIndex then
							scrollbarMatrix.T = (leftHandArrowNodesInfos.SideNodes[1].ScrollbarMatrix.T + leftHandArrowNodesInfos.SideNodes[2].ScrollbarMatrix.T) * 0.5
							scrollbarMatrix.T.w = 1
							leftHandArrowNodesInfos.SideNodes[1].ScrollbarMatrix.T = leftHandArrowNodesInfos.SideNodes[1].ScrollbarMatrix.T - scrollbarMatrix.T
							leftHandArrowNodesInfos.SideNodes[2].ScrollbarMatrix.T = leftHandArrowNodesInfos.SideNodes[2].ScrollbarMatrix.T - scrollbarMatrix.T
							leftHandArrowNodesInfos.SideNodes[1].ScrollbarMatrix.T.w = 1
							leftHandArrowNodesInfos.SideNodes[2].ScrollbarMatrix.T.w = 1

							_CScript.S0856056368962943671936970234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, leftNodeIndex, leftHandArrowNodesInfos.SideNodes[1].ScrollbarMatrix * 0.01)
							_CScript.S0856056368962943671936970234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, rightNodeIndex, leftHandArrowNodesInfos.SideNodes[2].ScrollbarMatrix * 0.01)
						end

						_CScript.S0856056368962943671936970234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, baseNodeIndex, scrollbarMatrix)

						leftHandArrowNodesInfos.BaseNode = {
							ObjectIndex = baseNodeIndex,
							InitialMatrix = localMatrix,
							ScrollbarMatrix = scrollbarMatrix
						}
					end

					if baseNodeIndex then
						local duplicatedBaseNodeIndex = _EngineFuncs[393](arrowsFbxWidgetInstance.MeshMediaIndex, baseNodeIndex, 1, 2)
						rightHandArrowNodesInfos.BaseNode = {
							ObjectIndex = duplicatedBaseNodeIndex,
							InitialMatrix = leftHandArrowNodesInfos.BaseNode.InitialMatrix:Clone(),
							ScrollbarMatrix = leftHandArrowNodesInfos.BaseNode.ScrollbarMatrix:Clone()
						}
						rightHandArrowNodesInfos.SideNodes[1] = {
							ObjectIndex = duplicatedBaseNodeIndex + leftNodeIndex - baseNodeIndex,
							InitialMatrix = leftHandArrowNodesInfos.SideNodes[1].InitialMatrix:Clone(),
							ScrollbarMatrix = leftHandArrowNodesInfos.SideNodes[1].ScrollbarMatrix:Clone()
						}
						rightHandArrowNodesInfos.SideNodes[2] = {
							ObjectIndex = duplicatedBaseNodeIndex + rightNodeIndex - baseNodeIndex,
							InitialMatrix = leftHandArrowNodesInfos.SideNodes[2].InitialMatrix:Clone(),
							ScrollbarMatrix = leftHandArrowNodesInfos.SideNodes[2].ScrollbarMatrix:Clone()
						}

						_CScript.S0856056368962943671936970234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, rightHandArrowNodesInfos.BaseNode.ObjectIndex, rightHandArrowNodesInfos.BaseNode.ScrollbarMatrix)
						_CScript.S0856056368962943671936970234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, rightHandArrowNodesInfos.SideNodes[1].ObjectIndex, rightHandArrowNodesInfos.SideNodes[1].InitialMatrix * 0.01)
						_CScript.S0856056368962943671936970234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, rightHandArrowNodesInfos.SideNodes[2].ObjectIndex, rightHandArrowNodesInfos.SideNodes[2].InitialMatrix * 0.01)
						_FFILocalFuncs[103](arrowsFbxWidgetInstance.MeshMediaIndex, rightHandArrowNodesInfos.BaseNode.ObjectIndex, true, true)
					end
				end

				_CScript.S0863045077501208287361270234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, 4, self.GetFbxColor())

				self.IsArrowsFbxSetup = true
			end
		end

		if self.IsSelected then
			if self.HandAnchors[1].IsGrabbed then
				self.HandAnchors[1].IsGrabbedTime = self.HandAnchors[1].IsGrabbedTime + dt
			end

			if self.HandAnchors[2].IsGrabbed then
				self.HandAnchors[2].IsGrabbedTime = self.HandAnchors[2].IsGrabbedTime + dt
			end

			self.IsSelectedTime = self.IsSelectedTime + dt
		end

		if self.IsMainFbxSetup and self.IsArrowsFbxSetup then
			if self.PointerOverPulseDuration > 0 and self.PointerOverPulseCursor < 1 and (self.PointerOverPulseCursor > 0 or self.IsPointerOver) then
				self.SetPointerOverPulseCursor(math.min(self.PointerOverPulseCursor + dt / self.PointerOverPulseDuration, 1))
			end

			local arrowsFbxWidgetInstance = self.GetArrowsFbxWidgetInstance()

			for k, v in pairs(self.HandAnchors) do
				if v.IsOverAxisPosition and v.IsOverBlendingCursor < 1 then
					v.IsOverBlendingCursor = self.PointerOverBlendInDuration > 0 and math.min(v.IsOverBlendingCursor + dt / self.PointerOverBlendInDuration, 1) or 1
				elseif not v.IsOverAxisPosition and v.IsOverBlendingCursor > 0 then
					v.IsOverBlendingCursor = self.PointerOverBlendOutDuration > 0 and math.max(v.IsOverBlendingCursor - dt / self.PointerOverBlendOutDuration, 0) or 0
				end

				local baseScale = 1

				if v.IsGrabbed then
					local scaleFactor = (math.sin(v.IsGrabbedTime * math.pi * 2 * self.ArrowsPulseSpeed - math.pi * 0.5) + 1) * 0.5
					baseScale = 1 + scaleFactor * self.ArrowsPulseScale
				end

				local sideScale = math.max(self.ControlEnabledBlendCursor, 0.01)
				local arrowNodesInfos = self.ArrowsFbxNodesInfosBySide[k]
				local arrowLocalOffset = Vector4(5, -2)
				local horizontalMatrix = _FFILocalFuncs[99](arrowsFbxWidgetInstance.MeshMediaIndex)

				if v.IsOverAxisPosition and self.IsTriggerZoneArc then
					horizontalMatrix = _FFILocalFuncs[153](horizontalMatrix, "K", v.IsOverAxisPosition)
				end

				if v.TrackerMatrix then
					horizontalMatrix.T = v.TrackerMatrix.T + v.TrackerMatrix * arrowLocalOffset
				end

				_CScript.S08550122798525662615856702349857039842514(arrowsFbxWidgetInstance.MeshMediaIndex, arrowNodesInfos.BaseNode.ObjectIndex, horizontalMatrix)

				local baseMatrix = _FFILocalFuncs[156](arrowNodesInfos.BaseNode.ScrollbarMatrix, _FFILocalFuncs[97](arrowsFbxWidgetInstance.MeshMediaIndex, arrowNodesInfos.BaseNode.ObjectIndex), v.IsOverBlendingCursor)

				_CScript.S0856056368962943671936970234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, arrowNodesInfos.BaseNode.ObjectIndex, baseMatrix * baseScale)

				local leftMatrix = _FFILocalFuncs[156](arrowNodesInfos.SideNodes[1].ScrollbarMatrix, arrowNodesInfos.SideNodes[1].InitialMatrix, v.IsOverBlendingCursor)

				_CScript.S0856056368962943671936970234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, arrowNodesInfos.SideNodes[1].ObjectIndex, leftMatrix * sideScale)

				local rightMatrix = _FFILocalFuncs[156](arrowNodesInfos.SideNodes[2].ScrollbarMatrix, arrowNodesInfos.SideNodes[2].InitialMatrix, v.IsOverBlendingCursor)

				_CScript.S0856056368962943671936970234985703984251(arrowsFbxWidgetInstance.MeshMediaIndex, arrowNodesInfos.SideNodes[2].ObjectIndex, rightMatrix * sideScale)
				_FFILocalFuncs[103](arrowsFbxWidgetInstance.MeshMediaIndex, arrowNodesInfos.BaseNode.ObjectIndex, v.IsOverBlendingCursor == 0, true)
			end

			if self.HandAnchors[1].IsOverBlendingCursor == 0 and self.HandAnchors[2].IsOverBlendingCursor == 0 then
				_FFILocalFuncs[103](arrowsFbxWidgetInstance.MeshMediaIndex, self.ArrowsFbxNodesInfosBySide[1].BaseNode.ObjectIndex, false, true)
			end

			if self.ControlEnabledBlendCursor < 1 and self.IsControlEnabled then
				self.SetControlEnabledBlendCursor(self.ControlEnabledBlendInDuration > 0 and math.min(self.ControlEnabledBlendCursor + dt / self.ControlEnabledBlendInDuration, 1) or 1)
			elseif self.ControlEnabledBlendCursor > 0 and not self.IsControlEnabled then
				self.SetControlEnabledBlendCursor(self.ControlEnabledBlendOutDuration > 0 and math.max(self.ControlEnabledBlendCursor - dt / self.ControlEnabledBlendOutDuration, 0) or 0)
			end
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.UpdateMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:ScrollbarUpdateMatrix")
		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)

		local globalMatrix = self.WidgetBinding.GlobalMatrix
		local rightHandAnchor = self.HandAnchors[2]
		local rightHandMatrix = nil

		if rightHandAnchor.MotionID and not rightHandAnchor.IsGrabbed then
			rightHandMatrix = globalMatrix:Clone()

			if self.HandAnchors[2].IsOverAxisPosition then
				rightHandMatrix.T = globalMatrix.T + globalMatrix * self.AxisToLocalPosition(self.HandAnchors[2].IsOverAxisPosition)
			end

			_CScript.S060516042476841237119268023498570398(rightHandAnchor.MotionID, rightHandMatrix)
		end

		local leftHandAnchor = self.HandAnchors[1]
		local leftHandMatrix = nil

		if leftHandAnchor.MotionID and not leftHandAnchor.IsGrabbed then
			local leftHandMatrix = globalMatrix:Clone()

			if self.HandAnchors[1].IsOverAxisPosition then
				leftHandMatrix.T = globalMatrix.T + globalMatrix * self.AxisToLocalPosition(self.HandAnchors[1].IsOverAxisPosition)
			end

			_CScript.S060516042476841237119268023498570398(leftHandAnchor.MotionID, leftHandMatrix)
		end

		_CScript.S0739085425373811416208320234985()

		if self.WidgetBinding.GlobalIsVisible then
			local color = Vector4(1, 0, 0, 1)

			if self.IsPointerOver then
				color = Vector4(0, 1, 0, 1)
			end

			if DEBUG_DISPLAY_TRIGGER_ZONE then
				if self.IsTriggerZoneArc then
					RenderDebugArc(color, globalMatrix, self.TriggerZoneArcRadius, self.TriggerZoneArcAngle, self.TriggerZoneArcThickness, self.TriggerZoneBottomTopFrontBack)
				else
					RenderDebugBoxLine(color, globalMatrix, self.TriggerZoneLeftBottomBack, self.TriggerZoneRightTopFront)
				end

				if leftHandMatrix then
					RenderDebugMatrix(leftHandMatrix * 0.25)
				end

				if rightHandMatrix then
					RenderDebugMatrix(rightHandMatrix * 0.25)
				end
			end
		end

		self.WidgetBinding.UpdateSubWidgetsMatrix()
	end

	function self.AxisToLocalPosition(axisPosition)
		if self.IsTriggerZoneArc then
			return Vector4(0, math.sin(axisPosition) * self.TriggerZoneArcRadius, -math.cos(axisPosition) * self.TriggerZoneArcRadius)
		end

		return Vector4(0, axisPosition, 0)
	end

	function self.LocalToAxisPosition(localPosition)
		if self.IsTriggerZoneArc then
			local projPos, projAngle, isInside = GetPointProjInArc(localPosition, nil, self.TriggerZoneArcRadius, self.TriggerZoneArcAngle, self.TriggerZoneArcThickness)

			return projAngle
		end

		return localPosition.y
	end

	return self
end

function PreloadWidgetScrollBarData(widgetData)
	if widgetData.HandAnchorTemplateName then
		PreloadTemplate(this, widgetData.HandAnchorTemplateName)
	end
end

WIDGET_RegisterWidgetType("ScrollBar", NewWidgetScrollBarInstance, PreloadWidgetScrollBarData)
