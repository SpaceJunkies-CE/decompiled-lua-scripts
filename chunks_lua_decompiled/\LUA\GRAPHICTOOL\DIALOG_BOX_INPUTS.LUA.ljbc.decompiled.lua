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

IsPadMode = INPUT_IsPadMode()
Inputs = {}

function InitInput()
	Inputs = {
		UseStick = false,
		PadEmulatePointer = false,
		UseMouse = true,
		OnlyOne3DStick_Current = 0,
		UseStatic = false,
		UseDynamic = true,
		UseOnlyOne3DStick = true,
		UseKeyboard = false,
		UsePad = IsPadMode,
		UseStickUntilPointer = not IsPadMode,
		UsePointer = not IsPadMode,
		AimStickPressed = {
			false,
			false
		},
		AimStickJustPressed = {
			false,
			false
		},
		LeftStick = {
			Previous = Vector2(0, 0)
		},
		RightStick = {
			Previous = Vector2(0, 0)
		},
		PadLeftStick = {
			Previous = Vector2(0, 0)
		},
		PadRightStick = {
			Previous = Vector2(0, 0)
		}
	}

	ResetInput()
end

function ResetInput()
	Inputs.JustUp = false
	Inputs.JustDown = false
	Inputs.JustLeft = false
	Inputs.JustRight = false
	Inputs.StaticTrigger = false
	Inputs.StaticTabChange = 0
	Inputs.StaticScrollJustUp = false
	Inputs.StaticScrollJustDown = false
	Inputs.StaticScrollJustLeft = false
	Inputs.StaticScrollJustRight = false
	Inputs.StaticScroll = Vector2(0, 0)
end

function InputPointersAllowedForDialogBox(db)
	if not db then
		return false, false
	end

	if not db.AllowInteraction then
		return false, false
	end

	if db.Id and DBStates[db.Id] and (DBStates[db.Id].Closing or DBStates[db.Id].Opening) then
		return false, false
	end

	local left = db.AllowLeftTouch == nil or db.AllowLeftTouch
	local right = db.AllowRightTouch == nil or db.AllowRightTouch

	return left, right
end

function StickTrigger(hand, db)
	if db then
		local state = DBStates[db.Id]

		if state and (state.Opening or state.Closing) then
			return false
		end
	end

	if _CScript.S097514829923711943842848023498570() == 3 then
		if INPUT_IsButtonJustPressed(hand, 8) then
			return true
		end
	else
		if INPUT_IsButtonJustPressed(hand, 1) then
			return true
		end

		if INPUT_IsButtonJustPressed(hand, 2) then
			return true
		end

		if INPUT_IsButtonJustPressed(hand, 4) then
			return true
		end
	end

	return false
end

