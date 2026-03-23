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

local function isUserdata(dataType)
	return dataType == "userdata" or dataType == "cdata"
end

function isUserdataType(val)
	return isUserdata(type(val))
end

function SafeString(In)
	local Out = ""
	local Stress = string.byte("\\", 1)
	local Endl = string.byte("\n", 1)
	local Tab = string.byte("\t", 1)
	local Startl = string.byte("\r", 1)

	for i = 1, string.len(In) do
		local B = string.byte(In, i)

		if B == Endl then
			Out = Out .. "\\n"
		elseif B == Tab then
			Out = Out .. "\\t"
		elseif B == Startl then
			Out = Out .. "\\r"
		else
			Out = Out .. string.char(B)

			if B == Stress then
				Out = Out .. string.char(B)
			end
		end
	end

	return Out
end

function BuildUnpack(tab, maxKey, currentKey)
	local currentValue = tab[currentKey]

	if currentKey == maxKey then
		return currentValue
	else
		return currentValue, BuildUnpack(tab, maxKey, currentKey + 1)
	end
end

function UnpackWithNill(tab)
	local maxKey = nil

	for key, value in pairs(tab) do
		if type(key) ~= "number" then
			error("[Unpack] table may have only integer values")
		end

		if not maxKey or maxKey < key then
			maxKey = key
		end
	end

	if maxKey then
		return BuildUnpack(tab, maxKey, 1)
	else
		return nil
	end
end

function DeepCopy(Value)
	return _EngineFuncs[304](Value)
end

local function MergeValuesInternal(Dest, Source)
	if type(Source) == "table" then
		local output = {}

		if type(Dest) == "table" then
			output = Dest
		end

		for key, value in pairs(Source) do
			output[key] = MergeValues(output[key], value)
		end

		return output
	else
		return DeepCopy(Source)
	end
end

MergeValues = MergeValuesInternal

function DeepCompare(Value1, Value2)
	if type(Value1) == "table" then
		for key, value in pairs(Value1) do
			if not Value2 or not DeepCompare(value, Value2[key]) then
				return false
			end
		end
	else
		return Value1 == Value2
	end

	return true
end

function AppendTable(Dest, Src)
	for _, val in ipairs(Src) do
		table.insert(Dest, val)
	end

	return Dest
end

function WriteTable(FinalString, Var, Inc)
	if Inc == nil then
		Inc = ""
	end

	if type(Var) == "table" then
		FinalString = FinalString .. "{"
		local NumberOfTruc = 0

		for i, j in pairs(Var) do
			NumberOfTruc = NumberOfTruc + 1
		end

		for i, j in pairs(Var) do
			FinalString = FinalString .. "\n"
			local iii = tostring(i)

			if type(i) == "number" then
				FinalString = FinalString .. Inc .. "   [" .. iii .. "]="
			else
				FinalString = FinalString .. Inc .. "   " .. iii .. "="
			end

			FinalString = FinalString .. WriteTable("", j, "    ")

			if NumberOfTruc > 1 then
				FinalString = FinalString .. ","
			end

			NumberOfTruc = NumberOfTruc - 1
		end

		FinalString = FinalString .. "\n" .. Inc .. "}"
	elseif type(Var) == "function" then
		-- Nothing
	elseif type(Var) == "number" then
		FinalString = FinalString .. tostring(Var)
	elseif type(Var) == "boolean" then
		FinalString = FinalString .. tostring(Var)
	elseif isUserdataType(Var) then
		if _EngineFuncs[369](Var) == "Vector4" then
			FinalString = FinalString .. "Vector4(" .. tostring(Var.x) .. "," .. tostring(Var.y) .. "," .. tostring(Var.z) .. "," .. tostring(Var.w) .. ")"
		elseif _EngineFuncs[369](Var) == "Vector2" then
			FinalString = FinalString .. "Vector2(" .. tostring(Var.x) .. "," .. tostring(Var.y) .. ")"
		elseif _EngineFuncs[369](Var) == "Matrix" then
			FinalString = FinalString .. "Matrix(" .. "Vector4(" .. tostring(Var.I.x) .. "," .. tostring(Var.I.y) .. "," .. tostring(Var.I.z) .. "," .. tostring(Var.I.w) .. ")," .. "Vector4(" .. tostring(Var.J.x) .. "," .. tostring(Var.J.y) .. "," .. tostring(Var.J.z) .. "," .. tostring(Var.J.w) .. ")," .. "Vector4(" .. tostring(Var.K.x) .. "," .. tostring(Var.K.y) .. "," .. tostring(Var.K.z) .. "," .. tostring(Var.K.w) .. ")," .. "Vector4(" .. tostring(Var.T.x) .. "," .. tostring(Var.T.y) .. "," .. tostring(Var.T.z) .. "," .. tostring(Var.T.w) .. "))"
		end
	elseif type(Var) == "string" then
		FinalString = FinalString .. "\"" .. SafeString(Var) .. "\""
	elseif type(Var) == "nil" then
		FinalString = FinalString .. "nil"
	end

	return FinalString
