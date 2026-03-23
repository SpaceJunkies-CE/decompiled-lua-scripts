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

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

local MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local BalloonInTriggers = {}
local NotValidMotions = {}
local DummyMat, Texture, TextureToReplace = nil
local Score = 0
local CylinderFBX, CylinderTimer, MaxMatrix, MinMatrix, FeedbackEndInfos = nil
local BeamShader = _EngineFuncs[292]([[
	float4 R = FBX_vector0;//float4(0.1, 0.6, 1, 0);
	R.a = 0;
	float f = (1-TexCoord.y);
	R *= 0.15;
	R *= f*f;
	RETURN(R);
]])

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function PreloadAI()
	Texture = MEDIA_Preload("GOALSCORE W:" .. 256 .. " H:" .. 256 .. " B:4 T:0 Z:0 S:0 M:1 [GOALSCORE" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	TextureToReplace = MEDIA_Preload("./DATA/Assets/TextureBank/Colours/00.png")
	CylinderFBX = MEDIA_Preload("./DATA/Assets/WorldSpecific/LockerRoom/Cover_hole_Cylinder_goal.FBX[BALLGOAL" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")
	FontIndex = MEDIA_Preload(Font_ToString(FONTS.Intel_Alternatif))

	return MediasToPreload
end

function InitAI(object)
	this = object
	this.NetworkSimple = true
	this.Restitution = this.Restitution or 0.8

	if this.AllObj then
		for i = 1, _CScript.S08081604352425379654006602349857039842514(this.SceneMediaIndex) - 1 do
			local motionid = _EngineFuncs[200](this.SceneMediaIndex, i)

			if motionid > 0 then
				_CScript.S06100168556463127162657602349857039842514(motionid, 0.9)
				OnLuaEnd(function ()
					_CScript.S0519022455702650213672750234985703984(motionid)
				end)
				_CScript.S0606162006387041409085600234985703(motionid, this.NetName)
				_FFILocalFuncs[75](motionid, 64)

				if this.NoCollision then
					_EngineFuncs[212](motionid, false)
				end
			end
		end
	else
		if not this.MotionStaticMeshName then
			this.MotionStaticMeshName = {}

			for i = 0, _CScript.S08081604352425379654006602349857039842514(this.SceneMediaIndex) - 1 do
				local objName = _EngineFuncs[271](this.SceneMediaIndex, i)

				if string.find(objName, "_COL") then
					table.insert(this.MotionStaticMeshName, objName)
				end
			end
		end

		if type(this.MotionStaticMeshName) == "string" then
			CreateMesh(this.MotionStaticMeshName)
		elseif type(this.MotionStaticMeshName) == "table" then
			for i, meshname in ipairs(this.MotionStaticMeshName) do
				CreateMesh(meshname)
			end
		end
	end

	LIB_Init()
	_EngineFuncs[353](this.LUAMediaIndex, 0, this)
	_FFILocalFuncs[84](this.SceneMediaIndex, 8)

	local dummyID = _EngineFuncs[272](this.SceneMediaIndex, this.GoalDummy)
	DummyMat = _EngineFuncs[285](this.SceneMediaIndex, dummyID)
	CylinderID = _EngineFuncs[272](CylinderFBX, "Cylinder_goal")
	MaxMatrix = DummyMat:Clone()
	MinMatrix = MaxMatrix:Clone()
	MinMatrix.J = MinMatrix.J * 0.001
	MaxMatrix.J = MaxMatrix.J * 1.6

	_FFILocalFuncs[213](CylinderFBX, CylinderID, 4, Vector4(0, 0.5, 0.9, 0))

	ShowCylinderFBX = false

	_CScript.S08620667089072943714790102349857039842514632527(CylinderFBX, CylinderID, BeamShader, Shader_Transp)

	GoalTrigger = _EngineFuncs[178](DummyMat, true, OnEnterTrigger, OnExitTrigger)

	_CScript.S0634015610571084308541210234985703984251(GoalTrigger, Vector4(), Vector4(this.GoalRadius, 10 * this.GoalDepth, this.GoalRadius))
	_EngineFuncs[377](100, "UpdateAI")
	_CScript.S0850075043617289165064050234985703984251(this.SceneMediaIndex, TextureToReplace, Texture)
	_EngineFuncs[377](7, "Render")

	this.SndID = _CScript.S089407029592557573503077023498570398("ObjectSpawner:" .. _CScript.S03770792633994897650922102349857039842514())

	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)
	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.I)
	_EngineFuncs[377](290, "OnGoalReachedMaxScore")

	NetProxy.Score = Score
