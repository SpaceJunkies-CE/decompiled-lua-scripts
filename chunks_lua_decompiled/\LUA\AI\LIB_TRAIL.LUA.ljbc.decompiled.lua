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

dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")

local trailsCounter = 0

function PreloadTrail()
	MAN_TRAIL = MEDIA_Preload("./LUA/AI/MAN_TRAIL.LUA")
end

function CreateTrailAsync()
	trailsCounter = trailsCounter + 1

	return _EngineFuncs[359](MAN_TRAIL, "CreateTrailAsync")
end

function InitTrailAsync(ID, Params)
	_EngineFuncs[384](MAN_TRAIL, "InitTrailAsync", ID, Params)
end

function CreateTrail(Params)
	trailsCounter = trailsCounter + 1

	return _EngineFuncs[359](MAN_TRAIL, "CreateTrail", Params)
end

function StartTrail(ID)
	_EngineFuncs[384](MAN_TRAIL, "StartTrail", ID)
end

function StopTrail(ID)
	_EngineFuncs[384](MAN_TRAIL, "StopTrail", ID)
end

function SetTrailParams(ID, Params)
	_EngineFuncs[384](MAN_TRAIL, "SetTrailParams", ID, Params)
end

function SetTrailIntensity(ID, Intensity)
	_EngineFuncs[384](MAN_TRAIL, "SetTrailParams", ID, {
		Intensity = Intensity
	})
end

function SetTrailColor(ID, Color)
	_EngineFuncs[384](MAN_TRAIL, "SetTrailParams", ID, {
		Color = Color
	})
end

function UpdateTrail(ID)
	return
end

function DestroyTrail(ID)
	_EngineFuncs[384](MAN_TRAIL, "DestroyTrail", ID)

	trailsCounter = trailsCounter - 1
end

function SetTrailReferentialMatrixAndEmitterPos(ID, referentialMatrix, emitterPos)
	_EngineFuncs[384](MAN_TRAIL, "SetTrailParams", ID, {
		ReferentialMatrix = referentialMatrix and referentialMatrix:Clone() or nil,
		Offset = emitterPos and emitterPos:Clone() or nil
	})
end

function CheckTrailsCounter()
	if trailsCounter ~= 0 then
		_EngineFuncs[351]("Some trails are not been cleared from " .. _EngineFuncs[307]())
	end
end

function SetTrailUseVRCameraCorrection(ID, bUseVRCameraCorrection)
	_EngineFuncs[384](MAN_TRAIL, "SetTrailParams", ID, {
		UseVRCameraCorrection = bUseVRCameraCorrection
	})
end
