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
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")

local TrailIDX = 0
local Trails = {}
local AsyncCommands = {}
local CAMERA, TrailTexture = nil
local TrailShader = _EngineFuncs[292]([[
	float3 camPos = FBX_vector1.xyz;
	float nearFadeFactor = FBX_vector1.w;
	float dist = length(camPos - WorldPos);
	float distFactor = nearFadeFactor * saturate((dist - 0) * 0.001) * 0.8 + (1 - nearFadeFactor) * 1;
	float4 R = FETCHLOD_A(tx0, TexCoord,0) * VertexCol;
	float tmf = FBX_vector0.x;
	R.rgb *= tmf * distFactor;
	R.a = 0;
	RETURN(R);
]])

function PreloadAI()
	CAMERA = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")
	TrailTexture = MEDIA_Preload("./DATA/Assets/FX/Trail.png")

	return MediasToPreload
end

function InitAI()
	_EngineFuncs[377](180, "DisplayAI", 2147483648.0)
end

function DisplayAI()
	ExecAsyncCommands()

	local camMat = _EngineFuncs[352](CAMERA, 1)
	local tmf = TONEMAP_GetSoftStat() * 100

	_CScript.S093615797287005632025531023498570398(camMat, tmf)
	_CScript.S07370095462542705278295602349857("Trails")

	for idx, trail in pairs(Trails) do
		_CScript.S07370095462542705278295602349857(trail.Name)

		if not trail.IsAsync and _CScript.S09480039392273237419159402349857(trail.ResourceIDX) then
			AddFBXToScene(trail.DynMesh)
		end

		_CScript.S0739085425373811416208320234985()
	end

	_CScript.S0739085425373811416208320234985()
end

function OnLoadWorld()
	for idx, trail in pairs(Trails) do
		_EngineFuncs[351]("OnLoadWorld = trail has not been manually destroyed (auto clear) = " .. trail.Name)
		_EngineFuncs[296](trail.ResourceIDX)
		_EngineFuncs[296](trail.DynMesh)
	end

	Trails = {}
	AsyncCommands = {}
	TrailIDX = 0
end

function CreateTrailAsync()
	local _, parentName, _ = _EngineFuncs[365](1)
	TrailIDX = TrailIDX + 1
	local resourceIDX = MEDIA_Preload("1 [Trail_" .. TrailIDX .. "] TRAIL")
	local dynMesh = MEDIA_Preload("1 [Trail_" .. TrailIDX .. "] MESHDYN")
	Trails[TrailIDX] = {
		IsAsync = true,
		ResourceIDX = resourceIDX,
		DynMesh = dynMesh,
		Name = tostring(parentName)
	}

	return TrailIDX
end

function InitTrailAsync(TrailIDX, Params)
	if false then
		return
	end

	local trail = Trails[TrailIDX]

	if trail then
		if not trail.IsAsync then
			_EngineFuncs[351]("LIB_TRAIL = trying to init trail async while trail is ready to use")

			return
		end

		if not _CScript.S0427097092706268675145110234985703984251(trail.ResourceIDX) or not _CScript.S0427097092706268675145110234985703984251(trail.DynMesh) then
			_EngineFuncs[351]("LIB_TRAIL = trying to init trail async while trail medias are not finished loaded")

			return
		end

		if (not Params.EmitterScene or not Params.EmitterObject) and not Params.Offset then
			_EngineFuncs[351]("LIB_TRAIL = trying to init trail async without EmitterScene and EmitterObject OR Offset")

			return
		end

		_CScript.S08620667089072943714790102349857039842514632527(trail.DynMesh, 0, TrailShader, Shader_Transp)
		_CScript.S09141530780898188106153502349857039842514632(trail.DynMesh, 0, 0, 0, TrailTexture)
		_FFILocalFuncs[105](trail.DynMesh, 0, 2)
		_FFILocalFuncs[2](trail.ResourceIDX, trail.DynMesh, Params.EmitterScene, Params.EmitterObject)

		trail.IsAsync = false

		SetTrailParams(TrailIDX, Params)
	end
end

