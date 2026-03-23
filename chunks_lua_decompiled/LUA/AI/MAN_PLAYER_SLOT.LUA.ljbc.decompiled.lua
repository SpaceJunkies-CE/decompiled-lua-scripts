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

MAX_PLAYER = 6
MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")
MAN_NET = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_NET.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function LogOutD(...)
	_EngineFuncs[347]("##C029[MAN_PLAYER_SLOT]##C999", ...)
end

function PreloadAI()
	return
end

function InitAI()
	this = {
		NetName = "MAN_PLAYER_SLOT"
	}
	this.NetID = _FFILocalFuncs[32](this.NetName)
	NetProxy = _EngineFuncs[161](this.NetID)

	_EngineFuncs[157](this.NetID, OnReceiveData)

	InSession = true
	Slot = {}

	IniVar()
	_EngineFuncs[164](OnCreateSession)
	_EngineFuncs[166](OnJoinSession)
	_EngineFuncs[165](OnLeaveSession)
	_EngineFuncs[170](OnPlayerJoinSession)
	_EngineFuncs[169](OnPlayerLeaveSession)
	_EngineFuncs[159](this.NetID, OnChangeMaster)
	_EngineFuncs[377](180, "UpdateDisplayAI")
end

function UpdateCheatAI()
	if _CScript.S034708515391092310624239023498570398425146(35) then
		LogOutD(Slot, ProfileIDBySlot, RealPlayerSlotByPeer, GetPlayersCount())
	end
end

function UpdateAI()
	CheckMasterChange()
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "UpdateAI")
end

function UpdateDisplayAI()
	local allPlayersMatrix = {}
	local allMasterPlayersMatrix = {}

	for pid = 0, MAX_PLAYER do
		local lua = PID_GetLua(pid)

		if lua and _CScript.S0427097092706268675145110234985703984251(lua) then
			local mat = _EngineFuncs[352](lua, 25)
			allPlayersMatrix[pid] = mat

			if PID_IsMaster(pid) then
				allMasterPlayersMatrix[pid] = mat
			end
		end
	end

	_EngineFuncs[353](WORLDIA, 46, allPlayersMatrix)
	_EngineFuncs[353](WORLDIA, 47, allMasterPlayersMatrix)
end

function IniVar()
	LogOutD("IniVar")

	CurrentSlot = -1
	NetProxy.Slot = {}

	ParseLeavingPlayers()

	ProfileIDBySlot = {}
	RealPlayerSlotByPeer = {}

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](160, "UpdateAI")
end

function OnMapLoaded()
	return
end

function OnCreateSession(peer)
	LogOutD("OnCreateSession peer:", peer)

	InSession = true

	CheckMasterChange()
end

function OnJoinSession(peer)
	LogOutD("OnJoinSession", peer)

	InSession = true
end

function OnLeaveSession()
	LogOutD("OnLeaveSession")
	IniVar()

	InSession = false
end

function OnPlayerJoinSession(peer)
	LogOutD("OnPlayerJoinSession peer:", peer)
	CheckMasterChange()
end

function OnPlayerLeaveSession(peer)
	LogOutD("OnPlayerLeaveSession peer:", peer)

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		NetProxy.Slot[RealPlayerSlotByPeer[peer]] = nil
	end

	CheckChange()
end

function OnChangeMaster(netID, oldPeerMaster, newPeerMaster)
	if newPeerMaster ~= -1 and newPeerMaster == _CScript.S06470345929670131697729902349857039842() then
		LogOutD("Gain Master peer", oldPeerMaster, "=>", newPeerMaster)
	elseif oldPeerMaster == _CScript.S06470345929670131697729902349857039842() then
		LogOutD("Loosing Master peer", oldPeerMaster, "=>", newPeerMaster)
	end

	CheckMasterChange()
end

function GetRealPlayerSlotByPeer(peer)
	if not peer or peer < 0 then
		LogOutD("demande douteuse peer:", peer)
	end

	return RealPlayerSlotByPeer[peer]
end

function GetPlayersSlotByPeer(peer)
	local list = {}

	for slot, infos in pairs(NetProxy.Slot) do
		if infos.Peer == peer then
			list[slot] = infos.Peer
		end
	end

	return list
end

