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

dofile(".\\LUA\\TOOLS.LUA")

local function StringIsIdentifier(String)
	return string.match(String, "[%a_][%w_]*") == String
end

local function Vector3ToString(Vec)
	return string.format("Vector4(%s,%s,%s)", Vec.x, Vec.y, Vec.z)
end

local function Vector4ToString(Vec)
	if Vec.w == 0 then
		return Vector3ToString(Vec)
	else
		return string.format("Vector4(%s,%s,%s,%s)", Vec.x, Vec.y, Vec.z, Vec.w)
	end
end

local function MatrixToString(Mat)
	local orthogonality = (Mat.I^Mat.J):Normalize(true) * Mat.K:Normalize(true)

	if orthogonality > 0.9999 then
		local output = ")"
		local scale = _FFILocalFuncs[119](Mat)

		if math.abs(scale.x - 1) > 0.0001 or math.abs(scale.y - 1) > 0.0001 or math.abs(scale.z - 1) > 0.0001 then
			output = "," .. Vector3ToString(scale) .. output
		end

		local rotation = _FFILocalFuncs[136](Mat)
		output = "," .. Vector3ToString(_FFILocalFuncs[130](rotation)) .. output
		output = "MATRIX_FromTRS(" .. Vector3ToString(Mat.T) .. output

		return output
	else
		return string.format("Matrix(%s,%s,%s,%s)", Vector4ToString(Mat.I), Vector4ToString(Mat.J), Vector4ToString(Mat.K), Vector4ToString(Mat.T))
	end
end

function WriteTableNoRecursiveFile(file, Var, ParsedTable, depth)
	depth = depth or 0

	if ParsedTable == nil then
		ParsedTable = {}
	end

	if type(Var) == "table" then
		if not ParsedTable[Var] then
			ParsedTable[Var] = true

			_EngineFuncs[261](file, "\n" .. string.rep("\t", depth) .. "{")

			local childDepth = depth + 1
			local maxIndex = 0

			for index, value in ipairs(Var) do
				maxIndex = index

				if type(value) ~= "table" then
					_EngineFuncs[261](file, "\n" .. string.rep("\t", childDepth))
				end

				WriteTableNoRecursiveFile(file, value, ParsedTable, childDepth)
				_EngineFuncs[261](file, ",")
			end

			local sortedKey = {}

			for key, value in pairs(Var) do
				if type(key) ~= "number" or key < 1 or maxIndex < key then
					table.insert(sortedKey, {
						key = tostring(key),
						origKey = key,
						value = value
					})
				end
			end

			table.sort(sortedKey, function (lhs, rhs)
				return lhs.key < rhs.key
			end)

			for _, entry in ipairs(sortedKey) do
				if type(entry.origKey) == "string" and StringIsIdentifier(entry.origKey) then
					_EngineFuncs[261](file, "\n" .. string.rep("\t", childDepth) .. entry.origKey .. " = ")
				else
					_EngineFuncs[261](file, "\n" .. string.rep("\t", childDepth) .. "[")
					WriteTableNoRecursiveFile(file, entry.origKey, ParsedTable, childDepth)
					_EngineFuncs[261](file, "] = ")
				end

				WriteTableNoRecursiveFile(file, entry.value, ParsedTable, childDepth)
				_EngineFuncs[261](file, ",")
			end

			_EngineFuncs[261](file, "\n" .. string.rep("\t", depth) .. "}")
		else
			_EngineFuncs[349]("Ignore " .. toString)
		end
	elseif type(Var) == "number" then
		_EngineFuncs[261](file, tostring(Var))
	elseif type(Var) == "boolean" then
		_EngineFuncs[261](file, tostring(Var))
	elseif isUserdataType(Var) then
		if _EngineFuncs[369](Var) == "Vector4" then
			_EngineFuncs[261](file, Vector4ToString(Var))
		elseif _EngineFuncs[369](Var) == "Vector2" then
			_EngineFuncs[261](file, string.format("Vector2(%g, %g)", Var.x, Var.y))
		elseif _EngineFuncs[369](Var) == "Matrix" then
			_EngineFuncs[261](file, MatrixToString(Var))
		end
	elseif type(Var) == "string" then
		_EngineFuncs[261](file, "\"" .. SafeString(Var) .. "\"")
	elseif type(Var) == "nil" then
		_EngineFuncs[261](file, "nil")
	end
end

function DumpToFile(Filename, Variable, Checkout)
	local file = _EngineFuncs[262](Filename, Checkout == nil or Checkout)

	if file then
		_EngineFuncs[261](file, "return ")
		WriteTableNoRecursiveFile(file, Variable)
		_EngineFuncs[260](file)
	end
end
