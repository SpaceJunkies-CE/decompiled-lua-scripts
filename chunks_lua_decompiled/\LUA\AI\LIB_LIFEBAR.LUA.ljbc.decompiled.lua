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

local Lifebar_MaxChunkCount = 24
local LifebarTextureSize = 512
local InfiniteSymbol = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/HUD/Infinite.png")
local IDX = 0
local Lifebar_MainShaderBase = [[
#define WIDTH 0.95
#define HEIGHT 0.1
#define TOP 0.55
float LEFT = (1 - WIDTH) * 0.5;

#define ANTIALIAS 0.003

float LIFEWIDTH = vector0.x * WIDTH;
float ARMORWIDTH = vector0.y * WIDTH;
float EMPTYWIDTH = WIDTH - LIFEWIDTH - ARMORWIDTH;

float4 R = 0;
float2 TXC = TexCoord;

float INVINCIBLE_FACTOR = vector2.w;
#define INVINCIBLE_COLOR float4(1, 0.01, 0.0, 1)
	float4 invincibleColor = DrawQuad(LEFT, TOP, WIDTH, HEIGHT, TXC, ANTIALIAS) * INVINCIBLE_COLOR;
	invincibleColor.rgb *= INVINCIBLE_FACTOR;
	R = invincibleColor;

#define GRADIENT_SIZE vector0.z
	float2 txc = TexCoord.yx;
	txc.y -= LEFT;
	txc.y /= WIDTH;
	float CHUNK_COUNT = vector0.w;
	txc.y *= CHUNK_COUNT;
	float currentChunkIDX = floor(txc.y);
	float2 txc2 = float2((currentChunkIDX + 0.5) / GRADIENT_SIZE, 0.5);
	float2 chunkState = saturate(FETCH_P(tx1, txc2)).rg;

	float chunkState_heal = chunkState.y;
	float top = (1 - TOP) * pow(chunkState_heal, 0.22) + TOP;
	float height = (1 - HEIGHT) * pow(chunkState_heal, 0.22) + HEIGHT;
	float FEEDBACK_RATIO = vector2.y;
	float height2 = FEEDBACK_RATIO * height;
	float top2 = top - (height - height2) * 0.49;
	float4 healbar = DrawQuad(LEFT, top2, WIDTH, height2, TXC, ANTIALIAS) * HEALCOLOR;
	healbar.rgb *= 8;
	float alpha = pow(1 - chunkState_heal, 4);

	float4 lifecolor = lerp(LIFECOLOR, HEALCOLOR, pow(1 - chunkState_heal, 0.5));
	float4 emptybar = DrawQuad(LEFT, TOP, WIDTH, HEIGHT, TXC, ANTIALIAS) * EMPTYCOLOR;
	float4 lifebar = DrawQuad(LEFT, TOP, LIFEWIDTH, HEIGHT, TXC, ANTIALIAS) * lifecolor;
	float4 armorbar = DrawQuad(LEFT + LIFEWIDTH, TOP, ARMORWIDTH, HEIGHT, TXC, ANTIALIAS) * ARMORCOLOR;

	float isInvincible = step(0.01, INVINCIBLE_FACTOR);
	//if (!isInvincible)
	{
		R = 0;
		R = 0;
		R = R + (1 - R.a) * lifebar;
		R = R + (1 - R.a) * armorbar;
		R = R + (1 - R.a) * emptybar;
		R = lerp(R, healbar, alpha);
	}

	float chunkState_damage = chunkState.x;
	top = (1 - TOP) * pow(chunkState_damage, 0.22) + TOP;
	height = (1 - HEIGHT) * pow(chunkState_damage, 0.22) + HEIGHT;
	height2 = FEEDBACK_RATIO * height;
	top2 = top - (height - height2) * 0.49;
	float4 damagebar = DrawQuad(LEFT, top2, WIDTH, height2, TXC, ANTIALIAS) * DAMAGECOLOR;
	damagebar.rgb *= 8;
	alpha = pow(1 - chunkState_damage, 4);

	//if (!isInvincible)
	{
		R = lerp(R, damagebar, alpha);
	}

	float4 chunkMask = FETCH_B(tx0, txc);
	R.a = chunkMask;

float ANIM_RATIO_LIFE = pow(saturate(1 - vector2.x), 0.8);
float ANIM_RATIO_ARMOR = pow(saturate(1 - vector2.z), 0.8);
#define COLOR_LEFT float4(0, 0, 1, 1)
#define COLOR_RIGHT float4(0, 0.3, 0.85, 1)
float4 color = lerp(COLOR_LEFT, COLOR_RIGHT, TXC.x) * 30;
	float4 fullFeedbackColor = color * ANIM_RATIO_LIFE + (1 - ANIM_RATIO_LIFE) * 1;
	R.rgb = R.rgb * (1 - lifebar) + R.rgb * lifebar * fullFeedbackColor;
	color = float4(10, 0, 0, 1);
	fullFeedbackColor = color * ANIM_RATIO_ARMOR + (1 - ANIM_RATIO_ARMOR) * 1;
	//if (!isInvincible)
	{
		R.rgb = R.rgb * (1 - armorbar) + R.rgb * armorbar * fullFeedbackColor;
	}

//#define ALPHA_MULT vector1.x
	R.rgb *= R.a;// * ALPHA_MULT;
	R.a = length(R.rgb) * 0.66;

	// cut edges
	float leftEdge = step(txc.y, LEFT);
	R = R * (1 - leftEdge) + leftEdge * 0;
	float rightEdge = step(LEFT + WIDTH, TexCoord.x);
	R = R * (1 - rightEdge) + rightEdge * 0;

	RETURN(R);
]]

dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

local lifecolor = "#define LIFECOLOR float4(" .. Vector4(1, 1, 1, 1).x .. "," .. Vector4(1, 1, 1, 1).y .. "," .. Vector4(1, 1, 1, 1).z .. "," .. Vector4(1, 1, 1, 1).w .. ")\n"
local armorcolor = "#define ARMORCOLOR float4(" .. Vector4(1, 0.6, 0, 1).x .. "," .. Vector4(1, 0.6, 0, 1).y .. "," .. Vector4(1, 0.6, 0, 1).z .. "," .. Vector4(1, 0.6, 0, 1).w .. ")\n"
local emptycolor = "#define EMPTYCOLOR float4(" .. Vector4(0.02, 0.02, 0.02, 1).x .. "," .. Vector4(0.02, 0.02, 0.02, 1).y .. "," .. Vector4(0.02, 0.02, 0.02, 1).z .. "," .. Vector4(0.02, 0.02, 0.02, 1).w .. ")\n"
local damagecolor = "#define DAMAGECOLOR float4(" .. Vector4(1, 0, 0, 1).x .. "," .. Vector4(1, 0, 0, 1).y .. "," .. Vector4(1, 0, 0, 1).z .. "," .. Vector4(1, 0, 0, 1).w .. ")\n"
local healcolor = "#define HEALCOLOR float4(" .. Vector4(0, 0, 1, 1).x .. "," .. Vector4(0, 0, 1, 1).y .. "," .. Vector4(0, 0, 1, 1).z .. "," .. Vector4(0, 0, 1, 1).w .. ")\n"
local header = lifecolor .. armorcolor .. emptycolor .. damagecolor .. healcolor
local Lifebar_MainShader = _EngineFuncs[292](header .. Lifebar_MainShaderBase, ShaderDrawQuadFunc)
local Lifebar_ChunkShader = _EngineFuncs[292]("\tRETURN(vector0);\n")
local Lifebar_BackgroundShader = _EngineFuncs[292]([[
#define COLOR float4(0, 0, 1, 1)
#define COLOR_LEFT float4(0, 0, 1, 1)
#define COLOR_RIGHT float4(0, 0.3, 0.85, 1)
#define ANTIALIAS 0.005
float WIDTH = 0.95;
float LEFT = (1 - WIDTH) * 0.5;
#define TOP 0.58
#define HEIGHT 0.16
#define INVINCIBLE_COLOR vector3

float ANIM_RATIO_LIFE = vector2.x;
float ANIM_RATIO_ARMOR = vector2.z;
float LIFE_RATIO = vector0.x * WIDTH;
float ARMOR_RATIO = vector0.y * WIDTH;
float INVINCIBLE_FACTOR = vector2.w;

	float2 TXC = TexCoord;
	float4 R = 0;

	// invincible feedback
	float leftInv = 0.005;
	float4 invincibleBar = DrawQuad(leftInv, TOP, 1 - 2 * leftInv, HEIGHT, TXC, ANTIALIAS);
	invincibleBar.rgb *= INVINCIBLE_COLOR;
	float cutW = 0.015;
	float cutH = 0.015;
	float4 cutbar = DrawQuad(0 + cutW, TOP - cutH, 1 - 2 * cutW, HEIGHT - 2 * cutH, TXC, ANTIALIAS);
	cutbar.rgb = 0;
	R = cutbar;
	R = R + (1 - R.a) * invincibleBar;

	// lifebar
	float isLife = step(TXC.x, LIFE_RATIO + LEFT);
	float isArmor = 1 - isLife;
	float animRatio = isLife * ANIM_RATIO_LIFE + isArmor * ANIM_RATIO_ARMOR;
	float4 color = isLife * lerp(COLOR_LEFT, COLOR_RIGHT, TXC.x) + isArmor * float4(0.5, 0.1, 0, 1);
	float left = LEFT + (isLife * 0 + isArmor * LIFE_RATIO);
	float width = isLife * LIFE_RATIO + isArmor * ARMOR_RATIO;
	float4 top = DrawQuad(left, 0.58, width, 0.02, TXC, ANTIALIAS) * color;
	float4 bottom = DrawQuad(left, 0.44, width, 0.02, TXC, ANTIALIAS) * color;
	
	top *= saturate(1 - animRatio);
	bottom *= saturate(1 - animRatio);
	float isInvincible = step(0.01, INVINCIBLE_FACTOR);
	if (!isInvincible)
	{
		R = 0;
		R = R + (1 - R.a) * top;
		R = R + (1 - R.a) * bottom;
	}

	R = saturate(R);
	R *= 10;

	RETURN(R);
]], ShaderDrawQuadFunc)
local LifebarChunkMask = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/HUD/LifebarChunkMask.png")
local QuadShader = _EngineFuncs[292]([[
	float4 R = FETCH_B(tx0, TexCoord);
	R.a = 0;
	RETURN(R);
]])

