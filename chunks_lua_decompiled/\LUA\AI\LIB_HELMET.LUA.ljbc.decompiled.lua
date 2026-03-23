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

dofile(".\\LUA\\AI\\LIB_PLAYER_TEAM_MEDIA.LUA")

local MAN_VOIP = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VOIP.LUA")
local MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
local LUA_ManSave = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
local UseOverlay = _CScript.S0009175619530171014578050234985703984251() == 1 or _CScript.S0009175619530171014578050234985703984251() == 2
local MasterHelmetObject, SlaveHelmetObject = nil
local LightIsActivable = false
local IsSpectatorMode = false
local IsHelmetDisplayed = true
local IsMasterHelmetDisplayed = false
local CanMasterHelmetBeVisible = true
local DMG_Recoil = Vector4()
local ReplacedTexture, VoiceFBX, HelmetMasterFBX, HeadObject, HelmetMasterFBXmeshParams = nil

function GetVoiceDisplayFBX()
	return VoiceFBX
end

function PreloadHelmet()
	ReplacedTexture = MEDIA_Preload("./DATA/Assets/TextureBank/Colours/blue_01.PNG")
	VoiceFBX = MEDIA_Preload("./DATA/Assets/Characters/VoiceObject/voiceobject.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")

	if UseOverlay then
		HelmetMasterFBXmeshParams = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", this.CharacterTeamMediaMeshID)
		HelmetMasterFBX = MEDIA_Preload(HelmetMasterFBXmeshParams.CharacterFBX .. "[HelmetDuplicate:" .. _CScript.S04490185084381500306389702349857039() .. "]UNIC")
	end

	DirtTexture = MEDIA_Preload("./DATA/Assets/Characters/Textures/Helmet_DIRT_BaseColor.png")
	BlackTexture = MEDIA_Preload("W:4 H:4 B:4 T:0 Z:0 S:0 M:1 C:0000FF00 [HelmetDirtPrender] VOID")
end

function InitHelmet()
	InitLight()

	MasterHelmetObject = _EngineFuncs[272](this.SceneMediaIndex, "MASTER_HEAD")

	if UseOverlay then
		ReplaceMeshTextures(HelmetMasterFBX, HelmetMasterFBXmeshParams.CharacterTextures, this.TeamID)

		CopyMasterHelmetObject = _EngineFuncs[272](HelmetMasterFBX, "MASTER_HEAD")

		_CScript.S081711314575663194671414023498570(HelmetMasterFBX)
		_FFILocalFuncs[103](HelmetMasterFBX, CopyMasterHelmetObject, false, true)
		_FFILocalFuncs[103](this.SceneMediaIndex, MasterHelmetObject, true, true)
		_FFILocalFuncs[91](HelmetMasterFBX)
	end

	SlaveHelmetObject = _EngineFuncs[272](this.SceneMediaIndex, "SLAVE_HEAD")

	if not IsMasterPlayer() then
		VoiceObject = _EngineFuncs[272](VoiceFBX, "VoiceObject")
		HeadObject = _EngineFuncs[272](this.SceneMediaIndex, "BB_M_Head")

		if not this.IsBot then
			local voiceTexture = _EngineFuncs[357](MAN_VOIP, "GetVoiceLineTexture", this.MasterPeerID)

			_EngineFuncs[275](VoiceFBX, ReplacedTexture, voiceTexture, "D")
		end
	end

	InitVisibility()
	_EngineFuncs[275](this.SceneMediaIndex, DirtTexture, BlackTexture, "S")
end

