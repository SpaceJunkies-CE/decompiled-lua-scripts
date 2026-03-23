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
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
MAN_HOVER_UI = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HOVER_UI.LUA")
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")

function CreateMedal(name, voice)
	MedalsTextureIndex[name] = MEDIA_Preload("./DATA/Assets/UI/Medal/" .. name .. ".png")

	if voice then
		MedalsVoice[name] = "Play_VO_" .. name
	end
end

local function LogOutD(...)
	_EngineFuncs[347]("##C049[MAN_MEDAL]##C999 ", ...)
end

function PreloadAI()
	CAMERA = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")
	MedalsTextureIndex = {}
	MedalsVoice = {}

	CreateMedal("LONG_SHOT")
	CreateMedal("HEADSHOT")
	CreateMedal("DOUBLE_KILL", true)
	CreateMedal("TRIPLE_KILL", true)
	CreateMedal("RAGE", true)
	CreateMedal("GOD_MODE", true)
	CreateMedal("FIRST_BLOOD", true)
	CreateMedal("AFTERLIFE")
	CreateMedal("HUMILIATION", true)
	CreateMedal("KILLING_SPREE", true)
	CreateMedal("DOMINATION", true)
	CreateMedal("POINT_BLANK")
	CreateMedal("CAPTAIN_CRUNCH")
	CreateMedal("CORNERED_BEAST")
	CreateMedal("WARMING_UP")
	CreateMedal("8_BALL")
	CreateMedal("HOT_STUFF")
	CreateMedal("QUICK_DRAW")
end

function InitAI()
	this = {}
	DrawMedalList = {}
	this.SndID = _CScript.S089407029592557573503077023498570398("MAN_DEDAL")
	IsSpectator = _EngineFuncs[357](MAN_NET, "IsSpectator")

	if IsSpectator then
		function AddDisplayMedal()
			return
		end
	else
		_EngineFuncs[377](202, "ReInit")
		_EngineFuncs[377](194, "ReInit")
		_EngineFuncs[377](278, "OnPlayerStatChange")
		_EngineFuncs[377](246, "OnPlayerKill")
	end
end

MedalCount = {}

function GetAndResetMedalCount()
	ret = MedalCount
	MedalCount = {}

	return ret
end

function AddDisplayMedal(name, hudMode)
	if not MedalsTextureIndex[name] then
		return
	end

	MedalCount[name] = (MedalCount[name] or 0) + 1
	CurrentTimeWait = CurrentTimeWait + 0.2

	_EngineFuncs[133](name)
	TRACK_SendTag("medal", {
		name = name
	})

	if hudMode then
		table.insert(MedalsToDisplay, {
			Ratio = 0,
			Name = name,
			Update = Medal_Wait,
			TimeToWait = CurrentTimeWait
		})
	else
		if _EngineFuncs[357](MAN_VAR, "GetPlayerInLockerRoom", PID_GetRealLocalPlayerID()) then
			return
		end

		if CurrentPos then
			local dlg = CreateDialog(name)

			table.insert(DialogToDisplay, {
				Dialog = dlg,
				Update = Dialog_Wait,
				Name = name,
				TimeToWait = CurrentTimeWait,
				Pos = CurrentPos:Clone()
			})

			CurrentDlgRank = CurrentDlgRank + 1
		end
	end

	_EngineFuncs[349]("MEDAL: " .. name)
end

function DrawMedals()
	local camProxy = _EngineFuncs[352](CAMERA, 0)
	DisplayMat = camProxy.HeadtoCameraMat * camProxy.CameraMat
	DisplayMatJ = DisplayMat.J:Clone()
	DisplayMatJ.w = -1

	for i, medal in ipairs(DrawMedalList) do
		Draw2DSprite_CAMERASPACE(medal.Pos * DisplayMat + Vector4(0, 0, 0, medal.Size - 1), medal.TextureIndex, medal.Color, false, DisplayMatJ, nil, Vector4(0, 0, 0, 0))
		Draw2DText_CAMERASPACE((medal.Pos + Vector4(-2, -4, 0, 0) * (medal.Size - 1)) * DisplayMat + Vector4(0, 0, 0, medal.Size - 1), "##S040" .. LOC("MEDAL_" .. medal.Name), medal.Color, false, Vector4(1, 1, 1, 0))
	end

	DrawMedalList = {}
