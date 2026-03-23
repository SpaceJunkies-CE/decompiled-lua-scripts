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

if AtFirst == nil then
	dofile(".\\LUA\\AI\\LIB_AI.LUA")
end

if DeepCopy == nil then
	dofile(".\\LUA\\TOOLS.LUA")
end

local mode = 0
local AlreadySeenCollisions = {}
local TriggeringPhysics = {}
local UseThisMotionIdAsDefault = true

local function GetKey(motionID, shape)
	if mode == 0 then
		return motionID .. ""
	elseif mode == 1 then
		return motionID .. ":" .. shape
	end
end

function GetObjectCollidingWith(motionID)
	local collided = {}
	local collisionInfos = _EngineFuncs[214](motionID)

	for _, info in ipairs(collisionInfos) do
		local collisionSourceKey = GetKey(info.MediaIndex, info.OtherBodyShapeIndex)
		collided[collisionSourceKey] = {
			colInfos = info,
			TriggeringMediaIndex = motionID
		}
	end

	return collided
end

function MergeCollisionsInfos(a, b)
	local result = DeepCopy(a)

	for bKey, bValue in pairs(b) do
		result[bKey] = bValue
	end

	return result
end

function ComputeCollisionsInfos(info, lua)
	local collisionPosition = info.colInfos.CurrentBodyWorldPoint
	local collisionNormal = info.colInfos.ContactDirection
	collisionNormal.w = 0
	collisionNormal = collisionNormal:Normalize():Clone()
	local speedDelta = Vector4(0)
	local otherEnergy, thisEnergy, thisSpeed, otherSpeed = nil

	if not _CScript.S05690214918219963317751702349857039(info.TriggeringMediaIndex) then
		local thisLocalPoint = _FFILocalFuncs[159](_FFILocalFuncs[78](info.TriggeringMediaIndex)) * collisionPosition
		local thisLinearVelocity = info.colInfos.CurrentBodyLinearVelocity
		local thisAngularVelocity = info.colInfos.CurrentBodyAngularVelocity
		local thisR = thisLocalPoint:Norm()
		local thisTangencialVelocity = thisAngularVelocity^thisLocalPoint
		local thisMass = _CScript.S0539084186795617733575830234985703(info.TriggeringMediaIndex)
		thisSpeed = thisLinearVelocity + thisTangencialVelocity
		thisEnergy = 0.5 * thisMass * 0.0001 * thisSpeed * thisSpeed * thisSpeed:Normalize(true)
		speedDelta = speedDelta - thisSpeed
	else
		thisEnergy = Vector4(0)
		thisSpeed = Vector4(0)
	end

	local isLikeStatic = _CScript.S05690214918219963317751702349857039(info.colInfos.MediaIndex) or not lua

	if not isLikeStatic then
		local otherPosition = info.colInfos.OtherBodyWorldPoint
		local otherLocalPoint = _FFILocalFuncs[159](_FFILocalFuncs[78](info.colInfos.MediaIndex)) * otherPosition
		local otherLinearVelocity = info.colInfos.OtherBodyLinearVelocity
		local otherAngularVelocity = info.colInfos.OtherBodyAngularVelocity
		local otherR = otherLocalPoint:Norm()
		local otherTangencialVelocity = otherAngularVelocity^otherLocalPoint
		local otherMass = math.min(_CScript.S0539084186795617733575830234985703(info.colInfos.MediaIndex), 1000)
		otherSpeed = otherLinearVelocity + otherTangencialVelocity
		otherEnergy = 0.5 * otherMass * 0.0001 * otherSpeed * otherSpeed * otherSpeed:Normalize(true)
		speedDelta = speedDelta + otherSpeed
	else
		otherEnergy = Vector4(0)
		otherSpeed = Vector4(0)
	end

	local speedDeltaOnNormal = math.abs(speedDelta * collisionNormal)
	local collisionInfos = {
		Type = "collision",
		CurrentMotionID = info.TriggeringMediaIndex,
		CurrentMotionShapeId = info.colInfos.CurrentShapeId,
		CurrentMotionShape = info.colInfos.CurrentBodyShapeIndex,
		CurrentMotionSpeed = thisSpeed,
		OtherMotionID = info.colInfos.MediaIndex,
		OtherMotionShapeId = info.colInfos.OtherShapeId,
		OtherMotionShape = info.colInfos.OtherBodyShapeIndex,
		OtherMotionSpeed = otherSpeed,
		OtherLUA = lua,
		Position = collisionPosition,
		Normal = collisionNormal,
		Incidence = (-collisionNormal):Clone(),
		SpeedDeltaOnNormal = speedDeltaOnNormal,
		Energy = math.abs((otherEnergy - thisEnergy) * collisionNormal)
	}

	return collisionInfos
end

function UseThisAsDefault(value)
	UseThisMotionIdAsDefault = value
end

function AddCollisionToDetection(motionID)
	TriggeringPhysics[motionID] = {
		SeenCollisions = 0
	}

	_CScript.S052116108867009035172967023498570398425146325278481994957(motionID, true)
end

function RemoveCollisionFromDetection(motionID)
	TriggeringPhysics[motionID] = nil

	table.remove(TriggeringPhysics, motionID)
end

function NotifyExitingCollisions(collided)
	for collisionSourceKey, _ in pairs(AlreadySeenCollisions) do
		if not collided[collisionSourceKey] then
			if OnCollisionExit then
				OnCollisionExit(AlreadySeenCollisions[collisionSourceKey].MotionID, AlreadySeenCollisions[collisionSourceKey].Shape)
			end

			AlreadySeenCollisions[collisionSourceKey] = nil
		end
	end
end

function NotifyNewCollisions(collided)
	for collisionSourceKey, info in pairs(collided) do
		local collisionSourceMotionID = info.colInfos.MediaIndex
		local collisionSourceShape = info.colInfos.OtherBodyShapeIndex
		local lua = _CScript.S053800167471736753394882023498570(collisionSourceMotionID)
		local isNotSelf = lua ~= _CScript.S03770792633994897650922102349857039842514()

		if isNotSelf and _CScript.S0620165585217836727994900234985703984251463252784819949(info.colInfos.CurrentShapeId) then
			local collisionInfos = ComputeCollisionsInfos(info, lua)

			if AlreadySeenCollisions[GetKey(collisionSourceMotionID, collisionSourceShape)] == nil then
				AlreadySeenCollisions[GetKey(collisionSourceMotionID, collisionSourceShape)] = {
					MotionID = collisionSourceMotionID,
					Shape = collisionSourceShape
				}

				if OnNewCollision then
					OnNewCollision(collisionInfos)
				end
			end
		end
	end
end

function CollisionDetection()
	local collided = {}
	local hadCollisionEvent = false

	for motionID, watchedMotionsInfos in pairs(TriggeringPhysics) do
		local colNumb = _CScript.S054206137792954293514396023498570398425146325278481(motionID)

		if colNumb ~= watchedMotionsInfos.SeenCollisions then
			collided = MergeCollisionsInfos(collided, GetObjectCollidingWith(motionID))
			watchedMotionsInfos.SeenCollisions = colNumb
			hadCollisionEvent = true
		end
	end

	if hadCollisionEvent then
		NotifyExitingCollisions(collided)
		NotifyNewCollisions(collided)
	end
end

AtFirst("CollisionDetection", function ()
	local count = 0

	for motionID, _ in pairs(TriggeringPhysics) do
		count = count + 1
	end

	if count == 0 then
		AddCollisionToDetection(this.MotionID or this.MotionStaticID)
	end
end)
