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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_HUD_DIALOGBOX.LUA")

MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
FirstWaveLua = nil
StartWaveLua = nil
ShootWavesList = {}
SelectedWaveIndex = nil
IsChallengeStarted = false
InitPlayerMatrix = nil
DisplayDialogBoxID = nil

function PreloadAI(object)
	return MediasToPreload
end

function OnPlayerEnterWave(lua)
	return
end

function OnFirstWaveLinked(lua)
	_EngineFuncs[356](lua, "SetOnPlayerEnterCallback", _CScript.S03770792633994897650922102349857039842514(), "OnPlayerEnterWave")

	FirstWaveLua = lua
end

function OnStartWaveLinked(lua)
	_EngineFuncs[356](lua, "SetOnPlayerEnterCallback", _CScript.S03770792633994897650922102349857039842514(), "OnPlayerEnterWave")

	StartWaveLua = lua
end

function OnStartChallenge()
	local startWaveLua = StartWaveLua or FirstWaveLua
	local startWaveIndex = nil

	for k, v in ipairs(ShootWavesList) do
		if v.Lua == startWaveLua then
			startWaveIndex = k

			break
		end
	end

	SelectWaveIndex(startWaveIndex)

	IsChallengeStarted = true
end

function InitAI(object)
	this = object

	AddInput("FirstWave", OnFirstWaveLinked, "reference")
	AddInput("StartChallenge", OnStartChallenge)

	this.MotionID = _EngineFuncs[178](this.Matrix, false)

	LIB_Init()
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](195, "OnGameFinished")
	ShowStartDialogBox()
	OnLuaEnd(function ()
		_CScript.S0519022455702650213672750234985703984(this.MotionID)
	end)
end

function ShowStartDialogBox()
	local gamemodeInfos = _EngineFuncs[357](MAN_GAME, "GetGameParams")
	local ptsText = "##CFF0" .. LOCfloat(gamemodeInfos.TutoScoreToBeat)
	local text = LOC("TUTO_BootCampInstruction", ptsText, "##CC")
	DisplayDialogBoxID = CreateNewHUDDialogBox(Vector4(50, 50, -150), 10, nil, true)
	local staticTextStruct = {
		Class = "TypeText",
		Text = text
	}
	local displayStaticTextID = AddHUDDialogBoxElement(staticTextStruct, DisplayDialogBoxID)

	PlayAppearHUDDialogBoxElement(displayStaticTextID)

	DelayDialog = 0
end

function HideStartDialogBox()
	RemoveHUDDialogBox(DisplayDialogBoxID)

	DelayDialog = nil
end

function OnMapLoaded()
	local nextWaveLua = FirstWaveLua

	while nextWaveLua do
		table.insert(ShootWavesList, {
			Lua = nextWaveLua
		})
		_EngineFuncs[356](nextWaveLua, "Hide")

		nextWaveLua = _EngineFuncs[357](nextWaveLua, "GetNextWaveLua")
	end
end

function OnGameFinished()
	SelectWaveIndex(nil)
end

function UpdateAI()
	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	LIB_Update()

	if DisplayDialogBoxID and DelayDialog then
		DelayDialog = DelayDialog + CurrentDT

		if this.DialogDelay < DelayDialog then
			HideStartDialogBox()
		end
	end
end

function DrawEditor()
	return
end

function OnWaveDeath()
	local nextWaveIndex = nil

	if SelectedWaveIndex < #ShootWavesList then
		nextWaveIndex = SelectedWaveIndex + 1
	end

	SelectWaveIndex(nextWaveIndex)
end

function SelectWaveIndex(waveIndex)
	if SelectedWaveIndex ~= waveIndex then
		if SelectedWaveIndex then
			local wave = ShootWavesList[SelectedWaveIndex]

			UnregisterDeathCB(wave.Lua)
			_EngineFuncs[356](wave.Lua, "Hide")
		end

		if waveIndex then
			local wave = ShootWavesList[waveIndex]

			RegisterDeathCB(wave.Lua, "OnWaveDeath")
			_EngineFuncs[356](wave.Lua, "Show")
		end

		SelectedWaveIndex = waveIndex
	end
end
