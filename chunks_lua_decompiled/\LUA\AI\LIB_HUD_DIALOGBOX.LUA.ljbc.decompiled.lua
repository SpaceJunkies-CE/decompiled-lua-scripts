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

dofile(".\\LUA\\TOOLS.LUA")
dofile(".\\LUA\\INPUTS_HEADER.LUA")

local SOUND_MANAGER = _CScript.S04260337395015127791801002349857(".\\LUA\\AI\\MAN_SOUND.LUA")
local FONTS = dofile(".\\DATA\\FONTS\\Settings.LUA")
local Dialogboxes = {}
local DialogboxesToDelete = {}
local FontMediaIndex = nil
local LastTrameUpdated = -1
local UnifiedMessageFontShaderForDialogBox = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
#define BS 4
	float Border = 1-clamp(pow(C.g/BS-0.5,6),0,1);
	C.a = C.r;
	C.rgb = C.a-Border*1.0;
	C.a += Border*100;
	C.rgb *= vector0.rgb;
	C.rgb = C.bgr;
	C = pow(clamp(C,0,1),2.2);
	C.a *= vector0.a;
	RETURN(C);
]], DIALOG_HEADER)
local FontShaderForDialogBox = _EngineFuncs[292]("\tfloat4 ReturnColor = FETCH_B(tx0,TexCoord).w * vector0.bgra;\n    RETURN(ReturnColor);\n", DIALOG_HEADER)

function PreloadHUDDialogBox()
	FontMediaIndex = MEDIA_Preload(Font_ToString(FONTS.HUD))
	UnifiedMessageFontMediaIndex = MEDIA_Preload(Font_ToString(FONTS.TheCrew_150_Bold_Alternatif))
	ManDialogBoxes = MEDIA_Preload(".\\LUA\\AI\\MAN_DIALOG_BOXES.LUA")
	ManGame = MEDIA_Preload(".\\LUA\\AI\\MAN_GAME.LUA")
end

local Elements = {}
local ElementsCounter = 0

function CreateNewHUDDialogBox(position, priority, allowInteraction, isUnifiedMessage, moreParams)
	local positionOffset = Vector4((position.x - 50) * 10, (position.y - 50) * 10, (position.z + 50) * 13, 0)
	local matrix = Matrix()
	matrix.T.x = positionOffset.x
	matrix.T.y = positionOffset.y
	matrix.T.z = positionOffset.z
	local matrix2D = Matrix() * 0.7

	if INPUT_IsNoVR() and moreParams and moreParams.NoVR2DScale then
		matrix2D = Matrix() * moreParams.NoVR2DScale
	end

	matrix2D.T.x = positionOffset.x
	matrix2D.T.y = (position.y - 50) * 5
	matrix2D.T.z = positionOffset.z
	local dialogBoxBase = {
		RoundBorderRadius = 35,
		Class = "TypeGroup_H",
		NoBlackened = true,
		Scale = 1,
		UseOverlay = true,
		Id = "LIB_HUD_DIALOGBOX:" .. tostring(_CScript.S03770792633994897650922102349857039842514()) .. ":" .. tostring(ElementsCounter + 1),
		Color = Vector4(0, 0, 0, 0),
		ExtendBorder = Vector4(20, 20, 0, 0) * 2,
		MatrixOffset = matrix:Clone(),
		MatrixOffset2D = matrix2D,
		PositionOffset = positionOffset:Clone(),
		AllowInteraction = allowInteraction or false,
		Blend = {
			Ratio = 1,
			Mode = 3,
			ZeroDistance = 0,
			DiffMultiplier = Vector4(1, 1, 2, 1)
		}
	}

	if isUnifiedMessage then
		dialogBoxBase.Blend.ConstraintBoxMul = Vector4(1e-05, 1e-05, 0.5, 0)
	end

	if moreParams and type(moreParams) == "table" then
		for key, value in pairs(moreParams) do
			dialogBoxBase[key] = value
		end
	end

	Dialogboxes[ElementsCounter + 1] = {
		IsUnifiedMessage = isUnifiedMessage,
		Priority = priority
	}
	local baseElement = AddHUDDialogBoxElement(dialogBoxBase)

	return baseElement
