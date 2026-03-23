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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_WIDGET.LUA")
dofile(".\\LUA\\AI\\LIB_DATABASES_UTILS.LUA")

MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
AreDatabasesUpdatedFromServer = false
OnDatabasesUpdatedCallbacks = {}
DbList = {}
DatabasesServerResult = nil
DatabasesServerVersion = 0
DatabasesServerPatch = nil
IsDatabasesPatchReceived = nil
IsServerTimeReceived = nil
IsMaster = nil
IsLobby = nil
DateTimeInfo = nil
MapSessionId = nil
IsWaitingMasterSync = nil
IsWaitingMasterSyncTimestamp = nil
IsDevMode = _CScript.S0012161490807920329185850234985703984251463("dev")
IsOffline = _CScript.S06961755759766206358600902349857()

function LogOutD(...)
	_EngineFuncs[347]("##C909[MAN_DATABASES]##C999 ", _CScript.S09170199977691478543139802349857039842(), ...)
end

function GetDbElement(dbName, dbElementID)
	return DbList[dbName].DbElements[dbElementID]
end

function GetDbElementField(dbName, dbElementID, fieldKey)
	local dbElement = DbList[dbName].DbElements[dbElementID]

	if dbElement then
		return dbElement[fieldKey]
	end

	return nil
end

function GetCommonElement(dbName, commonElementName)
	return DbList[dbName].CommonElements[commonElementName]
end

function GetCommonElementField(dbName, commonElementName, fieldKey)
	local commonElement = DbList[dbName].CommonElements[commonElementName]

	if commonElement then
		return commonElement[fieldKey]
	end

	return nil
end

function GetDbElements(dbName, iDsOnly)
	local tmpResult = {}
	local dbElements = DbList[dbName].DbElements
	local dbDescriptor = DbList[dbName].DbDescriptor
	local checkVersion = dbDescriptor and dbDescriptor.CheckVersion
	local needShopInfo = dbDescriptor and dbDescriptor.NeedShopInfo
	local sortFunction = dbDescriptor and dbDescriptor.SortFunction
	local ignoreShopInfo = IsDevMode or IsOffline

	if checkVersion and needShopInfo then
		for k, v in pairs(dbElements) do
			if IsDbElementInThisVersion(v) and (v.ShopInfo and v.ShopInfo.Price or ignoreShopInfo) then
				table.insert(tmpResult, {
					K = k,
					V = v
				})
			end
		end
	elseif checkVersion then
		for k, v in pairs(dbElements) do
			if IsDbElementInThisVersion(v) then
				table.insert(tmpResult, {
					K = k,
					V = v
				})
			end
		end
	elseif needShopInfo then
		for k, v in pairs(dbElements) do
			if v.ShopInfo and v.ShopInfo.Price or ignoreShopInfo then
				table.insert(tmpResult, {
					K = k,
					V = v
				})
			end
		end
	else
		for k, v in pairs(dbElements) do
			table.insert(tmpResult, {
				K = k,
				V = v
			})
		end
	end

	local result = {}

	if iDsOnly then
		if sortFunction then
			table.sort(tmpResult, sortFunction)
		end

		for _, v in ipairs(tmpResult) do
			table.insert(result, v.K)
		end
	else
		for _, v in ipairs(tmpResult) do
			result[v.K] = v.V
		end
	end

	return result
end

function GetCommonElements(dbName)
	return DbList[dbName].CommonElements
end

function GetAllDbElementIDs(dbName)
	local dbElements = DbList[dbName].DbElements
	local result = {}

	for k, _ in ipairs(dbElements) do
		table.insert(result, k)
	end

	return result
end

function GetFilteredDbElementIDs(dbName, dbElementIds, allowedFilters, forbiddenFilters)
	local result = FilterDbElementIDs(DbList[dbName].DbElements, dbElementIds, allowedFilters, forbiddenFilters)

	return result
