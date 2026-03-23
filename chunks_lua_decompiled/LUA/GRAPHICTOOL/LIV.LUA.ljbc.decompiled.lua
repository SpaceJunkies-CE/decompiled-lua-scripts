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

dofile("./LUA/GLOBALHEADER.LUA")
dofile("./LUA/GRAPHICTOOL/SHADERHEADER.LUA")
dofile("./LUA/RENDER_DEBUG_HEADER.LUA")
dofile("./LUA/AI/LIB_AI.LUA")
dofile("./LUA/AI/LIB_DESTROYABLE.LUA")

CAMERA = _CScript.S04260337395015127791801002349857("./LUA/OBJECTS/CAMERA.LUA")
WORLD_AI = _CScript.S04260337395015127791801002349857("./LUA/WORLD_AI.LUA")
LOC_MANAGER = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_LOCALIZATION.LUA")
LOGO = _CScript.S0425050575272361228949370234985703984251463("./DATA/assets/ui/menu/logo_final_titleonly.png")
SELECT_LUA = _CScript.S04260337395015127791801002349857("./LUA/SELECT.LUA")
FONTS = dofile("./DATA/FONTS/Settings.LUA")
FONT_NAME = _CScript.S04260337395015127791801002349857(Font_ToString(FONTS.LIV))
PLAYER_MANAGER = _CScript.S04260337395015127791801002349857("./LUA/AI/MAN_PLAYER_INFO.LUA")
liv_shader = _EngineFuncs[292]([[
#define ACCUM_TEX tx0
#define DEPTH_TEX tx1
	float use_depth = 1-ceil(TexCoord.y - 0.5);
	
	// LIV texture is double the size of the input texture. The top half contains
	// color. The second half contains color iif the depth is lower than the
	// distance between the camera and a plane that goes from the headset straight
	// down to the ground.
	float2 tex_coord = float2(TexCoord.x, 1-TexCoord.y);
	float tex_coord_y = tex_coord.y*2 - (1-use_depth);
	tex_coord = float2(tex_coord.x, tex_coord_y);

	float4 color = FETCH_B(ACCUM_TEX, tex_coord);
	float  depth = rcp(1-FETCH_P(DEPTH_TEX, tex_coord).x);

	float  focale_length = 1;
	float4 focale = vector0;

	float4 plane_n = float4(vector1.xyz, 0);
	float  plane_d = vector1.w;

	float4 ray_dir = normalize(float4( (focale.x + (focale.z - focale.x) * tex_coord.x),
	                                   (focale.y + (focale.w - focale.y) * tex_coord.y),
	                                  -focale_length,
	                                  0));

	float den = dot(plane_n, ray_dir);
	float t = 0;
	if (den < 0.001) {
		use_depth = 0;
	} else {
		t = abs(plane_d / den);
	}

	// This will be 0 for everything between camera and plane, 1 for everything after the plane.
	// In the case where we don't care (bottom half as we are top down) we multiply by
	// use_depth and get 0
	// everywhere.
	float before_plane = saturate(ceil(depth - t));
	float alpha = 1-(before_plane * use_depth);
	return float4(color.xyz * alpha, alpha);
]])
local aspect = 0.5625
local width = 0
local height = 0
local has_rendered_frame = false
local liv_tex, liv_composite_tex = nil
local liv = {}

local function clear_all_resource()
	if liv_tex then
		_EngineFuncs[296](liv_tex)
	end

	if liv_composite_tex then
		_CScript.S036907450875336783803362023498570398425146()
		_EngineFuncs[296](liv_composite_tex)
	end
end

local function set_resolution(max_width, max_height, liv_width, liv_height)
	local twidth = math.min(max_width, liv_width)
	local theight = math.min(max_height, liv_height)
	local factor = math.floor(twidth / 16)

	if theight < factor * 16 then
		factor = math.floor(theight / 9)
	end

	twidth = factor * 16
	theight = factor * 9

	if twidth == width and liv_tex then
		return
	else
		height = theight
		width = twidth
	end

	if liv_tex then
		_EngineFuncs[296](liv_tex)
	end

	liv_tex = _CScript.S0425050575272361228949370234985703984251463("W:" .. width .. " H:" .. height .. " B:4 T:0 Z:1 S:0 M:0 [LivTex] VOID")
end

local function normalize(vec)
	local v = vec:Clone()

	v:Normalize()

	v.w = 0

	return v
end