end

function RemoveAllHUDDialogBox()
	for dialogBoxID, _ in pairs(Dialogboxes) do
		RemoveHUDDialogBox(dialogBoxID)
	end
end

function RemoveHUDDialogBoxAfter(dialogBoxID, timeBeforeDestruction)
	table.insert(DialogboxesToDelete, {
		Timer = timeBeforeDestruction,
		ID = dialogBoxID
	})
end

function RemoveHUDDialogBox(dialogBoxID)
	RemoveHUDDialogBoxElement(dialogBoxID, true)

	Dialogboxes[dialogBoxID] = nil
end

function SetHUDDialogBoxMatrix(dialogBoxID, matrix)
	local dialogboxe = Dialogboxes[dialogBoxID]
	dialogboxe.Matrix = matrix
end

function AddHUDDialogBoxElement(struct, parentElementId)
	local newElementsCounter = ElementsCounter + 1
	Elements[newElementsCounter] = {
		ChildCounter = 0,
		Child = {},
		ParentElementId = parentElementId,
		CreationTimestamp = _CScript.S09231836102136961342571202349857039()
	}

	if parentElementId then
		local parent = Elements[parentElementId]
		Elements[newElementsCounter].DialogBoxID = parent.DialogBoxID
	else
		Elements[newElementsCounter].DialogBoxID = newElementsCounter
	end

	ChangeHUDDialogBoxElementStruct(newElementsCounter, struct)

	if parentElementId then
		local parent = Elements[parentElementId]
		parent.ChildCounter = parent.ChildCounter + 1
		parent.Child[parent.ChildCounter] = newElementsCounter
	else
		Elements[newElementsCounter].Structure.Id = "HUD_DialogBox:" .. _CScript.S03770792633994897650922102349857039842514() .. ":" .. newElementsCounter
	end

	ElementsCounter = newElementsCounter

	return newElementsCounter
end

function SetHUDDialogBoxTimerInShaderArgs(elementId, useTimer)
	if Elements[elementId] then
		Elements[elementId].UseTimeInShader = useTimer or nil
	end
end

local function addOverStructureToElement(elementID, effectMatrix)
	if not Dialogboxes[elementID] then
		local overStruct = {
			Class = "TypeGroup_H",
			Color = Vector4(0, 0, 0, 0),
			ExtendBorder = Vector4(0, 0, 0, 0),
			EffectMatrix = effectMatrix or Matrix()
		}
		Elements[elementID].OverStructure = overStruct
	end
end

local function HandleTextOnStruct(struct, isUnifiedMessage)
	if struct.Class == "TypeText" then
		if isUnifiedMessage then
			struct.Scale = struct.Scale or 1.4
			struct.Font = UnifiedMessageFontMediaIndex
			struct.Shader = struct.Shader or UnifiedMessageFontShaderForDialogBox
		else
			struct.Scale = struct.Scale or 1
			struct.Font = struct.Font or FontMediaIndex
			struct.Shader = struct.Shader or FontShaderForDialogBox
		end
	end

	if struct.SubContents and not struct.Callback then
		for _, substruct in pairs(struct.SubContents) do
			HandleTextOnStruct(substruct, isUnifiedMessage)
		end
	end
end

function ChangeHUDDialogBoxElementStruct(elementID, struct)
	local dialogBoxID = Elements[elementID].DialogBoxID
	local dialogBoxInfos = Dialogboxes[dialogBoxID]
	struct.Color = struct.Color or Vector4(1, 1, 1, 0.8)

	HandleTextOnStruct(struct, dialogBoxInfos.IsUnifiedMessage)

	if struct.Class ~= "TypeMesh3D" and struct.EffectMatrix then
		addOverStructureToElement(elementID, struct.EffectMatrix)

		struct.EffectMatrix = nil
	end

	struct.SubContents = struct.SubContents or {}
	Elements[elementID].Structure = struct
