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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
local GridStep = 200
local LastListSnd = {}
local CurrentListSnd = {}
local MyMatrix = Matrix()
local IsSpectator = nil
local Grid = {}
local Inside = {}

local function LogOutD(...)
	return
end

function InitAI()
	this = {}
	Queries = {}
	IsSpectator = _EngineFuncs[357](MAN_NET, "IsSpectator")
	this.MotionID = _EngineFuncs[178](MyMatrix, false, OnDetectionZoneEnter, OnDetectionZoneLeave, 45)
	local triggerShapeId = _CScript.S0637145848623933151587270234985703984251463(this.MotionID, Vector4(), 1000)

	_FFILocalFuncs[37](triggerShapeId, 3221223419.0)
	_CScript.S0606162006387041409085600234985703(this.MotionID, "Doppler trigger")
	_EngineFuncs[212](this.MotionID, false)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "PostMotion")

	SphereBulletDoppler = _EngineFuncs[203](Vector4(), 300)

	_CScript.S0606162006387041409085600234985703(SphereBulletDoppler, "SphereBulletDoppler")
	_EngineFuncs[212](SphereBulletDoppler, false)
	_FFILocalFuncs[75](SphereBulletDoppler, 0)
	_EngineFuncs[225](SphereBulletDoppler, 2415919104.0, bit.bnot(2415919104.0))
end

function OnLoadWorld(parameters, worldName)
	IgnoreList = {}
end