end

function table.contains(tab, elt)
	for _, v in ipairs(tab) do
		if v == elt then
			return true
		end
	end

	return false
end

function Set(...)
	local set = {}

	for _, v in ipairs({
		...
	}) do
		set[v] = true
	end

	return set
end

function WriteTableNoRecursive(FinalString, Var, ParsedTable, depth)
	local d = depth or 0

	if ParsedTable == nil then
		ParsedTable = {}
	end

	if type(Var) == "table" then
		local toString = tostring(Var)

		if not ParsedTable[toString] then
			ParsedTable[toString] = true
			FinalString = FinalString .. "\n" .. string.rep("\t", d) .. "{"
			d = d + 1
			local NumberOfTruc = 0

			for i, j in pairs(Var) do
				NumberOfTruc = NumberOfTruc + 1
			end

			for i, j in pairs(Var) do
				FinalString = FinalString .. "\n"
				local iii = tostring(i)

				if type(i) == "number" then
					FinalString = FinalString .. string.rep("\t", d) .. "[" .. iii .. "]="
				else
					FinalString = FinalString .. string.rep("\t", d) .. iii .. "="
				end

				FinalString = FinalString .. WriteTableNoRecursive("", j, ParsedTable, d)

				if NumberOfTruc > 1 then
					FinalString = FinalString .. ","
				end

				NumberOfTruc = NumberOfTruc - 1
			end

			d = d - 1
			FinalString = FinalString .. "\n" .. string.rep("\t", d) .. "}"
		else
			_EngineFuncs[349]("Ignore " .. toString)
		end
	elseif type(Var) == "function" then
		-- Nothing
	elseif type(Var) == "number" then
		FinalString = FinalString .. tostring(Var)
	elseif type(Var) == "boolean" then
		FinalString = FinalString .. tostring(Var)
	elseif isUserdataType(Var) then
		if _EngineFuncs[369](Var) == "Vector4" then
			FinalString = FinalString .. "Vector4(" .. tostring(Var.x) .. "," .. tostring(Var.y) .. "," .. tostring(Var.z) .. "," .. tostring(Var.w) .. ")"
		elseif _EngineFuncs[369](Var) == "Vector2" then
			FinalString = FinalString .. "Vector2(" .. tostring(Var.x) .. "," .. tostring(Var.y) .. ")"
		elseif _EngineFuncs[369](Var) == "Matrix" then
			FinalString = FinalString .. "Matrix(" .. "Vector4(" .. tostring(Var.I.x) .. "," .. tostring(Var.I.y) .. "," .. tostring(Var.I.z) .. "," .. tostring(Var.I.w) .. ")," .. "Vector4(" .. tostring(Var.J.x) .. "," .. tostring(Var.J.y) .. "," .. tostring(Var.J.z) .. "," .. tostring(Var.J.w) .. ")," .. "Vector4(" .. tostring(Var.K.x) .. "," .. tostring(Var.K.y) .. "," .. tostring(Var.K.z) .. "," .. tostring(Var.K.w) .. ")," .. "Vector4(" .. tostring(Var.T.x) .. "," .. tostring(Var.T.y) .. "," .. tostring(Var.T.z) .. "," .. tostring(Var.T.w) .. "))"
		end
	elseif type(Var) == "string" then
		FinalString = FinalString .. "\"" .. SafeString(Var) .. "\""
	elseif type(Var) == "nil" then
		FinalString = FinalString .. "nil"
	end

	return FinalString
end

function Serialize(var)
	if _G[var] ~= nil then
		return "\n" .. var .. "=" .. WriteTableNoRecursive("", _G[var])
	else
		_EngineFuncs[351]("Trying to serialize a nil value (" .. var .. ")")
	end

	return ""
