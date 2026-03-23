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
math.randomseed(_CScript.S09231836102136961342571202349857039())

MAN_SPAWN = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SPAWN.LUA")
GAME_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
MAN_STAT = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_STAT.LUA")
local FontShaderForDialogBox = _EngineFuncs[292]([[
#define PI 3.14
	float4 C = FETCH_B(tx0,TexCoord);
	float4 color = vector0;
	color.rgb *= (0.3 * cos(4*PI*TexCoord2.y + PI) + 0.7);
	//RETURN(pow(clamp(color,0,1),2.2));
	
	//shine effect
#define SR 6
#define PDIST 4000
#define W 1500
#define COS_DELTA 0.99
#define STRENGTH 0.35
	float time = vector4.r;
	float delta = LocalPos.x/(2*PDIST) + LocalPos.y/PDIST;
	float baseCos = cos(2*PI*(delta - time/W))-COS_DELTA;
	color.rgb += STRENGTH * baseCos/(1-COS_DELTA) * (sign(baseCos) * 0.5 + 0.5);
	//RETURN(pow(clamp(color,0,1),2.2));
	
	// border
#define BS 8
	float Border = 1-clamp(pow(C.g/BS-0.5,6),0,1);
	C.a = C.r;
	C.rgb = C.a-Border*1.0;
	C.a += Border*100;
	C.rgb *= color;
	
	C.rgb = C.bgr;
	RETURN(pow(clamp(C,0,1),2.2));
]], DIALOG_HEADER)
local CoinList = nil
local AvaliableCoin = {}
local UsedCoin = {}
local Timer = 0
local RewardInfos = nil

function CreateMesh(motionName)
	this.MotionStaticMeshObj = _EngineFuncs[272](this.SceneMediaIndex, motionName)

	if this.MotionStaticMeshObj == nil then
		_EngineFuncs[351](string.format("[LD/Graph] Invalid static mesh \"%s\" in fbx \"%s\"", motionName, _EngineFuncs[295](this.SceneMediaIndex)))

		return
	end

	if this.MotionStaticMeshObj >= 0 then
		if not this.MotionStaticID then
			this.MotionStaticID = _EngineFuncs[200](this.SceneMediaIndex, this.MotionStaticMeshObj)

			_CScript.S06100168556463127162657602349857039842514(this.MotionStaticID, 0.8)
			_CScript.S05901583589869485025239402349857039842(this.MotionStaticID, 0.8)
			_CScript.S0606162006387041409085600234985703(this.MotionStaticID, this.NetName)
			_EngineFuncs[241](this.MotionStaticID, 0)
			_EngineFuncs[233](this.MotionStaticID, 4194304)
			OnLuaEnd(function ()
				_CScript.S0519022455702650213672750234985703984(this.MotionStaticID)
			end)
		else
			_CScript.S0473137943608118382736720234985703(this.MotionStaticID, this.SceneMediaIndex, this.MotionStaticMeshObj, _FFILocalFuncs[78]())
		end
	end
end

