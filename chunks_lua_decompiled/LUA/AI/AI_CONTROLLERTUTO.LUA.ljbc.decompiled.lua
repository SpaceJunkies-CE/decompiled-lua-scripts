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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local AllVisuals = dofile(".\\LUA\\AI\\AI_CONTROLLERTUTO_VISUALS.LUA")
local AllActions = dofile(".\\LUA\\AI\\AI_CONTROLLERTUTO_ACTIONS.LUA")
local CurrentState, StateTimer, CooldownDelay, Hidden, IndexToPlayInList, LocalMatrix_RotationTemplateOffsets, LocalMatrix_RotationActionOffsets, LocalVector_PseudoLerpOffset, LocalMatrix_MovementOffsets_Current, LocalMatrix_MovementOffsets_Target, TeleportToFinalPositionRequired, AvailableMovementsTable, OutliningFBX, OutliningBonesArray, PlainFBX = nil

function GetHmd()
	local hmd = _CScript.S097514829923711943842848023498570()

	return hmd
end

function GetController()
	if INPUT_IsNoVR() then
		return 100, "Mode2D"
	end

	local hmd = GetHmd()

	if hmd == 2 then
		return 2, "OculusTouch"
	elseif hmd == 3 then
		return 3, "HtcVive"
	elseif hmd == 4 then
		return 4, "MicrosoftMixedAR"
	elseif hmd == 5 then
		return 1
	elseif hmd == 6 then
		if INPUT_HasBothVRControllers() then
			return 61, "PSMove"
		else
			return 6, "PSPad"
		end
	end

	return 1
end

local function GetAnimationFromName(friendlyName)
	for _, anim in ipairs(this.AnimationsList) do
		if anim.FriendlyName == friendlyName then
			return anim
		end
	end

	return nil
end

local function GetActionFromName(name)
	if CurrentAction and CurrentAction.Name == name then
		return CurrentAction
	end

	for _, action in ipairs(this.ActionsList) do
		if action.Name == name then
			return action
		end
	end

	return nil
end

function GetActionInfo(name)
	local actions = AllActions[name]

	if not actions then
		return
	end

	ctrl, ctrlname = GetController()
	local ctrlaction = actions[ctrlname]

	if ctrlaction == nil then
		return nil
	end

	local side = nil

	if ctrlaction.SelectSubAction and _G[ctrlaction.SelectSubAction] then
		ctrlaction, side = _G[ctrlaction.SelectSubAction](ctrlaction, ctrlaction.SelectSubActionParams)
	else
		side = ctrlaction.Side

		if ctrlaction.InvertSide then
			local optionname = "InvertStick"

			if ctrlname == "PSPad" or ctrlname == "PSMove" then
				optionname = "InvertStickPSMove"
			end

			if _EngineFuncs[357](LUA_ManSave, "SAVE_Get", optionname) then
				side = ctrlaction.InvertSide
			end
		end

		if ctrlaction.LeftRight then
			ctrlaction = ctrlaction.LeftRight
		elseif not side then
			ctrlaction = ctrlaction.Left or ctrlaction.Right
		else
			ctrlaction = ctrlaction[side]
		end

		if side == "Left" then
			side = 1
		elseif side == "Right" then
			side = 2
		else
			side = 0
		end
	end

	SetupVisuals(ctrlname, side)

	return ctrlaction, side
end

HilightedObjects = {}

function ClearHilighting()
	if not PlainFBX or not OutliningFBX then
		return
	end

	for _, objectName in ipairs(HilightedObjects) do
		local objectIndex = _EngineFuncs[272](PlainFBX, objectName)

		if objectIndex ~= nil then
			_FFILocalFuncs[103](OutliningFBX, objectIndex, true)
			_FFILocalFuncs[103](PlainFBX, objectIndex, false)
		end
	end

	HilightedObjects = {}
end

