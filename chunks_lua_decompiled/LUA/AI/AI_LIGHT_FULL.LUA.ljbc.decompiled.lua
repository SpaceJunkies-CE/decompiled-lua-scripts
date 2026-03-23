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
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_BREAKABLE.LUA")

GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
local SpeedMode = false

function InitAI(object)
	this = object

	if this.Color == nil then
		_EngineFuncs[351](string.format("[LD]Field 'Color' must be defined in template '%s'", this.TemplateName))
	else
		local intensityScale = math.max(math.max(this.Color.x, this.Color.y, this.Color.z) / 10, 1)
		local normalizedColorFactor = 1 / (intensityScale * 10)
		this.ColorHSLA = _FFILocalFuncs[117](this.Color * normalizedColorFactor)
	end

	if this.Type == nil then
		_EngineFuncs[351](string.format("[LD]Field 'Type' must be defined in template '%s'", this.TemplateName))
	end

	this.Falloff = this.Falloff or 0.9
	this.Distance = this.Distance or 2000
	this.Focale = this.Focale or 1.5
	this.ProbelightEmit = this.ProbelightEmit or false

	if this.DoSpecular == nil then
		this.DoSpecular = true
	end

	this.MotionID = -1

	if this.MotionStaticMeshName then
		this.MotionStaticMeshObj = _EngineFuncs[272](this.SceneMediaIndex, this.MotionStaticMeshName)

		if this.MotionStaticMeshObj == nil then
			error(string.format("Invalid static mesh \"%s\" in fbx \"%s\"", this.MotionStaticMeshName, _EngineFuncs[295](this.SceneMediaIndex)))
		end

		if this.MotionStaticMeshObj >= 0 then
			this.MotionStaticID = _EngineFuncs[200](this.SceneMediaIndex, this.MotionStaticMeshObj)

			_CScript.S06100168556463127162657602349857039842514(this.MotionStaticID, this.Restitution)
			OnLuaEnd(function ()
				_CScript.S0519022455702650213672750234985703984(this.MotionStaticID)
			end)
		end

		if this.NoCollision then
			_EngineFuncs[212](this.MotionStaticID, false)
		end

		this.MotionID = this.MotionStaticID
	else
		this.Breakable = false
		this.NetworkSimple = true
	end

	LIB_Init()

	if this.MotionID == -1 then
		this.MotionID = nil
	end

	Enabled = true

	if this.Enabled ~= nil then
		Enabled = this.Enabled
	end

	WasEnabled = not Enabled

	if this.Light then
		this.ObjectLight = _EngineFuncs[272](this.SceneMediaIndex, this.Light)
	end

	if this.LightOff then
		this.ObjectLightOff = _EngineFuncs[272](this.SceneMediaIndex, this.LightOff)
	end

	this.SndID = _CScript.S089407029592557573503077023498570398(_EngineFuncs[307]() .. _CScript.S04490185084381500306389702349857039())

	_CScript.S09070326096332005113306202349857039842514(this.SndID, this.Matrix.T, this.Matrix.I)
	OnLuaEnd(function ()
		_CScript.S0912000056649646670339030234985703984251(this.SndID)
		_CScript.S089514360032763546075073023498570398(this.SndID)
	end)

	if this.Type == 1 and this.Target then
		if _EngineFuncs[369](this.Target) == "Matrix" then
			SetLightTarget(this.Target)
		else
			_EngineFuncs[351](string.format("[LD]Obsolete Target: please reedit and save the light %s", this.NetName))
		end
	end

	_EngineFuncs[377](100, "UpdateAI", 1)
	_EngineFuncs[377](160, "UpdateEditorAI", 1)

	if this.Channel ~= nil then
		_EngineFuncs[377](this.Channel, "Switch", 1)
	end

	AddInput("Toggle", Switch, "boolean")
	AddInput("SetOn", SwitchOn)
	AddInput("SetOff", SwitchOff)

	if this.Type == 1 then
		AddGizmo("Target", {
			getLocalMat = "GetLightTarget",
			setLocalMat = "SetLightTarget"
		})
		AddGizmo("Focale", {
			getLocalMat = "GetGizmoFocale",
			setLocalMat = "SetGizmoFocale"
		})
		AddThisPropertyBool("CastShadow")
		AddThisPropertyFloat("Falloff")
	elseif this.Type == 2 then
		AddGizmo("Target", {
			getLocalMat = "GetLightTarget",
			setLocalMat = "SetLightTarget"
		})
	end

	AddThisPropertyBool("ProbelightEmit")
	AddThisPropertyBool("DoSpecular")
	AddPropertyColor("LightColor", "GetPropColor", "SetPropColor")
	AddPropertyFloat("LightFlare", "GetPropFlare", "SetPropFlare", "GetPropFlareRange")
	AddThisPropertyBool("Enabled")
end

function SwitchOn()
	Switch(true)
end

