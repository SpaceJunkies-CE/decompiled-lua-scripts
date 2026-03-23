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
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_HUD_DIALOGBOX.LUA")

MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_HUD = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_HUD.LUA")
ManDialogBoxes = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")

function PreloadAI(object)
	return MediasToPreload
end

IntelIdx = nil
IsShown = false
IsCompleted = false

function Show()
	if not IsShown then
		IsShown = true

		if this.DelayBeforeDisplayObjective then
			TimeToDisplayObjective = _CScript.S09231836102136961342571202349857039() + this.DelayBeforeDisplayObjective
		end

		_EngineFuncs[356](MAN_HUD, "SetScoreToReach", this.ScoreToReach)
		_EngineFuncs[356](MAN_HUD, "SetShowCentralScore", true)
		_EngineFuncs[377](100, "UpdateAI")
	end
end

function Hide()
	if IsShown then
		IsShown = false
		local currentScore = _EngineFuncs[357](MAN_PLAYER_INFO, "GetScore", _CScript.S06470345929670131697729902349857039842())
		IntelIdx = nil

		_EngineFuncs[356](MAN_HUD, "SetShowCentralScore", false, true)
		_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "UpdateAI")
	end
end

function InitAI(object)
	this = object
	this.ScoreToReach = this.ScoreToReach or 1000
	this.ShownByDefault = this.ShownByDefault

	AddInput("Show", Show)
	AddInput("Hide", Hide)
	AddInput("ResetScore", ResetScore)
	AddOutput("OnScoreReached")

	if this.ShownByDefault then
		Show()
	end

	OnLuaEnd(function ()
		if IntelIdx then
			IntelIdx = nil
		end
	end)
end

function ResetScore()
	_EngineFuncs[356](MAN_HUD, "ResetScores")
	_EngineFuncs[356](MAN_PLAYER_INFO, "ResetScore", _CScript.S06470345929670131697729902349857039842())
end

function GetText(currentScore)
	return "" .. math.min(currentScore, this.ScoreToReach) .. " / " .. this.ScoreToReach
end

function StartDialogBox()
	local ptsText = "##CFF0" .. LOCfloat(this.ScoreToReach)
	local staticTextStruct = {
		Class = "TypeText",
		Text = LOC("TUTO_REACHSCORESHORT", ptsText, "##cc  ")
	}

	if not DisplayDialogBoxID then
		DisplayDialogBoxID = CreateNewHUDDialogBox(Vector4(50, 50, -100), 10, nil, true)
		DisplayStaticTextID = AddHUDDialogBoxElement(staticTextStruct, DisplayDialogBoxID)
	else
		ChangeHUDDialogBoxElementStruct(DisplayStaticTextID, staticTextStruct)
	end

	PlayAppearHUDDialogBoxElement(DisplayStaticTextID, "Play_UI_Tuto_MessageGen")
end

function DisplayObjective()
	if TimeToDisplayObjective and _CScript.S09231836102136961342571202349857039() < TimeToDisplayObjective then
		TimeToDisplayObjective = nil

		StartDialogBox()

		TimeOn = 0
	end

	if TimeOn then
		TimeOn = TimeOn + TIME_GetAI_DT() * 1000

		if TimeOn < this.DurationDisplayObjective then
			UpdateHUDDialogBox()
		else
			RemoveHUDDialogBox(DisplayDialogBoxID)

			DisplayDialogBoxID = nil
			TimeOn = nil
		end
	end
end

function UpdateAI()
	local currentScore = _EngineFuncs[357](MAN_PLAYER_INFO, "GetScore", _CScript.S06470345929670131697729902349857039842())

	DisplayObjective()

	if not IsCompleted and this.ScoreToReach <= currentScore then
		CallOutput("OnScoreReached")

		IsCompleted = true
	end

	if IntelIdx then
		-- Nothing
	end
end