function SetHighlighting(animationFriendlyNamesList)
	if not PlainFBX or not OutliningFBX then
		return
	end

	ClearHilighting()

	for _, animationFriendlyName in ipairs(animationFriendlyNamesList) do
		local anim = GetAnimationFromName(animationFriendlyName)

		if anim then
			local highlightableObjectNamesList = anim.HighlightableObjectNames

			if highlightableObjectNamesList ~= nil then
				for _, objectName in ipairs(highlightableObjectNamesList) do
					local objectIndex = _EngineFuncs[272](PlainFBX, objectName)

					if objectIndex ~= nil then
						HilightedObjects[#HilightedObjects + 1] = objectName

						_FFILocalFuncs[103](OutliningFBX, objectIndex, false)
						_FFILocalFuncs[103](PlainFBX, objectIndex, true)
					end
				end
			end
		end
	end
end

function RestoreHilighting()
	if not PlainFBX or not OutliningFBX then
		return
	end

	for _, objectName in ipairs(HilightedObjects) do
		local objectIndex = _EngineFuncs[272](PlainFBX, objectName)

		if objectIndex ~= nil then
			_FFILocalFuncs[103](OutliningFBX, objectIndex, false)
			_FFILocalFuncs[103](PlainFBX, objectIndex, true)
		end
	end
end

local function AddOffsetToMatrix_EulerAngles(matrixToOffset, eulerAngles)
	_EngineFuncs[303](matrixToOffset, Vector4(1, 0, 0, 0) * eulerAngles.x)
	_EngineFuncs[303](matrixToOffset, Vector4(0, 1, 0, 0) * eulerAngles.y)
	_EngineFuncs[303](matrixToOffset, Vector4(0, 0, 1, 0) * eulerAngles.z)
end

local function AddOffsetToMatrix_Position(matrixToOffset, position)
	matrixToOffset.T = matrixToOffset.T + position
end

function PreloadFBX()
	if _CScript.S0012161490807920329185850234985703984251463("build") then
		for _, vis in pairs(AllVisuals) do
			if vis.Right then
				MEDIA_Preload(vis.Right.FBX)
			end

			if vis.Left then
				MEDIA_Preload(vis.Left.FBX)
			end
		end
	end

	AllFBX = {}

	if AllVisuals then
		local vis = {}
		local hmd = GetHmd()

		if hmd == 2 then
			vis.OculusTouch = AllVisuals.OculusTouch
		elseif hmd == 3 then
			vis.HtcVive = AllVisuals.HtcVive
		elseif hmd == 4 then
			vis.MicrosoftMixedAR = AllVisuals.MicrosoftMixedAR
		elseif hmd == 6 then
			vis.PSPad = AllVisuals.PSPad
			vis.PSMove = AllVisuals.PSMove
		end

		local uid = _CScript.S03770792633994897650922102349857039842514()

		for name, v in pairs(vis) do
			AllFBX[name] = {
				{},
				{}
			}

			if v.Left and v.Left.FBX then
				AllFBX[name][1].Plain = MEDIA_Preload(v.Left.FBX .. "[PLAIN" .. uid .. "]UNIC")
				AllFBX[name][1].Outline = MEDIA_Preload(v.Left.FBX .. "[OUTLINED" .. uid .. "]UNIC")
			end

			if v.Right and v.Right.FBX then
				AllFBX[name][2].Plain = MEDIA_Preload(v.Right.FBX .. "[PLAIN" .. uid .. "]UNIC")
				AllFBX[name][2].Outline = MEDIA_Preload(v.Right.FBX .. "[OUTLINED" .. uid .. "]UNIC")
			end
		end
	end
end

function ChooseFBX(_name, _side)
	if AllFBX[_name] then
		if _side == nil then
			_side = GetSide()
		end

		PlainFBX = AllFBX[_name][_side].Plain
		OutliningFBX = AllFBX[_name][_side].Outline
	else
		PlainFBX = nil
		OutliningFBX = nil
	end
end

function ChooseParams(_name, _side)
	if AllVisuals[_name] then
		CurrentParams = AllVisuals[_name]

		if _side == nil then
			_side = GetSide()
		end

		if _side == 1 then
			CurrentSideParams = AllVisuals[_name].Left
		elseif _side == 2 then
			CurrentSideParams = AllVisuals[_name].Right
		else
			CurrentSideParams = AllVisuals[_name].Center
		end

		if CurrentSideParams and CurrentSideParams.AnimationsList then
			this.AnimationsList = CurrentSideParams.AnimationsList
		end
	else
		CurrentParams = nil
		CurrentSideParams = nil
	end
end

function SetupVisuals(_name, _side)
	local oldPlain = PlainFBX
	local oldOutlining = OutliningFBX

	ChooseFBX(_name, _side)
	ChooseParams(_name, _side)

	LocalMatrix_RotationTemplateOffsets = Matrix()
	this.FBXScale = 1
	this.GlobalTextScale = 1
	this.OffsetFromAttach_EulerAngles = Vector4()
	this.OffsetFromAttach_Pos = Vector4()
	TouchPadObject = nil

	if CurrentParams and CurrentSideParams then
		this.OffsetFromAttach_EulerAngles = CurrentSideParams.Rotate or this.OffsetFromAttach_EulerAngles
		this.OffsetFromAttach_Pos = CurrentSideParams.Translate or this.OffsetFromAttach_Pos
		this.FBXScale = CurrentSideParams.Scale or this.FBXScale
		this.GlobalTextScale = CurrentSideParams.TextScale or this.GlobalTextScale

		if this.OffsetFromAttach_EulerAngles then
			AddOffsetToMatrix_EulerAngles(LocalMatrix_RotationTemplateOffsets, this.OffsetFromAttach_EulerAngles)
		end

		if CurrentParams.TouchPad then
			TouchPadObject = _EngineFuncs[272](OutliningFBX, CurrentParams.TouchPad)
		end
	end

	if PlainFBX ~= oldPlain or OutliningFBX ~= oldOutlining then
		SceneHelper.Visible = false

		if PlainFBX then
			_CScript.S081711314575663194671414023498570(PlainFBX)
		end

		if OutliningFBX then
			local isps4 = _name == "PSMove" or _name == "PSPad"

			if not isps4 then
				local hologramShaderRef = _EngineFuncs[357](AFTER_TRANSPARENCE, "GetHologramShader")

				_CScript.S08620667089072943714790102349857039842514632527(OutliningFBX, -1, ViveTouchPadShader, hologramShaderRef)
			end

			_CScript.S081711314575663194671414023498570(OutliningFBX)

			OutliningBonesArray = {}

			for i = 0, _CScript.S08081604352425379654006602349857039842514(OutliningFBX) - 1 do
				local objectName = _EngineFuncs[271](OutliningFBX, i)

				if isps4 then
					OutliningBonesArray[objectName] = i
				else
					_CScript.S09141530780898188106153502349857039842514632(OutliningFBX, i, 0, 0, TouchPadMask.White)

					if string.find(objectName, ":b_") or string.find(objectName, "dum:") or string.find(objectName, "Dum_") then
						OutliningBonesArray[objectName] = i
					end
				end
			end
		end
	end
end

function GetSide()
	if this.Attach == "LeftHand" then
		return 1
	end

	return 2
end

function LookThenGrabSelect(infos)
	local playerLUA = _EngineFuncs[352](this.World, 44)

	if not playerLUA then
		return
	end

	local leftW = _EngineFuncs[359](playerLUA, "GetSlotObjectLua", 2)
	local rightW = _EngineFuncs[359](playerLUA, "GetSlotObjectLua", 1)

	if not leftW and not rightW then
		infos.LastTimeNoWeapon = _CScript.S09231836102136961342571202349857039()

		return
	end

	if infos.LastTimeNoWeapon then
		if _CScript.S09231836102136961342571202349857039() < infos.LastTimeNoWeapon + 1000 then
			return
		end

		infos.LastTimeNoWeapon = nil
	end

	local side = nil

	if left and right then
		local LeftHanded = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "LeftHanded") or false

		if LeftHanded then
			side = 1
		else
			side = 2
		end
	elseif leftW == nil then
		side = 2
	else
		side = 1
	end

	local action = side == 1 and infos.LookAtLeft or infos.LookAtRight
	local result = true

	if action and action.PlayerSlotHelper then
		local slotPos = _EngineFuncs[359](playerLUA, "GetSlotGlobalPosFromIndex", action.PlayerSlotHelper.Slot)
		local cam = _EngineFuncs[352](this.World, 10)
		local dir = (slotPos - cam.T):Normalize()
		local dot = dir * -cam.K:Normalize()
		result = dot > 0.6 or cam.K.z > 0.666
	end

	if result then
		action = side == 1 and infos.GrabLeft or infos.GrabRight
	end

	return action, side
end

