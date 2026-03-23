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

dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX_SHADER.LUA")

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
UIFont = _CScript.S04260337395015127791801002349857(Font_ToString(FONTS.DialogBox))
Mesh3DCubeMap = _CScript.S04260337395015127791801002349857(".\\DATA\\ASSETS\\UI\\Mesh3DCubeMap.dds")
DBParams = dofile(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX_PARAMS.LUA")
local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()
local _2D_MODE = INPUT_IsNoVR()
NoiseMap = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\MAPS\\noise_2d.png")
LazerTexture = _CScript.S04260337395015127791801002349857("./data/assets/fx/Laser2.tga")
DIALOG_MESH3D = nil
UseHighResMesh3D = false
SoundId = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())
SoundToPlay = {
	"Play_UI_Menu_Button",
	"Play_UI_Menu_Open",
	"Play_UI_Menu_Close"
}

function PlaySoundId(snd)
	PlaySound(SoundToPlay[snd])
end

SoundPlayed = {}

function PlaySound(sndName)
	local frame = _CScript.S09170199977691478543139802349857039842()

	if SoundPlayed[sndName] ~= nil and frame - SoundPlayed[sndName] < 5 then
		return
	end

	SoundPlayed[sndName] = _CScript.S09170199977691478543139802349857039842()

	_CScript.S089911207579056319704596023498570(SoundId, sndName)
end

CapturedIds = {}
OnReleaseCallback = {}
CapturedParams = {
	{},
	{},
	{},
	{}
}
SomethingCaptured = false

function StartCaptureId(this, id, by)
	if id and this.CanCapture then
		CapturedIds[by] = id

		if this.Callback and this.Callback.OnRelease then
			OnReleaseCallback[by] = {
				LuaIndex = this.Callback.LuaIndex,
				OnRelease = this.Callback.OnRelease
			}
		end
	end

	SomethingCaptured = true

	PlaySoundId(1)

	if by == 1 or by == 2 then
		INPUT_RumbleSet(by, 10, 50)
	end
end

function ReleaseCaptureId(by, feedback)
	CapturedIds[by] = nil
	CapturedParams[by] = {}

	if OnReleaseCallback[by] then
		_EngineFuncs[359](OnReleaseCallback[by].LuaIndex, OnReleaseCallback[by].OnRelease)
	end

	OnReleaseCallback[by] = nil

	if feedback then
		if by ~= 3 then
			INPUT_RumbleSet(by, 10, 50)
		end

		PlaySoundId(1)
	end
end

function CheckCaptureId()
	if GLOBALPICKNID then
		if CapturedIds[3] and bit.band(_CScript.S0328020060307448756251610234985703984251(), 1) == 0 then
			ReleaseCaptureId(3, true)
		end
	else
		if CapturedIds[1] and (Info3D.Cursors[1].Opposite or not Inputs.AimStickPressed[1]) then
			ReleaseCaptureId(1, true)
		end

		if CapturedIds[2] and (Info3D.Cursors[2].Opposite or not Inputs.AimStickPressed[2]) then
			ReleaseCaptureId(2, true)
		end

		if CapturedIds[4] and not _CScript.S03361168572239815025719602349857039842(12) then
			ReleaseCaptureId(4, true)
		end
	end
end

UnderAndTriggeredEnabled = true

function UnderAndTriggered(this, Box, id, nopick)
	if not UnderAndTriggeredEnabled then
		return 0, false, false
	end

	local localId = id or this.Id
	local LOCALPICKID = nil

	if GLOBALPICKNID then
		if this.PickId then
			LOCALPICKID = this.PickId
		else
			LOCALPICKID = GLOBALPICKNID
			GLOBALPICKNID = GLOBALPICKNID + 1
		end
	end

	if localId then
		CurrentDBState.DrawItems[localId] = {
			Content = this,
			DrawBox = Box:Clone()
		}
	end

	if not nopick then
		if LOCALPICKID then
			if CapturedIds[3] then
				if CapturedIds[3] == localId then
					local x = (MousePosition.x - Box.x) / (Box.z - Box.x)
					local y = (MousePosition.y - Box.y) / (Box.w - Box.y)

					return 3, true, false, {
						IsCaptured = true,
						UnderX = x,
						UnderY = y
					}
				end

				return 0, false, false
			end
		else
			for i = 1, 2 do
				if CapturedIds[i] then
					if CapturedIds[i] == localId then
						local x = (Cursor[i].x - Box.x) / (Box.z - Box.x)
						local y = (Cursor[i].y - Box.y) / (Box.w - Box.y)

						return i, true, false, {
							IsCaptured = true,
							UnderX = x,
							UnderY = y
						}
					end

					return 0, false, false
				end
			end

			if CapturedIds[4] and EmulatePointerWithPad() and Info3D.CursorStatic then
				if CapturedIds[4] == localId then
					local x = (Info3D.CursorStatic.x - Box.x) / (Box.z - Box.x)
					local y = (Info3D.CursorStatic.y - Box.y) / (Box.w - Box.y)

					return 4, true, false, {
						IsCaptured = true,
						UnderX = x,
						UnderY = y
					}
				end

				return 0, false, false
			end
		end
	end

	local InputIndex = 0
	local IsUnder = false
	local IsTriggered = false
	local triggerDirection = nil
	local X = 0
	local Y = 0

	if LOCALPICKID then
		_FFILocalFuncs[241](LOCALPICKID)

		if nopick then
			local trigger = _CScript.S03301605155551538477247802349857039842514() == 1 or _CScript.S03301605155551538477247802349857039842514() == 2

			if Inputs.MouseEnabled or trigger then
				local x = (MousePosition.x - Box.x) / (Box.z - Box.x)
				local y = (MousePosition.y - Box.y) / (Box.w - Box.y)

				if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
					InputIndex = 3
					IsTriggered = trigger
					IsUnder = true
					X = x
					Y = y

					if IsTriggered then
						if _CScript.S03301605155551538477247802349857039842514() == 2 then
							triggerDirection = -1
						end

						StartCaptureId(this, localId, 3)
					end
				end
			end
		else
			local trigger = _EngineFuncs[446](LOCALPICKID) == 1

			if (Inputs.MouseEnabled or trigger) and _EngineFuncs[451](LOCALPICKID) == 1 then
				InputIndex = 3
				IsUnder = true
				X = (MousePosition.x - Box.x) / (Box.z - Box.x)
				Y = (MousePosition.y - Box.y) / (Box.w - Box.y)
				IsTriggered = trigger

				if IsTriggered then
					StartCaptureId(this, localId, 3)
				end
			end
		end
	elseif EmulatePointerWithPad() and Info3D.CursorStatic then
		if Box.x < Info3D.CursorStatic.x and Info3D.CursorStatic.x < Box.z and Box.y < Info3D.CursorStatic.y and Info3D.CursorStatic.y < Box.w then
			InputIndex = 4
			IsUnder = true
			X = (Info3D.CursorStatic.x - Box.x) / (Box.z - Box.x)
			Y = (Info3D.CursorStatic.y - Box.y) / (Box.w - Box.y)
			IsTriggered = Inputs.StaticTrigger

			if IsTriggered then
				StartCaptureId(this, localId, 4)

				if localId then
					UpdateHoveredElement(this, localId, 4, X, Y)
				end

				return InputIndex, IsUnder, IsTriggered, {
					UnderX = X,
					UnderY = Y
				}
			end
		end
	elseif Cursor and CursorAvailable then
		for i = 1, #Cursor do
			if CursorAvailable[i] and Box.x < Cursor[i].x and Cursor[i].x < Box.z and Box.y < Cursor[i].y and Cursor[i].y < Box.w then
				InputIndex = i
				IsUnder = true
				X = (Cursor[i].x - Box.x) / (Box.z - Box.x)
				Y = (Cursor[i].y - Box.y) / (Box.w - Box.y)
				IsTriggered = Cursor_Triggered[i]

				if IsTriggered then
					StartCaptureId(this, localId, i)

					if localId then
						UpdateHoveredElement(this, localId, i, X, Y)
					end

					return InputIndex, IsUnder, IsTriggered, {
						UnderX = X,
						UnderY = Y
					}
				end
			end
		end
	end

	if not IsUnder and Inputs.UseStatic and not EmulatePointerWithPad() and this.Id and CurrentDBState and CurrentDBState.CurrentStaticId == this.Id then
		InputIndex = 4
		IsUnder = true
		X = CurrentDBState.CurrentStaticX
		Y = CurrentDBState.CurrentStaticY
		local rumbleOnTriggered = true
		local triggered = Inputs.StaticTrigger
		local dir = 0

		if not triggered then
			if Inputs.JustLeft and this.NavLeftId == "nonav" then
				rumbleOnTriggered = Inputs.JustLeftFirst
				dir = -1
			elseif Inputs.JustRight and this.NavRightId == "nonav" then
				rumbleOnTriggered = Inputs.JustRightFirst
				dir = 1
			elseif Inputs.JustDown and this.NavDownId == "nonav" then
				rumbleOnTriggered = Inputs.JustDownFirst
				dir = 1
			elseif Inputs.JustUp and this.NavUpId == "nonav" then
				rumbleOnTriggered = Inputs.JustUpFirst
				dir = -1
			end

			triggered = dir ~= 0
		end

		if triggered then
			ResetInput()
			PlaySoundId(1)

			if rumbleOnTriggered then
				INPUT_RumbleSetPadPS4(5, 20)
			end

			return 4, IsUnder, true, {
				TriggerDirection = dir,
				UnderX = X,
				UnderY = Y
			}
		end
	end

	if localId and IsUnder then
		UpdateHoveredElement(this, localId, InputIndex, X, Y)
	end

	return InputIndex, IsUnder, IsTriggered, {
		UnderX = X,
		UnderY = Y,
		TriggerDirection = triggerDirection
	}
end

ClippingRectangles = {}
CurrentClipping = nil

