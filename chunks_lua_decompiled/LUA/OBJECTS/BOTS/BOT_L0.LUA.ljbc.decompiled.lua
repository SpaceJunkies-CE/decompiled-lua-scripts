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

dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")

function DrawInfoEnable()
	return _EngineFuncs[352](-1, 100)
end

IsDumb = _CScript.S0012161490807920329185850234985703984251463("DumbBot")
ALLOW_USE_SABER = false
ALLOW_USE_SHIELD = false
AIM_SKILL = 1
SEE_BEHIND = true
USE_BOOST = true
ACCEPT_FIGTH = true
CLOSE_COMBAT_DISTANCE_MIN = 1200 + (1 - AIM_SKILL) * 1000
MAX_DISTANCE = 40000
AIM_CONVERGE_SPEED = 1
local I_AM_NAKED = true
local MAX_GUN_RANGE = 0
MAN_SPAWN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SPAWN.LUA")
NAVMESH = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\BOTS\\BOT_NAVMESH.LUA")
CIRCLETEX = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\WhiteCircle.png")
MAN_DATABASES = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\AI\\MAN_DATABASES.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
KKKKK = 0
KKKKKZ = 400
local TRIGGER_R = 0
local TRIGGER_L = 0
local SHOULDER_R = 0
local SHOULDER_L = 0
local VIEWANGLE = Vector2(0, 0)
local TypToText = {
	"TELEPORTER",
	"SMALL_HEALTH",
	"SMALL_ARMOR",
	"BIG_HEALTH",
	"BIG_ARMOR",
	"WEAPON_SPAWN",
	"LOCKER_ROOM",
	"RESPAWNATOR",
	"AI3C",
	"BALL",
	"NAVMESH",
	"BUTTON",
	"TARGET"
}
local ImportanceToReach = {
	10,
	1,
	1,
	1,
	0.001,
	10,
	0.001,
	10,
	0.001,
	0.1,
	0.001,
	nil,
	0
}
BOT_MISSIONTABLE = {}
BOT_RAYMOTIONDEFERED = {}
BOT_MISSIONTABLE_Sorted = {}
local TwoHandsGuns = {
	nil,
	nil,
	nil,
	true,
	true,
	true,
	[21.0] = true,
	[12.0] = true
}
local KnownGuns = {
	1,
	1,
	nil,
	1,
	1,
	1,
	1,
	1,
	[21.0] = 1,
	[12.0] = 1
}
local GunsIdToText = {
	[0] = "NONE",
	"SUNBLASTER",
	"ROCKET_LAUNCHER",
	"SATAN_HEAL",
	"SLINGSHOT",
	"RAILGUN",
	"GATLING",
	"DOUBLE_BARREL",
	"LIGHTSABER",
	"SHIELD",
	"WHIP",
	"BIOGUN",
	"SHOTGUN",
	"HOLOGRAPH",
	"EMP",
	"SONAR",
	"ARMORY",
	"LURE",
	"DRONE",
	"MEDKIT",
	"WALL",
	"BOW"
}
local GunFarLimit = {
	nil,
	10000000,
	nil,
	10000000,
	10000000,
	nil,
	nil,
	200,
	[21.0] = 10000000
}
local CloseCombatGun = {
	true,
	nil,
	nil,
	nil,
	nil,
	true,
	true,
	true,
	[12.0] = true
}
local BulletSpeeds = {}

function OnDatabasesUpdated()
	local sunblasterProperties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", 1, "EquipmentProperties") or {}
	GunFarLimit[1] = (sunblasterProperties.ShootRangeNear + sunblasterProperties.ShootRangeFar) * 0.5
	BulletSpeeds[1] = sunblasterProperties.RaySpeed
	local shotgunProperties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", 12, "EquipmentProperties") or {}
	GunFarLimit[12] = (shotgunProperties.ShootRangeNear + shotgunProperties.ShootRangeFar) * 0.5
	local gatlingProperties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", 6, "EquipmentProperties") or {}
	GunFarLimit[6] = (gatlingProperties.ShootRangeNear + gatlingProperties.ShootRangeFar) * 0.5
	BulletSpeeds[6] = gatlingProperties.RaySpeed
	local doublebarrelProperties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", 7, "EquipmentProperties") or {}
	GunFarLimit[7] = doublebarrelProperties.ShootRangeMax
	BulletSpeeds[7] = doublebarrelProperties.RaySpeed
	local slingshotProperties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", 4, "EquipmentProperties") or {}
	BulletSpeeds[4] = slingshotProperties.MaxImpulse
	slingshotProperties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", 21, "EquipmentProperties") or {}
	BulletSpeeds[21] = slingshotProperties.MaxImpulse
end

_EngineFuncs[357](MAN_DATABASES, "RegisterOnDatabasesUpdatedCallback", _CScript.S03770792633994897650922102349857039842514(), "OnDatabasesUpdated", true)

MYAI3C = nil
local MYHREF = nil
StackRays_1 = {}
StackRays_2 = {}
StackRays_3 = {}

