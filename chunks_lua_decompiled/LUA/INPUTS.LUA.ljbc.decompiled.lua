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
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")

local fr_to_scancode = {
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	14,
	15,
	nil,
	nil,
	nil,
	28,
	nil,
	nil,
	42,
	29,
	56,
	nil,
	58,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	1,
	nil,
	nil,
	nil,
	nil,
	57,
	73,
	81,
	79,
	71,
	57419,
	57416,
	57421,
	57424,
	nil,
	nil,
	nil,
	nil,
	83,
	83,
	nil,
	11,
	2,
	3,
	4,
	5,
	6,
	7,
	8,
	9,
	10,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	16,
	48,
	46,
	32,
	18,
	33,
	34,
	35,
	23,
	36,
	37,
	38,
	39,
	49,
	24,
	25,
	30,
	19,
	31,
	20,
	22,
	47,
	44,
	45,
	21,
	17,
	nil,
	nil,
	nil,
	nil,
	nil,
	82,
	79,
	80,
	81,
	75,
	76,
	77,
	71,
	72,
	73,
	55,
	78,
	nil,
	74,
	83,
	53,
	59,
	60,
	61,
	62,
	63,
	64,
	65,
	66,
	67,
	68,
	87,
	88,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	69,
	70,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	27,
	13,
	50,
	nil,
	51,
	52,
	40,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	43,
	26,
	41,
	53,
	nil,
	nil,
	86
}
local us_to_scancode = {
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	14,
	15,
	nil,
	nil,
	nil,
	28,
	nil,
	nil,
	42,
	29,
	56,
	nil,
	58,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	1,
	nil,
	nil,
	nil,
	nil,
	57,
	73,
	81,
	79,
	71,
	57419,
	57416,
	57421,
	57424,
	nil,
	nil,
	nil,
	nil,
	83,
	83,
	nil,
	11,
	2,
	3,
	4,
	5,
	6,
	7,
	8,
	9,
	10,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	30,
	48,
	46,
	32,
	18,
	33,
	34,
	35,
	23,
	36,
	37,
	38,
	50,
	49,
	24,
	25,
	16,
	19,
	31,
	20,
	22,
	47,
	17,
	45,
	21,
	44,
	nil,
	nil,
	nil,
	nil,
	nil,
	82,
	79,
	80,
	81,
	75,
	76,
	77,
	71,
	72,
	73,
	55,
	78,
	nil,
	74,
	83,
	53,
	59,
	60,
	61,
	62,
	63,
	64,
	65,
	66,
	67,
	68,
	87,
	88,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	69,
	70,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	39,
	13,
	51,
	12,
	52,
	53,
	41,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	43,
	27,
	40,
	nil,
	nil,
	nil,
	86
}

function fr_key_to_scancode(key)
	local res = fr_to_scancode[key]

	if not res then
		_EngineFuncs[351]("No mapping available for this key!")
	end

	return res
end

function us_key_to_scancode(key)
	local res = us_to_scancode[key]

	if not res then
		_EngineFuncs[351]("No mapping available for this key!")
	end

	return res
end

function scancode_to_key(keyboard, _scancode)
	local keytable = keyboard == "fr" and fr_to_scancode or us_to_scancode

	for key, scancode in pairs(keytable) do
		if scancode == _scancode then
			return key
		end
	end

	return nil
end

function key_to_scancode(keyboard, key)
	local keytable = keyboard == "fr" and fr_to_scancode or us_to_scancode

	return keytable[key]
end

InputChannel = 0
local mediaName = _EngineFuncs[295](_CScript.S03770792633994897650922102349857039842514())
local inputChannel = string.match(mediaName, "%[(.*)%]")

if inputChannel then
	InputChannel = tonumber(inputChannel)

	_FFILocalFuncs[171](InputChannel)
end

WORLD_AI = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
Controllers = {}
ControllerEmulatedByPad = false
IsRumbleEnabled = true
IsInputTouched = nil
IsMouseMode = _CScript.S0006146701233222143203790234985703984() == 1 and InputChannel == 0 and not _CScript.S06701413753424859944311602349857039()
IsPadMode = _CScript.S0013047488972423230982910234985703984251() or IsMouseMode or InputChannel ~= 0
IsNoVR = _CScript.S0006146701233222143203790234985703984() == 1

_EngineFuncs[353](-1, 40, IsPadMode)
_EngineFuncs[353](-1, 41, IsMouseMode)

local PreviousMousePos = Vector2()

function INPUT_IsLocalPlayerChannel()
	return InputChannel == 0
end

function EventFinishedLoaded(finished)
	local controller = nil

	if finished == Controllers[1].DefaultModel then
		controller = Controllers[1]
	elseif finished == Controllers[2].DefaultModel then
		controller = Controllers[2]
	end

	if controller then
		for i = 1, _CScript.S08081604352425379654006602349857039842514(controller.DefaultModel) - 1 do
			local objectName = _EngineFuncs[271](controller.DefaultModel, i)
			local dummyName = string.match(objectName, "^dummy:(.*)")
			local editorHidden = string.match(objectName, "^editorHidden:(.*)")

			if dummyName then
				controller.UiPlugs[dummyName] = i
			elseif editorHidden then
				table.insert(controller.EditorHidden, i)
			end
		end
	end
end

local function INPUT_HasBothVRControllers()
	return Controllers[1].Connected and Controllers[2].Connected
end

function CheckShittyGrab(device)
	return device.Type and bit.band(device.Type, bit.bor(8, 4)) ~= 0
end

local function CheckBigController(device)
	return device.Type and bit.band(device.Type, bit.bor(8, 4)) ~= 0
end

local function init_controller_fbx(filename)
	return {
		model = filename
	}
end

