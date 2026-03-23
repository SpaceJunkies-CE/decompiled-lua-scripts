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

dofile(".\\LUA\\AI\\LIB_QUALITY_LEVEL.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

MAN_PROGRESSION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PROGRESSION.LUA")
MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
local Screens = {}
local UseRingExtended = false
local RingExtendedRotation = 0
local RingExtendedOffset = Vector4()
local ButtonBoneIndex, TriggerAnimIndex = nil
local IsGrabbed = false
local IsGrabbedTimestamp, GrabbedHandSide = nil
local GrabbedTransitionCursor = 0
local GrabbedPulseCursor = 0
local IsButtonShop = false
local ShopInfo, PlayerProgression = nil
local ButtonLockedReasons = {}
local ButtonLockedReasonsCount = 0
local QualityColor = Vector4(78, 191, 171, 255) / 255
local QualityColorFactorDefault = 1
local QualityColorFactorPointerOver = 1
local LockedScreenId = nil
local IsInShopContext = false
local IsInBuyingSequence = false
local CoinsTrail = {}
local BuyingInputCursor = 0
local BuyingInputBlend = 0
local IsBuying = false
local IsBuyingForbidden = nil
local TriggerPictoMediaIndexBySide = {}
local IsItemUsed = false
local IsPointerOverByHand = {}

function SetupScreen(screenId, canvasTextureName, contentTextureName, fontSettingName, anchorOffset, anchorRotation, anchorInclinaison, width, selfIllum, lineFbxPath, meshFbxPath)
	ClearScreen(screenId)

	local screen = {
		ScreenId = screenId,
		CanvasTextureName = canvasTextureName,
		ContentTextureName = contentTextureName,
		FontSettingName = fontSettingName,
		AnchorOffset = anchorOffset or Vector4(),
		AnchorRotation = anchorRotation or 0,
		AnchorInclinaison = anchorInclinaison or 0,
		Width = width or 100,
		SelfIllum = selfIllum,
		LineFbxPath = lineFbxPath,
		MeshFbxPath = meshFbxPath,
		Elements = {}
	}
	Screens[screenId] = screen

	if IsPreloaded then
		ARMORY_HANDLE_CreateOrPreloadScreen(screenId)
	end

	return screen
end

function ClearScreen(screenId)
	ARMORY_HANDLE_DestroyScreen(screenId)

	Screens[screenId] = nil
end

function SetUseRingExtended(rotation, offset, inclinaison)
	UseRingExtended = true
	RingExtendedRotation = rotation or 0
	RingExtendedOffset = offset or Vector4()
	local matrix = _FFILocalFuncs[97](this.SceneMediaIndex, RingExtendedBoneIndex)
	matrix = _FFILocalFuncs[153](matrix, "K", -RingExtendedRotation)
	matrix = _FFILocalFuncs[153](matrix, "I", inclinaison or 0)
	matrix.T = matrix.T + RingExtendedOffset

	_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, RingExtendedBoneIndex, matrix)
end

