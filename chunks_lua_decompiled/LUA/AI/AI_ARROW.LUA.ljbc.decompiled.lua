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
dofile(".\\LUA\\INPUTS_HEADER.LUA")
dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\AI\\LIB_AI.LUA")
dofile(".\\LUA\\AI\\LIB_MOTION.LUA")
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_HANDINTERACTIBLE.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")
dofile(".\\LUA\\AI\\LIB_STATEMACHINE.LUA")
dofile(".\\LUA\\AI\\LIB_EXPLOSIONS.LUA")
dofile(".\\LUA\\AI\\LIB_TEAMCOLOR_FOR_OBJECT.LUA")
dofile(".\\LUA\\AI\\LIB_TRAIL.LUA")
dofile(".\\LUA\\AI\\LIB_PLAYER_INFO.LUA")

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local MAN_DATABASES = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_DATABASES.LUA")

function ARROW_LogOut(...)
	_EngineFuncs[345](1, "##C119[ARROW]##C999: ", _CScript.S03770792633994897650922102349857039842514(), ...)
end

function SetState_Wrapper(...)
	local args = {
		...
	}
	local logOutText = "slingshot SceneId: " .. tostring(this.SceneId) .. " - "

	for key, value in pairs(args) do
		logOutText = logOutText .. " " .. tostring(value)
	end

	ARROW_LogOut(logOutText)
	SetState(...)
end

local ArrowTrackTranslation = {}
local PlayerLUA, LastPosition, Length, ChargeRatio, NonTriggeringMotionIDs, DisapearingInfos = nil
local IsLocalyGrabbable = false
local IsGrabbable = true
local IsVisible = false
local IsInHand = false
local DisplayMyself = false
local IsAttached = false
local IsAiming = false
local CircleTimer, ArrowTransparencyFactor = nil
local Power = 0
local SuperArrowScaleTimer = 0
local SuperArrowScale = 1
local SuperArrowLight = 0
local Arrow = {}
local HitLUA = {}

function IsMaster()
	return _CScript.S06640856874094908125333102349857039842(this.NetID)
end

function GetOwner()
	return NetProxy.Owner
end

function IsArmoryWatchForbidden()
	return true
end

function IsGrabForbidden()
	local result = not NetProxy.Owner or not IsGrabbable or not IsLocalyGrabbable or not IsAttached or not IsInStates("Main", "Idle")

	return result
end

function isInteractionPrio()
	return IsGrabbable
end

function Is2ndHandGrab()
	return true
end

function ParamsFor2ndHandGrab()
	return {
		isGrenade = true,
		rot = 0,
		lposShoot = Vector4(0, 0, 20),
		lposIdle = Vector4(0, 0, 20)
	}
end

function DoAbsrobRebound()
	return true
end

function SetIsGrabbable(value)
	ARROW_LogOut(" IsGrabbable", IsGrabbable, " => ", value)

	IsGrabbable = value
end

function SetIsAttached(isAttached)
	IsAttached = isAttached

	ARROW_LogOut("IsAttached = ", isAttached)

	if isAttached then
		DisplayMyself = true
	else
		DisplayMyself = false
	end
end

function SetGrabObjectMatrix(matrix)
	local matrixNormalized = _FFILocalFuncs[150](matrix)

	_CScript.S060516042476841237119268023498570398(this.MotionID, matrixNormalized)
	_CScript.S08550122798525662615856702349857039842514(this.SceneMediaIndex, this.Object, matrix)
	_EngineFuncs[286](this.SceneMediaIndex)
	_CScript.S09070326096332005113306202349857039842514(this.SndID, matrixNormalized.T, matrixNormalized.I)

	if DisplayMyself and IsVisible then
		AddFBXToScene(this.SceneMediaIndex)
	end
end

function IsArrowInStates(id, ...)
	return IsInStates(id, ...)
end

function SetArrowState(id, newState, ...)
	SetState(id, newState, ...)
	SetState(id .. "DisplayAI", newState .. "DisplayAI", ...)
end

function CreateArrow(id)
	local newArrow = {
		TransparencyFactor = 1,
		FBX = MEDIA_Preload(".\\DATA\\Assets\\Weapons\\Bow\\arrow.FBX[" .. id .. "-" .. _CScript.S03770792633994897650922102349857039842514() .. "]UNIC"),
		Position = Vector4(0),
		Velocity = Vector4(0)
	}
	Arrow[id] = newArrow
	ArrowTrackTranslation[id] = id
	ArrowTrackTranslation[id .. "DisplayAI"] = id
end

