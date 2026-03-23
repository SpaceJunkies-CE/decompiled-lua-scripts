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
dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_EASYGRAB.LUA")

local OriginalMat, PlayerLua, HandSide, PrioTimer, WantedMat, WantedTime, ReapearTime, ReapearEffectTime = nil

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function DoAbsrobRebound()
	return true
end

function InitAI(object)
	this = object
	this.CCD = true

	LIB_Init()
	LUA_AddFlags(512)
	_CScript.S079117637734994658582474023498570398425146(this.SceneMediaIndex)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](290, "OnGoalReachedMaxScore")
	_EngineFuncs[353](-1, 0, {
		ReleaseObjectOnDamage = true,
		GivePointsInGoal = true
	})

	OriginalMat = _EngineFuncs[285](this.SceneMediaIndex, this.Object)
end

function UpdateAI()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) == false then
		DeadReconing()
	end

	LIB_Update()
	ImpactAnalysis()
	_EngineFuncs[286](this.SceneMediaIndex)
	SetBotInfoNav(_CScript.S03770792633994897650922102349857039842514(), _FFILocalFuncs[78](this.MotionID).T, 10, _CScript.S03770792633994897650922102349857039842514(), 0)

	if IsMaster() and PrioTimer then
		PrioTimer = PrioTimer - _CScript.S0920048163272665575829650234985703984()

		NET_SetMasterPrio(10)

		if PrioTimer <= 0 then
			PrioTimer = nil
		end
	end

	if ReapearTime then
		if TrameSinceReapearTimeAsked then
			if TrameSinceReapearTimeAsked == 1 then
				_CScript.S059506694240800257508524023498570398425(this.MotionID, false)

				TrameSinceReapearTimeAsked = nil
			else
				TrameSinceReapearTimeAsked = TrameSinceReapearTimeAsked + 1
			end
		end

		if ReapearTime <= _CScript.S06610442268839753174928102349857039842() then
			_CScript.S059506694240800257508524023498570398425(this.MotionID, true)
			_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, true)

			ReapearEffectTime = 1500
			ReapearTime = nil
			TrameSinceReapearTimeAsked = nil
		end
	end

	if ReapearEffectTime then
		SCENE_SetDisappear(this.SceneMediaIndex, math.min(math.max(0, ReapearEffectTime / 1500), 1))

		if ReapearEffectTime <= 0 then
			ReapearEffectTime = nil

			EASYGRAB_switch(true)
		else
			ReapearEffectTime = ReapearEffectTime - _CScript.S0920048163272665575829650234985703984()
		end
	end
end

function UpdatePostMotion()
	LIB_UpdatePostMotion()
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandJustGrab()
	_EngineFuncs[349]("[BALL] OnHandJustGrab ", WantedMat)

	WantedMat = nil
end

function OnHandGrabbed(hand, _, _, playerID)
	NET_SetMasterPrio(10)

	PlayerLua = playerID
	HandSide = hand
end

function OnHandUngrab()
	_EngineFuncs[349]("[BALL] OnHandUngrab ", WantedMat)

	PlayerLua = nil
	HandSide = nil

	if WantedMat then
		ReapearAt(WantedMat, WantedTime)

		WantedMat = nil
		WantedTime = nil
	end
end

function OnBallPassGoal(reapearTime)
	_EngineFuncs[349]("[BALL] OnBallPassGoal ", IsMaster())

	if IsMaster() then
		if PlayerLua then
			WantedMat = OriginalMat
			WantedTime = reapearTime

			_EngineFuncs[356](PlayerLua, "DropObject", HandSide)
		else
			ReapearAt(OriginalMat, reapearTime)
		end
	else
		_EngineFuncs[155](this.NetID, nil, "OnBallPassGoal", reapearTime)
	end
end

function SetMat(mat)
	_EngineFuncs[349]("[BALL] SetMat ", mat)
	_CScript.S060516042476841237119268023498570398(this.MotionID, mat)
	_CScript.S058202966575216521117465023498570398425146325(this.MotionID, Vector4())
	_CScript.S06021366987231127570825502349857039842514632(this.MotionID, Vector4())

	PrioTimer = 300
end

function ReapearAt(mat, time, isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "ReapearAt", mat, time, true)
	end

	if not ReapearTime or time < ReapearTime then
		SetMat(mat)

		if not ReapearTime then
			TrameSinceReapearTimeAsked = 0
		end

		_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, false)
		EASYGRAB_switch(false)

		ReapearTime = time
		ReapearEffectTime = nil
	end
end

function OnGoalReachedMaxScore(feedbackEndInfos)
	if feedbackEndInfos.NetID == this.NetID and not ReapearEffectTime then
		ReapearTime = feedbackEndInfos.EndTime + 1000
	end
end