end

function SaveTable(FileName, Table)
	if FileName then
		_EngineFuncs[306](WriteTable("ReadedTable =", Table), FileName)
	end
end

function ReadTable(FileName)
	ReadedTable = nil

	if FileName then
		_EngineFuncs[305](FileName)
	end

	return ReadedTable
end

function buttonbegin(DockMenuToRight)
	return false

	if MyShaderGray == nil then
		MyShaderGray = _EngineFuncs[292]([[
			float M = max(max(abs(TexCoord.x),abs(TexCoord.y)),max(abs(1.0-TexCoord.x),abs(1.0-TexCoord.y)));
			M -= 0.96;
			M *= 100000.0;
			M = max(M,0.0);
			M = min(M,1.0) * 0.314 + 0.217;
			RETURN(float4(M,M,M,1));
		]])
		MyShaderGrayLigh = _EngineFuncs[292]([[
			float M = max(max(abs(TexCoord.x),abs(TexCoord.y)),max(abs(1.0-TexCoord.x),abs(1.0-TexCoord.y)));
			M -= 0.97;
			M *= 100000.0;
			M = max(M,0.0);
			M = min(M,1.0) * 0.469 + 0.531;
			RETURN(float4(M,M,M,1));
		]])
		MyShaderBLUE = _EngineFuncs[292]("\t\t\tRETURN(float4(0.217,0.047,1,1));\n\t\t")
	end

	if not _CScript.S0709113645490356406804530234985703() or _CScript.S0353066172336872744257680234985703984251463() then
		return false
	end

	_FFILocalFuncs[195]()
	_CScript.S02071769971596940578820602349857039842514()

	Mx = _CScript.S0329111034408937069552850234985703().x
	My = _CScript.S0329111034408937069552850234985703().y
	BUTTON_ID = 14605860

	_FFILocalFuncs[178]()

	local FRAMBUFSIZEG = _CScript.S01100492263521379739287002349857039842()
	local ViewportFULL = Vector4(0, 0, FRAMBUFSIZEG.x, FRAMBUFSIZEG.y)

	_FFILocalFuncs[176]()
	_EngineFuncs[317]()
	_EngineFuncs[322]()
	_FFILocalFuncs[173](false, false)

	DockMenuToRight = DockMenuToRight and true
	BSize = Vector2(_FFILocalFuncs[15]() * 8, _FFILocalFuncs[15]() / 2)
	Delta = Vector2(0, -BSize.y * 2 - 2)
	GROUP_COUNTER = 0
	local TargetCenter = Vector2(BSize.x, ViewportFULL.w - 6.5 * _FFILocalFuncs[15]())

	if DockMenuToRight then
		TargetCenter = Vector2(FRAMBUFSIZEG.x - BSize.x, ViewportFULL.w - 6.5 * _FFILocalFuncs[15]())

		if Mx < FRAMBUFSIZEG.x - (2 * BSize.x + 10) then
			MenuDisplayed = false
		end

		if Mx > FRAMBUFSIZEG.x - 20 then
			MenuDisplayed = true
		end

		if not MenuDisplayed then
			TargetCenter.x = FRAMBUFSIZEG.x - (10 - BSize.x)
		end
	else
		if Mx > 2 * BSize.x + 10 then
			MenuDisplayed = false
		end

		if Mx < 20 then
			MenuDisplayed = true
		end

		if not MenuDisplayed then
			TargetCenter.x = 10 - BSize.x
		end
	end

	Center = Center or TargetCenter
	Center.y = TargetCenter.y
	Center.x = Center.x + (TargetCenter.x - Center.x) * 0.125

	_CScript.S020514617049748632360762023498570398425146()

	return true
end

