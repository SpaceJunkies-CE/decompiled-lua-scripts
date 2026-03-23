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

local DbSetting = dofile(".\\DATA\\DATABASES\\DBSetting.lua")

if _CScript.S0012161490807920329185850234985703984251463("dev") then
	table.insert(DbSetting.ElementsFilterAllowedTags, "Dev")
end

function IsDbElementInThisVersion(dbElement)
	if #DbSetting.ElementsFilterAllowedTags > 0 then
		if not dbElement.DbElementTags then
			return false
		end

		local hasTag = false

		for _, v in pairs(DbSetting.ElementsFilterAllowedTags) do
			if dbElement.DbElementTags[v] then
				hasTag = true

				break
			end
		end

		if not hasTag then
			return false
		end
	end

	if #DbSetting.ElementsFilterForbiddenTags > 0 and dbElement.DbElementTags then
		for _, v in pairs(DbSetting.ElementsFilterForbiddenTags) do
			if dbElement.DbElementTags[v] then
				return false
			end
		end
	end

	return true
end

function IsDbElementBeforeByShopInfo(a, b)
	local aID = a.K
	local bID = b.K
	local aInfos = a.V.ShopInfo
	local bInfos = b.V.ShopInfo

	if aInfos and bInfos then
		local qualityLvlA = aInfos.QualityLvl or 1
		local qualityLvlB = bInfos.QualityLvl or 1

		if qualityLvlA == qualityLvlB then
			if aInfos.Price and bInfos.Price then
				if aInfos.Price == bInfos.Price then
					if aID < bID then
						return true
					end
				elseif aInfos.Price < bInfos.Price then
					return true
				end
			elseif aInfos.Price and not bInfos.Price then
				return true
			end
		elseif qualityLvlA < qualityLvlB then
			return true
		end
	elseif not aInfos and not bInfos then
		if aID < bID then
			return true
		end
	elseif aInfos and not bInfos then
		return true
	end

	return false
end

function IsDbElementBeforeBySortRank(a, b)
	local aID = a.K
	local bID = b.K
	local aSortRank = a.V.SortRank
	local bSortRank = b.V.SortRank

	if aSortRank and bSortRank then
		if aSortRank == bSortRank then
			if aID < bID then
				return true
			end
		elseif aSortRank < bSortRank then
			return true
		end
	elseif not aSortRank and not bSortRank then
		if aID < bID then
			return true
		end
	elseif aSortRank and not bSortRank then
		return true
	end

	return false
end

function PatchDbList(dbList, patch)
	for k, v in pairs(patch) do
		local db = dbList[k]

		if db then
			if v.DbElements or v.CommonElements or v.DbDescriptor then
				if v.DbElements then
					PatchElements(db.DbElements, v.DbElements)
				end

				if v.CommonElements then
					PatchElements(db.CommonElements, v.CommonElements)
				end

				if v.DbDescriptor then
					PatchElements(db.DbDescriptor, v.DbDescriptor)
				end
			else
				PatchElements(db.DbElements, v)
			end
		end
	end
end

function PatchElements(elements, patch)
	if not elements or not patch then
		return
	end

	for patchKey, patchValue in pairs(patch) do
		local element = elements[patchKey]

		if element and type(patchValue) == "table" and type(element) == "table" then
			PatchElements(element, patchValue)
		else
			elements[patchKey] = patchValue
		end
	end
end

function CheckDbListPatchConsistency(dbList, patch, debugParams)
	local db = dbList[k]

	if db then
		if v.DbElements or v.CommonElements or v.DbDescriptor then
			if v.DbElements then
				debugParams.DbName = k
				debugParams.DbPart = "DbElements"

				CheckElementsPatchConsistency(db.DbElements, v.DbElements, debugParams)
			end

			if v.CommonElements then
				debugParams.DbName = k
				debugParams.DbPart = "CommonElements"

				CheckElementsPatchConsistency(db.CommonElements, v.CommonElements, debugParams)
			end

			if v.DbDescriptor then
				debugParams.DbName = k
				debugParams.DbPart = "DbDescriptor"

				CheckElementsPatchConsistency(db.DbDescriptor, v.DbDescriptor, debugParams)
			end
		else
			debugParams.DbName = k
			debugParams.DbPart = "DbElements"

			CheckElementsPatchConsistency(db.DbElements, v, debugParams)
		end
	end
end

