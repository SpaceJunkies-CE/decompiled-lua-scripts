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
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")

IsGravity = _CScript.S0012161490807920329185850234985703984251463("gravity")
OBJ_SCALE = IsGravity and 1.5 or 2.5
MAN_VAR = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_VAR.LUA")
CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")
MAN_GAME = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_GAME.LUA")
local UIGauge = [[
	float pi = 3.14;
	//display texture
	float4 result = FETCHCLAMP_B(tx0, TexCoord);
	result.xyzw = pow(result.xyzw, 2.2);
	if (result.a < 0.01) discard;	
	
	//hide with angle from the factor in g
	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	float factor = vector0.r;
	float radius = length(centeredCoord);
	float theta = atan2(-centeredCoord.x,centeredCoord.y);
	theta += ( theta < 0 ) ? 2*pi	: 0;
	float thetaRatio = 1-(theta / (2*pi));
	
	if(factor< thetaRatio)
	{
		discard;
	}
	
	//get the color compressed on g and b
	/*result.r = ((float)(((int)vector0.g)>>8 & 0xFF)) / ((float)0xFF) ;
	result.g = ((float)(((int)vector0.g) & 0xFF)) / ((float)0xFF) ;
	result.b = ((float)(((int)vector0.b)>>8 & 0xFF)) / ((float)0xFF) ;
	result.a = ((float)(((int)vector0.b) & 0xFF)) / ((float)0xFF) ;
	
	//set the alpha with a
	result.a *= vector0.a;
	*/
	
	//set the alpha with a
	result.a = vector0.a;
	
	RETURN(float4(result));
]]

function preloadTemplates()
	if this.GetTplFromWorld then
		this.TemplateToSpawn = _EngineFuncs[357](MAN_VAR, "WorldParameter", "WeaponList")
	end

	TemplateToSpawn = type(this.TemplateToSpawn) == "table" and this.TemplateToSpawn or {
		this.TemplateToSpawn
	}
	this.TemplateToSpawn = nil

	for i, tplname in ipairs(TemplateToSpawn) do
		local tpl = PreloadTemplate(this, tplname, nil, "OnSpawnedObjCreated", "OnSpawnedObjCreated")
		local t = _EngineFuncs[359](this.World, "GetTemplate", tplname)
		local name = t.Objects[1].WeaponID and LOC("WEAPON_NAME_" .. t.Objects[1].WeaponID) or t.Objects[1].FarPulseName
		TemplateToSpawn[i] = {
			tpl = tpl,
			name = name:lower()
		}
	end

	if #TemplateToSpawn > 1 then
		SpawnerName = "Surprise!"
		SurpriseSpawner = true
	else
		SpawnerName = TemplateToSpawn[1] and TemplateToSpawn[1].name or ""
	end
end

function getTemplateToSpawn(id)
	local i = SurpriseSpawner and 1 + (id - 1) % #TemplateToSpawn or 1

	return TemplateToSpawn[i]
end

function shuffle(tbl)
	size = #tbl

	for i = size, 1, -1 do
		local rand = _CScript.S037914944699461331861121023498570(size)
		tbl[rand] = tbl[i]
		tbl[i] = tbl[rand]
	end

	return tbl
end

function PreloadAI(object)
	this = object

	preloadSprites()
	preloadTemplates()

	return MediasToPreload
end

function preloadSprites()
	LoadGauge = MEDIA_Preload(this.GaugeSprite or ".\\DATA\\Assets\\UI\\INTELS\\Intel_Gun\\Icon_Gun_Load_01.png")
	NameSprite = MEDIA_Preload(this.NameSprite or ".\\DATA\\Assets\\UI\\INTELS\\Intel_Gun\\Icon_Gun_SunBlaster.png")
	VoidSprite = MEDIA_Preload(this.VoidSprite or ".\\DATA\\Assets\\UI\\INTELS\\Intel_Gun\\Icon_Gun_LoadCroix.png")
end

