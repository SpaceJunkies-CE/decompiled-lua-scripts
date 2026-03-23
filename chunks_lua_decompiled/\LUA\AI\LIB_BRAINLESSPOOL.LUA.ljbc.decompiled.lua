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

function InitPool(fbx, poolModel, poolModelMotion, nb, soundPoolImpact)
	PoolGraveyard = {}
	PoolActive = {}
	NbActivePool = 0
	PoolScene = fbx
	CurrentSpawnPool = 1
	LifeTimePool = 10000
	SoundPoolImpact = soundPoolImpact
	PoolVisualTransform = _FFILocalFuncs[69](poolModelMotion)
	local poolObject = {
		Object = poolModel,
		MotionID = poolModelMotion,
		NbCol = 0
	}

	_CScript.S052116108867009035172967023498570398425146325278481994957(poolObject.MotionID, true)

	if SoundPoolImpact then
		poolObject.PoolSND = _CScript.S089407029592557573503077023498570398("SHELL1" .. _CScript.S04490185084381500306389702349857039())
		local sndObject = poolObject.PoolSND

		OnLuaEnd(function ()
			_CScript.S0912000056649646670339030234985703984251(sndObject)
			_CScript.S089514360032763546075073023498570398(sndObject)
		end)
	end

	_CScript.S059506694240800257508524023498570398425(poolObject.MotionID, false)
	_FFILocalFuncs[103](PoolScene, poolObject.Object, true)
	table.insert(PoolGraveyard, poolObject)

	for i = 2, nb do
		poolObject = {
			Object = _EngineFuncs[393](PoolScene, poolModel, 1)
		}
		poolObject.MotionID = _FFILocalFuncs[68](poolModelMotion, PoolScene, poolObject.Object)
		poolObject.NbCol = 0

		_CScript.S052116108867009035172967023498570398425146325278481994957(poolObject.MotionID, true)

		if SoundPoolImpact then
			poolObject.PoolSND = _CScript.S089407029592557573503077023498570398("SHELL" .. i .. _CScript.S04490185084381500306389702349857039())
			local sndObject = poolObject.PoolSND

			OnLuaEnd(function ()
				_CScript.S0912000056649646670339030234985703984251(sndObject)
				_CScript.S089514360032763546075073023498570398(sndObject)
			end)
		end

		_FFILocalFuncs[103](PoolScene, poolObject.Object, true)
		_CScript.S059506694240800257508524023498570398425(poolObject.MotionID, false)
		table.insert(PoolGraveyard, poolObject)
	end

	NbDeadPool = #PoolGraveyard
	local UpdateEachPoolStr = "return function (poolObject)\n"

	if SoundPoolImpact then
		UpdateEachPoolStr = UpdateEachPoolStr .. "UpdateSoundImpact(poolObject)\n"
	end

	UpdateEachPoolStr = UpdateEachPoolStr .. "end"
	UpdateEachPool = _EngineFuncs[361](UpdateEachPoolStr, {
		UpdateSoundImpact = UpdateSoundImpact
	})
end

function SetLifeTime(lifeTime)
	LifeTimePool = lifeTime
end

function UpdatePool()
	local time = _CScript.S09231836102136961342571202349857039() / 1000
	local i = 0

	while i < NbActivePool do
		i = i + 1
		local poolObject = PoolActive[i]

		if poolObject.DeadLine < time then
			local scale = 1 - (time - poolObject.DeadLine)

			if scale <= 0 then
				_CScript.S059506694240800257508524023498570398425(poolObject.MotionID, false)
				_FFILocalFuncs[103](PoolScene, poolObject.Object, true)
				table.insert(PoolGraveyard, table.remove(PoolActive, i))

				NbActivePool = NbActivePool - 1
				NbDeadPool = NbDeadPool + 1
				i = i - 1
			elseif scale < 1 then
				_CScript.S061217402718069490757081023498570398425146325(poolObject.MotionID, PoolVisualTransform * scale)
			end
		else
			UpdateEachPool(poolObject)
		end
	end
end

function UpdateSoundImpact(poolObject)
	local reports = _EngineFuncs[213](poolObject.MotionID)
	local nbReport = #reports

	if nbReport ~= poolObject.NbCol then
		local report = reports[1]

		if poolObject.NbCol < nbReport then
			local force = (report.CurrentBodyLinearVelocity - _FFILocalFuncs[65](poolObject.MotionID)):Norm()

			if force > 20 then
				_CScript.S09070326096332005113306202349857039842514(poolObject.PoolSND, report.CurrentBodyWorldPoint, Vector4(1, 0, 0, 0))
				_CScript.S089911207579056319704596023498570(poolObject.PoolSND, SoundPoolImpact)
				_CScript.S090802837791674067141196023498570398(poolObject.PoolSND, "RTPC_ImpactStrength", force)
			end
		end

		poolObject.NbCol = nbReport
	end
end

function SpawnPool(mat, linearVel, angularVel)
	local poolObject = GetPoolObj()
	poolObject.DeadLine = (LifeTimePool * (math.random() * 0.5 + 0.5) + _CScript.S09231836102136961342571202349857039()) / 1000

	table.insert(PoolActive, poolObject)

	NbActivePool = NbActivePool + 1

	_CScript.S061217402718069490757081023498570398425146325(poolObject.MotionID, PoolVisualTransform)
	_CScript.S060516042476841237119268023498570398(poolObject.MotionID, mat)
	_CScript.S06021366987231127570825502349857039842514632(poolObject.MotionID, linearVel)
	_CScript.S058202966575216521117465023498570398425146325(poolObject.MotionID, angularVel)
end

function GetPoolObj()
	local poolObject = nil

	if NbDeadPool > 0 then
		poolObject = table.remove(PoolGraveyard)
		NbDeadPool = NbDeadPool - 1

		_CScript.S059506694240800257508524023498570398425(poolObject.MotionID, true)
		_FFILocalFuncs[103](PoolScene, poolObject.Object, false)
	else
		poolObject = table.remove(PoolActive, 1)
		NbActivePool = NbActivePool - 1
	end

	return poolObject
end