function Button01(TEXT, CENTER, SIZE, VALUE, MAXVALUE)
	if VALUE == nil then
		return 0
	end

	_FFILocalFuncs[241](BUTTON_ID)

	local SizeExtent = 0

	if MAXVALUE == nil then
		MAXVALUE = 2
	end

	local ButtonShader = MyShaderGray

	if _EngineFuncs[451](BUTTON_ID) ~= 0 then
		_CScript.S036116286977780283173826023498570398()

		ButtonShader = MyShaderGrayLigh
		CounterMouseSleep = 0
	end

	_CScript.S01181055763692645060762502349857(Vector4(CENTER.x - SIZE.x, CENTER.y - SIZE.y * (1 + 2 * SizeExtent), CENTER.x + SIZE.x, CENTER.y + SIZE.y), ButtonShader)

	local HC = 0

	if type(VALUE) ~= "function" then
		HC = VALUE

		if VALUE == true then
			HC = 1
		end

		if VALUE == false then
			HC = 0
		end
	end

	_FFILocalFuncs[191](Vector4(CENTER.x + 8 - SIZE.x, CENTER.y - SIZE.y, 0, 0), Vector4(HC + 0.217, HC + 0.531, HC + 0.217, 1), TEXT)

	if _EngineFuncs[446](BUTTON_ID) ~= 0 then
		if VALUE == true or VALUE == false then
			VALUE = not VALUE
		elseif type(VALUE) == "function" then
			VALUE()
		else
			VALUE = 1 + VALUE

			if MAXVALUE <= VALUE then
				VALUE = 0
			end
		end
	end

	CENTER.y = CENTER.y - SIZE.y * 2 * (1 + SizeExtent)
	BUTTON_ID = BUTTON_ID + 3

	return VALUE
end

function ButtonSLIDER(TEXT, CENTER, SIZE, VALUE, MINVALUE, MAXVALUE)
	_FFILocalFuncs[241](BUTTON_ID)

	local SizeExtent = 0

	if MAXVALUE == nil then
		MAXVALUE = 2
	end

	if VALUE == nil then
		VALUE = MINVALUE
	end

	local ButtonShader = MyShaderGray

	if _EngineFuncs[451](BUTTON_ID) ~= 0 then
		_CScript.S036116286977780283173826023498570398()

		ButtonShader = MyShaderGrayLigh
		CounterMouseSleep = 0
	end

	_CScript.S01181055763692645060762502349857(Vector4(CENTER.x - SIZE.x, CENTER.y - SIZE.y * (1 + 2 * SizeExtent), CENTER.x + SIZE.x, CENTER.y + SIZE.y), ButtonShader)

	local BX = 0
	local BY = 0

	_CScript.S01181055763692645060762502349857(Vector4(CENTER.x - SIZE.x + BX, CENTER.y - SIZE.y * (1 + 2 * SizeExtent) + BY, CENTER.x - SIZE.x + SIZE.x * 2 * (VALUE - MINVALUE) / (MAXVALUE - MINVALUE) + BX, CENTER.y + SIZE.y - BY), MyShaderBLUE)
	_FFILocalFuncs[191](Vector4(CENTER.x + 8 - SIZE.x, CENTER.y - SIZE.y, 0, 0), Vector4(0.699, 0.699, 0.047, 1), TEXT)

	if _EngineFuncs[450](BUTTON_ID) ~= 0 then
		local MouseCoord = _CScript.S0329111034408937069552850234985703()
		VALUE = (MouseCoord.x - (CENTER.x - SIZE.x)) / (SIZE.x * 2) * (MAXVALUE - MINVALUE) + MINVALUE
	end

	if MAXVALUE < VALUE then
		VALUE = MAXVALUE
	end

	if VALUE < MINVALUE then
		VALUE = MINVALUE
	end

	CENTER.y = CENTER.y - SIZE.y * 2 * (1 + SizeExtent)
	BUTTON_ID = BUTTON_ID + 3

	return VALUE
end

function ButtonSTRING(TEXT, CENTER, SIZE, EditedString)
	local SizeExtent = 0
	BUTTON_ID = BUTTON_ID - 3
	CENTER.y = CENTER.y + SIZE.y * 2 * (1 + SizeExtent)

	_FFILocalFuncs[241](BUTTON_ID)

	local ButtonShader = MyShaderGray

	if _EngineFuncs[451](BUTTON_ID) ~= 0 then
		_CScript.S036116286977780283173826023498570398()

		ButtonShader = MyShaderGrayLigh
		CounterMouseSleep = 0
	end

	if _EngineFuncs[451](BUTTON_ID) ~= 0 then
		_CScript.S01181055763692645060762502349857(Vector4(CENTER.x + SIZE.x, CENTER.y - SIZE.y * (1 + 2 * SizeExtent), CENTER.x + SIZE.x * 3, CENTER.y + SIZE.y), MyShaderGray)

		EditedString = _EngineFuncs[249](EditedString)

		_FFILocalFuncs[191](Vector4(CENTER.x + 8 + SIZE.x, CENTER.y - SIZE.y, 0, 0), Vector4(0.699, 0.699, 0.047, 1), EditedString)
	end

	CENTER.y = CENTER.y - SIZE.y * 2 * (1 + SizeExtent)
	BUTTON_ID = BUTTON_ID + 3

	return EditedString
