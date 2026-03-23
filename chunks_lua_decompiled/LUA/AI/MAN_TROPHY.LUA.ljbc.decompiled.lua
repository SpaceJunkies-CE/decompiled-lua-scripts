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
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

TrophyDB = dofile("./DATA/DATABASES/DB_Challenges.lua").DbElements
MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
SELECT_LUA = _CScript.S04260337395015127791801002349857(".\\LUA\\SELECT.LUA")

local function LogOutD(...)
	_EngineFuncs[347]("##C029[MAN_TROPHY]##C999 ", ...)
end

function PreloadAI()
	return
end

function InitAI()
	Stats = DEFAULT_STAT_VALUE

	_EngineFuncs[377](265, "OnSaveReady")

	if not _CScript.S06701413753424859944311602349857039() then
		_EngineFuncs[377](196, "OnScoreIsSynchronized")
		_EngineFuncs[377](246, "OnPlayerKill")
		_EngineFuncs[312](OnTrophyReady)
	end
end

function UpdateAI()
	return
end

function PassKillFilter(trp, killInfos)
	if trp.Filters then
		if trp.Filters.Weapon and trp.Filters.Weapon ~= killInfos.WeaponID then
			return false
		end

		if trp.Filters.Headshot and trp.Filters.Headshot ~= killInfos.IsHeadshot then
			return false
		end

		if trp.Filters.DamageType and trp.Filters.DamageType ~= killInfos.Type then
			return false
		end
	end

	return true
end

function OnPlayerKill(killInfos)
	if killInfos.KillerTeamID == killInfos.KilledTeamID then
		return
	end

	if killInfos.KillerID == LocalPlayerID then
		NBKill = NBKill + 1

		ValidTrophy(18)

		for id, trp in pairs(Trophy) do
			if trp.Type == 1 and not trp.Completed and PassKillFilter(trp, killInfos) then
				IncrementTrophyValue(id, 1)
			end
		end
	end
end

function OnSaveReady()
	SaveReady = true
	TrophySave = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "Trophy") or {}

	InitTrophy()
end

function OnTrophyReady(completeTrophy)
	LogOutD("Ready ", completeTrophy)

	CompleteTrophy = completeTrophy.TrophyTable

	MajCompleted()
end

function MajCompleted()
	if CompleteTrophy and Trophy then
		for id, complete in pairs(CompleteTrophy) do
			if complete == 1 then
				Trophy[id] = Trophy[id] or {}
				Trophy[id].Completed = true
			end
		end
	end
end

function InitTrophy()
	Trophy = {}
	CurrentTrophys = {}

	for trp, _ in pairs(TrophyDB) do
		table.insert(CurrentTrophys, trp)
	end

	for k, trpID in ipairs(CurrentTrophys) do
		if not TrophySave[trpID] then
			TrophySave[trpID] = {}
		end

		Trophy[trpID] = DeepCopy(TrophyDB[trpID])
		Trophy[trpID].Value = TrophySave[trpID].Value or 0
		Trophy[trpID].Completed = Trophy[trpID].Target <= Trophy[trpID].Value
	end

	MajCompleted()
	LogOutD("InitTrophy", Trophy)
end

function IncrementTrophyValue(trpID, inc)
	if not Trophy then
		LogOutD("Trophy not inited")

		return
	end

	LogOutD("TROPHY INC", trpID, " ", Trophy[trpID] and Trophy[trpID].DebugName, " by ", inc)

	local trp = Trophy[trpID]

	if trp then
		if not Trophy[trpID].Completed then
			inc = inc or 1
			trp.Value = trp.Value + inc
			TrophySave[trpID].Value = trp.Value

			LogOutD("TROPHY new value ", trp.Value)

			if trp.Target <= trp.Value then
				trp.Value = trp.Target
				trp.Completed = true

				ValidTrophy(trpID)
			end

			_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "Trophy", TrophySave)
		end
	else
		ValidTrophy(trpID)
	end
end

function OnLoadWorld(parameters, worldName)
	LocalPlayerID = PID_GetRealLocalPlayerID()
	NBKill = 0

	_EngineFuncs[353](WORLDIA, 45, 0)
end

function GetTrophys()
	return Trophy
end

function OnScoreIsSynchronized(gameInfos, gameMode)
	local myTeam = GetPlayerTeam(PID_GetRealLocalPlayerID())

	LogOutD(string.format("OnScoreIsSynchronized(gameInfos,gameMode = %s, suddenDeath = %s)", gameMode, suddenDeath), gameInfos)

	if gameInfos and gameInfos.WinningteamID == myTeam then
		if gameMode == "DUEL" then
			ValidTrophy(3)
		elseif gameMode == "FREEFORALL" then
			ValidTrophy(4)
		elseif gameMode == "TEAM_DEATHMATCH" then
			ValidTrophy(5)
		elseif gameMode == "KING" then
			ValidTrophy(6)
		end

		if NBKill == 0 then
			ValidTrophy(8)
		end

		if gameInfos.IsInSuddenDeath then
			ValidTrophy(9)
		end

		local mapName = _EngineFuncs[352](SELECT_LUA, 16)

		if mapName == "Absolute Zero" then
			ValidTrophy(36)
		elseif mapName == "Organic Belt" then
			ValidTrophy(32)
		elseif mapName == "Canyon Chase" then
			ValidTrophy(34)
		elseif mapName == "Skull'N'Guns" then
			ValidTrophy(7)
		elseif mapName == "The Factory" then
			ValidTrophy(33)
		elseif mapName == "Dark Ice" then
			ValidTrophy(35)
		else
			LogOutD(string.format("mapName : %s not found on list of winning trophy", mapName))
		end
	end

	IncrementTrophyValue(27, _EngineFuncs[352](WORLDIA, 45))
	_EngineFuncs[353](WORLDIA, 45, 0)
end

function ValidTrophy(trpID)
	LogOutD("TROPHY ", trpID, " ", Trophy[trpID] and Trophy[trpID].DebugName, " COMPLETED")
	_CScript.S096115629471936712161739023498570(trpID)
end