function UpdateInput(leftTouch, rightTouch, db)
	newPadMode = INPUT_IsPadMode()

	if newPadMode ~= IsPadMode then
		IsPadMode = newPadMode

		InitInput()
	end

	ResetInput()

	Inputs.UseDynamic = db and db.AllowInteraction
	Inputs.UseStatic = false
	local useKeyboard = Inputs.UseKeyboard
	local useMouse = Inputs.UseMouse
	local usePad = Inputs.UsePad
	local useStick = Inputs.UseStick
	local usePointer = Inputs.UsePointer

	if db and db.Inputs then
		local inputMod = db.Inputs

		if inputMod.UseKeyboard ~= nil then
			useKeyboard = inputMod.UseKeyboard
		end

		if inputMod.UseMouse ~= nil then
			useMouse = inputMod.UseMouse
		end

		if inputMod.UsePad ~= nil then
			usePad = inputMod.UsePad
		end

		if inputMod.UseStick ~= nil then
			useStick = inputMod.UseStick
		end
	end

	if useKeyboard then
		UpdateKeyboard()
	end

	if usePad then
		Inputs.UseStatic = true

		UpdatePad()
	end

	if Inputs.UseStickUntilPointer then
		if not db then
			useStick = true
		else
			local state = DBStates[db.Id]
			useStick = not state and true or state.DynCursorHover == nil
		end
	end

	if useStick then
		Inputs.UseStatic = true

		UpdateInputStick(Inputs.LeftStick, INPUT_StickGet(1), "Just")
		UpdateInputStick(Inputs.RightStick, INPUT_StickGet(2), "Just")

		Inputs.StaticTrigger = Inputs.StaticTrigger or StickTrigger(1, db) or StickTrigger(2, db)
	end

	local enabled = false

	if Inputs.UseStatic and useMouse then
		local position = _CScript.S0329111034408937069552850234985703()
		local buttons = _CScript.S0328020060307448756251610234985703984251()
		enabled = (Inputs.MousePosition ~= nil and Inputs.MouseButtons ~= nil or false) and (Inputs.MousePosition ~= position or Inputs.MouseButtons ~= buttons)
		Inputs.MousePosition = position
		Inputs.MouseButtons = buttons
		Inputs.MouseScroll = _CScript.S034507634638457621487768023498570()
	end

	if enabled then
		Inputs.MouseEnabled = true
		Inputs.MouseEnabledCounter = 30
	elseif Inputs.MouseEnabled then
		Inputs.MouseEnabledCounter = Inputs.MouseEnabledCounter - 1

		if Inputs.MouseEnabledCounter <= 0 then
			Inputs.MouseEnabled = false
		end
	end

	if usePointer then
		local allowStick = {
			leftTouch,
			rightTouch
		}

		for i = 1, 2 do
			local pressed = allowStick[i] and (INPUT_IsButtonPressed(i, 8) or INPUT_IsButtonPressed(i, 1))
			Inputs.AimStickJustPressed[i] = not Inputs.AimStickPressed[i] and pressed
			Inputs.AimStickPressed[i] = pressed
		end

		if Inputs.UseOnlyOne3DStick and (leftTouch or rightTouch) then
			local newCurrent = 0
			local current = Inputs.OnlyOne3DStick_Current

			if current > 0 and not allowStick[current] then
				current = 0
			end

			if current == 1 or current == 2 then
				local other = 3 - current

				if allowStick[other] and INPUT_IsControllerManipulated(other) then
					newCurrent = other
				elseif not INPUT_IsControllerInHand(current) then
					Inputs.OnlyOne3DStick_Current = 0
					Inputs.AimStickJustPressed = {
						false,
						false
					}

					return
				end
			else
				local first = 2
				local second = 1

				if Info3D.LeftHanded then
					first = 1
					second = 2
				end

				if allowStick[first] and (INPUT_IsControllerManipulated(first) or Inputs.AimStickJustPressed[first]) then
					newCurrent = first
				elseif allowStick[second] and (INPUT_IsControllerManipulated(second) or Inputs.AimStickJustPressed[second]) then
					newCurrent = second
				elseif allowStick[first] and INPUT_IsControllerInHand(first) then
					newCurrent = first
				end
			end

			if newCurrent ~= 0 then
				if current ~= 0 and db and db.AllowInteraction then
					INPUT_RumbleSet(newCurrent, 10, 50)
				end

				Inputs.OnlyOne3DStick_Current = newCurrent
				Inputs.AimStickJustPressed = {
					false,
					false
				}
			end
		end
	end
end

function HasStaticInput()
	return Inputs.JustDown or Inputs.JustUp or Inputs.JustLeft or Inputs.JustRight
end

function GetStaticInputDir()
	if Inputs.JustDown then
		return Vector2(0, -1)
	end

	if Inputs.JustUp then
		return Vector2(0, 1)
	end

	if Inputs.JustLeft then
		return Vector2(-1, 0)
	end

	if Inputs.JustRight then
		return Vector2(1, 0)
	end

	return Vector2(0, 0)
end

function GetRefPoint(box, dir)
	local ratio = (dir * 0.9 + Vector2(1, 1)) / 2
	result = Vector2(box.x, box.y)
	result2 = Vector2((box.z - box.x) * ratio.x, (box.w - box.y) * ratio.y)

	return result + result2
end