end

CurrentGroupOpen = -1
CurrentGroupOpenTime = 0
SaveCenter = Vector2(0, 0)

function BeginGroup(CENTER, SIZE)
	SAVE_BUTTON_ID = BUTTON_ID - 3
	SaveCenter.x = CENTER.x
	SaveCenter.y = CENTER.y
	CENTER.x = CENTER.x + SIZE.x * 2
	CENTER.y = CENTER.y + SIZE.y * 2
	GROUP_COUNTER = GROUP_COUNTER + 1

	if SAVE_BUTTON_ID <= _EngineFuncs[451]() and _EngineFuncs[451]() <= SAVE_BUTTON_ID + 128 then
		CurrentGroupOpenTime = 1
		CurrentGroupOpen = GROUP_COUNTER

		return true
	else
		if CurrentGroupOpenTime ~= 0 then
			CurrentGroupOpenTime = CurrentGroupOpenTime - 1
		end

		return false
	end
end

function EndGroup(CENTER, SIZE)
	CENTER.x = SaveCenter.x
	CENTER.y = SaveCenter.y
	BUTTON_ID = BUTTON_ID + 128
end

ARROW_Shadr = _EngineFuncs[292]([[
		float4 R = FETCHLOD_B(tx0,TexCoord * vector0.xy + vector0.zw,0);
		if (R.a < 0.9) discard;
		RETURN ( R.r*vector1 );

		]])

function SetupMatrixWithVector(M2, Vector2Draw, Translation, CameraMatrix)
	ObjectToCamera = M2.T - CameraMatrix.T
	QuatCam = _FFILocalFuncs[136](CameraMatrix)

	ObjectToCamera:Normalize()

	local MQ = _FFILocalFuncs[140](Vector2Draw - ObjectToCamera * Vector2Draw * ObjectToCamera, CameraMatrix.I)

	if MQ:Norm() > 0.707 then
		MQ = _FFILocalFuncs[140](Vector2Draw - ObjectToCamera * Vector2Draw * ObjectToCamera, CameraMatrix.I * -1)
	end

	local MatrixFinale = _FFILocalFuncs[152](_FFILocalFuncs[132](_FFILocalFuncs[140](Vector2Draw, _FFILocalFuncs[135](_FFILocalFuncs[132](MQ, QuatCam))), _FFILocalFuncs[132](MQ, QuatCam)))
	MatrixFinale.I = MatrixFinale.I * Vector2Draw:Norm()
	MatrixFinale.T = Translation

	_EngineFuncs[317](MatrixFinale)
end