function PreloadAI(obj)
	local properties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", obj.WeaponID, "ProjectileProperties") or {}

	for i = 1, properties.NumberOfArrow do
		CreateArrow(i)
	end

	GrabCircle = MEDIA_Preload(".\\DATA\\Assets\\UI\\INTELS\\ICON_Load.png")
	GrabMeFont = MEDIA_Preload(Font_ToString(FONTS.PlayerName))

	PreloadTrail()

	return MediasToPreload
end

function InitStates()
	SetStateNetMode()
	SetState_Wrapper("Main", "Idle")

	local arrowIDs = {}

	for arrowID, _ in pairs(Arrow) do
		table.insert(arrowIDs, arrowID .. "DisplayAI")
	end

	SetStateOffline(table.unpack(arrowIDs))

	for arrowID, _ in pairs(Arrow) do
		SetArrowState(arrowID, "NotExisting")
	end
end

function InitTrail()
	for _, arrow in pairs(Arrow) do
		local objectIndex = _EngineFuncs[272](arrow.FBX, "TrailEmiter")
		local params = {
			Tiling = 1000,
			Width = 5,
			Lifetime = 1000,
			UseNearFade = true,
			Stride = 1,
			EmitterScene = arrow.FBX,
			EmitterObject = objectIndex,
			Color = this.TrailColor
		}
		arrow.Trail = CreateTrail(params)

		OnLuaEnd(function ()
			DestroyTrail(arrow.Trail)
		end)
	end
end

function InitAI(object)
	this = object
	local properties = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Equipments", this.WeaponID, "ProjectileProperties") or {}

	for k, v in pairs(properties) do
		this[k] = v
	end

	this.MotionUseGraphicPivot = true

	LIB_Init()
	InitTrail()
	InitStates()
	initTeamColor(this.TeamColorNodes)
	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](180, "UpdateDisplayAI")

	for arrowID, arrow in pairs(Arrow) do
		arrow.Dummy = _EngineFuncs[272](arrow.FBX, "Pivot")
		arrow.SndID = _CScript.S089407029592557573503077023498570398("Arrow" .. arrowID .. ":" .. _CScript.S03770792633994897650922102349857039842514())
	end

	DummyLMat = _FFILocalFuncs[97](Arrow[1].FBX, Arrow[1].Dummy)
	local cur = Arrow[1].Dummy

	while cur > 0 do
		local father = _EngineFuncs[287](Arrow[1].FBX, cur)
		local fatherMat = _FFILocalFuncs[97](Arrow[1].FBX, father)
		DummyLMat = DummyLMat * fatherMat
		cur = father
	end

	NET_HideMe(true)
	Hide()
	LUA_SetFlags(16777216)

	this.MaxArrowAngleRad = 2 * math.pi * this.MaxArrowAngle / 360
end

function UpdateDisplayAI()
	if SlingshotMotionID and SlingshotSpawnLocalMat then
		local matrix = _FFILocalFuncs[78](SlingshotMotionID)
		local grenadeMat = SlingshotSpawnLocalMat * matrix

		if IsAttached and not DetachForGrab then
			SetGrabObjectMatrix(grenadeMat)
		end

		UpdateGrabCircle()
		DrawHelper(grenadeMat)
	end

	for arrowID, _ in pairs(Arrow) do
		UpdateState(arrowID .. "DisplayAI")
	end
end

function UpdatePostMotion()
	_EngineFuncs[286](this.SceneMediaIndex)
	LIB_UpdatePostMotion()
end

function UpdateAI()
	if NetProxy.Owner and PID_IsMaster(NetProxy.Owner) or IsInStates("Main", "Shot") and not NetProxy.Owner and IsMaster() then
		NET_SetMasterPrio(10)
	end

	if not NetProxy.Owner and IsInHand then
		_EngineFuncs[356](PlayerLUA, "DropObject", Hand)
	end

	if not IsMaster() and not IsAttached then
		DeadReconing()
	end

	LIB_Update()
	UpdateState("Main")

	for arrowID, _ in pairs(Arrow) do
		UpdateState(arrowID)
	end

	updateTeamColorIllum()
end

function UpdateGrabCircle()
	if CircleTimer and CircleTimer < 800 then
		CircleTimer = CircleTimer + _CScript.S0920048163272665575829650234985703984()
		local pos = _EngineFuncs[285](this.SceneMediaIndex, this.Object).T
		local cam = _EngineFuncs[352](this.World, 10)
		local dist = (cam.T - pos):Norm()
		local ratio = math.min(math.max(0, CircleTimer / 800), 1)
		local radius = 15 * ratio^0.16666666666666666
		local r2 = radius^2
		local d = r2 / dist
		local ra2 = r2 - d^2

		if ra2 >= 0 then
			local ra = math.sqrt(ra2)
			local da = dist - d
			pos.w = 50 * ra / da
			local color = Vector4(1, 1, 1, 0.8)
			color.w = color.w * 1 - ratio

			Draw2DSprite(pos, GrabCircle, color, true)
		end
	end
