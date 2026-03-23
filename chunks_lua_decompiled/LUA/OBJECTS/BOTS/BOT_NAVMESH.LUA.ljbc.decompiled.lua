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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")

BOT_NAVMESHNODES = _CScript.S0425050575272361228949370234985703984251463("BOT_NAVMESHNODES.BAG")

_CScript.S00351648439434560188607502349857039(BOT_NAVMESHNODES, false)

BOT_CANDIDATTABLE = {}
local MustUpdate = 4

function ResetMapLoaded()
	BOT_CANDIDATTABLE = {}

	_CScript.S00340581982048794080686002349(BOT_NAVMESHNODES)
end

_EngineFuncs[377](201, "ResetMapLoaded")

function NAV_MANAGE_CANDIDAT()
	if _CScript.S002917129185647812613225023498570(BOT_NAVMESHNODES) > 150 then
		return
	end

	for i = 1, #BOT_CANDIDATTABLE do
		if BOT_CANDIDATTABLE[i].FirsteTest == nil then
			BOT_CANDIDATTABLE[i].FirsteTest = {
				_EngineFuncs[190](BOT_CANDIDATTABLE[i].Pos, Vector4(1, 0, 0, 1), 10000, {}, 1, 64, 256),
				_EngineFuncs[190](BOT_CANDIDATTABLE[i].Pos, Vector4(-1, 0, 0, 1), 10000, {}, 1, 64, 256),
				_EngineFuncs[190](BOT_CANDIDATTABLE[i].Pos, Vector4(0, 1, 0, 1), 10000, {}, 1, 64, 256),
				_EngineFuncs[190](BOT_CANDIDATTABLE[i].Pos, Vector4(0, -1, 0, 1), 10000, {}, 1, 64, 256),
				_EngineFuncs[190](BOT_CANDIDATTABLE[i].Pos, Vector4(0, 0, 1, 1), 10000, {}, 1, 64, 256),
				_EngineFuncs[190](BOT_CANDIDATTABLE[i].Pos, Vector4(0, 0, -1, 1), 10000, {}, 1, 64, 256)
			}

			if BOT_CANDIDATTABLE[i].FirsteTest[1] == 0 or BOT_CANDIDATTABLE[i].FirsteTest[2] == 0 or BOT_CANDIDATTABLE[i].FirsteTest[3] == 0 or BOT_CANDIDATTABLE[i].FirsteTest[4] == 0 or BOT_CANDIDATTABLE[i].FirsteTest[5] == 0 or BOT_CANDIDATTABLE[i].FirsteTest[6] == 0 then
				BOT_CANDIDATTABLE[i].FirsteTest = nil

				_EngineFuncs[351]("CreateDefferedRes ZARBI!!")
			end
		elseif not BOT_CANDIDATTABLE[i].SecondTest then
			local M = _EngineFuncs[181](BOT_CANDIDATTABLE[i].FirsteTest)
			local MinDistColision = 20000

			for Idx, Val in pairs(M) do
				MinDistColision = math.min(MinDistColision, Val[1].Distance)
			end

			BOT_CANDIDATTABLE[i].SecondTest = MinDistColision
			MinDistColision = math.max(MinDistColision, 200)
			local MiniNodeDist = 20000
			local NumInfo = _CScript.S002917129185647812613225023498570(BOT_INFONAV)
			local BotInf = Vector4()

			for iii = 1, NumInfo do
				local HKEY, BotInfX, BotInfY, BotInfZ, Typ, Name, Timer = _EngineFuncs[389](BOT_INFONAV, iii - 1)
				BotInf.z = BotInfZ
				BotInf.y = BotInfY
				BotInf.x = BotInfX

				if Typ ~= 9 and Typ ~= 10 then
					MiniNodeDist = math.min(MiniNodeDist, (BotInf - BOT_CANDIDATTABLE[i].Pos):Norm())
				end
			end

			if MiniNodeDist > MinDistColision * 2.5 then
				_EngineFuncs[349]("Create POIN NAVMESH " .. tostring(BOT_CANDIDATTABLE[i].HKEY), " NumIfo = ", NumInfo)
				_EngineFuncs[391](BOT_NAVMESHNODES, BOT_CANDIDATTABLE[i].HKEY, BOT_CANDIDATTABLE[i].Pos.x, BOT_CANDIDATTABLE[i].Pos.y, BOT_CANDIDATTABLE[i].Pos.z, 11, "", 0)

				MustUpdate = 4
			end
		end
	end

	for i = 1, #BOT_CANDIDATTABLE do
		while BOT_CANDIDATTABLE[i] and BOT_CANDIDATTABLE[i].SecondTest do
			table.remove(BOT_CANDIDATTABLE, i)
		end
	end
end

function DirToIndex(dir)
	local MiniV = 0
	local Idx = 1
	local IdxFF = 1
	local DotrP = 0
	DotrP = dir * Vector4(0, 1, 0, 1)

	if MiniV < DotrP then
		IdxFF = Idx
		MiniV = DotrP
	end

	Idx = Idx + 1
	DotrP = dir * Vector4(0, -1, 0, 1)

	if MiniV < DotrP then
		IdxFF = Idx
		MiniV = DotrP
	end

	Idx = Idx + 1
	DotrP = dir * Vector4(0, 0, 1, 1)

	if MiniV < DotrP then
		IdxFF = Idx
		MiniV = DotrP
	end

	Idx = Idx + 1
	DotrP = dir * Vector4(0, 0, -1, 1)

	if MiniV < DotrP then
		IdxFF = Idx
		MiniV = DotrP
	end

	Idx = Idx + 1
	DotrP = dir * Vector4(1, 0, 0, 1)

	if MiniV < DotrP then
		IdxFF = Idx
		MiniV = DotrP
	end

	Idx = Idx + 1
	DotrP = dir * Vector4(-1, 0, 0, 1)

	if MiniV < DotrP then
		IdxFF = Idx
		MiniV = DotrP
	end

	Idx = Idx + 1

	return IdxFF
