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

dofile("./LUA/IK_DEBUG.LUA")
dofile("./LUA/AI/LIB_DESTROYABLE.LUA")
dofile("./LUA/AI/LIB_BODY.LUA")
dofile("./LUA/AI/LIB_HAPTIC_SUIT.LUA")

MAN_BULLSHIT = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_BULLSHIT.LUA")
local anim_table = {
	{
		name = "ROM_01"
	},
	{
		name = "Neutral_Idle"
	},
	{
		name = "Shoulder"
	},
	{
		name = "Leg01"
	},
	{
		name = "Leg02"
	},
	{
		name = "Leg_FRONT"
	},
	{
		name = "Leg_BACK"
	},
	{
		name = "Leg_RIGHT"
	},
	{
		name = "Leg_DOWN"
	},
	{
		name = "Stand_Idle"
	},
	{
		name = "Stand_Walk"
	}
}
local dt_accum = 0

local function find_anim_by_name(scene, name)
	ANIM_COUNT = ANIM_COUNT or _CScript.S080208042062110588248149023498570398425(scene)

	for i = 0, ANIM_COUNT - 1 do
		local anim_name = _FFILocalFuncs[224](scene, i)

		if anim_name == name then
			return i
		end
	end

	return nil
end

local function InitAnimTable(scene)
	for _, anim in ipairs(anim_table) do
		anim.index = find_anim_by_name(scene, anim.name)
	end
end

local Scene = nil
local spectator_mode = false
local RootToBodyM = Matrix(Vector4(-1, 0, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 1, 0, 0), Vector4(0, -160, -10, 1))
local RootToBodyMTeleport = Matrix(Vector4(-1, 0, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 1, 0, 0), Vector4(0, -70, 0, 1))

local function DrawLimits(BoneT, BodyMat)
	if IK_DRAW_LIMITS > 0 then
		for _, B in pairs(BoneT) do
			local scale = 10

			if type(B) == "number" and B ~= -1 then
				if IK_DRAW_LIMITS == 1 then
					IK_DrawRotationLimit(Scene, B, BodyMat, scale)
					IK_DrawRotationLimit_Twist(Scene, B, BodyMat, scale)
				elseif IK_DRAW_LIMITS == 2 then
					IK_DrawRotationLimit_References(Scene, B, BodyMat, scale)
				end
			elseif type(B) == "table" then
				DrawLimits(B, BodyMat)
			end
		end
	end
end

local function DrawBVS(bone_table, body_mat)
	for _, bone in pairs(bone_table) do
		local scale = 10

		if type(bone) == "number" and B ~= -1 then
			local m = _FFILocalFuncs[229](Scene, bone)
			m = m * body_mat
			local color = Vector4(1, 1, 1, 0)

			RenderDebugBox(m, color)
		elseif type(bone) == "table" then
			DrawBVS(bone, body_mat)
		end
	end
end

local function DrawConstraints(BodyMat)
	for i = 0, _CScript.S028603769007491355477618023498570398425146(Scene) - 1 do
		IK_DebugDrawConstraint(Scene, i, BodyMat)
	end
end

local function DrawIntermediateBones()
	if DRAW_INT_BONES == 1 or DRAW_INT_BONES == 4 then
		for i = 0, _CScript.S082410288975605410834675023498570398425146325278481994957312154(Scene) - 1 do
			local obj = _CScript.S08260014953719169333081002349857039842514632527848199495731215465731(Scene, i)
			local mat = _EngineFuncs[285](Scene, obj)

			RenderDebugMatrix(mat, nil, {
				NoZ = true
			})
		end

		for i = 0, _CScript.S0822178959731223261199680234985703984251463252784819949573121(Scene) - 1 do
			local obj = _CScript.S082112963834528675085761023498570398425146325278481994957312154657(Scene, i)
			local mat = _EngineFuncs[285](Scene, obj)

			RenderDebugMatrix(mat, nil, {
				NoZ = true
			})
		end
	end

	if DRAW_INT_BONES == 2 or DRAW_INT_BONES == 4 then
		for i = 0, _CScript.S08231551286999134266867602349857039842514632527848199495731215(Scene) - 1 do
			local obj = _CScript.S0825001737809222538442510234985703984251463252784819949573121546573(Scene, i)
			local mat = _EngineFuncs[285](Scene, obj)

			RenderDebugMatrix(mat, nil, {
				NoZ = true
			})
		end
	end

	if DRAW_INT_BONES == 3 or DRAW_INT_BONES == 4 then
		for i = 0, _CScript.S0822178959731223261199680234985703984251463252784819949573121(Scene) - 1 do
			local axis, pos = _EngineFuncs[397](Scene, i)

			if axis and pos then
				RenderDebugVector(pos, axis * 25, Vector4(1, 1, 0, 1), nil, {
					NoZ = true
				})
			end
		end
	end
end

local function smoothstep(x)
	return (3 - 2 * x) * x * x
end

local function quat_from_axis_angle(axis, angle)
	local dir = Vector4_AsDirection(axis)

	if math.abs(dir:SqrNorm() - 1) > 0.1 then
		dir = dir:Normalize()
	end

	local half_angle = angle * 0.5
	local sin_ha = math.sin(half_angle)
	local cos_ha = math.cos(half_angle)

	if cos_ha < 0 then
		dir = -dir
		cos_ha = -cos_ha
	end

	return Vector4(dir.x * sin_ha, dir.y * sin_ha, dir.z * sin_ha, cos_ha)
end

local FORCE_SLAVE_BEHAVIOR = false
local BEHAVE_LIKE_MASTER = false

function IKBODY_BehaveLikeMasterCharacter(val)
	BEHAVE_LIKE_MASTER = val
end

local function is_master()
	if FORCE_SLAVE_BEHAVIOR then
		return false
	end

	return IsMasterPlayer() or BEHAVE_LIKE_MASTER
end

local HAS_GRAVITY = _CScript.S0012161490807920329185850234985703984251463("gravity")

local function has_gravity()
	return HAS_GRAVITY
end

local function MakeSimpleSpring(stiffness, damp)
	if stiffness > 1 then
		stiffness = 1
	end

	if stiffness < 0 then
		stiffness = 0
	end

	if damp > 1 then
		damp = 1
	end

	if damp < 0 then
		damp = 0
	end

	return {
		k = stiffness,
		d = damp,
		vel = Vector4(0),
		acc = Vector4(0)
	}
end

local function UpdateSimpleSpring(spring_pos, body_pos, delta_time, spring, spring_vel)
	local one_over_dt = 1 / delta_time
	local one_over_dt_sq = one_over_dt * one_over_dt
	local springv = spring_vel or Vector4(0)
	local deltap = body_pos - spring_pos - spring_vel * delta_time
	spring.acc = one_over_dt_sq * spring.k * -deltap - one_over_dt * spring.d * (spring.vel + springv)
	spring.vel = spring.vel + spring.acc * delta_time
	local new_pos = body_pos + spring.vel * delta_time
	new_pos.w = 1

	return new_pos
end

local function spring_fixed_distance(startp, endp, attachmentp, length, spring)
	local newp = (endp - attachmentp):Normalize() * length + attachmentp
	local mdir = (newp - startp):Normalize()

	if mdir:SqrNorm() > 0.010000000000000002 then
		spring.vel = mdir * spring.vel * mdir
		spring.acc = mdir * spring.acc * mdir
	else
		spring.vel = Vector4(0, 0, 0, 0)
		spring.acc = Vector4(0, 0, 0, 0)
	end

	return Vector4_AsPosition(newp)
end

local function spring_max_distance(startp, endp, attachmentp, length, spring)
	if (endp - attachmentp):SqrNorm() > length * length then
		local res = spring_fixed_distance(startp, endp, attachmentp, length, spring)
		spring.vel = Vector4(0, 0, 0, 0)
		spring.acc = Vector4(0, 0, 0, 0)
	end

	return endp:Clone()
end

local function spring_min_distance(startp, endp, attachmentp, length, spring)
	if (endp - attachmentp):SqrNorm() < length * length then
		return spring_fixed_distance(startp, endp, attachmentp, length, spring)
	end

	return endp:Clone()
end

local function ControllerToHandRight(mat)
	return Matrix(-mat.I, mat.K, mat.J, mat.T)
end

local function ControllerToHandLeft(mat)
	return Matrix(mat.I, mat.K, mat.J, mat.T)
end

local function ControllerToHead(mat)
	return Matrix(-mat.I, mat.J, -mat.K, mat.T)
end

local function ControllerToHips(mat)
	return Matrix(mat.I, mat.K, mat.J, mat.T)
end

local function catchup(vo, vt, dt_ms, time)
	return vo + (vt - vo) * dt_ms / time
end

local function make_walking_anim(transition)
	_CScript.S03041603303031169367191002349857039842514632527(0.75)

	local result = {
		duration = 0,
		timer = 0,
		transition = transition
	}

	if transition ~= 3 then
		local controller = _EngineFuncs[411](Scene, transition)

		if controller then
			result.timer = controller.time
			result.side = controller.side
			result.duration = _CScript.S02901798021310527912766202349857039842514632527848(Scene, transition)
		end
	end

	return result
end

local function get_walking_state()
	if WalkingState == nil then
		WalkingState = {
			state = 0,
			anim = make_walking_anim(3)
		}
	end

	return WalkingState
end

local function lock_foot(lock, side, mats)
	local state = get_walking_state()

	if not state.lock then
		state.lock = {}
	end

	if not lock then
		state.lock[side] = nil
	else
		local body_bones = side == 2 and BODY_BONES.R or BODY_BONES.L
		local toe_local_mat = _EngineFuncs[433](Scene, body_bones.ToeBase)
		local toe_global_mat = _EngineFuncs[436](Scene, body_bones.ToeBase)
		local foot_global_mat = _FFILocalFuncs[159](toe_local_mat) * toe_global_mat
		state.lock[side] = {
			toe_mat = toe_global_mat * mats.Body,
			foot_mat = foot_global_mat * mats.Body
		}
	end
end

local function update_walking_anim(anim, forward, mats)
	local lock_left = true
	local lock_right = true

	if anim.transition ~= 3 then
		_CScript.S029712620976990079821259023498570398425146325(Scene, anim.transition, anim.timer, anim.side)

		local dt_ms = math.min(_CScript.S0920048163272665575829650234985703984(), 30)
		local switch_side = false

		if forward then
			switch_side = anim.timer < 0
		else
			switch_side = anim.timer > 0
			dt_ms = -dt_ms
		end

		if switch_side then
			anim.timer = 0
			anim.side = anim.side == 2 and 1 or 2
		end

		anim.timer = anim.timer + dt_ms
		lock_left, lock_right = _EngineFuncs[412](Scene)

		if anim.duration < math.abs(anim.timer) then
			if anim.transition == 1 then
				anim.side = anim.side == 2 and 1 or 2
			else
				anim.transition = 3
			end

			anim.timer = 0
		end
	end

	if not XXX_HACK or XXX_HACK < 5 then
		lock_right = false
		lock_left = false
		XXX_HACK = XXX_HACK and XXX_HACK + 1 or 0
	end

	lock_foot(lock_right, 2, mats)
	lock_foot(lock_left, 1, mats)
