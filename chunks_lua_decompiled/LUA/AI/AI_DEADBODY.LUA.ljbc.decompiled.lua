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
dofile("./LUA/AI/LIB_BODY.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_TEAM_MEDIA.LUA")
dofile(".\\LUA\\AI\\LIB_PLUG.LUA")

GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
MAN_DETECTION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DETECTION.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local IS_IN_USE = false
local IS_INIT = false
local LastSpeed = Vector4(0, 0, 0, 0)
local CHARACTER = {}
local CurrentCharacterTeamMedia = {
	TextureSetIndexes = {}
}

local function ComputeBoneLocalPos(bone, parent_bone)
	parent = Body_GetBoneGroupRoot(parent_bone) or parent_bone
	bone = Body_GetBoneGroupRoot(bone) or bone
	local bone_pos = _EngineFuncs[438](this.SceneMediaIndex, bone)
	bone_pos.w = 1
	local inverse = _FFILocalFuncs[159](_EngineFuncs[436](this.SceneMediaIndex, parent))

	return bone_pos * inverse
end

local function MakeRagdollName(parent_bone, child_bone)
	return tostring(parent_bone) .. "_" .. tostring(child_bone)
end

local ragdoll_settings = {}

local function AddRagdoll(parent_bone, child_bone, parent_axis, child_axis, parent_reference, child_reference, cone1, cone2, twist)
	local name = MakeRagdollName(parent_bone, child_bone)
	ragdoll_settings[name] = {
		is_ragdoll = true,
		axis_a = parent_axis,
		axis_b = child_axis,
		ref_a = parent_reference,
		ref_b = child_reference,
		cone_1 = cone1,
		cone_2 = cone2,
		twist = twist
	}
end

local function AddHinge(parent_bone, child_bone, parent_axis, child_axis, parent_reference, child_reference, minlimit, maxlimit)
	local name = MakeRagdollName(parent_bone, child_bone)
	ragdoll_settings[name] = {
		is_ragdoll = false,
		axis_a = parent_axis,
		axis_b = child_axis,
		ref_a = parent_reference,
		ref_b = child_reference,
		min_limit = minlimit,
		max_limit = maxlimit
	}
end

