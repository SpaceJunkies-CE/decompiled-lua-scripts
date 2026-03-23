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

local bandCount = 290
local spectrum = {}
local spectrumPrev = {}
local spectrumPrev2 = {}
local spectrumNoCut = {}
local spectrumNoCutPrev = {}
local spectrumNoCutPrev2 = {}
local maxValue = nil
local maxValuePrev = 0
local maxValueSpeed = nil
local minIntensity = 1.5
local decaySpeed = -60
local audioDataIsRelevant, audioDataIsRelevantPrev, inputIsNoise = nil
local cutOffX = 8
local cutOffY = 6
local inputPeaks = {}
local inputPeakDistAvg = 0
local inputPeakDistVar = nil
local inputData = {}
local inputDataVel = {}
local inputDataNoCut = {}
local spectrumShape = {}
local spectrumShapeNoCut = {}
local spectrumShapeNoCutDer = {}
local targetParamIntensity = 0
local targetParamIntensitySpeed = 0
local paramIntensitySpeed = 0
local paramIntensitySpeedPrev = 0
local timeToIntensityUpdate = 0
local intensityUpdatePeriod = 0.05
local MinAnimationIntensity = 0.6
local MinParamIntensity = -25
local IntensityDBRange = 20
local IntensityDBSpeed = 12
local NoIntensityDBSpeed = 8
local instantVowelConsonant = false
local minVowelConsonant = 0
local consonantMuteTime = 0
local consonantDuration = 0
local lastValidParamVowelCons = 0
local alreadySayingFSH = false
local alreadySayingM = false
local vowelConsSpeed = 0
local paramAOUSpeed = 8
local paramAOUMaxSpeed = 5
local paramAEISpeed = 8
local paramAEIMaxSpeed = 5
local minAOUBlockWidth = 20
local maxAOUBlockWidth = 60
local minAOUBlockValueMinInt = 0.3
local minAOUBlockValueMaxInt = 0.4
local AOUBlockConfWidth = 5
local maxAEBlockWidth = 36
local maxEIBlockWidth = 7
local minAEIBlockValueMinInt = 0.3
local minAEIBlockValueMaxInt = 0.4
local AEIBlockConfWidth = 1
local deepBlockWidth = 0
local deepBlockWidthJitterThres = 0
local output = {
	paramExpression = 0,
	paramVowelCons = 0,
	paramIntensity = 0,
	paramAOUHidden = 0,
	paramAOU = 0,
	paramConsonant = 0,
	paramAEI = 0,
	paramAEIHidden = 0
}

function lerp(a, b, t)
	return a + (b - a) * t
end

function clamp(value, min, max)
	return math.min(max, math.max(min, value))
end

function initTable(Table)
	for i = 1, bandCount do
		Table[i] = 0
	end
end

initTable(inputData)

function interpolate(p0, p1, p2, p3, t)
	return 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t * t * t)
end