end

function OnVoiceFinished()
	VoiceDelay = 0.1
end

function UpdateAI()
	for i, medal in ipairs(MedalsToDisplay) do
		medal:Update(i)
	end

	for i, dialog in ipairs(DialogToDisplay) do
		dialog:Update()
	end

	for i = #MedalsToDisplay, 1, -1 do
		if MedalsToDisplay[i].Ratio >= 1 then
			table.remove(MedalsToDisplay, i)
		end
	end

	VoiceDelay = math.max(0, VoiceDelay - TIME_GetAI_DT())

	if VoiceDelay == 0 then
		local voice = MedalsToSay[1]

		if voice then
			VoiceDelay = 3

			_EngineFuncs[3](this.SndID, voice, OnVoiceFinished)
			table.remove(MedalsToSay, 1)
		end
	end

	CurrentTimeWait = math.max(0, CurrentTimeWait - TIME_GetAI_DT())

	DrawMedals()
end

function ReInit(respawn)
	PlayerLUA = _EngineFuncs[352](WORLDIA, 44)

	if respawn then
		return
	end

	MedalsToDisplay = {}
	MedalsToSay = {}
	CurrentTimeWait = 0
	NbKillSinceLastDeath = 0
	WarmingUpAvailable = true
	KillStreakTimer = -10000
	KillStreakNbKill = 0
	KillPerVictim = {}
	NbTotalDeath = 0
	LastVictim = -1
	VoiceDelay = 0
	NumDialog = 0
	DialogToDisplay = {}
	LocalPlayerID = PID_GetRealLocalPlayerID()
	MyTeam = GetPlayerTeam(LocalPlayerID)
	Teams = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeams", LocalPlayerID)
	TeamPlayer = {}

	for teamID, team in pairs(Teams) do
		for pid in pairs(team) do
			TeamPlayer[pid] = teamID
		end
	end

	_EngineFuncs[377](175, "UpdateAI")
end

function OnPlayerStatChange(playerID, newPlayerStats, oldPlayerStats)
	if PID_IsRealLocalPlayer(playerID) and newPlayerStats.Assist - oldPlayerStats.Assist > 0 then
		AddDisplayMedal("WINGMAN", true)
	end
end

