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

local MAN_SPAWN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SPAWN.LUA")
local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")

local function SPANW_LogOut()
	return
end

local SpawningEquipmentInfos = {}
local ObjectListToDestroy = nil
local DestroyCounter = 0
local GunModeEquipmentTemplate = {
	{
		IsEquipment = false,
		Name = "Player_Equipment/Infinite/SunBlaster_infinite"
	},
	[2] = {
		IsEquipment = false,
		Name = "Player_Equipment/Infinite/RockerLauncher_infinite"
	},
	[5] = {
		IsEquipment = false,
		Name = "Player_Equipment/Infinite/Railgun_infinite"
	},
	[4] = {
		IsEquipment = false,
		Name = "Player_Equipment/Infinite/Slingshot_infinite"
	},
	[6] = {
		IsEquipment = false,
		Name = "Player_Equipment/Infinite/CosmicRipper_infinite"
	},
	[12] = {
		IsEquipment = false,
		Name = "Player_Equipment/Infinite/shotgun_infinite"
	},
	[7] = {
		IsEquipment = false,
		Name = "Player_Equipment/Infinite/doublebarrel_infinite"
	},
	[8] = {
		IsEquipment = true,
		Name = "Player_Equipment/LightSaber"
	}
}

function DeleteScene(netName)
	local sceneID = _EngineFuncs[357](WORLDIA, "WORLD_AI_GetSceneIdFromNetName", netName)

	_EngineFuncs[356](WORLDIA, "WORLD_AI_RegisterDestroy", sceneID)
end

local function GetEquipmentKey(equipment)
	return tostring(equipment.Type) .. tostring(equipment.Side) .. tostring(equipment.Template)
end

local EquipmentsTPL = {}

function PreloadEquipments()
	if SpawnParams.Equipments then
		for _, equipment in pairs(SpawnParams.Equipments) do
			PreloadEquipment(equipment)
		end
	end

	if SpawnParams.Vehicle then
		PreloadVehicle(SpawnParams.Vehicle)
	end

	if SpawnParams.EventEquipments then
		for _, equipment in pairs(SpawnParams.EventEquipments) do
			equipment.IsEvent = true

			PreloadEquipment(equipment)
		end
	end

	for _, template in pairs(GunModeEquipmentTemplate) do
		local equipment = {
			Type = "Pocket",
			Side = template.IsEquipment and 4 or 2,
			Template = template.Name
		}

		PreloadEquipment(equipment)

		local equipment = {
			Type = "Pocket",
			Side = template.IsEquipment and 3 or 1,
			Template = template.Name
		}

		PreloadEquipment(equipment)
	end
end

function PreloadEquipment(equipment)
	local key = GetEquipmentKey(equipment)

	if not EquipmentsTPL[key] then
		equipment.OverideParameters = equipment.OverideParameters or {}

		local function callBack(sceneID, lua)
			OnEquipmentSpawned(sceneID, lua, equipment, _CScript.S03770792633994897650922102349857039842514())
		end

		EquipmentsTPL[key] = PreloadTemplate(this, equipment.Template, DeepCopy(equipment.OverideParameters), callBack)
	end
end

function OnEquipmentSpawned(sceneID, lua, equipment, playerLUA)
	if IsMaster() then
		local isAlive = IsAlive()

		_EngineFuncs[349]("Callback for equipment scene " .. tostring(sceneID) .. " type " .. tostring(equipment.Type) .. " on lua " .. tostring(_EngineFuncs[295](_CScript.S03770792633994897650922102349857039842514())) .. " \nis alive = " .. tostring(isAlive))

		if isAlive then
			AttachEquipment(sceneID, lua, equipment, _CScript.S03770792633994897650922102349857039842514(), this.IsRespawn)

			if equipment.IsEvent then
				local sceneMediaIndex = LUA_GetSceneMediaIndex(lua)

				if sceneMediaIndex then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Tuto_Weapon_Spawn")
					_EngineFuncs[356](MAN_FX, "AddSpawnFX", sceneMediaIndex, 1000)
				end
			end
		else
			_EngineFuncs[356](WORLDIA, "WORLD_AI_RegisterDestroy", sceneID)
		end
	end

	SpawningEquipmentInfos[sceneID] = nil
end

