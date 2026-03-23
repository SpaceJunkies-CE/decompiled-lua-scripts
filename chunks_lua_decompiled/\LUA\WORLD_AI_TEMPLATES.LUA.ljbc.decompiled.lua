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
dofile(".\\LUA\\LIB_FILE.LUA")

local Templates = {}

function GetTemplateFilePath(Name)
	local worldName = string.match(string.lower(Name), "^world:(.*)")

	if worldName then
		return string.format(".\\DATA\\WORLDS\\%s.wld", worldName)
	end

	if string.upper(string.sub(Name, -4)) == "_TPL" then
		Name = string.sub(Name, 1, -5)
	end

	return string.format(".\\DATA\\TEMPLATES\\%s.tpl", Name)
end

function GoToTemplate(Name)
	_FFILocalFuncs[238](GetTemplateFilePath(Name))
end

local function GetKeyIdentifier(Key)
	return "Name"
end

local function GetObjectIndex(Table, Id, Name)
	for index, object in ipairs(Table) do
		if (object[Id] or index) == Name then
			return index
		end
	end

	return #Table + 1
end

local function ComputeDiff(Template, Parent)
	if type(Template) == "table" then
		if Parent == nil or type(Parent) ~= "table" then
			return _EngineFuncs[304](Template)
		else
			local diff = {}

			for key, value in pairs(Template) do
				diff[key] = ComputeDiff(value, Parent[key])
			end

			if next(diff) == nil then
				return nil
			else
				return diff
			end
		end
	elseif Template == Parent then
		return nil
	else
		return Template
	end
end

function ComputeTemplateDiff(Template, Parent)
	local diff = {}

	for key, value in pairs(Template) do
		if key == "Objects" or key == "Plugs" or key == "Links" then
			local objects = {}
			Parent[key] = Parent[key] or {}

			for rank, object in ipairs(value) do
				local id = GetKeyIdentifier(key)
				local index = GetObjectIndex(Parent[key], id, object[id] or rank)
				local objectDiff = ComputeDiff(object, Parent[key][index])

				if objectDiff ~= nil then
					local id = GetKeyIdentifier(key)
					objectDiff[id] = object[id] or rank

					table.insert(objects, objectDiff)
				end
			end

			if next(objects) ~= nil then
				diff[key] = objects
			end
		elseif key ~= "Layers" then
			diff[key] = ComputeDiff(value, Parent[key])
		end
	end

	return diff
end

function SaveTemplate(Name, Scene)
	if Scene.ParentTemplate ~= nil then
		local parent = GetTemplate(Scene.ParentTemplate)

		if parent == nil then
			error(string.format("Can't find parent template \"%s\" for template \"%s\"", Scene.ParentTemplate, Name))
		end

		Scene = ComputeTemplateDiff(Scene, parent)
	end

	DumpToFile(GetTemplateFilePath(Name), Scene)

	Templates[Name] = Scene
end

function SaveAllTemplates()
	for k, scene in pairs(Templates) do
		SaveTemplate(k, scene)
	end
end

function UnloadAllTemplates()
	Templates = {}
end

local function MergeTemplate(Dest, Source)
	for key, value in pairs(Source) do
		if key == "Objects" or key == "Plugs" or key == "Links" then
			Dest[key] = Dest[key] or {}

			for rank, srcObject in ipairs(value) do
				local id = GetKeyIdentifier(key)
				local index = GetObjectIndex(Dest[key], id, srcObject[id] or rank)
				srcObject[id] = nil
				Dest[key][index] = MergeValues(Dest[key][index], srcObject)
			end
		else
			Dest[key] = MergeValues(Dest[key], value)
		end
	end
end

function InstanciateTemplate(TemplateName, Params, Callback)
	local dependencies = GetChildrenTemplates(TemplateName)

	if dependencies[TemplateName] == true then
		_EngineFuncs[351](string.format("Cyclic dependency in \"%s\" template file", TemplateName))

		return nil
	end

	local template = GetTemplate(TemplateName)

	if template == nil then
		_EngineFuncs[351](string.format("The template \"%s\" doesn't exist", TemplateName))

		return nil
	end

	local instance = _EngineFuncs[304](template)

	MergeTemplate(instance, Params)

	instance.TemplateName = TemplateName

	return WORLD_AI_AddScene(instance, Callback)
end

