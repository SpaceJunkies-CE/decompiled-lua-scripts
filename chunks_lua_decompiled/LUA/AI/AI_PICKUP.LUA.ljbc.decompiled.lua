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
dofile(".\\LUA\\AI\\LIB_NETWORK.LUA")
dofile(".\\LUA\\AI\\LIB_EASING.LUA")
dofile(".\\LUA\\AI\\LIB_TRAIL_PICKUP.LUA")
dofile(".\\LUA\\AI\\LIB_IO.LUA")
dofile(".\\LUA\\AI\\LIB_TRACKING.LUA")
dofile(".\\LUA\\AI\\LIB_DESTROYABLE.LUA")

local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local GAME_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_GAME.LUA")
local MANOCCLUSOUND = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_OCCLUSOUND.LUA")
local MAN_FX = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_FX.LUA")
GlobalBubblesCount = 0

dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

local TonemapFactor = 1
local CustomShader = _EngineFuncs[292]([[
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

function NewBubbleInstance(bubbleData)
	local self = {}
	GlobalBubblesCount = GlobalBubblesCount + 1
	self.ReferentialMatrix = Matrix()
	self.LocalMatrix = Matrix()
	self.GlobalMatrix = Matrix()
	self.IsGlobalMatrixDirty = true
	self.BubbleData = bubbleData
	self.BubbleRadius = bubbleData.BubbleRadius
	self.TriggerRadius = bubbleData.TriggerRadius
	self.SphereMainColor = bubbleData.SphereMainColor
	self.IconScale = bubbleData.IconScale or 1
	self.SpriteTexturePath = bubbleData.SpriteTexturePath
	self.SpriteScale = bubbleData.SpriteScale or 1
	self.SpriteColor = bubbleData.SpriteColor
	self.TextColor = bubbleData.SphereMainColor
	self.CooldownDurationInSec = bubbleData.CooldownDurationInSec
	self.IsOneShot = bubbleData.IsOneShot
	self.PickupType = bubbleData.PickupType
	self.PickupQuantity = bubbleData.PickupQuantity
	self.RotationSpeed = bubbleData.RotationSpeedDegBySec
	self.IconPulseSize = bubbleData.IconPulseSize
	self.IconPulseOffset = bubbleData.IconPulseOffset
	self.IconPulseDuration = bubbleData.IconPulseDurationInSec
	self.IsBig = bubbleData.IsBig
	self.ShouldDisplayCapsuleDuringCooldown = bubbleData.IsBig
	self.NeedPromptOnLastSeconds = bubbleData.NeedPromptOnLastSeconds
	self.CooldownScale = 0.25
	self.BubbleID = nil
	self.MotionID = nil
	self.SndID = nil
	self.SphereMediaIndex = bubbleData.SphereMediaIndex
	self.IconPulseTween = nil
	self.IconPulseScale = 1
	self.IconPulseTranslation = Vector4()
	self.IsIconMatrixDirty = true
	self.CapsuleObjectIdx = bubbleData.CapsuleObjectIdx
	self.IconObjectIdx = bubbleData.IconObjectIdx
	self.CooldownTimeToDisplayPositionFeedback = 0.25
	self.IsVisible = true
	self.BubbleState = -1
	self.PickerNetId = nil
	self.PickerLua = nil
	self.PickerMotionID = nil
	self.PickerPlayerId = nil
	self.LocalCooldownEndSessionTime = 0
	self.LocalCooldownStartSessionTime = 0
	self.LocalPositionInPickerReferential = nil
	self.BubbleTween = nil
	self.DelayedPickupEffects = {}
	self.CurrentRotation = nil
	self.LocalCooldownTime = 0
	self.WantToShow = false
	self.IsCooldownTweenPlayed = nil
	self.RemainingSleepingFramesCount = nil
	self.WaitingCast = nil
	self.CountdownText = ""

	if self.PickupType == "Life" then
		self.CountdownText = LOC("PICKUP_LifeIn")
	elseif self.PickupType == "Armor" then
		self.CountdownText = LOC("PICKUP_ArmorIn")
	elseif self.PickupType == "Coin" then
		self.CountdownText = LOC("PICKUP_CoinIn")
	end

	self.CountdownSec = LOC("PICKUP_CountdownSec")

	function self.OnTriggerEnter(motionList, luaList)
		if self.BubbleState ~= 1 and self.BubbleState ~= 0 then
			return
		end

		for motion, lua in ipairs(luaList) do
			if LUA_IsFlagPresent(lua, 4) and _CScript.S06640856874094908125333102349857039842(_EngineFuncs[352](lua, 2)) then
				if not _EngineFuncs[352](lua, 17) or NetSessionTime - _EngineFuncs[352](lua, 18) < 100 then
					return
				end

				self.CastOcclusionTest(lua)

				return
			end
		end
	end

	function self.SetReferentialMatrix(mat)
		self.ReferentialMatrix = mat:Clone()
		self.IsGlobalMatrixDirty = true

		_CScript.S060516042476841237119268023498570398(self.MotionID, mat)
		_CScript.S09070326096332005113306202349857039842514(self.SndID, mat.T, mat.J)
	end

	function self.CastOcclusionTest(playerLua)
		local headMatrix = _EngineFuncs[352](playerLua, 7)
		local pickupOccludedQuery = _FFILocalFuncs[44](self.GlobalMatrix.T, 1, 10, nil, 4)
		local playerBodyOccludedQuery, playerHeadOccludedQuery = nil
		local target = headMatrix.T + Vector4(0, 0, -100)
		local direction = target - self.GlobalMatrix.T
		local length = direction:Norm()

		if length > 0.01 then
			playerBodyOccludedQuery = _FFILocalFuncs[56](self.GlobalMatrix.T, direction / length, length, 1, 64)
		end

		target = headMatrix.T
		direction = target - self.GlobalMatrix.T
		length = direction:Norm()

		if length > 0.01 then
			playerHeadOccludedQuery = _FFILocalFuncs[56](self.GlobalMatrix.T, direction / length, length, 1, 64)
		end

		self.WaitingCast = {
			PlayerLua = playerLua,
			PickupOccludedQuery = pickupOccludedQuery,
			PlayerBodyOccludedQuery = playerBodyOccludedQuery,
			PlayerHeadOccludedQuery = playerHeadOccludedQuery
		}
	end

	function self.ResolveOcclusionTest()
		if self.WaitingCast then
			if self.BubbleState == 1 or self.BubbleState == 0 then
				local occludedQuery = nil
				local queries = {
					self.WaitingCast.PickupOccludedQuery
				}

				if self.WaitingCast.PlayerBodyOccludedQuery then
					table.insert(queries, self.WaitingCast.PlayerBodyOccludedQuery)
				end

				if self.WaitingCast.PlayerHeadOccludedQuery then
					table.insert(queries, self.WaitingCast.PlayerHeadOccludedQuery)
				end

				local results = _EngineFuncs[181](queries)

				for query, result in pairs(results) do
					if query == self.WaitingCast.PickupOccludedQuery then
						for _, v in pairs(result) do
							if _CScript.S05661396398764535823542302349857039842(v.MediaIndex) then
								occludedQuery = query

								break
							end
						end
					elseif #result > 0 then
						occludedQuery = query
					end

					if occludedQuery then
						break
					end
				end

				if occludedQuery then
					_CScript.S059506694240800257508524023498570398425(self.MotionID, false)

					self.RemainingSleepingFramesCount = 2
				else
					local playerNetId = LUA_GetNetID(self.WaitingCast.PlayerLua)
					local playerId = LUA_GetPlayerID(self.WaitingCast.PlayerLua)

					self.HandlePickingEvent(false, playerNetId, playerId)
				end
			end

			self.WaitingCast = nil
		end
	end

	function self.Create()
		self.MotionID = _EngineFuncs[178](self.ReferentialMatrix, true, self.OnTriggerEnter, nil, 1)
		local shapeId = _CScript.S0637145848623933151587270234985703984251463(self.MotionID, Vector4(), self.TriggerRadius)

		_FFILocalFuncs[37](shapeId, 36868)
		_CScript.S059506694240800257508524023498570398425(self.MotionID, false)

		self.SndID = _CScript.S089407029592557573503077023498570398("PickupSnd:" .. LuaThisMediaIndex .. GlobalBubblesCount)

		_CScript.S09070326096332005113306202349857039842514(self.SndID, self.ReferentialMatrix.T, self.ReferentialMatrix.K)

		if self.IconPulseDuration and self.IconPulseDuration ~= 0 then
			local pulseTweenData = {
				Loop = true,
				Time = self.IconPulseDuration,
				Keys = {
					IconPulseScale = {
						1,
						1,
						{
							"EaseSinusoid",
							self.IconPulseSize and self.IconPulseSize or 0
						}
					},
					IconPulseTranslation = {
						Vector4(),
						Vector4(),
						{
							"EaseSinusoid",
							self.IconPulseOffset and self.IconPulseOffset or Vector4()
						}
					}
				}
			}
			self.IconPulseTween = NewTweenPlayer(pulseTweenData, self, function (subject, keyValueTweenResults)
				subject.IconPulseScale = keyValueTweenResults.IconPulseScale
				subject.IconPulseTranslation = keyValueTweenResults.IconPulseTranslation
				subject.IsIconMatrixDirty = true
			end)
		end

		if self.RotationSpeed and self.RotationSpeed ~= 0 then
			self.CurrentRotation = 0
		end
	end

	function self.Destroy()
		_CScript.S0519022455702650213672750234985703984(self.MotionID)
		_CScript.S089514360032763546075073023498570398(self.SndID)

		self.MotionID = nil
		self.SndID = nil
		self.IconPulseTween = nil
	end

	function self.Show()
		self.WantToShow = true
		NetProxy.BubblesWantToShow[self.BubbleID] = self.WantToShow
	end

	function self.Hide()
		self.WantToShow = false
		NetProxy.BubblesWantToShow[self.BubbleID] = self.WantToShow
	end

	function self.SetBubbleState(bubbleState, stateParams)
		if bubbleState ~= self.BubbleState then
			if self.BubbleState == 0 then
				self.IconPulseScale = 1
				self.IconPulseTranslation = Vector4()
				self.IsIconMatrixDirty = true
				self.BubbleTween = nil

				_CScript.S059506694240800257508524023498570398425(self.MotionID, false)

				self.RemainingSleepingFramesCount = nil
			elseif self.BubbleState == 1 then
				_CScript.S059506694240800257508524023498570398425(self.MotionID, false)

				self.RemainingSleepingFramesCount = nil

				if self.IconPulseTween then
					self.IconPulseTween.Stop()
				end
			elseif self.BubbleState == 2 then
				self.PickerNetId = nil
				self.PickerPlayerId = nil
				self.PickerLua = nil
				self.PickerMotionID = nil
				self.BubbleTween = nil
			elseif self.BubbleState == 3 then
				self.BubbleTween = nil
				self.IsCooldownTweenPlayed = nil

				self.SetIsVisible(true)
			elseif self.BubbleState == -1 then
				self.SetIsVisible(true)
			end

			self.BubbleState = bubbleState

			if self.BubbleState == 0 then
				if self.IsBig then
					if self.PickupType == "Life" then
						_CScript.S089911207579056319704596023498570(self.SndID, "Play_Gpe_O2LifeBig_Spawn")
					elseif self.PickupType == "Armor" then
						_CScript.S089911207579056319704596023498570(self.SndID, "Play_Gpe_ArmorBig_Spawn")
					elseif self.PickupType == "Coin" then
						_CScript.S089911207579056319704596023498570(self.SndID, "Play_Gpe_O2LifeBig_Spawn")
					end
				elseif self.PickupType == "Life" then
					_CScript.S089911207579056319704596023498570(self.SndID, "Play_Gpe_O2LifeSmall_Spawn")
				elseif self.PickupType == "Armor" then
					_CScript.S089911207579056319704596023498570(self.SndID, "Play_Gpe_Armor_Spawn")
				elseif self.PickupType == "Coin" then
					_CScript.S089911207579056319704596023498570(self.SndID, "Play_Gpe_O2LifeSmall_Spawn")
				end

				_EngineFuncs[356](MANOCCLUSOUND, "OcclusionOneShot", self.SndID)

				if self.ShouldDisplayCapsuleDuringCooldown and stateParams and stateParams.FromCooldown then
					_FFILocalFuncs[103](self.SphereMediaIndex, self.IconObjectIdx, false)

					local bubbleTweenData = {
						Time = 1,
						Keys = {
							Scale = {
								0.1,
								1,
								{
									"EaseOutElastic"
								}
							}
						}
					}
					self.BubbleTween = NewTweenPlayer(bubbleTweenData, self, function (subject, keyValueTweenResults)
						subject.IconPulseScale = keyValueTweenResults.Scale
						subject.IsIconMatrixDirty = true
					end)

					self.BubbleTween.Play()
				else
					local bubbleTweenData = {
						Time = 1,
						Keys = {
							Scale = {
								self.CooldownScale,
								1,
								{
									"EaseOutElastic"
								}
							}
						}
					}
					self.BubbleTween = NewTweenPlayer(bubbleTweenData, self, function (subject, keyValueTweenResults)
						local scaleResult = keyValueTweenResults.Scale
						subject.LocalMatrix = _FFILocalFuncs[120](subject.LocalMatrix, Vector4(scaleResult, scaleResult, scaleResult))
						subject.IsGlobalMatrixDirty = true
					end)

					self.BubbleTween.Play()
				end

				_CScript.S059506694240800257508524023498570398425(self.MotionID, true)
			elseif self.BubbleState == 1 then
				if self.IconPulseTween then
					self.IconPulseTween.Play()
				end

				_CScript.S059506694240800257508524023498570398425(self.MotionID, true)

				self.LocalMatrix = _FFILocalFuncs[120](self.LocalMatrix, _FFILocalFuncs[203]())
				self.IsGlobalMatrixDirty = true
			elseif self.BubbleState == 2 then
				self.PickerNetId = stateParams.PickerNetId
				self.PickerPlayerId = stateParams.PickerPlayerId
				self.PickerLua = _EngineFuncs[162](self.PickerNetId)
				local pickingSequenceCounter = 0
				local pickingSequenceDate = _CScript.S09231836102136961342571202349857039()
				local pickingSequenceRemember = PickingSequenceRememberByPlayer[self.PickerNetId]

				if pickingSequenceRemember and pickingSequenceDate - pickingSequenceRemember.Date < 5000 then
					pickingSequenceCounter = pickingSequenceRemember.Counter + 1
				end

				PickingSequenceRememberByPlayer[self.PickerNetId] = {
					Date = pickingSequenceDate,
					Counter = pickingSequenceCounter
				}

				if PID_IsMaster(self.PickerPlayerId) then
					if self.PickupType == "Life" then
						local healInfo = {
							Delay = 500,
							Heal = self.PickupQuantity
						}

						_EngineFuncs[356](self.PickerLua, "OnHeal", healInfo)
					else
						table.insert(self.DelayedPickupEffects, {
							RemainingTime = 0.5,
							PickerLua = self.PickerLua
						})
					end
				end

				if PID_IsRealLocalPlayer(self.PickerPlayerId) then
					if self.IsBig then
						if self.PickupType == "Life" then
							_CScript.S089911207579056319704596023498570(self.SndID, "Play_Mc_Sfx_O2LifeBig_Grab")
						elseif self.PickupType == "Armor" then
							_CScript.S089911207579056319704596023498570(self.SndID, "Play_Mc_Sfx_Armor_Grab")
						elseif self.PickupType == "Coin" then
							_CScript.S089911207579056319704596023498570(self.SndID, "Play_UI_Tuto_PickUpBig_Grab")
						end
					elseif self.PickupType == "Life" then
						_CScript.S090802837791674067141196023498570398(self.SndID, "RTPC_Grab_LifeSmall_Sequence", pickingSequenceCounter)
						_CScript.S089911207579056319704596023498570(self.SndID, "Play_Mc_Sfx_O2LifeSmall_Grab")
					elseif self.PickupType == "Armor" then
						_CScript.S090802837791674067141196023498570398(self.SndID, "RTPC_Grab_LifeSmall_Sequence", pickingSequenceCounter)
						_CScript.S089911207579056319704596023498570(self.SndID, "Play_Mc_Sfx_Armor_Grab_Small")
					elseif self.PickupType == "Coin" then
						_CScript.S090802837791674067141196023498570398(self.SndID, "RTPC_Grab_LifeSmall_Sequence", pickingSequenceCounter)
						_CScript.S089911207579056319704596023498570(self.SndID, "Play_UI_Tuto_PickUp_Grab")
					end
				elseif self.IsBig then
					if self.PickupType == "Life" then
						_CScript.S089911207579056319704596023498570(self.SndID, "Play_Mc_Sfx_O2LifeBig_Grab_3D")
					elseif self.PickupType == "Armor" then
						_CScript.S089911207579056319704596023498570(self.SndID, "Play_Mc_Sfx_ArmorBig_Grab_3D")
					end
				elseif self.PickupType == "Life" then
					_CScript.S090802837791674067141196023498570398(self.SndID, "RTPC_Grab_LifeSmall_Sequence", pickingSequenceCounter)
					_CScript.S089911207579056319704596023498570(self.SndID, "Play_Gpe_O2LifeSmall_Grab3d")
				elseif self.PickupType == "Armor" then
					_CScript.S090802837791674067141196023498570398(self.SndID, "RTPC_Grab_LifeSmall_Sequence", pickingSequenceCounter)
					_CScript.S089911207579056319704596023498570(self.SndID, "Play_Mc_Sfx_ArmorSmall_Grab_3D")
				end

				local bubbleTweenData = {
					Time = 0.2,
					Keys = {
						Scale = {
							1,
							0.1,
							{
								"EaseInBack",
								1
							}
						}
					}
				}
				self.BubbleTween = NewTweenPlayer(bubbleTweenData, self, function (subject, keyValueTweenResults)
					local scaleResult = keyValueTweenResults.Scale
					subject.LocalMatrix = _FFILocalFuncs[120](subject.LocalMatrix, Vector4(scaleResult, scaleResult, scaleResult))
					subject.IsGlobalMatrixDirty = true
				end)

				self.BubbleTween.Play()
				AddTrail(self.PickerLua, self.GlobalMatrix.T)
			elseif self.BubbleState == 3 then
				self.PreviousCooldownStartSessionTime = self.LocalCooldownStartSessionTime

				if self.LocalCooldownEndSessionTime < NetSessionTime then
					self.LocalCooldownStartSessionTime = NetSessionTime
					self.LocalCooldownEndSessionTime = NetSessionTime + self.CooldownDurationInSec * 1000
					NetProxy.BubblesCooldownStartTime[self.BubbleID] = self.LocalCooldownStartSessionTime
					NetProxy.BubblesCooldownEndTime[self.BubbleID] = self.LocalCooldownEndSessionTime
				end

				self.LocalCooldownTime = 0
				self.IsCooldownTweenPlayed = false

				self.SetIsVisible(false)
			elseif self.BubbleState == 4 then
				local bubbleTweenData = {
					Time = 0.2,
					Keys = {
						Scale = {
							1,
							0.1,
							{
								"EaseInBack",
								1
							}
						}
					}
				}
				self.BubbleTween = NewTweenPlayer(bubbleTweenData, self, function (subject, keyValueTweenResults)
					local scaleResult = keyValueTweenResults.Scale
					subject.LocalMatrix = _FFILocalFuncs[120](subject.LocalMatrix, Vector4(scaleResult, scaleResult, scaleResult))
					subject.IsGlobalMatrixDirty = true
				end)

				self.BubbleTween.Play()
			elseif self.BubbleState == -1 then
				self.SetIsVisible(false)
			end
		end
	end

	function self.SetIsVisible(isVisible)
		if self.IsVisible ~= isVisible then
			_FFILocalFuncs[103](self.SphereMediaIndex, self.CapsuleObjectIdx, not isVisible)
			_FFILocalFuncs[103](self.SphereMediaIndex, self.IconObjectIdx, not isVisible)

			self.IsVisible = isVisible
		end
	end

	function self.UpdateDelayedPickupEffect(dt)
		local i = 1

		while i <= #self.DelayedPickupEffects do
			local delayedPickupEffect = self.DelayedPickupEffects[i]

			if delayedPickupEffect.RemainingTime <= 0 then
				if self.PickupType == "Armor" then
					_EngineFuncs[356](delayedPickupEffect.PickerLua, "AddShield", self.PickupQuantity)
				end

				table.remove(self.DelayedPickupEffects, i)
			else
				delayedPickupEffect.RemainingTime = delayedPickupEffect.RemainingTime - dt
				i = i + 1
			end
		end
	end

	function self.UpdateBubbleState(dt)
		if not NetIsMaster then
			self.WantToShow = NetProxy.BubblesWantToShow[self.BubbleID]

			if NetProxy.BubblesCooldownStartTime[self.BubbleID] ~= self.PreviousCooldownStartSessionTime then
				self.LocalCooldownStartSessionTime = NetProxy.BubblesCooldownStartTime[self.BubbleID]
				self.LocalCooldownEndSessionTime = NetProxy.BubblesCooldownEndTime[self.BubbleID]
			end
		end

		self.UpdateDelayedPickupEffect(dt)

		if self.BubbleState == 0 then
			if self.RemainingSleepingFramesCount then
				self.RemainingSleepingFramesCount = self.RemainingSleepingFramesCount - 1

				if self.RemainingSleepingFramesCount == 0 then
					_CScript.S059506694240800257508524023498570398425(self.MotionID, true)

					self.RemainingSleepingFramesCount = nil
				end
			end

			if self.BubbleTween.Update(dt) then
				self.BubbleTween = nil

				self.SetBubbleState(1)
			end
		elseif self.BubbleState == 1 then
			if self.RemainingSleepingFramesCount then
				self.RemainingSleepingFramesCount = self.RemainingSleepingFramesCount - 1

				if self.RemainingSleepingFramesCount == 0 then
					_CScript.S059506694240800257508524023498570398425(self.MotionID, true)

					self.RemainingSleepingFramesCount = nil
				end
			end

			if not self.WantToShow then
				self.SetBubbleState(4)
			end
		elseif self.BubbleState == 2 then
			if self.BubbleTween.Update(dt) then
				self.BubbleTween = nil

				if self.IsOneShot then
					self.Hide()
					self.SetBubbleState(-1)
				else
					self.SetBubbleState(3)
				end
			end
		elseif self.BubbleState == 3 then
			self.LocalCooldownTime = self.LocalCooldownTime + dt

			if self.ShouldDisplayCapsuleDuringCooldown and not self.IsCooldownTweenPlayed then
				if self.BubbleTween then
					if self.BubbleTween.Update(dt) then
						self.BubbleTween = nil
						self.IsCooldownTweenPlayed = true
					end
				elseif self.CooldownTimeToDisplayPositionFeedback < self.LocalCooldownTime then
					self.SetIsVisible(true)
					_FFILocalFuncs[103](self.SphereMediaIndex, self.IconObjectIdx, true)

					local bubbleTweenData = {
						Time = 0.5,
						Keys = {
							Scale = {
								0.1,
								1,
								{
									"EaseInOutCubic"
								}
							}
						}
					}
					self.BubbleTween = NewTweenPlayer(bubbleTweenData, self, function (subject, keyValueTweenResults)
						local scaleResult = keyValueTweenResults.Scale
						subject.LocalMatrix = _FFILocalFuncs[120](subject.LocalMatrix, Vector4(scaleResult, scaleResult, scaleResult))
						subject.IsGlobalMatrixDirty = true
					end)

					self.BubbleTween.Play()
				end
			end

			if not self.WantToShow then
				self.SetBubbleState(-1)
			elseif self.LocalCooldownStartSessionTime <= self.LocalCooldownEndSessionTime and self.LocalCooldownEndSessionTime <= NetSessionTime then
				self.SetBubbleState(0, {
					FromCooldown = true
				})
			end
		elseif self.BubbleState == 4 then
			if self.BubbleTween.Update(dt) then
				self.BubbleTween = nil

				self.SetBubbleState(-1)
			end
		elseif self.BubbleState == -1 and self.WantToShow then
			self.SetBubbleState(1)
		end
	end

	function self.HandlePickingEvent(fromNet, pickerNetId, pickerPlayerId)
		if not fromNet then
			_EngineFuncs[156](-1, this.NetID, "HandlePickingEvent", self.BubbleID, true, pickerNetId, pickerPlayerId)
			TrackingPickup(self.ReferentialMatrix.T, self.BubbleNetID, self.PickupQuantity, pickerPlayerId)
		end

		self.SetBubbleState(2, {
			PickerNetId = pickerNetId,
			PickerPlayerId = pickerPlayerId
		})
	end

	function self.UpdateState(dt)
		self.UpdateBubbleState(dt)

		if self.BubbleState ~= -1 and self.BubbleState ~= 3 then
			if self.BubbleState ~= 0 and self.IconPulseTween then
				self.IconPulseTween.Update(dt)
			end

			if self.RotationSpeed and self.RotationSpeed ~= 0 then
				self.CurrentRotation = self.CurrentRotation + self.RotationSpeed * dt * 0.0174532925
			elseif self.CurrentRotation then
				local rotationTarget = math.pi < math.fmod(self.CurrentRotation, math.pi * 2) and math.pi * 2 or 0
				self.CurrentRotation = DampIIR(self.CurrentRotation, rotationTarget, 0.5, dt)

				if math.abs(rotationTarget - self.CurrentRotation) < 0.01 then
					self.CurrentRotation = nil
				end
			end
		end

		local colorFactor = TonemapFactor

		_FFILocalFuncs[213](self.SphereMediaIndex, self.CapsuleObjectIdx, 0, self.SphereMainColor * colorFactor)
	end

	function self.UpdateMatrix(cameraMatrix)
		if self.BubbleState == -1 then
			return
		end

		if self.IsGlobalMatrixDirty then
			self.GlobalMatrix = self.LocalMatrix * self.ReferentialMatrix
		end

		if self.BubbleState == 3 and self.CooldownTimeToDisplayPositionFeedback < self.LocalCooldownTime then
			local cooldownScale = math.min(math.max(0.05, (self.LocalCooldownTime - self.CooldownTimeToDisplayPositionFeedback) * 2), 1)
			local pos = self.GlobalMatrix.T:Clone()
			local dist = (cameraMatrix.T - pos):Norm()
			local color = self.TextColor:Clone()
			color.w = math.min(math.max(0, (dist - 100) / 250), 1)

			if not self.ShouldDisplayCapsuleDuringCooldown and SpriteTextureMediaIndex then
				pos.w = cooldownScale * 400 / dist

				Draw2DSprite(pos, SpriteTextureMediaIndex, color, true)
			end

			if self.ShouldDisplayCapsuleDuringCooldown and FontMediaIndex then
				local localCameraPos = _FFILocalFuncs[158](self.GlobalMatrix) * cameraMatrix.T
				self.CurrentRotation = math.atan2(localCameraPos.y, localCameraPos.x) + math.pi * 0.5
				self.IsGlobalMatrixDirty = true
				pos.w = cooldownScale * 1000 / dist
				local cooldownTime = NetSessionTime - self.LocalCooldownStartSessionTime
				local cooldownDuration = self.LocalCooldownEndSessionTime - self.LocalCooldownStartSessionTime
				local countdownMS = cooldownDuration - cooldownTime
				local countdown = math.min(math.max(math.ceil(countdownMS * 0.001), 0), self.CooldownDurationInSec)
				pos.z = pos.z - 25
				color = color * color.w

				Draw2DText(pos, string.gsub(self.CountdownSec, "#X", countdown), color, true, Vector4(), FontMediaIndex)

				pos.z = pos.z + 60
				pos.w = pos.w * 0.6

				Draw2DText(pos, self.CountdownText, color, true, Vector4(), FontMediaIndex)
			end
		end

		local cooldownTime = NetSessionTime - self.LocalCooldownStartSessionTime
		local cooldownDuration = self.LocalCooldownEndSessionTime - self.LocalCooldownStartSessionTime

		SetBotInfoNav(LuaThisMediaIndex + self.MotionID * 16384, self.GlobalMatrix.T, 2, tostring(self.PickupType), math.max((cooldownDuration - cooldownTime) / 1000, 0))

		if self.IsVisible and (self.IsIconMatrixDirty or self.IsGlobalMatrixDirty or self.CurrentRotation) then
			local globalMatrix = self.GlobalMatrix * self.BubbleRadius * 2

			if self.CurrentRotation then
				globalMatrix = _FFILocalFuncs[153](globalMatrix, "K", self.CurrentRotation)
			end

			if self.IsGlobalMatrixDirty or self.CurrentRotation then
				_CScript.S08550122798525662615856702349857039842514(self.SphereMediaIndex, self.CapsuleObjectIdx, globalMatrix)
			end

			globalMatrix.T = globalMatrix.T + self.IconPulseTranslation

			_CScript.S08550122798525662615856702349857039842514(self.SphereMediaIndex, self.IconObjectIdx, globalMatrix * self.IconPulseScale * self.IconScale)

			self.IsIconMatrixDirty = false
		end

		self.IsGlobalMatrixDirty = false
	end

	function self.IsReady()
		return true
	end

	return self
end

function PreloadAI(object)
	PreloadTrail()

	if this.SpriteTexturePath then
		SpriteTextureMediaIndex = MEDIA_Preload(this.SpriteTexturePath)
	end

	FontMediaIndex = MEDIA_Preload(Font_ToString(FONTS.PlayerName))

	return MediasToPreload
end

function InitBubblesMeshes(count)
	this.TwoObjects = _CScript.S08081604352425379654006602349857039842514(this.SceneMediaIndex) > 2
	this.CapsuleObjectIdx = {}
	this.IconObjectIdx = {}
	this.CapsuleObjectIdx[1] = 1
	this.IconObjectIdx[1] = 1
	local shaderRef = Shader_Transp

	if this.TwoObjects then
		if this.CapsuleObjectName then
			this.CapsuleObjectIdx[1] = _EngineFuncs[272](this.SceneMediaIndex, this.CapsuleObjectName)
		end

		if this.IconObjectName then
			this.IconObjectIdx[1] = _EngineFuncs[272](this.SceneMediaIndex, this.IconObjectName)
		end
	end

	_FFILocalFuncs[91](this.SceneMediaIndex)

	if this.TwoObjects then
		if count >= 2 then
			local icapsule = _EngineFuncs[393](this.SceneMediaIndex, this.CapsuleObjectIdx[1], count - 1, false)

			for u = 2, count do
				this.CapsuleObjectIdx[u] = icapsule + u - 2
			end

			local iIcon = _EngineFuncs[393](this.SceneMediaIndex, this.IconObjectIdx[1], count - 1, false)

			for u = 2, count do
				this.IconObjectIdx[u] = iIcon + u - 2
			end
		end

		for u = 1, count do
			_CScript.S08620667089072943714790102349857039842514632527(this.SceneMediaIndex, this.CapsuleObjectIdx[u], CustomShader, shaderRef)

			if this.SphereIconColor then
				_FFILocalFuncs[213](this.SceneMediaIndex, this.IconObjectIdx[u], 4, this.SphereIconColor)
			end
		end
	else
		if count >= 2 then
			local icapsule = _EngineFuncs[393](this.SceneMediaIndex, this.CapsuleObjectIdx[1], count, false)

			for u = 2, count do
				this.CapsuleObjectIdx[u] = icapsule + u - 2
				this.IconObjectIdx[u] = this.CapsuleObjectIdx[u]
			end
		end

		for u = 1, count do
			_FFILocalFuncs[105](this.SceneMediaIndex, this.CapsuleObjectIdx[u], 2, 1)
			_CScript.S08620667089072943714790102349857039842514632527(this.SceneMediaIndex, this.CapsuleObjectIdx[u], CustomShader, shaderRef)
		end
	end
end

function InitAI(object)
	this = object
	this.DistanceBeetweenBubbles = this.DistanceBeetweenBubbles or 500
	this.IsDisabledByDefault = this.IsDisabledByDefault
	this.IsOneShot = this.IsOneShot
	this.BubbleData = {
		CooldownDurationInSec = this.CooldownDurationInSec or 5,
		TriggerRadius = this.TriggerRadius or 50,
		BubbleRadius = this.BubbleRadius or 50,
		PickupType = this.PickupType,
		PickupQuantity = this.PickupQuantity,
		IsOneShot = this.IsOneShot,
		NeedPromptOnLastSeconds = this.NeedPromptOnLastSeconds,
		SphereMainColor = this.SphereMainColor or Vector4(1, 1, 1, 1),
		IconScale = this.IconScale,
		SpriteColor = this.SpriteColor,
		RotationSpeedDegBySec = this.RotationSpeedDegBySec,
		IconPulseSize = this.IconPulseSize,
		IconPulseOffset = this.IconPulseOffset,
		IconPulseDurationInSec = this.IconPulseDurationInSec,
		SphereMediaIndex = this.SceneMediaIndex
	}
	this.MotionID = _EngineFuncs[178](this.Matrix, true, nil, nil, 1)

	_EngineFuncs[353](-1, 3, this.MotionID)

	TrailInstances = {}
	BubbleInstances = {}
	TrailPool = {}
	PickingSequenceRememberByPlayer = {}
	LodRadius = 0
	LodCenter = this.Matrix.T:Clone()

	LIB_Init()

	LuaThisMediaIndex = _CScript.S03770792633994897650922102349857039842514()
	NetIsMaster = _CScript.S06640856874094908125333102349857039842(this.NetID)
	NetSessionTime = _CScript.S06610442268839753174928102349857039842()
	NetProxy.BubblesCooldownStartTime = NetProxy.BubblesCooldownStartTime or {}
	NetProxy.BubblesCooldownEndTime = NetProxy.BubblesCooldownEndTime or {}
	NetProxy.BubblesWantToShow = NetProxy.BubblesWantToShow or {}

	_EngineFuncs[377](100, "UpdateAI")
	_EngineFuncs[377](175, "UpdatePostMotion")
	_EngineFuncs[377](201, "OnMapLoaded")
	AddInput("Spline", OnSpline, "reference")
	AddInput("Hide", OnHide)
	AddInput("Show", OnShow)
	OnLuaEnd(function ()
		ClearTrails()
		ClearBubbles()
		_CScript.S0519022455702650213672750234985703984(this.MotionID)
	end)
end

function OnSpline(splineLua)
	this.SplineLua = splineLua
end

function OnMapLoaded()
	local bubbleCount = CountBubbles()

	InitBubblesMeshes(bubbleCount)
	AddBubbles(bubbleCount)
	FillTrailInPool()
end

function OnShow()
	for _, v in ipairs(BubbleInstances) do
		v.Show()
	end
end

function OnHide()
	for _, v in ipairs(BubbleInstances) do
		v.Hide()
	end
end

function UpdateAI()
	STANDBYMEM = #TrailInstances == 0 and StandByThis_Lod(LodCenter, LodRadius) or 0
	NetIsMaster = _CScript.S06640856874094908125333102349857039842(this.NetID)
	NetSessionTime = _CScript.S06610442268839753174928102349857039842()
	this.CurrentDT = _CScript.S0920048163272665575829650234985703984() * 0.001

	LIB_Update()
	UpdateBubblesState(this.CurrentDT)
	UpdateTrailsState(this.CurrentDT)
end

function UpdatePostMotion()
	if STANDBYMEM then
		StandByThis(STANDBYMEM)

		STANDBYMEM = nil
	end

	UpdateBubblesPostMotion()
	UpdateTrailsMatrix()
end

function HandlePickingEvent(bubbleID, fromNet, playerNetId)
	BubbleInstances[bubbleID].HandlePickingEvent(fromNet, playerNetId)
end

function UpdateBubblesState(dt)
	TonemapFactor = 15 * TONEMAP_GetFixedStat()

	for _, v in ipairs(BubbleInstances) do
		v.UpdateState(dt)
	end
end

function UpdateBubblesPostMotion()
	local cameraMatrix = _EngineFuncs[352](this.World, 10)

	for _, v in ipairs(BubbleInstances) do
		v.ResolveOcclusionTest()
		v.UpdateMatrix(cameraMatrix)
	end
end

function CountBubbles()
	if this.SplineLua then
		local splineLength = _EngineFuncs[357](this.SplineLua, "GetSplineMaxLength", 0)
		local bubblesCount = 1 + math.floor(splineLength / this.DistanceBeetweenBubbles)

		return bubblesCount
	else
		return 1
	end
end

function AddBubbles(bubblesCount)
	local isMaster = NetIsMaster

	if this.SplineLua then
		if bubblesCount > 0 then
			local aabbMin, aabbMax = nil

			for i = 1, bubblesCount do
				local referentialMatrix = _EngineFuncs[357](this.SplineLua, "GetSplineMat", (i - 1) * this.DistanceBeetweenBubbles)

				AddBubble(referentialMatrix, true, isMaster)

				if i == 1 then
					aabbMin = referentialMatrix.T:Clone()
					aabbMax = referentialMatrix.T:Clone()
				else
					aabbMin.x = math.min(aabbMin.x, referentialMatrix.T.x)
					aabbMin.y = math.min(aabbMin.y, referentialMatrix.T.y)
					aabbMin.z = math.min(aabbMin.z, referentialMatrix.T.z)
					aabbMax.x = math.max(aabbMax.x, referentialMatrix.T.x)
					aabbMax.y = math.max(aabbMax.y, referentialMatrix.T.y)
					aabbMax.z = math.max(aabbMax.z, referentialMatrix.T.z)
				end
			end

			local aabbSize = aabbMax - aabbMin
			LodRadius = math.max(aabbSize.x, aabbSize.y, aabbSize.z) * 0.5 + this.TriggerRadius
			LodCenter = _FFILocalFuncs[163](aabbMin, aabbMax, 0.5)
		end
	else
		local matrix = Matrix()
		matrix = _FFILocalFuncs[153](matrix, "K", -math.pi * 0.5)
		matrix.T = this.Matrix.T

		AddBubble(matrix, false, isMaster)

		LodRadius = this.TriggerRadius * 2
		LodCenter = matrix.T:Clone()
	end
end

function AddBubble(referentialMatrix, isOnSpline, isMaster)
	local bubbleID = #BubbleInstances + 1

	if bubbleID <= #this.CapsuleObjectIdx then
		this.BubbleData.CapsuleObjectIdx = this.CapsuleObjectIdx[bubbleID]
		this.BubbleData.IconObjectIdx = this.IconObjectIdx[bubbleID]
		this.BubbleData.IsBig = not isOnSpline
		local bubbleInstance = NewBubbleInstance(this.BubbleData)
		bubbleInstance.ReferentialMatrix = referentialMatrix
		bubbleInstance.BubbleID = bubbleID
		bubbleInstance.BubbleNetID = _CScript.S066217942032447147764542023498570398(this.NetName .. ":" .. bubbleID)

		bubbleInstance.Create()

		NetProxy.BubblesCooldownStartTime[bubbleID] = 0
		NetProxy.BubblesCooldownEndTime[bubbleID] = 0
		NetProxy.BubblesWantToShow[bubbleID] = false

		if not this.IsDisabledByDefault then
			bubbleInstance.Show()

			if this.IsInCooldownByDefault and isMaster then
				bubbleInstance.SetBubbleState(3)
			end
		end

		table.insert(BubbleInstances, bubbleInstance)
	end
end

function SetReferentialMatrix(mat, isNet)
	if not isNet then
		_EngineFuncs[156](-1, this.NetID, "SetReferentialMatrix", mat, true)
	end

	for _, v in ipairs(BubbleInstances) do
		v.SetReferentialMatrix(mat)
	end

	this.Matrix = mat
end

function ClearBubbles()
	for _, v in ipairs(BubbleInstances) do
		v.Destroy()
	end

	BubbleInstances = {}
end

function FillTrailInPool()
	local neededTrailInPool = math.min(#BubbleInstances, 4) * 2

	for i = 1, neededTrailInPool do
		local trailInstance = NewTrailInstance({
			Color = this.TrailColor or this.SphereMainColor
		})

		trailInstance.Create()
		table.insert(TrailPool, trailInstance)
	end
end

function PopTrailFromPool()
	if #TrailPool > 0 then
		return table.remove(TrailPool)
	end

	local trailInstance = NewTrailInstance({
		Color = this.TrailColor or this.SphereMainColor
	})

	trailInstance.Create()

	return trailInstance
end

function ReleaseTrailToPool(trailInstance)
	table.insert(TrailPool, trailInstance)
end

function AddTrail(pickerLua, bubblePos)
	if pickerLua then
		local headMatrix = _EngineFuncs[352](pickerLua, 7)

		if headMatrix then
			local trailInstance = PopTrailFromPool()

			trailInstance.Start(bubblePos, pickerLua, headMatrix, false, true)
			table.insert(TrailInstances, trailInstance)

			trailInstance = PopTrailFromPool()

			trailInstance.Start(bubblePos, pickerLua, headMatrix, true, true)
			table.insert(TrailInstances, trailInstance)
		end
	end
end

function ClearTrails()
	for _, v in ipairs(TrailInstances) do
		v.Destroy()
	end

	for _, v in ipairs(TrailPool) do
		v.Destroy()
	end

	TrailInstances = {}
	TrailPool = {}
end

function UpdateTrailsState(dt)
	local i = 1

	while i <= #TrailInstances do
		local trailInstance = TrailInstances[i]

		if trailInstance.IsCompleted then
			trailInstance.Stop()
			ReleaseTrailToPool(trailInstance)
			table.remove(TrailInstances, i)
		else
			trailInstance.UpdateState(dt)

			i = i + 1
		end
	end
end

function UpdateTrailsMatrix()
	for _, v in ipairs(TrailInstances) do
		local headMatrix = _EngineFuncs[352](v.PickerLua, 7)

		if headMatrix then
			v.UpdateMatrix(headMatrix)
		end
	end
end

function DrawEditor()
	if this.SplineLua then
		local splineLength = _EngineFuncs[357](this.SplineLua, "GetSplineMaxLength", 0)
		local bubblesCount = 1 + math.floor(splineLength / this.DistanceBeetweenBubbles)

		for i = 1, bubblesCount do
			local referentialMatrix = _EngineFuncs[357](this.SplineLua, "GetSplineMat", (i - 1) * this.DistanceBeetweenBubbles)

			RenderDebugSphere(referentialMatrix.T, this.BubbleRadius or 50, this.SphereColor or Vector4(1, 0.5, 0, 1))
		end
	end
end

function TrackingPickup(pickuppos, id, qtt, pid)
	TRACK_SendTag("item.pickup", {
		playerPos = pickuppos,
		spawnerId = id,
		itemType = this.PickupType,
		value = qtt,
		pID = pid
	})
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) / (factor + dt)
end
