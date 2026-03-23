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

dofile(".\\LUA\\AI\\LIB_DAMAGE_BUILDER.LUA")

local TickTimer = 0
local CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
local GRAPHIC_LISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
local FADE_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FADE.LUA")
local MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
local Areas = {}
local PlayerInNoArea = {}
local HasAGameArea = false
local ArrowObject = {}
local ArrowFBX, SkullFBX = nil
local IsActive = false

function PreloadGameArea()
	ArrowFBX = MEDIA_Preload("./DATA/Assets/GPE/AreaKeeper/Arrow.fbx[" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")
	SkullFBX = MEDIA_Preload("./DATA/Assets/GPE/AreaKeeper/Skull.fbx[" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")
end

function InitGameArea()
	ArrowObject = {}

	for i = 1, 3 do
		ArrowObject[i] = _EngineFuncs[272](ArrowFBX, "Fleche0" .. i)
	end

	SkullDummy = _EngineFuncs[272](ArrowFBX, "Skull_Node")
	SkullEyes = _EngineFuncs[272](SkullFBX, "eyes")
	DialogBoxStruct = {
		RoundBorderRadius = 4,
		Id = "GameArea",
		VOffset = 0,
		Class = "TypeGroup_V",
		DisplayFlags = 5,
		AllowBWEffect = false,
		SilentOpeningAndClosing = true,
		AllowInteraction = false,
		Color = Vector4(0, 0, 0, 0),
		ExtendBorder = Vector4(5, 5, 0, 0),
		SubContents = {
			{
				Class = "TypeText",
				Scale = 0.5,
				Text = LOC("MASTER_MESSAGE_OUT_OF_AREA"),
				Color = Vector4(0, 0, 1, 1)
			}
		}
	}

	ResetGameArea()
	_CScript.S08720741047313012357786202349857039842514632527(ArrowFBX, true)
	_CScript.S08720741047313012357786202349857039842514632527(SkullFBX, true)
end

function OnLoadWorldGameArea()
	_EngineFuncs[359](FADE_MANAGER, "ResetScreenColor")
end

function SetGameAreaActive(isActive)
	if IsActive and not isActive then
		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_UI_MapLimit_Stop")
	end

	IsActive = isActive
end

function ResetGameArea()
	Areas = {}
	PlayerInNoArea = {}
	HasAGameArea = false
	RatioLerp = 0
end

function RegisterArea(area)
	table.insert(Areas, area)

	HasAGameArea = true
end

function UpdateGameArea()
	if not _CScript.S06701413753424859944311602349857039() and HasAGameArea and IsActive and not IsLoadingMap() and not IsChangingMap() then
		local playerToCheck = {}
		local playerList = _EngineFuncs[357](MAN_PLAYER_INFO, "GetValidPlayerList")

		for playerID, player in pairs(playerList) do
			if player and PID_IsMaster(playerID) then
				local playerPos = _EngineFuncs[352](player.lua, 23)

				if playerPos then
					local playerIsAlive = _EngineFuncs[352](player.lua, 17)

					for _, area in ipairs(Areas) do
						local dist = -1
						local closest = nil
						local loc_pos = Vector4_AsPosition(playerPos * area.Inverse * 0.01)

						if area.Type == 0 then
							if loc_pos:SqrNorm() > 1 then
								closest = Vector4_AsPosition(loc_pos:Normalize() * 100) * area.AreaTrs
							end
						elseif area.Type == 1 then
							if math.abs(loc_pos.x) > 1 or math.abs(loc_pos.y) > 1 or math.abs(loc_pos.z) > 1 then
								closest = Vector4(math.min(math.max(-1, loc_pos.x), 1), math.min(math.max(-1, loc_pos.y), 1), math.min(math.max(-1, loc_pos.z), 1), 1)
								closest = Vector4_AsPosition(closest * 100) * area.AreaTrs
							end
						else
							_EngineFuncs[351]("Unknown Area Type")
						end

						if closest then
							dist = Vector4_AsDirection(playerPos - closest):Norm()
						end

						if dist < 0 or not playerIsAlive then
							playerToCheck[playerID] = nil

							break
						elseif not playerToCheck[playerID] or dist < playerToCheck[playerID].MinDist then
							if not playerToCheck[playerID] then
								playerToCheck[playerID] = {}
							end

							playerToCheck[playerID].lua = player.lua
							playerToCheck[playerID].MinDist = dist
							playerToCheck[playerID].ClosestCenter = area.AreaTrs.T
						end
					end
				end
			end
		end

		local localPeerID = PID_GetRealLocalPlayerID()

		for playerID, _ in pairs(PlayerInNoArea) do
			if not playerToCheck[playerID] then
				if localPeerID == playerID then
					RatioLerp = 0

					_CScript.S089911207579056319704596023498570(this.SndID, "Stop_UI_MapLimit_Stop")
					_EngineFuncs[359](FADE_MANAGER, "ResetScreenColor")
				end

				PlayerInNoArea[playerID] = nil
			end
		end

		for playerID, infos in pairs(playerToCheck) do
			if not PlayerInNoArea[playerID] then
				PlayerInNoArea[playerID] = {
					TimeStamp = _CScript.S09231836102136961342571202349857039()
				}

				if localPeerID == playerID then
					_CScript.S089911207579056319704596023498570(this.SndID, "Play_UI_MapLimit_Start")
				end
			end

			PlayerInNoArea[playerID].ClosestCenter = infos.ClosestCenter

			if localPeerID == playerID then
				local timeElapsed = _CScript.S09231836102136961342571202349857039() - PlayerInNoArea[playerID].TimeStamp
				local currentGameInfos = GetGameParams()

				if timeElapsed > 3000 then
					TickTimer = TickTimer + _CScript.S0920048163272665575829650234985703984()

					if (currentGameInfos.IsMultiMatch or not currentGameInfos.ReloadOnBoundaries) and TickTimer >= 500 then
						local localPlayerLUA = infos.lua
						local damage = _CScript.S026414473385570074520150023498(20, 1000, math.min(math.max(0, (timeElapsed - 3000) / 10000), 1)^3)
						local damageStructure = CreateDefaultDamageStructure(13, damage, this.NetID, nil)

						_EngineFuncs[356](localPlayerLUA, "OnDamage", damageStructure)

						TickTimer = 0
					end
				end

				if timeElapsed > 200 then
					local dt = _CScript.S0920048163272665575829650234985703984()
					local dtfactor = dt * 90 / 1000
					local s = 0.1^dtfactor
					local arrowAnim = 1 - math.abs(math.cos(math.pi * timeElapsed / 1000))
					local linearRatio = math.min(math.max(0, playerToCheck[playerID].MinDist / 2000), 1)
					local gravityRatio = linearRatio^3
					RatioLerp = _CScript.S026414473385570074520150023498(RatioLerp, gravityRatio, s)

					_CScript.S090802837791674067141196023498570398(this.SndID, "RTPC_MapLimit_Distance", 100 * gravityRatio)

					local color = _FFILocalFuncs[163](Vector4(0, 1, 0, 1), Vector4(1, 0, 0, 1), linearRatio)

					for i = 1, 3 do
						local factor = math.max(0, math.cos(2 * math.pi * timeElapsed / 1000 - math.pi / 2))
						local factor2 = timeElapsed % 500 / 500
						local arrowColor = nil

						if factor > 0 and factor2 < (3 - i + 1) / 3 and factor2 > (3 - i) / 3 then
							arrowColor = Vector4(1, 1, 1, 1) - color * 1.3
						else
							arrowColor = Vector4(1, 1, 1, 1) - color * 0.7
						end

						arrowColor.w = 1

						_FFILocalFuncs[213](ArrowFBX, ArrowObject[i], 0, arrowColor)
					end

					_EngineFuncs[359](FADE_MANAGER, "SetScreenColor", Vector4(1, 0, 0, gravityRatio * (arrowAnim * 0.1 + 0.1)))

					local localPlayer = PlayerInNoArea[playerID]
					local headMat = _EngineFuncs[352](CAMERALUA, 1)
					local arrowMat = headMat:Clone()
					arrowMat.T = arrowMat.T - arrowMat.K * 150 - arrowMat.J * 20
					local dir = (localPlayer.ClosestCenter - arrowMat.T):Normalize()
					local upDir = (headMat.T + Vector4(0, 0, 100) - arrowMat.T):Normalize()
					arrowMat = _FFILocalFuncs[145](dir, upDir, arrowMat.T)
					local localMatrix = Matrix(Vector4(1, 0, 0, 0), Vector4(0, 0, -1, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, -20 * arrowAnim, 1))

					for i = 1, 3 do
						_CScript.S0856056368962943671936970234985703984251(ArrowFBX, ArrowObject[i], localMatrix)
					end

					_EngineFuncs[286](ArrowFBX, arrowMat)
					AddFBXToScene(ArrowFBX)
					_CScript.S08431272407465994956286902349857039842(ArrowFBX)

					local skullDummyMat = _EngineFuncs[285](ArrowFBX, SkullDummy)
					local skullMat = _FFILocalFuncs[145](headMat.K, headMat.J, skullDummyMat.T)
					local eyesFactor = 0.99 * gravityRatio + 0.01

					_FFILocalFuncs[213](SkullFBX, SkullEyes, 0, Vector4(1 - eyesFactor, 1 - eyesFactor, 1 - eyesFactor, 1 - eyesFactor))
					_FFILocalFuncs[213](SkullFBX, SkullEyes, 2, Vector4(1 - eyesFactor, 1 - eyesFactor, 1 - eyesFactor, 1 - eyesFactor))
					_FFILocalFuncs[213](SkullFBX, SkullEyes, 3, Vector4(0, 0, 0, eyesFactor))
					_EngineFuncs[286](SkullFBX, skullMat * (1 + 10 * eyesFactor * eyesFactor))
					AddFBXToScene(SkullFBX)
					_CScript.S08431272407465994956286902349857039842(SkullFBX)

					local dbPos = skullDummyMat.T + 60 * headMat.J - 100 * headMat.K
					local dbMat = _FFILocalFuncs[145](headMat.J, headMat.K, dbPos)
					DialogBoxStruct.MatrixOffset = dbMat
					DialogBoxStruct.SubContents[1].Text = LOC("MASTER_MESSAGE_OUT_OF_AREA")

					ADD_DialogBox(DialogBoxStruct, 10)

					if playerToCheck[playerID].MinDist > 2000 then
						local localPlayerLUA = infos.lua

						if not currentGameInfos.IsMultiMatch and currentGameInfos.ReloadOnBoundaries then
							Reload()
						else
							_EngineFuncs[356](localPlayerLUA, "KillMyselfOutOfArea")
						end

						RatioLerp = 0

						_CScript.S089911207579056319704596023498570(this.SndID, "Stop_UI_MapLimit_Stop")

						PlayerInNoArea[playerID] = nil
					end
				end
			end
		end
	end
end

function IsPointInGameArea(pos, area)
	local loc_pos = pos * area.Inverse * 0.01

	if area.Type == 0 then
		if loc_pos:SqrNorm() <= 1 then
			return true
		end
	elseif area.Type == 1 and loc_pos.x * loc_pos.x <= 1 and loc_pos.y * loc_pos.y <= 1 and loc_pos.z * loc_pos.z <= 1 then
		return true
	end

	return false
end

function GetNumberOfGameArea()
	local count = 0

	for _, _ in pairs(Areas) do
		count = count + 1
	end

	return count
end

function FindPointGameArea(pos)
	for index, area in ipairs(Areas) do
		if IsPointInGameArea(pos, area) then
			return index
		end
	end

	return nil
end

function IntersectRayArea(start_pos, direction, length, area)
	local loc_pos = start_pos * area.Inverse * 0.01
	local loc_dir = (direction * area.Inverse):Normalize()

	if area.Type == 0 then
		local a = loc_dir * loc_dir
		local b = 2 * loc_pos * direction
		local c = loc_pos * loc_pos - 1
		local discriminant = b * b - 4 * a * c

		if discriminant > 0 then
			local sqrt_discriminant = math.sqrt(discriminant)
			t = (-b + sqrt_discriminant) / (2 * a)
		end
	elseif area.Type == 1 then
		if loc_dir.x == 0 then
			loc_dir.x = 1e-05
		end

		if loc_dir.y == 0 then
			loc_dir.y = 1e-05
		end

		if loc_dir.z == 0 then
			loc_dir.z = 1e-05
		end

		local inv_dir = Vector4(1 / loc_dir.x, 1 / loc_dir.y, 1 / loc_dir.z, 0)
		local x_bound = loc_dir.x < 0 and 1 or -1
		local y_bound = loc_dir.y < 0 and 1 or -1
		local z_bound = loc_dir.z < 0 and 1 or -1
		local t_min = (x_bound - loc_pos.x) * inv_dir.x
		local t_max = (-x_bound - loc_pos.x) * inv_dir.x
		local y_t_min = (y_bound - loc_pos.x) * inv_dir.y
		local y_t_max = (-y_bound - loc_pos.x) * inv_dir.y

		if t_min > y_t_max or t_max < y_t_min then
			return nil
		end

		t_min = math.max(t_min, y_t_min)
		t_max = math.min(t_max, y_t_max)
		local z_t_min = (z_bound - loc_pos.z) * inv_dir.z
		local z_t_max = (-z_bound - loc_pos.z) * inv_dir.z

		if t_min > z_t_max or t_max < z_t_min then
			return nil
		end

		t = math.min(t_max, z_t_max)
	end

	if t < 0 then
		return nil
	end

	local new_dir = (loc_dir * t * area.AreaTrs):Normalize()

	if new_dir:SqrNorm() >= length * length then
		return nil
	end

	return start_pos + new_dir, length - new_dir:Norm()
end

function RaycastGameArea(start_pos, direction, length)
	local end_pos = start_pos + direction * length

	if HasAGameArea and not IsLoadingMap() and not IsChangingMap() then
		local start_area = FindPointGameArea(start_pos)

		if not start_area then
			return {
				collided = true,
				pos = start_pos
			}
		elseif start_area and IsPointInGameArea(end_pos, Areas[start_area]) then
			return {
				collided = false,
				pos = end_pos
			}
		end

		local end_area = FindPointGameArea(end_pos)
		local tested_area = {}
		local area_to_test = start_area
		local new_pos = start_pos:Clone()
		local new_len = length

		while true do
			tested_area[area_to_test] = true
			new_pos, new_len = IntersectRayArea(new_pos, direction, length, Areas[area_to_test])

			if new_pos == nil or new_len < 0.01 then
				return {
					collided = false,
					pos = end_pos
				}
			end

			area_to_test = -1

			for area_i, area in ipairs(Areas) do
				if not tested_area[area_i] and IsPointInGameArea(new_pos, area) then
					if area_i == end_area then
						return {
							collided = false,
							pos = end_pos
						}
					else
						area_to_test = area_i

						break
					end
				end
			end

			if area_to_test == -1 then
				return {
					collided = true,
					pos = new_pos
				}
			end
		end
	end
end

function GAMEAREA_OnPlayerDied(playerID, deadEnterInfos)
	if PID_IsRealLocalPlayer(playerID) then
		RatioLerp = 0

		_CScript.S089911207579056319704596023498570(this.SndID, "Stop_UI_MapLimit_Stop")
		_EngineFuncs[359](FADE_MANAGER, "ResetScreenColor")
	end

	PlayerInNoArea[playerID] = nil
end
