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

dofile(".\\LUA\\AI\\LIB_WIDGET.LUA")
dofile(".\\LUA\\AI\\LIB_QUALITY_LEVEL.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local MAN_STAT = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_STAT.LUA")
local MAN_MEDAL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MEDAL.LUA")
local PlayerLua, CurrentPanelInstance, HelperSlotsReferentialMatrix, HelperSlotsReferentialOffset = nil

function LIB_ARMORY_Preload()
	WIDGET_PreloadWidget(WID_Armory.RightUpSlotHelperWidgetData)
	WIDGET_PreloadWidget(WID_Armory.LeftUpSlotHelperWidgetData)
	WIDGET_PreloadWidget(WID_Armory.CharacterSelectedWidgetData)
	WIDGET_PreloadWidget(WID_Armory.MirrorStatsWidgetData)
	WIDGET_PreloadWidget(WID_Armory.HomePanelWidgetData)
end

LIB_AddToPreload(LIB_ARMORY_Preload)

function LIB_ARMORY_Init()
	OnLuaEnd(function ()
		LIB_ARMORY_End()
	end)
end

LIB_AddToInit(LIB_ARMORY_Init)

function LIB_ARMORY_Update()
	local dt = _CScript.S0920048163272665575829650234985703984() * 0.001

	LIB_ARMORY_UpdateHelperSlots(PlayerLua, HelperSlotsReferentialMatrix, dt)
	LIB_ARMORY_UpdateCharacterPanel(HelperSlotsReferentialMatrix, dt)
	LIB_ARMORY_UpdateCardIconSelectedSequence(dt)
	LIB_ARMORY_UpdateCardBackgroundSelectedSequence(dt)
	LIB_ARMORY_UpdateMirrorStats(HelperSlotsReferentialMatrix, dt)
	LIB_ARMORY_UpdateHomePanel(HelperSlotsReferentialMatrix, dt)
end

LIB_AddToUpdate(LIB_ARMORY_Update)

function LIB_ARMORY_End()
	LIB_ARMORY_DestroyHelperSlots()
	LIB_ARMORY_DestroyMirrorStats()
	LIB_ARMORY_DestroyCharacterPanel()
	LIB_ARMORY_DestroyHomePanel()
end

function LIB_ARMORY_SetParams(playerLua, currentPanelInstance, referentialOffset)
	if PlayerLua ~= playerLua then
		PlayerLua = playerLua

		LIB_ARMORY_CreateHomePanel()
		LIB_ARMORY_CreateHelperSlots()
		LIB_ARMORY_CreateMirrorStats()
		LIB_ARMORY_CreateCharacterPanel()
	end

	if currentPanelInstance then
		helperSlotsReferentialMatrix = currentPanelInstance.WidgetBinding.GlobalMatrix
	end

	CurrentPanelInstance = currentPanelInstance
	HelperSlotsReferentialMatrix = helperSlotsReferentialMatrix
	HelperSlotsReferentialOffset = referentialOffset
end

function SetWidgetRotationOffset(widgetInstance, rotation)
	local transfoMatrix = _FFILocalFuncs[125](Vector4(0, -rotation))
	widgetInstance.WidgetBinding.LocalMatrix = transfoMatrix * widgetInstance.WidgetBinding.InitLocalMatrix
	widgetInstance.WidgetBinding.LocalMatrix.T = transfoMatrix * widgetInstance.WidgetBinding.InitLocalMatrix.T
end

function LIB_ARMORY_ShowTweenCallback(subject, keyValueTweenResults)
	if keyValueTweenResults.S then
		local scale = keyValueTweenResults.S * _FFILocalFuncs[119](subject.WidgetBinding.InitLocalMatrix)

		subject.WidgetBinding.SetLocalScale(scale)
	end

	if keyValueTweenResults.R then
		local rotation = keyValueTweenResults.R

		SetWidgetRotationOffset(subject, rotation)
	end
end

function LIB_ARMORY_OnShowTweenCallback(subject, keyValueTweenResults)
	subject.WidgetBinding.LocalIsVisible = true
end

local FbxSideAngleOffset = -2.5
FbxSideAngleOffset = -math.pi
local FbxSideTransfoMatrixBySide = {
	_FFILocalFuncs[125](Vector4(0, -math.pi - FbxSideAngleOffset, 0)),
	_FFILocalFuncs[125](Vector4(0, FbxSideAngleOffset, 0))
}