function EditMatrix(ProjM, Matrix2Edit, ArrowID, ArrowScale, CameraMatrix)
	ARROW_Res = ARROW_Res or _CScript.S0425050575272361228949370234985703984251463(".\\DATA\\MAPS\\UI.TGA")
	local PickedPoin_WS = _FFILocalFuncs[239]()
	local PickedPoin_CS = _FFILocalFuncs[240]()
	local Zoom = _CScript.S034507634638457621487768023498570()
	local MouseCoord = _CScript.S0329111034408937069552850234985703()
	local CapturedMouseCoord = _CScript.S032513315259268599082885023498570398425146()
	local FRAMBUFSIZE = _CScript.S01100492263521379739287002349857039842()
	local Mouse = _CScript.S032513315259268599082885023498570398425146() - _CScript.S0329111034408937069552850234985703()
	local JustCap = 0
	local Moved = false

	for i = 0, 10 do
		if _EngineFuncs[446](ArrowID + i) == 1 then
			SAVEMATRIXTOEDIT = Matrix2Edit:Clone()
		end
	end

	for i = 0, 10 do
		if _EngineFuncs[450](ArrowID + i) == 1 then
			JustCap = i + 1
		end
	end

	if Mouse:SqrNorm() == 0 or SAVEMATRIXTOEDIT == nil then
		SAVEMATRIXTOEDIT = Matrix2Edit:Clone()
	end

	local WitchAxis = {
		"I",
		"J",
		"K",
		"X",
		"Y",
		"Z"
	}
	MATRIXTOEDIT = SAVEMATRIXTOEDIT:Clone()

	if JustCap ~= 0 and Mouse:SqrNorm() ~= 0 then
		Moved = true
		Camera2DMove = MATRIXTOEDIT.T
		Camera2DMove = CameraMatrix.I * -2 * (MouseCoord.x - CapturedMouseCoord.x) / FRAMBUFSIZE.x * PickedPoin_CS.z / ProjM.I.x * ProjM.K.w + CameraMatrix.I * -2 * (MouseCoord.x - CapturedMouseCoord.x) / FRAMBUFSIZE.x / ProjM.I.x * ProjM.T.w
		Camera2DMove = Camera2DMove + CameraMatrix.J * 2 * (MouseCoord.y - CapturedMouseCoord.y) / FRAMBUFSIZE.y * PickedPoin_CS.z / ProjM.J.y * ProjM.K.w + CameraMatrix.J * 2 * (MouseCoord.y - CapturedMouseCoord.y) / FRAMBUFSIZE.y / ProjM.J.y * ProjM.T.w

		if JustCap == 4 then
			MATRIXTOEDIT.T = MATRIXTOEDIT.T - Camera2DMove
		else
			if JustCap == 1 or JustCap == 5 then
				Vector2Edit = MATRIXTOEDIT.I
			end

			if JustCap == 2 or JustCap == 6 then
				Vector2Edit = MATRIXTOEDIT.J
			end

			if JustCap == 3 or JustCap == 7 then
				Vector2Edit = MATRIXTOEDIT.K
			end

			local DotProd1 = Vector2Edit * Camera2DMove * 1 / Vector2Edit:Norm()
			Camera2DMove = Vector2Edit * DotProd1 * 1 / Vector2Edit:Norm()
			local DotProd2 = Vector2Edit * CameraMatrix.K * 1 / Vector2Edit:Norm()
			DotProd2 = 1 / (1 - DotProd2 * DotProd2)
			Camera2DMove = Camera2DMove * DotProd2

			if JustCap > 3 then
				MATRIXTOEDIT = _FFILocalFuncs[153](MATRIXTOEDIT, WitchAxis[JustCap - 4], DotProd1 * 0.05)
			else
				MATRIXTOEDIT.T = MATRIXTOEDIT.T - Camera2DMove
			end

			MATRIXTOEDIT.T.w = 1
		end
	end

	_CScript.S01241184565433540774304202349857039842514(true)

	local ArrowScale_W = ArrowScale * 0.1
	local ARROWBIG = 1

	_CScript.S0891183274272391766701500234985703984(0, ARROW_Res)

	local Color = Vector4(0.7, 0, 0, 1)

	_CScript.S089301670716120038480552023498570398(0, Vector4(1, 0.125, 0, 0.375))
	_FFILocalFuncs[241](ArrowID)

	ARROWBIG = 1

	if _EngineFuncs[450](ArrowID) == 1 or _EngineFuncs[451](ArrowID) == 1 then
		Color = Color * 2
	end

	ArrowID = ArrowID + 1

	_CScript.S089301670716120038480552023498570398(1, Color)
	SetupMatrixWithVector(MATRIXTOEDIT, MATRIXTOEDIT.I, MATRIXTOEDIT.T, CameraMatrix)
	_CScript.S01181055763692645060762502349857(Vector4(0, ArrowScale_W * ARROWBIG, ArrowScale, -ArrowScale_W * ARROWBIG), ARROW_Shadr)

	Color = Vector4(0, 0.7, 0, 1)

	_FFILocalFuncs[241](ArrowID)

	ARROWBIG = 1

	if _EngineFuncs[450](ArrowID) == 1 or _EngineFuncs[451](ArrowID) == 1 then
		Color = Color * 2
	end

	ArrowID = ArrowID + 1

	_CScript.S089301670716120038480552023498570398(1, Color)
	SetupMatrixWithVector(MATRIXTOEDIT, MATRIXTOEDIT.J, MATRIXTOEDIT.T, CameraMatrix)
	_CScript.S01181055763692645060762502349857(Vector4(0, ArrowScale_W * ARROWBIG, ArrowScale, -ArrowScale_W * ARROWBIG), ARROW_Shadr)

	Color = Vector4(0, 0, 0.7, 1)

	_FFILocalFuncs[241](ArrowID)

	ARROWBIG = 1

	if _EngineFuncs[450](ArrowID) == 1 or _EngineFuncs[451](ArrowID) == 1 then
		Color = Color * 2
	end

	ArrowID = ArrowID + 1

	_CScript.S089301670716120038480552023498570398(1, Color)
	SetupMatrixWithVector(MATRIXTOEDIT, MATRIXTOEDIT.K, MATRIXTOEDIT.T, CameraMatrix)
	_CScript.S01181055763692645060762502349857(Vector4(0, ArrowScale_W * ARROWBIG, ArrowScale, -ArrowScale_W * ARROWBIG), ARROW_Shadr)
	_FFILocalFuncs[241](ArrowID)

	ARROWBIG = 1

	if _EngineFuncs[450](ArrowID) == 2 or _EngineFuncs[451](ArrowID) == 1 then
		ARROWBIG = 2.5
	end

	ArrowID = ArrowID + 1

	_CScript.S089301670716120038480552023498570398(0, Vector4(0.125, 0.125, 0, 0))
	_CScript.S089301670716120038480552023498570398(1, Vector4(1, 1, 1, 1))

	local TESTMATRIX = CameraMatrix:Clone()
	TESTMATRIX.T = MATRIXTOEDIT.T

	_EngineFuncs[317](TESTMATRIX)
	_CScript.S01181055763692645060762502349857(Vector4(-ArrowScale_W, -ArrowScale_W, ArrowScale_W, ArrowScale_W) * ARROWBIG * 0.7, ARROW_Shadr)

	Color = Vector4(0.7, 0, 0, 1)

	_FFILocalFuncs[241](ArrowID)

	ARROWBIG = 1

	if _EngineFuncs[450](ArrowID) == 2 or _EngineFuncs[451](ArrowID) == 1 then
		ARROWBIG = 2.5
		Color = Color * 2
	end

	ArrowID = ArrowID + 1

	_CScript.S089301670716120038480552023498570398(0, Vector4(0.125, 0.125, 0.375, 0))
	_CScript.S089301670716120038480552023498570398(1, Color)

	local TESTMATRIX = CameraMatrix:Clone()
	TESTMATRIX.T = MATRIXTOEDIT.T + MATRIXTOEDIT.I * ArrowScale * 1.2

	_EngineFuncs[317](TESTMATRIX)
	_CScript.S01181055763692645060762502349857(Vector4(-ArrowScale_W, -ArrowScale_W, ArrowScale_W, ArrowScale_W) * ARROWBIG * 0.7, ARROW_Shadr)

	Color = Vector4(0, 0.7, 0, 1)

	_FFILocalFuncs[241](ArrowID)

	ARROWBIG = 1

	if _EngineFuncs[450](ArrowID) == 2 or _EngineFuncs[451](ArrowID) == 1 then
		ARROWBIG = 2.5
		Color = Color * 2
	end

	ArrowID = ArrowID + 1

	_CScript.S089301670716120038480552023498570398(1, Color)

	local TESTMATRIX = CameraMatrix:Clone()
	TESTMATRIX.T = MATRIXTOEDIT.T + MATRIXTOEDIT.J * ArrowScale * 1.2

	_EngineFuncs[317](TESTMATRIX)
	_CScript.S01181055763692645060762502349857(Vector4(-ArrowScale_W, -ArrowScale_W, ArrowScale_W, ArrowScale_W) * ARROWBIG * 0.7, ARROW_Shadr)

	Color = Vector4(0, 0, 0.7, 1)

	_FFILocalFuncs[241](ArrowID)

	ARROWBIG = 1

	if _EngineFuncs[450](ArrowID) == 2 or _EngineFuncs[451](ArrowID) == 1 then
		ARROWBIG = 2.5
		Color = Color * 2
	end

	ArrowID = ArrowID + 1

	_CScript.S089301670716120038480552023498570398(1, Color)

	local TESTMATRIX = CameraMatrix:Clone()
	TESTMATRIX.T = MATRIXTOEDIT.T + MATRIXTOEDIT.K * ArrowScale * 1.2

	_EngineFuncs[317](TESTMATRIX)
	_CScript.S01181055763692645060762502349857(Vector4(-ArrowScale_W, -ArrowScale_W, ArrowScale_W, ArrowScale_W) * ARROWBIG * 0.7, ARROW_Shadr)
	_FFILocalFuncs[241](0)

	if JustCap ~= 0 and _CScript.S0328020060307448756251610234985703984251() ~= 0 and _CScript.S0328020060307448756251610234985703984251() ~= 1 and SAVEMATRIXTOEDIT ~= nil then
		MATRIXTOEDIT = SAVEMATRIXTOEDIT:Clone()

		_EngineFuncs[349]("Pass" .. _EngineFuncs[368](JustCap))

		return MATRIXTOEDIT, Moved
	end

	return MATRIXTOEDIT, Moved
