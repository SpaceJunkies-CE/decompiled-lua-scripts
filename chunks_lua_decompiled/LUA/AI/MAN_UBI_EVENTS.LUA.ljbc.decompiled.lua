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
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")

TextureWidth = 512
TextureRatio = 1.7777777777777777
FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
News = {}
NewsPos = {}

function LogOutD(...)
	_EngineFuncs[345](1, "##C02F[MAN_UBI_EVENTS] ", ..., "##C999")
end

GAME_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")

function OnMapLoaded(parameters)
	News = {}
	NewsPos = {}
	GameMode = _EngineFuncs[357](GAME_MANAGER, "GetGamemode")
	NextNewsID = nil

	if GameMode == "LOBBY" then
		local text = LOC("UBI_NEWS_DEFAULT")
		CurrentNewsIDX = nil

		_CScript.S070212138080157577566938023498570398425146()
		_EngineFuncs[377](7, "Render")

		ClearRT = true
	end
end

function OnWorldDestroy()
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "Render")
end

function PreloadAI()
	TextureHeight = TextureWidth / TextureRatio
	FontIndex = MEDIA_Preload(Font_ToString(FONTS.DialogBox))
	TempBackground = MEDIA_Preload("./DATA/Assets/Mathieu/TempTexture_UbiNews.png")
	RenderTarget = MEDIA_Preload("W:" .. TextureWidth .. " H:" .. TextureHeight .. " B:4 T:0 Z:0 M:1 [UBINEWS" .. _CScript.S03770792633994897650922102349857039842514() .. "_A] VOID")

	return MediasToPreload
end

function OnGameNews(Result, Data)
	local isValid = not Result

	if isValid then
		local c = #News

		for i = 1, c do
			local news = News[i]

			if news.newsId == Data.newsId then
				return
			end
		end

		if Data.mediaURL ~= nil and Data.mediaURL ~= "" then
			local URL = Data.mediaURL .. ".INET"
			Data.Media = _CScript.S04260337395015127791801002349857(URL)
		else
			News.Media = nil
		end

		table.insert(News, Data)
		table.insert(NewsPos, 0)

		if IsMaster() and NextNewsID == nil then
			SetNextNews(Data.newsId)
		elseif not IsMaster() and FirstNews ~= nil and Data.newsId == FirstNews.ID then
			local pos = FirstNews.Position - (_CScript.S06610442268839753174928102349857039842() - FirstNews.NetTime) * 0.001 * SPEED

			SetCurrentNews(FirstNews.ID, pos)

			FirstNews = nil
		end
	end
end

function InitAI()
	_EngineFuncs[85](OnGameNews)
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](263, "OnWorldDestroy")
	_EngineFuncs[377](264, "OnLanguageChanged")
	_EngineFuncs[170](OnPlayerJoin)

	this = {
		NetName = "UbiEvents_Manager"
	}

	InitNetworkSimple()
end

function OnPlayerJoin(peer)
	if IsMaster() and CurrentNewsIDX ~= nil and News[CurrentNewsIDX] ~= nil then
		local currentNewsID = News[CurrentNewsIDX].newsId
		local currentNewsPos = NewsPos[CurrentNewsIDX]

		_EngineFuncs[156](peer, this.NetID, "InitFirstNews", currentNewsID, currentNewsPos, _CScript.S06610442268839753174928102349857039842())
	end
end

function GetCurrentNewsData(PeerID)
	if IsMaster() and CurrentNewsIDX ~= nil and News[CurrentNewsIDX] ~= nil then
		local currentNewsID = News[CurrentNewsIDX].newsId
		local currentNewsPos = NewsPos[CurrentNewsIDX]

		_EngineFuncs[156](PeerID, this.NetID, "InitFirstNews", currentNewsID, currentNewsPos)
	end
end

function OnLanguageChanged()
	LOC_CleanCache()

	GameMode = _EngineFuncs[357](GAME_MANAGER, "GetGamemode")

	if GameMode == "LOBBY" then
		local text = LOC("UBI_NEWS_DEFAULT")

		OnGameNews(false, {
			newsId = "DefaultNews",
			body = text
		})
		_CScript.S070212138080157577566938023498570398425146()
	end
end

function UpdateAI()
	if IsMaster() and TimerNextNews > 0 then
		TimerNextNews = TimerNextNews - _CScript.S0920048163272665575829650234985703984()

		if TimerNextNews <= 0 then
			SetCurrentNews(NextNewsID)

			TimerNextNews = -1
		end
	end
end