function PushClipping(rect)
	ClippingRectangles[#ClippingRectangles + 1] = rect
	CurrentClipping = rect
end

function PopClipping()
	ClippingRectangles[#ClippingRectangles] = nil

	if #ClippingRectangles > 0 then
		CurrentClipping = ClippingRectangles[#ClippingRectangles]
	else
		CurrentClipping = nil
	end
end

function TriggerCallback(this, by, param)
	if this.Callback then
		if this.Callback.VariableName then
			_EngineFuncs[358](this.Callback.LuaIndex, this.Callback.VariableName, this.Callback.Param)
		end

		if this.Callback.FunctionName then
			_EngineFuncs[359](this.Callback.LuaIndex, this.Callback.FunctionName, this.Callback.Param, param)
		end
	end
end

function IsUnderCallback(this, by, otherParams)
	if this.Callback and this.Callback.OnCursorHover then
		_EngineFuncs[359](this.Callback.LuaIndex, this.Callback.OnCursorHover, this.Callback.Param, by, otherParams)
	end
end

function DRW_QuadFull_Disc(Quad, Color, BorderRadius, BorderColor, InternalRect)
	if Color.w == 0 and (not BorderColor or BorderColor.w == 0) then
		return
	end

	_CScript.S089301670716120038480552023498570398(0, Color)
	_CScript.S089301670716120038480552023498570398(1, Vector4(BorderRadius))

	if BorderColor == nil then
		BorderColor = Color * 2
	end

	_CScript.S089301670716120038480552023498570398(2, BorderColor)

	if CurrentClipping then
		_CScript.S089301670716120038480552023498570398(3, CurrentClipping)
		_CScript.S01181055763692645060762502349857(Quad, ShaderBackClip)
	elseif InternalRect then
		_CScript.S089301670716120038480552023498570398(4, InternalRect)
		_CScript.S01181055763692645060762502349857(Quad, ShaderBackInterneClip)
	else
		_CScript.S01181055763692645060762502349857(Quad, ShaderBack)
	end
end

function DrawExtend(this, pivot, includeBorder, centered, color)
	local extend = this:GetExtend()

	if not includeBorder and this.ExtendBorder ~= nil then
		extend = extend - this.ExtendBorder
	end

	local Quad = nil

	if centered then
		Quad = Vector4(pivot.x - extend.x / 2, pivot.y - extend.y / 2, pivot.x + extend.x / 2, pivot.y + extend.y / 2)
	else
		Quad = Vector4(pivot.x, pivot.y, pivot.x + extend.x, pivot.y - extend.y)
	end

	_CScript.S089301670716120038480552023498570398(0, color or Vector4(0, 1, 0, 0.5))
	_CScript.S01181055763692645060762502349857(Quad, ShaderColor)
end

dofile(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX_CONTROLS.LUA")

function Init(DB, Cnt, GlobalLuaIndx)
	local template = Template[Cnt.Class]

	if not template then
		_EngineFuncs[349](Cnt.Class, "Id =", DB.Id, "KeepOld =", DB.KeepOld)
		_EngineFuncs[351]("[GPP] Unknown Class")
	end

	Cnt.Draw = template.Draw
	Cnt.GetExtend = template.GetExtend
	Cnt.ExtendBorder = Cnt.ExtendBorder or template.ExtendBorder or Vector4(0)
	Cnt.Color = Cnt.Color or template.Color or Vector4(0)
	Cnt.Color.w = Cnt.Color.w * DB.Transparency
	Cnt.RoundBorderRadius = Cnt.RoundBorderRadius or template.RoundBorderRadius or 4
	Cnt.Filter = Cnt.Filter or template.Filter
	Cnt.Font = Cnt.Font or template.Font or UIFont
	Cnt.Scale = Cnt.Scale or template.Scale or 1
	Cnt.CanCapture = Cnt.CanCapture or template.CanCapture or false
	Cnt.Extend = nil

	if GLOBALPICKNID then
		Cnt.PickId = GLOBALPICKNID
		GLOBALPICKNID = GLOBALPICKNID + 1
	end

	GlobalLuaIndx = GlobalLuaIndx or Cnt.LuaIndex

	if Cnt.Callback then
		DB.HasAtLeastOneCallback = true
		Cnt.Callback.LuaIndex = Cnt.Callback.LuaIndex or GlobalLuaIndx
	end

	if Cnt.SubContentsCredit then
		FillCredit(DB, Cnt, GlobalLuaIndx)
	elseif Cnt.SubContents then
		for _, SubC in pairs(Cnt.SubContents) do
			Init(DB, SubC, GlobalLuaIndx)
		end
	end

	if Cnt.HeaderLayout then
		Init(DB, Cnt.HeaderLayout, GlobalLuaIndx)
	end

	if Cnt.BackgroundLayout then
		Init(DB, Cnt.BackgroundLayout, GlobalLuaIndx)
	end

	if Cnt.HeaderBackgroundLayout then
		Init(DB, Cnt.HeaderBackgroundLayout, GlobalLuaIndx)
	end

	if template.PostInit then
		template.PostInit(Cnt)
	end
end

function InitDialogBox(Cnt)
	Cnt.Transparency = Cnt.Transparency or 1
	Cnt.HasAtLeastOneCallback = false

	if Cnt.AllowBWEffect == nil then
		Cnt.AllowBWEffect = true
	end

	if not Cnt.InitDone then
		Init(Cnt, Cnt)

		Cnt.InitDone = true
	end
end

TableDB2D = {}
TableDB3D = {}
HighestPriority = nil
CurrentFocus = nil

function GetDialogBoxesFromBag()
	TableDB2D = {}
	TableDB3D = {}
	local Numb = _CScript.S002917129185647812613225023498570(DIALOG_BOXES_BAG)

	for ui = 1, Numb do
		local Content = _EngineFuncs[389](DIALOG_BOXES_BAG, ui - 1)

		if Content.KeepOld then
			if DBStates[Content.Id] then
				local oldContent = DBStates[Content.Id].Content

				if Content.MatrixOffset then
					oldContent.MatrixOffset = Content.MatrixOffset
				end

				if Content.Priority then
					oldContent.Priority = Content.Priority
				end

				if Content.DisplayFlags then
					oldContent.DisplayFlags = Content.DisplayFlags
				end

				if Content.AllowInteraction then
					oldContent.AllowInteraction = Content.AllowInteraction
				end

				if Content.AllowLeftTouch then
					oldContent.AllowLeftTouch = Content.AllowLeftTouch
				end

				if Content.AllowRightTouch then
					oldContent.AllowRightTouch = Content.AllowRightTouch
				end

				Content = oldContent
			else
				Content = nil
			end
		end

		if Content then
			if Content.AllowInteraction == nil then
				Content.AllowInteraction = true
			end

			if Content.DisplayFlags == nil then
				Content.DisplayFlags = 0
			end

			if bit.band(Content.DisplayFlags, 1) == 0 then
				table.insert(TableDB2D, Content)
			end

			if bit.band(Content.DisplayFlags, 2) == 0 then
				table.insert(TableDB3D, Content)
			end
		end
	end
end

function GetDialogBoxes(for2D)
	if _2D_MODE then
		if #TableDB2D ~= 0 then
			if not for2D then
				return
			end
		elseif for2D then
			return
		end
	elseif Display2D() then
		if not for2D then
			return
		end
	elseif for2D then
		return
	end

	local tableDB = for2D and TableDB2D or TableDB3D

	for _, db in ipairs(tableDB) do
		UseDBState(db, for2D)
	end

	local df = for2D and 1 or 2

	for id, state in pairs(DBStates) do
		if (not state.Used or state.Closing) and bit.band(state.Content.DisplayFlags, df) == 0 then
			state.Content.DisappearEffect = state.DisappearEffect

			table.insert(tableDB, state.Content)
		end
	end

	if for2D then
		table.sort(tableDB, function (x, y)
			return x.Priority < y.Priority
		end)
	else
		table.sort(tableDB, function (x, y)
			local xprio = x.Priority

			if bit.band(x.DisplayFlags, 4) ~= 0 then
				xprio = xprio - 1000
			end

			local yprio = y.Priority

			if bit.band(y.DisplayFlags, 4) ~= 0 then
				yprio = yprio - 1000
			end

			return xprio < yprio
		end)
	end

	HasDBWithInteraction = false

	if #tableDB == 0 then
		if INPUT_IsNoVR() and EventMode2DDBEnterSent then
			EventMode2DDBEnterSent = nil

			_EngineFuncs[387](244)
		end

		ResetInteraction()
		SetLast3DFocus(nil)
		_CScript.S0912000056649646670339030234985703984251(SoundId)

		return
	end

	if NeedResetInteraction then
		ResetInteraction()
	end

	local highestPrioDB = nil
	local allowLeft = true
	local allowRight = true
	HighestPriority = nil
	CurrentFocus = nil

	for i = #tableDB, 1, -1 do
		local cur = tableDB[i]

		if cur.AllowInteraction then
			if not HighestPriority then
				HighestPriority = cur.Priority
				highestPrioDB = cur
			end

			local state = DBStates[cur.Id]

			if state and not CurrentFocus and state.HasFocus then
				CurrentFocus = cur
			end
		end
	end

	if not HighestPriority then
		HighestPriority = tableDB[#tableDB].Priority
	end

	if CurrentFocus and HighestPriority and CurrentFocus.Priority < HighestPriority then
		CurrentFocus = highestPrioDB
	end

	if not Info3D.EditorMode then
		if not CurrentFocus then
			CurrentFocus = highestPrioDB
		end

		if CurrentFocus then
			allowLeft, allowRight = InputPointersAllowedForDialogBox(CurrentFocus)
		end
	end

	SetLast3DFocus(CurrentFocus)

	if not CurrentFocus then
		Cursor = nil
	end

	HasDBWithInteraction = CurrentFocus ~= nil

	if INPUT_IsNoVR() then
		if HasDBWithInteraction then
			if not EventMode2DDBEnterSent then
				EventMode2DDBEnterSent = true

				_EngineFuncs[387](243)
			end
		elseif EventMode2DDBEnterSent then
			EventMode2DDBEnterSent = nil

			_EngineFuncs[387](244)
		end
	end

	if not Info3D.Interaction.Init or EditorMode ~= Info3D.EditorMode then
		LastPosition = nil

		InitInput()
		InitInteraction(EditorMode)

		if HasDBWithInteraction then
			return
		end
	end

	UpdateInput(allowLeft, allowRight, CurrentFocus)

	SomethingCaptured = false

	return tableDB
end

CurrentPass = nil
DBStates = {}
DBStatesSave = {}

function GetOpenedDialogBoxesIds()
	local result = {}

	for i, _ in pairs(DBStates) do
		result[#result + 1] = i
	end

	return result
end

function IsOpened(_id)
	if not DBStates[_id] then
		return false
	end

	if DBStates[_id].Closing then
		return false
	end

	return true
end

function GetMatrix(_id)
	if not DBStates[_id] then
		return nil
	end

	if not DBStates[_id].WorldMatrix then
		return nil
	end

	if #DBStates[_id].WorldMatrix < 1 then
		return nil
	end

	return DBStates[_id].WorldMatrix[1].WorldMatrix
end

function HasSomeDialogBoxesWithInteraction()
	return HasDBWithInteraction
end

function FirstSelectableButtonChevron(control)
	if control.Class == "TypeButtonChevron" and control.Id then
		return control.Id
	end

	if control.SubContents then
		for _, sub in pairs(control.SubContents) do
			local result = FirstSelectableButtonChevron(sub)

			if result then
				return result
			end
		end
	end
end

function UseDBState(_db, for2D)
	if not _db.Id then
		return
	end

	if not DBStates[_db.Id] then
		if not _db.SilentOpeningAndClosing then
			PlaySoundId(2)
		end

		DBStates[_db.Id] = {
			Closing = false,
			DisappearEffect = 1,
			Used = true,
			Opening = true,
			OwnerId = _db.OwnerId,
			DrawItems = {},
			CurrentStaticId = _db.SelectedId,
			CurrentStaticX = _db.SelectedIdX or 0.5,
			CurrentStaticY = _db.SelectedIdY or 0.5,
			HoveredElement = {},
			SaveHoveredElement = {},
			ElementFX = {},
			ControlData = {}
		}
	end

	if DBStates[_db.Id].Closing then
		if not _db.SilentOpeningAndClosing then
			PlaySoundId(2)
		end

		DBStates[_db.Id].Closing = false
		DBStates[_db.Id].Opening = true
	end

	DBStates[_db.Id].Used = true
	DBStates[_db.Id].Content = _db

	if IsPadMode and _db.AllowInteraction then
		if DBStates[_db.Id].CurrentStaticId == nil then
			DBStates[_db.Id].CurrentStaticId = _db.SelectedId or FirstSelectableButtonChevron(_db)
		end

		if _db.TempParams and _db.TempParams.SetStaticId then
			DBStates[_db.Id].CurrentStaticId = _db.TempParams.SetStaticId
		end

		if _db.TempParams and _db.TempParams.RestoreSave and DBStatesSave[_db.Id] then
			DBStates[_db.Id].CurrentStaticId = DBStatesSave[_db.Id].CurrentStaticId
			DBStates[_db.Id].CurrentStaticX = DBStatesSave[_db.Id].CurrentStaticX
			DBStates[_db.Id].CurrentStaticY = DBStatesSave[_db.Id].CurrentStaticY
		end
	end

	_db.DisappearEffect = DBStates[_db.Id].DisappearEffect

	UpdateDialogBoxEffects(DBStates[_db.Id])
end

function StartDBStates()
	dt = _CScript.S0920048163272665575829650234985703984() / 1000

	for id, state in pairs(DBStates) do
		local frameCount = _CScript.S09170199977691478543139802349857039842()

		if state.FrameCount ~= frameCount then
			state.FrameCount = frameCount
			state.Used = false

			if state.Closing then
				state.DisappearEffect = state.DisappearEffect + dt * 4

				if state.DisappearEffect > 1 then
					ReleaseCredit(id)

					if DBStates[id].Content and DBStates[id].Content.SaveLast then
						DBStatesSave[id] = {
							CurrentStaticId = DBStates[id].CurrentStaticId,
							CurrentStaticX = DBStates[id].CurrentStaticX,
							CurrentStaticY = DBStates[id].CurrentStaticY
						}
					end

					DBStates[id] = nil
				end
			elseif state.Opening then
				state.DisappearEffect = state.DisappearEffect - dt * 4

				if state.DisappearEffect < 0 then
					state.Opening = false
					state.DisappearEffect = 0
				end
			end

			state.DrawItems = {}
			state.SaveHoveredElement = state.HoveredElement
			state.HoveredElement = {}
		end
	end

	StartTip()
end

function EndDBStates()
	someClosed = false

	for id, state in pairs(DBStates) do
		if not state.Used and not state.Closing then
			if not state.Content or not state.Content.SilentOpeningAndClosing then
				PlaySoundId(3)
			end

			state.Closing = true
			someClosed = true
		end

		if state.Used and state.CurrentStaticId and not state.DrawItems[state.CurrentStaticId] then
			state.CurrentStaticId = state.Content.SelectedId
		end

		if state.NextStaticId ~= nil then
			CurrentDBState.CurrentStaticId = state.NextStaticId
			CurrentDBState.CurrentStaticX = 0.5
			CurrentDBState.CurrentStaticY = 0.5
			state.NextStaticId = nil
		end

		UpdateTips(state)
	end
end

function StartHoveredElement()
	HoveredElementThisFrame = nil
end

function EndHoveredElement()
	_EngineFuncs[353](-1, 2, HoveredElementThisFrame)
end

function UpdateHoveredElement(element, localId, inputIndex, X, Y)
	HoveredElementThisFrame = localId
	local gotFocus = CurrentDBState.CurrentStaticId ~= localId
	CurrentDBState.CurrentStaticId = localId
	CurrentDBState.CurrentStaticX = X
	CurrentDBState.CurrentStaticY = Y

	if gotFocus then
		local cb = element.Callback

		if cb and cb.OnGotStaticFocus then
			_EngineFuncs[359](cb.LuaIndex, cb.OnGotStaticFocus, cb.Param, localId)
		end
	end

	CurrentDBState.HoveredElement[localId] = {
		Input = inputIndex,
		Element = element
	}

	if inputIndex ~= 4 and element.Id and element.Tip then
		Tips[element.Id] = element.Tip
	end
end

function StartDrawInfo()
	DrawInfoThisFrame = nil
end

function EndDrawInfo()
	_EngineFuncs[353](-1, 3, DrawInfoThisFrame)
end

function AddDrawInfo(_id, _drawBox)
	if not CurrentDB or not CurrentDB.Id then
		return
	end

	if DrawInfoThisFrame == nil then
		DrawInfoThisFrame = {}
	end

	if DrawInfoThisFrame[CurrentDB.Id] == nil then
		DrawInfoThisFrame[CurrentDB.Id] = {
			M = GetMatrix(CurrentDB.Id),
			Items = {}
		}
	end

	DrawInfoThisFrame[CurrentDB.Id].Items[_id] = _drawBox
end

Tips = {}
TipToShow = nil
OldTipToShow = nil

function StartTip()
	Tips = {}
end

function UpdateTips(state)
	if TipToShow then
		OldTipToShow = TipToShow
	end

	TipToShow = nil

	for i, fx in pairs(state.ElementFX) do
		if fx.state == "run" and Tips[i] then
			if OldTipToShow and OldTipToShow.Id == i then
				TipToShow = OldTipToShow

				break
			end

			if fx.time > 0.2 then
				TipToShow = {
					Alpha = 0,
					Id = i,
					Text = Tips[i]
				}
			end

			break
		end
	end

	if TipToShow then
		if OldTipToShow and OldTipToShow.Id == TipToShow.Id then
			TipToShow.Alpha = math.min(OldTipToShow.Alpha + _CScript.S0920048163272665575829650234985703984() / 100, 1)
		end

		OldTipToShow = nil
	elseif OldTipToShow then
		OldTipToShow.Alpha = OldTipToShow.Alpha - _CScript.S0920048163272665575829650234985703984() / 200

		if OldTipToShow.Alpha < 0 then
			OldTipToShow = nil
		end
	end
end

function DisplayOneTip(tip, pos)
	if tip then
		_FFILocalFuncs[241](0)
		_CScript.S018708812555776940187910023498570398(0.5, 0.5)

		local text = tip.Text
		local TextSize = _FFILocalFuncs[185](text)
		TextSize.w = TextSize.w - TextSize.y
		TextSize = _FFILocalFuncs[205](Vector4(0, 0, 20, 20) + TextSize)
		local forecolor = Vector4(0.8, 0.8, 0.8, 0.9) * tip.Alpha
		local backcolor = Vector4(0, 0, 0, 0.9) * tip.Alpha
		local position = pos:Clone()
		position.x = position.x + TextSize.x / 2
		position.y = position.y - TextSize.y / 2
		Box = _FFILocalFuncs[210](position) + _FFILocalFuncs[208](TextSize) * 0.5

		DRW_QuadFull_Disc(Box, backcolor, 10, forecolor)
		_FFILocalFuncs[188](position, forecolor, text, DefaultShaderFont)
	end
end

function DisplayTips(pos)
	DisplayOneTip(TipToShow, pos)
	DisplayOneTip(OldTipToShow, pos)
end

function UpdateDialogBoxEffects(state)
	Inputs.HoverMatrixUsed = nil

	for i, fx in pairs(state.ElementFX) do
		if state.SaveHoveredElement[i] == nil then
			if fx.state ~= "close" then
				fx.state = "close"
			end

			fx.factor = fx.factor - _CScript.S0920048163272665575829650234985703984() / 1000 * 10

			if fx.factor <= 0 then
				state.ElementFX[i] = nil
			end
		elseif fx.state == "open" then
			fx.factor = fx.factor + _CScript.S0920048163272665575829650234985703984() / 1000 * 5

			if fx.factor > 2 then
				fx.state = "run"
			end
		else
			fx.time = fx.time + _CScript.S0920048163272665575829650234985703984() / 1000
			fx.factor = 2 + math.sin(2 * math.pi * fx.time * 0.5) * 1
		end
	end

	for i, info in pairs(state.SaveHoveredElement) do
		if not state.ElementFX[i] then
			state.ElementFX[i] = {
				time = 0,
				factor = 0,
				state = "open",
				amplitude = info.Element.HoverFXAmplitude or 3
			}

			if info.Element.Callback and info.Element.Callback.OnCursorEnter then
				_EngineFuncs[359](info.Element.Callback.LuaIndex, info.Element.Callback.OnCursorEnter, info.Element.Callback.Param)
			end

			local playsound = info.Element.PlaySoundOnHover or state.Content.PlaySoundOnHover

			if playsound then
				PlaySound(playsound)
			end
		end

		state.ElementFX[i].Input = info.Input
	end

	TypeVignette_UpdateHovered(state)
	TypeButtonChevron_Update(state)
end

function PushEffectMatrix(content, center)
	if not CurrentDBState then
		return false
	end

	local effectmatrix = nil

	if content.EffectCallback then
		effectMatrix = _EngineFuncs[359](content.EffectCallback.Lua, content.EffectCallback.Name)
	elseif content.Class ~= "TypeVignette" and content.Class ~= "TypeButtonChevron" then
		effectMatrix = content.EffectMatrix or content.EffectMatrixPerPass and content.EffectMatrixPerPass[CurrentPass]

		if not effectMatrix and content.Id and CurrentDBState.ElementFX[content.Id] then
			local hoverFX = CurrentDBState.ElementFX[content.Id]
			local factor = hoverFX.factor * hoverFX.amplitude
			effectMatrix = Matrix():Clone()

			if CurrentPass == 1 then
				local factor2D = 1 + factor / 50
				effectMatrix.I.x = factor2D
				effectMatrix.J.y = factor2D
				effectMatrix.T.x = center.x * (1 - factor2D)
				effectMatrix.T.y = center.y * (1 - factor2D)
			else
				effectMatrix.T.z = 5 * factor
			end
		end
	end

	local result = false

	if effectMatrix then
		if content.FingerPush and content.Id and CurrentDBState.SaveHoveredElement[content.Id] then
			for stick = 1, 2 do
				if CursorAvailable[stick] then
					local zfinger = math.max(0, Fingers[stick].z)

					if zfinger < effectMatrix.T.z then
						effectMatrix = effectMatrix:Clone()
						effectMatrix.T.z = zfinger
					end
				end
			end
		end

		result = PushWorldMatrix(CurrentDBState, content.Id, effectMatrix)

		if result and CurrentDBState.ElementFX[content.Id] then
			info = CurrentDBState.ElementFX[content.Id]

			if info.Input == 1 or info.Input == 2 then
				Inputs.HoverMatrixUsed = effectMatrix:Clone()
			end
		end
	end

	return result
end

function InitWorldMatrix(state, matrix)
	if not state then
		return
	end

	state.WorldMatrix = {
		{
			Id = "__ini__",
			WorldMatrix = matrix
		}
	}
end

function PushWorldMatrix(state, id, matrix)
	if not state or not matrix then
		return false
	end

	local previous = #state.WorldMatrix

	if previous == 0 then
		return false
	end

	local newWorldMatrix = matrix * state.WorldMatrix[previous].WorldMatrix
	state.WorldMatrix[previous + 1] = {
		Id = id,
		WorldMatrix = newWorldMatrix
	}

	_EngineFuncs[317](newWorldMatrix)

	return true
end

function PopWorldMatrix(state, id)
	if state then
		local current = #state.WorldMatrix

		if current <= 1 then
			return
		end

		state.WorldMatrix[current] = nil

		_EngineFuncs[317](state.WorldMatrix[current - 1].WorldMatrix)
	end
end

function GetWorldMatrix(state)
	if not state then
		return
	end

	local current = #state.WorldMatrix

	if current == 0 then
		return
	end

	return state.WorldMatrix[current].WorldMatrix
end

function Before2D3D()
	UseHighResMesh3D = false

	StartDBStates()
	StartDrawInfo()
	GetDialogBoxesFromBag()
end

function After2D3D()
	_FFILocalFuncs[241](0)
	EndDBStates()
	EndDrawInfo()
	DoStaticInput()
end

function Display2D()
	if not _CScript.S001714314945491815211558023498570398425146325() then
		_EngineFuncs[353](-1, 1, false)

		return false
	end

	if _2D_MODE or _CScript.S06701413753424859944311602349857039() or not _CScript.S0980157656226505489813460234985703() or not _CScript.S09811270394213574386121902349857039() then
		_EngineFuncs[353](-1, 1, true)

		return true
	end

	if not _CScript.S097802477155943668214853023498570398() and _CScript.S097514829923711943842848023498570() == 3 then
		_EngineFuncs[353](-1, 1, true)

		return true
	end

	_EngineFuncs[353](-1, 1, false)

	return false
end

MousePosition = Vector2(0, 0)
CurrentDB = nil
CurrentDBState = nil

function UpdateUI2D(mProj, mCamera)
	_CScript.S07380971227376869513807302349857039(17, "Dialog Boxes")

	MyCamera = mCamera
	MyProj = mProj
	CurrentPass = 1
	tableDB = GetDialogBoxes(true)

	if tableDB ~= nil and #tableDB > 0 then
		GLOBALPICKNID = 67892

		CheckCaptureId()

		for i = 1, #tableDB do
			Content = tableDB[i]
			CurrentDB = Content
			CurrentDBState = DBStates[CurrentDB.Id]
			UnderAndTriggeredEnabled = CurrentDB == CurrentFocus and Content.AllowInteraction

			if Content.Id and DBStates[Content.Id] and DBStates[Content.Id].Closing then
				UnderAndTriggeredEnabled = false
			end

			local DrawBlackened = Content.Priority <= HighestPriority

			if Content.NoBlackened then
				DrawBlackened = false
			end

			local DisplayIt = true

			if Content.HideWhenNotAtTop and Content.Priority < HighestPriority then
				DisplayIt = false
			end

			if DisplayIt then
				InitDialogBox(Content)

				local UIViewportSize = _CScript.S01100492263521379739287002349857039842()

				_FFILocalFuncs[195]()
				_FFILocalFuncs[178]()
				_CScript.S01241184565433540774304202349857039842514(true)
				_FFILocalFuncs[176]()
				_FFILocalFuncs[200](false, true, Vector4(0, 0, 0, 0), 1)

				local Recenter = Matrix()
				Recenter.T.x = UIViewportSize.x * 0.5
				Recenter.T.y = UIViewportSize.y * 0.5
				scale = math.min(UIViewportSize.x / 1920, UIViewportSize.y / 1080)
				Recenter.I.x = scale
				Recenter.J.y = scale

				_EngineFuncs[317]()
				_EngineFuncs[322]()
				_FFILocalFuncs[173](false, false)
				_CScript.S0891183274272391766701500234985703984(6, NoiseMap)
				_CScript.S089301670716120038480552023498570398(7, Vector4(_CScript.S09231836102136961342571202349857039(), Content.DisappearEffect or 0))
				_CScript.S020514617049748632360762023498570398425146()
				_CScript.S0706107747040897203476520234985(true)

				local default_font = _FFILocalFuncs[16](UIFont)
				UIViewportSize = Vector4(UIViewportSize.x, UIViewportSize.y, UIViewportSize.x, UIViewportSize.y) * 0.5
				local FullExtend = Vector4(0)
				local NextExt = Content:GetExtend()
				FullExtend.y = FullExtend.y + NextExt.y

				if FullExtend.x < NextExt.x then
					FullExtend.x = NextExt.x
				end

				local DialogSize = FullExtend * 1
				DialogSize = DialogSize - _FFILocalFuncs[204](DialogSize)
				local Offset = Vector4(0)

				_CScript.S089301670716120038480552023498570398(5, Vector4(1 - (Content.DisappearEffect or 0), 1, 1, 1))

				if DrawBlackened then
					_CScript.S01181055763692645060762502349857(_FFILocalFuncs[211](UIViewportSize, Vector4(-2, -2, 2, 2)), ShaderClear)
				end

				local WorldOffset = Content.MatrixOffset2D and Content.MatrixOffset2D:Clone() or Content.MatrixOffset and Content.MatrixOffset:Clone() or Matrix()

				if Content.LinkTo and DBStates[Content.LinkTo] then
					local link = DBStates[Content.LinkTo]

					if link and link.Content.MatrixOffset then
						WorldOffset = WorldOffset * link.Content.MatrixOffset
					end
				end

				MyWorldOffset = WorldOffset:Clone()
				WorldOffset.I.z = WorldOffset.I.z * 1e-06
				WorldOffset.J.z = WorldOffset.J.z * 1e-06
				WorldOffset.K.z = WorldOffset.K.z * 1e-06
				WorldOffset.T.z = -0.0005
				WorldOffset = WorldOffset * 0.8
				WorldMatrix = _FFILocalFuncs[157](WorldOffset, Recenter)

				_EngineFuncs[317](WorldMatrix)
				InitWorldMatrix(CurrentDBState, WorldMatrix)

				DialogWordMatrix = WorldMatrix:Clone()
				mouse2 = _CScript.S0329111034408937069552850234985703()
				MousePosition = Vector4(mouse2.x, mouse2.y, 0, 1) * _FFILocalFuncs[159](WorldMatrix)

				if Content.Callback and Content.Callback.OnComputeCursor then
					_EngineFuncs[359](Content.Callback.LuaIndex, Content.Callback.OnComputeCursor, nil, MousePosition)
				end

				if UnderAndTriggeredEnabled then
					StartHoveredElement()
				end

				local DrawCenter = UIViewportSize * 1
				DrawCenter.y = DrawCenter.y + FullExtend.y - Content:GetExtend().y

				Content:Draw(Offset)

				if Content.Callback and Content.Callback.AfterDraw then
					_EngineFuncs[359](Content.Callback.LuaIndex, Content.Callback.AfterDraw, WorldMatrix)
				end

				if UnderAndTriggeredEnabled then
					EndHoveredElement()

					if Content.Callback and Content.Callback.OnEndFocused then
						local result = _EngineFuncs[359](Content.Callback.LuaIndex, Content.Callback.OnEndFocused, Inputs, CurrentDBState.CurrentStaticId)

						if result and result.NewStaticId then
							CurrentDBState.NextStaticId = result.NewStaticId
						end
					end

					DisplayTips(MousePosition)
				end

				_FFILocalFuncs[16](default_font)
				_CScript.S018708812555776940187910023498570398(1, 1)
			end
		end
	end

	_CScript.S0740123054989234860206930234985703(17)
	After2D3D()

	return true
end

Info3D = {
	MatrixModeWanted = 2,
	Cursors = {
		{
			RefMatrix = Matrix(),
			HandMatrix = Matrix(),
			FingerMatrix = Matrix()
		},
		{
			RefMatrix = Matrix(),
			HandMatrix = Matrix(),
			FingerMatrix = Matrix()
		}
	}
}
ScaleFactor = 1

function Compute3DMatrix(_headCamera, mode)
	mode = mode or 1
	local result = nil

	if mode == 1 then
		result = Matrix():Clone() * 0.072 * ScaleFactor

		_FFILocalFuncs[153](result, "I", 1.57079635)

		local QuatH = _FFILocalFuncs[140](Vector4(_headCamera.K.x, _headCamera.K.y, 0), result.K)
		result = _FFILocalFuncs[157](result, _FFILocalFuncs[152](QuatH))
		result = _FFILocalFuncs[153](result, "I", _headCamera.K.z * -0.75)
	else
		result = _headCamera:Clone()

		if mode == 2 then
			local QuatH = _FFILocalFuncs[140](Vector4(result.K.x, result.K.y, 0), result.K)
			result = _FFILocalFuncs[157](result, _FFILocalFuncs[152](QuatH))
			result = _FFILocalFuncs[153](result, "I", _headCamera.K.z * -0.75)
		end

		result = result * 0.072 * ScaleFactor
	end

	local dir = _headCamera.K:Clone()
	dir.z = dir.z * 0.5

	dir:Normalize()

	result = result * (DBParams.GlobalScale or 1)
	result.T = dir * -60 * DBParams.DistanceToEyeFactor
	result.T.z = result.T.z - 5 * DBParams.DistanceToEyeFactor

	return result
end

function Blend3DMatrix(_previous, _current, blendParams)
	mode = blendParams.Mode or 1
	local sensibility = blendParams.Sensibility or 30

	if mode == 1 then
		local BF = math.min(math.max(0, _FFILocalFuncs[211](_previous.T - _current.T, Vector4(1, 1, 2, 1)):Norm() / sensibility - 0.5), 1)

		return _FFILocalFuncs[156](_previous, _current, BF)
	end

	if mode == 3 then
		local factor = nil

		if blendParams.NoBlendFollow then
			factor = 1
		elseif blendParams.NoBlendFix then
			factor = 0
		else
			factor = _FFILocalFuncs[211](_previous.T - _current.T, blendParams.DiffMultiplier):Norm()
			factor = factor - blendParams.ZeroDistance
			factor = factor / blendParams.Ratio
			factor = math.min(math.max(0, factor), 1)
		end

		local result = _FFILocalFuncs[156](_previous, _current, factor)

		if blendParams.CorrectDistance then
			result.T = result.T:Normalize() * _previous.T:Norm()
		end

		return result
	end

	if mode == 4 then
		local factor = blendParams.SimpleFactor
		local result = _FFILocalFuncs[156](_previous, _current, factor)

		if blendParams.CorrectDistance then
			result.T = result.T:Normalize() * _previous.T:Norm()
		end

		return result
	end

	return _current
end

function Blend3DMatrixExt(content, target, HeadCamera, blendParams)
	if content.FirstHeadCameraT and (blendParams.Teleport == nil or blendParams.Teleport) then
		local testTeleport = content.FirstHeadCameraT - HeadCamera.T
		local teleport = _CScript.S0993150753276578927074420234985(testTeleport, testTeleport) > 10000

		if teleport then
			content.FirstHeadCameraT = nil
			content.HeadCameraT = nil
			content.LastPosition = nil
		end
	end

	content.Current3DMatrix = Blend3DMatrix(content.LastPosition or target, target, blendParams)
	content.LastPosition = content.Current3DMatrix:Clone()

	if not content.FirstHeadCameraT then
		content.FirstHeadCameraT = HeadCamera.T:Clone()
	end

	local headCameraT = content.HeadCameraT or HeadCamera.T:Clone()

	if not blendParams.NoContraintBox then
		local constraintBoxMul = blendParams.ConstraintBoxMul or Vector4(10, 5, 0.5, 0)
		local ContraintBox = HeadCamera:Clone()
		ContraintBox.I = ContraintBox.I * constraintBoxMul.x
		ContraintBox.J = ContraintBox.J * constraintBoxMul.y
		ContraintBox.K = ContraintBox.K * constraintBoxMul.z
		ContraintBox.T = ContraintBox.T - ContraintBox.K
		local ContraintBox_I = _FFILocalFuncs[159](ContraintBox)
		headCameraT = ContraintBox_I * headCameraT
		headCameraT = _FFILocalFuncs[162](headCameraT, Vector4(1, 1, 1, 1))
		headCameraT = _FFILocalFuncs[162](headCameraT * -1, Vector4(1, 1, 1, 1)) * -1
		headCameraT = ContraintBox * headCameraT
	end

	content.HeadCameraT = headCameraT
	content.Current3DMatrix.T = content.Current3DMatrix.T + headCameraT
end

Last3DFocus = nil

function SetLast3DFocus(db)
	local id = nil

	if db ~= nil then
		id = db.Id
	end

	if id then
		Last3DFocus = id
		Last3DFocusValidityCounter = 3
	elseif Last3DFocus then
		Last3DFocusValidityCounter = Last3DFocusValidityCounter - 1

		if Last3DFocusValidityCounter < 0 then
			Last3DFocus = nil
		end
	end

	_EngineFuncs[353](-1, 0, Last3DFocus)
end

function UpdateUI3D(ZBuffer, Camera, HeadCamera, ProjMatrix, Viewport, Stencil, DynamicOO, Stereo_X4, EditorMode)
	_CScript.S07380971227376869513807302349857039(17, "Dialog Boxes")
	Before2D3D()

	MyCamera = Camera
	MyProj = ProjMatrix
	CurrentPass = 2
	tableDB = GetDialogBoxes(false)

	if tableDB == nil or #tableDB == 0 then
		_CScript.S0740123054989234860206930234985703(17)

		return
	end

	local default_font = _FFILocalFuncs[16](UIFont)
	local UIViewportSize = _CScript.S01100492263521379739287002349857039842()
	UIViewportSize = Vector4(UIViewportSize.x, UIViewportSize.y, UIViewportSize.x, UIViewportSize.y) * 0.5

	_FFILocalFuncs[173](false, false)
	_CScript.S01241184565433540774304202349857039842514(true)

	GLOBALPICKNID = nil
	Info3D.CameraPosition = HeadCamera.T

	ComputeCursorsMatrices(HeadCamera)

	Info3D.Target3DMatrix = Compute3DMatrix(HeadCamera)
	Cursor_Triggered = Cursor_Triggered or {
		false,
		false
	}
	Cursor_Triggered[1] = Inputs.AimStickJustPressed[1]
	Cursor_Triggered[2] = Inputs.AimStickJustPressed[2]

	CheckCaptureId()

	local ActiveBWEffect = false

	for i = 1, #tableDB do
		Content = tableDB[i]
		UnderAndTriggeredEnabled = Content == CurrentFocus
		local useOverlay = false

		if PlatformIndex == 1 or PlatformIndex == 2 then
			useOverlay = Content.UseOverlay
		end

		local rtarget = _CScript.S0106180621662201491198260234985703984251()

		if useOverlay then
			rtarget = _CScript.S010115555553703186363194023498570398425146325()
		end

		_FFILocalFuncs[178](rtarget)

		UseHighResMesh3D = false

		if not Display2D() then
			if Content.Mesh3DHighRes then
				if DIALOG_MESH3D == nil then
					DIALOG_MESH3D = _CScript.S04260337395015127791801002349857("W:%VR200 H:%VR200 B:3 T:0 Z:5 S:0 M:0 [DIALOG_MESH3D] VOID")
				else
					_FFILocalFuncs[178](DIALOG_MESH3D)
					_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 0), 1)
					_CScript.S01641708550801850494754502349857039842514()

					UseHighResMesh3D = true
				end
			elseif Content.ClearZBuffer then
				_FFILocalFuncs[200](false, true, Vector4(0, 0, 0, 0), 1)
			end
		end

		local DrawBlackened = false
		local DisplayIt = true

		if Content.Priority < HighestPriority and Content ~= CurrentFocus then
			if Content.HideWhenNotAtTop == true then
				DisplayIt = false
			end

			DrawBlackened = true

			if Content.NoBlackened or bit.band(Content.DisplayFlags, 4) ~= 0 then
				DrawBlackened = false
			end
		end

		if DisplayIt then
			CurrentDB = Content
			CurrentDBState = DBStates[CurrentDB.Id]

			InitDialogBox(Content)

			ActiveBWEffect = ActiveBWEffect or Content.HasAtLeastOneCallback and Content.AllowBWEffect
			local ZTest = 1

			if Content.NoZTest then
				ZTest = 0
			end

			local WordlMEffct = Content.MatrixOffset or Matrix()

			if bit.band(Content.DisplayFlags, 4) == 0 then
				local linkdone = false

				if Content.LinkTo and DBStates[Content.LinkTo] then
					local link = DBStates[Content.LinkTo]

					if link then
						linkdone = true
						CurrentDBState.HeadCameraT = link.HeadCameraT
						CurrentDBState.FirstHeadCameraT = link.FirstHeadCameraT
						CurrentDBState.Current3DMatrix = link.Current3DMatrix
						CurrentDBState.LastPosition = link.LastPosition

						if link.Content.MatrixOffset then
							WordlMEffct = WordlMEffct * link.Content.MatrixOffset
						end
					end
				end

				if not linkdone then
					Blend3DMatrixExt(CurrentDBState, Info3D.Target3DMatrix, HeadCamera, Content.Blend or DBParams.Blend)
				end

				WordlMEffct = WordlMEffct * CurrentDBState.Current3DMatrix
			end

			DialogWordMatrix = WordlMEffct:Clone()

			_CScript.S0144022757359343881487210234985703984(ProjMatrix, Camera, WordlMEffct)
			InitWorldMatrix(CurrentDBState, WordlMEffct)
			_CScript.S020404203148888902198902023498570398425146325()
			_FFILocalFuncs[176](Viewport)
			_FFILocalFuncs[16](UIFont)
			_CScript.S0891183274272391766701500234985703984(6, NoiseMap)
			_CScript.S089301670716120038480552023498570398(7, Vector4(_CScript.S09231836102136961342571202349857039(), Content.DisappearEffect or 0, ZTest, 0))
			_CScript.S089301670716120038480552023498570398(5, Vector4(1))

			if Stereo_X4 then
				_CScript.S089301670716120038480552023498570398(6, Vector4(0, Viewport.w * 0.5 / DynamicOO, 0.5 / DynamicOO))
			else
				_CScript.S089301670716120038480552023498570398(6, Vector4(0, 0, 1 / DynamicOO))
			end

			_CScript.S0891183274272391766701500234985703984(4, ZBuffer)

			CursorAvailable = {
				false,
				false
			}
			CursorLaserLength = {
				0,
				0
			}

			if UnderAndTriggeredEnabled then
				local inverseMatrix = _FFILocalFuncs[159](WordlMEffct)
				UnderAndTriggeredEnabled = UpdateInteraction(WordlMEffct, true)

				if UnderAndTriggeredEnabled then
					local prevCursor = Cursor
					Cursor = {
						_FFILocalFuncs[210](inverseMatrix * Info3D.Cursors[1].RefMatrix.T),
						_FFILocalFuncs[210](inverseMatrix * Info3D.Cursors[2].RefMatrix.T)
					}
					Fingers = {
						inverseMatrix * Info3D.Cursors[1].FingerMatrix.T,
						inverseMatrix * Info3D.Cursors[2].FingerMatrix.T
					}
					CursorAvailable = {
						true,
						true
					}

					if Inputs.UseOnlyOne3DStick then
						CursorAvailable = {
							Inputs.OnlyOne3DStick_Current == 1,
							Inputs.OnlyOne3DStick_Current == 2
						}
					end

					local ref = WordlMEffct.K:Clone()
					ref = ref:Normalize()

					for i = 1, 2 do
						if CursorAvailable[i] then
							local cursor = Info3D.Cursors[i]
							local dir = cursor.FingerMatrix.I

							if dir * ref > -0.25 then
								CursorAvailable[i] = false
							else
								local v = cursor.RefMatrix.T - cursor.FingerMatrix.T

								if v * ref > 0 then
									CursorLaserLength[i] = 0
								else
									CursorLaserLength[i] = v:Norm()

									if CursorLaserLength[i] < 3 then
										CursorLaserLength[i] = 0
									end
								end
							end
						end
					end

					if CurrentDB.Use3DTouchInput and prevCursor then
						Update3DTouchInput(Cursor, prevCursor)
					end

					if Content.Callback and Content.Callback.OnComputeCursor then
						_EngineFuncs[359](Content.Callback.LuaIndex, Content.Callback.OnComputeCursor, Cursor)
					end

					StartHoveredElement()
				end
			end

			if not Display2D() or bit.band(Content.DisplayFlags, 1) ~= 0 then
				Content:Draw(Vector4(0))
			end

			CurrentDBState.HasFocus = nil

			if Content.Extend then
				for i = 1, 2 do
					if not Inputs.UseOnlyOne3DStick or Inputs.OnlyOne3DStick_Current == i then
						local inverseMatrix = _FFILocalFuncs[159](WordlMEffct)

						UpdateInteraction(WordlMEffct, false)

						local cursor = _FFILocalFuncs[210](inverseMatrix * Info3D.Cursors[i].RefMatrix.T)
						local x = cursor.x + Content.Extend.x / 2
						local y = cursor.y + Content.Extend.y / 2
						CurrentDBState.HasFocus = x > 0 and x < Content.Extend.x and y > 0 and y < Content.Extend.y
					end
				end
			end

			if not Display2D() then
				if DrawBlackened then
					if not Content.DrawBox then
						local Box = Content:GetExtend()
						Content.DrawBox = _FFILocalFuncs[208](Box) * 0.5
					end

					local drawBox = Content.DrawBox

					if Content.MatrixOffset then
						drawBox = drawBox * 1
						drawBox.x = drawBox.x - Content.MatrixOffset.T.x
						drawBox.z = drawBox.z - Content.MatrixOffset.T.x
						drawBox.y = drawBox.y - Content.MatrixOffset.T.y
						drawBox.w = drawBox.w - Content.MatrixOffset.T.y
					end

					DRW_QuadFull_Disc(drawBox, Vector4(0, 0, 0, 0.98), Content.RoundBorderRadius or 10, Vector4(0, 0, 0, 0.98), Content.RectangleToHilight)
				end

				if UnderAndTriggeredEnabled then
					EndHoveredElement()

					local mulAlpha = 1
					local drawTouchCursor = CurrentDB.Use3DTouchInput

					if Inputs.UsePad and not Inputs.UsePointer then
						drawTouchCursor = false

						if Info3D.CursorStatic then
							if not Info3D.CursorStaticSmooth then
								Info3D.CursorStaticSmooth = Info3D.CursorStatic
							else
								local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
								Info3D.CursorStaticSmooth = _FFILocalFuncs[163](Info3D.CursorStatic, Info3D.CursorStaticSmooth, 0.9^dtfactor)
							end

							if DBParams.DrawStaticCursor then
								local pushDone = PushWorldMatrix(CurrentDBState, nil, Inputs.HoverMatrixUsed)

								_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1) * 0.5)
								_CScript.S01181055763692645060762502349857(_FFILocalFuncs[210](Info3D.CursorStaticSmooth) + Vector4(-10, -10, 10, 10) * 2, ShaderCursorCross)

								if UnderAndTriggeredEnabled then
									DisplayTips(Info3D.CursorStaticSmooth)
								end

								if pushDone then
									PopWorldMatrix(CurrentDBState, nil)
								end
							end

							Draw3DStaticLaser(ProjMatrix, Camera)
						end

						UpdateInteractionStaticPointer(WordlMEffct, CurrentDB.Id == "ArmoryMenu")
					elseif Inputs.UseOnlyOne3DStick and Content.Extend then
						local current = Inputs.OnlyOne3DStick_Current

						if current == 1 or current == 2 then
							local x = Cursor[current].x
							local y = Cursor[current].y

							if Content.MatrixOffset and Content.NoTranform4CursorDisplay ~= true and bit.band(Content.DisplayFlags, 4) == 0 then
								local cursor = Content.MatrixOffset * Vector4(x, y, 0, 1)
								x = cursor.x
								y = cursor.y
							end

							x = math.abs(x * 2 / Content.Extend.x)
							y = math.abs(y * 2 / Content.Extend.y)
							local mulAlpha = 1

							if x > 1 then
								mulAlpha = 1 - math.min(math.max(0, (x - 1) * Content.Extend.x / 200), 1)
							elseif y > 1 then
								mulAlpha = mulAlpha * 1 - math.min(math.max(0, (y - 1) * Content.Extend.y / 200), 1)
							else
								CurrentDBState.DynCursorHover = true
							end

							if CursorAvailable[current] then
								local pushDone = PushWorldMatrix(CurrentDBState, nil, Inputs.HoverMatrixUsed)

								_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1) * 0.8 * mulAlpha)
								_CScript.S01181055763692645060762502349857(_FFILocalFuncs[210](Cursor[current]) + Vector4(-10, -10, 10, 10) * 2, ShaderCursorCross)

								if UnderAndTriggeredEnabled then
									DisplayTips(Cursor[current])
								end

								if pushDone then
									PopWorldMatrix(CurrentDBState, nil)
								end
							end
						end
					else
						_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1) * 0.8)
						_CScript.S01181055763692645060762502349857(_FFILocalFuncs[210](Cursor[1]) + Vector4(-10, -10, 10, 10) * 2, ShaderCursor)
						_CScript.S01181055763692645060762502349857(_FFILocalFuncs[210](Cursor[2]) + Vector4(-10, -10, 10, 10) * 2, ShaderCursor)

						local Blink = (math.cos(_CScript.S09231836102136961342571202349857039() * 0.01) * 0.5 + 0.5)^4

						_FFILocalFuncs[16](UIFont)
						_CScript.S018708812555776940187910023498570398(1 + Blink, 1 + Blink)
						_FFILocalFuncs[188](Cursor[1], Vector4(0, 1, 1, 1), "X")
						_FFILocalFuncs[188](Cursor[2], Vector4(0, 1, 1, 1), "A")
						_CScript.S018708812555776940187910023498570398(1, 1)
					end

					if drawTouchCursor then
						Draw3DTouchInput(Cursor, mulAlpha)
					end

					if UnderAndTriggeredEnabled and Content.Callback and Content.Callback.OnEndFocused then
						result = _EngineFuncs[359](Content.Callback.LuaIndex, Content.Callback.OnEndFocused, Inputs, CurrentDBState.CurrentStaticId)

						if result and result.NewStaticId then
							CurrentDBState.NextStaticId = result.NewStaticId
						end
					end

					Draw3DStickLaser(ProjMatrix, Camera)
				end
			end
		end
	end

	_FFILocalFuncs[16](default_font)
	_CScript.S018708812555776940187910023498570398(1, 1)
	_CScript.S0740123054989234860206930234985703(17)

	return ActiveBWEffect
