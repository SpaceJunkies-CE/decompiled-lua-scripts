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

if MediasToPreload then
	return
end

MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_PLAYER_SLOT = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_SLOT.LUA")
MediasToPreload = {}

_EngineFuncs[353](-1, 1, 0)

this = {}

function MEDIA_Preload(media)
	local id = _CScript.S04260337395015127791801002349857(media)

	table.insert(MediasToPreload, id)

	return id
end

function TIME_GetUnpausedTime_MS()
	return _EngineFuncs[352](this.World or WORLDIA, 9)
end

function TIME_GetAI_DT()
	return _CScript.S0920048163272665575829650234985703984() / 1000
end

function TIME_GetAI_FPS()
	return 1000 / _CScript.S0920048163272665575829650234985703984()
end

function LogOutJauge(value, maxvalue)
	maxvalue = maxvalue or 1
	local str = "["

	for i = 1, 10 do
		if value / maxvalue < (i - 0.5) / 10 then
			str = str .. "_"
		else
			str = str .. "0"
		end
	end

	str = str .. "]"

	if maxvalue < value then
		str = str .. "##C00F"

		for i = 11, value / maxvalue * 10 do
			str = str .. "X"
		end

		str = str .. "##CFFF"
	end

	_EngineFuncs[349](str)
end

function AtFirst(funcName, init)
	local myFunc = _G[funcName]

	_G[funcName] = function (...)
		init()

		_G[funcName] = myFunc

		return myFunc(...)
	end
end

DeathCB = {}

function RegisterDeathCBInternalFirst()
	OnLuaEnd(CallDeathCB)
end

function RegisterDeathCBInternal(theCallBack, lua)
	DeathCB[lua] = theCallBack

	_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", lua, "UnregisterDeathCBInternal")
end

AtFirst("RegisterDeathCBInternal", RegisterDeathCBInternalFirst)

function UnregisterDeathCBInternal(lua)
	DeathCB[lua] = nil

	_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", lua, "UnregisterDeathCBInternal")
end

function RegisterDeathCB(luaWhoDie, myCallBack)
	local playerLUA = _EngineFuncs[352](this.World, 44)

	if playerLUA == luaWhoDie then
		_EngineFuncs[347]("[LIB_AI] Register ", _EngineFuncs[295](_CScript.S03770792633994897650922102349857039842514()), "(", _CScript.S03770792633994897650922102349857039842514(), ") to main player DeathCB")
	end

	_EngineFuncs[356](luaWhoDie, "RegisterDeathCBInternal", myCallBack, _CScript.S03770792633994897650922102349857039842514())
end

function UnregisterDeathCB(luaWhoDie)
	local playerLUA = _EngineFuncs[352](this.World, 44)

	if playerLUA == luaWhoDie then
		_EngineFuncs[347]("[LIB_AI] Unregister ", _EngineFuncs[295](_CScript.S03770792633994897650922102349857039842514()), "(", _CScript.S03770792633994897650922102349857039842514(), ") from main player DeathCB")
	end

	_EngineFuncs[356](luaWhoDie, "UnregisterDeathCBInternal", _CScript.S03770792633994897650922102349857039842514())
end

function CallDeathCB(skipUnregistering)
	if skipUnregistering then
		for lua, func in pairs(DeathCB) do
			_EngineFuncs[356](lua, func, _CScript.S03770792633994897650922102349857039842514())
		end
	else
		for lua, func in pairs(DeathCB) do
			_EngineFuncs[356](lua, func, _CScript.S03770792633994897650922102349857039842514())
			_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", lua, "UnregisterDeathCBInternal")
		end

		DeathCB = {}
	end
end

local funcId = 0

function RegisterCallback(callback)
	if callback == nil then
		return nil
	else
		local callbackType = type(callback)

		if callbackType == "string" then
			return callback
		elseif callbackType == "function" then
			local callbackName = "$Func" .. funcId
			_G[callbackName] = callback
			funcId = funcId + 1

			return callbackName
		end
	end

	_EngineFuncs[351]("[GPP]Invalid type for callback: " .. type(callback))
end

function LUA_GetFlags(lua)
	return _EngineFuncs[352](lua, 1)
end

function LUA_IsFlagPresent(lua, flag)
	flags = _EngineFuncs[352](lua, 1)

	if flags then
		return bit.band(flags, flag) == flag
	end

	return false
end

function LUA_SetFlags(flags)
	_EngineFuncs[353](-1, 1, flags)
end

function LUA_AddFlags(flags)
	_EngineFuncs[353](-1, 1, bit.bor(_EngineFuncs[352](-1, 1), flags))
end

