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

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
DefaultFontShader = _EngineFuncs[292]([[
		float4 ReturnColor = FETCH_B(tx0,TexCoord);
		
		ReturnColor.a = vector0.a * ReturnColor.r;
		ReturnColor.rgb = vector0.bgr;

        RETURN(ReturnColor);
		]])
OutlinedFontShader = _EngineFuncs[292]([[
	#define OUTLINE_SIZE vector1.x
	#define OUTLINE_SIZE_INV vector1.y

	float4 ReturnColor = FETCH_B(tx0,TexCoord);
	float DistanceToBorderPixels = ReturnColor.g;

	float BorderFactor = clamp((OUTLINE_SIZE - DistanceToBorderPixels) * OUTLINE_SIZE_INV, 0, 1);
	BorderFactor = pow(BorderFactor, 0.5);

	ReturnColor.rgb = vector2.bgr * BorderFactor;
	ReturnColor.a = vector2.a * BorderFactor;

	RETURN(ReturnColor);
]])
AllTextWidgets = {}

local function AllTextWidgets_UpdateLocalization()
	for _, text in pairs(AllTextWidgets) do
		if text.LocParams then
			text.ApplyLocParams()
		elseif text.IsLocalized and text.Text then
			text.FinalText = LOC(text.Text)

			text.SetRegisterToRender(true)
		end
	end
end

function OnLanguageChange()
	LOC_CleanCache()
	AllTextWidgets_UpdateLocalization()
end

