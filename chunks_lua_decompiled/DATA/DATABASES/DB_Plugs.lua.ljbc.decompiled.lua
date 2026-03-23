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
	DbDescriptor = {
		SortType = "IsDbElementBeforeByShopInfo",
		NeedShopInfo = true
	},
	DbElements = {
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Bat_ears_scifi/PLUG_Bat_ears_scifi.FBX",
			NameLocID = "PLUG_Bat_ears_scifi"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Centurion_crest/PLUG_Centurion_crest.FBX",
			NameLocID = "PLUG_Centurion_crest"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Crest_02_scifi/PLUG_Crest_02_scifi.FBX",
			NameLocID = "PLUG_Crest_02_scifi"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Crest_scifi/PLUG_Crest_scifi.FBX",
			NameLocID = "PLUG_Crest_scifi"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Fin/PLUG_Fin.FBX",
			NameLocID = "PLUG_Fin"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Halo/PLUG_Halo.FBX",
			NameLocID = "PLUG_Halo"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Horn_01/PLUG_Horn_01.FBX",
			NameLocID = "PLUG_Horn_01"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Horn_samurai/PLUG_Horn_samurai.FBX",
			NameLocID = "PLUG_Horn_samurai"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Knight_crest/PLUG_Knight_crest.FBX",
			NameLocID = "PLUG_Knight_crest"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Rabbit_ears_scifi/PLUG_Rabbit_ears_scifi.FBX",
			NameLocID = "PLUG_Rabbit_ears_scifi"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Barley_sugar/PLUG_Barley_sugar.FBX",
			NameLocID = "PLUG_Barley_sugar"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Christmas_reindeer/PLUG_Christmas_reindeer.FBX",
			NameLocID = "PLUG_Christmas_reindeer"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Gift_node/PLUG_Gift_node.FBX",
			NameLocID = "PLUG_Gift_node"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Reindeer_horn/PLUG_Reindeer_horn.FBX",
			NameLocID = "PLUG_Reindeer_horn"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Rabbit_ears_scifi/PLUG_Rabbit_ears_scifi_Blue.FBX",
			NameLocID = "PLUG_Rabbit_ears_scifi"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Rabbit_ears_scifi/PLUG_Rabbit_ears_scifi_Green.FBX",
			NameLocID = "PLUG_Rabbit_ears_scifi"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Rabbit_ears_scifi/PLUG_Rabbit_ears_scifi_Yellow.FBX",
			NameLocID = "PLUG_Rabbit_ears_scifi"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Rabbit_ears_scifi/PLUG_Rabbit_ears_scifi_Pink.FBX",
			NameLocID = "PLUG_Rabbit_ears_scifi"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Easter_Egg/PLUG_Easter_Egg.FBX",
			NameLocID = "PLUG_Easter_Egg"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Dracula_chest/PLUG_Dracula_chest.FBX",
			NameLocID = "PLUG_Dracula_chest"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Dragon_horn/PLUG_Dragon_horn.FBX",
			NameLocID = "PLUG_Dragon_horn"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Dragon_wings/PLUG_Dragon_wings.FBX",
			NameLocID = "PLUG_Dragon_wings"
		},
		{
			FbxPath = "./DATA/Assets/Characters/PLUG/Valkyrie/PLUG_Valkyrie.FBX",
			NameLocID = "PLUG_Valkyrie"
		}
	}
}