function InitVisibility()
	IsSpectatorMode = _CScript.S06701413753424859944311602349857039()
	CanMasterHelmetBeVisible = IsMasterPlayer() and _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "ShowHelmet") and not INPUT_IsNoVR()

	if IsMasterPlayer() and not IsSpectatorMode then
		_FFILocalFuncs[102](this.SceneMediaIndex, SlaveHelmetObject, 1, true)
		_FFILocalFuncs[101](this.SceneMediaIndex, SlaveHelmetObject, bit.bor(2, 4), true)

		if UseOverlay then
			_FFILocalFuncs[101](HelmetMasterFBX, CopyMasterHelmetObject, 1, true)
			_FFILocalFuncs[102](HelmetMasterFBX, CopyMasterHelmetObject, bit.bor(2, 4), true)
		else
			_FFILocalFuncs[101](this.SceneMediaIndex, MasterHelmetObject, 1, true)
			_FFILocalFuncs[102](this.SceneMediaIndex, MasterHelmetObject, bit.bor(2, 4), true)
		end

		HideMasterHelmet(false)
	else
		_FFILocalFuncs[101](this.SceneMediaIndex, SlaveHelmetObject, 1, true)
		_FFILocalFuncs[101](this.SceneMediaIndex, SlaveHelmetObject, bit.bor(2, 4), true)

		if UseOverlay then
			_FFILocalFuncs[102](HelmetMasterFBX, CopyMasterHelmetObject, 1, true)
			_FFILocalFuncs[102](HelmetMasterFBX, CopyMasterHelmetObject, bit.bor(2, 4), true)
		else
			_FFILocalFuncs[102](this.SceneMediaIndex, MasterHelmetObject, 1, true)
			_FFILocalFuncs[102](this.SceneMediaIndex, MasterHelmetObject, bit.bor(2, 4), true)
		end

		HideMasterHelmet(true)
	end

	ShowHelmet()
	UpdatePlaceHelmetEvent()
end

function InitLight()
	SetState("Light", "LightOff")
end

function UpdateHelmet()
	StateUpdate.Light()
	UpdateHelmetNetProxy()

	if not IsMasterPlayer() and not this.IsBot and IsHelmetDisplayed then
		local mat = _EngineFuncs[285](this.SceneMediaIndex, HeadObject)

		_CScript.S08550122798525662615856702349857039842514(VoiceFBX, VoiceObject, mat)
		AddFBXToScene_UI_Transparency(VoiceFBX, 1)
	end

	if IsHelmetDisplayed and UseOverlay then
		AddFBXToScene_Overlay_Transparency(HelmetMasterFBX, 1, Vector4(-1), true, 1)
	end
end

local IsPS4 = _CScript.S0009175619530171014578050234985703984251() == 1 or _CScript.S0009175619530171014578050234985703984251() == 2

function PlaceMasterHelmet()
	local isEditorMode = false

	if not isEditorMode then
		local newHelmetMat = _EngineFuncs[352](this.World, 10)

		if IsPS4 then
			newHelmetMat.T = newHelmetMat.T + newHelmetMat.K * -7 + newHelmetMat.J * -1
			newHelmetMat = newHelmetMat * 1.1
		end

		if IsMaster() and DMG_Recoil:Norm() > 0.01 then
			newHelmetMat.T = newHelmetMat.T + DMG_Recoil
			local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
			local dtfactor = dt * 90 / 1000
			DMG_Recoil = DMG_Recoil * 0.95^dtfactor
		end

		if UseOverlay then
			_CScript.S08550122798525662615856702349857039842514(HelmetMasterFBX, CopyMasterHelmetObject, newHelmetMat)
			_EngineFuncs[286](HelmetMasterFBX)
			_CScript.S08431272407465994956286902349857039842(HelmetMasterFBX)
		else
			_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, MasterHelmetObject, newHelmetMat)
			_EngineFuncs[286](this.SceneMediaIndex)
			_CScript.S08431272407465994956286902349857039842(this.SceneMediaIndex)
		end
	end
end

function UpdateHelmetNetProxy()
	if not IsMaster() then
		return
	end

	if NetProxy.IsHelmetDisplayed ~= IsHelmetDisplayed then
		NetProxy.IsHelmetDisplayed = IsHelmetDisplayed
	end
end

