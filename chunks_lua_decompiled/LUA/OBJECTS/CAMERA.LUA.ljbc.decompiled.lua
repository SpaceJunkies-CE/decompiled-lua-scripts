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

RenderLoop = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDERLOOP.LUA")
BankingCameraMat = Matrix()
WORLDIA = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\WORLD_AI.LUA")
MODECAST = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\MODECAST.LUA")
GameCameraMat = Matrix(Vector4(1, 0, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, -1, 0, 0), Vector4(0, 0, 0, 1))
BenchCameraMat = GameCameraMat:Clone()
EditorCameraMat = GameCameraMat:Clone()
BenchCamMode = false
GameCamMode = true
PickingAlwaysEnabled = false
PauseInEditor = true

_EngineFuncs[305]()
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")

function SetBankingCameraMat(mat)
	BankingCameraMat = mat
end

function SetGameCamMat(mat)
	NextGameCameraMat = mat
end

function SetEditorCamMat(mat)
	local mathead = getHeadToCameraMatrix(true)
	EditorCameraMat = _FFILocalFuncs[159](mathead) * mat
end

function SetBenchCamMat(mat)
	BenchCameraMat = mat
end

local EditorModeAllowed = _CScript.S0012161490807920329185850234985703984251463("editor")

if not EditorModeAllowed then
	GameCamMode = true
end

function SwitchEditorMode(Enabled)
	if EditorModeAllowed and GameCamMode == Enabled then
		GameCamMode = not Enabled
		EditorCameraMat = GameCameraMat
		BenchCamMode = false
		GrabReference = nil

		SaveParams()
		_EngineFuncs[353](WORLDIA, 28, Enabled)
		_EngineFuncs[387](Enabled and 250 or 251)
	end
end

local function SnapCameraToZ(matrix)
	local up = Vector4(0, 0, 1)
	local right = (up^matrix.K):Normalize(true)
	local forward = (right^up):Normalize(true)

	return Matrix(right * matrix.I:Norm(), up * matrix.J:Norm(), forward * matrix.K:Norm(), matrix.T)
end

CameraPadTotalMove = Vector4(0, 0, 800000, 1)

