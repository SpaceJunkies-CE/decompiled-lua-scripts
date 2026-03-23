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

RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
OutlineShader = _EngineFuncs[292]([[
	    ShaderOut result;
		if (vector0.x == 100.0)
		{
			float4 R = cos(LocalPos.y*1.1+vector6.x*0.01)*cos(LocalPos.y*0.3+vector6.x*0.004)*0.5+0.5;
			float2 TxCord = TargetCoord*0.001*vector6.y;
			TxCord.x = TxCord.x * 0.1;
			R = pow(FETCH_B(tx6,2*(TxCord+float2(cos(vector6.x)*100.05,cos(vector6.x)*50.03546))),4)*0.5*2;
			R *= pow(cos(TargetCoord.y*0.04*vector6.y+vector0.y*2) * 0.33 + 0.5,2);
//			R *= pow(cos(LocalPos.y*0.2*vector6.y+vector6.z*0.02) * 0.25 + 0.5,2);
			R.xyz *= vector2.xyz;
			R.a = 1.0;
			result.color = R*vector0.z;
		}
		else if (vector0.x == 200.0)
		{
			if (((int)(WorldPos.z + WorldPos.x +WorldPos.y) & 100) )
                discard;
            result.color = float4(1, 1, 0, 0.0) * 0.2;
		}
		else
		{
			result.color = vector0;
		}
/*		float4 camPos = ScreenPos;
		camPos.z = max(camPos.z - vector2.w, 1);
		float4 projPos;
		if (input.InstanceID & 1)
		{
			projPos = mul( mProj, camPos);
		}
		else
		{
			projPos = mul( mProjStereo, camPos);
		}
	    result.depth = projPos.z / projPos.w;*/
	    return result;
]], [[
    struct ShaderOut
    {
        float4 color : SV_Target;
//        float depth  : SV_Depth;
    };
    #undef RETURN_TYPE
    #undef RETURN_SEMANTIC
    #define RETURN_TYPE ShaderOut
    #define RETURN_SEMANTIC
]])
shaderDiscard = _EngineFuncs[292]("discard;RETURN(0);")
OutlineShaderEnd = _EngineFuncs[292]([[
	float2 Offset = 0;
	Offset.x = ddx(TexCoord.x);
	Offset.y = ddy(TexCoord.y);
	Offset*=2;
	float4 A = FETCH_B(tx0,TexCoord + float2(0,Offset.y));
	A = max(A,FETCH_B(tx0,TexCoord + float2(0,-Offset.y)));
	A = max(A,FETCH_B(tx0,TexCoord + float2(Offset.x,0)));
	A = max(A,FETCH_B(tx0,TexCoord + float2(-Offset.x,0)));
	Offset*=1.0f/1.414f;
	A = max(A,FETCH_B(tx0,TexCoord + float2(Offset.x,-Offset.y)));
	A = max(A,FETCH_B(tx0,TexCoord + float2(-Offset.x,-Offset.y)));
	A = max(A,FETCH_B(tx0,TexCoord + float2(Offset.x,Offset.y)));
	A = max(A,FETCH_B(tx0,TexCoord + float2(-Offset.x,Offset.y)));
	
	float4 CNT = FETCH_B(tx0,TexCoord);
	
	float4 R = CNT * (1.0-CNT.a) - A;
	RETURN(max(-R,0));
]])
NoiseMap = _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\MAPS\\noise_2d.png")

function Treat_Disappears()
	local Numb = _CScript.S002917129185647812613225023498570(DISAPPEARBAG)

	for ui = 1, Numb do
		local SceneIndx, Factor, Color = _EngineFuncs[389](DISAPPEARBAG, ui - 1)

		if Factor > 0.95 then
			_CScript.S0863045077501208287361270234985703984251(SceneIndx, 0, Vector4(0, 0, 0, 0))
			_CScript.S0863045077501208287361270234985703984251(SceneIndx, 1, Vector4(0, 0, 0, 0))
			_CScript.S08620667089072943714790102349857039842514632527(SceneIndx, -1, -1, -1)
		else
			AddFBXToScene_OutlinedWithoutFreeze(SceneIndx, Vector4(100, _CScript.S09231836102136961342571202349857039() * 0.02, math.sin(Factor * 3.1415927), 100), 100, Vector4(100, 0, 0, 0), Color)
			_CScript.S0863045077501208287361270234985703984251(SceneIndx, 0, Vector4(1, 1, 1, 1) * math.sin(Factor * 3.1415927))
			_CScript.S0863045077501208287361270234985703984251(SceneIndx, 1, Vector4(0, 0, 0, 0))

			if Factor > 0.5 then
				_CScript.S08620667089072943714790102349857039842514632527(SceneIndx, -1, -1, -1)
			else
				_CScript.S08620667089072943714790102349857039842514632527(SceneIndx, -1, shaderDiscard, Shader_Opaque[1])
			end
		end
	end
end

_EngineFuncs[377](188, "Treat_Disappears", 2147483648.0)

