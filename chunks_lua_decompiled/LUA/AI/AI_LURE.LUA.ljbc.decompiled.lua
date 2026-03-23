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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYONDAMAGE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_EXPLOSIONS.LUA")
dofile(".\\LUA\\AI\\LIB_EASING.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_TEAM_MEDIA.LUA")
dofile(".\\LUA\\AI\\LIB_BODY.LUA")
dofile(".\\LUA\\AI\\LIB_EMPSENSITIVE.LUA")
dofile(".\\LUA\\AI\\LIB_WIDGET_BASE.LUA")
dofile(".\\LUA\\AI\\LIB_WIDGET_PUPPET.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_DETECT = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DETECTION.LUA")
MAN_HUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")

function PreloadAI(object)
	this = object
	EquipmentProperties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", this.WeaponID, "EquipmentProperties") or {}

	PreloadExplosions()

	return MediasToPreload
end

function InitAI(object)
	this = object

	for k, v in pairs(EquipmentProperties) do
		this[k] = v
	end

	this.ShowingDuration = this.ShowingDuration or 0.25
	this.HiddingDuration = this.HiddingDuration or 0.25
	this.DeployingDuration = this.DeployingDuration or 0.25
	this.UndeployingDuration = this.UndeployingDuration or 0.25
	this.CancelingDuration = this.CancelingDuration or 0.25
	this.CanExploseOnDamaged = this.CanExploseOnDamaged
	this.TimeToExplodeAfterDamage = this.TimeToExplodeAfterDamage or 100
	this.ExplosionTriggerMinDistanceFromOwner = this.ExplosionTriggerMinDistanceFromOwner or 0
	this.ExplosionTriggerRadius = this.ExplosionTriggerRadius or 0
	this.ExplosionRadius = this.ExplosionRadius or 50
	this.ExplosionMinDamage = this.ExplosionMinDamage or 1
	this.ExplosionMaxDamage = this.ExplosionMaxDamage or 100
	this.DamageMultiplicatorOnOwner = this.DamageMultiplicatorOnOwner or 0
	this.WormholeForcefieldRadius = this.WormholeForcefieldRadius or this.ExplosionTriggerMinDistanceFromOwner
	this.CharacterScale = 0.15
	this.DeployingCharacterScale = 1
	this.SelfIllum = this.SelfIllum
	this.Mass = this.Mass or 1
	this.SmallCapsuleHalfSize = 7.5
	this.SmallCapsuleRadius = 6
	this.FinalCapsuleHalfSize = 50
	this.FinalCapsuleRadius = 40
	this.LinearSpringFactor = 1.5
	DisplayCursor = 0
	DeployingCursor = 0
	PreExplosionCursor = 0
	IsEnabled = false
	IsDeploying = false
	IsDropped = false
	IsCanceled = false
	IsDroppedFromArmory = false
	DesiredExplosionTimestamp = nil
	DesiredExplosionOwnerPlayerID = nil
	IsDesiredExplosionFromDamage = nil
	DroppedTimestamp = nil
	DroppedTime = nil
	CurrentDT = 0
	TargetReferentialMatrix = this.Matrix:Clone()
	OwnerLua = nil
	OwnerNetID = nil
	OwnerPlayerID = nil
	OwnerMotionID = nil
	PrevOwnerVelocity = nil
	DeltaOwnerVelocity = nil
	PrevOwnerForward = nil
	PrevIdleVelocity = nil
	SmallCapsuleShapeID = nil
	FinalCapsuleShapeID = nil
	GrowingCapsuleShapeIDs = {}
	IsUsingFinalCapsule = false
	IsTryingToUseFinalCapsule = false
	IsGrowingCapsule = false
	GrowingCursor = nil
	GrowingCapsuleThrustOffset = nil
	IsIntelAdded = false
	WormholeForcefieldTargetPosition = nil
	ForceReachTargetUntilTimestamp = nil
	PositionOnLastWormholeForcefieldCheck = nil
	ClosestWormholeMatrix = nil
	OutlineColor = nil
	this.MotionID = _FFILocalFuncs[67](this.Matrix)

	_EngineFuncs[353](-1, 3, this.MotionID)

	SmallCapsuleShapeID = _CScript.S0463039310274708585627600234985703984(this.MotionID, this.SmallCapsuleHalfSize, this.SmallCapsuleRadius, Vector4(0, this.SmallCapsuleHalfSize + this.SmallCapsuleRadius))
	FinalCapsuleShapeID = _CScript.S0463039310274708585627600234985703984(this.MotionID, this.FinalCapsuleHalfSize, this.FinalCapsuleRadius, Vector4(0, this.FinalCapsuleHalfSize + this.FinalCapsuleRadius))

	_CScript.S0606162006387041409085600234985703(this.MotionID, "Lure Body")
	_EngineFuncs[195](this.MotionID, this.Mass)
	_CScript.S0600028349704561422736850234985703984251463(this.MotionID, 0.99)
	_CScript.S05810580630501412041485802349857039842514632(this.MotionID, 0.99999)
	_CScript.S063014141680235973855191023498570398425(SmallCapsuleShapeID, 1)
	_CScript.S063014141680235973855191023498570398425(FinalCapsuleShapeID, 1)
	_FFILocalFuncs[70](this.MotionID, true, 1)
	_FFILocalFuncs[75](this.MotionID, 1)
	_EngineFuncs[223](this.MotionID, 4)
	_EngineFuncs[223](this.MotionID, 536870912)
	_CScript.S0625046128640765897573080234985703984251463252784819949(FinalCapsuleShapeID, false)
	_CScript.S0627150913714383944436520234985703984251463252784819949573(FinalCapsuleShapeID, false)
	_CScript.S062613160264421394913360023498570398425146325278(FinalCapsuleShapeID, false)

	local growingCapsulesCount = math.ceil((this.FinalCapsuleRadius + this.FinalCapsuleHalfSize) / (this.SmallCapsuleHalfSize + this.SmallCapsuleRadius)) - 1

	for i = 1, growingCapsulesCount do
		local growingCapsuleShapeID = _CScript.S0463039310274708585627600234985703984(this.MotionID, this.SmallCapsuleHalfSize, this.SmallCapsuleRadius, Vector4(0, this.SmallCapsuleHalfSize + this.SmallCapsuleRadius))

		_CScript.S063014141680235973855191023498570398425(growingCapsuleShapeID, 1)
		_CScript.S0625046128640765897573080234985703984251463252784819949(growingCapsuleShapeID, false)
		_CScript.S0627150913714383944436520234985703984251463252784819949573(growingCapsuleShapeID, false)
		_CScript.S062613160264421394913360023498570398425146325278(growingCapsuleShapeID, false)
		table.insert(GrowingCapsuleShapeIDs, growingCapsuleShapeID)
	end

	SetCenterOfMass()

	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.K)
	LUA_AddFlags(64)

	PuppetWidget = NewWidgetPuppetInstance({
		IsVisibleInMirror = true,
		IgnoreBonesUpdate = true,
		PlugIDs = {}
	})

	PuppetWidget.Create()
	LIB_Init()
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](180, "UpdateDisplayAI")
	_EngineFuncs[377](280, "OnPlayerChangedTeam")
	OnLuaEnd(function ()
		PuppetWidget.Destroy()

		if OwnerLua then
			_EngineFuncs[356](OwnerLua, "UnRegisterOnPlugChangedCallback", _CScript.S03770792633994897650922102349857039842514())
		end

		if IsInStates(0, "Dropped") then
			RemoveIntel()
		end

		if CharacterFBXMediaIndex then
			_EngineFuncs[296](CharacterFBXMediaIndex)
		end

		_CScript.S0519022455702650213672750234985703984(this.MotionID)

		if this.SndID then
			_CScript.S0912000056649646670339030234985703984251(this.SndID)
			_CScript.S089514360032763546075073023498570398(this.SndID)
		end
	end)
	SetState(0, "Hidden")
