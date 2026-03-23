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

local PlayerSceneMediaIndex, Hand = nil
CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")

function NET_LogOut(...)
	_EngineFuncs[347]("[LIB_NETWORK]", _CScript.S06610442268839753174928102349857039842(), this.NetName, ...)
end

function InitNetworkSimple()
	this.NetID = _FFILocalFuncs[32](this.NetName, this.MasterPeerID)

	_EngineFuncs[158](this.NetID, OnSendDataSimpleLib)
	_EngineFuncs[157](this.NetID, OnReceiveDataSimpleLib)

	NetProxy = _EngineFuncs[161](this.NetID)

	_EngineFuncs[353](-1, 2, this.NetID)

	if this.Master ~= nil and this.MasterPeerID == nil then
		_EngineFuncs[351]("LIB_NETWORK: this.Master is no more used for network, use this.MasterPeerID instead", this.NetName)
	end
end

function OnReceiveDataSimpleLib(...)
	OnReceiveData(...)
end

function OnSendDataSimpleLib(...)
	OnSendData(...)
end

function InitNetwork()
	if this.NetworkSimple then
		InitNetworkSimple()

		return
	end

	this.NetID = _FFILocalFuncs[32](this.NetName, this.MasterPeerID)

	_EngineFuncs[353](-1, 2, this.NetID)
	_EngineFuncs[158](this.NetID, OnSendDataLib)
	_EngineFuncs[157](this.NetID, OnReceiveDataLib)

	NetProxy = _EngineFuncs[161](this.NetID)
	NetProxy.Matrix = _FFILocalFuncs[78](this.MotionID)
	NetProxy.AngularSpeed = _FFILocalFuncs[63](this.MotionID)
	NetProxy.LinearSpeed = _FFILocalFuncs[65](this.MotionID)

	if this.Master ~= nil and this.MasterPeerID == nil then
		_EngineFuncs[351]("LIB_NETWORK: this.Master is no more used for network, use this.MasterPeerID instead", this.NetName, this.Master, this.MasterPeerID)
	end

	MasterTime = -1
	this.MasterPrio = 0
	NetProxyChange = {}
	SpecialReplicatedVar = {}
	SnapedBone = -1
	SnapedResponding = false
	NoSnapedResponding = true
	SnapedLocalMat = Matrix()
	SnapedLocalMatTarget = Matrix()
	FirstReceive = true
	NetProxy.ReplicationFrozen = false
	OnHandGrabbedAI = OnHandGrabbed
	OnHandGrabbed = OnHandGrabbedLib
	OnHandUngrabAI = OnHandUngrab
	OnHandUngrab = OnHandUngrabLib

	if not OnDamageAI then
		OnDamageAI = OnDamage
		OnDamage = OnDamageLib
	end

	ForceMax = 1000

	AddCallbackOnNetProxyChange(OnHideChange, "NetHide")
	_EngineFuncs[159](this.NetID, NET_OnChangeMaster)
end

function SetDeadReconingMaxForce(maxforce)
	ForceMax = maxforce
end

function NET_OnChangeMaster()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) and SnapRegister then
		_EngineFuncs[376](this.LUAMediaIndex, "ApplySnap")

		SnapRegister = false
	end
end

function OnReceiveData(ObjectID, SentTime)
	return
end

function OnSendData(ObjectID)
	return
end

function SetNoSnapResponding(respondingFlag)
	NoSnapedResponding = respondingFlag
end

function NET_SetReplicationFrozen(Frozen)
	if Frozen or _CScript.S06640856874094908125333102349857039842(this.NetID) then
		NetProxy.ReplicationFrozen = Frozen
	end
end

function NET_CheckMaster(prio)
	if NetProxy.MasterPrio == nil then
		return
	end

	if NetProxy.MasterPrio < prio then
		_EngineFuncs[160](this.NetID)
		NET_LogOut("AskMaster", prio, NetProxy.MasterPrio)
	elseif prio == 0 and NetProxy.MasterPrio == 0 then
		local camera = _EngineFuncs[352](CAMERALUA, 0)
		local dist = (_FFILocalFuncs[79](this.MotionID) - camera.CameraMat.T):Norm()

		if NetProxy.DistToMaster / dist > 1.2 then
			_EngineFuncs[160](this.NetID)
			NET_LogOut("AskMaster", prio, NetProxy.DistToMaster, dist)
		end
	end
end

function NET_SetMasterPrio(prio)
	if this.MasterPrio < prio then
		this.MasterPrio = prio

		if not _CScript.S06640856874094908125333102349857039842(this.NetID) then
			NET_CheckMaster(prio)
		end
	end
