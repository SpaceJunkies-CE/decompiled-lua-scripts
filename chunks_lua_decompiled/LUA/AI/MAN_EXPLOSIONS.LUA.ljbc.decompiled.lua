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
dofile(".\\LUA\\AI\\LIB_DECAL.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile("./LUA/AI/LIB_FX.LUA")

EXPLODES = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\EXPLODES.LUA")
SOUND_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SOUND.LUA")
CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")

math.randomseed(_CScript.S09231836102136961342571202349857039())

local ExplosiveDamageInfosBase = {
	Strength = 10000,
	Type = 1
}
local ExplosionsToApply = {}
local Explosions = {}
local Counter = 0
local RaysToDo = {}
local FireworkExplosions = {}
local FireworkExplosionsCounter = 0
local FragmentConeRepartitions = {
	[math.pi / 20] = 1,
	[math.pi / 5] = 3,
	[9 * math.pi / 20] = 5
}
local FragmentRadius = 3

function InitAI()
	this = {
		NetName = "Explosions_Manager"
	}

	InitNetworkSimple()
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
end

function UpdateAI()
	UpdateApplyExplosion()
	PrepareRays()
	UpdateFireworkExplosionsVisual()
end

function UpdatePostMotion()
	ExecuteRays()
	UpdateExplosionsDelete()
end

function AddExplosion(position, centerRadius, radius, minDamage, maxDamage, damageFactor, expandSpeed, explosionSound, sourceNetID, owner, weaponID, optionalMultiplicatorOnSelf, infosForDamages, isNet)
	if not radius then
		_EngineFuncs[351]("this explosion radius is not valid")
	end

	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "AddExplosion", position, centerRadius, radius, minDamage, maxDamage, damageFactor, expandSpeed, explosionSound, sourceNetID, owner, weaponID, optionalMultiplicatorOnSelf, nil, true)

		Explosions[Counter] = {
			Type = 1,
			StartTime = _CScript.S06610442268839753174928102349857039842(),
			Position = position,
			Radius = radius,
			CenterRadius = centerRadius,
			MaxDamage = maxDamage,
			MinDamage = minDamage or 1,
			DamageFactor = damageFactor or 1,
			SourceNetID = sourceNetID,
			Source = _EngineFuncs[162](sourceNetID),
			AlreadyDamagedLUA = {},
			AlreadyDamagedMotions = {},
			Owner = owner,
			WeaponID = weaponID,
			MultiplicatorOnSelf = optionalMultiplicatorOnSelf,
			InfosForDamages = infosForDamages
		}

		AskApplyExplosion(Counter)

		Counter = Counter + 1
	end

	explosionSound = explosionSound or "Play_Asteroid_Explode_Big"

	_EngineFuncs[356](SOUND_MANAGER, "LaunchSound", explosionSound, position, 4000)
	AddExplosionFX(position, nil, EXPLOSION_BIG, radius)
	AddSphericalDecal(5, true, position)
end

function AddFireworkExplosion(matrix, centerRadius, radius, minDamage, maxDamage, damageFactor, expandSpeed, sourceNetID, owner, weaponID, optionalMultiplicatorOnSelf, infosForDamages, isNet)
	if not radius then
		_EngineFuncs[351]("[EXPLOSION] this explosion radius is not valid : ", radius)
	end

	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "AddFireworkExplosion", matrix, centerRadius, radius, minDamage, maxDamage, damageFactor, expandSpeed, sourceNetID, owner, weaponID, optionalMultiplicatorOnSelf, nil, true)

		Explosions[Counter] = {
			Type = 2,
			StartTime = _CScript.S06610442268839753174928102349857039842(),
			Position = matrix.T:Clone(),
			Radius = radius,
			CenterRadius = centerRadius,
			MaxDamage = maxDamage,
			MinDamage = minDamage or 1,
			DamageFactor = damageFactor or 1,
			SourceNetID = sourceNetID,
			Source = _EngineFuncs[162](sourceNetID),
			AlreadyDamagedLUA = {},
			AlreadyDamagedMotions = {},
			Owner = owner,
			WeaponID = weaponID,
			MultiplicatorOnSelf = optionalMultiplicatorOnSelf,
			InfosForDamages = infosForDamages
		}

		AskApplyExplosion(Counter)

		Counter = Counter + 1
	end

	AddExplosionFX(matrix.T:Clone(), nil, EXPLOSION_BIG, radius * 1)

	explosionSound = "Play_Wea_Slingshot_Explosion"

	_EngineFuncs[356](SOUND_MANAGER, "LaunchSound", explosionSound, matrix.T, 4000)
	CreateFireworkExplosions(matrix, radius, centerRadius, radius * 0.35)
	AddSphericalDecal(5, true, matrix.T:Clone())