local controller_fbxs = {
	init_controller_fbx("./DATA/EngineData/EditorObject/Oculus_right_touch.FBX"),
	[2] = init_controller_fbx("./DATA/EngineData/EditorObject/Oculus_left_touch.FBX"),
	[8] = init_controller_fbx("./DATA/Assets/UI/HandsGesture/model/vr_controller_vive_1_5.FBX[Left]UNIC"),
	[4] = init_controller_fbx("./DATA/Assets/UI/HandsGesture/model/vr_controller_vive_1_5.FBX[Right]UNIC"),
	[32] = init_controller_fbx("./DATA/Assets/UI/HandsGesture/model/Valve_Index_Left.FBX"),
	[16] = init_controller_fbx("./DATA/Assets/UI/HandsGesture/model/Valve_Index_Right.FBX"),
	[64] = init_controller_fbx("./DATA/Assets/UI/HandsGesture/animations/WindowsVrAnim.FBX"),
	[128] = init_controller_fbx("./DATA/Assets/UI/HandsGesture/animations/WindowsVrAnimLeft.FBX"),
	[256] = init_controller_fbx("./DATA/Assets/UI/HandsGesture/model/ps4controllerBase.FBX"),
	[512] = init_controller_fbx("./DATA/Assets/UI/HandsGesture/animations/move/MoveAnim.fbx[Right]UNIC"),
	[1024] = init_controller_fbx("./DATA/Assets/UI/HandsGesture/animations/move/MoveAnim.fbx[Left]UNIC")
}
local controller_scales = {
	[512.0] = 0.15,
	[1024.0] = 0.15
}

local function load_controller_fbx(controller_type)
	local controller_fbx = controller_fbxs[controller_type]

	if controller_fbx then
		controller_fbx.media_id = _CScript.S04260337395015127791801002349857(controller_fbx.model)
	end
end

local function make_default_controller(side, controller_type)
	local controller_fbx = controller_fbxs[controller_type]

	if controller_fbx and controller_fbx.media_id then
		Controllers[side].DefaultModel = controller_fbx.media_id
	else
		_EngineFuncs[349]("Couldn't find controller model for side ", side)
		_EngineFuncs[349]("Defaulting to oculus controllers")

		local ct = side == 1 and 2 or 1

		load_controller_fbx(ct)

		Controllers[side].DefaultModel = controller_fbxs[ct].media_id
	end
end

local function update_default_controller(side, controller)
	local fbx = controller_fbxs[controller.Type]

	if fbx and fbx.media_id and fbx.media_id ~= controller.DefaultModel then
		controller.DefaultModel = fbx.media_id
		controller.ModelScale = controller_scales[controller.Type]
	end
end

CurrentInputContext = 0
PushedInputContext = {
	0,
	0,
	0,
	0,
	0
}

function INPUT_PushInputContext(inputContext)
	PushedInputContext[inputContext] = PushedInputContext[inputContext] + 1
	local newInputContext = 0

	for i = #PushedInputContext, 1, -1 do
		if PushedInputContext[i] > 0 then
			newInputContext = i

			break
		end
	end

	if newInputContext ~= CurrentInputContext then
		local oldInputContext = CurrentInputContext
		CurrentInputContext = newInputContext

		INPUT_OnContextChange(newInputContext, oldInputContext)
	end
end

function INPUT_PopInputContext(inputContext)
	PushedInputContext[inputContext] = PushedInputContext[inputContext] - 1
	local newInputContext = 0

	for i = #PushedInputContext, 1, -1 do
		if PushedInputContext[i] > 0 then
			newInputContext = i

			break
		end
	end

	if newInputContext ~= CurrentInputContext then
		local oldInputContext = CurrentInputContext
		CurrentInputContext = newInputContext

		INPUT_OnContextChange(newInputContext, oldInputContext)
	end
end

function INPUT_OnContextChange(new, old)
	if not INPUT_IsLocalPlayerChannel() then
		return
	end

	if IsMouseMode then
		INPUT_SetUseKeyboardMouse(new == 1)
	end
end

function INPUT_OnMenuEnter()
	INPUT_PushInputContext(4)
end

function INPUT_OnMenuExit()
	INPUT_PopInputContext(4)
end

function INPUT_OnWatchEnter()
	INPUT_PushInputContext(3)
end

function INPUT_OnWatchExit()
	INPUT_PopInputContext(3)
end

function INPUT_OnArmoryEnter(pid, isLocalPlayer)
	if isLocalPlayer then
		INPUT_PushInputContext(2)
	end
end

function INPUT_OnArmoryExit(pid, isLocalPlayer)
	if isLocalPlayer then
		INPUT_PopInputContext(2)
	end
end

function INPUT_OnMode2DDBEnter()
	INPUT_PushInputContext(5)
end

function INPUT_OnMode2DDBExit()
	INPUT_PopInputContext(5)
end

