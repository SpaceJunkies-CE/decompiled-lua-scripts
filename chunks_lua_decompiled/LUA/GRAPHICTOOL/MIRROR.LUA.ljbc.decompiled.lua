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

local ScreenW = 512
local ScreenH = 1024
local ScreenRatio = ScreenW / ScreenH
local CameraLua = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\OBJECTS\\CAMERA.LUA")
local ScreenTexCur = _CScript.S04260337395015127791801002349857("W:" .. ScreenW .. " H:" .. ScreenH .. " B:4 T:4 Z:0 S:0 M:0 [MirrorTex1] VOID")
local ScreenTexNext = _CScript.S04260337395015127791801002349857("W:" .. ScreenW .. " H:" .. ScreenH .. " B:4 T:4 Z:0 S:0 M:0 [MirrorTex2] VOID")
local PlaneFBX = _CScript.S0425050575272361228949370234985703984251463("2 0 5 3 [MIRROR] MODEL")
local PlaneMask = _CScript.S04260337395015127791801002349857("./DATA/Assets/GPE/LobbyPod/MirrorMask.png")
local ScreenShader = _EngineFuncs[292]([[
	//FBX_vector0
		float4 CC = FETCH_A(tx0,float2(TexCoord.x,TexCoord.y));
		float4 Mask = FETCH_A(tx2,float2(TexCoord.x,TexCoord.y));
		CC.xyz *= max(0.2 - 0.1,0);
//		CC.xyz *= pow(CC.xyz,1.5) * 0.1;
//		float2 d2 = 1 - pow(abs(TexCoord.xy - 0.5) * 2, 2);
		CC.w = Mask.x;
	    // Alpha blend
		CC.xyz *= CC.w;
		CC.w = 0;



		RETURN(CC);
]])
local InitCount = 0

function EventFinishedLoaded(FinishedMedia)
	if FinishedMedia == PlaneFBX then
		_CScript.S0863045077501208287361270234985703984251(PlaneFBX, 0, Vector4(0, 0, 0, 0))
		_CScript.S0863045077501208287361270234985703984251(PlaneFBX, 1, Vector4(0, 0, 0, 0))
		_CScript.S0863045077501208287361270234985703984251(PlaneFBX, 2, Vector4(1, 1, 0, 1))
		_CScript.S0863045077501208287361270234985703984251(PlaneFBX, 3, Vector4(1, 1, 0, 0.03))
		_CScript.S08620667089072943714790102349857039842514632527(PlaneFBX, 0, ScreenShader, Shader_Transp)
		_CScript.S079415460045239319249421023498570398425146(PlaneFBX, true)
		_FFILocalFuncs[105](PlaneFBX, 0, 2)

		InitCount = InitCount + 1
	end

	if FinishedMedia == PlaneMask then
		InitCount = InitCount + 1
	end

	if InitCount == 2 then
		_CScript.S09141530780898188106153502349857039842514632(PlaneFBX, 0, 0, 1, PlaneMask)
	end
end

UseScreen = false
ScreenMatrix = Matrix()
CountTest = 0
ScreenSizeX = 400
ScreenSizeY = 200
UserCamMatrix = nil
FocaleFactor = nil

function GetScreenState()
	return UseScreen
end

function SetScreenState(state)
	UseScreen = state
end

function SetUserCamMatrix(mat)
	UserCamMatrix = mat
end

function SetScreenPosition(pos)
	ScreenMatrix = pos or Matrix()
end

function SetScreenSize(sizeX, sizeY)
	ScreenSizeX = sizeX
	ScreenSizeY = sizeY
end

function SetFocaleFactor(focaleFactor)
	FocaleFactor = focaleFactor
end

function SetBrightness(intensity)
	_CScript.S0863045077501208287361270234985703984251(PlaneFBX, 3, Vector4(0, 0, 0, 0.03 * intensity))
end

function ProcessScreen(headMat, maxWidth, maxHeight)
	if UseScreen then
		AdjustResolution(maxWidth, maxHeight)

		if _CScript.S0427097092706268675145110234985703984251(PlaneFBX) == false then
			return
		end

		if _CScript.S0427097092706268675145110234985703984251(ScreenTexCur) == false then
			return
		end

		if _CScript.S0427097092706268675145110234985703984251(ScreenTexNext) == false then
			return
		end

		_CScript.S09141530780898188106153502349857039842514632(PlaneFBX, 0, 0, 0, ScreenTexCur)

		local planeMatrix = ScreenMatrix:Clone()
		planeMatrix.I = planeMatrix.I * ScreenSizeX * 0.5
		planeMatrix.J = planeMatrix.J * ScreenSizeY * 0.5

		_EngineFuncs[286](PlaneFBX, planeMatrix)

		ScreenTexNext = ScreenTexCur
		ScreenTexCur = ScreenTexNext

		_EngineFuncs[353](-1, 0, PlaneFBX)

		local v = headMat.T - ScreenMatrix.T
		local k = v * ScreenMatrix.K * ScreenMatrix.K
		local projPos = headMat.T - k
		local mirrorCamPos = headMat.T - 2 * k
		local right = ScreenMatrix.I
		local up = ScreenMatrix.J
		local front = ScreenMatrix.K
		local mirroredCam = Matrix(right, up, front, mirrorCamPos)
		local distProj = _CScript.S10000117817941295821743802349857(k) + 1e-07
		local leftPos = ScreenMatrix.T + ScreenMatrix.I * ScreenSizeX * -0.5
		local rightPos = ScreenMatrix.T + ScreenMatrix.I * ScreenSizeX * 0.5
		local bottomPos = ScreenMatrix.T + ScreenMatrix.J * ScreenSizeY * -0.5
		local upPos = ScreenMatrix.T + ScreenMatrix.J * ScreenSizeY * 0.5
		local focale = Vector4()
		focale.x = (leftPos - projPos) * ScreenMatrix.I / distProj
		focale.y = (bottomPos - projPos) * ScreenMatrix.J / distProj
		focale.z = (rightPos - projPos) * ScreenMatrix.I / distProj
		focale.w = (upPos - projPos) * ScreenMatrix.J / distProj

		if UserCamMatrix then
			mirroredCam = UserCamMatrix:Clone()
			local r = ScreenSizeY / ScreenSizeX
			focale = Vector4(-1, -r, 1, r)
			distProj = 10
		end

		if FocaleFactor then
			focale = focale * FocaleFactor
		end

		AddRenderTexture(mirroredCam, focale, ScreenTexNext, distProj)
	else
		_EngineFuncs[353](-1, 0, nil)
	end
end

function AdjustResolution(maxWidth, maxHeight)
	local tempW = math.min(maxWidth, 512)
	local tempH = math.min(maxHeight, 1024)

	if tempW < tempH * ScreenRatio then
		tempH = tempW * 1 / ScreenRatio
	else
		tempW = tempH * ScreenRatio
	end

	if tempW ~= ScreenW then
		SetScreenRes(tempW, tempH)
	end
end

function SetScreenRes(width, height)
	_EngineFuncs[296](ScreenTexCur)
	_EngineFuncs[296](ScreenTexNext)

	ScreenTexCur = _CScript.S04260337395015127791801002349857("W:" .. width .. " H:" .. height .. " B:4 T:4 Z:0 S:0 M:0 [MirrorTex1] VOID")
	ScreenTexNext = _CScript.S04260337395015127791801002349857("W:" .. width .. " H:" .. height .. " B:4 T:4 Z:0 S:0 M:0 [MirrorTex2] VOID")
	ScreenW = width
	ScreenH = height
end