end

function CenterOfMassFromGlobalMatrix(MotionID, globalMatrix)
	local matrix = globalMatrix:Clone()

	if not _CScript.S05690214918219963317751702349857039(MotionID) then
		local centerOfMass = _FFILocalFuncs[61](MotionID)
		matrix.T = centerOfMass * matrix
	end

	return matrix
end

function GlobalFromCenterOfMassMatrix(MotionID, centerOfMassMatrix)
	local matrix = centerOfMassMatrix:Clone()

	if not _CScript.S05690214918219963317751702349857039(MotionID) then
		local centerOfMass = _FFILocalFuncs[61](MotionID)
		local offset = Vector4(-centerOfMass.x, -centerOfMass.y, -centerOfMass.z, 1)
		matrix.T = offset * matrix
	end

	return matrix
end

function OnReceiveDataLib(ObjectID, SentTime, ...)
	if next(NetProxy) == nil then
		return
	end

	MasterTime = SentTime
	local currentTime = _CScript.S06610442268839753174928102349857039842()

	if type(MasterTime) == "table" then
		NET_LogOut("table!", MasterTime, ObjectID, _EngineFuncs[295](MasterTime[1]), _FFILocalFuncs[80](ObjectID[1]), ...)
	end

	if MasterTime > 15000 and currentTime < MasterTime - 50 then
		_EngineFuncs[346](string.format("[Online] Network time desync: sent at %s, current time %s, diff %sms", math.floor(MasterTime + 0.5), math.floor(currentTime + 0.5), math.floor(MasterTime - currentTime + 0.5)))
	end

	if NetProxy.SnapedBone and (FirstReceive or NetProxy.SnapedNetID ~= SnapedNetID or NetProxy.SnapedBone ~= SnapedBone or NetProxy.SnapedBone ~= -1 and NetProxy.Matrix ~= SnapedLocalMat) then
		local boneJustChanged = NetProxy.SnapedNetID ~= SnapedNetID or NetProxy.SnapedBone ~= SnapedBone
		SnapedNetID = NetProxy.SnapedNetID
		SnapedLua = -1

		if NetProxy.SnapedBone ~= -1 then
			SnapedLua = _EngineFuncs[162](SnapedNetID)

			if SnapedLua then
				if not SnapRegister then
					_EngineFuncs[377](179, "ApplySnap")

					SnapRegister = true

					NET_LogOut(_CScript.S06610442268839753174928102349857039842(), "snap ", this.NetName, SnapedNetID, lua, SnapedScene)
				end

				SnapedBone = NetProxy.SnapedBone
				SnapedScene = LUA_GetSceneMediaIndex(SnapedLua)

				if boneJustChanged then
					SnapedLocalMat = _FFILocalFuncs[78](this.MotionID) * _FFILocalFuncs[159](_EngineFuncs[285](SnapedScene, SnapedBone))

					if (SnapedLocalMat.T - NetProxy.Matrix.T):Norm() > 100 then
						SnapedLocalMat = NetProxy.Matrix
					end
				end

				SnapedLocalMatTarget = NetProxy.Matrix
				FirstReceive = false

				_EngineFuncs[212](this.MotionID, SnapedResponding)
				RegisterDestroy(SnapedLua)
			end
		else
			if SnapRegister then
				_EngineFuncs[376](this.LUAMediaIndex, "ApplySnap")

				SnapRegister = false

				NET_LogOut(_CScript.S06610442268839753174928102349857039842(), "unsnap ", this.NetName, SnapedNetID, lua, SnapedScene)
			end

			UnregisterDestroy()

			SnapedBone = NetProxy.SnapedBone
			SnapedScene = nil
			SnapedLua = nil

			if FirstReceive then
				FirstReceive = false
			else
				_EngineFuncs[212](this.MotionID, NoSnapedResponding)
			end

			NET_LogOut("Unsnap")
		end
	end

	if NetProxy.ReplicationFrozen then
		return
	end

	if NetProxy.SnapedBone == -1 then
		local currentMatrix = CenterOfMassFromGlobalMatrix(this.MotionID, _FFILocalFuncs[78](this.MotionID))
		local masterMatrix = CenterOfMassFromGlobalMatrix(this.MotionID, NetProxy.Matrix)
		local pos = currentMatrix.T:Clone()
		currentMatrix = _FFILocalFuncs[156](currentMatrix, masterMatrix, 0.5)
		currentMatrix.T = pos

		_CScript.S060516042476841237119268023498570398(this.MotionID, GlobalFromCenterOfMassMatrix(this.MotionID, currentMatrix))

		if not _CScript.S05690214918219963317751702349857039(this.MotionID) then
			if not NetProxy.AngularSpeed then
				NET_LogOut(this.NetName, NetProxy)
				_EngineFuncs[351]("Contactez BenjaminB ou Joel, merci (sauvez ce log)")
			end

			_CScript.S058202966575216521117465023498570398425146325(this.MotionID, NetProxy.AngularSpeed)
			_CScript.S06021366987231127570825502349857039842514632(this.MotionID, NetProxy.LinearSpeed)
		end
	end

	CheckProxyChange()
	ReceiveSpecialVar()
	OnReceiveData(ObjectID, SentTime)

	if ChangeMasterAllowed then
		NET_CheckMaster(this.MasterPrio)
	else
		ChangeMasterAllowed = true
	end

	this.MasterPrio = 0