function DropWeaponSelect(infos)
	local playerLUA = _EngineFuncs[352](this.World, 44)
	local leftW = _EngineFuncs[359](playerLUA, "GetSlotObjectLua", 2)

	if leftW then
		return infos.Left or infos.LeftRight, 1
	else
		return infos.Right or infos.LeftRight, 2
	end
end

function OpenWatchSelect(infos, params)
	if not params then
		return
	end

	if not infos.StartTime then
		infos.StartTime = _CScript.S09231836102136961342571202349857039()
	end

	local result = nil
	local ellapsed = _CScript.S09231836102136961342571202349857039() - infos.StartTime
	local timerFirstOn = params.TimerBeforeFirstOn or 0

	if ellapsed < timerFirstOn then
		return
	end

	ellapsed = ellapsed - timerFirstOn
	local timerOff = params.TimerOff or 1000
	local timerOn = params.TimerOn or 1000

	if ellapsed < timerOn then
		return infos.Action, infos.Side
	end

	local timerOff = params.TimerOff or 1000

	if ellapsed > timerOn + timerOff then
		infos.StartTime = infos.StartTime + timerOn + timerOff
	end
end

function GrabCoolDown(playlistEntry)
	local GrabToggle = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "GrabToggle")

	return GrabToggle and 100 or 1000
end

function IsHiddenByReason(reason)
	if Hidden == nil then
		return false
	end

	return Hidden[reason]
end

function IsHidden()
	for i = 1, 5 do
		if Hidden[i] == true then
			return true
		end
	end

	return false
end

function SetHidden(hidden, reason)
	Hidden[reason] = hidden

	if IsHidden() then
		TextHelper.AppearFactorWanted = 0
	else
		TextHelper.AppearFactorWanted = 1
	end
end

CurrentAction = {}

local function StartAction(playedAction)
	CurrentAction = {
		Name = playedAction.Name
	}
	CurrentAction.Info, CurrentAction.Side = GetActionInfo(playedAction.Name)
	LocalMatrix_RotationActionOffsets = Matrix()

	if CurrentAction.Info then
		CurrentAction.PlayerSlotHelper = CurrentAction.Info.PlayerSlotHelper
		CurrentAction.PlayList = CurrentAction.Info.PlayList
		CurrentAction.RandomMove = CurrentAction.Info.RandomMove
		CurrentAction.Arrow = CurrentAction.Info.Arrow
		CurrentAction.Offset_Pos = CurrentAction.Info.Offset_Pos
		CurrentAction.Scale = CurrentAction.Info.Scale

		if CurrentAction.PlayList and #CurrentAction.PlayList == 0 then
			CurrentAction.PlayList = nil
		end

		if CurrentAction.Info.Offset_EulerAngles then
			AddOffsetToMatrix_EulerAngles(LocalMatrix_RotationActionOffsets, CurrentAction.Info.Offset_EulerAngles * 1)
		end
	end

	SceneHelper.Hidden = not CurrentAction.PlayList

	return CurrentAction
end

local function StartAnimation(playedAction, playedAnimation)
	local arrowParams = playedAction and playedAction.Arrow

	if playedAnimation ~= nil then
		if playedAnimation.AnimationNames ~= nil then
			SetHighlighting(playedAnimation.AnimationNames)
		end

		if playedAnimation.MovementNames ~= nil then
			for _, movementName in ipairs(playedAnimation.MovementNames) do
				local movement = AvailableMovementsTable[movementName]

				movement.method(LocalMatrix_MovementOffsets_Target, movement.param)
			end
		end

		arrowParams = playedAnimation.Arrow
	end

	ArrowHelper.ApplyArrowParams(ArrowHelper, arrowParams)
end

local function SetState(state)
	if CurrentState == 3 then
		ClearHilighting()

		local playedActionContent = GetActionFromName(this.PlayedAction)

		if playedActionContent.PlayList and #playedActionContent.PlayList > 0 then
			IndexToPlayInList = IndexToPlayInList % #playedActionContent.PlayList + 1
		end
	elseif CurrentState == 1 then
		SetHidden(false, 2)

		IndexToPlayInList = 1
	elseif CurrentState == 5 then
		SetHidden(false, 3)
	elseif CurrentState == 0 then
		SetHidden(false, 1)
	end

	CurrentState = state
	StateTimer = 0

	if CurrentState == 0 then
		SetHidden(true, 1)
	elseif CurrentState == 4 then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tutorial_Success")
		SetHidden(true, 3)
	elseif CurrentState == 1 then
		_CScript.S090313424021853155727062023498570398425146("RTPC_Tutorial_ControlerAppear_Position", this.Attach == "LeftHand" and -1 or 1)
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tutorial_ControlerAppear")

		TeleportToFinalPositionRequired = true

		SetHidden(true, 2)
	elseif CurrentState == 2 then
		local action = GetActionFromName(this.PlayedAction)

		if IndexToPlayInList == 1 then
			LocalMatrix_MovementOffsets_Current = Matrix()
			LocalMatrix_MovementOffsets_Target = Matrix()
			action = StartAction(action)
		end

		local entry = nil

		if action.PlayList and #action.PlayList > 0 then
			entry = action.PlayList[IndexToPlayInList]

			if entry.ResetStepTimer == nil or entry.ResetStepTimer == true then
				StepTimer = 0
			end
		end

		StartAnimation(action, entry)
	end
end

function Show()
	_EngineFuncs[387](285, _CScript.S03770792633994897650922102349857039842514(), this.Attach)

	if CurrentState == 0 then
		SetState(1)
	end
end

function Hide()
	if CurrentState ~= 0 and CurrentState ~= 5 and CurrentState ~= 4 then
		SetState(0)
	end
end

function Successfull()
	if CurrentState ~= 5 and CurrentState ~= 4 then
		SetState(4)
	end
end

function Reinit()
	SetState(1)
end