end

function UpdateAI()
	LIB_Update()

	if FeedbackEndInfos and FeedbackEndInfos.EndTime < _CScript.S06610442268839753174928102349857039842() then
		FeedbackEndInfos = nil

		_EngineFuncs[377](7, "Render")
	end

	UpdateTrigger()

	if CylinderTimer then
		local factor = nil
		local firstPartTime = 0.055

		if CylinderTimer <= firstPartTime then
			factor = math.min(math.max(0, CylinderTimer / firstPartTime), 1)^3
		else
			local maxtime = 550 - firstPartTime
			local realTimer = CylinderTimer - firstPartTime
			factor = (1 - math.min(math.max(0, realTimer / maxtime), 1))^0.3333333333333333
		end

		local newMatrix = _FFILocalFuncs[156](MinMatrix, MaxMatrix, factor)

		_EngineFuncs[286](CylinderFBX, newMatrix)

		CylinderTimer = CylinderTimer + _CScript.S0920048163272665575829650234985703984()

		if CylinderTimer >= 550 then
			ShowCylinderFBX = false
			CylinderTimer = nil
		end
	end

	UpdateNetProxy()

	if ShowCylinderFBX then
		AddFBXToScene(CylinderFBX)
	end
end

function UpdateNetProxy()
	if not IsMaster() then
		return
	end

	NetProxy.Score = Score
	NetProxy.LastScorePos = LastScorePos
	NetProxy.LastScoreSpeed = LastScoreSpeed
end

function OnReceiveData()
	if NetProxy.Score ~= Score then
		Score = NetProxy.Score
		LastScorePos = NetProxy.LastScorePos
		LastScoreSpeed = NetProxy.LastScoreSpeed

		_EngineFuncs[349]("[BALLGOAL] slave score changed")
		OnScoreChanged()
	end
end

function OnEnterTrigger(motionList, luaList)
	for key, motionID in pairs(motionList) do
		if not NotValidMotions[motionID] then
			local lua = luaList[key]

			if lua then
				if not BalloonInTriggers[lua] then
					local cache = _EngineFuncs[352](lua, 0)

					if cache then
						local isABall = _EngineFuncs[352](lua, 0).GivePointsInGoal

						if isABall then
							local scene = LUA_GetSceneMediaIndex(lua)
							local object = _EngineFuncs[357](lua, "this", "Object")
							local motionID = LUA_GetMotionID(lua)
							local netID = _EngineFuncs[352](lua, 2)

							if scene and object then
								BalloonInTriggers[lua] = {
									HasGiveHisPoint = false,
									MotionIds = {},
									MotionID = motionID,
									Scene = scene,
									Object = object,
									NetID = netID
								}
								local pos = _EngineFuncs[285](scene, object).T
							end
						end
					end
				end

				if BalloonInTriggers[lua] then
					BalloonInTriggers[lua].MotionIds[motionID] = true
				end
			end

			if not BalloonInTriggers[lua] then
				NotValidMotions[lua] = true
			end
		end
	end
end

