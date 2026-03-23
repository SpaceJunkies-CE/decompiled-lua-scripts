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

function NewContainer(containerType, capacity, quantity)
	local self = {
		Capacity = capacity,
		Quantity = quantity,
		Type = containerType,
		IsContainer = function ()
			return true
		end
	}

	function self.GetContainerType()
		return self.Type
	end

	function self.GetCapacity()
		return self.Capacity
	end

	function self.SetCapacity(value)
		self.Capacity = value
	end

	function self.GetQuantity()
		return self.Quantity
	end

	function self.SetQuantity(value)
		self.Quantity = value
	end

	function self.GetRatio()
		return self.Quantity / self.Capacity
	end

	function self.SetRatio(ratio)
		self.Quantity = ratio * self.Capacity
	end

	function self.Add(val)
		if val <= 0 then
			return 0
		end

		local preview = val + self.GetQuantity()

		if self.GetCapacity() < preview then
			val = self.GetCapacity() - self.GetQuantity()
		end

		self.Quantity = self.Quantity + val

		return val
	end

	function self.Remove(val)
		if val <= 0 then
			return 0
		end

		if self.GetQuantity() < val then
			val = self.GetQuantity()
		end

		self.Quantity = self.Quantity - val

		return val
	end

	function self.Refill()
		return self.Add(self.GetCapacity())
	end

	function self.Empty()
		self.SetQuantity(0)
	end

	return self
end

function NewLerpedContainer(containerType, capacity, quantity)
	math.randomseed(_CScript.S03770792633994897650922102349857039842514())

	local self = {
		Capacity = capacity,
		Quantity = quantity,
		Type = containerType,
		NextDelta = 0,
		LastDelta = 0,
		RefreshDelay = 0.5
	}
	self.TimeUntilNextUpdate = math.random() * self.RefreshDelay
	self.LastDT = 0
	self.Gain = 0
	self.BeginningOxygenUpdateTime = 0

	function self.UpdateContainer()
		if self.TimeUntilNextUpdate <= 0 then
			self.LastDT = self.BeginningOxygenUpdateTime - self.TimeUntilNextUpdate

			if self.UpdateBeforeContainer then
				self.UpdateBeforeContainer(self.LastDT)
			end

			self.Add(self.Gain * self.LastDT)

			self.Quantity = self.Quantity + self.NextDelta
			self.LastDelta = self.NextDelta
			self.NextDelta = 0

			if self.UpdateAfterContainer then
				self.UpdateAfterContainer(self.LastDT)
			end

			self.TimeUntilNextUpdate = self.TimeUntilNextUpdate + self.RefreshDelay
			self.BeginningOxygenUpdateTime = self.TimeUntilNextUpdate
		end

		self.TimeUntilNextUpdate = self.TimeUntilNextUpdate - _CScript.S0920048163272665575829650234985703984() * 0.001
	end

	function self.GetRefreshDelay()
		return self.RefreshDelay
	end

	function self.IsContainer()
		return true
	end

	function self.GetDelta()
		return self.LastDelta
	end

	function self.GetGain()
		return self.Gain
	end

	function self.SetGain(value)
		self.Gain = value
	end

	function self.GetContainerType()
		return self.Type
	end

	function self.GetCapacity()
		return self.Capacity
	end

	function self.GetQuantity()
		return self.Quantity
	end

	function self.GetInstantQuantity()
		return math.min(math.max(self.Quantity + self.NextDelta + self.Gain, 0), self.Capacity)
	end

	function self.SetQuantity(value)
		self.Quantity = value
	end

	function self.GetRatio()
		return self.Quantity / self.Capacity
	end

	function self.GetInstantRatio()
		return math.min(math.max(self.GetInstantQuantity() / self.Capacity, 0), 1)
	end

	function self.GetLowerRatio()
		return self.Gain / self.Capacity
	end

	function self.SetRatio(ratio)
		self.Quantity = ratio * self.Capacity
		self.NextDelta = 0
	end

	function self.Add(val)
		if val <= 0 then
			return 0
		end

		local preview = self.Quantity + self.NextDelta + val

		if self.GetCapacity() < preview then
			val = self.GetCapacity() - (self.Quantity + self.NextDelta)
		end

		self.NextDelta = self.NextDelta + val

		return val
	end

	function self.Remove(val)
		if val <= 0 then
			return 0
		end

		local preview = self.Quantity + self.NextDelta - val

		if preview < 0 then
			val = self.Quantity + self.NextDelta
		end

		self.NextDelta = self.NextDelta - val

		return val
	end

	function self.Refill()
		return self.Add(self.Capacity)
	end

	function self.InstantRefill()
		self.Quantity = self.Capacity
	end

	function self.GetRatioDelta()
		return self.LastDelta / self.Capacity
	end

	function self.GetLastDT()
		return self.LastDT
	end

	return self
end