function PreloadAI(object)
	this = object

	_EngineFuncs[359](this.World, "WORLD_AI_DisplayScene", this.SceneId, false)
	PreloadFBX()

	local uid = _CScript.S03770792633994897650922102349857039842514()
	ArrowFBX = MEDIA_Preload(".\\DATA\\Assets\\UI\\Arrow\\arrow_highlight.fbx" .. "[" .. uid .. "].UNIC")
	LUA_ManSave = MEDIA_Preload(".\\LUA\\AI\\MAN_SAVE.LUA")
	Curves = MEDIA_Preload("./DATA/CURVES/TutoControllerAppear.crv")
	LuaDialogBox = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX.LUA")
	LuaManDialogBoxes = MEDIA_Preload(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
	Media_PS4 = {
		L1 = MEDIA_Preload("./DATA/Assets/UI/Pictos/Ps4_NavArmory_LeftPanel.png"),
		L2 = MEDIA_Preload("./DATA/Assets/UI/Pictos/Ps4_NavArmory_LeftTrigger.png"),
		R1 = MEDIA_Preload("./DATA/Assets/UI/Pictos/Ps4_NavArmory_RightPanel.png"),
		R2 = MEDIA_Preload("./DATA/Assets/UI/Pictos/Ps4_NavArmory_RightTrigger.png"),
		Square = MEDIA_Preload("./DATA/Assets/UI/Pictos/Ps4_NavArmory_S.png")
	}
	TouchPadMask = {
		Center = MEDIA_Preload("./DATA/Assets/UI/HandsGesture/textures/ViveTouchMaskCenter.png"),
		Down = MEDIA_Preload("./DATA/Assets/UI/HandsGesture/textures/ViveTouchMaskDown.png"),
		Left = MEDIA_Preload("./DATA/Assets/UI/HandsGesture/textures/ViveTouchMaskLeft.png"),
		Right = MEDIA_Preload("./DATA/Assets/UI/HandsGesture/textures/ViveTouchMaskRigh.png"),
		Up = MEDIA_Preload("./DATA/Assets/UI/HandsGesture/textures/ViveTouchMaskUp.png"),
		Grip = MEDIA_Preload("./DATA/Assets/TextureBank/Colours/10.png"),
		White = MEDIA_Preload("./DATA/Assets/TextureBank/Colours/10.png")
	}
	AFTER_TRANSPARENCE = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\AFTER_TRANSPARENCE.LUA")
	FontIndex = MEDIA_Preload(Font_ToString(FONTS.PlayerName))

	return MediasToPreload
end

function InitAI(object)
	this = object
	CrvAppearIndex = _CScript.S0051030082172959935313410234985703(Curves, "Appear")

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](285, "OnControllerTutoShow")

	local hmd, ctrlname = GetController()

	SetupVisuals(ctrlname)

	TeleportToFinalPositionRequired = true
	Hidden = {}

	for i = 1, 5 do
		Hidden[i] = false
	end

	StateTimer = 0
	StepTimer = 0
	CurrentState = 1

	SetState(0)

	LocalMatrix_MovementOffsets_Current = Matrix()
	LocalVector_PseudoLerpOffset = Vector4()
	AvailableMovementsTable = {
		Rotate_QuarterLeft = {
			method = AddOffsetToMatrix_EulerAngles,
			param = Vector4(0, math.pi / 2, 0)
		},
		Rotate_EighthLeft = {
			method = AddOffsetToMatrix_EulerAngles,
			param = Vector4(0, math.pi / 4, 0)
		},
		Rotate_QuarterRight = {
			method = AddOffsetToMatrix_EulerAngles,
			param = Vector4(0, -math.pi / 2, 0)
		},
		Rotate_Half = {
			method = AddOffsetToMatrix_EulerAngles,
			param = Vector4(0, math.pi, 0)
		},
		Pitch_QuarterFront = {
			method = AddOffsetToMatrix_EulerAngles,
			param = Vector4(-math.pi / 2, 0, 0)
		},
		Pitch_QuarterBack = {
			method = AddOffsetToMatrix_EulerAngles,
			param = Vector4(math.pi / 2, 0, 0)
		},
		Strafe_Right = {
			method = AddOffsetToMatrix_Position,
			param = Vector4(0, 0, 10)
		},
		Strafe_Left = {
			method = AddOffsetToMatrix_Position,
			param = Vector4(0, 0, -10)
		},
		Move_Front = {
			method = AddOffsetToMatrix_Position,
			param = Vector4(10, 0, 0)
		},
		Move_Back = {
			method = AddOffsetToMatrix_Position,
			param = Vector4(-10, 0, 0)
		}
	}

	AddInput("Show", Show)
	AddInput("Hide", Hide)
	AddInput("Success", Successfull)
	AddInput("Reinit", Reinit)
	Editor_AddProperties()

	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.I)
	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)
end

function OnControllerTutoShow(luaindex, attach)
	if not IsHidden() and _CScript.S03770792633994897650922102349857039842514() ~= luaindex and attach == this.Attach then
		Successfull()
	end
end

