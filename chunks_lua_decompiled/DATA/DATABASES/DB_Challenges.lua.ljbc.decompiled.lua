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

return {
	DbElements = {
		[19] = {
			Target = 50,
			DebugName = "TRP_KILL50SHOTGUN",
			Type = 1,
			Filters = {
				Weapon = 12
			}
		},
		[20] = {
			Target = 50,
			DebugName = "TRP_KILL50SLINGSHOT",
			Type = 1,
			Filters = {
				Weapon = 4
			}
		},
		[21] = {
			Target = 50,
			DebugName = "TRP_KILL50RAILGUN",
			Type = 1,
			Filters = {
				Weapon = 5
			}
		},
		[22] = {
			Target = 50,
			DebugName = "TRP_KILL50SUNBLASTER",
			Type = 1,
			Filters = {
				Weapon = 1
			}
		},
		[23] = {
			Target = 50,
			DebugName = "TRP_KILL50ROCKET_LAUNCHER",
			Type = 1,
			Filters = {
				Weapon = 2
			}
		},
		[24] = {
			Target = 50,
			DebugName = "TRP_KILL50DOUBLE_BARREL",
			Type = 1,
			Filters = {
				Weapon = 7
			}
		},
		[25] = {
			Target = 50,
			DebugName = "TRP_KILL50GATLING",
			Type = 1,
			Filters = {
				Weapon = 6
			}
		},
		[26] = {
			Target = 50,
			DebugName = "TRP_KILL50HS",
			Type = 1,
			Filters = {
				Headshot = true
			}
		},
		[16] = {
			Target = 10,
			DebugName = "TRP_KILL10SOLARSWORD",
			Type = 1,
			Filters = {
				Weapon = 8
			}
		},
		[17] = {
			Target = 1,
			DebugName = "TRP_KILL_LURE",
			Type = 1,
			Filters = {
				Weapon = 17
			}
		},
		[30] = {
			Target = 50,
			DebugName = "TRP_KILL_LURE",
			Type = 1,
			Filters = {
				Weapon = 17
			}
		},
		[15] = {
			Target = 1,
			DebugName = "TRP_KILL_EXPLODING_WEAPON",
			Type = 1,
			Filters = {
				DamageType = 14
			}
		},
		[27] = {
			DebugName = "TRP_SHIELD10000DAMAGE",
			Target = 10000,
			Filters = {
				DamageType = 14
			}
		},
		[29] = {
			DebugName = "TRP_EMP10",
			Target = 10
		},
		[28] = {
			DebugName = "TRP_SONAR10",
			Target = 10
		},
		[14] = {
			DebugName = "TRP_LOOT10BOXES",
			Target = 10
		}
	}
}
