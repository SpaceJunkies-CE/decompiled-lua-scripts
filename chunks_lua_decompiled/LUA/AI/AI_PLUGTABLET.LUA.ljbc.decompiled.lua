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
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_WIDGET.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_ARMORY_HANDLE.LUA")

FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")

function PreloadAI(object)
	this = object

	SetupScreen(4, "W:256 H:128 B:4 T:0 Z:0 S:0 M:1 C:00000000 [PlugtabletName" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID", nil, Font_ToString(FONTS.WidgetsDefault), this.NameAnchorOffset, this.NameAnchorRotation, this.NameAnchorInclinaison, this.NameWidth, 0.03)

	return MediasToPreload
end

function InitAI(object)
	this = object

	LIB_Init()

	this.ShowingDuration = 0.25
	this.HiddingDuration = 0.25
	this.NameAnchorGrabTransfo = Matrix()

	if this.NameAnchorGrabInclinaison then
		this.NameAnchorGrabTransfo = _FFILocalFuncs[125](Vector4(-this.NameAnchorGrabInclinaison))
	end

	if this.NameAnchorGrabOffset then
		this.NameAnchorGrabTransfo.T = this.NameAnchorGrabOffset
		this.NameAnchorGrabTransfo.T.w = 1
	end

	if this.NameAnchorGrabScale then
		this.NameAnchorGrabTransfo = this.NameAnchorGrabTransfo * this.NameAnchorGrabScale
	end

	DisplayCursor = 0
	IsEnabled = false
	IsLocked = false
	IsNew = false
	IsUsed = false
	CurrentDT = 0

	SetRenderScreenDirty(2, true)
	SetRenderScreenDirty(4, true)

	ObjectsToScale = {}
	NameLocID = "PLUG_Default"
	AnchorBoneIndex = _EngineFuncs[272](this.SceneMediaIndex, "ObjSnapPoint")
	local baseWidget = WIDGET_FactoryWidget(this.BaseWidgetData)
	local fbxWidget = baseWidget.WidgetBinding.GetSubWidgetByLabel("Fbx")

	baseWidget.Create()

	BaseWidgetInstance = baseWidget
	FbxWidgetInstance = fbxWidget
	local isLocked = false

	if this.PlugID then
		DbElement = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Plugs", this.PlugID)
		NameLocID = DbElement.NameLocID
		isLocked = not _EngineFuncs[357](MAN_PROGRESSION, "IsRewardUnlocked", "Plugs", this.PlugID)

		SetShopInfo(DbElement.ShopInfo)
		fbxWidget.PlugsHandler.AddPlugID(this.PlugID)
	end

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](292, "OnRewardUnlocked")
	SetIsHandleVisible(false)
	SetState(0, "Hidden")
	_EngineFuncs[377](7, "PreloadStrings", bit.bor(2147483648.0, 1))
	_EngineFuncs[377](7, "RenderScreens", 1)
	SetUseRingExtended()
	SetIsNew(this.IsNew)
	SetIsLocked(isLocked)
	SetIsEnabled(true)
	OnLuaEnd(function ()
		if BaseWidgetInstance then
			BaseWidgetInstance.Destroy()
		end
	end)
end

function SetIsNew(isNew)
	IsNew = isNew
end

function SetIsLocked(isLocked)
	if IsLocked ~= isLocked then
		IsLocked = isLocked

		if isLocked then
			SetIsButtonShop(true)
		else
			SetIsButtonShop(false)
		end
	end
end

function PreloadStrings()
	local backupFont = _CScript.S017905355350214736570639023498570398425146()

	_FFILocalFuncs[16](GetScreen(1).FontMediaIndex)
	_CScript.S019505629981053456114327023498570398425146(LOC("ARMORY_Select"))
	_FFILocalFuncs[16](backupFont)
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "PreloadStrings")
end

function RenderScreens()
	local backupFont = _CScript.S017905355350214736570639023498570398425146()
	local lockedScreen = GetScreen(2)

	if lockedScreen and lockedScreen.IsRenderDirty then
		DRW_LockedScreen()

		lockedScreen.IsRenderDirty = nil
	end

	local inputScreen = GetScreen(1)

	if inputScreen and inputScreen.IsRenderDirty then
		DRW_InputScreen(LOC("ARMORY_Select"))

		inputScreen.IsRenderDirty = nil
	end

	local nameScreen = GetScreen(4)

	if nameScreen and nameScreen.IsRenderDirty then
		DRW_NameScreen(LOC(NameLocID), LOCrelativeScale())

		nameScreen.IsRenderDirty = nil
	end

	_FFILocalFuncs[16](backupFont)
	WIDGET_UpdateWidgetsToRender()
end

local Super_AddFBXToScene_Outlined = AddFBXToScene_Outlined
local Super_AddFBXToScene_ForceField = AddFBXToScene_ForceField