function INPUT_Init()
	_EngineFuncs[377](25, "INPUT_Update", 1)

	if _CScript.S0012161490807920329185850234985703984251463("editor") then
		_EngineFuncs[377](150, "INPUT_PostUpdate", 1)
	else
		_EngineFuncs[377](180, "INPUT_PostUpdate", 1)
	end

	if INPUT_IsLocalPlayerChannel() then
		_EngineFuncs[377](197, "INPUT_OnMenuEnter")
		_EngineFuncs[377](198, "INPUT_OnMenuExit")
		_EngineFuncs[377](209, "INPUT_OnWatchEnter")
		_EngineFuncs[377](302, "INPUT_OnWatchExit")
		_EngineFuncs[377](286, "INPUT_OnArmoryEnter")
		_EngineFuncs[377](287, "INPUT_OnArmoryExit")

		if IsNoVR then
			_EngineFuncs[377](243, "INPUT_OnMode2DDBEnter")
			_EngineFuncs[377](244, "INPUT_OnMode2DDBExit")
		end
	end

	for i = 1, 3 do
		Controllers[i] = {
			RumbleFrequency = 0,
			ButtonState = 0,
			ModelAlpha = 0,
			Connected = false,
			RumbleState = 0,
			RumbleDuration = 0,
			TouchState = 0,
			ButtonStateLast = 0,
			Trigger = 0,
			Index = -1,
			Grab = 0,
			Transform = Matrix(),
			Stick = Vector2(),
			StickLast = Vector2(),
			inHandState = {
				isInhand = false,
				time = 0
			},
			GhostMode = Vector4(),
			UiPlugs = {},
			ExtraModels = {},
			EditorHidden = {}
		}
	end

	if _CScript.S0012161490807920329185850234985703984251463("build") then
		for _, data in pairs(controller_fbxs) do
			_CScript.S04260337395015127791801002349857(data.model)
		end
	end

	local hmd = _CScript.S097514829923711943842848023498570()

	if hmd == 1 then
		hmd = 2
	end

	if hmd == 2 then
		_EngineFuncs[349]("Load controller for Oculus Rift HMD")
		load_controller_fbx(2)
		load_controller_fbx(1)
		make_default_controller(1, 2)
		make_default_controller(2, 1)
	elseif hmd == 3 or hmd == 5 then
		_EngineFuncs[349]("Load controllers for VIVE HMD")
		load_controller_fbx(8)
		load_controller_fbx(4)
		load_controller_fbx(32)
		load_controller_fbx(16)
		make_default_controller(1, 8)
		make_default_controller(2, 4)
	elseif hmd == 4 then
		_EngineFuncs[349]("Load controller for Windows Mixed Reality HMD")
		load_controller_fbx(128)
		load_controller_fbx(64)
		make_default_controller(1, 128)
		make_default_controller(2, 64)
	elseif hmd == 6 then
		_EngineFuncs[349]("Load controller for PSVR")
		load_controller_fbx(256)
		load_controller_fbx(512)
		load_controller_fbx(1024)
		make_default_controller(1, 256)
		make_default_controller(2, 256)
	else
		_EngineFuncs[351]("Is this a new headset? Add default controllers")
	end

	if not Controllers[1].DefaultModel then
		_EngineFuncs[351]("Missing default controller for left side. Did you foget make_default_controller?")
	end

	if not Controllers[2].DefaultModel then
		_EngineFuncs[351]("Missing default controller for right side. Did you foget make_default_controller?")
	end

	INPUT_PushInputContext(1)
end

function INPUT_EnableRumble(enable)
	if IsRumbleEnabled == enable then
		return
	end

	if not enable then
		INPUT_RumbleSet(1, 0, 0, 0)
		INPUT_RumbleSet(2, 0, 0, 0)
		INPUT_RumbleSet(3, 0, 0, 0)

		IsRumbleJustDisabled = true
	end

	IsRumbleEnabled = enable
end

function INPUT_RumbleSet(stick, magnitude, duration, freq)
	if not IsRumbleEnabled then
		return
	end

	if Controllers[stick] and Controllers[stick].RumbleState < magnitude then
		Controllers[stick].RumbleState = magnitude
		Controllers[stick].RumbleDuration = duration
		Controllers[stick].RumbleFrequency = freq
	end
end

function INPUT_RumbleSetPadPS4(magnitude, duration, freq)
	return
end

function INPUT_IsAppFocused()
	return _EngineFuncs[352](WORLD_AI, 52)
end

function INPUT_SetMouseHidden(isHidden)
	_CScript.S03460100091501487927842002349857039842514(not isHidden)
end

function INPUT_PostUpdate()
	if not INPUT_IsLocalPlayerChannel() then
		return
	end

	local camera = _EngineFuncs[354](CameraLua)
	local isPad = _EngineFuncs[352](-1, 40)

	if not isPad then
		local worldCam = _EngineFuncs[352](WORLD_AI, 10)

		for i = 1, 2 do
			local controller = Controllers[i]

			if (IsRumbleEnabled or IsRumbleJustDisabled) and controller.Connected then
				_CScript.S097209192242103390877369023498570398425(controller.Index, controller.RumbleFrequency, controller.RumbleState * 0.1)

				if IsRumbleJustDisabled and controller.RumbleDuration == 0 then
					IsRumbleJustDisabled = true
				end
			end

			if controller.Connected and controller.ModelAlpha > 0 then
				update_default_controller(i, controller)

				controller.Model = controller.Model or controller.DefaultModel

				if _CScript.S0427097092706268675145110234985703984251(controller.Model) then
					local cam = controller.camera or camera.CameraMat
					controller.camera = nil
					local distBetweenCams = _CScript.S10000117817941295821743802349857(worldCam.T - cam.T)

					if distBetweenCams > 10 then
						local worldPos = controller.Transform * cam * (controller.ModelScale or 1)
						local transp = controller.ModelAlpha * math.min(math.max(0, (distBetweenCams - 10) / 50), 1)
						local controllerSide = i == 1 and 1 or -1

						_FFILocalFuncs[153](worldPos, "J", math.pi / 2 * controllerSide)
						_FFILocalFuncs[153](worldPos, "I", math.pi / -4)
						_EngineFuncs[286](controller.Model, worldPos)
						_CScript.S0863045077501208287361270234985703984251(controller.Model, 0, Vector4(0.2, 0.2, 0.2, 0))
						_CScript.S0863045077501208287361270234985703984251(controller.Model, 1, Vector4(0.2, 0.2, 0.2, 1))
						_EngineFuncs[359](GraphicLists, "AddFBXToScene_UI_Transparency", controller.Model, transp, controller.GhostColor)

						for plug, extraModel in pairs(controller.ExtraModels) do
							local plugSubObject = controller.UiPlugs[plug]

							if extraModel and plugSubObject then
								local plugWorldMat = _EngineFuncs[285](controller.DefaultModel, plugSubObject)

								_EngineFuncs[286](extraModel, plugWorldMat)
								_CScript.S0863045077501208287361270234985703984251(extraModel, 0, Vector4(0.2, 0.2, 0.2, 0))
								_CScript.S0863045077501208287361270234985703984251(extraModel, 1, Vector4(0.2, 0.2, 0.2, 1))
								_EngineFuncs[359](GraphicLists, "AddFBXToScene_UI_Transparency", extraModel, transp, controller.GhostColor)
							end
						end
					end
				end
			end

			controller.ModelAlpha = 0
			controller.GhostMode = Vector4()
		end
	end

	if isPad and IsRumbleEnabled then
		local freq = 0
		local state = 0
		local has_one = false

		if Controllers[1].RumbleState > 0 then
			freq = Controllers[1].RumbleFrequency
			state = Controllers[1].RumbleState
			has_one = true
		end

		if Controllers[2].RumbleState > 0 then
			if has_one then
				freq = freq + (Controllers[2].RumbleFrequency - freq) * 0.5
				state = freq + (Controllers[2].RumbleState - freq) * 0.5
			else
				freq = Controllers[2].RumbleFrequency
				state = Controllers[2].RumbleState
			end
		end

		local small_motor = math.min(math.max(0, state * 0.2 * freq), 1)
		local large_motor = math.min(math.max(0, state * 0.2 * (1 - freq)), 1)

		_CScript.S03600891519571033265648002349857039842514(small_motor, large_motor)
	end

	for i = 1, 3 do
		local controller = Controllers[i]
		controller.RumbleDuration = controller.RumbleDuration - _CScript.S0920048163272665575829650234985703984()

		if controller.RumbleDuration <= 0 then
			controller.RumbleDuration = 0
			controller.RumbleState = 0
			controller.RumbleFrequency = 0
		end
	end
