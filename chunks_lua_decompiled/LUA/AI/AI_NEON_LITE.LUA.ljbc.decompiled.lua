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
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_EDITOR_GIZMO.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")

GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")

function PreloadAI(object)
	MAN_LIGHT_POOL = MEDIA_Preload(".\\LUA\\AI\\MAN_LIGHT_POOL.LUA")
end

Enabled = true

function InitAI(object)
	this = object

	if this.BaseColor == nil then
		_EngineFuncs[351]("[LD]Field 'BaseColor' must be defined in tpl")
	else
		local intensityScale = math.max(math.max(this.BaseColor.x, this.BaseColor.y, this.BaseColor.z) / 10, 1)
		local normalizedColorFactor = 1 / (intensityScale * 10)
		this.ColorHSLA = _FFILocalFuncs[117](this.BaseColor * normalizedColorFactor)
	end

	this.ProbelightEmit = this.ProbelightEmit == nil or this.ProbelightEmit

	if this.DoSpecular == nil then
		this.DoSpecular = true
	end

	AddInput("Toggle", Switch, "boolean")
	AddInput("SetOn", SwitchOn)
	AddInput("SetOff", SwitchOff)
	AddGizmo("Radius", {
		getLocalMat = "GetNeonRadius",
		setLocalMat = "SetNeonRadius"
	})
	AddGizmo("LeftHandle", {
		getLocalMat = "GetLeftHandle",
		setLocalMat = "SetLeftHandle"
	})
	AddGizmo("RightHandle", {
		getLocalMat = "GetRightHandle",
		setLocalMat = "SetRightHandle"
	})
	AddGizmo("ClippingVector", {
		getLocalMat = "GetClippingVector",
		setLocalMat = "SetClippingVector",
		isVisible = "UseClippingVector"
	})
	AddPropertyColor("BaseColor", "GetPropColor", "SetPropColor")
	AddThisPropertyBool("ProbelightEmit")
	AddThisPropertyBool("DoSpecular")
	AddThisPropertyBool("UseClippingVector")

	this.SelfIllumFactor = this.SelfIllumFactor or 1

	AddThisPropertyFloat("SelfIllumFactor")

	if this.Enabled ~= nil then
		Enabled = this.Enabled
	end

	Switch(Enabled)

	this.BaseColor.w = 1

	if this.SceneMediaIndex ~= nil then
		if this.Light then
			this.ObjectLight = _EngineFuncs[272](this.SceneMediaIndex, this.Light)

			if this.ObjectLight ~= nil then
				_FFILocalFuncs[213](this.SceneMediaIndex, this.ObjectLight, 0, Vector4(1, 1, 1, 1))
				_FFILocalFuncs[213](this.SceneMediaIndex, this.ObjectLight, 1, this.BaseColor)
				_FFILocalFuncs[213](this.SceneMediaIndex, this.ObjectLight, 5, Vector4(1, 1, 1, this.SelfIllumFactor))
			end
		end

		if this.Dark then
			this.ObjectDark = _EngineFuncs[272](this.SceneMediaIndex, this.Dark)

			if this.ObjectDark ~= nil then
				_FFILocalFuncs[103](this.SceneMediaIndex, this.ObjectDark, true)
			end
		end

		if this.Broken then
			this.ObjectBroken = _EngineFuncs[272](this.SceneMediaIndex, this.Broken)

			if this.ObjectBroken ~= nil then
				_FFILocalFuncs[103](this.SceneMediaIndex, this.ObjectBroken, true)
			end
		end
	end

	OnLuaEnd(function ()
		_EngineFuncs[359](MAN_LIGHT_POOL, "PoolRemoveLight", this.LUAMediaIndex)
	end)
	UpdateAI()
	_EngineFuncs[377](160, "UpdateAI")
end

function GetPropColor()
	return this.ColorHSLA
end

function SetPropColor(value)
	this.ColorHSLA = value
	this.BaseColor = _FFILocalFuncs[116](value) * 10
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

	UpdateAI()
end

function UpdateAI()
	if Enabled then
		local visualMat = _EngineFuncs[285](this.EditorMediaIndex, 0)
		local lengthScale = visualMat.J:Norm()
		local pos = this.Matrix.T - 8 * this.Matrix.K - 50 * this.Matrix.J * lengthScale
		local dir = this.Matrix.J:Normalize()
		dir.w = lengthScale * 100
		pos.w = this.Radius

		if this.UseClippingVector then
			local Turn = this.ClippingVector * this.ClippingVector.w
			Turn.w = 0
			clippingVector = Turn * visualMat
			local clippingVectorw = clippingVector:Norm()

			clippingVector:Normalize()

			clippingVector.w = clippingVectorw
		end

		if this.Light then
			local objectLight = _EngineFuncs[272](this.EditorMediaIndex, this.Light)

			if objectLight ~= nil then
				_FFILocalFuncs[213](this.EditorMediaIndex, objectLight, 0, Vector4(1, 1, 1, 1))
				_FFILocalFuncs[213](this.EditorMediaIndex, objectLight, 1, this.BaseColor)
				_FFILocalFuncs[213](this.EditorMediaIndex, objectLight, 5, Vector4(1, 1, 1, this.SelfIllumFactor))
			end
		end

		_EngineFuncs[359](MAN_LIGHT_POOL, "PoolAddLight", this.LUAMediaIndex, 3, dir, pos, this.BaseColor * 0.05, this.Radius, false, this.ProbelightEmit, nil, 1, this.DoSpecular, clippingVector)
	else
		_EngineFuncs[359](MAN_LIGHT_POOL, "PoolRemoveLight", this.LUAMediaIndex)
	end
