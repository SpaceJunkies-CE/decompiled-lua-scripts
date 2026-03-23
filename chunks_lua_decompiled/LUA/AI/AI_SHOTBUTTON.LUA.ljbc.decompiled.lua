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

dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")

function AddImpulse(impulse, hitpoint, body)
	return
end

local Attached = nil

function InitAI(object)
	this = object

	LUA_AddFlags(128)
	_FFILocalFuncs[84](this.SceneMediaIndex, 4)

	if this.AutoClose == nil then
		this.AutoClose = true
	end

	InitMotion()
	_CScript.S05971493582223676467391502349857039842514(this.MotionID, true)
	InitNetworkSimple()

	ButtonActivated = true
	ButtonLightOn = false

	InitLights()
	InitAnim()
	DoOpen()
	AddInput("Open", DoOpen)
	AddInput("Close", DoClose)
	AddInput("Attach", Attach, "reference")
	AddOutput("Triggered")
	_CScript.S085716635018470844396306023498570398(this.SceneMediaIndex, 0.3)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
end

function Hide()
	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)
	_CScript.S081711314575663194671414023498570(this.SceneMediaIndex)
end

function UpdateAI()
	ImpactAnalysis()
	StateUpdate.OpenClose()
	UpdateLights()

	if Attached ~= nil then
		local linkedMat = _FFILocalFuncs[78](Attached)
		local newMat = RelativeMat * linkedMat

		_CScript.S057512272238863141458702023498570398425(this.MotionID, newMat)
	end
end

function UpdatePostMotion()
	local sndmat = _FFILocalFuncs[78](this.MotionID)

	_CScript.S09070326096332005113306202349857039842514(this.SndID, sndmat.T, sndmat.I)
	UpdateAnim()
end

function IamYourFather(darkVador, luke, triggedSnd)
	MyFather = darkVador
	MyID = luke
	TriggedSnd = triggedSnd

	DoClose()

	return this.MotionID
end

function DoOpen()
	SetState("OpenClose", "Open")
end

function DoClose()
	SetState("OpenClose", "Close")
end

function DoLightOn()
	ButtonLightOn = true
end

function Attach(lua)
	if lua == _CScript.S03770792633994897650922102349857039842514() then
		return
	end

	Attached = LUA_GetMotionID(lua)
	local globalToAttached = _FFILocalFuncs[159](_FFILocalFuncs[78](Attached))
	RelativeMat = _FFILocalFuncs[78](this.MotionID) * globalToAttached

	_EngineFuncs[349]("Attached ", _FFILocalFuncs[80](this.MotionID), " to ", _FFILocalFuncs[80](Attached))
end

MAN_PLAYER_INFO = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_PLAYER_INFO.LUA")

local function getTeamColor(damageInfos)
	if damageInfos.Owner then
		local teamMedia = _EngineFuncs[359](MAN_PLAYER_INFO, "GetTeamMediaByPlayerID", damageInfos.Owner)

		if teamMedia then
			return teamMedia.UIColor
		end
	end
end

function DoAbsrobRebound()
	return true
end

function OnDamage(damageInfos)
	if ButtonActivated then
		if damageInfos.Type ~= 1 then
			if damageInfos.CurrentMotionShape == 1 then
				local color = getTeamColor(damageInfos)

				DoTrigger(color)
				_EngineFuncs[156](-1, this.NetID, "DoTrigger", color, true)
			end
		else
			local dist = (_FFILocalFuncs[79](this.MotionID) - damageInfos.ExplosionCenter):Norm()

			if dist < damageInfos.ExplosionRadius then
				local color = getTeamColor(damageInfos)

				DoTrigger(color)
				_EngineFuncs[156](-1, this.NetID, "DoTrigger", color, true)
			end
		end
	end
end

function DoTrigger(color, isFromPeer)
	CallOutput("Triggered")
	SetState("OpenClose", "Trigged")

	if not isFromPeer and MyFather then
		_EngineFuncs[359](MyFather, "OnButtonHit", MyID, color)
	end
end

function OpenEnter()
	ButtonActivated = true

	SetOpenAnim()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Gpe_EyeButton_Open")
end

function OpenUpdate()
	return
end

function TriggedEnter()
	_CScript.S089911207579056319704596023498570(this.SndID, TriggedSnd or "Play_Gpe_EyeButton_Activated")

	ButtonActivated = false
	ButtonLightOn = true
	StartTime = _CScript.S09231836102136961342571202349857039()
end

function TriggedUpdate()
	if this.AutoClose then
		if _CScript.S09231836102136961342571202349857039() - StartTime >= 200 then
			SetState("OpenClose", "Close")
		end
	elseif _CScript.S09231836102136961342571202349857039() - StartTime >= 200 then
		SetState("OpenClose", "Open")
	end
end

function TriggedExit()
	ButtonLightOn = false
end

function CloseEnter()
	ButtonLightOn = false
	ButtonActivated = false

	SetCloseAnim()
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Gpe_EyeButton_Close")
end

function CloseUpdate()
	return
end

local Anim = {}

function InitAnim()
	Anim.length = _CScript.S08000936179975461799825802349857039842514(this.SceneMediaIndex, 0)
end

function SetOpenAnim()
	Anim.pos = Anim.length
	Anim.blend = 0.95

	_FFILocalFuncs[222](this.SceneMediaIndex, 0, 0, 0)
end

function SetCloseAnim()
	Anim.pos = 0
	Anim.blend = 0.9

	_FFILocalFuncs[222](this.SceneMediaIndex, 0, 0, Anim.length)
end

function UpdateAnim()
	_FFILocalFuncs[222](this.SceneMediaIndex, 0, 0, Anim.pos, Anim.blend)
	_EngineFuncs[286](this.SceneMediaIndex)
end

function toNodesIndexTable(nodes)
	local mediaId = this.SceneMediaIndex

	for i, node in ipairs(nodes) do
		nodes[i] = _EngineFuncs[272](mediaId, node)

		_FFILocalFuncs[213](mediaId, nodes[i], 2, Vector4(0, 0, 0, 1))
	end

	return nodes
end

function InitLights()
	ActivatedLight = ButtonActivated and 0.2 or 0
	ButtonLight = ButtonLightOn and 0.8 or 0
	this.TriggedNodes = toNodesIndexTable(this.TriggedNodes or {})
	this.ActivateNodes = toNodesIndexTable(this.ActivateNodes or {})
end

function UpdateLights()
	local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
	local imedia = this.SceneMediaIndex
	local tone = 0.2
	local smooth = 0.8^dtfactor
	ButtonLight = ButtonLight * smooth + (ButtonLightOn and 0.8 or 0.2) * (1 - smooth)
	local pmap = Vector4(0, 0, 0, ButtonLight * tone)

	for _, index in ipairs(this.TriggedNodes) do
		_FFILocalFuncs[213](imedia, index, 3, pmap)
	end

	local smooth = 0.9^dtfactor
	ActivatedLight = ActivatedLight * smooth + (ButtonActivated and 0.2 or 0) * (1 - smooth)
	local pmap = Vector4(0, 0, 0, ActivatedLight * tone)

	for _, index in ipairs(this.ActivateNodes) do
		_FFILocalFuncs[213](imedia, index, 3, pmap)
	end
end
