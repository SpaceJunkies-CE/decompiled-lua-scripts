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
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_TRAIL.LUA")

local Spline = nil
local Dist = 0
local CenterTrail = nil
local TrailList = {}

function PreloadAI()
	PreloadTrail()
end

function InitAI(object)
	this = object
	this.MotionID = _EngineFuncs[201](this.Matrix.T, 1100, 800, false)

	_EngineFuncs[353](-1, 3, this.MotionID)
	_CScript.S05971493582223676467391502349857039842514(this.MotionID, true)
	_FFILocalFuncs[75](this.MotionID, 1)
	_FFILocalFuncs[102](this.SceneMediaIndex, this.Object, 4, true)
	InitNetworkSimple()
	_EngineFuncs[377](100, "UpdateAI")
	_FFILocalFuncs[84](this.SceneMediaIndex, 8)
	_CScript.S085716635018470844396306023498570398(this.SceneMediaIndex, 0.01)
	AddInput("SplineStart", OnSpline, "reference")
	InitTrails()

	NetProxy.Dist = Dist
	this.SndID = _CScript.S089407029592557573503077023498570398("Spaceship:" .. _CScript.S03770792633994897650922102349857039842514())

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.J)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Efx_Lobby_SpaceShips_Idle_Lp")
	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)
end

function InitTrails()
	local params = {
		FadeInLength = 25,
		Width = 150,
		UseNearFade = false,
		Tesselation = 3,
		Stride = 200,
		Lifetime = 2500,
		EmitterScene = this.SceneMediaIndex,
		EmitterObject = _EngineFuncs[272](this.SceneMediaIndex, "Dummy001"),
		Color = Vector4(0.1, 0.3, 0.9, 1)
	}
	CenterTrail = CreateTrail(params)

	StartTrail(CenterTrail)

	params.Width = 60
	params.Lifetime = 700

	for i = 2, 9 do
		params.EmitterObject = _EngineFuncs[272](this.SceneMediaIndex, "Dummy00" .. i)

		if params.EmitterObject then
			local trailID = CreateTrail(params)

			table.insert(TrailList, trailID)
			StartTrail(trailID)
		end
	end

	OnLuaEnd(function ()
		DestroyTrail(CenterTrail)

		for _, trailID in pairs(TrailList) do
			DestroyTrail(trailID)
		end
	end)
end

function UpdateAI()
	if Spline then
		local dt = _CScript.S0920048163272665575829650234985703984() / 1000
		Dist = Dist + 1000 * dt
		local done = SetPos(Dist)

		if done then
			Dist = 0
		end

		if IsMaster() then
			NetProxy.Dist = Dist
		end
	end
end

function OnSpline(lua)
	Spline = lua

	SetPos(0)
end

function OnReceiveData()
	if math.abs(NetProxy.Dist - Dist) > 5000 then
		Dist = NetProxy.Dist

		SetPos(Dist)
	end
end

function SetPos(dist)
	local mat, done = _EngineFuncs[357](Spline, "GetSplineMat", dist)

	_CScript.S060516042476841237119268023498570398(this.MotionID, mat)
	_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, this.Object, mat)
	_EngineFuncs[286](this.SceneMediaIndex)
	_CScript.S09070326096332005113306202349857039842514(this.SndID, mat.T, mat.J)

	return done
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end
