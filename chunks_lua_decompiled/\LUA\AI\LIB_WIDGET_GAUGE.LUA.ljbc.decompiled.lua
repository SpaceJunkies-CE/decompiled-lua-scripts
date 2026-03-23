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

local CircleGaugeShader = _EngineFuncs[292]([[
	#define PI2 6.2832
	#define PI 3.14159

	#define COLOR_MAIN FBX_vector1
	#define COLOR_BACKGROUND FBX_vector2
	#define COLOR_BORDER FBX_vector3
	#define BORDER_SIZE FBX_vector0.z
	#define HALF_WIDTH 0.5
	#define CHUNK_NUMBER FBX_vector0.w
	#define CHUNK_SPACING BORDER_SIZE
	#define RATIO FBX_vector0.x

	#define ANTIALIAS 0.02

	float THICKNESS = FBX_vector0.y;
	float HALF_THICKNESS = (THICKNESS * 0.5);
	float RADIUS_MAX = 0.5 - BORDER_SIZE - ANTIALIAS;
	float RADIUS_MIN = RADIUS_MAX - THICKNESS;
	float RADIUS = (RADIUS_MAX + RADIUS_MIN) * 0.5;

	float HALF_CHUNK_SPACING = (CHUNK_SPACING * 0.5);
	float CHUNK_SIZE = 1.0 / CHUNK_NUMBER;

	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	float radius = length(centeredCoord);
	float angle = atan2(centeredCoord.x, centeredCoord.y);
	angle += ( angle < 0 ) ? PI2 : 0;
	float distFromRadius = radius - RADIUS;
	
	float borderAntiAliasFactor = distFromRadius < 0.0 ? 1.0 - saturate( (distFromRadius + HALF_THICKNESS + BORDER_SIZE) / -ANTIALIAS) : 1.0 - saturate( (distFromRadius - HALF_THICKNESS - BORDER_SIZE) / ANTIALIAS);
	float4 borderColor = COLOR_BORDER * borderAntiAliasFactor;

	float gaugeAntiAliasFactor = distFromRadius < 0.0 ? 1.0 - saturate( (distFromRadius + HALF_THICKNESS) / -ANTIALIAS) : 1.0 - saturate( (distFromRadius - HALF_THICKNESS) / ANTIALIAS);
	float4 gaugeColor = (angle < RATIO * PI2 ? COLOR_MAIN : COLOR_BACKGROUND );

	float4 R =lerp(borderColor, gaugeColor, gaugeAntiAliasFactor);
	R.a = 0;

	RETURN(R);

]])
local LineGaugeShader = _EngineFuncs[292]([[
	#define COLOR_MAIN FBX_vector1
	#define COLOR_BACKGROUND FBX_vector2
	#define COLOR_BORDER FBX_vector3
	#define BORDER_SIZE FBX_vector0.z
	#define HALF_WIDTH 0.5
	#define CHUNK_NUMBER FBX_vector0.w
	#define CHUNK_SPACING BORDER_SIZE
	#define RATIO FBX_vector0.x

	float HALF_THICKNESS = (FBX_vector0.y * 0.5);
	float HALF_WIDTH_MINUS_BORDER = (HALF_WIDTH - BORDER_SIZE);
	float HALF_THICKNESS_MINUS_BORDER = (HALF_THICKNESS - BORDER_SIZE);

	float HALF_CHUNK_SPACING = (CHUNK_SPACING * 0.5);
	float CHUNK_SIZE = 1.0 / CHUNK_NUMBER;

	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	float coordRatio = (centeredCoord.x + HALF_WIDTH_MINUS_BORDER) / (HALF_WIDTH_MINUS_BORDER * 2.0);
	float chunkModulo = coordRatio % CHUNK_SIZE;

	float4 borderColor = centeredCoord.x > -HALF_WIDTH && centeredCoord.x < HALF_WIDTH && centeredCoord.y > -HALF_THICKNESS && centeredCoord.y < HALF_THICKNESS ? COLOR_BORDER : float4(0, 0, 0, 0);
	
	float4 innerColor = (coordRatio < RATIO ? COLOR_MAIN : COLOR_BACKGROUND ); 
	innerColor = coordRatio>HALF_CHUNK_SPACING && coordRatio< (1 - HALF_CHUNK_SPACING) && (chunkModulo<HALF_CHUNK_SPACING || chunkModulo>CHUNK_SIZE-HALF_CHUNK_SPACING) ? borderColor : innerColor;

	float4 resultColor = coordRatio>=0 && coordRatio<=1 ? innerColor : borderColor;
	resultColor = centeredCoord.y > -HALF_THICKNESS_MINUS_BORDER && centeredCoord.y < HALF_THICKNESS_MINUS_BORDER ? resultColor : borderColor;

	RETURN(resultColor);
]])