function InitAI(object)
	this = object
	ObjectScaleRatio = _EngineFuncs[357](MAN_VAR, "WorldParameter", "WeaponScaleInSpawner") or 1
	this.Radius = this.Radius * ObjectScaleRatio
	this.SndID = _CScript.S089407029592557573503077023498570398("ObjectSpawner:" .. _CScript.S03770792633994897650922102349857039842514())

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.I)
	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)
	_EngineFuncs[356](MANOCCLUSOUND, "OcclusionRegister", this.LUAMediaIndex, this.SndID)

	this.Matrix = _FFILocalFuncs[151](this.Matrix.T)
	this.MotionID = _EngineFuncs[203](this.Matrix.T, this.Radius * 2, true)

	_EngineFuncs[353](-1, 3, this.MotionID)
	_CScript.S0606162006387041409085600234985703(this.MotionID, "Spawner Probe " .. SpawnerName)
	_EngineFuncs[212](this.MotionID, false)
	_FFILocalFuncs[75](this.MotionID, 16384)

	UseCountDown = true
	this.MasterPlayerID = this.MasterPeer

	if this.MasterPeer then
		ShouldStayMaster = true
		this.Master = PID_IsRealLocalPlayer(this.MasterPlayerID)
		this.MasterPeer = PID_GetPeerMaster(this.MasterPlayerID)
	else
		this.Master = _CScript.S0668067580858340218909670234985703984()
	end

	if #TemplateToSpawn > 1 and this.MasterPeer then
		shuffle(TemplateToSpawn)
	end

	this.MasterPeerID = this.MasterPeer or _CScript.S06570930242754117211710902349857039842()

	InitNetworkSimple()

	NoSnapedResponding = false
	NetProxy.NbObjectSpawned = 0
	this.TimeBetweenSpawn = this.TimeBetweenSpawn * 1000
	GaugeFactor = 0
	UIGaugeShader = _EngineFuncs[292](UIGauge)
	local gaugeColor = Vector4(1, 1, 1, 1)
	UIGaugeColor = Vector4(0, bit.lshift(math.min(math.max(0, gaugeColor.x), 1) * 255, 8) + math.min(math.max(0, gaugeColor.y), 1) * 255, bit.lshift(math.min(math.max(0, gaugeColor.z), 1) * 255, 8) + math.min(math.max(0, gaugeColor.w), 1) * 255, 0)

	SetStateNetMode()

	local firstCooldown = (this.FirstCooldown or 0) * 1000

	SetState("Spawner", "Countdown", firstCooldown)
	AddInput("Spawn", Onspawn)
	AddInput("Show", Onshow)
	AddInput("Hide", Onhide)
	OnInputLinked("Spawn", OnSpawnConnected)
	OnInputLinked("Show", OnShowConnected)
	OnInputLinked("Hide", OnHideConnected)
	AddOutput("Grabbed")
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](205, "OnObjectGrabbed")
	_EngineFuncs[159](this.NetID, OnMasterChanged)
end

function UpdateAI()
	this.Master = _CScript.S06640856874094908125333102349857039842(this.NetID)
	OBJ_SPWN_StandBy = StandByThis_Lod(this.Matrix.T, this.Radius * 1.5)

	StateUpdate.Spawner()
	updateSpawnObj()
	UpdateFeedbacks()
end

function DrawEditor()
	local name = "Spawner\n" .. SpawnerName
	local pos = this.Matrix.T:Clone()
	local dist = GetDirFromCamera(pos):Norm()

	Draw2DText(pos, name, _FFILocalFuncs[203](), false, Vector4())
	drawCircle(pos, dist, NameSprite, _FFILocalFuncs[203](), false)
end

function Renew()
	if SurpriseSpawner and IsInStates("Spawner", "WaitToBeGrabbed") then
		destroyObjInSpawner()
	end

	SetState("Spawner", "WaitToBeGrabbed")
end

function OnSpawnConnected()
	UseCountDown = false
end

function Onspawn()
	if this.Master then
		_EngineFuncs[349]("##C399[ObjSpwn]##C999", SpawnerName .. "." .. this.NetID, "- On Spawn -")
		Renew()
	end
end

function OnShowConnected()
	SetState("Spawner", "Hidden")

	UseCountDown = false
end

function Onshow()
	if this.Master then
		_EngineFuncs[349]("##C399[ObjSpwn]##C999", SpawnerName .. "." .. this.NetID, "- On Show -")
		Renew()
	end
end

function OnHideConnected()
	AutoHide = true
end

