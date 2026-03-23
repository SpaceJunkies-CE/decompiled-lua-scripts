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

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")

GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")

THE_SPARK_STACK = {}

for u = 1, 16 do
	THE_SPARK_STACK[u] = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\Spline" .. ".FBX[4Ligthnings" .. u .. "]UNIC")
end

CURRENTSTACKNUM = 1

function DisplayLightningArc_Inner(posBegin, posEnd, tangentBegin, tangentEnd, color, rBegin, rEnd)
	local THE_SPARK = THE_SPARK_STACK[CURRENTSTACKNUM]
	CURRENTSTACKNUM = CURRENTSTACKNUM + 1

	if CURRENTSTACKNUM > 16 then
		CURRENTSTACKNUM = 1
	end

	local THE_SPARK_FOG = THE_SPARK_STACK[CURRENTSTACKNUM]
	CURRENTSTACKNUM = CURRENTSTACKNUM + 1

	if CURRENTSTACKNUM > 16 then
		CURRENTSTACKNUM = 1
	end

	if not _CScript.S0427097092706268675145110234985703984251(THE_SPARK_FOG) then
		return
	end

	local len = (posBegin - posEnd):Norm()
	rBegin = rBegin or 0.02
	local Mat = _FFILocalFuncs[152](_FFILocalFuncs[140](tangentBegin, Vector4(0, 0, 1, 0))) * rBegin
	Mat.T = posBegin
	Mat.T.w = 1
	Mat.K = Mat.K:Normalize()
	Mat.K = Mat.K * len / 100

	_EngineFuncs[286](THE_SPARK, Mat)

	rEnd = rEnd or 0.02
	local MatE = _FFILocalFuncs[152](_FFILocalFuncs[140](tangentEnd, Vector4(0, 0, 1, 0))) * rEnd
	MatE.K = MatE.K:Normalize()
	MatE.K = MatE.K * len / 100
	MatE.T = posEnd
	MatE.T.w = 1

	_CScript.S08550122798525662615856702349857039842514(THE_SPARK, 3, Mat)
	_CScript.S08550122798525662615856702349857039842514(THE_SPARK, 2, MatE)

	local FogZoom = 4
	Mat.I = Mat.I * FogZoom
	Mat.J = Mat.J * FogZoom
	MatE.I = MatE.I * FogZoom
	MatE.J = MatE.J * FogZoom

	_CScript.S08550122798525662615856702349857039842514(THE_SPARK_FOG, 3, Mat)
	_CScript.S08550122798525662615856702349857039842514(THE_SPARK_FOG, 2, MatE)
	_EngineFuncs[286](THE_SPARK, Mat)
	_EngineFuncs[286](THE_SPARK_FOG, Mat)
	_EngineFuncs[359](GraphicLists, "AddFBXToScene_VolumetricFog", THE_SPARK_FOG, color * 0.01 * 1)
	_CScript.S0863045077501208287361270234985703984251(THE_SPARK, 0, Vector4(1, 1, 1, 1))
	_CScript.S0863045077501208287361270234985703984251(THE_SPARK, 1, color)
	_CScript.S0863045077501208287361270234985703984251(THE_SPARK, 2, Vector4(1, 1, 1, 1))
	_CScript.S0863045077501208287361270234985703984251(THE_SPARK, 3, Vector4(0, 1, 1, 1))
	_EngineFuncs[359](GraphicLists, "AddFBXToScene", THE_SPARK)
end

BigNoise = {}
BigNoiseTarget = {}

for u = 1, 64 do
	BigNoise[u] = Vector4()
	BigNoiseTarget[u] = _FFILocalFuncs[201]() * 2 - _FFILocalFuncs[203]()
end

function DisplayLightningArc(posBegin, posEnd, tangentBegin, tangentEnd, color, rBegin, rEnd, noiseFactor, noiseSmooth, Depth)
	if not Depth then
		local len = (posBegin - posEnd):Norm()
		local dir = (posBegin - posEnd):Normalize()
		local dirlight = Vector4(dir.x, dir.y, dir.z, (posBegin - posEnd):Norm())

		_EngineFuncs[359](GraphicLists, "AddLight", 3, dirlight, posEnd, color * 0.01 * math.random(100), len * 0.3, false, false)

		Depth = 1
		TotalLen = (posBegin - posEnd):Norm()
	end

	if math.random(2) == 1 then
		BigNoiseTarget[Depth] = (_FFILocalFuncs[201]() * 2 - _FFILocalFuncs[203]()) * noiseFactor
	end

	BigNoise[Depth] = _FFILocalFuncs[163](BigNoise[Depth], BigNoiseTarget[Depth], noiseSmooth)
	local Len = (posBegin - posEnd):Norm()
	local Noise = BigNoise[Depth] * math.min(Len * 0.1, Len / TotalLen * 70)
	local posBegin_I = (posBegin + posEnd) * 0.5 + Noise
	local tangentBegin_I = posEnd - posBegin
	local WayN = (posBegin - posEnd):Normalize()
	local Perp = tangentBegin:Normalize()
	Perp = Perp - WayN * Perp * WayN
	posBegin_I = posBegin_I + Perp * Len * 0.15
	posBegin_I.w = 1

	tangentBegin_I:Normalize()
	tangentBegin:Normalize()
	tangentEnd:Normalize()

	local rBegin_I = (rBegin + rEnd) * 0.5

	if (posBegin_I - posBegin):Norm() > 40 then
		DisplayLightningArc(posBegin:Clone(), posBegin_I:Clone(), tangentBegin:Clone(), tangentBegin_I:Clone(), color, rBegin, rBegin_I, noiseFactor, noiseSmooth, Depth + 1)
	else
		DisplayLightningArc_Inner(posBegin, posBegin_I, tangentBegin, tangentBegin_I, color, rBegin, rBegin_I)
	end

	DisplayLightningArc_Inner(posBegin_I, posEnd, tangentBegin_I, tangentEnd, color, rBegin_I, rEnd)
end

function End()
	return
end