function PreloadAI(object)
	local coinFbxName = "./DATA/Assets/GPE/Coin/CoinGold.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC"
	CoinFBX = MEDIA_Preload(coinFbxName)
	local HUDcoinFbxName = "./DATA/Assets/GPE/Coin/CoinGold.FBX[HUD:" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC"
	HUDCoinFBX = MEDIA_Preload(HUDcoinFbxName)

	if not CoinFBX or CoinFBX == -1 or CoinFBX == 0 then
		_EngineFuncs[351]("could not load '" .. tostring(coinFbxName) .. "'")
	end

	Coin = MEDIA_Preload("./DATA/ASSETS/UI/Coin.png")
	ManDialogBoxes = MEDIA_Preload(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")

	return MediasToPreload
end

function InitFloor()
	local floorMat = this.Matrix:Clone()
	floorMat.T = floorMat.T + Vector4(0, 300, 0) * _FFILocalFuncs[150](floorMat)
	MotionFloor = _EngineFuncs[202](floorMat.T, Vector4(50000, 50000, 15), true)

	_CScript.S06100168556463127162657602349857039842514(MotionFloor, 0.6)
	_CScript.S0606162006387041409085600234985703(MotionFloor, "floor")
	_EngineFuncs[241](MotionFloor, 0)
	_EngineFuncs[233](MotionFloor, 4194304)

	if this.MotionStaticMeshName then
		if type(this.MotionStaticMeshName) == "string" then
			CreateMesh(this.MotionStaticMeshName)
		elseif type(this.MotionStaticMeshName) == "table" then
			for i, meshname in ipairs(this.MotionStaticMeshName) do
				CreateMesh(meshname)
			end
		end
	end
end

function InitCoin()
	local coinMat = Matrix()
	coinMat.I = 20 * coinMat.I
	coinMat.J = 20 * coinMat.J
	coinMat.K = 20 * coinMat.K
	local CoinColID = _EngineFuncs[272](CoinFBX, "SPHERE_SpaceCoin_COL")

	if not CoinColID then
		_EngineFuncs[351]("SPHERE_SpaceCoin_COL not found in coin fbx(index = ", CoinFBX, ")")
	end

	_FFILocalFuncs[103](CoinFBX, CoinColID, true)
	_EngineFuncs[286](CoinFBX, coinMat)

	CoinList = {}
	local baseCoinID = _EngineFuncs[272](CoinFBX, "GPE_Coin_3D")

	CreateCoinFromObject(baseCoinID)

	if 800 > 1 then
		StartIndex = _EngineFuncs[393](CoinFBX, baseCoinID, 799, false)

		for objectIndex = StartIndex, _CScript.S08081604352425379654006602349857039842514(CoinFBX) - 1 do
			CreateCoinFromObject(objectIndex)
		end
	end

	AvaliableCoin = {}
	UsedCoin = {}

	for coinID, _ in pairs(CoinList) do
		table.insert(AvaliableCoin, coinID)
	end
end

function OnClaimMatchReceived(err, result)
	if err then
		if err.errCode == 22 then
			_EngineFuncs[351]("ONLINE_ClaimMatchReward : match not found on server (errCode 22) ")
		else
			_EngineFuncs[351]("ONLINE_ClaimMatchReward error received ", err)
		end
	end
end

function InitAI(object)
	_EngineFuncs[359](ManDialogBoxes, "MDB_LockMenuOff", "Rewards", true)

	this = object
	RewardInfos = _EngineFuncs[357](GAME_MANAGER, "GetRewardInfos")
	LastMatchID = _EngineFuncs[357](GAME_MANAGER, "GetLastMatchID")

	_EngineFuncs[356](MAN_STAT, "CreateRateMatch", LastMatchID)
	InitNetworkSimple()

	AskAgainCount = 0
	CoinToDrop = {}
	this.SndID = _CScript.S089407029592557573503077023498570398("RewardBase:" .. _CScript.S03770792633994897650922102349857039842514())

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Mus_MatchResult_Lp")
	_CScript.S0593024831158867892691250234985703984(Vector4(0, 0, -200, 0))
	OnLuaEnd(function ()
		_CScript.S0593024831158867892691250234985703984(Vector4(0, 0, 0, 0))
	end)

	local coinColID = _EngineFuncs[272](HUDCoinFBX, "SPHERE_SpaceCoin_COL")

	_FFILocalFuncs[103](HUDCoinFBX, coinColID, true, true)
	_EngineFuncs[377](100, "WaitPlayer")

	AskAgainTimer = 0
end

function setToGold(mediaId, pbr)
	_CScript.S0863045077501208287361270234985703984251(mediaId, 0, Vector4(1, 1, 1, 1))
	_CScript.S0863045077501208287361270234985703984251(mediaId, 1, Vector4(1, 0.8, 0.1, 0))
	_CScript.S0863045077501208287361270234985703984251(mediaId, 2, Vector4(1, 1, 1, 1))
	_CScript.S0863045077501208287361270234985703984251(mediaId, 3, pbr or Vector4(1, 0.2, 0, 0))
end

function WaitPlayer()
	LocalPlayerLUA = _EngineFuncs[352](this.World, 44)

	if LocalPlayerLUA then
		RewardDialogBoxBaseID = CreateNewHUDDialogBox(Vector4(50, 50, -100), 10, nil, true)
		local baseRewardStruct = {
			Class = "TypeGroup",
			VAlign = "bottom",
			Color = Vector4(0, 0, 0, 0)
		}
		BaseRewardStructID = AddHUDDialogBoxElement(baseRewardStruct, RewardDialogBoxBaseID)

		InitCoin()
		InitFloor()

		local mediaId = LUA_GetSceneMediaIndex(LocalPlayerLUA)

		setToGold(mediaId)
		_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "WaitPlayer")
		_EngineFuncs[377](100, "WaitRewardInfos")
	end
