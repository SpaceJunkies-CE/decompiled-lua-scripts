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

local function IncludeLib(LibName)
	local varName = "Lib" .. LibName
	local lib = _G[varName]

	if lib == nil then
		_G[varName] = false
		lib = dofile(string.format(".\\LUA\\EDITOR\\EDITOR_%s.LUA", LibName))
		_G[varName] = lib
	elseif lib == false then
		error("Cyclic inclusion in editor libs")
	end

	return lib
end

local Utils = IncludeLib("UTILS")
local sphereModel = _CScript.S04260337395015127791801002349857("1 3 2 [EditorSphere]MODEL")
local cubeModel = _CScript.S04260337395015127791801002349857("1 1 4 [EditorCube]MODEL")
local cylinderModel = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\DebugObjects\\debugCylinderCorrect_v2.FBX[EditorCylinder]UNIC")
local coneModel = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\DebugObjects\\debugCone.FBX[EditorCone]UNIC")
local planeModel = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\DebugObjects\\debugPlane.FBX[EditorPlane]UNIC")
local triangleModel = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\DebugObjects\\debugTriangle.FBX[EditorPlane]UNIC")
local circleModel = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\DebugObjects\\debugCircle.FBX[EditorCircle]UNIC")
local halfCircleModel = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\DebugObjects\\debugHalfCircle.FBX[EditorHalfCircle]UNIC")
local gearModel = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\Gear.FBX[Editor]UNIC")
local gridModel = _CScript.S04260337395015127791801002349857(".\\DATA\\EngineData\\EditorObject\\GridPlane.FBX[Editor]UNIC")
local font = dofile(".\\DATA\\FONTS\\Settings.LUA").Editor
local fontScale = 12 / font.Size
local editorFont = _CScript.S04260337395015127791801002349857(Font_ToString(font))
local pixelPerCm = 0.027608695652173915
local editorLighting = [[
float4 applyLight(float4 color, float3 normal)
{
    float light = 0.55 + 0.40 * dot(normal, float3(0.57735, 0.57735, -0.57735));
    return float4(light * color.rgb, color.a);
}]]
local editorShader = _EngineFuncs[292]("    return applyLight(vector0, PosNormale);\n", editorLighting)
local editorGradientShader = _EngineFuncs[292]([[
    float ratio = LocalPos.y * 0.5 + 0.5;
    float4 color = lerp(vector0, vector1, ratio);

    return applyLight(color, PosNormale);
]], editorLighting)
local editorGradientXShader = _EngineFuncs[292]([[
    float ratio = LocalPos.x;
    float4 color = lerp(vector0, vector1, ratio);

    return applyLight(color, PosNormale);
]], editorLighting)
local editorUIShader = _EngineFuncs[292]([[
    float3 inColor       = vector0.xyz;
    float3 inBorderColor = vector1.xyz;
    float2 inSize        = vector2.xy;
    float  inBorderSize  = vector2.z;
    float  inRadius      = vector2.w;
    
    float2 pos       = (TexCoord.xy - 0.5) * inSize;
    float dist       = length(max(abs(pos) - (inSize * 0.5 - inRadius), 0));
    float pixelSize  = length(float2(ddx(dist), ddy(dist)));
    float borderDist = inRadius - inBorderSize;
    float border     = smoothstep(borderDist, borderDist + pixelSize, dist);
    float alpha      = smoothstep(inRadius, inRadius - pixelSize, dist);
    float3 outColor  = lerp(inColor, inBorderColor, border);

    return applyLight(float4(outColor, alpha), PosNormale);
]], editorLighting)
local editorUITextureShader = _EngineFuncs[292]([[
    float4 inColor  = vector0.rgba;
    
    float4 textureColor = FETCH_B(tx4, TexCoord);
    return applyLight(textureColor * inColor, PosNormale);
]], editorLighting)
local editorTexturedShader = _EngineFuncs[292]("    float4 color = FETCH_B(tx0, TexCoord) * vector0;\n    return applyLight(color, PosNormale);\n", editorLighting)
local editorMaskShader = _EngineFuncs[292]([[
    ShaderOut result;
    result.color = vector0;
    result.depth = 1;
    return result;
]], [[
    struct ShaderOut
    {
        float4 color : SV_Target;
        float depth  : SV_Depth;
    };
    #undef RETURN_TYPE
    #undef RETURN_SEMANTIC
    #define RETURN_TYPE ShaderOut
    #define RETURN_SEMANTIC
]])
local gridShader = _EngineFuncs[292]([[
    float2 globalPos = (TexCoord.xy + 0.5) * vector0.xy;

    // compute small step
    float2 dxGlobalPos = ddx(globalPos);
    float2 dyGlobalPos = ddy(globalPos);
    float a = min(dot(dxGlobalPos, dxGlobalPos), dot(dyGlobalPos, dyGlobalPos));
    float grad = (0.5 * log2(a));
    float logGrad = grad / log2(5);
    float logRoundGrad = floor(logGrad);
    float gradFade = smoothstep(1, 0.75, logGrad - logRoundGrad);
    float widthFade = smoothstep(0, 0.4, logGrad - logRoundGrad);
    grad = pow(2, logRoundGrad * log2(5)) * 50;

    // small grid
    float width = lerp(0.02, 0.04, widthFade);
    float2 gridDist2d = abs(fmod(globalPos + grad * 2.5, grad) - grad * 0.5) - grad * width;
    float gridDist = min(gridDist2d.x, gridDist2d.y);
    float alpha = computeAlpha(gridDist);

    // big grid
    float bigWidth = lerp(0.02, 0.1, widthFade);
    float2 bigGridDistDist2d = abs(fmod(globalPos + grad * 2.5, grad * 5) - grad * 2.5) - grad * bigWidth;
    float bigGridDist = min(bigGridDistDist2d.x, bigGridDistDist2d.y);
    float bigAlpha = computeAlpha(bigGridDist);
    alpha = max(alpha * gradFade, bigAlpha);

    // float2 d = abs(globalPos - float2(0.5, 0.5) * vector0.xy) - vector0.zw;
    // float boxDistance = length(max(d, 0.0));
    // float fade = smoothstep(40.0, 0, boxDistance);
    float fade = 1.0f;

    // float3 color = lerp(float3(0.9, 0.5, 0), float3(0, 0.5, 0.9), widthFade);
    float3 color = vector1.rgb;
    return float4(color, alpha * fade);
]], [[
    float computeAlpha(float dist)
    {
        float2 dDist = float2(ddx(dist), ddy(dist));
        float l = length(dDist);
        return smoothstep(l, 0, dist);
    }
]])
local menuTextShader = _EngineFuncs[292]("    float alpha = FETCH_B(tx0, TexCoord).x;\n    return float4(vector0.bgr, vector0.a * alpha);\n")
local drawPass = {
	"Opaque",
	"Mask",
	"Masked",
	"Transparency",
	"TransparencyWithZ"
}
local drawCommands = {}
local drawCommandsBuffered = {}
local drawFlags = 0

