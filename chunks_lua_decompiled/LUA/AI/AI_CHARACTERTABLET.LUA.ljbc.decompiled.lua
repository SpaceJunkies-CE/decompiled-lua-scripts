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
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_TEAM_MEDIA.LUA")
dofile(".\\LUA\\AI\\LIB_ARMORY_HANDLE.LUA")
dofile(".\\LUA\\AI\\LIB_ARMORY_HANDLEMENU.LUA")
dofile(".\\LUA\\AI\\LIB_EASING.LUA")
dofile(".\\LUA\\AI\\LIB_DATABASES_UTILS.LUA")

MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
MAN_PROGRESSION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PROGRESSION.LUA")
MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")

function NewItemCharacter(characterMeshID, teamMediaMeshParam, characterFamilyParam, isNew)
	local self = {
		CharacterMeshID = characterMeshID,
		TeamMediaMeshParam = teamMediaMeshParam,
		TeamMediaFamilyParam = characterFamilyParam,
		CharacterFBXMediaIndex = nil,
		IsCharacterInit = false,
		HelmetAnchorBoneIndex = nil,
		CharacterHipsBoneIndex = nil,
		BoneIndexByName = nil,
		BonesIndirection = nil,
		IsVisibleInTPS = nil,
		ValidationSequenceTweens = nil,
		ValidationSequenceScale = 1,
		IsNew = isNew
	}

	if characterMeshID then
		if not self.TeamMediaMeshParam then
			self.TeamMediaMeshParam = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", characterMeshID)
		end

		if not self.TeamMediaFamilyParam and self.TeamMediaMeshParam.TeamMediaFamilyID then
			self.TeamMediaFamilyParam = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterFamilies", self.TeamMediaMeshParam.TeamMediaFamilyID)
			self.TeamMediaFamilyParam.TeamMediaFamilyID = self.TeamMediaMeshParam.TeamMediaFamilyID
		end

		self.ShopInfo = self.TeamMediaMeshParam.ShopInfo
	end

	function self.Create(menuItem)
		if self.TeamMediaMeshParam then
			FbxUID = FbxUID and FbxUID + 1 or 1
			self.CharacterFBXMediaIndex = _CScript.S04260337395015127791801002349857((self.TeamMediaMeshParam.CharacterLowResFBX or self.TeamMediaMeshParam.CharacterFBX) .. "[Charactertablet" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. FbxUID .. "]UNIC")
		end

		if menuItem.IsLocked then
			self.LockedScreenId = 10 + menuItem.ItemIndex

			SetupScreen(self.LockedScreenId, "W:512 H:512 B:4 T:0 Z:0 S:0 M:1 C:00000000 [CharacterLockedScreen" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. self.LockedScreenId .. "] VOID", this.LockedTextureName, Font_ToString(FONTS.WidgetsDefault), this.LockedAnchorOffset, this.LockedAnchorRotation, this.LockedAnchorInclinaison, this.LockedWidth, 0, nil, this.LockedMeshFbxPath)
			SetRenderScreenDirty(self.LockedScreenId, true)
		end

		if self.IsNew then
			self.NewScreenId = 110 + menuItem.ItemIndex

			SetupScreen(self.NewScreenId, this.NewCharacterTextureName, nil, nil, this.NewCharacterAnchorOffset, this.NewCharacterAnchorRotation, this.NewCharacterAnchorInclinaison, this.NewCharacterWidth, 0.03)
		end
	end

	function self.Destroy(menuItem)
		if self.NewScreenId then
			ClearScreen(self.NewScreenId)

			self.NewScreenId = nil
		end

		if self.LockedScreenId then
			ClearScreen(self.LockedScreenId)

			self.LockedScreenId = nil
		end

		if self.CharacterFBXMediaIndex then
			_EngineFuncs[296](self.CharacterFBXMediaIndex)

			self.CharacterFBXMediaIndex = nil
		end

		self.IsCharacterInit = false
		self.IsVisibleInTPS = nil
	end

	function self.UpdateState(menuItem, dt, strategyParams)
		if self.CharacterFBXMediaIndex then
			if not self.IsCharacterInit then
				if self.TeamMediaMeshParam and _CScript.S0799059880683425319530680234985703984251(self.CharacterFBXMediaIndex) then
					if menuItem.IsSelected then
						_CScript.S0863045077501208287361270234985703984251(self.CharacterFBXMediaIndex, 5, this.PmapMultiplySelected)
						_CScript.S0863045077501208287361270234985703984251(self.CharacterFBXMediaIndex, 4, this.AlbedoMultiplySelected)
					else
						_CScript.S0863045077501208287361270234985703984251(self.CharacterFBXMediaIndex, 5, this.PmapMultiplyUnselected)
						_CScript.S0863045077501208287361270234985703984251(self.CharacterFBXMediaIndex, 4, this.AlbedoMultiplyUnselected)
					end

					self.HelmetAnchorBoneIndex = self.HelmetAnchorBoneIndex or _EngineFuncs[272](self.CharacterFBXMediaIndex, "BB_M_Head")
					self.CharacterHipsBoneIndex = self.CharacterHipsBoneIndex or _EngineFuncs[272](self.CharacterFBXMediaIndex, "BB_M_Hips")

					_FFILocalFuncs[91](self.CharacterFBXMediaIndex)
					self.SetIsVisibleInTPS(strategyParams.IsGrabbed)

					local headMasterBoneIndex = _EngineFuncs[272](self.CharacterFBXMediaIndex, "MASTER_HEAD")

					if headMasterBoneIndex then
						_FFILocalFuncs[103](self.CharacterFBXMediaIndex, headMasterBoneIndex, true, true)
					end

					if not self.BoneIndexByName then
						local characterSceneMediaIndex = self.CharacterFBXMediaIndex
						local boneIndexByName = {}

						for objectIndex = 0, _CScript.S08081604352425379654006602349857039842514(characterSceneMediaIndex) - 1 do
							local objectName = _EngineFuncs[271](characterSceneMediaIndex, objectIndex)
							boneIndexByName[objectName] = objectIndex
						end

						self.BoneIndexByName = boneIndexByName
					end

					if not self.BonesIndirection then
						self.ComputeBonesIndirection(strategyParams.PlayerSceneMediaIndex)
					end

					if this.SkinID then
						_EngineFuncs[356](MAN_FX, "ApplySkinID", self.CharacterFBXMediaIndex, this.SkinID)
					end

					self.IsCharacterInit = true
				end
			else
				self.SetIsVisibleInTPS(strategyParams.IsGrabbed)
				self.UpdateValidationSequence(dt)
			end
		end
	end

	function self.UpdateMatrix(menuItem, parentMatrix)
		if self.IsCharacterInit then
			_EngineFuncs[286](self.CharacterFBXMediaIndex, parentMatrix * this.CharacterScale * self.ValidationSequenceScale)

			if menuItem.IsUsed then
				AddFBXToScene(self.CharacterFBXMediaIndex)

				if not IsOutlineAddedThisFrame then
					Super_AddFBXToScene_Outlined(self.CharacterFBXMediaIndex, Vector4(1, 1, 1, 0) * 0.5, nil, nil, nil, 30)
				end
			else
				AddFBXToScene(self.CharacterFBXMediaIndex)
			end

			if self.LockedScreenId and (menuItem.IsLocked or IsPlayingShopSequence(self.LockedScreenId)) then
				local lockedScreen = GetScreen(self.LockedScreenId)

				if not lockedScreen.IsLoading then
					_EngineFuncs[286](lockedScreen.MeshMediaIndex, lockedScreen.LocalMatrix * parentMatrix * (lockedScreen.AnimScale or 1))
					AddFBXToScene(lockedScreen.MeshMediaIndex)
					AddFBXToScene_UI_Transparency(lockedScreen.MeshMediaIndex, 1, nil, nil, nil, lockedScreen.PlaneObjectIndex)
				end
			end

			if self.NewScreenId and self.IsNew then
				local newScreen = GetScreen(self.NewScreenId)

				if not newScreen.IsLoading then
					_EngineFuncs[286](newScreen.MeshMediaIndex, newScreen.LocalMatrix * parentMatrix)
					AddFBXToScene_UI_Transparency(newScreen.MeshMediaIndex, 1)
				end
			end
		end
	end

	function self.UpdateRender()
		if self.LockedScreenId then
			local lockedScreen = GetScreen(self.LockedScreenId)

			if lockedScreen.IsRenderDirty and not lockedScreen.IsLoading then
				DRW_LockedScreenCustom(self.LockedScreenId, self.ShopInfo)

				lockedScreen.IsRenderDirty = nil
			end
		end
	end

	function self.Select(menuItem, fromInit)
		if self.IsCharacterInit and self.CharacterFBXMediaIndex then
			_CScript.S0863045077501208287361270234985703984251(self.CharacterFBXMediaIndex, 5, this.PmapMultiplySelected)
			_CScript.S0863045077501208287361270234985703984251(self.CharacterFBXMediaIndex, 4, this.AlbedoMultiplySelected)
		end
	end

	function self.Unselect(menuItem)
		if self.IsCharacterInit and self.CharacterFBXMediaIndex then
			_CScript.S0863045077501208287361270234985703984251(self.CharacterFBXMediaIndex, 5, this.PmapMultiplyUnselected)
			_CScript.S0863045077501208287361270234985703984251(self.CharacterFBXMediaIndex, 4, this.AlbedoMultiplyUnselected)
		end
	end

	function self.IsReady()
		return self.IsCharacterInit
	end

	function self.ComputeBonesIndirection(playerSceneMediaIndex)
		if playerSceneMediaIndex and self.BoneIndexByName then
			local boneIndexByName = self.BoneIndexByName
			local bonesIndirection = {}

			for objectIndex = 0, _CScript.S08081604352425379654006602349857039842514(playerSceneMediaIndex) - 1 do
				local objectName = _EngineFuncs[271](playerSceneMediaIndex, objectIndex)
				local boneIndex = boneIndexByName[objectName] or -1

				table.insert(bonesIndirection, boneIndex)
			end

			self.BonesIndirection = bonesIndirection
		else
			self.BonesIndirection = nil
		end
	end

	function self.UpdateBones(playerSceneMediaIndex)
		if self.IsCharacterInit and playerSceneMediaIndex and self.CharacterFBXMediaIndex and self.CharacterHipsBoneIndex and self.BonesIndirection then
			_FFILocalFuncs[223](playerSceneMediaIndex, self.CharacterFBXMediaIndex, self.BonesIndirection)
			_CScript.S0856056368962943671936970234985703984251(self.CharacterFBXMediaIndex, self.CharacterHipsBoneIndex, _FFILocalFuncs[151](Vector4(0, 85, -5)))
		end
	end

	function self.SetIsVisibleInTPS(isVisibleInTPS)
		if isVisibleInTPS ~= self.IsVisibleInTPS then
			if isVisibleInTPS then
				_FFILocalFuncs[101](self.CharacterFBXMediaIndex, -1, 2)
			else
				_FFILocalFuncs[102](self.CharacterFBXMediaIndex, -1, 2)
			end

			self.IsVisibleInTPS = isVisibleInTPS
		end
	end

	function self.PlayValidationSequence()
		local tweenData = {
			Type = "Sequence",
			Tweens = {
				{
					Time = 0.4,
					Keys = {
						S = {
							0,
							0.3,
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
							0.3,
							0,
							{
								"EaseInOutCubic"
							}
						}
					}
				}
			}
		}
		self.ValidationSequenceTweens = NewTweenPlayer(tweenData, self, function (subject, keyValueTweenResults, fromReset)
			subject.ValidationSequenceScale = 1 + keyValueTweenResults.S
		end)

		self.ValidationSequenceTweens.Play()
	end

	function self.UpdateValidationSequence(dt)
		if self.ValidationSequenceTweens and self.ValidationSequenceTweens.Update(dt) then
			self.ValidationSequenceTweens = nil
		end
	end

	return self
