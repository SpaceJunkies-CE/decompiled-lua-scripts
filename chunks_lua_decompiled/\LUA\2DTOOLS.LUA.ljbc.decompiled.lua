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

local ColorShader = _EngineFuncs[292]("\tRETURN(vector0);\n")
local MyShaderCopyPowParam = _EngineFuncs[292]([[
	float4 C = FETCHCLAMP_B(tx0,TexCoord);
	C.rgba *= vector1.rgba;
	RETURN(pow(C,vector0.x));
]])
local TOOL_ShaderTextName = _EngineFuncs[292]([[
	float4 Color = FETCH_B(tx0,TexCoord).r;
	Color.a *= 1.5;
	Color.rgb = Color.a - Color.b;//* (1-Color.b) * 0.5;
	//discard;
	//Color = TexCoord2.y;
	RETURN(Color * vector0.bgra);
]])

function DrawRect(rect, rectColor, optionalShader, optionalShaderParams)
	local usedShader = optionalShader or ColorShader

	_CScript.S020514617049748632360762023498570398425146()

	if optionalShader and optionalShaderParams.Vector then
		for id = 1, 5 do
			if optionalShaderParams.Vector[id] then
				_CScript.S089301670716120038480552023498570398(id, optionalShaderParams.Vector[id])
			end
		end
	end

	_CScript.S089301670716120038480552023498570398(0, rectColor)
	_CScript.S01181055763692645060762502349857(rect, usedShader)
end

function DrawTextInsideRect(rect, text, rectColor, textColor, isFillMode, optionalRatio)
	optionalRatio = optionalRatio or 1
	isFillMode = isFillMode or false
	textColor = textColor or Vector4(1, 1, 1, 1)
	text = tostring(text)
	local previousScaleX, previousScaleY = __DRW_TextGetScale()

	_CScript.S020514617049748632360762023498570398425146()

	if rectColor and rectColor.w > 0 then
		DrawRect(rect, rectColor)
	end

	__DRW_TextSetScale(1, 1)

	local textSize = _FFILocalFuncs[185](text)
	local width = math.abs(rect.z - rect.x)
	local height = math.abs(rect.w - rect.y)
	local scaleX = optionalRatio * width / textSize.z
	local scaleY = optionalRatio * height / textSize.w

	if not isFillMode then
		scaleX = math.min(scaleX, scaleY)
		scaleY = scaleX
	end

	__DRW_TextSetScale(scaleX, scaleY)

	local textPos = (rect + _FFILocalFuncs[204](rect)) * 0.5

	_FFILocalFuncs[188](textPos, textColor, text, TOOL_ShaderTextName)
	__DRW_TextSetScale(previousScaleX, previousScaleY)
end

function DrawTimerRect(time, rect)
	if time then
		local Minutes = math.floor(time / 60000)
		local Seconds = math.floor(time / 1000) - Minutes * 60

		if Seconds < 10 then
			if Seconds == 0 then
				Seconds = "00"
			else
				Seconds = "0" .. tostring(Seconds)
			end
		else
			Seconds = tostring(Seconds)
		end

		DrawTextInsideRect(rect, tostring(Minutes) .. ":" .. tostring(Seconds), nil, Vector4(1, 1, 1, 1))
	end
end

