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
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
GRAPHIC_LISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
local NbOfRays = 0
local Rays = {}
local FreeFBXs = {}
local HitPointFBXs = {}
local LaserObjectIDX = nil

function createRayFbx()
	local fbx = MEDIA_Preload("./DATA/Assets/FX/LaserPointer/LaserPointer.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. NbOfRays .. "] UNIC")
	HitPointFBXs[fbx] = MEDIA_Preload("1 4 2 [HITPOINTER" .. NbOfRays .. "]MODEL")

	table.insert(FreeFBXs, fbx)

	NbOfRays = NbOfRays + 1
end

function isRayReady(fbx)
	return _CScript.S0427097092706268675145110234985703984251(fbx) and _CScript.S0427097092706268675145110234985703984251(HitPointFBXs[fbx])
end

function PreloadAI()
	for i = 1, 30 do
		createRayFbx()
	end

	return MediasToPreload
end

dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

local LaserShader = _EngineFuncs[292]([[
#define TIME FBX_vector1.x
#define LENGTH FBX_vector1.y
#define FADE_FACTOR FBX_vector1.z

	//float Y = TexCoord.y % (1 / LENGTH);
	//float2 TXC = TexCoord.xy;
	//TXC.y = Y;
	//float2 txc = TXC.xy * LENGTH * 0.5 + float2(0.0546234, 0.0856786) * TIME * 0.1;
	//float4 noise = FETCH_B(tx0, txc);

	float l = 1;//pow(1 - TexCoord.y, 0.75);

	float4 R = FBX_vector0;
	float d1 = TexCoord.x;
	float d2 = 1 - TexCoord.x;
	float f = step(TexCoord.x, 0.5);
	float d = f * d1 + (1 - f) * d2;
	d = smoothstep(0, 1, d);
	R *= d;
	R *= l;
	//R *= noise;

//float3 headPos = FBX_vector2.xyz;
//float dist = length(headPos - WorldPos.xyz);
float3 startPos = FBX_vector3.xyz;
float dist = length(startPos - WorldPos.xyz);
R.rgb *= saturate(1 - FADE_FACTOR * dist);
R.a = 0;

	RETURN(R);
]])

function InitAI()
	LaserObjectIDX = _EngineFuncs[272](FreeFBXs[1], "Plane001")

	_EngineFuncs[377](180, "displayAllRays")
end

function executeRayCasts(rayQs)
	local results = _EngineFuncs[182](false)

	for key, rayQ in pairs(rayQs) do
		local oneQueryResult = results[rayQ]

		if oneQueryResult ~= nil then
			for i, val in pairs(oneQueryResult) do
				local body = val.MediaIndex
				local ray = Rays[key]

				if not ray.goThroughSet[body] then
					ray.hitpoint = val.HitPoint:Clone()
					ray.hitnormal = val.Normal:Clone()
					ray.hitbody = body
					ray.hitshape = val.ShapeIndex

					_EngineFuncs[356](ray.originLUA, "OnPointerRayHit", key, ray.hitpoint, ray.hitnormal, ray.hitbody, ray.hitshape)

					break
				end
			end
		end
	end
end

function castAllRays()
	local rayQs = {}

	for key, ray in pairs(Rays) do
		local goThroughEverything = ray.goThroughEverything

		if ray.sceneID then
			if ray.enabled then
				local mat = ray.localMat * _EngineFuncs[285](ray.sceneID, ray.objRank)
				ray.pos = mat.T:Clone()

				if ray.destination then
					ray.dir = (ray.destination - ray.pos):Normalize(true)
					ray.destination = nil
				else
					ray.dir = mat.J:Clone():Normalize(true)
				end
			else
				ray.pos = nil
			end
		end

		if not goThroughEverything and ray.pos then
			rayQs[key] = _FFILocalFuncs[54](ray.pos, ray.dir, ray.length, ray.colradius, 20)
			ray.hitpoint = nil
			ray.hitnormal = nil
			ray.hitbody = nil
			ray.hitshape = nil
		end
	end

	executeRayCasts(rayQs)
end

local K = Vector4(0, 0, 1, 0)

function GetLaserMatrix(Start, End, CameraPos, Thickness)
	local s = Start:Clone()
	s.w = 1
	local e = End:Clone()
	e.w = 1
	local dir = e - s
	local length = dir:Norm()
	local s2c = (CameraPos - Start):Normalize(true)
	s2c.w = 0
	local forward = dir:Normalize(true)
	forward.w = 0
	local right = forward^s2c
	right.w = 0
	local up = right^forward
	up.w = 0
	local mat = Matrix()
	mat.T = s
	mat.I = right:Normalize(true) * Thickness
	mat.J = forward:Normalize(true) * length
	mat.K = up:Normalize(true)

	return mat
end