function UpdateCameraEditor(IsEditorMode, headToCameraMat)
	local MouseButton = _EngineFuncs[450](16777216, 16777216)

	if _CScript.S0709113645490356406804530234985703() and (MouseButton ~= 0 or _EngineFuncs[451](16777216, 16777216)) ~= 0 then
		local PickedPoin_WS = _FFILocalFuncs[239]()
		local PickedPoin_CS = _FFILocalFuncs[240]()
		local Zoom = _CScript.S034507634638457621487768023498570()
		local WindowPos = _FFILocalFuncs[237]()
		local WindowSize = Vector2(WindowPos.z - WindowPos.x, WindowPos.w - WindowPos.y)
		local MouseCoordPixel = _CScript.S0329111034408937069552850234985703()
		local MouseCoord = Vector2(MouseCoordPixel.x / WindowSize.y, MouseCoordPixel.y / WindowSize.y)
		local CapturedMouseCoordPixel = _CScript.S032513315259268599082885023498570398425146()
		local CapturedMouseCoord = Vector2(CapturedMouseCoordPixel.x / WindowSize.y, CapturedMouseCoordPixel.y / WindowSize.y)
		local deltaMouse = MouseCoord - CapturedMouseCoord
		local headMat = headToCameraMat * EditorCameraMat

		if MouseButton ~= 0 and SavedEditorCameraMat == nil then
			SavedEditorCameraMat = EditorCameraMat:Clone()
		elseif MouseButton == 0 and SavedEditorCameraMat ~= nil then
			SavedEditorCameraMat = nil
		end

		if SavedEditorCameraMat ~= nil then
			EditorCameraMat = SavedEditorCameraMat:Clone()

			if MouseButton == 4 then
				if _CScript.S03480507761163385607547702349857039842(18) then
					local rotationSpeed = 10
					local rotationRef = _EngineFuncs[449]() == nil and EditorCameraMat.T or PickedPoin_WS
					local headMat = headToCameraMat * EditorCameraMat
					local horizontalAxis = math.abs(headMat.K.z) > 0.99 and headMat.I or Vector4(0, 0, 1)^headMat.K

					_EngineFuncs[303](headMat, horizontalAxis * deltaMouse.y * rotationSpeed, rotationRef)
					_FFILocalFuncs[154](headMat, "Z", -deltaMouse.x * rotationSpeed, rotationRef)

					EditorCameraMat = _FFILocalFuncs[159](headToCameraMat) * headMat
				else
					local focale = _FFILocalFuncs[255](0)
					local fov = focale.z - focale.x
					local speed = math.max(25, math.min(PickedPoin_CS.z * fov, 10000))
					local translation = headMat * Vector4(-deltaMouse.x, -deltaMouse.y) * speed
					EditorCameraMat.T = EditorCameraMat.T + translation
				end
			end
		else
			SavedEditorCameraMat = nil

			if Zoom ~= 0 and not _CScript.S03480507761163385607547702349857039842(17) and not _CScript.S03480507761163385607547702349857039842(16) then
				local dir = PickedPoin_WS - headMat.T
				local dn = dir:Norm()
				dir = dir:Normalize() * math.max(20, dn)

				if _EngineFuncs[449]() == nil or dn > 200000 then
					dir = dir * 3000 / dir:Norm()
				end

				EditorCameraMat.T = EditorCameraMat.T + dir * Zoom
				EditorCameraMat.T.w = 1
			end
		end
	else
		SavedEditorCameraMat = nil
	end

	if IsEditorMode then
		LastHmdMounted = LastHmdMounted or false

		if _CScript.S09811270394213574386121902349857039() and not LastHmdMounted then
			EditorCameraMat = SnapCameraToZ(EditorCameraMat)
		elseif not _CScript.S09811270394213574386121902349857039() then
			local headMat = headToCameraMat * EditorCameraMat
			headMat = _FFILocalFuncs[145](headMat.K, Vector4(0, 0, 1), headMat.T)
			headMat = Matrix(-headMat.I, headMat.K, headMat.J, headMat.T)
			EditorCameraMat = _FFILocalFuncs[159](headToCameraMat) * headMat
		end

		LastHmdMounted = _CScript.S09811270394213574386121902349857039()
		local dt = _CScript.S0920048163272665575829650234985703984()
		local leftGrap = INPUT_IsButtonPressed(1, 16) and INPUT_GetMatrix(1) ~= nil
		local rightGrap = INPUT_IsButtonPressed(2, 16) and INPUT_GetMatrix(2) ~= nil

		if leftGrap or rightGrap then
			local referenceMatrix = Matrix()
			local mode = 0

			if not leftGrap then
				referenceMatrix.T = INPUT_GetMatrix(2).T
				mode = 1
			elseif not rightGrap then
				referenceMatrix.T = INPUT_GetMatrix(1).T
				mode = 2
			else
				local leftHand = INPUT_GetMatrix(1)
				local rightHand = INPUT_GetMatrix(2)
				local handAxis = rightHand.T - leftHand.T
				local up = Vector4(0, 1, 0)
				local forward = (handAxis^up):Normalize(true)
				handAxis = (up^forward):Normalize(true)
				local distance = (rightHand.T - leftHand.T):Norm()
				referenceMatrix = Matrix(handAxis, up, forward, leftHand.T) * distance
			end

			if GrabReference == nil or GrabReference.Mode ~= mode then
				GrabReference = {
					ReferenceMatrix = referenceMatrix,
					Transform = EditorCameraMat:Clone(),
					Mode = mode
				}
			end

			EditorCameraMat = _FFILocalFuncs[159](referenceMatrix) * GrabReference.ReferenceMatrix * GrabReference.Transform
		else
			GrabReference = nil
			local speed = 0.25

			if _CScript.S03361168572239815025719602349857039842(12) then
				speed = 2
			end

			local deltaTranslation = Vector4(_CScript.S03420257366697747288966602349857(0).x, _CScript.S03420257366697747288966602349857(1).y, -_CScript.S03420257366697747288966602349857(0).y) * speed * dt
			local movementSpace = EditorCameraMat

			if not _CScript.S09811270394213574386121902349857039() then
				movementSpace = getHeadToCameraMatrix() * EditorCameraMat
			end

			EditorCameraMat.T = EditorCameraMat.T + movementSpace * deltaTranslation

			if not _CScript.S03361168572239815025719602349857039842(7) then
				local rotationSpeed = 0.003
				local rotation = _FFILocalFuncs[136](EditorCameraMat)
				local scale = EditorCameraMat.K:Norm()
				local deltaRotation = _FFILocalFuncs[139](Vector4(0, 1, 0) * -_CScript.S03420257366697747288966602349857(1).x * rotationSpeed * dt)
				local matrixRotation = _FFILocalFuncs[152](_FFILocalFuncs[132](rotation, deltaRotation)) * scale
				EditorCameraMat.I = matrixRotation.I
				EditorCameraMat.J = matrixRotation.J
				EditorCameraMat.K = matrixRotation.K
			end
		end
	end
