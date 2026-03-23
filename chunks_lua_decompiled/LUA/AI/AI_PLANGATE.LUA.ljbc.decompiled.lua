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
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")

MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_FADE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FADE.LUA")

function PreloadAI(object)
	this = object
	FogGate = MEDIA_Preload(this.FBX .. "[" .. this.NetName .. "]UNIC")
	ManDialogBoxes = MEDIA_Preload(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
end

function InitAI(object)
	this = object

	AddInput("SplineWay", OnSpline, "reference")
	AddInput("Show", OnShow)
	OnInputLinked("Show", OnShowLinked)
	AddInput("Hide", OnHide)
	AddOutput("SuccessGate")
	AddOutput("FailGate")
	AddOutput("SuccessAll")

	this.NbGates = this.NbGates or 2
	this.Radius = this.Radius or 200
	this.Scale = this.Scale or 1
	this.Radius = this.Radius * this.Scale
	this.ColorMovingGate = this.ColorMovingGate or Vector4(0, 0.002, 0, 0)
	InitialGate = 1

	AddThisPropertyFloat("NbGates", Vector4(2, 20, 1))

	FeedbackObjectIndex = _EngineFuncs[272](this.SceneMediaIndex, this.FeedbackObjectName)

	_CScript.S081711314575663194671414023498570(FogGate)
	_FFILocalFuncs[103](FogGate, this.Object, false)

	GateObjectRank = {
		this.Object
	}
	FeedbackObjectRank = {
		FeedbackObjectIndex
	}
	MatFromObjToFeedback = _EngineFuncs[285](this.SceneMediaIndex, FeedbackObjectIndex) * _FFILocalFuncs[159](_EngineFuncs[285](this.SceneMediaIndex, this.Object))

	_FFILocalFuncs[103](this.SceneMediaIndex, FeedbackObjectRank[1], true)

	for i = 2, this.NbGates do
		table.insert(GateObjectRank, _EngineFuncs[393](this.SceneMediaIndex, this.Object, 1, true))
		table.insert(FeedbackObjectRank, _EngineFuncs[393](this.SceneMediaIndex, FeedbackObjectIndex, 1))
		_FFILocalFuncs[103](this.SceneMediaIndex, FeedbackObjectRank[i], true)
	end

	_EngineFuncs[359](this.World, "WORLD_AI_DisplayScene", this.SceneId, false)

	this.SndID = _CScript.S089407029592557573503077023498570398(this.NetName)

	SetState(0, "Idle", 0.5)
	OnLuaEnd(function ()
		if IntelIndex then
			_EngineFuncs[356](MAN_INTEL, "UnregisterIntel", IntelIndex, 0)

			IntelIndex = nil
		end

		if LockMenuOffDone then
			_EngineFuncs[359](ManDialogBoxes, "MDB_LockMenuOff", "AI_PlanGate", false)

			LockMenuOffDone = nil
		end

		_EngineFuncs[356](MAN_FADE, "StopFade", "PLANGATE")
	end)
	LIB_Init()
	_EngineFuncs[377](202, "OnMapLoaded")
end

function OnShowLinked()
	InitialGate = 0
end

function OnShow()
	SetCurrentGate(1)
end

function SetCurrentGate(gate)
	if gate == CurrentGate then
		return
	end

	if IntelIndex then
		_EngineFuncs[356](MAN_INTEL, "UnregisterIntel", IntelIndex, 0)

		IntelIndex = nil
	end

	LastLength = Length * ((CurrentGate or 1) - 1) / (this.NbGates - 1)
	SelfIllum = 0.4
	CurrentGate = gate
	ColorRatio = 0

	if GateObjectRank[CurrentGate] then
		CurrentGateMat = _EngineFuncs[285](this.SceneMediaIndex, GateObjectRank[CurrentGate])
	end
end

function PlaceGate()
	if Spline then
		Length = _EngineFuncs[357](Spline, "GetSplineMaxLength")

		for i, gateObj in ipairs(GateObjectRank) do
			local dist = Length * (i - 1) / (this.NbGates - 1)
			local mat = _EngineFuncs[357](Spline, "GetSplineMat", dist) * this.Scale

			_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, gateObj, mat)
			_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, FeedbackObjectRank[i], MatFromObjToFeedback * mat)
		end

		SetCurrentGate(InitialGate)
	end
end

function OnHide()
	_CScript.S081711314575663194671414023498570(this.SceneMediaIndex)
end

function Fail()
	for i, gateFeedbackObj in ipairs(FeedbackObjectRank) do
		_FFILocalFuncs[213](this.SceneMediaIndex, gateFeedbackObj, 4, Vector4(1, 1, 1, 1))
		_FFILocalFuncs[213](this.SceneMediaIndex, gateFeedbackObj, 1, Vector4(0, 0, 0, 0))
		_FFILocalFuncs[213](this.SceneMediaIndex, GateObjectRank[i], 3, Vector4(0, 0, 0, 0))
	end

	SetCurrentGate(1)
end

function OnMapLoaded()
	MapLoaded = true

	PlaceGate()
	_EngineFuncs[377](100, "UpdateAI")
end

function OnSpline(lua)
	Spline = lua

	if MapLoaded then
		PlaceGate()
	end
end

function StartFogGate()
	FogGateRatio = 0
	FogGateMatrix = CurrentGateMat:Clone()
end

