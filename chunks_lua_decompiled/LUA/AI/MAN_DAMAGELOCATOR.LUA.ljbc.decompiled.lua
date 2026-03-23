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
dofile(".\\LUA\\INPUTS_HEADER.LUA")

WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
GRAPHIC_LISTS = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
local SUPERSAMPLE = 8
local TEXTUREWIDTH = 1
local TEXTUREHEIGHT = 1024 * SUPERSAMPLE
local SPEED = 20
local SPACING = 50
local NB = 3
local SphereFbx = {}
local NextIndex = 1
local NeedToRender = false

for i = 1, NB do
	table.insert(SphereFbx, _CScript.S0425050575272361228949370234985703984251463("./DATA/EngineData/SphereJoel.FBX[damage" .. i .. "]UNIC"))
end

function InitAI()
	this = {
		LUAMediaIndex = _CScript.S03770792633994897650922102349857039842514()
	}
	TextureToReplace = _CScript.S0425050575272361228949370234985703984251463("./DATA/MAPS/UI.tga")
	local mat = Matrix()
	mat.K = -mat.K
	StartTime = {}
	StopTime = {}
	Texture = {}
	SphereMatrix = {}
	TextureComp = _CScript.S0425050575272361228949370234985703984251463("W:" .. TEXTUREWIDTH .. " H:" .. TEXTUREHEIGHT .. " B:4 T:0 Z:0 S:0 M:1 [damageCOMP] VOID")

	for i = 1, NB do
		table.insert(Texture, _CScript.S0425050575272361228949370234985703984251463("W:" .. TEXTUREWIDTH .. " H:" .. TEXTUREHEIGHT .. " B:4 T:0 Z:0 S:0 M:1 [damage" .. i .. "] VOID"))
		_CScript.S0850075043617289165064050234985703984251(SphereFbx[i], TextureToReplace, Texture[i])
		_CScript.S0856056368962943671936970234985703984251(SphereFbx[i], 1, mat)

		StartTime[i] = 0
		StopTime[i] = 0

		_EngineFuncs[275](SphereFbx[i], TextureToReplace, TextureComp)

		SphereMatrix[i] = Matrix()
	end

	_EngineFuncs[377](7, "Render")
end

function UpdateAI()
	local dot = 1
	PlayerMat = _EngineFuncs[352](WORLDIA, 4)
	HeadMat = _EngineFuncs[352](CAMERA, 1)

	if PlayerMat and HeadMat then
		NeedToRender = true

		for i = 1, NB do
			SphereMatrix[i].T = HeadMat.T

			_EngineFuncs[286](SphereFbx[i], SphereMatrix[i])
			_EngineFuncs[359](GRAPHIC_LISTS, "AddFBXToScene_UI_Transparency", SphereFbx[i], 1)

			dot = -HeadMat.K * SphereMatrix[i].J

			if dot > 0.7 and StopTime[i] > _CScript.S09231836102136961342571202349857039() / 1000 + 0.2 then
				StopTime[i] = _CScript.S09231836102136961342571202349857039() / 1000 + 0.2
			end
		end
	end

	if _CScript.S034708515391092310624239023498570398425146(68) then
		SphereMatrix[NextIndex] = HeadMat:Clone()
		StartTime[NextIndex] = _CScript.S09231836102136961342571202349857039() / 1000 + dot * 0.5
		StopTime[NextIndex] = _CScript.S09231836102136961342571202349857039() / 1000 + 1
		NextIndex = NextIndex % NB + 1
	end
end

local ShaderSimple = _EngineFuncs[292]("RETURN(vector0);")
local Shader = _EngineFuncs[292]("\tfloat2 TexCoordFromTarget = TargetCoord.xy / float2(" .. TEXTUREWIDTH .. ", " .. TEXTUREHEIGHT .. ");\n\tfloat wave = cos(TexCoordFromTarget.y*" .. SPACING .. "+vector0.x*" .. SPEED .. [[
)*0.5+0.5;
	float wavecap = pow(wave,10);
	float fadeBack = smoothstep(0.2,2,TexCoordFromTarget.y);
//	float fadeBack = 1;
	float fadeStart = smoothstep(1,0,((1-TexCoordFromTarget.y)*]] .. SPACING .. "/" .. SPEED .. ")-(vector0.x-vector0.y));\n\tfloat fadeStop = smoothstep(1,0,(vector0.x-vector0.z)-((1-TexCoordFromTarget.y)*" .. SPACING .. "/" .. SPEED .. [[
));
	float total = wavecap * fadeBack * fadeStart * fadeStop;
	RETURN(float4(1,0,0,total)*0.5);
]])

function Render()
	if NeedToRender then
		_FFILocalFuncs[199](1, -1, 1)

		if not Inited then
			Inited = true

			_FFILocalFuncs[178](TextureComp)
			_CScript.S089301670716120038480552023498570398(0, Vector4(0.5, 0.5, 0.5, 1))
			_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1), ShaderSimple)
		end

		_CScript.S02071769971596940578820602349857039842514()

		for i = 1, NB do
			_FFILocalFuncs[178](Texture[i])
			_FFILocalFuncs[200](true, true)
			_CScript.S089301670716120038480552023498570398(0, Vector4(_CScript.S09231836102136961342571202349857039() / 1000, StartTime[i], StopTime[i]))
			_CScript.S01181055763692645060762502349857(Vector4(-1, -1, 1, 1), Shader)
		end

		_FFILocalFuncs[178]()
		_CScript.S02071769971596940578820602349857039842514()

		NeedToRender = false
	end
end
