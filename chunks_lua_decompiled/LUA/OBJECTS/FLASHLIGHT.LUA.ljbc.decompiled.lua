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

GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
CameraLua = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
FLASHLIGHT = _CScript.S04260337395015127791801002349857(".\\DATA\\Assets\\Props\\FlashLight.FBX")

dofile(".\\LUA\\INPUTS_HEADER.LUA")

SPRITEFARM_STACK = _CScript.S04260337395015127791801002349857("[V,V,V,V,T,I,I,B,B,I] SPRITEFARM_STACK.BAG")
RENDERTEXTURE = _CScript.S04260337395015127791801002349857("W:512 H:256 B:3 T:4 Z:0 S:0 M:1 [RENDERTEXTURE TEST] VOID")
motion = _CScript.S04260337395015127791801002349857("1 1 3 [FLASHLIGHT] MODEL")
motion_init = false
Enabled = false
LightTable = {}
Angle = 0
MAX_LIGHT = 40
LIGHTCOUNTER = 0
NEON_FBX = _CScript.S04260337395015127791801002349857("./data/enginedata/cylinder.fbx")

function Update()
	local CamMat = _EngineFuncs[352](CameraLua, 0)

	if CamMat.IsGameMode then
		return
	end

	CamMat = CamMat and CamMat.CameraMat

	if _CScript.S03361168572239815025719602349857039842(8) then
		LightTable = {}
	end

	LockedCamMat = LockedCamMat or CamMat

	if CamMat and (_CScript.S033705302763454753626508023498570398425146325(9) or #LightTable == -10) then
		LIGHTCOUNTER = #LightTable + 1
		LightTable[LIGHTCOUNTER] = {
			torchDir = CamMat.K * -1
		}

		LightTable[LIGHTCOUNTER].torchDir:Normalize()

		LightTable[LIGHTCOUNTER].torchPos = CamMat.T:Clone() + CamMat.K * -1000 * 0 + CamMat.I * 10
		local NR = 200
		LightTable[LIGHTCOUNTER].torchDir.w = 1.51
		LightTable[LIGHTCOUNTER].torchColor = Vector4(1, 1, 1, 1) * 4.5 - _FFILocalFuncs[201]() * 0.75
		LightTable[LIGHTCOUNTER].torchColor.w = 0.5
		LightTable[LIGHTCOUNTER].Falloff = 0.9
		LockedCamMat = CamMat:Clone()
		Enabled = true
	end

	for i = 1, MAX_LIGHT do
		if LightTable[i] then
			local LigthLife2 = 1
			local torchColor = LightTable[i].torchColor:Clone()

			AddKeyLight(_EngineFuncs[363]() + i + 123321, 1, LightTable[i].torchDir, LightTable[i].torchPos, torchColor * 2 * LigthLife2 * 0.15, 2500, true, true, LightTable[i].Falloff)

			local L = LightTable[i].torchPos * 1
			L.w = 500
			local FastLightNeg = LightTable[i].torchPos:Clone()
			local FastLightDir = LightTable[i].torchDir:Clone()
			FastLightDir.w = 10000
			FastLightNeg.w = 1000
			local CCCCol = Vector4(-1, -1, -1, 0) * -0.5
			NEON_FBX_Matrix = _FFILocalFuncs[152](_FFILocalFuncs[140](LightTable[i].torchDir, Vector4(0, 0, 1, 0)))
			NEON_FBX_Matrix.I = NEON_FBX_Matrix.I * 0.025
			NEON_FBX_Matrix.J = NEON_FBX_Matrix.J * 0.025
			NEON_FBX_Matrix.K = NEON_FBX_Matrix.K * LightTable[i].torchDir.w * 0.01
			NEON_FBX_Matrix.T = LightTable[i].torchPos:Clone()
			NEON_FBX_Matrix.T.w = 1

			_CScript.S0863045077501208287361270234985703984251(NEON_FBX, 0, Vector4(1, 1, 1, 1))
			_CScript.S0863045077501208287361270234985703984251(NEON_FBX, 1, Vector4(1, 1, 1, 1))
			_CScript.S0863045077501208287361270234985703984251(NEON_FBX, 2, Vector4(1, 1, 1, 1))
			_CScript.S0863045077501208287361270234985703984251(NEON_FBX, 3, Vector4(0, 0, 0, 1))
		end
	end

	Angle = Angle + 0.005
	OffsetCoiunter = OffsetCoiunter or 0
	OffsetCoiunter = OffsetCoiunter + 0.01
	local Offset = Vector4(math.cos(OffsetCoiunter), math.sin(OffsetCoiunter), 0, 2) * 50

	if LockedCamMat then
		-- Nothing
	end
end

_EngineFuncs[377](100, "Update")

function End()
	BigString = WriteTable("LightTable =", LightTable)
	BigString = WriteTable("\nLightTable =", LightTable)

	_EngineFuncs[306](BigString)
end
