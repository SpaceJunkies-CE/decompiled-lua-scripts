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

dofile(".\\LUA\\AI\\LIB_EASING.LUA")

local crossHairByHand = {}

function updateCrossHair()
	if IsCursorMode and IsMasterPlayer() then
		local bodymat = _FFILocalFuncs[78](MotionBody)
		bodymat.T = bodymat.T - MasterRecoil
		local crooshairPos = AimMatrix * bodymat * Vector4(0, 0, -10, 1)
		local crosshairColor = Vector4(1, 1, 1, 1)

		for _, side in ipairs({
			1,
			2
		}) do
			local xhair = crossHairByHand[side]

			if xhair then
				local hand = Hands[side]
				local mediaIndex = xhair.mediaIndex

				if mediaIndex and hand.ironsightCursor > 0.5 then
					local hitLua = _CScript.S053800167471736753394882023498570(mediaIndex)

					if hitLua then
						local hitPlayerID = _EngineFuncs[357](hitLua, "this", "PlayerID")

						if hitPlayerID and not _EngineFuncs[357](MAN_PLAYER_INFO, "AreOnSameTeam", this.PlayerID, hitPlayerID) then
							crosshairColor = Vector4(1, 0, 0, 1)
						end
					end
				end

				if hand.objectGrabbed and hand.objectGrabbed.lua and not hand.objectGrabbed.is2ndGrab then
					local worldCrosshair = AimMatrix * bodymat * Vector4(0, 0, -xhair.dist, 1)

					_EngineFuncs[384](hand.objectGrabbed.lua, "SetCrosshairTarget", worldCrosshair, xhair.pos, hand.ironsightCursor)
				end
			end
		end

		drawCrossHair(crooshairPos, crosshairColor)
	end

	crossHairByHand = {}
end

local function getGrabObjCMD(side, obj, obj2Hand, handlegrab, smoothT, cmdParams)
	local hand = Hands[side]
	local grab = nil
	local minDist = 20

	if IsCursorMode then
		minDist = 100
		smoothT = 0.9
	end

	return function ()
		if obj then
			local mat = _FFILocalFuncs[78](obj)

			if obj2Hand then
				mat = obj2Hand(mat)
			end

			if mat then
				if IsCursorMode then
					SetCurrentObjectToGrab(side, _CScript.S053800167471736753394882023498570(obj), obj, nil, grab)

					Hands[side].currentObjectTograb.forceInHand = grab

					if cmdParams and cmdParams.slotDown and hand.forcedTranslation then
						local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
						local smoothT = 0.2^dtfactor
						hand.forcedTranslation = _FFILocalFuncs[163](hand.forcedTranslation, Vector4(), smoothT)
					end
				else
					SetCurrentObjectToGrab(side, _CScript.S053800167471736753394882023498570(obj), obj)
				end

				local dist = (mat.T - hand.current.T):Norm()
				grab = grab or dist < minDist
				grab = grab and hand.objectToGrabInReach and hand.objectToGrabInReach.col == obj
				grab = grab or ishandstate(hand, "TryingToGrab", "ObjectGrabbed")

				if grab then
					INPUT_ForceGrab(side)
					setHandForceLMat(hand, mat, 1)
				else
					if smoothT and obj2Hand then
						smoothT = smoothT * (1 - math.min(math.max(0, (_FFILocalFuncs[65](MotionBody):Norm() - 500) / 1000), 1))
					end

					setHandForceLMat(hand, mat, handlegrab and 0.1 or 0.5, smoothT)
				end

				local done = ishandstate(hand, "ObjectGrabbed")

				if done and handlegrab then
					hand.grabHandleDone = true
				end

				return done
			end
		end

		return true
	end
end

local function getGrabSlotUpCMD(side, obj)
	local obj = obj or Slots[side == 1 and 4 or 3].motionId
	local obj2Hand = side == 2 and function (mat)
		return _FFILocalFuncs[153](mat, "K", math.pi)
	end

	return getGrabObjCMD(side, obj, obj2Hand)
end

local function getGrabSlotDownCMD(side, obj)
	local obj = obj or Slots[side == 1 and 2 or 1].motionId
	local sign = side == 1 and -1 or 1

	local function obj2Hand(objmat)
		local mat = Matrix()
		local bodymat = _FFILocalFuncs[78](MotionBody)
		local sight = MyVR_GetViewMatrix() * bodymat
		local mat = _FFILocalFuncs[153](sight:Clone(), "J", sign * math.pi / 2)
		mat.T = objmat.T + sign * objmat.I * 10

		return mat
	end

	return getGrabObjCMD(side, obj, obj2Hand, nil, nil, {
		slotDown = true
	})
end

local function getGrabHandleCMD(side, obj)
	local hand = Hands[side]
	local otherhand = hand.otherHand
	local col = obj or otherhand.objectGrabbed and otherhand.objectGrabbed.col
	local lua = col and _CScript.S053800167471736753394882023498570(col)

	local function obj2Hand(mat)
		if otherhand.objectGrabbed then
			local handwanted = hand.wantedL * _FFILocalFuncs[78](MotionBody)
			local isGrabbedByOtherHand = obj == nil
			local interactions = _EngineFuncs[357](lua, "GetHandInteractions", hand.current, handwanted, hand.side, isGrabbedByOtherHand, col, hand.sceneToMotion, true)

			return interactions[1].grabmat
		end
	end

	return getGrabObjCMD(side, col, obj2Hand, true, 0.94)
end

local function getPullHandleCMD(side)
	local hand = Hands[side]
	local pulledFrame, pushedframe = nil

	local function _push()
		INPUT_ForceGrab(side)

		if hand.disable2ndHandConstraint then
			return true
		end

		local obj = hand.objectGrabbed and hand.objectGrabbed.col

		if obj then
			local objmat = _FFILocalFuncs[78](obj)
			objmat.T = objmat.T + objmat * Vector4(0, 50)

			setHandForceLMat(hand, objmat, 0.8)
		end

		local pushed = TwoHandsGrab and TwoHandsGrab.t and TwoHandsGrab.t >= 1
		pushedframe = pushedframe or pushed and _CScript.S09170199977691478543139802349857039842()
		pushed = pushedframe and pushedframe < _CScript.S09170199977691478543139802349857039842()

		return ishandstate(hand, "HandFree") or not obj or pushed
	end

	local function _pull()
		INPUT_ForceGrab(side)

		if hand.disable2ndHandConstraint then
			return true
		end

		local obj = hand.objectGrabbed and hand.objectGrabbed.col

		if obj then
			local objmat = _FFILocalFuncs[78](obj)
			objmat.T = objmat.T + objmat * Vector4(0, -50)

			setHandForceLMat(hand, objmat, 0)
		end

		local pulled = TwoHandsGrab and TwoHandsGrab.t and TwoHandsGrab.t <= 0
		pulledFrame = pulledFrame or pulled and _CScript.S09170199977691478543139802349857039842()
		pulled = pulledFrame and pulledFrame < _CScript.S09170199977691478543139802349857039842()

		return ishandstate(hand, "HandFree") or not obj or pulled
	end

	return _push, _pull
end

local function getGrabCurrentObjCMD(side, obj)
	local obj = obj or Hands[side].objectToGrabInReach.col
	local hand = Hands[side]

	if IsCursorMode then
		if obj then
			return getGrabObjCMD(side, obj)
		end

		return true
	end

	return function ()
		if obj then
			INPUT_ForceGrab(side)
			SetCurrentObjectToGrab(side, _CScript.S053800167471736753394882023498570(obj), obj)
			setHandForceLMat(hand, Matrix(), 1)

			return ishandstate(hand, "ObjectGrabbed")
		end

		return true
	end
end

local function getDropCMD(side, nodisableShoot)
	local hand = Hands[side]
	local otherhand = hand.otherHand
	local disableshoot = nil
	local lua = hand.objectGrabbed and hand.objectGrabbed.lua
	local params = lua and _EngineFuncs[357](lua, "ParamsFor2ndHandGrab")

	if params and params.isGrenade and not nodisableShoot then
		disableshoot = true
	end

	local function _init()
		hand.wantedL = hand.current * _FFILocalFuncs[159](_FFILocalFuncs[78](MotionBody))

		if disableshoot then
			_EngineFuncs[356](lua, "DisableShootOnce")
		end

		return true
	end

	local twohand = nil

	local function _update()
		if ishandstate(hand, "ObjectGrabbed", "TryingToGrab") then
			hand.wantedL = hand.current * _FFILocalFuncs[159](_FFILocalFuncs[78](MotionBody))

			DropObject(side)

			twohand = hand.sameObjectInReach
		end

		local done = ishandstate(hand, "HandFree")

		if done then
			otherhand.grabHandleDone = false

			if nodisableShoot or not twohand then
				hand.grabHandleDone = false
			end

			if IsCursorMode and otherhand.objectGrabbed and otherhand.objectGrabbed.lua == lua and isHandCmd(otherhand.side, 9) then
				QHandCmd(otherhand.side, 9)
			end
		end

		return done
	end

	return _init, _update
end

local VERTICAL = Vector4(0, 0, 1)
local AimCMD_QueryFunc, AimCMD_Query = nil

local function getMatFromRot(rot, sign)
	if type(rot) ~= "table" then
		rot = {
			I = rot
		}
	end

	local mat = Matrix()

	if rot.I then
		mat = _FFILocalFuncs[153](mat, "I", rot.I) or mat
	end

	if rot.J then
		mat = _FFILocalFuncs[153](mat, "J", sign * rot.J) or mat
	end

	if rot.K then
		mat = _FFILocalFuncs[153](mat, "K", sign * rot.K) or mat
	end

	return mat
end

