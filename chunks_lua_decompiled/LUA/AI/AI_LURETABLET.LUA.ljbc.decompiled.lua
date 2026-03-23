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
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_EASING.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")
dofile(".\\LUA\\AI\\LIB_COOLDOWN.LUA")
dofile(".\\LUA\\AI\\LIB_WEAPON.LUA")

MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_ARC = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_ARCS.LUA")
MAN_HUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")

function GetOwner()
	return OwnerPlayerID
end

function PreloadAI(object)
	this = object
	LurePreloadedId = PreloadTemplate(this, this.LureTemplateName, nil, OnLureSpawned)

	PreloadWeaponLib()

	return MediasToPreload
end

function InitAI(object)
	this = object

	LIB_Init()
	COOLDOWN_AddCallback(OnCooldownChange)
	initTeamColor(this.TeamColorNodes or {}, this.TeamColorTransparencyNodes)

	this.ShowingDuration = this.ShowingDuration or 0.25
	this.HiddingDuration = this.HiddingDuration or 0.25
	this.DeployingDuration = this.DeployingDuration or 0.25
	this.UndeployingDuration = this.UndeployingDuration or 0.25
	this.DroppingDuration = this.DroppingDuration or 0.25
	this.CooldownDuration = this.CooldownDuration
	this.BalloonOffsetFromTabletAnchor = this.BalloonOffsetFromTabletAnchor or Vector4(0, 0, 12.5)
	this.AllowedLuresCountMax = math.max(this.AllowedLuresCountMax or 1, 1)
	this.DeployingDistance = this.DeployingDistance or 2
	DisplayCursor = 0
	DeployingCursor = 0
	DroppingCursor = 0
	IsDeployingDesired = false
	IsGrabbed = false
	IsEnabled = false
	CurrentDT = 0
	IsSpawningLure = false
	SpawnedLureSceneID = nil
	SpawnedLureLua = nil
	SpawnedLureNetID = nil
	CurrentLureSceneID = nil
	CurrentLureLua = nil
	CurrentLureNetID = nil
	CurrentLureMotionID = nil
	OwnerLua = nil
	OwnerNetID = nil
	OwnerPlayerID = nil
	IsWaitingForReleaseDeployingInput = false
	DroppedLuresNetID = {}
	DroppedLuresNetIDWaitingForLua = {}
	DroppedLuresNetIDVersion = 0
	CurrentHandMatrix = nil
	CurrentDeployingBalloonReferentialOffset = Vector4()
	AnchorBoneIndex = _EngineFuncs[272](this.SceneMediaIndex, "LinePoint")
	WheelBoneIndex = _EngineFuncs[272](this.SceneMediaIndex, "Wheel")
	TriggerAnimIndex = nil

	for i = 0, _CScript.S080208042062110588248149023498570398425(this.SceneMediaIndex) - 1 do
		if _FFILocalFuncs[224](this.SceneMediaIndex, i) == "AddTrigger" then
			TriggerAnimIndex = i

			break
		end
	end

	_EngineFuncs[180](this.MotionID, true)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	SetState(0, "Idle")
	OnLuaEnd(function ()
		DestroyAllDroppedLures()

		if SpawnedLureSceneID then
			_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", SpawnedLureSceneID)
		end
	end)
end

function OnLureSpawned(sceneID, lua)
	SpawnedLureLua = lua
	SpawnedLureSceneID = sceneID
	SpawnedLureNetID = LUA_GetNetID(lua)
	IsSpawningLure = false

	if OwnerLua then
		_EngineFuncs[356](lua, "SetOwnerLua", OwnerLua)
	end

	_EngineFuncs[356](lua, "SetDurations", this.ShowingDuration, this.HiddingDuration, this.DeployingDuration, this.UndeployingDuration)

	if SpawnedLureNetID == CurrentLureNetID then
		local ballonReferentialMatrix = ComputeBallonReferentialMatrix()

		_EngineFuncs[356](lua, "SetTargetReferentialMatrix", ballonReferentialMatrix, true)
	end
end