function LIB_ARMORY_NewSlotHelper(slotId, sideId, widgetData)
	local self = {
		SlotId = slotId,
		SideId = sideId,
		WidgetInstance = WIDGET_FactoryWidget(widgetData),
		CurrentEquipmentLua = nil,
		SelectedEquipmentID = nil,
		IsDesiringToShow = false,
		IsDesiringToPlaySequence = nil,
		FbxWidget = nil,
		TextWidget = nil,
		DescriptionWidget = nil,
		VideoWidget = nil,
		LinkWidget = nil,
		RotationSign = sideId == 2 and 1 or -1,
		StateId = 0,
		StateTime = 0
	}
	local switchOutTweenData = {
		Time = 0.15,
		Keys = {
			S = {
				1,
				0.1,
				{
					"EaseInCubic"
				}
			},
			A = {
				1,
				0,
				{
					"EaseInCubic"
				}
			},
			R = {
				0,
				math.pi * 0.25,
				{
					"EaseInCubic"
				}
			}
		}
	}
	self.SwitchOutTween = NewTweenPlayer(switchOutTweenData, self, function (subject, keyValueTweenResults)
		local scale = keyValueTweenResults.S * _FFILocalFuncs[119](self.FbxWidget.WidgetBinding.InitLocalMatrix)

		self.FbxWidget.WidgetBinding.SetLocalScale(scale)

		local rotation = keyValueTweenResults.R * self.RotationSign

		SetWidgetRotationOffset(self.TextWidget, rotation)
		SetWidgetRotationOffset(self.DescriptionWidget, rotation)
		SetWidgetRotationOffset(self.LinkWidget, rotation)

		local alpha = keyValueTweenResults.A
		self.TextWidget.UITransparencyAlpha = alpha
		self.TextWidget.DescriptionWidget = alpha
	end)
	local switchJustGrabTweenData = {
		Time = 0.15,
		Keys = {
			S = {
				0.1,
				1,
				{
					"EaseOutCubic"
				}
			},
			A = {
				0,
				1,
				{
					"EaseOutCubic"
				}
			},
			R = {
				math.pi * 0.25,
				0,
				{
					"EaseOutCubic"
				}
			}
		}
	}
	self.SwitchJustGrabTween = NewTweenPlayer(switchJustGrabTweenData, self, function (subject, keyValueTweenResults)
		local scale = keyValueTweenResults.S * _FFILocalFuncs[119](self.FbxWidget.WidgetBinding.InitLocalMatrix)

		self.FbxWidget.WidgetBinding.SetLocalScale(scale)

		local rotation = keyValueTweenResults.R * self.RotationSign

		SetWidgetRotationOffset(self.TextWidget, rotation)
		SetWidgetRotationOffset(self.DescriptionWidget, rotation)
		SetWidgetRotationOffset(self.LinkWidget, rotation)

		local alpha = keyValueTweenResults.A
		self.TextWidget.UITransparencyAlpha = alpha
		self.DescriptionWidget.UITransparencyAlpha = alpha
	end)
	local switchGrabbedTweenData = {
		Time = 1,
		Loop = true,
		Keys = {
			A = {
				1,
				1,
				{
					"EaseSinusoid",
					0.75,
					0.5
				}
			}
		}
	}
	self.SwitchGrabbedTween = NewTweenPlayer(switchGrabbedTweenData, self, function (subject, keyValueTweenResults)
		local alpha = keyValueTweenResults.A
		self.TextWidget.UITransparencyAlpha = alpha
	end)
	self.SwitchJustUngrabTween = NewTweenPlayer({
		Time = 0.1
	})
	local switchJustSlottedTweenData = {
		Time = 0.75,
		Keys = {
			S = {
				0.1,
				1,
				{
					"EaseOutElastic",
					3
				}
			}
		}
	}
	self.SwitchJustSlottedTween = NewTweenPlayer(switchJustSlottedTweenData, self, function (subject, keyValueTweenResults)
		local scale = keyValueTweenResults.S * _FFILocalFuncs[119](self.FbxWidget.WidgetBinding.InitLocalMatrix)

		self.FbxWidget.WidgetBinding.SetLocalScale(scale)
	end)
	local showingTweenData = {
		Time = 0.15,
		Keys = {
			S = {
				0.1,
				1,
				{
					"EaseOutCubic"
				}
			}
		}
	}
	self.ShowingTween = NewTweenPlayer(showingTweenData, self, function (subject, keyValueTweenResults)
		local scale = keyValueTweenResults.S

		self.WidgetInstance.WidgetBinding.ForEachSubWidgets(function (widget)
			local initScale = _FFILocalFuncs[119](widget.WidgetBinding.InitLocalMatrix)

			widget.WidgetBinding.SetLocalScale(initScale * scale)
		end)
	end)
	local hiddingTweenData = {
		Time = 0.15,
		Keys = {
			S = {
				1,
				0.1,
				{
					"EaseOutCubic"
				}
			}
		}
	}
	self.HiddingTween = NewTweenPlayer(hiddingTweenData, self, function (subject, keyValueTweenResults)
		local scale = keyValueTweenResults.S

		self.WidgetInstance.WidgetBinding.ForEachSubWidgets(function (widget)
			local initScale = _FFILocalFuncs[119](widget.WidgetBinding.InitLocalMatrix)

			widget.WidgetBinding.SetLocalScale(initScale * scale)
		end)
	end)

	function self.Create()
		self.WidgetInstance.Create()

		self.FbxWidget = self.WidgetInstance.WidgetBinding.GetSubWidgetByLabel("EquipmentFbx")
		self.TextWidget = self.WidgetInstance.WidgetBinding.GetSubWidgetByLabel("EquipmentText")
		self.DescriptionWidget = self.WidgetInstance.WidgetBinding.GetSubWidgetByLabel("EquipmentDescription")
		self.LinkWidget = self.WidgetInstance.WidgetBinding.GetSubWidgetByLabel("EquipmentLink")
		self.ForbiddenWidget = self.WidgetInstance.WidgetBinding.GetSubWidgetByLabel("Forbidden")
		self.TextWidget.WidgetBinding.LocalIsVisible = false
		self.DescriptionWidget.WidgetBinding.LocalIsVisible = false
		self.LinkWidget.WidgetBinding.LocalIsVisible = false
		self.ForbiddenWidget.WidgetBinding.LocalIsVisible = false
	end

	function self.Destroy()
		self.WidgetInstance.Destroy()

		self.FbxWidget = nil
		self.TextWidget = nil
		self.DescriptionWidget = nil
		self.VideoWidget = nil
		self.LinkWidget = nil
	end

	function self.Show()
		self.IsDesiringToShow = true
	end

	function self.Hide()
		self.IsDesiringToShow = false
		self.IsDesiringToPlaySequence = nil
	end

	function self.PlaySelectedSequence(waitingDuration)
		self.IsDesiringToPlaySequence = {
			WaitingDuration = waitingDuration
		}
	end

	function self.StopSelectedSequence()
		self.IsDesiringToPlaySequence = nil
	end

	function self.SetSelectedEquipment(playerLua)
		local weaponID = nil
		local slot = _EngineFuncs[357](playerLua, "Slots", self.SlotId)

		if slot then
			local switchEquipmentLua = slot.objectLua

			if switchEquipmentLua ~= self.CurrentEquipmentLua or not self.CurrentEquipmentLua and self.SelectedEquipmentID then
				self.FbxWidget.WidgetBinding.RemoveAllSubWidgets()

				local fbxWidgetData = {}
				local fbxDefaultAnim, onSetupFbxWidget, sideTransfoAngle, nameLocId, descriptionLocId, isForbidden = nil

				if switchEquipmentLua then
					weaponID = _EngineFuncs[357](switchEquipmentLua, "this", "WeaponID")
					isForbidden = _EngineFuncs[357](switchEquipmentLua, "IsForbidden")

					if weaponID then
						local weaponInfo = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", weaponID)

						if weaponInfo then
							fbxWidgetData = weaponInfo.FbxWidgetData
							fbxDefaultAnim = weaponInfo.FbxDefaultAnim
							fbxSubWidgets = weaponInfo.FbxSubWidgets
							onSetupFbxWidget = weaponInfo.OnSetupFbxWidget
							nameLocId = weaponInfo.NameLocID
							descriptionLocId = weaponInfo.DescriptionLocID

							if weaponInfo.FbxUseSideTransfoMatrix then
								sideTransfoAngle = _FFILocalFuncs[127](FbxSideTransfoMatrixBySide[self.SideId])
							end
						end
					end
				end

				self.FbxWidget.SetFbxPath(fbxWidgetData.FbxPath, fbxWidgetData.AnchorOffset, fbxWidgetData.AnchorAngle, fbxWidgetData.AnchorScale)
				self.FbxWidget.WidgetBinding.AddSubWidgetsData(fbxWidgetData.SubWidgets)
				self.FbxWidget.SetAnimParams(fbxWidgetData.DefaultAnim)
				self.FbxWidget.WidgetBinding.SetLocalAngle(sideTransfoAngle or Vector4())
				self.TextWidget.SetText(nameLocId, true)

				self.ForbiddenWidget.WidgetBinding.LocalIsVisible = isForbidden

				if INPUT_IsNoVR() then
					self.DescriptionWidget.SetText("", false)
				else
					self.DescriptionWidget.SetText(descriptionLocId, true)
				end

				if onSetupFbxWidget then
					local teamId = _EngineFuncs[357](playerLua, "this", "TeamID")
					local teamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", teamId)

					onSetupFbxWidget(self.FbxWidget, teamMedia)
				end

				self.SetCurrentEquipment(switchEquipmentLua)
			elseif switchEquipmentLua == self.CurrentEquipmentLua then
				weaponID = self.SelectedEquipmentID
			end
		end

		self.SelectedEquipmentID = weaponID
	end

	function self.Update(playerLua, referentialMatrix, dt)
		if playerLua and (self.StateId ~= 0 or self.IsDesiringToShow) then
			if self.StateId == 0 then
				if self.IsDesiringToShow then
					self.SetSelectedEquipment(playerLua)
					self.SetState(1)
				end
			elseif self.StateId == 3 then
				if self.CurrentEquipmentLua then
					if _EngineFuncs[357](self.CurrentEquipmentLua, "IsDisplayDisabled") then
						self.FbxWidget.WidgetBinding.LocalIsVisible = true
					else
						self.FbxWidget.WidgetBinding.LocalIsVisible = false
					end
				end

				if not self.IsDesiringToShow then
					self.SetState(2)
				elseif self.IsDesiringToPlaySequence then
					self.SetState(4)
				end
			elseif self.StateId == 1 then
				if self.ShowingTween.Update(dt) then
					self.SetState(3)
				end
			elseif self.StateId == 2 then
				if self.HiddingTween.Update(dt) then
					self.SetState(0)
				end
			elseif self.StateId == 4 then
				if self.SwitchOutTween.Update(dt) then
					self.SetSelectedEquipment(playerLua)

					if self.IsDesiringToPlaySequence and self.IsDesiringToPlaySequence.WaitingDuration then
						self.SetState(5)
					else
						self.SetState(6)
					end
				end
			elseif self.StateId == 5 then
				self.WaitingTime = self.WaitingTime + dt

				if self.IsDesiringToPlaySequence and self.IsDesiringToPlaySequence.WaitingDuration then
					if self.IsDesiringToPlaySequence.WaitingDuration <= self.WaitingTime then
						self.SetState(6)
					end
				else
					self.SetState(6)
				end
			elseif self.StateId == 6 then
				if self.SwitchJustGrabTween.Update(dt) then
					self.SetState(7)
				end
			elseif self.StateId == 7 then
				self.SwitchGrabbedTween.Update(dt)

				self.IsDesiringToPlaySequence = nil

				if not self.IsDesiringToPlaySequence then
					self.SetState(8)
				end
			elseif self.StateId == 8 then
				if self.SwitchJustUngrabTween.Update(dt) then
					self.SetState(9)
				end
			elseif self.StateId == 9 and self.SwitchJustSlottedTween.Update(dt) then
				self.SetSelectedEquipment(playerLua)
				self.SetState(3)
			end

			self.WidgetInstance.UpdateState(dt)
		end

		if referentialMatrix then
			self.WidgetInstance.UpdateMatrix(referentialMatrix, self.StateId ~= 0)
		end
	end

	function self.SetState(state)
		if state ~= self.StateId then
			if self.StateId == 0 then
				-- Nothing
			elseif self.StateId == 5 then
				self.WaitingTime = nil
				self.FbxWidget.WidgetBinding.LocalIsVisible = true
			elseif self.StateId == 6 then
				self.FbxWidget.WidgetBinding.LocalIsVisible = true
			elseif self.StateId == 7 then
				self.FbxWidget.WidgetBinding.LocalIsVisible = true
				self.TextWidget.UITransparencyAlpha = 1
			elseif self.StateId == 8 then
				self.FbxWidget.WidgetBinding.LocalIsVisible = true
			end

			if state == 3 then
				-- Nothing
			elseif state == 4 then
				self.SwitchOutTween.Play()
			elseif state == 5 then
				self.FbxWidget.WidgetBinding.LocalIsVisible = false
				self.WaitingTime = 0
			elseif state == 6 then
				self.FbxWidget.WidgetBinding.LocalIsVisible = false

				self.SwitchJustGrabTween.Play()

				if self.CurrentEquipmentLua then
					self.TextWidget.WidgetBinding.LocalIsVisible = true
					self.DescriptionWidget.WidgetBinding.LocalIsVisible = true
					self.LinkWidget.WidgetBinding.LocalIsVisible = true
				else
					self.TextWidget.WidgetBinding.LocalIsVisible = false
					self.DescriptionWidget.WidgetBinding.LocalIsVisible = false
					self.LinkWidget.WidgetBinding.LocalIsVisible = false
				end
			elseif state == 7 then
				self.FbxWidget.WidgetBinding.LocalIsVisible = false

				self.SwitchGrabbedTween.Play()
			elseif state == 8 then
				self.FbxWidget.WidgetBinding.LocalIsVisible = false

				self.SwitchJustUngrabTween.Play()
			elseif state == 9 then
				self.SwitchJustSlottedTween.Play()
			elseif state == 1 then
				self.ShowingTween.Play()

				if self.CurrentEquipmentLua then
					self.TextWidget.WidgetBinding.LocalIsVisible = true
					self.DescriptionWidget.WidgetBinding.LocalIsVisible = true
					self.LinkWidget.WidgetBinding.LocalIsVisible = true
				end
			elseif state == 2 then
				self.HiddingTween.Play()
			elseif state == 0 then
				-- Nothing
			end

			self.StateId = state
			self.StateTime = 0
		end
	end

	function self.SetCurrentEquipment(equipmentLua, fromDestroy)
		if self.CurrentEquipmentLua ~= equipmentLua then
			if self.CurrentEquipmentLua and not fromDestroy then
				_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", self.CurrentEquipmentLua, "LIB_ARMORY_CurrentEquipmentOnLuaDestroy")
			end

			if equipmentLua then
				_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", equipmentLua, "LIB_ARMORY_CurrentEquipmentOnLuaDestroy", self.SlotId, equipmentLua)
			end

			self.CurrentEquipmentLua = equipmentLua
		end
	end

	return self
