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
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
RayTypes = {
	{
		lightFactor = 0.4,
		radius = 15,
		lightRadius = 950,
		txtname = "./data/assets/fx/glow-lazers4.tga",
		fadin = 0.05,
		length = 1000,
		fadout = 0.05,
		txtdiscname = "./data/assets/fx/glow-lazers3.tga",
		tile = 1,
		color = Vector4(1, 0.5, 1, 1) * 1.3
	},
	{
		lightFactor = 0.5,
		radius = 5,
		lightRadius = 950,
		txtname = "./data/assets/fx/glow-lazers2.tga",
		fadin = 0.1,
		length = 750,
		fadout = 0.05,
		txtdiscname = "./data/assets/fx/glow-lazers3.tga",
		tile = 1,
		color = Vector4(1, 0.55, 0.45, 1) * 1.5
	},
	{
		lightFactor = 0.55,
		radius = 11,
		length = 1200,
		txtname = "./data/assets/fx/glow-lazers4.tga",
		lightRadius = 700,
		txtdiscname = "./data/assets/fx/glow-lazers3.tga",
		color = Vector4(0.5, 0.5, 1, 1) * 1.75
	},
	[4] = {
		lightFactor = 0.5,
		radius = 10,
		lightRadius = 950,
		txtname = "./data/assets/fx/glow-lazers2.tga",
		fadin = 0.1,
		length = 7000,
		fadout = 0.05,
		txtdiscname = "./data/assets/fx/glow-lazers3.tga",
		tile = 1,
		color = Vector4(0.45, 0.55, 1, 1) * 1.5
	}
}
SpriteShader = _EngineFuncs[292]([[
	float3 dir = normalize(WorldPos.xyz - vector1.xyz);
	float angleAtt = abs(dot(dir,PosNormale));
	float4 CC = FETCH3CLAMP_A(tx0,float3(TexCoord,0)) * FBX_vector0;
	CC.xyz = pow(CC.xyz, 2.2f);
	CC.w = smoothstep(FBX_vector1.x, FBX_vector1.y, angleAtt);
	CC.w = pow(CC.w, 2.2f);

    // For Add alpha. (with alphapremult)
	CC.xyz *= CC.w;
	CC.w = 0;

	RETURN(CC);
]])
RayShader = _EngineFuncs[292]([[
	float3 dir = normalize(WorldPos.xyz - vector1.xyz);
	float angleAtt = abs(dot(dir,PosNormale));
	float4 CC = FETCH3_A(tx0,float3(TexCoord,0)) * FBX_vector0 * VertexCol;
	CC.xyz = pow(CC.xyz, 2.2f);
//	CC.w = pow(angleAtt,FBX_vector1.x);
	CC.w *= smoothstep(FBX_vector1.x, FBX_vector1.y, angleAtt);
	CC.w = pow(CC.w, 2.2f);

	    // For Add alpha. (with alphapremult)
//		CC.xyz *= FBX_vector1.y;
		CC.xyz *= CC.w;
		CC.w = 0;

		RETURN(CC);
]])

function PreloadAI()
	local nbTypes = 0

	for typ, params in pairs(RayTypes) do
		params.texture = MEDIA_Preload(params.txtname)
		params.texturedisc = MEDIA_Preload(params.txtdiscname)
		params.index = nbTypes
		params.bag = _CScript.S04260337395015127791801002349857("[V]MANRAY" .. typ .. ".BAG")
		nbTypes = nbTypes + 1
	end

	RayDyn = MEDIA_Preload(nbTypes .. " [GUN RAYS" .. _CScript.S03770792633994897650922102349857039842514() .. "] MESHDYN")
	RayDynDisc = MEDIA_Preload(nbTypes .. " [GUN RAYS DISK" .. _CScript.S03770792633994897650922102349857039842514() .. "] MESHDYN")

	return MediasToPreload
end

local function initDynObj(dyn, shader, i, texture, color, smoothstep)
	_CScript.S08620667089072943714790102349857039842514632527(dyn, i, shader, Shader_Transp)
	_CScript.S09141530780898188106153502349857039842514632(dyn, i, 0, 0, texture)
	_FFILocalFuncs[105](dyn, i, 2)
	_FFILocalFuncs[213](dyn, i, 0, color)
	_FFILocalFuncs[213](dyn, i, 1, smoothstep)
end

function InitAI()
	for _, params in ipairs(RayTypes) do
		local shader = params.tile and RayShader or SpriteShader

		initDynObj(RayDyn, shader, params.index, params.texture, params.color, Vector4(0, 1e-06, 0))
		initDynObj(RayDynDisc, SpriteShader, params.index, params.texturedisc, params.color * 1.2, Vector4(0.999, 1, 0))
	end

	_CScript.S079415460045239319249421023498570398425146(RayDyn, true)
	_CScript.S079415460045239319249421023498570398425146(RayDynDisc, true)
	_EngineFuncs[377](180, "displayAllRays", 1)
end

local emptyArray = {}

function displayAllRays()
	local cam = _EngineFuncs[352](CameraLua, 0)
	local headMat = cam.HeadtoCameraMat * cam.CameraMat
	local camPos = headMat.T:Clone()

	if camPos == nil then
		_EngineFuncs[351]("[GPP][MAN_RAY]cam proxy return a nil campos (Oh dear, are we in trouble ?)")
	end

	_CScript.S081711314575663194671414023498570(RayDyn)
	_CScript.S081711314575663194671414023498570(RayDynDisc)

	for _, params in ipairs(RayTypes) do
		local bag = params.bag

		_CScript.S0037115301515475976860730234(bag)

		if _CScript.S002917129185647812613225023498570(bag) > 0 then
			local i = params.index

			_FFILocalFuncs[103](RayDyn, i, false)
			_FFILocalFuncs[103](RayDynDisc, i, false)

			local err = nil

			if params.tile then
				err = _FFILocalFuncs[247](RayDyn, i, bag, emptyArray, camPos, params.tile, params.radius, params.fadin, params.fadout)
			else
				err = _FFILocalFuncs[249](RayDyn, i, bag, emptyArray, camPos, params.radius)
			end

			err = err or _FFILocalFuncs[248](RayDynDisc, i, bag, emptyArray, camPos, params.radius * 2)

			if err then
				_EngineFuncs[349](err)
			end
		end
	end

	AddFBXToScene(RayDyn)
	AddFBXToScene(RayDynDisc)
end

function getRayType(type)
	return RayTypes[type]
end
