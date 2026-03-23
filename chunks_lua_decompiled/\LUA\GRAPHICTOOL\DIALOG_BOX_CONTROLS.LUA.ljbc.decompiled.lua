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

DBDrawText2Pass = false

function DBDrawText(position, color, text, shader, align)
	if align == "left" then
		drawf = _FFILocalFuncs[191]
	else
		drawf = _FFILocalFuncs[188]
	end

	if shader == DefaultShaderFont then
		if DBDrawText2Pass then
			drawf(position, Vector4(0, 0, 0, 1), text, shader)
			drawf(position, color, text, ShaderFontNoOutline)
		else
			drawf(position, color, text, shader)
		end
	elseif shader == ShaderFontClip then
		drawf(position, color, text, shader)
	else
		drawf(position, color, text, shader)
	end
end

function GetPulseData(id, pulse)
	local frame = _CScript.S09170199977691478543139802349857039842()
	local data = CurrentDBState.ControlData[id]

	if data == nil then
		data = {
			PulseTime = 0,
			Frame = frame - 1
		}
		CurrentDBState.ControlData[id] = data
	end

	if data.Frame ~= _CScript.S09170199977691478543139802349857039842() then
		data.Frame = _CScript.S09170199977691478543139802349857039842()

		if pulse.OffWhenHovered and CurrentDBState.SaveHoveredElement[pulse.OffWhenHovered] then
			data.PulseTime = 0
			data.TextScale = 1
			data.ImageScale = 1
			data.ImageColorFactor = 0
		else
			data.TextScale = math.max(1, 1 + math.sin(data.PulseTime) / 5)
			local f = data.PulseTime + 1
			f = math.pi / 4 + f / 8 % (math.pi / 4)
			f = math.sin(f)
			data.ImageScale = math.max(1, -2 + 5 * f * f)
			data.ImageColorFactor = (1 - f) * 5
			data.PulseTime = data.PulseTime + _CScript.S0920048163272665575829650234985703984() / 150
		end
	end

	return data
end

function TypeText_Draw(this, Center, ParentBox)
	local pushDone = PushEffectMatrix(this, Center)

	_FFILocalFuncs[16](this.Font)

	if this.CharMargin then
		_CScript.S0199021768421255789009130234985703984251463252(this.Font, this.CharMargin)
	end

	scale = Vector2(this.Scale, this.Scale)

	if this.AdaptToParent then
		local width = ParentBox.z - ParentBox.x
		local height = ParentBox.w - ParentBox.y

		if this.AdaptToParentRatio then
			width = width * this.AdaptToParentRatio.x
			height = height * this.AdaptToParentRatio.y
		end

		if width < this.TextSize.z then
			scale.x = scale.x * width / this.TextSize.z
		end

		if height < this.TextSize.w then
			scale.y = scale.y * height / this.TextSize.w
		end
	end

	if this.TextScaleDraw then
		scale = scale * this.TextScaleDraw
	end

	if this.Pulse and this.Id then
		local data = GetPulseData(this.Id, this.Pulse)
		scale = scale * data.TextScale

		_FFILocalFuncs[241](0)
	end

	_CScript.S018708812555776940187910023498570398(scale.x, scale.y)

	local shader = DefaultShaderFont

	if CurrentClipping then
		_CScript.S089301670716120038480552023498570398(3, CurrentClipping)

		shader = ShaderFontClip
	end

	if this.ShaderArgs then
		if this.ShaderArgs.Vec4 then
			_CScript.S089301670716120038480552023498570398(4, this.ShaderArgs.Vec4)
		end

		if this.ShaderArgs.Tex1 then
			_CScript.S0891183274272391766701500234985703984(1, this.ShaderArgs.Tex1)
		end
	end

	local position = Center

	if this.HAlign == "left" then
		position.x = position.x - this.TextSize.z / 2
	end

	if this.TextOffsetDraw then
		position = position + this.TextOffsetDraw
	end

	local color = this.Color or Vector4(1, 1, 1, 1)

	DBDrawText(position, color, tostring(this.Text), this.Shader or shader, this.HAlign)

	if this.CharMargin then
		_CScript.S019600308830536746105724023498570398425146325278(this.Font)
	end

	if pushDone then
		PopWorldMatrix(CurrentDBState, this.Id)
	end
end

function TypeText_GetExtend(this)
	if not this.Extend then
		_FFILocalFuncs[16](this.Font)

		if this.CharMargin then
			_CScript.S0199021768421255789009130234985703984251463252(this.Font, this.CharMargin)
		end

		_CScript.S018708812555776940187910023498570398(this.Scale, this.Scale)

		local TextSize = _FFILocalFuncs[185](tostring(this.Text))
		TextSize.w = TextSize.w - TextSize.y
		this.TextSize = TextSize

		if this.AdaptToParent then
			this.Extend = this.ExtendBorder

			return this.Extend
		end

		local newWidth = TextSize.z

		if this.Width then
			newWidth = this.Width
		elseif this.MinWidth and TextSize.z < this.MinWidth then
			newWidth = this.MinWidth
		end

		if newWidth ~= TextSize.z then
			if not this.TextOffsetDraw then
				this.TextOffsetDraw = Vector4(0, 0, 0, 0)
			end

			this.TextOffsetDraw.x = -(newWidth - TextSize.z) / 2
			TextSize.z = newWidth
		end

		TextSize = _FFILocalFuncs[204](TextSize)
		this.Extend = TextSize + this.ExtendBorder

		if this.CharMargin then
			_CScript.S019600308830536746105724023498570398425146325278(this.Font)
		end
	end

	return this.Extend
end

function TypeTextLaser_Draw(this, Center, ParentBox)
	local pushDone = PushEffectMatrix(this, Center)

	_FFILocalFuncs[16](this.Font)

	if this.CharMargin then
		_CScript.S0199021768421255789009130234985703984251463252(this.Font, this.CharMargin)
	end

	scale = Vector2(this.Scale, this.Scale)

	if this.AdaptToParent then
		local width = ParentBox.z - ParentBox.x
		local height = ParentBox.w - ParentBox.y

		if this.AdaptToParentRatio then
			width = width * this.AdaptToParentRatio.x
			height = height * this.AdaptToParentRatio.y
		end

		if width < this.TextSize.z then
			scale.x = scale.x * width / this.TextSize.z
		end

		if height < this.TextSize.w then
			scale.y = scale.y * height / this.TextSize.w
		end
	end

	if this.TextScaleDraw then
		scale = scale * this.TextScaleDraw
	end

	_CScript.S089301670716120038480552023498570398(4, Vector4(_CScript.S09231836102136961342571202349857039()))

	local position = Center

	if this.TextOffsetDraw then
		position = position + this.TextOffsetDraw
	end

	local myData = CurrentDBState.ControlData[this.Id]

	if myData == nil then
		myData = {
			SoundCount = 0,
			Time = 0,
			Burn = Vector4(2, 2, 2, 1)
		}
		CurrentDBState.ControlData[this.Id] = myData
	end

	local color = this.Color:Clone()
	local delay = this.Delay or 500
	local burnFade = 0.9
	local lowLum = 0.05
	local luminosity = Vector4(lowLum, lowLum, lowLum, 0)
	local frontier = Vector4(0.4, 0.75, 0, 0)
	local lazerTime = this.LaserTimenLegth or 300
	local time = math.max(myData.Time - delay, 0)
	local quadLum = 0

	if not this.PauseFX then
		color.w = color.w * math.min(math.max(0, myData.Time / delay), 1)

		if time > lazerTime * 2.5 then
			myData.Burn.x = myData.Burn.x * burnFade
			luminosity.x = myData.Burn.x + 1
			myData.Burn.y = myData.Burn.y * burnFade
			luminosity.y = myData.Burn.y + 1
			myData.Burn.z = myData.Burn.z * burnFade
			luminosity.z = myData.Burn.z + 1
		elseif time > lazerTime * 1.5 then
			myData.Burn.x = myData.Burn.x * burnFade
			luminosity.x = myData.Burn.x + 1
			myData.Burn.z = myData.Burn.z * burnFade
			luminosity.z = myData.Burn.z + 1
		elseif time > lazerTime * 0.5 then
			myData.Burn.x = myData.Burn.x * burnFade
			luminosity.x = myData.Burn.x + 1
		end

		if time < lazerTime * 3 then
			local lazerAlpha = time % lazerTime
			quadLum = math.min(math.max(0, 1 - math.abs(0.45 - lazerAlpha / lazerTime) * 2), 1)
			quadLum = math.pow(quadLum, 13)
			scale = scale * (1 + quadLum * 0.1)
			quadLum = math.pow(quadLum, 1.5384615384615385)
		end
	else
		color = Vector4(0, 0, 0, 0)
	end

	_CScript.S089301670716120038480552023498570398(2, luminosity)
	_CScript.S089301670716120038480552023498570398(3, frontier)
	_CScript.S0891183274272391766701500234985703984(1, NoiseMap)
	_CScript.S018708812555776940187910023498570398(scale.x, scale.y)
	_FFILocalFuncs[188](position, color, tostring(this.Text), FontLaserShader)

	if this.CharMargin then
		_CScript.S019600308830536746105724023498570398425146325278(this.Font)
	end

	local globalScale = CurrentDB.MatrixOffset.T.z / -300

	if not this.PauseFX then
		if delay < myData.Time and time < lazerTime * 3 then
			local lazerHalfWidth = 250 * globalScale
			local lazerHalfHeight = 50 * globalScale
			local lazerPos = position:Clone()
			local lazerIndex = math.floor(time / lazerTime)
			local lazerAlpha = time % lazerTime

			if myData.SoundCount <= lazerIndex then
				if this.LaserSound then
					_CScript.S089911207579056319704596023498570(SoundId, this.LaserSound)
				end

				myData.SoundCount = myData.SoundCount + 1
			end

			lazerPos.x = (lazerAlpha - lazerTime * 0.5) * 4 * globalScale

			if time < lazerTime then
				lazerPos.y = lazerPos.y + lazerHalfHeight * 0.25
			elseif time < lazerTime * 2 then
				lazerPos.y = lazerPos.y - lazerHalfHeight * 0.25
			end

			_CScript.S089301670716120038480552023498570398(0, Vector4(quadLum * 4, 0, 0, 0))
			_CScript.S0891183274272391766701500234985703984(0, LazerTexture)
			_CScript.S0121056688927032543407770234985(Vector4(lazerPos.x - lazerHalfWidth, lazerPos.y - lazerHalfHeight, lazerPos.x + lazerHalfWidth, lazerPos.y + lazerHalfHeight), Vector4(0, 0, 1, 1), LaserShader)
		end

		myData.Time = myData.Time + _CScript.S0920048163272665575829650234985703984()
	end

	if pushDone then
		PopWorldMatrix(CurrentDBState, this.Id)
	end
end

