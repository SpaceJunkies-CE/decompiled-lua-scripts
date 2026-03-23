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

dofile(".\\LUA\\GLOBALHEADER.LUA")
dofile(".\\LUA\\TOOLS.LUA")

WANTED_FPS = _CScript.S011107796376004455855535023498570398()
WORLDIA = _CScript.S04260337395015127791801002349857(".\\LUA\\WORLD_AI.LUA")
StatsTexture = _CScript.S04260337395015127791801002349857("W:" .. tostring(1024) .. " H:" .. tostring(100) .. " B:4 T:0 Z:0 S:0 M:1 [STATTEXTURE 1] VOID")
StatsTexture_Back = _CScript.S04260337395015127791801002349857("W:" .. tostring(1024) .. " H:" .. tostring(100) .. " B:4 T:0 Z:0 S:0 M:1 [STATTEXTURE 2] VOID")
STATSHADERCPY = _EngineFuncs[292]("RETURN(FETCH_B(tx0,TexCoord));")
STATSHADER = _EngineFuncs[292]("   \n\tfloat2 TC = TargetCoord;\n\tTC.x += " .. tostring(1) .. ";\n\tfloat4 PreviousC = LOAD(tx0,TC);\n\tif (TC.x >= " .. tostring(1024) .. [[
)
	{
		PreviousC = 0;
		if (abs(TC.y - 75) <= 0.5 )
			PreviousC.xz = vector2.w*float3(2,1,2);

		if (abs(TC.y - vector0.y) <= 0.5 ) PreviousC.g += 1;//MS
		if (abs(TC.y - vector0.z) <= 0.5 ) PreviousC += float4(0.125,0.125,1.0,0);//GPU load
		if (abs(TC.y - vector0.w) <= 0.5 ) PreviousC.rgb += 0.5;//Varziable res
		if (TexCoord.y < 0.25) PreviousC.bg += vector1.x*(0.5+0.5*sin(20.0*3.1415*(TexCoord.y)))*0.25*0.5;//ModeFast
		//if (TC.y > vector0.x) PreviousC.r += 0.5;// FPS

		//if (TexCoord.y < vector1.z) PreviousC.g += 0.3; // AI STALL

		if (abs(TC.y - vector2.x) <= 0.5 ) PreviousC.rgb = float3(1,0.3,0.0);// gpp IA
		if (TC.y < vector2.x && vector2.x>80) PreviousC.rgb = float3(1,0.3,0.0);// gpp IA over 8ms
		if (abs(TC.y - vector2.y) <= 0.5 ) PreviousC.rgb = float3(1,1,0.0); // Motion Simulate
		if (TC.y < vector2.y && vector2.y>20) PreviousC.rgb = float3(1,1,0.0); // Motion Simulate over 2ms
		if (vector2.z>0.01 && (int(TargetCoord.y) &4)) PreviousC.rgb = float3(1,0,0.8); // VR frame lost

		if (TC.y > vector0.x) PreviousC.rgb += float3(0.75,0,0);// FPS
		if (vector1.w>0) PreviousC.rgb = float3(0.25,0.25,0.25);
		if (vector1.y>0) PreviousC.rgb = float3(1,0,1);
	}
	if (TC.x <= ]] .. tostring(100) .. ") PreviousC = 0;\n\tRETURN(PreviousC);\n")
FPS_Value0 = 0
FPS_Value1 = 0
FPS_Value2 = 0
FPS_Value3 = 0
MediaCreatedNum = 0