end

function AskApplyExplosion(explosionID)
	local explosion = Explosions[explosionID]
	explosion.IsApplied = false
	ExplosionsToApply[explosionID] = true
end

function UpdateApplyExplosion()
	for explosionID, _ in pairs(ExplosionsToApply) do
		ApplyExplosion(explosionID)
	end

	ExplosionsToApply = {}
end

function ApplyExplosion(explosionID)
	local explosion = Explosions[explosionID]
	local query = _FFILocalFuncs[45](explosion.Position, explosion.Radius, 1000, 131333, 64)
	local results = _EngineFuncs[182]()

	if results[query] then
		local numberOfResult = #results[query]

		if numberOfResult == 1000 then
			_EngineFuncs[351]("[EXPLOSION][GPP]Sphere overlap has reach maximum number of result ", numberOfResult)
		end

		local isLuaSeen = {}

		for _, result in pairs(results[query]) do
			if _CScript.S0620165585217836727994900234985703984251463252784819949(result.ShapeId) then
				local motionID = result.MediaIndex
				local lua = _CScript.S053800167471736753394882023498570(motionID)

				if _CScript.S0427097092706268675145110234985703984251(lua) and lua and lua ~= explosion.Source and not isLuaSeen[lua] and not explosion.AlreadyDamagedLUA[lua] and not explosion.AlreadyDamagedMotions[motionID] then
					local otherPos = _EngineFuncs[352](lua, 23) or _FFILocalFuncs[79](motionID)
					local dir = otherPos - explosion.Position
					local norm = dir:Norm()

					if norm > 0 then
						dir = dir / norm
						local isLikePlayer = LUA_IsFlagPresent(lua, 4)

						if not isLikePlayer or not _EngineFuncs[357](lua, "GetMotionsRepresentingPlayer") then
							local motionsToHit = {
								motionID
							}
						end

						isLuaSeen[lua] = true

						table.insert(RaysToDo, {
							ExplosionID = explosionID,
							Direction = dir:Clone(),
							Norm = norm,
							MotionsToHit = motionsToHit,
							LUA = lua,
							OtherPos = otherPos,
							DefaultHitMotion = motionID
						})
					end
				end
			end
		end
	end

	explosion.IsApplied = true
end

function UpdateExplosionsDelete()
	for explosionID, explosion in pairs(Explosions) do
		local timeSpent = _CScript.S06610442268839753174928102349857039842() - explosion.StartTime

		if explosion.IsApplied and (not explosion.Lifetime or explosion.Lifetime <= timeSpent) then
			Explosions[explosionID] = nil
		end
	end
end

local QueryList = {}
local HasQueries = false

function PrepareRays()
	for id, ray in pairs(RaysToDo) do
		local explosion = Explosions[ray.ExplosionID]

		if explosion then
			ray.Query = _FFILocalFuncs[56](explosion.Position, ray.Direction, ray.Norm, 1, 4294967295.0, 134217728)
			HasQueries = true

			table.insert(QueryList, ray.Query)
		else
			RaysToDo[id] = nil
		end
	end
end