function OnCooldownChange(isInCooldown, isCooldownPaused, totalTime, elapsedTime, wasInCooldown, wasCooldownPaused)
	if isInCooldown ~= wasInCooldown then
		if isInCooldown then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Loading")
		else
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Lure_Loading")
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Loading_End")
		end
	end
end

function UpdateAI()
	LIB_Update()
	updateTeamColorIllum()

	if CurrentTriggerPos and TriggerAnimIndex then
		local animDuration = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, TriggerAnimIndex)

		_FFILocalFuncs[222](this.SceneMediaIndex, TriggerAnimIndex, 0, CurrentTriggerPos * animDuration + 1, 0)
	end

	if NetProxy and not IsDestroyed then
		if _CScript.S06640856874094908125333102349857039842(this.NetID) then
			NetProxy.OwnerNetID = OwnerNetID
			NetProxy.CurrentLureNetID = CurrentLureNetID
			NetProxy.IsGrabbed = IsGrabbed
			NetProxy.IsEnabled = IsEnabled
			NetProxy.IsDeployingDesired = IsDeployingDesired
			NetProxy.DroppedLuresNetID = DroppedLuresNetID
			NetProxy.DroppedLuresNetIDVersion = DroppedLuresNetIDVersion
		else
			SetIsGrabbed(NetProxy.IsGrabbed)

			IsEnabled = NetProxy.IsEnabled
			IsDeployingDesired = NetProxy.IsDeployingDesired

			if NetProxy.OwnerNetID then
				OwnerNetID = NetProxy.OwnerNetID

				SetOwnerLua(_EngineFuncs[162](OwnerNetID))
			else
				SetOwnerLua(nil)
			end

			if NetProxy.CurrentLureNetID then
				CurrentLureNetID = NetProxy.CurrentLureNetID

				SetCurrentLureLua(_EngineFuncs[162](CurrentLureNetID))
			else
				SetCurrentLureLua(nil)
			end

			SyncDroppedLuresFromNetToLocal(NetProxy.DroppedLuresNetID, NetProxy.DroppedLuresNetIDVersion)
		end
	end

	if this.SndID and this.MotionID then
		local myMatrix = _FFILocalFuncs[78](this.MotionID)

		_CScript.S09070326096332005113306202349857039842514(this.SndID, myMatrix.T, myMatrix.K)
	end

	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	StateUpdate[0]()

	if _CScript.S06640856874094908125333102349857039842(this.NetID) == false then
		DeadReconing()
	end
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) * 1 / (factor + dt)
end

function ComputeBallonReferentialMatrix(reset)
	if reset then
		CurrentDeployingBalloonReferentialOffset = Vector4()

		return nil, nil
	end

	local tabletScale = _FFILocalFuncs[119](_EngineFuncs[285](this.SceneMediaIndex, this.Object))
	local tabletMatrix = _FFILocalFuncs[120](_FFILocalFuncs[78](this.MotionID), tabletScale)
	local tabletAnchorMatrix = _EngineFuncs[285](this.SceneMediaIndex, AnchorBoneIndex)
	local ballonGlobalMatrix = _FFILocalFuncs[125](Vector4(math.pi * 0.5))
	ballonGlobalMatrix.T = tabletAnchorMatrix.T + this.BalloonOffsetFromTabletAnchor * DisplayCursor

	if OwnerLua then
		local bodyCol = _EngineFuncs[352](OwnerLua, 13)

		if bodyCol then
			local bodyMat = _FFILocalFuncs[78](bodyCol)
			local forwardVector = _FFILocalFuncs[124](ballonGlobalMatrix.T - bodyMat.T, Vector4(0, 0, 1))
			ballonGlobalMatrix = _FFILocalFuncs[145](forwardVector, Vector4(0, 0, 1), ballonGlobalMatrix.T)
			ballonGlobalMatrix = _FFILocalFuncs[153](ballonGlobalMatrix, "I", math.pi * 0.5)
		end
	end

	if CurrentHandMatrix and (DeployingCursor > 0 or CurrentDeployingBalloonReferentialOffset:SqrNorm() > 0.1) then
		local targetPosition = tabletAnchorMatrix.T + tabletAnchorMatrix.J * this.DeployingDistance * 100

		if IsDeployingDesired then
			local newDeployingBalloonReferentialOffset = EaseOutCubic(DeployingCursor, Vector4(), targetPosition - ballonGlobalMatrix.T, 1)
			CurrentDeployingBalloonReferentialOffset = DampIIR(CurrentDeployingBalloonReferentialOffset, newDeployingBalloonReferentialOffset, 0.1, CurrentDT)
			ballonGlobalMatrix.T = ballonGlobalMatrix.T + CurrentDeployingBalloonReferentialOffset
		else
			local newDeployingBalloonReferentialOffset = EaseInCubic(DeployingCursor, Vector4(), targetPosition - ballonGlobalMatrix.T, 1)
			CurrentDeployingBalloonReferentialOffset = DampIIR(CurrentDeployingBalloonReferentialOffset, newDeployingBalloonReferentialOffset, 0.1, CurrentDT)
			ballonGlobalMatrix.T = ballonGlobalMatrix.T + CurrentDeployingBalloonReferentialOffset
		end
	end

	return ballonGlobalMatrix, tabletAnchorMatrix
