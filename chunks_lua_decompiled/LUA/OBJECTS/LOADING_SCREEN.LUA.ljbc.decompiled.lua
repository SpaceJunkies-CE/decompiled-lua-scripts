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

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")

dofile(".\\LUA\\INPUTS_HEADER.LUA")

local PlatformIndex = _CScript.S0009175619530171014578050234985703984251()
LUA_WorldAI = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
LUA_ManSave = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
FontToUse = _CScript.S04260337395015127791801002349857(Font_ToString(FONTS.Loading))
Logo = _CScript.S0425050575272361228949370234985703984251463("[HD].\\DATA\\Assets\\UI\\Menu\\LOGO_FINAL_TitleOnly.png")
VideoLogo = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\TextureBank\\Video\\Intro\\LOGO_space_junkies_ubi_v04[PO].avi")
VideoTitle = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\Assets\\TextureBank\\Video\\Intro\\LOGO_space_junkies_VR_v26_02[PO].avi")
VideoWelcome = nil
VideoLogoScale = 8
VideoTitleScale = 8
VideoWelcomeScale = 4
UbisoftClubAppClosed = false
BankIntro = _CScript.S0425050575272361228949370234985703984251463("Snd_Base.bnk")
ShaderBackGround = _EngineFuncs[292]("\tRETURN(vector0);\n")
ShaderLogo = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	C.rgba = pow(C.rgba,2.2);
	C.xyz *= pow(vector5.z,2);
	C.a *= pow(vector5.x,2);
	RETURN(C);
]])
ShaderWorm = _EngineFuncs[292]([[
	float2 TC = (TexCoord-0.5) * 2.0;
	float Radius = length(TC);
	Radius = pow(1-clamp(abs(Radius-0.5) * 25 * vector5.x,0,1),1 - 0.95 * vector5.x);
	float2 Mx = normalize(TexCoord-0.5);
	float alph = atan2(Mx.x,Mx.y);
	RETURN(Radius * cos(-alph*2+vector5.y*0.04) * vector5.x * vector5.x);
]])
ShaderFont = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	float Brdr = C.b;
	C.b = 0.5+cos(C.g*30.14)*0.8;
	C.r = 0.5-cos(C.g*30.14)*0.8;
	C.g = C.r*0.25;
	//C.g = C.b*0.25 + Brdr;

	C.rgb = Brdr*1 ;
	C.rgb = min(C.rgb,1);

	C.rgb += C.a*0.125;
	C.a = C.g+C.b;
	RETURN(C*vector0);
]])
local startTime = _CScript.S09231836102136961342571202349857039()
local LoadingInProgress = true
local gameSave = _EngineFuncs[293]()
Blend = 1
BlendBlack = 1
LoadingString = "Loading"
ThisLua = _CScript.S03770792633994897650922102349857039842514()
VideoState = 0
VideoSubState = 0
VideoCurrentDuration = 0
VideoCurrentSize = nil
VideoFadeIn = 500
VideoFadeOut = 500
IntroSound = nil
SkipWelcome = true
FrameCpounter = 0
HasVideoFrontAngle = false
VideoFrontAngle = 0
UbisoftClubAppLaunched = false

local function center_head_mat(head_mat)
	if not HasVideoFrontAngle then
		HasVideoFrontAngle = true
		local mat = _FFILocalFuncs[144](head_mat)

		_FFILocalFuncs[160](mat)

		local fwd = mat.K
		local cos_up_vector = mat.K * Vector4(0, 1, 0, 0)

		if cos_up_vector > 0.99 then
			fwd = -mat.J
		elseif cos_up_vector < -0.99 then
			fwd = mat.J
		end

		fwd.y = 0
		fwd = fwd:Normalize()
		local rht = (Vector4(0, 1, 0, 0)^fwd):Normalize()
		VideoFrontAngle = math.acos(fwd * Vector4(0, 0, 1, 0))

		if rht * Vector4(0, 0, 1, 0) > 0 then
			VideoFrontAngle = -VideoFrontAngle
		end
	end

	return _FFILocalFuncs[153](head_mat:Clone(), "Y", VideoFrontAngle)
end