end

function IdleEnter()
	_EngineFuncs[212](this.MotionID, true)
	SetIsGrabbable(true)
end

function IdleUpdate()
	return
end

function IdleExit()
	_EngineFuncs[212](this.MotionID, false)
	SetIsGrabbable(false)
end

function GrabbedEnter()
	RemoveHelper(true)

	if IsMaster() then
		local disapearingInfos = {
			IsInHand = true,
			TimeToDisapear = 200,
			StartTime = _CScript.S06610442268839753174928102349857039842()
		}

		for arrowID, _ in pairs(Arrow) do
			if not IsArrowInStates(arrowID, "NotExisting") then
				SetArrowState(arrowID, "Disapearing", disapearingInfos)
			end
		end
	end
end

function GrabbedUpdate()
	if IsMaster() and IsAiming then
		SetState_Wrapper("Main", "Aiming")
	end
end

function GrabbedExit()
	return
end

function AimingEnter()
	Power = 0
	SuperArrowScale = 1
	SuperArrowLight = 0
	SuperArrowScaleTimer = 0

	RemoveHelper(true)

	if IsMaster() then
		for arrowID, arrow in pairs(Arrow) do
			if not IsArrowInStates(arrowID, "Loading") then
				SetArrowState(arrowID, "Loading")
			end
		end
	end

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Bow_Arrow_Loading")
end

function AimingUpdate()
	if IsInHand then
		local lastPower = Power
		Power = math.min(math.max(0, Power + _CScript.S0920048163272665575829650234985703984() / this.TimeToCharge), 1)

		if IsMaster() then
			if not IsAiming then
				SetState_Wrapper("Main", "Grabbed")
			elseif Power == 1 and lastPower ~= Power then
				SetState_Wrapper("Main", "SuperAiming")
			end
		end
	end
end

function AimingExit()
	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Bow_Arrow_Loading")
end

function SuperAimingEnter()
	if IsMaster() and Hand then
		INPUT_RumbleSet(Hand, 20, 20, 0.5)
	end

	RemoveHelper(true)

	for i = 2, this.NumberOfArrow do
		SetArrowState(i, "NotExisting")
	end

	SuperArrowScale = 1
	SuperArrowLight = 0
	SuperArrowScaleTimer = 0

	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Bow_Arrow_Charged_Idle")
end

function SuperAimingUpdate()
	SuperArrowScaleTimer = SuperArrowScaleTimer + _CScript.S0920048163272665575829650234985703984()
	local increase = math.min(math.max(0, SuperArrowScaleTimer / 175), 1)^0.3333333333333333
	local decrease = (1 - math.min(math.max(0, SuperArrowScaleTimer / 1400), 1))^3
	local bounce = math.sin(2 * math.pi * SuperArrowScaleTimer / 700)
	SuperArrowScale = (1 - increase) * 1 + increase * 2 + decrease * bounce
	local lightBounce = (0.5 * bounce + 0.5) * decrease
	SuperArrowLight = (1 - lightBounce) * 0 + lightBounce * 0.05

	if IsMaster() and not IsAiming then
		SetState_Wrapper("Main", "Grabbed")
	end
end

function SuperAimingExit()
	SuperArrowScale = 2
	SuperArrowLight = 0

	_CScript.S089911207579056319704596023498570(this.SndID, "Stop_Wea_Bow_Arrow_Charged_Idle")
end

function ShotEnter(launchedInfos)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Bow_Shot")

	LaunchedInfos = launchedInfos

	if IsMaster() then
		-- Nothing
	end
end

function ShotUpdate()
	if IsMaster() then
		if LaunchedInfos.NumberLaunched == 0 then
			_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", this.SceneId)
			_EngineFuncs[156](-1, this.NetID, "DestroyThis")
		else
			local timeElapsed = _CScript.S06610442268839753174928102349857039842() - LaunchedInfos.Time

			if this.TimeBeforeDisapear < timeElapsed then
				local disapearingInfos = {
					StartTime = _CScript.S06610442268839753174928102349857039842()
				}

				for arrowID, _ in pairs(Arrow) do
					if IsArrowInStates(arrowID, "Launched") then
						SetArrowState(arrowID, "Disapearing", disapearingInfos)
					end
				end
			end
		end
	end
end

function ShotExit()
	LaunchedInfos = nil
end

function NotExistingEnter()
	local arrowID, arrow = GetCurrentArrow()

	StopTrail(arrow.Trail)
end

function NotExistingUpdate()
	return
end

function NotExistingDisplayAIUpdate()
	if IsInStates("Main", "Grabbed") then
		local arrowID, arrow = GetCurrentArrow()
		local finalMat = GetArrowStartMat(arrowID, true)

		if finalMat then
			DisplayArrow(finalMat, true)
		end
	end