function DoStaticInput()
	if Inputs.UseStatic and (Inputs.StaticScroll.x ~= 0 or Inputs.StaticScroll.y ~= 0) and CurrentDB and CurrentDB.Callback and CurrentDB.Callback.DoStaticScrollInput then
		nextid = _EngineFuncs[359](CurrentDB.Callback.LuaIndex, Content.Callback.DoStaticScrollInput, Inputs.StaticScroll)
	end

	if Inputs.UseStatic and HasStaticInput() and CurrentDBState and CurrentDBState.CurrentStaticId then
		local curid = CurrentDBState.CurrentStaticId
		local selectedItem = CurrentDBState.DrawItems[curid]

		if selectedItem then
			local this = selectedItem.Content
			local nextid = nil
			local dir = GetStaticInputDir()

			if CurrentDB.Callback and CurrentDB.Callback.DoStaticInput then
				nextid = _EngineFuncs[359](CurrentDB.Callback.LuaIndex, Content.Callback.DoStaticInput, curid, dir, Inputs)
			end

			if nextid == nil and Template[this.Class].DoStaticInput and Template[this.Class].DoStaticInput(this) then
				return
			end

			if nextid == nil and this.DoStaticInput then
				nextid = this:DoStaticInput()
			end

			if nextid == nil then
				if Inputs.JustDown and this.NavDownId then
					if this.NavDownId ~= "nonav" then
						nextid = this.NavDownId
					end
				elseif Inputs.JustUp and this.NavUpId then
					if this.NavUpId ~= "nonav" then
						nextid = this.NavUpId
					end
				elseif Inputs.JustLeft and this.NavLeftId then
					if this.NavLeftId ~= "nonav" then
						nextid = this.NavLeftId
					end
				elseif Inputs.JustRight and this.NavRightId then
					if this.NavRightId ~= "nonav" then
						nextid = this.NavRightId
					end
				else
					local bestvalue = 10000
					local centerref = GetRefPoint(selectedItem.DrawBox, dir)
					dir = dir * -1

					for id, info in pairs(CurrentDBState.DrawItems) do
						if id ~= curid and not info.Content.CannotBeSelectedId then
							local center = GetRefPoint(info.DrawBox, dir)
							local diff = center - centerref
							local value = -diff.x * dir.x - diff.y * dir.y

							if value >= 0 then
								value = math.abs(diff.x) + math.abs(diff.y)

								if bestvalue > value then
									bestvalue = value
									nextid = id

									if info.Content and info.Content.NavReplaceId then
										nextid = info.Content.NavReplaceId
									end
								end
							end
						end
					end
				end
			end

			if nextid then
				CurrentDBState.CurrentStaticId = nextid
				CurrentDBState.CurrentStaticX = 0.5
				CurrentDBState.CurrentStaticY = 0.5
				local info = CurrentDBState.DrawItems[nextid]

				if info then
					local class = info.Content.Class

					if Template[class].GotFocusByStaticInput then
						Template[class].GotFocusByStaticInput(info.Content, dir)
					end

					local cb = info.Content.Callback

					if cb and cb.OnGotStaticFocus then
						_EngineFuncs[359](cb.LuaIndex, cb.OnGotStaticFocus, cb.Param, nextid)
					end
				end
			end
		end
	end
end

function UpdateInputStickDir(stick, dir, value, toinput)
	local justnow = false

	if value then
		if not stick[dir] then
			justnow = true
			stick[dir .. "Timer"] = 400
			stick[dir .. "Count"] = 0
		else
			stick[dir .. "Timer"] = stick[dir .. "Timer"] - _CScript.S0920048163272665575829650234985703984()

			if stick[dir .. "Timer"] < 0 then
				justnow = true
				stick[dir .. "Count"] = math.min(10, stick[dir .. "Count"] + 1)
				local x = stick[dir .. "Count"]
				stick[dir .. "Timer"] = 100 * (1 + 0.0036 * (x * x * x / 3 - 5.5 * x * x))
			end
		end
	end

	stick[dir] = value
	Inputs[toinput .. dir] = Inputs[toinput .. dir] or justnow
	Inputs[toinput .. dir .. "First"] = stick[dir .. "Count"] == 0
end

function UpdateInputStick(stick, value, toinput)
	value = value or Vector2()

	UpdateInputStickDir(stick, "Down", value.y < -0.8, toinput)
	UpdateInputStickDir(stick, "Up", value.y > 0.8, toinput)
	UpdateInputStickDir(stick, "Left", value.x < -0.8, toinput)
	UpdateInputStickDir(stick, "Right", value.x > 0.8, toinput)

	stick.Previous = value * 1
