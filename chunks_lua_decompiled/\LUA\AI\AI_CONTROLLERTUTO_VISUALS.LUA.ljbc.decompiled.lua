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

return {
	OculusTouch = {
		Left = {
			Scale = 2.5,
			FBX = "./DATA/Assets/UI/HandsGesture/left_touch_controller.MFBX",
			Translate = Vector4(-6, 20, -15, 0),
			Rotate = Vector4(math.pi * -0.16, math.pi, 0),
			AnimationsList = {
				{
					Index = 1,
					ForcedDuration = 50,
					FriendlyName = "Neutral"
				},
				{
					Index = 2,
					FriendlyName = "ButtonXPress",
					HighlightableObjectNames = {
						"lctrl:x_button_PLY"
					}
				},
				{
					Index = 3,
					FriendlyName = "ButtonYPress",
					HighlightableObjectNames = {
						"lctrl:y_button_PLY"
					}
				},
				{
					Index = 4,
					FriendlyName = "ButtonMenu",
					HighlightableObjectNames = {
						"lctrl:o_button_PLY"
					}
				},
				{
					Index = 5,
					FriendlyName = "Grip",
					HighlightableObjectNames = {
						"lctrl:side_trigger_PLY"
					}
				},
				{
					Index = 6,
					FriendlyName = "Trigger",
					HighlightableObjectNames = {
						"lctrl:main_trigger_PLY"
					}
				},
				{
					Index = 7,
					FriendlyName = "JoystickEast",
					HighlightableObjectNames = {
						"lctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 8,
					FriendlyName = "JoystickNorth",
					HighlightableObjectNames = {
						"lctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 9,
					FriendlyName = "JoystickNorthEast",
					HighlightableObjectNames = {
						"lctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 10,
					FriendlyName = "JoystickNorthWest",
					HighlightableObjectNames = {
						"lctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 11,
					FriendlyName = "JoystickSouth",
					HighlightableObjectNames = {
						"lctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 12,
					FriendlyName = "JoystickSouthEast",
					HighlightableObjectNames = {
						"lctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 13,
					FriendlyName = "JoystickSouthWest",
					HighlightableObjectNames = {
						"lctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 14,
					FriendlyName = "JoystickWest",
					HighlightableObjectNames = {
						"lctrl:thumbstick_ball_PLY"
					}
				},
				{
					FriendlyName = "NeutralButtonXMask",
					Index = 15
				},
				{
					FriendlyName = "NeutralButtonYMask",
					Index = 16
				},
				{
					FriendlyName = "NeutralButtonMenuMask",
					Index = 17
				},
				{
					FriendlyName = "NeutralGripMask",
					Index = 18
				},
				{
					FriendlyName = "NeutralTriggerPullMask",
					Index = 19
				},
				{
					Index = 20,
					FriendlyName = "JoystickNorthDown",
					ForcedDuration = 100,
					HighlightableObjectNames = {
						"lctrl:thumbstick_ball_PLY"
					}
				}
			}
		},
		Right = {
			Scale = 2.5,
			FBX = "./DATA/Assets/UI/HandsGesture/right_touch_controller.MFBX",
			Translate = Vector4(6, 20, -15, 0),
			Rotate = Vector4(math.pi * -0.16, math.pi, 0),
			AnimationsList = {
				{
					Index = 1,
					ForcedDuration = 50,
					FriendlyName = "Neutral"
				},
				{
					Index = 2,
					FriendlyName = "ButtonAPress",
					HighlightableObjectNames = {
						"rctrl:a_button_PLY"
					}
				},
				{
					Index = 3,
					FriendlyName = "ButtonBPress",
					HighlightableObjectNames = {
						"rctrl:b_button_PLY"
					}
				},
				{
					Index = 4,
					FriendlyName = "ButtonHome",
					HighlightableObjectNames = {
						"rctrl:o_button_PLY"
					}
				},
				{
					Index = 5,
					FriendlyName = "Grip",
					HighlightableObjectNames = {
						"rctrl:side_trigger_PLY"
					}
				},
				{
					Index = 6,
					FriendlyName = "Trigger",
					HighlightableObjectNames = {
						"rctrl:main_trigger_PLY"
					}
				},
				{
					Index = 7,
					FriendlyName = "JoystickEast",
					HighlightableObjectNames = {
						"rctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 8,
					FriendlyName = "JoystickNorth",
					HighlightableObjectNames = {
						"rctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 9,
					FriendlyName = "JoystickNorthEast",
					HighlightableObjectNames = {
						"rctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 10,
					FriendlyName = "JoystickNorthWest",
					HighlightableObjectNames = {
						"rctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 11,
					FriendlyName = "JoystickSouth",
					HighlightableObjectNames = {
						"rctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 12,
					FriendlyName = "JoystickSouthEast",
					HighlightableObjectNames = {
						"rctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 13,
					FriendlyName = "JoystickSouthWest",
					HighlightableObjectNames = {
						"rctrl:thumbstick_ball_PLY"
					}
				},
				{
					Index = 14,
					FriendlyName = "JoystickWest",
					HighlightableObjectNames = {
						"rctrl:thumbstick_ball_PLY"
					}
				},
				{
					FriendlyName = "NeutralButtonAMask",
					Index = 15
				},
				{
					FriendlyName = "NeutralButtonBMask",
					Index = 16
				},
				{
					FriendlyName = "NeutralButtonHomeMask",
					Index = 17
				},
				{
					FriendlyName = "NeutralGripMask",
					Index = 18
				},
				{
					FriendlyName = "NeutralTriggerPullMask",
					Index = 19
				},
				{
					Index = 20,
					FriendlyName = "JoystickNorthDown",
					ForcedDuration = 100,
					HighlightableObjectNames = {
						"rctrl:thumbstick_ball_PLY"
					}
				}
			}
		}
	},
	HtcVive = {
		TouchPad = "vis:Vive_Tackpad",
		Left = {
			Scale = 2.5,
			FBX = "./DATA/Assets/UI/HandsGesture/HTCVIVE_left_touch_controller.MFBX",
			Translate = Vector4(-6, 20, -15, 0),
			Rotate = Vector4(0.78, -0.53, 0.09),
			AnimationsList = {
				{
					Index = 0,
					ForcedDuration = 50,
					FriendlyName = "Neutral"
				},
				{
					Index = 1,
					FriendlyName = "ButtonMenu",
					HighlightableObjectNames = {
						"vis:Vive_Menubutton"
					}
				},
				{
					Index = 2,
					FriendlyName = "ButtonSystem",
					HighlightableObjectNames = {
						"vis:Vive_SystemButton"
					}
				},
				{
					Index = 3,
					FriendlyName = "Grip",
					HighlightableObjectNames = {
						"vis:GripButtona",
						"vis:GripButtonb"
					}
				},
				{
					Index = 4,
					FriendlyName = "Trigger",
					HighlightableObjectNames = {
						"vis:Trigger"
					}
				},
				{
					Index = 5,
					FriendlyName = "JoystickClick",
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 6,
					FriendlyName = "JoystickNorth",
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 7,
					FriendlyName = "JoystickSouth",
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 8,
					FriendlyName = "JoystickWest",
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 9,
					FriendlyName = "JoystickEast",
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 0,
					FriendlyName = "JoystickNeutral",
					ForcedDuration = 50,
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 0,
					FriendlyName = "GripNeutral",
					HighlightableObjectNames = {
						"vis:GripButtona",
						"vis:GripButtonb"
					}
				}
			}
		},
		Right = {
			Scale = 2.5,
			FBX = "./DATA/Assets/UI/HandsGesture/HTCVIVE_right_touch_controller.MFBX",
			Translate = Vector4(6, 20, -15, 0),
			Rotate = Vector4(0.78, 0.53, 0.09),
			AnimationsList = {
				{
					Index = 0,
					ForcedDuration = 50,
					FriendlyName = "Neutral"
				},
				{
					Index = 1,
					FriendlyName = "ButtonMenu",
					HighlightableObjectNames = {
						"vis:Vive_Menubutton"
					}
				},
				{
					Index = 2,
					FriendlyName = "ButtonSystem",
					HighlightableObjectNames = {
						"vis:Vive_SystemButton"
					}
				},
				{
					Index = 3,
					FriendlyName = "Grip",
					HighlightableObjectNames = {
						"vis:GripButtona",
						"vis:GripButtonb"
					}
				},
				{
					Index = 4,
					FriendlyName = "Trigger",
					HighlightableObjectNames = {
						"vis:Trigger"
					}
				},
				{
					Index = 5,
					FriendlyName = "JoystickClick",
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 6,
					FriendlyName = "JoystickNorth",
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 7,
					FriendlyName = "JoystickSouth",
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 8,
					FriendlyName = "JoystickWest",
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 9,
					FriendlyName = "JoystickEast",
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 0,
					FriendlyName = "JoystickNeutral",
					HighlightableObjectNames = {
						"vis:Vive_Tackpad"
					}
				},
				{
					Index = 0,
					FriendlyName = "GripNeutral",
					HighlightableObjectNames = {
						"vis:GripButtona",
						"vis:GripButtonb"
					}
				}
			}
		}
	},
	MicrosoftMixedAR = {
		TouchPad = "Obj_Touch",
		Left = {
			Scale = 2.5,
			FBX = "./DATA/Assets/UI/HandsGesture/MicrosoftMixedAR_left_touch_controller.MFBX",
			Translate = Vector4(-6, 20, -15, 0),
			Rotate = Vector4(0.78, -0.2, 0.09),
			AnimationsList = {
				{
					Index = 0,
					ForcedDuration = 50,
					FriendlyName = "Neutral"
				},
				{
					Index = 1,
					FriendlyName = "ButtonMenu",
					HighlightableObjectNames = {
						"Obj_Menu"
					}
				},
				{
					Index = 2,
					FriendlyName = "ButtonSystem",
					HighlightableObjectNames = {
						"Obj_Windows"
					}
				},
				{
					Index = 3,
					FriendlyName = "Grip",
					HighlightableObjectNames = {
						"Obj_Grab"
					}
				},
				{
					Index = 4,
					FriendlyName = "Trigger",
					HighlightableObjectNames = {
						"Obj_Trigger"
					}
				},
				{
					Index = 5,
					FriendlyName = "JoystickClick",
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 6,
					FriendlyName = "JoystickNorth",
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 7,
					FriendlyName = "JoystickSouth",
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 8,
					FriendlyName = "JoystickWest",
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 9,
					FriendlyName = "JoystickEast",
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 0,
					FriendlyName = "JoystickNeutral",
					ForcedDuration = 50,
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 0,
					FriendlyName = "GripNeutral",
					HighlightableObjectNames = {
						"Obj_Grab"
					}
				}
			}
		},
		Right = {
			Scale = 2.5,
			FBX = "./DATA/Assets/UI/HandsGesture/MicrosoftMixedAR_right_touch_controller.MFBX",
			Translate = Vector4(6, 20, -15, 0),
			Rotate = Vector4(0.78, -0.2, 0.09),
			AnimationsList = {
				{
					Index = 0,
					ForcedDuration = 50,
					FriendlyName = "Neutral"
				},
				{
					Index = 1,
					FriendlyName = "ButtonMenu",
					HighlightableObjectNames = {
						"Obj_Menu"
					}
				},
				{
					Index = 2,
					FriendlyName = "ButtonSystem",
					HighlightableObjectNames = {
						"Obj_Windows"
					}
				},
				{
					Index = 3,
					FriendlyName = "Grip",
					HighlightableObjectNames = {
						"Obj_Grab"
					}
				},
				{
					Index = 4,
					FriendlyName = "Trigger",
					HighlightableObjectNames = {
						"Obj_Trigger"
					}
				},
				{
					Index = 5,
					FriendlyName = "JoystickClick",
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 6,
					FriendlyName = "JoystickNorth",
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 7,
					FriendlyName = "JoystickSouth",
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 8,
					FriendlyName = "JoystickWest",
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 9,
					FriendlyName = "JoystickEast",
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 0,
					FriendlyName = "JoystickNeutral",
					HighlightableObjectNames = {
						"Obj_Touch"
					}
				},
				{
					Index = 0,
					FriendlyName = "GripNeutral",
					HighlightableObjectNames = {
						"Obj_Grab"
					}
				}
			}
		}
	},
	PSPad = {
		Left = {
			Scale = 0.25,
			FBX = "./DATA/Assets/UI/HandsGesture/PSVR - left_touch_controller.MFBX",
			TextScale = 0.8,
			Translate = Vector4(10, -10, -15, 0),
			Rotate = Vector4(0.6, 0, 0),
			AnimationsList = {
				{
					Index = 0,
					ForcedDuration = 50,
					FriendlyName = "Neutral"
				},
				{
					Index = 1,
					FriendlyName = "ArrowDown",
					HighlightableObjectNames = {
						"ArrowDown"
					}
				},
				{
					Index = 2,
					FriendlyName = "ArrowLeft",
					HighlightableObjectNames = {
						"ArrowLeft"
					}
				},
				{
					Index = 3,
					FriendlyName = "ArrowRight",
					HighlightableObjectNames = {
						"ArrowRight"
					}
				},
				{
					Index = 4,
					FriendlyName = "ArrowUp",
					HighlightableObjectNames = {
						"ArrowUp"
					}
				},
				{
					Index = 5,
					FriendlyName = "ButtonC",
					HighlightableObjectNames = {
						"ButtonC"
					}
				},
				{
					Index = 6,
					FriendlyName = "ButtonL1",
					HighlightableObjectNames = {
						"ButtonL1"
					}
				},
				{
					Index = 7,
					FriendlyName = "ButtonL2",
					HighlightableObjectNames = {
						"ButtonL2"
					}
				},
				{
					Index = 8,
					FriendlyName = "ButtonOptions",
					HighlightableObjectNames = {
						"ButtonOptions"
					}
				},
				{
					Index = 9,
					FriendlyName = "ButtonPlaystation",
					HighlightableObjectNames = {
						"ButtonPlaystation"
					}
				},
				{
					Index = 10,
					FriendlyName = "ButtonR1",
					HighlightableObjectNames = {
						"ButtonR1"
					}
				},
				{
					Index = 11,
					FriendlyName = "ButtonR2",
					HighlightableObjectNames = {
						"ButtonR2"
					}
				},
				{
					Index = 12,
					FriendlyName = "ButtonS",
					HighlightableObjectNames = {
						"ButtonS"
					}
				},
				{
					Index = 13,
					FriendlyName = "ButtonShare",
					HighlightableObjectNames = {
						"ButtonShare"
					}
				},
				{
					Index = 14,
					FriendlyName = "ButtonT",
					HighlightableObjectNames = {
						"ButtonT"
					}
				},
				{
					Index = 15,
					FriendlyName = "ButtonX",
					HighlightableObjectNames = {
						"ButtonX"
					}
				},
				{
					Index = 16,
					FriendlyName = "LstickDown",
					HighlightableObjectNames = {
						"Lstick"
					}
				},
				{
					Index = 17,
					FriendlyName = "LstickLeft",
					HighlightableObjectNames = {
						"Lstick"
					}
				},
				{
					Index = 18,
					FriendlyName = "LstickRight",
					HighlightableObjectNames = {
						"Lstick"
					}
				},
				{
					Index = 19,
					FriendlyName = "LstickUp",
					HighlightableObjectNames = {
						"Lstick"
					}
				},
				{
					Index = 20,
					FriendlyName = "RstickDown",
					HighlightableObjectNames = {
						"Rstick"
					}
				},
				{
					Index = 21,
					FriendlyName = "RstickLeft",
					HighlightableObjectNames = {
						"Rstick"
					}
				},
				{
					Index = 22,
					FriendlyName = "RstickRight",
					HighlightableObjectNames = {
						"Rstick"
					}
				},
				{
					Index = 23,
					FriendlyName = "RstickUp",
					HighlightableObjectNames = {
						"Rstick"
					}
				},
				{
					Index = 24,
					FriendlyName = "Touchpad",
					HighlightableObjectNames = {
						"Touchpad"
					}
				},
				{
					Index = 25,
					FriendlyName = "LstickClick",
					HighlightableObjectNames = {
						"Lstick"
					}
				},
				{
					Index = 26,
					FriendlyName = "RstickClick",
					HighlightableObjectNames = {
						"Rstick"
					}
				},
				{
					Index = 27,
					NormalPlay = true,
					FriendlyName = "SixAxis",
					SpeedFactor = 0.3
				}
			}
		},
		Right = {
			Scale = 0.25,
			FBX = "./DATA/Assets/UI/HandsGesture/PSVR - right_touch_controller.MFBX",
			TextScale = 0.8,
			Translate = Vector4(-11, -10, -15, 0),
			Rotate = Vector4(0.6, 0, 0),
			AnimationsList = {
				{
					Index = 0,
					ForcedDuration = 50,
					FriendlyName = "Neutral"
				},
				{
					Index = 1,
					FriendlyName = "ArrowDown",
					HighlightableObjectNames = {
						"ArrowDown"
					}
				},
				{
					Index = 2,
					FriendlyName = "ArrowLeft",
					HighlightableObjectNames = {
						"ArrowLeft"
					}
				},
				{
					Index = 3,
					FriendlyName = "ArrowRight",
					HighlightableObjectNames = {
						"ArrowRight"
					}
				},
				{
					Index = 4,
					FriendlyName = "ArrowUp",
					HighlightableObjectNames = {
						"ArrowUp"
					}
				},
				{
					Index = 5,
					FriendlyName = "ButtonC",
					HighlightableObjectNames = {
						"ButtonC"
					}
				},
				{
					Index = 6,
					FriendlyName = "ButtonL1",
					HighlightableObjectNames = {
						"ButtonL1"
					}
				},
				{
					Index = 7,
					FriendlyName = "ButtonL2",
					HighlightableObjectNames = {
						"ButtonL2"
					}
				},
				{
					Index = 8,
					FriendlyName = "ButtonOptions",
					HighlightableObjectNames = {
						"ButtonOptions"
					}
				},
				{
					Index = 9,
					FriendlyName = "ButtonPlaystation",
					HighlightableObjectNames = {
						"ButtonPlaystation"
					}
				},
				{
					Index = 10,
					FriendlyName = "ButtonR1",
					HighlightableObjectNames = {
						"ButtonR1"
					}
				},
				{
					Index = 11,
					FriendlyName = "ButtonR2",
					HighlightableObjectNames = {
						"ButtonR2"
					}
				},
				{
					Index = 12,
					FriendlyName = "ButtonS",
					HighlightableObjectNames = {
						"ButtonS"
					}
				},
				{
					Index = 13,
					FriendlyName = "ButtonShare",
					HighlightableObjectNames = {
						"ButtonShare"
					}
				},
				{
					Index = 14,
					FriendlyName = "ButtonT",
					HighlightableObjectNames = {
						"ButtonT"
					}
				},
				{
					Index = 15,
					FriendlyName = "ButtonX",
					HighlightableObjectNames = {
						"ButtonX"
					}
				},
				{
					Index = 16,
					FriendlyName = "LstickDown",
					HighlightableObjectNames = {
						"Lstick"
					}
				},
				{
					Index = 17,
					FriendlyName = "LstickLeft",
					HighlightableObjectNames = {
						"Lstick"
					}
				},
				{
					Index = 18,
					FriendlyName = "LstickRight",
					HighlightableObjectNames = {
						"Lstick"
					}
				},
				{
					Index = 19,
					FriendlyName = "LstickUp",
					HighlightableObjectNames = {
						"Lstick"
					}
				},
				{
					Index = 20,
					FriendlyName = "RstickDown",
					HighlightableObjectNames = {
						"Rstick"
					}
				},
				{
					Index = 21,
					FriendlyName = "RstickLeft",
					HighlightableObjectNames = {
						"Rstick"
					}
				},
				{
					Index = 22,
					FriendlyName = "RstickRight",
					HighlightableObjectNames = {
						"Rstick"
					}
				},
				{
					Index = 23,
					FriendlyName = "RstickUp",
					HighlightableObjectNames = {
						"Rstick"
					}
				},
				{
					Index = 24,
					FriendlyName = "Touchpad",
					HighlightableObjectNames = {
						"Touchpad"
					}
				},
				{
					Index = 25,
					FriendlyName = "LstickClick",
					HighlightableObjectNames = {
						"Lstick"
					}
				},
				{
					Index = 26,
					FriendlyName = "RstickClick",
					HighlightableObjectNames = {
						"Rstick"
					}
				},
				{
					Index = 27,
					NormalPlay = true,
					FriendlyName = "SixAxis",
					SpeedFactor = 0.3
				}
			}
		}
	},
	PSMove = {
		Left = {
			Scale = 0.15,
			FBX = "./DATA/Assets/UI/HandsGesture/PSVR - psmove - left_touch_controller.MFBX",
			TextScale = 0.8,
			Translate = Vector4(-6, 20, -15, 0),
			Rotate = Vector4(0, 0, 0),
			AnimationsList = {
				{
					Index = 0,
					ForcedDuration = 50,
					FriendlyName = "Neutral"
				},
				{
					Index = 1,
					FriendlyName = "ButtonCircle",
					HighlightableObjectNames = {
						"bc"
					}
				},
				{
					Index = 2,
					FriendlyName = "ButtonSquare",
					HighlightableObjectNames = {
						"bs"
					}
				},
				{
					Index = 3,
					FriendlyName = "ButtonTriangle",
					HighlightableObjectNames = {
						"bt"
					}
				},
				{
					Index = 4,
					FriendlyName = "ButtonCross",
					HighlightableObjectNames = {
						"bx"
					}
				},
				{
					Index = 5,
					FriendlyName = "ButtonMove",
					HighlightableObjectNames = {
						"Move"
					}
				},
				{
					Index = 6,
					FriendlyName = "ButtonPlaystation",
					HighlightableObjectNames = {
						"Playstation"
					}
				},
				{
					Index = 7,
					FriendlyName = "ButtonSelect",
					HighlightableObjectNames = {
						"Select"
					}
				},
				{
					Index = 8,
					FriendlyName = "ButtonStart",
					HighlightableObjectNames = {
						"Start"
					}
				},
				{
					Index = 9,
					FriendlyName = "Trigger",
					HighlightableObjectNames = {
						"Trigger"
					}
				}
			}
		},
		Right = {
			Scale = 0.15,
			FBX = "./DATA/Assets/UI/HandsGesture/PSVR - psmove - right_touch_controller.MFBX",
			TextScale = 0.8,
			Translate = Vector4(6, 20, -15, 0),
			Rotate = Vector4(0, 0, 0),
			AnimationsList = {
				{
					Index = 0,
					ForcedDuration = 50,
					FriendlyName = "Neutral"
				},
				{
					Index = 1,
					FriendlyName = "ButtonCircle",
					HighlightableObjectNames = {
						"bc"
					}
				},
				{
					Index = 2,
					FriendlyName = "ButtonSquare",
					HighlightableObjectNames = {
						"bs"
					}
				},
				{
					Index = 3,
					FriendlyName = "ButtonTriangle",
					HighlightableObjectNames = {
						"bt"
					}
				},
				{
					Index = 4,
					FriendlyName = "ButtonCross",
					HighlightableObjectNames = {
						"bx"
					}
				},
				{
					Index = 5,
					FriendlyName = "ButtonMove",
					HighlightableObjectNames = {
						"Move"
					}
				},
				{
					Index = 6,
					FriendlyName = "ButtonPlaystation",
					HighlightableObjectNames = {
						"Playstation"
					}
				},
				{
					Index = 7,
					FriendlyName = "ButtonSelect",
					HighlightableObjectNames = {
						"Select"
					}
				},
				{
					Index = 8,
					FriendlyName = "ButtonStart",
					HighlightableObjectNames = {
						"Start"
					}
				},
				{
					Index = 9,
					FriendlyName = "Trigger",
					HighlightableObjectNames = {
						"Trigger"
					}
				}
			}
		}
	},
	Mode2D = {
		Center = {
			Translate = Vector4(-10, 0, -5, 0)
		}
	}
}
