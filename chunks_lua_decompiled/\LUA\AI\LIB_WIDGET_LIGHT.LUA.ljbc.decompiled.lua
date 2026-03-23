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

function NewWidgetLightInstance(lightData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	lightData = lightData or {}
	self.WidgetType = "Light"
	self.WidgetData = lightData
	self.WidgetBinding = NewWidgetBinding(self, lightData.Label)

	if isVisibleOverride == nil then
		isVisibleOverride = lightData.IsVisible
	end

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride, alphaOverride or lightData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(lightData.LocalPosition, lightData.LocalAngle, lightData.LocalScale, isVisibleOverride, alphaOverride or lightData.Alpha)
	end

	if lightData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, lightData.TweensData)
	end

	self.WidgetBinding.AddSubWidgetsData(lightData.SubWidgets)

	self.Type = lightData.Type or 2
	self.Radius = lightData.Radius or 100
	self.Color = lightData.Color or Vector4(1, 1, 1, 1)
	self.OffsetToCameraDir = lightData.OffsetToCameraDir or 0

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:LightCreate")

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.Create()
	end

	function self.Destroy()
		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:LightDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		_CScript.S0739085425373811416208320234985()
	end

	function self.IsReady()
		return self.WidgetBinding.AreSubWidgetsReady()
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:LightUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.UpdateMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:LightUpdateMatrix")
		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)

		if self.WidgetBinding.GlobalIsVisible then
			local position = self.WidgetBinding.GlobalMatrix.T:Clone()

			if self.OffsetToCameraDir ~= 0 then
				local cam = _EngineFuncs[352](this.World, 10)

				if cam then
					position = position + (cam.T - position):Normalize() * self.OffsetToCameraDir
				end
			end

			position.w = self.Radius

			AddFastLight(self.Type, position, self.Color, self.WidgetBinding.GlobalMatrix.J, true)
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsMatrix()
	end

	return self
end

function PreloadWidgetLightData(widgetData)
	return
end

WIDGET_RegisterWidgetType("Light", NewWidgetLightInstance, PreloadWidgetLightData)
