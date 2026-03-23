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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_ARMORY.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_DATABASES_UTILS.LUA")

FADE_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FADE.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
GAME_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_SPAWN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SPAWN.LUA")
MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
MAN_CARD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_CARD.LUA")
MAN_HUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
MAN_DIALOG_BOXES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")
SUN = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\SUN.LUA")
WORLDAI = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MAN_PROGRESSION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PROGRESSION.LUA")
MAN_VOIP = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VOIP.LUA")
local DbEquipments = dofile(".\\DATA\\DATABASES\\DB_Equipments.lua")
WID_Armory = dofile(".\\DATA\\WIDGETS\\WID_Armory.lua")
GlobalMaxUpdateWidgetsToRenderByFrame = 1
IsLBE = _CScript.S06941634690973393223984402349857()

function NewCapsuleBuilder()
	local self = {
		SceneID = sceneID,
		Lua = nil,
		SceneMediaIndex = nil,
		MotionID = nil,
		IsExterior = nil,
		SpawnPosition = nil,
		UserNetID = nil,
		UserPlayerID = nil,
		IsVisible = false
	}

	function self.SpawnCapsule(isExtCapsule, playerID, userNetID, callback)
		if not self.SceneID then
			self.UserPlayerID = playerID
			self.UserNetID = userNetID
			local netName, templateName = nil
			self.SpawnPosition = Vector4(50000 + PID_GetPlayerSlot(playerID) * 5000)

			if isExtCapsule then
				netName = this.NetName .. ":CapsuleExt"
				templateName = this.CapsuleExtTemplateName
			else
				netName = this.NetName .. ":CapsuleInt"
				templateName = this.CapsuleIntTemplateName
			end

			if templateName then
				self.SceneID = InstanciateTemplate(this.World, netName, templateName, _FFILocalFuncs[151](self.SpawnPosition), nil, callback)
				self.IsExterior = isExtCapsule
			end
		end
	end

	function self.UnspawnCapsule()
		if self.SceneID then
			_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", self.SceneID)

			self.SceneID = nil
			self.Lua = nil
			self.SceneMediaIndex = nil
			self.MotionID = nil
			self.IsExterior = nil
			self.UserNetID = nil
			self.UserPlayerID = nil
		end
	end

	function self.OnCapsuleSpawned(sceneID, lua)
		self.Lua = lua
		self.SceneMediaIndex = LUA_GetSceneMediaIndex(lua)
		self.MotionID = LUA_GetMotionID(lua)

		_EngineFuncs[356](lua, "SetUserNetID", self.UserNetID)
	end

	function self.IsReady()
		return self.Lua ~= nil
	end

	function self.Update(dt)
		if not self.Lua then
			return
		end
	end

	function self.IsTransitioning()
		return false
	end

	function self.SetReferentialMatrix(capsuleReferentialMatrix)
		if self.Lua then
			_EngineFuncs[356](self.Lua, "SetReferentialMatrix", capsuleReferentialMatrix)
		end
	end

	function self.StartBuilding(capsuleReferentialMatrix)
		if not self.IsVisible then
			self.SetReferentialMatrix(capsuleReferentialMatrix)
			_EngineFuncs[356](self.Lua, "Show")

			self.IsVisible = true
		end
	end

	function self.StartDestroying()
		if self.IsVisible then
			_EngineFuncs[356](self.Lua, "Hide")

			self.IsVisible = false
		end
	end

	return self
end

local GadgetDatabase = {}
local GadgetDatabaseSize = 0
local WeaponDatabase = {}
local WeaponDatabaseSize = 0
local FamilyDatabase = nil
local PreloadedIdByEquipmentID = {}

function PreloadAI(object)
	this = object
	this.NetworkSimple = true
	MirrorLuaMediaIndex = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\MIRROR.LUA")

	PreloadTemplate(this, this.CapsuleExtTemplateName)
	PreloadTemplate(this, this.CapsuleIntTemplateName)

	for k, v in pairs(DbEquipments.DbElements) do
		if IsDbElementInThisVersion(v) and not v.SkipFromArmory then
			if v.IsGadget then
				PreloadedIdByEquipmentID[k] = PreloadTemplate(this, v.TemplateName, nil, OnEquipmentSpawned, OnEquipmentSpawnedSlave)
				GadgetDatabase[k] = v
				GadgetDatabaseSize = GadgetDatabaseSize + 1
			else
				WeaponDatabase[k] = v
				WeaponDatabaseSize = WeaponDatabaseSize + 1
			end
		end
	end

	WIDGET_PreloadWidgets(WID_Armory)

	return MediasToPreload
end

function InitAI(object)
	this = object
	this.NetworkSimple = true
	this.DefaultPanelTranslation = Vector4(0, -150, 0)
	this.MirrorPanelTranslation = Vector4(0, -300, 0)
	this.HelperWidgetHiddenOffset = Vector4(0, 200, 0)
	this.SelectPanelTitleTranslation = Vector4(0, 50)
	this.SelectPanelMenuTranslation = Vector4(0, -100)
	this.AutoOpen = this.AutoOpen
	this.ExitToMapPath = this.ExitToMapPath
	this.IsLockerRoom = this.IsLockerRoom
	this.LockerRoomSideHelperWidgetOffset = Vector4(0, -35, 20)
	this.LockerRoomUpHelperWidgetOffset = Vector4(0, -40, 20)
	this.LockerRoomUpHelperWidgetLocID = "ARMORY_Exit"
	this.LockerRoomTitleWidgetOffset = Vector4(0, -40, 30)
	this.LockerRoomHelperWidgetScale = 0.75
	this.LockerRoomTitleWidgetScale = 0.75
	local openingTweenData = {
		Time = 0.4,
		Keys = {
			T = {
				this.DefaultPanelTranslation,
				Vector4(),
				{
					"EaseOutCubic"
				}
			},
			MirrorT = {
				Vector4(),
				Vector4(),
				{
					"EaseOutCubic"
				}
			}
		}
	}
	this.OpeningTween = NewTweenPlayer(openingTweenData, nil, function (subject, keyValueTweenResults)
		this.CurrentPanelInstance.WidgetBinding.LocalMatrix = this.CurrentPanelInstance.PanelReferentialMatrix:Clone()

		if this.CurrentPanelInstance.Menu then
			this.CurrentPanelInstance.Menu.WidgetBinding.LocalMatrix.T = this.CurrentPanelInstance.Menu.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.T
		end

		local backgroundWidgetInstance = this.CapsuleReferentialRootWidgetInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.LockerRoomBackgroundWidgetData.Label)

		if backgroundWidgetInstance then
			backgroundWidgetInstance.WidgetBinding.LocalMatrix.T = backgroundWidgetInstance.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.T
		end

		local titleWidgetInstance = this.CurrentPanelInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.PanelTitleWidgetData.Label)

		if titleWidgetInstance then
			titleWidgetInstance.WidgetBinding.LocalMatrix.T = titleWidgetInstance.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.T
		end
	end)
	local switchOutTweenData = {
		Time = 0.35,
		Keys = {
			T = {
				Vector4(),
				this.DefaultPanelTranslation * 5,
				{
					"EaseOutCubic"
				}
			},
			MirrorT = {
				Vector4(),
				this.MirrorPanelTranslation,
				{
					"EaseOutCubic"
				}
			},
			TitleT = {
				Vector4(),
				this.HelperWidgetHiddenOffset,
				{
					"EaseOutCubic"
				}
			},
			TitleR = {
				0,
				-math.pi * 0.15,
				{
					"EaseOutCubic"
				}
			},
			TitleA = {
				1,
				0,
				{
					"EaseOutCubic"
				}
			}
		}
	}
	this.SwitchOutTween = NewTweenPlayer(switchOutTweenData, nil, function (subject, keyValueTweenResults)
		if this.PreviousPanelInstance.Menu then
			this.PreviousPanelInstance.Menu.WidgetBinding.LocalMatrix.T = this.PreviousPanelInstance.Menu.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.T
		end

		local titlePanelInstance = this.PreviousPanelInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.PanelTitleWidgetData.Label)

		if titlePanelInstance then
			if this.SwitchDirection == 0 then
				titlePanelInstance.WidgetBinding.LocalMatrix.T = titlePanelInstance.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.TitleT
			elseif this.SwitchDirection > 0 then
				SetWidgetRotationOffset(titlePanelInstance, keyValueTweenResults.TitleR)
			else
				SetWidgetRotationOffset(titlePanelInstance, -keyValueTweenResults.TitleR)
			end

			local titleTextWidget = titlePanelInstance.WidgetBinding.GetSubWidgetByLabel("Text")

			if titleTextWidget then
				titleTextWidget.UITransparencyAlpha = (titleTextWidget.WidgetData.UITransparencyAlpha or 1) * keyValueTweenResults.TitleA
			end
		end
	end)
	local switchInTweenData = {
		Time = 0.35,
		Keys = {
			T = {
				this.DefaultPanelTranslation,
				Vector4(),
				{
					"EaseOutCubic"
				}
			},
			MirrorT = {
				this.MirrorPanelTranslation,
				Vector4(),
				{
					"EaseOutCubic"
				}
			},
			TitleT = {
				this.HelperWidgetHiddenOffset,
				Vector4(),
				{
					"EaseOutCubic"
				}
			},
			TitleR = {
				math.pi * 0.25,
				0,
				{
					"EaseOutCubic"
				}
			},
			TitleA = {
				0,
				1,
				{
					"EaseOutCubic"
				}
			}
		}
	}
	this.SwitchInTween = NewTweenPlayer(switchInTweenData, nil, function (subject, keyValueTweenResults)
		this.CurrentPanelInstance.WidgetBinding.LocalMatrix = this.CurrentPanelInstance.PanelReferentialMatrix:Clone()

		if this.CurrentPanelInstance.Menu then
			this.CurrentPanelInstance.Menu.WidgetBinding.LocalMatrix.T = this.CurrentPanelInstance.Menu.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.T
		end

		local titlePanelInstance = this.CurrentPanelInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.PanelTitleWidgetData.Label)

		if titlePanelInstance then
			if this.SwitchDirection == 0 then
				titlePanelInstance.WidgetBinding.LocalMatrix.T = titlePanelInstance.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.TitleT
			elseif this.SwitchDirection > 0 then
				SetWidgetRotationOffset(titlePanelInstance, keyValueTweenResults.TitleR)
			else
				SetWidgetRotationOffset(titlePanelInstance, -keyValueTweenResults.TitleR)
			end

			local titleTextWidget = titlePanelInstance.WidgetBinding.GetSubWidgetByLabel("Text")

			if titleTextWidget then
				titleTextWidget.UITransparencyAlpha = (titleTextWidget.WidgetData.UITransparencyAlpha or 1) * keyValueTweenResults.TitleA
			end
		end
	end)
	local closingTweenData = {
		Time = 0.4,
		Keys = {
			T = {
				Vector4(),
				this.DefaultPanelTranslation,
				{
					"EaseOutCubic"
				}
			},
			MirrorT = {
				Vector4(),
				Vector4(),
				{
					"EaseOutCubic"
				}
			}
		}
	}
	this.ClosingTween = NewTweenPlayer(closingTweenData, nil, function (subject, keyValueTweenResults)
		if this.CurrentPanelInstance.Menu then
			this.CurrentPanelInstance.Menu.WidgetBinding.LocalMatrix.T = this.CurrentPanelInstance.Menu.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.T
		end

		local backgroundWidgetInstance = this.CapsuleReferentialRootWidgetInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.LockerRoomBackgroundWidgetData.Label)

		if backgroundWidgetInstance then
			backgroundWidgetInstance.WidgetBinding.LocalMatrix.T = backgroundWidgetInstance.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.T
		end

		local titleWidgetInstance = this.CurrentPanelInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.PanelTitleWidgetData.Label)

		if titleWidgetInstance then
			titleWidgetInstance.WidgetBinding.LocalMatrix.T = titleWidgetInstance.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.T
		end
	end)
	local itemSelectedIntroTweenData = {
		Time = 0.1,
		Keys = {
			MenuT = {
				Vector4(),
				this.SelectPanelMenuTranslation,
				{
					"EaseInOutCubic"
				}
			},
			TitleT = {
				Vector4(),
				this.SelectPanelTitleTranslation,
				{
					"EaseInOutCubic"
				}
			}
		}
	}
	this.ItemSelectedIntroTween = NewTweenPlayer(itemSelectedIntroTweenData, nil, function (subject, keyValueTweenResults)
		local menuWidgetInstance = this.CurrentPanelInstance.Menu
		menuWidgetInstance.WidgetBinding.LocalMatrix.T = menuWidgetInstance.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.MenuT
	end)
	local itemSelectedOutroTweenData = {
		Time = 0.1,
		Keys = {
			MenuT = {
				this.SelectPanelMenuTranslation,
				Vector4(),
				{
					"EaseInOutCubic"
				}
			},
			TitleT = {
				this.SelectPanelTitleTranslation,
				Vector4(),
				{
					"EaseInOutCubic"
				}
			}
		}
	}
	this.ItemSelectedOutroTween = NewTweenPlayer(itemSelectedOutroTweenData, nil, function (subject, keyValueTweenResults)
		local menuWidgetInstance = this.CurrentPanelInstance.Menu
		menuWidgetInstance.WidgetBinding.LocalMatrix.T = menuWidgetInstance.WidgetBinding.InitLocalMatrix.T + keyValueTweenResults.MenuT
	end)
	this.SelectedPanelIndex = 1
	this.CapsuleReferentialRootWidgetInstance = nil
	this.CurrentPanelInstance = nil
	this.PreviousPanelInstance = nil
	this.ContextHelpersWidgetInstance = nil
	this.AreHelpersShownOrShowing = false
	this.UserNetID = nil
	this.UserPlayerID = nil
	this.UserLua = nil
	this.UserIsMaster = nil
	this.UserMotionID = nil
	this.UserTeamID = nil
	this.TabletNetID = nil
	this.TabletLua = nil
	this.CapsuleReferentialMatrix = nil
	this.FakeCapsuleReferentialMatrix = nil
	this.UserReferentialMatrix = nil
	this.UserReferentialOrigin = nil
	this.CurrentUserLookRotation = 0
	this.CurrentDT = 0
	this.SwitchDirection = 0
	this.IsStickWaitingForRelease = {
		{},
		{}
	}
	this.CapsuleBuilder = NewCapsuleBuilder()
	this.LoadoutVersion = 0
	this.OpenCount = 0
	this.IsPlayerCardModified = false
	this.IsUserMaybeRespawning = false
	this.IsUserMaybeRespawningTimestamp = nil
	this.RespawningUserLua = nil
	this.IsUserInArmory = false
	this.RecylablePanelWidgets = {}
	this.IsInShopContextCounter = 0
	this.IsInBuyingSequenceLua = {}
	this.MemoryStateByMenuLabels = {}
	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039() .. "Armory")
	this.IsMainMenuOpened = _EngineFuncs[357](MAN_DIALOG_BOXES, "MDB_MainMenuOpened")

	_EngineFuncs[377](197, "OnMainMenuOpened")
	_EngineFuncs[377](198, "OnMainMenuClosed")

	this.SelectedCharacterTeamMediaMeshID = nil
	this.LeftGadgetEquipmentID = nil
	this.RightGadgetEquipmentID = nil
	this.PlayerCardIconID = nil
	this.PlayerCardBackgroundID = nil
	this.SelectedCharacterByFamily = nil
	this.SelectedSkinByEquipment = nil
	this.CharacterPlugID = nil
	this.CharacterSkinID = nil

	ProcessOrderedPanels()
	LIB_Init()
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](7, "UpdateRender")
	_EngineFuncs[377](263, "OnBeforeWorldDestroy")
	_EngineFuncs[377](289, "OnPlayerProgressionChanged")

	PlayerProgression = _EngineFuncs[352](this.World, 36)
	TargetCoinsCount = PlayerProgression.Coins
	CurrentCoinsCount = TargetCoinsCount
	PlayCoinsSequence = false
	PlayCoinsSequenceTime = nil
	PlayCoinsSequenceOriginCount = nil
	PlayCoinsSequenceCounterScale = 1

	SetState(0, "Closed")
	OnLuaEnd(function ()
		SetIsUserInArmory(false)
		UnspawnCapsule()
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)

		for k, v in pairs(this.RecylablePanelWidgets) do
			v.PanelWidget.Destroy()
		end

		if this.CapsuleReferentialRootWidgetInstance then
			this.CapsuleReferentialRootWidgetInstance.Destroy()
		end

		if this.UserIsMaster then
			if this.TeleportBackPosition then
				_EngineFuncs[356](MAN_HUD, "SetEquipmentSlotsVisible", true)
				_EngineFuncs[356](MAN_INTEL, "ForceHideIntels", false, "ARMORY")
				_EngineFuncs[356](SUN, "SetEnable", true)
			end

			if this.UserLua and IsOverriddenSpectatorHeadMatrix then
				IsOverriddenSpectatorHeadMatrix = nil

				_EngineFuncs[356](this.UserLua, "Body_SetOverriddenSpectatorHeadMatrix", nil)
			end
		end

		TrackExit()
	end)
