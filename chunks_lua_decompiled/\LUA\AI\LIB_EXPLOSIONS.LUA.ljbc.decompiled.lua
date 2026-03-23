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

math.randomseed(_CScript.S09231836102136961342571202349857039())

local TestedPlayers = {}

function INTERNAL_AreOnSameTeam(playerID1, playerID2)
	local areOnSameTeam = nil

	if TestedPlayers[playerID1] and TestedPlayers[playerID1][playerID2] and _CScript.S09231836102136961342571202349857039() - TestedPlayers[playerID1][playerID2].Timestamp < 3000 then
		areOnSameTeam = TestedPlayers[playerID1][playerID2].AreOnSameTeam
	end

	if areOnSameTeam == nil then
		areOnSameTeam = _EngineFuncs[357](PLAYER_MANAGER, "AreOnSameTeam", playerID1, playerID2)
		TestedPlayers[playerID1] = TestedPlayers[playerID1] or {}
		TestedPlayers[playerID1][playerID2] = TestedPlayers[playerID1][playerID2] or {}
		TestedPlayers[playerID1][playerID2] = {
			AreOnSameTeam = areOnSameTeam,
			Timestamp = _CScript.S09231836102136961342571202349857039()
		}
		TestedPlayers[playerID2] = TestedPlayers[playerID2] or {}
		TestedPlayers[playerID2][playerID1] = TestedPlayers[playerID2][playerID1] or {}
		TestedPlayers[playerID2][playerID1] = {
			AreOnSameTeam = areOnSameTeam,
			Timestamp = _CScript.S09231836102136961342571202349857039()
		}
	end

	return areOnSameTeam
end

function PreloadExplosions()
	EXPLOSIONS_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_EXPLOSIONS.LUA")
	PLAYER_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
end

function DoExplosion(position, centerRadius, radius, minDamage, maxDamage, damageFactor, expandSpeed, explosionSound, optionalMultiplicatorOnSelf, infosForDamages)
	local sourceNetID = this.NetID
	local owner = GetOwner()
	local weaponID = this.WeaponID

	_EngineFuncs[356](EXPLOSIONS_MANAGER, "AddExplosion", position, centerRadius, radius, minDamage, maxDamage, damageFactor, expandSpeed, explosionSound, sourceNetID, owner, weaponID, optionalMultiplicatorOnSelf, infosForDamages)
end

function DoFireworkExplosion(matrix, centerRadius, radius, minDamage, maxDamage, damageFactor, expandSpeed, optionalMultiplicatorOnSelf, infosForDamages)
	local sourceNetID = this.NetID
	local owner = GetOwner()
	local weaponID = this.WeaponID

	_EngineFuncs[356](EXPLOSIONS_MANAGER, "AddFireworkExplosion", matrix, centerRadius, radius, minDamage, maxDamage, damageFactor, expandSpeed, sourceNetID, owner, weaponID, optionalMultiplicatorOnSelf, infosForDamages)
end

local function GetRandomOrthogonalVector(vect)
	local ortho = nil
	local normalVect = vect:Normalize(true)

	repeat
		ortho = Vector4(2 * math.random() - 1, 2 * math.random() - 1, 2 * math.random() - 1, 1)
		ortho = (ortho - normalVect * ortho * normalVect):Normalize()
	until ortho and ortho:Norm() ~= 0 and ortho * vect <= 0.0001

	return ortho
end

local function IsInTable(myTable, value)
	for _, tableValue in pairs(myTable) do
		if tableValue == value then
			return true
		end
	end

	return false
end

local RequestCounter = 0
local DetectionInfos = {}
local DetectQueries = {}

function LaunchArePlayersInDetectionAreaOfMotionBody(detectionMotionID, detectionRadius, optionalExcludeAlliesOfPlayerID)
	local myMat = _FFILocalFuncs[78](detectionMotionID)
	local velocity = _FFILocalFuncs[65](detectionMotionID)

	return LaunchArePlayersInDetectionArea(myMat.T, velocity, detectionRadius, optionalExcludeAlliesOfPlayerID)
end