end

function INPUT_DisplayController(tracker, alpha, ghostColor, model, camera, extraModels)
	local controller = Controllers[tracker]

	if controller and controller.Type and (bit.band(controller.Type, bit.bor(1024, 512)) ~= 0 or controller.Type == 256) then
		return
	end

	if model == nil then
		for _i, editorHidden in pairs(controller.EditorHidden) do
			_FFILocalFuncs[103](controller.DefaultModel, editorHidden, extraModels ~= nil)
		end
	end

	if controller.ModelAlpha < alpha then
		controller.ModelAlpha = alpha
		controller.GhostColor = ghostColor or Vector4()
		controller.Model = model
		controller.camera = camera
		controller.ExtraModels = extraModels or {}
	end
end

local function INPUT_IsInHandUpdate(controller)
	if controller.Connected then
		local state = controller.inHandState
		local mat = controller.Transform
		local oldmat = state.mat or mat
		local dist = (mat.T - oldmat.T):Norm()
		local ang = _FFILocalFuncs[127](mat * _FFILocalFuncs[159](oldmat)):Norm()
		local mindist = 0.01

		if _CScript.S097514829923711943842848023498570() == 3 then
			mindist = 0.01
		elseif _CScript.S097514829923711943842848023498570() == 6 then
			mindist = 0.02
		end

		local inhand = dist > mindist or ang > 0.01
		local buttonTouched, buttonPressed = nil

		if _CScript.S097514829923711943842848023498570() == 6 then
			buttonTouched = false
			buttonPressed = bit.band(controller.ButtonState, 7696) ~= 0
		else
			buttonTouched = bit.band(controller.TouchState, 64) == 0 or bit.band(controller.TouchState, 128) == 0
			buttonPressed = bit.band(controller.ButtonState, 31) ~= 0
		end

		inhand = inhand or buttonTouched or buttonPressed
		state.time = inhand ~= state.isInhand and state.time + _CScript.S0920048163272665575829650234985703984() or 0

		if state.time > 500 then
			state.isInhand = inhand
		end

		state.mat = mat:Clone()
	end
end

TRIGGER_on2off = 0.7
TRIGGER_off2on = IsPadMode and 0.95 or 0.75

local function StickFromDevice(device)
	local best_stick_type = 0
	local result = {
		is_touchpad = false,
		stick = Vector2(0)
	}

	for _, axis in ipairs(device.Axis) do
		if axis.Type == 1 then
			if best_stick_type == 0 or result.stick:SqrNorm() < 0.0324 and axis.Stick:SqrNorm() > 0.0324 then
				result.stick = axis.Stick
				result.is_touchpad = true
				best_stick_type = 1
			end
		elseif axis.Type == 2 and (best_stick_type == 0 or axis.Stick:SqrNorm() > 0.0324) then
			result.stick = axis.Stick
			result.is_touchpad = false
			best_stick_type = 2
		end
	end

	return result
end

function INPUT_ForceGrab(side)
	Controllers[side].ForceGrab = true
end

function INPUT_ForceNoGrab(side)
	Controllers[side].ForceGrab = false
end

function INPUT_ForceTrig(side)
	Controllers[side].Forcetrig = true
end

function INPUT_ForceNoTrig(side)
	Controllers[side].Forcenotrig = true
end

function INPUT_ForceJustTrig(side)
	Controllers[side].ForceJustTrig = true
end

local function GrabFromDevice(device)
	return device.Grab
end

PreviousHmdMounted = false