end

function OnPlayerChangedTeam(playerID, previousTeamID, newTeamID)
	if playerID == OwnerPlayerID then
		TeamID = newTeamID

		PuppetWidget.SetPuppetTeamID(newTeamID)
	end
end

function SetDurations(showing, hiding, deploying, undeploying)
	this.ShowingDuration = showing
	this.HiddingDuration = hiding
	this.DeployingDuration = deploying
	this.UndeployingDuration = undeploying
end

function HasInteractionWithExplosions()
	return IsInStates(0, "Dropped")
end

function GetHead()
	if PuppetWidget.PuppetFBXMediaIndex and PuppetHeadBoneIndex then
		return _EngineFuncs[285](PuppetWidget.PuppetFBXMediaIndex, PuppetHeadBoneIndex).T
	end

	return _FFILocalFuncs[99](this.SceneMediaIndex)
end

function GetCenterOfBody()
	if PuppetWidget.PuppetFBXMediaIndex and PuppetCenterBoneIndex then
		return _EngineFuncs[285](PuppetWidget.PuppetFBXMediaIndex, PuppetCenterBoneIndex).T
	end

	return _FFILocalFuncs[99](this.SceneMediaIndex)
end

function SetCenterOfMass()
	_CScript.S058813552662936045669641023498570398425146(this.MotionID, Vector4(0, this.SmallCapsuleHalfSize + this.SmallCapsuleRadius))
end

function SetIsUsingFinalCapsule(isUsingFinalCapsule)
	if IsUsingFinalCapsule ~= isUsingFinalCapsule then
		if isUsingFinalCapsule then
			_CScript.S0625046128640765897573080234985703984251463252784819949(FinalCapsuleShapeID, true)
			_CScript.S0627150913714383944436520234985703984251463252784819949573(FinalCapsuleShapeID, true)
			_CScript.S062613160264421394913360023498570398425146325278(FinalCapsuleShapeID, true)
			_CScript.S0625046128640765897573080234985703984251463252784819949(SmallCapsuleShapeID, false)
			_CScript.S0627150913714383944436520234985703984251463252784819949573(SmallCapsuleShapeID, false)
			_CScript.S062613160264421394913360023498570398425146325278(SmallCapsuleShapeID, false)
			_EngineFuncs[212](this.MotionID, true)
		else
			_CScript.S0625046128640765897573080234985703984251463252784819949(SmallCapsuleShapeID, true)
			_CScript.S0627150913714383944436520234985703984251463252784819949573(SmallCapsuleShapeID, true)
			_CScript.S062613160264421394913360023498570398425146325278(SmallCapsuleShapeID, true)
			_CScript.S0625046128640765897573080234985703984251463252784819949(FinalCapsuleShapeID, false)
			_CScript.S0627150913714383944436520234985703984251463252784819949573(FinalCapsuleShapeID, false)
			_CScript.S062613160264421394913360023498570398425146325278(FinalCapsuleShapeID, false)
		end

		IsUsingFinalCapsule = isUsingFinalCapsule

		SetCenterOfMass()
	end
end

function SetIsTryingToUseFinalCapsule(isTryingToUseFinalCapsule)
	if IsTryingToUseFinalCapsule ~= isTryingToUseFinalCapsule then
		if isTryingToUseFinalCapsule then
			SetIsGrowingCapsule(true)
		else
			SetIsUsingFinalCapsule(false)
			SetIsGrowingCapsule(false)
		end

		IsTryingToUseFinalCapsule = isTryingToUseFinalCapsule
	end
end