function displayAllRays()
	local tone = TONEMAP_GetSoftStat() * 125
	local time = _CScript.S09231836102136961342571202349857039()

	castAllRays()

	local fbxList = {}
	local lightList = {}
	local headMat = _EngineFuncs[352](CAMERA, 1)
	local headPos = headMat.T

	for fbx, ray in pairs(Rays) do
		if ray.pos then
			local newIsReady = isRayReady(fbx)

			if ray.ready == false and newIsReady == true then
				_FFILocalFuncs[91](fbx)
				_CScript.S079415460045239319249421023498570398425146(fbx, true)
				_CScript.S079117637734994658582474023498570398425146(fbx)
				_CScript.S08620667089072943714790102349857039842514632527(fbx, LaserObjectIDX, LaserShader, Shader_Transp)

				ray.ready = true
			end

			if ray.ready then
				local length = ray.hitpoint and (ray.hitpoint - ray.pos):Norm() or ray.length
				local dir = ray.dir
				local mat = _FFILocalFuncs[152](_FFILocalFuncs[140](dir, K)) * 0.01
				mat.I = mat.I * ray.radius * 2
				mat.J = mat.J * ray.radius * 2
				mat.K = mat.K * length
				mat.T = ray.pos
				mat.T.w = 1
				local startPos = ray.pos
				local endPos = ray.pos + dir * length
				local m = GetLaserMatrix(startPos, endPos, headPos, ray.thickness)

				_CScript.S08550122798525662615856702349857039842514(fbx, LaserObjectIDX, m)
				_EngineFuncs[286](fbx)

				local color = ray.color * tone * (ray.colorFactor or 1)
				local mma = _EngineFuncs[285](fbx, LaserObjectIDX)
				local rayStartPos = mma.T

				_FFILocalFuncs[213](fbx, LaserObjectIDX, 0, color)
				_FFILocalFuncs[213](fbx, LaserObjectIDX, 1, Vector4(time, length, ray.fadeFactor or 0, 0))
				_FFILocalFuncs[213](fbx, LaserObjectIDX, 2, headPos)
				_FFILocalFuncs[213](fbx, LaserObjectIDX, 3, rayStartPos)
				AddFBXToScene(fbx)

				if ray.hitpointFbx and ray.hitpoint then
					mat = Matrix()
					mat.T = ray.hitpoint

					_EngineFuncs[286](ray.hitpointFbx, mat * 5)
					table.insert(fbxList, {
						ray.hitpointFbx,
						color * 0.5
					})
				end

				local dirlight = dir:Clone()
				dirlight.w = length

				table.insert(lightList, {
					3,
					dirlight,
					ray.pos,
					ray.lightcolor * (ray.colorFactor or 1),
					ray.lightRadius,
					false
				})
			end
		end
	end

	AddFBXListToScene(fbxList)
	AddLightList(lightList)
end

function getNewRay(radius, length, color, lightcolor, lightRadius, colradius, goThrough, fadeDist, sceneid, objRank, localmat, thickness)
	if #FreeFBXs == 0 then
		createRayFbx()
	end

	local fbx = table.remove(FreeFBXs)
	local fadeFactor = 0

	if fadeDist then
		fadeFactor = 1 / fadeDist
	end

	Rays[fbx] = {
		ready = false,
		enabled = false,
		radius = radius,
		length = length,
		colradius = colradius or 20,
		color = color or Vector4(1, 0.5, 0.5),
		lightcolor = lightcolor or Vector4(1, 0.5, 0.5),
		lightRadius = lightRadius or 30,
		fadeFactor = fadeFactor,
		originLUA = _CScript.S0376022972781146433040980234985703984251463(),
		sceneID = sceneid,
		objRank = objRank,
		localMat = localmat,
		thickness = thickness or 1
	}

	updateGoThrough(fbx, goThrough or false)

	return fbx
end

function updateGoThrough(fbx, goThrough)
	local goThroughEverything = false
	local goThroughSet = {}

	if type(goThrough) == "table" then
		for _, obj in pairs(goThrough) do
			goThroughSet[obj] = true
		end
	else
		goThroughEverything = goThrough
	end

	Rays[fbx].goThroughEverything = goThroughEverything
	Rays[fbx].goThroughSet = goThroughSet
end

function setRayParam(fbx, radius, length, color, lightcolor, lightRadius, showHitpoint, goThrough, fadeDist)
	if Rays[fbx] then
		if radius then
			Rays[fbx].radius = radius
		end

		if length then
			Rays[fbx].length = length
		end

		if color then
			Rays[fbx].color = color
		end

		if lightcolor then
			Rays[fbx].lightcolor = lightcolor
		end

		if lightRadius then
			Rays[fbx].lightRadius = lightRadius
		end

		if fadeDist then
			local fadeFactor = 1 / fadeDist
			Rays[fbx].fadeFactor = fadeFactor or 1
		end

		Rays[fbx].hitpointFbx = showHitpoint and HitPointFBXs[fbx] or nil

		updateGoThrough(fbx, goThrough)
	end
end

function setRayColorFactor(fbx, colorFactor)
	if Rays[fbx] then
		Rays[fbx].colorFactor = colorFactor
	end
end

function freeRay(fbx)
	if Rays[fbx] then
		Rays[fbx] = nil

		table.insert(FreeFBXs, fbx)
	end
end

function updateRay(fbx, pos, dir, color, radius, thickness, length)
	if fbx then
		Rays[fbx].thickness = thickness or 1
		Rays[fbx].pos = pos
		Rays[fbx].dir = dir and dir:Normalize(true)

		if color then
			Rays[fbx].color = color
		end

		if radius then
			Rays[fbx].radius = radius
		end

		if length then
			Rays[fbx].length = length
		end

		local ray = Rays[fbx]

		return ray.hitpoint, ray.hitnormal, ray.hitbody, ray.hitshape
	end
end

function overrideRayParams(fbx, override)
	local ray = Rays[fbx]

	for k, val in pairs(override) do
		ray[k] = val
	end
end
