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

dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_DECAL.LUA")

MAN_RAY = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_RAY.LUA")
MAN_IMPACT = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_IMPACT.LUA")
MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
local RAY_LIGHT_BAG = _CScript.S04260337395015127791801002349857("[V,V,V,F] RAY_LIGHT.BAG")
local WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")

function AddRayLightFX(Ray)
	if not Ray.nolight then
		local cam = _EngineFuncs[352](WORLDIA, 10)
		local dist = (cam.T - Ray.pos):Norm()
		local attenuation = math.min(math.pow(dist / 175, 1), 1)
		local color = RayColor
		color = color * RayLightFactor * attenuation
		color.w = 1
		local pos = Ray.pos:Clone()
		pos.w = RayLightRadius

		_EngineFuncs[391](RAY_LIGHT_BAG, pos, Ray.dir * RayLength, color, 100)
	end
end

function GetOwner()
	return nil
end

function initRayLib(type)
	local raytype = _EngineFuncs[357](MAN_RAY, "getRayType", type)
	RayScale = raytype.radius
	RayLength = raytype.length
	RayBag = raytype.bag
	RayColor = raytype.color
	RayLightRadius = raytype.lightRadius
	RayLightFactor = raytype.lightFactor
	ImpactBag = _EngineFuncs[357](MAN_IMPACT, "GetImpactBag")
	IsLobby = _EngineFuncs[357](MENUWORLD, "IsCurrentWorldLobby")
	MalusDist = IsLobby and 0.5 or 0

	OnLuaEnd(function ()
		deleteAllRays()
	end)
end

SHOT_Sound = "Play_Laser_Shot"
REBOUND_Sound = "Play_Laser_Rebound"
HIT_Sound = {
	Plastic = "Play_Sfx_Hit_Laser_MetalWall",
	Metal = "Play_Sfx_Hit_Laser_MetalWall",
	Ice = "Play_Sfx_Hit_Laser_IceWall"
}
HIT_Sound_Default = "Play_Laser_Hit"
HIT_Sound_MC = "Play_Laser_Hit_Mc"
Rays = {}
ToBeCreatedRays = {}
ToBeDeletedRayKeys = {}
UIDCounter = 0

function IsInWall(pos, dir)
	dir = dir:Normalize(true)
	local query = _EngineFuncs[191](pos - dir * 30, dir, 31, {
		this.MotionID
	}, 5, 131136)
	results = _EngineFuncs[182]()

	if results[query] then
		return true
	end

	return false
end

function NeedToCreateRay(mObject, pos, dir, dorebound, damage, hitrange, raySpeed, initSpeed, team, nolight)
	initSpeed = nil
	local newRay = {
		type = type,
		mObject = mObject,
		pos = pos,
		dir = dir,
		dorebound = dorebound,
		damage = damage,
		hitrange = hitrange or 10000,
		raySpeed = raySpeed,
		initSpeed = initSpeed,
		team = team,
		nolight = nolight
	}

	table.insert(ToBeCreatedRays, newRay)
end

function createRay(owner, lpos, pos, dir, dorebound, damage, hitrange, raySpeed, time, key, team, nolight)
	if _CScript.S06701413753424859944311602349857039() then
		local mat = _FFILocalFuncs[78](this.MotionID)
		pos = mat * lpos
	end

	SHOT_Sound = this.SHOT_Sound or SHOT_Sound

	if SHOT_Sound and not this.MuteRayShot then
		_CScript.S089911207579056319704596023498570(this.SndID, SHOT_Sound)
	end

	dir = dir:Normalize()
	local speed = dir * raySpeed
	speed.w = 0
	local snd = _CScript.S089407029592557573503077023498570398("Laser Ray Event" .. key .. _CScript.S04490185084381500306389702349857039())
	local needToProbe = not _CScript.S06640856874094908125333102349857039842(this.NetID)
	Rays[key] = {
		nbrebound = 0,
		travelled = 0,
		dt = 0,
		type = type,
		dorebound = dorebound,
		damage = damage,
		pos = pos,
		speed = speed,
		dir = dir,
		lastEndpos = pos:Clone(),
		initPos = pos,
		impactOrigin = pos:Clone(),
		snd = snd,
		hitrange = hitrange,
		team = team,
		nolight = nolight,
		needToProbe = needToProbe,
		owner = owner,
		FX = {}
	}

	RequestFX(Rays[key], pos, nil)
	AddRayLightFX(Rays[key])
end

function deleteRay(key, frameDelay)
	local ray = Rays[key]

	if ray then
		ToBeDeletedRayKeys[key] = frameDelay or 0
	end
