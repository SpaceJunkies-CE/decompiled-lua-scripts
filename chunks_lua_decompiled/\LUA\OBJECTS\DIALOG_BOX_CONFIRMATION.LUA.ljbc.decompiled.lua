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

function DBConfirmation_Update(db)
	if db.TimeOut then
		db.Time = db.Time + _CScript.S0920048163272665575829650234985703984()
		local bt = db.TimeOutRaisedOk and db.ButtonOk or db.ButtonCancel
		local pb = bt.SubContents[2]
		pb.Value = db.Time

		if db.TimeOut < db.Time then
			cb = bt.Callback

			_EngineFuncs[357](cb.LuaIndex, cb.FunctionName, cb.Param)

			db.TimeOut = nil
		end

		return db
	end
end

local function DBConfirmation_CreateButton(params, id, textId, cb, timeout)
	local subbutton = BuildButtonChevrons(id, LOC(textId), cb, params.CallbacksParam)
	local button = subbutton

	if params.TimeOut then
		button = {
			Class = "TypeGroup_V",
			Color = Vector4(0, 0, 0, 0),
			SubContents = {
				subbutton,
				{
					Class = "TypeProgressBar",
					Height = 25,
					Max = params.TimeOut,
					Visible = timeout or false
				}
			}
		}
	end

	button.Id = id
	button.PlaySoundOnHover = "Play_UI_Menu_Button"
	button.HoverFXAmplitude = 10
	button.Callback = {
		LuaIndex = params.LuaIndex,
		FunctionName = cb,
		Param = params.CallbacksParam
	}

	return button
end

function DBConfirmation_CreateLayout(params)
	local result = {
		Class = "TypeGroup_V",
		LockPlayer = true,
		Id = params.Id or "ConfirmationDialog",
		Color = Vector4(0, 0, 0, 0),
		Priority = params.priority or 20,
		ButtonOk = DBConfirmation_CreateButton(params, "ButtonYes", params.YesButtonText or "MENUSPEC_Yes", params.OnConfirm, params.TimeOut and params.TimeOutRaisedOk)
	}

	if params.OnCancel then
		result.ButtonCancel = DBConfirmation_CreateButton(params, "ButtonNo", params.NoButtonText or "MENUSPEC_No", params.OnCancel, params.TimeOut and not params.TimeOutRaisedOk)
		result.ButtonsLayout = {
			Class = "TypeGroup_H",
			Color = Vector4(0, 0, 0, 0),
			SubContents = {
				result.ButtonCancel,
				BuildSeparator(params.SeparatorBetweenButton or 20, 10),
				result.ButtonOk
			}
		}
		result.SelectedId = params.SelectedId or "ButtonNo"
		result.Callbacks = {
			LuaIndex = params.CallbacksParam.LuaIndex,
			OnRemoved = params.CallbacksParam.OnCancel
		}
	else
		result.ButtonsLayout = result.ButtonOk
		result.SelectedId = params.SelectedId or "ButtonYes"
	end

	if params.TimeOut then
		result.Update = "DBConfirmation_Update"
		result.TimeOut = params.TimeOut
		result.TimeOutRaisedOk = params.TimeOutRaisedOk
		result.Time = 0
	end

	local textCtrl = {
		Class = "TypeText",
		Text = params.MessageId and LOC(params.MessageId) or params.Message,
		Scale = params.MessageScale or 1,
		CharMargin = params.MessageCharMargin
	}
	local messageCtrl = textCtrl

	if params.Icon then
		messageCtrl = {
			Class = "TypeGroup_H",
			SubContents = {
				{
					Class = "TypeImage",
					Pow22 = true,
					Image = params.Icon,
					Scale = params.IconScale or 1
				},
				textCtrl
			}
		}
	end

	local sc = {}

	if params.Title then
		table.insert(sc, BuildLabelImageAndText(Media_BackTitle, params.Title, 1.5, {
			TextOffset = Vector4(0, 12, 0, 0)
		}))
	end

	table.insert(sc, {
		Class = "TypeGroup",
		Color = Vector4(0, 0, 0, 0),
		SubContents = {
			{
				Class = "TypeImage",
				Image = Media_BackText,
				Scale = params.ImageScale or 1,
				Color = params.ImageColor or Vector4(1, 1, 1, 1)
			},
			messageCtrl
		}
	})
	table.insert(sc, result.ButtonsLayout)

	result.Update = params.Update or result.Update
	result.MessageTextControl = textCtrl
	result.SubContents = sc

	return result
end

ShaderWorm = _EngineFuncs[292]([[
	float2 TC = (TexCoord-0.5) * 2.0;
	float Radius = length(TC);
	Radius = pow(1-clamp(abs(Radius-0.5) * 25 * vector5.x,0,1),1 - 0.95 * vector5.x);
	float2 Mx = normalize(TexCoord-0.5);
	float alph = atan2(Mx.x,Mx.y);
	RETURN(Radius * cos(-alph*2+vector5.y*0.04) * vector5.x * vector5.x);
]], DIALOG_HEADER)

function DBWait_Update(db)
	if db.ProgressBar or db.WaitIcon then
		db.Time = db.Time + _CScript.S0920048163272665575829650234985703984()

		if db.ProgressBar then
			db.ProgressBar.Value = db.Time / 10000
		end

		if db.WaitIcon then
			db.WaitIcon.ShaderArgs.Vec5.y = db.Time / 5
		end
	end

	return db
end

function DBWait_CreateLayout(params)
	local result = {
		Update = "DBWait_Update",
		LockPlayer = true,
		Class = "TypeGroup_V",
		Time = 0,
		IsWaitDialog = true,
		Id = params.Id or "WaitDialog",
		Color = Vector4(0, 0, 0, 0),
		Priority = params.priority or 21,
		ShowProgressBar = params.ShowProgressBar
	}

	if result.ShowProgressBar == nil then
		result.ShowProgressBar = true
	end

	local sc = {
		{
			Class = "TypeGroup",
			Color = Vector4(0, 0, 0, 0),
			SubContents = {
				{
					Class = "TypeImage",
					Image = Media_BackText,
					Scale = params.ImageScale or 1
				},
				{
					Class = "TypeText",
					Text = params.MessageId and LOC(params.MessageId) or params.Message,
					Scale = params.MessageScale or 1
				}
			}
		}
	}

	if result.ShowProgressBar then
		result.ProgressBar = {
			Class = "TypeProgressBar",
			Width = 500,
			Visible = true,
			Max = 1
		}

		table.insert(sc, result.ProgressBar)
	end

	if params.ShowWaitIcon then
		result.WaitIcon = {
			Class = "TypeImage",
			Image = Media_WaitRotatingIcon,
			EffectMatrix = Matrix() * 1,
			Size = Vector2(150, 150),
			Shader = ShaderWorm,
			ShaderArgs = {
				Vec5 = Vector4(1, 0, 1, 0)
			}
		}

		table.insert(sc, result.WaitIcon)
	end

	result.SubContents = sc

	return result
end

function DBMsg_CreateLayout(params)
	if not params.Id then
		return
	end

	local result = {
		Class = "TypeGroup",
		Priority = 190,
		AllowInteraction = false,
		NoBlackened = true,
		Id = params.Id,
		SubContents = {
			{
				Class = "TypeImage",
				Image = Media_BackText,
				Scale = (params.ImageScale or 1) * 0.8
			},
			{
				Class = "TypeText",
				Text = params.MessageId and LOC(params.MessageId) or params.Message,
				Scale = (params.MessageScale or 1) * 0.8
			}
		}
	}

	return result
end
