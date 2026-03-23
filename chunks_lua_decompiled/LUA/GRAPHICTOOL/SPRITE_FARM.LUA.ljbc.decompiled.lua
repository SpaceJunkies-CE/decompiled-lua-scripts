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

CradoTexture = _CScript.S04260337395015127791801002349857("./DATA/MAPS/FLARE.TGA")
LensTexture = _CScript.S04260337395015127791801002349857("./DATA/MAPS/FLARE.PSD")
INTERMEDIATE = _CScript.S04260337395015127791801002349857("W:4 H:4 B:1 T:4 Z:0 M:1 Q:0 [INTERLENS] VOID")
WHITE_TEX = _CScript.S04260337395015127791801002349857("W:4 H:4 B:4 T:0 Z:0 M:1 Q:0 C:FFFFFFFF [WHITE] VOID")
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
SPRITEFARM_STACK = _CScript.S04260337395015127791801002349857("[V,V,V,V,T,I,I,B,B,I] SPRITEFARM_STACK.BAG")
GAME_FONT = _CScript.S04260337395015127791801002349857(Font_ToString(FONTS.SpriteFarm))
Z_Test = "\tfloat OoZ = LOAD(tx3,int2(TargetCoord.xy*vector5.xy+vector5.zw)).x;\n\t//if (OoZ > vector4.z) discard;\n"
QuadShader_Body = [[
	float4 CC = FETCH_B(tx0,TexCoord);
	CC.xyzw = pow(CC.xyzw, 2.2);
	if (CC.a < 0.01) discard;
	CC.rgba *= vector0.rgba;
	//CC.a = vector3.a;
	RETURN(CC);
]]
FontShader_Body_DTB = [[
		uint2 texSize;
		uint NumberOfLevels;
		uint Element;
		tx0.GetDimensions(0, texSize.x, texSize.y, Element, NumberOfLevels);
		float2 shift = float2(1.0f / texSize.x, 1.0f / texSize.y)*1.0;
		float4 __Color = FETCH_B(tx0,TexCoord);
		float4 Color = __Color;
		
		float Zoom = length(ddx(TexCoord.xy))*texSize.x ;
		
#define BS (4.0*pow(Zoom,0.125))
	float Border = clamp(1-(abs(Color.g-BS)-BS+1) * 1.0,0,1);
	Color.a = Color.r;
	Color.rgb = 1 - Border;
	Color.a += Border;
	
		Color.rgb *= vector0.bgr * __Color.r;
		Color.a *= vector0.a;
		Color = saturate(Color);
		//Color.a = 1;
        RETURN(Color);
]]
FontShader_Body = FontShader_Body_DTB or [[
		uint2 texSize;
		uint NumberOfLevels;
		uint Element;
		tx0.GetDimensions(0, texSize.x, texSize.y, Element, NumberOfLevels);
		float2 shift = float2(1.0f / texSize.x, 1.0f / texSize.y)*1.0;
		float4 Color = FETCH_B(tx0,TexCoord).xxxx;
		float4 ColorB = Color;
		ColorB += FETCH_B(tx0,TexCoord + shift * float2(-1,-1)).xxxx;
		ColorB += FETCH_B(tx0,TexCoord + shift * float2(1,-1)).xxxx;
		ColorB += FETCH_B(tx0,TexCoord + shift * float2(-1,-1)).xxxx;
		ColorB += FETCH_B(tx0,TexCoord + shift * float2(1,1)).xxxx;
		ColorB /= 5.0f;

		float4 ReturnColor = 0;
		ReturnColor = float4(Color.xyz, ColorB.w);
		ReturnColor.rgba *= vector0.bgra;
		ReturnColor.a = saturate(ReturnColor.a*4);
		ReturnColor.xyz *= saturate((ColorB.a - 0.25) * 4);

        RETURN(ReturnColor);
]]
FontShader = _EngineFuncs[292](FontShader_Body)
FontShader_Z = _EngineFuncs[292](Z_Test .. FontShader_Body)
QuadShader = _EngineFuncs[292](QuadShader_Body)
QuadShader_Z = _EngineFuncs[292](Z_Test .. QuadShader_Body)

