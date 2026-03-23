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

dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")

local shapeType = 1
local dirty = false

function PreloadAI(object)
	PROBELIGHTS_LUA = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\PROBELIGHTS.LUA")

	return MediasToPreload
end

function DrawEditor()
	return
end

function UpdateEditorAI()
	if EditorMediaMatrix ~= nil then
		local newMatrix = _EngineFuncs[285](this.EditorMediaIndex, 0)

		if dirty or newMatrix ~= EditorMediaMatrix then
			_EngineFuncs[359](PROBELIGHTS_LUA, "RemoveProbeLight", ProbeID)

			ProbeID = _EngineFuncs[359](PROBELIGHTS_LUA, "AddProbeLight", newMatrix, shapeType, this.Overlap, false, Vector4(this.Intensity))
			EditorMediaMatrix = newMatrix
		end

		dirty = false
	end
end

function GetPropOverlap()
	return this.Overlap
end

function SetPropOverlap(value)
	this.Overlap = value
	dirty = true
end

function GetPropOverlapRange()
	return Vector4(1, 2, 0.1)
end

function GetPropIntensity()
	return this.Intensity
end

function SetPropIntensity(value)
	this.Intensity = value
	dirty = true
end

function GetPropIntensityRange()
	return Vector4(0, 4, 0.1)
end

function SaveGizmos()
	return {
		Overlap = this.Overlap,
		Intensity = this.Intensity
	}
end

function InitAI(object)
	this = object
	shapeType = this.Shape
	local scaleVector = Vector4(this.Radius, this.Radius, this.Radius)

	if shapeType == nil then
		shapeType = 1
		scaleVector.y = this.Length
	end

	if not this.Intensity then
		this.Intensity = 1
	end

	local lightMatrix = Matrix(this.Matrix.I * scaleVector.x, this.Matrix.J * scaleVector.y, this.Matrix.K * scaleVector.z, this.Matrix.T)

	if this.EditorMediaIndex ~= nil then
		local scaleMatrix = _FFILocalFuncs[147](scaleVector)

		_CScript.S0856056368962943671936970234985703984251(this.EditorMediaIndex, 0, scaleMatrix)
		_EngineFuncs[286](this.EditorMediaIndex)

		EditorMediaMatrix = _EngineFuncs[285](this.EditorMediaIndex, 0)
	end

	ProbeID = _EngineFuncs[359](PROBELIGHTS_LUA, "AddProbeLight", lightMatrix, shapeType, this.Overlap, false, Vector4(this.Intensity))

	OnLuaEnd(OnEnd)
	AddPropertyFloat("Overlap", "GetPropOverlap", "SetPropOverlap", "GetPropOverlapRange")
	AddPropertyFloat("Intensity", "GetPropIntensity", "SetPropIntensity", "GetPropIntensityRange")
	_EngineFuncs[377](160, "UpdateEditorAI")
end

function OnEnd()
	if _CScript.S0427097092706268675145110234985703984251(PROBELIGHTS_LUA) then
		_EngineFuncs[359](PROBELIGHTS_LUA, "RemoveProbeLight", ProbeID)
	end
end
