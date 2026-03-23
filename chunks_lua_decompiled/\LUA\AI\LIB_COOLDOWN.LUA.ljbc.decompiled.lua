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

UseCooldown = true
local CooldownDuration = 0
local CooldownStartTimestamp = 0
local CooldownPauseTimestamp = 0
local IsInCooldown = false
local IsCooldownPaused = false
local OnCooldownChangeCBs = nil

function COOLDOWN_Init()
	CooldownDuration = 0
	CooldownStartTimestamp = 0
	CooldownPauseTimestamp = 0

	if NetProxy then
		NetProxy.CooldownDuration = 0
		NetProxy.CooldownStartTimestamp = 0
		NetProxy.CooldownPauseTimestamp = 0

		AddCallbackOnNetProxyChange(COOLDOWN_OnCooldownStartTimestamp, "CooldownStartTimestamp")
		AddCallbackOnNetProxyChange(COOLDOWN_OnCooldownPauseTimestamp, "CooldownPauseTimestamp")
	end

	OnLuaEnd(COOLDOWN_End)
end

function COOLDOWN_End()
	COOLDOWN_Stop()
end

function COOLDOWN_AddCallback(onChangeCallback)
	if OnCooldownChangeCBs == nil then
		OnCooldownChangeCBs = {}
	end

	table.insert(OnCooldownChangeCBs, onChangeCallback)
end

function COOLDOWN_Start(totalTime, elapsedTime)
	if totalTime and totalTime > 0 then
		local startTimestamp = _CScript.S06610442268839753174928102349857039842() - (elapsedTime or 0)

		if CooldownStartTimestamp == 0 or math.abs(startTimestamp - CooldownStartTimestamp) > 10 or totalTime ~= CooldownDuration then
			local wasInCooldown = IsInCooldown
			CooldownDuration = totalTime
			CooldownStartTimestamp = startTimestamp
			IsInCooldown = true
			local referenceTime = CooldownPauseTimestamp ~= 0 and math.max(CooldownStartTimestamp, CooldownPauseTimestamp) or _CScript.S06610442268839753174928102349857039842()
			elapsedTime = referenceTime - CooldownStartTimestamp

			COOLDOWN_CallChangeCallbacks(IsInCooldown, IsCooldownPaused, totalTime, elapsedTime, wasInCooldown, IsCooldownPaused)

			if NetProxy then
				NetProxy.CooldownDuration = CooldownDuration
				NetProxy.CooldownStartTimestamp = CooldownStartTimestamp
			end
		end
	end
end

function COOLDOWN_Stop()
	if IsInCooldown then
		IsInCooldown = false
		CooldownStartTimestamp = 0

		COOLDOWN_CallChangeCallbacks(IsInCooldown, IsCooldownPaused, CooldownDuration, nil, true, IsCooldownPaused)

		if NetProxy then
			NetProxy.CooldownStartTimestamp = 0
		end
	end
end

function COOLDOWN_PauseOrUnpause(isCooldownPaused)
	if isCooldownPaused ~= IsCooldownPaused then
		if isCooldownPaused then
			CooldownPauseTimestamp = _CScript.S06610442268839753174928102349857039842()
		else
			if CooldownStartTimestamp ~= 0 then
				CooldownStartTimestamp = CooldownStartTimestamp + _CScript.S06610442268839753174928102349857039842() - math.max(CooldownStartTimestamp, CooldownPauseTimestamp)
			end

			CooldownPauseTimestamp = 0
		end

		local elapsedTime = nil

		if CooldownStartTimestamp ~= 0 then
			local referenceTime = CooldownPauseTimestamp ~= 0 and math.max(CooldownStartTimestamp, CooldownPauseTimestamp) or _CScript.S06610442268839753174928102349857039842()
			elapsedTime = referenceTime - CooldownStartTimestamp
		end

		COOLDOWN_CallChangeCallbacks(IsInCooldown, isCooldownPaused, CooldownDuration, elapsedTime, IsInCooldown, IsCooldownPaused)

		IsCooldownPaused = isCooldownPaused

		if NetProxy then
			NetProxy.CooldownStartTimestamp = CooldownStartTimestamp
			NetProxy.CooldownPauseTimestamp = CooldownPauseTimestamp
		end
	end
end