function SetIsGrowingCapsule(isGrowingCapsule)
	if IsGrowingCapsule ~= isGrowingCapsule then
		if isGrowingCapsule then
			GrowingCursor = 0
			GrowingCapsuleThrustOffset = Vector4()

			for _, v in ipairs(GrowingCapsuleShapeIDs) do
				_CScript.S0625046128640765897573080234985703984251463252784819949(v, true)
				_CScript.S0627150913714383944436520234985703984251463252784819949573(v, true)
				_CScript.S062613160264421394913360023498570398425146325278(v, true)
			end
		else
			GrowingCursor = nil
			GrowingCapsuleThrustOffset = nil

			for _, v in ipairs(GrowingCapsuleShapeIDs) do
				_CScript.S0625046128640765897573080234985703984251463252784819949(v, false)
				_CScript.S0627150913714383944436520234985703984251463252784819949573(v, false)
				_CScript.S062613160264421394913360023498570398425146325278(v, false)
				_CScript.S0629047619861210291798220234985703984251463252(v, Matrix())
			end
		end

		IsGrowingCapsule = isGrowingCapsule

		SetCenterOfMass()

		if IsGrowingCapsule then
			UpdateGrowingCapsules()
		end
	end
end

function UpdateGrowingCapsules()
	if IsGrowingCapsule then
		GrowingCapsuleThrustOffset = Vector4()
		local matrix = _FFILocalFuncs[78](this.MotionID)
		local targetSize = (this.FinalCapsuleHalfSize + this.FinalCapsuleRadius) * 2
		local isStillGrowing = false

		if GrowingCapsuleCastQuery then
			if _CScript.S09170199977691478543139802349857039842() - GrowingCapsuleCastQuery.Frame >= 2 then
				isStillGrowing = true
			else
				local results = _EngineFuncs[181]({
					GrowingCapsuleCastQuery.Query
				})

				for query, result in pairs(results) do
					for _, v in ipairs(result) do
						local maxSize = result[1].Distance + this.SmallCapsuleRadius * 2
						GrowingCursor = maxSize / targetSize
						local thrustDistance = (targetSize - maxSize) * 1.1
						GrowingCapsuleThrustOffset = -matrix.J * thrustDistance
						local thrustSpeed = math.min(thrustDistance / CurrentDT, 100)
						local thrustImpulse = -matrix.J * thrustSpeed

						_CScript.S047612984649855711111966023498570398425146325(this.MotionID, thrustImpulse * this.Mass)

						isStillGrowing = true
						local minLocalPosition = this.SmallCapsuleRadius + this.SmallCapsuleHalfSize
						local maxLocalPosition = minLocalPosition + (targetSize - (this.SmallCapsuleRadius + this.SmallCapsuleHalfSize) * 2) * GrowingCursor
						local localPositionInterval = (maxLocalPosition - minLocalPosition) / #GrowingCapsuleShapeIDs

						for i = 1, #GrowingCapsuleShapeIDs do
							local localPosition = localPositionInterval * i
							local localMatrix = _FFILocalFuncs[38](GrowingCapsuleShapeIDs[i])
							localMatrix.T = Vector4(0, localPosition)

							_CScript.S0629047619861210291798220234985703984251463252(GrowingCapsuleShapeIDs[i], localMatrix)
						end
					end
				end
			end

			GrowingCapsuleCastQuery = nil
		else
			isStillGrowing = true
		end

		if isStillGrowing then
			local origin = matrix.T + matrix.J * this.SmallCapsuleRadius
			local radius = this.SmallCapsuleRadius
			local direction = matrix.J
			local length = targetSize - this.SmallCapsuleRadius * 2
			local query = _EngineFuncs[189](origin, direction, length, radius, {
				this.MotionID
			}, 1, 4294967295.0)
			GrowingCapsuleCastQuery = {
				Query = query,
				Frame = _CScript.S09170199977691478543139802349857039842()
			}
		else
			GrowingCursor = 1

			SetIsGrowingCapsule(false)
			SetIsUsingFinalCapsule(true)
		end

		SetCenterOfMass()
	end
end

function OnDamage(damageInfos, isNet, desiredExplosionTimestamp)
	if DesiredExplosionTimestamp and (not desiredExplosionTimestamp or DesiredExplosionTimestamp < desiredExplosionTimestamp) then
		return
	end

	if not isNet and not IsInStates(0, "Dropped") and (damageInfos.Type ~= 10 or not IsInStates(0, "Deploying")) then
		return
	end

	if damageInfos.Type == 10 then
		EMPSENSITIVE_StartEMPed(10000)
	elseif this.SkipExplosionOnDamaged then
		IsCanceled = true
	else
		local owner = damageInfos.Owner or OwnerPlayerID

		TriggerExplosion(owner, true)
	end

	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "OnDamage", PrepareDamageForNet(damageInfos), true, DesiredExplosionTimestamp)
	end
end

function TriggerExplosion(explosionOwnerPlayerID, fromDamage, desiredExplosionTimestamp, isNet)
	if desiredExplosionTimestamp then
		DesiredExplosionTimestamp = desiredExplosionTimestamp
	else
		DesiredExplosionTimestamp = _CScript.S06610442268839753174928102349857039842() + this.TimeToExplodeAfterDamage
	end

	DesiredExplosionOwnerPlayerID = explosionOwnerPlayerID
	IsDesiredExplosionFromDamage = fromDamage

	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "TriggerExplosion", explosionOwnerPlayerID, fromDamage, desiredExplosionTimestamp, true)
	end
end

function GetOwner()
	return DesiredExplosionOwnerPlayerID
end

function OnOwnerLuaDestroy(lua)
	if lua == OwnerLua then
		OwnerLua = nil
		OwnerNetID = nil
		OwnerPlayerID = nil
		OwnerMotionID = nil
		PrevOwnerVelocity = nil
		DeltaOwnerVelocity = nil
		PrevOwnerForward = nil
		OwnerPlayerName = nil
		IsOwnerLuaJustDestroyed = true
	end
