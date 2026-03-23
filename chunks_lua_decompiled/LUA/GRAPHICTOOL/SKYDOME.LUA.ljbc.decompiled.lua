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
dofile(".\\LUA\\TOOLS.LUA")

Percent = 50
Percent01 = Percent / 100
SKYDOME_REDUCTED_TARGET = _CScript.S04260337395015127791801002349857("W:%VR" .. tostring(Percent) .. " H:%VR" .. tostring(Percent) .. " B:4 T:4 Z:0 M:0 [SKYDOMREDUC] VOID")
MyShaderCOPYRAW_VWP = _EngineFuncs[292]([[
	float2 TCoord = TargetCoord * vector5.z;
	float4 R = FETCH_B(tx0,TCoord*vector5.xy);
	R.a = pow(saturate(R.r*4),2);
	RETURN(R);
	]])
SkyDomeShader = _EngineFuncs[292]([[
			
				float4		CAMERA	= vector0;
				float4		CAMERAK	= vector1;
				if (input.InstanceID & 1) 
				{
					CAMERA = cameraTRight;  
					CAMERAK = cameraKRight;  
				}
				else 
				{
					CAMERA = cameraTLeft; 	
					CAMERAK = cameraKLeft; 	
				}
			
				//RETURN(0.0);
/*			float3 camPos;
			if (input.InstanceID & 1) camPos = cameraTRight;  
			else discard;//camPos = cameraTLeft; 	*/
				
float4 			WORLDCOORD			;
float3 			CAMERADIRECTION			;


				float2 TCoord = TargetCoord / vector5.z;
				float ZDepth = -FETCH_B(tx0,TCoord*vector5.xy ).x * vector7.x;
				if (ZDepth > 0.1) return 1;
				//RETURN(TargetCoord);
				float4 World = (WorldPos-CAMERA); // Give direction
				World.w = 0;
				World = normalize(World);


				float4 Color = float4(0.4,0.25,0.2,0) * 1.0*(1.0-EARTHCENTER.w);
				float Profondeur;
				float AverageDensity;
				float AtmosMax = vector3.w;
				float AtmosMin = 0;
				float DepthMax = AtmosMax*1.0 ;

				if (ZDepth == 0)
				{
					Profondeur = -1000000000;
					WORLDCOORD = normalize(World/dot(World.xyz,CAMERAK.xyz));
				} else
				{
					Profondeur  = rcp(ZDepth);
					WORLDCOORD = World/dot(World.xyz,CAMERAK.xyz);
				}
				if (abs(Profondeur) < 100) // Early out when depth is not enough.
					return 0;
				WORLDCOORD =(CAMERA + WORLDCOORD * Profondeur);
				WORLDCOORD.w = 0;
				//RETURN(cos(WORLDCOORD*0.01));

				float RealDTCam = length((WORLDCOORD - CAMERA).xyz);
				CAMERADIRECTION = ((WORLDCOORD - CAMERA).xyz) / RealDTCam;
				float4 BaskColor = 0;
				float Sun = 0;
				if (ZDepth == 0)
				{
					BaskColor = 0*float4(FETCH3_B(Cub0,CAMERADIRECTION.yzx).xyz,1) * 0.125;


					float SunDot = (dot(SUNDIR.xyz,CAMERADIRECTION));
					Sun  =pow(max(SunDot,0)*1.0,800000)*0;
					/*Sun  +=pow(max(SunDot,0)*1.0,50)  * 0.01;
					Sun  +=pow(max(SunDot,0)*1.0,100)  * 0.01;
					Sun  +=pow(max(SunDot,0)*1.0,200)  * 0.01;//*/

					//Sun = 0;
					//RETURN(Sun);

#define HDR_MULTIPLICATOR 0.25

					BaskColor*= 0.5*HDR_MULTIPLICATOR;
					BaskColor += Sun * 10000000;
				}


				float PercentageToSace = (CAMERA.z - AtmosMin) / (AtmosMax-AtmosMin);
				BaskColor *= max(min(PercentageToSace,1.0),0) * 0.25;

				float3 CLOSESTPOINT = dot(CAMERADIRECTION,(EARTHCENTER-CAMERA).xyz) * CAMERADIRECTION + CAMERA.xyz ;
				BaskColor.a += 1.0-HDR_MULTIPLICATOR*1;
				if (length(CLOSESTPOINT-EARTHCENTER) > EARTHRADIUS + AtmosMax) RETURN(0);
				CLOSESTPOINT-=EARTHCENTER.xyz;

				float HalfDist = sqrt((EARTHRADIUS+AtmosMax)*(EARTHRADIUS+AtmosMax)-dot(CLOSESTPOINT,CLOSESTPOINT));

				#define CLOUDZFACTOR 0.5
				float HalfDistCloud = ((EARTHRADIUS+AtmosMax*CLOUDZFACTOR)*(EARTHRADIUS+AtmosMax*CLOUDZFACTOR)-dot(CLOSESTPOINT,CLOSESTPOINT));
				CLOSESTPOINT+=EARTHCENTER.xyz;

				float3 p1,p2,p3;

				p3 = CLOSESTPOINT+CAMERADIRECTION*HalfDist;;
				p2 = CLOSESTPOINT;
				p1 = CLOSESTPOINT-CAMERADIRECTION*HalfDist;
								//

				float CoudDensity = 0;

				#ifdef CLOUDS
				if (HalfDistCloud > 0)
				{
					HalfDistCloud = sqrt(HalfDistCloud);
					float HDC1 = 1;
					if (CAMERA.z > AtmosMax*CLOUDZFACTOR) HDC1 *= -1.0;
					float3 pCloudNear = CLOSESTPOINT+CAMERADIRECTION*HalfDistCloud*HDC1;
					float CloudDistanceToCam = dot((pCloudNear-CAMERA).xyz,CAMERADIRECTION.xyz);
					if (dot((pCloudNear-WORLDCOORD).xyz,CAMERADIRECTION.xyz) < 0)
					if (CloudDistanceToCam > 0)
					{

						CoudDensity = (terrain2( pCloudNear.xy*float2(0.0000015,0.000003)*0.35*2  ));
						float ArteF = clamp((terrain2( pCloudNear.xy*float2(0.0000015*5,0.000001*5)*2.025*2 )),0,1);
						//if (pCloudNear.z < 0) CoudDensity = 0;
						CoudDensity -= 0.1 + ArteF*1.1;
						CoudDensity *= 1.2;

						CoudDensity = clamp(CoudDensity,0,1);
						 CoudDensity *= min(CloudDistanceToCam* 0.0001,1) ;

					}
				}
				#endif


				/*------------------------------------------------------------------
				----------- SUN !!! --------------------------------------------
				------------------------------------------------------------------*/
				float EarthShade=0;
				float DotDetphtSun = dot(WORLDCOORD.xyz-EARTHCENTER.xyz,SUNDIR.xyz);
				float3 CAMERA2 = CAMERA-EARTHCENTER;
/*				float DotCamSun = dot(CAMERA2,SUNDIR.xyz);
				float DotCamSunDir = dot(CAMERADIRECTION.xyz,SUNDIR.xyz);
				if ((DotCamSun < 0) ) CAMERA2 -= CAMERADIRECTION * (DotCamSun/DotCamSunDir);
				if ((DotDetphtSun < 0) ) WORLDCOORD.xyz -= CAMERADIRECTION * (DotDetphtSun/DotCamSunDir);*/
				EarthShade = -DotDetphtSun * 0.0000002 *HDR_MULTIPLICATOR;
				EarthShade = clamp(EarthShade,0,0.9);

				CAMERA2+=EARTHCENTER;


				if (dot((p3-WORLDCOORD).xyz,CAMERADIRECTION) > 0) p3 = WORLDCOORD;
				if (dot((p2-WORLDCOORD).xyz,CAMERADIRECTION) > 0) p2 = WORLDCOORD;
				if (dot((p1-WORLDCOORD).xyz,CAMERADIRECTION) > 0) RETURN(0);
				if (dot((p1-CAMERA2).xyz,CAMERADIRECTION) < 0) p1 = CAMERA2;
				if (dot((p2-CAMERA2).xyz,CAMERADIRECTION) < 0) p2 = CAMERA2;
				if (dot((p3-CAMERA2).xyz,CAMERADIRECTION) < 0) RETURN(0);//*/
#define MODE_SUPERNICE
#ifndef MODE_SUPERNICE
				float3 D1D2D3;
				D1D2D3.x = length((p1-EARTHCENTER).xyz);
				D1D2D3.y = length((p2-EARTHCENTER).xyz);
				D1D2D3.z = length((p3-EARTHCENTER).xyz);
				D1D2D3-=EARTHRADIUS + AtmosMax;
				D1D2D3*=1.0f/(AtmosMin-AtmosMax);
				float Integer =
					(
					length((p2-p1))* (D1D2D3.x+D1D2D3.y) +
					length((p3-p2))* (D1D2D3.y+D1D2D3.z))*0.5 * 0.000008*vector3.z + CoudDensity*4.05;

				float4 ResColor =  (1.0-pow(1.5,-Integer*1.0));//*0.000005;
				ResColor.b = (1.0-pow(1.5,-Integer*2.1));//*0.000005;
				ResColor.a = (1.0-pow(1.5,-Integer*1.2));//*0.000005;
				ResColor *= pow(ResColor,1.2);
				float4 Mul = 1;
				Mul.a = 1;
				Mul.rgb *= (0.0+HDR_MULTIPLICATOR)*0.5;

				float4 vShadow = mul(m0,float4(p3,1));
				vShadow *= 1.0f / vShadow.w;
				float DensR = 1;
				float2 ShadowCoordText = (float2(vShadow.x,vShadow.y) + 1.0f) * 0.5f;
				float Z;
				Z =  1.0-(vShadow.z + 1.0) *0.5;
				Z -= (FETCH_B(tx1,ShadowCoordText).x);
				Z -= 0.001;
				DensR = min(max(DensR - Z * 1000,0),1);
				//if (Z > 0.001) discard;
				//*/
				float4 toto = (ResColor*Mul+BaskColor)*DensR;
				RETURN(toto);
#else

				float4 IntGR;
				IntGR.xyz = in_scatter(
					(p1-EARTHCENTER).xyz ,
					CAMERADIRECTION.xyz ,
					SUNDIR.xyz ,
					float2(0,dot(CAMERADIRECTION.xyz,p3-p1)),
					EARTHCENTER)*(0.0+HDR_MULTIPLICATOR)*2.0;
				IntGR.a = EarthShade * 1+ dot(IntGR.xyz,0.8);// + pow(dot(IntGR,(float3)0.3333),1)*1;
				float4 R111 = max(IntGR*0.25+1*BaskColor,0) ;
				R111.rgb = R111.rgb * vector7.w;
				RETURN(R111);
				#endif
				]], [[

#define vec2 float2
#define vec3 float3
#define fract frac
#define mat2 float2x2
#define PITCH 31.0
float rand( float n )
{
	return (fract(sin(n*1.0)*105324.78463));
}

vec3 noised( in vec2 x )
{

 //return vec3(cos(x.x),cos(x.y),1);
    vec2 p = floor(x);
    vec2 f = fract(x);

    //vec2 u = f*f*(3.0-2.0*f);
	vec2 u = f*f*f*(f*(f*6.0f-15.0f)+10.0f);


    float n = p.x + p.y*PITCH;

    float a = rand(n+  0.0);
    float b = rand(n+  1.0);
    float c = rand(n+ PITCH);
    float d = rand(n+ PITCH + 1);


	return (vec3(
		a+(b-a)*u.x+(c-a)*u.y+(a-b-c+d)*u.x*u.y,
		30.0*f*f*(f*(f-2.0)+1.0)*(vec2(b-a,c-a)+(a-b-c+d)*u.yx)));

}//*/

float terrain2( in vec2 x )
{
	 mat2 m2 = mat2(1.6,-1.2,1.2,1.6) * 1.0;
//	 mat2 m2 = mat2(2,0,0,2);
	vec2  p = x * 2;
    float a = 0.0;
    float b = 1.0;
	vec2  d = vec2(0.0,0.0);
	float ErosF = 0.0;
    for(int i=0;i<7; i++)
    {
        vec3 n = (noised(p));
        d += n.yz;
        a += b*n.x/(1.0+ErosF*dot(d,d)) - 0.0;
		b *= 0.5;
        p=mul(m2,p);
		ErosF *= 1.00;
    }
    return a;
}

]] .. [[
				#define 		CLOUDS
				#define 		SUN

				#define 		EARTHCENTER			vector2
				#define 		EARTHRADIUS			(vector3.x)
				#define 		EARTHRADIUS_OUTTER	(EARTHRADIUS + vector3.w)
				#define 		SUNDIR				vector6

				// Written by GLtracy

				// math const
				#define PI ( 3.14159265359)
				#define MAX  1000000.0

				// scatter const
				#define K_R   0.16
				#define K_M   0.00025
				#define E     10.3 						// light intensity
				//#define C_R   float3( 0.15, 0.5, 0.9 ) 	// 1 / wavelength ^ 4
				#define C_R   vector4.xyz 	// 1 / wavelength ^ 4
				
				#define G_M   -0.85					// Mie g

				#define R  			(EARTHRADIUS_OUTTER*1.0)
				#define R_INNER  	(EARTHRADIUS )
				#define SCALE_H  (14.0 / ( R - R_INNER ))
				#define SCALE_L  (4.0 / ( R - R_INNER ))

				#define NUM_OUT_SCATTER  5
				#define  NUM_IN_SCATTER  5

				#define FNUM_OUT_SCATTER  float(NUM_OUT_SCATTER)
				#define  FNUM_IN_SCATTER  float(NUM_IN_SCATTER)

				// ray intersects sphere
				// e = -b +/- sqrt( b^2 - c )
				float2 ray_vs_sphere( float3 p, float3 dir, float r ) {
					float b = dot( p, dir );
					float c = dot( p, p ) - r * r;

					float d = b * b - c;
					if ( d < 0.0 ) {
						return float2( MAX, -MAX );
					}
					d = sqrt( d );

					return float2( -b - d, -b + d );
				}

				// Mie
				// g : ( -0.75, -0.999 )
				//      3 * ( 1 - g^2 )               1 + c^2
				// F = ----------------- * -------------------------------
				//      2 * ( 2 + g^2 )     ( 1 + g^2 - 2 * g * c )^(3/2)
				float phase_mie( float g, float c, float cc ) {
					float gg = g * g;

					float a = ( 1.0 - gg ) * ( 1.0 + cc );
					float b = 1.0 + gg - 2.0 * g * c;
					b = pow( b , 3.0/2.0);

					return 1.5 * a / b;
				}

				// Reyleigh
				// g : 0
				// F = 3/4 * ( 1 + c^2 )
				#define phase_reyleigh( cc ) ( 0.75 * ( 1.0 + cc ))

				#define density( p ) (exp( -( length( p ) - R_INNER ) * SCALE_H ))

				float optic( float3 p, float3 q ) {
					float3 step = ( q - p ) / FNUM_OUT_SCATTER;
					float3 v = p + step * 0.5;
					float sum = 0.0;
					for ( int i = 0; i < NUM_OUT_SCATTER; i++ ) {
						sum += density( v );
						v += step;
					}
					sum *= length( step ) * SCALE_L;

					return sum;
				}

				float3 in_scatter( float3 o, float3 dir,  float3 l , float2 e ,float3 EARTHCENTER) {

					//float2 f = ray_vs_sphere( o, dir, R_INNER );

					float len = 1.0*( e.y - e.x ) / FNUM_IN_SCATTER;
					float3 step = dir * len;
					float3 p = o + dir * e.x;
					float3 v = p + dir * ( len * 0.5 );

					float3 sum =  0.0 ;
					for ( int i = 0; i < NUM_IN_SCATTER; i++ ) {
						float2 f = ray_vs_sphere( v, l, R );
						float3 u = v + l * f.y;

						float n = ( optic( p, v ) + optic( v, u ) ) * ( PI * 4.0 );
						float3 DensR =  0.0 ;
						DensR =  density( v ) * exp( -n * ( K_R * C_R + K_M ) );

						// ShadowMap
/*						float4 vShadow = mul(m0,float4(v+EARTHCENTER,1));
						vShadow *= 1.0f / vShadow.w;
						float2 ShadowCoordText = (float2(vShadow.x,vShadow.y) + 1.0f) * 0.5f;
						float Z;
						Z =  1.0-(vShadow.z + 1.0) *0.5;
						Z -= (FETCHLOD_B(tx1,ShadowCoordText,0).x);
						Z -= 0.001;
						DensR *= min(max(DensR - Z * 1000,0.0),1);*/


						sum +=  DensR;
						v += step;
					}
					sum *= len * SCALE_L;
					//sum.x = 0;

					float c  = dot( dir, -l );
					float cc = c * c;

					return sum * ( K_R * C_R * phase_reyleigh( cc ) + K_M * phase_mie( G_M, c, cc ) ) * E;
				}


				]])