function ResetMapLoaded()
	MYAI3C = nil
	LASTGOBACK = nil
	BOT_MISSIONTABLE = {}
	BOT_MISSIONTABLE_Sorted = {}
	StackRays_1 = {}
	StackRays_2 = {}
	StackRays_3 = {}
	MotionHead = nil
	MotionBody = nil
	AIM_SKILL = nil
	I_AM_IN_LOBBY = nil
end

_EngineFuncs[377](201, "ResetMapLoaded")

local PushPattern = {}

function CreatePushPattrn_IDX(T, S, TimeL, IdxHand)
	if PushPattern[IdxHand] == nil then
		PushPattern[IdxHand] = {
			T,
			S,
			TimeL,
			_CScript.S09231836102136961342571202349857039()
		}
	end
end

function CreatePushPattrn_TRTLSRSL(TR, TL, SR, SL, TimeL, SwapHand)
	if SwapHand then
		SL = SR
		SR = SL
		TL = TR
		TR = TL
	end

	if PushPattern[1] == nil and PushPattern[2] == nil then
		PushPattern[1] = {
			TL,
			SL,
			TimeL,
			_CScript.S09231836102136961342571202349857039()
		}
		PushPattern[2] = {
			TR,
			SR,
			TimeL,
			_CScript.S09231836102136961342571202349857039()
		}
	end
end

function PlayPushPattrn()
	SHOULDER_L = 0
	SHOULDER_R = 0
	TRIGGER_L = 0
	TRIGGER_R = 0

	for i = 1, 2 do
		SHOULDER_L = SHOULDER_R
		TRIGGER_L = TRIGGER_R
		SHOULDER_R = 0
		TRIGGER_R = 0

		if PushPattern[i] then
			local Idx = 31 * (_CScript.S09231836102136961342571202349857039() - PushPattern[i][4]) / PushPattern[i][3]

			if Idx > 31 or Idx < 0 then
				PushPattern[i] = nil
			end

			Idx = 2^math.floor(Idx)

			if PushPattern[i] then
				if bit.band(PushPattern[i][1], Idx) ~= 0 then
					TRIGGER_R = 100
				end

				if bit.band(PushPattern[i][2], Idx) ~= 0 then
					SHOULDER_R = 100
				end
			end
		end
	end
end