function UpdateStats(OverSmpling, modefast)
	_CScript.S01360732760123114066574602349()
	_FFILocalFuncs[178](StatsTexture_Back)
	_FFILocalFuncs[195]()
	_CScript.S0891183274272391766701500234985703984(0, StatsTexture)

	local fixFPSRatio = WANTED_FPS / 90
	FPS_Value3 = FPS_Value2
	FPS_Value2 = FPS_Value1
	FPS_Value1 = FPS_Value0
	FPS_Value0 = 1 / (_CScript.S0920048163272665575829650234985703984() * 0.001)
	local TCFPS = ((FPS_Value0 + FPS_Value1 + FPS_Value2 + FPS_Value3) * 0.25 - (WANTED_FPS - 1)) * 2 + WANTED_FPS
	local gpuTime = _CScript.S009117878128822494949432023498570398425146() * 100 / (1000 / WANTED_FPS)
	local gpuLoad = _CScript.S068509484125982967773179023498570398425() * 100 / 100

	if math.abs(gpuLoad - gpuTime) < 2 then
		gpuLoad = 150
	end

	_CScript.S089301670716120038480552023498570398(0, Vector4(TCFPS * 100 / WANTED_FPS, gpuTime, gpuLoad, OverSmpling * 100))

	local NewMCN = _CScript.S042906195566439726794148023498570398425146325278481()
	local costlyValue = 0
	local CostlyRessourceCount = 0

	if _CScript.S0427097092706268675145110234985703984251(WORLDIA) then
		CostlyRessourceCount = _EngineFuncs[352](WORLDIA, 24) or 0
	end

	if CostlyRessourceCount > 0 or lastCostlyRessourceCount and lastCostlyRessourceCount > 0 then
		costlyValue = 1
	end

	_CScript.S089301670716120038480552023498570398(1, Vector4(modefast and 1 or 0, costlyValue, _CScript.S073414268589212946127701023498570398425146(9) * 0.1, NewMCN - MediaCreatedNum))

	lastCostlyRessourceCount = CostlyRessourceCount
	vec2 = Vector4()
	statGPP = _EngineFuncs[352](WORLDIA, 17)

	if statGPP then
		vec2.x = statGPP.TimeWorld * 10 * fixFPSRatio
		vec2.y = statGPP.TimeMotionSimulate * 10 * fixFPSRatio
	end

	if _CScript.S02161224254182116659821002349857039842514632() then
		vec2.z = 1
	end

	if bit.band(_CScript.S09170199977691478543139802349857039842(), 4) == 0 then
		vec2.w = 0.2
	else
		vec2.w = 0
	end

	_CScript.S089301670716120038480552023498570398(2, vec2)

	MediaCreatedNum = NewMCN

	UpdateFrameWarnings(_CScript.S09170199977691478543139802349857039842())
	_EngineFuncs[353](WORLDIA, 24, 0)

	CostlyRessourceCount = 0

	_CScript.S01181055763692645060762502349857(Vector4(0, 0, 1024, 100), STATSHADER)

	StatsTexture_Back = StatsTexture
	StatsTexture = StatsTexture_Back

	if _CScript.S00161259982962008807096102349857039842514() then
		_FFILocalFuncs[178]()
		_FFILocalFuncs[195]()

		local DSTSize = _CScript.S01100492263521379739287002349857039842()
		local TopDist = 100
		local RightDist = DSTSize.x - 1024
		viewport = Vector4(RightDist, DSTSize.y - TopDist, DSTSize.x + RightDist, DSTSize.y + DSTSize.y - TopDist)

		_CScript.S00801741106935183936674902349857039842514632(true)

		local VRMatrix = Matrix()
		local SubDiv = 5
		local WidthF = 0.5
		local SubTex = Vector4(1 / SubDiv, 0, 1 / SubDiv, 0)
		local SubQuad = Vector4(1024 / SubDiv, 0, 1024 / SubDiv, 0) * WidthF
		local SubTex_Base = Vector4(0, 0, 1 / SubDiv, 1)
		local SubQuad_Base = Vector4(200, 0, 200 + WidthF * 1024 / SubDiv, 100)

		for iui = 1, SubDiv do
			_CScript.S0121056688927032543407770234985(SubQuad_Base + _FFILocalFuncs[210](viewport), SubTex_Base, STATSHADERCPY)

			SubQuad_Base = SubQuad_Base + SubQuad
			SubTex_Base = SubTex_Base + SubTex
		end

		_CScript.S00801741106935183936674902349857039842514632(false)
		_FFILocalFuncs[176](viewport)
		_CScript.S01181055763692645060762502349857(Vector4(0, 0, 1024, 100) * 1, STATSHADERCPY)

		local TexH = 16.666666666666668

		_FFILocalFuncs[191](Vector4(0, 0, 0, 0) * TexH, Vector4(0, 1, 1, 0), "MOTION")
		_FFILocalFuncs[191](Vector4(0, 1, 0, 0) * TexH, Vector4(0, 0.3, 1, 0), "IAs")
		_FFILocalFuncs[191](Vector4(0, 2, 0, 0) * TexH, Vector4(0, 1, 0, 0), "MS")
		_FFILocalFuncs[191](Vector4(0, 3, 0, 0) * TexH, Vector4(1, 0.125, 0.125, 0), "GPU LOAD")
		_FFILocalFuncs[191](Vector4(0, 4, 0, 0) * TexH, Vector4(0.5, 0.5, 0.5, 0), "Var Res")
		_FFILocalFuncs[191](Vector4(0, 5, 0, 0) * TexH, Vector4(0, 0, 1, 0), "FPS")

		viewport.y = viewport.y - 512
		viewport.w = viewport.w - 512

		DrawFrameWarnings(viewport, _CScript.S09170199977691478543139802349857039842())
	end
