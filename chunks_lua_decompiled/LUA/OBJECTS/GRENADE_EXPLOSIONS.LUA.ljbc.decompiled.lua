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

dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")

GRAPHIC_LISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
GRENADE_EXPLOSION_BAG = _CScript.S04260337395015127791801002349857("[V,F] GRENADE_EXPLOSION.BAG")
CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")

dofile(".\\LUA\\INPUTS_HEADER.LUA")

function InitExplosions()
	ExplosionStack = {}
	ExplosionStackIndex = 1

	for i = 1, 8 do
		ExplosionStack[i] = {
			Fbx = _CScript.S04260337395015127791801002349857("1 4 2 [EXPLOSIONAREA" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. i .. "]MODEL"),
			LifeTime = 0
		}
	end
end

function EventFinishedLoaded(FinishedMedia)
	if FinishedMedia == GRAPHIC_LISTS then
		InitExplosions()
	elseif FinishedMedia == GRENADE_EXPLOSION_BAG then
		_CScript.S00351648439434560188607502349857039(GRENADE_EXPLOSION_BAG, true)
	end
end

function Explosion(Position, Radius)
	if not ExplosionStack then
		return
	end

	Position.w = 1
	ExplosionStackIndex = ExplosionStackIndex + 1

	if ExplosionStackIndex > #ExplosionStack then
		ExplosionStackIndex = 1
	end

	ExplosionStack[ExplosionStackIndex].Position = Position
	ExplosionStack[ExplosionStackIndex].Radius = Radius or 500
	ExplosionStack[ExplosionStackIndex].LifeTime = 3000
end

function Update()
	if not ExplosionStack then
		return
	end

	local Numb = _CScript.S002917129185647812613225023498570(GRENADE_EXPLOSION_BAG)

	for ui = 1, Numb do
		local Position, Radius = _EngineFuncs[389](GRENADE_EXPLOSION_BAG, ui - 1)

		Explosion(Position, Radius)
	end

	for i = 1, #ExplosionStack do
		if ExplosionStack[i].LifeTime > 0 then
			local factor = nil
			local time = 3000 - ExplosionStack[i].LifeTime

			if time < 100 then
				factor = time / 100
			else
				factor = 1 - (time - 100) / 2900
			end

			local mat = Matrix()
			mat = mat * ExplosionStack[i].Radius * factor^3
			mat.T = ExplosionStack[i].Position

			_EngineFuncs[286](ExplosionStack[i].Fbx, mat)

			local color = Vector4(1, 0, 0, 1) * 0.0005 * factor

			_EngineFuncs[359](GRAPHIC_LISTS, "AddFBXToScene_VolumetricFog", ExplosionStack[i].Fbx, color)

			ExplosionStack[i].LifeTime = ExplosionStack[i].LifeTime - _CScript.S0920048163272665575829650234985703984()
		end
	end
end

_EngineFuncs[377](100, "Update")

function End()
	return
end
