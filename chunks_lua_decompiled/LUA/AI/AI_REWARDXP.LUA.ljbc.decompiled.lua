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
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_HUD_DIALOGBOX.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_WIDGET.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")

FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")

function LogOutD(...)
	return
end

MAN_SPAWN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SPAWN.LUA")
GAME_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
MAN_PROGRESSION = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PROGRESSION.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")
MAN_STAT = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_STAT.LUA")
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
MAN_VOIP = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VOIP.LUA")
WID_RewardXP = dofile(".\\DATA\\WIDGETS\\WID_RewardXP.lua")

function NewPlayerSlot(playerID, playerName, isLocalPlayer, teamID, teamRank, playerRank, playerOrder)
	local self = {
		PlayerID = playerID,
		PlayerName = playerName,
		IsLocalPlayer = isLocalPlayer,
		TeamID = teamID,
		TeamRank = teamRank,
		PlayerRank = playerRank,
		PlayerOrder = playerOrder,
		SlotWidget = nil,
		PuppetWidget = nil,
		NameWidget = nil,
		WinnerWidget = nil,
		RankWidget = nil,
		IsPlayerSetup = false,
		IsWidgetSetup = false,
		LocalPosition = Vector4(),
		LocalYaw = 0,
		IsWinner = nil,
		CurrentState = 0,
		CurrentLevel = nil,
		NewLevel = nil,
		ForceFieldCursor = nil,
		IsDisconnected = nil,
		TeamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", teamID)
	}

	function self.LogOutDebug()
		_EngineFuncs[349](self.PlayerID, self.PlayerName, self.Rank, self.TeamID, self.CurrentLevel, self.NewLevel)
	end

	function self.SetupPlayerLua(playerLua)
		if playerLua then
			self.PuppetWidget.SetSourcePlayerLua(playerLua)
			self.PuppetWidget.SetPuppetFromPlayerLua(playerLua)
			self.PuppetWidget.SetPuppetTeamID(self.TeamID)

			if _EngineFuncs[357](playerLua, "this", "IsBot") then
				local currentLevelWidget = self.LevelWidget.WidgetBinding.GetSubWidgetByLabel("CurrLevel")

				if currentLevelWidget then
					currentLevelWidget.SetText(nil)
				end
			end
		else
			self.PuppetWidget.SetPuppetCharacterMeshID(3)
			self.PuppetWidget.SetPuppetTeamID(self.TeamID)

			self.PuppetWidget.WidgetBinding.LocalIsVisible = false
			self.IsDisconnected = true
			local currentLevelWidget = self.LevelWidget.WidgetBinding.GetSubWidgetByLabel("CurrLevel")

			if currentLevelWidget then
				currentLevelWidget.SetText("SCOREBOARD_DISCONNECTED")
			end
		end

		self.IsPlayerSetup = true
	end

	function self.SetupWidget(localPosition, localYaw, isRegroupedByTeam)
		self.LocalPosition = localPosition
		self.LocalYaw = localYaw
		self.IsRegroupedByTeam = isRegroupedByTeam
		self.SlotWidget = WIDGET_FactoryWidget(WID_RewardXP.PlayerSlotWidgetData, _FFILocalFuncs[146](localPosition, Vector4(0, localYaw)))
		self.PuppetWidget = self.SlotWidget.WidgetBinding.GetSubWidgetByLabel("Puppet")
		self.NameWidget = self.SlotWidget.WidgetBinding.GetSubWidgetByLabel("Name")
		self.WinnerWidget = self.SlotWidget.WidgetBinding.GetSubWidgetByLabel("Winner")
		self.LevelWidget = self.SlotWidget.WidgetBinding.GetSubWidgetByLabel("Level")
		self.RankWidget = self.SlotWidget.WidgetBinding.GetSubWidgetByLabel("Rank")
		self.LevelWidget.WidgetBinding.LocalIsVisible = false
		self.WinnerWidget.WidgetBinding.LocalIsVisible = false

		self.NameWidget.SetText(self.PlayerName)

		local speakerWidget = self.NameWidget.WidgetBinding.GetSubWidgetByLabel("Speaker")

		if speakerWidget and not self.IsDisconnected then
			local peerMaster = PID_GetPeerMaster(self.PlayerID)

			if peerMaster then
				speakerWidget.SetTextureMediaIndex(_EngineFuncs[357](MAN_VOIP, "GetSpeakerTexture", peerMaster))

				if self.TeamMedia then
					speakerWidget.Color = self.TeamMedia.HUDColor
				end
			end
		end

		local currentLevelWidget = self.LevelWidget.WidgetBinding.GetSubWidgetByLabel("CurrLevel")

		if currentLevelWidget then
			local upWidget = currentLevelWidget.WidgetBinding.GetSubWidgetByLabel("UpIcon")

			if upWidget then
				upWidget.WidgetBinding.LocalIsVisible = false
			end
		end

		if self.TeamMedia then
			self.WinnerWidget.Color = self.TeamMedia.HUDColor
			self.NameWidget.Color = self.TeamMedia.HUDColor
			self.RankWidget.Color = self.TeamMedia.HUDColor
		end

		if self.RankWidget then
			local rankText = self.PlayerRank and tostring(self.PlayerRank) .. _EngineFuncs[357](MAN_PLAYER_INFO, "GetRankSuffix", self.PlayerRank) or nil

			self.RankWidget.SetText(rankText)

			if isRegroupedByTeam then
				self.RankWidget.WidgetBinding.LocalIsVisible = false
			end
		end

		self.IsWidgetSetup = true
	end

	function self.SetCurrentLevel(currentlevel)
		self.CurrentLevel = currentlevel
		local currentLevelWidget = self.LevelWidget.WidgetBinding.GetSubWidgetByLabel("CurrLevel")

		if currentLevelWidget then
			local colorTag = Font_ColorToTagString(Vector4(255, 127, 0, 255) / 255) .. " "

			currentLevelWidget.SetLocParams({
				Id = currentLevelWidget.WidgetData.Text,
				Append = " " .. colorTag .. currentlevel
			})
		end
	end

	function self.PlayNewLevel(newLevel)
		self.NewLevel = newLevel
		local currentLevelWidget = self.LevelWidget.WidgetBinding.GetSubWidgetByLabel("CurrLevel")

		if currentLevelWidget then
			local colorTag = Font_ColorToTagString(Vector4(255, 127, 0, 255) / 255) .. " "

			currentLevelWidget.SetLocParams({
				Id = currentLevelWidget.WidgetData.Text,
				Append = " " .. colorTag .. newLevel
			})

			function currentLevelWidget.OnTextRenderedCallback(widget)
				local upWidget = widget.WidgetBinding.GetSubWidgetByLabel("UpIcon")

				if upWidget then
					local extendAABB = widget.GetExtendAABB()
					upWidget.WidgetBinding.LocalIsVisible = true

					upWidget.WidgetBinding.SetLocalPosition(upWidget.WidgetBinding.InitLocalMatrix.T + Vector4(extendAABB.z))
				end
			end
		end

		if self.PuppetWidget and self.PuppetWidget.PuppetFBXMediaIndex then
			_EngineFuncs[356](MAN_FX, "AddParticuleLevelUp", self.PuppetWidget.PuppetFBXMediaIndex)
		end

		self.ForceFieldCursor = 0

		self.LevelWidget.WidgetTweener.Play("LevelUp")
	end

	function self.SetState(state)
		if state ~= self.CurrentState then
			if self.CurrentState == 2 then
				self.SlotWidget.WidgetTweener.Play("RankHide")
			elseif self.CurrentState == 4 then
				self.SlotWidget.WidgetTweener.Play("WinnerHide")
				self.SlotWidget.WidgetTweener.Play("RankHide")
			end

			if state == 1 then
				-- Nothing
			elseif state == 3 then
				self.SlotWidget.WidgetTweener.Play("GoToAdvancedFromIdle")
				self.SlotWidget.WidgetTweener.Play("WinnerShow")
			elseif state == 5 then
				if self.IsWinner then
					self.SlotWidget.WidgetTweener.Play("GoToBackgroundFromAdvanced")
				else
					self.SlotWidget.WidgetTweener.Play("GoToBackgroundFromIdle")
				end
			elseif state == 7 then
				local tween = nil

				if self.IsWinner then
					tween = self.SlotWidget.WidgetTweener.LoadTween("GoToForgroundFromAdvanced")
				else
					tween = self.SlotWidget.WidgetTweener.LoadTween("GoToForgroundFromIdle")
				end

				if tween then
					local translateInstruction = tween.GetInstruction("Translate")
					translateInstruction.Change = translateInstruction.Change - self.LocalPosition
					local rotateInstruction = tween.GetInstruction("RotateA")
					rotateInstruction.Change.y = rotateInstruction.Change.y - self.LocalYaw

					tween.Play()
				end

				self.LevelWidget.WidgetTweener.Play("LevelShow")
			elseif state == 9 then
				self.SlotWidget.WidgetTweener.Play("GoToIdleFromBackground")
				self.LevelWidget.WidgetTweener.Play("LevelShow")
			elseif state == 10 then
				local tween = self.SlotWidget.WidgetTweener.LoadTween("GoToIdleFromForground")
				local translateInstruction = tween.GetInstruction("Translate")
				translateInstruction.Change = translateInstruction.Change + self.LocalPosition
				translateInstruction.Begin = translateInstruction.Begin - self.LocalPosition
				local rotateInstruction = tween.GetInstruction("RotateA")
				rotateInstruction.Change.y = rotateInstruction.Change.y + self.LocalYaw
				rotateInstruction.Begin.y = rotateInstruction.Begin.y - self.LocalYaw

				tween.Play()
			end

			self.CurrentState = state
		end
	end

	function self.UpdateState(dt)
		if self.CurrentState == 1 then
			self.SetState(2)
		elseif self.CurrentState == 3 then
			if self.SlotWidget.WidgetTweener.IsCompleted("GoToAdvancedFromIdle") and self.SlotWidget.WidgetTweener.IsCompleted("WinnerShow") then
				self.SetState(4)
			end
		elseif self.CurrentState == 5 then
			if self.SlotWidget.WidgetTweener.IsCompleted("GoToBackgroundFromIdle") or self.SlotWidget.WidgetTweener.IsCompleted("GoToBackgroundFromAdvanced") then
				self.SetState(6)
			end
		elseif self.CurrentState == 7 and (self.SlotWidget.WidgetTweener.IsCompleted("GoToForgroundFromIdle") or self.SlotWidget.WidgetTweener.IsCompleted("GoToForgroundFromAdvanced")) then
			self.SetState(8)
		end

		if self.IsDisconnected and self.PuppetWidget.PuppetFBXMediaIndex then
			local color = Vector4(0, 0, 0, 1) * 0.04

			AddFBXToScene_Edge(self.PuppetWidget.PuppetFBXMediaIndex, 0, color, nil, 1)

			for _, v in pairs(self.PuppetWidget.PlugsHandler.PlugsList) do
				if v.FbxMediaIndex and not v.IsLoading then
					AddFBXToScene_Edge(v.FbxMediaIndex, 0, color, nil, 1)
				end
			end
		end

		if self.ForceFieldCursor then
			local color = Vector4(1, 1, 1, 1) * 0.2 * EaseOnePulse(self.ForceFieldCursor, 0, 0, 1, 1)

			if self.PuppetWidget and self.PuppetWidget.PuppetFBXMediaIndex then
				AddFBXToScene_ForceField(self.PuppetWidget.PuppetFBXMediaIndex, 0.1, 0.5, 2, color, color * 5)
			end

			self.ForceFieldCursor = self.ForceFieldCursor + dt * 2

			if self.ForceFieldCursor >= 1 then
				self.ForceFieldCursor = nil
			end
		end
	end

	return self