function OnExitTrigger(motionList, luaList)
	for key, motionID in pairs(motionList) do
		local lua = luaList[key]

		if lua and BalloonInTriggers[lua] then
			BalloonInTriggers[lua].MotionIds[motionID] = nil
			local count = 0

			for _, _ in pairs(BalloonInTriggers[lua].MotionIds) do
				count = count + 1
			end

			if count <= 0 then
				BalloonInTriggers[lua] = nil
			end
		end
	end
end

function UpdateTrigger()
	if not IsMaster() or FeedbackEndInfos then
		return
	end

	for lua, infos in pairs(BalloonInTriggers) do
		if not infos.HasGiveHisPoint then
			local mat = _EngineFuncs[285](infos.Scene, infos.Object)
			local pos = mat.T
			local localPos = pos * _FFILocalFuncs[159](DummyMat)
			local radiusVect = localPos:Clone()
			radiusVect.y = 0
			radiusVect.w = 0
			local isIn = math.abs(localPos.y) <= this.GoalDepth and radiusVect:Norm() <= this.GoalRadius
			local goesThrough = false

			if not isIn and infos.LastLocalPos and localPos.y / math.abs(localPos.y) ~= infos.LastLocalPos.y / math.abs(infos.LastLocalPos.y) then
				local u = infos.LastLocalPos
				local v = localPos - infos.LastLocalPos
				local closestFactor = math.min(math.max(0, -(v * u) / (v * v)), 1)
				local closestPoint = (1 - closestFactor) * infos.LastLocalPos + closestFactor * localPos
				goesThrough = closestPoint:Norm() <= this.GoalRadius
			end

			if isIn or goesThrough then
				_EngineFuncs[356](lua, "OnBallPassGoal", _CScript.S06610442268839753174928102349857039842() + 3000)

				Score = Score + 1
				LastScorePos = mat:Clone()
				LastScoreSpeed = _FFILocalFuncs[65](infos.MotionID)
				infos.HasGiveHisPoint = true

				if Score == 3 then
					FeedbackEndInfos = {
						EndTime = _CScript.S06610442268839753174928102349857039842() + 5000,
						NetID = infos.NetID
					}

					_EngineFuncs[387](290, FeedbackEndInfos)
				end

				_EngineFuncs[349]("[BALLGOAL] master score changed")
				OnScoreChanged()
			end

			infos.LastLocalPos = localPos
		end
	end
end

function OnScoreChanged()
	_EngineFuncs[377](7, "Render")

	LastScorePos = LastScorePos or DummyMat
	LastScoreSpeed = LastScoreSpeed or Vector4(0)

	_EngineFuncs[356](MAN_FX, "StartBall", LastScorePos.T:Clone(), LastScoreSpeed:Clone())
	_EngineFuncs[349]("[BALLGOAL]called StartBall ", LastScorePos.T, LastScoreSpeed)
	_CScript.S09070326096332005113306202349857039842514(this.SndID, LastScorePos.T, LastScorePos.I)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_SFX_LobbyQuidditch_Score")

	ShowCylinderFBX = true
	CylinderTimer = 0
end

function OnGoalReachedMaxScore(feedbackEndInfos, isNet)
	_EngineFuncs[349]("[BALLGOAL] reached max score")

	if not isNet then
		feedbackEndInfos.IsVictorious = Score == 3

		_EngineFuncs[156](-1, this.NetID, "OnGoalReachedMaxScore", feedbackEndInfos, true)
	end

	FeedbackEndInfos = feedbackEndInfos

	if IsMaster() then
		Score = 0

		_EngineFuncs[349]("[BALLGOAL] score reset")
	end

	_EngineFuncs[377](7, "Render")
end