function DoLoop()
	if VideoState >= 6 and not UbisoftClubAppLaunched then
		UbisoftClubAppLaunched = true
		UbisoftClubAppClosed = true
	end

	if not LoadingInProgress and VideoState >= 6 and UbisoftClubAppClosed then
		Blend = math.max(Blend - _CScript.S0920048163272665575829650234985703984() / 500, 0)

		if Blend <= 0 then
			Blend = 0

			_EngineFuncs[353](ThisLua, 0, true)

			if IntroSound ~= nil then
				_CScript.S089514360032763546075073023498570398(IntroSound)

				IntroSound = nil
			end

			VideoState = 7
		end
	end

	_CScript.S013902498820587084288519023498570398425146(true)

	if _CScript.S0427097092706268675145110234985703984251(LUA_WorldAI) then
		local LocalPlayer = _EngineFuncs[352](LUA_WorldAI, 44)

		if LocalPlayer then
			if VideoState == 7 then
				if BindDone then
					_EngineFuncs[356](LocalPlayer, "AddBindRequest", false, "LoadingScreen", 5)

					BindDone = nil
				end
			elseif not BindDone then
				_EngineFuncs[356](LocalPlayer, "SetBind", true, "LoadingScreen")

				BindDone = true
			end
		end
	end

	_CScript.S0167054426215364986506080234985703984251("Loading Screen")
	_CScript.S01360732760123114066574602349()
	_CScript.S01641708550801850494754502349857039842514()

	local FRAMBUFSIZEG = _CScript.S01100492263521379739287002349857039842()

	_FFILocalFuncs[176]()

	local FRAMBUFSIZEG = _CScript.S01100492263521379739287002349857039842()

	_FFILocalFuncs[195]()
	_FFILocalFuncs[16](FontToUse)
	_FFILocalFuncs[241](0)

	local blendAlpha = Blend^0.01

	_CScript.S089301670716120038480552023498570398(0, Vector4(0, 0, 0, blendAlpha))
	_CScript.S020514617049748632360762023498570398425146()
	_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1) * 100000, ShaderBackGround)
	_FFILocalFuncs[178]()
	_FFILocalFuncs[195]()
	_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1) * 100000, ShaderBackGround)

	if PlatformIndex == 1 or PlatformIndex == 2 then
		_CScript.S0212037929916077577660380234985703984251()
		_CScript.S0146129758238079246152340234985703984251463252()
		_FFILocalFuncs[195]()

		blendAlpha = 1 - blendAlpha

		_CScript.S089301670716120038480552023498570398(0, Vector4(blendAlpha, blendAlpha, blendAlpha, blendAlpha))
		_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1) * 100000, ShaderBackGround)
	end

	VideoSubState = VideoSubState + 1

	if VideoState == 1 then
		local videoPos = _CScript.S0432002568582527070657160234985703984(VideoLogo)

		if videoPos < VideoFadeIn then
			BlendBlack = videoPos / VideoFadeIn
		elseif VideoCurrentDuration <= videoPos + VideoFadeOut then
			BlendBlack = (VideoCurrentDuration - videoPos) / VideoFadeOut
		else
			BlendBlack = 1
		end

		if _CScript.S04311465503507541252367102349857039842514(VideoLogo) then
			_CScript.S0440059822092758519006350234985(VideoLogo)
			_EngineFuncs[296](VideoLogo)

			VideoState = 2
			VideoSubState = 0
		end
	end

	if VideoState == 0 and _CScript.S0427097092706268675145110234985703984251(VideoLogo) and _CScript.S0427097092706268675145110234985703984251(BankIntro) then
		_FFILocalFuncs[112](VideoLogo, 0)
		_FFILocalFuncs[115](VideoLogo)
		_EngineFuncs[349]("vol MEDIA_Play(VideoLogo)")
		_FFILocalFuncs[112](VideoLogo, 0)

		VideoCurrentDuration = _CScript.S0430114641657120388363460234985703984(VideoLogo)
		VideoCurrentSize = _CScript.S043300792042873622743434023498570(VideoLogo)
		VideoState = 1
		VideoSubState = 0
		BlendBlack = 0
		IntroSound = _CScript.S089407029592557573503077023498570398("IntroSound")

		if gameSave then
			local volume = gameSave.MainVolume or 100

			if gameSave.MainVolumeOn == false then
				volume = 0
			end

			_CScript.S090313424021853155727062023498570398425146("RTPC_OptionMenu_MainVolume", volume)
		end

		_CScript.S089911207579056319704596023498570(IntroSound, "Play_Sfx_UbisoftLogo_StartScreen")
	end

	if VideoState == 3 then
		local videoPos = _CScript.S0432002568582527070657160234985703984(VideoTitle)

		if videoPos < VideoFadeIn then
			BlendBlack = videoPos / VideoFadeIn
		elseif VideoCurrentDuration <= videoPos + VideoFadeOut then
			BlendBlack = math.min(math.max(0, (VideoCurrentDuration - videoPos) / VideoFadeOut), 1)
		else
			BlendBlack = 1
		end

		if _CScript.S04311465503507541252367102349857039842514(VideoTitle) then
			_CScript.S0440059822092758519006350234985(VideoTitle)
			_EngineFuncs[296](VideoTitle)

			WelcomeDone = _EngineFuncs[357](LUA_ManSave, "SAVE_Get", "WelcomeDone")

			if _CScript.S06961755759766206358600902349857() or WelcomeDone or SkipWelcome then
				VideoState = 6
			else
				VideoState = 4

				_EngineFuncs[359](LUA_ManSave, "SAVE_LocalSet", "WelcomeDone", 1)
			end

			VideoSubState = 0
		end
	end

	if VideoState == 2 and _CScript.S0427097092706268675145110234985703984251(VideoTitle) then
		_FFILocalFuncs[112](VideoTitle, 0)
		_FFILocalFuncs[115](VideoTitle)

		VideoCurrentDuration = _CScript.S0430114641657120388363460234985703984(VideoTitle)
		VideoCurrentSize = _CScript.S043300792042873622743434023498570(VideoTitle)
		VideoState = 3
		VideoSubState = 0
		BlendBlack = 0

		_CScript.S089911207579056319704596023498570(IntroSound, "Play_Sfx_SjLogo_StartScreen")
	end

	if VideoState == 5 then
		local videoPos = _CScript.S0432002568582527070657160234985703984(VideoWelcome)

		if videoPos < VideoFadeIn then
			BlendBlack = videoPos / VideoFadeIn
		elseif VideoCurrentDuration <= videoPos + VideoFadeOut then
			BlendBlack = (VideoCurrentDuration - videoPos) / VideoFadeOut
		else
			BlendBlack = 1
		end

		local skip = false

		if INPUT_IsButtonPressed(1, 2) or INPUT_IsButtonPressed(1, 1) or INPUT_IsButtonPressed(2, 2) or INPUT_IsButtonPressed(2, 1) or INPUT_IsButtonPressed(2, 4) or INPUT_IsButtonPressed(2, 4) or _CScript.S033705302763454753626508023498570398425146325(_CScript.S0339007717250118567479610234985703984251463()) then
			skip = true
		end

		if _CScript.S04311465503507541252367102349857039842514(VideoWelcome) then
			_CScript.S089911207579056319704596023498570(IntroSound, "Stop_Video_Thanks_Closed_Alpha")
			_CScript.S0440059822092758519006350234985(VideoWelcome)
			_EngineFuncs[296](VideoWelcome)
			_EngineFuncs[349]("[LOADING_SCREEN] VideoState = 6")

			VideoState = 6
			VideoSubState = 0
		end
	end

	if VideoState == 4 and _CScript.S0427097092706268675145110234985703984251(VideoWelcome) then
		_FFILocalFuncs[112](VideoWelcome, 0)
		_FFILocalFuncs[115](VideoWelcome)

		VideoCurrentDuration = _CScript.S0430114641657120388363460234985703984(VideoWelcome)
		VideoCurrentSize = _CScript.S043300792042873622743434023498570(VideoWelcome)
		VideoState = 5
		VideoSubState = 0
		BlendBlack = 0

		_CScript.S089911207579056319704596023498570(IntroSound, "Play_Video_Thanks_Closed_Alpha")
	end

	leftFocaleFactor, rightFocaleFactor = _EngineFuncs[454]()

	for Mul = 0, 2 do
		_CScript.S01641708550801850494754502349857039842514()

		for DestB = 0, 1 do
			local FRAMBUFSIZEG = _CScript.S01100492263521379739287002349857039842()
			local Viewport = Vector4(0, 0, FRAMBUFSIZEG.x / (2 - DestB), FRAMBUFSIZEG.y)

			for ViewportC = 0, 1 - DestB do
				_FFILocalFuncs[176](Viewport)

				Viewport = Viewport + Vector4(FRAMBUFSIZEG.x / 2, 0, FRAMBUFSIZEG.x / 2, 0)
				local IPDFactor = 1
				local HeadMat = center_head_mat(_FFILocalFuncs[260](true))
				local EyetMat = _FFILocalFuncs[256](ViewportC) * Matrix() * IPDFactor
				local Focale = _FFILocalFuncs[255](ViewportC)

				if ViewportC == 0 then
					Focale = _FFILocalFuncs[211](Focale, leftFocaleFactor)
				else
					Focale = _FFILocalFuncs[211](Focale, rightFocaleFactor)
				end

				local CameraMat = _FFILocalFuncs[157](EyetMat, HeadMat)

				if DestB == 1 then
					CameraMat = Matrix()
					Focale = Vector4(-2, -1, 2, 1) * 0.5
				end

				local __ProjMo = _FFILocalFuncs[197](Focale, 0, 10000)
				CameraMat.T.z = 1000.299865085438

				if DestB == 0 then
					CameraMat.T.z = CameraMat.T.z * 1.5
				end

				CameraMat = _FFILocalFuncs[153](CameraMat, "Y", 2.1 * Mul)

				_EngineFuncs[322](CameraMat)
				_EngineFuncs[317](Matrix())
				_EngineFuncs[320](__ProjMo)
				_CScript.S020514617049748632360762023498570398425146()

				local Color = Vector4(1, 0.5 + math.cos(_CScript.S09231836102136961342571202349857039() * 0.01) * 0.25, 0.25, 1) * (Blend + 0.001)^0.5

				_CScript.S089301670716120038480552023498570398(0, Vector4(FrameCpounter, FrameCpounter, FrameCpounter, FrameCpounter))

				local SizeL, UVVec = nil
				local yScale = 0.48 * FRAMBUFSIZEG.x / FRAMBUFSIZEG.y

				if VideoState == 1 then
					_CScript.S0891183274272391766701500234985703984(0, VideoLogo)

					SizeL = _CScript.S043300792042873622743434023498570(VideoLogo) * VideoLogoScale * 1.3
					UVVec = Vector4(-SizeL.x, -SizeL.y, SizeL.x, SizeL.y) * 0.125

					if DestB == 1 then
						UVVec.y = UVVec.y * yScale
						UVVec.w = UVVec.w * yScale
					end
				elseif VideoState == 3 then
					_CScript.S0891183274272391766701500234985703984(0, VideoTitle)

					SizeL = _CScript.S043300792042873622743434023498570(VideoTitle) * VideoTitleScale
					UVVec = Vector4(-SizeL.x, -SizeL.y, SizeL.x, SizeL.y) * 0.125

					if DestB == 1 then
						UVVec.y = UVVec.y * yScale
						UVVec.w = UVVec.w * yScale
					end
				elseif VideoState == 5 then
					_CScript.S0891183274272391766701500234985703984(0, VideoWelcome)

					SizeL = _CScript.S043300792042873622743434023498570(VideoWelcome) * VideoWelcomeScale
					UVVec = Vector4(-SizeL.x, -SizeL.y, SizeL.x, SizeL.y) * 0.125

					if DestB == 1 then
						UVVec.y = UVVec.y * yScale
						UVVec.w = UVVec.w * yScale
					end
				elseif VideoState >= 7 then
					_CScript.S0891183274272391766701500234985703984(0, Logo)

					SizeL = _CScript.S043300792042873622743434023498570(Logo) * 4
					SizeL = SizeL * 4096 / SizeL.x
					UVVec = Vector4(-SizeL.x, -SizeL.y, SizeL.x, SizeL.y) * 0.125 + Vector4(0, 1, 0, 1) * 100
					BlendBlack = 1
				end

				_CScript.S089301670716120038480552023498570398(5, Vector4(Blend, _CScript.S09231836102136961342571202349857039(), BlendBlack))

				if UVVec then
					_CScript.S01181055763692645060762502349857(UVVec, ShaderLogo)
				end

				if VideoState >= 7 then
					_CScript.S01181055763692645060762502349857(Vector4(-1, -0.8, 1, 0.8) * 100 - Vector4(0, 1, 0, 1) * 200, ShaderWorm)
				end

				_CScript.S02071769971596940578820602349857039842514()
			end

			_FFILocalFuncs[178]()
		end
	end

	if Blend == 1 then
		FrameCpounter = _CScript.S09231836102136961342571202349857039() - startTime
	end

	_CScript.S00811662285112949213103702349857039842()
	_FFILocalFuncs[241](0)

	return Blend
end

function EnableLoadingScreen()
	LoadingInProgress = true

	_EngineFuncs[353](ThisLua, 0, false)

	Blend = 1
end

function DisableLoadingScreen()
	LoadingInProgress = false
end

function OnUbisoftClubAppClosed()
	UbisoftClubAppClosed = true
end

_EngineFuncs[86](OnUbisoftClubAppClosed)