end

function OverrideHUDDialogBoxElementStruct(elementID, overrideStruct)
	Elements[elementID].Structure = MergeValues(Elements[elementID].Structure, overrideStruct)
end

function RemoveHUDDialogBoxChildElement(elementID, isInstantaneous, timeToDisapear, param)
	if Elements[elementID] then
		for key, subElementID in pairs(Elements[elementID].Child) do
			RemoveHUDDialogBoxElement(subElementID, isInstantaneous, timeToDisapear, param)
		end
	end
end

function RemoveHUDDialogBoxElement(elementID, isInstantaneous, timeToDisapear, param)
	if Elements[elementID] then
		RemoveHUDDialogBoxChildElement(elementID, isInstantaneous, timeToDisapear, param)

		if not Dialogboxes[elementID] then
			if isInstantaneous then
				if Elements[elementID].ParentElementId then
					for key, value in pairs(Elements[Elements[elementID].ParentElementId].Child) do
						if value == elementID then
							Elements[Elements[elementID].ParentElementId].Child[key] = nil

							break
						end
					end
				end

				Elements[elementID] = nil
			else
				Elements[elementID].DisapearTimer = timeToDisapear or 500
				Elements[elementID].DisapearTime = Elements[elementID].DisapearTimer

				if param then
					if param.IsSwipe then
						if param.Direction then
							param.Direction = param.Direction:Normalize(true)
						else
							param.Direction = Vector4(0, 0, 1)
						end
					end
				else
					param = {
						IsSwipe = true,
						Direction = Vector4(0, 0, 1)
					}
				end

				Elements[elementID].DisapearParam = param

				if not Elements[elementID].OverStructure then
					addOverStructureToElement(elementID)
				end
			end
		end
	end
end

function BumpHUDDialogBoxElement(elementID, scaleMaxMultiplicator, zMaxBump, maxPositionRatio, bumpTotalTime)
	Elements[elementID].Bump = {
		StartTimestamp = _CScript.S09231836102136961342571202349857039(),
		ScaleMaxMultiplicator = scaleMaxMultiplicator,
		ZMax = zMaxBump,
		MaxPositionRatio = maxPositionRatio or 0.5,
		TotalTime = bumpTotalTime or 1000
	}
end

function PlayAppearHUDDialogBoxElement(elementID, soundOverride, timeToAppearOverride, param)
	for _, subElementID in pairs(Elements[elementID].Child) do
		PlayAppearHUDDialogBoxElement(subElementID, "", timeToAppearOverride, param)
	end

	soundOverride = soundOverride or "Play_UI_Hud_MatchStart"

	if soundOverride ~= "" then
		_EngineFuncs[356](SOUND_MANAGER, "LaunchSoundOnPlayer", soundOverride)
	end

	if not Dialogboxes[elementID] then
		Elements[elementID].AppearTimer = timeToAppearOverride or 200
		Elements[elementID].AppearTime = Elements[elementID].AppearTimer

		if param then
			if not param.IsFade then
				if param.Direction then
					param.Direction = param.Direction:Normalize(true)
				else
					param.Direction = Vector4(0, 0, 1)
				end
			end
		else
			param = {
				IsFade = false,
				Direction = Vector4(0, 0, 1)
			}
		end

		Elements[elementID].ApparitionParam = param

		if not Elements[elementID].OverStructure then
			addOverStructureToElement(elementID)
		end
	end
end

function Play3DHUDDialogBoxElementRotate(elementID, speed)
	local element = Elements[elementID]

	if element.Structure.Class ~= "TypeMesh3D" then
		error("Element is not a 3D mesh(TypeMesh3D)")
	end

	Elements[elementID].Rotation3D = {
		Mat = element.Structure.EffectMatrix,
		Speed = speed
	}
