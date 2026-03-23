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

function DBInfos_Preload()
	LUA_DialogBox = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\DIALOG_BOX.LUA")
	AFTER_TRANSPARENCE = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\AFTER_TRANSPARENCE.LUA")
	LUA_LastParallelRender = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\LAST_PARALLEL_RENDER.LUA")
	LUA_ManSave = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SAVE.LUA")

	for _, tabitem in pairs(DBInfos_TabItems) do
		if tabitem.Preload then
			tabitem:Preload()
		end
	end

	Image_Background2 = MEDIA_Preload("./DATA/Assets/UI/Menus/MENU02/BigFondPlayer2.psd")
	Image_BackgroundFrame = MEDIA_Preload("./DATA/Assets/UI/Menus/MENU02/BigFondPlayerSimpleframe.png")
	MaskTextures = {
		Center = MEDIA_Preload("./DATA/Assets/UI/HandsGesture/textures/ViveTouchMaskCenter.png"),
		Down = MEDIA_Preload("./DATA/Assets/UI/HandsGesture/textures/ViveTouchMaskDown.png"),
		Left = MEDIA_Preload("./DATA/Assets/UI/HandsGesture/textures/ViveTouchMaskLeft.png"),
		Right = MEDIA_Preload("./DATA/Assets/UI/HandsGesture/textures/ViveTouchMaskRigh.png"),
		Up = MEDIA_Preload("./DATA/Assets/UI/HandsGesture/textures/ViveTouchMaskUp.png"),
		White = MEDIA_Preload("./DATA/Assets/TextureBank/Colours/10.png")
	}
end

function DBInfos_GetController()
	local hmd = _CScript.S097514829923711943842848023498570()

	if hmd == 2 then
		return 2, "OculusTouch"
	elseif hmd == 3 then
		return 3, "HtcVive"
	elseif hmd == 4 then
		return 4, "MicrosoftMixedAR"
	elseif hmd == 5 then
		return 1
	elseif hmd == 6 then
		if INPUT_HasBothVRControllers() then
			return 61, "PSMove"
		else
			return 6, "PSPad"
		end
	end

	return 1
end

function DBInfos_CreateLayout(params)
	local id = params and params.Id or DBInfos_Layout and DBInfos_Layout.Id or "DlgInformation"
	local prio = params and params.Priority or DBInfos_Layout and DBInfos_Layout.Priority or 13
	local activeTab = params and params.ActiveTab and params.ActiveTab or 1

	if DBInfos_TabItemControls then
		DBInfos_TabItemControls.InitParams(DBInfos_TabItemControls)
	end

	DBInfos_BuildTabLayout(activeTab)

	HologramShaderRef = _EngineFuncs[357](AFTER_TRANSPARENCE, "GetHologramShader")
	ShaderMesh3D = _EngineFuncs[357](LUA_LastParallelRender, "ShaderMesh3D")
	local image0 = {
		Class = "TypeImage",
		Pow22 = true,
		Image = Image_Background2,
		Scale2 = Vector2(1.1, 1.1)
	}
	local image1 = {
		Class = "TypeImage",
		Pow22 = true,
		Image = Image_BackgroundFrame,
		Color = Vector4(1, 1, 1, 1),
		Scale2 = Vector2(1.1, 1.1)
	}
	local bottomSpace = {
		Class = "TypeGroup",
		Width = 300,
		Height = 300
	}
	local leftSpace = {
		Class = "TypeGroup",
		Width = 300,
		Height = 300
	}
	local rightSpace = {
		Class = "TypeGroup",
		Width = 300,
		Height = 300
	}
	local result = {
		PlaySoundOnHover = "Play_UI_Menu_Button",
		Class = "TypeGroup_H",
		SelectedId = "MainTab",
		Id = id,
		Priority = prio,
		MatrixOffset = _FFILocalFuncs[147](Vector4(1, 1, 1, 1)),
		Callback = {
			AfterDraw = "DBInfos_AfterDraw"
		},
		BottomSpace = bottomSpace,
		LeftSpace = leftSpace,
		RightSpace = rightSpace,
		SubContents = {
			leftSpace,
			{
				Class = "TypeGroup",
				SubContents = {
					image0,
					image1,
					{
						Class = "TypeGroup_V",
						RoundBorderRadius = 35,
						ExtendBorder = Vector4(20, 20, 0, 0) * 2,
						SubContents = {
							BuildSeparator(100, 400),
							{
								Class = "TypeGroup_H",
								SubContents = {
									BuildLabelImageAndText(Media_BackTitle, LOC("MENU_INFORMATIONS"), 1.4, {
										TextOffset = Vector4(0, 0, 0, 0),
										TextColor = Vector4(1, 0.89, 0.4, 0.8)
									}),
									BuildSeparator(350, 0)
								}
							},
							DBInfos_TabLayout,
							{
								Class = "TypeGroup_H",
								SubContents = {
									BuildSeparator(350, 0),
									BuildButtonChevrons("ButtonExit", LOC("MENU_BACK"), "DBInfos_OnExit", nil, {
										Scale = 1.3
									})
								}
							},
							BuildSeparator(100, 100),
							bottomSpace
						}
					}
				}
			},
			rightSpace
		}
	}

	return result
end

function DBInfos_AfterDraw(mat)
	if DBInfos_TabLayout.CurrentTab == 1 then
		DrawControllers(mat)
	end
end

function DBInfos_Create(params)
	if DBInfos_TabLayout then
		DBInfos_TabLayout.CurrentTab = 1
	end

	DBInfos_Callbacks = params.Callbacks
	DBInfos_Layout = DBInfos_CreateLayout(params)
	DBInfos_Layout.Update = "DBInfos_Update"

	return DBInfos_Layout
end

function DBInfos_Destroy()
	DBInfos_Layout = nil
	DBInfos_TabLayout = {}
	DBInfos_Callbacks = {}
end

function DBInfos_Update(db)
	DBInfos_UpdateTabLayoutContent()

	return DBInfos_Layout
end

function DBInfos_OnIsPadModChanged(ispadmode)
	if DBInfos_TabItemControls then
		DBInfos_TabItemControls.DoFirstSetControl = true
		DBInfos_TabItemControls.CurrentControl = nil
	end

	if DBInfos_Layout then
		DBInfos_Layout = DBInfos_CreateLayout(params)
		DBInfos_Layout.Update = "DBInfos_Update"
	end
end

DBInfos_TabItems = {}
DBInfos_TabLayout = {}

function DBInfos_BuildTabLayout(currentTab)
	DBInfos_TabLayout = {
		Class = "TypeTab",
		Id = "MainTab",
		NoHeaderBox = true,
		SubContents = {},
		Callback = {
			OnTabChanged = "DBInfos_OnTabChanged"
		},
		SubContents = {}
	}

	AddTabPictos(DBInfos_TabLayout, 350)

	for i, tabitem in pairs(DBInfos_TabItems) do
		local isvisible = true

		if tabitem.IsVisible then
			isvisible = tabitem:IsVisible()
		end

		if isvisible then
			local index = #DBInfos_TabLayout.SubContents + 1
			DBInfos_TabLayout.SubContents[index] = tabitem:GetContent()
			DBInfos_TabLayout.SubContents[index].TabItemIndex = i
		end
	end

	DBInfos_TabLayout.CurrentTab = DBInfos_TabLayout.CurrentTab or currentTab or 1

	DBInfos_OnTabChanged(DBInfos_TabLayout.CurrentTab)
end

