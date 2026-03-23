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

function NewWidgetMirrorInstance(mirrorData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	mirrorData = mirrorData or {}
	self.WidgetType = "Mirror"
	self.WidgetData = mirrorData
	self.WidgetBinding = NewWidgetBinding(self, mirrorData.Label)

	if isVisibleOverride == nil then
		isVisibleOverride = mirrorData.IsVisible
	end

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride, alphaOverride or mirrorData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(mirrorData.LocalPosition, mirrorData.LocalAngle, mirrorData.LocalScale, isVisibleOverride, alphaOverride or mirrorData.Alpha)
	end

	if mirrorData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, mirrorData.TweensData)
	end

	self.WidgetBinding.AddSubWidgetsData(mirrorData.SubWidgets)

	self.MirrorBottomLeft = mirrorData.MirrorBottomLeft or Vector2(-50, -50)
	self.MirrorTopRight = mirrorData.MirrorTopRight or Vector2(50, 50)
	self.UseCamera = mirrorData.UseCamera or false
	self.CameraLocalPosition = mirrorData.CameraLocalPosition or Vector4()
	self.CameraLocalAngle = mirrorData.CameraLocalAngle or Vector4()
	self.CameraFocaleFactor = mirrorData.CameraFocaleFactor or 1
	self.BackgroundImageLabel = mirrorData.BackgroundImageLabel or "MirrorBackground"
	self.BackgroundImageWidget = nil

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:MirrorCreate")

		MIRROR = MIRROR or _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\MIRROR.LUA")
		local mirrorSize = self.MirrorTopRight - self.MirrorBottomLeft

		_EngineFuncs[356](MIRROR, "SetScreenSize", mirrorSize.x, mirrorSize.y)

		if self.WidgetBinding.GlobalIsVisible then
			_EngineFuncs[356](MIRROR, "SetScreenState", true)
		end

		self.BackgroundImageWidget = self.WidgetBinding.GetSubWidgetByLabel(self.BackgroundImageLabel)

		if self.BackgroundImageWidget then
			local offset = self.MirrorBottomLeft + (self.MirrorTopRight - self.MirrorBottomLeft) * 0.5

			self.BackgroundImageWidget.SetImageSize(mirrorSize.x, mirrorSize.y)

			self.BackgroundImageWidget.WidgetBinding.LocalMatrix.T.x = offset.x
			self.BackgroundImageWidget.WidgetBinding.LocalMatrix.T.y = offset.y
		end

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.Create()
	end

	function self.Destroy()
		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:MirrorDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		if self.WidgetBinding.GlobalIsVisible then
			_EngineFuncs[356](MIRROR, "SetScreenState", false)
		end

		_CScript.S0739085425373811416208320234985()
	end

	function self.IsReady()
		return self.WidgetBinding.AreSubWidgetsReady()
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:MirrorUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.SetCorners(bottomLeft, topRight)
		if self.MirrorBottomLeft.x ~= bottomLeft.x or self.MirrorBottomLeft.y ~= bottomLeft.y or self.MirrorTopRight.x ~= topRight.x or self.MirrorTopRight.y ~= topRight.y then
			local mirrorSize = topRight - bottomLeft

			_EngineFuncs[356](MIRROR, "SetScreenSize", mirrorSize.x, mirrorSize.y)

			self.MirrorBottomLeft = bottomLeft
			self.MirrorTopRight = topRight

			if self.BackgroundImageWidget then
				local offset = self.MirrorBottomLeft + (self.MirrorTopRight - self.MirrorBottomLeft) * 0.5

				self.BackgroundImageWidget.SetImageSize(mirrorSize.x, mirrorSize.y)

				self.BackgroundImageWidget.WidgetBinding.LocalMatrix.T.x = offset.x
				self.BackgroundImageWidget.WidgetBinding.LocalMatrix.T.y = offset.y
			end
		end
	end

	function self.SetBottomLeft(bottomLeft)
		if self.MirrorBottomLeft.x ~= bottomLeft.x or self.MirrorBottomLeft.y ~= bottomLeft.y then
			local mirrorSize = self.MirrorTopRight - bottomLeft

			_EngineFuncs[356](MIRROR, "SetScreenSize", mirrorSize.x, mirrorSize.y)

			self.MirrorBottomLeft = bottomLeft

			if self.BackgroundImageWidget then
				local offset = self.MirrorBottomLeft + (self.MirrorTopRight - self.MirrorBottomLeft) * 0.5

				self.BackgroundImageWidget.SetImageSize(mirrorSize.x, mirrorSize.y)

				self.BackgroundImageWidget.WidgetBinding.LocalMatrix.T.x = offset.x
				self.BackgroundImageWidget.WidgetBinding.LocalMatrix.T.y = offset.y
			end
		end
	end

	function self.SetTopRight(topRight)
		if self.MirrorTopRight.x ~= topRight.x or self.MirrorTopRight.y ~= topRight.y then
			local mirrorSize = topRight - self.MirrorBottomLeft

			_EngineFuncs[356](MIRROR, "SetScreenSize", mirrorSize.x, mirrorSize.y)

			self.MirrorTopRight = topRight

			if self.BackgroundImageWidget then
				local offset = self.MirrorBottomLeft + (self.MirrorTopRight - self.MirrorBottomLeft) * 0.5

				self.BackgroundImageWidget.SetImageSize(mirrorSize.x, mirrorSize.y)

				self.BackgroundImageWidget.WidgetBinding.LocalMatrix.T.x = offset.x
				self.BackgroundImageWidget.WidgetBinding.LocalMatrix.T.y = offset.y
			end
		end
	end

	function self.RefreshVisibility()
		_EngineFuncs[356](MIRROR, "SetScreenState", self.WidgetBinding.GlobalIsVisible)
	end

	function self.UpdateMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:MirrorUpdateMatrix")

		local wasVisible = self.WidgetBinding.GlobalIsVisible

		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)

		local isVisible = self.WidgetBinding.GlobalIsVisible

		if wasVisible ~= isVisible then
			if isVisible then
				_EngineFuncs[356](MIRROR, "SetScreenState", true)
			else
				_EngineFuncs[356](MIRROR, "SetScreenState", false)
			end
		end

		if isVisible then
			local offset = self.MirrorBottomLeft + (self.MirrorTopRight - self.MirrorBottomLeft) * 0.5
			local mirrorObjectMatrix = self.WidgetBinding.GlobalMatrix:Clone()
			mirrorObjectMatrix = _FFILocalFuncs[153](mirrorObjectMatrix, "J", math.pi)
			mirrorObjectMatrix.T = mirrorObjectMatrix.T + mirrorObjectMatrix * Vector4(offset.x, offset.y)

			_EngineFuncs[356](MIRROR, "SetScreenPosition", mirrorObjectMatrix)

			if self.UseCamera then
				local cameraMat = self.WidgetBinding.GlobalMatrix:Clone()
				cameraMat = _FFILocalFuncs[125](self.CameraLocalAngle) * cameraMat
				cameraMat.T = self.WidgetBinding.GlobalMatrix.T + self.WidgetBinding.GlobalMatrix * self.CameraLocalPosition
				cameraMat = _FFILocalFuncs[153](cameraMat, "J", math.pi)
				cameraMat.T = cameraMat.T + cameraMat * Vector4(offset.x, offset.y)

				_EngineFuncs[356](MIRROR, "SetUserCamMatrix", cameraMat)
			else
				_EngineFuncs[356](MIRROR, "SetUserCamMatrix", nil)
			end

			if self.CameraFocaleFactor then
				_EngineFuncs[356](MIRROR, "SetFocaleFactor", self.CameraFocaleFactor)
			end
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsMatrix()
	end

	return self
end

function PreloadWidgetMirrorData(widgetData)
	MIRROR = MIRROR or MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\MIRROR.LUA")
end

WIDGET_RegisterWidgetType("Mirror", NewWidgetMirrorInstance, PreloadWidgetMirrorData)
