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

local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local MAN_CARD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_CARD.LUA")
local MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
local TeamPanels = {}
local PlayerPanels = {}
local ConnectedPlayers = {}
local ConnectedPlayersCount = 0
local ReadyPlayersCount = 0
local ReadyText, NotReadyText, LocalPlayerPanel = nil

function NewTeamPanel(playersTeamsWidget, widgetName, teamID, maxPlayers)
	local self = {
		Widget = playersTeamsWidget.WidgetBinding.GetSubWidgetByLabelPath(widgetName),
		TeamID = teamID,
		TeamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", teamID),
		MaxPlayers = maxPlayers,
		PlayerPanels = {}
	}
	self.FirstSlotWidget = self.Widget.WidgetBinding.GetSubWidgetByLabel("Slot1")
	self.LastSlotWidget = self.Widget.WidgetBinding.GetSubWidgetByLabel("Slot" .. maxPlayers)
	self.TargetWidget = self.Widget.WidgetBinding.GetSubWidgetByLabelPath({
		"Target",
		"Target"
	})
	self.PlayersStateWidget = self.Widget.WidgetBinding.GetSubWidgetByLabel("PlayersState")
	self.PlayersState = 0
	local rootMatrix = playersTeamsWidget.WidgetBinding.ParentWidget.WidgetBinding.GlobalMatrix
	rootMatrix.T.w = 1
	self.FirstSlotWidget.WidgetBinding.GlobalMatrix.T.w = 1
	self.LastSlotWidget.WidgetBinding.GlobalMatrix.T.w = 1
	local invMatrix = _FFILocalFuncs[158](rootMatrix)
	self.FirstSlotPosition = invMatrix * self.FirstSlotWidget.WidgetBinding.GlobalMatrix.T
	self.LastSlotPosition = invMatrix * self.LastSlotWidget.WidgetBinding.GlobalMatrix.T
	self.TotalSlotsRange = self.LastSlotPosition.x - self.FirstSlotPosition.x
	rootMatrix.T.w = 0
	self.FirstSlotWidget.WidgetBinding.GlobalMatrix.T.w = 0
	self.LastSlotWidget.WidgetBinding.GlobalMatrix.T.w = 0
	self.IsActivated = false
	self.CyclingState = 0
	self.CycleCursor = nil
	local backgroundWidget = self.Widget.WidgetBinding.GetSubWidgetByLabel("Background")
	backgroundWidget.Color = self.TeamMedia.HUDColor * 0.7
	backgroundWidget.Color.w = 1
	local nameWidget = self.Widget.WidgetBinding.GetSubWidgetByLabel("TeamName")

	nameWidget.SetLocParams({
		Id = nameWidget.WidgetData.Text,
		Append = " " .. (self.TeamMedia.TeamName or "")
	})

	local targetBackgroundWidget = self.TargetWidget.WidgetBinding.GetSubWidgetByLabel("Background")
	targetBackgroundWidget.Color = self.TeamMedia.HUDColor * 0.85
	targetBackgroundWidget.Color.w = 1
	local shapeSize = backgroundWidget.WidgetBinding.GlobalMatrix * Vector4(backgroundWidget.ImageWidth, backgroundWidget.ImageHeight, 10)
	local shapeMatrix = backgroundWidget.WidgetBinding.GlobalMatrix:Clone()
	local thisScale = _FFILocalFuncs[119](this.Matrix)
	shapeSize = _FFILocalFuncs[211](shapeSize, thisScale)
	shapeMatrix.T = _FFILocalFuncs[211](shapeMatrix.T, thisScale)
	self.ShapeID = _CScript.S04680681243568705433678902349857039842(this.MotionID, shapeSize * 0.5, shapeMatrix)

	_CScript.S0627150913714383944436520234985703984251463252784819949573(self.ShapeID, false)
	_CScript.S0625046128640765897573080234985703984251463252784819949(self.ShapeID, false)

	function self.AddPlayerPanel(playerPanel)
		if playerPanel.TeamPanel == self then
			return
		end

		if playerPanel.TeamPanel then
			playerPanel.TeamPanel.RemovePlayerPanel(playerPanel)
		end

		table.insert(self.PlayerPanels, playerPanel)

		playerPanel.Widget.WidgetBinding.LocalIsVisible = true

		if not playerPanel.IsShown then
			playerPanel.Show("Slotting")

			playerPanel.TargetPosition = nil
		end

		if playerPanel == LocalPlayerPanel then
			self.Widget.WidgetTweener.Play("TeamSelected")
		end

		playerPanel.SetTeamPanel(self)
		self.CheckPlayersState()
		self.ProcessPlayerPanelsPosition(true)

		if self.MaxPlayers < #self.PlayerPanels then
			self.PlayCycle()
		end
	end

	function self.RemovePlayerPanel(playerPanel)
		for k, v in ipairs(self.PlayerPanels) do
			if v == playerPanel then
				table.remove(self.PlayerPanels, k)

				playerPanel.Widget.WidgetBinding.LocalIsVisible = false

				playerPanel.SetTeamPanel(nil)
				self.CheckPlayersState()
				self.ProcessPlayerPanelsPosition()

				if playerPanel == LocalPlayerPanel then
					self.Widget.WidgetTweener.Play("TeamUnselected")
				end

				break
			end
		end

		if #self.PlayerPanels <= self.MaxPlayers then
			self.StopCycle()
		end
	end

	function self.PlayCycle()
		if self.CyclingState ~= 0 then
			return
		end

		self.CyclingState = 1
		self.CycleCursor = 0
	end

	function self.StopCycle()
		if self.CyclingState == 0 then
			return
		end

		self.CyclingState = 0
		self.CycleCursor = nil

		self.ProcessPlayerPanelsPosition()
	end

	function self.UpdateCycle(dt)
		if self.CyclingState == 1 then
			self.CycleCursor = self.CycleCursor + dt / 1

			if self.CycleCursor >= 1 then
				self.CyclingState = 2
				self.CycleCursor = 0
			end
		elseif self.CyclingState == 2 then
			self.CycleCursor = self.CycleCursor + dt / 1

			if self.CycleCursor < 1 then
				self.ProcessPlayerPanelsPosition()
			else
				if #self.PlayerPanels > 1 then
					local playersPanels = {}

					table.insert(playersPanels, self.PlayerPanels[#self.PlayerPanels])

					for i = 1, #self.PlayerPanels - 1 do
						table.insert(playersPanels, self.PlayerPanels[i])
					end

					self.PlayerPanels = playersPanels
				end

				self.CyclingState = 1
				self.CycleCursor = 0

				self.ProcessPlayerPanelsPosition(true)
			end
		end
	end

	function self.ProcessPlayerPanelsPosition(zSort)
		local forwardOffset = 50
		local playerPanelsOffset = self.TotalSlotsRange / math.max(math.max(#self.PlayerPanels, self.MaxPlayers) - 1, 1)
		local zOffset = self.MaxPlayers < #self.PlayerPanels and forwardOffset / #self.PlayerPanels or 0

		for k, v in ipairs(self.PlayerPanels) do
			local cyclingOffset = 0

			if self.CyclingState == 2 then
				if k == #self.PlayerPanels then
					cyclingOffset = -(self.TotalSlotsRange + self.TotalSlotsRange / math.min(self.MaxPlayers - 1, 1)) + playerPanelsOffset
				else
					cyclingOffset = playerPanelsOffset
				end

				cyclingOffset = cyclingOffset * self.CycleCursor
			end

			local targetPosition = self.FirstSlotPosition:Clone()
			targetPosition.x = targetPosition.x + playerPanelsOffset * (k - 1) + cyclingOffset

			v.SetTargetTRS({
				Position = targetPosition + Vector4(0, 0, forwardOffset - (k - 1) * zOffset)
			})
		end

		if zSort and self.MaxPlayers < #self.PlayerPanels then
			for i = #self.PlayerPanels, 1, -1 do
				local playerPanel = self.PlayerPanels[i]
				local parentWidget = playerPanel.Widget.WidgetBinding.ParentWidget

				parentWidget.WidgetBinding.RemoveSubWidget(playerPanel.Widget, true)
				parentWidget.WidgetBinding.AddSubWidget(playerPanel.Widget)
				playerPanel.Widget.UpdateMatrix(parentWidget.WidgetBinding.GlobalMatrix, parentWidget.WidgetBinding.GlobalIsVisible, parentWidget.WidgetBinding.GlobalAlpha)
			end
		end
	end

	function self.CheckPlayersState()
		if #self.PlayerPanels < self.MaxPlayers then
			self.SetPlayersState(1)
		elseif self.MaxPlayers < #self.PlayerPanels then
			self.SetPlayersState(3)
		else
			self.SetPlayersState(2)
		end
	end

	function self.SetPlayersState(state)
		if state ~= self.PlayersState then
			if self.PlayersState == 3 then
				self.Widget.WidgetTweener.Stop("StateWarning")
			elseif self.PlayersState == 2 then
				self.PlayersStateWidget.SetColor(self.PlayersStateWidget.WidgetData.Color)
			end

			if state == 1 then
				self.PlayersStateWidget.SetText("LOBBY_NeedMorePlayers")
				self.Widget.WidgetTweener.Play("StateChanged")
			elseif state == 2 then
				self.PlayersStateWidget.SetText("LOBBY_TeamReady")
				self.Widget.WidgetTweener.Play("StateChanged")
				self.PlayersStateWidget.SetColor(Vector4(0, 1, 0, 1))
			elseif state == 3 then
				self.PlayersStateWidget.SetText("LOBBY_TooManyPlayers")
				self.Widget.WidgetTweener.Play("StateChanged", function ()
					self.Widget.WidgetTweener.Play("StateWarning")
				end)
			else
				self.PlayersStateWidget.SetText()
			end

			self.PlayersState = state
		end
	end

	function self.IsReady()
		return self.PlayersState == 2
	end

	function self.Activate()
		if self.IsActivated then
			return
		end

		_CScript.S0627150913714383944436520234985703984251463252784819949573(self.ShapeID, true)
		self.CheckPlayersState()
		self.TargetWidget.WidgetTweener.Play("Loop")

		self.IsActivated = true
	end

	function self.Deactivate()
		if not self.IsActivated then
			return
		end

		_CScript.S0627150913714383944436520234985703984251463252784819949573(self.ShapeID, false)
		self.CheckPlayersState()
		self.TargetWidget.WidgetTweener.Stop("Loop")

		self.IsActivated = false
	end

	function self.Update(dt)
		if not self.IsActivated then
			return
		end

		self.UpdateCycle(dt)
	end

	return self
end

function NewPlayerPanel(playersTeamsWidget, playerID)
	local self = {}
	local playersWidget = playersTeamsWidget.WidgetBinding.GetSubWidgetByLabel("Players")
	self.PlayerID = playerID
	self.Widget = playersWidget.WidgetBinding.AddSubWidgetData(WID_MapsCarousel.PlayerPanelWidgetData, nil, false)
	self.Widget.WidgetBinding.Label = self.Widget.WidgetBinding.Label .. playerID
	self.ContentWidget = self.Widget.WidgetBinding.GetSubWidgetByLabel("Content")
	self.PlayerWidget = self.ContentWidget.WidgetBinding.GetSubWidgetByLabel("Player")

	self.PlayerWidget.SetTextureName("W:" .. PlayerScreenTextureSize.x .. " H:" .. PlayerScreenTextureSize.y .. " B:4 T:0 Z:0 S:0 M:1 C:00000000 [CarouselPlayerPanel" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. playerID .. "] VOID")

	self.BorderWidget = self.ContentWidget.WidgetBinding.GetSubWidgetByLabel("Border")
	self.BorderWidget.WidgetBinding.LocalIsVisible = false
	self.TeamPanel = nil
	self.TargetPosition = nil
	self.IsReady = nil
	self.IsShown = nil
	self.PlayerTeamID = nil
	self.PlayerMeshID = nil

	function self.SetTargetTRS(trs, instant)
		local position = trs.Position or Vector4()
		position.w = 0

		if not self.TargetPosition or instant then
			self.Widget.WidgetBinding.LocalMatrix.T = position
		end

		self.TargetPosition = position
	end

	function self.SetTeamPanel(teamPanel)
		if self.TeamPanel ~= teamPanel then
			self.TeamPanel = teamPanel
			self.IsScreenTextureDirty = true
		end
	end

	function self.SetTeamID(teamID)
		if teamID ~= self.PlayerTeamID then
			self.PlayerTeamID = teamID
			self.PlayerTeamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByTeam", teamID)

			if self.PlayerMeshParam and self.PlayerTeamMedia then
				local texturePath = "./DATA/ASSETS MODE SPECTATOR/3D/" .. self.PlayerMeshParam.Name .. "_" .. self.PlayerTeamMedia.TeamName .. "_L.png"
				self.CharacterTextureMediaIndex = _CScript.S04260337395015127791801002349857(texturePath)
				self.IsScreenTextureDirty = true
			end
		end
	end

	function self.SetMeshID(meshID)
		if meshID ~= self.PlayerMeshID then
			self.PlayerMeshID = meshID
			self.PlayerMeshParam = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", meshID)

			if self.PlayerMeshParam then
				local texturePath = nil

				if self.PlayerTeamMedia then
					texturePath = "./DATA/ASSETS MODE SPECTATOR/3D/" .. self.PlayerMeshParam.Name .. "_" .. self.PlayerTeamMedia.TeamName .. "_L.png"
				else
					texturePath = "./DATA/ASSETS MODE SPECTATOR/3D/" .. self.PlayerMeshParam.Name .. "_Grey_L.png"
				end

				for _, v in ipairs({
					"Blue",
					"Red",
					"Green",
					"Yellow"
				}) do
					_CScript.S04260337395015127791801002349857("./DATA/ASSETS MODE SPECTATOR/3D/" .. self.PlayerMeshParam.Name .. "_" .. v .. "_L.png")
				end

				self.CharacterTextureMediaIndex = _CScript.S04260337395015127791801002349857(texturePath)
				self.IsScreenTextureDirty = true
			end
		end
	end

	function self.SetIsVisible(isVisible)
		self.Widget.WidgetBinding.LocalIsVisible = isVisible
	end

	function self.SetIsOpaque(isOpaque)
		self.Widget.WidgetTweener.Resume("Opaque", not isOpaque)
	end

	function self.Show(anim)
		if self.IsShown then
			return
		end

		self.SetIsVisible(true)
		self.Widget.WidgetTweener.Stop("Hide")
		self.Widget.WidgetTweener.Play("Show" .. (anim or ""))

		self.IsShown = true
	end

	function self.Hide()
		if not self.IsShown then
			return
		end

		self.Widget.WidgetTweener.Stop("Show")
		self.Widget.WidgetTweener.Play("Hide", function ()
			self.SetIsVisible(false)
		end)

		self.IsShown = false
	end

	function self.UpdateMeshID()
		local playerInfo = _EngineFuncs[357](MAN_PLAYER_INFO, "GetValidPlayer", self.PlayerID)

		if playerInfo and playerInfo.lua then
			local playerMeshID = _EngineFuncs[357](playerInfo.lua, "this", "CharacterTeamMediaMeshID")

			if playerMeshID then
				self.SetMeshID(playerMeshID)
			end
		end
	end

	function self.Update(dt)
		if self.IsPlayerConnected then
			if not self.PlayerCardMediaIndex then
				self.PlayerCardMediaIndex = _EngineFuncs[357](MAN_CARD, "GetCardTexture", self.PlayerID)

				if self.PlayerCardMediaIndex then
					self.IsScreenTextureDirty = true
				end
			end

			if self.IsPlayerReady and not self.CharacterTextureMediaIndex then
				self.UpdateMeshID()
			end
		end

		if self.TargetPosition and (self.Widget.WidgetBinding.LocalMatrix.T - self.TargetPosition):SqrNorm() ~= 0 then
			self.Widget.WidgetBinding.LocalMatrix.T = DampIIR(self.Widget.WidgetBinding.LocalMatrix.T, self.TargetPosition, 0.05, dt)

			if (self.Widget.WidgetBinding.LocalMatrix.T - self.TargetPosition):SqrNorm() < 0.1 then
				self.Widget.WidgetBinding.LocalMatrix.T = self.TargetPosition
			end
		end
	end

	function self.Draw()
		if self.IsScreenTextureDirty and self.PlayerWidget.TextureMediaIndex and (not self.IsPlayerReady or not self.CharacterTextureMediaIndex or not not _CScript.S0427097092706268675145110234985703984251(self.CharacterTextureMediaIndex)) then
			if _CScript.S0422116440983058901552820234985703984251463252() then
				self.IsScreenTextureDirty = nil
			end

			DLogOut("Player", self.PlayerID)

			local backupFont = _CScript.S017905355350214736570639023498570398425146()

			_FFILocalFuncs[178](self.PlayerWidget.TextureMediaIndex)
			_FFILocalFuncs[200](true, true, _FFILocalFuncs[203]() * 0.35)
			_FFILocalFuncs[195]()
			_CScript.S020404203148888902198902023498570398425146325()

			if self.IsPlayerReady ~= nil then
				_FFILocalFuncs[16](ScreenReadyFontMediaIndex)
				_CScript.S018708812555776940187910023498570398(0.9, 0.9)

				local readyCenter = Vector4(0.5, 0.21)
				local coords = CoordToPlayerPanelScreen(readyCenter, true)

				if self.IsPlayerReady then
					if ReadyTextureMediaIndex then
						local center = Vector4(0.5, 0.5)
						local halfSize = Vector4(1, 1) * 0.5
						local color = self.PlayerTeamMedia and self.PlayerTeamMedia.HUDColor or Vector4(1, 1, 1, 1)

						_CScript.S089301670716120038480552023498570398(0, color)
						_CScript.S0891183274272391766701500234985703984(0, ReadyTextureMediaIndex)
						_CScript.S01181055763692645060762502349857(CoordToPlayerPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), ImageShader)
					end

					if self.CharacterTextureMediaIndex then
						local textureSize = _CScript.S043300792042873622743434023498570(self.CharacterTextureMediaIndex)
						local center = Vector4(0.65, 0.4)
						local textureRatioXByY = textureSize.x / textureSize.y

						if self.PlayerMeshParam and self.PlayerMeshParam.CharacterTextureReferentialOffset then
							center.y = center.y + self.PlayerMeshParam.CharacterTextureReferentialOffset.y
							center.x = center.x + self.PlayerMeshParam.CharacterTextureReferentialOffset.x * textureRatioXByY
						end

						local halfSize = Vector4(textureRatioXByY, 1) * 0.5
						local color = Vector4(1, 1, 1, 1)

						_CScript.S089301670716120038480552023498570398(0, color)
						_CScript.S0891183274272391766701500234985703984(0, self.CharacterTextureMediaIndex)
						_CScript.S01181055763692645060762502349857(CoordToPlayerPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), ImageShader)
					end

					if TitleTextureMediaIndex then
						local center = readyCenter
						local halfSize = Vector4(1, 0.15) * PlayerScreenTextureSize.x / PlayerScreenTextureSize.y * 0.5
						local color = Vector4(0, 0, 0, 1) * 1

						_CScript.S089301670716120038480552023498570398(0, color)
						_CScript.S0891183274272391766701500234985703984(0, TitleTextureMediaIndex)
						_CScript.S01181055763692645060762502349857(CoordToPlayerPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), ImageShader)
					end

					if self.PlayerTeamMedia and (IsInTeamSelection or IsInPlayersTeamsLocked) then
						_CScript.S018708812555776940187910023498570398(1.05, 1.05)

						local textCoords = CoordToPlayerPanelScreen(readyCenter + Vector4(0, 0.007), true)

						_FFILocalFuncs[188](textCoords, self.PlayerTeamMedia.HUDColor, LOC(self.PlayerTeamMedia.TeamName), FontShader)
					else
						_FFILocalFuncs[188](coords, Vector4(0, 1, 0, 1), ReadyText, FontShader)
					end
				else
					if NotReadyTextureMediaIndex then
						local center = Vector4(0.5, 0.5)
						local halfSize = Vector4(NotReadyTextureSize.x / NotReadyTextureSize.y, 1) * 0.5

						_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
						_CScript.S0891183274272391766701500234985703984(0, NotReadyTextureMediaIndex)
						_CScript.S01181055763692645060762502349857(CoordToPlayerPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), ImageShader)
					end

					_FFILocalFuncs[188](coords, Vector4(1, 0, 0, 1), NotReadyText, FontShader)
				end
			end

			if self.PlayerCardMediaIndex then
				local center = Vector4(0.5, 0.1)
				local halfSize = Vector4(1, 0.25) * PlayerScreenTextureSize.x / PlayerScreenTextureSize.y * 0.5

				if self.IsPlayerReady then
					_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
				else
					_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1) * 0.7)
				end

				_CScript.S0891183274272391766701500234985703984(0, self.PlayerCardMediaIndex)
				_CScript.S01181055763692645060762502349857(CoordToPlayerPanelScreen(Vector4(center.x - halfSize.x, center.y - halfSize.y, center.x + halfSize.x, center.y + halfSize.y), true), ImageShader)
			end

			_CScript.S02071769971596940578820602349857039842514()
			_FFILocalFuncs[178]()
			_CScript.S018708812555776940187910023498570398(1, 1)
			_FFILocalFuncs[16](backupFont)
		end
	end

	return self