function AddFBXToScene_Outlined(fbx, color, Thickness, ColorHiden, ColorEffect, bias)
	if FbxWidgetInstance and FbxWidgetInstance.MeshMediaIndex and FbxWidgetInstance.IsMeshSetup then
		local outineHead = FbxWidgetInstance.PlugsHandler.PlugsCount == 0

		Super_AddFBXToScene_Outlined(FbxWidgetInstance.MeshMediaIndex, color, Thickness, ColorHiden, ColorEffect, bias, outineHead)

		for _, v in pairs(FbxWidgetInstance.PlugsHandler.PlugsList) do
			if v.FbxMediaIndex and not v.IsLoading then
				Super_AddFBXToScene_Outlined(v.FbxMediaIndex, color, Thickness, ColorHiden, ColorEffect, bias)
			end
		end
	end

	IsOutlineAddedThisFrame = true
end

function AddFBXToScene_ForceField(fbx, Grow, Tiling, Speed, MainColor, ArcColor, Position)
	if FbxWidgetInstance and FbxWidgetInstance.MeshMediaIndex and FbxWidgetInstance.IsMeshSetup then
		Super_AddFBXToScene_ForceField(FbxWidgetInstance.MeshMediaIndex, Grow, Tiling, Speed, MainColor, ArcColor, Position)

		for _, v in pairs(FbxWidgetInstance.PlugsHandler.PlugsList) do
			if v.FbxMediaIndex and not v.IsLoading then
				Super_AddFBXToScene_ForceField(v.FbxMediaIndex, Grow, Tiling, Speed, MainColor, ArcColor, Position)
			end
		end
	end
end

function GetPlugID()
	return this.PlugID
end

function UpdateAI()
	LIB_Update()

	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	StateUpdate[0]()

	if BaseWidgetInstance then
		BaseWidgetInstance.UpdateState(CurrentDT)
	end

	UpdateScreens()
	UpdateTriggerInput(OnTriggerValidate, OnTriggerShop, CurrentDT)
	UpdateTriggerPos(CurrentTriggerPos, "AddTrigger")
	UpdateGrabbedPulse()
	UpdateGrabbedTransitionCursor(CurrentDT)
	UpdateValidationSequence(CurrentDT)
	UpdateShopSequence(CurrentDT)
	UpdateForceField(CurrentDT)
end

function OnTriggerValidate(handSide)
	if this.SndID then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Menu_Armory_PlayerCard_Selection")
	end

	if this.ArmoryLuaIndex and this.OnValidateCallbackFunctionName then
		_EngineFuncs[356](this.ArmoryLuaIndex, this.OnValidateCallbackFunctionName, _CScript.S03770792633994897650922102349857039842514(), handSide, this.PlugID)
	end

	PlayValidationSequence(FbxWidgetInstance)
	PlayForceField()
end

function OnTriggerShop(handSide)
	BuyItem("Plugs", this.PlugID)
end

function OnRewardUnlocked(rewardType, rewardID)
	if rewardType == "Plugs" and rewardID == this.PlugID then
		SetIsLocked(false)
	end
end

function OnHiddenByWidget(isHidden)
	IsHidden = isHidden
end

function UpdatePostMotion()
	_EngineFuncs[286](this.SceneMediaIndex)

	local tabletMatrix = _EngineFuncs[285](this.SceneMediaIndex, AnchorBoneIndex)

	if BaseWidgetInstance then
		local widgetMatrix = tabletMatrix:Clone()
		widgetMatrix = _FFILocalFuncs[153](widgetMatrix, "I", math.pi * 0.5)

		BaseWidgetInstance.UpdateMatrix(widgetMatrix, not IsHidden)

		if IsUsed and not IsOutlineAddedThisFrame then
			AddFBXToScene_Outlined(this.SceneMediaIndex, Vector4(1, 1, 1, 0), 1.5, nil, nil, 30)
		end
	end

	if not IsHidden then
		local grabbedTransitionCursor = GetGrabbedTransitionCursor()
		local inputScreen = GetScreen(1)

		if inputScreen then
			if GetIsGrabbed() then
				if not GetIsButtonLocked() then
					inputScreen.LocalMatrix.T = this.InputScreenAnchorGrabOffset
					inputScreen.LocalMatrix.T.w = 1
					local matrix = ComputeScreenFinalMatrix(1, tabletMatrix, true)

					DrawScreenLineFromButton(1, matrix.T)
					_EngineFuncs[286](inputScreen.MeshMediaIndex, matrix)
					AddFBXToScene_UI_Transparency(inputScreen.MeshMediaIndex, 1)
				end
			elseif INPUT_IsPadMode() and not INPUT_IsCursorMode() and GetIsPointerOver() then
				inputScreen.LocalMatrix.T = this.InputScreenAnchorOffset
				inputScreen.LocalMatrix.T.w = 1
				local matrix = ComputeScreenFinalMatrix(1, tabletMatrix, true)

				DrawScreenLineFromHandle(1, matrix.T)
				_EngineFuncs[286](inputScreen.MeshMediaIndex, matrix)
				AddFBXToScene_UI_Transparency(inputScreen.MeshMediaIndex, 1)
			end
		end

		local screenName = GetScreen(4)

		if screenName and DisplayCursor > 0.01 then
			local matrix = tabletMatrix * DisplayCursor

			if grabbedTransitionCursor > 0 then
				local cursor = math.min(grabbedTransitionCursor * 3, 1)
				matrix = _FFILocalFuncs[156](matrix, this.NameAnchorGrabTransfo * matrix, cursor)
			end

			matrix = screenName.LocalMatrix * matrix

			_EngineFuncs[286](screenName.MeshMediaIndex, matrix)
			AddFBXToScene_UI_Transparency(screenName.MeshMediaIndex, 1)
		end

		local screenNew = GetScreen(3)

		if screenNew and IsNew and DisplayCursor > 0.01 then
			local pulse = 1 + math.sin(math.pi * 2 * _CScript.S09231836102136961342571202349857039() * 0.001) * 0.1

			_EngineFuncs[286](screenNew.MeshMediaIndex, screenNew.LocalMatrix * tabletMatrix * DisplayCursor * pulse)
			AddFBXToScene_UI_Transparency(screenNew.MeshMediaIndex, 1)
		end

		local screenLocked = GetScreen(2)

		if screenLocked and (IsLocked or IsPlayingShopSequence()) and DisplayCursor > 0.01 then
			_EngineFuncs[286](screenLocked.MeshMediaIndex, screenLocked.LocalMatrix * tabletMatrix * DisplayCursor * (screenLocked.AnimScale or 1))
			AddFBXToScene(screenLocked.MeshMediaIndex)
			AddFBXToScene_UI_Transparency(screenLocked.MeshMediaIndex, 1, nil, nil, nil, screenLocked.PlaneObjectIndex)
		end

		local screenUsed = GetScreen(5)

		if screenUsed and IsUsed and DisplayCursor > 0.01 and screenUsed.MeshMediaIndex and not screenUsed.IsLoading then
			local matrix = tabletMatrix

			if grabbedTransitionCursor > 0 then
				matrix.T = matrix.T + matrix * this.UsedAnchorGrabOffset * grabbedTransitionCursor
			end

			matrix = screenUsed.LocalMatrix * matrix

			_EngineFuncs[286](screenUsed.MeshMediaIndex, matrix)
			AddFBXToScene(screenUsed.MeshMediaIndex)
		end
	end

	IsOutlineAddedThisFrame = nil