end

function ProcessOrderedPanels()
	local orderedPanelsLabel = nil

	if this.IsLockerRoom then
		orderedPanelsLabel = {
			"EquipmentPanel",
			"CharacterPanel"
		}
	elseif IsLBE then
		orderedPanelsLabel = {
			"EquipmentPanel",
			"CharacterPanel",
			"CardPanel"
		}
	else
		orderedPanelsLabel = {
			"HomePanel",
			"EquipmentPanel",
			"CharacterPanel",
			"WeaponsCustoPanel",
			"HelmetAccessoriesPanel",
			"CardPanel",
			"ExitPanel"
		}
	end

	if _EngineFuncs[357](GAME_MANAGER, "IsEquipmentPanelForbidden") then
		for k, v in ipairs(orderedPanelsLabel) do
			if v == "EquipmentPanel" then
				table.remove(orderedPanelsLabel, k)

				this.SelectedPanelIndex = math.min(this.SelectedPanelIndex, #orderedPanelsLabel)

				break
			end
		end
	end

	if _EngineFuncs[357](GAME_MANAGER, "IsCharacterPanelForbidden") then
		for k, v in ipairs(orderedPanelsLabel) do
			if v == "CharacterPanel" then
				table.remove(orderedPanelsLabel, k)

				this.SelectedPanelIndex = math.min(this.SelectedPanelIndex, #orderedPanelsLabel)

				break
			end
		end
	end

	this.OrderedPanelsData = {}

	if orderedPanelsLabel then
		for _, label in pairs(orderedPanelsLabel) do
			for _, data in pairs(this.PanelsMenuData) do
				if data.Label == label then
					table.insert(this.OrderedPanelsData, data)

					break
				end
			end
		end
	end
end

function OnPlayerProgressionChanged(playerProgression)
	PlayerProgression = playerProgression

	if this.CapsuleReferentialRootWidgetInstance then
		TargetCoinsCount = playerProgression.Coins
		PlayCoinsSequenceTime = 0
		PlayCoinsSequence = true
		PlayCoinsSequenceOriginCount = CurrentCoinsCount
	else
		TargetCoinsCount = playerProgression.Coins
		CurrentCoinsCount = TargetCoinsCount
	end
end

function OnMainMenuOpened()
	this.IsMainMenuOpened = true
end

function OnMainMenuClosed()
	this.IsMainMenuOpened = false
end

function UpdateRender()
	WIDGET_UpdateWidgetsToRender()
end

function SetIsUserInArmory(isUserInArmory)
	if isUserInArmory == nil then
		isUserInArmory = false
	end

	if isUserInArmory ~= this.IsUserInArmory then
		local userLua = this.UserLua

		if not userLua and this.UserNetID then
			userLua = _EngineFuncs[162](this.UserNetID)
		end

		if userLua then
			_EngineFuncs[356](userLua, "NotifyIsInArmory", isUserInArmory)
		end

		if this.UserPlayerID then
			if isUserInArmory then
				_EngineFuncs[387](286, this.UserPlayerID, PID_IsRealLocalPlayer(this.UserPlayerID))
			else
				_EngineFuncs[387](287, this.UserPlayerID, PID_IsRealLocalPlayer(this.UserPlayerID))
			end
		end

		this.IsUserInArmory = isUserInArmory
	end
end

function UpdateAI()
	CurrentFrameCount = _CScript.S09170199977691478543139802349857039842()
	this.CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001
	local userPosition = nil

	if this.UserNetID then
		local userLua = _EngineFuncs[162](this.UserNetID)

		if userLua then
			local headmat = _EngineFuncs[352](userLua, 7)

			if headmat then
				userPosition = headmat.T
			end
		end
	end

	if this.IsLockerRoom then
		SetIsUserInArmory(NetProxy.IsOpened)
	elseif userPosition and this.CapsuleBuilder.SpawnPosition then
		local distanceFromArmory = (userPosition - this.CapsuleBuilder.SpawnPosition):Norm()

		if distanceFromArmory < 1000 then
			SetIsUserInArmory(true)
		else
			SetIsUserInArmory(false)
		end
	end

	local referentialOffset = Vector4(0, 0, 0, 1)
	local menuOffset = Vector4()

	if INPUT_IsCursorMode() then
		referentialOffset = Vector4(0, 4, -20, 1)
		menuOffset = Vector4(0, -3, 15)
	end

	if this.UserIsMaster then
		LIB_ARMORY_SetParams(this.UserLua, this.CurrentPanelInstance, referentialOffset)
	end

	LIB_Update()

	if this.IsUserMaybeRespawning then
		local userLua = _EngineFuncs[162](this.UserNetID)

		if userLua and userLua ~= this.RespawningUserLua then
			if not IsInStates(0, "Closed") then
				_EngineFuncs[356](userLua, "DisableThrust", true)
				_EngineFuncs[356](userLua, "SetBind", true, "Armory")

				if not this.IsLockerRoom then
					_EngineFuncs[356](MAN_HUD, "SetEquipmentSlotsVisible", false)
					_EngineFuncs[356](userLua, "HideMasterHelmet", true)
				end
			end

			SetUserLua(userLua)

			this.IsCharacterRespawning = false
		elseif _CScript.S09231836102136961342571202349857039() - this.IsUserMaybeRespawningTimestamp > 2500 and not this.IsCharacterRespawning then
			_EngineFuncs[359](this.World, "WORLD_AI_RegisterDestroy", this.SceneId)
		end
	end

	if this.AutoOpen and this.UserIsMaster and this.OpenCount == 0 and TryOpenArmory() then
		this.AutoOpen = false
	end

	_CScript.S07370095462542705278295602349857("Armory:MenuHandling")

	if not IsInStates(0, "Closed") and this.UserLua and this.UserIsMaster and _EngineFuncs[352](this.UserLua, 7) and not this.IsUserMaybeRespawning then
		_CScript.S07370095462542705278295602349857("Armory:UpdateReferential")

		this.UserReferentialMatrix = ComputeUserReferentialDamping(this.CurrentDT)

		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Armory:UpdateInput")
		_CScript.S07370095462542705278295602349857("Armory:ComputeInput")

		local controllerInput = ComputeControllerInput(this.UserLua, this.UserMotionID)
		local pauseControl = _CScript.S095209712121016804594074023498570398425146325278() ~= 0 or this.IsMainMenuOpened or INPUT_IsPadMode() and this.TabletLua and _EngineFuncs[357](this.TabletLua, "IsOpened")

		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Armory:ApplyInputOnCurrent")

		if this.CurrentPanelInstance and this.CurrentPanelInstance.Menu and this.CurrentPanelInstance.Menu.UpdateInput then
			if IsInStates(0, "Opened", "ItemSelected") then
				this.CurrentPanelInstance.Menu.UpdateInput(this.CurrentDT, this.UserLua, controllerInput, pauseControl)
			else
				this.CurrentPanelInstance.Menu.UpdateInput(this.CurrentDT, this.UserLua, controllerInput, true)
			end
		end

		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Armory:ApplyInputOnPrevious")

		if this.PreviousPanelInstance and this.PreviousPanelInstance.Menu and this.PreviousPanelInstance.Menu.UpdateInput then
			this.PreviousPanelInstance.Menu.UpdateInput(this.CurrentDT, this.UserLua, {})
		end

		if INPUT_IsCursorMode() and this.ContextHelpersWidgetInstance then
			this.ContextHelpersWidgetInstance.UpdateInput(this.CurrentDT, this.UserLua, controllerInput, pauseControl)
		end

		_CScript.S0739085425373811416208320234985()
		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Armory:UpdateHelpers")
		UpdateHelpers(this.CurrentDT)
		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Armory:SpeakingPlayers")
		UpdateSpeakingPlayers(this.CurrentDT)
		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Armory:UpdateState")
		StateUpdate[0]()
		_CScript.S0739085425373811416208320234985()

		if this.IsLockerRoom and not _EngineFuncs[357](MAN_VAR, "GetPlayerInLockerRoom", this.UserPlayerID) then
			TryCloseArmory()
		end
	end

	_CScript.S0739085425373811416208320234985()

	if this.CapsuleReferentialMatrix then
		this.CapsuleBuilder.Update(this.CurrentDT)
	end

	if this.CapsuleReferentialRootWidgetInstance then
		UpdateCoinsSequence(this.CurrentDT)

		if this.CurrentPanelInstance and this.CurrentPanelInstance.UserReferentialWidget then
			capsuleToUserReferentialTranslation = _FFILocalFuncs[159](this.CurrentPanelInstance.WidgetBinding.GlobalMatrix) * (this.UserReferentialMatrix.T - this.CapsuleReferentialMatrix.T)
			this.CurrentPanelInstance.UserReferentialWidget.WidgetBinding.LocalMatrix.T = capsuleToUserReferentialTranslation + menuOffset
		end

		_CScript.S07370095462542705278295602349857("Armory:WidgetUpdateState")
		this.CapsuleReferentialRootWidgetInstance.UpdateState(this.CurrentDT)
		_CScript.S0739085425373811416208320234985()
		_CScript.S07370095462542705278295602349857("Armory:WidgetUpdateMatrix")

		local matrix = this.CapsuleReferentialMatrix:Clone()
		matrix.T = matrix * referentialOffset

		this.CapsuleReferentialRootWidgetInstance.UpdateMatrix(matrix)
		_CScript.S0739085425373811416208320234985()
	end

	if NetProxy then
		if _CScript.S06640856874094908125333102349857039842(this.NetID) then
			NetProxy.IsOpened = not IsInStates(0, "Closed") and not IsInStates(0, "Closing")
			NetProxy.IsClosing = IsInStates(0, "Closing") or false
			NetProxy.UserNetId = this.UserNetID
			NetProxy.FakeCapsuleReferentialMatrix = this.FakeCapsuleReferentialMatrix
			NetProxy.TeleportBackPosition = this.TeleportBackPosition
		else
			if NetProxy.LoadoutVersion and this.LoadoutVersion < NetProxy.LoadoutVersion then
				SyncLoadoutFromNetProxy(NetProxy.Loadout, NetProxy.LoadoutOwner)

				this.LoadoutVersion = NetProxy.LoadoutVersion
			end

			local previousUserLua = this.UserLua

			SetUserNetID(NetProxy.UserNetId)

			if this.TeleportBackPosition == nil and NetProxy.TeleportBackPosition ~= nil or NetProxy.TeleportBackPosition == nil and this.TeleportBackPosition ~= nil or this.TeleportBackPosition ~= NetProxy.TeleportBackPosition or previousUserLua ~= this.UserLua then
				this.TeleportBackPosition = NetProxy.TeleportBackPosition
			end

			if this.CapsuleBuilder.IsVisible ~= (NetProxy.IsOpened or NetProxy.IsClosing) then
				if NetProxy.IsOpened then
					this.CapsuleReferentialMatrix = NetProxy.FakeCapsuleReferentialMatrix:Clone()
					this.FakeCapsuleReferentialMatrix = NetProxy.FakeCapsuleReferentialMatrix:Clone()

					if this.CapsuleBuilder.IsReady() then
						this.CapsuleBuilder.StartBuilding(this.CapsuleReferentialMatrix)
					end
				elseif not NetProxy.IsClosing then
					this.CapsuleBuilder.StartDestroying()
				end
			end

			if this.CapsuleBuilder.IsVisible or this.CapsuleBuilder.IsTransitioning() then
				if this.UserLua then
					IsOverriddenSpectatorHeadMatrix = true

					_EngineFuncs[356](this.UserLua, "Body_SetOverriddenSpectatorHeadMatrix", this.FakeCapsuleReferentialMatrix)
				end
			elseif this.UserLua and IsOverriddenSpectatorHeadMatrix then
				IsOverriddenSpectatorHeadMatrix = nil

				_EngineFuncs[356](this.UserLua, "Body_SetOverriddenSpectatorHeadMatrix", nil)
			end
		end
	end
end

function SaveLoadout(fromCharacterSelection)
	local loadout = {
		LeftGadgetEquipmentID = this.LeftGadgetEquipmentID,
		RightGadgetEquipmentID = this.RightGadgetEquipmentID,
		CharacterTeamMediaMeshID = this.SelectedCharacterTeamMediaMeshID,
		SelectedCharacterByFamily = this.SelectedCharacterByFamily,
		SelectedSkinByEquipment = this.SelectedSkinByEquipment,
		CharacterPlugID = this.CharacterPlugID,
		CharacterSkinID = this.CharacterSkinID
	}

	_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "Loadout", loadout)

	if this.UserLua then
		_EngineFuncs[356](this.UserLua, "INVENTORY_SetLoadout", loadout)
	end

	this.LoadoutVersion = this.LoadoutVersion + 1
	NetProxy.Loadout = {
		LeftEquipment = this.LeftGadgetEquipmentID,
		RightEquipment = this.RightGadgetEquipmentID,
		CharacterTeamMediaMeshID = this.SelectedCharacterTeamMediaMeshID
	}
	NetProxy.LoadoutVersion = this.LoadoutVersion
	NetProxy.LoadoutOwner = this.UserNetID

	if this.IsPlayerCardModified then
		_EngineFuncs[356](MAN_CARD, "UpdateCardNetworked")
	end
end

function SyncLoadoutFromNetProxy(netProxyLoadout, userNetId)
	return
end

function LoadLoadout()
	local loadout = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "Loadout")

	if loadout then
		this.SelectedCharacterTeamMediaMeshID = loadout.CharacterTeamMediaMeshID
		this.SelectedCharacterByFamily = loadout.SelectedCharacterByFamily
		this.SelectedSkinByEquipment = loadout.SelectedSkinByEquipment
		this.CharacterPlugID = loadout.CharacterPlugID
		this.CharacterSkinID = loadout.CharacterSkinID
		this.LeftGadgetEquipmentID = loadout.LeftGadgetEquipmentID
		this.RightGadgetEquipmentID = loadout.RightGadgetEquipmentID
	end

	if not _EngineFuncs[357](GAME_MANAGER, "IsCharacterPanelForbidden") and not this.SelectedCharacterTeamMediaMeshID then
		this.SelectedCharacterTeamMediaMeshID = _EngineFuncs[357](this.UserLua, "this", "CharacterTeamMediaMeshID")
	end

	if not _EngineFuncs[357](GAME_MANAGER, "IsEquipmentPanelForbidden") then
		local leftSlot = _EngineFuncs[357](this.UserLua, "Slots", 4)

		if leftSlot and leftSlot.objectLua then
			this.LeftGadgetEquipmentID = _EngineFuncs[357](leftSlot.objectLua, "this", "WeaponID")
		end

		local rightSlot = _EngineFuncs[357](this.UserLua, "Slots", 3)

		if rightSlot and rightSlot.objectLua then
			this.RightGadgetEquipmentID = _EngineFuncs[357](rightSlot.objectLua, "this", "WeaponID")
		end
	end

	local cardInfos = _EngineFuncs[357](MAN_CARD, "GetCardInfos")

	if cardInfos then
		this.PlayerCardIconID = cardInfos.Icon
		this.PlayerCardBackgroundID = cardInfos.Background
	end
end

function OnBeforeWorldDestroy()
	if not IsInStates(0, "Closed") and not IsInStates(0, "Closing") and not IsInStates(0, "Opening") then
		SaveLoadout()
	end
end

function NotifyCharacterIsRespawning(fromNet)
	if not fromNet then
		_EngineFuncs[156](-1, this.NetID, "NotifyCharacterIsRespawning", true)
	end

	this.IsCharacterRespawning = true
