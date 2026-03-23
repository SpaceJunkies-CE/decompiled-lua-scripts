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
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")

CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
FADE_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_FADE.LUA")
RenderLoop = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP.LUA")
Cube = _CScript.S04260337395015127791801002349857("./DATA/EngineData/Ref_Cam_v2.fbx")

function InitAI()
	return
end

function OnLoadWorld()
	return
end

function ResetMatrix()
	MyMatrix = Matrix()
end

function UpdateAI()
	MyDT = TIME_GetAI_DT()

	StateUpdate[0]()
end

function Save()
	local str = ""
	str = str .. Serialize("MyMatrix")
	str = str .. Serialize("IsPlayerHide")
	str = str .. Serialize("Focal")

	_EngineFuncs[306](str)
end

function SetActivePlayer(index, lua)
	PlayerLua = lua
	PlayerMotion = LUA_GetMotionID(PlayerLua)
	PlayerPeer = index
	PlayerScene = _EngineFuncs[357](PlayerLua, "this", "SceneId")

	ShowPlayer(not IsPlayerHide)
end

function ShowPlayer(show)
	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", PlayerScene, show)
	_EngineFuncs[356](PlayerLua, "SetDisplayHead", show)
end

function WaitForPlayerUpdate()
	local listOfPlayers = _EngineFuncs[357](PLAYER_MANAGER, "GetValidPlayerList")
	local index, player = next(listOfPlayers)

	if player and player.lua then
		SetActivePlayer(index, player.lua)
		SetState(0, "Follow")
	end

	local mat = MyMatrix:Clone()

	_FFILocalFuncs[153](mat, "I", math.pi / 2)
	_EngineFuncs[359](CAMERALUA, "SetGameCamMat", mat)
end

function FollowUpdate()
	local rstick = INPUT_StickGet(2)
	local lstick = INPUT_StickGet(1)
	MyMatrix.T = MyMatrix.T * _CScript.S026414473385570074520150023498(1, 0.2, _CScript.S03441405621797361966629902349857039842514632() / 256)^(MyDT * MoveFactor)
	MyMatrix.T = MyMatrix.T * 1 / _CScript.S026414473385570074520150023498(1, 0.2, _CScript.S0340128913532145078621310234985703984251463() / 256)^(MyDT * MoveFactor)
	MyMatrix.T = MyMatrix.T + lstick.x * MyMatrix.I * MyDT * 100 * MoveFactor
	MyMatrix.T = MyMatrix.T + lstick.y * MyMatrix.J * MyDT * 100 * MoveFactor

	_FFILocalFuncs[153](MyMatrix, "I", rstick.y * MyDT * 0.7 * math.min(10, MoveFactor))
	_FFILocalFuncs[153](MyMatrix, "Y", rstick.x * MyDT * -0.7 * math.min(10, MoveFactor))

	if INPUT_IsButtonPressed(2, 1) then
		MoveFactor = MoveFactor * 0.2^MyDT
	end

	if INPUT_IsButtonPressed(2, 2) then
		MoveFactor = MoveFactor / 0.2^MyDT
	end

	if INPUT_IsButtonPressed(2, 8) then
		Focal = Focal * 0.2^(MyDT * MoveFactor)

		_EngineFuncs[356](RenderLoop, "SetSimpleViewFocal", Focal)
	end

	if INPUT_IsButtonPressed(1, 8) then
		Focal = Focal / 0.2^(MyDT * MoveFactor)

		_EngineFuncs[356](RenderLoop, "SetSimpleViewFocal", Focal)
	end

	if _CScript.S034708515391092310624239023498570398425146(80) then
		IsPlayerHide = not IsPlayerHide

		ShowPlayer(not IsPlayerHide)
	end

	if _CScript.S034708515391092310624239023498570398425146(83) then
		Save()
	end

	if _CScript.S034708515391092310624239023498570398425146(67) then
		IsCubeShow = not IsCubeShow
		CubeMat = Matrix()

		_CScript.S04120815170287079325687302349857039842514632527848199(CubeMat, Vector4(-math.pi * 0.5, 0, 0, 0))
		_CScript.S04120815170287079325687302349857039842514632527848199(CubeMat, Vector4(0, 0, -math.pi * 0.5, 0))
	end

	if _CScript.S034708515391092310624239023498570398425146(76) then
		_EngineFuncs[349](MyMatrix, Focal)
		RenderDebugMatrix(_FFILocalFuncs[78](PlayerMotion), 10000)
	end

	if _CScript.S034708515391092310624239023498570398425146(32) then
		_EngineFuncs[156](-1, this.NetID, "GetOrigin")
	end

	if IsCubeShow then
		RenderDebugMatrix(CubeMat * _FFILocalFuncs[78](PlayerMotion))
		_EngineFuncs[286](Cube, CubeMat * _FFILocalFuncs[78](PlayerMotion))
		AddFBXToScene(Cube)
	end

	local mat = MyMatrix * OriginMat * _FFILocalFuncs[78](PlayerMotion)

	_EngineFuncs[359](CAMERALUA, "SetGameCamMat", mat)
end

function SetOrigin(mat)
	OriginMat = mat
end

function GetOrigin()
	_EngineFuncs[156](-1, this.NetID, "SetOrigin", _FFILocalFuncs[254]())
end
