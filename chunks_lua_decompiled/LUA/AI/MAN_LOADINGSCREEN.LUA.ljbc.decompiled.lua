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
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_TEAM_MEDIA.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")
dofile(".\\LUA\\AI\\LIB_PLUG_HANDLER.LUA")

MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
MAN_FADE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FADE.LUA")
LoadingScreen = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\LOADING_SCREEN.LUA")
MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
MAN_CARD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_CARD.LUA")
MAN_VOIP = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VOIP.LUA")
LuaDialogBox = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX.LUA")

function IsReadyAI()
	return TimeToHide <= _CScript.S09231836102136961342571202349857039() or Interrupted
end

local function LogOutD(...)
	_EngineFuncs[347]("##C388[MAN_LS]##C999 ", ...)
end

ShaderAppear = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	float w0,h0,e0;
	tx0.GetDimensions(w0,h0,e0);
	float w,h,e;
	tx1.GetDimensions(w,h,e);
	float2 coord = TexCoord.xy * float2(w0,h0) / float2(w,h);
//	float4 CM = FETCH_B(tx1,TexCoord*vector4.b);
	float4 CM = FETCH_B(tx1,coord);
//	RETURN(CM);
	if (CM.r > vector4.r) discard;
	RETURN(pow(C.xyzw, vector4.g));
]])
ShaderAppear2 = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	float4 CM = FETCH_B(tx1,TexCoord*vector4.b);
	if (CM.r > vector4.r) discard;

	// Border fade
	if (vector5.y>0)
	{
		float2 r = saturate((1 - abs(TexCoord.xy - 0.5) * 2.0f) * vector5.y);
		C.w *= r.x * r.y;
	}

	RETURN(pow(C.xyzw, vector4.g));
]])

function PreloadAI()
	AllCrv = MEDIA_Preload("./DATA/CURVES/LOADINGSCREEN.crv")
	AppTexture = MEDIA_Preload("./DATA/ASSETS MODE SPECTATOR/Cartouche_Perso/Mask_Blend_Char.png")
	Background = MEDIA_Preload("./DATA/ASSETS MODE SPECTATOR/Cartouche_Perso/Cartouche_Versus_Base.png")
	MapImageMask = MEDIA_Preload("./DATA/Assets/TextureBank/ScreenMenu/SCREENS MENU/mask_alpha.png")
	local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
	GameModeFont2 = MEDIA_Preload(Font_ToString(FONTS.TheCrew_150_Bold_Alternatif))

	if _CScript.S0012161490807920329185850234985703984251463("build") then
		local colors = dofile(".\\DATA\\DATABASES\\DB_TeamColors.lua").DbElements
		local meshes = dofile(".\\DATA\\DATABASES\\DB_CharacterMeshes.lua").DbElements
		local characterImage = {}

		for m, mesh in pairs(meshes) do
			for c, color in pairs(colors) do
				table.insert(characterImage, _CScript.S04260337395015127791801002349857("./DATA/ASSETS MODE SPECTATOR/3D/" .. mesh.Name .. "_" .. color.TeamName .. "_L.png"))
				table.insert(characterImage, _CScript.S04260337395015127791801002349857("./DATA/ASSETS MODE SPECTATOR/3D/" .. mesh.Name .. "_" .. color.TeamName .. "_R.png"))
			end
		end
	end
end

function InitAI()
	this = {
		World = WORLDIA
	}
	TimeWhileLoading = 0
	Loading = true
	IsPhilLoadingScreenActive = true
	TimeToHide = 0
	TimeStartLoad = _CScript.S09231836102136961342571202349857039()
	SmoothStopCrvIndex = _CScript.S0051030082172959935313410234985703(AllCrv, "SMOOTH_STOP")
	ReboundCrvIndex = _CScript.S0051030082172959935313410234985703(AllCrv, "REBOUND")
	RetimeCrvIndex = SmoothStopCrvIndex
	HP_Picto = {}

	for i = 0, 5 do
		HP_Picto[i] = 0
	end

	this.SndID = _CScript.S089407029592557573503077023498570398("MAN_LoadingScreen")

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](160, "UpdateAI")
	_EngineFuncs[377](202, "OnLocalPlayeSpawned")
	_EngineFuncs[377](201, "OnLoadedWorld")
	_EngineFuncs[377](270, "CarousselAskLaunchMap")
	_EngineFuncs[377](296, "RewardRoomAskBackToLobby")