end

function UpdatePostMotion()
	LIB_UpdatePostMotion()

	local isVisible = _CScript.S08271722344273189530440202349857039(this.SceneMediaIndex, this.Object)
	local ballonReferentialMatrix, tabletAnchorMatrix = ComputeBallonReferentialMatrix(not isVisible)

	if isVisible then
		_EngineFuncs[286](this.SceneMediaIndex)

		if CurrentLureLua and not IsInStates(0, "Drop") then
			_EngineFuncs[384](CurrentLureLua, "SetTargetReferentialMatrix", ballonReferentialMatrix)
		end

		local currentBalloonMatrix = ballonReferentialMatrix:Clone()

		if CurrentLureMotionID then
			currentBalloonMatrix = _FFILocalFuncs[78](CurrentLureMotionID)
		end

		currentBalloonMatrix = _FFILocalFuncs[153](currentBalloonMatrix, "I", -math.pi * 0.5)

		if DisplayCursor > 0.01 then
			local ropeRadius = 0.002
			local ropeToObjectRatio = 1 - DroppingCursor
			local m0 = _EngineFuncs[285](this.SceneMediaIndex, AnchorBoneIndex) * DisplayCursor * 20
			local m1 = currentBalloonMatrix * DisplayCursor * 20

			if (m0.T - m1.T):Norm() > 0.1 then
				local ropeIllum = 0.02

				_EngineFuncs[359](MAN_ARC, "DisplayArcMat", m0, m1, Vector4(1, 1, 1, 1) * 10, ropeRadius, ropeIllum, ropeToObjectRatio, Vector4(1, 1, 0, 1))
			end
		end
	end
end

function SetOwnerLua(ownerLua)
	if OwnerLua ~= ownerLua then
		if ownerLua then
			OwnerLua = ownerLua
			OwnerNetID = LUA_GetNetID(ownerLua)
			OwnerPlayerID = _EngineFuncs[352](ownerLua, 24)
		else
			OwnerLua = nil
			OwnerNetID = nil
			OwnerPlayerID = nil
		end

		if CurrentLureLua then
			_EngineFuncs[356](CurrentLureLua, "SetOwnerLua", ownerLua)
		end
	end
end

function SetCurrentLureLua(lureLua)
	if CurrentLureLua ~= lureLua then
		if lureLua then
			CurrentLureLua = lureLua
			CurrentLureSceneID = _EngineFuncs[357](lureLua, "this", "SceneId")
			CurrentLureNetID = LUA_GetNetID(lureLua)
			CurrentLureMotionID = LUA_GetMotionID(lureLua)

			ComputeBallonReferentialMatrix(true)
		else
			CurrentLureLua = nil
			CurrentLureSceneID = nil
			CurrentLureNetID = nil
			CurrentLureMotionID = nil
		end
	end
end