end

function OnCharacterItemSelected(item)
	SetRenderScreenDirty(7, true)
	ResetBuying()

	if not this.IsSkinSelection then
		local shopInfo, isLocked, lockedScreenId = nil

		if item and item.ItemStrategy then
			shopInfo = item.ItemStrategy.ShopInfo
			isLocked = item.IsLocked
			lockedScreenId = item.ItemStrategy.LockedScreenId
		end

		SetShopInfo(shopInfo)
		SetIsLocked(isLocked)
		SetLockedScreenId(lockedScreenId)
	end

	if this.ArmoryLuaIndex and this.OnSelectCallbackFunctionName then
		local selectedCharacterMeshID = item and item.ItemStrategy.CharacterMeshID or nil
		local selectedFamilyID = item and item.ItemStrategy.TeamMediaFamilyParam and item.ItemStrategy.TeamMediaFamilyParam.TeamMediaFamilyID or nil
		local isNew = item and item.ItemStrategy and item.ItemStrategy.IsNew

		_EngineFuncs[356](this.ArmoryLuaIndex, this.OnSelectCallbackFunctionName, selectedFamilyID, selectedCharacterMeshID, _CScript.S03770792633994897650922102349857039842514(), isNew)
	end
end

function SelectCharacterMeshID(meshID)
	for _, v in pairs(CharactersMenu.MenuItems) do
		if v.ItemStrategy and v.ItemStrategy.CharacterMeshID == meshID then
			local tmpCallback = this.OnSelectCallbackFunctionName
			this.OnSelectCallbackFunctionName = nil

			CharactersMenu.SelectItem(v)

			this.OnSelectCallbackFunctionName = tmpCallback

			break
		end
	end