end

ShaderLaser = _EngineFuncs[292]([[
	float y = abs(TexCoord.y * 2 - 1);
	float4 c = vector0;
	c.a = c.a * (1-y) * (1-y) * (1-TexCoord.x);
	RETURN(c);
	]], DIALOG_HEADER)
CursorLaserExistentTime = {
	0,
	0,
	0
}
CursorLaserColor = {
	Vector4(0.4, 0.8, 0.4, 0.8),
	Vector4(0.4, 0.8, 0.4, 0.8),
	Vector4(0.4, 0.8, 0.4, 0.8)
}
CursorLaserLastLength = {
	0,
	0,
	0
}

function Draw3DStickLaser(ProjMatrix, Camera)
	for i = 1, 2 do
		local length = CursorLaserLength[i]

		if CursorAvailable[i] and length > 0 then
			CursorLaserExistentTime[i] = CursorLaserExistentTime[i] + _CScript.S0920048163272665575829650234985703984() * 10
			CursorLaserLastLength[i] = length
		elseif CursorLaserExistentTime[i] > 0 then
			CursorLaserExistentTime[i] = math.min(CursorLaserExistentTime[i] - _CScript.S0920048163272665575829650234985703984() * 10, 2000)
			length = CursorLaserLastLength[i]
		end

		local ratio = math.min(math.max(0, (CursorLaserExistentTime[i] - 1000) / 1000), 1)

		if ratio > 0 then
			m1 = Info3D.Cursors[i].FingerMatrix:Clone()
			m1.I = (Info3D.Cursors[i].RefMatrix.T - m1.T):Normalize()
			m1.J = (m1.K^m1.I):Normalize()
			m1.K = (m1.I^m1.J):Normalize()

			_FFILocalFuncs[153](m1, "I", CursorLaserExistentTime[i])
			_CScript.S0144022757359343881487210234985703984(ProjMatrix, Camera, m1)

			l = length * 0.8 * ratio

			_CScript.S089301670716120038480552023498570398(0, CursorLaserColor[i])

			rect = Vector4(0, -0.5, l, 0.5)

			_CScript.S01181055763692645060762502349857(rect, ShaderLaser)
		end
	end
