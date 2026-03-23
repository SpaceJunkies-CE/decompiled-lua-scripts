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

dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")

RenderLoop = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP.LUA")
RenderLua = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")

function InitAI(object)
	this = object

	LUA_AddFlags(128)

	MotionRoot = _CScript.S055402823922402555996640023498570398425()

	_EngineFuncs[393](this.SceneMediaIndex, this.Object, 5)

	this.SndID = _CScript.S089407029592557573503077023498570398(this.FBX .. "." .. this.NetName .. "." .. _CScript.S04490185084381500306389702349857039())

	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)
	_EngineFuncs[356](MANOCCLUSOUND, "OcclusionRegister", this.LUAMediaIndex, this.SndID)

	this.MotionIDs = {}
	local mat = _EngineFuncs[285](this.SceneMediaIndex, 2)
	CenterPos = mat.T + mat.I * 0.5 + mat.K * 0.8660254037844386
	FaceVector = mat.J:Normalize(true)
	AllMat = {
		mat:Clone()
	}

	_CScript.S09070326096332005113306202349857039842514(this.SndID, CenterPos, this.Matrix.J)

	local angle = FaceVector * math.pi / 3

	for i = 2, 7 do
		_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, i, mat)

		local motid = _EngineFuncs[199](this.SceneMediaIndex, i)

		table.insert(this.MotionIDs, motid)
		_CScript.S057101816236185959385433023498570398425146(motid, this.SceneMediaIndex, i)
		_EngineFuncs[303](mat, angle, CenterPos)

		AllMat[i] = mat:Clone()
	end

	this.MotionID = this.MotionIDs[1]
	ConstraintID = {}

	for i, motionid in pairs(this.MotionIDs) do
		_FFILocalFuncs[75](motionid, 128)
		_CScript.S0606162006387041409085600234985703(motionid, this.NetName .. i)
		_CScript.S05810580630501412041485802349857039842514632(motionid, 0)
		_CScript.S0600028349704561422736850234985703984251463(motionid, 0)
		_EngineFuncs[193](motionid, this.Density)

		local mat = _FFILocalFuncs[78](motionid)
		local pos = mat.T
		ConstraintID[i] = _CScript.S050402307506411328755981023498570398425146325278(MotionRoot, motionid, pos, FaceVector, mat.I:Normalize(true), -math.pi / 3, 0, true)

		_CScript.S04860009253153163620647502349857039842514632527848199495(ConstraintID[i], this.MaxSpeed)
		_CScript.S048515212996318167014808023498570398425146325278481994(ConstraintID[i], this.MaxTorque)
		_CScript.S048809389144096723492396023498570398425146325278(ConstraintID[i], 1)
	end

	Time = 0
	RumbleStep = 200

	AddThisPropertyBool("OpenAtInit")

	CurrentState[0] = "_"

	SetState(0, "Closed")

	WantToBeOpen = this.OpenAtInit

	InitNetwork()
	OnLuaEnd(function ()
		for i, motionid in pairs(this.MotionIDs) do
			_CScript.S0519022455702650213672750234985703984(motionid)
		end
	end)

	if this.Channel then
		_EngineFuncs[377](this.Channel, "Switch")
	end

	AddInput("Toggle", Switch)
	AddInput("Open", WantOpen)
	AddInput("Close", WantClose)
	_EngineFuncs[377](100, "UpdateAI")
end

function DrawEditor()
	return
end

function UpdateAI()
	StateUpdate[0]()
end

function Switch(isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "Switch", true)
	end

	WantToBeOpen = not WantToBeOpen
end

function WantClose(isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "WantClose", true)
	end

	WantToBeOpen = false
end

function WantOpen(isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "WantOpen", true)
	end

	WantToBeOpen = true
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandGrabbed(hand)
	NET_SetMasterPrio(10)
end

function DebugInfo()
	local str = ""
	str = str .. "\n" .. "TRACK: " .. CurrentState[0]

	RenderDebugText(this.Matrix.T, str, 1, Vector4(1, 1, 1, 1))
end

function IsOpened()
	for i, motionid in pairs(this.MotionIDs) do
		if _FFILocalFuncs[63](motionid):Norm() > 0.001 then
			return false
		end
	end

	return true
