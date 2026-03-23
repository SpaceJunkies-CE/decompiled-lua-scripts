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

function AddFlex(objName, maxDist, springForce, friction)
	local objRank = _EngineFuncs[272](this.SceneMediaIndex, objName)
	local pos = _EngineFuncs[285](this.SceneMediaIndex, objRank).T:Clone()
	local flex = {
		ObjRank = objRank,
		MaxDist = maxDist or 4,
		SpringForce = springForce or 500,
		Friction = friction or 20,
		Position = pos,
		LastGlobalPos = pos,
		Speed = Vector4()
	}

	return flex
end

function ResetFlex(flex)
	flex.Speed = Vector4()
	flex.Position = _EngineFuncs[285](this.SceneMediaIndex, flex.ObjRank).T:Clone()
	flex.LastGlobalPos = flex.Position:Clone()
end

function UpdateFlex(flex)
	local DT = 0.011
	local lastPos = nil
	local globalDesiredMat = _EngineFuncs[285](this.SceneMediaIndex, flex.ObjRank)
	local velo = nil

	if _EngineFuncs[352](this.World, 14) then
		velo = Vector4()
		lastPos = flex.Position - flex.LastGlobalPos + globalDesiredMat.T
		flex.Position = flex.Position - flex.LastGlobalPos + globalDesiredMat.T
	else
		velo = _FFILocalFuncs[64](this.MotionID, globalDesiredMat.T * _FFILocalFuncs[159](MyMatrix))
		lastPos = flex.Position:Clone()
	end

	flex.Position = flex.Position + flex.Speed * DT
	flex.LastGlobalPos = globalDesiredMat.T:Clone()
	local dir = flex.Position - globalDesiredMat.T
	local dist = dir:Norm()

	if flex.MaxDist < dist then
		dir = dir * flex.MaxDist / dist
		flex.Position = globalDesiredMat.T + dir
	end

	globalDesiredMat.T = flex.Position

	_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, flex.ObjRank, globalDesiredMat)
	_CScript.S07840624901410160186188502349857039842514632527(this.SceneMediaIndex, flex.ObjRank)

	flex.Speed = (flex.Position - lastPos) / DT
	flex.Speed = flex.Speed - dir * DT * flex.SpringForce
	flex.Speed = (flex.Speed - velo) * math.exp(-flex.Friction * DT) + velo
end
