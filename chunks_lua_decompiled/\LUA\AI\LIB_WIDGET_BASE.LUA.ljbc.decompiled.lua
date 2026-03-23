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

dofile(".\\LUA\\AI\\LIB_EASING.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_WIDGET_HELPER.LUA")

GlobalWidgetUIDCounter = 0
GlobalSpawnCounter = 0
GlobalCreatedWidgetCounter = 0
local MaxUpdateWidgetsToRenderByFrame = 4
local RegisteredWidgetsToRender = {}
local FactoryFunctionByWidgetType = {}
local PreloadFunctionByWidgetType = {}

function WIDGET_FactoryWidget(widgetData, matrixOverride, isVisibleOverride, alphaOverride)
	local newWidget = nil

	if widgetData then
		newWidget = FactoryFunctionByWidgetType[widgetData.WidgetType](widgetData, matrixOverride, isVisibleOverride, alphaOverride)
	end

	return newWidget
end

function WIDGET_PreloadWidget(widgetData)
	if widgetData then
		local preloadFunction = PreloadFunctionByWidgetType[widgetData.WidgetType]

		if preloadFunction then
			preloadFunction(widgetData)
		end

		if widgetData.SubWidgets then
			for _, v in pairs(widgetData.SubWidgets) do
				WIDGET_PreloadWidget(v)
			end
		end
	end
end

function WIDGET_PreloadWidgets(widgetsData)
	for _, v in pairs(widgetsData) do
		WIDGET_PreloadWidget(v)
	end
end

function WIDGET_RegisterWidgetType(widgetType, factoryFunction, preloadFunction)
	FactoryFunctionByWidgetType[widgetType] = factoryFunction
	PreloadFunctionByWidgetType[widgetType] = preloadFunction
end

function WIDGET_GetFrameCount()
	return CurrentFrameCount or _CScript.S09170199977691478543139802349857039842()
end

function WIDGET_RegisterWidgetToRender(widgetInstance)
	table.insert(RegisteredWidgetsToRender, widgetInstance)
end

function WIDGET_UnregisterWidgetToRender(widgetInstance)
	for i, v in ipairs(RegisteredWidgetsToRender) do
		if widgetInstance == v then
			table.remove(RegisteredWidgetsToRender, i)

			break
		end
	end
end