end

function IsClosedBlocked()
	for i, motionid in pairs(this.MotionIDs) do
		if _FFILocalFuncs[63](motionid):Norm() < 0.001 then
			local mat = _FFILocalFuncs[78](motionid)
			local pos = mat.T

			if _FFILocalFuncs[130](_FFILocalFuncs[140]((CenterPos - pos):Normalize(true), mat.K)):Norm() > 0.52 then
				return true, false
			else
				if not _CScript.S06640856874094908125333102349857039842(this.NetID) then
					_EngineFuncs[156](_CScript.S064917547925152843603234023498570398425(this.NetID), this.NetID, "WantOpen")
				end

				return true, false
			end
		end
	end

	return false, false
end

function OpeningEnter()
	for i, motionid in pairs(this.MotionIDs) do
		_CScript.S04841717634513388923768002349857039842514632527848199495(ConstraintID[i], -math.pi / 3)
	end

	_CScript.S089911207579056319704596023498570(this.SndID, this.Snd_Open)

	FirstTrame = true
end

function OpeningUpdate()
	PlayClic()

	if FirstTrame then
		FirstTrame = false
	elseif IsOpened() then
		if this.Snd_Opened then
			_CScript.S089911207579056319704596023498570(this.SndID, this.Snd_Opened)
		end

		SetState(0, "Opened")
	end

	if not WantToBeOpen then
		SetState(0, "Closing")
	end
end

function OpeningExit()
	return
end

function OpenedEnter()
	Time = 0
end

function OpenedUpdate()
	if not WantToBeOpen then
		SetState(0, "Closing")
	end
end

function OpenedExit()
	return
end

function ClosingEnter()
	for i, motionid in pairs(this.MotionIDs) do
		_CScript.S04841717634513388923768002349857039842514632527848199495(ConstraintID[i], 0)
	end

	_CScript.S089911207579056319704596023498570(this.SndID, this.Snd_Close)

	FirstTrame = true
end

function ClosingUpdate()
	PlayClic()

	if FirstTrame then
		FirstTrame = false
	else
		local closed, blocked = IsClosedBlocked()

		if blocked then
			WantToBeOpen = true
		elseif closed then
			if this.Snd_Closed then
				_CScript.S089911207579056319704596023498570(this.SndID, this.Snd_Closed)
			end

			SetState(0, "Closed")
		end

		if WantToBeOpen then
			SetState(0, "Opening")
		end
	end
end

function ClosingExit()
	return
end

function ClosedEnter()
	Time = 0

	for i, motionid in pairs(this.MotionIDs) do
		_CScript.S048515212996318167014808023498570398425146325278481994(ConstraintID[i], 500000)
	end

	Sealed = false
end

function ClosedUpdate()
	if not Sealed then
		local closed, blocked = IsClosedBlocked()

		if closed then
			for i, motionid in pairs(this.MotionIDs) do
				_CScript.S060516042476841237119268023498570398(motionid, AllMat[i])
				_CScript.S05971493582223676467391502349857039842514(motionid, true)
				_CScript.S058202966575216521117465023498570398425146325(motionid, Vector4())
				_CScript.S06021366987231127570825502349857039842514632(motionid, Vector4())
			end

			Sealed = true
		end
	end

	if WantToBeOpen then
		SetState(0, "Opening")
	end
end

function ClosedExit()
	for i, motionid in pairs(this.MotionIDs) do
		_CScript.S048515212996318167014808023498570398425146325278481994(ConstraintID[i], this.MaxTorque)
		_CScript.S05971493582223676467391502349857039842514(motionid, false)
	end
end

function OnReceiveDataLib(ObjectID, SentTime)
	WantToBeOpen = NetProxy.WantToBeOpen
end

function OnSendDataLib(ObjectID)
	NetProxy.WantToBeOpen = WantToBeOpen
end

function PlayClic()
	local mat = _FFILocalFuncs[78](this.MotionID)
	local pos = mat.T
	local CurAngle = _FFILocalFuncs[130](_FFILocalFuncs[140]((CenterPos - pos):Normalize(true), mat.I)):Norm()
end
