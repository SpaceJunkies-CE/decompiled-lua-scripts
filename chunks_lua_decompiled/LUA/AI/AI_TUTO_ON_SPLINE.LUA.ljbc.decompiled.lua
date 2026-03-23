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
dofile(".\\LUA\\AI\\LIB_EASING.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")

MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")
MAN_DIALOG_BOXES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
GlobalBubblesCount = 0

function NewBubbleInstance(bubbleData)
	local self = {}
	GlobalBubblesCount = GlobalBubblesCount + 1
	self.ReferentialMatrix = Matrix()
	self.DistOnSpline = nil
	self.BubbleData = bubbleData
	self.TriggerBoxSize = bubbleData.TriggerBoxSize
	self.SphereFbxPath = bubbleData.SphereFbxPath
	self.FbxScale = bubbleData.FbxScale
	self.ShowingDuration = bubbleData.ShowingDuration
	self.HidingDuration = bubbleData.HidingDuration
	self.BubbleID = nil
	self.MotionID = nil
	self.SndID = nil
	self.SphereMediaIndex = nil
	self.IsSphereReady = false
	self.ScaleFactor = 1
	self.BubbleState = -1
	self.StateTime = 0
	self.PickerNetId = nil
	self.PlayerInsideCount = 0
	self.IsValidated = false
	self.WarningRatio = 0
	self.PickingTimestamp = nil

	function self.OnTriggerEnter(motionList, luaList)
		local playerLua = _EngineFuncs[352](this.World, 44)

		if not playerLua then
			return
		end

		for _, lua in ipairs(luaList) do
			if lua == playerLua then
				if self.PlayerInsideCount == 0 then
					local playerNetId = _EngineFuncs[352](this.World, 2)

					self.HandlePickingEvent(false, playerNetId)
				end

				self.PlayerInsideCount = self.PlayerInsideCount + 1

				break
			end
		end
	end

	function self.OnTriggerExit(motionList, luaList)
		if not self.PickerNetId then
			return
		end

		local playerLua = _EngineFuncs[162](self.PickerNetId)

		for _, lua in ipairs(luaList) do
			if lua == playerLua then
				self.PlayerInsideCount = self.PlayerInsideCount - 1

				break
			end
		end
	end

	function self.Create()
		self.MotionID = _EngineFuncs[178](self.ReferentialMatrix, false, self.OnTriggerEnter, self.OnTriggerExit, 1)
		local shapeId = _CScript.S0634015610571084308541210234985703984251(self.MotionID, Vector4(), self.TriggerBoxSize)

		_FFILocalFuncs[37](shapeId, 4101)
		_CScript.S059506694240800257508524023498570398425(self.MotionID, false)

		self.SndID = _CScript.S089407029592557573503077023498570398("TutoOnSplineSnd:" .. _CScript.S03770792633994897650922102349857039842514() .. GlobalBubblesCount)

		_CScript.S09070326096332005113306202349857039842514(self.SndID, self.ReferentialMatrix.T, self.ReferentialMatrix.K)

		self.SphereMeshMediaIndex = _CScript.S04260337395015127791801002349857(self.SphereFbxPath .. "[" .. _CScript.S03770792633994897650922102349857039842514() .. GlobalBubblesCount .. "]UNIC")
	end

	function self.Destroy()
		_CScript.S0519022455702650213672750234985703984(self.MotionID)
		_CScript.S089514360032763546075073023498570398(self.SndID)
		_EngineFuncs[296](self.SphereMeshMediaIndex)

		self.MotionID = nil
		self.SndID = nil
		self.SphereMeshMediaIndex = nil
	end

	function self.SetBubbleState(bubbleState, stateParams)
		if bubbleState ~= self.BubbleState then
			if self.BubbleState == 1 then
				_CScript.S059506694240800257508524023498570398425(self.MotionID, false)
			elseif self.BubbleState == 0 then
				-- Nothing
			elseif self.BubbleState == 2 then
				-- Nothing
			end

			self.BubbleState = bubbleState
			self.StateTime = 0

			if self.BubbleState == 1 then
				_CScript.S059506694240800257508524023498570398425(self.MotionID, true)
				self.SetScaleFactor(1)
			elseif self.BubbleState == 0 then
				-- Nothing
			elseif self.BubbleState == 2 then
				-- Nothing
			elseif self.BubbleState == 3 then
				self.SetScaleFactor(0.01)
			end
		end
	end

	function self.UpdateBubbleState(dt)
		if self.BubbleState == -1 then
			return
		end

		if self.BubbleState == 0 then
			self.StateTime = self.StateTime + dt

			if self.StateTime < self.ShowingDuration then
				self.SetScaleFactor(EaseOutBack(self.StateTime, 0.01, 1, self.ShowingDuration))
			else
				self.SetBubbleState(1)
			end
		elseif self.BubbleState == 2 then
			self.StateTime = self.StateTime + dt

			if self.StateTime < self.HidingDuration then
				self.SetScaleFactor(EaseInOutCubic(self.HidingDuration - self.StateTime, 0.01, 1, self.HidingDuration))
			else
				self.SetBubbleState(3)
			end
		end
	end

	function self.HandlePickingEvent(fromNet, pickerNetId)
		if not fromNet then
			-- Nothing
		end

		local time = _CScript.S09231836102136961342571202349857039()

		if self.PickingTimestamp and time - self.PickingTimestamp < 300 then
			return
		end

		local pickerLua = _EngineFuncs[162](pickerNetId)
		local pickerMotionID = LUA_GetMotionID(pickerLua)
		local velocity = _FFILocalFuncs[65](pickerMotionID)
		local boostingDuration = TickBoostingDuration(pickerLua)
		self.PickerNetId = pickerNetId
		self.PickingTimestamp = time

		NotifyCurrentBubble(self.BubbleID, pickerLua)

		if not self.IsValidated then
			NotifyValidatedBubble(self.BubbleID, pickerLua)

			self.IsValidated = true
		end

		_CScript.S089911207579056319704596023498570(self.SndID, "Play_Sfx_DoorsWhoosh_PassBy")
		_CScript.S090802837791674067141196023498570398(self.SndID, "RTPC_DoorsWhoosh_PlayerSpeed", velocity:Norm() * 0.01)
		_CScript.S090802837791674067141196023498570398(self.SndID, "RTPC_DoorsWhoosh_BoostDuration", boostingDuration * 0.001)
	end

	function self.ResetActivity()
		self.PickerNetId = nil
		self.PlayerInsideCount = 0
		self.IsValidated = false
		self.WarningRatio = 0

		if self.IsSphereReady then
			_FFILocalFuncs[213](self.SphereMeshMediaIndex, 1, 1, Vector4())
		end
	end

	function self.UpdateState(dt)
		self.UpdateBubbleState(dt)

		if not self.IsSphereReady and _CScript.S0427097092706268675145110234985703984251(self.SphereMeshMediaIndex) then
			this.ObjectIndex = this.ObjectIndex or _EngineFuncs[272](self.SphereMeshMediaIndex, "Object")

			if this.ObjectIndex and this.ObjectIndex >= 0 then
				_FFILocalFuncs[103](self.SphereMeshMediaIndex, this.ObjectIndex, true)
			end

			_EngineFuncs[286](self.SphereMeshMediaIndex, self.ReferentialMatrix * self.FbxScale * self.ScaleFactor)

			local albedo = EaseOutCubic(self.WarningRatio, Vector4(), Vector4(1, -1, -1, 1), 1)

			_FFILocalFuncs[213](self.SphereMeshMediaIndex, 1, 1, albedo)

			self.IsSphereReady = true
		end
	end

	function self.SetWarningRatio(ratio)
		self.WarningRatio = ratio

		if self.IsSphereReady then
			local albedo = EaseOutCubic(self.WarningRatio, Vector4(), Vector4(1, -1, -1, 1), 1)

			_FFILocalFuncs[213](self.SphereMeshMediaIndex, 1, 1, albedo)
		end
	end

	function self.SetScaleFactor(scaleFactor)
		if scaleFactor ~= self.ScaleFactor then
			if self.IsSphereReady then
				_EngineFuncs[286](self.SphereMeshMediaIndex, self.ReferentialMatrix * self.FbxScale * self.ScaleFactor)
			end

			self.ScaleFactor = scaleFactor
		end
	end

	function self.UpdateMatrix()
		if self.BubbleState == -1 or self.BubbleState == 3 then
			return
		end

		if self.IsSphereReady then
			AddFBXToScene_Edge(self.SphereMeshMediaIndex, 0, Vector4(0.1, 0.1, 1), nil, 1)
		end
	end

	function self.IsReady()
		return self.IsSphereReady
	end

	return self
