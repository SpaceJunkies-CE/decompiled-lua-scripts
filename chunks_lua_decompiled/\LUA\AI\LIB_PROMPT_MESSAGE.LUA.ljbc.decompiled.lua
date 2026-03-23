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

dofile(".\\LUA\\AI\\LIB_HUD_DIALOGBOX.LUA")

local PromptMessage = {}
MANDB = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
local PMFontShader = _EngineFuncs[292]([[
	float4 fetch = FETCH_B(tx0,TexCoord);
	float4 ReturnColor = fetch.w * vector0.bgra;
	ReturnColor.rgb = clamp(ReturnColor.rgb * (1-fetch.b*2),0,1);
    RETURN(ReturnColor);
]])

function PM_Preload()
	local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
	PM_FontNameIndex = MEDIA_Preload(Font_ToString(FONTS.TheCrew_150_Bold_Alternatif))
end

function CreatePromptMessage(message, ...)
	return CreatePromptMessageStr(LOC(message), ...)
end

function SetPromptMessageSound(dialogBoxID, snd)
	PromptMessage[dialogBoxID].Sound = snd
end

function CreatePromptMessageStr(str, prio, duration, callback, displayCounter, laserAppear)
	local dialogBoxID = CreateNewHUDDialogBox(Vector4(50, 50, -150), prio, nil, true, {
		HideWhenNotAtTop = true
	})
	PromptMessage[dialogBoxID] = {}
	local sizes = _FFILocalFuncs[184](PM_FontNameIndex, displayCounter and str .. " 0" or str)
	local scale = 2400 / sizes.z
	scale = math.max(0.7, math.min(2, scale))
	PromptMessage[dialogBoxID].Scale = scale
	local baseElementStruct = {
		Class = "TypeGroup_H",
		Color = Vector4(0, 0, 0, 0),
		ExtendBorder = Vector4(0, 0, 0, 0)
	}
	local dialogBoxBaseID = AddHUDDialogBoxElement(baseElementStruct, dialogBoxID)
	local staticTextStruct = {
		LaserSound = "Play_Sfx_VersusMatch_GameMode",
		Class = "TypeText",
		Delay = 100,
		Id = "TextPromptFX",
		LaserTimenLegth = 300,
		Text = str,
		Scale = PromptMessage[dialogBoxID].Scale,
		Font = PM_FontNameIndex
	}

	if laserAppear or _CScript.S06701413753424859944311602349857039() then
		staticTextStruct.Class = "TypeTextLaser"

		AddHUDDialogBoxElement(staticTextStruct, dialogBoxBaseID)
	else
		local staticTextID = AddHUDDialogBoxElement(staticTextStruct, dialogBoxBaseID)

		PlayAppearHUDDialogBoxElement(staticTextID, "")
	end

	PromptMessage[dialogBoxID].EndTime = duration and duration + _CScript.S06610442268839753174928102349857039842()
	PromptMessage[dialogBoxID].CallBack = callback
	PromptMessage[dialogBoxID].DisplayCounter = displayCounter

	if displayCounter then
		local staticTimerStruct = {
			Class = "TypeText",
			Text = "0"
		}
		PromptMessage[dialogBoxID].DialogBoxTimer = AddHUDDialogBoxElement(staticTimerStruct, dialogBoxBaseID)

		UpdatePromptMessage(dialogBoxID, val)
	end

	_EngineFuncs[356](MANDB, "MDB_LockMenuOff", "PromptMessage" .. dialogBoxID, true)

	return dialogBoxID
end

function UpdatePromptMessage(dialogBoxID, val)
	local newTimerStruct = {
		Class = "TypeText",
		Text = " " .. tostring(val),
		Color = Vector4(1, 0, 0, 1),
		Scale = PromptMessage[dialogBoxID].Scale,
		Font = PM_FontNameIndex
	}

	ChangeHUDDialogBoxElementStruct(PromptMessage[dialogBoxID].DialogBoxTimer, newTimerStruct)

	local snd = PromptMessage[dialogBoxID].Sound or "Play_UI_Hud_EndMatchs_Counter"
	snd = string.format(snd, val)

	PlayAppearHUDDialogBoxElement(PromptMessage[dialogBoxID].DialogBoxTimer, snd)
end

function DisplayPromptMessages()
	for dialogBoxID, pm in pairs(PromptMessage) do
		if PromptMessage[dialogBoxID].EndTime then
			local val = PromptMessage[dialogBoxID].EndTime - _CScript.S06610442268839753174928102349857039842()

			if val then
				if val > 0 then
					if PromptMessage[dialogBoxID].DisplayCounter then
						val = math.max(math.ceil((val - 500) / 1000), 0)

						if PromptMessage[dialogBoxID].LastVal ~= val then
							UpdatePromptMessage(dialogBoxID, val)

							PromptMessage[dialogBoxID].LastVal = val
						end
					end
				else
					if PromptMessage[dialogBoxID].CallBack then
						PromptMessage[dialogBoxID].CallBack(dialogBoxID)
					end

					DestroyPromptMessage(dialogBoxID)
				end
			end
		end
	end

	UpdateHUDDialogBox()
end

function DestroyPromptMessage(dialogBoxID)
	if dialogBoxID and PromptMessage[dialogBoxID] then
		RemoveHUDDialogBox(dialogBoxID)

		PromptMessage[dialogBoxID] = nil

		_EngineFuncs[356](MANDB, "MDB_LockMenuOff", "PromptMessage" .. dialogBoxID, false)
	end
end

LIB_AddToPreload(PM_Preload)
