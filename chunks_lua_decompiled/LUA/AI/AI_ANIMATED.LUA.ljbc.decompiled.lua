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
dofile(".\\LUA\\AI\\LIB_ANIMATION.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")

MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")

function InitAI(object)
	this = object

	LUA_AddFlags(128)

	this.MotionIDs = {}

	for objectIndex = 0, _CScript.S08081604352425379654006602349857039842514(this.SceneMediaIndex) - 1 do
		local objectName = _EngineFuncs[271](this.SceneMediaIndex, objectIndex)

		if objectName ~= nil and string.match(objectName, "_COL$") ~= nil then
			this.MotionID = CreateMotionMesh(objectName)

			_CScript.S05971493582223676467391502349857039842514(this.MotionID, true)

			this.MotionIDs[objectIndex] = this.MotionID
		end
	end

	_EngineFuncs[353](-1, 3, this.MotionID)

	this.SndID = _CScript.S089407029592557573503077023498570398(this.FBX .. "." .. this.NetName .. "." .. _CScript.S04490185084381500306389702349857039())
	local mat = this.Matrix

	_CScript.S09070326096332005113306202349857039842514(this.SndID, mat.T, mat.I)
	OnLuaEnd(function ()
		for objIndex, motionID in pairs(this.MotionIDs) do
			_CScript.S0519022455702650213672750234985703984(motionID)
		end

		if this.SndID then
			_CScript.S0912000056649646670339030234985703984251(this.SndID)
			_CScript.S089514360032763546075073023498570398(this.SndID)
		end
	end)
	_EngineFuncs[356](MANOCCLUSOUND, "OcclusionRegister", this.LUAMediaIndex)

	this.IndexAnimToPlay = this.IndexAnimToPlay or 0
	MaxAnim = _CScript.S080208042062110588248149023498570398425(this.SceneMediaIndex)

	AddInput("Start", OnStart)
	OnInputLinked("Start", OnStartConnected)

	Started = true

	_EngineFuncs[377](100, "UpdateAI")
end

function OnStartConnected()
	Started = nil

	_EngineFuncs[376](this.LUAMediaIndex, "UpdateAI")
end

function OnStart()
	if Started then
		_EngineFuncs[351]("[LD]Two START!!")
	else
		Started = true

		_EngineFuncs[377](100, "UpdateAI")
	end
end

function UpdateAI()
	ANIM_Update()

	if ANIM_IsFinished() then
		this.IndexAnimToPlay = (this.IndexAnimToPlay + 1) % MaxAnim

		ANIM_Set(this.IndexAnimToPlay, false)

		if not SoundLoopDone or not this.UseLoopSound then
			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Gpe_" .. _FFILocalFuncs[224](this.SceneMediaIndex, this.IndexAnimToPlay))

			SoundLoopDone = true
		end
	end

	for objIndex, motionID in pairs(this.MotionIDs) do
		_CScript.S060516042476841237119268023498570398(motionID, _FFILocalFuncs[150](_EngineFuncs[285](this.SceneMediaIndex, objIndex)))
	end

	_EngineFuncs[286](this.SceneMediaIndex)
end

function OnNewCollision(collisionInfos)
	return
end
