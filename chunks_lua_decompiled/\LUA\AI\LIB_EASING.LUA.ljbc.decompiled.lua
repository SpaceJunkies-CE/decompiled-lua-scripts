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

function EaseLinear(t, b, c, d)
	return c * t / d + b
end

function EaseInQuad(t, b, c, d)
	return c * math.pow(t / d, 2) + b
end

function EaseOutQuad(t, b, c, d)
	t = t / d

	return -c * t * (t - 2) + b
end

function EaseInOutQuad(t, b, c, d)
	t = t / d * 2

	if t < 1 then
		return c / 2 * math.pow(t, 2) + b
	end

	return -c / 2 * ((t - 1) * (t - 3) - 1) + b
end

function EaseOutInQuad(t, b, c, d)
	if t < d / 2 then
		return EaseOutQuad(t * 2, b, c / 2, d)
	end

	return EaseInQuad(t * 2 - d, b + c / 2, c / 2, d)
end

function EaseInCubic(t, b, c, d)
	return c * math.pow(t / d, 3) + b
end

function EaseOutCubic(t, b, c, d)
	return c * (math.pow(t / d - 1, 3) + 1) + b
end

function EaseInOutCubic(t, b, c, d)
	t = t / d * 2

	if t < 1 then
		return c / 2 * t * t * t + b
	end

	t = t - 2

	return c / 2 * (t * t * t + 2) + b
end

function EaseOutInCubic(t, b, c, d)
	if t < d / 2 then
		return EaseOutCubic(t * 2, b, c / 2, d)
	end

	return EaseInCubic(t * 2 - d, b + c / 2, c / 2, d)
end

function EaseInQuart(t, b, c, d)
	return c * math.pow(t / d, 4) + b
end

function EaseOutQuart(t, b, c, d)
	return -c * (math.pow(t / d - 1, 4) - 1) + b
end

function EaseInOutQuart(t, b, c, d)
	t = t / d * 2

	if t < 1 then
		return c / 2 * math.pow(t, 4) + b
	end

	return -c / 2 * (math.pow(t - 2, 4) - 2) + b
end

function EaseOutInQuart(t, b, c, d)
	if t < d / 2 then
		return EaseOutQuart(t * 2, b, c / 2, d)
	end

	return EaseInQuart(t * 2 - d, b + c / 2, c / 2, d)
end

function EaseInQuint(t, b, c, d)
	return c * math.pow(t / d, 5) + b
end

function EaseOutQuint(t, b, c, d)
	return c * (math.pow(t / d - 1, 5) + 1) + b
end

function EaseInOutQuint(t, b, c, d)
	t = t / d * 2

	if t < 1 then
		return c / 2 * math.pow(t, 5) + b
	end

	return c / 2 * (math.pow(t - 2, 5) + 2) + b
end

function EaseOutInQuint(t, b, c, d)
	if t < d / 2 then
		return EaseOutQuint(t * 2, b, c / 2, d)
	end

	return EaseInQuint(t * 2 - d, b + c / 2, c / 2, d)
end

function EaseInSine(t, b, c, d)
	return -c * math.cos(t / d * math.pi / 2) + c + b
end

function EaseOutSine(t, b, c, d)
	return c * math.sin(t / d * math.pi / 2) + b
end

function EaseInOutSine(t, b, c, d)
	return -c / 2 * (math.cos(math.pi * t / d) - 1) + b
end

function EaseOutInSine(t, b, c, d)
	if t < d / 2 then
		return EaseOutSine(t * 2, b, c / 2, d)
	end

	return EaseInSine(t * 2 - d, b + c / 2, c / 2, d)
end

function EaseInExpo(t, b, c, d)
	if t == 0 then
		return b
	end

	return c * math.pow(2, 10 * (t / d - 1)) + b - c * 0.001
end

function EaseOutExpo(t, b, c, d)
	if t == d then
		return b + c
	end

	return c * 1.001 * (-math.pow(2, -10 * t / d) + 1) + b
