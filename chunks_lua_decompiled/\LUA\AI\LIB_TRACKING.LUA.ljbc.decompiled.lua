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
dofile(".\\LUA\\TOOLS.LUA")

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")

local function JSonify(Varval, Varname)
	local ret = ""
	local commaneed = false
	local typeVarval = type(Varval)

	if typeVarval == "table" then
		ret = ret .. "{\n"

		for varname, varval in pairs(Varval) do
			if commaneed then
				ret = ret .. ",\n"
			else
				commaneed = true
			end

			ret = ret .. JSonify(varval, varname)
		end

		ret = ret .. "\n}"
	elseif typeVarval == "number" then
		ret = string.format("\"%s\" : %s", Varname, tostring(Varval))
	elseif typeVarval == "boolean" then
		ret = string.format("\"%s\" : %s", Varname, tostring(Varval and 1 or 0))
	elseif typeVarval == "string" then
		ret = string.format("\"%s\" : \"%s\"", Varname, Varval)
	elseif isUserdataType(Varval) then
		if _EngineFuncs[369](Varval) == "Vector4" then
			ret = string.format("\"%sX\" : %s,\n\"%sY\" : %s,\n\"%sZ\" : %s", Varname, math.floor(Varval.x), Varname, math.floor(Varval.y), Varname, math.floor(Varval.z))
		else
			ret = "usertype inconnu" .. Varname .. " " .. _EngineFuncs[369](Varval)
		end
	else
		ret = "type inconnu" .. Varname .. " " .. type(Varval)
	end

	return ret
end

local function Round(val, nb_decimal)
	local mul = 10^nb_decimal

	return math.floor(val * mul + 0.5) / mul
end

local function CompleteAndJSonify(data)
	data = data or {}
	data.sjAbsolutePlaytime = Round(_EngineFuncs[352](WORLDIA, 21) or 0, 0)
	data.sjRelativePlaytime = Round(_CScript.S09231836102136961342571202349857039() / 1000, 0)
	data.netTime = Round(_CScript.S06610442268839753174928102349857039842(), 0)
	data.serverSID = _CScript.S065802449859014768061418023498570398()
	local fakeContext = _EngineFuncs[352](WORLDIA, 41) or {}

	MergeValues(data, fakeContext)

	return JSonify(data)
end

function TRACK_SendTag(name, data)
	local json = CompleteAndJSonify(data)

	_EngineFuncs[347]("[TRACK] SendTag ", name, "\n", json)
	_CScript.S092515285574555775082313023498570398425146(name, json)
end

function TRACK_SendError(txt)
	data = {
		netName = this.NetName
	}

	_CScript.S0703137862263447063331160234985703984251(txt, JSonify(data))

	data.text = txt

	TRACK_SendTag("log.error", data)
end

function TRACK_ContextStart(name, val, data, fake)
	if fake then
		local fakeContext = _EngineFuncs[352](WORLDIA, 41) or {}
		fakeContext[name] = val

		_EngineFuncs[353](WORLDIA, 41, fakeContext)
	end

	local json = CompleteAndJSonify(data)

	_EngineFuncs[347]("[TRACK] TrackStartContext\n", name, " = ", val, "\n", json)
	_CScript.S09290564550126842089159502349857039842514(name, val, json)
end

function TRACK_ContextStop(name, val, data, fake)
	local json = CompleteAndJSonify(data)

	_EngineFuncs[347]("[TRACK] TrackStopContext\n", name, " = ", val, "\n", json)
	_CScript.S0930100138981240380148150234985703984251(name, val, json)

	if fake then
		local fakeContext = _EngineFuncs[352](WORLDIA, 41) or {}
		fakeContext[name] = nil

		_EngineFuncs[353](WORLDIA, 41, fakeContext)
	end
end

local CategoryCache = {}

local function TRACK_GetCategory(lua)
	if lua then
		local ret = CategoryCache[lua]

		if not ret then
			ret = _EngineFuncs[357](lua, "this", "WeaponID")
			CategoryCache[lua] = ret
		end

		return ret
	end
end

function TRACK_SendPlayerPosition(pos, lowestFps, maxBandwidth, lowestVarRes, luaLH, luaRH, luaLS, luaRS, detect, avgFps2, pid)
	local frameCount = _CScript.S09170199977691478543139802349857039842()
	local time = _CScript.S09231836102136961342571202349857039()
	local tag = {
		pos = pos,
		bandwidth = Round(maxBandwidth / 1024, 1),
		fps = Round(lowestFps, 2),
		aFps = Round((frameCount - LastFrameCount) / (time - LastTime) * 1000, 2),
		aFps2 = Round(avgFps2, 2),
		hOff = not _CScript.S09811270394213574386121902349857039(),
		isBoost = _EngineFuncs[352](WORLDIA, 7),
		isDetected = detect,
		lhw = TRACK_GetCategory(luaLH),
		rhw = TRACK_GetCategory(luaRH),
		lsw = TRACK_GetCategory(luaLS),
		rsw = TRACK_GetCategory(luaRS),
		varRes = lowestVarRes,
		pID = pid
	}
	LastFrameCount = frameCount
	LastTime = time
	local json = CompleteAndJSonify(tag)

	_CScript.S09260562128958050076872402349857039842514632527(json)
end

AtFirst("TRACK_SendPlayerPosition", function ()
	LastFrameCount = 1
	LastTime = 11
end)

function TRACK_SendPlayerPing()
	local ping_table = {
		pPos = _CScript.S06470345929670131697729902349857039842(),
		pl0 = _CScript.S0651046522142578137930410234985703984251(0),
		pingPl0 = _CScript.S0652087459662663976248160234985703(0),
		pl1 = _CScript.S0651046522142578137930410234985703984251(1),
		pingPl1 = _CScript.S0652087459662663976248160234985703(1),
		pl2 = _CScript.S0651046522142578137930410234985703984251(2),
		pingPl2 = _CScript.S0652087459662663976248160234985703(2),
		pl3 = _CScript.S0651046522142578137930410234985703984251(3),
		pingPl3 = _CScript.S0652087459662663976248160234985703(3)
	}

	if ping_table.pPos ~= 0 and ping_table.pl0 ~= 0 or ping_table.pPos ~= 1 and ping_table.pl1 ~= 0 or ping_table.pPos ~= 2 and ping_table.pl2 ~= 0 or ping_table.pPos ~= 3 and ping_table.pl3 ~= 0 then
		TRACK_SendTag("peer.ping", ping_table)
	end
end

function TRACK_Shoot(nbShoot)
	_EngineFuncs[356](MAN_VAR, "AddShoot", this.WeaponID, nbShoot)
end
