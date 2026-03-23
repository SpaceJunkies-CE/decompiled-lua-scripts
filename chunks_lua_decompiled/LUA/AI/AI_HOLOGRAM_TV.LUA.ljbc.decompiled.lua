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
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")

local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local MAN_UBI_EVENTS = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_UBI_EVENTS.LUA")
local MAN_NET = MEDIA_Preload(".\\LUA\\AI\\MAN_NET.LUA")
CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
AFTER_TRANSPARENCE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\AFTER_TRANSPARENCE.LUA")
local BackgroundShader = _EngineFuncs[292]([[
#define COLOR vector1
#define CAMPOS vector3
#define CAMDIR vector2
#define EDGE_DETECTION_FACTOR vector0.x
#define NOISE_TILING vector0.z
#define TIME_S vector0.y
#define FBX_INDEX vector4.x

	// noise
	float noise1 = FETCH3LOD_B(Volum0, WorldPos.xyz * 0.035 + TIME_S * CAMDIR.xyz * 0.9, 0).x;
	float noise = noise1;
	float4 R = 0.025 * noise * COLOR;

	// diags
	float timeS = TIME_S + FBX_INDEX * 0.01;
	float factor = cos(timeS % 4 + sin(timeS % 3));
	float factor2 = cos(2 * timeS % 2 - 0.5 * sin(timeS % 5 + 100));
	float noise2 = FETCH3LOD_B(Volum0, WorldPos.xyz * 0.0001 + timeS * 0.02, 0).x;
	noise2 = saturate(noise2 - 0.4);
	float diag = pow(saturate(sin(0.07 / NOISE_TILING * WorldPos.z + 10 * factor)), 10);
	float diag2 = pow(saturate(sin(0.04 / NOISE_TILING * WorldPos.z - 4 * factor2)), 10);
	float diag3 = pow(saturate(sin(0.4 / NOISE_TILING * WorldPos.z - 20 * timeS)), 2);

	R += (0.25 + 0.3 * noise2) * diag * COLOR * 0.1;
	R += (0.15 + 0.8 * noise2) * diag2 * COLOR * 0.1;
	R += (0.01 + 0.1 * noise2) * diag3 * COLOR * 0.1;

	float mask = FETCH_B(tx0, TexCoord).r;
	mask = pow(mask, 5);
	R += 0.5 * mask * COLOR;
	
	// AA
	float epsilon = 0.025;
	float L = smoothstep(0, 1, min(TexCoord.x / epsilon, 1));
	float B = smoothstep(0, 1, min(TexCoord.y / epsilon, 1));
	float Ri = smoothstep(0, 1, min((1 - TexCoord.x) / epsilon, 1));
	float T = smoothstep(0, 1, min((1 - TexCoord.y) / epsilon, 1));
	float AA = L * B * Ri * T;
	R *= AA;

	RETURN(R);
]])