end

local function feet_update_for_gravity_before_motion(mats, velocity, dt_ms)
	walking = get_walking_state()
	local forward = true

	if velocity:SqrNorm() > 25 then
		local direction = velocity:Clone():Normalize()
		local cos_direction_body_front = direction * mats.Body.J
		forward = cos_direction_body_front <= 0
	end

	update_walking_anim(walking.anim, forward, mats)

	if walking.state == 0 then
		if velocity:SqrNorm() > 400 then
			walking.state = 1
			walking.anim = make_walking_anim(1)
		end
	elseif walking.state == 1 then
		if velocity:SqrNorm() < 400 then
			walking.state = 0
			walking.anim = make_walking_anim(3)
		end
	else
		_EngineFuncs[351]("Unreachable code")
	end

	local horizontal_velocity = velocity - Vector4(0, 0, 1, 0) * velocity * Vector4(0, 0, 1, 0)
	local curr_g_center = IK_GetCenterOfGravity(Scene)
	local pred_g_center_world = curr_g_center * mats.Body + horizontal_velocity * dt_ms * 0.001
	local r_foot = _EngineFuncs[438](Scene, BODY_BONES.R.Foot)
	local l_foot = _EngineFuncs[438](Scene, BODY_BONES.L.Foot)
	local avg_foot_z = ((r_foot * mats.Body).z + (l_foot * mats.Body).z) * 0.5
	local g_contact = Vector4(pred_g_center_world.x, pred_g_center_world.y, avg_foot_z, 1)
end

local function feet_update_for_gravity_after_motion(mats, velocity, dt_ms)
	local walking = get_walking_state()

	for side = 1, 2 do
		if walking.lock and walking.lock[side] then
			local body_bones_side = nil

			if side == 1 then
				mats.FootL = walking.lock[side].foot_mat * mats.BodyInverse
				body_bones_side = BODY_BONES.L
			else
				mats.FootR = walking.lock[side].foot_mat * mats.BodyInverse
				body_bones_side = BODY_BONES.R
			end

			_FFILocalFuncs[232](Scene, body_bones_side.ToeBase, body_bones_side.ToeBase, body_bones_side.ToeBase, walking.lock[side].toe_mat * mats.BodyInverse, 1, 1, true, false)
		end
	end
end

local hips_front_ref = Vector4(0, 0, 1, 0)
local head_offset = Vector4(0, 8, 9, 0) * Body_GetScale()

local function hips_direction_get_current()
	local hips_rot = _EngineFuncs[437](Scene, BODY_BONES.Hips)
	local result = Vector4_AsDirection(_FFILocalFuncs[131](hips_rot, hips_front_ref))

	return result
end

local MAX_ANGLE = 1.0471975506

local function hips_direction_compute(mats, current_hips_dir, dt_ms, force_hips)
	arms_max_length = arms_max_length or _EngineFuncs[416](Scene, BODY_BONES.R.Hand) + _EngineFuncs[416](Scene, BODY_BONES.R.ForeArm) + _EngineFuncs[416](Scene, BODY_BONES.R.Arm)
	local min_sqr_norm_dist = 4
	local min_cos_angle_head = 0.1
	local min_cos_angle_arm = -1
	local min_head_sqr_norm = 0.25
	local head_pos = mats.Head.T:Clone()
	local head_dir = Vector4_AsDirection(hips_front_ref * mats.Head)
	local head_to_r = Vector4_AsDirection(mats.HandR.T - head_pos)
	local head_to_l = Vector4_AsDirection(mats.HandL.T - head_pos)
	head_dir.z = 0
	head_to_r.z = 0
	head_to_l.z = 0
	local head_up = Vector4(0, 1, 0, 0) * mats.Head

	if head_up * Vector4(0, 0, 1, 0) < 0 then
		head_dir = -head_dir
	end

	if head_dir:SqrNorm() < min_head_sqr_norm then
		if head_up * current_hips_dir < 0 then
			head_up = -head_up
		end

		head_dir = head_up

		if head_dir:SqrNorm() < min_head_sqr_norm then
			head_dir = current_hips_dir:Clone()
		end

		head_dir.z = 0
	end

	head_dir = head_dir:Normalize()
	local normalized_head_to_r = head_to_r:Clone():Normalize()
	local normalized_head_to_l = head_to_l:Clone():Normalize()

	if head_to_r:SqrNorm() < min_sqr_norm_dist or min_cos_angle_arm > normalized_head_to_r * head_dir then
		head_to_r = Vector4(0, 0, 0, 0)
	end

	if head_to_l:SqrNorm() < min_sqr_norm_dist or min_cos_angle_arm > normalized_head_to_l * head_dir then
		head_to_l = Vector4(0, 0, 0, 0)
	end

	local head_to_r_dist = head_to_r:Norm()
	local head_to_l_dist = head_to_l:Norm()

	if head_to_r_dist > 0.1 then
		head_to_r = head_to_r * 1 / head_to_r_dist
		head_to_r = head_to_r * head_to_l_dist / arms_max_length
	end

	if head_to_l_dist > 0.1 then
		head_to_l = head_to_l * 1 / head_to_l_dist
		head_to_l = head_to_l * head_to_r_dist / arms_max_length
	end

	local arms_dir_mult = 1.5
	local target_hips_dir = (head_dir + head_to_l * arms_dir_mult):Normalize() + (head_dir + head_to_r * arms_dir_mult):Normalize()
	target_hips_dir = target_hips_dir:Normalize()

	if force_hips then
		return target_hips_dir
	end

	local angle = math.acos(math.min(math.max(-1, current_hips_dir * target_hips_dir), 1))
	local hips_dir = Vector4(0)

	if angle < MAX_ANGLE then
		local MIN_TIME_TO_ROTATE = 1000
		local MAX_TIME_TO_ROTATE = 2700
		local time_to_rotate = MIN_TIME_TO_ROTATE + (MAX_TIME_TO_ROTATE - MIN_TIME_TO_ROTATE) * math.min(math.max(0, mats.Head.K * Vector4(0, 0, -1)), 1)
		local diff_01 = math.min(math.max(0, MAX_ANGLE - angle), MAX_ANGLE) / MAX_ANGLE
		local diff_multiplier = 1 * 1 / (1 + math.exp(-6 * (2 * (0.5 + 0.5 * diff_01) - 1))) + 0
		time_to_rotate = math.max(time_to_rotate * diff_multiplier, dt_ms)
		hips_dir = catchup(current_hips_dir, target_hips_dir, dt_ms, time_to_rotate):Normalize()
	else
		local rotation_v = (target_hips_dir^current_hips_dir):Normalize()
		local quat = quat_from_axis_angle(rotation_v, MAX_ANGLE)
		hips_dir = Vector4_AsDirection(_FFILocalFuncs[131](quat, target_hips_dir))
	end

	return hips_dir
end

local MAX_H_HIPS_DIFF = 20
local MAX_V_HIPS_DIFF_P = 2
local MAX_V_HIPS_DIFF_N = 17

local function hips_update(mats, current_vel, dt_ms, force_hips_dir)
	hips_spring = hips_spring or MakeSimpleSpring(0.11, 0.5)
	local old_front = hips_direction_get_current()
	local new_front = hips_direction_compute(mats, old_front, dt_ms, force_hips_dir)
	local up = Vector4(0, 0, 1, 0)
	local right = (up^new_front):Normalize()
	local front = (right^up):Normalize()
	local body_mat = Matrix(right, front, up, Vector4(0, 0, 0, 1))
	local neck_offset_from_head = _FFILocalFuncs[227](Scene) * 1.1
	local hips_offset_from_neck = _FFILocalFuncs[226](Scene)
	local dist_from_neck = hips_offset_from_neck:Norm()
	local head_front = mats.Head.K:Clone()
	local cos_angle = head_front * Vector4(0, 0, -1, 0)
	local hips_offset = hips_offset_from_neck:Clone()

	if cos_angle >= 0 then
		local mult = math.min(math.max(0, cos_angle^2), 1)
		local length_mult = 1 - 0.08 * mult
		local deg = 8 * mult
		local hips_angle = deg * 0.01745329251
		local hips_quat = quat_from_axis_angle(right, hips_angle)
		hips_offset = Vector4_AsDirection(_FFILocalFuncs[131](hips_quat, hips_offset)) * length_mult
	end

	local neck_rot_ratio = 0.75
	local bone_from_body = Matrix(Vector4(1, 0, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 0, 1))
	local body_in_bone = bone_from_body * body_mat
	local neck_matrix = _FFILocalFuncs[156](body_in_bone, mats.Head, neck_rot_ratio)
	neck_matrix.T = _EngineFuncs[438](Scene, BODY_BONES.Neck)
	local neck_offset = neck_offset_from_head * neck_matrix
	local head_pos = mats.Head.T:Clone()
	local neck_pos = mats.Head.T + neck_offset
	mats.neck_pos = neck_pos:Clone()

	if IK_DRAW_NECK_SPINE then
		RenderDebugVector(head_pos * mats.Body, head_offset * Body_GetScale() * mats.Head * mats.Body, Vector4(1, 1, 0, 1), nil, {
			NoZ = true
		})
		RenderDebugVector(head_pos * mats.Body, neck_offset * mats.Body, Vector4(1, 1, 0, 1), nil, {
			NoZ = true
		})
		RenderDebugVector(neck_pos * mats.Body, hips_offset * mats.Body, Vector4(1, 1, 0, 1), nil, {
			NoZ = true
		})
	end

	local desired_hips_pos = Vector4_AsPosition(neck_pos + hips_offset)
	local current_hips_pos = Vector4_AsPosition(_EngineFuncs[438](Scene, BODY_BONES.Hips))
	mats.Hips = body_mat:Clone()

	if is_master() then
		local current_to_desired = Vector4_AsDirection(desired_hips_pos - current_hips_pos)
		local cos_angle_v = current_to_desired * mats.Body.K
		local max_v = cos_angle_v < 0 and MAX_V_HIPS_DIFF_N or MAX_V_HIPS_DIFF_P
		local v_part = Vector4_AsDirection(mats.Body.K * cos_angle_v)
		local h_part = Vector4_AsDirection(current_to_desired - v_part)

		if v_part:SqrNorm() > max_v * max_v then
			v_part = v_part:Normalize() * max_v
		end

		if h_part:SqrNorm() > MAX_H_HIPS_DIFF * MAX_H_HIPS_DIFF then
			h_part = h_part:Normalize() * MAX_H_HIPS_DIFF
		end

		current_to_desired = v_part + h_part
		current_hips_pos = desired_hips_pos - current_to_desired
		local back_cos_angle = -mats.Hips.J * current_to_desired:Clone():Normalize()
		local dist_mult = math.min(math.max(0, current_to_desired:Norm() / (MAX_H_HIPS_DIFF + max_v)), 1)
		local back_mult = math.min(math.max(0, (back_cos_angle + 1) * 0.5), 1)
		local max_time = 4
		local min_time = 0.5
		local one_over_time = 1 / (3 + -2.5 * (dist_mult + back_mult) * 0.5)
		local diff = current_to_desired * dt_ms * 0.001 * one_over_time
		mats.Hips.T = Vector4_AsPosition(current_hips_pos + diff)
		mats.DesiredHipsPos = desired_hips_pos
	else
		local t = UpdateSimpleSpring(desired_hips_pos, current_hips_pos, dt_ms * 0.001, hips_spring, current_vel)
		local length = hips_offset:Norm()
		t = Vector4_AsPosition(neck_pos + (t - neck_pos):Normalize() * length)
		local k = Vector4_AsDirection(neck_pos - t):Normalize()
		local i = (k^new_front):Normalize()
		local j = (i^k):Normalize()
		mats.Hips = Matrix(i, j, k, t)
	end
