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

function AttachPlug(plugFbxMediaIndex, parentFbxMediaIndex)
	local objectsCount = _CScript.S08081604352425379654006602349857039842514(plugFbxMediaIndex) - 1

	for plugIndex = 0, objectsCount do
		local name = _EngineFuncs[271](plugFbxMediaIndex, plugIndex)

		if string.find(name, "PLUG_") then
			local indexChar = _EngineFuncs[272](parentFbxMediaIndex, name)

			if indexChar then
				_EngineFuncs[356](this.World, "WORLD_AI_HierarchyCreate", plugFbxMediaIndex, plugIndex, parentFbxMediaIndex, indexChar, Matrix())
			else
				_EngineFuncs[351](string.format("The plug %s from the FBX %s doesn't exist in the character %s", name, _EngineFuncs[295](plugFbxMediaIndex), _EngineFuncs[295](parentFbxMediaIndex)))
			end
		end
	end
end

function DetachPlug(plugFbxMediaIndex, parentFbxMediaIndex)
	local objectsCount = _CScript.S08081604352425379654006602349857039842514(plugFbxMediaIndex) - 1

	for plugIndex = 0, objectsCount do
		local name = _EngineFuncs[271](plugFbxMediaIndex, plugIndex)

		if string.find(name, "PLUG_") then
			local indexChar = _EngineFuncs[272](parentFbxMediaIndex, name)

			if indexChar then
				_EngineFuncs[356](this.World, "WORLD_AI_HierarchyDelete", plugFbxMediaIndex, plugIndex)
			end
		end
	end
end

function NewPlugsHandler()
	local self = {
		PlugsList = {},
		PlugsCount = 0,
		IsPlugLoading = false,
		IsCreated = false,
		ParentFbxMediaIndex = nil,
		IsHiddenInMirror = false
	}

	function self.AddPlugID(plugID)
		if plugID and not self.PlugsList[plugID] then
			local plugFbxPath = _EngineFuncs[357](MAN_DATABASES, "GetDbElementField", "Plugs", plugID, "FbxPath")
			local plug = {
				FbxPath = plugFbxPath
			}
			self.PlugsList[plugID] = plug
			self.PlugsCount = self.PlugsCount + 1

			if self.IsCreated and plugFbxPath then
				PlugUID = PlugUID and PlugUID + 1 or 1
				plug.FbxMediaIndex = _CScript.S04260337395015127791801002349857(plugFbxPath .. "[Plug" .. _CScript.S04490185084381500306389702349857039() .. ":" .. PlugUID .. "]UNIC")
				plug.IsLoading = true
				self.IsPlugLoading = true
			end
		end
	end

	function self.RemovePlugID(plugID)
		local plug = self.PlugsList[plugID]

		if plug then
			if plug.FbxMediaIndex then
				_EngineFuncs[296](plug.FbxMediaIndex)
			end

			self.PlugsList[plugID] = nil
			self.PlugsCount = self.PlugsCount - 1
		end

		self.IsPlugLoading = false

		for _, v in pairs(self.PlugsList) do
			if v.IsLoading then
				self.IsPlugLoading = true

				break
			end
		end
	end

	function self.ClearPlugs()
		for _, v in pairs(self.PlugsList) do
			if v.FbxMediaIndex then
				_EngineFuncs[296](v.FbxMediaIndex)
			end
		end

		self.IsPlugLoading = false
		self.PlugsList = {}
		self.PlugsCount = 0
	end

	function self.CreatePlugs()
		if not self.IsCreated then
			for k, v in pairs(self.PlugsList) do
				if v.FbxPath and not v.FbxMediaIndex then
					PlugUID = PlugUID and PlugUID + 1 or 1
					v.FbxMediaIndex = _CScript.S04260337395015127791801002349857(v.FbxPath .. "[Plug" .. _CScript.S04490185084381500306389702349857039() .. ":" .. PlugUID .. "]UNIC")
					v.IsLoading = true
					self.IsPlugLoading = true
				end
			end

			self.IsCreated = true
		end
	end

	function self.DestroyPlugs()
		if self.IsCreated then
			for k, v in pairs(self.PlugsList) do
				if v.FbxMediaIndex then
					_EngineFuncs[296](v.FbxMediaIndex)

					v.FbxMediaIndex = nil
					v.IsLoading = nil
				end
			end

			self.IsPlugLoading = false
			self.IsCreated = false
		end
	end

	function self.SetParentFbxMediaIndex(parentFbxMediaIndex)
		if parentFbxMediaIndex ~= self.ParentFbxMediaIndex then
			if self.ParentFbxMediaIndex then
				for _, v in pairs(self.PlugsList) do
					if not v.IsLoading then
						DetachPlug(v.FbxMediaIndex, self.ParentFbxMediaIndex)
					end
				end
			end

			if parentFbxMediaIndex then
				for _, v in pairs(self.PlugsList) do
					if not v.IsLoading then
						AttachPlug(v.FbxMediaIndex, parentFbxMediaIndex)
					end
				end
			end

			self.ParentFbxMediaIndex = parentFbxMediaIndex
		end
	end

	function self.UpdateState()
		if self.IsPlugLoading then
			self.IsPlugLoading = false

			for _, v in pairs(self.PlugsList) do
				if v.IsLoading then
					if _CScript.S0427097092706268675145110234985703984251(v.FbxMediaIndex) then
						if self.ParentFbxMediaIndex then
							AttachPlug(v.FbxMediaIndex, self.ParentFbxMediaIndex)
						end

						if self.IsHiddenInMirror then
							_FFILocalFuncs[102](v.FbxMediaIndex, -1, 2)
						end

						v.IsLoading = nil
					else
						self.IsPlugLoading = true
					end
				end
			end
		end
	end

	function self.UpdateDisplay()
		if self.ParentFbxMediaIndex then
			for _, v in pairs(self.PlugsList) do
				if v.FbxMediaIndex and not v.IsLoading then
					AddFBXToSceneNoFreeze(v.FbxMediaIndex)
				end
			end
		end
	end

	function self.SetFbxVector(vectorId, vectorValue)
		for _, v in pairs(self.PlugsList) do
			if v.FbxMediaIndex and not v.IsLoading then
				_CScript.S0863045077501208287361270234985703984251(v.FbxMediaIndex, vectorId, vectorValue)
			end
		end
	end

	function self.SetHiddenInMirror(hiddenInMirror)
		if hiddenInMirror ~= self.IsHiddenInMirror then
			for _, v in pairs(self.PlugsList) do
				if v.FbxMediaIndex and not v.IsLoading then
					if hiddenInMirror then
						_FFILocalFuncs[102](v.FbxMediaIndex, -1, 2)
					else
						_FFILocalFuncs[101](v.FbxMediaIndex, -1, 2)
					end
				end
			end

			self.IsHiddenInMirror = hiddenInMirror
		end
	end

	return self
end