end

function NotExistingExit()
	return
end

function LoadingEnter()
	return
end

function LoadingUpdate()
	return
end

function LoadingDisplayAIUpdate()
	local arrowID, arrow = GetCurrentArrow()

	if IsVisible and IsInHand then
		local finalMat = GetArrowStartMat(arrowID)

		if finalMat then
			DisplayArrow(finalMat)
		end
	end
end

function LoadingExit()
	return
end

function LaunchedEnter(launchedInfos)
	local arrowID, arrow = GetCurrentArrow()
	arrow.LaunchedInfos = _EngineFuncs[304](launchedInfos)
	arrow.Position = arrow.LaunchedInfos.Position
	arrow.LastPosition = arrow.Position
	arrow.Velocity = arrow.LaunchedInfos.Velocity

	DoDisplacement(true)
	DisplayArrow(arrow.DisplayMatrix)
	StartTrail(arrow.Trail)

	if IsMaster() then
		UpdateContactDetections()
	end

	_CScript.S089911207579056319704596023498570(arrow.SndID, "Play_Wea_Bow_Arrow_Idle")
end

function LaunchedUpdate()
	local arrowID, arrow = GetCurrentArrow()
	local timeElapsed = _CScript.S06610442268839753174928102349857039842() - arrow.LaunchedInfos.Time

	DoDisplacement()

	if IsMaster() then
		UpdateContactDetections()
	end

	arrow.LastPosition = arrow.Position:Clone()

	if IsMaster() then
		local dist = timeElapsed / 1000 * arrow.Velocity:Norm()

		if dist >= 100 * this.DistBeforeDisapear then
			local disapearingInfos = {
				StartTime = _CScript.S06610442268839753174928102349857039842()
			}

			SetArrowState(arrowID, "Disapearing", disapearingInfos)
		end
	end
end

function LaunchedDisplayAIUpdate()
	local arrowID, arrow = GetCurrentArrow()
	local finalMat = arrow.DisplayMatrix:Clone()

	DisplayArrow(finalMat)
end

function UpdateContactDetections()
	if IsMaster() then
		local arrowID, arrow = GetCurrentArrow()

		if arrow.LastPosition ~= arrow.Position then
			local dir = (arrow.Position - arrow.LastPosition):Normalize(true)
			local length = (arrow.Position - arrow.LastPosition):Norm()
			local motionCollisionQuery = nil
			motionCollisionQuery = _FFILocalFuncs[54](arrow.LastPosition - dir * this.CollisionDetectionRadius, dir, length + this.CollisionDetectionRadius, this.CollisionDetectionRadius, 1000, 131399, 1073741824)
			local motionRayCastResults = _EngineFuncs[182]()[motionCollisionQuery]

			if motionRayCastResults ~= nil then
				local motionRayCastResultsNumber = #motionRayCastResults

				if motionRayCastResultsNumber > 0 then
					local hitPosition, hitMotion, hitShape, hitNormal = nil

					for _, motionCollisionReport in pairs(motionRayCastResults) do
						if not NonTriggeringMotionIDs[motionCollisionReport.MediaIndex] then
							hitShape = motionCollisionReport.ShapeIndex
							hitNormal = motionCollisionReport.Normal:Clone()
							hitPosition = motionCollisionReport.HitPoint:Clone()
							hitMotion = motionCollisionReport.MediaIndex

							break
						end
					end

					if hitMotion then
						ARROW_LogOut(_CScript.S03770792633994897650922102349857039842514(), ":", arrowID, " hit ", _FFILocalFuncs[80](hitMotion))

						local lua = _CScript.S053800167471736753394882023498570(hitMotion)
						local netID = nil

						if lua then
							netID = _EngineFuncs[352](lua, 2)
						end

						local hitMatrix = arrow.DisplayMatrix:Clone()
						hitMatrix.T = hitPosition - 50 * dir
						local bone, hitObjectInfo = nil

						if lua and LUA_IsFlagPresent(lua, 4) then
							bone = _EngineFuncs[357](lua, "Body_GetSceneBoneFromMotion", hitMotion)
						else
							bone = _CScript.S055112787257250859982578023498570398425146(hitMotion)
						end

						local isBreakable = bit.band(_EngineFuncs[243](hitMotion), 256) ~= 0

						if not isBreakable then
							if _CScript.S05690214918219963317751702349857039(hitMotion) then
								hitObjectInfo = {
									IsStatic = true
								}
							elseif netID and bone ~= -1 then
								hitObjectInfo = {
									NetID = netID,
									Object = bone
								}
							end
						end

						if hitObjectInfo then
							local disapearingInfos = {
								HitObjectInfo = hitObjectInfo,
								HitMatrix = hitMatrix,
								StartTime = _CScript.S06610442268839753174928102349857039842()
							}

							SetArrowState(arrowID, "Disapearing", disapearingInfos)
						else
							SetArrowState(arrowID, "NotExisting")
						end

						if lua then
							local damages = Power == 1 and this.SuperArrowDmg or this.ArrowDmg
							local damageInfos = {
								HeadShotFactor = 1,
								NbRebound = 0,
								Strength = 2000,
								Type = 15,
								CurrentMotionID = hitMotion,
								CurrentMotionShape = hitShape,
								Position = hitPosition,
								Normal = hitNormal,
								SourceNetID = this.NetID,
								Owner = GetOwner(),
								WeaponID = this.WeaponID,
								Damages = damages,
								Incidence = -hitNormal,
								BodyMultiplicators = this.BodyMultiplicators,
								ImpactOrigin = NetProxy.PositionOfActivation,
								Impulse = -2000 * hitNormal
							}

							_EngineFuncs[356](lua, "OnDamage", damageInfos)

							local impulse = dir * -hitNormal * dir * 2000
							impulse.w = 1

							if not _CScript.S05690214918219963317751702349857039(hitMotion) then
								_EngineFuncs[356](lua, "AddImpulse", impulse, hitPosition, hitMotion)
							end

							if not LUA_IsFlagPresent(lua, 4) then
								_CScript.S089911207579056319704596023498570(arrow.SndID, "Play_Sfx_Hit_Arrow_MetalWall")
							end
						end
					end
				end
			end
		end
	end
