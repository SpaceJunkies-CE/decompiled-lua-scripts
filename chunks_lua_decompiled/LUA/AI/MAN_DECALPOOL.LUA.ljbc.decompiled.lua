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

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\TOOLS.LUA")

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
local DecalBag = nil
local Decals = {}
local DecalsToUpdates = {}
local AskedBridgeAutoDetection = {}
local Queries = {}

math.randomseed(_CScript.S09231836102136961342571202349857039())

local FunctionReferences = nil

local function DecalFunctionBySpool(functionID, spool)
	for _, args in ipairs(spool) do
		FunctionReferences[functionID](UnpackWithNill(args))
	end
end

local function AddSingleDecal(type, scene, object, position, normal, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
	local decal = Decals[type]

	if decal.SpecialDecalBySources and decal.SpecialDecalBySources[source] then
		decal = decal.SpecialDecalBySources[source]
	end

	if decal then
		local mat = _FFILocalFuncs[145](normal, GetRandomOrthogonalVector(normal), position)

		_CScript.S04120815170287079325687302349857039842514632527848199(mat, Vector4(-math.pi * 0.5, 0, 0))
		_CScript.S04120815170287079325687302349857039842514632527848199(mat, Vector4(math.random() * decal.MaxRotations.x, math.random() * decal.MaxRotations.y, math.random() * decal.MaxRotations.z))

		mat = ApplyScales(decal, mat, optionalScaleFactor)
		local decalIDs = {}
		local hitFlags = _FFILocalFuncs[83](scene)
		local containtIncludeFlags = not optionalIncludeFlags or bit.band(hitFlags, optionalIncludeFlags) ~= 0
		local hasNoExcludeFlags = not optionalExcludeFlags or bit.band(hitFlags, optionalExcludeFlags) == 0

		if containtIncludeFlags and hasNoExcludeFlags then
			local containtStaticFlag = bit.band(hitFlags, 8) ~= 0
			local containtCharacterFlag = bit.band(hitFlags, 4) ~= 0

			if containtStaticFlag then
				local decalID = DisplayDecalAtMatrix(decal, mat, 8)

				table.insert(decalIDs, decalID)
			elseif not containtCharacterFlag then
				local decalID = DisplayDecalAtMatrix(decal, mat, hitFlags)

				_CScript.S0778043732224618678276610234985703984251463252(scene, object, decal.FBX, decalID, true)
				table.insert(decalIDs, decalID)
			end
		end

		AddGroupInGrouplist(decal, source, decalIDs)
	end
end

local function AddSingleDecalByMotion(type, motionID, position, normal, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
	local lua = _CScript.S053800167471736753394882023498570(motionID)
	local motionGettedScene = _CScript.S05520507619046358271944202349857039842514(motionID)
	local motionGettedObject = _CScript.S055112787257250859982578023498570398425146(motionID)
	local scene = motionGettedScene ~= -1 and motionGettedScene or LUA_GetSceneMediaIndex(lua)
	local object = motionGettedObject ~= -1 and motionGettedObject or _EngineFuncs[357](lua, "this", "Object")

	if not scene then
		_EngineFuncs[351]("[GPP]Error retrieving scene for decals: ", motionID and _FFILocalFuncs[80](motionID), " > ", lua and _EngineFuncs[295](lua), " > ", scene)
	end

	if not object then
		_EngineFuncs[351]("[GPP]Error retrieving object for decals: ", motionID and _FFILocalFuncs[80](motionID), " > ", lua and _EngineFuncs[295](lua), " > ", object)
	end

	AddSingleDecal(type, scene, object, position, normal, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
end

local function AddDecal(type, doesSnapOnObject, position, normal, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
	local decal = Decals[type]

	if decal.SpecialDecalBySources and decal.SpecialDecalBySources[source] then
		decal = decal.SpecialDecalBySources[source]
	end

	if decal then
		local mat = _FFILocalFuncs[145](normal, GetRandomOrthogonalVector(normal), position)

		_CScript.S04120815170287079325687302349857039842514632527848199(mat, Vector4(-math.pi * 0.5, 0, 0))
		_CScript.S04120815170287079325687302349857039842514632527848199(mat, Vector4(math.random() * decal.MaxRotations.x, math.random() * decal.MaxRotations.y, math.random() * decal.MaxRotations.z))

		mat = ApplyScales(decal, mat, optionalScaleFactor)

		ApplyDecalsInBox(decal, doesSnapOnObject, mat, optionalIncludeFlags, optionalExcludeFlags, source)
	end
end

local function TryAddSingleDecalByMotion(type, motionID, position, normal, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
	if motionID then
		AddSingleDecalByMotion(type, motionID, position, normal, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
	else
		AddDecal(type, true, position, normal, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
	end
end

local function AddDecalWithDirection(type, doesSnapOnObject, position, normal, direction, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
	local decal = Decals[type]

	if decal.SpecialDecalBySources and decal.SpecialDecalBySources[source] then
		decal = decal.SpecialDecalBySources[source]
	end

	if decal then
		normal = normal:Normalize()
		local dot = direction * normal
		local compoundOnNormal = dot * normal
		local orthogonalDirection = (direction - compoundOnNormal):Normalize()

		if dot == direction:Norm() then
			orthogonalDirection = GetRandomOrthogonalVector(normal)
		end

		local matN = _FFILocalFuncs[145](normal, orthogonalDirection, position)

		_CScript.S04120815170287079325687302349857039842514632527848199(matN, Vector4(-math.pi * 0.5, 0, 0))
		_CScript.S04120815170287079325687302349857039842514632527848199(matN, Vector4(math.random() * decal.MaxRotations.x, math.random() * decal.MaxRotations.y, math.pi * 0.5))

		local mat = ApplyScales(decal, matN:Clone(), optionalScaleFactor)

		ApplyDecalsInBox(decal, doesSnapOnObject, mat, optionalIncludeFlags, optionalExcludeFlags, source)
	end
end

local function AddSphericalDecal(type, doesSnapOnObject, position, optionalScaleFactor, optionalIncludeFlags, optionalExcludeFlags, source)
	local decal = Decals[type]

	if decal.SpecialDecalBySources and decal.SpecialDecalBySources[source] then
		decal = decal.SpecialDecalBySources[source]
	end

	if decal then
		local mat = Matrix()
		mat.T = position

		_CScript.S04120815170287079325687302349857039842514632527848199(mat, Vector4(-math.pi * 0.5, 0, 0))
		_CScript.S04120815170287079325687302349857039842514632527848199(mat, Vector4(math.random() * decal.MaxRotations.x, math.random() * decal.MaxRotations.y, math.random() * decal.MaxRotations.z))

		mat = ApplyScales(decal, mat, optionalScaleFactor)

		ApplyDecalsInSphere(decal, doesSnapOnObject, mat, optionalIncludeFlags, optionalExcludeFlags, source)
	end
end

local function RemoveDecalsFromSource(type, source)
	local decal = Decals[type]

	if decal.SpecialDecalBySources and decal.SpecialDecalBySources[source] then
		decal = decal.SpecialDecalBySources[source]
	end

	if decal and decal.Groups[source] then
		for groupID, _ in pairs(decal.Groups[source].List) do
			FreeGroup(decal, source, groupID)
		end

		decal.Groups[source] = nil
	end
end

local function RegisterSpecialDecalForSource(type, source, textureOverride)
	local decal = Decals[type]

	if not decal.SpecialDecalBySources then
		decal.SpecialDecalBySources = {}
	end

	if not decal.SpecialDecalBySources[source] then
		decal.SpecialDecalBySources[source] = {
			Type = type,
			Params = decal.Params
		}

		InitDecal(decal.SpecialDecalBySources[source], source)
	end

	if textureOverride then
		_CScript.S09141530780898188106153502349857039842514632(decal.SpecialDecalBySources[source].FBX, 0, 0, 0, textureOverride)
	end
end

local function UnregisterSpecialDecalForSource(type, source)
	local decal = Decals[type]

	if decal.SpecialDecalBySources then
		if decal.SpecialDecalBySources[source] then
			UninitDecal(decal.SpecialDecalBySources[source])

			decal.SpecialDecalBySources[source] = nil
		end

		if GetNumberOfElements(decal.SpecialDecalBySources) == 0 then
			decal.SpecialDecalBySources = nil
		end
	end
end

FunctionReferences = {
	[0] = DecalFunctionBySpool,
	TryAddSingleDecalByMotion,
	AddSingleDecalByMotion,
	AddSingleDecal,
	AddDecal,
	AddDecalWithDirection,
	AddSphericalDecal,
	RemoveDecalsFromSource,
	RegisterSpecialDecalForSource,
	UnregisterSpecialDecalForSource
}

function PreloadAI()
	DecalBag = MEDIA_Preload("DECALPOOL.BAG")
	local laserDecalsParam = {
		MaxNumber = 50,
		AverageScale = 0.2,
		FBXname = "./DATA/Assets/Decal/Bullet impact/bullet_impact_low.CFBX",
		SelfIllumDecrease = {
			StartValue = 50,
			FinalValue = 2,
			TimeToDecrease = 1000
		}
	}

	RegisterDecalType(1, laserDecalsParam)

	local splashDecalsParam = {
		MaxScaleDelta = 0.1,
		Opacity = 0.8,
		FBXname = "./DATA/Assets/Weapons/ShotGun/splash.CFBX",
		MaxNumber = 200,
		AverageScale = 0.3,
		SelfIllumMax = 0.04,
		SelfIllumMin = 0.035,
		SelfIllumCoef = 30,
		MaxRotations = Vector4(0, 0, math.pi * 2),
		PMapMultiply = Vector4(1, 0.5, 0, 1),
		PMapPlus = Vector4(0, 0, 1, 0)
	}

	RegisterDecalType(2, splashDecalsParam)

	local bloodDecalsParam = {
		MaxScaleDelta = 0.6,
		FBXname = "./DATA/Assets/Decal/Blood/BLOOD.CFBX",
		MaxNumber = 50,
		AverageScale = 1.2,
		MaxRotations = Vector4(0, 0, math.pi * 2),
		ScaleOnAppear = {
			FinalScale = 1,
			StartScale = 0.1,
			TimeToAppear = 100
		}
	}

	RegisterDecalType(3, bloodDecalsParam)

	local railgunImpactDecalsParam = {
		AverageScale = 0.9,
		MaxNumber = 25,
		MaxScaleDelta = 0.08,
		FBXname = "./DATA/Assets/Decal/Bullet impact/bullet_impact_low.CFBX"
	}

	RegisterDecalType(4, railgunImpactDecalsParam)

	local explosionDecalsParam = {
		AverageScale = 2.5,
		MaxNumber = 10,
		MaxScaleDelta = 0.8,
		FBXname = "./DATA/Assets/Weapons/SUNblaster/LaserHit.CFBX"
	}

	RegisterDecalType(5, explosionDecalsParam)

	local KesslerDecalsParam = {
		MaxGroupPerSource = 1,
		MaxScaleDelta = 0,
		FBXname = "./DATA/Assets/TextureBank/Projection_Decals/Grafittis/PlayerTag.CFBX",
		MaxNumber = 50,
		AverageScale = 1
	}

	RegisterDecalType(6, KesslerDecalsParam)

	local JuggernautsDecalsParam = {
		MaxGroupPerSource = 1,
		MaxScaleDelta = 0,
		FBXname = "./DATA/Assets/TextureBank/Projection_Decals/Grafittis/PlayerTag.CFBX",
		MaxNumber = 50,
		AverageScale = 1
	}

	RegisterDecalType(7, JuggernautsDecalsParam)

	local PlayerTagDecalsParam = {
		MaxGroupPerSource = 1,
		MaxScaleDelta = 0,
		FBXname = "./DATA/Assets/TextureBank/Projection_Decals/Grafittis/PlayerTag.CFBX",
		MaxNumber = 50,
		AverageScale = 1,
		SelfIllumTag = {
			StartValue = 0.08,
			FinalValue = 0.03,
			TimeToDecrease = 200
		},
		ScaleOnAppear = {
			UseEaseOutBack = true,
			FinalScale = 1,
			StartScale = 0.1,
			TimeToAppear = 200
		}
	}

	RegisterDecalType(8, PlayerTagDecalsParam)

	local PlayerTagGhostDecalsParam = {
		MaxGroupPerSource = 1,
		MaxScaleDelta = 0,
		FBXname = "./DATA/Assets/TextureBank/Projection_Decals/Grafittis/PlayerTag.CFBX",
		MaxNumber = 50,
		FramesToRemove = 1,
		AverageScale = 1,
		SelfIllumTag = {
			StartValue = 0.03,
			FinalValue = 0.03,
			TimeToDecrease = 1
		}
	}

	RegisterDecalType(9, PlayerTagGhostDecalsParam)

	return MediasToPreload
end

function InitAI()
	_CScript.S00351648439434560188607502349857039(DecalBag, true)
	CreateDecalTypes()
	_EngineFuncs[377](100, "UpdateMAN", 2147483648.0)
	_EngineFuncs[377](175, "UpdatePostMotion", 2147483648.0)
end

function OnDeleteWorld()
	for _, decal in pairs(Decals) do
		_CScript.S081711314575663194671414023498570(decal.FBX)

		if decal.SpecialDecalBySources then
			for _, v in pairs(decal.SpecialDecalBySources) do
				_CScript.S081711314575663194671414023498570(v.FBX)
			end
		end
	end

	DecalsToUpdates = {}
end

function EaseOutBack(t, b, c, d, s)
	s = s or 1.70158
	t = t / d - 1

	return c * (t * t * ((s + 1) * t + s) + 1) + b
end

function UpdateMAN()
	local bagLength = _CScript.S002917129185647812613225023498570(DecalBag)

	for index = 0, bagLength - 1 do
		local functionID, args = _EngineFuncs[389](DecalBag, index)

		if FunctionReferences[functionID] then
			FunctionReferences[functionID](UnpackWithNill(args))
		else
			_EngineFuncs[351]("[DECALPOOL]Unknow function ID(" .. tostring(functionID) .. ") pushed in bag")
		end
	end

	local time = _CScript.S09231836102136961342571202349857039()
	local i = 1

	while i <= #DecalsToUpdates do
		local decalToUpdate = DecalsToUpdates[i]
		local decal = decalToUpdate.Decal
		local decalId = decalToUpdate.DecalId
		local decalFBX = decal.FBX
		local isDecalToUpdateRemoved = false

		if decalToUpdate.ScaleOnAppear then
			local timeToAppear = decal.ScaleOnAppear.TimeToAppear
			local timeElapsed = time - decalToUpdate.ScaleOnAppear.AppearTime
			local cursor = math.min(1, timeElapsed / timeToAppear)

			if decal.ScaleOnAppear.UseEaseOutBack then
				cursor = EaseOutBack(cursor, 0, 1, 1, 4)
			end

			local scale = _CScript.S026414473385570074520150023498(decal.ScaleOnAppear.StartScale, decalToUpdate.ScaleOnAppear.FinalScale * decal.ScaleOnAppear.FinalScale, cursor)
			local baseMat = _FFILocalFuncs[150](_EngineFuncs[285](decalFBX, decalId))
			local newMat = baseMat * scale

			_CScript.S08550122798525662615856702349857039842514(decalFBX, decalId, newMat)

			if timeToAppear <= timeElapsed then
				table.remove(DecalsToUpdates, i)

				isDecalToUpdateRemoved = true
			end
		elseif decalToUpdate.SelfIllumDecrease then
			local timeToDecrease = decal.SelfIllumDecrease.TimeToDecrease
			local startValue = decal.SelfIllumDecrease.StartValue
			local finalValue = decal.SelfIllumDecrease.FinalValue
			local timeElapsed = time - decalToUpdate.SelfIllumDecrease.AppearTime
			local currentFactor = math.min(1, timeElapsed / timeToDecrease)^0.3333333333333333
			local currentSelfIllum = _CScript.S026414473385570074520150023498(startValue, finalValue, currentFactor)

			_FFILocalFuncs[213](decalFBX, decalId, 2, Vector4(0, 0, 0, 1 - currentSelfIllum))

			if timeToDecrease <= timeElapsed then
				table.remove(DecalsToUpdates, i)

				isDecalToUpdateRemoved = true
			end
		elseif decalToUpdate.SelfIllumTag then
			local timeToDecrease = decal.SelfIllumTag.TimeToDecrease
			local startValue = decal.SelfIllumTag.StartValue
			local finalValue = decal.SelfIllumTag.FinalValue
			local timeElapsed = time - decalToUpdate.SelfIllumTag.AppearTime
			local currentFactor = math.min(1, timeElapsed / timeToDecrease)^0.3333333333333333
			local currentSelfIllum = _CScript.S026414473385570074520150023498(startValue, finalValue, currentFactor)

			_FFILocalFuncs[213](decalFBX, decalId, 3, Vector4(0, 0, 0, currentSelfIllum))

			if timeToDecrease <= timeElapsed then
				table.remove(DecalsToUpdates, i)

				isDecalToUpdateRemoved = true
			end
		elseif decalToUpdate.FramesToRemove then
			if decalToUpdate.FramesToRemove.RemainingFrames == 0 then
				RemoveDecal(decal, decalId)

				isDecalToUpdateRemoved = true
			else
				decalToUpdate.FramesToRemove.RemainingFrames = decalToUpdate.FramesToRemove.RemainingFrames - 1
			end
		end

		if not isDecalToUpdateRemoved then
			i = i + 1
		end
	end

	for _, decal in pairs(Decals) do
		AddDecalFBXToScene(decal)

		if decal.SpecialDecalBySources then
			for _, v in pairs(decal.SpecialDecalBySources) do
				AddDecalFBXToScene(v)
			end
		end
	end
end

function UpdatePostMotion()
	local results = _EngineFuncs[181](Queries)

	for _, data in pairs(AskedBridgeAutoDetection) do
		if data.Type == 1 then
			local motionList = {}
			local allQueries = {}

			if results[data.Query] then
				for i, val in ipairs(results[data.Query]) do
					local motionID = val.MediaIndex

					if not motionList[motionID] then
						local lua = _CScript.S053800167471736753394882023498570(motionID)
						local scene = _CScript.S05520507619046358271944202349857039842514(motionID)

						if scene == -1 then
							scene = LUA_GetSceneMediaIndex(lua)
						end

						local object = _EngineFuncs[357](lua, "GetObjectIdLikedTo", motionID) or _EngineFuncs[357](lua, "this", "Object")

						if scene and scene ~= -1 then
							motionList[motionID] = {
								Scene = scene,
								Object = object
							}
						else
							_EngineFuncs[346]("[DECALS] " .. _FFILocalFuncs[80](motionID) .. " has no visual")
						end
					end
				end
			end

			local hasAlreadyADecalForStatics = false
			local decalIDs = {}

			if data.DoesSnapOnObject then
				for motionID, infos in pairs(motionList) do
					local hitFlags = _FFILocalFuncs[83](infos.Scene)
					local containtIncludeFlags = not data.IncludeFlags or bit.band(hitFlags, data.IncludeFlags) ~= 0
					local hasNoExcludeFlags = not data.ExcludeFlags or bit.band(hitFlags, data.ExcludeFlags) == 0

					if containtIncludeFlags and hasNoExcludeFlags then
						local containtStaticFlag = bit.band(hitFlags, 8) ~= 0
						local containtCharacterFlag = bit.band(hitFlags, 4) ~= 0

						if containtStaticFlag then
							if not hasAlreadyADecalForStatics then
								hasAlreadyADecalForStatics = true
								local decalID = DisplayDecalAtMatrix(data.Decal, data.BoxMat, 8)

								table.insert(decalIDs, decalID)
							end
						elseif not containtCharacterFlag then
							local decalID = DisplayDecalAtMatrix(data.Decal, data.BoxMat, hitFlags)

							_CScript.S0778043732224618678276610234985703984251463252(infos.Scene, infos.Object, data.Decal.FBX, decalID, true)
							table.insert(decalIDs, decalID)
						end
					end
				end
			else
				local flags = 0

				for motionID, infos in pairs(motionList) do
					local hitFlags = _FFILocalFuncs[83](infos.Scene)
					flags = bit.bor(flags, hitFlags)
				end

				local decalID = DisplayDecalAtMatrix(data.Decal, data.BoxMat, flags)

				table.insert(decalIDs, decalID)
			end

			AddGroupInGrouplist(data.Decal, data.Source, decalIDs)
		elseif data.Type == 2 then
			local motionToRegister = {}

			for queryid, query in pairs(data.Queries) do
				if results[query] then
					for i, val in ipairs(results[query]) do
						local motionID = val.MediaIndex

						if not motionToRegister[motionID] then
							motionToRegister[motionID] = {}
						end

						local dir = (val.HitPoint - data.Position):Normalize()

						table.insert(motionToRegister[motionID], {
							HitPoint = val.HitPoint:Clone(),
							Normal = val.Normal:Clone(),
							Score = dir * val.Normal
						})
					end
				end
			end

			local positionList = {}

			for motionID, points in pairs(motionToRegister) do
				table.sort(points, function (a, b)
					return a.Score < b.Score
				end)

				if points[1] then
					local lua = _CScript.S053800167471736753394882023498570(motionID)
					local scene = _CScript.S05520507619046358271944202349857039842514(motionID)
					local object = _CScript.S055112787257250859982578023498570398425146(motionID)

					if scene ~= -1 then
						table.insert(positionList, {
							Scene = scene,
							Object = object,
							Position = points[1].HitPoint:Clone(),
							Direction = points[1].Normal:Clone()
						})

						if points[2] and points[2].Score < -0.6 and (points[2].HitPoint - points[1].HitPoint):Norm() > 20 then
							table.insert(positionList, {
								Scene = scene,
								Object = object,
								Position = points[2].HitPoint:Clone(),
								Direction = points[2].Normal:Clone()
							})
						end
					end
				end
			end

			local decalIDs = {}

			if data.DoesSnapOnObject then
				for _, infos in pairs(positionList) do
					local hitFlags = _FFILocalFuncs[83](infos.Scene)
					local containtIncludeFlags = not data.IncludeFlags or bit.band(hitFlags, data.IncludeFlags) ~= 0
					local hasNoExcludeFlags = not data.ExcludeFlags or bit.band(hitFlags, data.ExcludeFlags) == 0

					if containtIncludeFlags and hasNoExcludeFlags then
						local containtStaticFlag = bit.band(hitFlags, 8) ~= 0
						local containtCharacterFlag = bit.band(hitFlags, 4) ~= 0

						if containtStaticFlag then
							local mat = _FFILocalFuncs[145](GetRandomOrthogonalVector(infos.Direction), infos.Direction, infos.Position) * data.Radius
							local decalID = DisplayDecalAtMatrix(data.Decal, mat, 8)

							table.insert(decalIDs, decalID)
						elseif not containtCharacterFlag then
							local orthogonal1 = GetRandomOrthogonalVector(infos.Direction)
							local mat = _FFILocalFuncs[145](orthogonal1, infos.Direction, infos.Position) * data.Radius
							local decalID = DisplayDecalAtMatrix(data.Decal, mat, hitFlags)

							table.insert(decalIDs, decalID)
							_CScript.S0778043732224618678276610234985703984251463252(infos.Scene, infos.Object, data.Decal.FBX, decalID, true)
						end
					end
				end
			else
				for _, infos in pairs(positionList) do
					if not infos.flags then
						infos.flags = 0
					end

					local hitFlags = _FFILocalFuncs[83](infos.Scene)
					local containtIncludeFlags = not data.IncludeFlags or bit.band(hitFlags, data.IncludeFlags) ~= 0
					local hasNoExcludeFlags = not data.ExcludeFlags or bit.band(hitFlags, data.ExcludeFlags) == 0

					if containtIncludeFlags and hasNoExcludeFlags then
						infos.flags = bit.bor(infos.flags, hitFlags)
					end
				end

				for _, infos in pairs(positionList) do
					if infos.flags ~= 0 then
						local mat = _FFILocalFuncs[145](infos.Direction, GetRandomOrthogonalVector(infos.Direction), infos.Position)
						local decalID = DisplayDecalAtMatrix(data.Decal, mat, infos.flags)

						table.insert(decalIDs, decalID)
					end
				end
			end

			AddGroupInGrouplist(data.Decal, data.Source, decalIDs)
		else
			_EngineFuncs[351]("[DECALS] unknow type ", data.Type)
		end
	end

	AskedBridgeAutoDetection = {}
	Queries = {}
end

function AddDecalFBXToScene(decal)
	if decal.Opacity then
		local tone = math.min(math.max(decal.SelfIllumMin, TONEMAP_GetFixedStat() * 4), decal.SelfIllumMax)

		_CScript.S0863045077501208287361270234985703984251(decal.FBX, 4, Vector4(1, 1, 1, decal.Opacity))
		_CScript.S0863045077501208287361270234985703984251(decal.FBX, 5, _FFILocalFuncs[211](decal.PMapMultiply, Vector4(1, 1, 1, decal.SelfIllumCoef * tone / decal.Opacity)))
		_CScript.S0863045077501208287361270234985703984251(decal.FBX, 3, decal.PMapPlus)
	end

	AddFBXToScene_Decals(decal.FBX)
	_CScript.S08431272407465994956286902349857039842(decal.FBX)
end

function RegisterDecalType(type, params)
	Decals[type] = {
		Type = type,
		Params = params
	}

	InitDecal(Decals[type])
end

function CreateDecalTypes()
	for type, decal in pairs(Decals) do
		_EngineFuncs[393](decal.FBX, 0, decal.MaxNumber - 1)
		_CScript.S081711314575663194671414023498570(decal.FBX)
		_FFILocalFuncs[85](decal.FBX)

		if decal.DefaultFlags then
			_FFILocalFuncs[84](decal.FBX, decal.DefaultFlags)
		end
	end
end

function InitDecal(decal, source)
	local params = decal.Params

	if not source then
		decal.FBX = MEDIA_Preload(params.FBXname .. "[" .. decal.Type .. "].UNIC")
	else
		decal.FBX = _CScript.S0425050575272361228949370234985703984251463(params.FBXname .. "[" .. decal.Type .. ":" .. source .. "].UNIC")

		_CScript.S081711314575663194671414023498570(decal.FBX)
		_EngineFuncs[393](decal.FBX, 0, params.MaxNumber - 1)
		_FFILocalFuncs[85](decal.FBX)

		if params.DefaultFlags then
			_FFILocalFuncs[84](decal.FBX, params.DefaultFlags)
		end
	end

	decal.FreeIds = {}
	decal.Groups = {}
	decal.Counter = 0
	decal.MaxNumber = params.MaxNumber
	decal.MaxGroupPerSource = params.MaxGroupPerSource
	decal.MaxRotations = params.MaxRotations or Vector4(0, 0, math.pi * 2)
	decal.AverageScale = params.AverageScale or 1
	decal.MaxScaleDelta = params.MaxScaleDelta or 0.15
	decal.DefaultFlags = params.Flags
	decal.Opacity = params.Opacity
	decal.PMapMultiply = params.PMapMultiply
	decal.PMapPlus = params.PMapPlus
	decal.SelfIllumMin = params.SelfIllumMin
	decal.SelfIllumMax = params.SelfIllumMax or 100000
	decal.SelfIllumCoef = params.SelfIllumCoef
	decal.SelfIllumDecrease = params.SelfIllumDecrease
	decal.ScaleOnAppear = params.ScaleOnAppear
	decal.FramesToRemove = params.FramesToRemove
	decal.SelfIllumTag = params.SelfIllumTag

	for i = 0, decal.MaxNumber - 1 do
		FreeId(decal, i)
	end
end

function UninitDecal(decal)
	for source, groups in pairs(decal.Groups) do
		for groupID, decalList in pairs(groups.List) do
			for _, decalId in pairs(decalList) do
				HideDecal(decal, decalId)
			end
		end
	end

	decal.Groups = {}

	_EngineFuncs[296](decal.FBX)

	decal.FBX = nil
end

function ApplyScales(decal, mat, optionalScaleFactor)
	optionalScaleFactor = optionalScaleFactor or 1
	local randomScaleFactor = decal.AverageScale - decal.MaxScaleDelta + 2 * math.random() * decal.MaxScaleDelta
	mat = mat * randomScaleFactor * optionalScaleFactor
	mat.K = 1.2 * mat.K:Normalize(true)

	return mat
end

function AddScaleEffect(decal, decalId)
	if decal.ScaleOnAppear then
		local finalmat = _EngineFuncs[285](decal.FBX, decalId)
		local decalInfos = {
			ScaleOnAppear = {
				AppearTime = _CScript.S09231836102136961342571202349857039(),
				FinalScale = finalmat.I:Norm()
			}
		}

		AddInfoInDecalsToUpdates(decal, decalId, decalInfos)
	end
end

function AddSelfIllumDecreaseEffect(decal, decalId)
	if decal.SelfIllumDecrease then
		local decalInfos = {
			SelfIllumDecrease = {
				AppearTime = _CScript.S09231836102136961342571202349857039()
			}
		}

		AddInfoInDecalsToUpdates(decal, decalId, decalInfos)
	end
end

function AddFramesToRemoveEffect(decal, decalId)
	if decal.FramesToRemove then
		local decalInfos = {
			FramesToRemove = {
				RemainingFrames = decal.FramesToRemove
			}
		}

		AddInfoInDecalsToUpdates(decal, decalId, decalInfos)
	end
end

function AddSelfIllumTagEffect(decal, decalId)
	if decal.SelfIllumTag then
		local decalInfos = {
			SelfIllumTag = {
				AppearTime = _CScript.S09231836102136961342571202349857039()
			}
		}

		AddInfoInDecalsToUpdates(decal, decalId, decalInfos)
	end
end

function ApplyDecalsInSphere(decal, doesSnapOnObject, sphereMat, optionalIncludeFlags, optionalExcludeFlags, source)
	local radius = sphereMat.I:Norm()
	local position = sphereMat.T:Clone()
	local fractions = 4
	local queries = {}

	for i = 0, fractions - 1 do
		local theta = i * math.pi / fractions
		local newVector = Vector4(math.sin(theta), math.cos(theta), 0):Normalize()
		queries[i] = _FFILocalFuncs[56](position, newVector, 50 * radius, 1)

		table.insert(Queries, queries[i])

		queries[fractions + i] = _FFILocalFuncs[56](position, -newVector, 50 * radius, 1)

		table.insert(Queries, queries[fractions + i])
	end

	queries[2 * fractions] = _FFILocalFuncs[56](position, Vector4(0, 0, 1), 50 * radius, 1)

	table.insert(Queries, queries[2 * fractions])

	queries[2 * fractions + 1] = _FFILocalFuncs[56](position, Vector4(0, 0, -1), 50 * radius, 1)

	table.insert(Queries, queries[2 * fractions + 1])
	table.insert(AskedBridgeAutoDetection, {
		Type = 2,
		Decal = decal,
		Position = position,
		Radius = radius,
		Queries = queries,
		DoesSnapOnObject = doesSnapOnObject,
		IncludeFlags = optionalIncludeFlags,
		ExcludeFlags = optionalExcludeFlags,
		Source = source
	})
end

function ApplyDecalsInBox(decal, doesSnapOnObject, boxMat, optionalIncludeFlags, optionalExcludeFlags, source)
	local decalIDs = {}
	local normalizedMat = _FFILocalFuncs[150](boxMat)
	local query = _FFILocalFuncs[44](normalizedMat.T, 50 * _FFILocalFuncs[119](boxMat).x)

	table.insert(Queries, query)
	table.insert(AskedBridgeAutoDetection, {
		Type = 1,
		Decal = decal,
		Query = query,
		BoxMat = boxMat,
		DoesSnapOnObject = doesSnapOnObject,
		IncludeFlags = optionalIncludeFlags,
		ExcludeFlags = optionalExcludeFlags,
		Source = source
	})
end

function DisplayDecalAtMatrix(decal, mat, optionalFlags)
	local decalID = GetFreeId(decal)
	optionalFlags = optionalFlags or decal.DefaultFlags or 16

	_FFILocalFuncs[84](decal.FBX, optionalFlags, decalID)
	_CScript.S08550122798525662615856702349857039842514(decal.FBX, decalID, mat)
	_FFILocalFuncs[103](decal.FBX, decalID, false)
	AddScaleEffect(decal, decalID)
	AddSelfIllumDecreaseEffect(decal, decalID)
	AddFramesToRemoveEffect(decal, decalID)
	AddSelfIllumTagEffect(decal, decalID)

	return decalID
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

function AddInfoInDecalsToUpdates(decal, object, info)
	local decalInfos = {
		Decal = decal,
		DecalId = object
	}

	for key, value in pairs(info) do
		decalInfos[key] = value
	end

	table.insert(DecalsToUpdates, decalInfos)
end

function GetNumberOfElements(table)
	local count = 0

	for _, _ in pairs(table) do
		count = count + 1
	end

	return count
end

function AddGroupInGrouplist(decal, source, decalIDs)
	if #decalIDs == 0 then
		return
	end

	if not decal.Groups[source] then
		decal.Groups[source] = {
			Pointer = 0,
			List = {},
			Timestamps = {}
		}
	end

	local pointer = decal.Groups[source].Pointer
	pointer = pointer + 1

	if decal.MaxGroupPerSource then
		pointer = pointer % decal.MaxGroupPerSource

		if decal.Groups[source].List[pointer] then
			FreeGroup(decal, source, pointer)
		end
	end

	decal.Groups[source].Pointer = pointer
	decal.Groups[source].List[pointer] = decalIDs
	decal.Groups[source].Timestamps[pointer] = _CScript.S06610442268839753174928102349857039842()
end

function GetOldestGroup(decal)
	local oldestSource, oldestId, oldestTimestamp = nil

	for source, groupinfos in pairs(decal.Groups) do
		for id, timestamp in pairs(groupinfos.Timestamps) do
			if not oldestTimestamp or timestamp < oldestTimestamp then
				oldestSource = source
				oldestId = id
				oldestTimestamp = timestamp
			end
		end
	end

	return oldestSource, oldestId
end

function FreeGroup(decal, source, groupID)
	for key, value in pairs(decal.Groups[source].List[groupID]) do
		HideDecal(decal, value)
	end

	decal.Groups[source].List[groupID] = nil
	decal.Groups[source].Timestamps[groupID] = nil
end

function GetFreeId(decal)
	local numberOfFreeIds = GetNumberOfElements(decal.FreeIds)

	if numberOfFreeIds == 0 then
		local oldestSource, oldestId = GetOldestGroup(decal)

		FreeGroup(decal, oldestSource, oldestId)
	end

	for id, _ in pairs(decal.FreeIds) do
		decal.FreeIds[id] = nil

		return id
	end

	_EngineFuncs[351]("No more free id for decals of type " .. tostring(decal.Type))
end

function FreeId(decal, id)
	decal.FreeIds[id] = true

	for i = 1, #DecalsToUpdates do
		if DecalsToUpdates[i].Decal == decal and DecalsToUpdates[i].DecalId == id then
			table.remove(DecalsToUpdates, i)

			break
		end
	end
end

function HideDecal(decal, id)
	FreeId(decal, id)
	_FFILocalFuncs[103](decal.FBX, id, true)
	_CScript.S0781039104764894058583920234985703984251463252784(decal.FBX, id)
end

function RemoveDecal(decal, id)
	HideDecal(decal, id)

	local isRemoved = false

	for sourceID, valueGroup in pairs(decal.Groups) do
		for groupID, valueList in pairs(valueGroup.List) do
			for decalIndex, decalID in ipairs(valueList) do
				if decalID == id then
					table.remove(valueList, decalIndex)

					isRemoved = true

					break
				end
			end

			if isRemoved then
				if GetNumberOfElements(valueList) == 0 then
					valueGroup.List[groupID] = nil
					valueGroup.Timestamps[groupID] = nil
				end

				break
			end
		end

		if isRemoved then
			if GetNumberOfElements(valueGroup.List) == 0 then
				decal.Groups[sourceID] = nil
			end

			break
		end
	end
end