function buildShape(From, To, Interval, Data)
	local gap = Interval
	local lastPoint = 1
	local accumVal = 0
	local points = {}
	local pointsRaw = {}

	for i = From, To do
		accumVal = math.max(Data[i], accumVal)

		if Interval <= gap then
			table.insert(pointsRaw, Vector2(math.max(i - math.floor(Interval / 2), From), accumVal))

			lastPoint = i
			accumVal = 0
		end

		gap = i - lastPoint
	end

	if #pointsRaw > 0 then
		for i = 1, #pointsRaw do
			local p0 = pointsRaw[math.max(i - 1, 1)]
			local p1 = pointsRaw[math.max(i, 1)]
			local p2 = pointsRaw[math.min(i + 1, #pointsRaw)]
			local p3 = pointsRaw[math.min(i + 2, #pointsRaw)]

			table.insert(points, _EngineFuncs[366](p0, p1, p2, p3, 0))
			table.insert(points, _EngineFuncs[366](p0, p1, p2, p3, 0.25))
			table.insert(points, _EngineFuncs[366](p0, p1, p2, p3, 0.5))
			table.insert(points, _EngineFuncs[366](p0, p1, p2, p3, 0.75))
		end
	end

	return points
end

function derivative(Source)
	local points = {
		Vector2(Source[1].x, 0)
	}

	for i = 2, #Source do
		local delta = Source[i].y - Source[i - 1].y
		points[i] = Vector2(Source[i].x, delta)
	end

	return points
end

function getNewBlock()
	return {
		maxValue = -1000000000,
		minValue = 100000000,
		sumValue = 0,
		sumValueSqr = 0
	}
end

function closeBlock(Block, To, BlockWidth)
	Block.to = To
	Block.from = To - (BlockWidth - 1)
	Block.avgValue = Block.sumValue / BlockWidth
end

function shapeGetBlocksFromData(Data, From, To, MinValue, MaxValue, GapWidth)
	local blocks = {}
	local curBlockWidth = 0
	local gapLength = 0
	local clampValue = 0

	if MinValue >= 0 and MaxValue >= 0 then
		clampValue = MinValue
	elseif MinValue < 0 and MaxValue < 0 then
		clampValue = MaxValue
	end

	local curBlock = getNewBlock()

	for i = From, To do
		local value = Data[i]

		if MinValue <= value then
			if curBlock.maxValue < value then
				curBlock.maxValue = value
				curBlock.maxIdx = i
			end

			if value < curBlock.minValue then
				curBlock.minValue = value
				curBlock.minIdx = i
			end

			local addVal = math.min(value - clampValue, MaxValue)
			curBlock.sumValue = curBlock.sumValue + addVal
			curBlock.sumValueSqr = curBlock.sumValueSqr + addVal * addVal
			gapLength = 0
			curBlockWidth = curBlockWidth + 1
		else
			gapLength = gapLength + 1

			if curBlockWidth > 0 then
				curBlockWidth = curBlockWidth + 1
			end

			if gapLength == GapWidth and gapLength < curBlockWidth then
				closeBlock(curBlock, i - gapLength, curBlockWidth - gapLength)
				table.insert(blocks, curBlock)

				curBlockWidth = 0
				gapLength = 0
				curBlock = getNewBlock()
			end
		end
	end

	if curBlockWidth > 0 then
		closeBlock(curBlock, To - gapLength, curBlockWidth - gapLength)
		table.insert(blocks, curBlock)
	end

	return blocks
end

function shapeGetBlocks(Source, From, To, MinValue, MaxValue, GapWidth)
	local blocks = {}
	local curBlockWidth = 0
	local gapLength = 0
	local clampValue = 0

	if MinValue >= 0 and MaxValue >= 0 then
		clampValue = MinValue
	elseif MinValue < 0 and MaxValue < 0 then
		clampValue = MaxValue
	end

	local curBlock = getNewBlock()

	for i = 1, #Source do
		if To < Source[i].x then
			break
		end

		if From <= Source[i].x then
			local value = Source[i].y

			if MinValue <= value then
				if curBlock.maxValue < value then
					curBlock.maxValue = value
					curBlock.maxIdx = i
				end

				if value < curBlock.minValue then
					curBlock.minValue = value
					curBlock.maxIdx = i
				end

				local addVal = math.min(value - clampValue, MaxValue)
				curBlock.sumValue = curBlock.sumValue + addVal
				curBlock.sumValueSqr = curBlock.sumValue + addVal * addVal
				gapLength = 0
				curBlockWidth = curBlockWidth + 1
			else
				gapLength = gapLength + 1

				if curBlockWidth > 0 then
					curBlockWidth = curBlockWidth + 1
				end

				if gapLength == GapWidth and gapLength < curBlockWidth then
					closeBlock(curBlock, i - gapLength, curBlockWidth - gapLength)
					table.insert(blocks, curBlock)

					curBlockWidth = 0
					gapLength = 0
					curBlock = getNewBlock()
				end
			end
		end
	end

	if curBlockWidth > 0 then
		closeBlock(curBlock, To - gapLength, curBlockWidth - gapLength)
		table.insert(blocks, curBlock)
	end

	return blocks
end

local cutoffCurvePts = {
	Vector2(0, 1),
	Vector2(0.487, 1),
	Vector2(0.511, 0.647),
	Vector2(0.6, 0.615),
	Vector2(0.653, 0.581),
	Vector2(0.7, 0.55),
	Vector2(1, 0.24)
}

function cutoffCurve(value)
	for i, v in ipairs(cutoffCurvePts) do
		if value < v.x then
			if i == 1 then
				return cutoffCurvePts[1].y
			else
				local u = cutoffCurvePts[i - 1]

				return lerp(u.y, v.y, (value - u.x) / (v.x - u.x))
			end
		end
	end

	return 0
end

function normalizeAudioData(Norm)
	maxValue = minIntensity
	local realMaxValue = 0

	for i = 1, bandCount do
		maxValue = math.max(spectrum[i], maxValue)
		realMaxValue = math.max(spectrum[i], realMaxValue)
	end

	maxValueSpeed = (maxValue - maxValuePrev) * 1000 / _CScript.S0920048163272665575829650234985703984()
	maxValuePrev = maxValue
	audioDataIsRelevant = maxValue > minIntensity and maxValueSpeed >= decaySpeed
	local cf = cutoffCurve(maxValue / cutOffX) * cutOffY
	local offset = math.max(maxValue - cf, 0)
	local maxAfterCutOff = maxValue - offset

	for i = 1, bandCount do
		spectrumNoCut[i] = math.max(spectrum[i], 0) * Norm / maxValue
		spectrum[i] = spectrum[i] - offset
		spectrum[i] = spectrum[i] * Norm / maxAfterCutOff
	end

	if audioDataIsRelevant and not audioDataIsRelevantPrev then
		minIntensity = minIntensity - 0.5
	elseif not audioDataIsRelevant and audioDataIsRelevantPrev then
		minIntensity = minIntensity + 0.5
	end
end

function updateAudioData(ImageFile)
	local sp = _EngineFuncs[11](ImageFile)
	local samples = _EngineFuncs[10](ImageFile)
	local max = 0

	for i = 1, #samples do
		max = math.max(max, samples[i])
	end

	for i = 1, bandCount do
		spectrumPrev2[i] = spectrumPrev[i]
		spectrumPrev[i] = spectrum[i]
		spectrumNoCutPrev2[i] = spectrumNoCutPrev[i]
		spectrumNoCutPrev[i] = spectrumNoCut[i]
		spectrum[i] = math.max(9 + math.log(sp.Amplitudes[i]), 0)
	end

	_EngineFuncs[7](ImageFile, 2000)
	normalizeAudioData(1)

	return sp
end

function updateInputPeaks()
	inputPeaks = {}
	local prevPeakX = 0
	local peakDistancesOcurrences = {}

	initTable(peakDistancesOcurrences)

	for i = 2, bandCount - 1 do
		local isPeak = inputData[i - 1] < inputData[i] and inputData[i + 1] < inputData[i]

		if isPeak then
			table.insert(inputPeaks, Vector2(i, inputData[i]))

			if inputData[i] > 0.075 then
				local dist = i - prevPeakX
				peakDistancesOcurrences[dist] = peakDistancesOcurrences[dist] + 1
				prevPeakX = i
			end
		end
	end

	local maxCount = 0
	local numOcurrences = 0

	for i = 1, 20 do
		if maxCount < peakDistancesOcurrences[i] then
			maxCount = peakDistancesOcurrences[i]
			inputPeakDistAvg = i
		end

		numOcurrences = numOcurrences + peakDistancesOcurrences[i]
	end

	table.insert(inputPeaks, Vector2(bandCount, 0))

	inputPeakDistVar = 0

	for i = 1, 20 do
		local delta = math.abs(i - inputPeakDistAvg)
		inputPeakDistVar = inputPeakDistVar + delta * peakDistancesOcurrences[i]
	end

	inputPeakDistVar = inputPeakDistVar / numOcurrences

	if #spectrumShapeNoCut > 0 then
		local bass = shapeGetBlocks(spectrumShapeNoCut, 11, 31, 0, 1, 10000)
		local rest = shapeGetBlocksFromData(inputData, 61, bandCount, 0, 1, 10000)

		if not inputIsNoise then
			inputIsNoise = (#bass == 0 or bass[1].sumValue < 7) and #rest > 0 and rest[1].sumValue > 10
		else
			inputIsNoise = (#bass == 0 or bass[1].sumValue < 12) and #rest > 0 and rest[1].sumValue > 5
		end
	else
		inputIsNoise = false
	end
end

function updateInputData()
	local inputAvg = 0
	local inputVariance = 0
	local inputMax = 0
	local inputVelAvg = 0

	for i = 1, bandCount do
		local newValue = math.max(spectrum[i], 0)
		local deltaVal = newValue - inputData[i]

		if math.abs(deltaVal) > 0.001 or newValue <= 0.001 then
			inputDataVel[i] = deltaVal * 1000 / _CScript.S0920048163272665575829650234985703984()
		else
			inputDataVel[i] = 0
		end

		inputData[i] = newValue
		inputAvg = inputAvg + newValue
		inputVelAvg = inputVelAvg + math.abs(inputDataVel[i])
		inputMax = math.max(inputMax, newValue)
		inputDataNoCut[i] = math.max(spectrumNoCut[i], 0)
	end

	spectrumShape = buildShape(1, bandCount, 4, inputData)
	spectrumShapeNoCut = buildShape(1, bandCount, 4, inputDataNoCut)
	spectrumShapeNoCutDer = derivative(spectrumShapeNoCut)
end

function intensityFilterCurve(value)
	return value >= 0.125 and 1 or value^4 * 4096
end

function updateIntensity(ImageFile)
	paramIntensitySpeedPrev = paramIntensitySpeed
	timeToIntensityUpdate = timeToIntensityUpdate - _CScript.S0920048163272665575829650234985703984() / 1000

	if timeToIntensityUpdate <= 0 then
		if audioDataIsRelevant or inputIsNoise then
			timeToIntensityUpdate = timeToIntensityUpdate + intensityUpdatePeriod
			local outputSamples = _EngineFuncs[10](ImageFile)
			local tempIntensity = 0

			for i, v in ipairs(outputSamples) do
				tempIntensity = tempIntensity + v * v
			end

			if tempIntensity > 0.01 then
				tempIntensity = 20 * math.log(math.sqrt(tempIntensity / #outputSamples) / 0.1)
			else
				tempIntensity = MinParamIntensity
			end

			targetParamIntensity = math.max(clamp((tempIntensity - MinParamIntensity) / IntensityDBRange, 0, 1), MinAnimationIntensity)
			targetParamIntensitySpeed = IntensityDBSpeed
		else
			targetParamIntensity = 0
			targetParamIntensitySpeed = NoIntensityDBSpeed
		end
	end

	local delta = targetParamIntensity - output.paramIntensity
	local intensityDelta = delta * intensityFilterCurve(math.abs(delta))
	paramIntensitySpeed = intensityDelta * 1000 / _CScript.S0920048163272665575829650234985703984()

	if paramIntensitySpeedPrev >= 0 ~= (paramIntensitySpeed >= 0) then
		paramIntensitySpeed = paramIntensitySpeed * 0.001
	end

	output.paramIntensity = lerp(output.paramIntensity, output.paramIntensity + paramIntensitySpeed * _CScript.S0920048163272665575829650234985703984() / 1000, _CScript.S0920048163272665575829650234985703984() * targetParamIntensitySpeed / 1000)
end

function updateFSHParam()
	local result = false
	local blocksFV = shapeGetBlocksFromData(inputData, 31, 100, 0, 1.01, 10000)
	local blocksHi = shapeGetBlocksFromData(inputData, 151, bandCount, 0.01, 1.01, 10000)
	local blocksLo = shapeGetBlocksFromData(inputData, 31, 151, 0.03, 1.01, 10000)
	local FV = 0.33333334
	local S = 0.6666667
	local SH = 1
	local newParamConsonant = output.paramConsonant
	local defaultResult = false

	if not audioDataIsRelevant then
		defaultResult = instantVowelConsonant
	end

	if inputIsNoise then
		vowelConsSpeed = 18

		if #blocksLo > 0 and (#blocksHi > 0 or instantVowelConsonant) then
			result = true

			if blocksLo[1].from < 36 then
				newParamConsonant = FV
			elseif blocksLo[1].from < 81 then
				newParamConsonant = SH
			else
				newParamConsonant = S
			end
		else
			result = defaultResult
			vowelConsSpeed = 18
		end
	end

	return result, newParamConsonant
end

function filterCurve(value)
	value = value / 0.16

	return value >= 1 and 1 or value * value * (3 - 2 * value)
end

function updateConsonantParams()
	local newParamConsonant = output.paramConsonant
	local instantVowelConsonantPrev = instantVowelConsonant
	local consonantChangeSpeed = 12

	if instantVowelConsonantPrev or consonantMuteTime > 0.08 then
		instantVowelConsonant, newParamConsonant = updateFSHParam()

		if instantVowelConsonant then
			consonantChangeSpeed = 16
			alreadySayingFSH = true
			alreadySayingM = false
		else
			consonantChangeSpeed = 20
			instantVowelConsonant = false
			newParamConsonant = 0
			alreadySayingFSH = false
			alreadySayingM = instantVowelConsonant
		end
	end

	if instantVowelConsonant then
		local delta = newParamConsonant - output.paramConsonant
		delta = delta * filterCurve(math.abs(delta) * 0.1)
		output.paramConsonant = lerp(output.paramConsonant, output.paramConsonant + delta, consonantChangeSpeed * _CScript.S0920048163272665575829650234985703984() / 1000)

		if not instantVowelConsonantPrev then
			consonantDuration = 0
		end
	else
		alreadySayingM = false

		if instantVowelConsonantPrev then
			consonantMuteTime = 0

			if consonantDuration < 0.08 then
				instantVowelConsonant = true
			end
		else
			consonantMuteTime = consonantMuteTime + _CScript.S0920048163272665575829650234985703984() / 1000
		end
	end

	if audioDataIsRelevant or inputIsNoise then
		lastValidParamVowelCons = instantVowelConsonant and 1 or minVowelConsonant
	else
		vowelConsSpeed = 4
	end

	output.paramVowelCons = lerp(output.paramVowelCons, lastValidParamVowelCons, vowelConsSpeed * _CScript.S0920048163272665575829650234985703984() / 1000)

	if instantVowelConsonant then
		consonantDuration = consonantDuration + _CScript.S0920048163272665575829650234985703984() / 1000
	end

	return instantVowelConsonant
end

function updateVowelParams()
	if audioDataIsRelevant and maxValueSpeed >= -20 then
		vowelConsSpeed = 18
		local newDeepBlockWidth = 0
		local intFactor = (maxValue - 4) / 2
		local minAOU = minAOUBlockValueMinInt
		local i = 1

		while inputPeaks[i].x <= 60 do
			local dx = nil

			if i > 1 then
				dx = inputPeaks[i].x - inputPeaks[i - 1].x
			else
				dx = inputPeaks[i].x
			end

			if minAOU < inputPeaks[i].y then
				newDeepBlockWidth = newDeepBlockWidth + dx
			else
				newDeepBlockWidth = newDeepBlockWidth + inputPeaks[i].y / minAOU * dx
			end

			i = i + 1
		end

		if deepBlockWidthJitterThres < math.abs(newDeepBlockWidth - deepBlockWidth) then
			deepBlockWidth = newDeepBlockWidth
		end

		local newParamAOU = 1 - (deepBlockWidth - minAOUBlockWidth) / (maxAOUBlockWidth - minAOUBlockWidth)
		newParamAOU = clamp(newParamAOU, 0, 1)
		local paramAOUDelta = newParamAOU - output.paramAOUHidden
		local paramAOUVel = math.min(math.abs(paramAOUDelta) * 1000 / _CScript.S0920048163272665575829650234985703984(), paramAOUMaxSpeed) * (paramAOUDelta >= 0 and 1 or -1)
		output.paramAOUHidden = output.paramAOUHidden + paramAOUVel * _CScript.S0920048163272665575829650234985703984() / 1000
		paramAOUDelta = output.paramAOUHidden - output.paramAOU
		paramAOUDelta = paramAOUDelta * filterCurve(math.abs(paramAOUDelta))
		output.paramAOU = lerp(output.paramAOU, output.paramAOU + paramAOUDelta, paramAOUSpeed * _CScript.S0920048163272665575829650234985703984() / 1000)
		local minAEI = lerp(minAEIBlockValueMinInt, minAEIBlockValueMaxInt, intFactor)
		local EIMarkIdx = -1
		i = #inputPeaks

		if i > 0 then
			while i > 0 and inputPeaks[i].x > 111 do
				i = i - 1
			end

			if i > 0 then
				local markIdx = inputPeaks[i].x

				while i > 0 and inputPeaks[i].x > 60 do
					local dx = 0

					if i < #inputPeaks then
						dx = (inputPeaks[i + 1].x - inputPeaks[i].x) * 0.5
					end

					if minAEI < inputPeaks[i].y then
						markIdx = markIdx - dx
					else
						markIdx = markIdx - inputPeaks[i].y / minAEI * dx
					end

					i = i - 1
				end

				EIMarkIdx = math.floor(markIdx)
			end
		end

		local OFeature = inputData[37] + inputData[38] + inputData[39]
		local EFeature = 0

		if EIMarkIdx > 1 then
			EFeature = inputData[EIMarkIdx - 1] + inputData[EIMarkIdx] + inputData[EIMarkIdx + 1]
		end

		local gapConfirmed = EIMarkIdx > 0 and OFeature - EFeature < 0.2
		local gapWidth = 0
		local AEIStart = 60

		if gapConfirmed then
			gapWidth = EIMarkIdx - AEIStart
		end

		local AEFactor = gapWidth / maxAEBlockWidth
		local newParamAEI = AEFactor * 0.5

		if AEFactor > 1 then
			local EIFactor = gapWidth / (maxAEBlockWidth + maxEIBlockWidth)
			newParamAEI = EIFactor
		end

		newParamAEI = clamp(newParamAEI, 0, 1)
		local paramAEIDelta = newParamAEI - output.paramAEIHidden
		local paramAEIVel = math.min(math.abs(paramAEIDelta) * 1000 / _CScript.S0920048163272665575829650234985703984(), paramAEIMaxSpeed) * (paramAEIDelta >= 0 and 1 or -1)
		output.paramAEIHidden = output.paramAEIHidden + paramAEIVel * _CScript.S0920048163272665575829650234985703984() / 1000
		paramAEIDelta = output.paramAEIHidden - output.paramAEI
		paramAEIDelta = paramAEIDelta * filterCurve(math.abs(paramAEIDelta))
		output.paramAEI = lerp(output.paramAEI, output.paramAEI + paramAEIDelta, paramAEISpeed * _CScript.S0920048163272665575829650234985703984() / 1000)
	else
		local paramAOUDelta = output.paramAOUHidden - output.paramAOU
		paramAOUDelta = paramAOUDelta * filterCurve(math.abs(paramAOUDelta))
		output.paramAOU = lerp(output.paramAOU, output.paramAOU + paramAOUDelta, paramAOUSpeed * _CScript.S0920048163272665575829650234985703984() / 1000)
		local paramAEIDelta = output.paramAEIHidden - output.paramAEI
		paramAEIDelta = paramAEIDelta * filterCurve(math.abs(paramAEIDelta))
		output.paramAEI = lerp(output.paramAEI, output.paramAEI + paramAEIDelta, paramAEISpeed * _CScript.S0920048163272665575829650234985703984() / 1000)
	end
end

function processSpectrum(ImageFile)
	local sp = updateAudioData(ImageFile)

	updateInputPeaks()
	updateIntensity(ImageFile)
	updateInputData()

	if not updateConsonantParams() then
		updateVowelParams()
	else
		local paramAOUDelta = output.paramAOUHidden - output.paramAOU
		paramAOUDelta = paramAOUDelta * filterCurve(math.abs(paramAOUDelta))
		output.paramAOU = lerp(output.paramAOU, output.paramAOU + paramAOUDelta, paramAOUSpeed * _CScript.S0920048163272665575829650234985703984() / 1000)
		local paramAEIDelta = output.paramAEIHidden - output.paramAEI
		paramAEIDelta = paramAEIDelta * filterCurve(math.abs(paramAEIDelta))
		output.paramAEI = lerp(output.paramAEI, output.paramAEI + paramAEIDelta, paramAEISpeed * _CScript.S0920048163272665575829650234985703984() / 1000)
	end

	audioDataIsRelevantPrev = audioDataIsRelevant
	local freqStep = (sp.MaxFreq - sp.MinFreq) / (#sp.Amplitudes - 1)
	local peaks = {}

	for i, v in ipairs(inputPeaks) do
		peaks[i] = {
			Freq = sp.MinFreq + v.x * freqStep,
			Value = v.y
		}
	end

	return {
		MaxValue = 0,
		Peaks = peaks,
		Formants = {},
		Params = output
	}
end

local VowelAnims = {
	{
		Name = "A",
		Pos = Vector2(0, 0)
	},
	{
		Name = "O",
		Pos = Vector2(0, 0.5)
	},
	{
		Name = "U",
		Pos = Vector2(0, 0.7)
	},
	{
		Name = "I",
		Pos = Vector2(0, 1)
	},
	{
		Name = "E",
		Pos = Vector2(0.4, 0.44)
	},
	{
		Name = "I",
		Pos = Vector2(1, 1)
	},
	{
		Name = "E",
		Pos = Vector2(1, 0)
	}
}
local VowelTriangles = {
	{
		1,
		2,
		5
	},
	{
		2,
		3,
		5
	},
	{
		3,
		4,
		5
	},
	{
		3,
		4,
		5
	},
	{
		4,
		6,
		5
	},
	{
		1,
		5,
		7
	},
	{
		5,
		6,
		7
	}
}

function applyAnimations(Scene, Animations, data)
	local vowelPos = Vector2(data.Params.paramAEI, data.Params.paramAOU)
	local index1, index2, index3, weight1, weight2, weight3 = nil

	for i, v in ipairs(VowelTriangles) do
		index1 = v[1]
		index2 = v[2]
		index3 = v[3]
		local edge1 = VowelAnims[index2].Pos - VowelAnims[index1].Pos
		local edge2 = VowelAnims[index3].Pos - VowelAnims[index1].Pos
		local edge3 = vowelPos - VowelAnims[index1].Pos
		local d11 = edge1 * edge1
		local d12 = edge1 * edge2
		local d22 = edge2 * edge2
		local d31 = edge3 * edge1
		local d32 = edge3 * edge2
		local denom = 1 / (d11 * d22 - d12 * d12)
		weight2 = (d22 * d31 - d12 * d32) * denom
		weight3 = (d11 * d32 - d12 * d31) * denom
		weight1 = 1 - weight2 - weight3

		if weight1 >= -0.001 and weight2 >= -0.001 and weight3 >= -0.001 then
			break
		end
	end

	local track1 = Animations[VowelAnims[index1].Name].Index
	local track2 = Animations[VowelAnims[index2].Name].Index
	local track3 = Animations[VowelAnims[index3].Name].Index
	local ratio2 = weight2 / (weight1 + weight2)
	local ratio3 = weight3 / (weight1 + weight2 + weight3)

	_FFILocalFuncs[222](Scene, track1, 0, 0)
	_FFILocalFuncs[222](Scene, track2, 0, 0, 1 - ratio2)
	_FFILocalFuncs[222](Scene, track3, 0, 0, 1 - ratio3)

	local consonantTrack = Animations.SH.Index

	_FFILocalFuncs[222](Scene, consonantTrack, 0, 0, 1 - data.Params.paramVowelCons)

	local neutralTrack = Animations.Neutral.Index

	_FFILocalFuncs[222](Scene, neutralTrack, 0, 0, data.Params.paramIntensity)
end