end

function EaseInOutExpo(t, b, c, d)
	if t == 0 then
		return b
	end

	if t == d then
		return b + c
	end

	t = t / d * 2

	if t < 1 then
		return c / 2 * math.pow(2, 10 * (t - 1)) + b - c * 0.0005
	end

	return c / 2 * 1.0005 * (-math.pow(2, -10 * (t - 1)) + 2) + b
end

function EaseOutInExpo(t, b, c, d)
	if t < d / 2 then
		return EaseOutExpo(t * 2, b, c / 2, d)
	end

	return EaseInExpo(t * 2 - d, b + c / 2, c / 2, d)
end

function EaseInCirc(t, b, c, d)
	return -c * (math.sqrt(1 - math.pow(t / d, 2)) - 1) + b
end

function EaseOutCirc(t, b, c, d)
	return c * math.sqrt(1 - math.pow(t / d - 1, 2)) + b
end

function EaseInOutCirc(t, b, c, d)
	t = t / d * 2

	if t < 1 then
		return -c / 2 * (math.sqrt(1 - t * t) - 1) + b
	end

	t = t - 2

	return c / 2 * (math.sqrt(1 - t * t) + 1) + b
end

function EaseOutInCirc(t, b, c, d)
	if t < d / 2 then
		return EaseOutCirc(t * 2, b, c / 2, d)
	end

	return EaseInCirc(t * 2 - d, b + c / 2, c / 2, d)
end

function EaseCalculatePAS(p, a, c, d)
	a = a or 0
	p = p or d * 0.3

	if a < math.abs(c) then
		return p, c, p / 4
	end

	return p, a, p / (2 * math.pi) * math.asin(c / a)
end

function EaseInElastic(t, b, c, d, a, p)
	local s = nil

	if t == 0 then
		return b
	end

	t = t / d

	if t == 1 then
		return b + c
	end

	p, a, s = EaseCalculatePAS(p, a, c, d)
	t = t - 1

	return -(a * math.pow(2, 10 * t) * math.sin((t * d - s) * 2 * math.pi / p)) + b
end

function EaseOutElastic(t, b, c, d, a, p)
	local s = nil

	if t == 0 then
		return b
	end

	t = t / d

	if t == 1 then
		return b + c
	end

	p, a, s = EaseCalculatePAS(p, a, c, d)

	return a * math.pow(2, -10 * t) * math.sin((t * d - s) * 2 * math.pi / p) + c + b
end

function EaseInOutElastic(t, b, c, d, a, p)
	local s = nil

	if t == 0 then
		return b
	end

	t = t / d * 2

	if t == 2 then
		return b + c
	end

	p, a, s = EaseCalculatePAS(p, a, c, d)
	t = t - 1

	if t < 0 then
		return -0.5 * a * math.pow(2, 10 * t) * math.sin((t * d - s) * 2 * math.pi / p) + b
	end

	return a * math.pow(2, -10 * t) * math.sin((t * d - s) * 2 * math.pi / p) * 0.5 + c + b
end

function EaseOutInElastic(t, b, c, d, a, p)
	if t < d / 2 then
		return EaseOutElastic(t * 2, b, c / 2, d, a, p)
	end

	return EaseInElastic(t * 2 - d, b + c / 2, c / 2, d, a, p)
end

function EaseInBack(t, b, c, d, s)
	s = s or 1.70158
	t = t / d

	return c * t * t * ((s + 1) * t - s) + b
end

function EaseOutBack(t, b, c, d, s)
	s = s or 1.70158
	t = t / d - 1

	return c * (t * t * ((s + 1) * t + s) + 1) + b
end

function EaseInOutBack(t, b, c, d, s)
	s = (s or 1.70158) * 1.525
	t = t / d * 2

	if t < 1 then
		return c / 2 * t * t * ((s + 1) * t - s) + b
	end

	t = t - 2

	return c / 2 * (t * t * ((s + 1) * t + s) + 2) + b
