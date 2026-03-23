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

local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function initTeamColor(teamColorNames, teamColorTransparencyNames)
	TeamColorNodes = {}
	local mediaId = this.SceneMediaIndex

	for i, node in ipairs(teamColorNames) do
		local node = _EngineFuncs[272](mediaId, node)
		TeamColorNodes[i] = node

		_FFILocalFuncs[213](mediaId, node, 0, Vector4(1, 1, 1, 1))
		_FFILocalFuncs[213](mediaId, node, 2, Vector4(0, 0, 0, 1))
	end

	if teamColorTransparencyNames then
		for i, node in ipairs(teamColorTransparencyNames) do
			local node = _EngineFuncs[272](mediaId, node)

			table.insert(TeamColorNodes, node)
			_FFILocalFuncs[213](mediaId, node, 0, Vector4(1, 1, 1, 1))
		end
	end

	TeamColorIllum = 0
	NetProxy.TeamColorWantedIllum = 0
	NetProxy.TeamColor = Vector4()

	_EngineFuncs[377](277, "onChangeTeam_LibTeamColorForObject")
end

function onChangeTeam_LibTeamColorForObject()
	if not GetOwner then
		error("[GPP] missing GetOwner function in : ", _EngineFuncs[295](_CScript.S03770792633994897650922102349857039842514()))
	end

	local pID = GetOwner()

	if pID then
		setTeamColorFromPlayer(pID)
		updateTeamColorIllum(true)
	end

	if OnChangeTeamAdditional then
		OnChangeTeamAdditional()
	end
end

function setTeamColorFromPlayer(playerPeerId)
	local teamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", playerPeerId)
	NetProxy.TeamColor = teamMedia.RopeColor
end

function switchTeamColorIllum(isOn)
	NetProxy.TeamColorWantedIllum = isOn and 1 or 0
end

function updateTeamColorIllum(force)
	TeamColorIllum = TeamColorIllum * 0.9 + NetProxy.TeamColorWantedIllum * 0.09999999999999998

	if math.abs(TeamColorIllum - NetProxy.TeamColorWantedIllum) > 0.001 or force then
		local mediaId = this.SceneMediaIndex
		local illum = Vector4(1, 0, 0, TeamColorIllum * 0.05)
		local color = NetProxy.TeamColor * TeamColorIllum

		for _, node in ipairs(TeamColorNodes) do
			_FFILocalFuncs[213](mediaId, node, 3, illum)
			_FFILocalFuncs[213](mediaId, node, 1, color)
		end
	end
end