local function Execute()
	_CScript.S0167054426215364986506080234985703984251("Editor")

	local previousFont = _FFILocalFuncs[16](editorFont)

	_CScript.S02071769971596940578820602349857039842514()
	_FFILocalFuncs[173](true, true)

	for _, command in ipairs(drawCommands.Opaque) do
		command()
	end

	_CScript.S02081439170481309821005802349857039842514(true, true)
	_FFILocalFuncs[173](false, true)
	_FFILocalFuncs[172](true, false)

	for _, command in ipairs(drawCommands.Mask) do
		command(editorShader)
	end

	_CScript.S02081439170481309821005802349857039842514(false, false)
	_FFILocalFuncs[173](true, false)
	_FFILocalFuncs[172](true, true)

	for _, command in ipairs(drawCommands.Mask) do
		command(editorMaskShader)
	end

	_FFILocalFuncs[173](true, true)

	for _, command in ipairs(drawCommands.Masked) do
		_CScript.S0170010379188055403283690234985703984251(command.Stencil)
		command.Execute()
	end

	_CScript.S020514617049748632360762023498570398425146()
	_FFILocalFuncs[173](false, false)
	_FFILocalFuncs[172](false)

	for _, command in ipairs(drawCommands.Transparency) do
		command()
	end

	_CScript.S020514617049748632360762023498570398425146()
	_FFILocalFuncs[173](true, true)

	for _, command in ipairs(drawCommands.TransparencyWithZ) do
		command()
	end

	_FFILocalFuncs[16](previousFont)
	_CScript.S00811662285112949213103702349857039842()