end

local RewardInfos, TotalRewardPoints = nil
local PlayerSlots = {}
local PlayerSlotsCount = 0
local LocalPlayerSlot, LocalPlayerID, RewardRoomManagerLua, PlayersLvlInfos, VolumetricFogFbx = nil
RoomAdditiveShader = _EngineFuncs[292]([[
		float4 R = FETCH_B(tx0,TexCoord);
		float4 PrenderRes = FETCH_B(tx2,TexCoord);
		R.a = pow(PrenderRes.z,2.2);
		R.xyz *= R.a * 10;
//		R.w = 0;  // Additive
		RETURN(R);
]])

function PreloadAI(object)
	WIDGET_PreloadWidgets(WID_RewardXP)

	if object.VolumetricFogFbxPath then
		VolumetricFogFbx = MEDIA_Preload(object.VolumetricFogFbxPath)
	end

	WinnerTextureMediaIndex = MEDIA_Preload("W:512 H:128 B:4 T:0 Z:0 S:0 M:1 C:00000000 [ArmoryHandle" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	WinnerFontMediaIndex = MEDIA_Preload(Font_ToString(FONTS.WidgetsDefault))

	return MediasToPreload
end

function InitAI(object)
	_EngineFuncs[359](ManDialogBoxes, "MDB_LockMenuOff", "Rewards", true)

	this = object
	this.PlayerSlotSpaces = math.pi * 0.145
	this.PlayerSlotSpacesBeetweenTeams = math.pi * 0.21
	this.PlayerSlotRadius = 250
	this.WaitPlayersDuration = 0.8
	this.ShowWinnersDuration = 2.25
	this.FillBarDuration = 3.5
	this.CountdownDuration = 17.5
	this.WaitLootBoxDuration = 0.5
	this.WaitXpBarDurationWithoutLevelUp = 0.5
	this.WaitXpBarDurationWithLevelUp = 0.5
	this.RateYourFunDuration = 6
	this.VolumetricFogColor = this.VolumetricFogColor or Vector4(0, 0, 0, 1)
	this.VolumetricFogOffset = this.VolumetricFogOffset or Vector4()
	LocalPlayerID = PID_GetRealLocalPlayerID()
	RewardRoomManagerLua = _EngineFuncs[357](MAN_VAR, "GetRewardRoomManagerLua")
	LastMatchID = _EngineFuncs[357](GAME_MANAGER, "GetLastMatchID")
	LastGameEndInfos = _EngineFuncs[357](GAME_MANAGER, "GetLastGameEndInfos")
	LastPlayerRanks = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayerBlocksSortedByRender")
	PlayerInfos = _EngineFuncs[357](MAN_PROGRESSION, "GetLocalPlayerLvlInfos")
	local objectIndex = _EngineFuncs[272](this.SceneMediaIndex, "Plane002")

	_CScript.S08620667089072943714790102349857039842514632527(this.SceneMediaIndex, objectIndex, RoomAdditiveShader, Shader_Transp)

	this.NetworkSimple = true

	LIB_Init()

	NetProxy.TimeToRestart = NetProxy.TimeToRestart or _CScript.S06610442268839753174928102349857039842() * 0.001 + this.CountdownDuration
	AskAgainCount = 0
	AskAgainTimer = 0

	WaitInfos()

	this.SndID = _CScript.S089407029592557573503077023498570398("RewardXP:" .. _CScript.S03770792633994897650922102349857039842514())

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mus_MatchResult_Lp")

	if VolumetricFogFbx then
		local matrix = this.Matrix:Clone()
		local matrix = _FFILocalFuncs[153](matrix, "I", math.pi * 0.5)
		matrix.T = matrix.T + matrix * this.VolumetricFogOffset
		matrix.T.w = 1

		_EngineFuncs[286](VolumetricFogFbx, matrix)
	end

	RewardWidgetInstance = WIDGET_FactoryWidget(WID_RewardXP.RewardWidgetData)

	RewardWidgetInstance.Create()

	RewardWidgetInstance.WidgetBinding.LocalIsVisible = false
	ReasonXPWidget = RewardWidgetInstance.WidgetBinding.GetSubWidgetByLabel("ReasonXP")
	BarXPWidget = RewardWidgetInstance.WidgetBinding.GetSubWidgetByLabel("BarXP")
	ReachedLevelWidget = RewardWidgetInstance.WidgetBinding.GetSubWidgetByLabel("ReachedLevel")
	LootBoxWidget = RewardWidgetInstance.WidgetBinding.GetSubWidgetByLabel("LootBox")
	CountdownWidget = RewardWidgetInstance.WidgetBinding.GetSubWidgetByLabel("Countdown")
	ReasonXPWidget.WidgetBinding.LocalIsVisible = false
	BarXPWidget.WidgetBinding.LocalIsVisible = false
	ReachedLevelWidget.WidgetBinding.LocalIsVisible = false
	LootBoxWidget.WidgetBinding.LocalIsVisible = false
	CountdownWidget.WidgetBinding.LocalIsVisible = false
	local reasonXpTextWidget = ReasonXPWidget.WidgetBinding.GetSubWidgetByLabel("Text")

	reasonXpTextWidget.SetText("")

	MainWidgetInstance = WIDGET_FactoryWidget(WID_RewardXP.MainWidgetData)

	MainWidgetInstance.Create()

	LootBoxWorldWidget = MainWidgetInstance.WidgetBinding.GetSubWidgetByLabel("LootBoxWorld")
	LootBoxWorldWidget.WidgetBinding.LocalIsVisible = false
	PlayerSlotsWidget = MainWidgetInstance.WidgetBinding.GetSubWidgetByLabel("PlayerSlots")
	TeamBannerWidget = MainWidgetInstance.WidgetBinding.GetSubWidgetByLabel("TeamBanner")
	TeamBannerWidget.WidgetBinding.LocalIsVisible = false

	AddPlayerSlots()
	SetState(0, "WaitPlayers")
	OnLuaEnd(function ()
		RewardWidgetInstance.Destroy()
		MainWidgetInstance.Destroy()
		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Mus_MatchResult_Lp")
		_EngineFuncs[359](ManDialogBoxes, "MDB_LockMenuOff", "Rewards", false)

		if IsInStates(0, "FillXPBar") then
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Sfx_MatchResult_Line_Progress")
		end

		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](7, "UpdateRender")
	_EngineFuncs[377](180, "UpdateDisplayAI")
end

function GetPlayerTeamID(playerID)
	local teamID = GetPlayerTeam(playerID)

	return teamID
end

function GetPlayerList()
	local playerList = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayerList")

	return playerList
end

function AddPlayerSlots()
	local playerList = GetPlayerList()

	for playerID, v in pairs(playerList) do
		local playerRank, playerOrder, isPlayerRanked = nil

		for index, value in ipairs(LastPlayerRanks) do
			if value.PlayerID == playerID then
				playerRank = value.Rank
				playerOrder = index
				isPlayerRanked = true

				break
			end
		end

		if isPlayerRanked then
			local teamID = GetPlayerTeamID(playerID)
			local teamRank = teamID and LastGameEndInfos.TeamRanks and LastGameEndInfos.TeamRanks[teamID] and LastGameEndInfos.TeamRanks[teamID].Rank or nil

			if teamRank then
				local isLocalPlayer = playerID == LocalPlayerID
				local playerSlot = NewPlayerSlot(playerID, v.Name, isLocalPlayer, teamID, teamRank, playerRank, playerOrder)
				PlayerSlots[playerID] = playerSlot
				PlayerSlotsCount = PlayerSlotsCount + 1

				if isLocalPlayer then
					LocalPlayerSlot = playerSlot
				end

				playerSlot.IsWinner = false

				if LastGameEndInfos and LastGameEndInfos.WinningPlayers then
					for _, winningPlayerID in pairs(LastGameEndInfos.WinningPlayers) do
						if playerID == winningPlayerID then
							playerSlot.IsWinner = true

							break
						end
					end
				end
			else
				_EngineFuncs[349]("AI_REWARDXP", "No team rank for PlayerID " .. playerID)
			end
		else
			_EngineFuncs[349]("AI_REWARDXP", "No player rank for PlayerID " .. playerID)
		end
	end

	local orderedPlayerSlots = {}

	for _, v in pairs(PlayerSlots) do
		table.insert(orderedPlayerSlots, v)
	end

	table.sort(orderedPlayerSlots, function (a, b)
		if a.IsWinner ~= b.IsWinner then
			return a.IsWinner
		end

		if a.TeamRank ~= b.TeamRank then
			return a.TeamRank < b.TeamRank
		end

		if a.PlayerRank ~= b.PlayerRank then
			return a.PlayerRank < b.PlayerRank
		end

		return a.PlayerOrder < b.PlayerOrder
	end)

	local areRegroupedByTeam = #orderedPlayerSlots <= 2

	for k, v in ipairs(orderedPlayerSlots) do
		for i = k + 1, #orderedPlayerSlots do
			if v.TeamID == orderedPlayerSlots[i].TeamID then
				areRegroupedByTeam = true

				break
			end
		end
	end

	local slotsPositionRange = 0
	local slotsPositionOffset = {}

	for i = 1, #orderedPlayerSlots - 1 do
		slotsPositionOffset[i] = slotsPositionRange

		if orderedPlayerSlots[i].TeamID == orderedPlayerSlots[i + 1].TeamID then
			slotsPositionRange = slotsPositionRange + this.PlayerSlotSpaces
		else
			slotsPositionRange = slotsPositionRange + this.PlayerSlotSpacesBeetweenTeams
		end
	end

	slotsPositionOffset[#orderedPlayerSlots] = slotsPositionRange
	local slotsPositionLeft = -slotsPositionRange * 0.5

	for k, v in ipairs(orderedPlayerSlots) do
		local localAngle = slotsPositionLeft + slotsPositionOffset[k]
		local localPosition = TransformCylindricToCartesianCoord(Vector4(localAngle, this.PlayerSlotRadius))
		localPosition.z = localPosition.z + this.PlayerSlotRadius

		v.SetupWidget(localPosition, -localAngle, areRegroupedByTeam)
		PlayerSlotsWidget.WidgetBinding.AddSubWidget(v.SlotWidget)
		v.SlotWidget.WidgetBinding.UpdateGlobalMatrix(PlayerSlotsWidget.WidgetBinding.GlobalMatrix, PlayerSlotsWidget.WidgetBinding.GlobalIsVisible, PlayerSlotsWidget.WidgetBinding.GlobalAlpha)
		_EngineFuncs[349](v.SlotWidget.WidgetBinding.GlobalMatrix.T - MainWidgetInstance.WidgetBinding.GlobalMatrix.T)
	end
end

function SetupPlayerSlots()
	local playerList = GetPlayerList()
	local areAllSlotsSetup = true

	for _, v in pairs(PlayerSlots) do
		if not v.IsPlayerSetup then
			local playerInfo = playerList[v.PlayerID]

			if not playerInfo or not playerInfo.IsConnected then
				v.SetupPlayerLua(nil)
			elseif playerInfo.lua and _CScript.S0427097092706268675145110234985703984251(playerInfo.lua) then
				v.SetupPlayerLua(playerInfo.lua)
			else
				areAllSlotsSetup = false
			end
		end
	end

	return areAllSlotsSetup
end

function OnClaimMatchReceived(err, result)
	if err then
		RewardInfoError = true

		if err.errCode == 22 then
			_EngineFuncs[351]("ONLINE_ClaimMatchReward : match not found on server (errCode 22) ")
		else
			_EngineFuncs[351]("ONLINE_ClaimMatchReward error received ", err)
		end
	end
end

function WaitInfos()
	if not RewardInfos then
		RewardInfos = _EngineFuncs[357](GAME_MANAGER, "GetRewardInfos")

		if not RewardInfos then
			if RewardInfoError then
				RewardInfos = {}
			elseif AskAgainTimer > 4000 then
				AskAgainCount = AskAgainCount + 1

				if AskAgainCount <= 1 then
					_EngineFuncs[128]({
						SessionID = _CScript.S065802449859014768061418023498570398(),
						MatchID = LastMatchID
					}, OnClaimMatchReceived)

					AskAgainTimer = 0
				elseif AskAgainCount == 2 then
					_EngineFuncs[351]("[ONLINE] After one more try we did not receive the last match reward infos")

					RewardInfos = {}
				end
			else
				AskAgainTimer = AskAgainTimer + _CScript.S0920048163272665575829650234985703984()
			end
		end
	end

	if RewardInfos then
		if not TotalRewardPoints then
			local sum = 0

			for _, v in pairs(RewardInfos) do
				sum = sum + v.Points
			end

			TotalRewardPoints = sum
			local playerInfosBefore = _EngineFuncs[357](MAN_PROGRESSION, "GetLocalPlayerLvlInfos", -sum)
			local playerInfosAfter = _EngineFuncs[357](MAN_PROGRESSION, "GetLocalPlayerLvlInfos")

			_EngineFuncs[356](RewardRoomManagerLua, "SetPlayerLvlInfos", LocalPlayerID, sum, playerInfosBefore.Lvl, playerInfosAfter.Lvl)

			TotalReward = {
				LootBox = (playerInfosAfter.LootBox or 0) - (playerInfosBefore.LootBox or 0),
				Coins = (playerInfosAfter.Coins or 0) - (playerInfosBefore.Coins or 0)
			}
			local tag = {
				matchid = LastMatchID,
				lvlFinal = playerInfosAfter.Lvl,
				lvlGain = playerInfosAfter.Lvl - playerInfosBefore.Lvl,
				xpGain = TotalRewardPoints
			}

			for k, v in pairs(RewardInfos) do
				tag["point" .. (v.RawName or k)] = v.Points
			end

			TRACK_SendTag("xp.augment", tag)

			PlayerInfos = playerInfosBefore

			_EngineFuncs[349]("AI_REWARDXP", "RewardInfos", RewardInfos)
			_EngineFuncs[349]("AI_REWARDXP", "LastGameEndInfos", LastGameEndInfos, "LastPlayerRanks", LastPlayerRanks)
		end

		return true
	end

	return false
end

function UpdateAI()
	LIB_Update()

	CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	StateUpdate[0]()

	for _, v in pairs(PlayerSlots) do
		v.UpdateState(CurrentDT)
	end

	MainWidgetInstance.UpdateState(CurrentDT)
	RewardWidgetInstance.UpdateState(CurrentDT)

	if VolumetricFogFbx then
		AddFBXToScene_VolumetricFog(VolumetricFogFbx, this.VolumetricFogColor)
	end
end

function UpdateDisplayAI()
	if TeamBannerWidget and TeamBannerWidget.MeshMediaIndex and TeamBannerWidget.IsMeshSetup and TeamBannerWidget.TeamColor and TeamBannerWidget.TeamAlpha then
		if TeamBannerColorObjectIndex then
			_FFILocalFuncs[213](TeamBannerWidget.MeshMediaIndex, TeamBannerColorObjectIndex, 4, TeamBannerWidget.TeamColor * TeamBannerWidget.TeamAlpha, true)
		end

		if TeamBannerTextObjectIndex then
			_FFILocalFuncs[213](TeamBannerWidget.MeshMediaIndex, TeamBannerTextObjectIndex, 4, TeamBannerWidget.TeamColor * TeamBannerWidget.TeamAlpha * 0.02, true)
			AddFBXToScene_UI_Transparency(TeamBannerWidget.MeshMediaIndex, 0.75, Vector4(), nil, nil, TeamBannerTextObjectIndex)
		end
	end

	local widgetMatrix = this.Matrix:Clone()
	widgetMatrix = _FFILocalFuncs[153](widgetMatrix, "I", math.pi)

	MainWidgetInstance.UpdateMatrix(widgetMatrix)
	RewardWidgetInstance.UpdateMatrix(widgetMatrix)

	return areAllSlotsSetup
end

DefaultFontShader = _EngineFuncs[292]([[
float4 ReturnColor = FETCH_B(tx0,TexCoord);

ReturnColor.a = vector0.a * ReturnColor.r;
ReturnColor.rgb = vector0.bgr * ReturnColor.r;

RETURN(ReturnColor);
]])

function UpdateRender()
	WIDGET_UpdateWidgetsToRender()

	if not WinnerDrawn then
		_FFILocalFuncs[178](WinnerTextureMediaIndex)
		_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 0))
		_FFILocalFuncs[195]()
		_CScript.S020404203148888902198902023498570398425146325()
		_FFILocalFuncs[16](WinnerFontMediaIndex)
		_CScript.S018708812555776940187910023498570398(1, 1)

		local winnerExtend = _FFILocalFuncs[185]("WINNER")
		local textExtend = _FFILocalFuncs[185](LOC("INTEL_Winner"))
		local scale = 0.8

		if winnerExtend.z < textExtend.z and textExtend.z > 0 then
			scale = scale * winnerExtend.z / textExtend.z
		end

		_CScript.S018708812555776940187910023498570398(scale, scale)
		_FFILocalFuncs[190](Vector4(256, 0), Vector4(1, 1, 1, 1), LOC("INTEL_Winner"), DefaultFontShader)
		_CScript.S018708812555776940187910023498570398(1, 1)

		WinnerDrawn = true
	end
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

