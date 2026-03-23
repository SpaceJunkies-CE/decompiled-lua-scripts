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
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")

MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
ShootZonesList = {}
TutoSplinesList = {}
DeathShootZoneCounter = 0
IsCompleted = false
IsPlayerEnteredInWave = false

function PreloadAI(object)
	return MediasToPreload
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

function OnPlayerEnterShootZone(lua)
	if not IsPlayerEnteredInWave then
		TryToCallOnPlayerEnterCallback()

		IsPlayerEnteredInWave = true
	end
end

function OnPlayerEnterTutoSpline(lua)
	if not IsPlayerEnteredInWave then
		TryToCallOnPlayerEnterCallback()

		IsPlayerEnteredInWave = true
	end
end

function OnShootZoneLinked(lua)
	_EngineFuncs[356](lua, "SetOnPlayerEnterCallback", _CScript.S03770792633994897650922102349857039842514(), "OnPlayerEnterShootZone")
	table.insert(ShootZonesList, {
		IsCompleted = false,
		IsDead = false,
		Lua = lua
	})
end

function OnTutoSplineLinked(lua)
	_EngineFuncs[356](lua, "SetOnPlayerEnterCallback", _CScript.S03770792633994897650922102349857039842514(), "OnPlayerEnterTutoSpline")
	table.insert(TutoSplinesList, {
		IsCompleted = false,
		IsDead = false,
		Lua = lua
	})
end

function OnShootZoneDeath(whoLua)
	for _, v in pairs(ShootZonesList) do
		if v.Lua == whoLua then
			v.IsDead = true
			v.IsCompleted = _EngineFuncs[357](whoLua, "GetIsCompleted")

			break
		end
	end

	DeathShootZoneCounter = DeathShootZoneCounter + 1

	if DeathShootZoneCounter == #ShootZonesList then
		local playerLua = _EngineFuncs[352](this.World, 44)
		IsCompleted = true

		for _, v in pairs(ShootZonesList) do
			if not v.IsCompleted then
				IsCompleted = false

				break
			end
		end

		if IsCompleted and playerLua and this.ScoreOnCompleted then
			local peerId = _EngineFuncs[357](playerLua, "this", "MasterPeerID")

			_EngineFuncs[359](MAN_PLAYER_INFO, "AddScore", peerId, this.ScoreOnCompleted)
		end

		SetIsDead(true)
		Hide()
	end
end

function OnTutoSplineDeath(whoLua)
	for _, v in pairs(TutoSplinesList) do
		if v.Lua == whoLua then
			v.IsDead = true
			v.IsCompleted = _EngineFuncs[357](whoLua, "GetIsCompleted")

			break
		end
	end
end

function OnShow()
	Show()
end

function OnHide()
	Hide()
end

function OnNextWaveLinked(lua)
	NextWaveLua = lua
end

function Show()
	if IsMapLoaded then
		if IsInStates(0, "Hidden", "Hiding") then
			SetState(0, "Showing")
		end
	else
		IsVisibleByDefault = true
	end
end

function Hide()
	if IsMapLoaded then
		if IsInStates(0, "Idle", "Showing") then
			SetState(0, "Hiding")
		end
	else
		IsVisibleByDefault = false
	end
end

function InitAI(object)
	this = object
	this.TimeToAddOnCompleted = this.TimeToAddOnCompleted
	this.ScoreMultiplicatorToAddOnCompleted = this.ScoreMultiplicatorToAddOnCompleted

	AddInput("Show", OnShow)
	AddInput("Hide", OnHide)
	AddInput("ShootZones", OnShootZoneLinked, "reference")
	AddInput("TutoSplines", OnTutoSplineLinked, "reference")
	AddInput("NextWave", OnNextWaveLinked, "reference")
	AddOutput("Me", "reference")
	AddOutput("OnFinished")

	this.MotionID = _EngineFuncs[178](this.Matrix, false)

	LIB_Init()

	IsDead = false
	IsMapLoaded = false
	IsVisibleByDefault = this.IsVisibleByDefault

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](201, "OnMapLoaded")
	OnLuaEnd(function ()
		_CScript.S0519022455702650213672750234985703984(this.MotionID)
	end)
end

function OnMapLoaded()
	if IsVisibleByDefault == true then
		SetState(0, "Showing")
	else
		SetState(0, "Hidden")
	end

	IsMapLoaded = true
end

function UpdateAI()
	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	LIB_Update()
	StateUpdate[0]()
end

function SetIsDead(isDead)
	if IsDead ~= isDead then
		if isDead then
			if IsCompleted then
				if this.TimeToAddOnCompleted then
					_EngineFuncs[356](MAN_GAME, "TimerAddTime", this.TimeToAddOnCompleted * 1000)
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Tuto_TimeBonus")
				end

				if this.ScoreMultiplicatorToAddOnCompleted then
					_EngineFuncs[356](MAN_PLAYER_INFO, "AddScoreMultiplicator", _CScript.S06470345929670131697729902349857039842(), this.ScoreMultiplicatorToAddOnCompleted)
				end
			end

			CallOutput("OnFinished")
			CallDeathCB(true)
		end

		IsDead = isDead
	end
end

function GetNextWaveLua()
	return NextWaveLua
end

function GetIsCompleted()
	return IsCompleted
end

function DrawEditor()
	return
end

function HiddenEnter()
	return
end

function HiddenUpdate()
	return
end

function HiddenExit()
	return
end

function ShowingEnter()
	for _, v in pairs(ShootZonesList) do
		_EngineFuncs[356](v.Lua, "Show")
	end

	for _, v in pairs(TutoSplinesList) do
		_EngineFuncs[356](v.Lua, "Show")
	end
end

function ShowingUpdate()
	SetState(0, "Idle")
end

function ShowingExit()
	return
end

function HidingEnter()
	for _, v in pairs(ShootZonesList) do
		_EngineFuncs[356](v.Lua, "Hide")
	end

	for _, v in pairs(TutoSplinesList) do
		_EngineFuncs[356](v.Lua, "Hide")
	end
end

function HidingUpdate()
	SetState(0, "Hidden")
end

function HidingExit()
	return
end

function IdleEnter()
	DeathShootZoneCounter = 0

	for _, v in pairs(ShootZonesList) do
		RegisterDeathCB(v.Lua, "OnShootZoneDeath")
	end

	for _, v in pairs(TutoSplinesList) do
		RegisterDeathCB(v.Lua, "OnTutoSplineDeath")
	end
end

function IdleUpdate()
	return
end

function IdleExit()
	for _, v in pairs(ShootZonesList) do
		UnregisterDeathCB(v.Lua)
	end

	for _, v in pairs(TutoSplinesList) do
		UnregisterDeathCB(v.Lua)
	end
end
