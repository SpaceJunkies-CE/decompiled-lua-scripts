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
	JoyBoost = {
		OculusTouch = {
			Side = "Left",
			InvertSide = "Right",
			Left = {
				PlayList = {
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"JoystickNorth"
						},
						Arrow = {
							Scale = 0.75,
							EnableMove = false,
							Show = true,
							StartOffset = Vector4(3, 15, 4),
							EndOffset = Vector4(3, 0, 4)
						}
					},
					{
						CooldownDelay = 777,
						ResetStepTimer = false,
						AnimationNames = {
							"JoystickNorthDown"
						},
						Arrow = {
							CyclingCurve = false,
							MoveCurve = "ArrowClicJoy",
							Scale = 0.75,
							Show = true,
							StartOffset = Vector4(3, 15, 4),
							EndOffset = Vector4(3, 0, 4)
						}
					}
				},
				PlayerSlotHelper = {
					TextLocId = "TUTO_PressAndHold",
					AlignX = "left",
					Offset = Vector4(-10, -10, 0, 0)
				}
			},
			Right = {
				PlayList = {
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"JoystickNorth"
						},
						Arrow = {
							Scale = 0.75,
							EnableMove = false,
							Show = true,
							StartOffset = Vector4(-3, 15, 4),
							EndOffset = Vector4(-3, 0, 4)
						}
					},
					{
						CooldownDelay = 777,
						ResetStepTimer = false,
						AnimationNames = {
							"JoystickNorthDown"
						},
						Arrow = {
							CyclingCurve = false,
							MoveCurve = "ArrowClicJoy",
							Scale = 0.75,
							Show = true,
							StartOffset = Vector4(-3, 15, 4),
							EndOffset = Vector4(-3, 0, 4)
						}
					}
				},
				PlayerSlotHelper = {
					TextLocId = "TUTO_PressAndHold",
					AlignX = "right",
					Offset = Vector4(-10, -10, 0, 0)
				}
			}
		},
		HtcVive = {
			Side = "Left",
			InvertSide = "Right",
			Left = {
				PlayList = {
					{
						CooldownDelay = 600,
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelay = 1000,
						AnimationNames = {
							"JoystickClick"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Center",
							Max = 1.25
						}
					}
				},
				PlayerSlotHelper = {
					TextLocId = "TUTO_PressAndHold",
					AlignX = "left",
					Offset = Vector4(-10, -10, 0, 0)
				}
			},
			Right = {
				PlayList = {
					{
						CooldownDelay = 600,
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelay = 1000,
						AnimationNames = {
							"JoystickClick"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Center",
							Max = 1.25
						}
					}
				},
				PlayerSlotHelper = {
					TextLocId = "TUTO_PressAndHold",
					AlignX = "right",
					Offset = Vector4(-8, -10, 0, 0)
				}
			}
		},
		MicrosoftMixedAR = {
			Side = "Left",
			InvertSide = "Right",
			Left = {
				PlayList = {
					{
						CooldownDelay = 1000,
						AnimationNames = {
							"JoystickClick"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Center",
							Max = 1.25
						}
					}
				},
				PlayerSlotHelper = {
					TextLocId = "TUTO_PressAndHold",
					AlignX = "left",
					Offset = Vector4(-15, -5, 0, 0)
				}
			},
			Right = {
				PlayList = {
					{
						CooldownDelay = 1000,
						AnimationNames = {
							"JoystickClick"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Center",
							Max = 1.25
						}
					}
				},
				PlayerSlotHelper = {
					TextLocId = "TUTO_PressAndHold",
					AlignX = "right",
					Offset = Vector4(-5, -5, 0, 0)
				}
			}
		},
		PSPad = {
			Side = "Left",
			Left = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(-0.3, 0, 0),
				PlayList = {
					{
						CooldownDelay = 1000,
						AnimationNames = {
							"LstickClick"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					TextLocId = "TUTO_PressAndHold",
					Offset = Vector4(-10, 21, -5, 0)
				}
			}
		},
		PSMove = {
			Side = "Left",
			InvertSide = "Right",
			Left = {
				PlayList = {
					{
						CooldownDelay = 600,
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelay = 100,
						AnimationNames = {
							"ButtonSquare"
						}
					},
					{
						CooldownDelay = 100,
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelay = 1000,
						AnimationNames = {
							"ButtonSquare"
						}
					}
				},
				PlayerSlotHelper = {
					AlignX = "left",
					TextLocId = "TUTO_DoubleTapAndHold",
					TextArg = "Square",
					Offset = Vector4(-6, 2, 0, 0)
				}
			},
			Right = {
				PlayList = {
					{
						CooldownDelay = 600,
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelay = 100,
						AnimationNames = {
							"ButtonSquare"
						}
					},
					{
						CooldownDelay = 100,
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelay = 1000,
						AnimationNames = {
							"ButtonSquare"
						}
					}
				},
				PlayerSlotHelper = {
					AlignX = "right",
					TextLocId = "TUTO_DoubleTapAndHold",
					TextArg = "Square",
					Offset = Vector4(-14, 2, 0, 0)
				}
			}
		},
		Mode2D = {
			Side = "Center",
			Center = {
				PlayerSlotHelper = {
					Input = 7,
					TextLocId = "TUTO_PressToBoost"
				}
			}
		}
	},
	LookThenGrab = {
		OculusTouch = {
			SelectSubAction = "LookThenGrabSelect",
			LookAtLeft = {
				PlayerSlotHelper = {
					Slot = 2,
					TextLocId = "TUTO_LOOKDOWN"
				},
				Arrow = {
					Slot = 2,
					Show = true
				}
			},
			GrabLeft = {
				PlayList = {
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					},
					{
						CooldownDelayFunction = "GrabCoolDown",
						AnimationNames = {
							"Grip"
						},
						OutlineMask = {
							Speed = 0.006,
							Max = 1.25
						}
					},
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					}
				},
				PlayerSlotHelper = {
					ShowWeaponPulse = true,
					TextLocId = "TUTO_GRAB",
					Slot = 2,
					Offset = Vector4(-10, -15, 0, 0)
				}
			},
			LookAtRight = {
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_LOOKDOWN"
				},
				Arrow = {
					Slot = 1,
					Show = true
				}
			},
			GrabRight = {
				PlayList = {
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelayFunction = "GrabCoolDown",
						AnimationNames = {
							"Grip"
						}
					},
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					ShowWeaponPulse = true,
					Slot = 1,
					TextLocId = "TUTO_GRAB",
					AlignX = "right",
					Offset = Vector4(-10, -10, 0, 0)
				}
			}
		},
		HtcVive = {
			SelectSubAction = "LookThenGrabSelect",
			LookAtLeft = {
				PlayerSlotHelper = {
					Slot = 2,
					TextLocId = "TUTO_LOOKDOWN"
				},
				Arrow = {
					Slot = 2,
					Show = true
				}
			},
			GrabLeft = {
				PlayList = {
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					},
					{
						CooldownDelayFunction = "GrabCoolDown",
						AnimationNames = {
							"Grip"
						},
						OutlineMask = {
							Speed = 0.006,
							Max = 1.25
						}
					},
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					}
				},
				PlayerSlotHelper = {
					ShowWeaponPulse = true,
					TextLocId = "TUTO_GRAB",
					Slot = 2,
					Offset = Vector4(-10, -15, 0, 0)
				}
			},
			LookAtRight = {
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_LOOKDOWN"
				},
				Arrow = {
					Slot = 1,
					Show = true
				}
			},
			GrabRight = {
				PlayList = {
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					},
					{
						CooldownDelayFunction = "GrabCoolDown",
						AnimationNames = {
							"Grip"
						},
						OutlineMask = {
							Speed = 0.006,
							Max = 1.25
						}
					},
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					}
				},
				PlayerSlotHelper = {
					ShowWeaponPulse = true,
					TextLocId = "TUTO_GRAB",
					Slot = 1,
					Offset = Vector4(-10, -15, 0, 0)
				}
			}
		},
		MicrosoftMixedAR = {
			SelectSubAction = "LookThenGrabSelect",
			LookAtLeft = {
				PlayerSlotHelper = {
					Slot = 2,
					TextLocId = "TUTO_LOOKDOWN"
				},
				Arrow = {
					Slot = 2,
					Show = true
				}
			},
			GrabLeft = {
				PlayList = {
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					},
					{
						CooldownDelayFunction = "GrabCoolDown",
						AnimationNames = {
							"Grip"
						},
						OutlineMask = {
							Speed = 0.006,
							Max = 1.25
						}
					},
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					}
				},
				PlayerSlotHelper = {
					ShowWeaponPulse = true,
					TextLocId = "TUTO_GRAB",
					Slot = 2,
					Offset = Vector4(-10, -15, 0, 0)
				}
			},
			LookAtRight = {
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_LOOKDOWN"
				},
				Arrow = {
					Slot = 1,
					Show = true
				}
			},
			GrabRight = {
				PlayList = {
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					},
					{
						CooldownDelayFunction = "GrabCoolDown",
						AnimationNames = {
							"Grip"
						},
						OutlineMask = {
							Speed = 0.006,
							Max = 1.25
						}
					},
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					}
				},
				PlayerSlotHelper = {
					ShowWeaponPulse = true,
					TextLocId = "TUTO_GRAB",
					Slot = 1,
					Offset = Vector4(-10, -15, 0, 0)
				}
			}
		},
		PSPad = {
			SelectSubAction = "LookThenGrabSelect",
			GrabLeft = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(1.1, 0, 0),
				PlayList = {
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelayFunction = "GrabCoolDown",
						AnimationNames = {
							"ButtonL2"
						}
					},
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					ShowWeaponPulse = true,
					Slot = 2,
					TextArg = "L2",
					TextLocId = "CTRL_Grab_icon",
					Offset = Vector4(-9, 20, 0, 0)
				}
			},
			GrabRight = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(1.1, 0, 0),
				PlayList = {
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelayFunction = "GrabCoolDown",
						AnimationNames = {
							"ButtonR2"
						}
					},
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					ShowWeaponPulse = true,
					Slot = 1,
					TextArg = "R2",
					TextLocId = "CTRL_Grab_icon",
					Offset = Vector4(-9, 20, 0, 0)
				}
			}
		},
		PSMove = {
			SelectSubAction = "LookThenGrabSelect",
			LookAtLeft = {
				PlayerSlotHelper = {
					Slot = 2,
					TextLocId = "TUTO_LOOKDOWN",
					Offset = Vector4(-15, 10, 0, 0)
				},
				Arrow = {
					Slot = 2,
					Show = true
				}
			},
			GrabLeft = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(0, -2.1, 0),
				PlayList = {
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					},
					{
						CooldownDelayFunction = "GrabCoolDown",
						AnimationNames = {
							"Trigger"
						},
						OutlineMask = {
							Speed = 0.006,
							Max = 1.25
						}
					},
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					}
				},
				PlayerSlotHelper = {
					ShowWeaponPulse = true,
					TextLocId = "TUTO_GRAB",
					Slot = 2,
					Offset = Vector4(18, 10, 0, 0)
				}
			},
			LookAtRight = {
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_LOOKDOWN",
					Offset = Vector4(-22, 10, 0, 0)
				},
				Arrow = {
					Slot = 1,
					Show = true
				}
			},
			GrabRight = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(0, 2.1, 0),
				PlayList = {
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					},
					{
						CooldownDelayFunction = "GrabCoolDown",
						AnimationNames = {
							"Trigger"
						},
						OutlineMask = {
							Speed = 0.006,
							Max = 1.25
						}
					},
					{
						CooldownDelay = 50,
						AnimationNames = {
							"Neutral"
						},
						OutlineMask = {
							Speed = 0
						}
					}
				},
				PlayerSlotHelper = {
					ShowWeaponPulse = true,
					TextLocId = "TUTO_GRAB",
					Slot = 1,
					Offset = Vector4(-18, 10, 0, 0)
				}
			}
		},
		Mode2D = {
			Side = "Center",
			Center = {
				PlayerSlotHelper = {
					Input = 9,
					TextLocId = "TUTO_PressToUnholster"
				}
			}
		}
	},
	Grab = {
		OculusTouch = {
			Side = "Right",
			InvertSide = "Left",
			Left = {
				PlayList = {
					{
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelay = 500,
						AnimationNames = {
							"Grip"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 2,
					TextLocId = "TUTO_GRAB",
					AlignX = "left",
					Offset = Vector4(-10, -12, 0, 0)
				}
			},
			Right = {
				PlayList = {
					{
						AnimationNames = {
							"Neutral"
						}
					},
					{
						CooldownDelay = 500,
						AnimationNames = {
							"Grip"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_GRAB",
					AlignX = "right",
					Offset = Vector4(-10, -10, 0, 0)
				}
			}
		},
		HtcVive = {
			Side = "Right",
			InvertSide = "Left",
			Left = {
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"Grip"
						},
						OutlineMask = {
							Speed = 0.006,
							Max = 1.25
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_GRAB",
					Offset = Vector4(-10, -15, 0, 0)
				}
			},
			Right = {
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"Grip"
						},
						OutlineMask = {
							Speed = 0.006,
							Max = 1.25
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_GRAB",
					Offset = Vector4(-10, -15, 0, 0)
				}
			}
		},
		MicrosoftMixedAR = {
			Side = "Right",
			InvertSide = "Left",
			Left = {
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"Grip"
						},
						OutlineMask = {
							Speed = 0.006,
							Max = 1.25
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_GRAB",
					Offset = Vector4(-10, -15, 0, 0)
				}
			},
			Right = {
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"Grip"
						},
						OutlineMask = {
							Speed = 0.006,
							Max = 1.25
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_GRAB",
					Offset = Vector4(-10, -15, 0, 0)
				}
			}
		},
		PSPad = {
			Side = "Right",
			Left = {
				RandomMove = false,
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"ButtonL2"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "CTRL_Grab_icon",
					TextArg = "L2",
					Offset = Vector4(-10, -15, 0, 0)
				}
			},
			Right = {
				RandomMove = false,
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"ButtonR2"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "CTRL_Grab_icon",
					TextArg = "R2",
					Offset = Vector4(-10, -15, 0, 0)
				}
			}
		},
		PSMove = {
			Side = "Right",
			InvertSide = "Left",
			Left = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(0, -2.1, 0),
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"Trigger"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_GRAB",
					Offset = Vector4(-10, -15, 0, 0)
				}
			},
			Right = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(0, 2.1, 0),
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"Trigger"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_GRAB",
					Offset = Vector4(-10, -15, 0, 0)
				}
			}
		}
	},
	Move = {
		OculusTouch = {
			Side = "Left",
			InvertSide = "Right",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 600,
						ResetStepTimer = false,
						AnimationNames = {
							"JoystickNorth"
						}
					},
					{
						CooldownDelay = 600,
						ResetStepTimer = false,
						AnimationNames = {
							"JoystickSouth"
						}
					},
					{
						CooldownDelay = 600,
						ResetStepTimer = false,
						AnimationNames = {
							"JoystickEast"
						}
					},
					{
						CooldownDelay = 600,
						ResetStepTimer = false,
						AnimationNames = {
							"JoystickWest"
						}
					}
				}
			}
		},
		HtcVive = {
			Side = "Left",
			InvertSide = "Right",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 600,
						AnimationNames = {
							"JoystickNorth"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Up",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"JoystickSouth"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Down",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"JoystickEast"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Right",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"JoystickWest"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Left",
							Max = 1.25
						}
					}
				}
			}
		},
		MicrosoftMixedAR = {
			Side = "Left",
			InvertSide = "Right",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 600,
						AnimationNames = {
							"JoystickNorth"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Up",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"JoystickSouth"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Down",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"JoystickEast"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Right",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"JoystickWest"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Left",
							Max = 1.25
						}
					}
				}
			}
		},
		PSPad = {
			Side = "Left",
			Left = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(0, 0, 0),
				PlayList = {
					{
						CooldownDelay = 600,
						AnimationNames = {
							"LstickUp"
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"LstickDown"
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"LstickLeft"
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"LstickRight"
						}
					}
				}
			}
		},
		PSMove = {
			Side = "Left",
			InvertSide = "Right",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 600,
						AnimationNames = {
							"ButtonSquare"
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"ButtonCross"
						}
					}
				}
			}
		},
		Mode2D = {
			Side = "Center",
			Center = {
				PlayerSlotHelper = {
					TextLocId = "TUTO_PressToMove",
					Input = {
						1,
						2,
						3,
						4
					}
				}
			}
		}
	},
	MoveUp = {
		OculusTouch = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 800,
						AnimationNames = {
							"JoystickNorth"
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		HtcVive = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 800,
						AnimationNames = {
							"JoystickNorth"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Up",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		MicrosoftMixedAR = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 800,
						AnimationNames = {
							"JoystickNorth"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Up",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		PSPad = {
			Side = "Left",
			Left = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(0, 0, 0),
				PlayList = {
					{
						CooldownDelay = 800,
						AnimationNames = {
							"RstickUp"
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		PSMove = {
			Side = "Left",
			InvertSide = "Right",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 600,
						AnimationNames = {
							"ButtonTriangle"
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"ButtonCircle"
						}
					}
				}
			}
		},
		Mode2D = {
			Side = "Center",
			Center = {
				PlayerSlotHelper = {
					TextLocId = "TUTO_PressToMoveUpAndDown",
					Input = {
						5,
						6
					}
				}
			}
		}
	},
	MoveRight_Left = {
		PSMove = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 600,
						AnimationNames = {
							"ButtonCross"
						}
					},
					{
						CooldownDelay = 600,
						AnimationNames = {
							"ButtonCircle"
						}
					}
				}
			}
		}
	},
	DropWeapon = {
		PSPad = {
			SelectSubAction = "DropWeaponSelect",
			Left = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(1.1, 0, 0),
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"ButtonL1"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "CTRL_Throw",
					TextArg = "L1",
					Offset = Vector4(-10, -5, 0, 0)
				}
			},
			Right = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(1.1, 0, 0),
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"ButtonR1"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 2,
					TextLocId = "CTRL_Throw",
					TextArg = "R1",
					Offset = Vector4(-10, -5, 0, 0)
				}
			}
		},
		PSMove = {
			SelectSubAction = "DropWeaponSelect",
			Left = {
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"ButtonMove"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "CTRL_Throw",
					AlignX = "left",
					Offset = Vector4(-6, 11.5, 0, 0)
				}
			},
			Right = {
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"ButtonMove"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 2,
					TextLocId = "CTRL_Throw",
					AlignX = "right",
					Offset = Vector4(-14, 11.5, 0, 0)
				}
			}
		}
	},
	SixAxis = {
		PSPad = {
			Side = "Left",
			Left = {
				RandomMove = false,
				PlayList = {
					{
						CooldownDelay = 1,
						AnimationNames = {
							"SixAxis"
						}
					}
				},
				PlayerSlotHelper = {
					TextLocId = "TUTO_AIMANDSHOOT",
					Offset = Vector4(-10, -5, 0, 0)
				}
			}
		}
	},
	OpenWatch = {
		PSPad = {
			SelectSubAction = "OpenWatchSelect",
			SelectSubActionParams = {
				TimerOn = 5000,
				TimerBeforeFirstOn = 4000,
				TimerOff = 4000
			},
			Action = {
				RandomMove = false,
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"Touchpad"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "TUTO_OPENWATCH",
					Offset = Vector4(-10, -5, 0, 0)
				}
			}
		},
		Mode2D = {
			Side = "Center",
			SelectSubAction = "OpenWatchSelect",
			SelectSubActionParams = {
				TimerOn = 5000,
				TimerBeforeFirstOn = 4000,
				TimerOff = 4000
			},
			Action = {
				PlayerSlotHelper = {
					Input = 8,
					TextLocId = "TUTO_PressToOpenWatch"
				}
			}
		}
	},
	GrabSpawner = {
		Mode2D = {
			Side = "Center",
			Center = {
				PlayerSlotHelper = {
					Input = 13,
					TextLocId = "TUTO_PressToGrab"
				}
			}
		}
	},
	SnapRotate_Right = {
		OculusTouch = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 200,
						AnimationNames = {
							"JoystickEast"
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		HtcVive = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 200,
						AnimationNames = {
							"JoystickEast"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Right",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		MicrosoftMixedAR = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 200,
						AnimationNames = {
							"JoystickEast"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Right",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		PSPad = {
			Side = "Left",
			Left = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(-0.3, 0, 0),
				PlayList = {
					{
						CooldownDelay = 200,
						AnimationNames = {
							"RstickRight"
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		PSMove = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 200,
						AnimationNames = {
							"ButtonTriangle"
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		}
	},
	SnapRotate_Left = {
		OculusTouch = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 200,
						AnimationNames = {
							"JoystickWest"
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		HtcVive = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 200,
						AnimationNames = {
							"JoystickWest"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Left",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		MicrosoftMixedAR = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 200,
						AnimationNames = {
							"JoystickWest"
						},
						OutlineMask = {
							Speed = 0.006,
							Texture = "Left",
							Max = 1.25
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		PSPad = {
			Side = "Left",
			Left = {
				RandomMove = false,
				Offset_EulerAngles = Vector4(-0.3, 0, 0),
				PlayList = {
					{
						CooldownDelay = 200,
						AnimationNames = {
							"RstickLeft"
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		},
		PSMove = {
			Side = "Right",
			InvertSide = "Left",
			LeftRight = {
				PlayList = {
					{
						CooldownDelay = 200,
						AnimationNames = {
							"ButtonSquare"
						}
					},
					{
						CooldownDelay = 400,
						AnimationNames = {
							"Neutral"
						}
					}
				}
			}
		}
	},
	ReleaseWeapon = {
		PSPad = {
			SelectSubAction = "DropWeaponSelect",
			Left = {
				Scale = 1.1,
				RandomMove = false,
				Offset_EulerAngles = Vector4(1, 0, 0),
				Offset_Pos = Vector4(0, 60, 13, 0),
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"ButtonL1"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "CTRL_Release",
					TextArg = "L1",
					Offset = Vector4(-8, 22, 0, 0)
				}
			},
			Right = {
				Scale = 1.1,
				RandomMove = false,
				Offset_EulerAngles = Vector4(1, 0, 0),
				Offset_Pos = Vector4(0, 60, 13, 0),
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"ButtonR1"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "CTRL_Release",
					TextArg = "R1",
					Offset = Vector4(-8, 22, 0, 0)
				}
			}
		},
		PSMove = {
			SelectSubAction = "DropWeaponSelect",
			Left = {
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"ButtonMove"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 1,
					TextLocId = "CTRL_Release",
					AlignX = "left",
					Offset = Vector4(-6, 11.5, 0, 0)
				}
			},
			Right = {
				PlayList = {
					{
						CooldownDelay = 500,
						AnimationNames = {
							"ButtonMove"
						}
					},
					{
						CooldownDelay = 200,
						AnimationNames = {
							"Neutral"
						}
					}
				},
				PlayerSlotHelper = {
					Slot = 2,
					TextLocId = "CTRL_Release",
					AlignX = "right",
					Offset = Vector4(-14, 11.5, 0, 0)
				}
			}
		}
	}
}
