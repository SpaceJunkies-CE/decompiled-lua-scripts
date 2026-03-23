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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\LIB_FILE.LUA")
dofile(".\\LUA\\WORLD_AI_TEMPLATES.LUA")
dofile(".\\LUA\\EDITOR\\EDITOR_MAIN.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_KBD_SCANCODES.LUA")

RenderLoop = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP.LUA")
CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
DEBUGMENU = _CScript.S04260337395015127791801002349857(".\\LUA\\LIB_UI.LUA")
CROSSHAIR = _CScript.S04260337395015127791801002349857(".\\DATA\\ASSETS\\UI\\GravityGun_Crosshairs.png")
BOTHANDLER = {
	_CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\BOTS\\BOT_L0[0].LUA"),
	_CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\BOTS\\BOT_L0[1].LUA"),
	_CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\BOTS\\BOT_L0[2].LUA"),
	_CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\BOTS\\BOT_L0[3].LUA"),
	_CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\BOTS\\BOT_L0[4].LUA"),
	_CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\BOTS\\BOT_L0[5].LUA"),
	_CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\BOTS\\BOT_L0[6].LUA")
}
BOTSLUA = {}
InInc = 1

function ResetMapLoaded()
	for idx, value in pairs(BOTSLUA) do
		_EngineFuncs[357](BOTSLUA[idx].LuaH, "ENable", false)
	end

	BOTSLUA = {}
	InInc = 1
	MustResetInputChannel = 100

	_CScript.S00340581982048794080686002349(BOT_INFONAV)
end

_EngineFuncs[377](201, "ResetMapLoaded")

function KEYB_FR_TO_CURRENT(Key)
	local ScanCode = fr_key_to_scancode(Key)

	if ScanCode then
		return _CScript.S0352095553136772174657270234985703984251463(ScanCode)
	end
end

local BOT_DebugOverrideMainPlayer = false
local MainAI3C = 0