end

function LaunchedExit()
	local arrowID, arrow = GetCurrentArrow()
	arrow.LaunchedInfos = nil
	arrow.LastPosition = nil

	_CScript.S089911207579056319704596023498570(arrow.SndID, "Stop_Wea_Bow_Arrow_Idle")
end

function DisapearingEnter(disapearingInfos)
	local arrowID, arrow = GetCurrentArrow()
	arrow.DisapearingInfos = _EngineFuncs[304](disapearingInfos)

	if arrow.DisapearingInfos.HitObjectInfo then
		arrow.DisplayMatrix = arrow.DisapearingInfos.HitMatrix

		if not arrow.DisapearingInfos.HitObjectInfo.IsStatic then
			local lua = _EngineFuncs[162](arrow.DisapearingInfos.HitObjectInfo.NetID)
			HitLUA[arrowID] = lua

			ARROW_LogOut("RegisterDeathCB OnHitIsDestroyed on ", lua)
			RegisterDeathCB(lua, "OnHitIsDestroyed")

			arrow.DisapearingInfos.HitObjectInfo.Scene = _EngineFuncs[352](lua, 4)

			if not arrow.DisapearingInfos.HitObjectInfo.Scene then
				_EngineFuncs[351]("[ARROW] Scene is not found in object ", _EngineFuncs[295](lua))
			end

			arrow.DisapearingInfos.LocalDisplayMat = arrow.DisplayMatrix * _FFILocalFuncs[159](_FFILocalFuncs[143](_EngineFuncs[285](arrow.DisapearingInfos.HitObjectInfo.Scene, arrow.DisapearingInfos.HitObjectInfo.Object)))
		end

		arrow.Velocity = Vector4(0)

		if PID_IsRealLocalPlayer(GetOwner()) then
			arrow.DisapearingInfos.TimeToDisapear = 10000
		else
			arrow.DisapearingInfos.TimeToDisapear = 500
		end

		arrow.DisapearingInfos.FrameToStopTrail = 2

		if not arrow.DisapearingInfos.HitObjectInfo.IsStatic then
			if arrow.DisapearingInfos.HitObjectInfo.Scene and arrow.DisapearingInfos.HitObjectInfo.Object then
				local mat = _EngineFuncs[285](arrow.DisapearingInfos.HitObjectInfo.Scene, arrow.DisapearingInfos.HitObjectInfo.Object)

				if not mat then
					ARROW_LogOut("[ARROW] DisapearingInfos = ", arrow.DisapearingInfos)
				end
			else
				ARROW_LogOut("[ARROW] DisapearingInfos = ", arrow.DisapearingInfos)
			end
		end
	else
		arrow.DisapearingInfos.TimeToDisapear = arrow.DisapearingInfos.TimeToDisapear or 1000
	end

	arrow.TransparencyFactor = 1
end