function TypeTextLaser_GetExtend(this)
	if not this.Extend then
		_FFILocalFuncs[16](this.Font)

		if this.CharMargin then
			_CScript.S0199021768421255789009130234985703984251463252(this.Font, this.CharMargin)
		end

		_CScript.S018708812555776940187910023498570398(this.Scale, this.Scale)

		local TextSize = _FFILocalFuncs[185](tostring(this.Text))
		TextSize.w = TextSize.w - TextSize.y

		if this.AdaptToParent then
			this.TextSize = TextSize
			this.Extend = this.ExtendBorder

			return this.Extend
		end

		local newWidth = TextSize.z

		if this.Width then
			newWidth = this.Width
		elseif this.MinWidth and TextSize.z < this.MinWidth then
			newWidth = this.MinWidth
		end

		if newWidth ~= TextSize.z then
			if not this.TextOffsetDraw then
				this.TextOffsetDraw = Vector4(0, 0, 0, 0)
			end

			this.TextOffsetDraw.x = -(newWidth - TextSize.z) / 2
			TextSize.z = newWidth
		end

		TextSize = _FFILocalFuncs[204](TextSize)
		this.Extend = TextSize + this.ExtendBorder

		if this.CharMargin then
			_CScript.S019600308830536746105724023498570398425146325278(this.Font)
		end
	end

	return this.Extend
end

function Mesh3DMiniDraw(fbxIndex, globalPos, FX)
	_EngineFuncs[286](fbxIndex, globalPos)
	_CScript.S085716635018470844396306023498570398(fbxIndex, 0)
	_CScript.S08431272407465994956286902349857039842(fbxIndex)
	_CScript.S0846143143819496137321380234985703984251463252784(fbxIndex)

	if _CScript.S0813027265456400002823570234985703984251463252784819949573(fbxIndex) then
		_FFILocalFuncs[95](fbxIndex, ShaderMesh3D_Skin)
	else
		_FFILocalFuncs[95](fbxIndex, ShaderMesh3D)
	end
end

ExplosionShader = nil

function Mesh3DMiniDrawFX(fbxIndex, globalPos, FX)
	if FX.Type == "ForceField" then
		ExplosionShader = ExplosionShader or _EngineFuncs[357](AFTER_TRANSPARENCE, "GetShaderForceField")
		local grow = FX.Grow or 0.5

		_EngineFuncs[316](-grow, 0)
		_FFILocalFuncs[108](0, NOISE_3D)
		_CScript.S089301670716120038480552023498570398(0, Vector4(_CScript.S09231836102136961342571202349857039() * 0.001))
		_CScript.S089301670716120038480552023498570398(1, FX.MainColor or Vector4(1, 0, 0, 1))
		_CScript.S089301670716120038480552023498570398(2, FX.ArcColor or Vector4(1, 0.5, 0.05, 1))
		_CScript.S089301670716120038480552023498570398(3, Vector4(FX.Tiling or 1, FX.Speed or 0.5, 0, 0))
		_CScript.S089301670716120038480552023498570398(4, Vector4(FX.Factor or 10, FX.Alpha or 0.5))
		_FFILocalFuncs[95](fbxIndex, ExplosionShader)
		_EngineFuncs[316](0, 0)
	end
end

function TypeMesh3D_Draw(this, Center, ParentBox)
	local pushDone = PushEffectMatrix(this, Center)

	if UseHighResMesh3D then
		_FFILocalFuncs[178](DIALOG_MESH3D)
	end

	local dialogMatrix = GetMatrix(CurrentDB.Id)

	if CurrentPass == 1 then
		dialogMatrix = MyCamera:Clone()
	end

	local lightDir = (this.LightDir * dialogMatrix):Normalize()
	local scale = this.Scale or 1
	local worldMatrix = GetWorldMatrix(CurrentDBState)
	local effectMatrix = _FFILocalFuncs[157](worldMatrix, _FFILocalFuncs[158](DialogWordMatrix))
	local parentScale = _FFILocalFuncs[119](effectMatrix)
	local globalPos = nil

	if CurrentPass == 2 then
		globalPos = worldMatrix:Clone()
		globalPos.T = globalPos.T + DialogWordMatrix.I * Center.x * parentScale.x + DialogWordMatrix.J * Center.y * parentScale.y
		globalPos = globalPos * scale
	else
		_CScript.S0144022757359343881487210234985703984(MyProj, MyCamera, Matrix())

		local offset = MyWorldOffset:Clone()
		local offsetScale = 1.452
		local centerScale = 1.1
		offset.T.x = offset.T.x * offsetScale
		offset.T.y = offset.T.y * offsetScale
		globalPos = effectMatrix * scale
		globalPos.T = globalPos.T + Vector4(Center.x * centerScale * parentScale.x, Center.y * centerScale * parentScale.y, 0, 0)
		globalPos = globalPos * offset
		globalPos.T.z = -1320
		globalPos = globalPos * MyCamera
	end

	local color = this.Color:Clone()

	if this.Brightness then
		lightDir.w = this.Brightness
	else
		lightDir.w = 1
	end

	local fbxIndex = this.FBX
	local contrast = this.Contrast or 1
	local ambient = this.Ambient or Vector4()

	_CScript.S089301670716120038480552023498570398(0, lightDir)
	_CScript.S089301670716120038480552023498570398(1, color)
	_CScript.S089301670716120038480552023498570398(2, Vector4(ambient.x, ambient.y, ambient.z, contrast))
	_FFILocalFuncs[173](true, true, false)
	_FFILocalFuncs[109](0, Mesh3DCubeMap)
	_CScript.S01241184565433540774304202349857039842514(false)

	if type(fbxIndex) == "table" then
		for i = 1, #fbxIndex do
			Mesh3DMiniDraw(fbxIndex[i], globalPos, this.FX)
		end
	else
		Mesh3DMiniDraw(fbxIndex, globalPos, this.FX)
	end

	if this.FX then
		if type(fbxIndex) == "table" then
			for i = 1, #fbxIndex do
				Mesh3DMiniDrawFX(fbxIndex[i], globalPos, this.FX)
			end
		else
			Mesh3DMiniDrawFX(fbxIndex, globalPos, this.FX)
		end
	end

	_FFILocalFuncs[173](false, false, false)
	_CScript.S01241184565433540774304202349857039842514(true)

	if UseHighResMesh3D then
		_CScript.S01641708550801850494754502349857039842514()
		_CScript.S0891183274272391766701500234985703984(8, DIALOG_MESH3D)

		local dstSize = _CScript.S021707539534492259773153023498570398()

		_CScript.S089301670716120038480552023498570398(0, Vector4(1 / dstSize.x, 1 / dstSize.y))
		_EngineFuncs[316](-1, 0)

		if type(fbxIndex) == "table" then
			for i = 1, #fbxIndex do
				_FFILocalFuncs[95](fbxIndex[i], ShaderCopyMesh3D)
			end
		else
			_FFILocalFuncs[95](fbxIndex, ShaderCopyMesh3D)
		end

		_EngineFuncs[316](0, 0)

		if type(fbxIndex) == "table" then
			for i = 1, #fbxIndex do
				_FFILocalFuncs[95](fbxIndex[i], ShaderCopyMesh3D)
			end
		else
			_FFILocalFuncs[95](fbxIndex, ShaderCopyMesh3D)
		end
	end

	_CScript.S01241184565433540774304202349857039842514(true)

	if CurrentPass == 1 then
		_FFILocalFuncs[195]()
	end

	if pushDone then
		PopWorldMatrix(CurrentDBState, this.Id)
	end
end

function TypeMesh3D_GetExtend(this)
	if not this.Extend then
		this.Extend = this.ExtendBorder
	end

	return this.Extend
end

function TypeImage_Draw(this, Center)
	if not this.Image then
		return
	end

	local pushDone = false

	if this.EffectMatrix then
		M = Matrix():Clone()
		M.T = -Center
		M.T.w = 1
		this.EffectMatrix = M * this.EffectMatrix
		M.T.x = -M.T.x
		M.T.y = -M.T.y
		this.EffectMatrix = this.EffectMatrix * M
		pushDone = PushEffectMatrix(this, Center)
	end

	local __Size = TypeImage_GetExtend(this)
	local color = this.Color or Vector4(1, 1, 1, 1)

	if this.Pulse and this.Id then
		local data = GetPulseData(this.Id, this.Pulse)
		__Size = __Size * data.ImageScale
		color = color * data.ImageColorFactor

		_FFILocalFuncs[241](0)
	end

	local image = this.Image

	_CScript.S0891183274272391766701500234985703984(0, image)
	_CScript.S089301670716120038480552023498570398(0, color)

	local shader = this.Pow22 and ShaderImagePow or ShaderImage
	local borderFade = 0

	if this.BorderFade then
		borderFade = this.BorderFade
	end

	_CScript.S089301670716120038480552023498570398(5, Vector4(0, borderFade, 0, 0))

	if CurrentClipping then
		_CScript.S089301670716120038480552023498570398(3, CurrentClipping)

		shader = this.Pow22 and ShaderImageClipPow or ShaderImageClip
	end

	if this.Stereoscopic then
		if this.StereoscopicTX2 then
			shader = CurrentClipping and ShaderImageStereo2TXClip or ShaderImageStereo2TX

			_CScript.S0891183274272391766701500234985703984(1, this.StereoscopicTX2)
		else
			shader = CurrentClipping and ShaderImageStereoClip or ShaderImageStereo
		end
	end

	if this.ShaderArgs then
		if this.ShaderArgs.Vec4 then
			_CScript.S089301670716120038480552023498570398(4, this.ShaderArgs.Vec4)
		end

		if this.ShaderArgs.Vec5 then
			_CScript.S089301670716120038480552023498570398(5, this.ShaderArgs.Vec5)
		end

		if this.ShaderArgs.Tex1 then
			_CScript.S0891183274272391766701500234985703984(1, this.ShaderArgs.Tex1)
		end
	end

	local halfSizeX = (__Size.x - this.ExtendBorder.x) * 0.5
	local halfSizeY = (__Size.y - this.ExtendBorder.y) * 0.5
	local centerX = Center.x
	local centerY = Center.y

	if this.OffsetDraw then
		centerX = centerX + this.OffsetDraw.x
		centerY = centerY + this.OffsetDraw.y
	end

	local quad = Vector4(centerX - halfSizeX, centerY - halfSizeY, centerX + halfSizeX, centerY + halfSizeY)

	_CScript.S01181055763692645060762502349857(quad, this.Shader or shader)

	if pushDone then
		PopWorldMatrix(CurrentDBState, this.Id)
	end
end

function TypeImage_GetExtend(this)
	if not this.Extend then
		if this.Image then
			local imageSize = _CScript.S043300792042873622743434023498570(this.Image)

			if imageSize.x == 0 or imageSize.y == 0 then
				imageSize = Vector2(1, 1)
			end

			if this.Size then
				this.Scale2 = Vector2(this.Size.x / imageSize.x, this.Size.y == 0 and 1 or this.Size.y / imageSize.y)
			end

			if this.Scale2 then
				this.Extend = Vector4(imageSize.x * this.Scale2.x, imageSize.y * this.Scale2.y, 0, 0) + this.ExtendBorder
			else
				this.Extend = Vector4(imageSize.x, imageSize.y, 0, 0) * (this.Scale or 1) + this.ExtendBorder
			end
		else
			this.Extend = this.ExtendBorder
		end
	end

	return this.Extend
end

Shader_RadioButton = _EngineFuncs[292]([[
	float2 TC = abs(TexCoord * 2 - 1);
	float l = length(TC);
	if (l > 1) discard;
	if (l > 0.95) RETURN( (1 - l) * 20 * vector0);
	if (l > 0.85) RETURN( vector0);
	if (l > 0.75) 
	{
		float r = (l - 0.75) * 10;
		RETURN( (r*vector0) + ((1-r)*vector1) );
	}
	if (l > 0.55) RETURN(vector1);
	if (l > 0.45)
	{
		float r = (l - 0.45) * 10;
		RETURN( (r*vector1) + ((1-r)*vector2) );
	}	
 	RETURN(vector2);
	]], DIALOG_HEADER)