local function InitRagdollSettings()
	local motions = Body_GetAllMotion()

	if #motions ~= 0 then
		_EngineFuncs[351]("WARNING!: Ragdoll settings should be created before the motion bodies!")
	end

	local AXIS_PX = Vector4(1, 0, 0, 0)
	local AXIS_NX = Vector4(-1, 0, 0, 0)
	local AXIS_PY = Vector4(0, 1, 0, 0)
	local AXIS_NY = Vector4(0, -1, 0, 0)
	local AXIS_PZ = Vector4(0, 0, 1, 0)
	local AXIS_NZ = Vector4(0, 0, -1, 0)

	Body_GroupBones(BODY_BONES.Spine2, BODY_BONES.R.Shoulder)
	Body_GroupBones(BODY_BONES.Spine2, BODY_BONES.L.Shoulder)
	Body_GroupBones(BODY_BONES.Spine2, BODY_BONES.Neck)
	Body_GroupBones(BODY_BONES.Spine2, BODY_BONES.Neck1)
	Body_GroupBones(BODY_BONES.R.Foot, BODY_BONES.R.ToeBase)
	Body_GroupBones(BODY_BONES.L.Foot, BODY_BONES.L.ToeBase)
	Body_GroupBones(BODY_BONES.Neck1, BODY_BONES.Head)
	AddRagdoll(BODY_BONES.Hips, BODY_BONES.Spine, AXIS_PY, AXIS_PY, AXIS_PZ, AXIS_PZ, math.pi * 0.1, math.pi * 0.1, math.pi * 0.05)
	AddRagdoll(BODY_BONES.Spine, BODY_BONES.Spine1, AXIS_PY, AXIS_PY, AXIS_PZ, AXIS_PZ, math.pi * 0.1, math.pi * 0.1, math.pi * 0.05)
	AddRagdoll(BODY_BONES.Spine1, BODY_BONES.Spine2, AXIS_PY, AXIS_PY, AXIS_PZ, AXIS_PZ, math.pi * 0.1, math.pi * 0.1, math.pi * 0.05)
	AddRagdoll(BODY_BONES.Hips, BODY_BONES.R.UpLeg, AXIS_PX, AXIS_PX, AXIS_PY, AXIS_PY, math.pi * 0.1, math.pi * 0.1, math.pi * 0.15)
	AddRagdoll(BODY_BONES.Hips, BODY_BONES.L.UpLeg, AXIS_PX, AXIS_PX, AXIS_PY, AXIS_PY, math.pi * 0.1, math.pi * 0.1, math.pi * 0.15)
	AddHinge(BODY_BONES.R.UpLeg, BODY_BONES.R.Leg, AXIS_NX, AXIS_NX, AXIS_NY, AXIS_NY, 0, math.pi * 0.5)
	AddHinge(BODY_BONES.L.UpLeg, BODY_BONES.L.Leg, AXIS_NX, AXIS_NX, AXIS_NY, AXIS_NY, 0, math.pi * 0.5)
	AddRagdoll(BODY_BONES.R.Leg, BODY_BONES.R.Foot, AXIS_PY, AXIS_PY, AXIS_PZ, AXIS_PZ, math.pi * 0.05, math.pi * 0.1, math.pi * 0.15)
	AddRagdoll(BODY_BONES.L.Leg, BODY_BONES.L.Foot, AXIS_PY, AXIS_PY, AXIS_PZ, AXIS_PZ, math.pi * 0.05, math.pi * 0.1, math.pi * 0.15)
	AddRagdoll(BODY_BONES.R.Shoulder, BODY_BONES.R.Arm, AXIS_PX, AXIS_PX, AXIS_PY, AXIS_PY, math.pi * 0.4, math.pi * 0.4, math.pi * 0.04)
	AddRagdoll(BODY_BONES.L.Shoulder, BODY_BONES.L.Arm, AXIS_PX, AXIS_PX, AXIS_PY, AXIS_PY, math.pi * 0.4, math.pi * 0.4, math.pi * 0.04)
	AddHinge(BODY_BONES.R.Arm, BODY_BONES.R.ForeArm, AXIS_NY, AXIS_NY, AXIS_NX, AXIS_NX, 0, math.pi * 0.5)
	AddHinge(BODY_BONES.L.Arm, BODY_BONES.L.ForeArm, AXIS_PY, AXIS_PY, AXIS_PX, AXIS_PX, 0, math.pi * 0.5)
	AddRagdoll(BODY_BONES.R.ForeArm, BODY_BONES.R.Hand, AXIS_PX, AXIS_PX, AXIS_PY, AXIS_PY, math.pi * 0.2, math.pi * 0.3, math.pi * 0.5)
	AddRagdoll(BODY_BONES.L.ForeArm, BODY_BONES.L.Hand, AXIS_PX, AXIS_PX, AXIS_PY, AXIS_PY, math.pi * 0.2, math.pi * 0.3, math.pi * 0.5)
	AddRagdoll(BODY_BONES.Head, BODY_BONES.Neck1, AXIS_PY, AXIS_PY, AXIS_PZ, AXIS_PZ, math.pi * 0.4, math.pi * 0.4, math.pi * 1.1)
end

local all_constraints = {}