end

function FillDatabases()
	DbList = {}
	local filesList = _EngineFuncs[259]("./DATA/DATABASES/")
	local prefixLength = string.len("DB_")

	for _, file in ipairs(filesList) do
		if string.sub(file, 1, prefixLength) == "DB_" and not string.find(file, ".Server") then
			local filePath = "./DATA/DATABASES/" .. file
			local dbName = string.sub(file, prefixLength + 1, string.find(file, "%.") - 1)
			local dbData = nil

			if string.find(filePath, ".lua") or string.find(filePath, ".LUA") then
				dbData = dofile(filePath)
			elseif string.find(filePath, ".json") or string.find(filePath, ".JSON") then
				dbData = JSON_dofile(filePath)
			end

			local dbDescriptor = dbData.DbDescriptor or {}
			dbDescriptor.FilePath = filePath
			dbDescriptor.SortFunction = dbDescriptor.SortType and _G[dbDescriptor.SortType] or nil
			DbList[dbName] = {
				DbElements = dbData.DbElements,
				CommonElements = dbData.CommonElements or {},
				DbDescriptor = dbDescriptor
			}
		end
	end

	for familyID, familyElement in pairs(DbList.CharacterFamilies.DbElements) do
		familyElement.CharacterAttributes.PlayerMaxArmor = familyElement.CharacterAttributes.PlayerMaxOxygen

		if familyElement.CharacterMeshesList then
			for _, meshID in pairs(familyElement.CharacterMeshesList) do
				local meshDbElement = DbList.CharacterMeshes.DbElements[meshID]

				if meshDbElement then
					meshDbElement.TeamMediaFamilyID = familyID
				end
			end
		end
	end

	for characterMeshID, characterMeshElement in pairs(DbList.CharacterMeshes.DbElements) do
		characterMeshElement.ModelID = characterMeshID
		characterMeshElement.CharacterTextures = {}
		local textures = characterMeshElement.Textures.Character

		for baseTexture, replaceTextures in pairs(textures) do
			local textureEntry = {
				base = baseTexture,
				replace = {}
			}

			for i = 0, 6 do
				textureEntry.replace[i] = replaceTextures[i]
			end

			table.insert(characterMeshElement.CharacterTextures, textureEntry)
		end

		characterMeshElement.HelmetTextures = {}
		textures = characterMeshElement.Textures.Helmet

		for baseTexture, replaceTextures in pairs(textures) do
			local textureEntry = {
				base = baseTexture,
				replace = {}
			}

			for i = 0, 6 do
				textureEntry.replace[i] = replaceTextures[i]
			end

			table.insert(characterMeshElement.HelmetTextures, textureEntry)
		end
	end

	for _, v in pairs(DbList.Equipments.DbElements) do
		if v.IconPath then
			v.IconMedia = MEDIA_Preload(v.IconPath)
		end
	end

	DB_PICTOS_Init()
end