function LaunchArePlayersInDetectionArea(detectionPos, detectionVelocity, detectionRadius, optionalExcludeAlliesOfPlayerID)
	local dt = _CScript.S0920048163272665575829650234985703984()
	local deltaFromVelocity = dt / 1000 * detectionVelocity
	local objectsInOverlap = {}
	local luaAlreadyRejected = {}
	local overlapQuery = _FFILocalFuncs[43](detectionPos - deltaFromVelocity / 2, deltaFromVelocity / 2, detectionRadius, 120, 8388612)
	local overlapQueryResults = _EngineFuncs[182]()

	if overlapQueryResults and overlapQueryResults[overlapQuery] then
		local overlapMat = _FFILocalFuncs[145](detectionVelocity:Normalize(true), GetRandomOrthogonalVector(detectionVelocity), detectionPos - deltaFromVelocity)

		for i, val in ipairs(overlapQueryResults[overlapQuery]) do
			local motionID = val.MediaIndex
			local lua = _CScript.S053800167471736753394882023498570(motionID)

			if not luaAlreadyRejected[lua] then
				local isValidPlayerPart, isLure, isObject = nil

				if LUA_IsFlagPresent(lua, 4) then
					isValidPlayerPart = _EngineFuncs[357](lua, "Body_GetBoneFromMotion", motionID) ~= nil
					isLure = false
					isObject = false
				elseif LUA_IsFlagPresent(lua, 64) then
					isValidPlayerPart = false
					isLure = true
					isObject = false
				else
					isValidPlayerPart = false
					isLure = false
					isObject = true
				end

				if isValidPlayerPart or isLure or isObject then
					if isObject then
						local deltaPos = _FFILocalFuncs[79](motionID) - detectionPos
						local dir = deltaPos:Normalize(true)

						if dir * overlapMat.J <= 0 then
							local norm = deltaPos:Norm()
							objectsInOverlap[lua] = {
								Query = _FFILocalFuncs[56](detectionPos, dir, norm, 1)
							}

							table.insert(DetectQueries, objectsInOverlap[lua].Query)
						end
					else
						local playerID = isValidPlayerPart and _EngineFuncs[352](lua, 24) or _EngineFuncs[357](lua, "OwnerPlayerID")
						local isSameTeam = optionalExcludeAlliesOfPlayerID and INTERNAL_AreOnSameTeam(playerID, optionalExcludeAlliesOfPlayerID)

						if not isSameTeam then
							local deltaPos = _FFILocalFuncs[79](motionID) - detectionPos
							local dir = deltaPos:Normalize(true)

							if dir * overlapMat.J <= 0 then
								local norm = deltaPos:Norm()
								objectsInOverlap[lua] = {
									PlayerID = playerID,
									Query = _FFILocalFuncs[56](detectionPos, dir, norm, 1)
								}

								table.insert(DetectQueries, objectsInOverlap[lua].Query)
							end
						else
							luaAlreadyRejected[lua] = true
						end
					end
				else
					luaAlreadyRejected[lua] = true
				end
			end
		end
	end

	local queryID = RequestCounter
	DetectionInfos[queryID] = {
		Type = 0,
		ObjectsInOverlap = objectsInOverlap
	}
	RequestCounter = RequestCounter + 1

	return queryID
end

local function IsPlayerInGeometicalDetectionRadius(playerLua, detectionPos, detectionRadius, debugval)
	local otherPos = _EngineFuncs[352](playerLua, 23)
	local sqrDetectionRadius = detectionRadius * detectionRadius
	local result = false
	local dir, norm = nil

	if otherPos then
		local deltaPos = otherPos - detectionPos
		local sqrRadius = deltaPos:SqrNorm()

		if sqrRadius < sqrDetectionRadius then
			dir = deltaPos:Normalize(true)
			norm = deltaPos:Norm()
			result = true
		end
	end

	return result, dir, norm
end

function LaunchArePlayersInDetectionRadius(detectionPos, detectionRadius, optionalExcludeAlliesOfPlayerID)
	local queryID = RequestCounter
	local playerInOverlap = {}
	local players = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayerList")

	for playerID, player in pairs(players) do
		local lua = player.lua
		local otherplayerID = _EngineFuncs[352](lua, 24)
		local isSameTeam = optionalExcludeAlliesOfPlayerID and INTERNAL_AreOnSameTeam(otherplayerID, optionalExcludeAlliesOfPlayerID)

		if not isSameTeam then
			local isIn, dir, norm = IsPlayerInGeometicalDetectionRadius(lua, detectionPos, detectionRadius, playerID)

			if isIn then
				playerInOverlap[lua] = {
					PlayerID = otherplayerID,
					Query = _FFILocalFuncs[56](detectionPos, dir, norm, 1)
				}

				table.insert(DetectQueries, playerInOverlap[lua].Query)
			end
		end
	end

	DetectionInfos[queryID] = {
		Type = 1,
		TestedPlayers = playerInOverlap
	}
	RequestCounter = RequestCounter + 1

	return queryID
