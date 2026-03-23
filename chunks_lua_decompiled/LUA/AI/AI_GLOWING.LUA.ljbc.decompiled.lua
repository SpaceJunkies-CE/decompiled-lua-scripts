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

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_BREAKABLE.LUA")
dofile(".\\LUA\\AI\\LIB_COLLISION.LUA")

GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
local Damage = 0

function InitAI(object)
	this = object

	if this.AllObj then
		for i = 0, _CScript.S08081604352425379654006602349857039842514(this.SceneMediaIndex) - 1 do
			local motionid = _EngineFuncs[200](this.SceneMediaIndex, i)

			if motionid > 0 then
				_CScript.S06100168556463127162657602349857039842514(motionid, 0.9)
				OnLuaEnd(function ()
					_CScript.S0519022455702650213672750234985703984(motionid)
				end)
				_CScript.S0606162006387041409085600234985703(motionid, this.NetName)

				if this.NoCollision then
					_EngineFuncs[212](motionid, false)
				end
			end
		end
	elseif this.MotionStaticMeshName then
		this.MotionStaticMeshObj = _EngineFuncs[272](this.SceneMediaIndex, this.MotionStaticMeshName)

		if this.MotionStaticMeshObj == nil then
			error(string.format("Invalid static mesh \"%s\" in fbx \"%s\"", this.MotionStaticMeshName, _EngineFuncs[295](this.SceneMediaIndex)))
		end

		if this.MotionStaticMeshObj >= 0 then
			this.MotionStaticID = _EngineFuncs[200](this.SceneMediaIndex, this.MotionStaticMeshObj)

			_CScript.S06100168556463127162657602349857039842514(this.MotionStaticID, this.Restitution)
			OnLuaEnd(function ()
				_CScript.S0519022455702650213672750234985703984(this.MotionStaticID)
			end)
			_CScript.S0606162006387041409085600234985703(this.MotionStaticID, this.NetName)
		end

		if this.NoCollision then
			_EngineFuncs[212](this.MotionStaticID, false)
		end
	end

	this.MotionID = this.MotionStaticID

	LIB_Init()

	this.ScaleMultiplicator = this.ScaleMultiplicator or 1
	this.SndID = _CScript.S089407029592557573503077023498570398("Glowing:" .. _CScript.S03770792633994897650922102349857039842514())

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.J)
	_EngineFuncs[377](100, "UpdateAI")
end

function UpdateAI()
	if _CScript.S06640856874094908125333102349857039842(this.NetID) == true then
		CollisionDetection()
	end

	LIB_Update()

	local factor = math.max(0, math.min(Damage / this.MaxShot, 1))^0.9
	Damage = math.max(0, Damage - this.DamageDecrementBySecond * _CScript.S0920048163272665575829650234985703984() * 0.001)

	if this.DebugDamage then
		Damage = this.DebugDamage
	end

	local redComponent = this.GlowColor * factor
	local whiteComponent = factor^6 * Vector4(1, 1, 1, 1) * (math.exp(factor) - 1) / math.exp(1)
	local finalColor = redComponent + whiteComponent

	if factor > 0 then
		_EngineFuncs[359](GraphicLists, "AddLight", 2, this.Matrix.I, this.Matrix.T, finalColor, this.MaxLightRange * factor, false, false)
	end

	local VMul = Vector4(factor, factor, factor, factor)

	_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 0, VMul)
	_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 1, finalColor)

	local selfIllum = math.max(factor * this.MaxSelfIllum, this.MinSelfIllum or 0)

	_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 2, Vector4(0, 0, 0, selfIllum))
	_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 3, Vector4(0, 0, 0, selfIllum))
end

function OnNewCollision(collisionInfos)
	if _FFILocalFuncs[71](collisionInfos.OtherMotionID) then
		local damageInfos = collisionInfos

		OnDamage(damageInfos)
	end
end

function DoAbsrobRebound()
	return true
end

function OnDamage(damageInfos, isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "OnDamage", PrepareDamageForNet(damageInfos), true)
	end

	Damage = math.min(Damage + 1, this.MaxShot)

	if this.BreakOnOverload and this.MaxShot <= Damage then
		BreakableOnDamage(damageInfos)
	end
end
