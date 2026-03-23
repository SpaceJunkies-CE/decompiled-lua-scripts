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
INTERMEDIATE = _CScript.S04260337395015127791801002349857("W:16 H:16 B:1 T:4 Z:0 M:1 Q:0 [INTERLENS] VOID")
RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
LENS_FLARE_STACK = _CScript.S04260337395015127791801002349857("[V,V] LENS_FLARE_STACK.BAG")
local DWNSCALEPERCENT = 25
local MustBeClear = true

if DWNSCALEPERCENT ~= 100 then
	INT_BUFFER1 = _CScript.S04260337395015127791801002349857("W:%VR" .. DWNSCALEPERCENT .. " H:%VR" .. DWNSCALEPERCENT .. " B:3 T:5 Z:0 S:0 M:0 [LENSBUF 8] VOID")
end

local MAX_LENS_FLARES = nil

if PlatformIndex == 1 then
	MAX_LENS_FLARES = 5
else
	MAX_LENS_FLARES = 10
end

Macro = "\tfloat2 CorrectedTargetCoord = TargetCoord;\n\tCorrectedTargetCoord *= " .. tostring(100 / DWNSCALEPERCENT) .. ";\n"
FinalApply = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	//C = length(TexCoord.xy-0.5)*2;
	RETURN(C);
]])
ShaderOne = _EngineFuncs[292]("\tRETURN(1);")
LensShaderTest = _EngineFuncs[292]([[
	float FinalMul = 1.0;
	//RETURN(1);
	#define OFFSET 0.005*vector2.w
	float Total = 0;
	float TotalTest = 0;
	int2 PotS = int2(vector0.xy);
		for (int y = -10;y < 10;y++)
	for (int x = -10;x < 10;x++)
		{
			Total +=1.0;
			int2 Pixel = PotS+int2(x,y);
			if ((LOAD(tx0,Pixel)).r > vector0.z) TotalTest +=1.0;
		}
	RETURN((max(1-1.5*TotalTest/Total,0)));
]])
LensShaderV0 = _EngineFuncs[292]([[
	float FinalMul = LOAD(tx0,int2(vector6.x,vector6.y)).x;
	if (FinalMul < 0.01) discard;
	float DT0 = 1.0/(length(TexCoord-0.5) * 8 + 0.125*0.125);
	RETURN(DT0*pow(FETCHCLAMP_B(tx2,TexCoord),1)*vector3*FinalMul);
]])
LensShader = _EngineFuncs[292](Macro .. [[
	float FinalMul = LOAD(tx0,int2(vector6.x,vector6.y)).x;
	if (FinalMul < 0.01) discard;
	
	float Radius = max(1.0 - length(TexCoord-0.5) * 2.0,0);
	float4 Color = pow(Radius,10)*FinalMul;
	Color *= float4(1,0.95,1.8,1)*0.05;
	//Color *= FETCH_B(tx1,float2(CorrectedTargetCoord.xy)*vector1*0.5);
	Color += pow(Radius,50)*FinalMul*0.5;

	Color.a = 0;
	RETURN(Color*vector3);
]])
LensShader_Diff2 = _EngineFuncs[292](Macro .. [[
	float FinalMul = LOAD(tx0,int2(vector6.x,vector6.y)).x;
	if (FinalMul < 0.01) discard;
	
	float4 Radiusy = (1.0 - abs(TexCoord.y-0.5) * 2.0) * float4(34,34,34,4) + float4(0,1.5,3.14,0) ;
	float4 Radiusx = pow(1.0 - abs(TexCoord.x-0.5) * 2.0,1.5);
	float4 Color = (cos(Radiusy)*0.5+0.5)*FinalMul * Radiusx * max(sin(Radiusy.w),0);
	Color *= float4(1,0.95,1.8,1) * 0.125*0.25 ;
	//Color *= FETCH_B(tx1,float2(CorrectedTargetCoord.xy)*vector1*0.5);
	Color.a = 0;
	RETURN(Color*vector3);
]])
LensShader_Crado = _EngineFuncs[292](Macro .. [[
	float FinalMul = LOAD(tx0,int2(vector6.x,vector6.y)).x;
	if (FinalMul < 0.01) discard;
	
	float4 Crado = FETCH_B(tx1,(float2(CorrectedTargetCoord.xy)-vector5.xy)*vector1*vector4.y+vector4.zw);
	#define RInPix  (800*vector4.x)
	float Dst = pow(max(1.0 - 3*length(float2(CorrectedTargetCoord.xy) - vector2.xy)/ RInPix,0),2);
	RETURN(Crado*FinalMul*Dst * vector3 * 0.5);
]])
local PrecompTable = {}

