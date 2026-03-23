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

Super_AddFBXToScene_Outlined = AddFBXToScene_Outlined
SimpleShader = _EngineFuncs[292]([[
	float gamma = vector0.x;
	float4 Albedo = pow(FETCH_B(tx0,TexCoord), gamma);
	Albedo.a = 1;
	RETURN(Albedo);
	]])
FakeLightShader = _EngineFuncs[292]([[
	float gamma = vector0.x;
	float illum = vector0.y;
	float4 Albedo = pow(FETCH_B(tx0,TexCoord), gamma);
	Albedo.xyz *= pow(dot(PosNormale.xyz, normalize(vector1.xyz)) * 0.5 + illum, 4) * 2.0;
	Albedo.xyz = saturate(Albedo.xyz);
	Albedo.a = 1;
	RETURN(Albedo);
	]])
OutlineShader = _EngineFuncs[292]("\tRETURN(vector5);\n\t")
ElectricShader = _EngineFuncs[292]([[
	float time = vector0.x;
	float4 copy = FETCH_B(tx0, TexCoord);

	float speed = 0.5;
	float tiling = 5;

	// low frequencies
	float2 txc = TexCoord.xy * 0.0065 * tiling + float2(1, 1) * time * 0.000014 * speed;
	float low = FETCH_B(tx1, txc);
	float sum = low;
	txc = TexCoord.xy * 0.0075 * tiling + float2(-0.15, 0.75) * time * 0.00002 * speed;
	sum += 0.5 * FETCH_B(tx1, txc);

	// hight frequencies
	txc = TexCoord.xy * 0.01 * tiling + float2(-0.38, -0.4) * time * 0.00015 * speed;
	sum += 0.4 * FETCH_B(tx1, txc);
	txc = TexCoord.xy * 0.03 * tiling + float2(0.1, -0.2) * time * 0.0002 * speed;
	sum += 0.35 * FETCH_B(tx1, txc);
	sum /= (1 + 0.5 + 0.4 + 0.35);
	
	float4 R = pow(1 - (2 * abs(sum - 0.5)), 30);
	R *= float4(0.1, 0.1, 1, 1);
	float4 burst = R * pow(low, 4);
	R = R * 0.5 + burst * 15;
	
	R = pow(saturate((1 - length(R))), 3) * copy + copy.a * R * 10;
	R = pow(R, 2.5);

	RETURN(R);
]])
ExplodingShader = _EngineFuncs[292]([[
	float time = vector0.x;
	float4 copy = FETCH_B(tx0, TexCoord);

	float f = 0.5;
	float s = abs(sin(2 * 3.14159 * f * time * 0.001));
	float4 explode = s * float4(1, 0.2, 0.05, 1);

	float4 R = copy + 1 * copy.a * explode;
	R = pow(R, 2.5);

	RETURN(R);
]])
PickupShader = _EngineFuncs[292]([[
	float4 R;

	float4 camPos;
	if (input.InstanceID & 1) camPos = cameraTRight;  
	else camPos = cameraTLeft;
	float3 Eye = normalize(WorldPos-camPos.xyz);
	float incidence = abs(dot(PosNormale,Eye.xyz));
	float distAtt = saturate(ScreenPos.z / 2000);
	R.xyz = pow(1-incidence,1) * (0.25 + distAtt * 0.3) * FBX_vector0.xyz;

	R.a = 0;
	RETURN(R);
]])
AdditiveShader = _EngineFuncs[292]([[
		float4 R = FETCH_B(tx0,TexCoord);
		float4 PrenderRes = FETCH_B(tx2,TexCoord);
		float4 albedoMult = float4(1, 1, 1, 1) - FBX_vector0;
		R.a = pow(PrenderRes.z,2.2);
		R.xyz *= R.a * 0.1;
		R.xyz *= albedoMult.xyz;
		R.w = 0;  // Additive
		RETURN(R);
]])
AdditiveUIShader = _EngineFuncs[292]([[
		float4 R = FETCH_B(tx0,TexCoord);
		float4 PrenderRes = FETCH_B(tx2,TexCoord);
		float4 albedoMult = float4(1, 1, 1, 1) - FBX_vector0;
		R.a = pow(PrenderRes.z,2.2);
		R.xyz *= R.a * 0.1;
		R.xyz *= albedoMult.xyz * vector2.x;
		R.w = 0;  // Additive
		RETURN(R);
]])
local ELECTRIC_NOISE = _CScript.S04260337395015127791801002349857(".\\DATA\\MAPS\\noise_2d.png")

