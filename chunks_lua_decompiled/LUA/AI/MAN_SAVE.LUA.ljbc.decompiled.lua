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
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
SaveTable = {}
SaveLocalTable = {}

function SAVE_Get(key)
	result = SaveTable[key]

	if result == nil then
		result = SaveLocalTable[key]
	end

	return result
end

function SAVE_LocalSet(key, value)
	if SaveLocalTable[key] ~= value then
		SaveLocalTable[key] = value

		CacheSlotUpdate(key, value)

		SaveTable[key] = nil
		AskForLocalSave = true
	end
end

function SAVE_LocalSetDeferred(key, value)
	if SaveLocalTable[key] == value then
		return false
	end

	SaveLocalTable[key] = value

	CacheSlotUpdate(key, value)

	SaveTable[key] = nil

	return true
end

function SAVE_AskForLocalSave()
	AskForLocalSave = true
end

function SAVE_Set(key, value)
	SaveTable[key] = value

	CacheSlotUpdate(key, value)

	AskForSave = true
end

function SAVE_SetDeferred(key, value)
	if SaveTable[key] == value then
		return false
	end

	SaveTable[key] = value

	CacheSlotUpdate(key, value)

	return true
end

function SAVE_AskForSave()
	AskForSave = true
end

function SAVE_Increment(key)
	SaveTable[key] = (SaveTable[key] or 0) + 1
	AskForSave = true
end

SaveDownloaded = false
SaveToDownload = 4
leaderboardAsked = false

function IsReadyAI()
	if SaveDownloaded then
		return true
	end

	if _CScript.S09231836102136961342571202349857039() > TimeInit + 5000 or SaveDownloadFail then
		if not ErrorMessageDisplayed then
			_EngineFuncs[351]("Failed to download savegame.")

			ErrorMessageDisplayed = true
		end

		return true
	end

	return false
end

function CleanSave()
	SaveTable.MAN_NET = nil
	SaveLocalTable.Reflection = nil
	SaveTable.LeftEquipment = nil
	SaveTable.RightEquipment = nil
	SaveTable.CardSeen = nil

	if SaveTable.PlayerCard then
		SaveTable.PlayerCard.IconSeenBit = nil
		SaveTable.PlayerCard.BackgroundSeenBit = nil
	end
end

function SaveRdy()
	SaveToDownload = SaveToDownload - 1

	if SaveToDownload == 0 then
		_EngineFuncs[387](265)

		SaveReady = true
	end
end

function IsSaveReady()
	return SaveReady
end

function OnSaveDownloaded(save)
	SaveTable = save
	TotalPlayTime = SAVE_Get("TotalPlayTime") or 0

	_EngineFuncs[353](WORLDIA, 21, TotalPlayTime)
	_CScript.S0705178197972682247300230234985703984251463252(TotalPlayTime)

	SaveDownloaded = true

	CleanSave()
	SaveRdy()
end

function OnSaveDownloadFail()
	SaveDownloadFail = true

	_EngineFuncs[351]("save fail")
end

function OnElo(hasFailed, result)
	if hasFailed then
		SaveDownloadFail = true

		_EngineFuncs[351]("elo fail")
	else
		Elo = result.elo
		Rank = result.rank

		SaveRdy()
	end
end

function OnLeaderboardEntriesCountSuccess(hasFailed, result)
	if hasFailed then
		SaveDownloadFail = true

		_EngineFuncs[351]("LeaderboardLoad fail ", hasFailed)
	else
		LeaderBoardNB = result.count

		SaveRdy()
	end
end

function GetElo()
	if Elo then
		return math.floor(Elo + 0.5), Rank, LeaderBoardNB
	else
		_EngineFuncs[351]("[GPP] Elo not ready")
	end
end