end

function WaitRewardInfos()
	RewardInfos = _EngineFuncs[357](GAME_MANAGER, "GetRewardInfos")

	if not RewardInfos then
		if AskAgainTimer > 4000 then
			AskAgainCount = AskAgainCount + 1

			if AskAgainCount <= 1 then
				_EngineFuncs[128]({
					SessionID = _CScript.S065802449859014768061418023498570398(),
					MatchID = LastMatchID
				}, OnClaimMatchReceived)

				AskAgainTimer = 0
			elseif AskAgainCount == 2 then
				_EngineFuncs[351]("[ONLINE] After one more try we did not receive the last match coin reward infos")

				if IsMaster() then
					local nextMap = _EngineFuncs[357](MENUWORLD, "GetLobbyWorld")

					_EngineFuncs[356](GAME_MANAGER, "RestartToMap", nextMap)
				end
			end
		else
			AskAgainTimer = AskAgainTimer + _CScript.S0920048163272665575829650234985703984()
		end
	else
		_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "WaitRewardInfos")
		_EngineFuncs[377](100, "UpdateAI")
	end
end

function UpdateAI()
	UpdateCoinRain()
	UpdateAvaliableCoin()
	UpdateHUDDisplay()
	AddFBXToScene(CoinFBX)
	LIB_Update()
end

function UpdateAvaliableCoin()
	if #UsedCoin > 0 then
		for key, coinID in pairs(UsedCoin) do
			local coin = CoinList[coinID]

			if coin.IsEnabled and (_FFILocalFuncs[65](coin.MotionID):Norm() < 0.1 or _FFILocalFuncs[79](coin.MotionID):Norm() > 10000) then
				table.remove(UsedCoin, key)
				table.insert(AvaliableCoin, coinID)
			end
		end

		if #UsedCoin == 0 then
			_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Sfx_RewardCoinFall_Lp")

			CurrentDropAmount = nil
		end
	end
end

