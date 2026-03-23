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
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")

Camera = _CScript.S04260337395015127791801002349857(".\\LUA\\OBJECTS\\CAMERA.LUA")
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")

function PreloadAI(object)
	this = object
	GraphicInstanceModel = MEDIA_Preload(this.CloudFBX .. "[" .. this.LUAMediaIndex .. "]UNIC")
end

function DoTakeMultipleDamageOnExplosion()
	return true
end

function InitAI(object)
	this = object

	_CScript.S081711314575663194671414023498570(GraphicInstanceModel)
	math.randomseed(this.RandomSeed)

	local identity = Matrix()
	local keepModel = {}

	for _, spawnSettings in ipairs(this.CloudFBX_Spawn) do
		table.insert(keepModel, _EngineFuncs[272](GraphicInstanceModel, spawnSettings.Name))
		table.insert(keepModel, _EngineFuncs[272](GraphicInstanceModel, spawnSettings.MotionMeshName))
	end

	_FFILocalFuncs[212](GraphicInstanceModel, keepModel)

	keepModel = {}

	for _, spawnSettings in ipairs(this.CloudFBX_Spawn) do
		local firstInstanciateIndex = _CScript.S08081604352425379654006602349857039842514(GraphicInstanceModel)
		local visualObject = _EngineFuncs[272](GraphicInstanceModel, spawnSettings.Name)
		local collisionObject = _EngineFuncs[272](GraphicInstanceModel, spawnSettings.MotionMeshName)
		local collisionBV = _FFILocalFuncs[98](GraphicInstanceModel, collisionObject)
		local bvSize = _FFILocalFuncs[119](collisionBV)
		local instancesCount = spawnSettings.Count

		table.insert(keepModel, visualObject)
		table.insert(keepModel, collisionObject)
		_EngineFuncs[393](GraphicInstanceModel, visualObject, instancesCount)

		MotionIDs = {}

		for i = 0, instancesCount - 1 do
			local rotationQuat = Vector4(1 - 2 * math.random(), 1 - 2 * math.random(), 1 - 2 * math.random(), 1 - 2 * math.random())
			rotationQuat = _FFILocalFuncs[129](rotationQuat)
			local posOffset = Vector4(1 - 2 * math.random(), 1 - 2 * math.random(), 1 - 2 * math.random(), 0):Normalize()
			posOffset = posOffset * math.random() * 0.5
			local scaleRatio = _CScript.S026414473385570074520150023498(spawnSettings.ScaleMin, spawnSettings.ScaleMax, math.random())
			local objectMat = _FFILocalFuncs[152](rotationQuat) * scaleRatio
			objectMat.T = this.Matrix.T + this.Matrix.I * posOffset.x + this.Matrix.J * posOffset.y + this.Matrix.K * posOffset.z
			objectMat.T.w = 1

			_CScript.S08550122798525662615856702349857039842514(GraphicInstanceModel, firstInstanciateIndex + i, objectMat)

			local MotionID = _FFILocalFuncs[67](objectMat)

			table.insert(MotionIDs, MotionID)

			if string.find(spawnSettings.MotionMeshName, "CUBE_") == 1 then
				shapeID = _CScript.S04680681243568705433678902349857039842(MotionID, bvSize * scaleRatio, identity)
			elseif string.find(spawnSettings.MotionMeshName, "SPHERE_") == 1 then
				shapeID = _CScript.S04720447749117842833523902349857039842514(MotionID, bvSize.x * scaleRatio, identity)
			elseif string.find(spawnSettings.MotionMeshName, "CAPSULE_") == 1 then
				local bvlocal = Matrix()
				local biggestAxis = math.max(bvSize.x, bvSize.y, bvSize.z)
				local radius = nil

				if biggestAxis == bvSize.x then
					radius = bvSize.y

					_FFILocalFuncs[153](bvlocal, "Z", 0.5 * math.pi)
				elseif biggestAxis == bvSize.y then
					radius = bvSize.x
				else
					radius = bvSize.x

					_FFILocalFuncs[153](bvlocal, "Z", 0.5 * math.pi)
				end

				shapeID = _CScript.S046900992619512375084926023498570398425146(MotionID, (biggestAxis - radius) * scaleRatio, radius * scaleRatio, bvlocal)
			end

			_EngineFuncs[193](MotionID, 3000)
			_CScript.S0606162006387041409085600234985703(MotionID, spawnSettings.Name .. "_" .. i)
			_CScript.S0600028349704561422736850234985703984251463(MotionID, 0.1)
			_CScript.S05810580630501412041485802349857039842514632(MotionID, 0.1)
			_CScript.S062805696941143077609639023498570398425146325(shapeID, true)
			_CScript.S059506694240800257508524023498570398425(MotionID, true)
			_CScript.S06100168556463127162657602349857039842514(MotionID, 1)
			_CScript.S057101816236185959385433023498570398425146(MotionID, GraphicInstanceModel, firstInstanciateIndex + i)
		end

		OnLuaEnd(function ()
			for _, motionID in ipairs(MotionIDs) do
				_CScript.S0519022455702650213672750234985703984(motionID)
			end
		end)
	end

	_CScript.S079117637734994658582474023498570398425146(GraphicInstanceModel)
	_CScript.S079415460045239319249421023498570398425146(GraphicInstanceModel, true)
	_CScript.S08710642542019202394632002349857039(GraphicInstanceModel)

	for _, model in ipairs(keepModel) do
		_FFILocalFuncs[103](GraphicInstanceModel, model, true)
	end

	_EngineFuncs[286](GraphicInstanceModel, Matrix())
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](160, "UpdateEditor")
end

function UpdateAI()
	AddFBXToScene(GraphicInstanceModel)
end

function UpdateEditor()
	AddFBXToScene(GraphicInstanceModel)
end

function AddImpulse(impulse, hitpoint, body)
	_CScript.S04781077799248861478060102349857039842514632527848199495731215465(body, impulse * 10, hitpoint)
end

function GetObjectIdLikedTo(motionID)
	return _CScript.S055112787257250859982578023498570398425146(motionID)
end
