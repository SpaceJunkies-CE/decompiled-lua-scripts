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

MAN_STAT = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_STAT.LUA")

dofile(".\\LUA\\AI\\LIB_DECAL.LUA")
dofile(".\\LUA\\TOOLS.LUA")

local MAN_POINTERRAY = MEDIA_Preload(".\\LUA\\AI\\MAN_POINTERRAY.LUA")
local ImpactInfos = {}

function SoundImpactAnalysis(motionID, material)
	if not ImpactInfos[motionID] then
		local volume = _EngineFuncs[209](motionID)
		local mass = _CScript.S0539084186795617733575830234985703(motionID)
		ImpactInfos[motionID] = {
			Speed = Vector4(0),
			SeenMotionID = {},
			Size = volume^0.3333333333333333,
			Density = mass / volume * 1000000 / 1000,
			SndID = _CScript.S089407029592557573503077023498570398("PC_SOUND:" .. _EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())
		}

		OnLuaEnd(function ()
			_CScript.S0912000056649646670339030234985703984251(ImpactInfos[motionID].SndID)
			_CScript.S089514360032763546075073023498570398(ImpactInfos[motionID].SndID)
		end)
	end

	local lastImpactInfos = _EngineFuncs[304](ImpactInfos[motionID])
	ImpactInfos[motionID].Speed = _FFILocalFuncs[65](motionID)
	ImpactInfos.SeenMotionID = {}
	local dV = (lastImpactInfos.Speed - ImpactInfos[motionID].Speed):Norm()

	if dV > 20 then
		local collisionReports = _EngineFuncs[205](motionID, 0.1)

		if collisionReports then
			for _, info in ipairs(collisionReports) do
				local otherBody = info.MediaIndex
				ImpactInfos.SeenMotionID[otherBody] = true

				if not lastImpactInfos.SeenMotionID[otherBody] then
					local collisionIsRightHandObject = Hands[2].objectGrabbed and Hands[2].objectGrabbed.col == otherBody
					local collisionIsLeftHandObject = Hands[1].objectGrabbed and Hands[1].objectGrabbed.col == otherBody
					local isGrabbedObject = collisionIsLeftHandObject or collisionIsRightHandObject
					local mat = _FFILocalFuncs[78](motionID)
					local dir = (info.OtherBodyWorldPoint - mat.T):Normalize()
					local isCorrectDirection = info.CurrentBodyLinearVelocity * dir > 0

					if not isGrabbedObject and isCorrectDirection then
						_CScript.S09070326096332005113306202349857039842514(ImpactInfos[motionID].SndID, info.CurrentBodyWorldPoint, mat.I)
						_CScript.S089911207579056319704596023498570(ImpactInfos[motionID].SndID, MaterialSound[material])
						_CScript.S090802837791674067141196023498570398(ImpactInfos[motionID].SndID, "RTPC_ImpactStrength", dV)
						_CScript.S090802837791674067141196023498570398(ImpactInfos[motionID].SndID, "RTPC_ObjectSize", (ImpactInfos[motionID].Size + 50) * 0.5)
						_CScript.S090802837791674067141196023498570398(ImpactInfos[motionID].SndID, "RTPC_ObjectDensity", (ImpactInfos[motionID].Density + 1) * 0.5)

						break
					end
				end
			end
		end
	end
end

function GetAllConnectedMotionIDs()
	local resultList = {}
	local bodyMotionIds = Body_GetAllMotion()

	for _, v in ipairs(bodyMotionIds) do
		table.insert(resultList, v)
	end

	for side = 1, 2 do
		local grabbedObjectThisSide = GetGrabbedObject(side)

		if grabbedObjectThisSide and grabbedObjectThisSide.col then
			table.insert(resultList, grabbedObjectThisSide.col)
		end
	end

	table.insert(resultList, Hands[2].col)
	table.insert(resultList, Hands[1].col)
	table.insert(resultList, MotionHead)
	table.insert(resultList, MotionTorso)

	return resultList
end

function LIB_PC_Preload()
	_EngineFuncs[353](this.LUAMediaIndex, 5, this.MasterPeerID)
	_EngineFuncs[353](this.LUAMediaIndex, 24, this.PlayerID)
	PreloadArmory()
end

LIB_AddToPreload(LIB_PC_Preload)

function INVENTORY_NotifyEquipmentShowHelper(slot, isSlotted)
	if IsMasterPlayer() then
		_EngineFuncs[356](MANHUD, "NotifyEquipmentShowHelper", slot, isSlotted)

		if ArmoryLua then
			_EngineFuncs[356](ArmoryLua, "NotifyEquipmentShowHelper", slot, isSlotted)
		end
	end