end

function netLogOut(a)
	NET_Send_LUA_COMMAND(1, " LogOut(\"" .. a .. "\") ")
end

function LogOutLocals()
	local a = 1

	while true do
		local name, value = debug.getlocal(2, a)

		if not name then
			break
		end

		_EngineFuncs[349](name .. "=" .. _EngineFuncs[368](value))

		a = a + 1
	end
end

function traceback()
	local level = 2
	local BigL = ""

	while true do
		local info = debug.getinfo(level, "Sl")

		if not info then
			break
		end

		if info.what ~= "C" then
			BigL = BigL .. info.short_src .. " " .. info.currentline
		end

		BigL = BigL .. " "
		level = level + 1
	end

	_EngineFuncs[349](BigL)
end

function DEBUG_ON()
	debug.sethook(traceback, "l")
end

function DEBUG_OFF()
	debug.sethook()
end

function SetTexelGranularity(ShadowMatrix, TexelResolution)
	local ShadowMatrix_I = _FFILocalFuncs[159](ShadowMatrix)
	ShadowMatrix_I.T = Vector4()
	local T_InSpace = ShadowMatrix_I * ShadowMatrix.T
	T_InSpace = T_InSpace * TexelResolution
	T_InSpace.x = math.floor(T_InSpace.x)
	T_InSpace.y = math.floor(T_InSpace.y)
	T_InSpace = T_InSpace * 1 / TexelResolution
	T_InSpace.w = 0
	ShadowMatrix.T = ShadowMatrix * T_InSpace
	ShadowMatrix.T.w = 1