end

function EaseOutInBack(t, b, c, d, s)
	if t < d / 2 then
		return EaseOutBack(t * 2, b, c / 2, d, s)
	end

	return EaseInBack(t * 2 - d, b + c / 2, c / 2, d, s)
end

function EaseOutBounce(t, b, c, d)
	t = t / d

	if t < 0.36363636363636365 then
		return c * 7.5625 * t * t + b
	end

	if t < 0.7272727272727273 then
		t = t - 0.5454545454545454

		return c * (7.5625 * t * t + 0.75) + b
	elseif t < 0.9090909090909091 then
		t = t - 0.8181818181818182

		return c * (7.5625 * t * t + 0.9375) + b
	end

	t = t - 0.9545454545454546

	return c * (7.5625 * t * t + 0.984375) + b
end

function EaseInBounce(t, b, c, d)
	return c - EaseOutBounce(d - t, 0, c, d) + b
end

function EaseInOutBounce(t, b, c, d)
	if t < d / 2 then
		return EaseInBounce(t * 2, 0, c, d) * 0.5 + b
	end

	return EaseOutBounce(t * 2 - d, 0, c, d) * 0.5 + c * 0.5 + b
end

function EaseOutInBounce(t, b, c, d)
	if t < d / 2 then
		return EaseOutBounce(t * 2, b, c / 2, d)
	end

	return EaseInBounce(t * 2 - d, b + c / 2, c / 2, d)
end

function EaseSinusoid(t, b, c, d, a, o)
	local angle = t * math.pi * 2 / d
	local amplitude = math.sin(angle) * a
	local timeOffset = o or 0

	return c * (t + timeOffset) / d + b + amplitude
end

function EaseOnePulse(t, b, c, d, a, p)
	p = p or d * 0.25
	local v = c * t / d

	if t < p then
		return v + EaseOutCubic(t, b, a, p)
	end

	return v + EaseOutCubic(t - p, b + a, -a, d - p)
end

function DampIIR(src, dst, factor, dt)
	if factor + dt == 0 then
		return dst
	end

	return (src * factor + dst * dt) / (factor + dt)
end

