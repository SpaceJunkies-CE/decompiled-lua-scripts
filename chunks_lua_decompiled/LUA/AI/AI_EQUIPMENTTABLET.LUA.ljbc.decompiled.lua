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
MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")

function PreloadAI(object)
	this = object

	SetupScreen(4, "W:256 H:256 B:4 T:0 Z:0 S:0 M:1 C:00000000 [EquipmentName" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID", nil, Font_ToString(FONTS.WidgetsDefault), this.NameAnchorOffset, this.NameAnchorRotation, this.NameAnchorInclinaison, this.NameWidth, 0.03)

	return MediasToPreload
end

function OnMainTemplateSpawned(templateWidgetInstance)
	_EngineFuncs[356](templateWidgetInstance.Lua, "EnableAllInteractions", false)

	if SkinID then
		_EngineFuncs[356](templateWidgetInstance.Lua, "SKIN_SetSkinID", SkinID)
	end
end

function InitAI(object)
	this = object

	LIB_Init()

	this.ShowingDuration = 0.25
	this.HiddingDuration = 0.25
	this.NameAnchorGrabTransfo = Matrix()
	local ringInclinaison = nil

	if INPUT_IsNoVR() then
		this.NameAnchorGrabInclinaison = nil
		ringInclinaison = 0.25
	end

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
	IsUsed = false
	UsedSlot = nil
	CurrentDT = 0

	SetRenderScreenDirty(2, true)
	SetRenderScreenDirty(4, true)

	ObjectsToBlend = {}
	NameLocID = ""
	SkinID = nil
	AnchorBoneIndex = _EngineFuncs[272](this.SceneMediaIndex, "ObjSnapPoint")

	if this.EquipmentID then
		DbElement = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", this.EquipmentID)
		NameLocID = DbElement.NameLocID
		IsForbidden = not this.IsSkinSelection and _EngineFuncs[357](MAN_GAME, "IsEquipmentForbidden", this.EquipmentID)
		local baseWidget = WIDGET_FactoryWidget(this.BaseWidgetData)
		local templateWidget = baseWidget.WidgetBinding.GetSubWidgetByLabel("Template")
		templateWidget.TemplateName = DbElement.TemplateName
		templateWidget.AnchorOffset = DbElement.FbxWidgetData.AnchorOffset
		templateWidget.AnchorAngle = DbElement.FbxWidgetData.AnchorAngle
		templateWidget.AnchorScale = DbElement.FbxWidgetData.AnchorScale

		templateWidget.WidgetBinding.SetLocalPosition(templateWidget.WidgetBinding.LocalMatrix.T + (DbElement.ArmoryOffset or Vector4()))
		templateWidget.WidgetBinding.SetLocalScale(_FFILocalFuncs[119](templateWidget.WidgetBinding.LocalMatrix) * (DbElement.ArmoryScale or 1))
		templateWidget.WidgetBinding.SetInitLocalMatrix(templateWidget.WidgetBinding.LocalMatrix)

		templateWidget.OnSpawnedCallback = OnMainTemplateSpawned
		ForbiddenWidget = baseWidget.WidgetBinding.GetSubWidgetByLabel("Forbidden")

		if ForbiddenWidget then
			ForbiddenWidget.WidgetBinding.LocalIsVisible = IsForbidden
		end

		baseWidget.Create()

		BaseWidgetInstance = baseWidget
		TemplateWidgetInstance = templateWidget
	end

	if this.EquipmentSkinID then
		SkinID = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "EquipmentSkins", this.EquipmentSkinID, "SkinID")
	end

	if this.IsSkinSelection then
		NameLocID = "SKIN_Default"

		if SkinID then
			NameLocID = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Skins", SkinID, "NameLocID")

			SetShopInfo(_EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "EquipmentSkins", this.EquipmentSkinID, "ShopInfo"))
		end
	elseif INPUT_IsCursorMode() then
		SetScreenElementButton(1, "Default", nil)
		SetScreenElementText(1, "Equip", Vector2(0, 0.71), Vector2(0.5, 0.18), "ARMORY_EquipTo")
		SetScreenElementButton(1, "Left", Vector2(0, 0.53), Vector2(0.25, 0.18), "ARMORY_Left", Vector4(0.05, 0.05, 0, 0.05))
		SetScreenElementButton(1, "Right", Vector2(0.25, 0.53), Vector2(0.25, 0.18), "ARMORY_Right", Vector4(0, 0.05, 0.05, 0.05))
	end

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](292, "OnRewardUnlocked")
	SetUseRingExtended(nil, nil, ringInclinaison)
	SetIsNew(this.IsNew)
	SetIsLocked(this.IsLocked)
	SetIsHandleVisible(false)
	SetState(0, "Hidden")
	_EngineFuncs[377](7, "PreloadStrings", bit.bor(2147483648.0, 1))
	_EngineFuncs[377](7, "RenderScreens", 1)
	SetIsEnabled(true)
	OnLuaEnd(function ()
		ClearObjectsToBlend()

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
	_CScript.S019505629981053456114327023498570398425146(LOC("ARMORY_Equip"))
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
		DRW_InputScreen(this.IsSkinSelection and LOC("ARMORY_Select") or LOC("ARMORY_Equip"))

		inputScreen.IsRenderDirty = nil
	end

	local nameScreen = GetScreen(4)

	if nameScreen and nameScreen.IsRenderDirty then
		DRW_NameScreen(LOC(NameLocID))

		if not this.IsSkinSelection and DbElement and DbElement.DescriptionLocID then
			local cursor = GetGrabbedTransitionCursor()
			local threshold = 0.5
			local alpha = (cursor - threshold) / (1 - threshold)

			if alpha > 0 then
				_FFILocalFuncs[16](nameScreen.FontMediaIndex)

				local description = LOC(DbElement.DescriptionLocID)
				description = _EngineFuncs[331](nameScreen.FontMediaIndex, description, 1000)
				local color = Vector4(255, 127, 0, 255) / 255
				color.w = alpha

				DRW_TextOutlined(CoordScreenToAbsolute(4, Vector4(0.5, 0.68)), color, description, 0.17, TEXT_ALIGN_CENTER)
			end
		end

		nameScreen.IsRenderDirty = nil
	end

	_FFILocalFuncs[16](backupFont)
	WIDGET_UpdateWidgetsToRender()
end

local Super_AddFBXToScene_Outlined = AddFBXToScene_Outlined
local Super_AddFBXToScene_ForceField = AddFBXToScene_ForceField

function AddFBXToScene_Outlined(fbx, color, Thickness, ColorHiden, ColorEffect, bias)
	if TemplateWidgetInstance and TemplateWidgetInstance.SceneMediaIndex and TemplateWidgetInstance.WidgetBinding.GlobalIsVisible then
		Super_AddFBXToScene_Outlined(TemplateWidgetInstance.SceneMediaIndex, color, Thickness, ColorHiden, ColorEffect, bias)
	end

	IsOutlineAddedThisFrame = true
end

function AddFBXToScene_ForceField(fbx, Grow, Tiling, Speed, MainColor, ArcColor, Position)
	if TemplateWidgetInstance and TemplateWidgetInstance.SceneMediaIndex and TemplateWidgetInstance.WidgetBinding.GlobalIsVisible then
		Super_AddFBXToScene_ForceField(TemplateWidgetInstance.SceneMediaIndex, Grow, Tiling, Speed, MainColor, ArcColor, Position)
	end
end

function GetEquipmentID()
	return this.EquipmentID
end

function UpdateAI()
	LIB_Update()

	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	StateUpdate[0]()

	if BaseWidgetInstance then
		BaseWidgetInstance.UpdateState(CurrentDT)
	end

	if not IsHidden and not this.IsSkinSelection and TemplateWidgetInstance and not HasObjectToBlend() then
		if IsUsed then
			if IsWaitingForShowLockedWidget then
				LockedWidgetInstance.WidgetBinding.LocalIsVisible = true
				TemplateWidgetInstance.WidgetBinding.LocalIsVisible = true

				TemplateWidgetInstance.WidgetBinding.SetLocalAngle(SideTransfoAngle or Vector4())

				IsWaitingForShowLockedWidget = nil

				if HasBeenGrabbed then
					BaseWidgetInstance.WidgetTweener.Play("Used")
					PlayForceField()
				end
			end
		else
			UpdateHovering(TemplateWidgetInstance, CurrentDT, GetIsGrabbed() or IsUsed or IsForbidden)
		end
	end

	local grabbedTransitionCursor = GetGrabbedTransitionCursor()

	UpdateScreens()
	UpdateTriggerInput(OnTriggerValidate, OnTriggerShop, CurrentDT)
	UpdateTriggerPos(CurrentTriggerPos, "AddTrigger")
	UpdateGrabbedPulse()
	UpdateGrabbedTransitionCursor(CurrentDT)
	UpdateObjectsToBlend(CurrentDT)
	UpdateValidationSequence(CurrentDT)
	UpdateShopSequence(CurrentDT)
	UpdateForceField(CurrentDT)

	if not this.IsSkinSelection and grabbedTransitionCursor ~= GetGrabbedTransitionCursor() then
		SetRenderScreenDirty(4, true)
	end
end

function OnTriggerValidate(handSide, button)
	if HasObjectToBlend() or not TemplateWidgetInstance or not TemplateWidgetInstance.WidgetBinding.GlobalIsVisible then
		return
	end

	if this.SndID then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Menu_Armory_PlayerCard_Selection")
	end

	if button then
		if button.Name == "Left" then
			handSide = 1
		elseif button.Name == "Right" then
			handSide = 2
		end
	end

	local isValidated = nil

	if this.ArmoryLuaIndex and this.OnValidateCallbackFunctionName then
		isValidated = _EngineFuncs[359](this.ArmoryLuaIndex, this.OnValidateCallbackFunctionName, _CScript.S03770792633994897650922102349857039842514(), handSide, this.EquipmentID, this.EquipmentSkinID, TemplateWidgetInstance and TemplateWidgetInstance.Lua or nil)
	end

	if this.IsSkinSelection then
		PlayValidationSequence(TemplateWidgetInstance)
		PlayForceField()
	elseif isValidated ~= nil then
		if isValidated then
			AddObjectToBlend(UserLua, handSide, TemplateWidgetInstance.Lua, TemplateWidgetInstance.MotionID, TemplateWidgetInstance.VisualTransform, 0.5, 0.1)
		else
			PlayValidationSequence(TemplateWidgetInstance)
			PlayForceField()
		end
	end
end

function OnTriggerShop(handSide)
	BuyItem("EquipmentSkins", this.EquipmentSkinID)
end

function OnRewardUnlocked(rewardType, rewardID)
	if this.IsSkinSelection and rewardType == "EquipmentSkins" and rewardID == this.EquipmentSkinID then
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
	end

	if IsUsed and not IsOutlineAddedThisFrame and not IsWaitingForShowLockedWidget and BaseWidgetInstance.WidgetBinding.LocalMatrix.I:Norm() > 0.2 then
		AddFBXToScene_Outlined(nil, Vector4(1, 1, 1, 0), 1.5, nil, nil, 30)
	end

	if not IsHidden then
		local grabbedTransitionCursor = GetGrabbedTransitionCursor()
		local inputScreen = GetScreen(1)

		if inputScreen and TemplateWidgetInstance then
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
				_EngineFuncs[286](inputScreen.MeshMediaIndex, matrix * 0.8)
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

function AddObjectToBlend(userLua, handSide, objectLua, motionID, targetVisualTransform, transitionDuration, scaleDuration)
	local referentialMatrix = nil

	if this.ArmoryLuaIndex then
		referentialMatrix = _EngineFuncs[357](this.ArmoryLuaIndex, "this", "UserReferentialMatrix")
	end

	ObjectsToBlend[objectLua] = {
		ElapsedTime = 0,
		UserLua = userLua,
		HandSide = handSide,
		MotionID = motionID,
		TargetVisualTransform = targetVisualTransform,
		SourceVisualTransform = _FFILocalFuncs[69](motionID),
		SourceMotionMatrix = _FFILocalFuncs[78](motionID),
		TransitionDuration = transitionDuration,
		ScaleDuration = scaleDuration,
		ReferentialMatrix = referentialMatrix
	}

	_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", objectLua, "RemoveObjectToBlend", objectLua, true)
	SetButtonLockedReason("ObjectToBlend", true)
end

function RemoveObjectToBlend(lua, fromDestroyCallback)
	if not fromDestroyCallback then
		_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", lua, "RemoveObjectToBlend")
	end

	if TemplateWidgetInstance and TemplateWidgetInstance.Lua == lua then
		TemplateWidgetInstance.WidgetBinding.LocalIsVisible = false
	end

	ObjectsToBlend[lua] = nil

	SetButtonLockedReason("ObjectToBlend", HasObjectToBlend())
end

function HasObjectToBlend()
	for k, v in pairs(ObjectsToBlend) do
		return true
	end

	return false
end

function ClearObjectsToBlend()
	for k, v in pairs(ObjectsToBlend) do
		_CScript.S061217402718069490757081023498570398425146325(v.MotionID, v.TargetVisualTransform)
		_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", k, "RemoveObjectToBlend")
	end

	ObjectsToBlend = {}

	SetButtonLockedReason("ObjectToBlend", false)
end

function UpdateObjectsToBlend(dt)
	local objectsToRemove = {}

	for k, v in pairs(ObjectsToBlend) do
		local referentialMatrix = nil
		local headMatrix = _EngineFuncs[352](v.UserLua, 7)

		if v.ReferentialMatrix then
			referentialMatrix = v.ReferentialMatrix:Clone()
			referentialMatrix.T = headMatrix.T
		else
			referentialMatrix = headMatrix
		end

		local upAxis = Vector4(0, 0, 1)
		local sightDir = _FFILocalFuncs[124](-referentialMatrix.K, upAxis)
		referentialMatrix = _FFILocalFuncs[145](sightDir, upAxis, referentialMatrix.T)
		referentialMatrix = _FFILocalFuncs[153](referentialMatrix, "I", math.pi * 0.5)
		local targetMatrix = referentialMatrix:Clone()

		if v.HandSide == 1 then
			targetMatrix.T = targetMatrix.T + referentialMatrix * Vector4(-45, 0, 30)
			targetMatrix = _FFILocalFuncs[153](targetMatrix, "K", -math.pi * 0.5)
			targetMatrix = _FFILocalFuncs[153](targetMatrix, "J", -math.pi * 0.5)
		elseif v.HandSide == 2 then
			targetMatrix.T = targetMatrix.T + referentialMatrix * Vector4(45, 0, 30)
			targetMatrix = _FFILocalFuncs[153](targetMatrix, "K", math.pi * 0.5)
			targetMatrix = _FFILocalFuncs[153](targetMatrix, "J", math.pi * 0.5)
		end

		v.ElapsedTime = v.ElapsedTime + dt
		local scaleCursor = v.ElapsedTime / v.ScaleDuration

		if scaleCursor >= 1 then
			_CScript.S061217402718069490757081023498570398425146325(v.MotionID, v.TargetVisualTransform)
		else
			_CScript.S061217402718069490757081023498570398425146325(v.MotionID, _FFILocalFuncs[156](v.SourceVisualTransform, v.TargetVisualTransform, scaleCursor))
		end

		local transitionCursor = v.ElapsedTime / v.TransitionDuration

		if transitionCursor >= 1 then
			_CScript.S060516042476841237119268023498570398(v.MotionID, targetMatrix)
			table.insert(objectsToRemove, k)
		else
			local matrix = _FFILocalFuncs[156](v.SourceMotionMatrix, targetMatrix, transitionCursor)

			_CScript.S060516042476841237119268023498570398(v.MotionID, matrix)
		end
	end

	for _, v in pairs(objectsToRemove) do
		RemoveObjectToBlend(v)
	end
end

function OnHandJustGrab(hand, lua)
	UserLua = lua

	SetIsGrabbed(true, hand)
	SetIsHandleVisible(true)
	SetRenderScreenDirty(1, true)
	PlayForceField()

	HasBeenGrabbed = true

	if TemplateWidgetInstance and TemplateWidgetInstance.SceneMediaIndex then
		_FFILocalFuncs[101](TemplateWidgetInstance.SceneMediaIndex, -1, 2)
	end
end

function OnHandUngrab(hand, constraint, motionHand)
	SetIsHandleVisible(false)
	SetIsGrabbed(false)

	if TemplateWidgetInstance and TemplateWidgetInstance.SceneMediaIndex and not HasObjectToBlend() then
		_FFILocalFuncs[102](TemplateWidgetInstance.SceneMediaIndex, -1, 2)
	end

	CurrentTriggerPos = nil
	UserLua = nil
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

function SetIsUsed(isUsed, slot)
	if IsUsed ~= isUsed or UsedSlot ~= slot then
		SetItemUsed(isUsed)

		if not this.IsSkinSelection then
			if isUsed then
				if this.LockedWidgetData then
					if not LockedWidgetInstance then
						LockedWidgetInstance = BaseWidgetInstance.WidgetBinding.AddSubWidgetData(this.LockedWidgetData)
					end

					local fbxWidgetData = DbElement.FbxWidgetData
					local shoulderTextWidget = LockedWidgetInstance.WidgetBinding.GetSubWidgetByLabel("ShoulderText")
					SideTransfoAngle = nil

					if shoulderTextWidget then
						if slot == 4 then
							shoulderTextWidget.SetText("ARMORY_LeftShoulder", true)
						elseif slot == 3 then
							shoulderTextWidget.SetText("ARMORY_RightShoulder", true)

							if DbElement.FbxUseSideTransfoMatrix then
								SideTransfoAngle = Vector4(0, math.pi, 0)
							end
						end
					end

					LockedWidgetInstance.WidgetBinding.LocalIsVisible = false
					IsWaitingForShowLockedWidget = true
				end
			elseif LockedWidgetInstance then
				BaseWidgetInstance.WidgetBinding.RemoveSubWidget(LockedWidgetInstance)

				LockedWidgetInstance = nil
				IsWaitingForShowLockedWidget = nil
			end
		end

		IsUsed = isUsed
		UsedSlot = slot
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
