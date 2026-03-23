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

dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")

local BackgroundShader = _EngineFuncs[292]([[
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

	RETURN(R);
]])
local MAN_GAME = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
local MAN_CARD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_CARD.LUA")
local AFTER_TRANSPARENCE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\AFTER_TRANSPARENCE.LUA")

function PreloadAI(object)
	this = object
	LoadingTexture = MEDIA_Preload("./DATA/Assets/FX/LoadingNew.png")
	EmptyTexture = MEDIA_Preload("./DATA/Assets/TextureBank/Kits_FX/Basics/Black.png")

	if this.TextureSequence then
		TextureSequenceIndex = {}
		NbSequence = 0

		for _, textureName in ipairs(this.TextureSequence) do
			table.insert(TextureSequenceIndex, MEDIA_Preload(textureName))

			NbSequence = NbSequence + 1
		end
	elseif this.PlayerCard then
		OverlayScene = MEDIA_Preload("./DATA/Assets/Props/Tvscreen/CardScreenHologramBackground.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "_OVERLAY] UNIC")
		BackgroundScene = MEDIA_Preload("./DATA/Assets/Props/Tvscreen/CardScreenHologramBackground.FBX[" .. _CScript.S03770792633994897650922102349857039842514() .. "_BACKGROUND] UNIC")
		Radial = MEDIA_Preload("./DATA/Assets/Props/Tvscreen/Radial.png")
	end
end

function InitAI(object)
	this = object
	this.Restitution = this.Restitution or 0.8

	if this.SelfIllum then
		_CScript.S0863045077501208287361270234985703984251(this.SceneMediaIndex, 3, Vector4(0, 0, 0, this.SelfIllum))
	end

	this.TextureToReplace = this.TextureToReplace or "./DATA/Assets/TextureBank/Specific/TvScreen/tvscreen_basecolor.png"
	TextureToReplaceIndex = _CScript.S04260337395015127791801002349857(this.TextureToReplace)

	InitMotion(true, true)

	if this.ObjectLight then
		ObjectLightRank = _EngineFuncs[272](this.SceneMediaIndex, this.ObjectLight)
	end

	if this.TextureSequence then
		TimeLeft = 0
		SequenceIndex = 0

		_EngineFuncs[377](100, "UpdateAI")
	elseif this.PlayerCard then
		_EngineFuncs[377](245, "OnPlayerConnect")
		_EngineFuncs[377](268, "OnPlayerDisconnect")
		AddInput("AllReady", OnMMStop)
		AddInput("NotReady", OnMMStart)

		NoPlayerTexture = MatchmakingTexture
		BackgroundIDX = _EngineFuncs[272](BackgroundScene, "Background")
		OverlayIDX = _EngineFuncs[272](OverlayScene, "Background")

		_FFILocalFuncs[105](BackgroundScene, BackgroundIDX, 0)
		_FFILocalFuncs[105](OverlayScene, OverlayIDX, 0)

		local hologramShaderRef = _EngineFuncs[357](AFTER_TRANSPARENCE, "GetHologramShader")

		_CScript.S08620667089072943714790102349857039842514632527(BackgroundScene, BackgroundIDX, BackgroundShader, hologramShaderRef)
		_CScript.S09141530780898188106153502349857039842514632(BackgroundScene, BackgroundIDX, 0, 0, Radial)
		_FFILocalFuncs[213](BackgroundScene, BackgroundIDX, 0, Vector4(0.9, 0, 0, 0))

		local tvMat = _EngineFuncs[285](this.SceneMediaIndex, this.Object)
		Scale = Scale or _FFILocalFuncs[119](tvMat).x

		_EngineFuncs[377](100, "UpdateAI")
		AddInput("MatchmakingTextures", OnMatchmakingTextures, "reference")
	end
end

function OnMatchmakingTextures(lua)
	MatchmakingTexturesLUA = lua

	_EngineFuncs[356](MatchmakingTexturesLUA, "RegisterCallbackTextureChanged", "OnTextureChanged", this.PlayerCard, _CScript.S03770792633994897650922102349857039842514())
end

function OnTextureChanged(TextureID)
	_CScript.S09141530780898188106153502349857039842514632(OverlayScene, OverlayIDX, 0, 0, TextureID)
end

function OnMMStart()
	NoPlayerTexture = MatchmakingTexture

	if not DisplayCard then
		_CScript.S0850075043617289165064050234985703984251(this.SceneMediaIndex, TextureToReplaceIndex, NoPlayerTexture)
		_CScript.S09141530780898188106153502349857039842514632(OverlayScene, OverlayIDX, 0, 0, NoPlayerTexture)
	end
end

function OnMMStop()
	NoPlayerTexture = EmptyTexture

	if not DisplayCard then
		_CScript.S0850075043617289165064050234985703984251(this.SceneMediaIndex, TextureToReplaceIndex, NoPlayerTexture)
		_CScript.S09141530780898188106153502349857039842514632(OverlayScene, OverlayIDX, 0, 0, NoPlayerTexture)
	end
end

function OnPlayerConnect(peer)
	if this.PlayerCard == peer then
		_FFILocalFuncs[213](this.SceneMediaIndex, this.Object, 3, Vector4(0, 0, 0, 0.04))

		if ObjectLightRank then
			_FFILocalFuncs[213](this.SceneMediaIndex, ObjectLightRank, 3, Vector4(0, 0, 0, 0.04))
		end

		DisplayCard = true
	end
end

function OnPlayerDisconnect(peer)
	if this.PlayerCard == peer then
		_FFILocalFuncs[213](this.SceneMediaIndex, this.Object, 3, Vector4(0, 0, 0, 0))

		if ObjectLightRank then
			_FFILocalFuncs[213](this.SceneMediaIndex, ObjectLightRank, 3, Vector4(0, 0, 0, 0))
		end

		DisplayCard = false
	end
end

function UpdateAI()
	if this.TextureSequence then
		TimeLeft = TimeLeft - _CScript.S0920048163272665575829650234985703984()

		if TimeLeft <= 0 then
			TimeLeft = TimeLeft + 3000
			SequenceIndex = SequenceIndex % NbSequence + 1

			_CScript.S0850075043617289165064050234985703984251(this.SceneMediaIndex, TextureToReplaceIndex, TextureSequenceIndex[SequenceIndex])
		end
	elseif this.PlayerCard then
		local tvMat = _EngineFuncs[285](this.SceneMediaIndex, this.Object)

		_CScript.S08550122798525662615856702349857039842514(BackgroundScene, BackgroundIDX, tvMat)
		AddFBXToScene_Hologram(BackgroundScene, Vector4(0.2, 0.4, 1, 2) * 0.25, 1.25, nil, 2 * Scale, nil, _CScript.S03770792633994897650922102349857039842514())
		_CScript.S08550122798525662615856702349857039842514(OverlayScene, OverlayIDX, tvMat)
		AddFBXToScene_Pre_UI_Transparency(OverlayScene, 1, 1, 0, 1)
	end
end

function DrawEditor()
	local myMatrix = _EngineFuncs[285](this.SceneMediaIndex, this.Object)
	local cam = _EngineFuncs[352](this.World, 10)
	local dist = (cam.T - myMatrix.T):Norm()
	local textPos = myMatrix.T:Clone()
	textPos.w = math.max(0.5, 1000 / dist)

	Draw2DText(textPos, "Up", Vector4(1, 1, 1, 1), false, Vector4(0))
	RenderDebugVector(myMatrix.T, 100 * myMatrix.I, Vector4(1, 0, 0, 1))
end
