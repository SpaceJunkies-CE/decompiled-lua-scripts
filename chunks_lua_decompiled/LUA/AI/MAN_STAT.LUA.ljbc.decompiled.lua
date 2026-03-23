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
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")

MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
MAN_MEDAL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MEDAL.LUA")
MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
SELECT_LUA = _CScript.S04260337395015127791801002349857(".\\LUA\\SELECT.LUA")

local function LogOutD(...)
	return
end

function PreloadAI()
	StarEmptyTex = MEDIA_Preload("./DATA/Assets/UI/star_empty2.png")
	StarYellowTex = MEDIA_Preload("./DATA/Assets/UI/star_yellow2.png")
	local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
	MatchRateFont = MEDIA_Preload(Font_ToString(FONTS.TheCrew_150_Bold_Alternatif))
	MatchRateBG = MEDIA_Preload("./DATA/Assets/UI/MENUS/MENU02/BigFondPlayerSimple.psd")
end

function InitAI()
	Stats = {
		Weapons = {},
		Characters = {},
		Equipments = {},
		MatchByMode = {},
		BestKdrByMode = {}
	}

	_EngineFuncs[377](265, "OnSaveReady")
	_EngineFuncs[377](100, "UpdateAI")

	this.SndID = _CScript.S089407029592557573503077023498570398("RATEMATCH")
	GameModeInfo = {}

	if not _CScript.S06701413753424859944311602349857039() then
		_EngineFuncs[377](196, "OnScoreIsSynchronized")
		_EngineFuncs[377](246, "OnPlayerKill")
		_EngineFuncs[377](266, "OnGameModeChange")
	end
end

function OnGameModeChange(gameMode, param)
	GameModeInfo = param
end

function UpdateAI()
	DisplayRateMatch()
end

function OnPlayerKill(killInfos)
	if killInfos.KilledID == LocalPlayerID then
		Stats.Death = (Stats.Death or 0) + 1
	end

	if killInfos.KillerTeamID == killInfos.KilledTeamID then
		return
	end

	if killInfos.KillerID == LocalPlayerID then
		if killInfos.WeaponID and GameModeInfo.WeaponStat then
			Stats.Weapons[killInfos.WeaponID] = (Stats.Weapons[killInfos.WeaponID] or 0) + 1
		end

		if killInfos.IsHeadshot then
			Stats.Headshot = (Stats.Headshot or 0) + 1
		end

		Stats.Frag = (Stats.Frag or 0) + 1
	elseif killInfos.PlayerDoingAssist[LocalPlayerID] then
		Stats.Assist = (Stats.Assist or 0) + 1
	end

	LogOutD("OnKill ", Stats)
end

function OnSaveReady()
	SaveReady = true

	LogOutD("OnSaveReady")
end

function FuncSortAsc(elem1, elem2)
	return elem1.Value < elem2.Value
end

function FuncSortDesc(elem1, elem2)
	return elem2.Value < elem1.Value
end

function GetSortedArray(array, Func, sortingValue)
	local sortedArray = {}

	if array then
		for key, value in pairs(array) do
			table.insert(sortedArray, {
				Key = key,
				Value = sortingValue and value[sortingValue] or value
			})
		end

		table.sort(sortedArray, Func or FuncSortAsc)
	end

	return sortedArray
end

function GetFavoriteWeapon()
	local bestWeapon = GetSortedArray(Stats.Weapons, FuncSortDesc)

	return bestWeapon[1] and bestWeapon[1].Key
end

function GetFavoriteGadget()
	local bestEquipment = GetSortedArray(Stats.Equipments, FuncSortDesc)

	return bestEquipment[1] and bestEquipment[1].Key
end

function GetFavoriteCharacter()
	local bestCharacter = GetSortedArray(Stats.Characters, FuncSortDesc)

	return bestCharacter[1] and bestCharacter[1].Key
end

function GetFavoriteMode()
	local bestMode = GetSortedArray(Stats.MatchByMode, FuncSortDesc)

	return bestMode[1] and bestMode[1].Key
end

