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

dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")

local MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local PlugID, OverriddenParentSceneMediaIndex = nil
local OnPlugChangedCallbacks = {}
local IsDisabled, IsHidden = nil

function PLUG_Preload(object)
	PlugID = this.PlugID
	PlugDbElement = PlugID ~= nil and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Plugs", PlugID) or nil

	if PlugDbElement and PlugDbElement.FbxPath then
		PlugFBX = MEDIA_Preload(PlugDbElement.FbxPath .. "[" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")
	end

	Loading = true
end

function PLUG_Init()
	if NetProxy then
		NetProxy.PlugID = PlugID or 0

		AddCallbackOnNetProxyChange(PLUG_OnPlugID, "PlugID")
	end

	if PlugFBX then
		Loading = false

		PLUG_Reinit()
	end

	OnLuaEnd(function ()
		if PlugFBX then
			_EngineFuncs[296](PlugFBX)
		end
	end)
end

function PLUG_SetOverriddenParentSceneMediaIndex(overriddenParentSceneMediaIndex)
	OverriddenParentSceneMediaIndex = overriddenParentSceneMediaIndex
end

function PLUG_Reinit()
	if this.MasterPeerID == _CScript.S06470345929670131697729902349857039842() and not OverriddenParentSceneMediaIndex then
		_FFILocalFuncs[102](PlugFBX, 0, 1, true)
	end

	for plugIndex = 0, _CScript.S08081604352425379654006602349857039842514(PlugFBX) - 1 do
		local name = _EngineFuncs[271](PlugFBX, plugIndex)

		if string.find(name, "PLUG_") then
			local parentSceneMediaIndex = OverriddenParentSceneMediaIndex or this.SceneMediaIndex
			local indexChar = _EngineFuncs[272](parentSceneMediaIndex, name)

			if indexChar then
				_EngineFuncs[356](this.World, "WORLD_AI_HierarchyCreate", PlugFBX, plugIndex, parentSceneMediaIndex, indexChar, Matrix())
			else
				_EngineFuncs[351](string.format("The plug %s from the FBX %s doesn't exist in the character %s", name, _EngineFuncs[295](PlugFBX), _EngineFuncs[295](parentSceneMediaIndex)))
			end
		end
	end

	Loading = false
end

function GetNextPlugID(currentPlugID, isReversed)
	local dbElementIDs = _EngineFuncs[357](MAN_DATABASES, "GetAllDbElementIDs", "Plugs")

	for k, v in ipairs(dbElementIDs) do
		if currentPlugID == v then
			if isReversed then
				if k == 1 then
					return dbElementIDs[#dbElementIDs]
				end

				return dbElementIDs[k - 1]
			end

			if k == #dbElementIDs then
				return dbElementIDs[1]
			end

			return dbElementIDs[k + 1]
		end
	end

	return dbElementIDs[1]
end

function PLUG_Update()
	if not IsHidden then
		PLUG_Display()
	end
end

function PLUG_Display(displayFunction, displayParams)
	if not Loading then
		if displayFunction then
			displayFunction(PlugFBX, unpack(displayParams))
		else
			AddFBXToScene(PlugFBX)
		end
	end
end

function PLUG_Change()
	if PlugFBX then
		_EngineFuncs[296](PlugFBX)
	end

	PlugFBX = nil

	for k, v in pairs(OnPlugChangedCallbacks) do
		_EngineFuncs[356](k, v, PlugID)
	end

	if not IsDisabled and PlugDbElement and PlugDbElement.FbxPath then
		PlugFBX = _CScript.S04260337395015127791801002349857(PlugDbElement.FbxPath .. "[" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")
		MediaCreateCallBack[PlugFBX] = PLUG_Reinit
	end

	Loading = true
end

function PLUG_OnPlugID()
	PlugID = NetProxy.PlugID ~= 0 and NetProxy.PlugID or nil
	PlugDbElement = PlugID ~= nil and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Plugs", PlugID) or nil

	PLUG_Change()
end

function PLUG_SetPlugID(plugID)
	if plugID ~= PlugID then
		PlugID = plugID
		PlugDbElement = PlugID ~= nil and _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Plugs", PlugID) or nil

		PLUG_Change()

		if NetProxy then
			NetProxy.PlugID = plugID or 0
		end
	end
end

function PLUG_GetPlugID()
	return PlugID
end

function PLUG_SetIsDisabled(isDisabled)
	if IsDisabled ~= isDisabled then
		IsDisabled = isDisabled

		PLUG_Change()
	end
end

function PLUG_SetIsHidden(isHidden)
	if IsHidden ~= isHidden then
		IsHidden = isHidden
	end
end

function RegisterOnPlugChangedCallback(luaMediaIndex, functionName)
	OnPlugChangedCallbacks[luaMediaIndex] = functionName
end

function UnRegisterOnPlugChangedCallback(luaMediaIndex)
	OnPlugChangedCallbacks[luaMediaIndex] = nil
end

LIB_AddToInit(PLUG_Init)
LIB_AddToPreload(PLUG_Preload)
LIB_AddToUpdate(PLUG_Update)