end

local function NewCommandList()
	local commandList = {}

	for _, pass in ipairs(drawPass) do
		commandList[pass] = {}
	end

	return commandList
end

local function AddCommand(command, flags)
	flags = flags or 0
	local stateFlags = bit.band(flags, 65280)

	if bit.band(drawFlags, stateFlags) == stateFlags then
		if bit.band(flags, 4194304) ~= 0 then
			if bit.band(flags, 8388608) ~= 0 then
				table.insert(drawCommandsBuffered.TransparencyWithZ, command)
			else
				table.insert(drawCommandsBuffered.Opaque, command)
			end
		elseif bit.band(flags, 2097152) ~= 0 then
			table.insert(drawCommandsBuffered.Mask, command)
		else
			local stencil = bit.band(flags, 255)

			if stencil ~= 0 then
				table.insert(drawCommandsBuffered.Masked, {
					Stencil = stencil,
					Execute = command
				})
			else
				table.insert(drawCommandsBuffered.Transparency, command)
			end
		end
	end
end

local function SwapRenderQueue()
	drawCommandsBuffered = NewCommandList()
	drawCommands = drawCommandsBuffered
end

drawCommands = NewCommandList()
drawCommandsBuffered = NewCommandList()

local function DrawSphere(sphere, color, flags)
	local sphereTransform = _FFILocalFuncs[151](sphere.Center) * sphere.Radius

	local function command()
		_CScript.S089301670716120038480552023498570398(0, color)
		_EngineFuncs[286](sphereModel, sphereTransform)
		_FFILocalFuncs[95](sphereModel, editorShader)
	end

	AddCommand(command, flags)
end

local function DrawCube(transform, color, flags)
	local drawTransform = transform:Clone()

	local function command()
		_CScript.S089301670716120038480552023498570398(0, color)
		_EngineFuncs[286](cubeModel, drawTransform)
		_FFILocalFuncs[95](cubeModel, editorShader)
	end

	AddCommand(command, flags)
end

local function DrawGear(transform, color, flags)
	local drawTransform = transform:Clone()

	local function command()
		_CScript.S089301670716120038480552023498570398(0, color)
		_EngineFuncs[286](gearModel, drawTransform)
		_FFILocalFuncs[95](gearModel, editorShader)
	end

	AddCommand(command, flags)
end

local coneTransform = Matrix(Vector4(0.02, 0, 0, 0), Vector4(0, 0, -0.02, 0), Vector4(0, 0.01, 0, 0), Vector4(0, 1, 0, 1))

local function DrawCone(origin, axis, radius, color, flags)
	local height = axis:Norm()
	local normalizedAxis = axis / height
	local up = math.abs(normalizedAxis.z) > 0.875 and Vector4(1, 0, 0, 0) or Vector4(0, 0, 1, 0)
	local position = origin
	local transform = _FFILocalFuncs[145](normalizedAxis, up, position)
	transform = coneTransform * _FFILocalFuncs[118](transform, Vector4(radius, height, radius))

	local function command()
		_CScript.S089301670716120038480552023498570398(0, color)
		_EngineFuncs[286](coneModel, transform)
		_FFILocalFuncs[95](coneModel, editorShader)
	end

	AddCommand(command, flags)
end