local function GetChildrenTemplatesRecursion(children, templateName)
	local template = GetTemplate(templateName)

	if template ~= nil then
		for _, link in ipairs(template.Links or {}) do
			if children[link.LinkedPlug.Template] == nil then
				children[link.LinkedPlug.Template] = true

				GetChildrenTemplatesRecursion(children, link.LinkedPlug.Template)
			end
		end
	end
end

function GetChildrenTemplates(templateName)
	local children = {}

	GetChildrenTemplatesRecursion(children, templateName)

	return children
end

local function LoadTemplate(Name)
	local template = _EngineFuncs[388](GetTemplateFilePath(Name))

	if template ~= nil then
		if template.ParentTemplate ~= nil then
			local parent = GetTemplate(template.ParentTemplate)

			if parent == nil then
				error(string.format("Can't find parent template \"%s\" for template \"%s\"", template.ParentTemplate, Name))
			end

			parent = _EngineFuncs[304](parent)

			MergeTemplate(parent, template)

			template = parent
		end

		Templates[Name] = template
	end
end

function CreateTemplate(Name, ParentName, NewParams)
	local template = {}

	if ParentName ~= nil then
		local parentTemplate = GetTemplate(ParentName)

		if parentTemplate == nil then
			return
		end

		template = _EngineFuncs[304](parentTemplate)
		template.ParentTemplate = ParentName
	end

	if NewParams ~= nil then
		MergeTemplate(template, NewParams)
	end

	Templates[Name] = template
end

function GetTemplate(Name)
	if Templates[Name] == nil then
		LoadTemplate(Name)
	end

	return Templates[Name]
end

function GetTemplateSubCategories(prefix)
	local list = _EngineFuncs[259]("./DATA/TEMPLATES/" .. prefix, 2)

	return list
end

local function GetAllTemplates(Prefix)
	Prefix = Prefix or ""
	local list = {}
	local templates = GetTemplateList(Prefix)

	for _, template in ipairs(templates) do
		table.insert(list, Prefix .. template)
	end

	local subcategs = GetTemplateSubCategories(Prefix)

	for _, subcateg in ipairs(subcategs) do
		local childTemplates = GetAllTemplates(Prefix .. subcateg .. "/")

		for _, child in ipairs(childTemplates) do
			table.insert(list, child)
		end
	end

	return list
end

local function FixLinks(Link, templateList)
	if string.upper(string.sub(Link, -4)) == "_TPL" then
		Link = string.sub(Link, 1, -5)
	end

	for _, template in ipairs(templateList) do
		if Link == template then
			return Link
		end
	end

	local baseName = string.match(Link, "([^/]*)$")

	if baseName ~= nil then
		local pattern = string.format("/%s$", baseName)

		for _, template in ipairs(templateList) do
			if string.match("/" .. template, pattern) ~= nil then
				_EngineFuncs[349](string.format("Replace \"%s\" by \"%s\"", Link, template))

				return template
			end
		end
	end

	_EngineFuncs[349](string.format("Can't find template \"%s\"", Link))

	return Link
end

local function FixObjectLinks(object, templateList)
	for k, v in pairs(object) do
		if (k == "TemplateToSpawn" or k == "Template") and type(v) == "string" then
			object[k] = FixLinks(v, templateList)
		elseif type(v) == "table" then
			FixObjectLinks(v, templateList)
		end
	end
end

local function FixInvalidLinksInTemplate(Name, templateList)
	local template = _EngineFuncs[388](GetTemplateFilePath(Name))

	if template ~= nil then
		if template.ParentTemplate ~= nil then
			template.ParentTemplate = FixLinks(template.ParentTemplate, templateList)

			FixInvalidLinksInTemplate(template.ParentTemplate, templateList)

			local parent = GetTemplate(template.ParentTemplate)

			if parent == nil then
				error(string.format("Can't find parent template \"%s\" for template \"%s\"", template.ParentTemplate, Name))
			end

			parent = _EngineFuncs[304](parent)

			MergeTemplate(parent, template)

			template = parent
		end

		FixObjectLinks(template, templateList)
		SaveTemplate(Name, template)
	end
end

local function FixInvalidLinks()
	local templateList = GetAllTemplates()

	for _, templateName in ipairs(templateList) do
		UnloadAllTemplates()
		FixInvalidLinksInTemplate(templateName, templateList)
	end
end