local function doAimHand(hand, otherhand, side, sign, paramsForAim, is2ndGrab)
	local lpos = Vector4(sign * paramsForAim.Lpos.x, paramsForAim.Lpos.y, paramsForAim.Lpos.z)
	local rothand = paramsForAim.Rot and getMatFromRot(paramsForAim.Rot, sign) or nil
	local bodyaim = paramsForAim.bodyaim
	local smooth = paramsForAim.SmoothRot
	local sixAxisSensibility = paramsForAim.sixAxisSensibility
	local ps4UpOffset = paramsForAim.upoffset
	local tsmooth = paramsForAim.SmoothTrans
	local freeup = paramsForAim.freeUp
	local aimPivot = nil
	local obj = hand.objectGrabbed and hand.objectGrabbed.col

	if obj and hand.objectGrabbed.sameObjectGrabbed and otherhand.objectGrabbed and otherhand.objectGrabbed.col ~= obj then
		aimPivot = _EngineFuncs[357](otherhand.objectGrabbed.lua, "HandCmdGetPivotPoint")
	end

	local bodymat = _FFILocalFuncs[78](MotionBody)
	local sight = MyVR_GetViewMatrix() * bodymat
	local mat = _FFILocalFuncs[153](sight:Clone(), "J", sign * math.pi / 2)
	local sixAxis = _FFILocalFuncs[152](_FFILocalFuncs[169]()) * bodymat
	local obj = hand.objectGrabbed and hand.objectGrabbed.col

	if not IsCursorMode then
		sixAxisSensibility = sixAxisSensibility or 1.25

		if not player.showWatch and side == 1 then
			if obj then
				if not aimPivot and (not otherhand.objectGrabbed or not otherhand.objectGrabbed.sameObjectGrabbed) then
					sixAxis.I.z = -sixAxis.I.z
					sixAxis.J = sixAxis.K^sixAxis.I
				end
			else
				local n = Vector4(sight.I.x, sight.I.y):Normalize()
				sixAxis.J = sixAxis.J - 2 * sixAxis.J * n * n
				sixAxis.K = sixAxis.K - 2 * sixAxis.K * n * n
				sixAxis.I = sixAxis.J^sixAxis.K
			end
		end

		local pos = sight.T:Clone()
		local horizontal = sixAxis.I^VERTICAL
		sight = _FFILocalFuncs[122](sixAxis, horizontal, sixAxis.K, sixAxisSensibility - 1)
		sight.T = pos
	end

	if obj and is2ndGrab then
		local objmat = _FFILocalFuncs[78](obj)
		mat.T = objmat.T + objmat * lpos
	elseif IsPs4 and not this.IsBot then
		local padpos = bodymat * _FFILocalFuncs[168]()

		if side == 1 and not aimPivot and not player.showWatch then
			local s = MyVR_GetViewMatrix() * bodymat
			local sk = Vector4(s.K.x, s.K.y):Normalize()
			local o = s.T + Vector4(0, 0, -20) + sk * -30
			local z = padpos.z

			if not obj then
				local si = Vector4(s.I.x, s.I.y):Normalize()
				padpos = padpos - 1.25 * math.max((padpos - o) * si, -5) * si
			end

			padpos.z = z
		end

		local zSensibility = 0.8
		local lposPs4 = Vector4(0, 30 + (ps4UpOffset or 0) + lpos.y, lpos.z * zSensibility, 0)
		mat.T = padpos + mat * lposPs4
	else
		lpos.z = 0.8 * lpos.z
		mat.T = mat.T + mat * lpos
	end

	local dist = 10000
	local rayHit = nil

	if not paramsForAim.DoNotAlignOnTarget then
		if AimCMD_Query and _CScript.S09170199977691478543139802349857039842() == AimCMD_Query.frame + 1 then
			if not AimCMD_Query.done then
				local results = _EngineFuncs[181](AimCMD_Query.list)[AimCMD_Query.list[1]]

				if results then
					AimCMD_Query.firstHit = results[1]
					AimCMD_Query.hitpoint = results[1].HitPoint:Clone()
					AimCMD_Query.done = true
					rayHit = results[1]
				end
			end

			if AimCMD_Query.hitpoint then
				dist = math.max((sight.T - AimCMD_Query.hitpoint):Norm(), 300)
			end

			rayHit = AimCMD_Query.firstHit
		end

		if not AimCMD_QueryFunc then
			function AimCMD_QueryFunc()
				local excluded = hand.objectGrabbed and {
					hand.objectGrabbed.col
				} or {}

				if otherhand.objectGrabbed then
					table.insert(excluded, otherhand.objectGrabbed.col)
				end

				AimCMD_Query = {
					list = {
						_EngineFuncs[190](sight.T, -sight.K:Normalize(true), 10000, excluded, 1)
					},
					frame = _CScript.S09170199977691478543139802349857039842()
				}
			end
		end
	end

	local target = sight.T - sight.K * dist
	local aim = target - mat.T

	if bodyaim then
		local hanposShoot = sight.T + Vector4(0, 0, lpos.y) - 45 * sight.K
		mat.T = _FFILocalFuncs[163](mat.T, hanposShoot, bodyaim)
	end

	if obj and not freeup then
		local pos = mat.T:Clone()
		local objmat = _FFILocalFuncs[78](obj)
		local nobjmat = _FFILocalFuncs[122](objmat, objmat.J, aim)
		local vert = sight.J
		local aimperp = aim^vert
		mat = _FFILocalFuncs[159](hand.objectGrabbed.grabmat) * nobjmat

		_FFILocalFuncs[121](mat, mat.K, sign * aimperp)

		mat.T = pos
	else
		_FFILocalFuncs[121](mat, sign * mat.I, aim)
		_FFILocalFuncs[121](mat, mat.K, sign * sight.I)
	end

	local otherhand = hand.otherHand

	if aimPivot and otherhand.objectGrabbed and hand.objectGrabbed then
		local toPos = aimPivot.Pos * _FFILocalFuncs[78](otherhand.objectGrabbed.col)
		local dir = (target - toPos):Normalize(true)
		mat.T = toPos - dir * aimPivot.Radius
		mat.T = 2 * mat.T - mat * hand.objectGrabbed.grabmat.T
	end

	crossHairByHand[side] = {
		mediaIndex = rayHit and rayHit.MediaIndex,
		dist = dist,
		pos = mat.T:Clone()
	}

	if rothand then
		mat = rothand * mat
	end

	setHandForceLMat(hand, mat, smooth or 0, tsmooth or 0.5)

	return mat
end

local function getAimCMD(side, is2hand, duration)
	local hand = Hands[side]
	local otherhand = hand.otherHand
	local isMainhand = (_EngineFuncs[352](LUA_ManSave, LeftHanded_Cache) and 1 or 2) == side
	local remainingTime = duration
	local sign = side == 1 and -1 or 1
	local is2ndGrab, paramsForAimByState, paramsForAimIdle, paramsForAim = nil

	local function _init()
		paramsForAimByState = GetParamsForAimByState(hand, is2hand)
		paramsForAimIdle = paramsForAimByState.Idle
		hand.toShoot = 0
		hand.maxToShoot = paramsForAimIdle.maxToShoot
		otherhand.shieldEquipped = paramsForAimIdle.shieldEquipped and 0
		hand.isAiming2Hands = is2hand
		is2ndGrab = hand.objectGrabbed and hand.objectGrabbed.is2ndGrab and paramsForAimIdle.pull
		local objA = hand.objectGrabbed and hand.objectGrabbed.col
		local objB = otherhand.objectGrabbed and otherhand.objectGrabbed.col

		if objA and objB and objA ~= objB then
			local slotA = isMotionInSlot(objA)
			local slotB = isMotionInSlot(objB)

			if slotA and slotB and not isSlotUp(slotA) and not isSlotUp(slotB) then
				AddObjectGrabbedExclusion(objA, objB)
			end
		end

		return true
	end

	local function _update()
		if IsCursorMode then
			if side == 2 then
				local ironsightCursor = math.max(hand.ironsightCursor or 0, hand.aim2HandsCursor or 0)
				paramsForAim = LerpParamsForAim(paramsForAimIdle, paramsForAimByState.Ironsight, ironsightCursor, paramsForAim)
			else
				local otherHandIronsightCursor = otherhand.ironsightCursor or 0
				paramsForAim = LerpParamsForAim(paramsForAimIdle, paramsForAimByState.IdleSecondaryHand, 1, paramsForAim)
				paramsForAim = LerpParamsForAim(paramsForAim, paramsForAimByState.OtherHandIronsight, otherHandIronsightCursor, paramsForAim)
				paramsForAim = LerpParamsForAim(paramsForAim, paramsForAimByState.Disengaged, hand.disengagedCursor, paramsForAim)
			end

			local shootCursor = hand.shootCursor or 0
			paramsForAim = LerpParamsForAim(paramsForAim, paramsForAimByState.Shoot, shootCursor, paramsForAim)
			paramsForAim.bodyaim = false
		else
			if toshootEnabled or bodyaim then
				local dtfactor = hand.dt * 90 / 1000
				hand.toShoot = math.max(hand.triggerPos, _CScript.S026414473385570074520150023498(hand.triggerPos, hand.toShoot, paramsForAimIdle.triggerSmooth^dtfactor))
			elseif hand.triggerPos < 0.1 then
				toshootEnabled = true
			end

			local toShoot = math.min(hand.toShoot * 4, 1)

			if paramsForAimIdle.bodyaim or not is2hand and not isMainhand then
				toShoot = math.min(toShoot, math.min(otherhand.maxToShoot or 1, 1 - (otherhand.toShoot or 0)))

				if paramsForAimIdle.bodyaim then
					local lua = hand.objectGrabbed and hand.objectGrabbed.lua
					local params = lua and _EngineFuncs[357](lua, "ParamsForHandGrab")
					local isUnfolded = params and params.isUnfolded

					if isUnfolded and otherhand.toShoot then
						toShoot = isUnfolded and (otherhand.toShoot > 0.2 and 0 or toShoot) or 0.7
						otherhand.shieldEquipped = toShoot
					else
						toShoot = 0.7
					end
				end
			end

			paramsForAim = LerpParamsForAim(paramsForAimIdle, paramsForAimByState.Shoot, toShoot, paramsForAim)
			paramsForAim.bodyaim = paramsForAimIdle.bodyaim and toShoot
		end

		doAimHand(hand, otherhand, side, sign, paramsForAim, is2ndGrab)
		INPUT_ForceGrab(side)

		if remainingTime then
			remainingTime = remainingTime - _CScript.S0920048163272665575829650234985703984()
		end

		return ishandstate(hand, "HandFree") or remainingTime and remainingTime <= 0
	end

	local function _exit()
		hand.maxToShoot = nil
		hand.toShoot = 0
		hand.isAiming2Hands = nil
		otherhand.shieldEquipped = nil
		local objA = hand.objectGrabbed and hand.objectGrabbed.col

		delObjectGrabbedExclusion(objA)

		return true
	end

	return _init, _update, _exit, true
end

local function getHandFreeCMD(side, duration, notfree)
	local hand = Hands[side]
	local otherhand = hand.otherHand
	local sign = side == 1 and -1 or 1
	local paramsForAimByState, paramsForAim = nil

	local function _update()
		INPUT_ForceNoGrab(side)

		hand.isfree = not notfree
		duration = duration and duration - _CScript.S0920048163272665575829650234985703984()
		paramsForAimByState = paramsForAimByState or GetParamsForAimByState(hand)

		if IsCursorMode then
			if side == 2 then
				local ironsightCursor = hand.ironsightCursor or 0
				paramsForAim = LerpParamsForAim(paramsForAimByState.Idle, paramsForAimByState.Ironsight, ironsightCursor, paramsForAim)
			else
				local otherHandIronsightCursor = otherhand.ironsightCursor or 0
				paramsForAim = LerpParamsForAim(paramsForAimByState.Idle, paramsForAimByState.IdleSecondaryHand, 1, paramsForAim)
				paramsForAim = LerpParamsForAim(paramsForAim, paramsForAimByState.OtherHandIronsight, otherHandIronsightCursor, paramsForAim)
			end
		else
			paramsForAim = paramsForAimByState.Idle
		end

		doAimHand(hand, otherhand, side, sign, paramsForAim)

		return duration and duration <= 0
	end

	local function _exit()
		hand.isfree = false

		return true
	end

	return _update, _exit, true
end

