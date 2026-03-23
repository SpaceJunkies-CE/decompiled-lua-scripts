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

dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\Curve2D.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile("./LUA/TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_LIFEBAR.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")

local TEXT_SCALE_FACTOR = 0.4
local TEXT_OFFSET_FACTOR = 1 / TEXT_SCALE_FACTOR
local LogoObjectiveDefend, LogoObjectiveDefendSmall, LogoObjectiveAttack, LogoObjectiveAttackSmall, LogoObjectiveReach, LogoDamageLocatorFrontal, LogoArrowObjective, LogoDamageLocatorArrow, FontMediaIndex, ProjectionMat, InverseProjectionMat = nil
CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
GAME_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local ShaderLifebar = _EngineFuncs[292]([[
	float4 R = 0;
	float2 TXC = TexCoord;
	R = FETCHCLAMP_B(tx0, TXC);
	R.a = length(R.rgb) * 0.66 * vector0.a;

	RETURN(R);
]])
local ElectricShader = _EngineFuncs[292]([[
	float time = vector0.x;
	float speed = 0.5;
	float tiling = 2.5;

	// low frequencies
	float2 txc = TexCoord.xy * 0.0065 * tiling + float2(1, 1) * time * 0.000014 * speed;
	float low = FETCH_B(tx0, txc);
	float sum = low;
	txc = TexCoord.xy * 0.0075 * tiling + float2(-0.15, 0.75) * time * 0.00002 * speed;
	sum += 0.5 * FETCH_B(tx0, txc);

	// hight frequencies
	txc = TexCoord.xy * 0.01 * tiling + float2(-0.38, -0.4) * time * 0.00015 * speed;
	sum += 0.4 * FETCH_B(tx0, txc);
	txc = TexCoord.xy * 0.03 * tiling + float2(0.1, -0.2) * time * 0.0002 * speed;
	sum += 0.35 * FETCH_B(tx0, txc);
	sum /= (1 + 0.5 + 0.4 + 0.35);
	
	float4 R = pow(1 - (2 * abs(sum - 0.5)), 30);
	R *= float4(0.1, 0.1, 1, 1);
	float4 burst = R * pow(low, 4);
	R = R * 0.5 + burst * 15;
	
	R.a = length(R.rbg);

	// radial mask
	float mask = 2 * (saturate(0.5 - length(float2(TexCoord.x, TexCoord.y * 1.3) - 0.5)));
	R.a *= mask;
	//R = mask;

	RETURN(R);
]])
local Slave3Cs = {}

function RegisterSlave3C(Params)
	local playerName = Params.PlayerName
	local teamID = Params.TeamID
	local isOnMyTeam = Params.IsOnMyTeam
	local luaIndexAI3C = Params.LuaIndexAI3C
	local sceneMediaIndex = Params.SceneMediaIndex
	local objectIndex = Params.ObjectIndex
	local overrideLifebar = Params.OverrideLifebar
	local ownerLUA = Params.OwnerLUA
	local peerID = Params.PeerID
	local isLure = Params.IsLure
	local maxLife = Params.MaxLife
	local maxArmor = Params.MaxArmor
	local outOfViewOffset = Params.OutOfViewOffset or Vector4(0, -100, 0, 0)
	local enableOutOfView = Params.EnableOutOfView

	if enableOutOfView == nil then
		enableOutOfView = true
	end

	local isBot = Params.IsBot

	if isBot == nil then
		isBot = false
	end

	outOfViewOffset.w = 0
	local lifebarData = overrideLifebar

	if not lifebarData and peerID ~= nil then
		lifebarData = CreateLifebarData()
	end

	if lifebarData and not overrideLifebar then
		SetMaxLifeArmor(lifebarData, maxLife, maxArmor)
	end

	local copyLifebar = overrideLifebar ~= nil and true or false
	local voipTexture = nil

	if not isBot then
		voipTexture = Params.VOIPTexture or peerID ~= nil and _EngineFuncs[357](MAN_VOIP, "GetSpeakerTexture", PID_GetPeerMaster(peerID))
	end

	local _, parentName, _ = _EngineFuncs[365](1)
	local entrySlave3C = {
		IsFrozen = false,
		Layer = -1,
		UseZ = false,
		FadeOutAlpha = -1,
		FadeOutTime = 200,
		FadeInAmplitudeFactor = 1,
		DontForceShowInCastMode = false,
		IsAwoke = true,
		FadeInDetectionTimer = -1,
		FadeInLifebarTimer = -1,
		VOIPAlpha = 0,
		ForceShow = false,
		IsAlive = true,
		HideAdditionalIcon = false,
		VOIPAlphaTarget = 0,
		IsDetected = false,
		ShowHUD = false,
		PlayerName = playerName,
		LuaIndexAI3C = luaIndexAI3C,
		SceneMediaIndex = sceneMediaIndex,
		ObjectIndex = objectIndex,
		LifebarData = lifebarData,
		CopyLifebar = copyLifebar,
		PeerID = peerID,
		IsLure = isLure,
		OutOfViewOffset = outOfViewOffset,
		OwnerLUA = ownerLUA,
		VOIPTexture = voipTexture,
		DebugName = tostring(parentName),
		EnableOutOfView = enableOutOfView
	}

	if entrySlave3C.LifebarData and not entrySlave3C.CopyLifebar then
		entrySlave3C.LifebarData.FeedbackRatio = 0.33
	end

	Slave3Cs[luaIndexAI3C] = entrySlave3C

	SetSlave3CTeamID(luaIndexAI3C, teamID, isOnMyTeam)
	SetSlave3CIsDetected(luaIndexAI3C, isOnMyTeam, true)
	SetSlave3CStatus(peerID)

	if peerID ~= nil then
		Slave3C_FromPidToLua[peerID] = luaIndexAI3C
	end
end

function SetSlave3C_EnableOutOfView(luaIndexAI3C, bIsEnable)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if not slave3C then
		_EngineFuncs[351]("SetSlave3C_EnableOutOfView invalid slave lua")

		return
	end

	if bIsEnable == nil then
		bIsEnable = true
	end

	slave3C.EnableOutOfView = bIsEnable
end

function ResetAllForceShow()
	for _, slave3C in pairs(Slave3Cs) do
		slave3C.ForceShow = false
	end
end

function SetSlave3C_ForceShow(luaIndexAI3C, bForce, _sOverridePlayerName)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if not slave3C then
		local additionalInfos = ""

		if luaIndexAI3C then
			additionalInfos = ":" .. _EngineFuncs[295](luaIndexAI3C)
		end

		_EngineFuncs[351]("SetSlave3C_ForceShow invalid slave lua(", luaIndexAI3C, additionalInfos, ")")

		return
	end

	slave3C.ForceShow = bForce or false
	slave3C.OverridePlayerName = _sOverridePlayerName
end

function GetLifebarDataSlave3C(luaIndexAI3C)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if not slave3C then
		_EngineFuncs[351]("Trying to access lifebar data on invalid slave")

		return nil
	end

	return slave3C.LifebarData
end

function HasSlave3CIntel(luaIndexAI3C)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if not slave3C then
		_EngineFuncs[351]("Trying to access intel info on invalid slave")

		return false
	end

	local alpha = GetAlphaSlave3C(slave3C)

	return alpha > 0
end

function UnregisterSlave3C(luaIndexAI3C)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C then
		if slave3C.PeerID ~= nil then
			Slave3C_FromPidToLua[slave3C.PeerID] = nil
		end

		if slave3C.LifebarData and not slave3C.CopyLifebar then
			DestroyLifebar(slave3C.LifebarData)
		end
	end

	Slave3Cs[luaIndexAI3C] = nil
end

PlayersStatus = {}

function SetSlave3CStatus(peerID, status)
	if not peerID then
		return
	end

	status = status or 0
	PlayersStatus[peerID] = status
end

PlayersAdditionalIcons = {}

function SetSlave3CAdditionalIcons(PeerID, MediaLeft, MediaRight, UseColorShaderLeft, UseColorShaderRight)
	if not PeerID then
		return
	end

	PlayersAdditionalIcons[PeerID] = {
		MediaL = MediaLeft,
		MediaR = MediaRight,
		ColorShaderLeft = UseColorShaderLeft,
		ColorShaderRight = UseColorShaderRight
	}
end

function SetSlave3CHideAdditionalIcons(LUA, bHide)
	local slave3C = Slave3Cs[LUA]

	if not slave3C then
		return
	end

	bHide = bHide or false
	slave3C.HideAdditionalIcon = bHide
end

