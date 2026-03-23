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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")

function IsInteractible()
	return true
end

local Rumble = false

function InitMotionLocal()
	if this.MotionStaticMeshName then
		this.MotionStaticMeshObj = _EngineFuncs[272](this.SceneMediaIndex, this.MotionStaticMeshName)

		if this.MotionStaticMeshObj >= 0 then
			this.MotionStaticID = _EngineFuncs[200](this.SceneMediaIndex, this.MotionStaticMeshObj)
			MotionRoot = this.MotionStaticID

			_CScript.S06100168556463127162657602349857039842514(this.MotionStaticID, 0.8)
			_FFILocalFuncs[75](this.MotionStaticID, 131072)
		end
	end

	MotionRoot = MotionRoot or _CScript.S055402823922402555996640023498570398425()

	AddOutput("Toggle")

	this.MotionID = CreateMotionMesh(this.MotionMeshName, false)

	_CScript.S0606162006387041409085600234985703(this.MotionID, _EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[195](this.MotionID, 200)
	_CScript.S060516042476841237119268023498570398(this.MotionID, _EngineFuncs[285](this.SceneMediaIndex, this.Object))
	_CScript.S0600028349704561422736850234985703984251463(this.MotionID, 0.9999)
	_CScript.S06100168556463127162657602349857039842514(this.MotionID, 0.8)
	_FFILocalFuncs[75](this.MotionID, 131072)
	_CScript.S057101816236185959385433023498570398425146(this.MotionID, this.SceneMediaIndex, this.Object)

	Constraint = {
		[0] = {
			Stiffness = 1000000000000.0,
			Damping = 0.9999,
			Freedom = "CONSTANT"
		},
		{
			Freedom = "LIMITED",
			LimitMin = this.SlideMin,
			LimitMax = this.SlideMax
		}
	}
	Constraint2 = {
		[0] = {
			Freedom = "CONSTANT"
		},
		{
			Stiffness = 10000,
			Damping = 0.001,
			Freedom = "CONSTANT"
		}
	}
	Rotation = {
		Stiffness = 1000000000000.0,
		Damping = 1000000000000.0,
		Freedom = "CONSTANT"
	}
	this.AxeGlobal = (this.Matrix * this.Axe):Normalize(true)
	local perp = nil

	if math.abs(this.AxeGlobal.z) > 0.9 then
		perp = this.AxeGlobal^Vector4(1, 0, 0, 0)
	else
		perp = this.AxeGlobal^Vector4(0, 0, 1, 0)
	end

	_EngineFuncs[198](this.MotionID, MotionRoot, _EngineFuncs[285](this.SceneMediaIndex, this.Object).T, this.AxeGlobal, perp, Constraint[1], Constraint[0], Constraint[0], Rotation, Rotation, Rotation)

	local mat = _EngineFuncs[285](this.SceneMediaIndex, this.Object)

	_CScript.S06081242284398273149606002349857039842(this.MotionID, mat.T + this.AxeGlobal * this.SlideMax)
	_EngineFuncs[198](this.MotionID, MotionRoot, _EngineFuncs[285](this.SceneMediaIndex, this.Object).T, this.AxeGlobal, perp, Constraint2[1], Constraint2[0], Constraint2[0], Rotation, Rotation, Rotation)
	_EngineFuncs[377](100, "UpdateAI")
end

function InitAI(object)
	this = object

	LUA_AddFlags(128)

	if this.MotionMeshName then
		this.MotionMeshObj = _EngineFuncs[272](this.SceneMediaIndex, this.MotionMeshName)

		InitMotionLocal()
	end

	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.I)

	this.NetID = _FFILocalFuncs[32](this.NetName, this.MasterPeerID)
	State = 1

	_EngineFuncs[353](-1, 2, this.NetID)
	LIB_Init()
	OnLuaEnd(function ()
		_CScript.S0519022455702650213672750234985703984(this.MotionID)
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)
end

function Switch(net)
	if not net then
		_EngineFuncs[156](-1, this.NetID, "Switch", true)
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_RedButton")

	Illum = 0.6

	CallOutput("Toggle")
end

ImmuneImpulseUntil = 0

function OnDamage(damageInfos, isNet)
	Switch()

	ImmuneImpulseUntil = _CScript.S06610442268839753174928102349857039842() + 300
end

function DoAbsrobRebound()
	return true
end

function UpdateAI()
	UpdateImpulse()
	LIB_Update()

	if Illum then
		Illum = _CScript.S026414473385570074520150023498(Illum, 0, _CScript.S0920048163272665575829650234985703984() * 0.005)

		if Illum < 0.001 then
			_FFILocalFuncs[213](this.SceneMediaIndex, this.Object, 3, Vector4(0, 0, 0, 0))

			Illum = nil
		else
			_FFILocalFuncs[213](this.SceneMediaIndex, this.Object, 3, Vector4(0, 0, 0, Illum))
		end
	end

	MyMatrix = _FFILocalFuncs[78](this.MotionID)

	SetBotInfoNav(_CScript.S03770792633994897650922102349857039842514(), MyMatrix.T, 12, "BTN", 0)

	local dot = this.AxeGlobal * (MyMatrix.T - this.Matrix.T) / this.SlideMin

	if State == 1 then
		if dot > 0.25 then
			if ImmuneImpulseUntil < _CScript.S06610442268839753174928102349857039842() then
				Switch()

				Rumble = true
			end

			State = 2
		end
	elseif State == 2 and dot < 0.1 then
		State = 1
		Rumble = false
	end
end

function OnHandContact(hand)
	if not _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[160](this.NetID)
	end

	if Rumble then
		Rumble = false

		INPUT_RumbleSet(hand, 10)
	end
end