local function doMoveAndPoint(hand, side, sign, smooth, lpos, rotAimFun)
	local bodymat = _FFILocalFuncs[78](MotionBody)
	local sight = MyVR_GetViewMatrix() * bodymat
	local pos = sight.T + sight * lpos
	local hmat = _FFILocalFuncs[153](sight, "J", sign * math.pi / 2)
	hmat.T = pos

	if rotAimFun then
		sight = rotAimFun(sight)
	end

	local target = sight.T + sight.I * 4000
	local aim = (target - hmat.T):Normalize()
	hmat = _FFILocalFuncs[122](hmat, hmat.I:Clone(), aim)

	INPUT_ForceGrab(side)
	setHandForceLMat(hand, hmat, smooth)

	local dist = ((hmat * _FFILocalFuncs[159](bodymat)).T - hand.wantedL.T):Norm()

	return dist, aim
end

local function InverseDoMoveAndPoint(hand, side, sign)
	local bodymat = _FFILocalFuncs[78](MotionBody)
	local sight = MyVR_GetViewMatrix() * bodymat

	return (hand.wantedG.T - sight.T) * _FFILocalFuncs[159](sight)
end

local function getThrowCMD(side, button)
	local hand = Hands[side]
	local sign = side == 1 and -1 or 1

	local function _prep()
		local lpos = Vector4(sign * 15, 5, 30)

		local function rotAimFunc(sight)
			return _FFILocalFuncs[153](sight, "K", sign * math.pi / 2)
		end

		local dist = doMoveAndPoint(hand, side, sign, 0.9, lpos, rotAimFunc)
		hand.noLerp = true

		return (not button or not INPUT_IsButtonPressed(3, button)) and (ishandstate(hand, "HandFree") or dist < 5)
	end

	local function _action()
		local lpos = Vector4(sign * 15, -5, -50)
		local dist, aim = doMoveAndPoint(hand, side, sign, 0.5, lpos)
		local done = dist < 5
		hand.noLerp = true

		if done then
			hand.ForceAverageVelocity = sign * aim * 800 + _FFILocalFuncs[65](MotionBody)
		end

		return ishandstate(hand, "HandFree") or done
	end

	return _prep, _action
end

local function HandTween_ApplyKeys(subject, keyValueTweenResults, tween)
	if not subject then
		return
	end

	local initMatrix = subject.InitialLocalMatrix
	local position, rotation = nil
	local rotateT = keyValueTweenResults.RotateT

	if rotateT then
		local transfoMatrix = _FFILocalFuncs[125](rotateT)
		position = transfoMatrix * initMatrix.T
	end

	local rotateA = keyValueTweenResults.RotateA

	if rotateA then
		local transfoMatrix = _FFILocalFuncs[125](rotateA)
		rotation = transfoMatrix * initMatrix
	end

	local rotateTA = keyValueTweenResults.RotateTA

	if rotateTA then
		local transfoMatrix = _FFILocalFuncs[125](rotateTA)

		if rotation then
			rotation = transfoMatrix * rotation
		else
			rotation = transfoMatrix * initMatrix
		end

		if position then
			position = transfoMatrix * position
		else
			position = transfoMatrix * initMatrix.T
		end
	end

	local translate = keyValueTweenResults.Translate

	if translate then
		if position then
			position = position + translate
		else
			position = initMatrix.T + translate
		end
	end

	local mat = initMatrix

	if position or rotation then
		position = position or initMatrix.T
		rotation = rotation or initMatrix
		mat = _FFILocalFuncs[146](position, _FFILocalFuncs[127](rotation))
	end

	setHandForceLMat(subject.Hand, mat * internal_AimMatrix * _FFILocalFuncs[78](MotionBody), 0, 0)
end

local function HandTween_SymetryInstructions(tweenPlayer)
	if tweenPlayer.InstructionsList then
		for _, v in ipairs(tweenPlayer.InstructionsList) do
			if v.Key == "RotateT" or v.Key == "RotateA" or v.Key == "RotateTA" then
				v.Begin = Vector4(-v.Begin.x, v.Begin.y, -v.Begin.z, v.Begin.w)
				v.Change = Vector4(-v.Change.x, v.Change.y, -v.Change.z, v.Change.w)
			elseif v.Key == "Translate" then
				v.Begin = Vector4(-v.Begin.x, v.Begin.y, v.Begin.z, v.Begin.w)
				v.Change = Vector4(-v.Change.x, v.Change.y, v.Change.z, v.Change.w)
			end
		end
	elseif tweenPlayer.SubTweens then
		for _, v in ipairs(tweenPlayer.SubTweens) do
			HandTween_SymetryInstructions(v)
		end
	end
end

local function getReloadCMD(side)
	local hand = Hands[side]
	local tweenPlayer = nil

	local function _init()
		local bottomAngle = Vector4(0, 0, -1)
		local data = {
			Type = "Sequence",
			Tweens = {
				{
					Time = 200,
					Keys = {
						RotateA = {
							Vector4(),
							bottomAngle,
							{
								"EaseOutCubic"
							}
						}
					}
				},
				{
					Time = 200,
					Keys = {
						RotateA = {
							bottomAngle,
							Vector4(),
							{
								"EaseOutBack",
								5
							}
						}
					}
				}
			}
		}
		local subject = {
			Hand = hand,
			InitialLocalMatrix = GetStableHandMat(hand.side) * _FFILocalFuncs[159](internal_AimMatrix * _FFILocalFuncs[78](MotionBody))
		}
		tweenPlayer = NewTweenPlayer(data, subject, HandTween_ApplyKeys)

		if side == 1 then
			HandTween_SymetryInstructions(tweenPlayer)
		end

		tweenPlayer.Play()

		return true
	end

	local function _update()
		INPUT_ForceGrab(side)

		return tweenPlayer.Update(_CScript.S0920048163272665575829650234985703984())
	end

	return _init, _update
end

local function getJuggleCMD(side, reload)
	local hand = Hands[side]
	local otherhand = hand.otherHand
	local sign = side == 1 and -1 or 1
	local savedMass, juggleUp = nil
	local rotJ = 0
	local ignore = nil
	local prepLpos = Vector4(sign * 15, -20, -30)
	local prepRot = -math.pi / 16
	local prepSmoothRot = 0.9
	local prepMinDist = 20
	local actionLpos = Vector4(sign * 15, 5, -30)
	local actionRot = math.pi / 2
	local actionSmoothRot = 0.6

	if IsCursorMode then
		prepLpos = Vector4(sign * 25, -30, -30)
		prepRot = -math.pi / 8
		prepSmoothRot = 0.8
		prepMinDist = 5
		actionLpos = Vector4(sign * 25, -5, -30)
		actionRot = math.pi / 3
		actionSmoothRot = 0.7

		if reload then
			prepRot = -math.pi / 2
			prepSmoothRot = 0.95
			actionSmoothRot = 0.75
		end
	end

	local function _restoreMass()
		if savedMass then
			local mass, obj = table.unpack(savedMass)

			_EngineFuncs[195](obj, mass)
			AddObjectInHandCollision(otherhand, obj)
		end
	end

	local function _init()
		local lua = hand.objectGrabbed and hand.objectGrabbed.lua
		local params = lua and _EngineFuncs[357](lua, "ParamsForHandGrab")

		if lua and otherhand.objectGrabbed and otherhand.objectGrabbed.lua == lua then
			ignore = true
		end

		if ignore then
			return true
		end

		juggleUp = params and params.juggleUp

		if juggleUp then
			rotJ = -sign * math.pi / 8
		end

		local obj = hand.objectGrabbed and hand.objectGrabbed.col
		local isCol = obj and _CScript.S0562105453697151581281310234985703984251463252784819949(obj)

		if obj and not savedMass then
			savedMass = {
				_CScript.S0539084186795617733575830234985703(obj),
				obj
			}

			_EngineFuncs[195](obj, 0.0001)
			RemoveObjectFromHandCollision(otherhand, obj)
		end

		return true
	end

	local function _prep()
		if ignore then
			return true
		end

		local function rotAimFunc(sight)
			return _FFILocalFuncs[153](_FFILocalFuncs[153](sight, "K", sign * prepRot), "J", rotJ)
		end

		local dist = doMoveAndPoint(hand, side, sign, prepSmoothRot, prepLpos, rotAimFunc)
		hand.noLerp = true
		local obj = hand.objectGrabbed and hand.objectGrabbed.col
		local isCol = obj and _CScript.S0562105453697151581281310234985703984251463252784819949(obj)

		return isCol or ishandstate(hand, "HandFree") or dist < prepMinDist
	end

	local function _action()
		if ignore then
			return true
		end

		local function rotAimFunc(sight)
			return _FFILocalFuncs[153](_FFILocalFuncs[153](sight, "K", sign * actionRot), "J", rotJ)
		end

		local dist = doMoveAndPoint(hand, side, sign, actionSmoothRot, actionLpos, rotAimFunc)
		hand.noLerp = true
		local obj = hand.objectGrabbed and hand.objectGrabbed.col
		local isCol = obj and _CScript.S0562105453697151581281310234985703984251463252784819949(obj)
		local done = isCol or dist < 1

		if done then
			_restoreMass()

			hand.ForceAverageW = sign * hand.wantedG.K * (juggleUp and 2 or 10)
			hand.ForceAverageVelocity = sign * hand.wantedG.I * 30
		end

		return ishandstate(hand, "HandFree") or done
	end

	local function _exit()
		if ignore then
			return true
		end

		_restoreMass()

		return true
	end

	return _init, _prep, _action, _exit, true
end

local function doSlashCmd(hand, side, sign, smooth, lpos, rotK, dposFactor)
	local bodymat = _FFILocalFuncs[78](MotionBody)
	local sixAxis = IsCursorMode and AimMatrix or _FFILocalFuncs[152](_FFILocalFuncs[169]())
	sixAxis = sixAxis * bodymat
	local sight = MyVR_GetViewMatrix() * bodymat
	local pos = sight.T + sight * lpos + Vector4(sixAxis.J.x, sixAxis.J.y) * dposFactor
	local hmat = _FFILocalFuncs[153](sixAxis, "J", sign * math.pi / 2)

	_FFILocalFuncs[153](hmat, "K", sign * rotK)

	hmat.T = pos

	if IsPs4 and not this.IsBot then
		local lpadpos = _FFILocalFuncs[168]()
		hmat.T.z = _FFILocalFuncs[163](bodymat * lpadpos, hmat.T, 0.5).z
	end

	INPUT_ForceGrab(side)
	setHandForceLMat(hand, hmat, smooth)

	hand.noLerp = true
	hand.toShoot = 1

	return ((hmat * _FFILocalFuncs[159](bodymat)).T - hand.wantedL.T):Norm()
end

local function getSlashCMD(side)
	local hand = Hands[side]
	local sign = side == 1 and -1 or 1
	local wait = 100
	local lua = nil
	local swordenabled = false

	local function _prep()
		lua = hand.objectGrabbed and hand.objectGrabbed.lua
		local isready = true
		local lpos = isready and Vector4(sign * 10, 0, -30) or Vector4(sign * 0, -30, -50)
		local dist = doSlashCmd(hand, side, sign, 0.9, lpos, isready and math.pi / 4 or 0, 30)

		return not hand.triggerPressed and (ishandstate(hand, "HandFree") or dist < 5)
	end

	local function _action()
		if lua and not swordenabled then
			_EngineFuncs[384](lua, "SetInhibitShakeDetection", false)

			swordenabled = true
		end

		local lpos = Vector4(sign * -10, -30, -40)
		local dist = doSlashCmd(hand, side, sign, 0.7, lpos, -math.pi / 3, -30)
		local done = dist < 1

		if done then
			wait = wait - _CScript.S0920048163272665575829650234985703984()
			done = wait < 0
		end

		return ishandstate(hand, "HandFree") or done
	end

	local function _exit()
		if lua then
			_EngineFuncs[384](lua, "SetInhibitShakeDetection", true)
		end

		return true
	end

	return _prep, _action, _exit, true
