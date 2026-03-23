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

CameraLua = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\CAMERA.LUA")
ScreenshotTex = nil
ScreenShotFileName = ""
ScreenShotFrameCount = 0

function DoScreenShot(QuadMatrix, QuadSizeX, QuadSizeY, FileName)
	local ScreenShotRes = Vector2(0, 0)

	if ScreenshotTex ~= nil then
		ScreenShotRes = _CScript.S043300792042873622743434023498570(ScreenshotTex)
	end

	height = math.floor(1024 * QuadSizeY / QuadSizeX + 0.5)

	if ScreenshotTex == nil or ScreenShotRes.y ~= height then
		if ScreenshotTex ~= nil then
			_EngineFuncs[296](ScreenshotTex)
		end

		ScreenshotTex = _CScript.S0425050575272361228949370234985703984251463("W:1024 H:" .. height .. " B:4 T:0 Z:0 S:0 M:0 [ScreenshotTex] VOID")

		_EngineFuncs[349]("ScreenshotTex", ScreenshotTex)
	end

	ScreenShotFileName = FileName
	local CamMat = _EngineFuncs[352](CameraLua, 0)
	local headMat = CamMat.HeadtoCameraMat * CamMat.CameraMat
	local v = headMat.T - QuadMatrix.T
	local k = v * QuadMatrix.K * QuadMatrix.K
	local projPos = headMat.T - k
	local mirrorCamPos = headMat.T - 2 * k
	local right = QuadMatrix.I
	local up = QuadMatrix.J
	local front = QuadMatrix.K
	local mirroredCam = Matrix(right, up, front, mirrorCamPos)
	local distProj = _CScript.S10000117817941295821743802349857(k) + 1e-07
	local leftPos = QuadMatrix.T + QuadMatrix.I * QuadSizeX * -0.5
	local rightPos = QuadMatrix.T + QuadMatrix.I * QuadSizeX * 0.5
	local bottomPos = QuadMatrix.T + QuadMatrix.J * QuadSizeY * -0.5
	local upPos = QuadMatrix.T + QuadMatrix.J * QuadSizeY * 0.5
	local focale = Vector4()
	focale.x = (leftPos - projPos) * QuadMatrix.I / distProj
	focale.y = (bottomPos - projPos) * QuadMatrix.J / distProj
	focale.z = (rightPos - projPos) * QuadMatrix.I / distProj
	focale.w = (upPos - projPos) * QuadMatrix.J / distProj

	AddRenderTexture(mirroredCam, focale, ScreenshotTex, distProj)

	ScreenShotFrameCount = 4
	ScreenDoneCllBck = nil
end

function DoSimpleScreenShot(camPos, lookAtPos, w, h, FileName, callback)
	w = math.floor(w / 4 + 0.5) * 4
	h = math.floor(h + 0.5)
	local ScreenShotRes = Vector2(0, 0)

	if ScreenshotTex ~= nil then
		ScreenShotRes = _CScript.S043300792042873622743434023498570(ScreenshotTex)
	end

	if ScreenshotTex == nil or ScreenShotRes.y ~= h then
		if ScreenshotTex ~= nil then
			_EngineFuncs[296](ScreenshotTex)
		end

		ScreenshotTex = _CScript.S0425050575272361228949370234985703984251463("W:" .. w .. " H:" .. h .. " B:4 T:0 Z:0 S:0 M:0 [ScreenshotTex] VOID")

		_EngineFuncs[349]("Simple ScreenshotTex", ScreenshotTex)
	end

	ScreenShotFileName = FileName
	local up = Vector4(0, 0, 1)
	local front = (camPos - lookAtPos):Normalize()
	local right = up^front
	local cam = Matrix(right, up, front, camPos)
	local distProj = 10
	local r = h / w
	focale = Vector4(-1, -1 * r, 1, 1 * r)

	AddRenderTexture(cam, focale, ScreenshotTex, distProj)

	ScreenShotFrameCount = 3
	ScreenDoneCllBck = callback and {
		lua = _CScript.S0376022972781146433040980234985703984251463(),
		f = callback
	} or nil
end

function getLastSaved()
	return Lastsaved
end

function ScreenshotUpdate()
	if ScreenShotFrameCount == 1 then
		_FFILocalFuncs[113](ScreenshotTex, ScreenShotFileName, true)

		if ScreenDoneCllBck then
			_EngineFuncs[356](ScreenDoneCllBck.lua, ScreenDoneCllBck.f, ScreenShotFileName)
		end

		Lastsaved = ScreenShotFileName
	end

	if ScreenShotFrameCount > 0 then
		ScreenShotFrameCount = ScreenShotFrameCount - 1
	end
end