end

BubbleInstances = {}
SplineLength = 0
ShowingLength = -1
IsBoosting = false
BoostingUserLua = nil
StartBoostingTimestamp = nil
TickBoostingTimestamp = nil
WarningRatio = 0
CurrentBubbleID = nil
CurrentUserLua = nil
IsCompleted = false
ValidatedBubblesCount = 0
IsDead = false

function ResetActivity()
	IsBoosting = false
	BoostingUserLua = nil
	StartBoostingTimestamp = nil
	TickBoostingTimestamp = nil
	WarningRatio = 0
	CurrentBubbleID = nil
	CurrentUserLua = nil
	IsCompleted = false
	ValidatedBubblesCount = 0
	IsDead = false

	for _, v in ipairs(BubbleInstances) do
		v.ResetActivity()
	end
end

function GetIsCompleted()
	return IsCompleted
end

function OnReset()
	ResetActivity()
end

function PreloadAI(object)
	CAMERA = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")
	MAN_HOVER_UI = MEDIA_Preload(".\\LUA\\AI\\MAN_HOVER_UI.LUA")
	MANHUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")

	return MediasToPreload
end

function InitAI(object)
	this = object
	this.DistanceBeetweenBubbles = this.DistanceBeetweenBubbles or 500
	this.ShowingSpeedInCmBySec = this.ShowingSpeedInCmBySec or 1000
	this.BubbleShowingDuration = this.BubbleShowingDuration or 0.5
	this.BubbleHidingDuration = this.BubbleHidingDuration or 0.5
	this.FailureDistance = this.FailureDistance or 500
	this.WarningDistance = this.WarningDistance or 250
	this.TimeToAddOnCompleted = this.TimeToAddOnCompleted
	this.ScoreMultiplicatorToAddOnCompleted = this.ScoreMultiplicatorToAddOnCompleted
	this.TimeToAddOnEachValidatedBubble = this.TimeToAddOnEachValidatedBubble
	this.UseObjectiveIntel = this.UseObjectiveIntel
	this.IgnoreFailureOnFirstExtremity = this.IgnoreFailureOnFirstExtremity
	this.TimeScaleCompleted = this.TimeScaleCompleted or 2
	this.TimeDurationCompleted = this.TimeDurationCompleted or 1000
	this.TimeScaleValidate = this.TimeScaleValidate or 2
	this.TimeDurationValidate = this.TimeDurationValidate or 1000
	this.TimeColorValidate = this.TimeColorValidate or Vector4(0, 1, 0, 1)
	this.TimeColorCompleted = this.TimeColorCompleted or Vector4(0, 1, 0, 1)
	this.TimeDelayCompleted = this.TimeDelayCompleted or 0
	this.BubbleData = {
		TriggerBoxSize = this.TriggerBoxSize or Vector4(250, 50, 250),
		SphereFbxPath = this.SphereFbxPath,
		FbxScale = this.FbxScale,
		ShowingDuration = this.BubbleShowingDuration,
		HidingDuration = this.BubbleHidingDuration
	}

	AddInput("Reset", OnReset)
	AddOutput("OnCompleted")
	AddOutput("OnFailed")

	this.MotionID = _EngineFuncs[178](this.Matrix, false, nil, nil, 1)

	if this.IsVisibleByDefault == true then
		SetState(0, "Idle")
	else
		SetState(0, "Hidden")
	end

	LIB_Init()

	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.K)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](195, "OnGameFinished")
	AddInput("Spline", OnSpline, "reference")
	AddInput("Show", OnShow)
	AddInput("Hide", OnHide)
	AddOutput("Me", "reference")
	OnLuaEnd(function ()
		TryRemoveIntel()
		ClearBubbles()
		_CScript.S0519022455702650213672750234985703984(this.MotionID)
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)
end

