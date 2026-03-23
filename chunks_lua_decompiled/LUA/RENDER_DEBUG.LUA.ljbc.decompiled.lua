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

CIRCLE = _CScript.S04260337395015127791801002349857(".\\DATA\\MAPS\\Circle.tga")
DRAW_BAG = _CScript.S04260337395015127791801002349857("FAIT_CHIER.BAG")
local ScreenSize = nil

local function LoadPrimitive(Filename, ObjectIndex)
	local mesh = _CScript.S0425050575272361228949370234985703984251463(Filename)

	return {
		Mesh = mesh,
		Index = ObjectIndex,
		FirstIndex = ObjectIndex
	}
end

local Primitives = {
	LoadPrimitive("1 4 2 [DEBUG]MODEL[debuglib]UNIC", 0),
	LoadPrimitive("1 1 3 [DEBUG]MODEL[debuglib]UNIC", 0),
	LoadPrimitive(".\\DATA\\EngineData\\DebugObjects\\debugCone.FBX[debuglib]UNIC", 1),
	LoadPrimitive(".\\DATA\\EngineData\\DebugObjects\\debugConeHD.FBX[debuglib]UNIC", 1),
	LoadPrimitive(".\\DATA\\EngineData\\DebugObjects\\debugCapsule_noSkin.FBX[debuglib]UNIC", 1),
	LoadPrimitive(".\\DATA\\EngineData\\DebugObjects\\debugCylinder.FBX[debuglib]UNIC", 1),
	LoadPrimitive(".\\DATA\\EngineData\\DebugObjects\\debugCylinderCorrect.FBX[debuglib]UNIC", 1)
}
DEBUG_SHADER = _EngineFuncs[292]([[
	float4 R = FBX_vector0;
	discard;
	R.w = 1;
	if (!FrontFace) discard;
RETURN(R);
	RETURN(vector0);
]])
DEBUG_SHADER_MULTI = _EngineFuncs[292]([[
	float4 R = FBX_vector0;
	
	if (FBX_vector1.x == vector1.y) discard;
	
	if (vector1.x == 0)
	{
		//Wired
		if (R.w > 0) discard;
		if (R.w == 0 && !FrontFace) discard;
		R.w = 1;
	} else
	{
		//plain
		//discard;
	}
	R.w = saturate(R.w);
	RETURN(R);
]])

function PushPrimitive(primType, Transform, Color, NoZ)
	Color = Color or _FFILocalFuncs[203]()
	local prim = Primitives[primType]

	if prim.Index >= prim.FirstIndex + 1000 then
		return
	end

	local index = prim.Index

	_FFILocalFuncs[103](prim.Mesh, index, false)
	_CScript.S08550122798525662615856702349857039842514(prim.Mesh, index, Transform)
	_FFILocalFuncs[213](prim.Mesh, index, 0, Color)
	_FFILocalFuncs[213](prim.Mesh, index, 1, Vector4(NoZ and 1 or 0))

	if index == prim.FirstIndex then
		_EngineFuncs[391](DRAW_BAG, prim.Mesh)
	end

	prim.Index = prim.Index + 1
end

local PushPrimitiveHook = PushPrimitive

function PushPrimitive(...)
	for _, primitive in ipairs(Primitives) do
		local firstIndex = _EngineFuncs[393](primitive.Mesh, primitive.Index, 1000)

		_CScript.S081711314575663194671414023498570(primitive.Mesh)

		primitive.FirstIndex = firstIndex
		primitive.Index = firstIndex
	end

	PushPrimitive = PushPrimitiveHook

	PushPrimitiveHook(...)
end

FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
DEBUGFONT = _CScript.S04260337395015127791801002349857(Font_ToString(FONTS.Default))
local DebugShapeList_Out = {}
DebugShapeList = {}
ForbidAdd = false

function FreezeAll()
	for k, v in pairs(DebugShapeList_Out) do
		DebugShapeList[k] = true
	end

	DebugShapeList_Out = {}
end

Default = {
	ignorePause = false
}

function RenderDebugSetDefault(var, val)
	Default[var] = val
end

function Clear_Shapes()
	DebugShapeList = {}
end

