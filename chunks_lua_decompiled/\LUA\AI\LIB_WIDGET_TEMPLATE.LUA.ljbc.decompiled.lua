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

dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")

function NewWidgetTemplateInstance(templateData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	templateData = templateData or {}
	self.WidgetType = "Template"
	self.WidgetData = templateData
	self.WidgetBinding = NewWidgetBinding(self, templateData.Label)

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride or templateData.IsVisible, alphaOverride or templateData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(templateData.LocalPosition, templateData.LocalAngle, templateData.LocalScale, isVisibleOverride or templateData.IsVisible, alphaOverride or templateData.Alpha)
	end

	if templateData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, templateData.TweensData)
	end

	self.WidgetBinding.AddSubWidgetsData(templateData.SubWidgets)

	self.TemplateName = templateData.TemplateName
	self.OverideParameters = templateData.OverideParameters
	self.AnchorOffset = templateData.AnchorOffset
	self.AnchorAngle = templateData.AnchorAngle
	self.AnchorScale = templateData.AnchorScale
	self.UseSceneInsteadMotionAnchor = templateData.UseSceneInsteadMotionAnchor
	self.IsVisibleInMirror = templateData.IsVisibleInMirror
	self.IgnoreLOD = templateData.IgnoreLOD
	self.BlendingDuration = templateData.BlendingDuration or 0.25
	self.OnSpawnedCallback = nil
	self.SceneID = nil
	self.Lua = nil
	self.SceneMediaIndex = nil
	self.MotionID = nil
	self.VisualTransform = nil
	self.LocalMotionMatrixInSceneReferential = nil
	self.SkipTemplateMatrix = false
	self.IsPendingSpawn = true
	self.IsCreated = false
	self.BlendingState = nil

	if GlobalWidgetTemplateInstances == nil then
		GlobalWidgetTemplateInstances = {}
	end

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:TemplateCreate")

		self.IsCreated = true

		table.insert(GlobalWidgetTemplateInstances, self)

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.Create()
	end

	function self.Destroy()
		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:TemplateDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		self.Unspawn()

		for i = 1, #GlobalWidgetTemplateInstances do
			if GlobalWidgetTemplateInstances[i] == self then
				table.remove(GlobalWidgetTemplateInstances, i)

				break
			end
		end

		self.IsCreated = false

		_CScript.S0739085425373811416208320234985()
	end

	function self.IsReady()
		return not self.IsSpawning() and self.WidgetBinding.AreSubWidgetsReady()
	end

	function self.IsSpawning()
		return self.SceneID ~= nil and self.SceneMediaIndex == nil and self.MotionID == nil or self.IsPendingSpawn
	end

	function self.Spawn()
		if self.IsCreated then
			if not self.SceneID then
				if TickCanSpawnWidgetTemplate() then
					GlobalSpawnCounter = GlobalSpawnCounter + 1
					local netName = this.NetName .. ":" .. GlobalSpawnCounter
					local templateName = self.TemplateName
					local overideParameters = self.OverideParameters
					self.SceneID = InstanciateTemplate(this.World, netName, templateName, Matrix(), overideParameters, "OnTemplateSpawned")
					self.SceneMediaIndex = nil
					self.Lua = nil
					self.MotionID = nil
					self.VisualTransform = nil
					self.LocalMotionMatrixInSceneReferential = nil
					self.BlendingState = nil
				else
					self.IsPendingSpawn = true
				end
			else
				self.IsPendingSpawn = false
			end
		else
			self.IsPendingSpawn = true
		end
	end

	function self.Unspawn()
		if self.SceneID then
			_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", self.SceneID)

			self.SceneID = nil
			self.SceneMediaIndex = nil
			self.Lua = nil
			self.MotionID = nil
			self.VisualTransform = nil
			self.LocalMotionMatrixInSceneReferential = nil
			self.BlendingState = nil
		end

		self.IsPendingSpawn = false
	end

	function self.ForgetSpawn(restoreVisualTransform)
		if self.SceneID then
			if restoreVisualTransform and self.MotionID then
				_CScript.S061217402718069490757081023498570398425146325(self.MotionID, self.VisualTransform)
			end

			if self.SceneMediaIndex then
				_FFILocalFuncs[101](self.SceneMediaIndex, -1, 2)
			end

			self.SceneID = nil
			self.SceneMediaIndex = nil
			self.Lua = nil
			self.MotionID = nil
			self.VisualTransform = nil
			self.LocalMotionMatrixInSceneReferential = nil
		end

		self.IsPendingSpawn = false
	end

	function self.SetSkipTemplateMatrix(skip)
		if self.SkipTemplateMatrix ~= skip then
			if skip then
				if self.MotionID then
					_CScript.S061217402718069490757081023498570398425146325(self.MotionID, self.VisualTransform)
				end

				if self.SceneMediaIndex then
					_FFILocalFuncs[101](self.SceneMediaIndex, -1, 2)
				end

				self.BlendingState = nil
			elseif self.MotionID then
				_CScript.S06021366987231127570825502349857039842514632(self.MotionID, Vector4())
				_CScript.S058202966575216521117465023498570398425146325(self.MotionID, Vector4())

				local invSceneMatrix = _FFILocalFuncs[158](_FFILocalFuncs[120](self.ComputeSceneMatrix(self.WidgetBinding.GlobalMatrix), _FFILocalFuncs[203]()))
				local sourceMatrix = _FFILocalFuncs[69](self.MotionID) * _FFILocalFuncs[78](self.MotionID) * invSceneMatrix
				self.BlendingState = {
					Cursor = 0,
					SourceMatrix = sourceMatrix,
					Duration = self.BlendingDuration
				}
			elseif self.SceneMediaIndex then
				local invSceneMatrix = _FFILocalFuncs[158](_FFILocalFuncs[120](self.ComputeSceneMatrix(self.WidgetBinding.GlobalMatrix), _FFILocalFuncs[203]()))
				local sourceMatrix = _FFILocalFuncs[99](self.SceneMediaIndex) * invSceneMatrix
				self.BlendingState = {
					Cursor = 0,
					SourceMatrix = sourceMatrix,
					Duration = self.BlendingDuration
				}
			end

			self.SkipTemplateMatrix = skip
		end
	end

	function OnTemplateSpawned(sceneID, lua)
		for _, sceneInstance in pairs(GlobalWidgetTemplateInstances) do
			if sceneInstance.OnTemplateSpawned(sceneID, lua) then
				return
			end
		end
	end

	function self.OnTemplateSpawned(sceneID, lua)
		if self.SceneID == sceneID then
			self.Lua = lua
			self.SceneMediaIndex = _EngineFuncs[357](lua, "this", "SceneMediaIndex")
			self.MotionID = LUA_GetMotionID(lua)
			self.VisualTransform = _FFILocalFuncs[69](self.MotionID)

			_EngineFuncs[212](self.MotionID, false)

			if not self.IsVisibleInMirror then
				_FFILocalFuncs[102](self.SceneMediaIndex, -1, 2)
			end

			if self.IgnoreLOD then
				_FFILocalFuncs[91](self.SceneMediaIndex)
			end

			if self.UseSceneInsteadMotionAnchor and self.MotionID and self.SceneMediaIndex then
				self.LocalMotionMatrixInSceneReferential = _FFILocalFuncs[158](_FFILocalFuncs[99](self.SceneMediaIndex)) * _FFILocalFuncs[78](self.MotionID)
			end

			_EngineFuncs[356](lua, "EASYGRAB_switch", false)
			_CScript.S079117637734994658582474023498570398425146(self.SceneMediaIndex)

			if not self.WidgetBinding.GlobalIsVisible then
				_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", self.SceneID, false)
				_EngineFuncs[356](lua, "OnHiddenByWidget", true)
			end

			self.BlendingState = nil

			if self.OnSpawnedCallback then
				self:OnSpawnedCallback()
			end

			return true
		end

		return false
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:TemplateUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		if self.IsPendingSpawn then
			self.Spawn()
		end

		if self.BlendingState then
			self.BlendingState.Cursor = self.BlendingState.Duration > 0 and self.BlendingState.Cursor + dt / self.BlendingState.Duration or 1

			if self.BlendingState.Cursor >= 1 then
				self.BlendingState = nil
			end
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.ComputeSceneMatrix(globalMatrix)
		local sceneMatrix = globalMatrix:Clone()

		if self.AnchorOffset then
			sceneMatrix.T = sceneMatrix.T + globalMatrix * self.AnchorOffset
		end

		if self.AnchorAngle then
			sceneMatrix = _FFILocalFuncs[125](self.AnchorAngle) * sceneMatrix
		end

		if self.AnchorScale then
			sceneMatrix = sceneMatrix * self.AnchorScale
		end

		if self.LocalMotionMatrixInSceneReferential then
			sceneMatrix = self.LocalMotionMatrixInSceneReferential * sceneMatrix
		end

		return sceneMatrix
	end

	function self.UpdateMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:TemplateUpdateMatrix")

		local wasVisible = self.WidgetBinding.GlobalIsVisible
		local prevMatrix = self.WidgetBinding.GlobalMatrix

		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)

		local isVisible = self.WidgetBinding.GlobalIsVisible

		if (self.SceneMediaIndex or self.MotionID) and not self.SkipTemplateMatrix then
			local globalMatrix = self.WidgetBinding.GlobalMatrix
			local sceneMatrix = self.ComputeSceneMatrix(globalMatrix)

			if self.BlendingState then
				local move = globalMatrix.T - prevMatrix.T
				local normalizedSceneMatrix = _FFILocalFuncs[120](sceneMatrix, _FFILocalFuncs[203]())
				self.BlendingState.SourceMatrix.T = self.BlendingState.SourceMatrix.T - _FFILocalFuncs[158](normalizedSceneMatrix) * move
				sceneMatrix = _FFILocalFuncs[156](self.BlendingState.SourceMatrix, Matrix(), EaseInOutCubic(self.BlendingState.Cursor, 0, 1, 1)) * normalizedSceneMatrix
			end

			if self.MotionID then
				local visualScale = _FFILocalFuncs[119](globalMatrix * (self.AnchorScale or 1))
				local originalScale = _FFILocalFuncs[119](self.VisualTransform)
				local finalScale = _FFILocalFuncs[211](visualScale, originalScale)
				local visualTransform = _FFILocalFuncs[120](self.VisualTransform, finalScale)
				visualTransform.T = _FFILocalFuncs[211](visualScale, visualTransform.T)

				_CScript.S061217402718069490757081023498570398425146325(self.MotionID, visualTransform)
				_CScript.S060516042476841237119268023498570398(self.MotionID, _FFILocalFuncs[120](sceneMatrix, _FFILocalFuncs[203]()))
			elseif self.SceneMediaIndex then
				_EngineFuncs[286](self.SceneMediaIndex, sceneMatrix)
			end

			if wasVisible ~= isVisible and self.SceneID then
				_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", self.SceneID, isVisible)
				_EngineFuncs[356](self.Lua, "OnHiddenByWidget", not isVisible)
			end
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsMatrix()
	end

	return self
end

local MaxWidgetTemplateSpawnByFrame = 4
local SpawnedWidgetTemplateCountThisFrame = 0
local SpawnedWidgetTemplateLastFrameCount = 0

function TickCanSpawnWidgetTemplate()
	local canSpawn = false

	if SpawnedWidgetTemplateCountThisFrame < MaxWidgetTemplateSpawnByFrame then
		SpawnedWidgetTemplateCountThisFrame = SpawnedWidgetTemplateCountThisFrame + 1
		SpawnedWidgetTemplateLastFrameCount = WIDGET_GetFrameCount()
		canSpawn = true
	elseif WIDGET_GetFrameCount() ~= SpawnedWidgetTemplateLastFrameCount then
		SpawnedWidgetTemplateCountThisFrame = 1
		SpawnedWidgetTemplateLastFrameCount = WIDGET_GetFrameCount()
		canSpawn = true
	end

	return canSpawn
end

function PreloadWidgetTemplateData(widgetData)
	if widgetData.TemplateName then
		PreloadTemplate(this, widgetData.TemplateName)
	end
end

WIDGET_RegisterWidgetType("Template", NewWidgetTemplateInstance, PreloadWidgetTemplateData)
