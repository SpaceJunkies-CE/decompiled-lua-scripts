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
dofile(".\\LUA\\TOOLS.LUA")

this = {}
CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
ObjList = {}
ObjListSleep = {}
ObjSleepingNumber = 0
SleepDistLimit = 5000
SleepDistLimitMin = SleepDistLimit * 0.9
MaxSleepCheck = 5

function InitAI()
	this.World = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
	WorldMotion = _CScript.S055402823922402555996640023498570398425()
	PlayerPos = Vector4()

	_EngineFuncs[377](100, "UpdateAI", 2147483648.0)
	_EngineFuncs[377](175, "PostMotion", 2147483648.0)
end

function UpdateAI()
	MyDT = TIME_GetAI_DT()
	ObjListToUpdate = {}
	local playerMat = _EngineFuncs[352](this.World, 4)

	if playerMat then
		PlayerPos = playerMat.T:Clone()

		CheckObjToAwake()
		CheckObjToUpdate()

		for k, obj in pairs(OneShotList) do
			ObjListToUpdate[k] = obj
			OneShotList[k] = nil
		end

		PrepareCast()
	end
end

function PostMotion()
	AnalyzeCast()
end

function OcclusionGetState(lua, sndid)
	sndid = sndid or _EngineFuncs[357](lua, "this", "SndID")
end

function OcclusionRegister(lua, sndid)
	local obj = {
		Lua = lua
	}
	obj.LuaName = _EngineFuncs[295](obj.Lua)
	obj.MotionID = LUA_GetMotionID(lua) or WorldMotion
	obj.SceneId = _EngineFuncs[357](lua, "this", "SceneId")
	obj.SndID = sndid or _EngineFuncs[357](lua, "this", "SndID")
	obj.SceneMediaIndex = LUA_GetSceneMediaIndex(lua)
	obj.Object = _EngineFuncs[357](lua, "this", "Object")
	obj.LastPos = Vector4()
	obj.LastPlayerPos = Vector4()
	obj.NormCheck = 100

	if obj.SceneMediaIndex and obj.Object then
		obj.BVMin, obj.BVMax = _EngineFuncs[283](obj.SceneMediaIndex, obj.Object)
	else
		obj.BVMin = Vector4(0, 0, 0, 1)
		obj.BVMax = Vector4(0, 0, 0, 1)
	end

	local diff = obj.BVMax - obj.BVMin
	local avg = (obj.BVMax + obj.BVMin) * 0.5
	local points = {
		Vector4(0, 0, 0, 1)
	}
	local pointsNeeded = false

	if diff.x > 300 then
		table.insert(points, Vector4(obj.BVMax.x, avg.y, avg.z, 1))
		table.insert(points, Vector4(obj.BVMin.x, avg.y, avg.z, 1))

		pointsNeeded = true
	end

	if diff.y > 300 then
		table.insert(points, Vector4(avg.x, obj.BVMax.y, avg.z, 1))
		table.insert(points, Vector4(avg.x, obj.BVMin.y, avg.z, 1))

		pointsNeeded = true
	end

	if diff.z > 300 then
		table.insert(points, Vector4(avg.x, avg.y, obj.BVMax.z, 1))
		table.insert(points, Vector4(avg.x, avg.y, obj.BVMin.z, 1))

		pointsNeeded = true
	end

	if pointsNeeded then
		obj.Points = points
	end

	if not ObjList[obj.SndID] then
		if not ObjListSleep[obj.SndID] then
			ObjList[obj.SndID] = obj

			_EngineFuncs[356](this.World, "WORLD_AI_OnDestroy", obj.SceneId, "OcclusionUnregister", obj.Lua, obj.SndID)
		end
	end
end

function OcclusionUnregister(lua, sndid)
	sndid = sndid or _EngineFuncs[357](lua, "this", "SndID")
	local obj = ObjList[sndid] or ObjListSleep[sndid]

	if obj then
		_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnDestroy", obj.SceneId, "OcclusionUnregister")
	end

	ObjList[sndid] = nil

	if ObjListSleep[sndid] then
		ObjListSleep[sndid] = nil
		ObjSleepingNumber = ObjSleepingNumber - 1
	end

	if CurrentSleepK == sndid then
		CurrentSleepK = nil
		CurrentSleepObj = nil
	end
end

OneShotList = {}

function OcclusionOneShot(sndid, pos)
	local obj = {
		SndID = sndid
	}

	if not PlayerPos then
		_EngineFuncs[346]("PlayerPos in OS is nil")
	end

	obj.LastPlayerPos = PlayerPos
	obj.LastPos = pos or _FFILocalFuncs[1](sndid)
	obj.OneShot = true
	obj.MotionID = WorldMotion
	OneShotList[sndid] = obj

	_CScript.S08981196255325687034044602349857039842514632527(obj.SndID)
	_CScript.S090802837791674067141196023498570398(obj.SndID, "RTPC_WallOcclusion", 0)
end

function CheckObjToUpdate()
	for k, obj in pairs(ObjList) do
		local objPos = _FFILocalFuncs[1](obj.SndID)

		if objPos and obj.NormCheck < (PlayerPos - obj.LastPlayerPos + objPos - obj.LastPos):Norm() then
			obj.LastPlayerPos = PlayerPos
			obj.LastPos = objPos
			ObjListToUpdate[k] = obj
		end
	end