end

function SetOwnerLua(ownerLua)
	if OwnerLua ~= ownerLua then
		if OwnerLua then
			_EngineFuncs[356](OwnerLua, "UnRegisterOnPlugChangedCallback", _CScript.S03770792633994897650922102349857039842514())
			_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", OwnerLua, "OnOwnerLuaDestroy")
		end

		if ownerLua then
			OwnerLua = ownerLua
			OwnerNetID = LUA_GetNetID(ownerLua)
			OwnerPlayerID = _EngineFuncs[357](ownerLua, "this", "PlayerID")
			OwnerMotionID = LUA_GetMotionID(ownerLua)
			PrevOwnerVelocity = _FFILocalFuncs[65](OwnerMotionID)
			PrevOwnerForward = -_FFILocalFuncs[78](OwnerMotionID).K
			DeltaOwnerVelocity = Vector4()
			NetProxy.OwnerNetID = OwnerNetID
			NetProxy.OwnerPlayerID = OwnerPlayerID

			PuppetWidget.SetPuppetFromPlayerLua(ownerLua)
			PuppetWidget.SetSourcePlayerLua(ownerLua)

			PuppetCenterBoneIndex = nil
			PuppetHeadBoneIndex = nil
			TeamID = _EngineFuncs[357](ownerLua, "TeamID")

			_changeLightTatoo(OwnerPlayerID)

			OwnerPlayerName = _EngineFuncs[357](ownerLua, "NetProxy", "PlayerName")

			_EngineFuncs[356](ownerLua, "RegisterOnPlugChangedCallback", _CScript.S03770792633994897650922102349857039842514(), "OnPlayerPlugChanged")
			_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", ownerLua, "OnOwnerLuaDestroy", ownerLua)
		else
			OwnerLua = nil
			OwnerNetID = nil
			OwnerPlayerID = nil
			OwnerMotionID = nil
			PrevOwnerVelocity = nil
			PrevOwnerForward = nil
			OwnerPlayerName = nil
			NetProxy.OwnerNetID = OwnerNetID
			NetProxy.OwnerPlayerID = OwnerPlayerID
		end
	end
end

function OnPlayerPlugChanged(plugID)
	PuppetWidget.PlugsHandler.ClearPlugs()
	PuppetWidget.PlugsHandler.AddPlugID(plugID)
end

function UpdateAI()
	if OwnerPlayerID and PID_IsMaster(OwnerPlayerID) and not IsInStates(0, "Dropped", "Canceling", "Destroy", "PreExplosion", "Explosion") then
		NET_SetMasterPrio(10)
	end

	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	LIB_Update()
	PuppetWidget.UpdateState(CurrentDT)

	if NetProxy then
		if _CScript.S06640856874094908125333102349857039842(this.NetID) then
			NetProxy.OwnerNetID = OwnerNetID
			NetProxy.OwnerPlayerID = OwnerPlayerID
			NetProxy.IsEnabled = IsEnabled
			NetProxy.IsDeploying = IsDeploying
			NetProxy.IsDropped = IsDropped
			NetProxy.IsDroppedFromArmory = IsDroppedFromArmory
			NetProxy.IsCanceled = IsCanceled
			NetProxy.DesiredExplosionTimestamp = DesiredExplosionTimestamp
			NetProxy.DesiredExplosionOwnerPlayerID = DesiredExplosionOwnerPlayerID
			NetProxy.IsDesiredExplosionFromDamage = IsDesiredExplosionFromDamage
			NetProxy.IsUsingFinalCapsule = IsUsingFinalCapsule

			if IsDropped then
				NetProxy.TargetReferentialMatrix = TargetReferentialMatrix
			end
		else
			IsEnabled = NetProxy.IsEnabled
			IsDeploying = NetProxy.IsDeploying
			IsDropped = NetProxy.IsDropped
			IsDroppedFromArmory = NetProxy.IsDroppedFromArmory
			IsCanceled = NetProxy.IsCanceled
			DesiredExplosionTimestamp = NetProxy.DesiredExplosionTimestamp
			DesiredExplosionOwnerPlayerID = NetProxy.DesiredExplosionOwnerPlayerID
			IsDesiredExplosionFromDamage = NetProxy.IsDesiredExplosionFromDamage

			if NetProxy.TargetReferentialMatrix then
				TargetReferentialMatrix = NetProxy.TargetReferentialMatrix
			end

			SetIsUsingFinalCapsule(NetProxy.IsUsingFinalCapsule)

			if not IsOwnerLuaJustDestroyed then
				if NetProxy.OwnerNetID then
					OwnerNetID = NetProxy.OwnerNetID

					SetOwnerLua(_EngineFuncs[162](OwnerNetID))
				else
					SetOwnerLua(nil)
				end
			end

			OwnerPlayerID = NetProxy.OwnerPlayerID
		end
	end

	IsOwnerLuaJustDestroyed = nil

	StateUpdate[0]()

	if _CScript.S06640856874094908125333102349857039842(this.NetID) == false then
		DeadReconing()
	end

	if PuppetWidget.PuppetFBXMediaIndex then
		PuppetCenterBoneIndex = PuppetCenterBoneIndex or _EngineFuncs[272](PuppetWidget.PuppetFBXMediaIndex, "BB_M_Spine2")
		PuppetHeadBoneIndex = PuppetHeadBoneIndex or _EngineFuncs[272](PuppetWidget.PuppetFBXMediaIndex, "BB_M_Head")

		updateLightTatoos(PuppetWidget.PuppetFBXMediaIndex)
	end
end