function Project(Coord3D, InvertCam, ProjMatrix, Viewport)
	Coord3D.w = 1
	Coord3D = InvertCam * Coord3D

	if Coord3D.z >= 0 then
		return nil
	end

	Coord3D.z = -Coord3D.z
	local Projected2d1 = _FFILocalFuncs[211](Coord3D * ProjMatrix, Vector4(1, -1, 1, 1))
	Projected2d1 = Projected2d1 * 1 / Projected2d1.w
	local VwprtMul = (_FFILocalFuncs[205](Viewport) - _FFILocalFuncs[210](Viewport)) * 0.5
	local Ret = _FFILocalFuncs[211](Projected2d1, VwprtMul) + VwprtMul + Viewport
	Ret.z = 1 / Coord3D.z

	return Ret
end

function SPRITEFARM(ZBuffer, ZTEST, Coord3D__, Camera, HeadCamera, InvertCam, ProjMatrix, Viewport, Color, Text, Offset, Font2Use, OoSmpl, Shader, UpAxis, IsImage, Flags)
	local Coord3D = Coord3D__:Clone()

	if Coord3D.w < 0 then
		local CL = _FFILocalFuncs[181]()
		Coord3D.w = 1
		Coord3D = CL * Coord3D
		Coord3D.w = -Coord3D__.w
	end

	local Coord2D = _EngineFuncs[15](Coord3D, InvertCam, ProjMatrix, Viewport)

	if not Coord2D then
		return
	end

	if not ZTEST then
		Coord2D = nil
	end

	Coord2D = Coord2D and Coord2D * OoSmpl
	local DRawline = false

	if Offset.w ~= 0 then
		DRawline = true
	end

	local Distance = (Camera.T - Coord3D):Norm() * Coord3D.w

	if Distance == 0 then
		return
	end

	_CScript.S089301670716120038480552023498570398(0, Color)
	_CScript.S089301670716120038480552023498570398(3, Color)

	if ZTEST then
		_FFILocalFuncs[173](false, true)
	else
		_FFILocalFuncs[173](false, false)
	end

	if not IsImage then
		_CScript.S0891183274272391766701500234985703984(0, WHITE_TEX)

		local MatrixSprte = _FFILocalFuncs[145](HeadCamera.T - Coord3D, UpAxis * -1, Coord3D)

		_FFILocalFuncs[153](MatrixSprte, "I", -1.57079635)

		MatrixSprte.J = MatrixSprte.J * UpAxis:Norm()

		_EngineFuncs[317](MatrixSprte * Distance * 0.001)

		local DefaultFont = _CScript.S017905355350214736570639023498570398425146()

		if Font2Use ~= -1 then
			_FFILocalFuncs[16](Font2Use)
		end

		_EngineFuncs[349](_EngineFuncs[295](Font2Use))

		local TxtSize = _FFILocalFuncs[185](Text)
		local Quad = Matrix()

		_FFILocalFuncs[153](Quad, "K", 0.785398)

		Quad.I = Offset * 0.5
		Quad.J = Vector4(Quad.I.y, -Quad.I.x, 0, 0):Normalize() * 2
		Quad.T = Quad.T + Offset * 0.5

		_FFILocalFuncs[160](Quad)

		TxtSize = (_FFILocalFuncs[205](TxtSize) + _FFILocalFuncs[210](TxtSize)) * 0.5

		if Offset.x < 0 then
			Offset.x = Offset.x - TxtSize.x
		elseif Offset.x > 0 then
			Offset.x = Offset.x + TxtSize.x
		end

		if Offset.y < 0 then
			Offset.y = Offset.y - TxtSize.y
		elseif Offset.y > 0 then
			Offset.y = Offset.y + TxtSize.y
		end

		Offset = Offset - TxtSize

		if ZTEST then
			_CScript.S089301670716120038480552023498570398(4, Coord2D)

			if DRawline then
				_CScript.S011912027277264899300866023498570398(Quad, QuadShader)
			end

			_FFILocalFuncs[191](Offset, Color, Text, FontShader)
		else
			if DRawline then
				_CScript.S011912027277264899300866023498570398(Quad, QuadShader)
			end

			_FFILocalFuncs[191](Offset, Color, Text, FontShader)
		end

		_FFILocalFuncs[16](DefaultFont)
	else
		local Quad = Matrix() * 25
		local MatrixSprte = nil

		if UpAxis.w == -1 then
			MatrixSprte = _FFILocalFuncs[145](HeadCamera.K, UpAxis * -1, Coord3D)
		else
			MatrixSprte = _FFILocalFuncs[145](HeadCamera.T - Coord3D, UpAxis * -1, Coord3D)
		end

		_FFILocalFuncs[153](MatrixSprte, "I", -1.57079635)

		MatrixSprte.J = MatrixSprte.J * UpAxis:Norm()

		_EngineFuncs[317](MatrixSprte * Distance * 0.001)
		_CScript.S0891183274272391766701500234985703984(0, Font2Use)

		if Shader ~= -1 then
			_CScript.S011912027277264899300866023498570398(Quad, Shader)
		else
			_CScript.S011912027277264899300866023498570398(Quad, QuadShader)
		end
	end