end

function deleteAllRays()
	for key, ray in pairs(Rays) do
		deleteRay(key)
	end

	for key in pairs(ToBeDeletedRayKeys) do
		local ray = Rays[key]

		_CScript.S0912000056649646670339030234985703984251(ray.snd)
		_CScript.S089514360032763546075073023498570398(ray.snd)

		if ray.sndNear then
			_CScript.S089514360032763546075073023498570398(ray.sndNear)
		end

		Rays[key] = nil

		_EngineFuncs[349]("delete", key)
	end
end

function rayMove(ray, dt)
	dt = ray.dt or dt
	ray.dt = nil
	local dpos = ray.speed * dt / 1000
	ray.pos = ray.pos + dpos
	ray.pos.w = 1
	ray.travelled = ray.travelled + dpos:Norm()
end

function showimpact(hitpoint, hitnormal, incidence)
	local pmat = Matrix()
	pmat.T = hitpoint
	local smat = Matrix() * 0.75 * incidence * hitnormal
	smat.T = incidence

	AddSpark(pmat, smat * 0.25)
end

function rayRebound(key, hitpoint, hitnormal, hideRing, time, hitPeer)
	local ray = Rays[key]

	if ray then
		if not _CScript.S06640856874094908125333102349857039842(this.NetID) then
			ray.needToProbe = true
		end

		ray.hide = false
		ray.dt = 0
		ray.nbrebound = ray.nbrebound + 1
		ray.pos = hitpoint
		ray.lastEndpos = hitpoint
		ray.impactOrigin = hitpoint
		ray.speed = ray.speed + hitnormal * ray.speed * hitnormal * -2
		ray.speed = ray.speed * 0.5
		ray.speed.w = 0
		ray.dir = ray.speed:Normalize(true)

		_CScript.S09070326096332005113306202349857039842514(ray.snd, hitpoint, hitnormal)
		_CScript.S089911207579056319704596023498570(ray.snd, REBOUND_Sound)
		_EngineFuncs[384](MANOCCLUSOUND, "OcclusionOneShot", ray.snd, hitpoint)

		local hideImpact = hitPeer ~= nil

		if not hideImpact then
			showimpact(hitpoint, hitnormal, ray.dir)

			if not NoRing then
				_EngineFuncs[391](ImpactBag, hitpoint, hitnormal, hideRing, RayColor)
			end
		end

		AddDecal(1, true, hitpoint, hitnormal)
		AddRayLightFX(ray)
		RequestFX(Rays[key], ray.pos, nil)
	end
end

function rayHit(key, hitpoint, hitnormal, hideRing, material, hitPeer)
	local ray = Rays[key]

	if ray then
		local isPlayer = hitPeer ~= nil
		local isLocalPlayer = hitPeer == _CScript.S06470345929670131697729902349857039842()

		_CScript.S09070326096332005113306202349857039842514(ray.snd, hitpoint, hitnormal)

		local snd = nil

		if isPlayer then
			if isLocalPlayer then
				snd = HIT_Sound_MC
			end
		else
			snd = HIT_Sound[material] or HIT_Sound_Default
		end

		if snd then
			_CScript.S089911207579056319704596023498570(ray.snd, snd)
			_EngineFuncs[384](MANOCCLUSOUND, "OcclusionOneShot", ray.snd, hitpoint)
		end

		deleteRay(key, isLocalPlayer and 1)

		if not isPlayer then
			local incidence = (ray.speed + hitnormal * ray.speed * hitnormal * -2):Normalize()

			showimpact(hitpoint, hitnormal, incidence)

			if not NoRing then
				_EngineFuncs[391](ImpactBag, hitpoint, hitnormal, hideRing, RayColor)
			end
		end

		AddDecal(1, true, hitpoint, hitnormal)
		AddRayLightFX(ray, true)
	end
end

function callAllReplicates(funcname, ...)
	_G[funcname](...)
	_EngineFuncs[156](-1, this.NetID, funcname, ...)
end

function RayLibSetNoRing()
	NoRing = true
end

function SetRayLightRadius(r)
	return
end

function SetRayNbRebound(nb)
	RayNbRebound = nb
end

local J = Vector4(0, 1, 0, 1)