local WaitingPlayerTime = nil

function WaitPlayersEnter()
	LogOutD("WaitPlayers", _CScript.S0668067580858340218909670234985703984(), _CScript.S06480850196831883486609502349857039())

	WaitingPlayerTime = 0
end

function WaitPlayersUpdate()
	WaitInfos()

	WaitingPlayerTime = WaitingPlayerTime + CurrentDT
	LocalPlayerLUA = _EngineFuncs[352](this.World, 44)
	AreAllPlayerSlotsSetup = SetupPlayerSlots()

	if LocalPlayerLUA and AreAllPlayerSlotsSetup and this.WaitPlayersDuration < WaitingPlayerTime then
		SetState(0, "ShowWinners")
	end
end

function WaitPlayersExit()
	WaitingPlayerTime = nil
end

local ShowingWinnersTime = nil

function ShowWinnersEnter()
	LogOutD("ShowWinners", LastGameEndInfos.WinningteamID)

	if USE_TEAM_BANNER then
		local range, cursor, object = nil

		if PlayerSlotsCount == 2 then
			cursor = 0
			range = 0.1
			object = "1v1"
		elseif PlayerSlotsCount == 3 then
			cursor = 0.6
			range = 0.1
			object = "ffa3"
		elseif PlayerSlotsCount == 4 then
			if LastGameEndInfos.WinningPlayers and #LastGameEndInfos.WinningPlayers > 1 then
				cursor = 0.2
				range = 0.1
				object = "2v2"
			else
				cursor = 0.8
				range = 0.1
				object = "ffa4"
			end
		elseif PlayerSlotsCount == 6 then
			cursor = 0.4
			range = 0.1
			object = "3v3"
		end

		if cursor then
			TeamBannerWidget.WidgetBinding.LocalIsVisible = true

			_CScript.S081711314575663194671414023498570(TeamBannerWidget.MeshMediaIndex)

			if LastGameEndInfos.WinningteamID then
				local winningTeamMedia = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "TeamColors", LastGameEndInfos.WinningteamID)
				TeamBannerWidget.TeamColor = winningTeamMedia.HUDColor * 10
				TeamBannerWidget.TeamAlpha = 1
				TeamBannerTextObjectIndex = _EngineFuncs[272](TeamBannerWidget.MeshMediaIndex, "WinnerText")

				if TeamBannerTextObjectIndex then
					_CScript.S09141530780898188106153502349857039842514632(TeamBannerWidget.MeshMediaIndex, TeamBannerTextObjectIndex, 0, 0, WinnerTextureMediaIndex)
					_FFILocalFuncs[103](TeamBannerWidget.MeshMediaIndex, TeamBannerTextObjectIndex, false, true)
				end

				TeamBannerColorObjectIndex = _EngineFuncs[272](TeamBannerWidget.MeshMediaIndex, "basecolor")

				if TeamBannerColorObjectIndex then
					_FFILocalFuncs[103](TeamBannerWidget.MeshMediaIndex, TeamBannerColorObjectIndex, false, true)
				end
			end

			TeamBannerModeObjectIndex = _EngineFuncs[272](TeamBannerWidget.MeshMediaIndex, object)

			if TeamBannerModeObjectIndex then
				_FFILocalFuncs[103](TeamBannerWidget.MeshMediaIndex, TeamBannerModeObjectIndex, false, true)
			end

			TeamBannerBaseObjectIndex = _EngineFuncs[272](TeamBannerWidget.MeshMediaIndex, "basea")

			if TeamBannerBaseObjectIndex then
				_FFILocalFuncs[103](TeamBannerWidget.MeshMediaIndex, TeamBannerBaseObjectIndex, false, true)
			end

			TeamBannerWidget.SetAnim(0, range / 0.1, false, false, cursor, nil, range)
			TeamBannerWidget.WidgetTweener.Play("Pulse")

			OutAnim = {
				Range = 0.05,
				Cursor = cursor + 0.1,
				Speed = range / 0.1
			}
			EndAnim = {
				Range = 0.04,
				Cursor = cursor + 0.15,
				Speed = range / 0.1
			}
		end
	end

	if not USE_TEAM_BANNER or not LastGameEndInfos.WinningteamID then
		for _, v in pairs(PlayerSlots) do
			if v.IsWinner then
				v.SetState(3)
			else
				v.SetState(1)
			end
		end
	end

	ShowingWinnersTime = 0

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_CharacterWhoosh")
end