local function compute_hmd_plane_local(camera)
	local hmd_mat = _EngineFuncs[357](CAMERA, "getVrView")
	hmd_mat = _EngineFuncs[357](CAMERA, "ComputeRenderingCam", hmd_mat)
	local front = -camera.K
	local up = Vector4(0, 0, 1, 0)
	local cos_up = front * up

	if cos_up > 0.99 then
		front = -camera.J:Clone()
	elseif cos_up < -0.99 then
		front = camera.J:Clone()
	end

	if front * camera.K > 0 then
		front = -front
	end

	local right = normalize(front^up)
	local front = normalize(up^right)
	local inv_camera = _FFILocalFuncs[159](camera)
	local plane_normal = inv_camera * front
	local plane_distance = (hmd_mat.T - camera.T) * front

	return plane_normal, plane_distance
end

local function init()
	if not IS_INIT then
		OnLuaEnd(clear_all_resource)

		IS_INIT = true
	end
end

function ComputeCamera()
	local result = Matrix()

	if _CScript.S036700052858597856059630023498570() then
		liv.camera = _EngineFuncs[357](CAMERA, "ComputeRenderingCam", _FFILocalFuncs[253]())
		result = liv.camera:Clone()
	end

	return result
end

function RenderLIV(max_width, max_height)
	init()

	has_rendered_frame = false

	if _CScript.S036700052858597856059630023498570() then
		liv.camera = Matrix()
		liv.focale = _FFILocalFuncs[252]()
		local near_far = _CScript.S0366143438962298199159240234985703984()
		liv.near = near_far.x
		liv.far = near_far.y
		local width_height = _CScript.S036411613941701633284653023498570398425146325278481994957()
		liv.width = width_height.x
		liv.height = width_height.y

		set_resolution(max_width, max_height, liv.width, liv.height)
		AddRenderTexture(liv.camera, liv.focale, liv_tex, liv.near, bit.bor(1, 2), bit.bor(2, 8))

		has_rendered_frame = true
	end

	if has_rendered_frame then
		return width, height
	else
		return 0, 0
	end
end

local function localize(str)
	localization_db = localization_db or _EngineFuncs[357](LOC_MANAGER, "this", "LocaDB")

	if not localization_db then
		return ""
	end

	return LOC(str)
end

FONTSHADER_HOTNEWS = _EngineFuncs[292]([[
	float4 C = FETCH_B(tx0,TexCoord);
	float4 C2 = C;
	C.rgb = (C.g + 1.0) * 0.5;
	//C.a *= pow(clamp(min(TargetCoord.x,(1000 - TargetCoord.x))*0.005,0,1),2.2);
	RETURN(C*vector0);
]])
LOGO_SHADER = _EngineFuncs[292]("\tfloat4 R = pow(FETCH_B(tx0,TexCoord),2.2);\n\tRETURN(R);\n")

local function compute_team_infos()
	local Teams = _EngineFuncs[357](PLAYER_MANAGER, "GetTeams")
	local TeamsStats = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamsStats")
	local TeamsInfos = {}
	local DefaultTeamInfos = {
		Score = 0,
		UIColor = Vector4(0.5, 0.5, 0.5, 1)
	}
	local num_of_teams = 0

	if Teams then
		for teamID, _ in pairs(Teams) do
			local teamInfos = TeamsInfos[teamID]

			if not teamInfos then
				teamInfos = {}
				num_of_teams = num_of_teams + 1
			end

			local teamMedia = _EngineFuncs[357](PLAYER_MANAGER, "GetTeamMediaByTeam", teamID)
			teamInfos.Score = TeamsStats[teamID].Score or teamInfos.Score
			local color = teamMedia and teamMedia.ScoreboardColor
			teamInfos.UIColor = color or teamInfos.UIColor
			teamInfos.TeamRank = _EngineFuncs[357](PLAYER_MANAGER, "GetGameplayTeamRank", teamID)

			if not teamInfos.TeamRank then
				_EngineFuncs[351]("[MODECAST] no rank for team " .. tostring(TeamID))
			end

			TeamsInfos[teamID] = teamInfos
		end
	end

	return TeamsInfos, num_of_teams
end