Shader_Checkbox = _EngineFuncs[292]([[
	float2 TC = saturate((abs(TexCoord * 2 - 1) - 0.5) * 2);
	
	float l = length(TC);
	if (l > 1) discard;
	if (l > 0.9) RETURN( (1 - l) * 10 * vector0);
	if (l > 0.8) RETURN( vector0);
	if (l > 0.7) 
	{
		float r = (l - 0.7) * 10;
		RETURN( (r*vector0) + ((1-r)*vector1) );
	}
	if (l > 0.4) RETURN(vector1);
	if (l > 0.3)
	{
		float r = (l - 0.3) * 10;
		RETURN( (r*vector1) + ((1-r)*vector2) );
	}	
 	RETURN(vector2);
	]], DIALOG_HEADER)

function TypeButton_Draw(this, Center)
	local pushDone = PushEffectMatrix(this, Center)
	local Box = this:GetExtend()
	local LocalCenter = Center
	Box = _FFILocalFuncs[210](LocalCenter) + _FFILocalFuncs[208](Box) * 0.5
	local InputIndex, IsUnder, IsTriggered, otherParams = UnderAndTriggered(this, Box)

	if IsTriggered then
		TriggerCallback(this, InputIndex, otherParams)
	end

	local savedColor = this.Color
	this.Color = this.Color or Vector4(0.1, 0.3, 0.3, 1)

	if IsUnder then
		this.Color = this.Color * 2
	end

	colorBackground = this.ColorBackground or this.Color

	DRW_QuadFull_Disc(Box, colorBackground, this.RoundBorderRadius)

	if this.Checked ~= nil then
		CheckboxSize = this.CheckboxSize or Vector4(24, 24, 0, 0)
		CheckboxSize = this.CheckboxSize or Vector4(24, 24, 0, 0)
		BoxChecked = Box:Clone()
		BoxChecked.x = BoxChecked.x + this.ExtendBorder.x / 2
		BoxChecked.z = BoxChecked.x + CheckboxSize.x
		BoxChecked.y = LocalCenter.y - CheckboxSize.y / 2
		BoxChecked.w = BoxChecked.y + CheckboxSize.y
		colorCheckbox = this.ColorCheckbox or this.Color * 2

		_CScript.S089301670716120038480552023498570398(0, colorCheckbox)
		_CScript.S089301670716120038480552023498570398(1, Vector4(0.1, 0.1, 0.1, 1))
		_CScript.S089301670716120038480552023498570398(2, this.Checked and colorCheckbox or Vector4(0.1, 0.1, 0.1, 1))

		if this.Radio ~= nil then
			_CScript.S01181055763692645060762502349857(BoxChecked, Shader_RadioButton)
		else
			_CScript.S01181055763692645060762502349857(BoxChecked, Shader_Checkbox)
		end

		LocalCenter = LocalCenter:Clone()
		LocalCenter.x = LocalCenter.x + CheckboxSize.x / 2 + 5
	end

	if pushDone then
		PopWorldMatrix(CurrentDBState, this.Id)

		if GLOBALPICKNID then
			DRW_QuadFull_Disc(Box, Vector4(0, 0, 0, 1e-05), this.RoundBorderRadius)
		end
	end

	Template.TypeText.Draw(this, LocalCenter)

	this.Color = savedColor

	if GLOBALPICKNID then
		_FFILocalFuncs[241](0)
	end
end

function TypeButton_GetExtend(this)
	if not this.Extend then
		if this.Width and this.Height then
			this.Extend = Vector4(this.Width, this.Height, 0, 0)
		else
			this.Extend = TypeText_GetExtend(this)

			if this.Checked ~= nil then
				CheckboxSize = this.CheckboxSize or Vector4(24, 24, 0, 0)
				this.Extend.x = this.Extend.x + CheckboxSize.x + 5
				this.Extend.y = math.max(this.Extend.y, CheckboxSize.y)
			end
		end
	end

	return this.Extend
end

function TypeGroup_DrawChild(this, child, Box, extend, Center)
	if child.Visible == nil or child.Visible then
		local dx = 0

		if this.HAlignContent == "left" or child.HAlign == "left" then
			dx = -(Box.x - extend.x) * 0.5
		elseif this.HAlignContent == "right" or child.HAlign == "right" then
			dx = (Box.x - extend.x) * 0.5
		end

		local dy = 0

		if this.VAlignContent == "top" or child.VAlign == "top" then
			dy = (Box.y - extend.y) * 0.5
		elseif this.VAlignContent == "bottom" or child.VAlign == "bottom" then
			dy = -(Box.y - extend.y) * 0.5
		end

		Center.x = Center.x + dx
		Center.y = Center.y + dy

		if CurrentClipping then
			if CurrentClipping.y <= Center.y + extend.y * 0.5 and Center.y - extend.y * 0.5 <= CurrentClipping.w then
				child:Draw(Center, this.DrawBox)
			end
		else
			child:Draw(Center, this.DrawBox)
		end

		Center.x = Center.x - dx
		Center.y = Center.y - dy
	end
end

function TypeGroup_Draw(this, Center__)
	local pushDone = PushEffectMatrix(this, Center__)
	local Box = this:GetExtend()
	this.DrawBox = this.DrawBox or Vector4(0)
	this.DrawBox.x = -Box.x * 0.5 + Center__.x
	this.DrawBox.y = -Box.y * 0.5 + Center__.y
	this.DrawBox.z = Box.x * 0.5 + Center__.x
	this.DrawBox.w = Box.y * 0.5 + Center__.y
	local BoxOffsetY = 0

	if this.VAlign then
		if this.VAlign == "top" then
			BoxOffsetY = -Box.y / 2
		elseif this.VAlign == "bottom" then
			BoxOffsetY = Box.y / 2
		end

		this.DrawBox.y = this.DrawBox.y + BoxOffsetY
		this.DrawBox.w = this.DrawBox.w + BoxOffsetY
	end

	DRW_QuadFull_Disc(this.DrawBox, this.Color, this.RoundBorderRadius or 10, this.BorderColor)

	if this.Id and this.StoreDrawBox then
		AddDrawInfo(this.Id, this.DrawBox)
	end

	if this.Callback then
		local cb = this.Callback

		if cb.FunctionName or cb.OnCursorHover then
			local InputIndex, IsUnder, IsTriggered, otherParams = UnderAndTriggered(this, this.DrawBox)

			if IsTriggered then
				TriggerCallback(this, InputIndex, otherParams)
			end

			if IsUnder then
				IsUnderCallback(this, InputIndex)
			end
		end
	end

	Box = Box - this.ExtendBorder
	local Center = Vector4(Center__.x + this.Filter.x * Box.x * 0.5, Center__.y + this.Filter.y * Box.y * 0.5 + BoxOffsetY, 0, 0)

	if this.SubContents and this.SubContentsCredit then
		local maxY = CurrentClipping.w
		local minY = CurrentClipping.y

		for i, child in ipairs(this.SubContents) do
			extend = child:GetExtend()

			if Center.y < minY then
				break
			elseif maxY < Center.y - extend.y then
				Center.y = Center.y - extend.y
			else
				local dy = extend.y * 0.5
				Center.y = Center.y - dy

				child:Draw(Center, this.DrawBox)

				Center.y = Center.y - dy
			end
		end
	elseif this.SubContents then
		local saveCenterX = Center.x
		local saveCenterY = Center.y

		for i, child in ipairs(this.SubContents) do
			local extend = child:GetExtend()
			Center.x = Center.x - this.Filter.x * extend.x * 0.5
			Center.y = Center.y - this.Filter.y * extend.y * 0.5

			if not this.DrawHoveredAfter or not CurrentDBState.SaveHoveredElement[child.Id] then
				TypeGroup_DrawChild(this, child, Box, extend, Center)
			end

			Center.x = Center.x - this.Filter.x * extend.x * 0.5
			Center.y = Center.y - this.Filter.y * extend.y * 0.5
		end

		if this.DrawHoveredAfter then
			Center.x = saveCenterX
			Center.y = saveCenterY

			for i, child in ipairs(this.SubContents) do
				local extend = child:GetExtend()
				Center.x = Center.x - this.Filter.x * extend.x * 0.5
				Center.y = Center.y - this.Filter.y * extend.y * 0.5

				if CurrentDBState.SaveHoveredElement[child.Id] then
					TypeGroup_DrawChild(this, child, Box, extend, Center)
				end

				Center.x = Center.x - this.Filter.x * extend.x * 0.5
				Center.y = Center.y - this.Filter.y * extend.y * 0.5
			end
		end
	end

	if pushDone then
		PopWorldMatrix(CurrentDBState, this.Id)

		if GLOBALPICKNID then
			DRW_QuadFull_Disc(this.DrawBox, Vector4(0, 0, 0, 0.0001), this.RoundBorderRadius or 10)
		end
	end

	if GLOBALPICKNID then
		_FFILocalFuncs[241](0)
	end
end

function TypeGroup_GetExtend(this)
	if not this.Extend then
		local ResX = 0
		local ResY = 0

		if this.SubContents then
			if this.Class == "TypeGroup_V" then
				local y = 0

				for i = 1, #this.SubContents do
					local ThisTexten = this.SubContents[i]:GetExtend()
					ResX = math.max(ResX, ThisTexten.x)
					y = y + ThisTexten.y
					ResY = y
				end
			elseif this.Class == "TypeGroup_H" then
				local x = 0

				for i = 1, #this.SubContents do
					local ThisTexten = this.SubContents[i]:GetExtend()
					x = x + ThisTexten.x
					ResX = x
					ResY = math.max(ResY, ThisTexten.y)
				end
			else
				for i = 1, #this.SubContents do
					local ThisTexten = this.SubContents[i]:GetExtend()
					ResX = math.max(ResX, ThisTexten.x)
					ResY = math.max(ResY, ThisTexten.y)
				end
			end
		end

		this.Extend = Vector4(ResX + this.ExtendBorder.x, ResY + this.ExtendBorder.y, 0, 0)

		if this.MinHeight and this.Extend.y < this.MinHeight then
			this.Extend.y = this.MinHeight
		end

		if this.Width then
			this.Extend.x = this.Width
		end

		if this.MinWidth and this.Extend.x < this.MinWidth then
			this.Extend.x = this.MinWidth
		end

		if this.Height then
			this.Extend.y = this.Height
		end
	end

	return this.Extend
end

Credits_LogoFinal = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/Menu/LOGO_FINAL_TitleOnly.png")
Credits_Testronics = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/Menus/Credits/Testronic.png")
Credits_Brigit = _CScript.S04260337395015127791801002349857("./DATA/MAPS/Brigit.jpg")
Credits_Wwise = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/Menus/Credits/Wwise_logo.png")
Credits_Bink = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/Menus/Credits/Bink_logo.png")
Media_BackCancel = _CScript.S04260337395015127791801002349857("./DATA/Assets/UI/Menus/FondBouton_No.png")
AFTER_TRANSPARENCE = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\AFTER_TRANSPARENCE.LUA")
NOISE_3D = _CScript.S04260337395015127791801002349857("W:32 H:1024 B:1 T:3 Z:0 C:N V:32 [ELEC_NOISE] VOID")