end

local foot_coll_radius = 13
local foot_offset_from_knee = 0
local FEET_COLLISION_INCLUDE_FLAG = 64
local foot_overlap_query, foot_overlap_query_result = nil

local function feet_check_collision(pos_r, pos_l)
	local r_query = _FFILocalFuncs[46](pos_r, foot_coll_radius, 1, FEET_COLLISION_INCLUDE_FLAG, 4)
	local l_query = _FFILocalFuncs[46](pos_l, foot_coll_radius, 1, FEET_COLLISION_INCLUDE_FLAG, 4)
	foot_overlap_query = {
		frame = _CScript.S09170199977691478543139802349857039842(),
		queries = {
			l_query,
			[2] = r_query
		}
	}

	if foot_overlap_query_result then
		return true
	else
		return false
	end
end

local function feet_check_collision_update()
	foot_overlap_query_result = nil

	if foot_overlap_query and foot_overlap_query.frame == _CScript.S09170199977691478543139802349857039842() then
		local results = _EngineFuncs[181](foot_overlap_query.queries)

		if results and (results[foot_overlap_query.queries[2]] or results[foot_overlap_query.queries[1]]) then
			foot_overlap_query_result = true
		else
			foot_overlap_query_result = false
		end
	end

	foot_overlap_query = nil
end

local feet_raycast_query, feet_raycast_result = nil

local function feet_make_raycast(knee_r, target_r, knee_l, target_l, mats)
	knee_r = knee_r * mats.Body
	target_r = target_r * mats.Body
	knee_l = knee_l * mats.Body
	target_l = target_l * mats.Body
	local ray_r = target_r - knee_r
	local ray_l = target_l - knee_l
	local len_r = ray_r:Norm()
	local len_l = ray_l:Norm()
	ray_r = ray_r * 1 / len_r
	ray_l = ray_l * 1 / len_l
	local origin_r = knee_r + ray_r * foot_offset_from_knee
	local origin_l = knee_l + ray_l * foot_offset_from_knee
	len_r = len_r - foot_offset_from_knee
	len_l = len_l - foot_offset_from_knee
	local query_r = _FFILocalFuncs[55](origin_r, ray_r, len_r, foot_coll_radius, 1, FEET_COLLISION_INCLUDE_FLAG, 4)
	local query_l = _FFILocalFuncs[55](origin_l, ray_l, len_l, foot_coll_radius, 1, FEET_COLLISION_INCLUDE_FLAG, 4)
	feet_raycast_query = {
		right = {
			query = query_r,
			pos = origin_r,
			ray = ray_r
		},
		left = {
			query = query_l,
			pos = origin_l,
			ray = ray_l
		},
		hips_inverse = _FFILocalFuncs[159](mats.Hips * mats.Body),
		frame = _CScript.S09170199977691478543139802349857039842()
	}
	local pos_r = target_r:Clone()
	local pos_l = target_l:Clone()
	local collided_r = false
	local collided_l = false

	if feet_raycast_result then
		if feet_raycast_result.right_pos then
			pos_r = feet_raycast_result.right_pos * mats.Hips
			collided_r = true
		end

		if feet_raycast_result.left_pos then
			pos_l = feet_raycast_result.left_pos * mats.Hips
			collided_l = true
		end
	end

	return collided_r, collided_l, pos_r, pos_l
end

local function feet_update_raycast()
	feet_raycast_result = nil

	if feet_raycast_query and feet_raycast_query.frame == _CScript.S09170199977691478543139802349857039842() then
		local pos_r, pos_l = nil
		local results = _EngineFuncs[181]({
			feet_raycast_query.right.query,
			feet_raycast_query.left.query
		})

		if results then
			if results[feet_raycast_query.right.query] then
				local rcr = results[feet_raycast_query.right.query]
				pos_r = rcr[1].HitPoint - feet_raycast_query.right.ray * foot_coll_radius
				pos_r = pos_r * feet_raycast_query.hips_inverse
			end

			if results[feet_raycast_query.left.query] then
				local rcr = results[feet_raycast_query.left.query]
				pos_l = rcr[1].HitPoint - feet_raycast_query.left.ray * foot_coll_radius
				pos_l = pos_l * feet_raycast_query.hips_inverse
			end

			if pos_r or pos_l then
				feet_raycast_result = {
					right_pos = pos_r,
					left_pos = pos_l
				}
			end
		end
	end

	feet_raycast_query = nil
end

local function feet_update_mat_for_toe(mat, toe_pos, toe_local, spring)
	local dir0 = Vector4_AsDirection(toe_local * mat - mat.T):Normalize()
	local dir1 = Vector4_AsDirection(toe_pos - mat.T):Normalize()
	local max_w = 0.9
	local drot = _FFILocalFuncs[140](dir1, dir0)

	if drot.w < max_w then
		local v = Vector4(drot.x, drot.y, drot.z, 0):Normalize()
		v = v * (1 - max_w * max_w)
		drot = Vector4(v.x, v.y, v.z, 0.85)
		spring.acc = Vector4(0, 0, 0, 0)
		spring.vel = Vector4(0, 0, 0, 0)
	end

	local grot = _FFILocalFuncs[136](mat)
	grot = _FFILocalFuncs[132](drot, grot)
	local t = mat.T:Clone()
	mat = _FFILocalFuncs[152](grot)
	mat.T = t

	return mat
end

local feet_dir_change = nil

function On_change_of_dir(dir)
	local dirTomsg = {
		[0] = "stop",
		"forward",
		"backward",
		"up",
		"down",
		"left",
		"right",
		"rot left",
		"rot right"
	}
	feet_dir_change = dir
end

local function set_intention_anim(sm, dir)
	intention_anims = intention_anims or {
		{
			randomize_symmetry = true,
			intro = 500,
			blend = 0.7,
			symmetry = 0,
			outro = 800,
			index = anim_table[6].index
		},
		{
			randomize_symmetry = true,
			intro = 500,
			blend = 0.7,
			symmetry = 0,
			outro = 800,
			index = anim_table[7].index
		},
		[8] = {
			intro = 100,
			blend = 0.7,
			rot_direction = 1,
			symmetry = 1,
			outro = 400,
			index = anim_table[8].index
		},
		[7] = {
			intro = 100,
			blend = 0.7,
			rot_direction = -1,
			symmetry = 0,
			outro = 400,
			index = anim_table[8].index
		}
	}

	if intention_anims[dir] then
		local symm = intention_anims[dir].symmetry

		if intention_anims[dir].randomize_symmetry then
			if math.random() > 0.5 then
				symm = 1
			else
				symm = 0
			end
		end

		if sm.intention and sm.intention == intention_anims[dir] and sm.intention.symmetry == symm then
			sm.intention.is_repeating = true
		else
			sm.intention = intention_anims[dir]
			sm.intention.is_repeating = false
			sm.intention.symmetry = symm
		end

		return true
	end

	return false
end

local function feet_is_changing_rot(sm)
	if is_master() then
		return false
	end

	if feet_dir_change == 7 or feet_dir_change == 8 then
		local dir = feet_dir_change
		feet_dir_change = nil

		return set_intention_anim(sm, dir)
	end

	return false
end

local function feet_is_changing_dir(sm)
	if is_master() then
		return false
	end

	if feet_dir_change == 1 or feet_dir_change == 2 or feet_dir_change == 3 or feet_dir_change == 4 or feet_dir_change == 5 or feet_dir_change == 6 or feet_dir_change == 0 then
		local dir = feet_dir_change
		feet_dir_change = nil

		return set_intention_anim(sm, dir)
	end

	return false
end

local function make_leg_data(k, length_mul, side)
	if side == 2 then
		STIFF_LEG = math.random() < 0.5 and 2 or 1
	end

	local next_k = 0
	local next_mul = 1

	if side == STIFF_LEG then
		next_k = 0.3 + math.random() * 0.1
		next_mul = 0.7
		dur_len = math.random(500, 800)
	else
		next_k = 0.2 + math.random() * 0.05
		next_mul = 1.02
		dur_len = math.random(800, 1200)
	end

	return {
		length_timer = 0,
		length_duration = dur_len,
		curr_k = k,
		next_k = next_k,
		curr_length_mul = length_mul,
		next_length_mul = next_mul
	}
end

local function make_leg_data_timer()
	return {
		timer = 0,
		duration = math.random(5000, 15000)
	}
end

local function update_leg_data_for_side(spring_change, spring, leg_timer, dt_ms, side)
	local length_t = math.min(math.max(0, spring_change.length_timer / spring_change.length_duration), 1)
	spring.k = spring_change.curr_k + (spring_change.next_k - spring_change.curr_k) * length_t
	local length_m = spring_change.curr_length_mul + (spring_change.next_length_mul - spring_change.curr_length_mul) * length_t
	spring_change.length_timer = spring_change.length_timer + dt_ms

	return spring_change, length_m
end

local function update_leg_data(state_machine, dt_ms)
	if is_master() then
		state_machine.r_foot_spring.k = 0.7
		state_machine.r_foot_spring.d = 0.9
		state_machine.l_foot_spring.k = 0.7
		state_machine.l_foot_spring.d = 0.9
		state_machine.r_toe_spring.k = 0.7
		state_machine.r_toe_spring.d = 0.9
		state_machine.l_toe_spring.k = 0.7
		state_machine.l_toe_spring.d = 0.9
		state_machine.r_leg_length_mul = 1
		state_machine.l_leg_length_mul = 1
	else
		state_machine.r_spring_change, state_machine.r_leg_length_mul = update_leg_data_for_side(state_machine.r_spring_change, state_machine.r_foot_spring, state_machine.leg_data_timer, dt_ms, 2)
		state_machine.l_spring_change, state_machine.l_leg_length_mul = update_leg_data_for_side(state_machine.l_spring_change, state_machine.l_foot_spring, state_machine.leg_data_timer, dt_ms, 1)
		state_machine.leg_data_timer.timer = state_machine.leg_data_timer.timer + dt_ms

		if state_machine.leg_data_timer.duration <= state_machine.leg_data_timer.timer then
			state_machine.leg_data_timer = make_leg_data_timer()
			state_machine.r_spring_change = make_leg_data(state_machine.r_spring_change.next_k, state_machine.r_spring_change.next_length_mul, 2)
			state_machine.l_spring_change = make_leg_data(state_machine.l_spring_change.next_k, state_machine.l_spring_change.next_length_mul, 1)
		end
	end