function INPUT_Update()
	IsShittyGrab = false
	IsBigController = false

	for i = 1, 3 do
		local controller = Controllers[i]
		controller.ButtonStateLast = controller.ButtonState
		controller.StickLast = controller.Stick
	end

	INPUT_UpdateKeyboardMouse()

	local headToCameraMat = _EngineFuncs[359](CameraLua, "getHeadToCameraMatrix")
	vrInput = _EngineFuncs[458]()

	if vrInput then
		local hmdMounted = _CScript.S09811270394213574386121902349857039() and _CScript.S097802477155943668214853023498570398()

		if not PreviousHmdMounted and hmdMounted then
			_EngineFuncs[387](282)
		elseif PreviousHmdMounted and not hmdMounted then
			_EngineFuncs[387](283)
		end

		PreviousHmdMounted = hmdMounted

		for i, device in pairs(vrInput) do
			IsShittyGrab = IsShittyGrab or CheckShittyGrab(device)
			IsBigController = IsBigController or CheckBigController(device)
			local controller = Controllers[i]
			local connected = hmdMounted and device.Connected

			if connected ~= controller.Connected then
				_EngineFuncs[349]("Touch ", i, connected and " connected" or " disconnected")
			end

			controller.Connected = connected
			local tracked = controller.Connected and device.Tracked

			if tracked ~= controller.Tracked then
				_EngineFuncs[349]("Touch ", i, tracked and " tracked" or " not tracked")
			end

			controller.Tracked = controller.Connected and device.Tracked
			controller.Index = device.Index
			local triggPadFunc = i == 1 and _CScript.S0340128913532145078621310234985703984251463 or _CScript.S03441405621797361966629902349857039842514632

			if controller.Connected then
				ControllerEmulatedByPad = false
				controller.Type = device.Type
				controller.Transform = device.Transform
				controller.Velocity = device.Velocity
				local stick = StickFromDevice(device)
				controller.Stick = stick.stick
				controller.StickIsTrackpad = stick.is_touchpad
				controller.ButtonState = device.Buttons
				controller.TouchState = device.TouchButtons

				if _FFILocalFuncs[170]() ~= 0 then
					controller.Trigger = triggPadFunc() / 255
					controller.Grab = 0
				else
					controller.Trigger = math.max(triggPadFunc() / 255, device.Trigger)
					controller.Grab = GrabFromDevice(device)
				end
			else
				controller.Trigger = triggPadFunc() / 255
			end

			if controller.Forcetrig or controller.ForceJustTrig then
				controller.Trigger = 1
			elseif controller.Forcenotrig then
				controller.Trigger = 0
			end
		end
	end

	Controllers[3].ButtonState = _CScript.S033800782788852495056590023498570398425()

	for i = 1, 2 do
		local controller = Controllers[i]
		local triggerThresh = bit.band(controller.ButtonStateLast, 8) ~= 0 and TRIGGER_on2off or TRIGGER_off2on

		if controller.Forcetrig or controller.ForceJustTrig or triggerThresh <= controller.Trigger and not controller.Forcenotrig then
			if controller.ForceJustTrig then
				controller.ButtonStateLast = bit.band(controller.ButtonStateLast, bit.bnot(8))
			end

			controller.ButtonState = bit.bor(controller.ButtonState, 8)
		else
			controller.ButtonState = bit.band(controller.ButtonState, bit.bnot(8))
		end

		controller.Forcenotrig = false
		controller.Forcetrig = false
		controller.ForceJustTrig = false
		local grabThresh = bit.band(controller.ButtonStateLast, 16) ~= 0 and 0.25 or 0.75

		if controller.ForceGrab or grabThresh <= controller.Grab then
			controller.ButtonState = bit.bor(controller.ButtonState, 16)
		else
			controller.ButtonState = bit.band(controller.ButtonState, bit.bnot(16))
		end

		controller.ForceGrab = false

		if controller.Transform and headToCameraMat then
			local distance_from_head = controller.Transform.T - headToCameraMat.T
			controller.WithinReasonableDistance = distance_from_head:SqrNorm() < 14400
		else
			controller.WithinReasonableDistance = true
		end

		INPUT_IsInHandUpdate(controller)
	end

	for i = 1, 2 do
		_EngineFuncs[353](-1, 3 + i, Controllers[i].ButtonState)
		_EngineFuncs[353](-1, 6 + i, Controllers[i].ButtonStateLast)
		_EngineFuncs[353](-1, 9 + i, Controllers[i].Trigger)
		_EngineFuncs[353](-1, 12 + i, Controllers[i].Connected)
		_EngineFuncs[353](-1, 15 + i, Controllers[i].TouchState)
		_EngineFuncs[353](-1, 18 + i, Controllers[i].Transform)
		_EngineFuncs[353](-1, 21 + i, Controllers[i].Velocity)
		_EngineFuncs[353](-1, 24 + i, Controllers[i].Tracked)
		_EngineFuncs[353](-1, 27 + i, Controllers[i].WithinReasonableDistance)
		_EngineFuncs[353](-1, 30 + i, Controllers[i].inHandState.isInhand)
		_EngineFuncs[353](-1, 33 + i, Controllers[i].StickIsTrackpad)
		_EngineFuncs[353](-1, 36 + i, Controllers[i].Stick)
	end

	_EngineFuncs[353](-1, 1, IsBigController)
	_EngineFuncs[353](-1, 2, IsShittyGrab)
	_EngineFuncs[353](-1, 6, Controllers[3].ButtonState)
	_EngineFuncs[353](-1, 9, Controllers[3].ButtonStateLast)
	_EngineFuncs[353](-1, 40, IsPadMode)
	_EngineFuncs[353](-1, 41, IsMouseMode)
	_EngineFuncs[353](-1, 44, IsInputTouched)

	local s = _CScript.S074411836755844837522922023498570398425()
	local needCalib = s >= 3 and s < 6

	_EngineFuncs[353](-1, 42, needCalib)

	local isRudder = s ~= 253 and s ~= 254 and s ~= 255 and s ~= 0

	if isRudder ~= _EngineFuncs[352](-1, 43) then
		_EngineFuncs[387](303, isRudder)
		_EngineFuncs[353](-1, 43, isRudder)
	end
end

function INPUT_SetUseKeyboardMouse(useKeyboardMouse)
	if useKeyboardMouse ~= UseKeyboardMouse then
		UseKeyboardMouse = useKeyboardMouse
	end
end