function SetIsGrabbed(isGrabbed)
	if IsGrabbed ~= isGrabbed then
		if isGrabbed then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Grab")
		else
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Release")
		end

		IsGrabbed = isGrabbed
	end
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandJustGrab(hand, playerLua)
	SetOwnerLua(playerLua)
	SetIsGrabbed(true)
	setTeamColorFromPlayer(OwnerPlayerID)
	switchTeamColorIllum(true)
end

function OnHandGrabbed(hand, _, _, playerLua, tryingtograb, trigpos, inputParams)
	NET_SetMasterPrio(10)

	CurrentTriggerPos = trigpos

	if IsWaitingForReleaseDeployingInput and not INPUT_IsButtonPressed(hand, 8, inputParams) then
		IsWaitingForReleaseDeployingInput = false
	end

	if INPUT_IsButtonJustPressed(hand, 8, inputParams) and not CanDeploy() then
		IsWaitingForReleaseDeployingInput = true

		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Lure_Unavailable")
		LBW_LaunchShakeHand(hand)
	end

	IsDeployingDesired = not IsWaitingForReleaseDeployingInput and INPUT_IsButtonPressed(hand, 8, inputParams)
	CurrentHandMatrix = _EngineFuncs[352](playerLua, 8)[hand]

	if hand == 1 then
		CurrentHandMatrix = _FFILocalFuncs[153](CurrentHandMatrix, "J", math.pi)
	end
end

function OnHandUngrab(hand, constraint, motionHand)
	CurrentTriggerPos = nil

	switchTeamColorIllum(false)
	SetIsGrabbed(false)

	IsDeployingDesired = false
	IsWaitingForReleaseDeployingInput = false
	CurrentHandMatrix = nil
end

function OnSlotAttach(slotId, playerLua)
	SetOwnerLua(playerLua)
end

function OnDisablingChanged(disabled)
	switchTeamColorIllum(not disabled)
end

function OnArmoryExit()
	DestroyLureFromArmory()
end

function OnArmorySwitchPanel()
	DestroyLureFromArmory(true)
end

function DestroyLureFromArmory(cancel)
	for i = #DroppedLuresNetID, 1, -1 do
		local droppedLureLua = _EngineFuncs[162](DroppedLuresNetID[i])

		if droppedLureLua and _EngineFuncs[357](droppedLureLua, "GetIsDroppedFromArmory") then
			if cancel then
				_EngineFuncs[356](droppedLureLua, "CancelMe")
			else
				_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", _EngineFuncs[357](droppedLureLua, "this", "SceneId"))
			end

			RemoveDroppedLure(droppedLureLua)
		end
	end
end

function IsReady()
	return CurrentLureLua ~= nil and not DISABLINGWP_IsDisabled() and not COOLDOWN_IsInCooldown()
end

function CanDeploy()
	return not IsInStates(0, "Drop") and IsReady()
end

function AddDroppedLure(droppedLureLua)
	local droppedLureNetID = LUA_GetNetID(droppedLureLua)

	table.insert(DroppedLuresNetID, droppedLureNetID)

	DroppedLuresNetIDVersion = DroppedLuresNetIDVersion + 1

	_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", droppedLureLua, "RemoveDroppedLure", droppedLureLua, true)
end

function RemoveDroppedLure(droppedLureLua, fromDestroyCallback)
	local droppedLureNetID = LUA_GetNetID(droppedLureLua)

	for k, v in ipairs(DroppedLuresNetID) do
		if v == droppedLureNetID then
			if not fromDestroyCallback then
				_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", droppedLureLua, "RemoveDroppedLure")
			end

			table.remove(DroppedLuresNetID, k)

			DroppedLuresNetIDVersion = DroppedLuresNetIDVersion + 1

			break
		end
	end

	for k, v in ipairs(NetProxy.DroppedLuresNetID) do
		if v == droppedLureNetID then
			table.remove(NetProxy.DroppedLuresNetID, k)

			break
		end
	end
end