function WIDGET_UpdateWidgetsToRender()
	_CScript.S07370095462542705278295602349857("Widget:PreUpdate")

	if #RegisteredWidgetsToRender > 0 then
		local widgetsToRender = {}
		local widgetsToRenderCount = math.min(#RegisteredWidgetsToRender, MaxUpdateWidgetsToRenderByFrame)

		for i = 1, widgetsToRenderCount do
			table.insert(widgetsToRender, RegisteredWidgetsToRender[i])
		end

		for _, v in ipairs(widgetsToRender) do
			local countBefore = #RegisteredWidgetsToRender

			v.UpdateRender()

			if countBefore == #RegisteredWidgetsToRender then
				WIDGET_UnregisterWidgetToRender(v)
				WIDGET_RegisterWidgetToRender(v)
			end
		end
	end

	_CScript.S0739085425373811416208320234985()
end

function NewWidgetBinding(myWidget, label)
	local self = {}
	GlobalWidgetUIDCounter = GlobalWidgetUIDCounter + 1
	self.WidgetUID = GlobalWidgetUIDCounter
	self.MyWidget = myWidget
	self.ParentWidget = nil
	self.FirstSubWidget = nil
	self.LastSubWidget = nil
	self.PrevSubWidget = nil
	self.NextSubWidget = nil
	self.SubWidgetsCount = 0
	self.InitLocalMatrix = Matrix()
	self.LocalMatrix = Matrix()
	self.GlobalMatrix = Matrix()
	self.InitLocalIsVisible = true
	self.LocalIsVisible = true
	self.GlobalIsVisible = true
	self.InitLocalAlpha = 1
	self.LocalAlpha = 1
	self.GlobalAlpha = 1
	self.Label = label
	self.IsCreated = false

	function self.Create()
		if self.IsCreated then
			_EngineFuncs[351]("Call of Create() function on a WidgetBinding already created, this should not happen. You try probably to create your widget several times.")

			return
		end

		self.IsCreated = true
		GlobalCreatedWidgetCounter = GlobalCreatedWidgetCounter + 1
		local subWidget = self.FirstSubWidget

		while subWidget do
			if not subWidget.WidgetBinding.IsCreated then
				subWidget.Create()
			end

			subWidget = subWidget.WidgetBinding.NextSubWidget
		end
	end

	function self.Destroy()
		if not self.IsCreated then
			_EngineFuncs[351]("Call of Destroy() function on a not created WidgetBinding, this should not happen. You try probably to destroy your widget several times or destroy a not created widget.")

			return
		end

		self.RemoveAllSubWidgets()

		GlobalCreatedWidgetCounter = GlobalCreatedWidgetCounter - 1
		self.IsCreated = false
	end

	function self.SetInitLocalTRS(localPosition, localAngle, localScale, isVisible, localAlpha)
		self.InitLocalMatrix = Matrix()
		self.InitLocalIsVisible = true

		if localAngle then
			self.InitLocalMatrix = _FFILocalFuncs[125](localAngle)
		end

		if localPosition then
			self.InitLocalMatrix.T = localPosition
		end

		if localScale then
			self.InitLocalMatrix = _FFILocalFuncs[120](self.InitLocalMatrix, localScale)
		end

		if isVisible ~= nil then
			self.InitLocalIsVisible = isVisible
		end

		if localAlpha ~= nil then
			self.InitLocalAlpha = localAlpha
		end

		self.LocalMatrix = self.InitLocalMatrix:Clone()
		self.LocalIsVisible = self.InitLocalIsVisible
		self.LocalAlpha = self.InitLocalAlpha
		self.GlobalMatrix = self.LocalMatrix:Clone()
	end

	function self.SetInitLocalMatrix(localMatrix, isVisible, localAlpha)
		self.InitLocalMatrix = localMatrix:Clone()
		self.InitLocalIsVisible = true

		if isVisible ~= nil then
			self.InitLocalIsVisible = isVisible
		end

		if localAlpha ~= nil then
			self.InitLocalAlpha = localAlpha
		end

		self.LocalMatrix = self.InitLocalMatrix:Clone()
		self.LocalIsVisible = self.InitLocalIsVisible
		self.LocalAlpha = self.InitLocalAlpha
		self.GlobalMatrix = self.LocalMatrix:Clone()
	end

	function self.SetLocalAngle(localAngle)
		self.LocalMatrix = _FFILocalFuncs[146](self.LocalMatrix.T, localAngle, _FFILocalFuncs[119](self.LocalMatrix))
	end

	function self.SetLocalPosition(localPosition)
		self.LocalMatrix.T = localPosition
	end

	function self.SetLocalScale(localScale)
		self.LocalMatrix = _FFILocalFuncs[120](self.LocalMatrix, localScale)
	end

	function self.AreSubWidgetsReady()
		local subWidget = self.FirstSubWidget

		while subWidget do
			if not subWidget.IsReady() then
				return false
			end

			subWidget = subWidget.WidgetBinding.NextSubWidget
		end

		return true
	end

	function self.GetSubWidgetByLabel(label)
		local subWidget = self.FirstSubWidget

		while subWidget do
			if subWidget.WidgetBinding.Label == label then
				return subWidget
			end

			subWidget = subWidget.WidgetBinding.NextSubWidget
		end

		return nil
	end

	function self.GetSubWidgetByLabelPath(labelPath)
		local labelPathTable = {}

		if type(labelPath) == "table" then
			labelPathTable = labelPath
		else
			local regxEverythingExceptSlash = "([^/]+)"

			for x in string.gmatch(labelPath, regxEverythingExceptSlash) do
				table.insert(labelPathTable, x)
			end
		end

		local currentWidget = self.MyWidget

		for _, v in pairs(labelPathTable) do
			currentWidget = currentWidget.WidgetBinding.GetSubWidgetByLabel(v)

			if not currentWidget then
				return nil
			end
		end

		return currentWidget
	end

	function self.GetSubWidgetsByType(type, list)
		local subWidget = self.FirstSubWidget

		while subWidget do
			if subWidget.WidgetType == type then
				table.insert(list, subWidget)
			end

			subWidget = subWidget.WidgetBinding.NextSubWidget
		end
	end

	function self.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha, deepRecurse)
		if parentMatrix ~= nil then
			self.GlobalMatrix = self.LocalMatrix * parentMatrix
		else
			self.GlobalMatrix = self.LocalMatrix:Clone()
		end

		if parentIsVisible ~= nil then
			self.GlobalIsVisible = parentIsVisible and self.LocalIsVisible
		else
			self.GlobalIsVisible = self.LocalIsVisible
		end

		if parentAlpha ~= nil then
			self.GlobalAlpha = parentAlpha * self.LocalAlpha
		else
			self.GlobalAlpha = self.LocalAlpha
		end

		if deepRecurse then
			local subWidget = self.FirstSubWidget

			while subWidget do
				subWidget.WidgetBinding.UpdateGlobalMatrix(self.GlobalMatrix, self.GlobalIsVisible, self.GlobalAlpha, true)

				subWidget = subWidget.WidgetBinding.NextSubWidget
			end
		end
	end

	function self.AddSubWidgetsData(subWidgetsData, doNotCreate)
		if subWidgetsData then
			for _, v in ipairs(subWidgetsData) do
				self.AddSubWidgetData(v, nil, nil, doNotCreate)
			end
		end
	end

	function self.AddSubWidgetData(subWidgetData, matrixOverride, isVisibleOverride, alphaOverride, doNotCreate)
		local subWidget = WIDGET_FactoryWidget(subWidgetData, matrixOverride, isVisibleOverride, alphaOverride)

		if subWidget then
			self.AddSubWidget(subWidget, doNotCreate)
		end

		return subWidget
	end

	function self.AddSubWidget(widgetInstance, doNotCreate)
		widgetInstance.WidgetBinding.ParentWidget = self.MyWidget

		if self.LastSubWidget then
			self.LastSubWidget.WidgetBinding.NextSubWidget = widgetInstance
			widgetInstance.WidgetBinding.PrevSubWidget = self.LastSubWidget
			self.LastSubWidget = widgetInstance
		else
			self.FirstSubWidget = widgetInstance
			self.LastSubWidget = widgetInstance
		end

		if self.IsCreated and not widgetInstance.WidgetBinding.IsCreated and not doNotCreate then
			widgetInstance.Create()
		end

		self.SubWidgetsCount = self.SubWidgetsCount + 1
	end

	function self.RemoveSubWidget(widgetInstance, doNotDestroy)
		if widgetInstance.WidgetBinding.ParentWidget ~= self.MyWidget then
			_EngineFuncs[351]("Call of RemoveSubWidget() function on a not matching parent widget.")

			return
		end

		self.SubWidgetsCount = self.SubWidgetsCount - 1
		local destroySubWidget = doNotDestroy == nil or doNotDestroy == false
		local subWidgetBinding = widgetInstance.WidgetBinding

		if subWidgetBinding.IsCreated then
			if destroySubWidget then
				widgetInstance.Destroy()
			else
				widgetInstance.UpdateMatrix(Matrix())
			end
		end

		subWidgetBinding.ParentWidget = nil

		if widgetInstance == self.FirstSubWidget or widgetInstance == self.LastSubWidget then
			if widgetInstance == self.FirstSubWidget then
				self.FirstSubWidget = subWidgetBinding.NextSubWidget

				if self.FirstSubWidget then
					self.FirstSubWidget.WidgetBinding.PrevSubWidget = nil
				end
			end

			if widgetInstance == self.LastSubWidget then
				self.LastSubWidget = subWidgetBinding.PrevSubWidget

				if self.LastSubWidget then
					self.LastSubWidget.WidgetBinding.NextSubWidget = nil
				end
			end

			subWidgetBinding.PrevSubWidget = nil
			subWidgetBinding.NextSubWidget = nil
		else
			subWidgetBinding.PrevSubWidget.WidgetBinding.NextSubWidget = subWidgetBinding.NextSubWidget
			subWidgetBinding.NextSubWidget.WidgetBinding.PrevSubWidget = subWidgetBinding.PrevSubWidget
			subWidgetBinding.PrevSubWidget = nil
			subWidgetBinding.NextSubWidget = nil
		end
	end

	function self.RemoveSubWidgetByLabel(widgetLabel, doNotDestroy)
		local destroySubWidget = doNotDestroy == nil or doNotDestroy == false
		local subWidget = self.FirstSubWidget

		while subWidget do
			if subWidget.WidgetBinding.Label == widgetLabel then
				self.RemoveSubWidget(subWidget)

				break
			end

			subWidget = subWidget.WidgetBinding.NextSubWidget
		end
	end

	function self.RemoveAllSubWidgets(doNotDestroy)
		self.SubWidgetsCount = 0
		local destroySubWidget = doNotDestroy == nil or doNotDestroy == false
		local subWidget = self.FirstSubWidget

		while subWidget do
			local subWidgetBinding = subWidget.WidgetBinding
			local nextSubWidget = subWidgetBinding.NextSubWidget

			if subWidgetBinding.IsCreated then
				if destroySubWidget then
					subWidget.Destroy()
				else
					subWidget.UpdateMatrix(Matrix())
				end
			end

			subWidgetBinding.ParentWidget = nil
			subWidgetBinding.PrevSubWidget = nil
			subWidgetBinding.NextSubWidget = nil
			subWidget = nextSubWidget
		end

		self.FirstSubWidget = nil
		self.LastSubWidget = nil
	end

	function self.UpdateSubWidgetsState(dt)
		local subWidget = self.FirstSubWidget

		while subWidget do
			subWidget.UpdateState(dt)

			subWidget = subWidget.WidgetBinding.NextSubWidget
		end
	end

	function self.UpdateSubWidgetsMatrix()
		local subWidget = self.FirstSubWidget

		while subWidget do
			subWidget.UpdateMatrix(self.GlobalMatrix, self.GlobalIsVisible, self.GlobalAlpha)

			subWidget = subWidget.WidgetBinding.NextSubWidget
		end
	end

	function self.ForEachSubWidgets(callFunction)
		local subWidget = self.FirstSubWidget

		while subWidget do
			callFunction(subWidget)

			subWidget = subWidget.WidgetBinding.NextSubWidget
		end
	end

	function self.SetIsVisible(isVisible)
		self.LocalIsVisible = isVisible
	end

	function self.GetSubWidgetsCount(recursive)
		if recursive then
			local count = self.SubWidgetsCount
			local subWidget = self.FirstSubWidget

			while subWidget do
				count = count + subWidget.WidgetBinding.GetSubWidgetsCount(true)
				subWidget = subWidget.WidgetBinding.NextSubWidget
			end

			return count
		end

		return self.SubWidgetsCount
	end

	function self.LogOutHierarchy(level)
		local text = ""
		level = level or 0

		if level > 0 then
			for i = 0, level do
				text = text .. "\t"
			end
		end

		text = text .. (self.Label or self.MyWidget.WidgetType) .. " SubWidgetsCount:" .. self.SubWidgetsCount

		_EngineFuncs[349](text)

		local subWidget = self.FirstSubWidget

		while subWidget do
			subWidget.WidgetBinding.LogOutHierarchy(level + 1)

			subWidget = subWidget.WidgetBinding.NextSubWidget
		end
	end

	return self