end

function OnCharacterSelected(characterFamilyID, teamMediaMeshID, lua, isNew)
	if not this.SelectedCharacterByFamily then
		this.SelectedCharacterByFamily = {}
	end

	this.SelectedCharacterByFamily[characterFamilyID] = teamMediaMeshID

	if isNew then
		_EngineFuncs[356](MAN_PROGRESSION, "SetSeenReward", "CharacterMeshes", teamMediaMeshID)
	end

	local characterMenu = GetPanelMenuByLabel(this.CurrentPanelInstance, "CharacterMenu")

	if characterMenu then
		for _, v in pairs(characterMenu.ScrollingItems) do
			if v.ItemValue == characterFamilyID then
				local mainTemplateInstance = v.GetMainTemplateWidgetInstance()

				if mainTemplateInstance then
					mainTemplateInstance.OverideParameters.Objects[1].DefaultCharacterMeshID = teamMediaMeshID

					if mainTemplateInstance.Lua then
						if mainTemplateInstance.Lua ~= lua then
							_EngineFuncs[356](mainTemplateInstance.Lua, "SelectCharacterMeshID", teamMediaMeshID)
						end

						if isNew then
							_EngineFuncs[356](mainTemplateInstance.Lua, "OnCharacterMeshSeen", teamMediaMeshID)
						end
					end
				end
			end
		end
	end
end

function OnCharacterValidated(teamMediaMeshID, skinID, lua)
	if this.IsUserMaybeRespawning then
		return
	end

	if IsInStates(0, "Switch", "Closing", "ItemSelectedOutro") then
		return
	end

	local isNewCharacter = false

	if this.SelectedCharacterTeamMediaMeshID ~= teamMediaMeshID then
		if LIB_ARMORY_IsPlayingCharacterSelectedSequence() and not LIB_ARMORY_IsPlayingCharacterSelectedShortSequence() then
			return
		end

		if this.LastCharacterValidatedTimestamp and _CScript.S09231836102136961342571202349857039() - this.LastCharacterValidatedTimestamp < 1500 then
			return
		end

		if this.IsLockerRoom then
			local playerInLockerRoom = _EngineFuncs[357](MAN_VAR, "GetPlayerInLockerRoom", this.UserPlayerID)

			if not playerInLockerRoom then
				return
			end

			if playerInLockerRoom.AutoKickRemainingTime and playerInLockerRoom.AutoKickRemainingTime < 500 then
				return
			end
		end

		isNewCharacter = true
		this.SelectedCharacterTeamMediaMeshID = teamMediaMeshID
		this.LastCharacterValidatedTimestamp = _CScript.S09231836102136961342571202349857039()

		SaveLoadout(true)

		local characterMenu = GetPanelMenuByLabel(this.CurrentPanelInstance, "CharacterMenu")

		if characterMenu then
			RefreshUsedCharacterItem(characterMenu)
		end

		NotifyCharacterIsRespawning()
		_EngineFuncs[356](lua, "OnHandUngrab")

		local contextInHands = _EngineFuncs[357](this.UserLua, "GetContextInHands")
		local contextAim = _EngineFuncs[357](this.UserLua, "GetContextAim")
		local sceneMediaIndex = LUA_GetSceneMediaIndex(this.UserLua)

		_EngineFuncs[359](MAN_VAR, "SetPlayerPreviousIKState", this.UserPlayerID, _EngineFuncs[442](sceneMediaIndex))
		_EngineFuncs[356](MAN_SPAWN, "RespawnMasterPlayer", {
			ArmoryNetID = this.NetID,
			ContextInHands = contextInHands,
			ContextAim = contextAim
		}, this.UserReferentialMatrix.T)
	elseif LIB_ARMORY_IsPlayingCharacterSelectedSequence() and not LIB_ARMORY_IsPlayingCharacterSelectedShortSequence() then
		return
	end

	if not this.IsLockerRoom and this.CurrentPanelInstance.WidgetBinding.Label == "CharacterPanel" then
		LIB_ARMORY_PlayCharacterSelectedSequence(teamMediaMeshID, not isNewCharacter)
	end

	return true
end

function OnPlayerCardIconValidated(tabletLua, resourceId)
	if IsInStates(0, "Switch", "Closing", "ItemSelectedOutro") then
		return
	end

	local iconMenu = GetPanelMenuByLabel(this.CurrentPanelInstance, "CardIconMenu")

	if not iconMenu then
		return
	end

	LIB_ARMORY_PlayCardIconSelectedSequence(tabletLua, resourceId)

	this.IsPlayerCardModified = true
	this.PlayerCardIconID = resourceId

	RefreshUsedPlayerCardIconItem(iconMenu)

	return true
end

function OnPlayerCardBackgroundValidated(tabletLua, resourceId)
	if IsInStates(0, "Switch", "Closing", "ItemSelectedOutro") then
		return
	end

	local backgroundMenu = GetPanelMenuByLabel(this.CurrentPanelInstance, "CardBackgroundMenu")

	if not backgroundMenu then
		return
	end

	LIB_ARMORY_PlayCardBackgroundSelectedSequence(tabletLua, resourceId)

	this.IsPlayerCardModified = true
	this.PlayerCardBackgroundID = resourceId

	RefreshUsedPlayerCardBackgroundItem(backgroundMenu)

	return true
end

function OnCharacterItemSelected(widget, isSelected)
	if not isSelected then
		local newCharacterMeshIDs = nil
		local mainTemplateInstance = widget.GetMainTemplateWidgetInstance()

		if mainTemplateInstance and mainTemplateInstance.Lua then
			local grabbedDuration = _EngineFuncs[357](mainTemplateInstance.Lua, "LastGrabbedDuration")

			if grabbedDuration and grabbedDuration > 0.25 then
				newCharacterMeshIDs = _EngineFuncs[357](mainTemplateInstance.Lua, "GetNewCharacterMeshIDs")
			end
		end

		if newCharacterMeshIDs and #newCharacterMeshIDs > 0 then
			_EngineFuncs[356](MAN_PROGRESSION, "SetSeenAll", "CharacterMeshes", newCharacterMeshIDs)

			for _, v in pairs(widget.WidgetBinding.ParentWidget.ScrollingItems) do
				if v.ItemValue == widget.ItemValue then
					local mainTemplateInstance = v.GetMainTemplateWidgetInstance()

					if mainTemplateInstance and mainTemplateInstance.Lua then
						for _, meshID in ipairs(newCharacterMeshIDs) do
							_EngineFuncs[356](mainTemplateInstance.Lua, "OnCharacterMeshSeen", meshID)
						end
					end
				end
			end
		end
	end
end

function OnNewItemSelected(widget, isSelected)
	if isSelected then
		local itemID = widget.ItemValue

		for _, v in pairs(widget.WidgetBinding.ParentWidget.ScrollingItems) do
			if v.ItemValue == itemID then
				local mainTemplateInstance = v.GetMainTemplateWidgetInstance()

				if mainTemplateInstance then
					mainTemplateInstance.OverideParameters.Objects[1].IsNew = nil

					if mainTemplateInstance.Lua then
						_EngineFuncs[356](mainTemplateInstance.Lua, "SetIsNew", false)
					end
				end
			end
		end
	end
end

function OnNewPlayerCardIconSelected(widget, isSelected)
	if isSelected then
		_EngineFuncs[356](MAN_PROGRESSION, "SetSeenReward", "CardIcons", widget.ItemValue)
	end

	OnNewItemSelected(widget, isSelected)
end

function OnNewPlayerCardBackgroundSelected(widget, isSelected)
	if isSelected then
		_EngineFuncs[356](MAN_PROGRESSION, "SetSeenReward", "CardBackgrounds", widget.ItemValue)
	end

	OnNewItemSelected(widget, isSelected)
end

function OnNewCharacterSkinSelected(widget, isSelected)
	if isSelected then
		_EngineFuncs[356](MAN_PROGRESSION, "SetSeenReward", "Skins", widget.ItemValue)
	end

	OnNewItemSelected(widget, isSelected)
end

function OnNewCharacterPlugSelected(widget, isSelected)
	if isSelected then
		_EngineFuncs[356](MAN_PROGRESSION, "SetSeenReward", "Plugs", widget.ItemValue)
	end

	OnNewItemSelected(widget, isSelected)
end

function OnNewEquipmentSkinSelected(widget, isSelected)
	if isSelected then
		local menuWidgetLabel = widget.WidgetBinding.ParentWidget.WidgetBinding.Label
		local equipmentID = tonumber(string.sub(menuWidgetLabel, string.len("EquipmentSkinMenu") + 1))

		_EngineFuncs[356](MAN_PROGRESSION, "SetSeenReward", "EquipmentSkins", widget.ItemValue)
	end

	OnNewItemSelected(widget, isSelected)
end

function OnEquipmentValidated(tabletLua, handSide, equipmentID, skinID, equipmentLua)
	if IsInStates(0, "Switch", "Closing", "ItemSelectedOutro") then
		return
	end

	local equipmentMenu = GetPanelMenuByLabel(this.CurrentPanelInstance, "EquipmentMenu")

	if not equipmentMenu then
		return
	end

	local doSwitch = false

	if handSide == 1 then
		if this.LeftGadgetEquipmentID == equipmentID then
			return false
		elseif this.RightGadgetEquipmentID == equipmentID then
			this.RightGadgetEquipmentID = this.LeftGadgetEquipmentID
			doSwitch = true
			local userSlot = _EngineFuncs[357](this.UserLua, "Slots", 3)

			if userSlot and userSlot.objectLua then
				_EngineFuncs[356](this.UserLua, "attachToSlot", 4, userSlot.objectLua, false, true)
			end

			LIB_ARMORY_PlayHelperSlotsSelectedSequence(1)
			LIB_ARMORY_PlayHelperSlotsSelectedSequence(2, 0.5)
		end

		this.LeftGadgetEquipmentID = equipmentID
	elseif handSide == 2 then
		if this.RightGadgetEquipmentID == equipmentID then
			return false
		elseif this.LeftGadgetEquipmentID == equipmentID then
			this.LeftGadgetEquipmentID = this.RightGadgetEquipmentID
			doSwitch = true
			local userSlot = _EngineFuncs[357](this.UserLua, "Slots", 4)

			if userSlot and userSlot.objectLua then
				_EngineFuncs[356](this.UserLua, "attachToSlot", 3, userSlot.objectLua, false, true)
			end

			LIB_ARMORY_PlayHelperSlotsSelectedSequence(2)
			LIB_ARMORY_PlayHelperSlotsSelectedSequence(1, 0.5)
		end

		this.RightGadgetEquipmentID = equipmentID
	end

	if not doSwitch then
		local preloadId = PreloadedIdByEquipmentID[equipmentID]

		if preloadId then
			local matrix = this.UserReferentialMatrix:Clone()
			matrix.T = matrix.T + matrix.K * 1000

			InstanciateTemplateNet(this.World, preloadId, matrix)
		end

		LIB_ARMORY_PlayHelperSlotsSelectedSequence(handSide)
	end

	RefreshUsedEquipmentItem(equipmentMenu)
	SaveLoadout()

	return true
end

function OnEquipmentSpawned(sceneID, lua)
	local weaponID = _EngineFuncs[357](lua, "this", "WeaponID")
	local slot = nil

	if weaponID == this.LeftGadgetEquipmentID then
		slot = 4
	elseif weaponID == this.RightGadgetEquipmentID then
		slot = 3
	end

	if slot then
		local userSlot = _EngineFuncs[357](this.UserLua, "Slots", slot)

		if userSlot and userSlot.objectLua then
			local sceneId = _EngineFuncs[357](userSlot.objectLua, "this", "SceneId")

			_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", sceneId)
		end

		_EngineFuncs[356](this.UserLua, "attachToSlot", slot, lua, false)

		if this.IsLockerRoom then
			_EngineFuncs[356](lua, "EQUIPMENT_ApplyRespawnCooldown")
		end
	else
		_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", sceneID)
	end
end

function OnEquipmentSpawnedSlave(sceneID, lua)
	return
end

function OnEquipmentSkinValidated(tabletLua, handSide, equipmentID, equipmentSkinID, equipmentLua)
	if IsInStates(0, "Switch", "Closing", "ItemSelectedOutro") then
		return
	end

	if this.CurrentPanelInstance then
		local equipmentSkinSelectedWidget = this.CurrentPanelInstance.WidgetBinding.GetSubWidgetByLabel("EquipmentSkinSelected")

		if equipmentSkinSelectedWidget then
			local fbxWidget = equipmentSkinSelectedWidget.WidgetBinding.GetSubWidgetByLabel("Fbx")

			if fbxWidget then
				local skinID = equipmentSkinID and _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "EquipmentSkins", equipmentSkinID, "SkinID")

				fbxWidget.SetSkinID(skinID)
			end

			equipmentSkinSelectedWidget.WidgetTweener.Play("Change")
		end
	end

	local equipmentSkinMenu = GetPanelMenuByLabel(this.CurrentPanelInstance, "EquipmentSkinMenu" .. equipmentID)

	if not equipmentSkinMenu then
		return
	end

	if not this.SelectedSkinByEquipment then
		this.SelectedSkinByEquipment = {}
	end

	this.SelectedSkinByEquipment[equipmentID] = equipmentSkinID

	RefreshUsedEquipmentSkinItem(equipmentSkinMenu)
	SaveLoadout()

	return true
end

function OnCharacterSkinValidated(teamMediaMeshID, skinID, lua)
	local characterSkinMenu = GetPanelMenuByLabel(this.CurrentPanelInstance, "CharacterSkinMenu")

	if not characterSkinMenu then
		return
	end

	this.CharacterSkinID = skinID

	RefreshUsedCharacterSkinItem(characterSkinMenu)
	SaveLoadout()
end

function OnCharacterPlugValidated(tabletLua, handSide, plugID)
	if IsInStates(0, "Switch", "Closing", "ItemSelectedOutro") then
		return
	end

	local characterPlugMenu = GetPanelMenuByLabel(this.CurrentPanelInstance, "CharacterPlugMenu")

	if not characterPlugMenu then
		return
	end

	this.CharacterPlugID = plugID

	RefreshUsedCharacterPlugItem(characterPlugMenu)
	SaveLoadout()

	return true
end

function RefreshUsedEquipmentSkinItem(menuWidgetInstance)
	local equipmentID = tonumber(string.sub(menuWidgetInstance.WidgetBinding.Label, string.len("EquipmentSkinMenu") + 1))
	local skinID = this.SelectedSkinByEquipment and this.SelectedSkinByEquipment[equipmentID] or nil

	for _, v in pairs(menuWidgetInstance.ScrollingItems) do
		if v.ItemValue == skinID then
			v.SetIsUsed(true)
		else
			v.SetIsUsed(false)
		end
	end
end

function RefreshUsedCharacterSkinItem(menuWidgetInstance)
	local skinID = this.CharacterSkinID

	for _, v in pairs(menuWidgetInstance.ScrollingItems) do
		if v.ItemValue == skinID then
			v.SetIsUsed(true)
		else
			v.SetIsUsed(false)
		end
	end
end

function RefreshUsedEquipmentItem(menuWidgetInstance)
	for _, v in pairs(menuWidgetInstance.ScrollingItems) do
		if v.ItemValue == this.LeftGadgetEquipmentID then
			v.SetIsUsed(true, 4)
		elseif v.ItemValue == this.RightGadgetEquipmentID then
			v.SetIsUsed(true, 3)
		else
			v.SetIsUsed(false)
		end
	end
end

function RefreshUsedCharacterItem(menuWidgetInstance)
	local selectedCharacterTeamMediaMeshParam = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", this.SelectedCharacterTeamMediaMeshID)
	local selectedTeamMediaFamilyID = selectedCharacterTeamMediaMeshParam and selectedCharacterTeamMediaMeshParam.TeamMediaFamilyID

	for _, v in pairs(menuWidgetInstance.ScrollingItems) do
		local characterTeamMediaFamilyID = v.ItemValue

		if characterTeamMediaFamilyID == selectedTeamMediaFamilyID then
			v.SetIsUsed(true, this.SelectedCharacterTeamMediaMeshID)
		else
			v.SetIsUsed(false)
		end
	end
end