function updateRays()
	_CScript.S07370095462542705278295602349857("UpdateRays")

	for key, frameDelay in pairs(ToBeDeletedRayKeys) do
		if frameDelay == 0 then
			local ray = Rays[key]

			_CScript.S089514360032763546075073023498570398(ray.snd)

			if ray.sndNear then
				_CScript.S089514360032763546075073023498570398(ray.sndNear)
			end

			Rays[key] = nil
			ToBeDeletedRayKeys[key] = nil
		else
			ToBeDeletedRayKeys[key] = frameDelay - 1
		end
	end

	local isMaster = _CScript.S06640856874094908125333102349857039842(this.NetID)
	RayKeyToQuery = {}
	RayQueryList = {}
	local dt = _CScript.S0920048163272665575829650234985703984()

	for key, ray in pairs(Rays) do
		rayMove(ray, dt)

		local dir = ray.dir
		local endpos = ray.pos + dir * RayLength

		if ray.hitrange < ray.travelled then
			deleteRay(key)
		else
			if isMaster or ray.needToProbe then
				local radius = math.min(1, math.max(0.001, ray.travelled / 200)) * RayScale * 0.5
				local flagTeam = ray.team == 0 and 8 or ray.team == 1 and 16 or 0
				local lastEndpos = ray.lastEndpos - dir * radius
				local q = nil

				if ray.needToProbe then
					q = _FFILocalFuncs[55](lastEndpos, dir, 20000, radius, 2, 268435522)
				else
					local length = (endpos - lastEndpos):Norm()
					q = _FFILocalFuncs[55](lastEndpos, dir, length, radius, 2, bit.bnot(bit.bor(1048576, 1073741824, 268435456, 8192)) - flagTeam + 268435456)
				end

				table.insert(RayQueryList, q)

				RayKeyToQuery[key] = q
				ray.needToProbe = false
			end

			ray.lastEndpos = endpos:Clone()
		end
	end

	_CScript.S0739085425373811416208320234985()
end

function DisplayFX(Ray)
	local c = #Ray.FX

	for i = c, 1, -1 do
		local fx = Ray.FX[i]

		if fx.s and fx.e then
			if not Ray.hide then
				_EngineFuncs[391](RayBag, fx.s)
				_EngineFuncs[391](RayBag, fx.e)
			end

			table.remove(Ray.FX, i)
		end
	end
end

function ResetRequestFX(Ray)
	Ray.doneRequestFX = false
end

function RequestFX(Ray, Start, End)
	if Ray.doneRequestFX then
		return
	end

	local c = #Ray.FX

	if c > 0 and Ray.FX[c].e == nil then
		Ray.FX[c].e = End:Clone()
	else
		table.insert(Ray.FX, {
			s = Start:Clone(),
			e = End and End:Clone() or nil
		})
	end

	Ray.doneRequestFX = true
end