function PreloadAI(object)
	this = object
	OverlayScene = MEDIA_Preload(this.OverlayFBX .. "[" .. _CScript.S03770792633994897650922102349857039842514() .. "_Overlay] UNIC")
	BackgroundScene = MEDIA_Preload(this.BackgroundFBX .. "[" .. _CScript.S03770792633994897650922102349857039842514() .. "_Background] UNIC")
	Radial = MEDIA_Preload("./DATA/Assets/Props/Tvscreen/Radial.png")
	local videoFolder = "./DATA/Assets/TextureBank/Video/Tutorials/"

	if this.IsWeaponScreenTuto then
		WeaponVideos = {}
		DefaultTexturePath = videoFolder .. "ARMORY-TUTO[N].avi"
		InviteFriendTexturePath = videoFolder .. "FRIENDS-TUTO[N].avi"
		LogoTexturePath = ".\\DATA\\Assets\\TextureBank\\Video\\Tutorials\\SJ_LogoEcranTuto_NonVR3[N].avi"

		if _CScript.S0012161490807920329185850234985703984251463("build") then
			local buildfolders = {}

			table.insert(buildfolders, "./DATA/Assets/TextureBank/Video/Tutorials/")
			MEDIA_Preload(LogoTexturePath)

			for _, folder in ipairs(buildfolders) do
				MEDIA_Preload(folder .. "SUNBLASTER-TUTO.avi")
				MEDIA_Preload(folder .. "ROCKET-LAUNCHER_TUTO.avi")
				MEDIA_Preload(folder .. "SLINGSHOT-TUTO.avi")
				MEDIA_Preload(folder .. "PLASMA-RIFLE-TUTO.avi")
				MEDIA_Preload(folder .. "SHOTGUN-TUTO.avi")
				MEDIA_Preload(folder .. "RICOSHAKER-TUTO.avi")
				MEDIA_Preload(folder .. "COSMICRIPPER-TUTO.avi")
				MEDIA_Preload(folder .. "ARMORY-TUTO.avi")
				MEDIA_Preload(folder .. "FRIENDS-TUTO.avi")
			end
		else
			WeaponVideos[0] = {
				Path = videoFolder .. "ARMORY-TUTO[N].avi",
				Media = DefaultTexture
			}
			WeaponVideos[1] = {
				Path = videoFolder .. "SUNBLASTER-TUTO[N].avi"
			}
			WeaponVideos[2] = {
				Path = videoFolder .. "ROCKET-LAUNCHER_TUTO[N].avi"
			}
			WeaponVideos[4] = {
				Path = videoFolder .. "SLINGSHOT-TUTO[N].avi"
			}
			WeaponVideos[5] = {
				Path = videoFolder .. "PLASMA-RIFLE-TUTO[N].avi"
			}
			WeaponVideos[6] = {
				Path = videoFolder .. "COSMICRIPPER-TUTO[N].avi"
			}
			WeaponVideos[7] = {
				Path = videoFolder .. "RICOSHAKER-TUTO[N].avi"
			}
			WeaponVideos[12] = {
				Path = videoFolder .. "SHOTGUN-TUTO[N].avi"
			}
		end

		local suffix = ""
		WeaponSounds = {
			"Env_Video_SunBlaster" .. suffix,
			"Env_Video_Rocket_Launcher" .. suffix,
			[4] = "Env_Video_SlingShot" .. suffix,
			[7] = "Env_Video_RicoShaker" .. suffix,
			[12] = "Env_Video_ShotGun" .. suffix,
			[6] = "Env_Video_CosmicRipper" .. suffix,
			[5] = "Env_Video_PlasmaRifle" .. suffix
		}
	elseif this.Texture then
		SetTextureFromTPL()
	end

	if this.Mask then
		MaskMediaIndex = MEDIA_Preload(this.Mask)
	end
end

function SetTextureFromTPL()
	if this.Texture then
		local texture = nil
		texture = texture or this.Texture
		TextureMediaIndex = MEDIA_Preload(texture)
	end
end

function SetSoundFromTPL()
	if this.Sound then
		CurrentSND = this.Sound
	end
end

function GetSound(bPlay, name)
	local snd = name

	if snd then
		local prefix = bPlay and "Play_" or "Stop_"
		snd = prefix .. snd
	end

	return snd
end