local function DrawLine(startPos, endPos, width, startColor, endColor, flags)
	endColor = endColor or startColor
	local forward = (endPos - startPos) * 0.5
	local forwardNorm = forward:Norm()
	local rotation = _FFILocalFuncs[145](forward, math.abs(forward.z / forwardNorm) > 0.875 and Vector4(1, 0, 0, 0) or Vector4(0, 0, 1, 0), startPos + forward)
	local scale = _FFILocalFuncs[147](Vector4(width, forwardNorm, width))
	local transform = scale * rotation

	local function command()
		_CScript.S089301670716120038480552023498570398(0, startColor)
		_CScript.S089301670716120038480552023498570398(1, endColor)
		_EngineFuncs[286](cylinderModel, transform)
		_FFILocalFuncs[95](cylinderModel, editorGradientShader)
	end

	AddCommand(command, flags)
end

local function DrawGrid(transform, flags)
	local drawTransform = transform:Clone()

	local function command()
		_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))
		_EngineFuncs[286](gridModel, drawTransform)
		_FFILocalFuncs[95](gridModel, editorTexturedShader)
	end

	AddCommand(command, bit.bor(flags or 0, 4194304, 8388608))
end

local function DrawCappedLine(startPos, endPos, width, startColor, endColor, flags)
	endColor = endColor or startColor

	DrawLine(startPos, endPos, width, startColor, endColor, flags)
	DrawSphere(Utils.Sphere(startPos, width), startColor, flags)
	DrawSphere(Utils.Sphere(endPos, width), endColor, flags)
end

local function DrawTriangle(transform, color, flags)
	local drawTransform = transform:Clone()

	local function command()
		_CScript.S089301670716120038480552023498570398(0, color)
		_EngineFuncs[286](triangleModel, drawTransform)
		_FFILocalFuncs[95](triangleModel, editorShader)
	end

	AddCommand(command, flags)
end

local function DrawQuad(transform, startColor, endColor, flags)
	local drawTransform = transform:Clone()
	endColor = endColor or startColor

	local function command()
		_CScript.S089301670716120038480552023498570398(0, startColor)
		_CScript.S089301670716120038480552023498570398(1, endColor)
		_EngineFuncs[286](planeModel, drawTransform)
		_FFILocalFuncs[95](planeModel, editorGradientXShader)
	end

	AddCommand(command, flags)
end

local function DrawUIQuad(transform, size, backgroundColor, radius, borderColor, borderSize, flags)
	local drawTransform = _FFILocalFuncs[118](transform, Vector4(size.x, 1, size.y))
	flags = bit.bor(flags or 0, bit.bor(4194304, 8388608))
	radius = radius or 0
	borderSize = borderSize or 0
	borderColor = borderColor or Vector4(0, 0, 0, 1)

	local function command()
		_CScript.S089301670716120038480552023498570398(0, backgroundColor)
		_CScript.S089301670716120038480552023498570398(1, borderColor)
		_CScript.S089301670716120038480552023498570398(2, Vector4(size.x, size.y, borderSize, radius))
		_EngineFuncs[286](planeModel, drawTransform)
		_FFILocalFuncs[95](planeModel, editorUIShader)
	end

	AddCommand(command, flags)
end

local function DrawUITexture(transform, texture, color, flags)
	local size = _CScript.S043300792042873622743434023498570(texture) * pixelPerCm
	local drawTransform = _FFILocalFuncs[118](transform, Vector4(size.x, 1, size.y))
	drawTransform = Utils.TranslateMatrixLocal(drawTransform, Vector4(-0.5, 0, 0.5))
	flags = bit.bor(flags or 0, bit.bor(4194304, 8388608))

	local function command()
		_CScript.S089301670716120038480552023498570398(0, color)
		_CScript.S0891183274272391766701500234985703984(4, texture)
		_EngineFuncs[286](planeModel, drawTransform)
		_FFILocalFuncs[95](planeModel, editorUITextureShader)
	end

	AddCommand(command, flags)
end

