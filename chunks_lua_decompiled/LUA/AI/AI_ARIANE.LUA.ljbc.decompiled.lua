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

dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

local ArianeShader = _EngineFuncs[292]([[
	float3 p2Eye = FBX_vector1.xyz - WorldPos.xyz;
	float X = FBX_vector0.x;
	float A = frac(TexCoord.x - X);
	float pulse = smoothstep(0, 1, FBX_vector0.y - abs(A - 0.5));

	float dist = length(p2Eye);

	float4 R = FBX_vector2 * 1;
	R.rgb += pulse * 15 * FBX_vector3.rgb;
	R.a = 0;

	float distFactor = pow(saturate(1 - dist * FBX_vector3.w), 2);
	R.rgb *= distFactor;

	float nearFactor = (dist - 30) * 0.005;
	R.rgb *= saturate(nearFactor);

	RETURN(R);
]])

function PreloadAI(object)
	this = object
	ArianeFBX = MEDIA_Preload("1 [Ariane " .. _CScript.S03770792633994897650922102349857039842514() .. "] MESHDYN")
	MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")
end

function InitAI(object)
	this = object

	AddInput("SplineWay", OnSpline, "reference")
	AddInput("Show", OnShow)
	AddInput("Hide", OnHide)
	AddThisPropertyBool("ShowAtStart")
	AddThisPropertyBool("UseTeamColor")

	if this.UseTeamColor == nil then
		this.UseTeamColor = false
	end

	AddPropertyColor("ColorBase", "GetColorBase", "SetColorBase")
	AddPropertyColor("ColorPulse", "GetColorPulse", "SetColorPulse")

	ColorList = {
		Vector4(1, 1, 1, 1)
	}

	LIB_Init()

	this.ZOffset = this.ZOffset or 0

	_EngineFuncs[377](201, "OnMapLoaded")
	_EngineFuncs[377](202, "OnPlayerSpawned")
end

function OnPlayerSpawned()
	_FFILocalFuncs[105](ArianeFBX, 0, 2)
	_CScript.S08620667089072943714790102349857039842514632527(ArianeFBX, 0, ArianeShader, Shader_Transp)
	ApplyColors()
end

function ApplyColors()
	if this.UseTeamColor then
		TeamMedia = _EngineFuncs[357](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", PID_GetRealLocalPlayerID())
		this.ColorBase = TeamMedia.ArianeBase
		this.ColorPulse = TeamMedia.ArianePulse
	end

	_CScript.S0863045077501208287361270234985703984251(ArianeFBX, 2, this.ColorBase)

	local c = this.ColorPulse:Clone()
	c.w = 0.01 / this.AppearDist

	_CScript.S0863045077501208287361270234985703984251(ArianeFBX, 3, c)
end

function OnShow()
	_EngineFuncs[377](100, "UpdateAI")
end

function OnHide()
	_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "UpdateAI")
end

function GetColorBase()
	return this.ColorBaseHSLA
end

function SetColorBase(Color)
	this.ColorBaseHSLA = Color
	this.ColorBase = _FFILocalFuncs[116](Color)
end

function GetColorPulse()
	return this.ColorPulseHSLA
end

function SetColorPulse(Color)
	this.ColorPulseHSLA = Color
	this.ColorPulse = _FFILocalFuncs[116](Color)
end

function SaveGizmos()
	local saveParam = {
		ColorPulse = this.ColorPulse,
		ColorBase = this.ColorBase
	}

	return saveParam
end

meshFilled = false

function CreateSpline()
	if Spline then
		Length = _EngineFuncs[357](Spline, "GetSplineMaxLength")
		local nbSegment = math.ceil(Length / 100)
		local segmentSize = Length / nbSegment
		local pointList = _EngineFuncs[357](Spline, "GetSplinePosList", segmentSize)

		for i, pos in ipairs(pointList) do
			pos.z = pos.z + this.ZOffset
		end

		_FFILocalFuncs[244](ArianeFBX, 0, pointList, ColorList, Vector4(1, 0, 0, 0), this.Radius, this.DistanceTileUV, 1, 8)

		meshFilled = true
	end
end

function OnMapLoaded()
	MapLoaded = true

	CreateSpline()

	if this.ShowAtStart then
		_EngineFuncs[377](100, "UpdateAI")
	end
end

function OnSpline(lua)
	Spline = lua

	if MapLoaded then
		CreateSpline()
	end
end

function UpdateAI()
	if meshFilled == true then
		local cam = _EngineFuncs[352](this.World, 10)
		local X = _CScript.S09231836102136961342571202349857039() * 0.001 * this.PulseSpeedFactor % 1000

		_CScript.S0863045077501208287361270234985703984251(ArianeFBX, 0, Vector4(X, this.PulseLengthFactor, 0, 0))
		_CScript.S0863045077501208287361270234985703984251(ArianeFBX, 1, cam.T)
		AddFBXToScene(ArianeFBX)
	end
end

function DrawEditor()
	UpdateAI()
	ApplyColors()
end