end

function InitPlayersTeamsPanel(parentWidget, maxPlayers)
	PlayersTeamsWidget = WIDGET_FactoryWidget(WID_MapsCarousel.PlayersTeamsWidgetData)
	TeamsWidget = PlayersTeamsWidget.WidgetBinding.GetSubWidgetByLabel("Teams")
	TeamsWidget.WidgetBinding.LocalIsVisible = false
	PlayersWidget = PlayersTeamsWidget.WidgetBinding.GetSubWidgetByLabel("Players")

	for i = 1, maxPlayers do
		table.insert(PlayerPanels, NewPlayerPanel(PlayersTeamsWidget, i - 1))
	end

	for _, v in ipairs(WID_MapsCarousel.PlayerPanelWidgetData.SubWidgets) do
		if v.Label == "Content" then
			for _, w in ipairs(v.SubWidgets) do
				if w.Label == "Player" then
					PlayerPanelSize = Vector2(w.ImageWidth, w.ImageHeight)

					break
				end
			end

			break
		end
	end

	parentWidget.WidgetBinding.AddSubWidget(PlayersTeamsWidget)

	ReadyText = LOC("LOBBY_Ready")
	NotReadyText = LOC("LOBBY_NotReady")
end

function ShowPlayersReadyOrNot()
	if IsInReadyOrNot then
		return
	end

	PlayersTeamsWidget.WidgetTweener.Resume("ReadyOrNot")

	for _, v in ipairs(PlayerPanels) do
		if v.IsPlayerConnected then
			v.Show()
		end
	end

	IsInReadyOrNot = true