end

local right_foot_mat = Matrix()
local left_foot_mat = Matrix()
local right_foot_local_mat = Matrix()
local left_foot_local_mat = Matrix()

local function feet_update_before_motion(mats, current_velocity, dt_ms, forced_r_foot, forced_l_foot, force_blend_amount)
	r_foot_obj = r_foot_obj or _EngineFuncs[419](Scene, BODY_BONES.R.Foot)
	l_foot_obj = l_foot_obj or _EngineFuncs[419](Scene, BODY_BONES.L.Foot)
	local dt_s = dt_ms * 0.001
	local coll_out_duration = 1000
	force_blend_amount = force_blend_amount or 0
	local force_pos = (forced_r_foot or forced_l_foot) and force_blend_amount > 0
	feet_sm = feet_sm or {
		idle_anim_timer = 0,
		r_leg_length_mul = 1,
		coll_timer = 0,
		next_state = 0,
		l_leg_length_mul = 1,
		r_foot_center = Matrix(),
		l_foot_center = Matrix(),
		r_foot_spring = MakeSimpleSpring(0.1, 0.4),
		r_spring_change = make_leg_data(0.1, 1, 2),
		l_foot_spring = MakeSimpleSpring(0.1, 0.4),
		l_spring_change = make_leg_data(0.1, 1, 1),
		r_toe_spring = MakeSimpleSpring(0.7, 0.9),
		l_toe_spring = MakeSimpleSpring(0.7, 0.9),
		thight_length = _EngineFuncs[416](Scene, BODY_BONES.R.Leg) * 0.75,
		leg_length = _EngineFuncs[416](Scene, BODY_BONES.R.Foot) + _EngineFuncs[416](Scene, BODY_BONES.R.Leg),
		leg_data_timer = make_leg_data_timer()
	}

	update_leg_data(feet_sm, dt_ms)

	local function print_state(state)
		if state == 0 then
			return "Idle"
		end

		if state == 1 then
			return "Colliding"
		end

		if state == 2 then
			return "ChangingRot"
		end

		if state == 3 then
			return "ChangingRot"
		end

		return "UNKNOWN"
	end

	local function end_transition(feet)
		feet.prev_state = nil
		feet.curr_state = feet.next_state
		feet.next_state = nil
	end

	local function start_transition(feet, next_state)
		feet.prev_state = feet.curr_state
		feet.curr_state = nil
		feet.next_state = next_state
	end

	local function timer_update(timer, dt_ms, duration, reset)
		timer = timer + dt_ms

		if duration < timer then
			if reset then
				return 0
			end

			return duration
		end

		return timer
	end

	local current_r = _EngineFuncs[436](Scene, BODY_BONES.R.Foot)
	local current_l = _EngineFuncs[436](Scene, BODY_BONES.L.Foot)
	local current_r_w = current_r * mats.Body
	local current_l_w = current_l * mats.Body
	local hips_inverse = _FFILocalFuncs[159](mats.Hips)
	local has_collided = false
	local first_frame_collision = false
	local anim_params = {
		symm = 0,
		anim = -1,
		time = 0,
		blend = 0
	}

	if feet_sm.curr_state == nil then
		if feet_sm.prev_state ~= nil and feet_sm.prev_state == 2 and feet_sm.next_state ~= 2 then
			feet_sm.saved_hips = nil
		end

		if feet_sm.next_state == 0 then
			feet_sm.anim_duration = _CScript.S08000936179975461799825802349857039842514(Scene, anim_table[4].index)

			end_transition(feet_sm)
		elseif feet_sm.next_state == 1 then
			first_frame_collision = true

			end_transition(feet_sm)
		elseif feet_sm.next_state == 2 then
			feet_sm.timer = feet_sm.intention.is_repeating and feet_sm.intention.restart_timer or 0
			feet_sm.key = _CScript.S08000936179975461799825802349857039842514(Scene, feet_sm.intention.index)
			feet_sm.saved_hips = feet_sm.saved_hips or mats.Hips:Clone()
			feet_sm.duration = feet_sm.intention.intro + feet_sm.intention.outro

			end_transition(feet_sm)
		elseif feet_sm.next_state == 3 then
			feet_sm.timer = feet_sm.intention.is_repeating and feet_sm.intention.restart_timer or 0
			feet_sm.key = _CScript.S08000936179975461799825802349857039842514(Scene, feet_sm.intention.index)
			feet_sm.duration = feet_sm.intention.intro + feet_sm.intention.outro

			end_transition(feet_sm)
		else
			end_transition(feet_sm)
		end
	end

	if feet_sm.curr_state == 0 then
		anim_params.anim = anim_table[4].index
		anim_params.time = feet_sm.idle_anim_timer
		anim_params.symm = 0
		anim_params.blend = 0
		feet_sm.idle_anim_timer = timer_update(feet_sm.idle_anim_timer, dt_ms * 0.85, feet_sm.anim_duration, true)

		if feet_check_collision(current_r_w.T, current_l_w.T) then
			start_transition(feet_sm, 1)
		elseif feet_is_changing_rot(feet_sm) then
			start_transition(feet_sm, 2)
		elseif feet_is_changing_dir(feet_sm) then
			start_transition(feet_sm, 3)
		end
	elseif feet_sm.curr_state == 1 then
		local foot_r_mat = feet_sm.r_foot_center
		local foot_l_mat = feet_sm.l_foot_center
		local knee_r = _EngineFuncs[438](Scene, BODY_BONES.R.Leg)
		local knee_l = _EngineFuncs[438](Scene, BODY_BONES.L.Leg)
		local coll_r, coll_l, foot_r_pos, foot_l_pos = feet_make_raycast(knee_r, foot_r_mat.T, knee_l, foot_l_mat.T, mats)

		if coll_r then
			feet_sm.r_foot_collision = foot_r_pos * hips_inverse
		end

		if coll_l then
			feet_sm.l_foot_collision = foot_l_pos * hips_inverse
		end

		has_collided = coll_r or coll_l

		if not has_collided and not first_frame_collision then
			if feet_sm.collided_once then
				feet_sm.coll_timer = coll_out_duration
				feet_sm.collided_once = nil
			end

			if feet_is_changing_rot(feet_sm) then
				start_transition(feet_sm, 2)
			elseif feet_is_changing_dir(feet_sm) then
				start_transition(feet_sm, 3)
			else
				start_transition(feet_sm, 0)
			end
		else
			feet_sm.collided_once = has_collided
		end
	elseif feet_sm.curr_state == 2 then
		local function hips_rotate(amount, blend, feet_sm, mats)
			local mat_to_rotate = feet_sm.saved_hips:Clone()
			mat_to_rotate.T = Vector4(0, 0, 0, 1)

			_FFILocalFuncs[153](mat_to_rotate, "K", amount * feet_sm.intention.rot_direction * blend)

			mat_to_rotate.T = mats.Hips.T:Clone()

			return mat_to_rotate
		end

		if feet_sm.timer < feet_sm.intention.intro then
			local blend = smoothstep(math.min(math.max(0, feet_sm.timer / feet_sm.intention.intro), 1))
			anim_params.anim = feet_sm.intention.index
			anim_params.time = feet_sm.key
			anim_params.symm = feet_sm.intention.symmetry
			anim_params.blend = 1 - blend * feet_sm.intention.blend
			feet_sm.intention.restart_timer = feet_sm.timer
		else
			local blend = smoothstep(math.min(math.max(0, (feet_sm.timer - feet_sm.intention.intro) / feet_sm.intention.outro), 1))
			anim_params.anim = feet_sm.intention.index
			anim_params.time = feet_sm.key
			anim_params.symm = feet_sm.intention.symmetry
			anim_params.blend = 1 - feet_sm.intention.blend + blend * feet_sm.intention.blend
			feet_sm.intention.restart_timer = feet_sm.intention.intro * blend
		end

		feet_sm.timer = timer_update(feet_sm.timer, dt_ms, feet_sm.duration, false)

		if feet_check_collision(current_r_w.T, current_l_w.T) then
			start_transition(feet_sm, 1)
		elseif feet_sm.duration <= feet_sm.timer then
			start_transition(feet_sm, 0)
		end
	elseif feet_sm.curr_state == 3 then
		if feet_sm.timer < feet_sm.intention.intro then
			local blend = smoothstep(math.min(math.max(0, feet_sm.timer / feet_sm.intention.intro), 1))
			anim_params.anim = feet_sm.intention.index
			anim_params.time = feet_sm.key
			anim_params.symm = feet_sm.intention.symmetry
			anim_params.blend = 1 - blend * feet_sm.intention.blend
			feet_sm.intention.restart_timer = feet_sm.timer
		else
			local blend = smoothstep(math.min(math.max(0, (feet_sm.timer - feet_sm.intention.intro) / feet_sm.intention.outro), 1))
			anim_params.anim = feet_sm.intention.index
			anim_params.time = feet_sm.key
			anim_params.symm = feet_sm.intention.symmetry
			anim_params.blend = 1 - feet_sm.intention.blend + blend * feet_sm.intention.blend
			feet_sm.intention.restart_timer = feet_sm.intention.intro * blend
		end

		if feet_check_collision(current_r_w.T, current_l_w.T) then
			start_transition(feet_sm, 1)
		elseif feet_sm.duration <= feet_sm.timer then
			start_transition(feet_sm, 0)
		end

		feet_sm.timer = timer_update(feet_sm.timer, dt_ms, feet_sm.duration, false)
	end

	local r_vel = current_velocity
	local l_vel = current_velocity

	if anim_params.anim and anim_params.anim ~= -1 then
		if anim_params.anim ~= anim_table[4].index then
			_FFILocalFuncs[222](Scene, anim_table[4].index, 0, feet_sm.idle_anim_timer, 0)
			_FFILocalFuncs[100](Scene, mats.Body)
		end

		_FFILocalFuncs[222](Scene, anim_params.anim, anim_params.symm, anim_params.time, anim_params.blend)
		_FFILocalFuncs[100](Scene, mats.Body)

		local r_foot_mat = _EngineFuncs[285](Scene, r_foot_obj) * mats.BodyInverse
		local l_foot_mat = _EngineFuncs[285](Scene, l_foot_obj) * mats.BodyInverse
		feet_sm.r_foot_center = r_foot_mat
		feet_sm.l_foot_center = l_foot_mat
		local one_over_dt = 1 / dt_ms
		r_vel = r_vel + (r_foot_mat.T - current_r.T) * one_over_dt
		l_vel = l_vel + (l_foot_mat.T - current_l.T) * one_over_dt
	end

	if feet_have_updated_once == nil then
		feet_have_updated_once = true

		return
	end

	local function get_leg_hips_horizon(hips_pos, foot_pos)
		return Vector4(foot_pos.x, foot_pos.y, hips_pos.z, 1)
	end

	local function foot_pos_ensure_under_hips(pos, hips_mat, amount, last_valid_pos)
		local hips_inv = _FFILocalFuncs[159](hips_mat)
		local local_pos = hips_inv * pos
		local target_y = -amount

		if target_y < local_pos.y then
			if last_valid_pos then
				return last_valid_pos * hips_mat, last_valid_pos
			else
				local new_local_pos = Vector4(local_pos.x, target_y, local_pos.z, 1)

				return hips_mat * new_local_pos, new_local_pos
			end
		end

		return pos, local_pos
	end

	current_r_w = feet_sm.r_foot_center
	current_l_w = feet_sm.l_foot_center

	if has_collided then
		if feet_sm.r_foot_collision then
			current_r_w.T = feet_sm.r_foot_collision * mats.Hips
		end

		if feet_sm.l_foot_collision then
			current_l_w.T = feet_sm.l_foot_collision * mats.Hips
		end
	else
		local r_mult = 1
		local l_mult = 1

		if force_pos then
			local forced_r_w = forced_r_foot * mats.Hips
			local forced_l_w = forced_l_foot * mats.Hips
			current_r_w = _FFILocalFuncs[156](current_r_w, forced_r_w, force_blend_amount)
			current_l_w = _FFILocalFuncs[156](current_l_w, forced_l_w, force_blend_amount)
			r_mult = feet_sm.r_leg_length_mul + (1 - feet_sm.r_leg_length_mul) * force_blend_amount
			l_mult = feet_sm.l_leg_length_mul + (1 - feet_sm.l_leg_length_mul) * force_blend_amount
		end

		if feet_sm.coll_timer > 0 then
			local t = smoothstep(feet_sm.coll_timer / coll_out_duration)

			if feet_sm.r_foot_collision then
				local r = feet_sm.r_foot_collision * mats.Hips
				current_r_w.T = (r - current_r_w.T) * 1 / (1 + math.exp(-6 * (2 * t - 1))) + current_r_w.T
			end

			if feet_sm.l_foot_collision then
				local l = feet_sm.l_foot_collision * mats.Hips
				current_l_w.T = (l - current_l_w.T) * 1 / (1 + math.exp(-6 * (2 * t - 1))) + current_l_w.T
			end

			feet_sm.coll_timer = feet_sm.coll_timer - dt_ms
		else
			feet_sm.coll_timer = 0
		end

		current_r_w.T = mats.Hips.T + (current_r_w.T - mats.Hips.T) * r_mult
		current_l_w.T = mats.Hips.T + (current_l_w.T - mats.Hips.T) * l_mult
		current_r_w.T = UpdateSimpleSpring(current_r_w.T, current_r.T, dt_s, feet_sm.r_foot_spring, r_vel)
		current_l_w.T = UpdateSimpleSpring(current_l_w.T, current_l.T, dt_s, feet_sm.l_foot_spring, l_vel)
		local toe_local_r = _EngineFuncs[435](Scene, BODY_BONES.R.ToeBase)
		local toe_local_l = _EngineFuncs[435](Scene, BODY_BONES.L.ToeBase)
		local toe_center_r = toe_local_r * current_r_w
		local toe_center_l = toe_local_l * current_l_w
		local toe_curr_r = _EngineFuncs[438](Scene, BODY_BONES.R.ToeBase)
		local toe_curr_l = _EngineFuncs[438](Scene, BODY_BONES.L.ToeBase)
		local toe_next_r = UpdateSimpleSpring(toe_center_r, toe_curr_r, dt_s, feet_sm.r_toe_spring, r_vel)
		local toe_next_l = UpdateSimpleSpring(toe_center_l, toe_curr_l, dt_s, feet_sm.l_toe_spring, l_vel)
		toe_next_r = spring_fixed_distance(toe_curr_r, toe_next_r, current_r_w.T, toe_local_r:Norm(), feet_sm.r_toe_spring)
		toe_next_l = spring_fixed_distance(toe_curr_l, toe_next_l, current_l_w.T, toe_local_l:Norm(), feet_sm.l_toe_spring)
		current_r_w = feet_update_mat_for_toe(current_r_w, toe_next_r, toe_local_r, feet_sm.r_toe_spring)
		current_l_w = feet_update_mat_for_toe(current_l_w, toe_next_l, toe_local_l, feet_sm.l_toe_spring)
	end

	current_r_w.T, last_valid_pos_r = foot_pos_ensure_under_hips(current_r_w.T, mats.Hips, feet_sm.thight_length * 0.4, last_valid_pos_r)
	current_l_w.T, last_valid_pos_l = foot_pos_ensure_under_hips(current_l_w.T, mats.Hips, feet_sm.thight_length * 0.4, last_valid_pos_l)
	current_r_w.T = spring_min_distance(current_r.T, current_r_w.T, get_leg_hips_horizon(mats.Hips.T, current_r_w.T), feet_sm.thight_length, feet_sm.r_foot_spring)
	current_l_w.T = spring_min_distance(current_l.T, current_l_w.T, get_leg_hips_horizon(mats.Hips.T, current_l_w.T), feet_sm.thight_length, feet_sm.l_foot_spring)
	old_state = feet_sm.curr_state
	right_foot_local_mat = current_r_w * hips_inverse
	left_foot_local_mat = current_l_w * hips_inverse
	feet_sm.r_foot_center = current_r_w
	feet_sm.l_foot_center = current_l_w