function GetMatExtrapoled(length)
	if Length < length then
		local mat = _EngineFuncs[357](Spline, "GetSplineMat", Length)
		mat.T = mat.T + mat.J * (length - Length)

		return mat
	else
		return _EngineFuncs[357](Spline, "GetSplineMat", length)
	end
end

function FogGateMatrixSpline(ratio)
	return GetMatExtrapoled(LastLength + ratio * 2000)
end

function FogGateMatrixStraight(matrix, ratio)
	local mat = matrix:Clone()
	mat.T = mat.T + mat.J * ratio * 2000

	return mat
end

function UpdateAI()
	if FogGateRatio then
		FogGateRatio = FogGateRatio + TIME_GetAI_DT() * 2

		if FogGateRatio > 1 then
			FogGateRatio = nil
		else
			local mat = FogGateMatrixSpline(FogGateRatio)
			mat.I = mat.I * (FogGateRatio * 1 + 1)
			mat.K = mat.K * (FogGateRatio * 1 + 1)

			_CScript.S08550122798525662615856702349857039842514(FogGate, this.Object, mat)
			AddFBXToScene_VolumetricFog(FogGate, this.ColorMovingGate * math.max(0, 1 - FogGateRatio))
		end
	end

	if not FeedbackObjectRank[CurrentGate] then
		return
	end

	SelfIllum = _CScript.S026414473385570074520150023498(SelfIllum, 0, TIME_GetAI_DT() * 10)

	_FFILocalFuncs[213](this.SceneMediaIndex, FeedbackObjectRank[CurrentGate], 4, Vector4(1, 1, 1, 0) * (1 - ColorRatio))
	_FFILocalFuncs[213](this.SceneMediaIndex, FeedbackObjectRank[CurrentGate], 1, ColorRatio * Vector4(0, 1, 0, 0))

	ColorRatio = math.min(1, ColorRatio + TIME_GetAI_DT() * 10)
	local color = _FFILocalFuncs[163](Vector4(0.1, 0.1, 1), _FFILocalFuncs[203](), SelfIllum / 0.4)

	for i = 1, CurrentGate do
		AddFBXToScene_Edge(this.SceneMediaIndex, 0, color, nil, 1, GateObjectRank[i])
	end

	UpdateState(0)
end

function CheckUpdate()
	local playerMat = _EngineFuncs[352](this.World, 33)
	PlayerPos = playerMat and playerMat.T:Clone()

	if PlayerPos then
		local workingMat = CurrentGateMat * 1 / this.Scale
		workingMat.T = workingMat.T - workingMat.J * this.AnticipateDistance
		local dot = (PlayerPos - workingMat.T) * workingMat.J
		PlayerProjectedPos = PlayerPos - workingMat.J * dot
		Dist = (PlayerProjectedPos - workingMat.T):Norm()

		if this.Debug then
			RenderDebugSphere(PlayerProjectedPos, 20, Vector4(1, 1, 1, 1))

			local mat = workingMat:Clone()
			mat.I = mat.I * this.Radius
			mat.K = mat.K * this.Radius

			if Dist < this.Radius then
				RenderDebugCylinder(mat, Vector4(0, 1, 0, 0))
			else
				RenderDebugCylinder(mat, Vector4(1, 0, 0, 0))
			end
		end

		if dot > 0 then
			_CScript.S09070326096332005113306202349857039842514(this.SndID, CurrentGateMat.T, CurrentGateMat.J)

			if Dist < this.Radius then
				StartFogGate()
				SetCurrentGate(CurrentGate + 1)
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_Gate_Success")

				if this.NbGates < CurrentGate then
					CallOutput("SuccessAll")
				else
					CallOutput("SuccessGate")
				end
			else
				SetState(0, "FadeToBlack")
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_Gate_Lose")
			end
		end
	end
end

function IdleEnter(duration)
	NoCheck = duration
end

function IdleUpdate()
	if NoCheck then
		NoCheck = NoCheck - TIME_GetAI_DT()

		if NoCheck <= 0 then
			NoCheck = nil
		end
	else
		SetState(0, "Check")
	end
end

function FadeToBlackEnter()
	_EngineFuncs[359](ManDialogBoxes, "MDB_LockMenuOff", "AI_PlanGate", true)

	LockMenuOffDone = true

	_EngineFuncs[356](MAN_FADE, "FadeTo", 1, 1000, "PLANGATE", "OnFadeToBlackFinished", _CScript.S03770792633994897650922102349857039842514())
end

function FadeToBlackUpdate()
	return
end

function OnFadeToBlackFinished()
	SetState(0, "Black")
end

function BlackEnter()
	Fail()
	CallOutput("FailGate")

	Timer = 1
end

function BlackUpdate()
	Timer = Timer - TIME_GetAI_DT()

	if Timer <= 0 then
		SetState(0, "FadeBack")
	end
end

function FadeBackEnter()
	_EngineFuncs[356](MAN_FADE, "FadeTo", 0, 1000, "PLANGATE", "OnFadeBackFinished", _CScript.S03770792633994897650922102349857039842514())
end

function FadeBackUpdate()
	return
end

function OnFadeBackFinished()
	_EngineFuncs[359](ManDialogBoxes, "MDB_LockMenuOff", "AI_PlanGate", false)

	LockMenuOffDone = nil

	SetState(0, "Check")
end

function DrawEditor()
	PlaceGate()

	for i, gateObj in ipairs(GateObjectRank) do
		local dist = Length * (i - 1) / (this.NbGates - 1)
		local mat = _EngineFuncs[357](Spline, "GetSplineMat", dist)
	end
end
