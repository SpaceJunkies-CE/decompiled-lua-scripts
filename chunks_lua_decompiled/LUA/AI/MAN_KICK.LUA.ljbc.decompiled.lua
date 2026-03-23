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
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_PROMPT_MESSAGE.LUA")

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MANDB = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
this = {}

function PreloadAI(object)
	return MediasToPreload
end

local function LogOutD(format, ...)
	_EngineFuncs[345](1, string.format("##C039[MAN_KICK]##CC " .. format, ...))
end

function InitAI()
	this = {}
	IsSpectator = _CScript.S06701413753424859944311602349857039()
	IsDev = false
	Delay = 1000000
	NbPlayer = 1

	_EngineFuncs[377](201, "OnMapLoaded")

	if not IsDev and not IsSpectator then
		_EngineFuncs[377](100, "UpdateAI", 1)
	end

	_EngineFuncs[164](OnChangeNbPlayer)
	_EngineFuncs[166](OnChangeNbPlayer)
	_EngineFuncs[170](OnChangeNbPlayer)
	_EngineFuncs[169](OnChangeNbPlayer)
end

function OnChangeNbPlayer()
	NbPlayer = _CScript.S06480850196831883486609502349857039()

	if IsLobby then
		CheckLobbyKick()
	end
end

function CheckLobbyKick()
	if not TimeToKick then
		if NbPlayer > 1 then
			TimeToKick = _CScript.S09231836102136961342571202349857039() + Delay
		end
	elseif NbPlayer <= 1 then
		DestroyDialog()

		TimeToKick = nil
	end
end

function IsInputTouched()
	return INPUT_IsVR() and _CScript.S09811270394213574386121902349857039() or INPUT_IsInputTouched()
end

function OnLoadWorld(parameters, worldName)
	TimeToKick = nil
	IsLobby = nil

	DestroyDialog()
end

function OnMapLoaded(sessionID)
	IsLobby = _EngineFuncs[357](MENUWORLD, "IsCurrentWorldLobby")
	local gameInfo = _EngineFuncs[357](MAN_GAME, "GetGameParams")
	IsMulti = gameInfo and gameInfo.IsMultiMatch or false

	if IsLobby then
		Delay = 120000

		CheckLobbyKick()
	elseif IsMulti then
		Delay = 60000
		TimeToKick = _CScript.S09231836102136961342571202349857039() + Delay
	else
		TimeToKick = nil
	end
end

function DestroyDialog()
	if PromptMessage then
		DestroyPromptMessage(PromptMessage)

		PromptMessage = nil
	end
end

function OnPromptEnd()
	LogOutD("Back to title")
	_EngineFuncs[356](MAN_GAME, "BackToTitle")

	TimeToKick = nil
end

function UpdateAI()
	if _CScript.S06961755759766206358600902349857() then
		return
	end

	if IsInputTouched() or IsLobby and _CScript.S0669040634696738904303960234985703984251() then
		DestroyDialog()

		if TimeToKick then
			TimeToKick = _CScript.S09231836102136961342571202349857039() + Delay
		end
	end

	if TimeToKick and TimeToKick < _CScript.S09231836102136961342571202349857039() then
		local val = 10000 - (_CScript.S09231836102136961342571202349857039() - TimeToKick)

		if val > 0 and not PromptMessage then
			PromptMessage = CreatePromptMessage("AUTOKICKAFK_IN", 251, 10000, OnPromptEnd, true)
		end

		DisplayPromptMessages()
	end
end
