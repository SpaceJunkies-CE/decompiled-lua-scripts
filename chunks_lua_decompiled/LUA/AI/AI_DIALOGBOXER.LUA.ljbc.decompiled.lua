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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\AI\\LIB_PROMPT_MESSAGE.LUA")

function PreloadAI(object)
	ManDialogBoxes = MEDIA_Preload(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")

	return MediasToPreload
end

function InitAI(object)
	this = object
	this.MessageRank = this.MessageRank or 1
	this.DisplayDuration = this.DisplayDuration or 2

	if this.WaitNoMainMenu == nil then
		this.WaitNoMainMenu = true
	end

	AddInput("On", OnOn)
	AddThisPropertyFloat("MessageRank", Vector4(1, #this.MessageList, 1))
	AddThisPropertyFloat("DisplayDuration", Vector4(0, 10, 0.5))
end

function End()
	if PromptMessage then
		DestroyPromptMessage(PromptMessage)

		PromptMessage = nil
	end
end

function OnOn()
	_EngineFuncs[377](100, "UpdateAI")

	WaitNoMainMenu = this.WaitNoMainMenu

	if not WaitNoMainMenu then
		StartDialogBox()
	end
end

function StartDialogBox()
	DestroyPromptMessage(PromptMessage)

	PromptMessage = CreatePromptMessage(this.MessageList[this.MessageRank], 10)
	TimeOn = 0
end

function UpdateAI()
	if WaitNoMainMenu then
		if _EngineFuncs[357](ManDialogBoxes, "MDB_MainMenuOpened") then
			return
		end

		WaitNoMainMenu = false

		StartDialogBox()
	end

	DisplayPromptMessages()

	TimeOn = TimeOn + TIME_GetAI_DT()

	if this.DisplayDuration < TimeOn then
		DestroyPromptMessage(PromptMessage)

		PromptMessage = nil

		_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "UpdateAI")
	end
end

function DrawEditor()
	local mat = _FFILocalFuncs[99](this.EditorMediaIndex)
	EditPos = mat.T:Clone()
	EditPos.w = 1
	local cam = _EngineFuncs[352](this.World, 10)
	local dist = (cam.T - EditPos):Norm()
	EditPos.w = math.max(0.5, 1000 / dist)

	Draw2DText(EditPos + Vector4(0, 0, this.Height or 0), this.MessageList[this.MessageRank], Vector4(1, 1, 1, 1), false, Vector4(0))
end
