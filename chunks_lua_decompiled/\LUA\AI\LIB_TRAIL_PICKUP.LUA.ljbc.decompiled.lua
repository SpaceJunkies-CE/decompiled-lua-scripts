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

dofile(".\\LUA\\AI\\LIB_TRAIL.LUA")

GlobalTrailsCount = 0

function NewTrailInstance(trailData)
	local self = {}
	GlobalTrailsCount = GlobalTrailsCount + 1
	self.TrailData = trailData
	self.TrailColor = trailData.Color
	self.Duration = 0.5
	self.ToLeft = nil
	self.ToDown = nil
	self.BubblePos = nil
	self.PickerLua = nil
	self.TrailID = nil
	self.EmitterMatrix = Matrix()
	self.EmitterTween = nil
	self.IsCompleted = false

	function self.Create()
		local trailParams = {
			Lifetime = 250,
			Stride = 5,
			Tiling = 1000,
			FadeInDistance = 20,
			Width = 10,
			UseVRCameraCorrection = true,
			Color = self.TrailColor,
			Offset = Vector4()
		}
		self.TrailID = CreateTrail(trailParams)
	end

	function self.Start(bubblePos, pickerLua, parentMatrix, toLeft, toDown)
		self.ToLeft = toLeft or false
		self.ToDown = toDown or false
		self.BubblePos = bubblePos
		self.PickerLua = pickerLua
		self.EmitterMatrix = Matrix()
		self.IsCompleted = false
		local forwardOffset = 20
		local rotationAngle = math.pi * 0.75
		local startRadius = 150
		local endRadius = 150
		local centerOffset = 3.5
		local startCenter = Vector4(-(startRadius + centerOffset), forwardOffset, 0)
		local endCenter = Vector4(-(endRadius + centerOffset), forwardOffset, 0)
		local startAngle = math.pi * 0.25
		local endAngle = startAngle - rotationAngle

		if self.ToLeft then
			startCenter = Vector4(startRadius + centerOffset, forwardOffset, 0)
			endCenter = Vector4(endRadius + centerOffset, forwardOffset, 0)
			startAngle = -math.pi * 0.25
			endAngle = startAngle + rotationAngle
		end

		local emitterTweenData = {
			Time = self.Duration,
			Keys = {
				Center = {
					startCenter,
					endCenter,
					{
						"EaseOutExpo"
					}
				},
				Angle = {
					startAngle,
					endAngle
				},
				Radius = {
					startRadius,
					endRadius,
					{
						"EaseOutExpo"
					}
				}
			}
		}
		self.EmitterTween = NewTweenPlayer(emitterTweenData, self, function (subject, keyValueTweenResults)
			local emitterPosition = Vector4(-math.sin(keyValueTweenResults.Angle), math.cos(keyValueTweenResults.Angle), 0) * keyValueTweenResults.Radius
			emitterPosition = emitterPosition + keyValueTweenResults.Center
			local inclinaisonAngle = math.pi * 0.2

			if self.ToDown then
				inclinaisonAngle = -math.pi * 0.1
			end

			local verticalOffset = -25

			if subject.ToLeft then
				subject.EmitterMatrix = _FFILocalFuncs[125](Vector4(0, 1, 0) * inclinaisonAngle)
			else
				subject.EmitterMatrix = _FFILocalFuncs[125](Vector4(0, 1, 0) * -inclinaisonAngle)
			end

			subject.EmitterMatrix.T = subject.EmitterMatrix * emitterPosition
			subject.EmitterMatrix.T.z = subject.EmitterMatrix.T.z + verticalOffset
			subject.EmitterMatrix.T.w = 1
			subject.EmitterMatrix = subject.EmitterMatrix * _FFILocalFuncs[125](Vector4(1, 0, 0) * math.pi * -0.5)
		end)

		self.EmitterTween.Play()
		SetTrailReferentialMatrixAndEmitterPos(self.TrailID, parentMatrix:Clone(), self.EmitterMatrix.T)
		StartTrail(self.TrailID)
	end

	function self.Stop()
		StopTrail(self.TrailID)
	end

	function self.Destroy()
		DestroyTrail(self.TrailID)

		self.TrailID = nil
	end

	function self.GetRatio()
		return self.EmitterTween and self.EmitterTween.GetCurrentRatio() or 0
	end

	function self.UpdateState(dt)
		self.IsCompleted = self.EmitterTween.Update(dt)
	end

	function self.UpdateMatrix(parentMatrix)
		SetTrailReferentialMatrixAndEmitterPos(self.TrailID, parentMatrix:Clone(), self.EmitterMatrix.T)
		UpdateTrail(self.TrailID)
	end

	return self
end