function ARMORY_HANDLE_Preload()
	local hasBuildCommandLine = _CScript.S0012161490807920329185850234985703984251463("build")
	this.IsNew = this.IsNew or hasBuildCommandLine
	this.IsLocked = this.IsLocked or hasBuildCommandLine

	SetupScreen(1, "W:512 H:256 B:4 T:0 Z:0 S:0 M:1 C:00000000 [ArmoryHandle" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID", this.InputScreenTextureName, Font_ToString(FONTS.WidgetsDefault), this.InputScreenAnchorOffset, this.InputScreenAnchorRotation, this.InputScreenAnchorInclinaison, this.InputScreenWidth, nil, this.InputScreenLineFbxPath)

	local usedScreen = SetupScreen(5, nil, nil, nil, this.UsedAnchorOffset, 0, 0, 0.5, nil, nil, this.UsedMeshFbxPath)
	usedScreen.DoNotPreload = not hasBuildCommandLine

	if this.NewTextureName and this.IsNew then
		SetupScreen(3, this.NewTextureName, nil, nil, this.NewAnchorOffset, this.NewAnchorRotation, this.NewAnchorInclinaison, this.NewWidth, 0.03)
	end

	if this.LockedTextureName and this.IsLocked then
		SetupScreen(2, "W:512 H:512 B:4 T:0 Z:0 S:0 M:1 C:00000000 [ArmoryHandle" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID", this.LockedTextureName, Font_ToString(FONTS.WidgetsDefault), this.LockedAnchorOffset, this.LockedAnchorRotation, this.LockedAnchorInclinaison, this.LockedWidth, nil, nil, this.LockedMeshFbxPath)
	end

	WhiteTextureMediaIndex = MEDIA_Preload("./DATA/Assets/TextureBank/Colours/10.png")

	for k, v in pairs(Screens) do
		if not v.DoNotPreload then
			ARMORY_HANDLE_CreateOrPreloadScreen(k)
		end
	end

	if INPUT_IsPadMode() then
		local leftTriggerTexturePath = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Pictos", 4, "TexturePath")

		if leftTriggerTexturePath then
			TriggerPictoMediaIndexBySide[1] = MEDIA_Preload(leftTriggerTexturePath)
		end

		local rightTriggerTexturePath = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Pictos", 5, "TexturePath")

		if rightTriggerTexturePath then
			TriggerPictoMediaIndexBySide[2] = MEDIA_Preload(rightTriggerTexturePath)
		end
	end

	IsPreloaded = true
end

function ARMORY_HANDLE_CreateOrPreloadScreen(screenId)
	local screen = Screens[screenId]

	if not screen or screen.IsCreated then
		return
	end

	local MEDIA_CreateOrPreload = IsPreloaded and _CScript.S04260337395015127791801002349857 or MEDIA_Preload

	if screen.MeshFbxPath then
		screen.MeshMediaIndex = MEDIA_CreateOrPreload(screen.MeshFbxPath .. "[ArmoryHandle" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. screenId .. "]UNIC")
	else
		screen.MeshMediaIndex = MEDIA_CreateOrPreload("1 3 5 2 [ArmoryHandle" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. screenId .. "] MODEL")
	end

	if screen.CanvasTextureName then
		screen.CanvasMediaIndex = MEDIA_CreateOrPreload(screen.CanvasTextureName)
	end

	if screen.ContentTextureName then
		if type(screen.ContentTextureName) == "table" then
			screen.TextureMediaIndex = {}

			for id, name in pairs(screen.ContentTextureName) do
				screen.TextureMediaIndex[id] = MEDIA_CreateOrPreload(name)
			end
		else
			screen.TextureMediaIndex = MEDIA_CreateOrPreload(screen.ContentTextureName)
		end
	end

	if screen.FontSettingName then
		screen.FontMediaIndex = MEDIA_CreateOrPreload(screen.FontSettingName)
	end

	screen.TextureSize = nil
	screen.Scale = nil
	screen.LocalAnchorMatrix = Matrix()
	screen.LocalMatrix = Matrix()

	if screen.LineFbxPath then
		screen.LineFbxMediaIndex = MEDIA_CreateOrPreload(screen.LineFbxPath .. "[ArmoryHandle" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. screenId .. "]UNIC")
	end

	if IsPreloaded then
		screen.IsLoading = true
		IsLoadingScreen = true
	end

	screen.IsCreated = true
end

function ARMORY_HANDLE_DestroyScreen(screenId)
	local screen = Screens[screenId]

	if not screen or not screen.IsCreated then
		return
	end

	_EngineFuncs[296](screen.MeshMediaIndex)

	if screen.CanvasMediaIndex then
		local canvasName = _EngineFuncs[295](screen.CanvasMediaIndex)

		if string.find(canvasName, "%[") then
			_EngineFuncs[296](screen.CanvasMediaIndex)
		end
	end

	if screen.LineFbxMediaIndex then
		_EngineFuncs[296](screen.LineFbxMediaIndex)
	end

	screen.TextureSize = nil
	screen.Scale = nil
	screen.LocalAnchorMatrix = Matrix()
	screen.LocalMatrix = Matrix()
	screen.MeshMediaIndex = nil
	screen.CanvasMediaIndex = nil
	screen.LineFbxMediaIndex = nil
	screen.FontMediaIndex = nil
	screen.TextureMediaIndex = nil
	screen.IsLoading = nil
	screen.IsCreated = nil
end

local TototeShader = _EngineFuncs[292]([[
	float4 sample = FETCH_B(tx0, TexCoord);
	float4 prender = FETCH_B(tx2, TexCoord);
	RETURN(float4(3*prender.aaa*sample.rgb*sample.a, 0));
]])

function ARMORY_HANDLE_InitScreen(screenId)
	local screen = Screens[screenId]

	if not screen or not screen.IsCreated then
		return
	end

	_FFILocalFuncs[91](screen.MeshMediaIndex)
	_FFILocalFuncs[102](screen.MeshMediaIndex, -1, 2)
	_CScript.S079415460045239319249421023498570398425146(screen.MeshMediaIndex, true)

	if screen.CanvasMediaIndex then
		screen.TextureSize = _CScript.S043300792042873622743434023498570(screen.CanvasMediaIndex)
		screen.TextureSize.x = math.max(screen.TextureSize.x, 1)
	end

	local anchorMatrix = Matrix()

	if screen.MeshFbxPath then
		local objectIndex = _EngineFuncs[272](screen.MeshMediaIndex, "Plane")

		if objectIndex then
			screen.PlaneObjectIndex = objectIndex

			_CScript.S09141530780898188106153502349857039842514632(screen.MeshMediaIndex, objectIndex, 0, 0, screen.CanvasMediaIndex)
			_FFILocalFuncs[105](screen.MeshMediaIndex, objectIndex, 9)
			_FFILocalFuncs[103](screen.MeshMediaIndex, objectIndex, true)
		end

		screen.Scale = Vector4(1, 1, 1) * screen.Width
		anchorMatrix = _FFILocalFuncs[153](anchorMatrix, "K", math.pi)
	else
		_CScript.S09141530780898188106153502349857039842514632(screen.MeshMediaIndex, 0, 0, 0, screen.CanvasMediaIndex)
		_FFILocalFuncs[105](screen.MeshMediaIndex, 0, 9)

		screen.Scale = Vector4(1 * screen.Width, screen.TextureSize.y / screen.TextureSize.x * screen.Width, 1)
	end

	if screen.LineFbxMediaIndex then
		_FFILocalFuncs[102](screen.LineFbxMediaIndex, -1, 2)
	end

	anchorMatrix.T = screen.AnchorOffset
	anchorMatrix = _FFILocalFuncs[153](anchorMatrix, "I", screen.AnchorInclinaison)
	anchorMatrix = _FFILocalFuncs[153](anchorMatrix, "J", screen.AnchorRotation)

	if screen.SelfIllum then
		_CScript.S0863045077501208287361270234985703984251(screen.MeshMediaIndex, 5, Vector4(0, 0, 1, 1))
		_CScript.S0863045077501208287361270234985703984251(screen.MeshMediaIndex, 3, Vector4(0.55, 1, 0, screen.SelfIllum))
	end

	SetScreenAnchorMatrix(screenId, anchorMatrix)
end

function ARMORY_HANDLE_GetCursorPosOnScreen(screenId)
	local screen = Screens[screenId]

	if not screen or not screen.IsCreated or screen.IsLoading then
		return nil
	end

	local cameraMatrix = _EngineFuncs[352](this.World, 10)
	local cursorDir = INPUT_GetCursorDir(cameraMatrix)
	local screenMatrix = _FFILocalFuncs[99](screen.MeshMediaIndex)
	local pos, dist = _EngineFuncs[265](cameraMatrix.T, -cursorDir, screenMatrix.T, -screenMatrix.K)

	if not pos then
		return nil
	end

	local localPos = _FFILocalFuncs[159](screenMatrix) * pos

	return localPos
end

function HasCursorInputFocus()
	return CursorInputFocusButton ~= nil
end

local BeamShader = _EngineFuncs[292]([[
	float3 camT = FBX_vector1.xyz;
	float3 cam2point = normalize(WorldPos.xyz - camT);
	float d = saturate(dot(normalize(PosNormale.xyz), cam2point));
	float4 R = FBX_vector0;//float4(0.1, 0.6, 1, 0);
	R.a = 0;
	float f = (1-TexCoord.y);
	R *= 0.15;
	R *= f*f;
	R *= pow(d, 3);
	RETURN(R);
]])
local CenterBeamShader = _EngineFuncs[292]([[
	float4 R = FBX_vector0;//float4(0.1, 0.6, 1, 0);
	R.a = 0;
	float l = saturate(1/((length(LocalPos.xy*0.1)+0.01))-8);
	l = 0.075-length(LocalPos.xy*0.045);
	R *= l*3;
	RETURN(R);
]])

function ARMORY_HANDLE_Init()
	this.SkipDestroyOnDeath = true

	LUA_AddFlags(512)

	for k, v in pairs(Screens) do
		ARMORY_HANDLE_InitScreen(k)
	end

	SetScreenElementButton(1, "Default", Vector2(0.2, 0.53), Vector2(0.3, 0.18), nil, Vector4(0.05, 0.05, 0.05, 0.05))
	_EngineFuncs[212](this.MotionID, false)

	BeamBoneIndex = _EngineFuncs[272](this.SceneMediaIndex, "Beam")
	CenterBeamBoneIndex = _EngineFuncs[272](this.SceneMediaIndex, "CenterBeam")
	RingBoneIndex = _EngineFuncs[272](this.SceneMediaIndex, "Ring")
	RingExtendedBoneIndex = _EngineFuncs[272](this.SceneMediaIndex, "RingExtended")
	ButtonBoneIndex = _EngineFuncs[272](this.SceneMediaIndex, "Button")
	PlayerProgression = _EngineFuncs[352](this.World, 36)

	_EngineFuncs[377](289, "OnPlayerProgressionChanged")
	_FFILocalFuncs[102](this.SceneMediaIndex, -1, 2)
	_CScript.S08620667089072943714790102349857039842514632527(this.SceneMediaIndex, BeamBoneIndex, BeamShader, Shader_Transp)
	_CScript.S08620667089072943714790102349857039842514632527(this.SceneMediaIndex, CenterBeamBoneIndex, CenterBeamShader, Shader_Transp)
	_FFILocalFuncs[213](this.SceneMediaIndex, BeamBoneIndex, 0, Vector4(78, 191, 171, 255) / 255)
	_FFILocalFuncs[213](this.SceneMediaIndex, CenterBeamBoneIndex, 0, Vector4(78, 191, 171, 255) / 255)
	SetShopInfo(ShopInfo)
	OnLuaEnd(function ()
		SetIsInShopContext(false)
		SetIsInBuyingSequence(false)
		ClearCoinsTrail()
	end)
end

function table.contains(tab, element)
	for _, v in ipairs(tab) do
		if v == element then
			return true
		end
	end

	return false
end

function UpdateScreens()
	if IsLoadingScreen then
		IsLoadingScreen = nil

		for screenId, screen in pairs(Screens) do
			if screen.IsLoading then
				local isLoading = not _CScript.S0427097092706268675145110234985703984251(screen.MeshMediaIndex) or screen.CanvasMediaIndex and not _CScript.S0427097092706268675145110234985703984251(screen.CanvasMediaIndex) or screen.FontMediaIndex and not _CScript.S0427097092706268675145110234985703984251(screen.FontMediaIndex)

				if not isLoading and screen.TextureMediaIndex then
					if type(screen.TextureMediaIndex) == "table" then
						for _, v in pairs(screen.TextureMediaIndex) do
							if not _CScript.S0427097092706268675145110234985703984251(v) then
								isLoading = true

								break
							end
						end
					elseif not _CScript.S0427097092706268675145110234985703984251(screen.TextureMediaIndex) then
						isLoading = true
					end
				end

				if isLoading then
					IsLoadingScreen = true
				else
					ARMORY_HANDLE_InitScreen(screenId)

					screen.IsLoading = nil
				end
			end
		end
	end
end

function OnPlayerProgressionChanged(playerProgression)
	PlayerProgression = playerProgression

	CheckShopButtonLockedReasons()
end

function AddButtonLockedReason(reason)
	if not ButtonLockedReasons[reason] then
		ButtonLockedReasons[reason] = true
		ButtonLockedReasonsCount = ButtonLockedReasonsCount + 1

		if ButtonLockedReasonsCount == 1 and GetIsGrabbed() then
			SetRenderScreenDirty(1, true)
		end

		if reason == "NotShopInfo" or reason == "NotEnoughMoney" then
			SetRenderScreenDirty(2, true)
		end

		if ButtonLockedReasonsCount == 1 and ButtonBoneIndex then
			_FFILocalFuncs[213](this.SceneMediaIndex, ButtonBoneIndex, 1, Vector4())
		end
	end
end

function RemoveButtonLockedReason(reason)
	if ButtonLockedReasons[reason] then
		ButtonLockedReasons[reason] = nil
		ButtonLockedReasonsCount = ButtonLockedReasonsCount - 1

		if ButtonLockedReasonsCount == 0 and GetIsGrabbed() then
			SetRenderScreenDirty(1, true)
		end

		if reason == "NotShopInfo" or reason == "NotEnoughMoney" then
			SetRenderScreenDirty(2, true)
		end
	end
end

function SetButtonLockedReason(reason, isLocked)
	if isLocked then
		AddButtonLockedReason(reason)
	else
		RemoveButtonLockedReason(reason)
	end
end

function CoordScreenToAbsolute(screenId, vector, isSquareBasedOnWidth)
	local screen = Screens[screenId]
	local vectorRet = vector:Clone()

	if isSquareBasedOnWidth then
		vectorRet.x = vector.x * screen.TextureSize.x
		vectorRet.y = vector.y * screen.TextureSize.x + (screen.TextureSize.y - screen.TextureSize.x) * 0.5
		vectorRet.z = vector.z * screen.TextureSize.x
		vectorRet.w = vector.w * screen.TextureSize.x + (screen.TextureSize.y - screen.TextureSize.x) * 0.5
	else
		vectorRet.x = vector.x * screen.TextureSize.x
		vectorRet.y = vector.y * screen.TextureSize.y
		vectorRet.z = vector.z * screen.TextureSize.x
		vectorRet.w = vector.w * screen.TextureSize.y
	end

	return vectorRet
end

function CoordAbsoluteToScreen(screenId, vector, isSquareBasedOnWidth)
	local screen = Screens[screenId]
	local vectorRet = vector:Clone()
	local invTextureSize = Vector2(screen.TextureSize.x ~= 0 and 1 / screen.TextureSize.x or 999999999, screen.TextureSize.y ~= 0 and 1 / screen.TextureSize.y or 999999999)

	if isSquareBasedOnWidth then
		vectorRet.x = vector.x * invTextureSize.x
		vectorRet.y = (vector.y - (screen.TextureSize.y - screen.TextureSize.x) * 0.5) * invTextureSize.x
		vectorRet.z = vector.z * invTextureSize.x
		vectorRet.w = (vector.w - (screen.TextureSize.y - screen.TextureSize.x) * 0.5) * invTextureSize.x
	else
		vectorRet.x = vector.x * invTextureSize.x
		vectorRet.y = vector.y * invTextureSize.y
		vectorRet.z = vector.z * invTextureSize.x
		vectorRet.w = vector.w * invTextureSize.y
	end

	return vectorRet
end

function GetScreen(screenId)
	return Screens[screenId]
end

function DrawScreenLine(screenId, pointA, pointB)
	local lineFbx = Screens[screenId].LineFbxMediaIndex
	local indexA = _EngineFuncs[272](lineFbx, "Point1")
	local indexB = _EngineFuncs[272](lineFbx, "Point2")
	local dir = pointB - pointA
	local matrixA = _FFILocalFuncs[145](dir, Vector4(0, 0, 1), pointA)
	matrixA = _FFILocalFuncs[153](matrixA, "I", -math.pi * 0.5)
	local matrixB = matrixA:Clone()
	matrixB.T = pointB

	_CScript.S08550122798525662615856702349857039842514(lineFbx, indexA, matrixA * 0.04)
	_CScript.S08550122798525662615856702349857039842514(lineFbx, indexB, matrixB * 0.04)
	_EngineFuncs[286](lineFbx)
	AddFBXToScene(lineFbx)
end

function ComputeScreenFinalMatrix(screenId, anchorMatrix, useLookAt)
	local screen = Screens[screenId]

	if useLookAt then
		local cameraMatrix = _EngineFuncs[352](this.World, 10)
		local position = anchorMatrix * screen.LocalMatrix.T
		local lookDir = cameraMatrix.T - position
		local lookAtMatrix = _FFILocalFuncs[145](-lookDir, Vector4(0, 0, 1), position)
		local finalMatrix = screen.LocalMatrix * lookAtMatrix

		return finalMatrix
	end

	local finalMatrix = screen.LocalMatrix * anchorMatrix

	return finalMatrix
end

function DrawScreenLineFromButton(screenId, position)
	local buttonMatrix = _EngineFuncs[285](this.SceneMediaIndex, ButtonBoneIndex)
	local buttonAnchor = buttonMatrix * Vector4(0, -1.75, -2, 1)

	DrawScreenLine(screenId, buttonAnchor, position)
end

function DrawScreenLineFromHandle(screenId, position)
	local ringMatrix = _EngineFuncs[285](this.SceneMediaIndex, RingBoneIndex)
	local ringAnchor = ringMatrix * Vector4(0, -5, 1, 1)

	DrawScreenLine(screenId, ringAnchor, position)
end

function TransformScreenAnchorMatrixToGlobalMatrix(screenId, anchorMatrix)
	local sceneGlobalMatrix = anchorMatrix:Clone()
	local scale = Screens[screenId].Scale
	sceneGlobalMatrix.I = sceneGlobalMatrix.I * scale.x
	sceneGlobalMatrix.J = sceneGlobalMatrix.J * scale.y
	sceneGlobalMatrix.K = sceneGlobalMatrix.K * scale.z

	return sceneGlobalMatrix
end

function SetScreenAnchorMatrix(screenId, localAnchorMatrix)
	Screens[screenId].LocalAnchorMatrix = localAnchorMatrix
	Screens[screenId].LocalMatrix = TransformScreenAnchorMatrixToGlobalMatrix(screenId, localAnchorMatrix)
end

function SetIsHandleVisible(isVisible)
	if isVisible then
		if UseRingExtended then
			_FFILocalFuncs[103](this.SceneMediaIndex, RingExtendedBoneIndex, false, true)
		else
			_FFILocalFuncs[103](this.SceneMediaIndex, RingBoneIndex, false, true)
		end

		if ButtonBoneIndex then
			_FFILocalFuncs[103](this.SceneMediaIndex, ButtonBoneIndex, false, true)
		end

		_FFILocalFuncs[101](this.SceneMediaIndex, -1, 2)
	else
		_FFILocalFuncs[103](this.SceneMediaIndex, RingBoneIndex, true, true)
		_FFILocalFuncs[103](this.SceneMediaIndex, RingExtendedBoneIndex, true, true)
		_FFILocalFuncs[102](this.SceneMediaIndex, -1, 2)

		if ButtonBoneIndex then
			_FFILocalFuncs[103](this.SceneMediaIndex, ButtonBoneIndex, true, true)
			_FFILocalFuncs[213](this.SceneMediaIndex, ButtonBoneIndex, 1, Vector4())
		end
	end
end

function GetIsGrabbed()
	return IsGrabbed
end

function GetIsGrabbedDuration()
	if IsGrabbedTimestamp then
		return (_CScript.S09231836102136961342571202349857039() - IsGrabbedTimestamp) * 0.001
	end

	return nil
end

function SetIsGrabbed(isGrabbed, handSide)
	if IsGrabbed ~= isGrabbed then
		if isGrabbed then
			IsGrabbed = true
			IsGrabbed = true
			IsGrabbedTimestamp = _CScript.S09231836102136961342571202349857039()
			GrabbedHandSide = handSide
			IsWaitingForReleaseTrigger = true
		else
			if ButtonBoneIndex then
				local matrix = _FFILocalFuncs[97](this.SceneMediaIndex, ButtonBoneIndex)

				_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, ButtonBoneIndex, _FFILocalFuncs[120](matrix, Vector4(1, 1, 1)))
			end

			IsGrabbed = false
			IsGrabbedTimestamp = nil
			GrabbedHandSide = nil

			_EngineFuncs[212](this.MotionID, false)
		end

		SetRenderScreenDirty(1, true)
		CheckShopContext()
	end
end

function GetGrabbedTransitionCursor()
	return GrabbedTransitionCursor
end

function UpdateGrabbedTransitionCursor(dt)
	local transitionInDuration = 0.25
	local transitionOutDuration = 0.001

	if IsGrabbed and GrabbedTransitionCursor < 1 then
		GrabbedTransitionCursor = math.min(GrabbedTransitionCursor + dt / transitionInDuration, 1)
	elseif not IsGrabbed and GrabbedTransitionCursor > 0 then
		GrabbedTransitionCursor = math.max(GrabbedTransitionCursor - dt / transitionOutDuration, 0)
	end
end

function GetGrabbedPulseCursor()
	return GrabbedPulseCursor
end

function GetIsButtonLocked()
	if ButtonLockedReasonsCount > 0 and not ButtonLockedReasons.NotEnoughMoney then
		return true
	end

	return false
end

function GetShopInfo()
	return ShopInfo
end

function SetShopInfo(shopInfo)
	ShopInfo = shopInfo

	if shopInfo and shopInfo.QualityLvl then
		QualityColor = QUALITY_LEVEL_GetColor(ShopInfo.QualityLvl)
		QualityColorFactorDefault = 1.5
		QualityColorFactorPointerOver = 3.5
	else
		QualityColor = Vector4(78, 191, 171, 255) / 255
		QualityColorFactorDefault = 0.5
		QualityColorFactorPointerOver = 1.5
	end

	local colorFactor = QualityColorFactorDefault

	if GetIsPointerOver() then
		colorFactor = QualityColorFactorPointerOver
	end

	local fbxQualityColor = QualityColor * colorFactor

	_FFILocalFuncs[213](this.SceneMediaIndex, BeamBoneIndex, 0, fbxQualityColor)
	_FFILocalFuncs[213](this.SceneMediaIndex, CenterBeamBoneIndex, 0, fbxQualityColor)
	_FFILocalFuncs[213](this.SceneMediaIndex, RingBoneIndex, 4, fbxQualityColor)
	_FFILocalFuncs[213](this.SceneMediaIndex, RingExtendedBoneIndex, 4, fbxQualityColor)
	CheckShopButtonLockedReasons()
end

function SetIsButtonShop(isShop)
	if IsButtonShop ~= isShop then
		IsButtonShop = isShop

		SetRenderScreenDirty(1, true)
		CheckShopButtonLockedReasons()
		CheckShopContext()
	end
end

function CheckShopButtonLockedReasons()
	if IsButtonShop then
		SetButtonLockedReason("NotShopInfo", not ShopInfo or not PlayerProgression)

		if ShopInfo and PlayerProgression then
			SetButtonLockedReason("NotEnoughMoney", not ShopInfo.Price or PlayerProgression.Coins < ShopInfo.Price or IsBuyingForbidden)
		else
			RemoveButtonLockedReason("NotEnoughMoney")
		end
	else
		RemoveButtonLockedReason("NotShopInfo")
		RemoveButtonLockedReason("NotEnoughMoney")
	end
end

function CheckShopContext()
	SetIsInShopContext(IsButtonShop and IsGrabbed or IsPlayingShopSequence())
end

function CheckBuyingSequence()
	SetIsInBuyingSequence(ButtonLockedReasons["PlayingShopSequence:Shop"] or IsBuying)
end

function SetIsInShopContext(isInShopContext)
	if isInShopContext ~= IsInShopContext then
		IsInShopContext = isInShopContext

		if this.ArmoryLuaIndex then
			_EngineFuncs[356](this.ArmoryLuaIndex, "NotifyShopContext", isInShopContext)
		end
	end
end

function SetIsInBuyingSequence(isInBuyingSequence)
	if isInBuyingSequence ~= IsInBuyingSequence then
		IsInBuyingSequence = isInBuyingSequence

		if this.ArmoryLuaIndex then
			_EngineFuncs[356](this.ArmoryLuaIndex, "NotifyBuyingSequence", isInBuyingSequence, _CScript.S03770792633994897650922102349857039842514())
		end
	end
end

function GetIsButtonShop()
	return IsButtonShop
end

function UpdateTriggerInput(OnValidateFunction, OnShopFunction, currentDT)
	local cursorInputFocusButton = nil

	if GetIsGrabbed() and INPUT_IsCursorMode() then
		for k, screen in pairs(Screens) do
			if screen.Elements then
				local localCursorPos = ARMORY_HANDLE_GetCursorPosOnScreen(k)

				if localCursorPos then
					screenCursorPos = localCursorPos + Vector4(0.5, 0.5)

					for k, v in pairs(screen.Elements) do
						if v.IsButton then
							local tolerance = v.TriggerZoneToleranceLBRT

							if screenCursorPos.x >= v.BottomLeft.x - tolerance.x and screenCursorPos.y >= v.BottomLeft.y - tolerance.y and screenCursorPos.x <= v.BottomLeft.x + v.Size.x + tolerance.z and screenCursorPos.y <= v.BottomLeft.y + v.Size.y + tolerance.w then
								cursorInputFocusButton = v
							end
						end
					end
				end
			end
		end
	end

	if cursorInputFocusButton ~= CursorInputFocusButton then
		if CursorInputFocusButton then
			SetRenderScreenDirty(CursorInputFocusButton.ScreenID, true)
		end

		if cursorInputFocusButton then
			SetRenderScreenDirty(cursorInputFocusButton.ScreenID, true)
		end

		CursorInputFocusButton = cursorInputFocusButton
	end

	local buttonPressed, buttonJustPressed = nil

	if IsGrabbed and _CScript.S095209712121016804594074023498570398425146325278() == 0 then
		if not IsWaitingForReleaseTrigger then
			buttonPressed = INPUT_IsButtonPressed(GrabbedHandSide, 8)
			buttonJustPressed = INPUT_IsButtonJustPressed(GrabbedHandSide, 8)

			if INPUT_IsCursorMode() and (buttonPressed or buttonJustPressed) and not HasCursorInputFocus() then
				buttonPressed, buttonJustPressed = nil
			end
		elseif not INPUT_IsButtonPressed(GrabbedHandSide, 8) then
			IsWaitingForReleaseTrigger = nil
		end
	end

	if CursorInputFocusButton and CursorInputFocusButton.Name ~= "Default" then
		if buttonJustPressed and OnValidateFunction then
			OnValidateFunction(GrabbedHandSide, CursorInputFocusButton)
		end

		buttonPressed, buttonJustPressed = nil
	end

	local canBuy = not this.ArmoryLuaIndex or _EngineFuncs[357](this.ArmoryLuaIndex, "CanBeInBuyingSequence", _CScript.S03770792633994897650922102349857039842514())

	if buttonPressed and (ButtonLockedReasonsCount > 0 or not canBuy) then
		if buttonJustPressed and (ButtonLockedReasons.NotShopInfo or ButtonLockedReasons.NotEnoughMoney) then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Armory_NotEnoughMoney")
			PlayShopSequence("CantShop", LockedScreenId or 2)
		end

		buttonPressed, buttonJustPressed = nil
		IsWaitingForReleaseTrigger = true
	end

	if IsButtonShop then
		if buttonPressed then
			if not IsBuying then
				SetBuyingInputCursor(0.25, true)
			elseif BuyingInputCursor < 1 then
				local buyingInputCursor = BuyingInputCursor + currentDT * 0.5

				if buyingInputCursor >= 1 then
					buyingInputCursor = 1

					if OnShopFunction then
						OnShopFunction(GrabbedHandSide)
						_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_MessageGainTotal")
						PlayShopSequence("Shop", LockedScreenId or 2)
					end

					IsWaitingForReleaseTrigger = true

					SetBuyingInputCursor(0, false)
				else
					SetBuyingInputCursor(buyingInputCursor, true)
				end
			end
		elseif BuyingInputCursor > 0 then
			local buyingInputCursor = DampIIR(BuyingInputCursor, 0, 0.2, currentDT)

			if buyingInputCursor <= 0.01 then
				buyingInputCursor = 0
			end

			SetBuyingInputCursor(buyingInputCursor, false)
		end
	else
		if IsBuying then
			SetBuyingInputCursor(0, false)
		end

		if buttonJustPressed and OnValidateFunction then
			OnValidateFunction(GrabbedHandSide, CursorInputFocusButton)
		end
	end

	local buyingInputBlend = BuyingInputBlend

	if IsBuying and BuyingInputBlend < 1 then
		buyingInputBlend = math.min(BuyingInputBlend + currentDT * 5, 1)
	elseif not IsBuying and BuyingInputCursor <= 0 and BuyingInputBlend > 0 then
		buyingInputBlend = math.max(BuyingInputBlend - currentDT * 5, 0)
	end

	SetBuyingInputBlend(buyingInputBlend)
end

function ResetBuying()
	if IsBuying or BuyingInputCursor > 0 then
		SetBuyingInputCursor(0, false)
		SetBuyingInputBlend(0)

		IsWaitingForReleaseTrigger = true
	end
end

function SetBuyingInputBlend(buyingInputBlend)
	if BuyingInputBlend ~= buyingInputBlend then
		local screenLocked = GetScreen(LockedScreenId or 2)

		if screenLocked then
			screenLocked.IsRenderDirty = true

			if buyingInputBlend > 0 then
				local easeCursor = EaseOutExpo(buyingInputBlend, 0, 1, 1)
				screenLocked.AnimScale = 1 + easeCursor * 0.75
			else
				screenLocked.AnimScale = nil
			end
		end

		BuyingInputBlend = buyingInputBlend
	end
end

function SetBuyingInputCursor(cursor, isBuying)
	if cursor ~= BuyingInputCursor or isBuying ~= IsBuying then
		local lockedScreenId = LockedScreenId or 2
		local lockedScreen = GetScreen(lockedScreenId)

		if cursor ~= BuyingInputCursor then
			if BuyingInputCursor <= 0 and cursor > 0 then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_ShopSequence_Progress")
			elseif BuyingInputCursor > 0 and cursor <= 0 then
				_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Sfx_ShopSequence_Progress")
			end

			_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_ProgressLine", cursor * 100)
			SetRenderScreenDirty(lockedScreenId, true)

			if lockedScreen then
				local duration = _CScript.S08000936179975461799825802349857039842514(lockedScreen.MeshMediaIndex, 0)
				local animCursor = math.max((cursor - 0.25) / 0.75, 0)

				_FFILocalFuncs[222](lockedScreen.MeshMediaIndex, 0, 0, animCursor * 0.5 * duration, 0)
			end

			BuyingInputCursor = cursor
		end

		if IsBuying ~= isBuying then
			IsBuying = isBuying

			CheckBuyingSequence()

			if isBuying then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_ShopSequence_Start")
				_EngineFuncs[356](MAN_FX, "StartAttraction", nil, lockedScreen.MeshMediaIndex, 0, 125, 0.75, 4, 10)
			else
				_EngineFuncs[356](MAN_FX, "StopAttraction", 2)
			end
		end
	end
end

function SetLockedScreenId(screenId)
	LockedScreenId = screenId
end

function UpdateGrabbedPulse()
	GrabbedPulseCursor = 0

	if IsGrabbed and IsGrabbedTimestamp and ButtonLockedReasonsCount == 0 and ButtonBoneIndex then
		local time = _CScript.S09231836102136961342571202349857039() - IsGrabbedTimestamp
		local pulse = EaseSinusoid(time, 0, 0, 2000, 1)

		if IsBuying then
			pulse = _CScript.S026414473385570074520150023498(pulse, 0, math.min(BuyingInputCursor * 10, 1))
		end

		local scale = 1 + pulse * 0.1
		local matrix = _FFILocalFuncs[97](this.SceneMediaIndex, ButtonBoneIndex)

		_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, ButtonBoneIndex, _FFILocalFuncs[120](matrix, Vector4(scale, scale, scale)))

		if scale > 1 then
			_FFILocalFuncs[213](this.SceneMediaIndex, ButtonBoneIndex, 1, Vector4(25, 0, 0))
		else
			_FFILocalFuncs[213](this.SceneMediaIndex, ButtonBoneIndex, 1, Vector4())
		end

		GrabbedPulseCursor = pulse
	end
