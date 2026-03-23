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
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

UVScale = 1
VeilShader = _EngineFuncs[292]("\tTexCoord.x /= " .. UVScale .. [[
;

	float3 dir = WorldPos.xyz - vector1.xyz;
	float l = length(dir);
	if (l > 0)
		dir /= l;
	float angleAtt = abs(dot(dir,PosNormale));
	float intensity = 1;

	// Depth transparence
	float OoZDepth = LOAD(tx7, TargetCoord).x;
	float ZDepth = rcp(OoZDepth + 0.00000001);
	float deltaZ = ZDepth - ScreenPos.z;
	float ZSensibility = FBX_vector1.z;
	intensity *= saturate(ZSensibility * deltaZ);

	// Near transparence
	float NearSensibility = 1.0 / 500.0;
	intensity *= saturate(ScreenPos.z * NearSensibility);

	float4 CC = FETCH3_A(tx0,float3(TexCoord,0)) * FBX_vector0 * VertexCol;
	CC.xyz = pow(CC.xyz, 2.2f);
	CC.w *= smoothstep(FBX_vector1.x, FBX_vector1.y, angleAtt) * intensity;
	CC.w = pow(CC.w, 2.2f);

    // For Add alpha. (with alphapremult)
	CC.xyz *= CC.w;
	CC.w = 0;

	RETURN(CC);
]])
local SinusCurTime = 0

function PreloadAI(object)
	DYN_MESH_VEIL = MEDIA_Preload("1 [TESTVEIL" .. _CScript.S03770792633994897650922102349857039842514() .. "] MESHDYN")
	CAMERALUA = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")
	VeilTexture = MEDIA_Preload(object.Texture)

	return MediasToPreload
end

local VeilPoints = {}

local function Clamp(val, rangeMin, rangeMax)
	return math.min(math.max(val, rangeMin), rangeMax)
end

function RecurseVeil(p1, p2, VeilSize)
	if p2 > p1 + 1 then
		m = math.floor((p1 + p2) / 2 + 0.5)
		local A = VeilPoints[p1]
		local B = VeilPoints[p2]
		local M = (A + B) * 0.5
		local d0 = _CScript.S10000117817941295821743802349857(A - B)
		local d1 = Clamp(d0 / (VeilSize * 0.01), 0, 1)
		M.x = M.x + (math.random() - 0.5) * d0 * 0.25
		M.y = M.y + (math.random() - 0.5) * d0 * 0.25
		M.z = M.z + (math.random() - 0.5) * d0 * 0.25
		M.w = (math.random() * 1.75 + 0.25) * d1 + M.w * (1 - d1)
		VeilPoints[m] = M:Clone()

		RecurseVeil(p1, m, VeilSize)
		RecurseVeil(m, p2, VeilSize)
	end
end

function InitVeilPoints0(VeilNbPoints, VeilSize, VeilCount, VeilSeed)
	math.randomseed(VeilSeed)

	for k = 1, VeilCount do
		local dir = Vector4(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5, 0)

		if _CScript.S10000117817941295821743802349857(dir) < 0.0001 then
			dir = Vector4(1, 0, 0, 0)
		end

		dir = dir:Normalize()
		local A = dir * -VeilSize
		local B = dir * VeilSize
		local base = (k - 1) * VeilNbPoints
		A.w = 1 + (math.random() - 0.5) * 1.75
		B.w = 1 + (math.random() - 0.5) * 1.75
		VeilPoints[base + 1] = A
		VeilPoints[base + VeilNbPoints] = B

		RecurseVeil(base + 1, base + VeilNbPoints, VeilSize)
	end

	for k = 1, VeilCount do
		local base = (k - 1) * VeilNbPoints

		for i = 2, VeilNbPoints - 1 do
			local v0 = VeilPoints[base + i] - VeilPoints[base + i - 1]
			local v1 = VeilPoints[base + i + 1] - VeilPoints[base + i]
			local cosAngle = v0:Normalize() * v1:Normalize()
			cosAngle = cosAngle * cosAngle
			VeilPoints[base + i].w = math.min(VeilPoints[base + i].w, cosAngle * 2)
		end
	end
end

function InitVeilPoints1(VeilNbPoints, VeilSize, VeilCount, VeilSeed)
	math.randomseed(VeilSeed)

	for k = 1, VeilCount do
		local dir = Vector4(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5, 0)

		if _CScript.S10000117817941295821743802349857(dir) < 0.0001 then
			dir = Vector4(1, 0, 0, 0)
		end

		dir = dir:Normalize()
		local A = Vector4(0, 0, 0, 1)
		local B = dir * VeilSize
		local base = (k - 1) * VeilNbPoints
		A.w = 1 + (math.random() - 0.5) * 1.75
		B.w = 1 + (math.random() - 0.5) * 1.75
		VeilPoints[base + 1] = A
		VeilPoints[base + VeilNbPoints] = B

		RecurseVeil(base + 1, base + VeilNbPoints, VeilSize)
	end

	for k = 1, VeilCount do
		local base = (k - 1) * VeilNbPoints

		for i = 2, VeilNbPoints - 1 do
			local v0 = VeilPoints[base + i] - VeilPoints[base + i - 1]
			local v1 = VeilPoints[base + i + 1] - VeilPoints[base + i]
			local cosAngle = v0:Normalize() * v1:Normalize()
			cosAngle = cosAngle * cosAngle
			VeilPoints[base + i].w = math.min(VeilPoints[base + i].w, cosAngle * 2)
		end
	end
end