function DestroyAllDroppedLures()
	for k, v in ipairs(DroppedLuresNetID) do
		local droppedLureLua = _EngineFuncs[162](v)

		if droppedLureLua then
			_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", droppedLureLua, "RemoveDroppedLure")
			_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", _EngineFuncs[357](droppedLureLua, "this", "SceneId"))
		end
	end

	DroppedLuresNetID = {}
	DroppedLuresNetIDVersion = DroppedLuresNetIDVersion + 1
end

function DestroyDroppedLure(droppedLureNetID)
	local droppedLureLua = _EngineFuncs[162](droppedLureNetID)

	if droppedLureLua then
		_EngineFuncs[356](droppedLureLua, "CancelMe")
		RemoveDroppedLure(droppedLureLua)
	elseif #DroppedLuresNetIDWaitingForLua > 0 then
		for k, v in ipairs(DroppedLuresNetIDWaitingForLua) do
			if v == droppedLureNetID then
				table.remove(DroppedLuresNetIDWaitingForLua, k)

				break
			end
		end
	end
end

function TryPopDroppedLure()
	if #DroppedLuresNetID > 0 then
		local droppedLureNetID = DroppedLuresNetID[1]

		DestroyDroppedLure(droppedLureNetID)
	end
end

function SyncDroppedLuresFromNetToLocal(netProxyDroppedLureNetID, netProxyDroppedLureNetIDVersion)
	if netProxyDroppedLureNetIDVersion ~= DroppedLuresNetIDVersion and netProxyDroppedLureNetIDVersion ~= nil then
		local tmpNetProxyDroppedLureNetID = netProxyDroppedLureNetID or {}
		local insertedLureNetID = {}

		for k, v in ipairs(tmpNetProxyDroppedLureNetID) do
			if DroppedLuresNetID[k] ~= v then
				table.insert(DroppedLuresNetID, k, v)
				table.insert(insertedLureNetID, v)
			end
		end

		if #tmpNetProxyDroppedLureNetID < #DroppedLuresNetID then
			for i = #DroppedLuresNetID, #tmpNetProxyDroppedLureNetID + 1, -1 do
				local droppedLureNetID = DroppedLuresNetID[i]
				local isInserted = false

				for k, v in ipairs(insertedLureNetID) do
					if droppedLureNetID == v then
						table.remove(insertedLureNetID, k)

						isInserted = true

						break
					end
				end

				if not isInserted then
					local droppedLureLua = _EngineFuncs[162](droppedLureNetID)

					if droppedLureLua then
						_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", droppedLureLua, "RemoveDroppedLure")
					end
				end

				table.remove(DroppedLuresNetID, i)
			end
		end

		if #DroppedLuresNetIDWaitingForLua > 0 then
			for i = #DroppedLuresNetIDWaitingForLua, 1, -1 do
				local droppedLureNetID = DroppedLuresNetIDWaitingForLua[i]
				local isStillWaiting = false

				for _, v in ipairs(tmpNetProxyDroppedLureNetID) do
					if droppedLureNetID == v then
						isStillWaiting = true

						break
					end
				end

				if not isStillWaiting then
					table.remove(DroppedLuresNetIDWaitingForLua, i)
				end
			end
		end

		for _, v in ipairs(insertedLureNetID) do
			local droppedLureLua = _EngineFuncs[162](v)

			if droppedLureLua then
				_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", droppedLureLua, "RemoveDroppedLure", droppedLureLua, true)
			else
				table.insert(DroppedLuresNetIDWaitingForLua, v)
			end
		end

		DroppedLuresNetIDVersion = netProxyDroppedLureNetIDVersion
	end

	if #DroppedLuresNetIDWaitingForLua > 0 then
		for i = #DroppedLuresNetIDWaitingForLua, 1, -1 do
			local droppedLureLua = _EngineFuncs[162](DroppedLuresNetIDWaitingForLua[i])

			if droppedLureLua then
				_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", droppedLureLua, "RemoveDroppedLure", droppedLureLua, true)
				table.remove(DroppedLuresNetIDWaitingForLua, i)
			end
		end
	end
end