function DisapearingUpdate()
	local arrowID, arrow = GetCurrentArrow()

	if arrow.DisapearingInfos.FrameToStopTrail then
		arrow.DisapearingInfos.FrameToStopTrail = arrow.DisapearingInfos.FrameToStopTrail - 1

		if arrow.DisapearingInfos.FrameToStopTrail == 0 then
			StopTrail(arrow.Trail)

			arrow.DisapearingInfos.FrameToStopTrail = nil
		end
	end

	if not arrow.DisapearingInfos.IsInHand then
		if not arrow.DisapearingInfos.HitObjectInfo then
			DoDisplacement()
		elseif not arrow.DisapearingInfos.HitObjectInfo.IsStatic then
			local mat = _EngineFuncs[285](arrow.DisapearingInfos.HitObjectInfo.Scene, arrow.DisapearingInfos.HitObjectInfo.Object)

			if mat then
				local boneMat = _FFILocalFuncs[143](mat)
				arrow.DisplayMatrix = arrow.DisapearingInfos.LocalDisplayMat * boneMat
			else
				_EngineFuncs[351]("[Arrow]", _CScript.S03770792633994897650922102349857039842514(), ":", arrowID, " -> Could not retrieve object to snap : scene= ", arrow.DisapearingInfos.HitObjectInfo.Scene, " object= ", arrow.DisapearingInfos.HitObjectInfo.Object)
			end
		end

		_CScript.S09070326096332005113306202349857039842514(arrow.SndID, arrow.DisplayMatrix.T, arrow.DisplayMatrix.J)
	end

	local elapsedTime = _CScript.S06610442268839753174928102349857039842() - arrow.DisapearingInfos.StartTime
	arrow.TransparencyFactor = 1 - math.min(math.max(0, elapsedTime / arrow.DisapearingInfos.TimeToDisapear), 1)

	if IsMaster() and arrow.DisapearingInfos.TimeToDisapear <= elapsedTime then
		SetArrowState(arrowID, "NotExisting")
	end
end

function DisapearingDisplayAIUpdate()
	local arrowID, arrow = GetCurrentArrow()
	local finalMat = nil

	if arrow.DisapearingInfos.IsInHand then
		finalMat = GetArrowStartMat(arrowID)

		if finalMat then
			_CScript.S09070326096332005113306202349857039842514(arrow.SndID, finalMat.T, finalMat.J)
		end
	else
		finalMat = arrow.DisplayMatrix:Clone()
	end

	if finalMat then
		DisplayArrow(finalMat)
	end
end

function DisapearingExit()
	local arrowID, arrow = GetCurrentArrow()
	arrow.DisapearingInfos = nil
	arrow.TransparencyFactor = 1

	if LaunchedInfos then
		LaunchedInfos.NumberLaunched = LaunchedInfos.NumberLaunched - 1
	end

	StopTrail(arrow.Trail)
end

function DestroyThis()
	_EngineFuncs[356](this.World, "WORLD_AI_RegisterDestroy", this.SceneId)
end

function EnableShootOnce()
	_EngineFuncs[356](SlingshotLUA, "EnableShootOnce")
end

function DisableShootOnce()
	_EngineFuncs[356](SlingshotLUA, "DisableShootOnce")
end

function Hide()
	_CScript.S059506694240800257508524023498570398425(this.MotionID, false)

	IsVisible = false
end

function Show()
	_CScript.S059506694240800257508524023498570398425(this.MotionID, true)
	_CScript.S089911207579056319704596023498570(this.SndID, "Play_Wea_Slingshot_Ammunition_Fx")

	CircleTimer = 0
	IsVisible = true
end

function SetOwner(owner)
	if PID_IsMaster(owner) then
		NET_SetMasterPrio(10)
	end

	NetProxy.Owner = owner or false
	LBW_PlayerID = owner

	if owner then
		setTeamColorFromPlayer(owner)
	end

	IsLocalyGrabbable = owner and PID_IsMaster(owner) or false
end

function SetSlingshot(weaponID, owner, motionID, slingshotLUA, spawnLocalMat, isInHand)
	SlingshotMotionID = motionID
	SlingshotLUA = slingshotLUA

	RegisterDeathCB(SlingshotLUA, "OnBowIsDestroyed")

	SlingshotSpawnLocalMat = spawnLocalMat
	this.WeaponID = weaponID

	if isInHand then
		SetOwner(owner)
		SwitchLightOn(true)
	end
end

function SwitchLightOn(isOn)
	if isOn then
		switchTeamColorIllum(true)
	else
		switchTeamColorIllum(false)
	end
end