function PreloadAI()
	FillDatabases()

	if _CScript.S0012161490807920329185850234985703984251463("build") then
		for _, v in pairs(DbList.Pictos.DbElements) do
			MEDIA_Preload(v.TexturePathByDefault)

			if v.TexturePathByRules then
				for _, v2 in ipairs(v.TexturePathByRules) do
					if v2.TexturePath then
						MEDIA_Preload(v2.TexturePath)
					end
				end
			end
		end

		for _, v in pairs(DbList.Plugs.DbElements) do
			MEDIA_Preload(v.FbxPath)
		end

		for _, v in pairs(DbList.CardIcons.DbElements) do
			MEDIA_Preload(v.TexturePath)
		end

		for _, v in pairs(DbList.CardBackgrounds.DbElements) do
			MEDIA_Preload(v.TexturePath)
		end

		for _, v in pairs(DbList.CharacterMeshes.DbElements) do
			if v.CharacterTPL then
				_EngineFuncs[388]("./DATA/TEMPLATES/" .. v.CharacterTPL .. ".tpl")
			end

			if v.CharacterFBX then
				MEDIA_Preload(v.CharacterFBX)
			end

			if v.CharacterLowResFBX then
				MEDIA_Preload(v.CharacterLowResFBX)
			end

			if v.HelmetTPL then
				_EngineFuncs[388]("./DATA/TEMPLATES/" .. v.HelmetTPL .. ".tpl")
			end

			if v.HelmetFBX then
				MEDIA_Preload(v.HelmetFBX)
			end

			for _, textureSet in ipairs(v.CharacterTextures) do
				for i = 0, 6 do
					if textureSet.replace[i] then
						MEDIA_Preload(textureSet.replace[i])
					end
				end
			end

			for _, textureSet in ipairs(v.HelmetTextures) do
				for i = 0, 6 do
					if textureSet.replace[i] then
						MEDIA_Preload(textureSet.replace[i])
					end
				end
			end
		end
	end
end

function InitAI()
	this.NetName = "MAN_DATABASES"

	InitNetworkSimple()

	IsMaster = true

	if false then
		local currentVersion = {
			version = "MTPDev",
			patch = {}
		}
		local filesList = _EngineFuncs[259]("./DATA/DATABASES/")
		local prefixLength = string.len("DB_")

		for _, file in ipairs(filesList) do
			if string.sub(file, 1, prefixLength) == "DB_" and string.find(file, ".Server") and not string.find(file, ".ServerOnly") then
				local filePath = "./DATA/DATABASES/" .. file
				local dbName = string.sub(file, prefixLength + 1, string.find(file, "%.") - 1)
				local dbData = nil

				if string.find(filePath, ".lua") or string.find(filePath, ".LUA") then
					dbData = dofile(filePath)
				elseif string.find(filePath, ".json") or string.find(filePath, ".JSON") then
					dbData = JSON_dofile(filePath)
				end

				currentVersion.patch[dbName] = dbData
			end
		end

		OnDatabasesPatch(nil, {
			currentVersion = currentVersion
		})
	else
		_EngineFuncs[89](OnDatabasesPatch)
	end

	NetProxy.DatabasesServerVersion = DatabasesServerVersion

	_EngineFuncs[98](OnDateTimeInfo)
	_EngineFuncs[166](OnJoinSession)
	_EngineFuncs[165](OnLeaveSession)
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](160, "UpdateAI")
	_EngineFuncs[159](this.NetID, OnMasterChange)
	DB_EQUIPMENTS_Init()
	_EngineFuncs[377](304, "DB_PICTOS_Init")
	DB_PICTOS_Init()
end

function IsReadyAI()
	return IsDatabasesPatchReceived and IsServerTimeReceived and not IsWaitingMasterSync
end

function UpdateAI()
	if IsWaitingMasterSync then
		if MapSessionId == NetProxy.MapSessionId then
			UpdateDatabaseServerVersion()

			IsWaitingMasterSync = nil
			IsWaitingMasterSyncTimestamp = nil
		elseif _CScript.S09231836102136961342571202349857039() - IsWaitingMasterSyncTimestamp > 5000 then
			IsWaitingMasterSync = nil
			IsWaitingMasterSyncTimestamp = nil
		end
	elseif not IsMapLoading and NetProxy.MapSessionId == MapSessionId and NetProxy.DatabasesServerVersion ~= DatabasesServerVersion then
		KickIncompatibleVersion()
	end
end

function RegisterOnDatabasesUpdatedCallback(luaMediaIndex, functionName, doNotCallbackNow)
	OnDatabasesUpdatedCallbacks[luaMediaIndex] = functionName

	if not doNotCallbackNow then
		_EngineFuncs[356](luaMediaIndex, functionName, AreDatabasesUpdatedFromServer)
	end
end