if _CScript.S0012161490807920329185850234985703984251463("build") then
	CreditsTemp = dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_CREDITS.LUA")
	CreditsTemp = nil
end

function FillCredit(DB, Cnt, GlobalLuaIndx)
	if not CreditsSubContent then
		local credits = dofile(".\\LUA\\OBJECTS\\DIALOG_BOX_CREDITS.LUA")
		CreditsDB = DB.Id
		CreditsSubContent = {}

		for i, entry in pairs(credits) do
			local control = entry

			if type(entry) ~= "table" then
				control = {
					Class = "TypeText",
					Scale = 0.8,
					Text = entry
				}
			end

			Init(DB, control, GlobalLuaIndx)
			table.insert(CreditsSubContent, control)
		end
	end

	Cnt.SubContents = CreditsSubContent
	CreditsSubContentExtend = CreditsSubContentExtend or TypeGroup_GetExtend(Cnt)
	Cnt.Extend = CreditsSubContentExtend
end

function ReleaseCredit(DBId)
	if DBId == CreditsDB then
		CreditsDB = nil
		CreditsSubContent = nil
		CreditsSubContentExtend = nil
	end
end

function TypeTab_PostInit(this)
	local id = this.Id or "tab"

	for i, tabitem in ipairs(this.SubContents) do
		tabitem.HeaderLayout.id = id .. i
		tabitem.HeaderLayout.Owner = this.Id
		tabitem.HeaderLayout.DoStaticInput = TypeTab_DoStaticInputHeader
	end
end

function TypeTab_DoStaticInput(this)
	local nexttab = this.CurrentTab

	if Inputs.JustLeft then
		nexttab = nexttab == 1 and #this.SubContents or nexttab - 1
	elseif Inputs.JustRight then
		if nexttab == #this.SubContents then
			nexttab = 1
		else
			nexttab = nexttab + 1
		end
	end

	if nexttab ~= this.CurrentTab and this.Callback and this.Callback.OnTabChanged then
		_EngineFuncs[359](this.Callback.LuaIndex, this.Callback.OnTabChanged, nexttab)

		return true
	end

	return false
end

function TypeTab_DoStaticInputHeader(this)
	return this.Owner
end

function TypeTab_Draw(this, Center__)
	local pushDone = PushEffectMatrix(this, Center__)
	local Box = this:GetExtend()
	this.DrawBox = _FFILocalFuncs[208](Box) * 0.5 + _FFILocalFuncs[210](Center__)
	local headerBox = this.DrawBox:Clone()
	headerBox.y = headerBox.w - this.HeaderExtend.y
	headerCenter = Vector4()
	headerCenter.x = headerBox.x + (Box.x - this.HeaderExtend.x) / 2
	headerCenter.y = (headerBox.y + headerBox.w) / 2

	if this.Id then
		CurrentDBState.DrawItems[this.Id] = {
			Content = this,
			DrawBox = headerBox:Clone()
		}
	end

	local contentBox = this.DrawBox:Clone()
	contentBox.w = headerBox.y
	local allDecal = -this.HeaderExtend.y / 2

	for i = 1, #this.SubContents do
		local headerExtent = this.SubContents[i].HeaderExtend
		local headerDrawBox = Vector4(headerCenter.x, headerBox.y, headerCenter.x + headerExtent.x, headerBox.w)

		if i == this.CurrentTab then
			local ContentBox = this.DrawBox * 1
			ContentBox.w = headerDrawBox.y + 1

			if GLOBALPICKNID then
				_FFILocalFuncs[241](0)
			end

			if this.BackgroundLayout then
				local center = _FFILocalFuncs[210](Vector4(ContentBox.x + ContentBox.z, ContentBox.y + ContentBox.w, 0, 0) * 0.5)

				this.BackgroundLayout:Draw(center)
			end

			local decal = 0

			this.SubContents[i]:Draw(Center__ + Vector4(0, allDecal - decal, 0, 0))
			_FFILocalFuncs[241](0)

			break
		end
	end

	if this.HeaderBackgroundLayout then
		local center = _FFILocalFuncs[210](Vector4(headerBox.x + headerBox.z, headerBox.y + headerBox.w, 0, 0) * 0.5)
		this.HeaderBackgroundLayout.Size = Vector2(headerBox.z - headerBox.x + 100, 0)

		this.HeaderBackgroundLayout:Draw(center)
	end

	local tabwanted = 0

	for i = 1, #this.SubContents do
		local headerExtent = this.SubContents[i].HeaderExtend
		local headerLayout = this.SubContents[i].HeaderLayout
		local headerDrawBox = Vector4(headerCenter.x, headerBox.y, headerCenter.x + headerExtent.x, headerBox.w)
		local IsUnder = false

		if i ~= this.CurrentTab then
			local IsTrigerred = false
			_, IsUnder, IsTriggered = UnderAndTriggered(headerLayout, headerDrawBox)

			if IsTriggered then
				tabwanted = i
			end
		else
			_FFILocalFuncs[241](0)
		end

		a = 0

		if i == this.CurrentTab then
			a = 0.75
		elseif IsUnder then
			a = a + 0.25
		end

		local HeaderColor = Vector4(0.25, 0.25, 0.25, a)

		if not this.NoHeaderBox then
			local Scurrent = CurrentClipping
			CurrentClipping = headerDrawBox

			DRW_QuadFull_Disc(headerDrawBox + Vector4(0, -30, 0, 0), HeaderColor * 1.1, 10, HeaderColor)

			CurrentClipping = Scurrent
		end

		local resetColorMul = false

		if CurrentDBState.CurrentStaticId == this.Id then
			if i == this.CurrentTab then
				local x = (headerDrawBox.x + headerDrawBox.z) * 0.5
				CurrentDBState.CurrentStaticX = math.min(math.max(0, (x - this.DrawBox.x) / this.Extend.x), 1)
				CurrentDBState.CurrentStaticY = 0.5
			end

			if headerLayout.Class == "TypeButtonChevron" and headerLayout.Color then
				headerLayout.ColorMul = 1.1
				resetColorMul = true
			end
		end

		local center = headerCenter + Vector4(this.SubContents[i].HeaderExtend.x / 2, 0, 0, 0)
		this.SubContents[i].headerQuad = _FFILocalFuncs[210](center) + _FFILocalFuncs[208](this.SubContents[i].HeaderExtend) * 0.5

		headerLayout:Draw(center)

		headerCenter.x = headerCenter.x + this.SubContents[i].HeaderExtend.x

		if resetColorMul then
			headerLayout.ColorMul = nil
		end
	end

	_CScript.S089301670716120038480552023498570398(5, Vector4(0, 0, 0, 0))

	local count = #this.SubContents

	if count > 1 then
		if this.PictoLeft ~= nil then
			_CScript.S0891183274272391766701500234985703984(0, this.PictoLeft)
			_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))

			local quad = this.SubContents[1].headerQuad * 1
			local dy = 150 - (quad.w - quad.y)
			quad.y = quad.y - dy * 0.25
			quad.w = quad.w + dy * 0.75
			quad.z = math.min(quad.x - 50, this.PictoMaxLeft)
			quad.x = quad.z - (quad.w - quad.y)

			_CScript.S01181055763692645060762502349857(quad, ShaderImagePow)
		end

		if this.PictoRight ~= nil then
			_CScript.S0891183274272391766701500234985703984(0, this.PictoRight)
			_CScript.S089301670716120038480552023498570398(0, Vector4(1, 1, 1, 1))

			local quad = this.SubContents[count].headerQuad * 1
			local dy = 150 - (quad.w - quad.y)
			quad.y = quad.y - dy * 0.25
			quad.w = quad.w + dy * 0.75
			quad.x = math.max(quad.z + 50, this.PictoMinRight)
			quad.z = quad.x + quad.w - quad.y

			_CScript.S01181055763692645060762502349857(quad, ShaderImagePow)
		end
	end

	if tabwanted == 0 and Inputs.StaticTabChange ~= 0 then
		tabwanted = this.CurrentTab + Inputs.StaticTabChange

		if tabwanted == 0 then
			tabwanted = #this.SubContents
		end

		if tabwanted > #this.SubContents then
			tabwanted = 1
		end
	end

	if tabwanted ~= 0 and this.Callback and this.Callback.OnTabChanged then
		_EngineFuncs[359](this.Callback.LuaIndex, this.Callback.OnTabChanged, tabwanted)
	end

	if GLOBALPICKNID then
		_FFILocalFuncs[241](0)
	end

	if pushDone then
		PopWorldMatrix(CurrentDBState, this.Id)
	end
end

function TypeTab_GetExtend(this)
	if not this.Extend then
		local headerH = 0
		local headerW = 0
		local contentH = 0
		local contentW = 0
		local TabInfo = {}

		if CurrentDBState and this.Id then
			CurrentDBState[this.Id] = CurrentDBState[this.Id] or {}
			TabInfo = CurrentDBState[this.Id]
		end

		for i = 1, #this.SubContents do
			local headerExtend = this.SubContents[i].HeaderLayout:GetExtend()
			headerExtend = headerExtend + Vector4(50, 20, 0, 0) * 1
			headerW = headerW + headerExtend.x
			headerH = math.max(headerH, headerExtend.y)
			this.SubContents[i].HeaderExtend = headerExtend

			if i == this.CurrentTab or not TabInfo or not TabInfo["ContentExtend" .. tostring(i)] then
				TabInfo["ContentExtend" .. tostring(i)] = this.SubContents[i]:GetExtend()
			end

			local contentExtend = TabInfo["ContentExtend" .. tostring(i)]
			contentW = math.max(contentW, contentExtend.x)
			contentH = math.max(contentH, contentExtend.y)
			this.SubContents[i].Extend = contentExtend
		end

		this.HeaderExtend = Vector2(headerW, headerH)
		local width = math.max(headerW, contentW)
		this.Extend = Vector4(width, headerH + contentH, width, headerH + contentH)

		if this.Width then
			this.Extend.x = this.Width
		end

		if this.MinWidth and this.Extend.x < this.MinWidth then
			this.Extend.x = this.MinWidth
		end

		if this.Height then
			this.Extend.y = this.Height
		end

		if this.MinHeight and this.Extend.y < this.MinHeight then
			this.Extend.y = this.MinHeight
		end
	end

	return this.Extend
end

function TypeSlider_GetExtend(this)
	if not this.Extend then
		this.Extend = Vector4(this.Width or Template[this.Class].Width, this.Height or Template[this.Class].Height, 0, 0) + this.ExtendBorder
	end

	return this.Extend
end