function RefreshUsedPlayerCardIconItem(menuWidgetInstance)
	for _, v in pairs(menuWidgetInstance.ScrollingItems) do
		local cardResourceId = v.ItemValue

		if cardResourceId == this.PlayerCardIconID then
			v.SetIsUsed(true)
		else
			v.SetIsUsed(false)
		end
	end
end

function RefreshUsedPlayerCardBackgroundItem(menuWidgetInstance)
	for _, v in pairs(menuWidgetInstance.ScrollingItems) do
		local cardResourceId = v.ItemValue

		if cardResourceId == this.PlayerCardBackgroundID then
			v.SetIsUsed(true)
		else
			v.SetIsUsed(false)
		end
	end
end

function RefreshUsedCharacterPlugItem(menuWidgetInstance)
	local plugID = this.CharacterPlugID

	for _, v in pairs(menuWidgetInstance.ScrollingItems) do
		if v.ItemValue == plugID then
			v.SetIsUsed(true)
		else
			v.SetIsUsed(false)
		end
	end
end

function Teleport(teleportBack)
	local shadow = _EngineFuncs[352](WORLDAI, 34)
	local playerMatrix = _FFILocalFuncs[78](_EngineFuncs[352](this.UserLua, 13))
	local headMatrix = _EngineFuncs[352](this.UserLua, 7)
	local teleportOffset = nil

	if teleportBack then
		teleportOffset = this.TeleportBackPosition - headMatrix.T
		this.TeleportBackPosition = nil

		_EngineFuncs[356](this.UserLua, "HideMasterHelmet", false)
		_EngineFuncs[356](MAN_HUD, "SetEquipmentSlotsVisible", true)
		_EngineFuncs[356](MAN_HUD, "SetShowBooster", true)
		_EngineFuncs[356](MAN_INTEL, "ForceHideIntels", false, "ARMORY")
		_EngineFuncs[356](SUN, "SetEnable", true)
	else
		teleportOffset = this.CapsuleBuilder.SpawnPosition - headMatrix.T
		teleportOffset.w = 0
		this.TeleportBackPosition = headMatrix.T:Clone()

		SetIsUserInArmory(true)
		_EngineFuncs[356](this.UserLua, "HideMasterHelmet", true)
		_EngineFuncs[356](MAN_HUD, "SetEquipmentSlotsVisible", false)
		_EngineFuncs[356](MAN_HUD, "SetShowBooster", false)
		_EngineFuncs[356](MAN_INTEL, "ForceHideIntels", true, "ARMORY")

		if not shadow then
			_EngineFuncs[356](SUN, "SetEnable", false)
		end
	end

	playerMatrix.T = headMatrix.T + teleportOffset

	_EngineFuncs[356](this.UserLua, "teleportPlayer", playerMatrix)

	this.CapsuleReferentialMatrix.T = this.CapsuleReferentialMatrix.T + teleportOffset
	this.UserReferentialOrigin = this.UserReferentialOrigin + teleportOffset
	this.UserReferentialMatrix.T = this.UserReferentialMatrix.T + teleportOffset

	if not teleportBack or this.CapsuleBuilder.IsTransitioning() then
		this.CapsuleBuilder.SetReferentialMatrix(this.CapsuleReferentialMatrix)
	end
end

function TryOpenArmory()
	if not this.UserIsMaster or not this.IsLockerRoom and not this.CapsuleBuilder.IsReady() then
		return false
	end

	this.NeedToCloseArmory = false

	if IsInStates(0, "Closed") then
		ProcessOrderedPanels()

		if #this.OrderedPanelsData > 0 then
			local headmat = _EngineFuncs[352](this.UserLua, 7)
			local upAxis = Vector4(0, 0, 1)
			local sightDir = _FFILocalFuncs[124](-headmat.K, upAxis)
			this.CapsuleReferentialMatrix = _FFILocalFuncs[145](sightDir, upAxis, headmat.T)
			this.CapsuleReferentialMatrix = _FFILocalFuncs[153](this.CapsuleReferentialMatrix, "I", math.pi * 0.5)
			this.UserReferentialOrigin = this.CapsuleReferentialMatrix.T:Clone()
			this.UserReferentialMatrix = ComputeUserReferentialMatrix(this.CapsuleReferentialMatrix)
			this.FakeCapsuleReferentialMatrix = this.CapsuleReferentialMatrix:Clone()
			local selectedPanelName = nil

			if _EngineFuncs[357](MAN_PROGRESSION, "HasPendingCompletedChallengesToReward") then
				selectedPanelName = "HomePanel"
			elseif _EngineFuncs[357](MAN_PROGRESSION, "HasUnseenReward", {
				"Plugs"
			}) then
				selectedPanelName = "HelmetAccessoriesPanel"
			elseif _EngineFuncs[357](MAN_PROGRESSION, "HasUnseenReward", {
				"EquipmentSkins"
			}) then
				selectedPanelName = "WeaponsCustoPanel"
			elseif _EngineFuncs[357](MAN_PROGRESSION, "HasUnseenReward", {
				"CardIcons",
				"CardBackgrounds"
			}) then
				selectedPanelName = "CardPanel"
			elseif _EngineFuncs[357](MAN_PROGRESSION, "HasUnseenReward", {
				"CharacterMeshes"
			}) then
				selectedPanelName = "CharacterPanel"
			end

			if selectedPanelName then
				for k, v in ipairs(this.OrderedPanelsData) do
					if v.Label == selectedPanelName then
						this.SelectedPanelIndex = k

						break
					end
				end
			end

			SetState(0, "Opening")

			return true
		end
	end

	return false
end

function TryCloseArmory(forcedTeleportBackPosition)
	if not this.UserIsMaster then
		return false
	end

	_EngineFuncs[349]("TryCloseArmory")

	if forcedTeleportBackPosition and this.TeleportBackPosition then
		this.TeleportBackPosition = forcedTeleportBackPosition
	end

	if IsInStates(0, "Opened") then
		if this.ExitToMapPath then
			_EngineFuncs[356](GAME_MANAGER, "RestartToMap", this.ExitToMapPath)
		end

		SetState(0, "Closing")

		return true
	end

	this.NeedToCloseArmory = true

	return false
end

function TryToggleArmory()
	if IsInStates(0, "Closed") then
		TryOpenArmory()
	elseif IsInStates(0, "Opened") then
		TryCloseArmory()
	end
end

function SpawnCapsule(isExtCapsule, playerID, userNetID)
	if this.IsLockerRoom then
		return
	end

	this.CapsuleBuilder.SpawnCapsule(isExtCapsule, playerID, userNetID, "OnCapsuleSpawned")
end

function UnspawnCapsule()
	if this.IsLockerRoom then
		return
	end

	this.CapsuleBuilder.UnspawnCapsule()
end

function OnCapsuleSpawned(sceneID, lua)
	this.CapsuleBuilder.OnCapsuleSpawned(sceneID, lua)
end

function SetUserNetID(userNetID)
	if userNetID ~= this.UserNetID then
		if this.UserNetID then
			SetIsUserInArmory(false)
			UnspawnCapsule()

			this.UserNetID = nil

			SetUserLua(nil)
		end

		if userNetID then
			local userLua = _EngineFuncs[162](userNetID)

			if userLua then
				this.UserNetID = userNetID

				SetUserLua(userLua)
				SpawnCapsule(not this.UserIsMaster, this.UserPlayerID, userNetID)
			end
		end
	end
end

function SetUserLua(userLua, fromDestroy)
	if userLua ~= this.UserLua then
		if this.UserLua then
			if fromDestroy then
				this.IsUserMaybeRespawning = true
				this.RespawningUserLua = this.UserLua
				this.UserLua = nil
				this.IsUserMaybeRespawningTimestamp = _CScript.S09231836102136961342571202349857039()
			else
				_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", this.UserLua, "OnUserLuaDestroy")

				this.UserLua = nil
				this.IsUserMaybeRespawning = false
				this.RespawningUserLua = nil
				this.IsUserMaybeRespawningTimestamp = nil
			end
		end

		if userLua then
			this.UserLua = userLua
			this.UserPlayerID = _EngineFuncs[352](userLua, 24)
			this.UserMotionID = LUA_GetMotionID(userLua)
			this.UserIsMaster = this.UserPlayerID == PID_GetRealLocalPlayerID()
			this.UserTeamID = _EngineFuncs[357](userLua, "this", "TeamID")

			if this.IsUserInArmory then
				_EngineFuncs[356](userLua, "NotifyIsInArmory", true)
			end

			_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", userLua, "OnUserLuaDestroy", userLua)

			this.IsUserMaybeRespawning = false
			this.RespawningUserLua = nil
			this.IsUserMaybeRespawningTimestamp = nil
		end
	end
end

function OnUserLuaDestroy(lua)
	if lua == this.UserLua then
		SetUserLua(nil, true)
	end
end

function SetTabletNetID(tabletNetID)
	if tabletNetID ~= this.TabletNetID then
		if tabletNetID then
			this.TabletNetID = tabletNetID
			this.TabletLua = _EngineFuncs[162](tabletNetID)
		else
			this.TabletNetID = nil
			this.TabletLua = nil
		end
	end
end

function TickWatchNotif(isSoft)
	if this.TabletLua then
		if isSoft then
			_EngineFuncs[356](this.TabletLua, "TickWatchNotif", "Armory", true, 1)
		else
			_EngineFuncs[356](this.TabletLua, "TickWatchNotif", "Armory")
		end
	end
end

function HandleSwitchInput()
	if _CScript.S095209712121016804594074023498570398425146325278() ~= 0 or this.IsMainMenuOpened then
		if INPUT_IsVR() then
			this.SwitchDirection = 0

			SetState(0, "Switch", this.SwitchDirection)
		end

		return
	end

	if INPUT_IsPadMode() and this.TabletLua and _EngineFuncs[357](this.TabletLua, "IsOpened") then
		return
	end

	local rightStick = Vector2()
	local leftStick = Vector2()

	if INPUT_IsCursorMode() then
		leftStick = INPUT_StickGet(1)

		if this.ContextHelpersWidgetInstance and INPUT_IsButtonJustPressed(2, 8) then
			local selectedItemWidget = this.ContextHelpersWidgetInstance.GetPointedItemInstance(2)

			if selectedItemWidget then
				if selectedItemWidget.WidgetBinding.Label == "LeftHelper" then
					leftStick.x = -1
				elseif selectedItemWidget.WidgetBinding.Label == "RightHelper" then
					leftStick.x = 1
				elseif selectedItemWidget.WidgetBinding.Label == "UpHelper" then
					leftStick.y = 1
				end
			end
		end
	elseif INPUT_IsPadMode() then
		if INPUT_IsButtonJustPressed(3, 256) then
			rightStick.x = -1
			leftStick.x = -1
		elseif INPUT_IsButtonJustPressed(3, 512) then
			rightStick.x = 1
			leftStick.x = 1
		elseif INPUT_IsButtonJustPressed(3, _CScript.S0333145725008355098001950234985703984251463()) then
			rightStick.y = 1
			leftStick.y = 1
		end
	else
		rightStick = INPUT_StickGet(2)
		leftStick = INPUT_StickGet(1)

		if INPUT_IsTrackPad(2) then
			rightStick = INPUT_IsButtonPressed(2, 4) and rightStick or Vector2()
		end

		if INPUT_IsTrackPad(1) then
			leftStick = INPUT_IsButtonPressed(1, 4) and leftStick or Vector2()
		end
	end

	rightStick = INPUT_UTILS_ProcessStickDirJustPressed(rightStick, this.IsStickWaitingForRelease[2], false, 250)
	leftStick = INPUT_UTILS_ProcessStickDirJustPressed(leftStick, this.IsStickWaitingForRelease[1], false, 250)
	local totalStick = rightStick + leftStick

	if #this.OrderedPanelsData > 1 then
		if totalStick.x > 0 then
			if this.SelectedPanelIndex == #this.OrderedPanelsData then
				this.SelectedPanelIndex = 1
			else
				this.SelectedPanelIndex = this.SelectedPanelIndex + 1
			end

			if IsInStates(0, "Switch") then
				SetState(0, "None")
			end

			this.SwitchDirection = 1

			SetState(0, "Switch", this.SwitchDirection)
		elseif totalStick.x < 0 then
			if this.SelectedPanelIndex == 1 then
				this.SelectedPanelIndex = #this.OrderedPanelsData
			else
				this.SelectedPanelIndex = this.SelectedPanelIndex - 1
			end

			if IsInStates(0, "Switch") then
				SetState(0, "None")
			end

			this.SwitchDirection = -1

			SetState(0, "Switch", this.SwitchDirection)
		end
	end

	if totalStick.y > 0 then
		TryCloseArmory()
	end
end

function ComputeUserReferentialMatrix(capsuleReferentialMatrix)
	local headMat = _EngineFuncs[352](this.UserLua, 7)
	local userReferentialMatrix = capsuleReferentialMatrix:Clone()
	userReferentialMatrix.T = headMat.T

	return userReferentialMatrix
end

function ComputePanelReferentialMatrix(panelRotation, localPosition)
	local panelReferentialMatrix = _FFILocalFuncs[153](Matrix(), "J", panelRotation)

	if localPosition then
		panelReferentialMatrix.T = panelReferentialMatrix * localPosition
	end

	panelReferentialMatrix.T.w = 1

	return panelReferentialMatrix
end

function ComputeUserReferentialDamping(dt)
	local sourceReferentialmatrix = this.UserReferentialMatrix
	local targetReferentialMatrix = ComputeUserReferentialMatrix(this.CapsuleReferentialMatrix)
	local boxReferentialMatrix = _FFILocalFuncs[153](Matrix(), "J", this.CurrentUserLookRotation)
	boxReferentialMatrix = boxReferentialMatrix * this.CapsuleReferentialMatrix
	boxReferentialMatrix.T = this.UserReferentialOrigin
	local maxBox = Vector4(40, 40, 40)
	local minBox = -maxBox
	local localTargetPos = _FFILocalFuncs[159](boxReferentialMatrix) * (targetReferentialMatrix.T - boxReferentialMatrix.T)
	local offsetOutOfBox = Vector4()

	if maxBox.x < localTargetPos.x then
		offsetOutOfBox.x = localTargetPos.x - maxBox.x
	end

	if localTargetPos.x < minBox.x then
		offsetOutOfBox.x = localTargetPos.x - minBox.x
	end

	if maxBox.y < localTargetPos.y then
		offsetOutOfBox.y = localTargetPos.y - maxBox.y
	end

	if localTargetPos.y < minBox.y then
		offsetOutOfBox.y = localTargetPos.y - minBox.y
	end

	if maxBox.z < localTargetPos.z then
		offsetOutOfBox.z = localTargetPos.z - maxBox.z
	end

	if localTargetPos.z < minBox.z then
		offsetOutOfBox.z = localTargetPos.z - minBox.z
	end

	local userReferentialMatrix = targetReferentialMatrix:Clone()

	if offsetOutOfBox.x ~= 0 or offsetOutOfBox.y ~= 0 or offsetOutOfBox.z ~= 0 then
		local globalMove = boxReferentialMatrix * offsetOutOfBox
		this.UserReferentialOrigin = this.UserReferentialOrigin + globalMove
		local finalTargetPos = boxReferentialMatrix.T + globalMove
		userReferentialMatrix.T = DampIIR(sourceReferentialmatrix.T, finalTargetPos, 0.05, dt)
		userReferentialMatrix.T.w = 1
	else
		userReferentialMatrix.T = boxReferentialMatrix.T
		userReferentialMatrix.T.w = 1
	end

	return userReferentialMatrix
end