function Onhide()
	if this.Master then
		_EngineFuncs[349]("##C399[ObjSpwn]##C999", SpawnerName .. "." .. this.NetID, "- On Hide -")

		if IsInStates("Spawner", "WaitToBeGrabbed") then
			destroyObjInSpawner()
		end

		SetState("Spawner", "Hidden")
	end
end

function HiddenEnter()
	IsHidden = true
end

function HiddenUpdate()
	SpawnerApparitionTimer = 0
	IsHidden = false
end

function CountdownEnter(timeBetweenSpawn)
	if UseCountDown then
		NetProxy.timeNextSpawn = _CScript.S06610442268839753174928102349857039842() + (timeBetweenSpawn or this.TimeBetweenSpawn)

		_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_PickUp_Loading")
	end
end

function CountdownUpdate()
	if UseCountDown then
		local timeBeforeNextSpawn = math.max(0, NetProxy.timeNextSpawn - _CScript.S06610442268839753174928102349857039842())
		GaugeFactor = timeBeforeNextSpawn / this.TimeBetweenSpawn

		_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_PickUp_Loading_Time", 100 * GaugeFactor)

		if this.Master and timeBeforeNextSpawn == 0 and not isaPlayerInSpawner() then
			SetState("Spawner", "WaitToBeGrabbed")
		end
	else
		GaugeFactor = 1
	end
end

function CountdownExit()
	if UseCountDown then
		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_UI_PickUp_Loading")
	end
end

function WaitToBeGrabbedEnter()
	if not UseCountDown then
		IsHidden = false
	end

	if this.Master then
		spawnNewObj()
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_PickUp_Available")

	WaitForObjectNotReady = 5000
end

function WaitToBeGrabbedUpdate()
	if this.Master then
		local obj = getObjInSpawner()
		local grabbed = obj and obj.state >= 4

		if not obj or grabbed then
			if grabbed then
				TrackObjGrabbed(obj)
			end

			if AutoHide then
				SetState("Spawner", "Hidden")
			else
				SetState("Spawner", "Countdown")
			end
		end
	end
end

function WaitToBeGrabbedExit()
	CallOutput("Grabbed")
end

CreatedObjs = {
	dummy = {
		netID = "dummy",
		name = "Unknown",
		state = 1
	}
}

function getObjInSpawner()
	return NetProxy.ObjInSpawnerNetId and CreatedObjs[NetProxy.ObjInSpawnerNetId]
end

function OnMasterChanged()
	local isMaster = _CScript.S06640856874094908125333102349857039842(this.NetID)

	if isMaster and IsInStates("Spawner", "WaitToBeGrabbed") then
		_EngineFuncs[349]("##C399[ObjSpwn]##C999", SpawnerName .. "." .. this.NetID, "Master Now")

		local obj = getObjInSpawner()

		if obj and obj.state == 1 then
			NetProxy.ObjInSpawnerNetId = nil
		end
	end
end

function spawnNewObj()
	NetProxy.NbObjectSpawned = NetProxy.NbObjectSpawned + 1
	local tplToSpawn = getTemplateToSpawn(NetProxy.NbObjectSpawned)

	InstanciateTemplateNet(this.World, tplToSpawn.tpl, this.Matrix)

	NetProxy.ObjInSpawnerNetId = "dummy"

	_EngineFuncs[349]("##C399[ObjSpwn]##C999", SpawnerName .. "." .. this.NetID, "- ASK CREATION - " .. tplToSpawn.name)
end

function destroyObjInSpawner()
	local obj = getObjInSpawner()

	if obj then
		_EngineFuncs[349]("##C399[ObjSpwn]##C999", SpawnerName .. "." .. this.NetID, "- ASK DESTROY -", obj.name .. "." .. obj.netID, obj.NetName or "")

		if obj.state ~= 1 then
			_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", obj.sceneID)
		end

		NetProxy.ObjInSpawnerNetId = nil
	end
end

function updateSpawnObj()
	local obj = getObjInSpawner()

	if obj and obj.state ~= 1 then
		updateScale(obj)

		if obj.state == 2 then
			displayInSpawner(obj)
		elseif obj.state >= 4 and obj.scale < 1.01 then
			restoreObj(obj)
		end

		for _, o in pairs(CreatedObjs) do
			if o.state ~= 1 and hasBeenCreatedBefore(o.creationOrder, obj.creationOrder) then
				restoreObj(o, true)
			end
		end
	end