function SetSlave3CIsEMPed(luaIndexAI3C, bIsEMPed)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if not slave3C then
		_EngineFuncs[351]("Trying to set EMP state on invalid slave")

		return nil
	end

	slave3C.IsEMPed = bIsEMPed
end

TeamStatus = {}
DefaultStatus = nil

function SetStatusForTeam(teamID, status, _allOtherTeamsStatus)
	status = status or 0
	TeamStatus[teamID] = status

	if _allOtherTeamsStatus then
		DefaultStatus = _allOtherTeamsStatus
	end
end

function SetSlave3CLifeRatio(luaIndexAI3C, lifeRatio, armorRatio)
	armorRatio = armorRatio or 1
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil and slave3C.LifebarData and not slave3C.CopyLifebar then
		SetLifebarDataRatio(slave3C.LifebarData, lifeRatio, armorRatio)
	end
end

function SetSlave3CInvincibleState(luaIndexAI3C, isInvincible)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil and slave3C.LifebarData and not slave3C.CopyLifebar then
		SetInvincibleFeedback(slave3C.LifebarData, isInvincible)

		if not isInvincible and slave3C.IsInvincible then
			slave3C.FadeInLifebarTimer = 200
		end

		slave3C.IsInvincible = isInvincible
	end
end

function SetSlave3CLayer(luaIndexAI3C, layer)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil then
		layer = layer or -1
		slave3C.Layer = layer
	end
end

function SetSlave3DShowHud(luaIndexAI3C, ShowHUD)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil then
		slave3C.ShowHUD = ShowHUD
	end
end

local CurrentLayer = -1

function SetLocalLayer(layer)
	CurrentLayer = layer or -1
end

function GetSlave3COutlineState(luaIndexAI3C)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil then
		return slave3C.UseOutline
	end

	return nil
end

function SetSlave3COutlineState(luaIndexAI3C, state)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil then
		slave3C.UseOutline = state
	end
end

function SetSlave3CForceHideOutline(luaIndexAI3C, bForceHide)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil then
		slave3C.ForceHideOutline = bForceHide
	end
end

function ForceHideOutlines(bForceHide)
	ForceHideOutlinesVal = bForceHide
end

function SetSlave3CAliveState(luaIndexAI3C, state, deadIcon, _PeerID, _UseZ)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil and slave3C.IsAlive ~= state then
		if _UseZ == nil then
			_UseZ = false
		end

		local overrideFadeInDetectionTimer = nil

		if _PeerID then
			for lua, slave in pairs(Slave3Cs) do
				if slave.PeerID == _PeerID then
					overrideFadeInDetectionTimer = slave.FadeInDetectionTimer
				end
			end
		end

		slave3C.IsAlive = state

		if not state then
			slave3C.DeadIcon = deadIcon
			local position = _EngineFuncs[285](slave3C.SceneMediaIndex, slave3C.ObjectIndex).T

			_EngineFuncs[356](SOUND_MANAGER, "LaunchSound", "Play_UI_Intel_PlayerKilled", position, 1050)

			slave3C.UseZ = _UseZ
			slave3C.FadeInDetectionTimer = _UseZ and -1 or overrideFadeInDetectionTimer or 650
		else
			slave3C.UseZ = false
		end
	end
end

function SetSlave3CAwokeState(luaIndexAI3C, state)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil and slave3C.IsAwoke ~= state then
		slave3C.IsAwoke = state
	end
end

function SetSlave3CTeamID(luaIndexAI3C, teamID, isOnMyTeam, _teamMedia)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil then
		slave3C.TeamID = teamID
		slave3C.IsOnMyTeam = isOnMyTeam
		local teamMedia = _teamMedia or _EngineFuncs[359](MAN_PLAYER_INFO, "GetTeamMediaByTeam", teamID)
		slave3C.TeamMedia = teamMedia
	end
end

function SetSlave3CIsDetected(luaIndexAI3C, isDetected, immediate, preDetectionTimer, _fadeTime, _fadeInAmplitudeFactor)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil then
		if isDetected then
			local position = _EngineFuncs[285](slave3C.SceneMediaIndex, slave3C.ObjectIndex).T

			if not ForcePlayerIntels then
				_EngineFuncs[356](SOUND_MANAGER, "LaunchSound", "Play_UI_Intel_PlayerDetected", position, 1050)
			end

			slave3C.FadeInDetectionTimer = 650
			slave3C.FadeOutAlpha = -1
			slave3C.IsDetected = true
			slave3C.FadeInAmplitudeFactor = _fadeInAmplitudeFactor or 1
		else
			local time = _fadeTime or 200
			time = math.max(0, time)

			if immediate then
				time = -1
			end

			slave3C.FadeOutAlpha = time
			slave3C.FadeOutTime = time
			slave3C.FadeInDetectionTimer = -1
			slave3C.IsDetected = false
		end
	end
end

function SetSlave3CIsFrozen(luaIndexAI3C, isFrozen)
	local slave3C = Slave3Cs[luaIndexAI3C]

	if slave3C ~= nil then
		slave3C.IsFrozen = isFrozen

		if isFrozen then
			slave3C.IsDetected = false
			slave3C.FadeOutAlpha = -1
			slave3C.FadeInDetectionTimer = -1
		end
	end
end

local DamageLocators = {}

function GetDamageLocatorOutOfViewAngle(impactHeadSpace, impactWorldSpace, headMat, viewMat)
	local result = nil
	local isInFront = impactHeadSpace.z < 0
	local posHeadSpace = impactHeadSpace
	local posWorldSpace = impactWorldSpace:Clone()

	if not isInFront then
		local sight = -headMat.K
		local planeNormal = sight
		planeNormal.z = 0

		planeNormal:Normalize()

		local distancePointToPlane = DistancePointToPlane(planeNormal, headMat.T, posWorldSpace)
		posWorldSpace = posWorldSpace + 2 * distancePointToPlane * planeNormal
		posHeadSpace = viewMat * posWorldSpace
	end

	local posClipSpaceAverage = _FFILocalFuncs[211](ProjectionMat * posHeadSpace, Vector4(1, -1, -1, -1))
	local posNormalizedSpaceAverage = posClipSpaceAverage * 1 / posClipSpaceAverage.w
	local posNormalizedSpaceAverageVec2 = Vector2(posNormalizedSpaceAverage.x, posNormalizedSpaceAverage.y + 0.15)
	local isWithinViewRadius = posNormalizedSpaceAverageVec2:Norm() < 0.4
	local isVisible = isInFront and isWithinViewRadius

	if not isVisible then
		posNormalizedSpaceAverageVec2:Normalize()

		local cosAngle = posNormalizedSpaceAverageVec2.x
		local sinAngle = posNormalizedSpaceAverageVec2.y
		result = math.acos(cosAngle)

		if sinAngle < 0 then
			result = -result
		end
	end

	return result
end

function GetCullingResult(angle)
	if angle ~= nil then
		local count = #DamageLocators

		for i = 1, count do
			local damageLocator = DamageLocators[i]
			local cullingAngle = damageLocator.CullingAngle

			if cullingAngle ~= nil then
				local deltaAngle = math.abs(cullingAngle - angle)

				if math.pi < deltaAngle then
					deltaAngle = 2 * math.pi - deltaAngle
				end

				local offset = 0.75

				if deltaAngle < offset then
					return false
				end
			end
		end
	end

	return true
end

function AddDamageLocator(incidence, impactOrigin)
	impactOrigin = nil
	local headMat = _EngineFuncs[352](CAMERALUA, 1)

	if headMat == nil then
		return
	end

	local impactHeadSpace = Vector4()
	local viewMat = _FFILocalFuncs[159](headMat)
	incidence = incidence:Clone()
	incidence.w = 0
	local incidenceHeadSpace = viewMat * incidence

	if impactOrigin ~= nil then
		impactOrigin = impactOrigin:Clone()
		impactOrigin.w = 1
		impactHeadSpace = viewMat * impactOrigin
		incidenceHeadSpace = impactHeadSpace:Normalize()
		impactHeadSpace = incidenceHeadSpace * 60
		impactHeadSpace.w = 1
	else
		impactHeadSpace = IntersectionVectorSphere(60, incidenceHeadSpace)
		impactOrigin = headMat * impactHeadSpace
	end

	local angle = GetDamageLocatorOutOfViewAngle(impactHeadSpace, impactOrigin, headMat, viewMat)
	local cullingResult = GetCullingResult(angle)

	if cullingResult then
		local entryDamageLocator = {
			CullingAngle = angle,
			IncidenceHeadSpace = incidenceHeadSpace,
			ImpactHeadSpace = impactHeadSpace,
			Time = _CScript.S09231836102136961342571202349857039()
		}

		table.insert(DamageLocators, entryDamageLocator)
	end