function OVERRIDE_TEST(SKYDOME_ATM_DENSITY, SKYDOME_ATM_SIZE, SPHERE_Radius)
	OVERRIDE_SPhere_ParramTEST = true
	OVERRIDE_SKYDOME_ATM_DENSITY = SKYDOME_ATM_DENSITY
	OVERRIDE_SKYDOME_ATM_SIZE = SKYDOME_ATM_SIZE
	OVERRIDE_SPHERE_Radius = SPHERE_Radius
end

function SkyDome(ScreenViewport, CamemraMatrix, SphereCenter, DynamicOsampling, SunDir, Focale, WorldScale_NearFar, SPHERE_Radius, SKYDOME_ATM_DENSITY, SKYDOME_ATM_SIZE, SKYDOME_ATM_COLOR, ZRENDER, CubeMapSky, RENDER_TARGET)
	_CScript.S0167054426215364986506080234985703984251("SkyDome1")

	local GMul = 10

	if OVERRIDE_SPhere_ParramTEST then
		SKYDOME_ATM_DENSITY = OVERRIDE_SKYDOME_ATM_DENSITY
		SKYDOME_ATM_SIZE = OVERRIDE_SKYDOME_ATM_SIZE
		SPHERE_Radius = OVERRIDE_SPHERE_Radius
		SphereCenter.x = CamemraMatrix.T.x
		SphereCenter.y = CamemraMatrix.T.y
		SphereCenter.z = -SPHERE_Radius
	end

	local FRAMBUFSIZEG = _CScript.S043300792042873622743434023498570(RENDER_TARGET)
	local Viewport = Vector4(ScreenViewport.x * FRAMBUFSIZEG.x, ScreenViewport.y * FRAMBUFSIZEG.y, ScreenViewport.z * FRAMBUFSIZEG.x, ScreenViewport.w * FRAMBUFSIZEG.y)
	ProjM = Focale

	_FFILocalFuncs[176](Viewport)
	_CScript.S0144022757359343881487210234985703984(ProjM, CamemraMatrix, Matrix())
	_FFILocalFuncs[176](Viewport)
	_FFILocalFuncs[173](false, false)
	_CScript.S0891183274272391766701500234985703984(0, ZRENDER)
	_FFILocalFuncs[109](0, CubeMapSky)
	_CScript.S089301670716120038480552023498570398(0, CamemraMatrix.T)
	_CScript.S089301670716120038480552023498570398(1, CamemraMatrix.K)

	SPHERE_RadiusLoca = SPHERE_Radius * 0.99

	if SPHERE_RadiusLoca == 0 then
		SPHERE_RadiusLoca = 10000000
	end

	_CScript.S089301670716120038480552023498570398(2, Vector4(SphereCenter.x, SphereCenter.y, SphereCenter.z, SPHERE_RadiusLoca))
	_CScript.S089301670716120038480552023498570398(3, Vector4(SPHERE_RadiusLoca, CamemraMatrix.T.z, SKYDOME_ATM_DENSITY, SKYDOME_ATM_SIZE))
	_CScript.S089301670716120038480552023498570398(4, SKYDOME_ATM_COLOR)

	local ZBUFSIZE = _CScript.S043300792042873622743434023498570(ZRENDER)

	_CScript.S089301670716120038480552023498570398(5, Vector4(1 / ZBUFSIZE.x, 1 / ZBUFSIZE.y, Percent01, 0))

	SunDir2 = SunDir:Clone()

	SunDir2:Normalize()
	_CScript.S089301670716120038480552023498570398(6, SunDir2)
	_CScript.S089301670716120038480552023498570398(7, Vector4(1 / CamemraMatrix.K:SqrNorm(), 0, 0, math.sqrt(DynamicOsampling) * SKYDOME_ATM_DENSITY))
	_CScript.S0144022757359343881487210234985703984(ProjM, CamemraMatrix, Matrix())
	_FFILocalFuncs[176](Viewport)

	Fy = (Viewport.w - Viewport.y) / (Viewport.z - Viewport.x)

	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[178](SKYDOME_REDUCTED_TARGET)
	_FFILocalFuncs[176](Viewport * Percent01)
	_EngineFuncs[317]()

	local BoxMat = Matrix() * 10000
	BoxMat.I = BoxMat.I * -1
	BoxMat.T = CamemraMatrix.T * 1

	_CScript.S00710207675048437432248402349(BoxMat, SkyDomeShader)
	_CScript.S00811662285112949213103702349857039842()
	_CScript.S0167054426215364986506080234985703984251("SkyDome2")
	_FFILocalFuncs[178](RENDER_TARGET)
	_FFILocalFuncs[176](Viewport)
	_CScript.S0206177247218623581130830234985703984251463252784()
	_CScript.S0891183274272391766701500234985703984(0, SKYDOME_REDUCTED_TARGET)
	_CScript.S089301670716120038480552023498570398(0, ScreenViewport)

	local SKBBUFSIZE = _CScript.S043300792042873622743434023498570(SKYDOME_REDUCTED_TARGET)

	_CScript.S089301670716120038480552023498570398(5, Vector4(1 / SKBBUFSIZE.x, 1 / SKBBUFSIZE.y, Percent01, 0))
	_CScript.S00710207675048437432248402349(BoxMat, MyShaderCOPYRAW_VWP)
	_CScript.S00811662285112949213103702349857039842()