function OnDetectionZoneEnter(motionList, luaList)
	local player = _EngineFuncs[352](WORLDIA, 44)

	for i, motionid in ipairs(motionList) do
		LogOutD("[TEST] enter", i, "/", #motionList, _FFILocalFuncs[80](motionid), _EngineFuncs[295](luaList[i]), _EngineFuncs[174](_EngineFuncs[243](motionid)), " // ", _EngineFuncs[174](_EngineFuncs[235](motionid)))

		local id = motionid
		local unicMotionID = _CScript.S0548105686626940524776540234985703984(motionid, 1)

		if not IgnoreList[unicMotionID] and player ~= luaList[i] and Inside[id] == nil then
			if _CScript.S05690214918219963317751702349857039(motionid) then
				local bvmin, bvmax = _EngineFuncs[208](motionid)
				local volvec = bvmax - bvmin
				vol = volvec.x * volvec.y * volvec.z / 1000000
			else
				vol = _EngineFuncs[209](motionid) / 1000000
			end

			vol = vol^0.6666666666666666

			if vol < 0.1 then
				IgnoreList[unicMotionID] = true

				LogOutD("##C00F[TESTR]##CFFF => ignore", _EngineFuncs[295](luaList[i]))
			else
				local obj = {
					Volume = vol,
					Lua = luaList[i],
					MotionID = motionid,
					Static = _CScript.S05690214918219963317751702349857039(motionid),
					Name = _EngineFuncs[357](luaList[i], "this", "NetName")
				}
				Inside[id] = obj

				LogOutD("##C0F0[TESTG]##CFFF => inside", _EngineFuncs[295](luaList[i]))
			end
		end
	end
end

function OnDetectionZoneLeave(motionList, luaList)
	for i, id in ipairs(motionList) do
		if Inside[id] then
			if Inside[id].SndID then
				_CScript.S089911207579056319704596023498570(Inside[id].SndID, "Stop_EchoJetPack_Idle_Switch")
				_CScript.S089514360032763546075073023498570398(Inside[id].SndID)
			end

			Inside[id] = nil
		end
	end
end

function FloatRound(val, dec)
	dec = 10^dec

	return math.floor(val * dec + 0.5) / dec
end

function UpdateSound(colInfos)
	local mySnd, vol, dist = nil

	if LastListSnd[colInfos.MediaIndex] then
		dist = (MyMatrix.T - colInfos.OtherBodyWorldPoint):Norm() * 0.01
		mySnd = LastListSnd[colInfos.MediaIndex]
		CurrentListSnd[colInfos.MediaIndex] = mySnd
		LastListSnd[colInfos.MediaIndex] = nil
	else
		mySnd = {
			SndID = _CScript.S089407029592557573503077023498570398("Echo" .. colInfos.MediaIndex)
		}

		OnLuaEnd(function ()
			_CScript.S0912000056649646670339030234985703984251(mySnd.SndID)
			_CScript.S089514360032763546075073023498570398(mySnd.SndID)
		end)

		if _CScript.S05690214918219963317751702349857039(colInfos.MediaIndex) then
			local bvmin, bvmax = _EngineFuncs[208](colInfos.MediaIndex)
			local volvec = bvmax - bvmin
			vol = volvec.x * volvec.y * volvec.z / 1000000
		else
			vol = _EngineFuncs[209](colInfos.MediaIndex) / 1000000
		end

		vol = vol^0.6666666666666666

		if vol < 0.1 then
			IgnoreList[_CScript.S0548105686626940524776540234985703984(colInfos.MediaIndex, 1)] = true

			return
		end

		mySnd.mySpaceID = math.ceil(colInfos.OtherBodyWorldPoint.x / GridStep) + math.ceil(colInfos.OtherBodyWorldPoint.y / GridStep) * 10000 + math.ceil(colInfos.OtherBodyWorldPoint.z / GridStep) * 100000000

		if Grid[mySnd.mySpaceID] then
			return
		end

		dist = (MyMatrix.T - colInfos.OtherBodyWorldPoint):Norm() * 0.01
		CurrentListSnd[colInfos.MediaIndex] = mySnd
		mySnd.Dist = dist

		_CScript.S089911207579056319704596023498570(mySnd.SndID, "Play_EchoJetPack_Idle_Switch")

		local lua = _CScript.S053800167471736753394882023498570(colInfos.MediaIndex)
	end

	local pitch = _CScript.S026414473385570074520150023498(0, 100, (mySnd.Dist - dist) / _CScript.S0920048163272665575829650234985703984() * 1000 / 20 + 0.5)

	_CScript.S090802837791674067141196023498570398(mySnd.SndID, "RTPC_EchoJetpack_Pitch", pitch)
	_CScript.S090802837791674067141196023498570398(mySnd.SndID, "RTPC_EchoJetpack_Volume", JetPackStr)
	_CScript.S091018356426200983377963023498570(mySnd.SndID, "SWG_JetPackBoost", IsBoosterStr)
	_CScript.S09070326096332005113306202349857039842514(mySnd.SndID, colInfos.OtherBodyWorldPoint, Vector4(1, 0, 0, 1))

	Grid[mySnd.mySpaceID] = nil
	mySnd.mySpaceID = math.ceil(colInfos.OtherBodyWorldPoint.x / GridStep) + math.ceil(colInfos.OtherBodyWorldPoint.y / GridStep) * 10000 + math.ceil(colInfos.OtherBodyWorldPoint.z / GridStep) * 100000000
	Grid[mySnd.mySpaceID] = true
	mySnd.Dist = dist
end

local function ClearSounds()
	for k, mySnd in pairs(LastListSnd) do
		Grid[mySnd.mySpaceID] = nil

		_CScript.S089911207579056319704596023498570(mySnd.SndID, "Stop_EchoJetPack_Idle_Switch")
		_CScript.S089514360032763546075073023498570398(mySnd.SndID)

		LastListSnd[k] = nil
	end
end

LuaList = {}

function GetLua(motion)
	if LuaList[motion] == nil then
		LuaList[motion] = _CScript.S053800167471736753394882023498570(motion)
	end

	return LuaList[motion] or nil
end

function CollisionParseIter(queryflags, rank)
	rank = rank + 1
	local result = _EngineFuncs[185](queryflags[1], rank, queryflags[2])

	if result then
		return rank, result
	end
end

function CollisionParse(queryflags)
	return CollisionParseIter, queryflags, 0
end

local function UpdateSoundByRayCast()
	local dt = _CScript.S0920048163272665575829650234985703984()

	for id, value in pairs(Inside) do
		if value.ColInfos then
			local dist = nil
			dist = (MyMatrix.T - value.ColInfos.HitPoint):Norm() * 0.01

			if not value.SndID then
				value.Dist = dist
				value.SndID = _CScript.S089407029592557573503077023498570398("Echo" .. value.Name)

				_CScript.S089911207579056319704596023498570(value.SndID, "Play_EchoJetPack_Idle_Switch")
			end

			local pitch = _CScript.S026414473385570074520150023498(0, 100, (value.Dist - dist) / dt * 1000 / 20 + 0.5)

			_CScript.S090802837791674067141196023498570398(value.SndID, "RTPC_EchoJetpack_Pitch", pitch)
			_CScript.S090802837791674067141196023498570398(value.SndID, "RTPC_EchoJetpack_Volume", JetPackStr)
			_CScript.S091018356426200983377963023498570(value.SndID, "SWG_JetPackBoost", IsBoosterStr)
			_CScript.S09070326096332005113306202349857039842514(value.SndID, value.ColInfos.HitPoint, Vector4(1, 0, 0, 1))

			value.Dist = dist
		elseif value.SndID then
			_CScript.S090802837791674067141196023498570398(value.SndID, "RTPC_EchoJetpack_Volume", JetPackStr)
			_CScript.S091018356426200983377963023498570(value.SndID, "SWG_JetPackBoost", IsBoosterStr)
		end
	end
end

local function UpdateByRaycast()
	Queries = {}

	for id, value in pairs(Inside) do
		value.Matrix = _FFILocalFuncs[78](value.MotionID)
		local dir = value.Matrix.T - MyMatrix.T
		local norm = dir:Norm()

		if norm > 0.001 then
			dir = dir / norm
			value.Query = _FFILocalFuncs[52](MyMatrix.T, dir, norm, 20, {
				value.MotionID
			})

			table.insert(Queries, value.Query)
		else
			value.Query = nil
		end
	end
end

function AnalyseCast()
	local results = _EngineFuncs[181](Queries)

	for id, value in pairs(Inside) do
		local result = value.Query and results[value.Query]
		local colInfos = nil

		if result then
			colInfos = result[1]
		end

		if colInfos then
			value.ColInfos = colInfos
		else
			value.ColInfos = nil
		end
	end

	UpdateSoundByRayCast()
end

function PostMotion()
	AnalyseCast()

	local newMat = nil

	if IsSpectator then
		newMat = _EngineFuncs[352](WORLDIA, 10)
	else
		newMat = _EngineFuncs[352](WORLDIA, 4)
	end

	if newMat then
		MyMatrix = newMat

		_CScript.S060516042476841237119268023498570398(SphereBulletDoppler, MyMatrix)
	end
end

function UpdateAI()
	CurrentListSnd = {}
	local IsBooster = (_EngineFuncs[352](WORLDIA, 7) or 0) > 0
	IsBoosterStr = IsBooster and "SW_JetPackBoost_ON" or "SW_JetPackBoost_OFF"
	local newMat = nil

	if IsSpectator then
		newMat = _EngineFuncs[352](WORLDIA, 10)
	else
		newMat = _EngineFuncs[352](WORLDIA, 4)
	end

	if newMat then
		SpeedVector = (newMat.T - MyMatrix.T) / (_CScript.S0920048163272665575829650234985703984() * 0.001 * 100)
		Speed = SpeedVector:Norm()
		JetPackStr = _EngineFuncs[352](WORLDIA, 6) or 0
		MyMatrix = newMat

		_CScript.S060516042476841237119268023498570398(this.MotionID, MyMatrix)
		UpdateByRaycast()
	end

	ClearSounds()

	LastListSnd = CurrentListSnd
end