function TypeSlider_Draw(this, Center)
	local Box = _FFILocalFuncs[208](this:GetExtend() - this.ExtendBorder) * 0.5 + _FFILocalFuncs[210](Center)
	local min = this.Min or Template[this.Class].Min
	local max = this.Max or Template[this.Class].Max
	local InputIndex, IsUnder, IsTriggered, otherParams = UnderAndTriggered(this, Box)
	isCaptured = otherParams and otherParams.IsCaptured

	if (InputIndex == 4 and IsUnder or this.CheckAlwaysStaticScroll) and Inputs.StaticScroll then
		if this.Orientation == "vertical" and Inputs.StaticScroll.y ~= 0 then
			otherParams.TriggerDirection = -Inputs.StaticScroll.y

			TriggerCallback(this, InputIndex, otherParams)
		end

		if this.Orientation ~= "vertical" and Inputs.StaticScroll.x ~= 0 then
			otherParams.TriggerDirection = Inputs.StaticScroll.x

			TriggerCallback(this, InputIndex, otherParams)
		end
	end

	if (IsTriggered or isCaptured) and InputIndex ~= 4 then
		if this.Orientation == "vertical" then
			if otherParams.UnderY then
				otherParams.Value = math.min(math.max(min, min + otherParams.UnderY * (max - min)), max)
			end
		elseif otherParams.UnderX then
			otherParams.Value = math.min(math.max(min, min + otherParams.UnderX * (max - min)), max)
		end

		TriggerCallback(this, InputIndex, otherParams)
	end

	this.Color = this.Color or Vector4(0.1, 0.3, 0.3, 1)

	if IsUnder then
		this.Color = this.Color * 2
	end

	DRW_QuadFull_Disc(Box, this.Color * 2, 0)

	local val = this.Value or Template[this.Class].Value

	if this.Orientation == "vertical" then
		local top = Box.y + 5
		local bottom = Box.w - 5
		local ratio = (val - min) / (max - min)
		local cursor = top + (bottom - top) * ratio
		local wbar = (Box.z - Box.x) / 3
		local boxbar = Box:Clone()
		local thickness = math.abs(boxbar.z - boxbar.x)

		if thickness > 5 then
			boxbar.x = boxbar.x + (thickness - 5) / 2
			boxbar.z = boxbar.x + 5
		end

		_CScript.S089301670716120038480552023498570398(0, this.Color)
		_CScript.S01181055763692645060762502349857(boxbar, ShaderColor)

		local boxcursor = Box:Clone()
		boxcursor.y = cursor - 5
		boxcursor.w = boxcursor.y + 10

		_CScript.S089301670716120038480552023498570398(0, this.Color * 1.5)
		_CScript.S01181055763692645060762502349857(boxcursor, ShaderColor)
	else
		local left = Box.x + 5
		local right = Box.z - 5
		local ratio = (val - min) / (max - min)
		local cursor = left + (right - left) * ratio
		local wbar = (Box.w - Box.y) / 3
		local boxbar = Box:Clone()
		local thickness = math.abs(boxbar.w - boxbar.y)

		if thickness > 5 then
			boxbar.y = boxbar.y + (thickness - 5) / 2
			boxbar.w = boxbar.y + 5
		end

		_CScript.S089301670716120038480552023498570398(0, this.Color)
		_CScript.S01181055763692645060762502349857(boxbar, ShaderColor)

		local boxcursor = Box:Clone()
		boxcursor.x = cursor - 5
		boxcursor.z = boxcursor.x + 10

		_CScript.S089301670716120038480552023498570398(0, this.Color * 1.5)
		_CScript.S01181055763692645060762502349857(boxcursor, ShaderColor)
	end

	if GLOBALPICKNID then
		_FFILocalFuncs[241](0)
	end
end

function TypeProgressBar_GetExtend(this)
	if not this.Extend then
		this.Extend = Vector4(this.Width or Template[this.Class].Width, this.Height or Template[this.Class].Height, 0, 0) + this.ExtendBorder
	end

	return this.Extend
end

function TypeProgressBar_Draw(this, Center)
	if this.Visible ~= nil and not this.Visible then
		return
	end

	local Box = _FFILocalFuncs[208](this:GetExtend() - this.ExtendBorder) * 0.5 + _FFILocalFuncs[210](Center)
	this.Color = this.Color or Vector4(1, 1, 1, 1)
	this.ColorBack = this.ColorBack or Vector4(0, 0, 0, 1)

	DRW_QuadFull_Disc(Box, this.ColorBack, 4, Vector4(1, 1, 1, 1))

	local min = this.Min or 0
	local max = this.Max or 100
	local val = math.min(math.max(min, this.Value or min), max)
	local ratio = (val - min) / (max - min)
	Box.z = Box.x + (Box.z - Box.x) * ratio

	DRW_QuadFull_Disc(Box, this.Color, 4, Vector4(1, 1, 1, 1))
end

function ScrollUpdate(scroll, size, insize)
	scroll.insize = insize
	scroll.size = size
	scroll.ratio = size / insize
	scroll.cursorsize = math.min(math.max(20, scroll.size * scroll.ratio), scroll.size)
	scroll.range = scroll.size - scroll.cursorsize + 1
	scroll.inrange = insize - size
end

function TypeScrollView_GetExtend(this)
	if not this.Extend then
		local result = Vector4(this.Width or Template[this.Class].Width, this.Height or Template[this.Class].Height, 0, 0)

		if this.SubContents and #this.SubContents then
			this.ContentExtend = this.SubContents[1]:GetExtend()
			hsize = result.x - 24

			if hsize < this.ContentExtend.x then
				if not this.HScroll then
					this.HScroll = {
						offset = 0
					}
				end
			elseif this.HScroll then
				this.HScroll = nil
			end

			vsize = result.y - 24

			if vsize < this.ContentExtend.y then
				if not this.VScroll then
					this.VScroll = {
						offset = 0
					}
				end
			elseif this.VScroll then
				this.VScroll = nil
			end

			if this.HScroll then
				hsize = result.x

				if this.VScroll then
					hsize = hsize - 24
				end

				ScrollUpdate(this.HScroll, hsize, this.ContentExtend.x)
			end

			if this.VScroll then
				vsize = result.y

				if this.HScroll then
					vsize = vsize - 24
				end

				ScrollUpdate(this.VScroll, vsize, this.ContentExtend.y)
			end
		else
			this.ContentExtend = Vector4(0, 0, 0, 0) * 1
			this.HScroll = false
			this.VScroll = false
		end

		this.Extend = result + this.ExtendBorder
	end

	return this.Extend
end

function TypeScrollView_Draw(this, Center)
	local Box = this:GetExtend(this)
	local BoxQuad = _FFILocalFuncs[208](Box) * 0.5 + _FFILocalFuncs[210](Center)

	if GLOBALPICKNID then
		BoxQuadPickId = GLOBALPICKNID
		GLOBALPICKNID = GLOBALPICKNID + 1

		_FFILocalFuncs[241](BoxQuadPickId)
	end

	DRW_QuadFull_Disc(BoxQuad, this.Color, this.RoundBorderRadius or 10)

	if GLOBALPICKNID then
		_FFILocalFuncs[241](0)
	end

	local AllowFullScroll = not this.NoFullScroll
	local AllowStickScroll = true
	local BoxNoExtend = _FFILocalFuncs[208](Box - this.ExtendBorder) * 0.5 + _FFILocalFuncs[210](Center)

	if this.VScroll then
		BoxNoExtend.z = BoxNoExtend.z - 24
	end

	if this.HScroll then
		BoxNoExtend.y = BoxNoExtend.y + 24
	end

	local offset = Vector4(0, 0, 0, 0)

	if this.HScroll then
		local BoxHScroll = BoxNoExtend * 1
		BoxHScroll.w = BoxHScroll.y
		BoxHScroll.y = BoxHScroll.y - 24
		local BoxHScrollPick = BoxHScroll * 1
		BoxHScrollPick.y = BoxHScrollPick.y - 20
		BoxHScrollPick.w = BoxHScrollPick.w + 20
		local InputIndex, IsUnder, IsTriggered, otherParams = UnderAndTriggered(this, BoxHScrollPick, (this.id or "scrollview") .. "H")
		local isCaptured = otherParams and otherParams.IsCaptured

		if (IsTriggered or isCaptured) and InputIndex ~= 4 then
			AllowFullScroll = false
			AllowStickScroll = false
			otherParams.X = math.min(math.max(0, otherParams.UnderX), 1)

			TriggerCallback(this, InputIndex, otherParams)
		end

		DRW_QuadFull_Disc(BoxHScroll, Vector4(0.4, 0.4, 0.4, 1), 5, Vector4(0.4, 0.4, 0.4, 1))

		if this.HOffset then
			BoxHScroll.x = BoxHScroll.x + this.HOffset * this.HScroll.range
			offset.x = -this.HOffset * this.HScroll.inrange
		end

		BoxHScroll.z = BoxHScroll.x + this.HScroll.cursorsize
		color = IsUnder and Vector4(0.8, 0.8, 0.8, 1) or Vector4(0.6, 0.6, 0.6, 1)

		DRW_QuadFull_Disc(BoxHScroll, color, 5, color)

		if GLOBALPICKNID then
			_FFILocalFuncs[241](0)
		end
	end

	if this.VScroll then
		local BoxVScroll = BoxNoExtend * 1
		BoxVScroll.x = BoxVScroll.z
		BoxVScroll.z = BoxVScroll.x + 24
		local BoxVScrollPick = BoxVScroll * 1
		BoxVScrollPick.x = BoxVScrollPick.x - 20
		BoxVScrollPick.z = BoxVScrollPick.z + 20
		local InputIndex, IsUnder, IsTriggered, otherParams = UnderAndTriggered(this, BoxVScrollPick, (this.id or "scrollview") .. "V")
		local isCaptured = otherParams and otherParams.IsCaptured

		if (IsTriggered or isCaptured) and InputIndex ~= 4 then
			AllowFullScroll = false
			AllowStickScroll = false

			if not isCaptured then
				CapturedParams[InputIndex].YDecal = (this.VOffset or 0) - (1 - otherParams.UnderY)
				otherParams.Y = this.VOffset or 0
				local yCur = otherParams.Y * this.VScroll.insize
				local yPick = (1 - otherParams.UnderY) * this.VScroll.insize
				local cursorSize = this.VScroll.cursorsize / this.VScroll.size * this.VScroll.insize

				if cursorSize < math.abs(yPick - yCur) then
					CapturedParams[InputIndex].YDecal = 0
					otherParams.Y = 1 - otherParams.UnderY
				end
			else
				otherParams.UnderY = otherParams.UnderY - (CapturedParams[InputIndex].YDecal or 0)
				otherParams.Y = math.min(math.max(0, 1 - otherParams.UnderY), 1)
			end

			TriggerCallback(this, InputIndex, otherParams)
		end

		DRW_QuadFull_Disc(BoxVScroll, Vector4(0.4, 0.4, 0.4, 1), 5, Vector4(0.4, 0.4, 0.4, 1))

		if this.VOffset then
			BoxVScroll.w = BoxVScroll.w - this.VOffset * this.VScroll.range
			offset.y = this.VOffset * this.VScroll.inrange
		end

		BoxVScroll.y = BoxVScroll.w - this.VScroll.cursorsize
		color = IsUnder and Vector4(0.8, 0.8, 0.8, 1) or Vector4(0.6, 0.6, 0.6, 1)

		DRW_QuadFull_Disc(BoxVScroll, color, 5, color)

		if GLOBALPICKNID then
			_FFILocalFuncs[241](0)
		end
	end

	if this.SubContents and #this.SubContents then
		PushClipping(BoxNoExtend)

		local center = Center:Clone()
		center.x = BoxNoExtend.x + this.ContentExtend.x / 2
		center.y = BoxNoExtend.w - this.ContentExtend.y / 2

		this.SubContents[1]:Draw(center + offset)
		PopClipping()
	end

	if AllowFullScroll and not SomethingCaptured then
		if GLOBALPICKNID then
			SaveGLOBALPICKNID = GLOBALPICKNID
			GLOBALPICKNID = BoxQuadPickId
		end

		local InputIndex, IsUnder, IsTriggered, otherParams = UnderAndTriggered(this, BoxQuad, this.id or "scrollview")
		AllowStickScroll = AllowStickScroll and IsUnder

		if GLOBALPICKNID then
			GLOBALPICKNID = SaveGLOBALPICKNID

			_FFILocalFuncs[241](0)
		end

		local isCaptured = otherParams and otherParams.IsCaptured

		if (IsTriggered or isCaptured) and InputIndex ~= 4 then
			AllowStickScroll = false

			if not isCaptured then
				CapturedParams[InputIndex].XStart = otherParams.UnderX
				CapturedParams[InputIndex].YStart = otherParams.UnderY
			end

			if this.HScroll then
				otherParams.DecalX = (otherParams.UnderX - CapturedParams[InputIndex].XStart) / this.ContentExtend.x
			end

			if this.VScroll then
				otherParams.DecalY = (otherParams.UnderY - CapturedParams[InputIndex].YStart) * this.VScroll.size / this.VScroll.inrange
			end

			TriggerCallback(this, InputIndex, otherParams)

			CapturedParams[InputIndex].XStart = otherParams.UnderX
			CapturedParams[InputIndex].YStart = otherParams.UnderY
		end
	end

	if AllowStickScroll and Inputs.UseOnlyOne3DStick and Inputs.OnlyOne3DStick_Current and Inputs.OnlyOne3DStick_Current > 0 then
		local deltay = -0.01 * INPUT_StickGet(Inputs.OnlyOne3DStick_Current).y

		if deltay ~= 0 then
			TriggerCallback(this, 4, {
				StaticInput = true,
				DecalY = deltay
			})
		end
	end

	if Inputs.StaticScroll then
		local deltay = -0.01 * Inputs.StaticScroll.y

		if deltay ~= 0 then
			TriggerCallback(this, 4, {
				DecalY = deltay,
				JustDown = Inputs.StaticScrollJustDown,
				JustUp = Inputs.StaticScrollJustUp,
				VScrollInfo = this.VScroll
			})
		end
	end

	if Inputs.MouseScroll and Inputs.MouseScroll ~= 0 and this.VScroll then
		local deltay = this.VScroll.size / this.VScroll.insize * 0.9

		if Inputs.MouseScroll > 0 then
			deltay = -deltay
		end

		TriggerCallback(this, 3, {
			Mouse = true,
			DecalY = deltay,
			JustDown = Inputs.MouseScroll < 0,
			JustUp = Inputs.MouseScroll > 0,
			VScrollInfo = this.VScroll
		})
	end
