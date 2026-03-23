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

function PreloadAI()
	MAN_PLAYER_INFO = MEDIA_Preload(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
end

function InitAI(object)
	this = object

	AddInput("Previous", OnPreviousNodeConnected, "reference")
	AddOutput("Next", "reference")
	AddInput("ResumeAllNodes", OnResumeAllNodes)
	AddInput("PauseAllNodes", OnPauseAllNodes)
	_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 5, Vector4(0, 0, 0, 0))
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](201, "OnMapLoaded")
end

PreviousNodeLUA = nil

function OnPreviousNodeConnected(lua)
	PreviousNodeLUA = lua
end

function StopAllNodes(StopAtLast)
	if StopAtLast and IsLastNode then
		return
	else
		StopAtLast = true
	end

	_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 5, Vector4(0, 0, 0, 0))

	Color.w = this.TransparencyMin

	_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 4, Color)

	if PreviousNodeLUA then
		_EngineFuncs[356](PreviousNodeLUA, "StopAllNodes", StopAtLast)
	end
end

NextNodeLUA = nil
LastNodeLUA = nil

function SetNextNodeLUA(NextNode, LastNode)
	NextNodeLUA = NextNode
	LastNodeLUA = LastNode

	if PreviousNodeLUA then
		_EngineFuncs[356](PreviousNodeLUA, "SetNextNodeLUA", _CScript.S03770792633994897650922102349857039842514(), LastNodeLUA)
	else
		_EngineFuncs[356](LastNodeLUA, "SetFirstNodeLUA", _CScript.S03770792633994897650922102349857039842514())
		StartPulse()
	end
end

function SetFirstNodeLUA(FirstNode)
	NextNodeLUA = FirstNode
end

Color = nil
PULSE_TIME = 1000
Timer = -1
PulseTime = 1000
PulseIntensity = 1
PauseTime = 0
STATE_PULSING = 0
STATE_PAUSING = 1
STATE_OFF = 2
CurrentState = STATE_PULSING

function StartPulse(_Intensity, _Time, _PauseTime)
	PulseIntensity = this.Intensity or 1
	PulseTime = this.PulseTime or 1000
	Timer = PulseTime

	if IsLastNode then
		PauseTime = this.LastPauseTime or 0
	else
		PauseTime = this.PauseTime or 0
	end

	CurrentState = STATE_PULSING
end

function OnMapLoaded()
	Color = this.Color

	if not Color then
		local teamMedia = nil

		if _CScript.S06701413753424859944311602349857039() then
			teamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", 6)
		else
			teamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", PID_GetRealLocalPlayerID())
		end

		Color = teamMedia.ArrowColor
	end

	_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 4, Color)

	IsLastNode = OutputsDesc.Next[1] == nil

	if IsLastNode then
		if PreviousNodeLUA then
			_EngineFuncs[356](PreviousNodeLUA, "SetNextNodeLUA", _CScript.S03770792633994897650922102349857039842514(), _CScript.S03770792633994897650922102349857039842514())
		else
			StartPulse()
		end
	end
end

function OnResumeAllNodes()
	return
end

function OnPauseAllNodes()
	return
end

function UpdateAI()
	if CurrentState == STATE_PULSING then
		if Timer >= 0 then
			Timer = Timer - _CScript.S0920048163272665575829650234985703984()
			local nT = math.min(math.max(0, 1 - Timer / PulseTime), 1)
			local pulse = 1

			if this.Mode == 0 then
				pulse = PulseIntensity * math.sin(nT * math.pi)
			elseif this.Mode == 1 then
				pulse = PulseIntensity * math.sin(nT * math.pi * 0.5)
			end

			_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 5, Vector4(0, 0, 0, pulse))

			Color.w = math.min(math.max(this.TransparencyMin, pulse), 1)

			_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 4, Color)

			if Timer < 0 then
				CurrentState = STATE_PAUSING
				Timer = PauseTime
			end
		end
	elseif CurrentState == STATE_PAUSING then
		if Timer >= 0 then
			Timer = Timer - _CScript.S0920048163272665575829650234985703984()

			if Timer < 0 then
				if IsLastNode then
					StopAllNodes()

					CurrentState = STATE_OFF
					Timer = this.OffTime or 0
				else
					_EngineFuncs[356](NextNodeLUA, "StartPulse")
				end
			end
		end
	elseif CurrentState == STATE_OFF and Timer >= 0 then
		Timer = Timer - _CScript.S0920048163272665575829650234985703984()

		if Timer < 0 then
			if NextNodeLUA then
				_EngineFuncs[356](NextNodeLUA, "StartPulse")
			else
				StartPulse()
			end
		end
	end
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandGrabbed(hand)
	NET_SetMasterPrio(10)
end