function RENDER_OUTLINE(Shader, FixedFactor)
	_FFILocalFuncs[173](false, false, false)
	_CScript.S0152032224080643591608960234985703984251463252784819949(true, true)

	local Numb = _CScript.S002917129185647812613225023498570(OUTLINED_FBX_LIST_BAG)

	for ui = 1, Numb do
		local Fbx, Color, ColorB, ColorEffect, Thickness, DoTransparency = _EngineFuncs[389](OUTLINED_FBX_LIST_BAG, ui - 1)

		if ColorB ~= Vector4(0, 0, 0, 0) then
			_CScript.S089301670716120038480552023498570398(0, ColorB)
			_CScript.S089301670716120038480552023498570398(2, ColorEffect)

			if DoTransparency then
				_CScript.S0152032224080643591608960234985703984251463252784819949(true, true)
			else
				_CScript.S0152032224080643591608960234985703984251463252784819949(true, false)
			end

			_FFILocalFuncs[95](Fbx, Shader)
		end
	end

	_FFILocalFuncs[173](false, true, false)

	local Numb = _CScript.S002917129185647812613225023498570(OUTLINED_FBX_LIST_BAG)

	for ui = 1, Numb do
		local Fbx, Color, ColorB, ColorEffect, Thickness, DoTransparency = _EngineFuncs[389](OUTLINED_FBX_LIST_BAG, ui - 1)

		if Color ~= Vector4(0, 0, 0, 0) and Color ~= ColorB then
			_CScript.S089301670716120038480552023498570398(0, Color)
			_CScript.S089301670716120038480552023498570398(2, ColorEffect)

			if DoTransparency then
				_CScript.S0152032224080643591608960234985703984251463252784819949(true, true)
			else
				_CScript.S0152032224080643591608960234985703984251463252784819949(true, false)
			end

			_FFILocalFuncs[95](Fbx, Shader)
		end
	end

	_CScript.S013200813809904309487746023498570398425146325(0)
	_CScript.S0152032224080643591608960234985703984251463252784819949(true, false)
end

modeSpectator = _CScript.S06701413753424859944311602349857039()

function RENDER_OUTLINE_BAG(VIEWPORTBAG, WorldMat)
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()

	if not _CScript.S03701129948986181191568602349857039842514() then
		return
	end

	if not _CScript.S0031004936946881910786590234985(OUTLINED_FBX_LIST_BAG) then
		local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

		for u = 1, VPTRBN do
			local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

			_CScript.S01370349980932428440062002349857039842514632()

			if not IsProbeLight and StereoMode ~= 2 or IsSecondaryRendering and bit.band(Flags, 1) ~= 0 then
				if IsSecondaryRendering then
					_CScript.S015815983420902845475680023498570398425146325(2)
				else
					_CScript.S015815983420902845475680023498570398425146325(1)
				end

				if modeSpectator then
					_EngineFuncs[281](Vector4(Camera.T.x, Camera.T.y, Camera.T.z, 0.007))
					_FFILocalFuncs[96](Camera.K * 0.6)
				end

				_FFILocalFuncs[241](0)
				_FFILocalFuncs[178](RL_GetARENDER())
				_FFILocalFuncs[200](true, false)
				_CScript.S01541255087485613657120902349857039842514632527848(RL_GetACCUMRENDER())

				local UseOS = DynamicOsampling
				local V5 = Vector4(1, 1, 0, 0) * UseOS

				if ENABLE_INSTANCIATE_STEREO_X4_Local then
					V5 = Vector4(0.5 * UseOS, 0.5 * UseOS, 0, _CScript.S01100492263521379739287002349857039842().y * 0.5 * UseOS)
				end

				_CScript.S089301670716120038480552023498570398(5, V5)
				_CScript.S089301670716120038480552023498570398(6, Vector4(_CScript.S09231836102136961342571202349857039(), 1 / DynamicOsampling))
				_CScript.S0891183274272391766701500234985703984(6, NoiseMap)

				local outlinecleanFactor = 1.08

				if StereoMode == 1 then
					_CScript.S01710711273451615355371802349857039(ProjM2, Camera2 * outlinecleanFactor, Stereo_X4)

					VwprtInPixels.x = VwprtInPixels.x * 2
					VwprtInPixels.z = VwprtInPixels.z * 2
				end

				if StereoMode ~= 2 then
					_FFILocalFuncs[176](VwprtInPixels * 1 / DynamicOsampling * UseOS)
					_FFILocalFuncs[173](false, false, false)
					_CScript.S0891183274272391766701500234985703984(5, RL_GetZRENDER())
					_CScript.S0144022757359343881487210234985703984(ProjM, Camera * outlinecleanFactor, WorldMat)
					_FFILocalFuncs[241](0)
					_CScript.S02071769971596940578820602349857039842514()
					_CScript.S01241184565433540774304202349857039842514(false)
					_CScript.S012312369855251847121323023498570398425146325(false)
					_EngineFuncs[316]()
					RENDER_OUTLINE(OutlineShader, 0 * Camera.K:Norm())
				end

				_CScript.S012312369855251847121323023498570398425146325(false)
				_EngineFuncs[316]()
				_FFILocalFuncs[173](false, false)
				_CScript.S02071769971596940578820602349857039842514()

				local viewport = nil

				if not IsSecondaryRendering then
					_CScript.S01641708550801850494754502349857039842514()

					viewport = VwprtInPixels * 1 / DynamicOsampling
				else
					_FFILocalFuncs[178](IsSecondaryRendering)

					local size = _CScript.S043300792042873622743434023498570(IsSecondaryRendering)
					viewport = Vector4(0, 0, size.x, size.y)
				end

				_FFILocalFuncs[195]()
				_CScript.S0891183274272391766701500234985703984(0, RL_GetARENDER())
				_CScript.S0173082592622400078466750234985703()
				_CScript.S0201042675899702849330190234985703984251()

				local VPText = Vwprt:Clone()

				if StereoMode == 1 then
					VPText = _FFILocalFuncs[211](VPText, Vector4(2, 1, 2, 1))
				end

				_CScript.S012011197771252570501030023498570(viewport, VPText, OutlineShaderEnd)
				_CScript.S02071769971596940578820602349857039842514()
				_CScript.S015815983420902845475680023498570398425146325(0)
			end
		end
	end
end