function CanRespawnEquipment(equipment)
	return (equipment.Type ~= "Pocket" or not isSlotFull(equipment.Side)) and equipment.Type ~= "Watch"
end

function SpawnEquipments(fromRespawn)
	if IsMaster() then
		if SpawnParams.Equipments then
			SPANW_LogOut("SpawnEquipments")

			local isClearEquipments = nil
			local gameParams = _EngineFuncs[357](GAME_MANAGER, "GetGameParams")

			if gameParams.UpdateGunOnKill then
				local weapons = _EngineFuncs[357](GAME_MANAGER, "GetCurrentGuns", this.PlayerID)
				isClearEquipments = weapons.ClearEquipments
			end

			if not this.IsBot then
				for _, equipment in pairs(SpawnParams.Equipments) do
					if (not fromRespawn or CanRespawnEquipment(equipment)) and (not isClearEquipments or equipment.Side ~= 3 and equipment.Side ~= 4) then
						SpawnEquipment(equipment)
					end
				end
			end
		end

		if SpawnParams.Vehicle then
			SpawnVehicle(SpawnParams.Vehicle)
		end
	end
end

function SpawnGunModeWeapons(weapons, isSpawn)
	if IsMaster() then
		DeleteEquipments(weapons.ClearEquipments)

		if not isSpawn then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Tuto_Weapon_Spawn")
		end

		local isLeftHanded = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "LeftHanded")
		local slotBinding = {
			[isLeftHanded and "Main" or "Second"] = {
				Down = 2,
				Up = 4
			},
			[isLeftHanded and "Second" or "Main"] = {
				Down = 1,
				Up = 3
			}
		}

		if weapons.MainHand then
			local weaponID = weapons.MainHand
			local template = GunModeEquipmentTemplate[weaponID]
			local equipment = {
				Type = "Pocket",
				Side = template.IsEquipment and slotBinding.Main.Up or slotBinding.Main.Down,
				DirectInHand = not isSpawn,
				Template = template.Name
			}

			_EngineFuncs[347]("[GUNMODE] MainHand ", weaponID, template, equipment)
			SpawnEquipment(equipment)
		end

		if weapons.SecondHand then
			local weaponID = weapons.SecondHand
			local template = GunModeEquipmentTemplate[weaponID]
			local equipment = {
				Type = "Pocket",
				Side = template.IsEquipment and slotBinding.Second.Up or slotBinding.Second.Down,
				DirectInHand = not isSpawn,
				Template = template.Name
			}

			_EngineFuncs[347]("[GUNMODE] SecondHand ", weaponID, template, equipment)
			SpawnEquipment(equipment)
		end
	end
end

function SpawnEventEquipments()
	if IsMaster() and SpawnParams.EventEquipments then
		for _, equipment in pairs(SpawnParams.EventEquipments) do
			SpawnEquipment(equipment)
		end
	end
end

function SpawnEquipment(equipment)
	local template = EquipmentsTPL[GetEquipmentKey(equipment)]
	local spawnMatrix = Matrix()
	local spawnSceneCenter, spawnSceneMediaIndex = GetCenterOfBodyObject()

	if spawnSceneMediaIndex and spawnSceneCenter then
		spawnMatrix.T = _EngineFuncs[285](spawnSceneMediaIndex, spawnSceneCenter).T
	end

	local sceneID = InstanciateTemplateNet(this.World, template, spawnMatrix, equipment.Type == "Watch")
	SpawningEquipmentInfos[sceneID] = equipment

	_EngineFuncs[349]("[LIB_SPAWN] SpawnEquipment ", equipment, " for ", this.PlayerID, "(sceneID ", sceneID, ")")
end

function AttachEquipment(sceneID, lua, equipment, playerLUA, isRespawn)
	_EngineFuncs[347]("[LIB_SPAWN] AttachEquipment ", sceneID, lua, equipment, playerLUA, isRespawn)

	local hasAttached = false

	if equipment.Type == "Pocket" then
		if lua then
			_EngineFuncs[347]("[LIB_SPAWN] attachToSlot ", equipment.Side, lua, SpawningEquipmentInfos[sceneID])

			if SpawningEquipmentInfos[sceneID].DirectInHand then
				attachToHand(equipment.Side, lua)
			else
				attachToSlot(equipment.Side, lua)
			end

			if equipment.Side == 3 or equipment.Side == 4 then
				_EngineFuncs[384](lua, "SetDisplayDisablingReasons", 2, false)
			end

			hasAttached = true
		end
	elseif equipment.Type == "Watch" then
		_EngineFuncs[356](lua, "OnWatchAttached", playerLUA, isRespawn)

		WatchLua = lua
		hasAttached = true
	end

	equipment.IsAttached = hasAttached