function OnShootEnter(owner, position, velocity, dist)
	SetOwner(owner)

	LaunchPos = position
	LaunchVelocity = velocity
	LaunchDist = dist

	if IsMaster() then
		NetProxy.PositionOfActivation = position:Clone()
	end

	local nonTriggeringMotionIDs = _EngineFuncs[357](SlingshotLUA, "GetProjectileNonExplosionTriggerableMotionIDs")
	NonTriggeringMotionIDs = {
		[this.MotionID] = true
	}

	for _, motionID in pairs(nonTriggeringMotionIDs) do
		NonTriggeringMotionIDs[motionID] = true
	end

	local launchedInfos = {
		NumberLaunched = 0,
		Time = _CScript.S06610442268839753174928102349857039842()
	}

	for arrowID, _ in pairs(Arrow) do
		if IsArrowInStates(arrowID, "Loading") then
			launchedInfos.NumberLaunched = launchedInfos.NumberLaunched + 1
		end
	end

	SetState_Wrapper("Main", "Shot", launchedInfos)

	launchedInfos.Position = position

	for arrowID, arrow in pairs(Arrow) do
		if IsArrowInStates(arrowID, "Loading") then
			local mat = GetArrowStartMat(arrowID)
			launchedInfos.Velocity = mat.J * velocity:Norm()

			SetArrowState(arrowID, "Launched", launchedInfos)
		end
	end
end

function OnBowIsDestroyed(lua)
	SlingshotMotionID = motionID
	SlingshotLUA = slingshotLUA
end

function OnHitIsDestroyed(lua)
	ARROW_LogOut("OnHitIsDestroyed netID=", netID, " lua ", lua, "(", _EngineFuncs[295](lua), ")", HitLUA)

	for arrowID, watchedLua in pairs(HitLUA) do
		if lua == watchedLua then
			ARROW_LogOut("OnHitIsDestroyed  lua ", watchedLua, " delete arrow ", arrowID)

			if IsMaster() then
				SetArrowState(arrowID, "NotExisting")
			end

			HitLUA[lua] = nil

			if Arrow[arrowID].DisapearingInfos and Arrow[arrowID].DisapearingInfos.HitObjectInfo then
				Arrow[arrowID].DisapearingInfos.HitObjectInfo.IsStatic = true
			end
		end
	end
end

function OnSendData()
	NetProxy.Power = Power
	NetProxy.IsInHand = IsInHand
end

function OnReceiveData()
	Power = NetProxy.Power
	IsInHand = NetProxy.IsInHand

	for arrowID, arrow in pairs(Arrow) do
		if not IsInStates(arrowID .. "DisplayAI", NetProxy.State[arrowID] .. "DisplayAI") then
			SetState(arrowID .. "DisplayAI", NetProxy.State[arrowID] .. "DisplayAI")
		end
	end
end

function OnHandContact(hand)
	NET_SetMasterPrio(5)
end

function OnHandJustGrab(hand, playerLUA)
	ARROW_LogOut("OnHandJustGrab ", NetProxy.Owner)
	_EngineFuncs[356](SlingshotLUA, "OnGrenadeJustGrabbed", _CScript.S03770792633994897650922102349857039842514())

	IsInHand = true
	Hand = hand
	PlayerLUA = playerLUA

	NET_HideMe(false)
	SetState_Wrapper("Main", "Grabbed")
end

function OnHandGrabbed(hand, constraints, motionHand, playerLua, tryingToGrab)
	if tryingToGrab and not IsGrabForbidden() and not DetachForGrab then
		DetachForGrab = true

		ARROW_LogOut(" DetachForGrab")
	end

	if SlingshotMotionID then
		if tryingToGrab and not HasExcludedSlignshot then
			_CScript.S0467118910236047093347400234985703984251463252784819949(SlingshotMotionID, this.MotionID)

			HasExcludedSlignshot = true
		elseif not tryingToGrab and HasExcludedSlignshot then
			_CScript.S0580085314937125031859100234985703984251463252784819949573(SlingshotMotionID, this.MotionID)

			HasExcludedSlignshot = false
		end
	end

	NET_SetMasterPrio(10)
end

function OnHandUngrab(hand, constraints, motionHand)
	DetachForGrab = false

	ARROW_LogOut(" not DetachForGrab")

	IsInHand = false
	Hand = nil
	PlayerLUA = nil

	NET_HideMe(true)
	SetState_Wrapper("Main", "Idle")

	if SlingshotLUA then
		_EngineFuncs[356](SlingshotLUA, "OnGrenadeUngrab", _CScript.S03770792633994897650922102349857039842514())
	end
end

function OnAimEnter()
	IsAiming = true
end

function OnAimExit()
	IsAiming = false
end

function DoDisplacement(isInit)
	local arrowID, arrow = GetCurrentArrow()

	if not isInit then
		arrow.Position = arrow.Position + 0.001 * _CScript.S0920048163272665575829650234985703984() * arrow.Velocity
	end

	local dir = arrow.Velocity:Normalize(true)
	local up = Vector4(0, 0, 1)

	if dir.z > 0.99 then
		up = Vector4(1, 0, 0)
	end

	arrow.DisplayMatrix = _FFILocalFuncs[145](dir, up, arrow.Position)

	_CScript.S09070326096332005113306202349857039842514(arrow.SndID, arrow.Position, dir)