function GetFavoriteMap()
	local bestMap = GetSortedArray(Stats.MatchByMap, FuncSortDesc)

	return bestMap[1] and bestMap[1].Key
end

function GetStats()
	return {
		DeadliestWeapon = GetFavoriteWeapon(),
		FavoriteCharacter = GetFavoriteCharacter(),
		FavoriteGadget = GetFavoriteGadget(),
		FavoriteMode = GetFavoriteMode(),
		FavoriteMap = GetFavoriteMap(),
		TotalPlayed = _EngineFuncs[352](WORLDIA, 21),
		Kill = Stats.Frag or 0,
		Death = Stats.Death or 0,
		Assist = Stats.Assist or 0,
		Headshot = Stats.Headshot or 0,
		AverageKDR = (Stats.Frag or 0) / (Stats.Death or 1),
		BestKdrByMode = Stats.BestKdrByMode,
		MatchByMode = Stats.MatchByMode,
		Match = Stats.Match or 0,
		Win = Stats.Win or 0,
		DistanceKM = Stats.DistanceKM or 0,
		MedalCount = Stats.MedalCount or {}
	}
end

function OnAttachEquipment(slot, lua)
	local time = _CScript.S09231836102136961342571202349857039() / 1000

	if slot == 3 or slot == 4 then
		if CurrentEquipment[slot] and GameModeInfo.GadgetStat then
			Stats.Equipments[CurrentEquipment[slot].Value] = (Stats.Equipments[CurrentEquipment[slot].Value] or 0) + time - CurrentEquipment[slot].Time

			LogOutD(Stats)
		end

		CurrentEquipment[slot] = {
			Value = _EngineFuncs[357](lua, "this", "WeaponID"),
			Time = time
		}
	end

	LogOutD("OnAttachEquipment ", CurrentEquipment)
end

function OnSpawnCharacter(mesh)
	local time = _CScript.S09231836102136961342571202349857039() / 1000

	if CurrentCharacter and GameModeInfo.CharacterStat then
		Stats.Characters[CurrentCharacter.Value] = (Stats.Characters[CurrentCharacter.Value] or 0) + time - CurrentCharacter.Time

		LogOutD(Stats)
	end

	CurrentCharacter = {
		Value = mesh,
		Time = time
	}

	LogOutD("OnSpawnCharacter ", CurrentCharacter)
end

function OnLoadWorld(parameters, worldName)
	WorldParameter = parameters
	Stats = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "MAN_STAT") or {
		Weapons = {},
		Characters = {},
		Equipments = {},
		MatchByMode = {},
		BestKdrByMode = {}
	}

	LogOutD(Stats)
	LogOutD("Weap=", GetFavoriteWeapon(), ", Gadget=", GetFavoriteGadget(), ", Char=", GetFavoriteCharacter())

	CurrentEquipment = {}
	CurrentCharacter = nil
	LocalPlayerID = PID_GetRealLocalPlayerID()
	DialogRateMatch = nil
end