end

function HidePlayersReadyOrNot()
	if not IsInReadyOrNot then
		return
	end

	PlayersTeamsWidget.WidgetTweener.Resume("ReadyOrNot", true)

	for _, v in ipairs(PlayerPanels) do
		v.Hide()
	end

	IsInReadyOrNot = nil
end

function ShowTeamSelection()
	if TeamsWidget then
		TeamsWidget.WidgetBinding.LocalIsVisible = true
	end

	if ConnectedPlayersCount > 4 then
		local teamsWidget = TeamsWidget.WidgetBinding.AddSubWidgetData(WID_MapsCarousel.Teams3PlayersWidgetData)

		PlayersTeamsWidget.WidgetBinding.UpdateGlobalMatrix(nil, nil, nil, true)
		table.insert(TeamPanels, NewTeamPanel(teamsWidget, "Team1", 0, 3))
		table.insert(TeamPanels, NewTeamPanel(teamsWidget, "Team2", 1, 3))
	else
		local teamsWidget = TeamsWidget.WidgetBinding.AddSubWidgetData(WID_MapsCarousel.Teams2PlayersWidgetData)

		PlayersTeamsWidget.WidgetBinding.UpdateGlobalMatrix(nil, nil, nil, true)
		table.insert(TeamPanels, NewTeamPanel(teamsWidget, "Team1", 0, 2))
		table.insert(TeamPanels, NewTeamPanel(teamsWidget, "Team2", 1, 2))
	end

	PlayersTeamsWidget.WidgetTweener.Resume("TeamSelection")

	IsInTeamSelection = true

	for _, v in ipairs(PlayerPanels) do
		v.Widget.WidgetBinding.LocalIsVisible = false

		v.SetIsOpaque(true)

		if v.IsPlayerConnected and v.PlayerTeamID then
			for _, w in ipairs(TeamPanels) do
				if v.PlayerTeamID == w.TeamID then
					w.AddPlayerPanel(v)

					break
				end
			end
		end
	end

	for _, v in ipairs(TeamPanels) do
		v.Activate()
	end