function AddShape(shape)
	if shape.ignorePause == nil then
		shape.ignorePause = Default.ignorePause
	end

	if shape.ignoreDebugRenderMode == nil then
		shape.ignoreDebugRenderMode = Default.ignoreDebugRenderMode
	end

	if not ForbidAdd or shape.ignorePause then
		DebugShapeList_Out[shape] = true
	end
end

MyShaderFont = _EngineFuncs[292]([[
		float4 ReturnColor = FETCH_B(tx0,TexCoord).a;
		if (ReturnColor.a < 0.0)
			discard;
		ReturnColor *= vector0;
        RETURN(ReturnColor);
]])

function DrawText(shape, ProjectionMatrix, CameraMatrix)
	_FFILocalFuncs[241](shape.UnicID)
	_CScript.S02071769971596940578820602349857039842514()

	local SpriteMatrix = CameraMatrix:Clone()
	SpriteMatrix.T = shape.mat.T

	_FFILocalFuncs[16](DEBUGFONT)
	_EngineFuncs[317](SpriteMatrix * shape.size)

	local color = shape.color
	color.w = shape.color.w

	if shape.Center then
		_FFILocalFuncs[190](Vector4(0, 0, 0, 1), color, shape.text, MyShaderFont)
	else
		_FFILocalFuncs[191](Vector4(0, 0, 0, 1), color, shape.text, MyShaderFont)
	end

	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[16]()
	_FFILocalFuncs[241](0)
end

function DrawText2D(shape, ProjectionMatrix, CameraMatrix)
	_FFILocalFuncs[241](shape.UnicID)
	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[16](DEBUGFONT)
	_EngineFuncs[317](Matrix() * shape.size)

	local color = shape.color
	color.w = shape.color.w
	shape.mat.T.x = shape.mat.T.x * ScreenSize.x / shape.size
	shape.mat.T.y = shape.mat.T.y * ScreenSize.y / shape.size

	_FFILocalFuncs[191](shape.mat.T, color, shape.text, MyShaderFont)
	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[16]()
	_FFILocalFuncs[241](0)
end

function DrawVectorGen(position, sight, width, Color, NoZ)
	local norm = _CScript.S10000117817941295821743802349857(sight)
	local size = width and math.min(norm, width) or norm * 0.0001
	local mat = Matrix()
	local matRotate = Matrix()
	matRotate = _FFILocalFuncs[122](matRotate, matRotate.K, sight)
	mat = matRotate * size * 0.5
	mat.T = position
	mat.K = sight * 0.0098

	PushPrimitive(6, mat, Color, NoZ)

	mat = matRotate * size * 8
	mat.T = position
	mat.T = position + sight

	PushPrimitive(3, mat, Color, NoZ)
end

function DrawVectorNoArrow(position, sight, epaisseur, Color, NoZ)
	local size = _CScript.S10000117817941295821743802349857(sight) * 0.001
	local mat = _FFILocalFuncs[152](_FFILocalFuncs[140](sight, Vector4(0, 0, 1)))

	if epaisseur then
		mat = mat * epaisseur
	else
		mat = mat * size * 0.5
	end

	mat.T = position
	mat.K = sight * 0.01

	PushPrimitive(6, mat, Color, NoZ)
end

function DrawVector(shape, ProjectionMatrix, CameraMatrix)
	if shape.NoArrow then
		DrawVectorNoArrow(shape.position, shape.sight, shape.Thickness or 0.05, shape.color, shape.NoZ)
	else
		DrawVectorGen(shape.position, shape.sight, shape.width, shape.color, shape.NoZ)
	end

	_FFILocalFuncs[241](0)
end

function DrawSpline(shape, ProjectionMatrix, CameraMatrix)
	_FFILocalFuncs[241](shape.UnicID)
	_CScript.S089301670716120038480552023498570398(0, shape.ColorToUse)
	_CScript.S020514617049748632360762023498570398425146()

	local mat1 = shape.mat1
	local mat2 = shape.mat2
	local nbseg = shape.nbseg
	local pos1 = _FFILocalFuncs[142](mat1, mat2, 0)
	local pos2 = nil

	for i = 1, nbseg do
		pos2 = _FFILocalFuncs[142](mat1, mat2, i / nbseg)

		DrawVectorNoArrow(pos1, pos2 - pos1, 0.05, shape.ColorToUse, shape.NoZ)

		pos1 = pos2
	end

	_FFILocalFuncs[241](0)