function CheckMasterChange()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) and InSession then
		local peerlist = _EngineFuncs[172]()

		for peer, _ in pairs(peerlist) do
			local slot = RealPlayerSlotByPeer[peer]

			if slot then
				if NetProxy.Slot[slot] then
					NetProxy.Slot[slot].KeepMe = true
				else
					_EngineFuncs[351]("##C029[MAN_PLAYER_SLOT]##C999", " Erreur de slot ", slot, peer, NetProxy, RealPlayerSlotByPeer)
				end
			else
				local profileID = _CScript.S0651046522142578137930410234985703984251(peer)
				slot = GetSlotFromProfileID(profileID)
				NetProxy.Slot[slot] = {
					KeepMe = true,
					Peer = peer,
					ProfileID = profileID,
					IsMaster = peer == _CScript.S06470345929670131697729902349857039842()
				}
			end
		end

		for slot, infos in pairs(NetProxy.Slot) do
			if infos.KeepMe then
				if not infos.IsBot then
					infos.KeepMe = false
				end
			else
				NetProxy.Slot[slot] = nil
			end
		end
	end

	CheckChange()
end

function CheckChange()
	local pendingNotify = {}

	for slot, infos in pairs(NetProxy.Slot) do
		local localInfos = Slot[slot]

		if localInfos and localInfos.Peer == infos.Peer and localInfos.ProfileID == infos.ProfileID then
			localInfos.KeepMe = true
		else
			Slot[slot] = _EngineFuncs[304](infos)
			Slot[slot].KeepMe = true

			if not infos.IsBot then
				RealPlayerSlotByPeer[infos.Peer] = slot
			end

			ProfileIDBySlot[infos.ProfileID] = slot

			table.insert(pendingNotify, slot)
		end
	end

	ParseLeavingPlayers()

	for _, slot in ipairs(pendingNotify) do
		LogOutD("REGISTER PLAYER pid", slot, Slot[slot])
		_EngineFuncs[356](MAN_PLAYER_INFO, "RegisterPlayer", slot)
	end
end

function ParseLeavingPlayers()
	for slot, infos in pairs(Slot) do
		if infos.KeepMe then
			infos.KeepMe = nil
		else
			LogOutD("UNREGISTER PLAYER pid", slot, Slot[slot])
			_EngineFuncs[356](MAN_PLAYER_INFO, "UnregisterPlayer", slot, infos.IsMaster and not infos.IsBot, infos.IsMaster)

			RealPlayerSlotByPeer[infos.Peer] = nil
			Slot[slot] = nil
		end
	end
end

function OnReceiveData(objectID, sentTime)
	CheckChange()
end

function tablefind(tab, elt)
	for k, v in pairs(tab) do
		if v == elt then
			return k
		end
	end
end

function GetSlotFromProfileID(profileID)
	local slot = ProfileIDBySlot[profileID]

	if slot and not Slot[slot] then
		LogOutD("Known profileID", profileID)

		return slot
	end

	for i = 0, MAX_PLAYER - 1 do
		slot = i

		if not Slot[slot] and not tablefind(ProfileIDBySlot, slot) then
			LogOutD("free slot", profileID, ProfileIDBySlot, Slot)

			return slot
		end
	end

	for i = 0, MAX_PLAYER - 1 do
		slot = i

		if not Slot[slot] then
			LogOutD("take a profile id taken", profileID, ProfileIDBySlot, Slot)

			return slot
		end
	end
end

function GetPeerMasterFromSlot(slot)
	if not NetProxy.Slot[slot] then
		LogOutD("GetPeerMasterFromSlot failed", slot, NetProxy.Slot)
	end

	return NetProxy.Slot[slot] and NetProxy.Slot[slot].Peer
end

function IsBot(slot)
	return NetProxy.Slot[slot] and NetProxy.Slot[slot].IsBot
end

function GetPlayers()
	return NetProxy.Slot
end

function GetPlayersCount()
	local nb = 0

	for pid, slot in pairs(NetProxy.Slot) do
		if not slot.IsBot then
			nb = nb + 1
		end
	end

	return nb
end

function AddFakePlayer(peer, profileID)
	local slot = ProfileIDBySlot[profileID]

	if slot then
		return slot
	elseif _CScript.S06640856874094908125333102349857039842(this.NetID) then
		peer = peer or _CScript.S06470345929670131697729902349857039842()
		slot = GetSlotFromProfileID(profileID)
		NetProxy.Slot[slot] = {
			KeepMe = true,
			IsBot = true,
			Peer = peer,
			ProfileID = profileID,
			IsMaster = peer == _CScript.S06470345929670131697729902349857039842()
		}

		CheckChange()
	else
		_EngineFuncs[155](this.NetID, nil, "AddFakePlayer", _CScript.S06470345929670131697729902349857039842(), profileID)
	end
end

function RemoveFakePlayer(pid)
	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		NetProxy.Slot[pid] = nil

		CheckChange()
	else
		_EngineFuncs[155](this.NetID, nil, "RemoveFakePlayer", pid)
	end
end