end

function GetTableSize(tab)
	local nb = 0

	for k, v in pairs(tab) do
		nb = nb + 1
	end

	return nb
end

function GetRankToTextShort(rank)
	local rankText = tostring(rank)

	if rank == 1 then
		rankText = rankText .. LOC("HUD_First")
	elseif rank == 2 then
		rankText = rankText .. LOC("HUD_Second")
	elseif rank == 3 then
		rankText = rankText .. LOC("HUD_Third")
	elseif rank == 4 then
		rankText = rankText .. LOC("HUD_Fourth")
	elseif rank == 5 then
		rankText = rankText .. LOC("HUD_Fifth")
	elseif rank == 6 then
		rankText = rankText .. LOC("HUD_Sixth")
	end

	return rankText
end

function GetRankToText(rank)
	local rankText = nil

	if rank == 1 then
		rankText = LOC("TOOLS_First")
	elseif rank == 2 then
		rankText = LOC("TOOLS_Second")
	elseif rank == 3 then
		rankText = LOC("TOOLS_Third")
	elseif rank == 4 then
		rankText = LOC("TOOLS_Fourth")
	elseif rank == 5 then
		rankText = LOC("TOOLS_Fifth")
	elseif rank == 6 then
		rankText = LOC("TOOLS_Sixth")
	end

	return rankText
end

function GetRankToColor(rank)
	local rankColor = nil

	if rank == 1 then
		rankColor = Vector4(0.5, 0.37, 0.04, 1) * 0.6
	elseif rank == 2 then
		rankColor = Vector4(0.5, 0.5, 0.5, 1)
	elseif rank == 3 then
		rankColor = Vector4(0.4, 0.25, 0.1, 1) * 0.4
	else
		rankColor = nil
	end

	if rankColor then
		rankColor.w = 1
	end

	return rankColor
end

function Vector4_IsInCone(sight, axe, angle)
	local quat = _FFILocalFuncs[130](_FFILocalFuncs[140](sight, axe))
	local normQuat = quat:Norm()

	return normQuat < angle
end
