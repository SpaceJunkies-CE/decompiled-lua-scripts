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

function InitAI()
	NbSlot = 3
	SlotFull = {}
	NbSlotFree = NbSlot
	NbShootByWeapon = {}
	LocalPlayerGiftLua = nil
	PlayerInLockerRoom = {}
	PlayerPreviousIK = {}
	RewardRoomManagerLua = nil

	math.randomseed(_CScript.S09231836102136961342571202349857039())
end

function OnLoadWorld(parameters, worldName)
	WorldParameter = parameters
end

function End()
	return
end

function GetAndReserveAFreeSlot()
	if NbSlotFree > 0 then
		local num = math.random(NbSlotFree)
		NbSlotFree = NbSlotFree - 1
		local j = 1

		for i = 1, NbSlot do
			if not SlotFull[i] then
				if j == num then
					SlotFull[i] = true

					return i
				else
					j = j + 1
				end
			end
		end
	end

	return nil
end

function SetFreeSlot(slot)
	if SlotFull[slot] then
		SlotFull[slot] = nil
		NbSlotFree = NbSlotFree + 1
	else
		_EngineFuncs[351](string.format("[GPP] Slot %s already free", slot))
	end
end

function AddShoot(weaponID, nbShoot)
	NbShootByWeapon[weaponID] = (NbShootByWeapon[weaponID] or 0) + (nbShoot or 1)
end

function GetAndResetShoot(weaponID)
	if weaponID then
		local ret = NbShootByWeapon[weaponID] or 0
		NbShootByWeapon[weaponID] = 0

		return ret
	end

	return 0
end

function RegisterLocalPlayerGift(giftLua)
	LocalPlayerGiftLua = giftLua
end

function UnregisterLocalPlayerGift(giftLua)
	if giftLua == LocalPlayerGiftLua then
		LocalPlayerGiftLua = nil
	end
end

function GetLocalPlayerGift()
	return LocalPlayerGiftLua
end

function SetPlayerInLockerRoom(playerID, inside, autoKickRemainingTime)
	PlayerInLockerRoom[playerID] = inside and {
		Inside = true,
		AutoKickRemainingTime = autoKickRemainingTime
	} or nil

	if not autoKickRemainingTime then
		_EngineFuncs[387](298, playerID, inside)
	end
end

function GetPlayerInLockerRoom(playerID)
	return PlayerInLockerRoom[playerID]
end

function SetPlayerPreviousIKState(playerID, ikState)
	PlayerPreviousIK[playerID] = ikState
end

function GetPlayerPreviousIKState(playerID)
	return PlayerPreviousIK[playerID]
end

function SetRewardRoomManagerLua(lua)
	RewardRoomManagerLua = lua
end

function GetRewardRoomManagerLua()
	return RewardRoomManagerLua
end

FakePlayers = {}

function AddFakePlayer(pid, peer)
	FakePlayers[pid] = peer
end

function RemoveFakePlayer(pid)
	FakePlayers[pid] = nil
end

function GetFakePlayers()
	return FakePlayers
end

PID = {}

function PID_SetLua(pid, lua)
	PID[pid] = {
		Lua = lua,
		NetID = LUA_GetNetID(lua)
	}
end

function PID_GetLua(pid)
	return PID[pid] and PID[pid].Lua
end

function PID_GetNetID(pid)
	return PID[pid] and PID[pid].NetID
end
