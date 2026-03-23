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

local fxs_file = {
	explosion_back = "{\"id\":1499,\"name\":\"sj_explosion_back\" ,\"column\":0,\"row\":0,\"mediaFileUrl\":null,\"thumbnailUrl\":null,\"mediaFileDuration\":3,\"tracks\":[{\"id\":2997,\"enable\":true,\"projectId\":1499,\"effects\":[{\"id\":7154,\"trackId\":2997,\"name\":\"path\",\"startTime\":1,\"offsetTime\":600,\"priority\":0,\"modes\":{\"VestFront\":{\"texture\":0,\"mode\":\"PATH_MODE\",\"dotMode\":{\"dotConnected\":false,\"feedback\":[{\"startTime\":0,\"endTime\":600,\"playbackType\":\"NONE\",\"pointList\":[]}]},\"pathMode\":{\"feedback\":[]}},\"VestBack\":{\"texture\":0,\"mode\":\"PATH_MODE\",\"dotMode\":{\"dotConnected\":false,\"feedback\":[{\"startTime\":0,\"endTime\":600,\"playbackType\":\"NONE\",\"pointList\":[]}]},\"pathMode\":{\"feedback\":[{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.506\",\"y\":\"0.458\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.499\",\"y\":\"0.000\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.496\",\"y\":\"0.534\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.493\",\"y\":\"1.000\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.536\",\"y\":\"0.497\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"1.000\",\"y\":\"0.498\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.453\",\"y\":\"0.498\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.010\",\"y\":\"0.504\",\"intensity\":\"0.700\",\"time\":600}]}]}}}}]},{\"id\":2998,\"enable\":true,\"projectId\":1499,\"effects\":[{\"id\":7155,\"trackId\":2998,\"name\":\"path\",\"startTime\":0,\"offsetTime\":600,\"priority\":0,\"modes\":{\"VestFront\":{\"texture\":0,\"mode\":\"PATH_MODE\",\"dotMode\":{\"dotConnected\":false,\"feedback\":[{\"startTime\":0,\"endTime\":600,\"playbackType\":\"NONE\",\"pointList\":[]}]},\"pathMode\":{\"feedback\":[]}},\"VestBack\":{\"texture\":0,\"mode\":\"PATH_MODE\",\"dotMode\":{\"dotConnected\":false,\"feedback\":[{\"startTime\":0,\"endTime\":600,\"playbackType\":\"NONE\",\"pointList\":[]}]},\"pathMode\":{\"feedback\":[{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.542\",\"y\":\"0.458\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.846\",\"y\":\"0.104\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.545\",\"y\":\"0.551\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.831\",\"y\":\"0.885\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.451\",\"y\":\"0.554\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.162\",\"y\":\"0.895\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.454\",\"y\":\"0.451\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.162\",\"y\":\"0.114\",\"intensity\":\"0.700\",\"time\":600}]}]}}}}]}],\"hapticEffectSize\":0,\"parentId\":271,\"creationTime\":\"2018-10-05T12:28:33.000Z\",\"updateTime\":\"2018-10-05T12:43:00.000Z\",\"peaks\":null,\"layout\":{\"id\":3,\"name\":\"Tactot\",\"layouts\":{\"VestFront\":[{\"index\":0,\"x\":\"0.000\",\"y\":\"0.000\",\"distance\":0},{\"index\":1,\"x\":\"0.333\",\"y\":\"0.000\",\"distance\":0},{\"index\":2,\"x\":\"0.667\",\"y\":\"0.000\",\"distance\":0},{\"index\":3,\"x\":\"1.000\",\"y\":\"0.000\",\"distance\":0},{\"index\":4,\"x\":\"0.000\",\"y\":\"0.250\",\"distance\":0},{\"index\":5,\"x\":\"0.333\",\"y\":\"0.250\",\"distance\":0},{\"index\":6,\"x\":\"0.667\",\"y\":\"0.250\",\"distance\":0},{\"index\":7,\"x\":\"1.000\",\"y\":\"0.250\",\"distance\":0},{\"index\":8,\"x\":\"0.000\",\"y\":\"0.500\",\"distance\":0},{\"index\":9,\"x\":\"0.333\",\"y\":\"0.500\",\"distance\":0},{\"index\":10,\"x\":\"0.667\",\"y\":\"0.500\",\"distance\":0},{\"index\":11,\"x\":\"1.000\",\"y\":\"0.500\",\"distance\":0},{\"index\":12,\"x\":\"0.000\",\"y\":\"0.750\",\"distance\":0},{\"index\":13,\"x\":\"0.333\",\"y\":\"0.750\",\"distance\":0},{\"index\":14,\"x\":\"0.667\",\"y\":\"0.750\",\"distance\":0},{\"index\":15,\"x\":\"1.000\",\"y\":\"0.750\",\"distance\":0},{\"index\":16,\"x\":\"0.000\",\"y\":\"1.000\",\"distance\":0},{\"index\":17,\"x\":\"0.333\",\"y\":\"1.000\",\"distance\":0},{\"index\":18,\"x\":\"0.667\",\"y\":\"1.000\",\"distance\":0},{\"index\":19,\"x\":\"1.000\",\"y\":\"1.000\",\"distance\":0}],\"VestBack\":[{\"index\":0,\"x\":\"0.000\",\"y\":\"0.000\",\"distance\":0},{\"index\":1,\"x\":\"0.333\",\"y\":\"0.000\",\"distance\":0},{\"index\":2,\"x\":\"0.667\",\"y\":\"0.000\",\"distance\":0},{\"index\":3,\"x\":\"1.000\",\"y\":\"0.000\",\"distance\":0},{\"index\":4,\"x\":\"0.000\",\"y\":\"0.250\",\"distance\":0},{\"index\":5,\"x\":\"0.333\",\"y\":\"0.250\",\"distance\":0},{\"index\":6,\"x\":\"0.667\",\"y\":\"0.250\",\"distance\":0},{\"index\":7,\"x\":\"1.000\",\"y\":\"0.250\",\"distance\":0},{\"index\":8,\"x\":\"0.000\",\"y\":\"0.500\",\"distance\":0},{\"index\":9,\"x\":\"0.333\",\"y\":\"0.500\",\"distance\":0},{\"index\":10,\"x\":\"0.667\",\"y\":\"0.500\",\"distance\":0},{\"index\":11,\"x\":\"1.000\",\"y\":\"0.500\",\"distance\":0},{\"index\":12,\"x\":\"0.000\",\"y\":\"0.750\",\"distance\":0},{\"index\":13,\"x\":\"0.333\",\"y\":\"0.750\",\"distance\":0},{\"index\":14,\"x\":\"0.667\",\"y\":\"0.750\",\"distance\":0},{\"index\":15,\"x\":\"1.000\",\"y\":\"0.750\",\"distance\":0},{\"index\":16,\"x\":\"0.000\",\"y\":\"1.000\",\"distance\":0},{\"index\":17,\"x\":\"0.333\",\"y\":\"1.000\",\"distance\":0},{\"index\":18,\"x\":\"0.667\",\"y\":\"1.000\",\"distance\":0},{\"index\":19,\"x\":\"1.000\",\"y\":\"1.000\",\"distance\":0}]},\"type\":\"Vest\",\"public\":true}}",
	explosion_front = "{\"id\":1440,\"name\":\"sj_explosion_front\",\"column\":0,\"row\":0,\"mediaFileUrl\":null,\"thumbnailUrl\":null,\"mediaFileDuration\":3,\"tracks\":[{\"id\":2879,\"enable\":true,\"projectId\":1440,\"effects\":[{\"id\":7153,\"trackId\":2879,\"name\":\"path\",\"startTime\":0,\"offsetTime\":600,\"priority\":0,\"modes\":{\"VestFront\":{\"texture\":0,\"mode\":\"PATH_MODE\",\"dotMode\":{\"dotConnected\":false,\"feedback\":[{\"startTime\":0,\"endTime\":600,\"playbackType\":\"NONE\",\"pointList\":[]}]},\"pathMode\":{\"feedback\":[{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.494\",\"y\":\"0.444\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.496\",\"y\":\"0.000\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.495\",\"y\":\"0.552\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.500\",\"y\":\"1.000\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.538\",\"y\":\"0.503\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"1.000\",\"y\":\"0.499\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.448\",\"y\":\"0.507\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.000\",\"y\":\"0.499\",\"intensity\":\"0.700\",\"time\":600}]}]}},\"VestBack\":{\"texture\":0,\"mode\":\"PATH_MODE\",\"dotMode\":{\"dotConnected\":false,\"feedback\":[{\"startTime\":0,\"endTime\":600,\"playbackType\":\"NONE\",\"pointList\":[]}]},\"pathMode\":{\"feedback\":[]}}}}]},{\"id\":2880,\"enable\":true,\"projectId\":1440,\"effects\":[{\"id\":7151,\"trackId\":2880,\"name\":\"path\",\"startTime\":0,\"offsetTime\":600,\"priority\":0,\"modes\":{\"VestFront\":{\"texture\":0,\"mode\":\"PATH_MODE\",\"dotMode\":{\"dotConnected\":false,\"feedback\":[{\"startTime\":0,\"endTime\":600,\"playbackType\":\"NONE\",\"pointList\":[]}]},\"pathMode\":{\"feedback\":[{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.523\",\"y\":\"0.457\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.830\",\"y\":\"0.134\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.462\",\"y\":\"0.539\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.167\",\"y\":\"0.865\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.472\",\"y\":\"0.454\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.164\",\"y\":\"0.105\",\"intensity\":\"0.700\",\"time\":600}]},{\"playbackType\":\"FADE_OUT\",\"movingPattern\":\"CONST_SPEED\",\"pointList\":[{\"x\":\"0.535\",\"y\":\"0.535\",\"intensity\":\"0.700\",\"time\":0},{\"x\":\"0.854\",\"y\":\"0.881\",\"intensity\":\"0.700\",\"time\":600}]}]}},\"VestBack\":{\"texture\":0,\"mode\":\"PATH_MODE\",\"dotMode\":{\"dotConnected\":false,\"feedback\":[{\"startTime\":0,\"endTime\":600,\"playbackType\":\"NONE\",\"pointList\":[]}]},\"pathMode\":{\"feedback\":[]}}}}]}],\"hapticEffectSize\":0,\"parentId\":271,\"creationTime\":null,\"updateTime\":\"2018-10-05T12:34:08.000Z\",\"peaks\":null,\"layout\":{\"id\":3,\"name\":\"Tactot\",\"layouts\":{\"VestFront\":[{\"index\":0,\"x\":\"0.000\",\"y\":\"0.000\",\"distance\":0},{\"index\":1,\"x\":\"0.333\",\"y\":\"0.000\",\"distance\":0},{\"index\":2,\"x\":\"0.667\",\"y\":\"0.000\",\"distance\":0},{\"index\":3,\"x\":\"1.000\",\"y\":\"0.000\",\"distance\":0},{\"index\":4,\"x\":\"0.000\",\"y\":\"0.250\",\"distance\":0},{\"index\":5,\"x\":\"0.333\",\"y\":\"0.250\",\"distance\":0},{\"index\":6,\"x\":\"0.667\",\"y\":\"0.250\",\"distance\":0},{\"index\":7,\"x\":\"1.000\",\"y\":\"0.250\",\"distance\":0},{\"index\":8,\"x\":\"0.000\",\"y\":\"0.500\",\"distance\":0},{\"index\":9,\"x\":\"0.333\",\"y\":\"0.500\",\"distance\":0},{\"index\":10,\"x\":\"0.667\",\"y\":\"0.500\",\"distance\":0},{\"index\":11,\"x\":\"1.000\",\"y\":\"0.500\",\"distance\":0},{\"index\":12,\"x\":\"0.000\",\"y\":\"0.750\",\"distance\":0},{\"index\":13,\"x\":\"0.333\",\"y\":\"0.750\",\"distance\":0},{\"index\":14,\"x\":\"0.667\",\"y\":\"0.750\",\"distance\":0},{\"index\":15,\"x\":\"1.000\",\"y\":\"0.750\",\"distance\":0},{\"index\":16,\"x\":\"0.000\",\"y\":\"1.000\",\"distance\":0},{\"index\":17,\"x\":\"0.333\",\"y\":\"1.000\",\"distance\":0},{\"index\":18,\"x\":\"0.667\",\"y\":\"1.000\",\"distance\":0},{\"index\":19,\"x\":\"1.000\",\"y\":\"1.000\",\"distance\":0}],\"VestBack\":[{\"index\":0,\"x\":\"0.000\",\"y\":\"0.000\",\"distance\":0},{\"index\":1,\"x\":\"0.333\",\"y\":\"0.000\",\"distance\":0},{\"index\":2,\"x\":\"0.667\",\"y\":\"0.000\",\"distance\":0},{\"index\":3,\"x\":\"1.000\",\"y\":\"0.000\",\"distance\":0},{\"index\":4,\"x\":\"0.000\",\"y\":\"0.250\",\"distance\":0},{\"index\":5,\"x\":\"0.333\",\"y\":\"0.250\",\"distance\":0},{\"index\":6,\"x\":\"0.667\",\"y\":\"0.250\",\"distance\":0},{\"index\":7,\"x\":\"1.000\",\"y\":\"0.250\",\"distance\":0},{\"index\":8,\"x\":\"0.000\",\"y\":\"0.500\",\"distance\":0},{\"index\":9,\"x\":\"0.333\",\"y\":\"0.500\",\"distance\":0},{\"index\":10,\"x\":\"0.667\",\"y\":\"0.500\",\"distance\":0},{\"index\":11,\"x\":\"1.000\",\"y\":\"0.500\",\"distance\":0},{\"index\":12,\"x\":\"0.000\",\"y\":\"0.750\",\"distance\":0},{\"index\":13,\"x\":\"0.333\",\"y\":\"0.750\",\"distance\":0},{\"index\":14,\"x\":\"0.667\",\"y\":\"0.750\",\"distance\":0},{\"index\":15,\"x\":\"1.000\",\"y\":\"0.750\",\"distance\":0},{\"index\":16,\"x\":\"0.000\",\"y\":\"1.000\",\"distance\":0},{\"index\":17,\"x\":\"0.333\",\"y\":\"1.000\",\"distance\":0},{\"index\":18,\"x\":\"0.667\",\"y\":\"1.000\",\"distance\":0},{\"index\":19,\"x\":\"1.000\",\"y\":\"1.000\",\"distance\":0}]},\"type\":\"Vest\",\"public\":true}}"
}
local boxes = {
	body = Matrix(Vector4(20, 0, 0, 0), Vector4(0, 23, 0, 0), Vector4(0, 0, 13, 0), Vector4(0, 14, -4, 1)),
	head = Matrix(Vector4(12, 0, 0, 0), Vector4(0, 10, 0, 0), Vector4(0, 0, 3, 0), Vector4(0, 5, 8, 1)),
	hand_l = Matrix(Vector4(8, 0, 0, 0), Vector4(0, 4, 0, 0), Vector4(0, 0, 4, 0), Vector4(20, 0, 0, 1)),
	hand_r = Matrix(Vector4(8, 0, 0, 0), Vector4(0, 4, 0, 0), Vector4(0, 0, 4, 0), Vector4(-20, 0, 0, 1)),
	foot_l = Matrix(Vector4(8, 0, 0, 0), Vector4(0, 15, 0, 0), Vector4(0, 0, 8, 0), Vector4(0, -30, 0, 1)),
	foot_r = Matrix(Vector4(8, 0, 0, 0), Vector4(0, 15, 0, 0), Vector4(0, 0, 8, 0), Vector4(0, -30, 0, 1))
}
local bone_to_pos = {
	[0] = {
		1
	},
	{
		1,
		6
	},
	{
		1,
		5
	},
	{
		1
	},
	{
		6
	},
	{
		5
	},
	[6] = {
		1
	},
	[7] = {
		6
	},
	[8] = {
		5
	},
	[9] = {
		1
	},
	[10] = {
		6
	},
	[11] = {
		5
	},
	[12] = {
		1
	},
	[13] = {
		1
	},
	[14] = {
		1,
		2
	},
	[15] = {
		1
	},
	[16] = {
		1
	},
	[17] = {
		1,
		2
	},
	[18] = {
		4
	},
	[19] = {
		3
	},
	[20] = {
		2
	},
	[21] = {
		4
	},
	[22] = {
		3
	}
}