function updatePostMotionRays()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		local owner = GetOwner()

		for _, newRay in ipairs(ToBeCreatedRays) do
			newRay.lpos = newRay.pos:Clone()
			local objSpeed = Vector4()
			local mObject = newRay.mObject

			if mObject then
				local mat = _FFILocalFuncs[78](mObject)
				newRay.pos = mat * newRay.pos
				newRay.dir = mat * newRay.dir
				local speed = _FFILocalFuncs[65](mObject)
				newRay.pos = newRay.pos + speed * _CScript.S0920048163272665575829650234985703984() * 0.001
			end

			if not IsInWall(newRay.pos, newRay.dir) then
				UIDCounter = UIDCounter + 1
				local uid = UIDCounter

				callAllReplicates("createRay", owner, newRay.lpos, newRay.pos, newRay.dir, newRay.dorebound, newRay.damage, newRay.hitrange, newRay.raySpeed, _CScript.S06610442268839753174928102349857039842(), uid, newRay.team, newRay.nolight)
			end
		end

		ToBeCreatedRays = {}
	end

	if RayQueryList then
		_CScript.S07370095462542705278295602349857("UpdatePostMotionRays")

		local isMaster = _CScript.S06640856874094908125333102349857039842(this.NetID)
		local resultsQueries = _EngineFuncs[181](RayQueryList)

		for key, ray in pairs(Rays) do
			local rayStart = ray.pos
			local rayEnd = ray.lastEndpos

			ResetRequestFX(ray)

			local query = RayKeyToQuery[key]
			local results = resultsQueries[query]

			if results then
				for i, result in ipairs(results) do
					local lua = _CScript.S053800167471736753394882023498570(result.MediaIndex)

					if not lua or not LUA_IsFlagPresent(lua, 2048) or not LBW_PlayerLUA or LBW_PlayerLUA ~= _EngineFuncs[357](lua, "LBW_PlayerLUA") or ray.nbrebound ~= 0 then
						if not isMaster then
							if bit.band(_EngineFuncs[226](result.ShapeId), 268435456) ~= 0 then
								ComputeNearShot(result, ray)
							else
								ray.maxpos = result.HitPoint:Clone()

								break
							end
						elseif bit.band(_EngineFuncs[226](result.ShapeId), 268435456) ~= 0 then
							ComputeNearShot(result, ray)
						else
							RequestFX(ray, ray.pos, result.HitPoint)

							local body = result.MediaIndex
							local shape = result.ShapeIndex
							local hitpoint = result.HitPoint
							local hitnormal = result.Normal
							local dir = ray.speed:Normalize(true)
							local impulse = dir * -hitnormal * dir * 2000
							impulse.w = 1

							if lua and not _CScript.S05690214918219963317751702349857039(body) then
								_EngineFuncs[356](lua, "AddImpulse", impulse, hitpoint, body)
							end

							local hideRing = not _CScript.S05690214918219963317751702349857039(body)

							if lua then
								local incidence = dir
								local dist = ray.travelled
								local damageValue = getDamageValue(ray.damage, dist)
								local DamageInfos = {
									Strength = 2000,
									Type = 0,
									CurrentMotionID = body,
									CurrentMotionShape = shape,
									Position = hitpoint,
									Normal = hitnormal,
									SourceNetID = this.NetID,
									Owner = ray.owner,
									WeaponID = this.WeaponID,
									Damages = damageValue,
									HeadShotFactor = getHeadShotFactor(dist),
									Incidence = incidence,
									BodyMultiplicators = this.BodyMultiplicators,
									ImpactOrigin = ray.impactOrigin,
									Impulse = impulse,
									NbRebound = ray.nbrebound
								}

								LBW_SendDamage(lua, DamageInfos)
							end

							local dorebound = ray.dorebound
							dorebound = dorebound and (not lua or not _EngineFuncs[357](lua, "DoAbsrobRebound", body, hitnormal, GetOwner()) or false) and ray.nbrebound < (RayNbRebound or 1)
							local hitPeer = nil
							local isPlayer = LUA_IsFlagPresent(lua, 4)

							if isPlayer then
								local playerNetId = LUA_GetNetID(lua)
								hitPeer = _CScript.S064917547925152843603234023498570398425(playerNetId)
							else
								local attachedPlayer = _EngineFuncs[357](lua, "GetAttachedPlayer")

								if attachedPlayer then
									local playerNetId = LUA_GetNetID(attachedPlayer)
									hitPeer = _CScript.S064917547925152843603234023498570398425(playerNetId)
								end
							end

							if dorebound then
								callAllReplicates("rayRebound", key, hitpoint, hitnormal, hideRing, _CScript.S06610442268839753174928102349857039842(), hitPeer)

								break
							end

							local material = _EngineFuncs[357](lua, "this", "Material")

							callAllReplicates("rayHit", key, hitpoint, hitnormal, hideRing, material, hitPeer)

							break
						end
					end
				end
			end

			local rayEnd = ray.lastEndpos

			if not isMaster and ray.maxpos then
				if (ray.maxpos - ray.pos) * ray.dir > 0 then
					if (ray.maxpos - rayStart):Norm() < RayLength then
						rayEnd = ray.maxpos
					end
				else
					ray.hide = true
				end
			end

			RequestFX(ray, ray.pos, rayEnd)
			DisplayFX(ray)
		end

		_CScript.S0739085425373811416208320234985()
	end
end

function getHeadShotFactor(dist)
	return 1
end

function getDamageValue(damages, dist)
	local factor = math.min(1, (this.ShootRangeFar - dist) / (this.ShootRangeFar - this.ShootRangeNear))

	return math.max(this.MinDmg, math.floor(damages * factor + 0.5))
end

function ComputeNearShot(result, ray)
	local enteringPos = result.HitPoint
	local dir = ray.speed:Normalize(true)
	local headPos = _FFILocalFuncs[79](result.MediaIndex)
	local dirHead = headPos - enteringPos
	local move = dirHead * dir * dir
	local soundPos = enteringPos + move

	if not ray.sndNear then
		ray.sndNear = _CScript.S089407029592557573503077023498570398("NearShot")
	end

	_CScript.S09070326096332005113306202349857039842514(ray.sndNear, soundPos, dir)
	_CScript.S089911207579056319704596023498570(ray.sndNear, "Play_Sfx_Laser_PassBy")

	local dist = (soundPos - headPos):Norm()

	_CScript.S090802837791674067141196023498570398(ray.sndNear, "RTPC_LaserPassByDistance", dist / 300 + MalusDist)
end

LIB_AddToUpdate(updateRays)
LIB_AddToUpdatePostMotion(updatePostMotionRays)
