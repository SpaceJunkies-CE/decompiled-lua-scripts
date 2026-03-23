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
dofile(".\\LUA\\INPUTS_HEADER.LUA")

MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local DbCardIcons = dofile(".\\DATA\\DATABASES\\DB_CardIcons.lua").DbElements
local DbCardBackgrounds = dofile(".\\DATA\\DATABASES\\DB_CardBackgrounds.lua").DbElements
local Width = 1024
local Height = 256

function GetPlatform()
	if _CScript.S097514829923711943842848023498570() == 6 then
		return 2
	else
		return 1
	end
end

function PreloadAI()
	CardTexture = {}
	PlatformIcon = {
		MEDIA_Preload("./DATA/Assets/UI/CrossPlatformIcon.png")
	}

	for peer = 0, 5 do
		CardTexture[peer] = MEDIA_Preload("W:" .. Width .. " H:" .. Height .. " B:4 T:0 Z:0 S:0 M:1 C:FF000000 [CARD_" .. peer .. "] VOID")
	end

	FontNameIndex = MEDIA_Preload(Font_ToString(FONTS.TheCrew_80_Bold))
end

function InitAI()
	this = {
		NetName = "MAN_CARD"
	}
	this.NetID = _FFILocalFuncs[32](this.NetName)
	CardsInfos = {}
	CardToRender = {}
	PlayerPose = {}

	math.randomseed(_CScript.S09231836102136961342571202349857039())

	SoloMode = _EngineFuncs[357](MAN_NET, "SoloMode")

	if SoloMode then
		NetRdy = true
	else
		_EngineFuncs[377](267, "OnPlayerRegistred")
		_EngineFuncs[168](OnSpectatorJoinSession)
	end

	_EngineFuncs[377](245, "OnPlayerSpawn")
	_EngineFuncs[377](265, "OnSaveReady")
	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](264, "OnLanguageChange")
end

function UpdateAI()
	if _CScript.S034708515391092310624239023498570398425146(220) then
		CardDisplayed = not CardDisplayed
	end

	if _CScript.S034708515391092310624239023498570398425146(74) then
		SavePose()
	end

	if CardDisplayed then
		local dialog = {
			Scale = 1,
			Id = "ManCard",
			Class = "TypeGroup_V",
			MatrixOffset = _FFILocalFuncs[151](Vector4(0, 0, -600)) * 0.7,
			SubContents = {},
			ExtendBorder = Vector4(100, 100, 0, 0) * 1
		}

		for pid, tex in pairs(CardTexture) do
			table.insert(dialog.SubContents, {
				Class = "TypeImage",
				Image = tex
			})
		end

		ADD_DialogBox(dialog)
	end
end

function CreateCardTexture(pid)
	CardToRender[pid] = true

	_EngineFuncs[377](7, "Render", 1)
end

local FontShader = _EngineFuncs[292]([[
	float4 ReturnColor = FETCH_B(tx0,TexCoord).w * vector0.bgra;
	/*if (ReturnColor.a > 0.1)
	{
		ReturnColor = 1;
		ReturnColor.rgba *= vector0.bgra;
		ReturnColor.a = 1;
	}
	else
	{
		discard;
	}*/
    RETURN(ReturnColor);
]])
local ImageShader = _EngineFuncs[292]([[
	float4 result = pow(FETCHCLAMP_B(tx0, TexCoord),2.2);
	result.rgba *= vector0.rgba;
	//result.a = 1;
	RETURN(result);
]])

function ToScreen(vector)
	vectorRet = vector:Clone()
	vectorRet.x = vector.x * Width
	vectorRet.y = vector.y * Height
	vectorRet.z = vector.z * Width
	vectorRet.w = vector.w * Height

	return vectorRet
end

function InitRender()
	for pid, texture in ipairs(CardTexture) do
		_CScript.S02071769971596940578820602349857039842514()
		_FFILocalFuncs[178](texture)
		_FFILocalFuncs[195]()
		_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 1))
	end

	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "InitRender")
end

function OnMapLoaded()
	SendCardIfReady()

	for pid, _ in pairs(CardsInfos) do
		CreateCardTexture(pid)
	end
end

function OnLanguageChange()
	for pid, _ in pairs(CardsInfos) do
		CreateCardTexture(pid)
	end
end

