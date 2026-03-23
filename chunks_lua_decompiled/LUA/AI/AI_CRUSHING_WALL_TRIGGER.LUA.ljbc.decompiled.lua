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
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_CRUSHING.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_BUTTONS.LUA")

MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")

function AddImpulse(impulse, hitpoint, body)
	return
end

function PreloadAI(object)
	PreloadDecals(object)

	return MediasToPreload
end

MovementTypeToPower = {
	LINEAR = 1,
	PAF = 2
}
local MovingStates = {
	ReboundClose = true,
	Opening = true,
	Closing = true,
	ReboundOpen = true,
	IdleClose = true
}

function InitAI(object)
	this = object

	LUA_AddFlags(128)
	InitMotion()
	_CScript.S05971493582223676467391502349857039842514(this.MotionID, true)
	InitDetector()
	InitNetworkSimple()

	Snd_Start = this.SndStart or "Play_Gpe_CrushingDoor_Lp_Gen"
	Snd_Stop = this.SndStop ~= "" and (this.SndStop or "Stop_Gpe_CrushingDoor_Lp_Gen")
	Rtcp_Speed = this.RtpcSpeed or "RTPC_Gpe_CrushingWall_Speed"
	SoundDummyID = this.SoundDummyName and _EngineFuncs[272](this.SceneMediaIndex, this.SoundDummyName)

	_EngineFuncs[356](MANOCCLUSOUND, "OcclusionRegister", this.LUAMediaIndex)

	Power = MovementTypeToPower[this.Movement or "LINEAR"]

	InitMoveBlock()
	InitPairing()
	InitLights()
	InitDecals()
	AddOutput("Trigged")
	AddInput("CloseButtons", CloseButtonFromInput)
	AddInput("OpenButtons", OpenButtonFromInput)

	if this.DoNotClose then
		MovingStates.IdleClose = nil
	end

	if InitButtons(StartAI) then
		StartAI()
	end
end

function StartAI()
	InitOpenClose()
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")

	if ShouldBeClosed then
		CloseButtonFromInput()
	end
end

function DrawEditor()
	if this.MovementLength then
		local mat = _FFILocalFuncs[78](this.MotionID)
		local pos = mat.T + mat * Vector4(100, -200, 150)

		RenderDebugVector(pos, mat.J * this.MovementLength, Vector4(0, 0, 1, 1))
		Draw2DText(pos, string.format("Translation direction: %.2f m", this.MovementLength / 100), Vector4(0, 0, 1, 1), true)
	end
end

function UpdateAI()
	ImpactAnalysis()
	StateUpdate.OpenClose()
	UpdateLights()
end

function UpdatePostMotion()
	_EngineFuncs[286](this.SceneMediaIndex)

	if SoundDummyID then
		local sndmat = _EngineFuncs[285](this.SceneMediaIndex, SoundDummyID)

		_CScript.S09070326096332005113306202349857039842514(this.SndID, sndmat.T, sndmat.I)
	end

	UpdateDecals()
	TestRebound()
end

function InitPairing()
	AddInput("Linked", OnLinked, "reference")
	AddOutput("Me", "reference")
end

function OnLinked(lua)
	PairedDoor = lua
	HaveADoorLinked = true

	_EngineFuncs[359](lua, "OnLinkedReverse", this.LUAMediaIndex)
end

function OnLinkedReverse(lua)
	PairedDoor = lua
end

function CloseButtonFromInput(dontDoItOnPaired)
	ShouldBeClosed = true

	if IsInStates("OpenClose", StartState) then
		CloseAllButtons()

		if not dontDoItOnPaired and PairedDoor then
			_EngineFuncs[356](PairedDoor, "CloseButtonFromInput", true)
		end
	end
end

function OpenButtonFromInput(dontDoItOnPaired)
	if IsInStates("OpenClose", StartState) then
		OpenAllButtons()

		if not dontDoItOnPaired and PairedDoor then
			_EngineFuncs[356](PairedDoor, "OpenButtonFromInput", true)
		end
	end
end

function DoStartSequence(sequenceDuration)
	SetState("OpenClose", "TriggedSequence", sequenceDuration)
end