function AddHelpers(panelIndex, panelRotation)
	if not this.ContextHelpersWidgetInstance then
		local panelMatrix = ComputePanelReferentialMatrix(panelRotation)
		local widgetPositionOffset = Vector4()
		local widgetScale = 1

		if this.IsLockerRoom then
			widgetPositionOffset = this.LockerRoomSideHelperWidgetOffset
			widgetScale = this.LockerRoomHelperWidgetScale
		end

		local contextHelpersWidgetData = WID_Armory.ContextHelpersWidgetData
		local contextHelpersWidgetMatrix = _FFILocalFuncs[146]((contextHelpersWidgetData.LocalPosition or Vector4()) + widgetPositionOffset, contextHelpersWidgetData.LocalAngle, contextHelpersWidgetData.LocalScale) * panelMatrix * widgetScale
		this.ContextHelpersWidgetInstance = this.CapsuleReferentialRootWidgetInstance.WidgetBinding.AddSubWidgetData(contextHelpersWidgetData, contextHelpersWidgetMatrix)

		if #this.OrderedPanelsData > 1 then
			local leftHelperWidget = this.ContextHelpersWidgetInstance.WidgetBinding.GetSubWidgetByLabel("LeftHelper")

			if leftHelperWidget then
				leftHelperWidget.WidgetBinding.LocalIsVisible = true
				local leftPanelIndex = panelIndex - 1

				if leftPanelIndex < 1 then
					leftPanelIndex = #this.OrderedPanelsData
				end

				local leftName = this.OrderedPanelsData[leftPanelIndex].ShortTitleLocID
				local textWidgetInstance = leftHelperWidget.WidgetBinding.GetSubWidgetByLabel("Text")

				textWidgetInstance.SetText(leftName, true)
			end

			local rightHelperWidget = this.ContextHelpersWidgetInstance.WidgetBinding.GetSubWidgetByLabel("RightHelper")

			if rightHelperWidget then
				rightHelperWidget.WidgetBinding.LocalIsVisible = true
				local rightPanelIndex = panelIndex + 1

				if rightPanelIndex > #this.OrderedPanelsData then
					rightPanelIndex = 1
				end

				local rightName = this.OrderedPanelsData[rightPanelIndex].ShortTitleLocID
				local textWidgetInstance = rightHelperWidget.WidgetBinding.GetSubWidgetByLabel("Text")

				textWidgetInstance.SetText(rightName, true)
			end
		else
			local leftHelperWidget = this.ContextHelpersWidgetInstance.WidgetBinding.GetSubWidgetByLabel("LeftHelper")

			if leftHelperWidget then
				leftHelperWidget.WidgetBinding.LocalIsVisible = false
			end

			local rightHelperWidget = this.ContextHelpersWidgetInstance.WidgetBinding.GetSubWidgetByLabel("RightHelper")

			if rightHelperWidget then
				rightHelperWidget.WidgetBinding.LocalIsVisible = false
			end
		end

		local upHelperWidget = this.ContextHelpersWidgetInstance.WidgetBinding.GetSubWidgetByLabel("UpHelper")

		if upHelperWidget and this.IsLockerRoom then
			local textWidgetInstance = upHelperWidget.WidgetBinding.GetSubWidgetByLabel("Text")

			textWidgetInstance.SetText(this.LockerRoomUpHelperWidgetLocID, true)
		end
	end
end

local SpeakingPlayerWidgets = {}
local SpeakingPlayerWidgetsCount = 0

function UpdateSpeakingPlayers(dt)
	local playerSpeakersWidget = this.CapsuleReferentialRootWidgetInstance and this.CapsuleReferentialRootWidgetInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.PlayerSpeakersWidgetData.Label)

	if playerSpeakersWidget then
		local speakerWidgetModel = playerSpeakersWidget.WidgetBinding.GetSubWidgetByLabel("PlayerSpeakerWidgetData")
		local speakerWidgetData = speakerWidgetModel.WidgetData
		local speakerInfos = _EngineFuncs[352](MAN_VOIP, 6)

		for k, v in pairs(speakerInfos) do
			local isPlayerSpeaking = v.Alpha > 0.01
			local alreadySpeakingPlayerWidget = SpeakingPlayerWidgets[k]

			if isPlayerSpeaking then
				if not alreadySpeakingPlayerWidget then
					SpeakingPlayerWidgetsCount = SpeakingPlayerWidgetsCount + 1
					local speakerWidget = playerSpeakersWidget.WidgetBinding.AddSubWidgetData(speakerWidgetData, nil, false)
					speakerWidget.Timestamp = _CScript.S09231836102136961342571202349857039()
					local playerInfo = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayer", PID_GetRealPlayerIDFromPeer(k))
					local textWidget = speakerWidget.WidgetBinding.GetSubWidgetByLabel("Name")

					textWidget.SetText(playerInfo and playerInfo.Name)

					local textureIndex = _EngineFuncs[357](MAN_VOIP, "GetSpeakerTexture", k)
					local pictoWidget = speakerWidget.WidgetBinding.GetSubWidgetByLabel("Picto")

					pictoWidget.SetTextureMediaIndex(textureIndex)

					SpeakingPlayerWidgets[k] = speakerWidget
				elseif alreadySpeakingPlayerWidget.WidgetBinding.LocalIsVisible then
					alreadySpeakingPlayerWidget.WidgetTweener.Resume("Showing", false)
				end
			elseif not isPlayerSpeaking and alreadySpeakingPlayerWidget then
				if alreadySpeakingPlayerWidget.WidgetTweener.IsCompleted("Showing", true) or not alreadySpeakingPlayerWidget.WidgetBinding.LocalIsVisible then
					playerSpeakersWidget.WidgetBinding.RemoveSubWidget(alreadySpeakingPlayerWidget)

					SpeakingPlayerWidgets[k] = nil
				else
					alreadySpeakingPlayerWidget.WidgetTweener.Resume("Showing", true)
				end
			end
		end

		local orderedWidgets = {}

		for k, v in pairs(SpeakingPlayerWidgets) do
			table.insert(orderedWidgets, v)
		end

		table.sort(orderedWidgets, function (w1, w2)
			return w1.Timestamp < w2.Timestamp
		end)

		local targetCylindricCoord = TransformCartesianToCylindricCoord(speakerWidgetModel.WidgetBinding.LocalMatrix.T)

		for k, v in ipairs(orderedWidgets) do
			local textWidget = v.WidgetBinding.GetSubWidgetByLabel("Name")

			if not v.WidgetBinding.LocalIsVisible and textWidget.IsRegisterToRender then
				break
			else
				if not v.WidgetBinding.LocalIsVisible then
					v.WidgetBinding.LocalMatrix.T = TransformCylindricToCartesianCoord(targetCylindricCoord)

					v.WidgetBinding.SetLocalAngle(Vector4(0, -targetCylindricCoord.x))

					v.WidgetBinding.LocalIsVisible = true

					v.WidgetTweener.Play("Showing")
				else
					local currCylindricCoord = TransformCartesianToCylindricCoord(v.WidgetBinding.LocalMatrix.T)

					if math.abs(currCylindricCoord.x - targetCylindricCoord.x) > 0.01 then
						currCylindricCoord.x = DampIIR(currCylindricCoord.x, targetCylindricCoord.x, 0.01, dt)
						v.WidgetBinding.LocalMatrix.T = TransformCylindricToCartesianCoord(currCylindricCoord)

						v.WidgetBinding.SetLocalAngle(Vector4(0, -currCylindricCoord.x))
					end
				end

				local right = v.WidgetBinding.LocalMatrix.T + v.WidgetBinding.LocalMatrix * Vector4(textWidget.GetExtendAABB().z)
				targetCylindricCoord.x = TransformCartesianToCylindricCoord(right).x + 0.05
			end
		end
	elseif SpeakingPlayerWidgetsCount > 0 then
		SpeakingPlayerWidgets = {}
		SpeakingPlayerWidgetsCount = 0
	end
end

function ShowHelpers()
	if this.ContextHelpersWidgetInstance and not this.AreHelpersShownOrShowing then
		this.ContextHelpersWidgetInstance.WidgetTweener.Resume("Showing", false)

		this.AreHelpersShownOrShowing = true
	end
end

function HideHelpers()
	if this.ContextHelpersWidgetInstance and this.AreHelpersShownOrShowing then
		this.ContextHelpersWidgetInstance.WidgetTweener.Resume("Showing", true)

		this.AreHelpersShownOrShowing = false
	end
end

function UpdateHelpers(deltaTime)
	if this.ContextHelpersWidgetInstance and this.ContextHelpersWidgetInstance.IsReady() then
		local upHelperWidget = this.ContextHelpersWidgetInstance.WidgetBinding.GetSubWidgetByLabel("UpHelper")
		local leftHelperWidget = this.ContextHelpersWidgetInstance.WidgetBinding.GetSubWidgetByLabel("LeftHelper")
		local rightHelperWidget = this.ContextHelpersWidgetInstance.WidgetBinding.GetSubWidgetByLabel("RightHelper")
		local upExtendAABB = upHelperWidget.WidgetBinding.GetSubWidgetByLabel("Text").GetExtendAABB()
		local leftExtendAABB = leftHelperWidget.WidgetBinding.GetSubWidgetByLabel("Text").GetExtendAABB()
		local rightExtendAABB = rightHelperWidget.WidgetBinding.GetSubWidgetByLabel("Text").GetExtendAABB()
		local leftHelperQuadWidget = leftHelperWidget.WidgetBinding.GetSubWidgetByLabel("Quad")
		local rightHelperQuadWidget = rightHelperWidget.WidgetBinding.GetSubWidgetByLabel("Quad")
		local upHelperQuadWidget = upHelperWidget.WidgetBinding.GetSubWidgetByLabel("Quad")

		if upExtendAABB and leftExtendAABB and rightExtendAABB then
			local upExtendMax = upHelperWidget.WidgetBinding.LocalMatrix.T + upHelperWidget.WidgetBinding.LocalMatrix * Vector4(upExtendAABB.z)
			local upExtendMaxCylindric = TransformCartesianToCylindricCoord(upExtendMax)
			local leftCylindric = upExtendMaxCylindric + Vector4(0.1)
			local leftPos = TransformCylindricToCartesianCoord(leftCylindric)
			leftHelperWidget.WidgetBinding.LocalMatrix.T = leftPos

			leftHelperWidget.WidgetBinding.SetLocalAngle(Vector4(0, -leftCylindric.x))

			local leftExtendMax = leftHelperWidget.WidgetBinding.LocalMatrix.T + leftHelperWidget.WidgetBinding.LocalMatrix * Vector4(leftExtendAABB.z)
			local leftExtendMaxCylindric = TransformCartesianToCylindricCoord(leftExtendMax)
			local rightCylindric = leftExtendMaxCylindric + Vector4(0.1)
			local rightPos = TransformCylindricToCartesianCoord(rightCylindric)
			rightHelperWidget.WidgetBinding.LocalMatrix.T = rightPos

			rightHelperWidget.WidgetBinding.SetLocalAngle(Vector4(0, -rightCylindric.x))

			if INPUT_IsCursorMode() then
				leftHelperQuadWidget.WidgetBinding.LocalIsVisible = true
				rightHelperQuadWidget.WidgetBinding.LocalIsVisible = true
				upHelperQuadWidget.WidgetBinding.LocalIsVisible = true
				upHelperWidget.TriggerZoneRightTopFront.x = upExtendAABB.z + 2
				leftHelperWidget.TriggerZoneRightTopFront.x = leftExtendAABB.z + 2
				rightHelperWidget.TriggerZoneRightTopFront.x = rightExtendAABB.z + 2

				if upHelperQuadWidget.MeshMediaIndex then
					_CScript.S0863045077501208287361270234985703984251(upHelperQuadWidget.MeshMediaIndex, 0, (upHelperWidget.IsPointerOver and Vector4(1, 0, 0, 1) or Vector4(1, 1, 1, 1)) * upHelperQuadWidget.WidgetBinding.GlobalAlpha)
					_CScript.S0863045077501208287361270234985703984251(upHelperQuadWidget.MeshMediaIndex, 1, Vector4(0, 0, (upExtendAABB.z + 11) / upHelperQuadWidget.ImageWidth, 0.16))
					_CScript.S0863045077501208287361270234985703984251(upHelperQuadWidget.MeshMediaIndex, 2, Vector4(0.005))
				end

				if leftHelperQuadWidget.MeshMediaIndex then
					_CScript.S0863045077501208287361270234985703984251(leftHelperQuadWidget.MeshMediaIndex, 0, (leftHelperWidget.IsPointerOver and Vector4(1, 0, 0, 1) or Vector4(1, 1, 1, 1)) * leftHelperQuadWidget.WidgetBinding.GlobalAlpha)
					_CScript.S0863045077501208287361270234985703984251(leftHelperQuadWidget.MeshMediaIndex, 1, Vector4(0, 0, (leftExtendAABB.z + 11) / leftHelperQuadWidget.ImageWidth, 0.16))
					_CScript.S0863045077501208287361270234985703984251(leftHelperQuadWidget.MeshMediaIndex, 2, Vector4(0.005))
				end

				if rightHelperQuadWidget.MeshMediaIndex then
					_CScript.S0863045077501208287361270234985703984251(rightHelperQuadWidget.MeshMediaIndex, 0, (rightHelperWidget.IsPointerOver and Vector4(1, 0, 0, 1) or Vector4(1, 1, 1, 1)) * rightHelperQuadWidget.WidgetBinding.GlobalAlpha)
					_CScript.S0863045077501208287361270234985703984251(rightHelperQuadWidget.MeshMediaIndex, 1, Vector4(0, 0, (rightExtendAABB.z + 11) / rightHelperQuadWidget.ImageWidth, 0.16))
					_CScript.S0863045077501208287361270234985703984251(rightHelperQuadWidget.MeshMediaIndex, 2, Vector4(0.005))
				end
			end
		end
	end
end

function RemoveHelpers()
	if this.ContextHelpersWidgetInstance then
		this.CapsuleReferentialRootWidgetInstance.WidgetBinding.RemoveSubWidget(this.ContextHelpersWidgetInstance)

		this.ContextHelpersWidgetInstance = nil
	end
end

function table.contains(tab, element)
	for _, v in pairs(tab) do
		if v == element then
			return true
		end
	end

	return false
end

