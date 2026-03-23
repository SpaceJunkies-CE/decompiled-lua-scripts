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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\LIB_UI_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")

CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
INTEL_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_INTEL.LUA")

dofile(".\\LUA\\GLOBALHEADER.LUA")

HUD_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_HUD.LUA")
CAMERALUA = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
local LogoBluePlayerRef, LogoRedPlayerRef, LogoDeadBlueRef, LogoDeadRedRef, LogoObjectiveDefendRef, LogoObjectiveAttackRef, LogoObjectiveSmallRef, LogoArrowBlueRef, LogoArrowRedRef, LogoArrowObjectiveRef, FontMediaIndexIntelRef, ProjectionMat, InverseProjectionMat = nil

function InitIntelRefs()
	if LogoBluePlayerRef == nil then
		LogoBluePlayerRef, LogoRedPlayerRef, LogoDeadBlueRef, LogoDeadRedRef, LogoObjectiveDefendRef, LogoObjectiveAttackRef, LogoObjectiveSmallRef, LogoArrowBlueRef, LogoArrowRedRef, LogoArrowObjectiveRef, FontMediaIndexIntelRef = _EngineFuncs[357](HUD_MANAGER, "GetIntelRefs")
		local focaleLeft = _FFILocalFuncs[255](0)
		local focaleAverage = Vector4(focaleLeft.x, focaleLeft.y, -focaleLeft.x, focaleLeft.w)
		ProjectionMat = _FFILocalFuncs[196](focaleAverage, 1, 3000000)
		InverseProjectionMat = _FFILocalFuncs[158](ProjectionMat)
	end
end

function DrawOutOfViewIntel(position3D, arrowLogo, internalLogo)
	local headMat = _EngineFuncs[352](CAMERALUA, 1)

	if headMat == nil then
		return
	end

	local viewMat = _FFILocalFuncs[159](headMat)
	position3D.w = 1
	local posHeadSpace = viewMat * position3D
	local isInFront = posHeadSpace.z < 0

	if not isInFront then
		local sight = -headMat.K
		local planeNormal = sight
		planeNormal.z = 0

		planeNormal:Normalize()

		local distancePointToPlane = DistancePointToPlane(planeNormal, headMat.T, position3D)
		position3D = position3D + 2 * distancePointToPlane * planeNormal
		posHeadSpace = viewMat * position3D
	end

	local posClipSpaceAverage = _FFILocalFuncs[211](ProjectionMat * posHeadSpace, Vector4(1, -1, -1, -1))
	local posNormalizedSpaceAverage = posClipSpaceAverage * 1 / posClipSpaceAverage.w
	local posNormalizedSpaceAverageVec2 = Vector2(posNormalizedSpaceAverage.x, posNormalizedSpaceAverage.y + 0.15)
	local isWithinViewRadius = posNormalizedSpaceAverageVec2:Norm() < 0.58
	local isVisible = isInFront and isWithinViewRadius
	local result = false

	if not isVisible then
		result = true
		local intelPositionExternal = ProjectIntelFromScreenToHead(posNormalizedSpaceAverageVec2, 0.58, posNormalizedSpaceAverage.z, InverseProjectionMat)
		intelPositionExternal = headMat * intelPositionExternal
		local intelPositionInternal = ProjectIntelFromScreenToHead(posNormalizedSpaceAverageVec2, 0.53, posNormalizedSpaceAverage.z, InverseProjectionMat)
		intelPositionInternal = headMat * intelPositionInternal
		local intelOrientation = intelPositionInternal - intelPositionExternal
		intelOrientation.w = 1

		Draw2DSprite(intelPositionExternal, arrowLogo, Vector4(1, 1, 1, 1), false, intelOrientation)

		if internalLogo ~= nil then
			Draw2DSprite(intelPositionInternal, internalLogo, Vector4(1, 1, 1, 1), false)
		end
	end

	return result
end

function ProjectIntelFromScreenToHead(normalizedSpacePosition, normalizedSpaceRadius, projectionDepth, inverseProjMat)
	normalizedSpacePosition = normalizedSpacePosition:Normalize() * normalizedSpaceRadius
	local position = Vector4(normalizedSpacePosition.x, normalizedSpacePosition.y - 0.15, 0.99, 1)
	position = inverseProjMat * position
	position = position * 1 / position.w
	position.z = -position.z
	position.y = -position.y

	return position
end

function DistancePointToPlane(planeNormal, planePoint, point)
	local a = planeNormal.x
	local b = planeNormal.y
	local c = planeNormal.z
	local d = -a * planePoint.x - b * planePoint.y - c * planePoint.z
	local distance = math.abs(a * point.x + b * point.y + c * point.z + d) / math.sqrt(a * a + b * b + c * c)

	return distance
end