end

local Objectives = {}

function RegisterObjective(luaIndex, sceneMediaIndex, objectIndex, objectiveType, positionOffset)
	positionOffset = positionOffset or Vector4()
	local entryObjective = {
		State = true,
		LuaIndex = luaIndex,
		SceneMediaIndex = sceneMediaIndex,
		ObjectIndex = objectIndex,
		PositionOffset = positionOffset,
		ObjectiveType = objectiveType
	}
	Objectives[luaIndex] = entryObjective
end

function UnregisterObjective(luaIndex)
	Objectives[luaIndex] = nil
end

function EnableObjective(luaIndex, state)
	local objective = Objectives[luaIndex]

	if objective ~= nil then
		objective.State = state
	end
end

local ObjectiveSets = {}

function RegisterObjectiveSet(luaIndex, microObjectives, defaultState)
	return
end

function UnregisterObjectiveSet(luaIndex)
	return
end

function SetObjectiveSetState(luaIndex, state)
	return
end

local Intels = {}
local IntelIDX = 0
PLAY_IN_TIMER = 650
FADE_OUT_TIMER = 1000

function RegisterIntel(Params)
	Params = Params or {}
	local worldOffset = Params.WorldOffset or Vector4()
	local outOfViewWorldOffset = Params.OutOfViewWorldOffset or worldOffset
	local _, parentName, _ = _EngineFuncs[365](1)
	local enableOutOfView = Params.EnableOutOfView

	if enableOutOfView == nil then
		enableOutOfView = true
	end

	local entry = {
		FadeOutTimer = -1,
		LockNearFade = false,
		WorldPosition = Params.WorldPosition
	}

	if Params.WorldPosition then
		-- Nothing
	end

	entry.SceneIDX = Params.SceneIDX

	if Params.WorldPosition then
		-- Nothing
	end

	entry.ObjectIDX = Params.ObjectIDX
	entry.WorldOffset = worldOffset
	entry.Color = Params.Color or Vector4(1, 1, 1, 1)
	entry.PulseFreq = Params.PulseFreq or 1
	entry.PulseAmp = Params.PulseAmp or 0.1
	entry.Text = Params.Text or ""
	entry.NearFade = Params.NearFade or false
	entry.Icon = Params.Icon or nil
	entry.Scale = Params.Scale or 1
	entry.Layer = Params.Layer or -1
	entry.HideArrow = Params.HideArrow ~= nil and Params.HideArrow or false
	entry.MinDistanceFactor = Params.MinDistanceFactor or 0.7
	entry.MaxDistanceFactor = Params.MaxDistanceFactor or 3
	entry.PlayInTimer = PLAY_IN_TIMER
	entry.OutOfViewText = Params.OutOfViewText
	entry.OutOfViewIcon = Params.OutOfViewIcon
	entry.OutOfViewWorldOffset = outOfViewWorldOffset
	entry.OccludedText = Params.OccludedText
	entry.OccludedIcon = Params.OccludedIcon
	entry.DebugName = tostring(parentName)
	entry.EnableOutOfView = enableOutOfView
	IntelIDX = IntelIDX + 1
	Intels[IntelIDX] = entry

	return IntelIDX
end

function UnregisterIntel(IntelIDX, _FadeOutTime)
	local intel = Intels[IntelIDX]

	if not intel then
		return
	end

	if _FadeOutTime and _FadeOutTime <= 0 then
		Intels[IntelIDX] = nil
	else
		intel.FadeOutTimer = _FadeOutTime or FADE_OUT_TIMER
		intel.LockNearFade = true
	end
end

NOTIFY_STATE_FADE_OUT = 2
NOTIFY_STATE_ON = 1
NOTIFY_STATE_OFF = 0
NOTIFY_TIMER_FADE_OUT = 1000

function SetNotifyIntel(IntelIDX, bNotify, Params)
	local intel = Intels[IntelIDX]

	if not intel then
		_EngineFuncs[351]("IntelIDX is not assigned to any intel")

		return
	end

	Params = Params or {}
	intel.NotifyColorA = Params.ColorA or Vector4(1, 0.1, 0.1, 1)
	intel.NotifyColorB = Params.ColorB or Vector4(0.1, 0.1, 1, 1)
	intel.NotifyFrequency = Params.Frequency or 1
	intel.NotifyScaleMultiplier = Params.ScaleMultiplier or 1.75

	if bNotify and intel.NotifyState ~= NOTIFY_STATE_ON then
		intel.NotifyState = NOTIFY_STATE_ON
		intel.NotifyTimer = 0
		intel.PlayInTimer = PLAY_IN_TIMER
	elseif not bNotify and intel.NotifyState == NOTIFY_STATE_ON then
		intel.NotifyState = NOTIFY_STATE_FADE_OUT
		intel.NotifyTimer = NOTIFY_TIMER_FADE_OUT
	end
end

function FeedbackIntel(IntelIDX)
	local intel = Intels[IntelIDX]

	if not intel then
		_EngineFuncs[351]("IntelIDX is not assigned to any intel")

		return
	end

	intel.PlayInTimer = PLAY_IN_TIMER
end

function UpdateIntelParams(IntelIDX, _Params)
	local intel = Intels[IntelIDX]

	if not intel then
		return
	end

	_Params = _Params or {}
	intel.Text = _Params.Text or intel.Text
	intel.OutOfViewText = _Params.OutOfViewText or intel.OutOfViewText
	intel.OccludedText = _Params.OccludedText or intel.OccludedText
	intel.Color = _Params.Color or intel.Color
	intel.Icon = _Params.Icon or intel.Icon
	intel.OutOfViewIcon = _Params.OutOfViewIcon or intel.OutOfViewIcon
	intel.OccludedIcon = _Params.OccludedIcon or intel.OccludedIcon
	intel.Scale = _Params.Scale or intel.Scale
end

function GetNDCPosition(position3D, headMat, viewMat)
	local posHeadSpace = viewMat * position3D
	local isInFront = posHeadSpace.z < 0

	if not isInFront then
		local sight = -headMat.K
		local planeNormal = sight
		planeNormal.w = 0

		planeNormal:Normalize()

		local distancePointToPlane = DistancePointToPlane(planeNormal, headMat.T, position3D)
		position3D = position3D + 2 * distancePointToPlane * planeNormal
		posHeadSpace = viewMat * position3D
	end

	local posClipSpaceAverage = _FFILocalFuncs[211](ProjectionMat * posHeadSpace, Vector4(1, -1, -1, -1))
	local posNormalizedSpaceAverage = posClipSpaceAverage * 1 / posClipSpaceAverage.w

	return posNormalizedSpaceAverage, isInFront
end