function InitAI(object)
	this = object
	OverlayIDX = _EngineFuncs[272](OverlayScene, "Overlay") or _EngineFuncs[272](OverlayScene, "Background")
	BackgroundIDX = _EngineFuncs[272](BackgroundScene, "Background")
	this.Object = OverlayIDX
	ScreenIDX = _EngineFuncs[272](this.SceneMediaIndex, "Dummy")
	IsFriendsTeamSession = _EngineFuncs[357](MAN_NET, "IsFriendsTeamSession")

	AddThisPropertyBool("PlayOnInit")

	if this.PlayOnInit == nil then
		this.PlayOnInit = true
	end

	_EngineFuncs[353](this.LUAMediaIndex, 0, this)
	_FFILocalFuncs[105](OverlayScene, OverlayIDX, 0)
	_FFILocalFuncs[105](BackgroundScene, BackgroundIDX, 0)

	local hologramShaderRef = _EngineFuncs[357](AFTER_TRANSPARENCE, "GetHologramShader")

	_CScript.S08620667089072943714790102349857039842514632527(BackgroundScene, BackgroundIDX, BackgroundShader, hologramShaderRef)
	_CScript.S09141530780898188106153502349857039842514632(BackgroundScene, BackgroundIDX, 0, 0, Radial)

	if TextureMediaIndex then
		_CScript.S09141530780898188106153502349857039842514632(OverlayScene, OverlayIDX, 0, 0, TextureMediaIndex)
	elseif this.DisplayUbiNews then
		local txt = _EngineFuncs[359](MAN_UBI_EVENTS, "GetTexture")

		_CScript.S09141530780898188106153502349857039842514632(OverlayScene, OverlayIDX, 0, 0, txt)

		IsPlayingVideo = true
	elseif this.DisplayMatchmakingTexture then
		local txt = _EngineFuncs[352](this.World, 42)

		_CScript.S09141530780898188106153502349857039842514632(OverlayScene, OverlayIDX, 0, 0, txt)

		IsPlayingVideo = true
	elseif this.DisplayTeamsUpTexture then
		local txt = _EngineFuncs[352](this.World, 43)

		_CScript.S09141530780898188106153502349857039842514632(OverlayScene, OverlayIDX, 0, 0, txt)

		IsPlayingVideo = IsFriendsTeamSession
	else
		local scoreboardTexture = _EngineFuncs[357](MAN_PLAYER_INFO, "GetScoreboardTexture")

		_CScript.S09141530780898188106153502349857039842514632(OverlayScene, OverlayIDX, 0, 0, scoreboardTexture)

		IsPlayingVideo = true
		IsScoreboardTexture = true
	end

	if MaskMediaIndex then
		_CScript.S09141530780898188106153502349857039842514632(BackgroundScene, BackgroundIDX, 0, 0, MaskMediaIndex)
	else
		_CScript.S09141530780898188106153502349857039842514632(BackgroundScene, BackgroundIDX, 0, 0, Radial)
	end

	_EngineFuncs[377](100, "UpdateAI")

	local gmat = _EngineFuncs[285](this.SceneMediaIndex, ScreenIDX)
	Scale = _FFILocalFuncs[119](gmat).x

	if this.IsWeaponScreenTuto then
		_EngineFuncs[377](205, "OnObjectGrabbed")
		SetTexture(nil)
	end

	AddInput("ChangeTexture", SetTexture)
	AddInput("On", OnTurnOn)
	AddInput("Off", OnTurnOff)

	local tvMat = _EngineFuncs[285](this.SceneMediaIndex, ScreenIDX)
	local scaleFactor = 1

	if IsScoreboardTexture then
		scaleFactor = 1.07
	end

	_CScript.S08550122798525662615856702349857039842514(OverlayScene, OverlayIDX, tvMat * scaleFactor)
	_CScript.S08550122798525662615856702349857039842514(BackgroundScene, BackgroundIDX, tvMat)

	SND = _CScript.S089407029592557573503077023498570398("HOLOGRAM_SREEN_" .. _CScript.S03770792633994897650922102349857039842514())

	_CScript.S09070326096332005113306202349857039842514(SND, tvMat.T, tvMat.K)
	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(SND)
		_CScript.S089514360032763546075073023498570398(SND)
	end)

	if TextureMediaIndex then
		CurrentVideo = TextureMediaIndex

		SetSoundFromTPL()
		_CScript.S0446021280557343052640090234985703984251463252784(CurrentVideo, true)

		if not this.PlayOnInit then
			_CScript.S0440059822092758519006350234985(CurrentVideo)

			IsPlayingVideo = false
			GlobalFadeFactorTarget = 0
		else
			_FFILocalFuncs[112](CurrentVideo, 0)
			_FFILocalFuncs[115](CurrentVideo)

			local playSnd = GetSound(true, CurrentSND)

			if playSnd then
				_CScript.S089911207579056319704596023498570(SND, playSnd)
			end

			IsPlayingVideo = true
			GlobalFadeFactorTarget = 1
		end
	end

	if this.HideBorder then
		_CScript.S081711314575663194671414023498570(this.SceneMediaIndex)
	end

	if this.PlayOnInit then
		IsPlayingVideo = true
		GlobalFadeFactorTarget = 1
		GlobalFadeFactor = 1
	else
		IsPlayingVideo = false
		GlobalFadeFactorTarget = 0
		GlobalFadeFactor = 0
	end

	OnLuaEnd(function ()
		if CurrentVideo then
			_CScript.S0440059822092758519006350234985(CurrentVideo)
		end
	end)
	_EngineFuncs[377](245, "OnPlayerConnect")
end

function OnPlayerConnect()
	if LastSideGrabbed ~= nil and _FFILocalFuncs[35]() == "FriendsTeam" and _CScript.S06480850196831883486609502349857039() == 2 then
		SetTexture(nil)
	end
end

function OnIsPadModChanged(ispadmode)
	return
end

function SetTexture(Texture)
	_EngineFuncs[349]("SetTexture", Texture)

	if not Texture then
		if CurrentVideo then
			_EngineFuncs[296](CurrentVideo)

			CurrentVideo = nil
		end

		if INPUT_IsNoVR() then
			DefaultTexture = _CScript.S04260337395015127791801002349857(LogoTexturePath)
		elseif _CScript.S06480850196831883486609502349857039() > 1 or _FFILocalFuncs[35]() == "Quickplay" or _EngineFuncs[352](this.World, 56) then
			DefaultTexture = _CScript.S04260337395015127791801002349857(DefaultTexturePath)
		else
			DefaultTexture = _CScript.S04260337395015127791801002349857(InviteFriendTexturePath)
		end

		CurrentVideo = DefaultTexture

		_FFILocalFuncs[112](CurrentVideo, 0)
		_FFILocalFuncs[115](CurrentVideo)

		IsPlayingVideo = true
	end

	local txt = Texture or DefaultTexture

	_CScript.S09141530780898188106153502349857039842514632(OverlayScene, OverlayIDX, 0, 0, txt)
