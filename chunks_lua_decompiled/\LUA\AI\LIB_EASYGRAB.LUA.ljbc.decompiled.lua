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

dofile(".\\LUA\\AI\\LIB_HOOK.LUA")

function EASYGRAB_preload()
	EASYGRAB_circle = MEDIA_Preload(".\\DATA\\Assets\\UI\\INTELS\\ICON_Load.png")
end

LIB_AddToPreload(EASYGRAB_preload)

function EASYGRAB_init()
	EASYGRAB_col = _EngineFuncs[203](Vector4(), 100)

	_EngineFuncs[212](EASYGRAB_col, false)
	_EngineFuncs[241](EASYGRAB_col, 16384)
	_EngineFuncs[233](EASYGRAB_col, 0)
	_CScript.S0606162006387041409085600234985703(EASYGRAB_col, "EASY_GRAB." .. _EngineFuncs[295](_CScript.S03770792633994897650922102349857039842514()))
	EASYGRAB_switch(true)
	HOOK_BEFORE("OnHandJustGrab", "EASYGRAB_OnHandJustGrab")
	HOOK_BEFORE("OnHandUngrab", "EASYGRAB_OnHandUngrab")
	HOOK_AFTER("SetOnPC", "EASYGRAB_setOnPC")
	HOOK_AFTER("SetInSpace", "EASYGRAB_setInSpace")
end

LIB_AddToInit(EASYGRAB_init)

function EASYGRAB_OnHandJustGrab()
	EASYGRAB_switch(false)
end

function EASYGRAB_OnHandUngrab()
	EASYGRAB_switch(not NetProxy.EASYGRAB_onPC)
end

function EASYGRAB_setInSpace(slotdrop)
	NetProxy.EASYGRAB_onPC = false

	EASYGRAB_switch(true, slotdrop)
end

function EASYGRAB_setOnPC()
	NetProxy.EASYGRAB_onPC = true

	EASYGRAB_switch(false)
end

function EASYGRAB_switch(on, slotdrop)
	_CScript.S059506694240800257508524023498570398425(EASYGRAB_col, on)

	NetProxy.EASYGRAB_on = on
	NetProxy.EASYGRAB_slotdrop = slotdrop
	local willExplode = DoesTrackExist and DoesTrackExist("EXPLODEWP_state") and IsInStates("EXPLODEWP_state", "EXPLODEWP_Timer")
	NetProxy.EASYGRAB_hideCircle = willExplode
end

function EASYGRAB_update()
	if NetProxy.EASYGRAB_on then
		local pos = _FFILocalFuncs[79](this.MotionID)

		_CScript.S06081242284398273149606002349857039842(EASYGRAB_col, pos)

		local t = 2 * math.pi * _CScript.S09231836102136961342571202349857039() * 0.001
		local pulse = math.abs(math.sin(t * 0.5 % math.pi / 2))
		local color = Vector4(0.5, 1, 0.5, 1 - pulse)

		if not this.HidePulseCircle and not NetProxy.EASYGRAB_hideCircle then
			local radius = pulse * 100 * 0.5

			EASYGRAB_drawCircle(pos, color, radius)
		end
	end
end

LIB_AddToUpdatePostMotion(EASYGRAB_update)

function EASYGRAB_drawCircle(pos, color, radius)
	local cam = _EngineFuncs[352](this.World, 10)
	local dist = (cam.T - pos):Norm()
	local r2 = radius^2
	local d = r2 / dist
	local ra2 = r2 - d^2

	if ra2 >= 0 then
		local ra = math.sqrt(ra2)
		local da = dist - d
		pos.w = 50 * ra / da

		Draw2DSprite(pos, EASYGRAB_circle, color, true)
	end
end