function COOLDOWN_Update()
	if IsInCooldown then
		local referenceTime = CooldownPauseTimestamp ~= 0 and math.max(CooldownStartTimestamp, CooldownPauseTimestamp) or _CScript.S06610442268839753174928102349857039842()

		if referenceTime > CooldownStartTimestamp + CooldownDuration then
			COOLDOWN_Stop()
		end
	end
end

function COOLDOWN_IsInCooldown()
	return IsInCooldown
end

function COOLDOWN_GetElapsedRatio()
	if IsInCooldown then
		local referenceTime = CooldownPauseTimestamp ~= 0 and math.max(CooldownStartTimestamp, CooldownPauseTimestamp) or _CScript.S06610442268839753174928102349857039842()
		local elapsedTime = referenceTime - CooldownStartTimestamp

		return math.min(math.max(0, elapsedTime / CooldownDuration), 1)
	end

	return 1
end

function COOLDOWN_GetElapsedTime()
	if IsInCooldown then
		local referenceTime = CooldownPauseTimestamp ~= 0 and math.max(CooldownStartTimestamp, CooldownPauseTimestamp) or _CScript.S06610442268839753174928102349857039842()
		local elapsedTime = referenceTime - CooldownStartTimestamp

		return elapsedTime
	end

	return CooldownDuration
end

function COOLDOWN_IsCooldownPaused()
	return IsCooldownPaused
end

function COOLDOWN_IsInCooldownWithTimes()
	if IsInCooldown then
		return true, COOLDOWN_GetElapsedTime(), CooldownDuration
	end

	return false, nil, nil
end

function COOLDOWN_OnCooldownStartTimestamp()
	CooldownDuration = NetProxy.CooldownDuration
	CooldownStartTimestamp = NetProxy.CooldownStartTimestamp
	CooldownPauseTimestamp = NetProxy.CooldownPauseTimestamp
	local elapsedTime = nil
	local isInCooldown = false
	local isCooldownPaused = false

	if CooldownStartTimestamp ~= 0 then
		local referenceTime = CooldownPauseTimestamp ~= 0 and math.max(CooldownStartTimestamp, CooldownPauseTimestamp) or _CScript.S06610442268839753174928102349857039842()
		elapsedTime = referenceTime - CooldownStartTimestamp
		isInCooldown = true
	end

	if CooldownPauseTimestamp ~= 0 then
		isCooldownPaused = true
	end

	COOLDOWN_CallChangeCallbacks(isInCooldown, isCooldownPaused, CooldownDuration, elapsedTime, IsInCooldown, IsCooldownPaused)

	IsCooldownPaused = isCooldownPaused
	IsInCooldown = isInCooldown
end

function COOLDOWN_OnCooldownPauseTimestamp()
	CooldownPauseTimestamp = NetProxy.CooldownPauseTimestamp
	local elapsedTime = nil
	local isCooldownPaused = false

	if CooldownStartTimestamp ~= 0 then
		local referenceTime = CooldownPauseTimestamp ~= 0 and math.max(CooldownStartTimestamp, CooldownPauseTimestamp) or _CScript.S06610442268839753174928102349857039842()
		elapsedTime = referenceTime - CooldownStartTimestamp
	end

	if CooldownPauseTimestamp ~= 0 then
		isCooldownPaused = true
	end

	COOLDOWN_CallChangeCallbacks(IsInCooldown, isCooldownPaused, CooldownDuration, elapsedTime, IsInCooldown, IsCooldownPaused)

	IsCooldownPaused = isCooldownPaused
end

function COOLDOWN_CallChangeCallbacks(isInCooldown, isCooldownPaused, totalTime, elapsedTime, wasInCooldown, wasCooldownPaused)
	_EngineFuncs[353](-1, 9, isInCooldown)

	if _CScript.S06640856874094908125333102349857039842(this.NetID) then
		_EngineFuncs[356](MAN_HUD, "NotifyEquipmentCooldown", _CScript.S03770792633994897650922102349857039842514(), isInCooldown, isCooldownPaused, totalTime, elapsedTime, wasInCooldown, wasCooldownPaused)
	end

	if OnCooldownChangeCBs then
		for _, v in pairs(OnCooldownChangeCBs) do
			v(isInCooldown, isCooldownPaused, totalTime, elapsedTime, wasInCooldown, wasCooldownPaused)
		end
	end
end

LIB_AddToInit(COOLDOWN_Init)
LIB_AddToUpdate(COOLDOWN_Update)
