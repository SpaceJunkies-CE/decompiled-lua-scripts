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

RENDERDEBUG = _CScript.S04260337395015127791801002349857(".\\LUA\\RENDER_DEBUG.LUA")
LastFrame = 0
NbCall = 0

function GetUniqueHash()
	return 0
end

local function InitDebugShape(shape, color, delay, otherParams)
	delay = delay or 0
	delay = delay + ((PERSISTANCE_TIME or -1) + 1) * 16
	local DebugShape = {
		UnicID = GetUniqueHash(),
		delay = delay or 0,
		type = shape,
		color = color
	}

	for k, v in pairs(otherParams or {}) do
		DebugShape[k] = v
	end

	return DebugShape
end

function RenderDebugSphere(position, radius, color, delay, otherParams)
	local DebugShape = InitDebugShape(1, color, delay, otherParams)
	DebugShape.mat = Matrix()
	DebugShape.mat.I = DebugShape.mat.I * radius
	DebugShape.mat.J = DebugShape.mat.J * radius
	DebugShape.mat.K = DebugShape.mat.K * radius
	DebugShape.mat.T = position:Clone()
	DebugShape.mat.T.w = 1

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
end

function RenderDebugSphereM(matrix, color, delay, otherParams)
	local DebugShape = InitDebugShape(1, color, delay, otherParams)
	DebugShape.mat = matrix

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
end

function RenderDebugText(position, text, size, color, delay, otherParams)
	local DebugShape = InitDebugShape(2, color, delay, otherParams)
	DebugShape.mat = Matrix()
	position.w = 1
	DebugShape.mat.T = position
	DebugShape.text = text
	DebugShape.size = size

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
end

function RenderDebugText2D(position, text, size, color, delay, otherParams)
	local DebugShape = InitDebugShape(8, color, delay, otherParams)
	DebugShape.mat = Matrix()
	position.w = 1
	DebugShape.mat.T = position
	DebugShape.text = text
	DebugShape.size = size

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
end

function RenderDebugVector(position, sight, color, delay, otherParams)
	local DebugShape = InitDebugShape(3, color, delay, otherParams)
	position.w = 1
	sight.w = 0

	if sight:Norm() > 0.01 then
		DebugShape.position = position
		DebugShape.sight = sight

		_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
	end
end

function RenderDebugVectorInScreenSpace(vector, screenX, screenY, title, color, delay, otherParams)
	local camMatrix = _EngineFuncs[352](WORLDIA, 10)

	if camMatrix ~= nil then
		screenX = screenX or 0
		screenY = screenY or 0
		color = color or Vector4(1, 0, 0, 1)
		local maxScreenSize = 175
		local drawPos = camMatrix.T + camMatrix.I * screenX * maxScreenSize + camMatrix.J * screenY * maxScreenSize + camMatrix.K * -300

		RenderDebugVector(drawPos, vector, color, delay, otherParams)

		if title ~= nil then
			local zTest = false
			local offset = Vector4()
			drawPos.w = 0.75
			color = color or Vector4(1, 0, 0, 1)

			Draw2DText(drawPos, title, color, zTest, offset)
		end
	end
end

function RenderDebugMatrix(mat, delay, otherParams)
	local DebugShape = InitDebugShape(4, nil, delay, otherParams)
	DebugShape.mat = mat

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
end

function RenderDebugMatrixInScreenSpace(matrix, screenX, screenY, title, delay, otherParams)
	local camMatrix = _EngineFuncs[352](WORLDIA, 10)

	if camMatrix ~= nil then
		screenX = screenX or 0
		screenY = screenY or 0
		local maxScreenSize = 175
		local drawMat = matrix:Clone()
		drawMat.T = camMatrix.T + camMatrix.I * screenX * maxScreenSize + camMatrix.J * screenY * maxScreenSize + camMatrix.K * -300

		RenderDebugMatrix(drawMat, delay, otherParams)

		if title ~= nil then
			local zTest = false
			local offset = Vector4()
			drawMat.T.w = 0.75

			Draw2DText(drawMat.T, title, Vector4(1, 0, 0, 1), zTest, offset)
		end
	end
end

function RenderDebugSpline(mat1, mat2, nbseg, color, delay, otherParams)
	local DebugShape = InitDebugShape(11, color, delay, otherParams)
	DebugShape.mat1 = mat1
	DebugShape.mat2 = mat2
	DebugShape.nbseg = nbseg

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
end

function RenderDebugEditMatrix(mat, callBack, pickID, delay, otherParams)
	local DebugShape = InitDebugShape(6, nil, delay, otherParams)
	DebugShape.mat = mat
	DebugShape.mediaIndex = _CScript.S03770792633994897650922102349857039842514()
	DebugShape.callBack = callBack
	DebugShape.pickID = bit.bor(bit.band(pickID or math.random(1000, 10000) * 16, 16777215), 16777216, 33554432)

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)

	return DebugShape.pickID
end