end

function Draw3DStaticLaser(ProjMatrix, Camera)
	if not Info3D.CursorStaticGlobalMatrix or not Info3D.FingerStaticGlobalMatrix then
		return
	end

	local i = 3
	CursorAvailable[i] = true
	local length = (Info3D.FingerStaticGlobalMatrix.T - Info3D.CursorStaticGlobalMatrix.T):Norm()

	if CursorAvailable[i] and length > 0 then
		CursorLaserExistentTime[i] = CursorLaserExistentTime[i] + _CScript.S0920048163272665575829650234985703984() * 10
		CursorLaserLastLength[i] = length
	elseif CursorLaserExistentTime[i] > 0 then
		CursorLaserExistentTime[i] = math.min(CursorLaserExistentTime[i] - _CScript.S0920048163272665575829650234985703984() * 10, 2000)
		length = CursorLaserLastLength[i]
	end

	local ratio = math.min(math.max(0, (CursorLaserExistentTime[i] - 1000) / 1000), 1)

	if ratio > 0 then
		m1 = Matrix() * 1

		if Info3D.MatrixMode == 2 then
			local side = Info3D.LeftHanded and 1 or 2

			if Info3D.OverrideLaserSide ~= nil then
				side = Info3D.OverrideLaserSide
			end

			m1.T = Info3D.Cursors[side].FingerMatrix.T
		else
			m1.T = Info3D.FingerStaticGlobalMatrix.T
		end

		m1.I = (Info3D.CursorStaticGlobalMatrix.T - m1.T):Normalize()
		m1.J = (m1.K^m1.I):Normalize()
		m1.K = (m1.I^m1.J):Normalize()

		_FFILocalFuncs[153](m1, "I", CursorLaserExistentTime[i])
		_CScript.S0144022757359343881487210234985703984(ProjMatrix, Camera, m1)

		l = length * 0.8 * ratio

		_CScript.S089301670716120038480552023498570398(0, CursorLaserColor[i])

		rect = Vector4(0, -0.5, l, 0.5)

		_CScript.S01181055763692645060762502349857(rect, ShaderLaser)
	end