function NewWidgetTextInstance(textData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	textData = textData or {}
	self.WidgetType = "Text"
	self.WidgetData = textData
	self.WidgetBinding = NewWidgetBinding(self, textData.Label)

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride or textData.IsVisible, alphaOverride or textData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(textData.LocalPosition, textData.LocalAngle, textData.LocalScale, isVisibleOverride or textData.IsVisible, alphaOverride or textData.Alpha)
	end

	if textData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, textData.TweensData)
	end

	self.WidgetBinding.AddSubWidgetsData(textData.SubWidgets)

	self.Text = textData.Text
	self.IsLocalized = textData.IsLocalized or false
	self.Color = textData.Color or Vector4(1, 1, 1, 1)
	self.BoxSize = textData.BoxSize or Vector2(100, 50)
	self.PixelsByCm = textData.PixelsByCm or 4
	self.FontName = textData.FontName or FONTS.WidgetsDefault.Font
	self.FontSize = textData.FontSize or FONTS.WidgetsDefault.Size
	self.FontOptions = textData.FontOptions or FONTS.WidgetsDefault.Options
	self.FontAdditionalSets = textData.FontAdditionalSets or FONTS.WidgetsDefault.Sets
	self.Alignment = textData.Alignment or 3
	self.TextureHeight = self.BoxSize.y * self.PixelsByCm
	self.TextureWidth = self.BoxSize.x * self.PixelsByCm
	self.AnchorRelativePositionFromBoxSize = textData.AnchorRelativePositionFromBoxSize
	self.OutlineColor = textData.OutlineColor or Vector4(0, 0, 0, 1)
	self.OutlineSize = textData.OutlineSize or 7.5
	self.SelfIllum = textData.SelfIllum
	self.UITransparency = textData.UITransparency
	self.UITransparencyAlpha = textData.UITransparencyAlpha
	self.UITransparencyGamma = textData.UITransparencyGamma
	self.PreUITransparency = textData.PreUITransparency
	self.IsVisibleInMirror = textData.IsVisibleInMirror
	self.UseVRCameraCorrection = textData.UseVRCameraCorrection
	self.NoBackface = textData.NoBackface
	self.NoDownScaleToBoxSize = self.NoDownScaleToBoxSize
	self.OnTextRenderedCallback = nil
	self.FontMediaIndex = nil
	self.FontShader = nil
	self.FontOutlineShader = nil
	self.MeshMediaIndex = nil
	self.TextureMediaIndex = nil
	self.IsMeshSetup = false
	self.IsRegisterToRender = false
	self.ExtendAABB = Vector4()
	self.IsTextJustRendered = nil
	self.FinalText = nil

	if self.Text then
		if self.IsLocalized then
			self.FinalText = LOC(self.Text)
		else
			self.FinalText = self.Text
		end
	end

	function self.Create()
		if not LanguageChangedRegistered then
			LanguageChangedRegistered = true

			_EngineFuncs[377](264, "OnLanguageChange")
		end

		_CScript.S07370095462542705278295602349857("Widget:TextCreate")

		self.FontMediaIndex = self.MEDIA_CreateFont(self.FontName, FONTS.WidgetsDefault.Size, self.FontOptions, self.FontAdditionalSets)
		self.FontShader = DefaultFontShader
		self.FontOutlineShader = OutlinedFontShader

		if self.NoBackface then
			self.MeshMediaIndex = _CScript.S04260337395015127791801002349857("1 1 5 2 [WidgetText" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "] MODEL")
		else
			self.MeshMediaIndex = _CScript.S04260337395015127791801002349857("1 3 5 2 [WidgetText" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "] MODEL")
		end

		self.TextureMediaIndex = _CScript.S04260337395015127791801002349857("W:" .. self.TextureWidth .. " H:" .. self.TextureHeight .. " B:4 T:0 Z:0 S:0 M:1 [WidgetText" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "] VOID")

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()

		AllTextWidgets[self.WidgetBinding.WidgetUID] = self

		self.WidgetBinding.Create()
	end

	function self.Destroy()
		AllTextWidgets[self.WidgetBinding.WidgetUID] = nil

		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:TextDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		_EngineFuncs[296](self.TextureMediaIndex)
		_EngineFuncs[296](self.MeshMediaIndex)

		self.FontMediaIndex = nil
		self.FontShader = nil
		self.FontOutlineShader = nil
		self.MeshMediaIndex = nil
		self.TextureMediaIndex = nil

		self.SetRegisterToRender(false)
		_CScript.S0739085425373811416208320234985()
	end

	function self.SetLocParams(locParams)
		self.LocParams = locParams

		self:ApplyLocParams()
	end

	function self.ApplyLocParams()
		local lp = self.LocParams

		if lp then
			if lp.AppendFunction then
				self.FinalText = lp:AppendFunction()

				self.SetRegisterToRender(true)
			elseif lp.Append then
				self.FinalText = LOC(lp.Id) .. lp.Append

				self.SetRegisterToRender(true)
			end
		end
	end

	function self.SetText(text, isLocalized)
		if self.Text ~= text or self.IsLocalized ~= isLocalized then
			self.Text = text

			if isLocalized ~= nil then
				self.IsLocalized = isLocalized
			end

			self.FinalText = nil

			if self.Text then
				if self.IsLocalized then
					self.FinalText = LOC(self.Text)
				else
					self.FinalText = self.Text
				end
			end

			self.SetRegisterToRender(true)
		end
	end

	function self.SetColor(color)
		if self.Color ~= color then
			self.Color = color

			self.SetRegisterToRender(true)
		end
	end

	function self.SetSelfIllum(selfIllum)
		if self.SelfIllum ~= selfIllum then
			self.SelfIllum = selfIllum

			if self.IsMeshSetup and self.MeshMediaIndex then
				_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 3, Vector4(0, 0, 0, self.SelfIllum))
			end
		end
	end

	function self.MEDIA_CreateFont(font, size, options, additionalSet)
		options = options or "a"
		additionalSet = additionalSet or ""
		local fontName = "'" .. font .. "' " .. size .. " " .. options .. " " .. additionalSet .. " FONT"
		local fontIndex = _CScript.S04260337395015127791801002349857(fontName)

		return fontIndex
	end

	function self.GetExtendAABB()
		local extendAABB = self.ExtendAABB:Clone()

		if self.AnchorRelativePositionFromBoxSize then
			local positionFromBoxSize = Vector4(self.BoxSize.x * self.AnchorRelativePositionFromBoxSize.x, self.BoxSize.y * self.AnchorRelativePositionFromBoxSize.y) * 0.5
			extendAABB.x = extendAABB.x - positionFromBoxSize.x
			extendAABB.y = extendAABB.y - positionFromBoxSize.y
			extendAABB.z = extendAABB.z - positionFromBoxSize.x
			extendAABB.w = extendAABB.w - positionFromBoxSize.y
		end

		return extendAABB
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:TextUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		if self.IsTextJustRendered then
			if self.OnTextRenderedCallback then
				self:OnTextRenderedCallback()
			end

			self.IsTextJustRendered = nil
		end

		if not self.IsMeshSetup and self.MeshMediaIndex and _CScript.S0427097092706268675145110234985703984251(self.FontMediaIndex) and _CScript.S0427097092706268675145110234985703984251(self.MeshMediaIndex) and _CScript.S0427097092706268675145110234985703984251(self.TextureMediaIndex) then
			if self.SelfIllum then
				_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 3, Vector4(0, 0, 0, self.SelfIllum))
			end

			if not self.UITransparency and not self.PreUITransparency then
				_FFILocalFuncs[105](self.MeshMediaIndex, 0, 9)
			end

			if not self.IsVisibleInMirror then
				_FFILocalFuncs[102](self.MeshMediaIndex, -1, bit.bor(2, 4))
			else
				_FFILocalFuncs[102](self.MeshMediaIndex, -1, 4)
			end

			_CScript.S09141530780898188106153502349857039842514632(self.MeshMediaIndex, 0, 0, 0, self.TextureMediaIndex)
			_CScript.S079415460045239319249421023498570398425146(self.MeshMediaIndex, true)
			self.SetRegisterToRender(true)

			self.IsMeshSetup = true
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.UpdateMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:TextUpdateMatrix")
		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)

		if self.IsMeshSetup and self.WidgetBinding.GlobalIsVisible then
			local sceneGlobalMatrix = self.WidgetBinding.GlobalMatrix:Clone()
			sceneGlobalMatrix.I = sceneGlobalMatrix.I * self.BoxSize.x
			sceneGlobalMatrix.J = sceneGlobalMatrix.J * self.BoxSize.y

			if self.AnchorRelativePositionFromBoxSize then
				local positionFromBoxSize = Vector4(self.BoxSize.x * self.AnchorRelativePositionFromBoxSize.x, self.BoxSize.y * self.AnchorRelativePositionFromBoxSize.y) * 0.5
				positionFromBoxSize = self.WidgetBinding.GlobalMatrix * positionFromBoxSize
				sceneGlobalMatrix.T = sceneGlobalMatrix.T - positionFromBoxSize
			end

			_EngineFuncs[286](self.MeshMediaIndex, sceneGlobalMatrix)

			if self.UseVRCameraCorrection then
				_CScript.S08720741047313012357786202349857039842514632527(self.MeshMediaIndex, true)
			end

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

	function self.UpdateRender()
		if self.IsMeshSetup then
			local backupFont = _CScript.S017905355350214736570639023498570398425146()

			_FFILocalFuncs[178](self.TextureMediaIndex)
			_FFILocalFuncs[200](true, true, Vector4())
			_FFILocalFuncs[195]()
			_CScript.S020404203148888902198902023498570398425146325()
			_FFILocalFuncs[16](self.FontMediaIndex)

			local scale = self.FontSize / FONTS.WidgetsDefault.Size

			_CScript.S018708812555776940187910023498570398(scale, scale)
			_FFILocalFuncs[172](false, false, 0)
			_FFILocalFuncs[173](false, false)

			self.ExtendAABB = Vector4()

			if self.FinalText and scale > 0 then
				local extend = _FFILocalFuncs[185](self.FinalText) / self.PixelsByCm

				if not self.NoDownScaleToBoxSize and self.BoxSize.x < extend.z then
					scale = scale * self.BoxSize.x / extend.z
					extend.z = self.BoxSize.x

					_CScript.S018708812555776940187910023498570398(scale, scale)
				end

				if self.Alignment == 3 then
					local position = Vector4(self.TextureWidth * 0.5, self.TextureHeight * 0.5)

					if self.OutlineColor and self.OutlineSize and self.OutlineSize > 0 then
						_CScript.S089301670716120038480552023498570398(1, Vector4(self.OutlineSize, 1 / self.OutlineSize))
						_CScript.S089301670716120038480552023498570398(2, self.OutlineColor)
						_FFILocalFuncs[188](position, self.OutlineColor, self.FinalText, self.FontOutlineShader)
					end

					_FFILocalFuncs[188](position, self.Color, self.FinalText, self.FontShader)

					self.ExtendAABB.x = -extend.z * 0.5
					self.ExtendAABB.z = extend.z * 0.5
				elseif self.Alignment == 1 then
					local position = Vector4(self.TextureWidth, self.TextureHeight * 0.5)

					if self.OutlineColor and self.OutlineSize and self.OutlineSize > 0 then
						_CScript.S089301670716120038480552023498570398(1, Vector4(self.OutlineSize, 1 / self.OutlineSize))
						_CScript.S089301670716120038480552023498570398(2, self.OutlineColor)
						_FFILocalFuncs[186](position, self.OutlineColor, self.FinalText, self.FontOutlineShader)
					end

					_FFILocalFuncs[186](position, self.Color, self.FinalText, self.FontShader)

					self.ExtendAABB.x = -extend.z
				elseif self.Alignment == 0 then
					local position = Vector4(0, self.TextureHeight * 0.5)

					if self.OutlineColor and self.OutlineSize and self.OutlineSize > 0 then
						_CScript.S089301670716120038480552023498570398(1, Vector4(self.OutlineSize, 1 / self.OutlineSize))
						_CScript.S089301670716120038480552023498570398(2, self.OutlineColor)
						_FFILocalFuncs[191](position, self.OutlineColor, self.FinalText, self.FontOutlineShader)
					end

					_FFILocalFuncs[191](position, self.Color, self.FinalText, self.FontShader)

					self.ExtendAABB.z = extend.z
				elseif self.Alignment == 2 then
					local position = Vector4(self.TextureWidth * 0.5, self.TextureHeight * 0.5)

					if self.OutlineColor and self.OutlineSize and self.OutlineSize > 0 then
						_CScript.S089301670716120038480552023498570398(1, Vector4(self.OutlineSize, 1 / self.OutlineSize))
						_CScript.S089301670716120038480552023498570398(2, self.OutlineColor)
						_FFILocalFuncs[190](position, self.OutlineColor, self.FinalText, self.FontOutlineShader)
					end

					_FFILocalFuncs[190](position, self.Color, self.FinalText, self.FontShader)

					self.ExtendAABB.x = -extend.z * 0.5
					self.ExtendAABB.z = extend.z * 0.5
				end
			end

			_CScript.S02071769971596940578820602349857039842514()
			_CScript.S018708812555776940187910023498570398(1, 1)
			_FFILocalFuncs[16](backupFont)
			_FFILocalFuncs[178]()

			self.IsTextJustRendered = true

			self.SetRegisterToRender(false)
		end
	end

	function self.SetRegisterToRender(registerToRender)
		if self.IsRegisterToRender ~= registerToRender then
			if registerToRender then
				WIDGET_RegisterWidgetToRender(self)
			else
				WIDGET_UnregisterWidgetToRender(self)
			end

			self.IsRegisterToRender = registerToRender
		end
	end

	function self.IsReady()
		return self.IsMeshSetup and self.WidgetBinding.AreSubWidgetsReady()
	end

	return self
end

WIDGET_RegisterWidgetType("Text", NewWidgetTextInstance, nil)