end

function DropEquipment()
	if SpawnParams.DropHeldItemOnRespawn then
		_EngineFuncs[351]("[GPP]Drop Equipment do not work for now, if we need to add it back ask Morgan")
	end

	if IsMaster() then
		DropObject(2)
		DropObject(1)
	end
end

function DeleteEquipments(deleteAll)
	if IsMaster() then
		ObjectListToDestroy = ObjectListToDestroy or {}
		DestroyCounter = 0
		local rightSideObject = GetGrabbedObject(2)
		local leftSideObject = GetGrabbedObject(1)
		local needDestruction = false

		if rightSideObject and _CScript.S0427097092706268675145110234985703984251(rightSideObject.lua) then
			local skipDestroyOnDeath = _EngineFuncs[357](rightSideObject.lua, "this", "SkipDestroyOnDeath")

			if not skipDestroyOnDeath then
				local sceneId = _EngineFuncs[357](rightSideObject.lua, "this", "SceneId")
				ObjectListToDestroy[sceneId] = rightSideObject.lua
				needDestruction = true

				_EngineFuncs[359](rightSideObject.lua, "EXPLODEWP_OnPlayerAskedDestruction")
				DropObject(2)
				_EngineFuncs[347]("[EQUIPMENT DESTROY] register for WORLD_AI_RegisterDestroy ", _EngineFuncs[295](rightSideObject.lua), " for player ", this.PlayerID)
			else
				_EngineFuncs[347]("[EQUIPMENT DESTROY] skipDestroyOnDeath ", _EngineFuncs[295](rightSideObject.lua), " for player ", this.PlayerID)
			end
		end

		if leftSideObject and _CScript.S0427097092706268675145110234985703984251(leftSideObject.lua) then
			local skipDestroyOnDeath = _EngineFuncs[357](leftSideObject.lua, "this", "SkipDestroyOnDeath")

			if not skipDestroyOnDeath then
				local sceneId = _EngineFuncs[357](leftSideObject.lua, "this", "SceneId")
				ObjectListToDestroy[sceneId] = leftSideObject.lua
				needDestruction = true

				_EngineFuncs[347]("[EQUIPMENT DESTROY] register for WORLD_AI_RegisterDestroy ", _EngineFuncs[295](leftSideObject.lua), " for player ", this.PlayerID)
				_EngineFuncs[359](leftSideObject.lua, "EXPLODEWP_OnPlayerAskedDestruction")
				DropObject(1)
			else
				_EngineFuncs[347]("[EQUIPMENT DESTROY] skipDestroyOnDeath ", _EngineFuncs[295](leftSideObject.lua), " for player ", this.PlayerID)
			end
		end

		local objects = GetObjectsOwnedByPlayer()

		for motionID, _ in pairs(objects) do
			local lua = _CScript.S053800167471736753394882023498570(motionID)

			if lua and _CScript.S0427097092706268675145110234985703984251(lua) then
				local sceneID = _EngineFuncs[357](lua, "this", "SceneId")

				if sceneID and not ObjectListToDestroy[sceneID] then
					local skipDestroy = LUA_IsFlagPresent(lua, 512)
					local skipDestroyOnDeath = LUA_IsFlagPresent(lua, 1024)

					if not skipDestroy and (deleteAll or not skipDestroyOnDeath) then
						ObjectListToDestroy[sceneID] = lua

						_EngineFuncs[359](lua, "EXPLODEWP_OnPlayerAskedDestruction")

						needDestruction = true

						detachFromSlot(motionID)
						_EngineFuncs[347]("[EQUIPMENT DESTROY] register for WORLD_AI_RegisterDestroy ", _EngineFuncs[295](lua), " for player ", this.PlayerID)
					else
						_EngineFuncs[347]("[EQUIPMENT DESTROY] skipDestroy ", _EngineFuncs[295](lua), " for player ", this.PlayerID)
					end
				end
			end
		end
	end
