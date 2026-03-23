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
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")

WORLD_AI = _CScript.S04260337395015127791801002349857("./LUA/WORLD_AI.LUA")
local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_PLAYER_INFO.LUA")
local MAN_DATABASES = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_DATABASES.LUA")
MAN_DEADBODY = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DEADBODY.LUA")
BODY_BONES = {
	Head = 20,
	Spine = 3,
	Neck1 = 17,
	Neck = 14,
	Spine2 = 9,
	Spine1 = 6,
	Hips = 0,
	R = {
		Shoulder = 12,
		Hand = 21,
		Arm = 15,
		Foot = 7,
		ToeBase = 10,
		ForeArm = 18,
		Leg = 4,
		UpLeg = 1
	},
	L = {
		Shoulder = 13,
		Hand = 22,
		Arm = 16,
		Foot = 8,
		ToeBase = 11,
		ForeArm = 19,
		Leg = 5,
		UpLeg = 2
	}
}
local bone_parents, bone_list = nil

local function FillBoneList(btable)
	btable = btable or BODY_BONES
	bone_list = bone_list or {}

	for name, val in pairs(btable) do
		if type(val) == "number" then
			if val ~= -1 then
				bone_list[#bone_list + 1] = val
			end
		elseif type(val) == "table" then
			FillBoneList(val)
		end
	end
end

local function FillBoneParents()
	all_bones = Body_GetBoneList()
	bone_parents = bone_parents or {}

	for _, val in ipairs(all_bones) do
		bone_parents[val] = _EngineFuncs[417](this.SceneMediaIndex, val)
	end
end

function Body_GetBoneList()
	if not bone_list then
		FillBoneList()
	end

	return bone_list
end

function Body_GetBoneParents()
	if not bone_parents then
		FillBoneParents()
	end

	return bone_parents
end

function Body_GetBoneParent(bone)
	if not bone_parents then
		FillBoneParents()
	end

	return bone_parents[bone]
end

local function TryFindFamilyCollisions()
	if not family_collisions then
		character_team_media_param = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", this.CharacterTeamMediaMeshID)

		if character_team_media_param and character_team_media_param.TeamMediaFamilyID then
			character_family_param = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterFamilies", character_team_media_param.TeamMediaFamilyID)

			if character_family_param and character_family_param.Collisions then
				family_collisions = character_family_param.Collisions
			end
		end
	end

	return family_collisions
end

local function CreateBoneMotion(bone, halfExtent, center)
	halfExtent.w = 0
	local offset = Vector4(0, 0, 0, 0)
	local family_collisions = TryFindFamilyCollisions()
	local bone_collision = family_collisions and family_collisions[bone]

	if bone_collision then
		if bone_collision.HalfExtent then
			halfExtent = bone_collision.HalfExtent:Clone()
		end

		if bone_collision.Center then
			center = bone_collision.Center:Clone()
		end
	else
		_EngineFuncs[351]("Expected collision for this family of characters in CHARACTER_FAMILIES_COLLISIONS.LUA")
	end

	if this.BodyCollisions and this.BodyCollisions[bone] then
		local boneInfo = this.BodyCollisions[bone]

		if boneInfo.Type == 0 then
			return nil, nil
		elseif boneInfo.Type == 1 then
			halfExtent = boneInfo.HalfExtent or halfExtent

			return _EngineFuncs[202](Vector4(), halfExtent, false), center
		elseif boneInfo.Type == 2 then
			local newMotion = _FFILocalFuncs[67](Matrix(), false)
			local keys = {
				[halfExtent.x] = "x",
				[halfExtent.y] = "y",
				[halfExtent.z] = "z"
			}
			local axis = keys[math.max(halfExtent.x, halfExtent.y, halfExtent.z)]
			axis = boneInfo.Axis or axis
			local override_radius = bone_collision and bone_collision.Radius
			local localMat, radius = nil

			if axis == "x" then
				localMat = Matrix(Vector4(0, -1, 0, 0), Vector4(1, 0, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1))
				radius = math.min(halfExtent.y, halfExtent.z)
			elseif axis == "y" then
				localMat = Matrix(Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1))
				radius = math.min(halfExtent.x, halfExtent.z)
			elseif axis == "z" then
				localMat = Matrix(Vector4(1, 0, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, -1, 0, 0), Vector4(0, 0, 0, 1))
				radius = math.min(halfExtent.x, halfExtent.y)
			else
				_EngineFuncs[351]("Axis of bone " .. bone .. " is not valid(" .. tostring(axis) .. ") : it may be \"x\", \"y\" or \"z\"")
			end

			local halfLength = halfExtent[axis] - radius
			radius = boneInfo.Radius or radius
			radius = override_radius or radius
			halfLength = boneInfo.HalfLength or halfLength

			if halfLength == 0 then
				return _EngineFuncs[203](Vector4(), radius, false), center
			else
				_CScript.S046900992619512375084926023498570398425146(newMotion, halfLength, radius, localMat)
			end

			return newMotion, center
		elseif boneInfo.Type == 3 then
			local radius = boneInfo.Radius or halfExtent:Norm()

			return _EngineFuncs[203](Vector4(), radius, false), center
		elseif boneInfo.Type == 4 then
			local motionID = _EngineFuncs[203](Vector4(), 1, false)

			_CScript.S059506694240800257508524023498570398425(motionID, false)

			return motionID, center
		else
			_EngineFuncs[351]("Character Collision is not valid")
		end
	else
		return nil, nil
	end