end

BOT_LINKTABLE = {}

function NAV_MESH_UPDATEGRAPH()
	local NumInfo = _CScript.S002917129185647812613225023498570(BOT_INFONAV)
	local BotInf = Vector4(0, 0, 0, 1)

	for i = 1, NumInfo do
		local HKEY, BotInfX, BotInfY, BotInfZ, Typ, Name, Timer = _EngineFuncs[389](BOT_INFONAV, i - 1)
		BotInf.z = BotInfZ
		BotInf.y = BotInfY
		BotInf.x = BotInfX

		if Typ ~= 9 then
			if BOT_LINKTABLE[HKEY] == nil then
				BOT_LINKTABLE[HKEY] = {
					Pos = BotInf,
					Links = {},
					FullLinks = {},
					LinksPrev = {}
				}
			end

			BOT_LINKTABLE[HKEY].Pos.w = 1
			BOT_LINKTABLE[HKEY].Links = {}
			local _BotInf = Vector4(0, 0, 0, 1)

			for j = 1, NumInfo do
				local _HKEY, _BotInfX, _BotInfY, _BotInfZ, _Typ, _Name, _Timer = _EngineFuncs[389](BOT_INFONAV, j - 1)
				_BotInf.z = _BotInfZ
				_BotInf.y = _BotInfY
				_BotInf.x = _BotInfX

				if _Typ ~= 9 then
					if true or HKEY < _HKEY then
						local TargetDir = _BotInf - BotInf
						local TN = TargetDir:Norm()

						if TN > 0.0001 then
							TargetDir = TargetDir:Normalize()
							_BotInf.w = 1
							TargetDir.w = 1

							if BOT_LINKTABLE[HKEY].LinksPrev[_HKEY] then
								if BOT_LINKTABLE[HKEY].FullLinks[_HKEY] == nil then
									BOT_LINKTABLE[HKEY].FullLinks[_HKEY] = _EngineFuncs[181]({
										BOT_LINKTABLE[HKEY].LinksPrev[_HKEY]
									})[BOT_LINKTABLE[HKEY].LinksPrev[_HKEY]] == nil
								end

								BOT_LINKTABLE[HKEY].LinksPrev[_HKEY] = nil
								BOT_LINKTABLE[HKEY].LinksPrev[_HKEY] = nil
							else
								BOT_LINKTABLE[HKEY].LinksPrev[_HKEY] = _EngineFuncs[190](BotInf, TargetDir, TN, {}, 1, 64, 256)
							end
						end
					end
				end
			end
		end
	end

	for HKEY, Val in pairs(BOT_LINKTABLE) do
		BOT_LINKTABLE[HKEY].Links = {}
		BOT_LINKTABLE[HKEY].LinksMiniDist = {}

		for _HKEY, Val2 in pairs(BOT_LINKTABLE[HKEY].FullLinks) do
			if Val2 == true then
				local DD = (BOT_LINKTABLE[_HKEY].Pos - BOT_LINKTABLE[HKEY].Pos):Norm()
				local Idx = DirToIndex(BOT_LINKTABLE[_HKEY].Pos - BOT_LINKTABLE[HKEY].Pos)

				if BOT_LINKTABLE[HKEY].Links[Idx] == nil then
					BOT_LINKTABLE[HKEY].Links[Idx] = _HKEY
					BOT_LINKTABLE[HKEY].LinksMiniDist[Idx] = DD
				else
					local Dis2 = BOT_LINKTABLE[HKEY].LinksMiniDist[Idx]

					if DD <= Dis2 then
						BOT_LINKTABLE[HKEY].Links[Idx] = _HKEY
						BOT_LINKTABLE[HKEY].LinksMiniDist[Idx] = DD
					end
				end
			end
		end
	end
end

GROSSINDEX = 0

function NAV_MESH_UPDATE()
	CounterK = CounterK and CounterK + 1 or 0

	if CounterK == 4 then
		CounterK = 0
		local BotInf = Vector4()
		local NumInfo = _CScript.S002917129185647812613225023498570(BOT_INFONAV)

		for i = 1, NumInfo do
			local HKEY, BotInfX, BotInfY, BotInfZ, Typ, Name, Timer = _EngineFuncs[389](BOT_INFONAV, i - 1)
			BotInf.z = BotInfZ
			BotInf.y = BotInfY
			BotInf.x = BotInfX

			if Typ == 9 then
				BOT_CANDIDATTABLE[#BOT_CANDIDATTABLE + 1] = {
					HKEY = 1321545 + GROSSINDEX,
					Pos = BotInf
				}
				GROSSINDEX = GROSSINDEX + 1
			end
		end
	end

	NAV_MANAGE_CANDIDAT()

	if MustUpdate > 0 then
		-- Nothing
	end

	MustUpdate = MustUpdate - 1

	_CScript.S00360984398533308867746702349857(BOT_NAVMESHNODES)
	_CScript.S0033056205402434052592580234985(BOT_INFONAV, BOT_NAVMESHNODES)
end

function ENable(ENB)
	if ENB then
		_EngineFuncs[377](175, "NAV_MESH_UPDATE")
	end
end