end

function PrepareCast()
	Queries = {}

	for k, obj in pairs(ObjListToUpdate) do
		if not obj.LastPlayerPos or not obj.LastPos then
			_EngineFuncs[346](obj)

			obj.LastPlayerPos = obj.LastPlayerPos or Vector4()
			obj.LastPos = obj.LastPos or Vector4()
		end

		local dir = obj.LastPlayerPos - obj.LastPos
		local norm = dir:Norm()
		obj.Dir = dir * 1 / norm
		obj.Norm = math.max(5, norm - 10)
		obj.Queries = {}

		if norm > 1 then
			if obj.Points then
				obj.Matrix = _EngineFuncs[285](obj.SceneMediaIndex, obj.Object)

				for i, point in ipairs(obj.Points) do
					local pointPos = point * obj.Matrix
					local dir = obj.LastPlayerPos - pointPos
					local norm = dir:Norm()
					dir = dir * 1 / norm

					if norm > 1 then
						norm = math.max(5, norm - 10)
						local query = _EngineFuncs[190](obj.LastPlayerPos, -dir, norm, {
							obj.MotionID
						}, 3, 4294967295.0, 6)

						table.insert(obj.Queries, query)
						table.insert(Queries, query)
					end
				end
			else
				local query = _EngineFuncs[190](obj.LastPlayerPos, -obj.Dir, obj.Norm, {
					obj.MotionID
				}, 3, 4294967295.0, 6)

				table.insert(obj.Queries, query)
				table.insert(Queries, query)
			end
		else
			_EngineFuncs[349]("invalid:" .. obj.MotionID .. " or norm " .. norm)
		end

		if not obj.OneShot and SleepDistLimit < obj.Norm then
			if ObjListSleep[k] then
				_EngineFuncs[349](_CScript.S09160201608555833597128002349857039842(), "##C008Trying to double put in sleep##C999", _EngineFuncs[295](obj.Lua))
			else
				ObjSleepingNumber = ObjSleepingNumber + 1
			end

			obj.Occlusion = 0

			_CScript.S090802837791674067141196023498570398(obj.SndID, "RTPC_WallOcclusion", obj.Occlusion)

			ObjListSleep[k] = obj
			ObjList[k] = nil
		else
			obj.NormCheck = math.max(obj.Norm * 0.08 - 0.25, 10)
		end
	end
end

function CountGoodCol(result)
	nb = 0

	for i, res in ipairs(result) do
		if _CScript.S05690214918219963317751702349857039(res.MediaIndex) or _EngineFuncs[209](res.MediaIndex)^0.6666666666666666 > 1100 then
			nb = nb + 1
		end
	end

	return nb
end

function GetBestResult(results, obj)
	local nbCol = 1000

	for i, query in ipairs(obj.Queries) do
		local result = results[query]

		if result then
			nbCol = math.min(nbCol, CountGoodCol(result))
		else
			return 0
		end
	end

	return nbCol
end

function AnalyzeCast()
	if Queries then
		local results = _EngineFuncs[181](Queries)

		for k, obj in pairs(ObjListToUpdate) do
			local result = GetBestResult(results, obj)

			if result > 0 then
				obj.Occlusion = 50 * result
			else
				obj.Occlusion = 0
			end

			_CScript.S090802837791674067141196023498570398(obj.SndID, "RTPC_WallOcclusion", obj.Occlusion)

			if obj.OneShot then
				_CScript.S089514360032763546075073023498570398(obj.SndID)
			end
		end
	end
end

function UpdateOcclusions()
	PrepareCast()
	AnalyzeCast()
end

function CheckDivergence()
	local nb = 0

	for k, v in pairs(ObjListSleep) do
		nb = nb + 1
	end

	if ObjSleepingNumber ~= nb then
		_EngineFuncs[346]("ERROR Man OCclusion", nb, ObjSleepingNumber)
	end
end

function CheckObjToAwake()
	local nbtocheck = math.min(ObjSleepingNumber, MaxSleepCheck)
	local nbCheckMax = math.max(nbtocheck * 2, 10)

	while nbtocheck > 0 and nbCheckMax > 0 do
		obj = CurrentSleepObj
		k = CurrentSleepK
		nbCheckMax = nbCheckMax - 1
		CurrentSleepK, CurrentSleepObj = next(ObjListSleep, CurrentSleepK)

		if obj then
			nbtocheck = nbtocheck - 1
			local dist = (PlayerPos - _FFILocalFuncs[1](obj.SndID)):Norm()

			if dist < SleepDistLimitMin then
				ObjSleepingNumber = ObjSleepingNumber - 1
				ObjList[k] = obj
				ObjListSleep[k] = nil
			end
		end
	end

	if nbCheckMax <= 0 then
		_EngineFuncs[346]("BLIND de man occlu", ObjSleepingNumber)

		for k, v in pairs(ObjListSleep) do
			local name = _EngineFuncs[357](v.Lua, "this", "NetName")

			_EngineFuncs[349](_CScript.S09170199977691478543139802349857039842(), "objsleep", nbtocheck, ObjSleepingNumber, name)
		end
	end
end

function OnLoadWorld(object)
	return
end