function DBInfos_OnTabChanged(index)
	DBInfos_TabLayout.CurrentTab = index

	if DBInfos_Layout then
		DBInfos_Layout.BottomSpace.SubContents = nil
		DBInfos_Layout.LeftSpace.SubContents = nil
		DBInfos_Layout.RightSpace.SubContents = nil
	end

	for i, tab in pairs(DBInfos_TabLayout.SubContents) do
		tab.HeaderLayout.Color = index == i and Vector4(0, 0.68, 1, 1) or Vector4(1, 1, 1, 1)
		tab.HeaderLayout.TextOffsetDraw = index == i and Vector4(0, 0, 40, 0) or nil
		tab.HeaderLayout.TextScaleDraw = index == i and 1.2 or nil
		tab.HeaderLayout.Hilight = index == i
	end
end

function DBInfos_GetCurrentTabItem()
	if not DBInfos_TabLayout.CurrentTab or not DBInfos_TabLayout.SubContents then
		return nil
	end

	if DBInfos_TabLayout.CurrentTab < 1 or DBInfos_TabLayout.CurrentTab > #DBInfos_TabLayout.SubContents then
		return nil
	end

	local tab = DBInfos_TabLayout.SubContents[DBInfos_TabLayout.CurrentTab].TabItemIndex

	if not tab or tab < 1 or tab > #DBInfos_TabItems then
		return nil
	end

	return DBInfos_TabItems[tab]
end

function DBInfos_UpdateTabLayoutContent()
	local ti = DBInfos_GetCurrentTabItem()

	if ti and ti.UpdateContent then
		ti:UpdateContent()
	end
end

DBInfos_Callbacks = {}

function DBInfos_OnExit()
	if DBInfos_Callbacks and DBInfos_Callbacks.LuaIndex and DBInfos_Callbacks.OnClosed then
		_EngineFuncs[356](DBInfos_Callbacks.LuaIndex, DBInfos_Callbacks.OnClosed, {
			DialogResult = "OK",
			Id = DBInfos_Layout.Id,
			Callbacks = DBInfos_Callbacks.ChainedCallbacks
		})
	end
end

function DBInfos_GetAnim(control, name)
	for i, anim in ipairs(control.AnimationsList) do
		if name == anim.FriendlyName then
			return anim
		end
	end

	return nil
end

function DBInfos_3DControlCreateAnimation(control, animNames)
	local names = nil

	if type(animNames) == "string" then
		names = {
			animNames
		}
	else
		names = animNames
	end

	local anims = {}

	for _, name in ipairs(names) do
		local anim = DBInfos_GetAnim(control, name)

		if anim ~= nil then
			table.insert(anims, anim)
		end
	end

	if #anims == 0 then
		return nil
	end

	return {
		Timer = 0,
		AnimTimer = 0,
		Anims = anims,
		Update = function (owner, control, this)
			local delta = _CScript.S0920048163272665575829650234985703984() * (this.Close and -0.01 or 0.01)
			this.Timer = math.min(math.max(0, this.Timer + delta), 1)
			this.End = this.Timer == 0
			this.AnimTimer = this.AnimTimer + _CScript.S0920048163272665575829650234985703984() * 0.01
			animCursor = (math.sin(this.AnimTimer) + 1) * 0.5

			if control.NeutralAnim then
				_FFILocalFuncs[222](control.Control, control.NeutralAnim.Index, 0, 1, 1 - animCursor)
				_FFILocalFuncs[222](control.Outline, control.NeutralAnim.Index, 0, 1, 1 - animCursor)
			end

			for _, anim in ipairs(this.Anims) do
				local objnames = anim.HighlightableObjectNames

				if objnames ~= nil then
					for _, bonename in ipairs(objnames) do
						control:OutlineObject(bonename, owner.DBInfos_Masks[anim.FriendlyName])
					end
				end

				_FFILocalFuncs[222](control.Control, anim.Index, 0, 0, animCursor)
				_FFILocalFuncs[222](control.Outline, anim.Index, 0, 0, animCursor)
			end
		end
	}
end

function DBInfos_3DControlCreateAnimationSequence(control, sequence)
	if #sequence == 0 then
		return nil
	end

	for _, anim in ipairs(sequence) do
		if anim.BlendNeutral == nil then
			anim.BlendNeutral = true
		end
	end

	return {
		Timer = 0,
		AnimTimer = 0,
		Index = 0,
		Sequence = sequence,
		Update = function (owner, control, this)
			local delta = _CScript.S0920048163272665575829650234985703984() * (this.Close and -0.01 or 0.01)
			this.Timer = math.min(math.max(0, this.Timer + delta), 1)
			this.End = this.Timer == 0

			if this.Anim == nil then
				this.Index = this.Index + 1

				if this.Index > #this.Sequence then
					this.Index = 1
				end

				this.Anim = DBInfos_GetAnim(control, this.Sequence[this.Index].Anim)
				this.AnimTimer = 0
				this.AnimTimeOut = this.Sequence[this.Index].TimeOut * 0.01
				local rotate = this.Sequence[this.Index].Rotate

				if rotate and owner.DBInfos_Rotation[rotate] then
					control.Rotate = owner.DBInfos_Rotation[rotate]
				end
			end

			this.AnimTimer = this.AnimTimer + _CScript.S0920048163272665575829650234985703984() * 0.01
			animCursor = (math.sin(this.AnimTimer) + 1) * 0.5

			if this.Sequence[this.Index].BlendNeutral and control.NeutralAnim then
				_FFILocalFuncs[222](control.Control, control.NeutralAnim.Index, 0, 1, 1 - animCursor)
				_FFILocalFuncs[222](control.Outline, control.NeutralAnim.Index, 0, 1, 1 - animCursor)
			end

			if this.Anim ~= nil then
				local objnames = this.Anim.HighlightableObjectNames

				if objnames ~= nil then
					for _, bonename in ipairs(objnames) do
						control:OutlineObject(bonename, owner.DBInfos_Masks[this.Anim.FriendlyName])
					end
				end

				_FFILocalFuncs[222](control.Control, this.Anim.Index, 0, 0, animCursor)
				_FFILocalFuncs[222](control.Outline, this.Anim.Index, 0, 0, animCursor)
			end

			if this.AnimTimeOut < this.AnimTimer and animCursor > 0.95 then
				this.Anim = nil
			end
		end
	}
end

OutlineShader = _EngineFuncs[292]([[
	float4 R = 0;
	float height = FETCH_B(tx0, TexCoord);
	//R.rgb =  height * float3(1, 0, 0) * 0.1 * saturate(FBX_vector0);
	R.r = height * 0.05 * saturate(FBX_vector0);
	R += FBX_vector1;
	RETURN(R);
]])

