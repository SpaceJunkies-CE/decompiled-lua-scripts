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

CubeMapGeometryRenderer = _CScript.S0425050575272361228949370234985703984251463("500 30 2 MODEL")
MyShaderCopy_P = _EngineFuncs[292]("#define HDR_MINIF " .. tostring(HDR_MINIF) .. [[
 

	RETURN((FETCHCLAMP_B(tx0,TexCoord*float2(1,1.0)+float2(0.5,1.0)))*HDR_MINIF);
	]])

function GET_CUBEMAP_CAMERA(cmc)
	local MatrixCam = Matrix()

	if cmc == 5 then
		MatrixCam = _FFILocalFuncs[153](MatrixCam, "Z", 3.1415927)
	elseif cmc == 4 then
		MatrixCam = _FFILocalFuncs[153](MatrixCam, "X", -3.1415927)
	elseif cmc == 3 then
		MatrixCam = _FFILocalFuncs[153](MatrixCam, "X", -1.57079635)
	elseif cmc == 1 then
		MatrixCam = _FFILocalFuncs[153](MatrixCam, "Y", 1.57079635)
		MatrixCam = _FFILocalFuncs[153](MatrixCam, "K", -3.1415927)
	elseif cmc == 2 then
		MatrixCam = _FFILocalFuncs[153](MatrixCam, "X", 1.57079635)
	elseif cmc == 0 then
		MatrixCam = _FFILocalFuncs[153](MatrixCam, "Y", -1.57079635)
		MatrixCam = _FFILocalFuncs[153](MatrixCam, "K", -3.1415927)
	end

	return MatrixCam
end

function CREATECUBMAP(Param_MediaSource, Param_MediaDst)
	_FFILocalFuncs[178]()
	_CScript.S01360732760123114066574602349()
	_EngineFuncs[281]()
	_FFILocalFuncs[88](CubeMapGeometryRenderer, 0, Param_MediaSource)
	_FFILocalFuncs[88](CubeMapGeometryRenderer, 1, Param_MediaSource)
	_FFILocalFuncs[88](CubeMapGeometryRenderer, 2, Param_MediaSource)
	_CScript.S01241184565433540774304202349857039842514(true)

	for cmc = 0, 5 do
		_CScript.S0153141609118909584591300234985703984251463252(Param_MediaDst, cmc)
		_FFILocalFuncs[195]()
		_FFILocalFuncs[200](false, true)
		_FFILocalFuncs[173](false, false)
		_EngineFuncs[327](false)
		_EngineFuncs[322]()
		_FFILocalFuncs[176]()
		_FFILocalFuncs[200](true, true)
		_EngineFuncs[317]()
		_FFILocalFuncs[193](1, 0.1, 10000)
		_CScript.S0891183274272391766701500234985703984(0, Param_MediaSource)

		Center = Vector4()
		MatrixCub = Matrix()

		_FFILocalFuncs[153](MatrixCub, "Z", 2.617993916666667)

		MatrixCam = GET_CUBEMAP_CAMERA(cmc)

		_EngineFuncs[317](MatrixCub)
		_EngineFuncs[322](MatrixCam)
		_EngineFuncs[286](CubeMapGeometryRenderer, MatrixCub)
		_CScript.S02071769971596940578820602349857039842514()
		_CScript.S0115108789149661153419190234985703984(true)
		_FFILocalFuncs[95](CubeMapGeometryRenderer, MyShaderCopy_P)
		_CScript.S0115108789149661153419190234985703984(false)
	end

	_FFILocalFuncs[178]()
	_CScript.S01241184565433540774304202349857039842514(false)
end

MyShaderCopy_Viewport = _EngineFuncs[292]("\tfloat2 TextcoordRecentered = (TexCoord) * (vector0.zw - vector0.xy) +vector0.xy;\n\tRETURN(max(FETCHCLAMP_B(tx0,TextcoordRecentered),0));\n\t")

function UPDATE_CUBEMAP(ViewportSource, Param_MediaSrc, Param_MediaDst, CubeMapFaceNumber)
	if Param_MediaDst then
		_CScript.S0167054426215364986506080234985703984251("Update Cubemap")
		_FFILocalFuncs[109](0, 0)
		_CScript.S0153141609118909584591300234985703984251463252(Param_MediaDst, CubeMapFaceNumber)
		_FFILocalFuncs[200](true, true)
		_CScript.S0144022757359343881487210234985703984(_FFILocalFuncs[195](), Matrix(), Matrix())
		_FFILocalFuncs[173](false, false)
		_CScript.S02071769971596940578820602349857039842514()
		_CScript.S089301670716120038480552023498570398(0, ViewportSource)
		_CScript.S0891183274272391766701500234985703984(0, Param_MediaSrc)
		_CScript.S01241184565433540774304202349857039842514(true)
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, _CScript.S043300792042873622743434023498570(Param_MediaDst).x, _CScript.S043300792042873622743434023498570(Param_MediaDst).y), MyShaderCopy_Viewport)
		_CScript.S01241184565433540774304202349857039842514(false)
		_FFILocalFuncs[178]()
		_CScript.S00811662285112949213103702349857039842()
	end
end

function End()
	return
end