function ManageWeapon(Follower, MyPos, GoalPos, TimeToTarget, DistanceToTarget)
	TRIGGER_R = 0
	TRIGGER_L = 0
	SHOULDER_R = 0
	SHOULDER_L = 0

	if not MYAI3C then
		return
	end

	local H = {}
	local FollowerIsEnemy = Follower[5]
	local objectInHand = _EngineFuncs[352](MYAI3C, 27)
	H[1] = objectInHand[1]
	H[2] = objectInHand[2]
	local RIGHTHANDL = 2
	local SecendHand = 2 - RIGHTHANDL + 1
	local IsSwap = 0
	TypeOfFlingue = nil
	TypeOfFlingue2cnd = nil

	if H[RIGHTHANDL] then
		TypeOfFlingue = _EngineFuncs[352](H[RIGHTHANDL], 5)
	end

	if H[SecendHand] then
		TypeOfFlingue2cnd = _EngineFuncs[352](H[SecendHand], 5)
	end

	I_AM_NAKED = not TypeOfFlingue and not TypeOfFlingue2cnd
	MAX_GUN_RANGE = 0
	MAX_GUN_RANGE_2ndHand = 0

	if TypeOfFlingue and GunFarLimit[TypeOfFlingue] then
		MAX_GUN_RANGE = GunFarLimit[TypeOfFlingue]
	end

	if TypeOfFlingue2cnd and GunFarLimit[TypeOfFlingue2cnd] then
		MAX_GUN_RANGE_2ndHand = GunFarLimit[TypeOfFlingue2cnd]
	end

	if not _EngineFuncs[352](MYAI3C, 17) then
		LASTGOBACK = nil

		CreatePushPattrn_TRTLSRSL(252645135, 0, 0, 0, 400, RIGHTHANDL == 2)
	end

	local NeedSaber = false
	local NeedShield = false

	if FollowerIsEnemy and (MyPos - Follower[1]):Norm() < 1500 and (TypeOfFlingue == 8 or not TypeOfFlingue or not CloseCombatGun[TypeOfFlingue]) then
		NeedSaber = ALLOW_USE_SABER
	end

	if FollowerIsEnemy then
		if TypeOfFlingue2cnd == nil and TwoHandsGuns[TypeOfFlingue] == nil then
			NeedShield = ALLOW_USE_SHIELD
		elseif FollowerIsEnemy and GunFarLimit[TypeOfFlingue] and GunFarLimit[TypeOfFlingue] < (MyPos - Follower[1]):Norm() then
			NeedShield = ALLOW_USE_SHIELD
		end
	end

	local ShieldIsHere = false

	if TypeOfFlingue2cnd and TypeOfFlingue2cnd == 9 then
		ShieldIsHere = true
	end

	local ScndHandTrigger = FollowerIsEnemy and NeedShield and 4294967287.0 or 0

	if NeedShield and TypeOfFlingue2cnd ~= 9 then
		CreatePushPattrn_IDX(0, 16777215, 1200, SecendHand)
	elseif not NeedShield and TypeOfFlingue2cnd == 9 then
		CreatePushPattrn_IDX(0, 255, 600, SecendHand)
	end

	if not NeedSaber and Follower[2] == 6 then
		local VectorToDest = Follower[1] - BotCamMat.T
		local DistanceToDestr = VectorToDest:Norm()
		local OkToGrabb = false

		if DistanceToDestr < 150 then
			OkToGrabb = true
		elseif TimeToTarget < 300 then
			OkToGrabb = true
		end

		if OkToGrabb then
			if H[RIGHTHANDL] then
				if H[SecendHand] == nil then
					CreatePushPattrn_IDX(4294967295.0, 0, 1000, SecendHand)
				else
					CreatePushPattrn_IDX(2147483392, 15, 1600, SecendHand)
				end
			else
				CreatePushPattrn_IDX(4294967295.0, 0, 1000, RIGHTHANDL)
			end
		end
	end

	if H[RIGHTHANDL] and _EngineFuncs[357](H[RIGHTHANDL], "AmIEmptyOfAmmo") then
		CreatePushPattrn_IDX(0, 268435440, 800, RIGHTHANDL)
	end

	if H[SecendHand] and _EngineFuncs[357](H[SecendHand], "AmIEmptyOfAmmo") then
		CreatePushPattrn_IDX(0, 268435440, 800, SecendHand)
	end

	if TypeOfFlingue and FollowerIsEnemy then
		if NeedSaber and TypeOfFlingue ~= 8 then
			CreatePushPattrn_IDX(0, 16711935, 400, RIGHTHANDL)
		elseif not NeedSaber and TypeOfFlingue == 8 then
			CreatePushPattrn_IDX(0, 255, 500, RIGHTHANDL)
		elseif KnownGuns[TypeOfFlingue] then
			if H[SecendHand] and H[SecendHand] ~= H[RIGHTHANDL] and TwoHandsGuns[TypeOfFlingue] and not NeedShield then
				CreatePushPattrn_IDX(0, 65535, 800, SecendHand)
			end

			if FollowerIsEnemy and DistanceToTarget < MAX_GUN_RANGE then
				if TypeOfFlingue == 6 then
					CreatePushPattrn_TRTLSRSL(4294967295.0, 4294967295.0, 0, 0, 1000, RIGHTHANDL == 2)
				elseif TypeOfFlingue == 1 then
					if _EngineFuncs[357](H[RIGHTHANDL], "NeedToReload") then
						CreatePushPattrn_IDX(4294901760.0, 4080, 800, RIGHTHANDL)
					else
						CreatePushPattrn_IDX(4279234815.0, 0, 200, RIGHTHANDL)
					end
				elseif TypeOfFlingue == 4 then
					CreatePushPattrn_TRTLSRSL(268435200, 268435455, 0, 0, 1000, RIGHTHANDL == 2)
				elseif TypeOfFlingue == 21 then
					CreatePushPattrn_TRTLSRSL(268435200, 268435455, 0, 0, 1000, RIGHTHANDL == 2)
				elseif TypeOfFlingue == 12 then
					CreatePushPattrn_TRTLSRSL(4294967295.0, 4278255360.0, 0, 0, 1000, RIGHTHANDL == 2)
				elseif TypeOfFlingue == 5 then
					CreatePushPattrn_TRTLSRSL(4278190080.0, 0, 0, 0, 500, RIGHTHANDL == 2)
				elseif TypeOfFlingue == 2 then
					CreatePushPattrn_IDX(4294901760.0, 0, 800, RIGHTHANDL)
				elseif TypeOfFlingue == 7 then
					CreatePushPattrn_IDX(16777215, 0, 500, RIGHTHANDL)
				elseif TypeOfFlingue == 8 then
					CreatePushPattrn_IDX(15, 0, 1000, RIGHTHANDL)
				end
			else
				if TypeOfFlingue == 1 and _EngineFuncs[357](H[RIGHTHANDL], "NeedToReload") then
					CreatePushPattrn_IDX(4294901760.0, 4080, 800, RIGHTHANDL)
				end

				if TypeOfFlingue2cnd == 1 and _EngineFuncs[357](H[SecendHand], "NeedToReload") then
					CreatePushPattrn_IDX(4294901760.0, 4080, 800, SecendHand)
				end
			end
		elseif NeedSaber then
			CreatePushPattrn_IDX(0, 16711935, 500, RIGHTHANDL)
		else
			CreatePushPattrn_IDX(0, 65535, 800, RIGHTHANDL)
		end
	elseif NeedSaber then
		CreatePushPattrn_IDX(0, 255, 200, RIGHTHANDL)
	elseif NeedShield then
		CreatePushPattrn_TRTLSRSL(0, ScndHandTrigger, 0, 0, 200, RIGHTHANDL == 2)
	end

	if FollowerIsEnemy and DistanceToTarget < MAX_GUN_RANGE_2ndHand then
		if TypeOfFlingue2cnd == 6 then
			CreatePushPattrn_TRTLSRSL(4294967295.0, 4294967295.0, 0, 0, 1000, SecendHand == 2)
		elseif TypeOfFlingue2cnd == 1 then
			if _EngineFuncs[357](H[SecendHand], "NeedToReload") then
				CreatePushPattrn_IDX(4294901760.0, 4080, 800, SecendHand)
			else
				CreatePushPattrn_IDX(4279234815.0, 0, 200, SecendHand)
			end
		elseif TypeOfFlingue2cnd == 4 then
			CreatePushPattrn_TRTLSRSL(268435200, 268435455, 0, 0, 1000, SecendHand == 2)
		elseif TypeOfFlingue2cnd == 21 then
			CreatePushPattrn_TRTLSRSL(268435200, 268435455, 0, 0, 1000, SecendHand == 2)
		elseif TypeOfFlingue2cnd == 12 then
			CreatePushPattrn_TRTLSRSL(4294967295.0, 4278255360.0, 0, 0, 1000, SecendHand == 2)
		elseif TypeOfFlingue2cnd == 5 then
			CreatePushPattrn_TRTLSRSL(4294901760.0, 65535, 0, 0, 800, SecendHand == 2)
		elseif TypeOfFlingue2cnd == 2 then
			CreatePushPattrn_IDX(4294901760.0, 0, 800, SecendHand)
		elseif TypeOfFlingue2cnd == 7 then
			CreatePushPattrn_IDX(16777215, 0, 500, SecendHand)
		elseif TypeOfFlingue2cnd == 8 then
			CreatePushPattrn_IDX(15, 0, 1000, SecendHand)
		end

		if ShieldIsHere then
			CreatePushPattrn_IDX(4294967295.0, 0, 200, SecendHand)
		end
	end

	if I_AM_NAKED then
		ImportanceToReach[6] = 10
	else
		ImportanceToReach[6] = 0.05
	end

	PlayPushPattrn()

	MAX_GUN_RANGE = math.max(MAX_GUN_RANGE, MAX_GUN_RANGE_2ndHand)