function NewTweenPlayer(data, subject, onUpdateFunction, onTagFunction, onCompletedFunction)
	local self = {
		Type = data.Type or "Simple",
		IsLoop = data.Loop,
		ElementPath = data.Element,
		TagsList = data.Tags,
		TagsEndList = data.TagsEnd,
		Subject = subject,
		SubjectElement = subject,
		OnUpdateCb = onUpdateFunction,
		OnCompletedCb = onCompletedFunction,
		OnTagCb = onTagFunction,
		Duration = 0,
		SubTweens = {},
		State = 0,
		Time = 0,
		IsReverse = false,
		IsCompleted = false,
		KeyValueTweenResults = {}
	}

	if self.Type == "Simple" then
		self.Duration = data.Time
		self.InstructionsList = {}

		FillInstructionsListFromKeysData(data.Keys, self.InstructionsList)

		function self.SetTimeInternal(time)
			local keyValueTweenResults = {}

			GetKeyValueTweenResultsAtTime(self.InstructionsList, self.Duration, time, keyValueTweenResults)

			if self.OnUpdateCb then
				self.OnUpdateCb(self.SubjectElement, keyValueTweenResults, self)
			end

			self.KeyValueTweenResults = keyValueTweenResults
		end
	elseif self.Type == "Multiple" then
		if data.Tweens and #data.Tweens > 0 then
			for _, v in pairs(data.Tweens) do
				local tweenPlayer = NewTweenPlayer(v, subject, self.OnUpdateCb, self.OnTagCb)

				table.insert(self.SubTweens, tweenPlayer)

				self.Duration = math.max(tweenPlayer.Duration, self.Duration)
			end
		end

		function self.SetTimeInternal(time)
			for _, v in pairs(self.SubTweens) do
				if time <= v.Duration or v.State ~= 0 then
					v.SetTime(time)
				end
			end
		end
	elseif self.Type == "Sequence" then
		self.SubTweensTimeRange = {}
		self.InstructionIndex = nil

		if data.Tweens and #data.Tweens > 0 then
			for _, v in pairs(data.Tweens) do
				local tweenPlayer = NewTweenPlayer(v, subject, self.OnUpdateCb, self.OnTagCb)

				table.insert(self.SubTweens, tweenPlayer)
				table.insert(self.SubTweensTimeRange, {
					self.Duration,
					self.Duration + tweenPlayer.Duration
				})

				self.Duration = self.Duration + tweenPlayer.Duration
			end
		end

		function self.SetTimeInternal(time)
			if #self.SubTweens > 0 then
				self.InstructionIndex = self.InstructionIndex or 1
				local newInstructionIndex = 1

				for k, v in ipairs(self.SubTweensTimeRange) do
					if v[1] < time and time <= v[2] then
						newInstructionIndex = k
					end
				end

				if newInstructionIndex == self.InstructionIndex then
					local subTween = self.SubTweens[newInstructionIndex]
					local subTweenTimeRange = self.SubTweensTimeRange[newInstructionIndex]

					subTween.SetTime(time - subTweenTimeRange[1])
				elseif newInstructionIndex < self.InstructionIndex then
					for i = self.InstructionIndex, newInstructionIndex, -1 do
						local subTween = self.SubTweens[i]
						local subTweenTimeRange = self.SubTweensTimeRange[i]

						subTween.SetTime(time - subTweenTimeRange[1])
					end
				elseif self.InstructionIndex < newInstructionIndex then
					for i = self.InstructionIndex, newInstructionIndex do
						local subTween = self.SubTweens[i]
						local subTweenTimeRange = self.SubTweensTimeRange[i]

						subTween.SetTime(time - subTweenTimeRange[1])
					end
				end

				self.InstructionIndex = newInstructionIndex
			end
		end
	end

	function self.SetTime(time)
		if self.State == 0 then
			self.Pause()
		end

		if self.IsLoop then
			if time < 0 or self.Duration < time then
				time = math.fmod(time, self.Duration)

				if time < 0 then
					time = time + self.Duration
				end
			end
		else
			time = math.min(math.max(0, time), self.Duration)
		end

		if time ~= self.Time or time == self.Duration and not self.IsCompleted then
			self.SetTimeInternal(time)

			self.Time = time

			if not self.IsLoop then
				local isCompleted = false

				if time <= 0 and self.IsReverse then
					isCompleted = true
				elseif self.Duration <= time and not self.IsReverse then
					isCompleted = true
				end

				if self.IsCompleted ~= isCompleted then
					self.IsCompleted = isCompleted

					if isCompleted then
						self.Stop()

						if self.TagsEndList and self.OnTagCb and not self.IsReverse then
							self.OnTagCb(self.SubjectElement, self.TagsEndList, self)
						end

						if self.OnCompletedCb then
							self.OnCompletedCb(self.SubjectElement, self.IsReverse)
						end
					end
				end
			end
		end
	end

	function self.Update(dt)
		if self.State == 1 then
			if self.IsReverse then
				self.SetTime(self.Time - dt)
			else
				self.SetTime(self.Time + dt)
			end
		end

		return self.IsCompleted
	end

	function self.Play()
		self.Reset()

		if self.TagsList and self.OnTagCb then
			self.OnTagCb(self.SubjectElement, self.TagsList, self)
		end

		self.SetTimeInternal(self.Time)

		self.State = 1
	end

	function self.Resume()
		if self.State == 0 then
			if self.TagsList and self.OnTagCb then
				self.OnTagCb(self.SubjectElement, self.TagsList, self)
			end

			self.SetTimeInternal(self.Time)

			self.State = 1
		elseif self.State == 2 then
			self.State = 1
		end
	end

	function self.Pause()
		if self.State == 0 then
			self.Reset()

			if self.TagsList and self.OnTagCb then
				self.OnTagCb(self.SubjectElement, self.TagsList, self)
			end

			self.SetTimeInternal(self.Time)

			self.State = 2
		elseif self.State == 1 then
			self.State = 2
		end
	end

	function self.Stop()
		if self.State ~= 0 then
			for _, v in pairs(self.SubTweens) do
				v.Stop()
			end

			self.State = 0
		end
	end

	function self.Reset()
		self.Stop()

		self.Time = 0
		self.InstructionIndex = nil
		self.IsCompleted = false
		self.KeyValueTweenResults = {}

		for _, v in pairs(self.SubTweens) do
			v.Reset()
		end
	end

	function self.SetReverse(isReverse)
		if isReverse ~= self.IsReverse then
			self.IsReverse = isReverse
			self.IsCompleted = false

			for _, v in pairs(self.SubTweens) do
				v.SetReverse(isReverse)
			end
		end
	end

	function self.GetInstruction(keyName, elementPath)
		if self.InstructionsList and (self.ElementPath == elementPath or elementPath == nil and self.SubjectElement == self.Subject) then
			for _, v in pairs(self.InstructionsList) do
				if v.Key == keyName then
					return v, self
				end
			end
		end

		for _, v in pairs(self.SubTweens) do
			local instruction, tween = v.GetInstruction(keyName, elementPath)

			if instruction then
				return instruction, tween
			end
		end

		return nil, nil
	end

	function self.ProcessSubjectElement(getSubjectElementFunction)
		if self.ElementPath then
			self.SubjectElement = getSubjectElementFunction(self.Subject, self.ElementPath)
		end

		for _, v in pairs(self.SubTweens) do
			if not v.ElementPath then
				v.ElementPath = self.ElementPath
			end

			v.ProcessSubjectElement(getSubjectElementFunction)
		end
	end

	function self.SetRatio(ratio)
		self.SetTime(ratio * self.Duration)
	end

	function self.GetCurrentRatio()
		return self.Duration ~= 0 and self.Time / self.Duration or 1
	end

	function self.GetRemainingRatio()
		return self.Duration ~= 0 and 1 - self.Time / self.Duration or 0
	end

	function self.GetCurrentTime()
		return self.Time
	end

	function self.GetRemainingTime()
		return self.Duration - self.Time
	end

	function self.IsPlayingOrPaused()
		return self.State ~= 0
	end

	return self
