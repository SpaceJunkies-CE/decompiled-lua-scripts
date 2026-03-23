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
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_ARMORY_HANDLE.LUA")
dofile(".\\LUA\\AI\\LIB_EASING.LUA")

MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")

function PreloadAI(object)
	this = object

	if this.IsIcon then
		DbElement = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CardIcons", this.CardResourceId)
	elseif this.IsBackground then
		DbElement = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CardBackgrounds", this.CardResourceId)
	end

	if DbElement and DbElement.TexturePath then
		SetupScreen(6, DbElement.TexturePath, nil, nil, this.ScreenAnchorOffset, this.ScreenAnchorRotation, this.ScreenAnchorInclinaison, this.ScreenWidth, 0.025)
	end

	SetupScreen(4, "W:256 H:128 B:4 T:0 Z:0 S:0 M:1 C:00000000 [TagtabletName" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID", nil, Font_ToString(FONTS.WidgetsDefault), this.NameAnchorOffset, this.NameAnchorRotation, this.NameAnchorInclinaison, this.NameWidth, 0.03)

	return MediasToPreload
end

function InitAI(object)
	this = object

	LIB_Init()

	this.ShowingDuration = 0.25
	this.HiddingDuration = 0.25
	this.SwitchOutDuration = 0.15
	this.SwitchInDuration = 0.15
	this.SelfIllum = this.SelfIllum
	DisplayCursor = 0
	IsEnabled = false
	CurrentDT = 0

	SetRenderScreenDirty(2, true)

	AnchorBoneIndex = _EngineFuncs[272](this.SceneMediaIndex, "ObjSnapPoint")
	IsUsed = false
	IsLocked = false
	IsNew = false
	IsProjected = false
	ProjectionDuration = -1
	ProjectionSourceCenterPosition = nil
	ProjectionSourceAxisAngle = nil
	ProjectionSourceScale = nil
	ProjectionSourceWidth = nil
	ProjectionTargetCenterPosition = nil
	ProjectionTargetAxisAngle = nil
	ProjectionTargetScale = nil
	ProjectionTargetWidth = nil
	ProjectionCurrentTime = -1
	ProjectionSndId = nil

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](292, "OnRewardUnlocked")

	if DbElement then
		SetShopInfo(DbElement.ShopInfo)
	end

	SetIsHandleVisible(false)
	SetState(0, "Hidden")
	_EngineFuncs[377](7, "PreloadStrings", bit.bor(2147483648.0, 1))
	_EngineFuncs[377](7, "RenderScreens", 1)

	local isLocked = false

	if this.IsIcon then
		isLocked = not _EngineFuncs[357](MAN_PROGRESSION, "IsRewardUnlocked", "CardIcons", this.CardResourceId)
	elseif this.IsBackground then
		isLocked = not _EngineFuncs[357](MAN_PROGRESSION, "IsRewardUnlocked", "CardBackgrounds", this.CardResourceId)
	end

	SetUseRingExtended()
	SetIsNew(this.IsNew)
	SetIsLocked(isLocked)
	SetIsEnabled(true)
	OnLuaEnd(function ()
		if ProjectionSndId ~= nil then
			_CScript.S089514360032763546075073023498570398(ProjectionSndId)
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

	_FFILocalFuncs[16](GetScreen(4).FontMediaIndex)
	_CScript.S019505629981053456114327023498570398425146("0123456789")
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
		DRW_NameScreen(LOC("ARMORY_CardNumberN", this.CardResourceId))

		nameScreen.IsRenderDirty = nil
	end

	_FFILocalFuncs[16](backupFont)
end

local Super_AddFBXToScene_Outlined = AddFBXToScene_Outlined
local Super_AddFBXToScene_ForceField = AddFBXToScene_ForceField

function AddFBXToScene_Outlined(fbx, color, Thickness, ColorHiden, ColorEffect, bias)
	if GetScreen(6) then
		Super_AddFBXToScene_Outlined(GetScreen(6).MeshMediaIndex, color, Thickness, ColorHiden, ColorEffect, bias)
	end

	IsOutlineAddedThisFrame = true
end

function AddFBXToScene_ForceField(fbx, Grow, Tiling, Speed, MainColor, ArcColor, Position)
	if GetScreen(6) then
		Super_AddFBXToScene_ForceField(GetScreen(6).MeshMediaIndex, Grow, Tiling, Speed, MainColor, ArcColor, Position)
	end
end

function GetCardResourceId()
	return this.CardResourceId
end

function GetTagTextureName()
	return this.TagTextureName
end

function EaseSinusoid(t, b, c, d, a, o)
	local angle = t * math.pi * 2 / d
	local amplitude = math.sin(angle) * a
	local timeOffset = o or 0

	return c * (t + timeOffset) / d + b + amplitude
end

function UpdateAI()
	LIB_Update()

	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	StateUpdate[0]()
	UpdateScreens()
	UpdateTriggerInput(OnTriggerValidate, OnTriggerShop, CurrentDT)
	UpdateTriggerPos(CurrentTriggerPos, "AddTrigger")
	UpdateGrabbedPulse()
	UpdateGrabbedTransitionCursor(CurrentDT)
	UpdateShopSequence(CurrentDT)
	UpdateForceField(CurrentDT)
end

function OnTriggerValidate(handSide)
	if not IsInStates(0, "Projecting") then
		if ProjectionSndId == nil then
			ProjectionSndId = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039() .. "Projection")
		end

		local matrix = _FFILocalFuncs[78](this.MotionID)

		_CScript.S09070326096332005113306202349857039842514(ProjectionSndId, matrix.T, matrix.I)
		_CScript.S089911207579056319704596023498570(ProjectionSndId, "Play_Sfx_Menu_Armory_PlayerCard_Selection")

		if this.ArmoryLuaIndex and this.OnValidateCallbackFunctionName then
			_EngineFuncs[356](this.ArmoryLuaIndex, this.OnValidateCallbackFunctionName, _CScript.S03770792633994897650922102349857039842514(), this.CardResourceId)
		end
	end