function ExecuteRays()
	if not HasQueries then
		return
	end

	local results = _EngineFuncs[181](QueryList)

	for id, ray in pairs(RaysToDo) do
		if _CScript.S0427097092706268675145110234985703984251(ray.LUA) then
			local explosion = Explosions[ray.ExplosionID]
			local numberOfDetections = results[ray.Query] and #results[ray.Query] or 0
			local hitMotion = numberOfDetections == 0 and ray.DefaultHitMotion or results[ray.Query][1].MediaIndex
			local hasHitObject = numberOfDetections == 0 or IsInList(hitMotion, ray.MotionsToHit)
			local collidedLUA = _CScript.S053800167471736753394882023498570(hitMotion)
			local collidedShapeProtectFromExplosion = LUA_IsFlagPresent(ray.LUA, 4) and numberOfDetections > 0 and _EngineFuncs[357](collidedLUA, "IsShapeIDProtectingFromExplosion", results[ray.Query][1].ShapeId)

			if LUA_IsFlagPresent(ray.LUA, 4) then
				local playerNetName = _EngineFuncs[357](ray.LUA, "this", "NetName")
				local playerName = _EngineFuncs[357](ray.LUA, "NetProxy", "PlayerName")
			end

			if not explosion.AlreadyDamagedLUA[ray.LUA] and hasHitObject and not collidedShapeProtectFromExplosion then
				local replacedPosForDamages = ray.OtherPos:Clone()

				if LUA_IsFlagPresent(ray.LUA, 4) then
					local delta = math.abs(explosion.Position.z - replacedPosForDamages.z)
					local dir = (explosion.Position.z - replacedPosForDamages.z) / delta
					replacedPosForDamages.z = replacedPosForDamages.z + math.min(delta, 80) * dir
				end

				local dist = (explosion.Position - replacedPosForDamages):Norm()

				if not _EngineFuncs[357](ray.LUA, "DoTakeMultipleDamageOnExplosion") then
					explosion.AlreadyDamagedLUA[ray.LUA] = true
				else
					explosion.AlreadyDamagedMotions[hitMotion] = true
				end

				local damage = {
					Direction = ray.Direction,
					HitDist = dist,
					HitPos = _FFILocalFuncs[79](hitMotion),
					HitMotion = hitMotion,
					ObjectLUA = ray.LUA,
					ExplosionID = ray.ExplosionID
				}

				if explosion.MaxDamage > 0 then
					ApplyDamage(damage)
				end

				_EngineFuncs[356](damage.ObjectLUA, "AddImpulse", damage.Direction * 5000, damage.HitPos, damage.HitMotion, delay)
			end
		else
			_EngineFuncs[351]("[EXPLOSION]LUA hit by the explosion is not loaded: ", _EngineFuncs[295](ray.LUA))
		end

		RaysToDo[id] = nil
	end

	QueryList = {}
	HasQueries = false
end

function ApplyDamage(damage)
	local explosion = Explosions[damage.ExplosionID]

	if _CScript.S0427097092706268675145110234985703984251(damage.ObjectLUA) then
		local radius = damage.HitDist
		local maxRadius = explosion.Radius
		local minRadius = explosion.CenterRadius
		local penetrationFactor = math.min(1, (maxRadius - radius) / (maxRadius - minRadius))
		local damageToApply = _CScript.S026414473385570074520150023498(explosion.MinDamage, explosion.MaxDamage, penetrationFactor^explosion.DamageFactor)

		if LUA_IsFlagPresent(damage.ObjectLUA, 4) then
			local playerLUA = _EngineFuncs[357](damage.ObjectLUA, "GetAttachedPlayer") or damage.ObjectLUA

			if explosion.MultiplicatorOnSelf and explosion.Owner == _EngineFuncs[352](playerLUA, 24) then
				damageToApply = damageToApply * explosion.MultiplicatorOnSelf
			end

			if explosion.InfosForDamages and explosion.InfosForDamages.MultiplicatorByPlayerID then
				local multiplicatorOnThisPlayer = explosion.InfosForDamages.MultiplicatorByPlayerID[_EngineFuncs[352](playerLUA, 24)]

				if multiplicatorOnThisPlayer then
					damageToApply = damageToApply * multiplicatorOnThisPlayer
				end
			end
		end

		damageToApply = math.max(math.floor(damageToApply + 0.5), 1)
		local explosiveDamageInfos = {}

		for key, value in pairs(ExplosiveDamageInfosBase) do
			explosiveDamageInfos[key] = value
		end

		explosiveDamageInfos.Incidence = damage.Direction
		explosiveDamageInfos.Position = damage.HitPos
		explosiveDamageInfos.Normal = -damage.Direction
		explosiveDamageInfos.ExplosionCenter = explosion.Position
		explosiveDamageInfos.ExplosionRadius = maxRadius
		explosiveDamageInfos.Damages = damageToApply
		explosiveDamageInfos.SourceNetID = explosion.SourceNetID
		explosiveDamageInfos.Owner = explosion.Owner
		explosiveDamageInfos.WeaponID = explosion.WeaponID

		if explosion.InfosForDamages then
			for key, value in pairs(explosion.InfosForDamages) do
				explosiveDamageInfos[key] = value
			end
		end

		local netID = LUA_GetNetID(damage.ObjectLUA)

		_EngineFuncs[384](damage.ObjectLUA, "OnDamage", explosiveDamageInfos)
	end
end

function GetRandomOrthogonalVector(vect)
	local ortho = nil
	local normalVect = vect:Normalize(true)

	repeat
		ortho = Vector4(2 * math.random() - 1, 2 * math.random() - 1, 2 * math.random() - 1, 1)
		ortho = (ortho - normalVect * ortho * normalVect):Normalize()
	until ortho and ortho:Norm() ~= 0 and ortho * vect <= 0.0001

	return ortho
end