end

function LIBSPAWN_DeleteEquipmentsUpdate()
	if ObjectListToDestroy then
		if DestroyCounter > 1 then
			for sceneId, lua in pairs(ObjectListToDestroy) do
				_EngineFuncs[347]("[EQUIPMENT DESTROY] WORLD_AI_RegisterDestroy ", _EngineFuncs[295](lua), " for player ", this.PlayerID)
				_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", sceneId)
			end

			ObjectListToDestroy = nil
			DestroyCounter = 0
		else
			DestroyCounter = DestroyCounter + 1000
		end
	end
end

function PreloadVehicle(vehicleParams)
	vehicleParams.TemplateKey = PreloadTemplate(this, SpawnParams.Vehicle.Template, nil, function (sceneID, lua)
		OnVehicleSpawned(sceneID, lua, vehicleParams)
	end)
end

function OnVehicleSpawned(sceneID, lua, vehicleParams)
	if IsMaster() then
		_EngineFuncs[356](lua, "SetOwnerLua", _CScript.S03770792633994897650922102349857039842514())
	end
end

function SpawnVehicle(vehicleParams)
	local template = vehicleParams.TemplateKey
	local spawnMatrix = _FFILocalFuncs[78](this.MotionID)
	spawnMatrix.T.z = spawnMatrix.T.z - 1000
	local sceneID = InstanciateTemplateNet(this.World, template, spawnMatrix)
end

function SpawnPlayerMaster()
	if not this.IsBot then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Mc_Spawn")
	end

	InitBooster()

	local gameParams = _EngineFuncs[357](GAME_MANAGER, "GetGameParams")

	if gameParams.UpdateGunOnKill then
		local weapons = _EngineFuncs[357](GAME_MANAGER, "GetCurrentGuns", this.PlayerID)

		SpawnGunModeWeapons(weapons, true)
	end

	SpawnEquipments()

	if this.SpawnContext then
		if not IsCursorMode then
			RestoreContextInHands(this.SpawnContext.ContextInHands)
		end

		RestoreContextAim(this.SpawnContext.ContextAim)
	end

	UpdateMotionTeamFlags()
end

POST_EFFECT = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\POST_EFFECT.LUA")

function RespawnPlayerMaster(keepEquipment)
	internal_AimMatrix = Matrix()
	internal_AimMatrix.T.w = 1
	BodyYaw = 0

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_Jetpack_Boost_Respawn")
	InitBooster()

	local playerID = this.PlayerID

	ObjectsBackToSlot()

	local mat = _EngineFuncs[359](MAN_SPAWN, "GetSpawnMatrixReoriented", playerID, nil, true, true)

	_EngineFuncs[347]("[LIB_SPAWN] RespawnPlayerMaster", playerID)
	teleportPlayer(mat)

	NetProxy.LastRespawnMatrix = mat

	if not keepEquipment then
		_EngineFuncs[377](175, "PostMotionSpawnEquipment")
	end

	SetBind(false, "Death")

	bodyMat = nil

	UpdateMotionTeamFlags()

	if IsMasterPlayer() then
		_EngineFuncs[356](POST_EFFECT, "POST_EFFECT_RESET")
	end
end

function PostMotionSpawnEquipment()
	local gameParams = _EngineFuncs[357](GAME_MANAGER, "GetGameParams")
	local text = gameParams.UpdateGunOnKill and "Gunmode" or "Classic"

	_EngineFuncs[349]("[LIB_SPAWN]Spawn " .. text .. " equipment")

	if gameParams.UpdateGunOnKill then
		local weapons = _EngineFuncs[357](GAME_MANAGER, "GetCurrentGuns", this.PlayerID)

		SpawnGunModeWeapons(weapons, true)
	else
		SpawnEquipments(true)
	end

	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "PostMotionSpawnEquipment")
end

function RespawnPlayerSlave(afterDeath, keepEquipment)
	if NetProxy.LastRespawnMatrix then
		teleportPlayer(NetProxy.LastRespawnMatrix)
	else
		_EngineFuncs[351]("NetProxy.LastRespawnMatrix has not been setted for slave respawn (respawn of " .. _CScript.S064917547925152843603234023498570398425(this.NetID) .. ")")
	end
