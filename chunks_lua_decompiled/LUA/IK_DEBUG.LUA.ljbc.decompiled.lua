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

local ConstraintTypes = {
	PLANE = 4,
	ROTATION = 8,
	BOX = 2,
	DIRECTION = 16,
	POSITION = 1,
	NONE = 0
}
local NoZTest = {
	NoZ = true
}

local function IK_DebugDrawPositionConstraint(SceneId, Constraint, RootMat)
	local Mat = RootMat or Matrix()
	local EBone, Target = _EngineFuncs[414](SceneId, Constraint)
	local ERot = _EngineFuncs[437](SceneId, EBone)
	local EPos = _EngineFuncs[438](SceneId, EBone)
	EPos = Mat * EPos
	Target = Mat * Target

	RenderDebugSphere(EPos, 1.5, Vector4(0.5, 0, 0, 1), nil, NoZTest)
	RenderDebugSphere(Target, 1.5, Vector4(0, 0.5, 0, 1), nil, NoZTest)
end

local function IK_DebugDrawRotationConstraint(SceneId, Constraint, RootMat)
	local Mat = RootMat or Matrix()
	local EBone, Target = _EngineFuncs[415](SceneId, Constraint)
	local EMat = _EngineFuncs[436](SceneId, EBone) * Mat
	local TMat = _FFILocalFuncs[152](Target) * Mat
	TMat.T = EMat.T:Clone()

	RenderDebugMatrix(EMat, nil, NoZTest)
	RenderDebugMatrix(TMat, nil, NoZTest)
end

local function IK_DebugDrawDirectionConstraint(SceneId, Constraint, RootMat)
	local Mat = RootMat or Matrix()
	local EBone, EDir, TDir = _EngineFuncs[415](SceneId, Constraint)
	local ERot = _EngineFuncs[437](SceneId, EBone)
	local EPos = _EngineFuncs[438](SceneId, EBone)
	EDir = _FFILocalFuncs[131](ERot, EDir)
	EDir.w = 0
	EPos = Mat * EPos
	EDir = Mat * EDir
	Target = Mat * TDir

	RenderDebugVector(EPos, EDir * 50, Vector4(0.5, 0, 0, 1), nil, NoZTest)
	RenderDebugVector(EPos, Target * 50, Vector4(0, 0.5, 0, 1), nil, NoZTest)
end

local function IK_DebugDrawBoxConstraint(SceneId, Constraint, RootMat)
	local Mat = RootMat or Matrix()
	local EBone, Center, Extent = _EngineFuncs[414](SceneId, Constraint)
	local ERot = _EngineFuncs[437](SceneId, EBone)
	local EPos = _EngineFuncs[438](SceneId, EBone)
	local BoxM = Matrix()
	BoxM.I.x = Extent.x
	BoxM.J.y = Extent.y
	BoxM.K.z = Extent.z
	BoxM.T = Center
	BoxM.T.w = 1
	EPos.w = 1
	EPos = Effector * Mat
	BoxM = BoxM * Mat

	RenderDebugSphere(EPos, 4, Vector4(0.5, 0, 0, 1), nil, NoZTest)
	RenderDebugBox(BoxM, Vector4(0, 0.5, 0, 1), nil, NoZTest)
end

local function IK_DebugDrawPlaneConstraint(SceneId, Constraint, RootMat)
	local Mat = RootMat or Matrix()
	local EBone, Normal, Distance = _EngineFuncs[414](SceneId, Constraint)
	local BonePos = _EngineFuncs[438](SceneId, EBone)
	local BoneRot = _EngineFuncs[437](SceneId, EBone)
	local DistOriginBone = _CScript.S10000117817941295821743802349857(BonePos)
	local RemDistance = math.max(0.01, Distance - DistOriginBone)
	local PlanePos = BonePos + Normal * RemDistance
	local I = Normal^Vector4(0, 0, 1)
	local K = I^Normal
	local Mat = Matrix()
	Mat.I = I
	Mat.J = Normal
	Mat.K = K
	Mat.T = PlanePos

	_FFILocalFuncs[160](Mat)

	local BoxMat = Matrix()

	_CScript.S04030343374357280107299802349857039(BoxMat)

	BoxMat.I = Vector4(250, 0, 0)
	BoxMat.J = Vector4(0, 0.1, 0)
	BoxMat.K = Vector4(0, 0, 250)
	BoxMat.T = Vector4(0, 0, 0, 1)

	_FFILocalFuncs[160](BoxMat)

	BoxMat = _FFILocalFuncs[157](BoxMat, Mat) * Mat

	RenderDebugBox(BoxMat, Vector4(0.2, 0.8, 1), nil, NoZTest)
end

function IK_DebugDrawConstraint(SceneId, Constraint, RootMat)
	local otype = _CScript.S027806129855351488909566023498570398425146325278481994957(SceneId, Constraint)
	local ptype = _CScript.S027916984928565926420219023498570398425146325278481994(SceneId, Constraint)

	if otype == ConstraintTypes.DIRECTION then
		IK_DebugDrawDirectionConstraint(SceneId, Constraint, RootMat)
	elseif otype == ConstraintTypes.ROTATION then
		IK_DebugDrawRotationConstraint(SceneId, Constraint, RootMat)
	end

	if ptype == ConstraintTypes.POSITION then
		IK_DebugDrawPositionConstraint(SceneId, Constraint, RootMat)
	elseif ptype == ConstraintTypes.BOX then
		IK_DebugDrawBoxConstraint(SceneId, Constraint, RootMat)
	elseif ptype == ConstraintTypes.PLANE then
		IK_DebugDrawPlaneConstraint(SceneId, Constraint, RootMat)
	end
