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
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

local GAME_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
local PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local HUD_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
local CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
local DEBUGMENU = _CScript.S04260337395015127791801002349857(".\\LUA\\LIB_UI.LUA")
local MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local WorldLUA, ProjectionMatrix, AlliesDetectionData, EnemiesDetectionData, DetectedEnemiesDirect, DetectedEnemiesIndirect, MasterPeerID, SonarDetection = nil
local IamDetectedState = 0
ShowEllipse = false

function PreloadAI()
	MAN_NET = MEDIA_Preload(".\\LUA\\AI\\MAN_NET.LUA")
	DETECTION_BAG = MEDIA_Preload("[I,I,F] DETECTION_BAG.BAG")

	_CScript.S00351648439434560188607502349857039(DETECTION_BAG, true)

	return MediasToPreload
end

function InitAI()
	WorldLUA = _CScript.S0376022972781146433040980234985703984251463()
	local focaleLeft = _FFILocalFuncs[255](0)
	local focaleAverage = Vector4(-focaleLeft.x, -focaleLeft.w, focaleLeft.x, focaleLeft.w)
	ProjectionMatrix = _FFILocalFuncs[196](focaleAverage, 1, 3000000)
	InverseProjectionMat = _FFILocalFuncs[158](ProjectionMatrix)
	this = {
		NetName = "Detection_Manager"
	}

	InitNetworkSimple()

	if _CScript.S06701413753424859944311602349857039() then
		InitData()
	end

	_EngineFuncs[353](WorldLUA, 19, IamDetectedState)
	_EngineFuncs[377](240, "SetSlaveIndirectDetection")
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](100, "UpdatePreMotion")
	_EngineFuncs[377](180, "UpdateDisplayIA")
	_EngineFuncs[377](245, "OnPlayerSpawn")
	_EngineFuncs[377](267, "OnPlayerRegistered")
	_EngineFuncs[377](277, "Reset")
	_EngineFuncs[356](DEBUGMENU, "AddItemInCategory", "Enemy Detection", "Show Ellipse", "ShowEllipse", "ShowEllipse", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[356](MAN_DATABASES, "RegisterOnDatabasesUpdatedCallback", _CScript.S03770792633994897650922102349857039842514(), "OnDatabasesUpdated")
end

function OnDatabasesUpdated(areDatabasesUpdatedFromServer)
	DetectionProperties = _EngineFuncs[357](MAN_DATABASES, "GetCommonElement", "Equipments", "CommonDetectionProperties")
end

local ValidPlayerList = {}
local AllyList = {}
local EnemyList = {}
local CastModePlayers = {}
local NetIDtoFakePeerID = {}
local LocalPlayerTeam, LocalPlayerLUA = nil
local MaxPlayerCount = 6

function Reset()
	AllyList = {}
	EnemyList = {}
	CastModePlayers = {}
	AlliesDetectionData = {}
	EnemiesDetectionData = {}
	local playerList = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayerList")

	for pid, player in pairs(playerList) do
		AddPlayer(pid, player)
	end

	NeedReset = false

	if CastMode then
		CastModePlayers = MergeValues(AllyList, EnemyList)
	end
end

function OnPlayerSpawn(PlayerID)
	if NeedReset then
		Reset()
	else
		AddPlayer(PlayerID)
	end
end

function OnPlayerRegistered(PlayerID)
	if PID_IsRealLocalPlayer(PlayerID) then
		InitData()
	end
end

function OnPlayerDestroy(PlayerLUA, PlayerID)
	LocalPlayerLUA = _EngineFuncs[352](WorldLUA, 44)

	if LocalPlayerLUA ~= PlayerLUA then
		AllyList[PlayerLUA] = nil
		EnemyList[PlayerLUA] = nil
	end
end

function AddPlayer(PlayerID, _Player)
	local player = _Player or _EngineFuncs[357](PLAYER_MANAGER, "GetPlayer", PlayerID)
	local playerLUA = player.lua
	LocalPlayerLUA = _EngineFuncs[352](WorldLUA, 44)

	if LocalPlayerLUA ~= playerLUA then
		local playerTeam = GetPlayerTeam(PlayerID)
		LocalPlayerTeam = GetPlayerTeam(PID_GetRealLocalPlayerID())
		local isOnMyTeam = LocalPlayerTeam == playerTeam

		if isOnMyTeam then
			AllyList[playerLUA] = player

			CreateAllyDetectionData(playerLUA, player)
		else
			EnemyList[playerLUA] = player

			CreateEnemyDetectionData(playerLUA, player)
		end

		_EngineFuncs[356](WorldLUA, "WORLD_AI_OnLuaDestroy", playerLUA, "OnPlayerDestroy", playerLUA, PlayerID)
	end
end

function InitData(object)
	_EngineFuncs[347]("[MAN_DETECTION] init")

	MasterPeerID = PID_GetRealLocalPlayerID()
	ValidPlayerList = {}
	AllyList = {}
	EnemyList = {}
	LocalPlayerTeam = nil
	LocalPlayerLUA = nil
	AlliesDetectionData = {}
	EnemiesDetectionData = {}
	DetectedEnemiesDirect = {}
	DetectedEnemiesIndirect = {}
	NetProxy.DetectedEnemiesDirect = {}
	NetIDtoFakePeerID = {}
	NeedReset = true

	for peerID = 0, MaxPlayerCount - 1 do
		NetProxy.DetectedEnemiesDirect[peerID] = {}

		for enemyPeerID = 0, MaxPlayerCount - 1 do
			if enemyPeerID ~= peerID then
				NetProxy.DetectedEnemiesDirect[peerID][enemyPeerID] = {
					IsInSonar = false,
					DetectionType = 0
				}

				if peerID == 0 then
					NetProxy.DetectedEnemiesDirect[peerID][enemyPeerID].UpdateNetProxy = true
				end
			end
		end
	end

	if not _CScript.S06701413753424859944311602349857039() then
		DetectedEnemiesDirect[MasterPeerID] = {}
	end
end

function OnMapLoaded()
	GameMode = _EngineFuncs[357](GAME_MANAGER, "GetGameParams")
	ForcePlayerIntels = GameMode.ForcePlayerIntels
end

function SetSlaveIndirectDetection(PeerID, SlaveMotionPosition, DetectionRadius, FadeOutTime, DetectionType)
	if CastMode then
		return
	end

	if PeerID == nil then
		return
	end

	DetectionType = DetectionType or 1

	if DetectionType == 1 and false then
		return
	end

	if DetectionType == 2 then
		return
	end

	local masterPeerID = PID_GetRealLocalPlayerID()

	if masterPeerID ~= PeerID then
		local player = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayer", PeerID)

		if not player then
			return
		end

		local masterPlayer = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayer", masterPeerID)

		if masterPlayer == nil or masterPlayer.lua == nil then
			return
		end

		local playerLuaIndex = player.lua
		local isOnMyTeam = _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", masterPeerID, PeerID)
		local motionHead = _EngineFuncs[357](masterPlayer.lua, "MotionHead")

		if not isOnMyTeam then
			local deltaMasterSlave = SlaveMotionPosition and _FFILocalFuncs[79](motionHead) - SlaveMotionPosition or Vector4()
			local distanceMasterSlave = deltaMasterSlave:Norm()

			if DetectionRadius < 0 or distanceMasterSlave < DetectionRadius then
				FadeOutTime = FadeOutTime or DetectionProperties.IndirectFadeOutTime.x

				if not DetectedEnemiesIndirect[playerLuaIndex] then
					DetectedEnemiesIndirect[playerLuaIndex] = {
						Life = FadeOutTime,
						DetectionType = DetectionType
					}
				else
					DetectedEnemiesIndirect[playerLuaIndex].Life = math.max(DetectedEnemiesIndirect[playerLuaIndex].Life, FadeOutTime)
					DetectedEnemiesIndirect[playerLuaIndex].DetectionType = math.max(DetectedEnemiesIndirect[playerLuaIndex].DetectionType, DetectionType)
				end
			end
		end
	end
end

function TickSonarDetection(position, radius, thickness, normalizedDirection, halfFov)
	if false then
		return
	end

	local radiusMin = radius - thickness
	local minDot = halfFov and math.cos(halfFov) or nil
	SonarDetection = {
		Position = position,
		Radius = radius,
		Thickness = thickness,
		SqrRadius = radius * radius,
		SqrRadiusMin = radiusMin * radiusMin,
		Direction = normalizedDirection,
		MinDot = minDot
	}
end

local EllipseParams = {
	[0] = {
		W = 0.6,
		H = 0.6
	},
	[25] = {
		W = 0.35,
		H = 0.35
	},
	[50] = {
		W = 0.1,
		H = 0.1
	},
	[100] = {
		W = 0.1,
		H = 0.1
	}
}
local DebugPoint = _CScript.S04260337395015127791801002349857("./DATA/Assets/FX/Sparks/SparkPhil.tga")

local function GetEllipseWH(Dist)
	local distStep = 100
	local distStepNext = 100

	if Dist < 25 then
		distStep = 0
		distStepNext = 25
	elseif Dist < 50 then
		distStep = 25
		distStepNext = 50
	elseif Dist < 100 then
		distStep = 50
		distStepNext = 100
	else
		return EllipseParams[distStepNext].W, EllipseParams[distStepNext].H
	end

	local H = EllipseParams[distStep].H - (EllipseParams[distStep].H - EllipseParams[distStepNext].H) / (distStepNext - distStep) * (Dist - distStep)
	local W = EllipseParams[distStep].W - (EllipseParams[distStep].W - EllipseParams[distStepNext].W) / (distStepNext - distStep) * (Dist - distStep)

	return W, H
end

function DebugDrawProjectedEllipse(headMat, matrix)
	local position = matrix.T
	position.w = 1
	local dist = (position - headMat.T):Norm() * 0.01
	local W, H = GetEllipseWH(dist)
	local COUNT = 50
	local RADIUS = 0.5

	for i = 0, COUNT - 1 do
		local angle = i * 2 * math.pi / COUNT
		local x = math.cos(angle)
		local y = math.sin(angle)
		local xy = Vector2(x, y)
		xy = xy:Normalize()
		xy.x = xy.x * W
		xy.y = xy.y * H
		xy.y = xy.y + 0
		local NDCPoint = Vector4(xy.x, xy.y, 0.999, 1)
		NDCPoint.x = -NDCPoint.x
		NDCPoint = NDCPoint * InverseProjectionMat
		NDCPoint = NDCPoint * 1 / NDCPoint.w
		NDCPoint.z = -NDCPoint.z
		NDCPoint.y = -NDCPoint.y
		NDCPoint.w = 1
		local pos = NDCPoint * headMat

		Draw2DSprite(pos, DebugPoint, Vector4(1, 0, 0, 1), false)
	end
end

function IsMatrixVisible(matrix, viewMat, headMat)
	local result = false
	local position = matrix.T
	position.w = 1
	local posHeadSpace = position * viewMat
	local isInFront = posHeadSpace.z < 0
	local isInFrustum = false

	if isInFront then
		local posClipSpaceAverage = posHeadSpace * ProjectionMatrix
		local posNormalizedSpaceAverage = posClipSpaceAverage * 1 / posClipSpaceAverage.w
		isInFrustum = math.abs(posNormalizedSpaceAverage.x) < 1 and math.abs(posNormalizedSpaceAverage.y) < 1
		local dist = (position - headMat.T):Norm() * 0.01
		local W, H = GetEllipseWH(dist)
		local sum = posNormalizedSpaceAverage.x * posNormalizedSpaceAverage.x / (W * W) + posNormalizedSpaceAverage.y * posNormalizedSpaceAverage.y / (H * H)
		isWithinEllipse = sum <= 1

		if ShowEllipse and headMat then
			_EngineFuncs[344]()
			_EngineFuncs[349]("W = ", W, " H = ", H)
			_EngineFuncs[349]("DIST = ", dist)
		end

		result = isWithinEllipse
	end

	return result, isInFrustum
end

local ExcludeFlags = bit.bor(4, 32, 2048, 4096, 1073741824, 512, 1024, 2)

function RaycastMat(matStart, matEnd)
	local raycastStart = matStart.T
	local raycastEnd = matEnd.T
	local ray = raycastEnd - raycastStart
	local rayLength = ray:Norm()
	local raycastDir = ray:Normalize()
	local includeFlags = bit.bnot(bit.bor(1048576, 1073741824, 268435456, 8192)) + 1048576
	local queryID = _FFILocalFuncs[56](raycastStart, raycastDir, rayLength + 20, 5, includeFlags, ExcludeFlags)

	return queryID
end

function IsEnemyDetectedWithRaycast(query, targetLua, useCover)
	if not query then
		return true
	end

	useCover = useCover or true
	local count = #query
	local result = true

	for i = 1, count do
		local motionID = query[i].MediaIndex
		local shapeID = query[i].ShapeIndex
		local qf = _EngineFuncs[227](motionID, shapeID)
		local isCover = useCover and bit.band(qf, 1048576) == 1048576

		if isCover or _CScript.S05690214918219963317751702349857039(motionID) or _EngineFuncs[209](motionID)^0.6666666666666666 > 1100 then
			return false
		end
	end

	return result
end

function GetLuaIndexFromPeerID(peerID, players)
	local result = nil

	for playerID, playerData in pairs(players) do
		if playerData.lua ~= thisLuaIndex then
			local luaIndex = playerData.lua
			local currentPeerID = _EngineFuncs[357](luaIndex, "this", "MasterPeerID")

			if currentPeerID == peerID then
				result = luaIndex
			end
		end
	end

	return result
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function SetDetectedEnemiesDirect(PeerID, EnemyPeerID, Param, Value)
	local currentValue = DetectedEnemiesDirect[PeerID][EnemyPeerID][Param]

	if currentValue ~= Value then
		if Param == "IsInSonar" and Value then
			TRP_ValidTrophy(28)
		end

		DetectedEnemiesDirect[PeerID][EnemyPeerID][Param] = Value
		DetectedEnemiesDirect[PeerID][EnemyPeerID].UpdateNetProxy = true
	end
end

function UpdateNetProxy(PeerID, EnemyPeerID, Data)
	if IsMaster() then
		NetProxy.DetectedEnemiesDirect[PeerID][EnemyPeerID] = Data
	else
		_EngineFuncs[156](_CScript.S064917547925152843603234023498570398425(this.NetID), this.NetID, "UpdateNetProxy", PeerID, EnemyPeerID, Data)
	end
end

local FakeEnemies = {}
local FakeAllies = {}
local FakePeerID = -1
local MaxFakePeerID = 12

function AddFake(Params)
	local entry = {
		lua = Params.LuaIDX,
		NetID = Params.NetID,
		Scene = Params.Scene
	}

	if Params.IsOnMyTeam then
		FakeAllies[Params.LuaIDX] = entry
	else
		FakeEnemies[Params.LuaIDX] = entry
	end

	if IsMaster() then
		FakePeerID = FakePeerID + 1

		if MaxFakePeerID <= FakePeerID then
			FakePeerID = 0
		end

		local fakePeerID = MaxPlayerCount + FakePeerID
		NetIDtoFakePeerID[Params.NetID] = fakePeerID

		_EngineFuncs[156](-1, this.NetID, "AssignNetIDtoFakePeerID", Params.NetID, fakePeerID)
	end
end

function IsFakePlayer(PeerID)
	return MaxPlayerCount <= PeerID
end

function AssignNetIDtoFakePeerID(NetID, PeerID)
	NetIDtoFakePeerID[NetID] = PeerID
end

function RemoveFake(LuaIDX)
	local entry = EnemyList[LuaIDX]
	local isOnMyTeam = false

	if not entry then
		entry = AllyList[LuaIDX]
		isOnMyTeam = true
	end

	if entry then
		local fakePeerID = NetIDtoFakePeerID[entry.NetID]

		if isOnMyTeam then
			AllyList[LuaIDX] = nil
		else
			if not _CScript.S06701413753424859944311602349857039() and fakePeerID then
				DetectedEnemiesDirect[MasterPeerID][fakePeerID] = nil
			end

			EnemiesDetectionData[LuaIDX] = nil
			EnemyList[LuaIDX] = nil
		end
	elseif FakeAllies[LuaIDX] then
		FakeAllies[LuaIDX] = nil
	elseif FakeEnemies[LuaIDX] then
		FakeEnemies[LuaIDX] = nil
	else
		_EngineFuncs[349]("Trying to remove fake (lure) with an invalid LuaIDX = ", LuaIDX)
	end
end

function CreateEnemyDetectionData(LuaIDX, EnemyData)
	if not EnemiesDetectionData[LuaIDX] then
		EnemiesDetectionData[LuaIDX] = {
			Timer = -1,
			SonarTimer = -1,
			IsDetected = false,
			ForceDetection = false,
			IsDetectable = true,
			IsInFrustum = false,
			IsVisible = false,
			IsTeleported = false,
			IntelAlphaFadeTimer = -1,
			PreVisualDetectionTimer = -1,
			IsRaycasted = false,
			PeerID = EnemyData.FakePeerID or _EngineFuncs[352](EnemyData.lua, 24),
			Scene = EnemyData.Scene or LUA_GetSceneMediaIndex(EnemyData.lua)
		}
	end
end

function CreateAllyDetectionData(LuaIDX, AllyData)
	if not AlliesDetectionData[LuaIDX] then
		AlliesDetectionData[LuaIDX] = {
			Scene = AllyData.Scene or LUA_GetSceneMediaIndex(AllyData.lua)
		}
	end
end

local MotionDeferredQueries = nil

function UpdatePreMotion()
	local headMat = _EngineFuncs[352](CAMERALUA, 1)

	if headMat == nil then
		return
	end

	local viewMat = _FFILocalFuncs[159](headMat)
	local playerLUA = CastMode and CurrentCastPlayerLUA or LocalPlayerLUA
	MotionDeferredQueries = {}

	if CastMode then
		for playerLuaIndex, playerData in pairs(CastModePlayers) do
			if playerLuaIndex ~= CurrentCastPlayerLUA then
				if not CastData[playerLuaIndex] then
					CastData[playerLuaIndex] = {
						Scene = playerData.Scene or LUA_GetSceneMediaIndex(playerData.lua)
					}
				end

				local detectionData = CastData[playerLuaIndex]
				local scene = detectionData.Scene
				local headMatPlayer = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "BB_M_Neck"))
				local leftUpLegMat = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "EX_L_UpLeg_Roll2"))
				local rightUpLegMat = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "EX_R_UpLeg_Roll2"))
				local midPoint = (leftUpLegMat.T + rightUpLegMat.T) * 0.5
				midPoint.w = 1
				local bottomMat = _FFILocalFuncs[151](midPoint)
				local queryIDHead = RaycastMat(headMat, headMatPlayer)
				local queryIDBottom = RaycastMat(headMat, bottomMat)
				playerData.QueryHeadID = queryIDHead
				playerData.QueryBottomID = queryIDBottom

				table.insert(MotionDeferredQueries, queryIDHead)
				table.insert(MotionDeferredQueries, queryIDBottom)
			end
		end
	else
		local allies = AllyList
		local enemies = EnemyList
		local masterTeam = CastMode and CurrentCastPlayerTeam or LocalPlayerTeam

		for luaIDX, data in pairs(FakeEnemies) do
			local fakePeerID = NetIDtoFakePeerID[data.NetID]

			if fakePeerID then
				data.FakePeerID = fakePeerID
				enemies[luaIDX] = data
				FakeEnemies[luaIDX] = nil

				CreateEnemyDetectionData(luaIDX, data)
			end
		end

		for luaIDX, data in pairs(FakeAllies) do
			local fakePeerID = NetIDtoFakePeerID[data.NetID]

			if fakePeerID then
				data.FakePeerID = fakePeerID
				allies[luaIDX] = data
				FakeAllies[luaIDX] = nil

				CreateAllyDetectionData(luaIDX, data)
			end
		end

		for enemyLuaIndex, enemyData in pairs(enemies) do
			local enemyDetectionData = EnemiesDetectionData[enemyLuaIndex]

			if enemyDetectionData.IsDetectable then
				local scene = enemyDetectionData.Scene
				local headMatEnemy = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "BB_M_Neck"))
				local leftUpLegMat = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "EX_L_UpLeg_Roll2"))
				local rightUpLegMat = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "EX_R_UpLeg_Roll2"))
				local midPoint = (leftUpLegMat.T + rightUpLegMat.T) * 0.5
				midPoint.w = 1
				local bottomMat = _FFILocalFuncs[151](midPoint)
				local queryIDHead = RaycastMat(headMat, headMatEnemy)
				local queryIDBottom = RaycastMat(headMat, bottomMat)
				enemyDetectionData.QueryHeadID = queryIDHead
				enemyDetectionData.QueryBottomID = queryIDBottom

				table.insert(MotionDeferredQueries, queryIDHead)
				table.insert(MotionDeferredQueries, queryIDBottom)
			end
		end

		for allyLuaIndex, allyData in pairs(allies) do
			local allyDetectionData = AlliesDetectionData[allyLuaIndex]
			local scene = allyDetectionData.Scene
			local headMatAlly = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "BB_M_Neck"))
			local leftUpLegMat = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "EX_L_UpLeg_Roll2"))
			local rightUpLegMat = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "EX_R_UpLeg_Roll2"))
			local midPoint = (leftUpLegMat.T + rightUpLegMat.T) * 0.5
			midPoint.w = 1
			local bottomMat = _FFILocalFuncs[151](midPoint)
			local queryIDHead = RaycastMat(headMat, headMatAlly)
			local queryIDBottom = RaycastMat(headMat, bottomMat)
			allyDetectionData.QueryHeadID = queryIDHead
			allyDetectionData.QueryBottomID = queryIDBottom

			table.insert(MotionDeferredQueries, queryIDHead)
			table.insert(MotionDeferredQueries, queryIDBottom)
		end
	end