end

local function getWaitCMD(side, frame, keepgrabbing)
	return function ()
		if keepgrabbing then
			INPUT_ForceGrab(side)
		end

		frame = frame - 1

		return frame < 0
	end
end

local function getTrigCMD(side, is2hand, aimDuration, trigDelay)
	local hand = Hands[side]
	local otherhand = hand.otherHand
	local remainingtime = trigDelay or 0
	local isTrigged = nil
	local _init, _update, _exit, _last = getAimCMD(side, is2hand, aimDuration)

	local function _trigUpdate()
		if not isTrigged then
			remainingtime = remainingtime - _CScript.S0920048163272665575829650234985703984()

			if remainingtime <= 0 and hand.objectGrabbed then
				if hand.objectGrabbed.is2ndGrab then
					local params = hand.objectGrabbed.lua and _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsFor2ndHandGrab")

					if otherhand and otherhand.objectGrabbed and params and not params.needToReload then
						otherhand.objectGrabbed.inputParams = otherhand.objectGrabbed.inputParams or {}
						otherhand.objectGrabbed.inputParams.ForceJustTrig = true
						isTrigged = true
					end
				else
					local params = hand.objectGrabbed.lua and _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsFor2ndHandGrab")

					if params then
						if params.isGrenade then
							DropObject(side)

							isTrigged = true
						else
							hand.objectGrabbed.inputParams = hand.objectGrabbed.inputParams or {}
							hand.objectGrabbed.inputParams.ForceJustTrig = true
							isTrigged = true
						end
					end
				end
			end
		end

		return _update()
	end

	return _init, _trigUpdate, _exit, _last
end

local function getShowWatchCMD(side)
	local hand = Hands[side]
	local otherHand = hand.otherHand
	local sign = side == 1 and -1 or 1
	local isWatchAvailable = WatchLua and _EngineFuncs[357](WatchLua, "IsAvailable")
	local waitDur = not isWatchAvailable and 500
	local paramsForAim = {
		SmoothRot = 0.8,
		sixAxisSensibility = 0.5,
		Lpos = Vector4(45, -15, 10),
		Rot = {
			I = -math.pi / 2,
			J = -math.pi / 4,
			K = math.pi / 2.1
		}
	}

	local function _init()
		if isWatchAvailable then
			SetBind(true, "InWatchMenu")
		end

		if WatchLua then
			_EngineFuncs[384](WatchLua, "SetCanBeOpened", true)
		end

		player.showWatch = true

		return true
	end

	local function _update()
		SetHandForcedGesture(side, "fist")

		local hmat = doAimHand(hand, otherHand, side, sign, paramsForAim)
		local bodymat = _FFILocalFuncs[78](MotionBody)
		local dist = ((hmat * _FFILocalFuncs[159](bodymat)).T - hand.wantedL.T):Norm()

		if waitDur and dist < 10 then
			waitDur = waitDur - _CScript.S0920048163272665575829650234985703984()

			if waitDur <= 0 then
				return true
			end
		end

		return dist < 1 and not ishandstate(otherHand, "HandFree")
	end

	local function _exit()
		if isWatchAvailable then
			SetBind(false, "InWatchMenu")
		end

		if WatchLua then
			_EngineFuncs[384](WatchLua, "SetCanBeOpened", false)
		end

		player.showWatch = false

		return true
	end

	return _init, _update, _exit, true
end

local function getHandSHowRadioCMD(side, radioLua)
	local hand = Hands[side]
	local otherHand = hand.otherHand
	local sign = side == 1 and -1 or 1
	local paramsForAim = {
		SmoothRot = 0.95,
		Lpos = Vector4(35, -20, 30)
	}
	local state = 0

	local function _update()
		if hand.triggerJustPressed then
			state = 0

			SetBind(true, "InRadioMenu")
			_EngineFuncs[384](radioLua, "SetCanBeOpen", true)
		elseif hand.triggerJustReleased then
			state = 1

			SetBind(false, "InRadioMenu")
			_EngineFuncs[384](radioLua, "SetCanBeOpen", false)
		end

		if state == 1 then
			INPUT_ForceGrab(side)
			doAimHand(hand, otherHand, side, sign, paramsForAim)
		else
			local lpos = Vector4(sign * 10, -30, -45)
			local bodymat = _FFILocalFuncs[78](MotionBody)
			local sight = MyVR_GetViewMatrix() * bodymat
			local rot = _FFILocalFuncs[126](bodymat.J, sight.J) * 0.5
			local sightT = sight.T:Clone()
			sight = sight * _FFILocalFuncs[125](rot)
			sight.T = sightT
			local pos = sight.T + sight * lpos
			local hmat = _FFILocalFuncs[153](sight, "J", sign * math.pi / 2)

			_FFILocalFuncs[153](hmat, "I", -math.pi / 2.2)

			hmat.T = pos

			setHandForceLMat(hand, hmat, 0.8)
		end

		INPUT_ForceGrab(side)

		return not ishandstate(otherHand, "HandFree")
	end

	local function _exit()
		if state == 0 then
			SetBind(false, "InRadioMenu")
			_EngineFuncs[384](radioLua, "SetCanBeOpen", false)
		end

		return true
	end

	return _update, _exit, true
end

local HandCmds = {
	{
		getGrabSlotUpCMD,
		1000
	},
	{
		getGrabSlotDownCMD,
		1000
	},
	{
		getGrabCurrentObjCMD,
		1000
	},
	[10] = {
		getDropCMD,
		1000
	},
	[4] = {
		getGrabHandleCMD,
		1000
	},
	[5] = {
		getPullHandleCMD
	},
	[7] = {
		getThrowCMD
	},
	[8] = {
		getJuggleCMD
	},
	[6] = {
		getSlashCMD
	},
	[9] = {
		getAimCMD
	},
	[11] = {
		getShowWatchCMD
	},
	[12] = {
		getHandFreeCMD
	},
	[13] = {
		getHandSHowRadioCMD
	},
	[14] = {
		getWaitCMD
	},
	[15] = {
		getTrigCMD
	},
	[16] = {
		getReloadCMD
	}
}
local HandCmdNames = {}

local function _getDbgHandCmdName(f, timeout)
	local i = 1

	repeat
		local n, v = debug.getlocal(2, i)

		if type(v) == "function" and v == f then
			return (timeout and "*" or "") .. n:lower():gsub("get(.-)cmd", "%1"):gsub("^%l", string.upper)
		end

		i = i + 1
	until not n
end

for cmdkey, handCmd in pairs(HandCmds) do
	HandCmdNames[cmdkey] = _getDbgHandCmdName(table.unpack(handCmd))
end

local function _initDbgHandCmd(side, cmd, step, isexit)
	local suffix = step and (isexit and "_Exit" or "_Step#" .. step) or ""
	cmd.name = HandCmdNames[cmd.key] .. suffix
	cmd.side = (side == 1 and "##C00Fleft" or "##C0F0right") .. "##CFFF"
end

local function _concatDbgHandCmdNames(cmds)
	local names = {}

	for i, cmd in ipairs(cmds) do
		names[i] = cmd.name
	end

	return table.concat(names, ", ")
end

local function _dbgHandCmd(txt, cmd)
	if cmd then
		if cmd.name then
			_EngineFuncs[349](_CScript.S09170199977691478543139802349857039842() .. " CMD " .. cmd.side .. " : " .. txt .. " - " .. cmd.name)
		elseif #cmd > 0 then
			_EngineFuncs[349](_CScript.S09170199977691478543139802349857039842() .. " CMD " .. cmd[1].side .. " : " .. txt .. " - " .. _concatDbgHandCmdNames(cmd))
		end
	end
end

local function getTimeoutWrapOf(f, timeout)
	local start = nil

	return function ()
		start = start or _CScript.S09231836102136961342571202349857039()

		if _CScript.S09231836102136961342571202349857039() - start <= timeout then
			return f()
		end

		return true
	end
end

