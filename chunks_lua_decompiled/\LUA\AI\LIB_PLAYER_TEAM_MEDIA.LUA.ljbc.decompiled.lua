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

TeamMedia = nil
TeamID = nil
MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")

dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

local PLAYER_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

function InitTeamMedia()
	local playerID = this.PlayerID
	TeamID = GetPlayerTeam(playerID)
	TeamMedia = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", TeamID)
	CharacterTeamMediaParam = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterMeshes", this.CharacterTeamMediaMeshID)

	if CharacterTeamMediaParam and CharacterTeamMediaParam.TeamMediaFamilyID then
		CharacterFamilyParam = _EngineFuncs[357](MAN_DATABASES, "GetDbElement", "CharacterFamilies", CharacterTeamMediaParam.TeamMediaFamilyID)
	end

	if IsMaster() then
		_EngineFuncs[356](MAN_STAT, "OnSpawnCharacter", this.CharacterTeamMediaMeshID)
		_CScript.S09090914348596643789126702349857("STG_PlayableCharacter", CharacterTeamMediaParam.OverrideSND or "ST_HumanMale")
	end
end

function ReplaceMeshTextures(sceneMediaIndex, textureSet, teamID)
	for _, textureEntry in ipairs(textureSet) do
		local baseTextureIndex = _CScript.S04260337395015127791801002349857(textureEntry.base)

		MEDIA_CreateWithCallback(textureEntry.replace[teamID], function (NewTextureIndex)
			_CScript.S0850075043617289165064050234985703984251(sceneMediaIndex, baseTextureIndex, NewTextureIndex)
		end)
	end
end

function UpdateCharacterTeamMedia()
	ReplaceMeshTextures(this.SceneMediaIndex, CharacterTeamMediaParam.CharacterTextures, TeamID)
end

function ReloadTeamMedia(teamID, teamMedia)
	TeamID = teamID
	TeamMedia = teamMedia

	UpdateCharacterTeamMedia()
	updateJetpackColor()
end
