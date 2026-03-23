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

local Percent = 40
local SSAO_LOOPS = 1
MyShaderCOPYRAW = _EngineFuncs[292]("RETURN((FETCH_P(tx0,TexCoord)));")
MyShaderCOPYRAW_OOZ = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	C.a = vector0.x;
	RETURN(C);
]])
MyShaderBlur_SQUARE = _EngineFuncs[292]([[
#define MFETCH FETCHCLAMP_B
 	float4  DC1  = MFETCH(tx0,TexCoord + float2(0,0.0));
	float4 Orig  = DC1;
	float4 Radius = vector0;
	DC1 += (MFETCH(tx0,TexCoord + 	float2(0,Radius.y)));
	DC1 += (MFETCH(tx0,TexCoord + 	float2(0,-Radius.y)));
	float4  DC2  = MFETCH(tx0,TexCoord + 		float2(Radius.w,0));
	DC2 += (MFETCH(tx0,TexCoord + 	float2(Radius.w,Radius.y) * 0.7));
	DC2 += (MFETCH(tx0,TexCoord + 	float2(Radius.w,-Radius.y) * 0.7));
	DC2 += MFETCH(tx0,TexCoord + 				float2(-Radius.w,0));
	DC2 += (MFETCH(tx0,TexCoord + 	float2(-Radius.w,Radius.y) * 0.7));
	DC2 += (MFETCH(tx0,TexCoord + 	float2(-Radius.w,-Radius.y) * 0.7));
	DC1 += DC2;
	DC1 *= vector0.z;
	//DC1 = lerp(DC1,Orig,0.85);
	RETURN(DC1);
]])

function BLUR(nbrLoop, stepMul, Param_1nd, Param_2nd, Param_3nd, Param_4nd, Param_5nd, Param_6nd, Param_7nd)
	VSCREEN = _CScript.S043300792042873622743434023498570(Param_1nd)
	Delta = 1 / VSCREEN.x
	Dest = Param_2nd
	Source = Param_1nd
	Parameter = Vector4(1, 0, 0.1111111111111111, 0)
	local Alpha = 1
	Counter = nbrLoop

	while Counter > 0 do
		Counter = Counter - 1

		if Param_4nd ~= nil then
			if Alpha == 5 then
				Dest = Param_4nd
			end

			if Alpha == 6 then
				Dest = Param_5nd
			end
		end

		local dstSize = _CScript.S043300792042873622743434023498570(Dest)

		_FFILocalFuncs[178](Dest)
		_FFILocalFuncs[195]()
		_FFILocalFuncs[174]()
		_CScript.S02071769971596940578820602349857039842514()
		_CScript.S0891183274272391766701500234985703984(0, Source)

		Parameter.w = Delta
		Parameter.y = Delta * VSCREEN.x / VSCREEN.y

		_CScript.S089301670716120038480552023498570398(0, Parameter)
		_CScript.S012011197771252570501030023498570(Vector4(0, 0, dstSize.x, dstSize.y), Vector4(0, 0, 1, 1), MyShaderBlur_SQUARE)

		Delta = Delta * stepMul
		Source = Dest
		Dest = Source
		dstSize = _CScript.S043300792042873622743434023498570(Param_3nd)

		_FFILocalFuncs[178](Param_3nd)
		_FFILocalFuncs[195]()

		if Alpha == 1 then
			_CScript.S02071769971596940578820602349857039842514()
		else
			_CScript.S020514617049748632360762023498570398425146()
		end

		_CScript.S089301670716120038480552023498570398(0, Vector4((1 / Alpha)^1, 1, 1, 1))

		Alpha = Alpha + 1

		_CScript.S0891183274272391766701500234985703984(0, Source)
		_CScript.S012011197771252570501030023498570(Vector4(0, 0, dstSize.x, dstSize.y), Vector4(0, 0, 1, 1), MyShaderCOPYRAW_OOZ)
	end

	return Source, Dest
end

function End()
	return
end