function InitAI()
	SaveLocalTable = _EngineFuncs[293]() or {}

	CleanSave()
	_EngineFuncs[141](OnSaveDownloaded, OnSaveDownloadFail)
	_EngineFuncs[138](OnElo)

	TimeInit = _CScript.S09231836102136961342571202349857039()

	if false then
		SaveTable.Loadout = nil
	end

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](197, "OnMenuEnter")
	_EngineFuncs[377](198, "OnMenuExit")

	NextSave = 60
	TotalPlayTime = SAVE_Get("TotalPlayTime") or 0

	_EngineFuncs[353](WORLDIA, 21, TotalPlayTime)

	NextAvailableSave = 2

	OnLuaEnd(function ()
		SAVE_Set("TotalPlayTime", TotalPlayTime)
	end)
end

function Save()
	if SaveDownloaded and NextAvailableSave < Time then
		if _CScript.S0698069154485937693892070234985703() then
			_EngineFuncs[121](SaveTable)

			AskForSave = false
		else
			_EngineFuncs[351]("Savegame fail, ONLINE not ready")
		end

		NextAvailableSave = Time + 5
	end
end

function UpdateAI()
	Time = _CScript.S09231836102136961342571202349857039() / 1000

	if _CScript.S09811270394213574386121902349857039() then
		TotalPlayTime = TotalPlayTime + _CScript.S0920048163272665575829650234985703984() * 0.001

		_EngineFuncs[353](WORLDIA, 21, TotalPlayTime)
		_CScript.S0705178197972682247300230234985703984251463252(TotalPlayTime)
	end

	if NextSave < Time then
		SAVE_Set("TotalPlayTime", TotalPlayTime)

		NextSave = Time + 60
	end

	if not leaderboardAsked and _CScript.S0698069154485937693892070234985703() then
		leaderboardRequestCounter = (leaderboardRequestCounter or 20) - 1

		if leaderboardRequestCounter == 0 then
			leaderboardAsked = true

			_EngineFuncs[129](OnLeaderboardEntriesCountSuccess, false, false)
		end
	end

	if AskForSave then
		Save()
	end

	if AskForLocalSave then
		AskForLocalSave = false

		_EngineFuncs[294](SaveLocalTable)
	end
end

AtFirst("UpdateAI", SaveRdy)

function PlanifyTable(myTable, prefix, ret)
	if prefix then
		prefix = prefix .. "_"
	else
		prefix = ""
	end

	ret = ret or {}

	for key, val in pairs(myTable) do
		key = string.gsub(key, "'", "_")
		key = string.gsub(key, " ", "_")

		if type(val) == "table" then
			PlanifyTable(val, prefix .. key, ret)
		else
			ret[prefix .. key] = val
		end
	end

	return ret
end

function OnMenuEnter()
	local worldParam = _EngineFuncs[357](MAN_GAME, "GetWorldParam")

	if worldParam and worldParam.Menu then
		TRACK_SendTag("menu.enter")
	end
end

function OnMenuExit()
	local save = {
		SL = SaveLocalTable,
		SN = SaveTable
	}
	local tag = PlanifyTable(save)
	local nb = 0
	local subTag = {}

	for k, v in pairs(tag) do
		subTag[k] = v
		nb = nb + 1

		if nb > 20 then
			TRACK_SendTag("menu.exit", subTag)

			nb = 0
			subTag = {}
		end
	end

	if nb > 0 then
		TRACK_SendTag("menu.exit", subTag)
	end
end

CachedSave = {}
NbCached = 5

function SAVE_GetCacheSlot(key)
	local slot = CachedSave[key]

	if not slot then
		slot = NbCached
		CachedSave[key] = NbCached

		CacheSlotUpdate(key)

		NbCached = NbCached + 1
	end

	return slot
end

function CacheSlotUpdate(key, value)
	local slot = CachedSave[key]

	if slot then
		if value then
			_EngineFuncs[353](-1, CachedSave[key], value)
		else
			_EngineFuncs[353](-1, CachedSave[key], SAVE_Get(key))
		end
	end
end
