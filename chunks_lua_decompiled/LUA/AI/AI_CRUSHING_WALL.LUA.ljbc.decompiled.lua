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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\AI\\LIB_CRUSHING.LUA")
dofile(".\\LUA\\AI\\LIB_BUTTONS.LUA")

MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")

function AddImpulse(impulse, hitpoint, body)
	return
end

function InitAI(object)
	this = object

	LUA_AddFlags(128)
	InitMotion()
	_CScript.S05971493582223676467391502349857039842514(this.MotionID, true)
	InitNetworkSimple()

	StartDelay = this.StartDelay or 0

	InitMove()

	Snd_Start = this.SndStart or "Play_Gpe_CrushingDoor_Lp_Gen"
	Snd_Stop = this.SndStop ~= "" and (this.SndStop or "Stop_Gpe_CrushingDoor_Lp_Gen")
	Rtcp_Speed = this.RtpcSpeed or "RTPC_Gpe_CrushingWall_Speed"

	InitSequence()

	if this.SoundDummyName then
		SoundDummyID = _EngineFuncs[272](this.SceneMediaIndex, this.SoundDummyName)

		if not SoundDummyID then
			_EngineFuncs[351]("[LD/Graph] \"" .. this.SoundDummyName .. "\" specified in the template \"" .. this.TemplateName .. "\" doesn't exist in FBX \"" .. this.FBX .. "\"")

			this.SoundDummyName = nil
		end
	end

	AddThisPropertyFloat("TimeOpened", Vector4(0, 10, 0.5))
	AddThisPropertyFloat("TimeOpening", Vector4(0, 10, 0.5))
	AddThisPropertyFloat("TimeClosed", Vector4(0, 10, 0.5))
	AddThisPropertyFloat("TimeClosing", Vector4(0, 10, 0.5))
	AddThisPropertyFloat("MovementLength", Vector4(25, 3600, 25))
	AddInput("Linked", OnLinked, "reference")
	AddOutput("Me", "reference")

	if this.LinkToStart then
		AddInput("Start", OnTriggedToStart)

		OnGameStart = nil
	end

	if InitButtons(StartAI) then
		StartAI()
	end
end

function StartAI()
	_EngineFuncs[356](MANOCCLUSOUND, "OcclusionRegister", this.LUAMediaIndex)
	SetState("Main", "Sequence")
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")

	if OnGameStart then
		_EngineFuncs[377](194, "OnGameStart")
	end

	InitEditor()
end

function PlaySound(snd)
	local playerMat = _EngineFuncs[352](this.World, 4) or Matrix()
	local pos = _FFILocalFuncs[79](this.MotionID)

	if not HaveADoorLinked or (pos - playerMat.T):Norm() < 2000 then
		_CScript.S089911207579056319704596023498570(this.SndID, snd)
	end
end

function OnLinked(lua)
	HaveADoorLinked = true
end

function InitEditor()
	AddPropertyFloat("StartDelay", "GetPropStartDelay", "SetPropStartDelay", "GetPropStartDelayRange")
end

function GetPropStartDelay()
	return StartDelay
end

function SetPropStartDelay(value)
	StartDelay = value
end

function GetPropStartDelayRange()
	return Vector4(0, SeqDuration / 1000, 0.25)
end

function DrawEditor()
	if MovementLength then
		local mat = _FFILocalFuncs[78](this.MotionID)
		local pos = mat.T + mat * Vector4(100, -200, 150)

		RenderDebugVector(pos, mat.J * MovementLength, Vector4(0, 0, 1, 1))
		Draw2DText(pos, string.format("Translation direction: %.2f m", MovementLength / 100), Vector4(0, 0, 1, 1), true)
	end
end

function SaveGizmos()
	return {
		StartDelay = StartDelay
	}
end

function UpdatePostMotion()
	if this.ButtonsInternal then
		_EngineFuncs[286](this.SceneMediaIndex)
	end

	TestRebound()
end

