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
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")

FreeImpacts = {}

for i = 0, 9 do
	table.insert(FreeImpacts, i)
end

ShownImpacts = {}
ImpactFbxs = {}
ImpactNegFbxs = {}
ImpactCtrFbxs = {}

function PreloadAI()
	for i = 0, 9 do
		local id = i
		ImpactFbxs[i] = MEDIA_Preload("1 5 2 [Impact:" .. id .. "] MODEL")
		ImpactNegFbxs[i] = MEDIA_Preload("1 5 2 [ImpactNeg:" .. id .. "] MODEL")
		ImpactCtrFbxs[i] = MEDIA_Preload("1 5 2 [ImpactCtr:" .. id .. "] MODEL")
	end

	Bag = _CScript.S04260337395015127791801002349857("MANIMPACT.BAG")

	return MediasToPreload
end

function GetImpactBag()
	return Bag
end

function InitAI()
	_EngineFuncs[377](180, "displayAllImpacts")
end

local VECTOR_I = Vector4(1, 0, 0, 0)
local VECTOR_K = Vector4(0, 0, 1, 0)
local VECTOR_U = Vector4(1, 1, 1, 0)

function displayAllImpacts()
	_CScript.S0037115301515475976860730234(Bag)

	for i = 0, _CScript.S002917129185647812613225023498570(Bag) - 1 do
		if #FreeImpacts ~= 0 then
			local pos, dir, hideRing, color = _EngineFuncs[389](Bag, i)
			local index = table.remove(FreeImpacts)
			ShownImpacts[index] = {
				time = 0,
				pos = pos,
				dir = dir,
				hideRing = hideRing,
				color = color
			}
		end
	end

	local tone = TONEMAP_GetSoftStat() * 30

	for index, impact in pairs(ShownImpacts) do
		impact.time = impact.time + _CScript.S0920048163272665575829650234985703984()

		if impact.time > 700 then
			freeImpact(index)
		else
			local lifeFactor = impact.time / 700

			if not impact.hideRing then
				local strength = lifeFactor^0.8
				local color = impact.color * (1 - strength) * 0.06 * tone
				local radius = 100 * strength
				local fbx = ImpactFbxs[index]
				local mat = _FFILocalFuncs[146](impact.pos, _FFILocalFuncs[126](impact.dir, VECTOR_I), Vector4(0.1 * radius, radius, radius, 0))

				_EngineFuncs[286](fbx, mat)
				AddFBXToScene_VolumetricFog(fbx, color)

				local fbx = ImpactNegFbxs[index]

				_CScript.S03141148186582572542421402349857039842514(mat, -0.95)
				_EngineFuncs[286](fbx, mat)
				_CScript.S03211707961981109325880502349857039842514(color, 1.5)
				AddFBXToScene_VolumetricFog(fbx, color)
			end
		end
	end
end

function freeImpact(index)
	table.insert(FreeImpacts, index)

	ShownImpacts[index] = nil
end
