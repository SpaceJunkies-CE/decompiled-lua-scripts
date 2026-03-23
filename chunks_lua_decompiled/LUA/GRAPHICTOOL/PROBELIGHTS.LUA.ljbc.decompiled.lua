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
dofile(".\\LUA\\GRAPHICTOOL\\SHADERHEADER.LUA")

CUBEMAPCODE = _CScript.S04260337395015127791801002349857(".\\LUA\\CUBMAP.LUA")
CASCADE_SHADOWMAP_DEFERED = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\CASCADE_SHADOWMAP_DEFERED.LUA")
MENUWORLD = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_MENUWORLD.LUA")
RENDERLUA = _CScript.S04260337395015127791801002349857(".\\LUA\\GRAPHICTOOL\\RENDER_DEFERED.LUA")
PROBELIGHT_OVERLAP = 1.1
OOPROBELIGHT_OVERLAP = PROBELIGHT_OVERLAP / (PROBELIGHT_OVERLAP - 0.9999)
PROBELIGHTS_BAG = _CScript.S0425050575272361228949370234985703984251463("[M,V,I,I,I] probelights bags.BAG")
PROBELIGHTS_RENDERBAG = _CScript.S0425050575272361228949370234985703984251463("[M,V,I,I,I] ProbelightrenderTableIndirect.BAG")
NumberOfProbeLightToUpdate = 1
ProbeLightNeedSort = true
TIMESinceLastMustRecompute = 0
MustRecompute = true
MustClear = true

function GetProbeLightTransform(sceneMediaIndex, objectIndex, objectName)
	local matrix = _EngineFuncs[285](sceneMediaIndex, objectIndex)
	local shapeType = _EngineFuncs[282](sceneMediaIndex, objectIndex)
	local bvMin, bvMax = _EngineFuncs[283](sceneMediaIndex, objectIndex)
	local overlap = nil

	if objectName then
		for overlapText in string.gmatch(objectName:upper(), "_O(%d+)_PROBE") do
			overlap = tonumber(overlapText) / 100
		end
	end

	local diff = (bvMax - bvMin) * 0.5

	if shapeType == 1 then
		_FFILocalFuncs[153](matrix, "I", 1.57079635)

		matrix.I = matrix.I * diff.x
		matrix.J = matrix.J * diff.z
		matrix.K = matrix.K * diff.y
		matrix.T = matrix.T + matrix.J
	else
		matrix.I = matrix.I * diff.x
		matrix.J = matrix.J * diff.y
		matrix.K = matrix.K * diff.z
	end

	if shapeType == 2 then
		matrix = _FFILocalFuncs[98](sceneMediaIndex, objectIndex)
	end

	return matrix, shapeType, overlap
end

function AddProbeLightFromFbx(sceneMediaIndex, objectIndex, objectName, renderDebug, VecParam)
	MustRecompute = true

	_FFILocalFuncs[103](sceneMediaIndex, objectIndex, true)

	local matrix, shapeType, overlap = GetProbeLightTransform(sceneMediaIndex, objectIndex, objectName)
	local id = #ProbeLight_Editor + 1
	VecParam = VecParam or Vector4(1)
	ProbeLight_Editor[id] = {
		Transform = matrix,
		Shape = shapeType,
		Overlap = overlapValue or PROBELIGHT_OVERLAP,
		RenderDebug = renderDebug,
		sector = sectorId,
		fbx = sceneMediaIndex,
		obj = objectIndex,
		Params = VecParam
	}

	return id
end

function AddProbeLight(matrix, shapeType, overlapValue, renderDebug, VecParam)
	MustRecompute = true
	local id = #ProbeLight_Editor + 1
	VecParam = VecParam or Vector4(1)
	ProbeLight_Editor[id] = {
		Transform = matrix,
		Shape = shapeType,
		Overlap = overlapValue or PROBELIGHT_OVERLAP,
		RenderDebug = renderDebug,
		Params = VecParam
	}

	return id
end

function RemoveProbeLight(id)
	if ProbeLight_Editor[id].sector then
		_CScript.S087814618363527349020005023498570398(VISIBILITY_SECTOR, ProbeLight_Editor[id].sector)
	end

	ProbeLight_Editor[id] = nil
	MustRecompute = true