end

GlobalFadeFactor = 0
GlobalFadeFactorTarget = 1

function OnTurnOn()
	GlobalFadeFactorTarget = 1
	local playSound = GetSound(true, CurrentSND)

	if playSound then
		_CScript.S089911207579056319704596023498570(SND, playSound)
	end

	if CurrentVideo == nil and this.Texture then
		SetTextureFromTPL()

		CurrentVideo = TextureMediaIndex

		_CScript.S09141530780898188106153502349857039842514632(OverlayScene, OverlayIDX, 0, 0, TextureMediaIndex)
	end

	if CurrentVideo then
		_FFILocalFuncs[115](CurrentVideo)
		_FFILocalFuncs[112](CurrentVideo, 0)
	end

	IsPlayingVideo = true
end

function OnTurnOff()
	GlobalFadeFactorTarget = 0

	if CurrentVideo then
		_EngineFuncs[296](CurrentVideo)

		CurrentVideo = nil
	end
end

function UpdateFBX()
	local fadeFactor = 1

	if FadeOutTimer >= 0 then
		fadeFactor = math.min(math.max(0, FadeOutTimer / 1000), 1)
	end

	if GlobalFadeFactor ~= GlobalFadeFactorTarget then
		GlobalFadeFactor = _CScript.S026414473385570074520150023498(GlobalFadeFactor, GlobalFadeFactorTarget, 1 - math.pow(0.01, _CScript.S0920048163272665575829650234985703984() * 0.001))
	end

	if GlobalFadeFactorTarget == 1 and math_round(GlobalFadeFactor, 2) > 0.99 then
		GlobalFadeFactor = GlobalFadeFactorTarget
	end

	if IsPlayingVideo then
		if math_round(GlobalFadeFactor, 2) > 0 then
			local factor = this.BackgroundIntensityFactor or 1
			local color = Vector4(0.2, 0.4, 1, 1) * 0.1 * factor
			color.w = 0.5

			AddFBXToScene_Hologram(BackgroundScene, GlobalFadeFactor * color, 1.25, nil, 5 * Scale)
			AddFBXToScene_Pre_UI_Transparency(OverlayScene, this.ForegroundIntensityFactor and this.ForegroundIntensityFactor * fadeFactor * GlobalFadeFactor or fadeFactor * GlobalFadeFactor, this.ForegroundSaturateFactor or 1, this.AlphaMult or 0, this.GammaFactor or 2.2, 1)
		else
			local stopSound = GetSound(false, CurrentSND)

			if stopSound then
				_CScript.S089911207579056319704596023498570(SND, stopSound)
			end

			if CurrentVideo then
				_EngineFuncs[296](CurrentVideo)

				CurrentVideo = nil
			end

			IsPlayingVideo = false
			GlobalFadeFactor = GlobalFadeFactorTarget
		end
	end
end

function UpdateAI()
	UpdateFBX()

	if this.IsWeaponScreenTuto then
		UpdateGrab()
	end

	if CurrentVideo then
		UpdateVideoLoop()
	end
end

function DrawEditor()
	local myMatrix = _EngineFuncs[285](this.SceneMediaIndex, OverlayIDX)
	local cam = _EngineFuncs[352](this.World, 10)
	local dist = (cam.T - myMatrix.T):Norm()
	local textPos = myMatrix.T:Clone()
	textPos.w = math.max(0.5, 1000 / dist)

	Draw2DText(textPos, "Up", Vector4(1, 1, 1, 1), false, Vector4(0))
	RenderDebugVector(myMatrix.T, 100 * myMatrix.I, Vector4(1, 0, 0, 1))
	UpdateFBX()
end

LastGrabTimer = -1