end

function UpdateTriggerPos(triggerPos, animName)
	if triggerPos then
		if not TriggerAnimIndex then
			for i = 0, _CScript.S080208042062110588248149023498570398425(this.SceneMediaIndex) - 1 do
				if _FFILocalFuncs[224](this.SceneMediaIndex, i) == animName then
					TriggerAnimIndex = i

					break
				end
			end
		end

		if TriggerAnimIndex then
			local animDuration = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, TriggerAnimIndex)

			_FFILocalFuncs[222](this.SceneMediaIndex, TriggerAnimIndex, 0, triggerPos * animDuration + 1, 0)
		end
	end
end

DefaultFontShader = _EngineFuncs[292]([[
		float4 ReturnColor = FETCH_B(tx0,TexCoord);
		
		ReturnColor.a = vector0.a * ReturnColor.r;
		ReturnColor.rgb = vector0.bgr * ReturnColor.r;

        RETURN(ReturnColor);
		]])
OutlinedFontShader = _EngineFuncs[292]([[
	#define OUTLINE_SIZE vector1.x
	#define OUTLINE_SIZE_INV vector1.y

	float4 ReturnColor = FETCH_B(tx0,TexCoord);
	float DistanceToBorderPixels = ReturnColor.g;

	float BorderFactor = clamp((OUTLINE_SIZE - DistanceToBorderPixels) * OUTLINE_SIZE_INV, 0, 1);
	BorderFactor = pow(BorderFactor, 0.5);

	ReturnColor.rgb = vector2.bgr * BorderFactor;
	ReturnColor.a = vector2.a * BorderFactor;

	RETURN(ReturnColor);
]])
ImageShader = _EngineFuncs[292]([[
	float4 result = pow(FETCHCLAMP_B(tx0, TexCoord),2.2);
	result.rgba *= vector0.rgba;

	RETURN(result);
]])
LineGaugeShader = _EngineFuncs[292]([[
	#define COLOR_MAIN vector1
	#define COLOR_BACKGROUND vector2
	#define COLOR_BORDER vector3
	#define BORDER_SIZE vector0.z
	#define HALF_WIDTH 0.5
	#define HALF_THICKNESS (vector0.y * 0.5)
	#define HALF_WIDTH_MINUS_BORDER (HALF_WIDTH - BORDER_SIZE)
	#define HALF_THICKNESS_MINUS_BORDER (HALF_THICKNESS - BORDER_SIZE)
	
	#define RATIO vector0.x

	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	float coordRatio = (centeredCoord.x + HALF_WIDTH_MINUS_BORDER) / (HALF_WIDTH_MINUS_BORDER * 2.0);

	float4 borderColor = centeredCoord.x > -HALF_WIDTH && centeredCoord.x < HALF_WIDTH && centeredCoord.y > -HALF_THICKNESS && centeredCoord.y < HALF_THICKNESS ? COLOR_BORDER : float4(0, 0, 0, 0);
	float4 innerColor = (coordRatio < RATIO ? COLOR_MAIN : COLOR_BACKGROUND ); 
	float4 R = coordRatio>=0 && coordRatio<=1 ? innerColor : borderColor;
	R = centeredCoord.y > -HALF_THICKNESS_MINUS_BORDER && centeredCoord.y < HALF_THICKNESS_MINUS_BORDER ? R : borderColor;

	RETURN(R);
]])
local CircleGaugeShader = _EngineFuncs[292]([[
	#define PI2 6.2832
	#define PI 3.14159
	#define RADIUS_MIN vector1.y * 0.5
	#define RADIUS_MAX vector1.z * 0.5
	#define RADIUS (RADIUS_MAX + RADIUS_MIN) * 0.5
	#define HALF_BORDER (RADIUS_MAX - RADIUS)
	#define ANTIALIAS 0.01
	#define COLOR_MAIN vector0
	#define COLOR_BACKGROUND vector2
	#define RATIO vector1.x

	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	float radius = length(centeredCoord);
	float angle = atan2(centeredCoord.x, centeredCoord.y);
	angle += ( angle < 0 ) ? PI2 : 0;
	
	float distFromRadius = radius - RADIUS;
	float antiAliasFactor = distFromRadius < 0.0 ? 1.0 - saturate( (distFromRadius + HALF_BORDER) / -ANTIALIAS) : 1.0 - saturate( (distFromRadius - HALF_BORDER) / ANTIALIAS);

	float angleMax = RATIO * PI2;
	float4 R = (angle < angleMax ? COLOR_MAIN : COLOR_BACKGROUND ) * antiAliasFactor;

	RETURN(R);

]])
local ButtonQuadShader = _EngineFuncs[292]([[
	#define LEFT vector1.x
	#define BOTTOM vector1.y
	#define WIDTH vector1.z
	#define HEIGHT vector1.w
	#define COLOR vector0
	#define ANTIALIAS 0.001
	#define THICKNESS vector2.x

	float4 outer = DrawQuad(LEFT, BOTTOM + HEIGHT, WIDTH, HEIGHT, TexCoord, ANTIALIAS);
	float4 inner = DrawQuad(LEFT + THICKNESS, BOTTOM + HEIGHT - THICKNESS, WIDTH - THICKNESS*2, HEIGHT-THICKNESS*2, TexCoord, ANTIALIAS);

	float4 R = (outer - inner) * COLOR;

	RETURN(R);
]], ShaderDrawQuadFunc)

