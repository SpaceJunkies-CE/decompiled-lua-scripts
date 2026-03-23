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

LBMOV_IsPadMode = INPUT_IsPadMode()

if LBMOV_IsPadMode then
	MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
end

local otherSide = {
	[1.0] = 2,
	[2.0] = 1
}

function PreloadHandle()
	ArrowHelper = MEDIA_Preload(".\\DATA\\Assets\\UI\\Arrow\\arrow_highlight.fbx" .. "[" .. _CScript.S03770792633994897650922102349857039842514() .. "].UNIC")

	if LBMOV_IsPadMode then
		TriggerPictoMediaIndexSide = {}
		local leftTriggerTexturePath = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Pictos", 4, "TexturePath")

		if leftTriggerTexturePath then
			TriggerPictoMediaIndexSide[1] = MEDIA_Preload(leftTriggerTexturePath)
		end

		local rightTriggerTexturePath = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Pictos", 5, "TexturePath")

		if rightTriggerTexturePath then
			TriggerPictoMediaIndexSide[2] = MEDIA_Preload(rightTriggerTexturePath)
		end
	end
end

function InitHandle(handleRight, handleLeft, snd)
	_FFILocalFuncs[102](ArrowHelper, -1, 4)

	HandleNodes = {
		_EngineFuncs[272](this.SceneMediaIndex, handleLeft.node),
		[2] = _EngineFuncs[272](this.SceneMediaIndex, handleRight.node)
	}
	InteractionIdHandleRight = handleRight.interactionId
	InteractionIdHandleLeft = handleLeft.interactionId
	HandleHelpers = {
		{
			lpos = handleLeft.lpos
		},
		[2] = {
			lpos = handleRight.lpos
		}
	}
	SndHandleLoading = snd.loading or "Play_Wea_RailGun_Handle_Loading"
	RtpcHandleLoading = snd.rtpc
	SndHandlePulled = snd.pulled or "Play_Wea_RailGun_Handle_Loaded"
	SndHandlePushed = snd.pushed or "Play_Wea_RailGun_Handle_Loaded"
	SndHandleGrab = snd.grab
	HandleSoundID = this.SndID
	HelperCurrentScale = 0
	HandleConstraintEnabled = true
	HandleToPull = true
end

local function rumbleWithMovingNode()
	LastRatioRumble = LastRatioRumble or Hand2ndRatio
	local dist = math.abs(Hand2ndRatio - LastRatioRumble)

	if dist > 0.2 then
		INPUT_RumbleSet(HandleSide, 10, 0)
		_CScript.S089911207579056319704596023498570(HandleSoundID, SndHandleLoading)

		if RtpcHandleLoading then
			_CScript.S090802837791674067141196023498570398(HandleSoundID, RtpcHandleLoading, Hand2ndRatio)
		end

		LastRatioRumble = Hand2ndRatio
	end
end

local function disableHandleConstraint(disable)
	HandleConstraintEnabled = not disable

	if IsMaster() and HandleSide then
		_EngineFuncs[356](LBW_PlayerLUA, "Disable2ndHandConstraint", HandleSide, disable)
		_EngineFuncs[356](LBW_PlayerLUA, "Disable2ndHandConstraint", otherSide[HandleSide], disable)
	end
end

local function startHandleHelper(pull)
	HelperCurrentScale = 2
	HandleToPull = pull
end

local function drawHandleHelper()
	if HandleSide then
		local lpos = HandleHelpers[HandleSide].lpos
		local node = HandleNodes[HandleSide]
		local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local s = 0.9^dtfactor
		local shouldShowHelper = nil
		shouldShowHelper = (not LBMOV_IsPadMode or HandleConstraintEnabled and not IsEmpty() and Hand2ndGrab or false) and HandleConstraintEnabled and not IsEmpty()
		local target = shouldShowHelper and 1 or 0
		HelperCurrentScale = shouldShowHelper and _CScript.S026414473385570074520150023498(HelperCurrentScale, target, 1 - s) or 0

		if HelperCurrentScale > 0.1 then
			local gmat = _EngineFuncs[285](this.SceneMediaIndex, node)
			local pos = gmat.T + gmat * lpos
			local mat = _FFILocalFuncs[78](this.MotionID)

			if HandleToPull then
				_FFILocalFuncs[153](mat, "K", math.pi)
			end

			local scale = 1 + 0.25 * math.sin(2 * math.pi * _CScript.S09231836102136961342571202349857039() * 0.001 * 2)
			mat.T = pos:Clone() + mat.J * 5 * (HandleToPull and 1 or -1)
			mat.T.w = 1
			local sight = _EngineFuncs[352](this.World, 10).T - mat.T
			sight = sight - mat.J * sight * mat.J
			mat = _FFILocalFuncs[122](mat, mat.K, sight)

			if LBMOV_IsPadMode then
				if ShowHelperPad then
					HelperScalePad = HelperCurrentScale
					HelperPadRatio = _CScript.S026414473385570074520150023498(HelperPadRatio, 0, _CScript.S0920048163272665575829650234985703984() * 0.001)
				else
					HelperPadRatio = _CScript.S026414473385570074520150023498(HelperPadRatio, 1, _CScript.S0920048163272665575829650234985703984() * 0.05)
					HelperScalePad = _CScript.S026414473385570074520150023498(HelperScalePad, 10, _CScript.S0920048163272665575829650234985703984() * 0.01)
				end

				local scale = 1 + 0.125 * math.sin(2 * math.pi * _CScript.S09231836102136961342571202349857039() * 0.001)
				local sign = HandleSide == 1 and 1 or -1
				mat.T = mat.T + mat * Vector4(sign * 5, 0, 4)
				mat.T.w = 4 * scale * HelperScalePad

				Draw2DSprite(mat.T, TriggerPictoMediaIndexSide[HandleSide], Vector4(1, 1, 1, 1 - HelperPadRatio), false)
			else
				mat.J = mat.J * 10 * scale
				mat.I = mat.I * 5 * scale
				local color = HandleToPull and Vector4(1, 0, 0, 1) or Vector4(1, 0.4, 0)

				_CScript.S0863045077501208287361270234985703984251(ArrowHelper, 4, color)

				local tone = 0.03

				_CScript.S0863045077501208287361270234985703984251(ArrowHelper, 5, Vector4(0, 1, 0, 0))
				_CScript.S0863045077501208287361270234985703984251(ArrowHelper, 3, Vector4(0, 0, 0, tone))
				_CScript.S08550122798525662615856702349857039842514(ArrowHelper, 0, mat * HelperCurrentScale)
				_EngineFuncs[286](ArrowHelper)
				AddFBXToScene(ArrowHelper)
			end
		else
			HelperScalePad = HelperCurrentScale
			HelperPadRatio = 1
		end
	end
