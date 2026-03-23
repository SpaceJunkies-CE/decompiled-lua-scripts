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

Showlog = false
ShowInfo = false
ShowResources = false
ShowWarnings = false
WINDOWPOS = nil
ShowNetDebug = false
FULLSCREEN = true
selectsav = ""

if selectsav ~= "" then
	_EngineFuncs[305]("./LUA/" .. selectsav)
else
	_EngineFuncs[305]()
end

ShowRaster = 0

local function intToBool(value)
	return value == true or value == 1
end

Showlog = intToBool(Showlog)
ShowInfo = intToBool(ShowInfo)
ShowResources = intToBool(ShowResources)
ShowNetDebug = intToBool(ShowNetDebug)

if WINDOWPOS then
	WINDOWPOS.y = math.max(WINDOWPOS.y, 0)
	WINDOWPOS.z = math.max(WINDOWPOS.z, WINDOWPOS.x + 200)
	WINDOWPOS.w = math.max(WINDOWPOS.w, WINDOWPOS.y + 200)

	_CScript.S002601170313611131316654023498570398(WINDOWPOS)
end

dofile(".\\LUA\\TOOLS.LUA")

DEfaultLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\BIG_MAIN.LUA")
DEfaultLUA_Loading = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\LOADING_SCREEN.LUA")
RenderLoop = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP.LUA")

function DoLoop()
	if FULLSCREEN ~= nil and FULLSCREEN ~= _EngineFuncs[444]() then
		_CScript.S0003037410565923450082890234985703984251(FULLSCREEN)
	end

	FULLSCREEN = nil

	if _CScript.S0427097092706268675145110234985703984251(DEfaultLUA) then
		_EngineFuncs[359](DEfaultLUA, "DoLoop")
	end

	if DEfaultLUA_Loading and not _EngineFuncs[352](DEfaultLUA_Loading, 0) then
		_EngineFuncs[359](DEfaultLUA_Loading, "DoLoop")
	end

	if RenderLoop and _CScript.S0427097092706268675145110234985703984251(RenderLoop) then
		_EngineFuncs[359](RenderLoop, "FinalizeVRBuffer")
	end

	_FFILocalFuncs[16]()
end

function End()
	BigString = WriteTable("FULLSCREEN =", _EngineFuncs[444]())
	BigString = WriteTable(BigString .. "\nWINDOWPOS =", _FFILocalFuncs[237]())
	BigString = WriteTable(BigString .. "\n Showlog =", Showlog)
	BigString = WriteTable(BigString .. "\n ShowInfo =", ShowInfo)
	BigString = WriteTable(BigString .. "\n ShowRaster =", ShowRaster)
	BigString = WriteTable(BigString .. "\n ShowWarnings =", ShowWarnings)
	BigString = WriteTable(BigString .. "\n ShowNetDebug =", ShowNetDebug)

	if selectsav ~= "" then
		_EngineFuncs[306](BigString, "./LUA/" .. selectsav)
	else
		_EngineFuncs[306](BigString)
	end
end