function Render()
	if _CScript.S0421012323750561136601410234985703984251463() and _CScript.S0698069154485937693892070234985703() then
		local displayRank = not _EngineFuncs[357](MENUWORLD, "IsCurrentWorldLobby")
		displayRank = false

		_CScript.S020514617049748632360762023498570398425146()
		_CScript.S02081439170481309821005802349857039842514(false, true)

		for pid, _ in pairs(CardToRender) do
			_FFILocalFuncs[178](CardTexture[pid])
			_FFILocalFuncs[195]()
			_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 1))
			_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
			_CScript.S0891183274272391766701500234985703984(0, CardsInfos[pid].BG_Index)
			_CScript.S01181055763692645060762502349857(ToScreen(Vector4(0, 0, 1, 1)), ImageShader)
			_CScript.S0891183274272391766701500234985703984(0, CardsInfos[pid].Icon_Index)
			_CScript.S01181055763692645060762502349857(ToScreen(Vector4(0, 0, 0.25, 1)), ImageShader)

			if PlatformIcon[CardsInfos[pid].Platform] then
				_CScript.S0891183274272391766701500234985703984(0, PlatformIcon[CardsInfos[pid].Platform])

				local x = 0.85
				local y = 0.7
				local s = 0.07
				local w = x + s
				local h = y + s * 4

				_CScript.S01181055763692645060762502349857(ToScreen(Vector4(x, y, w, h)), ImageShader)
			end

			_FFILocalFuncs[16](FontNameIndex)
			_CScript.S018708812555776940187910023498570398(1, 1)

			local sizes = _FFILocalFuncs[184](FontNameIndex, CardsInfos[pid].Name)
			local maxSize = (Width - Height) * 0.92
			local scale = maxSize / sizes.z
			scale = math.max(0.3, math.min(1.2, scale))

			_CScript.S018708812555776940187910023498570398(scale, scale)
			DRW_OutLinedText(ToScreen(Vector4(0.27, 0.12 + scale * 0.18, 0, 0)), CardsInfos[pid].Name)
			_CScript.S018708812555776940187910023498570398(0.625, 0.625)

			if displayRank then
				if CardsInfos[pid].Elo and CardsInfos[pid].Rank ~= 0 then
					DRW_OutLinedText(ToScreen(Vector4(0.27, 0.9, 0, 0)), "##S060" .. LOC("CARD_RANK") .. "  " .. CardsInfos[pid].Rank .. " / " .. LOC("CARD_PTS") .. "  " .. CardsInfos[pid].Elo)
				else
					DRW_OutLinedText(ToScreen(Vector4(0.27, 0.9, 0, 0)), "##S060" .. LOC("CARD_HIDDEN_RANK"))
				end
			elseif CardsInfos[pid].Lvl then
				DRW_OutLinedText(ToScreen(Vector4(0.27, 0.85, 0, 0)), "##S060" .. LOC("CARD_LVL") .. "  " .. CardsInfos[pid].Lvl)
			end
		end

		_CScript.S02081439170481309821005802349857039842514(false, false)

		if _CScript.S0422116440983058901552820234985703984251463252() then
			_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "Render")

			CardToRender = {}
		end
	end
end

function DRW_OutLinedText(pos, text)
	local outline = 4
	text = text or ""

	_FFILocalFuncs[189](pos + Vector4(outline, -outline), Vector4(0, 0, 0, 1), text, FontShader)
	_FFILocalFuncs[189](pos + Vector4(outline, outline), Vector4(0, 0, 0, 1), text, FontShader)
	_FFILocalFuncs[189](pos + Vector4(-outline, outline), Vector4(0, 0, 0, 1), text, FontShader)
	_FFILocalFuncs[189](pos + Vector4(-outline, -outline), Vector4(0, 0, 0, 1), text, FontShader)
	_FFILocalFuncs[189](pos, Vector4(1, 1, 1, 1), text, FontShader)
end

function SetCard(pid, cardInfos)
	_EngineFuncs[349](string.format("[MAN_CARD] SetCard mypeer %s, mypid:%s, card pid:%s , bg:%s, ico:%s", _CScript.S06470345929670131697729902349857039842(), PID_GetRealLocalPlayerID(), pid, cardInfos and cardInfos.Background, cardInfos and cardInfos.Icon))

	CardsInfos[pid] = cardInfos
	CardsInfos[pid].BG_Index = _CScript.S04260337395015127791801002349857(DbCardBackgrounds[CardsInfos[pid].Background].TexturePath)
	CardsInfos[pid].Icon_Index = _CScript.S04260337395015127791801002349857(DbCardIcons[CardsInfos[pid].Icon].TexturePath)

	CreateCardTexture(pid)
end

function GetCardTexture(pid)
	return CardTexture[pid]
end

function SendCardIfReady(pid)
	pid = pid or PID_GetRealLocalPlayerID()

	if PID_IsRealLocalPlayer(pid) then
		if not NetRdy or not SaveRdy or not pid then
			return
		end

		MyCardInfos = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "PlayerCard") or {}
		MyCardInfos.Background = MyCardInfos.Background or 1
		MyCardInfos.Icon = MyCardInfos.Icon or 1
		MyCardInfos.Name = _FFILocalFuncs[30]()
		MyCardInfos.Platform = GetPlatform()
		local playerLvlInfos = _EngineFuncs[352](WORLDIA, 36)

		if playerLvlInfos then
			MyCardInfos.Lvl = playerLvlInfos.Lvl
		else
			MyCardInfos.Lvl = nil
		end

		if _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "Ranked") then
			MyCardInfos.Elo, MyCardInfos.Rank = _EngineFuncs[357](MAN_SAVE, "GetElo")
		else
			MyCardInfos.Elo = nil
			MyCardInfos.Rank = nil
		end

		SetCard(pid, MyCardInfos)
		_EngineFuncs[156](-1, this.NetID, "SetCard", PID_GetRealLocalPlayerID(), MyCardInfos)

		local pose = _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "Pose")

		SetPose(pid, pose)
	else
		local cardInfos = {
			Background = math.random(115) + 1,
			Icon = 121,
			Name = _EngineFuncs[357](PLAYER_MANAGER, "GetPlayer", pid).Name or "",
			Platform = 1,
			Elo = 100,
			Rank = 666
		}

		SetCard(pid, cardInfos)
	end