function DrawOutOfViewIntel(Params, ForceRender)
	local NDCPosition = Params.NDCPosition
	local isInFront = Params.isInFront
	local headMat = Params.headMat
	local arrowLogo = Params.arrowLogo
	local internalLogo = Params.internalLogo
	local internalLogo2 = Params.internalLogo2
	local internalText = Params.internalText
	local internalTextColor = Params.internalTextColor
	local internalTextFont = Params.internalTextFont
	local alphaPremult = Params.alphaPremult or 1
	local internalAlphaPremult = Params.internalAlphaPremult or alphaPremult
	local internalAlphaPremult2 = Params.internalAlphaPremult2 or alphaPremult
	local scale = Params.scale or 1
	local offsetHeadSpace = Params.offsetHeadSpace or Vector4()
	local internalRadiusLimit = Params.internalRadiusLimit or 0.4
	local internalRadiusRender = 0.4 - 0.05 * scale

	if internalLogo and internalText then
		internalRadiusRender = 0.4 - 0.07 * scale
	end

	local arrowColor = Params.arrowColor and Params.arrowColor:Clone() or Vector4(1, 1, 1, 1)
	local internalColor = Params.internalColor and Params.internalColor:Clone() or arrowColor:Clone()
	local internalColor2 = Params.internalColor2 and Params.internalColor2:Clone() or arrowColor:Clone()
	local dist = Params.dist or 0
	local internalScaleFactor = Params.internalScaleFactor or 1
	local posNormalizedSpaceAverageVec2 = Vector2(NDCPosition.x, NDCPosition.y + 0.15)
	local isWithinViewRadius = posNormalizedSpaceAverageVec2:Norm() < internalRadiusLimit
	local isVisible = isInFront and isWithinViewRadius
	local result = false

	if not isVisible then
		result = true
		local intelPositionExternal = offsetHeadSpace + ProjectIntelFromScreenToHead(posNormalizedSpaceAverageVec2, 0.4, NDCPosition.z, InverseProjectionMat)
		intelPositionExternal.w = 1
		intelPositionExternal = headMat * intelPositionExternal
		local intelPositionInternal = offsetHeadSpace + ProjectIntelFromScreenToHead(posNormalizedSpaceAverageVec2, internalRadiusRender, NDCPosition.z, InverseProjectionMat)
		intelPositionInternal.w = 1
		intelPositionInternal = headMat * intelPositionInternal
		local intelPositionInternal2 = nil

		if internalLogo2 then
			internalRadiusRender = 0.4 - 0.11 * scale
			intelPositionInternal2 = offsetHeadSpace + ProjectIntelFromScreenToHead(posNormalizedSpaceAverageVec2, internalRadiusRender, NDCPosition.z, InverseProjectionMat)
			intelPositionInternal2.w = 1
			intelPositionInternal2 = headMat * intelPositionInternal2
		end

		local intelOrientation = intelPositionInternal - intelPositionExternal

		intelOrientation:Normalize()

		intelOrientation.w = dist * 1.001 + 1
		intelPositionExternal.w = scale
		local internalSortFactor = Vector4(0, 0, 1, dist)
		arrowColor.w = alphaPremult

		Draw2DSprite_CAMERASPACE(intelPositionExternal, arrowLogo, arrowColor, false, intelOrientation)

		if internalLogo ~= nil then
			intelPositionInternal.w = scale * internalScaleFactor
			internalColor.w = internalAlphaPremult

			Draw2DSprite_CAMERASPACE(intelPositionInternal, internalLogo, internalColor, false, internalSortFactor)

			if internalText then
				intelPositionInternal.w = intelPositionInternal.w * 0.3
				offsetHeadSpace.y = offsetHeadSpace.y + 80

				Draw2DText_CAMERASPACE(intelPositionInternal, internalText, internalTextColor, false, offsetHeadSpace, internalTextFont, internalSortFactor)
			end
		elseif internalText ~= nil then
			intelPositionInternal.w = scale * TEXT_SCALE_FACTOR * internalScaleFactor
			internalTextColor.w = internalAlphaPremult

			Draw2DText_CAMERASPACE(intelPositionInternal, internalText, internalTextColor, false, offsetHeadSpace, internalTextFont, internalSortFactor)
		end

		if intelPositionInternal2 ~= nil then
			intelPositionInternal2.w = scale
			internalColor2.w = internalAlphaPremult2

			Draw2DSprite_CAMERASPACE(intelPositionInternal2, internalLogo2, internalColor2, false, internalSortFactor)
		end
	end

	return result
end

function ProjectIntelFromScreenToHead(normalizedSpacePosition, normalizedSpaceRadius, projectionDepth, inverseProjMat)
	normalizedSpacePosition = normalizedSpacePosition:Normalize() * normalizedSpaceRadius
	local position = Vector4(normalizedSpacePosition.x, normalizedSpacePosition.y - 0.15, 0.99, 1)
	position = inverseProjMat * position
	position = position * 1 / position.w
	position.z = -position.z
	position.y = -position.y

	return position
end

function DistancePointToPlane(planeNormal, planePoint, point)
	local a = planeNormal.x
	local b = planeNormal.y
	local c = planeNormal.z
	local d = -a * planePoint.x - b * planePoint.y - c * planePoint.z
	local distance = math.abs(a * point.x + b * point.y + c * point.z + d) / math.sqrt(a * a + b * b + c * c)

	return distance
end

function IntersectionVectorSphere(radius, vector)
	local a = vector.x * vector.x + vector.y * vector.y + vector.z * vector.z
	local c = radius * radius
	local delta = 4 * a * c
	local deltaSqrt = math.sqrt(delta)
	local a2 = 2 * a
	local sol = deltaSqrt / a2
	local result = Vector4(vector.x * sol, vector.y * sol, vector.z * sol, 1)

	return result
end

function PreloadAI()
	DETECTION_BAG = MEDIA_Preload("[I,I,F] DETECTION_BAG.BAG")
	SOUND_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_SOUND.LUA")
	MAN_VOIP = MEDIA_Preload(".\\LUA\\AI\\MAN_VOIP.LUA")
	MAN_DATABASES = MEDIA_Preload(".\\LUA\\AI\\MAN_DATABASES.LUA")
	LogoGreyArrowOOV = MEDIA_Preload("./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_ARROW_GREY.png")
	LogoGreyArrow = MEDIA_Preload("./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ICON_SQUARE_GREY.png")
	LogoObjectiveDefend = MEDIA_Preload("./DATA/Assets/UI/INTELS/INTEL_OBJ_DEFENSE.png")
	LogoObjectiveAttack = MEDIA_Preload("./DATA/Assets/UI/INTELS/INTEL_OBJ_ATTACK.png")
	LogoObjectiveReach = MEDIA_Preload("./DATA/Assets/UI/INTELS/INTEL_OBJ_REACH.png")
	LogoObjectiveDefendSmall = MEDIA_Preload("./DATA/Assets/UI/INTELS/INTEL_OBJ_SMALL_ICON.png")
	LogoObjectiveAttackSmall = MEDIA_Preload("./DATA/Assets/UI/INTELS/INTEL_OBJ_SMALL_ICON.png")
	LogoDamageLocatorFrontal = MEDIA_Preload("./DATA/Assets/UI/INTELS/RED_HIT_FRONT.png")
	LogoArrowObjective = MEDIA_Preload("./DATA/Assets/UI/INTELS/INTEL_OBJ_ARROW.png")
	LogoDamageLocatorArrow = MEDIA_Preload("./DATA/Assets/UI/INTELS/RED_HIT_SQUARE.png")
	FontMediaIndex = MEDIA_Preload(Font_ToString(FONTS.Intel))
	LifebarDummyTexture = MEDIA_Preload("./DATA/Assets/TextureBank/Kits_FX/Basics/Black.png")
	PlayerStatusLoser = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusLoser.png")
	PlayerStatusWinner = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusWinner.png")
	PlayerStatusKing = MEDIA_Preload("./DATA/Assets/UI/INTELS/PlayerStatusKing.png")
	LogoPlayer_White = MEDIA_Preload("./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ICON_SQUARE_WHITE.png")
	LogoDeadPlayer_White = MEDIA_Preload("./DATA/Assets/UI/INTELS/INTEL_DEAD_CH.png")
	LogoPlayerAsleep_White = MEDIA_Preload("./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_PLAYER_ASLEEP_WHITE.png")
	LogoArrow_White = MEDIA_Preload("./DATA/Assets/UI/TEAMMEDIA/Intels/INTEL_ARROW_WHITE.png")
	LureIcon = MEDIA_Preload("./DATA/Assets/UI/INTELS/LURE.png")
	ELECTRIC_NOISE = _CScript.S04260337395015127791801002349857(".\\DATA\\MAPS\\noise_2d.png")

	return MediasToPreload
end

function InitAI()
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](180, "UpdateDisplayIA")
	_EngineFuncs[377](100, "UpdateIA")
	_EngineFuncs[377](7, "UpdateLifebar")
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](294, "OnShowSpeakerDisplay")
	_EngineFuncs[377](295, "OnHideSpeakerDisplay")
	_EngineFuncs[377](300, "OnGunModeLevelChanged")
	_EngineFuncs[377](266, "OnGamemodeInitialized")

	local focaleLeft = _FFILocalFuncs[255](0)
	local focaleAverage = Vector4(-focaleLeft.x, -focaleLeft.w, focaleLeft.x, focaleLeft.w)
	ProjectionMat = _FFILocalFuncs[196](focaleAverage, 1, 3000000)
	InverseProjectionMat = _FFILocalFuncs[158](ProjectionMat)
	Slave3C_FromPidToLua = {}
end

local ShaderLightSaber = _EngineFuncs[292]([[
	float4 sample = FETCH_B(tx0,TexCoord);
	float4 R = sample;
	R.rgb = sample.r * vector0;
	R.rgb += sample.g * (1-sample.r);
	R.a = sample.a;
	RETURN(R);
]])