end

function DeadReconing()
	if MasterTime == -1 then
		return
	end

	if NetProxy.ReplicationFrozen then
		return
	end

	if NetProxy.SnapedBone == -1 then
		local NextTime = _CScript.S06610442268839753174928102349857039842() + _CScript.S0920048163272665575829650234985703984()

		if not NetProxy.LinearSpeed then
			NET_LogOut(this.NetName, NetProxy)
			_EngineFuncs[351]("Contactez BenjaminB ou Joel, merci (sauvez ce log)")
		end

		local speed = NetProxy.LinearSpeed * (NextTime - MasterTime) * 0.001
		speed.w = 0
		local currentMatrix = CenterOfMassFromGlobalMatrix(this.MotionID, _FFILocalFuncs[78](this.MotionID))
		local masterMatrix = CenterOfMassFromGlobalMatrix(this.MotionID, NetProxy.Matrix)
		local NextEstimatedPos = masterMatrix.T + speed
		local dist = NextEstimatedPos - currentMatrix.T
		local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
		local wantedSpeed = dist * dt
		local deltaSpeed = _FFILocalFuncs[65](this.MotionID) - wantedSpeed
		local force = deltaSpeed * -1
		local forceNorm = force:Norm()

		if ForceMax < forceNorm then
			local newMatrix = masterMatrix:Clone()
			newMatrix.T = newMatrix.T + NetProxy.LinearSpeed * (_CScript.S06610442268839753174928102349857039842() - MasterTime) * 0.001

			_CScript.S06081242284398273149606002349857039842(this.MotionID, GlobalFromCenterOfMassMatrix(this.MotionID, newMatrix).T)
			_CScript.S06021366987231127570825502349857039842514632(this.MotionID, NetProxy.LinearSpeed)

			return false
		else
			_CScript.S047612984649855711111966023498570398425146325(this.MotionID, force * _CScript.S0539084186795617733575830234985703(this.MotionID))
		end
	else
		SnapedLua = _EngineFuncs[162](SnapedNetID)

		if SnapedLua then
			SnapedScene = LUA_GetSceneMediaIndex(SnapedLua)
		end

		local dtBlendFactor = math.min(_CScript.S0920048163272665575829650234985703984() / 1000 * 15, 1)
		SnapedLocalMat = _FFILocalFuncs[156](SnapedLocalMat, SnapedLocalMatTarget, dtBlendFactor)

		_CScript.S06021366987231127570825502349857039842514632(this.MotionID, Vector4())
		_CScript.S058202966575216521117465023498570398425146325(this.MotionID, Vector4())
	end

	return true
end

function ApplySnap()
	local done, err = pcall(function ()
		_CScript.S060516042476841237119268023498570398(this.MotionID, SnapedLocalMat * _EngineFuncs[285](SnapedScene, SnapedBone))
		_CScript.S064510697623937144222452023498570398425(this.MotionID)
		_EngineFuncs[286](this.SceneMediaIndex)
	end)

	if not done then
		_EngineFuncs[351]("[GPP]Snap Error: SnapedScene=", SnapedScene, ", SnapedBone=", SnapedBone, " NetName=", this.NetName, err)
	else
		_EngineFuncs[286](this.SceneMediaIndex)
	end
end