end

function hasBeenCreatedBefore(o1, o2)
	local m1 = o1 % 8
	local m2 = o2 % 8

	if m1 == m2 then
		return o1 < o2
	else
		return m2 == _CScript.S064917547925152843603234023498570398425(this.NetID)
	end
end

local VERTICAL = Vector4(0, 0, 1)

function displayInSpawner(obj)
	local objCenter = _FFILocalFuncs[78](obj.motionID) * _FFILocalFuncs[61](obj.motionID)
	local pos = _FFILocalFuncs[79](obj.motionID) + this.Matrix.T - objCenter
	pos = pos + Vector4(0, 0, 5) * math.sin(obj.phase + _CScript.S09231836102136961342571202349857039() * 0.001 * math.pi * 2 * 0.3)

	_CScript.S06081242284398273149606002349857039842(obj.motionID, pos)

	local mat = _FFILocalFuncs[78](obj.motionID)
	mat = _FFILocalFuncs[122](mat, mat.K, VERTICAL)

	_CScript.S060516042476841237119268023498570398(obj.motionID, mat)
	_CScript.S058202966575216521117465023498570398425146325(obj.motionID, Vector4(0, 0, math.pi * 2 * 0.2, 0))

	local lpos = this.Matrix.T:Clone()
	local dir = GetDirFromCamera(lpos)
	lpos = lpos + this.Radius * dir:Normalize(true)
	lpos.w = this.Radius * 2
	local ratio = math.min(1, dir:Norm() / 500) * TONEMAP_GetSoftStat() * 20

	AddFastLight(2, lpos, _FFILocalFuncs[203]() * ratio, Vector4(), true)
end

function updateScale(obj)
	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local s = 0.85^dtfactor
	local scale = obj.state == 2 and OBJ_SCALE * ObjectScaleRatio or 1
	obj.scale = _CScript.S026414473385570074520150023498(scale, obj.scale, s)

	_CScript.S061217402718069490757081023498570398425146325(obj.motionID, obj.visualTransform * obj.scale)
end

function OnSpawnedObjCreated(sceneID, lua, creationOrder)
	local motionID = LUA_GetMotionID(lua)
	local mediaId = LUA_GetSceneMediaIndex(lua)
	local weaponId = _EngineFuncs[357](lua, "this", "WeaponID")
	local name = weaponId and LOC("WEAPON_NAME_" .. weaponId) or _EngineFuncs[357](lua, "this", "FarPulseName")
	local netID = LUA_GetNetID(lua)
	local visualTransform = _FFILocalFuncs[69](motionID)
	local sceneID = _EngineFuncs[357](lua, "this", "SceneId")

	_EngineFuncs[356](lua, "NET_SetReplicationFrozen", true)
	_EngineFuncs[356](lua, "EASYGRAB_switch", false)
	_EngineFuncs[356](lua, "SetNoSnapResponding", false)
	_CScript.S06021366987231127570825502349857039842514632(motionID, Vector4())
	_CScript.S058202966575216521117465023498570398425146325(motionID, Vector4())
	_EngineFuncs[212](motionID, false)
	_EngineFuncs[210](motionID, false)
	_EngineFuncs[180](motionID, false)

	local obj = {
		state = 2,
		scale = 0,
		name = name:lower(),
		creationOrder = creationOrder,
		mediaId = mediaId,
		visualTransform = visualTransform,
		lua = lua,
		sceneID = sceneID,
		motionID = motionID,
		phase = _CScript.S038008516405868987927969023498() * math.pi * 2,
		netID = netID,
		weaponId = weaponId
	}

	_EngineFuncs[349]("##C399[ObjSpwn]##C999", SpawnerName .. "." .. this.NetID, "- CREATED -", obj.name .. "." .. obj.netID, obj.NetName or "")

	CreatedObjs[netID] = obj

	_EngineFuncs[359](this.World, "WORLD_AI_OnLuaDestroy", lua, "OnObjDestroyed", obj)

	if this.Master then
		NetProxy.ObjInSpawnerNetId = netID
	end

	if not Tracked then
		Tracked = true

		if not SurpriseSpawner then
			local timer = _EngineFuncs[357](MAN_GAME, "GetGameParams")
			timer = timer and timer.MatchMaxTime or nil

			if timer then
				TRACK_SendTag("weapon.spawner", {
					weaponId = weaponId,
					spawnerId = this.NetID,
					nb = math.floor(timer / this.TimeBetweenSpawn)
				})
			end
		end
	end