local function StartRagdoll()
	local bone_to_motion = Body_GetBoneToMotionList()

	for bone, motion in pairs(bone_to_motion) do
		_CScript.S05810580630501412041485802349857039842514632(motion, 0.7)
		_CScript.S0600028349704561422736850234985703984251463(motion, 0.1)

		local parent_bone = Body_GetBoneParent(bone)

		if parent_bone ~= -1 then
			local parent_motion = Body_GetMotionFromBone(parent_bone)

			_CScript.S058202966575216521117465023498570398425146325(motion, Vector4())
			_CScript.S06021366987231127570825502349857039842514632(motion, Vector4())

			local settings = ragdoll_settings[MakeRagdollName(parent_bone, bone)]

			if settings ~= nil then
				local point_on_parent = ComputeBoneLocalPos(bone, parent_bone)
				local point_on_bone = Vector4(0, 0, 0, 1)
				local constraintID = nil

				if settings.is_ragdoll then
					local has_motor = false
					constraintID = _CScript.S0507127219778751754712910234985703984251463252784819949573(parent_motion, motion, point_on_parent, point_on_bone, settings.axis_a, settings.axis_b, settings.ref_a, settings.ref_b, settings.cone_1, settings.cone_2, settings.twist, has_motor)
				else
					local has_motor = false
					constraintID = _CScript.S05031721895661972762640002349857039842514632527848199495(parent_motion, motion, point_on_parent, point_on_bone, settings.axis_a, settings.axis_b, settings.ref_a, settings.ref_b, settings.min_limit, settings.max_limit, has_motor)
				end

				all_constraints[#all_constraints + 1] = constraintID
			end
		end
	end
end

local function EndRagdoll()
	for _, cc in ipairs(all_constraints) do
		_CScript.S0482175188097168046947620234985703984251463(cc)
	end

	all_constraints = {}
end

local function debug_render_motion_matrix(bone)
	motion = Body_GetMotionFromBone(bone)

	if motion then
		RenderDebugMatrix(_FFILocalFuncs[78](motion), nil, {
			NoZ = true
		})
	end
end

local function UpdateRagdoll(current_speed)
	if current_speed:SqrNorm() > 0.01 then
		local motion = Body_GetMotionFromBone(BODY_BONES.Spine2)

		_CScript.S06021366987231127570825502349857039842514632(motion, current_speed)
	end

	local all_impulses = Body_ConsumeAllImpulses()

	for _, impulse in ipairs(all_impulses) do
		if impulse.Bone ~= nil then
			_CScript.S04781077799248861478060102349857039842514632527848199495731215465(Body_GetMotionFromBone(impulse.Bone), impulse.Impulse, impulse.HitPoint)
		end
	end

	Body_UpdateBonesFromMotion()
end

function AddImpulse(impulse, hitpoint, body)
	_EngineFuncs[349]("DEADBODY impulse", impulse)
	Body_SetLastImpulse(Body_BoostImpulse(impulse), hitpoint, Body_GetBoneFromMotion(body))
end

function GetHead()
	local pos = _EngineFuncs[285](this.SceneMediaIndex, SceneHead).T

	return pos
end

function GetCenterOfBody()
	local pos = _EngineFuncs[285](this.SceneMediaIndex, SceneCenter).T

	return pos
end

function GetCenterOfBodyObject()
	return SceneCenter, this.SceneMediaIndex
end

function UpdateCharacterTeamMedia(characterTeamMediaMeshID, teamID, teamVariantID, playerID)
	local teamMedia = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", characterTeamMediaMeshID)

	_changeLightTatoo(playerID)
	ReplaceMeshTextures(this.SceneMediaIndex, teamMedia.CharacterTextures, teamID)
end

function AddOutlineFX(OutlineColor, ColorZ)
	AddFBXToScene_Outlined(this.SceneMediaIndex, ColorZ, 1, OutlineColor)
end

function UpdateIntel(State, TeamID, PlayerName, PeerID, KillerPeerID)
	if State and PlayerName then
		local isOnMyTeam = _CScript.S06701413753424859944311602349857039() or _EngineFuncs[357](MAN_PLAYER_INFO, "AreOnSameTeam", PID_GetRealLocalPlayerID(), PeerID)
		local helmetRootObjectIndex = _EngineFuncs[272](this.SceneMediaIndex, "BB_M_Head")
		local positionOffset = Vector4(0, 0, 25, 0)

		_EngineFuncs[359](INTEL_MANAGER, "RegisterSlave3C", {
			PlayerName = PlayerName,
			TeamID = TeamID,
			IsOnMyTeam = isOnMyTeam,
			LuaIndexAI3C = _CScript.S03770792633994897650922102349857039842514(),
			SceneMediaIndex = this.SceneMediaIndex,
			ObjectIndex = helmetRootObjectIndex,
			PositionOffset = positionOffset,
			VOIPTexture = _EngineFuncs[357](MAN_VOIP, "GetSpeakerTexture", PeerID)
		})

		local iAmKiller = _CScript.S06701413753424859944311602349857039() or KillerPeerID and KillerPeerID == PID_GetRealLocalPlayerID() or false
		local isKilledOnMyTeam = _CScript.S06701413753424859944311602349857039() or _EngineFuncs[359](MAN_PLAYER_INFO, "AreOnSameTeam", PeerID, PID_GetRealLocalPlayerID())
		local useZ = not iAmKiller and not isKilledOnMyTeam
		local data = _EngineFuncs[359](MAN_DETECTION, "GetEnemyDetectionDataByPeerID", PeerID)

		if data and data.IsInFrustum and data.IsRaycasted then
			useZ = false
		end

		_EngineFuncs[359](INTEL_MANAGER, "SetSlave3CAliveState", _CScript.S03770792633994897650922102349857039842514(), false, nil, PeerID, useZ)
	else
		_EngineFuncs[359](INTEL_MANAGER, "UnregisterSlave3C", _CScript.S03770792633994897650922102349857039842514())
	end
end

function GetDeadBodyHeadScene()
	return this.SceneMediaIndex, _EngineFuncs[272](this.SceneMediaIndex, "BB_M_Head")
end

function SetDeadBodyCollisionFlags()
	local all_bodies = Body_GetAllMotion()

	for _, mbody in ipairs(all_bodies) do
		_FFILocalFuncs[75](mbody, 2048)
	end
end

function UnsetDeadBodyCollisionFlags()
	local all_bodies = Body_GetAllMotion()

	for _, mbody in ipairs(all_bodies) do
		_EngineFuncs[241](mbody, 4)
	end
end

function StartDeadBody(character)
	if not IS_INIT then
		return false
	end

	Body_EnableAllMotion(true)
	UpdateCharacterTeamMedia(character.CharacterTeamMediaMeshID, character.TeamID, character.TeamVariantID, character.PlayerID)
	UpdateIntel(true, character.TeamID, character.PlayerName, character.PeerID, character.KillerPeerID)
	Body_Show()
	Body_HideObjects(true, "MASTER_HEAD")
	_CScript.S027414603024174403113782023498570398425146325(this.SceneMediaIndex, character.SceneId)
	_EngineFuncs[440](this.SceneMediaIndex, character.BodyMat)
	Body_UpdateMotionFromBones(character.BodyMat)
	StartRagdoll()
	SetDeadBodyCollisionFlags()

	CHARACTER = character
	LastSpeed = character.LastSpeed

	if not character.IsMaster and character.LastImpulse then
		for _, imp in pairs(character.LastImpulse) do
			Body_SetLastImpulse(imp.Impulse, imp.HitPoint, imp.Bone)
		end
	end

	IS_IN_USE = true

	return true
end

function EndDeadBody()
	if IS_IN_USE then
		_EngineFuncs[353](-1, 0, nil)

		IS_IN_USE = false

		UnsetDeadBodyCollisionFlags()
		EndRagdoll()
		UpdateIntel(false)
		Body_Hide()
		Body_EnableAllMotion(false)
	end
end

function PreloadAI(object)
	INTEL_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
	MAN_VOIP = MEDIA_Preload(".\\LUA\\AI\\MAN_VOIP.LUA")

	return MediasToPreload
end

function Init(character)
	if IS_INIT then
		return
	end

	local scene = this.SceneMediaIndex
	this.PlayerID = character.PlayerID

	Body_Init()
	_CScript.S02751269424361629791682002349857039842514(scene, character.SceneId)
	_EngineFuncs[439](scene, Body_GetScale())
	_EngineFuncs[441](scene)
	_CScript.S08201224213613714502706002349857039842514632527848(scene)
	InitRagdollSettings()
	Body_CreateMotionBody()
	Body_EnableAllMotion(false)

	HeadBoneObject = _EngineFuncs[419](this.SceneMediaIndex, BODY_BONES.Head)
	SlaveHelmetObject = _EngineFuncs[272](this.SceneMediaIndex, "SLAVE_HEAD")

	_FFILocalFuncs[101](this.SceneMediaIndex, SlaveHelmetObject, 1, true)
	_EngineFuncs[377](100, "PostInit")

	IS_INIT = true
end

function PostInit()
	if Body_Hide() then
		_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "PostInit")
	end