end

function INVENTORY_NotifyEquipmentChangeOnSlot(slot, lua)
	if IsMasterPlayer() then
		_EngineFuncs[356](MANHUD, "NotifyEquipmentChangeOnSlot", slot, lua)
	end
end

function INVENTORY_NotifyEquipmentGrabbed(lua, isGrabbed)
	if IsMasterPlayer() then
		_EngineFuncs[356](MANHUD, "NotifyEquipmentGrabbed", lua, isGrabbed)
	end
end

ArmoryPreloadedKey = nil
ArmorySceneID = nil
ArmoryLua = nil

function PreloadArmory()
	if SpawnParams.ArmoryTemplate then
		ArmoryPreloadedKey = PreloadTemplate(this, SpawnParams.ArmoryTemplate.Template, SpawnParams.ArmoryTemplate.OverideParameters, OnArmorySpawned)
	end
end

function InitArmory()
	if ArmoryPreloadedKey then
		if this.SpawnContext and this.SpawnContext.ArmoryNetID then
			SetBind(true, "Armory")

			ArmoryLua = _EngineFuncs[162](this.SpawnContext.ArmoryNetID)

			if ArmoryLua then
				ArmorySceneID = _EngineFuncs[357](ArmoryLua, "this", "SceneId")
			end
		elseif IsMaster() then
			InstanciateTemplateNet(this.World, ArmoryPreloadedKey, Matrix())
		end
	end
end

function CloseArmory(forcedPosition)
	if ArmoryLua then
		_EngineFuncs[356](ArmoryLua, "TryCloseArmory", forcedPosition)
	end
end

function OnArmorySpawned(sceneID, lua)
	ArmorySceneID = sceneID
	ArmoryLua = lua

	_EngineFuncs[356](lua, "SetUserNetID", this.NetID)
end

function GetArmoryLua()
	return ArmoryLua
end

function NotifyIsInArmory(isInArmory)
	local hasFlag = LUA_IsFlagPresent(_CScript.S03770792633994897650922102349857039842514(), 16)

	if isInArmory and not hasFlag then
		LUA_AddFlags(16)

		local euler = MATRIX_ToEulerAnglesRPY(internal_AimMatrix)
		euler.x = 0.15
		internal_AimMatrix = MATRIX_FromEulerAnglesRPY(euler)
	elseif not isInArmory and hasFlag then
		LUA_RemoveFlags(16)

		for _, slot in pairs(Slots) do
			if slot.objectLua then
				_EngineFuncs[356](slot.objectLua, "OnArmoryExit")
			end
		end
	end
end

function NotifyArmorySwitchPanel()
	for _, slot in pairs(Slots) do
		if slot.objectLua then
			_EngineFuncs[356](slot.objectLua, "OnArmorySwitchPanel")
		end
	end
end

function IsInArmory()
	return LUA_IsFlagPresent(_CScript.S03770792633994897650922102349857039842514(), 16)
end

function AddOutlineFX(OutlineColor, ColorZ)
	AddFBXToScene_Outlined(this.SceneMediaIndex, ColorZ, 1, OutlineColor)
end

function MATRIX_ToEulerAnglesRPY(m)
	local euler = Vector4()
	euler.x = math.asin(m.K.y)

	if euler.x < math.pi * 0.5 then
		if euler.x > -math.pi * 0.5 then
			euler.z = math.atan2(-m.I.y, m.J.y)
			euler.y = math.atan2(-m.K.x, m.K.z)
		else
			local fRmY = math.atan2(m.I.z, m.I.x)
			euler.y = 0
			euler.z = euler.y - fRmY
		end
	else
		local fRpY = math.atan2(m.I.z, m.I.x)
		euler.y = 0
		euler.z = fRpY - euler.y
	end

	return euler
end

function MATRIX_FromEulerAnglesRPY(euler)
	local fCos = math.cos(euler.z)
	local fSin = math.sin(euler.z)
	local kZMat = Matrix(Vector4(fCos, -fSin, 0), Vector4(fSin, fCos, 0), Vector4(0, 0, 1), Vector4())
	local fCos = math.cos(euler.x)
	local fSin = math.sin(euler.x)
	local kXMat = Matrix(Vector4(1, 0, 0), Vector4(0, fCos, -fSin), Vector4(0, fSin, fCos), Vector4())
	local fCos = math.cos(euler.y)
	local fSin = math.sin(euler.y)
	local kYMat = Matrix(Vector4(fCos, 0, fSin), Vector4(0, 1, 0), Vector4(-fSin, 0, fCos), Vector4())

	return kZMat * kXMat * kYMat
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) / (factor + dt)
end