function OnSendDataLib(ObjectID, keepMaster, notUsed)
	if notUsed then
		_EngineFuncs[351]("OnSendDataLib does not support new parameters")
	end

	MasterTime = _CScript.S06610442268839753174928102349857039842()

	if not NetProxy.ReplicationFrozen then
		if SnapedBone == -1 then
			_CScript.S05591219885325263864156502349857039842514632(NetProxy.Matrix, this.MotionID)

			if not _CScript.S05690214918219963317751702349857039(this.MotionID) then
				_CScript.S05570097009862530419120502349857039842514632527848199(NetProxy.AngularSpeed, this.MotionID)
				_CScript.S0558155429105697700405030234985703984251463252784819(NetProxy.LinearSpeed, this.MotionID)
			end
		else
			NetProxy.Matrix = SnapedLocalMat
		end
	end

	NetProxy.MasterPrio = this.MasterPrio

	if this.MasterPrio == 0 then
		InplaceV = InplaceV or Vector4()
		cameraT = cameraT or Vector4()

		_CScript.S0265160546098593674828000234985703984251463252784(cameraT)
		_CScript.S0560049903662056738870280234985703984251463252(InplaceV, this.MotionID)
		_CScript.S03221697636299790087514202349857039842514(InplaceV, cameraT)

		local dist = InplaceV:Norm()

		if dist < 5000 then
			NetProxy.DistToMaster = math.exp(math.floor(3 * math.log(dist) + 0.5) / 3)
		else
			NetProxy.DistToMaster = 5000
		end
	else
		NetProxy.DistToMaster = 100
	end

	if not keepMaster then
		this.MasterPrio = 0
	end

	NetProxy.SnapedNetID = SnapedNetID
	NetProxy.SnapedBone = SnapedBone

	if not NetProxy.ReplicationFrozen then
		OnSendData(ObjectID)
		UpdateProxyChange()
		SendSpecialVar()
	end

	FirstReceive = true
end

function SetSnapedBone(bone, mat, peer, proxy, time)
	NetProxy.ReplicationFrozen = false

	NET_LogOut("SetSnapedBone" .. this.NetID)

	local lua3c = _EngineFuncs[357](this.World, "WORLD_AI_GetLuaFromNetNameWithoutMapID", tostring(peer) .. ":MAINCHARACTER:ROOT")
	SnapedScene = LUA_GetSceneMediaIndex(lua3c)
	SnapedBone = bone
	SnapedLocalMat = mat

	if proxy then
		for k, v in pairs(proxy) do
			NetProxy[k] = v
		end

		OnReceiveDataLib(this.NetID, time)
	end
end

function SuperSetSnapedBone(bone, mat, snapedNetID)
	NetProxy.ReplicationFrozen = false

	if bone ~= SnapedBone then
		NET_LogOut(_CScript.S06610442268839753174928102349857039842(), "SuperSetSnapedBone", this.NetName, this.NetID, SnapedNetID, SnapedScene, SnapedBone, bone, _CScript.S06470345929670131697729902349857039842(), _CScript.S06640856874094908125333102349857039842(this.NetID))
	end

	SnapedBone = bone or -1

	if bone == -1 then
		SnapedLocalMat = nil
		SnapedNetID = nil
		SnapedLua = nil
		SnapedScene = nil
	else
		SnapedLocalMat = mat
		SnapedNetID = snapedNetID
		SnapedLua = _EngineFuncs[162](SnapedNetID)
		SnapedScene = LUA_GetSceneMediaIndex(SnapedLua)
	end

	OnSendDataLib(this.NetID, true)
end

function GetWearer()
	if SnapedBone == -1 then
		return nil
	end

	return SnapedLua
end

function IsGrabForbidden()
	if this.NetID == nil then
		return false
	end

	return SnapedBone ~= -1 and not _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function OnHandGrabbedLib(handside, objMotionID, handMotionID, lua3c, trying, ...)
	if not LUA_IsFlagPresent(-1, 128) then
		local playerSceneMediaIndex = LUA_GetSceneMediaIndex(lua3c)

		if not PlayerSceneMediaIndex then
			Hand = {}
			PlayerSceneMediaIndex = playerSceneMediaIndex
			Hand[1] = _EngineFuncs[272](PlayerSceneMediaIndex, "BB_L_Hand")
			Hand[2] = _EngineFuncs[272](PlayerSceneMediaIndex, "BB_R_Hand")
		elseif playerSceneMediaIndex ~= PlayerSceneMediaIndex then
			PlayerSceneMediaIndex = playerSceneMediaIndex
			Hand[1] = _EngineFuncs[272](PlayerSceneMediaIndex, "BB_L_Hand")
			Hand[2] = _EngineFuncs[272](PlayerSceneMediaIndex, "BB_R_Hand")
		end

		SuperSetSnapedBone(Hand[handside], _FFILocalFuncs[78](objMotionID) * _FFILocalFuncs[159](_EngineFuncs[285](PlayerSceneMediaIndex, Hand[handside])), LUA_GetNetID(lua3c))
	end

	if OnHandGrabbedAI then
		return OnHandGrabbedAI(handside, objMotionID, handMotionID, lua3c, trying, ...)
	end
