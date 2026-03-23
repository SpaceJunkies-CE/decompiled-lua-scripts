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

CrushBegunTime = {}

function UpdateCrush(timeToKill)
	local crushPush = {}
	local isMasterCache = {}
	local meCol = this.MotionID
	local colInfos = _EngineFuncs[213](meCol)

	for _, info in ipairs(colInfos) do
		local col = info.MediaIndex
		local lua = _CScript.S053800167471736753394882023498570(col)

		if LUA_IsFlagPresent(lua, 2) then
			local isMaster = not LUA_IsFlagPresent(lua, 4) or isMasterCache[lua]

			if isMaster == nil then
				local netID = LUA_GetNetID(lua)
				isMaster = netID and _CScript.S06640856874094908125333102349857039842(netID) or false
				isMasterCache[lua] = isMaster
			end

			if isMaster and not crushPush[col] and info.PenetrationDistance > 0.9 then
				crushPush[col] = lua
			end
		end
	end

	local time = _CScript.S09231836102136961342571202349857039()
	local crushed = {}

	for obj, lua in pairs(crushPush) do
		local crushFactor = _CScript.S0530147145045926080597220234985703984251463(obj)

		if crushFactor > 0.2 then
			_EngineFuncs[349]("crush", crushFactor)

			CrushBegunTime[lua] = CrushBegunTime[lua] or time
			crushed[lua] = true
		end
	end

	local doRebound = false

	for lua, crushBegun in pairs(CrushBegunTime) do
		if crushed[lua] then
			if timeToKill <= time - crushBegun then
				local damageInfos = {
					Damages = 200,
					Type = 4,
					SourceNetID = this.NetID,
					Incidence = Vector4(),
					Normal = Vector4()
				}

				_EngineFuncs[356](lua, "OnDamage", damageInfos)

				CrushBegunTime = {}
				doRebound = true

				break
			end
		else
			CrushBegunTime[lua] = nil
		end
	end

	return doRebound
end