function SetTargetReferentialMatrix(targetReferentialMatrix, isInstant)
	TargetReferentialMatrix = targetReferentialMatrix

	if isInstant then
		_CScript.S060516042476841237119268023498570398(this.MotionID, targetReferentialMatrix)
		_CScript.S06021366987231127570825502349857039842514632(this.MotionID, Vector4())
		_CScript.S058202966575216521117465023498570398425146325(this.MotionID, Vector4())
	end
end

function EMPSENSITIVE_DoFX(grow, tiling, color, speed)
	if PuppetWidget.PuppetFBXMediaIndex then
		AddFBXToScene_Electric(PuppetWidget.PuppetFBXMediaIndex, grow, tiling, color, speed)
	end
end

function UpdatePostMotion()
	LIB_UpdatePostMotion()

	local myMatrix = _FFILocalFuncs[78](this.MotionID)
	local currentOwnerVelocity, currentOwnerRotStick = nil

	if OwnerLua then
		currentOwnerVelocity = _FFILocalFuncs[65](OwnerMotionID)
		DeltaOwnerVelocity = currentOwnerVelocity - PrevOwnerVelocity
		PrevOwnerVelocity = currentOwnerVelocity:Clone()
		currentOwnerForward = -_FFILocalFuncs[78](OwnerMotionID).K
		currentOwnerRotStick = math.acos(_CScript.S0993150753276578927074420234985(currentOwnerForward, PrevOwnerForward)) / CurrentDT > 0.1
		PrevOwnerForward = currentOwnerForward
	end

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		local springFactor = 1
		local targetReferentialMatrix = TargetReferentialMatrix:Clone()

		if WormholeForcefieldTargetPosition then
			targetReferentialMatrix.T = WormholeForcefieldTargetPosition
			springFactor = 0.15
		end

		local deltaMatrix = _FFILocalFuncs[158](myMatrix) * targetReferentialMatrix
		local tryToReachTargetPosition = not IsInStates(0, "Hidden", "Dropped", "Canceling", "Destroy", "PreExplosion", "Explosion") and not GrowingCapsuleThrustOffset
		tryToReachTargetPosition = tryToReachTargetPosition or ForceReachTargetUntilTimestamp and _CScript.S06610442268839753174928102349857039842() < ForceReachTargetUntilTimestamp
		local tryToReachTargetAngle = not IsInStates(0, "Hidden", "Explosion")

		if tryToReachTargetPosition then
			if not IsInStates(0, "Deploying", "Undeploying") then
				local forwardRatio = 0

				if currentOwnerVelocity then
					_CScript.S047612984649855711111966023498570398425146325(this.MotionID, DeltaOwnerVelocity * this.Mass)

					local anticipationOffset = currentOwnerVelocity * 0.08 / this.LinearSpringFactor
					local headMat = _EngineFuncs[352](OwnerLua, 7)

					if headMat then
						local forwardSpeed = _CScript.S0993150753276578927074420234985(currentOwnerVelocity, -headMat.K)

						if forwardSpeed > 0 then
							anticipationOffset = anticipationOffset + currentOwnerVelocity:Normalize(true) * forwardSpeed * 0.02 / this.LinearSpringFactor
							forwardRatio = forwardSpeed / currentOwnerVelocity:Norm()
						end
					end

					targetReferentialMatrix.T = targetReferentialMatrix.T + anticipationOffset
				end

				deltaMatrix.T = targetReferentialMatrix.T - myMatrix.T
				local linearSpring = 25
				local deltaNorm = deltaMatrix.T:Norm()

				if deltaNorm > 10 then
					linearSpring = 50
				elseif deltaNorm > 20 then
					linearSpring = 75
				elseif deltaNorm > 25 then
					linearSpring = 100
				elseif deltaNorm > 30 then
					linearSpring = 200
				elseif deltaNorm > 35 then
					linearSpring = 400
				end

				linearSpring = linearSpring * this.LinearSpringFactor
				local linarForce = deltaMatrix.T * linearSpring * springFactor
				local linearImpulse = linarForce * CurrentDT
				local impulseAtWorldPositionRatio = currentOwnerRotStick and 0 or 0.9 - forwardRatio * 0.6

				_CScript.S04781077799248861478060102349857039842514632527848199495731215465(this.MotionID, linearImpulse * impulseAtWorldPositionRatio, myMatrix.T)
				_CScript.S047612984649855711111966023498570398425146325(this.MotionID, linearImpulse * (1 - impulseAtWorldPositionRatio))
			else
				deltaMatrix.T = targetReferentialMatrix.T - myMatrix.T
				local targetVelocity = deltaMatrix.T / CurrentDT

				if targetVelocity:Norm() > 5000 then
					targetVelocity:Normalize()

					targetVelocity = targetVelocity * 5000
				end

				_CScript.S06021366987231127570825502349857039842514632(this.MotionID, targetVelocity)
			end
		end

		if tryToReachTargetAngle then
			local angularSpring = 5
			local angularForce = _FFILocalFuncs[127](deltaMatrix) * angularSpring
			local angularImpulse = angularForce * CurrentDT

			_CScript.S0475070078152821076788520234985703984251463252(this.MotionID, angularImpulse)
		end
	end

	if not IsInStates(0, "Hidden", "Explosion", "Destroy") and PuppetWidget.PuppetFBXMediaIndex then
		local characterMatrix = myMatrix:Clone()
		characterMatrix = _FFILocalFuncs[153](characterMatrix, "I", -math.pi * 0.5)
		local scale = DroppedTimestamp == nil and this.CharacterScale or this.DeployingCharacterScale

		if DroppedTime and DroppedTime < 0.5 then
			scale = EaseOutCubic(DroppedTime, this.CharacterScale, this.DeployingCharacterScale - this.CharacterScale, 0.5)
		end

		scale = scale * EaseInOutCubic(DisplayCursor, 0, 1, 1)
		scale = _CScript.S026414473385570074520150023498(scale, 0.1, PreExplosionCursor)
		scale = math.max(scale, 0.01)
		characterMatrix.T = characterMatrix.T + characterMatrix.J * 10 * scale
		characterMatrix.T = characterMatrix.T + characterMatrix.K * 10 * scale

		if PreExplosionCursor > 0 then
			characterMatrix.T = characterMatrix.T + characterMatrix.K * GetFinalCenterOffset() * PreExplosionCursor
		end

		PuppetWidget.UpdateMatrix(characterMatrix * scale)

		local outlineFactor = nil

		if DroppedTime and DroppedTime <= 1 then
			outlineFactor = EaseOutCubic(DroppedTime, 1, -1, 1)
		end

		if OutlineColor and outlineFactor then
			AddFBXToScene_Outlined(PuppetWidget.PuppetFBXMediaIndex, OutlineColor * outlineFactor)
		end
	end

	_EngineFuncs[286](this.SceneMediaIndex, _FFILocalFuncs[153](myMatrix, "I", -math.pi * 0.5))
	_CScript.S09070326096332005113306202349857039842514(this.SndID, myMatrix.T, myMatrix.K)
	_EngineFuncs[353](-1, 23, GetCenterOfBody())