function DBInfos_Create3DControl(side, data)
	if not data or not data.PlainFbx or not data.OutlineFbx then
		return
	end

	data.Rotate = data.Rotate or Vector4()

	return {
		Init = false,
		Control = data.PlainFbx,
		Outline = data.OutlineFbx,
		AnimationsList = data.AnimationsList,
		Side = side,
		InitRotate = data.Rotate,
		Rotate = data.Rotate,
		LastRotate = data.Rotate,
		Offset = data.Offset or Vector4(),
		Offset2D = data.Offset2D or Offset,
		Scale = data.Scale or 1,
		Scale2D = data.Scale2D or Scale,
		Update = function (owner, this)
			if not this.Init then
				this.Init = true

				this:OutlineInit()

				for i, anim in ipairs(this.AnimationsList) do
					if anim.FriendlyName == "Neutral" then
						this.NeutralAnim = anim

						break
					end
				end

				this:PushAnimation("Neutral")
			end

			_CScript.S081711314575663194671414023498570(this.Outline)
			_CScript.S08710642542019202394632002349857039(this.Control)

			if this.CurrentAnimation then
				this.CurrentAnimation.Update(owner, this, this.CurrentAnimation)

				if this.CurrentAnimation.End then
					this.CurrentAnimation = this.NextAnimation
					this.NextAnimation = nil
				end
			end
		end,
		OutlineInit = function (this)
			_CScript.S081711314575663194671414023498570(this.Outline)
			_CScript.S08710642542019202394632002349857039(this.Control)

			if DBInfos_GetController() ~= 6 and DBInfos_GetController() ~= 61 then
				_CScript.S08620667089072943714790102349857039842514632527(this.Outline, -1, OutlineShader, HologramShaderRef)
			end

			this.OutlineObjects = {}

			for i = 0, _CScript.S08081604352425379654006602349857039842514(this.Outline) - 1 do
				local objectName = _EngineFuncs[271](this.Outline, i)
				this.OutlineObjects[objectName] = i

				_CScript.S09141530780898188106153502349857039842514632(this.Outline, i, 0, 0, MaskTextures.White)
			end
		end,
		OutlineObject = function (this, objectName, mask)
			local maskTexture = MaskTextures[mask or "White"]

			if this.OutlineObjects[objectName] then
				_CScript.S09141530780898188106153502349857039842514632(this.Outline, this.OutlineObjects[objectName], 0, 0, maskTexture)
				_FFILocalFuncs[103](this.Outline, this.OutlineObjects[objectName], false)
				_FFILocalFuncs[103](this.Control, this.OutlineObjects[objectName], true)
			end
		end,
		PushAnimation = function (this, animname)
			local anim = nil

			if animname ~= nil then
				anim = DBInfos_3DControlCreateAnimation(this, animname)
			end

			if this.CurrentAnimation then
				this.CurrentAnimation.Close = true
				this.NextAnimation = anim
			else
				this.CurrentAnimation = anim
			end
		end,
		PushAnimationSequence = function (this, sequence)
			anim = DBInfos_3DControlCreateAnimationSequence(this, sequence)

			if this.CurrentAnimation then
				this.CurrentAnimation.Close = true
				this.NextAnimation = anim
			else
				this.CurrentAnimation = anim
			end
		end,
		TransformMatrix = function (this, mat, mulPos, scaleMat, offset)
			local m = mat * scaleMat
			m.T = m.T + offset.x * m.I * mulPos
			m.T = m.T + offset.y * m.J * mulPos
			m.T = m.T + offset.z * m.K * mulPos
			this.LastRotate = _FFILocalFuncs[163](this.LastRotate, this.Rotate, 0.05)

			_FFILocalFuncs[153](m, "I", this.LastRotate.x * math.pi)
			_FFILocalFuncs[153](m, "J", this.LastRotate.y * math.pi)
			_FFILocalFuncs[153](m, "K", this.LastRotate.z * math.pi)

			return m
		end,
		Display = function (this, mat)
			if DBInfos_GetController() == 6 then
				if DBInfos_Layout.BottomSpace.SubContents then
					local m = this:TransformMatrix(Matrix() * 1, 1, 1, this.Offset)
					DBInfos_Layout.BottomSpace.SubContents[1].EffectMatrix = m
					DBInfos_Layout.BottomSpace.SubContents[2].EffectMatrix = m
				end

				return
			end

			if DBInfos_GetController() == 61 then
				layout = this.Side == "Left" and DBInfos_Layout.LeftSpace or DBInfos_Layout.RightSpace

				if layout.SubContents then
					local m = this:TransformMatrix(Matrix() * 1, 1, this.Scale, this.Offset)
					layout.SubContents[1].EffectMatrix = m
					layout.SubContents[2].EffectMatrix = m
				end

				return
			end

			if _EngineFuncs[352](LUA_DialogBox, 1) then
				return
			end

			local m = this:TransformMatrix(mat, 1, 1, this.Offset)

			_EngineFuncs[286](this.Control, m * this.Scale)

			local color = Vector4(0.1, 0.5, 1, 1) * 0.5

			AddFBXToScene_Hologram(this.Control, color, 1, nil, 0, 0)
			_EngineFuncs[286](this.Outline, m * this.Scale)

			local opacity = 1

			if this.CurrentAnimation then
				opacity = this.CurrentAnimation.Timer
			end

			local addColor = Vector4(0.001, 0, 0, 0.8) * opacity

			_CScript.S0863045077501208287361270234985703984251(this.Outline, 0, Vector4(opacity))
			_CScript.S0863045077501208287361270234985703984251(this.Outline, 1, addColor)
			AddFBXToScene_Hologram(this.Outline, Vector4(0, 0, 0, 0.5), 0.5, nil, 0, 0)
		end
	}
end

function DrawControllers(mat)
	if DBInfos_GetController() == 6 then
		return
	end

	if DBInfos_GetController() == 61 then
		return
	end

	if not DBInfos_TabItemControls_Enable then
		return
	end

	if not _EngineFuncs[352](LUA_DialogBox, 1) then
		return
	end

	local this = DBInfos_TabItemControls
	local CameraMat = Matrix()
	CameraMat.T = CameraMat.T + CameraMat.K * 5000 * 8

	_EngineFuncs[322](CameraMat)
	_CScript.S01360732760123114066574602349()
	_FFILocalFuncs[193](2, 10, 100000)
	_CScript.S0125110427719419049688350234985703984251(true)
	_CScript.S0206177247218623581130830234985703984251463252784()
	_FFILocalFuncs[178]()
	_FFILocalFuncs[173](false, false)

	local controls = {
		this.Right,
		this.Left
	}

	for _, control in ipairs(controls) do
		if control then
			local m = Matrix() * 45
			m = control:TransformMatrix(m, 40, control.Scale2D or 1, control.Offset2D or control.Offset)
			local time = _CScript.S09231836102136961342571202349857039() * 0.001

			_EngineFuncs[286](control.Control, m * 10)
			_CScript.S08431272407465994956286902349857039842(control.Control)
			_CScript.S0846143143819496137321380234985703984251463252784(control.Control)
			_CScript.S089301670716120038480552023498570398(0, Vector4(1.5, time, 0.1, 1.5))
			_CScript.S089301670716120038480552023498570398(1, Vector4(0.1, 0.1, 1) * 0.9)
			_CScript.S089301670716120038480552023498570398(3, CameraMat.T)
			_CScript.S089301670716120038480552023498570398(2, CameraMat.K)
			_CScript.S089301670716120038480552023498570398(4, Vector4(0))
			_FFILocalFuncs[95](control.Control, HologramShaderRef)

			local opacity = 1

			if control.CurrentAnimation then
				opacity = control.CurrentAnimation.Timer
			end

			_EngineFuncs[286](control.Outline, m * 10)
			_CScript.S08431272407465994956286902349857039842(control.Outline)
			_CScript.S0846143143819496137321380234985703984251463252784(control.Outline)

			local addColor = Vector4(1, 1, 1, 1) * 0.02 * opacity

			_CScript.S0863045077501208287361270234985703984251(control.Outline, 1, addColor)
			_CScript.S0863045077501208287361270234985703984251(control.Outline, 0, Vector4(opacity))
			_FFILocalFuncs[95](control.Outline, OutlineShader)
		end
	end

	_EngineFuncs[317]()
	_EngineFuncs[322]()
	_FFILocalFuncs[195]()
	_CScript.S02071769971596940578820602349857039842514()
end

DBInfos_TabItemControls_Enable = not IsMode2D
DBInfos_ControllerVisuals = dofile(".\\LUA\\AI\\AI_CONTROLLERTUTO_VISUALS.LUA")