function ShowWinnersUpdate()
	ShowingWinnersTime = ShowingWinnersTime + CurrentDT

	if this.ShowWinnersDuration < ShowingWinnersTime then
		SetState(0, "OpenReward")
	end
end

function ShowWinnersExit()
	if OutAnim then
		TeamBannerWidget.SetAnim(0, OutAnim.Speed, false, false, OutAnim.Cursor, nil, OutAnim.Range)

		if TeamBannerWidget.TeamColor then
			local tween = TeamBannerWidget.WidgetTweener.LoadTween("Neutral")
			local translateInstruction = tween.GetInstruction("TeamColor")
			translateInstruction.Change = translateInstruction.Change + translateInstruction.Begin - TeamBannerWidget.TeamColor
			translateInstruction.Begin = TeamBannerWidget.TeamColor

			tween.Play()
		end
	end

	ShowingWinnersTime = nil
end

function OpenRewardEnter()
	LogOutD("OpenReward")

	for _, v in pairs(PlayerSlots) do
		if v.IsLocalPlayer then
			v.SetCurrentLevel(PlayerInfos.Lvl)
			v.SetState(7)
		else
			v.SetState(5)
		end
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_CharacterWhoosh")

	RewardWidgetInstance.WidgetBinding.LocalIsVisible = true
	local currentLevelWidget = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("CurrentLevel")
	local nextLevelWidget = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("NextLevel")
	local gaugeWidget = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("Gauge")
	local xpInLevel = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("XpInLevel")
	local xpReward = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("XpReward")

	currentLevelWidget.SetText(tostring(PlayerInfos.Lvl))
	nextLevelWidget.SetText(tostring(PlayerInfos.Lvl + 1))

	gaugeWidget.Ratio = PlayerInfos.XP / PlayerInfos.LvlInfo.RequiredXP

	xpInLevel.SetText(PlayerInfos.XP .. "/" .. PlayerInfos.LvlInfo.RequiredXP)
	xpReward.SetText("0")
	RewardWidgetInstance.WidgetTweener.Play("Open")

	if USE_TEAM_BANNER then
		TeamBannerWidget.WidgetTweener.Play("Fade")
	end
