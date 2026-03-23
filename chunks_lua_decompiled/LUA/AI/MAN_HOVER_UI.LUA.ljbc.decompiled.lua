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
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")

function PreloadAI(object)
	CameraLua = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")
	FontMediaIndex = MEDIA_Preload(Font_ToString(FONTS.PlayerName))

	return MediasToPreload
end

function InitAI()
	HoverUIs = {}
	HoverTuto = {}
	HoverTutoHUD = {}
	LastSpawntime = _CScript.S09231836102136961342571202349857039()

	_EngineFuncs[377](180, "displayAll")
end

function displayAll()
	displayAllHoverUI()
	displayAllMsgUI()
	DisplayAllHoverTutoUI()
	DisplayAllHoverTutoHUD()
end

function addHoverUI(pos, txt, color, scale, scaleappear)
	local ctime = _CScript.S09231836102136961342571202349857039()
	local time = math.min(ctime - LastSpawntime - 15, 0)
	LastSpawntime = ctime - time
	local hover = {
		up = 0,
		pos = pos,
		txt = txt,
		color = color or Vector4(0.5, 0.5, 0.5, 0),
		scale = scale or 1,
		time = time
	}

	table.insert(HoverUIs, hover)
end

MsgUIs = {}

function AddMsgUI(pos, txt, color, scale, scaleratio, timeratio)
	local msg = {
		t = 1,
		pos = pos,
		txt = txt,
		color = color or Vector4(0.5, 0.5, 0.5, 0),
		scale = scale or 1,
		scaleratio = scaleratio or 2,
		timeratio = timeratio
	}

	table.insert(MsgUIs, msg)
end

function displayAllMsgUI()
	local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
	local dtfactor = dt * 90 / 1000
	local smooth = 1 - 0.9^dtfactor
	local sight = _EngineFuncs[352](CameraLua, 1)

	for i, msg in pairs(MsgUIs) do
		local s = smooth

		if msg.timeratio then
			s = 1 - (1 - 0.1^msg.timeratio)^dtfactor
		end

		msg.t = _CScript.S026414473385570074520150023498(msg.t, 0, s)

		if msg.t < 0.01 then
			MsgUIs[i] = nil
		else
			local pos = msg.pos:Clone()
			pos.w = msg.scale * (1 + msg.scaleratio * (0.5 + 0.5 * msg.t))
			local dist = (sight.T - msg.pos):Norm()
			local invdist = 100 / dist
			pos.w = pos.w * math.max(0.2, 0.5 * invdist)
			local color = msg.color
			color.w = msg.t

			Draw2DText(pos, msg.txt, color, false, Vector4(), FontMediaIndex)
		end
	end
end

function displayAllHoverUI()
	local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
	local dtfactor = dt * 90 / 1000
	local smooth = 1 - 0.99^dtfactor
	local sight = _EngineFuncs[352](CameraLua, 1)
	local sight = _FFILocalFuncs[122](sight, sight.J, Vector4(0, 0, 1))

	for i, hover in pairs(HoverUIs) do
		hover.time = hover.time + dt

		if hover.time >= 0 then
			if hover.time >= 2000 then
				HoverUIs[i] = nil
			else
				local dist = (sight.T - hover.pos):Norm()
				local invdist = 100 / dist
				local t = hover.time / 2000
				local ncurve = t > 0.5 and ((1 - t) / 0.5)^4 or 1
				hover.up = _CScript.S026414473385570074520150023498(hover.up, 200, smooth)
				local t = hover.time * 0.001 * math.pi * 2
				local side = 25 * math.sin(t * 0.1) * math.sin(t * 0.3)
				local pos = hover.pos + sight * Vector4(side, hover.up * dist / 1000, 0, 0)
				pos.w = hover.scale * math.max(0.2, 0.5 * invdist)
				local color = hover.color
				color.w = ncurve

				Draw2DText(pos, hover.txt, color, false, Vector4(), FontMediaIndex)
			end
		end
	end
end

function AddHoverTutoUI(pos, txt, color, scale, duration, delay)
	delay = delay or 0
	delay = -delay
	local hover = {
		up = 0,
		pos = pos,
		txt = txt,
		color = color or Vector4(0.5, 0.5, 0.5, 0),
		scale = scale or 1,
		time = delay,
		duration = duration
	}

	table.insert(HoverTuto, hover)
end

function DisplayAllHoverTutoUI()
	local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()
	local dtfactor = dt * 90 / 1000
	local smooth = 1 - 0.99^dtfactor
	local sight = _EngineFuncs[352](CameraLua, 1)
	local sight = _FFILocalFuncs[122](sight, sight.J, Vector4(0, 0, 1))

	for i, hover in pairs(HoverTuto) do
		hover.time = hover.time + dt

		if hover.time >= 0 then
			if hover.duration <= hover.time then
				HoverTuto[i] = nil
			else
				local dist = (sight.T - hover.pos):Norm()
				local invdist = 100 / dist
				local t = hover.time / hover.duration
				local ncurve = t > 0.5 and ((1 - t) / 0.5)^4 or 1
				hover.up = _CScript.S026414473385570074520150023498(hover.up, 200, smooth)
				local t = hover.time * 0.001 * math.pi * 2
				local side = 25 * math.sin(t * 0.1) * math.sin(t * 0.3)
				local pos = hover.pos + sight * Vector4(side, hover.up * dist / 1000, 0, 0)
				pos.w = hover.scale * math.max(0.2, 0.5 * invdist)
				local color = hover.color
				color.w = ncurve

				Draw2DText(pos, hover.txt, color, false, Vector4(), FontMediaIndex)
			end
		end
	end
end

function AddHoverTutoHUD(txt, color, scale, duration, delay)
	delay = delay or 0
	pos = Vector4(0, 0, 400, 0)
	local hover = {
		up = 0,
		pos = pos,
		txt = txt,
		color = color or Vector4(0.5, 0.5, 0.5, 0),
		scale = scale or 1,
		time = delay,
		duration = duration
	}

	table.insert(HoverTutoHUD, hover)
end

function DisplayAllHoverTutoHUD()
	local camMat = _EngineFuncs[352](CameraLua, 1)
	local dt = MOTION_FixedDT and 11.11111111111111 or _CScript.S0920048163272665575829650234985703984()

	for i, hover in pairs(HoverTutoHUD) do
		hover.time = hover.time + dt

		if hover.time > 0 then
			local ratio = hover.time / hover.duration

			if ratio > 1 then
				HoverTutoHUD[i] = nil
			else
				local hoverPos = hover.pos
				hoverPos.y = hoverPos.y + ratio * 0.01
				local pos = camMat.T - camMat.K * hoverPos.z + camMat.I * hoverPos.z * hoverPos.x + camMat.J * hoverPos.z * hoverPos.y
				pos.w = hover.scale
				local color = hover.color
				color.w = _CScript.S026414473385570074520150023498(color.w, 0, ratio^6)

				Draw2DText_CAMERASPACE(pos + Vector4(0, 0, 0), hover.txt, color, false, Vector4(), FontMediaIndex, camMat.J)
			end
		end
	end
end
