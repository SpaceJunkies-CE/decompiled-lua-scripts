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

dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")

MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
MAN_FADE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FADE.LUA")

function InitAI(object)
	this = object
	this.Matrix = GetReorientedMatrix(this.Matrix)
	this.BindDuration = this.BindDuration or 0

	AddInput("TeleportToMe", FadeToBlack)
	AddInput("WhatToTeleport", SetWhat, "reference")
	AddThisPropertyFloat("BindDuration", Vector4(0, 5, 0.1))

	BindTimer = 0
	_, _, EditorName = string.find(this.TemplateName, "([^/]*)$")

	if this.BindDuration > 0 then
		_EngineFuncs[377](100, "UpdateAI")
	end
end

function SetWhat(obj)
	WhatLua = obj
	WhatMotion = LUA_GetMotionID(WhatLua)

	if not WhatMotion then
		_EngineFuncs[351]("[LD] Object " .. _EngineFuncs[295](WhatLua) .. " don't have motion.")
	end
end

function BindFor(timer)
	if timer > 0 then
		BindTimer = timer

		_EngineFuncs[359](_EngineFuncs[352](this.World, 44), "SetBind", true, "Teleporter")
	end
end

function FadeToBlack()
	if WhatMotion then
		Teleport()
	else
		_EngineFuncs[356](MAN_FADE, "FadeTo", 1, 1000, "AI_TELEPORT", "OnFadeToBlackFinished", _CScript.S03770792633994897650922102349857039842514())
	end
end

function OnFadeToBlackFinished()
	Teleport()
end

function OnFadeBackFinished()
	return
end

function Teleport()
	if WhatMotion then
		_CScript.S060516042476841237119268023498570398(WhatMotion, this.Matrix)
	else
		local roomScale = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "RoomScale")
		local teleport_mat = this.Matrix:Clone()

		if roomScale then
			local player_mat = _FFILocalFuncs[260]()
			player_mat.K.y = 0
			local angle = _FFILocalFuncs[126](player_mat.K, teleport_mat.J)

			_FFILocalFuncs[153](teleport_mat, "J", -angle.y)
		end

		_EngineFuncs[359](_EngineFuncs[352](this.World, 44), "teleportPlayer", teleport_mat)
		BindFor(this.BindDuration)
		_EngineFuncs[356](MAN_FADE, "FadeTo", 0, 1000, "AI_TELEPORT", "OnFadeBackFinished", _CScript.S03770792633994897650922102349857039842514())
	end
end

function Switch(onoff, what)
	if onoff and what then
		_EngineFuncs[359](what, "teleportPlayer", this.Matrix)
	end
end

function UpdateAI()
	if BindTimer > 0 then
		BindTimer = BindTimer - TIME_GetAI_DT()

		if BindTimer <= 0 then
			_EngineFuncs[359](_EngineFuncs[352](this.World, 44), "SetBind", false, "Teleporter")
		end
	end
end

function GetReorientedMatrix(mat)
	local forward = nil

	if math.abs(mat.J.z) > 0.99 then
		forward = -mat.K:Clone()
	else
		forward = -mat.J:Clone()
	end

	local up = Vector4(0, 0, 1)
	local right = (up^forward):Normalize(true)
	forward = (right^up):Normalize(true)

	return Matrix(right, up, forward, mat.T)
end

function DrawEditor()
	local mat = GetReorientedMatrix(_FFILocalFuncs[99](this.EditorMediaIndex))
	EditPos = mat.T:Clone()
	EditPos.w = 1
	local cam = _EngineFuncs[352](this.World, 10)
	local dist = (cam.T - EditPos):Norm()
	EditPos.w = math.max(0.5, 1000 / dist)

	RenderDebugVector(mat.T, -mat.K * 100, Vector4(0, 1, 0, 1))
end