end

function LockPlayersTeams()
	PlayersTeamsWidget.WidgetTweener.Play("Lock")

	if IsInTeamSelection then
		for _, v in ipairs(TeamPanels) do
			v.Deactivate()
		end

		PlayersTeamsWidget.WidgetTweener.Resume("TeamSelection", true)

		for _, v in ipairs(PlayerPanels) do
			v.SetIsOpaque(false)

			if v.IsPlayerConnected then
				v.Show("NoAnim")
				v.Widget.WidgetTweener.Play("LockFromTeamSelection")
			end
		end

		ProcessPlayerPanelsPosition()
	else
		for _, v in ipairs(PlayerPanels) do
			if v.IsPlayerConnected then
				v.Show("NoAnim")
				v.Widget.WidgetTweener.Play("LockFromHidden")

				v.IsScreenTextureDirty = true
			end
		end

		ProcessPlayerPanelsPosition(true)
	end

	IsInTeamSelection = nil
	IsInPlayersTeamsLocked = true
end

function HideTeamSelectionOrLockPlayers()
	if IsInTeamSelection or IsInPlayersTeamsLocked then
		for _, v in ipairs(TeamPanels) do
			v.Deactivate()
		end

		PlayersTeamsWidget.WidgetTweener.Resume("TeamSelection", true)

		for _, v in ipairs(PlayerPanels) do
			v.Hide()
		end

		IsInTeamSelection = nil
		IsInPlayersTeamsLocked = nil

		ProcessPlayerPanelsPosition()
	end