end

function UpdateDisplayAI()
	local myMatrix = _FFILocalFuncs[78](this.MotionID)

	StandByThis_Lod(myMatrix.T, (this.FinalCapsuleHalfSize + this.FinalCapsuleRadius) * 4)

	if not IsInStates(0, "Hidden", "Explosion", "Destroy") then
		PuppetWidget.UpdateBones()
	end
end

function CancelMe(isNet)
	IsCanceled = true

	if not _CScript.S06640856874094908125333102349857039842(this.NetID) and not isNet then
		_EngineFuncs[156](-1, this.NetID, "CancelMe", true)
	end
end

function SetIsEnabled(isEnabled)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		IsEnabled = isEnabled
	end
end

function SetIsDeploying(isDeploying)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		IsDeploying = isDeploying
	end
end

function SetIsDropped(isDropped, fromArmory)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		IsDropped = isDropped
		IsDroppedFromArmory = fromArmory
	end
end

function SetIsCanceled(isCanceled)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		IsCanceled = isCanceled
	end
end

function GetIsDroppedFromArmory()
	return IsDroppedFromArmory
end

function AddIntel()
	if not IsIntelAdded and OwnerLua and PuppetWidget.PuppetFBXMediaIndex and PuppetHeadBoneIndex then
		local playerName = OwnerPlayerName or ""
		local playerTeamID = TeamID
		local masterPlayerTeam = not _CScript.S06701413753424859944311602349857039() and GetPlayerTeam(PID_GetRealLocalPlayerID()) or nil
		local isOnMyTeam = playerTeamID == masterPlayerTeam
		local positionOffset = Vector4(0, 0, 10, 0)
		local params = {
			LuaIDX = _CScript.S03770792633994897650922102349857039842514(),
			NetID = this.NetID,
			Scene = PuppetWidget.PuppetFBXMediaIndex,
			IsOnMyTeam = isOnMyTeam
		}

		_EngineFuncs[356](MAN_DETECT, "AddFake", params)

		local isMaster = _CScript.S06640856874094908125333102349857039842(this.NetID)
		local lifebardata = nil

		if isMaster then
			lifebardata = _EngineFuncs[357](MAN_HUD, "GetLifebarData")
		else
			lifebardata = _EngineFuncs[357](MAN_INTEL, "GetLifebarDataSlave3C", OwnerLua)
		end

		_EngineFuncs[356](MAN_INTEL, "RegisterSlave3C", {
			PlayerName = playerName,
			TeamID = playerTeamID,
			IsOnMyTeam = isOnMyTeam,
			LuaIndexAI3C = _CScript.S03770792633994897650922102349857039842514(),
			SceneMediaIndex = PuppetWidget.PuppetFBXMediaIndex,
			ObjectIndex = PuppetHeadBoneIndex,
			PositionOffset = positionOffset,
			OverrideLifebar = lifebardata,
			IsLure = isOnMyTeam,
			OwnerLUA = OwnerLua
		})
		_EngineFuncs[356](MAN_INTEL, "SetSlave3DShowHud", _CScript.S03770792633994897650922102349857039842514(), true)

		IsIntelAdded = true
	end
end

function RemoveIntel()
	if IsIntelAdded then
		_EngineFuncs[356](MAN_INTEL, "UnregisterSlave3C", _CScript.S03770792633994897650922102349857039842514())
		_EngineFuncs[356](MAN_DETECT, "RemoveFake", _CScript.S03770792633994897650922102349857039842514())

		IsIntelAdded = false
	end
end

function AddOutlineFX(OutlineColor, ColorZ)
	if PuppetWidget.PuppetFBXMediaIndex then
		AddFBXToScene_Outlined(PuppetWidget.PuppetFBXMediaIndex, ColorZ, 1, OutlineColor)
	end
end