function IsSpaceFreeToCreateTheLure()
	local isSpaceFree = false

	if SpaceFreeQuery then
		if _CScript.S09170199977691478543139802349857039842() - SpaceFreeQuery.Frame <= 1 then
			isSpaceFree = true
			local results = _EngineFuncs[181]({
				SpaceFreeQuery.Query
			})

			for query, result in pairs(results) do
				local excludedMotionIds = OwnerLua and _EngineFuncs[357](OwnerLua, "GetAllConnectedMotionIDs") or {}

				table.insert(excludedMotionIds, this.MotionID)

				for _, v in ipairs(result) do
					local isHitExcluded = false
					local i = 1

					while i <= #excludedMotionIds and not isHitExcluded do
						if v.MediaIndex == excludedMotionIds[i] then
							isHitExcluded = true
						end

						i = i + 1
					end

					if not isHitExcluded then
						isSpaceFree = false

						break
					end
				end
			end
		end

		SpaceFreeQuery = nil
	end

	if not isSpaceFree then
		local anchorMatrix = _EngineFuncs[285](this.SceneMediaIndex, AnchorBoneIndex)
		local halfSegment = 7.5
		local radius = 6
		local banking = Vector4(0, 0, halfSegment)
		local center = anchorMatrix.T + banking
		local scale = 0.75
		local query = _FFILocalFuncs[42](center, banking * scale, radius * scale, 100, 4294967295.0)
		SpaceFreeQuery = {
			Frame = _CScript.S09170199977691478543139802349857039842(),
			Query = query
		}
	end

	return isSpaceFree
end

function IdleEnter()
	DisplayCursor = 0
	DeployingCursor = 0
	DroppingCursor = 0
end

function IdleUpdate()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		if SpawnedLureLua == nil and not IsSpawningLure then
			local balloonReferentialMatrix = ComputeBallonReferentialMatrix()

			InstanciateTemplateNet(this.World, LurePreloadedId, balloonReferentialMatrix)

			IsSpawningLure = true
		end

		if not CurrentLureLua and SpawnedLureLua then
			SetCurrentLureLua(SpawnedLureLua)
		end
	end

	if IsGrabbed and IsReady() and IsSpaceFreeToCreateTheLure() then
		SetState(0, "Showing")
	end
end

function ShowingEnter()
	local ballonReferentialMatrix = ComputeBallonReferentialMatrix()

	_EngineFuncs[356](CurrentLureLua, "SetTargetReferentialMatrix", ballonReferentialMatrix, true)
	_EngineFuncs[356](CurrentLureLua, "SetIsEnabled", true)
end

function ShowingUpdate()
	if this.ShowingDuration ~= 0 then
		DisplayCursor = math.min(DisplayCursor + CurrentDT / this.ShowingDuration, 1)
	else
		DisplayCursor = 1
	end

	if not IsGrabbed then
		SetState(0, "Hidding")
	elseif DisplayCursor >= 1 then
		SetState(0, "Shown")
	end
end

function IsLockedBehindWall()
	if not CurrentLureMotionID then
		return false
	end

	local lurePosition = _FFILocalFuncs[79](CurrentLureMotionID)
	local anchorPosition = _FFILocalFuncs[79](this.MotionID)
	local distanceFromAnchor = (lurePosition - anchorPosition):Norm()

	if distanceFromAnchor < 75 then
		return false
	end

	if distanceFromAnchor < 1000 then
		local isBehindWall = false

		if BehindWallQuery then
			if _CScript.S09170199977691478543139802349857039842() - BehindWallQuery.Frame <= 1 then
				local results = _EngineFuncs[181]({
					BehindWallQuery.Query
				})

				for query, result in pairs(results) do
					if #result > 0 then
						isBehindWall = true

						break
					end
				end
			end

			BehindWallQuery = nil
		end

		if not isBehindWall then
			local diffPosition = lurePosition - anchorPosition
			local distance = diffPosition:Norm()
			local query = _FFILocalFuncs[56](anchorPosition, diffPosition:Normalize(), distance, 1, 64)
			BehindWallQuery = {
				Frame = _CScript.S09170199977691478543139802349857039842(),
				Query = query
			}
		end

		return isBehindWall
	end

	return true