end

function OpenRewardUpdate()
	local isRewardInfoReady = WaitInfos()

	if isRewardInfoReady and RewardWidgetInstance.WidgetTweener.IsCompleted("Open") then
		SetState(0, "FillXPBar")
	end
end

function OpenRewardExit()
	return
end

local CurrentRewardedPoints, CurrentLvlInfo, CurrentXpPoints, CurrentNextLvlIndex, CurrentLvl, NextLvlsInfos, TotalDurationToFillXPBars, ElapsedTimeInFillingXPBars, DisplayDurationOfOneReason, ElapsedTimeInCurrentReason, CurrentReasonIndex = nil

function FillXPBarEnter()
	LogOutD("FillXPBar")

	CurrentRewardedPoints = 0
	CurrentNextLvlIndex = nil
	CurrentLvlInfo = PlayerInfos.LvlInfo
	CurrentXpPoints = PlayerInfos.XP
	CurrentLvl = PlayerInfos.Lvl
	BarXPWidget.WidgetBinding.LocalIsVisible = true

	BarXPWidget.WidgetTweener.Play("HideLevel")

	local currentLevelWidget = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("CurrentLevel")
	local nextLevelWidget = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("NextLevel")
	local gaugeWidget = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("Gauge")
	local xpInLevel = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("XpInLevel")
	local xpReward = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("XpReward")

	currentLevelWidget.SetText(tostring(PlayerInfos.Lvl))
	nextLevelWidget.SetText(tostring(PlayerInfos.Lvl + 1))

	gaugeWidget.Ratio = PlayerInfos.XP / PlayerInfos.LvlInfo.RequiredXP

	xpInLevel.SetText(PlayerInfos.XP .. "/" .. PlayerInfos.LvlInfo.RequiredXP)

	local xpRewardText = string.gsub(xpReward.WidgetData.Text, "#XpCount", string.format("%.f", CurrentRewardedPoints))

	xpReward.SetText(xpRewardText)

	NextLvlsInfos = _EngineFuncs[357](MAN_PROGRESSION, "GetNextLvlInfos", CurrentLvl + 1, TotalRewardPoints)

	BarXPWidget.WidgetTweener.Pause("Filling")

	TotalDurationToFillXPBars = this.FillBarDuration
	ElapsedTimeInFillingXPBars = 0

	if #RewardInfos > 0 then
		ReasonXPWidget.WidgetTweener.Play("SwitchIn")

		DisplayDurationOfOneReason = (TotalDurationToFillXPBars - 0.1) / #RewardInfos
		ElapsedTimeInCurrentReason = 0
		CurrentReasonIndex = 1
		local reasonXpTextWidget = ReasonXPWidget.WidgetBinding.GetSubWidgetByLabel("Text")
		local xpText = reasonXpTextWidget.WidgetData.Text
		xpText = string.gsub(xpText, "#XpName", RewardInfos[CurrentReasonIndex].Name)
		xpText = string.gsub(xpText, "#XpCount", RewardInfos[CurrentReasonIndex].Points)

		reasonXpTextWidget.SetText(xpText)

		ReasonXPWidget.WidgetBinding.LocalIsVisible = true

		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_MessageGain")
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_Line_Progress")
end

