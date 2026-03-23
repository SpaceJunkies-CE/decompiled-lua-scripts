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

local MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")
SimpleGaugeShader = _EngineFuncs[292]([[
	#define PI2 6.2832
	#define PI 3.14159

	#define ANTIALIAS 0.01
	#define COLOR_MAIN FBX_vector1
	#define COLOR_BACKGROUND FBX_vector2

	#define RATIO FBX_vector0.x
	#define RADIUS FBX_vector0.y
	#define HALF_BORDER FBX_vector0.z

	float2 centeredCoord = TexCoord - float2(0.5,0.5);
	float radius = length(centeredCoord);
	float angle = atan2(centeredCoord.x, centeredCoord.y);
	angle += ( angle < 0 ) ? PI2 : 0;
	
	float distFromRadius = radius - RADIUS;
	float antiAliasFactor = distFromRadius < 0.0 ? 1.0 - saturate( (distFromRadius + HALF_BORDER) / -ANTIALIAS) : 1.0 - saturate( (distFromRadius - HALF_BORDER) / ANTIALIAS);

	float angleMax = RATIO * PI2;
	float4 R = (angle < angleMax ? COLOR_MAIN : COLOR_BACKGROUND ) * antiAliasFactor;

	RETURN(R);
]])
SimpleAdditiveShader = _EngineFuncs[292]([[
		float4 albedoMult = float4(1, 1, 1, 1) - FBX_vector0;
		float4 R = FETCH_B(tx0,TexCoord);
		R.xyz *= R.w * albedoMult.w;
		R.xyz *= albedoMult.xyz;
		R.w = 0;  // Additive
		RETURN(R);
]])
GaugeMaskShader = _EngineFuncs[292]([[
	#define GAUGE_RATIO FBX_vector1.x
	#define BKG_ALPHA FBX_vector1.y

	float4 albedoMult = float4(1, 1, 1, 1) - FBX_vector0;
	float4 R = FETCH_B(tx0,TexCoord);
	R = TexCoord.x < GAUGE_RATIO ? R * albedoMult : R * float4(0, 0, 0, BKG_ALPHA);
	RETURN(R);
]])
SimpleQuadShader = _EngineFuncs[292]([[
	#define LEFT FBX_vector1.x
	#define BOTTOM FBX_vector1.y
	#define WIDTH FBX_vector1.z
	#define HEIGHT FBX_vector1.w
	#define COLOR FBX_vector0
	#define ANTIALIAS 0.001
	#define THICKNESS FBX_vector2.x

	float4 outer = DrawQuad(LEFT, BOTTOM + HEIGHT, WIDTH, HEIGHT, TexCoord, ANTIALIAS);
	float4 inner = DrawQuad(LEFT + THICKNESS, BOTTOM + HEIGHT - THICKNESS, WIDTH - THICKNESS*2, HEIGHT-THICKNESS*2, TexCoord, ANTIALIAS);

	float4 R = (outer - inner) * COLOR;

	RETURN(R);
]], ShaderDrawQuadFunc)