end

local HelperSlots = nil

function LIB_ARMORY_CurrentEquipmentOnLuaDestroy(slotId, lua)
	if HelperSlots and lua == HelperSlots[slotId].CurrentEquipmentLua then
		HelperSlots[slotId].SetCurrentEquipment(nil, true)
	end
end

function LIB_ARMORY_CreateHelperSlots()
	if HelperSlots == nil then
		HelperSlots = {}
		local rightUpSlotHelperWidgetData = WID_Armory.RightUpSlotHelperWidgetData

		if rightUpSlotHelperWidgetData then
			HelperSlots[3] = LIB_ARMORY_NewSlotHelper(3, 2, rightUpSlotHelperWidgetData)
		end

		local leftUpSlotHelperWidgetData = WID_Armory.LeftUpSlotHelperWidgetData

		if leftUpSlotHelperWidgetData then
			HelperSlots[4] = LIB_ARMORY_NewSlotHelper(4, 1, leftUpSlotHelperWidgetData)
		end

		for _, v in pairs(HelperSlots) do
			v.Create()
		end
	end
end

function LIB_ARMORY_DestroyHelperSlots()
	if HelperSlots then
		for _, v in pairs(HelperSlots) do
			v.Destroy()
		end
	end
end

function LIB_ARMORY_ShowHelperSlots()
	LIB_ARMORY_CreateHelperSlots()

	if HelperSlots then
		for _, v in pairs(HelperSlots) do
			v.Show()
		end
	end
end

function LIB_ARMORY_HideHelperSlots()
	if HelperSlots then
		for _, v in pairs(HelperSlots) do
			v.Hide()
		end
	end
end

function LIB_ARMORY_UpdateHelperSlots(playerLua, referentialMatrix, dt)
	if HelperSlots and referentialMatrix and playerLua then
		local matrix = referentialMatrix:Clone()
		matrix.T = _EngineFuncs[352](playerLua, 7).T
		matrix.T = matrix * HelperSlotsReferentialOffset

		for _, v in pairs(HelperSlots) do
			v.Update(playerLua, matrix, dt)
		end
	end
end

function LIB_ARMORY_PlayHelperSlotsSelectedSequence(handSide, waitingDuration)
	if HelperSlots then
		for _, v in pairs(HelperSlots) do
			if v.SideId == handSide then
				v.PlaySelectedSequence(waitingDuration)

				break
			end
		end
	end
end

function LIB_ARMORY_StopHelperSlotsSelectedSequence(handSide)
	if HelperSlots then
		if handSide then
			for _, v in pairs(HelperSlots) do
				if v.SideId == handSide then
					v.StopSelectedSequence()

					break
				end
			end
		else
			for _, v in pairs(HelperSlots) do
				v.StopSelectedSequence()
			end
		end
	end
end

function NotifyEquipmentShowHelper(slot, isSlotted)
	if HelperSlots then
		local helperSlot = HelperSlots[slot]

		if helperSlot and helperSlot.FbxWidget and helperSlot.FbxWidget.MeshMediaIndex and helperSlot.FbxWidget.IsMeshSetup and helperSlot.FbxWidget.WidgetBinding.GlobalIsVisible then
			AddFBXToScene_Outlined(helperSlot.FbxWidget.MeshMediaIndex)
		end
	end
end

local CharacterPanelWidgetInstance, CharacterSelectedSequence = nil
local IsShownCharacterPanel = false
local CharacterMeshID, AttributeDisplayBases = nil

function LIB_ARMORY_CreateCharacterPanel()
	if not CharacterPanelWidgetInstance then
		CharacterPanelWidgetInstance = WIDGET_FactoryWidget(WID_Armory.CharacterSelectedWidgetData)

		CharacterPanelWidgetInstance.Create()

		CharacterPanelWidgetInstance.WidgetBinding.LocalIsVisible = false
	end

	if not AttributeDisplayBases then
		AttributeDisplayBases = _EngineFuncs[357](MAN_DATABASES, "GetCommonElement", "CharacterFamilies", "AttributeDisplayBases") or {}
	end
end

function LIB_ARMORY_DestroyCharacterPanel()
	if CharacterPanelWidgetInstance then
		CharacterPanelWidgetInstance.Destroy()

		CharacterPanelWidgetInstance = nil
		CharacterSelectedSequence = nil
	end
end

function LIB_ARMORY_ShowCharacterPanel(characterMeshID)
	if not IsShownCharacterPanel then
		LIB_ARMORY_CreateCharacterPanel()

		local characterName = ""
		local skinName = ""
		local speed = 100
		local health = 100
		local stamina = 100
		local characterDescriptor = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", characterMeshID)

		if characterDescriptor then
			skinName = LOC(characterDescriptor.NameLocID)
			local familyDescriptor = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterFamilies", characterDescriptor.TeamMediaFamilyID)

			if familyDescriptor then
				characterName = LOC(familyDescriptor.NameLocID)
				speed = math.floor(100 * familyDescriptor.CharacterAttributes.MaxBodySpeedBooster / AttributeDisplayBases.Speed)
				health = math.floor(100 * familyDescriptor.CharacterAttributes.PlayerMaxOxygen / AttributeDisplayBases.Health)
				stamina = math.floor(100 * familyDescriptor.CharacterAttributes.PlayerBoostTime / (familyDescriptor.CharacterAttributes.PlayerBoostTime + familyDescriptor.CharacterAttributes.PlayerBoostCooldown) + AttributeDisplayBases.Stamina)
				staminaModulo = stamina % 5
				stamina = staminaModulo < 2.5 and stamina - staminaModulo or stamina + 5 - staminaModulo
			end
		end

		local characterWidgetInstance = CharacterPanelWidgetInstance
		local characterNameTextWidget = characterWidgetInstance.WidgetBinding.GetSubWidgetByLabelPath({
			"Background",
			"CharacterName"
		})

		characterNameTextWidget.SetText(characterName)

		local qualityLvl = characterDescriptor.ShopInfo and characterDescriptor.ShopInfo.QualityLvl
		local skinNameTextWidget = characterWidgetInstance.WidgetBinding.GetSubWidgetByLabelPath({
			"Background",
			"SkinName"
		})

		skinNameTextWidget.SetText(skinName)
		skinNameTextWidget.SetColor(QUALITY_LEVEL_GetColor(qualityLvl))

		local speedTextWidget = characterWidgetInstance.WidgetBinding.GetSubWidgetByLabelPath({
			"Background",
			"Speed"
		})

		speedTextWidget.SetLocParams({
			Id = speedTextWidget.WidgetData.Text,
			Value = speed,
			AppendFunction = function (loc)
				return LOC(loc.Id) .. " " .. loc.Value .. "%"
			end
		})

		local healthTextWidget = characterWidgetInstance.WidgetBinding.GetSubWidgetByLabelPath({
			"Background",
			"Health"
		})

		healthTextWidget.SetLocParams({
			Id = healthTextWidget.WidgetData.Text,
			Value = health,
			AppendFunction = function (loc)
				return LOC(loc.Id) .. " " .. loc.Value .. "%"
			end
		})

		local staminaTextWidget = characterWidgetInstance.WidgetBinding.GetSubWidgetByLabelPath({
			"Background",
			"Stamina"
		})

		staminaTextWidget.SetLocParams({
			Id = staminaTextWidget.WidgetData.Text,
			Value = stamina,
			AppendFunction = function (loc)
				return LOC(loc.Id) .. " " .. loc.Value .. "%"
			end
		})

		characterWidgetInstance.WidgetBinding.LocalIsVisible = true
		IsShownCharacterPanel = true
		CharacterMeshID = characterMeshID

		characterWidgetInstance.WidgetTweener.Play("Showing")
	end
end

function LIB_ARMORY_HideCharacterPanel()
	if IsShownCharacterPanel then
		LIB_ARMORY_StopCharacterSelectedSequence()

		CharacterPanelWidgetInstance.WidgetBinding.LocalIsVisible = false
		IsShownCharacterPanel = false
	end