end

function restoreObj(obj, delete)
	if obj.state ~= 5 then
		_EngineFuncs[349]("##C399[ObjSpwn]##C999", SpawnerName .. "." .. this.NetID, "- RESTORE ", obj.name .. "." .. obj.netID, obj.NetName or "")

		local lua = obj.lua
		local motionID = obj.motionID

		_EngineFuncs[356](lua, "NET_SetReplicationFrozen", false)
		_EngineFuncs[356](lua, "SetNoSnapResponding", true)
		_CScript.S061217402718069490757081023498570398425146325(motionID, obj.visualTransform)
		_EngineFuncs[212](motionID, true)
		_EngineFuncs[210](motionID, true)
		_EngineFuncs[180](motionID, true)

		obj.state = 5

		if delete then
			CreatedObjs[obj.netID] = nil
		end
	end
end

function setBackInSpawn(obj)
	_EngineFuncs[349]("##C399[ObjSpwn]##C999", SpawnerName .. "." .. this.NetID, "- BACK TO SPAWNER -", obj.name .. "." .. obj.netID, obj.NetName or "")

	obj.state = 2
	local lua = obj.lua
	local motionID = obj.motionID

	_CScript.S060516042476841237119268023498570398(motionID, this.Matrix)
	_EngineFuncs[356](lua, "NET_SetReplicationFrozen", true)
	_EngineFuncs[356](lua, "SetNoSnapResponding", false)
	_CScript.S06021366987231127570825502349857039842514632(motionID, Vector4())
	_CScript.S058202966575216521117465023498570398425146325(motionID, Vector4())
	_EngineFuncs[212](motionID, false)
	_EngineFuncs[210](motionID, false)
	_EngineFuncs[180](motionID, false)
end

function OnObjDestroyed(obj)
	_EngineFuncs[349]("##C399[ObjSpwn]##C999", SpawnerName .. "." .. this.NetID, "- DESTROYED -", obj.name .. "." .. obj.netID, obj.NetName or "")

	CreatedObjs[obj.netID] = nil
end

function IsGrabForbidden()
	return false
end

function IsHandInteraction()
	local obj = getObjInSpawner()

	if obj and obj.state == 2 then
		return _EngineFuncs[359](obj.lua, "IsHandInteraction")
	end
end

function isInteractionPrio()
	return IsInStates("Spawner", "WaitToBeGrabbed")
end

function GetHandInteractions(handmat, handwantedmat, handside, isGrabbedByOtherHand, col, sceneToMotion)
	local obj = getObjInSpawner()

	if obj and obj.state == 2 then
		local objpos = _FFILocalFuncs[79](obj.motionID)
		local dir = handmat.T - objpos
		local rayQ = _FFILocalFuncs[57](objpos, dir:Normalize(true), dir:Norm(), 1, 64)
		local result = _EngineFuncs[182](false)[rayQ]
		local isWall = result and #result > 0

		if not isWall then
			local interactions = _EngineFuncs[359](obj.lua, "GetHandInteractions", handmat, handwantedmat, handside, isGrabbedByOtherHand, obj.motionID, sceneToMotion)

			for _, interaction in ipairs(interactions) do
				interaction.params.lua = obj.lua
				interaction.params.col = obj.motionID
			end

			return interactions
		end
	end
end

function OnHandContact(side, playerLUA)
	local obj = getObjInSpawner()

	if obj and obj.state == 2 then
		_EngineFuncs[384](obj.lua, "NET_SetMasterPrio", 5)
	end
end

function OnObjectGrabbed(grabbed, lua, handside, motionID, _, tryingtograb, grabberLUA)
	local obj = getObjInSpawner()

	if obj and motionID == obj.motionID then
		obj.grabberLUA = grabberLUA

		_EngineFuncs[156](-1, this.NetID, "doObjGrabbed", obj.netID, grabbed, tryingtograb)
		doObjGrabbed(obj.netID, grabbed, tryingtograb)
	end
end