function NewWidgetGaugeInstance(gaugeData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	gaugeData = gaugeData or {}
	self.WidgetType = "Gauge"
	self.WidgetData = gaugeData
	self.WidgetBinding = NewWidgetBinding(self, gaugeData.Label)

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride or gaugeData.IsVisible, alphaOverride or gaugeData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(gaugeData.LocalPosition, gaugeData.LocalAngle, gaugeData.LocalScale, isVisibleOverride or gaugeData.IsVisible, alphaOverride or gaugeData.Alpha)
	end

	if gaugeData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, gaugeData.TweensData)
	end

	self.WidgetBinding.AddSubWidgetsData(gaugeData.SubWidgets)

	self.Resolution = gaugeData.Resolution or 256
	self.ImageWidth = gaugeData.ImageWidth
	self.ImageHeight = gaugeData.ImageHeight
	self.MainColor = gaugeData.MainColor or Vector4(1, 1, 1, 1)
	self.BackgroundColor = gaugeData.BackgroundColor or Vector4(0, 0, 0, 1)
	self.BorderColor = gaugeData.BorderColor or Vector4(1, 1, 1, 1) * 0.1
	self.UITransparency = gaugeData.UITransparency
	self.UITransparencyAlpha = gaugeData.UITransparencyAlpha
	self.UITransparencyGamma = gaugeData.UITransparencyGamma
	self.PreUITransparency = gaugeData.PreUITransparency
	self.IsVisibleInMirror = gaugeData.IsVisibleInMirror
	self.UseVRCameraCorrection = gaugeData.UseVRCameraCorrection
	self.Ratio = gaugeData.Ratio or 0
	self.Thickness = gaugeData.Thickness or 0.05
	self.Border = gaugeData.Border or 0.005
	self.ChunkCount = gaugeData.ChunkCount or 1
	self.NoBackface = gaugeData.NoBackface
	self.IsCircle = gaugeData.IsCircle
	self.MeshMediaIndex = nil
	self.TextureMediaIndex = nil
	self.ScreenScale = nil
	self.IsMeshSetup = false

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:GaugeCreate")

		if self.NoBackface then
			self.MeshMediaIndex = _CScript.S04260337395015127791801002349857("1 1 5 2 [WidgetGauge" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "] MODEL")
		else
			self.MeshMediaIndex = _CScript.S04260337395015127791801002349857("1 3 5 2 [WidgetGauge" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "] MODEL")
		end

		self.TextureMediaIndex = _CScript.S04260337395015127791801002349857("W:" .. self.Resolution .. " H:" .. self.Resolution .. " B:4 T:0 Z:0 S:0 M:1 C:00000000 [GaugeWidget] VOID")

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.Create()
	end

	function self.Destroy()
		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:ImageDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		_EngineFuncs[296](self.MeshMediaIndex)

		self.MeshMediaIndex = nil
		self.TextureMediaIndex = nil

		_CScript.S0739085425373811416208320234985()
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:GaugeUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		if not self.IsMeshSetup and self.MeshMediaIndex and _CScript.S0427097092706268675145110234985703984251(self.MeshMediaIndex) and _CScript.S0427097092706268675145110234985703984251(self.TextureMediaIndex) then
			local shaderRef = nil

			if self.UITransparency then
				LastParallelRender = LastParallelRender or _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\LAST_PARALLEL_RENDER.LUA")
				shaderRef = _EngineFuncs[357](LastParallelRender, "GetShaderTransparencySpecial")
			elseif self.PreUITransparency then
				shaderRef = PreUITranspShader
			else
				shaderRef = Shader_Transp

				_FFILocalFuncs[105](self.MeshMediaIndex, 0, 2)
			end

			if self.IsCircle then
				_CScript.S08620667089072943714790102349857039842514632527(self.MeshMediaIndex, 0, CircleGaugeShader, shaderRef)
			else
				_CScript.S08620667089072943714790102349857039842514632527(self.MeshMediaIndex, 0, LineGaugeShader, shaderRef)
			end

			_CScript.S09141530780898188106153502349857039842514632(self.MeshMediaIndex, 0, 0, 0, self.TextureMediaIndex)

			self.ScreenScale = self.ComputeScreenScale()

			if not self.IsVisibleInMirror then
				_FFILocalFuncs[102](self.MeshMediaIndex, -1, bit.bor(2, 4))
			else
				_FFILocalFuncs[102](self.MeshMediaIndex, -1, 4)
			end

			_CScript.S079415460045239319249421023498570398425146(self.MeshMediaIndex, true)

			self.IsMeshSetup = true
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.ComputeScreenScale()
		local textureSize = _CScript.S043300792042873622743434023498570(self.TextureMediaIndex)
		textureSize.x = math.max(textureSize.x, 1)
		textureSize.y = math.max(textureSize.y, 1)

		if self.ImageWidth and not self.ImageHeight then
			local height = textureSize.y / textureSize.x * self.ImageWidth

			return Vector4(self.ImageWidth, height, self.ImageWidth)
		elseif self.ImageHeight and not self.ImageWidth then
			local width = textureSize.x / textureSize.y * self.ImageHeight

			return Vector4(width, self.ImageHeight, width)
		elseif self.ImageWidth and self.ImageHeight then
			return Vector4(self.ImageWidth, self.ImageHeight, self.ImageWidth)
		end

		return Vector4(textureSize.x, textureSize.y, textureSize.x)
	end

	function self.SetImageSize(imageWidth, imageHeight)
		if imageWidth ~= self.ImageWidth or imageHeight ~= self.ImageHeight then
			self.ImageWidth = imageWidth
			self.ImageHeight = imageHeight

			if self.TextureMediaIndex ~= nil and _CScript.S0427097092706268675145110234985703984251(self.TextureMediaIndex) then
				self.ScreenScale = self.ComputeScreenScale()
			end
		end
	end

	function self.UpdateMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:ImageUpdateMatrix")
		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)

		if self.IsMeshSetup and self.WidgetBinding.GlobalIsVisible and self.TextureMediaIndex then
			local sceneGlobalMatrix = self.WidgetBinding.GlobalMatrix:Clone()
			sceneGlobalMatrix.I = sceneGlobalMatrix.I * self.ScreenScale.x
			sceneGlobalMatrix.J = sceneGlobalMatrix.J * self.ScreenScale.y

			_EngineFuncs[286](self.MeshMediaIndex, sceneGlobalMatrix)

			if self.UseVRCameraCorrection then
				_CScript.S08720741047313012357786202349857039842514632527(self.MeshMediaIndex, true)
			end

			_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 0, Vector4(self.Ratio, self.Thickness, self.Border, self.ChunkCount))
			_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 1, self.MainColor * self.WidgetBinding.GlobalAlpha)
			_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 2, self.BackgroundColor * self.WidgetBinding.GlobalAlpha)
			_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 3, self.BorderColor * self.WidgetBinding.GlobalAlpha)

			if self.UITransparency then
				if self.UseVRCameraCorrection then
					AddFBXToScene_Overlay_Transparency(self.MeshMediaIndex, (self.UITransparencyAlpha or 1) * self.WidgetBinding.GlobalAlpha, Vector4(), true, self.UITransparencyGamma)
				else
					AddFBXToScene_UI_Transparency(self.MeshMediaIndex, (self.UITransparencyAlpha or 1) * self.WidgetBinding.GlobalAlpha, Vector4(), true, self.UITransparencyGamma)
				end
			elseif self.PreUITransparency then
				AddFBXToScene_Pre_UI_Transparency(self.MeshMediaIndex, (self.UITransparencyAlpha or 1) * self.WidgetBinding.GlobalAlpha, nil, 0.5, self.UITransparencyGamma, 1)
			else
				AddFBXToScene(self.MeshMediaIndex)
			end
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsMatrix()
	end

	function self.IsReady()
		return self.IsMeshSetup and self.WidgetBinding.AreSubWidgetsReady()
	end

	return self
end

WIDGET_RegisterWidgetType("Gauge", NewWidgetGaugeInstance, nil)