local FontShader = _EngineFuncs[292]([[
	float4 sample = FETCH_B(tx0, TexCoord);
	float4 R = vector0.bgra;
	R.a = sample.r;
	//R.rgb *= vector0.x;
    RETURN(R);
]])
local QuadShader = _EngineFuncs[292]([[
	float4 sample = FETCH_B(tx0, TexCoord);
	sample.rgb *= vector0.x;
	RETURN(sample);
]])

function ToScreen(vector2, w, h)
	vectorRet = Vector4()
	vectorRet.x = vector2.x * w
	vectorRet.y = vector2.y * h

	return vectorRet
end

SPEED = 0.2

function IsMaster()
	return _CScript.S064917547925152843603234023498570398425(this.NetID) == _CScript.S06470345929670131697729902349857039842()
end

NextNewsID = nil
TimerNextNews = -1

function SetNextNews(ID)
	NextNewsID = ID
	CurrentNewsIDX = nil
	TimerNextNews = 3500
end

FirstNews = nil

function InitFirstNews(ID, Position, NetTime)
	FirstNews = {
		ID = ID,
		Position = Position,
		NetTime = NetTime
	}
end

function SetCurrentNews(ID, Position)
	local c = #News

	for i = 1, c do
		local news = News[i]

		if news.newsId == ID then
			CurrentNewsIDX = i
			News[CurrentNewsIDX].RepetCount = 1
			NewsPos[CurrentNewsIDX] = Position or 1.25

			if IsMaster() then
				_EngineFuncs[156](-1, this.NetID, "SetCurrentNews", ID)
			end
		end
	end
end

CurrentNewsIDX = nil

function SetCurrentNewsIDX(IDX)
	if CurrentNewsIDX then
		News[CurrentNewsIDX].IsCurrentNews = false
	end

	CurrentNewsIDX = IDX
	News[CurrentNewsIDX].IsCurrentNews = true
	News[CurrentNewsIDX].RepetCount = 1
	NewsPos[CurrentNewsIDX] = 1.25
end

function GetTexture()
	return RenderTarget
end

function Render()
	if ClearRT == true then
		ClearRT = false

		_FFILocalFuncs[178](RenderTarget)
		_FFILocalFuncs[200](true, false, Vector4(0, 0, 0, 1))
	end

	if not CurrentNewsIDX then
		return
	end

	local news = News[CurrentNewsIDX]

	if news then
		_FFILocalFuncs[178](RenderTarget)
		_FFILocalFuncs[200](true, false, Vector4(0, 0, 0, 1))
		_FFILocalFuncs[195]()
		_CScript.S020404203148888902198902023498570398425146325()
		_FFILocalFuncs[16](FontIndex)
		_CScript.S018708812555776940187910023498570398(1, 1)

		news.body = news.body or ""
		news.RepetCount = news.RepetCount or 1
		local bodyExtent = _FFILocalFuncs[185](news.body)
		NewsPos[CurrentNewsIDX] = NewsPos[CurrentNewsIDX] - _CScript.S0920048163272665575829650234985703984() * 0.001 * SPEED
		local newsPos = NewsPos[CurrentNewsIDX]
		local pos = NewsPos[CurrentNewsIDX] * TextureWidth
		local limit = -bodyExtent.z - 0.5 * TextureWidth
		local limit2 = -bodyExtent.z
		local mult = 1

		if NewsPos[CurrentNewsIDX] > 1 then
			mult = (1.25 - NewsPos[CurrentNewsIDX]) / 0.25
		else
			mult = math.min(math.max(0, (pos - limit) / (limit2 - limit)), 1)
			mult = mult * mult * mult
		end

		if pos < limit then
			if news.RepetCount > 1 then
				NewsPos[CurrentNewsIDX] = 1.25
				news.RepetCount = news.RepetCount - 1
			elseif IsMaster() then
				local nextNewsIDX = CurrentNewsIDX + 1

				if nextNewsIDX > #News then
					nextNewsIDX = 1
				end

				local nextNewsID = News[nextNewsIDX].newsId

				SetNextNews(nextNewsID)
			end
		end

		_CScript.S0891183274272391766701500234985703984(0, news.Media or TempBackground)
		_CScript.S089301670716120038480552023498570398(0, Vector4(mult))
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, TextureWidth, TextureHeight), QuadShader)
		_FFILocalFuncs[189](ToScreen(Vector2(newsPos, 0.12), TextureWidth, TextureHeight), Vector4(1, 1, 1, 1), news.body, FontShader)
		_CScript.S018708812555776940187910023498570398(1, 1)
		_FFILocalFuncs[178]()
	end
end