end

local function feet_update_after_motion(mats, current_velocity, dt_ms)
	mats.FootR = right_foot_local_mat * mats.Hips
	mats.FootL = left_foot_local_mat * mats.Hips

	feet_check_collision_update()
	feet_update_raycast()
end

local function ComputeOtherMatrices(mats, current_speed, dt_ms, force_hips_pos, gravity)
	local current_vel = mats.BodyInverse * Vector4_AsDirection(current_speed)

	_CScript.S07370095462542705278295602349857("HipsUpdate")
	hips_update(mats, current_vel, dt_ms, force_hips_pos)

	mats.Hips = ControllerToHips(mats.Hips)

	_CScript.S0739085425373811416208320234985()
	_CScript.S07370095462542705278295602349857("FeetUpdateAfterMotion")

	if not gravity then
		feet_update_after_motion(mats, current_vel, dt_ms)
	else
		feet_update_for_gravity_after_motion(mats, current_vel, dt_ms)
	end

	_CScript.S0739085425373811416208320234985()
end

local HandScales = {}
local HandOffsets = {
	Vector4(8.5, -0.8, 2.5, 0),
	[2] = Vector4(-8.5, -0.8, 2.5, 0)
}

local function UpdateMatrices(BodyM, HeadM, HandRM, HandLM)
	local Mats = {}
	local hands_offset_r = HandOffsets[2] * Body_GetScale()
	local hands_offset_l = HandOffsets[1] * Body_GetScale()

	if HandScales[2].scale then
		hands_offset_r = hands_offset_r * HandScales[2].scale
	end

	if HandScales[1].scale then
		hands_offset_l = hands_offset_l * HandScales[1].scale
	end

	local Root = RootToBodyM:Clone()
	Root.T = Vector4_AsPosition(Root.T * Body_GetScale())
	Mats.Body = Root * BodyM
	Mats.BodyInverse = _FFILocalFuncs[159](Mats.Body)
	Mats.Head = ControllerToHead(HeadM * Mats.BodyInverse)
	Mats.Head.T = Mats.Head.T - head_offset * Mats.Head
	Mats.HandR = ControllerToHandRight(HandRM * Mats.BodyInverse)
	Mats.HandR.T = Mats.HandR.T - hands_offset_r * Mats.HandR
	Mats.HandL = ControllerToHandLeft(HandLM * Mats.BodyInverse)
	Mats.HandL.T = Mats.HandL.T - hands_offset_l * Mats.HandL

	return Mats
end

local finger_bone_hierarchy = {
	0,
	1,
	2,
	0,
	4,
	5,
	6,
	0,
	8,
	9,
	10,
	0,
	12,
	13,
	14,
	0,
	16,
	17,
	18
}
local finger_object_name = {
	"HandThumb1",
	"HandThumb2",
	"HandThumb3",
	"HandIndex0",
	"HandIndex1",
	"HandIndex2",
	"HandIndex3",
	"HandMiddle0",
	"HandMiddle1",
	"HandMiddle2",
	"HandMiddle3",
	"HandRing0",
	"HandRing1",
	"HandRing2",
	"HandRing3",
	"HandPinky0",
	"HandPinky1",
	"HandPinky2",
	"HandPinky3"
}
local finger_object_index = {}

local function find_finger_object_indices()
	finger_object_index[2] = {}
	finger_object_index[1] = {}
	finger_object_index.hands = {
		_EngineFuncs[272](Scene, "BB_PX_L_Hand"),
		[2] = _EngineFuncs[272](Scene, "BB_PX_R_Hand")
	}

	for bone_index, name in ipairs(finger_object_name) do
		finger_object_index[2][bone_index] = _EngineFuncs[272](Scene, "PX_R_" .. name)
	end

	for bone_index, name in ipairs(finger_object_name) do
		finger_object_index[1][bone_index] = _EngineFuncs[272](Scene, "PX_L_" .. name)
	end
end

local function compute_hand_bone_matrices(bones_mat, hand_mat, side)
	local body_scale = Body_GetScale()
	local bones = {}

	for bone_index, mat in ipairs(bones_mat) do
		local parent_index = finger_bone_hierarchy[bone_index]
		local bone = {}
		local parent_mat = nil

		if parent_index == 0 then
			parent_mat = hand_mat
		else
			parent_mat = bones[parent_index].global_mat
		end

		bone.local_mat = mat:Clone()
		bone.global_mat = mat * parent_mat
		bones[bone_index] = bone
	end

	if side == 1 then
		for bone_index, bone in ipairs(bones) do
			local parent_index = finger_bone_hierarchy[bone_index]
			local parent_mat = nil

			if parent_index == 0 then
				parent_mat = hand_mat
			else
				parent_mat = bones[parent_index].global_mat
			end

			local inverse_parent_mat = _FFILocalFuncs[159](parent_mat)
			local mat = bone.global_mat
			mat = Matrix(mat.I, -mat.J, -mat.K, mat.T)
			bone.global_mat = mat
			bone.local_mat = mat * inverse_parent_mat
		end
	end

	return bones
end

local function override_hand_skeleton(bones, finger_objects, side)
	for bone_index, bone in ipairs(bones) do
		local obj_index = finger_objects[bone_index]

		assert(obj_index)
		_CScript.S0856056368962943671936970234985703984251(Scene, obj_index, bone.local_mat)
	end
end