end

function InitAI(Object)
	this = Object

	InitNetworkSimple()
	LUA_AddFlags(2)

	SceneCenter = _EngineFuncs[272](this.SceneMediaIndex, "BB_M_Spine2")
	SceneHead = _EngineFuncs[272](this.SceneMediaIndex, "BB_M_Head")

	_EngineFuncs[377](100, "UpdateAI")
	OnLuaEnd(function ()
		_EngineFuncs[359](INTEL_MANAGER, "UnregisterSlave3C", _CScript.S03770792633994897650922102349857039842514())
	end)
end

local head_offset = Vector4(2, 4, 9, 0)

local function UpdateHeadPosition()
	if HeadBoneObject and SlaveHelmetObject then
		local head_mat = _EngineFuncs[285](this.SceneMediaIndex, HeadBoneObject)

		if CHARACTER.IsMaster then
			local offset = head_mat * head_offset * Body_GetScale()
			head_mat.T = head_mat.T - offset
		end

		_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, HeadBoneObject, head_mat)
	end
end

function UpdateAI()
	if IS_IN_USE then
		UpdateRagdoll(LastSpeed)

		LastSpeed = Vector4(0, 0, 0, 0)

		updateLightTatoos()
		_CScript.S081912166712989162913081023498570398425146325278481(this.SceneMediaIndex)
		_EngineFuncs[353](-1, 0, Body_GetHeadMatrixForThisAI())
		UpdateHeadPosition()
	end
end

function End()
	_EngineFuncs[353](-1, 0, nil)
	Body_DestroyMotionBodies()

	if this.SceneMediaIndex then
		_CScript.S028004755039308487010352023498(this.SceneMediaIndex)
	end
end

function OnDamage(damageInfos, isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "OnDamage", PrepareDamageForNet(damageInfos), true)
	end

	if damageInfos ~= nil and damageInfos.Type == 4 then
		EndDeadBody()
	end

	_EngineFuncs[359](MAN_DEADBODY, "AddTimeToTTL", CHARACTER.bodyindex, 2)
end