local function createAndQHandCmds(side, cmds, cmdkey, ...)
	local getCmdFuncs, timeout = table.unpack(HandCmds[cmdkey])
	local funcs = table.pack(getCmdFuncs(side, ...))
	local hazexit = funcs[#funcs] == true and table.remove(funcs)

	for i, f in ipairs(funcs) do
		local cmdf = timeout and getTimeoutWrapOf(f, timeout) or f
		local isexit = hazexit and i == #funcs
		local toexit = hazexit and not isexit and #funcs - i
		local cmd = {
			key = cmdkey,
			f = cmdf,
			toexit = toexit,
			isexit = isexit
		}

		table.insert(cmds, cmd)
		_initDbgHandCmd(side, cmd, #funcs > 1 and i, isexit)
		_dbgHandCmd("Queue", cmd)
	end
end

local HandCmdQ = {
	{},
	{}
}

function QHandCmd(side, cmdkey, doQ, ...)
	if not doQ then
		local Q = HandCmdQ[side]
		local cmd = Q[1]
		local exitcmd = cmd and cmd.toexit and Q[1 + cmd.toexit]

		_dbgHandCmd("Remove", Q)

		HandCmdQ[side] = exitcmd and {
			exitcmd
		} or {}

		_dbgHandCmd("Queue", HandCmdQ[side])
	end

	createAndQHandCmds(side, HandCmdQ[side], cmdkey, ...)
end

function QHandCmds(side, ...)
	for i, cmdkey in pairs({
		...
	}) do
		local params = nil

		if type(cmdkey) == "table" then
			params = cmdkey
			cmdkey = table.remove(cmdkey, 1)
		end

		if params then
			QHandCmd(side, cmdkey, i > 1, table.unpack(params))
		else
			QHandCmd(side, cmdkey, i > 1)
		end
	end
end

function isHandCmd(side, ...)
	local Q = HandCmdQ[side]
	local curkey = #Q > 0 and Q[1].key

	if curkey and not Q[1].isexit then
		for _, searchkey in pairs({
			...
		}) do
			if searchkey == curkey then
				return true
			end
		end
	end
end

function isQHandCmd(side, ...)
	local Q = HandCmdQ[side]

	for _, v in ipairs(Q) do
		local curkey = v.key

		if curkey and not v.isexit then
			for _, searchkey in pairs({
				...
			}) do
				if searchkey == curkey then
					return true
				end
			end
		end
	end
end

function isHandCmdLoop(side)
	return isHandCmd(side, 9, 12)
end

function showCurCmd(side)
	local Q = HandCmdQ[side]
	local cmd = #Q > 0 and Q[1]

	if cmd then
		_dbgHandCmd("Current", cmd)
	end
end

function updateHandCmds(side)
	repeat
		local Q = HandCmdQ[side]
		local cmd = Q[1]
		local done = cmd and cmd.f()

		if done then
			table.remove(Q, 1)
		end

		if #Q == 0 then
			QHandCmd(side, 12)
		end
	until not done
end

function updateBothHandCmds()
	_CScript.S07370095462542705278295602349857("updatePadCmd")
	updateHandCmds(1)
	updateHandCmds(2)

	if AimCMD_QueryFunc then
		AimCMD_QueryFunc()
	end

	AimCMD_QueryFunc = nil

	_CScript.S0739085425373811416208320234985()
end

local NeedReinitAimFrame = {}
local ForceNoTrigFrame = {}

local function updatePadControlSide(side, shoulderbutton, inWatch, inArmory)
	local hand = Hands[side]
	local otherHand = hand.otherHand
	local otherside = otherHand.side
	local forceShoulder = nil

	if hand.currentObjectTograb and hand.currentObjectTograb.forceInHand then
		if hand.currentObjectTograb.isequip then
			forceShoulder = true
		else
			hand.triggerJustPressed = true
		end
	end

	if hand.triggerPressed and hand.objectGrabbed and hand.objectGrabbed.is2ndGrab then
		local params = _EngineFuncs[357](otherHand.objectGrabbed.lua, "ParamsFor2ndHandGrab")

		if params and params.pull then
			if hand.triggerJustPressed and not otherHand.triggerJustPressed then
				INPUT_ForceJustTrig(otherside)
			end
		else
			INPUT_ForceTrig(otherside)
		end
	end

	if isHandCmd(side, 8, 7) then
		INPUT_ForceNoTrig(side)

		ForceNoTrigFrame[side] = _CScript.S09170199977691478543139802349857039842()
	end

	if ForceNoTrigFrame[side] and ForceNoTrigFrame[side] == _CScript.S09170199977691478543139802349857039842() - 3 then
		hand.triggerJustPressed = false
	end

	local reinitAimFrame = NeedReinitAimFrame[side]

	if NeedReinitAimFrame[side] == _CScript.S09170199977691478543139802349857039842() then
		if isHandCmd(side, 9) then
			QHandCmd(side, 9)
		end

		NeedReinitAimFrame[side] = false
	end

	if ishandstate(hand, "ObjectGrabbed") then
		local acc = _FFILocalFuncs[166]()

		if math.abs(acc.y) > 0.5 then
			local sixAxisUp = (_FFILocalFuncs[152](_FFILocalFuncs[169]()) * _FFILocalFuncs[78](MotionBody)).J
			acc.y = acc.y * (sixAxisUp.z > 0 and 1 or -1)

			if (acc.y > 2 or acc.y < -0.5) and isMotionInSlot(hand.objectGrabbed.col) and not hand.sameObjectInReach then
				local params = _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsForShakeCmd")

				if params and params.shake then
					QHandCmds(side, {
						8
					}, 10, {
						12,
						300
					}, 2, 9)
				end
			end
		end
	end

	local doNotGrabDownSlot = not isObjInSlot(side == 1 and 2 or 1)
	local objInOtherHand = ishandstate(otherHand, "ObjectGrabbed") and otherHand.objectGrabbed

	if objInOtherHand and isMotionInSlot(objInOtherHand.col) then
		local params = _EngineFuncs[357](objInOtherHand.lua, "ParamsForHandGrab")

		if params and params.waitFor2ndHand and not hand.grabHandleDone then
			doNotGrabDownSlot = true
		end
	end

	if hand.isfree and not isHandCmd(otherside, 8, 7) and isHandCmd(side, 12) and ishandstate(otherHand, "ObjectGrabbed") and (not hand.grabHandleDone or otherHand.triggerPos > 0.5) then
		local params = _EngineFuncs[357](otherHand.objectGrabbed.lua, "ParamsFor2ndHandGrab")

		if params then
			if params.pull or params.grabhandle then
				QHandCmds(side, 4, {
					9,
					true
				})
				QHandCmds(otherside, {
					9,
					true
				})
			elseif params.obj then
				QHandCmds(side, {
					4,
					params.obj
				}, {
					9,
					true
				})
				QHandCmds(otherside, {
					9,
					true
				})
			end
		end
	end

	if hand.triggerJustPressed then
		if ishandstate(hand, "HandFree") and hand.isfree then
			local objInReach = hand.objectToGrabInReach and hand.objectToGrabInReach.col

			if objInReach and not isMotionInSlot(objInReach) then
				local lua = hand.objectToGrabInReach.lua
				local params = _EngineFuncs[357](lua, "ParamsForHandGrab")
				local cmd = params and params.isMenu and {
					13,
					lua
				} or 9

				QHandCmds(side, 3, cmd)
			elseif not isHandCmd(side, 2, 3) and not isHandCmd(otherside, 8, 7) and not inArmory and not doNotGrabDownSlot then
				QHandCmds(side, 8, 10, 2, 9)
			end
		else
			if not isHandCmd(side, 8, 10, 12, 2) then
				local params = ishandstate(hand, "ObjectGrabbed") and _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsForShakeCmd")

				if params and params.shake then
					QHandCmds(side, {
						8
					}, 10, {
						12,
						300
					}, 2, 9)
				end
			end

			if not isHandCmd(side, 5) then
				local params = hand.objectGrabbed and hand.objectGrabbed.is2ndGrab and ishandstate(otherHand, "ObjectGrabbed") and _EngineFuncs[357](otherHand.objectGrabbed.lua, "ParamsFor2ndHandGrab")

				if params and params.pull and not hand.disable2ndHandConstraint then
					QHandCmds(side, 5, {
						9,
						true
					})
				end
			end

			if not isHandCmd(otherside, 5) then
				local params = otherHand.objectGrabbed and otherHand.objectGrabbed.is2ndGrab and ishandstate(hand, "ObjectGrabbed") and _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsFor2ndHandGrab")

				if params and params.pull and not otherHand.disable2ndHandConstraint then
					QHandCmds(otherside, 5, {
						9,
						true
					})
				end
			end

			local params = hand.objectGrabbed and _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsFor2ndHandGrab")

			if params and params.isGrenade then
				QHandCmds(side, {
					10,
					true
				})

				NeedReinitAimFrame[otherside] = _CScript.S09170199977691478543139802349857039842() + 1
			end

			if params and params.mainHandReleaseObj and ishandstate(otherHand, "ObjectGrabbed") then
				QHandCmds(otherside, {
					10,
					true
				})

				NeedReinitAimFrame[side] = _CScript.S09170199977691478543139802349857039842() + 1
			end

			local trigParam = ishandstate(hand, "ObjectGrabbed") and _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsForTriggerCmd")

			if trigParam and trigParam.slash then
				QHandCmds(side, 6, 9)
			end
		end
	elseif not inWatch and (INPUT_IsButtonJustPressed(3, shoulderbutton) or forceShoulder) then
		if ishandstate(hand, "HandFree") or isHandCmd(side, 10, 8) then
			if not inArmory and isObjInSlot(side == 1 and 4 or 3) then
				QHandCmds(side, 8, 10, 1, 9)
			end
		else
			local curObjInHand = ishandstate(hand, "ObjectGrabbed") and hand.objectGrabbed.col
			local isInSlot = curObjInHand and isMotionInSlot(curObjInHand)
			local lua = hand.objectGrabbed and hand.objectGrabbed.lua
			local params = lua and _EngineFuncs[357](lua, "ParamsFor2ndHandGrab")
			local isGrenade = params and params.isGrenade

			if isInSlot or isGrenade then
				if hand.sameObjectInReach then
					QHandCmd(side, 10)
				else
					if ishandstate(otherHand, "ObjectGrabbed") and otherHand.sameObjectInReach then
						QHandCmd(otherside, 10)
					end

					QHandCmds(side, {
						8
					}, 10)
				end
			elseif not inArmory then
				if ishandstate(otherHand, "ObjectGrabbed") and otherHand.sameObjectInReach then
					QHandCmd(otherside, 10)
				end

				QHandCmds(side, {
					7,
					shoulderbutton
				}, 10)
			else
				QHandCmd(side, 10)
			end

			if otherHand.sameObjectInReach then
				QHandCmd(otherside, 10)
			end

			if isHandCmd(otherside, 9) then
				QHandCmd(otherside, 9)
			end
		end
	end
end

function updatePadControl()
	if not player.hasHandControl then
		return
	end

	if _CScript.S03480507761163385607547702349857039842(32) then
		_CScript.S035609742030007657833374023498570398425146325()
	end

	R3pressBegun = INPUT_IsButtonJustPressed(3, 128) and _CScript.S09231836102136961342571202349857039() or INPUT_IsButtonPressed(3, 128) and R3pressBegun
	local isR3pressed = R3pressBegun and _CScript.S09231836102136961342571202349857039() - R3pressBegun > 200

	if isR3pressed then
		R3pressBegun = nil
	end

	if player.inMenu or INPUT_IsButtonJustPressed(3, _CScript.S0333145725008355098001950234985703984251463()) then
		ToggleWatch(true)
	elseif INPUT_IsButtonJustPressed(3, 32) then
		ToggleWatch()
	else
		local inWatch = isHandCmd(1, 11) or isHandCmd(2, 11)
		local inArmory = IsInArmory()

		if isR3pressed then
			local handR = Hands[2]
			local handL = Hands[1]
			local objR = handR.objectGrabbed
			local objL = handL.objectGrabbed
			local slotL = objL and isMotionInSlot(objL.col)
			local slotR = objR and isMotionInSlot(objR.col)

			if not objR or not {
				8,
				10,
				{
					12,
					800,
					true
				}
			} then
				local cmdRbeg = {
					{
						12,
						800,
						true
					}
				}
			end

			local cmdR = objL and not handL.sameObjectInReach and {
				{
					slotL and (isSlotUp(slotL) and 1 or 2) or 3,
					objL.col
				},
				9
			} or {}

			if not objL or not {
				8,
				10,
				{
					12,
					800,
					true
				}
			} then
				local cmdLbeg = {
					{
						12,
						800,
						true
					}
				}
			end

			local cmdL = objR and not handR.sameObjectInReach and {
				{
					slotR and (isSlotUp(slotR) and 1 or 2) or 3,
					objR.col
				},
				9
			} or {}

			QHandCmds(1, table.unpack(AppendTable(cmdLbeg, cmdL)))
			QHandCmds(2, table.unpack(AppendTable(cmdRbeg, cmdR)))
		elseif IsCursorMode then
			updateCursorControlSide(1, inWatch, inArmory)
			updateCursorControlSide(2, inWatch, inArmory)
		else
			updatePadControlSide(1, 256, inWatch, inArmory)
			updatePadControlSide(2, 512, inWatch, inArmory)
		end
	end

	if not this.IsBot then
		updateHandpointing(1)
		updateHandpointing(2)
	end
end

function ToggleWatch(forceClose)
	if INPUT_IsNoVR() then
		return
	end

	local lefthanded = _EngineFuncs[352](LUA_ManSave, LeftHanded_Cache)
	local side = lefthanded and 2 or 1

	if isHandCmd(side, 11) then
		QHandCmd(side, 12)
	elseif not forceClose then
		QHandCmds(side, 10, 11)
		QHandCmd(side == 2 and 1 or 2, 10)
	end
end

local fingerBags = {
	_CScript.S0425050575272361228949370234985703984251463("handPointingL.BAG"),
	_CScript.S0425050575272361228949370234985703984251463("handPointingR.BAG")
}

function updateHandpointing(side)
	if isHandCmd(side, 12) and player.teleportFrame ~= _CScript.S09170199977691478543139802349857039842() - 1 then
		local handBoneMat = _CScript.S002917129185647812613225023498570(fingerBags[side]) > 0 and _EngineFuncs[389](fingerBags[side], 0)

		if handBoneMat then
			local hand = Hands[side]
			local hmat = hand.sceneToMotion * handBoneMat

			if side == 1 then
				hmat = mirrorLeftRight(hmat)
			end

			setHandForceLMat(hand, hmat, 0.8)
			SetHandForcedGesture(side, "point")
		end
	end
end

function EaseInOutSine(t, b, c, d)
	return -c / 2 * (math.cos(math.pi * t / d) - 1) + b
end

function EaseInOutCubic(t, b, c, d)
	t = t / d * 2

	if t < 1 then
		return c / 2 * t * t * t + b
	end

	t = t - 2

	return c / 2 * (t * t * t + 2) + b
end

function IsDualWeaponAllowed(luaA, luaB)
	local paramForAimA = luaA and _EngineFuncs[357](luaA, "ParamsForAim")
	local paramForAimB = luaB and _EngineFuncs[357](luaB, "ParamsForAim")

	if paramForAimA and not paramForAimA.Idle.NoDual and paramForAimB and not paramForAimB.Idle.NoDual then
		return true
	end

	return false
end

function updateCursorControlSide(side, inWatch, inArmory)
	local hand = Hands[side]
	local otherHand = Hands[side].otherHand
	local otherside = otherHand.side
	local targetIronsightCursor = 0
	local targetShootCursor = 0
	local targetDisengagedCursor = 0
	local paramsForGrab, paramsFor2ndGrab, paramsForAim, canIronsight = nil

	if hand.objectGrabbed and hand.objectGrabbed.lua then
		paramsForGrab = _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsForHandGrab")
		paramsFor2ndGrab = _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsFor2ndHandGrab")
		paramsForAim = _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsForAim")

		if side == 2 then
			if otherHand.objectGrabbed and paramsFor2ndGrab then
				if hand.ironsightJustPressed then
					QHandCmds(otherside, 8, 10, 12)
				elseif hand.triggerJustPressed and paramsFor2ndGrab.pull and paramsFor2ndGrab.needToReload and not paramsFor2ndGrab.isCharging then
					QHandCmds(otherside, 8, 10, 12)
				elseif hand.triggerJustPressed and paramsFor2ndGrab.obj then
					QHandCmds(otherside, 10, {
						4,
						paramsFor2ndGrab.obj
					}, {
						15,
						true,
						300,
						175
					}, 10, 12)
					QHandCmds(side, {
						9,
						true,
						300
					}, {
						9,
						false
					})
				end
			end

			if paramsFor2ndGrab then
				if otherHand.isfree and not isHandCmd(side, 8, 7) and isHandCmd(otherside, 12) then
					if paramsFor2ndGrab.grabhandle then
						if not isQHandCmd(otherside, 4) and hand.ironsightPressed then
							QHandCmds(otherside, 4, {
								9,
								true
							})
							QHandCmds(side, {
								9,
								true
							})
						end
					elseif paramsFor2ndGrab.pull then
						if not isQHandCmd(otherside, 4, 5, 15) then
							if hand.ironsightPressed then
								QHandCmds(otherside, 4, {
									9,
									true
								})
								QHandCmds(side, {
									9,
									true
								})
							elseif paramsFor2ndGrab.needToReload and not paramsFor2ndGrab.isCharging then
								QHandCmds(otherside, 4, {
									14,
									1
								}, 5, {
									9,
									true,
									100
								}, 10, 12)
								QHandCmds(side, {
									9,
									true,
									paramsFor2ndGrab.reloadDuration + 100
								}, {
									9,
									false
								})
							end
						end
					elseif paramsFor2ndGrab.obj and not isQHandCmd(otherside, 4, 15) then
						if hand.ironsightPressed then
							QHandCmds(otherside, {
								4,
								paramsFor2ndGrab.obj
							}, {
								9,
								true
							})
							QHandCmds(side, {
								9,
								true
							})
						elseif hand.triggerJustPressed then
							QHandCmds(otherside, {
								4,
								paramsFor2ndGrab.obj
							}, {
								15,
								true,
								300,
								175
							}, 10, 12)
							QHandCmds(side, {
								9,
								true,
								300
							}, {
								9,
								false
							})
						elseif hand.isAiming2Hands and isHandCmd(otherside, 12) then
							QHandCmds(side, {
								9,
								false
							})
						end
					end
				elseif otherHand.objectGrabbed and otherHand.objectGrabbed.lua then
					local params2ndOtherHand = _EngineFuncs[357](otherHand.objectGrabbed.lua, "ParamsFor2ndHandGrab")

					if params2ndOtherHand then
						if otherHand.objectGrabbed.is2ndGrab and params2ndOtherHand.grabhandle then
							if not hand.ironsightPressed and not isHandCmd(otherside, 10) then
								QHandCmds(otherside, 10, 12)
								QHandCmds(side, {
									9,
									false
								})
							end

							canIronsight = true
						elseif otherHand.objectGrabbed.is2ndGrab and params2ndOtherHand.pull then
							if not isQHandCmd(otherside, 4, 5, 10) then
								if not hand.ironsightPressed then
									QHandCmds(otherside, 10, 12)
									QHandCmds(side, {
										9,
										false
									})
								elseif paramsFor2ndGrab.needToReload and not paramsFor2ndGrab.isCharging then
									QHandCmds(otherside, 5, {
										9,
										true
									})
								end
							end

							canIronsight = true
						elseif params2ndOtherHand.isGrenade then
							if not hand.ironsightPressed and not isQHandCmd(otherside, 15, 10) then
								QHandCmds(otherside, 10, 12)
								QHandCmds(side, {
									9,
									false
								})
							end

							canIronsight = true
						end
					end
				end

				canIronsight = canIronsight or isHandCmd(otherside, 4)
			elseif paramsForGrab and paramsForAim and paramsForAim.Ironsight then
				canIronsight = true
			end

			if otherHand.objectGrabbed and (otherHand.objectGrabbed.lua == Slots[2].objectLua or otherHand.objectGrabbed.lua == Slots[1].objectLua) and (not otherHand.disengagedCursor or otherHand.disengagedCursor < 0.1) then
				otherHand.objectGrabbed.inputParams = hand.objectGrabbed.inputParams or {}
				otherHand.objectGrabbed.inputParams.IgnoreTrigger = true
				otherHand.objectGrabbed.inputParams.ForceJustTrig = hand.triggerJustPressed
				otherHand.objectGrabbed.inputParams.ForceTrig = hand.triggerPressed
			end
		elseif side == 1 and hand.objectGrabbed then
			if paramsForAim and paramsForAim.Idle.NoDual then
				targetDisengagedCursor = 1
			end

			if otherHand.objectGrabbed then
				local paramsForAimOtherHand = _EngineFuncs[357](otherHand.objectGrabbed.lua, "ParamsForAim")

				if paramsForAimOtherHand and paramsForAimOtherHand.Idle.NoDual then
					targetDisengagedCursor = 1
				end
			end

			if hand.objectGrabbed.lua == Slots[4].objectLua or hand.objectGrabbed.lua == Slots[3].objectLua then
				hand.objectGrabbed.inputParams = hand.objectGrabbed.inputParams or {}
				hand.objectGrabbed.inputParams.IgnoreTrigger = true
				hand.objectGrabbed.inputParams.ForceJustTrig = hand.triggerGadgetJustPressed
				hand.objectGrabbed.inputParams.ForceTrig = hand.triggerGadgetPressed

				if not hand.triggerGadgetPressed and player.IronsightCursor < 0.9 then
					_EngineFuncs[384](hand.objectGrabbed.lua, "EQUIPMENT_ShowUseHelper")
				end
			end
		end

		if paramsForGrab or paramsFor2ndGrab then
			if paramsForGrab and paramsForGrab.shieldEquipped then
				if paramsForGrab.isUnfolded and hand.triggerGadgetPressed and not otherHand.triggerPressed and not otherHand.ironsightPressed then
					local paramsForGrabOtherHand = otherHand.objectGrabbed and (_EngineFuncs[357](otherHand.objectGrabbed.lua, "ParamsForHandGrab") or _EngineFuncs[357](otherHand.objectGrabbed.lua, "ParamsFor2ndHandGrab"))

					if not paramsForGrabOtherHand or not paramsForGrabOtherHand.PushShield then
						targetShootCursor = 1
					end
				end
			elseif canIronsight and hand.ironsightPressed then
				targetIronsightCursor = 1
			end
		end
	end

	hand.ironsightCursor = DampIIR(hand.ironsightCursor or 0, targetIronsightCursor, 0.03, _CScript.S0920048163272665575829650234985703984() * 0.001)
	hand.shootCursor = DampIIR(hand.shootCursor or 0, targetShootCursor, 0.025, _CScript.S0920048163272665575829650234985703984() * 0.001)
	hand.disengagedCursor = DampIIR(hand.disengagedCursor or 0, targetDisengagedCursor, 0.03, _CScript.S0920048163272665575829650234985703984() * 0.001)
	hand.aim2HandsCursor = DampIIR(hand.aim2HandsCursor or 0, hand.isAiming2Hands and 1 or 0, 0.03, _CScript.S0920048163272665575829650234985703984() * 0.001)

	if side == 2 then
		local targetGlobalFOV = paramsForAim and paramsForAim.Ironsight and paramsForAim.Ironsight.GlobalFOV or 75
		player.GlobalFOV = DampIIR(player.GlobalFOV or 75, 75 + EaseInOutSine(hand.ironsightCursor, 0, 1, 1) * (targetGlobalFOV - 75), 0.05, _CScript.S0920048163272665575829650234985703984() * 0.001)
		player.IronsightCursor = hand.ironsightCursor

		if IsMasterPlayer() then
			_EngineFuncs[384](RENDERLOOP, "SetGlobalFOV", player.GlobalFOV)
		end
	end

	local allowGrabWithNotFreeHand = true
	local allowGrabSlot = not inWatch and not inArmory
	local inputGrab = INPUT_IsButtonJustPressed(3, 1048576) and side == 2 or hand.currentObjectTograb and hand.currentObjectTograb.requestInHand
	local inputAutoReload = true
	local inputGrabSlotWeapon = (hand.triggerJustPressed or hand.ironsightPressed) and allowGrabSlot and not player.showWatch and side == 2
	local inputDropThrow = INPUT_IsButtonJustPressed(3, 1048576) and hand.objectGrabbed and hand.objectGrabbed.col and not isMotionInSlot(hand.objectGrabbed.col)
	local inputProjectileDrop = otherHand.triggerJustPressed
	local inputTriggerCmd = side == 1 and hand.triggerGadgetJustPressed or side == 2 and hand.triggerJustPressed

	if side == 2 and hand.isfree and not otherHand.triggerPressed and not isHandCmd(otherside, 11) and otherHand.objectGrabbed and (otherHand.objectGrabbed.lua == Slots[1].objectLua or otherHand.objectGrabbed.lua == Slots[2].objectLua) then
		QHandCmds(otherside, 10, 9)
		QHandCmds(side, {
			14,
			1
		}, {
			3,
			otherHand.objectGrabbed.col
		}, 9)
	end

	local isHandFree = ishandstate(hand, "HandFree") and hand.isfree
	local isHandFreeOrDropping = ishandstate(hand, "HandFree") or isHandCmd(side, 10, 8)

	if inputGrab and (isHandFree or allowGrabWithNotFreeHand) then
		local objToGrabCol, objToGrabLua = nil

		if hand.currentObjectTograb and hand.currentObjectTograb.requestInHand then
			objToGrabCol = hand.currentObjectTograb.col
			objToGrabLua = hand.currentObjectTograb.lua
		elseif hand.objectToGrabInReach then
			objToGrabCol = hand.objectToGrabInReach.col
			objToGrabLua = hand.objectToGrabInReach.lua
		end

		if objToGrabCol then
			local params = _EngineFuncs[357](objToGrabLua, "ParamsForHandGrab")
			local cmd = params and params.isMenu and {
				13,
				objToGrabLua
			} or 9

			if isHandFree then
				QHandCmds(side, {
					3,
					objToGrabCol
				}, cmd)
			else
				QHandCmds(side, 10, {
					3,
					objToGrabCol
				}, cmd)
			end

			if hand.objectGrabbed and (not otherHand.objectGrabbed or otherHand.objectGrabbed.lua ~= Slots[3].objectLua and otherHand.objectGrabbed.lua ~= Slots[4].objectLua) then
				if IsDualWeaponAllowed(objToGrabLua, hand.objectGrabbed.lua) then
					QHandCmds(otherside, {
						14,
						1
					}, {
						3,
						hand.objectGrabbed.col
					}, 9)
				else
					QHandCmds(otherside, 10, 12)
				end
			end

			inputDropThrow = false
			inputGrabSlotWeapon = false
		end
	end

	if inputGrabSlotWeapon and isHandFree and not isHandCmd(side, 2, 3, 1) then
		local slot = side == 1 and 2 or 1

		if Slots[slot].objectLua and (not Hands[otherside].objectGrabbed or Hands[otherside].objectGrabbed.lua ~= Slots[slot].objectLua) then
			if not isHandCmd(otherside, 8, 7) then
				local obj = Slots[slot].motionId

				QHandCmds(side, 8, 10, {
					2,
					obj
				}, 9)
			end

			inputDropThrow = false
		else
			if side == 1 then
				slot = 1
			else
				slot = 2
			end

			if Slots[slot].objectLua and (not Hands[otherside].objectGrabbed or Hands[otherside].objectGrabbed.lua ~= Slots[slot].objectLua) then
				if not isHandCmd(otherside, 8, 7) then
					local obj = Slots[slot].motionId

					QHandCmds(side, 8, 10, {
						2,
						obj
					}, 9)
				end

				inputDropThrow = false
			elseif Slots[4].objectLua and Slots[3].objectLua and _EngineFuncs[357](Slots[4].objectLua, "ParamsForTriggerCmd") and _EngineFuncs[357](Slots[3].objectLua, "ParamsForTriggerCmd") then
				if side == 1 then
					slot = 4
				else
					slot = 3
				end

				if Slots[slot].objectLua and (not Hands[otherside].objectGrabbed or Hands[otherside].objectGrabbed.lua ~= Slots[slot].objectLua) then
					if not isHandCmd(otherside, 8, 7) then
						local obj = Slots[slot].motionId

						QHandCmds(side, 8, 10, {
							1,
							obj
						}, 9)
					end

					inputDropThrow = false
				else
					if side == 1 then
						slot = 3
					else
						slot = 4
					end

					if Slots[slot].objectLua and (not Hands[otherside].objectGrabbed or Hands[otherside].objectGrabbed.lua ~= Slots[slot].objectLua) then
						if not isHandCmd(otherside, 8, 7) then
							local obj = Slots[slot].motionId

							QHandCmds(side, 8, 10, {
								1,
								obj
							}, 9)
						end

						inputDropThrow = false
					end
				end
			end
		end
	end

	if inputAutoReload and not isHandCmd(side, 8, 10, 12, 2, 16) then
		local params = ishandstate(hand, "ObjectGrabbed") and _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsForShakeCmd")

		if params and params.shake then
			QHandCmds(side, {
				16
			}, 9)
		end
	end

	if inputProjectileDrop and paramsFor2ndGrab and paramsFor2ndGrab.isGrenade and isHandCmd(side, 9) then
		QHandCmds(side, {
			10,
			true
		})

		NeedReinitAimFrame[otherside] = _CScript.S09170199977691478543139802349857039842() + 1
	end

	if inputTriggerCmd then
		local trigParam = ishandstate(hand, "ObjectGrabbed") and _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsForTriggerCmd")

		if trigParam and trigParam.slash then
			QHandCmds(side, 6, 9)
		end
	end

	if inputDropThrow and not isHandFreeOrDropping then
		local curObjInHand = ishandstate(hand, "ObjectGrabbed") and hand.objectGrabbed.col
		local isInSlot = curObjInHand and isMotionInSlot(curObjInHand)
		local isGrenade = paramsFor2ndGrab and paramsFor2ndGrab.isGrenade

		if isInSlot or isGrenade then
			if hand.sameObjectInReach then
				QHandCmd(side, 10)
			else
				if ishandstate(otherHand, "ObjectGrabbed") and otherHand.sameObjectInReach then
					QHandCmd(otherside, 10)
				end

				QHandCmds(side, {
					8
				}, 10)
			end
		elseif not inArmory then
			if ishandstate(otherHand, "ObjectGrabbed") and otherHand.sameObjectInReach then
				QHandCmd(otherside, 10)
			end

			QHandCmds(side, {
				7,
				shoulderbutton
			}, 10)
		else
			QHandCmd(side, 10)
		end

		if otherHand.sameObjectInReach then
			QHandCmd(otherside, 10)
		end

		if isHandCmd(otherside, 9) then
			QHandCmd(otherside, 9)
		end
	end

	if not hand.triggerJustPressed and allowGrabSlot then
		if side == 2 then
			local inputLeftWeapon = INPUT_IsButtonJustPressed(3, 65536)
			local inputRightWeapon = INPUT_IsButtonJustPressed(3, 131072)
			local inputSwitchDualWeapon = INPUT_IsButtonJustPressed(3, 16777216)
			local inputSwitchSingleWeapon = INPUT_IsButtonJustPressed(3, 8388608)
			local inputNextWeapon = INPUT_IsButtonJustPressed(3, 4194304)
			local inputPrevWeapon = INPUT_IsButtonJustPressed(3, 2097152)

			if (inputNextWeapon or inputPrevWeapon) and inputNextWeapon ~= inputPrevWeapon then
				local currentInput = nil
				local leftHandObjectLua = Hands[1].objectGrabbed and Hands[1].objectGrabbed.lua
				local rightHandObjectLua = Hands[2].objectGrabbed and Hands[2].objectGrabbed.lua

				if rightHandObjectLua and leftHandObjectLua and (rightHandObjectLua == Slots[1].objectLua and leftHandObjectLua == Slots[2].objectLua or rightHandObjectLua == Slots[2].objectLua and leftHandObjectLua == Slots[1].objectLua) then
					currentInput = 16777216
				elseif rightHandObjectLua and rightHandObjectLua == Slots[1].objectLua then
					currentInput = 131072
				elseif rightHandObjectLua and rightHandObjectLua == Slots[2].objectLua then
					currentInput = 65536
				end

				local orderedInputs = {
					131072,
					65536,
					16777216
				}
				local inputIndex = 0

				for i, v in ipairs(orderedInputs) do
					if currentInput == v then
						inputIndex = i

						break
					end
				end

				local nextInputsCount = inputIndex == 0 and #orderedInputs or #orderedInputs - 1
				local sign = inputNextWeapon and 1 or -1

				for i = 1, nextInputsCount do
					local nextInput = orderedInputs[(inputIndex + i * sign - 1) % #orderedInputs + 1]

					if nextInput == 131072 and Slots[1].objectLua then
						inputRightWeapon = true

						break
					elseif nextInput == 65536 and Slots[2].objectLua then
						inputLeftWeapon = true

						break
					elseif nextInput == 16777216 and (Slots[2].objectLua or Slots[1].objectLua) then
						inputSwitchDualWeapon = true

						break
					end
				end
			end

			if inputLeftWeapon then
				local testSlot = 2

				if Slots[testSlot].objectLua then
					if otherHand.objectGrabbed and (otherHand.objectGrabbed.lua == Slots[testSlot].objectLua or otherHand.objectGrabbed.lua == Slots[1].objectLua) then
						QHandCmds(otherside, 10)
					end

					if not hand.objectGrabbed or Slots[testSlot].objectLua ~= hand.objectGrabbed.lua then
						local obj = Slots[testSlot].motionId

						if hand.objectGrabbed then
							QHandCmds(side, 8, 10, {
								2,
								obj
							}, 9)
						else
							QHandCmds(side, {
								2,
								obj
							}, 9)
						end
					end
				end
			end

			if inputRightWeapon then
				local testSlot = 1

				if Slots[testSlot].objectLua then
					if otherHand.objectGrabbed and (otherHand.objectGrabbed.lua == Slots[testSlot].objectLua or otherHand.objectGrabbed.lua == Slots[2].objectLua) then
						QHandCmds(otherside, 10)
					end

					if not hand.objectGrabbed or Slots[testSlot].objectLua ~= hand.objectGrabbed.lua then
						local obj = Slots[testSlot].motionId

						if hand.objectGrabbed then
							QHandCmds(side, 8, 10, {
								2,
								obj
							}, 9)
						else
							QHandCmds(side, {
								2,
								obj
							}, 9)
						end
					end
				end
			end

			local sideSlot = side == 1 and 2 or 1
			local otherSlot = side == 1 and 1 or 2

			if inputSwitchSingleWeapon then
				if otherHand.objectGrabbed and (otherHand.objectGrabbed.lua == Slots[sideSlot].objectLua or otherHand.objectGrabbed.lua == Slots[otherSlot].objectLua) and otherHand.objectGrabbed.lua ~= hand.objectGrabbed.lua then
					QHandCmds(otherside, 8, 10)
				elseif hand.objectGrabbed and hand.objectGrabbed.lua == Slots[sideSlot].objectLua then
					if Slots[otherSlot].objectLua then
						local obj = Slots[otherSlot].motionId

						QHandCmds(side, 8, 10, {
							2,
							obj
						}, 9)
					end
				elseif Slots[sideSlot].objectLua and (not hand.objectGrabbed or hand.objectGrabbed.lua ~= Slots[sideSlot].objectLua) then
					local obj = Slots[sideSlot].motionId

					if hand.objectGrabbed then
						QHandCmds(side, 8, 10, {
							2,
							obj
						}, 9)
					else
						QHandCmds(side, {
							2,
							obj
						}, 9)
					end
				end
			end

			if inputSwitchDualWeapon then
				if hand.objectGrabbed and hand.objectGrabbed.lua == Slots[sideSlot].objectLua and otherHand.objectGrabbed and otherHand.objectGrabbed.lua == Slots[otherSlot].objectLua then
					QHandCmds(side, 8, 10, {
						14,
						30 / _CScript.S0920048163272665575829650234985703984()
					}, {
						2,
						Slots[otherSlot].motionId
					}, 9)
					QHandCmds(otherside, 8, 10, {
						14,
						60 / _CScript.S0920048163272665575829650234985703984()
					}, {
						2,
						Slots[sideSlot].motionId
					}, 9)
				elseif hand.objectGrabbed and hand.objectGrabbed.lua == Slots[otherSlot].objectLua and otherHand.objectGrabbed and otherHand.objectGrabbed.lua == Slots[sideSlot].objectLua then
					QHandCmds(side, 8, 10, {
						14,
						30 / _CScript.S0920048163272665575829650234985703984()
					}, {
						2,
						Slots[sideSlot].motionId
					}, 9)
					QHandCmds(otherside, 8, 10, {
						14,
						60 / _CScript.S0920048163272665575829650234985703984()
					}, {
						2,
						Slots[otherSlot].motionId
					}, 9)
				elseif hand.objectGrabbed and hand.objectGrabbed.lua == Slots[sideSlot].objectLua then
					if Slots[otherSlot].objectLua then
						local obj = Slots[otherSlot].motionId

						if IsDualWeaponAllowed(hand.objectGrabbed.lua, Slots[otherSlot].objectLua) then
							if otherHand.objectGrabbed then
								QHandCmds(otherside, 8, 10, {
									2,
									obj
								}, 9)
							else
								QHandCmds(otherside, {
									2,
									obj
								}, 9)
							end
						else
							QHandCmds(side, 8, 10, {
								2,
								obj
							}, 9)
						end
					end
				elseif hand.objectGrabbed and hand.objectGrabbed.lua == Slots[otherSlot].objectLua then
					if Slots[sideSlot].objectLua then
						local obj = Slots[sideSlot].motionId

						if IsDualWeaponAllowed(hand.objectGrabbed.lua, Slots[sideSlot].objectLua) then
							if otherHand.objectGrabbed then
								QHandCmds(otherside, 8, 10, {
									2,
									obj
								}, 9)
							else
								QHandCmds(otherside, {
									2,
									obj
								}, 9)
							end
						else
							QHandCmds(side, 8, 10, {
								2,
								obj
							}, 9)
						end
					end
				elseif Slots[sideSlot].objectLua and Slots[otherSlot].objectLua and IsDualWeaponAllowed(Slots[sideSlot].objectLua, Slots[otherSlot].objectLua) then
					local obj = Slots[sideSlot].motionId

					if hand.objectGrabbed then
						QHandCmds(side, 8, 10, {
							2,
							obj
						}, 9)
					else
						QHandCmds(side, {
							2,
							obj
						}, 9)
					end

					local otherObj = Slots[sideSlot].motionId

					if otherHand.objectGrabbed then
						QHandCmds(otherside, 8, 10, {
							2,
							otherObj
						}, 9)
					else
						QHandCmds(otherside, {
							2,
							otherObj
						}, 9)
					end
				elseif Slots[sideSlot].objectLua then
					local obj = Slots[sideSlot].motionId

					if hand.objectGrabbed then
						QHandCmds(side, 8, 10, {
							2,
							obj
						}, 9)
					else
						QHandCmds(side, {
							2,
							obj
						}, 9)
					end
				elseif Slots[otherSlot].objectLua then
					local obj = Slots[otherSlot].motionId

					if hand.objectGrabbed then
						QHandCmds(side, 8, 10, {
							2,
							obj
						}, 9)
					else
						QHandCmds(side, {
							2,
							obj
						}, 9)
					end
				end
			end
		end

		if side == 1 then
			local inputLeftGadget = INPUT_IsButtonJustPressed(3, 262144)
			local inputRightGadget = INPUT_IsButtonJustPressed(3, 524288)
			local inputSwitchGadget = INPUT_IsButtonJustPressed(3, 33554432)

			if inputLeftGadget then
				local testSlot = 4

				if Slots[testSlot].objectLua then
					local allowed = true

					if otherHand.objectGrabbed and otherHand.isAiming2Hands then
						local p = _EngineFuncs[357](otherHand.objectGrabbed.lua, "ParamsFor2ndHandGrab")

						if not p.grabhandle then
							allowed = false
						end
					end

					if allowed then
						if otherHand.objectGrabbed and otherHand.objectGrabbed.lua == Slots[testSlot].objectLua then
							QHandCmds(otherside, 10)
						end

						if hand.objectGrabbed and Slots[testSlot].objectLua == hand.objectGrabbed.lua then
							QHandCmds(side, 8, 10)
						else
							local obj = Slots[testSlot].motionId

							QHandCmds(side, 8, 10, {
								1,
								obj
							}, 9)

							if otherHand.objectGrabbed and otherHand.objectGrabbed.col == obj then
								QHandCmds(otherside, 10)
							end
						end
					end
				end
			end

			if inputRightGadget then
				local testSlot = 3

				if Slots[testSlot].objectLua then
					local allowed = true

					if otherHand.objectGrabbed and otherHand.isAiming2Hands then
						local p = _EngineFuncs[357](otherHand.objectGrabbed.lua, "ParamsFor2ndHandGrab")

						if not p.grabhandle then
							allowed = false
						end
					end

					if allowed then
						if otherHand.objectGrabbed and otherHand.objectGrabbed.lua == Slots[testSlot].objectLua then
							QHandCmds(otherside, 10)
						end

						if hand.objectGrabbed and Slots[testSlot].objectLua == hand.objectGrabbed.lua then
							QHandCmds(side, 8, 10)
						else
							local obj = Slots[testSlot].motionId

							QHandCmds(side, 8, 10, {
								1,
								obj
							}, 9)

							if otherHand.objectGrabbed and otherHand.objectGrabbed.col == obj then
								QHandCmds(otherside, 10)
							end
						end
					end
				end
			end

			local sideSlot = side == 1 and 4 or 3
			local otherSlot = side == 1 and 3 or 4

			if inputSwitchGadget then
				if hand.objectGrabbed and hand.objectGrabbed.lua == Slots[sideSlot].objectLua then
					if Slots[otherSlot].objectLua then
						local obj = Slots[otherSlot].motionId

						QHandCmds(side, 8, 10, {
							1,
							obj
						}, 9)
					end
				elseif Slots[sideSlot].objectLua and (not hand.objectGrabbed or hand.objectGrabbed.lua ~= Slots[sideSlot].objectLua) then
					local obj = Slots[sideSlot].motionId

					if hand.objectGrabbed then
						QHandCmds(side, 8, 10, {
							1,
							obj
						}, 9)
					else
						QHandCmds(side, {
							1,
							obj
						}, 9)
					end
				end
			end
		end
	end
end

function LerpParamsForAim(a, b, t, currentParams)
	local params = nil

	if currentParams then
		params = currentParams
	else
		params = {}

		for k, v in pairs(a) do
			params[k] = v
		end
	end

	if b and t ~= 0 then
		params.Lpos = b.Lpos and _FFILocalFuncs[163](a.Lpos or Vector4(), b.Lpos, t) or a.Lpos
		params.SmoothRot = b.SmoothRot and _CScript.S026414473385570074520150023498(a.SmoothRot or 0, b.SmoothRot, t) or a.SmoothRot
		params.SmoothTrans = b.SmoothTrans and _CScript.S026414473385570074520150023498(a.SmoothTrans or 0, b.SmoothTrans, t) or a.SmoothTrans
		params.Rot = _EngineFuncs[304](a.Rot)

		if b.Rot then
			if type(a.Rot) == "table" then
				for k, v in pairs(a.Rot) do
					params.Rot[k] = b.Rot[k] and _CScript.S026414473385570074520150023498(v, b.Rot[k], t) or v
				end
			else
				params.Rot = b.Rot and _CScript.S026414473385570074520150023498(a.Rot or 0, b.Rot, t) or a.Rot
			end
		end

		params.DoNotAlignOnTarget = t < 0.5 and a.DoNotAlignOnTarget or b.DoNotAlignOnTarget
	else
		params.Lpos = a.Lpos
		params.Rot = a.Rot
		params.SmoothRot = a.SmoothRot
		params.SmoothTrans = a.SmoothTrans
		params.DoNotAlignOnTarget = a.DoNotAlignOnTarget
	end

	return params
end

function GetParamsForAimByState(hand, is2hand)
	local paramsForAimByState = nil

	if hand.objectGrabbed and hand.objectGrabbed.lua then
		local defaultParamsForAimByState = {
			Idle = {
				triggerSmooth = 0.92,
				Lpos = Vector4(35, -30, 30)
			},
			Shoot = {
				Lpos = Vector4(40, -10, 15)
			}
		}
		local params = _EngineFuncs[357](hand.objectGrabbed.lua, is2hand and "ParamsFor2ndHandGrab" or "ParamsForHandGrab")

		if IsCursorMode then
			paramsForAimByState = _EngineFuncs[357](hand.objectGrabbed.lua, "ParamsForAim") or defaultParamsForAimByState
		else
			paramsForAimByState = defaultParamsForAimByState

			if params then
				if hand.objectGrabbed.is2ndGrab and params.pull then
					paramsForAimByState.Idle.Lpos = Vector4(0, 50)
					paramsForAimByState.Shoot.Lpos = Vector4(0, 50)
				end

				if params.lposIdle then
					paramsForAimByState.Idle.Lpos = params.lposIdle
				end

				if params.lposShoot then
					paramsForAimByState.Shoot.Lpos = params.lposShoot
				end

				if params.rot then
					paramsForAimByState.Idle.Rot = params.rot
				end

				if params.rotShoot then
					paramsForAimByState.Shoot.Rot = params.rotShoot
				end

				if hand.objectGrabbed.col and not params.lposIdle then
					local slotA = isMotionInSlot(hand.objectGrabbed.col)

					if slotA and isSlotUp(slotA) then
						paramsForAimByState.Idle.Lpos = Vector4(35, -20, 20)
						paramsForAimByState.Shoot.Lpos = Vector4(40, -10, 15)
					end
				end
			end
		end

		if params then
			local paramsForAimIdle = paramsForAimByState.Idle
			paramsForAimIdle.triggerSmooth = params.triggerSmooth or paramsForAimIdle.triggerSmooth
			paramsForAimIdle.pull = params.pull
			paramsForAimIdle.upoffset = params.upoffset
			paramsForAimIdle.freeUp = params.freeUp
			paramsForAimIdle.bodyaim = params.bodyaim
			paramsForAimIdle.sixAxisSensibility = params.sixAxisSensibility
			paramsForAimIdle.maxToShoot = params.maxToShoot
			paramsForAimIdle.shieldEquipped = params.shieldEquipped and 0
		end
	elseif IsCursorMode then
		paramsForAimByState = CursorModeProperties.FreeHandParamsForAim
	else
		paramsForAimByState = {
			Idle = {
				SmoothTrans = 0.9,
				SmoothRot = 0.9,
				triggerSmooth = 0.92,
				Lpos = Vector4(35, -20, 30)
			}
		}
	end

	return paramsForAimByState
end
