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

AFTER_TRANSPARENCE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\AFTER_TRANSPARENCE.LUA")
BackgroundShader = _EngineFuncs[292]([[
#define COLOR vector1
#define CAMPOS vector3
#define CAMDIR vector2
#define EDGE_DETECTION_FACTOR vector0.x
#define NOISE_TILING vector0.z
#define TIME_S vector0.y
#define FBX_INDEX vector4.x
#define factorVNoise FBX_vector0.x

	float mask = FETCH_B(tx0, TexCoord).r;

	// noise
	float noise1 = FETCH3LOD_B(Volum0, WorldPos.xyz * 0.035 + TIME_S * CAMDIR.xyz * 0.9, 0).x;
	float noise = noise1;
	float4 R = 0.025 * noise * COLOR;

	// diags
	float timeS = TIME_S + FBX_INDEX * 0.01;
	float factor = cos(timeS % 4 + sin(timeS % 3));
	float factor2 = cos(2 * timeS % 2 - 0.5 * sin(timeS % 5 + 100));
	float noise2 = FETCH3LOD_B(Volum0, WorldPos.xyz * 0.0001 + timeS * 0.02, 0).x;
	noise2 = saturate(noise2 - 0.4);
	float diag = pow(saturate(sin(0.07 / NOISE_TILING * WorldPos.z + 10 * factor)), 10);
	float diag2 = pow(saturate(sin(0.04 / NOISE_TILING * WorldPos.z - 4 * factor2)), 10);
	float diag3 = pow(saturate(sin(0.4 / NOISE_TILING * WorldPos.z - 20 * timeS)), 2);

	R += (0.25 + 0.3 * noise2) * diag * COLOR * 0.1;
	R += (0.15 + 0.8 * noise2) * diag2 * COLOR * 0.1;
	R += (0.01 + 0.1 * noise2) * diag3 * COLOR * 0.1;
	mask = pow(mask, 2);
	R *= factorVNoise * mask;

	mask = pow(mask, 5);
	R += 0.25 * mask * COLOR;
	
	// AA
	float epsilon = 0.025;
	float L = smoothstep(0, 1, min(TexCoord.x / epsilon, 1));
	float B = smoothstep(0, 1, min(TexCoord.y / epsilon, 1));
	float Ri = smoothstep(0, 1, min((1 - TexCoord.x) / epsilon, 1));
	float T = smoothstep(0, 1, min((1 - TexCoord.y) / epsilon, 1));
	float AA = L * B * Ri * T;
	R *= AA;

	R.rgb += COLOR * FBX_vector0.y;

	RETURN(R);
]])

function PreloadHologram()
	Radial = MEDIA_Preload("./DATA/Assets/Props/Tvscreen/Radial.png")
end

function ApplyHologramOn(Params)
	local bckScene = Params.BackgroundSceneIDX
	local bckObject = Params.BackgroundObjectIDX
	local overlayScene = Params.OverlaySceneIDX
	local overlayObject = Params.OverlayObjectIDX
	local mask = Params.Mask or Radial
	local backgroundOffset = Params.BackgroundOffset or 0

	if bckScene then
		_FFILocalFuncs[105](bckScene, bckObject, 0)

		local hologramShaderRef = _EngineFuncs[357](AFTER_TRANSPARENCE, "GetHologramShader")

		_CScript.S08620667089072943714790102349857039842514632527(bckScene, bckObject, BackgroundShader, hologramShaderRef)
		_CScript.S09141530780898188106153502349857039842514632(bckScene, bckObject, 0, 0, mask)

		local verticalNoiseFactor = Params.VerticalNoiseFactor or 1

		_FFILocalFuncs[213](bckScene, bckObject, 0, Vector4(verticalNoiseFactor, backgroundOffset, 0, 0))
	end

	if overlayScene then
		_FFILocalFuncs[105](overlayScene, overlayObject, 0)

		local txt = Params.Texture

		_CScript.S09141530780898188106153502349857039842514632(overlayScene, overlayObject, 0, 0, txt)
	end
end

function SetHologramTexture(OverlayScene, OverlayObject, Texture)
	_CScript.S09141530780898188106153502349857039842514632(OverlayScene, OverlayObject, 0, 0, Texture)
end

function RenderHologram(BackgroundScene, OverlayScene, _Scale, _AlphaMult, _BackgroundFactor, _GammaPow)
	_Scale = _Scale or 1
	_BackgroundFactor = _BackgroundFactor or 1

	if BackgroundScene then
		local color = Vector4(0.2, 0.4, 1, 1) * 0.25 * _BackgroundFactor
		color.w = 0.5

		AddFBXToScene_Hologram(BackgroundScene, color, 1.25, nil, 2 * _Scale, nil, _CScript.S03770792633994897650922102349857039842514())
	end

	if OverlayScene then
		AddFBXToScene_Pre_UI_Transparency(OverlayScene, 2, 1.3, _AlphaMult, _GammaPow)
	end
end