end

local avatar_scale = 1
local ik_scale = 1.03
local body_scale = avatar_scale * ik_scale

function Body_SetIKScale(value)
	ik_scale = value
	body_scale = ik_scale * avatar_scale
end

function Body_GetIKScale()
	return ik_scale
end

function Body_GetAvatarScale()
	return avatar_scale
end

function Body_GetScale()
	return body_scale
end

local motion_bones_groups = {}

function Body_GroupBones(root_bone, other_bone)
	root_bone = motion_bones_groups[root_bone] or root_bone
	other_bone = motion_bones_groups[other_bone] or other_bone
	motion_bones_groups[other_bone] = root_bone
end

function Body_GetBoneGroupRoot(bone)
	return motion_bones_groups[bone]
end

local function bone_name_from_id(bone)
	if bone == 0 then
		return "IKindexHips"
	end

	if bone == 1 then
		return "IKindexRightUpLeg"
	end

	if bone == 2 then
		return "IKindexLeftUpLeg"
	end

	if bone == 3 then
		return "IKindexMSpine"
	end

	if bone == 4 then
		return "IKindexRightLeg"
	end

	if bone == 5 then
		return "IKindexLeftLeg"
	end

	if bone == 6 then
		return "IKindexMSpine1"
	end

	if bone == 7 then
		return "IKindexRightFoot"
	end

	if bone == 8 then
		return "IKindexLeftFoot"
	end

	if bone == 9 then
		return "IKindexMSpine2"
	end

	if bone == 10 then
		return "IKindexRightToeBase"
	end

	if bone == 11 then
		return "IKindexLeftToeBase"
	end

	if bone == 12 then
		return "IKindexRightShoulder"
	end

	if bone == 13 then
		return "IKindexLeftShoulder"
	end

	if bone == 14 then
		return "IKindexMNeckbis"
	end

	if bone == 15 then
		return "IKindexRightArm"
	end

	if bone == 16 then
		return "IKindexLeftArm"
	end

	if bone == 17 then
		return "IKindexMNeck"
	end

	if bone == 18 then
		return "IKindexRightForeArm"
	end

	if bone == 19 then
		return "IKindexLeftForeArm"
	end

	if bone == 20 then
		return "IKindexHead"
	end

	if bone == 21 then
		return "IKindexRightHand"
	end

	if bone == 22 then
		return "IKindexLeftHand"
	end
end

local bone_to_motion = {}
local motion_to_bone = {}
local motion_to_bone_center = {}
local motion_box_local_pos = {}
local all_motion = {}

