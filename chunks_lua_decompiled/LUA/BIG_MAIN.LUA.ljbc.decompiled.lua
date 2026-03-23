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

RenderLoop = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP.LUA")
RenderLoop_InitBis = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP_INITBIS.LUA")
WorldUpdate = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_UPDATE.LUA")
GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
PRERENDER = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\MAIN_PRERENDER.LUA")
_2DSPJ = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\2D_SPACEJUNKIES.LUA")
concurencyRun = true

_CScript.S00210761337570461584115502349857039842514632(true)

function MainDoLoop()
	if concurencyRun then
		_CScript.S07380971227376869513807302349857039(9, "======= AI STALL =======")
		_EngineFuncs[381](1)
		_CScript.S0740123054989234860206930234985703(9)
		_EngineFuncs[359](WorldUpdate, "WORLD_POSTUPDATE")
	end

	_CScript.S003204545223456277385028023498570398425()

	if _2DSPJ then
		_EngineFuncs[359](_2DSPJ, "UPDATE_PRERENDER")
	end

	_CScript.S00240917429647998152289102349857039842()
	_CScript.S07380971227376869513807302349857039(18, "======= PRE UPDATE =======")

	local go = _EngineFuncs[359](WorldUpdate, "WORLD_PRE_UPDATE")

	_CScript.S0740123054989234860206930234985703(18)

	if concurencyRun then
		_EngineFuncs[359](RenderLoop, "FreezeAll", go)

		if _CScript.S0006146701233222143203790234985703984() ~= 4 then
			_EngineFuncs[387](187)
		end

		_EngineFuncs[387](186)
		_EngineFuncs[387](1)
		_EngineFuncs[359](RenderLoop_InitBis, "PreInitMainThread")
		_EngineFuncs[359](RenderLoop, "DoLoop")
	else
		_EngineFuncs[359](WorldUpdate, "WORLD_UPDATE")
		_EngineFuncs[359](WorldUpdate, "WORLD_POSTUPDATE")
		_EngineFuncs[359](RenderLoop, "FreezeAll")
		_EngineFuncs[359](PRERENDER, "PreRender")
		_EngineFuncs[359](RenderLoop, "DoLoop")
	end
end

function DoLoop()
	local dependencies = {
		RenderLoop,
		WorldUpdate,
		GraphicLists
	}

	for i, v in ipairs(dependencies) do
		if not _CScript.S0427097092706268675145110234985703984251(v) then
			return
		end
	end

	for i, v in ipairs(dependencies) do
		if _EngineFuncs[359](v, "IsLoadingFinished") == false then
			return
		end
	end

	DoLoop = MainDoLoop

	MainDoLoop()
end

function End()
	return
end