function haptic_suit_init()
	_CScript.S02710384562219117716761002349857039842514("explosion", fxs_file.explosion_front, fxs_file.explosion_back)
end

function haptic_suit_debug_draw(player_scene, mats)
	RenderDebugBox(boxes.body * mats.body, Vector4(1, 1, 1, 0), nil, {
		NoZ = true
	})
	RenderDebugBox(boxes.head * mats.head, Vector4(1, 1, 1, 0), nil, {
		NoZ = true
	})
	RenderDebugBox(boxes.hand_l * mats.hand_l, Vector4(1, 1, 1, 0), nil, {
		NoZ = true
	})
	RenderDebugBox(boxes.hand_r * mats.hand_r, Vector4(1, 1, 1, 0), nil, {
		NoZ = true
	})
	RenderDebugBox(boxes.foot_l * mats.foot_l, Vector4(1, 1, 1, 0), nil, {
		NoZ = true
	})
	RenderDebugBox(boxes.foot_r * mats.foot_r, Vector4(1, 1, 1, 0), nil, {
		NoZ = true
	})
	RenderDebugMatrix(boxes.body * mats.body * 0.01, nil, {
		NoZ = true
	})
	RenderDebugMatrix(boxes.head * mats.head * 0.01, nil, {
		NoZ = true
	})
	RenderDebugMatrix(boxes.hand_l * mats.hand_l * 0.01, nil, {
		NoZ = true
	})
	RenderDebugMatrix(boxes.hand_r * mats.hand_r * 0.01, nil, {
		NoZ = true
	})
	RenderDebugMatrix(boxes.foot_l * mats.foot_l * 0.01, nil, {
		NoZ = true
	})
	RenderDebugMatrix(boxes.foot_r * mats.foot_r * 0.01, nil, {
		NoZ = true
	})