end

function GetNeonRadius()
	return _FFILocalFuncs[151](Vector4(0, 0, this.Radius, 1))
end

function SetNeonRadius(localMat)
	this.Radius = math.abs(localMat.T.z)
end

function GetLeftHandle()
	return _FFILocalFuncs[151](Vector4(0, 50, 0, 1))
end

function SetLeftHandle(localMat)
	local currentMat = _EngineFuncs[285](this.EditorMediaIndex, 0)
	local scale = _FFILocalFuncs[119](currentMat)
	local refMat = _EngineFuncs[285](this.EditorMediaIndex, 0)
	local globalPos = localMat.T * refMat
	local rightHandlePos = GetRightHandle().T * refMat
	local jDir = globalPos - rightHandlePos
	scale.y = jDir:Norm() / 100
	local newMat = _FFILocalFuncs[146]((globalPos + rightHandlePos) * 0.5, _FFILocalFuncs[126](jDir, Vector4(0, 1, 0, 0)), scale)

	_EngineFuncs[359](this.World, "WORLD_AI_SetTransform", this.SceneId, newMat)
end

function GetRightHandle()
	return _FFILocalFuncs[151](Vector4(0, -50, 0, 1))
end

function SetRightHandle(localMat)
	local currentMat = _EngineFuncs[285](this.EditorMediaIndex, 0)
	local scale = _FFILocalFuncs[119](currentMat)
	local refMat = _EngineFuncs[285](this.EditorMediaIndex, 0)
	local globalPos = localMat.T * refMat
	local leftHandlePos = GetLeftHandle().T * refMat
	local jDir = leftHandlePos - globalPos
	scale.y = jDir:Norm() / 100
	local newMat = _FFILocalFuncs[146]((globalPos + leftHandlePos) * 0.5, _FFILocalFuncs[126](jDir, Vector4(0, 1, 0, 0)), scale)

	_EngineFuncs[359](this.World, "WORLD_AI_SetTransform", this.SceneId, newMat)
end

DefaultClippingVector = Vector4(0, 0, 1, 50)

function GetClippingVector()
	local v = this.ClippingVector or DefaultClippingVector

	return _FFILocalFuncs[151](v.w * Vector4(v.x, v.y, v.z, 0))
end

function SetClippingVector(localMat)
	local v = localMat.T:Clone()
	v.w = 0
	local norm = v:Norm()

	if norm > 0 then
		v = v / norm
		v.w = norm
		this.ClippingVector = v:Clone()
	end
end

function UseClippingVector()
	return this.UseClippingVector == true
end

function DrawEditor(isSelected, highlightColor)
	local color = Vector4(1)

	if isSelected then
		color = Vector4(1, 1, 0, 0)
	elseif highlightColor then
		color = highlightColor * 1
		color.w = 0
	end

	local debugCylinderMat = _EngineFuncs[285](this.EditorMediaIndex, 0)
	local discSize = this.Radius
	debugCylinderMat.J = debugCylinderMat.J * 50
	debugCylinderMat.I = debugCylinderMat.I * discSize
	debugCylinderMat.K = debugCylinderMat.K * discSize

	RenderDebugCylinder(debugCylinderMat, color)

	if this.UseClippingVector then
		local clippingVectorMatrix = _EngineFuncs[285](this.EditorMediaIndex, 0)
		local v = this.ClippingVector or DefaultClippingVector
		local dest = v.w * Vector4(v.x, v.y, v.z, 0)
		local destG = dest * clippingVectorMatrix
		clippingVectorMatrix.T = clippingVectorMatrix.T + destG * 0.5
		clippingVectorMatrix.I = -destG * 0.5
		local k = clippingVectorMatrix.I^clippingVectorMatrix.J

		if k:Norm() == 0 then
			clippingVectorMatrix.J = (clippingVectorMatrix.K^clippingVectorMatrix.I):Normalize()
			clippingVectorMatrix.K = (clippingVectorMatrix.I^clippingVectorMatrix.J):Normalize()
		else
			clippingVectorMatrix.K = k:Normalize()
			clippingVectorMatrix.J = (clippingVectorMatrix.K^clippingVectorMatrix.I):Normalize()
		end

		RenderDebugCylinder(clippingVectorMatrix, color)

		clippingVectorMatrix.T = clippingVectorMatrix.T + destG * 0.5
		clippingVectorMatrix.I = clippingVectorMatrix.I:Normalize() * 0.01
		clippingVectorMatrix.J = clippingVectorMatrix.J * 100
		clippingVectorMatrix.K = clippingVectorMatrix.K * 100

		RenderDebugCylinder(clippingVectorMatrix, color)
	end
end

function SaveGizmos()
	local saveParam = {
		Radius = this.Radius,
		BaseColor = this.BaseColor,
		UseClippingVector = this.UseClippingVector,
		ClippingVector = this.ClippingVector
	}

	return saveParam
end