end

function OnLocalPlayeSpawned()
	Loading = false
end

function OnLoadWorld(parameters, worldName, sessionId)
	Loading = true

	if TeamScreen then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_VersusMatch_NameAppear")
	else
		MuteVOIP(true)
	end

	AnimAllowed = true
	TimeStartLoad = _CScript.S09231836102136961342571202349857039()
end

function OnLoadedWorld(sessionId, worldFriendlyName)
	if _EngineFuncs[352](WORLDIA, 28) or _CScript.S06701413753424859944311602349857039() then
		Loading = false
	end

	MuteVOIP(false)
	TRACK_SendTag("loading.done", {
		duration = (_CScript.S09231836102136961342571202349857039() - TimeStartLoad) / 1000,
		world = worldFriendlyName
	})
end

function MuteVOIP(mute)
	return
end

function GetPlayerImages(playerID, team)
	playerID = playerID or PID_GetRealLocalPlayerID()

	if not playerID then
		LogOutD("No player ID")

		return
	end

	team = team or GetPlayerTeam(playerID)
	TeamMediaColors = TeamMediaColors or _EngineFuncs[357](MAN_PLAYER_INFO, "TeamMediaColors")
	local playerInfo = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayer", playerID)

	if not playerInfo then
		LogOutD("No player info", playerID)

		return
	end

	local playerLua = playerInfo.lua

	if not playerLua then
		LogOutD("No player lua", playerID, playerInfo)

		return
	end

	local meshID = _EngineFuncs[357](playerLua, "this", "CharacterTeamMediaMeshID")
	local teamMedia = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", meshID)

	if not teamMedia then
		LogOutD("No team media", playerID, playerInfo, meshID)

		return
	end

	local nameMesh = teamMedia.Name

	return "./DATA/ASSETS MODE SPECTATOR/3D/" .. nameMesh .. "_" .. TeamMediaColors[team].TeamName .. "_L.png", "./DATA/ASSETS MODE SPECTATOR/3D/" .. nameMesh .. "_" .. TeamMediaColors[team].TeamName .. "_R.png"
end

function OnFadeToBlackTeamFinished()
	LogOutD("Finished Team !")

	TimeToHide = _CScript.S09231836102136961342571202349857039() + 5000
	TeamScreen = true
end

function OnFadeToBlackScoreFinished()
	LogOutD("Finished Score !")

	TimeToHide = _CScript.S09231836102136961342571202349857039() + 3000
	ScoreScreen = true
end

function RewardRoomAskBackToLobby()
	return
end

function CarousselAskLaunchMap(gameMode, mapName, mapTexture)
	LogOutD("CarousselAskLaunchMap", gameMode, mapName, mapTexture, Loading)

	if not Loading then
		Loading = true
		GameModeSoundPlayed = false
		MapSoundPlayed = false
		Interrupted = false

		LogOutD("FadeToOnFadeToBlackFinished")
		_EngineFuncs[356](MAN_FADE, "FadeTo", 1, 250, "MAN_LOADING", "OnFadeToBlackTeamFinished", _CScript.S03770792633994897650922102349857039842514())

		ToBlack = true

		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_VersusMatch_MapAppear")

		local player = _EngineFuncs[352](WORLDIA, 44)

		if player then
			_EngineFuncs[356](player, "SetBind", true, "MAN_LoadingScreen")
		end

		MapTexture = _CScript.S04260337395015127791801002349857(mapTexture)
		Teams = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeams")
		AnimAllowed = false
		GameMode = gameMode or GameMode
		MapName = mapName and LOC(mapName) or "[LD] Missing NameLocId in this world"
		MapNameBeforeLoc = mapName
		MapNameBeforeLoc = string.gsub(MapNameBeforeLoc, "WORLDNAME", "")
		TeamMediaColors = _EngineFuncs[357](MAN_PLAYER_INFO, "TeamMediaColors")
		TimeToHide = _CScript.S09231836102136961342571202349857039() + 5000
		CardTexture = _EngineFuncs[357](MAN_CARD, "CardTexture")
		CharacterImage = {}

		for t, team in pairs(Teams) do
			for p, connected in pairs(team) do
				if connected then
					local fbx = GetPlayerFbx(p, t)
					local l, r = GetPlayerImages(p, t)

					LogOutD("player", p, connected, l, r, fbx)

					if l and r then
						CharacterImage[p] = {
							L = _CScript.S04260337395015127791801002349857(l),
							R = _CScript.S04260337395015127791801002349857(r),
							FBX = fbx
						}
					else
						team[p] = false
					end
				end
			end
		end

		CreateDialogTeam()
	end