function OnScoreIsSynchronized(gameInfos, gameMode)
	local time = _CScript.S09231836102136961342571202349857039() / 1000

	if GameModeInfo.GadgetStat then
		for slot, equip in pairs(CurrentEquipment) do
			Stats.Equipments[CurrentEquipment[slot].Value] = (Stats.Equipments[CurrentEquipment[slot].Value] or 0) + time - CurrentEquipment[slot].Time
			CurrentEquipment[slot].Time = time
		end
	end

	if CurrentCharacter and GameModeInfo.CharacterStat then
		Stats.Characters[CurrentCharacter.Value] = (Stats.Characters[CurrentCharacter.Value] or 0) + time - CurrentCharacter.Time
		CurrentCharacter.Time = time
	end

	local currentKDR = _EngineFuncs[357](MAN_PLAYER_INFO, "GetKDR", LocalPlayerID)
	Stats.BestKdrByMode = Stats.BestKdrByMode or {}
	Stats.BestKdrByMode[gameMode] = math.max(Stats.BestKdrByMode[gameMode] or 0, currentKDR)
	Stats.MatchByMode = Stats.MatchByMode or {}
	Stats.MatchByMode[gameMode] = (Stats.MatchByMode[gameMode] or 0) + 1
	local mapName = _EngineFuncs[352](SELECT_LUA, 16)
	Stats.MatchByMap = Stats.MatchByMap or {}
	Stats.MatchByMap[mapName] = (Stats.MatchByMap[mapName] or 0) + 1
	Stats.Match = (Stats.Match or 0) + 1
	Stats.DistanceKM = (Stats.DistanceKM or 0) + _EngineFuncs[352](this.World, 39) * 0.001

	if Stats.DistanceKM > 100 then
		TRP_ValidTrophy(10)
	end

	_EngineFuncs[353](this.World, 39, 0)

	local myTeam = GetPlayerTeam(LocalPlayerID)

	if gameInfos and gameInfos.WinningteamID == myTeam then
		Stats.Win = (Stats.Win or 0) + 1
	end

	local medalCount = _EngineFuncs[359](MAN_MEDAL, "GetAndResetMedalCount")
	Stats.MedalCount = Stats.MedalCount or {}

	for name, nb in pairs(medalCount) do
		Stats.MedalCount[name] = (Stats.MedalCount[name] or 0) + nb
	end

	LogOutD(Stats)
	_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "MAN_STAT", Stats)
	LogOutD("Weap=", GetFavoriteWeapon(), ", Gadget=", GetFavoriteGadget(), ", Char=", GetFavoriteCharacter())
end

function OnHover(star)
	NbStar = star
	NbStarOffTimer = 200
	NbStarStatic = nil
end

function OnClick(star)
	NbStar = star

	TRACK_SendTag("match.rate", {
		matchId = LastMatchID,
		stars = star
	})
	SetState("RateMatch", "JustRated")
end

function CreateRateMatch(matchID, matrix, countdown, lootboxWon)
	LastMatchID = matchID
	AtLeastOneStaticInput = false
	EndTimestamp = countdown and _CScript.S09231836102136961342571202349857039() + countdown * 1000 or nil
	StarGrp = {}
	StarDlg = {}

	for i = 1, 5 do
		StarDlg[i] = {
			Scale = 0.1,
			Class = "TypeImage",
			Pow22 = true,
			Id = "Star_" .. i,
			Image = StarEmptyTex,
			EffectMatrix = _FFILocalFuncs[151](Vector4(0, 0, 0))
		}

		table.insert(StarGrp, {
			Class = "TypeGroup",
			SubContents = {
				StarDlg[i]
			},
			Callback = {
				OnCursorHover = "OnHover",
				FunctionName = "OnClick",
				Param = i
			}
		})
	end

	RateCountdown = {
		Scale = 0.15,
		Class = "TypeText",
		Text = LOC("GAMEFLOW_BackToTheLobby", countdown),
		Font = MatchRateFont,
		ExtendBorder = Vector4(0, 10, 0, 0)
	}
	RateMatchTitle = {
		Scale = 0.2,
		Class = "TypeText",
		Text = LOC("RATEMATCH_Ask_Vote"),
		Font = MatchRateFont,
		Color = Vector4(1, 1, 1, 1),
		EffectMatrix = _FFILocalFuncs[151](Vector4(0, 0, 5))
	}
	local callback = {
		OnEndFocused = "OnEnd",
		LuaIndex = _CScript.S03770792633994897650922102349857039842514()
	}
	local M = matrix * 0.25
	local DF = 5

	if INPUT_IsNoVR() then
		M = Matrix() * 1.5
		M.T.y = -400
		DF = nil
	end

	DialogRateMatch = {
		Id = "RateMatch",
		NoBlackened = true,
		Closing = true,
		Class = "TypeGroup",
		AllowBWEffect = false,
		NoTranform4CursorDisplay = true,
		Opening = true,
		AllowInteraction = true,
		DisplayFlags = DF,
		MatrixOffset = M,
		Callback = callback,
		SubContents = {
			{
				Class = "TypeGroup_V",
				SubContents = {
					RateMatchTitle,
					{
						Class = "TypeGroup_H",
						SubContents = StarGrp,
						ExtendBorder = Vector4(10, 10, 0, 0)
					},
					RateCountdown
				}
			}
		}
	}

	SetState("RateMatch", "WaitForRate")