end

function GetKeyValueTweenResultsAtTime(instructionsList, tweenDuration, time, keyValueTweenResults)
	if tweenDuration < time then
		for _, v in ipairs(instructionsList) do
			keyValueTweenResults[v.Key] = v.Begin + v.Change
		end
	elseif time > 0 then
		for _, v in ipairs(instructionsList) do
			keyValueTweenResults[v.Key] = v.Easing(time, v.Begin, v.Change, tweenDuration)
		end
	else
		for _, v in ipairs(instructionsList) do
			keyValueTweenResults[v.Key] = v.Begin
		end
	end
end

function FillInstructionsListFromKeysData(keysData, instructionsList)
	if keysData then
		for k, v in pairs(keysData) do
			local begin = v[1]
			local change = v[2] - v[1]
			local easingFunction = nil

			if #v < 3 then
				easingFunction = _G.EaseLinear
			else
				local easingType = v[3]

				if easingType == nil or #easingType == 0 then
					easingFunction = _G.EaseLinear
				elseif #easingType == 1 then
					easingFunction = _G[easingType[1]]
				else
					local paramsTable = {}

					for i = 2, #easingType do
						table.insert(paramsTable, easingType[i])
					end

					function easingFunction(t, b, c, d)
						return _G[easingType[1]](t, b, c, d, unpack(paramsTable))
					end
				end
			end

			table.insert(instructionsList, {
				Key = k,
				Begin = begin,
				Change = change,
				Easing = easingFunction
			})
		end
	end
end