end

function DRAW_Stats_VR()
	return
end

function End()
	SaveWarningsParams()
end

local clock = os.clock

function sleep(n)
	local t0 = clock()

	while n >= clock() - t0 do
	end
end

local AllRastersName = {}

local function RasterName(rasterIdx)
	if #AllRastersName == 0 then
		local index = 0

		while true do
			name = _FFILocalFuncs[28](index)
			index = index + 1

			if name == "" then
				break
			end

			table.insert(AllRastersName, name)
		end
	end

	if rasterIdx >= #AllRastersName then
		return nil
	end

	return AllRastersName[rasterIdx]
end

local AllFrameWarnings = {}

local function AddFrameWarning(frameNumber, info)
	index = #AllFrameWarnings

	while index > 0 do
		if AllFrameWarnings[index].info == info or info == nil then
			sameWarningPreviousFrame = AllFrameWarnings[index].frame + AllFrameWarnings[index].frameLength

			if frameNumber - sameWarningPreviousFrame < 30 then
				AllFrameWarnings[index].frameLength = frameNumber - AllFrameWarnings[index].frame + 1

				while index < #AllFrameWarnings do
					AllFrameWarnings[#AllFrameWarnings] = nil
				end

				return
			end

			index = 0
		else
			index = index - 1
		end
	end

	AllFrameWarnings[#AllFrameWarnings + 1] = {
		frameLength = 1,
		frame = frameNumber,
		info = info == nil and "Overall" or info
	}
end

RememberAverage = {}

local function GetAverage(rasterName, average)
	if RememberAverage[rasterName] == nil then
		RememberAverage[rasterName] = average
	end

	return RememberAverage[rasterName]
end

local function ResetAverage()
	RememberAverage = {}

	collectgarbage()
end

local function ComputeFrameWarning_AllCpuRasters()
	raster = _EngineFuncs[29]()

	if #raster == 0 then
		return nil
	end

	better = 1
	betterRatio = raster[1].Ratio

	for i = 2, #raster do
		if raster[better].Ratio < raster[i].Ratio then
			better = i
		end
	end

	result = RasterName(raster[better].RasterIndex)

	return result
end

Ratios = {}

local function ComputeFrameWarning_PertinentInfo(frameNumber)
	info = _EngineFuncs[30]()
	betterinfo = -1
	betterratio = 0.5

	for i = 1, #info do
		avg = GetAverage(info[i].Name, info[i].Avg)
		max = info[i].Max

		if max > avg + 0.5 then
			Ratios[i] = (info[i].Time - avg) / (max - avg)
			Ratios[i] = Ratios[i] * info[i].Time

			if betterratio < Ratios[i] then
				betterratio = Ratios[i]
				betterinfo = i
			end
		end
	end

	return betterinfo >= 0 and info[betterinfo].Name or nil
end

local function GetInfoDescription()
	info = _EngineFuncs[30]()
	lines = {}

	for i = 1, #info do
		s = i == betterinfo and " * " or "   "
		ra = RememberAverage[info[i].Name]

		if ra == nil then
			ra = -1
		end

		lines[i] = string.format("%s, %f, %f, %f, %f, %f, %f, %s", s, info[i].Min, info[i].Avg, ra, info[i].Time, info[i].Max, Ratios[i], info[i].Name)
	end

	return lines
end

local function DumpInfo(framenumber)
	local f = io.open("testluaoutput.txt", "a")

	f:seek("end")
	f:write(string.format("----- %d -----\n", frameNumber))

	lines = GetInfoDescription()

	for i = 1, #lines do
		f:write(string.format("%s\n", lines[i]))
	end

	f:close()
end

FrameWarningsParams = {
	dumpRequested = false,
	enabled = false,
	fakeRaming = false,
	currentMethod = 2,
	dumpInfos = false,
	slowDownInProgress = false,
	dumpWaitFrames = 0,
	doFapSaveFile = false,
	methods = {
		"All Cpu",
		"Pertinent"
	}
}

_EngineFuncs[305]()

FrameWarningsParams.threshold = _CScript.S0012161490807920329185850234985703984251463("rasterwarningsthreshold") and tonumber(_EngineFuncs[443]("rasterwarningsthreshold", "")) or 89
FrameWarningsParams.framesnumber = _CScript.S0012161490807920329185850234985703984251463("rasterwarningsframes") and tonumber(_EngineFuncs[443]("rasterwarningsframes", "")) or 0

if FrameWarningsParams.framesnumber > 0 then
	FrameWarningsParams.FPSvalues = {}
	FrameWarningsParams.FPSTotal = 0
	FrameWarningsParams.FPSCurrent = 1
	FrameWarningsParams.FPSRefreshTotal = 1000

	for i = 1, FrameWarningsParams.framesnumber do
		FrameWarningsParams.FPSvalues[i] = WANTED_FPS
		FrameWarningsParams.FPSTotal = FrameWarningsParams.FPSTotal + WANTED_FPS
	end
end

function SaveWarningsParams()
	local BigString = ""
	BigString = WriteTable(BigString .. "FrameWarningsParams.enabled = ", FrameWarningsParams.enabled)
	BigString = WriteTable(BigString .. "\nFrameWarningsParams.doFapSaveFile = ", FrameWarningsParams.doFapSaveFile)
	BigString = WriteTable(BigString .. "\nFrameWarningsParams.currentMethod = ", FrameWarningsParams.currentMethod)

	_EngineFuncs[306](BigString)
end

local function EnableFrameWarnings(enabled)
	if FrameWarningsParams.enabled == enabled then
		return
	end

	ResetAverage()

	FrameWarningsParams.slowDownInProgress = false
	FrameWarningsParams.enabled = enabled

	_EngineFuncs[339](enabled)
end

local function FrameWarningNextMethod()
	FrameWarningsParams.currentMethod = FrameWarningsParams.currentMethod + 1

	if FrameWarningsParams.currentMethod > #FrameWarningsParams.methods then
		FrameWarningsParams.currentMethod = 1
	end
end

function UpdateFrameWarnings(frameNumber)
	if FrameWarningsParams.dumpRequested then
		if FrameWarningsParams.dumpWaitFrames > 0 then
			FrameWarningsParams.dumpWaitFrames = FrameWarningsParams.dumpWaitFrames - 1
		else
			_CScript.S02290088901906639764050302349857(false)

			FrameWarningsParams.dumpRequested = false
		end
	end

	if not FrameWarningsParams.enabled then
		return
	end

	if FrameWarningsParams.fakeRaming then
		sleep(0.01)
	end

	local masterValue = _CScript.S09160201608555833597128002349857039842()

	if FrameWarningsParams.framesnumber > 0 then
		FrameWarningsParams.FPSTotal = FrameWarningsParams.FPSTotal - FrameWarningsParams.FPSvalues[FrameWarningsParams.FPSCurrent] + masterValue
		FrameWarningsParams.FPSvalues[FrameWarningsParams.FPSCurrent] = masterValue
		FrameWarningsParams.FPSCurrent = 1 + FrameWarningsParams.FPSCurrent % FrameWarningsParams.framesnumber
		FrameWarningsParams.FPSRefreshTotal = FrameWarningsParams.FPSRefreshTotal - 1

		if FrameWarningsParams.FPSRefreshTotal <= 0 then
			FrameWarningsParams.FPSRefreshTotal = 1000
			FrameWarningsParams.FPSTotal = 0

			for i = 1, FrameWarningsParams.framesnumber do
				FrameWarningsParams.FPSTotal = FrameWarningsParams.FPSTotal + FrameWarningsParams.FPSvalues[i]
			end
		end

		masterValue = FrameWarningsParams.FPSTotal / FrameWarningsParams.framesnumber
	end

	if masterValue < FrameWarningsParams.threshold then
		result = nil

		if FrameWarningsParams.currentMethod == 1 then
			result = ComputeFrameWarning_AllCpuRasters()
		elseif FrameWarningsParams.currentMethod == 2 then
			result = ComputeFrameWarning_PertinentInfo(frameNumber)
		end

		AddFrameWarning(frameNumber, result)

		if not FrameWarningsParams.slowDownInProgress then
			if FrameWarningsParams.doFapSaveFile and not FrameWarningsParams.dumpRequested then
				FrameWarningsParams.dumpWaitFrames = 10
				FrameWarningsParams.dumpRequested = true
			end

			FrameWarningsParams.slowDownInProgress = true
		end
	elseif FrameWarningsParams.slowDownInProgress then
		ResetAverage()

		FrameWarningsParams.slowDownInProgress = false
	end

	tooOldFrameNumber = frameNumber - 1024
	local i = 1

	while i <= #AllFrameWarnings do
		if AllFrameWarnings[i].frame + AllFrameWarnings[i].frameLength < tooOldFrameNumber then
			table.remove(AllFrameWarnings, i)
		else
			i = i + 1
		end
	end
end

function DrawFrameWarnings(viewport, frameNumber)
	_FFILocalFuncs[176](viewport)

	if FrameWarningsParams.enabled then
		y = 496

		for i = 1, #AllFrameWarnings do
			x = math.max(100, 1024 - (frameNumber - AllFrameWarnings[i].frame) * 1)
			info = string.format("%s (%d)", AllFrameWarnings[i].info, AllFrameWarnings[i].frameLength)

			_FFILocalFuncs[191](Vector4(x, y, 0, 0), Vector4(1, 1, 1, 0), info)

			y = y - 16
		end
	end

	UIUpdate(viewport, 512)
	UIDrawButton(ButtonWarnings)
	UIDrawButton(ButtonDumpOnRaming)
	UIDrawButton(ButtonFakeSlow)
	UIDrawButton(ButtonMethod)
end

ButtonWarnings = {
	text = "+",
	h = 20,
	y = -20,
	w = 20,
	x = 80,
	checked = FrameWarningsParams.enabled,
	onClick = function ()
		EnableFrameWarnings(ButtonWarnings.checked)

		ButtonDumpOnRaming.visible = ButtonWarnings.checked
		ButtonFakeSlow.visible = ButtonWarnings.checked
		ButtonMethod.visible = ButtonWarnings.checked
	end
}
ButtonDumpOnRaming = {
	text = "Dump on slow",
	h = 20,
	y = 0,
	w = 100,
	x = 0,
	checked = FrameWarningsParams.doFapSaveFile,
	visible = FrameWarningsParams.enabled,
	onClick = function ()
		FrameWarningsParams.doFapSaveFile = ButtonDumpOnRaming.checked
	end
}
ButtonFakeSlow = {
	text = "Fake slow",
	checked = false,
	h = 20,
	y = 20,
	w = 100,
	x = 0.5,
	visible = FrameWarningsParams.enabled,
	onClick = function ()
		FrameWarningsParams.fakeRaming = not FrameWarningsParams.fakeRaming
	end
}
ButtonMethod = {
	h = 20,
	y = 40,
	w = 100,
	x = 0,
	text = FrameWarningsParams.methods[FrameWarningsParams.currentMethod],
	visible = FrameWarningsParams.enabled,
	onClick = function ()
		FrameWarningNextMethod()

		ButtonMethod.text = FrameWarningsParams.methods[FrameWarningsParams.currentMethod]
	end
}

dofile(".\\LUA\\LIB_UI_HEADER.LUA")

UIParams = {
	mouseLeftButtonJustPressed = false,
	previousMouseButton = 0,
	backcolors = {
		normal = Vector4(0, 0.3058823529411765, 0.596078431372549, 0),
		normal_hover = Vector4(0.5294117647058824, 0.807843137254902, 0.9803921568627451, 0),
		checked = Vector4(0, 0.39215686274509803, 0, 0),
		checked_hover = Vector4(0, 1, 0.4980392156862745, 0),
		unchecked = Vector4(0.6980392156862745, 0.13333333333333333, 0.13333333333333333, 0),
		unchecked_hover = Vector4(0.803921568627451, 0.3607843137254902, 0.3607843137254902, 0)
	},
	forecolors = {
		Vector4(0, 0, 0, 0),
		normal = Vector4(1, 1, 1, 0),
		normal_hover = Vector4(0, 0, 0, 0),
		checked = Vector4(1, 1, 1, 0),
		checked_hover = Vector4(0, 0, 0, 0),
		unchecked = Vector4(0.8, 0.8, 0.8, 0),
		unchecked_hover = Vector4(0, 0, 0, 0)
	}
}

function UIUpdate(viewport, height)
	UIParams.viewport = viewport
	UIParams.height = height
	UIParams.mousePosition = _CScript.S0329111034408937069552850234985703() - Vector2(viewport.x, viewport.y)
	UIParams.mousePosition.y = height - UIParams.mousePosition.y
	mouseButton = _CScript.S0328020060307448756251610234985703984251()
	UIParams.mouseLeftButtonJustPressed = mouseButton == 1 and previousMouseButton == 0
	previousMouseButton = mouseButton
end

function UIButtonRectangle(bt)
	return Vector4(bt.x, UIParams.height - (bt.y + bt.h), bt.x + bt.w, UIParams.height - bt.y)
end

function ButtonMouseIsHover(bt)
	local pos = UIParams.mousePosition
	local result = bt.x < pos.x and pos.x < bt.x + bt.w and bt.y < pos.y and pos.y < bt.y + bt.h

	return result
end

function ButtonBackcolor(bt)
	if bt.checked == nil then
		return bt.mouseInside and UIParams.backcolors.normal_hover or UIParams.backcolors.normal
	end

	if bt.checked then
		return bt.mouseInside and UIParams.backcolors.checked_hover or UIParams.backcolors.checked
	end

	return bt.mouseInside and UIParams.backcolors.unchecked_hover or UIParams.backcolors.unchecked
end

function ButtonForecolor(bt)
	if bt.checked == nil then
		return bt.mouseInside and UIParams.forecolors.normal_hover or UIParams.forecolors.normal
	end

	if bt.checked then
		return bt.mouseInside and UIParams.forecolors.checked_hover or UIParams.forecolors.checked
	end

	return bt.mouseInside and UIParams.forecolors.unchecked_hover or UIParams.forecolors.unchecked
end

function CreateAnimatedColor()
	return {
		time = 0.1,
		source = Vector4(0, 0, 0, 0),
		destination = Vector4(0, 0, 0, 0),
		start = clock()
	}
end

function UpdateAnimatedColor(animated, dstColor, timeInSecond)
	if dstColor ~= animated.destination then
		animated.source = animated.destination
		animated.destination = dstColor
		animated.start = clock()
		animated.time = timeInSecond
		span = 0
	else
		span = clock() - animated.start
	end

	if span <= 0 then
		return animated.source
	end

	if animated.time <= span then
		return animated.destination
	end

	return animated.source + span / animated.time * (animated.destination - animated.source)
end

local ButtonTextShader = _EngineFuncs[292]([[
    float4 c = FETCH_B(tx0,TexCoord);
    if (c.r < 0.01 && c.g < 0.01 && c.b < 0.01)
        discard;
    RETURN(vector0);
]])

function UIDrawButton(bt)
	if bt.forecolor == nil then
		bt.forecolor = CreateAnimatedColor()
	end

	if bt.backcolor == nil then
		bt.backcolor = CreateAnimatedColor()
	end

	if bt.visible ~= nil and not bt.visible then
		return
	end

	bt.mouseInside = ButtonMouseIsHover(bt)

	if bt.mouseInside and UIParams.mouseLeftButtonJustPressed then
		if bt.checked ~= nil then
			bt.checked = not bt.checked
		end

		if bt.onClick ~= nil then
			bt.onClick()
		end
	end

	local rect = UIButtonRectangle(bt)

	UIDrawQuad(rect, UpdateAnimatedColor(bt.backcolor, ButtonBackcolor(bt), 0.1))

	local position = Vector4((rect.x + rect.z) / 2, (rect.y + rect.w) / 2, 0, 0)

	_FFILocalFuncs[188](position, UpdateAnimatedColor(bt.forecolor, ButtonForecolor(bt), 0.1), bt.text, ButtonTextShader)
end