function LIFEBAR_LogOut(...)
	_EngineFuncs[345](1, "##C939[LIB_LIFEBAR]##C999 ", ...)
end

function CreateLifebarData()
	IDX = IDX + 1
	local data = {
		LifebarCurrent_ChunkCount = 20,
		UpdateChunksTimer = -1,
		Lifebar_RenderLifebar = false,
		LifebarTarget_LifeRatio = 1,
		IsLosingLife = false,
		Lifebar_RenderLifebarGradient = false,
		LifebarCurrent_LifeRatio = 0.99,
		Lifebar_MaxChunkCount = 0,
		UpdateChunkCount = false,
		PlayFullLifeFeedback = 1.1,
		LifebarTarget_ChunkCount = 20,
		InvincibleFactor = 0,
		LifebarTarget_ArmorRatio = 0,
		PlayFullArmorFeedback = 1.1,
		FeedbackRatio = 1,
		LifebarCurrent_ArmorRatio = 0,
		Lifebar_LifeRatio = 1,
		Lifebar_ArmorRatio = 0,
		TargetLifeArmorSum = 400,
		InvincibleFeedback = false,
		CurrentLifeArmorSum = 400,
		AnimSpeed = 1,
		MaxLife = 400,
		MaxArmor = 400,
		IDX = IDX,
		Lifebar_ChunkStates = {},
		Lifebar_Gradient = _CScript.S0425050575272361228949370234985703984251463("W:" .. Lifebar_MaxChunkCount .. " H:1 B:4 T:0 Z:0 S:0 M:0 C:FFFFFF00 [LIFEBAR_GRADIENT_" .. IDX .. "_" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID"),
		InvincibleColor = Vector4(0.1, 0.03, 0, 1),
		LifebarTexture = _CScript.S0425050575272361228949370234985703984251463("W:" .. LifebarTextureSize .. "H:" .. LifebarTextureSize .. " B:4 T:0 Z:0 S:0 M:1 C:0 [NEWLIFEBAR_" .. IDX .. "_" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	}

	for i = 1, Lifebar_MaxChunkCount do
		data.Lifebar_ChunkStates[i] = {
			Damage = 1.1,
			Heal = 1.1
		}
	end

	data.Lifebar_RenderLifebar = true

	return data
end

function DestroyLifebar(Data)
	if Data.Lifebar_Gradient then
		_EngineFuncs[296](Data.Lifebar_Gradient)
	end

	if Data.LifebarTexture then
		_EngineFuncs[296](Data.LifebarTexture)
	end
end

function SetMaxLifeArmor(Data, _MaxLife, _MaxArmor)
	Data.MaxLife = _MaxLife or 400
	Data.MaxArmor = _MaxArmor or 400
	Data.CurrentLifeArmorSum = Data.MaxLife
	Data.TargetLifeArmorSum = Data.MaxLife
	Data.Lifebar_MaxChunkCount = (Data.MaxLife + Data.MaxArmor) / 50

	if Data.Lifebar_Gradient then
		_EngineFuncs[296](Data.Lifebar_Gradient)
	end

	Data.Lifebar_Gradient = _CScript.S0425050575272361228949370234985703984251463("W:" .. Data.Lifebar_MaxChunkCount .. " H:1 B:4 T:0 Z:0 S:0 M:0 C:FFFFFF00 [LIFEBAR_GRADIENT_" .. Data.IDX .. "_" .. _CScript.S03770792633994897650922102349857039842514() .. "] VOID")
	Data.Lifebar_ChunkStates = {}
	local count = math.ceil(Data.Lifebar_MaxChunkCount)

	for i = 1, count do
		Data.Lifebar_ChunkStates[i] = {
			Damage = 1.1,
			Heal = 1.1
		}
	end

	Data.LifebarTarget_ChunkCount = Data.MaxLife / 50
	Data.LifebarCurrent_ChunkCount = Data.MaxLife / 50
	Data.Lifebar_RenderLifebar = true
	Data.Lifebar_RenderLifebarGradient = true
end

function SetLifebarDataRatio(Data, LifeRatio, ArmorRatio, IsLife, bNoAnim)
	ArmorRatio = ArmorRatio or 0
	ArmorRatio = math.min(math.max(0, ArmorRatio), 1)
	local min = 0.025

	if LifeRatio == 0 then
		min = 0
	end

	LifeRatio = math.min(math.max(0, math.max(min, LifeRatio)), 1)

	if IsLife == true and math_round(Data.LifebarCurrent_LifeRatio, 4) == 1 and math_round(LifeRatio, 4) == 1 then
		Data.ForcePlayFullLife = true
	end

	if IsLife == false and math_round(Data.LifebarCurrent_ArmorRatio, 4) == 1 and math_round(ArmorRatio, 4) == 1 then
		Data.ForcePlayFullArmor = true
	end

	local life = Data.MaxLife * LifeRatio
	local armor = Data.MaxArmor * ArmorRatio
	local sum = life + armor
	local total = math.max(sum, Data.MaxLife)
	Data.LifebarTarget_LifeRatio = LifeRatio
	Data.LifebarTarget_ArmorRatio = ArmorRatio
	Data.LifebarTarget_ChunkCount = total / 50
	local totalCurrent = Data.LifebarCurrent_LifeRatio + Data.LifebarCurrent_ArmorRatio
	local totalTarget = Data.LifebarTarget_LifeRatio + Data.LifebarTarget_ArmorRatio
	Data.AnimSpeed = math.min(math.max(0.5, math.abs(totalCurrent - totalTarget) * 3), 2.5)
	Data.NoAnim = bNoAnim
end

function SetInvincibleFeedback(Data, IsInvincible)
	if Data.InvincibleFeedback ~= IsInvincible then
		Data.InvincibleFeedback = IsInvincible
		Data.Lifebar_RenderLifebar = true
	end
end

function UpdateLifebarData(Data)
	if Data.NoAnim then
		Data.LifebarCurrent_LifeRatio = Data.LifebarTarget_LifeRatio
		Data.LifebarCurrent_ArmorRatio = Data.LifebarTarget_ArmorRatio
		Data.Lifebar_LifeRatio = Data.LifebarTarget_LifeRatio
		Data.Lifebar_ArmorRatio = Data.LifebarTarget_ArmorRatio
		Data.UpdateChunkCount = true
		Data.NoAnim = false
		Data.Lifebar_RenderLifebar = true
		local life = Data.MaxLife * math.min(math.max(0, Data.LifebarCurrent_LifeRatio), 1)
		local armor = Data.MaxArmor * math.min(math.max(0, Data.LifebarCurrent_ArmorRatio), 1)
		local sum = life + armor
		local total = math.max(sum, Data.MaxLife)
		Data.TargetLifeArmorSum = total
		Data.CurrentLifeArmorSum = Data.TargetLifeArmorSum
		Data.LifebarCurrent_ChunkCount = Data.LifebarTarget_ChunkCount

		return
	end

	if Data.LifebarCurrent_LifeRatio ~= Data.LifebarTarget_LifeRatio or Data.LifebarCurrent_ArmorRatio ~= Data.LifebarTarget_ArmorRatio then
		Data.Lifebar_RenderLifebar = true
	end

	local lifeBefore = math_round(Data.LifebarCurrent_LifeRatio * Data.MaxLife, 0)
	local armorBefore = math_round(Data.LifebarCurrent_ArmorRatio * Data.MaxArmor, 0)
	local totalBefore = math_round(Data.LifebarCurrent_LifeRatio * Data.MaxLife + Data.LifebarCurrent_ArmorRatio * Data.MaxArmor, 0)
	local chunkCountBefore = math.ceil(totalBefore / 50)
	local lifeChunkCountBefore = math.ceil(lifeBefore / 50)

	if Data.LifebarTarget_LifeRatio < Data.LifebarCurrent_LifeRatio then
		Data.LifebarCurrent_LifeRatio = math.max(Data.LifebarCurrent_LifeRatio - Data.AnimSpeed * _CScript.S0920048163272665575829650234985703984() * 0.001, Data.LifebarTarget_LifeRatio)
	elseif Data.LifebarCurrent_LifeRatio < Data.LifebarTarget_LifeRatio then
		Data.LifebarCurrent_LifeRatio = math.min(Data.LifebarCurrent_LifeRatio + Data.AnimSpeed * _CScript.S0920048163272665575829650234985703984() * 0.001, Data.LifebarTarget_LifeRatio)
	end

	if Data.LifebarTarget_ArmorRatio < Data.LifebarCurrent_ArmorRatio then
		Data.LifebarCurrent_ArmorRatio = math.max(Data.LifebarCurrent_ArmorRatio - Data.AnimSpeed * _CScript.S0920048163272665575829650234985703984() * 0.001, Data.LifebarTarget_ArmorRatio)
	elseif Data.LifebarCurrent_ArmorRatio < Data.LifebarTarget_ArmorRatio then
		Data.LifebarCurrent_ArmorRatio = math.min(Data.LifebarCurrent_ArmorRatio + Data.AnimSpeed * _CScript.S0920048163272665575829650234985703984() * 0.001, Data.LifebarTarget_ArmorRatio)
	end

	local lifeAfter = math_round(Data.LifebarCurrent_LifeRatio * Data.MaxLife, 0)
	local armorAfter = math_round(Data.LifebarCurrent_ArmorRatio * Data.MaxArmor, 0)
	local totalAfter = math_round(Data.LifebarCurrent_LifeRatio * Data.MaxLife + Data.LifebarCurrent_ArmorRatio * Data.MaxArmor, 0)
	local chunkCountAfter = math.ceil(totalAfter / 50)
	local lifeChunkCountAfter = math.ceil(lifeAfter / 50)
	local life = Data.MaxLife * math.min(math.max(0, Data.LifebarCurrent_LifeRatio), 1)
	local armor = Data.MaxArmor * math.min(math.max(0, Data.LifebarCurrent_ArmorRatio), 1)
	local sum = life + armor
	local total = math.max(sum, Data.MaxLife)

	if totalAfter < totalBefore then
		Data.IsLosingLife = true
		Data.UpdateChunkCount = false
	elseif totalAfter == totalBefore and Data.IsLosingLife then
		Data.IsLosingLife = false
		Data.UpdateChunksTimer = 650
	else
		Data.TargetLifeArmorSum = total
	end

	if Data.UpdateChunksTimer > 0 and not Data.IsLosingLife then
		Data.UpdateChunksTimer = Data.UpdateChunksTimer - _CScript.S0920048163272665575829650234985703984()

		if Data.UpdateChunksTimer < 0 then
			Data.UpdateChunkCount = true
			Data.TargetLifeArmorSum = total
		end
	end

	local lerp = 0
	lerp = (Data.CurrentLifeArmorSum < Data.TargetLifeArmorSum or Data.UpdateChunkCount) and 1e-15 or 1
	Data.CurrentLifeArmorSum = _CScript.S026414473385570074520150023498(Data.CurrentLifeArmorSum, Data.TargetLifeArmorSum, 1 - math.pow(lerp, _CScript.S0920048163272665575829650234985703984() * 0.001))
	Data.Lifebar_LifeRatio = life / Data.CurrentLifeArmorSum
	Data.Lifebar_ArmorRatio = armor / Data.CurrentLifeArmorSum

	if lifeBefore < lifeAfter and math_round(Data.LifebarCurrent_LifeRatio, 2) == 1 or Data.ForcePlayFullLife then
		Data.PlayFullLifeFeedback = 0

		if Data.SND_ID and Data.SND_Event and Data.ForcePlayFullLife == false then
			_CScript.S089911207579056319704596023498570(Data.SND_ID, Data.SND_Event)
		end

		Data.ForcePlayFullLife = false
	end

	if armorBefore < armorAfter and math_round(Data.LifebarCurrent_ArmorRatio, 2) == 1 or Data.ForcePlayFullArmor then
		Data.PlayFullArmorFeedback = 0

		if Data.SND_ID and Data.SND_Event and Data.ForcePlayFullArmor == false then
			_CScript.S089911207579056319704596023498570(Data.SND_ID, Data.SND_Event)
		end

		Data.ForcePlayFullArmor = false
	end

	local deltaChunkCount = chunkCountBefore - chunkCountAfter
	local lifeDeltaChunkCount = lifeChunkCountBefore - lifeChunkCountAfter

	if deltaChunkCount > 0 then
		for i = 1, deltaChunkCount do
			local chunkIDX = math.min(chunkCountBefore - i + 1, math.ceil(math_round(Data.LifebarCurrent_ChunkCount, 0)))
			Data.Lifebar_ChunkStates[chunkIDX].Damage = 0
		end
	end

	if lifeDeltaChunkCount < 0 then
		for i = 1, -lifeDeltaChunkCount do
			local chunkIDX = math.min(lifeChunkCountBefore + i, math.ceil(math_round(Data.LifebarCurrent_ChunkCount, 0)))
			Data.Lifebar_ChunkStates[chunkIDX].Heal = 0
		end
	end

	local count = math.ceil(Data.Lifebar_MaxChunkCount)

	for i = 1, count do
		if Data.Lifebar_ChunkStates[i].Damage < 1 then
			Data.Lifebar_RenderLifebarGradient = true
			Data.Lifebar_RenderLifebar = true
			Data.Lifebar_ChunkStates[i].Damage = _CScript.S026414473385570074520150023498(Data.Lifebar_ChunkStates[i].Damage, 1.1, 1 - math.pow(0.1, _CScript.S0920048163272665575829650234985703984() * 0.001))
		end

		if Data.Lifebar_ChunkStates[i].Heal < 1 then
			Data.Lifebar_RenderLifebarGradient = true
			Data.Lifebar_RenderLifebar = true
			Data.Lifebar_ChunkStates[i].Heal = _CScript.S026414473385570074520150023498(Data.Lifebar_ChunkStates[i].Heal, 1.1, 1 - math.pow(0.1, _CScript.S0920048163272665575829650234985703984() * 0.001))
		end
	end

	local lerp = 0
	lerp = (Data.LifebarCurrent_ChunkCount < Data.LifebarTarget_ChunkCount or Data.UpdateChunkCount) and 1e-15 or 1
	Data.LifebarCurrent_ChunkCount = _CScript.S026414473385570074520150023498(Data.LifebarCurrent_ChunkCount, Data.LifebarTarget_ChunkCount, 1 - math.pow(lerp, _CScript.S0920048163272665575829650234985703984() * 0.001))

	if math_round(Data.LifebarCurrent_ChunkCount, 3) == math_round(Data.LifebarTarget_ChunkCount, 3) then
		Data.LifebarCurrent_ChunkCount = Data.LifebarTarget_ChunkCount
		Data.UpdateChunkCount = false
	end

	if Data.PlayFullLifeFeedback < 1 then
		Data.PlayFullLifeFeedback = _CScript.S026414473385570074520150023498(Data.PlayFullLifeFeedback, 1.1, 1 - math.pow(0.03, _CScript.S0920048163272665575829650234985703984() * 0.001))
		Data.Lifebar_RenderLifebar = true
	end

	if Data.PlayFullArmorFeedback < 1 then
		Data.PlayFullArmorFeedback = _CScript.S026414473385570074520150023498(Data.PlayFullArmorFeedback, 1.1, 1 - math.pow(0.03, _CScript.S0920048163272665575829650234985703984() * 0.001))
		Data.Lifebar_RenderLifebar = true
	end
end

function RenderLifebarData(Data)
	if Data.Lifebar_RenderLifebarGradient then
		Data.Lifebar_RenderLifebarGradient = false

		_FFILocalFuncs[178](Data.Lifebar_Gradient)
		_CScript.S02081439170481309821005802349857039842514(false, false)
		_FFILocalFuncs[200](true, false, Vector4(0, 0, 0, 1))
		_CScript.S02071769971596940578820602349857039842514()
		_FFILocalFuncs[195]()

		local count = math.ceil(Data.Lifebar_MaxChunkCount)

		for i = 1, count do
			local damage = Data.Lifebar_ChunkStates[i].Damage
			local heal = Data.Lifebar_ChunkStates[i].Heal

			_CScript.S089301670716120038480552023498570398(0, Vector4(damage, heal, 0, 0))
			_CScript.S01181055763692645060762502349857(Vector4(i - 1, 0, i, 4), Lifebar_ChunkShader)
		end

		_FFILocalFuncs[178]()
	end

	if Data.Lifebar_RenderLifebar then
		Data.Lifebar_RenderLifebar = false

		_FFILocalFuncs[178](Data.LifebarTexture)
		_FFILocalFuncs[200](true, false, Vector4(0, 0, 0, 1))
		_FFILocalFuncs[195]()
		_CScript.S0206177247218623581130830234985703984251463252784()

		if Data.InvincibleFeedback then
			_CScript.S0891183274272391766701500234985703984(0, InfiniteSymbol)
			_CScript.S01181055763692645060762502349857(Vector4(0.4, 0.4, 0.6, 0.6) * LifebarTextureSize, QuadShader)
		else
			local life = Data.Lifebar_LifeRatio

			if life > 0 then
				life = math.max(0.02, life)
			end

			local armor = Data.Lifebar_ArmorRatio

			if armor > 0 then
				armor = math.max(0.02, armor)
			end

			local vector0 = Vector4(life, armor, Data.Lifebar_MaxChunkCount, Data.LifebarCurrent_ChunkCount)

			_CScript.S089301670716120038480552023498570398(0, vector0)
			_CScript.S089301670716120038480552023498570398(2, Vector4(Data.PlayFullLifeFeedback, Data.FeedbackRatio, Data.PlayFullArmorFeedback, Data.InvincibleFactor))
			_CScript.S089301670716120038480552023498570398(3, Data.InvincibleColor)
			_CScript.S0891183274272391766701500234985703984(0, LifebarChunkMask)
			_CScript.S0891183274272391766701500234985703984(1, Data.Lifebar_Gradient)
			_CScript.S01181055763692645060762502349857(Vector4(0, 0, 1, 1) * LifebarTextureSize, Lifebar_MainShader)
		end

		_FFILocalFuncs[178]()
	end
end