local function debug_draw_hand(bones, side, hand_mat)
	for bone_index, bone in ipairs(bones) do
		local parent_index = finger_bone_hierarchy[bone_index]
		local parent_mat, parent_obj = nil

		if parent_index == 0 then
			parent_obj = finger_object_index.hands[side]
			parent_mat = hand_mat
		else
			parent_obj = finger_object_index[side][parent_index]
			parent_mat = bones[parent_index].global_mat
		end

		local p0 = parent_mat.T:Clone()
		local p1 = bone.global_mat.T:Clone()

		RenderDebugVector(p0, p1 - p0, Vector4(1, 1, 1, 1), nil, {
			NoZ = true
		})

		local obj0 = parent_obj
		local obj1 = finger_object_index[side][bone_index]

		if obj0 and obj1 then
			local p0 = _EngineFuncs[285](Scene, obj0).T:Clone()
			local p1 = _EngineFuncs[285](Scene, obj1).T:Clone()

			RenderDebugVector(p0, p1 - p0, Vector4(1, 1, 0, 1), nil, {
				NoZ = true
			})
		end
	end
end

local gesture_overrides = {
	0,
	0
}

function IK_OverrideSkeletonWithGesture(side)
	gesture_overrides[side] = 300
end

local function update_hand_skeletons(mats)
	local hand_skeletons = nil

	if not is_master() and NetProxy and NetProxy.handsReplica then
		hand_skeletons = _EngineFuncs[455](NetProxy.handsReplica)
	else
		hand_skeletons = _EngineFuncs[457]()
	end

	if hand_skeletons then
		for side = 1, 2 do
			if not GetGrabbedObject(side) and gesture_overrides[side] <= 0 then
				local bone_mats = hand_skeletons[side]

				if bone_mats then
					local hand_mat = _EngineFuncs[285](Scene, finger_object_index.hands[side])
					local bones = compute_hand_bone_matrices(bone_mats, hand_mat, side)

					override_hand_skeleton(bones, finger_object_index[side], side)
				end
			end
		end
	end

	local dt = math.min(15, _CScript.S0920048163272665575829650234985703984())
	gesture_overrides[1] = math.max(0, gesture_overrides[1] - dt)
	gesture_overrides[2] = math.max(0, gesture_overrides[2] - dt)
end