function CheckElementsPatchConsistency(elements, patch, debugParams)
	if not elements or not patch then
		return
	end

	if debugParams.CheckIfElementIsMissingFromDatabase then
		for elementKey, _ in pairs(patch) do
			if not elements[elementKey] then
				_EngineFuncs[351](string.format("[DATABASE CONSISTENCY] ElementIsMissingFromDatabase : The Key %d from %s has not matching Key in DB %s", elementKey, debugParams.PatchName, debugParams.DbName .. "/" .. debugParams.DbPart))
			end
		end
	end

	if debugParams.CheckIfElementIsMissingFromPatch then
		for elementKey, _ in pairs(elements) do
			if not patch[elementKey] then
				_EngineFuncs[351](string.format("[DATABASE CONSISTENCY] ElementIsMissingFromPatch : The Key %d from DB %s has not matching Key in %s", elementKey, debugParams.DbName .. "/" .. debugParams.DbPart, debugParams.PatchName))
			end
		end
	end
end

local FilterDbOperator = {
	["=="] = function (a, b)
		return a == b
	end,
	["~="] = function (a, b)
		return a ~= b
	end
}

function FilterDbElementIDs(dbElements, dbElementIds, allowedFilters, forbiddenFilters)
	local regxEverythingExceptSlash = "([^/]+)"
	local explicitAllowedFilters, explicitForbiddenFilters = nil

	if allowedFilters then
		explicitAllowedFilters = {}

		for filterKey, filterCondition in pairs(allowedFilters) do
			local subTables = {}

			for x in string.gmatch(filterKey, regxEverythingExceptSlash) do
				table.insert(subTables, x)
			end

			if #subTables > 0 then
				local explicitAllowedFilter = {
					Key = subTables[#subTables],
					Operator = FilterDbOperator[filterCondition.Op or "=="],
					Value = filterCondition.Val
				}

				if #subTables > 1 then
					table.remove(subTables, #subTables)

					explicitAllowedFilter.SubTables = subTables
				end

				table.insert(explicitAllowedFilters, explicitAllowedFilter)
			end
		end
	end

	if forbiddenFilters then
		explicitForbiddenFilters = {}

		for filterKey, filterCondition in pairs(forbiddenFilters) do
			local subTables = {}

			for x in string.gmatch(filterKey, regxEverythingExceptSlash) do
				table.insert(subTables, x)
			end

			if #subTables > 0 then
				local explicitForbiddenFilter = {
					Key = subTables[#subTables],
					Operator = FilterDbOperator[filterCondition.Op or "=="],
					Value = filterCondition.Val
				}

				if #subTables > 1 then
					table.remove(subTables, #subTables)

					explicitForbiddenFilter.SubTables = subTables
				end

				table.insert(explicitForbiddenFilters, explicitForbiddenFilter)
			end
		end
	end

	local result = {}

	for _, dbElementID in pairs(dbElementIds) do
		local dbElement = dbElements[dbElementID]

		if dbElement then
			local accept = true

			if explicitAllowedFilters then
				accept = false

				for _, filter in pairs(explicitAllowedFilters) do
					local dbElementTable = dbElement

					if filter.SubTables then
						for _, v in pairs(filter.SubTables) do
							dbElementTable = dbElementTable[v]

							if not dbElementTable then
								break
							end
						end
					end

					local dbElementValue = dbElementTable and dbElementTable[filter.Key] or nil

					if filter.Operator(dbElementValue, filter.Value) then
						accept = true

						break
					end
				end
			end

			if explicitForbiddenFilters and accept then
				for _, filter in pairs(explicitForbiddenFilters) do
					local dbElementTable = dbElement

					if filter.SubTables then
						for _, v in pairs(filter.SubTables) do
							dbElementTable = dbElementTable[v]

							if not dbElementTable then
								break
							end
						end
					end

					local dbElementValue = dbElementTable and dbElementTable[filter.Key] or nil

					if filter.Operator(dbElementValue, filter.Value) then
						accept = false

						break
					end
				end
			end

			if accept then
				table.insert(result, dbElementID)
			end
		end
	end

	return result
end

function JSON_ConvertStringKeyToNumber(tab)
	local kvToAdd = {}
	local kToRemove = {}

	for k, v in pairs(tab) do
		if type(k) == "string" then
			local number = tonumber(k)

			if number then
				kvToAdd[number] = v

				table.insert(kToRemove, k)
			end
		end

		if type(v) == "table" then
			JSON_ConvertStringKeyToNumber(v)
		end
	end

	for _, v in pairs(kToRemove) do
		tab[v] = nil
	end

	for k, v in pairs(kvToAdd) do
		tab[k] = v
	end

	return tab
end

function JSON_dofile(filePath)
	local file = io.open(filePath)

	if file then
		JSON = JSON or dofile(".\\LUA\\AI\\LIB_JSON.LUA")
		local jsonString = file:read("*all")

		file:close()

		local jsonTable = JSON:decode(jsonString)
		jsonTable = JSON_ConvertStringKeyToNumber(jsonTable)

		return jsonTable
	end

	return nil
end
