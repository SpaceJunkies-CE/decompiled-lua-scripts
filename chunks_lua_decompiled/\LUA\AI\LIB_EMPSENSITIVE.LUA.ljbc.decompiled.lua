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

MANHUD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
local EmpDuration = 0
local EmpStartTimestamp = 0
local EmpEffectParams = nil
local IsEMPed = false
local LocalCallback, ResetCallback = nil

function EMPSENSITIVE_SetCallback(statusChangedCallback, statusResetCallback)
	LocalCallback = statusChangedCallback
	ResetCallback = statusResetCallback
end

function EMPSENSITIVE_IsEMPed()
	return IsEMPed
end

function EMPSENSITIVE_GetEffectParams()
	return EmpEffectParams
end

function EMPSENSITIVE_Init()
	if NetProxy then
		NetProxy.EmpDuration = EmpDuration
		NetProxy.EmpStartTimestamp = EmpStartTimestamp
		NetProxy.EmpEffectParams = EmpEffectParams

		AddCallbackOnNetProxyChange(EMPSENSITIVE_OnEmpStartTimestamp, "EmpStartTimestamp")
	end

	OnLuaEnd(EMPSENSITIVE_End)
end

function EMPSENSITIVE_End()
	EMPSENSITIVE_StopEMPed()
end

function EMPSENSITIVE_ResetEMPed()
	EMPSENSITIVE_StopEMPed()

	if ResetCallback then
		ResetCallback()
	end
end

function EMPSENSITIVE_StartEMPed(totalTime, effectParams)
	if this.IgnoreEMP then
		return
	end

	if totalTime and totalTime > 0 then
		local startTimestamp = _CScript.S06610442268839753174928102349857039842() - (elapsedTime or 0)

		if EmpStartTimestamp == 0 or math.abs(startTimestamp - EmpStartTimestamp) > 10 or totalTime ~= EmpDuration then
			local wasInEmp = IsInEmp
			EmpDuration = totalTime
			EmpStartTimestamp = startTimestamp
			EmpEffectParams = effectParams
			IsEMPed = true
			local referenceTime = _CScript.S06610442268839753174928102349857039842()
			elapsedTime = referenceTime - EmpStartTimestamp

			EMPSENSITIVE_CallChangeCallbacks(IsEMPed, totalTime, elapsedTime, wasInEmp)

			if NetProxy then
				NetProxy.EmpDuration = EmpDuration
				NetProxy.EmpStartTimestamp = EmpStartTimestamp
				NetProxy.EmpEffectParams = EmpEffectParams
			end
		end
	end
end

function EMPSENSITIVE_StopEMPed()
	if IsEMPed then
		IsEMPed = false
		EmpStartTimestamp = 0

		EMPSENSITIVE_CallChangeCallbacks(IsEMPed, EmpDuration, nil, true)

		if NetProxy then
			NetProxy.EmpStartTimestamp = 0
		end
	end
end

function EMPSENSITIVE_OnEmpStartTimestamp()
	EmpDuration = NetProxy.EmpDuration
	EmpStartTimestamp = NetProxy.EmpStartTimestamp
	EmpEffectParams = NetProxy.EmpEffectParams
	local elapsedTime = nil
	local isEMPed = false

	if EmpStartTimestamp ~= 0 then
		local referenceTime = _CScript.S06610442268839753174928102349857039842()
		elapsedTime = referenceTime - EmpStartTimestamp
		isEMPed = true
	end

	EMPSENSITIVE_CallChangeCallbacks(isEMPed, EmpDuration, elapsedTime, IsEMPed)

	IsEMPed = isEMPed
end

function EMPSENSITIVE_Update()
	if IsEMPed then
		local referenceTime = _CScript.S06610442268839753174928102349857039842()

		if referenceTime > EmpStartTimestamp + EmpDuration then
			EMPSENSITIVE_StopEMPed()
		elseif _CScript.S06640856874094908125333102349857039842(this.NetID) then
			EMPSENSITIVE_DoFX(nil, 1.5, nil, 2)
		else
			EMPSENSITIVE_DoFX(nil)
		end
	end
end

function EMPSENSITIVE_DoFXOnScene(sceneMediaIndex)
	AddFBXToScene_Electric(sceneMediaIndex, nil, 1.5, nil, 2)
end

function EMPSENSITIVE_DoFX(grow, tiling, color, speed)
	if not IsDisplayDisabled() then
		AddFBXToScene_Electric(this.SceneMediaIndex, grow, tiling, color, speed)
	end
end

function EMPSENSITIVE_CallChangeCallbacks(isEMPed, totalTime, elapsedTime, wasEMPed)
	if isEMPed ~= wasEMPed then
		if isEMPed then
			if _CScript.S06640856874094908125333102349857039842(this.NetID) then
				_EngineFuncs[356](MANHUD, "NotifyEquipmentEMPed", _CScript.S03770792633994897650922102349857039842514(), true)
			end
		elseif _CScript.S06640856874094908125333102349857039842(this.NetID) then
			_EngineFuncs[356](MANHUD, "NotifyEquipmentEMPed", _CScript.S03770792633994897650922102349857039842514(), false)
		end

		if LocalCallback then
			LocalCallback(isEMPed, isEMPed and EmpEffectParams or nil)
		end
	end
end

LIB_AddToInit(EMPSENSITIVE_Init)
LIB_AddToUpdate(EMPSENSITIVE_Update)
