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
dofile(".\\LUA\\AI\\LIB_ANIMATION.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")

MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")

function PreloadAI()
	return
end

function InitAI(object)
	this = object
	this.NetID = _FFILocalFuncs[32](this.NetName)

	_EngineFuncs[157](this.NetID, OnReceiveDataLib)

	NetProxy = _EngineFuncs[161](this.NetID)

	_EngineFuncs[353](-1, 2, this.NetID)
	AddInput("OpenButton", OnOpenButton)
	AddInput("CloseButton", OnCloseButton)
	AddOutput("GateOpened")
	AddInput("OpenGates", OnOpenGates)

	AnimList = ANIM_GetList()

	InitMotion()
	_CScript.S05971493582223676467391502349857039842514(this.MotionID, true)

	ButtonShapeID = this.Shapes[this.ButtonCol]

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.I)

	ButtonMat = _FFILocalFuncs[38](ButtonShapeID) * _FFILocalFuncs[78](this.MotionID)

	_FFILocalFuncs[75](this.MotionID, 131072)
	OnLuaEnd(function ()
		DisableIntel(0)
	end)
	SetStateNetMode()
	SetStateOffline("Button")

	if this.Opened then
		SetState("Door", "Open")
	else
		SetState("Door", "Close")
	end

	SetState("Button", "ButtonClose")
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](264, "OnLanguageChange")
end

function OnLanguageChange()
	LOC_CleanCache()

	if IntelIndex then
		_EngineFuncs[356](MAN_INTEL, "UpdateIntelParams", IntelIndex, {
			Text = LOC("LOBBY_GoToMatchmaking")
		})
	end
end

function DisableIntel(time)
	if IntelIndex then
		_EngineFuncs[356](MAN_INTEL, "UnregisterIntel", IntelIndex, time)

		IntelIndex = nil
	end
end

function OnDamage(damageInfos)
	if ButtonSensitive and PID_IsRealLocalPlayer(damageInfos.Owner) then
		local shapeID = _CScript.S0548105686626940524776540234985703984(this.MotionID, damageInfos.CurrentMotionShape)

		if ButtonShapeID == shapeID then
			ActivateButton()
		end
	end
end

function AskOpen()
	SetState("Door", "Open")
end

function ActivateButton()
	DisableIntel(100)
	_EngineFuncs[155](this.NetID, nil, "AskOpen")
end

function UpdateMotionFromScene()
	for shape, info in pairs(this.ShapeInfo) do
		_CScript.S0629047619861210291798220234985703984251463252(shape, info.MatrixFromObjToShape * _EngineFuncs[285](this.SceneMediaIndex, info.ObjRank) * _FFILocalFuncs[159](_FFILocalFuncs[78](this.MotionID)))
	end
end

function UpdateAI()
	UpdateState("Door")
	UpdateState("Button")

	if _CScript.S034708515391092310624239023498570398425146(79) then
		OnOpenButton()
	end

	CheckHandPresence()
end

function OnOpenButton()
	SetState("Button", "ButtonOpen")
end

function OnCloseButton()
	SetState("Button", "ButtonClose")
end

function OnOpenGates()
	SetState("Door", "Open")
end

function OpenEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Gpe_LobbyDoor_Open")
	CallOutput("GateOpened")
	ANIM_Set(AnimList.OpenGates)

	DoorAnimated = true
end

function OpenUpdate()
	if DoorAnimated then
		ANIM_Update()
		UpdateMotionFromScene()

		if ANIM_IsFinished() then
			DoorAnimated = false

			if GetState("Button") == "ButtonClose" then
				ButtonCloseEnter()
			else
				SetState("Button", "ButtonClose")
			end
		end
	end
end

function OpenExit()
	return
end

function CloseEnter()
	return
end

function CloseUpdate()
	return
end

function ClosedExit()
	return
end

function ButtonCloseEnter()
	ANIM_Set(AnimList.CloseButton)

	ButtonAnimated = true
end

function ButtonCloseUpdate()
	if ButtonAnimated then
		ANIM_Update()

		if ANIM_IsFinished() then
			ButtonAnimated = false
		end
	end
end

function ButtonCloseExit()
	return
end

function ButtonOpenEnter()
	ANIM_Set(AnimList.OpenButton)

	ButtonAnimated = true
	local params = {
		SceneIDX = this.SceneMediaIndex,
		ObjectIDX = _EngineFuncs[272](this.SceneMediaIndex, this.ButtonCol),
		WorldOffset = Vector4(45, 0, 25),
		Text = LOC("LOBBY_GoToMatchmaking")
	}
	IntelIndex = _EngineFuncs[359](MAN_INTEL, "RegisterIntel", params)
end

function ButtonOpenUpdate()
	if ButtonAnimated then
		ANIM_Update()

		if ANIM_IsFinished() then
			ButtonAnimated = false
			ButtonSensitive = true
		end
	end
end

function ButtonOpenExit()
	ButtonSensitive = false
end

function OnReceiveData(ObjectID, SentTime)
	return
end

function OnReceiveDataLib(ObjectID, SentTime)
	OnReceiveData(ObjectID, SentTime)
end

function CheckHandPresence()
	if ButtonSensitive then
		local cols = _EngineFuncs[206](this.MotionID, ButtonMat.T)

		if cols then
			for lua, struct in pairs(cols) do
				if struct.CurrentShapeId == ButtonShapeID and _CScript.S06640856874094908125333102349857039842(_EngineFuncs[352](lua, 2)) then
					ActivateButton()
				end
			end
		end
	end
end
