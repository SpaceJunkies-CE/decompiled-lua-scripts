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
dofile(".\\LUA\\AI\\LIB_AI.LUA")

function PreloadAI(object)
	WORLDAI = MEDIA_Preload("./LUA/WORLD_AI.LUA")
	CAMERALUA = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")
end

function InitAI(object)
	this = object

	_CScript.S0869127939538894663025000234985703(this.SceneMediaIndex, 2)

	local bvMAX = _FFILocalFuncs[87](this.SceneMediaIndex)
	local bvmin = _FFILocalFuncs[86](this.SceneMediaIndex)
	local bvmin, bvMAX = _EngineFuncs[283](this.SceneMediaIndex, this.Object)
	local gmat = _EngineFuncs[285](this.SceneMediaIndex, this.Object)
	bvmin = bvmin * gmat
	bvMAX = bvMAX * gmat
	local delta = bvMAX - bvmin
	local bvCenterPosition = bvmin + delta * 0.5
	local offset = this.Offset.x * gmat.I + this.Offset.y * gmat.J + this.Offset.z * gmat.K
	local position = bvCenterPosition + offset
	position.w = 1
	local motionMat = gmat:Clone()
	motionMat.T = position
	local primitive = this.Primitive or 3

	if primitive == 3 then
		local radius = this.Size or delta:Norm() * 0.5
		this.MotionStaticID = _EngineFuncs[203](Vector4(), radius, true)
	elseif primitive == 1 then
		local halfExtent = this.Size or delta:Norm() * 0.5 * math.cos(math.pi * 0.25)
		halfExtent = halfExtent * Vector4(1, 1, 1, 0)
		this.MotionStaticID = _EngineFuncs[202](Vector4(), halfExtent, true)
	end

	_CScript.S060516042476841237119268023498570398(this.MotionStaticID, motionMat)
	_CScript.S0606162006387041409085600234985703(this.MotionStaticID, "HideCover" .. _CScript.S03770792633994897650922102349857039842514())
	_FFILocalFuncs[75](this.MotionStaticID, 0)
	_EngineFuncs[225](this.MotionStaticID, 1048576, bit.bnot(1048576))
	_EngineFuncs[377](160, "UpdateEditor")
end

function UpdateEditor()
	local camera = _EngineFuncs[352](CAMERALUA, 0)
	local pos = (camera.HeadtoCameraMat * camera.CameraMat).T
	local motionMat = _FFILocalFuncs[78](this.MotionStaticID)
	local norm = (pos - motionMat.T):Norm()

	if (pos - motionMat.T):Norm() < 5000 then
		local primitive = this.Primitive or 3

		if primitive == 3 then
			local radius = this.Size or delta:Norm() * 0.5

			RenderDebugSphere(motionMat.T, radius, Vector4(0.6, 0.01, 0.01, 0.5))
		elseif primitive == 1 then
			local halfExtent = this.Size or delta:Norm() * 0.5 * math.cos(math.pi * 0.25)
			halfExtent = halfExtent * Vector4(1, 1, 1, 0)
			local boxMat = motionMat:Clone()
			boxMat.I = boxMat.I * halfExtent.x
			boxMat.J = boxMat.J * halfExtent.y
			boxMat.K = boxMat.K * halfExtent.z

			RenderDebugBox(boxMat, Vector4(0.6, 0.01, 0.01, 0.5))
		end
	end
end
