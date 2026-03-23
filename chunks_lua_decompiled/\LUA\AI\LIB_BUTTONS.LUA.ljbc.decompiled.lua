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

function toNodesIndexTable(nodes)
	if nodes then
		local mediaId = this.SceneMediaIndex
		nodes = type(nodes) == "table" and nodes or {
			nodes
		}

		for i, node in ipairs(nodes) do
			nodes[i] = _EngineFuncs[272](mediaId, node)
		end
	end

	return nodes
end

local Instanciated = {}
local ShapeToButton = {}

function DoAbsrobRebound()
	return true
end

function OnDamage(damageInfos)
	local button = ShapeToButton[damageInfos.CurrentMotionShape]

	if button and button.activated then
		OnButtonHit(button.id)
	end
end

function InitInternalButtons()
	this.ButtonsInternal = this.ButtonsInternal or {}
	local nbInternals = #this.ButtonsInternal
	local motionID = this.MotionID
	local isDirGivenByButton = nbInternals > 1
	local defaultActivateNodes = toNodesIndexTable(this.ActivateNodes)

	for id, params in ipairs(this.ButtonsInternal) do
		params = type(params) == "table" and params or {
			params
		}
		local shape, activateNodes, hitNodes = table.unpack(params)
		activateNodes = toNodesIndexTable(activateNodes) or defaultActivateNodes
		local playHit = params.snd and function ()
			_CScript.S089911207579056319704596023498570(this.SndID, params.snd)
		end or function ()
			return
		end

		local function getGmat()
			return _FFILocalFuncs[39](motionID, shape) * _FFILocalFuncs[78](motionID)
		end

		local button = {
			activated = false,
			alight = 0,
			isfirst = true,
			hit = false,
			id = id,
			getGmat = isDirGivenByButton and getGmat or function ()
				return
			end,
			move = function ()
				return
			end,
			switchLightOn = function ()
				return
			end,
			playHit = playHit,
			activateNodes = activateNodes
		}

		function button.open()
			button.activated = true

			_EngineFuncs[212](motionID, true, shape)
			_EngineFuncs[210](motionID, true, shape)
		end

		function button.close()
			button.activated = false

			_EngineFuncs[212](motionID, false, shape)
			_EngineFuncs[210](motionID, false, shape)
		end

		Buttons[id] = button
		ShapeToButton[shape] = button
	end

	return nbInternals
end

local NameToButton = {}

function createFunctionWithID(func, name, id)
	local fname = name .. id

	_G[fname] = function (...)
		func(id, ...)

		_G[fname] = nil
	end

	return fname
end

function OnButtonCreated(id, _, lua)
	local button = Buttons[id]
	local obj = _EngineFuncs[359](lua, "IamYourFather", this.LUAMediaIndex, id, button.trigSnd)
	button.trigSnd = nil
	local lmat = _FFILocalFuncs[78](obj) * _FFILocalFuncs[159](_FFILocalFuncs[78](this.MotionID))

	function button.move(mat)
		_CScript.S057512272238863141458702023498570398425(obj, lmat * mat)
	end

	function button.open()
		_EngineFuncs[356](lua, "DoOpen")
	end

	function button.close()
		_EngineFuncs[356](lua, "DoClose")
	end

	function button.switchLightOn()
		_EngineFuncs[356](lua, "DoLightOn")
	end

	NbButtonsToInstanciate = NbButtonsToInstanciate - 1

	if NbButtonsToInstanciate == 0 then
		StartAIFunc()
	end
end

