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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")

RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
SYMETRYBUFFER_C1 = _CScript.S04260337395015127791801002349857("W:640 H:320 B:3 T:4 Z:0 S:0 M:2 [1 GBB RENDER] VOID")
BLURBUFFER_C1 = _CScript.S04260337395015127791801002349857("W:320 H:160 B:3 T:4 Z:0 S:0 M:2 [2 GBB RENDER] VOID")
BLURBUFFER_C2 = _CScript.S04260337395015127791801002349857("W:320 H:160 B:3 T:4 Z:0 S:0 M:2 [3 GBB RENDER] VOID")
GlassNbMips = 4
MyShaderCopy = _EngineFuncs[292]("\tRETURN((FETCH_B(tx0,TexCoord)));\n")
MyShaderLOD_O2 = MyShaderLOD_O2 or _EngineFuncs[292]([[
	float4 Ret = FETCHLOD_B(tx0,TexCoord+float2(vector1.x,vector1.y),vector0.x) ;
	 Ret += FETCHLOD_B(tx0,TexCoord+float2(-vector1.x,vector1.y),vector0.x) ;
	 Ret += FETCHLOD_B(tx0,TexCoord+float2(vector1.x,-vector1.y),vector0.x) ;
	 Ret += FETCHLOD_B(tx0,TexCoord+float2(-vector1.x,-vector1.y),vector0.x) ;
	 Ret*=0.25*0.66666;
	 Ret += FETCHLOD_B(tx0,TexCoord,vector0.x) *0.33333;

	Ret.a = 0;
	RETURN(Ret) ;
]])
MyShaderLOD_Copy = MyShaderLOD_Copy or _EngineFuncs[292]([[
	float4 Ret = FETCHLOD_B(tx0,TexCoord,vector0.x) ;
	Ret.a = 0;
	RETURN(Ret) ;
]])

function ComputeBlurryLOD(TextureSrc, TextureTmp)
	local TextSize = _CScript.S043300792042873622743434023498570(TextureSrc)
	local Max = math.min(TextSize.x, TextSize.y)
	local ViewportInPixels = Vector4(0, 0, TextSize.x, TextSize.y)
	local OnePixel = Vector4(1 / TextSize.x, 1 / TextSize.y, 0, 0) * 2

	_CScript.S01360732760123114066574602349()
	_FFILocalFuncs[178](TextureTmp)
	_FFILocalFuncs[195]()

	ViewportInPixels = ViewportInPixels * 0.498

	for u = 1, GlassNbMips - 1 do
		_CScript.S089301670716120038480552023498570398(1, OnePixel)
		_CScript.S015502021963777908158051023498570398425146(TextureTmp, u)
		_CScript.S0891183274272391766701500234985703984(0, TextureSrc)
		_CScript.S089301670716120038480552023498570398(0, Vector4(u - 1))
		_CScript.S01181055763692645060762502349857(ViewportInPixels, MyShaderLOD_O2)
		_CScript.S015502021963777908158051023498570398425146(TextureSrc, u)
		_CScript.S0891183274272391766701500234985703984(0, TextureTmp)
		_CScript.S089301670716120038480552023498570398(0, Vector4(u))
		_CScript.S01181055763692645060762502349857(ViewportInPixels, MyShaderLOD_Copy)

		ViewportInPixels = ViewportInPixels * 0.5

		_CScript.S015502021963777908158051023498570398425146(TextureSrc, u + 1)
		_CScript.S0891183274272391766701500234985703984(0, TextureTmp)
		_CScript.S089301670716120038480552023498570398(0, Vector4(u))
		_CScript.S01181055763692645060762502349857(ViewportInPixels, MyShaderLOD_O2)

		OnePixel = OnePixel * 2
	end

	_FFILocalFuncs[178]()
end

function COPY_VIEWPORT(ViewportSrc, SRC, ViewportDst, DST)
	_FFILocalFuncs[178](DST)
	_FFILocalFuncs[195]()
	_CScript.S0891183274272391766701500234985703984(0, SRC)
	_CScript.S089301670716120038480552023498570398(0, Vector4(0))
	_CScript.S0121056688927032543407770234985(ViewportDst, ViewportSrc, MyShaderLOD_Copy)
end

function COPY_VIEWPORT_LOD(ViewportSrc, SRC, ViewportDst, DST)
	for u = 1, GlassNbMips do
		_CScript.S015502021963777908158051023498570398425146(DST, u - 1)
		_FFILocalFuncs[195]()
		_CScript.S089301670716120038480552023498570398(0, Vector4(u - 1))
		_CScript.S0891183274272391766701500234985703984(0, SRC)
		_CScript.S0121056688927032543407770234985(ViewportDst, ViewportSrc, MyShaderLOD_Copy)

		ViewportDst = ViewportDst * 0.5
	end
end

