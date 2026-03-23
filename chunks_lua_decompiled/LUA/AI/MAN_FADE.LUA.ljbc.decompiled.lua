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

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
local LastValue = 0
local Counter = 0
local ActiveRequestNumber = 0
local Requests = {}
local OrderedRequests = {}
local StopFromManager = false
local RemoveWorldDestructionTimer = nil
local ScreenColor = Vector4(0, 0, 0, 0)
local LastScreenColor = Vector4(0, 0, 0, 0)

function InitAI()
	_EngineFuncs[377](100, "UpdateMAN")
	_EngineFuncs[377](202, "OnLocalPlayerSpawned")
	_EngineFuncs[377](263, "OnBeforeWorldDestroy")
end

function UpdateMAN()
	if RemoveWorldDestructionTimer then
		RemoveWorldDestructionTimer = RemoveWorldDestructionTimer - 1

		if RemoveWorldDestructionTimer <= 0 then
			StopFade("WORLD_DESTRUCTION")

			RemoveWorldDestructionTimer = nil
		end
	end

	UpdateFade()
end

function OnLocalPlayerSpawned(isRespawn)
	if not isRespawn then
		RemoveWorldDestructionTimer = 3
	end
end

function OnBeforeWorldDestroy()
	SetFadeToBlack(1, "WORLD_DESTRUCTION")
end

function UpdateFade()
	local requestToEnd = {}
	local nextValue = nil
	local camProxy = _EngineFuncs[352](CAMERALUA, 0)
	IsEditorMode = camProxy == nil or not camProxy.IsGameMode

	if not IsEditorMode then
		for _, request in pairs(OrderedRequests) do
			local requestValue = nil

			if request.Type == 0 then
				requestValue = request.Value
			elseif request.Type == 1 then
				local timeSpent = _CScript.S06610442268839753174928102349857039842() - request.StartTimestamp
				local durationRatio = math.min(math.max(0, timeSpent / request.Length), 1)
				requestValue = _CScript.S026414473385570074520150023498(request.OriginValue, request.Value, durationRatio)
				Requests[request.Reason].AppliedValue = requestValue

				if request.Length <= timeSpent then
					table.insert(requestToEnd, request)
				end
			end

			if not nextValue then
				nextValue = requestValue
			else
				nextValue = math.max(requestValue, nextValue)
			end
		end
	end

	nextValue = nextValue or 0

	if nextValue ~= LastValue or ScreenColor ~= LastScreenColor then
		finalColor = Vector4(ScreenColor.x * ScreenColor.w * (1 - nextValue), ScreenColor.y * ScreenColor.w * (1 - nextValue), ScreenColor.z * ScreenColor.w * (1 - nextValue), math.max(ScreenColor.w, nextValue))

		_EngineFuncs[356](GraphicLists, "SetGlobalFadeColor", finalColor)

		LastValue = nextValue
		LastScreenColor = ScreenColor
	end

	for _, request in pairs(requestToEnd) do
		if request.Value == 0 then
			StopFade(request.Reason)
		else
			SetFadeToBlack(request.Value, request.Reason)
		end
	end
end

local function StopFadeFromManager(reason)
	StopFromManager = true

	StopFade(reason)

	StopFromManager = false
end

function SetFadeToBlack(value, reason)
	reason = reason or "DEFAULT"

	StopFadeFromManager(reason)
	_EngineFuncs[345](1, "[FADE] SetFadeToBlack", reason, value)

	Requests[reason] = {
		Type = 0,
		Id = Counter,
		Reason = reason,
		StartTimestamp = _CScript.S06610442268839753174928102349857039842(),
		Value = value,
		Reason = reason
	}
	Counter = Counter + 1
	ActiveRequestNumber = ActiveRequestNumber + 1

	BuildOrderedRequestList()
	UpdateFade()
end

function FadeTo(newValue, timeToGo, reason, fadeCallback, callbackLUA)
	reason = reason or "DEFAULT"
	local originValue = LastValue or 0

	if Requests[reason] then
		originValue = Requests[reason].AppliedValue or Requests[reason].Value or originValue
	end

	StopFadeFromManager(reason)
	_EngineFuncs[345](1, "[FADE] FadeTo", reason, newValue, " in ", timeToGo)

	Requests[reason] = {
		Type = 1,
		Id = Counter,
		Reason = reason,
		StartTimestamp = _CScript.S06610442268839753174928102349857039842(),
		Length = timeToGo,
		OriginValue = originValue,
		Value = newValue,
		Reason = reason,
		CallbackFunction = fadeCallback,
		CallbackLUA = callbackLUA
	}
	Counter = Counter + 1
	ActiveRequestNumber = ActiveRequestNumber + 1

	BuildOrderedRequestList()
	UpdateFade()
end

function StopFade(reason)
	reason = reason or "DEFAULT"
	local request = Requests[reason]

	if request then
		_EngineFuncs[345](1, "[FADE] StopFade ", reason)

		if request.Type == 1 and request.CallbackFunction and request.CallbackLUA then
			_EngineFuncs[356](request.CallbackLUA, request.CallbackFunction)
		end

		Requests[reason] = nil

		BuildOrderedRequestList()

		if not StopFromManager then
			UpdateFade()
		end

		ActiveRequestNumber = ActiveRequestNumber - 1

		if ActiveRequestNumber == 0 then
			LastValue = nil
		end
	end
end

local function RequestSortingFunction(a, b)
	if a.StartTimestamp ~= b.StartTimestamp then
		return a.StartTimestamp < b.StartTimestamp
	else
		return a.Id < b.Id
	end
end

function BuildOrderedRequestList()
	OrderedRequests = {}

	for _, request in pairs(Requests) do
		table.insert(OrderedRequests, request)
	end

	table.sort(OrderedRequests, RequestSortingFunction)
end

function LogOutRequestList()
	_EngineFuncs[349]("------------- FADE LISTS -------------")

	for id, request in pairs(Requests) do
		_EngineFuncs[349]("FADE(", id, "): ", request)
	end

	_EngineFuncs[349]("----------- FADE LISTS END -----------")
end

function SetScreenColor(color)
	_EngineFuncs[349](_CScript.S09231836102136961342571202349857039(), "ScreenColor = ", color)

	ScreenColor = color
end

function ResetScreenColor()
	_EngineFuncs[349](_CScript.S09231836102136961342571202349857039(), "Reset ScreenColor = ", Vector4(0, 0, 0, 0))

	ScreenColor = Vector4(0, 0, 0, 0)
end