end

ShaderGridCellBack = _EngineFuncs[292]("\tRETURN(pow(vector0, 2.2));\n\t", DIALOG_HEADER)

function TypeGrid_Draw(this, Center__)
	local pushDone = PushEffectMatrix(this, Center__)
	local Box = this:GetExtend()
	this.DrawBox = _FFILocalFuncs[208](Box) * 0.5 + _FFILocalFuncs[210](Center__)

	DRW_QuadFull_Disc(this.DrawBox, this.Color, this.RoundBorderRadius or 10, this.BorderColor)

	if this.Id then
		CurrentDBState.DrawItems[this.Id] = {
			Content = this,
			DrawBox = this.DrawBox
		}
	end

	local captureStateBefore = 0

	for _, _ in pairs(CapturedIds) do
		captureStateBefore = captureStateBefore + 1
	end

	if this.SubContents then
		for i, child in ipairs(this.SubContents) do
			if child.Visible == nil or child.Visible then
				local row = child.GridRow or 1
				local col = child.GridColumn or 1

				if row <= this.RowNumber and col <= this.ColumnNumber then
					local rowInfo = this.Rows[row]
					local colInfo = this.Columns[col]
					local childCenter = Vector4(colInfo.CenterX, rowInfo.CenterY, 0, 0)

					if child.CellBackground then
						local cellBox = _FFILocalFuncs[208](Vector4(colInfo.Width, rowInfo.Height, 0, 0)) * 0.5 + _FFILocalFuncs[210](childCenter) + _FFILocalFuncs[210](this.DrawBox)

						_CScript.S089301670716120038480552023498570398(0, child.CellBackground)
						_CScript.S01181055763692645060762502349857(cellBox, ShaderGridCellBack)
					end

					if child.HAlign == "left" then
						childCenter.x = childCenter.x - (colInfo.Width - child.Extend.x) * 0.5
					elseif child.HAlign == "right" then
						childCenter.x = childCenter.x + (colInfo.Width - child.Extend.x) * 0.5
					end

					if child.VAlign == "bottom" then
						childCenter.y = childCenter.y - (rowInfo.Height - child.Extend.y) * 0.5
					elseif child.VAlign == "top" then
						childCenter.y = childCenter.y + (rowInfo.Height - child.Extend.y) * 0.5
					end

					child:Draw(this.DrawBox + childCenter)
				end
			end
		end
	end

	if captureStateBefore == 0 and this.Callback and (this.Callback.FunctionName or this.Callback.OnCursorHover) then
		local captureStateAfter = 0

		for _, _ in pairs(CapturedIds) do
			captureStateAfter = captureStateAfter + 1
		end

		if captureStateAfter == 0 then
			local InputIndex, IsUnder, IsTriggered, otherParams = UnderAndTriggered(this, this.DrawBox, nil, true)

			if IsUnder then
				local x = otherParams.UnderX * Box.x
				local hitCol = #this.Columns

				for i, col in ipairs(this.Columns) do
					if x < col.LeftX then
						hitCol = i - 1

						break
					end
				end

				local y = otherParams.UnderY * Box.y
				local hitRow = #this.Rows

				for i, row in ipairs(this.Rows) do
					if row.TopY < y then
						hitRow = i - 1

						break
					end
				end

				local cellParams = {
					Column = hitCol,
					Row = hitRow,
					RowInfo = this.RowInfos and this.RowInfos[hitRow] or nil
				}

				if otherParams then
					for key, val in pairs(otherParams) do
						cellParams[key] = val
					end
				end

				if IsTriggered then
					TriggerCallback(this, InputIndex, cellParams)
				end

				IsUnderCallback(this, cellParams)
			end
		end
	end

	if pushDone then
		PopWorldMatrix(CurrentDBState, this.Id)
	end
end

function TypeGrid_GetExtend(this)
	if not this.Extend then
		this.RowNumber = this.RowNumber or 1
		this.Rows = {}

		for i = 1, this.RowNumber do
			this.Rows[i] = {
				NoFocus = true,
				Height = 0
			}
		end

		this.ColumnNumber = this.ColumnNumber or 1
		this.Columns = {}

		for i = 1, this.ColumnNumber do
			this.Columns[i] = {
				NoFocus = true,
				Width = 0
			}
		end

		if this.SubContents then
			for i, child in ipairs(this.SubContents) do
				local row = child.GridRow or 1
				local col = child.GridColumn or 1

				if row <= this.RowNumber and col <= this.ColumnNumber then
					local childExtend = child:GetExtend()
					this.Rows[row].Height = math.max(this.Rows[row].Height, childExtend.y)
					this.Rows[row].NoFocus = this.Rows[row].NoFocus and child.NoFocus
					this.Columns[col].Width = math.max(this.Columns[col].Width, childExtend.x)
					this.Columns[col].NoFocus = this.Columns[col].NoFocus and child.NoFocus
				end
			end
		end

		local H = 0

		for _, row in ipairs(this.Rows) do
			row.TopY = H
			row.CenterY = H + row.Height / 2
			H = H + row.Height
			H = H + (this.RowLineThickness or 0)
		end

		for _, row in ipairs(this.Rows) do
			row.TopY = H - row.TopY
			row.CenterY = H - row.CenterY
		end

		local W = 0

		if this.TwoColumnWithFixedSeparator and this.Id and #this.Columns == 2 then
			if not CurrentDBState.GridFixedColumn then
				CurrentDBState.GridFixedColumn = {}
			end

			local gfc = CurrentDBState.GridFixedColumn[this.Id]

			if gfc then
				W = this.Columns[2].Width - gfc.W2
			else
				CurrentDBState.GridFixedColumn[this.Id] = {
					W2 = this.Columns[2].Width
				}
			end
		end

		for _, col in ipairs(this.Columns) do
			col.LeftX = W
			col.CenterX = W + col.Width / 2
			W = W + col.Width
		end

		this.Extend = Vector4(W, H, W, H)
	end

	return this.Extend
end

function TypeGrid_NextFocusableLine(this, hitRow, dir)
	hitRow = hitRow + dir

	while hitRow > 0 and hitRow <= #this.Rows do
		if not this.Rows[hitRow].NoFocus then
			return hitRow
		end

		hitRow = hitRow + dir
	end
end