end

dofile(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX_INPUTS.LUA")

function Update3DTouchInput(cursors, prevcursors)
	cursors[1].z = Info3D.TouchDist_L
	cursors[2].z = Info3D.TouchDist_R

	for i = 1, 2 do
		if cursors[i].z > 0.5 then
			cursors[i].x = prevcursors[i].x * 0.8 + cursors[i].x * 0.2
			cursors[i].y = prevcursors[i].y * 0.8 + cursors[i].y * 0.2
		end

		if cursors[i].z > 0.125 then
			prevcursors[i].w = 1
		elseif cursors[i].z < 0 and prevcursors[i].w == 1 then
			Cursor_Triggered[i] = Cursor_Triggered[i] or true
			prevcursors[i].w = 0
		end

		cursors[i].w = prevcursors[i].w
	end
end

function Draw3DTouchInput(cursors, mulAlpha)
	_CScript.S089301670716120038480552023498570398(1, Vector4(_CScript.S09231836102136961342571202349857039()))

	local TouchAware = cursors[1].z

	if TouchAware < 1 and TouchAware > 0 then
		_CScript.S089301670716120038480552023498570398(0, Vector4(1, 0.5, 1, ((1 - TouchAware) * 1)^1) * 0.5 * mulAlpha)
		_CScript.S01181055763692645060762502349857(_FFILocalFuncs[210](cursors[1]) + Vector4(-10, -10, 10, 10) * TouchAware * 20, ShaderCursorTouch)
	end

	local TouchAware = cursors[2].z

	if TouchAware < 1 and TouchAware > 0 then
		_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 0.5, ((1 - TouchAware) * 1)^1) * 0.5 * mulAlpha)
		_CScript.S01181055763692645060762502349857(_FFILocalFuncs[210](cursors[2]) + Vector4(-10, -10, 10, 10) * TouchAware * 20, ShaderCursorTouch)
	end