end

function CreateDialogTeam()
	MatTransDialog = Matrix()
	MatTransDialog.T = Vector4(0, 0, -300, 1)
	local localPlayerId = PID_GetRealLocalPlayerID()
	local team_order = {}
	local nbTeam = 0

	for t, team in pairs(Teams) do
		nbTeam = nbTeam + 1

		if team[localPlayerId] then
			MyTeam = t

			table.insert(team_order, 1, t)
		else
			table.insert(team_order, t)
		end
	end

	local team_vs = {
		Scale = 0.75,
		Text = "",
		Class = "TypeText",
		EffectMatrix = _FFILocalFuncs[151](Vector4(0, 0, 50)),
		ExtendBorder = Vector4(-5, -5, 0, 0)
	}
	Params = {}

	if nbTeam <= 2 then
		Params.TeamsGroup = "TypeGroup_H"
		Params.TeamsScaleBG = Vector2(0.1, 0.1)
		Params.StartTeamVec = Vector4(-400, 0, 0, 0)
		team_vs.Image = VsV
	else
		Params.TeamsGroup = "TypeGroup_H"
		Params.TeamsScaleBG = Vector2(0.1, 0.1)
		Params.StartTeamVec = Vector4(-400, 0, 0, 0)
		team_vs.Image = VsH
	end

	side_panel = {
		{
			Class = "TypeGroup_V",
			SubContents = {}
		},
		{
			Class = "TypeGroup_V",
			SubContents = {}
		}
	}
	teams_content = {}
	All_Players = {}
	NbLine = 0
	local timeOffset = 0.35

	for team_order_key, team_ordered in pairs(team_order) do
		local t = team_ordered
		local team = Teams[t]
		local side = (team_order_key + 1) % 2
		local players = {}
		local rankInTeam = 0

		for p, connected in pairs(team) do
			if connected then
				local timeToAddForNextPlayer = 0
				local masterColor = Vector4(1, 1, 1, 0)
				local threshPowScale = Vector4(0, 1, 1, 0)
				local playerCard = {
					Class = "TypeGroup",
					SubContents = {
						{
							Scale = 0.12,
							Class = "TypeImage",
							BorderFade = 30,
							Image = CardTexture[p],
							Color = masterColor,
							Shader = ShaderAppear2,
							ShaderArgs = {
								Tex1 = AppTexture,
								Vec4 = threshPowScale
							},
							EffectMatrix = _FFILocalFuncs[151](Vector4(0, 0, 40))
						},
						{
							Scale = 0.07,
							Class = "TypeImage",
							Image = HP_Picto[p],
							EffectMatrix = _FFILocalFuncs[151](Vector4(62, -14, 45)),
							Color = Vector4(1, 1, 1, 0)
						}
					}
				}

				if CharacterImage[p].FBX then
					InitFBXByPlayerID(p, t, side)
				end

				if not CharacterImage[p].FBX or not {
					Brightness = 0.13,
					Contrast = 2,
					Class = "TypeMesh3D",
					Scale = 1.2,
					FBX = {
						CharacterImage[p].FBX,
						PlugFBX[p] and PlugFBX[p].FBX
					},
					EffectMatrix = _FFILocalFuncs[145](Vector4(0, 0, -1), Vector4(0, 1, 0), Vector4(-20, -130, 30)),
					ExtendBorder = Vector4(150, 100, 0, 0),
					LightDir = Vector4(0, 0.5, -1),
					Color = masterColor,
					Ambient = Vector4(0.2, 0.2, 0.2, 0)
				} then
					local characterImage = {
						Scale = 0.55,
						Class = "TypeImage",
						Stereoscopic = true,
						Pow22 = true,
						Image = CharacterImage[p].L,
						StereoscopicTX2 = CharacterImage[p].R,
						Color = masterColor,
						ExtendBorder = Vector4(0, -50, 0, 0),
						EffectMatrix = _FFILocalFuncs[151](Vector4(-25, 0, 60))
					}
				end

				if side == 0 then
					NbLine = NbLine + 1

					if CharacterImage[p].FBX then
						characterImage.EffectMatrix.T.x = -characterImage.EffectMatrix.T.x
					else
						characterImage.EffectMatrix = _FFILocalFuncs[153](_FFILocalFuncs[151](Vector4(25, 0, 60)), "J", math.pi)
					end

					characterImage.Image = CharacterImage[p].R
					characterImage.StereoscopicTX2 = CharacterImage[p].L
				end

				characterImage = {
					Class = "TypeGroup",
					SubContents = {
						characterImage
					}
				}
				local backgroundPlayer = {
					Class = "TypeImage",
					AlphaTarget = 0.8,
					Image = Background,
					Scale2 = Params.TeamsScaleBG,
					Color = TeamMediaColors[t].ScoreboardColor:Clone()
				}

				if side == 1 then
					backgroundPlayer.EffectMatrix = _FFILocalFuncs[153](_FFILocalFuncs[151](Vector4(0, 0, 0)), "J", math.pi)
				end

				local subC = {
					characterImage,
					playerCard
				}
				local player = {
					Class = "TypeGroup",
					ExtendBorder = Vector4(0, 0, 0, 0),
					SubContents = {
						backgroundPlayer,
						{
							Class = "TypeGroup_V",
							SubContents = subC,
							ExtendBorder = Vector4(0, 20, 0, 0),
							EffectMatrix = _FFILocalFuncs[151](Vector4(0, 0, 20))
						}
					}
				}

				if p == localPlayerId then
					Me = player
					timeToAddForNextPlayer = timeToAddForNextPlayer + 0.2

					_EngineFuncs[353](WORLDIA, 32, CharacterImage[p].R)
				else
					timeToAddForNextPlayer = timeToAddForNextPlayer + 0.03
				end

				table.insert(players, player)
				table.insert(All_Players, {
					Content = player,
					Side = side,
					RankInTeam = rankInTeam,
					MasterColor = masterColor,
					ThreshPowScale = threshPowScale,
					TimeOffset = timeOffset,
					PlayerID = p,
					PlayerCard = playerCard
				})

				rankInTeam = rankInTeam + 1
				timeOffset = timeOffset + timeToAddForNextPlayer
			end
		end

		local team_content = {
			Class = "TypeGroup",
			ExtendBorder = Vector4(100, 0, 0, 0),
			SubContents = {
				{
					Class = "TypeImage",
					AlphaTarget = 0,
					Image = Background,
					Scale2 = Params.TeamsScaleBG,
					Color = Vector4(0, 0, 0, 0)
				},
				{
					Class = "TypeGroup_V",
					SubContents = players,
					EffectMatrix = _FFILocalFuncs[151](Vector4((side * 2 - 1) * -25, 0, 20))
				}
			}
		}
		timeOffset = timeOffset + 0.1

		table.insert(teams_content, team_content)
		table.insert(side_panel[side + 1].SubContents, team_content)
	end

	TimeAfterPlayers = timeOffset
	MapNameEffectMatrix = _FFILocalFuncs[151](Vector4(0, 60, -130))
	MapNameColor = Vector4(0.8, 0.8, 0.8, 0.7)
	GameModeEffectMatrix = _FFILocalFuncs[151](Vector4(0, 120, 0))
	GameModeColor = Vector4(1, 0.25, 0.15, 1)
	DialogTeam = {
		Mesh3DHighRes = true,
		AllowInteraction = false,
		NoZTest = true,
		Closing = false,
		Class = "TypeGroup",
		ClearZBuffer = true,
		Opening = false,
		SilentOpeningAndClosing = true,
		Id = "LoadingScreen",
		EffectMatrixPerPass = {
			_FFILocalFuncs[151](Vector4(0, 20)) * 0.8
		},
		Blend = {
			Ratio = 1,
			Mode = 3,
			ZeroDistance = 10000,
			Teleport = false,
			NoContraintBox = false,
			DiffMultiplier = Vector4(1, 1, 2, 1)
		},
		SubContents = {
			{
				Scale = 0.4,
				Class = "TypeImage",
				Pow22 = true,
				Image = MapTexture,
				Color = Vector4(1, 1, 1, 1),
				EffectMatrix = _FFILocalFuncs[151](Vector4(0, 0, -100))
			},
			{
				Class = "TypeImage",
				Scale = 0.4,
				Image = MapImageMask,
				EffectMatrix = _FFILocalFuncs[151](Vector4(0, 0, -100))
			},
			{
				Class = "TypeGroup_H",
				EffectMatrix = Matrix() * math.min(2 / NbLine, 1.15),
				SubContents = side_panel
			},
			{
				Class = "TypeGroup_V",
				ExtendBorder = Vector4(5, 5, 0, 0),
				EffectMatrix = _FFILocalFuncs[151](Vector4(0, 0, 50)),
				SubContents = {
					{
						Scale = 0.12,
						Class = "TypeText",
						Text = MapName,
						Font = GameModeFont2,
						ExtendBorder = Vector4(0, 180, 0, 0),
						EffectMatrix = MapNameEffectMatrix,
						Color = MapNameColor
					},
					{
						LaserSound = "Play_Sfx_VersusMatch_GameMode",
						PauseFX = true,
						Scale = 0.25,
						LaserTimenLegth = 300,
						Class = "TypeTextLaser",
						Delay = 500,
						Id = "GameModeFX",
						Text = LOC("GAMEMODE_" .. tostring(GameMode)),
						Shader = FontOutlinedShader,
						Font = GameModeFont2,
						ExtendBorder = Vector4(0, 180, 0, 0),
						EffectMatrix = GameModeEffectMatrix,
						Color = GameModeColor
					}
				}
			},
			team_vs
		}
	}