end

function HidePlayersTeams()
	HidePlayersReadyOrNot()
	HideTeamSelectionOrLockPlayers()
end

function UpdatePlayersTeams(dt)
	if LobbyManagerLua then
		local readyPlayersByPlayerID = _EngineFuncs[357](LobbyManagerLua, "GetPlayerReady") or {}

		for k, v in pairs(ConnectedPlayers) do
			if readyPlayersByPlayerID[k] then
				OnPlayerReady(k)
			else
				OnPlayerNotReady(k)
			end
		end
	end

	for _, v in ipairs(TeamPanels) do
		v.Update(dt)
	end

	for _, v in ipairs(PlayerPanels) do
		v.Update(dt)
	end

	if IsInTeamSelection then
		SetIsSequenceDone(AreTeamsReady())
	end
end

function DrawPlayersTeams()
	for _, v in ipairs(PlayerPanels) do
		v.Draw()
	end
end

function OnLanguageChangePlayersTeams()
	for _, panel in ipairs(PlayerPanels) do
		panel.IsScreenTextureDirty = true
	end

	ReadyText = LOC("LOBBY_Ready")
	NotReadyText = LOC("LOBBY_NotReady")
end

function OnDamagePlayersTeams(damageInfos, isNet)
	if damageInfos.CurrentMotionShape and damageInfos.Owner and IsInTeamSelection then
		local shapeID = _CScript.S0548105686626940524776540234985703984(this.MotionID, damageInfos.CurrentMotionShape)

		for _, v in ipairs(TeamPanels) do
			if shapeID == v.ShapeID then
				if _CScript.S06640856874094908125333102349857039842(this.NetID) then
					local isAlreadyInThisTeam = false

					for _, w in ipairs(v.PlayerPanels) do
						if w.PlayerID == damageInfos.Owner then
							isAlreadyInThisTeam = true

							break
						end
					end

					if not isAlreadyInThisTeam then
						_EngineFuncs[155](_EngineFuncs[352](MAN_PLAYER_INFO, 2), nil, "SetPlayerTeam", damageInfos.Owner, v.TeamID)

						NetProxy.LastRequestedTeamChangedTimestamp = _CScript.S06610442268839753174928102349857039842()
					end
				end

				if PID_IsRealLocalPlayer(damageInfos.Owner) then
					v.Widget.WidgetTweener.Play("Hit")
				end

				break
			end
		end
	end