function ApplyWormholeForcefieldIfNeeded()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) and this.WormholeForcefieldRadius and this.WormholeForcefieldRadius > 0 then
		local myPosition = _FFILocalFuncs[79](this.MotionID)

		if WormholeCastQuery then
			if _CScript.S09170199977691478543139802349857039842() - WormholeCastQuery.Frame >= 2 then
				PositionOnLastWormholeForcefieldCheck = nil
			else
				local results = _EngineFuncs[181]({
					WormholeCastQuery.Query
				})

				for query, result in pairs(results) do
					for _, v in ipairs(result) do
						local lua = _CScript.S053800167471736753394882023498570(v.MediaIndex)
						local luaName = _EngineFuncs[295](lua)
						local isWormhole = string.find(luaName, "AI_WORMHOLE")

						if isWormhole then
							ClosestWormholeMatrix = _EngineFuncs[357](lua, "this", "Matrix")

							break
						end
					end
				end

				if ClosestWormholeMatrix then
					local dirFromWormhole = myPosition - ClosestWormholeMatrix.T
					local posOnWormhole = _FFILocalFuncs[124](dirFromWormhole, ClosestWormholeMatrix.K) + ClosestWormholeMatrix.T
					local desiredPos = posOnWormhole + ClosestWormholeMatrix.K * this.ExplosionTriggerRadius * 1.25

					if dirFromWormhole:SqrNorm() < (desiredPos - ClosestWormholeMatrix.T):SqrNorm() then
						WormholeForcefieldTargetPosition = desiredPos
						ForceReachTargetUntilTimestamp = _CScript.S06610442268839753174928102349857039842() + 500
					end
				end
			end

			WormholeCastQuery = nil
		elseif not PositionOnLastWormholeForcefieldCheck or (PositionOnLastWormholeForcefieldCheck - myPosition):SqrNorm() > 2500 then
			PositionOnLastWormholeForcefieldCheck = myPosition
			local query = _FFILocalFuncs[44](myPosition, this.WormholeForcefieldRadius, 100, bit.bor(1, 64))
			WormholeCastQuery = {
				Query = query,
				Frame = _CScript.S09170199977691478543139802349857039842()
			}
		end
	end
end

function GetFinalCenterOffset()
	return this.FinalCapsuleHalfSize + this.FinalCapsuleRadius
end

function HiddenEnter()
	DisplayCursor = 0
	DeployingCursor = 0

	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)
	_CScript.S081711314575663194671414023498570(this.SceneMediaIndex)
end

function HiddenUpdate()
	if IsDropped then
		SetState(0, "Dropped")
	elseif IsEnabled then
		SetState(0, "Showing")
	end
end

function HiddenExit()
	DisplayCursor = 0

	_CScript.S059506694240800257508524023498570398425(this.MotionID, true)
	_CScript.S08710642542019202394632002349857039(this.SceneMediaIndex)
end

function ShowingUpdate()
	if this.ShowingDuration ~= 0 then
		DisplayCursor = math.min(DisplayCursor + CurrentDT / this.ShowingDuration, 1)
	else
		DisplayCursor = 1
	end

	if not IsEnabled then
		SetState(0, "Hidding")
	elseif DisplayCursor >= 1 then
		SetState(0, "Shown")
	end
end

function ShownEnter()
	DisplayCursor = 1
	PrevIdleVelocity = _FFILocalFuncs[65](this.MotionID)

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Idle")
end

function ShownUpdate()
	local currentVelocity = _FFILocalFuncs[65](this.MotionID)

	if CurrentDT > 0 then
		local deltaVelocity = currentVelocity - PrevIdleVelocity

		if DeltaOwnerVelocity then
			deltaVelocity = deltaVelocity - DeltaOwnerVelocity
		end

		local acceleration = deltaVelocity:Norm() / CurrentDT
		local normalizedAccel = acceleration / 25

		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_Lure_Idle_Movements", normalizedAccel)
	end

	PrevIdleVelocity = currentVelocity

	if not IsEnabled then
		SetState(0, "Hidding")
	elseif IsDeploying then
		SetState(0, "Deploying")
	elseif IsDropped then
		SetState(0, "Dropped")
	end
end

function ShownExit()
	DisplayCursor = 1
	PrevIdleVelocity = nil

	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Lure_Idle")
end

function HiddingUpdate()
	if this.HiddingDuration ~= 0 then
		DisplayCursor = math.max(DisplayCursor - CurrentDT / this.HiddingDuration, 0)
	else
		DisplayCursor = 0
	end

	if IsEnabled then
		SetState(0, "Showing")
	elseif DisplayCursor <= 0 then
		SetState(0, "Hidden")
	end
end

function DeployingEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Inflate")
	SetIsTryingToUseFinalCapsule(true)
end

function DeployingUpdate()
	if this.DeployingDuration ~= 0 then
		DeployingCursor = math.min(DeployingCursor + CurrentDT / this.DeployingDuration, 1)
	else
		DeployingCursor = 1
	end

	UpdateGrowingCapsules()

	if IsDropped then
		SetState(0, "Dropped")
	elseif not IsDeploying then
		SetState(0, "Undeploying")
	end
end

function UndeployingEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Deflate")
end

function UndeployingUpdate()
	if this.UndeployingDuration ~= 0 then
		DeployingCursor = math.max(DeployingCursor - CurrentDT / this.UndeployingDuration, 0)
	else
		DeployingCursor = 0
	end

	if IsDropped then
		SetState(0, "Dropped")
	elseif IsDeploying then
		SetState(0, "Deploying")
	elseif DeployingCursor <= 0 then
		SetState(0, "Shown")
	end
end

function UndeployingExit()
	if not IsDeploying and not IsDropped then
		SetIsTryingToUseFinalCapsule(false)
	end
end

function DroppedEnter()
	LUA_AddFlags(2)

	DisplayCursor = 1
	DeployingCursor = 1
	DroppedTimestamp = _CScript.S06610442268839753174928102349857039842()
	DroppedTime = 0

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Spawn")
	_EngineFuncs[212](this.MotionID, true)
	ApplyWormholeForcefieldIfNeeded()
	AddIntel()
	_CScript.S081711314575663194671414023498570(this.SceneMediaIndex)

	if IsDroppedFromArmory and PuppetWidget then
		PuppetWidget.SetVisibleInMirror(false)
	end

	if PID_GetRealLocalPlayerID() == OwnerPlayerID then
		OutlineColor = Vector4(1, 1, 1, 1)

		if TeamID then
			local teamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", TeamID)
			OutlineColor = teamMedia.IntelColorFactor
		end

		OutlineColor.w = 0.01
	end