function OnSpline(splineLua)
	SplineLua = splineLua
end

function OnGameFinished()
	IsGameFinished = true

	Hide()
end

function OnMapLoaded()
	local defaultState = 3

	if this.IsVisibleByDefault then
		defaultState = 1
	end

	SplineLength = AddBubbles(defaultState)
end

function OnShow()
	if not IsGameFinished then
		Show()
	end
end

function OnHide()
	Hide()
end

function Show()
	if IsInStates(0, "Hidden", "Hiding") then
		SetState(0, "Showing")
	end
end

function Hide()
	if IsInStates(0, "Idle", "Showing") then
		SetState(0, "Hiding")
	end
end

function UpdateAI()
	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	LIB_Update()

	if IsBoosting and not _EngineFuncs[357](BoostingUserLua, "BoostInUse") then
		IsBoosting = false
		BoostingUserLua = nil
		StartBoostingTimestamp = nil
		TickBoostingTimestamp = nil
	end

	StateUpdate[0]()
	UpdateBubbles(CurrentDT)
end

function SetIsDead(isDead)
	if IsDead ~= isDead then
		IsDead = isDead

		if isDead then
			CallDeathCB(true)

			if IsCompleted then
				CallOutput("OnCompleted")
			else
				CallOutput("OnFailed")
			end
		end
	end