end

Info3D.Interaction = {
	Init = false
}

function RegisterEventCallback(_event, _function)
	if Info3D.Interaction[_function] == nil then
		Info3D.Interaction[_function] = true

		_EngineFuncs[377](_event, _function)
	end
end

function UnregisterEventCallback(_function)
	if Info3D.Interaction[_function] then
		Info3D.Interaction[_function] = nil

		_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), _function)
	end
end

function OnOptionsChanged()
	Info3D.LeftHanded = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "LeftHanded") or false
end

function OnLocalPlayerChanged()
	NeedResetInteraction = true
end

function OnWorldDestroy()
	NeedResetInteraction = true
end

NeedResetInteraction = false

function ResetInteraction()
	NeedResetInteraction = false

	UnregisterEventCallback("OnOptionsChanged")
	UnregisterEventCallback("OnLocalPlayerChanged")
	UnregisterEventCallback("PreUpdate")
	UnregisterEventCallback("OnWorldDestroy")

	Info3D.Interaction.Init = false
end

WORLDAI = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
handPointingBags = {
	_CScript.S0425050575272361228949370234985703984251463("handPointingL.BAG"),
	_CScript.S0425050575272361228949370234985703984251463("handPointingR.BAG")
}

for _, bag in pairs(handPointingBags) do
	_CScript.S00351648439434560188607502349857039(bag, true)