end

function IK_DrawRotationLimit(SceneId, Bone, root_mat, Scale)
	local mat = root_mat or Matrix()
	local limit_type = _CScript.S02851238436876920130171302349857039842514632527(SceneId, Bone)

	if limit_type == 0 then
		IK_DrawRotationLimit_SwingBV(SceneId, Bone, mat, Scale)
	elseif limit_type == 1 then
		IK_DrawRotationLimit_Hinge(SceneId, Bone, mat, Scale)
	end
end

function IK_DrawRotationLimit_SwingBV(SceneId, Bone, Mat, Scale)
	local BoxMat = _EngineFuncs[424](SceneId, Bone, Scale or 1)
	local BoneMat = _EngineFuncs[436](SceneId, _EngineFuncs[417](SceneId, Bone))
	BoneMat.T = _EngineFuncs[438](SceneId, Bone)
	BoneMat = BoneMat * Mat

	RenderDebugBox(BoxMat * BoneMat, Vector4(0.2, 0.8, 1), nil, NoZTest)

	local CurrentQuat = _EngineFuncs[434](SceneId, Bone)
	local Axis = _EngineFuncs[435](SceneId, Bone):Normalize()
	local Axis = _FFILocalFuncs[131](CurrentQuat, Axis) * Scale

	_FFILocalFuncs[162](Vector4(0.01, 0.01, 0.01), Axis)

	Axis.w = 0

	RenderDebugVector(BoneMat.T, Axis * BoneMat, Vector4(1, 0, 0), nil, NoZTest)
end

function IK_DrawRotationLimit_Hinge(scene, bone, mat, scale)
	if bone == 0 then
		return
	end

	local bone_mat = _EngineFuncs[436](scene, _EngineFuncs[417](scene, bone))
	bone_mat.T = _EngineFuncs[438](scene, bone)
	bone_mat = bone_mat * mat
	local t_min, t_max, sw1_min, sw1_max = _EngineFuncs[423](scene, bone)
	local x, y, z = _EngineFuncs[431](scene, bone)
	local cone_mat = Matrix(x, y, z, Vector4(0, 0, 0, 1))
	local cone1 = _FFILocalFuncs[153](cone_mat:Clone(), "J", sw1_min).I * (scale or 1) * bone_mat
	local cone2 = _FFILocalFuncs[153](cone_mat:Clone(), "J", sw1_max).I * (scale or 1) * bone_mat

	RenderDebugVector(bone_mat.T, cone1, Vector4(1, 1, 0, 1), nil, NoZTest)
	RenderDebugVector(bone_mat.T, cone2, Vector4(1, 1, 0, 1), nil, NoZTest)

	local twist, swing = _EngineFuncs[430](scene, bone)

	RenderDebugVector(bone_mat.T, swing * (scale or 1) * bone_mat, Vector4(1, 0, 0, 1), nil, NoZTest)
end

function IK_DrawRotationLimit_Twist(scene, bone, root_mat, scale)
	if bone == 0 then
		return
	end

	if not _EngineFuncs[431] then
		return
	end

	local mat = root_mat or Matrix()
	local bone_mat = _EngineFuncs[436](scene, _EngineFuncs[417](scene, bone))
	bone_mat.T = _EngineFuncs[438](scene, bone)
	bone_mat = bone_mat * mat
	local t_min, t_max = _EngineFuncs[421](scene, bone)
	local twist, ortho, z = _EngineFuncs[432](scene, bone)
	local twist_mat = Matrix(twist, ortho, z, Vector4(0, 0, 0, 1))
	local twist_min = _FFILocalFuncs[153](twist_mat:Clone(), "I", t_min).J * (scale or 1) * bone_mat
	local twist_med = ortho:Clone() * (scale or 1) * bone_mat
	local twist_max = _FFILocalFuncs[153](twist_mat:Clone(), "I", t_max).J * (scale or 1) * bone_mat

	RenderDebugVector(bone_mat.T, twist_min, Vector4(0, 1, 0, 1), nil, NoZTest)
	RenderDebugVector(bone_mat.T, twist_med, Vector4(0, 1, 0, 1) * 0.5, nil, NoZTest)
	RenderDebugVector(bone_mat.T, twist_max, Vector4(0, 1, 0, 1), nil, NoZTest)

	local twist, _ = _EngineFuncs[430](scene, bone)

	RenderDebugVector(bone_mat.T, twist * (scale or 1) * bone_mat, Vector4(0, 0, 1, 1), nil, NoZTest)
end

function IK_DrawRotationLimit_References(scene, bone, root_mat, scale)
	if not _EngineFuncs[431] then
		return
	end

	local mat = root_mat or Matrix()
	local x, y, z = _EngineFuncs[431](scene, bone)
	local ref_mat = Matrix(x, y, z, Vector4(0, 0, 0, 1))
	local bone_mat = _EngineFuncs[436](scene, bone) * mat
	ref_mat = ref_mat * bone_mat
	local t = ref_mat.T:Clone()
	ref_mat = ref_mat * 0.1
	ref_mat.T = t

	RenderDebugMatrix(ref_mat, nil, {
		NoZ = true
	})
end

function IK_DrawPositionLimit(SceneId, Bone, RootMat, Scale)
	return
end

function IK_DrawCenterOfGravity(SceneId, RootMat)
	local Mat = RootMat or Matrix()
	local GCenter = IK_GetCenterOfGravity(SceneId)
	GCenter.w = 1
	GCenter = GCenter * Mat

	RenderDebugSphere(GCenter, 2, Vector4(0.2, 0.1, 0, 1), nil, NoZTest)
end