function NewWidgetImageInstance(imageData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	imageData = imageData or {}
	self.WidgetType = "Image"
	self.WidgetData = imageData
	self.WidgetBinding = NewWidgetBinding(self, imageData.Label)

	if isVisibleOverride == nil then
		isVisibleOverride = imageData.IsVisible
	end

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride, alphaOverride or imageData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(imageData.LocalPosition, imageData.LocalAngle, imageData.LocalScale, isVisibleOverride, alphaOverride or imageData.Alpha)
	end

	if imageData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, imageData.TweensData)
	end

	self.WidgetBinding.AddSubWidgetsData(imageData.SubWidgets)

	self.TextureName = imageData.TextureName
	self.ImageWidth = imageData.ImageWidth
	self.ImageHeight = imageData.ImageHeight
	self.SelfIllum = imageData.SelfIllum
	self.Color = imageData.Color
	self.UITransparency = imageData.UITransparency
	self.UITransparencyAlpha = imageData.UITransparencyAlpha
	self.UITransparencyGamma = imageData.UITransparencyGamma
	self.PreUITransparency = imageData.PreUITransparency
	self.FbxWidgetData = imageData.FbxWidgetData
	self.IsVisibleInMirror = imageData.IsVisibleInMirror
	self.IsHiddenInFirstPersonView = imageData.IsHiddenInFirstPersonView
	self.UseVRCameraCorrection = imageData.UseVRCameraCorrection
	self.NoBackface = imageData.NoBackface
	self.UseShaderName = imageData.UseShaderName
	self.MeshMediaIndex = nil
	self.TextureMediaIndex = nil
	self.ScreenScale = nil
	self.IsMeshSetup = false
	self.FbxWidgetInstance = nil
	self.IsPendingTexture = false
	self.PendingTextureMediaIndex = nil
	self.PendingTextureName = nil

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:ImageCreate")

		if self.NoBackface then
			self.MeshMediaIndex = _CScript.S04260337395015127791801002349857("1 1 5 2 [WidgetImage" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "] MODEL")
		else
			self.MeshMediaIndex = _CScript.S04260337395015127791801002349857("1 3 5 2 [WidgetImage" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "] MODEL")
		end

		if self.FbxWidgetData then
			self.FbxWidgetInstance = NewWidgetFbxInstance(self.FbxWidgetData)
			self.FbxWidgetInstance.RenderInTexture = true
			self.TextureName = self.FbxWidgetInstance.RenderTextureName

			self.FbxWidgetInstance.Create()
		end

		if self.TextureName then
			self.TextureMediaIndex = _CScript.S04260337395015127791801002349857(self.GetTexturePathFromTextureName(self.TextureName))
		end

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

		if self.FbxWidgetInstance then
			self.FbxWidgetInstance.Destroy()

			self.FbxWidgetInstance = nil
		end

		self.MeshMediaIndex = nil
		self.TextureMediaIndex = nil
		self.PendingTextureMediaIndex = nil

		_CScript.S0739085425373811416208320234985()
	end

	function self.GetTexturePathFromTextureName(textureName)
		if type(textureName) == "number" then
			return _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Pictos", textureName, "TexturePath")
		end

		return textureName
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:ImageUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		if self.FbxWidgetInstance then
			self.FbxWidgetInstance.UpdateState(dt)
		end

		if self.IsPendingTexture and (self.PendingTextureMediaIndex == nil or _CScript.S0427097092706268675145110234985703984251(self.PendingTextureMediaIndex)) then
			self.TextureName = self.PendingTextureName
			self.TextureMediaIndex = self.PendingTextureMediaIndex
			self.ScreenScale = nil
			self.PendingTextureName = nil
			self.PendingTextureMediaIndex = nil
			self.IsPendingTexture = false
			self.IsMeshSetup = false
		end

		if not self.IsMeshSetup and self.MeshMediaIndex and _CScript.S0427097092706268675145110234985703984251(self.MeshMediaIndex) and (self.TextureMediaIndex == nil or _CScript.S0427097092706268675145110234985703984251(self.TextureMediaIndex)) then
			if self.UseShaderName then
				local shader = nil

				if self.UseShaderName == "SimpleGauge" then
					shader = SimpleGaugeShader
				elseif self.UseShaderName == "SimpleAdditive" then
					shader = SimpleAdditiveShader
				elseif self.UseShaderName == "GaugeMask" then
					shader = GaugeMaskShader
				elseif self.UseShaderName == "SimpleQuad" then
					shader = SimpleQuadShader
				end

				if shader then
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

					_CScript.S08620667089072943714790102349857039842514632527(self.MeshMediaIndex, 0, shader, shaderRef)
				end
			elseif not self.UITransparency and not self.PreUITransparency then
				_FFILocalFuncs[105](self.MeshMediaIndex, 0, 9)
			end

			if self.SelfIllum then
				_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 3, Vector4(0, 0, 0, self.SelfIllum))
			end

			if self.Color then
				_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 4, self.Color)
			end

			if self.TextureMediaIndex ~= nil then
				_CScript.S09141530780898188106153502349857039842514632(self.MeshMediaIndex, 0, 0, 0, self.TextureMediaIndex)

				self.ScreenScale = self.ComputeScreenScale()
			else
				self.ScreenScale = nil
			end

			if not self.IsVisibleInMirror then
				_FFILocalFuncs[102](self.MeshMediaIndex, -1, bit.bor(2, 4))
			else
				_FFILocalFuncs[102](self.MeshMediaIndex, -1, 4)
			end

			if self.IsHiddenInFirstPersonView then
				_FFILocalFuncs[102](self.MeshMediaIndex, -1, 1)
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

		if self.FbxWidgetInstance then
			self.FbxWidgetInstance.UpdateMatrix()
		end

		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)

		if self.IsMeshSetup and self.WidgetBinding.GlobalIsVisible and self.TextureMediaIndex then
			local sceneGlobalMatrix = self.WidgetBinding.GlobalMatrix:Clone()
			sceneGlobalMatrix.I = sceneGlobalMatrix.I * self.ScreenScale.x
			sceneGlobalMatrix.J = sceneGlobalMatrix.J * self.ScreenScale.y

			_EngineFuncs[286](self.MeshMediaIndex, sceneGlobalMatrix)

			if self.UseVRCameraCorrection then
				_CScript.S08720741047313012357786202349857039842514632527(self.MeshMediaIndex, true)
			end

			if self.UITransparency then
				if self.Color then
					_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 4, self.Color)
				end

				if self.UseVRCameraCorrection then
					AddFBXToScene_Overlay_Transparency(self.MeshMediaIndex, (self.UITransparencyAlpha or 1) * self.WidgetBinding.GlobalAlpha, Vector4(), true, self.UITransparencyGamma)
				else
					AddFBXToScene_UI_Transparency(self.MeshMediaIndex, (self.UITransparencyAlpha or 1) * self.WidgetBinding.GlobalAlpha, Vector4(), true, self.UITransparencyGamma)
				end
			elseif self.PreUITransparency then
				if self.Color then
					_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 4, self.Color)
				end

				AddFBXToScene_Pre_UI_Transparency(self.MeshMediaIndex, (self.UITransparencyAlpha or 1) * self.WidgetBinding.GlobalAlpha, nil, 0.5, self.UITransparencyGamma, 1)
			else
				if self.Color then
					_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 4, self.Color)
				end

				AddFBXToScene(self.MeshMediaIndex)
			end
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsMatrix()
	end

	function self.IsReady()
		return self.IsMeshSetup and self.WidgetBinding.AreSubWidgetsReady()
	end

	function self.SetTextureName(textureName)
		if textureName ~= self.TextureName then
			if self.PendingTextureMediaIndex ~= nil then
				self.PendingTextureMediaIndex = nil
				self.PendingTextureName = nil
			end

			if textureName ~= nil then
				local texturePath = self.GetTexturePathFromTextureName(textureName)
				self.PendingTextureMediaIndex = texturePath and _CScript.S04260337395015127791801002349857(texturePath) or nil
				self.PendingTextureName = textureName
			end

			self.IsPendingTexture = true
		end
	end

	function self.SetTextureMediaIndex(textureMediaIndex)
		if textureMediaIndex ~= self.TextureMediaIndex then
			if self.PendingTextureMediaIndex ~= nil then
				self.PendingTextureMediaIndex = nil
				self.PendingTextureName = nil
			end

			if textureMediaIndex ~= nil then
				self.PendingTextureMediaIndex = textureMediaIndex
				self.PendingTextureName = _EngineFuncs[295](textureMediaIndex)
			end

			self.IsPendingTexture = true
		end
	end

	function self.SetFbxWidgetData(fbxWidgetData)
		if fbxWidgetData ~= self.FbxWidgetData then
			if self.FbxWidgetInstance then
				self.FbxWidgetInstance.Destroy()

				self.FbxWidgetInstance = nil

				self.SetTextureMediaIndex(nil)
			end

			self.FbxWidgetData = fbxWidgetData

			if fbxWidgetData and self.WidgetBinding.IsCreated then
				self.FbxWidgetInstance = NewWidgetFbxInstance(self.FbxWidgetData)
				self.FbxWidgetInstance.RenderInTexture = true

				self.FbxWidgetInstance.Create()
				self.SetTextureMediaIndex(self.FbxWidgetInstance.RenderTextureMediaIndex)
			end
		end
	end

	return self
end

function PreloadWidgetImageData(widgetData)
	if widgetData.TextureName and type(widgetData.TextureName) ~= "number" then
		MEDIA_Preload(widgetData.TextureName)
	end

	if widgetData.FbxWidgetData then
		WIDGET_PreloadWidget(widgetData.FbxWidgetData)
	end
end

WIDGET_RegisterWidgetType("Image", NewWidgetImageInstance, PreloadWidgetImageData)