end

function InitInteractionForFingerMode()
	PlayerLUA = _EngineFuncs[352](WORLDAI, 44)

	if PlayerLUA then
		PlayerThis = _EngineFuncs[357](PlayerLUA, "this")

		if PlayerThis and PlayerThis.SceneMediaIndex then
			PlayerSceneMediaIndex = PlayerThis.SceneMediaIndex
			IndexHands = {
				_EngineFuncs[272](PlayerSceneMediaIndex, "BB_L_Hand"),
				_EngineFuncs[272](PlayerSceneMediaIndex, "BB_R_Hand")
			}
			IndexHips = _EngineFuncs[272](PlayerSceneMediaIndex, "BB_M_Hips")

			if IndexHands[1] ~= nil and IndexHands[2] ~= nil then
				RegisterEventCallback(51, "PreUpdate")
				RegisterEventCallback(263, "OnWorldDestroy")

				return true
			end
		end
	end

	return false
end

LUA_ManSave = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")

function InitInteraction(EditorMode)
	Info3D.Interaction.Init = true
	Info3D.MatrixMode = Info3D.MatrixModeWanted
	Info3D.EditorMode = EditorMode
	Info3D.LeftHanded = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "LeftHanded") or false

	RegisterEventCallback(269, "OnOptionsChanged")
	RegisterEventCallback(202, "OnLocalPlayerChanged")

	if Info3D.EditorMode then
		Info3D.MatrixMode = 3

		return
	end

	if _CScript.S06701413753424859944311602349857039() then
		Info3D.MatrixMode = 1

		return
	end

	if Info3D.MatrixMode == 2 then
		if InitInteractionForFingerMode() then
			return
		end

		Info3D.Interaction.Init = false

		return
	end

	Info3D.MatrixMode = 1
end

local function InterLinePlane(A, u, B, v)
	local AB = B - A
	local d = -(AB * u / (v * u))

	return B + d * v
end

local function CosUV(u, v)
	local norms = u:Norm() * v:Norm()

	if norms == 0 then
		return 0
	end

	return u * v / norms
end

function UpdateInteraction(transform, hasFocus)
	local scale = transform.K * (Info3D.Cursors[1].FingerMatrix.T - transform.T) * 2
	Info3D.TouchDist_L = scale
	scale = scale - 1
	scale = scale > 0 and scale * 0.75 + 1 or 1
	Info3D.Scale_L = scale
	scale = transform.K * (Info3D.Cursors[2].FingerMatrix.T - transform.T) * 2
	Info3D.TouchDist_R = scale
	scale = scale - 1
	scale = scale > 0 and scale * 0.75 + 1 or 1
	Info3D.Scale_R = scale

	if Info3D.MatrixMode == 2 then
		if PlayerLUA and hasFocus then
			local gestureLeft = "point"
			local gestureRight = "point"

			if Inputs.UseOnlyOne3DStick then
				if Inputs.OnlyOne3DStick_Current == 1 then
					gestureLeft = "point"
				else
					gestureLeft = "fist"
				end

				overrideLeft = Inputs.OnlyOne3DStick_Current == 1
				gestureRight = Inputs.OnlyOne3DStick_Current == 2 and "point" or "fist"
				overrideRight = Inputs.OnlyOne3DStick_Current == 2
			end

			_EngineFuncs[356](PlayerLUA, "SetHandForcedGesture", 1, gestureLeft, 1, true, overrideLeft)
			_EngineFuncs[356](PlayerLUA, "SetHandForcedGesture", 2, gestureRight, 1, true, overrideRight)
			_EngineFuncs[356](PlayerLUA, "PreventHand2ndGrab", 1)
			_EngineFuncs[356](PlayerLUA, "PreventHand2ndGrab", 2)
		end

		Info3D.Cursors[1].RefMatrix = Info3D.Cursors[1].FingerMatrix:Clone()
		Info3D.Cursors[1].RefMatrix.T = InterLinePlane(transform.T, transform.K, Info3D.Cursors[1].FingerMatrix.T, Info3D.Cursors[1].FingerMatrix.I)
		Info3D.Cursors[2].RefMatrix = Info3D.Cursors[2].FingerMatrix:Clone()
		Info3D.Cursors[2].RefMatrix.T = InterLinePlane(transform.T, transform.K, Info3D.Cursors[2].FingerMatrix.T, Info3D.Cursors[2].FingerMatrix.I)

		if hasFocus then
			Info3D.Cursors[1].Opposite = hasFocus and CosUV(transform.K, Info3D.Cursors[1].FingerMatrix.I) > -0.5
			Info3D.Cursors[2].Opposite = hasFocus and CosUV(transform.K, Info3D.Cursors[2].FingerMatrix.I) > -0.5
		end
	elseif Info3D.MatrixMode == 3 then
		Info3D.Cursors[1].RefMatrix = Info3D.Cursors[1].FingerMatrix:Clone()
		Info3D.Cursors[1].RefMatrix.T = InterLinePlane(transform.T, transform.K, Info3D.Cursors[1].FingerMatrix.T, Info3D.Cursors[1].FingerMatrix.I)
		Info3D.Cursors[1].Opposite = CosUV(transform.K, Info3D.Cursors[1].FingerMatrix.I) > -0.5
		Info3D.Cursors[2].RefMatrix = Info3D.Cursors[2].FingerMatrix:Clone()
		Info3D.Cursors[2].RefMatrix.T = InterLinePlane(transform.T, transform.K, Info3D.Cursors[2].FingerMatrix.T, Info3D.Cursors[2].FingerMatrix.I)
		Info3D.Cursors[2].Opposite = CosUV(transform.K, Info3D.Cursors[2].FingerMatrix.I) > -0.5
	else
		Info3D.Cursors[1].RefMatrix = Info3D.Cursors[1].HandMatrix:Clone()
		Info3D.Cursors[1].RefMatrix.T = Info3D.Cursors[1].RefMatrix.T + (Info3D.Cursors[1].RefMatrix.I * -8 + Info3D.Cursors[1].RefMatrix.J * 8 + Info3D.Cursors[1].RefMatrix.K * 4) * Info3D.Scale_L
		Info3D.Cursors[1].Opposite = false
		Info3D.Cursors[2].RefMatrix = Info3D.Cursors[2].HandMatrix:Clone()
		Info3D.Cursors[2].RefMatrix.T = Info3D.Cursors[2].RefMatrix.T + (Info3D.Cursors[2].RefMatrix.I * 8 + Info3D.Cursors[2].RefMatrix.J * 8 + Info3D.Cursors[2].RefMatrix.K * 4) * Info3D.Scale_R
		Info3D.Cursors[2].Opposite = false
	end

	return true
