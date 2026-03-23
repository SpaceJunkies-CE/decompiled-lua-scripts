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

dofile(".\\LUA\\AI\\LIB_PLUG_HANDLER.LUA")

Super_AddFBXToScene_Outlined = AddFBXToScene_Outlined

function NewWidgetPuppetInstance(puppetData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	puppetData = puppetData or {}
	self.WidgetType = "Puppet"
	self.WidgetData = puppetData
	self.WidgetBinding = NewWidgetBinding(self, puppetData.Label)

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride or puppetData.IsVisible, alphaOverride or puppetData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(puppetData.LocalPosition, puppetData.LocalAngle, puppetData.LocalScale, isVisibleOverride or puppetData.IsVisible, alphaOverride or puppetData.Alpha)
	end

	if puppetData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, puppetData.TweensData)
	end

	if puppetData.PlugIDs then
		self.PlugsHandler = NewPlugsHandler()

		self.PlugsHandler.SetHiddenInMirror(not puppetData.IsVisibleInMirror)

		for _, v in pairs(puppetData.PlugIDs) do
			self.PlugsHandler.AddPlugID(v)
		end
	end

	self.WidgetBinding.AddSubWidgetsData(puppetData.SubWidgets)

	self.AnchorOffset = puppetData.AnchorOffset
	self.AnchorAngle = puppetData.AnchorAngle
	self.AnchorScale = puppetData.AnchorScale
	self.UseVRCameraCorrection = puppetData.UseVRCameraCorrection
	self.UseLowRes = puppetData.UseLowRes
	self.OutlineColor = puppetData.OutlineColor
	self.IgnoreBonesUpdate = puppetData.IgnoreBonesUpdate
	self.SimulateSpeedOnSourcePlayer = puppetData.SimulateSpeedOnSourcePlayer
	self.FbxVectors = puppetData.FbxVectors or {}
	self.IsVisibleInMirror = puppetData.IsVisibleInMirror
	self.PuppetCharacterMeshID = puppetData.CharacterMeshID
	self.PuppetSkinID = puppetData.SkinID
	self.PuppetTeamID = puppetData.TeamID
	self.IsPuppetCreated = false
	self.PuppetFBXMediaIndex = nil
	self.PuppetHipsBoneIndex = nil
	self.PuppetMeshParams = nil
	self.PuppetBonesIndexByName = nil
	self.PuppetPlugsList = {}
	self.IsPuppetPlugLoading = false
	self.SourcePlayerLua = nil
	self.SourcePlayerSceneMediaIndex = nil
	self.SourcePlayerToPuppetBonesIndirection = nil
	self.PendingPuppetFBXMediaIndex = nil
	self.PendingPuppetMeshParams = nil

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:PuppetCreate")
		self.CreatePuppet()

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.Create()
	end

	function self.Destroy()
		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:PuppetDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		self.DestroyPuppet()
		_CScript.S0739085425373811416208320234985()
	end

	_G["OnLuaDestroy" .. self.WidgetBinding.WidgetUID] = function (lua)
		if lua == self.SourcePlayerLua then
			self.SetSourcePlayerLua(nil, true)
		end
	end

	function self.SetSourcePlayerLua(playerLua, fromDestroy)
		if playerLua ~= self.SourcePlayerLua then
			if self.SourcePlayerLua then
				if not fromDestroy then
					_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", self.SourcePlayerLua, "OnLuaDestroy" .. self.WidgetBinding.WidgetUID)
				end

				self.SourcePlayerSceneMediaIndex = nil
				self.SourcePlayerLua = nil
				self.SourcePlayerToPuppetBonesIndirection = nil
			end

			if playerLua then
				self.SourcePlayerSceneMediaIndex = LUA_GetSceneMediaIndex(playerLua)
				self.SourcePlayerLua = playerLua

				_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", playerLua, "OnLuaDestroy" .. self.WidgetBinding.WidgetUID, playerLua)
				self.ComputeBonesIndirection()

				if self.PuppetFBXMediaIndex and _CScript.S08111002665966614388933202349857039842514632527848199495(self.PuppetFBXMediaIndex) then
					_EngineFuncs[353](playerLua, 6, true)
				end
			end
		end
	end

	function self.SetPuppetFromPlayerLua(playerLua)
		self.SetPuppetCharacterMeshID(_EngineFuncs[357](playerLua, "this", "CharacterTeamMediaMeshID"))
		self.SetPuppetSkinID(_EngineFuncs[357](playerLua, "SKIN_GetSkinID"))
		self.SetPuppetTeamID(_EngineFuncs[357](playerLua, "TeamID"))

		if self.PlugsHandler then
			self.PlugsHandler.ClearPlugs()
			self.PlugsHandler.AddPlugID(_EngineFuncs[357](playerLua, "PLUG_GetPlugID"))
		end
	end

	function self.SetPuppetCharacterMeshID(characterMeshID)
		if characterMeshID ~= self.PuppetCharacterMeshID then
			self.PuppetCharacterMeshID = characterMeshID

			if self.IsPuppetCreated then
				self.DestroyPendingPuppet()
				self.CreatePendingPuppet()
			end
		end
	end

	function self.SetPuppetSkinID(skinID)
		if skinID ~= self.PuppetSkinID then
			self.PuppetSkinID = skinID

			if self.PuppetFBXMediaIndex then
				MAN_FX = MAN_FX or _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")

				_EngineFuncs[356](MAN_FX, "ApplySkinID", self.PuppetFBXMediaIndex, skinID)
			end
		end
	end

	function self.SetPuppetTeamID(teamID)
		if teamID ~= self.PuppetTeamID then
			self.PuppetTeamID = teamID

			if self.PuppetFBXMediaIndex then
				self.ReplaceMeshTextures(self.PuppetFBXMediaIndex, self.PuppetMeshParams.CharacterTextures, teamID)
			end
		end
	end

	function self.SetVisibleInMirror(isVisibleInMirror)
		if isVisibleInMirror ~= self.IsVisibleInMirror then
			self.PlugsHandler.SetHiddenInMirror(not isVisibleInMirror)

			if self.PuppetFBXMediaIndex then
				if isVisibleInMirror then
					_FFILocalFuncs[101](self.PuppetFBXMediaIndex, -1, 2)
				else
					_FFILocalFuncs[102](self.PuppetFBXMediaIndex, -1, 2)
				end
			end

			self.IsVisibleInMirror = isVisibleInMirror
		end
	end

	function self.CreatePuppet()
		self.CreatePendingPuppet()

		if self.PlugsHandler then
			self.PlugsHandler.CreatePlugs()
		end

		self.IsPuppetCreated = true
	end

	function self.DestroyPuppet()
		if self.PlugsHandler then
			self.PlugsHandler.DestroyPlugs()
		end

		self.DestroyPendingPuppet()

		if self.PuppetFBXMediaIndex then
			_EngineFuncs[296](self.PuppetFBXMediaIndex)

			self.PuppetFBXMediaIndex = nil
			self.PuppetHipsBoneIndex = nil
			self.PuppetBonesIndexByName = nil
			self.PuppetMeshParams = nil
			self.SourcePlayerToPuppetBonesIndirection = nil
		end

		self.IsPuppetCreated = false
	end

	function self.CreatePendingPuppet()
		if self.PuppetCharacterMeshID then
			MAN_DATABASES = MAN_DATABASES or _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
			self.PendingPuppetMeshParams = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", self.PuppetCharacterMeshID)
			PuppetFbxUID = PuppetFbxUID and PuppetFbxUID + 1 or 1

			if self.UseLowRes then
				self.PendingPuppetFBXMediaIndex = _CScript.S04260337395015127791801002349857((self.PendingPuppetMeshParams.CharacterLowResFBX or self.PendingPuppetMeshParams.CharacterFBX) .. "[WidgetPuppet" .. _CScript.S04490185084381500306389702349857039() .. ":" .. PuppetFbxUID .. "]UNIC")
			else
				self.PendingPuppetFBXMediaIndex = _CScript.S04260337395015127791801002349857(self.PendingPuppetMeshParams.CharacterFBX .. "[WidgetPuppet" .. _CScript.S04490185084381500306389702349857039() .. ":" .. PuppetFbxUID .. "]UNIC")
			end
		end
	end

	function self.DestroyPendingPuppet()
		if self.PendingPuppetFBXMediaIndex then
			_EngineFuncs[296](self.PendingPuppetFBXMediaIndex)

			self.PendingPuppetFBXMediaIndex = nil
			self.PendingPuppetMeshParams = nil
		end
	end

	function self.SwitchPendingPuppet()
		if self.PuppetFBXMediaIndex then
			if self.PlugsHandler then
				self.PlugsHandler.SetParentFbxMediaIndex(nil)
			end

			_EngineFuncs[296](self.PuppetFBXMediaIndex)

			self.PuppetFBXMediaIndex = nil
			self.PuppetHipsBoneIndex = nil
			self.PuppetBonesIndexByName = nil
			self.PuppetMeshParams = nil
			self.SourcePlayerToPuppetBonesIndirection = nil
		end

		if self.PendingPuppetFBXMediaIndex then
			self.PuppetFBXMediaIndex = self.PendingPuppetFBXMediaIndex
			self.PuppetMeshParams = self.PendingPuppetMeshParams
			self.PendingPuppetFBXMediaIndex = nil
			self.PendingPuppetMeshParams = nil
			self.PuppetHipsBoneIndex = _EngineFuncs[272](self.PuppetFBXMediaIndex, "BB_M_Hips")

			_CScript.S085716635018470844396306023498570398(self.PuppetFBXMediaIndex, 0.5)

			local headMasterBoneIndex = _EngineFuncs[272](self.PuppetFBXMediaIndex, "MASTER_HEAD")

			if headMasterBoneIndex then
				_FFILocalFuncs[103](self.PuppetFBXMediaIndex, headMasterBoneIndex, true, true)
			end

			if not self.IsVisibleInMirror then
				_FFILocalFuncs[102](self.PuppetFBXMediaIndex, -1, 2)
			end

			local sceneMediaIndex = self.PuppetFBXMediaIndex
			local bonesIndexByName = {}

			for objectIndex = 0, _CScript.S08081604352425379654006602349857039842514(sceneMediaIndex) - 1 do
				local objectName = _EngineFuncs[271](sceneMediaIndex, objectIndex)
				bonesIndexByName[objectName] = objectIndex
			end

			self.PuppetBonesIndexByName = bonesIndexByName

			self.ComputeBonesIndirection()

			if self.PuppetTeamID then
				self.ReplaceMeshTextures(self.PuppetFBXMediaIndex, self.PuppetMeshParams.CharacterTextures, self.PuppetTeamID)
			end

			if self.PuppetSkinID then
				MAN_FX = MAN_FX or _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")

				_EngineFuncs[356](MAN_FX, "ApplySkinID", self.PuppetFBXMediaIndex, self.PuppetSkinID)
			end

			for k, v in pairs(self.FbxVectors) do
				_CScript.S0863045077501208287361270234985703984251(self.PuppetFBXMediaIndex, k, v)
			end

			if self.PlugsHandler then
				self.PlugsHandler.SetParentFbxMediaIndex(self.PuppetFBXMediaIndex)
			end
		end
	end

	function self.ComputeBonesIndirection()
		if self.SourcePlayerSceneMediaIndex and self.PuppetBonesIndexByName then
			local bonesIndexByName = self.PuppetBonesIndexByName
			local sourcePlayerSceneMediaIndex = self.SourcePlayerSceneMediaIndex
			local bonesIndirection = {}

			for objectIndex = 0, _CScript.S08081604352425379654006602349857039842514(sourcePlayerSceneMediaIndex) - 1 do
				local objectName = _EngineFuncs[271](sourcePlayerSceneMediaIndex, objectIndex)
				local boneIndex = bonesIndexByName[objectName] or -1

				table.insert(bonesIndirection, boneIndex)
			end

			self.SourcePlayerToPuppetBonesIndirection = bonesIndirection
		else
			self.SourcePlayerToPuppetBonesIndirection = nil
		end
	end

	function self.UpdateBones()
		if self.SourcePlayerSceneMediaIndex and self.PuppetFBXMediaIndex and self.PuppetHipsBoneIndex and self.SourcePlayerToPuppetBonesIndirection then
			_FFILocalFuncs[223](self.SourcePlayerSceneMediaIndex, self.PuppetFBXMediaIndex, self.SourcePlayerToPuppetBonesIndirection)
			_CScript.S0856056368962943671936970234985703984251(self.PuppetFBXMediaIndex, self.PuppetHipsBoneIndex, _FFILocalFuncs[151](Vector4(0, 85, -5)))
		end
	end

	function self.ReplaceMeshTextures(sceneMediaIndex, textureSet, teamID)
		for _, textureEntry in ipairs(textureSet) do
			local baseTextureIndex = _CScript.S04260337395015127791801002349857(textureEntry.base)
			local newTextureIndex = _CScript.S04260337395015127791801002349857(textureEntry.replace[teamID])
			local result = _CScript.S0850075043617289165064050234985703984251(sceneMediaIndex, baseTextureIndex, newTextureIndex)
		end
	end

	function self.IsReady()
		return (self.PuppetFBXMediaIndex or not self.PendingPuppetFBXMediaIndex) and not self.IsPuppetPlugLoading and self.WidgetBinding.AreSubWidgetsReady()
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:PuppetUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		if self.PendingPuppetFBXMediaIndex and _CScript.S0799059880683425319530680234985703984251(self.PendingPuppetFBXMediaIndex) then
			self.SwitchPendingPuppet()
		end

		if self.PuppetFBXMediaIndex and self.PlugsHandler then
			self.PlugsHandler.UpdateState()
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.UpdateMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:PuppetUpdateMatrix")
		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)

		if self.SourcePlayerLua then
			if self.PuppetFBXMediaIndex and _CScript.S08111002665966614388933202349857039842514632527848199495(self.PuppetFBXMediaIndex) then
				_EngineFuncs[353](self.SourcePlayerLua, 6, true)
			end

			if self.SimulateSpeedOnSourcePlayer then
				local speed = (self.WidgetBinding.oldPos and self.WidgetBinding.GlobalMatrix.T - self.WidgetBinding.oldPos or Vector4()) * 2 * 1000 / _CScript.S0920048163272665575829650234985703984()
				self.WidgetBinding.oldPos = self.WidgetBinding.GlobalMatrix.T:Clone()
				local mediaid = _EngineFuncs[357](self.SourcePlayerLua, "this", "SceneMediaIndex")
				local obj = _EngineFuncs[357](self.SourcePlayerLua, "this", "Object")
				local realbodyMat = _EngineFuncs[285](mediaid, obj)
				speed = _FFILocalFuncs[159](self.WidgetBinding.GlobalMatrix) * realbodyMat * speed

				_EngineFuncs[353](self.SourcePlayerLua, 22, speed)
			end
		end

		if self.PuppetFBXMediaIndex then
			local globalMatrix = self.WidgetBinding.GlobalMatrix
			local sceneMatrix = globalMatrix:Clone()

			if self.AnchorOffset then
				sceneMatrix.T = sceneMatrix.T + globalMatrix * self.AnchorOffset
			end

			if self.AnchorAngle then
				sceneMatrix = _FFILocalFuncs[125](self.AnchorAngle) * sceneMatrix
			end

			if self.AnchorScale then
				sceneMatrix = sceneMatrix * self.AnchorScale
			end

			if self.UseVRCameraCorrection then
				_CScript.S08720741047313012357786202349857039842514632527(self.PuppetFBXMediaIndex, true)
			end

			if not self.IgnoreBonesUpdate then
				self.UpdateBones()
			end

			_EngineFuncs[286](self.PuppetFBXMediaIndex, sceneMatrix)

			if self.WidgetBinding.GlobalIsVisible then
				AddFBXToScene(self.PuppetFBXMediaIndex)

				if self.PlugsHandler then
					self.PlugsHandler.UpdateDisplay()
				end

				if self.OutlineColor then
					Super_AddFBXToScene_Outlined(self.PuppetFBXMediaIndex, self.OutlineColor, nil, nil, nil, 50)
				end
			end
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsMatrix()
	end

	function self.SetFbxVector(vectorId, vectorValue)
		if self.PuppetFBXMediaIndex then
			_CScript.S0863045077501208287361270234985703984251(self.PuppetFBXMediaIndex, vectorId, vectorValue)

			if self.PlugsHandler then
				self.PlugsHandler.SetFbxVector(vectorId, vectorValue)
			end
		end

		self.FbxVectors[vectorId] = vectorValue
	end

	return self
end

function PreloadWidgetPuppetData(widgetData)
	return
end

WIDGET_RegisterWidgetType("Puppet", NewWidgetPuppetInstance, PreloadWidgetPuppetData)