local function PushConstraint(CI, List)
	List[#List + 1] = CI
end

local function SetBodyContraints(mats)
	if mats.Hips == nil then
		return
	end

	_FFILocalFuncs[234](Scene, BODY_BONES.Hips, BODY_BONES.Hips, mats.Hips.T)
	_FFILocalFuncs[233](Scene, BODY_BONES.Hips, BODY_BONES.Hips, mats.Hips)
end

local function SetHeadConstraints(mats)
	if mats.neck_pos then
		_FFILocalFuncs[234](Scene, BODY_BONES.Head, BODY_BONES.Neck, mats.Head.T, 0.2, not IK_NO_FORCE)
		_FFILocalFuncs[234](Scene, BODY_BONES.Neck, BODY_BONES.Hips, mats.neck_pos, 1, false)
		_FFILocalFuncs[233](Scene, BODY_BONES.Head, BODY_BONES.Neck, mats.Head, 0.01, not IK_NO_FORCE)
	else
		_FFILocalFuncs[234](Scene, BODY_BONES.Head, BODY_BONES.Hips, mats.Head.T, 0.4, not IK_NO_FORCE)
		_FFILocalFuncs[233](Scene, BODY_BONES.Head, BODY_BONES.Spine2, mats.Head, 0.01, not IK_NO_FORCE)
	end
end

local function SetHandConstraints(Mat, Side)
	_FFILocalFuncs[234](Scene, BODY_BONES[Side].Hand, BODY_BONES.Spine2, Mat.T, 0.1, not IK_NO_FORCE)
	_FFILocalFuncs[233](Scene, BODY_BONES[Side].Hand, BODY_BONES[Side].Shoulder, Mat, 0.01, not IK_NO_FORCE)
end

local function SetBothHandsConstraints(mats)
	SetHandConstraints(mats.HandR, "R")
	SetHandConstraints(mats.HandL, "L")
end

local function SetFootConstraints(mat, side)
	_FFILocalFuncs[234](Scene, BODY_BONES[side].Foot, BODY_BONES[side].UpLeg, mat.T, 1, not IK_NO_FORCE)
	_FFILocalFuncs[233](Scene, BODY_BONES[side].Foot, BODY_BONES[side].Leg, mat, 0.1, not IK_NO_FORCE)
end

local function SetBothFeetConstraints(mats)
	if mats.FootR then
		SetFootConstraints(mats.FootR, "R")
	end

	if mats.FootL then
		SetFootConstraints(mats.FootL, "L")
	end
end

local function Solve(Mats)
	_EngineFuncs[441](Scene)

	local prev_pose_ratio = 0.3

	_FFILocalFuncs[231](Scene, IK_NUM_ITERATIONS, prev_pose_ratio, 0.3)
	_CScript.S028209611724543657211614023498570398425(Scene)
	_EngineFuncs[440](Scene, Mats.Body)
	updateHandScale(1)
	updateHandScale(2)
	Body_UpdateMotionFromBones(Mats.Body)
end

function SpawnCopyRagdoll(velocity, playerName, IsMaster, IsByCrushing, KillerPeerID)
	local body = RootToBodyM * _FFILocalFuncs[78](MotionBody) * Body_GetScale()
	local teamID = GetTeam()
	local teamVariantID = _EngineFuncs[359](PLAYER_MANAGER, "GetPlayerTeamVariant", this.MasterPeerID)
	DEAD_BODY_TEMPLATE.BodyMat = body
	DEAD_BODY_TEMPLATE.LastSpeed = velocity
	DEAD_BODY_TEMPLATE.LastImpulse = Body_ConsumeAllImpulses()
	DEAD_BODY_TEMPLATE.TeamID = teamID
	DEAD_BODY_TEMPLATE.TeamVariantID = teamVariantID
	DEAD_BODY_TEMPLATE.CharacterTeamMediaMeshID = this.CharacterTeamMediaMeshID
	DEAD_BODY_TEMPLATE.PeerID = this.MasterPeerID
	DEAD_BODY_TEMPLATE.PlayerID = this.PlayerID
	DEAD_BODY_TEMPLATE.PlayerName = playerName
	DEAD_BODY_TEMPLATE.IsMaster = IsMaster
	DEAD_BODY_TEMPLATE.IsByCrushing = IsByCrushing
	DEAD_BODY_TEMPLATE.KillerPeerID = KillerPeerID

	return _EngineFuncs[359](MAN_DEADBODY, "MakeDeadBody", DEAD_BODY_TEMPLATE)
end

local function ManuallyAdjustBodyConstraints()
	local n0_sw_min, n0_sw_max, n0_t_min, n0_t_max = _EngineFuncs[422](Scene, BODY_BONES.Neck)
	local n1_sw_min, n1_sw_max, n1_t_min, n1_t_max = _EngineFuncs[422](Scene, BODY_BONES.Neck1)
	local n0_center = (n0_sw_max + n0_sw_min) * 0.5
	local n0_extent = (n0_sw_max - n0_sw_min) * 0.45
	local n1_center = (n1_sw_max + n1_sw_min) * 0.5
	local n1_extent = (n1_sw_max - n1_sw_min) * 0.45
	local n0_new_sw_min = Vector4_AsPosition(n0_center - n0_extent)
	local n0_new_sw_max = Vector4_AsPosition(n0_center + n0_extent)
	local n1_new_sw_min = Vector4_AsPosition(n1_center - n1_extent)
	local n1_new_sw_max = Vector4_AsPosition(n1_center + n1_extent)

	_EngineFuncs[420](Scene, BODY_BONES.Neck, n0_new_sw_min, n0_new_sw_max, n0_t_min, n0_t_max)
	_EngineFuncs[420](Scene, BODY_BONES.Neck1, n1_new_sw_min, n1_new_sw_max, n1_t_min, n1_t_max)

	local hr_sw_min, hr_sw_max, hr_t_min, hr_t_max = _EngineFuncs[422](Scene, BODY_BONES.R.Hand)
	local hl_sw_min, hl_sw_max, hl_t_min, hl_t_max = _EngineFuncs[422](Scene, BODY_BONES.L.Hand)
	hr_sw_min = hr_sw_min * 1.1
	hr_sw_max = hr_sw_max * 1.1
	hl_sw_min = hl_sw_min * 1.1
	hl_sw_max = hl_sw_max * 1.1
	hr_sw_max.x = hr_sw_max.x + 0.55
	hl_sw_min.x = hl_sw_min.x - 0.55

	_EngineFuncs[420](Scene, BODY_BONES.R.Hand, hr_sw_min, hr_sw_max, hr_t_min, hr_t_max)
	_EngineFuncs[420](Scene, BODY_BONES.L.Hand, hl_sw_min, hl_sw_max, hl_t_min, hl_t_max)

	local fr_sw_min, fr_sw_max, fr_t_min, fr_t_max = _EngineFuncs[422](Scene, BODY_BONES.R.Foot)
	local fl_sw_min, fl_sw_max, fl_t_min, fl_t_max = _EngineFuncs[422](Scene, BODY_BONES.L.Foot)
	fr_t_min = fr_t_min * 0.1
	fr_t_max = fr_t_max * 0.1
	fl_t_min = fl_t_min * 0.1
	fl_t_max = fl_t_max * 0.1

	_EngineFuncs[420](Scene, BODY_BONES.R.Foot, fr_sw_min, fr_sw_max, fr_t_min, fr_t_max)
	_EngineFuncs[420](Scene, BODY_BONES.L.Foot, fl_sw_min, fl_sw_max, fl_t_min, fl_t_max)

	local sr_sw_min, sr_sw_max, sr_t_min, sr_t_max = _EngineFuncs[422](Scene, BODY_BONES.R.Shoulder)
	local sl_sw_min, sl_sw_max, sl_t_min, sl_t_max = _EngineFuncs[422](Scene, BODY_BONES.L.Shoulder)
	sr_t_max = sr_t_max * 1.8
	sl_t_min = sl_t_min * 1.8

	_EngineFuncs[420](Scene, BODY_BONES.R.Shoulder, sr_sw_min, sr_sw_max, sr_t_min, sr_t_max)
	_EngineFuncs[420](Scene, BODY_BONES.L.Shoulder, sl_sw_min, sl_sw_max, sl_t_min, sl_t_max)

	local s2_sw_min, s2_sw_max, s2_t_min, s2_t_max = _EngineFuncs[422](Scene, BODY_BONES.Spine2)
	local s1_sw_min, s1_sw_max, s1_t_min, s1_t_max = _EngineFuncs[422](Scene, BODY_BONES.Spine1)
	local s0_sw_min, s0_sw_max, s0_t_min, s0_t_max = _EngineFuncs[422](Scene, BODY_BONES.Spine)
	s2_sw_min = s2_sw_min * 2
	s1_sw_min = s1_sw_min * 2
	s0_sw_min = s0_sw_min * 2
	s2_sw_max = s2_sw_max * 2
	s1_sw_max = s1_sw_max * 2
	s0_sw_max = s0_sw_max * 2

	_EngineFuncs[422](Scene, BODY_BONES.Spine2, s2_sw_min, s2_sw_max, s2_t_min, s2_t_max)
	_EngineFuncs[422](Scene, BODY_BONES.Spine1, s1_sw_min, s1_sw_max, s1_t_min, s1_t_max)
	_EngineFuncs[422](Scene, BODY_BONES.Spine, s0_sw_min, s0_sw_max, s0_t_min, s0_t_max)
end

local function AddIKCollisionBodies()
	local coll_body = nil
	coll_body = _CScript.S02731646129769228660389602349857039842514(Scene, BODY_BONES.Spine2, Vector4(0, 0, 0, 1), 20)

	_CScript.S030104491128558106570204023498570398425(Scene, coll_body, BODY_BONES.R.ForeArm)
	_CScript.S030104491128558106570204023498570398425(Scene, coll_body, BODY_BONES.L.ForeArm)
end

local xa = Vector4(1, 0, 0, 0)
local ya = Vector4(0, 1, 0, 0)
local za = Vector4(0, 0, 1, 0)

local function deg(degrees)
	return degrees / 180 * math.pi
end

local function rad(radians)
	return radians / math.pi * 180
end

local hinge_limits = {
	[BODY_BONES.R.ForeArm] = {
		x_axis = -xa,
		y_axis = ya,
		t_min = deg(46),
		t_max = deg(76),
		h_min = deg(0),
		h_max = deg(160)
	},
	[BODY_BONES.L.ForeArm] = {
		x_axis = xa,
		y_axis = ya,
		t_min = deg(46),
		t_max = deg(76),
		h_min = deg(160),
		h_max = deg(0)
	},
	[BODY_BONES.R.Leg] = {
		x_axis = -ya,
		y_axis = xa,
		t_min = deg(40),
		t_max = deg(40),
		h_min = deg(0),
		h_max = deg(160)
	},
	[BODY_BONES.L.Leg] = {
		x_axis = -ya,
		y_axis = xa,
		t_min = deg(40),
		t_max = deg(40),
		h_min = deg(0),
		h_max = deg(160)
	}
}

local function IKBODY_SetupIKConstraints()
	for bone, set in pairs(hinge_limits) do
		_CScript.S0300045644298926437256620234985703984251(Scene, bone, set.x_axis, set.y_axis, -set.t_min, set.t_max, -set.h_min, set.h_max)
	end
end

function IKBODY_Create()
	is_ik_created = is_ik_created or false

	if is_ik_created then
		return true
	end

	if not _CScript.S0427097092706268675145110234985703984251(Scene) then
		return false
	end

	InitAnimTable(Scene)

	if not _CScript.S02761299815821156471270502349(Scene) then
		return
	end

	_FFILocalFuncs[236](Scene, anim_table[1].index, anim_table[2].index, anim_table[3].index)

	if not anim_table[10].index then
		_EngineFuncs[351]("Missing animation: ANIM_STAND_IDLE on the character")
	end

	if anim_table[11].index then
		_CScript.S0292013282158521585473200234985703984251463(Scene, anim_table[11].index)
	else
		_EngineFuncs[351]("Missing animation: ANIM_STAND_WALK on the character")
	end

	local anim_count = _CScript.S080208042062110588248149023498570398425(Scene)

	for anim_index = 0, anim_count - 1 do
		local anim_name = _FFILocalFuncs[224](Scene, anim_index)

		_EngineFuncs[349]("Anim [", anim_index, "] =", anim_name)
	end

	find_finger_object_indices()

	is_ik_created = true
end

function IKBODY_init()
	IKBODY_Create()
	_EngineFuncs[439](Scene, Body_GetScale())
	_EngineFuncs[441](Scene)

	local previous_ik = _EngineFuncs[359](MAN_VAR, "GetPlayerPreviousIKState", this.PlayerID)

	if previous_ik then
		_FFILocalFuncs[235](Scene, previous_ik)
		_EngineFuncs[359](MAN_VAR, "GetPlayerPreviousIKState", this.PlayerID, nil)
	end

	_CScript.S08201224213613714502706002349857039842514632527848(Scene)
	Body_CreateMotionBody()
	ManuallyAdjustBodyConstraints()
	AddIKCollisionBodies()
	IKBODY_SetupIKConstraints()
	initHandScale()
end

function IKBODY_end()
	Body_DestroyMotionBodies()

	if Scene then
		_CScript.S028004755039308487010352023498(Scene)
	end

	IKBODY_Debug_endMenu()
end

local body_reset_counter = 0

function IKBODY_reset_under_head()
	body_reset_counter = 4
end

function IKBODY_update(BodyM, HeadM, HandRM, HandLM, CurrentSpeed, dt_ms, gravity)
	_EngineFuncs[428](Scene)

	if IK_TELEPORT then
		IKBODY_teleport(BodyM)

		return
	end

	if IK_SCALE_VALUE ~= Body_GetIKScale() then
		Body_SetIKScale(IK_SCALE_VALUE)
		_EngineFuncs[439](Scene, Body_GetScale())
	end

	if not BodyM or not HeadM then
		_EngineFuncs[349]("Missing body matrix or head matrix. VERY BAD!")

		return
	end

	local Mats = {}

	if not IK_TEST_WIT_ROM_ANIM then
		local needs_body_reset = false

		if body_reset_counter > 0 then
			body_reset_counter = body_reset_counter - 1
			needs_body_reset = body_reset_counter == 0
		end

		local ps4_needs_recentre = is_master() and _CScript.S098214432774502958704106023498570398425146325()
		local recentre = needs_body_reset or ps4_needs_recentre
		Mats = UpdateMatrices(BodyM, HeadM, HandRM, HandLM)

		ComputeOtherMatrices(Mats, CurrentSpeed, dt_ms, recentre, gravity)

		if ps4_needs_recentre then
			_EngineFuncs[356](MAN_BULLSHIT, "OnSonyBullshit")

			local current_hips = _EngineFuncs[438](Scene, BODY_BONES.Hips)
			local offset = (Mats.DesiredHipsPos - current_hips) * Mats.BodyInverse
			local new_body_mat = BodyM:Clone()
			new_body_mat.T = HeadM.T + offset * BodyM

			teleportPlayer(new_body_mat)
		end

		need_body_reset = false
	else
		Mats = IK_TestIKWithROMAnim(BodyM)
	end

	Body_TickImpulsesTimer(dt_ms)

	if IK_MAKE_BODY == true then
		SpawnCopyRagdoll(_FFILocalFuncs[65](MotionBody))

		IK_MAKE_BODY = false
	end

	if not IK_PLAY_ALL_ANIMS then
		if IK_REST_POSE then
			IK_SetRestPoseAsCurrent(Scene, Mats.Body)
		elseif IK_T_POSE then
			IK_SetTPoseAsCurrent(Scene, Mats.Body)
		else
			SetHeadConstraints(Mats)
			SetBothHandsConstraints(Mats)
			SetBothFeetConstraints(Mats)
			SetBodyContraints(Mats)
			Solve(Mats)

			if not this.IsBot then
				update_hand_skeletons(Mats)
			end
		end

		if IK_DRAW_INFO then
			DrawLimits(BODY_BONES, Mats.Body)
			DrawConstraints(Mats.Body)
			DrawBVS(BODY_BONES, Mats.Body)
		end
	else
		IK_PlayAllAnims(Mats.Body, anim_table[3].index)
	end

	if IK_DebugDisplay_Clear then
		for i = 0, IK_DebugDisplay_GetNumVecs(Scene) - 1 do
			local pos, dir, col = IK_DebugDisplay_GetVec(Scene, i)

			RenderDebugVector(pos * Mats.Body, dir * Mats.Body, col, nil, {
				NoZ = true
			})
		end

		for i = 0, IK_DebugDisplay_GetNumSphs(Scene) - 1 do
			local pos, rad, col = IK_DebugDisplay_GetSph(Scene, i)

			RenderDebugSphere(pos * Mats.Body, rad, col, nil, {
				NoZ = true
			})
		end

		for i = 0, IK_DebugDisplay_GetNumMats(Scene) - 1 do
			local mat = IK_DebugDisplay_GetMat(Scene, i)

			RenderDebugMatrix(mat * Mats.Body, nil, {
				NoZ = true
			})
		end

		for i = 0, IK_DebugDisplay_GetNumCons(Scene) - 1 do
			local mat, col = IK_DebugDisplay_GetCon(Scene, i)

			RenderDebugCone(mat * Mats.Body, col, nil, {
				NoZ = true
			})
		end

		IK_DebugDisplay_Clear(Scene)
	end

	if SCENE_IntermediateBones_DebugRender_End then
		for i = 0, SCENE_IntermediateBones_DebugRender_GetNumVecs(Scene) - 1 do
			local pos, dir, col = SCENE_IntermediateBones_DebugRender_GetVec(Scene, i)

			RenderDebugVector(pos * Mats.Body, dir * Mats.Body, col, nil, {
				NoZ = true
			})
		end

		SCENE_IntermediateBones_DebugRender_End(Scene)
	end

	if IK_DRAW_COLLISIONS then
		BODY_DEBUG_DisplayCollisions()
	end

	_CScript.S081912166712989162913081023498570398425146325278481(Scene)

	if DRAW_INT_BONES ~= 0 then
		DrawIntermediateBones()
	end

	return Mats
end

function IKBODY_teleport(BodyM)
	local Root = RootToBodyMTeleport:Clone()
	Root.T = Vector4_AsPosition(Root.T * Body_GetScale())
	Root = Root * BodyM

	_EngineFuncs[440](Scene, Root)
	Body_UpdateMotionFromBones(Root)
end

function IK_PlayAllAnims(RootMat, force_anim)
	ANIMNUM = ANIMNUM or _CScript.S080208042062110588248149023498570398425(Scene)
	ANIMCURR = ANIMCURR or force_anim or 1
	ANIMMS = ANIMMS or 0
	ANIMSYM = ANIMSYM or 0
	local time_multiplier = 0.1

	_FFILocalFuncs[222](Scene, ANIMCURR, ANIMSYM, math.floor(ANIMMS), 0)

	local name = _FFILocalFuncs[224](Scene, ANIMCURR)

	_EngineFuncs[344]()
	_EngineFuncs[349]("Playing anim: ", name, " - with index: ", ANIMCURR)

	ANIMMS = ANIMMS + _CScript.S0920048163272665575829650234985703984() * time_multiplier

	if _CScript.S08000936179975461799825802349857039842514(Scene, ANIMCURR) < ANIMMS then
		if ANIMSYM == 0 then
			ANIMSYM = 1
		else
			ANIMSYM = 0
			ANIMCURR = force_anim or ANIMCURR + 1

			if ANIMNUM < ANIMCURR then
				ANIMCURR = 0
			end
		end

		ANIMMS = 0
	end

	_EngineFuncs[286](Scene, RootMat)
end

function IK_TestIKWithROMAnim(BodyM)
	local mats = {}
	local Root = RootToBodyM:Clone()
	Root.T = Vector4_AsPosition(Root.T * Body_GetScale())
	mats.Body = Root * BodyM
	mats.BodyInverse = _FFILocalFuncs[159](mats.Body)
	local bone_list = Body_GetBoneList()
	TEST_ROM_MS = TEST_ROM_MS or 0
	TEST_ROM_SYM = TEST_ROM_SYM or 0
	TEST_ROM_DUR = _CScript.S08000936179975461799825802349857039842514(Scene, anim_table[1].index)
	local lmat = {}

	for _, bone in ipairs(bone_list) do
		local obj = _EngineFuncs[419](Scene, bone)
		lmat[#lmat + 1] = {
			m = _FFILocalFuncs[97](Scene, obj),
			o = obj
		}
	end

	_FFILocalFuncs[222](Scene, anim_table[1].index, TEST_ROM_SYM, TEST_ROM_MS, 0)
	_EngineFuncs[286](Scene, mats.Body)

	TEST_ROM_MS = TEST_ROM_MS + _CScript.S0920048163272665575829650234985703984() * 0.5

	if TEST_ROM_DUR < TEST_ROM_MS then
		if TEST_ROM_SYM == 0 then
			TEST_ROM_SYM = 1
		else
			TEST_ROM_SYM = 0
		end

		TEST_ROM_MS = 0
	end

	local body_inverse = _FFILocalFuncs[159](mats.Body)
	mats.Head = _EngineFuncs[285](Scene, _EngineFuncs[419](Scene, BODY_BONES.Head)) * mats.BodyInverse
	mats.FootR = _EngineFuncs[285](Scene, _EngineFuncs[419](Scene, BODY_BONES.R.Foot)) * mats.BodyInverse
	mats.FootL = _EngineFuncs[285](Scene, _EngineFuncs[419](Scene, BODY_BONES.L.Foot)) * mats.BodyInverse
	mats.HandR = _EngineFuncs[285](Scene, _EngineFuncs[419](Scene, BODY_BONES.R.Hand)) * mats.BodyInverse
	mats.HandL = _EngineFuncs[285](Scene, _EngineFuncs[419](Scene, BODY_BONES.L.Hand)) * mats.BodyInverse
	mats.Hips = _EngineFuncs[285](Scene, _EngineFuncs[419](Scene, BODY_BONES.Hips)) * mats.BodyInverse

	for _, mm in ipairs(lmat) do
		_CScript.S0856056368962943671936970234985703984251(Scene, mm.o, mm.m)
	end

	_EngineFuncs[286](Scene, mats.Body)

	return mats
end

IK_NUM_ITERATIONS = 30
IK_SCALE_VALUE = 1.03

function IKBODY_Debug_initMenu()
	return
end

function IKBODY_Debug_endMenu()
	return
end

function AddImpulse(impulse, hitpoint, body)
	local bone = Body_GetBoneFromMotion(body)

	Body_SetLastImpulse(Body_BoostImpulse(impulse), hitpoint, bone)
end

function OnDamageIK(damage_info)
	_EngineFuncs[349]("DAMAGE INFO: ", damage_info)

	if is_master() then
		local bone = damage_info.BoneHit or Body_GetBoneFromMotion(damage_info.CurrentMotionID)

		if damage_info.Type == 1 then
			haptic_suit_on_explosion(damage_info.ExplosionCenter, damage_info.ExplosionRadius, damage_info.Normal)
		elseif damage_info.Type == 0 then
			haptic_suit_on_hit(damage_info.Impulse, damage_info.Position, damage_info.Normal, bone)
		end
	end
end

DEAD_BODY_TEMPLATE = {}

function PreloadBody()
	Scene = this.SceneMediaIndex

	IKBODY_Create()

	CAMERALUA = _CScript.S04260337395015127791801002349857("./LUA/OBJECTS/CAMERA.LUA")

	return MediasToPreload
end

function initBody(bodyMat)
	if _CScript.S06701413753424859944311602349857039() then
		spectator_mode = true
	end

	Body_Init()
	Body_InitHands()
	IKBODY_init()
	IKBODY_Debug_initMenu()

	DEAD_BODY_TEMPLATE.SceneId = Scene
	DEAD_BODY_TEMPLATE.BodyMat = Matrix()
	DEAD_BODY_TEMPLATE.LastSpeed = Vector4(0)
	DEAD_BODY_TEMPLATE.PeerID = this.MasterPeerID
	DEAD_BODY_TEMPLATE.PlayerID = this.PlayerID
	DEAD_BODY_TEMPLATE.CharacterTeamMediaMeshID = this.CharacterTeamMediaMeshID

	_EngineFuncs[359](MAN_DEADBODY, "InitBodiesFromTemplate", DEAD_BODY_TEMPLATE)

	if is_master() then
		haptic_suit_init()
	end
end

function endBody()
	IKBODY_end()

	if _CScript.S0427097092706268675145110234985703984251(MAN_DEADBODY) then
		_EngineFuncs[359](MAN_DEADBODY, "DeleteBodies", DEAD_BODY_TEMPLATE.PlayerID)
	end
end

function teleportBody(BodyM)
	IKBODY_teleport(BodyM)
end

local LOD_FRAME_COUNT = 0
local LOD_1_FRAME_MOD = 2
local LOD_1_DISTANCE = 9000000
local LOD_2_FRAME_MOD = 4
local LOD_2_DISTANCE = 64000000
local LOD_DT_MS_ACC = 0

function EXECUTE_FOR_LOD(pos)
	if is_master() or spectator_mode then
		return true
	end

	if LUA_IsFlagPresent(_CScript.S03770792633994897650922102349857039842514(), 16) then
		return true
	end

	local camProxy = _EngineFuncs[352](CAMERALUA, 0)
	DisplayMat = camProxy.HeadtoCameraMat * camProxy.CameraMat
	local LOD = 0
	local LOD_MOD = 0
	local sqr_dist = (DisplayMat.T - pos):SqrNorm()

	if LOD_2_DISTANCE < sqr_dist then
		LOD = 2
		LOD_MOD = LOD_2_FRAME_MOD
	elseif LOD_1_DISTANCE < sqr_dist then
		LOD = 1
		LOD_MOD = LOD_1_FRAME_MOD
	end

	if LOD == 0 then
		return true
	end

	local id = this.MasterPeerID % LOD_MOD
	local res = false

	if id == LOD_FRAME_COUNT then
		lod_dt_accum = LOD_DT_MS_ACC
		LOD_DT_MS_ACC = 0
		res = true
	else
		LOD_DT_MS_ACC = math.min(_CScript.S0920048163272665575829650234985703984(), 22)
	end

	LOD_FRAME_COUNT = LOD_FRAME_COUNT + 1

	if LOD_FRAME_COUNT == 4 then
		LOD_FRAME_COUNT = 0
	end

	return res
end

local spectator_head_matrix = Matrix()

function getSpectatorHead()
	return spectator_head_matrix
end

local last_frame = nil
local execute_for_lod = true
local has_gravity_this_frame = false
local never_executed = true

function getHipsMatrixLocalToBody()
	if not last_frame then
		return Matrix()
	end

	return last_frame.mats.Hips:Clone()
end

function getHipsMatrixGlobal()
	if not last_frame then
		return Matrix()
	end

	return last_frame.mats.Hips * last_frame.mats.Body
end

function updateBodyBeforeMotionWithLegLocalToHips(hidden, right_foot, left_foot, blend_amount)
	if last_frame then
		if EXECUTE_FOR_LOD(last_frame.mats.Body.T) and not hidden or never_executed then
			_CScript.S07370095462542705278295602349857("FeetUpdateBeforeMotion")

			local has_gravity_this_frame = has_gravity()

			if right_foot or left_foot then
				has_gravity_this_frame = false
			end

			if not gravity then
				if right_foot then
					right_foot.T = right_foot.T * Body_GetScale()
					right_foot.T.w = 1
				end

				if left_foot then
					left_foot.T = left_foot.T * Body_GetScale()
					left_foot.T.w = 1
				end

				feet_update_before_motion(last_frame.mats, last_frame.velocity, last_frame.dt_ms, right_foot, left_foot, blend_amount)
			else
				feet_update_for_gravity_before_motion(last_frame.mats, last_frame.velocity, last_frame.dt_ms)
			end

			_CScript.S0739085425373811416208320234985()

			last_frame = nil
			execute_for_lod = true
			never_executed = false
		else
			execute_for_lod = false
		end
	end
end

function updateBodyBeforeMotion(hidden)
	updateBodyBeforeMotionWithLegPositionLocalToHips(hidden)
end

function updateBody(BodyM, HeadM, HandRM, HandLM, CurrentSpeed)
	local mats = {}
	local dt_ms = math.min(_CScript.S0920048163272665575829650234985703984(), 22) + dt_accum

	if execute_for_lod then
		_CScript.S07370095462542705278295602349857("UpdateBody_IK")

		mats = IKBODY_update(BodyM, HeadM, HandRM, HandLM, CurrentSpeed, dt_ms, has_gravity_this_frame)

		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("UpdateBody_Other")
		updateLightTatoos()
		_CScript.S0739085425373811416208320234985()

		last_frame = {
			mats = mats,
			dt_ms = dt_ms,
			velocity = CurrentSpeed
		}
	else
		mats = UpdateMatrices(BodyM, HeadM, HandRM, HandLM)

		_EngineFuncs[440](Scene, mats.Body)
		Body_UpdateMotionFromBones(mats.Body)
	end

	handRtransf = HandRM * _FFILocalFuncs[159](mats.HandR * mats.Body)
	handLtransf = HandLM * _FFILocalFuncs[159](mats.HandL * mats.Body)
	spectator_head_matrix = Body_GetHeadMatrix()

	if is_master() then
		haptic_suit_update(Scene, mats.Body)
	end

	return handRtransf, handLtransf
end

function initHandScale()
	local mediaId = this.SceneMediaIndex
	local node = _EngineFuncs[272](mediaId, "BB_L_Hand")
	HandScales[1] = {
		node = node,
		lmatT = _FFILocalFuncs[97](mediaId, node).T:Clone()
	}
	local node = _EngineFuncs[272](mediaId, "BB_R_Hand")
	HandScales[2] = {
		node = node,
		lmatT = _FFILocalFuncs[97](mediaId, node).T:Clone()
	}
end

function SetHandScale(side, scale)
	HandScales[side].scale = scale
end

function updateHandScale(side)
	local hand = HandScales[side]

	if hand.scale then
		local mat = _FFILocalFuncs[97](this.SceneMediaIndex, hand.node):Clone() * hand.scale

		_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, hand.node, mat)
	end
end

function getMotionHand()
	return Body_GetLeftHandMotion(), Body_GetRightHandMotion()
end