function OnGamemodeInitialized(GameMode, GameInfos)
	if GameInfos.HUDScore == 7 then
		local mediaLeft = GameInfos.GunModeList[1].MainHand ~= nil and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", GameInfos.GunModeList[1].MainHand) or nil
		local mediaRight = GameInfos.GunModeList[1].SecondHand ~= nil and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", GameInfos.GunModeList[1].SecondHand) or nil

		for pid = 0, 6 do
			SetSlave3CAdditionalIcons(pid, mediaLeft and mediaLeft.IconMedia or nil, mediaRight and mediaRight.IconMedia or nil, mediaLeft ~= nil and mediaLeft.IconUseTeamColor, mediaRight ~= nil and mediaRight.IconUseTeamColor)
		end
	else
		PlayersAdditionalIcons = {}
	end
end

function OnGunModeLevelChanged(PID, MainHandWeaponID, SecondaryHandWeaponID)
	local mediaLeft = MainHandWeaponID ~= nil and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", MainHandWeaponID) or nil
	local mediaRight = SecondaryHandWeaponID ~= nil and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", SecondaryHandWeaponID) or nil

	SetSlave3CAdditionalIcons(PID, mediaLeft and mediaLeft.IconMedia or nil, mediaRight and mediaRight.IconMedia or nil, mediaLeft ~= nil and mediaLeft.IconUseTeamColor, mediaRight ~= nil and mediaRight.IconUseTeamColor)
end

function OnShowSpeakerDisplay(PeerID)
	local playerLUA = Slave3C_FromPidToLua[PID_GetRealPlayerIDFromPeer(PeerID)]

	if playerLUA then
		local slave3C = Slave3Cs[playerLUA]

		if slave3C then
			slave3C.VOIPAlpha = 1
			slave3C.VOIPAlphaTarget = 1
		end
	end
end

function OnHideSpeakerDisplay(PeerID)
	local playerLUA = Slave3C_FromPidToLua[PID_GetRealPlayerIDFromPeer(PeerID)]

	if playerLUA then
		local slave3C = Slave3Cs[playerLUA]

		if slave3C then
			slave3C.VOIPAlphaTarget = 0
		end
	end
end

function OnMapLoaded()
	local gameInfos = _EngineFuncs[357](GAME_MANAGER, "GetGameParams")
	ForcePlayerIntels = gameInfos.ForcePlayerIntels or false
	VOIPIntels = gameInfos.VOIPIntels or false
end

function GetSlave3CIntelPosition(slave3C)
	local matrix = _EngineFuncs[285](slave3C.SceneMediaIndex, slave3C.ObjectIndex)
	local position = matrix.T
	position.w = 1

	return position, matrix
end

function GetAlphaSlave3C(slave3C, applyDT)
	if CastMode and not slave3C.DontForceShowInCastMode or slave3C.ForceShow then
		return 1
	end

	applyDT = applyDT or false
	local result = -1

	if slave3C.Layer == CurrentLayer and not slave3C.IsFrozen then
		if slave3C.IsOnMyTeam or slave3C.IsDetected or not slave3C.IsAlive or ForcePlayerIntels then
			result = 1
		elseif slave3C.FadeOutAlpha > 0 then
			if applyDT then
				slave3C.FadeOutAlpha = slave3C.FadeOutAlpha - _CScript.S0920048163272665575829650234985703984()
			end

			result = slave3C.FadeOutAlpha / slave3C.FadeOutTime

			if slave3C.FadeOutAlpha < 0 then
				slave3C.UseOutline = false
			end
		end
	end

	return result
end

function GetDeltaScaleAbscissSlave3C(slave3C)
	local result = 2

	if slave3C.FadeInDetectionTimer > 0 then
		slave3C.FadeInDetectionTimer = slave3C.FadeInDetectionTimer - _CScript.S0920048163272665575829650234985703984()
		result = 1 - slave3C.FadeInDetectionTimer / 650
	end

	return result
end

function GetIntelDistanceFactor(DistancePlayerCamera, _MinFactor, _MaxFactor)
	_MinFactor = _MinFactor or 1
	_MaxFactor = _MaxFactor or 1.5

	return math.min(math.max(_MinFactor, 1000 / DistancePlayerCamera), _MaxFactor)
end

function GetOutlineColor(BaseColor)
	local result = BaseColor:Clone()
	local alpha = result.w
	result.x = result.x * alpha
	result.y = result.y * alpha
	result.z = result.z * alpha
	result.w = result.w * 0.6

	return result
end