function RenderDebugBox(mat, color, delay, otherParams)
	local DebugShape = InitDebugShape(5, color, delay, otherParams)
	DebugShape.mat = mat

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
end

function RenderDebugCylinder(mat, color, delay, otherParams)
	local DebugShape = InitDebugShape(9, color, delay, otherParams)
	local m2 = Matrix()

	_FFILocalFuncs[153](m2, "I", 1.57079635)

	DebugShape.mat = _FFILocalFuncs[157](m2, mat) * 2.54
	DebugShape.mat.K = DebugShape.mat.K * 2
	DebugShape.mat.T = DebugShape.mat.T + DebugShape.mat.K * -0.5 / 2.54
	DebugShape.mat.T.w = 1

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
end

function RenderDebugCone(mat, color, delay, otherParams)
	local DebugShape = InitDebugShape(12, color, delay, otherParams)
	mat = mat * 0.01
	mat.I = mat.I * 2
	mat.K = mat.K * 2
	local swap = mat.K:Clone()
	mat.K = -mat.J:Clone()
	mat.J = swap
	DebugShape.mat = mat

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
end

function RenderDebugCapsule(position, banking, radius, color, delay, otherParams)
	local DebugShape = InitDebugShape(7, color, delay, otherParams)
	local mat = Matrix() * radius * 0.01
	mat = mat * _FFILocalFuncs[152](_FFILocalFuncs[140](banking, mat.I))
	local mat2 = mat:Clone()
	mat.T = position + banking
	mat2.T = position - banking
	mat.T.w = 1
	mat2.T.w = 1
	DebugShape.mat = mat
	DebugShape.mat2 = mat2

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
end

function RenderDebugGraph(position, axis, values, color, delay, otherParams)
	local DebugShape = InitDebugShape(10, color, delay, otherParams)
	DebugShape.position = position
	DebugShape.axis = axis
	DebugShape.values = values

	_EngineFuncs[359](RENDERDEBUG, "AddShape", DebugShape)
end

local function haltonSeq(index, base)
	local f = 1
	local r = 0

	while index > 0 do
		f = f / base
		r = r + f * (index % base)
		index = index / base
	end

	return r
end

function RenderDebugHierarchy(scene, width, delay, otherParams)
	local nodeGroup = {}
	local nodeGroupNum = 1

	for i = 0, _CScript.S08081604352425379654006602349857039842514(this.SceneMediaIndex) - 1 do
		local father = _EngineFuncs[287](this.SceneMediaIndex, i)

		if father == -1 then
			nodeGroup[i] = nodeGroupNum
			nodeGroupNum = nodeGroupNum + 1
		else
			local curPos = _EngineFuncs[285](this.SceneMediaIndex, i).T
			local fatherPos = _EngineFuncs[285](this.SceneMediaIndex, father).T
			local groupIndex = nodeGroup[father]

			if _CScript.S081510929994820312154459023498570398425146325(this.SceneMediaIndex, i) then
				groupIndex = nodeGroupNum
				nodeGroupNum = nodeGroupNum + 1
			end

			nodeGroup[i] = groupIndex
			local color = _FFILocalFuncs[116](Vector4(haltonSeq(groupIndex, 3), 1, 0.5, 1))
			otherParams.width = width

			RenderDebugVector(curPos, fatherPos - curPos, color, delay, otherParams)
		end
	end
end

function Breakpoint()
	mi, fi, li, _ = _EngineFuncs[365](1)

	_FFILocalFuncs[238](fi, li)

	local WorldUpdate = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_UPDATE.LUA")

	if WorldUpdate ~= -1 then
		_EngineFuncs[356](WorldUpdate, "Pause")
	end
end

function Pause()
	local WorldUpdate = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_UPDATE.LUA")

	if WorldUpdate ~= -1 then
		_EngineFuncs[356](WorldUpdate, "Pause")
	end
end

function RenderDebugSphere(position, radius, color, delay, otherParams)
	return
end

function RenderDebugText(position, text, size, color, delay, otherParams)
	return
end

function RenderDebugText2D(position, text, size, color, delay, otherParams)
	return
end

function RenderDebugVector(position, sight, color, delay, otherParams)
	return
end

function RenderDebugVectorInScreenSpace(vector, screenX, screenY, title, color, delay, otherParams)
	return
end

function RenderDebugMatrix(mat, delay, otherParams)
	return
end

function RenderDebugMatrixInScreenSpace(matrix, screenX, screenY, title, delay, otherParams)
	return
end

function RenderDebugSpline(mat1, mat2, nbseg, color, delay, otherParams)
	return
end

function RenderDebugEditMatrix(mat, callBack, pickID, delay, otherParams)
	return
end

function RenderDebugBox(mat, color, delay, otherParams)
	return
end

function RenderDebugCylinder(mat, color, delay, otherParams)
	return
end

function RenderDebugCone(mat, color, delay, otherParams)
	return
end

function RenderDebugCapsule(position, banking, radius, color, delay, otherParams)
	return
end

function RenderDebugGraph(position, axis, values, color, delay, otherParams)
	return
end