end

function UpdateMotionTeamFlags()
	local team = GetTeam()

	if team then
		local teamFlag = nil

		if team == 1 then
			teamFlag = 16
		else
			teamFlag = 8
		end

		local flags = bit.bor(1, teamFlag)

		_EngineFuncs[241](MotionHead, flags)
		_EngineFuncs[241](MotionTorso, flags)
		_EngineFuncs[241](Hands[2].col, flags)
		_EngineFuncs[241](Hands[1].col, flags)
	else
		local flags = 1

		_EngineFuncs[241](MotionHead, flags)
		_EngineFuncs[241](MotionTorso, flags)
		_EngineFuncs[241](Hands[2].col, flags)
		_EngineFuncs[241](Hands[1].col, flags)
	end
end

function SpawnLoot()
	if SpawnParams.DropsOnDeath then
		if not this.LootCount then
			this.LootCount = 0
		end

		this.DeathCounter = this.DeathCounter and this.DeathCounter + 1 or 0

		for _, drop in pairs(SpawnParams.DropsOnDeath) do
			if not drop.DropFrequency or this.DeathCounter % drop.DropFrequency == 0 then
				this.LootCount = this.LootCount + 1

				InstanciateTemplate(WORLDIA, _CScript.S064917547925152843603234023498570398425(this.NetID) .. ":Loot:" .. this.LootCount, drop.TemplateName, _FFILocalFuncs[78](this.MotionID), drop.OverideParameters)
			end
		end
	end
end

InventoryHandsSideList = {
	1,
	2
}

function GetContextInHands()
	local contextInHands = {}

	for _, v in pairs(InventoryHandsSideList) do
		local hand = Hands[v]

		if hand.objectGrabbed and hand.objectGrabbed.lua and not hand.dropObject then
			local netId = LUA_GetNetID(hand.objectGrabbed.lua)

			if netId then
				table.insert(contextInHands, {
					HandSide = v,
					NetID = netId
				})
			end
		end
	end

	return contextInHands
end

function RestoreContextInHands(contextInHands)
	if contextInHands then
		for _, v in pairs(contextInHands) do
			local objectLua = _EngineFuncs[162](v.NetID)

			if objectLua then
				local motionID = LUA_GetMotionID(objectLua)

				SetCurrentObjectToGrab(v.HandSide, objectLua, motionID, true, true)
			end
		end
	end
end

function GetContextAim()
	local contextAim = {
		AimMatrix = internal_AimMatrix,
		BodyYaw = BodyYaw
	}

	return contextAim
end

function RestoreContextAim(contextAim)
	if contextAim then
		internal_AimMatrix = contextAim.AimMatrix
		BodyYaw = contextAim.BodyYaw
	end
end

function INVENTORY_Preload()
	if this.Loadout then
		this.PlugID = this.Loadout.CharacterPlugID
		this.SkinID = this.Loadout.CharacterSkinID

		if SpawnParams and not SpawnParams.IgnoreLoadoutEquipment then
			INVENTORY_AddLoadoutInSpawnParams(this.Loadout, SpawnParams)
		end
	end

	if SpawnParams and _CScript.S0012161490807920329185850234985703984251463("spaceship") then
		SpawnParams.Vehicle = {
			Template = "Vehicles/Xwing"
		}
	end

	PreloadEquipments()
end

function INVENTORY_Init()
	OnLuaEnd(EndLibSpawn)
end

function INVENTORY_AddLoadoutInSpawnParams(loadout, spawnParams)
	if loadout then
		local equipmentsToAdd = {}

		if loadout.LeftGadgetEquipmentID then
			local templateName = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", loadout.LeftGadgetEquipmentID, "TemplateName")

			table.insert(equipmentsToAdd, {
				Side = 4,
				Type = "Pocket",
				Template = templateName
			})
		end

		if loadout.RightGadgetEquipmentID then
			local templateName = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", loadout.RightGadgetEquipmentID, "TemplateName")

			table.insert(equipmentsToAdd, {
				Side = 3,
				Type = "Pocket",
				Template = templateName
			})
		end

		for _, v in ipairs(equipmentsToAdd) do
			for i = 1, #spawnParams.Equipments do
				if spawnParams.Equipments[i].Side == v.Side then
					table.remove(spawnParams.Equipments, i)

					break
				end
			end

			table.insert(spawnParams.Equipments, v)
		end
	end
