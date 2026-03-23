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
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_TEAM_MEDIA.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_WIDGET_BASE.LUA")
dofile(".\\LUA\\AI\\LIB_WIDGET_PUPPET.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
UserNetID = nil
UserLua = nil
UserPlayerName = nil
UserPlayerID = nil
IsUserMaybeRespawning = false
PreviousUserLua = nil
PreviousUserLuaTimestamp = nil
IsIntelAdded = false
TeamID = nil
TeamColor = nil
ReferentialMatrix = nil
SpacePebblesLua = nil
VeilLua = nil

function PreloadAI(object)
	if object.VolumetricFogFbxPath then
		VolumetricFogFbx = MEDIA_Preload(object.VolumetricFogFbxPath)
	end

	return MediasToPreload
end

function InitAI(object)
	this = object

	LIB_Init()

	this.IsExterior = this.IsExterior
	this.VolumetricFogColor = this.VolumetricFogColor or Vector4(0, 0, 0, 1)
	this.VolumetricFogOffset = this.VolumetricFogOffset or Vector4()
	local scene = _EngineFuncs[357](this.World, "WORLD_AI_GetSceneFromSceneId", this.SceneId)

	for _, v in ipairs(scene.Objects) do
		if v.LUA == "AI_SPACEPEBBLES" then
			SpacePebblesLua = v.LUAMediaIndex
		elseif v.LUA == "AI_VEIL" then
			VeilLua = v.LUAMediaIndex
		end
	end

	if this.IsExterior then
		PuppetWidget = NewWidgetPuppetInstance({
			IsVisibleInMirror = true,
			IsVisible = false,
			PlugIDs = {},
			LocalAngle = Vector4(0, 0, math.pi),
			LocalPosition = Vector4(0, -25, 10)
		})

		PuppetWidget.Create()
	end

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](180, "UpdateDisplayAI")
	SetReferentialMatrix(this.Matrix:Clone())
	OnLuaEnd(function ()
		RemoveIntel()

		if UserLua then
			_EngineFuncs[356](UserLua, "UnRegisterOnPlugChangedCallback", _CScript.S03770792633994897650922102349857039842514())
		end

		if PuppetWidget then
			PuppetWidget.Destroy()

			PuppetWidget = nil
		end
	end)
end

function SetReferentialMatrix(capsuleReferentialMatrix)
	ReferentialMatrix = capsuleReferentialMatrix

	if this.SceneMediaIndex then
		local sceneMatrix = capsuleReferentialMatrix:Clone()
		sceneMatrix = _FFILocalFuncs[153](sceneMatrix, "I", -math.pi * 0.5)

		_EngineFuncs[286](this.SceneMediaIndex, sceneMatrix)
	end

	if VolumetricFogFbx then
		local matrix = capsuleReferentialMatrix:Clone()
		local matrix = _FFILocalFuncs[153](matrix, "I", math.pi * 0.5)
		matrix.T = matrix.T + matrix * this.VolumetricFogOffset
		matrix.T.w = 1

		_EngineFuncs[286](VolumetricFogFbx, matrix)
	end
end

function SetUserNetID(userNetID)
	if userNetID ~= UserNetID then
		if UserNetID then
			UserNetID = nil

			SetUserLua(nil)
		end

		if userNetID then
			UserNetID = userNetID

			SetUserLua(_EngineFuncs[162](userNetID))
		end
	end
end

function SetUserLua(userLua, fromDestroy)
	if userLua ~= UserLua then
		if UserLua then
			if fromDestroy then
				IsUserMaybeRespawning = true
				PreviousUserLua = UserLua
				UserLua = nil
				UserPlayerID = nil
				PreviousUserLuaTimestamp = _CScript.S09231836102136961342571202349857039()
			else
				_EngineFuncs[356](UserLua, "UnRegisterOnPlugChangedCallback", _CScript.S03770792633994897650922102349857039842514())
				_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", UserLua, "OnUserLuaDestroy")

				UserLua = nil
				UserPlayerName = nil
				UserPlayerID = nil
				IsUserMaybeRespawning = false
				PreviousUserLua = nil
				PreviousUserLuaTimestamp = nil
			end
		end

		if userLua then
			UserLua = userLua
			local teamID = _EngineFuncs[357](userLua, "TeamID")
			local teamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", teamID)
			TeamColor = teamMedia.ArmorColor
			TeamID = teamID
			UserPlayerName = _EngineFuncs[357](userLua, "NetProxy", "PlayerName")
			UserPlayerID = _EngineFuncs[352](userLua, 24)

			if PuppetWidget then
				PuppetWidget.SetSourcePlayerLua(UserLua)

				PuppetWidget.IgnoreBonesUpdate = true
			end

			IsPuppetDirty = true

			_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", userLua, "OnUserLuaDestroy", userLua)

			IsUserMaybeRespawning = false
		end
	end