end

function DrawMatrix(shape, ProjectionMatrix, CameraMatrix)
	local ColorToUse = Vector4(1, 0, 0, 1)
	ColorToUse.w = 1

	_CScript.S089301670716120038480552023498570398(0, ColorToUse)
	DrawVectorGen(shape.mat.T, shape.mat.I * 100, nil, ColorToUse)

	ColorToUse = Vector4(0, 1, 0, 1)
	ColorToUse.w = 1

	_CScript.S089301670716120038480552023498570398(0, ColorToUse)
	DrawVectorGen(shape.mat.T, shape.mat.J * 100, nil, ColorToUse)

	ColorToUse = Vector4(0, 0, 1, 1)
	ColorToUse.w = 1

	_CScript.S089301670716120038480552023498570398(0, ColorToUse)
	DrawVectorGen(shape.mat.T, shape.mat.K * 100, nil, ColorToUse)
	_FFILocalFuncs[241](0)
end

function DrawEditMatrix(shape, ProjectionMatrix, CameraMatrix)
	_CScript.S020514617049748632360762023498570398425146()

	local new_mat, modified = EditMatrix(ProjectionMatrix, shape.mat, shape.pickID, 1000, CameraMatrix)

	if modified then
		_EngineFuncs[359](shape.mediaIndex, shape.callBack, new_mat)
	end
end

function DrawSphere(shape, ProjectionMatrix, CameraMatrix)
	PushPrimitive(1, shape.mat, shape.color, shape.NoZ)
end

function DrawBox(shape, ProjectionMatrix, CameraMatrix)
	PushPrimitive(2, shape.mat, shape.color, shape.NoZ)
end

function DrawCylinder(shape, ProjectionMatrix, CameraMatrix)
	PushPrimitive(7, shape.mat, shape.color, shape.NoZ)
end

function DrawCone(shape, ProjectionMatrix, CameraMatrix)
	PushPrimitive(4, shape.mat, shape.color, shape.NoZ)
end

function DrawCapsule(shape, ProjectionMatrix, CameraMatrix)
	local M = shape.mat2 * 1
	M = _FFILocalFuncs[153](M, "J", 1.57079635)

	M.K:Normalize()

	M.K = M.K * (shape.mat2.T - shape.mat.T):Norm() * 0.01

	PushPrimitive(6, M, shape.color, shape.NoZ)

	M = shape.mat * 1
	M = _FFILocalFuncs[153](M, "J", 1.57079635)

	PushPrimitive(5, M * 50, shape.color, shape.NoZ)

	M = shape.mat2 * 1
	M = _FFILocalFuncs[153](M, "J", -1.57079635)

	PushPrimitive(5, M * 50, shape.color, shape.NoZ)
end

function DrawGraph(shape, ProjectionMatrix, CameraMatrix)
	_FFILocalFuncs[241](shape.UnicID)
	_CScript.S020514617049748632360762023498570398425146()

	local axisOffset = Vector2(shape.axis[1].Range.x, shape.axis[2].Range.x)
	local axisScale = Vector2(shape.axis[1].Range.y, shape.axis[2].Range.y) - axisOffset
	axisScale.x = 1 / axisScale.x
	axisScale.y = 1 / axisScale.y

	_CScript.S0891183274272391766701500234985703984(0, CIRCLE)
	_CScript.S089301670716120038480552023498570398(0, shape.ColorToUse)

	for k, v in pairs(shape.values) do
		local x = (k - axisOffset.x) * axisScale.x
		local y = (v - axisOffset.y) * axisScale.y
		x = x * shape.position.z + shape.position.x
		y = y * shape.position.w + shape.position.y

		_CScript.S01181055763692645060762502349857(Vector4(x - 2, y - 2, x + 2, y + 2), MyShaderFont)
	end

	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[241](0)
end