function FillXPBarUpdate()
	local sequenceProgressCursor = math.min(ElapsedTimeInFillingXPBars / TotalDurationToFillXPBars, 1)
	sequenceProgressCursor = EaseInOutQuad(sequenceProgressCursor, 0, 1, 1)
	local currentRewardPoints = sequenceProgressCursor * TotalRewardPoints
	local addedPoints = currentRewardPoints - CurrentRewardedPoints
	CurrentRewardedPoints = CurrentRewardedPoints + addedPoints
	CurrentXpPoints = CurrentXpPoints + addedPoints
	ElapsedTimeInFillingXPBars = ElapsedTimeInFillingXPBars + CurrentDT

	if CurrentLvlInfo.RequiredXP <= CurrentXpPoints then
		CurrentXpPoints = CurrentXpPoints - CurrentLvlInfo.RequiredXP
		CurrentNextLvlIndex = CurrentNextLvlIndex and CurrentNextLvlIndex + 1 or 1
		CurrentLvlInfo = NextLvlsInfos[CurrentNextLvlIndex]
		CurrentLvl = CurrentLvl + 1
		local currentLevelWidget = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("CurrentLevel")
		local nextLevelWidget = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("NextLevel")

		currentLevelWidget.SetText(tostring(CurrentLvl))
		nextLevelWidget.SetText(tostring(CurrentLvl + 1))
		BarXPWidget.WidgetTweener.Play("Full")
		BarXPWidget.WidgetTweener.Play("HideLevel")
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_Line_Full")
		_EngineFuncs[356](MAN_PROGRESSION, "CheckReachedLevelTrophy")

		if LocalPlayerSlot then
			LocalPlayerSlot.PlayNewLevel(CurrentLvl)
		end
	end

	local xpReward = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("XpReward")
	local xpInLevel = BarXPWidget.WidgetBinding.GetSubWidgetByLabel("XpInLevel")
	local xpRewardText = string.gsub(xpReward.WidgetData.Text, "#XpCount", string.format("%.f", CurrentRewardedPoints))

	xpReward.SetText(xpRewardText)
	xpInLevel.SetText(string.format("%.f / %.f", CurrentXpPoints, CurrentLvlInfo.RequiredXP))
	BarXPWidget.WidgetTweener.SetRatio("Filling", CurrentXpPoints / CurrentLvlInfo.RequiredXP)
	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_ProgressLine", sequenceProgressCursor * 100)

	if #RewardInfos > 0 then
		local switchInTween = ReasonXPWidget.WidgetTweener.LoadTween("SwitchIn")
		local switchOutTween = ReasonXPWidget.WidgetTweener.LoadTween("SwitchOut")
		ElapsedTimeInCurrentReason = ElapsedTimeInCurrentReason + CurrentDT

		if switchOutTween.IsCompleted then
			switchOutTween.Reset()

			if CurrentReasonIndex < #RewardInfos then
				CurrentReasonIndex = CurrentReasonIndex + 1
				ElapsedTimeInCurrentReason = 0
				local reasonXpTextWidget = ReasonXPWidget.WidgetBinding.GetSubWidgetByLabel("Text")
				local xpText = reasonXpTextWidget.WidgetData.Text
				xpText = string.gsub(xpText, "#XpName", RewardInfos[CurrentReasonIndex].Name)
				xpText = string.gsub(xpText, "#XpCount", RewardInfos[CurrentReasonIndex].Points)

				reasonXpTextWidget.SetText(xpText)
				_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_MessageGain")
				switchInTween.Reset()
				switchInTween.Play()
			else
				ReasonXPWidget.WidgetBinding.LocalIsVisible = false
			end
		elseif ElapsedTimeInCurrentReason > DisplayDurationOfOneReason - switchOutTween.Duration and not switchOutTween.IsPlayingOrPaused() then
			switchOutTween.Play()
		end
	end

	if sequenceProgressCursor >= 1 and not BarXPFullTween then
		if PlayerInfos.Lvl < CurrentLvl then
			SetState(0, "WaitXPBarWithLevelUp", CurrentLvl)
		else
			SetState(0, "WaitXPBarWithoutLevelUp")
		end
	end