end

local mats = {}

function haptic_suit_update(player_scene, body_mat)
	mats.body = _EngineFuncs[436](player_scene, 9) * body_mat
	mats.head = _EngineFuncs[436](player_scene, 20) * body_mat
	mats.hand_l = _EngineFuncs[436](player_scene, 19) * body_mat
	mats.hand_r = _EngineFuncs[436](player_scene, 18) * body_mat
	mats.foot_l = _EngineFuncs[436](player_scene, 5) * body_mat
	mats.foot_r = _EngineFuncs[436](player_scene, 4) * body_mat

	_CScript.S027208965365505267117060023498570398(1, boxes.body * mats.body)
	_CScript.S027208965365505267117060023498570398(2, boxes.head * mats.head)
	_CScript.S027208965365505267117060023498570398(3, boxes.hand_l * mats.hand_l)
	_CScript.S027208965365505267117060023498570398(4, boxes.hand_r * mats.hand_r)
	_CScript.S027208965365505267117060023498570398(5, boxes.foot_l * mats.foot_l)
	_CScript.S027208965365505267117060023498570398(6, boxes.foot_r * mats.foot_r)
end

function haptic_suit_on_hit(impulse, hitpoint, normal, bone)
	if not hitpoint then
		_EngineFuncs[349]("No hitpoint position")

		return
	end

	if not bone then
		_EngineFuncs[349]("No bone")

		return
	end

	local intensity = impulse and impulse:SqrNorm() / 4000000 or 1
	local positions = bone_to_pos[bone]

	if not positions then
		_EngineFuncs[351]("Unknown position for bone: " .. bone)
	else
		_FFILocalFuncs[24](hitpoint, intensity, normal, positions)
	end
end

function haptic_suit_on_explosion(position, radius, normal)
	local intensity = (mats.body.T - position):SqrNorm() / (radius * radius)
	intensity = math.min(math.max(0.2, intensity), 1)

	_CScript.S0269169490836139934644990234985703984251("explosion", position, intensity, normal, 1)
end
