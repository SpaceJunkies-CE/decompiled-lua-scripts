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

local AnimIndexByName = {}
local AnimSettingByName = {}
local CurrentAnimByLayer = {}

function SANIM_InitAnim()
	for i = 0, _CScript.S080208042062110588248149023498570398425(this.SceneMediaIndex) - 1 do
		local animName = _FFILocalFuncs[224](this.SceneMediaIndex, i)
		AnimIndexByName[animName] = i
	end
end

function SANIM_GetAnimIndexByName(animName)
	return AnimIndexByName[animName]
end

function SANIM_SetupAnimSetting(settingName, animIdOrName, isReversed, forcedDuration, isLoop)
	AnimSettingByName[settingName] = {
		IdOrName = animIdOrName,
		IsReversed = isReversed,
		ForcedDuration = forcedDuration,
		IsLoop = isLoop
	}
end

function SANIM_PlayAnimSetting(layerId, settingName, isAnimSettingMandatory)
	local animSetting = AnimSettingByName[settingName]

	if animSetting then
		SANIM_SetCurrentAnim(layerId, animSetting.IdOrName, animSetting.IsLoop, animSetting.IsReversed)

		if animSetting.ForcedDuration then
			SANIM_SetCurrentAnimDuration(layerId, animSetting.ForcedDuration)
		end
	elseif isAnimSettingMandatory then
		_EngineFuncs[351]("LIB_SIMPLEANIM : Mandatory anim setting is missing.")
		SANIM_SetCurrentAnim(nil)
	end
end

function SANIM_SetCurrentAnim(layerId, idOrName, loop, reversed, cursor, blend)
	if idOrName then
		local layer = CurrentAnimByLayer[layerId]

		if not layer then
			layer = {}
			CurrentAnimByLayer[layerId] = layer
		end

		layer.CurrentAnim = {
			Loop = loop,
			Reversed = reversed,
			Cursor = cursor,
			Blend = blend
		}

		if type(idOrName) == "string" then
			layer.CurrentAnim.Id = AnimIndexByName[idOrName]
		else
			layer.CurrentAnim.Id = idOrName
		end

		if not layer.CurrentAnim.Id then
			layer.CurrentAnim.Id = -1
		end

		layer.CurrentAnimDurationSec = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, layer.CurrentAnim.Id) * 0.001
		layer.CurrentAnimTimeSec = nil
	else
		CurrentAnimByLayer[layer] = nil
	end
end

function SANIM_GetCurrentAnim(layerId)
	return CurrentAnimByLayer[layerId]
end

function SANIM_SetCurrentAnimSpeed(layerId, speed)
	local layer = CurrentAnimByLayer[layerId]

	if layer then
		layer.CurrentAnim.Speed = speed
	end
end

function SANIM_SetCurrentAnimDuration(layerId, duration)
	local layer = CurrentAnimByLayer[layerId]

	if layer then
		layer.CurrentAnim.Speed = layer.CurrentAnimDurationSec / duration
	end
end

function SANIM_UpdateAnim()
	local dt = _CScript.S0920048163272665575829650234985703984() * 0.001
	local layersToRemove = {}

	for k, layer in pairs(CurrentAnimByLayer) do
		local currentAnim = layer.CurrentAnim

		if not layer.CurrentAnimTimeSec then
			local cursor = currentAnim.Cursor or 0

			if currentAnim.Reversed then
				layer.CurrentAnimTimeSec = cursor * layer.CurrentAnimDurationSec
			else
				layer.CurrentAnimTimeSec = cursor * layer.CurrentAnimDurationSec
			end
		end

		local blend = currentAnim.Blend or 0

		_FFILocalFuncs[222](this.SceneMediaIndex, currentAnim.Id, 0, layer.CurrentAnimTimeSec * 1000, blend)

		local isAnimAtEnd = false

		if currentAnim.Reversed then
			isAnimAtEnd = layer.CurrentAnimTimeSec <= 0
		else
			isAnimAtEnd = layer.CurrentAnimDurationSec <= layer.CurrentAnimTimeSec
		end

		if currentAnim.Speed ~= 0 and (not isAnimAtEnd or currentAnim.Loop) then
			local speed = currentAnim.Speed or 1

			if currentAnim.Reversed then
				local nextTime = layer.CurrentAnimTimeSec - dt * speed

				if nextTime < 0 then
					if currentAnim.Loop then
						layer.CurrentAnimTimeSec = layer.CurrentAnimDurationSec + nextTime
					else
						layer.CurrentAnimTimeSec = math.max(nextTime, 0)
					end
				else
					layer.CurrentAnimTimeSec = nextTime
				end
			else
				local nextTime = layer.CurrentAnimTimeSec + dt * speed

				if layer.CurrentAnimDurationSec < nextTime then
					if currentAnim.Loop then
						layer.CurrentAnimTimeSec = nextTime - layer.CurrentAnimDurationSec
					else
						layer.CurrentAnimTimeSec = math.min(nextTime, layer.CurrentAnimDurationSec)
					end
				else
					layer.CurrentAnimTimeSec = nextTime
				end
			end
		else
			table.insert(layersToRemove, k)
		end
	end

	for _, v in pairs(layersToRemove) do
		CurrentAnimByLayer[v] = nil
	end
end

LIB_AddToInit(SANIM_InitAnim)
LIB_AddToUpdate(SANIM_UpdateAnim)
