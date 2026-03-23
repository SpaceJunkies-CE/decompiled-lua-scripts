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

MyShader_GlobalFade = _EngineFuncs[292]("\tfloat4 R = vector0;\n\tRETURN(R);\n")
BrightnessValue = 1
local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()

function SetBrightnessValue(val)
	BrightnessValue = val
end

function ApplyOneFade(fadeColor)
	return
end

function GLOBAL_FADE(Color)
	local isPS4 = PlatformIndex == 1 or PlatformIndex == 2
	local a1 = nil

	if isPS4 then
		a1 = 0
	else
		a1 = math.min(math.max(0, 1 - BrightnessValue), 1)
	end

	local fadeColor = Vector4()
	fadeColor.w = Color.w + a1 - Color.w * a1

	if fadeColor.w > 0.005 then
		fadeColor.x = (Color.x * Color.w - Color.x * a1 * Color.w) / fadeColor.w
		fadeColor.y = (Color.y * Color.w - Color.y * a1 * Color.w) / fadeColor.w
		fadeColor.z = (Color.z * Color.w - Color.z * a1 * Color.w) / fadeColor.w

		_CScript.S01641708550801850494754502349857039842514()

		local FRAMBUFSIZEG = _CScript.S01100492263521379739287002349857039842()

		_FFILocalFuncs[176]()
		_FFILocalFuncs[195]()
		_FFILocalFuncs[173](false, false)
		_CScript.S020514617049748632360762023498570398425146()
		_CScript.S089301670716120038480552023498570398(0, fadeColor)
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, FRAMBUFSIZEG.x, FRAMBUFSIZEG.y), MyShader_GlobalFade)
	end

	if isPS4 then
		if fadeColor.w > 0.005 and fadeColor.x == 0 and fadeColor.y == 0 and fadeColor.z == 0 then
			_CScript.S0212037929916077577660380234985703984251()
			_CScript.S0146129758238079246152340234985703984251463252()
			_FFILocalFuncs[195]()

			local blendAlpha = 1 - fadeColor.w

			_CScript.S089214577458789980901724023498570398425(0, blendAlpha, blendAlpha, blendAlpha, blendAlpha)
			_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1) * 100000, MyShader_GlobalFade)
			_CScript.S01641708550801850494754502349857039842514()
		end
	elseif BrightnessValue > 1 then
		local brightNorm = math.min(math.max(0, BrightnessValue * 0.5), 1)

		_CScript.S01641708550801850494754502349857039842514()
		_FFILocalFuncs[195]()
		_CScript.S021100031168953468088972023498570398425146()
		_CScript.S089214577458789980901724023498570398425(0, brightNorm, brightNorm, brightNorm, 1)
		_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1) * 100000, MyShader_GlobalFade)
	end
end