end

local Hand2ToMovingNodes = {}
local SaveLmatMovingNodes = {}

function On2ndHandLocalMove(t, nodes, side)
	WasHand2ndRatio = Hand2ndRatio
	Hand2ndRatio = t or 0

	if nodes then
		rumbleWithMovingNode()

		NodesToUpdate = nodes
		Hand2Side = side
	end
end

function updateMovingHandle()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		NetProxy.NodesToUpdate = {}

		for i, movingNode in ipairs(NodesToUpdate or {}) do
			local hmat = _EngineFuncs[352](LBW_PlayerLUA, 8)[Hand2Side]
			local gmat = Hand2ToMovingNodes[i] * hmat
			local father = _EngineFuncs[287](this.SceneMediaIndex, movingNode)
			local lmat = gmat * _FFILocalFuncs[159](_EngineFuncs[285](this.SceneMediaIndex, father))

			_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, movingNode, lmat)
			table.insert(NetProxy.NodesToUpdate, {
				movingNode,
				lmat
			})
		end

		NodesToUpdate = {}
	else
		for _, data in ipairs(NetProxy.NodesToUpdate or {}) do
			movingNode, lmat = table.unpack(data)

			_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, movingNode, lmat)
		end
	end
end

function On2ndHandJustGrab(side, nodes, grabmat)
	Hand2ndGrab = true
	local vt = _FFILocalFuncs[69](this.MotionID)
	local scale = (this.ScaleFactor or 1) * (vt.I:Norm() + vt.J:Norm() + vt.K:Norm()) / 3

	for i, movingNode in ipairs(nodes or {}) do
		local nodeGmat = _EngineFuncs[285](this.SceneMediaIndex, movingNode)
		local objGmat = _EngineFuncs[285](this.SceneMediaIndex, this.Object)
		nodeGmat = nodeGmat * _FFILocalFuncs[159](objGmat) * objGmat * 1 / scale
		local hand2gmat = _FFILocalFuncs[159](grabmat) * _FFILocalFuncs[78](this.MotionID)
		Hand2ToMovingNodes[i] = nodeGmat * _FFILocalFuncs[159](hand2gmat)
		SaveLmatMovingNodes[i] = _FFILocalFuncs[97](this.SceneMediaIndex, movingNode)
	end

	return SndHandleGrab and {
		OverrideGrabSound = SndHandleGrab
	} or nil
end

function On2ndHandJustUnGrab(side, nodes)
	Hand2ndGrab = false

	startHandleHelper(true)

	Hand2ndRatio = 1

	for i, movingNode in ipairs(nodes) do
		_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, movingNode, SaveLmatMovingNodes[i])
	end
end

function SetHandleGrab(side, grab)
	if grab then
		HandleSide = otherSide[side]

		startHandleHelper(true)

		Hand2ndRatio = 1
	else
		HandleSide = nil
	end
end

function Is2ndHandGrabbed()
	return Hand2ndGrab
end

function UpdateHandle()
	updateMovingHandle()

	if IsMaster() and LBW_PlayerIsRealMaster and not INPUT_IsCursorMode() then
		drawHandleHelper()
	end
end

function HandlePushEnter()
	_EngineFuncs[349]("[HANDLE] - HandlePushEnter")
	disableHandleConstraint(false)
	startHandleHelper(HandleToPull)

	ShowHelperPad = true
end

function HandlePushing()
	return Hand2ndGrab, HandleToPull and 1 or Hand2ndRatio, WasHand2ndRatio
end

function HandlePullEnter()
	_EngineFuncs[349]("[HANDLE] - HandlePullEnter")
	_CScript.S089911207579056319704596023498570(HandleSoundID, SndHandlePulled)

	ShowHelperPad = true

	disableHandleConstraint(false)
	startHandleHelper(true)
end

function HandlePulling()
	if Hand2ndRatio < 1 then
		ShowHelperPad = false
	end

	return Hand2ndGrab, Hand2ndRatio, WasHand2ndRatio
end

function HandleChargedEnter()
	_EngineFuncs[349]("[HANDLE] - HandleChargedEnter")
	_CScript.S089911207579056319704596023498570(HandleSoundID, SndHandlePushed)
	disableHandleConstraint(true)

	HandleToPull = not Hand2ndGrab
end

function HandleEnableGrab(cangrab)
	if IsMaster() then
		EnableInteraction(InteractionIdHandleRight, cangrab)
		EnableInteraction(InteractionIdHandleLeft, cangrab)
	end
end