end

function TickBoostingDuration(userLua)
	if IsBoosting then
		if _CScript.S09231836102136961342571202349857039() - TickBoostingTimestamp < 1000 then
			TickBoostingTimestamp = _CScript.S09231836102136961342571202349857039()

			return _CScript.S09231836102136961342571202349857039() - StartBoostingTimestamp
		end

		IsBoosting = true
		BoostingUserLua = userLua
		StartBoostingTimestamp = _CScript.S09231836102136961342571202349857039()
		TickBoostingTimestamp = _CScript.S09231836102136961342571202349857039()

		return 0
	elseif _EngineFuncs[357](userLua, "BoostInUse") then
		IsBoosting = true
		BoostingUserLua = userLua
		StartBoostingTimestamp = _CScript.S09231836102136961342571202349857039()
		TickBoostingTimestamp = _CScript.S09231836102136961342571202349857039()

		return 0
	end

	return 0
end

function HandlePickingEvent(bubbleID, fromNet, playerNetId)
	BubbleInstances[bubbleID].HandlePickingEvent(fromNet, playerNetId)
end

function UpdateBubbles(dt)
	for _, v in ipairs(BubbleInstances) do
		v.UpdateState(dt)
		v.UpdateMatrix()
	end
end

function AddBubbles(defaultState, distOnSpline)
	if SplineLua then
		local splineLength = _EngineFuncs[357](SplineLua, "GetSplineMaxLength", 0)
		local bubblesCount = 1 + math.floor(splineLength / this.DistanceBeetweenBubbles)

		for i = 1, bubblesCount do
			local distOnSpline = (i - 1) * this.DistanceBeetweenBubbles
			local referentialMatrix = _EngineFuncs[357](SplineLua, "GetSplineMat", distOnSpline)

			AddBubble(referentialMatrix, defaultState, distOnSpline)
		end

		return splineLength
	else
		local matrix = Matrix()
		matrix = _FFILocalFuncs[153](matrix, "K", -math.pi * 0.5)
		matrix.T = this.Matrix.T

		AddBubble(matrix)

		return 0
	end

	return 0
end