function IsInList(object, list)
	for _, listObject in pairs(list) do
		if object == listObject then
			return true
		end
	end

	return false
end

function UpdateFireworkExplosionsVisual()
	for fireworkExplosionsId, fireworkExplosion in pairs(FireworkExplosions) do
		fireworkExplosion.Timer = fireworkExplosion.Timer + _CScript.S0920048163272665575829650234985703984()

		for fragmentId, fragment in pairs(fireworkExplosion.Fragments) do
			if fragment.Lifetime <= fireworkExplosion.Timer then
				local position = fragment.FinalPos

				DestroyFragment(fireworkExplosionsId, fragmentId)
				AddExplosionFX(position, nil, EXPLOSION_SMALL, fireworkExplosion.SubExplosionRadius)
			elseif fragment.Path then
				DisplayFragment(fireworkExplosionsId, fragmentId)
			end
		end
	end
end

function DisplayFragment(fireworkExplosionsId, fragmentId)
	local fireworkExplosion = FireworkExplosions[fireworkExplosionsId]
	local fragment = fireworkExplosion.Fragments[fragmentId]

	if fragment.FBX then
		local ratio = 1 - (1 - fireworkExplosion.Timer / fragment.Lifetime)^1.7
		local pos = GetPositionOnFragmentPath(fireworkExplosionsId, fragmentId, ratio * fragment.DistanceToMove)
		local mat = Matrix()
		mat.T = pos
	end
end

function GetPositionOnFragmentPath(fireworkExplosionsId, fragmentId, dist)
	local fireworkExplosion = FireworkExplosions[fireworkExplosionsId]
	local fragment = fireworkExplosion.Fragments[fragmentId]

	if not fireworkExplosion then
		_EngineFuncs[351]("fireworkExplosion id:" .. fireworkExplosionsId .. " noes not exist")
	end

	if not fragment then
		_EngineFuncs[351]("Fragment id:" .. fragmentId .. " noes not exist")
	end

	local distSum = 0
	local maxPos = nil

	for _, pathInfo in pairs(fragment.Path) do
		local nextSum = distSum + pathInfo.Length

		if dist <= nextSum then
			local dir = (pathInfo.To - pathInfo.From):Normalize(true)
			local position = pathInfo.From + dir * (dist - distSum)

			return position
		else
			maxPos = pathInfo.To
		end

		distSum = nextSum
	end

	return maxPos
end

function CreateRandomTimes(fireworkExplosionsId)
	local fireworkExplosion = FireworkExplosions[fireworkExplosionsId]
	fireworkExplosion.RandomTimes = {}
	local numberOfFragments = 0

	for _, number in pairs(FragmentConeRepartitions) do
		numberOfFragments = numberOfFragments + number
	end

	local deltaBetweenFragments = 300 / numberOfFragments

	for i = 1, numberOfFragments do
		local timer = 100 + (i + math.random() / 2) * deltaBetweenFragments

		table.insert(fireworkExplosion.RandomTimes, timer)
	end
end