end

function PlayPulseColorHUDDialogBoxElement(elementID, pulseColor, period)
	for _, subElementID in pairs(Elements[elementID].Child) do
		PlayPulseColorHUDDialogBoxElement(subElementID, pulseColor)
	end

	Elements[elementID].Pulse = {
		Color = pulseColor,
		StartTimestamp = _CScript.S09231836102136961342571202349857039(),
		Period = period
	}
end

function StopPulseColorHUDDialogBoxElement(elementID)
	for _, subElementID in pairs(Elements[elementID].Child) do
		StopPulseColorHUDDialogBoxElement(subElementID)
	end

	Elements[elementID].Pulse = nil
end

function BuildDialogBox(elementID, antiLoopTable)
	antiLoopTable = antiLoopTable or {}
	local element = Elements[elementID]
	local dialogBox = DeepCopy(element.Structure)

	if antiLoopTable[elementID] then
		error("[GPP] DialogBox in " .. tostring(_EngineFuncs[307]()) .. " is a loop of elements")

		return
	end

	antiLoopTable[elementID] = true

	if element.UseTimeInShader then
		local timeElapsed = _CScript.S09231836102136961342571202349857039() - element.CreationTimestamp

		if not dialogBox.ShaderArgs then
			dialogBox.ShaderArgs = {}
		end

		dialogBox.ShaderArgs.Vec4 = Vector4(timeElapsed)
	end

	if element.Pulse then
		local timeElapsed = _CScript.S09231836102136961342571202349857039() - element.Pulse.StartTimestamp
		local factor = 0.5 * math.cos(2 * math.pi * timeElapsed / element.Pulse.Period) + 0.5
		dialogBox.Color = _FFILocalFuncs[163](dialogBox.Color, element.Pulse.Color, factor)
	end

	if element.ChildCounter > 0 then
		for i = 1, element.ChildCounter do
			local childID = element.Child[i]

			if childID then
				table.insert(dialogBox.SubContents, BuildDialogBox(childID, antiLoopTable))
			end
		end
	end

	local overDialogBox = nil

	if element.OverStructure then
		overDialogBox = DeepCopy(element.OverStructure)
		overDialogBox.VAlign = element.Structure.VAlign

		if element.Bump then
			local timeElapsed = _CScript.S09231836102136961342571202349857039() - element.Bump.StartTimestamp

			if timeElapsed < element.Bump.TotalTime then
				local firstPart = element.Bump.MaxPositionRatio * element.Bump.TotalTime
				local secondPart = element.Bump.TotalTime - firstPart
				local isGoingUp = timeElapsed < firstPart
				local factor = isGoingUp and timeElapsed / firstPart or 1 - (timeElapsed - firstPart) / secondPart
				factor = factor^0.5
				overDialogBox.EffectMatrix.T.z = element.OverStructure.EffectMatrix.T.z + factor * element.Bump.ZMax
				overDialogBox.Scale = _CScript.S026414473385570074520150023498(1, element.Bump.ScaleMaxMultiplicator, factor)
			else
				element.Bump = nil
			end
		end

		if element.AppearTimer then
			element.AppearTimer = element.AppearTimer - _CScript.S0920048163272665575829650234985703984()
			local factor = 1 - math.min(math.max(0, element.AppearTimer / element.AppearTime), 1)^0.5

			if element.ApparitionParam.IsFade then
				dialogBox.Color = dialogBox.Color * factor

				if element.ApparitionParam.FadeSubContent and dialogBox.SubContents then
					local sc = dialogBox.SubContents

					for i = 1, #sc do
						sc[i].Color = (sc[i].Color or Vector4(1, 1, 1, 1)) * factor
					end
				end
			else
				overDialogBox.EffectMatrix.T = _FFILocalFuncs[163](2000 * element.ApparitionParam.Direction, element.OverStructure.EffectMatrix.T, factor)
				overDialogBox.EffectMatrix.T.w = 1
			end

			if element.AppearTimer <= 0 then
				element.AppearTimer = nil
				element.ApparitionParam = nil
				overDialogBox.EffectMatrix.T.z = element.OverStructure.EffectMatrix.T.z
			end
		end

		if element.DisapearTimer then
			element.DisapearTimer = element.DisapearTimer - _CScript.S0920048163272665575829650234985703984()
			local factor = 1 - (1 - math.min(math.max(0, element.DisapearTimer / element.DisapearTime), 1))^3

			if element.DisapearParam.IsSwipe then
				overDialogBox.EffectMatrix.T = _FFILocalFuncs[163](2000 * element.DisapearParam.Direction, element.OverStructure.EffectMatrix.T, factor)
			else
				dialogBox.Color.w = _CScript.S026414473385570074520150023498(element.Structure.Color.w, 0, factor)
			end

			if element.DisapearTimer <= 0 then
				RemoveHUDDialogBoxElement(elementID, true)
			end
		end

		overDialogBox.SubContents = {
			dialogBox
		}
	end

	if element.Rotation3D then
		local delta = element.Rotation3D.Speed * _CScript.S0920048163272665575829650234985703984() * 0.001

		_EngineFuncs[303](element.Rotation3D.Mat, Vector4(0, delta, 0))

		dialogBox.EffectMatrix = element.Rotation3D.Mat
	end

	if overDialogBox then
		return overDialogBox
	else
		return dialogBox
	end