function DRW_ButtonQuad(screenID, coords, color, thickness)
	local screen = GetScreen(screenID)

	_CScript.S089301670716120038480552023498570398(0, color)
	_CScript.S089301670716120038480552023498570398(1, coords)
	_CScript.S089301670716120038480552023498570398(2, Vector4(thickness or 0.005))
	_CScript.S0891183274272391766701500234985703984(0, screen.CanvasMediaIndex)
	_CScript.S01181055763692645060762502349857(CoordScreenToAbsolute(screenID, Vector4(0, 0, 1, 1)), ButtonQuadShader)
end

function DRW_TextOutlined(coords, color, text, scale, alignment, outlineColor, outlineSize, outAabb, maxExtend)
	_CScript.S018708812555776940187910023498570398(scale, scale)

	outlineSize = outlineSize or 50
	outlineColor = outlineColor or Vector4(0, 0, 0, 1)
	alignment = alignment or 3

	if text and scale > 0 then
		if maxExtend then
			local extend = _FFILocalFuncs[185](text)

			if maxExtend < extend.z then
				scale = scale * maxExtend / extend.z

				_CScript.S018708812555776940187910023498570398(scale, scale)
			end
		end

		if alignment == 3 then
			if outlineColor and outlineSize and outlineSize > 0 then
				_CScript.S089301670716120038480552023498570398(1, Vector4(outlineSize * scale, 1 / (outlineSize * scale)))
				_CScript.S089301670716120038480552023498570398(2, outlineColor)
				_FFILocalFuncs[190](coords, outlineColor, text, OutlinedFontShader)
			end

			_FFILocalFuncs[190](coords, color, text, DefaultFontShader)

			if outAabb then
				local extend = _FFILocalFuncs[185](text)
				outAabb.x = coords.x - extend.z * 0.5
				outAabb.z = coords.x + extend.z * 0.5
				outAabb.y = coords.y
				outAabb.w = coords.y
			end
		elseif alignment == 1 then
			if outlineColor and outlineSize and outlineSize > 0 then
				_CScript.S089301670716120038480552023498570398(1, Vector4(outlineSize * scale, 1 / (outlineSize * scale)))
				_CScript.S089301670716120038480552023498570398(2, outlineColor)
				_FFILocalFuncs[186](coords, outlineColor, text, OutlinedFontShader)
			end

			_FFILocalFuncs[186](coords, color, text, DefaultFontShader)

			if outAabb then
				local extend = _FFILocalFuncs[185](text)
				outAabb.x = coords.x - extend.z
				outAabb.z = coords.x
				outAabb.y = coords.y
				outAabb.w = coords.y
			end
		elseif alignment == 0 then
			if outlineColor and outlineSize and outlineSize > 0 then
				_CScript.S089301670716120038480552023498570398(1, Vector4(outlineSize * scale, 1 / (outlineSize * scale)))
				_CScript.S089301670716120038480552023498570398(2, outlineColor)
				_FFILocalFuncs[191](coords, outlineColor, text, OutlinedFontShader)
			end

			_FFILocalFuncs[191](coords, color, text, DefaultFontShader)

			if outAabb then
				local extend = _FFILocalFuncs[185](text)
				outAabb.x = coords.x
				outAabb.z = coords.x + extend.z
				outAabb.y = coords.y
				outAabb.w = coords.y
			end
		elseif alignment == 2 then
			if outlineColor and outlineSize and outlineSize > 0 then
				_CScript.S089301670716120038480552023498570398(1, Vector4(outlineSize * scale, 1 / (outlineSize * scale)))
				_CScript.S089301670716120038480552023498570398(2, outlineColor)
				_FFILocalFuncs[190](coords, outlineColor, text, OutlinedFontShader)
			end

			_FFILocalFuncs[190](coords, color, text, DefaultFontShader)

			if outAabb then
				local extend = _FFILocalFuncs[185](text)
				outAabb.x = coords.x - extend.z * 0.5
				outAabb.z = coords.x + extend.z * 0.5
				outAabb.y = coords.y
				outAabb.w = coords.y
			end
		end
	end

	_CScript.S018708812555776940187910023498570398(1, 1)