end

function OnSaveReady()
	SaveRdy = true

	SendCardIfReady()
end

function OnPlayerSpawn(pid, lua)
	if PID_IsMaster(pid) and not PID_IsRealLocalPlayer(pid) then
		SendCardIfReady(pid)
	end
end

function OnPlayerRegistred(playerID)
	_EngineFuncs[349]("[MAN_CARD] OnPlayerRegistred", playerID)

	if PID_IsMaster(playerID) then
		NetRdy = true

		SendCardIfReady(playerID)
	else
		SendCardIfReady()
	end
end

function OnSpectatorJoinSession(peer)
	_EngineFuncs[349](string.format("[MAN_CARD] OnPlayerJoinSession mypeer:%s, card peer:%s , bg:%s, ico:%s", PID_GetRealLocalPlayerID(), peer, MyCardInfos.Background, MyCardInfos.Icon))
	_EngineFuncs[156](peer, this.NetID, "SetCard", PID_GetRealLocalPlayerID(), MyCardInfos)
end

function SetBackground(BG_RankInRessource)
	MyCardInfos.Background = BG_RankInRessource

	SetCard(PID_GetRealLocalPlayerID(), MyCardInfos)
end

function SetIcon(Icon_RankInRessource)
	MyCardInfos.Icon = Icon_RankInRessource

	SetCard(PID_GetRealLocalPlayerID(), MyCardInfos)
end

function GetCardInfos()
	return MyCardInfos
end

function UpdateCardNetworked()
	_EngineFuncs[356](MAN_SAVE, "SAVE_Set", "PlayerCard", MyCardInfos)
	_EngineFuncs[156](-1, this.NetID, "SetCard", PID_GetRealLocalPlayerID(), MyCardInfos)
end

function SetPose(pid, pose, merge, isnet)
	if merge then
		for _, bone in ipairs(pose) do
			table.insert(PlayerPose[pid], bone)
		end
	else
		PlayerPose[pid] = pose
	end

	if not isnet then
		SendPose(PID_GetRealLocalPlayerID(), pose)
	end
end

function SendPose(pid, pose)
	local poseChunck = {}
	local merge = false

	if pose then
		for i, bone in ipairs(pose) do
			table.insert(poseChunck, bone)

			if i % 10 == 0 then
				_EngineFuncs[156](-1, this.NetID, "SetPose", pid, poseChunck, merge, true)

				merge = true
				poseChunck = {}
			end
		end
	end

	_EngineFuncs[156](-1, this.NetID, "SetPose", pid, poseChunck, merge, true)
end

function SavePose()
	Pose = {}
	local mediaIndex = _EngineFuncs[352](WORLDIA, 44)
	mediaIndex = mediaIndex and _EngineFuncs[357](mediaIndex, "this", "SceneMediaIndex")
	local nbBone = _CScript.S08081604352425379654006602349857039842514(mediaIndex) - 1

	for objRank = 1, nbBone do
		local mat = _FFILocalFuncs[97](mediaIndex, objRank)
		local quat = _FFILocalFuncs[136](mat)
		local trl = mat.T:Clone()

		table.insert(Pose, {
			Obj = _EngineFuncs[271](mediaIndex, objRank),
			Quat = {
				quat.x,
				quat.y,
				quat.z
			}
		})
	end

	_EngineFuncs[356](MAN_SAVE, "SAVE_LocalSet", "Pose", Pose)
	SetPose(PID_GetRealLocalPlayerID(), Pose)
end

function SetSavedPosTo(mediaIndex, pid)
	local poses = PlayerPose[pid]

	if poses then
		for i, pose in ipairs(poses) do
			local objRank = _EngineFuncs[272](mediaIndex, pose.Obj)

			if objRank then
				local tr = _FFILocalFuncs[97](mediaIndex, objRank).T
				local quat = pose.Quat
				quat = Vector4(quat[1], quat[2], quat[3], 0)
				quat = _FFILocalFuncs[128](quat)
				local mat = _FFILocalFuncs[152](quat)
				mat.T = tr

				_CScript.S0856056368962943671936970234985703984251(mediaIndex, objRank, mat)
			end
		end
	end
end