function LENS_FLARE_DRAW(DestBuffer, ZBuffer, Viewport, Scale, __DynamicOsampling, V4Index, UsePreviousBuf)
	if not PrecompTable[V4Index + 1] then
		return
	end

	local Color = PrecompTable[V4Index + 1][1]
	local Coord3D = PrecompTable[V4Index + 1][2]
	local Projected2d1 = PrecompTable[V4Index + 1][3]

	if UsePreviousBuf then
		Projected2d1 = PrecompTable[V4Index + 1][4]
	end

	local VwprtMul = (_FFILocalFuncs[205](Viewport) - _FFILocalFuncs[210](Viewport)) * 0.5
	local Projected2d = _FFILocalFuncs[211](Projected2d1, VwprtMul) + VwprtMul + Viewport

	_CScript.S089301670716120038480552023498570398(1, Vector4(1 / VwprtMul.x, 1 / VwprtMul.y, 0, 0))

	Projected2d.z = 1 / Coord3D.z

	_CScript.S089301670716120038480552023498570398(0, Projected2d)
	_CScript.S089301670716120038480552023498570398(2, Projected2d)
	_CScript.S089301670716120038480552023498570398(6, Vector4(bit.band(V4Index, 15), bit.band(bit.rshift(V4Index, 4), 15), 0, 0))
	_CScript.S0891183274272391766701500234985703984(0, INTERMEDIATE)
	_CScript.S0891183274272391766701500234985703984(2, LensTexture)
	_CScript.S0891183274272391766701500234985703984(1, CradoTexture)

	local Quad = Matrix() * Scale
	Quad.T = Projected2d

	_FFILocalFuncs[153](Quad, "K", -0.05)

	local TMA = 4

	_CScript.S03211707961981109325880502349857039842514(Color, TMA)
	_CScript.S089301670716120038480552023498570398(3, Color)
	_CScript.S03211707961981109325880502349857039842514(Quad.J, 5000)
	_CScript.S089301670716120038480552023498570398(3, Color * 0.05)
	_FFILocalFuncs[153](Quad, "K", -Projected2d1.x * 0.5 + 1.5)
	_CScript.S03211707961981109325880502349857039842514(Quad.I, 40)
	_CScript.S011912027277264899300866023498570398(Quad * 2 * __DynamicOsampling, LensShader)

	if Color.w > 0 then
		Quad = Matrix() * Scale
		Quad.T = Projected2d

		_FFILocalFuncs[153](Quad, "K", Projected2d1.x * 0.5 + 1)
		_CScript.S089301670716120038480552023498570398(3, _FFILocalFuncs[211](Vector4(1, 1, 0.4, 1) * 0.2, Color))
		_CScript.S011912027277264899300866023498570398(Quad * 120 * __DynamicOsampling, LensShaderV0)
	end

	_CScript.S03211707961981109325880502349857039842514(Quad.J, 0.0625)

	Quad = Matrix() * Scale
	Quad.T = Projected2d
	Quad.J.y = 1400
	Quad.I.x = 48
	Quad.J = Quad.T - (_FFILocalFuncs[205](Viewport) + _FFILocalFuncs[210](Viewport)) * 0.5
	Quad.J.z = 0
	Quad.J.w = 1
	Quad.T = Quad.T - Quad.J * 1.5

	Quad.J:Normalize()

	Quad.I = Quad.J
	Quad.I.y = -Quad.I.x
	Quad.I.x = Quad.I.y

	_CScript.S03211707961981109325880502349857039842514(Quad.J, 4)
	_CScript.S089301670716120038480552023498570398(3, Color * 1.1)
	_CScript.S011912027277264899300866023498570398(Quad * 100 * __DynamicOsampling, LensShader_Diff2)
	_CScript.S0891183274272391766701500234985703984(1, CradoTexture)
	_CScript.S089301670716120038480552023498570398(5, Vector4(Viewport.x, Viewport.y))
	_CScript.S089301670716120038480552023498570398(3, Color * 0.3)
	_CScript.S089301670716120038480552023498570398(4, Vector4(__DynamicOsampling, 0.5, 0, 0))
	_CScript.S01181055763692645060762502349857(Viewport, LensShader_Crado)
