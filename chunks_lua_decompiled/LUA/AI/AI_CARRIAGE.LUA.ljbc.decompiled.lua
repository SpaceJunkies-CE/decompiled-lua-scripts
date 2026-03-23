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
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

local PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function IsLikeStatic()
	return true
end

local Spline, MaxLength = nil
local SeenTeam = {}
local WantedDist = 0
local Dist = 0
local Color = Vector4(0.3, 0.3, 0.3, 1)

function InitAI(object)
	this = object

	LIB_Init()
	_CScript.S05971493582223676467391502349857039842514(this.MotionID, true)
	AddInput("SplineStart", OnSpline, "reference")
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](201, "OnMapLoaded")
end

function OnSpline(lua)
	Spline = lua
end

function OnMapLoaded()
	MaxLength = _EngineFuncs[357](Spline, "GetSplineMaxLength")
	Dist = MaxLength * 0.5
	WantedDist = Dist

	SetPos(Dist)
end

function UpdateAI()
	DisplaySpline()
	UpdatePlayerInRadius()
	UpdateCarriageMotor()
end

function DisplaySpline()
	if Spline then
		_EngineFuncs[357](Spline, "Display")
	end
end

function UpdatePlayerInRadius()
	local payloadPos = _FFILocalFuncs[79](this.MotionID)

	RenderDebugSphere(payloadPos, this.DetectionRadius, Vector4(1, 0, 0, 0))

	SeenTeam = {}
	local playerList = _EngineFuncs[357](MAN_PLAYER_INFO, "GetValidPlayerList")

	for playerID, player in pairs(playerList) do
		local playerPos = _EngineFuncs[352](player.lua, 23)

		if playerPos then
			local playerDist = (playerPos - payloadPos):Norm()

			if playerDist <= this.DetectionRadius then
				local teamID = GetPlayerTeam(playerID)
				SeenTeam[teamID] = SeenTeam[teamID] or {
					ID = teamID,
					PlayerList = {}
				}
				SeenTeam[teamID].PlayerList[playerID] = true
			end
		end
	end
end

function UpdateCarriageMotor()
	local dt = _CScript.S0920048163272665575829650234985703984() * 0.001
	local numberOfTeam = GetNumberOfEltInTab(SeenTeam)

	if numberOfTeam == 1 then
		local teamInfos = GetFirstEltInTab(SeenTeam)
		local counter = GetNumberOfEltInTab(teamInfos.PlayerList)
		local dir = nil

		if teamInfos.ID == 0 then
			dir = -1
		elseif teamInfos.ID == 1 then
			dir = 1
		else
			_EngineFuncs[351]("Try to use carriange with a unespected team : ", teamInfos.ID)
		end

		if Dist > 0 and Dist < MaxLength then
			Dist = math.min(MaxLength, math.max(0, Dist + dir * 500 * counter * dt))

			if IsMaster() then
				WantedDist = Dist
			end

			SetPos(Dist)

			if Dist == 0 or Dist == MaxLength then
				_EngineFuncs[387](248, teamInfos.ID)
			end
		end
	end
end

function SetPos(dist)
	if Spline then
		local dt = _CScript.S0920048163272665575829650234985703984() * 0.001
		local mat, done = _EngineFuncs[357](Spline, "GetSplineMat", dist)
		local up = Vector4(0, 0, 1, 0)
		local forward = mat.J
		forward.z = 0
		local newMat = _FFILocalFuncs[145](forward, up, mat.T)

		_CScript.S060516042476841237119268023498570398(this.MotionID, newMat)
	end
end

function GetNumberOfEltInTab(tab)
	local n = 0

	for _, _ in pairs(tab) do
		n = n + 1
	end

	return n
end

function GetFirstEltInTab(tab)
	local elt = nil

	for _, value in pairs(tab) do
		elt = value

		break
	end

	return elt
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function OnSendData()
	NetProxy.WantedDist = WantedDist
end

function OnReceiveData()
	WantedDist = NetProxy.WantedDist
end