end

function NewWidgetTweener(myWidget, tweensData)
	local self = {
		MyWidget = myWidget,
		TweensDataByName = tweensData,
		TweensPlayerByName = {},
		Create = function ()
			return
		end
	}

	function self.Destroy()
		for _, v in pairs(self.TweensPlayerByName) do
			v.Stop()
		end
	end

	function self.Update(dt)
		for _, v in pairs(self.TweensPlayerByName) do
			v.Update(dt)
		end
	end

	function self.LoadTween(tweenName)
		local tweenPlayer = self.TweensPlayerByName[tweenName]

		if not tweenPlayer then
			local tweenData = self.TweensDataByName[tweenName]

			if tweenData then
				tweenPlayer = WIDGET_NewTween(tweenData, self.MyWidget)
				self.TweensPlayerByName[tweenName] = tweenPlayer
			end
		end

		return tweenPlayer
	end

	function self.UnloadTween(tweenName)
		local tweenPlayer = self.TweensPlayerByName[tweenName]

		if tweenPlayer then
			tweenPlayer.Stop()
		end

		self.TweensPlayerByName[tweenName] = nil
	end

	function self.Play(tweenName, onCompletedFunction)
		local tweenPlayer = self.TweensPlayerByName[tweenName]
		tweenPlayer = tweenPlayer or self.LoadTween(tweenName)

		if tweenPlayer then
			tweenPlayer.OnCompletedCb = onCompletedFunction

			tweenPlayer.Play()
		end
	end

	function self.Pause(tweenName)
		local tweenPlayer = self.TweensPlayerByName[tweenName]
		tweenPlayer = tweenPlayer or self.LoadTween(tweenName)

		if tweenPlayer then
			tweenPlayer.Pause()
		end
	end

	function self.Resume(tweenName, reverse)
		local tweenPlayer = self.TweensPlayerByName[tweenName]
		tweenPlayer = tweenPlayer or self.LoadTween(tweenName)

		if tweenPlayer then
			tweenPlayer.Resume()

			if reverse ~= nil then
				tweenPlayer.SetReverse(reverse)
			end
		end
	end

	function self.Stop(tweenName)
		local tweenPlayer = self.TweensPlayerByName[tweenName]

		if tweenPlayer then
			tweenPlayer.Stop()
		end
	end

	function self.Reset(tweenName)
		local tweenPlayer = self.TweensPlayerByName[tweenName]

		if tweenPlayer then
			tweenPlayer.Reset()
		end
	end

	function self.SetReverse(tweenName, reverse)
		local tweenPlayer = self.TweensPlayerByName[tweenName]

		if tweenPlayer then
			tweenPlayer.SetReverse(reverse)
		end
	end

	function self.SetTime(tweenName, time)
		local tweenPlayer = self.TweensPlayerByName[tweenName]

		if tweenPlayer then
			tweenPlayer.SetTime(time)
		end
	end

	function self.SetRatio(tweenName, ratio)
		local tweenPlayer = self.TweensPlayerByName[tweenName]

		if tweenPlayer then
			tweenPlayer.SetRatio(ratio)
		end
	end

	function self.IsCompleted(tweenName, reverse)
		local tweenPlayer = self.TweensPlayerByName[tweenName]

		if tweenPlayer and tweenPlayer.IsCompleted then
			if reverse ~= nil then
				return tweenPlayer.IsReverse == reverse
			end

			return true
		end

		return false
	end

	function self.IsPlayingOrPaused(tweenName)
		local tweenPlayer = self.TweensPlayerByName[tweenName]

		if tweenPlayer then
			return tweenPlayer.IsPlayingOrPaused()
		end

		return false
	end

	function self.GetTween(tweenName)
		local tweenPlayer = self.TweensPlayerByName[tweenName]

		return tweenPlayer
	end

	return self
end

function NewWidgetBaseInstance(baseData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	baseData = baseData or {}
	self.WidgetType = "Base"
	self.WidgetData = baseData
	self.WidgetBinding = NewWidgetBinding(self, baseData.Label)

	if isVisibleOverride == nil then
		isVisibleOverride = baseData.IsVisible
	end

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride, alphaOverride or baseData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(baseData.LocalPosition, baseData.LocalAngle, baseData.LocalScale, isVisibleOverride, alphaOverride or baseData.Alpha)
	end

	if baseData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, baseData.TweensData)
	end

	self.WidgetBinding.AddSubWidgetsData(baseData.SubWidgets)

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:BaseCreate")

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.Create()
	end

	function self.Destroy()
		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:BaseDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		_CScript.S0739085425373811416208320234985()
	end

	function self.IsReady()
		return self.WidgetBinding.AreSubWidgetsReady()
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:BaseUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.UpdateMatrix(parentMatrix, isParentVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:BaseUpdateMatrix")
		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, isParentVisible, parentAlpha)
		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsMatrix()
	end

	function self.UpdateRender()
		return
	end

	return self
end

WIDGET_RegisterWidgetType("Base", NewWidgetBaseInstance, nil)