function Render()
	_CScript.S01360732760123114066574602349()
	_FFILocalFuncs[178](Texture)
	_FFILocalFuncs[200](true, true, Vector4(0, 0, 0, 1))
	_FFILocalFuncs[173](false, false)
	_FFILocalFuncs[195]()
	UIBackupDefaultFont()
	_CScript.S02081439170481309821005802349857039842514(false, true)
	_CScript.S020514617049748632360762023498570398425146()
	_FFILocalFuncs[16](FontIndex)

	local rect = ToScreen(Vector4(0.5, 0.5, 0.5, 0.5))
	local scale = 1

	_CScript.S018708812555776940187910023498570398(scale, scale)

	if FeedbackEndInfos then
		local textColor = nil
		local text = "ERROR"

		if FeedbackEndInfos.IsVictorious then
			textColor = Vector4(0, 1, 0, 1)
			text = LOC("GOAL_VICTORY")
		else
			textColor = Vector4(1, 0, 0, 1)
			text = LOC("GOAL_DEFEAT")
		end

		local textExtent = _FFILocalFuncs[185](text)
		local wantedWidth = 179.2

		if wantedWidth < textExtent.z then
			scale = wantedWidth / textExtent.z
		end

		_CScript.S018708812555776940187910023498570398(scale, scale)

		local invertedColor = Vector4(textColor.z, textColor.y, textColor.x, textColor.w)

		_FFILocalFuncs[188](rect, invertedColor, tostring(text))

		if scale ~= 1 then
			scale = 1

			_CScript.S018708812555776940187910023498570398(scale, scale)
		end
	else
		local textColor = Vector4(1, 1, 1, 1)
		local invertedColor = Vector4(textColor.z, textColor.y, textColor.x, textColor.w)

		_FFILocalFuncs[188](rect, invertedColor, tostring(Score))
	end

	_CScript.S018708812555776940187910023498570398(1, 1)
	_CScript.S02081439170481309821005802349857039842514(false, false)
	_FFILocalFuncs[178]()
	UIRestoreDefaultFont()
	_CScript.S02071769971596940578820602349857039842514()
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "Render")
end

function ToScreen(vector, scale)
	scale = scale or 1
	local screenVector = vector:Clone()
	screenVector.x = vector.x * 256
	screenVector.y = vector.y * 256
	screenVector.z = vector.z * 256
	screenVector.w = vector.w * 256
	local center = Vector2(screenVector.x + screenVector.z, screenVector.y + screenVector.w) / 2
	local size = Vector2(screenVector.z - screenVector.x, screenVector.w - screenVector.y)
	size = size * scale
	local vectorRet = Vector4(center.x - size.x / 2, center.y - size.y / 2, center.x + size.x / 2, center.y + size.y / 2)

	return vectorRet
end

function CreateMesh(motionName)
	this.MotionStaticMeshObj = _EngineFuncs[272](this.SceneMediaIndex, motionName)

	if this.MotionStaticMeshObj == nil then
		_EngineFuncs[351](string.format("[LD/Graph] Invalid static mesh \"%s\" in fbx \"%s\"", motionName, _EngineFuncs[295](this.SceneMediaIndex)))

		return
	end

	if this.MotionStaticMeshObj >= 0 then
		this.MotionStaticID = _EngineFuncs[200](this.SceneMediaIndex, this.MotionStaticMeshObj)

		if type(this.Restitution) == "string" then
			_EngineFuncs[346](this.TemplateName .. ": Restitution is a number don't need quote")
			_CScript.S06100168556463127162657602349857039842514(this.MotionStaticID, tonumber(this.Restitution))
		else
			_CScript.S06100168556463127162657602349857039842514(this.MotionStaticID, this.Restitution)
		end

		if _CScript.S0570065284999050885572730234985703(this.MotionStaticID) then
			OnLuaEnd(function ()
				_CScript.S0519022455702650213672750234985703984(this.MotionStaticID)
			end)
			_CScript.S0606162006387041409085600234985703(this.MotionStaticID, this.NetName)
			_FFILocalFuncs[75](this.MotionStaticID, 64)
			_CScript.S057101816236185959385433023498570398425146(this.MotionStaticID, this.SceneMediaIndex, this.MotionStaticMeshObj)

			if this.NoCollision then
				_EngineFuncs[212](this.MotionStaticID, false)
			end
		end
	end
end