function UnregisterOnDatabasesUpdatedCallback(luaMediaIndex)
	OnDatabasesUpdatedCallbacks[luaMediaIndex] = nil
end

function SetDatabasesServerVersion(versionInfos, isNext)
	if not versionInfos or DatabasesServerVersion ~= versionInfos.version then
		if DatabasesServerVersion ~= 0 then
			FillDatabases()
		end

		if versionInfos then
			LogOutD("SetDatabasesServerVersion", versionInfos.version, isNext)
			LogOutD("SetDatabasesServerPatch", versionInfos.patch)
			_EngineFuncs[97](versionInfos.version or "", function (err, res)
				LogOutD("ONLINE_SetDbVersionResponse", err, res)
			end)

			DatabasesServerVersion = versionInfos.version
			DatabasesServerPatch = versionInfos.patch
		else
			LogOutD("SetDatabasesServerVersion", 0, isNext)
			LogOutD("SetDatabasesServerPatch", nil)
			_EngineFuncs[97]("", function (err, res)
				LogOutD("ONLINE_SetDbVersionResponse", err, res)
			end)

			DatabasesServerVersion = 0
			DatabasesServerPatch = nil
		end

		if DatabasesServerPatch then
			PatchDbList(DbList, DatabasesServerPatch)

			for k, v in pairs(DatabasesServerPatch) do
				if string.sub(k, 1, 5) == "Patch" then
					PatchDbList(DbList, v)
				end
			end
		end

		AreDatabasesUpdatedFromServer = true

		if IsMaster then
			NetProxy.DatabasesServerVersion = DatabasesServerVersion
		end

		for k, v in pairs(OnDatabasesUpdatedCallbacks) do
			_EngineFuncs[356](k, v, AreDatabasesUpdatedFromServer)
		end
	end
end

function UpdateDatabaseServerVersion(firstUpdate)
	LogOutD("UpdateDatabaseServerVersion", firstUpdate, IsMaster, IsLobby, NetProxy.DatabasesServerVersion, DatabasesServerVersion)

	if not DatabasesServerResult then
		return
	end

	if IsMaster then
		if firstUpdate then
			if DatabasesServerResult.lastDbVersion and DatabasesServerResult.nextVersion and DatabasesServerResult.lastDbVersion == DatabasesServerResult.nextVersion.version then
				SetDatabasesServerVersion(DatabasesServerResult.nextVersion, true)
			else
				SetDatabasesServerVersion(DatabasesServerResult.currentVersion, false)
			end
		elseif IsLobby then
			if DatabasesServerResult.nextVersion and GetServerTimeSeconds() and DatabasesServerResult.nextVersion.nextVersionTransitionBeginTimestamp and DatabasesServerResult.nextVersion.nextVersionTransitionBeginTimestamp <= GetServerTimeSeconds() then
				SetDatabasesServerVersion(DatabasesServerResult.nextVersion, true)
			else
				SetDatabasesServerVersion(DatabasesServerResult.currentVersion, false)
			end
		end
	elseif NetProxy.DatabasesServerVersion ~= -1 and NetProxy.DatabasesServerVersion ~= DatabasesServerVersion then
		if NetProxy.DatabasesServerVersion == nil then
			SetDatabasesServerVersion(0, nil)
		elseif DatabasesServerResult.currentVersion and NetProxy.DatabasesServerVersion == DatabasesServerResult.currentVersion.version then
			SetDatabasesServerVersion(DatabasesServerResult.currentVersion, false)
		elseif DatabasesServerResult.nextVersion and NetProxy.DatabasesServerVersion == DatabasesServerResult.nextVersion.version then
			SetDatabasesServerVersion(DatabasesServerResult.nextVersion, true)
		end
	end
end

function GetServerTimeSeconds()
	if DateTimeInfo then
		return DateTimeInfo.nowUnix + TIME_GetUnpausedTime_MS() * 0.001 - DateTimeInfo.LocalTimestamp
	end

	return nil