function UpdateSlave3CIntels(headMat, viewMat)
	for _, slave3C in pairs(Slave3Cs) do
		if slave3C ~= nil then
			local forceHide = ForceHide and not slave3C.ForceShow or LUA_IsFlagPresent(slave3C.LuaIndexAI3C, 16)

			if not forceHide then
				if (slave3C.ShowHUD or slave3C.ForceShow) and slave3C.LifebarData and not slave3C.CopyLifebar then
					UpdateLifebarData(slave3C.LifebarData)
				end

				if slave3C.LuaIndexAI3C ~= CurrentCastPlayerLUA and slave3C.TeamMedia ~= nil then
					local alpha = GetAlphaSlave3C(slave3C)

					if alpha > 0 then
						local color = slave3C.TeamMedia.IntelColorFactor:Clone()
						color.w = alpha
						local position, matrix = GetSlave3CIntelPosition(slave3C)
						position.z = position.z + 50
						local text = slave3C.OverridePlayerName or slave3C.PlayerName
						local deltaScaleAbsciss = GetDeltaScaleAbscissSlave3C(slave3C)
						local scaleOutOfView = 1
						local scaleInView = 1

						if deltaScaleAbsciss < 1 then
							local curve = {
								{
									0,
									0,
									1
								},
								{
									0.032,
									0.995,
									-7.011
								},
								{
									0.24,
									0.144,
									-0.525
								},
								{
									1,
									0,
									-0.004
								}
							}
							local deltaScale = Curve2D_Clamped(deltaScaleAbsciss, curve)
							local fadeInOffset = 4 * slave3C.FadeInAmplitudeFactor

							if not slave3C.IsAlive then
								fadeInOffset = 75
							end

							scaleOutOfView = 1 + deltaScale * fadeInOffset
							fadeInOffset = 2

							if not slave3C.IsAlive then
								fadeInOffset = 75
							end

							scaleInView = 1 + deltaScale * fadeInOffset
						end

						if ForcePlayerIntels then
							scaleOutOfView = 1
							scaleInView = 1
						end

						local peerID = slave3C.PeerID
						local internalScaleFactor = 1
						local additionalIconL, additionalIconR, useColorShaderL, useColorShaderR = nil

						if peerID ~= nil and PlayersAdditionalIcons[peerID] ~= nil and slave3C.HideAdditionalIcon ~= true then
							additionalIconL = PlayersAdditionalIcons[peerID].MediaL
							additionalIconR = PlayersAdditionalIcons[peerID].MediaR
							useColorShaderL = PlayersAdditionalIcons[peerID].ColorShaderLeft
							useColorShaderR = PlayersAdditionalIcons[peerID].ColorShaderRight
						end

						local useZ = slave3C.UseZ

						if slave3C.ForceShow then
							useZ = false
						end

						local renderedOutOfView = false
						local internalLogo = nil

						if not slave3C.IsAlive then
							internalLogo = slave3C.DeadIcon or LogoDeadPlayer_White
						elseif not slave3C.IsAwoke then
							internalLogo = LogoPlayerAsleep_White
						elseif slave3C.IsLure then
							internalLogo = LureIcon
						end

						position.w = 1
						local positionOutOfView = position:Clone() + matrix * slave3C.OutOfViewOffset
						positionOutOfView.w = 1
						local NDCPosition, isInFront = GetNDCPosition(positionOutOfView, headMat, viewMat)
						slave3C.NDCPosition = NDCPosition
						slave3C.IsInFront = isInFront
						local dist = (headMat.T - position):Norm()
						local distFactor = GetIntelDistanceFactor(dist)
						local newScaleOutOfView = scaleOutOfView * distFactor
						local status = TeamStatus[slave3C.TeamID] or DefaultStatus
						local playerStatus = peerID and PlayersStatus[slave3C.PeerID] or 0

						if slave3C.OwnerLUA then
							local owner = Slave3Cs[slave3C.OwnerLUA]

							if owner then
								playerStatus = PlayersStatus[owner.PeerID]
							end
						end

						if playerStatus and playerStatus > 0 then
							status = playerStatus
						end

						local internalColor = slave3C.TeamMedia.IntelColorFactor

						if status and status == 3 then
							internalLogo = PlayerStatusKing
							internalColor = Vector4(1, 1, 1, 1)
						end

						local internalColor2, internalAlphaPremult, internalLogo2 = nil

						if slave3C.VOIPTexture then
							slave3C.VOIPAlpha = _CScript.S026414473385570074520150023498(slave3C.VOIPAlpha, slave3C.VOIPAlphaTarget, 1 - math.pow(1e-13, _CScript.S0920048163272665575829650234985703984() * 0.001))

							if internalLogo == nil then
								internalLogo = slave3C.VOIPTexture
								internalAlphaPremult = 1

								if VOIPIntels then
									alpha = alpha * slave3C.VOIPAlpha
								end
							else
								internalColor2 = slave3C.TeamMedia.IntelColorFactor
								internalLogo2 = slave3C.VOIPTexture
								internalAlphaPremult2 = 1
							end
						end

						local params = {
							NDCPosition = NDCPosition,
							isInFront = isInFront,
							headMat = headMat,
							arrowLogo = LogoArrow_White,
							internalLogo = internalLogo,
							internalLogo2 = internalLogo2,
							internalColor = internalColor,
							alphaPremult = alpha,
							scale = newScaleOutOfView,
							arrowColor = slave3C.TeamMedia.IntelColorFactor,
							dist = dist,
							internalAlphaPremult = internalAlphaPremult,
							internalAlphaPremult2 = internalAlphaPremult2,
							internalScaleFactor = internalScaleFactor
						}

						if slave3C.EnableOutOfView == false or useZ or ForcePlayerIntels and not VOIPIntels or CastMode or slave3C.IsLure or not slave3C.IsOnMyTeam and false then
							renderedOutOfView = false
						else
							renderedOutOfView = DrawOutOfViewIntel(params)
						end

						if not renderedOutOfView then
							local globalOffset = -15
							local internalLogo = nil

							if not slave3C.IsAlive then
								internalLogo = slave3C.DeadIcon or LogoDeadPlayer_White
							end

							local offset = Vector4(0, globalOffset + 55, 0, 0)

							if slave3C.IsEMPed then
								position.w = scaleInView * distFactor * 2.5

								Draw2DSprite(position, ELECTRIC_NOISE, Vector4((_CScript.S09231836102136961342571202349857039() + slave3C.LuaIndexAI3C * 100) % 100000, 1, 1, 4), useZ, nil, ElectricShader, offset)
							end

							position.w = scaleInView * distFactor
							local initScale = position.w
							offset = Vector4(0, globalOffset - 10, 0, 0)
							local sortParam = Vector4(0, 0, 1, dist)

							if internalLogo then
								Draw2DSprite(position, internalLogo, color, useZ, sortParam, nil, offset)
							end

							if slave3C.ShowHUD then
								offset.y = globalOffset + 45
							else
								offset.y = globalOffset + 26
							end

							position.w = position.w * TEXT_SCALE_FACTOR * 1.25
							local scaleVOIP = position.w * 2
							offset.y = offset.y * TEXT_OFFSET_FACTOR / 1.25

							Draw2DText(position, text, color, useZ, offset, FontMediaIndex, sortParam)

							offset.y = offset.y * 1.25 / TEXT_OFFSET_FACTOR

							if (slave3C.ShowHUD or slave3C.ForceShow) and slave3C.IsAlive then
								position.w = initScale * 1.65
								local offset = Vector4(0, globalOffset + 40, 0, 0)

								if slave3C.FadeInLifebarTimer >= 0 then
									slave3C.FadeInLifebarTimer = slave3C.FadeInLifebarTimer - _CScript.S0920048163272665575829650234985703984()
									local scale = math.min(math.max(0, slave3C.FadeInLifebarTimer / 200), 1)
									position.w = position.w * (1 + 10 * scale)
								end

								if slave3C.LifebarData then
									local scale = 1

									if slave3C.IsInvincible then
										scale = math.sin(7.8500000000000005 * _CScript.S09231836102136961342571202349857039() * 0.001)
									end

									position.w = position.w * (1 + 0.1 * scale)

									Draw2DSprite(position, slave3C.LifebarData.LifebarTexture, color, useZ, sortParam, ShaderLifebar, offset)
								end
							end

							local offsetVOIP = 140

							if slave3C.IsLure then
								offset.y = offset.y + 100
								position.w = initScale * 1.75

								Draw2DSprite(position, LureIcon, color, useZ, sortParam, nil, offset)

								offsetVOIP = 250
							end

							local logo, text = nil
							local logoScale = 1
							local logoOffset = 0
							local logoColor = Vector4(1, 1, 1, 1)

							if status and status > 0 and not slave3C.IsLure then
								if status == 1 then
									logo = PlayerStatusLoser
									text = LOC("INTEL_Loser")
									offsetVOIP = 120
									logoScale = 1.75
									logoOffset = 135
								elseif status == 2 then
									logo = PlayerStatusWinner
									text = LOC("INTEL_Winner")
									offsetVOIP = 120
									logoScale = 1.75
									logoOffset = 135
								elseif status == 3 then
									logo = PlayerStatusKing
									offsetVOIP = 65
									logoScale = 1.75
									logoOffset = 135
								end
							elseif not slave3C.IsAwoke and not slave3C.IsLure then
								logo = LogoPlayerAsleep_White
								offsetVOIP = 90
								logoScale = 1
								logoOffset = 180
								logoColor = slave3C.TeamMedia.IntelColorFactor
							end

							if logo then
								position.w = initScale * logoScale
								offset = Vector4(0, globalOffset + logoOffset, 0, 0)

								Draw2DSprite(position, logo, logoColor, useZ, sortParam, nil, offset)

								if text then
									position.w = initScale * 1.25 * TEXT_SCALE_FACTOR
									offset.y = globalOffset + offset.y * TEXT_OFFSET_FACTOR

									Draw2DText(position, text, Vector4(1, 1, 1, 1), useZ, offset, FontMediaIndex, sortParam)
								end
							elseif additionalIconL ~= nil and additionalIconR ~= nil then
								offsetVOIP = 125
								position.w = initScale * 1.2
								offset = Vector4(-50, globalOffset + 150, 0, 0)

								Draw2DSprite(position, additionalIconL, useColorShaderL ~= nil and slave3C.TeamMedia.IntelColorFactor or Vector4(1, 1, 1, 1), useZ, sortParam, useColorShaderL ~= nil and ShaderLightSaber or nil, offset)

								offset = Vector4(50, globalOffset + 150, 0, 0)

								Draw2DSprite(position, additionalIconR, useColorShaderR ~= nil and slave3C.TeamMedia.IntelColorFactor or Vector4(1, 1, 1, 1), useZ, sortParam, useColorShaderR ~= nil and ShaderLightSaber or nil, offset)
							elseif additionalIconL ~= nil or additionalIconR ~= nil then
								local media = additionalIconL ~= nil and additionalIconL or additionalIconR
								local useShaderColor = useColorShaderL

								if additionalIconL == nil then
									useShaderColor = useColorShaderR
								end

								offsetVOIP = 125
								position.w = initScale * 1.4
								offset = Vector4(0, globalOffset + 130, 0, 0)

								Draw2DSprite(position, media, useShaderColor ~= nil and slave3C.TeamMedia.IntelColorFactor or Vector4(1, 1, 1, 1), useZ, sortParam, useShaderColor ~= nil and ShaderLightSaber or nil, offset)
							end

							if slave3C.VOIPTexture then
								local o = Vector4(20, offset.y + offsetVOIP, 0, 0)
								position.w = scaleVOIP
								local sortParam2 = sortParam:Clone()
								sortParam2.w = sortParam2.w * 0.5

								Draw2DSprite(position, slave3C.VOIPTexture, color, useZ, sortParam2, nil, o)
							end
						end
					end
				end
			end
		end
	end
end

function GetObjectiveIntelPosition(objective)
	local matrix = _EngineFuncs[285](objective.SceneMediaIndex, objective.ObjectIndex)
	local position = matrix.T + objective.PositionOffset
	position.w = 1

	return position
end