end

function OnHandUngrabLib(...)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		SuperSetSnapedBone(-1, nil)

		if OnHandUngrabAI then
			return OnHandUngrabAI(...)
		end
	end
end

function OnDamageLib(...)
	if OnDamageAI then
		return OnDamageAI(...)
	end
end

function CheckProxyChange()
	for i, val in ipairs(NetProxyChange) do
		local newVal = NetProxy[val.Var]

		if val.Save ~= newVal then
			val.CB(val.Save, newVal)

			val.Save = newVal
		end
	end
end

function UpdateProxyChange()
	for i, val in ipairs(NetProxyChange) do
		val.Save = NetProxy[val.Var]
	end
end

function AddCallbackOnNetProxyChange(func, var)
	local val = {
		CB = func,
		Save = NetProxy[var],
		Var = var
	}

	table.insert(NetProxyChange, val)
end

function SendSpecialVar()
	for i, val in ipairs(SpecialReplicatedVar) do
		local value = _G[val.Var]

		if val.SaveLocal ~= value then
			val.SaveLocal = value
			local newval = val.GetNetID(value)
			NetProxy[val.ProxyVar] = newval
			val.SaveProxy = newval
		end
	end
end

function ReceiveSpecialVar()
	for i, val in ipairs(SpecialReplicatedVar) do
		local value = NetProxy[val.ProxyVar]

		if val.SaveProxy ~= value then
			val.SaveProxy = value
			local newval = val.GetValue(value)
			local oldval = _G[val.Var]
			_G[val.Var] = newval
			val.SaveLocal = newval

			if val.CB then
				val.CB(oldval, newval)
			end
		end
	end
end

function GetNetIDFromLua(lua)
	return LUA_GetNetID(lua)
end

function GetNetIDFromMotion(motion)
	return GetNetIDFromLua(_CScript.S053800167471736753394882023498570(motion))
end

function GetMotionFromNetID(netid)
	return LUA_GetMotionID(_EngineFuncs[162](netid))
end

function OnHideChange()
	_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, not NetProxy.NetHide)
end

function NET_HideMe(hide)
	if NetProxy.NetHide ~= hide then
		NetProxy.NetHide = hide

		_EngineFuncs[356](this.World, "WORLD_AI_DisplayScene", this.SceneId, not hide)
	end
end

function AddSpecialReplicatedVar(var, vartype, cb)
	local val = {
		Var = var,
		ProxyVar = var .. "_NetID",
		CB = cb
	}

	if vartype == 1 then
		val.GetNetID = GetNetIDFromLua
		val.GetValue = _EngineFuncs[162]
	elseif vartype == 0 then
		val.GetNetID = GetNetIDFromMotion
		val.GetValue = GetMotionFromNetID
	end

	table.insert(SpecialReplicatedVar, val)
end

LIB_AddToInit(InitNetwork, 1)

function RegisterDestroy(lua)
	if lua ~= LuaRegistredOnDestroy then
		if LuaRegistredOnDestroy then
			UnregisterDestroy()
		end

		LuaRegistredOnDestroy = lua

		NET_LogOut("RegisterDestroy:", LuaRegistredOnDestroy)
		_EngineFuncs[356](this.World, "WORLD_AI_OnLuaDestroy", LuaRegistredOnDestroy, "NET_OnPlayerDestroyed")
	end
end

function UnregisterDestroy()
	if LuaRegistredOnDestroy then
		_EngineFuncs[356](this.World, "WORLD_AI_UnregisterOnLuaDestroy", LuaRegistredOnDestroy, "NET_OnPlayerDestroyed")
		NET_LogOut("UnregisterDestroy:", LuaRegistredOnDestroy)

		LuaRegistredOnDestroy = nil
	end
end

function NET_OnPlayerDestroyed()
	NET_LogOut("DESTROY")
	_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", this.SceneId)
end

function NET_CheckGoodPrio(prio)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) and prio ~= this.MasterPrio then
		NET_LogOut("The prios should be GRABBED but its not", this.MasterPrio)
		_EngineFuncs[351]("[LIB_NETWORK] The prios should be GRABBED but its not", this.MasterPrio)
	end
end