local function color_vector_to_string(col)
	local function cstring(int)
		if int == 0 then
			return "0"
		end

		if int == 1 then
			return "1"
		end

		if int == 2 then
			return "2"
		end

		if int == 3 then
			return "3"
		end

		if int == 4 then
			return "4"
		end

		if int == 5 then
			return "5"
		end

		if int == 6 then
			return "6"
		end

		if int == 7 then
			return "7"
		end

		if int == 8 then
			return "8"
		end

		if int == 9 then
			return "9"
		end

		if int == 10 then
			return "A"
		end

		if int == 11 then
			return "B"
		end

		if int == 12 then
			return "C"
		end

		if int == 13 then
			return "D"
		end

		if int == 14 then
			return "E"
		end

		if int == 15 then
			return "F"
		end

		return "0"
	end

	local b = math.floor(math.min(math.max(0, col.x), 1) * 15)
	local g = math.floor(math.min(math.max(0, col.y), 1) * 15)
	local r = math.floor(math.min(math.max(0, col.z), 1) * 15)

	return "##C" .. cstring(r) .. cstring(g) .. cstring(b)
end

local function render_map_banner()
	_FFILocalFuncs[16](FONT_NAME)
	_FFILocalFuncs[174]()
	_FFILocalFuncs[173](false, false)
	_FFILocalFuncs[194]()
	_CScript.S02071769971596940578820602349857039842514()
	_CScript.S020404203148888902198902023498570398425146325()
	_CScript.S018708812555776940187910023498570398(1, 1)

	local title = localize("MENUSPEC_LiveStreamingFrom") .. " " .. (_EngineFuncs[352](SELECT_LUA, 15) or "?")
	local shadow_offset = Vector4(4, -4, 0, 0)
	local text_height = _FFILocalFuncs[185](title).w
	local color = Vector4(0.85, 0.85, 0.85, 1.5)
	local text_y = liv.height * 0.5 - text_height - 15
	local title_x = liv.width * 0.12

	_FFILocalFuncs[191](Vector4(title_x, text_y, 0, 1), color, title, FONTSHADER_HOTNEWS)

	local team_infos, team_count = compute_team_infos()

	if team_count >= 2 then
		local score_text = "##C888" .. localize("HUD_Score") .. ": "
		local first = true

		for _, info in pairs(team_infos) do
			if not first then
				score_text = score_text .. "##C888 - "
			end

			first = false
			score_text = score_text .. color_vector_to_string(info.UIColor) .. tostring(info.Score)
		end

		local score_x = liv.width - liv.width * 0.05 - _FFILocalFuncs[185](score_text).z

		_FFILocalFuncs[191](Vector4(score_x, text_y, 0, 1), color, score_text, FONTSHADER_HOTNEWS)
	end

	local logo_size = _CScript.S043300792042873622743434023498570(LOGO)
	local aspect = logo_size.y / logo_size.x
	logo_size = Vector2(192, 192 * aspect)

	_CScript.S0891183274272391766701500234985703984(0, LOGO)
	_CScript.S020404203148888902198902023498570398425146325()

	local x = liv.width * 0.1 - logo_size.x
	local y = liv.height * 0.5 - logo_size.y

	_CScript.S01181055763692645060762502349857(Vector4(x, y, x + logo_size.x, y + logo_size.y), LOGO_SHADER)
end

function ComposeLIVTexture()
	if has_rendered_frame then
		if liv_composite_tex == nil and liv.width ~= nil and liv.height ~= nil then
			liv_composite_tex = _CScript.S0425050575272361228949370234985703984251463("W:" .. liv.width .. " H:" .. liv.height .. " B:4 T:0 Z:0 S:0 M:0 G:1 [LivTexComposite] VOID")

			_CScript.S0368040958075093467295490234985703984251(liv_composite_tex)
		end

		if liv_composite_tex == nil then
			return
		end

		_CScript.S0167054426215364986506080234985703984251("Compose LIV")

		local plane_normal, plane_distance = compute_hmd_plane_local(liv.camera)
		local plane = Vector4(plane_normal.x, plane_normal.y, plane_normal.z, plane_distance)

		_FFILocalFuncs[178](liv_composite_tex)
		_FFILocalFuncs[173](false, false)
		_FFILocalFuncs[176]()
		_FFILocalFuncs[174]()
		_FFILocalFuncs[195]()
		_EngineFuncs[322]()
		_EngineFuncs[317]()
		_CScript.S02071769971596940578820602349857039842514()
		_CScript.S0891183274272391766701500234985703984(0, liv_tex)
		_CScript.S0891183274272391766701500234985703984(1, _CScript.S088415925969664529209780023498570398425146325278(liv_tex))
		_CScript.S089301670716120038480552023498570398(0, liv.focale)
		_CScript.S089301670716120038480552023498570398(1, plane)

		local viewport = Vector4(0, 0, liv.width, liv.height)

		_CScript.S01181055763692645060762502349857(viewport, liv_shader)
		render_map_banner()
		_CScript.S00811662285112949213103702349857039842()
	end
end