function DoTrigger(id)
	_EngineFuncs[156](-1, this.NetID, "_DoTrigger", id, CurrentOrigin)
	_DoTrigger(id)
end

function _DoTrigger(id, origin)
	CurrentButtonDirID = id

	if not PairedDoor then
		local mat = GetButtonGmat(id)

		SetMoveDir(mat)
	end

	UpdateOrigin(origin)
	SetState("OpenClose", "Trigged")

	if PairedDoor then
		_EngineFuncs[356](PairedDoor, "PairedDoTrigger")
	end
end

function PairedDoTrigger()
	IlluminateAllButtons()
	SetState("OpenClose", "Trigged")
end

local ToReboundState = {
	Closing = "ReboundOpen",
	ReboundClose = "ReboundOpen",
	Opening = "ReboundClose",
	IdleOpen = "ReboundClose",
	ReboundOpen = "ReboundClose",
	IdleClose = "ReboundOpen"
}

function TestRebound()
	local dorebound = false
	local state = GetState("OpenClose")

	if MovingStates[state] and (UpdateCrush(0) or not this.doNotDetectBlock and BlockDetector and TestIsBlocked()) then
		local reboundState = ToReboundState[state]

		if reboundState then
			_EngineFuncs[349](state, reboundState)
			SetState("OpenClose", reboundState)

			if PairedDoor then
				_EngineFuncs[356](PairedDoor, "PairedDoRebound", reboundState)
			end

			_EngineFuncs[156](-1, this.NetID, "ReboundAskedFromPeer", reboundState, CurrentButtonDirID, CurrentOrigin)

			dorebound = true
		end
	end

	if not dorebound then
		MoveRatioBeforeRebound = MoveRatio
	end
end

function ReboundAskedFromPeer(askedReboundState, buttonDirID, origin)
	local state = GetState("OpenClose")

	if not PairedDoor then
		local mat = GetButtonGmat(buttonDirID)

		SetMoveDir(mat)
	end

	UpdateOrigin(origin)

	if ToReboundState[state] == askedReboundState then
		SetState("OpenClose", askedReboundState)

		if PairedDoor then
			_EngineFuncs[356](PairedDoor, "PairedDoRebound", askedReboundState)
		end
	end
end

function PairedDoRebound(reboundState)
	SetState("OpenClose", reboundState)
end

local StartTime, StateRatio = nil

function InitOpenClose()
	TriggeredState = this.TriggeredState or "Opening"
	StayIdleOpened = this.FreeMovement or TriggeredState == "Closing"
	StayIdleClosed = this.FreeMovement or TriggeredState == "Opening"
	StartState = TriggeredState == "Opening" and "IdleClose" or "IdleOpen"

	SetState("OpenClose", StartState)
end

function PlaySound(snd)
	local playerMat = _EngineFuncs[352](this.World, 4) or Matrix()

	if not HaveADoorLinked or (MvtRefMat.T - playerMat.T):Norm() < 2000 then
		_CScript.S089911207579056319704596023498570(this.SndID, snd)
	end
end

function ReboundOpenEnter()
	MoveRatioRebound = MoveRatioBeforeRebound
	MoveRatio = MoveRatioRebound

	MoveBlock(MoveRatio)
	PlaySound("Play_Gpe_CrushingDoor_Stuck_Lp_Gen")

	StartTime = _CScript.S06610442268839753174928102349857039842() * 0.001
	IsTriggedDecal = false

	CloseAllButtons()
end

function ReboundOpenUpdate()
	StateRatio = (_CScript.S06610442268839753174928102349857039842() * 0.001 - StartTime) / 0.5
	MoveRatio = 1 - (1 - MoveRatioRebound) * 0.9^(StateRatio^Power * 90)

	MoveBlock(MoveRatio)

	if StateRatio >= 1 then
		SetState("OpenClose", "IdleOpen")
	end
end

function ReboundOpenExit()
	PlaySound("Stop_Gpe_CrushingDoor_Stuck_Lp_Gen")

	StartTime = StartTime + 0.5
end

ReboundCloseEnter = ReboundOpenEnter