end

function OnDateTimeInfo(err, result)
	local wasServerTimeReceived = IsServerTimeReceived
	IsServerTimeReceived = true

	if err or result == nil then
		LogOutD("OnDateTimeInfo error", err, result)
	else
		LogOutD("OnDateTimeInfo result", result)

		DateTimeInfo = result.dateTimeInfo
		DateTimeInfo.LocalTimestamp = TIME_GetUnpausedTime_MS() * 0.001
	end

	if not wasServerTimeReceived and IsDatabasesPatchReceived then
		OnBecomeReady()
	end
end

function OnDatabasesPatch(err, result)
	local wasDatabasesPatchReceived = IsDatabasesPatchReceived
	IsDatabasesPatchReceived = true

	if err or result == nil then
		LogOutD("OnDatabasesPatch error", err, result)
	else
		LogOutD("OnDatabasesPatch infos", result.infos)
		LogOutD("OnDatabasesPatch lastDbVersion", result.lastDbVersion)

		if result.currentVersion then
			LogOutD("OnDatabasesPatch currentVersion", result.currentVersion.version)
			LogOutD("OnDatabasesPatch currentPatch", result.currentVersion.patch)
		end

		if result.nextVersion then
			LogOutD("OnDatabasesPatch nextVersion", result.nextVersion.version, result.nextVersion.nextVersionTransitionBeginTimestamp, result.nextVersion.nextVersionTransitionEndTimestamp)
			LogOutD("OnDatabasesPatch nextPatch", result.nextVersion.patch)
		end

		DatabasesServerResult = result
	end

	if not wasDatabasesPatchReceived and IsServerTimeReceived then
		OnBecomeReady()
	end
end

function OnBecomeReady()
	LogOutD("OnBecomeReady First database update")
	UpdateDatabaseServerVersion(true)
end

function OnLoadWorld(parameters, worldName, sessionId)
	local netParams = _EngineFuncs[357](this.World, "ManagersParams", "MAN_NET")
	IsLobby = netParams and not netParams.IsJoinAllowed and netParams.MaxPlayers == 1 or false
	MapSessionId = sessionId

	LogOutD("OnLoadWorld", worldName, MapSessionId, NetProxy.MapSessionId, DatabasesServerVersion, NetProxy.DatabasesServerVersion, IsLobby, IsMaster)

	if IsMaster then
		NetProxy.MapSessionId = MapSessionId

		UpdateDatabaseServerVersion()
	else
		IsWaitingMasterSync = true
		IsWaitingMasterSyncTimestamp = _CScript.S09231836102136961342571202349857039()
	end

	IsMapLoading = true
end

function OnMapLoaded()
	LogOutD("OnMapLoaded")

	IsMapLoading = nil
end

function OnMasterChange()
	LogOutD("OnMasterChange", _CScript.S06640856874094908125333102349857039842(this.NetID))

	IsMaster = _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function OnJoinSession()
	LogOutD("OnJoinSession", _CScript.S06640856874094908125333102349857039842(this.NetID))

	NetProxy.DatabasesServerVersion = -1
	NetProxy.MapSessionId = nil
	IsWaitingMasterSync = true
	IsWaitingMasterSyncTimestamp = _CScript.S09231836102136961342571202349857039()
end

function OnLeaveSession()
	LogOutD("OnLeaveSession")

	NetProxy.DatabasesServerVersion = DatabasesServerVersion
	NetProxy.MapSessionId = MapSessionId
end

function KickIncompatibleVersion()
	LogOutD("KickIncompatibleVersion", MapSessionId, NetProxy.MapSessionId, DatabasesServerVersion, NetProxy.DatabasesServerVersion)
	_CScript.S067201301771629146967911023498570398(false)
	_CScript.S0951154008811357761937760234985703(0, 1, "TRC_ERROR", "TRC_DB_VERSION_INCOMPATIBLE")