end

function SetScreenElementButton(screenId, elementName, bottomLeft, size, textLoc, triggerZoneToleranceLBRT, thickness)
	local screen = Screens[screenId]
	screen.Elements[elementName] = bottomLeft and {
		IsButton = true,
		ScreenID = screenId,
		Name = elementName,
		BottomLeft = bottomLeft,
		Size = size,
		TextLoc = textLoc,
		TriggerZoneToleranceLBRT = triggerZoneToleranceLBRT or Vector4(),
		Thickness = thickness
	} or nil
end

function SetScreenElementText(screenId, elementName, bottomLeft, size, textLoc)
	local screen = Screens[screenId]
	screen.Elements[elementName] = bottomLeft and {
		ScreenID = screenId,
		Name = elementName,
		BottomLeft = bottomLeft,
		Size = size,
		TextLoc = textLoc
	} or nil
end

function DRW_ScreenElements(screen, inputText)
	local screenID = screen.ScreenId

	for k, v in pairs(screen.Elements) do
		if v.Name == "Default" then
			local text, textColor, textScale, textAabb = nil

			if not IsGrabbed then
				textAabb = Vector4()
				text = ""
				textColor = Vector4(1, 1, 1, 1)
				textScale = 0.25
			elseif IsButtonShop then
				if ShopInfo then
					textAabb = Vector4()
					text = LOC("ARMORY_Buy")
					textColor = ButtonLockedReasons.NotEnoughMoney and Vector4(1, 0, 0, 1) or Vector4(1, 1, 1, 1)
					textScale = 0.25
				end
			else
				textAabb = Vector4()
				text = inputText
				textColor = Vector4(1, 1, 1, 1)
				textScale = 0.25
			end

			if text then
				if INPUT_IsCursorMode() then
					textAabb = nil

					if v.IsButton then
						DRW_ButtonQuad(screenID, Vector4(v.BottomLeft.x, v.BottomLeft.y, v.Size.x, v.Size.y), CursorInputFocusButton == v and Vector4(1, 0, 0, 1) or Vector4(1, 1, 1, 1), v.Thickness)
						_CScript.S020404203148888902198902023498570398425146325()
					end

					DRW_TextOutlined(CoordScreenToAbsolute(screenID, Vector4(v.BottomLeft.x + v.Size.x * 0.5, v.BottomLeft.y + v.Size.y * 0.1)), textColor, text, textScale, 3, nil, nil, textAabb, (v.Size.x - 0.03) * screen.TextureSize.x)
				else
					local rightBottomPos = Vector4(v.BottomLeft.x + v.Size.x - 0.03, v.BottomLeft.y - 0.01)

					DRW_TextOutlined(CoordScreenToAbsolute(screenID, rightBottomPos), textColor, text, textScale, 1, nil, nil, textAabb)
				end
			end

			if textAabb then
				if GrabbedHandSide then
					local triggerPictoMediaIndex = TriggerPictoMediaIndexBySide[GrabbedHandSide]

					if triggerPictoMediaIndex then
						textAabb = CoordAbsoluteToScreen(screenID, textAabb)
						local pictoOffset = 0.01
						local pictoSize = 0.18
						local bottom = 0.45
						local left = textAabb.x - pictoOffset - pictoSize

						_CScript.S02071769971596940578820602349857039842514()
						_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
						_CScript.S0891183274272391766701500234985703984(0, triggerPictoMediaIndex)
						_CScript.S01181055763692645060762502349857(CoordScreenToAbsolute(screenID, Vector4(left, bottom, left + pictoSize, bottom + pictoSize), true), ImageShader)
					end
				elseif TriggerPictoMediaIndexBySide[1] and TriggerPictoMediaIndexBySide[2] then
					textAabb = CoordAbsoluteToScreen(screenID, textAabb)
					local pictoOffset = 0
					local pictoSize = 0.18
					local bottom = 0.465
					local left = textAabb.x - pictoOffset - pictoSize + 0.05

					_CScript.S02071769971596940578820602349857039842514()
					_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
					_CScript.S0891183274272391766701500234985703984(0, TriggerPictoMediaIndexBySide[2])
					_CScript.S01181055763692645060762502349857(CoordScreenToAbsolute(screenID, Vector4(left, bottom, left + pictoSize, bottom + pictoSize), true), ImageShader)
					DRW_TextOutlined(CoordScreenToAbsolute(screenID, Vector4(left, 0.56)), Vector4(1, 1, 1, 1), LOC("ARMORY_Or"), 0.25, 1, nil, nil, textAabb)

					textAabb = CoordAbsoluteToScreen(screenID, textAabb)
					left = left - pictoOffset - 0.23

					_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
					_CScript.S0891183274272391766701500234985703984(0, TriggerPictoMediaIndexBySide[1])
					_CScript.S01181055763692645060762502349857(CoordScreenToAbsolute(screenID, Vector4(left, bottom, left + pictoSize, bottom + pictoSize), true), ImageShader)
					_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 0))
					_CScript.S0891183274272391766701500234985703984(0, WhiteTextureMediaIndex)
					_CScript.S01181055763692645060762502349857(CoordScreenToAbsolute(screenID, Vector4(0, 0.45, 0.5, 0.55)), ImageShader)
				end
			end
		else
			if v.IsButton then
				DRW_ButtonQuad(screenID, Vector4(v.BottomLeft.x, v.BottomLeft.y, v.Size.x, v.Size.y), CursorInputFocusButton == v and Vector4(1, 0, 0, 1) or Vector4(1, 1, 1, 1), v.Thickness)
				_CScript.S020404203148888902198902023498570398425146325()
			end

			if v.TextLoc then
				DRW_TextOutlined(CoordScreenToAbsolute(screenID, Vector4(v.BottomLeft.x + v.Size.x * 0.5, v.BottomLeft.y + v.Size.y * 0.1)), Vector4(1, 1, 1, 1), LOC(v.TextLoc), 0.25, 3, nil, nil, textAabb, (v.Size.x - 0.03) * screen.TextureSize.x)
			end
		end
	end