end

function UpdateDisplayIA()
	if ForcePlayerIntels and not CastMode then
		return
	end

	local playerLUA = CastMode and CurrentCastPlayerLUA or LocalPlayerLUA

	if not playerLUA then
		return
	end

	local headMat = _EngineFuncs[352](CAMERALUA, 1)

	if headMat == nil then
		return
	end

	local viewMat = _FFILocalFuncs[159](headMat)
	local allies = AllyList
	local enemies = EnemyList
	local masterTeam = CastMode and CurrentCastPlayerTeam or LocalPlayerTeam

	if CastMode then
		for playerLuaIndex, playerData in pairs(CastModePlayers) do
			if playerLuaIndex ~= CurrentCastPlayerLUA then
				local queryResults = _EngineFuncs[181](MotionDeferredQueries)
				local headQuery = queryResults[playerData.QueryHeadID]
				local isRaycasted = IsEnemyDetectedWithRaycast(headQuery, playerData.lua)

				if not isRaycasted then
					local bottomQuery = queryResults[playerData.QueryBottom]
					isRaycasted = isRaycasted or IsEnemyDetectedWithRaycast(bottomQuery, playerData.lua)
				end

				_EngineFuncs[391](DETECTION_BAG, isRaycasted and 1 or 0, playerLuaIndex, 0)
			end
		end
	else
		local iamDetectedState = 0
		local iamDetectedParams = nil
		local queryResults = _EngineFuncs[181](MotionDeferredQueries)

		for enemyLuaIndex, enemyData in pairs(enemies) do
			local enemyDetectionData = EnemiesDetectionData[enemyLuaIndex]

			if enemyDetectionData.IsDetectable then
				local peerID = enemyDetectionData.PeerID

				if not _CScript.S06701413753424859944311602349857039() and not DetectedEnemiesDirect[MasterPeerID][peerID] then
					DetectedEnemiesDirect[MasterPeerID][peerID] = {
						DetectionType = 0,
						IsInSonar = false,
						UpdateNetProxy = true
					}
				end

				local scene = enemyDetectionData.Scene
				local isInEllipse = false
				local headMatEnemy = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "BB_M_Neck"))
				local pos = headMatEnemy.T

				if enemyDetectionData.LastPos then
					local dist = (enemyDetectionData.LastPos - pos):Norm()

					if dist > 2000 then
						enemyDetectionData.IsTeleported = true
					end
				end

				enemyDetectionData.LastPos = pos:Clone()
				local leftUpLegMat = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "EX_L_UpLeg_Roll2"))
				local rightUpLegMat = _EngineFuncs[285](scene, _EngineFuncs[272](scene, "EX_R_UpLeg_Roll2"))
				local midPoint = (leftUpLegMat.T + rightUpLegMat.T) * 0.5
				midPoint.w = 1
				local bottomMat = _FFILocalFuncs[151](midPoint)
				local isHeadInEllipse, isHeadInFrustum = IsMatrixVisible(headMatEnemy, viewMat, headMat)
				local isBottomInEllipse, isBottomInFrustum = IsMatrixVisible(bottomMat, viewMat, headMat)
				local isInFrustum = isHeadInFrustum or isBottomInFrustum
				isInEllipse = isHeadInEllipse or isBottomInEllipse

				if ShowEllipse then
					DebugDrawProjectedEllipse(headMat, bottomMat)
				end

				local headQuery = queryResults[enemyDetectionData.QueryHeadID]
				local isRaycasted = IsEnemyDetectedWithRaycast(headQuery, enemyData.lua)

				if not isRaycasted then
					local bottomQuery = queryResults[enemyDetectionData.QueryBottomID]
					isRaycasted = isRaycasted or IsEnemyDetectedWithRaycast(bottomQuery, enemyData.lua)
				end

				if false then
					isRaycasted = false
				end

				local indirectData = DetectedEnemiesIndirect[enemyLuaIndex]

				if indirectData and (isRaycasted or indirectData.DetectionType == 5) then
					if enemyDetectionData.Timer <= indirectData.Life and not _CScript.S06701413753424859944311602349857039() then
						SetDetectedEnemiesDirect(MasterPeerID, peerID, "DetectionType", indirectData.DetectionType)
					end

					enemyDetectionData.Timer = math.max(enemyDetectionData.Timer, indirectData.Life)
					enemyDetectionData.IntelAlphaFadeTimer = math.max(enemyDetectionData.IntelAlphaFadeTimer, DetectionProperties.IndirectFadeOutTime.y)
				end

				if SonarDetection then
					local isInRespawnInvincibility = _EngineFuncs[352](enemyLuaIndex, 26)

					if not isInRespawnInvincibility then
						local headDir = headMatEnemy.T - SonarDetection.Position
						local bottomDir = bottomMat.T - SonarDetection.Position
						local headSqrDist = headDir:SqrNorm()
						local bottomSqrDist = bottomDir:SqrNorm()
						local isInSonar = false

						if (headSqrDist <= SonarDetection.SqrRadius or bottomSqrDist <= SonarDetection.SqrRadius) and (SonarDetection.SqrRadiusMin <= headSqrDist or SonarDetection.SqrRadiusMin <= bottomSqrDist) then
							if SonarDetection.MinDot and SonarDetection.Direction then
								if SonarDetection.MinDot <= _CScript.S0993150753276578927074420234985(headDir:Normalize(), SonarDetection.Direction) or SonarDetection.MinDot <= _CScript.S0993150753276578927074420234985(bottomDir:Normalize(), SonarDetection.Direction) then
									isInSonar = true
								end
							else
								isInSonar = true
							end
						end

						if isInSonar then
							enemyDetectionData.SonarTimer = math.max(enemyDetectionData.SonarTimer, DetectionProperties.SonarFadeOutTime.x)
							enemyDetectionData.IntelAlphaFadeTimer = math.max(enemyDetectionData.IntelAlphaFadeTimer, DetectionProperties.SonarFadeOutTime.y)

							if not _CScript.S06701413753424859944311602349857039() then
								SetDetectedEnemiesDirect(MasterPeerID, peerID, "IsInSonar", true)
							end
						end
					end
				end

				local isVisible = false

				if isRaycasted and isInEllipse then
					isVisible = true
				end

				_EngineFuncs[391](DETECTION_BAG, isRaycasted and 1 or 0, enemyLuaIndex, 0)

				if isVisible and not enemyDetectionData.IsVisible then
					enemyDetectionData.PreVisualDetectionTimer = DetectionProperties.InViewTimer
				elseif not isVisible and enemyDetectionData.IsVisible then
					enemyDetectionData.PreVisualDetectionTimer = -1
				end

				if isVisible then
					if enemyDetectionData.PreVisualDetectionTimer > 0 then
						enemyDetectionData.PreVisualDetectionTimer = enemyDetectionData.PreVisualDetectionTimer - _CScript.S0920048163272665575829650234985703984()
					else
						enemyDetectionData.Timer = math.max(enemyDetectionData.Timer, DetectionProperties.VisibilityFadeOutTime.x)
						enemyDetectionData.IntelAlphaFadeTimer = math.max(enemyDetectionData.IntelAlphaFadeTimer, DetectionProperties.VisibilityFadeOutTime.y)

						if not _CScript.S06701413753424859944311602349857039() then
							SetDetectedEnemiesDirect(MasterPeerID, peerID, "DetectionType", 3)
						end
					end
				elseif enemyDetectionData.IsVisible and not isRaycasted then
					enemyDetectionData.Timer = math.min(enemyDetectionData.Timer, DetectionProperties.OcclusionFadeOutTime.x)
					enemyDetectionData.IntelAlphaFadeTimer = math.min(enemyDetectionData.IntelAlphaFadeTimer, DetectionProperties.OcclusionFadeOutTime.y)
				elseif enemyDetectionData.IsRaycasted and not isRaycasted then
					enemyDetectionData.Timer = math.min(enemyDetectionData.Timer, DetectionProperties.OcclusionFadeOutTime.x)
					enemyDetectionData.IntelAlphaFadeTimer = math.min(enemyDetectionData.IntelAlphaFadeTimer, DetectionProperties.OcclusionFadeOutTime.y)
				end

				enemyDetectionData.IsVisible = isVisible
				enemyDetectionData.IsRaycasted = isRaycasted
				enemyDetectionData.IsInFrustum = isInFrustum
				local detectedEnemiesByEnemy = NetProxy.DetectedEnemiesDirect[peerID]

				if detectedEnemiesByEnemy ~= nil then
					for peerID, data in pairs(detectedEnemiesByEnemy) do
						if peerID == MasterPeerID then
							if data.IsInSonar then
								iamDetectedState = 4
								iamDetectedParams = {
									Time = DetectionProperties.SonarFadeOutTime
								}
							elseif data.DetectionType > 0 then
								iamDetectedState = math.max(iamDetectedState, data.DetectionType)

								if iamDetectedState == 3 then
									iamDetectedParams = {
										Time = DetectionProperties.VisibilityFadeOutTime
									}
								elseif iamDetectedState == 2 then
									iamDetectedParams = {
										Time = DetectionProperties.IndirectFadeOutTime
									}
								elseif iamDetectedState == 1 then
									iamDetectedParams = {
										Time = DetectionProperties.IndirectFadeOutTime
									}
								elseif iamDetectedState == 5 then
									iamDetectedParams = {
										Time = DetectionProperties.IndirectFadeOutTime
									}
								end
							end
						end
					end
				end
			end
		end

		if iamDetectedState ~= IamDetectedState then
			if iamDetectedState > 0 then
				_EngineFuncs[356](HUD_MANAGER, "PulseDetection", iamDetectedState, iamDetectedParams)
			else
				_EngineFuncs[356](HUD_MANAGER, "StopDetectionFeedback")
			end

			IamDetectedState = iamDetectedState
		end

		_EngineFuncs[353](WorldLUA, 19, IamDetectedState)

		for allyLuaIndex, allyData in pairs(allies) do
			if allyLuaIndex ~= playerLUA then
				local allyDetectionData = AlliesDetectionData[allyLuaIndex]
				local headQuery = queryResults[allyDetectionData.QueryHeadID]
				local isRaycasted = IsEnemyDetectedWithRaycast(headQuery, allyData.lua)

				if not isRaycasted then
					local bottomQuery = queryResults[allyDetectionData.QueryBottomID]
					isRaycasted = isRaycasted or IsEnemyDetectedWithRaycast(bottomQuery, allyData.lua)
				end

				_EngineFuncs[391](DETECTION_BAG, isRaycasted and 1 or 0, allyLuaIndex, 0)
			end
		end

		for enemyLuaIndex, enemyData in pairs(enemies) do
			local enemyDetectionData = EnemiesDetectionData[enemyLuaIndex]

			if enemyDetectionData.IsTeleported then
				ResetEnemy(enemyLuaIndex)

				enemyDetectionData.IsTeleported = false
			elseif enemyDetectionData.IsDetectable then
				if enemyDetectionData.ForceDetection then
					enemyDetectionData.Timer = 0
				end

				if (enemyDetectionData.Timer >= 0 or enemyDetectionData.SonarTimer >= 0) and not enemyDetectionData.IsDetected then
					enemyDetectionData.IsDetected = true
					local fadeInAmplitudeFactor = 1

					if not _CScript.S06701413753424859944311602349857039() and DetectedEnemiesDirect[MasterPeerID][enemyDetectionData.PeerID].IsInSonar then
						fadeInAmplitudeFactor = 3
					end

					_EngineFuncs[391](DETECTION_BAG, 2, enemyLuaIndex, 0)
				end

				if enemyDetectionData.Timer < 0 and not _CScript.S06701413753424859944311602349857039() then
					SetDetectedEnemiesDirect(MasterPeerID, enemyDetectionData.PeerID, "DetectionType", 0)
				end

				if enemyDetectionData.SonarTimer >= 0 then
					enemyDetectionData.SonarTimer = enemyDetectionData.SonarTimer - _CScript.S0920048163272665575829650234985703984()

					if enemyDetectionData.SonarTimer < 0 and not _CScript.S06701413753424859944311602349857039() then
						SetDetectedEnemiesDirect(MasterPeerID, enemyDetectionData.PeerID, "IsInSonar", false)
					end
				end

				if enemyDetectionData.Timer < 0 and enemyDetectionData.SonarTimer < 0 and enemyDetectionData.IsDetected then
					enemyDetectionData.IsDetected = false

					_EngineFuncs[391](DETECTION_BAG, 5, enemyLuaIndex, enemyDetectionData.IntelAlphaFadeTimer)

					enemyDetectionData.IntelAlphaFadeTimer = -1
				end

				if enemyDetectionData.Timer >= 0 then
					enemyDetectionData.Timer = enemyDetectionData.Timer - _CScript.S0920048163272665575829650234985703984()
				end
			end
		end

		if not _CScript.S06701413753424859944311602349857039() then
			local list = DetectedEnemiesDirect[MasterPeerID]

			for enemyPeerID, enemyData in pairs(list) do
				if not IsFakePlayer(enemyPeerID) and enemyData.UpdateNetProxy then
					UpdateNetProxy(MasterPeerID, enemyPeerID, enemyData)

					enemyData.UpdateNetProxy = false
				end
			end
		end

		DetectedEnemiesIndirect = {}
		SonarDetection = nil
	end
