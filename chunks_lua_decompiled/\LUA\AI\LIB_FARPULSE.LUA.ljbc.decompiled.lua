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

dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")

local AlbedoPulseStrength = 0
local PulseRadius, LocalCenterPos = nil
PulseSequence = {
	{
		sign = 1,
		duration = 20,
		pow = 0.5
	},
	{
		sign = 1,
		duration = 300,
		pow = 0
	},
	{
		sign = -1,
		duration = 350,
		pow = 0.9
	},
	{
		sign = 0,
		duration = 1200,
		pow = 0
	}
}
PULSE_TIME = 0

for _, seq in pairs(PulseSequence) do
	PULSE_TIME = PULSE_TIME + seq.duration
end

IsPulseActivated = true

math.randomseed(_CScript.S09231836102136961342571202349857039())

local PulseTime = math.random() * PULSE_TIME

function PreloadFarpulse()
	GraphicLists = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
	SpriteFlare = MEDIA_Preload("./DATA/Assets/UI/star_pulse.png")
	FARPulseColor = Vector4(1, 1, 1, 1)
end

LIB_AddToPreload(PreloadFarpulse)

function _smooth(currentValue, wantedValue, smooth, dtfactor)
	local s = smooth^dtfactor

	return currentValue * s + wantedValue * (1 - s)
end

function pulseObject(color, distmin, distmax)
	if not IsPulseActivated then
		return
	end

	if SnapedBone == -1 then
		local playerLUA = _EngineFuncs[352](this.World, 44)
		local headMat = playerLUA and _EngineFuncs[352](playerLUA, 7)

		if headMat then
			local dtfactor = MOTION_FixedDT and 1 or _CScript.S0920048163272665575829650234985703984() * 90 / 1000
			local smooth = 0.9^dtfactor
			distmin = distmin or 1.5
			distmax = distmax or 10
			color = color or FARPulseColor
			local objmat = _FFILocalFuncs[78](this.MotionID)
			local dist = (objmat.T - headMat.T):Norm() / 100
			PulseTime = PulseTime + _CScript.S0920048163272665575829650234985703984()
			local index = nil
			local time = PulseTime % PULSE_TIME

			for i, seq in ipairs(PulseSequence) do
				if time < seq.duration then
					index = i

					break
				end

				time = time - seq.duration
			end

			local seq = PulseSequence[index]
			local pulse = (seq.sign < 0 and 1 or 0) + (time / seq.duration)^seq.pow * seq.sign
			local strength = math.min(1, (dist - distmin) / distmin)
			color.w = strength
			local omin = _FFILocalFuncs[86](this.SceneMediaIndex)
			local omax = _FFILocalFuncs[87](this.SceneMediaIndex)
			local radius = (omin - omax):Norm() * 0.5
			local pos = (omin + omax) * 0.5
			pos = pos + (headMat.T - pos):Normalize() * radius
			pos.w = 2 * pulse
			local angle = PulseTime * math.pi * 2 * 0.3 * 0.001
			local spriteRot = _FFILocalFuncs[125](headMat.K * -angle)
			local headMatI_xy = Vector4(headMat.I.x, headMat.I.y, 0)
			local spriteRot = _FFILocalFuncs[122](spriteRot, headMat.I, headMatI_xy)
			local up = spriteRot * headMat.J
			up.w = 1

			Draw2DSprite(pos, SpriteFlare, color, true, up)
		end
	else
		_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 0, Vector4(0, 0, 0, 0))
		_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 1, Vector4(0, 0, 0, 0))
		_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 2, Vector4(0, 0, 0, 0))
		_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 3, Vector4(0, 0, 0, 0))
	end
end

function SetIsPulseActivated(value)
	IsPulseActivated = value
end