function GetRandomTime(fireworkExplosionsId)
	local fireworkExplosion = FireworkExplosions[fireworkExplosionsId]

	return table.remove(fireworkExplosion.RandomTimes, math.random(#fireworkExplosion.RandomTimes))
end

function CreateFireworkExplosions(matrix, totalExplosionRadius, centralExplosionRadius, subExplosionRadius)
	local camProxy = _EngineFuncs[352](CAMERA, 0)

	if camProxy and camProxy.CameraMat and camProxy.HeadtoCameraMat then
		local headMat = camProxy.HeadtoCameraMat * camProxy.CameraMat
		local vector1 = (headMat.T - matrix.T):Normalize()
		local vector2 = GetRandomOrthogonalVector(vector1)
		local explosionBaseMatrix = _FFILocalFuncs[145](vector1, vector2, matrix.T)
		FireworkExplosionsCounter = FireworkExplosionsCounter + 1
		FireworkExplosions[FireworkExplosionsCounter] = {
			Timer = 0,
			ExplosionLeft = 0,
			TotalExplosionRadius = totalExplosionRadius,
			CentralExplosionRadius = centralExplosionRadius,
			SubExplosionRadius = subExplosionRadius,
			Fragments = {}
		}

		CreateRandomTimes(FireworkExplosionsCounter)

		for angle, numberOfFragment in pairs(FragmentConeRepartitions) do
			local angleMatrix = explosionBaseMatrix:Clone()

			_CScript.S04120815170287079325687302349857039842514632527848199(angleMatrix, Vector4(0, 2 * math.pi * math.random(), 0))

			for i = 1, numberOfFragment do
				local fragmentMat = angleMatrix:Clone()
				local theta = i * 2 * math.pi / numberOfFragment

				_CScript.S04120815170287079325687302349857039842514632527848199(fragmentMat, Vector4(0, theta, 0))
				_CScript.S04120815170287079325687302349857039842514632527848199(fragmentMat, Vector4(0, 0, angle))
				CreateNewFragment(FireworkExplosionsCounter, fragmentMat.T, fragmentMat.J)
			end
		end

		ComputeFireworkExplosions(FireworkExplosionsCounter)
	else
		_EngineFuncs[351]("Could not acces to camProxy values")
	end
end

function ComputeFireworkExplosions(FireworkExplosionsId)
	local fireworkExplosion = FireworkExplosions[FireworkExplosionsId]
	local allFragmentsComputed = true
	local step = 0

	repeat
		allFragmentsComputed = true
		step = step + 1

		for key, fragment in pairs(fireworkExplosion.Fragments) do
			local dist = fragment.DistanceToMove - fragment.DistanceMoved

			if dist > 1e-05 then
				fragment.Query = _FFILocalFuncs[57](fragment.Position, fragment.Direction, dist, 1)
				allFragmentsComputed = false
			elseif dist > 0 then
				fragment.Path[step] = {
					From = fragment.Position,
					To = fragment.Position + fragment.Direction * dist,
					Length = dist
				}
				fragment.FinalPos = fragment.Path[step].To
				fragment.Position = fragment.Position + dist * fragment.Direction
				fragment.DistanceMoved = fragment.DistanceToMove
			end
		end

		if not allFragmentsComputed then
			local results = _EngineFuncs[182]()

			for key, fragment in pairs(fireworkExplosion.Fragments) do
				if fragment.Query then
					if results[fragment.Query] then
						local motionId = results[fragment.Query][1].MediaIndex
						local normal = results[fragment.Query][1].Normal
						local hitpoint = results[fragment.Query][1].HitPoint:Clone()
						local distance = (hitpoint - fragment.Position):Norm()
						local lua = _CScript.S053800167471736753394882023498570(motionId)
						local isPlayer = lua and LUA_IsFlagPresent(lua, 4)
						fragment.Path[step] = {
							From = fragment.Position,
							To = hitpoint,
							Length = distance
						}
						fragment.FinalPos = fragment.Path[step].To
						fragment.DistanceMoved = math.min(fragment.DistanceMoved + distance, fragment.DistanceToMove)
						fragment.Position = hitpoint
						local reboundCompound = -2 * fragment.Direction * normal * normal
						fragment.Direction = fragment.Direction + reboundCompound
						fragment.DistanceToMove = fragment.DistanceMoved
					else
						local dist = fragment.DistanceToMove - fragment.DistanceMoved
						fragment.Path[step] = {
							From = fragment.Position,
							To = fragment.Position + fragment.Direction * dist,
							Length = dist
						}
						fragment.FinalPos = fragment.Path[step].To
						fragment.Position = fragment.Position + dist * fragment.Direction
						fragment.DistanceMoved = fragment.DistanceToMove
					end

					fragment.Query = nil
				end
			end
		end
	until allFragmentsComputed
end

function CreateNewFragment(fireworkExplosionsId, position, direction)
	local fireworkExplosion = FireworkExplosions[fireworkExplosionsId]
	local newExplosion = {
		DistanceMoved = 0,
		StartPosition = position:Clone(),
		StartDirection = direction:Clone(),
		Lifetime = GetRandomTime(fireworkExplosionsId),
		Path = {},
		DistanceToMove = fireworkExplosion.CentralExplosionRadius + (fireworkExplosion.TotalExplosionRadius - fireworkExplosion.CentralExplosionRadius - fireworkExplosion.SubExplosionRadius * 1) * 1
	}
	newExplosion.Position = newExplosion.StartPosition
	newExplosion.Direction = newExplosion.StartDirection
	fireworkExplosion.ExplosionLeft = fireworkExplosion.ExplosionLeft + 1

	table.insert(fireworkExplosion.Fragments, newExplosion)
end

function DestroyFragment(fireworkExplosionsId, fragmentId)
	local fireworkExplosion = FireworkExplosions[fireworkExplosionsId]
	local fragment = fireworkExplosion.Fragments[fragmentId]

	if fragment.FBX then
		_EngineFuncs[296](fragment.FBX)
	end

	fireworkExplosion.Fragments[fragmentId] = nil
	fireworkExplosion.ExplosionLeft = fireworkExplosion.ExplosionLeft - 1
end
