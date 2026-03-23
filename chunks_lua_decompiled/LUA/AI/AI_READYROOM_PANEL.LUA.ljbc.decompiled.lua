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
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile("./LUA/AI/LIB_HOLOGRAM.LUA")

FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")

function PreloadAI(object)
	BackgroundScene = MEDIA_Preload("./DATA/Assets/Props/Tvscreen/ReadyScreen.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "_BACKGROUND] UNIC")
	OverlayScene = MEDIA_Preload("./DATA/Assets/Props/Tvscreen/ReadyScreen.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "_OVERLAY] UNIC")
	BackgroundSceneVerso = MEDIA_Preload("./DATA/Assets/Props/Tvscreen/ReadyScreen.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "_BACKGROUND_VERSO] UNIC")
	OverlaySceneVerso = MEDIA_Preload("./DATA/Assets/Props/Tvscreen/ReadyScreen.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "_OVERLAY_VERSO] UNIC")
	Width = 1024
	Ratio = 0.058823529411764705
	Height = Width * Ratio
	ReadyRoomTexture = MEDIA_Preload("W:" .. Width .. " H:" .. Height .. " B:4 T:0 Z:0 S:0 M:1 C:0 [ReadyRoomTexture] VOID")
	LobbyTexture = MEDIA_Preload("W:" .. Width .. " H:" .. Height .. " B:4 T:0 Z:0 S:0 M:1 C:0 [LobbyTexture] VOID")
	Font = MEDIA_Preload(Font_ToString(FONTS.GameInfo_ScoreTitle))
	CAMERALUA = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")

	PreloadHologram()
end

function InitAI(object)
	this = object

	AddInput("SetOn", SwitchOn)
	AddInput("SetOff", SwitchOff)

	BackgroundIDX = _EngineFuncs[272](BackgroundScene, "ready_screen")
	OverlayIDX = _EngineFuncs[272](OverlayScene, "ready_screen")
	ReadyScreenPivotIDX = _EngineFuncs[272](this.SceneMediaIndex, "ReadyPanel")
	local params = {
		VerticalNoiseFactor = 0.1,
		BackgroundOffset = 0.1,
		BackgroundSceneIDX = BackgroundScene,
		BackgroundObjectIDX = BackgroundIDX,
		OverlaySceneIDX = OverlayScene,
		OverlayObjectIDX = OverlayIDX,
		Texture = ReadyRoomTexture
	}

	ApplyHologramOn(params)

	params.BackgroundSceneIDX = BackgroundSceneVerso
	params.OverlaySceneIDX = OverlaySceneVerso
	params.Texture = LobbyTexture

	ApplyHologramOn(params)

	local pivotMat = _EngineFuncs[285](this.SceneMediaIndex, ReadyScreenPivotIDX)
	Scale = _FFILocalFuncs[119](pivotMat).x

	_EngineFuncs[377](100, "UpdateAI")
	UpdateTexts()
	SetHologramTexture(OverlayScene, OverlayIDX, ReadyRoomTexture)
	SetHologramTexture(OverlaySceneVerso, OverlayIDX, LobbyTexture)
	_EngineFuncs[377](7, "Render")
	_EngineFuncs[377](250, "OnEditorEnter")
	_EngineFuncs[377](251, "OnEditorExit")
	_EngineFuncs[377](264, "OnLanguageChange")

	BoxIDX = _EngineFuncs[272](this.SceneMediaIndex, "Box001")

	_FFILocalFuncs[103](this.SceneMediaIndex, BoxIDX, true)

	AnimState = 0
	AnimCursor = 120
	SND = _CScript.S089407029592557573503077023498570398("ReadyRoomPanel")

	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(SND)
		_CScript.S089514360032763546075073023498570398(SND)
	end)
	_EngineFuncs[377](202, "OnLocalPlayerSpawned")
	_EngineFuncs[377](245, "OnPlayerConnect")
	_EngineFuncs[377](268, "OnPlayerDisconnect")
	_EngineFuncs[377](281, "OnSessionModeChanged")
	AddThisPropertyBool("PlayOnInit")

	if this.PlayOnInit then
		SwitchOn()
	else
		SwitchOff()
	end
end

function OnSessionModeChanged()
	UpdateTexts()
end

local IsLocalPlayerSpawned = false

function OnLocalPlayerSpawned()
	IsLocalPlayerSpawned = true
end

function OnPlayerConnect()
	UpdateTexts()
end

function OnPlayerDisconnect()
	UpdateTexts()
end

local LanguageScale = 1

function UpdateTexts()
	LanguageScale = LOCrelativeScale()
	local playersCount = _CScript.S06480850196831883486609502349857039()

	if _FFILocalFuncs[35]() == "FriendsTeam" and playersCount < 4 then
		if playersCount == 1 then
			ReadyRoomText = LOC("LOBBY_InviteAFriend")
		elseif playersCount > 1 then
			ReadyRoomText = LOC("LOBBY_WaitingForOpponents")
		end
	else
		ReadyRoomText = LOC("LOBBY_ReadyRoom")
	end

	LobbyText = LOC("LOBBY_Lobby")
	ReadyRoomExtent = nil
	LobbyExtent = nil