function OnPlayerKill(killInfos)
	LogOutD("playerKill", killInfos)

	killInfos.MedalFlags = killInfos.MedalFlags or 0

	if killInfos.KilledID ~= killInfos.KillerID then
		NbTotalDeath = NbTotalDeath + 1
	end

	if killInfos.KilledID == LocalPlayerID then
		NbKillSinceLastDeath = 0
		KillPerVictim = {}
	else
		if killInfos.KillerID ~= LocalPlayerID then
			return
		end

		if TeamPlayer[LocalPlayerID] == killInfos.KilledTeamID then
			return
		end

		local playerPos = killInfos.PositionOfShot or _EngineFuncs[352](WORLDIA, 4).T
		local deadLua = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayer", killInfos.KilledID).lua
		local deadMotion = LUA_GetMotionID(deadLua)
		local deadPos = _FFILocalFuncs[79](deadMotion)
		local dist = (deadPos - playerPos):Norm()
		CurrentPos = nil
		CurrentDlgRank = 0
		CurrentDist = dist
		CurrentPos = deadPos:Clone()
		CurrentPos.z = CurrentPos.z + 50
		NbKillSinceLastDeath = NbKillSinceLastDeath + 1

		if NbKillSinceLastDeath >= 3 then
			if NbKillSinceLastDeath == 10 then
				AddDisplayMedal("GOD_MODE")
			elseif NbKillSinceLastDeath == 5 then
				AddDisplayMedal("RAGE")
			elseif NbKillSinceLastDeath == 3 then
				AddDisplayMedal("KILLING_SPREE")
			end
		end

		if WarmingUpAvailable then
			AddDisplayMedal("WARMING_UP")

			WarmingUpAvailable = false
		end

		if not killInfos.IsSuicide then
			if killInfos.IsHeadshot then
				AddDisplayMedal("HEADSHOT")
			end

			if killInfos.Type == 14 then
				AddDisplayMedal("HOT_STUFF")
			end

			if dist > 4000 and killInfos.WeaponID ~= 17 then
				AddDisplayMedal("LONG_SHOT")
			end

			if dist < 500 then
				AddDisplayMedal("POINT_BLANK")
			end

			if bit.band(killInfos.MedalFlags, 1) ~= 0 then
				AddDisplayMedal("8_BALL")
			end

			if bit.band(killInfos.MedalFlags, 32) ~= 0 then
				AddDisplayMedal("QUICK_DRAW")
			end

			if bit.band(killInfos.MedalFlags, 4) ~= 0 then
				AddDisplayMedal("BAREBACK")
			end

			if bit.band(killInfos.MedalFlags, 8) ~= 0 then
				AddDisplayMedal("BOTTOM_UP")
			end

			if bit.band(killInfos.MedalFlags, 16) ~= 0 then
				AddDisplayMedal("DEATH_FROM_ABOVE")
			end

			if killInfos.WeaponID == 9 then
				AddDisplayMedal("CAPTAIN_CRUNCH")
			end

			if killInfos.WeaponID == 9 or killInfos.WeaponID == 8 or killInfos.WeaponID == 10 then
				AddDisplayMedal("HUMILIATION")
			end
		end

		local playerInfo = _EngineFuncs[352](WORLDIA, 8)

		if playerInfo.LocalPlayerLifeRatio < 0.1 and playerInfo.LocalPlayerLifeRatio > 0 then
			AddDisplayMedal("CORNERED_BEAST")
		end

		if _CScript.S09231836102136961342571202349857039() - KillStreakTimer < 5000 then
			KillStreakNbKill = KillStreakNbKill + 1

			if KillStreakNbKill == 1 then
				AddDisplayMedal("DOUBLE_KILL")
			else
				AddDisplayMedal("TRIPLE_KILL")

				KillStreakTimer = _CScript.S09231836102136961342571202349857039()
				KillStreakNbKill = 0
			end
		else
			KillStreakTimer = _CScript.S09231836102136961342571202349857039()
			KillStreakNbKill = 0
		end

		KillPerVictim[killInfos.KilledID] = (KillPerVictim[killInfos.KilledID] or 0) + 1

		if KillPerVictim[killInfos.KilledID] >= 3 then
			AddDisplayMedal("DOMINATION")
		end

		if LastVictim == killInfos.KilledID then
			AddDisplayMedal("ACHARNEMENT")
		end

		LastVictim = killInfos.KilledID
		local lh = _EngineFuncs[357](PlayerLUA, "GetGrabbedObject", 1)
		local rh = _EngineFuncs[357](PlayerLUA, "GetGrabbedObject", 2)

		if lh and rh and lh.lua ~= rh.lua then
			AddDisplayMedal("COW_BOY")
		end

		if not _EngineFuncs[352](PlayerLUA, 17) then
			AddDisplayMedal("AFTERLIFE", true)
		end

		if NbTotalDeath == 1 then
			AddDisplayMedal("FIRST_BLOOD")
		end
	end
end

function GetPosFromRank(medal, rank)
	local mat = Matrix()
	local wantedPos = mat.T - mat.K * 50 - mat.I * (25 - rank * 5) + mat.J * 5
	medal.Pos = _FFILocalFuncs[163](medal.Pos or wantedPos, wantedPos, TIME_GetAI_DT() * 10)

	return medal.Pos
end

function DrawSprite(name, pos, color, size)
	table.insert(DrawMedalList, {
		Pos = pos,
		TextureIndex = MedalsTextureIndex[name],
		Color = color,
		Size = size,
		Name = name
	})
end