end

function OnHandContact(hand)
	return
end

function OnHandGrabbed(hand, _, _, playerID, tryingtograb, trigpos)
	CurrentTriggerPos = trigpos
end

function OnHandJustGrab(hand, lua)
	SetIsGrabbed(true, hand)
	SetIsHandleVisible(true)
	SetRenderScreenDirty(1, true)
	PlayForceField()

	if FbxWidgetInstance and FbxWidgetInstance.MeshMediaIndex then
		_FFILocalFuncs[101](FbxWidgetInstance.MeshMediaIndex, -1, 2)

		if FbxWidgetInstance.PlugsHandler then
			FbxWidgetInstance.PlugsHandler.SetHiddenInMirror(false)
		end
	end
end

function OnHandUngrab(hand, constraint, motionHand)
	SetIsHandleVisible(false)
	SetIsGrabbed(false)

	if FbxWidgetInstance and FbxWidgetInstance.MeshMediaIndex then
		_FFILocalFuncs[102](FbxWidgetInstance.MeshMediaIndex, -1, 2)

		if FbxWidgetInstance.PlugsHandler then
			FbxWidgetInstance.PlugsHandler.SetHiddenInMirror(true)
		end
	end

	CurrentTriggerPos = nil
end

function SetIsEnabled(isEnabled, skipTransition)
	if isEnabled ~= IsEnabled or skipTransition and (IsInStates(0, "Showing") or IsInStates(0, "Hidding")) then
		IsEnabled = isEnabled

		if isEnabled then
			if skipTransition then
				SetState(0, "Shown")
			else
				SetState(0, "Showing")
			end
		elseif skipTransition then
			SetState(0, "Hidden")
		else
			SetState(0, "Hidding")
		end
	end
end

function SetIsUsed(isUsed)
	if IsUsed ~= isUsed then
		SetItemUsed(isUsed)

		IsUsed = isUsed
	end
end

function HiddenEnter()
	DisplayCursor = 0
end

function HiddenUpdate()
	return
end

function ShowingEnter()
	if this.ShowingDuration ~= 0 then
		DisplayCursor = math.min(DisplayCursor + CurrentDT / this.ShowingDuration, 1)
	else
		DisplayCursor = 1
	end

	if DisplayCursor >= 1 then
		SetState(0, "Shown")
	end
end

function ShowingUpdate()
	if this.ShowingDuration ~= 0 then
		DisplayCursor = math.min(DisplayCursor + CurrentDT / this.ShowingDuration, 1)
	else
		DisplayCursor = 1
	end

	if DisplayCursor >= 1 then
		SetState(0, "Shown")
	end
end

function ShownEnter()
	DisplayCursor = 1
end

function ShownUpdate()
	return
end

function HiddingUpdate()
	if this.HiddingDuration ~= 0 then
		DisplayCursor = math.max(DisplayCursor - CurrentDT / this.HiddingDuration, 0)
	else
		DisplayCursor = 0
	end

	if DisplayCursor <= 0 then
		SetState(0, "Hidden")
	end
end