function UpdateHUDDisplay()
	Timer = Timer + _CScript.S0920048163272665575829650234985703984()
	local timePerDisplay = 7500 / (#RewardInfos + 1)
	local wantedRewardID = math.floor(Timer / timePerDisplay) + 1

	if wantedRewardID > #RewardInfos then
		if not HasDisplayedTotalPoints then
			RemoveHUDDialogBoxChildElement(BaseRewardStructID, false, nil, {
				IsSwipe = true,
				Direction = Vector4(1, 0, 0)
			})

			local sum = 0

			for _, infos in pairs(RewardInfos) do
				sum = sum + infos.Points
			end

			local rewardStruct = {
				Class = "TypeGroup_V",
				VAlign = "top",
				Color = Vector4(0, 0, 0, 0)
			}
			TotalStructID = AddHUDDialogBoxElement(rewardStruct, BaseRewardStructID)
			local rewardTextStruct = {
				Class = "TypeText",
				Scale = 0.7,
				Text = LOC("GAME_TOTAL"),
				Color = Vector4(0.9, 0.9, 0.6, 1)
			}
			local rewardStructTextID = AddHUDDialogBoxElement(rewardTextStruct, TotalStructID)
			local coinBaseStruct = {
				Class = "TypeGroup_H",
				VAlign = "center",
				Color = Vector4(0, 0, 0, 0)
			}
			local coinBaseStructID = AddHUDDialogBoxElement(coinBaseStruct, TotalStructID)
			local rewardTextStruct = {
				Class = "TypeText",
				Scale = 0.7,
				Text = sum,
				Color = Vector4(0.9, 0.7, 0, 1)
			}
			local rewardStructTextID = AddHUDDialogBoxElement(rewardTextStruct, coinBaseStructID)
			local coinMatrix = Matrix()

			_EngineFuncs[303](coinMatrix, Vector4(math.pi / 2))

			local coinStruct = {
				Class = "TypeMesh3D",
				Scale = 150,
				Brightness = 0.2,
				FBX = HUDCoinFBX,
				EffectMatrix = coinMatrix,
				ExtendBorder = Vector4(150, 150, 0, 0),
				LightDir = Vector4(0, -1, -1),
				Color = Vector4(1, 1, 1, 1)
			}
			local newElement = AddHUDDialogBoxElement(coinStruct, coinBaseStructID)

			Play3DHUDDialogBoxElementRotate(newElement, math.pi)
			PlayAppearHUDDialogBoxElement(TotalStructID, "Play_Sfx_MatchResult_MessageGainTotal", nil, {
				IsFade = true
			})

			HasDisplayedTotalPoints = true
		elseif Timer > 7500 and (NetProxy.TimeToRestart or IsMaster()) then
			local timeLeft = NetProxy.TimeToRestart and NetProxy.TimeToRestart - _CScript.S06610442268839753174928102349857039842() or 4000
			local textToDisplay = LOC("GAMEFLOW_THANK_FOR_PLAYING", math.max(0, math.floor(timeLeft / 1000)))
			local backToLobbyStruct = {
				Class = "TypeText",
				Scale = 0.3,
				Text = textToDisplay,
				Color = Vector4(0.9, 0.9, 0.6, 1)
			}

			if not BackToLobbyID then
				if IsMaster() then
					NetProxy.TimeToRestart = _CScript.S06610442268839753174928102349857039842() + 4000
				end

				BackToLobbyID = AddHUDDialogBoxElement(backToLobbyStruct, TotalStructID)

				PlayAppearHUDDialogBoxElement(BackToLobbyID, "", nil, {
					IsFade = true
				})
			else
				ChangeHUDDialogBoxElementStruct(BackToLobbyID, backToLobbyStruct)
			end

			if timeLeft <= 0 then
				local nextMap = _EngineFuncs[357](MENUWORLD, "GetLobbyWorld")

				_EngineFuncs[356](GAME_MANAGER, "RestartToMap", nextMap)
			end
		end
	elseif wantedRewardID ~= CurrentRewardID then
		if CurrentRewardID then
			RemoveHUDDialogBoxChildElement(BaseRewardStructID, false, nil, {
				IsSwipe = true,
				Direction = Vector4(1, 0, 0)
			})
		end

		local text = RewardInfos[wantedRewardID].Name .. " ##C970 +" .. RewardInfos[wantedRewardID].Points
		local rewardStruct = {
			Class = "TypeGroup_H",
			Color = Vector4(0, 0, 0, 0)
		}
		local rewardStructID = AddHUDDialogBoxElement(rewardStruct, BaseRewardStructID)
		local rewardTextStruct = {
			Class = "TypeText",
			Scale = 0.5,
			Text = RewardInfos[wantedRewardID].Name,
			Color = Vector4(0.9, 0.9, 0.6, 1)
		}
		local rewardStructTextID = AddHUDDialogBoxElement(rewardTextStruct, rewardStructID)
		local rewardPointsTextStruct = {
			Scale = 0.5,
			Class = "TypeText",
			Text = RewardInfos[wantedRewardID].Points,
			Color = Vector4(0.9, 0.7, 0, 1),
			ExtendBorder = Vector4(50, 0, 0, 0)
		}
		local rewardPointsStructTextID = AddHUDDialogBoxElement(rewardPointsTextStruct, rewardStructID)
		local coinMatrix = Matrix()

		_EngineFuncs[303](coinMatrix, Vector4(math.pi / 2))

		local coinStruct = {
			Class = "TypeMesh3D",
			Scale = 150,
			Brightness = 0.2,
			FBX = HUDCoinFBX,
			EffectMatrix = coinMatrix,
			ExtendBorder = Vector4(150, 150, 0, 0),
			LightDir = Vector4(0, -1, -1),
			Color = Vector4(1, 1, 1, 1)
		}
		local newElement = AddHUDDialogBoxElement(coinStruct, rewardStructID)

		Play3DHUDDialogBoxElementRotate(newElement, math.pi)
		LaunchCoinRain(RewardInfos[wantedRewardID].Points, timePerDisplay / 2)
		PlayAppearHUDDialogBoxElement(rewardStructID, "Play_Sfx_MatchResult_MessageGain", nil, {
			IsFade = false,
			Direction = Vector4(-1, 0, 0)
		})

		CurrentRewardID = wantedRewardID
	end
end

function CreateCoinFromObject(objectID)
	local pos = _EngineFuncs[285](CoinFBX, objectID).T
	local motionID = _EngineFuncs[202](pos, Vector4(5, 0.1, 5))

	_CScript.S057101816236185959385433023498570398425146(motionID, CoinFBX, objectID)
	_EngineFuncs[195](motionID, 0.2)
	_CScript.S0600028349704561422736850234985703984251463(motionID, 0)
	_CScript.S06100168556463127162657602349857039842514(motionID, 0.8)
	_CScript.S05901583589869485025239402349857039842(motionID, 0.9)
	_FFILocalFuncs[75](motionID, 4194304)
	_CScript.S05960996397635075782004002349857039842514632527(motionID, false)

	local coinStruct = {
		Object = objectID,
		MotionID = motionID
	}

	EnableCoin(coinStruct, false)
	table.insert(CoinList, coinStruct)
end

function EnableCoin(coin, isEnabled)
	coin.IsEnabled = isEnabled

	_CScript.S059506694240800257508524023498570398425(coin.MotionID, isEnabled)
	_FFILocalFuncs[103](CoinFBX, coin.Object, not isEnabled)
end

local RainTimer = 0
local NumberOfCoinToDrop = 0

function LaunchCoinRain(numberOfCoinToDrop, timeToDrop)
	RainTimer = 0
	NumberOfCoinToDrop = numberOfCoinToDrop
	TotalNumberOfCoinToDrop = numberOfCoinToDrop
	TimeToDropCoin = timeToDrop

	if #UsedCoin == 0 then
		_CScript.S089911207579056319704596023498570(this.SndID, "Play_Sfx_RewardCoinFall_Lp")
	end
end

function UpdateCoinRain()
	_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_CoinFallReward_Quantity", 100 * math.min(math.max(0, #UsedCoin / 800), 1))

	if NumberOfCoinToDrop > 0 then
		local timeToDropACoin = TimeToDropCoin / TotalNumberOfCoinToDrop
		RainTimer = RainTimer + _CScript.S0920048163272665575829650234985703984()
		local numberOfCoinToDrop = math.floor(RainTimer / timeToDropACoin)
		local droppedCoin = 0

		for i = 1, numberOfCoinToDrop do
			local coinID = table.remove(AvaliableCoin, 1)

			if coinID then
				table.insert(UsedCoin, coinID)

				droppedCoin = droppedCoin + 1
				NumberOfCoinToDrop = NumberOfCoinToDrop - 1
				local coin = CoinList[coinID]
				local coinMat = _FFILocalFuncs[125](Vector4(2 * math.pi * math.random(), 2 * math.pi * math.random(), 2 * math.pi * math.random()))
				coinMat.T = this.Matrix.T + Vector4(0, -200, 0) * _FFILocalFuncs[150](this.Matrix) + math.random() * 300 * Vector4(2 * math.random() - 1, 2 * math.random() - 1, 0):Normalize()
				coinMat.T.z = this.Matrix.T.z + math.random() * 200

				_CScript.S060516042476841237119268023498570398(coin.MotionID, coinMat)
				_CScript.S08550122798525662615856702349857039842514(CoinFBX, coin.Object, coinMat)
				EnableCoin(coin, true)
			end
		end

		RainTimer = RainTimer - droppedCoin * timeToDropACoin
	end
end

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function End()
	if this.SndID then
		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Mus_MatchResult_Lp")
	end

	_EngineFuncs[359](ManDialogBoxes, "MDB_LockMenuOff", "Rewards", false)
end