function ReboundCloseUpdate()
	StateRatio = (_CScript.S06610442268839753174928102349857039842() * 0.001 - StartTime) / 0.5
	MoveRatio = MoveRatioRebound * 0.9^(StateRatio^Power * 90)

	MoveBlock(MoveRatio)

	if StateRatio >= 1 then
		SetState("OpenClose", "IdleClose")
	end
end

ReboundCloseExit = ReboundOpenExit

function TriggedSequenceEnter(duration)
	MoveRatio = TriggeredState == "Opening" and 0 or 1

	MoveBlock(MoveRatio)

	StartTime = _CScript.S06610442268839753174928102349857039842() * 0.001
	SequenceDuration = duration
end

function TriggedSequenceUpdate()
	StateRatio = (_CScript.S06610442268839753174928102349857039842() * 0.001 - StartTime) / SequenceDuration

	if StateRatio >= 1 then
		SetState("OpenClose", "Penalty")
	end
end

function TriggedSequenceExit()
	StartTime = StartTime + SequenceDuration
end

function PenaltyEnter()
	CloseAllButtons()
	PlaySound("Play_Gpe_EyeButton_Activated_Wrong")
end

function PenaltyUpdate()
	StateRatio = (_CScript.S06610442268839753174928102349857039842() * 0.001 - StartTime) / 1

	if StateRatio >= 1 then
		SetState("OpenClose", StartState)
	end
end

function PenaltyExit()
	StartTime = StartTime + 1
end

function TriggedEnter()
	MoveRatio = TriggeredState == "Opening" and 0 or 1

	MoveBlock(MoveRatio)
	PlaySound("Play_Gpe_Button_TargetSwitch")

	StartTime = _CScript.S06610442268839753174928102349857039842() * 0.001
	TriggedLightOn = true

	CallOutput("Trigged")
end

function TriggedUpdate()
	StateRatio = (_CScript.S06610442268839753174928102349857039842() * 0.001 - StartTime) / 0.2

	if StateRatio >= 1 then
		SetState("OpenClose", TriggeredState)
	end
end

function TriggedExit()
	CloseAllButtons()

	IsTriggedDecal = true
	StartTime = StartTime + 0.2
end

function OpeningEnter()
	MoveRatio = 0

	if StayIdleOpened then
		TriggedLightOn = true
	end

	if Snd_Start then
		PlaySound(Snd_Start)
	end
end

function OpeningUpdate()
	StateRatio = (_CScript.S06610442268839753174928102349857039842() * 0.001 - StartTime) / this.TimeOpening
	MoveRatio = StateRatio^Power

	MoveBlock(MoveRatio)

	if StateRatio >= 1 then
		SetState("OpenClose", "IdleOpen")
	end
end

function OpeningExit()
	if Snd_Stop then
		PlaySound(Snd_Stop)
	end

	TriggedLightOn = false
	StartTime = StartTime + this.TimeOpening
end

function IdleOpenEnter()
	MoveRatio = 1

	MoveBlock(MoveRatio)

	if StayIdleOpened then
		UpdateOrigin()

		IsTriggedDecal = false

		OpenAllButtons()
	end
end

function IdleOpenUpdate()
	if not this.DoNotClose and not StayIdleOpened then
		StateRatio = (_CScript.S06610442268839753174928102349857039842() * 0.001 - StartTime) / this.TimeOpened

		if StateRatio >= 1 then
			SetState("OpenClose", "Closing")
		end
	end
end

function IdleOpenExit()
	if not StayIdleOpened then
		StartTime = StartTime + this.TimeOpened
	end
end

function ClosingEnter()
	MoveRatio = 1

	if StayIdleClosed then
		TriggedLightOn = true
	end

	if Snd_Start then
		PlaySound(Snd_Start)
	end
end

function ClosingUpdate()
	StateRatio = (_CScript.S06610442268839753174928102349857039842() * 0.001 - StartTime) / this.TimeClosing
	MoveRatio = 1 - StateRatio^Power

	MoveBlock(MoveRatio)

	if StateRatio >= 1 then
		SetState("OpenClose", "IdleClose")
	end
end

function ClosingExit()
	TriggedLightOn = false

	if Snd_Stop then
		PlaySound(Snd_Stop)
	end

	StartTime = StartTime + this.TimeClosing
end