end

function CreateDialogScore()
	local localPlayerId = PID_GetRealLocalPlayerID()
	local scoreboardTexture = _EngineFuncs[357](MAN_PLAYER_INFO, "GetScoreboardTexture")
	DialogScore = {
		Mesh3DHighRes = true,
		AllowInteraction = false,
		NoZTest = true,
		Closing = false,
		Class = "TypeGroup",
		ClearZBuffer = true,
		Opening = false,
		SilentOpeningAndClosing = true,
		Id = "LoadingScreen",
		EffectMatrixPerPass = {
			_FFILocalFuncs[151](Vector4(0, 20)) * 0.8
		},
		Blend = {
			Ratio = 1,
			Mode = 3,
			ZeroDistance = 10000,
			Teleport = false,
			NoContraintBox = false,
			DiffMultiplier = Vector4(1, 1, 2, 1)
		},
		SubContents = {
			{
				Class = "TypeImage",
				Pow22 = true,
				Scale = 0.4,
				Image = scoreboardTexture
			}
		}
	}
end

function RetimeSimple(time, mini, maxi)
	return math.max(0, math.min(1, (time - mini) / (maxi - mini)))
end

function Retime(time, mini, maxi)
	return _CScript.S0050096819043057966993260234985703(AllCrv, RetimeCrvIndex, math.max(0, math.min(1, (time - mini) / (maxi - mini)))) * 2