end

function DRW_InputScreen(inputText)
	local screenID = 1
	local inputScreen = GetScreen(screenID)

	if not inputScreen then
		return
	end

	_FFILocalFuncs[178](inputScreen.CanvasMediaIndex)
	_FFILocalFuncs[200](true, true, Vector4())
	_FFILocalFuncs[195]()
	_CScript.S020404203148888902198902023498570398425146325()
	_FFILocalFuncs[16](inputScreen.FontMediaIndex)
	_CScript.S02071769971596940578820602349857039842514()
	DRW_ScreenElements(inputScreen, inputText)
	_CScript.S020404203148888902198902023498570398425146325()
	_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
	_CScript.S0891183274272391766701500234985703984(0, inputScreen.TextureMediaIndex)

	local epsilonOffset = 0.001

	_CScript.S01181055763692645060762502349857(CoordScreenToAbsolute(screenID, Vector4(epsilonOffset, 0.405, 0.5 + epsilonOffset, 0.605)), ImageShader)
	_CScript.S02071769971596940578820602349857039842514()
end

function DRW_LockedScreen()
	DRW_LockedScreenCustom(2, ShopInfo)
end

function DRW_LockedScreenCustom(screenID, shopInfo)
	local lockedScreen = GetScreen(screenID)

	if not lockedScreen then
		return
	end

	_FFILocalFuncs[178](lockedScreen.CanvasMediaIndex)
	_FFILocalFuncs[200](true, true, Vector4())

	if IsBuyingForbidden then
		return
	end

	_FFILocalFuncs[195]()
	_CScript.S020404203148888902198902023498570398425146325()

	if not LockedScreenId or screenID == LockedScreenId then
		local buyingInputCursor = BuyingInputCursor
		local buyingInputBlend = BuyingInputBlend

		if lockedScreen.PlayingShopSequence and lockedScreen.PlayingShopSequence.Shop then
			buyingInputCursor = 1
			buyingInputBlend = 1
		end

		if (IsBuying or buyingInputCursor > 0 or buyingInputBlend > 0) and lockedScreen.TextureMediaIndex.CoinIcon then
			local mainColor = Vector4(1, 1, 1, 1)
			local borderColor = Vector4(0, 0, 0, 1) * 0

			_CScript.S089301670716120038480552023498570398(0, mainColor * buyingInputBlend)
			_CScript.S089301670716120038480552023498570398(2, borderColor * buyingInputBlend)
			_CScript.S089301670716120038480552023498570398(1, Vector4(buyingInputCursor, 0.6, 0.9))
			_CScript.S0891183274272391766701500234985703984(0, lockedScreen.TextureMediaIndex.CoinIcon)

			local halfSize = Vector2(0.4, 0.4) * 0.5
			local center = Vector2(0.5, 0.25)
			local quad = Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y)

			_CScript.S01181055763692645060762502349857(CoordScreenToAbsolute(screenID, quad, true), CircleGaugeShader)
		end
	end

	if shopInfo and shopInfo.Price then
		local coinScale = 1
		local counterY = 0.75

		_FFILocalFuncs[16](lockedScreen.FontMediaIndex)

		local coinIconHalfSize = Vector2(0.25, 0.25) * 0.5
		local coinIconSpace = 0.02
		local coinFontScale = 1.2
		local coinText = LOCfloat(tostring(shopInfo.Price))
		local coinLeftPos = 0
		local coinIconCenter = Vector2(coinLeftPos + coinIconHalfSize.x, counterY + 0.01)
		local coinIconQuad = Vector4(coinIconCenter.x - coinIconHalfSize.x * coinScale, coinIconCenter.y - coinIconHalfSize.y * coinScale, coinIconCenter.x + coinIconHalfSize.x * coinScale, coinIconCenter.y + coinIconHalfSize.y * coinScale)

		_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
		_CScript.S0891183274272391766701500234985703984(0, lockedScreen.TextureMediaIndex.CoinIcon)
		_CScript.S01181055763692645060762502349857(CoordScreenToAbsolute(screenID, coinIconQuad), ImageShader)

		local coinColor = Vector4(1, 1, 1, 1)

		if not IsPlayingShopSequence() and PlayerProgression.Coins < shopInfo.Price then
			coinColor = Vector4(1, 0, 0, 1)
		end

		DRW_TextOutlined(CoordScreenToAbsolute(screenID, Vector4(coinLeftPos + coinIconHalfSize.x * 2 + coinIconSpace, counterY - 0.15)), coinColor, coinText, coinFontScale, 0, Vector4(1, 1, 1, 1), 0)
	end

	_CScript.S02071769971596940578820602349857039842514()