function SetupMenu(menuInstance)
	local memory = this.MemoryStateByMenuLabels[menuInstance.WidgetBinding.Label]

	if memory then
		menuInstance.SetStateMemory(memory)
	end

	if menuInstance.WidgetBinding.Label == "EquipmentMenu" then
		if GadgetDatabase and GadgetDatabaseSize > 0 then
			repeat
				for weaponID, itemDescriptor in pairs(GadgetDatabase) do
					local overideParameters = {
						Objects = {
							{
								Name = "Pad_main",
								OnValidateCallbackFunctionName = "OnEquipmentValidated",
								EquipmentID = weaponID,
								ArmoryLuaIndex = _CScript.S03770792633994897650922102349857039842514(),
								IsComingSoon = itemDescriptor.IsComingSoon
							}
						}
					}
					local itemInstance = menuInstance.AddItemFromPattern("Default")
					itemInstance.ItemValue = weaponID
					itemInstance.GetMainTemplateWidgetInstance().OverideParameters = overideParameters

					if itemDescriptor.IsComingSoon then
						itemInstance.AddLockReason("ComingSoon")
					end
				end
			until not menuInstance.CanScrollLoop or not menuInstance.IsItemNeededToLoopProperly()

			RefreshUsedEquipmentItem(menuInstance)
		end
	elseif menuInstance.WidgetBinding.Label == "CharacterMenu" then
		FamilyDatabase = FamilyDatabase or _EngineFuncs[357](MAN_DATABASES, "GetDbElements", "CharacterFamilies", true)

		if FamilyDatabase and #FamilyDatabase > 0 then
			local firstNewContentIndex = nil
			local unlockedCharacters, lockedCharacters, unseenRewards = _EngineFuncs[357](MAN_PROGRESSION, "GetUnlockedRewards", "CharacterMeshes")
			local itemIndex = 1
			local maxIndex = #FamilyDatabase
			local createdTimestamp = _CScript.S09231836102136961342571202349857039()
			local usedCharacterMeshID = this.SelectedCharacterTeamMediaMeshID
			local usedCharacterMeshParam = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", this.SelectedCharacterTeamMediaMeshID)
			local usedCharacterFamilyID = usedCharacterMeshParam and usedCharacterMeshParam.TeamMediaFamilyID

			repeat
				for _, familyID in ipairs(FamilyDatabase) do
					local defaultCharacterMeshID = nil

					if this.SelectedCharacterByFamily then
						defaultCharacterMeshID = this.SelectedCharacterByFamily[familyID]
					end

					if familyID == usedCharacterFamilyID then
						defaultCharacterMeshID = usedCharacterMeshID
					end

					local unseenCharactersInFamily = _EngineFuncs[357](MAN_DATABASES, "GetFilteredDbElementIDs", "CharacterMeshes", unseenRewards, {
						TeamMediaFamilyID = {
							Val = familyID
						}
					})
					local hasNewContent = #unseenCharactersInFamily ~= 0
					local overideParameters = {
						Objects = {
							{
								OnValidateCallbackFunctionName = "OnCharacterValidated",
								Name = "Pad_main",
								OnSelectCallbackFunctionName = "OnCharacterSelected",
								TeamMediaFamilyID = familyID,
								DefaultCharacterMeshID = defaultCharacterMeshID,
								TeamID = this.UserTeamID,
								ArmoryLuaIndex = _CScript.S03770792633994897650922102349857039842514(),
								IsOpeningForbidden = this.IsLockerRoom or IsLBE,
								ItemIndex = itemIndex,
								MaxIndex = maxIndex,
								CreatedTimestamp = createdTimestamp
							}
						}
					}
					local itemInstance = menuInstance.AddItemFromPattern("Default")
					itemInstance.ItemValue = familyID
					itemInstance.GetMainTemplateWidgetInstance().OverideParameters = overideParameters
					itemInstance.OnItemSelectedCallback = OnCharacterItemSelected
					itemIndex = itemIndex + 1

					if hasNewContent then
						firstNewContentIndex = firstNewContentIndex or itemInstance.ItemIndex
					end
				end
			until not menuInstance.CanScrollLoop or not menuInstance.IsItemNeededToLoopProperly()

			if firstNewContentIndex then
				menuInstance.SetMainItemIndex(firstNewContentIndex)
			end

			RefreshUsedCharacterItem(menuInstance)
		end
	elseif menuInstance.WidgetBinding.Label == "CardMenu" then
		local cardImage = menuInstance.WidgetBinding.GetSubWidgetByLabel("CardImage")
		local cardTextureIndex = _EngineFuncs[357](MAN_CARD, "GetCardTexture", this.UserPlayerID)

		cardImage.SetTextureMediaIndex(cardTextureIndex)
	elseif menuInstance.WidgetBinding.Label == "CardIconMenu" then
		local unlockedIcons, lockedIcons, unseenRewards = _EngineFuncs[357](MAN_PROGRESSION, "GetUnlockedRewards", "CardIcons")

		if IsLBE then
			lockedIcons = {}
		else
			lockedIcons = _EngineFuncs[357](MAN_DATABASES, "GetFilteredDbElementIDs", "CardIcons", lockedIcons, nil, {
				["ShopInfo/CannotBeLooted"] = {
					Val = true
				},
				["ShopInfo/Drop"] = {
					Op = "~="
				}
			})
		end

		if unlockedIcons and lockedIcons and #unlockedIcons + #lockedIcons > 0 then
			local firstNewIconIndex = nil

			function AddItemCardIcon(menuWidget, cardResourceId, isLocked, isNew)
				local overideParameters = {
					Objects = {
						{
							IsIcon = true,
							Name = "Pad_main",
							OnValidateCallbackFunctionName = "OnPlayerCardIconValidated",
							CardResourceId = cardResourceId,
							IsLocked = isLocked,
							IsNew = isNew,
							ArmoryLuaIndex = _CScript.S03770792633994897650922102349857039842514()
						}
					}
				}
				local itemInstance = menuWidget.AddItemFromPattern("Default")
				itemInstance.ItemValue = cardResourceId
				itemInstance.GetMainTemplateWidgetInstance().OverideParameters = overideParameters

				if isNew then
					itemInstance.OnItemSelectedCallback = OnNewPlayerCardIconSelected
				end

				return itemInstance
			end

			repeat
				for _, v in pairs(unlockedIcons) do
					local isNew = table.contains(unseenRewards, v)
					local itemInstance = AddItemCardIcon(menuInstance, v, false, isNew)

					if isNew then
						firstNewIconIndex = firstNewIconIndex or itemInstance.ItemIndex
					end
				end

				for _, v in pairs(lockedIcons) do
					local itemInstance = AddItemCardIcon(menuInstance, v, true)
				end
			until not menuInstance.CanScrollLoop or not menuInstance.IsItemNeededToLoopProperly()

			if firstNewIconIndex then
				menuInstance.SetMainItemIndex(firstNewIconIndex)
			end

			RefreshUsedPlayerCardIconItem(menuInstance)
		end
	elseif menuInstance.WidgetBinding.Label == "CardBackgroundMenu" then
		local unlockedBackgrounds, lockedBackgrounds, unseenRewards = _EngineFuncs[357](MAN_PROGRESSION, "GetUnlockedRewards", "CardBackgrounds")

		if IsLBE then
			lockedBackgrounds = {}
		else
			lockedBackgrounds = _EngineFuncs[357](MAN_DATABASES, "GetFilteredDbElementIDs", "CardBackgrounds", lockedBackgrounds, nil, {
				["ShopInfo/CannotBeLooted"] = {
					Val = true
				},
				["ShopInfo/Drop"] = {
					Op = "~="
				}
			})
		end

		if unlockedBackgrounds and lockedBackgrounds and #unlockedBackgrounds + #lockedBackgrounds > 0 then
			local firstNewBackgroundIndex = nil

			function AddItemCardBackground(menuWidget, cardResourceId, isLocked, isNew)
				local overideParameters = {
					Objects = {
						{
							Name = "Pad_main",
							IsBackground = true,
							OnValidateCallbackFunctionName = "OnPlayerCardBackgroundValidated",
							CardResourceId = cardResourceId,
							IsLocked = isLocked,
							IsNew = isNew,
							ArmoryLuaIndex = _CScript.S03770792633994897650922102349857039842514()
						}
					}
				}
				local itemInstance = menuWidget.AddItemFromPattern("Default")
				itemInstance.ItemValue = cardResourceId
				itemInstance.GetMainTemplateWidgetInstance().OverideParameters = overideParameters

				if isNew then
					itemInstance.OnItemSelectedCallback = OnNewPlayerCardBackgroundSelected
				end

				return itemInstance
			end

			repeat
				for _, v in pairs(unlockedBackgrounds) do
					local isNew = table.contains(unseenRewards, v)
					local itemInstance = AddItemCardBackground(menuInstance, v, false, isNew)

					if isNew then
						firstNewBackgroundIndex = firstNewBackgroundIndex or itemInstance.ItemIndex
					end
				end

				for _, v in pairs(lockedBackgrounds) do
					local itemInstance = AddItemCardBackground(menuInstance, v, true)
				end
			until not menuInstance.CanScrollLoop or not menuInstance.IsItemNeededToLoopProperly()

			if firstNewBackgroundIndex then
				menuInstance.SetMainItemIndex(firstNewBackgroundIndex)
			end

			RefreshUsedPlayerCardBackgroundItem(menuInstance)
		end
	elseif string.find(menuInstance.WidgetBinding.Label, "EquipmentSkinMenu") then
		local equipmentID = tonumber(string.sub(menuInstance.WidgetBinding.Label, string.len("EquipmentSkinMenu") + 1))
		local itemDescriptor = WeaponDatabase[equipmentID] or GadgetDatabase[equipmentID]
		local unlockedEquipmentSkins, lockedEquipmentSkins, unseenRewards = _EngineFuncs[357](MAN_PROGRESSION, "GetUnlockedRewards", "EquipmentSkins")
		unlockedEquipmentSkins = _EngineFuncs[357](MAN_DATABASES, "GetFilteredDbElementIDs", "EquipmentSkins", unlockedEquipmentSkins, {
			EquipmentID = {
				Val = equipmentID
			}
		})
		lockedEquipmentSkins = _EngineFuncs[357](MAN_DATABASES, "GetFilteredDbElementIDs", "EquipmentSkins", lockedEquipmentSkins, {
			EquipmentID = {
				Val = equipmentID
			}
		}, {
			["ShopInfo/CannotBeLooted"] = {
				Val = true
			},
			["ShopInfo/Drop"] = {
				Op = "~="
			}
		})

		if unlockedEquipmentSkins and lockedEquipmentSkins and #unlockedEquipmentSkins + #lockedEquipmentSkins > 0 then
			local firstNewEquipmentSkinIndex = nil

			function AddItemEquipmentSkin(menuWidget, equipmentID, equipmentSkinID, isLocked, isNew)
				local overideParameters = {
					Objects = {
						{
							Name = "Pad_main",
							OnValidateCallbackFunctionName = "OnEquipmentSkinValidated",
							EquipmentID = equipmentID,
							EquipmentSkinID = equipmentSkinID,
							IsLocked = isLocked,
							IsNew = isNew,
							ArmoryLuaIndex = _CScript.S03770792633994897650922102349857039842514()
						}
					}
				}
				local itemInstance = menuWidget.AddItemFromPattern("Default")
				itemInstance.ItemValue = equipmentSkinID
				itemInstance.GetMainTemplateWidgetInstance().OverideParameters = overideParameters

				if isNew then
					itemInstance.OnItemSelectedCallback = OnNewEquipmentSkinSelected
				end

				return itemInstance
			end

			repeat
				AddItemEquipmentSkin(menuInstance, equipmentID, nil)

				for _, v in pairs(unlockedEquipmentSkins) do
					local isNew = table.contains(unseenRewards, v)
					local itemInstance = AddItemEquipmentSkin(menuInstance, equipmentID, v, false, isNew)

					if isNew then
						firstNewEquipmentSkinIndex = firstNewEquipmentSkinIndex or itemInstance.ItemIndex
					end
				end

				for _, v in pairs(lockedEquipmentSkins) do
					AddItemEquipmentSkin(menuInstance, equipmentID, v, true)
				end
			until not menuInstance.CanScrollLoop or not menuInstance.IsItemNeededToLoopProperly()

			if firstNewEquipmentSkinIndex then
				menuInstance.SetMainItemIndex(firstNewEquipmentSkinIndex)
			end

			menuInstance.SetUseMinimumSpawningRange(true)
			RefreshUsedEquipmentSkinItem(menuInstance)
		end
	elseif string.find(menuInstance.WidgetBinding.Label, "CharacterSkinMenu") then
		local meshID = this.SelectedCharacterTeamMediaMeshID
		local unlockedCharacterSkins, lockedCharacterSkins, unseenRewards = _EngineFuncs[357](MAN_PROGRESSION, "GetUnlockedRewards", "Skins")

		if unlockedCharacterSkins and lockedCharacterSkins and #unlockedCharacterSkins + #lockedCharacterSkins > 0 then
			local firstNewCharacterSkinIndex = nil

			function AddItemCharacterSkin(menuWidget, meshID, skinID, isLocked, isNew)
				local overideParameters = {
					Objects = {
						{
							OnValidateCallbackFunctionName = "OnCharacterSkinValidated",
							Name = "Pad_main",
							DefaultCharacterMeshID = meshID,
							SkinID = skinID,
							IsLocked = isLocked,
							IsNew = isNew,
							ArmoryLuaIndex = _CScript.S03770792633994897650922102349857039842514()
						}
					}
				}
				local itemInstance = menuWidget.AddItemFromPattern("Default")
				itemInstance.ItemValue = skinID
				itemInstance.GetMainTemplateWidgetInstance().OverideParameters = overideParameters

				if isNew then
					itemInstance.OnItemSelectedCallback = OnNewCharacterSkinSelected
				end

				return itemInstance
			end

			repeat
				AddItemCharacterSkin(menuInstance, meshID, nil)

				for _, v in pairs(unlockedCharacterSkins) do
					local isNew = table.contains(unseenRewards, v)
					local itemInstance = AddItemCharacterSkin(menuInstance, meshID, v, false, isNew)

					if isNew then
						firstNewCharacterSkinIndex = firstNewCharacterSkinIndex or itemInstance.ItemIndex
					end
				end

				for _, v in pairs(lockedCharacterSkins) do
					AddItemCharacterSkin(menuInstance, meshID, v, true)
				end
			until not menuInstance.CanScrollLoop or not menuInstance.IsItemNeededToLoopProperly()

			if firstNewCharacterSkinIndex then
				menuInstance.SetMainItemIndex(firstNewCharacterSkinIndex)
			end

			RefreshUsedCharacterSkinItem(menuInstance)
		end
	elseif menuInstance.WidgetBinding.Label == "EquipmentsCustoMenu" then
		menuInstance.OnContentWidgetSetupCallback = SetupMenu
		menuInstance.OnContentWidgetClearCallback = ClearMenu

		function menuInstance.OnControlledEntryCallback(menuWidget, controlledEntry, isControlled)
			local panelWidget = menuWidget.WidgetBinding.ParentWidget.WidgetBinding.ParentWidget
			local equipmentSkinSelectedWidget = panelWidget.WidgetBinding.GetSubWidgetByLabel("EquipmentSkinSelected")

			if equipmentSkinSelectedWidget then
				if isControlled then
					local fbxWidget = equipmentSkinSelectedWidget.WidgetBinding.GetSubWidgetByLabel("Fbx")

					if fbxWidget then
						local controlledMenuLabel = controlledEntry.WidgetInstance.WidgetBinding.Label
						local equipmentID = tonumber(string.sub(controlledMenuLabel, string.len("EquipmentSkinMenu") + 1))
						local itemDescriptor = WeaponDatabase[equipmentID] or GadgetDatabase[equipmentID]
						local equipmentSkinID = this.SelectedSkinByEquipment and this.SelectedSkinByEquipment[equipmentID] or nil
						local skinID = equipmentSkinID and _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "EquipmentSkins", equipmentSkinID, "SkinID")

						if fbxWidget.FbxPath ~= itemDescriptor.FbxWidgetData.FbxPath then
							fbxWidget.SetFbxPath(itemDescriptor.FbxWidgetData.FbxPath, itemDescriptor.FbxWidgetData.AnchorOffset, itemDescriptor.FbxWidgetData.AnchorAngle, itemDescriptor.FbxWidgetData.AnchorScale, skinID)
							fbxWidget.SetAnimParams(itemDescriptor.ExpandedAnim)
							fbxWidget.WidgetBinding.SetLocalPosition(itemDescriptor.ArmoryOffset or Vector4())
							fbxWidget.WidgetBinding.SetLocalScale(_FFILocalFuncs[203]() * (itemDescriptor.ArmoryScale or 1))

							function fbxWidget.OnMeshSetup(widget)
								widget.WidgetBinding.ParentWidget.WidgetTweener.Resume("Show", false)
							end
						else
							equipmentSkinSelectedWidget.WidgetTweener.Resume("Show", false)
						end
					end
				else
					equipmentSkinSelectedWidget.WidgetTweener.Resume("Show", true)
				end
			end
		end

		local firstNewEquipmentSkinIndex = nil

		if WeaponDatabase and WeaponDatabaseSize > 0 then
			for equipmentID, itemDescriptor in pairs(WeaponDatabase) do
				if not itemDescriptor.IsComingSoon then
					local choiceItemWidget = menuInstance.AddEntryFromPattern(itemDescriptor.NameLocID, "EquipmentSkin", equipmentID)
					choiceItemWidget.ItemValue = equipmentID

					if not firstNewEquipmentSkinIndex then
						local unseenRewards = _EngineFuncs[357](MAN_PROGRESSION, "GetUnseenRewardsOfType", "EquipmentSkins")
						unseenRewards = _EngineFuncs[357](MAN_DATABASES, "GetFilteredDbElementIDs", "EquipmentSkins", unseenRewards, {
							EquipmentID = {
								Val = equipmentID
							}
						})

						if #unseenRewards ~= 0 then
							firstNewEquipmentSkinIndex = choiceItemWidget.ItemIndex
						end
					end
				end
			end
		end

		if firstNewEquipmentSkinIndex then
			menuInstance.DefaultItemIndex = firstNewEquipmentSkinIndex
		end
	elseif menuInstance.WidgetBinding.Label == "CharacterCustoMenu" then
		menuInstance.OnContentWidgetSetupCallback = SetupMenu
		menuInstance.OnContentWidgetClearCallback = ClearMenu
	elseif menuInstance.WidgetBinding.Label == "CharacterPlugMenu" then
		local unlockedCharacterPlugs, lockedCharacterPlugs, unseenRewards = _EngineFuncs[357](MAN_PROGRESSION, "GetUnlockedRewards", "Plugs")
		lockedCharacterPlugs = _EngineFuncs[357](MAN_DATABASES, "GetFilteredDbElementIDs", "Plugs", lockedCharacterPlugs, nil, {
			["ShopInfo/CannotBeLooted"] = {
				Val = true
			},
			["ShopInfo/Drop"] = {
				Op = "~="
			}
		})

		if unlockedCharacterPlugs and lockedCharacterPlugs and #unlockedCharacterPlugs + #lockedCharacterPlugs > 0 then
			local firstNewCharacterPlugIndex = nil

			function AddItemCharacterPlug(menuWidget, plugID, isLocked, isNew)
				local overideParameters = {
					Objects = {
						{
							OnValidateCallbackFunctionName = "OnCharacterPlugValidated",
							Name = "Pad_main",
							PlugID = plugID,
							IsLocked = isLocked,
							IsNew = isNew,
							ArmoryLuaIndex = _CScript.S03770792633994897650922102349857039842514()
						}
					}
				}
				local itemInstance = menuWidget.AddItemFromPattern("Default")
				itemInstance.ItemValue = plugID
				itemInstance.GetMainTemplateWidgetInstance().OverideParameters = overideParameters

				if isNew then
					itemInstance.OnItemSelectedCallback = OnNewCharacterPlugSelected
				end

				return itemInstance
			end

			repeat
				AddItemCharacterPlug(menuInstance, nil)

				for _, v in pairs(unlockedCharacterPlugs) do
					local isNew = table.contains(unseenRewards, v)
					local itemInstance = AddItemCharacterPlug(menuInstance, v, false, isNew)

					if isNew then
						firstNewCharacterPlugIndex = firstNewCharacterPlugIndex or itemInstance.ItemIndex
					end
				end

				for _, v in pairs(lockedCharacterPlugs) do
					AddItemCharacterPlug(menuInstance, v, true)
				end
			until not menuInstance.CanScrollLoop or not menuInstance.IsItemNeededToLoopProperly()

			if firstNewCharacterPlugIndex then
				menuInstance.SetMainItemIndex(firstNewCharacterPlugIndex)
			end

			RefreshUsedCharacterPlugItem(menuInstance)
		end
	end

	menuInstance.SetupTimestamp = _CScript.S09231836102136961342571202349857039()
	local menuWidgets = {}

	menuInstance.WidgetBinding.GetSubWidgetsByType("Menu", menuWidgets)

	for _, v in ipairs(menuWidgets) do
		SetupMenu(v)
	end