end

function GenerateMoveFromKey(var, up, down)
	local dy = 0

	if _CScript.S03480507761163385607547702349857039842(up) then
		dy = dy + 1
	end

	if _CScript.S03480507761163385607547702349857039842(down) then
		dy = dy - 1
	end

	if not Inputs[var] then
		Inputs[var] = Vector2(0, 0)
	end

	if Inputs[var].y ~= 0 and Inputs[var].y * dy <= 0 then
		Inputs[var].y = 0
	else
		Inputs[var].y = Inputs[var].y * 0.99 + dy * 0.01
	end
end

function UpdateKeyboard()
	Inputs.UseStatic = true
	Inputs.JustDown = Inputs.JustDown or _CScript.S034708515391092310624239023498570398425146(40)
	Inputs.JustUp = Inputs.JustUp or _CScript.S034708515391092310624239023498570398425146(38)
	Inputs.JustLeft = Inputs.JustLeft or _CScript.S034708515391092310624239023498570398425146(37)
	Inputs.JustRight = Inputs.JustRight or _CScript.S034708515391092310624239023498570398425146(39)
	Inputs.StaticTrigger = Inputs.StaticTrigger or _CScript.S034708515391092310624239023498570398425146(13)

	if _CScript.S034708515391092310624239023498570398425146(9) then
		Inputs.StaticTabChange = _CScript.S03480507761163385607547702349857039842(16) and -1 or 1
	end

	GenerateMoveFromKey("KeyScroll", 33, 34)

	Inputs.StaticScroll = Inputs.StaticScroll + Inputs.KeyScroll
end

function EmulatePointerWithPad()
	return Inputs.PadEmulatePointer and not Display2D()
end

function GetPadStickValue(pad)
	value = _CScript.S03420257366697747288966602349857(pad)

	if value.x < -0.2 then
		value.x = (value.x + 0.2) / 0.8
	elseif value.x <= 0.2 then
		value.x = 0
	else
		value.x = (value.x - 0.2) / 0.8
	end

	if value.y < -0.2 then
		value.y = (value.y + 0.2) / 0.8
	elseif value.y <= 0.2 then
		value.y = 0
	else
		value.y = (value.y - 0.2) / 0.8
	end

	return value
end

function UpdatePad()
	local pad0 = GetPadStickValue(0)
	local pad1 = GetPadStickValue(1)
	Inputs.UseStatic = true

	if EmulatePointerWithPad() then
		if Info3D.CursorStatic then
			local stickAccum = pad0 + pad1
			Info3D.CursorStatic.x = Info3D.CursorStatic.x + stickAccum.x * 10
			Info3D.CursorStatic.y = Info3D.CursorStatic.y + stickAccum.y * 10
		end
	else
		leftStickDir = Vector2(0, 0)

		if _CScript.S03361168572239815025719602349857039842(1) then
			leftStickDir.y = -1
		elseif _CScript.S03361168572239815025719602349857039842(0) then
			leftStickDir.y = 1
		end

		if _CScript.S03361168572239815025719602349857039842(2) then
			leftStickDir.x = -1
		elseif _CScript.S03361168572239815025719602349857039842(3) then
			leftStickDir.x = 1
		end

		leftStickDir = leftStickDir + pad0

		UpdateInputStick(Inputs.PadLeftStick, leftStickDir, "Just")
		UpdateInputStick(Inputs.PadRightStick, pad1, "StaticScrollJust")

		Inputs.StaticScroll = Inputs.StaticScroll + pad1
	end

	if INPUT_IsVR() then
		Inputs.StaticTrigger = Inputs.StaticTrigger or _CScript.S033705302763454753626508023498570398425146325(_CScript.S0339007717250118567479610234985703984251463())
	end

	if _CScript.S033705302763454753626508023498570398425146325(8) then
		Inputs.StaticTabChange = -1
	end

	if _CScript.S033705302763454753626508023498570398425146325(9) then
		Inputs.StaticTabChange = 1
	end
end
