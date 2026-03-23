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

local AnimCurrent = -1
local AnimTime = 0
local AnimLoop = false
local AnimDuration = 0
local AnimSpeedFactor = 1
local AnimRootNode, AnimLastRootMatrix = nil
local AnimFinished = true
local AnimLinearMove = Vector4()
local AnimAngularMove = Vector4()
local AnimRootMatrixInit = nil
local AnimTransitionTable = {}
local AnimTransitionTo = nil

function ANIM_Init()
	return
end

function ANIM_AddTransition(from, to, transition)
	AnimTransitionTable[from + to * 1635468] = transition
end

function ANIM_SetRootNode(name)
	AnimRootNode = _EngineFuncs[272](this.SceneMediaIndex, name)
	AnimRootMatrixInit = _FFILocalFuncs[97](this.SceneMediaIndex, AnimRootNode)
end

function ANIM_Set(anim, loop, force)
	if AnimCurrent ~= anim and AnimTransitionTo ~= anim or force or AnimFinished then
		local transition = AnimTransitionTable[AnimCurrent + anim * 1635468] or AnimTransitionTo and AnimTransitionTable[AnimTransitionTo + anim * 1635468]

		if transition then
			AnimTransitionTo = anim
			anim = transition
		else
			AnimTransitionTo = nil
		end

		AnimCurrent = anim
		AnimTime = 0
		AnimSpeedFactor = 1
		AnimLoop = loop
		AnimDuration = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, anim)
		AnimFinished = false
		AnimLastRootMatrix = nil
		AnimLinearMove = Vector4()
		AnimAngularMove = Vector4()
	end
end

function ANIM_Update()
	_FFILocalFuncs[222](this.SceneMediaIndex, AnimCurrent, 0, AnimTime)
	_EngineFuncs[286](this.SceneMediaIndex)

	if AnimRootNode then
		local rootMatrix = _FFILocalFuncs[97](this.SceneMediaIndex, AnimRootNode)

		if AnimLastRootMatrix == nil then
			AnimLastRootMatrix = rootMatrix
		end

		_CScript.S0856056368962943671936970234985703984251(this.SceneMediaIndex, AnimRootNode, Matrix())
		_EngineFuncs[286](this.SceneMediaIndex)

		AnimLinearMove = rootMatrix.T - AnimLastRootMatrix.T
		AnimAngularMove = _FFILocalFuncs[130](_FFILocalFuncs[136](_FFILocalFuncs[159](AnimLastRootMatrix) * rootMatrix))
		AnimAngularMove.w = 0
		AnimLastRootMatrix = rootMatrix
	end

	if not AnimFinished then
		AnimTime = AnimTime + _CScript.S0920048163272665575829650234985703984() * AnimSpeedFactor

		if AnimDuration < AnimTime then
			if AnimTransitionTo then
				AnimCurrent = AnimTransitionTo
				AnimTime = 0
				AnimDuration = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, AnimCurrent)
				AnimTransitionTo = nil
				AnimLastRootMatrix = AnimRootMatrixInit
				AnimLinearMove = Vector4()
				AnimAngularMove = Vector4()
			elseif AnimLoop then
				AnimTime = AnimTime - AnimDuration
			else
				AnimTime = AnimDuration
				AnimFinished = true
			end
		end

		if AnimDuration < AnimTime then
			if AnimTransitionTo then
				AnimCurrent = AnimTransitionTo
				AnimTime = 0
				AnimDuration = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, AnimCurrent)
				AnimTransitionTo = nil
				AnimLastRootMatrix = AnimRootMatrixInit
				AnimLinearMove = Vector4()
				AnimAngularMove = Vector4()
			elseif AnimLoop then
				AnimLastRootMatrix = AnimRootMatrixInit
				AnimTime = AnimTime - AnimDuration
			else
				AnimTime = AnimDuration
				AnimFinished = true
			end
		end
	end
end

function ANIM_IsFinished()
	return AnimFinished
end

function ANIM_GetCurrent()
	return AnimCurrent
end

function ANIM_SetSpeedFactor(speedFactor)
	AnimSpeedFactor = speedFactor
end

function ANIM_GetRatio()
	return AnimTime / AnimDuration
end

function ANIM_GetDuration()
	return AnimDuration
end

function ANIM_SetRatio(ratio)
	AnimFinished = false
	AnimTime = AnimDuration * ratio
end

function ANIM_GetLinearMove()
	return AnimLinearMove
end

function ANIM_GetAngularMove()
	return AnimAngularMove
end

function ANIM_LogOutList()
	local i = this.SceneMediaIndex

	for i = 0, _CScript.S080208042062110588248149023498570398425(i) - 1 do
	end
end

function ANIM_GetList()
	local list = {}

	for i = 0, _CScript.S080208042062110588248149023498570398425(this.SceneMediaIndex) - 1 do
		list[_FFILocalFuncs[224](this.SceneMediaIndex, i)] = i
	end

	return list
end

function ANIM_IsInTransition()
	return AnimTransitionTo ~= nil
end