end

function GetEnemyDetectionDataByLUA(EnemyLUA)
	return EnemiesDetectionData[EnemyLUA]
end

function GetEnemyDetectionDataByPeerID(EnemyPeerID)
	for lua, data in pairs(EnemiesDetectionData) do
		if data.PeerID == EnemyPeerID then
			return data
		end
	end
end

function EnableEnemy(EnemyLUA)
	local enemyDetectionData = EnemiesDetectionData[EnemyLUA]

	if enemyDetectionData then
		enemyDetectionData.IsDetectable = true
	end
end

function EnableAllEnemies()
	for _, enemyDetectionData in pairs(EnemiesDetectionData) do
		enemyDetectionData.IsDetectable = true
	end
end

function ResetAllEnemies(bDisable, bResetForceDetection)
	bDisable = bDisable or false
	local isDetectable = not bDisable

	for luaIDX, enemyDetectionData in pairs(EnemiesDetectionData) do
		enemyDetectionData.Timer = -1
		enemyDetectionData.SonarTimer = -1
		enemyDetectionData.IsDetected = false
		enemyDetectionData.IsRaycasted = false
		enemyDetectionData.IsVisible = false
		enemyDetectionData.IsDetectable = isDetectable

		if bResetForceDetection then
			enemyDetectionData.ForceDetection = false
		end

		if not _CScript.S06701413753424859944311602349857039() then
			DetectedEnemiesDirect[MasterPeerID][enemyDetectionData.PeerID].DetectionType = 0
			DetectedEnemiesDirect[MasterPeerID][enemyDetectionData.PeerID].IsInSonar = false
			DetectedEnemiesDirect[MasterPeerID][enemyDetectionData.PeerID].UpdateNetProxy = true
		end

		_EngineFuncs[391](DETECTION_BAG, 3, luaIDX, 0)
	end