end

function DRW_NameScreen(name, scale)
	local screenID = 4
	local nameScreen = GetScreen(screenID)

	if not nameScreen then
		return
	end

	_FFILocalFuncs[178](nameScreen.CanvasMediaIndex)
	_FFILocalFuncs[200](true, true, Vector4())
	_FFILocalFuncs[195]()
	_CScript.S020404203148888902198902023498570398425146325()
	_FFILocalFuncs[16](nameScreen.FontMediaIndex)
	DRW_TextOutlined(CoordScreenToAbsolute(screenID, Vector4(0.5, 0.8)), QualityColor, name, 0.2 * (scale or 1), 3)
	_CScript.S02071769971596940578820602349857039842514()
end

function SetRenderScreenDirty(screenID, isDirty)
	local screen = GetScreen(screenID)

	if not screen then
		return
	end

	screen.IsRenderDirty = isDirty
end

function IsARenderScreenDirty()
	for _, v in pairs(Screens) do
		if v.IsRenderDirty then
			return true
		end
	end

	return false
end

function ParamsForHandGrab()
	return {
		lposShoot = Vector4(45, -15, 5),
		lposIdle = Vector4(40, -20, 5)
	}
end

function MATH_AngleSnapPI2(angle)
	if angle > -math.pi * 2 and angle <= math.pi * 2 then
		return angle
	end

	return math.fmod(angle, math.pi * 2)
end

function MATH_AngleSnapPI(angle)
	if angle > -math.pi and angle < math.pi then
		return angle
	end

	angle = MATH_AngleSnapPI2(angle)

	if math.pi < angle then
		angle = angle - math.pi * 2
	elseif angle < -math.pi then
		angle = angle + math.pi * 2
	end

	return angle
end

local HoveringCurrentRotation = 0
local HoveringCurrentOffset = Vector4()

function UpdateHovering(widgetInstance, dt, restore)
	if restore then
		local epsilon = 0.01

		if HoveringCurrentRotation ~= 0 then
			if math.abs(HoveringCurrentRotation) < epsilon then
				HoveringCurrentRotation = 0
			else
				local snappedRotation = MATH_AngleSnapPI(HoveringCurrentRotation)
				HoveringCurrentRotation = DampIIR(snappedRotation, 0, 0.05, dt)
			end
		end

		if HoveringCurrentOffset:Norm() < epsilon then
			HoveringCurrentOffset = Vector4()
		else
			HoveringCurrentOffset = DampIIR(HoveringCurrentOffset, Vector4(), 0.05, dt)
		end
	else
		if this.HoveringRotationSpeed then
			HoveringCurrentRotation = _CScript.S09231836102136961342571202349857039() * 0.001 * this.HoveringRotationSpeed
		end

		if this.HoveringTranslation and this.HoveringTranslationSpeed then
			HoveringCurrentOffset = math.sin(math.pi * 2 * (this.HoveringTranslationSpeed or 1) * _CScript.S09231836102136961342571202349857039() * 0.001) * this.HoveringTranslation
		end
	end

	if widgetInstance then
		local initQuat = _FFILocalFuncs[136](widgetInstance.WidgetBinding.InitLocalMatrix)
		local rotationQuat = _FFILocalFuncs[139](Vector4(0, HoveringCurrentRotation))
		local localAngle = _FFILocalFuncs[130](_FFILocalFuncs[132](initQuat, rotationQuat))

		widgetInstance.WidgetBinding.SetLocalAngle(localAngle)
		widgetInstance.WidgetBinding.SetLocalPosition(widgetInstance.WidgetBinding.InitLocalMatrix.T + HoveringCurrentOffset)
	end
end

local ValidationSequenceTweenData = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0.4,
			Keys = {
				S = {
					0,
					0.5,
					{
						"EaseOutElastic"
					}
				}
			}
		},
		{
			Time = 0.1,
			Keys = {
				S = {
					0.5,
					0,
					{
						"EaseInOutCubic"
					}
				}
			}
		}
	}
}
local ValidationSequenceTween = nil

function PlayValidationSequence(widgetInstance)
	if not widgetInstance then
		return
	end

	ValidationSequenceTween = NewTweenPlayer(ValidationSequenceTweenData, widgetInstance, function (subject, keyValueTweenResults, tween)
		local scale = 1 + keyValueTweenResults.S

		subject.WidgetBinding.SetLocalScale(_FFILocalFuncs[119](subject.WidgetBinding.InitLocalMatrix) * scale)
	end)

	ValidationSequenceTween.Play()
end

function UpdateValidationSequence(dt)
	if ValidationSequenceTween and ValidationSequenceTween.Update(dt) then
		ValidationSequenceTween = nil
	end
end

local ShopSequenceTweenData = {
	Type = "Sequence",
	Tweens = {
		{
			Time = 0.05,
			Keys = {
				S = {
					1.75,
					1.75
				},
				AnimCursor = {
					0.5,
					1,
					{
						"EaseLinear"
					}
				}
			}
		},
		{
			Time = 1,
			Keys = {
				S = {
					1.75,
					1.75
				}
			}
		},
		{
			Time = 0.3,
			Keys = {
				S = {
					1.75,
					3,
					{
						"EaseInBack",
						5
					}
				},
				A = {
					1,
					0,
					{
						"EaseInCubic"
					}
				}
			}
		},
		{
			Time = 0.1,
			Tags = {
				Confetti = true
			}
		}
	}
}
local CantShopSequenceTweenData = {
	Time = 0.3,
	Keys = {
		S = {
			1,
			1,
			{
				"EaseOnePulse",
				-0.5
			}
		}
	}
}
local ShopSequenceTweens = {}

function PlayShopSequence(name, screenId)
	local lockedScreen = GetScreen(screenId)

	if not lockedScreen then
		return
	end

	local shopSequenceTween = nil

	if name == "Shop" then
		AddCoinsTrail(lockedScreen.MeshMediaIndex)
		PlayForceField()
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_ShopSequence_PurchaseValidated")

		shopSequenceTween = NewTweenPlayer(ShopSequenceTweenData, lockedScreen, function (subject, keyValueTweenResults, tween)
			if keyValueTweenResults.AnimCursor then
				local duration = _CScript.S08000936179975461799825802349857039842514(lockedScreen.MeshMediaIndex, 0)

				_FFILocalFuncs[222](lockedScreen.MeshMediaIndex, 0, 0, keyValueTweenResults.AnimCursor * duration, 0)
			end

			if keyValueTweenResults.S then
				subject.AnimScale = keyValueTweenResults.S
			end

			if keyValueTweenResults.A then
				subject.AnimAlpha = keyValueTweenResults.A
			end
		end, function (subject, keyValueTweenTags, tween)
			if keyValueTweenTags.Confetti then
				_EngineFuncs[356](MAN_FX, "StartShop", _FFILocalFuncs[99](subject.MeshMediaIndex).T)
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_ShopSequence_PurchaseEnd")
			end
		end)
	elseif name == "CantShop" then
		shopSequenceTween = NewTweenPlayer(CantShopSequenceTweenData, lockedScreen, function (subject, keyValueTweenResults, tween)
			local scale = keyValueTweenResults.S
			subject.AnimScale = keyValueTweenResults.S
			subject.AnimAlpha = keyValueTweenResults.A
		end)
	end

	if shopSequenceTween then
		shopSequenceTween.Play()

		lockedScreen.PlayingShopSequence = lockedScreen.PlayingShopSequence or {}
		lockedScreen.PlayingShopSequence[name] = true

		table.insert(ShopSequenceTweens, {
			Name = name,
			Tween = shopSequenceTween
		})
		AddButtonLockedReason("PlayingShopSequence:" .. name)
		CheckShopContext()
		CheckBuyingSequence()
	end
end