end

function Init(World)
	_CScript.S0037115301515475976860730234(PROBELIGHTS_BAG)
	_CScript.S0037115301515475976860730234(PROBELIGHTS_BAG)

	ProbeLight_Editor = {}
	ProbeLight_Table = {
		Matrix() * 250000
	}
	ProbeLight_Table[1].T = Vector4(0, 0, 0, 1)
	ProbeLightSorted = {
		1
	}
	ProbeLightSorted_ForDraw = {
		1
	}
	ComputeProbelights = true
	MustRecompute = true
end

Init()

function AddProbeLightFromWorld(World)
	MustRecompute = true
	LightAdded = true
end

FastCounter = 0
RenderCounter = 0

function UpdateRenderBag()
	for is = 1, #ProbeLightSorted_ForDraw do
		local i = ProbeLightSorted_ForDraw[is]
		local Sector = ProbeLight_Table_More[i][4] or -1
		local Fbx = ProbeLight_Table_More[i][5]
		local Obj = ProbeLight_Table_More[i][6]
		local vecParam = ProbeLight_Table_More[i][7]

		if Fbx and Obj then
			local matrix, shapeType, OvrLap = GetProbeLightTransform(Fbx, Obj, _EngineFuncs[271](Fbx, Obj))
			ProbeLight_Table[i] = matrix

			_CScript.S088012920302657667490590023498570398(VISIBILITY_SECTOR, matrix, Sector)

			if OvrLap then
				ProbeLight_Table_More[i][2] = OvrLap
			end
		end

		local Overlap = ProbeLight_Table_More[i][2]
		local OOOverlap = Overlap / (Overlap - 0.9999)

		if Overlap < 1 then
			OOOverlap = 1 / (1 - Overlap)
			Overlap = 1
		end

		local PLM = ProbeLight_Table[i] * Overlap
		local iPLM = _FFILocalFuncs[159](PLM)
		local vector3 = Vector4(vecParam.x, OOOverlap, ProbeLight_Table_More[i][1])

		_EngineFuncs[391](PROBELIGHTS_RENDERBAG, PLM, vector3, Sector, PROBLIGHT_A[i], PROBLIGHT_GEOM[i])
	end

	_CScript.S0037115301515475976860730234(PROBELIGHTS_RENDERBAG)
end

