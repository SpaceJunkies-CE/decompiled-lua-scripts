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

dofile(".\\LUA\\AI\\LIB_NODE_OUTLINED.LUA")

function resolveGrab_POS(interaction, objmat, grabmat, handmat)
	grabmat = _FFILocalFuncs[150](grabmat)
	local grabGesture = interaction.Gesture or "cylinderOpen"
	local wObjectInHand = objmat * _FFILocalFuncs[159](grabmat)

	return 0, {
		gesture = grabGesture,
		intensity = interaction.Intensity,
		mat = wObjectInHand
	}, grabmat
end

function resolveGrab_CYLINDER(interaction, objmat, grabmat, handmat)
	local directedGrab = grabmat:Clone()

	if interaction.IsReversible and grabmat.J * handmat.J < 0 then
		directedGrab.J = -grabmat.J
	end

	local dir = handmat.K
	local cylinderDir = (dir - dir * grabmat.J * grabmat.J):Normalize()
	directedGrab.K = cylinderDir
	directedGrab.I = directedGrab.J^directedGrab.K
	local handInGrab = handmat * _FFILocalFuncs[159](directedGrab)
	local halfLength = math.max(0, 0.5 * interaction.Length - 2.5)
	handInGrab.T.y = math.min(math.max(handInGrab.T.y, -halfLength), halfLength)
	handInGrab.T.x = 0
	handInGrab.T.z = 0

	if grabmat.J * handmat.J < 0 then
		handInGrab.T.y = -handInGrab.T.y
	end

	local newGrab = directedGrab:Clone()
	newGrab.T = (handInGrab * grabmat).T
	local globalConstraintMat = newGrab:Clone()
	local localConstraintMat = globalConstraintMat * _FFILocalFuncs[159](objmat)
	newGrab.T = newGrab.T + cylinderDir * interaction.Radius
	grabmat = _FFILocalFuncs[150](newGrab)
	local grabGesture = interaction.Gesture or "cylinderOpen"
	local wObjectInHand = objmat * _FFILocalFuncs[159](grabmat)

	return 0, {
		gesture = grabGesture,
		intensity = interaction.Intensity,
		mat = wObjectInHand,
		ConstraintMat = localConstraintMat
	}, grabmat
end

function resolveGrab_SPHERE(interaction, objmat, grabmat, handmat)
	local dir = handmat.K
	local tangente = handmat.I - dir * handmat.I * dir
	local directedGrab = Matrix()
	directedGrab.I = tangente
	directedGrab.J = dir^tangente
	directedGrab.K = dir
	directedGrab.T = grabmat.T + interaction.Radius * dir
	grabmat = _FFILocalFuncs[150](directedGrab)
	local grabGesture = interaction.Gesture or "sphereOpen"
	local wObjectInHand = objmat * _FFILocalFuncs[159](grabmat)

	return 0, {
		gesture = grabGesture,
		intensity = interaction.Intensity,
		mat = wObjectInHand
	}, grabmat
end

function resolveGesture_POINT(interaction, objmat, grabmat, handmat)
	local handPosInGrab = _FFILocalFuncs[159](grabmat) * handmat.T

	if math.abs(handPosInGrab.x) <= 0.5 and math.abs(handPosInGrab.y) <= 0.5 and math.abs(handPosInGrab.z) <= 0.5 then
		return 1, {
			name = "point",
			intensity = interaction.Intensity
		}, grabmat
	end
end

function resolveGesture_FLAT(interaction, objmat, grabmat, handmat)
	local handPosInGrab = _FFILocalFuncs[159](grabmat) * handmat.T

	if math.abs(handPosInGrab.x) <= 0.5 and math.abs(handPosInGrab.y) <= 0.5 and math.abs(handPosInGrab.z) <= 0.5 then
		return 1, {
			name = "flat",
			palmDirection = grabmat.J * -1
		}, grabmat
	end
end

function resolveGesture_SCAN(interaction, objmat, grabmat, handmat, handwantedmat)
	local handPosInGrab = _FFILocalFuncs[159](grabmat) * handmat.T
	gesture = {
		name = "flat",
		palmDirection = grabmat.J * -1,
		digitDirection = grabmat.K * -1
	}
	local dpos = handwantedmat.T - grabmat.T
	local dist = dpos:Norm()
	gesture.palmPos = grabmat.T + dpos * math.min(math.max(0, (dist - 5) / 30), 1)
	gesture.decelerateBodyFactor = 0.7

	return 1, gesture, grabmat
end

local NameToResolveFunction = {
	POS = resolveGrab_POS,
	CYLINDRE = resolveGrab_CYLINDER,
	SPHERE = resolveGrab_SPHERE,
	POINT = resolveGesture_POINT,
	FLAT = resolveGesture_FLAT,
	SCAN = resolveGesture_SCAN
}

function preloadGrabNodeToOutline()
	if this.HandInteractible then
		for _, info in ipairs(this.HandInteractible) do
			if info.NodeToHighlight then
				preloadOutlinedNode(info.NodeToHighlight)
			end
		end
	end