local function DrawCircle(center, normal, radius, color, flags)
	local perp = Utils.GetPerpendicular(normal)
	local transform = _FFILocalFuncs[145](normal, perp, center) * radius

	local function command()
		_CScript.S089301670716120038480552023498570398(0, color)
		_EngineFuncs[286](circleModel, transform)
		_FFILocalFuncs[95](circleModel, editorShader)
	end

	AddCommand(command, flags)
end

local function DrawHalfCircle(transform, radius, color, flags)
	local drawTransform = transform:Clone()
	endColor = endColor or startColor

	local function command()
		_CScript.S089301670716120038480552023498570398(0, color)
		_EngineFuncs[286](halfCircleModel, drawTransform)
		_FFILocalFuncs[95](halfCircleModel, editorShader)
	end

	AddCommand(command, flags)
end

local textTransform = Matrix(Vector4(1, 0, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 0, 1))
local drawTextFuncList = {
	_FFILocalFuncs[190],
	_FFILocalFuncs[191],
	_FFILocalFuncs[186],
	_FFILocalFuncs[188]
}

local function DrawText(transform, text, color, align, flags)
	local drawTextFunc = drawTextFuncList[align or 1]
	local scaledTextTransform = textTransform * fontScale

	local function command()
		_EngineFuncs[317](scaledTextTransform * transform)
		drawTextFunc(Vector4(0, 0, 0, 1), color, text, menuTextShader)
	end

	AddCommand(command, flags)
end

local function GetFontNorm()
	return 1 / (_CScript.S0190180016370266846161190234985703984251463252(editorFont) * fontScale)
end

local function GetTextSize(text)
	local size = _FFILocalFuncs[184](editorFont, text) * 0.3

	return Vector2(size.z - size.x, size.w - size.y)
end

local slotRenderParams = {
	Inputs = {
		Align = 2,
		Side = -1,
		Color = Vector4(0.1, 0.1, 0.9, 1)
	},
	Outputs = {
		Align = 3,
		Side = 1,
		Color = Vector4(0.9, 0.1, 0.1, 1)
	}
}

local function DrawSlot(slotTransform, slotName, slotType, scale, flags)
	local params = slotRenderParams[slotType]
	flags = bit.bor(flags, 256)
	local textTransform = _FFILocalFuncs[118](slotTransform, Vector4(params.Side, params.Side, 1) * scale * 0.06)
	local Xoffset = params.Side < 0 and 2 or 0.25
	textTransform.T = slotTransform.T - slotTransform.I * scale * Xoffset - slotTransform.K * scale * 0.4

	DrawCone(slotTransform.T, slotTransform.I * 2 * params.Side * scale, scale, params.Color, flags)
	DrawText(textTransform, slotName, Vector4(0, 0, 0, 1), params.Align, flags)
end

local function DrawPlug(plugTransform, scale, flags)
	DrawSphere(Utils.Sphere(plugTransform.T, scale), Vector4(1, 1, 1, 0.2), flags)
end

local function DrawHandle(origin, axis, width, color, flags)
	local handleTransform = origin:Clone()
	handleTransform.T = origin.T + axis

	DrawLine(origin.T, handleTransform.T, width * 0.5, color, color, flags)
	DrawCube(handleTransform * width, color, flags)
end

local function DrawMesh(transform, mesh, color, flags)
	local drawTransform = transform:Clone()

	local function command()
		_CScript.S089301670716120038480552023498570398(0, color)
		_EngineFuncs[286](mesh, drawTransform)
		_FFILocalFuncs[95](mesh, bit.band(flags or 0, 8388608) ~= 0 and editorTexturedShader or editorShader)
	end

	AddCommand(command, flags)
end

local function DrawMask(transform, color, flags)
	local drawTransform = transform:Clone()
	local stencilValue = bit.band(flags, 255)

	local function command(shader)
		_CScript.S089301670716120038480552023498570398(0, color)
		_CScript.S0170010379188055403283690234985703984251(stencilValue)
		_EngineFuncs[286](planeModel, drawTransform)
		_FFILocalFuncs[95](planeModel, shader)
	end

	AddCommand(command, bit.bor(flags, 2097152))
end