function InitSequence()
	this.TimeOpening = this.TimeOpening or 2
	this.TimeOpened = this.TimeOpened or 0.5
	this.TimeClosing = this.TimeClosing or 0.5
	this.TimeClosed = this.TimeClosed or 5
	Sequence = {
		{
			"Opening",
			this.TimeOpening
		},
		{
			"IdleOpen",
			this.TimeOpened
		},
		{
			"Closing",
			this.TimeClosing
		},
		{
			"IdleClose",
			this.TimeClosed
		}
	}
	SeqStartTime = {}
	SeqDuration = 0

	for i, params in pairs(Sequence) do
		local state, duration = table.unpack(params)
		Sequence[i] = {
			state,
			duration * 1000
		}
		SeqStartTime[i] = SeqDuration
		SeqDuration = SeqDuration + duration * 1000
		SeqStartTime[i + 1] = SeqDuration
	end
end

local function binsearch(t, val)
	local iStart = 1
	local iEnd = #t

	while iEnd - iStart > 1 do
		local iMid = math.floor((iStart + iEnd) * 0.5)

		if val < t[iMid] then
			iEnd = iMid
		else
			iStart = iMid
		end
	end

	return iStart
end

function UpdateAI()
	ImpactAnalysis()

	if this.SoundDummyName then
		_EngineFuncs[286](this.SceneMediaIndex)

		local soundMatrix = _EngineFuncs[285](this.SceneMediaIndex, SoundDummyID)

		_CScript.S09070326096332005113306202349857039842514(this.SndID, soundMatrix.T, soundMatrix.I)
	end

	if NetProxy.StartTime then
		SeqTime = _CScript.S06610442268839753174928102349857039842() - NetProxy.StartTime

		if SeqTime >= 0 then
			local t = SeqTime % SeqDuration
			local iState = binsearch(SeqStartTime, t)
			local stateStartTime = SeqStartTime[iState]
			local state, stateDuration = table.unpack(Sequence[iState])
			StateTime = t - stateStartTime
			StateRatio = StateTime / stateDuration
			CurrentSeqState = state

			StateUpdate.Main()
		end
	end
end

function OnGameStart()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		NetProxy.StartTime = _CScript.S06610442268839753174928102349857039842() + StartDelay * 1000
	end
end

function OnTriggedToStart()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		NetProxy.StartTime = _CScript.S06610442268839753174928102349857039842()
	end
end

local MovingStates = {
	Rebound = true,
	Opening = true,
	Closing = true
}

function TestRebound()
	local state = GetState("OpenClose")

	if MovingStates[state] and UpdateCrush(0) then
		doRebound()
	end
end

function _doRebound()
	ReboundPreviousState = GetState("OpenClose")

	SetState("Main", "Rebound")
end

function doRebound()
	_EngineFuncs[156](-1, this.NetID, "_doRebound")
	_doRebound()
end

function _DoTrigger(trigTime, restartTime, trigRatio)
	RestartTime = restartTime

	SetState("Main", "Trigged", {
		trigTime,
		trigRatio
	})
end

function _DoRestart()
	SetState("Main", "Restart")
end

function DoTrigger()
	if IsInStates("Main", "Trigged", "Wait") then
		_EngineFuncs[156](-1, this.NetID, "_DoRestart")
		_DoRestart()
	else
		local restartTime = SeqTime
		local trigTime = _CScript.S06610442268839753174928102349857039842()
		local trigRatio = Ratio

		_EngineFuncs[156](-1, this.NetID, "_DoTrigger", trigTime, restartTime, trigRatio)
		_DoTrigger(trigTime, restartTime, trigRatio)
	end
end

function DoAbsrobRebound()
	return false
end

function SequenceEnter()
	OpenAllButtons()
end

function SequenceUpdate()
	SetState("OpenClose", CurrentSeqState)
	StateUpdate.OpenClose()
end

function TriggedEnter(params)
	StateStartTime, TrigRatio = table.unpack(params)

	Animate(TrigRatio)
	CloseAllButtons()
end

function TriggedUpdate()
	if _CScript.S06610442268839753174928102349857039842() - StateStartTime > 1000 then
		SetState("Main", "Wait")
	end
end

function TriggedExit()
	StateStartTime = StateStartTime + 1000

	OpenAllButtons()
end

function WaitEnter()
	_EngineFuncs[349]("wait")
end

function WaitUpdate()
	if _CScript.S06610442268839753174928102349857039842() - StateStartTime > 2000 then
		SetState("Main", "Restart")
	end