local key_to_name = {
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	"LOC_KEY_BACKSPACE",
	"LOC_KEY_TAB",
	nil,
	nil,
	nil,
	"LOC_KEY_ENTER",
	nil,
	nil,
	"LOC_KEY_SHIFT",
	"LOC_KEY_CONTROL",
	"LOC_KEY_ALT",
	nil,
	"LOC_KEY_CAPSLOCK",
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	"LOC_KEY_ESCAPE",
	nil,
	nil,
	nil,
	nil,
	"LOC_KEY_SPACE",
	"LOC_KEY_PAGEUP",
	"LOC_KEY_PAGEDOWN",
	"LOC_KEY_END",
	"LOC_KEY_HOME",
	"LOC_KEY_LEFT",
	"LOC_KEY_UP",
	"LOC_KEY_RIGHT",
	"LOC_KEY_DOWN",
	nil,
	nil,
	nil,
	nil,
	"LOC_KEY_INSERT",
	"LOC_KEY_DELETE",
	nil,
	"0",
	"1",
	"2",
	"3",
	"4",
	"5",
	"6",
	"7",
	"8",
	"9",
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	"A",
	"B",
	"C",
	"D",
	"E",
	"F",
	"G",
	"H",
	"I",
	"J",
	"K",
	"L",
	"M",
	"N",
	"O",
	"P",
	"Q",
	"R",
	"S",
	"T",
	"U",
	"V",
	"W",
	"X",
	"Y",
	"Z",
	nil,
	nil,
	nil,
	nil,
	nil,
	"LOC_KEY_NUM_0",
	"LOC_KEY_NUM_1",
	"LOC_KEY_NUM_2",
	"LOC_KEY_NUM_3",
	"LOC_KEY_NUM_4",
	"LOC_KEY_NUM_5",
	"LOC_KEY_NUM_6",
	"LOC_KEY_NUM_7",
	"LOC_KEY_NUM_8",
	"LOC_KEY_NUM_9",
	"LOC_KEY_NUM_MULTIPLY",
	"LOC_KEY_NUM_ADD",
	nil,
	"LOC_KEY_NUM_SUBTRACT",
	"LOC_KEY_NUM_DECIMAL",
	"LOC_KEY_NUM_DIVIDE",
	"F1",
	"F2",
	"F3",
	"F4",
	"F5",
	"F6",
	"F7",
	"F8",
	"F9",
	"F10",
	"F11",
	"F12",
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	"LOC_KEY_NUM_LOCK",
	"LOC_KEY_SCROLL",
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	"LOC_KEY_LEFTSHIFT",
	"LOC_KEY_RIGHTSHIFT",
	"LOC_KEY_LEFTCONTROL",
	"LOC_KEY_RIGHTCONTROL",
	"LOC_KEY_LEFTMENU",
	"LOC_KEY_RIGHTMENU",
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	"LOC_KEY_DOLLAR",
	"=",
	",",
	"-",
	"LOC_KEY_SEMICOLON",
	"LOC_KEY_COLON",
	"LOC_KEY_PERCENT",
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	nil,
	"LOC_KEY_OEM_4",
	"LOC_KEY_ASTERISK",
	"LOC_KEY_CIRCUMFLEX",
	"LOC_KEY_SQUARE",
	"LOC_KEY_EXCLAMATIONMARK",
	nil,
	nil,
	"LOC_KEY_ANGLEBRACKET"
}
local forbidden_keys = {
	[144.0] = true,
	[93.0] = true,
	[27.0] = true,
	[91.0] = true,
	[18.0] = true,
	[12.0] = true,
	[13.0] = true,
	[92.0] = true
}

function INPUT_GetPressedInput()
	local input, validkey = nil
	local key = _EngineFuncs[251]()

	while key do
		if not validkey and key ~= 17 and key ~= 16 then
			validkey = key
		end

		if forbidden_keys[key] then
			validkey = nil

			break
		end

		key = _EngineFuncs[251](key)
	end

	if validkey then
		input = {
			Type = "key",
			KeyCode = validkey
		}
	end

	if bit.band(_CScript.S0328020060307448756251610234985703984251(), 1) ~= 0 then
		input = {
			MouseButton = 1,
			Type = "mouse"
		}
	end

	if bit.band(_CScript.S0328020060307448756251610234985703984251(), 2) ~= 0 then
		input = {
			MouseButton = 2,
			Type = "mouse"
		}
	end

	if bit.band(_CScript.S0328020060307448756251610234985703984251(), 4) ~= 0 then
		input = {
			MouseButton = 3,
			Type = "mouse"
		}
	end

	if _CScript.S034507634638457621487768023498570() > 0 then
		input = {
			MouseButton = 4,
			Type = "mouse"
		}
	end

	if _CScript.S034507634638457621487768023498570() < 0 then
		input = {
			MouseButton = 5,
			Type = "mouse"
		}
	end

	return input
end

INPUT_KeyboardMouse_Infos = {
	{
		Text = "CTRL_Forward",
		DefaultType = "key",
		DefaultScanCode = 17,
		Category = "move"
	},
	{
		Text = "CTRL_Backward",
		DefaultType = "key",
		DefaultScanCode = 31,
		Category = "move"
	},
	{
		Text = "CTRL_Left_straf",
		DefaultType = "key",
		DefaultScanCode = 30,
		Category = "move"
	},
	{
		Text = "CTRL_Right_straf",
		DefaultType = "key",
		DefaultScanCode = 32,
		Category = "move"
	},
	{
		Text = "CTRL_Up",
		DefaultType = "key",
		DefaultScanCode = 57,
		Category = "move"
	},
	{
		Text = "CTRL_Down",
		DefaultType = "key",
		DefaultScanCode = 29,
		Category = "move"
	},
	{
		Text = "CTRL_Boost",
		DefaultType = "key",
		DefaultScanCode = 42,
		Category = "move"
	},
	{
		Text = "CTRL_Watch",
		DefaultType = "key",
		DefaultScanCode = 41,
		Category = "move"
	},
	{
		Text = "CTRL_SwitchSingleWeapon",
		DefaultType = "key",
		DefaultScanCode = 2,
		Category = "equip"
	},
	{
		Text = "CTRL_SwitchDualWeapon",
		DefaultType = "key",
		DefaultScanCode = 3,
		Category = "equip"
	},
	{
		Text = "CTRL_LeftGadget",
		DefaultType = "key",
		DefaultScanCode = 4,
		Category = "equip"
	},
	{
		Text = "CTRL_RightGadget",
		DefaultType = "key",
		DefaultScanCode = 5,
		Category = "equip"
	},
	{
		Text = "CTRL_GrabDrop",
		DefaultType = "key",
		DefaultScanCode = 33,
		Category = "move"
	},
	{
		Text = "CTRL_Reload",
		DefaultType = "key",
		DefaultScanCode = 19,
		Category = "equip"
	},
	{
		Text = "CTRL_Aim",
		DefaultType = "mouse",
		DefaultMouseButton = 2,
		Category = "equip"
	},
	{
		Text = "CTRL_Shoot_NoVR",
		DefaultType = "mouse",
		DefaultMouseButton = 1,
		Category = "equip"
	},
	{
		Text = "CTRL_UseGadget",
		DefaultType = "key",
		DefaultScanCode = 18,
		Category = "equip"
	},
	{
		Text = "CTRL_PreviousWeapon",
		DefaultType = "mouse",
		DefaultMouseButton = 4,
		Category = "equip"
	},
	{
		Text = "CTRL_NextWeapon",
		DefaultType = "mouse",
		DefaultMouseButton = 5,
		Category = "equip"
	}
}