ViveTouchPadShader = _EngineFuncs[292]([[
	float4 R = 0;
	float height = FETCH_B(tx0, TexCoord);
	R.rgb =  height * float3(1, 0, 0) * 0.1 * saturate(FBX_vector0);
	R.rgb += height * FBX_vector1;
	RETURN(R);
]])
SceneHelper = {
	Opacity = 0,
	AppearSpeed = 0.005,
	LastScale = 0,
	AppearFactorWanted = 1,
	Scale = 0,
	Visible = false,
	Hidden = false,
	AppearFactor = 0,
	Update = function (H, action)
		if not PlainFBX or not OutliningFBX then
			return
		end

		local delta = H.AppearSpeed * _CScript.S0920048163272665575829650234985703984()
		local wanted = 1

		if H.Hidden or IsHidden() then
			wanted = 0
		end

		local visible = H.Visible

		if H.AppearFactor ~= wanted then
			if H.AppearFactor < wanted then
				H.AppearFactor = math.min(H.AppearFactor + delta, wanted)
				H.Scale = _CScript.S0050096819043057966993260234985703(Curves, CrvAppearIndex, H.AppearFactor) * 2
				H.LastScale = H.Scale
				H.Opacity = 1
			else
				H.AppearFactor = math.max(H.AppearFactor - delta, wanted)
				H.Opacity = H.AppearFactor
				H.Scale = H.LastScale
			end
		end

		H.Visible = H.AppearFactor > 0

		if visible ~= H.Visible then
			if H.Visible then
				_CScript.S08710642542019202394632002349857039(PlainFBX)
				RestoreHilighting()

				if action and action.ShowLazer then
					-- Nothing
				end
			else
				_CScript.S081711314575663194671414023498570(PlainFBX)
				ClearHilighting()
			end
		end
	end,
	Display = function (H, mat)
		if not H.Visible then
			return
		end

		if not PlainFBX or not OutliningFBX then
			return
		end

		local mediaId = PlainFBX

		_CScript.S08550122798525662615856702349857039842514(mediaId, 0, mat * H.Scale)
		_FFILocalFuncs[91](mediaId)
		_EngineFuncs[286](mediaId)

		if GetHmd() == 6 then
			_CScript.S0863045077501208287361270234985703984251(mediaId, 0, Vector4(0.2, 0.2, 0, 0))
			AddFBXToScene_UI_Transparency(mediaId, H.AppearFactor, Vector4(-1), true, 1)
		else
			local color = Vector4(0.1, 0.5, 1, 0.5) * H.Opacity

			AddFBXToScene_Hologram(mediaId, color, 1, nil, 0, 0)
		end

		_CScript.S08550122798525662615856702349857039842514(OutliningFBX, 0, mat)

		for _, outliningBoneIndexInScene in pairs(OutliningBonesArray) do
			_CScript.S08550122798525662615856702349857039842514(OutliningFBX, outliningBoneIndexInScene, _EngineFuncs[285](mediaId, outliningBoneIndexInScene))
		end

		_EngineFuncs[286](OutliningFBX)

		local action = GetActionFromName(this.PlayedAction)

		if action.PlayList and IndexToPlayInList > 0 and IndexToPlayInList <= #action.PlayList then
			local step = action.PlayList[IndexToPlayInList]
			local mask = step.OutlineMask
			local speed = 0.006
			local maxFactor = 1.25

			if mask then
				if mask.Speed then
					speed = mask.Speed
				end

				if mask.Max then
					maxFactor = mask.Max
				end
			end

			local maskFactor = math.min(speed * StepTimer, maxFactor)
			local addColor = Vector4(0.6, 0.15, 0.5, 1) * 0.06

			_CScript.S0863045077501208287361270234985703984251(OutliningFBX, 1, addColor)
			_CScript.S0863045077501208287361270234985703984251(OutliningFBX, 0, Vector4(maskFactor))

			if mask and mask.Texture and TouchPadMask[mask.Texture] then
				maskTexture = TouchPadMask[mask.Texture]

				_CScript.S09141530780898188106153502349857039842514632(OutliningFBX, TouchPadObject, 0, 0, maskTexture)
			end
		end

		if GetHmd() == 6 then
			local color = Vector4(0, 0.5, 0.5, 0)

			_CScript.S0863045077501208287361270234985703984251(OutliningFBX, 0, color)
			_CScript.S0863045077501208287361270234985703984251(OutliningFBX, 1, Vector4(1, 0.15, 0.25, 0))
			AddFBXToScene_UI_Transparency(OutliningFBX, H.AppearFactor, Vector4(-1), true, 1)
		else
			AddFBXToScene_Hologram(OutliningFBX, Vector4(0), 1, nil, 0, 0)
		end
	end
}
local ArrowShader = _EngineFuncs[292]([[
	float4 R = FETCHLOD_A(tx0, TexCoord,0);
	float3 color = FBX_vector0.xyz;
	RETURN(float4(R.xyz * color * 0.1, 1));
]])
local ArrowShaderPS4 = _EngineFuncs[292]([[
	float4 R = FETCHLOD_A(tx0, TexCoord,0);
	float3 color = FBX_vector0.xyz;
	RETURN(float4(R.xyz * color.xyz,0.8));
]])
ArrowHelper = {
	CyclingCurve = true,
	AppearSpeed = 0.005,
	LastScale = 0,
	UserScale = 1,
	Opacity = 0,
	Amp = 2,
	MoveSpeed = 0.001,
	Scale = 0,
	MoveCurve = "ArrowMove",
	Visible = false,
	Hidden = true,
	AppearFactor = 0,
	EnableMove = true,
	MoveFactor = 0,
	Move = 0,
	StartOffset = Vector4(0, 25, 0),
	EndOffset = Vector4(0, 5, 0),
	Update = function (H)
		local delta = H.AppearSpeed * _CScript.S0920048163272665575829650234985703984()
		local wanted = 1

		if H.Hidden or IsHidden() then
			wanted = 0
		end

		if H.AppearFactor ~= wanted then
			if H.AppearFactor < wanted then
				H.AppearFactor = math.min(H.AppearFactor + delta, wanted)
				H.Scale = _CScript.S0050096819043057966993260234985703(Curves, CrvAppearIndex, H.AppearFactor) * 2
				H.LastScale = H.Scale
				H.Opacity = 1
			else
				H.AppearFactor = math.max(H.AppearFactor - delta, wanted)
				H.Opacity = H.AppearFactor
				H.Scale = H.LastScale
			end
		end

		H.Visible = H.AppearFactor > 0
		H.Move = 0

		if H.Visible and H.EnableMove then
			local crvIndex = _CScript.S0051030082172959935313410234985703(Curves, H.MoveCurve)
			H.MoveFactor = H.MoveFactor + _CScript.S0920048163272665575829650234985703984() * H.MoveSpeed

			if H.MoveFactor > 1 then
				if H.CyclingCurve then
					while H.MoveFactor > 1 do
						H.MoveFactor = H.MoveFactor - 1
					end
				else
					H.MoveFactor = 1
				end
			end

			H.Move = (_CScript.S0050096819043057966993260234985703(Curves, crvIndex, H.MoveFactor) - 0.5) * H.Amp
		end
	end,
	ComputeForSlot = function (H, playerLUA, slot, finalMatrix, arrowMatrix)
		local slotPos = _EngineFuncs[359](playerLUA, "GetSlotGlobalPosFromIndex", slot)
		local arrowOffset = Vector4(0, 0, -10, 1)
		arrowOffset = arrowOffset + Vector4(-10, -10, -10, 0)

		if GetController() == 3 then
			arrowOffset = Vector4(5, -15, 15, 0)
		end

		local startPos = finalMatrix.T + arrowOffset * arrowMatrix
		local endPos = slotPos - Vector4(0, 0, 10, 0)

		return startPos, endPos
	end,
	ComputeForController = function (H, finalMatrix, arrowMatrix)
		local startPos = finalMatrix.T + H.StartOffset * arrowMatrix
		local endPos = finalMatrix.T + H.EndOffset * arrowMatrix

		return startPos, endPos
	end,
	ComputeMatrix = function (H, playerLUA, slot, finalMatrix, arrowMatrix)
		local startPos, endPos = nil

		if slot ~= nil then
			startPos, endPos = H:ComputeForSlot(playerLUA, slot, finalMatrix, arrowMatrix)
		else
			startPos, endPos = H:ComputeForController(finalMatrix, arrowMatrix)
		end

		local dir = endPos - startPos
		dir.w = 0
		dir = dir:Normalize()

		if slot then
			local f = math.min(math.max(0, (-0.5 - dir.z) * 2), 1)

			if f > 0 then
				dir = _FFILocalFuncs[163](dir, Vector4(0, 0, -1, 0), f)
			end
		end

		local M = Matrix() * 1
		M.T = startPos
		M.J = dir:Normalize()
		M.T = M.T - ArrowHelper.Move * M.J * 5
		M.K = (M.I^M.J):Normalize()
		M.I = (M.J^M.K):Normalize()
		M.T.w = 1
		local cam = _EngineFuncs[352](this.World, 10)
		local toCam = M.T - cam.T
		toCam = toCam:Normalize()
		M.K = toCam
		M.I = (M.J^M.K):Normalize()
		M.J = (M.K^M.I):Normalize()

		return M
	end,
	Display = function (H, mat)
		if not H.Visible then
			return
		end

		local num = _CScript.S08081604352425379654006602349857039842514(ArrowFBX)

		_CScript.S08550122798525662615856702349857039842514(ArrowFBX, 0, mat * 12 * H.Scale * H.UserScale * H.Opacity)
		_EngineFuncs[286](ArrowFBX)

		if GetHmd() == 6 then
			if not ShaderTransparencySpecial then
				local LastParallelRender = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\LAST_PARALLEL_RENDER.LUA")
				ShaderTransparencySpecial = _EngineFuncs[357](LastParallelRender, "GetShaderTransparencySpecial")
			end

			for i = 0, num - 1 do
				_CScript.S08620667089072943714790102349857039842514632527(ArrowFBX, i, ArrowShaderPS4, ShaderTransparencySpecial)
			end

			_CScript.S0863045077501208287361270234985703984251(ArrowFBX, 0, Vector4(0.8, 0, 0.1) * 0.8)
			AddFBXToScene_UI_Transparency(ArrowFBX, 1)
		else
			for i = 0, num - 1 do
				_CScript.S08620667089072943714790102349857039842514632527(ArrowFBX, i, ArrowShader, Shader_Transp)
				_FFILocalFuncs[105](ArrowFBX, i, 2, -1)
			end

			_CScript.S0863045077501208287361270234985703984251(ArrowFBX, 0, Vector4(1.6, 0.1, 0.3) * 1)
			AddFBXToScene(ArrowFBX)
		end
	end,
	ApplyArrowParams = function (H, params)
		if not params or not params.Show then
			H.Hidden = true

			return
		end

		H.Hidden = false
		H.UserScale = params.Scale or 1
		H.StartOffset = params.StartOffset or Vector4(0, 25, 0)
		H.EndOffset = params.EndOffset or Vector4(0, 5, 0)
		H.EnableMove = params.EnableMove == nil and true or params.EnableMove
		H.MoveCurve = params.MoveCurve or "ArrowMove"
		H.CyclingCurve = params.CyclingCurve == nil and true or params.CyclingCurve
		H.Amp = params.Amp or 2

		if not H.CyclingCurve then
			H.MoveFactor = 0
		end
	end
}
TextHelper = {
	Opacity = 0,
	AppearSpeed = 0.005,
	ScaleText = 0.7,
	AppearFactorWanted = 1,
	AppearFactor = 0,
	Update = function (H, data)
		local delta = H.AppearSpeed * _CScript.S0920048163272665575829650234985703984()
		local factorWanted = H.AppearFactorWanted

		if H.NextData ~= nil then
			factorWanted = 0
		end

		if H.AppearFactor ~= factorWanted then
			if H.AppearFactor < factorWanted then
				H.AppearFactor = math.min(H.AppearFactor + delta, factorWanted)
				H.Opacity = H.AppearFactor
			else
				H.AppearFactor = math.max(H.AppearFactor - delta, factorWanted)
				H.Opacity = H.AppearFactor
			end
		end

		if data and data.TextLocId then
			local text = LOC(data.TextLocId, "")

			if data.Input ~= nil then
				local input = nil

				if type(data.Input) == "table" then
					input = INPUT_KeyboardMouse_GetInputText(data.Input[1])

					for i, inp in ipairs(data.Input) do
						if i > 1 then
							input = input .. ", " .. INPUT_KeyboardMouse_GetInputText(inp)
						end
					end
				else
					input = INPUT_KeyboardMouse_GetInputText(data.Input)
				end

				input = "##CFF0" .. input .. "##CFFF"
				text = LOC(data.TextLocId, input)
			end

			if data.TextArg ~= nil then
				text = LOC(data.TextLocId, "[..]")
			end

			if not H.Data or H.Data.Text ~= text or H.Data.AlignX ~= data.AlignX then
				H.NextData = {
					Text = text,
					Offset = data.Offset or Vector4(0),
					AlignX = data.AlignX
				}
			end
		else
			H.NextData = {}
		end

		if H.NextData and (not H.Data or H.AppearFactor == 0) then
			if H.NextData.Text == nil then
				H.Data = nil
			else
				H.Data = H.NextData
			end

			H.NextData = nil
		end
	end,
	Display = function (H, data, positionAnchorMatrix)
		if H.Data == nil then
			return
		end

		local textPos = Vector4(10, -8, 0, 1)

		if this.OffsetFromAttach_Pos then
			textPos = textPos + this.OffsetFromAttach_Pos
		end

		textPos = textPos + H.Data.Offset

		if H.Data.Size == nil or H.Data.Size.w == 0 then
			H.Data.Size = _FFILocalFuncs[184](FontIndex, H.Data.Text) * H.ScaleText * this.GlobalTextScale
		end

		textPos = textPos * positionAnchorMatrix
		local offset = Vector4(0)

		if H.Data.AlignX and H.Data.Size then
			if H.Data.AlignX == "left" then
				offset.x = H.Data.Size.w / 2
			elseif H.Data.AlignX == "right" then
				offset.x = -H.Data.Size.w / 2
			end
		end

		textPos.w = H.ScaleText * this.GlobalTextScale
		local drawWithIcon = false
		local ztest = not INPUT_IsNoVR()

		if (GetController() == 6 or GetController() == 61) and data.TextArg ~= nil and Media_PS4[data.TextArg] ~= nil then
			if not H.Data.SplitDone then
				H.Data.SplitDone = true
				local index = H.Data.Text:find("[..]")

				if index then
					H.Data.TextLeft = H.Data.Text:sub(1, index - 2)
					H.Data.TextRight = H.Data.Text:sub(index + 4)
					H.Data.SizeLeft = _FFILocalFuncs[184](FontIndex, H.Data.TextLeft)
					H.Data.SizeRight = _FFILocalFuncs[184](FontIndex, H.Data.TextRight)
				end
			end

			local image = Media_PS4[data.TextArg]

			if H.Data.TextLeft and H.Data.TextRight then
				if H.Data.AlignX == "left" then
					offset.x = 0
				elseif H.Data.AlignX == "right" then
					offset.x = -(H.Data.SizeLeft.z + 100 + H.Data.SizeRight.z)
				else
					offset.x = -(H.Data.SizeLeft.z + 100 + H.Data.SizeRight.z) / 2
				end

				offset.y = -H.Data.SizeLeft.w / 2
				offset.z = -1

				Draw2DText(textPos, H.Data.TextLeft, Vector4(1, 1, 1, 1) * H.Opacity, ztest, offset, FontIndex, positionAnchorMatrix.J)

				offset.x = offset.x + H.Data.SizeLeft.z
				local imagePos = textPos * 1
				local imageOffset = Vector4((offset.x + 50) * 2, offset.y / 2, 0, 0)
				imagePos.w = imagePos.w * 3
				imageOffset = imageOffset / 3

				Draw2DSprite(imagePos, image, Vector4(1, 1, 1, 1), ztest, positionAnchorMatrix.J, nil, imageOffset)

				offset.x = offset.x + 100

				Draw2DText(textPos, H.Data.TextRight, Vector4(1, 1, 1, 1) * H.Opacity, ztest, offset, FontIndex, positionAnchorMatrix.J)

				drawWithIcon = true
			end
		end

		if not drawWithIcon then
			Draw2DText(textPos, H.Data.Text, Vector4(1, 1, 1, 1) * H.Opacity, ztest, offset, FontIndex, positionAnchorMatrix.J)
		end
	end
}
WeaponPulseOn = {}