end

function GetCurrentArrow()
	local arrowID = ArrowTrackTranslation[GetCurrentTrack()]
	local arrow = nil

	if arrowID then
		arrow = Arrow[arrowID]
	end

	return arrowID, arrow
end

function DisplayArrow(finalMat, isHolo)
	local arrowID, arrow = GetCurrentArrow()

	if isHolo then
		_EngineFuncs[286](arrow.FBX, finalMat)
		AddFBXToScene_Hologram(arrow.FBX, Vector4(0.1, 0.4, 0.8, 0.5))
	else
		finalMat.I = SuperArrowScale * finalMat.I
		finalMat.K = SuperArrowScale * finalMat.K

		_EngineFuncs[286](arrow.FBX, finalMat)

		local colorFactor = 0.2 * arrow.TransparencyFactor
		local color = _FFILocalFuncs[163](Vector4(0.1, 0.4, 0.8, 0.5), Vector4(0.8, 0.4, 0.1, 0.5), math.min(math.max(0, SuperArrowScaleTimer / 2 * 700), 1))
		color.x = math.min(math.max(0, SuperArrowLight + color.x), 1)
		color.y = math.min(math.max(0, SuperArrowLight + color.y), 1)
		color.z = math.min(math.max(0, SuperArrowLight + color.z), 1)
		local tone = TONEMAP_GetSoftStat() * 20

		AddFBXToScene_VolumetricFog(arrow.FBX, color * colorFactor * math.min(1.5, tone))
	end
end

function GetArrowStartMat(arrowID, isHolo)
	local finalMat = nil

	if SlingshotLUA then
		local up = _FFILocalFuncs[78](this.MotionID).K
		local fromPos, forward, dist = nil
		local power = isHolo and 0 or Power
		local isPair = this.NumberOfArrow % 2 == 0

		if LaunchPos and LaunchVelocity and LaunchDist then
			fromPos = LaunchPos
			forward = LaunchVelocity:Normalize(true)
			dist = LaunchDist
		else
			local aimCache = _EngineFuncs[352](SlingshotLUA, 8)

			if aimCache then
				fromPos = aimCache.fromPos
				local toPos = aimCache.toPos
				forward = aimCache.dir
				dist = (toPos - fromPos):Norm()
				power = isHolo and 0 or Power
				isPair = this.NumberOfArrow % 2 == 0
			end
		end

		if forward then
			local angle = 0

			if isPair or arrowID ~= 1 then
				local mat = _FFILocalFuncs[78](SlingshotMotionID)
				local localDir = forward * _FFILocalFuncs[159](mat)
				local id = arrowID - (isPair and 0 or 1)
				angle = math.ceil(id / 2) * this.MaxArrowAngleRad

				if isPair then
					angle = angle - this.MaxArrowAngleRad / 2
				end

				angle = angle * (1 - power)^this.LoadingPow

				if arrowID % 2 == 0 then
					angle = -angle
				end

				mat = _FFILocalFuncs[153](mat, "I", angle)
				forward = localDir * mat

				forward:Normalize()
			end

			local originMat = _FFILocalFuncs[145](forward, up, fromPos)
			finalMat = originMat:Clone()
			Scale = dist / DummyLMat.T:Norm()
			finalMat.J = finalMat.J * Scale
		else
			finalMat = _EngineFuncs[285](this.SceneMediaIndex, this.Object)
		end
	end

	return finalMat
end

function AddHelper(text)
	local currentAlpha = Helper and Helper.currentAlpha or 0
	Helper = {
		TargetAlpha = 1,
		CurrentAlpha = currentAlpha,
		Text = text
	}
end

function RemoveHelper(isInstantaneous)
	if Helper then
		if isInstantaneous then
			Helper = nil
		else
			Helper.TargetAlpha = 0
		end
	end
end

function DrawHelper(mat)
	if Helper then
		local dtfactor = _CScript.S0920048163272665575829650234985703984() * 90 / 1000
		local s = 0.8^dtfactor
		Helper.CurrentAlpha = Helper.CurrentAlpha * s + Helper.TargetAlpha * (1 - s)

		if IsVisible and not IsInHand then
			local pos = mat.T
			pos.w = 2
			local alpha = Helper.CurrentAlpha
			local s = math.sin(_CScript.S09231836102136961342571202349857039() * 1 * math.pi / 1000)
			alpha = alpha * (math.abs(s) * 0.5 + 0.5)
			local color = Vector4(1, 1, 1, alpha)

			Draw2DText(pos, Helper.Text, color, false, Vector4(0, 60, 0, 0), GrabMeFont)
		end
	end
end