end

function INVENTORY_AddDisplayDisablingReasons(reasonFlags)
	for _, slot in pairs(Slots) do
		if slot and slot.objectLua then
			_EngineFuncs[356](slot.objectLua, "AddDisplayDisablingReasons", reasonFlags)
		end
	end
end

function INVENTORY_RemoveDisplayDisablingReasons(reasonFlags)
	for _, slot in pairs(Slots) do
		if slot and slot.objectLua then
			_EngineFuncs[356](slot.objectLua, "RemoveDisplayDisablingReasons", reasonFlags)
		end
	end
end

function INVENTORY_AddPhysicDisablingReasons(reasonFlags)
	for _, slot in pairs(Slots) do
		if slot and slot.objectLua then
			_EngineFuncs[356](slot.objectLua, "AddPhysicDisablingReasons", reasonFlags)
		end
	end
end

function INVENTORY_RemovePhysicDisablingReasons(reasonFlags)
	for _, slot in pairs(Slots) do
		if slot and slot.objectLua then
			_EngineFuncs[356](slot.objectLua, "RemovePhysicDisablingReasons", reasonFlags)
		end
	end
end

function INVENTORY_UpdateMasterPrio(prio)
	for _, slot in pairs(Slots) do
		if slot and slot.objectLua then
			_EngineFuncs[356](slot.objectLua, "NET_SetMasterPrio", prio)
		end
	end
end

function INVENTORY_OnDeathExit()
	for _, slot in pairs(Slots) do
		if slot and slot.objectLua then
			_EngineFuncs[356](slot.objectLua, "EQUIPMENT_OnDeathExit")
		end
	end
end

function INVENTORY_GetSkinIDForEquipmentID(equipmentID)
	if this.Loadout and this.Loadout.SelectedSkinByEquipment then
		local equipmentSkinID = this.Loadout.SelectedSkinByEquipment[equipmentID]

		if equipmentSkinID then
			local skinID = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "EquipmentSkins", equipmentSkinID, "SkinID")

			return skinID
		end
	end

	return nil
end

function INVENTORY_ContainsMotion(motionID)
	for k, slot in pairs(Slots) do
		if slot.colForGrab == motionID or slot.motionId == motionID then
			return true
		end
	end

	return false
end

function INVENTORY_SetLoadout(loadout)
	local currentSelectedSkinByEquipment = this.Loadout and this.Loadout.SelectedSkinByEquipment or nil
	local newSelectedSkinByEquipment = loadout and loadout.SelectedSkinByEquipment or nil
	local isSkinByEquipmentChanged = false

	if not currentSelectedSkinByEquipment and newSelectedSkinByEquipment or currentSelectedSkinByEquipment and not newSelectedSkinByEquipment then
		isSkinByEquipmentChanged = true
	elseif currentSelectedSkinByEquipment and newSelectedSkinByEquipment then
		for k, v in pairs(newSelectedSkinByEquipment) do
			if currentSelectedSkinByEquipment[k] ~= v then
				isSkinByEquipmentChanged = true

				break
			end
		end

		if not isSkinByEquipmentChanged then
			for k, v in pairs(currentSelectedSkinByEquipment) do
				if newSelectedSkinByEquipment[k] ~= v then
					isSkinByEquipmentChanged = true

					break
				end
			end
		end
	end

	this.Loadout = loadout

	if loadout then
		PLUG_SetPlugID(loadout.CharacterPlugID)
		SKIN_SetSkinID(loadout.CharacterSkinID)
	else
		PLUG_SetPlugID(nil)
		SKIN_SetSkinID(nil)
	end

	if isSkinByEquipmentChanged then
		for _, slot in pairs(Slots) do
			if slot and slot.objectLua then
				_EngineFuncs[356](slot.objectLua, "EQUIPMENT_OnSkinByEquipmentChanged", _CScript.S03770792633994897650922102349857039842514())
			end
		end
	end
end

function EndLibSpawn()
	DeleteEquipments(true)
end
