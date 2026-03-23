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
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")

GraphicLists = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")

local CurrentFrame = 0
local CurrentStackNum = 1
local Rope_Stack = {}
local BoneIndexMapping = {}
local VisualRopeSubObject = nil

function PreloadAI()
	for i = 1, 32 do
		Rope_Stack[i] = MEDIA_Preload(".\\DATA\\EngineData\\RopeTest2" .. ".FBX[ARC" .. i .. "]UNIC")
	end

	return MediasToPreload
end

function InitAI()
	for i = 1, 32 do
		local fbx = Rope_Stack[i]

		_CScript.S0863045077501208287361270234985703984251(fbx, 2, Vector4(0, 0, 0, 1))
		_CScript.S085716635018470844396306023498570398(fbx, 0.1)
		_CScript.S079415460045239319249421023498570398425146(fbx, true)
		_CScript.S079117637734994658582474023498570398425146(fbx)
	end

	local objectCount = _CScript.S08081604352425379654006602349857039842514(Rope_Stack[1])

	for i = 1, objectCount - 1 do
		local objectName = _EngineFuncs[271](Rope_Stack[1], i)
		local boneIndex = string.gsub(objectName, "Point", "")

		if tonumber(boneIndex) ~= nil then
			BoneIndexMapping[tonumber(boneIndex)] = i
		else
			VisualRopeSubObject = i
		end
	end
end

local function CheckFrameChange()
	local currentFrame = _CScript.S09170199977691478543139802349857039842()

	if currentFrame ~= CurrentFrame then
		CurrentStackNum = 1
		CurrentFrame = currentFrame
	end
end

function DisplayArc(p0, p1, m0, m1, color, r, illum)
	local plotted = _EngineFuncs[299](p0, p1, m0, m1)

	if plotted ~= nil then
		CheckFrameChange()

		local ropeFbx = Rope_Stack[CurrentStackNum]
		CurrentStackNum = CurrentStackNum % #Rope_Stack + 1

		_FFILocalFuncs[103](ropeFbx, VisualRopeSubObject, false)

		local previousBoneMat = plotted[1]
		previousBoneMat.T.w = 1
		local segmentLength = nil

		for ctrlIndex = 2, #plotted do
			local boneMat = plotted[ctrlIndex]
			boneMat.T.w = 1
			local boneSubObject = BoneIndexMapping[ctrlIndex - 1]
			segmentLength = (boneMat.T - previousBoneMat.T):Norm()

			_CScript.S08550122798525662615856702349857039842514(ropeFbx, boneSubObject, _FFILocalFuncs[118](previousBoneMat, Vector4(r, r, 0.5 * segmentLength, 0)))

			previousBoneMat = boneMat
		end

		_CScript.S08550122798525662615856702349857039842514(ropeFbx, BoneIndexMapping[#plotted], _FFILocalFuncs[118](previousBoneMat, Vector4(r, r, 0.5 * segmentLength, 0)))

		for hidenIndex = #plotted + 1, #BoneIndexMapping do
			_CScript.S08550122798525662615856702349857039842514(ropeFbx, BoneIndexMapping[hidenIndex], _FFILocalFuncs[118](previousBoneMat, Vector4(1e-06, 1e-06, 1e-05, 0)))
		end

		_EngineFuncs[286](ropeFbx, plotted[1])
		_CScript.S0863045077501208287361270234985703984251(ropeFbx, 0, _FFILocalFuncs[203]() - color)

		if illum then
			_CScript.S0863045077501208287361270234985703984251(ropeFbx, 3, Vector4(0, 0, 0, illum))
		end

		_EngineFuncs[359](GraphicLists, "AddFBXToScene", ropeFbx)
	end
end

function DisplayArcMat(mat0, mat1, color, r, illum, ratio, colorIn)
	CheckFrameChange()

	local ropeFbx = Rope_Stack[CurrentStackNum]
	CurrentStackNum = CurrentStackNum % #Rope_Stack + 1
	local lastMatrix = _EngineFuncs[297](ropeFbx, BoneIndexMapping, r, mat0, mat1, ratio)

	if lastMatrix ~= nil then
		_FFILocalFuncs[103](ropeFbx, VisualRopeSubObject, false)
		_CScript.S0863045077501208287361270234985703984251(ropeFbx, 4, color)
		_CScript.S0863045077501208287361270234985703984251(ropeFbx, 1, colorIn or Vector4())

		if illum then
			_CScript.S0863045077501208287361270234985703984251(ropeFbx, 3, Vector4(0, 0, 0, illum))
		end

		AddFBXToScene(ropeFbx)
	end

	return lastMatrix
end