end

function OnPlayerPlugChanged(plugID)
	if PuppetWidget then
		PuppetWidget.PlugsHandler.ClearPlugs()
		PuppetWidget.PlugsHandler.AddPlugID(plugID)
	end
end

function OnUserLuaDestroy(lua)
	if lua == UserLua then
		SetUserLua(nil, true)
	end
end

function AddIntel()
	if not IsIntelAdded and PuppetWidget and PuppetWidget.PuppetFBXMediaIndex and not PuppetWidget.PendingPuppetFBXMediaIndex then
		local masterPlayerTeam = not _CScript.S06701413753424859944311602349857039() and GetPlayerTeam(PID_GetRealLocalPlayerID()) or nil
		local isOnMyTeam = TeamID == masterPlayerTeam
		local positionOffset = Vector4(0, 0, 10, 0)

		_EngineFuncs[356](MAN_INTEL, "RegisterSlave3C", {
			PlayerName = UserPlayerName,
			TeamID = TeamID,
			IsOnMyTeam = isOnMyTeam,
			LuaIndexAI3C = _CScript.S03770792633994897650922102349857039842514(),
			SceneMediaIndex = PuppetWidget.PuppetFBXMediaIndex,
			ObjectIndex = _EngineFuncs[272](PuppetWidget.PuppetFBXMediaIndex, "BB_M_Head"),
			PositionOffset = positionOffset,
			PeerID = UserPlayerID
		})

		IsIntelAdded = true
	end
end

function RemoveIntel()
	if IsIntelAdded then
		_EngineFuncs[356](MAN_INTEL, "UnregisterSlave3C", _CScript.S03770792633994897650922102349857039842514())

		IsIntelAdded = false
	end
end

function SetIsCharacterVisible(isVisible)
	IsCharacterVisible = isVisible
end

function Show()
	if SpacePebblesLua then
		_EngineFuncs[356](SpacePebblesLua, "Show")
	end

	if VeilLua then
		-- Nothing
	end

	if this.IsExterior then
		SetIsCharacterVisible(true)
	end

	IsVisible = true
end

function Hide()
	if SpacePebblesLua then
		_EngineFuncs[356](SpacePebblesLua, "Hide")
	end

	if VeilLua then
		_EngineFuncs[356](VeilLua, "Hide")
	end

	if this.IsExterior then
		RemoveIntel()
		SetIsCharacterVisible(false)
	end

	IsVisible = nil
end

function UpdateAI()
	LIB_Update()

	if IsUserMaybeRespawning then
		local userLua = _EngineFuncs[162](UserNetID)

		if userLua and userLua ~= PreviousUserLua then
			SetUserLua(userLua)
		end
	end

	if PuppetWidget then
		if IsPuppetDirty and UserLua and (PreviousUserLuaTimestamp == nil or _CScript.S09231836102136961342571202349857039() - PreviousUserLuaTimestamp > 1500) then
			RemoveIntel()
			PuppetWidget.SetPuppetFromPlayerLua(UserLua)
			PuppetWidget.SetSourcePlayerLua(UserLua)

			PuppetWidget.IgnoreBonesUpdate = nil

			_EngineFuncs[356](UserLua, "RegisterOnPlugChangedCallback", _CScript.S03770792633994897650922102349857039842514(), "OnPlayerPlugChanged")

			IsPuppetDirty = nil
		end

		PuppetWidget.UpdateState(_CScript.S0920048163272665575829650234985703984() * 0.001)

		if IsCharacterVisible and PuppetWidget.PuppetFBXMediaIndex then
			AddIntel()

			local color = (TeamColor or Vector4(1, 1, 1, 1)) * 0.04

			AddFBXToScene_Edge(PuppetWidget.PuppetFBXMediaIndex, 0, color, nil, 1)

			for _, v in pairs(PuppetWidget.PlugsHandler.PlugsList) do
				if v.FbxMediaIndex and not v.IsLoading then
					AddFBXToScene_Edge(v.FbxMediaIndex, 0, color, nil, 1)
				end
			end
		end
	end

	if IsVisible and VolumetricFogFbx then
		AddFBXToScene_VolumetricFog(VolumetricFogFbx, this.VolumetricFogColor)
	end
end

function UpdateDisplayAI()
	if PuppetWidget and PuppetWidget.SourcePlayerSceneMediaIndex and UserLua then
		local headMat = _EngineFuncs[352](UserLua, 7)

		if headMat then
			local matrix = ReferentialMatrix:Clone()
			matrix = _FFILocalFuncs[153](matrix, "I", -math.pi * 0.5)
			local headOffset = headMat.T - _FFILocalFuncs[99](PuppetWidget.SourcePlayerSceneMediaIndex).T
			matrix.T = matrix.T - headOffset

			PuppetWidget.UpdateMatrix(matrix)
		end
	end
end
