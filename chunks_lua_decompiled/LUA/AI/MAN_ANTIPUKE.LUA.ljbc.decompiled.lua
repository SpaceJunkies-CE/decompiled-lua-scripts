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

dofile(".\\LUA\\RENDER_DEBUG_HEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\AI\\LIB_INSTANCIATE.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")

local blinderShader = _EngineFuncs[292]([[
	float4 color = FETCHCLAMP_B(tx0, TexCoord);
	float2 offset = vector0.y * vector0.zw;
	float2 normalizedCoord = (TargetCoord.xy + offset) / 50.0;
	float2 cellId = floor(normalizedCoord);
	float2 coord = normalizedCoord - cellId;
	float dist = 1.0 - length(coord - 0.5) * 2.0;
	float size = frac(sin(cellId.x * 0.01327 + cellId.y * 0.03213) * 311431.0);
	color.a = saturate(color.a + smoothstep(1.0 - size, 1.0, dist) * color.a);
		 
	RETURN(float4(color.rgb * ]] .. tostring(HDR_MINIF * SELF_ILLUM_FACTOR * 5) .. ", color.a * vector0.x));\n")
local useBlinder = true
local CanOOB = true
UseTranslationBlind = useBlinder
UseRotationBlind = useBlinder
UseStrafeBlind = useBlinder
UseCollisionBlind = false
UseOOBBlind = useBlinder
BlinderLevel = 1
UseAnchoring = false
local posOpen = {
	Vector4(-80, 0, -15, 1),
	Vector4(80, 0, -15, 1),
	Vector4(0, 80, -15, 1),
	Vector4(0, -80, -15, 1)
}
local posClose = {
	[0] = {}
}
posClose[0][1] = Vector4(-35, 0, -15, 1)
posClose[0][2] = Vector4(35, 0, -15, 1)
posClose[0][3] = Vector4(0, 35, -15, 1)
posClose[0][4] = Vector4(0, -35, -15, 1)
posClose[1] = {
	Vector4(-30, 0, -15, 1),
	Vector4(30, 0, -15, 1),
	Vector4(0, 30, -15, 1),
	Vector4(0, -30, -15, 1)
}
local Rotation = {
	0 * 2 * math.pi / 360,
	180 * 2 * math.pi / 360,
	-90 * 2 * math.pi / 360,
	90 * 2 * math.pi / 360
}
local PreviousCollisions = {}
local LastSpeedI = 0
local LastSpeedJ = 0
local Blinders = {}
local BenchMarkMode = false
local HasClearOOBFade = false
local DefferedQueries = {}
local TranslationBlindersRays = {}
local OutOfBodyQueries = {}

function CreateBlinder(id, direction)
	Blinders[id] = {
		StartValue = 0,
		State = 0,
		Direction = direction,
		Commands = {}
	}

	return Blinders[id]
end

function SetBlinderLevel(value)
	BlinderLevel = math.min(value % 2, 1)
end

function GetBlinderLevel()
	return BlinderLevel
end

function SetCanOOB(value)
	CanOOB = value

	if value == false and not HasClearOOBFade then
		_EngineFuncs[356](FADE_MANAGER, "FadeTo", 0, 200, "BLINDER")

		HasClearOOBFade = true
	end
end

function PreloadAI()
	WORLDIA = MEDIA_Preload(".\\LUA\\WORLD_AI.LUA")
	GRAPHIC_LISTS = MEDIA_Preload(".\\LUA\\GRAPHICTOOL\\GRAPHIC_LISTS.LUA")
	DEBUGMENU = MEDIA_Preload(".\\LUA\\LIB_UI.LUA")
	CAMERALUA = MEDIA_Preload(".\\LUA\\OBJECTS\\CAMERA.LUA")
	FADE_MANAGER = MEDIA_Preload(".\\LUA\\AI\\MAN_FADE.LUA")
	MyBlinder = MEDIA_Preload(".\\DATA\\Assets\\FX\\Blinders\\Blinder.tga")

	return MediasToPreload
end

function InitAI()
	CreateBlinder(1, Vector4(1, 0))
	CreateBlinder(2, Vector4(-1, 0))
	CreateBlinder(3, Vector4(0, -1))
	CreateBlinder(4, Vector4(0, 1))
	_EngineFuncs[356](DEBUGMENU, "AddItemInCategory", "Blinder", "Blinder Level", "GetBlinderLevel", "SetBlinderLevel", _CScript.S04490185084381500306389702349857039(), 0, 1, 1)
	_EngineFuncs[356](DEBUGMENU, "AddItemInCategory", "Blinder", "Toogle Translation Blind", "UseTranslationBlind", "UseTranslationBlind", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[356](DEBUGMENU, "AddItemInCategory", "Blinder", "Toogle Rotation Blind", "UseRotationBlind", "UseRotationBlind", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[356](DEBUGMENU, "AddItemInCategory", "Blinder", "Toogle Strafe Blind", "UseStrafeBlind", "UseStrafeBlind", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[356](DEBUGMENU, "AddItemInCategory", "Blinder", "Toogle Collision Blind", "UseCollisionBlind", "UseCollisionBlind", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[356](DEBUGMENU, "AddItemInCategory", "Blinder", "Toogle Out Of Body Blind", "UseOOBBlind", "UseOOBBlind", _CScript.S04490185084381500306389702349857039())
	_EngineFuncs[356](DEBUGMENU, "AddItemInCategory", "Blinder", "Show Helmet'Mike", "UseAnchoring", "UseAnchoring", _CScript.S04490185084381500306389702349857039())
end

function InitAntipuke(motionHead, motionTorso, torsoHalfLength, playerSceneMediaIndex)
	PlayerLua = _CScript.S0376022972781146433040980234985703984251463()
	MotionHead = motionHead
	MotionTorso = motionTorso
	TorsoHalfLength = torsoHalfLength
	PlayerSceneMediaIndex = playerSceneMediaIndex
	PlayerNeckObject = _EngineFuncs[272](playerSceneMediaIndex, "BB_M_Head")

	_EngineFuncs[377](100, "UpdateBlinders")
	_EngineFuncs[377](175, "UpdateBlindersPostMotion")
end

function UpdatePostCam()
	if CamProxy == nil then
		return
	end

	local headMat = CamProxy.HeadtoCameraMat * CamProxy.CameraMat

	DisplayBlinders(headMat)
end

function UpdateBlinders()
	CamProxy = _EngineFuncs[352](CAMERALUA, 0)
	IsEditorMode = not CamProxy or not CamProxy.IsGameMode

	if not IsEditorMode then
		HeadMat = CamProxy.HeadtoCameraMat * CamProxy.CameraMat
	end

	if CamProxy and not IsEditorMode and not BenchMarkMode and UpdateDatum() and not INPUT_IsNoVR() then
		local mayActivateBlinder = BlinderLevel ~= 0

		if UseTranslationBlind and mayActivateBlinder then
			ComputeTranslationBlinders()
		end

		if UseStrafeBlind and mayActivateBlinder then
			ComputeStrafeBlinders()
		end

		if UseRotationBlind and mayActivateBlinder then
			ComputeRotationBlinders()
		end

		if UseOOBBlind and CanOOB then
			ComputeOutOfBodyFade()
		end

		if UseCollisionBlind and mayActivateBlinder then
			ComputeCollisionFade()
		end

		ResolveCommandBuffer()
		UpdatePostCam()
	end
end

function ResolveCommandBuffer()
	for id, blinder in pairs(Blinders) do
		if #blinder.Commands > 0 then
			local commands = blinder.Commands
			blinder.Commands = {}

			table.sort(commands, IsACommandBetter)

			local newTimeToAppear = commands[1].TimeToAppear
			local newTimeToDisappear = commands[1].TimeToDisappear
			local newTarget = commands[1].Value

			if blinder.State ~= 1 then
				if blinder.State == 2 then
					blinder.StartValue = blinder.ClosureFactor
				else
					blinder.StartValue = 0
				end

				blinder.Timer = 0
			elseif blinder.TargetValue ~= newTarget or blinder.TimeToAppear ~= newTimeToAppear then
				blinder.Timer = 0
				blinder.StartValue = blinder.ClosureFactor
			end

			blinder.State = 1
			blinder.TargetValue = newTarget
			blinder.TimeToAppear = newTimeToAppear
			blinder.TimeToDisappear = newTimeToDisappear
			blinder.HasAskedBlind = true
		end
	end
end

function UpdateDatum()
	local speed = _EngineFuncs[352](PlayerLua, 14)

	if not speed then
		return false
	end

	Speed = speed
	W = _EngineFuncs[352](PlayerLua, 15)
	local rotationMode = _EngineFuncs[352](WORLDIA, 15)
	IsProMode = rotationMode == 3 or rotationMode == 2

	for _, blinder in pairs(Blinders) do
		blinder.HasAskedBlind = false
	end

	return true
end

function UpdateBlindersPostMotion()
	local results = _EngineFuncs[181](DefferedQueries)

	for i, query in pairs(TranslationBlindersRays) do
		local oneQueryResult = results[query]

		if oneQueryResult ~= nil then
			for _, val in pairs(oneQueryResult) do
				local body = val.MediaIndex

				if CanActivateBlinder(body) then
					local dist = (HeadMat.T - val.HitPoint):Norm()

					if _CScript.S10000117817941295821743802349857(Speed) > 50 then
						Blind(i, 1)
					end

					break
				end
			end
		end
	end

	local hadAskFade = false

	if OutOfBodyQueries.Ray and OutOfBodyQueries.Sphere then
		if results[OutOfBodyQueries.Ray] then
			for _, result in pairs(results[OutOfBodyQueries.Ray]) do
				local motionID = result.MediaIndex

				if CanActivateBlinder(motionID) then
					_EngineFuncs[349]("[ANTIPUKE] fade for ", _FFILocalFuncs[80](motionID))
					_EngineFuncs[356](FADE_MANAGER, "FadeTo", 1, 50, "BLINDER")

					hadAskFade = true
					HasClearOOBFade = false
				end
			end
		end

		if not hadAskFade and results[OutOfBodyQueries.Sphere] then
			for _, result in pairs(results[OutOfBodyQueries.Sphere]) do
				local motionID = result.MediaIndex

				if CanActivateBlinder(motionID) then
					_EngineFuncs[349]("[ANTIPUKE] fade for ", _FFILocalFuncs[80](motionID))
					_EngineFuncs[356](FADE_MANAGER, "FadeTo", 1, 50, "BLINDER")

					hadAskFade = true
					HasClearOOBFade = false
				end
			end
		end
	end

	if not HasClearOOBFade and not hadAskFade then
		_EngineFuncs[356](FADE_MANAGER, "FadeTo", 0, 200, "BLINDER")

		HasClearOOBFade = true
	end

	DefferedQueries = {}
	TranslationBlindersRays = {}
	OutOfBodyQueries = {}
end

function DisplayBlinders(HeadMat)
	for id, blinder in pairs(Blinders) do
		if blinder.State == 1 then
			local factor = math.min(1, blinder.Timer / blinder.TimeToAppear)
			blinder.ClosureFactor = _CScript.S026414473385570074520150023498(blinder.StartValue, blinder.TargetValue, factor^0.3333333333333333)

			DisplayBlinder(id, HeadMat)

			if factor == 1 and not blinder.HasAskedBlind then
				Unblind(id)
			end

			blinder.Timer = blinder.Timer + _CScript.S0920048163272665575829650234985703984()
		elseif blinder.State == 2 then
			local factor = math.min(1, blinder.Timer / blinder.TimeToDisappear)
			blinder.ClosureFactor = _CScript.S026414473385570074520150023498(blinder.TargetValue, 0, factor^3)

			DisplayBlinder(id, HeadMat)

			if factor == 1 then
				blinder.State = 0
			end

			blinder.Timer = blinder.Timer + _CScript.S0920048163272665575829650234985703984()
		elseif blinder.State == 0 then
			-- Nothing
		end
	end
end

function DisplayBlinder(id, HeadMat)
	local blinder = Blinders[id]
	local focale = _FFILocalFuncs[255](0)
	local width = math.max(focale.z, -focale.x)
	local height = math.max(focale.w, -focale.y)
	local quat = _FFILocalFuncs[139](Vector4(0, 0, Rotation[id], 0))
	local mat = _FFILocalFuncs[152](quat)
	local factor = 1.2
	mat.I = factor * mat.I * width * -posClose[BlinderLevel][id].z
	mat.J = factor * mat.J * height * -posClose[BlinderLevel][id].z
	mat.T = _FFILocalFuncs[163](posOpen[id], posClose[BlinderLevel][id], blinder.ClosureFactor)
	mat.T.w = 1
	local worldPosition = HeadMat * mat.T
	worldPosition.w = 82
	local upVector = Vector4()

	if id == 1 then
		upVector = HeadMat.J
	elseif id == 2 then
		upVector = -HeadMat.J
	elseif id == 3 then
		upVector = HeadMat.I
	elseif id == 4 then
		upVector = -HeadMat.I
	end

	local time = _CScript.S09231836102136961342571202349857039()
	upVector.w = 1

	if not ForceHide then
		Draw2DSprite_CAMERASPACE(worldPosition, MyBlinder, Vector4(1, time, blinder.Direction.x * 0.05, blinder.Direction.y * 0.05), false, upVector, blinderShader, Vector4(0, 0, 0, 0), 1)
	end
end

function Blind(id, maxValue, newTimeToAppear, newTimeToDisappear)
	local blinder = Blinders[id]
	newTimeToAppear = newTimeToAppear or 100
	newTimeToDisappear = newTimeToDisappear or 1000
	maxValue = maxValue or 1

	table.insert(blinder.Commands, {
		Value = maxValue,
		TimeToAppear = newTimeToAppear,
		TimeToDisappear = newTimeToDisappear
	})
end

function Unblind(id)
	local blinder = Blinders[id]
	blinder.State = 2
	blinder.TargetValue = blinder.ClosureFactor
	blinder.Timer = 0
end

function ComputeTranslationBlinders()
	local dir = {
		(HeadMat.K * -1 + HeadMat * Vector4(-1, 0, 0, 0)):Normalize(),
		(HeadMat.K * -1 + HeadMat * Vector4(1, 0, 0, 0)):Normalize(),
		(HeadMat.K * -1 + HeadMat * Vector4(0, 1, 0, 0)):Normalize(),
		(HeadMat.K * -1 + HeadMat * Vector4(0, -1, 0, 0)):Normalize()
	}

	for i = 1, 4 do
		TranslationBlindersRays[i] = _FFILocalFuncs[56](HeadMat.T, dir[i], 100)

		table.insert(DefferedQueries, TranslationBlindersRays[i])
	end
end

function ComputeRotationBlinders()
	local wJ = _CScript.S0993150753276578927074420234985(W, HeadMat.J)

	if wJ > 0.1 then
		if not IsProMode then
			Blind(1, 1)
		else
			Blind(1, math.min(1, math.abs(wJ) / 0.1))
		end
	elseif wJ < -0.1 then
		if not IsProMode then
			Blind(2, 1)
		else
			Blind(2, math.min(1, math.abs(wJ) / 0.1))
		end
	end
end

function ComputeStrafeBlinders()
	local sI = _CScript.S0993150753276578927074420234985(Speed, HeadMat.I)
	local sJ = _CScript.S0993150753276578927074420234985(Speed, HeadMat.J)

	if LastSpeedI <= sI and sI > 50 then
		Blind(2, math.min(1, math.abs(sI) / 100), 500, 1000)
	elseif sI <= LastSpeedI and sI < -50 then
		Blind(1, math.min(1, math.abs(sI) / 100), 500, 1000)
	end

	if LastSpeedJ <= sJ and sJ > 50 then
		Blind(3, math.min(1, math.abs(sJ) / 100 * 0.6), 500, 1000)
	end

	LastSpeedI = sI
	LastSpeedJ = sJ
end

function ComputeOutOfBodyFade()
	local motionTosoMat = _FFILocalFuncs[78](MotionTorso)
	motionTosoMat.T = motionTosoMat.T + motionTosoMat.J * TorsoHalfLength
	local camMat = _EngineFuncs[352](WORLDIA, 10)
	local diff = (camMat.T - motionTosoMat.T):Norm()
	local dir = (camMat.T - motionTosoMat.T):Normalize()

	if diff > 1e-05 then
		local ray = _FFILocalFuncs[56](motionTosoMat.T, dir, diff, 10)
		local sphere = _FFILocalFuncs[46](camMat.T, 10, 10, 4294967295.0, 2097152)
		OutOfBodyQueries = {
			Ray = ray,
			Sphere = sphere
		}

		table.insert(DefferedQueries, ray)
		table.insert(DefferedQueries, sphere)
	end
end

function ComputeCollisionFade()
	local Collisions = {}
	local collisionInfos = nil
	local nbCol = 0
	collisionInfos = _EngineFuncs[214](MotionHead)

	for _, info in ipairs(collisionInfos) do
		local body = info.MediaIndex
		local headToPoint = info.CurrentBodyWorldPoint - HeadMat.T
		local dot = headToPoint:Normalize(true) * HeadMat.K
		local fromBehind = dot > -0.5

		if CanActivateBlinder(body) and not fromBehind then
			Collisions[info.MediaIndex] = {
				CurrentSpeed = info.CurrentBodyLinearVelocity:Clone(),
				OtherSpeed = info.OtherBodyLinearVelocity:Clone(),
				Normal = info.ContactDirection:Clone()
			}

			if not PreviousCollisions[info.MediaIndex] then
				nbCol = nbCol + 1
			end
		end
	end

	collisionInfos = _EngineFuncs[214](MotionTorso)

	for _, info in ipairs(collisionInfos) do
		local body = info.MediaIndex
		local headToPoint = info.CurrentBodyWorldPoint - HeadMat.T
		local dot = headToPoint:Normalize(true) * HeadMat.K
		local fromBehind = dot > -0.5

		if CanActivateBlinder(body) and not fromBehind then
			Collisions[info.MediaIndex] = {
				CurrentSpeed = info.CurrentBodyLinearVelocity:Clone(),
				OtherSpeed = info.OtherBodyLinearVelocity:Clone(),
				Normal = info.ContactDirection:Clone()
			}

			if not PreviousCollisions[info.MediaIndex] then
				nbCol = nbCol + 1
			end
		end
	end

	for motionID, collision in pairs(Collisions) do
		if not PreviousCollisions[motionID] then
			local currentSpeedOnNormal = collision.CurrentSpeed * collision.Normal
			local otherSpeedOnNormal = collision.OtherSpeed * collision.Normal
			local delta = math.abs(otherSpeedOnNormal - currentSpeedOnNormal)

			if delta > 200 then
				_EngineFuncs[349]("[ANTIPUKE] fade for ", _FFILocalFuncs[80](motionID))
				_EngineFuncs[359](FADE_MANAGER, "FadeTo", 1, "BLINDER")

				break
			end
		end
	end

	PreviousCollisions = {}

	for key, value in pairs(Collisions) do
		PreviousCollisions[key] = Collisions[key]
	end
end

function IsACommandBetter(a, b)
	if a.Value == b.Value then
		return a.TimeToAppear < b.TimeToAppear
	else
		return b.Value < a.Value
	end
end

function CanActivateBlinder(body, shape)
	local isTransparent = bit.band(_EngineFuncs[243](body), 32) ~= 0

	return (_CScript.S05690214918219963317751702349857039(body) or _CScript.S05661396398764535823542302349857039842(body)) and _FFILocalFuncs[71](body, shape) and not isTransparent and bit.band(_EngineFuncs[243](body), 2097152) == 0
end

function save()
	local saveValue = ""
	saveValue = WriteTable(saveValue .. "UseAnchoring = ", UseAnchoring)
	saveValue = WriteTable(saveValue .. "\nUseRotationBlind = ", UseRotationBlind)
	saveValue = WriteTable(saveValue .. "\nUseTranslationBlind = ", UseTranslationBlind)
	saveValue = WriteTable(saveValue .. "\nUseStrafeBlind = ", UseStrafeBlind)
	saveValue = WriteTable(saveValue .. "\nUseCollisionBlind = ", UseCollisionBlind)
	saveValue = WriteTable(saveValue .. "\nUseOOBBlind = ", UseOOBBlind)
	saveValue = WriteTable(saveValue .. "\nBlinderLevel = ", BlinderLevel)

	_EngineFuncs[306](saveValue)
end

function End()
	save()
end

ForceHide = false

function ForceHideBlinders(Hide)
	ForceHide = Hide
end