end

function LENS_FLARE(DestBuffer, ZBuffer, Coord3D, InvertCam, ProjMatrix, Viewport, Stencil, Color, Scale, __DynamicOsampling, UsePreviousBuf, V4Index)
	Coord3D.w = 1
	Coord3D = InvertCam * Coord3D
	PrecompTable[V4Index + 1] = nil

	if Coord3D.z >= 0 then
		return false
	end

	Coord3D.z = -Coord3D.z
	local Projected2d1 = _FFILocalFuncs[211](Coord3D * ProjMatrix, Vector4(1, -1, 1, 1))
	Projected2d1 = Projected2d1 * 1 / Projected2d1.w
	local ClippingVector = _FFILocalFuncs[211](Projected2d1, Projected2d1)

	if ClippingVector.x < ClippingVector.y then
		ClippingVector.x = ClippingVector.y
	end

	if ClippingVector.x > 1 then
		return false
	end

	ClippingVector.x = 1 - ClippingVector.x^10
	FadeOut = ClippingVector.x

	_CScript.S03211707961981109325880502349857039842514(Color, FadeOut)

	local VwprtMul = (_FFILocalFuncs[205](Viewport) - _FFILocalFuncs[210](Viewport)) * 0.5
	local Projected2d = _FFILocalFuncs[211](Projected2d1, VwprtMul) + VwprtMul + Viewport
	Projected2d.z = 1 / Coord3D.z

	_CScript.S089301670716120038480552023498570398(0, Projected2d)
	_CScript.S089301670716120038480552023498570398(1, Vector4(1 / VwprtMul.x, 1 / VwprtMul.y, 0, 0))
	_CScript.S089301670716120038480552023498570398(2, Projected2d)
	_CScript.S0891183274272391766701500234985703984(0, ZBuffer)

	local IndexToVector = _FFILocalFuncs[210](Vector4(bit.band(V4Index, 15), bit.band(bit.rshift(V4Index, 4), 15), 0, 0))

	_CScript.S01181055763692645060762502349857(IndexToVector + Vector4(0, 0, 1, 1), LensShaderTest)

	PrecompTable[V4Index + 1] = {
		Color,
		Coord3D,
		Projected2d1
	}

	return true
end