function OnHelmetReceiveData()
	if NetProxy.IsHelmetDisplayed ~= IsHelmetDisplayed then
		if IsHelmetDisplayed then
			ShowHelmet()
		else
			HideHelmet()
		end
	end
end

function LightOnUpdate()
	if IsMaster() and INPUT_IsButtonJustPressed(2, 1) then
		SetState("Light", "LightOff")
	end

	local myMat = nil

	if UseOverlay then
		myMat = _EngineFuncs[285](HelmetMasterFBX, CopyMasterHelmetObject)
	else
		myMat = _EngineFuncs[285](this.SceneMediaIndex, MasterHelmetObject)
	end

	local torchDir = -myMat.K
	myMat.T = myMat.T + myMat * LightLocalPos
	torchDir.w = this.LightFocale
	local pos = myMat.T:Clone()
	pos.w = this.LightDistance

	AddLight(1, torchDir, pos, this.LightColor)
end

function LightOffUpdate()
	if LightIsActivable and IsMaster() and INPUT_IsButtonJustPressed(2, 1) then
		SetState("Light", "LightOn")
	end
end

function SetHelmetRecoil(rec)
	DMG_Recoil = DMG_Recoil + rec:Normalize(true) * 0.5
	local maxnorm = math.min(DMG_Recoil:Norm(), 1)
	DMG_Recoil = DMG_Recoil:Normalize(true) * maxnorm
end

function SetCanMasterHelmetBeVisible(canBeVisible)
	if CanMasterHelmetBeVisible ~= canBeVisible then
		CanMasterHelmetBeVisible = canBeVisible

		if IsHelmetDisplayed then
			local isHidden = not CanMasterHelmetBeVisible or not IsMasterHelmetDisplayed

			if UseOverlay then
				_FFILocalFuncs[103](HelmetMasterFBX, CopyMasterHelmetObject, isHidden, true)
				_FFILocalFuncs[103](this.SceneMediaIndex, MasterHelmetObject, true, true)
			else
				_FFILocalFuncs[103](this.SceneMediaIndex, MasterHelmetObject, isHidden, true)
			end
		end

		UpdatePlaceHelmetEvent()
	end
end

function HideMasterHelmet(isHidden)
	IsMasterHelmetDisplayed = not isHidden

	if IsHelmetDisplayed and CanMasterHelmetBeVisible then
		if UseOverlay then
			_FFILocalFuncs[103](HelmetMasterFBX, CopyMasterHelmetObject, isHidden, true)
			_FFILocalFuncs[103](this.SceneMediaIndex, MasterHelmetObject, true, true)
		else
			_FFILocalFuncs[103](this.SceneMediaIndex, MasterHelmetObject, isHidden, true)
		end
	elseif UseOverlay then
		_FFILocalFuncs[103](HelmetMasterFBX, CopyMasterHelmetObject, true, true)
		_FFILocalFuncs[103](this.SceneMediaIndex, MasterHelmetObject, true, true)
	else
		_FFILocalFuncs[103](this.SceneMediaIndex, MasterHelmetObject, true, true)
	end

	UpdatePlaceHelmetEvent()
end

function HideHelmet()
	IsHelmetDisplayed = false

	_FFILocalFuncs[103](this.SceneMediaIndex, SlaveHelmetObject, true)
	HideMasterHelmet(true)
end

function ShowHelmet()
	IsHelmetDisplayed = true

	_FFILocalFuncs[103](this.SceneMediaIndex, SlaveHelmetObject, false)
	HideMasterHelmet(false)
end

local LastHiddenState = true

function UpdatePlaceHelmetEvent()
	local isHidden = not CanMasterHelmetBeVisible or not IsMasterHelmetDisplayed

	if LastHiddenState ~= isHidden then
		if isHidden then
			_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "PlaceMasterHelmet")
		else
			_EngineFuncs[377](51, "PlaceMasterHelmet")
		end

		LastHiddenState = isHidden
	end
end