function UpdateShopSequence(dt)
	if #ShopSequenceTweens > 0 then
		for i = #ShopSequenceTweens, 1, -1 do
			local tween = ShopSequenceTweens[i]

			if tween.Tween.Update(dt) then
				tween.Tween.Subject.AnimScale = nil
				tween.Tween.Subject.AnimAlpha = nil
				tween.Tween.Subject.PlayingShopSequence[tween.Name] = nil

				table.remove(ShopSequenceTweens, i)
				RemoveButtonLockedReason("PlayingShopSequence:" .. tween.Name)
				CheckShopContext()
				CheckBuyingSequence()
			end
		end
	end

	UpdateCoinsTrail(dt)
end

function IsPlayingShopSequence(screenId)
	if screenId then
		local screen = GetScreen(screenId)

		for _, v in pairs(ShopSequenceTweens) do
			if v.Tween.Subject == screen then
				return true
			end
		end

		return false
	end

	return #ShopSequenceTweens > 0
end

function PlayForceField()
	ForceFieldCursor = 0
end

function UpdateForceField(dt)
	if ForceFieldCursor then
		local color = Vector4(1, 1, 1, 1) * 0.5 * EaseOnePulse(ForceFieldCursor, 0, 0, 1, 1)

		AddFBXToScene_ForceField(mediaId, 0.1, 0.5, 2, color, color * 5)

		ForceFieldCursor = ForceFieldCursor + dt * 3

		if ForceFieldCursor >= 1 then
			ForceFieldCursor = nil
		end
	end

	local cameraMatrix = _EngineFuncs[352](this.World, 10)

	_FFILocalFuncs[213](this.SceneMediaIndex, BeamBoneIndex, 1, cameraMatrix.T)

	if GetIsPointerOver() then
		local matrix = _FFILocalFuncs[97](this.SceneMediaIndex, BeamBoneIndex)
		matrix = _FFILocalFuncs[153](matrix, "K", math.pi * dt * 0.5)

		_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, BeamBoneIndex, matrix)
	end
end

function BuyItem(dbName, dbElementId)
	_EngineFuncs[356](MAN_PROGRESSION, "BuyReward", dbName, dbElementId)
end

function SetItemUsed(isItemUsed)
	if IsItemUsed ~= isItemUsed then
		if isItemUsed then
			ARMORY_HANDLE_CreateOrPreloadScreen(5)
		end

		IsItemUsed = isItemUsed
	end
end

function SetIsPointerOverByHand(isPointerOverByHand)
	IsPointerOverByHand = isPointerOverByHand

	SetRenderScreenDirty(1, true)

	local colorFactor = QualityColorFactorDefault

	if IsPointerOverByHand[1] or IsPointerOverByHand[2] then
		colorFactor = QualityColorFactorPointerOver
	end

	local fbxQualityColor = QualityColor * colorFactor

	_FFILocalFuncs[213](this.SceneMediaIndex, BeamBoneIndex, 0, fbxQualityColor)
	_FFILocalFuncs[213](this.SceneMediaIndex, CenterBeamBoneIndex, 0, fbxQualityColor)
	_FFILocalFuncs[213](this.SceneMediaIndex, RingBoneIndex, 4, fbxQualityColor)
	_FFILocalFuncs[213](this.SceneMediaIndex, RingExtendedBoneIndex, 4, fbxQualityColor)
end

function GetIsPointerOver()
	return IsPointerOverByHand[1] or IsPointerOverByHand[2]
end

function AddCoinsTrail(targetSceneMediaIndex)
	local counterMatrix = _EngineFuncs[357](this.ArmoryLuaIndex, "GetCoinsCounterMatrix")

	if counterMatrix and targetSceneMediaIndex then
		local coinsTrail = NewCoinsTrail(counterMatrix, targetSceneMediaIndex)

		coinsTrail.Create()
		table.insert(CoinsTrail, coinsTrail)
	end
end

function ClearCoinsTrail()
	for _, v in pairs(CoinsTrail) do
		v.Destroy()
	end

	CoinsTrail = {}
end

function UpdateCoinsTrail(dt)
	local i = #CoinsTrail

	while i > 0 do
		local coinsTrail = CoinsTrail[i]

		coinsTrail.UpdateState(dt)
		coinsTrail.UpdateMatrix()

		if coinsTrail.IsCompleted then
			coinsTrail.Destroy()
			table.remove(CoinsTrail, i)
		end

		i = i - 1
	end
end

function NewCoinsTrail(originMatrix, targetSceneMediaIndex)
	local self = {
		TargetSceneMediaIndex = targetSceneMediaIndex,
		OriginMatrix = _FFILocalFuncs[153](originMatrix:Clone(), "I", -math.pi * 0.5),
		CoinObjects = {},
		CoinsFbx = nil,
		IsFbxSetup = false,
		Timelife = 0,
		ObjectIndex = _EngineFuncs[272](targetSceneMediaIndex, "LockRoot")
	}
	self.OriginScale = _FFILocalFuncs[119](_FFILocalFuncs[97](targetSceneMediaIndex, self.ObjectIndex))

	function self.Create()
		CoinsTrailsUID = CoinsTrailsUID == nil and 0 or CoinsTrailsUID + 1
		self.CoinsFbx = _CScript.S04260337395015127791801002349857(".\\DATA\\Assets\\GPE\\LootBox\\CoinsCloudRotate.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. CoinsTrailsUID .. "]UNIC")
	end

	function self.Destroy()
		if self.CoinsFbx then
			_EngineFuncs[296](self.CoinsFbx)
		end
	end

	function self.UpdateState(dt)
		if self.CoinsFbx then
			if not self.IsFbxSetup then
				if _CScript.S0427097092706268675145110234985703984251(self.CoinsFbx) then
					local totalCoinsCount = _CScript.S08081604352425379654006602349857039842514(self.CoinsFbx)

					for i = 0, totalCoinsCount do
						_CScript.S0856056368962943671936970234985703984251(self.CoinsFbx, i, Matrix())
					end

					_EngineFuncs[286](self.CoinsFbx, self.OriginMatrix)
					_CScript.S081711314575663194671414023498570(self.CoinsFbx)

					self.IsFbxSetup = true
				end
			else
				local targetMatrix = _FFILocalFuncs[99](self.TargetSceneMediaIndex)
				self.Timelife = self.Timelife + dt
				local startingDuration = 0.7
				local transitionDuration = 0.25
				local coinsCount = 5
				local totalCoinsCount = math.min(_CScript.S08081604352425379654006602349857039842514(self.CoinsFbx) - 1, coinsCount)
				local startedCoinsCount = math.min(self.Timelife / startingDuration, 1) * totalCoinsCount

				for i = #self.CoinObjects + 1, startedCoinsCount do
					local boneIndex = i

					_FFILocalFuncs[103](self.CoinsFbx, boneIndex, false)
					table.insert(self.CoinObjects, {
						Cursor = 0,
						Index = boneIndex
					})
				end

				for k, v in ipairs(self.CoinObjects) do
					if not v.IsCompleted then
						v.Cursor = v.Cursor + dt / transitionDuration
						local dampFactor = _CScript.S026414473385570074520150023498(0.2, 0.01, v.Cursor)
						local matrix = _FFILocalFuncs[120](_EngineFuncs[285](self.CoinsFbx, v.Index), _FFILocalFuncs[203]())
						matrix.T = DampIIR(matrix.T, targetMatrix.T, dampFactor, dt)
						matrix.T.w = 1

						_CScript.S08550122798525662615856702349857039842514(self.CoinsFbx, v.Index, matrix * 15)

						local distance = (targetMatrix.T - matrix.T):Norm()

						if distance < 5 then
							_FFILocalFuncs[103](self.CoinsFbx, v.Index, true)

							local m = _FFILocalFuncs[97](self.TargetSceneMediaIndex, self.ObjectIndex)
							m = _FFILocalFuncs[120](m, self.OriginScale * (1.5 + 0.1 * k))

							_CScript.S0856056368962943671936970234985703984251(self.TargetSceneMediaIndex, self.ObjectIndex, m)
							_EngineFuncs[286](self.TargetSceneMediaIndex, targetMatrix)

							v.IsCompleted = true

							_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_ShopSequence_CoinHit")
						end
					end
				end

				self.IsCompleted = #self.CoinObjects > 0 and self.CoinObjects[#self.CoinObjects].IsCompleted
				local m = _FFILocalFuncs[97](self.TargetSceneMediaIndex, self.ObjectIndex)
				local currentScale = _FFILocalFuncs[119](m)
				local newScale = DampIIR(currentScale, self.OriginScale, 0.05, dt)
				m = _FFILocalFuncs[120](m, newScale)

				_CScript.S0856056368962943671936970234985703984251(self.TargetSceneMediaIndex, self.ObjectIndex, m)
			end
		end
	end

	function self.UpdateMatrix()
		if self.IsFbxSetup then
			_EngineFuncs[286](self.CoinsFbx)
			AddFBXToScene(self.CoinsFbx)
		end
	end

	return self
end

function ParamsForAim()
	return {
		Idle = {
			SmoothTrans = 0,
			SmoothRot = 0,
			Lpos = Vector4(45, -30, 1.77),
			Rot = {
				J = RingExtendedRotation or 0
			}
		}
	}
end

LIB_AddToInit(ARMORY_HANDLE_Init)
LIB_AddToPreload(ARMORY_HANDLE_Preload)