end

function OnTriggerShop(handSide)
	if this.IsIcon then
		BuyItem("CardIcons", this.CardResourceId)
	elseif this.IsBackground then
		BuyItem("CardBackgrounds", this.CardResourceId)
	end
end

function OnRewardUnlocked(rewardType, rewardID)
	if rewardType == "CardIcons" and this.IsIcon and rewardID == this.CardResourceId or rewardType == "CardBackgrounds" and this.IsBackground and rewardID == this.CardResourceId then
		SetIsLocked(false)
	end
end

function OnHiddenByWidget(isHidden)
	IsHidden = isHidden
end

function UpdatePostMotion()
	_EngineFuncs[286](this.SceneMediaIndex)

	if IsProjected then
		return
	end

	if not IsHidden then
		local tabletMatrix = _EngineFuncs[285](this.SceneMediaIndex, AnchorBoneIndex)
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

		local screenTag = GetScreen(6)

		if screenTag and DisplayCursor > 0.01 then
			if not IsInStates(0, "Projecting") then
				_EngineFuncs[286](screenTag.MeshMediaIndex, screenTag.LocalMatrix * tabletMatrix * DisplayCursor)
			end

			if IsUsed and not IsInStates(0, "Projecting") then
				AddFBXToScene(screenTag.MeshMediaIndex)

				if not IsOutlineAddedThisFrame then
					AddFBXToScene_Outlined(screenTag.MeshMediaIndex, Vector4(1, 1, 1, 0) * 0.5)
				end
			else
				AddFBXToScene(screenTag.MeshMediaIndex)
			end
		end

		local screenName = GetScreen(4)

		if screenName and DisplayCursor > 0.01 then
			local matrix = screenName.LocalMatrix * tabletMatrix * DisplayCursor
			local cursor = math.min(grabbedTransitionCursor * 3, 1)

			if this.NameAnchorGrabOffset then
				matrix.T = matrix.T + tabletMatrix * this.NameAnchorGrabOffset * cursor * DisplayCursor
			end

			if this.NameAnchorGrabScale then
				matrix = matrix * _CScript.S026414473385570074520150023498(1, this.NameAnchorGrabScale, cursor)
			end

			_EngineFuncs[286](screenName.MeshMediaIndex, matrix)
			AddFBXToScene_UI_Transparency(screenName.MeshMediaIndex, grabbedTransitionCursor)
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
	SetRenderScreenDirty(4, true)
	PlayForceField()