function DrawIntelAlly(position3D, allyName, outOfView)
	InitIntelRefs()

	local renderedOutOfView = false

	if outOfView then
		renderedOutOfView = DrawOutOfViewIntel(position3D, LogoArrowBlueRef, nil)
	end

	if not renderedOutOfView then
		Draw2DSprite(position3D, LogoBluePlayerRef, Vector4(1, 1, 1, 1), false)
		Draw2DText(position3D, allyName, Vector4(0.1, 0.6, 0.8, 1), false, Vector4(0, 30, 0, 0), FontMediaIndexIntelRef)
	end
end

function DrawIntelEnemy(position3D, enemyName, outOfView)
	InitIntelRefs()

	local renderedOutOfView = false

	if outOfView then
		renderedOutOfView = DrawOutOfViewIntel(position3D, LogoArrowRedRef, nil)
	end

	if not renderedOutOfView then
		Draw2DSprite(position3D, LogoRedPlayerRef, Vector4(1, 1, 1, 1), true)
		Draw2DText(position3D, enemyName, Vector4(0.98, 0.1, 0.05, 1), true, Vector4(0, 30, 0, 0), FontMediaIndexIntelRef)
	end
end

function DrawIntelDeadAlly(position3D, allyName, outOfView)
	InitIntelRefs()

	local renderedOutOfView = false

	if outOfView then
		renderedOutOfView = DrawOutOfViewIntel(position3D, LogoArrowBlueRef, LogoDeadBlueRef)
	end

	if not renderedOutOfView then
		Draw2DSprite(position3D, LogoDeadBlueRef, Vector4(1, 1, 1, 1), false)
		Draw2DText(position3D, allyName, Vector4(0.1, 0.6, 0.8, 1), false, Vector4(0, 30, 0, 0), FontMediaIndexIntelRef)
	end
end

function DrawIntelDeadEnemy(position3D, enemyName, outOfView)
	InitIntelRefs()

	local renderedOutOfView = false

	if outOfView then
		renderedOutOfView = DrawOutOfViewIntel(position3D, LogoArrowRedRef, LogoDeadRedRef)
	end

	if not renderedOutOfView then
		Draw2DSprite(position3D, LogoDeadRedRef, Vector4(1, 1, 1, 1), true)
		Draw2DText(position3D, enemyName, Vector4(0.98, 0.1, 0.05, 1), true, Vector4(0, 30, 0, 0), FontMediaIndexIntelRef)
	end
end

function DrawIntelObjective(position3D, outOfView, objectiveType)
	InitIntelRefs()

	local headMat = _EngineFuncs[352](CAMERALUA, 1)

	if headMat == nil then
		return
	end

	local objectiveLogo, objectiveText = nil

	if objectiveType == 0 then
		objectiveLogo = LogoObjectiveDefendRef
		objectiveText = "DEFEND"
	elseif objectiveType == 1 then
		objectiveLogo = LogoObjectiveAttackRef
		objectiveText = "ATTACK"
	else
		_EngineFuncs[349]("INVALID OBJECTIVE TYPE FOR INTEL : should be either OBJECTIVE_TYPE_DEFEND or OBJECTIVE_TYPE_ATTACK -  returning")

		return
	end

	local renderedOutOfView = false

	if outOfView then
		renderedOutOfView = DrawOutOfViewIntel(position3D, LogoArrowObjectiveRef, LogoObjectiveSmallRef)
	end

	if not renderedOutOfView then
		Draw2DSprite(position3D, objectiveLogo, Vector4(1, 1, 1, 1), false)
		Draw2DText(position3D, objectiveText, Vector4(0.98, 0.5, 0, 1), false, Vector4(0, -30, 0, 0), FontMediaIndexIntelRef)
	end
end

local HUDScreenScene = nil

function PreloadHUD()
	if HUDScreenScene == nil then
		HUDScreenScene = MEDIA_Preload("./DATA/Assets/UI/HUD/HUD_GAUGE_ASSETS.fbx[" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC")

		_CScript.S04430930300979720401074802349857(HUDScreenScene)
	end
end

local Mode = 0

function InitAI(object)
	this = object

	AddInput("Goals", AddGoal, "reference")
	_EngineFuncs[377](100, "UpdateAI")
end

function UpdateAI()
	local cameraProxy = _EngineFuncs[352](CAMERALUA, 0)
	local cameraMat = cameraProxy.CameraMat
	local dist = (cameraMat.T - this.Matrix.T):Norm()
	local lastMode = Mode

	if dist < 3000 then
		Mode = 1
	elseif dist > 3500 then
		Mode = 0
	end

	if lastMode ~= Mode then
		if Mode == 1 then
			-- Nothing
		elseif Mode == 0 then
			-- Nothing
		end
	end
end

function AddGoal(lua)
	return
end