end

function Bot_AddLongMove(HKEY, Destination, typ, Importancy, IsEnemy__)
	if BOT_MISSIONTABLE[HKEY] == nil then
		local NewKey = {
			Destination * 1,
			typ,
			Importancy,
			_CScript.S09231836102136961342571202349857039() - 100000,
			IsEnemy__,
			Vector4(0, 0, 0, 1),
			0,
			false,
			true
		}
		BOT_MISSIONTABLE[HKEY] = NewKey
		BOT_MISSIONTABLE_Sorted[#BOT_MISSIONTABLE_Sorted + 1] = HKEY
	else
		local NewKey = BOT_MISSIONTABLE[HKEY]

		_CScript.S031901608211730082787987023498570398(NewKey[6], Destination)
		_CScript.S03221697636299790087514202349857039842514(NewKey[6], NewKey[1])
		_CScript.S03211707961981109325880502349857039842514(NewKey[6], 1000 / _CScript.S0920048163272665575829650234985703984())
		_CScript.S031901608211730082787987023498570398(NewKey[1], Destination)

		NewKey[3] = Importancy
		NewKey[5] = IsEnemy__
		NewKey[9] = true
	end
end

function ManageLongMoves(BotCamMat)
	_CScript.S07370095462542705278295602349857("++++ ManageLongMoves 1 ")

	for HKEY, VALUE in pairs(BOT_MISSIONTABLE) do
		if VALUE[9] == false then
			BOT_MISSIONTABLE[HKEY] = nil
		end
	end

	for i = 1, #BOT_MISSIONTABLE_Sorted do
		while BOT_MISSIONTABLE_Sorted[i] and not BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[i]] do
			table.remove(BOT_MISSIONTABLE_Sorted, i)
		end
	end

	for i, VALUE in ipairs(BOT_RAYMOTIONDEFERED) do
		if BOT_MISSIONTABLE[VALUE.Idx] then
			BOT_MISSIONTABLE[VALUE.Idx][8] = _EngineFuncs[181]({
				VALUE.MR
			})[VALUE.MR] == nil
			BOT_MISSIONTABLE[VALUE.Idx][10] = nil
		end
	end

	BOT_RAYMOTIONDEFERED = {}
	local RayCounter = 0
	local LocRAtimeCounter = bit.band(RAtimeCounter, 7)

	for HKEY, VALUE in pairs(BOT_MISSIONTABLE) do
		RayCounter = RayCounter + 1

		if bit.band(RayCounter, 7) == LocRAtimeCounter then
			local Direction = VALUE[1] - BotCamMat.T
			local Dist = Direction:Norm()

			if Dist > 0.001 then
				Direction = Direction:Normalize()

				if VALUE[3] > 0 and Dist > 0.1 and Dist < 100000 then
					VALUE[10] = _EngineFuncs[190](BotCamMat.T, Direction, Dist, {}, 1, bit.bnot(bit.bor(1048576, 1073741824, 268435456, 8192)) - 6278, 2)

					if VALUE[10] == 0 then
						VALUE[10] = nil

						_EngineFuncs[351]("CreateDefferedRes ZARBI!!")
					end

					if VALUE[10] then
						BOT_RAYMOTIONDEFERED[#BOT_RAYMOTIONDEFERED + 1] = {
							Idx = HKEY,
							MR = VALUE[10]
						}
					end
				end
			end
		end
	end

	_CScript.S0739085425373811416208320234985()
	_CScript.S07370095462542705278295602349857("++++ ManageLongMoves 2 ")

	if #BOT_MISSIONTABLE_Sorted > 16 then
		for i = 1, #BOT_MISSIONTABLE_Sorted - 16 do
			local V1 = BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[i]][3]
			local V2 = BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[i + 16]][3]

			if not BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[i]][8] then
				V1 = 0
			end

			if not BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[i + 16]][8] then
				V2 = 0
			end

			if V1 < V2 then
				BOT_MISSIONTABLE_Sorted[i + 16] = BOT_MISSIONTABLE_Sorted[i]
				BOT_MISSIONTABLE_Sorted[i] = BOT_MISSIONTABLE_Sorted[i + 16]
			end
		end
	end

	for i = 1, #BOT_MISSIONTABLE_Sorted - 1 do
		local V1 = BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[i]][3]
		local V2 = BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[i + 1]][3]

		if not BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[i]][8] then
			V1 = 0
		end

		if not BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[i + 1]][8] then
			V2 = 0
		end

		if V1 < V2 then
			BOT_MISSIONTABLE_Sorted[i + 1] = BOT_MISSIONTABLE_Sorted[i]
			BOT_MISSIONTABLE_Sorted[i] = BOT_MISSIONTABLE_Sorted[i + 1]
		end

		BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[i]][7] = i
	end

	_CScript.S0739085425373811416208320234985()