function DoGLassBlur(VP1, VP2, V1_BB, V2_BB, DOOsmpl, Stereo_X4, modeSimpleView)
	local ACCUMRENDER = RL_GetACCUMRENDER()

	if not ACCUMRENDER then
		return
	end

	if not BLURBUFFER_C1 then
		return
	end

	if not SYMETRYBUFFER_C1 then
		return
	end

	local ACCUMSIZE = _CScript.S043300792042873622743434023498570(ACCUMRENDER)
	local BLURSIZE = _CScript.S043300792042873622743434023498570(BLURBUFFER_C1)
	local DESTSIZE = _CScript.S043300792042873622743434023498570(SYMETRYBUFFER_C1)

	_CScript.S0167054426215364986506080234985703984251("GLASS_EFFECT")

	local ViewportFullPixel = Vector4(DESTSIZE.x, DESTSIZE.y, DESTSIZE.x, DESTSIZE.y)

	_FFILocalFuncs[173](false, false)
	_CScript.S02071769971596940578820602349857039842514()

	if Stereo_X4 and modeSimpleView == false then
		local ViewportHL = VP1 * DOOsmpl
		local ViewportBL = VP1 * DOOsmpl
		local ViewportHR = VP2 * DOOsmpl
		local ViewportBR = VP2 * DOOsmpl
		ViewportHL.w = (ViewportHL.y + ViewportHL.w) * 0.5
		ViewportBL.y = ViewportHL.w
		ViewportHR.w = (ViewportHR.y + ViewportHR.w) * 0.5
		ViewportBR.y = ViewportHR.w
		local Magic1 = Vector4(0.5, 0.5, 0.5, 0.5) - _FFILocalFuncs[210](Vector4(V1_BB.x, V1_BB.y * -1)) * 0.5 + Vector4(-1 / V1_BB.z, -1 / V1_BB.w, 1 / V1_BB.z, 1 / V1_BB.w) * 0.5
		local Magic2 = Vector4(0.5, 0.5, 0.5, 0.5) - _FFILocalFuncs[210](Vector4(V2_BB.x, V2_BB.y * -1)) * 0.5 + Vector4(-1 / V2_BB.z, -1 / V2_BB.w, 1 / V2_BB.z, 1 / V2_BB.w) * 0.5

		COPY_VIEWPORT(ViewportBL, ACCUMRENDER, Vector4(0, 0, BLURSIZE.x, BLURSIZE.y), BLURBUFFER_C1)
		ComputeBlurryLOD(BLURBUFFER_C1, BLURBUFFER_C2)
		COPY_VIEWPORT_LOD(Vector4(0, 0, 1, 1), BLURBUFFER_C1, _FFILocalFuncs[211](ViewportBL, ViewportFullPixel), SYMETRYBUFFER_C1)
		COPY_VIEWPORT_LOD(Magic1, BLURBUFFER_C1, _FFILocalFuncs[211](ViewportHL, ViewportFullPixel), SYMETRYBUFFER_C1)
		COPY_VIEWPORT(ViewportBR, ACCUMRENDER, Vector4(0, 0, BLURSIZE.x, BLURSIZE.y), BLURBUFFER_C1)
		ComputeBlurryLOD(BLURBUFFER_C1, BLURBUFFER_C2)
		COPY_VIEWPORT_LOD(Vector4(0, 0, 1, 1), BLURBUFFER_C1, _FFILocalFuncs[211](ViewportBR, ViewportFullPixel), SYMETRYBUFFER_C1)
		COPY_VIEWPORT_LOD(Magic2, BLURBUFFER_C1, _FFILocalFuncs[211](ViewportHR, ViewportFullPixel), SYMETRYBUFFER_C1)
	else
		local ViewportL = VP1 * DOOsmpl
		local ViewportR = VP2 * DOOsmpl

		COPY_VIEWPORT(ViewportL, ACCUMRENDER, Vector4(0, 0, BLURSIZE.x, BLURSIZE.y), BLURBUFFER_C1)
		ComputeBlurryLOD(BLURBUFFER_C1, BLURBUFFER_C2)
		COPY_VIEWPORT_LOD(Vector4(0, 0, 1, 1), BLURBUFFER_C1, _FFILocalFuncs[211](ViewportL, ViewportFullPixel), SYMETRYBUFFER_C1)

		if modeSimpleView == false then
			COPY_VIEWPORT(ViewportR, ACCUMRENDER, Vector4(0, 0, BLURSIZE.x, BLURSIZE.y), BLURBUFFER_C1)
			ComputeBlurryLOD(BLURBUFFER_C1, BLURBUFFER_C2)
			COPY_VIEWPORT_LOD(Vector4(0, 0, 1, 1), BLURBUFFER_C1, _FFILocalFuncs[211](ViewportR, ViewportFullPixel), SYMETRYBUFFER_C1)
		end
	end

	_CScript.S00811662285112949213103702349857039842()
end