end

function DB_PICTOS_Init()
	local hmdType = _CScript.S097514829923711943842848023498570()
	local isPadMode = INPUT_IsPadMode()
	local isCursorMode = INPUT_IsCursorMode()
	local inversedBackEnterButtons = _CScript.S0333145725008355098001950234985703984251463() ~= 8192

	for _, v in pairs(DbList.Pictos.DbElements) do
		v.TexturePath = v.TexturePathByDefault

		if v.TexturePathByRules then
			for _, rule in ipairs(v.TexturePathByRules) do
				local accept = true

				if rule.HMDType ~= nil and rule.HMDType ~= hmdType then
					accept = false
				elseif rule.CursorMode ~= nil and rule.CursorMode ~= isCursorMode then
					accept = false
				elseif rule.PadMode ~= nil and rule.PadMode ~= isPadMode then
					accept = false
				elseif rule.InversedBackEnterButtons ~= nil and rule.InversedBackEnterButtons ~= inversedBackEnterButtons then
					accept = false
				end

				if accept then
					v.TexturePath = rule.TexturePath

					break
				end
			end
		end
	end
end

local CreatedWeaponWidgets = {}
local HasPendingTextureToRender = nil

function DB_EQUIPMENTS_GetEquipmentTextureMediaIndex(dbWeaponID)
	local weaponWidget = CreatedWeaponWidgets[dbWeaponID]

	if weaponWidget then
		return weaponWidget.WidgetInstance.RenderTextureMediaIndex, weaponWidget.WidgetInstance.IsRenderedTextureReady
	end

	return nil
end

function DB_EQUIPMENTS_UpdateWeaponTextures()
	if HasPendingTextureToRender then
		HasPendingTextureToRender = nil

		for _, v in pairs(CreatedWeaponWidgets) do
			if not v.IsReady then
				v.WidgetInstance.UpdateState(0)
				v.WidgetInstance.UpdateMatrix()

				if v.WidgetInstance.IsRenderedTextureReady then
					v.IsReady = true
				else
					HasPendingTextureToRender = true
				end
			end
		end

		WIDGET_UpdateWidgetsToRender()
	end
end

function DB_EQUIPMENTS_CreateAllWeaponTextures()
	if #CreatedWeaponWidgets == 0 then
		for k, v in pairs(DbList.Equipments.DbElements) do
			local itemDescriptor = v
			local itemDescriptorWidgetData = itemDescriptor.FbxWidgetData
			local fbxWidgetData = {
				RenderInTextureFocal = 0.5,
				RenderInTexture = true,
				OutlineEnabled = true,
				LocalPosition = Vector4(0, 0, -70, 1),
				RenderInTextureFakeLightDirection = Vector4(-2, 2, -1),
				OutlineColor = Vector4(1, 1, 1, 0) * 0.5
			}

			for key, value in pairs(itemDescriptorWidgetData) do
				fbxWidgetData[key] = value
			end

			local widget = NewWidgetFbxInstance(fbxWidgetData)

			widget.Create()

			weaponWidget = {
				IsReady = false,
				WidgetInstance = widget
			}
			CreatedWeaponWidgets[k] = weaponWidget
		end

		HasPendingTextureToRender = true
	end
end

function DB_EQUIPMENTS_DestroyAllWeaponTextures()
	for _, v in pairs(CreatedWeaponWidgets) do
		v.WidgetInstance.Destroy()
	end

	CreatedWeaponWidgets = {}
	HasPendingTextureToRender = nil
end

function DB_EQUIPMENTS_Init()
	DB_EQUIPMENTS_CreateAllWeaponTextures()
	_EngineFuncs[377](7, "DB_EQUIPMENTS_UpdateWeaponTextures", 1)
	OnLuaEnd(function ()
		DB_EQUIPMENTS_DestroyAllWeaponTextures()
	end)
end