function TypeGrid_GotFocusByStaticInput(this, dir)
	if this.Id == CurrentDBState.CurrentStaticId then
		if dir == nil then
			dir = Vector2(0, 0)
		end

		CurrentDBState.CurrentStaticX = (dir.x + 1) / 2
		CurrentDBState.CurrentStaticY = (dir.y + 1) / 2
		local start = (1 - CurrentDBState.CurrentStaticY) * (#this.Rows + 1)
		local hitRow = TypeGrid_NextFocusableLine(this, start, dir.y)

		if hitRow then
			CurrentDBState.CurrentStaticY = this.Rows[hitRow].CenterY / this:GetExtend().y
		end
	end
end

function TypeGrid_DoStaticInput(this)
	if Inputs.JustDown or Inputs.JustUp then
		local Box = this:GetExtend()
		local y = (CurrentDBState.CurrentStaticY or 0.5) * Box.y
		local hitRow = #this.Rows

		for i, row in ipairs(this.Rows) do
			if row.TopY < y then
				hitRow = i - 1

				break
			end
		end

		local newHitRow = nil

		if Inputs.JustDown then
			newHitRow = TypeGrid_NextFocusableLine(this, hitRow, 1)
		elseif Inputs.JustUp then
			newHitRow = TypeGrid_NextFocusableLine(this, hitRow, -1)
		end

		if newHitRow then
			CurrentDBState.CurrentStaticY = this.Rows[newHitRow].CenterY / Box.y

			return true
		end
	end

	return false
end

ShaderBackVignette = _EngineFuncs[292]([[
	float4 C = vector0;
	float rx = 1;
	float dist = 0;
	if (LocalPos.x < vector3.x)
	{
		dist = 3 + TexCoord.y;
		rx = max(0,1 - (vector3.x - LocalPos.x) / 10);
	}
	else if (LocalPos.x > vector3.z)
	{
		dist = 2 - TexCoord.y;
		rx = max(0, 1 - (LocalPos.x - vector3.z) / 10);
	}
	
	float ry = 1;
	if (LocalPos.y < vector3.y)
	{
		dist = 3 - TexCoord.x;
		ry = max(0,1 - (vector3.y - LocalPos.y) / 10);
	}
	else if (LocalPos.y > vector3.w)
	{
		dist = TexCoord.x;
		ry = max(0, 1 - (LocalPos.y - vector3.w) / 10);
	}
	
	float alphamul = rx * ry;
	if (alphamul == 0)
		discard;
	C.a *= alphamul;
	
	/*
	if (alphamul < 0.8)
	{
		dist /= 4;
		float f = (1 + sin( sin(vector4.x / 7) + dist * 314)) / 2;
		f += (1 + sin( vector4.x / -1.3 + dist * 49)) / 2;
		f += (1 + sin( vector4.x / -.5 + dist * 13)) / 2;
		f += (1 + sin( vector4.x / -.3 + (LocalPos.x + LocalPos.y) / 100)) / 2;
		f /= 4;
		C.a *= (alphamul * 1.2 + 0.8 * f * alphamul);
	}
	*/	
	
	RETURN(pow(C.bgra,2.2));
	]], DIALOG_HEADER)
ShaderColorInvPow = _EngineFuncs[292]([[
	float4 C = vector0;

	RETURN(pow(C.bgra,2.2));
	]], DIALOG_HEADER)

function TypeVignette_Draw(this, Center__)
	TypeVignette_Register(this)

	local state = CurrentDBState.Vignettes[this.Id]
	local effectMatrix = Matrix() * state.Scale
	effectMatrix.T.x = Center__.x - state.Scale^1.1 * Center__.x
	effectMatrix.T.y = -10 * state.Scale
	pushDone = PushWorldMatrix(CurrentDBState, this.Id, effectMatrix)
	local color = this.Color
	local grey = 0.21 * color.z + 0.72 * color.y + 0.07 * color.x
	local colorBW = Vector4(grey, grey, grey, color.w)
	local bordercolor = this.BorderColor
	local shaderImage = ShaderImagePow

	if state.BlackRatio then
		color = _FFILocalFuncs[163](this.Color, colorBW, state.BlackRatio)
		local bw = 0.21 * bordercolor.z + 0.72 * bordercolor.y + 0.07 * bordercolor.x
		bordercolor = _FFILocalFuncs[163](this.BorderColor, Vector4(bw, bw, bw, bordercolor.w), state.BlackRatio)
		shaderImage = ShaderImagePowBW

		_CScript.S089301670716120038480552023498570398(5, Vector4(state.BlackRatio, 40, 0, 0))
	else
		_CScript.S089301670716120038480552023498570398(5, Vector4(0, 40, 0, 0))
	end

	local Box = this:GetExtend() - this.ExtendBorder
	this.DrawBox = _FFILocalFuncs[208](Box) * 0.5 + _FFILocalFuncs[210](Center__)
	local extendedDrawBox = this.DrawBox * 1
	extendedDrawBox.y = extendedDrawBox.y - state.HoveredTimer * 50
	local InputIndex, IsUnder, IsTriggered, otherParams = UnderAndTriggered(this, extendedDrawBox)

	if IsTriggered then
		TriggerCallback(this, InputIndex, otherParams)
	end

	local effectBox = extendedDrawBox + Vector4(-10, -10, 10, 10) * math.max(state.HoveredTimer, 0.5)

	_CScript.S089301670716120038480552023498570398(0, color)
	_CScript.S089301670716120038480552023498570398(3, extendedDrawBox)
	_CScript.S089301670716120038480552023498570398(4, Vector4(state.EffectTimer, 0, 0, 0))
	_CScript.S01181055763692645060762502349857(effectBox, ShaderBackVignette)

	if GLOBALPICKNID then
		_FFILocalFuncs[241](0)
	end

	local inBox = this.DrawBox + Vector4(3, 3, -3, -3)

	if this.Image then
		_CScript.S0891183274272391766701500234985703984(0, this.Image)
		_CScript.S089301670716120038480552023498570398(0, this.ImageColor or Vector4(1, 1, 1, 1))

		local imageBox = inBox + Vector4(0, 80, 0, 0)

		_CScript.S01181055763692645060762502349857(imageBox, shaderImage)
	end

	if this.UpText then
		local upBox = inBox * 1
		upBox.y = upBox.w - 40

		_CScript.S089301670716120038480552023498570398(0, color)
		_CScript.S01181055763692645060762502349857(upBox, ShaderColorInvPow)

		position = Vector4((upBox.x + upBox.z) * 0.5, (upBox.y + upBox.w) * 0.5, 0, 0)

		_CScript.S018708812555776940187910023498570398(0.7, 0.7)

		if this.CharMargin then
			_CScript.S0199021768421255789009130234985703984251463252(this.Font, this.CharMargin)
		end

		_FFILocalFuncs[188](position, Vector4(0, 0, 0, 1), this.UpText, ShaderFontNoOutline)

		if this.CharMargin then
			_CScript.S019600308830536746105724023498570398425146325278(this.Font)
		end
	end

	if state.HoveredTimer > 0 then
		local titleBackground = inBox * 1
		titleBackground.y = titleBackground.y + state.TitleOffset
		titleBackground.w = titleBackground.y + 77

		_CScript.S089301670716120038480552023498570398(0, Vector4(0, 0, 0, state.HoveredTimer * 0.95))
		_CScript.S089301670716120038480552023498570398(5, Vector4(0, 25, 0, 0))
		_CScript.S01181055763692645060762502349857(titleBackground, ShaderColorBorderFade)
	end

	local titleLeft = inBox.x + 5

	if this.Icon then
		iconColor = Vector4(color.z, color.y, color.x, color.w)
		local iconColor = _FFILocalFuncs[163](Vector4(0, 0, 0, 1), iconColor, state.HoveredTimer)

		_CScript.S0891183274272391766701500234985703984(0, this.Icon)
		_CScript.S089301670716120038480552023498570398(0, iconColor)

		local iconBox = inBox * 1
		iconBox.x = iconBox.x + 5
		iconBox.y = iconBox.y + state.TitleOffset
		iconBox.z = iconBox.x + 77
		iconBox.w = iconBox.y + 77

		_CScript.S01181055763692645060762502349857(iconBox, shaderImage)

		titleLeft = titleLeft + 77 + 5
	end

	if this.Text then
		local x0 = titleLeft
		local x1 = inBox.z
		local position = Vector4(0)
		position.x = (x0 + x1) * 0.5
		position.y = inBox.y + 40 - 3 + state.TitleOffset
		local scale = this.TextScale or 1

		_CScript.S018708812555776940187910023498570398(scale, scale)

		if this.CharMargin then
			_CScript.S0199021768421255789009130234985703984251463252(this.Font, this.CharMargin)
		end

		local textSize = _FFILocalFuncs[185](this.Text)

		if textSize.z > x1 - x0 then
			local scaleX = (x1 - x0) / textSize.z

			_CScript.S018708812555776940187910023498570398(scale * scaleX, scale)
		end

		local textColor = _FFILocalFuncs[163](Vector4(0, 0, 0, 1.2), state.Enabled and this.Color or colorBW, state.HoveredTimer)

		_FFILocalFuncs[188](position, textColor, this.Text, ShaderFontNoOutline)

		if this.CharMargin then
			_CScript.S019600308830536746105724023498570398425146325278(this.Font)
		end
	end

	if state.Hovered and this.Desc then
		local position = Center__ * 1
		position.x = position.x - 3
		position.y = inBox.y + 40 - 25
		local scale = this.DescScale or 1

		_CScript.S018708812555776940187910023498570398(scale, scale * state.HoveredTimer)
		_CScript.S0199021768421255789009130234985703984251463252(this.Font, Vector4(0, 0, 0, -10))

		local descColor = Vector4(0, 0, 0, 1.2 * state.HoveredTimer)

		_FFILocalFuncs[188](position, descColor, this.Desc, ShaderFontNoOutline)
		_CScript.S019600308830536746105724023498570398425146325278(this.Font)
	end

	if pushDone then
		PopWorldMatrix(CurrentDBState, this.Id)
	end
end

function TypeVignette_GetExtend(this)
	if not this.Extend then
		local W = this.Width or Template.TypeVignette.Width + this.ExtendBorder.x
		local H = this.Height or Template.TypeVignette.Height + this.ExtendBorder.y
		this.Extend = Vector4(W, H, W, H)
	end

	return this.Extend
end

function TypeVignette_Register(this)
	if CurrentDBState.Vignettes == nil then
		CurrentDBState.Vignettes = {}
	end

	if CurrentDBState.Vignettes[this.Id] == nil then
		CurrentDBState.Vignettes[this.Id] = {
			Scale = 1,
			TitleOffset = 0,
			HoveredTimer = 0,
			EffectTimer = 0
		}
	end

	CurrentDBState.Vignettes[this.Id].Enabled = this.Enabled
end

function TypeVignette_UpdateHovered(state)
	if not state.Vignettes then
		return
	end

	local vigHovered = false

	for id, vig in pairs(state.Vignettes) do
		vig.Blackened = not vig.Enabled

		if state.SaveHoveredElement[id] ~= nil then
			vig.Hovered = true
			vigHovered = true
		else
			vig.Hovered = false
		end
	end

	if vigHovered then
		for id, vig in pairs(state.Vignettes) do
			if not vig.Hovered or not vig.Enabled then
				vig.Blackened = true
			end
		end
	end

	for id, vig in pairs(state.Vignettes) do
		if vig.Blackened then
			vig.BlackRatio = math.min(1, (vig.BlackRatio or 0) + _CScript.S0920048163272665575829650234985703984() * 0.004)
		elseif vig.BlackRatio then
			vig.BlackRatio = vig.BlackRatio - _CScript.S0920048163272665575829650234985703984() * 0.004

			if vig.BlackRatio <= 0 then
				vig.BlackRatio = nil
			end
		end

		if vig.Hovered then
			vig.HoveredTimer = math.min(1, (vig.HoveredTimer or 0) + _CScript.S0920048163272665575829650234985703984() * 0.004)
		else
			vig.HoveredTimer = math.max(0, (vig.HoveredTimer or 0) - _CScript.S0920048163272665575829650234985703984() * 0.004)
		end

		vig.EffectTimer = vig.EffectTimer + _CScript.S0920048163272665575829650234985703984() * 0.001
		vig.Scale = 1 * (1 - vig.HoveredTimer) + 1.4 * vig.HoveredTimer
		vig.TitleOffset = 200 * vig.HoveredTimer
	end
end

Media_Chevrons = {
	Blue = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Menu02/flecheBlu.png"),
	White = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Menu02/flecheBlanc.png"),
	Yellow = _CScript.S0425050575272361228949370234985703984251463("./DATA/Assets/UI/Menus/Menu02/flechejaune.png")
}

function TypeButtonChevron_Draw(this, Center)
	TypeButtonChevron_Register(this)

	local state = CurrentDBState.ButtonChevrons[this.Id]
	state.Used = true
	state.OffsetTarget = Vector4()
	state.ScaleTarget = this.TextScaleDraw or 1
	local extend = this:GetExtend()
	local halfSizeX = (extend.x - this.ExtendBorder.x) * 0.5
	local halfSizeY = (extend.y - this.ExtendBorder.y) * 0.5
	this.DrawBox = this.DrawBox or Vector4()
	this.DrawBox.x = Center.x - halfSizeX
	this.DrawBox.y = Center.y - halfSizeY
	this.DrawBox.z = Center.x + halfSizeX
	this.DrawBox.w = Center.y + halfSizeY
	local pushDone = false
	local startTime = math.min(2, state.Timer * 2)
	local decal = 0
	local clipping = nil
	local drawText = true
	local imageQuad = this.DrawBox * 1
	local colorMul = this.ColorMul or 1
	local numPass = 1

	if startTime < 2 then
		if startTime < 1 then
			decal = this.TextSize.x * 0.5 + 15
			drawText = false
			imageQuad.y = imageQuad.y + (1 - startTime) * this.ImageSize.y * 0.5
			imageQuad.w = imageQuad.w - (1 - startTime) * this.ImageSize.y * 0.5
		else
			decal = (1 - math.sin((startTime - 1) * 2) * 1.1) * (this.TextSize.x * 0.5 + 15)
		end

		clipping = this.DrawBox * 1
		clipping.x = clipping.x + this.ImageSize.x - 15 + decal
		clipping.z = clipping.z - this.ImageSize.x + 15 - decal
		state.HoveredTimer = 0
	end

	local scale = state.Scale
	local offset = state.Offset * 1
	local backColor = Vector4(1, 0.682, 0, 0.4)

	if state.HoveredTimer > 0 then
		local ratio = 1

		if state.HoveredTimer < 1 then
			ratio = 0.5 * (1 + math.sin((state.HoveredTimer - 0.5) * 3.1415))
		end

		scale = scale * (1 + ratio / 5)
		offset.z = offset.z + ratio * 40
		numPass = 2

		if not this.Hilight then
			backColor.w = backColor.w * ratio
		end
	end

	if this.FingerPush and this.Id and CurrentDBState.SaveHoveredElement[this.Id] then
		scale = 1

		for stick = 1, 2 do
			if CursorAvailable[stick] then
				offset.z = math.min(offset.z, math.max(0, Fingers[stick].z))
			end
		end
	end

	local effectMatrix = Matrix() * 1
	effectMatrix.I.x = scale
	effectMatrix.J.y = scale
	effectMatrix.T.x = Center.x * (1 - scale) + offset.x
	effectMatrix.T.y = Center.y * (1 - scale) + offset.y
	effectMatrix.T.z = offset.z
	local imageChevron = this.Hilight and Media_Chevrons.Yellow or Media_Chevrons.Blue

	for i = 1, numPass do
		if i == numPass and effectMatrix then
			pushDone = PushWorldMatrix(CurrentDBState, this.Id, effectMatrix)

			if state.Hovered and (state.HoveredBy == 1 or state.HoveredBy == 2) then
				Inputs.HoverMatrixUsed = effectMatrix:Clone()
			end

			if i == 2 then
				imageChevron = Media_Chevrons.Yellow
			end
		end

		if numPass == 2 then
			drawText = i == 2
		end

		if i == 2 or numPass == 1 and this.Hilight then
			local backquad = this.DrawBox * 1
			backquad.x = backquad.x + this.ImageSize.x / 2 + decal
			backquad.z = backquad.z - this.ImageSize.x / 2 - decal

			if backquad.x < backquad.z then
				backquad.y = backquad.y + this.ImageSize.y / 4
				backquad.w = backquad.w - this.ImageSize.y / 4

				_CScript.S089301670716120038480552023498570398(0, backColor * colorMul)
				_CScript.S01181055763692645060762502349857(backquad, ShaderColorPow)
			end
		end

		if drawText then
			_FFILocalFuncs[16](this.Font)
			_CScript.S0199021768421255789009130234985703984251463252(this.Font, Vector4(0, 0, 0, 3) * this.Scale)

			local scale = Vector2(this.Scale, this.Scale)

			_CScript.S018708812555776940187910023498570398(scale.x, scale.y)

			local shader = DefaultShaderFont

			if clipping then
				_CScript.S089301670716120038480552023498570398(3, clipping)

				shader = ShaderFontClip
			end

			DBDrawText(Center, this.Color * colorMul, tostring(this.Text), shader)
			_CScript.S019600308830536746105724023498570398425146325278(this.Font)
		end

		_CScript.S0891183274272391766701500234985703984(0, imageChevron)
		_CScript.S089301670716120038480552023498570398(0, Vector4(colorMul, colorMul, colorMul, colorMul))
		_CScript.S089301670716120038480552023498570398(5, Vector4(0, 0, 0, 0))

		local quad = imageQuad * 1
		quad.x = quad.x + decal
		quad.z = quad.x + this.ImageSize.x

		_CScript.S01181055763692645060762502349857(quad, ShaderImagePow)

		quad = imageQuad * 1
		quad.x = quad.z - decal
		quad.z = quad.x - this.ImageSize.x

		_CScript.S01181055763692645060762502349857(quad, ShaderImagePow)
	end

	if pushDone then
		PopWorldMatrix(CurrentDBState, this.Id)
	end

	if this.Callback and this.Callback.FunctionName then
		local InputIndex, IsUnder, IsTriggered, otherParams = UnderAndTriggered(this, this.DrawBox)

		if IsTriggered then
			TriggerCallback(this, InputIndex, otherParams)
		end
	end

	DRW_QuadFull_Disc(this.DrawBox, Vector4(0, 0, 0, 1e-05), this.RoundBorderRadius or 10, this.BorderColor)

	if GLOBALPICKNID then
		_FFILocalFuncs[241](0)
	end
end

function TypeButtonChevron_GetExtend(this)
	if not this.Extend then
		_FFILocalFuncs[16](this.Font)

		if this.CharMargin then
			_CScript.S0199021768421255789009130234985703984251463252(this.Font, this.CharMargin)
		end

		_CScript.S018708812555776940187910023498570398(this.Scale, this.Scale)

		this.TextSize = _FFILocalFuncs[185](tostring(this.Text))
		this.TextSize.w = this.TextSize.w - this.TextSize.y
		this.TextSize = _FFILocalFuncs[204](this.TextSize)
		this.ImageSize = _CScript.S043300792042873622743434023498570(Media_Chevrons.Blue) * this.Scale * 0.15
		this.Extend = Vector4((this.ImageSize.x + 10) * 2 + this.TextSize.x, this.ImageSize.y, 0, 0)
		this.Extend = this.Extend + this.ExtendBorder

		if this.CharMargin then
			_CScript.S019600308830536746105724023498570398425146325278(this.Font)
		end
	end

	return this.Extend
end

function TypeButtonChevron_Register(this)
	if CurrentDBState.ButtonChevrons == nil then
		CurrentDBState.ButtonChevrons = {}
	end

	local reset = nil

	if CurrentDBState.ButtonChevrons[this.Id] then
		reset = this.Text ~= CurrentDBState.ButtonChevrons[this.Id].Text
	else
		reset = true
	end

	if reset then
		CurrentDBState.ButtonChevrons[this.Id] = {
			Timer = 0,
			ScaleTarget = 1,
			Scale = 1,
			HoveredTimer = 0,
			Text = this.Text,
			OffsetTarget = Vector4(),
			Offset = Vector4()
		}
	end
end

function TypeButtonChevron_Update(state)
	if not state.ButtonChevrons then
		return
	end

	local dt = _CScript.S0920048163272665575829650234985703984() * 0.002

	for id, bt in pairs(state.ButtonChevrons) do
		if not bt.Used then
			state.ButtonChevrons[id] = nil
		else
			bt.Used = nil
			bt.Timer = bt.Timer + dt
			bt.Hovered = state.SaveHoveredElement[id] ~= nil

			if bt.Hovered then
				bt.HoveredBy = state.SaveHoveredElement[id].Input
			end

			if bt.Hovered then
				bt.HoveredTimer = math.min(1, (bt.HoveredTimer or 0) + _CScript.S0920048163272665575829650234985703984() * 0.004)
			else
				bt.HoveredTimer = math.max(0, (bt.HoveredTimer or 0) - _CScript.S0920048163272665575829650234985703984() * 0.004)
			end

			local blend = dt * 2
			bt.Scale = (1 - blend) * bt.Scale + blend * bt.ScaleTarget
			bt.Offset = _FFILocalFuncs[163](bt.Offset, bt.OffsetTarget, blend)
		end
	end
end

Template = {
	TypeText = {
		GetExtend = TypeText_GetExtend,
		Draw = TypeText_Draw,
		Color = Vector4(1, 1, 1, 1)
	},
	TypeTextLaser = {
		GetExtend = TypeTextLaser_GetExtend,
		Draw = TypeTextLaser_Draw,
		Color = Vector4(1, 1, 1, 1)
	},
	TypeMesh3D = {
		GetExtend = TypeMesh3D_GetExtend,
		Draw = TypeMesh3D_Draw,
		Color = Vector4(1, 1, 1, 1)
	},
	TypeImage = {
		GetExtend = TypeImage_GetExtend,
		Draw = TypeImage_Draw,
		Color = Vector4(1, 1, 1, 1)
	},
	TypeButton = {
		RoundBorderRadius = 15,
		GetExtend = TypeButton_GetExtend,
		Draw = TypeButton_Draw,
		ExtendBorder = Vector4(40, 20, 0, 0),
		Color = Vector4(0.1, 0.3, 0.3, 1)
	},
	TypeButtonChevron = {
		GetExtend = TypeButtonChevron_GetExtend,
		Draw = TypeButtonChevron_Draw,
		Color = Vector4(1, 1, 1, 1)
	},
	TypeSlider = {
		Max = 100,
		Height = 40,
		CanCapture = true,
		Value = 0,
		Width = 100,
		Min = 0,
		GetExtend = TypeSlider_GetExtend,
		Draw = TypeSlider_Draw,
		ExtendBorder = Vector4(20, 10, 0, 0) * 1,
		Color = Vector4(0.1, 0.3, 0.3, 1)
	},
	TypeGroup = {
		GetExtend = TypeGroup_GetExtend,
		Draw = TypeGroup_Draw,
		Filter = Vector4(0, 0, 0, 0)
	},
	TypeGroup_H = {
		GetExtend = TypeGroup_GetExtend,
		Draw = TypeGroup_Draw,
		Filter = Vector4(-1, 0, 0, 0)
	},
	TypeGroup_V = {
		GetExtend = TypeGroup_GetExtend,
		Draw = TypeGroup_Draw,
		Filter = Vector4(0, 1, 0, 0)
	},
	TypeScrollView = {
		Height = 100,
		CanCapture = true,
		Width = 100,
		GetExtend = TypeScrollView_GetExtend,
		Draw = TypeScrollView_Draw,
		ExtendBorder = Vector4(20, 20, 0, 0) * 1,
		BorderColor = Vector4(0, 0, 0, 1)
	},
	TypeTab = {
		GetExtend = TypeTab_GetExtend,
		Draw = TypeTab_Draw,
		Color = Vector4(1, 1, 1, 1),
		DoStaticInput = TypeTab_DoStaticInput,
		PostInit = TypeTab_PostInit
	},
	TypeProgressBar = {
		Height = 20,
		Width = 100,
		GetExtend = TypeProgressBar_GetExtend,
		Draw = TypeProgressBar_Draw,
		Color = Vector4(1, 1, 1, 1)
	},
	TypeGrid = {
		ColumnNumber = 1,
		RowNumber = 1,
		GetExtend = TypeGrid_GetExtend,
		Draw = TypeGrid_Draw,
		GotFocusByStaticInput = TypeGrid_GotFocusByStaticInput,
		DoStaticInput = TypeGrid_DoStaticInput
	},
	TypeVignette = {
		Height = 450,
		Width = 400,
		GetExtend = TypeVignette_GetExtend,
		Draw = TypeVignette_Draw,
		ExtendBorder = Vector4(20, 20, 0, 0)
	}
}