function IdleCloseEnter()
	MoveRatio = 0

	MoveBlock(MoveRatio)

	if StayIdleClosed then
		UpdateOrigin()

		IsTriggedDecal = false

		OpenAllButtons()
	end
end

function IdleCloseUpdate()
	if not this.DoNotOpen and not StayIdleClosed then
		StateRatio = (_CScript.S06610442268839753174928102349857039842() * 0.001 - StartTime) / this.TimeClosed

		if StateRatio >= 1 then
			SetState("OpenClose", "Opening")
		end
	end
end

function IdleCloseExit()
	if not StayIdleClosed then
		StartTime = StartTime + this.TimeClosed
	end
end

local function doMove(mat, mvtValue, dmov)
	_CScript.S057512272238863141458702023498570398425(this.MotionID, mat)
	MoveDetector(mat)
	MoveAllButtons(mat)

	local speed = dmov / _CScript.S0920048163272665575829650234985703984()

	_CScript.S090802837791674067141196023498570398(this.SndID, Rtcp_Speed, 100 * math.min(speed / MaxSpeed, 1))

	LastMvtValue = mvtValue
end

function UpdateOrigin(value)
	if this.FreeMovement then
		CurrentOrigin = value or LastMvtValue
	end
end

function InitMoveBlock()
	local minduration = math.min(this.TimeOpening, this.TimeClosing) * 1000

	if this.RotationAmplitude then
		PivotDir = this.Matrix.K:Clone()
		PivotSign = 1
		MaxSpeed = this.RotationAmplitude / minduration
		CurrentOrigin = 0

		function SetMoveDir(buttonMat)
			if buttonMat then
				local mePos = _FFILocalFuncs[79](this.MotionID)
				local pivot = buttonMat.I^(buttonMat.T - mePos)
				PivotSign = PivotDir * pivot > 0 and 1 or -1
			end
		end

		function MoveBlock(ratio)
			ratio = math.min(math.max(0, ratio), 1)
			local angle = CurrentOrigin + ratio * this.RotationAmplitude * 2 * math.pi / 360 * PivotSign
			local mat = MvtRefMat:Clone()

			_EngineFuncs[303](mat, PivotDir * angle)

			local dangle = math.abs(angle - LastMvtValue)

			doMove(mat, angle, dangle)
		end
	else
		MvtDir = this.Matrix.J:Clone()
		MaxSpeed = this.MovementLength / minduration
		CurrentOrigin = Vector4()

		function SetMoveDir(buttonMat)
			if buttonMat then
				MvtDir = -buttonMat.I:Clone()
			end
		end

		function MoveBlock(ratio)
			ratio = math.min(math.max(0, ratio), 1)
			local translation = CurrentOrigin + ratio * this.MovementLength * MvtDir
			local mat = MvtRefMat:Clone()
			mat.T = mat.T + translation
			local dist = (translation - LastMvtValue):Norm()

			doMove(mat, translation, dist)
		end
	end

	MvtRefMat = _FFILocalFuncs[78](this.MotionID)
	LastMvtValue = CurrentOrigin
end

function InitLights()
	TriggedLightOn = false
	TriggedLight = TriggedLightOn and 1 or 0
	IsTriggedDecal = false
	TriggedNodes = toNodesIndexTable(this.TriggedNodes or {})
	local mediaId = this.SceneMediaIndex

	for _, node in ipairs(TriggedNodes) do
		_FFILocalFuncs[213](mediaId, node, 2, Vector4(0, 0, 0, 1))
	end

	TriggedDecals = {}

	for i, name in ipairs(this.TriggedDecals or {}) do
		TriggedDecals[i] = NameToDecal[name]
	end
end

function UpdateLights()
	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local imedia = this.SceneMediaIndex
	local tone = TONEMAP_GetStat() * 20
	local smooth = 0.9^dtfactor
	TriggedLight = TriggedLight * smooth + (TriggedLightOn and 1 or 0.12) * (1 - smooth)
	local pmap = Vector4(0, 0, 0, TriggedLight * tone)

	for _, index in ipairs(TriggedNodes) do
		_FFILocalFuncs[213](imedia, index, 3, pmap)
	end

	local smooth = 0.9^dtfactor

	UpdateButtonLights(imedia, tone, smooth)