function LENS_FLARE_COMPUTE_ALL_BAG(VIEWPORTBAG)
	local DestBuffer = RL_GetACCUMRENDER()
	local ZBuffer = RL_GetZRENDER()
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	DynamicOsampling = DynamicOsampling * 1.5

	_CScript.S0167054426215364986506080234985703984251("Lens Flare")

	MustBeClear = true

	_CScript.S016109674915421321626244023498570398425146325(0, 0)

	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsFullyInterpolated and not IsProbeLight then
			local InvertCam = _FFILocalFuncs[159](Camera)

			_CScript.S036213860139383409824265023498570398425(LENS_FLARE_STACK, Camera.T)

			local Viewport = VwprtInPixels
			local Stencil = StencilV
			local Siz = _FFILocalFuncs[204](Viewport) - Viewport
			Siz = math.max(Siz.x, Siz.y)
			DynamicOsampling = Siz / 500
			local Target = INT_BUFFER1 or DestBuffer

			if V_BB then
				DynamicOsampling = DynamicOsampling * 0.5
				local ViewportSave = Viewport:Clone()
				local ProjMatrixSave = ProjM:Clone()
				local Viewport1 = ViewportSave:Clone()
				local ProjMatrix1 = ProjM:Clone()
				Viewport1.y = Viewport1.y * 0.5 + Viewport1.w * 0.5
				local Viewport2 = ViewportSave:Clone()
				local ProjMatrix2 = ProjM:Clone()
				Viewport2.w = Viewport2.w * 0.5
				Viewport2.y = Viewport2.y * 0.5
				ProjMatrix2.I.x = ProjMatrix2.I.x * V_BB.z
				ProjMatrix2.K.x = (ProjMatrix2.K.x + V_BB.x) * V_BB.z
				ProjMatrix2.J.y = ProjMatrix2.J.y * V_BB.w
				ProjMatrix2.K.y = (ProjMatrix2.K.y + V_BB.y) * V_BB.w

				_FFILocalFuncs[178](INTERMEDIATE)
				_FFILocalFuncs[176]()
				_FFILocalFuncs[173](false, false)
				_FFILocalFuncs[195]()
				_CScript.S02071769971596940578820602349857039842514()
				_FFILocalFuncs[174]()

				local Numb = _CScript.S002917129185647812613225023498570(LENS_FLARE_STACK)

				if MAX_LENS_FLARES < Numb then
					Numb = MAX_LENS_FLARES
				end

				for ui = 1, Numb do
					local lensColor, lensPos = _EngineFuncs[389](LENS_FLARE_STACK, ui - 1)

					LENS_FLARE(Target, ZBuffer, lensPos:Clone(), InvertCam, ProjMatrix1, Viewport1, Stencil, lensColor:Clone(), 0.5, DynamicOsampling, false, ui - 1)
				end

				_FFILocalFuncs[178](INT_BUFFER1)

				if MustBeClear and INT_BUFFER1 then
					_FFILocalFuncs[200](true, false)

					MustBeClear = false
				end

				local ScalePercent = DWNSCALEPERCENT / 100
				local MProj = _FFILocalFuncs[195]()

				_FFILocalFuncs[173](false, false)
				_FFILocalFuncs[144](MProj)
				_CScript.S03211707961981109325880502349857039842514(MProj.I, ScalePercent)
				_CScript.S03211707961981109325880502349857039842514(MProj.J, ScalePercent)
				_FFILocalFuncs[144](MProj)
				_EngineFuncs[320](MProj)
				_FFILocalFuncs[176]()
				_CScript.S0201042675899702849330190234985703984251()
				_FFILocalFuncs[174](Viewport1 * ScalePercent)

				if MAX_LENS_FLARES < Numb then
					Numb = MAX_LENS_FLARES
				end

				for ui = 1, Numb do
					local lensColor, lensPos = _EngineFuncs[389](LENS_FLARE_STACK, ui - 1)

					LENS_FLARE_DRAW(Target, ZBuffer, Viewport1, 0.5, DynamicOsampling, ui - 1, false)
				end
			else
				_FFILocalFuncs[178](INTERMEDIATE)
				_FFILocalFuncs[176]()
				_FFILocalFuncs[173](false, false)
				_FFILocalFuncs[195]()
				_CScript.S02071769971596940578820602349857039842514()
				_FFILocalFuncs[174]()

				local Numb = _CScript.S002917129185647812613225023498570(LENS_FLARE_STACK)

				if MAX_LENS_FLARES < Numb then
					Numb = MAX_LENS_FLARES
				end

				for ui = 1, Numb do
					local lensColor, lensPos = _EngineFuncs[389](LENS_FLARE_STACK, ui - 1)

					LENS_FLARE(Target, ZBuffer, lensPos, InvertCam, ProjM, Viewport, Stencil, lensColor, 0.5, DynamicOsampling, false, ui - 1)
				end

				_FFILocalFuncs[178](INT_BUFFER1)

				if MustBeClear and INT_BUFFER1 then
					_FFILocalFuncs[200](true, false)

					MustBeClear = false
				end

				local ScalePercent = DWNSCALEPERCENT / 100
				local MProj = _FFILocalFuncs[195]()

				_FFILocalFuncs[173](false, false)
				_FFILocalFuncs[144](MProj)
				_CScript.S03211707961981109325880502349857039842514(MProj.I, ScalePercent)
				_CScript.S03211707961981109325880502349857039842514(MProj.J, ScalePercent)
				_FFILocalFuncs[144](MProj)
				_EngineFuncs[320](MProj)
				_FFILocalFuncs[176]()
				_CScript.S0201042675899702849330190234985703984251()
				_FFILocalFuncs[174](Viewport * ScalePercent)

				if MAX_LENS_FLARES < Numb then
					Numb = MAX_LENS_FLARES
				end

				for ui = 1, Numb do
					local lensColor, lensPos = _EngineFuncs[389](LENS_FLARE_STACK, ui - 1)

					LENS_FLARE_DRAW(Target, ZBuffer, Viewport, 0.5, DynamicOsampling, ui - 1, false)
				end
			end
		end
	end

	if not MustBeClear and INT_BUFFER1 then
		local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()

		_FFILocalFuncs[178](DestBuffer)
		_FFILocalFuncs[176]()
		_FFILocalFuncs[174]()
		_FFILocalFuncs[195]()
		_CScript.S0201042675899702849330190234985703984251()
		_FFILocalFuncs[173](false, false)

		local SD = _CScript.S043300792042873622743434023498570(DestBuffer)
		SD = Vector4(SD.x, SD.y, SD.x, SD.y)

		_CScript.S0891183274272391766701500234985703984(0, INT_BUFFER1)

		if Stereo_X4 then
			_CScript.S0121056688927032543407770234985(Vector4(0, SD.y * 0.5, SD.x * 0.5, SD.y) * DynamicOsampling, Vector4(0, 0.5, 0.5, 1) * DynamicOsampling, FinalApply)

			local F1, F2 = RL_GetFocalesCorrections()
			local Oox = 0.25 * -F1.x / (F1.z - F1.x)
			local Ooy = 0.5 * -F1.y / (F1.w - F1.y)
			F1 = Vector4(Oox, Ooy, Oox, Ooy) + Vector4(-0.125, 0.75, 0.125, 1.25) * 0.5

			_CScript.S0121056688927032543407770234985(Vector4(0, 0, SD.x * 0.25, SD.y * 0.5) * DynamicOsampling, F1 * DynamicOsampling, FinalApply)

			Oox = 0.25 * -F2.x / (F2.z - F2.x)
			Ooy = 0.5 * -F2.y / (F2.w - F2.y)
			F2 = Vector4(Oox, Ooy, Oox, Ooy) + Vector4(0.375, 0.75, 0.625, 1.25) * 0.5

			_CScript.S0121056688927032543407770234985(Vector4(SD.x * 0.25, 0, SD.x * 0.5, SD.y * 0.5) * DynamicOsampling, F2 * DynamicOsampling, FinalApply)
		else
			_CScript.S0121056688927032543407770234985(Vector4(0, 0, SD.x, SD.y) * DynamicOsampling, Vector4(0, 0, 1, 1) * DynamicOsampling, FinalApply)
		end
	end

	_CScript.S00811662285112949213103702349857039842()
end