end

function FillXPBarExit()
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Sfx_MatchResult_Line_Progress")

	CurrentRewardedPoints = nil
	CurrentLvlInfo = nil
	CurrentXpPoints = nil
	CurrentLvl = nil
	CurrentNextLvlIndex = nil
	NextLvlsInfos = nil
	TotalDurationToFillXPBars = nil
	ElapsedTimeInFillingXPBars = nil
	DisplayDurationOfOneReason = nil
	ElapsedTimeInCurrentReason = nil
	CurrentReasonIndex = nil
end

local WaitXPBarTime = nil

function WaitXPBarWithoutLevelUpEnter()
	LogOutD("WaitXPBarWithoutLevelUp")

	WaitXPBarTime = 0
end

function WaitXPBarWithoutLevelUpUpdate()
	WaitXPBarTime = WaitXPBarTime + CurrentDT

	if this.WaitXpBarDurationWithoutLevelUp <= WaitXPBarTime then
		SetState(0, "HideReward")
	end
end

function WaitXPBarWithoutLevelUpExit()
	WaitXPBarTime = nil
end

local WaitXPBarTime, PendingReachedLevel = nil

function WaitXPBarWithLevelUpEnter(reachedLevel)
	LogOutD("WaitXPBarWithLevelUp")

	WaitXPBarTime = 0
	PendingReachedLevel = reachedLevel
end

function WaitXPBarWithLevelUpUpdate()
	WaitXPBarTime = WaitXPBarTime + CurrentDT

	if this.WaitXpBarDurationWithLevelUp <= WaitXPBarTime then
		SetState(0, "ReachedLevel", PendingReachedLevel)
	end
end

function WaitXPBarWithLevelUpExit()
	WaitXPBarTime = nil
	PendingReachedLevel = nil
end

local ReachedLevel = nil

function ReachedLevelEnter(reachedLevel)
	LogOutD("ReachedLevel")

	ReachedLevel = reachedLevel
	ReachedLevelWidget.WidgetBinding.LocalIsVisible = true

	ReachedLevelWidget.WidgetTweener.Play("Intro")

	local reachedLevelTextWidget = ReachedLevelWidget.WidgetBinding.GetSubWidgetByLabel("Text")

	reachedLevelTextWidget.SetLocParams({
		Id = reachedLevelTextWidget.WidgetData.Text,
		Value = ReachedLevel,
		AppendFunction = function (loc)
			return string.gsub(LOC(loc.Id), "#X", loc.Value)
		end
	})

	local reachedLevelNumberWidget = ReachedLevelWidget.WidgetBinding.GetSubWidgetByLabel("Number")

	if reachedLevelNumberWidget then
		reachedLevelNumberWidget.SetText(tostring(ReachedLevel))
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_MessageGainTotal")
end

