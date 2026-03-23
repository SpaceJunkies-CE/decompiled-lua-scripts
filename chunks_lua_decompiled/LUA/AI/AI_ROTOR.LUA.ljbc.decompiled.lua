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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_COLLISION.LUA")

RenderLoop = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP.LUA")
RenderLua = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")
local AlreadySeenCollisions = {}
local MakingDamageShape = {}

function OnSendData()
	return
end

function InitAI(object)
	this = object

	LUA_AddFlags(128)
	InitMotion()

	if not this.NoReplication then
		InitNetwork()
	end

	if this.NoResponse then
		_EngineFuncs[212](this.MotionID, false)
	end

	local mat = _FFILocalFuncs[78](this.MotionID)

	_CScript.S09070326096332005113306202349857039842514(this.SndID, mat.T, mat.I)

	MotionRoot = _CScript.S055402823922402555996640023498570398425()
	GSpeed = this.Speed * this.Matrix
	Reference = GSpeed^this.Matrix.K
	local norm = Reference:Norm()

	if norm > 0.01 then
		Reference = Reference / norm
	else
		Reference = (GSpeed^this.Matrix.J):Normalize(true)
	end

	SpeedNorm = this.Speed:Norm()
	this.TimeToGetFast = this.TimeToGetFast or 5
	Torque = (_FFILocalFuncs[60](this.MotionID) * this.Speed):Norm() / (this.TimeToGetFast * 16)
	ConstraintID = _CScript.S050402307506411328755981023498570398425146325278(this.MotionID, MotionRoot, this.Matrix.T, GSpeed, Reference, -2 * math.pi, 2 * math.pi, true)

	_CScript.S048515212996318167014808023498570398425146325278481994(ConstraintID, Torque)
	_CScript.S04860009253153163620647502349857039842514632527848199495(ConstraintID, GSpeed:Norm())
	_CScript.S048809389144096723492396023498570398425146325278(ConstraintID, 2)
	_CScript.S05831753532212378816760402349857039842514632527848199495731215(this.MotionID, 0)
	_CScript.S04841717634513388923768002349857039842514632527848199495(ConstraintID, SpeedNorm)

	On = true

	AddInput("Toggle", Switch)
	AddInput("On", SetOn)
	AddInput("Off", SetOff)
	_CScript.S05810580630501412041485802349857039842514632(this.MotionID, 0)

	if this.SoundName then
		_CScript.S089911207579056319704596023498570(this.SndID, this.SoundName)
	end

	_EngineFuncs[356](MANOCCLUSOUND, "OcclusionRegister", this.LUAMediaIndex)
	_EngineFuncs[377](100, "UpdateAI")
end

function Toggle()
	On = not On

	if On then
		_CScript.S048809389144096723492396023498570398425146325278(ConstraintID, 2)
	else
		_CScript.S048809389144096723492396023498570398425146325278(ConstraintID, 0)
	end
end

function SetOn()
	_CScript.S048809389144096723492396023498570398425146325278(ConstraintID, 2)

	On = true
end

function SetOff()
	_CScript.S048809389144096723492396023498570398425146325278(ConstraintID, 0)

	On = false
end

function UpdateAI()
	_EngineFuncs[286](this.SceneMediaIndex, this.Matrix)

	if not this.NoResponse then
		if this.NoReplication or _CScript.S06640856874094908125333102349857039842(this.NetID) then
			CollisionDetection()
		end

		ImpactAnalysis()
	end
end

function OnNewCollision(collisionInfos)
	if this.Damages then
		local lua = _CScript.S053800167471736753394882023498570(collisionInfos.OtherMotionID)

		if lua then
			local damageInfos = collisionInfos
			damageInfos.Damages = this.Damages or 100
			damageInfos.Strength = 0

			_EngineFuncs[356](lua, "OnDamage", damageInfos)
		end
	end
end