function AddBubble(referentialMatrix, defaultState, distOnSpline)
	local bubbleID = #BubbleInstances + 1
	local bubbleInstance = NewBubbleInstance(this.BubbleData)
	bubbleInstance.ReferentialMatrix = referentialMatrix
	bubbleInstance.BubbleID = bubbleID
	bubbleInstance.BubbleNetID = _CScript.S066217942032447147764542023498570398(this.NetName .. ":" .. bubbleID)
	bubbleInstance.DistOnSpline = distOnSpline or 0

	bubbleInstance.Create()

	if defaultState then
		bubbleInstance.SetBubbleState(defaultState)
	end

	table.insert(BubbleInstances, bubbleInstance)
end

function ClearBubbles()
	for _, v in ipairs(BubbleInstances) do
		v.Destroy()
	end

	BubbleInstances = {}
end

function DrawEditor()
	if SplineLua then
		local splineLength = _EngineFuncs[357](SplineLua, "GetSplineMaxLength", 0)
		local bubblesCount = 1 + math.floor(splineLength / this.DistanceBeetweenBubbles)

		for i = 1, bubblesCount do
			local referentialMatrix = _EngineFuncs[357](SplineLua, "GetSplineMat", (i - 1) * this.DistanceBeetweenBubbles)

			RenderDebugSphere(referentialMatrix.T, this.TriggerRadius or 50, Vector4(1, 1, 1, 1))
		end
	end
end

function SetShowingLength(showingLength)
	if ShowingLength ~= showingLength then
		for _, v in ipairs(BubbleInstances) do
			if v.DistOnSpline <= showingLength then
				if v.BubbleState == 3 or v.BubbleState == 2 then
					v.SetBubbleState(0)
				end
			elseif v.BubbleState == 1 or v.BubbleState == 0 then
				v.SetBubbleState(2)
			end
		end

		ShowingLength = showingLength
	end
end

function SetOnPlayerEnterCallback(luaIndex, functionName)
	OnPlayerEnterCallbackLuaIndex = luaIndex
	OnPlayerEnterCallbackFunctionName = functionName
end

function TryToCallOnPlayerEnterCallback()
	if OnPlayerEnterCallbackLuaIndex and OnPlayerEnterCallbackFunctionName then
		_EngineFuncs[356](OnPlayerEnterCallbackLuaIndex, OnPlayerEnterCallbackFunctionName, _CScript.S03770792633994897650922102349857039842514())
	end
end

function NotifyCurrentBubble(bubbleId, userLua)
	if CurrentBubbleID == nil then
		_CScript.S089911207579056319704596023498570(BubbleInstances[bubbleId].SndID, "Play_UI_Tuto_Gate_Entry")
		TryToCallOnPlayerEnterCallback()
		TryRemoveIntel()
	end

	CurrentBubbleID = bubbleId
	CurrentUserLua = userLua

	UpdateBubblesWarningRatio()
end