function GetProbelightViewport(HeadMat, EditorMode)
	RenderCounter = RenderCounter + 1

	if not LightAdded then
		MustRecompute = true
		LightAdded = true
	end

	if MustRecompute then
		TIMESinceLastMustRecompute = _CScript.S09170199977691478543139802349857039842()
		MustRecompute = false

		_CScript.S00360984398533308867746702349857(PROBELIGHTS_BAG)

		ProbeLight_Table = {
			Matrix() * 50000
		}
		ProbeLight_Table[1].T = HeadMat.T
		ProbeLight_Table_More = {
			{
				RenderCounter,
				1.5,
				false,
				Vector4(1)
			}
		}

		_CScript.S0874010673591921468288330234985703984(VISIBILITY_SECTOR, 3555124)

		local Numb = _CScript.S002917129185647812613225023498570(PROBELIGHTS_BAG)

		for ui = 1, Numb do
			local PMatrix = _EngineFuncs[389](PROBELIGHTS_BAG, ui - 1)
			PMatrix.T.z = PMatrix.T.z
			ProbeLight_Table[#ProbeLight_Table + 1] = PMatrix:Clone()
			local Sector = _FFILocalFuncs[3](VISIBILITY_SECTOR, PMatrix, 3555124)
			ProbeLight_Table_More[#ProbeLight_Table_More + 1] = {
				1,
				PROBELIGHT_OVERLAP,
				false,
				Sector,
				Vector4(1)
			}
		end

		for i, editorInstance in pairs(ProbeLight_Editor) do
			ProbeLight_Table[#ProbeLight_Table + 1] = editorInstance.Transform
			local Sector = editorInstance.sector

			if editorInstance.sector then
				_CScript.S087814618363527349020005023498570398(VISIBILITY_SECTOR, editorInstance.sector)
			end

			Sector = _FFILocalFuncs[3](VISIBILITY_SECTOR, editorInstance.Transform * editorInstance.Overlap, 3555124)
			editorInstance.sector = Sector
			ProbeLight_Table_More[#ProbeLight_Table_More + 1] = {
				editorInstance.Shape,
				editorInstance.Overlap,
				editorInstance.RenderDebug,
				Sector,
				editorInstance.fbx,
				editorInstance.obj,
				editorInstance.Params
			}
		end

		ProbeLightSorted = {}

		while #ProbeLight_Table > #ProbeLightSorted do
			ProbeLightSorted[#ProbeLightSorted + 1] = #ProbeLightSorted + 1
		end

		ProbeLightSorted_ForDraw = {}

		while #ProbeLight_Table > #ProbeLightSorted_ForDraw do
			ProbeLightSorted_ForDraw[#ProbeLightSorted_ForDraw + 1] = #ProbeLightSorted_ForDraw + 1
		end

		for i = 1, #ProbeLightSorted_ForDraw - 1 do
			for j = i + 1, #ProbeLightSorted_ForDraw do
				local S1 = _FFILocalFuncs[119](ProbeLight_Table[ProbeLightSorted_ForDraw[i]])
				local S2 = _FFILocalFuncs[119](ProbeLight_Table[ProbeLightSorted_ForDraw[j]])

				if S1.x * S1.y * S1.z < S2.x * S2.y * S2.z then
					ProbeLightSorted_ForDraw[j] = ProbeLightSorted_ForDraw[i]
					ProbeLightSorted_ForDraw[i] = ProbeLightSorted_ForDraw[j]
				end
			end
		end

		UpdateRenderBag()

		MustClear = true

		for indx, key in pairs(THING_TO_CLEAR) do
			THING_TO_CLEAR[indx] = true
		end
	end

	PROBLIGHT_CLOSEST = PROBLIGHT_A[1]
	local FRAMBUFSIZEG = _CScript.S021707539534492259773153023498570398()
	Viewports = {}

	if ComputeProbelights and ProbeLight_Table then
		local NumberOfLocalProblights = 6
		local numberOfLessLocalToCompute = 2
		local NumberOfLessLocalProblights = NumberOfLocalProblights * 8

		if _CScript.S09170199977691478543139802349857039842() - TIMESinceLastMustRecompute < #ProbeLightSorted * 6 * 40 then
			NumberOfLocalProblights = 3
			numberOfLessLocalToCompute = 4
			NumberOfLessLocalProblights = 10000
		end

		if NumberOfLocalProblights > #ProbeLightSorted then
			NumberOfLocalProblights = #ProbeLightSorted
		end

		if NumberOfLessLocalProblights > #ProbeLightSorted - NumberOfLocalProblights then
			NumberOfLessLocalProblights = #ProbeLightSorted - NumberOfLocalProblights
		end

		if numberOfLessLocalToCompute > NumberOfLessLocalProblights then
			numberOfLessLocalToCompute = NumberOfLessLocalProblights
		end

		if ProbeLightNeedSort and #ProbeLight_Table > 3 then
			local PreviousDistance = 0

			if _CScript.S0409160190479558369058190234985703984251(ProbeLight_Table[ProbeLightSorted[2]], HeadMat.T) then
				PreviousDistance = -1 / _CScript.S03971054308568604702952602349857039842514(ProbeLight_Table[ProbeLightSorted[2]])
			else
				PreviousDistance = _CScript.S03901338519521963831909202349857039842514632(ProbeLight_Table[ProbeLightSorted[2]], HeadMat.T)
			end

			for plsDirect = 3, #ProbeLightSorted do
				local pls = ProbeLightSorted[plsDirect]
				local CurrentDistance = 0

				if _CScript.S0409160190479558369058190234985703984251(ProbeLight_Table[pls], HeadMat.T) then
					CurrentDistance = -1 / _CScript.S03971054308568604702952602349857039842514(ProbeLight_Table[pls])
				else
					CurrentDistance = _CScript.S03901338519521963831909202349857039842514632(ProbeLight_Table[pls], HeadMat.T)
				end

				if CurrentDistance < PreviousDistance then
					ProbeLightSorted[plsDirect] = ProbeLightSorted[plsDirect - 1]
					ProbeLightSorted[plsDirect - 1] = ProbeLightSorted[plsDirect]
				else
					PreviousDistance = CurrentDistance
				end
			end

			ProbeLightNeedSort = false
		end

		PROBLIGHT_CLOSEST = PROBLIGHT_A[1]

		if #ProbeLightSorted > 1 then
			local ClosestMatrix = _FFILocalFuncs[159](ProbeLight_Table[ProbeLightSorted[2]])
			local InsCoord = ClosestMatrix * HeadMat.T
			InsCoord = _FFILocalFuncs[211](InsCoord, InsCoord)

			if InsCoord.x < 1 and InsCoord.y < 1 and InsCoord.z < 1 then
				PROBLIGHT_CLOSEST = PROBLIGHT_A[ProbeLightSorted[2]]
			end
		end

		if EditorMode then
			for i = 2, #ProbeLight_Table do
				if ProbeLight_Table_More[i][1] == 1 then
					RenderDebugCylinder(ProbeLight_Table[i], Vector4(1, 1, 0, -1), 0)

					local ScaleX = ProbeLight_Table[i] * ProbeLight_Table_More[i][2]

					RenderDebugCylinder(ScaleX, Vector4(0.2, 0.2, 0, -1), 0)
				elseif ProbeLight_Table_More[i][1] == 2 then
					RenderDebugBox(ProbeLight_Table[i], Vector4(1, 1, 0, -1), 0)

					local ScaleX = ProbeLight_Table[i] * ProbeLight_Table_More[i][2]
					ScaleX.J = ScaleX.J * 0.75

					RenderDebugBox(ScaleX, Vector4(0.2, 0.2, 0, -1), 0)
				else
					RenderDebugSphereM(ProbeLight_Table[i], Vector4(1, 1, 0, -1), 0)

					local ScaleX = ProbeLight_Table[i] * ProbeLight_Table_More[i][2]
					ScaleX.J = ScaleX.J * 0.75

					RenderDebugSphereM(ScaleX, Vector4(0.2, 0.2, 0, -1), 0)
				end

				RenderDebugSphereM(ProbeLight_Table[i] * 0.05, Vector4(1, 0, 0, -1), 0)
			end

			local NS = _CScript.S0875044055816744850362980234985703984251463(VISIBILITY_SECTOR)

			if NS ~= 0 then
				for i = 0, NS - 1 do
					local VisMatrix = _EngineFuncs[14](VISIBILITY_SECTOR, i)

					RenderDebugBox(VisMatrix, Vector4(0, 1, 1, -1), 0)

					local TC = VisMatrix.T:Clone()
					TC.w = 1

					if _CScript.S08770844876209257382402902349857039(VISIBILITY_SECTOR, i, 1) then
						Draw2DText(TC, "Sector  " .. tostring(i), Vector4(1, 0, 1, 1), false)
					else
						Draw2DText(TC, "Sector  " .. tostring(i), Vector4(1, 1, 1, 1), false)
					end
				end
			end
		end

		ProbeligthUpdaterCount = ProbeligthUpdaterCount or 0
		ProbeligthUpdaterBisCount = ProbeligthUpdaterBisCount or 0
		local __SX = PROBELIGHTRESOLUTION / FRAMBUFSIZEG.x
		local Vsize = Vector4(1 - __SX * 1, 0, 1 - __SX * 0, PROBELIGHTRESOLUTION / FRAMBUFSIZEG.y) * 1
		local CC = Matrix()
		NumberOfProbeLightToUpdate = 1

		if _CScript.S09170199977691478543139802349857039842() - TIMESinceLastMustRecompute < #ProbeLightSorted * 6 then
			NumberOfProbeLightToUpdate = 2
		end

		if #ProbeLightSorted > 0 then
			for Counter = 1, NumberOfProbeLightToUpdate do
				if ProbeligthUpdaterCount >= (NumberOfLocalProblights + numberOfLessLocalToCompute) * 6 then
					ProbeligthUpdaterCount = 0
				end

				local PLuns = math.floor(ProbeligthUpdaterCount / 6) + 1
				local t = ProbeligthUpdaterCount % 6 + 1

				if PLuns >= NumberOfLocalProblights + 1 then
					if NumberOfLessLocalProblights <= ProbeligthUpdaterBisCount then
						ProbeligthUpdaterBisCount = 0
					end

					PLuns = ProbeligthUpdaterBisCount + 1 + NumberOfLocalProblights

					if t == 6 then
						ProbeligthUpdaterBisCount = ProbeligthUpdaterBisCount + 1
					end
				end

				local PL = ProbeLightSorted[PLuns]
				Viewports[#Viewports + 1] = {
					VwprtFull = Vsize,
					Vwprt = Vsize
				}
				Vsize = Vsize + Vector4(0, PROBELIGHTRESOLUTION / FRAMBUFSIZEG.y, 0, PROBELIGHTRESOLUTION / FRAMBUFSIZEG.y)

				if CUBEMAPCODE then
					Viewports[#Viewports].Camera = _EngineFuncs[359](CUBEMAPCODE, "GET_CUBEMAP_CAMERA", t - 1)
				end

				Viewports[#Viewports].Camera = Viewports[#Viewports].Camera or Matrix()
				Viewports[#Viewports].Camera.T = ProbeLight_Table[PL].T
				Viewports[#Viewports].Camera.T.w = 1
				Viewports[#Viewports].Focale = Vector4(-1, -1, 1, 1)
				Viewports[#Viewports].IsProbeLight = PROBLIGHT_A[PL]
				Viewports[#Viewports].PLSFI = t - 1
				local MinL = ProbeLight_Table[PL].I:Norm()

				if ProbeLight_Table[PL].J:Norm() < MinL then
					MinL = ProbeLight_Table[PL].J:Norm()
				end

				if ProbeLight_Table[PL].K:Norm() < MinL then
					MinL = ProbeLight_Table[PL].K:Norm()
				end

				Viewports[#Viewports].NearClip = MinL * 0.166
				ProbeligthUpdaterCount = ProbeligthUpdaterCount + 1

				if t == 6 then
					ProbeLightNeedSort = true
				end
			end
		end
	end

	return Viewports
end

MAX_PROBLIGHT = 64
PROBLIGHT_A = {}
PROBLIGHT_CLOSEST = nil
PROBLIGHT_GEOM = {}
THING_TO_CLEAR = {}

for i = 1, MAX_PROBLIGHT do
	PROBLIGHT_A[i] = _CScript.S04260337395015127791801002349857("W:" .. PROBELIGHTRESOLUTION .. " H:" .. PROBELIGHTRESOLUTION .. " B:4 T:4 Z:0 M:1 Q:1 [CUBEMAP PROBELIGHT A " .. i .. "] VOID")
	PROBLIGHT_GEOM[i] = _CScript.S04260337395015127791801002349857("1 1 3 [CSM " .. i .. " CUBE] MODEL")
	THING_TO_CLEAR[PROBLIGHT_A[i]] = true
end

PROBLIGHT = PROBLIGHT_A
MyShaderClearViewport = _EngineFuncs[292]("RETURN(0);")

function EventFinishedLoaded(finished)
	return
end

Counttttt = 0

function ClearProbeligths()
	if not MustClear then
		return
	end

	_CScript.S0167054426215364986506080234985703984251("ProbeLight EndLoad")

	local CC = 0
	MustClear = false

	for indx, key in pairs(THING_TO_CLEAR) do
		if key then
			MustClear = true

			for CubeMapFaceNumber = 0, 5 do
				_FFILocalFuncs[109](0)
				_CScript.S0153141609118909584591300234985703984251463252(indx, CubeMapFaceNumber)
				_FFILocalFuncs[200](true, true)
			end

			THING_TO_CLEAR[indx] = false
			CC = CC + 1
		end

		if CC > 8 then
			break
		end
	end

	_FFILocalFuncs[178]()
	_CScript.S00811662285112949213103702349857039842()
end

_EngineFuncs[377](7, "ClearProbeligths")

MyShaderProbeLight = _EngineFuncs[292]([[
				float4 result = 0;
				LightingStruct lighting;
#if 1
				float OoZDepth = -LOAD(tx3,TargetCoord).x;
				if (OoZDepth == 0) discard;

				float4 camPos;
				if (input.InstanceID & 1) camPos = cameraTRight;
				else camPos = cameraTLeft;

				float4 World = (WorldPos-camPos);
				float ZDepth  = rcp(OoZDepth);
				float4 W2 = World*-rcp(ScreenPos.z);
				World = (camPos + W2 * ZDepth);
				World.w = 1;

				float4 Spc = mul(m0,World);
				float4 SpcAbs = abs(Spc);
				float4 SPC = vector0;
				float SquareRadius;

				// Cylinder
				//cub
				// bowl
				float Sel = vector3.z;
				//Sel = 3;
				SquareRadius = max(SpcAbs.y,length(SpcAbs.zx));
				SquareRadius = lerp(max(max(SpcAbs.x,SpcAbs.y),SpcAbs.z),SquareRadius,clamp(abs(2.0-Sel),0,1));
				SquareRadius = lerp(length(SpcAbs.xyz),SquareRadius,clamp(abs(3.0-Sel),0,1));
				if (SquareRadius>1.0) discard;
					float3 PosNormaleMap = (LOAD(tx1,TargetCoord) - 0.5) * 2.0;

					float3 Eye = normalize(WorldPos-camPos);
					float3 SPEC_PosNormaleMap = normalize(Eye - PosNormaleMap * 2.0f*dot(Eye,PosNormaleMap));
					float4 PrenderRes = LOAD(tx2,TargetCoord);
					float3 ToSpc = normalize((World-SPC).xyz);
					float DotProd = max(1+dot(PosNormaleMap,ToSpc),0);
					DotProd += 1;
					DotProd *= 0.5;
					//DotProd = lerp(DotProd,0.5,1-SquareRadius);
//#define OLD_MODEL				
#ifdef OLD_MODEL
					float4 resDiffuse = GetEnvDiffuse(-PosNormaleMap);
					resDiffuse += GetEnvDiffuse(ToSpc);
					resDiffuse *= DotProd;
					float FresnelIndex = dot(SPEC_PosNormaleMap,Eye.xyz)*0.5;
					float4 albedo = LOAD(tx0,TargetCoord);
					lighting = CombinePBR(albedo,resDiffuse , GetEnv(SPEC_PosNormaleMap,PrenderRes.y,0.85),PrenderRes,FresnelIndex);
#else					
// 	new projection model with box
					float FresnelIndex = dot(SPEC_PosNormaleMap,Eye.xyz)*0.5;
					float3 PickSpecular = SPEC_PosNormaleMap;
					float4 albedo = LOAD(tx0,TargetCoord);
					if (SquareRadius > 0.1) 
					{
						//  Compute Specular coord in cubemap
						float3 PickSpecular_Pos = Spc;
						float3 PickSpecular_Dir = mul(m0,float4(SPEC_PosNormaleMap,0)) * 100000.0;
						// Clipping
						float3 C1 = (min(PickSpecular_Pos.xyz + PickSpecular_Dir.xyz,1.0)-PickSpecular_Pos.xyz) * rcp(PickSpecular_Dir.xyz);
						float3 C2 = (-max(PickSpecular_Pos.xyz + PickSpecular_Dir.xyz,-1.0)+PickSpecular_Pos.xyz) * rcp(-PickSpecular_Dir.xyz);
						PickSpecular_Dir *= min(min(C1.x,min(C1.y,C1.z)),min(C2.x,min(C2.y,C2.z)));
						PickSpecular = mul(m1,float4(PickSpecular_Pos+PickSpecular_Dir,0));
					}

					float4 resDiffuse = GetEnvDiffuse(-PosNormaleMap);
					resDiffuse += GetEnvDiffuse(ToSpc);
					resDiffuse *= DotProd;
					
					
					float4 ResSpecular = GetEnv(PickSpecular,PrenderRes.y,0.85);
				
					lighting = CombinePBR(albedo,resDiffuse , ResSpecular,PrenderRes,FresnelIndex);
#endif					
					// SelfIllum
					lighting.Diffuse += SelfIllum(PrenderRes.w);
					lighting.Diffuse *= vector3.x;
					lighting.Specular *= vector3.x * ]] .. PROBE_SPEC_FACTOR .. [[
;

					float LinBlnd = min((1-SquareRadius)*vector3.y,1);//pow(1-Radiud,0.5);//pow(max(1-Radiud,0),0.25 );
					
#define SCALEJ 0.75
					
					LinBlnd *= 1-saturate((SpcAbs.y - SCALEJ) / (1-SCALEJ));
					

					lighting.Diffuse += vector4.xyz;
					

					result.xyz = lighting.Diffuse * albedo + lighting.Specular;
					result.a = lerp(DotProd,LinBlnd,max((LinBlnd-0.5)*2.0,0));
					result.a *= min(LinBlnd*2.0,1);
					result.a = LinBlnd;
					
					RETURN(result);
#endif
			]], MRT_LIGHACCUM)

function SetViewport(Viewport)
	local GLOBAL_SCALE_X = 100
	local GLOBAL_SCALE_Y = 100

	_FFILocalFuncs[176](_FFILocalFuncs[211](Viewport, Vector4(GLOBAL_SCALE_X, GLOBAL_SCALE_Y, GLOBAL_SCALE_X, GLOBAL_SCALE_Y) * 0.01))
end

function ApplyProbeLightDeffered(RENDERLUA, CamMat, ScreenViewport, Viewport, Focale, ProjM, CamMat_Huge, ProbeLightFactor, IsProbeLight, AmbiantLight)
	local Problight = ProbeLight_Table
	local ProblighIndirectList = ProbeLightSorted_ForDraw

	if not ProbeLight_Table_More then
		return
	end

	_CScript.S0167054426215364986506080234985703984251("ApplyProbelights")
	_FFILocalFuncs[109](0, BACKEDBACKGROUNDBLACK)

	local ACCRENDER = RL_GetACCUMRENDER()

	if not ACCRENDER then
		return
	end

	_FFILocalFuncs[178](ACCRENDER)
	SetViewport(Viewport)
	_FFILocalFuncs[173](false, false)

	local QuadMinMax = Focale * 2000
	local ARENDER = RL_GetARENDER()
	local PRENDER = RL_GetPRENDER()
	local ZRENDER = RL_GetZRENDER()
	local NRENDER = RL_GetNRENDER()
	local DomeMatrix = CamMat:Clone()
	DomeMatrix.T = DomeMatrix.T + DomeMatrix.K * -2000
	DomeMatrix.T.w = 1

	_CScript.S0206177247218623581130830234985703984251463252784()
	_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, DomeMatrix)
	_EngineFuncs[257]()
	SetViewport(Viewport)

	CascadeTresh = Vector4(1000, 0.25, 0.9, 10)

	if MODE_1_LIGHT == 0 then
		CascadeTresh.w = CascadeTresh.w * 1500
	end

	local ParseShader = MyShaderProbeLight

	_FFILocalFuncs[109](0, BACKEDBACKGROUND)
	_CScript.S089301670716120038480552023498570398(4, ScreenViewport)
	_CScript.S0891183274272391766701500234985703984(0, ARENDER)
	_CScript.S0891183274272391766701500234985703984(1, NRENDER)
	_CScript.S0891183274272391766701500234985703984(2, PRENDER)
	_CScript.S0891183274272391766701500234985703984(3, ZRENDER)

	EnvMatrix = _EngineFuncs[352](CASCADE_SHADOWMAP_DEFERED, 10)

	if not EnvMatrix then
		EnvMatrix = Matrix()
	end

	EnvMatrix.T = Vector4(0, 0, 0, 1)

	_CScript.S088718360999246473446838023498570398(3, EnvMatrix)
	_CScript.S02071769971596940578820602349857039842514()

	if ProblighIndirectList and ProblighIndirectList[1] then
		local ClosestDist = -10000

		_CScript.S0144022757359343881487210234985703984(ProjM, CamMat, DomeMatrix)
		_CScript.S089301670716120038480552023498570398(1, CamMat.T)
		_CScript.S089301670716120038480552023498570398(2, CamMat.K)
		_CScript.S089301670716120038480552023498570398(4, AmbiantLight)
		_CScript.S020514617049748632360762023498570398425146()

		if _FFILocalFuncs[9]({
			PROBELIGHTS_RENDERBAG,
			MyShaderProbeLight,
			ARENDER,
			NRENDER,
			PRENDER,
			ZRENDER,
			VISIBILITY_SECTOR
		}, ProbeLightFactor, CamMat.T) then
			local bagSize = _CScript.S002917129185647812613225023498570(PROBELIGHTS_RENDERBAG)

			for u = 1, bagSize do
				local PLM, vector3, Sector, PAi, PGi = _EngineFuncs[389](PROBELIGHTS_RENDERBAG, u - 1)

				if Sector == -1 or not _CScript.S08770844876209257382402902349857039(VISIBILITY_SECTOR, Sector, 1) then
					local iPLM = _FFILocalFuncs[159](PLM)

					_CScript.S0891183274272391766701500234985703984(0, ARENDER)
					_CScript.S0891183274272391766701500234985703984(1, NRENDER)
					_CScript.S0891183274272391766701500234985703984(2, PRENDER)
					_CScript.S0891183274272391766701500234985703984(3, ZRENDER)
					_FFILocalFuncs[109](0, PAi)
					_CScript.S088718360999246473446838023498570398(0, iPLM)
					_CScript.S088718360999246473446838023498570398(1, PLM)
					_CScript.S089301670716120038480552023498570398(0, PLM.T)

					vector3.x = vector3.x * ProbeLightFactor

					_CScript.S089301670716120038480552023498570398(3, vector3)
					_EngineFuncs[286](PGi, PLM)
					_CScript.S0115108789149661153419190234985703984(true)
					_CScript.S01241184565433540774304202349857039842514(false)

					if _CScript.S0409160190479558369058190234985703984251(PLM * 1.2, CamMat.T) then
						_CScript.S012312369855251847121323023498570398425146325(true)
						_FFILocalFuncs[173](false, true, true)
					else
						_CScript.S012312369855251847121323023498570398425146325(false)
						_FFILocalFuncs[173](false, true, false)
					end

					_FFILocalFuncs[95](PGi, MyShaderProbeLight)
				end
			end
		end

		_FFILocalFuncs[173](false, false)
		_CScript.S012312369855251847121323023498570398425146325(false)
		_CScript.S0115108789149661153419190234985703984(false)
		_CScript.S012312369855251847121323023498570398425146325(false)
	end

	_FFILocalFuncs[109](0, BACKEDBACKGROUND)
	_CScript.S00811662285112949213103702349857039842()
end

function ApplyProbeLightDeffered_BAG(VIEWPORTBAG, Probelight_P2, ProbeBounceFactor, AMBIANT_LIGHT)
	local Stereo_X4, DynamicOsampling = RL_GetMostUsedGlobals()
	local VPTRBN = _CScript.S002917129185647812613225023498570(VIEWPORTBAG)

	for u = 1, VPTRBN do
		local __b, StencilV, StereoMode, V_BB, PLSFI, Camera2, ProjM2, NearClip, IsProbeLight, VwprtInPixels, VwprtFull, Vwprt, Camera, Fov, IsFullyInterpolated, UAAX, ProjM, UAAY, IsSecondaryRendering, Focale, Flags, RequireFlags = _EngineFuncs[389](VIEWPORTBAG, u - 1)

		if not IsFullyInterpolated then
			if StereoMode == 1 then
				_CScript.S01710711273451615355371802349857039(ProjM2, Camera2, Stereo_X4)

				VwprtInPixels.x = VwprtInPixels.x * 2
				VwprtInPixels.z = VwprtInPixels.z * 2
				Vwprt.x = Vwprt.x * 2
				Vwprt.z = Vwprt.z * 2
			end

			if StereoMode ~= 2 and ComputeProbelights then
				local ProbeLightFactor = 1 / BACKGROUNDSTREGHT

				if IsProbeLight then
					ProbeLightFactor = Probelight_P2 * ProbeBounceFactor / BACKGROUNDSTREGHT
				end

				_CScript.S016109674915421321626244023498570398425146325(UAAX, UAAY)
				ApplyProbeLightDeffered(RENDERLUA, Camera, Vwprt, VwprtInPixels, Focale, ProjM, nil, ProbeLightFactor, IsProbeLight, AMBIANT_LIGHT)
			end

			if StereoMode == 1 then
				_CScript.S0173082592622400078466750234985703()
			end
		end
	end
end

function IsLoadingFinished()
	return _CScript.S03701129948986181191568602349857039842514()
end