end

function LIB_ARMORY_UpdateCharacterPanel(referentialMatrix, dt)
	if IsShownCharacterPanel then
		if CharacterSelectedSequence and CharacterPanelWidgetInstance.WidgetTweener.IsCompleted("Showing") then
			LIB_ARMORY_UpdateSelectedCharacterSequence(dt)
		end

		CharacterPanelWidgetInstance.UpdateState(dt)

		if referentialMatrix then
			CharacterPanelWidgetInstance.UpdateMatrix(referentialMatrix)
		end
	end
end

function LIB_ARMORY_PlayCharacterSelectedSequence(characterTeamMediaMeshID, shortSequence)
	LIB_ARMORY_StopCharacterSelectedSequence()

	CharacterMeshID = characterTeamMediaMeshID

	if CharacterPanelWidgetInstance then
		CharacterSelectedSequence = {}
		local characterWidgetInstance = CharacterPanelWidgetInstance
		CharacterSelectedSequence.ShortSequence = shortSequence

		if not shortSequence then
			CharacterSelectedSequence.SelectedSequenceTweenWait = NewTweenPlayer({
				Time = 0.25
			})

			CharacterSelectedSequence.SelectedSequenceTweenWait.Play()
		else
			local selectedSequenceTweenOutroData = {
				Time = 1,
				Keys = {
					T = {
						0,
						0,
						{
							"EaseOutElastic",
							50
						}
					}
				}
			}
			CharacterSelectedSequence.SelectedSequenceTweenOutro = NewTweenPlayer(selectedSequenceTweenOutroData, characterWidgetInstance.WidgetBinding.GetSubWidgetByLabel("Background"), function (subject, keyValueTweenResults)
				local position = subject.WidgetBinding.InitLocalMatrix.T:Clone()
				position.z = position.z + keyValueTweenResults.T

				subject.WidgetBinding.SetLocalPosition(position)
			end)

			CharacterSelectedSequence.SelectedSequenceTweenOutro.Play()
		end
	end
end

function LIB_ARMORY_StopCharacterSelectedSequence()
	if CharacterSelectedSequence then
		CharacterSelectedSequence = nil
	end
end

function LIB_ARMORY_IsPlayingCharacterSelectedSequence()
	return CharacterSelectedSequence ~= nil
end

function LIB_ARMORY_IsPlayingCharacterSelectedShortSequence()
	return CharacterSelectedSequence ~= nil and CharacterSelectedSequence.ShortSequence
end

function LIB_ARMORY_UpdateSelectedCharacterSequence(dt)
	if CharacterSelectedSequence.SelectedSequenceTweenWait then
		if CharacterSelectedSequence.SelectedSequenceTweenWait.Update(dt) then
			CharacterSelectedSequence.SelectedSequenceTweenWait = nil
			local characterWidgetInstance = CharacterPanelWidgetInstance
			characterWidgetInstance.WidgetBinding.LocalIsVisible = true
			local selectedSequenceTweenIntroData = {
				Time = 0.25,
				Keys = {
					R = {
						0,
						math.pi * 0.25,
						{
							"EaseInCubic"
						}
					}
				}
			}
			CharacterSelectedSequence.SelectedSequenceTweenIntro = NewTweenPlayer(selectedSequenceTweenIntroData, characterWidgetInstance, function (subject, keyValueTweenResults)
				SetWidgetRotationOffset(subject, keyValueTweenResults.R)
			end)

			CharacterSelectedSequence.SelectedSequenceTweenIntro.Play()
		end
	elseif CharacterSelectedSequence.SelectedSequenceTweenIntro then
		if CharacterSelectedSequence.SelectedSequenceTweenIntro.Update(dt) then
			CharacterSelectedSequence.SelectedSequenceTweenIntro = nil
			local characterName = ""
			local skinName = ""
			local speed = 100
			local health = 100
			local stamina = 100
			local characterDescriptor = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", CharacterMeshID)

			if characterDescriptor then
				skinName = LOC(characterDescriptor.NameLocID)
				local familyDescriptor = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterFamilies", characterDescriptor.TeamMediaFamilyID)

				if familyDescriptor then
					characterName = LOC(familyDescriptor.NameLocID)
					speed = math.floor(100 * familyDescriptor.CharacterAttributes.MaxBodySpeedBooster / AttributeDisplayBases.Speed)
					health = math.floor(100 * familyDescriptor.CharacterAttributes.PlayerMaxOxygen / AttributeDisplayBases.Health)
					stamina = math.floor(100 * familyDescriptor.CharacterAttributes.PlayerBoostTime / (familyDescriptor.CharacterAttributes.PlayerBoostTime + familyDescriptor.CharacterAttributes.PlayerBoostCooldown)) + AttributeDisplayBases.Stamina
					staminaModulo = stamina % 5
					stamina = staminaModulo < 2.5 and stamina - staminaModulo or stamina + 5 - staminaModulo
				end
			end

			local characterWidgetInstance = CharacterPanelWidgetInstance
			local characterNameTextWidget = characterWidgetInstance.WidgetBinding.GetSubWidgetByLabelPath({
				"Background",
				"CharacterName"
			})

			characterNameTextWidget.SetText(characterName)

			local qualityLvl = characterDescriptor.ShopInfo and characterDescriptor.ShopInfo.QualityLvl
			local skinNameTextWidget = characterWidgetInstance.WidgetBinding.GetSubWidgetByLabelPath({
				"Background",
				"SkinName"
			})

			skinNameTextWidget.SetText(skinName)
			skinNameTextWidget.SetColor(QUALITY_LEVEL_GetColor(qualityLvl))

			local speedTextWidget = characterWidgetInstance.WidgetBinding.GetSubWidgetByLabelPath({
				"Background",
				"Speed"
			})

			speedTextWidget.SetLocParams({
				Id = speedTextWidget.WidgetData.Text,
				Value = speed,
				AppendFunction = function (loc)
					return LOC(loc.Id) .. " " .. loc.Value .. "%"
				end
			})

			local healthTextWidget = characterWidgetInstance.WidgetBinding.GetSubWidgetByLabelPath({
				"Background",
				"Health"
			})

			healthTextWidget.SetLocParams({
				Id = healthTextWidget.WidgetData.Text,
				Value = health,
				AppendFunction = function (loc)
					return LOC(loc.Id) .. " " .. loc.Value .. "%"
				end
			})

			local staminaTextWidget = characterWidgetInstance.WidgetBinding.GetSubWidgetByLabelPath({
				"Background",
				"Stamina"
			})

			staminaTextWidget.SetLocParams({
				Id = staminaTextWidget.WidgetData.Text,
				Value = stamina,
				AppendFunction = function (loc)
					return LOC(loc.Id) .. " " .. loc.Value .. "%"
				end
			})

			local selectedSequenceTweenMainData = {
				Time = 0.25,
				Keys = {
					R = {
						math.pi * 0.25,
						0,
						{
							"EaseInCubic"
						}
					}
				}
			}
			CharacterSelectedSequence.SelectedSequenceTweenMain = NewTweenPlayer(selectedSequenceTweenMainData, characterWidgetInstance, function (subject, keyValueTweenResults)
				SetWidgetRotationOffset(subject, keyValueTweenResults.R)
			end)

			CharacterSelectedSequence.SelectedSequenceTweenMain.Play()
		end
	elseif CharacterSelectedSequence.SelectedSequenceTweenMain then
		if CharacterSelectedSequence.SelectedSequenceTweenMain.Update(dt) then
			CharacterSelectedSequence.SelectedSequenceTweenMain = nil
			local characterWidgetInstance = CharacterPanelWidgetInstance
			local selectedSequenceTweenOutroData = {
				Time = 1,
				Keys = {
					T = {
						0,
						0,
						{
							"EaseOutElastic",
							50
						}
					}
				}
			}
			CharacterSelectedSequence.SelectedSequenceTweenOutro = NewTweenPlayer(selectedSequenceTweenOutroData, characterWidgetInstance.WidgetBinding.GetSubWidgetByLabel("Background"), function (subject, keyValueTweenResults)
				local position = subject.WidgetBinding.InitLocalMatrix.T:Clone()
				position.z = position.z + keyValueTweenResults.T

				subject.WidgetBinding.SetLocalPosition(position)
			end)

			CharacterSelectedSequence.SelectedSequenceTweenOutro.Play()
		end
	elseif CharacterSelectedSequence.SelectedSequenceTweenOutro and CharacterSelectedSequence.SelectedSequenceTweenOutro.Update(dt) then
		CharacterSelectedSequence.SelectedSequenceTweenOutro = nil

		LIB_ARMORY_StopCharacterSelectedSequence()
	end
end

local CardIconSelectedSequence, CardBackgroundSelectedSequence = nil