end

function OnHandUngrab(hand, constraint, motionHand)
	SetIsHandleVisible(false)
	SetIsGrabbed(false)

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

function ApplyProjectionTo(targetMatrix, screenWidth, duration)
	local screenTag = GetScreen(6)
	local tabletScale = _FFILocalFuncs[119](_EngineFuncs[285](this.SceneMediaIndex, 0))
	local tabletMatrix = _FFILocalFuncs[120](_FFILocalFuncs[78](this.MotionID), tabletScale)
	local globalMatrix = screenTag.LocalAnchorMatrix * tabletMatrix * DisplayCursor
	ProjectionDuration = duration
	ProjectionSourceCenterPosition = globalMatrix.T
	ProjectionSourceAxisAngle = _FFILocalFuncs[127](globalMatrix)
	ProjectionSourceScale = _FFILocalFuncs[119](globalMatrix)
	ProjectionSourceWidth = screenTag.Width
	ProjectionTargetCenterPosition = targetMatrix.T
	ProjectionTargetAxisAngle = _FFILocalFuncs[127](targetMatrix)
	ProjectionTargetScale = _FFILocalFuncs[119](targetMatrix)
	ProjectionTargetWidth = screenWidth
	ProjectionCurrentTime = 0

	SetState(0, "Projecting")
end

function UpdateProjectionTargetMatrix(targetMatrix)
	ProjectionTargetCenterPosition = targetMatrix.T
	ProjectionTargetAxisAngle = _FFILocalFuncs[127](targetMatrix)
	ProjectionTargetScale = _FFILocalFuncs[119](targetMatrix)
end

function EaseOutBack(t, b, c, d, s)
	s = s or 1.70158
	t = t / d - 1

	return c * (t * t * ((s + 1) * t + s) + 1) + b
end

function EaseInOutBack(t, b, c, d, s)
	s = s or 1.70158
	s = s * 1.525
	t = t / d * 2

	if t < 1 then
		return c / 2 * t * t * ((s + 1) * t - s) + b
	else
		t = t - 2

		return c / 2 * (t * t * ((s + 1) * t + s) + 2) + b
	end
end

function HiddenEnter()
	DisplayCursor = 0
end

function HiddenUpdate()
	return
end

function ShowingEnter()
	WasProjected = IsProjected
	IsProjected = false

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
		if WasProjected then
			PlayForceField()
		end

		SetState(0, "Shown")
	end
end

function ShownEnter()
	IsProjected = false
	DisplayCursor = 1
end

function ShownUpdate()
	return
end

function ProjectingEnter()
	if ProjectionSndId == nil then
		ProjectionSndId = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039() .. "Projection")
	end
end

function ProjectingUpdate()
	ProjectionCurrentTime = ProjectionCurrentTime + CurrentDT
	local cursor = 1

	if ProjectionDuration > 0 then
		cursor = math.min(ProjectionCurrentTime / ProjectionDuration, 1)
	end

	local screenTag = GetScreen(6)
	local newPosition = _FFILocalFuncs[163](ProjectionSourceCenterPosition, ProjectionTargetCenterPosition, cursor)
	local newAxisAngle = _FFILocalFuncs[163](ProjectionSourceAxisAngle, ProjectionTargetAxisAngle, cursor)
	local newScale = EaseOutBack(cursor * cursor * cursor * cursor, ProjectionSourceScale, ProjectionTargetScale, 1)
	local newWidth = _CScript.S026414473385570074520150023498(ProjectionSourceWidth, ProjectionTargetWidth, cursor)
	local newAnchorMatrix = _FFILocalFuncs[146](newPosition, newAxisAngle, newScale)
	screenTag.Width = newWidth
	screenTag.Scale = Vector4(1, screenTag.TextureSize.y / screenTag.TextureSize.x, 1) * screenTag.Width
	local newScreenMatrix = TransformScreenAnchorMatrixToGlobalMatrix(6, newAnchorMatrix)

	_EngineFuncs[286](screenTag.MeshMediaIndex, newScreenMatrix)

	if cursor >= 1 then
		IsProjected = true
		DisplayCursor = 0

		SetState(0, "Showing")
	end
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