end

function OnEnd(inputs, selected)
	if inputs.UsePad then
		if inputs.JustRight then
			NbStarStatic = NbStarStatic or NbStar or 0
			NbStarStatic = math.min(NbStarStatic + 1, 5)
			NbStar = nil
			AtLeastOneStaticInput = true
		end

		if inputs.JustLeft then
			NbStarStatic = NbStarStatic or NbStar or 0
			NbStarStatic = math.max(NbStarStatic - 1, 0)
			NbStar = nil
			AtLeastOneStaticInput = true
		end

		if inputs.StaticTrigger and AtLeastOneStaticInput then
			NbStarStatic = NbStarStatic or NbStar or 0

			OnClick(NbStarStatic)
		end
	end
end

function DisplayRateMatch()
	if DialogRateMatch then
		if RateCountdown and EndTimestamp then
			local timeLeft = EndTimestamp - _CScript.S09231836102136961342571202349857039()
			local countdown = math.max(0, math.floor(timeLeft * 0.001))
			RateCountdown.Text = LOC("GAMEFLOW_BackToTheLobby", countdown)
		end

		UpdateState("RateMatch")
	end
end

function WaitForRateUpdate()
	local starNumber = NbStar or NbStarStatic or 0

	for i = 1, 5 do
		StarDlg[i].Image = starNumber < i and StarEmptyTex or StarYellowTex
		StarDlg[i].EffectMatrix = _FFILocalFuncs[156](StarDlg[i].EffectMatrix, starNumber < i and _FFILocalFuncs[151](Vector4(0, 0, 0)) or _FFILocalFuncs[151](Vector4(0, 0, 10)), TIME_GetAI_DT() * 10)
	end

	if NbStar ~= nil then
		NbStarOffTimer = (NbStarOffTimer or 0) - _CScript.S0920048163272665575829650234985703984()

		if NbStarOffTimer < 0 then
			NbStar = nil
		end
	end

	ADD_DialogBox(DialogRateMatch, 250)
end

function JustRatedEnter()
	local starNumber = NbStar or NbStarStatic or 0

	for i = 1, 5 do
		StarDlg[i].Image = starNumber < i and StarEmptyTex or StarYellowTex
		StarDlg[i].Speed = Vector4((i - 3) * 60, math.abs(i - 3) * 10 + (starNumber < i and 100 or 700) + _CScript.S038008516405868987927969023498() * 200, 50)
		StarGrp[i].Callback = nil
	end

	DialogRateMatch.AllowInteraction = false
	RateMatchTime = _CScript.S09231836102136961342571202349857039() / 1000
end

function JustRatedUpdate()
	TimeRatio = (_CScript.S09231836102136961342571202349857039() / 1000 - RateMatchTime) / 2
	local starNumber = NbStar or NbStarStatic or 0
	local dt = TIME_GetAI_DT()

	for i = 1, 5 do
		if i / 20 < TimeRatio then
			if not StarDlg[i].SoundPlayed then
				StarDlg[i].SoundPlayed = true

				_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_UI_RatingLevel", i)

				if i <= starNumber then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_MatchEnd_RatingStars")
				else
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_MatchEnd_RatingStars_NoStar")
				end
			end

			StarDlg[i].EffectMatrix.T = StarDlg[i].EffectMatrix.T + StarDlg[i].Speed * dt
			StarDlg[i].Speed.y = StarDlg[i].Speed.y - dt * 2000
		end
	end

	local fadeOut = RetimeSimple(TimeRatio, 0, 0.1)
	local fadeBack = RetimeSimple(TimeRatio, 0.1, 0.2)

	if fadeBack == 0 then
		RateMatchTitle.Color.w = 1 - fadeOut
	else
		RateMatchTitle.Color.w = fadeBack
		RateMatchTitle.Text = LOC("RATEMATCH_Thanks")
	end

	ADD_DialogBox(DialogRateMatch, 250)
end

function RetimeSimple(time, mini, maxi)
	return math.max(0, math.min(1, (time - mini) / (maxi - mini)))
end