function LIB_ARMORY_PlayCardIconSelectedSequence(tabletLua, resourceId)
	LIB_ARMORY_StopCardIconSelectedSequence()

	if CurrentPanelInstance and CurrentPanelInstance.Menu and resourceId then
		local currentMenuInstance = CurrentPanelInstance.Menu
		local imageWidgetInstance = currentMenuInstance.WidgetBinding.GetSubWidgetByLabel("CardIcon")
		local imageWidgetMatrix = imageWidgetInstance.WidgetBinding.GlobalMatrix
		local imageWidgetWidth = imageWidgetInstance.ImageWidth
		CardIconSelectedSequence = {
			RemainingProjectionTime = 0.25,
			ProjectingResourceId = resourceId
		}

		_EngineFuncs[356](tabletLua, "ApplyProjectionTo", imageWidgetMatrix, imageWidgetWidth, 0.25)
	end
end

function LIB_ARMORY_StopCardIconSelectedSequence()
	if CardIconSelectedSequence then
		CardIconSelectedSequence = nil
	end
end

function LIB_ARMORY_IsPlayingCardIconSelectedSequence()
	return CardIconSelectedSequence ~= nil
end

function LIB_ARMORY_UpdateCardIconSelectedSequence(dt)
	if not CardIconSelectedSequence then
		return
	end

	local currentMenuInstance = CurrentPanelInstance.Menu

	if CardIconSelectedSequence.RemainingProjectionTime then
		if CardIconSelectedSequence.RemainingProjectionTime > 0 then
			CardIconSelectedSequence.RemainingProjectionTime = CardIconSelectedSequence.RemainingProjectionTime - dt
		else
			_EngineFuncs[356](MAN_CARD, "SetIcon", CardIconSelectedSequence.ProjectingResourceId)

			CardIconSelectedSequence.RemainingProjectionTime = nil
			local imageWidgetInstance = currentMenuInstance.WidgetBinding.GetSubWidgetByLabel("CardImage")

			if imageWidgetInstance then
				local selectedSequenceTweenMainData = {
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
				}
				CardIconSelectedSequence.SelectedSequenceTweenMain = NewTweenPlayer(selectedSequenceTweenMainData, imageWidgetInstance, function (subject, keyValueTweenResults)
					local scale = 1 + keyValueTweenResults.S

					subject.WidgetBinding.SetLocalScale(Vector4(scale, scale, scale))
				end)

				CardIconSelectedSequence.SelectedSequenceTweenMain.Play()
			end
		end
	end

	if CardIconSelectedSequence.SelectedSequenceTweenMain then
		if CardIconSelectedSequence.SelectedSequenceTweenMain.Update(dt) then
			CardIconSelectedSequence.SelectedSequenceTweenMain = nil
			local imageWidgetInstance = currentMenuInstance.WidgetBinding.GetSubWidgetByLabel("CardImage")

			if imageWidgetInstance then
				local selectedSequenceTweenOutroData = {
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
				CardIconSelectedSequence.SelectedSequenceTweenOutro = NewTweenPlayer(selectedSequenceTweenOutroData, imageWidgetInstance, function (subject, keyValueTweenResults)
					local scale = 1 + keyValueTweenResults.S

					subject.WidgetBinding.SetLocalScale(Vector4(scale, scale, scale))
				end)

				CardIconSelectedSequence.SelectedSequenceTweenOutro.Play()
			end
		end
	elseif CardIconSelectedSequence.SelectedSequenceTweenOutro and CardIconSelectedSequence.SelectedSequenceTweenOutro.Update(dt) then
		CardIconSelectedSequence.SelectedSequenceTweenOutro = nil

		LIB_ARMORY_StopCardIconSelectedSequence()
	end
end

function LIB_ARMORY_PlayCardBackgroundSelectedSequence(tabletLua, resourceId)
	LIB_ARMORY_StopCardBackgroundSelectedSequence()

	if CurrentPanelInstance and CurrentPanelInstance.Menu and resourceId then
		local currentMenuInstance = CurrentPanelInstance.Menu
		local imageWidgetInstance = currentMenuInstance.WidgetBinding.GetSubWidgetByLabel("CardImage")
		local imageWidgetMatrix = imageWidgetInstance.WidgetBinding.GlobalMatrix
		local imageWidgetWidth = imageWidgetInstance.ImageWidth
		CardBackgroundSelectedSequence = {
			RemainingProjectionTime = 0.25,
			ProjectingResourceId = resourceId
		}

		_EngineFuncs[356](tabletLua, "ApplyProjectionTo", imageWidgetMatrix, imageWidgetWidth, 0.25)
	end
end

function LIB_ARMORY_StopCardBackgroundSelectedSequence()
	if CardBackgroundSelectedSequence then
		CardBackgroundSelectedSequence = nil
	end
end

function LIB_ARMORY_IsPlayingCardBackgroundSelectedSequence()
	return CardBackgroundSelectedSequence ~= nil
end

function LIB_ARMORY_UpdateCardBackgroundSelectedSequence(dt)
	if not CardBackgroundSelectedSequence then
		return
	end

	local currentMenuInstance = CurrentPanelInstance.Menu

	if CardBackgroundSelectedSequence.RemainingProjectionTime then
		if CardBackgroundSelectedSequence.RemainingProjectionTime > 0 then
			CardBackgroundSelectedSequence.RemainingProjectionTime = CardBackgroundSelectedSequence.RemainingProjectionTime - dt
		else
			_EngineFuncs[356](MAN_CARD, "SetBackground", CardBackgroundSelectedSequence.ProjectingResourceId)

			CardBackgroundSelectedSequence.RemainingProjectionTime = nil
			local imageWidgetInstance = currentMenuInstance.WidgetBinding.GetSubWidgetByLabel("CardImage")

			if imageWidgetInstance then
				local selectedSequenceTweenMainData = {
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
				}
				CardBackgroundSelectedSequence.SelectedSequenceTweenMain = NewTweenPlayer(selectedSequenceTweenMainData, imageWidgetInstance, function (subject, keyValueTweenResults)
					local scale = 1 + keyValueTweenResults.S

					subject.WidgetBinding.SetLocalScale(Vector4(scale, scale, scale))
				end)

				CardBackgroundSelectedSequence.SelectedSequenceTweenMain.Play()
			end
		end
	end

	if CardBackgroundSelectedSequence.SelectedSequenceTweenMain then
		if CardBackgroundSelectedSequence.SelectedSequenceTweenMain.Update(dt) then
			CardBackgroundSelectedSequence.SelectedSequenceTweenMain = nil
			local imageWidgetInstance = currentMenuInstance.WidgetBinding.GetSubWidgetByLabel("CardImage")

			if imageWidgetInstance then
				local selectedSequenceTweenOutroData = {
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
				CardBackgroundSelectedSequence.SelectedSequenceTweenOutro = NewTweenPlayer(selectedSequenceTweenOutroData, imageWidgetInstance, function (subject, keyValueTweenResults)
					local scale = 1 + keyValueTweenResults.S

					subject.WidgetBinding.SetLocalScale(Vector4(scale, scale, scale))
				end)

				CardBackgroundSelectedSequence.SelectedSequenceTweenOutro.Play()
			end
		end
	elseif CardBackgroundSelectedSequence.SelectedSequenceTweenOutro and CardBackgroundSelectedSequence.SelectedSequenceTweenOutro.Update(dt) then
		CardBackgroundSelectedSequence.SelectedSequenceTweenOutro = nil

		LIB_ARMORY_StopCardBackgroundSelectedSequence()
	end
end

local IsShownMirrorStats = false
local MirrorStatsWidgetInstance = nil
local MedalsByPage = {}
local CurrentMedalPage = nil
local MedalsCountByPage = 10

function LIB_ARMORY_CreateMirrorStats()
	if not MirrorStatsWidgetInstance then
		MirrorStatsWidgetInstance = WIDGET_FactoryWidget(WID_Armory.MirrorStatsWidgetData)

		MirrorStatsWidgetInstance.Create()

		MirrorStatsWidgetInstance.WidgetBinding.LocalIsVisible = false
		local medals = _EngineFuncs[357](MAN_MEDAL, "MedalsTextureIndex")
		local page = 1

		for k, _ in pairs(medals) do
			if not MedalsByPage[page] then
				MedalsByPage[page] = {}
			end

			table.insert(MedalsByPage[page], k)

			if MedalsCountByPage <= #MedalsByPage[page] then
				page = page + 1
			end
		end
	end
end

function LIB_ARMORY_DestroyMirrorStats()
	if MirrorStatsWidgetInstance then
		MirrorStatsWidgetInstance.Destroy()

		MirrorStatsWidgetInstance = nil
	end
end

function LIB_ARMORY_SetupMedalPage(medalsWidget, medalsCount, pageIndex)
	local medals = MedalsByPage[pageIndex]

	if medals then
		for k, v in ipairs(medals) do
			local nameTextWidget = medalsWidget.WidgetBinding.GetSubWidgetByLabel("MedalName" .. k)

			nameTextWidget.SetText("MEDAL_" .. v)

			local statTextWidget = medalsWidget.WidgetBinding.GetSubWidgetByLabel("MedalVal" .. k)

			statTextWidget.SetText(tostring(medalsCount[v] or 0))

			local iconWidget = medalsWidget.WidgetBinding.GetSubWidgetByLabel("MedalIcon" .. k)

			iconWidget.SetTextureName("./DATA/Assets/UI/Medal/" .. v .. ".png")
		end

		if #medals < MedalsCountByPage then
			for k = #medals + 1, MedalsCountByPage do
				local nameTextWidget = medalsWidget.WidgetBinding.GetSubWidgetByLabel("MedalName" .. k)

				nameTextWidget.SetText(nil)

				local statTextWidget = medalsWidget.WidgetBinding.GetSubWidgetByLabel("MedalVal" .. k)

				statTextWidget.SetText(nil)

				local iconWidget = medalsWidget.WidgetBinding.GetSubWidgetByLabel("MedalIcon" .. k)

				iconWidget.SetTextureName(nil)
			end
		end
	end
end

function LIB_ARMORY_ShowMirrorStats(playerID)
	if not IsShownMirrorStats then
		IsShownMirrorStats = true
		CurrentMedalPage = 1

		LIB_ARMORY_CreateMirrorStats()

		local statColorTag = Font_ColorToTagString(Vector4(255, 127, 0, 255) / 255) .. " "
		local teamID, teamMedia = nil
		local stats = _EngineFuncs[357](MAN_STAT, "GetStats")

		_EngineFuncs[349](stats)

		local parentWidget = MirrorStatsWidgetInstance
		parentWidget.WidgetBinding.LocalIsVisible = true
		local blockAWidget = parentWidget.WidgetBinding.GetSubWidgetByLabel("BlockA")
		blockAWidget.WidgetBinding.LocalIsVisible = false
		local totalPlayed = stats.TotalPlayed or 0
		local hours = math.floor(totalPlayed / 3600)
		local min = (totalPlayed - hours * 60 * 60) / 60
		local strHours = string.format("%d", hours)
		local strMin = string.format("%02d", min)
		local timePlayedTextWidget = blockAWidget.WidgetBinding.GetSubWidgetByLabelPath({
			"TimePlayedVal"
		})

		timePlayedTextWidget.SetLocParams({
			Hours = strHours,
			Min = strMin,
			AppendFunction = function (loc)
				local timePlayedStat = LOC("ARMORY_STAT_HourMin")
				timePlayedStat = string.gsub(timePlayedStat, "#H", loc.Hours)
				timePlayedStat = string.gsub(timePlayedStat, "#M", loc.Min)

				return timePlayedStat
			end
		})

		local traveledDistanceStat = tostring(stats.DistanceKM or 0)
		local traveledDistanceTextWidget = blockAWidget.WidgetBinding.GetSubWidgetByLabelPath({
			"TraveledDistanceVal"
		})

		traveledDistanceTextWidget.SetLocParams({
			Value = traveledDistanceStat,
			AppendFunction = function (loc)
				return LOCfloat(string.format("%.2f", loc.Value)) .. " " .. LOC("ARMORY_STAT_Km")
			end
		})

		local totalWinStat = tostring(stats.Win or 0)
		local totalWinWidget = blockAWidget.WidgetBinding.GetSubWidgetByLabelPath({
			"TotalWinVal"
		})

		totalWinWidget.SetText(totalWinStat)

		local blockBWidget = parentWidget.WidgetBinding.GetSubWidgetByLabel("BlockB")
		blockBWidget.WidgetBinding.LocalIsVisible = false
		local totalKillStat = tostring(stats.Kill or 0)
		local totalKillTextWidget = blockBWidget.WidgetBinding.GetSubWidgetByLabelPath({
			"TotalKillVal"
		})

		totalKillTextWidget.SetText(totalKillStat)

		local totalDeathStat = tostring(stats.Death or 0)
		local totalDeathStatTextWidget = blockBWidget.WidgetBinding.GetSubWidgetByLabelPath({
			"TotalDeathVal"
		})

		totalDeathStatTextWidget.SetText(totalDeathStat)

		local blockCWidget = parentWidget.WidgetBinding.GetSubWidgetByLabel("BlockC")

		LIB_ARMORY_SetupMedalPage(blockCWidget, stats.MedalCount, CurrentMedalPage)

		if #MedalsByPage > 1 then
			blockCWidget.WidgetTweener.Play("Loop")
		end

		local favoriteMapWidget = parentWidget.WidgetBinding.GetSubWidgetByLabel("FavoriteMap")
		favoriteMapWidget.WidgetBinding.LocalIsVisible = false
		local favoriteMapID = stats.FavoriteMap
		local texturePath, nameLocId = nil

		if favoriteMapID then
			local dbElementMap = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Maps", favoriteMapID)

			if dbElementMap then
				texturePath = dbElementMap.DisplayTexture
				nameLocId = dbElementMap.NameLocId
			end
		end

		local favoriteMapImageWidget = favoriteMapWidget.WidgetBinding.GetSubWidgetByLabelPath({
			"Background",
			"Image"
		})

		favoriteMapImageWidget.SetTextureName(texturePath)

		local favoriteMapTextWidget = favoriteMapWidget.WidgetBinding.GetSubWidgetByLabelPath({
			"Background",
			"Text"
		})

		favoriteMapTextWidget.SetText(nameLocId)

		local favoriteGadgetWidget = parentWidget.WidgetBinding.GetSubWidgetByLabel("FavoriteGadget")
		favoriteGadgetWidget.WidgetBinding.LocalIsVisible = false
		local favoriteGadgetFbxWidget = favoriteGadgetWidget.WidgetBinding.GetSubWidgetByLabelPath({
			"Background",
			"Fbx"
		})
		local fbxWidgetData, fbxDefaultAnim, fbxSubWidgets, onSetupFbxWidget = nil
		local favoriteGadgetID = stats.FavoriteGadget

		if favoriteGadgetID then
			local itemDescriptor = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", favoriteGadgetID)

			if itemDescriptor then
				fbxWidgetData = itemDescriptor.FbxWidgetData
				fbxDefaultAnim = fbxWidgetData.DefaultAnim
				fbxSubWidgets = itemDescriptor.FbxSubWidgets
				onSetupFbxWidget = itemDescriptor.OnSetupFbxWidget
			end
		end

		favoriteGadgetFbxWidget.SetFbxPath(fbxWidgetData and fbxWidgetData.FbxPath, fbxWidgetData and fbxWidgetData.AnchorOffset, fbxWidgetData and fbxWidgetData.AnchorAngle, fbxWidgetData and fbxWidgetData.AnchorScale)
		favoriteGadgetFbxWidget.WidgetBinding.AddSubWidgetsData(fbxWidgetData and fbxWidgetData.SubWidgets)
		favoriteGadgetFbxWidget.SetAnimParams(fbxDefaultAnim)

		if onSetupFbxWidget and PlayerLua then
			teamID = teamID or GetPlayerTeam(playerID)
			teamMedia = teamMedia or _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", teamID)

			onSetupFbxWidget(favoriteGadgetFbxWidget, teamMedia)
		end

		local deadliestWeaponWidget = parentWidget.WidgetBinding.GetSubWidgetByLabel("DeadliestWeapon")
		deadliestWeaponWidget.WidgetBinding.LocalIsVisible = false
		local deadliestWeaponFbxWidget = deadliestWeaponWidget.WidgetBinding.GetSubWidgetByLabelPath({
			"Background",
			"Fbx"
		})
		fbxWidgetData, fbxDefaultAnim, fbxSubWidgets, onSetupFbxWidget = nil
		local deadliestWeaponID = stats.DeadliestWeapon

		if deadliestWeaponID then
			local itemDescriptor = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Equipments", deadliestWeaponID)

			if itemDescriptor then
				fbxWidgetData = itemDescriptor.FbxWidgetData
				fbxDefaultAnim = fbxWidgetData.DefaultAnim
				fbxSubWidgets = itemDescriptor.FbxSubWidgets
				onSetupFbxWidget = itemDescriptor.OnSetupFbxWidget
			end
		end

		deadliestWeaponFbxWidget.SetFbxPath(fbxWidgetData and fbxWidgetData.FbxPath, fbxWidgetData and fbxWidgetData.AnchorOffset, fbxWidgetData and fbxWidgetData.AnchorAngle, fbxWidgetData and fbxWidgetData.AnchorScale)
		deadliestWeaponFbxWidget.WidgetBinding.AddSubWidgetsData(fbxWidgetData and fbxWidgetData.SubWidgets)
		deadliestWeaponFbxWidget.SetAnimParams(fbxDefaultAnim)

		if onSetupFbxWidget and PlayerLua then
			teamID = teamID or GetPlayerTeam(playerID)
			teamMedia = teamMedia or _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", teamID)

			onSetupFbxWidget(deadliestWeaponFbxWidget, teamMedia)
		end

		local favoriteFighterWidget = parentWidget.WidgetBinding.GetSubWidgetByLabel("FavoriteFighter")
		favoriteFighterWidget.WidgetBinding.LocalIsVisible = false
		local favoriteFighterImageWidget = favoriteFighterWidget.WidgetBinding.GetSubWidgetByLabelPath({
			"Background",
			"Image"
		})
		local favoriteFighterMeshID = stats.FavoriteCharacter
		local texturePath = nil

		if favoriteFighterMeshID then
			local meshParam = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", favoriteFighterMeshID)
			teamID = teamID or GetPlayerTeam(playerID)
			teamMedia = teamMedia or _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", teamID)

			if meshParam then
				if teamMedia then
					texturePath = "./DATA/ASSETS MODE SPECTATOR/3D/" .. meshParam.Name .. "_" .. teamMedia.TeamName .. "_L.png"
				else
					texturePath = "./DATA/ASSETS MODE SPECTATOR/3D/" .. meshParam.Name .. "_Grey_L.png"
				end
			end
		end

		favoriteFighterImageWidget.SetTextureName(texturePath)
		parentWidget.WidgetTweener.Play("Showing")
	end
end

function LIB_ARMORY_HideMirrorStats()
	if IsShownMirrorStats then
		IsShownMirrorStats = false
		CurrentMedalPage = nil
		MirrorStatsWidgetInstance.WidgetBinding.LocalIsVisible = false
	end
end

function LIB_ARMORY_UpdateMirrorStats(referentialMatrix, dt)
	if IsShownMirrorStats then
		MirrorStatsWidgetInstance.UpdateState(dt)

		if referentialMatrix then
			MirrorStatsWidgetInstance.UpdateMatrix(referentialMatrix)
		end

		if CurrentMedalPage and #MedalsByPage > 1 then
			local blockCWidget = MirrorStatsWidgetInstance.WidgetBinding.GetSubWidgetByLabel("BlockC")

			if blockCWidget.WidgetTweener.IsCompleted("Loop") then
				blockCWidget.WidgetTweener.Reset("Loop")
				blockCWidget.WidgetTweener.Play("SwitchOut")
			elseif blockCWidget.WidgetTweener.IsCompleted("SwitchOut") then
				blockCWidget.WidgetTweener.Reset("SwitchOut")
				blockCWidget.WidgetTweener.Play("SwitchIn")

				CurrentMedalPage = CurrentMedalPage % #MedalsByPage + 1
				local stats = _EngineFuncs[357](MAN_STAT, "GetStats")

				LIB_ARMORY_SetupMedalPage(blockCWidget, stats.MedalCount, CurrentMedalPage)
			elseif blockCWidget.WidgetTweener.IsCompleted("SwitchIn") then
				blockCWidget.WidgetTweener.Reset("SwitchIn")
				blockCWidget.WidgetTweener.Play("Loop")
			end
		end
	end
end

local IsShownHomePanel = false
local HomePanelWidgetInstance, HomePanelPendingCompletedChallengeToReward, HomePanelTotalXpToReward, HomePanelPlayerInfos, HomePanelPlayerLootBoxCount, HomePanelPlayerCoinsCount, CurrentRewardedPoints, CurrentNextLvlIndex, CurrentLvlInfo, CurrentXpPoints, CurrentLvl, NextLvlsInfos, TotalDurationToFillXPBars, ElapsedTimeInFillingXPBars = nil

function LIB_ARMORY_CreateHomePanel()
	if not HomePanelWidgetInstance then
		HomePanelWidgetInstance = WIDGET_FactoryWidget(WID_Armory.HomePanelWidgetData)

		HomePanelWidgetInstance.Create()

		HomePanelWidgetInstance.WidgetBinding.LocalIsVisible = false
	end
end

function LIB_ARMORY_DestroyHomePanel()
	if HomePanelWidgetInstance then
		HomePanelWidgetInstance.Destroy()

		HomePanelWidgetInstance = nil
	end
end

function LIB_ARMORY_ShowHomePanel()
	if not IsShownHomePanel then
		IsShownHomePanel = true

		LIB_ARMORY_CreateHomePanel()

		HomePanelWidgetInstance.WidgetBinding.LocalIsVisible = true
		local progressionMenu = HomePanelWidgetInstance.WidgetBinding.GetSubWidgetByLabel("ProgressionMenu")

		if progressionMenu then
			local titleTextWidget = progressionMenu.WidgetBinding.GetSubWidgetByLabelPath({
				"ProgressionTitle",
				"Text"
			})

			if titleTextWidget then
				titleTextWidget.SetText(_FFILocalFuncs[30]())
			end

			HomePanelPlayerInfos = _EngineFuncs[357](MAN_PROGRESSION, "GetLocalPlayerLvlInfos")
			HomePanelPlayerLootBoxCount = _EngineFuncs[357](MAN_PROGRESSION, "GetLocalPlayerLootBoxCount")
			HomePanelPlayerCoinsCount = _EngineFuncs[357](MAN_PROGRESSION, "GetLocalPlayerCoinsCount")
			local contentWidget = progressionMenu.WidgetBinding.GetSubWidgetByLabel("ProgressionContent")

			if contentWidget then
				local levelTextWidget = contentWidget.WidgetBinding.GetSubWidgetByLabel("LevelText")

				if levelTextWidget then
					levelTextWidget.SetLocParams({
						Id = levelTextWidget.WidgetData.Text,
						Append = " " .. HomePanelPlayerInfos.Lvl
					})
				end

				local levelPointsTextWidget = contentWidget.WidgetBinding.GetSubWidgetByLabel("LevelPoints")

				if levelPointsTextWidget then
					levelPointsTextWidget.SetText(string.format("%.f/%.f", HomePanelPlayerInfos.XP, HomePanelPlayerInfos.LvlInfo.RequiredXP))
				end

				local rewardIconWidget = contentWidget.WidgetBinding.GetSubWidgetByLabel("RewardIcon")

				if rewardIconWidget then
					local quantityTextWidget = rewardIconWidget.WidgetBinding.GetSubWidgetByLabel("Quantity")

					if quantityTextWidget then
						local text = nil

						if HomePanelPlayerInfos.LvlInfo.Reward and HomePanelPlayerInfos.LvlInfo.Reward.LootBox and HomePanelPlayerInfos.LvlInfo.Reward.LootBox > 1 then
							text = "x " .. HomePanelPlayerInfos.LvlInfo.Reward.LootBox
						end

						quantityTextWidget.SetText(text)
					end
				end

				progressionMenu.WidgetTweener.Pause("FillingXP")
				progressionMenu.WidgetTweener.SetRatio("FillingXP", HomePanelPlayerInfos.XP / HomePanelPlayerInfos.LvlInfo.RequiredXP)
			end

			local lootBoxTextWidget = progressionMenu.WidgetBinding.GetSubWidgetByLabelPath({
				"LootBoxCount",
				"Text"
			})

			if lootBoxTextWidget then
				lootBoxTextWidget.SetText(tostring(HomePanelPlayerLootBoxCount))
			end

			local coinsTextWidget = progressionMenu.WidgetBinding.GetSubWidgetByLabelPath({
				"CoinsCount",
				"Text"
			})

			if coinsTextWidget then
				coinsTextWidget.SetText(LOCfloat(tostring(HomePanelPlayerCoinsCount)))
			end

			local playerCardImageWidget = progressionMenu.WidgetBinding.GetSubWidgetByLabel("PlayerCard")

			if playerCardImageWidget then
				local playerCardMediaIndex = _EngineFuncs[357](MAN_CARD, "GetCardTexture", PID_GetRealLocalPlayerID())

				playerCardImageWidget.SetTextureMediaIndex(playerCardMediaIndex)
			end
		end

		local challengeMenu = HomePanelWidgetInstance.WidgetBinding.GetSubWidgetByLabel("ChallengeMenu")

		if challengeMenu then
			challengeMenu.WidgetBinding.LocalIsVisible = false

			if false then
				local challenges = _EngineFuncs[357](MAN_PROGRESSION, "GetChallenges")

				if challenges then
					for k, v in pairs(challenges) do
						local itemInstance = challengeMenu.AddItemFromPattern("Default")
						itemInstance.ItemValue = k
						local titleTextWidget = itemInstance.WidgetBinding.GetSubWidgetByLabel("Title")

						titleTextWidget.SetText(LOC(v.TextLocID, v.Target))

						local gaugeWidget = itemInstance.WidgetBinding.GetSubWidgetByLabel("Gauge")
						gaugeWidget.Ratio = v.Value / v.Target
						local ratioTextWidget = itemInstance.WidgetBinding.GetSubWidgetByLabel("Ratio")

						ratioTextWidget.SetText(v.Value .. "/" .. v.Target)

						if v.Reward and v.Reward.XP then
							local rewardTextWidget = itemInstance.WidgetBinding.GetSubWidgetByLabel("RewardText")

							rewardTextWidget.SetText(tostring(v.Reward.XP) .. " " .. LOC("PROGRESSION_Xp"))
						end

						if v.Completed and v.RitualDone then
							itemInstance.WidgetTweener.Pause("Completed")
							itemInstance.WidgetTweener.SetRatio("Completed", 1)
						end
					end
				end
			end
		end

		HomePanelWidgetInstance.WidgetTweener.Play("Showing")
	end
end

function LIB_ARMORY_HideHomePanel()
	if IsShownHomePanel then
		IsShownHomePanel = false
		HomePanelWidgetInstance.WidgetBinding.LocalIsVisible = false
		local challengeMenu = HomePanelWidgetInstance.WidgetBinding.GetSubWidgetByLabel("ChallengeMenu")

		if challengeMenu then
			challengeMenu.ClearItems()
		end

		if HomePanelTotalXpToReward ~= nil then
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Sfx_MatchResult_Line_Progress")
		end

		HomePanelPendingCompletedChallengeToReward = nil
		HomePanelTotalXpToReward = nil
		HomePanelPlayerInfos = nil
		HomePanelPlayerLootBoxCount = nil
		HomePanelPlayerCoinsCount = nil
		CurrentRewardedPoints = nil
		CurrentNextLvlIndex = nil
		CurrentLvlInfo = nil
		CurrentXpPoints = nil
		CurrentLvl = nil
		NextLvlsInfos = nil
		TotalDurationToFillXPBars = nil
		ElapsedTimeInFillingXPBars = nil
	end
end

function LIB_ARMORY_UpdateHomePanel(referentialMatrix, dt)
	if IsShownHomePanel then
		if HomePanelWidgetInstance.WidgetTweener.IsCompleted("Showing") then
			HomePanelWidgetInstance.WidgetTweener.Reset("Showing")

			if false then
				local challengeMenu = HomePanelWidgetInstance.WidgetBinding.GetSubWidgetByLabel("ChallengeMenu")
				HomePanelPendingCompletedChallengeToReward = _EngineFuncs[357](MAN_PROGRESSION, "GetPendingCompletedChallengesToReward")
				HomePanelTotalXpToReward = 0

				for k, v in pairs(HomePanelPendingCompletedChallengeToReward) do
					if v.Reward and v.Reward.XP then
						HomePanelTotalXpToReward = HomePanelTotalXpToReward + v.Reward.XP
					end

					for _, item in pairs(challengeMenu.ScrollingItems) do
						if item.ItemValue == k then
							item.WidgetTweener.Play("Completed")
						end
					end
				end

				if HomePanelTotalXpToReward > 0 then
					CurrentRewardedPoints = 0
					CurrentNextLvlIndex = nil
					CurrentLvlInfo = HomePanelPlayerInfos.LvlInfo
					CurrentXpPoints = HomePanelPlayerInfos.XP
					CurrentLvl = HomePanelPlayerInfos.Lvl
					NextLvlsInfos = _EngineFuncs[357](MAN_PROGRESSION, "GetNextLvlInfos", CurrentLvl + 1, HomePanelTotalXpToReward)
					TotalDurationToFillXPBars = ProcessTotalDurationToFillXPBars(HomePanelTotalXpToReward, CurrentXpPoints, HomePanelPlayerInfos.LvlInfo, NextLvlsInfos, 5)
					TotalDurationToFillXPBars = math.max(TotalDurationToFillXPBars, 1)
					TotalDurationToFillXPBars = math.min(TotalDurationToFillXPBars, 10)
					ElapsedTimeInFillingXPBars = 0

					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_Line_Progress")
				else
					HomePanelPendingCompletedChallengeToReward = 0
					HomePanelTotalXpToReward = nil
				end

				_EngineFuncs[356](MAN_PROGRESSION, "ClearPendingCompletedChallengesToReward")
			end
		end

		if HomePanelTotalXpToReward then
			local progressionMenu = HomePanelWidgetInstance.WidgetBinding.GetSubWidgetByLabel("ProgressionMenu")
			local contentWidget = progressionMenu.WidgetBinding.GetSubWidgetByLabel("ProgressionContent")
			local sequenceProgressCursor = math.min(ElapsedTimeInFillingXPBars / TotalDurationToFillXPBars, 1)
			sequenceProgressCursor = EaseInOutQuad(sequenceProgressCursor, 0, 1, 1)
			local currentRewardPoints = sequenceProgressCursor * HomePanelTotalXpToReward
			local addedPoints = currentRewardPoints - CurrentRewardedPoints
			CurrentRewardedPoints = CurrentRewardedPoints + addedPoints
			CurrentXpPoints = CurrentXpPoints + addedPoints
			ElapsedTimeInFillingXPBars = ElapsedTimeInFillingXPBars + dt

			if CurrentLvlInfo.RequiredXP <= CurrentXpPoints then
				if CurrentLvlInfo.Reward then
					if CurrentLvlInfo.Reward.LootBox then
						HomePanelPlayerLootBoxCount = HomePanelPlayerLootBoxCount + CurrentLvlInfo.Reward.LootBox
						local lootBoxTextWidget = progressionMenu.WidgetBinding.GetSubWidgetByLabelPath({
							"LootBoxCount",
							"Text"
						})

						if lootBoxTextWidget then
							lootBoxTextWidget.SetText(tostring(HomePanelPlayerLootBoxCount))
						end
					end

					if CurrentLvlInfo.Reward.Coins then
						HomePanelPlayerCoinsCount = HomePanelPlayerCoinsCount + CurrentLvlInfo.Reward.Coins
						local coinsTextWidget = progressionMenu.WidgetBinding.GetSubWidgetByLabelPath({
							"CoinsCount",
							"Text"
						})

						if coinsTextWidget then
							coinsTextWidget.SetText(tostring(HomePanelPlayerCoinsCount))
						end
					end
				end

				local rewardIconWidget = contentWidget.WidgetBinding.GetSubWidgetByLabel("RewardIcon")

				if rewardIconWidget then
					local quantityTextWidget = rewardIconWidget.WidgetBinding.GetSubWidgetByLabel("Quantity")

					if quantityTextWidget then
						local text = nil

						if HomePanelPlayerInfos.LvlInfo.Reward and HomePanelPlayerInfos.LvlInfo.Reward.LootBox and HomePanelPlayerInfos.LvlInfo.Reward.LootBox > 1 then
							text = "x " .. HomePanelPlayerInfos.LvlInfo.Reward.LootBox
						end

						quantityTextWidget.SetText(text)
					end
				end

				CurrentXpPoints = CurrentXpPoints - CurrentLvlInfo.RequiredXP
				CurrentNextLvlIndex = CurrentNextLvlIndex and CurrentNextLvlIndex + 1 or 1
				CurrentLvlInfo = NextLvlsInfos[CurrentNextLvlIndex]
				CurrentLvl = CurrentLvl + 1
				local currentLevelTextWidget = contentWidget.WidgetBinding.GetSubWidgetByLabel("LevelText")

				currentLevelTextWidget.SetLocParams({
					Id = currentLevelTextWidget.WidgetData.Text,
					Append = " " .. CurrentLvl
				})

				local currentLevelNumberWidget = contentWidget.WidgetBinding.GetSubWidgetByLabel("Number")

				currentLevelNumberWidget.SetText(tostring(CurrentLvl))
				progressionMenu.WidgetTweener.Play("FullXP")
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_Line_Full")
			end

			local xpInLevel = contentWidget.WidgetBinding.GetSubWidgetByLabel("LevelPoints")

			xpInLevel.SetText(string.format("%.f / %.f", CurrentXpPoints, CurrentLvlInfo.RequiredXP))
			progressionMenu.WidgetTweener.SetRatio("FillingXP", CurrentXpPoints / CurrentLvlInfo.RequiredXP)
			_CScript.S090802837791674067141196023498570398(this.SndID, "Sfx_MatchResult_Line_Progress", sequenceProgressCursor * 100)

			if sequenceProgressCursor >= 1 then
				_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Sfx_MatchResult_Line_Progress")

				HomePanelPlayerInfos.LvlInfo = CurrentLvlInfo
				HomePanelPlayerInfos.XP = CurrentXpPoints
				HomePanelPlayerInfos.Lvl = CurrentLvl
				HomePanelPendingCompletedChallengeToReward = 0
				HomePanelTotalXpToReward = nil
				CurrentRewardedPoints = nil
				CurrentNextLvlIndex = nil
				CurrentMaxPoints = nil
				CurrentXpPoints = nil
				CurrentLvl = nil
				XpRequiredForNextLvls = nil
				TotalDurationToFillXPBars = nil
				ElapsedTimeInFillingXPBars = nil
			end
		end

		HomePanelWidgetInstance.UpdateState(dt)

		if referentialMatrix then
			HomePanelWidgetInstance.UpdateMatrix(referentialMatrix)
		end
	end
end

function ProcessTotalDurationToFillXPBars(totalRewardPoints, currentXpPoints, currentLvlInfo, nextLvlsInfos, timeToFillBar)
	local timeToFillAllRewardPoints = 0
	local remainingPoints = totalRewardPoints
	local pointsToRemove = currentLvlInfo.RequiredXP - currentXpPoints

	if remainingPoints > pointsToRemove then
		timeToFillAllRewardPoints = timeToFillAllRewardPoints + pointsToRemove / currentLvlInfo.RequiredXP * timeToFillBar
		remainingPoints = remainingPoints - pointsToRemove
	else
		timeToFillAllRewardPoints = timeToFillAllRewardPoints + remainingPoints / currentLvlInfo.RequiredXP * timeToFillBar
		remainingPoints = 0
	end

	if remainingPoints > 0 then
		for _, v in ipairs(nextLvlsInfos) do
			if v.RequiredXP < remainingPoints then
				timeToFillAllRewardPoints = timeToFillAllRewardPoints + timeToFillBar
				remainingPoints = remainingPoints - v.RequiredXP
			else
				timeToFillAllRewardPoints = timeToFillAllRewardPoints + remainingPoints / v.RequiredXP * timeToFillBar
				remainingPoints = 0

				break
			end
		end
	end

	return timeToFillAllRewardPoints
end