function SwitchOff()
	Switch(false)
end

function Switch(on)
	if on == nil then
		Enabled = not Enabled
	else
		Enabled = on
	end
end

function UpdateAI()
	LIB_Update()

	if not SpeedMode and Enabled and this.Type then
		local direction = this.Matrix.J:Clone()
		local dirScale = direction:Norm()

		direction:Normalize()

		direction.w = this.Focale

		AddKeyLight(this.LUAMediaIndex, this.Type, direction, this.Matrix.T, this.Color * 0.2, this.Distance * dirScale, this.CastShadow, this.ProbelightEmit, this.Falloff, 1, this.DoSpecular)
	end

	UpdateObjectHides()
end

function GetLightTarget()
	return _FFILocalFuncs[151](Vector4(0, this.Distance, 0, 1))
end

function SetLightTarget(localMat)
	local currentMat = _EngineFuncs[285](this.EditorMediaIndex, 0)
	local targetmat = localMat * currentMat
	local mat = _FFILocalFuncs[145](targetmat.T - currentMat.T, currentMat.K, currentMat.T)
	mat = _FFILocalFuncs[118](mat, _FFILocalFuncs[119](currentMat))

	_EngineFuncs[359](this.World, "WORLD_AI_SetTransform", this.SceneId, mat)

	this.Distance = localMat.T:Norm()
end

function GetGizmoFocale()
	return _FFILocalFuncs[151](Vector4(this.Distance / this.Focale, this.Distance, 0, 1))
end

function SetGizmoFocale(localMat)
	this.Focale = this.Distance / localMat.T.x
end

function DrawEditor(isSelected, highlightColor)
	local currentMat = _EngineFuncs[285](this.EditorMediaIndex, 0)
	local scale = _FFILocalFuncs[119](currentMat)
	local color = Vector4(1)

	if isSelected then
		color = Vector4(1, 1, 0, 0)
	elseif highlightColor then
		color = highlightColor * 1
		color.w = 0
	end

	if this.Type == 1 then
		local LightEnd = GetLightTarget().T * currentMat
		local focaleGizmo = GetGizmoFocale().T * currentMat
		local debugConeMat = currentMat:Clone()
		local discSize = (focaleGizmo - LightEnd):Norm()
		debugConeMat.I = debugConeMat.I:Normalize() * discSize
		debugConeMat.K = debugConeMat.K:Normalize() * discSize
		debugConeMat.J = debugConeMat.J * this.Distance

		RenderDebugCone(debugConeMat, color)

		local debugCylinderMat = debugConeMat:Clone()

		debugCylinderMat.I:Normalize()

		debugCylinderMat.J = debugCylinderMat.J / 2

		debugCylinderMat.K:Normalize()

		debugCylinderMat.T = debugCylinderMat.T + debugCylinderMat.J

		RenderDebugCylinder(debugCylinderMat, color)
	elseif this.Type == 2 then
		RenderDebugSphere(currentMat.T, this.Distance * scale.y, color)
	end
end

function GetPropColor()
	return this.ColorHSLA
end

function SetPropColor(value)
	this.ColorHSLA = value
	local flare = this.Color.w
	this.Color = _FFILocalFuncs[116](value) * 10
	this.Color.w = flare
end

function GetPropFlare()
	return this.Color.w
end

function SetPropFlare(value)
	this.Color.w = value
end

function GetPropFlareRange()
	return Vector4(0, 2, 0.1)
end

function UpdateEditorAI()
	if this.Type then
		local currentMat = _EngineFuncs[285](this.EditorMediaIndex, 0)
		local direction = currentMat.J:Clone()
		local dirScale = direction:Norm()

		direction:Normalize()

		direction.w = this.Focale

		if this.Enabled then
			AddKeyLight(this.LUAMediaIndex, this.Type, direction, currentMat.T, this.Color * 0.2, this.Distance * dirScale, this.CastShadow, this.ProbelightEmit, this.Falloff, 1, this.DoSpecular)
		end
	end
end

function SaveGizmos()
	local saveParam = {}

	if this.Type == 1 then
		saveParam.Focale = this.Focale
		saveParam.Target = GetLightTarget()
	elseif this.Type == 2 then
		saveParam.Distance = this.Distance
	end

	saveParam.Color = this.Color

	return saveParam
end

function UpdateObjectHides()
	if WasEnabled ~= Enabled then
		if this.ObjectLight then
			_FFILocalFuncs[103](this.SceneMediaIndex, this.ObjectLight, not Enabled)
		end

		if this.ObjectLightOff then
			_FFILocalFuncs[103](this.SceneMediaIndex, this.ObjectLightOff, Enabled)
		end

		WasEnabled = Enabled
	end
end

function OnDamage(damageInfos, isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "OnDamage", PrepareDamageForNet(damageInfos), true)
	end

	Switch(false)
	BreakableOnDamage(damageInfos)
end