end

function DroppedUpdate()
	UpdateGrowingCapsules()
	ApplyWormholeForcefieldIfNeeded()
	AddIntel()

	DroppedTime = DroppedTime + CurrentDT
	ExplosionDetectionRequests = nil

	if DesiredExplosionTimestamp then
		if _CScript.S06610442268839753174928102349857039842() < DesiredExplosionTimestamp then
			SetState(0, "PreExplosion")
		else
			SetState(0, "Explosion")
		end
	elseif EMPSENSITIVE_IsEMPed() then
		SetState(0, "Canceling", {
			FromEMP = true
		})
	elseif IsCanceled then
		SetState(0, "Canceling")
	elseif this.ExplosionTriggerRadius and this.ExplosionTriggerRadius > 0 then
		local motionMatrix = _FFILocalFuncs[78](this.MotionID)
		local detectionPos = motionMatrix.T + motionMatrix.J * GetFinalCenterOffset()

		if OwnerLua then
			ExplosionDetectionRequests = {
				FirstDetectionRequestID = LaunchIsPlayerInDetectionRadius(OwnerLua, detectionPos, this.ExplosionTriggerMinDistanceFromOwner, true),
				SecondDetectionRequestID = LaunchArePlayersInDetectionRadius(detectionPos, this.ExplosionTriggerRadius, OwnerPlayerID),
				ThirdDetectionRequestID = LaunchAreLuresInDetectionRadius(detectionPos, this.ExplosionTriggerRadius, this.MotionID),
				IsOwnerAlive = _EngineFuncs[352](OwnerLua, 17),
				OwnerPlayerID = OwnerPlayerID
			}
		end
	end
end

function OnReceiveDetectionResult(detectionResults, hasDetectedPlayer)
	if ExplosionDetectionRequests then
		if detectionResults then
			local isPlayerInDetectionRadius = false

			for _, _ in pairs(detectionResults[ExplosionDetectionRequests.FirstDetectionRequestID]) do
				isPlayerInDetectionRadius = true

				break
			end

			local arePlayersInDetectionRadius = false

			for _, _ in pairs(detectionResults[ExplosionDetectionRequests.SecondDetectionRequestID]) do
				arePlayersInDetectionRadius = true

				break
			end

			if not arePlayersInDetectionRadius then
				for lua, _ in pairs(detectionResults[ExplosionDetectionRequests.ThirdDetectionRequestID]) do
					local playerID = _EngineFuncs[357](lua, "OwnerPlayerID")

					if playerID and OwnerPlayerID and (not INTERNAL_AreOnSameTeam(OwnerPlayerID, playerID) or TeamID == TEAM_MEDIA_COLOR_GREY and playerID ~= OwnerPlayerID) and _EngineFuncs[357](lua, "IsDropped") then
						arePlayersInDetectionRadius = true

						break
					end
				end
			end

			if (not isPlayerInDetectionRadius or not ExplosionDetectionRequests.IsOwnerAlive) and arePlayersInDetectionRadius then
				TriggerExplosion(ExplosionDetectionRequests.OwnerPlayerID)
			end
		end

		ExplosionDetectionRequests = nil
	end
end

function DroppedExit()
	RemoveIntel()

	OutlineColor = nil
	ForceReachTargetUntilTimestamp = nil
	DroppedTime = nil
	ExplosionDetectionRequests = nil
end

local CancelingDuration = nil

function CancelingEnter(param)
	if param and param.FromEMP then
		CancelingDuration = this.CancelingDuration * 2
	else
		CancelingDuration = this.CancelingDuration
	end
end

function CancelingUpdate()
	if CancelingDuration ~= 0 then
		DisplayCursor = math.max(DisplayCursor - CurrentDT / CancelingDuration, 0)
	else
		DisplayCursor = 0
	end

	if DisplayCursor <= 0 then
		SetState(0, "Destroy")
	end
end

function CancelingExit()
	CancelingDuration = nil
end

function DestroyEnter()
	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)

	DestroyStateTime = 0
end

function DestroyUpdate()
	if DestroyStateTime > 0.5 then
		_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", this.SceneId)
	else
		DestroyStateTime = DestroyStateTime + CurrentDT
	end
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) / (factor + dt)
end

function PreExplosionEnter()
	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)
end

function PreExplosionUpdate()
	local targetCursor = 1 - math.min(math.max(0, (DesiredExplosionTimestamp - _CScript.S06610442268839753174928102349857039842()) / this.TimeToExplodeAfterDamage), 1)
	PreExplosionCursor = DampIIR(PreExplosionCursor, targetCursor, 0.01, CurrentDT)

	if DesiredExplosionTimestamp and DesiredExplosionTimestamp < _CScript.S06610442268839753174928102349857039842() then
		SetState(0, "Explosion")
	end
end

function ExplosionEnter()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		local motionMatrix = _FFILocalFuncs[78](this.MotionID)
		local position = motionMatrix.T + motionMatrix.J * GetFinalCenterOffset()
		local damageInfos = nil

		if this.DamageMultiplicatorOnOwner and OwnerPlayerID then
			damageInfos = {
				MultiplicatorByPlayerID = {
					[OwnerPlayerID] = this.DamageMultiplicatorOnOwner
				}
			}
		end

		DoExplosion(position, 0.5 * this.ExplosionRadius, this.ExplosionRadius, this.ExplosionMinDamage, this.ExplosionMaxDamage, 1, nil, "Play_Wea_Lure_Explosion", nil, damageInfos)
	end

	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)
end

function ExplosionUpdate()
	SetState(0, "Destroy")
end