end

function SPRITEFARM_COMPUTE_ALL(ZBuffer, Camera, HeadCamera, ProjMatrix, Viewport, Stencil, DynamicOO, Stereo_X4, Secondary)
	local DefaultFon = _CScript.S017905355350214736570639023498570398425146()

	_FFILocalFuncs[16](GAME_FONT)

	local IgnoreFlags = 0

	if not Secondary then
		_CScript.S01641708550801850494754502349857039842514()
		_FFILocalFuncs[176](Viewport)
	else
		_FFILocalFuncs[178](Secondary)

		local viewport_yz = _CScript.S043300792042873622743434023498570(Secondary)
		Viewport = Vector4(0, 0, viewport_yz.x, viewport_yz.y)
		IgnoreFlags = 1
	end

	local VSize = _CScript.S01100492263521379739287002349857039842().y

	_FFILocalFuncs[173](false, false)
	_CScript.S01241184565433540774304202349857039842514(true)
	_CScript.S0144022757359343881487210234985703984(ProjMatrix, Camera, Matrix())
	_CScript.S020514617049748632360762023498570398425146()
	_CScript.S018708812555776940187910023498570398(1, 1)
	_CScript.S0891183274272391766701500234985703984(3, ZBuffer)

	local InvertCam = _FFILocalFuncs[159](Camera)
	DynamicOO = 1 / DynamicOO

	if _FFILocalFuncs[6]({
		SPRITEFARM_STACK,
		QuadShader,
		QuadShader_Z,
		FontShader,
		FontShader_Z,
		WHITE_TEX,
		DynamicOO * 1000,
		IgnoreFlags
	}, {
		InvertCam.I,
		InvertCam.J,
		InvertCam.K,
		InvertCam.T,
		ProjMatrix.I,
		ProjMatrix.J,
		ProjMatrix.K,
		ProjMatrix.T,
		Camera.I,
		Camera.J,
		Camera.K,
		Camera.T,
		HeadCamera.I,
		HeadCamera.J,
		HeadCamera.K,
		HeadCamera.T,
		Viewport
	}) then
		local Numb = _CScript.S002917129185647812613225023498570(SPRITEFARM_STACK)

		_EngineFuncs[344]()

		for ui = 1, Numb do
			local Pos, Color, Offset, UpAxis, Text, Font2Use, Shader, ZTEST, IsImage, Flags = _EngineFuncs[389](SPRITEFARM_STACK, ui - 1)

			if not Flags or bit.band(Flags, IgnoreFlags) == 0 then
				SPRITEFARM(ZBuffer, ZTEST, Pos, Camera, HeadCamera, InvertCam, ProjMatrix, Viewport, Color, Text, Offset, Font2Use, DynamicOO, Shader, UpAxis, IsImage, Flags)
			end
		end
	end

	_FFILocalFuncs[16](DefaultFon)
	_CScript.S02071769971596940578820602349857039842514()
end
