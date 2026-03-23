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

local CallBacks = {}

function InstanciateTemplate(world, NetName, template, matrix, OverrideParameters, CallbackFunction)
	local params = OverrideParameters ~= nil and DeepCopy(OverrideParameters) or {}
	params.NetName = NetName
	params.Matrix = matrix
	local sceneId = _EngineFuncs[359](world, "InstanciateTemplate", template, params, {
		Function = "InstanciateCallBack",
		LUA = _CScript.S03770792633994897650922102349857039842514()
	})
	CallBacks[sceneId] = CallbackFunction

	return sceneId
end

function InstanciateCallBack(sceneId, lua)
	if CallBacks[sceneId] then
		_G[CallBacks[sceneId]](sceneId, lua)

		CallBacks[sceneId] = nil
	end
end

function PreloadTemplate(parentObject, template, templateParams, callbackOnLoad, callbackOnReplicaLoad)
	local preloadData = {
		ParentSceneId = parentObject.SceneId,
		CallbackLua = _CScript.S03770792633994897650922102349857039842514(),
		CallbackOnLoad = RegisterCallback(callbackOnLoad),
		CallbackOnReplicaLoad = RegisterCallback(callbackOnReplicaLoad),
		TemplateName = template,
		Params = templateParams
	}

	return _EngineFuncs[359](parentObject.World, "WORLD_AI_PreloadTemplate", preloadData)
end

function ManagerPreloadTemplate(world, managerNetName, template, templateParams, callbackOnLoad, callbackOnReplicaLoad)
	local preloadData = {
		ManagerNetName = managerNetName,
		CallbackLua = _CScript.S03770792633994897650922102349857039842514(),
		CallbackOnLoad = RegisterCallback(callbackOnLoad),
		CallbackOnReplicaLoad = RegisterCallback(callbackOnReplicaLoad),
		TemplateName = template,
		Params = templateParams
	}

	return _EngineFuncs[359](world, "WORLD_AI_PreloadTemplate", preloadData)
end

function InstanciateTemplateNet(world, templateId, matrix, delayReplication)
	return _EngineFuncs[359](world, "InstanciateTemplateNet", templateId, matrix, delayReplication)
end

function ReplicateTemplateNet(world, sceneId)
	_EngineFuncs[359](world, "ReplicateTemplateNet", sceneId)
end