end

function ResetEnemy(LuaIDX, bDisable, bResetForceDetection)
	bDisable = bDisable or false
	local isDetectable = not bDisable
	local enemyDetectionData = EnemiesDetectionData[LuaIDX]

	if not enemyDetectionData then
		return
	end

	enemyDetectionData.Timer = -1
	enemyDetectionData.SonarTimer = -1
	enemyDetectionData.IsDetected = false
	enemyDetectionData.IsRaycasted = false
	enemyDetectionData.IsVisible = false
	enemyDetectionData.IsDetectable = isDetectable

	if bResetForceDetection then
		enemyDetectionData.ForceDetection = false
	end

	if not _CScript.S06701413753424859944311602349857039() then
		DetectedEnemiesDirect[MasterPeerID][enemyDetectionData.PeerID].DetectionType = 0
		DetectedEnemiesDirect[MasterPeerID][enemyDetectionData.PeerID].IsInSonar = false
		DetectedEnemiesDirect[MasterPeerID][enemyDetectionData.PeerID].UpdateNetProxy = true
	end

	_EngineFuncs[391](DETECTION_BAG, 3, LuaIDX, 0)
end

CastMode = false
CastData = {}

function SetCastMode(bIsCastMode, CurrentPlayerLUA)
	if not CurrentPlayerLUA then
		return
	end

	CastMode = bIsCastMode

	_EngineFuncs[391](DETECTION_BAG, 4, CurrentPlayerLUA, bIsCastMode and 2 or 0)

	CurrentCastPlayerLUA = CurrentPlayerLUA
	CurrentCastPlayerTeam = _EngineFuncs[357](CurrentCastPlayerLUA, "GetTeam")
end

function ForceDetection(LuaIDX, bForce, _FadeInAmplitude)
	_FadeInAmplitude = _FadeInAmplitude or 5
	local enemyDetectionData = EnemiesDetectionData[LuaIDX]

	if not enemyDetectionData then
		return
	end

	enemyDetectionData.ForceDetection = bForce
end

function IsPlayerDetected(LuaIDX)
	local result = true
	local enemyDetectionData = EnemiesDetectionData[LuaIDX]

	if enemyDetectionData then
		result = enemyDetectionData.IsDetected
	end

	return result
end