function ReachedLevelUpdate()
	if ReachedLevelWidget.WidgetTweener.IsCompleted("Intro") then
		ReachedLevelWidget.WidgetTweener.Reset("Intro")
		ReachedLevelWidget.WidgetTweener.Play("Main")
	elseif ReachedLevelWidget.WidgetTweener.IsCompleted("Main") then
		ReachedLevelWidget.WidgetTweener.Reset("Main")
		ReachedLevelWidget.WidgetTweener.Play("Outro")
	elseif ReachedLevelWidget.WidgetTweener.IsCompleted("Outro") then
		if TotalReward.LootBox then
			SetState(0, "WaitLootBox", TotalReward.LootBox)
		else
			SetState(0, "HideReward")
		end
	end
end

function ReachedLevelExit()
	ReachedLevel = nil
end

local LootBoxTime, PendingLootBoxCount = nil

function WaitLootBoxEnter(lootboxCount)
	LogOutD("WaitLootBox")
	RewardWidgetInstance.WidgetTweener.Play("HideXP")

	LootBoxTime = 0
	PendingLootBoxCount = lootboxCount
end

function WaitLootBoxUpdate()
	LootBoxTime = LootBoxTime + CurrentDT

	if this.WaitLootBoxDuration <= LootBoxTime then
		SetState(0, "LootBox", PendingLootBoxCount)
	end
end

function WaitLootBoxExit()
	LootBoxTime = nil
	PendingLootBoxCount = nil
end

local LootBoxCount = nil

function LootBoxEnter(lootboxCount)
	LogOutD("LootBox")

	LootBoxCount = lootboxCount

	if LootBoxCount then
		for i = 1, LootBoxCount do
			local lootboxWidget = LootBoxWorldWidget.WidgetBinding.GetSubWidgetByLabel("Box" .. i)

			if lootboxWidget then
				lootboxWidget.WidgetTweener.Play("Show")
			end
		end

		LootBoxWorldWidget.WidgetBinding.LocalIsVisible = true
	end

	LootBoxWidget.WidgetBinding.LocalIsVisible = true

	LootBoxWidget.WidgetTweener.Play("Intro")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_LootBox")
end

function LootBoxUpdate()
	if LootBoxWidget.WidgetTweener.IsCompleted("Intro") then
		LootBoxWidget.WidgetTweener.Reset("Intro")
		LootBoxWidget.WidgetTweener.Play("Main")
	elseif LootBoxWidget.WidgetTweener.IsCompleted("Main") then
		LootBoxWidget.WidgetTweener.Reset("Main")
		LootBoxWidget.WidgetTweener.Play("Outro")
	elseif LootBoxWidget.WidgetTweener.IsCompleted("Outro") then
		SetState(0, "HideReward", WaitToHideRewardDurationAfterLootBox)
	end
end

function LootBoxExit()
	LootBoxWorldWidget.WidgetTweener.Play("Hide")

	LootBoxCount = nil
end

local IsLevelUpShown, HideRewardTime = nil

function HideRewardEnter()
	LogOutD("HideReward")

	if EndAnim then
		TeamBannerWidget.SetAnim(0, EndAnim.Speed, false, false, EndAnim.Cursor, nil, EndAnim.Range)
	end

	if USE_TEAM_BANNER then
		TeamBannerWidget.WidgetTweener.Play("Fade")
	end

	HideRewardTime = 0
	PlayersLvlInfos = _EngineFuncs[357](RewardRoomManagerLua, "GetPlayerLvlInfos")

	for k, v in pairs(PlayersLvlInfos) do
		for _, playerSlot in pairs(PlayerSlots) do
			if playerSlot.PlayerID == v.PlayerID and not playerSlot.IsLocalPlayer and not playerSlot.IsDisconnected then
				playerSlot.SetCurrentLevel(v.LevelBefore)

				break
			end
		end
	end

	RewardWidgetInstance.WidgetTweener.Play("Hide")
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_MatchResult_CharacterWhoosh")

	for k, v in pairs(PlayerSlots) do
		if v.IsLocalPlayer then
			v.SetState(10)
		else
			v.SetState(9)
		end
	end
end

function HideRewardUpdate()
	HideRewardTime = HideRewardTime + CurrentDT

	if not IsLevelUpShown and HideRewardTime >= 1 then
		for _, playerSlot in pairs(PlayerSlots) do
			for k, v in pairs(PlayersLvlInfos) do
				if playerSlot.PlayerID == v.PlayerID then
					if not playerSlot.IsLocalPlayer and v.LevelBefore < v.LevelAfter then
						playerSlot.PlayNewLevel(v.LevelAfter)
					end

					break
				end
			end
		end

		IsLevelUpShown = true

		SetState(0, "Countdown")
	end
end

function HideRewardExit()
	IsLevelUpShown = nil
	HideRewardTime = nil
end

local IsRatingCreated = nil

function CountdownEnter()
	LogOutD("Countdown")
end

function CountdownUpdate()
	local timeLeft = NetProxy.TimeToRestart and NetProxy.TimeToRestart - _CScript.S06610442268839753174928102349857039842() * 0.001 or this.CountdownDuration

	if not IsRatingCreated and timeLeft <= this.RateYourFunDuration then
		local matrix = this.Matrix:Clone()
		matrix.T = matrix.T + matrix * Vector4(0, 190, 250)
		matrix = _FFILocalFuncs[153](matrix, "J", math.pi)
		matrix = _FFILocalFuncs[153](matrix, "K", math.pi)

		_EngineFuncs[356](MAN_STAT, "CreateRateMatch", LastMatchID, matrix, timeLeft, TotalReward.LootBox or 0)

		IsRatingCreated = true
	end

	if timeLeft <= 0 then
		SetState(0, "CloseReward")
	end
end

function CountdownExit()
	IsRatingCreated = nil
end

function CloseRewardEnter()
	LogOutD("CloseReward")
	RewardWidgetInstance.WidgetTweener.Play("Close")
end

function CloseRewardUpdate()
	if RewardWidgetInstance.WidgetTweener.IsCompleted("Close") then
		SetState(0, "Completed")
	end
end

function CloseRewardExit()
	return
end

function CompletedEnter()
	LogOutD("Completed")

	local nextMap = _EngineFuncs[357](MENUWORLD, "GetLobbyWorld")

	_EngineFuncs[356](GAME_MANAGER, "RestartToMap", nextMap)
	_EngineFuncs[387](296)
end

function CompletedUpdate()
	return
end
