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
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
VelocityEmitterL = _CScript.S04260337395015127791801002349857("T:1 S:0 [VelocityEmitterL" .. _CScript.S03770792633994897650922102349857039842514() .. "] FDM")
VelocityEmitterR = _CScript.S04260337395015127791801002349857("T:1 S:0 [VelocityEmitterR" .. _CScript.S03770792633994897650922102349857039842514() .. "] FDM")

function InitAI(object)
	this = object

	_CScript.S0259095495410413595309390234985703984251(VelocityEmitterL, 15)
	_CScript.S0261025877351394055586800234985703984(VelocityEmitterL, 15)
	_CScript.S0257107313596820950055610234985703984251463252(VelocityEmitterL, true)
	_CScript.S0259095495410413595309390234985703984251(VelocityEmitterR, 15)
	_CScript.S0261025877351394055586800234985703984(VelocityEmitterR, 15)
	_CScript.S0257107313596820950055610234985703984251463252(VelocityEmitterR, true)
	_EngineFuncs[377](175, "Update")
end

function Update()
	local left, right = GetPlayerHandPos()

	if left then
		VelocityPosition = right

		_CScript.S026012584565319035823567023498570398425(VelocityEmitterL, left)
		_CScript.S026012584565319035823567023498570398425(VelocityEmitterR, right)
	end
end

function GetPlayerHandPos()
	local playerLUA = _EngineFuncs[352](WORLDIA, 44)

	if playerLUA ~= nil then
		local playerProxy = _EngineFuncs[352](playerLUA, 0)

		if playerProxy ~= nil then
			local handLeft = _EngineFuncs[352](playerLUA, 8)[1]
			local handRight = _EngineFuncs[352](playerLUA, 8)[2]

			return handLeft, handRight
		end
	end
end