function TAKE_CONTROL_AI3C_MOUSEKYEBOARD(BOTSTRUCT)
	local AI_MAIN = BOTSTRUCT.LuaH
	local I3C_L = BOTSTRUCT.AI3C
	local INPTC = BOTSTRUCT.inC
	local LPAD = Vector2()
	local RPAD = Vector2()
	local LTRIGGER = 0
	local RTRIGGER = 0
	local PADBUTTONS = 0

	_EngineFuncs[359](AI_MAIN, "INPUT_SetVirtualChannel", INPTC)
	_EngineFuncs[359](CameraLua, "INPUT_SetVirtualChannel", INPTC)

	local Me = _FFILocalFuncs[237](true)
	local MeCT = Vector2((Me.x + Me.z) / 2, (Me.y + Me.w) / 2)
	local MeOR = Vector2(Me.x, Me.y)
	local MousePos = _CScript.S032701386051548334330205023498570398425146()
	local MouseSensibility = 2
	PreviousMousePos = PreviousMousePos or Vector2(0, 0)
	MouseAngles = MouseAngles or Vector2(0, 0)
	local PMX = MouseAngles.x
	MouseAngles.x = MouseAngles.x + (PreviousMousePos.x - MousePos.x) * 0.0008 * MouseSensibility
	MouseAngles.y = MouseAngles.y + (PreviousMousePos.y - MousePos.y) * 0.001 * MouseSensibility

	_CScript.S03460100091501487927842002349857039842514(false)

	local MoveMouse = false
	MousePos = MeCT

	_CScript.S035816419014599694492474023498570398425(MousePos.x, MousePos.y)

	PreviousMousePos = _CScript.S032701386051548334330205023498570398425146()
	MouseAngles.y = math.max(math.min(MouseAngles.y, 1.25663708), -1.25663708)
	local HelmetMatrix = Matrix()

	_FFILocalFuncs[153](HelmetMatrix, "I", MouseAngles.y)
	_FFILocalFuncs[153](HelmetMatrix, "Y", MouseAngles.x)
	_CScript.S0969083559684002259260970234985703984251(INPTC, HelmetMatrix, 1, true, true)

	local CamMat = _EngineFuncs[352](CameraLua, 0)

	if CamMat then
		CamMat = CamMat.HeadtoCameraMat * CamMat.CameraMat
		Pos3D = CamMat.T + CamMat.K * -1000
		Pos3D.w = 2

		Draw2DSprite_CAMERASPACE(Pos3D, CROSSHAIR, Vector4(1, 1, 1, 1), false)
	end

	_CScript.S04030343374357280107299802349857039(HelmetMatrix)
	_FFILocalFuncs[153](HelmetMatrix, "I", MouseAngles.y * 0.8)
	_FFILocalFuncs[153](HelmetMatrix, "Y", MouseAngles.x)
	_CScript.S097112066741038544753566023498570398425146325278(INPTC, HelmetMatrix)

	if bit.band(_CScript.S0328020060307448756251610234985703984251(), 1) ~= 0 then
		RTRIGGER = 255
	end

	if bit.band(_CScript.S0328020060307448756251610234985703984251(), 2) ~= 0 then
		LTRIGGER = 255
	end

	if KEYB_FR_TO_CURRENT(111) then
		PADBUTTONS = PADBUTTONS + 1
	end

	if KEYB_FR_TO_CURRENT(37) then
		PADBUTTONS = PADBUTTONS + 4
	end

	if KEYB_FR_TO_CURRENT(38) then
		PADBUTTONS = PADBUTTONS + 1
	end

	if KEYB_FR_TO_CURRENT(39) then
		PADBUTTONS = PADBUTTONS + 8
	end

	if KEYB_FR_TO_CURRENT(40) then
		PADBUTTONS = PADBUTTONS + 2
	end

	local FORCE_BOOST = false

	if KEYB_FR_TO_CURRENT(90) or KEYB_FR_TO_CURRENT(101) then
		RPAD.y = 1
		FORCE_BOOST = true
	end

	if KEYB_FR_TO_CURRENT(83) or KEYB_FR_TO_CURRENT(98) then
		RPAD.y = -1
		FORCE_BOOST = true
	end

	if KEYB_FR_TO_CURRENT(68) or KEYB_FR_TO_CURRENT(99) then
		RPAD.x = 1
		FORCE_BOOST = true
	end

	if KEYB_FR_TO_CURRENT(81) or KEYB_FR_TO_CURRENT(97) then
		RPAD.x = -1
		FORCE_BOOST = true
	end

	if KEYB_FR_TO_CURRENT(65) or KEYB_FR_TO_CURRENT(100) then
		PADBUTTONS = PADBUTTONS + 256
	end

	if KEYB_FR_TO_CURRENT(69) or KEYB_FR_TO_CURRENT(102) then
		PADBUTTONS = PADBUTTONS + 512
	end

	if KEYB_FR_TO_CURRENT(32) or KEYB_FR_TO_CURRENT(107) then
		LPAD.y = 1
	end

	if KEYB_FR_TO_CURRENT(17) or KEYB_FR_TO_CURRENT(13) then
		LPAD.y = -1
	end

	if KEYB_FR_TO_CURRENT(27) then
		PADBUTTONS = PADBUTTONS + 16
	end

	if FORCE_BOOST then
		PADBUTTONS = PADBUTTONS + 64
	end

	_CScript.S0970040077785462954694490234985703984251463(INPTC, LPAD, RPAD, LTRIGGER, RTRIGGER, PADBUTTONS)
	_FFILocalFuncs[81]()
end

function TAKE_CONTROL_AI3C(BOTSTRUCT)
	local BOTHNDLR_IA = BOTSTRUCT.LuaH
	local I3C_L = BOTSTRUCT.AI3C
	local INPUT_C = BOTSTRUCT.inC

	if not BOTHNDLR_IA then
		return
	end

	if not I3C_L then
		return
	end

	if MustResetInputChannel > 0 then
		_EngineFuncs[357](I3C_L, "INPUT_SetVirtualChannel", INPUT_C)
		_EngineFuncs[357](BOTHNDLR_IA, "INPUT_SetVirtualChannel", INPUT_C)

		MustResetInputChannel = MustResetInputChannel - 1
	end

	local LPAD = Vector2()
	local RPAD = Vector2()
	local LTRIGGER = 0
	local RTRIGGER = 0
	local PADBUTTONS = 0
	local VIEWANGLE = _EngineFuncs[352](BOTHNDLR_IA, 11)
	local MOVE_FB, STRAFE_RL, STRAFE_UD, FORCE_BOOST = _EngineFuncs[352](BOTHNDLR_IA, 12)
	local TRIGGER_L, TRIGGER_R, SHOULDER_L, SHOULDER_R = _EngineFuncs[352](BOTHNDLR_IA, 13)
	local HelmetMatrix = Matrix()
	local PadMatrix = Matrix()

	if VIEWANGLE then
		_FFILocalFuncs[153](HelmetMatrix, "I", VIEWANGLE.y)
		_FFILocalFuncs[153](HelmetMatrix, "Y", VIEWANGLE.x)
		_FFILocalFuncs[153](PadMatrix, "I", VIEWANGLE.y * 0.8)
		_FFILocalFuncs[153](PadMatrix, "Y", VIEWANGLE.x)

		if TRIGGER_R > 0 then
			RTRIGGER = 255
		end

		if TRIGGER_L > 0 then
			LTRIGGER = 255
		end

		RPAD.y = 1 + MOVE_FB * 1
		RPAD.x = STRAFE_RL * 1

		if SHOULDER_L > 0 then
			PADBUTTONS = PADBUTTONS + 256
		end

		if SHOULDER_R > 0 then
			PADBUTTONS = PADBUTTONS + 512
		end

		LPAD.y = STRAFE_UD * 0.5

		if FORCE_BOOST then
			PADBUTTONS = PADBUTTONS + 64
		end

		_CScript.S0969083559684002259260970234985703984251(INPUT_C, HelmetMatrix, 1, true, true)

		BOTSTRUCT.ViewMatrix = HelmetMatrix * 1

		_CScript.S097112066741038544753566023498570398425146325278(INPUT_C, PadMatrix)
		_CScript.S0970040077785462954694490234985703984251463(INPUT_C, LPAD, RPAD, RTRIGGER, LTRIGGER, PADBUTTONS)
	end