end

function UpdateInteractionStaticPointer(mat, isWatch)
	local staticCursor = nil

	if EmulatePointerWithPad() and Info3D.CursorStatic then
		staticCursor = Info3D.CursorStatic
	elseif CurrentDBState.CurrentStaticId and CurrentDBState.DrawItems[CurrentDBState.CurrentStaticId] then
		local drawBox = CurrentDBState.DrawItems[CurrentDBState.CurrentStaticId].DrawBox
		local x = CurrentDBState.CurrentStaticX or 0.5
		local y = CurrentDBState.CurrentStaticY or 0.5
		staticCursor = Vector4((1 - x) * drawBox.x + x * drawBox.z, (1 - y) * drawBox.y + y * drawBox.w, 0, 0)
	end

	if staticCursor and Inputs.HipsMatrix then
		staticCursor.w = 1
		Info3D.CursorStatic = staticCursor
		Info3D.CursorStaticGlobalMatrix = mat * 1
		Info3D.CursorStaticGlobalMatrix.T = mat * (Info3D.CursorStaticSmooth or Info3D.CursorStatic)
		side = Info3D.LeftHanded and 1 or 2

		if CurrentDBState.Content.IsBoombox then
			isWatch = true
			side = CurrentDBState.Content.AllowLeftTouch and 1 or 2
			Info3D.OverrideLaserSide = side
		else
			Info3D.OverrideLaserSide = nil
		end

		local x = 0
		local y = 0

		if CurrentDB.Extend then
			local cursor = Info3D.CursorStaticSmooth or staticCursor
			x = 2 * cursor.x / CurrentDB.Extend.x
			y = 2 * cursor.y / CurrentDB.Extend.y
		end

		local dpos = Vector4(x * 10, y * 10)
		local lpos = isWatch and Vector4(5, -10, 10) or DBParams.StaticHandOffset

		if side == 1 then
			lpos.x = -lpos.x
		end

		if Content.MatrixOffset and CurrentDBState.Current3DMatrix and not isWatch then
			mat = CurrentDBState.Current3DMatrix:Clone()
		end

		local cursor = _FFILocalFuncs[143](mat)
		local pointingPosition = cursor.T + cursor * (lpos + dpos)
		local front = (pointingPosition - Inputs.HipsMatrix.T) * Inputs.HipsMatrix.K * Inputs.HipsMatrix.K
		front = front:Normalize(true) * math.min(70, front:Norm()) - front
		pointingPosition = pointingPosition + front
		Info3D.FingerStaticGlobalMatrix = Matrix() * 1
		Info3D.FingerStaticGlobalMatrix.T = pointingPosition
		local k = (Info3D.CursorStaticGlobalMatrix.T - pointingPosition):Normalize()
		local i = Vector4(0, 0, 1, 0)^k
		local j = k^i
		Info3D.FingerStaticGlobalMatrix.K = k
		Info3D.FingerStaticGlobalMatrix.J = j
		Info3D.FingerStaticGlobalMatrix.I = i

		if PlayerLUA then
			local mat = FingerToHand(Info3D.FingerStaticGlobalMatrix, side)

			_EngineFuncs[391](handPointingBags[side], mat)
		end
	else
		Info3D.CursorStatic = nil
		Info3D.CursorStaticGlobalMatrix = nil
		Info3D.FingerStaticGlobalMatrix = nil
	end
end

function PreUpdate()
	if PlayerSceneMediaIndex and _CScript.S0427097092706268675145110234985703984251(PlayerSceneMediaIndex) then
		Info3D.Cursors[1].HandMatrix = _EngineFuncs[285](PlayerSceneMediaIndex, IndexHands[1]) or Matrix()
		Info3D.Cursors[1].FingerMatrix = (_EngineFuncs[352](WORLDAI, 23) or Matrix()) * Info3D.Cursors[1].HandMatrix
		Info3D.Cursors[1].FingerMatrix.T = Info3D.Cursors[1].FingerMatrix.T + Info3D.Cursors[1].FingerMatrix.I * 3
		Info3D.Cursors[2].HandMatrix = (_EngineFuncs[285](PlayerSceneMediaIndex, IndexHands[2]) or Matrix()) * 1
		Info3D.Cursors[2].FingerMatrix = (_EngineFuncs[352](WORLDAI, 22) or Matrix()) * Info3D.Cursors[2].HandMatrix

		_FFILocalFuncs[153](Info3D.Cursors[2].HandMatrix, "J", math.pi)
		_FFILocalFuncs[153](Info3D.Cursors[2].FingerMatrix, "J", math.pi)

		Info3D.Cursors[2].FingerMatrix.T = Info3D.Cursors[2].FingerMatrix.T + Info3D.Cursors[2].FingerMatrix.I * 3
		Inputs.HipsMatrix = _EngineFuncs[285](PlayerSceneMediaIndex, IndexHips) or Matrix()
	end
end

function FingerToHand(finger, side)
	if side == 1 then
		finger = Matrix(finger.K, finger.I, finger.J, finger.T - finger.K * 3)
	else
		finger = Matrix(-finger.K, finger.J, finger.I, finger.T - finger.K * 3)
	end

	local handToFinger = _EngineFuncs[352](WORLDAI, side == 1 and 23 or 22) or Matrix()

	return _FFILocalFuncs[159](handToFinger) * finger
end

function ComputeCursorsMatrices(HeadCamera)
	if Info3D.MatrixMode == 2 then
		-- Nothing
	elseif Info3D.MatrixMode == 3 then
		local InvHubMatrix = _FFILocalFuncs[159](_FFILocalFuncs[260]())
		local cursor = Info3D.Cursors[1]
		cursor.HandMatrix = _FFILocalFuncs[157](_FFILocalFuncs[157](INPUT_GetMatrix(1) or Matrix(), InvHubMatrix), HeadCamera)

		_FFILocalFuncs[153](cursor.HandMatrix, "J", 3.1415927)

		cursor.HandMatrix.T = cursor.HandMatrix.T + cursor.HandMatrix.I * 3 + cursor.HandMatrix.J * 4 + cursor.HandMatrix.K * 1
		cursor.FingerMatrix = cursor.HandMatrix:Clone()
		cursor.FingerMatrix.T = cursor.HandMatrix.T + cursor.HandMatrix.I * 2
		local cursor = Info3D.Cursors[2]
		cursor.HandMatrix = _FFILocalFuncs[157](_FFILocalFuncs[157](INPUT_GetMatrix(2) or Matrix(), InvHubMatrix), HeadCamera)
		cursor.HandMatrix.T = cursor.HandMatrix.T + cursor.HandMatrix.I * 3 + cursor.HandMatrix.J * 4 - cursor.HandMatrix.K * 1
		cursor.FingerMatrix = cursor.HandMatrix:Clone()
		cursor.FingerMatrix.T = cursor.HandMatrix.T + cursor.HandMatrix.I * 2
	else
		local InvHubMatrix = _FFILocalFuncs[159](_FFILocalFuncs[260]())
		local cursor = Info3D.Cursors[1]
		cursor.HandMatrix = _FFILocalFuncs[157](_FFILocalFuncs[157](INPUT_GetMatrix(1) or Matrix(), InvHubMatrix), HeadCamera)
		cursor.FingerMatrix = cursor.HandMatrix:Clone()
		cursor.FingerMatrix.T = cursor.HandMatrix.T + cursor.HandMatrix.I * -8 + cursor.HandMatrix.J * 8 + cursor.HandMatrix.K * 4
		local cursor = Info3D.Cursors[2]
		cursor.HandMatrix = _FFILocalFuncs[157](_FFILocalFuncs[157](INPUT_GetMatrix(2) or Matrix(), InvHubMatrix), HeadCamera)
		cursor.FingerMatrix = cursor.HandMatrix:Clone()
		cursor.FingerMatrix.T = cursor.HandMatrix.T + cursor.HandMatrix.I * 8 + cursor.HandMatrix.J * 8 + cursor.HandMatrix.K * 4
	end
end

function DisplayGlobalMatrices()
	for i = 1, 2 do
		RenderDebugMatrix(Info3D.Cursors[i].FingerMatrix * 0.1, 0)
		RenderDebugMatrix(Info3D.Cursors[i].RefMatrix * 0.2, 0)
	end

	if Info3D.CursorStaticGlobalMatrix then
		RenderDebugMatrix(Info3D.CursorStaticGlobalMatrix * 1, 0)
	end

	if Info3D.FingerStaticGlobalMatrix then
		RenderDebugMatrix(Info3D.FingerStaticGlobalMatrix * 1, 0)
	end
end