function InitExternalButtons(nbInternals)
	this.ButtonsExternal = this.ButtonsExternal or {}
	NbButtonsToInstanciate = #this.ButtonsExternal
	local mediaId = this.SceneMediaIndex

	for id, params in ipairs(this.ButtonsExternal) do
		params = type(params) == "table" and params or {
			params
		}
		local plugName, template, hitNodes = table.unpack(params)
		template = template or "GPE/eyebutton"
		local decal = params.decal and NameToDecal[params.decal] or nil
		local plug = _EngineFuncs[272](mediaId, plugName)
		id = id + nbInternals
		Buttons[id] = {
			hlight = 0,
			isfirst = true,
			hit = false,
			hitNodes = hitNodes,
			trigSnd = params.snd,
			playHit = function ()
				return
			end,
			decal = decal,
			getGmat = function ()
				return _EngineFuncs[285](mediaId, plug)
			end
		}
		NameToButton[plugName] = Buttons[id]
		local initmat = _EngineFuncs[285](mediaId, plug)

		_FFILocalFuncs[153](initmat, "I", math.pi / 2)

		local netName = this.NetName .. ":ButtonObject:" .. plugName
		local onCreated = createFunctionWithID(OnButtonCreated, "ButtonCreatedOhYeah", id)
		local instance = InstanciateTemplate(this.World, netName, template, initmat, nil, onCreated)
		Instanciated[instance] = true
	end

	return NbButtonsToInstanciate == 0
end

Buttons = {}

function InitButtons(startAIFunc)
	StartAIFunc = startAIFunc
	local nbInternals = InitInternalButtons()
	local initDone = InitExternalButtons(nbInternals)
	this.ButtonSequences = this.ButtonSequences or {}

	for _, sequence in ipairs(this.ButtonSequences) do
		local previous = {}
		local isfirst = true

		for _, step in ipairs(sequence) do
			names = type(step) == "table" and step or {
				step
			}
			local currents = {}

			for _, name in ipairs(names) do
				local button = NameToButton[name] or ShapeToButton[name]

				table.insert(currents, button)
			end

			for _, button in ipairs(currents) do
				button.isfirst = isfirst
				button.sequenceTime = sequence.time or 2
				button.siblings = currents
			end

			for _, button in ipairs(previous) do
				button.next = currents
			end

			previous = currents
			isfirst = false
		end
	end

	NameToButtons = nil

	OnLuaEnd(function ()
		for _sceneId, a in pairs(Instanciated) do
			_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", _sceneId)
		end
	end)

	return initDone
end

function MoveAllButtons(mat)
	for _, button in pairs(Buttons) do
		button.move(mat)
	end
end

function CloseAllButtons()
	for _, button in pairs(Buttons) do
		button.hit = false

		button.close()
	end
end

function OpenAllButtons()
	for _, button in pairs(Buttons) do
		button.hit = false

		if button.isfirst then
			button.open()
		end
	end
end

function IlluminateAllButtons()
	for _, button in pairs(Buttons) do
		button.switchLightOn()
	end
end

function GetButtonGmat(id)
	return id and Buttons[id].getGmat()
end

function UpdateButtonLights(imedia, tone, smooth)
	for _, button in pairs(Buttons) do
		if button.activateNodes then
			button.alight = button.alight * smooth + (button.activated and 0.2 or 0) * (1 - smooth)
			local pmap = Vector4(0, 0, 0, button.alight * tone)

			for _, index in ipairs(button.activateNodes) do
				_FFILocalFuncs[213](imedia, index, 3, pmap)
			end
		end

		if button.hitNodes then
			button.hlight = button.hlight * smooth + (button.hit and 0.2 or 0) * (1 - smooth)
			local pmap = Vector4(0, 0, 0, button.hlight * tone)

			for _, index in ipairs(button.hitNodes) do
				_FFILocalFuncs[213](imedia, index, 3, pmap)
			end
		end

		if button.decal then
			button.decal.show = button.hit
		end
	end
end

function areAllSiblingsHit(button)
	if button.siblings then
		for _, sibling in ipairs(button.siblings) do
			if not sibling.hit then
				return false
			end
		end
	end

	return true
end

function OnButtonHit(id, teamcolor)
	_EngineFuncs[156](-1, this.NetID, "DoButtonHit", id)

	if DoButtonHit(id) then
		DoTrigger(id)
	end
end

function DoButtonHit(id)
	local button = Buttons[id]
	button.hit = true

	button.playHit()

	if button.isfirst and button.sequenceTime then
		DoStartSequence(button.sequenceTime)
	end

	if areAllSiblingsHit(button) then
		if button.next then
			for _, next in ipairs(button.next) do
				next.open()
			end
		else
			return true
		end
	end
end