function NotifyValidatedBubble(bubbleId, userLua)
	ValidatedBubblesCount = ValidatedBubblesCount + 1
	local peerId = _EngineFuncs[357](userLua, "this", "MasterPeerID")

	if this.ScoreOnEachValidatedBubble then
		_EngineFuncs[359](MAN_PLAYER_INFO, "AddScore", peerId, this.ScoreOnEachValidatedBubble)
	end

	if this.TimeToAddOnEachValidatedBubble then
		_EngineFuncs[356](MAN_GAME, "TimerAddTime", this.TimeToAddOnEachValidatedBubble * 1000)

		local pos = BubbleInstances[bubbleId].ReferentialMatrix.T + BubbleInstances[bubbleId].ReferentialMatrix.J * 1000

		_CScript.S089911207579056319704596023498570(BubbleInstances[bubbleId].SndID, "Play_UI_Tuto_TimeBonus")

		local text = "+ " .. string.gsub(LOC("PICKUP_CountdownSec"), "#X", this.TimeToAddOnEachValidatedBubble)

		_EngineFuncs[356](MAN_HOVER_UI, "AddHoverTutoHUD", text, this.TimeColorValidate, this.TimeScaleValidate, this.TimeDurationValidate)
		_EngineFuncs[356](MANHUD, "PulseTimer")
	end

	if ValidatedBubblesCount == #BubbleInstances then
		_CScript.S089911207579056319704596023498570(BubbleInstances[bubbleId].SndID, "Play_UI_Tuto_Gate_Success")

		if this.ScoreOnCompleted then
			_EngineFuncs[359](MAN_PLAYER_INFO, "AddScore", peerId, this.ScoreOnCompleted)
		end

		if this.ScoreMultiplicatorToAddOnCompleted then
			_EngineFuncs[356](MAN_PLAYER_INFO, "AddScoreMultiplicator", peerId, this.ScoreMultiplicatorToAddOnCompleted)
		end

		if this.TimeToAddOnCompleted then
			_EngineFuncs[356](MAN_GAME, "TimerAddTime", this.TimeToAddOnCompleted * 1000)

			local pos = BubbleInstances[bubbleId].ReferentialMatrix.T + BubbleInstances[bubbleId].ReferentialMatrix.J * 1000

			_CScript.S089911207579056319704596023498570(BubbleInstances[bubbleId].SndID, "Play_UI_Tuto_TimeBonus")

			local text = "+ " .. string.gsub(LOC("PICKUP_CountdownSec"), "#X", this.TimeToAddOnCompleted)

			_EngineFuncs[356](MAN_HOVER_UI, "AddHoverTutoHUD", text, this.TimeColorCompleted, this.TimeScaleCompleted, this.TimeDurationCompleted, this.TimeDelayCompleted)
			_EngineFuncs[356](MANHUD, "PulseTimer")
		end

		IsCompleted = true

		SetIsDead(true)
		Hide()
	end
end

function SetWarningRatio(ratio)
	if WarningRatio ~= ratio then
		if ratio <= 0 then
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_UI_Tuto_RangeLimit_Start")
		else
			if WarningRatio <= 0 then
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_RangeLimit_Start")
			end

			_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_MapLimit_Distance", ratio * 100)
		end

		WarningRatio = ratio

		UpdateBubblesWarningRatio()
	end
end