end

function ClearMenu(menuInstance)
	this.MemoryStateByMenuLabels[menuInstance.WidgetBinding.Label] = menuInstance.GetStateMemory()

	if menuInstance and _CScript.S09231836102136961342571202349857039() - menuInstance.SetupTimestamp > 1000 then
		local menuLabel = menuInstance.WidgetBinding.Label

		if menuLabel == "CardBackgroundMenu" then
			_EngineFuncs[356](MAN_PROGRESSION, "SetSeenAll", "CardBackgrounds")
		elseif menuLabel == "CardIconMenu" then
			_EngineFuncs[356](MAN_PROGRESSION, "SetSeenAll", "CardIcons")
		elseif menuLabel == "CharacterSkinMenu" then
			_EngineFuncs[356](MAN_PROGRESSION, "SetSeenAll", "Skins")
		elseif menuLabel == "CharacterPlugMenu" then
			_EngineFuncs[356](MAN_PROGRESSION, "SetSeenAll", "Plugs")
		elseif string.find(menuLabel, "EquipmentSkinMenu") then
			local equipmentID = tonumber(string.sub(menuLabel, string.len("EquipmentSkinMenu") + 1))
			local equipmentSkinIDs = {}

			for _, v in pairs(menuInstance.ScrollingItems) do
				table.insert(equipmentSkinIDs, v.ItemValue)
			end

			_EngineFuncs[356](MAN_PROGRESSION, "SetSeenAll", "EquipmentSkins", equipmentSkinIDs)
		end
	end

	local menuWidgets = {}

	menuInstance.WidgetBinding.GetSubWidgetsByType("Menu", menuWidgets)

	for _, v in ipairs(menuWidgets) do
		ClearMenu(v)
	end
end

function SetupPanel(panelInstance)
	_CScript.S07370095462542705278295602349857("Armory:SetupPanel")

	local panelTitleWidgetData = WID_Armory.PanelTitleWidgetData
	local panelTitleMatrix = _FFILocalFuncs[146](panelTitleWidgetData.LocalPosition, panelTitleWidgetData.LocalAngle, panelTitleWidgetData.LocalScale)

	if this.IsLockerRoom then
		panelTitleMatrix.T = panelTitleMatrix.T + this.LockerRoomTitleWidgetOffset
		panelTitleMatrix = panelTitleMatrix * this.LockerRoomTitleWidgetScale
	end

	local panelTitleWidgetInstance = panelInstance.WidgetBinding.AddSubWidgetData(panelTitleWidgetData, panelTitleMatrix)

	panelTitleWidgetInstance.WidgetBinding.GetSubWidgetByLabel("Text").SetText(panelInstance.PanelData.LongTitleLocID, true)

	if panelInstance.Menu then
		SetupMenu(panelInstance.Menu)
	end

	_CScript.S0739085425373811416208320234985()
end

function ClearPanel(panelInstance)
	if panelInstance.Menu then
		ClearMenu(panelInstance.Menu)
	end
end

function GetPanelMenuByLabel(panelInstance, label)
	if panelInstance and panelInstance.Menu then
		local panelMenu = panelInstance.Menu.WidgetBinding.Label == label and panelInstance.Menu or panelInstance.Menu.WidgetBinding.GetSubWidgetByLabel(label)

		return panelMenu
	end

	return nil
end

function AddPanelWidget(parentWidget, panelIndex)
	local currentTime = _CScript.S09231836102136961342571202349857039()
	local panelKeysToRemove = {}

	for k, v in pairs(this.RecylablePanelWidgets) do
		if v.DestroyTimestamp < currentTime then
			table.insert(panelKeysToRemove, k)
			v.PanelWidget.Destroy()
		end
	end

	for _, v in pairs(panelKeysToRemove) do
		this.RecylablePanelWidgets[v] = nil
	end

	local panelData = this.OrderedPanelsData[panelIndex]
	local panelWidget = nil

	if this.RecylablePanelWidgets[panelData.Label] then
		panelWidget = this.RecylablePanelWidgets[panelData.Label].PanelWidget
		this.RecylablePanelWidgets[panelData.Label] = nil
	else
		local menuWidgetData = WID_Armory[panelData.MenuWidgetDataName]
		local backgroundWidgetData = WID_Armory[panelData.BackgroundWidgetDataName]
		panelWidget = NewWidgetBaseInstance({
			Label = panelData.Label
		})
		panelWidget.PanelData = panelData
		panelWidget.PanelRotation = this.CurrentUserLookRotation
		panelWidget.PanelReferentialMatrix = ComputePanelReferentialMatrix(this.CurrentUserLookRotation)
		panelWidget.UserReferentialWidget = panelWidget.WidgetBinding.AddSubWidgetData({
			WidgetType = "Base"
		})
		panelWidget.Menu = panelWidget.UserReferentialWidget.WidgetBinding.AddSubWidgetData(menuWidgetData)
		panelWidget.Background = panelWidget.WidgetBinding.AddSubWidgetData(backgroundWidgetData)

		SetupPanel(panelWidget)
	end

	panelWidget.WidgetBinding.SetIsVisible(false)

	panelWidget.Timestamp = currentTime

	parentWidget.WidgetBinding.AddSubWidget(panelWidget)

	return panelWidget
end

function RemovePanelWidget(parentWidget, panelWidget, doNotRecycle)
	local currentTime = _CScript.S09231836102136961342571202349857039()

	if doNotRecycle or currentTime - panelWidget.Timestamp > 1000 then
		ClearPanel(panelWidget)
		parentWidget.WidgetBinding.RemoveSubWidget(panelWidget)
	else
		parentWidget.WidgetBinding.RemoveSubWidget(panelWidget, true)

		this.RecylablePanelWidgets[panelWidget.WidgetBinding.Label] = {
			PanelWidget = panelWidget,
			DestroyTimestamp = currentTime + 5000
		}
	end
end

function ClearPanelWidgets()
	for _, v in pairs(this.RecylablePanelWidgets) do
		v.PanelWidget.Destroy()
	end

	this.RecylablePanelWidgets = {}
end

function SwitchMirror(fromParams, toParams)
	if toParams ~= fromParams then
		local mirrorPanel = this.CapsuleReferentialRootWidgetInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.MirrorMenuData.Label)

		if mirrorPanel then
			if not fromParams and toParams then
				mirrorPanel.WidgetTweener.Play("Showing")
				mirrorPanel.WidgetTweener.Play(toParams.SettingName)
				mirrorPanel.WidgetTweener.SetRatio(toParams.SettingName, 1)
			elseif fromParams and not toParams then
				mirrorPanel.WidgetTweener.Play("Hiding")
			elseif fromParams and toParams then
				local mirrorWidget = mirrorPanel.WidgetBinding.GetSubWidgetByLabel("Mirror")

				if mirrorWidget then
					if fromParams.QuickTransition or toParams.QuickTransition then
						mirrorPanel.WidgetTweener.Play("QuickHiding", function ()
							mirrorPanel.WidgetTweener.Play("QuickShowing")
							mirrorPanel.WidgetTweener.Play(toParams.SettingName)
							mirrorPanel.WidgetTweener.SetRatio(toParams.SettingName, 1)
						end)
					else
						mirrorPanel.WidgetTweener.Stop(fromParams.SettingName)
						mirrorPanel.WidgetTweener.UnloadTween(toParams.SettingName)

						local tween = mirrorPanel.WidgetTweener.LoadTween(toParams.SettingName)
						local cameraPosInstruction = tween.GetInstruction("CameraLocalPosition", "Mirror")

						if cameraPosInstruction then
							local target = cameraPosInstruction.Begin + cameraPosInstruction.Change
							cameraPosInstruction.Begin = mirrorWidget.CameraLocalPosition:Clone()
							cameraPosInstruction.Change = target - cameraPosInstruction.Begin
						end

						local cameraAngleInstruction = tween.GetInstruction("CameraLocalAngle", "Mirror")

						if cameraAngleInstruction then
							local target = cameraAngleInstruction.Begin + cameraAngleInstruction.Change
							cameraAngleInstruction.Begin = mirrorWidget.CameraLocalAngle:Clone()
							cameraAngleInstruction.Change = target - cameraAngleInstruction.Begin
						end

						local cameraFocaleInstruction = tween.GetInstruction("CameraFocaleFactor", "Mirror")

						if cameraFocaleInstruction then
							local target = cameraFocaleInstruction.Begin + cameraFocaleInstruction.Change
							cameraFocaleInstruction.Begin = mirrorWidget.CameraFocaleFactor
							cameraFocaleInstruction.Change = target - cameraFocaleInstruction.Begin
						end

						local cameraBottomLeftInstruction = tween.GetInstruction("SetBottomLeft", "Mirror")

						if cameraBottomLeftInstruction then
							local target = cameraBottomLeftInstruction.Begin + cameraBottomLeftInstruction.Change
							cameraBottomLeftInstruction.Begin = mirrorWidget.MirrorBottomLeft
							cameraBottomLeftInstruction.Change = target - cameraBottomLeftInstruction.Begin
						end

						local cameraTopRightInstruction = tween.GetInstruction("SetTopRight", "Mirror")

						if cameraTopRightInstruction then
							local target = cameraTopRightInstruction.Begin + cameraTopRightInstruction.Change
							cameraTopRightInstruction.Begin = mirrorWidget.MirrorTopRight
							cameraTopRightInstruction.Change = target - cameraTopRightInstruction.Begin
						end

						local backgroundColorInstruction, subTween = tween.GetInstruction("Color", "Mirror/MirrorBackground")

						if backgroundColorInstruction and subTween.SubjectElement then
							local target = backgroundColorInstruction.Begin + backgroundColorInstruction.Change
							backgroundColorInstruction.Begin = subTween.SubjectElement.Color
							backgroundColorInstruction.Change = target - backgroundColorInstruction.Begin
						end

						tween.Play()
					end
				end
			end
		end
	end
end

function SwitchBackgroundMesh(fromParams, toParams, switchDirection)
	local backgroundMeshWidget = this.CapsuleReferentialRootWidgetInstance.WidgetBinding.GetSubWidgetByLabelPath("CapsuleBackground/BackgroundMesh")

	if backgroundMeshWidget then
		if switchDirection then
			if switchDirection ~= 0 and toParams and fromParams then
				local fromCursor = backgroundMeshWidget.CurrentAnimTimeSec and backgroundMeshWidget.CurrentAnimTimeSec / backgroundMeshWidget.CurrentAnimDurationSec or fromParams.Cursor
				local toCursor = toParams.Cursor

				if fromCursor ~= toCursor then
					if switchDirection > 0 then
						local range = toCursor - fromCursor

						if range < 0 then
							range = range + 1
						end

						backgroundMeshWidget.SetAnim(0, range / 0.1, true, false, fromCursor, nil, range)
					else
						local range = toCursor - fromCursor

						if range > 0 then
							range = range - 1
						end

						range = -range

						backgroundMeshWidget.SetAnim(0, range / 0.1, true, true, fromCursor, nil, range)
					end
				end
			end
		elseif toParams then
			backgroundMeshWidget.SetAnim(0, 0, false, false, toParams.Cursor)
		end
	end
end

function SwitchCoinsCounter(fromParams, toParams, isSwitch)
	if IsLBE then
		return
	end

	if fromParams ~= toParams then
		local coinsWidget = this.CapsuleReferentialRootWidgetInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.CoinsCounterWidgetData.Label)

		if coinsWidget then
			if not fromParams and toParams then
				local textWidget = coinsWidget.WidgetBinding.GetSubWidgetByLabel("Text")

				if textWidget and CurrentCoinsCount then
					textWidget.SetText(LOCfloat(tostring(math.floor(CurrentCoinsCount))))
				end

				coinsWidget.WidgetTweener.Play("Showing")
			elseif fromParams and not toParams then
				coinsWidget.WidgetTweener.Play("Hiding")
			end
		end
	end
end

function UpdateCoinsSequence(dt)
	local sequenceDuration = 1
	local counterScale = 1.2
	local dampFactor = 0.03

	if PlayCoinsSequence then
		if CurrentCoinsCount == TargetCoinsCount then
			PlayCoinsSequenceCounterScale = DampIIR(PlayCoinsSequenceCounterScale, 1, dampFactor, dt)

			if PlayCoinsSequenceCounterScale < 1.01 then
				PlayCoinsSequence = false
				PlayCoinsSequenceCounterScale = 1
			end
		else
			PlayCoinsSequenceTime = PlayCoinsSequenceTime + dt
			CurrentCoinsCount = _CScript.S026414473385570074520150023498(PlayCoinsSequenceOriginCount, TargetCoinsCount, math.min(PlayCoinsSequenceTime / sequenceDuration, 1))

			if PlayCoinsSequenceCounterScale < 1.01 then
				PlayCoinsSequenceCounterScale = counterScale
			else
				PlayCoinsSequenceCounterScale = DampIIR(PlayCoinsSequenceCounterScale, 1, dampFactor, dt)
			end
		end

		if this.CapsuleReferentialRootWidgetInstance then
			local coinsWidget = this.CapsuleReferentialRootWidgetInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.CoinsCounterWidgetData.Label)

			if coinsWidget then
				local textWidget = coinsWidget.WidgetBinding.GetSubWidgetByLabel("Text")

				if textWidget and CurrentCoinsCount then
					textWidget.SetText(LOCfloat(tostring(math.floor(CurrentCoinsCount))))
				end
			end
		end
	end
end

function NotifyShopContext(isInShopContext)
	if isInShopContext then
		this.IsInShopContextCounter = this.IsInShopContextCounter + 1

		if this.IsInShopContextCounter == 1 then
			local coinsWidget = this.CapsuleReferentialRootWidgetInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.CoinsCounterWidgetData.Label)

			if coinsWidget then
				coinsWidget.WidgetTweener.Resume("Shop", false)
			end
		end
	else
		this.IsInShopContextCounter = this.IsInShopContextCounter - 1

		if this.IsInShopContextCounter == 0 and this.CapsuleReferentialRootWidgetInstance then
			local coinsWidget = this.CapsuleReferentialRootWidgetInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.CoinsCounterWidgetData.Label)

			if coinsWidget then
				coinsWidget.WidgetTweener.Resume("Shop", true)
			end
		end
	end