end

function UPDATE_PRERENDER()
	local NumInfo = _CScript.S002917129185647812613225023498570(BOT_INFONAV)
	local BOTSLUANew = {}
	local BotInf = Vector4()

	for i = 1, NumInfo do
		local HKEY, BotInfX, BotInfY, BotInfZ, Typ, Name, Timer, TeamID = _EngineFuncs[389](BOT_INFONAV, i - 1)
		BotInf.z = BotInfZ
		BotInf.y = BotInfY
		BotInf.x = BotInfX

		if Typ == 9 and Name and _CScript.S0427097092706268675145110234985703984251(Name) and BOTSLUANew[Name] == nil and _EngineFuncs[357](Name, "IsMaster") and (_EngineFuncs[357](Name, "this", "IsBot") or BOT_DebugOverrideMainPlayer) then
			if not _EngineFuncs[357](Name, "this", "IsBot") then
				MainAI3C = Name
			end

			BOTSLUANew[Name] = true
		end
	end

	local NumberOfBots = 0

	for idx, value in pairs(BOTSLUA) do
		if BOTSLUANew[idx] == nil then
			_EngineFuncs[357](BOTSLUA[idx].LuaH, "ENable", false)

			BOTSLUA[idx] = nil
		else
			NumberOfBots = NumberOfBots + 1
		end
	end

	for idx, value in pairs(BOTSLUANew) do
		if BOTSLUA[idx] == nil then
			BOTSLUA[idx] = {
				AI3C = idx,
				LuaH = BOTHANDLER[InInc],
				inC = InInc
			}

			_EngineFuncs[349]("New")

			InInc = InInc + 1

			if InInc > 7 then
				InInc = 1
			end

			NumberOfBots = NumberOfBots + 1

			_EngineFuncs[357](BOTSLUA[idx].LuaH, "ENable", true, BOTSLUA[idx].inC, BOTSLUA[idx].AI3C)

			if not _EngineFuncs[359](BOTSLUA[idx].AI3C, "this", "IsBot") then
				_EngineFuncs[357](CameraLua, "INPUT_SetVirtualChannel", BOTSLUA[idx].inC)
				_EngineFuncs[358](BOTSLUA[idx].AI3C, "IsPadMode", true)
				_EngineFuncs[358](BOTSLUA[idx].AI3C, "NavigateWIthPad", true)
			else
				_EngineFuncs[358](BOTSLUA[idx].AI3C, "IsPadMode", true)
				_EngineFuncs[358](BOTSLUA[idx].AI3C, "NavigateWIthPad", true)
			end
		end
	end

	if NumberOfBots ~= 0 then
		local CamMat = _EngineFuncs[352](CameraLua, 0)

		if not CamMat then
			return
		end

		if not CamMat.IsGameMode and HelmetMatrix then
			_CScript.S0969083559684002259260970234985703984251(1, HelmetMatrix, 0.8, false, false)

			return
		end

		local IdxCam = 0

		for idx, value in pairs(BOTSLUA) do
			if MainAI3C == value.AI3C then
				TAKE_CONTROL_AI3C(value)
			else
				TAKE_CONTROL_AI3C(value)
			end

			_EngineFuncs[353](value.LuaH, 100, false)

			if BotToSpy and IdxCam == BotToSpy then
				_EngineFuncs[353](value.LuaH, 100, true)

				if MainAI3C ~= value.AI3C then
					local MotionBody = _EngineFuncs[359](value.AI3C, "MotionBody")

					if MotionBody then
						_EngineFuncs[358](RenderLoop, "BotSpyMat", value.ViewMatrix * _FFILocalFuncs[78](MotionBody))
					end
				end
			end

			IdxCam = IdxCam + 1
		end
	end
end