function Medal_Appear(medal, rank)
	local pos = GetPosFromRank(medal, rank)
	pos = pos + Vector4(0, 0, 50 * (1 - medal.Ratio)^2)

	DrawSprite(medal.Name, pos, Vector4(1, 1, 1, 0.1 + medal.Ratio^2), 2.5 + (1 - medal.Ratio^2) * 10)

	medal.Ratio = medal.Ratio + TIME_GetAI_DT() / 0.2

	if medal.Ratio >= 1 then
		medal.Ratio = 0
		medal.Update = Medal_Display

		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_UI_MedalPosition", (pos.x + 20) * 2.5)
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_Win_Medal")

		local voice = MedalsVoice[medal.Name]

		if voice then
			table.insert(MedalsToSay, voice)
		end
	end
end

function Medal_Display(medal, rank)
	local pos = GetPosFromRank(medal, rank)

	DrawSprite(medal.Name, pos, Vector4(1, 1, 1, 1), 2.5)

	medal.Ratio = medal.Ratio + TIME_GetAI_DT() / 2

	if medal.Ratio > 1 then
		medal.Ratio = 0
		medal.Update = Medal_Diseappear
	end
end

function Medal_Diseappear(medal, rank)
	local pos = GetPosFromRank(medal, rank)

	DrawSprite(medal.Name, pos, Vector4(1, 1, 1, 1 - (medal.Ratio * 2)^0.5), (1 + 5 * medal.Ratio) * 2.5)

	medal.Ratio = medal.Ratio + TIME_GetAI_DT() / 0.3

	if medal.Ratio > 1 then
		table.remove(MedalsToDisplay, 1)
	end
end

function Medal_Wait(medal, rank)
	medal.TimeToWait = medal.TimeToWait - TIME_GetAI_DT()

	if medal.TimeToWait <= 0 then
		medal.Ratio = 0
		medal.Update = Medal_Appear
	end
end

function CreateDialog(name)
	NumDialog = NumDialog + 1
	local dir = DisplayMat.T - CurrentPos
	local dirnorm = math.min(math.max(dir:Norm(), 700), 5000)

	return {
		AllowInteraction = false,
		SilentOpeningAndClosing = true,
		Closing = false,
		Class = "TypeGroup_H",
		Opening = false,
		DisplayFlags = 5,
		Id = "MedalBox_" .. NumDialog,
		Blend = {
			Ratio = 1,
			Mode = 3,
			ZeroDistance = 10000,
			DiffMultiplier = Vector4(1, 1, 2, 1)
		},
		MatrixOffset = _FFILocalFuncs[145](Vector4(0, 0, 1), dir * 1 / dirnorm, CurrentPos + Vector4(0, 0, -0.05 * dirnorm * CurrentDlgRank) + DisplayMat.I * dirnorm * 0.06) * 0.00125 * dirnorm,
		SubContents = {
			{
				Scale = 0.2,
				Class = "TypeImage",
				Pow22 = true,
				Image = MedalsTextureIndex[name],
				Color = Vector4(1, 1, 1, 1)
			},
			{
				Width = 10,
				Scale = 0.4,
				Class = "TypeText",
				Text = LOC("MEDAL_" .. name)
			}
		}
	}
end

function Dialog_Wait(dialog)
	dialog.TimeToWait = dialog.TimeToWait - TIME_GetAI_DT()

	if dialog.TimeToWait <= 0 then
		dialog.Ratio = 0
		dialog.Update = Dialog_Display
		dialog.SndID = _CScript.S089407029592557573503077023498570398("Medal3D")

		_CScript.S09070326096332005113306202349857039842514(dialog.SndID, dialog.Pos, Vector4(1, 0, 0, 0))
		_CScript.S089911207579056319704596023498570(dialog.SndID, "Play_UI_Win_Medal")

		local voice = MedalsVoice[dialog.Name]

		if voice then
			table.insert(MedalsToSay, voice)
		end
	end
end

function Dialog_Display(dialog)
	dialog.Ratio = dialog.Ratio + TIME_GetAI_DT() / 2.5

	if dialog.Ratio < 1 then
		ADD_DialogBox(dialog.Dialog, 250)
	else
		_CScript.S089514360032763546075073023498570398(dialog.SndID)
		table.remove(DialogToDisplay, 1)
	end
end