function LUA_RemoveFlags(flags)
	_EngineFuncs[353](-1, 1, bit.band(_EngineFuncs[352](-1, 1), bit.bnot(flags)))
end

MAN_LOCA = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_LOCALIZATION.LUA")
local CacheLoc = {}

function LOC(txt_key, ...)
	local ret = CacheLoc[txt_key]

	if not ret then
		ret = _EngineFuncs[357](MAN_LOCA, "MAN_LOCA_GetText", txt_key)
		CacheLoc[txt_key] = ret

		if registeredCallbackWithLocalizationMgr == nil then
			_EngineFuncs[377](264, "AILIB_OnLanguageChange")

			registeredCallbackWithLocalizationMgr = 1
		end
	end

	return string.format(ret, ...)
end

function LOCloaded()
	return _CScript.S0427097092706268675145110234985703984251(MAN_LOCA)
end

function LOCfloat(value)
	return _EngineFuncs[357](MAN_LOCA, "MAN_LOCA_GetNumber", value)
end

function LOCheight(value, params)
	return _EngineFuncs[357](MAN_LOCA, "MAN_LOCA_GetHeight", value, params)
end

function LOCkeyboard()
	return _EngineFuncs[357](MAN_LOCA, "MAN_LOCA_GetKeyboardType")
end

function LOCalternativeHeight(value)
	return _EngineFuncs[357](MAN_LOCA, "MAN_LOCA_GetAlternativeHeight", value)
end

function LOCrelativeScale()
	return _EngineFuncs[357](MAN_LOCA, "MAN_LOCA_GetRelativeScale")
end

function LOC_CleanCache()
	CacheLoc = {}
end

function AILIB_OnLanguageChange()
	CacheLoc = {}
end

STACK_BEFORE = 0
STACK_AFTER = 1

function OVERRIDE_FUNCTION(_oldFunc, _newFunc, _bStack)
	local envTable = getfenv(0)

	for k, v in pairs(envTable) do
		if type(v) == "function" and v == _oldFunc then
			local newFunc = _newFunc

			if _bStack == STACK_AFTER then
				function newFunc(...)
					_oldFunc(...)
					_newFunc(...)
				end
			elseif _bStack == STACK_BEFORE then
				function newFunc(...)
					_newFunc(...)
					_oldFunc(...)
				end
			end

			envTable[k] = newFunc
		end
	end
end

LIB_InitFunc = {}
LIB_PreloadFunc = {}
LIB_UpdateFunc = {}
LIB_UpdatePostMotionFunc = {}
LIB_UpdateDisplayFunc = {}

function LIB_AddFuncToList(list, func, prio)
	prio = prio or 0

	for i, funcStruct in ipairs(list) do
		if funcStruct.Prio <= prio then
			table.insert(list, i, {
				Func = func,
				Prio = prio
			})

			return
		end
	end

	table.insert(list, {
		Func = func,
		Prio = prio
	})
end

function LIB_ExecuteFuncList(list, ...)
	for _, funcStruct in ipairs(list) do
		funcStruct.Func(...)
	end
end

function LIB_AddToInit(func, prio)
	LIB_AddFuncToList(LIB_InitFunc, func, prio)
end

function LIB_AddToPreload(func, prio)
	LIB_AddFuncToList(LIB_PreloadFunc, func, prio)
end

function LIB_AddToUpdate(func, prio)
	LIB_AddFuncToList(LIB_UpdateFunc, func, prio)
end

function LIB_AddToUpdatePostMotion(func, prio)
	LIB_AddFuncToList(LIB_UpdatePostMotionFunc, func, prio)
end

function LIB_AddToUpdateDisplay(func, prio)
	LIB_AddFuncToList(LIB_UpdateDisplayFunc, func, prio)
end

function LIB_Init()
	LIB_ExecuteFuncList(LIB_InitFunc)
end

function LIB_Preload(object, onlyPreload)
	LIB_ExecuteFuncList(LIB_PreloadFunc, object, onlyPreload)
end

function LIB_Update()
	LIB_ExecuteFuncList(LIB_UpdateFunc)
end

function LIB_UpdatePostMotion()
	LIB_ExecuteFuncList(LIB_UpdatePostMotionFunc)
end

function LIB_UpdateDisplay()
	LIB_ExecuteFuncList(LIB_UpdateDisplayFunc)
end

function PreloadAIFromWorld(object, onlyPreload)
	this = object
	local result, errorMsg = pcall(function ()
		if PreloadAI then
			PreloadAI(object, onlyPreload)
		end

		LIB_Preload(object, onlyPreload)
	end)

	_EngineFuncs[356](object.World, "WORLD_AI_OnPreloadCalled", _CScript.S03770792633994897650922102349857039842514(), MediasToPreload)

	if not result then
		_EngineFuncs[351](errorMsg)
	end
