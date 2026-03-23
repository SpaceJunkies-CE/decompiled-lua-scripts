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

AnnexeRenderDirty_BAG = _CScript.S0425050575272361228949370234985703984251463("[I] AnnexeRenderDirty.BAG")

_CScript.S00351648439434560188607502349857039(AnnexeRenderDirty_BAG, true)

function PreRender()
	_CScript.S07380971227376869513807302349857039(8, "======= PRE RENDER =======")
	_CScript.S0167054426215364986506080234985703984251("AnnexeRenderDirty_BAG")

	local Numb = _CScript.S002917129185647812613225023498570(AnnexeRenderDirty_BAG)

	for ui = 1, Numb do
		local lua = _EngineFuncs[389](AnnexeRenderDirty_BAG, ui - 1)

		if _CScript.S0427097092706268675145110234985703984251(lua) then
			_EngineFuncs[359](lua, "Render")
		end
	end

	_CScript.S00811662285112949213103702349857039842()
	_CScript.S0167054426215364986506080234985703984251("=== PRERENDER ===")
	_EngineFuncs[374](7, 1)
	_EngineFuncs[373](7, 0.5)
	_CScript.S017708789220046701767682023498570398425146325278(false)
	_EngineFuncs[385](7)
	_CScript.S017708789220046701767682023498570398425146325278(true)
	_CScript.S00811662285112949213103702349857039842()
	_CScript.S0740123054989234860206930234985703(8)
end

function COMBUF_ACCEPT_Context()
	return _CScript.S006810334025628906725786023498570398425()
end

function COMBUF_ACCEPT_Combuf()
	return not _CScript.S037500975251845704011988023498570()
end

LuaExecute = _CScript.S0425050575272361228949370234985703984251463(".\\LUA\\LUA_Execute[" .. _CScript.S03770792633994897650922102349857039842514() .. "].LUA")

if _CScript.S06701413753424859944311602349857039() then
	function COMBUF_ACCEPT_Context()
		return false
	end

	function COMBUF_ACCEPT_Combuf()
		return false
	end
end

function COMBUF_Start()
	return
end

function COMBUF_Stop()
	return
end

function COMBUF_Play()
	return
end

function COMBUF_Flush()
	return
end

function COMBUF_Enabled()
	return false
end

function COMBUF_OverRideFunc(OverLoadFunc, EventNum, Priority)
	return
end

if COMBUF_ACCEPT_Context() then
	CmdListId = -1

	function COMBUF_Start()
		_CScript.S007007456185567545496257023498570398425146325278()
	end

	function COMBUF_Stop()
		CmdListId = _CScript.S0082129670598960665737560234985703984251463252()
	end

	function COMBUF_Play()
		_CScript.S008302202484073618720893023498570398425146(CmdListId)
	end

	function COMBUF_Flush()
		return
	end

	function COMBUF_Enabled()
		return true
	end