function DrawImageInsideRect(rect, image, optionalIsFillMode, optionalrectColor, optionalRatio, optionalPow, optionalIsTranspAdd, optionalShader, optionalImageColor, optionalAlignWithCorner)
	local ratio = optionalRatio or 1
	local isFillMode = optionalIsFillMode or false
	local isTranspAdd = optionalIsTranspAdd or false
	local rectColor = optionalrectColor
	local pow = optionalPow or 2.2
	local shader = optionalShader or MyShaderCopyPowParam
	local imageColor = optionalImageColor or Vector4(1, 1, 1, 1)

	_CScript.S020514617049748632360762023498570398425146()

	if rectColor and rectColor.w > 0 then
		DrawRect(rect, rectColor)
	end

	local imageSize = _CScript.S043300792042873622743434023498570(image)
	local width = math.abs(rect.z - rect.x)
	local height = math.abs(rect.w - rect.y)
	local scaleX = ratio * width / imageSize.x
	local scaleY = ratio * height / imageSize.y

	if not isFillMode then
		scaleX = math.min(scaleX, scaleY)
		scaleY = scaleX
	end

	if isTranspAdd then
		_CScript.S0201042675899702849330190234985703984251()
	else
		_CScript.S020514617049748632360762023498570398425146()
	end

	local topPos = nil
	local finalSize = imageSize
	finalSize.x = finalSize.x * scaleX
	finalSize.y = finalSize.y * scaleY

	if optionalAlignWithCorner == 0 then
		topPos = Vector2(rect.x, rect.y + height - finalSize.y)
	elseif optionalAlignWithCorner == 1 then
		topPos = Vector2(rect.x + width - finalSize.x, rect.y + height - finalSize.y)
	elseif optionalAlignWithCorner == 2 then
		topPos = Vector2(rect.x, rect.y)
	elseif optionalAlignWithCorner == 3 then
		topPos = Vector2(rect.x + width - finalSize.x, rect.y)
	else
		local center = Vector2((rect.z + rect.x) / 2, (rect.w + rect.y) / 2)
		topPos = center
		topPos.x = topPos.x - finalSize.x / 2
		topPos.y = topPos.y - finalSize.y / 2
	end

	local imgRect = Vector4(topPos.x, topPos.y, topPos.x + finalSize.x, topPos.y + finalSize.y)

	_CScript.S089301670716120038480552023498570398(0, Vector4(pow, 0, 0, 0))
	_CScript.S089301670716120038480552023498570398(1, imageColor)
	_CScript.S0891183274272391766701500234985703984(0, image)
	_CScript.S01181055763692645060762502349857(imgRect, shader)

	return imgRect
end

function GetRectByRatio(baseRect, ratio)
	local width = math.abs(baseRect.z - baseRect.x)
	local height = math.abs(baseRect.w - baseRect.y)
	local newRect = ratio:Clone()
	newRect.x = ratio.x * width
	newRect.y = ratio.y * height
	newRect.z = ratio.z * width
	newRect.w = ratio.w * height
	local center = Vector2(baseRect.x, baseRect.y) + Vector2(newRect.x + newRect.z, newRect.y + newRect.w) * 0.5
	local size = Vector2(newRect.z - newRect.x, newRect.w - newRect.y)

	return Vector4(center.x - size.x / 2, center.y - size.y / 2, center.x + size.x / 2, center.y + size.y / 2)
end

local CurrentFontInUse = nil
local ___CTSX = 1
local ___CTSY = 1

function __DRW_TextSetFont(NewF)
	_FFILocalFuncs[16](NewF)

	CurrentFontInUse = NewF
end

function __DRW_TextSetScale(NewFX, NewFY)
	_CScript.S018708812555776940187910023498570398(NewFX, NewFY)

	___CTSX = NewFX
	___CTSY = NewFY
end

function __DRW_TextGetScale()
	return ___CTSX, ___CTSY
end

function __DRW_Text_GetExtend(String2U)
	return _FFILocalFuncs[211](_FFILocalFuncs[184](CurrentFontInUse, String2U), Vector4(___CTSX, ___CTSY, ___CTSX, ___CTSY))
end

function __DRW_TextGetDefaultFontHeight()
	return _CScript.S0190180016370266846161190234985703984251463252(CurrentFontInUse) * ___CTSY
end

function NumberToTextHundredForamted(value)
	local result = tostring(math.min(99, value))

	if math.abs(value) < 10 then
		if value < 0 then
			result = "-0" .. math.abs(result)
		else
			result = "0" .. result
		end
	end

	return result
end