end

function OnLanguageChange()
	LOC_CleanCache()
	UpdateTexts()
end

function OnEditorEnter()
	_FFILocalFuncs[103](this.SceneMediaIndex, BoxIDX, false)
end

function OnEditorExit()
	_FFILocalFuncs[103](this.SceneMediaIndex, BoxIDX, true)
end

function DisplayAI()
	local pivotMat = _EngineFuncs[285](this.SceneMediaIndex, ReadyScreenPivotIDX)
	local mat = pivotMat:Clone()
	mat.T.x = mat.T.x + 30

	_CScript.S08550122798525662615856702349857039842514(BackgroundScene, BackgroundIDX, mat)
	_CScript.S08550122798525662615856702349857039842514(OverlayScene, OverlayIDX, mat)

	local pivotMat2 = pivotMat:Clone()
	local pos = pivotMat2.T:Clone()
	pivotMat2.T = Vector4(0, 0, 0, 1)
	pivotMat2 = pivotMat2 * _FFILocalFuncs[125](Vector4(0, 0, math.pi, 0))
	pivotMat2.T = pos
	pivotMat2.T.x = pivotMat2.T.x - 30

	_CScript.S08550122798525662615856702349857039842514(BackgroundSceneVerso, BackgroundIDX, pivotMat2)
	_CScript.S08550122798525662615856702349857039842514(OverlaySceneVerso, OverlayIDX, pivotMat2)
	RenderHologram(BackgroundScene, OverlayScene, Scale, 0)
	RenderHologram(BackgroundSceneVerso, OverlaySceneVerso, Scale, 0)

	if not IsLocalPlayerSpawned then
		return
	end

	local CamProxy = _EngineFuncs[352](CAMERALUA, 0)
	IsEditorMode = not CamProxy or not CamProxy.IsGameMode

	if not IsEditorMode then
		local cam = _EngineFuncs[352](this.World, 4)

		if cam then
			local cam2pivot = cam.T - pivotMat.T
			local dot = _CScript.S0993150753276578927074420234985(cam2pivot, pivotMat.K)

			if dot < 0 and Dot > 0 then
				_CScript.S089911207579056319704596023498570(SND, "Play_Sfx_PlayerPassReadyRoom")
			end

			Dot = dot
		end
	end
end

Dot = 1
IsON = true

function SwitchOn()
	if IsON then
		return
	end

	IsON = true

	_EngineFuncs[377](180, "DisplayAI")
	_EngineFuncs[377](7, "Render")
end

function SwitchOff()
	if not IsON then
		return
	end

	IsON = false

	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "DisplayAI")
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "Render")
end

function ToScreen(vector, w, h)
	vectorRet = vector:Clone()
	vectorRet.x = vector.x * w
	vectorRet.y = vector.y * h
	vectorRet.z = vector.z * w
	vectorRet.w = vector.w * h

	return vectorRet
end

local FontShader = _EngineFuncs[292]("\tfloat4 ReturnColor = FETCH_B(tx0,TexCoord).w * vector0.bgra;\n    RETURN(ReturnColor);\n")
ReadyRoomX = 0.77
LobbyX = 0.77

function Render()
	local currentFont = _CScript.S017905355350214736570639023498570398425146()

	_CScript.S020404203148888902198902023498570398425146325()
	_FFILocalFuncs[16](Font)
	_CScript.S018708812555776940187910023498570398(1 * LanguageScale, 1 * LanguageScale)

	local dT = _CScript.S0920048163272665575829650234985703984()
	local speed = 0.0001
	ReadyRoomX = ReadyRoomX - speed * dT
	LobbyX = LobbyX - speed * dT
	ReadyRoomExtent = ReadyRoomExtent or _FFILocalFuncs[185](ReadyRoomText)
	LobbyExtent = LobbyExtent or _FFILocalFuncs[185](LobbyText)
	local offset = 0.77

	if ReadyRoomX * Width < -ReadyRoomExtent.z + Width * (1 - offset) then
		ReadyRoomX = offset
	end

	offset = 0.77

	if LobbyX * Width < -LobbyExtent.z + Width * (1 - offset) then
		LobbyX = offset
	end

	_FFILocalFuncs[178](ReadyRoomTexture)
	_FFILocalFuncs[200](true, true)
	_FFILocalFuncs[195]()
	_FFILocalFuncs[189](ToScreen(Vector4(ReadyRoomX, 0.53, 0, 0), Width, Height), Vector4(0, 1, 0, 1), ReadyRoomText, FontShader)
	_FFILocalFuncs[178](LobbyTexture)
	_FFILocalFuncs[200](true, true)
	_FFILocalFuncs[195]()
	_FFILocalFuncs[189](ToScreen(Vector4(LobbyX, 0.53, 0, 0), Width, Height), Vector4(1, 0, 0, 1), LobbyText, FontShader)
	_FFILocalFuncs[16](currentFont)
	_CScript.S018708812555776940187910023498570398(1, 1)
end