function UpdateGrab()
	if UngrabWeaponTimer >= 0 then
		UngrabWeaponTimer = UngrabWeaponTimer - _CScript.S0920048163272665575829650234985703984()

		if UngrabWeaponTimer < 0 then
			local otherHand = LastSideGrabbed + 1

			if otherHand > 2 then
				otherHand = 1
			end

			local previousWeaponID = WeaponsID[LastSideGrabbed]
			local otherHandWeaponID = CurrentWeaponsID[otherHand]
			local otherHandWeaponLUA = WeaponsLUA[otherHand]
			local hasOtherVideo = WeaponVideos[otherHandWeaponID]

			if hasOtherVideo then
				WeaponsID[LastSideGrabbed] = nil
				WeaponsLUA[LastSideGrabbed] = nil

				ApplyGrab(previousWeaponID, otherHandWeaponID, otherHand, otherHandWeaponLUA)
			else
				local stopSound = GetSound(false, WeaponSounds[previousWeaponID])

				if stopSound then
					_CScript.S089911207579056319704596023498570(SND, stopSound)
				end

				FadeOutTimer = 1000
			end
		end
	end

	if FadeOutTimer >= 0 then
		FadeOutTimer = FadeOutTimer - _CScript.S0920048163272665575829650234985703984()

		if FadeOutTimer < 0 then
			CurrentSND = nil

			if CurrentVideo then
				_EngineFuncs[296](CurrentVideo)
			end

			CurrentVideo = nil
			IsPlayingVideo = false

			SetTexture(nil)

			WeaponsID[LastSideGrabbed] = nil
			WeaponsLUA[LastSideGrabbed] = nil

			_CScript.S0912000056649646670339030234985703984251(SND)
		end
	end
end

function UpdateVideoLoop()
	local videoPos = _CScript.S0432002568582527070657160234985703984(CurrentVideo)

	if _CScript.S0430114641657120388363460234985703984(CurrentVideo) <= videoPos then
		if not IsPlayingVideo then
			_EngineFuncs[296](CurrentVideo)

			CurrentVideo = nil
		else
			_FFILocalFuncs[112](CurrentVideo, 0)
		end

		if CurrentSND ~= nil then
			_CScript.S0912000056649646670339030234985703984251(SND)

			local stopSND = GetSound(false, CurrentSND)

			if stopSND then
				_CScript.S089911207579056319704596023498570(SND, stopSND)
			end

			if IsPlayingVideo then
				local playSnd = GetSound(true, CurrentSND)

				if playSnd then
					_CScript.S089911207579056319704596023498570(SND, playSnd)
				end
			end
		end
	end
end

WeaponsID = {}
WeaponsLUA = {}
LastSideGrabbed = nil
UngrabWeaponTimer = -1
FadeOutTimer = -1
CurrentWeaponsID = {}

function OnObjectGrabbed(grabbed, objectLua, hand, objectBody, handBody, tryingtograb)
	if INPUT_IsNoVR() then
		return
	end

	if tryingtograb then
		return
	end

	if _CScript.S06480850196831883486609502349857039() == 1 and _FFILocalFuncs[35]() ~= "Quickplay" then
		return
	end

	local weaponID = _EngineFuncs[357](objectLua, "this", "WeaponID")

	if not weaponID then
		return
	end

	CurrentWeaponsID[hand] = grabbed and weaponID or nil
	local previousWeaponID = LastSideGrabbed and WeaponsID[LastSideGrabbed] or 0
	local previousWeaponLUA = LastSideGrabbed and WeaponsLUA[LastSideGrabbed] or nil

	if grabbed then
		ApplyGrab(previousWeaponID, weaponID, hand, objectLua)
	elseif objectLua == previousWeaponLUA then
		UngrabWeaponTimer = 1000
	end
end

function ApplyGrab(PreviousWeaponID, NewWeaponID, Hand, NewWeaponLUA)
	local nextVideo = WeaponVideos[NewWeaponID]

	if not nextVideo then
		return
	end

	FadeOutTimer = -1
	UngrabWeaponTimer = -1
	LastSideGrabbed = Hand
	WeaponsID[Hand] = NewWeaponID
	WeaponsLUA[Hand] = NewWeaponLUA
	local nextVideoMedia = _CScript.S04260337395015127791801002349857(nextVideo.Path)

	if nextVideoMedia ~= CurrentVideo then
		if CurrentVideo then
			_EngineFuncs[296](CurrentVideo)
		end

		local stopPreviousSnd = GetSound(false, WeaponSounds[PreviousWeaponID])

		if stopPreviousSnd then
			_CScript.S089911207579056319704596023498570(SND, stopPreviousSnd)
		end

		CurrentVideo = nextVideoMedia

		_FFILocalFuncs[115](CurrentVideo)
		_FFILocalFuncs[112](CurrentVideo, 0)

		IsPlayingVideo = true

		SetTexture(CurrentVideo)

		local playSound = GetSound(true, WeaponSounds[NewWeaponID])
		CurrentSND = WeaponSounds[NewWeaponID]

		if playSound then
			_CScript.S089911207579056319704596023498570(SND, playSound)
		end
	end
end