function UpdateWeaponPulse(action)
	PreviousShowWeaponPulse = ShowWeaponPulse or false

	if IsHidden() or CurrentState == 5 or CurrentState == 4 then
		ShowWeaponPulse = false
	else
		ShowWeaponPulse = action and action.PlayerSlotHelper and action.PlayerSlotHelper.ShowWeaponPulse or false
	end

	if ShowWeaponPulse == PreviousShowWeaponPulse then
		return
	end

	local params = {
		Offset = Vector4()
	}

	if ShowWeaponPulse then
		local pulsingWeaponLUA = nil
		local playerLUA = _EngineFuncs[352](this.World, 44)

		if playerLUA and action.PlayerSlotHelper and action.PlayerSlotHelper.Slot then
			pulsingWeaponLUA = _EngineFuncs[359](playerLUA, "GetSlotObjectLua", action.PlayerSlotHelper.Slot)
		end

		if pulsingWeaponLUA then
			WeaponPulseOn[pulsingWeaponLUA] = true

			_EngineFuncs[356](pulsingWeaponLUA, "PULSEWP_SetState", true, params)
		end
	else
		for k, _ in pairs(WeaponPulseOn) do
			_EngineFuncs[356](k, "PULSEWP_SetState", false, params)
		end

		WeaponPulseOn = {}
	end
