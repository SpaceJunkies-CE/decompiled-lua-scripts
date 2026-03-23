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
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")

local PlayerInside = {}

function InitAI(object)
	this = object

	AddOutput("Player Enter")
	AddOutput("Player Exit")

	local trigger = nil

	if this.LocalOnly then
		trigger = _EngineFuncs[178](_FFILocalFuncs[150](this.Matrix), true, OnEnterLocal, OnLeaveLocal)
	else
		AddOutput("All Player Exit")
		AddOutput("All Player Enter")

		trigger = _EngineFuncs[178](_FFILocalFuncs[150](this.Matrix), true, OnEnter, OnLeave)
	end

	if this.PerPeer then
		for slotPlayer = 0, 5 do
			AddOutput("Player " .. slotPlayer .. " Enter")
			AddOutput("Player " .. slotPlayer .. " Exit")
		end

		AddOutput("Player Local Enter")
		AddOutput("Player Local Exit")
		AddOutput("Player Enter PeersList")
		AddOutput("Player Exit PeersList")
	end

	AddThisPropertyBool("PerPeer")

	if this.BotSensitive then
		IsGoodPlayer = PID_IsMaster
	else
		IsGoodPlayer = PID_IsRealLocalPlayer
	end

	triggerShapeID = _CScript.S0634015610571084308541210234985703984251(trigger, Vector4(0), _FFILocalFuncs[119](this.Matrix) * 0.5)

	_FFILocalFuncs[37](triggerShapeID, 4)

	NbPlayerInside = 0
	MotionInside = {}

	_EngineFuncs[377](245, "OnNewPlayer")
end

function OnNewPlayer(playerID)
	local slotID = playerID

	_EngineFuncs[347]("[TRIGGERAREA] OnNewPlayer", playerID)

	MotionInside[slotID] = {}

	if PlayerInside[slotID] then
		PlayerInside[slotID] = 0
	end
end

SlotPerLuaCache = {}

function GetSlotFromLua(lua)
	local slotPlayer = LUA_GetPlayerID(lua)

	if slotPlayer then
		SlotPerLuaCache[lua] = slotPlayer
	else
		slotPlayer = SlotPerLuaCache[lua]
	end

	return slotPlayer
end

function OnEnter(motions, luas)
	local somePlayerEnter = false
	local players = {}

	for key, lua in pairs(luas) do
		if lua and lua >= 0 and LUA_IsFlagPresent(lua, 4) then
			local slotPlayer = GetSlotFromLua(lua)
			local motionSlot = MotionInside[slotPlayer]

			if not motionSlot then
				_EngineFuncs[347]("[TRIGGERAREA] bug", slotPlayer, MotionInside)
			end

			if not motionSlot[motions[key]] then
				motionSlot[motions[key]] = true

				if PlayerInside[slotPlayer] then
					PlayerInside[slotPlayer] = PlayerInside[slotPlayer] + 1
				else
					PlayerInside[slotPlayer] = 1
					NbPlayerInside = NbPlayerInside + 1

					table.insert(players, slotPlayer)
					_EngineFuncs[347]("[TRIGGERAREA] ##C950Player enter", slotPlayer)

					somePlayerEnter = true
				end
			end
		end
	end

	if somePlayerEnter then
		if this.PerPeer then
			for _, slotPlayer in ipairs(players) do
				CallOutput("Player " .. slotPlayer .. " Enter")

				if IsGoodPlayer(PID_GetPlayerIDFromSlot(slotPlayer)) then
					CallOutput("Player Local Enter", slotPlayer)
				end
			end

			CallOutput("Player Enter PeersList", players)
		end

		if NbPlayerInside == _CScript.S06480850196831883486609502349857039() then
			CallOutput("All Player Enter")
		end

		CallOutput("Player Enter", NbPlayerInside)
	end
end

function OnLeave(motions, luas)
	local somePlayerExit = false
	local allPlayerExit = true
	local players = {}

	for key, lua in pairs(luas) do
		if lua and lua >= 0 then
			local slotPlayer = GetSlotFromLua(lua)

			if PlayerInside[slotPlayer] then
				local motionSlot = MotionInside[slotPlayer]

				if motionSlot[motions[key]] then
					motionSlot[motions[key]] = nil
					PlayerInside[slotPlayer] = PlayerInside[slotPlayer] - 1

					if PlayerInside[slotPlayer] == 0 then
						PlayerInside[slotPlayer] = nil
						NbPlayerInside = NbPlayerInside - 1

						table.insert(players, slotPlayer)
						_EngineFuncs[347]("[TRIGGERAREA] ##C950Player exit", slotPlayer)

						somePlayerExit = true
					end
				end
			end
		end
	end

	for _, numberOfPart in pairs(PlayerInside) do
		if numberOfPart ~= 0 then
			allPlayerExit = false

			break
		end
	end

	if somePlayerExit then
		if this.PerPeer then
			for _, slotPlayer in ipairs(players) do
				CallOutput("Player " .. slotPlayer .. " Exit")

				if IsGoodPlayer(PID_GetPlayerIDFromSlot(slotPlayer)) then
					CallOutput("Player Local Exit", slotPlayer)
				end
			end

			CallOutput("Player Exit PeersList", players)
		end

		CallOutput("Player Exit", NbPlayerInside)

		if allPlayerExit then
			CallOutput("All Player Exit")
		end
	end
end

function OnEnterLocal(motions, luas)
	local playerLua = _EngineFuncs[352](this.World, 44)
	local somePlayerEnter = false

	for key, lua in pairs(luas) do
		if lua == playerLua then
			PlayerInside[lua] = PlayerInside[lua] and PlayerInside[lua] + 1 or 1

			if PlayerInside[lua] == 1 then
				somePlayerEnter = true
			end
		end
	end

	if somePlayerEnter then
		CallOutput("Player Enter")
	end
end

function OnLeaveLocal(motions, luas)
	local playerLua = _EngineFuncs[352](this.World, 44)
	local somePlayerExit = false

	for key, lua in pairs(luas) do
		if lua == playerLua then
			PlayerInside[lua] = PlayerInside[lua] - 1

			if PlayerInside[lua] == 0 then
				somePlayerExit = true
			end
		end
	end

	if somePlayerExit then
		CallOutput("Player Exit")
	end
end