function UpdateObjectiveIntels(headMat, viewMat)
	for _, objective in pairs(Objectives) do
		if objective ~= nil and objective.State then
			local position = GetObjectiveIntelPosition(objective)
			position.w = 1
			local internalRadius = 0.4
			local objectiveLogo, objectiveLogoSmall, objectiveText = nil

			if objective.ObjectiveType == 0 then
				objectiveLogo = LogoObjectiveDefend
				objectiveLogoSmall = LogoObjectiveDefendSmall
				objectiveText = LOC("INTEL_Defend")
			elseif objective.ObjectiveType == 1 then
				objectiveLogo = LogoObjectiveAttack
				objectiveLogoSmall = LogoObjectiveAttackSmall
				objectiveText = LOC("INTEL_Attack")
			elseif objective.ObjectiveType == 2 then
				objectiveLogo = LogoObjectiveReach
				objectiveLogoSmall = nil
				local distance = (headMat.T - position):Norm()
				objectiveText = LOCheight(tostring(distance * 0.01), {
					NoCm = true,
					NoInch = true
				})
				internalRadius = 0.51
			end

			local NDCPosition, isInFront = GetNDCPosition(position, headMat, viewMat)
			local dist = (headMat.T - position):Norm()
			local distFactor = 1
			local params = {
				NDCPosition = NDCPosition,
				isInFront = isInFront,
				headMat = headMat,
				arrowLogo = LogoArrowObjective,
				internalLogo = objectiveLogoSmall,
				scale = distFactor,
				internalText = objectiveText,
				internalTextColor = Vector4(0.98, 0.5, 0, 1),
				internalTextFont = FontMediaIndex,
				internalRadiusLimit = internalRadius,
				dist = dist
			}
			renderedOutOfView = DrawOutOfViewIntel(params)

			if not renderedOutOfView then
				Draw2DSprite(position, objectiveLogo, Vector4(1, 1, 1, 1), false)

				position.w = distFactor * TEXT_SCALE_FACTOR

				Draw2DText(position, objectiveText, Vector4(0.98, 0.5, 0, 1), false, Vector4(0, -30 * TEXT_OFFSET_FACTOR, 0, 0), FontMediaIndex)
			end
		end
	end
end

function UpdateDamageLocators(headMat, viewMat)
	local isNoVR = INPUT_IsNoVR()

	for i = #DamageLocators, 1, -1 do
		local damageLocator = DamageLocators[i]
		local impactHeadSpace = damageLocator.ImpactHeadSpace

		_EngineFuncs[349](impactHeadSpace)

		local timelapse = _CScript.S09231836102136961342571202349857039() - damageLocator.Time
		local incidenceHeadSpace = damageLocator.IncidenceHeadSpace
		incidenceHeadSpace.w = 0

		if timelapse < 1000 then
			local normalizedTimelapse = timelapse * 0.001
			local alphaMult = Curve2D_Clamped(normalizedTimelapse, {
				{
					0,
					0,
					1
				},
				{
					0.002,
					1,
					-0.012
				},
				{
					0.152,
					1,
					0
				},
				{
					0.33,
					0.108,
					-0.412
				},
				{
					1,
					0,
					-0.004
				}
			})
			local incidenceFactor = Curve2D_Clamped(normalizedTimelapse, {
				{
					0,
					0,
					1
				},
				{
					0.11,
					0.865,
					0.833
				},
				{
					0.229,
					0.881,
					-0.188
				},
				{
					0.712,
					0.085,
					-0.586
				},
				{
					1,
					0,
					-0.004
				}
			})

			if isNoVR then
				incidenceFactor = -0.3 + incidenceFactor * 0.2
			end

			local deltaPositionHeadSpace = -incidenceFactor * incidenceHeadSpace * 50
			local impactWorldSpace = headMat * impactHeadSpace
			local renderedOutOfView = false
			local headMat = _EngineFuncs[352](CAMERALUA, 1)

			if headMat == nil then
				return
			end

			impactWorldSpace.w = 1
			local NDCPosition, isInFront = GetNDCPosition(impactWorldSpace, headMat, viewMat)
			local params = {
				scale = 10,
				NDCPosition = NDCPosition,
				isInFront = isInFront,
				headMat = headMat,
				arrowLogo = LogoDamageLocatorArrow,
				alphaPremult = alphaMult,
				offsetHeadSpace = deltaPositionHeadSpace,
				position = impactWorldSpace:Clone()
			}
			renderedOutOfView = DrawOutOfViewIntel(params)

			if not renderedOutOfView then
				impactWorldSpace.w = 8

				if isNoVR then
					impactWorldSpace.w = impactWorldSpace.w * 3
					alphaMult = alphaMult * 0.3
				end

				Draw2DSprite(impactWorldSpace, LogoDamageLocatorFrontal, Vector4(1, 1, 1, alphaMult * 0.3), false)
			end
		else
			table.remove(DamageLocators, i)
		end
	end
end

function GetNotifyColor(Intel)
	local state = math.sin(6.283 * Intel.NotifyFrequency * Intel.NotifyTimer * 0.001)
	local color = nil

	if state >= 0 then
		color = Intel.NotifyColorA
	else
		color = Intel.NotifyColorB
	end

	return color
end

local IntelsFrameMotionQueries = nil

function UpdateIntelsPreMotion(HeadMat)
	local count = _CScript.S002917129185647812613225023498570(DETECTION_BAG)

	for i = 1, count do
		local command, luaIdx, arg = _EngineFuncs[389](DETECTION_BAG, i - 1)

		if command == 0 then
			SetSlave3COutlineState(luaIdx, true)
		elseif command == 1 then
			SetSlave3COutlineState(luaIdx, false)
		elseif command == 2 then
			SetSlave3CIsDetected(luaIdx, true, nil, nil, arg)
		elseif command == 3 then
			SetSlave3CIsDetected(luaIdx, false, true)
		elseif command == 4 then
			SetCastMode(arg > 1, luaIdx)
		elseif command == 5 then
			SetSlave3CIsDetected(luaIdx, false, nil, nil, arg)
		end
	end

	IntelsFrameMotionQueries = {}

	for idx, intel in pairs(Intels) do
		if intel ~= nil then
			intel.QueryID = nil

			if intel.Layer == CurrentLayer and (intel.OccludedText or intel.OccludedIcon) then
				local position = intel.WorldPosition

				if not position then
					local matrix = _EngineFuncs[285](intel.SceneIDX, intel.ObjectIDX)
					position = matrix.T
				end

				local vec = position - HeadMat.T
				local dir = vec:Normalize(true)
				local ExcludeFlags = bit.bor(4, 32, 2048, 4096, 1073741824, 512, 1024, 2)
				local queryID = _FFILocalFuncs[56](HeadMat.T, dir, vec:Norm(), 1, 4294967263.0, ExcludeFlags)
				intel.QueryID = queryID

				table.insert(IntelsFrameMotionQueries, queryID)
			end
		end
	end
end