end

function UpdateAI()
	local shouldBeHiddenByMenu = _EngineFuncs[357](LuaManDialogBoxes, "MDB_MainMenuOpened") or _EngineFuncs[357](LuaDialogBox, "HasSomeDialogBoxesWithInteraction")

	if IsHiddenByReason(4) ~= shouldBeHiddenByMenu then
		SetHidden(shouldBeHiddenByMenu, 4)
	end

	StateTimer = math.min(StateTimer + _CScript.S0920048163272665575829650234985703984(), 999999999)
	StepTimer = StepTimer + _CScript.S0920048163272665575829650234985703984()
	local playedActionContent = GetActionFromName(this.PlayedAction)

	SceneHelper.Update(SceneHelper, playedActionContent)
	ArrowHelper.Update(ArrowHelper)
	TextHelper.Update(TextHelper, playedActionContent and playedActionContent.PlayerSlotHelper or nil)
	UpdateWeaponPulse(playedActionContent)

	if CurrentState == 4 and not SceneHelper.Visible then
		SetState(5)
	end

	if CurrentState == 5 then
		return
	end

	if playedActionContent == nil then
		return
	end

	if CurrentState == 1 then
		SetState(2)
	elseif CurrentState == 2 then
		local allEntriesHaveEnded = true
		local playlistEntry = nil

		if playedActionContent.PlayList and IndexToPlayInList <= #playedActionContent.PlayList then
			playlistEntry = playedActionContent.PlayList[IndexToPlayInList]

			if playlistEntry.AnimationNames ~= nil then
				for _, entryName in pairs(playlistEntry.AnimationNames) do
					local animDuration = 0
					local playedAnim = GetAnimationFromName(entryName)

					if playedAnim then
						local animIndex = playedAnim.Index

						if PlainFBX then
							if playedAnim.NormalPlay then
								local factor = playedAnim.SpeedFactor or 1
								animDuration = _CScript.S08000936179975461799825802349857039842514(PlainFBX, animIndex) / factor

								_FFILocalFuncs[222](PlainFBX, animIndex, 0, StateTimer * factor, 0)
							else
								local animRealDuration = playedAnim.ForcedDuration

								if animRealDuration == nil then
									animRealDuration = _CScript.S08000936179975461799825802349857039842514(PlainFBX, animIndex)
								end

								animDuration = animRealDuration * 5
								local animCursor = 1 - math.min(StateTimer / animDuration, 1)

								_FFILocalFuncs[222](PlainFBX, animIndex, 0, 1, animCursor)
							end
						end
					end

					if StateTimer < animDuration then
						allEntriesHaveEnded = false
					end
				end
			end

			if playlistEntry.MovementNames ~= nil then
				LocalMatrix_MovementOffsets_Current = _FFILocalFuncs[156](LocalMatrix_MovementOffsets_Current, LocalMatrix_MovementOffsets_Target, _CScript.S0920048163272665575829650234985703984() / 1000 * 16)

				if StateTimer < 300 then
					allEntriesHaveEnded = false
				end
			end
		end

		if allEntriesHaveEnded then
			CooldownDelay = 500

			if playlistEntry then
				CooldownDelay = playlistEntry.CooldownDelay

				if playlistEntry.CooldownDelayFunction and _G[playlistEntry.CooldownDelayFunction] then
					CooldownDelay = _G[playlistEntry.CooldownDelayFunction](playlistEntry)
				end

				if CooldownDelay == nil then
					CooldownDelay = 0
				end
			end

			SetState(3)
		end
	elseif CurrentState == 3 and CooldownDelay <= StateTimer then
		SetState(2)
	end