function InitVeilPoints2(VeilOrientation, VeilSize, VeilCount, VeilSeed)
	math.randomseed(VeilSeed)

	for k = 1, VeilCount do
		local dir = Vector4(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5, 0)

		if _CScript.S10000117817941295821743802349857(dir) < 0.0001 then
			dir = Vector4(1, 0, 0, 0)
		end

		dir = dir:Normalize()
		local dir2 = Vector4(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5, 0)

		if _CScript.S10000117817941295821743802349857(dir2) < 0.0001 then
			dir2 = Vector4(1, 0, 0, 0)
		end

		dir2 = dir2:Normalize()
		dir2 = dir^dir2
		dir2 = dir2:Normalize()
		dir2 = (dir * 1 + dir2):Normalize()
		local base = (k - 1) * 5
		VeilPoints[base + 1] = Vector4(0, 0, 0, 1)
		VeilPoints[base + 2] = dir * VeilSize
		VeilPoints[base + 3] = dir * VeilSize + dir2 * VeilSize
		VeilPoints[base + 4] = dir2 * VeilSize
		VeilPoints[base + 5] = Vector4(0, 0, 0, 1)

		for i = 1, 5 do
			VeilPoints[base + i].w = 1
		end
	end
end

function InitVeilPoints3(VeilOrientation, VeilSize, VeilCount, VeilSeed)
	math.randomseed(VeilSeed)

	for k = 1, VeilCount do
		local dir = VeilOrientation:Normalize()
		dir = dir + Vector4(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5, 0) * 1
		dir = dir:Normalize()
		local dirP = Vector4(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5, 0)

		if _CScript.S10000117817941295821743802349857(dirP) < 0.0001 then
			dirP = Vector4(1, 0, 0, 0)
		end

		dirP = dirP:Normalize()
		local dirP = dir^dirP
		dirP = dirP:Normalize()
		local dir1 = (dir * 3 - dirP):Normalize()
		local dir2 = (dir * 3 + dirP):Normalize()
		local base = (k - 1) * 5
		VeilPoints[base + 1] = Vector4(0, 0, 0, 1)
		VeilPoints[base + 2] = dir1 * VeilSize
		VeilPoints[base + 3] = dir1 * VeilSize + dir2 * VeilSize
		VeilPoints[base + 4] = dir2 * VeilSize
		VeilPoints[base + 5] = Vector4(0, 0, 0, 1)

		for i = 1, 5 do
			VeilPoints[base + i].w = 1
		end
	end
end

local IsVisible = false

function InitAI(object)
	this = object

	_CScript.S08620667089072943714790102349857039842514632527(DYN_MESH_VEIL, 0, VeilShader, Shader_Transp)
	_CScript.S09141530780898188106153502349857039842514632(DYN_MESH_VEIL, 0, 0, 0, VeilTexture)
	_FFILocalFuncs[105](DYN_MESH_VEIL, 0, 2)
	_FFILocalFuncs[213](DYN_MESH_VEIL, 0, 1, Vector4(0, 1, 0.0025, 1))

	local lum = 0.6

	_FFILocalFuncs[213](DYN_MESH_VEIL, 0, 0, Vector4(this.Color.x * lum, this.Color.y * lum, this.Color.z * lum, this.Color.w))
	_CScript.S079415460045239319249421023498570398425146(DYN_MESH_VEIL, true)

	if this.Type == 0 then
		InitVeilPoints0(this.VeilNbPoints, this.VeilSize, this.VeilCount, this.VeilSeed)
	elseif this.Type == 1 then
		InitVeilPoints1(this.VeilNbPoints, this.VeilSize, this.VeilCount, this.VeilSeed)
	elseif this.Type == 2 then
		this.VeilNbPoints = 5

		InitVeilPoints2(this.VeilNbPoints, this.VeilSize, this.VeilCount, this.VeilSeed)
	else
		this.VeilNbPoints = 5

		InitVeilPoints3(this.VeilOrientation, this.VeilSize, this.VeilCount, this.VeilSeed)
	end

	_EngineFuncs[286](DYN_MESH_VEIL, this.Matrix)

	if this.Activated == true then
		Show()
	end
end

function Show()
	if not IsVisible then
		_EngineFuncs[377](100, "Update")

		IsVisible = true
	end
end

function Hide()
	if IsVisible then
		_EngineFuncs[376](_CScript.S03770792633994897650922102349857039842514(), "Update")

		IsVisible = false
	end
end

function Update()
	local CamMat = _EngineFuncs[352](CAMERALUA, 1)
	local camPos = CamMat.T:Clone()
	local localCamPos = camPos * _FFILocalFuncs[159](this.Matrix)
	SinusCurTime = SinusCurTime + _CScript.S0920048163272665575829650234985703984() * 5e-05

	if SinusCurTime > 1000 * math.pi then
		SinusCurTime = SinusCurTime - 1000 * math.pi
	end

	local SinusVec = this.VeilSinus:Clone()
	SinusVec.z = SinusCurTime * this.VeilSinus.z
	SinusVec.w = (SinusCurTime * this.VeilScroll * 0.03 % 1 - 0.5) * UVScale
	local width = this.VeilSize * this.VeilWidth / 20
	local tileSize = this.VeilSize * this.TextureTileSize / UVScale

	_FFILocalFuncs[242](DYN_MESH_VEIL, 0, VeilPoints, this.VeilCount, localCamPos, SinusVec, width, tileSize, 10, 8, this.VeilSize * this.FadeOut)
	AddFBXToScene(DYN_MESH_VEIL)
end