function UpdateIntels(HeadMat, ViewMat)
	local intelsToRemove = {}
	local queryResults = _EngineFuncs[181](IntelsFrameMotionQueries)

	for idx, intel in pairs(Intels) do
		if intel ~= nil and intel.Layer == CurrentLayer then
			local color = intel.Color:Clone()
			local pulseScaleOutOfView = 1
			local pulseScaleInView = 1
			local scaleMultiplier = 1

			if intel.NotifyState == NOTIFY_STATE_ON then
				intel.NotifyTimer = intel.NotifyTimer + _CScript.S0920048163272665575829650234985703984()
				color = GetNotifyColor(intel)
				scaleMultiplier = intel.NotifyScaleMultiplier
			elseif intel.NotifyState == NOTIFY_STATE_FADE_OUT then
				intel.NotifyTimer = intel.NotifyTimer - _CScript.S0920048163272665575829650234985703984()
				scaleMultiplier = _CScript.S026414473385570074520150023498(1, intel.NotifyScaleMultiplier, intel.NotifyTimer / NOTIFY_TIMER_FADE_OUT)

				if intel.NotifyTimer < 0 then
					intel.NotifyState = NOTIFY_STATE_OFF
					scaleMultiplier = 1
				end
			end

			local position = intel.WorldPosition

			if not position then
				local matrix = _EngineFuncs[285](intel.SceneIDX, intel.ObjectIDX)
				position = matrix.T
			end

			local posInView = position:Clone() + intel.WorldOffset
			local posOutOfView = position:Clone() + intel.OutOfViewWorldOffset
			posInView.w = 1
			posOutOfView.w = 1
			position.w = 1
			local nearFadeFactor = 1
			local dist = (HeadMat.T - position):Norm()

			if intel.NearFade then
				nearFadeFactor = math.min(math.max(0, (dist - 400) / 1500), 1)
			end

			if intel.LockNearFade then
				intel.LockedNearFadeFactor = nearFadeFactor
				intel.LockNearFade = false
			end

			nearFadeFactor = intel.LockedNearFadeFactor or nearFadeFactor
			local deltaScaleInView = 0
			local deltaScaleOutView = 0
			local deltaScalePulse = 1
			local fadeOutAlphaMult = 1

			if intel.PlayInTimer > 0 then
				intel.PlayInTimer = intel.PlayInTimer - _CScript.S0920048163272665575829650234985703984()
				local x = math.min(math.max(0, 1 - intel.PlayInTimer / PLAY_IN_TIMER), 1)
				local curve = {
					{
						0,
						0,
						1
					},
					{
						0.032,
						0.995,
						-7.011
					},
					{
						0.24,
						0.144,
						-0.525
					},
					{
						1,
						0,
						-0.004
					}
				}
				local sample = Curve2D_Clamped(x, curve)
				local amplitude = intel.NotifyState and 20 or 10
				deltaScaleInView = sample * amplitude
				amplitude = intel.NotifyState and 20 or 10
				deltaScaleOutView = sample * amplitude
			end

			if not intel.NotifyState and intel.PulseFreq and intel.PulseAmp then
				deltaScalePulse = 1 + intel.PulseAmp * math.cos(_CScript.S09231836102136961342571202349857039() * 0.001 * math.pi * 2 * intel.PulseFreq)
			end

			local s = 1 + deltaScalePulse + deltaScaleOutView

			if intel.FadeOutTimer > 0 then
				intel.FadeOutTimer = intel.FadeOutTimer - _CScript.S0920048163272665575829650234985703984()
				fadeOutAlphaMult = intel.FadeOutTimer / FADE_OUT_TIMER

				if fadeOutAlphaMult < 0 then
					table.insert(intelsToRemove, idx)

					fadeOutAlphaMult = 0
				end
			end

			local NDCPosition, isInFront = GetNDCPosition(posOutOfView, HeadMat, ViewMat)
			local distFactor = GetIntelDistanceFactor(dist, intel.MinDistanceFactor, intel.MaxDistanceFactor)
			local outOfViewText = intel.OutOfViewText or intel.Text

			if outOfViewText == -1 then
				outOfViewText = nil
			end

			local outOfViewIcon = intel.OutOfViewIcon or intel.Icon

			if outOfViewIcon == -1 then
				outOfViewIcon = nil
			end

			local params = {
				NDCPosition = NDCPosition,
				isInFront = isInFront,
				headMat = HeadMat,
				arrowLogo = LogoGreyArrowOOV,
				arrowColor = color,
				internalLogo = outOfViewIcon,
				scale = distFactor * s * intel.Scale * scaleMultiplier,
				internalText = outOfViewText,
				internalTextColor = color,
				internalTextFont = FontMediaIndex,
				internalRadiusLimit = internalRadius,
				alphaPremult = fadeOutAlphaMult * nearFadeFactor,
				position = posOutOfView,
				dist = dist
			}
			local renderedOutOfView = intel.EnableOutOfView and DrawOutOfViewIntel(params) or false
			s = 1 + deltaScalePulse + deltaScaleInView

			if not renderedOutOfView then
				posInView = posInView + intel.WorldOffset
				posInView.w = 1
				local inViewIcon = intel.Icon
				local inViewText = intel.Text

				if #IntelsFrameMotionQueries > 0 and (intel.OccludedText or intel.OccludedIcon) and queryResults and queryResults[intel.QueryID] and #queryResults[intel.QueryID] > 0 then
					if intel.OccludedIcon ~= nil then
						inViewIcon = intel.OccludedIcon ~= -1 and intel.OccludedIcon or nil
					end

					if intel.OccludedText ~= nil then
						inViewText = intel.OccludedText ~= -1 and intel.OccludedText or nil
					end
				end

				posInView.w = distFactor * s * intel.Scale * scaleMultiplier
				color.w = fadeOutAlphaMult * nearFadeFactor

				if not intel.HideArrow then
					Draw2DSprite(posInView, LogoGreyArrow, color, false)
				end

				local offset = Vector4(0, 0, 0, 0)

				if inViewIcon then
					posInView.w = distFactor * s * intel.Scale * scaleMultiplier

					if not intel.HideArrow then
						offset = Vector4(0, 100, 0, 0)
					end

					Draw2DSprite(posInView, inViewIcon, color, false, nil, nil, offset)
				end

				posInView.w = posInView.w * TEXT_SCALE_FACTOR

				if inViewText and #inViewText > 0 then
					Draw2DText(posInView, inViewText, color, false, offset + Vector4(0, 33 * TEXT_OFFSET_FACTOR, 0, 0), FontMediaIndex)
				end
			end
		end
	end

	for _, idx in pairs(intelsToRemove) do
		Intels[idx] = nil
	end
end

function UpdatePostMotion()
	if not ManagerParameters.Enable then
		return
	end

	for luaIDX, slave3C in pairs(Slave3Cs) do
		if slave3C ~= nil then
			local forceHide = ForceHide and not slave3C.ForceShow or slave3C.ForceHideOutline or ForceHideOutlinesVal

			if not forceHide and slave3C.TeamMedia ~= nil and slave3C.LuaIndexAI3C ~= CurrentCastPlayerLUA then
				local alpha = GetAlphaSlave3C(slave3C, true)

				if alpha > 0 then
					local color = slave3C.TeamMedia.IntelColorFactor:Clone()
					color.w = alpha

					if slave3C.UseOutline or slave3C.ForceShow then
						local outlineColor = GetOutlineColor(color)
						local colorZ = Vector4(0, 0, 0, slave3C.ForceShow and 1 or 0)

						_EngineFuncs[384](luaIDX, "AddOutlineFX", outlineColor, colorZ)

						if slave3C.IsInFront and math.abs(slave3C.NDCPosition.x) <= 1 and math.abs(slave3C.NDCPosition.y) <= 1 then
							_EngineFuncs[353](luaIDX, 6, true)
						end
					end
				end
			end
		end
	end
end

function UpdateIA()
	local headMat = _EngineFuncs[352](CAMERALUA, 1)

	if headMat == nil then
		return
	end

	UpdateIntelsPreMotion(headMat)
end

function UpdateDisplayIA()
	if not ManagerParameters.Enable then
		return
	end

	local headMat = _EngineFuncs[352](CAMERALUA, 1)

	if headMat == nil then
		return
	end

	local viewMat = _FFILocalFuncs[159](headMat)

	UpdateSlave3CIntels(headMat, viewMat)

	if ForceHide then
		return
	end

	UpdateObjectiveIntels(headMat, viewMat)
	UpdateDamageLocators(headMat, viewMat)
	UpdateIntels(headMat, viewMat)
end

function OnLoadWorld(ManagerParams)
	CurrentLayer = -1
	ManagerParameters = {
		Enable = true
	}

	MergeValues(ManagerParameters, ManagerParams)

	for idx, intel in pairs(Intels) do
		if intel.FadeOutTimer <= 0 then
			_EngineFuncs[351]("OnLoadWorld = intel has not been manually unregistered (auto clear) with LUA = " .. idx .. " and LUA file = " .. intel.DebugName)
		end
	end

	for idx, slave3C in pairs(Slave3Cs) do
		_EngineFuncs[351]("OnLoadWorld = slave3Cintel has not been manually unregistered (auto clear) with LUA = " .. idx .. " and LUA file = " .. slave3C.DebugName)
	end

	Intels = {}
	Slave3Cs = {}
	TeamStatus = {}
	PlayersStatus = {}
	DefaultStatus = nil
end

function UpdateLifebar()
	for _, slave3C in pairs(Slave3Cs) do
		if slave3C ~= nil and slave3C.LifebarData and not slave3C.CopyLifebar then
			RenderLifebarData(slave3C.LifebarData)
		end
	end
end

ForceHide = false
HideReasons = {}

function ForceHideIntels(Hide, Reason)
	Reason = Reason or "no reason specified"

	if Hide == false then
		Hide = nil
	end

	HideReasons[Reason] = Hide
	local count = 0
	local count = 0

	for _ in pairs(HideReasons) do
		count = count + 1
	end

	ForceHide = count > 0
end

CastMode = false
CurrentCastPlayerLUA = nil

function SetCastMode(bValue, CurrentPlayerLUA)
	CastMode = bValue
	ForceHide = false
	CurrentCastPlayerLUA = CurrentPlayerLUA
end

function SetSlave3C_DontForceShowInModeCast(playerLua, bDontForceShow)
	local slave3C = Slave3Cs[playerLua]

	if not slave3C then
		_EngineFuncs[351]("SetSlave3C_DontForceShowInModeCast invalid player lua")

		return
	end

	slave3C.DontForceShowInCastMode = bDontForceShow or false
end