end

function initHandInteractions()
	this.Interactions = {}

	if this.HandInteractible then
		for _, info in ipairs(this.HandInteractible) do
			local interaction = {}

			for key, value in pairs(info) do
				interaction[key] = value
			end

			if info.Hand then
				interaction.Hand = info.Hand == "LEFT" and 1 or 2
			end

			if info.NodeToGrab then
				local mediaId = this.SceneMediaIndex
				local nodeToGrab = _EngineFuncs[272](mediaId, info.NodeToGrab)
				local lmat = _EngineFuncs[285](mediaId, nodeToGrab) * _FFILocalFuncs[159](_EngineFuncs[285](mediaId, this.Object))
				local vt = _FFILocalFuncs[69](this.MotionID)

				_FFILocalFuncs[143](vt)

				if interaction.IsReversible then
					lmat.I = lmat.I - 2 * lmat.I * Vector4(1, 0, 0) * Vector4(1, 0, 0)
					lmat.J = lmat.J - 2 * lmat.J * Vector4(1, 0, 0) * Vector4(1, 0, 0)
					lmat.K = lmat.K - 2 * lmat.K * Vector4(1, 0, 0) * Vector4(1, 0, 0)
					lmat.T = lmat.T - 2 * lmat.T * Vector4(1, 0, 0) * Vector4(1, 0, 0)
				end

				interaction.LMat = lmat * vt
			elseif info.NodeToGrabRT then
				local mediaId = this.SceneMediaIndex
				interaction.NodeToGrabRT = _EngineFuncs[272](mediaId, info.NodeToGrabRT)
			end

			if info.Constraints and info.Constraints.type == 3 then
				info.Constraints.node = _EngineFuncs[272](this.SceneMediaIndex, info.Constraints.node)
			end

			if info.NodeToHighlight then
				interaction.NodeToHighlight = _EngineFuncs[272](this.SceneMediaIndex, info.NodeToHighlight)
			end

			for i, node in ipairs(info.MovingNodes or {}) do
				info.MovingNodes[i] = _EngineFuncs[272](this.SceneMediaIndex, node)
			end

			interaction.resolveFunction = NameToResolveFunction[info.Interaction]

			table.insert(this.Interactions, interaction)
		end

		initOutlinedNodes()
	end
end

function IsHandInteraction()
	return #this.Interactions > 0
end

function isInteractionPrio(handside, isGrabbedByOtherHand)
	for _, interaction in ipairs(this.Interactions) do
		if not interaction.disabled and (not interaction.Hand or interaction.Hand == handside) and interaction.NeedOtherHandToGrab and isGrabbedByOtherHand then
			return true
		end
	end
end

function GetHandInteractions(handmat, handwantedmat, handside, isGrabbedByOtherHand, col, handSceneToMotion, forceEnable)
	local interactions = {}

	for _, interaction in ipairs(this.Interactions) do
		if (forceEnable or not interaction.disabled) and (not interaction.Hand or interaction.Hand == handside) and (interaction.NeedOtherHandToGrab and isGrabbedByOtherHand or not interaction.NeedOtherHandToGrab and not isGrabbedByOtherHand) then
			col = this.MotionID
			local objmat = _CScript.S05690214918219963317751702349857039(col) and this.Matrix or _FFILocalFuncs[78](col)
			local constraint = interaction.Constraints
			local grabmat, lgrabInObj = nil

			if constraint and constraint.type == 3 then
				grabmat = constraint.grablmat * _EngineFuncs[285](this.SceneMediaIndex, constraint.node)
				lgrabInObj = grabmat * _FFILocalFuncs[159](objmat)
			else
				handSceneToMotion.T.x = (handside == 1 and -1 or 1) * handSceneToMotion.T.x
				lgrabInObj = interaction.LMat and handSceneToMotion * interaction.LMat or interaction.Mat
				grabmat = lgrabInObj * objmat
			end

			local interactionType, params, grabmat = interaction:resolveFunction(objmat, grabmat, handmat, handwantedmat)

			if interactionType then
				params.AnimateTrig = interaction.AnimateTrig
				params.NoPoint = interaction.NoPoint
				params.lgrabInObj = lgrabInObj
				params.col = this.MotionID
				local interaction = {
					type = interactionType,
					params = params,
					grabmat = grabmat,
					Constraints = constraint,
					NeedOtherHandToGrab = interaction.NeedOtherHandToGrab,
					nodeToHighlight = interaction.NodeToHighlight,
					movingNodes = interaction.MovingNodes
				}

				table.insert(interactions, interaction)
			end
		end
	end

	return interactions
end

function EnableInteraction(index, enable)
	this.Interactions[index].disabled = not enable
end

function EnableAllInteractions(enable)
	for _, v in pairs(this.Interactions) do
		v.disabled = not enable
	end
end

LIB_AddToInit(initHandInteractions)
