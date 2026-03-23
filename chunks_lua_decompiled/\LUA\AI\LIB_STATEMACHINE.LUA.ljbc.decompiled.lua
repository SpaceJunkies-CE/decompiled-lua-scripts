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

dofile(".\\LUA\\TOOLS.LUA")

StateUpdate = {}
CurrentState = {}
CurrentTrack = nil
CurrentTrackChange = {}

function SetStateInternal(track, state, params)
	if CurrentState[track] ~= state then
		CurrentTrack = track

		if CurrentState[track] then
			local str = CurrentState[track] .. "Exit"

			if _G[str] then
				_G[str]()
			end
		end

		CurrentState[track] = state
		str = CurrentState[track] .. "Enter"

		if _G[str] then
			_G[str](params)
		end

		CurrentTrackChange[track] = _G[CurrentState[track] .. "ChangeState"]
		StateUpdate[track] = _G[CurrentState[track] .. "Update"]
	end
end

function SetNetStateInternal(track, state, params)
	if StateNetDefault == not StateNetException[track] then
		NetProxy.State[track] = state
		NetProxy.StateParams[track] = params
	end

	SetStateInternal(track, state, params)
end

SetState = SetStateInternal

function UpdateState(track)
	CurrentTrack = track

	StateUpdate[track]()
end

function GetState(track)
	return CurrentState[track]
end

function GetCurrentTrack()
	return CurrentTrack
end

function DoesTrackExist(track)
	return CurrentState[track] ~= nil
end

function IsInStates(track, ...)
	local curState = CurrentState[track]

	for _, state in ipairs({
		...
	}) do
		if curState == state then
			return true
		end
	end
end

function OnReceiveDataState(ObjectID, SentTime)
	for track, state in pairs(NetProxy.State) do
		if CurrentState[track] ~= state then
			SetStateInternal(track, state, NetProxy.StateParams[track])
		end
	end

	OnReceiveDataOLD(ObjectID, SentTime)
end

function SetStateNetMode(...)
	local vararg = {
		...
	}
	SetState = SetNetStateInternal
	NetProxy.State = {}
	NetProxy.StateParams = {}
	OnReceiveDataOLD = OnReceiveData
	OnReceiveData = OnReceiveDataState

	if #vararg > 0 then
		StateNetException = Set(...)
		StateNetDefault = false
	else
		StateNetDefault = true
		StateNetException = {}
	end
end

function SetStateOffline(...)
	StateNetException = Set(...)
end

function DisplayDebugStateInfo(txtSize, noZtest)
	local matrix = this.MotionID and _FFILocalFuncs[78](this.MotionID) or this.Matrix
	local str = ""

	for track, state in pairs(CurrentState) do
		str = str .. "TRACK " .. track .. " = " .. state .. "\n"
	end

	txtSize = txtSize or 0.2
	noZtest = noZtest and {
		Center = true,
		NoZ = true
	} or {
		Center = true
	}

	RenderDebugText(matrix.T - matrix.K * 40, str, txtSize, Vector4(1, 1, 1, 1), 0, noZtest)
end

function CheckTrackChange(track, ...)
	if CurrentTrackChange[track] then
		if StateNetDefault == not StateNetException[track] then
			if _CScript.S06640856874094908125333102349857039842(this.NetID) then
				CurrentTrackChange[track](...)
			end
		else
			CurrentTrackChange[track](...)
		end
	end
end

SequenceInfos = {}

function UpdateSequenceAndGetRatio()
	local seqInfos = SequenceInfos[CurrentTrack]

	if seqInfos.CurrentStateIndex then
		if seqInfos.CurrentState ~= CurrentState[CurrentTrack] then
			seqInfos.CurrentState = CurrentState[CurrentTrack]
			seqInfos.TrackStart = _CScript.S09231836102136961342571202349857039() / 1000
		end

		local ratio = (_CScript.S09231836102136961342571202349857039() / 1000 - seqInfos.TrackStart) / seqInfos.StateList[seqInfos.CurrentStateIndex].Duration

		if ratio >= 1 then
			seqInfos.CurrentStateIndex = seqInfos.CurrentStateIndex + 1
			local state = seqInfos.StateList[seqInfos.CurrentStateIndex].State

			if state then
				SetState(CurrentTrack, state)
			else
				seqInfos.CurrentStateIndex = nil
			end
		end

		return ratio
	end
end

function PlaySequence(track, seq)
	local seqInfos = {
		CurrentStateIndex = 1,
		StateList = seq,
		Track = track
	}
	SequenceInfos[track] = seqInfos

	SetState(track, seqInfos.StateList[seqInfos.CurrentStateIndex].State)
end