if DBInfos_TabItemControls_Enable then
	DBInfos_Controls_Common = {
		Move = {
			Text = "CTRL_Move",
			Id = "Move",
			Normal = {
				LeftSequence = {
					{
						BlendNeutral = false,
						Anim = "JoystickNorth",
						TimeOut = 400,
						Rotate = "LStick"
					},
					{
						BlendNeutral = false,
						Anim = "JoystickSouth",
						TimeOut = 400,
						Rotate = "LStick"
					}
				}
			},
			Invert = {
				RightSequence = {
					{
						BlendNeutral = false,
						Anim = "JoystickNorth",
						TimeOut = 400,
						Rotate = "RStick"
					},
					{
						BlendNeutral = false,
						Anim = "JoystickSouth",
						TimeOut = 400,
						Rotate = "RStick"
					}
				}
			}
		},
		Strafe = {
			Text = "CTRL_Strafe",
			Id = "Strafe",
			Normal = {
				LeftSequence = {
					{
						BlendNeutral = false,
						Anim = "JoystickWest",
						TimeOut = 400,
						Rotate = "LStick"
					},
					{
						BlendNeutral = false,
						Anim = "JoystickEast",
						TimeOut = 400,
						Rotate = "LStick"
					}
				}
			},
			Invert = {
				RightSequence = {
					{
						BlendNeutral = false,
						Anim = "JoystickWest",
						TimeOut = 400,
						Rotate = "RStick"
					},
					{
						BlendNeutral = false,
						Anim = "JoystickEast",
						TimeOut = 400,
						Rotate = "RStick"
					}
				}
			}
		},
		Rotate = {
			Text = "CTRL_Rotate",
			Id = "Rotate",
			Normal = {
				RightSequence = {
					{
						BlendNeutral = false,
						Anim = "JoystickWest",
						TimeOut = 400,
						Rotate = "RStick"
					},
					{
						BlendNeutral = false,
						Anim = "JoystickEast",
						TimeOut = 400,
						Rotate = "RStick"
					}
				}
			},
			Invert = {
				LeftSequence = {
					{
						BlendNeutral = false,
						Anim = "JoystickWest",
						TimeOut = 400,
						Rotate = "LStick"
					},
					{
						BlendNeutral = false,
						Anim = "JoystickEast",
						TimeOut = 400,
						Rotate = "LStick"
					}
				}
			}
		},
		Elevation = {
			Text = "CTRL_Elevation",
			Id = "Elevate",
			Normal = {
				RightSequence = {
					{
						BlendNeutral = false,
						Anim = "JoystickNorth",
						TimeOut = 400,
						Rotate = "RStick"
					},
					{
						BlendNeutral = false,
						Anim = "JoystickSouth",
						TimeOut = 400,
						Rotate = "RStick"
					}
				}
			},
			Invert = {
				LeftSequence = {
					{
						BlendNeutral = false,
						Anim = "JoystickNorth",
						TimeOut = 400,
						Rotate = "LStick"
					},
					{
						BlendNeutral = false,
						Anim = "JoystickSouth",
						TimeOut = 400,
						Rotate = "LStick"
					}
				}
			}
		},
		Punch = {
			LeftRotate = "LTrigger",
			Id = "Punch",
			Text = "CTRL_Shoot",
			RightAnim = "Trigger",
			LeftAnim = "Trigger",
			RightRotate = "RTrigger"
		},
		Grab = {
			LeftRotate = "LGrab",
			Id = "Grab",
			Text = "CTRL_Grab",
			RightAnim = "Grip",
			LeftAnim = "Grip",
			RightRotate = "RGrab"
		}
	}
	DBInfos_Controllers = {
		OculusTouch = {
			Left = {
				Scale = 0.25,
				Offset = Vector4(-4.6, 0, 2),
				Rotate = Vector4(-0.32, -0.05, 1.04)
			},
			Right = {
				Scale = 0.25,
				Offset = Vector4(4.5, 0, 2),
				Rotate = Vector4(-0.33, 0.03, 0.93)
			},
			Controls = {
				DBInfos_Controls_Common.Move,
				DBInfos_Controls_Common.Strafe,
				DBInfos_Controls_Common.Rotate,
				DBInfos_Controls_Common.Elevation,
				{
					Text = "CTRL_Boost",
					Id = "Thrusters",
					Normal = {
						LeftRotate = "LButton",
						LeftSequence = {
							{
								BlendNeutral = false,
								Anim = "JoystickNorth",
								TimeOut = 400,
								Rotate = "LStick"
							},
							{
								BlendNeutral = false,
								Anim = "JoystickNorthDown",
								TimeOut = 600,
								Rotate = "LStick"
							},
							{
								TimeOut = 200,
								Anim = "Neutral",
								Rotate = "LButton"
							},
							{
								TimeOut = 1000,
								Anim = "ButtonXPress",
								Rotate = "LButton"
							},
							{
								TimeOut = 200,
								Anim = "Neutral",
								Rotate = "LButton"
							},
							{
								TimeOut = 1000,
								Anim = "ButtonYPress",
								Rotate = "LButton"
							},
							{
								TimeOut = 200,
								Anim = "Neutral",
								Rotate = "LStick"
							}
						},
						RightSequence = {
							{
								TimeOut = 1000,
								Anim = "ButtonAPress",
								Rotate = "RButton"
							},
							{
								TimeOut = 200,
								Anim = "Neutral",
								Rotate = "RButton"
							},
							{
								TimeOut = 1000,
								Anim = "ButtonBPress",
								Rotate = "RButton"
							},
							{
								TimeOut = 200,
								Anim = "Neutral",
								Rotate = "RButton"
							}
						}
					},
					Invert = {
						RightRotate = "RButton",
						RightSequence = {
							{
								BlendNeutral = false,
								Anim = "JoystickNorth",
								TimeOut = 400,
								Rotate = "RStick"
							},
							{
								BlendNeutral = false,
								Anim = "JoystickNorthDown",
								TimeOut = 600,
								Rotate = "RStick"
							},
							{
								TimeOut = 200,
								Anim = "Neutral",
								Rotate = "RButton"
							},
							{
								TimeOut = 1000,
								Anim = "ButtonAPress",
								Rotate = "RButton"
							},
							{
								TimeOut = 200,
								Anim = "Neutral",
								Rotate = "RButton"
							},
							{
								TimeOut = 1000,
								Anim = "ButtonBPress",
								Rotate = "RButton"
							},
							{
								TimeOut = 200,
								Anim = "Neutral",
								Rotate = "RStick"
							}
						},
						LeftSequence = {
							{
								TimeOut = 1000,
								Anim = "ButtonXPress",
								Rotate = "LButton"
							},
							{
								TimeOut = 200,
								Anim = "Neutral",
								Rotate = "LButton"
							},
							{
								TimeOut = 1000,
								Anim = "ButtonYPress",
								Rotate = "LButton"
							},
							{
								TimeOut = 200,
								Anim = "Neutral",
								Rotate = "LButton"
							}
						}
					}
				},
				DBInfos_Controls_Common.Grab,
				DBInfos_Controls_Common.Punch,
				{
					Text = "CTRL_Menu",
					Id = "PauseMenu",
					LeftAnim = "ButtonMenu",
					LeftRotate = "LButton"
				},
				{
					Text = "CTRL_OculusButton",
					Id = "OculusHome",
					RightRotate = "RButton",
					RightAnim = "ButtonHome"
				}
			},
			Rotations = {
				LNeutral = Vector4(-0.32, -0.05, 1.04),
				LStick = Vector4(-0.37, 0, 0.93),
				LButton = Vector4(-0.22, 0.14, 1.04),
				LGrab = Vector4(-0.4, -0.01, 0.89),
				LTrigger = Vector4(-0.53, 0, 0.37),
				RNeutral = Vector4(-0.32, -0.05, 1.04),
				RStick = Vector4(-0.43, -0.03, 1.09),
				RButton = Vector4(-0.31, -0.08, 1.1),
				RGrab = Vector4(-0.44, 0.02, 1.14),
				RTrigger = Vector4(-0.53, 0, 1.6)
			}
		},
		HtcVive = {
			Left = {
				Scale = 0.2,
				Offset = Vector4(-4.5, 0, 2),
				Rotate = Vector4(-0.1, -0.1, 0)
			},
			Right = {
				Scale = 0.2,
				Offset = Vector4(4.5, 0, 2),
				Rotate = Vector4(-0.1, 0.08, -0.03)
			},
			Controls = {
				DBInfos_Controls_Common.Move,
				DBInfos_Controls_Common.Strafe,
				DBInfos_Controls_Common.Rotate,
				DBInfos_Controls_Common.Elevation,
				{
					Text = "CTRL_Boost",
					Id = "StickBoost",
					Normal = {
						LeftAnim = "JoystickClick",
						LeftRotate = "LStick"
					},
					Invert = {
						RightRotate = "RStick",
						RightAnim = "JoystickClick"
					}
				},
				DBInfos_Controls_Common.Grab,
				DBInfos_Controls_Common.Punch,
				{
					LeftRotate = "LButton",
					Id = "PauseMenu",
					Text = "CTRL_Menu",
					RightAnim = "ButtonMenu",
					LeftAnim = "ButtonMenu",
					RightRotate = "RButton"
				},
				{
					LeftRotate = "LButton",
					Id = "HtcHome",
					Text = "CTRL_SystemMenu",
					RightAnim = "ButtonSystem",
					LeftAnim = "ButtonSystem",
					RightRotate = "RButton"
				}
			},
			Rotations = {
				LNeutral = Vector4(-0.1, -0.1, 0),
				LStick = Vector4(-0.1, -0.21, 0),
				LButton = Vector4(-0.1, 0.07, 0),
				LGrab = Vector4(-0.18, -0.82, -0.06),
				LTrigger = Vector4(-0.07, -0.33, -0.13),
				RNeutral = Vector4(-0.1, 0.08, -0.03),
				RStick = Vector4(-0.1, 0.08, -0.03),
				RButton = Vector4(-0.06, -0.07, -0.03),
				RGrab = Vector4(-0.09, 0.75, 0.06),
				RTrigger = Vector4(-0.08, 0.28, 0.11)
			},
			Masks = {
				JoystickSouth = "Down",
				JoystickClick = "Center",
				JoystickEast = "Right",
				JoystickWest = "Left",
				JoystickNorth = "Up"
			}
		},
		MicrosoftMixedAR = {
			Left = {
				Scale = 0.2,
				Offset = Vector4(-4.5, -0.5, 2),
				Rotate = Vector4(-0.26, -0.01, 0.01)
			},
			Right = {
				Scale = 0.2,
				Offset = Vector4(4.5, -0.5, 2),
				Rotate = Vector4(-0.26, -0.01, 0.01)
			},
			Controls = {
				DBInfos_Controls_Common.Move,
				DBInfos_Controls_Common.Strafe,
				DBInfos_Controls_Common.Rotate,
				DBInfos_Controls_Common.Elevation,
				{
					Text = "CTRL_Boost",
					Id = "StickBoost",
					Normal = {
						LeftAnim = "JoystickClick",
						LeftRotate = "LStick"
					},
					Invert = {
						RightRotate = "RStick",
						RightAnim = "JoystickClick"
					}
				},
				DBInfos_Controls_Common.Grab,
				DBInfos_Controls_Common.Punch,
				{
					LeftRotate = "LButton",
					Id = "PauseMenu",
					Text = "CTRL_Menu",
					RightAnim = "ButtonMenu",
					LeftAnim = "ButtonMenu",
					RightRotate = "RButton"
				},
				{
					LeftRotate = "LButton",
					Id = "HtcHome",
					Text = "CTRL_SystemMenu",
					RightAnim = "ButtonSystem",
					LeftAnim = "ButtonSystem",
					RightRotate = "RButton"
				}
			},
			Rotations = {
				LNeutral = Vector4(-0.05, -0.01, 0.01),
				LStick = Vector4(-0.05, -0.01, 0.01),
				LButton = Vector4(-0.16, -0.01, 0.01),
				LGrab = Vector4(-0.26, -0.17, -0.12),
				LTrigger = Vector4(-0.4, -0.31, -0.32),
				RNeutral = Vector4(-0.05, -0.01, 0.01),
				RStick = Vector4(-0.05, -0.01, 0.01),
				RButton = Vector4(-0.16, -0.01, 0.01),
				RGrab = Vector4(-0.26, 0.15, 0.04),
				RTrigger = Vector4(-0.26, 0.27, 0.17)
			},
			Masks = {
				JoystickSouth = "Down",
				JoystickClick = "Center",
				JoystickEast = "Right",
				JoystickWest = "Left",
				JoystickNorth = "Up"
			}
		},
		PSPad = {
			IgnoreLeft = true,
			Right = {
				Scale = 0.05,
				Scale2D = 0.15,
				Rotate = Vector4(-0.2, 0, 0),
				Offset = Vector4(0, -7, 0),
				Offset2D = Vector4(-40, -5, 2)
			},
			Controls = {
				{
					Text = "CTRL_Move",
					Id = "Move",
					RightRotate = "LStick",
					RightSequence = {
						{
							BlendNeutral = false,
							Anim = "LstickUp",
							TimeOut = 400,
							Rotate = "LStick"
						},
						{
							BlendNeutral = false,
							Anim = "LstickDown",
							TimeOut = 400,
							Rotate = "LStick"
						}
					}
				},
				{
					Text = "CTRL_Strafe",
					Id = "Strafe",
					RightRotate = "LStick",
					RightSequence = {
						{
							BlendNeutral = false,
							Anim = "LstickRight",
							TimeOut = 400,
							Rotate = "LStick"
						},
						{
							BlendNeutral = false,
							Anim = "LstickLeft",
							TimeOut = 400,
							Rotate = "LStick"
						}
					}
				},
				{
					Text = "CTRL_Rotate",
					Id = "Rotate",
					RightRotate = "RStick",
					RightSequence = {
						{
							BlendNeutral = false,
							Anim = "RstickRight",
							TimeOut = 400,
							Rotate = "RStick"
						},
						{
							BlendNeutral = false,
							Anim = "RstickLeft",
							TimeOut = 400,
							Rotate = "RStick"
						}
					}
				},
				{
					Text = "CTRL_Elevation",
					Id = "Elevate",
					RightRotate = "RStick",
					RightSequence = {
						{
							BlendNeutral = false,
							Anim = "RstickUp",
							TimeOut = 400,
							Rotate = "RStick"
						},
						{
							BlendNeutral = false,
							Anim = "RstickDown",
							TimeOut = 400,
							Rotate = "RStick"
						}
					}
				},
				{
					Text = "CTRL_Boost",
					Id = "StickBoost",
					RightRotate = "LStick",
					RightSequence = {
						{
							BlendNeutral = false,
							Anim = "Neutral",
							TimeOut = 50,
							Rotate = "LStick"
						},
						{
							BlendNeutral = false,
							Anim = "LstickClick",
							TimeOut = 400,
							Rotate = "LStick"
						},
						{
							BlendNeutral = false,
							Anim = "Neutral",
							TimeOut = 50,
							Rotate = "LStick"
						},
						{
							BlendNeutral = false,
							Anim = "ButtonX",
							TimeOut = 400,
							Rotate = "LStick"
						}
					}
				},
				{
					Text = "CTRL_Grab",
					Id = "Grab",
					RightRotate = "RearTrigger",
					RightSequence = {
						{
							BlendNeutral = true,
							Anim = "ButtonR2",
							TimeOut = 400,
							Rotate = "RearTrigger"
						},
						{
							BlendNeutral = true,
							Anim = "ButtonL2",
							TimeOut = 400,
							Rotate = "RearTrigger"
						}
					}
				},
				{
					Text = "CTRL_Shoot",
					Id = "Punch",
					RightRotate = "RearTrigger",
					RightSequence = {
						{
							BlendNeutral = true,
							Anim = "ButtonR2",
							TimeOut = 400,
							Rotate = "RearTrigger"
						},
						{
							BlendNeutral = true,
							Anim = "ButtonL2",
							TimeOut = 400,
							Rotate = "RearTrigger"
						}
					}
				},
				{
					Text = "TUTO_DROPWEAPON",
					Id = "DropWeapon",
					RightRotate = "RearTrigger",
					RightSequence = {
						{
							BlendNeutral = true,
							Anim = "ButtonR1",
							TimeOut = 400,
							Rotate = "RearTrigger"
						},
						{
							BlendNeutral = true,
							Anim = "ButtonL1",
							TimeOut = 400,
							Rotate = "RearTrigger"
						}
					}
				},
				{
					Text = "TUTO_SWAP_SIDE",
					Id = "SwapSide",
					RightRotate = "RStick",
					RightSequence = {
						{
							BlendNeutral = false,
							Anim = "Neutral",
							TimeOut = 50,
							Rotate = "RStick"
						},
						{
							BlendNeutral = false,
							Anim = "RstickClick",
							TimeOut = 400,
							Rotate = "RStick"
						}
					}
				},
				{
					Text = "CTRL_UseEquipment",
					Id = "UseEquipment",
					RightRotate = "RearTrigger",
					RightSequence = {
						{
							BlendNeutral = true,
							Anim = "ButtonR1",
							TimeOut = 400,
							Rotate = "RearTrigger"
						},
						{
							BlendNeutral = true,
							Anim = "ButtonL1",
							TimeOut = 400,
							Rotate = "RearTrigger"
						}
					}
				},
				{
					Text = "TUTO_OPENWATCH",
					Id = "OpenWatch",
					RightRotate = "Neutral",
					RightAnim = "Touchpad"
				},
				{
					Text = "CTRL_Menu",
					Id = "PauseMenu",
					RightRotate = "RButton",
					RightAnim = "ButtonOptions"
				}
			},
			Rotations = {
				Neutral = Vector4(-0.2, 0, 0),
				LStick = Vector4(-0.32, 0.12, 0.21),
				RStick = Vector4(-0.32, -0.12, -0.21),
				RearTrigger = Vector4(-0.48, 0, 0.8),
				RButton = Vector4(-0.2, 0, 0)
			},
			Masks = {
				JoystickSouth = "Down",
				JoystickClick = "Center",
				JoystickEast = "Right",
				JoystickWest = "Left",
				JoystickNorth = "Up"
			}
		},
		PSMove = {
			Left = {
				Scale = 0.7,
				Scale2D = 0.14,
				Offset = Vector4(-8, 0, 2),
				Offset2D = Vector4(-40, 0, 2),
				Rotate = Vector4(1.4, -0.1, 0.1)
			},
			Right = {
				Scale = 0.7,
				Scale2D = 0.14,
				Offset = Vector4(8, 0, 0),
				Offset2D = Vector4(40, 0, 2),
				Rotate = Vector4(1.4, 0.1, -0.1)
			},
			Controls = {
				{
					Text = "CTRL_Move",
					Id = "Move",
					Normal = {
						RightRotate = "RStick",
						LeftSequence = {
							{
								BlendNeutral = false,
								Anim = "ButtonSquare",
								TimeOut = 400,
								Rotate = "LStick"
							},
							{
								BlendNeutral = false,
								Anim = "ButtonCross",
								TimeOut = 400,
								Rotate = "LStick"
							}
						}
					},
					Invert = {
						LeftRotate = "LStick",
						RightSequence = {
							{
								BlendNeutral = false,
								Anim = "ButtonSquare",
								TimeOut = 400,
								Rotate = "RStick"
							},
							{
								BlendNeutral = false,
								Anim = "ButtonCross",
								TimeOut = 400,
								Rotate = "RStick"
							}
						}
					}
				},
				{
					Text = "CTRL_Strafe",
					Id = "Strafe",
					Normal = {
						LeftRotate = "LStick",
						RightSequence = {
							{
								BlendNeutral = false,
								Anim = "ButtonCross",
								TimeOut = 400,
								Rotate = "RStick"
							},
							{
								BlendNeutral = false,
								Anim = "ButtonCircle",
								TimeOut = 400,
								Rotate = "RStick"
							}
						}
					},
					Invert = {
						RightRotate = "RStick",
						LeftSequence = {
							{
								BlendNeutral = false,
								Anim = "ButtonCross",
								TimeOut = 400,
								Rotate = "LStick"
							},
							{
								BlendNeutral = false,
								Anim = "ButtonCircle",
								TimeOut = 400,
								Rotate = "LStick"
							}
						}
					}
				},
				{
					Text = "CTRL_Rotate",
					Id = "Rotate",
					Normal = {
						LeftRotate = "LStick",
						RightSequence = {
							{
								BlendNeutral = false,
								Anim = "ButtonSquare",
								TimeOut = 400,
								Rotate = "RStick"
							},
							{
								BlendNeutral = false,
								Anim = "ButtonTriangle",
								TimeOut = 400,
								Rotate = "RStick"
							}
						}
					},
					Invert = {
						RightRotate = "RStick",
						LeftSequence = {
							{
								BlendNeutral = false,
								Anim = "ButtonSquare",
								TimeOut = 400,
								Rotate = "LStick"
							},
							{
								BlendNeutral = false,
								Anim = "ButtonTriangle",
								TimeOut = 400,
								Rotate = "LStick"
							}
						}
					}
				},
				{
					Text = "CTRL_Elevation",
					Id = "Elevate",
					Normal = {
						RightRotate = "RStick",
						LeftSequence = {
							{
								BlendNeutral = false,
								Anim = "ButtonTriangle",
								TimeOut = 400,
								Rotate = "LStick"
							},
							{
								BlendNeutral = false,
								Anim = "ButtonCircle",
								TimeOut = 400,
								Rotate = "LStick"
							}
						}
					},
					Invert = {
						LeftRotate = "LStick",
						RightSequence = {
							{
								BlendNeutral = false,
								Anim = "ButtonTriangle",
								TimeOut = 400,
								Rotate = "RStick"
							},
							{
								BlendNeutral = false,
								Anim = "ButtonCircle",
								TimeOut = 400,
								Rotate = "RStick"
							}
						}
					}
				},
				{
					Text = "CTRL_Boost",
					Id = "StickBoost",
					Normal = {
						RightRotate = "RStick",
						LeftSequence = {
							{
								BlendNeutral = false,
								Anim = "Neutral",
								TimeOut = 100,
								Rotate = "LStick"
							},
							{
								BlendNeutral = true,
								Anim = "ButtonSquare",
								TimeOut = 100,
								Rotate = "LStick"
							},
							{
								BlendNeutral = false,
								Anim = "Neutral",
								TimeOut = 100,
								Rotate = "LStick"
							},
							{
								BlendNeutral = false,
								Anim = "ButtonSquare",
								TimeOut = 400,
								Rotate = "LStick"
							}
						}
					},
					Invert = {
						LeftRotate = "LStick",
						RightSequence = {
							{
								BlendNeutral = false,
								Anim = "Neutral",
								TimeOut = 100,
								Rotate = "RStick"
							},
							{
								BlendNeutral = true,
								Anim = "ButtonSquare",
								TimeOut = 100,
								Rotate = "RStick"
							},
							{
								BlendNeutral = false,
								Anim = "Neutral",
								TimeOut = 100,
								Rotate = "RStick"
							},
							{
								BlendNeutral = false,
								Anim = "ButtonSquare",
								TimeOut = 400,
								Rotate = "RStick"
							}
						}
					}
				},
				{
					Text = "CTRL_Grab",
					Id = "Grab",
					LeftSequence = {
						{
							BlendNeutral = false,
							Anim = "ButtonMove",
							TimeOut = 400,
							Rotate = "LStick"
						},
						{
							BlendNeutral = false,
							Anim = "Neutral",
							TimeOut = 100,
							Rotate = "LStick"
						}
					},
					RightSequence = {
						{
							BlendNeutral = false,
							Anim = "ButtonMove",
							TimeOut = 400,
							Rotate = "RStick"
						},
						{
							BlendNeutral = false,
							Anim = "Neutral",
							TimeOut = 100,
							Rotate = "RStick"
						}
					}
				},
				DBInfos_Controls_Common.Punch,
				{
					LeftRotate = "LStart",
					Id = "PauseMenu",
					Text = "CTRL_Menu",
					RightAnim = "ButtonStart",
					LeftAnim = "ButtonStart",
					RightRotate = "RStart"
				},
				{
					LeftRotate = "LStick",
					Id = "HtcHome",
					Text = "CTRL_SystemMenu",
					RightAnim = "ButtonPlaystation",
					LeftAnim = "ButtonPlaystation",
					RightRotate = "RStick"
				}
			},
			Rotations = {
				Neutral = Vector4(0, 0, 0),
				LStick = Vector4(1.4, -0.1, 0.1),
				RStick = Vector4(1.4, 0.1, -0.1),
				LTrigger = Vector4(1.4, -0.1, -0.4),
				RTrigger = Vector4(1.4, 0.1, 0.4),
				LStart = Vector4(1.4, -0.1, -0.2),
				RStart = Vector4(1.4, 0.1, -0.4),
				LSelect = Vector4(1.4, -0.1, 0.3),
				RSelect = Vector4(1.4, 0.1, 0.2)
			}
		},
		Invalid = {
			IgnoreRight = true,
			IgnoreLeft = true
		}
	}
	DBInfos_TabItemControls = {
		PreloadPlain = function (fbxname)
			return MEDIA_Preload(fbxname .. "[INFOS]UNIC")
		end,
		PreloadOutline = function (fbxname)
			return MEDIA_Preload(fbxname .. "[INFOSOUTLINED]UNIC")
		end,
		Preload = function (this)
			local _, ctrlname = DBInfos_GetController()
			local controllers = {}

			if _CScript.S0012161490807920329185850234985703984251463("build") then
				for name, ctrl in pairs(DBInfos_ControllerVisuals) do
					controllers[name] = ctrl
				end
			elseif ctrlname == "OculusTouch" then
				controllers.OculusTouch = DBInfos_ControllerVisuals.OculusTouch
			elseif ctrlname == "HtcVive" then
				controllers.HtcVive = DBInfos_ControllerVisuals.HtcVive
			elseif ctrlname == "MicrosoftMixedAR" then
				controllers.MicrosoftMixedAR = DBInfos_ControllerVisuals.MicrosoftMixedAR
			elseif ctrlname == "PSPad" or ctrlname == "PSMove" then
				controllers.PSPad = DBInfos_ControllerVisuals.PSPad
				controllers.PSMove = DBInfos_ControllerVisuals.PSMove
			end

			for name, ctrl in pairs(controllers) do
				infos = DBInfos_Controllers[name]

				if infos then
					if not infos.IgnoreLeft and ctrl.Left and ctrl.Left.FBX then
						infos.Left = infos.Left or {}
						infos.Left.PlainFbx = this.PreloadPlain(ctrl.Left.FBX)
						infos.Left.OutlineFbx = this.PreloadOutline(ctrl.Left.FBX)
						infos.Left.AnimationsList = ctrl.Left.AnimationsList
					end

					if not infos.IgnoreRight and ctrl.Right and ctrl.Right.FBX then
						infos.Right = infos.Right or {}
						infos.Right.PlainFbx = this.PreloadPlain(ctrl.Right.FBX)
						infos.Right.OutlineFbx = this.PreloadOutline(ctrl.Right.FBX)
						infos.Right.AnimationsList = ctrl.Right.AnimationsList
					end
				end
			end
		end,
		InitParams = function (this)
			local _, name = DBInfos_GetController()
			this.Id = name
			DBInfos_CurrentController = DBInfos_Controllers[name] or DBInfos_Controllers.Invalid
			this.DBInfos_Controls = DBInfos_CurrentController.Controls
			this.DBInfos_Rotation = DBInfos_CurrentController.Rotations
			this.DBInfos_Masks = DBInfos_CurrentController.Masks or {}
			this.Left = DBInfos_Create3DControl("Left", DBInfos_CurrentController.Left)
			this.Right = DBInfos_Create3DControl("Right", DBInfos_CurrentController.Right)
			this.DoFirstSetControl = true
		end,
		GetContent = function (this)
			local sc = {}

			if this.DBInfos_Controls then
				for index, ctrl in ipairs(this.DBInfos_Controls) do
					local line = {
						Class = "TypeGroup",
						HoverFXAmplitude = 0.5,
						CannotBeSelectedId = true,
						Id = ctrl.Id,
						Callback = {
							FunctionName = "DBInfos_OnControlLine",
							Param = index
						},
						SubContents = {
							{
								Size = 0.7,
								Class = "TypeText",
								Text = LOC(ctrl.Text)
							}
						}
					}

					table.insert(sc, line)
				end
			end

			this.Lines = sc
			this.ScrollView = {
				RoundBorderRadius = 10,
				Height = 420,
				VOffset = 0,
				Class = "TypeScrollView",
				Width = 620,
				CannotBeSelectedId = true,
				ExtendBorder = Vector4(10, 40, 0, 0) * 1,
				Color = Vector4(0, 0, 0, 0.9),
				Callback = {
					FunctionName = "DBInfos_OnScrollControls"
				},
				SubContents = {
					{
						RoundBorderRadius = 10,
						Width = 580,
						Class = "TypeGroup_V",
						SubContents = sc
					}
				}
			}
			this.Layout = {
				RoundBorderRadius = 10,
				Class = "TypeGroup_H",
				ExtendBorder = Vector4(20, 20, 0, 0) * 2,
				HeaderLayout = BuildTabHeader("TabHeaderControls", LOC("MENUSPEC_CONTROLS")),
				SubContents = {
					this.ScrollView
				}
			}

			return this.Layout
		end,
		UpdateContent = function (this)
			for i, line in ipairs(this.Lines) do
				line.SubContents[1].Color = i == this.CurrentControl and Vector4(0, 1, 0, 1) * 0.8 or Vector4(1, 1, 1, 1) * 0.8
			end

			if this.Left then
				this.Left.Update(this, this.Left)
			end

			if this.Right then
				this.Right.Update(this, this.Right)
			end

			if this.DoFirstSetControl then
				this.DoFirstSetControl = nil

				if IsPadMode then
					this:SetControl(1)
				end
			end

			if this.Id == "PSPad" and DBInfos_Layout.BottomSpace.SubContents == nil and this.Right then
				DBInfos_Layout.BottomSpace.SubContents = {
					{
						Scale = 4,
						Class = "TypeMesh3D",
						Brightness = 0.1,
						FBX = this.Right.Control,
						LightDir = Vector4(0.5, -1, -1),
						Color = Vector4(0.8, 0.8, 1, 1)
					},
					{
						Scale = 4,
						Class = "TypeMesh3D",
						Brightness = 0.1,
						FBX = this.Right.Outline,
						LightDir = Vector4(0.5, -1, -1),
						Color = Vector4(0.8, 0, 0, 1)
					}
				}
			end

			if this.Id == "PSMove" and DBInfos_Layout.LeftSpace.SubContents == nil and this.Left then
				DBInfos_Layout.LeftSpace.SubContents = {
					{
						Scale = 4,
						Class = "TypeMesh3D",
						Brightness = 0.1,
						FBX = this.Left.Control,
						LightDir = Vector4(0.5, -1, -1),
						Color = Vector4(0.8, 0.8, 1, 1)
					},
					{
						Scale = 4,
						Class = "TypeMesh3D",
						Brightness = 0.1,
						FBX = this.Left.Outline,
						LightDir = Vector4(0.5, -1, -1),
						Color = Vector4(0.8, 0, 0, 1)
					}
				}
			end

			if this.Id == "PSMove" and DBInfos_Layout.RightSpace.SubContents == nil and this.Right then
				DBInfos_Layout.RightSpace.SubContents = {
					{
						Scale = 4,
						Class = "TypeMesh3D",
						Brightness = 0.1,
						FBX = this.Right.Control,
						LightDir = Vector4(0.5, -1, -1),
						Color = Vector4(0.8, 0.8, 1, 1)
					},
					{
						Scale = 4,
						Class = "TypeMesh3D",
						Brightness = 0.1,
						FBX = this.Right.Outline,
						LightDir = Vector4(0.5, -1, -1),
						Color = Vector4(0.8, 0, 0, 1)
					}
				}
			end

			local m = _EngineFuncs[357](LUA_DialogBox, "GetMatrix", DBInfos_Layout.Id)

			if m ~= nil then
				m = m * 100

				if this.Right then
					this.Right.Display(this.Right, m)
				end

				if this.Left then
					this.Left.Display(this.Left, m)
				end
			end
		end,
		SetControl = function (this, ctrl, scrollInfo)
			this.CurrentControl = ctrl

			if this.DBInfos_Controls == nil then
				return
			end

			info = this.DBInfos_Controls[ctrl]

			if info.Normal and info.Invert then
				local optionname = "InvertStick"

				if this.Id == "PSPad" or this.Id == "PSMove" then
					optionname = "InvertStickPSMove"
				end

				if _EngineFuncs[357](LUA_ManSave, "SAVE_Get", optionname) then
					info = info.Invert
				else
					info = info.Normal
				end
			end

			if this.Left then
				if info.LeftSequence then
					this.Left.PushAnimationSequence(this.Left, info.LeftSequence)
				else
					this.Left.PushAnimation(this.Left, info and info.LeftAnim or nil)
				end

				this.Left.Rotate = this.Left.InitRotate

				if info and info.LeftRotate and this.DBInfos_Rotation[info.LeftRotate] then
					this.Left.Rotate = this.DBInfos_Rotation[info.LeftRotate]
				end
			end

			if this.Right then
				if info.RightSequence then
					this.Right.PushAnimationSequence(this.Right, info.RightSequence)
				else
					this.Right.PushAnimation(this.Right, info and info.RightAnim or nil)
				end

				this.Right.Rotate = this.Right.InitRotate

				if info and info.RightRotate and this.DBInfos_Rotation[info.RightRotate] then
					this.Right.Rotate = this.DBInfos_Rotation[info.RightRotate]
				end
			end

			if scrollInfo ~= nil then
				local number = #this.DBInfos_Controls
				local height = scrollInfo.size + scrollInfo.inrange
				local heightperline = height / number
				local ymin = (ctrl - 1) * heightperline
				local ymax = ctrl * heightperline
				local offset = DBInfos_TabItemControls.ScrollView.VOffset * scrollInfo.inrange

				if ymax > offset + scrollInfo.size then
					offset = ymax - scrollInfo.size
					DBInfos_TabItemControls.ScrollView.VOffset = offset / scrollInfo.inrange
				elseif ymin < offset then
					offset = ymin
					DBInfos_TabItemControls.ScrollView.VOffset = offset / scrollInfo.inrange
				end
			end
		end
	}
	DBInfos_TabItems[#DBInfos_TabItems + 1] = DBInfos_TabItemControls
end

function DBInfos_OnScrollControls(p1, p2)
	if p2 == nil then
		return
	end

	local control = DBInfos_TabItemControls

	if IsPadMode then
		if p2.JustUp and control.CurrentControl > 1 then
			control:SetControl(control.CurrentControl - 1, p2.VScrollInfo)
		end

		if p2.JustDown and control.CurrentControl < #control.DBInfos_Controls then
			control:SetControl(control.CurrentControl + 1, p2.VScrollInfo)
		end
	end

	if p2.Y then
		DBInfos_TabItemControls.ScrollView.VOffset = p2.Y
	end

	if p2.DecalY then
		DBInfos_TabItemControls.ScrollView.VOffset = math.min(math.max(0, DBInfos_TabItemControls.ScrollView.VOffset + p2.DecalY), 1)
	end
end

function DBInfos_OnControlLine(ctrl)
	DBInfos_TabItemControls.SetControl(DBInfos_TabItemControls, ctrl)
end

DBInfos_TabItemCredit_Enable = true

if DBInfos_TabItemCredit_Enable then
	DBInfos_TabItemCredits = {
		IsVisible = function (this)
			if _CScript.S06941634690973393223984402349857() then
				return false
			end

			return true
		end,
		GetContent = function (this)
			this.ScrollView = {
				RoundBorderRadius = 10,
				Height = 420,
				VOffset = 0,
				Class = "TypeScrollView",
				Width = 720,
				CannotBeSelectedId = true,
				ExtendBorder = Vector4(10, 40, 0, 0) * 1,
				Color = Vector4(0, 0, 0, 0.9),
				Callback = {
					FunctionName = "DBInfos_OnScrollCredits"
				},
				SubContents = {
					{
						RoundBorderRadius = 10,
						Width = 680,
						Class = "TypeGroup_V",
						SubContentsCredit = true
					}
				}
			}
			this.Layout = {
				RoundBorderRadius = 10,
				Class = "TypeGroup_V",
				ExtendBorder = Vector4(20, 20, 0, 0) * 2,
				HeaderLayout = BuildTabHeader("TabHeaderCredits", LOC("MENUSPEC_CREDITS")),
				SubContents = {
					BuildSeparator(10, 20),
					this.ScrollView
				}
			}
			this.ScrollScale = 0.01
			this.LastScrollTime = _CScript.S09231836102136961342571202349857039()

			return this.Layout
		end
	}
	DBInfos_TabItems[#DBInfos_TabItems + 1] = DBInfos_TabItemCredits
end

function DBInfos_OnScrollCredits(p1, p2)
	if p2 then
		local this = DBInfos_TabItemCredits

		if p2.Y then
			DBInfos_TabItemCredits.ScrollView.VOffset = p2.Y
			this.ScrollScale = 0.01
		elseif p2.DecalY then
			if not p2.StaticInput then
				this.ScrollView.VOffset = math.min(math.max(0, this.ScrollView.VOffset + p2.DecalY), 1)
			else
				local delta = _CScript.S09231836102136961342571202349857039() - this.LastScrollTime

				if p2.Mouse then
					this.ScrollScale = 1
				elseif delta > 50 then
					this.ScrollScale = 0.01
				elseif math.abs(p2.DecalY) > 0.008 then
					this.ScrollScale = math.min(this.ScrollScale * 1.02, 1)
				else
					this.ScrollScale = 0.01
				end

				this.LastScrollTime = _CScript.S09231836102136961342571202349857039()
				this.ScrollView.VOffset = math.min(math.max(0, this.ScrollView.VOffset + p2.DecalY * this.ScrollScale), 1)
			end
		end
	end
end