end

function MyTableToString(myTable, level)
	level = level or 0
	local myString = "{"
	local tabs = ""

	for i = 1, level do
		tabs = tabs .. "\t"
	end

	for key, value in pairs(myTable) do
		local valueToDisplay = nil

		if type(value) == "table" then
			valueToDisplay = "\n\t" .. tabs .. MyTableToString(value, level + 1)
		elseif type(value) == "string" then
			valueToDisplay = "\"" .. value .. "\""
		else
			valueToDisplay = tostring(value)
		end

		myString = myString .. "\n\t" .. tabs .. tostring(key) .. "=" .. tostring(valueToDisplay) .. ","
	end

	myString = myString .. "\n" .. tabs .. "}"

	return myString
end

function UpdateHUDDialogBox()
	if LastTrameUpdated == _CScript.S09170199977691478543139802349857039842() then
		return
	end

	local count = 0

	for dialogBoxID, dialogBox in pairs(Dialogboxes) do
		count = count + 1

		break
	end

	if count == 0 then
		return
	end

	if _EngineFuncs[357](ManDialogBoxes, "MDB_MainMenuOpened") then
		return
	end

	if _EngineFuncs[357](ManGame, "FadeOutParams") then
		return
	end

	local MDB_allowInteraction = not _EngineFuncs[357](ManDialogBoxes, "MDB_InteractionLocked")

	for key, infos in ipairs(DialogboxesToDelete) do
		infos.Timer = infos.Timer - _CScript.S0920048163272665575829650234985703984()

		if infos.Timer <= 0 then
			RemoveHUDDialogBox(infos.ID)
			table.remove(DialogboxesToDelete, key)
		end
	end

	for dialogBoxID, dialogBox in pairs(Dialogboxes) do
		local finalDialogBox = BuildDialogBox(dialogBoxID)
		finalDialogBox.AllowInteraction = finalDialogBox.AllowInteraction and MDB_allowInteraction

		if dialogBox.Matrix then
			finalDialogBox.MatrixOffset = dialogBox.Matrix
			finalDialogBox.DisplayFlags = 5
		end

		ADD_DialogBox(finalDialogBox, dialogBox.Priority)
	end

	LastTrameUpdated = _CScript.S09170199977691478543139802349857039842()
end

LIB_AddToPreload(PreloadHUDDialogBox, 0)