end

function OnCharacterMeshSeen(meshID)
	for _, v in pairs(CharactersMenu.MenuItems) do
		if v.ItemStrategy and v.ItemStrategy.CharacterMeshID == meshID then
			v.ItemStrategy.IsNew = false
			local hasNewContent = false

			for _, v2 in pairs(CharactersMenu.MenuItems) do
				if v2.ItemStrategy and v2.ItemStrategy.IsNew then
					hasNewContent = true

					break
				end
			end

			SetHasNewContent(hasNewContent)

			break
		end
	end
end

function OnCharacterSelectedCursorChange(newCursor, oldCursor)
	SetRenderScreenDirty(7, true)
end

function OnCharacterShowingCursorChange(newCursor, oldCursor)
	return
end

function OnCharacterOpeningCursorChange(newCursor, oldCursor)
	SetRenderScreenDirty(7, true)
end

function UpdateItemsBones(playerSceneMediaIndex)
	for _, v in pairs(CharactersMenu.MenuItems) do
		if v.ItemStrategy then
			v.ItemStrategy.UpdateBones(playerSceneMediaIndex)
		end
	end
end

function ComputeItemsBonesIndirection(playerSceneMediaIndex)
	for _, v in pairs(CharactersMenu.MenuItems) do
		if v.ItemStrategy then
			v.ItemStrategy.ComputeBonesIndirection(playerSceneMediaIndex)
		end
	end
end