function doObjGrabbed(netId, grabbed, tryingtograb)
	local obj = CreatedObjs[netId]

	if obj then
		if grabbed and obj.state < 5 then
			_EngineFuncs[349]("##C399[ObjSpwn]##C999", SpawnerName .. "." .. this.NetID, tryingtograb and "- GRABBING -" or "- GRABBED -", obj.name .. "." .. obj.netID, obj.NetName or "")

			obj.state = tryingtograb and 3 or 4
		elseif obj.state == 3 then
			setBackInSpawn(obj)
		end
	end
end

TextRot = 0
CircleScale = 1

function UpdateFeedbacks()
	local dt = _CScript.S0920048163272665575829650234985703984()
	local dtfactor = dt * 90 / 1000
	local pos = this.Matrix.T:Clone()
	local dir = GetDirFromCamera(pos)
	local dist = dir:Norm()
	local isSpawned = IsInStates("Spawner", "WaitToBeGrabbed")
	local color = _FFILocalFuncs[203]()
	color.w = 0.3 * math.min(math.max(0, (dist - 500) / 1000), 1)
	local scale = isSpawned and 1 or 0.7
	CircleScale = _CScript.S026414473385570074520150023498(scale, CircleScale, 0.9^dtfactor)

	if SpawnerApparitionTimer then
		color.w = color.w * math.min(math.max(0, SpawnerApparitionTimer / 200), 1)
		SpawnerApparitionTimer = SpawnerApparitionTimer + _CScript.S0920048163272665575829650234985703984()
	end

	if not IsHidden then
		local speed = math.min(math.max(0, (dist - 400) / 600), 1) * 0.025
		TextRot = TextRot + dt * math.pi * 0.002 * speed
		local up = _FFILocalFuncs[125](dir:Normalize() * TextRot) * Vector4(0, 0, 1, 1)

		drawCircle(pos, dist, NameSprite, color, true, nil, CircleScale, up)
	end

	local timeBeforeNextSpawn = math.max(0, NetProxy.timeNextSpawn - _CScript.S06610442268839753174928102349857039842())
	local ObjS = getObjInSpawner()

	SetBotInfoNav(_CScript.S03770792633994897650922102349857039842514(), pos, 6, _CScript.S03770792633994897650922102349857039842514(), timeBeforeNextSpawn / 1000, ObjS and ObjS.weaponId or 100)

	if not isSpawned and UseCountDown then
		color.w = 0.3 * math.min(math.max(0, (dist - 200) / 300), 1)
		UIGaugeColor.x = 1 - GaugeFactor
		UIGaugeColor.w = color.w

		drawCircle(pos, dist, LoadGauge, UIGaugeColor, true, UIGaugeShader, CircleScale * 0.95)
		drawCircle(pos, dist, VoidSprite, color, true, nil, 1)
	end
end

function drawCircle(pos, dist, sprite, color, ztest, shader, scale, up)
	local r2 = this.Radius^2
	local d = r2 / dist
	local ra2 = r2 - d^2

	if ra2 >= 0 then
		local ra = math.sqrt(ra2)
		local da = dist - d
		pos.w = 50 * ra / da
		pos.w = pos.w * (scale or 1)

		Draw2DSprite(pos, sprite, color, ztest, up, shader)
	end
end

function GetDirFromCamera(pos)
	local cam = _EngineFuncs[352](this.World, 10)

	return cam.T - pos
end

function isaPlayerInSpawner()
	local isaPlayer = true

	if OBJSP_query and _CScript.S09170199977691478543139802349857039842() <= OBJSP_query.validTill then
		local result = _EngineFuncs[181](OBJSP_query.list)
		isaPlayer = result ~= nil and next(result) ~= nil
	end

	OBJSP_query = {
		list = {
			_FFILocalFuncs[46](this.Matrix.T, this.Radius, 1, 4)
		},
		validTill = _CScript.S09170199977691478543139802349857039842() + OBJ_SPWN_StandBy + 1
	}

	return isaPlayer
end

function TrackObjGrabbed(obj)
	if obj.grabberLUA then
		TRACK_SendTag("weapon.pickup", {
			playerPos = this.Matrix.T,
			weaponId = obj.weaponId,
			spawnerId = this.NetID,
			pID = LUA_GetPlayerID(obj.grabberLUA)
		})
	end
end
