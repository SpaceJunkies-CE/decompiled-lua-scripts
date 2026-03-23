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
dofile(".\\LUA\\TOOLS.LUA")

MIRROR = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\MIRROR.LUA")

function BIG_WARNING_UPDATE()
	return
end

RenderParams = {
	Focal = 1,
	IPDFactor = 1,
	GlobalFadeColor = Vector4()
}
local RenderParamsTmp = {}
local OcclusionEnabled = true

function GetOcclusionEnabled()
	return OcclusionEnabled
end

function SetIPDFactor(Value)
	RenderParamsTmp.IPDFactor = Value
end

function SetFocal(Value)
	RenderParamsTmp.Focal = Value
end

function SetOcclusionEnabled(Value)
	OcclusionEnabled = Value == nil or Value
end

local modeSpectator = false

if _CScript.S06701413753424859944311602349857039() then
	modeSpectator = true
end

function SetGlobalFadeColor(Value)
	if modeSpectator then
		RenderParamsTmp.GlobalFadeColor = Vector4(0, 0, 0, 0)
	else
		RenderParamsTmp.GlobalFadeColor = Value
	end
end

function SwapBag(TheBag)
	_CScript.S0037115301515475976860730234(TheBag)
	_CScript.S0844122489455378249559620234985703984251463252784819(TheBag)
end

_CScript.S084014185902436048267223023498570398425146325278481()

function FreezeAll(TXT, go, modeSpectator, editorMode, HeadMat, ENABLE_AGGREGATE, modeSimpleViewPicking)
	local Congr = ENABLE_AGGREGATE and not modeSimpleViewPicking
	local mirrorFBX = _EngineFuncs[352](MIRROR, 0)

	if mirrorFBX then
		AddFBXToScene(mirrorFBX)
	end

	if go == nil then
		RenderParams = {
			Focal = 1,
			IPDFactor = 1,
			GlobalFadeColor = Vector4()
		}
	elseif go then
		for k, v in pairs(RenderParamsTmp) do
			if isUserdataType(v) then
				RenderParams[k] = v:Clone()
			else
				RenderParams[k] = v
			end
		end

		RenderParamsTmp = {}
	else
		RenderParams = {
			Focal = 1,
			IPDFactor = 1,
			GlobalFadeColor = Vector4()
		}
	end

	if go or editorMode then
		SwapBag(UI_TRANPS_FBX_LIST_BAG)
		SwapBag(OVERLAY_TRANPS_FBX_LIST_BAG)
		SwapBag(PRE_UI_TRANPS_FBX_LIST_BAG)
		SwapBag(OUTLINED_FBX_LIST_BAG)
		SwapBag(ELECTRIC_FBX_LIST_BAG)
		SwapBag(EDGE_FBX_LIST_BAG)
		SwapBag(HOLOGRAM_FBX_LIST_BAG)
		SwapBag(FORCE_FIELD_FBX_LIST_BAG)
		SwapBag(HOLOGRAPH_FBX_LIST_BAG)
		_CScript.S0037115301515475976860730234(DIALOG_BOXES_BAG)
	end

	if go or editorMode then
		SwapBag(FBX_LIST_BAG)
	end

	SwapBag(FBX_LIST_BAG_2)
	SwapBag(DECALS_BAG)
	SwapBag(VOLUMETRIC_FOG_BAG)
end

_EngineFuncs[377](188, "FreezeAll", 2147483648.0)