end

function LaunchIsPlayerInDetectionRadius(playerLua, detectionPos, detectionRadius, ignoreRaycast)
	local queryID = RequestCounter
	local isIn, dir, norm = IsPlayerInGeometicalDetectionRadius(playerLua, detectionPos, detectionRadius)
	local playerInOverlap = {}

	if isIn then
		local otherplayerID = _EngineFuncs[352](playerLua, 24)
		playerInOverlap[playerLua] = {
			PlayerID = otherplayerID
		}

		if not ignoreRaycast then
			playerInOverlap[playerLua].Query = _FFILocalFuncs[56](detectionPos, dir, norm, 1)

			table.insert(DetectQueries, playerInOverlap[playerLua].Query)
		end
	end

	DetectionInfos[queryID] = {
		Type = 1,
		TestedPlayers = playerInOverlap
	}
	RequestCounter = RequestCounter + 1

	return queryID
end

function LaunchAreLuresInDetectionRadius(detectionPos, detectionRadius, ignoredMotionID)
	local queryID = RequestCounter
	local overlapQuery = _FFILocalFuncs[44](detectionPos, detectionRadius, 50, 536870912)
	DetectionInfos[queryID] = {
		Type = 2,
		OverlapQuery = overlapQuery,
		IgnoredMotionID = ignoredMotionID
	}

	table.insert(DetectQueries, overlapQuery)

	RequestCounter = RequestCounter + 1

	return queryID
end

function LIBEXPLOSION_UpdatePostMotion()
	local detectionResults = {}
	local motionsRepresentingPlayers = {}
	local hasDetectedPlayer = false
	local hasDetectionQuery = false
	queryResults = _EngineFuncs[181](DetectQueries)

	for queryID, infos in pairs(DetectionInfos) do
		hasDetectionQuery = true
		detectionResults[queryID] = {}

		if infos.Type == 1 then
			if infos.TestedPlayers then
				for lua, PlayerInfos in pairs(infos.TestedPlayers) do
					if PlayerInfos.Query then
						if queryResults and queryResults[PlayerInfos.Query] and #queryResults[PlayerInfos.Query] == 1 then
							motionsRepresentingPlayers[lua] = motionsRepresentingPlayers[lua] or _EngineFuncs[357](lua, "GetMotionsRepresentingPlayer")

							if IsInTable(motionsRepresentingPlayers[lua], queryResults[PlayerInfos.Query][1].MediaIndex) then
								detectionResults[queryID][lua] = true
								hasDetectedPlayer = true
							end
						end
					else
						detectionResults[queryID][lua] = true
						hasDetectedPlayer = true
					end
				end
			end
		elseif infos.Type == 0 then
			if queryResults then
				for lua, objectInfos in pairs(infos.ObjectsInOverlap) do
					if queryResults[objectInfos.Query] and #queryResults[objectInfos.Query] == 1 then
						motionsRepresentingPlayers[lua] = motionsRepresentingPlayers[lua] or _EngineFuncs[357](lua, "GetMotionsRepresentingPlayer") or {
							LUA_GetMotionID(lua)
						}

						if IsInTable(motionsRepresentingPlayers[lua], queryResults[objectInfos.Query][1].MediaIndex) then
							detectionResults[queryID][lua] = true
							hasDetectedPlayer = true
						end
					end
				end
			end
		elseif infos.Type == 2 and queryResults then
			local queryResult = queryResults[infos.OverlapQuery]

			if queryResult then
				for _, v in ipairs(queryResult) do
					if v.MediaIndex ~= infos.IgnoredMotionID then
						local lua = _CScript.S053800167471736753394882023498570(v.MediaIndex)

						if LUA_IsFlagPresent(lua, 64) then
							detectionResults[queryID][lua] = true
						end
					end
				end
			end
		end
	end

	if hasDetectionQuery then
		OnReceiveDetectionResult(detectionResults, hasDetectedPlayer)
	end

	DetectionInfos = {}
	DetectQueries = {}
end

function INTERNAL_OnReceiveDetectionResult(detectionResults, hasDetectedPlayer)
	_EngineFuncs[351]("Asked detection without declaring OnReceiveDetectionResult")
end

OnReceiveDetectionResult = INTERNAL_OnReceiveDetectionResult

LIB_AddToUpdatePostMotion(LIBEXPLOSION_UpdatePostMotion)