end

function OnPlayerChangedTeam(playerID, previousTeamID, newTeamID)
	PlayerChangedTeamTimestamp = _CScript.S06610442268839753174928102349857039842()

	for _, v in ipairs(PlayerPanels) do
		if playerID == v.PlayerID then
			v.SetTeamID(newTeamID)

			if IsInTeamSelection then
				for _, w in ipairs(TeamPanels) do
					if newTeamID == w.TeamID then
						w.AddPlayerPanel(v)

						break
					end
				end
			end

			break
		end
	end
end

function AreTeamsReady()
	if NetProxy.LastRequestedTeamChangedTimestamp and _CScript.S06610442268839753174928102349857039842() - NetProxy.LastRequestedTeamChangedTimestamp < 750 then
		return false
	end

	for _, v in ipairs(PlayerPanels) do
		if v.IsPlayerConnected and not v.IsBot and not v.TeamPanel then
			return false
		end
	end

	for _, v in ipairs(TeamPanels) do
		if v.PlayersState == 3 then
			return false
		end
	end

	return true
end

function OnReceiveDataPlayersTeams(ObjectID, SentTime)
	return
end

function OnSendDataPlayersTeams()
	return
end

function ProcessPlayerPanelsPosition(instantPosition)
	local orderedByTeams = true
	local localPlayerPanel = LocalPlayerPanel
	local orderedPanels = {}

	for _, v in ipairs(PlayerPanels) do
		if v.IsPlayerConnected then
			table.insert(orderedPanels, v)
		else
			v.SetTargetTRS({}, true)
		end
	end

	local localPlayerTeamID = localPlayerPanel and localPlayerPanel.PlayerTeamID or nil

	table.sort(orderedPanels, function (a, b)
		if a == localPlayerPanel then
			return true
		end

		if orderedByTeams and a.PlayerTeamID ~= b.PlayerTeamID and b ~= localPlayerPanel then
			if localPlayerTeamID then
				if a.PlayerTeamID == localPlayerTeamID then
					return true
				end

				if a.PlayerTeamID < b.PlayerTeamID and b.PlayerTeamID ~= localPlayerTeamID then
					return true
				end
			elseif a.PlayerTeamID < b.PlayerTeamID then
				return true
			end
		end

		return false
	end)

	for k, v in ipairs(orderedPanels) do
		v.SetTargetTRS(ComputePlayerPanelLocalPosition(k, #orderedPanels), instantPosition)
	end
end

function ComputePlayerPanelLocalPosition(panelIndex, panelsCount)
	if panelsCount <= 0 then
		return Vector4()
	end

	local panelsOffset = 5
	local center = 0
	local panelSize = PlayerPanelSize.x
	local left = center - (panelsOffset * math.max(0, panelsCount - 1) + panelSize * panelsCount) * 0.5 + panelSize * 0.5
	local offsetedLeft = left + (panelSize + panelsOffset) * (panelIndex - 1)

	return {
		Position = Vector4(offsetedLeft)
	}
end

function CoordToPlayerPanelScreen(vector, isSquareBasedOnHeight)
	local vectorRet = vector:Clone()

	if isSquareBasedOnHeight then
		vectorRet.x = vector.x * PlayerScreenTextureSize.y + (PlayerScreenTextureSize.x - PlayerScreenTextureSize.y) * 0.5
		vectorRet.y = vector.y * PlayerScreenTextureSize.y
		vectorRet.z = vector.z * PlayerScreenTextureSize.y + (PlayerScreenTextureSize.x - PlayerScreenTextureSize.y) * 0.5
		vectorRet.w = vector.w * PlayerScreenTextureSize.y
	else
		vectorRet.x = vector.x * PlayerScreenTextureSize.x
		vectorRet.y = vector.y * PlayerScreenTextureSize.y
		vectorRet.z = vector.z * PlayerScreenTextureSize.x
		vectorRet.w = vector.w * PlayerScreenTextureSize.y
	end

	return vectorRet
end

function GetConnectedPlayersCount()
	return ConnectedPlayersCount
end

function OnPlayerConnect(playerID)
	if not ConnectedPlayers[playerID] then
		ConnectedPlayers[playerID] = {
			IsReady = false
		}
		ConnectedPlayersCount = ConnectedPlayersCount + 1
		local playerPanel = nil

		for _, v in ipairs(PlayerPanels) do
			if v.PlayerID == playerID then
				playerPanel = v

				break
			end
		end

		if playerPanel then
			playerPanel.PlayerCardMediaIndex = _EngineFuncs[357](MAN_CARD, "GetCardTexture", playerID)
			playerPanel.IsPlayerConnected = true
			playerPanel.IsPlayerReady = false
			playerPanel.IsScreenTextureDirty = true

			playerPanel.SetTeamID(_EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayerTeam", playerID))

			playerPanel.IsBot = _EngineFuncs[357](MAN_PLAYER_SLOT, "IsBot", playerID)

			if PID_IsRealLocalPlayer(playerID) then
				LocalPlayerPanel = playerPanel
			end

			if IsInReadyOrNot or IsInPlayersTeamsLocked then
				playerPanel.Show()
			end

			if not IsInTeamSelection then
				ProcessPlayerPanelsPosition()
			end
		end

		if PlayersTeamsWidget then
			PlayersTeamsWidget.WidgetTweener.Resume("More4Players", ConnectedPlayersCount <= 4)
		end

		IsReadyPanelTextureDirty = true
	end
end

function OnPlayerDisconnect(playerID)
	if ConnectedPlayers[playerID] then
		ConnectedPlayers[playerID] = nil
		ConnectedPlayersCount = ConnectedPlayersCount - 1
		local playerPanel = nil

		for _, v in ipairs(PlayerPanels) do
			if v.PlayerID == playerID then
				playerPanel = v

				break
			end
		end

		if playerPanel then
			if playerPanel.IsPlayerReady then
				ReadyPlayersCount = ReadyPlayersCount - 1
			end

			playerPanel.PlayerCardMediaIndex = nil
			playerPanel.IsPlayerConnected = nil
			playerPanel.IsPlayerReady = nil
			playerPanel.PlayerMeshParam = nil
			playerPanel.PlayerTeamMedia = nil
			playerPanel.PlayerTeamID = nil
			playerPanel.PlayerMeshID = nil
			playerPanel.CharacterTextureMediaIndex = nil
			playerPanel.IsScreenTextureDirty = true
			playerPanel.IsBot = nil

			if LocalPlayerPanel == playerPanel then
				LocalPlayerPanel = nil
			end

			playerPanel.Hide()

			if not IsInTeamSelection then
				ProcessPlayerPanelsPosition()
			end

			if playerPanel.TeamPanel then
				playerPanel.TeamPanel.RemovePlayerPanel(playerPanel)
			end
		end

		if PlayersTeamsWidget then
			PlayersTeamsWidget.WidgetTweener.Resume("More4Players", ConnectedPlayersCount <= 4)
		end

		IsReadyPanelTextureDirty = true
	end
end

function OnPlayerReady(playerID)
	local connectedPlayer = ConnectedPlayers[playerID]

	if connectedPlayer and not connectedPlayer.IsReady then
		connectedPlayer.IsReady = true
		local playerPanel = nil

		for _, v in ipairs(PlayerPanels) do
			if v.PlayerID == playerID then
				playerPanel = v

				break
			end
		end

		if playerPanel then
			ReadyPlayersCount = ReadyPlayersCount + 1
			playerPanel.IsPlayerReady = true

			playerPanel.UpdateMeshID()

			playerPanel.IsScreenTextureDirty = true

			playerPanel.Widget.WidgetTweener.Play("Ready")

			playerPanel.BorderWidget.WidgetBinding.LocalIsVisible = true
		end
	end
end

function OnPlayerNotReady(playerID)
	local connectedPlayer = ConnectedPlayers[playerID]

	if connectedPlayer and connectedPlayer.IsReady then
		connectedPlayer.IsReady = false
		local playerPanel = nil

		for _, v in ipairs(PlayerPanels) do
			if v.PlayerID == playerID then
				playerPanel = v

				break
			end
		end

		if playerPanel then
			ReadyPlayersCount = ReadyPlayersCount - 1
			playerPanel.IsPlayerReady = false
			playerPanel.IsScreenTextureDirty = true

			playerPanel.Widget.WidgetTweener.Play("NotReady")

			playerPanel.BorderWidget.WidgetBinding.LocalIsVisible = false
		end
	end
end