local function OutlineScene(scene, color)
	if scene.EditorMediaIndex ~= nil then
		AddFBXToScene_Outlined(scene.EditorMediaIndex, color, 1, nil, nil, 50)
	end

	for _, link in ipairs(scene.Links or {}) do
		local child = GetSceneChild(scene, link.Name or link.SrcPlug)

		if child ~= nil then
			OutlineScene(child, color)
		end
	end
end

local FreeDynMesh = {}
local NumDynMeshCreated = 0

local function GetNewDynMesh()
	local numFreeDynMesh = #FreeDynMesh

	if numFreeDynMesh > 0 then
		local mesh = FreeDynMesh[numFreeDynMesh]
		FreeDynMesh[numFreeDynMesh] = nil

		return mesh
	end

	NumDynMeshCreated = NumDynMeshCreated + 1

	return _CScript.S0425050575272361228949370234985703984251463(string.format("1 [DiskEditor %d] MESHDYN", NumDynMeshCreated))
end

local function ReleaseDynMesh(mesh)
	FreeDynMesh[#FreeDynMesh + 1] = mesh
end

local function SetFlags(...)
	drawFlags = bit.bor(drawFlags, ...)
end

local function UnsetFlags(...)
	drawFlags = bit.band(drawFlags, bit.bnot(bit.bor(...)))
end

local function HasAllFlags(...)
	local mask = bit.bor(...)

	return bit.band(drawFlags, mask) == mask
end

local function HasAnyFlags(...)
	return bit.band(drawFlags, bit.bor(...)) ~= 0
end

local function Update(hands)
	for i = 1, 2 do
		if hands[i].RenderSettings.Show then
			local color = hands[i].Color:Clone()
			color.w = 0.5

			INPUT_DisplayController(i, 1, color, hands[i].RenderSettings.Model, nil, hands[i].RenderSettings.ExtraModels)
		end
	end
end

local function IsReady()
	return _CScript.S0427097092706268675145110234985703984251(sphereModel) and _CScript.S0427097092706268675145110234985703984251(cubeModel) and _CScript.S0427097092706268675145110234985703984251(cylinderModel) and _CScript.S0427097092706268675145110234985703984251(coneModel) and _CScript.S0427097092706268675145110234985703984251(planeModel) and _CScript.S0427097092706268675145110234985703984251(triangleModel) and _CScript.S0427097092706268675145110234985703984251(circleModel) and _CScript.S0427097092706268675145110234985703984251(halfCircleModel) and _CScript.S0427097092706268675145110234985703984251(gearModel) and _CScript.S0427097092706268675145110234985703984251(gridModel) and _CScript.S0427097092706268675145110234985703984251(editorFont)
end

return {
	Execute = Execute,
	Update = Update,
	SwapRenderQueue = SwapRenderQueue,
	DrawSphere = DrawSphere,
	DrawCube = DrawCube,
	DrawGear = DrawGear,
	DrawGrid = DrawGrid,
	DrawCone = DrawCone,
	DrawLine = DrawLine,
	DrawCappedLine = DrawCappedLine,
	DrawTriangle = DrawTriangle,
	DrawQuad = DrawQuad,
	DrawUIQuad = DrawUIQuad,
	DrawUITexture = DrawUITexture,
	DrawCircle = DrawCircle,
	DrawHalfCircle = DrawHalfCircle,
	DrawText = DrawText,
	DrawSlot = DrawSlot,
	DrawPlug = DrawPlug,
	DrawHandle = DrawHandle,
	DrawMesh = DrawMesh,
	DrawMask = DrawMask,
	OutlineScene = OutlineScene,
	GetTextSize = GetTextSize,
	GetFontNorm = GetFontNorm,
	GetNewDynMesh = GetNewDynMesh,
	ReleaseDynMesh = ReleaseDynMesh,
	SetFlags = SetFlags,
	UnsetFlags = UnsetFlags,
	HasAllFlags = HasAllFlags,
	HasAnyFlags = HasAnyFlags,
	IsReady = IsReady,
	Font = editorFont,
	FontScale = fontScale
}