local drawFunction = {
	DrawSphere,
	DrawText,
	DrawVector,
	DrawMatrix,
	DrawBox,
	DrawEditMatrix,
	DrawCapsule,
	DrawText2D,
	DrawCylinder,
	DrawGraph,
	DrawSpline,
	DrawCone
}
local shapeIs2D = {
	false,
	false,
	false,
	false,
	false,
	false,
	false,
	true,
	false,
	true,
	false,
	false
}

function RENDER_DEBUG(ViewportSize, ProjectionMatrix, CameraMatrix, pass2D, virtualDesktopMode, renderDebug)
	_CScript.S0167054426215364986506080234985703984251("Render Debug")
	_FFILocalFuncs[173](not pass2D, not pass2D)
	_CScript.S01241184565433540774304202349857039842514(false)

	ScreenSize = ViewportSize

	for shape, v in pairs(DebugShapeList) do
		if (renderDebug or shape.ignoreDebugRenderMode) and shapeIs2D[shape.type] == pass2D then
			_FFILocalFuncs[173](shape.NoZ ~= true and not pass2D, shape.NoZ ~= true and not pass2D)

			if shape.color then
				shape.ColorToUse = shape.color:Clone()

				if shape.color.w == 0 then
					_EngineFuncs[327](true)

					shape.ColorToUse.w = 1
				elseif shape.color.w == -1 then
					_EngineFuncs[327](true)
					_CScript.S01241184565433540774304202349857039842514(true)

					shape.ColorToUse.w = 1
				else
					shape.ColorToUse.w = shape.color.w
				end
			end

			drawFunction[shape.type](shape, ProjectionMatrix, CameraMatrix)
			_EngineFuncs[327](false)
			_CScript.S01241184565433540774304202349857039842514(false)
			_FFILocalFuncs[173](not pass2D, not pass2D)
		end
	end

	_EngineFuncs[327](true)
	_CScript.S01241184565433540774304202349857039842514(true)
	_FFILocalFuncs[173](false, false)
	_CScript.S089301670716120038480552023498570398(0, _FFILocalFuncs[203]())
	_CScript.S020514617049748632360762023498570398425146()
	_CScript.S0037115301515475976860730234(DRAW_BAG)

	for NoZT = 1, 2 do
		_EngineFuncs[327](true)
		_CScript.S089301670716120038480552023498570398(1, Vector4(0, NoZT - 1, 0, 0))

		for yy = 1, 2 do
			local Numb = _CScript.S002917129185647812613225023498570(DRAW_BAG)

			for ui = 1, Numb do
				local Scene = _EngineFuncs[389](DRAW_BAG, ui - 1)

				_EngineFuncs[286](Scene)
				_FFILocalFuncs[95](Scene, DEBUG_SHADER_MULTI)
			end

			_EngineFuncs[327](false)
			_CScript.S089301670716120038480552023498570398(1, Vector4(1, NoZT - 1, 0, 0))
		end

		_FFILocalFuncs[173](false, true)
	end

	for _, prim in ipairs(Primitives) do
		prim.Index = prim.FirstIndex

		_CScript.S081711314575663194671414023498570(prim.Mesh)
	end

	_EngineFuncs[327](false)
	_CScript.S00811662285112949213103702349857039842()
end

function RENDER_DEBUG_BAG(VIEWPORTBAG, RenderDebug, FRAMBUFSIZEG, DynamicOsampling)
	_CScript.S0167054426215364986506080234985703984251("Debug Info")

	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsProbeLight then
			_CScript.S01641708550801850494754502349857039842514()
			_FFILocalFuncs[176](VwprtInPixels * 1 / DynamicOsampling)
			_CScript.S0144022757359343881487210234985703984(ProjM, Camera, Matrix())
			RENDER_DEBUG(FRAMBUFSIZEG, ProjM, Camera, false, false, RenderDebug)
			_FFILocalFuncs[173](true, true)
		end
	end

	_CScript.S00811662285112949213103702349857039842()
end

function UpdateShapeTimer(go)
	ForbidAdd = not go
	local dt = _CScript.S0920048163272665575829650234985703984()

	for shape, v in pairs(DebugShapeList) do
		shape.delay = shape.delay - dt

		if (go or shape.ignorePause) and shape.delay <= 0 then
			DebugShapeList[shape] = nil
		end
	end
end

function End()
	return
end
