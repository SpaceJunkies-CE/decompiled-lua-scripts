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
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")

MAN_INTEL = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")

function PreloadAI(object)
	this = object
end

function InitAI(object)
	this = object
	this.IntelRank = this.IntelRank or 1
	this.Height = this.Height or 0

	AddInput("ObjectToIntellize", SetObject, "reference")
	AddInput("On", OnOn)
	AddInput("Off", OnOff)
	AddThisPropertyFloat("Height", Vector4(0, 200, 5))
	AddThisPropertyFloat("IntelRank", Vector4(1, #this.IntelList, 1))
	_EngineFuncs[377](264, "OnLanguageChange")
	OnLuaEnd(function ()
		if IntelIndex then
			_EngineFuncs[356](MAN_INTEL, "UnregisterIntel", IntelIndex, 0)
			_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "OnLanguageChange")

			IntelIndex = nil
		end
	end)
end

function OnLanguageChange()
	LOC_CleanCache()

	if IntelIndex then
		_EngineFuncs[359](MAN_INTEL, "UpdateIntelParams", IntelIndex, {
			Text = LOC(this.IntelList[this.IntelRank])
		})
	end
end

function SetObject(lua)
	ObjectLua = lua
end

function OnOn()
	if not IntelIndex then
		ObjectScene = LUA_GetSceneMediaIndex(ObjectLua)
		ObjectRank = _EngineFuncs[357](ObjectLua, "this", "Object")
		ObjectMotion = LUA_GetMotionID(ObjectLua)

		if ObjectRank == nil then
			ObjectPosition = _EngineFuncs[357](ObjectLua, "this", "Matrix").T
		end

		local message = this.IntelList[this.IntelRank]

		if not message then
			_EngineFuncs[351]("[LD] ", this.NetName, " got invalid message, no message at rank ", this.IntelRank)
		end

		local params = {
			NearFade = true,
			SceneIDX = ObjectScene,
			ObjectIDX = ObjectRank,
			WorldOffset = Vector4(0, 0, this.Height),
			Text = LOC(message),
			WorldPosition = ObjectPosition
		}
		IntelIndex = _EngineFuncs[359](MAN_INTEL, "RegisterIntel", params)
	end
end

function OnOff()
	if IntelIndex then
		_EngineFuncs[356](MAN_INTEL, "UnregisterIntel", IntelIndex)

		IntelIndex = nil
	end
end

function UpdateAI()
	return
end

function DrawEditor()
	local mat = _FFILocalFuncs[99](this.EditorMediaIndex)
	EditPos = mat.T:Clone()
	EditPos.w = 1
	local cam = _EngineFuncs[352](this.World, 10)
	local dist = (cam.T - EditPos):Norm()
	EditPos.w = math.max(0.5, 1000 / dist)

	Draw2DText(EditPos + Vector4(0, 0, this.Height), this.IntelList[this.IntelRank], Vector4(1, 1, 1, 1), false, Vector4(0))
end