end

function RetimeRebound(time, mini, maxi)
	return _CScript.S0050096819043057966993260234985703(AllCrv, ReboundCrvIndex, math.max(0, math.min(1, (time - mini) / (maxi - mini)))) * 2
end

function DisplayDialogScore()
	if Interrupted then
		return
	end

	DialogScore.MatrixOffset = _FFILocalFuncs[151](Vector4(0, -100, -500)) * 4

	ADD_DialogBox(DialogScore, 250)
end

function DisplayDialogTeam()
	if Interrupted then
		return
	end

	if not AnimAllowed then
		TimeToHide = _CScript.S09231836102136961342571202349857039() + 5000
	else
		DialogTeam.Blend.NoContraintBox = true
		DialogTeam.SubContents[4].SubContents[2].PauseFX = false
	end

	local masterTime = (_CScript.S09231836102136961342571202349857039() - (TimeToHide - 5000)) / 4200
	local time = Retime(masterTime, 0, 0.01, 0.05)

	if time > 0.9 and not GameModeSoundPlayed then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Vo_Match_GameMode_" .. GameMode)

		GameModeSoundPlayed = true
	end

	if time < 0.99 then
		GameModeColor.w = 1
		GameModeEffectMatrix.T = Vector4(0, 120, 100)
	else
		local time = Retime(masterTime, 0.5, 0.75)
		GameModeColor.w = 1 - time
		GameModeEffectMatrix.T = Vector4(0, 120, 100 - 50 * time)
	end

	local hp = _EngineFuncs[352](MAN_VOIP, 6)

	for p, play in ipairs(All_Players) do
		play.PlayerCard.SubContents[2].Image = hp[play.PlayerID].Media
		play.PlayerCard.SubContents[2].Color.w = hp[play.PlayerID].Alpha
		local time = Retime(masterTime, play.TimeOffset, play.TimeOffset + 0.05)
		play.ThreshPowScale.x = RetimeSimple(masterTime, play.TimeOffset - 0.1, play.TimeOffset + 0.05 + 0.1)

		if time > 0 and not play.SoundPlayed then
			play.SoundPlayed = true

			if play.Side > 0 then
				_CScript.S091018356426200983377963023498570(this.SndID, "SWG_VersusPlayer_Position", "SW_VersusPlayer_Right")
			else
				_CScript.S091018356426200983377963023498570(this.SndID, "SWG_VersusPlayer_Position", "SW_VersusPlayer_Left")
			end

			_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_VersusMatch_Player")
		end

		play.Content.EffectMatrix = _FFILocalFuncs[151](_FFILocalFuncs[163](Params.StartTeamVec * -(play.Side * 2 - 1), Vector4(0, 0, 2), time))
		play.Content.SubContents[1].Color.w = _CScript.S026414473385570074520150023498(0, play.Content.SubContents[1].AlphaTarget, time)
		play.MasterColor.w = _CScript.S026414473385570074520150023498(0, 1, time)
	end

	DialogTeam.MatrixOffset = _FFILocalFuncs[151](Vector4(0, -100, -300)) * 4

	ADD_DialogBox(DialogTeam, 250)
