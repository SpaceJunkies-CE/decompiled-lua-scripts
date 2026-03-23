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

function InitAI(object)
	this = object
	MyMat = _EngineFuncs[285](this.EditorMediaIndex, 0)
	Length = 0

	AddInput("Next", OnNext, "reference")
	AddOutput("Me", "reference")
end

function OnNext(lua)
	if lua == _CScript.S03770792633994897650922102349857039842514() then
		return
	end

	Next = lua
	NextMediaIndex = _EngineFuncs[357](Next, "this", "EditorMediaIndex")
	local newLength = 0
	NextMat = _EngineFuncs[285](NextMediaIndex, 0) * 1 / this.ScaleFactor
	MyMat = _EngineFuncs[285](this.EditorMediaIndex, 0) * 1 / this.ScaleFactor
	local factor = (NextMat.T - MyMat.T):Norm() / 3
	MyMat = MyMat * factor
	NextMat = NextMat * factor
	local NbStep = 50
	local lastPos = MyMat.T
	local newPos = nil

	for i = 1, NbStep do
		newPos = _FFILocalFuncs[142](MyMat, NextMat, 1 / NbStep * i)
		newLength = newLength + (newPos - lastPos):Norm()
		lastPos = newPos
	end

	Length = newLength
end

function Display()
	if Next then
		local nextMat = _EngineFuncs[285](NextMediaIndex, 0) * 1 / this.ScaleFactor
		local myMat = _EngineFuncs[285](this.EditorMediaIndex, 0) * 1 / this.ScaleFactor
		local factor = (NextMat.T - MyMat.T):Norm() / 3

		RenderDebugSpline(myMat * factor, nextMat * factor, 20, Vector4(1, 1, 1, 1))
		_EngineFuncs[357](Next, "Display")
	end
end

function GetSplineNextInfos()
	return Next, NextMat, Length
end

function GetSplinePos(length)
	local curMat = MyMat
	local curNext = Next
	local curNextMat = NextMat
	local curLength = Length

	while curNextMat do
		if length < 0 then
			return curMat.T
		elseif length <= curLength then
			return _FFILocalFuncs[142](curMat, curNextMat, length / curLength), false
		else
			length = length - curLength
			curMat = curNextMat
			curNext, curNextMat, curLength = _EngineFuncs[357](curNext, "GetSplineNextInfos")
		end
	end

	return _EngineFuncs[285](this.EditorMediaIndex, 0).T, true
end

function GetSplinePos2(length)
	if Next then
		if length <= Length then
			if length < 0 then
				return _EngineFuncs[285](this.EditorMediaIndex, 0).T, true
			else
				return _FFILocalFuncs[142](MyMat, NextMat, length / Length), false
			end
		else
			return _EngineFuncs[357](Next, "GetSplinePos", length - Length)
		end
	else
		return _EngineFuncs[285](this.EditorMediaIndex, 0).T, true
	end
end

function GetSplineMat(length)
	if Next then
		if length <= Length then
			if length < 0 then
				return _EngineFuncs[285](this.EditorMediaIndex, 0), true
			else
				return _FFILocalFuncs[141](MyMat, NextMat, length / Length), false
			end
		else
			return _EngineFuncs[357](Next, "GetSplineMat", length - Length)
		end
	else
		return _EngineFuncs[285](this.EditorMediaIndex, 0), true
	end
end

function GetSplinePosListInternal(size, from)
	local list = {}
	from = from or 0

	while from <= Length do
		table.insert(list, _FFILocalFuncs[142](MyMat, NextMat, from / Length))

		from = from + size
	end

	if not Next and from < size * 0.5 then
		table.insert(list, MyMat.T)
	end

	return list, Next, from - Length
end

function GetSplinePosList(size, from)
	local list, _next, from = GetSplinePosListInternal(size, from)
	local otherList = nil

	while _next do
		otherList, _next, from = _EngineFuncs[357](_next, "GetSplinePosListInternal", size, from)

		for i, pos in ipairs(otherList) do
			table.insert(list, pos)
		end
	end

	return list
end

function GetSplineMaxLength(length)
	length = length or 0
	length = length + Length

	if Next then
		return _EngineFuncs[357](Next, "GetSplineMaxLength", length)
	else
		return length
	end
end

function DrawEditor()
	local thisMat = _EngineFuncs[285](this.EditorMediaIndex, 0)

	RenderDebugVector(thisMat.T, thisMat.J * 1000, Vector4(0, 1, 0, 1))

	if Next then
		local nextMat = _EngineFuncs[285](NextMediaIndex, 0)
		local camMat = _EngineFuncs[352](this.World, 10)
		local dist = (camMat.T - (nextMat.T + thisMat.T) * 0.5):Norm() * 0.01
		local dist2 = math.max(math.min((dist - 15) / 105, 1), 0)
		local factor = (NextMat.T - MyMat.T):Norm() / 3

		RenderDebugSpline(thisMat * 1 / this.ScaleFactor * factor, nextMat * 1 / this.ScaleFactor * factor, math.floor(_CScript.S026414473385570074520150023498(20, 3, dist2)), Vector4(1, 1, 1, 1))
	end
end