end

function WaitExit()
	return
end

function RestartEnter()
	return
end

function RestartUpdate()
	NetProxy.StartTime = _CScript.S06610442268839753174928102349857039842() - RestartTime

	SetState("Main", "Sequence")
end

function ReboundEnter()
	CloseAllButtons()
	PlaySound("Play_Gpe_CrushingDoor_Stuck_Lp_Gen")

	ReboundRatio = StateRatio
	ReboundState = ReboundPreviousState == "Closing" and "Opening" or "Closing"
end

function ReboundUpdate()
	ReboundRatio = ReboundRatio * 0.95
	local ratio = ReboundRatio^2

	if ReboundState == "Opening" then
		ratio = 1 - ratio
	end

	Animate(ratio)

	if ReboundRatio < 0.01 then
		SetState("Main", "WaitSync")
	end
end

function ReboundExit()
	OpenAllButtons()
	PlaySound("Stop_Gpe_CrushingDoor_Stuck_Lp_Gen")
end

function WaitSyncEnter()
	WaitSyncState = ReboundState == "Opening" and "Closing" or "Opening"
end

function WaitSyncUpdate()
	if CurrentSeqState == WaitSyncState then
		SetState("Main", "Sequence")
	end
end

function IdleOpenEnter()
	Ratio = 1

	Animate(Ratio)
end

function IdleOpenUpdate()
	return
end

function OpeningEnter()
	Ratio = TrigRatio or 0

	PlaySound(Snd_Start)
end

function OpeningUpdate()
	Ratio = StateRatio^Power

	if TrigRatio then
		Ratio = TrigRatio + (Ratio - TrigRatio)^2 / (1 - TrigRatio)
	end

	Animate(Ratio)
end

function OpeningExit()
	TrigRatio = nil

	if Snd_Stop then
		PlaySound(Snd_Stop)
	end
end

function ClosingEnter()
	Ratio = TrigRatio or 1

	PlaySound(Snd_Start)
end

function ClosingUpdate()
	Ratio = 1 - StateRatio^Power

	if TrigRatio then
		Ratio = TrigRatio - (TrigRatio - Ratio)^2 / TrigRatio
	end

	Animate(Ratio)
end

function ClosingExit()
	TrigRatio = nil

	if Snd_Stop then
		PlaySound(Snd_Stop)
	end
end

function IdleCloseEnter()
	Ratio = 0

	Animate(Ratio)
end

function IdleCloseUpdate()
	return
end

function InitMove()
	local minduration = math.min(this.TimeOpening, this.TimeClosing) * 1000
	local movementTypeToPower = {
		LINEAR = 1,
		PAF = 2
	}
	MovementLength = this.MovementLength or 100
	RotationAmplitude = this.RotationAmplitude
	Power = movementTypeToPower[this.Movement or "LINEAR"]

	if RotationAmplitude then
		MaxSpeed = this.RotationAmplitude / minduration
		Animate = SetRot
	else
		MaxSpeed = this.MovementLength / minduration
		Animate = SetPos
	end

	LastValue = 0
end

function SetPos(ratio)
	local dist = ratio * MovementLength
	local mat = this.Matrix:Clone()
	mat.T = mat.T + dist * mat.J

	_CScript.S057512272238863141458702023498570398425(this.MotionID, mat)

	local speed = math.abs(dist - LastValue) / _CScript.S0920048163272665575829650234985703984()

	_CScript.S090802837791674067141196023498570398(this.SndID, Rtcp_Speed, 100 * math.min(1, speed / MaxSpeed))

	LastValue = dist
end

function SetRot(ratio)
	local rotation = ratio * RotationAmplitude
	local mat = _FFILocalFuncs[153](this.Matrix:Clone(), "K", 2 * math.pi * rotation / 360)

	_CScript.S057512272238863141458702023498570398425(this.MotionID, mat)

	local speed = math.abs(rotation - LastValue) / _CScript.S0920048163272665575829650234985703984()

	_CScript.S090802837791674067141196023498570398(this.SndID, Rtcp_Speed, 100 * math.min(1, speed / MaxSpeed))

	LastValue = rotation
end