end

function UpdateAI()
	if Loading then
		if TeamScreen then
			DisplayDialogTeam()
		elseif ScoreScreen then
			DisplayDialogScore()
		else
			TimeWhileLoading = TimeWhileLoading + _CScript.S0920048163272665575829650234985703984()

			if TimeWhileLoading > 2000 and not IsPhilLoadingScreenActive then
				_EngineFuncs[356](LoadingScreen, "EnableLoadingScreen")

				IsPhilLoadingScreenActive = true
			end
		end
	else
		if ToBlack then
			LogOutD("FadeToOnFadeBackFinished")
			_EngineFuncs[356](MAN_FADE, "FadeTo", 0, 1000, "MAN_LOADING", "OnFadeBackFinished", _CScript.S03770792633994897650922102349857039842514())

			ToBlack = false
		end

		TimeWhileLoading = 0
		TeamScreen = false
		ScoreScreen = false

		if IsPhilLoadingScreenActive then
			_EngineFuncs[356](LoadingScreen, "DisableLoadingScreen")

			IsPhilLoadingScreenActive = false
		end
	end
end

function Interrupt()
	Interrupted = true
end

dofile(".\\LUA\\MEDIACREATECALLBACK.LUA")

function InitFBXByPlayerID(pid, team, side)
	if _CScript.S0427097092706268675145110234985703984251(PlayerFBX[pid].FBX) then
		InitFBX(CharacterImage[pid].FBX, team, side, PlayerFBX[pid].TeamMedia, pid)
	else
		MediaCreateCallBack[PlayerFBX[pid].FBX] = function (media)
			InitFBX(media, team, side, PlayerFBX[pid].TeamMedia, pid)
		end
	end
end