function INPUT_IsOn(_index)
	local info = INPUT_KeyboardMouse_Infos[_index]

	if info.Type == "key" then
		return _CScript.S03480507761163385607547702349857039842(INPUT_KeyboardMouse_Infos[_index].KeyCode)
	end

	if info.Type == "mouse" then
		if info.MouseButton == 4 then
			if _CScript.S034507634638457621487768023498570() > 0 and (not ZoomTimestamp or _CScript.S09231836102136961342571202349857039() - ZoomTimestamp > 250) then
				ZoomTimestamp = _CScript.S09231836102136961342571202349857039()

				return true
			end
		elseif info.MouseButton == 5 then
			if _CScript.S034507634638457621487768023498570() < 0 and (not ZoomTimestamp or _CScript.S09231836102136961342571202349857039() - ZoomTimestamp > 250) then
				ZoomTimestamp = _CScript.S09231836102136961342571202349857039()

				return true
			end
		else
			buttonmask = bit.lshift(1, info.MouseButton - 1)

			return bit.band(_CScript.S0328020060307448756251610234985703984251(), buttonmask) ~= 0
		end
	end
end

function INPUT_KeyboardMouse_SetInput(_index, _type, _keycode, _mousebutton)
	if _index < 0 or _index > #INPUT_KeyboardMouse_Infos then
		return
	end

	INPUT_KeyboardMouse_Infos[_index].Type = _type

	if _type == "key" then
		INPUT_KeyboardMouse_Infos[_index].KeyCode = _keycode
	end

	if _type == "mouse" then
		INPUT_KeyboardMouse_Infos[_index].MouseButton = _mousebutton
	end

	return INPUT_KeyboardMouse_Infos[_index]
end

function INPUT_KeyboardMouse_SetDefault(_index)
	if _index < 0 or _index > #INPUT_KeyboardMouse_Infos then
		return
	end

	local info = INPUT_KeyboardMouse_Infos[_index]
	info.Type = info.DefaultType

	if info.Type == "key" then
		info.KeyCode = _EngineFuncs[254](info.DefaultScanCode)
	elseif info.Type == "mouse" then
		info.MouseButton = info.DefaultMouseButton
	end

	return info
end

function INPUT_KeyboardMouse_GetInput(_index)
	if _index < 0 or _index > #INPUT_KeyboardMouse_Infos then
		return
	end

	return INPUT_KeyboardMouse_Infos[_index]
end

function INPUT_KeyboardMouse_GetInputText(_input)
	if type(_input) == "number" then
		if _input < 0 or _input > #INPUT_KeyboardMouse_Infos then
			return ""
		end

		_input = INPUT_KeyboardMouse_Infos[_input]
	end

	if _input == nil then
		return ""
	end

	if _input.Type == "key" and _input.KeyCode ~= nil then
		id = _input.KeyCode

		if id == nil then
			return ""
		end

		local result = key_to_name[id]

		if result == nil then
			return ""
		end

		if string.sub(result, 1, 4) == "LOC_" then
			result = LOC(result)

			if result == "\"]\"" then
				result = "]"
			end

			return result
		end

		if result == "0" then
			result = "Ø"
		end

		return result
	end

	if _input.Type == "mouse" then
		if _input.MouseButton == 1 then
			return LOC("MOUSE_Button1")
		end

		if _input.MouseButton == 2 then
			return LOC("MOUSE_Button2")
		end

		if _input.MouseButton == 3 then
			return LOC("MOUSE_Button3")
		end

		if _input.MouseButton == 4 then
			return LOC("MOUSE_WheelUp")
		end

		if _input.MouseButton == 5 then
			return LOC("MOUSE_WheelDown")
		end
	end

	return ""
end

function INPUT_InitKeyboardMouse()
	if not LOCloaded() then
		return
	end

	INPUT_KeyboardMouseInitialized = true

	for _, info in ipairs(INPUT_KeyboardMouse_Infos) do
		info.Type = info.DefaultType

		if info.Type == "key" then
			info.DefaultKeyCode = _EngineFuncs[254](info.DefaultScanCode)
			info.KeyCode = info.DefaultKeyCode
			info.MouseButton = nil
		else
			info.MouseButton = info.DefaultMouseButton
			info.DefaultKeyCode = nil
			info.KeyCode = nil
		end
	end

	VirtualInputs = {
		LTRIGGER = 0,
		RTRIGGER = 0,
		PADBUTTONS = 0,
		LPAD = Vector2(),
		RPAD = Vector2(),
		CURRENT_CURSOR = Vector2(),
		DELTA_CURSOR = Vector2()
	}
end

