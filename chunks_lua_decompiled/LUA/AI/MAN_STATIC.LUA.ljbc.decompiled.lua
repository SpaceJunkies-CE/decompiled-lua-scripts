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

dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

local motionList = {}
local objectList = {}
local IsGrappinableList = {}

function InitAI()
	this = {
		NetName = "MAN_STATIC"
	}
end

function GetObjectIdLikedTo(motionId)
	return objectList[motionId]
end

function CreateMesh(object, motionName)
	object.MotionStaticMeshObj = _EngineFuncs[272](object.SceneMediaIndex, motionName)

	if object.MotionStaticMeshObj == nil then
		_EngineFuncs[351](string.format("[LD/Graph] Invalid static mesh \"%s\" in fbx \"%s\"", motionName, _EngineFuncs[295](object.SceneMediaIndex)))

		return
	end

	if object.MotionStaticMeshObj >= 0 then
		object.MotionStaticID = _EngineFuncs[200](object.SceneMediaIndex, object.MotionStaticMeshObj)

		if type(object.Restitution) == "string" then
			_EngineFuncs[346](object.TemplateName .. ": Restitution is a number don't need quote")
			_CScript.S06100168556463127162657602349857039842514(object.MotionStaticID, tonumber(object.Restitution))
		else
			_CScript.S06100168556463127162657602349857039842514(object.MotionStaticID, object.Restitution)
		end

		if _CScript.S0570065284999050885572730234985703(object.MotionStaticID) then
			table.insert(motionList[object.SceneId], object.MotionStaticID)

			objectList[object.MotionStaticID] = object.Object
			IsGrappinableList[object.MotionStaticID] = object.IsGrapplingable

			_CScript.S0606162006387041409085600234985703(object.MotionStaticID, object.NetName)
			_FFILocalFuncs[75](object.MotionStaticID, 64)
			_CScript.S057101816236185959385433023498570398425146(object.MotionStaticID, object.SceneMediaIndex, object.MotionStaticMeshObj)

			if object.NoCollision then
				_EngineFuncs[212](object.MotionStaticID, false)
			end
		end
	end
end

function CreateObject(object)
	motionList[object.SceneId] = {}
	object.Restitution = object.Restitution or 0.8

	if object.AllObj then
		for i = 1, _CScript.S08081604352425379654006602349857039842514(object.SceneMediaIndex) - 1 do
			local motionid = _EngineFuncs[200](object.SceneMediaIndex, i)

			if motionid > 0 then
				_CScript.S06100168556463127162657602349857039842514(motionid, 0.9)
				table.insert(motionList[object.SceneId], motionid)

				objectList[motionid] = object.Object
				IsGrappinableList[motionid] = object.IsGrapplingable

				_CScript.S0606162006387041409085600234985703(motionid, object.NetName)
				_FFILocalFuncs[75](motionid, 64)

				if object.NoCollision then
					_EngineFuncs[212](motionid, false)
				end
			end
		end
	else
		if not object.MotionStaticMeshName then
			object.MotionStaticMeshName = {}

			for i = 0, _CScript.S08081604352425379654006602349857039842514(object.SceneMediaIndex) - 1 do
				local objName = _EngineFuncs[271](object.SceneMediaIndex, i)

				if string.find(objName, "_COL") then
					table.insert(object.MotionStaticMeshName, objName)
				end
			end
		end

		if type(object.MotionStaticMeshName) == "string" then
			CreateMesh(object, object.MotionStaticMeshName)
		elseif type(object.MotionStaticMeshName) == "table" then
			for i, meshname in ipairs(object.MotionStaticMeshName) do
				CreateMesh(object, meshname)
			end
		end
	end

	if object.UseChecker and object.SceneMediaIndex then
		_CScript.S08620667089072943714790102349857039842514632527(object.SceneMediaIndex, -1, Shader_Opaque_Checker, Shader_Opaque[1])
	end

	if object.DiffuseColor and object.SceneMediaIndex then
		for k = 1, _CScript.S08081604352425379654006602349857039842514(object.SceneMediaIndex) do
			_FFILocalFuncs[213](object.SceneMediaIndex, k - 1, 4, object.DiffuseColor)
		end
	end

	_FFILocalFuncs[84](object.SceneMediaIndex, 8)
end

function DeleteObject(sceneId)
	if motionList[sceneId] ~= nil then
		for _, motionId in ipairs(motionList[sceneId]) do
			_CScript.S0519022455702650213672750234985703984(motionId)

			objectList[motionId] = nil
			IsGrappinableList[motionId] = nil
		end

		motionList[sceneId] = nil
	end
end

function IsGrapplingable(motionid)
	return IsGrappinableList[motionid]
end