end

function UpdatePostMotion()
	if IsHidden() and not SceneHelper.Visible then
		return
	end

	local playerLUA = _EngineFuncs[352](this.World, 44)

	if playerLUA == nil then
		return
	end

	local PlayerBodyMotionIndex = LUA_GetMotionID(playerLUA)

	if PlayerBodyMotionIndex == nil then
		return
	end

	local camMatrix = _EngineFuncs[352](this.World, 10)

	if camMatrix == nil then
		return
	end

	local handSign = this.Attach == "LeftHand" and 1 or -1

	if CurrentAction then
		if CurrentAction.Side == 0 then
			handSign = 0
		elseif CurrentAction.Side == 1 then
			handSign = 1
		else
			handSign = -1
		end
	end

	local positionAnchorMatrix = camMatrix * 1
	positionAnchorMatrix.T = positionAnchorMatrix.T + positionAnchorMatrix.I * handSign * -10 + positionAnchorMatrix.J * -20 + positionAnchorMatrix.K * -75
	local bodyMatrix = _FFILocalFuncs[78](PlayerBodyMotionIndex)
	local totalOffsetFromBodyToPos = positionAnchorMatrix.T * _FFILocalFuncs[159](bodyMatrix)
	totalOffsetFromBodyToPos.w = 0

	if TeleportToFinalPositionRequired then
		LocalVector_PseudoLerpOffset = totalOffsetFromBodyToPos
		TeleportToFinalPositionRequired = false
	else
		LocalVector_PseudoLerpOffset = _FFILocalFuncs[163](LocalVector_PseudoLerpOffset, totalOffsetFromBodyToPos, _CScript.S0920048163272665575829650234985703984() / 1000 * 3)
		LocalVector_PseudoLerpOffset.y = totalOffsetFromBodyToPos.y
	end

	positionAnchorMatrix.T = bodyMatrix.T + LocalVector_PseudoLerpOffset * bodyMatrix
	local orientationAnchorMatrix = camMatrix * 1
	orientationAnchorMatrix.T = Vector4(0, 0, 0, 1)
	local finalMatrix = LocalMatrix_RotationTemplateOffsets * LocalMatrix_RotationActionOffsets
	finalMatrix = finalMatrix * LocalMatrix_MovementOffsets_Current * orientationAnchorMatrix
	local arrowMatrix = finalMatrix
	local playedActionContent = GetActionFromName(this.PlayedAction)
	local doRandomMove = true

	if playedActionContent and playedActionContent.RandomMove == false then
		doRandomMove = false
	end

	if doRandomMove then
		local rot = _FFILocalFuncs[125](Vector4(0, 0, 1) * math.sin(_CScript.S09231836102136961342571202349857039() * math.pi * 0.001) * math.pi / 32)
		finalMatrix = finalMatrix * rot
	end

	local position = this.OffsetFromAttach_Pos or _FFILocalFuncs[202]()

	if playedActionContent ~= nil and playedActionContent.Offset_Pos then
		positionAnchorMatrix.T = positionAnchorMatrix.T + playedActionContent.Offset_Pos
	end

	local scale = 1

	if playedActionContent ~= nil and playedActionContent.Scale then
		scale = playedActionContent.Scale
	end

	finalMatrix.T = finalMatrix.T + position
	finalMatrix = finalMatrix * this.FBXScale * scale
	finalMatrix.T = finalMatrix.T * positionAnchorMatrix

	SceneHelper.Display(SceneHelper, finalMatrix)
	_CScript.S09070326096332005113306202349857039842514(this.SndID, finalMatrix.T, finalMatrix.I)

	if playedActionContent ~= nil and playedActionContent.PlayerSlotHelper ~= nil then
		if playedActionContent.PlayerSlotHelper.TextLocId then
			TextHelper.Display(TextHelper, playedActionContent.PlayerSlotHelper, positionAnchorMatrix * scale)
		end

		if ArrowHelper.Visible then
			local m1 = ArrowHelper.ComputeMatrix(ArrowHelper, playerLUA, playedActionContent.PlayerSlotHelper.Slot, finalMatrix, arrowMatrix)

			ArrowHelper.Display(ArrowHelper, m1)
		end
	end
end

function DrawEditor()
	local mat = _FFILocalFuncs[99](this.EditorMediaIndex)
	EditPos = mat.T:Clone()
	EditPos.w = 1
	local cam = _EngineFuncs[352](this.World, 10)
	local dist = (cam.T - EditPos):Norm()
	EditPos.w = math.max(0.5, 500 / dist)
	local text = this.PlayedAction or "!no action"

	Draw2DText(EditPos, text, Vector4(1, 0, 1, 1), false, Vector4(0))
end

function Editor_AddProperties()
	AddPropertyFloat("Action", "GetPlayedAction", "SetPlayedAction", "GetPlayedActionRange")
end

function GetPlayedAction()
	for i = 1, #this.ActionsList do
		if this.ActionsList[i].Name == this.PlayedAction then
			return i
		end
	end

	return 0
end

function SetPlayedAction(value)
	action = math.floor(value)

	if action >= 1 and action <= #this.ActionsList then
		this.PlayedAction = this.ActionsList[action].Name
	else
		this.PlayedAction = nil
	end
end

function GetPlayedActionRange()
	return Vector4(0, #this.ActionsList, 1)
end

function SaveGizmos()
	local saveParam = {
		PlayedAction = this.PlayedAction
	}

	return saveParam
end