function CreateTrail(Params)
	if (not Params.EmitterScene or not Params.EmitterObject) and not Params.Offset then
		_EngineFuncs[351]("LIB_TRAIL = trying to create trail without EmitterScene and EmitterObject OR Offset")

		return nil
	end

	local _, parentName, _ = _EngineFuncs[365](1)
	TrailIDX = TrailIDX + 1
	local resourceIDX = _CScript.S0425050575272361228949370234985703984251463("1 [Trail_" .. TrailIDX .. "] TRAIL")
	local dynMesh = _CScript.S0425050575272361228949370234985703984251463("1 [Trail_" .. TrailIDX .. "] MESHDYN")
	Trails[TrailIDX] = {
		ResourceIDX = resourceIDX,
		DynMesh = dynMesh,
		Name = tostring(parentName)
	}

	_CScript.S08620667089072943714790102349857039842514632527(dynMesh, 0, TrailShader, Shader_Transp)
	_CScript.S09141530780898188106153502349857039842514632(dynMesh, 0, 0, 0, TrailTexture)
	_FFILocalFuncs[105](dynMesh, 0, 2)
	_FFILocalFuncs[2](resourceIDX, dynMesh, Params.EmitterScene, Params.EmitterObject)
	SetTrailParams(TrailIDX, Params)

	return TrailIDX
end

local function Async(command)
	table.insert(AsyncCommands, command)
end

function DestroyTrail(TrailIDX)
	if false then
		return
	end

	Async(function ()
		local trail = Trails[TrailIDX]

		if trail then
			_EngineFuncs[296](trail.ResourceIDX)
			_EngineFuncs[296](trail.DynMesh)

			Trails[TrailIDX] = nil
		end
	end)
end

function StartTrail(TrailIDX)
	if false then
		return
	end

	Async(function ()
		local trail = Trails[TrailIDX]

		if trail and not trail.IsAsync then
			_CScript.S0946056490539922210492650234985(trail.ResourceIDX)
		end
	end)
end

function StopTrail(TrailIDX)
	if false then
		return
	end

	Async(function ()
		local trail = Trails[TrailIDX]

		if trail and not trail.IsAsync then
			_CScript.S094715596133678579214948023498(trail.ResourceIDX)
		end
	end)
end

function SetTrailParams(TrailIDX, Params)
	if false then
		return
	end

	Async(function ()
		local trail = Trails[TrailIDX]

		if trail and not trail.IsAsync then
			ApplyTrailParams(TrailIDX, trail.ResourceIDX, Params)
		end
	end)
end

function ApplyTrailParams(TrailIDX, ResourceIDX, Params)
	if Trails[TrailIDX] == nil then
		return
	end

	if Params.Lifetime then
		_CScript.S0938118958160726946475420234985703984(ResourceIDX, Params.Lifetime)
	end

	if Params.Color then
		_CScript.S0933095457837677295524050234985703(ResourceIDX, Params.Color)
	end

	if Params.Stride then
		_CScript.S09401584582174666296669302349857039(ResourceIDX, Params.Stride)
	end

	if Params.Tiling then
		_CScript.S09420472840859605223440802349857039(ResourceIDX, Params.Tiling)
	end

	if Params.Width then
		_CScript.S0945050600991348423994550234985703(ResourceIDX, Params.Width)
	end

	if Params.Intensity then
		_CScript.S09370867941114226951579002349857039842(ResourceIDX, Params.Intensity)
	end

	if Params.Tesselation then
		_CScript.S0941182725220074340944430234985703984251(ResourceIDX, Params.Tesselation)
	end

	if Params.FadeInDistance then
		_CScript.S0934052620226448614833740234985703984251463(ResourceIDX, Params.FadeInDistance)
	end

	if Params.FadeInTime then
		_CScript.S093514719017947077215317023498570398425(ResourceIDX, Params.FadeInTime)
	end

	if Params.UseNearFade ~= nil then
		_CScript.S0943153547007228705589980234985703984251(ResourceIDX, Params.UseNearFade)
	end

	if Params.Offset then
		_CScript.S09390744337806062504330102349857039(ResourceIDX, Params.Offset)
	end

	if Params.ReferentialMatrix then
		_EngineFuncs[4](ResourceIDX, Params.ReferentialMatrix)
	end

	if Params.UseVRCameraCorrection ~= nil then
		_CScript.S09441731574373449546212202349857039842514632527848(ResourceIDX, Params.UseVRCameraCorrection)
	end
end

function ExecAsyncCommands()
	for _, command in ipairs(AsyncCommands) do
		command()
	end

	AsyncCommands = {}
end