function UpdateBubblesWarningRatio()
	local affectedBubblesCount = this.WarningBubblesCount or 0

	for i = 1, CurrentBubbleID - affectedBubblesCount - 1 do
		BubbleInstances[i].SetWarningRatio(0)
	end

	for i = math.max(CurrentBubbleID - affectedBubblesCount, 1), math.min(CurrentBubbleID + affectedBubblesCount, #BubbleInstances) do
		BubbleInstances[i].SetWarningRatio(WarningRatio)
	end

	for i = CurrentBubbleID + affectedBubblesCount + 1, #BubbleInstances do
		BubbleInstances[i].SetWarningRatio(0)
	end
end

function GetPlayerDistance()
	if CurrentBubbleID and CurrentUserLua then
		local isExtremity = false
		local playerPos = _EngineFuncs[352](CurrentUserLua, 7).T
		local otherBubbleID = CurrentBubbleID

		if #BubbleInstances > 1 then
			if CurrentBubbleID == 1 then
				otherBubbleID = 2
			elseif CurrentBubbleID == #BubbleInstances then
				otherBubbleID = #BubbleInstances - 1
			else
				local prevPos = BubbleInstances[CurrentBubbleID - 1].ReferentialMatrix.T
				local prevBubbleSqrDist = (prevPos - playerPos):SqrNorm()
				local nextPos = BubbleInstances[CurrentBubbleID + 1].ReferentialMatrix.T
				local nextBubbleSqrDist = (nextPos - playerPos):SqrNorm()

				if nextBubbleSqrDist < prevBubbleSqrDist then
					otherBubbleID = CurrentBubbleID + 1
				else
					otherBubbleID = CurrentBubbleID - 1
				end
			end
		end

		local closestPos = BubbleInstances[CurrentBubbleID].ReferentialMatrix.T

		if CurrentBubbleID ~= otherBubbleID then
			local currentPos = BubbleInstances[CurrentBubbleID].ReferentialMatrix.T
			local otherPos = BubbleInstances[otherBubbleID].ReferentialMatrix.T
			local segmentDir = otherPos - currentPos
			local segmentNorm = segmentDir:Norm()

			if segmentNorm > 0 then
				segmentDir = segmentDir * 1 / segmentNorm
				local dotProd = _CScript.S0993150753276578927074420234985(playerPos - currentPos, segmentDir)

				if dotProd <= 0 then
					if CurrentBubbleID == 1 or CurrentBubbleID == #BubbleInstances then
						isExtremity = true
					end

					closestPos = currentPos
				elseif segmentNorm <= dotProd then
					closestPos = otherPos
				else
					closestPos = currentPos + segmentDir * dotProd
				end
			end
		end

		local distance = (closestPos - playerPos):Norm()

		return distance, isExtremity
	end

	return nil, nil
end

function TryAddIntel()
	if this.UseObjectiveIntel and #BubbleInstances > 0 and not IsRegisteredIntel then
		local positionOffset = BubbleInstances[1].ReferentialMatrix.T - _EngineFuncs[285](this.EditorMediaIndex, 0).T

		_EngineFuncs[356](MAN_INTEL, "RegisterObjective", _CScript.S03770792633994897650922102349857039842514(), this.EditorMediaIndex, 0, 2, positionOffset)

		IsRegisteredIntel = true
	end
end

function TryRemoveIntel()
	if IsRegisteredIntel then
		_EngineFuncs[356](MAN_INTEL, "UnregisterObjective", _CScript.S03770792633994897650922102349857039842514())

		IsRegisteredIntel = nil
	end
end

function HidingEnter()
	TryRemoveIntel()
end

function HidingUpdate()
	for _, v in ipairs(BubbleInstances) do
		v.SetBubbleState(2)
	end

	SetState(0, "Hidden")
end

function HidingExit()
	return
end

function HiddenEnter()
	SetShowingLength(-1)
	TryRemoveIntel()
end

function HiddenUpdate()
	return
end

function HiddenExit()
	return
end

function ShowingEnter()
	if #BubbleInstances > 0 then
		_CScript.S089911207579056319704596023498570(BubbleInstances[1].SndID, "Play_Sfx_Tuto_Gate_Deployement")
	end

	TryAddIntel()
end

function ShowingUpdate()
	if SplineLua then
		local showingLength = math.min(ShowingLength + this.ShowingSpeedInCmBySec * CurrentDT, SplineLength)

		SetShowingLength(showingLength)

		if SplineLength <= showingLength then
			SetState(0, "Idle")
		end
	else
		for _, v in ipairs(BubbleInstances) do
			v.SetBubbleState(0)
		end

		SetState(0, "Idle")
	end
end

function ShowingExit()
	return
end

function IdleEnter()
	SetShowingLength(SplineLength)

	if not CurrentBubbleID then
		TryAddIntel()
	end
end

function IdleUpdate()
	local playerDistance, isExtremity = GetPlayerDistance()

	if playerDistance and this.FailureDistance then
		if this.IgnoreFailureOnFirstExtremity and isExtremity and CurrentBubbleID == 1 then
			SetWarningRatio(0)
		else
			if this.WarningDistance and this.WarningDistance < playerDistance then
				local ratio = (playerDistance - this.WarningDistance) / (this.FailureDistance - this.WarningDistance)

				SetWarningRatio(ratio)
			else
				SetWarningRatio(0)
			end

			local failureDistance = this.FailureDistance

			if isExtremity then
				failureDistance = failureDistance * 2
			end

			if playerDistance > failureDistance and not _EngineFuncs[357](MAN_DIALOG_BOXES, "MDB_MainMenuOpened") and _CScript.S095209712121016804594074023498570398425146325278() == 0 then
				if CurrentBubbleID then
					_CScript.S089911207579056319704596023498570(BubbleInstances[CurrentBubbleID].SndID, "Play_UI_Tuto_Gate_Lose")
				end

				SetWarningRatio(0)
				SetIsDead(true)
				SetState(0, "Hiding")
			end
		end
	end
end

function IdleExit()
	SetWarningRatio(0)
	TryRemoveIntel()
end
