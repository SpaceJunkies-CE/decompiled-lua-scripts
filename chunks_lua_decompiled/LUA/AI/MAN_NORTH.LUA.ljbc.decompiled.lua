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

dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")

CAMERA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
MAN_SAVE = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")

function PreloadAI()
	NorthFBX = MEDIA_Preload("./DATA/Assets/GPE/NorthRing/NorthRing.FBX")
end

function InitAI()
	Display = false
	DialogBox = {
		SilentOpeningAndClosing = true,
		Closing = false,
		Class = "TypeText",
		Id = "MAN_North",
		Scale = 0.3,
		Opening = false,
		DisplayFlags = 5,
		AllowInteraction = false,
		Color = Vector4(1, 1, 1, 1),
		Text = LOC("NORTHHELPER_TURNAROUND"),
		ShadowOffset = Vector4(1, -1, 0, 0)
	}
	MatTransDialog = Matrix()
	MatTransDialog.T = Vector4(0, 0, 200, 1)

	_FFILocalFuncs[153](MatTransDialog, "J", math.pi)

	MatTransObj = Matrix()

	_FFILocalFuncs[153](MatTransObj, "K", math.pi)
	_FFILocalFuncs[153](MatTransObj, "I", math.pi * 0.5)

	MatTransObj.T = Vector4(0, -50, 0, 1)
	Alpha = 0
	AlphaTime = 0
	Enabled = false
	AnimTime = 0

	OnOptionsChanged()

	AnimLength = _CScript.S08000936179975461799825802349857039842514(NorthFBX, 0)

	_EngineFuncs[377](269, "OnOptionsChanged")
	_EngineFuncs[377](265, "OnOptionsChanged")
	_EngineFuncs[377](264, "OnLanguageChange")
	_CScript.S08720741047313012357786202349857039842514632527(NorthFBX, true)
end

function OnOptionsChanged()
	if _CScript.S097514829923711943842848023498570() == 2 or _CScript.S097514829923711943842848023498570() == 6 then
		SetEnabled(_EngineFuncs[357](MAN_SAVE, "SAVE_Get", "NorthHelper") and not _EngineFuncs[357](MAN_SAVE, "SAVE_Get", "RoomScale"))
	else
		SetEnabled(false)
	end

	DialogBox.Text = LOC("NORTHHELPER_TURNAROUND")
end

function OnLanguageChange()
	LOC_CleanCache()

	DialogBox.Text = LOC("NORTHHELPER_TURNAROUND")
end

function SetEnabled(on)
	if on == nil then
		on = true
	end

	if on ~= Enabled then
		Enabled = on

		if Enabled then
			_EngineFuncs[377](175, "PostMotion")
		else
			_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "PostMotion")
		end
	end
end

function PostMotion()
	Display = false
	local camProxy = _EngineFuncs[352](CAMERA, 0)
	local camDir = camProxy.HeadtoCameraMat.K

	if camDir.z < 0 and math.abs(camDir.y) < 0.7 then
		Display = true
	end

	if Display then
		AlphaTime = math.min(1, AlphaTime + TIME_GetAI_DT() * 0.4)
	else
		AlphaTime = math.max(0, AlphaTime - TIME_GetAI_DT() * 0.6)
	end

	if AlphaTime > 0.01 then
		_FFILocalFuncs[222](NorthFBX, 0, 0, AnimLength - AnimTime % AnimLength)

		AnimTime = AnimTime + TIME_GetAI_DT() * 3500
	else
		AnimTime = 0
	end

	Alpha = AlphaTime^2
	DialogBox.Color = Vector4(1, 1, 1, Alpha)

	_CScript.S0863045077501208287361270234985703984251(NorthFBX, 5, Vector4(1, 1, Alpha, 1))
	UpdateHelmet()
end

function UpdateHelmet()
	if AlphaTime > 0.01 then
		local camProxy = _EngineFuncs[352](CAMERA, 0)
		DisplayMat = MatTransDialog * camProxy.CameraMat
		DialogBox.MatrixOffset = DisplayMat

		ADD_DialogBox(DialogBox, 3)
		_EngineFuncs[286](NorthFBX, MatTransObj * camProxy.CameraMat)
		AddFBXToScene(NorthFBX)
	end
end