elseif COMBUF_ACCEPT_Combuf() then
	DEFBAGTEST = _CScript.S0425050575272361228949370234985703984251463("DEFBAGTEST[" .. _CScript.S03770792633994897650922102349857039842514() .. "].BAG")
	local CB_functionList = {
		"DRW_SetRenderTargetCubeMap",
		"DRW_Stencil_SetState",
		"DRW_ResourceStatUpdate",
		"SCENE_RenderFreezeSwapContext",
		"DRW_SetDecalRenderFilter",
		"SCENE_RenderBAG",
		"SCENE_OcclusionCullingBAG",
		"SCENE_RenderBAG_ShaderList",
		"DRW_SetOclusionCullingMode",
		"DRW_Render_SetDisplacementTexture",
		"DRW_QuadTexOT",
		"DRW_QuadTex",
		"DRW_QuadOriented",
		"DRW_Text_RightAligned",
		"DRW_Text_HCentered",
		"DRW_Text_VCentered",
		"DRW_Text_HVCentered",
		"DRW_QuadFullOT",
		"DRW_NoSetTexture0",
		"DRW_QuadFull",
		"DRW_StereoStart_Only_V",
		"DRW_SetStereoFocale_X4",
		"DRW_SetTemporalAAFinalAdd",
		"DRW_SetVisibilitySurfaceCulling",
		"DRW_StereoStart",
		"DRW_StereoStop",
		"SCENE_Render",
		"PICK_SetID",
		"SHADER_SetVector",
		"SHADER_SetTexture",
		"SHADER_SetMatrix",
		"SHADER_SetTextureCub",
		"DRW_Transparency_Copy",
		"DRW_Transparency_Hide",
		"DRW_Transparency_Alpha",
		"DRW_SetTargetList",
		"DRW_SetRenderTargetDepthBuffer",
		"DRW_Transparency_Mul",
		"SECTOR_RenderTest",
		"DRW_Transparency_Add",
		"DRW_Transparency_AlphaPremult",
		"DRW_Text",
		"DRW_TextSetFont",
		"DRW_TextSetScale",
		"DRW_ZBuffer",
		"DRW_ClearRenderTarget",
		"DRW_SetRenderTarget",
		"DRW_SetClipping",
		"DRW_AddRenderTarget",
		"DRW_SetProjPerPixels",
		"DRW_SetMatrix_WORLD",
		"DRW_SetMatrix_CAMERA",
		"DRW_SetMatrix_PROJ",
		"DRW_SetMatrix_PCW",
		"DRW_SetProjPerspectiv",
		"DRW_SetViewPort",
		"DRW_Render_NoCulling",
		"DRW_Render_NoBackFace",
		"DRW_Render_ZSlopeDirect",
		"DRW_Render_ZSlopeSpot",
		"DRW_Render_BackFaceInvert",
		"DRW_Render_Wired",
		"DRW_Reset",
		"DRW_SetRequireObjectFlags",
		"DRW_EndDebugMarker",
		"DRW_StartDebugMarker",
		"HUGE_SetCameraHugeCoord",
		"LUA_CALL"
	}
	local functionPtr = {}
	local functionPtrRevert = {}

	for i = 1, #CB_functionList do
		functionPtr[i] = 0

		if _G[CB_functionList[i]] then
			functionPtr[i] = _G[CB_functionList[i]]
			functionPtrRevert[LUA_Func_To_ID(_G[CB_functionList[i]])] = CB_functionList[i]
		end
	end

	function COMBUF_Start()
		for i = 1, #CB_functionList do
			_G[CB_functionList[i]] = function (...)
				_EngineFuncs[391](DEFBAGTEST, LUA_Func_To_ID(functionPtr[i]))
				_EngineFuncs[391](DEFBAGTEST, ...)
			end
		end
	end

	function COMBUF_Stop()
		for i = 1, #CB_functionList do
			_G[CB_functionList[i]] = functionPtr[i]
		end

		_CScript.S0037115301515475976860730234(DEFBAGTEST)
	end

	function COMBUF_Play()
		_EngineFuncs[357](LuaExecute, "Run", DEFBAGTEST)
	end

	function COMBUF_Flush()
		_CScript.S0037115301515475976860730234(DEFBAGTEST)
		COMBUF_Play()
	end

	function COMBUF_Enabled()
		return true
	end
end

if COMBUF_Enabled() then
	function COMBUF_OverRideFunc(OverLoadFunc, EventNum, Priority)
		HasBeenTriggered = false

		if COMBUF_Enabled() then
			_G[OverLoadFunc .. "_3nd"] = _G[OverLoadFunc]

			_G[OverLoadFunc .. "_2nd"] = function (...)
				if HasBeenTriggered == false then
					COMBUF_Start()

					GlobalRet = _G[OverLoadFunc .. "_3nd"](...)

					COMBUF_Stop()

					HasBeenTriggered = true
				end
			end

			_EngineFuncs[377](EventNum, OverLoadFunc .. "_2nd", Priority or 2147483648.0)

			_G[OverLoadFunc] = function (...)
				if HasBeenTriggered == true then
					COMBUF_Play()
				else
					_G[OverLoadFunc .. "_3nd"](...)
				end

				HasBeenTriggered = false

				return GlobalRet
			end
		end
	end
end

if COMBUF_ACCEPT_Context() then
	COMBUF_OverRideFunc("PreRender", 186)
end

function End()
	return
end