function NewWidgetFbxInstance(fbxData, matrixOverride, isVisibleOverride, alphaOverride)
	local self = {}
	fbxData = fbxData or {}
	self.WidgetType = "Fbx"
	self.WidgetData = fbxData
	self.WidgetBinding = NewWidgetBinding(self, fbxData.Label)

	if matrixOverride then
		self.WidgetBinding.SetInitLocalMatrix(matrixOverride, isVisibleOverride or fbxData.IsVisible, alphaOverride or fbxData.Alpha)
	else
		self.WidgetBinding.SetInitLocalTRS(fbxData.LocalPosition, fbxData.LocalAngle, fbxData.LocalScale, isVisibleOverride or fbxData.IsVisible, alphaOverride or fbxData.Alpha)
	end

	if fbxData.TweensData then
		self.WidgetTweener = NewWidgetTweener(self, fbxData.TweensData)
	end

	if fbxData.PlugIDs then
		self.PlugsHandler = NewPlugsHandler()

		self.PlugsHandler.SetHiddenInMirror(not fbxData.IsVisibleInMirror)

		for _, v in pairs(fbxData.PlugIDs) do
			self.PlugsHandler.AddPlugID(v)
		end
	end

	self.WidgetBinding.AddSubWidgetsData(fbxData.SubWidgets)

	self.FbxPath = fbxData.FbxPath
	self.FbxType = fbxData.FbxType or "UNIC"
	self.AnchorOffset = fbxData.AnchorOffset
	self.AnchorAngle = fbxData.AnchorAngle
	self.AnchorScale = fbxData.AnchorScale
	self.RenderInTexture = fbxData.RenderInTexture
	self.RenderInTextureSize = fbxData.RenderInTextureSize or Vector2(256, 256)
	self.RenderInTextureFocal = fbxData.RenderInTextureFocal or 0.5
	self.RenderInTextureExploding = fbxData.RenderInTextureExploding
	self.RenderInTextureEMPed = fbxData.RenderInTextureEMPed
	self.RenderInTextureFakeLightDirection = fbxData.RenderInTextureFakeLightDirection or Vector4(1, 1, -1)
	self.RenderInTextureFakeLightIllum = fbxData.RenderInTextureFakeLightIllum or 0.5
	self.RenderInTextureWithPostEffect = fbxData.RenderInTextureWithPostEffect
	self.IsRenderedTextureReady = false
	self.OutlineColor = fbxData.OutlineColor or Vector4(1)
	self.OutlineThickness = fbxData.OutlineThickness or 5
	self.OutlineEnabled = fbxData.OutlineEnabled
	self.SelfIllum = fbxData.SelfIllum
	self.UITransparency = fbxData.UITransparency
	self.UITransparencyAlpha = fbxData.UITransparencyAlpha
	self.PreUITransparency = fbxData.PreUITransparency
	self.VolumetricFogColor = fbxData.VolumetricFogColor
	self.VolumetricFogIntensity = fbxData.VolumetricFogIntensity
	self.OnMeshSetup = fbxData.OnMeshSetup
	self.IsVisibleInMirror = fbxData.IsVisibleInMirror
	self.IsHiddenInFirstPersonView = fbxData.IsHiddenInFirstPersonView
	self.EdgeColor = fbxData.EdgeColor
	self.EdgeFactor = fbxData.EdgeFactor
	self.UseVRCameraCorrection = fbxData.UseVRCameraCorrection
	self.SkinID = fbxData.SkinID
	self.HiddenObjectIndexOrNames = fbxData.HiddenObjectIndexOrNames
	self.Color = fbxData.Color
	self.UseShaderNames = fbxData.UseShaderNames
	self.UseShaderParams = fbxData.UseShaderParams
	self.CurrentAnim = fbxData.DefaultAnim
	self.CurrentAnimDurationSec = nil
	self.CurrentAnimTimeSec = nil
	self.CurrentAnimRangeCursor = nil
	self.AnimIndexByName = nil
	self.MeshMediaIndex = nil
	self.IsMeshSetup = false
	self.IsRegisterToRender = false
	self.IsRegisterToRenderPostEffect = false
	self.IsCreated = false
	self.RenderTextureName = "W:" .. self.RenderInTextureSize.x .. " H:" .. self.RenderInTextureSize.y .. " B:4 T:0 Z:1 S:0 M:1 [" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "WXCV] VOID"
	self.RenderTextureMediaIndex = nil
	self.TempRenderTextureName = "W:" .. self.RenderInTextureSize.x .. " H:" .. self.RenderInTextureSize.y .. " B:4 T:0 Z:1 S:0 M:1 [" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "TEMP_WXCV] VOID"
	self.TempRenderTextureMediaIndex = nil
	self.IsPendingFbx = false
	self.PendingFbxMediaIndex = nil
	self.PendingFbxPath = nil
	self.PendingFbxType = nil
	self.PendingAnchorOffset = nil
	self.PendingAnchorAngle = nil
	self.PendingAnchorScale = nil
	self.PendingSkinID = nil

	function self.Create()
		_CScript.S07370095462542705278295602349857("Widget:FbxCreate")

		if self.FbxPath then
			self.MeshMediaIndex = _CScript.S04260337395015127791801002349857(self.FbxPath .. "[WidgetFbx" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "]" .. self.FbxType)
		end

		if self.RenderInTexture then
			self.RenderTextureMediaIndex = _CScript.S04260337395015127791801002349857(self.RenderTextureName)

			if self.RenderInTextureWithPostEffect then
				self.TempRenderTextureMediaIndex = _CScript.S04260337395015127791801002349857(self.TempRenderTextureName)
			end
		end

		self.IsCreated = true

		if self.PlugsHandler then
			self.PlugsHandler.CreatePlugs()
		end

		if self.WidgetTweener then
			self.WidgetTweener.Create()
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.Create()
	end

	function self.Destroy()
		self.IsCreated = false

		self.WidgetBinding.Destroy()
		_CScript.S07370095462542705278295602349857("Widget:FbxDestroy")

		if self.WidgetTweener then
			self.WidgetTweener.Destroy()
		end

		if self.PlugsHandler then
			self.PlugsHandler.DestroyPlugs()
		end

		if self.MeshMediaIndex then
			_EngineFuncs[296](self.MeshMediaIndex)
		end

		if self.PendingFbxMediaIndex then
			_EngineFuncs[296](self.PendingFbxMediaIndex)
		end

		if self.RenderTextureMediaIndex then
			_EngineFuncs[296](self.RenderTextureMediaIndex)
		end

		if self.TempRenderTextureMediaIndex then
			_EngineFuncs[296](self.TempRenderTextureMediaIndex)
		end

		self.SetRegisterToRender(false)
		self.SetRegisterToRenderPostEffect(false)

		self.MeshMediaIndex = nil
		self.PendingFbxMediaIndex = nil
		self.RenderTextureMediaIndex = nil
		self.TempRenderTextureMediaIndex = nil

		_CScript.S0739085425373811416208320234985()
	end

	function self.UpdateState(dt)
		_CScript.S07370095462542705278295602349857("Widget:FbxUpdateState")

		if self.WidgetTweener then
			self.WidgetTweener.Update(dt)
		end

		if self.IsPendingFbx and (self.PendingFbxMediaIndex == nil or _CScript.S0427097092706268675145110234985703984251(self.PendingFbxMediaIndex)) then
			if self.PlugsHandler then
				self.PlugsHandler.SetParentFbxMediaIndex(nil)
			end

			if self.MeshMediaIndex then
				_EngineFuncs[296](self.MeshMediaIndex)
			end

			self.FbxPath = self.PendingFbxPath
			self.FbxType = self.PendingFbxType or self.FbxType
			self.MeshMediaIndex = self.PendingFbxMediaIndex
			self.AnchorOffset = self.PendingAnchorOffset
			self.AnchorAngle = self.PendingAnchorAngle
			self.AnchorScale = self.PendingAnchorScale
			self.SkinID = self.PendingSkinID
			self.PendingFbxMediaIndex = nil
			self.PendingFbxPath = nil
			self.PendingFbxType = nil
			self.PendingAnchorOffset = nil
			self.PendingAnchorAngle = nil
			self.PendingAnchorScale = nil
			self.PendingSkinID = nil
			self.IsPendingFbx = false
			self.IsMeshSetup = false
		end

		if not self.IsMeshSetup and self.IsCreated then
			if self.MeshMediaIndex == nil or not self.RenderInTexture and _CScript.S0427097092706268675145110234985703984251(self.MeshMediaIndex) or self.RenderInTexture and _CScript.S0799059880683425319530680234985703984251(self.MeshMediaIndex) then
				if self.MeshMediaIndex then
					if self.SkinID then
						MAN_FX = MAN_FX or _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
						SkinTranspFakeLightShader = SkinTranspFakeLightShader or _EngineFuncs[357](MAN_FX, "ShaderSkinTranspFakeLight")

						_EngineFuncs[356](MAN_FX, "ApplySkinShader", self.MeshMediaIndex)
						_EngineFuncs[356](MAN_FX, "ApplySkinID", self.MeshMediaIndex, self.SkinID)
					end

					if self.UseShaderNames then
						for _, v in pairs(self.UseShaderNames) do
							local objectIndex = -1

							if v.ObjectIndexOrName then
								if type(v.ObjectIndexOrName) == "string" then
									objectIndex = _EngineFuncs[272](self.MeshMediaIndex, v.ObjectIndexOrName)
								else
									objectIndex = v.ObjectIndexOrName
								end
							end

							local shader = nil

							if v.Name == "Additive" then
								shader = AdditiveShader
							elseif v.Name == "AdditiveUI" then
								shader = AdditiveUIShader
							elseif v.Name == "Pickup" then
								shader = PickupShader
							end

							if shader then
								local shaderRef = nil

								if self.UITransparency then
									LastParallelRender = LastParallelRender or _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\LAST_PARALLEL_RENDER.LUA")
									shaderRef = _EngineFuncs[357](LastParallelRender, "GetShaderTransparencySpecial")

									_CScript.S08620667089072943714790102349857039842514632527(self.MeshMediaIndex, objectIndex, shader, shaderRef)
								elseif self.PreUITransparency then
									shaderRef = PreUITranspShader

									_FFILocalFuncs[105](self.MeshMediaIndex, objectIndex, 1)
									_CScript.S08620667089072943714790102349857039842514632527(self.MeshMediaIndex, objectIndex, shader, shaderRef)
								else
									shaderRef = Shader_Transp

									_FFILocalFuncs[105](self.MeshMediaIndex, objectIndex, 2)
									_CScript.S08620667089072943714790102349857039842514632527(self.MeshMediaIndex, objectIndex == -1 and -2 or objectIndex, shader, shaderRef)
								end
							end
						end
					end

					if self.UseShaderParams then
						for _, v in pairs(self.UseShaderParams) do
							local objectIndex = nil

							if v.ObjectIndexOrName then
								if type(v.ObjectIndexOrName) == "string" then
									objectIndex = _EngineFuncs[272](self.MeshMediaIndex, v.ObjectIndexOrName)
								else
									objectIndex = v.ObjectIndexOrName
								end
							end

							if objectIndex then
								_FFILocalFuncs[213](self.MeshMediaIndex, objectIndex, v.Index, v.Value)
							else
								_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, v.Index, v.Value)
							end
						end
					end

					if self.SelfIllum then
						_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 3, Vector4(0, 0, 0, self.SelfIllum))
					end

					if self.HiddenObjectIndexOrNames then
						for _, v in pairs(self.HiddenObjectIndexOrNames) do
							local objectIndex = nil

							if type(v) == "string" then
								objectIndex = _EngineFuncs[272](self.MeshMediaIndex, v)
							else
								objectIndex = v
							end

							if objectIndex then
								_FFILocalFuncs[103](self.MeshMediaIndex, objectIndex, true, true)
							end
						end
					end

					for objectIndex = 0, _CScript.S08081604352425379654006602349857039842514(self.MeshMediaIndex) - 1 do
						local objectName = _EngineFuncs[271](self.MeshMediaIndex, objectIndex)

						if objectName ~= nil and (string.find(objectName, "_COL") or string.find(objectName, "_CVX") or string.find(objectName, "Muzzle") or string.find(objectName, "HoloScreen") or string.find(objectName, "Hud")) then
							_FFILocalFuncs[103](self.MeshMediaIndex, objectIndex, true)
						end
					end

					if self.PlugsHandler then
						self.PlugsHandler.SetParentFbxMediaIndex(self.MeshMediaIndex)
					end

					if self.WidgetData.BonesLocalPositionFactor and self.WidgetData.BonesLocalPositionFactor ~= 1 then
						for objectIndex = 0, _CScript.S08081604352425379654006602349857039842514(self.MeshMediaIndex) - 1 do
							local localMatrix = _FFILocalFuncs[97](self.MeshMediaIndex, objectIndex)
							localMatrix.T = localMatrix.T * self.WidgetData.BonesLocalPositionFactor
							localMatrix.T.w = 1

							_CScript.S0856056368962943671936970234985703984251(self.MeshMediaIndex, objectIndex, localMatrix)
						end
					end

					_FFILocalFuncs[91](self.MeshMediaIndex)
					_CScript.S079415460045239319249421023498570398425146(self.MeshMediaIndex, true)

					if not self.IsVisibleInMirror then
						_FFILocalFuncs[102](self.MeshMediaIndex, -1, 2)
					end

					if self.IsHiddenInFirstPersonView then
						_FFILocalFuncs[102](self.MeshMediaIndex, -1, 1)
					end

					self.AnimIndexByName = {}

					for i = 0, _CScript.S080208042062110588248149023498570398425(self.MeshMediaIndex) - 1 do
						local animName = _FFILocalFuncs[224](self.MeshMediaIndex, i)
						self.AnimIndexByName[animName] = i
					end
				else
					self.AnimIndexByName = nil
				end

				if self.RenderInTexture then
					self.SetRegisterToRender(true)
				end

				if self.OnMeshSetup then
					self:OnMeshSetup()
				end

				self.IsMeshSetup = true
			end
		elseif self.PlugsHandler then
			self.PlugsHandler.UpdateState()
		end

		self.UpdateAnim(dt)
		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsState(dt)
	end

	function self.UpdateMatrix(parentMatrix, parentIsVisible, parentAlpha)
		_CScript.S07370095462542705278295602349857("Widget:FbxUpdateMatrix")
		self.WidgetBinding.UpdateGlobalMatrix(parentMatrix, parentIsVisible, parentAlpha)

		if self.IsMeshSetup and self.WidgetBinding.GlobalIsVisible and self.MeshMediaIndex then
			local globalMatrix = self.WidgetBinding.GlobalMatrix
			local sceneMatrix = globalMatrix:Clone()

			if self.AnchorOffset then
				sceneMatrix.T = sceneMatrix.T + globalMatrix * self.AnchorOffset
			end

			if self.AnchorAngle then
				sceneMatrix = _FFILocalFuncs[125](self.AnchorAngle) * sceneMatrix
			end

			if self.AnchorScale then
				sceneMatrix = sceneMatrix * self.AnchorScale
			end

			if self.UseVRCameraCorrection then
				_CScript.S08720741047313012357786202349857039842514632527(self.MeshMediaIndex, true)
			end

			if self.Color then
				_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, 4, self.Color)
			end

			if self.RenderInTexture then
				_EngineFuncs[286](self.MeshMediaIndex, sceneMatrix)
			else
				_EngineFuncs[286](self.MeshMediaIndex, sceneMatrix)

				if self.OutlineEnabled then
					Super_AddFBXToScene_Outlined(self.MeshMediaIndex, self.OutlineColor)
				end

				if self.UITransparency then
					AddFBXToScene_UI_Transparency(self.MeshMediaIndex, (self.UITransparencyAlpha or 1) * self.WidgetBinding.GlobalAlpha, Vector4())
				elseif self.PreUITransparency then
					AddFBXToScene_Pre_UI_Transparency(self.MeshMediaIndex, (self.UITransparencyAlpha or 1) * self.WidgetBinding.GlobalAlpha)
				elseif self.VolumetricFogColor then
					AddFBXToScene_VolumetricFog(self.MeshMediaIndex, self.VolumetricFogColor * (self.VolumetricFogIntensity or 1))
				elseif self.EdgeColor then
					AddFBXToScene_Edge(self.MeshMediaIndex, 0, self.EdgeColor, nil, self.EdgeFactor)
				else
					AddFBXToScene(self.MeshMediaIndex)
				end
			end

			if self.PlugsHandler then
				self.PlugsHandler.UpdateDisplay()
			end
		end

		_CScript.S0739085425373811416208320234985()
		self.WidgetBinding.UpdateSubWidgetsMatrix()
	end

	function self.UpdateRender()
		if self.IsMeshSetup and _CScript.S0427097092706268675145110234985703984251(self.RenderTextureMediaIndex) and (not self.TempRenderTextureMediaIndex or _CScript.S0427097092706268675145110234985703984251(self.TempRenderTextureMediaIndex)) then
			local drawPostEffect = self.RenderInTextureWithPostEffect and self.IsRegisterToRenderPostEffect
			local drawMainMesh = self.IsRegisterToRender
			local drawTempTexture = drawPostEffect and drawMainMesh
			local RTT = drawTempTexture and self.TempRenderTextureMediaIndex or self.RenderTextureMediaIndex
			local gamma = drawTempTexture and 1 or 2.2

			_EngineFuncs[281]()
			_FFILocalFuncs[178](RTT)
			_FFILocalFuncs[200](true, true, Vector4())

			if self.MeshMediaIndex then
				_FFILocalFuncs[195]()

				local projmat = _FFILocalFuncs[197](Vector4(-1, -1, 1, 1) * self.RenderInTextureFocal, 0.1, 10000)

				_CScript.S0144022757359343881487210234985703984(projmat, Matrix(), Matrix())
				_CScript.S08431272407465994956286902349857039842(self.MeshMediaIndex)
				_CScript.S0846143143819496137321380234985703984251463252784(self.MeshMediaIndex)

				if drawMainMesh then
					_CScript.S02071769971596940578820602349857039842514()

					if self.OutlineEnabled then
						_FFILocalFuncs[200](true, true, self.OutlineColor)
					end

					_FFILocalFuncs[173](true, true)

					if self.Shader then
						_FFILocalFuncs[95](self.MeshMediaIndex, self.Shader)
					elseif self.SkinID then
						_CScript.S089301670716120038480552023498570398(0, Vector4(gamma, self.RenderInTextureFakeLightIllum))
						_CScript.S089301670716120038480552023498570398(1, self.RenderInTextureFakeLightDirection)
						_FFILocalFuncs[95](self.MeshMediaIndex, SkinTranspFakeLightShader)
					else
						_CScript.S089301670716120038480552023498570398(0, Vector4(gamma, self.RenderInTextureFakeLightIllum))
						_CScript.S089301670716120038480552023498570398(1, self.RenderInTextureFakeLightDirection)
						_FFILocalFuncs[95](self.MeshMediaIndex, FakeLightShader)
					end
				end

				if drawPostEffect then
					_FFILocalFuncs[178](self.RenderTextureMediaIndex)
					_FFILocalFuncs[200](true, true, Vector4())
					_FFILocalFuncs[195]()
					_CScript.S0201042675899702849330190234985703984251()

					local time = _CScript.S09231836102136961342571202349857039()
					time = time % 1000000

					_CScript.S089301670716120038480552023498570398(0, Vector4(time, 0, 0, 0))
					_CScript.S0891183274272391766701500234985703984(0, self.TempRenderTextureMediaIndex)
					_CScript.S0891183274272391766701500234985703984(1, ELECTRIC_NOISE)

					local shader = self.RenderInTextureEMPed and ElectricShader or ExplodingShader

					_CScript.S01181055763692645060762502349857(Vector4(0, 0, self.RenderInTextureSize.x, self.RenderInTextureSize.y), shader)
				end
			end

			_FFILocalFuncs[178]()

			self.IsRenderedTextureReady = true

			self.SetRegisterToRender(self.CurrentAnim ~= nil)
			self.SetRegisterToRenderPostEffect(self.RenderInTextureEMPed or self.RenderInTextureExploding)
		end
	end

	function self.SetOutlineEnabled(enabled, overrideColor, overrideThickness)
		if enabled ~= nil and enabled ~= self.OutlineEnabled then
			self.OutlineEnabled = enabled

			if self.RenderInTexture then
				self.SetRegisterToRender(true)
			end
		end

		if overrideColor ~= nil and overrideColor ~= self.OutlineColor then
			self.OutlineColor = overrideColor

			if self.RenderInTexture then
				self.SetRegisterToRender(true)
			end
		end

		if overrideThickness ~= nil and overrideThickness ~= self.OutlineThickness then
			self.OutlineThickness = overrideThickness

			if self.RenderInTexture then
				self.SetRegisterToRender(true)
			end
		end
	end

	function self.SetRenderInTextureEMPed(enabled)
		if enabled ~= self.RenderInTextureEMPed then
			self.RenderInTextureEMPed = enabled

			if self.RenderInTexture then
				self.SetRegisterToRender(true)
				self.SetRegisterToRenderPostEffect(self.RenderInTextureEMPed or self.RenderInTextureExploding)
			end
		end
	end

	function self.SetRenderInTextureExploding(enabled)
		if enabled ~= self.RenderInTextureExploding then
			self.RenderInTextureExploding = enabled

			if self.RenderInTexture then
				self.SetRegisterToRender(true)
				self.SetRegisterToRenderPostEffect(self.RenderInTextureEMPed or self.RenderInTextureExploding)
			end
		end
	end

	function self.SetRenderInTextureFakeLight(illum, direction)
		if illum and illum ~= self.RenderInTextureFakeLightIllum then
			self.RenderInTextureFakeLightIllum = illum

			if self.RenderInTexture then
				self.SetRegisterToRender(true)
			end
		end

		if direction and direction ~= self.RenderInTextureFakeLightDirection then
			self.RenderInTextureFakeLightDirection = direction

			if self.RenderInTexture then
				self.SetRegisterToRender(true)
			end
		end
	end

	function self.SetRegisterToRender(registerToRender)
		if self.IsRegisterToRender ~= registerToRender then
			local wasRegistered = self.IsRegisterToRender or self.IsRegisterToRenderPostEffect
			local needToRegister = registerToRender or self.IsRegisterToRenderPostEffect

			if needToRegister and not wasRegistered then
				WIDGET_RegisterWidgetToRender(self)
			elseif not needToRegister and wasRegistered then
				WIDGET_UnregisterWidgetToRender(self)
			end

			self.IsRegisterToRender = registerToRender
		end
	end

	function self.SetRegisterToRenderPostEffect(registerToRenderPostEffect)
		if self.IsRegisterToRenderPostEffect ~= registerToRenderPostEffect then
			local wasRegistered = self.IsRegisterToRender or self.IsRegisterToRenderPostEffect
			local needToRegister = registerToRenderPostEffect or self.IsRegisterToRender

			if needToRegister and not wasRegistered then
				WIDGET_RegisterWidgetToRender(self)
			elseif not needToRegister and wasRegistered then
				WIDGET_UnregisterWidgetToRender(self)
			end

			self.IsRegisterToRenderPostEffect = registerToRenderPostEffect
		end
	end

	function self.IsReady()
		return self.IsMeshSetup and self.WidgetBinding.AreSubWidgetsReady()
	end

	function self.SetFbxPath(fbxPath, anchorOffset, anchorAngle, anchorScale, skinID)
		if fbxPath ~= self.FbxPath then
			if self.PendingFbxMediaIndex ~= nil then
				_EngineFuncs[296](self.PendingFbxMediaIndex)

				self.PendingFbxMediaIndex = nil
				self.PendingFbxPath = nil
				self.PendingFbxType = nil
				self.PendingAnchorOffset = nil
				self.PendingAnchorAngle = nil
				self.PendingAnchorScale = nil
				self.PendingSkinID = nil
			end

			if fbxPath ~= nil then
				self.PendingFbxMediaIndex = _CScript.S04260337395015127791801002349857(fbxPath .. "[WidgetFbx" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "]" .. self.FbxType)
				self.PendingFbxPath = fbxPath
				self.PendingFbxType = self.FbxType
				self.PendingAnchorOffset = anchorOffset
				self.PendingAnchorAngle = anchorAngle
				self.PendingAnchorScale = anchorScale
				self.PendingSkinID = skinID
			end

			self.IsPendingFbx = true
		end
	end

	function self.SetFbxPathAndType(fbxPath, fbxType, anchorOffset, anchorAngle, anchorScale, skinID)
		fbxType = fbxType or "UNIC"

		if fbxPath ~= self.FbxPath or fbxType ~= self.FbxType then
			if self.PendingFbxMediaIndex ~= nil then
				_EngineFuncs[296](self.PendingFbxMediaIndex)

				self.PendingFbxMediaIndex = nil
				self.PendingFbxPath = nil
				self.PendingFbxType = nil
				self.PendingAnchorOffset = nil
				self.PendingAnchorAngle = nil
				self.PendingAnchorScale = nil
				self.PendingSkinID = nil
			end

			if fbxPath ~= nil then
				self.PendingFbxMediaIndex = _CScript.S04260337395015127791801002349857(fbxPath .. "[WidgetFbx" .. _CScript.S04490185084381500306389702349857039() .. ":" .. self.WidgetBinding.WidgetUID .. "]" .. fbxType)
				self.PendingFbxPath = fbxPath
				self.PendingFbxType = fbxType
				self.PendingAnchorOffset = anchorOffset
				self.PendingAnchorAngle = anchorAngle
				self.PendingAnchorScale = anchorScale
				self.PendingSkinID = skinID
			end

			self.IsPendingFbx = true
		end
	end

	function self.SetSkinID(skinID)
		if skinID ~= self.SkinID then
			if self.IsPendingFbx then
				self.PendingSkinID = skinID
			else
				self.SkinID = skinID

				if self.MeshMediaIndex and self.IsMeshSetup then
					MAN_FX = MAN_FX or _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
					SkinTranspFakeLightShader = SkinTranspFakeLightShader or _EngineFuncs[357](MAN_FX, "ShaderSkinTranspFakeLight")

					_EngineFuncs[356](MAN_FX, "ApplySkinShader", self.MeshMediaIndex)
					_EngineFuncs[356](MAN_FX, "ApplySkinID", self.MeshMediaIndex, skinID)

					if self.RenderInTexture then
						self.SetRegisterToRender(true)
					end
				end
			end
		end
	end

	function self.SetFbxVector(vectorId, vectorValue)
		if self.MeshMediaIndex and self.IsMeshSetup then
			_CScript.S0863045077501208287361270234985703984251(self.MeshMediaIndex, vectorId, vectorValue)

			if self.PlugsHandler then
				self.PlugsHandler.SetFbxVector(vectorId, vectorValue)
			end
		end
	end

	function self.SetAnim(idOrName, speed, loop, reversed, cursor, blend, range)
		if idOrName then
			self.CurrentAnim = {
				IdOrName = idOrName,
				Speed = speed,
				Loop = loop,
				Reversed = reversed,
				Cursor = cursor,
				Blend = blend,
				Range = range
			}
			self.CurrentAnimDurationSec = nil
			self.CurrentAnimTimeSec = nil
			self.CurrentAnimRangeCursor = nil
		else
			self.CurrentAnim = nil
			self.CurrentAnimDurationSec = nil
			self.CurrentAnimTimeSec = nil
			self.CurrentAnimRangeCursor = nil
		end
	end

	function self.SetAnimParams(params)
		self.CurrentAnim = params
		self.CurrentAnimDurationSec = nil
		self.CurrentAnimTimeSec = nil
		self.CurrentAnimRangeCursor = nil
	end

	function self.UpdateAnim(dt)
		if self.CurrentAnim and self.MeshMediaIndex and self.IsMeshSetup and not self.IsPendingFbx then
			if not self.CurrentAnim.Id then
				if type(self.CurrentAnim.IdOrName) == "string" then
					self.CurrentAnim.Id = self.AnimIndexByName[self.CurrentAnim.IdOrName]
				else
					self.CurrentAnim.Id = self.CurrentAnim.IdOrName
				end

				if not self.CurrentAnim.Id then
					self.CurrentAnim.Id = -1
				end
			end

			if not self.CurrentAnimTimeSec and not self.CurrentAnimDurationSec and not self.CurrentAnimRangeCursor then
				self.CurrentAnimDurationSec = _CScript.S08000936179975461799825802349857039842514(self.MeshMediaIndex, self.CurrentAnim.Id) * 0.001
				self.CurrentAnimTimeSec = (self.CurrentAnim.Cursor or 0) * self.CurrentAnimDurationSec
				self.CurrentAnimRangeCursor = 0
			end

			local blend = self.CurrentAnim.Blend or 0

			_FFILocalFuncs[222](self.MeshMediaIndex, self.CurrentAnim.Id, 0, self.CurrentAnimTimeSec * 1000, blend)

			local isAnimAtEnd = false

			if self.CurrentAnim.Reversed then
				isAnimAtEnd = self.CurrentAnimTimeSec <= 0
			else
				isAnimAtEnd = self.CurrentAnimDurationSec <= self.CurrentAnimTimeSec
			end

			local isRangeReached = self.CurrentAnim.Range and self.CurrentAnim.Range == self.CurrentAnimRangeCursor

			if self.CurrentAnim.Speed ~= 0 and (not isAnimAtEnd or self.CurrentAnim.Loop) and not isRangeReached then
				local speed = self.CurrentAnim.Speed or 1

				if self.CurrentAnim.Reversed then
					local moveTime = dt * speed
					local nextTime = self.CurrentAnimTimeSec - moveTime

					if nextTime < 0 then
						if self.CurrentAnim.Loop then
							nextTime = self.CurrentAnimDurationSec + nextTime
						else
							nextTime = 0
							moveTime = self.CurrentAnimTimeSec
						end
					end

					local nextRange = self.CurrentAnimRangeCursor + moveTime / self.CurrentAnimDurationSec

					if self.CurrentAnim.Range and self.CurrentAnim.Range <= nextRange then
						nextTime = (self.CurrentAnim.Cursor - self.CurrentAnim.Range) % 1 * self.CurrentAnimDurationSec
						nextRange = self.CurrentAnim.Range
					end

					self.CurrentAnimTimeSec = nextTime
					self.CurrentAnimRangeCursor = nextRange
				else
					local moveTime = dt * speed
					local nextTime = self.CurrentAnimTimeSec + moveTime

					if self.CurrentAnimDurationSec < nextTime then
						if self.CurrentAnim.Loop then
							nextTime = nextTime - self.CurrentAnimDurationSec
						else
							nextTime = self.CurrentAnimDurationSec
							moveTime = nextTime - self.CurrentAnimTimeSec
						end
					end

					local nextRange = self.CurrentAnimRangeCursor + moveTime / self.CurrentAnimDurationSec

					if self.CurrentAnim.Range and self.CurrentAnim.Range <= nextRange then
						nextTime = (self.CurrentAnim.Cursor + self.CurrentAnim.Range) % 1 * self.CurrentAnimDurationSec
						nextRange = self.CurrentAnim.Range
					end

					self.CurrentAnimTimeSec = nextTime
					self.CurrentAnimRangeCursor = nextRange
				end
			else
				self.CurrentAnim = nil
				self.CurrentAnimDurationSec = nil
				self.CurrentAnimTimeSec = nil
				self.CurrentAnimRangeCursor = nil
			end

			if self.RenderInTexture then
				self.SetRegisterToRender(true)
			end
		end
	end

	return self
end

function PreloadWidgetFbxData(widgetData)
	if widgetData.FbxPath then
		MEDIA_Preload(widgetData.FbxPath)
	end
end

WIDGET_RegisterWidgetType("Fbx", NewWidgetFbxInstance, PreloadWidgetFbxData)