end

function SkyDome_BAG(VIEWPORTBAG, SunDir, SpherifyParam, SPHERE_Radius, Atmosphere_SecondPass, SKYDOME_ATM_DENSITY, SKYDOME_ATM_SIZE, SKYDOME_ATM_COLOR, BACKEDBACKGROUND)
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	local ZRENDER = RL_GetZRENDER()
	local ACCUMRENDER = RL_GetACCUMRENDER()
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if StereoMode == 1 then
			_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

			Vwprt.x = Vwprt.x * 2
			Vwprt.z = Vwprt.z * 2
		end

		if StereoMode ~= 2 then
			_CScript.S016109674915421321626244023498570398425146325(UAAX, UAAY)
			SkyDome(Vwprt, Camera, SpherifyParam, DynamicOsampling, SunDir, ProjM, 1, SPHERE_Radius * 0.985, SKYDOME_ATM_DENSITY, SKYDOME_ATM_SIZE, SKYDOME_ATM_COLOR, ZRENDER, BACKEDBACKGROUND, ACCUMRENDER)

			if Atmosphere_SecondPass > 1 then
				SkyDome(Vwprt, Camera, SpherifyParam, DynamicOsampling, SunDir, ProjM, 1, SPHERE_Radius * 0.985, SKYDOME_ATM_DENSITY * 0.5, SKYDOME_ATM_SIZE * Atmosphere_SecondPass, SKYDOME_ATM_COLOR, ZRENDER, BACKEDBACKGROUND, ACCUMRENDER)
			end
		end

		if StereoMode == 1 then
			_CScript.S0173082592622400078466750234985703()
		end
	end
end