end

function InitDetector()
	if this.FreeMovement and not this.doNotDetectBlock then
		BlockDetector = _FFILocalFuncs[68](this.MotionID)

		_CScript.S0606162006387041409085600234985703(BlockDetector, "blockdetector")

		local shapeIDS = {}

		for i = 2, _CScript.S05490240350825544126026302349857039842514(BlockDetector) do
			shapeIDS[_CScript.S0548105686626940524776540234985703984(BlockDetector, i)] = true
		end

		for shapeID in pairs(shapeIDS) do
			_CScript.S06141570162506374287139302349857039842(shapeID)
		end

		_CScript.S05971493582223676467391502349857039842514(BlockDetector, false)
		_EngineFuncs[212](BlockDetector, false)
	end
end

function MoveDetector(mat)
	if BlockDetector then
		_CScript.S057512272238863141458702023498570398425(BlockDetector, mat)
	end
end

function TestIsBlocked()
	local me = this.MotionID
	local colInfos = _EngineFuncs[213](BlockDetector)

	for _, info in ipairs(colInfos) do
		local col = info.MediaIndex

		if col ~= me and (_CScript.S05690214918219963317751702349857039(col) or _CScript.S05661396398764535823542302349857039842(col)) then
			local push = _FFILocalFuncs[64](BlockDetector, info.CurrentBodyLocalPoint):Normalize()
			local normal = info.ContactDirection

			if push * normal > 0.9 then
				return true
			end
		end
	end
end

Decals = {}
NameToDecal = {}

function PreloadDecals(this)
	for i, params in ipairs(this.LightDecals or {}) do
		local name, decalfbx, albedo, scale = table.unpack(type(params) == "table" and params or {
			params
		})
		local fbx = MEDIA_Preload(decalfbx .. "[" .. i .. _CScript.S03770792633994897650922102349857039842514() .. "].UNIC")
		albedo = Vector4(1, 1, 1, 1) - (albedo and albedo or Vector4(1, 1, 1, 0))
		albedo.w = 0
		Decals[i] = {
			wobble = 1,
			appear = 0,
			show = false,
			fbx = fbx,
			name = name,
			scale = scale or 1,
			albedo = albedo
		}
		NameToDecal[name] = Decals[i]
	end
end

function InitDecals()
	local mediaId = this.SceneMediaIndex
	local pmap = Vector4(1, 0, 0, 0)

	for i, decal in ipairs(Decals) do
		decal.pmap = pmap
		node = _EngineFuncs[272](mediaId, decal.name)
		mat = _EngineFuncs[285](mediaId, node)

		_CScript.S08550122798525662615856702349857039842514(decal.fbx, 0, mat)
		_CScript.S0778043732224618678276610234985703984251463252(mediaId, this.Object, decal.fbx, 0, true)

		decal.lmat = _FFILocalFuncs[19](decal.fbx, 0)

		_FFILocalFuncs[85](decal.fbx)
		_CScript.S0863045077501208287361270234985703984251(decal.fbx, 2, Vector4(1, 1, 1, 0))
	end
end

function UpdateDecals()
	local revol = 2 * math.pi * _CScript.S09231836102136961342571202349857039() * 0.001
	local smooth = 0.9

	for _, decal in ipairs(Decals) do
		local show = decal.show or IsTriggedDecal
		decal.appear = decal.appear * smooth + (show and 1 or 0) * (1 - smooth)
		local albedo = decal.albedo * decal.appear

		_CScript.S0863045077501208287361270234985703984251(decal.fbx, 0, albedo)

		decal.pmap.w = 0.035 * decal.appear

		_CScript.S0863045077501208287361270234985703984251(decal.fbx, 3, decal.pmap)

		local scale = decal.scale

		if decal.show then
			scale = (1 + 0.2 * decal.wobble * math.sin(4 * revol)) * scale
			decal.wobble = decal.wobble * 0.95
		else
			decal.wobble = 1
		end

		local mat = decal.lmat * scale

		_CScript.S07820705432242201647463702349857039842514632527(decal.fbx, 0, mat)
		AddFBXToScene_Decals(decal.fbx)
	end
end