end

function ShownEnter()
	DisplayCursor = 1
end

function ShownUpdate()
	if DISABLINGWP_IsDisabled() then
		SetState(0, "Hidding")
	elseif IsLockedBehindWall() then
		SetState(0, "Hidding")
	elseif IsDeployingDesired then
		SetState(0, "Deploying")
	end
end

function HiddingEnter()
	_EngineFuncs[356](CurrentLureLua, "SetIsEnabled", false)
end

function HiddingUpdate()
	if this.HiddingDuration ~= 0 then
		DisplayCursor = math.max(DisplayCursor - CurrentDT / this.HiddingDuration, 0)
	else
		DisplayCursor = 0
	end

	if IsGrabbed and IsReady() then
		SetState(0, "Showing")
	elseif DisplayCursor <= 0 then
		SetState(0, "Idle")
	end
end

function DeployingEnter()
	_EngineFuncs[356](CurrentLureLua, "SetIsDeploying", true)
end

function DeployingUpdate()
	if this.DeployingDuration ~= 0 then
		DeployingCursor = math.min(DeployingCursor + CurrentDT / this.DeployingDuration, 1)
	else
		DeployingCursor = 1
	end

	if WheelBoneIndex and WheelBoneIndex > 0 then
		local speed = math.pi * 10
		local matrix = _FFILocalFuncs[97](this.SceneMediaIndex, WheelBoneIndex)
		matrix = _FFILocalFuncs[153](matrix, "K", -speed * CurrentDT)

		_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, WheelBoneIndex, matrix)
	end

	if not IsDeployingDesired or IsLockedBehindWall() then
		SetState(0, "Undeploying")
	elseif DeployingCursor >= 1 then
		SetState(0, "Drop")
	end
end

function DeployingExit()
	_EngineFuncs[356](CurrentLureLua, "SetIsDeploying", false)
end

function UndeployingUpdate()
	if this.UndeployingDuration ~= 0 then
		DeployingCursor = math.max(DeployingCursor - CurrentDT / this.UndeployingDuration, 0)
	else
		DeployingCursor = 0
	end

	if WheelBoneIndex and WheelBoneIndex > 0 then
		local speed = math.pi * 10
		local matrix = _FFILocalFuncs[97](this.SceneMediaIndex, WheelBoneIndex)
		matrix = _FFILocalFuncs[153](matrix, "K", speed * CurrentDT)

		_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, WheelBoneIndex, matrix)
	end

	if DeployingCursor <= 0 then
		SetState(0, "Shown")
	end
end

function DropEnter()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		if this.AllowedLuresCountMax <= #DroppedLuresNetID then
			TryPopDroppedLure()
		end

		AddDroppedLure(CurrentLureLua)
	end

	local droppedFromArmory = false

	if OwnerLua then
		droppedFromArmory = LUA_IsFlagPresent(OwnerLua, 16)
	end

	DroppingCursor = 0

	_EngineFuncs[356](CurrentLureLua, "SetIsDropped", true, droppedFromArmory)
end

function DropUpdate()
	if this.DroppingDuration ~= 0 then
		DroppingCursor = math.min(DroppingCursor + CurrentDT / this.DroppingDuration, 1)
	else
		DroppingCursor = 1
	end

	if WheelBoneIndex and WheelBoneIndex > 0 then
		local speed = math.pi * 10
		local matrix = _FFILocalFuncs[97](this.SceneMediaIndex, WheelBoneIndex)
		matrix = _FFILocalFuncs[153](matrix, "K", speed * CurrentDT)

		_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, WheelBoneIndex, matrix)
	end

	if DroppingCursor >= 1 then
		SetState(0, "Idle")
	end
end

function DropExit()
	if CurrentLureNetID == SpawnedLureNetID then
		SpawnedLureLua = nil
		SpawnedLureSceneID = nil
		SpawnedLureNetID = nil
	end

	COOLDOWN_Start(this.CooldownDuration * 1000)

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		IsWaitingForReleaseDeployingInput = true
	end

	SetCurrentLureLua(nil)
end