end

function NotifyBuyingSequence(isInBuyingSequence, luaMediaIndex)
	if isInBuyingSequence then
		table.insert(this.IsInBuyingSequenceLua, luaMediaIndex)
	else
		for k, v in ipairs(this.IsInBuyingSequenceLua) do
			if v == luaMediaIndex then
				table.remove(this.IsInBuyingSequenceLua, k)

				break
			end
		end
	end
end

function CanBeInBuyingSequence(luaMediaIndex)
	return #this.IsInBuyingSequenceLua == 0 or this.IsInBuyingSequenceLua[1] == luaMediaIndex
end

function GetCoinsCounterMatrix()
	if this.CapsuleReferentialRootWidgetInstance then
		local coinsWidget = this.CapsuleReferentialRootWidgetInstance.WidgetBinding.GetSubWidgetByLabel(WID_Armory.CoinsCounterWidgetData.Label)

		if coinsWidget then
			local pictoWidget = coinsWidget.WidgetBinding.GetSubWidgetByLabel("Picto")

			if pictoWidget then
				return pictoWidget.WidgetBinding.GlobalMatrix
			end
		end
	end

	return nil
end

function ClosedEnter()
	ClearPanelWidgets()
end

function ClosedUpdate()
	return
end

function ClosedExit()
	return
end

function OpeningEnter()
	this.NeedToCloseArmory = false
	this.OpenCount = this.OpenCount + 1
	this.IsPlayerCardModified = false

	_EngineFuncs[356](MAN_SAVE, "SAVE_Increment", "ArmoryOpenCount")
	_EngineFuncs[356](this.UserLua, "DisableThrust", true)
	_EngineFuncs[356](this.UserLua, "SetBind", true, "Armory")
	_EngineFuncs[356](this.UserLua, "DropObjectNotOwnedByPlayer")
	LoadLoadout()

	this.CapsuleReferentialRootWidgetInstance = NewWidgetBaseInstance()

	this.CapsuleReferentialRootWidgetInstance.Create()

	if this.IsLockerRoom then
		this.CapsuleReferentialRootWidgetInstance.WidgetBinding.AddSubWidgetData(WID_Armory.LockerRoomBackgroundWidgetData)
	else
		this.CapsuleReferentialRootWidgetInstance.WidgetBinding.AddSubWidgetData(WID_Armory.CapsuleBackgroundWidgetData)
		this.CapsuleReferentialRootWidgetInstance.WidgetBinding.AddSubWidgetData(WID_Armory.MirrorMenuData, nil, false)
		this.CapsuleReferentialRootWidgetInstance.WidgetBinding.AddSubWidgetData(WID_Armory.CoinsCounterWidgetData, nil, false)
		this.CapsuleReferentialRootWidgetInstance.WidgetBinding.AddSubWidgetData(WID_Armory.PlayerSpeakersWidgetData)
	end

	this.CurrentPanelInstance = AddPanelWidget(this.CapsuleReferentialRootWidgetInstance, this.SelectedPanelIndex)

	this.OpeningTween.Play()

	if not this.IsLockerRoom then
		this.CapsuleBuilder.StartBuilding(this.CapsuleReferentialMatrix)
		SwitchBackgroundMesh(nil, this.CurrentPanelInstance.PanelData.ShowBackgroundMesh)
		SwitchMirror(nil, this.CurrentPanelInstance.PanelData.ShowMirror)
		SwitchCoinsCounter(nil, this.CurrentPanelInstance.PanelData.ShowCoinsCounter)
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Armory_Open")

	this.Opening_IsFadeStarted = false
	this.Opening_IsTeleported = false
	EnterTimer = TIME_GetUnpausedTime_MS()

	if INPUT_IsPadMode() and this.UserLua then
		_EngineFuncs[356](this.UserLua, "ToggleWatch")
	end
end

function OpeningUpdate()
	local skipTeleport = this.IsLockerRoom

	if not skipTeleport then
		if this.CapsuleBuilder.IsTransitioning() then
			if not this.Opening_IsFadeStarted then
				_EngineFuncs[356](FADE_MANAGER, "FadeTo", 1, 200, "Armory")

				this.Opening_IsFadeStarted = true
			end

			return
		elseif not this.Opening_IsTeleported then
			Teleport()

			this.Opening_IsTeleported = true

			_EngineFuncs[356](FADE_MANAGER, "FadeTo", 0, 200, "Armory")
			this.CurrentPanelInstance.WidgetBinding.SetIsVisible(true)
		end
	else
		this.CurrentPanelInstance.WidgetBinding.SetIsVisible(true)

		local headMat = _EngineFuncs[352](this.UserLua, 7)
		this.CapsuleReferentialMatrix.T = headMat.T:Clone()
		this.UserReferentialOrigin = this.CapsuleReferentialMatrix.T:Clone()
		this.UserReferentialMatrix = ComputeUserReferentialMatrix(this.CapsuleReferentialMatrix)
	end

	if not this.OpeningTween.Update(this.CurrentDT) or not skipTeleport and not this.Opening_IsTeleported then
		return
	end

	if skipTeleport and this.UserMotionID and _FFILocalFuncs[65](this.UserMotionID):Norm() > 1 then
		return
	end

	SetState(0, "Opened")
end

function OpeningExit()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Armory_Drone")
end

function OpenedEnter()
	AddHelpers(this.SelectedPanelIndex, this.CurrentPanelInstance.PanelRotation)
	ShowHelpers()

	if this.CurrentPanelInstance then
		if this.CurrentPanelInstance.WidgetBinding.Label == "EquipmentPanel" then
			if not this.IsLockerRoom then
				LIB_ARMORY_ShowHelperSlots()
			end
		elseif this.CurrentPanelInstance.WidgetBinding.Label == "HomePanel" then
			LIB_ARMORY_ShowHomePanel()
		elseif this.CurrentPanelInstance.WidgetBinding.Label == "ExitPanel" then
			LIB_ARMORY_ShowMirrorStats(this.UserPlayerID)
		elseif this.CurrentPanelInstance.WidgetBinding.Label == "CharacterPanel" and not this.IsLockerRoom then
			LIB_ARMORY_ShowCharacterPanel(this.SelectedCharacterTeamMediaMeshID)
		end
	end
end

function OpenedUpdate()
	if this.NeedToCloseArmory then
		SetState(0, "Closing")

		return
	end

	local canSwitchPanel = true
	local currentMenuInstance = this.CurrentPanelInstance.Menu

	if currentMenuInstance and this.CurrentPanelInstance.Menu.UpdateInput then
		canSwitchPanel = not currentMenuInstance.IsAnItemSelected()

		if currentMenuInstance.IsAnItemSelected(true) then
			SetState(0, "ItemSelectedIntro")

			return
		end
	end

	if canSwitchPanel then
		ShowHelpers()
		HandleSwitchInput()
	else
		HideHelpers()
	end
end

function OpenedExit()
	HideHelpers()
end

function ItemSelectedIntroEnter()
	if this.CurrentPanelInstance.WidgetBinding.Label ~= "CardPanel" then
		this.ItemSelectedIntroTween.Play()
	end
end

function ItemSelectedIntroUpdate()
	local isIntroDone = true

	if this.CurrentPanelInstance.WidgetBinding.Label ~= "CardPanel" then
		isIntroDone = this.ItemSelectedIntroTween.Update(this.CurrentDT) and isIntroDone
	end

	if isIntroDone then
		SetState(0, "ItemSelected")
	end
end

function ItemSelectedIntroExit()
	return
end

function ItemSelectedEnter()
	return
end

function ItemSelectedUpdate()
	if this.NeedToCloseArmory then
		SetState(0, "ItemSelectedOutro")

		return
	end

	if _CScript.S095209712121016804594074023498570398425146325278() ~= 0 or this.IsMainMenuOpened then
		return
	end

	if this.CurrentPanelInstance.WidgetBinding.Label == "CardPanel" then
		if LIB_ARMORY_IsPlayingCardIconSelectedSequence() or LIB_ARMORY_IsPlayingCardBackgroundSelectedSequence() then
			return
		end
	elseif this.CurrentPanelInstance.WidgetBinding.Label == "CharacterPanel" and LIB_ARMORY_IsPlayingCharacterSelectedSequence() then
		return
	end

	if not this.CurrentPanelInstance.Menu or not this.CurrentPanelInstance.Menu.IsAnItemSelected(true) then
		SetState(0, "ItemSelectedOutro")
	end
end

function ItemSelectedExit()
	LIB_ARMORY_StopHelperSlotsSelectedSequence()
	LIB_ARMORY_StopCardIconSelectedSequence()
	LIB_ARMORY_StopCardBackgroundSelectedSequence()
	LIB_ARMORY_StopCharacterSelectedSequence()
end

function ItemSelectedOutroEnter()
	if this.CurrentPanelInstance.WidgetBinding.Label ~= "CardPanel" then
		this.ItemSelectedOutroTween.Play()
	end
end

function ItemSelectedOutroUpdate()
	local isOutroDone = true

	if this.CurrentPanelInstance.WidgetBinding.Label ~= "CardPanel" then
		isOutroDone = this.ItemSelectedOutroTween.Update(this.CurrentDT) and isOutroDone
	end

	if isOutroDone then
		SetState(0, "Opened")
	end
end

function ItemSelectedOutroExit()
	return
end

function ClosingEnter(params)
	LIB_ARMORY_HideHelperSlots()
	LIB_ARMORY_HideMirrorStats()
	LIB_ARMORY_HideCharacterPanel()
	LIB_ARMORY_HideHomePanel()

	if not this.IsLockerRoom then
		this.CapsuleBuilder.StartDestroying()
		SwitchBackgroundMesh(this.CurrentPanelInstance.PanelData.ShowBackgroundMesh, nil)
		SwitchMirror(this.CurrentPanelInstance.PanelData.ShowMirror, nil)
		SwitchCoinsCounter(this.CurrentPanelInstance.PanelData.ShowCoinsCounter, nil)
	end

	this.IsHardClosing = false

	if params and params.IsHardClosing then
		this.IsHardClosing = true
	end

	if not this.IsHardClosing then
		this.ClosingTween.Play()
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Armory_Close")
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_UI_Menu_Armory_Drone")
	SaveLoadout()

	this.Closing_IsFadeStarted = false
	this.Closing_IsTeleported = false

	if INPUT_IsPadMode() and this.UserLua then
		_EngineFuncs[356](this.UserLua, "ToggleWatch", true)
	end
end

function ClosingUpdate()
	local skipTeleport = this.ExitToMapPath ~= nil or this.IsLockerRoom

	if this.IsHardClosing then
		RemoveHelpers()
		RemovePanelWidget(this.CapsuleReferentialRootWidgetInstance, this.CurrentPanelInstance, true)

		this.CurrentPanelInstance = nil

		if not skipTeleport then
			Teleport(true)
		end

		SetState(0, "Closed")

		return
	end

	if not this.ClosingTween.IsCompleted and this.ClosingTween.Update(this.CurrentDT) then
		RemoveHelpers()
		RemovePanelWidget(this.CapsuleReferentialRootWidgetInstance, this.CurrentPanelInstance, true)

		this.CurrentPanelInstance = nil
	end

	if not skipTeleport then
		if not this.Closing_IsFadeStarted and this.ClosingTween.GetRemainingTime() < 0.2 then
			_EngineFuncs[356](FADE_MANAGER, "FadeTo", 1, 200, "Armory")

			this.Closing_IsFadeStarted = true
		elseif this.ClosingTween.IsCompleted and not this.Closing_IsTeleported then
			_EngineFuncs[356](FADE_MANAGER, "FadeTo", 0, 200, "Armory")
			Teleport(true)

			this.Closing_IsTeleported = true
		end
	end

	if not this.ClosingTween.IsCompleted or this.CapsuleBuilder.IsTransitioning() or not skipTeleport and not this.Closing_IsTeleported then
		return
	end

	SetState(0, "Closed")
end

function ClosingExit()
	if this.CurrentPanelInstance then
		RemoveHelpers()
		RemovePanelWidget(this.CapsuleReferentialRootWidgetInstance, this.CurrentPanelInstance, true)

		this.CurrentPanelInstance = nil
	end

	this.CapsuleReferentialRootWidgetInstance.Destroy()

	this.CapsuleReferentialRootWidgetInstance = nil

	UpdateSpeakingPlayers()
	_EngineFuncs[356](this.UserLua, "DisableThrust", false)
	_EngineFuncs[356](this.UserLua, "SetBind", false, "Armory")
	TrackExit()
end

function SwitchEnter(switchDirection)
	LIB_ARMORY_HideHelperSlots()
	LIB_ARMORY_HideMirrorStats()
	LIB_ARMORY_HideCharacterPanel()
	LIB_ARMORY_HideHomePanel()

	this.PreviousPanelInstance = this.CurrentPanelInstance
	this.CurrentPanelInstance = AddPanelWidget(this.CapsuleReferentialRootWidgetInstance, this.SelectedPanelIndex)

	this.CurrentPanelInstance.WidgetBinding.SetIsVisible(true)
	this.SwitchOutTween.Play()
	this.SwitchInTween.Reset()

	if not this.IsLockerRoom then
		SwitchBackgroundMesh(this.PreviousPanelInstance.PanelData.ShowBackgroundMesh, this.CurrentPanelInstance.PanelData.ShowBackgroundMesh, switchDirection)
		SwitchMirror(this.PreviousPanelInstance.PanelData.ShowMirror, this.CurrentPanelInstance.PanelData.ShowMirror)
		SwitchCoinsCounter(this.PreviousPanelInstance.PanelData.ShowCoinsCounter, nil, true)
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Menu_Armory_SwitchPanel")
end

function SwitchUpdate()
	HandleSwitchInput()
	ForceReduceVarRes(this.World)

	if not this.SwitchOutTween.IsCompleted and this.SwitchOutTween.Update(this.CurrentDT) then
		RemovePanelWidget(this.CapsuleReferentialRootWidgetInstance, this.PreviousPanelInstance)

		this.PreviousPanelInstance = nil
	end

	if (_CScript.S095209712121016804594074023498570398425146325278() ~= 0 or this.IsMainMenuOpened) and this.SwitchInTween.GetCurrentRatio() <= 0 then
		if this.NeedToCloseArmory then
			SetState(0, "Closing", {
				IsHardClosing = true
			})
		end

		return
	end

	if this.SwitchOutTween.GetCurrentRatio() > 0 and this.SwitchOutTween.GetCurrentRatio() < 1 or this.SwitchInTween.GetCurrentRatio() > 0 and this.SwitchInTween.GetCurrentRatio() < 1 and this.CurrentPanelInstance.IsReady() then
		_EngineFuncs[356](this.UserLua, "NotifyArmorySwitchPanel")

		local headMat = _EngineFuncs[352](this.UserLua, 7)
		this.CapsuleReferentialMatrix.T = DampIIR(this.CapsuleReferentialMatrix.T, headMat.T, 0.05, this.CurrentDT)
		this.CapsuleReferentialMatrix.T.w = 1
		this.UserReferentialOrigin = this.CapsuleReferentialMatrix.T:Clone()
		this.UserReferentialMatrix = ComputeUserReferentialMatrix(this.CapsuleReferentialMatrix)

		if not this.IsLockerRoom then
			SwitchCoinsCounter(nil, this.CurrentPanelInstance.PanelData.ShowCoinsCounter, true)
		end
	end

	if not this.SwitchInTween.IsPlayingOrPaused() then
		this.SwitchInTween.Play()

		return
	elseif not this.SwitchInTween.Update(this.CurrentDT) then
		return
	end

	SetState(0, "Opened")
end

function SwitchExit()
	if this.PreviousPanelInstance then
		RemovePanelWidget(this.CapsuleReferentialRootWidgetInstance, this.PreviousPanelInstance)

		this.PreviousPanelInstance = nil
	end

	RemoveHelpers()
end

function TrackExit()
	if EnterTimer and TIME_GetUnpausedTime_MS() then
		TRACK_SendTag("armory.close", {
			duration = (TIME_GetUnpausedTime_MS() - EnterTimer) / 1000,
			characterInfo = this.SelectedCharacterTeamMediaMeshID,
			coin = CurrentCoinsCount
		})

		EnterTimer = nil
	end
end