end

CameraRotRatio = 1

function SetCameraRotRatio(ratio)
	if ratio > 0.99 then
		RefVrView = nil
	end

	CameraRotRatio = ratio
end

function SetScaleCamTranslation(scale)
	ScaleCamTranslation = scale
end

local function ComputeVrView(compute_for_rendering)
	local vrView = _FFILocalFuncs[260](compute_for_rendering)

	if GameCamMode then
		if ScaleCamTranslation then
			vrView.T = vrView.T * ScaleCamTranslation
			vrView.T.w = 1
		end

		if CameraRotRatio < 0.99 then
			RefVrView = RefVrView or _FFILocalFuncs[260]()
			local dmat = vrView * _FFILocalFuncs[159](RefVrView)
			local dq = _FFILocalFuncs[127](dmat) * CameraRotRatio
			local t = vrView.T:Clone()
			vrView = _FFILocalFuncs[125](dq) * RefVrView
			vrView.t = t
		end
	end

	return vrView
end

function getVrView(compute)
	if compute or CurrentVrView == nil then
		CurrentVrView = ComputeVrView(false)
	end

	return CurrentVrView
end

function getHeadToCameraMatrix(compute)
	return BankingCameraMat * getVrView(compute)
end

local function GetCameraMat()
	local cameraMat = EditorCameraMat

	if BenchCamMode then
		cameraMat = BenchCameraMat
	elseif GameCamMode then
		cameraMat = GameCameraMat
	end

	local OtherCam = _EngineFuncs[352](MODECAST, 0)

	if OtherCam then
		HeadtoCameraMat = Matrix()
		cameraMat = OtherCam:Clone()
	end

	return cameraMat
end

function Init()
	_EngineFuncs[353](WORLDIA, 28, not GameCamMode)

	PickingAlwaysEnabled = _CScript.S0012161490807920329185850234985703984251463("editor")
end

function Update()
	if NextGameCameraMat then
		GameCameraMat = NextGameCameraMat:Clone()
	end

	local headToCameraMat = getHeadToCameraMatrix(true)

	UpdateCameraEditor(not GameCamMode, headToCameraMat)

	local cameraMat = GetCameraMat()
	local isGameMode = BenchCamMode or GameCamMode
	local headMat = headToCameraMat * cameraMat
	local cameraProxy = {
		HeadtoCameraMat = headToCameraMat,
		CameraMat = cameraMat,
		IsGameMode = isGameMode,
		IsPaused = not isGameMode and PauseInEditor
	}

	_EngineFuncs[353](WORLDIA, 10, headMat)
	_EngineFuncs[353](-1, 0, cameraProxy)
	_EngineFuncs[353](-1, 1, headMat)
	_CScript.S0268077352607153282268650234985703984251(cameraMat)
	_CScript.S0906153844626297474648140234985703984251463(0, headMat.T, headMat.K * -1, headMat.J)

	local focale = _FFILocalFuncs[255](0)

	_CScript.S058503618452373913364179023498570398(headMat)

	local fov = (focale.w - focale.y) * 0.7
	fov = math.min(fov, math.pi)

	_CScript.S0586073540413210841154950234985703984251463252(5, 100000, fov)
	_CScript.S0706107747040897203476520234985(PickingAlwaysEnabled or not GameCamMode)
end

Init()
_EngineFuncs[377](50, "Update", 1)

function GetRenderingCam()
	local vr_view = BankingCameraMat * ComputeVrView(true)
	local camera_mat = GetCameraMat()

	return vr_view * camera_mat, not GameCamMode
end

function ComputeRenderingCam(cam_mat)
	local vr_view = BankingCameraMat * cam_mat

	return vr_view * GameCameraMat
end

function SaveParams()
	local BigString = ""
	BigString = WriteTable(BigString .. "\nGameCamMode = ", GameCamMode)
	BigString = WriteTable(BigString .. "\nEditorCameraMat = ", EditorCameraMat)
	BigString = WriteTable(BigString .. "\nPauseInEditor = ", PauseInEditor)

	_EngineFuncs[306](BigString)
end

function End()
	SaveParams()
end

function ForceOverrideRenderCamera(Mat)
	if Mat == nil then
		ForceCamera = false
	else
		ForceCamera = true
		CamMatForced = Mat:Clone()
	end
end
