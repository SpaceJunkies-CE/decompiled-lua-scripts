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

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")

MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MANMENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")

function PreloadAI()
	OpenCloseCrv = MEDIA_Preload("./DATA/CURVES/DOUBLEDOOR.crv")
end

function InitAI(object)
	this = object
	this.NetID = _FFILocalFuncs[32](this.NetName)

	_EngineFuncs[157](this.NetID, OnReceiveDataLib)

	NetProxy = _EngineFuncs[161](this.NetID)

	_EngineFuncs[353](-1, 2, this.NetID)

	OpenCrvIndex = _CScript.S0051030082172959935313410234985703(OpenCloseCrv, "OPEN")
	CloseCrvIndex = _CScript.S0051030082172959935313410234985703(OpenCloseCrv, "CLOSE")

	AddInput("Open", OnOpen)
	AddInput("Close", OnClose)

	Motion = {
		CreateMotionMeshSingle(this.SceneMediaIndex, this.VisualRight, this.MeshRight),
		CreateMotionMeshSingle(this.SceneMediaIndex, this.VisualLeft, this.MeshLeft)
	}
	MatrixClosed = {}
	MatrixOpened = {}
	MatrixClosed[1] = _FFILocalFuncs[78](Motion[1])
	MatrixClosed[2] = _FFILocalFuncs[78](Motion[2])
	MatrixOpened[1] = _FFILocalFuncs[78](Motion[1])
	MatrixOpened[1].T = MatrixOpened[1].T - MatrixOpened[1].J * this.MovementLength
	MatrixOpened[2] = _FFILocalFuncs[78](Motion[2])
	MatrixOpened[2].T = MatrixOpened[2].T + MatrixOpened[2].J * this.MovementLength

	_CScript.S05971493582223676467391502349857039842514(Motion[1], true)
	_CScript.S05971493582223676467391502349857039842514(Motion[2], true)

	this.MotionID = Motion[1]

	_FFILocalFuncs[75](Motion[1], 131072)
	_FFILocalFuncs[75](Motion[2], 131072)

	this.SndID = _CScript.S089407029592557573503077023498570398(this.NetName)

	_CScript.S09070326096332005113306202349857039842514(this.SndID, _FFILocalFuncs[163](MatrixOpened[1].T, MatrixOpened[2].T, 0.5), MatrixOpened[2].I)
	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)

	LastOrder = 0

	SetStateNetMode()

	IsBotMode = _EngineFuncs[352](this.World, 56)
	IsLobby = _EngineFuncs[357](MANMENUWORLD, "IsCurrentWorldLobby")

	if this.Opened or IsBotMode and not IsLobby then
		SetState(0, "Opened")
	else
		SetState(0, "Closed")
	end

	_EngineFuncs[377](100, "UpdateAI")
end

function UpdateAI()
	UpdateState(0)
end

function OnOpen()
	CheckTrackChange(0, 1)

	LastOrder = 1
end

function OnClose()
	if not IsBotMode or IsLobby then
		CheckTrackChange(0, 2)

		LastOrder = 2
	end
end

function SetDoorOpenRatio(ratio)
	RatioOpen = ratio

	_CScript.S060516042476841237119268023498570398(Motion[1], _FFILocalFuncs[156](MatrixClosed[1], MatrixOpened[1], RatioOpen))
	_CScript.S060516042476841237119268023498570398(Motion[2], _FFILocalFuncs[156](MatrixClosed[2], MatrixOpened[2], RatioOpen))
end

function Retime(time, mini, maxi)
	return math.max(0, math.min(1, (time - mini) / (maxi - mini)))
end

function OpeningEnter()
	TimeStart = _CScript.S06610442268839753174928102349857039842()
	TimeFinish = TimeStart + this.OpeningDuration

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Gpe_LobbyDoor_Open")
end

function OpeningUpdate()
	local timeRatio = Retime(_CScript.S06610442268839753174928102349857039842(), TimeStart, TimeFinish)
	local crvValue = _CScript.S0050096819043057966993260234985703(OpenCloseCrv, OpenCrvIndex, timeRatio)

	SetDoorOpenRatio(crvValue)
	CheckTrackChange(0)
end

function OpeningChangeState()
	if RatioOpen > 0.99 then
		if LastOrder == 2 then
			SetState(0, "Closing")
		else
			SetState(0, "Opened")
		end
	end
end

function OpeningExit()
	return
end

function OpenedEnter()
	SetDoorOpenRatio(1)
end

function OpenedUpdate()
	return
end

function OpenedChangeState(open_close)
	if open_close == 2 then
		SetState(0, "Closing")
	end
end

function OpenedExit()
	return
end

function ClosingEnter()
	TimeStart = _CScript.S06610442268839753174928102349857039842()
	TimeFinish = TimeStart + this.ClosingDuration

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Gpe_LobbyDoor_Open")
end

function ClosingUpdate()
	local timeRatio = Retime(_CScript.S06610442268839753174928102349857039842(), TimeStart, TimeFinish)
	local crvValue = _CScript.S0050096819043057966993260234985703(OpenCloseCrv, CloseCrvIndex, timeRatio)

	SetDoorOpenRatio(crvValue)
	CheckTrackChange(0)
end

function ClosingChangeState()
	if RatioOpen < 0.01 then
		if LastOrder == 1 then
			SetState(0, "Opening")
		else
			SetState(0, "Closed")
		end
	end
end

function ClosingExit()
	return
end

function ClosedEnter()
	SetDoorOpenRatio(0)
end

function ClosedUpdate()
	return
end

function ClosedChangeState(open_close)
	if open_close == 1 then
		SetState(0, "Opening")
	end
end

function ClosedExit()
	return
end

function OnReceiveData(ObjectID, SentTime)
	return
end

function OnReceiveDataLib(ObjectID, SentTime)
	OnReceiveData(ObjectID, SentTime)
end