function INPUT_UpdateKeyboardMouse()
	IsInputTouched = nil

	if not INPUT_KeyboardMouseInitialized then
		INPUT_InitKeyboardMouse()

		return
	end

	if not IsMouseMode or not INPUT_IsLocalPlayerChannel() then
		return
	end

	if not INPUT_IsAppFocused() then
		PreviousMousePos = _CScript.S032701386051548334330205023498570398425146()
		VirtualInputs.RPAD = Vector2()

		INPUT_SetMouseHidden(false)
		_CScript.S0970040077785462954694490234985703984251463(InputChannel, VirtualInputs.RPAD, VirtualInputs.LPAD, VirtualInputs.RTRIGGER, VirtualInputs.LTRIGGER, VirtualInputs.PADBUTTONS)
		_FFILocalFuncs[81]()

		return
	end

	_CScript.S0969083559684002259260970234985703984251(InputChannel, Matrix(), 1, true, true)
	_CScript.S097112066741038544753566023498570398425146325278(InputChannel, Matrix())

	VirtualInputs.RPAD = Vector2()
	VirtualInputs.LPAD = Vector2()
	VirtualInputs.CURRENT_CURSOR = Vector2()
	VirtualInputs.DELTA_CURSOR = Vector2()
	VirtualInputs.PADBUTTONS = 0
	VirtualInputs.RTRIGGER = 0
	VirtualInputs.LTRIGGER = 0
	local screenRect = _FFILocalFuncs[237](true)
	local screenCenter = Vector2((screenRect.x + screenRect.z) / 2, (screenRect.y + screenRect.w) / 2)

	if UseKeyboardMouse then
		local mousePos = _CScript.S032701386051548334330205023498570398425146()
		local mouseDelta = (mousePos - PreviousMousePos) * 0.0008
		local mouseSensibility = 0.3 + (_EngineFuncs[352](WORLD_AI, 55) or 0.5) * 1.7
		mouseDelta.y = -mouseDelta.y
		mouseDelta = mouseDelta * mouseSensibility * mouseSensibility
		VirtualInputs.RPAD = mouseDelta

		if _EngineFuncs[352](WORLD_AI, 57) then
			VirtualInputs.RPAD.y = -VirtualInputs.RPAD.y
		end

		_CScript.S035816419014599694492474023498570398425(screenCenter.x, screenCenter.y)

		PreviousMousePos = _CScript.S032701386051548334330205023498570398425146()

		INPUT_SetMouseHidden(true)
	else
		local screenRect = _FFILocalFuncs[237](true)
		local screenCenter = Vector2((screenRect.x + screenRect.z) / 2, (screenRect.y + screenRect.w) / 2)
		local halfScreenSize = Vector2(screenRect.z - screenRect.x, screenRect.w - screenRect.y) * 0.5
		local relativeMousePos = _CScript.S032701386051548334330205023498570398425146() - screenCenter
		relativeMousePos.x = relativeMousePos.x / halfScreenSize.x
		relativeMousePos.y = -relativeMousePos.y / halfScreenSize.y
		VirtualInputs.CURRENT_CURSOR = relativeMousePos
		local prevRelativeMousePos = PreviousMousePos - screenCenter
		prevRelativeMousePos.x = prevRelativeMousePos.x / halfScreenSize.x
		prevRelativeMousePos.y = -prevRelativeMousePos.y / halfScreenSize.y
		VirtualInputs.DELTA_CURSOR = relativeMousePos - prevRelativeMousePos
		PreviousMousePos = _CScript.S032701386051548334330205023498570398425146()

		INPUT_SetMouseHidden(false)
	end

	if INPUT_IsOn(16) then
		VirtualInputs.RTRIGGER = 255
	end

	if INPUT_IsOn(15) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 67108864)
	end

	if INPUT_IsOn(17) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 134217728)
	end

	if _CScript.S0352095553136772174657270234985703984251463(1) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 16)
	end

	if INPUT_IsOn(1) then
		VirtualInputs.LPAD.y = 1
	end

	if INPUT_IsOn(2) then
		VirtualInputs.LPAD.y = -1
	end

	if INPUT_IsOn(3) then
		VirtualInputs.LPAD.x = -1
	end

	if INPUT_IsOn(4) then
		VirtualInputs.LPAD.x = 1
	end

	if INPUT_IsOn(7) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 4096)
	end

	if INPUT_IsOn(8) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 32)
	end

	if INPUT_IsOn(14) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 16384)
	end

	if INPUT_IsOn(9) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 8388608)
	end

	if INPUT_IsOn(10) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 16777216)
	end

	if INPUT_IsOn(11) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 262144)
	end

	if INPUT_IsOn(12) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 524288)
	end

	if INPUT_IsOn(13) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 1048576)
	end

	if INPUT_IsOn(6) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 8192)
	end

	if INPUT_IsOn(5) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 32768)
	end

	if INPUT_IsOn(18) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 2097152)
	end

	if INPUT_IsOn(19) then
		VirtualInputs.PADBUTTONS = bit.bor(VirtualInputs.PADBUTTONS, 4194304)
	end

	_CScript.S0970040077785462954694490234985703984251463(InputChannel, VirtualInputs.RPAD, VirtualInputs.LPAD, VirtualInputs.RTRIGGER, VirtualInputs.LTRIGGER, VirtualInputs.PADBUTTONS)
	_FFILocalFuncs[81]()

	if VirtualInputs.RPAD:Norm() > 0 or VirtualInputs.LPAD:Norm() > 0 or VirtualInputs.DELTA_CURSOR:Norm() > 0 or VirtualInputs.RTRIGGER > 0 or VirtualInputs.LTRIGGER > 0 or VirtualInputs.PADBUTTONS ~= 0 then
		IsInputTouched = true
	end
end

function INPUT_GetCursorPos()
	return VirtualInputs.CURRENT_CURSOR
end

function INPUT_GetCursorDeltaPos()
	return VirtualInputs.DELTA_CURSOR
end

function INPUT_GetCursorAngles()
	local focale = RL_GetViewportsFocale()[1]
	local cursorAngles = Vector2(math.atan(_CScript.S026414473385570074520150023498(focale.x, focale.z, (VirtualInputs.CURRENT_CURSOR.x + 1) * 0.5)), math.atan(_CScript.S026414473385570074520150023498(focale.y, focale.w, (VirtualInputs.CURRENT_CURSOR.y + 1) * 0.5)))

	return cursorAngles
end

function INPUT_GetCursorDeltaAngles()
	local focale = RL_GetViewportsFocale()[1]
	local cursorAngles = Vector2(math.atan(_CScript.S026414473385570074520150023498(focale.x, focale.z, (VirtualInputs.DELTA_CURSOR.x + 1) * 0.5)), math.atan(_CScript.S026414473385570074520150023498(focale.y, focale.w, (VirtualInputs.DELTA_CURSOR.y + 1) * 0.5)))

	return cursorAngles
end

INPUT_Init()