function Body_CreateMotionBody()
	local grouped_bones = {}
	local scene = this.SceneMediaIndex
	local all_bones = Body_GetBoneList()

	for _, bone in ipairs(all_bones) do
		if Body_GetBoneGroupRoot(bone) == nil then
			local half_ext, center = _EngineFuncs[418](scene, bone)
			local motion_body = nil
			half_ext.x = math.max(3, half_ext.x)
			half_ext.y = math.max(3, half_ext.y)
			half_ext.z = math.max(3, half_ext.z)

			if this.LUA == "AI_DEADBODY" then
				motion_body = _EngineFuncs[202](Vector4(), half_ext, false)
			else
				motion_body, offset = CreateBoneMotion(bone, half_ext)

				if offset then
					center = center + offset
				end
			end

			center.w = 1

			if motion_body then
				bone_to_motion[bone] = motion_body
				all_motion[#all_motion + 1] = motion_body
				motion_to_bone[motion_body] = bone
				motion_to_bone_center[motion_body] = Vector4(center.x, center.y, center.z, 0)
				local bone_name = _EngineFuncs[271](scene, _EngineFuncs[419](scene, bone))
				bone_name = "Body_" .. bone .. "Scene_" .. tostring(scene) .. "Bone_" .. bone_name .. motion_body

				_EngineFuncs[349]("Create ", bone_name, "(", bone, "|", motion_body, ") for ", this.LUA, " ", _CScript.S03770792633994897650922102349857039842514())

				if this.NetProxyInit and (this.NetProxyInit.PlayerName == "Toto" or this.NetProxyInit.PlayerName == "Morgan") then
					bone_name = this.NetProxyInit.PlayerName .. bone_name
				end

				_CScript.S0606162006387041409085600234985703(motion_body, bone_name)
				_EngineFuncs[195](motion_body, math.max(5, half_ext.x, half_ext.y, half_ext.z))
				_CScript.S0600028349704561422736850234985703984251463(motion_body, 0)
				_CScript.S05810580630501412041485802349857039842514632(motion_body, 0.95)
				_CScript.S05901583589869485025239402349857039842(motion_body, 0)
				_CScript.S06100168556463127162657602349857039842514(motion_body, 0)

				motion_box_local_pos[bone] = Vector4(0, 0, 0, 1)

				_CScript.S0302130033058793697413990234985703984251463(scene, bone, motion_body, center)
			end
		else
			grouped_bones[#grouped_bones + 1] = bone
		end
	end

	if this.LUA == "AI_DEADBODY" then
		for _, bone in ipairs(grouped_bones) do
			local half_ext, _ = _EngineFuncs[418](scene, bone)
			half_ext.x = math.max(0.1, half_ext.x)
			half_ext.y = math.max(0.1, half_ext.y)
			half_ext.z = math.max(0.1, half_ext.z)
			local root_bone = Body_GetBoneGroupRoot(bone)
			local root_body = bone_to_motion[root_bone]
			local parent_mat = _FFILocalFuncs[159](_EngineFuncs[436](scene, root_bone))
			local pos = _EngineFuncs[438](scene, bone)
			pos = pos * parent_mat
			pos.w = 1
			motion_box_local_pos[bone] = pos

			_CScript.S046207696038976853057463023498570(root_body, half_ext, pos)
			_EngineFuncs[195](root_body, _CScript.S0539084186795617733575830234985703(root_body) + math.max(0.5, half_ext.x, half_ext.y, half_ext.z))

			bone_to_motion[bone] = root_body
		end
	end

	for _, bone in ipairs(all_bones) do
		if Body_GetBoneGroupRoot(bone) == nil and bone_to_motion[bone] then
			local motion_body = bone_to_motion[bone]

			_FFILocalFuncs[75](motion_body, 4)
		end
	end
end

function Body_DestroyMotionBodies()
	for motion_body, _ in pairs(motion_to_bone) do
		_CScript.S0519022455702650213672750234985703984(motion_body)
	end

	motion_to_bone = {}
	bone_to_motion = {}
	motion_box_local_pos = {}
	all_motion = {}
end

function Body_UpdateMotionFromBones(root_mat)
	_CScript.S07370095462542705278295602349857("Body_UpdateMotionFromBones")
	_CScript.S030508509578919762470030023498570398425146(this.SceneMediaIndex, root_mat)
	_CScript.S0739085425373811416208320234985()
end

function Body_UpdateBonesFromMotion()
	local scene = this.SceneMediaIndex
	local all_bones = Body_GetBoneList()

	for _, bone in ipairs(all_bones) do
		local motion = bone_to_motion[bone]
		local mat = _FFILocalFuncs[78](motion)

		if Body_GetBoneGroupRoot(bone) ~= nil then
			local offset = motion_box_local_pos[bone]
			offset.w = 0
			mat.T = mat.T + offset * mat
			mat.T.w = 1
		end

		local obj_index = _EngineFuncs[419](scene, bone)

		_CScript.S08550122798525662615856702349857039842514(scene, obj_index, mat)
		_CScript.S07840624901410160186188502349857039842514632527(scene, obj_index)
	end

	_EngineFuncs[286](scene)
end

function Body_GetMotionFromBone(bone)
	return bone_to_motion[bone]
end

function Body_GetSceneBoneFromMotion(motion)
	return _EngineFuncs[419](this.SceneMediaIndex, Body_GetBoneFromMotion(motion))
end

function Body_GetBoneFromMotion(motion)
	return motion_to_bone[motion]
end

function Body_GetHeadMotion()
	return bone_to_motion[BODY_BONES.Head]
end

function Body_GetRightHandMotion()
	return bone_to_motion[BODY_BONES.R.Hand]
end

function Body_GetLeftHandMotion()
	return bone_to_motion[BODY_BONES.L.Hand]
end

function Body_GetBoneToMotionList()
	return bone_to_motion
end

function Body_GetAllMotion()
	return all_motion
end

function Body_EnableAllMotion(enabled)
	for _, motion in ipairs(all_motion) do
		_CScript.S059506694240800257508524023498570398425(motion, enabled)
	end
end

local function DebugDisplayMotionScene(index)
	local shapeList = _EngineFuncs[176](index)

	if shapeList ~= nil then
		for shapeIndex, shape in ipairs(shapeList) do
			if shape.SubObject == 65536 then
				RenderDebugSphere(shape.Matrix.T, shape.Scale.x, Vector4(1, 1, 1, 0), nil, {
					NoZ = true
				})
			elseif shape.SubObject == 65537 then
				RenderDebugBox(_FFILocalFuncs[120](shape.Matrix, shape.Scale), Vector4(1, 1, 1, 0), nil, {
					NoZ = true
				})
			elseif shape.SubObject == 65538 then
				RenderDebugCapsule(shape.Matrix.T, shape.Matrix.J * shape.Scale.y, shape.Scale.x, Vector4(1, 1, 1, 0), nil, {
					NoZ = true
				})
			end
		end
	end
end

function BODY_DEBUG_DisplayCollisions()
	return
end

local anim_index_by_name = {}

local function initGetAnimIndexByName()
	for i = 0, _CScript.S080208042062110588248149023498570398425(this.SceneMediaIndex) - 1 do
		local name = _FFILocalFuncs[224](this.SceneMediaIndex, i)
		local index = anim_index_by_name[name]

		if index then
			if type(index) == "table" then
				table.insert(index, i)
			else
				index = {
					index,
					i
				}
			end

			anim_index_by_name[name] = index
		else
			anim_index_by_name[name] = i
		end
	end
end

local function getAnimIndexByName(name)
	return anim_index_by_name[name]
end

local function getObjectsFromName(...)
	local ret = {}

	for _, name in pairs({
		...
	}) do
		ret[#ret + 1] = _EngineFuncs[273](this.SceneMediaIndex, name)
	end

	return table.unpack(ret)
end

local SymmetryMode = {
	[1.0] = 1,
	[2.0] = 0
}
local AnimHandsIndex = nil
local AnimHandsIndexExternal = {}

local function initHandAnim()
	AnimHandsIndex = getAnimIndexByName("Hand_poses")
end

function AddHandAnim(name)
	AnimHandsIndex = getAnimIndexByName("Hand_poses")
end

local HandKeyframeName = {
	"neutral",
	"renaissance",
	"flat",
	"fist",
	"point",
	"victory",
	"fuck",
	"thumbup",
	"come",
	"pinch",
	"preGrab",
	"cylinderOpen",
	"cylinderClose",
	"sphereOpen",
	"smallClose",
	"smallOpen",
	"buttonClose",
	"buttonOpen",
	"GUN",
	"VICTORY",
	"OKAY",
	"HEART",
	"YEAH",
	"ROCK",
	"VULCAN",
	"LOVE",
	"CROSS",
	"TALK",
	"SMALL",
	"FIST",
	"SPREAD",
	"CLAP",
	"FUCK",
	"COME"
}
local HandKeyframe = {}

for i, name in ipairs(HandKeyframeName) do
	HandKeyframe[name] = (i - 1) * 1000
end

function getHandAnimIndexAndKey(name)
	local key = HandKeyframe[name]

	if key then
		return AnimHandsIndex, key
	else
		return getAnimIndexByName(name), 0
	end
end

local function computeBlendAndPlayAnim(side, name, currentBlend, wantedBlend, smooth, trigpos)
	local blend = currentBlend * smooth + wantedBlend * (1 - smooth)

	if blend > 0.01 or wantedBlend ~= 0 then
		local animId, key = getHandAnimIndexAndKey(name)
		local mediaId = this.SceneMediaIndex

		_FFILocalFuncs[222](mediaId, animId, SymmetryMode[side], key, 1 - blend)

		if trigpos then
			if trigpos > 0.01 then
				_FFILocalFuncs[222](mediaId, animId, SymmetryMode[side], 334, 1 - blend * trigpos)
			elseif trigpos < 0.01 then
				_FFILocalFuncs[222](mediaId, animId, SymmetryMode[side], 668, 1 + blend * trigpos)
			end
		end

		return blend
	end
end

local HandBlend = {
	{},
	{}
}
local HandBlendByGesture = {}

local function playHandAnim(side, name, wantedBlend, smooth)
	local oldblend = HandBlend[side][HandAnimRank] or 0
	local blend = computeBlendAndPlayAnim(side, name, oldblend, wantedBlend, smooth)
	HandBlend[side][HandAnimRank] = blend or 0
	HandAnimRank = HandAnimRank + 1
	HandBlendByGesture[name .. side - 1] = blend or 0

	if wantedBlend > 0.7 and oldblend < wantedBlend then
		CurrentGestureEvent[side] = name
	end
end

CurrentGestureEvent = {}
LastGestureEvent = {}

function updateGestureEvent(side)
	gesture = CurrentGestureEvent[side]

	if gesture ~= LastGestureEvent[side] then
		-- Nothing
	end

	LastGestureEvent[side] = gesture
end

ForcedGestureBlend = {
	{},
	{}
}

local function playForcedGestures(side, forcedGesture, smooth)
	local gestureSet = ForcedGestureBlend[side]
	local forcedGestureName = forcedGesture and forcedGesture.name or nil

	if forcedGestureName then
		gestureSet[forcedGestureName] = gestureSet[forcedGestureName] or 0
	end

	for name, blend in pairs(gestureSet) do
		local wantedBlend = forcedGestureName == name and forcedGesture.intensity or 0
		local trigpos = forcedGestureName == name and forcedGesture.trigpos or 0
		local blend = computeBlendAndPlayAnim(side, name, blend or 0, wantedBlend, smooth, trigpos)
		gestureSet[name] = blend
	end
end

local AHand = {}

function Body_AnimHand(hmatL, side, bodyMat, pregrabObject, grabObject, grab, forceGesture, thumbup, point, headL)
	local dt = _CScript.S0920048163272665575829650234985703984() * 0.001
	local dtfactor = dt * 60
	local smooth = 0.8^dtfactor
	local supersmooth = 0.9^dtfactor
	local sign = side == 2 and 1 or -1
	pregrabObject = pregrabObject and 1 or 0

	if grabObject then
		grab = true
	end

	if thumbup and not grabObject then
		thumbup = 1
	else
		thumbup = 0
	end

	if point and not grabObject then
		point = 1
	else
		point = 0
	end

	if grabObject then
		grabObject = 1
	else
		grabObject = 0
	end

	if grab then
		grab = 1
	else
		grab = 0
	end

	HandAnimRank = 1
	local headG = flattenSightMatHorizontally(headL * bodyMat)
	local handG = hmatL * bodyMat
	local palmfwd = math.max(0, headG.K * handG.K)^2
	local palmint = math.max(0, headG.K * handG.J)^2
	local palmup = math.max(0, -handG.K.z)^2
	local palmdown = math.max(0, handG.K.z)^2

	_FFILocalFuncs[222](this.SceneMediaIndex, AnimHandsIndex, SymmetryMode[side], HandKeyframe.neutral, 0)
	playHandAnim(side, "come", palmup, smooth)
	playHandAnim(side, "flat", palmfwd, smooth)
	playHandAnim(side, "renaissance", palmdown * 0.7, smooth)
	playHandAnim(side, "preGrab", (1 - grab) * 0.9 * pregrabObject, supersmooth)
	playHandAnim(side, "OKAY", (1 - grab) * palmint * (1 - pregrabObject), smooth)
	playHandAnim(side, "fist", grab, smooth)
	playHandAnim(side, "thumbup", thumbup * (1 - point), smooth)
	playHandAnim(side, "point", point, smooth)
	playHandAnim(side, "GUN", point * thumbup, smooth)

	local pinch = palmup * grab

	playHandAnim(side, "pinch", (1 - point) * pinch, smooth)
	playHandAnim(side, "victory", point * palmfwd, smooth)

	local digitup = math.max(0, handG.I.z * sign)^2
	local fistUp = (1 - palmfwd) * grab * digitup

	playHandAnim(side, "YEAH", thumbup * (1 - point) * fistUp, smooth)
	playHandAnim(side, "LOVE", thumbup * point * fistUp, smooth)
	playHandAnim(side, "TALK", (1 - thumbup) * (1 - point) * fistUp, smooth)
	playHandAnim(side, "ROCK", (1 - thumbup) * point * fistUp, smooth)
	playForcedGestures(side, forceGesture, smooth)

	AHand[side] = {
		thumbup = thumbup,
		point = point,
		grab = grab,
		matG = handG,
		palmint = palmint,
		pregrabObject = pregrabObject
	}
end

function Body_AnimTwoHands()
	local isForced = next(ForcedGestureBlend[2]) or next(ForcedGestureBlend[1])

	if not isForced then
		local dtfactor = _CScript.S0920048163272665575829650234985703984() * 60 / 1000
		local smooth = 0.8^dtfactor
		local handR = AHand[2]
		local handL = AHand[1]
		local nothumbup = (1 - handR.thumbup) * (1 - handL.thumbup)
		local nopoint = (1 - handR.point) * (1 - handL.point)
		local nograb = (1 - handR.grab) * (1 - handL.grab)
		local nopregrabObject = (1 - handR.pregrabObject) * (1 - handL.pregrabObject)
		local dist = (handR.matG.T - handL.matG.T):Norm()
		local isBig = INPUT_IsBigController()
		HEART_MINDIST = isBig and 45 or 17
		local ratio = math.min(math.max(0, 1 - (dist - HEART_MINDIST) / 10), 1)
		local facing = handR.palmint * handL.palmint
		local heart = facing * ratio * nothumbup * nograb * nopoint * nopregrabObject

		playHandAnim(2, "HEART", heart, smooth)
		playHandAnim(1, "HEART", heart, smooth)

		CLAP_MINDIST = isBig and 28 or 15
		local ratio = math.min(math.max(0, 1 - (dist - CLAP_MINDIST) / CLAP_MINDIST), 1)
		local facing = math.min(math.max(0, (-handR.matG.K * handL.matG.K - 0.6) / 0.4), 1)
		local clap = facing * ratio * nothumbup * nograb * nopoint * nopregrabObject

		playHandAnim(2, "CLAP", clap, smooth)
		playHandAnim(1, "CLAP", clap, smooth)

		return clap
	end
end

function initHandPointer(side, handnode, pointernode)
	local mediaId = this.SceneMediaIndex
	local handnode = _EngineFuncs[272](mediaId, handnode)
	local pointernode = _EngineFuncs[272](mediaId, pointernode)

	if not pointernode then
		return nil
	end

	_FFILocalFuncs[222](mediaId, AnimHandsIndex, SymmetryMode[side], HandKeyframe.point, 0)
	_EngineFuncs[286](mediaId)

	local hmat = _EngineFuncs[285](mediaId, handnode)

	return _EngineFuncs[285](mediaId, pointernode) * _FFILocalFuncs[159](hmat)
end

function initHandPointers()
	if IsMasterPlayer() then
		local lmat = initHandPointer(1, "BB_L_Hand", "PX_L_HandIndexEnd")
		lmat = lmat or initHandPointer(1, "BB_L_Hand", "PX_L_HandIndex3")
		local rmat = initHandPointer(2, "BB_R_Hand", "PX_R_HandIndexEnd")
		rmat = rmat or initHandPointer(2, "BB_R_Hand", "PX_R_HandIndex3")

		_EngineFuncs[353](this.World, 22, rmat)
		_EngineFuncs[353](this.World, 23, lmat)
	end
end

dofile("./LUA/LIPSYNC.LUA")

local LIPSYNC = false
local phonemes = {
	"A",
	"E",
	"I",
	"O",
	"U",
	"SH",
	"F",
	"Neutral"
}
local phonemeAnims, microLocal = nil

local function initLipSync()
	LIPSYNC = LIPSYNC and not this.Master

	if LIPSYNC then
		SoundProc = _CScript.S04260337395015127791801002349857("Microphone.FFT")
		phonemeAnims = {}

		for _, name in ipairs(phonemes) do
			local index = getAnimIndexByName(name)[1]
			phonemeAnims[name] = {
				Weight = 0,
				Index = index
			}
		end
	end
end

local lipsyncInitialized = false

local function updateLipsync(micro)
	if lipsyncInitialized then
		micro = micro or microLocal

		_EngineFuncs[13](micro, SoundProc)

		local data = processSpectrum(SoundProc)

		applyAnimations(this.SceneMediaIndex, phonemeAnims, data)

		return data.Params.paramIntensity
	else
		lipsyncInitialized = _CScript.S0427097092706268675145110234985703984251(SoundProc)
	end
end

local motion_collision_flags = {}
local motion_response_flags = {}
local motion_query_flags = {}

function Body_HideObjects(dohide, ...)
	for _, name in pairs({
		...
	}) do
		local i = _EngineFuncs[272](this.SceneMediaIndex, name)

		if i then
			_FFILocalFuncs[103](this.SceneMediaIndex, i, dohide)
		end
	end
end

local function HidePlayerSpecialElements()
	Body_HideObjects(true, "HELMET_ROOT_S", "HELMET_1_S", "HELMET_2_S", "HANDS_S", "HEAD_S", "JAW", "JAW_DOWN", "L_ENV_S", "R_ENV_S", "L_IRIS", "R_IRIS")
end

function Body_Hide()
	if _CScript.S0427097092706268675145110234985703984251(this.SceneMediaIndex) then
		_CScript.S081711314575663194671414023498570(this.SceneMediaIndex)
		Body_HideMotion()
		PLUG_SetIsHidden(true)

		return true
	else
		return false
	end
end

function Body_Show()
	_CScript.S08710642542019202394632002349857039(this.SceneMediaIndex)
	HidePlayerSpecialElements()
	Body_ShowMotion()
	PLUG_SetIsHidden(false)
end

function Body_HideMotion()
	for motion, bone in pairs(motion_to_bone) do
		motion_collision_flags[bone] = _EngineFuncs[243](motion)
		motion_response_flags[bone] = _EngineFuncs[235](motion)
		motion_query_flags[bone] = _EngineFuncs[227](motion)

		_EngineFuncs[241](motion, 0, 0)
		_EngineFuncs[233](motion, 0, 0)
		_EngineFuncs[225](motion, 0, 0)
	end
end

function Body_ShowMotion()
	for motion, bone in pairs(motion_to_bone) do
		_FFILocalFuncs[75](motion, 4)
	end
end

function Body_GetHeadMatrixForThisAI(hips)
	local bone = hips and BODY_BONES.Hips or BODY_BONES.Head
	local obj = _EngineFuncs[419](this.SceneMediaIndex, bone)

	if obj == -1 then
		_EngineFuncs[351]("Couldn't find the head object for this body")

		return Matrix()
	end

	local mat = _EngineFuncs[285](this.SceneMediaIndex, obj)
	mat = Matrix(-mat.I, mat.J, -mat.K, mat.T)

	return mat
end

function Body_GetHeadMatrix(forceHead)
	dead_body = dead_body or _EngineFuncs[359](MAN_DEADBODY, "GetDeadBodyForPlayerID", this.PlayerID)

	if not dead_body or _EngineFuncs[352](dead_body.lua, 0) == nil then
		return Body_GetHeadMatrixForThisAI()
	else
		local mat = Body_GetHeadMatrixForThisAI()
		mat.T = _EngineFuncs[359](dead_body.lua, "Body_GetHeadMatrixForThisAI", not forceHead).T

		return mat
	end
end

function Body_SetOverriddenSpectatorHeadMatrix(matrix)
	overridden_spectator_head_matrix = matrix
end

function Body_GetSpectatorHeadMatrix(forceHead)
	if overridden_spectator_head_matrix then
		return overridden_spectator_head_matrix
	end

	return Body_GetHeadMatrix(forceHead)
end

function initLightTatoos()
	_changeLightTatoo()
	_EngineFuncs[377](280, "OnChangeTeam")
end

function OnChangeTeam(playerID, previousTeam, teamID)
	if playerID == this.PlayerID then
		_changeLightTatoo()
	end
end

function _changeLightTatoo(playerID)
	playerID = playerID or this.PlayerID
	teamMedia = playerID and _EngineFuncs[359](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", playerID)

	if teamMedia then
		BodySelfIllum = teamMedia.BodySelfIllum
	end
end

function updateLightTatoos(overrideFbxMediaIndex)
	local tone = TONEMAP_GetSoftStat() * 100
	tone = tone * (this.Master and 1.1 or 1.7) * BodySelfIllum
	local pmap = Vector4(1, 1, 1, tone)

	_CScript.S0863045077501208287361270234985703984251(overrideFbxMediaIndex or this.SceneMediaIndex, 5, pmap)
	_CScript.S0863045077501208287361270234985703984251(overrideFbxMediaIndex or this.SceneMediaIndex, 3, Vector4(0, 0, 0, 0.02))
end

local all_impulses = {}
local next_impulse_index = nil

function Body_SetLastImpulse(impulse, hitpoint, bone)
	impulse_index = next_impulse_index or 1

	if impulse_index > 100 then
		next_impulse_index = 1
		impulse_index = 1
	end

	all_impulses[impulse_index] = {
		Timer = 200,
		Impulse = impulse,
		HitPoint = hitpoint,
		Bone = bone
	}
	next_impulse_index = impulse_index + 1
end

function Body_ConsumeAllImpulses()
	local list = {}

	for _, impulse in pairs(all_impulses) do
		list[#list + 1] = impulse
	end

	all_impulses = {}

	return list
end

function Body_TickImpulsesTimer(dt)
	for i, impulse in pairs(all_impulses) do
		impulse.Timer = impulse.Timer - dt

		if impulse.Timer <= 0 then
			all_impulses[i] = nil
		end
	end
end

function Body_BoostImpulse(impulse)
	impulse = impulse * 5
	impulse.w = 1

	return impulse:Clone()
end

function Body_Init()
	initGetAnimIndexByName()
	initLightTatoos()
	Body_InitHead()
	HidePlayerSpecialElements()

	if this.PlayerID and PID_IsRealLocalPlayer(this.PlayerID) then
		_FFILocalFuncs[102](this.SceneMediaIndex, -1, 8)
	end
end

function Body_InitHead()
	if this.PlayerID and PID_IsRealLocalPlayer(this.PlayerID) then
		local slaveHeadID = _EngineFuncs[272](this.SceneMediaIndex, "SLAVE_HEAD")

		if slaveHeadID then
			_FFILocalFuncs[102](this.SceneMediaIndex, slaveHeadID, 1, true)
			_FFILocalFuncs[101](this.SceneMediaIndex, slaveHeadID, 6, true)
		end

		local masterHeadID = _EngineFuncs[272](this.SceneMediaIndex, "MASTER_HEAD")

		if masterHeadID then
			_FFILocalFuncs[101](this.SceneMediaIndex, masterHeadID, 1, true)
			_FFILocalFuncs[102](this.SceneMediaIndex, masterHeadID, 6, true)
		end
	end
end

function Body_InitHands()
	initHandAnim()
	initHandPointers()
end