function PreloadAI(object)
	this = object
	this.NetworkSimple = true

	if not this.IsSkinSelection then
		SetupScreen(6, "W:256 H:256 B:4 T:0 Z:0 S:0 M:1 C:00000000 [CharacterHorizontalScreen" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID", object.HorizontalScreenTextureName, Font_ToString(FONTS.WidgetsDefault), this.HorizontalScreenAnchorOffset, this.HorizontalScreenAnchorRotation, this.HorizontalScreenAnchorInclinaison, this.HorizontalScreenWidth)
		SetupScreen(7, "W:256 H:128 B:4 T:0 Z:0 S:0 M:1 C:00000000 [CharacterVerticalScreen" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID", object.VerticalScreenTextureName, Font_ToString(FONTS.WidgetsDefault), this.VerticalScreenAnchorOffset, this.VerticalScreenAnchorRotation, this.VerticalScreenAnchorInclinaison, this.VerticalScreenWidth)
		SetupScreen(9, "W:128 H:128 B:4 T:0 Z:0 S:0 M:1 C:00000000 [CharacterArrowRightScreen" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID", this.ArrowHelperScreenTextureName, nil, this.ArrowHelperScreenAnchorOffset, -this.ArrowHelperScreenAnchorRotation, this.ArrowHelperScreenAnchorInclinaison, this.ArrowHelperScreenWidth)
		SetupScreen(8, "W:128 H:128 B:4 T:0 Z:0 S:0 M:1 C:00000000 [CharacterArrowLeftScreen" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID", this.ArrowHelperScreenTextureName, nil, Vector4(-this.ArrowHelperScreenAnchorOffset.x, this.ArrowHelperScreenAnchorOffset.y, this.ArrowHelperScreenAnchorOffset.z), this.ArrowHelperScreenAnchorRotation, this.ArrowHelperScreenAnchorInclinaison, this.ArrowHelperScreenWidth)
	end

	return MediasToPreload
end

function InitAI(object)
	this = object
	this.NetworkSimple = true

	LIB_Init()

	this.CharacterScale = 0.09
	this.PmapMultiplyUnselected = _FFILocalFuncs[203]() * 0.25
	this.PmapMultiplySelected = _FFILocalFuncs[203]() * 1.2
	this.AlbedoMultiplyUnselected = _FFILocalFuncs[203]() * 0.25
	this.AlbedoMultiplySelected = _FFILocalFuncs[203]() * 1.2
	this.CharacterAnchorOffset = this.CharacterAnchorOffset or Vector4()
	this.IsOpeningForbidden = this.IsOpeningForbidden
	this.AnchorRotation = this.AnchorRotation or 0
	CurrentDT = 0
	AnchorBoneIndex = _EngineFuncs[272](this.SceneMediaIndex, "ObjSnapPoint")
	IsUsed = false
	IsLocked = false
	IsNew = false
	HasNewContent = false
	HandSide = nil

	SetRenderScreenDirty(7, true)
	SetRenderScreenDirty(6, true)
	SetRenderScreenDirty(2, true)

	AnchorTransfoMatrix = _FFILocalFuncs[125](Vector4(0, 0, -this.AnchorRotation))
	CharactersMenu = NewMenu(this.CharactersMenuData)
	CharactersMenu.OnItemSelected = OnCharacterItemSelected
	CharactersMenu.OnSelectedCursorChange = OnCharacterSelectedCursorChange
	CharactersMenu.OnShowingCursorChange = OnCharacterShowingCursorChange
	CharactersMenu.OnOpeningCursorChange = OnCharacterOpeningCursorChange
	AttributeDisplayBases = _EngineFuncs[357](MAN_DATABASES, "GetCommonElement", "CharacterFamilies", "AttributeDisplayBases") or {}
	local hasNewContent = false

	if object.TeamMediaFamilyID then
		TeamMediaFamilyParam = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterFamilies", object.TeamMediaFamilyID)
		TeamMediaFamilyParam.TeamMediaFamilyID = object.TeamMediaFamilyID
		local unlockedCharacterMeshes, lockedCharacterMeshes, unseenRewards = _EngineFuncs[357](MAN_PROGRESSION, "GetUnlockedRewards", "CharacterMeshes")
		unlockedCharacterMeshes = _EngineFuncs[357](MAN_DATABASES, "GetFilteredDbElementIDs", "CharacterMeshes", unlockedCharacterMeshes, {
			TeamMediaFamilyID = {
				Val = object.TeamMediaFamilyID
			}
		}, {
			["ShopInfo/CannotBeLooted"] = {
				Val = true
			},
			["ShopInfo/Drop"] = {
				Op = "~="
			}
		})
		lockedCharacterMeshes = _EngineFuncs[357](MAN_DATABASES, "GetFilteredDbElementIDs", "CharacterMeshes", lockedCharacterMeshes, {
			TeamMediaFamilyID = {
				Val = object.TeamMediaFamilyID
			}
		}, {
			["ShopInfo/CannotBeLooted"] = {
				Val = true
			},
			["ShopInfo/Drop"] = {
				Op = "~="
			}
		})

		for _, v in pairs(unlockedCharacterMeshes) do
			local meshDbElement = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", v)
			local isNew = table.contains(unseenRewards, v)
			local itemStrategy = NewItemCharacter(v, meshDbElement, TeamMediaFamilyParam, isNew)

			CharactersMenu.AddItem(itemStrategy, v)

			if isNew then
				hasNewContent = true
			end
		end

		for _, v in pairs(lockedCharacterMeshes) do
			local meshDbElement = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", v)
			local itemStrategy = NewItemCharacter(v, meshDbElement, TeamMediaFamilyParam)
			local item = CharactersMenu.AddItem(itemStrategy, v)

			item.SetIsLocked(true)
		end
	elseif object.DefaultCharacterMeshID then
		local teamMediaMeshParam = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", object.DefaultCharacterMeshID)
		local itemStrategy = object.DefaultCharacterMeshID and NewItemCharacter(object.DefaultCharacterMeshID, teamMediaMeshParam, nil, object.DefaultCharacterMeshID) or nil

		CharactersMenu.AddItem(itemStrategy, object.DefaultCharacterMeshID)
	end

	LocalCharacterAnchorMatrix = Matrix()
	LocalCharacterAnchorMatrix.T = this.CharacterAnchorOffset
	SourcePreviousPlayerLua = nil
	SourcePlayerLua = nil
	SourceSceneMediaIndex = nil

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](180, "UpdateDisplayAI")
	_EngineFuncs[377](264, "OnLanguageChange")
	_EngineFuncs[377](292, "OnRewardUnlocked")

	if not this.IsSkinSelection then
		SetUseRingExtended(this.AnchorRotation)
	end

	if this.IsSkinSelection then
		SetShopInfo(_EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Skins", this.SkinID, "ShopInfo"))
	end

	SetIsNew(this.IsNew)
	SetHasNewContent(hasNewContent and not this.IsOpeningForbidden)
	SetIsLocked(this.IsLocked)
	SetIsHandleVisible(false)
	CharactersMenu.SelectDefaultItem(this.DefaultCharacterMeshID)
	CharactersMenu.SetShowIntention(true)

	if not this.IsOpeningForbidden and INPUT_IsCursorMode() then
		SetScreenElementButton(8, "ArrowLeft", Vector2(), Vector2(1, 1), nil, Vector4(0.05, 0.05, 0.05, 0.05), 0.05)
		SetScreenElementButton(9, "ArrowRight", Vector2(), Vector2(1, 1), nil, Vector4(0.05, 0.05, 0.05, 0.05), 0.05)
	end

	_EngineFuncs[377](7, "PreloadStrings", bit.bor(2147483648.0, 1))
	_EngineFuncs[377](7, "RenderScreens", 1)
	OnLuaEnd(function ()
		if PreloadedHighResCharacterFBXMediaIndex then
			_EngineFuncs[296](PreloadedHighResCharacterFBXMediaIndex)

			PreloadedHighResCharacterFBXMediaIndex = nil
			PreloadedHighResCharacterMeshID = nil
		end

		CharactersMenu.Destroy()

		if SourcePlayerLua then
			_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", SourcePlayerLua, "OnLocalPlayerDestroy")

			SourcePreviousPlayerLua = nil
			SourcePlayerLua = nil
			SourceSceneMediaIndex = nil
		end
	end)
end

function SetIsNew(isNew)
	IsNew = isNew
end

function SetHasNewContent(hasNewContent)
	if HasNewContent ~= hasNewContent then
		if hasNewContent then
			SetupScreen(10, this.NewContentTextureName, nil, nil, this.NewContentAnchorOffset, this.NewContentAnchorRotation, this.NewContentAnchorInclinaison, this.NewContentWidth, 0.03)
		end

		HasNewContent = hasNewContent
	end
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

function OnLanguageChange()
	LOC_CleanCache()

	DirtyCounter = 5
end

function PreloadStrings()
	local horizontalScreen = GetScreen(6)

	if horizontalScreen then
		local backupFont = _CScript.S017905355350214736570639023498570398425146()

		_FFILocalFuncs[16](horizontalScreen.FontMediaIndex)
		_CScript.S019505629981053456114327023498570398425146(LOC("CHARACTER_SPEC_SPEED"))
		_CScript.S019505629981053456114327023498570398425146(LOC("CHARACTER_SPEC_HEALTH"))
		_CScript.S019505629981053456114327023498570398425146("0123456789%★☆")
		_FFILocalFuncs[16](backupFont)
	end

	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "PreloadStrings")
end

function RenderScreens()
	if DirtyCounter then
		DirtyCounter = DirtyCounter - 1

		if DirtyCounter <= 0 then
			DirtyCounter = nil
		end

		SetRenderScreenDirty(6, true)
		SetRenderScreenDirty(7, true)
		SetRenderScreenDirty(1, true)
	end

	if IsARenderScreenDirty() then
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

		local verticalScreen = GetScreen(7)

		if verticalScreen and verticalScreen.IsRenderDirty then
			_FFILocalFuncs[178](verticalScreen.CanvasMediaIndex)
			_FFILocalFuncs[200](true, true, Vector4())
			_FFILocalFuncs[195]()
			_CScript.S020404203148888902198902023498570398425146325()
			_CScript.S089301670716120038480552023498570398(0, Vector4(78, 191, 171, 255) / 255)
			_CScript.S0891183274272391766701500234985703984(0, verticalScreen.TextureMediaIndex)
			_CScript.S01181055763692645060762502349857(CoordScreenToAbsolute(7, Vector4(0, 0, 1, 1)), ImageShader)

			if CharactersMenu.SelectedItem and CharactersMenu.SelectedItem.ItemStrategy then
				_FFILocalFuncs[16](verticalScreen.FontMediaIndex)

				local familyName = LOC(CharactersMenu.SelectedItem.ItemStrategy.TeamMediaFamilyParam.NameLocID)

				DRW_TextOutlined(CoordScreenToAbsolute(7, Vector4(0.95, 0.35 + CharactersMenu.OpeningCursor * 0.15)), Vector4(78, 191, 171, 255) / 255, familyName, 0.2, 1, nil, nil, nil, 150)

				if CharactersMenu.OpeningCursor > 0 and CharactersMenu.SelectedItem.ItemStrategy.TeamMediaMeshParam then
					local teamMediaMeshParam = CharactersMenu.SelectedItem.ItemStrategy.TeamMediaMeshParam
					local meshName = LOC(teamMediaMeshParam.NameLocID)
					local fontScale = 0.15 * CharactersMenu.OpeningCursor

					if CharactersMenu.SelectedCursor and CharactersMenu.SelectedCursor < 1 then
						fontScale = fontScale * EaseOutBack(CharactersMenu.SelectedCursor, 0.1, 1, 1, 2)
					end

					local qualityLvl = teamMediaMeshParam.ShopInfo and teamMediaMeshParam.ShopInfo.QualityLvl

					DRW_TextOutlined(CoordScreenToAbsolute(7, Vector4(0.95, 0.35)), QUALITY_LEVEL_GetColor(qualityLvl), meshName, fontScale, 1)
				end
			end

			_CScript.S02071769971596940578820602349857039842514()
			_FFILocalFuncs[178]()

			verticalScreen.IsRenderDirty = nil
		end

		local horizontalScreen = GetScreen(6)

		if horizontalScreen and horizontalScreen.IsRenderDirty then
			_FFILocalFuncs[178](horizontalScreen.CanvasMediaIndex)
			_FFILocalFuncs[200](true, true, Vector4())
			_FFILocalFuncs[195]()
			_CScript.S020404203148888902198902023498570398425146325()

			if horizontalScreen.TextureMediaIndex then
				_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
				_CScript.S0891183274272391766701500234985703984(0, horizontalScreen.TextureMediaIndex)
				_CScript.S01181055763692645060762502349857(CoordScreenToAbsolute(6, Vector4(0, 0, 1, 1)), ImageShader)
			end

			if TeamMediaFamilyParam and TeamMediaFamilyParam.CharacterAttributes then
				_FFILocalFuncs[16](horizontalScreen.FontMediaIndex)

				local speedLabel = LOC("CHARACTER_SPEC_SPEED")
				local healthLabel = LOC("CHARACTER_SPEC_HEALTH")
				local staminaLabel = LOC("ARMORY_STAT_Stamina")
				local speedtxt = speedLabel .. " " .. math.floor(100 * TeamMediaFamilyParam.CharacterAttributes.MaxBodySpeedBooster / AttributeDisplayBases.Speed) .. "%"
				local healthtxt = healthLabel .. " " .. math.floor(100 * TeamMediaFamilyParam.CharacterAttributes.PlayerMaxOxygen / AttributeDisplayBases.Health) .. "%"
				local stamina = math.floor(100 * TeamMediaFamilyParam.CharacterAttributes.PlayerBoostTime / (TeamMediaFamilyParam.CharacterAttributes.PlayerBoostTime + TeamMediaFamilyParam.CharacterAttributes.PlayerBoostCooldown)) + AttributeDisplayBases.Stamina
				local staminaModulo = stamina % 5
				stamina = staminaModulo < 2.5 and stamina - staminaModulo or stamina + 5 - staminaModulo
				local staminatxt = staminaLabel .. " " .. stamina .. "%"

				DRW_TextOutlined(CoordScreenToAbsolute(6, Vector4(0.95, 0.36)), Vector4(1, 1, 1, 1), speedtxt, 0.16, 1)
				DRW_TextOutlined(CoordScreenToAbsolute(6, Vector4(0.95, 0.26)), Vector4(1, 1, 1, 1), healthtxt, 0.16, 1)
				DRW_TextOutlined(CoordScreenToAbsolute(6, Vector4(0.95, 0.16)), Vector4(1, 1, 1, 1), staminatxt, 0.16, 1)
				DRW_TextOutlined(CoordScreenToAbsolute(6, Vector4(0.75, 0.038)), Vector4(0.3, 0.3, 0.3, 1), LOC("ARMORY_Difficulty"), 0.16, 1)

				local starString = "☆☆☆"

				if TeamMediaFamilyParam.CharacterDifficulty == 1 then
					starString = "★☆☆"
				elseif TeamMediaFamilyParam.CharacterDifficulty == 2 then
					starString = "★★☆"
				elseif TeamMediaFamilyParam.CharacterDifficulty == 3 then
					starString = "★★★"
				end

				DRW_TextOutlined(CoordScreenToAbsolute(6, Vector4(0.95, 0.035)), Vector4(255, 223, 9, 255) / 255, starString, 0.2, 1)
			end

			_CScript.S02071769971596940578820602349857039842514()
			_FFILocalFuncs[178]()

			horizontalScreen.IsRenderDirty = nil
		end

		local arrowLeftScreen = GetScreen(8)

		if arrowLeftScreen and arrowLeftScreen.IsRenderDirty then
			_FFILocalFuncs[178](arrowLeftScreen.CanvasMediaIndex)
			_FFILocalFuncs[200](true, true, Vector4())
			_FFILocalFuncs[195]()
			_CScript.S020404203148888902198902023498570398425146325()
			DRW_ScreenElements(arrowLeftScreen)

			if arrowLeftScreen.TextureMediaIndex then
				_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
				_CScript.S0891183274272391766701500234985703984(0, arrowLeftScreen.TextureMediaIndex)

				local orientedArrowMatrix = Matrix()
				orientedArrowMatrix = _FFILocalFuncs[153](orientedArrowMatrix, "K", math.pi)
				orientedArrowMatrix.I = orientedArrowMatrix.I * arrowLeftScreen.TextureSize.x * 0.5
				orientedArrowMatrix.J = orientedArrowMatrix.J * arrowLeftScreen.TextureSize.y * 0.5
				orientedArrowMatrix.T = CoordScreenToAbsolute(8, Vector4(0.5, 0.5))

				_CScript.S011912027277264899300866023498570398(orientedArrowMatrix, ImageShader)
			end

			_CScript.S02071769971596940578820602349857039842514()
			_FFILocalFuncs[178]()

			arrowLeftScreen.IsRenderDirty = nil
		end

		local arrowRightScreen = GetScreen(9)

		if arrowRightScreen and arrowRightScreen.IsRenderDirty then
			_FFILocalFuncs[178](arrowRightScreen.CanvasMediaIndex)
			_FFILocalFuncs[200](true, true, Vector4())
			_FFILocalFuncs[195]()
			_CScript.S020404203148888902198902023498570398425146325()
			DRW_ScreenElements(arrowRightScreen)

			if arrowRightScreen.TextureMediaIndex then
				_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
				_CScript.S0891183274272391766701500234985703984(0, arrowRightScreen.TextureMediaIndex)
				_CScript.S01181055763692645060762502349857(CoordScreenToAbsolute(8, Vector4(0, 0, 1, 1)), ImageShader)
			end

			_CScript.S02071769971596940578820602349857039842514()
			_FFILocalFuncs[178]()

			arrowRightScreen.IsRenderDirty = nil
		end

		for _, v in pairs(CharactersMenu.MenuItems) do
			if v.ItemStrategy then
				v.ItemStrategy.UpdateRender()
			end
		end

		_FFILocalFuncs[16](backupFont)
	end
end

function CanChangeMesh()
	return not this.IsOpeningForbidden and #CharactersMenu.MenuItems > 1
end

function OnHiddenByWidget(isHidden)
	IsHidden = isHidden
end

Super_AddFBXToScene_Outlined = AddFBXToScene_Outlined
Super_AddFBXToScene_ForceField = AddFBXToScene_ForceField

function AddFBXToScene_Outlined(fbx, color, Thickness, ColorHiden, ColorEffect, bias)
	if CharactersMenu.SelectedItem and CharactersMenu.SelectedItem.ItemStrategy and CharactersMenu.SelectedItem.IsReady() then
		Super_AddFBXToScene_Outlined(CharactersMenu.SelectedItem.ItemStrategy.CharacterFBXMediaIndex, color, Thickness, ColorHiden, ColorEffect, bias)
	end

	IsOutlineAddedThisFrame = true
end

function AddFBXToScene_ForceField(fbx, Grow, Tiling, Speed, MainColor, ArcColor, Position)
	if CharactersMenu.SelectedItem and CharactersMenu.SelectedItem.ItemStrategy and CharactersMenu.SelectedItem.IsReady() then
		Super_AddFBXToScene_ForceField(CharactersMenu.SelectedItem.ItemStrategy.CharacterFBXMediaIndex, Grow, Tiling, Speed, MainColor, ArcColor, Position)
	end
end

function GetTeamMediaMeshID()
	return this.TeamMediaMeshID
end

function GetTeamMediaFamilyID()
	return this.TeamMediaFamilyID
end

function OnLocalPlayerDestroy()
	SourcePreviousPlayerLua = SourcePlayerLua
	SourcePlayerLua = nil
	SourceSceneMediaIndex = nil
end

function TrySetupFromLocalPlayer()
	if not SourcePlayerLua then
		local playerLua = _EngineFuncs[352](this.World, 44)

		if playerLua and playerLua ~= SourcePreviousPlayerLua then
			SourcePlayerLua = playerLua
			SourceSceneMediaIndex = LUA_GetSceneMediaIndex(playerLua)

			ComputeItemsBonesIndirection(SourceSceneMediaIndex)
			_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", playerLua, "OnLocalPlayerDestroy")
		end
	end
end

function UpdateAI()
	LIB_Update()

	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	if not GetIsGrabbed() and not IsPlayingShopSequence() then
		CharactersMenu.SetOpenIntention(false)
	end

	CharactersMenu.UpdateMenuState(CurrentDT, HandSide, {
		IsGrabbed = GetIsGrabbed(),
		PlayerSceneMediaIndex = SourceSceneMediaIndex
	})
	UpdateScreens()
	UpdateTriggerInput(OnTriggerValidate, OnTriggerShop, CurrentDT)
	UpdateTriggerPos(CurrentTriggerPos, "AddTrigger")
	UpdateGrabbedPulse()
	UpdateGrabbedTransitionCursor(CurrentDT)
	UpdateShopSequence(CurrentDT)
	UpdateForceField(CurrentDT)

	if not SourceSceneMediaIndex then
		_CScript.S06021366987231127570825502349857039842514632(this.MotionID, Vector4())
		_CScript.S058202966575216521117465023498570398425146325(this.MotionID, Vector4())
		TrySetupFromLocalPlayer()
	end

	UpdatePreload()
end

function OnTriggerValidate(handSide, screenButton)
	if IsJustGrabbed or not CharactersMenu.SelectedItem then
		return
	end

	if not screenButton or screenButton.Name == "Default" then
		if this.ArmoryLuaIndex and this.OnValidateCallbackFunctionName then
			local selectedCharacterMeshID = CharactersMenu.SelectedItem and CharactersMenu.SelectedItem.ItemValue or nil

			_EngineFuncs[356](this.ArmoryLuaIndex, this.OnValidateCallbackFunctionName, selectedCharacterMeshID, this.SkinID, _CScript.S03770792633994897650922102349857039842514())
		end

		if CharactersMenu.SelectedItem.ItemStrategy then
			CharactersMenu.SelectedItem.ItemStrategy.PlayValidationSequence()
			PlayForceField()
		end
	elseif screenButton.Name == "ArrowLeft" then
		CharactersMenu.TryNavigateToLeft()
	elseif screenButton.Name == "ArrowRight" then
		CharactersMenu.TryNavigateToRight()
	end
end

function OnTriggerShop(handSide)
	if this.IsSkinSelection then
		BuyItem("Skins", this.SkinID)
	elseif CharactersMenu.SelectedItem and CharactersMenu.SelectedItem.ItemValue then
		BuyItem("CharacterMeshes", CharactersMenu.SelectedItem.ItemValue)
	end
end

function OnRewardUnlocked(rewardType, rewardID)
	if this.IsSkinSelection then
		-- Nothing
	elseif rewardType == "CharacterMeshes" then
		for k, v in pairs(CharactersMenu.MenuItems) do
			if v.ItemValue == rewardID then
				v.SetIsLocked(false)

				break
			end
		end

		if CharactersMenu.SelectedItem.ItemValue == rewardID then
			SetIsLocked(false)
		end
	end
end

function UpdatePostMotion()
	_EngineFuncs[286](this.SceneMediaIndex)

	if not IsHidden then
		local tabletMatrix = AnchorTransfoMatrix * _EngineFuncs[285](this.SceneMediaIndex, AnchorBoneIndex)
		local grabbedTransitionCursor = GetGrabbedTransitionCursor()

		CharactersMenu.UpdateMenuMatrix(LocalCharacterAnchorMatrix * tabletMatrix * math.max(CharactersMenu.ShowingCursor, 0.01))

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

		if grabbedTransitionCursor > 0 and CanChangeMesh() then
			local grabbedPulseCursor = GetGrabbedPulseCursor()
			local arrowScale = INPUT_IsCursorMode() and 1 or math.max(grabbedTransitionCursor, 0.01) * (1 - grabbedPulseCursor * 0.2)
			local arrowLeftScreen = GetScreen(8)

			_EngineFuncs[286](arrowLeftScreen.MeshMediaIndex, arrowLeftScreen.LocalMatrix * tabletMatrix * arrowScale)
			AddFBXToScene_UI_Transparency(arrowLeftScreen.MeshMediaIndex, 0.5)

			local arrowRightScreen = GetScreen(9)

			_EngineFuncs[286](arrowRightScreen.MeshMediaIndex, arrowRightScreen.LocalMatrix * tabletMatrix * arrowScale)
			AddFBXToScene_UI_Transparency(arrowRightScreen.MeshMediaIndex, 0.5)
		end

		local horizontalScreen = GetScreen(6)

		if horizontalScreen then
			_EngineFuncs[286](horizontalScreen.MeshMediaIndex, horizontalScreen.LocalMatrix * tabletMatrix)
			AddFBXToScene_UI_Transparency(horizontalScreen.MeshMediaIndex, 1)
		end

		local verticalScreen = GetScreen(7)

		if verticalScreen then
			_EngineFuncs[286](verticalScreen.MeshMediaIndex, verticalScreen.LocalMatrix * tabletMatrix)
			AddFBXToScene_UI_Transparency(verticalScreen.MeshMediaIndex, 1)
		end

		local screenNew = GetScreen(3)

		if screenNew and IsNew and CharactersMenu.ShowingCursor > 0.01 then
			local pulse = 1 + math.sin(math.pi * 2 * _CScript.S09231836102136961342571202349857039() * 0.001) * 0.1

			_EngineFuncs[286](screenNew.MeshMediaIndex, screenNew.LocalMatrix * tabletMatrix * CharactersMenu.ShowingCursor * pulse)
			AddFBXToScene_UI_Transparency(screenNew.MeshMediaIndex, 1)
		end

		local screenNewContent = GetScreen(10)

		if screenNewContent and HasNewContent and not screenNewContent.IsLoading and CharactersMenu.ShowingCursor > 0.01 and grabbedTransitionCursor < 1 then
			local pulse = 1 + math.sin(math.pi * 2 * _CScript.S09231836102136961342571202349857039() * 0.001) * 0.1

			_EngineFuncs[286](screenNewContent.MeshMediaIndex, screenNewContent.LocalMatrix * tabletMatrix * CharactersMenu.ShowingCursor * pulse)
			AddFBXToScene_UI_Transparency(screenNewContent.MeshMediaIndex, math.max(1 - grabbedTransitionCursor * 2, 0))
		end

		local screenLocked = GetScreen(2)

		if screenLocked and (IsLocked or IsPlayingShopSequence()) and CharactersMenu.ShowingCursor > 0.01 then
			_EngineFuncs[286](screenLocked.MeshMediaIndex, screenLocked.LocalMatrix * tabletMatrix * CharactersMenu.ShowingCursor * (screenLocked.AnimScale or 1))
			AddFBXToScene(screenLocked.MeshMediaIndex)
		end

		local screenUsed = GetScreen(5)

		if screenUsed and IsUsed and CharactersMenu.ShowingCursor > 0.01 and screenUsed.MeshMediaIndex and not screenUsed.IsLoading then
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

function UpdateDisplayAI()
	if not IsHidden then
		UpdateItemsBones(SourceSceneMediaIndex)
	end
end

function UpdatePreload()
	if this.IsSkinSelection then
		return
	end

	local shouldPreload = GetIsGrabbed()

	if not shouldPreload and not IsHidden then
		local matrix = _EngineFuncs[285](this.SceneMediaIndex, this.Object)
		local scale = _FFILocalFuncs[119](matrix).z
		shouldPreload = scale >= 0.9 and CharactersMenu.ShowingCursor >= 1
	end

	if shouldPreload then
		local selectedItem = CharactersMenu.SelectedItem and CharactersMenu.SelectedItem.ItemStrategy or nil

		if PreloadedHighResCharacterFBXMediaIndex and (selectedItem and selectedItem.CharacterMeshID ~= PreloadedHighResCharacterMeshID or not selectedItem) then
			_EngineFuncs[296](PreloadedHighResCharacterFBXMediaIndex)

			PreloadedHighResCharacterFBXMediaIndex = nil
			PreloadedHighResCharacterMeshID = nil
		end

		if not PreloadedHighResCharacterFBXMediaIndex and selectedItem and selectedItem.TeamMediaMeshParam and selectedItem.TeamMediaMeshParam.CharacterFBX then
			PreloadedHighResCharacterFBXMediaIndex = _CScript.S04260337395015127791801002349857(selectedItem.TeamMediaMeshParam.CharacterFBX .. "[CharactertabletPreload" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")
			PreloadedHighResCharacterMeshID = selectedItem.CharacterMeshID
		end
	elseif PreloadedHighResCharacterFBXMediaIndex then
		_EngineFuncs[296](PreloadedHighResCharacterFBXMediaIndex)

		PreloadedHighResCharacterFBXMediaIndex = nil
		PreloadedHighResCharacterMeshID = nil
	end
end

function OnHandContact(hand)
	return
end

function OnHandGrabbed(hand, _, _, playerID, tryingtograb, trigpos)
	HandSide = hand
	CurrentTriggerPos = trigpos
end

function OnHandJustGrab(hand, lua)
	HandSide = hand

	SetIsGrabbed(true, hand)
	SetIsHandleVisible(true)
	SetRenderScreenDirty(1, true)
	SetRenderScreenDirty(8, true)
	SetRenderScreenDirty(9, true)
	PlayForceField()

	if CanChangeMesh() then
		CharactersMenu.SetOpenIntention(true)
	end

	UpdatePreload()
end

function OnHandUngrab(hand, constraint, motionHand)
	LastGrabbedDuration = GetIsGrabbedDuration()
	HandSide = nil

	SetIsGrabbed(false)
	SetIsHandleVisible(false)

	CurrentTriggerPos = nil

	UpdatePreload()
end

function GetNewCharacterMeshIDs()
	local characterMeshIDs = {}

	for _, v in pairs(CharactersMenu.MenuItems) do
		if v.ItemStrategy and v.ItemStrategy.IsNew then
			table.insert(characterMeshIDs, v.ItemValue)
		end
	end

	return characterMeshIDs
end

function SetIsUsed(isUsed, characterMeshId)
	if IsUsed ~= isUsed then
		IsUsed = isUsed

		SetItemUsed(isUsed)
	end

	if isUsed and this.IsSkinSelection then
		characterMeshId = this.DefaultCharacterMeshID
	end

	local usedItem = nil

	if characterMeshId then
		for _, v in pairs(CharactersMenu.MenuItems) do
			if v.ItemValue == characterMeshId then
				usedItem = v

				break
			end
		end
	end

	CharactersMenu.SetUsedItem(usedItem)
end