end

function CreateRay(Src, Dst)
	local VD = Dst - Src
	local VL = VD:Norm()

	VD:Normalize()

	VD.w = 1
	Src.w = 1
	local Ret = _EngineFuncs[190](Dst, VD * -1, VL, {}, 1, bit.bnot(bit.bor(1048576, 1073741824, 268435456, 8192)) - 6278, 2)

	if Ret == 0 then
		Ret = nil

		_EngineFuncs[351]("CreateDefferedRes ZARBI!!")
	end

	return Ret
end

function ManageStacked(TargetStruct, GoalPosition, BotCamMat)
	local RLUD = Vector2(0, 0)
	StackRays_2 = StackRays_1
	StackRays_1 = StackRays_2
	StackRays_2 = {
		CreateRay(BotCamMat.T - Vector4(0, 0, 180, 1), GoalPosition),
		CreateRay(BotCamMat.T - BotCamMat.I * 50, GoalPosition),
		CreateRay(BotCamMat.T + BotCamMat.I * 50, GoalPosition),
		CreateRay(BotCamMat.T + Vector4(0, 0, 100, 1), GoalPosition),
		_CScript.S09170199977691478543139802349857039842() + 1
	}

	if _CScript.S09170199977691478543139802349857039842() == StackRays_1[#StackRays_1] then
		if StackRays_1[4] and _EngineFuncs[181]({
			StackRays_1[4]
		})[StackRays_1[4]] ~= nil then
			RLUD.y = -100
		end

		if StackRays_1[1] and _EngineFuncs[181]({
			StackRays_1[1]
		})[StackRays_1[1]] ~= nil then
			RLUD.y = 100
		end

		if StackRays_1[2] and _EngineFuncs[181]({
			StackRays_1[2]
		})[StackRays_1[2]] ~= nil then
			RLUD.x = 100
		end

		if StackRays_1[3] and _EngineFuncs[181]({
			StackRays_1[3]
		})[StackRays_1[3]] ~= nil then
			RLUD.x = -100
		end
	end

	if RLUD:Norm() == 0 and TargetStruct[5] and (BotCamMat.T - GoalPosition):Norm() > 500 then
		RLUD.x = math.cos(_CScript.S09231836102136961342571202349857039() / 500) * 2
		RLUD.y = math.sin(_CScript.S09231836102136961342571202349857039() / 500) * 2
	end

	return RLUD
end

LastTimeIWasDead = _CScript.S09231836102136961342571202349857039()

function BotMove_ShortTerm(GoalPosition, GoalViewPoint, BotCamMat, TargetStruct, TimeToTarget)
	local UnStack = true

	if TargetStruct and not TargetStruct[8] then
		return
	end

	if TargetStruct and TargetStruct[5] then
		local Renorm = BotCamMat.T - GoalPosition
		local RenormNorm = Renorm:Norm()

		if RenormNorm < CLOSE_COMBAT_DISTANCE_MIN then
			GoalPosition = GoalPosition + Renorm * CLOSE_COMBAT_DISTANCE_MIN / RenormNorm
		end
	end

	local PGoalViewPoint = nil

	if GoalViewPoint then
		PGoalViewPoint = GoalViewPoint * 1
	end

	local IamAlive = not MYAI3C or _EngineFuncs[352](MYAI3C, 17)

	if not IamAlive then
		LastTimeIWasDead = _CScript.S09231836102136961342571202349857039()
	end

	if (not LASTGOBACK or _CScript.S09231836102136961342571202349857039() - LASTGOBACK[3] > 50) and TargetStruct and TargetStruct[5] and _CScript.S09231836102136961342571202349857039() - LastTimeIWasDead > 1000 then
		LASTGOBACK = {
			BotCamMat.T * 1,
			GoalViewPoint * 1,
			_CScript.S09231836102136961342571202349857039()
		}
	end

	if LASTGOBACK and _CScript.S09231836102136961342571202349857039() - LASTGOBACK[3] > 2000 or MYAI3C and not _EngineFuncs[352](MYAI3C, 17) then
		LASTGOBACK = nil
	end

	if LASTGOBACK then
		if MYAI3C and not _EngineFuncs[352](MYAI3C, 17) then
			LASTGOBACK = nil
		elseif TargetStruct and not TargetStruct[5] then
			GoalPosition = LASTGOBACK[1] * 1
			GoalViewPoint = LASTGOBACK[2] * 1
			UnStack = false
		end
	end

	if not GoalPosition then
		return
	end

	local DistanceToTarget = 0
	local RotFac = 0.1 * _CScript.S0920048163272665575829650234985703984() / 16.666666666666668

	if TargetStruct[5] then
		local BulletSpeed = TypeOfFlingue and BulletSpeeds[TypeOfFlingue] or TypeOfFlingue2cnd and BulletSpeeds[TypeOfFlingue2cnd] or 100000
		DistanceToTarget = (GoalViewPoint - BotCamMat.T):Norm()
		local EstimatedTTTT = DistanceToTarget / BulletSpeed
		local SpeepDif = TargetStruct[6] * 1

		if MYHREF and BOT_MISSIONTABLE[MYHREF] then
			SpeepDif = SpeepDif - BOT_MISSIONTABLE[MYHREF][6]
		end

		GoalViewPoint = GoalViewPoint + SpeepDif * (EstimatedTTTT + 2 * _CScript.S0920048163272665575829650234985703984() / 1000)
		local VectorError = Vector4(math.cos(_CScript.S09231836102136961342571202349857039() / 250), math.cos(_CScript.S09231836102136961342571202349857039() / 324), math.cos(_CScript.S09231836102136961342571202349857039() / 184), 0)

		VectorError:Normalize()

		GoalViewPoint = GoalViewPoint + VectorError * (1 - AIM_SKILL) * math.min(DistanceToTarget, 1000) * 0.2
		RotFac = 1.8 * math.max(AIM_SKILL, 0.05)
		AIM_CONVERGE_SPEED = math.min(AIM_CONVERGE_SPEED + _CScript.S0920048163272665575829650234985703984() * (0.1 + AIM_SKILL * 8) / 8000, 1)
	else
		AIM_CONVERGE_SPEED = 0
	end

	ManageWeapon(TargetStruct, BotCamMat.T, GoalPosition, TimeToTarget, DistanceToTarget)

	local HelmetSpaceVecDest = GoalViewPoint - BotCamMat.T
	HelmetSpaceVecDest.w = 0
	HelmetSpaceVecDest = _FFILocalFuncs[159](BotCamMat) * HelmetSpaceVecDest
	local VIEWANGLE_Add = Vector2(0, 0)
	local GoalMHelemt = (HelmetSpaceVecDest * 1):Normalize()

	if GoalMHelemt.z > 0 then
		VIEWANGLE_Add.x = GoalMHelemt.x * -RotFac
		VIEWANGLE_Add.y = -VIEWANGLE.y * 0.1
	else
		VIEWANGLE_Add.x = GoalMHelemt.x * -RotFac
		VIEWANGLE_Add.y = GoalMHelemt.y * RotFac
	end

	if VIEWANGLE_Add:Norm() > 0.25 then
		VIEWANGLE_Add = VIEWANGLE_Add * 0.25 / VIEWANGLE_Add:Norm()
	end

	PREVIOUSVIEWANGLE_Add = PREVIOUSVIEWANGLE_Add or Vector2(0, 0)

	if not TargetStruct[5] then
		local BldFct = 0.85^(_CScript.S0920048163272665575829650234985703984() / 16.666666666666668)
		VIEWANGLE_Add = VIEWANGLE_Add * (1 - BldFct) + PREVIOUSVIEWANGLE_Add * BldFct
	end

	VIEWANGLE = VIEWANGLE + VIEWANGLE_Add
	PREVIOUSVIEWANGLE_Add = VIEWANGLE_Add * 1 or Vector2(0, 0)
	VIEWANGLE.y = math.max(math.min(VIEWANGLE.y, 1.4959965238095236), -1.4959965238095236)

	if VIEWANGLE.x > 6.2831854 then
		VIEWANGLE.x = VIEWANGLE.x - 6.2831854
	end

	if VIEWANGLE.x < -6.2831854 then
		VIEWANGLE.x = VIEWANGLE.x + 6.2831854
	end

	local BOOST = false
	LastVIEWANGLE = VIEWANGLE * 1
	local HelmetSpaceVecDestXX = _FFILocalFuncs[159](BotCamMat) * GoalPosition

	if HelmetSpaceVecDestXX:Norm() > 300 then
		BOOST = USE_BOOST
	end

	local Factor2 = false

	if TargetStruct[5] and HelmetSpaceVecDestXX:Norm() < 300 then
		BOOST = false
		Factor2 = true
	end

	local HelmetMatrix = Matrix()

	_FFILocalFuncs[153](HelmetMatrix, "I", VIEWANGLE.y)
	_FFILocalFuncs[153](HelmetMatrix, "Y", VIEWANGLE.x)

	local RLUD = Vector2(0, 0)

	if UnStack then
		RLUD = ManageStacked(TargetStruct, GoalPosition, BotCamMat)
	end

	if I_AM_IN_LOBBY then
		_EngineFuncs[353](-1, 12, -1, 0, 0, false)

		return
	end

	_EngineFuncs[353](-1, 11, VIEWANGLE)

	if IsDumb then
		_EngineFuncs[353](-1, 12, 0, 0, 0, false)
	else
		_EngineFuncs[353](-1, 12, Factor2 and 0 or math.max(math.min(HelmetSpaceVecDestXX.z * -0.01, 1), -1)^3, (Factor2 and 0 or math.max(math.min(-HelmetSpaceVecDestXX.x * -0.01, 1), -1)^3) + RLUD.x, (Factor2 and 0 or math.max(math.min((BotCamMat.T.z - GoalPosition.z) * 0.01 * -0.01, 1), -1)^3) + RLUD.y, BOOST)
		_EngineFuncs[353](-1, 13, TRIGGER_L, TRIGGER_R, SHOULDER_L, SHOULDER_R)
	end
end

function BotUpdate()
	_EngineFuncs[353](-1, 11, Vector2(0, 0))
	_EngineFuncs[353](-1, 12, 0, 0, 0, false)
	_EngineFuncs[353](-1, 13, 0, 0, 0, 0)

	if not MYAI3C then
		return
	end

	MotionBody = MotionBody or _EngineFuncs[357](MYAI3C, "MotionBody")
	MotionHead = MotionHead or _EngineFuncs[357](MYAI3C, "MotionHead")

	if I_AM_IN_LOBBY == nil then
		I_AM_IN_LOBBY = _EngineFuncs[357](MENUWORLD, "IsCurrentWorldLobby")
	end

	if not AIM_SKILL then
		local SKILLSTRUCT = _EngineFuncs[357](MYAI3C, "this", "BehaviorParam") or {}
		ALLOW_USE_SABER = SKILLSTRUCT.ALLOW_USE_SABER or false
		ALLOW_USE_SHIELD = SKILLSTRUCT.ALLOW_USE_SHIELD or false
		AIM_SKILL = SKILLSTRUCT.AIM_SKILL or 1
		SEE_BEHIND = SKILLSTRUCT.SEE_BEHIND or true
		USE_BOOST = SKILLSTRUCT.USE_BOOST or true
		SEE_BEHIND = true
	end

	BotCamMat = _FFILocalFuncs[260]() * _FFILocalFuncs[78](MotionBody)
	BotCamMat.T = _FFILocalFuncs[79](MotionHead)
	RAtimeCounter = RAtimeCounter and RAtimeCounter + 1 or 0
	local Target, TargetStruct = nil

	if BOT_MISSIONTABLE_Sorted[1] and BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[1]] and BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[1]][8] and BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[1]][3] ~= 0 then
		Target = BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[1]][1]
		TargetStruct = BOT_MISSIONTABLE[BOT_MISSIONTABLE_Sorted[1]]
	end

	local TimeToTarget = 1000000

	if TargetStruct and MYHREF and BOT_MISSIONTABLE[MYHREF] then
		local VectorToDest = TargetStruct[1] - BotCamMat.T
		local DistanceToDestr = VectorToDest:Norm()
		VectorToDest = VectorToDest:Normalize()
		local SpeedToDest = VectorToDest * BOT_MISSIONTABLE[MYHREF][6]

		if SpeedToDest < 0.001 then
			SpeedToDest = 0.001
		end

		SpeedToDest = SpeedToDest - VectorToDest * TargetStruct[6]
		TimeToTarget = 1000 * DistanceToDestr / SpeedToDest

		if TimeToTarget <= 0 then
			TimeToTarget = 1200000
		end
	end

	PrevCam = PrevCam or BotCamMat.T * 1
	local CamSpeed = BotCamMat.T - PrevCam

	if Target then
		Target = Target + TargetStruct[6] * 2 * _CScript.S0920048163272665575829650234985703984() / 1000
		Target.w = 1

		BotMove_ShortTerm(Target, Target - CamSpeed, BotCamMat, TargetStruct, TimeToTarget)
	else
		BotMove_ShortTerm()
	end

	PrevCam = BotCamMat.T * 1

	for HKEY, VALUE in pairs(BOT_MISSIONTABLE) do
		VALUE[9] = false
	end

	_CScript.S07370095462542705278295602349857("++++ BOT PARSE 1 ")

	local DistMin = 10000000
	local NumInfo = _CScript.S002917129185647812613225023498570(BOT_INFONAV)
	local LocP1timeCounter = RAtimeCounter % 8
	local BotInf = Vector4()

	for i = 1, NumInfo do
		local HKEY, BotInfX, BotInfY, BotInfZ, Typ, Name, Timer, TeamID = _EngineFuncs[389](BOT_INFONAV, i - 1)
		BotInf.z = BotInfZ
		BotInf.y = BotInfY
		BotInf.x = BotInfX
		local BMTHK = BOT_MISSIONTABLE[HKEY]

		if i % 8 ~= LocP1timeCounter and BMTHK and BMTHK[7] < 8 then
			Bot_AddLongMove(HKEY, BotInf, BMTHK[2], BMTHK[3], BMTHK[5])
		else
			local WeaponID = TeamID
			local Importancy = 0
			local IsEnemy = false
			local UseForLongMoves = true

			if Name and Typ == 9 then
				if MYAI3C == Name then
					MYHREF = HKEY
					MYAI3C_TeamID = TeamID
				elseif _EngineFuncs[352](Name, 17) then
					if MYAI3C_TeamID ~= TeamID then
						IsEnemy = true
					end
				else
					UseForLongMoves = false
				end
			end

			if I_AM_NAKED or not ACCEPT_FIGTH or I_AM_IN_LOBBY then
				IsEnemy = false
			end

			local Dist = BotInf - BotCamMat.T
			local IsBehind = Dist * BotCamMat.K < 0

			if not SEE_BEHIND and IsBehind then
				IsEnemy = false
			end

			local DistNorm = Dist:Norm()
			local OODistNorm = 1 / math.max(DistNorm, 200)

			if DistNorm > MAX_GUN_RANGE * 4 then
				IsEnemy = false
			end

			if Typ == 6 and Timer == 0 then
				if BMTHK and _CScript.S09231836102136961342571202349857039() - BMTHK[4] > 4000 then
					Importancy = OODistNorm * (KnownGuns[WeaponID] or 0.1)
				end
			elseif Typ == 8 or Typ == 10 then
				Importancy = OODistNorm
			elseif Typ == 1 and IsBehind then
				Importancy = OODistNorm
			elseif Typ == 2 or Typ == 13 then
				if Typ == 13 and not I_AM_NAKED then
					IsEnemy = true
				end

				Importancy = OODistNorm

				if Timer ~= 0 then
					Importancy = 0
				end
			elseif BMTHK and IsEnemy then
				Importancy = OODistNorm
			elseif BMTHK then
				Importancy = OODistNorm

				if _CScript.S09231836102136961342571202349857039() - BMTHK[4] > 2000 then
					Importancy = Importancy * 0.01
				else
					Importancy = 0
				end
			end

			Importancy = not IsEnemy and Importancy * (ImportanceToReach[Typ] or 0) or Importancy * 10000

			if UseForLongMoves and DistNorm < MAX_DISTANCE then
				_CScript.S07370095462542705278295602349857("++++ ADD LONG MOVE 1 ")
				Bot_AddLongMove(HKEY, BotInf, Typ, Importancy, IsEnemy)
				_CScript.S0739085425373811416208320234985()

				if DistNorm < 150 then
					BMTHK = BOT_MISSIONTABLE[HKEY]
					BMTHK[4] = _CScript.S09231836102136961342571202349857039()
				end
			end
		end
	end

	_CScript.S0739085425373811416208320234985()
	_CScript.S07370095462542705278295602349857("++++ Manage long moves ")
	ManageLongMoves(BotCamMat)
	_CScript.S0739085425373811416208320234985()
	_EngineFuncs[353](-1, 10, true)
end

function ENable(ENB, INPUTC, AITOCONTROL)
	if ENB then
		NavigateWIthPad = true
		MYAI3C = AITOCONTROL

		INPUT_SetVirtualChannel(INPUTC)
		_EngineFuncs[357](MYAI3C, "INPUT_SetVirtualChannel", _FFILocalFuncs[170]())
		_EngineFuncs[377](175, "BotUpdate", 2147483648.0)

		MotionBody = nil
		AIM_SKILL = nil
	else
		_EngineFuncs[353](-1, 10, false)
		_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "BotUpdate")

		MotionBody = nil
		AIM_SKILL = nil
		MYAI3C = nil
	end

	_EngineFuncs[357](NAVMESH, "ENable", ENB)
end