end

function SetObjectGMAT(mat)
	if this.SceneMediaIndex then
		_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, this.Object, mat)
		_FFILocalFuncs[100](this.SceneMediaIndex)
	end
end

function RecOmputeHIE()
	if this.SceneMediaIndex then
		_FFILocalFuncs[100](this.SceneMediaIndex)
	end
end

function PrepareDamageForNet(damage)
	damage.DamagesDetail = nil

	return damage
end

function PID_GetRealPlayerIDFromPeer(peer)
	return _EngineFuncs[357](MAN_PLAYER_SLOT, "GetRealPlayerSlotByPeer", peer)
end

function PID_IsBot(pid)
	return _EngineFuncs[357](MAN_PLAYER_SLOT, "IsBot", pid)
end

function PID_GetPlayersIDFromPeer(peer)
	return _EngineFuncs[357](MAN_PLAYER_SLOT, "GetPlayersSlotByPeer", peer)
end

function PID_GetRealLocalPlayerID()
	local localPeer = _CScript.S06470345929670131697729902349857039842()

	if localPeer >= 0 then
		return PID_GetRealPlayerIDFromPeer(localPeer)
	end
end

function PID_IsRealLocalPlayer(pid)
	return pid == PID_GetRealLocalPlayerID()
end

function PID_IsMaster(pid)
	return PID_GetPeerMaster(pid) == _CScript.S06470345929670131697729902349857039842()
end

function PID_GetPeerMaster(pid)
	return _EngineFuncs[357](MAN_PLAYER_SLOT, "GetPeerMasterFromSlot", pid)
end

function PID_GetProfileID(pid)
	local master = PID_GetPeerMaster(pid)

	return master and _CScript.S0651046522142578137930410234985703984251(master) or -pid
end

function PID_GetPlayerIDFromSlot(slotID)
	return slotID
end

function PID_GetPlayerSlot(pid)
	return pid
end

function PID_GetLua(pid)
	return _EngineFuncs[357](MAN_VAR, "PID_GetLua", pid)
end

function PID_GetNetID(pid)
	return _EngineFuncs[357](MAN_VAR, "PID_GetNetID", pid)
end

function PID_SetLua(pid, lua)
	_EngineFuncs[359](MAN_VAR, "PID_SetLua", pid, lua)
end

function LUA_GetNetID(lua)
	return _EngineFuncs[352](lua, 2)
end

function LUA_GetMotionID(lua)
	return _EngineFuncs[352](lua, 3)
end

function LUA_GetSceneMediaIndex(lua)
	return _EngineFuncs[352](lua, 4)
end

function LUA_GetPlayerID(playerLua)
	return _EngineFuncs[352](playerLua, 24)
end

function PID_GetMasterPlayersMatrix()
	return _EngineFuncs[352](this.World or WORLDIA, 47)
end

function PID_GetAllPlayersMatrix()
	return _EngineFuncs[352](this.World or WORLDIA, 46)
end

function PID_GetMatrix(pid)
	return _EngineFuncs[352](PID_GetLua(pid), 25)
end

function MEDIA_CreateWithCallback(path, callback, params)
	EventFinishedCallback = EventFinishedCallback or {}
	local loadingMedia = _CScript.S04260337395015127791801002349857(path)

	if _CScript.S0427097092706268675145110234985703984251(loadingMedia) then
		_EngineFuncs[347]("[M_CWCb] CallBack Immediatly media ", loadingMedia, " already loaded")
		callback(loadingMedia, params)
	else
		EventFinishedCallback[loadingMedia] = function ()
			callback(loadingMedia, params)
		end

		_EngineFuncs[347]("[M_CWCb] Register", EventFinishedCallback, loadingMedia)
	end

	return loadingMedia
end

function EventFinishedHook()
	if EventFinishedLoaded ~= nil then
		local saveEventFinishedLoaded = EventFinishedLoaded

		function EventFinishedLoaded(media)
			if EventFinishedCallback[media] then
				_EngineFuncs[347]("[M_CWCb] CallBack", media)
				EventFinishedCallback[media]()

				EventFinishedCallback[media] = nil
			end

			saveEventFinishedLoaded(media)
		end

		return
	end

	function EventFinishedLoaded(media)
		if EventFinishedCallback[media] then
			_EngineFuncs[347]("[M_CWCb] CallBack", media)
			EventFinishedCallback[media]()

			EventFinishedCallback[media] = nil
		end
	end

	_CScript.S03730854952188765102864402349857039842514632()
end

AtFirst("MEDIA_CreateWithCallback", EventFinishedHook)