function InitFBX(media, team, side, teamMedia, pid)
	local headMasterBoneIndex = _EngineFuncs[272](media, "MASTER_HEAD")

	if headMasterBoneIndex then
		_FFILocalFuncs[103](media, headMasterBoneIndex, true, true)
	end

	local animIndex = nil

	for i = 0, _CScript.S080208042062110588248149023498570398425(media) - 1 do
		if _FFILocalFuncs[224](media, i) == "LoadingScreen" then
			animIndex = i

			break
		end
	end

	if animIndex then
		_FFILocalFuncs[222](media, animIndex, 1 - side, 1)
	else
		LogOutD("Anim Problem, can't find LoadingScreen in ", _EngineFuncs[295](media), " (" .. media .. ") Nb Anim found:", _CScript.S080208042062110588248149023498570398425(media))

		for i = 0, _CScript.S080208042062110588248149023498570398425(media) - 1 do
			LogOutD("Anim", i, ", name:", _FFILocalFuncs[224](media, i))
		end
	end

	_EngineFuncs[286](media)

	local headIndex = _EngineFuncs[272](media, "BB_M_Head")
	local rootMatrix = _FFILocalFuncs[97](media, 0)
	local headMatrix = _EngineFuncs[285](media, headIndex) * _FFILocalFuncs[159](_FFILocalFuncs[99](media))
	rootMatrix = _FFILocalFuncs[122](rootMatrix, headMatrix.K, Vector4(0, -1, 0))

	_EngineFuncs[359](MAN_CARD, "SetSavedPosTo", media, pid)
	_CScript.S0856056368962943671936970234985703984251(media, 0, rootMatrix)
	_EngineFuncs[286](media)
	LogOutD("ReplaceMeshTextures", pid, media, team, side)
	ReplaceMeshTextures(media, teamMedia.CharacterTextures, team)

	PlayerFBX[pid].Inited = true

	PlacePlug(pid)
end

PlayerFBX = {}
PlugFBX = {}

function GetPlayerFbx(pid, team)
	pid = pid or PID_GetRealLocalPlayerID()
	team = team or GetPlayerTeam(pid)
	TeamMediaColors = TeamMediaColors or _EngineFuncs[357](MAN_PLAYER_INFO, "TeamMediaColors")
	local playerInfo = _EngineFuncs[357](MAN_PLAYER_INFO, "GetPlayer", pid)

	if not playerInfo then
		return
	end

	local playerLua = playerInfo.lua

	if not playerLua then
		return
	end

	local meshID = _EngineFuncs[357](playerLua, "this", "CharacterTeamMediaMeshID")
	local teamMedia = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", meshID)

	if not teamMedia then
		return
	end

	if not PlayerFBX[pid] or PlayerFBX[pid].Name ~= teamMedia.CharacterFBX then
		NBCount = (NBCount or 0) + 1
		PlayerFBX[pid] = {
			Name = teamMedia.CharacterFBX,
			FBX = _CScript.S04260337395015127791801002349857(teamMedia.CharacterFBX .. "[" .. _CScript.S03770792633994897650922102349857039842514() .. pid .. ":" .. NBCount .. "]UNIC"),
			TeamMedia = teamMedia
		}
	end

	local plug = _EngineFuncs[357](playerLua, "NetProxy", "PlugID")

	if not PlugFBX[pid] or PlugFBX[pid].Id ~= plug then
		if plug and plug ~= 0 then
			PlugDbElement = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "Plugs", plug)

			if PlugDbElement and PlugDbElement.FbxPath then
				PlugFBX[pid] = {
					Id = plug,
					FBX = MEDIA_CreateWithCallback(PlugDbElement.FbxPath .. "[" .. _CScript.S03770792633994897650922102349857039842514() .. "-" .. pid .. "]UNIC", InitPlug, pid)
				}
			end
		else
			if PlugFBX[pid] and PlugFBX[pid].FBX then
				_EngineFuncs[296](PlugFBX[pid].FBX)
			end

			PlugFBX[pid] = nil
		end
	end

	return PlayerFBX[pid].FBX
end

function InitPlug(media, pid)
	PlacePlug(pid)
end

function PlacePlug(pid)
	if PlugFBX[pid] and _CScript.S0427097092706268675145110234985703984251(PlugFBX[pid].FBX) and PlayerFBX[pid].Inited then
		AttachPlug(PlugFBX[pid].FBX, PlayerFBX[pid].FBX)
	end
end
