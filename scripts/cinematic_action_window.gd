extends Window

const Mission01BridgeState = preload("res://scripts/mission_01_bridge_state.gd")
const ShipMeshBuilder = preload("res://scripts/ship_mesh_builder.gd")

const SPACE_SKY_SHADER_CODE: String = """
shader_type sky;

uniform vec3 sun_dir = vec3(0.55, 0.44, 0.71);

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.11, 0.23, 0.37));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i), hash3(i + vec3(1,0,0)), f.x), mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x), mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y),
		f.z
	);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise3(p);
		p = p * 2.05 + vec3(7.1, 3.9, 5.3);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 s = normalize(sun_dir);

	// Subtle deep-space void base
	vec3 col = vec3(0.004, 0.008, 0.018);

	// Tilted galactic dust plane & volumetric nebula clouds
	vec3 gal_dir = normalize(vec3(d.x, d.y * 0.85 + d.z * 0.52, d.z * 0.85 - d.y * 0.52));
	float band = exp(-abs(gal_dir.y) * 4.4);
	float n1 = fbm(d * 2.6 + vec3(1.4, -0.8, 2.2));
	float n2 = fbm(d * 5.8 + vec3(-3.2, 2.1, -1.7));
	float dust_lane = smoothstep(0.46, 0.72, n2);

	vec3 neb_blue = vec3(0.03, 0.09, 0.22) * smoothstep(0.36, 0.78, n1) * (0.35 + 0.85 * band);
	vec3 neb_teal = vec3(0.02, 0.14, 0.19) * smoothstep(0.50, 0.84, n1 * 0.65 + n2 * 0.45) * band;
	vec3 neb_violet = vec3(0.09, 0.035, 0.14) * smoothstep(0.56, 0.88, fbm(d * 3.4 - vec3(2.0))) * (0.25 + 0.65 * band);
	col += (neb_blue + neb_teal + neb_violet) * (1.0 - 0.58 * dust_lane);

	// Crisp background micro-stars in the sky dome
	vec3 cell = floor(d * 260.0);
	float star_seed = hash3(cell);
	if (star_seed > 0.9965) {
		float b = (star_seed - 0.9965) / 0.0035;
		vec3 star_tint = mix(vec3(0.75, 0.86, 1.0), vec3(1.0, 0.88, 0.72), fract(star_seed * 73.1));
		col += star_tint * (0.35 + 0.95 * b);
	}

	// Distant Caledon system star corona & subtle optical bloom
	float sun_dot = max(0.0, dot(d, s));
	float sun_disc = pow(sun_dot, 1400.0) * 3.8;
	float sun_corona = pow(sun_dot, 52.0) * 0.42;
	float sun_haze = pow(sun_dot, 7.0) * 0.075;
	col += vec3(1.0, 0.95, 0.86) * sun_disc + vec3(0.95, 0.78, 0.55) * sun_corona + vec3(0.28, 0.46, 0.75) * sun_haze;

	COLOR = col;
}
"""

const FIREBALL_SHADER_CODE: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.44, 0.10, 1.0);
uniform vec4 edge_color : source_color = vec4(0.28, 0.06, 0.03, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed_offset = 0.0;

varying vec3 local_pos;

float turb(vec3 p) {
	float n = 0.0;
	n += sin(p.x * 3.1 + seed_offset) * cos(p.y * 2.9 - seed_offset) * sin(p.z * 3.3 + progress * 4.0);
	n += 0.5 * sin(p.x * 6.7 - p.z * 5.9 + progress * 7.0) * cos(p.y * 6.3 + seed_offset);
	n += 0.25 * cos(p.x * 13.1 + p.y * 11.7 - p.z * 12.3);
	return n * 0.5 + 0.5;
}

void vertex() {
	local_pos = VERTEX;
	float t = turb(VERTEX * 1.45 + vec3(progress * 1.2));
	float disp = (t - 0.35) * (0.35 + progress * 0.65);
	VERTEX += NORMAL * disp;
}

void fragment() {
	float n = turb(local_pos * 2.1 + vec3(progress * 1.8));
	float fresnel = pow(abs(dot(NORMAL, VIEW)), 0.75);
	float heat = clamp((1.0 - progress * 0.92) * (0.45 + 0.85 * n) * (0.55 + 0.65 * fresnel), 0.0, 1.0);
	vec3 col = mix(edge_color.rgb, mid_color.rgb, smoothstep(0.18, 0.58, heat));
	col = mix(col, core_color.rgb, smoothstep(0.58, 0.92, heat));
	float dissolve = smoothstep(progress * 0.95, progress * 0.95 + 0.32, n * 0.85 + fresnel * 0.35);
	float alpha = clamp(dissolve * (1.0 - smoothstep(0.68, 1.0, progress)) * (0.4 + 0.6 * fresnel), 0.0, 1.0);
	ALBEDO = col * (1.4 + (1.0 - progress) * 2.8);
	ALPHA = alpha;
}
"""

const SHOCKWAVE_SHADER_CODE: String = """
shader_type spatial;
render_mode blend_add, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 ring_color : source_color = vec4(1.0, 0.78, 0.42, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float fade = pow(clamp(1.0 - progress, 0.0, 1.0), 1.6);
	float fresnel = 0.45 + 0.55 * (1.0 - abs(dot(NORMAL, VIEW)));
	ALBEDO = ring_color.rgb * (2.5 * fade);
	ALPHA = clamp(fade * fresnel * 0.92, 0.0, 1.0);
}
"""

const PLANET_SURFACE_SHADER_CODE: String = """
shader_type spatial;
render_mode cull_back, unshaded;

uniform vec3 sun_dir = vec3(0.55, 0.44, 0.71);

varying vec3 obj_dir;
varying vec3 world_norm;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash3(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash3(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash3(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash3(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash3(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash3(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash3(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash3(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise3(p);
		p = p * 2.07 + vec3(13.1, 7.7, 5.3);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	obj_dir = normalize(VERTEX);
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 d = normalize(obj_dir);
	vec3 n = normalize(world_norm);
	vec3 s = normalize(sun_dir);

	float h = fbm(d * 3.1 + vec3(2.4, -1.3, 4.1));
	float detail = fbm(d * 11.5);
	float lat = abs(d.y);

	// Ocean vs continent biomes + polar ice caps
	float sea_level = 0.50;
	bool is_land = h > sea_level;
	vec3 ocean_col = mix(vec3(0.015, 0.075, 0.19), vec3(0.04, 0.22, 0.36), smoothstep(0.32, sea_level, h));
	vec3 coast_col = vec3(0.12, 0.30, 0.17);
	vec3 plain_col = vec3(0.28, 0.34, 0.18);
	vec3 arid_col = vec3(0.52, 0.43, 0.28);
	vec3 mtn_col = vec3(0.36, 0.35, 0.34);
	vec3 snow_col = vec3(0.88, 0.92, 0.96);

	vec3 land_col = mix(coast_col, plain_col, smoothstep(sea_level, 0.62, h));
	land_col = mix(land_col, arid_col, smoothstep(0.45, 0.72, detail) * (1.0 - lat));
	land_col = mix(land_col, mtn_col, smoothstep(0.66, 0.78, h));
	land_col = mix(land_col, snow_col, smoothstep(0.76, 0.85, h));

	vec3 base_col = is_land ? land_col : ocean_col;
	float ice_mask = smoothstep(0.74, 0.86, lat + (h - 0.5) * 0.22);
	base_col = mix(base_col, snow_col, ice_mask);

	// Day/night terminator + ocean solar specular glint
	float ndotl = dot(n, s);
	float day = smoothstep(-0.10, 0.24, ndotl);
	float sun_diffuse = max(0.0, ndotl);

	vec3 view_world = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 half_v = normalize(s + view_world);
	float spec = (!is_land && ice_mask < 0.35) ? pow(max(0.0, dot(n, half_v)), 48.0) * 0.65 * day : 0.0;

	// Atmospheric horizon haze & warm sunset band along terminator
	float fresnel = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 3.0);
	vec3 atmo_haze = vec3(0.20, 0.56, 0.98) * fresnel * (0.18 + 0.82 * day);
	float sunset_band = exp(-pow((ndotl - 0.02) * 7.5, 2.0));
	vec3 sunset_tint = vec3(0.95, 0.42, 0.14) * sunset_band * 0.22;

	// Night-side coastal metropolitan city lights
	float night = smoothstep(0.06, -0.22, ndotl);
	float coastal = smoothstep(sea_level, sea_level + 0.03, h) * (1.0 - smoothstep(sea_level + 0.07, sea_level + 0.18, h));
	float city_noise = noise3(d * 38.0) * noise3(d * 82.0);
	float city_mask = smoothstep(0.36, 0.56, city_noise) * coastal * (1.0 - ice_mask) * night;
	vec3 city_lights = vec3(1.0, 0.74, 0.36) * city_mask * 2.2;

	vec3 lit = base_col * (0.035 + 1.15 * sun_diffuse) + vec3(0.95, 0.94, 0.88) * spec + atmo_haze + sunset_tint + city_lights;
	ALBEDO = lit;
}
"""

const PLANET_CLOUD_SHADER_CODE: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

uniform vec3 sun_dir = vec3(0.55, 0.44, 0.71);

varying vec3 obj_dir;
varying vec3 world_norm;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.2, 0.1, 0.4));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i), hash3(i + vec3(1,0,0)), f.x), mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x), mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y),
		f.z
	);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise3(p);
		p = p * 2.1 + vec3(5.2, 9.1, 3.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	obj_dir = normalize(VERTEX);
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 d = normalize(obj_dir);
	vec3 n = normalize(world_norm);
	vec3 s = normalize(sun_dir);

	// Trade-wind stretched swirling clouds
	vec3 swirl = vec3(d.x * 2.8, d.y * 5.2, d.z * 2.8);
	float c = fbm(swirl + vec3(TIME * 0.008, 0.0, -TIME * 0.006));
	float wisps = fbm(swirl * 2.3 + vec3(3.1, -2.4, 1.7));
	float density = smoothstep(0.49, 0.76, c * 0.72 + wisps * 0.32);

	float ndotl = dot(n, s);
	float day = smoothstep(-0.14, 0.28, ndotl);
	float sunset = exp(-pow((ndotl - 0.0) * 6.5, 2.0));
	vec3 col = mix(vec3(0.03, 0.05, 0.09), vec3(0.96, 0.98, 1.0), day);
	col += vec3(0.95, 0.50, 0.22) * sunset * 0.35;

	ALBEDO = col;
	ALPHA = clamp(density * (0.25 + 0.65 * day), 0.0, 0.86);
}
"""

const PLANET_ATMO_SHADER_CODE: String = """
shader_type spatial;
render_mode blend_add, depth_draw_opaque, cull_front, unshaded;

uniform vec3 sun_dir = vec3(0.55, 0.44, 0.71);

varying vec3 world_norm;

void vertex() {
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(world_norm);
	vec3 s = normalize(sun_dir);
	float rim = pow(clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.8);
	float ndotl = dot(n, s);
	float day = smoothstep(-0.22, 0.35, ndotl);
	float sunset = exp(-pow((ndotl + 0.02) * 5.5, 2.0));
	vec3 col = mix(vec3(0.16, 0.58, 1.0), vec3(0.55, 0.85, 1.0), rim);
	col = mix(col, vec3(1.0, 0.48, 0.18), sunset * 0.48);
	float alpha = clamp(rim * (0.08 + 0.92 * day), 0.0, 0.95);
	ALBEDO = col * (1.55 * alpha);
	ALPHA = alpha;
}
"""

enum DirectorScene {
	TASK_FORCE_CRUISE,
	SCREEN_MANEUVER,
	ENGINE_IGNITION,
	STRIKE_LAUNCH,
	STRIKE_IMPACT,
	CRUISER_LAUNCH,
	CM_LAUNCH,
	CM_INTERCEPT,
	PD_ENGAGEMENT,
	MISSILES_IN_FLIGHT,
	ORBITAL_APPROACH,
	MARINE_BOARDING,
	CAPITAL_SHOWCASE,
	AMPHIBIOUS_SHOWCASE,
	REPUBLIC_MARINE_SHOWCASE,
	DAUNTLESS_SHOWCASE
}

var _mission_state
var _scene_root: Node3D
var _camera: Camera3D
var _hud_scene_label: Label
var _hud_detail_label: Label
var _hud_cam_tag_label: Label
var _hud_mode_button: Button
var _hud_angle_button: Button
var _hud_trigger_button: Button
var _showcase_energy_timer: float = 0.0
var _showcase_burn_timer: float = 0.0
var _capital_showcase_group: Node3D = null
var _amphibious_showcase_group: Node3D = null
var _amphibious_lha_pd_turrets: Array[Node3D] = []
var _amphibious_landing_lander: Node3D = null
var _amphibious_landing_plumes: Array = []
var _amphibious_escort_landers: Array[Node3D] = []
var _amphibious_deck_light: OmniLight3D = null
var _amphibious_timer: float = 0.0
var _amphibious_combat_timer: float = 0.0
var _amphibious_pd_burst_timer: float = 0.0
var _rep_marine_showcase_group: Node3D = null
var _rep_marine_pd_turrets: Array[Node3D] = []
var _rep_marine_dropships: Array[Node3D] = []
var _rep_marine_lacs: Array[Node3D] = []
var _rep_marine_timer: float = 0.0
var _rep_marine_combat_timer: float = 0.0
var _rep_marine_pd_burst_timer: float = 0.0
var _dauntless_showcase_group: Node3D = null
var _dauntless_pd_turrets: Array[Node3D] = []
var _dauntless_timer: float = 0.0
var _dauntless_combat_timer: float = 0.0
var _dauntless_pd_burst_timer: float = 0.0
var _amphibious_touchdown_sparks_fired: bool = false

var _warspite_node: Node3D
var _spitfire_node: Node3D
var _gallant_node: Node3D
var _spectre_node: Node3D
var _spectre_plumes: Array = []
var _anvil_station_node: Node3D
var _qship_dict: Dictionary = {}
var _qship_node: Node3D
var _escorted_qship_dict: Dictionary = {}
var _escorted_qship_node: Node3D
var _freighter_node: Node3D
var _ksdf_corvette_node: Node3D
var _combat_engine = null
var _engine_fleet_root: Node3D
var _engine_unit_nodes: Dictionary = {} # unit_id -> {root, plumes, pd_turrets, raw_dict, hull_class, is_friendly, is_capital}
var _engine_fleet_built: bool = false
var _engine_focus_unit_id: String = ""
var _engine_disintegrating_ids: Dictionary = {} # unit_id -> remaining_seconds
var _engine_disintegrated_ids: Dictionary = {} # unit_id -> true once REACTOR_BREACH has hidden the hull
var _engine_last_cue: String = ""
var _engine_last_cue_unit: String = ""
var _is_operation_starfall: bool = false
var _is_ghost_trail: bool = false
var _warspite_plumes: Array[Node3D] = []
var _spitfire_plumes: Array[Node3D] = []
var _gallant_plumes: Array[Node3D] = []
var _warspite_exhaust_mat: ShaderMaterial
var _spitfire_exhaust_mat: ShaderMaterial
var _gallant_exhaust_mat: ShaderMaterial
var _port_sidewall_mesh: MeshInstance3D
var _stbd_sidewall_mesh: MeshInstance3D
var _sidewall_impact_pulse: float = 0.0

var _enemy_destroyer_group: Node3D
var _enemy_cruiser_group: Node3D
var _enemy_dd_nodes: Array[Node3D] = []
var _enemy_cl_nodes: Array[Node3D] = []
var _enemy_cl_plumes: Array[Dictionary] = []
var _marine_shuttle_node: Node3D
var _marine_shuttle_plumes: Array[Node3D] = []
var _marine_shuttle_exhaust_mat: ShaderMaterial
var _marine_dock_light: OmniLight3D
var _marine_dock_sparks_fired: bool = false
var _marine_cam_timer: float = 0.0
var _prev_boarding_state: String = "NOT_AVAILABLE"
var _caledon_planet_node: Node3D
var _caledon_surface_mesh: MeshInstance3D
var _caledon_cloud_mesh: MeshInstance3D
var _starfield_node: MultiMeshInstance3D
var _speed_streaks_node: MultiMeshInstance3D
var _speed_streak_offsets: Array[Vector3] = []
var _speed_streak_mat: StandardMaterial3D
var _friendly_pd_turrets: Array[Node3D] = []
var _enemy_dd_pd_turrets: Array[Node3D] = []
var _enemy_cl_pd_turrets: Array[Node3D] = []
var _fx_container: Node3D

var _current_scene: int = DirectorScene.TASK_FORCE_CRUISE
var _scene_priority: int = 0
var _auto_director: bool = true
var _scene_hold_timer: float = 0.0
var _camera_orbit_angle: float = 0.45
var _shot_variant: int = 0
var _shot_timer: float = 0.0
var _shot_duration: float = 4.6
var _shot_cut_instant: bool = false
var _shot_label: String = "HERO ORBIT"
var _camera_shake: float = 0.0
var _camera_roll: float = 0.0
var _fx_pulse_time: float = 0.0
var _pd_fire_cooldown: float = 0.0
var _pd_active_timer: float = 0.0
var _enemy_pd_active_timer: float = 0.0

var _prev_screen_status: String = "NOT_ISSUED"
var _prev_intercept_status: String = "IDLE"
var _prev_intercept_course: String = "NONE"
var _prev_enemy_total: int = 0
var _prev_cm_total: int = 0
var _prev_off_total: int = 0
var _prev_off_hits: int = 0
var _prev_off_misses: int = 0
var _prev_broadside_total: int = 0
var _prev_broadside_hits: int = 0
var _prev_broadside_misses: int = 0
var _prev_cm_hits: int = 0
var _prev_enemy_cm_total: int = 0
var _prev_enemy_cm_hits: int = 0
var _prev_pd_hits: int = 0
var _prev_impacts: int = 0
var _prev_destroyers_defeated: bool = false
var _prev_cruiser_hull: float = 100.0
var _destroyers_disintegrated: bool = false
var _cruisers_disintegrated: bool = false
var _warspite_disintegrated: bool = false
var _strike_target_is_cruisers: bool = false
var _energy_battle_active: bool = false
var _laser_fire_cooldown: float = 0.0

var _active_fx: Array[Dictionary] = []
var _pending_events: Array[Dictionary] = []
var _tracking_salvo_side: String = ""
var _tracking_salvo_count: int = 0
var _tracking_salvo_timer: float = 0.0
var _tracked_lead_missile: Node3D = null
var _pd_target_missile: Node3D = null
var _pd_target_vel: Vector3 = Vector3.ZERO
var _pd_target_kill_timer: float = 0.0
var _pd_kills_queued: int = 0
var _pd_next_spawn_delay: float = 0.0
var _pd_last_kill_pos: Vector3 = Vector3(18.0, 1.0, 0.0)
var _warspite_impact_timer: float = 0.0
var _warspite_impact_side_z: float = 4.2
var _vfx_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _friendly_built: bool = false
var _enemy_built: bool = false
var _deferred_build_countdown: int = 2


func _init() -> void:
	title = "Aegis of the Starlight — 3D Optical / Drone Feed"
	size = Vector2i(1280, 720)
	min_size = Vector2i(640, 360)
	unresizable = false
	wrap_controls = false


func _ready() -> void:
	_vfx_rng.seed = 1337
	_build_3d_world()
	_build_hud()
	_position_on_secondary_screen()


func _exit_tree() -> void:
	_clear_fx()
	_pending_events.clear()
	_clear_engine_3d_fleet()
	ShipMeshBuilder.clear_caches()


func bind_combat_engine(engine) -> void:
	_combat_engine = engine
	_engine_fleet_built = false
	_engine_focus_unit_id = ""
	_engine_disintegrating_ids.clear()
	_engine_disintegrated_ids.clear()
	_pending_events.clear()
	_shot_cut_instant = true
	_clear_engine_3d_fleet()
	if _scene_root != null and _combat_engine != null:
		_rebuild_engine_3d_fleet()


func _clear_engine_3d_fleet() -> void:
	for uid in _engine_unit_nodes:
		var rec: Dictionary = _engine_unit_nodes[uid]
		var n = rec.get("root", null)
		if n != null and is_instance_valid(n):
			if n.is_inside_tree():
				n.queue_free()
			else:
				n.free()
	_engine_unit_nodes.clear()
	_friendly_pd_turrets.clear()
	_enemy_dd_pd_turrets.clear()
	_enemy_cl_pd_turrets.clear()


func _hide_legacy_ship_nodes() -> void:
	for n in [_warspite_node, _spitfire_node, _gallant_node, _spectre_node, _enemy_destroyer_group, _enemy_cruiser_group, _escorted_qship_node, _freighter_node, _ksdf_corvette_node]:
		if n != null and is_instance_valid(n):
			n.visible = false


const OPTICAL_FORMATION_RADIUS_LM: float = 0.85
const LOCAL_SCALE_UNITS_PER_LM: float = 42.0
const ESCORT_SCREEN_SCALE_UNITS_PER_LM: float = 38.0
const ESCORT_DEPARTURE_SCALE_UNITS_PER_LM: float = 420.0
const ESCORT_DEPARTURE_VISUAL_MAX_LM: float = 0.22
const _LM_TO_METERS: float = 17987547480.0
var _last_friendly_focus_id: String = ""
var _last_foreign_focus_id: String = ""


func _compute_engine_3d_frame() -> Dictionary:
	var flag_id: String = ""
	for uid in _combat_engine.units:
		var u = _combat_engine.units[uid]
		if u.is_flagship and u.is_alive():
			flag_id = uid
			break
	if flag_id.is_empty():
		for uid in _combat_engine.units:
			var u = _combat_engine.units[uid]
			if u.get_iff_name() == "FRIENDLY" and u.is_alive():
				flag_id = uid
				break

	# Friendly optical sector focuses on the active friendly action ship (e.g. a launching picket/flanker) or flagship
	var friendly_focus_id: String = flag_id
	if not _engine_focus_unit_id.is_empty() and _combat_engine.units.has(_engine_focus_unit_id):
		var fu_chk = _combat_engine.units[_engine_focus_unit_id]
		if fu_chk != null and fu_chk.get_iff_name() == "FRIENDLY" and fu_chk.is_alive():
			friendly_focus_id = _engine_focus_unit_id

	var friendly_focus_pos_lm: Vector2 = _combat_engine.get_unit_position_lm(friendly_focus_id) if not friendly_focus_id.is_empty() else Vector2.ZERO
	var fwd_2d: Vector2 = Vector2.RIGHT
	if not friendly_focus_id.is_empty() and _combat_engine.units.has(friendly_focus_id):
		var fst: Dictionary = _combat_engine.get_unit_state(friendly_focus_id)
		var fvel: PackedFloat64Array = fst["velocity"]
		var v2: Vector2 = Vector2(fvel[0], fvel[1])
		if v2.length() > 150000.0: # > 0.0005c
			fwd_2d = v2.normalized()
		else:
			var best_d: float = INF
			for uid_h in _combat_engine.units:
				var uh = _combat_engine.units[uid_h]
				if uh.get_iff_name() == "HOSTILE" and uh.is_alive() and uh.visible_on_sensors:
					var d_vec: Vector2 = _combat_engine.get_unit_position_lm(uid_h) - friendly_focus_pos_lm
					var d_len: float = d_vec.length()
					if d_len > 0.01 and d_len < best_d:
						best_d = d_len
						fwd_2d = d_vec / d_len
	var right_2d: Vector2 = Vector2(fwd_2d.y, -fwd_2d.x)

	# Foreign/hostile optical sector focuses strictly on the active action target (or first visible hostile).
	# Never lumps distant convoys/factions together into one shared centroid!
	var foreign_focus_id: String = ""
	var foreign_focus_iff: String = ""
	if not _engine_focus_unit_id.is_empty() and _combat_engine.units.has(_engine_focus_unit_id):
		var eu_chk = _combat_engine.units[_engine_focus_unit_id]
		if eu_chk != null and eu_chk.get_iff_name() != "FRIENDLY" and (eu_chk.is_alive() or eu_chk.get_status_name() == "SURRENDERED"):
			foreign_focus_id = _engine_focus_unit_id
			foreign_focus_iff = eu_chk.get_iff_name()
	if foreign_focus_id.is_empty():
		for uid_e in _combat_engine.units:
			var ue = _combat_engine.units[uid_e]
			if ue.get_iff_name() == "HOSTILE" and (ue.is_alive() or ue.get_status_name() == "SURRENDERED") and ue.visible_on_sensors:
				foreign_focus_id = uid_e
				foreign_focus_iff = "HOSTILE"
				break
	var foreign_focus_pos_lm: Vector2 = _combat_engine.get_unit_position_lm(foreign_focus_id) if not foreign_focus_id.is_empty() else (friendly_focus_pos_lm + fwd_2d * 4.0)

	return {
		"flag_id": flag_id,
		"friendly_focus_id": friendly_focus_id,
		"friendly_focus_pos_lm": friendly_focus_pos_lm,
		"fwd_2d": fwd_2d,
		"right_2d": right_2d,
		"foreign_focus_id": foreign_focus_id,
		"foreign_focus_iff": foreign_focus_iff,
		"foreign_focus_pos_lm": foreign_focus_pos_lm
	}


func _project_engine_offset_to_3d(
	rel_lm: Vector2,
	fwd_2d: Vector2,
	right_2d: Vector2,
	y_layer: float
) -> Vector3:
	# True linear local scale within an optical formation sector (anti-clip floor at 8.5 units)
	var lx: float = rel_lm.dot(fwd_2d)
	var lz: float = rel_lm.dot(right_2d)
	var r_lm: float = sqrt(lx * lx + lz * lz)
	if r_lm < 0.0005:
		return Vector3(0.0, y_layer, 0.0)
	var r_3d: float = maxf(8.5, r_lm * LOCAL_SCALE_UNITS_PER_LM)
	return Vector3((lx / r_lm) * r_3d, y_layer, (lz / r_lm) * r_3d)


func _compute_engine_unit_3d_pose(uid: String, u, frame: Dictionary, y_layer: float) -> Dictionary:
	var iff_n: String = u.get_iff_name()
	var is_friendly: bool = (iff_n == "FRIENDLY")
	var fwd_2d: Vector2 = frame["fwd_2d"]
	var right_2d: Vector2 = frame["right_2d"]
	var u_pos_lm: Vector2 = _combat_engine.get_unit_position_lm(uid)
	var pos_3d: Vector3
	var in_optical_sector: bool = false

	if is_friendly:
		var f_focus_id: String = str(frame["friendly_focus_id"])
		if uid == f_focus_id:
			pos_3d = Vector3.ZERO
			in_optical_sector = true
		else:
			var rel_f: Vector2 = u_pos_lm - (frame["friendly_focus_pos_lm"] as Vector2)
			var f_focus_u = _combat_engine.get_unit(f_focus_id)
			if str(u.follow_leader_id) == f_focus_id and u.formation_offset_m.size() >= 2:
				# Escort relative to its flagship: keep tight Aegis screen at close naval spacing,
				# but project actual maneuver departure (flank/picket burns) at true high-sensitivity scale
				var slot_lm: Vector2 = Vector2(
					float(u.formation_offset_m[0]) / _LM_TO_METERS,
					float(u.formation_offset_m[1]) / _LM_TO_METERS
				)
				var dep_lm: Vector2 = rel_f - slot_lm
				in_optical_sector = (
					rel_f.length() <= OPTICAL_FORMATION_RADIUS_LM
					and dep_lm.length() <= ESCORT_DEPARTURE_VISUAL_MAX_LM
				)
				var slot_3d: Vector3 = Vector3(
					slot_lm.dot(fwd_2d) * ESCORT_SCREEN_SCALE_UNITS_PER_LM,
					y_layer,
					slot_lm.dot(right_2d) * ESCORT_SCREEN_SCALE_UNITS_PER_LM
				)
				var dep_3d: Vector3 = Vector3(
					dep_lm.dot(fwd_2d) * ESCORT_DEPARTURE_SCALE_UNITS_PER_LM,
					0.0,
					dep_lm.dot(right_2d) * ESCORT_DEPARTURE_SCALE_UNITS_PER_LM
				)
				pos_3d = slot_3d + dep_3d
				var flat_r: float = Vector2(pos_3d.x, pos_3d.z).length()
				if flat_r > 0.001 and flat_r < 8.5:
					pos_3d.x = (pos_3d.x / flat_r) * 8.5
					pos_3d.z = (pos_3d.z / flat_r) * 8.5
			elif f_focus_u != null and str(f_focus_u.follow_leader_id) == uid and f_focus_u.formation_offset_m.size() >= 2:
				# Symmetric view when camera is focused on a departed escort looking back toward its flagship
				var f_slot_lm: Vector2 = Vector2(
					float(f_focus_u.formation_offset_m[0]) / _LM_TO_METERS,
					float(f_focus_u.formation_offset_m[1]) / _LM_TO_METERS
				)
				var f_dep_lm: Vector2 = (-rel_f) - f_slot_lm
				in_optical_sector = (
					rel_f.length() <= OPTICAL_FORMATION_RADIUS_LM
					and f_dep_lm.length() <= ESCORT_DEPARTURE_VISUAL_MAX_LM
				)
				pos_3d = -Vector3(
					f_slot_lm.dot(fwd_2d) * ESCORT_SCREEN_SCALE_UNITS_PER_LM + f_dep_lm.dot(fwd_2d) * ESCORT_DEPARTURE_SCALE_UNITS_PER_LM,
					-y_layer,
					f_slot_lm.dot(right_2d) * ESCORT_SCREEN_SCALE_UNITS_PER_LM + f_dep_lm.dot(right_2d) * ESCORT_DEPARTURE_SCALE_UNITS_PER_LM
				)
			else:
				in_optical_sector = (rel_f.length() <= OPTICAL_FORMATION_RADIUS_LM)
				pos_3d = _project_engine_offset_to_3d(rel_f, fwd_2d, right_2d, y_layer)
	else:
		var e_focus_id: String = str(frame["foreign_focus_id"])
		var e_focus_iff: String = str(frame["foreign_focus_iff"])
		if e_focus_id.is_empty():
			pos_3d = Vector3(2600.0, y_layer, 0.0)
			in_optical_sector = false
		elif uid == e_focus_id:
			pos_3d = Vector3(2600.0, 0.0, 0.0)
			in_optical_sector = true
		else:
			var rel_e: Vector2 = u_pos_lm - (frame["foreign_focus_pos_lm"] as Vector2)
			in_optical_sector = (rel_e.length() <= OPTICAL_FORMATION_RADIUS_LM and iff_n == e_focus_iff)
			pos_3d = Vector3(2600.0, 0.0, 0.0) + _project_engine_offset_to_3d(rel_e, fwd_2d, right_2d, y_layer)

	# Real 3D heading from live CombatEngine velocity projected into the battle frame
	var yaw_deg: float = 0.0 if is_friendly else 180.0
	if str(u.hull_class).to_upper() != "STATION" and _combat_engine.units.has(uid):
		var ust: Dictionary = _combat_engine.get_unit_state(uid)
		var uvel: PackedFloat64Array = ust["velocity"]
		var v2: Vector2 = Vector2(uvel[0], uvel[1])
		if v2.length() > 150000.0:
			var vx: float = v2.dot(fwd_2d)
			var vz: float = v2.dot(right_2d)
			yaw_deg = rad_to_deg(atan2(-vz, vx))

	# Live hull roll from CombatUnit sidewall aspect & 180° roll maneuver
	var roll_deg: float = 0.0
	if str(u.hull_class).to_upper() != "STATION":
		if u.is_rolling():
			var frac: float = 1.0 - clampf(u.roll_remaining_s / maxf(0.1, u.roll_duration_s), 0.0, 1.0)
			roll_deg = frac * 180.0
		elif int(u.presented_aspect) == 1: # PORT sidewall
			roll_deg = 10.0
		elif int(u.presented_aspect) == 2: # STARBOARD sidewall
			roll_deg = -10.0

	return {"pos": pos_3d, "yaw_deg": yaw_deg, "roll_deg": roll_deg, "in_optical_sector": in_optical_sector}


func _rebuild_engine_3d_fleet() -> void:
	_clear_engine_3d_fleet()
	if _combat_engine == null or _scene_root == null:
		return
	if _engine_fleet_root == null or not is_instance_valid(_engine_fleet_root):
		_engine_fleet_root = Node3D.new()
		_engine_fleet_root.name = "EngineFleetRoot"
		_scene_root.add_child(_engine_fleet_root)
	_hide_legacy_ship_nodes()

	var frame: Dictionary = _compute_engine_3d_frame()
	var friendly_dd_idx: int = 0
	var unit_layer_idx: int = 0

	for uid in _combat_engine.units:
		var u = _combat_engine.units[uid]
		var iff_name: String = u.get_iff_name()
		var hc: String = str(u.hull_class).to_upper()
		var is_friendly: bool = (iff_name == "FRIENDLY")
		var built: Dictionary = {}
		var is_cap: bool = hc in ["CL", "CA", "BC", "BB", "DN", "SD", "LHA", "STATION", "Q-SHIP"]

		if is_friendly:
			if str(u.faction_id) == "USFN":
				if hc == "PKT":
					built = ShipMeshBuilder.build_usfn_fast_picket("PKT-07")
				elif hc == "CA":
					built = ShipMeshBuilder.build_usfn_patrol_cruiser("CA-01")
				else:
					built = ShipMeshBuilder.build_usfn_destroyer("DD-11")
			elif hc in ["BB", "DN", "SD"]:
				built = ShipMeshBuilder.build_republic_battleship("BB-01")
			elif hc == "BC":
				var ship_id_str: String = str(u.ship_data.ship_id) if u.ship_data != null else ""
				if ship_id_str == "rans_dauntless_bc" or str(u.unit_id) == "dauntless":
					built = ShipMeshBuilder.build_republic_dauntless("BC-22")
				else:
					built = ShipMeshBuilder.build_republic_battlecruiser("BC-04")
			elif u.is_flagship or hc == "CL":
				built = ShipMeshBuilder.build_republic_cruiser("CL-14")
			elif hc == "LHA":
				built = ShipMeshBuilder.build_republic_lha("LHA-01")
			elif hc == "LANDER" or hc == "DROPSHIP":
				built = ShipMeshBuilder.build_republic_dropship()
			elif hc == "LAC":
				built = ShipMeshBuilder.build_republic_lac()
			elif hc == "PKT":
				built = ShipMeshBuilder.build_rans_fast_picket("PKT-04")
			elif hc == "FF":
				built = ShipMeshBuilder.build_republic_frigate("FF-19")
			elif hc == "FREIGHTER":
				built = ShipMeshBuilder.build_talos_freighter()
			else:
				var dd_tags: Array[String] = ["DD-42", "DD-47", "DD-51", "DD-54"]
				var h_tag: String = dd_tags[friendly_dd_idx % dd_tags.size()]
				built = ShipMeshBuilder.build_republic_destroyer(h_tag)
				friendly_dd_idx += 1
		elif hc == "STATION":
			if u.model_id == "gate_bastion_construction":
				built = ShipMeshBuilder.build_gate_bastion_construction()
			elif u.model_id == "ods_ironwatch":
				built = ShipMeshBuilder.build_ods_ironwatch()
			else:
				built = ShipMeshBuilder.build_anvil_station()
		elif hc == "Q-SHIP" or hc == "QSHIP":
			built = ShipMeshBuilder.build_blockade_runner_qship()
			ShipMeshBuilder.set_qship_containers_open(built, bool(u.unmasked))
		elif hc == "LAC":
			built = ShipMeshBuilder.build_tdf_lac()
		elif hc == "CT":
			built = ShipMeshBuilder.build_ksdf_corvette("KCV-07")
		elif hc == "FREIGHTER":
			built = ShipMeshBuilder.build_talos_freighter()
		elif hc in ["BB", "DN", "SD"]:
			built = ShipMeshBuilder.build_vaelor_battleship()
		elif hc == "LHA":
			built = ShipMeshBuilder.build_vaelor_lha()
		elif hc == "LANDER":
			built = ShipMeshBuilder.build_vaelor_assault_lander()
		elif hc == "CA" or (hc == "BC" and (str(u.unit_id).to_lower().find("hammerfall") >= 0 or str(u.display_name).to_lower().find("hammerfall") >= 0)):
			built = ShipMeshBuilder.build_vaelor_battlecruiser()
		elif hc in ["BC", "CL"]:
			built = ShipMeshBuilder.build_raider_cruiser()
		else:
			built = ShipMeshBuilder.build_raider_destroyer()

		var root_node: Node3D = built.get("root", null) as Node3D
		if root_node == null:
			continue
		# Small deterministic vertical stagger so co-planar ships never clip visually
		var y_layer: float = 0.0 if (u.is_flagship or hc == "STATION") else (float((unit_layer_idx % 5) - 2) * 1.15)
		unit_layer_idx += 1
		var pose: Dictionary = _compute_engine_unit_3d_pose(uid, u, frame, y_layer)

		root_node.name = "EngineUnit_" + uid
		root_node.position = pose["pos"]
		root_node.rotation_degrees = Vector3(float(pose["roll_deg"]), float(pose["yaw_deg"]), 0.0)
		root_node.visible = u.is_alive() and (is_friendly or u.visible_on_sensors) and bool(pose["in_optical_sector"])
		_engine_fleet_root.add_child(root_node)

		var pd_list: Array = built.get("pd_turrets", [])
		if is_friendly:
			_friendly_pd_turrets.append_array(pd_list)
		else:
			_enemy_cl_pd_turrets.append_array(pd_list)

		_engine_unit_nodes[uid] = {
			"root": root_node,
			"plumes": built.get("plumes", []),
			"pd_turrets": pd_list,
			"raw_dict": built,
			"hull_class": hc,
			"is_friendly": is_friendly,
			"is_capital": is_cap,
			"y_layer": y_layer
		}
	_engine_fleet_built = true


func _sync_engine_3d_fleet(delta: float) -> void:
	if _combat_engine == null:
		return
	if not _engine_fleet_built:
		_rebuild_engine_3d_fleet()
	_hide_legacy_ship_nodes()

	# Decay disintegration hold timers
	var expired_dis: Array[String] = []
	for d_id in _engine_disintegrating_ids:
		_engine_disintegrating_ids[d_id] = float(_engine_disintegrating_ids[d_id]) - delta
		if float(_engine_disintegrating_ids[d_id]) <= 0.0:
			expired_dis.append(d_id)
	for d_id in expired_dis:
		_engine_disintegrating_ids.erase(d_id)

	var solo_hostile_scene: bool = (
		not _engine_focus_unit_id.is_empty()
		and _scene_hold_timer > 0.0
		and _current_scene in [DirectorScene.STRIKE_IMPACT, DirectorScene.CRUISER_LAUNCH]
		and _engine_unit_nodes.has(_engine_focus_unit_id)
		and not bool(_engine_unit_nodes[_engine_focus_unit_id]["is_friendly"])
	)

	var friendly_only_scene: bool = (
		_current_scene in [
			DirectorScene.TASK_FORCE_CRUISE,
			DirectorScene.STRIKE_LAUNCH,
			DirectorScene.PD_ENGAGEMENT,
			DirectorScene.ORBITAL_APPROACH
		]
	)

	var frame: Dictionary = _compute_engine_3d_frame()
	var cur_f_focus: String = str(frame["friendly_focus_id"])
	var cur_e_focus: String = str(frame["foreign_focus_id"])
	var friendly_sector_cut: bool = (cur_f_focus != _last_friendly_focus_id)
	var foreign_sector_cut: bool = (cur_e_focus != _last_foreign_focus_id)
	_last_friendly_focus_id = cur_f_focus
	_last_foreign_focus_id = cur_e_focus
	var lerp_pos_t: float = minf(1.0, delta * 3.5)
	var lerp_rot_t: float = minf(1.0, delta * 4.0)

	for uid in _engine_unit_nodes:
		var rec: Dictionary = _engine_unit_nodes[uid]
		var node: Node3D = rec["root"]
		if not is_instance_valid(node):
			continue
		var u = _combat_engine.get_unit(uid)
		if u == null:
			node.visible = false
			continue
		var is_friendly: bool = bool(rec["is_friendly"])
		var is_surrendered: bool = (u.get_status_name() == "SURRENDERED")
		var alive_vis: bool = (
			not _engine_disintegrated_ids.has(uid)
			and (
				(u.is_alive() and (is_friendly or u.visible_on_sensors))
				or is_surrendered
				or _engine_disintegrating_ids.has(uid)
			)
		)
		# Drive every unit's 3D position, heading, roll, and local optical-sector visibility from CombatEngine
		var y_layer: float = float(rec.get("y_layer", 0.0))
		var pose: Dictionary = _compute_engine_unit_3d_pose(uid, u, frame, y_layer)
		var in_sector: bool = bool(pose["in_optical_sector"])
		if friendly_only_scene and not is_friendly:
			node.visible = false
		elif solo_hostile_scene and not is_friendly:
			node.visible = alive_vis and (uid == _engine_focus_unit_id)
		else:
			node.visible = alive_vis and in_sector

		if str(rec["hull_class"]) == "Q-SHIP":
			ShipMeshBuilder.set_qship_containers_open(rec["raw_dict"], bool(u.unmasked))

		var target_p: Vector3 = pose["pos"]
		var is_sector_cut: bool = friendly_sector_cut if is_friendly else foreign_sector_cut
		if is_sector_cut or not in_sector or node.position.distance_to(target_p) > 80.0:
			node.position = target_p
		else:
			node.position = node.position.lerp(target_p, lerp_pos_t)
		var target_yaw_rad: float = deg_to_rad(float(pose["yaw_deg"]))
		node.rotation.y = lerp_angle(node.rotation.y, target_yaw_rad, lerp_rot_t)
		var target_roll_rad: float = deg_to_rad(float(pose["roll_deg"]))
		node.rotation.x = lerp_angle(node.rotation.x, target_roll_rad, lerp_rot_t)

		if _combat_engine.units.has(uid):
			var st: Dictionary = _combat_engine.get_unit_state(uid)
			var acc: PackedFloat64Array = st["acceleration"]
			var acc_mag: float = sqrt(acc[0] * acc[0] + acc[1] * acc[1])
			var drive_online: bool = (not is_surrendered) and u.is_alive() and (int(u.drive_state) != 0)
			var burning: bool = drive_online and acc_mag > 500.0
			var plen: float = (1.55 + 0.14 * sin(_fx_pulse_time * 20.0)) if burning else 0.45
			for p in rec["plumes"]:
				if is_instance_valid(p):
					p.visible = drive_online and (str(rec["hull_class"]) != "STATION")
					p.scale = Vector3(plen, 1.1 if burning else 0.72, 1.1 if burning else 0.72)

	# Animate Marine assault shuttle docking onto the surrendered ship in CombatEngine mode
	if is_instance_valid(_marine_shuttle_node):
		var b_tid: String = str(_combat_engine.active_boarding_target_id)
		var show_eng_shuttle: bool = (
			_current_scene == DirectorScene.MARINE_BOARDING
			or not b_tid.is_empty()
		)
		if show_eng_shuttle:
			if _marine_shuttle_node.get_parent() != _scene_root and is_instance_valid(_scene_root):
				_marine_shuttle_node.reparent(_scene_root, false)
			if is_instance_valid(_marine_dock_light) and _marine_dock_light.get_parent() != _scene_root and is_instance_valid(_scene_root):
				_marine_dock_light.reparent(_scene_root, false)
			var focus_tid: String = b_tid if not b_tid.is_empty() else _engine_focus_unit_id
			var tgt_origin: Vector3 = Vector3(2600.0, 0.0, 0.0)
			if _engine_unit_nodes.has(focus_tid) and is_instance_valid(_engine_unit_nodes[focus_tid]["root"]):
				tgt_origin = (_engine_unit_nodes[focus_tid]["root"] as Node3D).global_position
			_marine_shuttle_node.visible = true
			if is_instance_valid(_marine_dock_light):
				_marine_dock_light.visible = true
				_marine_dock_light.global_position = tgt_origin + Vector3(0.0, 1.2, -3.4)
			_marine_cam_timer += delta
			var prog_e: float = 0.0
			if not b_tid.is_empty():
				var dur_e: float = maxf(1.0, _combat_engine.active_boarding_end_time - _combat_engine.active_boarding_start_time)
				prog_e = clampf((_combat_engine.sim_time - _combat_engine.active_boarding_start_time) / dur_e, 0.0, 1.0)
			else:
				prog_e = fmod(_marine_cam_timer * 0.085, 1.0)
			var approach_t: float = clampf(prog_e / 0.70, 0.0, 1.0)
			var start_pt: Vector3 = tgt_origin + Vector3(-24.0, 7.0, -24.0)
			var stage_pt: Vector3 = tgt_origin + Vector3(-2.5, 1.8, -11.0)
			var dock_pt: Vector3 = tgt_origin + Vector3(0.0, 0.6, -4.2)
			var airlock_hull: Vector3 = tgt_origin + Vector3(0.0, 0.6, -2.0)
			var target_pos_s: Vector3
			if approach_t < 0.55:
				var u_t: float = approach_t / 0.55
				target_pos_s = start_pt.lerp(stage_pt, u_t * u_t * (3.0 - 2.0 * u_t))
			else:
				var v_t: float = (approach_t - 0.55) / 0.45
				target_pos_s = stage_pt.lerp(dock_pt, v_t * v_t * (3.0 - 2.0 * v_t))
			if _marine_shuttle_node.global_position.distance_to(target_pos_s) > 40.0:
				_marine_shuttle_node.global_position = target_pos_s
			else:
				_marine_shuttle_node.global_position = _marine_shuttle_node.global_position.lerp(target_pos_s, minf(1.0, delta * 3.5))
			var aim_world: Vector3 = stage_pt if approach_t < 0.45 else airlock_hull
			if _marine_shuttle_node.global_position.distance_to(aim_world) > 0.35:
				_marine_shuttle_node.look_at_from_position(_marine_shuttle_node.global_position, aim_world, Vector3.UP)
				_marine_shuttle_node.rotate_object_local(Vector3.UP, PI * 0.5)
			var docked_e: bool = approach_t >= 0.96
			if docked_e and not _marine_dock_sparks_fired:
				_marine_dock_sparks_fired = true
				_spawn_pd_hit_sparks(tgt_origin + Vector3(0.0, 0.6, -2.8))
			elif not docked_e:
				_marine_dock_sparks_fired = false
			for sp in _marine_shuttle_plumes:
				if is_instance_valid(sp):
					sp.visible = not docked_e
					sp.scale = Vector3(0.45 if approach_t > 0.55 else 1.15, 0.85, 0.85)
			if is_instance_valid(_marine_dock_light):
				var pulse_e: float = 0.5 + 0.5 * sin(_fx_pulse_time * (8.0 if docked_e else 4.0))
				_marine_dock_light.light_color = Color(0.25, 0.96, 0.85) if docked_e else Color(1.0, 0.68, 0.22)
				_marine_dock_light.light_energy = 2.5 + 5.5 * pulse_e
		else:
			_marine_shuttle_node.visible = false
			if is_instance_valid(_marine_dock_light):
				_marine_dock_light.visible = false

	if is_instance_valid(_caledon_planet_node):
		var show_planet: bool = (
			not _is_ghost_trail
			and not _is_operation_starfall
			and _current_scene == DirectorScene.ORBITAL_APPROACH
		)
		_caledon_planet_node.visible = show_planet
		if show_planet:
			if is_instance_valid(_caledon_surface_mesh):
				_caledon_surface_mesh.rotate_y(delta * 0.008)
			if is_instance_valid(_caledon_cloud_mesh):
				_caledon_cloud_mesh.rotate_y(delta * 0.013)


func set_mission_state(state) -> void:
	_mission_state = state
	_is_operation_starfall = (
		state != null
		and state.has_method("is_operation_starfall")
		and state.is_operation_starfall()
	)
	_is_ghost_trail = (
		state != null
		and state.has_method("is_ghost_trail")
		and state.is_ghost_trail()
	)
	_sync_mission_3d_assets()
	_reset_event_trackers()


func _active_enemy_capital_nodes() -> Array[Node3D]:
	if _is_ghost_trail and is_instance_valid(_qship_node):
		return [_qship_node]
	if _is_operation_starfall and is_instance_valid(_anvil_station_node):
		var out: Array[Node3D] = [_anvil_station_node]
		if _enemy_cl_nodes.size() >= 1 and is_instance_valid(_enemy_cl_nodes[0]):
			out.append(_enemy_cl_nodes[0])
		return out
	return _enemy_cl_nodes


func _sync_mission_3d_assets() -> void:
	if _scene_root == null:
		return
	var need_spectre: bool = _is_operation_starfall or _is_ghost_trail
	if need_spectre:
		if _spectre_node == null:
			var spectre: Dictionary = ShipMeshBuilder.build_republic_frigate("FF-19")
			_spectre_node = spectre["root"]
			_spectre_plumes = spectre["plumes"]
			_friendly_pd_turrets.append_array(spectre["pd_turrets"])
			_spectre_node.position = Vector3(5.8, 2.2, -8.2)
			_scene_root.add_child(_spectre_node)
		_spectre_node.visible = true
	elif _spectre_node != null:
		_spectre_node.visible = false

	if _is_operation_starfall:
		if _anvil_station_node == null and _enemy_cruiser_group != null:
			var anvil: Dictionary = ShipMeshBuilder.build_anvil_station()
			_anvil_station_node = anvil["root"]
			_anvil_station_node.position = Vector3(16.0, 0.0, 4.0)
			_enemy_cl_pd_turrets.append_array(anvil["pd_turrets"])
			_enemy_cruiser_group.add_child(_anvil_station_node)
		if _anvil_station_node != null:
			_anvil_station_node.visible = true
		if _qship_node != null:
			_qship_node.visible = false
		if _escorted_qship_node != null:
			_escorted_qship_node.visible = false
		if _freighter_node != null:
			_freighter_node.visible = false
		if _ksdf_corvette_node != null:
			_ksdf_corvette_node.visible = false
		if _enemy_cl_nodes.size() >= 2:
			_enemy_cl_nodes[0].visible = true
			_enemy_cl_nodes[1].visible = false
	elif _is_ghost_trail:
		if _anvil_station_node != null:
			_anvil_station_node.visible = false
		if _qship_node == null and _enemy_cruiser_group != null:
			_qship_dict = ShipMeshBuilder.build_blockade_runner_qship()
			_qship_node = _qship_dict["root"] as Node3D
			_qship_node.position = Vector3(2.0, 0.0, 0.0)
			_qship_node.rotation_degrees = Vector3(0.0, 180.0, 0.0)
			_enemy_cl_pd_turrets.append_array(_qship_dict["pd_turrets"])
			_enemy_cruiser_group.add_child(_qship_node)
		if _qship_node != null:
			_qship_node.visible = true
			var unmasked: bool = _mission_state != null and bool(_mission_state.get("gamma_unmasked"))
			ShipMeshBuilder.set_qship_containers_open(_qship_dict, unmasked)
		if _escorted_qship_node == null and _scene_root != null:
			_escorted_qship_dict = ShipMeshBuilder.build_blockade_runner_qship()
			_escorted_qship_node = _escorted_qship_dict["root"] as Node3D
			_escorted_qship_node.position = Vector3(-13.5, -0.4, 0.0)
			ShipMeshBuilder.set_qship_containers_open(_escorted_qship_dict, true)
			_scene_root.add_child(_escorted_qship_node)
		if _escorted_qship_node != null:
			_escorted_qship_node.visible = false
		# Keep civilian Convoy Alpha (freighter) & neutral Convoy Beta (KSDF corvette) out of the Q-Ship combat/boarding frame
		if _freighter_node != null:
			_freighter_node.visible = false
		if _ksdf_corvette_node != null:
			_ksdf_corvette_node.visible = false
		# Hide Raider Battlecruiser #1 & #2 in Q-Ship sector
		if _enemy_cl_nodes.size() >= 2:
			_enemy_cl_nodes[0].visible = false
			_enemy_cl_nodes[1].visible = false
	else:
		if _anvil_station_node != null:
			_anvil_station_node.visible = false
		if _qship_node != null:
			_qship_node.visible = false
		if _escorted_qship_node != null:
			_escorted_qship_node.visible = false
		if _freighter_node != null:
			_freighter_node.visible = false
		if _ksdf_corvette_node != null:
			_ksdf_corvette_node.visible = false
		if _enemy_cl_nodes.size() >= 2:
			_enemy_cl_nodes[0].visible = true
			_enemy_cl_nodes[1].visible = true


func is_in_battle_sequence() -> bool:
	if not visible:
		return false
	var is_combat_scene: bool = _current_scene in [
		DirectorScene.STRIKE_LAUNCH,
		DirectorScene.CRUISER_LAUNCH,
		DirectorScene.CM_LAUNCH,
		DirectorScene.CM_INTERCEPT,
		DirectorScene.PD_ENGAGEMENT,
		DirectorScene.STRIKE_IMPACT
	]
	if not is_combat_scene:
		return false
	return (
		_scene_hold_timer > 0.0
		or _pd_kills_queued > 0
		or (_pd_target_missile != null and is_instance_valid(_pd_target_missile))
		or not _pending_events.is_empty()
	)


func _reset_event_trackers() -> void:
	_prev_screen_status = "NOT_ISSUED"
	_prev_intercept_status = "IDLE"
	_prev_intercept_course = "NONE"
	_prev_enemy_total = 0
	_prev_cm_total = 0
	_prev_off_total = 0
	_prev_off_hits = 0
	_prev_off_misses = 0
	_prev_broadside_total = 0
	_prev_broadside_hits = 0
	_prev_broadside_misses = 0
	_prev_cm_hits = 0
	_prev_enemy_cm_total = 0
	_prev_enemy_cm_hits = 0
	_prev_pd_hits = 0
	_prev_impacts = 0
	_prev_destroyers_defeated = false
	_prev_cruiser_hull = 100.0
	_destroyers_disintegrated = false
	_cruisers_disintegrated = false
	_warspite_disintegrated = false
	_strike_target_is_cruisers = false
	_energy_battle_active = false
	_laser_fire_cooldown = 0.0
	_current_scene = DirectorScene.TASK_FORCE_CRUISE
	_scene_priority = 0
	_scene_hold_timer = 0.0
	_shot_variant = 0
	_shot_timer = 0.0
	_shot_cut_instant = true
	_camera_shake = 0.0
	_camera_roll = 0.0
	_pd_active_timer = 0.0
	_enemy_pd_active_timer = 0.0
	_sidewall_impact_pulse = 0.0
	_tracking_salvo_side = ""
	_tracking_salvo_count = 0
	_tracking_salvo_timer = 0.0
	_tracked_lead_missile = null
	_pd_target_missile = null
	_pd_target_vel = Vector3.ZERO
	_pd_target_kill_timer = 0.0
	_pd_kills_queued = 0
	_pd_next_spawn_delay = 0.0
	_pd_last_kill_pos = Vector3(18.0, 1.0, 0.0)
	_warspite_impact_timer = 0.0
	_warspite_impact_side_z = 4.2
	_prev_boarding_state = "NOT_AVAILABLE"
	_marine_dock_sparks_fired = false
	_marine_cam_timer = 0.0
	_pending_events.clear()
	_clear_fx()
	if is_instance_valid(_marine_shuttle_node):
		_marine_shuttle_node.visible = false
	if is_instance_valid(_marine_dock_light):
		_marine_dock_light.visible = false
	if is_instance_valid(_warspite_node):
		_warspite_node.visible = true
	if is_instance_valid(_capital_showcase_group):
		_capital_showcase_group.visible = false
	if is_instance_valid(_amphibious_showcase_group):
		_amphibious_showcase_group.visible = false
	if is_instance_valid(_rep_marine_showcase_group):
		_rep_marine_showcase_group.visible = false
	if is_instance_valid(_dauntless_showcase_group):
		_dauntless_showcase_group.visible = false
	for n in _enemy_dd_nodes:
		if is_instance_valid(n):
			n.visible = true
	for n in _enemy_cl_nodes:
		if is_instance_valid(n):
			n.visible = true
	if is_instance_valid(_enemy_destroyer_group):
		_enemy_destroyer_group.visible = false
	if is_instance_valid(_enemy_cruiser_group):
		_enemy_cruiser_group.visible = false
	if is_instance_valid(_caledon_planet_node):
		_caledon_planet_node.visible = false
	_sync_mission_3d_assets()


func _position_on_secondary_screen() -> void:
	var screen_count: int = DisplayServer.get_screen_count()
	if screen_count > 1:
		var main_screen: int = DisplayServer.window_get_current_screen(0)
		var target_screen: int = 1 if main_screen == 0 else 0
		var screen_pos: Vector2i = DisplayServer.screen_get_position(target_screen)
		var screen_size: Vector2i = DisplayServer.screen_get_size(target_screen)
		position = screen_pos + (screen_size - size) / 2
	else:
		position = Vector2i(120, 90)


func _build_3d_world() -> void:
	_scene_root = Node3D.new()
	add_child(_scene_root)

	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var sky_mat: ShaderMaterial = ShaderMaterial.new()
	var sky_sh: Shader = Shader.new()
	sky_sh.code = SPACE_SKY_SHADER_CODE
	sky_mat.shader = sky_sh
	sky_mat.set_shader_parameter("sun_dir", Vector3(0.55, 0.44, 0.71).normalized())
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.34, 0.52)
	env.ambient_light_energy = 0.46
	env.glow_enabled = true
	env.glow_intensity = 1.25
	env.glow_bloom = 0.34
	env.glow_hdr_threshold = 0.85
	env_node.environment = env
	_scene_root.add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 2.55
	sun.rotation_degrees = Vector3(-26.0, 38.0, 0.0)
	_scene_root.add_child(sun)

	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.light_color = Color(0.26, 0.68, 1.0)
	rim.light_energy = 1.15
	rim.rotation_degrees = Vector3(22.0, -142.0, 0.0)
	_scene_root.add_child(rim)

	var warm_fill: DirectionalLight3D = DirectionalLight3D.new()
	warm_fill.light_color = Color(0.85, 0.52, 0.32)
	warm_fill.light_energy = 0.35
	warm_fill.rotation_degrees = Vector3(14.0, 128.0, 0.0)
	_scene_root.add_child(warm_fill)

	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.near = 0.1
	_camera.far = 900.0
	_camera.position = Vector3(25.5, 8.0, 0.0)
	_scene_root.add_child(_camera)
	_camera.look_at(Vector3.ZERO, Vector3.UP)
	_shot_cut_instant = true

	_build_starfield()
	_build_speed_streaks()
	_build_caledon_planet()

	_fx_container = Node3D.new()
	_scene_root.add_child(_fx_container)


func _ensure_world_built() -> void:
	if not _friendly_built:
		_friendly_built = true
		_build_friendly_task_group()
	if not _enemy_built:
		_enemy_built = true
		_build_enemy_forces()


func _build_speed_streaks() -> void:
	# Subtle 3D cosmic dust / hyper-velocity speed filaments streaming past the optical drone during burns & missile chases
	var streaks: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 84
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(1.0, 0.022, 0.022)
	_speed_streak_mat = StandardMaterial3D.new()
	_speed_streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_speed_streak_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_speed_streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_speed_streak_mat.albedo_color = Color(0.62, 0.86, 1.0, 0.32)
	_speed_streak_mat.emission_enabled = true
	_speed_streak_mat.emission = Color(0.55, 0.85, 1.0)
	_speed_streak_mat.emission_energy_multiplier = 2.0
	mesh.material = _speed_streak_mat
	mm.mesh = mesh

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4242
	_speed_streak_offsets.clear()
	for i in range(mm.instance_count):
		var off: Vector3 = Vector3(
			rng.randf_range(-34.0, 34.0),
			rng.randf_range(-16.0, 16.0),
			rng.randf_range(-24.0, 24.0)
		)
		if off.length() < 4.5:
			off.y += 6.0
		_speed_streak_offsets.append(off)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, off))
	streaks.multimesh = mm
	streaks.visible = false
	_speed_streaks_node = streaks
	_scene_root.add_child(streaks)


func _build_starfield() -> void:
	var stars: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 480
	var star_mesh: BoxMesh = BoxMesh.new()
	star_mesh.size = Vector3(0.42, 0.42, 0.42)
	var star_mat: StandardMaterial3D = StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.albedo_color = Color(0.88, 0.94, 1.0)
	star_mat.emission_enabled = true
	star_mat.emission = Color(0.92, 0.96, 1.0)
	star_mat.emission_energy_multiplier = 1.8
	star_mesh.material = star_mat
	mm.mesh = star_mesh

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9001
	for i in range(mm.instance_count):
		var dir: Vector3 = Vector3(
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-1.0, 1.0)
		).normalized()
		var dist: float = rng.randf_range(320.0, 760.0)
		var s: float = rng.randf_range(0.5, 2.4)
		var t: Transform3D = Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), dir * dist)
		mm.set_instance_transform(i, t)
	stars.multimesh = mm
	_starfield_node = stars
	_scene_root.add_child(stars)


func _build_caledon_planet() -> void:
	# Multi-layer procedural 3D shader planet (Option A: Earth-like habitable Caledon Prime)
	_caledon_planet_node = Node3D.new()
	_caledon_planet_node.position = Vector3(145.0, -142.0, -98.0)
	_caledon_planet_node.visible = false
	_scene_root.add_child(_caledon_planet_node)

	var planet_radius: float = 165.0
	var sun_dir: Vector3 = Vector3(0.55, 0.44, 0.71).normalized()

	# 1. Surface sphere (continents, specular oceans, polar caps, night-side coastal city lights)
	_caledon_surface_mesh = MeshInstance3D.new()
	var surf_sphere: SphereMesh = SphereMesh.new()
	surf_sphere.radius = planet_radius
	surf_sphere.height = planet_radius * 2.0
	surf_sphere.radial_segments = 64
	surf_sphere.rings = 40
	var surf_mat: ShaderMaterial = ShaderMaterial.new()
	var surf_sh: Shader = Shader.new()
	surf_sh.code = PLANET_SURFACE_SHADER_CODE
	surf_mat.shader = surf_sh
	surf_mat.set_shader_parameter("sun_dir", sun_dir)
	surf_sphere.material = surf_mat
	_caledon_surface_mesh.mesh = surf_sphere
	_caledon_planet_node.add_child(_caledon_surface_mesh)

	# 2. Independently drifting volumetric cloud deck
	_caledon_cloud_mesh = MeshInstance3D.new()
	var cloud_sphere: SphereMesh = SphereMesh.new()
	cloud_sphere.radius = planet_radius * 1.013
	cloud_sphere.height = cloud_sphere.radius * 2.0
	cloud_sphere.radial_segments = 64
	cloud_sphere.rings = 40
	var cloud_mat: ShaderMaterial = ShaderMaterial.new()
	var cloud_sh: Shader = Shader.new()
	cloud_sh.code = PLANET_CLOUD_SHADER_CODE
	cloud_mat.shader = cloud_sh
	cloud_mat.set_shader_parameter("sun_dir", sun_dir)
	cloud_sphere.material = cloud_mat
	_caledon_cloud_mesh.mesh = cloud_sphere
	_caledon_planet_node.add_child(_caledon_cloud_mesh)

	# 3. Rayleigh blue atmospheric limb halo + warm sunset terminator arc
	var atmo_mesh: MeshInstance3D = MeshInstance3D.new()
	var atmo_sphere: SphereMesh = SphereMesh.new()
	atmo_sphere.radius = planet_radius * 1.055
	atmo_sphere.height = atmo_sphere.radius * 2.0
	atmo_sphere.radial_segments = 64
	atmo_sphere.rings = 40
	var atmo_mat: ShaderMaterial = ShaderMaterial.new()
	var atmo_sh: Shader = Shader.new()
	atmo_sh.code = PLANET_ATMO_SHADER_CODE
	atmo_mat.shader = atmo_sh
	atmo_mat.set_shader_parameter("sun_dir", sun_dir)
	atmo_sphere.material = atmo_mat
	atmo_mesh.mesh = atmo_sphere
	_caledon_planet_node.add_child(atmo_mesh)


func _build_friendly_task_group() -> void:
	var warspite: Dictionary = ShipMeshBuilder.build_republic_cruiser("CL-14")
	_warspite_node = warspite["root"]
	_warspite_plumes = warspite["plumes"]
	_warspite_exhaust_mat = warspite["exhaust_mat"]
	_friendly_pd_turrets.append_array(warspite["pd_turrets"])
	_scene_root.add_child(_warspite_node)

	_port_sidewall_mesh = ShipMeshBuilder.create_sidewall_shield(Vector3(0.0, 0.1, -4.8))
	_stbd_sidewall_mesh = ShipMeshBuilder.create_sidewall_shield(Vector3(0.0, 0.1, 4.8))
	_warspite_node.add_child(_port_sidewall_mesh)
	_warspite_node.add_child(_stbd_sidewall_mesh)

	var spitfire: Dictionary = ShipMeshBuilder.build_republic_destroyer("DD-42")
	_spitfire_node = spitfire["root"]
	_spitfire_plumes = spitfire["plumes"]
	_spitfire_exhaust_mat = spitfire["exhaust_mat"]
	_friendly_pd_turrets.append_array(spitfire["pd_turrets"])
	_spitfire_node.position = Vector3(-6.5, 1.2, -9.2)
	_scene_root.add_child(_spitfire_node)

	var gallant: Dictionary = ShipMeshBuilder.build_republic_destroyer("DD-47")
	_gallant_node = gallant["root"]
	_gallant_plumes = gallant["plumes"]
	_gallant_exhaust_mat = gallant["exhaust_mat"]
	_friendly_pd_turrets.append_array(gallant["pd_turrets"])
	_gallant_node.position = Vector3(-6.5, -1.2, 9.2)
	_scene_root.add_child(_gallant_node)
	_sync_mission_3d_assets()


func _build_enemy_forces() -> void:
	# Separate enemy optical-drone sectors by 2,400+ units so enemies are NEVER unrealistically visible by eye from TG 14.2!
	_enemy_destroyer_group = Node3D.new()
	_enemy_destroyer_group.position = Vector3(2400.0, 0.0, -350.0)
	_enemy_destroyer_group.visible = false
	_scene_root.add_child(_enemy_destroyer_group)
	_enemy_dd_nodes.clear()
	for offset in [Vector3(0.0, 1.4, -4.2), Vector3(4.2, -1.2, 4.2)]:
		var dd: Dictionary = ShipMeshBuilder.build_raider_destroyer()
		var root: Node3D = dd["root"]
		root.position = offset
		root.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		_enemy_dd_pd_turrets.append_array(dd["pd_turrets"])
		_enemy_dd_nodes.append(root)
		_enemy_destroyer_group.add_child(root)

	_enemy_cruiser_group = Node3D.new()
	_enemy_cruiser_group.position = Vector3(3800.0, 4.0, 350.0)
	_enemy_cruiser_group.visible = false
	_scene_root.add_child(_enemy_cruiser_group)
	_enemy_cl_nodes.clear()
	_enemy_cl_plumes.clear()
	var cl_len_profile: Array[float] = [0.84, 1.18, 0.78, 0.92, 1.08, 0.72]
	var cl_idx: int = 0
	for offset in [Vector3(0.0, 2.2, -10.5), Vector3(9.5, -2.2, 10.5)]:
		var cl: Dictionary = ShipMeshBuilder.build_raider_cruiser()
		var root: Node3D = cl["root"]
		root.position = offset
		root.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		_enemy_cl_pd_turrets.append_array(cl["pd_turrets"])
		var cl_plumes: Array = cl.get("plumes", [])
		for p_idx in range(cl_plumes.size()):
			var p_node: Node3D = cl_plumes[p_idx] as Node3D
			var base_len: float = cl_len_profile[p_idx % cl_len_profile.size()] * (1.0 if cl_idx == 0 else (0.94 + float(p_idx % 3) * 0.08))
			_enemy_cl_plumes.append({
				"node": p_node,
				"base_len": base_len,
				"phase": float(cl_idx * 7 + p_idx) * 1.37,
				"freq": 15.0 + float((p_idx * 5 + cl_idx * 3) % 11)
			})
		_enemy_cl_nodes.append(root)
		_enemy_cruiser_group.add_child(root)
		cl_idx += 1

	var shuttle: Dictionary = ShipMeshBuilder.build_marine_boarding_shuttle()
	_marine_shuttle_node = shuttle["root"]
	_marine_shuttle_plumes = shuttle["plumes"]
	_marine_shuttle_exhaust_mat = shuttle["exhaust_mat"]
	_marine_shuttle_node.position = Vector3(-28.0, 9.0, -34.0)
	_marine_shuttle_node.visible = false
	_enemy_cruiser_group.add_child(_marine_shuttle_node)
	_sync_mission_3d_assets()

	# Side-airlock pulsing docking beacon illuminating the Vaelor Hegemony battlecruiser's port flank
	_marine_dock_light = OmniLight3D.new()
	_marine_dock_light.position = Vector3(-0.8, 2.2, -14.2)
	_marine_dock_light.light_color = Color(0.28, 0.88, 1.0)
	_marine_dock_light.light_energy = 5.5
	_marine_dock_light.omni_range = 18.0
	_marine_dock_light.visible = false
	_enemy_cruiser_group.add_child(_marine_dock_light)


func _build_hud() -> void:
	var hud_layer: CanvasLayer = CanvasLayer.new()
	add_child(hud_layer)

	# Sleek widescreen cinema letterbox matte bars framing the optical drone feed
	var top_bar: ColorRect = ColorRect.new()
	top_bar.color = Color(0.01, 0.018, 0.032, 0.72)
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_bottom = 38.0
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(top_bar)

	var bot_bar: ColorRect = ColorRect.new()
	bot_bar.color = Color(0.01, 0.018, 0.032, 0.76)
	bot_bar.anchor_left = 0.0
	bot_bar.anchor_right = 1.0
	bot_bar.anchor_top = 1.0
	bot_bar.anchor_bottom = 1.0
	bot_bar.offset_top = -62.0
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(bot_bar)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 10)
	hud_layer.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var feed_tag: Label = Label.new()
	feed_tag.text = "●  OPTICAL DRONE FEED  ·  LIVE 3D"
	feed_tag.add_theme_font_size_override("font_size", 12)
	feed_tag.add_theme_color_override("font_color", Color(0.35, 0.95, 0.85))
	top_row.add_child(feed_tag)

	_hud_cam_tag_label = Label.new()
	_hud_cam_tag_label.text = "│  CAM 01 · HERO ORBIT"
	_hud_cam_tag_label.add_theme_font_size_override("font_size", 11)
	_hud_cam_tag_label.add_theme_color_override("font_color", Color(0.72, 0.84, 0.94))
	top_row.add_child(_hud_cam_tag_label)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer)

	_hud_trigger_button = Button.new()
	_hud_trigger_button.text = "REPLAY FX (SPACE)"
	_hud_trigger_button.add_theme_font_size_override("font_size", 11)
	_hud_trigger_button.pressed.connect(func() -> void: trigger_showcase_scene(_current_scene))
	top_row.add_child(_hud_trigger_button)

	_hud_angle_button = Button.new()
	_hud_angle_button.text = "NEXT ANGLE (C)"
	_hud_angle_button.add_theme_font_size_override("font_size", 11)
	_hud_angle_button.pressed.connect(_cycle_shot_angle)
	top_row.add_child(_hud_angle_button)

	_hud_mode_button = Button.new()
	_hud_mode_button.text = "DIRECTOR: AUTO  (CLICK TO CYCLE)"
	_hud_mode_button.add_theme_font_size_override("font_size", 11)
	_hud_mode_button.pressed.connect(_cycle_manual_camera)
	top_row.add_child(_hud_mode_button)

	var mid_spacer: Control = Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(mid_spacer)

	_hud_scene_label = Label.new()
	_hud_scene_label.text = "TASK GROUP 14.2 — CRUISE FORMATION"
	_hud_scene_label.add_theme_font_size_override("font_size", 18)
	_hud_scene_label.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0))
	vbox.add_child(_hud_scene_label)

	_hud_detail_label = Label.new()
	_hud_detail_label.text = "RANS Warspite escorted by RANS Spitfire and RANS Gallant."
	_hud_detail_label.add_theme_font_size_override("font_size", 12)
	_hud_detail_label.add_theme_color_override("font_color", Color(0.62, 0.76, 0.88))
	vbox.add_child(_hud_detail_label)


func _pick_next_shot_variant(allow_same: bool = false) -> void:
	var prev: int = _shot_variant
	var next_v: int = _vfx_rng.randi_range(0, 3)
	if not allow_same and next_v == prev:
		next_v = (prev + _vfx_rng.randi_range(1, 3)) % 4
	_shot_variant = next_v
	_shot_timer = 0.0
	_shot_duration = _vfx_rng.randf_range(3.8, 5.2)
	_shot_cut_instant = true


func _cycle_shot_angle() -> void:
	_shot_variant = (_shot_variant + 1) % 4
	_shot_timer = 0.0
	_shot_cut_instant = true


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		match ke.keycode:
			KEY_SPACE:
				trigger_showcase_scene(_current_scene)
			KEY_C:
				_cycle_shot_angle()
			KEY_1:
				trigger_showcase_scene(DirectorScene.TASK_FORCE_CRUISE)
			KEY_2:
				trigger_showcase_scene(DirectorScene.SCREEN_MANEUVER)
			KEY_3:
				trigger_showcase_scene(DirectorScene.ENGINE_IGNITION)
			KEY_4:
				trigger_showcase_scene(DirectorScene.STRIKE_LAUNCH)
			KEY_5:
				trigger_showcase_scene(DirectorScene.STRIKE_IMPACT, false, true)
			KEY_6:
				trigger_showcase_scene(DirectorScene.CRUISER_LAUNCH)
			KEY_7:
				trigger_showcase_scene(DirectorScene.CM_LAUNCH)
			KEY_8:
				trigger_showcase_scene(DirectorScene.CM_INTERCEPT)
			KEY_9:
				trigger_showcase_scene(DirectorScene.PD_ENGAGEMENT)
			KEY_0:
				trigger_showcase_scene(DirectorScene.STRIKE_IMPACT, true, true)
			KEY_MINUS, KEY_O:
				trigger_showcase_scene(DirectorScene.ORBITAL_APPROACH)
			KEY_EQUAL, KEY_M:
				trigger_showcase_scene(DirectorScene.MARINE_BOARDING)
			KEY_B:
				trigger_showcase_scene(DirectorScene.CAPITAL_SHOWCASE)
			KEY_L:
				trigger_showcase_scene(DirectorScene.AMPHIBIOUS_SHOWCASE)
			KEY_P:
				trigger_showcase_scene(DirectorScene.REPUBLIC_MARINE_SHOWCASE)
			KEY_D:
				trigger_showcase_scene(DirectorScene.DAUNTLESS_SHOWCASE)


func trigger_showcase_scene(
	scene_id: int,
	energy_duel: bool = false,
	target_cruisers: bool = true
) -> void:
	# Immediately stages live 3D battle VFX for any scene on demand without playing through the mission!
	_ensure_world_built()
	_auto_director = false
	if is_instance_valid(_hud_mode_button):
		_hud_mode_button.text = "CAM: SHOWCASE  (NEXT / AUTO)"
	_clear_fx()
	_pending_events.clear()
	_pd_kills_queued = 0
	_pd_target_missile = null
	_warspite_impact_timer = 0.0
	_pd_active_timer = 0.0
	_enemy_pd_active_timer = 0.0
	_showcase_energy_timer = 0.0
	_showcase_burn_timer = 0.0
	_destroyers_disintegrated = false
	_cruisers_disintegrated = false
	_warspite_disintegrated = false

	# Restore all ships visible so scenes can be replayed cleanly
	if is_instance_valid(_warspite_node):
		_warspite_node.visible = true
	if is_instance_valid(_capital_showcase_group):
		_capital_showcase_group.visible = (scene_id == DirectorScene.CAPITAL_SHOWCASE)
	if is_instance_valid(_amphibious_showcase_group):
		_amphibious_showcase_group.visible = (scene_id == DirectorScene.AMPHIBIOUS_SHOWCASE)
	if is_instance_valid(_rep_marine_showcase_group):
		_rep_marine_showcase_group.visible = (scene_id == DirectorScene.REPUBLIC_MARINE_SHOWCASE)
	if is_instance_valid(_dauntless_showcase_group):
		_dauntless_showcase_group.visible = (scene_id == DirectorScene.DAUNTLESS_SHOWCASE)
	for n in _enemy_dd_nodes:
		if is_instance_valid(n):
			n.visible = true
	for n in _enemy_cl_nodes:
		if is_instance_valid(n):
			n.visible = true

	_current_scene = scene_id
	_scene_hold_timer = 8.0
	_scene_priority = 10
	_pick_next_shot_variant(false)

	match scene_id:
		DirectorScene.TASK_FORCE_CRUISE:
			pass
		DirectorScene.SCREEN_MANEUVER:
			_showcase_burn_timer = 6.0
		DirectorScene.ENGINE_IGNITION:
			_showcase_burn_timer = 8.0
			_add_camera_shake(0.24)
		DirectorScene.STRIKE_LAUNCH:
			var ship_list: Array[Node3D] = [_warspite_node if target_cruisers else _gallant_node]
			_spawn_hull_bay_salvo(ship_list, Vector3.RIGHT, "REPUBLIC_STRIKE", 8, target_cruisers)
			_add_camera_shake(0.28)
		DirectorScene.STRIKE_IMPACT:
			_strike_target_is_cruisers = target_cruisers
			_energy_battle_active = energy_duel
			if target_cruisers:
				_enemy_cruiser_group.visible = true
				if energy_duel:
					_showcase_energy_timer = 8.0
				else:
					_enemy_pd_active_timer = 5.2
					var cap_tgts: Array[Node3D] = _active_enemy_capital_nodes()
					_spawn_ship_hitting_missiles(
						cap_tgts, Vector3(-42.0, 2.2, -3.0), "REPUBLIC_STRIKE", 4,
						Vector3(4.0, 1.2, 2.0), "PD_KILL", 13.5
					)
					_spawn_ship_hitting_missiles(
						cap_tgts, Vector3(-42.0, 1.0, 3.0), "REPUBLIC_STRIKE", 5,
						Vector3(5.6, 1.0, 2.0), "HULL_HIT"
					)
			else:
				_enemy_destroyer_group.visible = true
				_enemy_pd_active_timer = 4.2
				_spawn_ship_hitting_missiles(
					_enemy_dd_nodes, Vector3(-34.0, 1.6, -2.0), "REPUBLIC_STRIKE", 2,
					Vector3(1.5, 0.5, 0.8), "PD_KILL", 10.5
				)
				_spawn_ship_hitting_missiles(
					_enemy_dd_nodes, Vector3(-34.0, 0.8, 2.0), "REPUBLIC_STRIKE", 3,
					Vector3(2.0, 0.35, 0.75), "HULL_HIT"
				)
		DirectorScene.CRUISER_LAUNCH:
			_enemy_cruiser_group.visible = true
			_spawn_hull_bay_salvo(_active_enemy_capital_nodes(), Vector3.LEFT, "RAIDER", 8, true)
			_add_camera_shake(0.26)
		DirectorScene.CM_LAUNCH:
			var sp_list: Array[Node3D] = [_spitfire_node]
			_spawn_hull_bay_salvo(sp_list, Vector3.RIGHT, "COUNTER_MISSILE", 6, false)
			_add_camera_shake(0.22)
		DirectorScene.CM_INTERCEPT:
			var mid_pt: Vector3 = Vector3(1200.0, 1.0, 0.0)
			if target_cruisers:
				_spawn_3d_missiles(mid_pt + Vector3(-28.0, 0.5, -2.0), mid_pt + Vector3(6.0, 0.0, 0.0), "COUNTER_MISSILE", 6, false, 27.0, "CM_INTERCEPT")
				_spawn_3d_missiles(mid_pt + Vector3(28.0, 1.2, 2.0), mid_pt + Vector3(-6.0, 0.0, 0.0), "RAIDER", 6, false, 27.0, "CM_INTERCEPT")
			else:
				_spawn_3d_missiles(mid_pt + Vector3(-28.0, 0.5, -2.0), mid_pt + Vector3(6.0, 0.0, 0.0), "REPUBLIC_STRIKE", 5, false, 27.0, "CM_INTERCEPT")
				_spawn_3d_missiles(mid_pt + Vector3(28.0, 1.2, 2.0), mid_pt + Vector3(-6.0, 0.0, 0.0), "RAIDER_CM", 5, false, 27.0, "CM_INTERCEPT")
		DirectorScene.PD_ENGAGEMENT:
			_pd_kills_queued = 3
			_pd_active_timer = 7.5
			_spawn_pd_incoming_target()
		DirectorScene.MISSILES_IN_FLIGHT:
			_tracking_salvo_side = "ENEMY" if (_shot_variant % 2 == 0) else "FRIENDLY_STRIKE"
			_tracking_salvo_count = 6
			_tracking_salvo_timer = 5.5
			var mid_x: float = 1200.0
			if _tracking_salvo_side == "ENEMY":
				_tracked_lead_missile = _spawn_3d_missiles(Vector3(mid_x + 36.0, 0.0, 0.0), Vector3(mid_x - 80.0, 0.0, 0.0), "RAIDER", 6, true)
			else:
				_tracked_lead_missile = _spawn_3d_missiles(Vector3(mid_x - 36.0, 0.0, 0.0), Vector3(mid_x + 80.0, 0.0, 0.0), "REPUBLIC_STRIKE", 6, true)
		DirectorScene.ORBITAL_APPROACH:
			if is_instance_valid(_caledon_planet_node):
				_caledon_planet_node.visible = true
		DirectorScene.MARINE_BOARDING:
			_enemy_cruiser_group.visible = true
			_marine_cam_timer = 0.0
			_marine_dock_sparks_fired = false
			if is_instance_valid(_marine_shuttle_node):
				_marine_shuttle_node.visible = true
				_marine_shuttle_node.position = Vector3(-28.0, 9.0, -34.0)
		DirectorScene.CAPITAL_SHOWCASE:
			_ensure_capital_showcase_built()
			if is_instance_valid(_capital_showcase_group):
				_capital_showcase_group.visible = true
			var base_pos: Vector3 = Vector3(0.0, 0.0, -420.0)
			# Live exchange of RANS-M3 Glaive (Stage 1+2 & Stage 2) and VHN-M2 Scythe (Stage 1+2 & Stage 2)!
			_spawn_3d_missiles(base_pos + Vector3(-24.0, 2.2, -3.5), base_pos + Vector3(36.0, 0.5, 0.0), "REPUBLIC_GLAIVE", 4, false, 58.0, "HULL_HIT")
			_spawn_3d_missiles(base_pos + Vector3(-16.0, 4.0, -18.0), base_pos + Vector3(44.0, -2.5, 20.0), "REPUBLIC_GLAIVE_STAGE2", 3, false, 64.0, "HULL_HIT")
			_spawn_3d_missiles(base_pos + Vector3(24.0, 1.8, 3.5), base_pos + Vector3(-36.0, 0.5, 0.0), "VAELOR_SCYTHE", 4, false, 58.0, "HULL_HIT")
			_spawn_3d_missiles(base_pos + Vector3(16.0, -2.5, 18.0), base_pos + Vector3(-44.0, 3.5, -20.0), "VAELOR_SCYTHE_STAGE2", 3, false, 64.0, "HULL_HIT")
			_add_camera_shake(0.22)
		DirectorScene.AMPHIBIOUS_SHOWCASE:
			_ensure_amphibious_showcase_built()
			if is_instance_valid(_amphibious_showcase_group):
				_amphibious_showcase_group.visible = true
			_amphibious_timer = 0.0
			_amphibious_combat_timer = 0.0
			_amphibious_pd_burst_timer = 0.0
			_amphibious_touchdown_sparks_fired = false
			_spawn_amphibious_combat_wave()
		DirectorScene.REPUBLIC_MARINE_SHOWCASE:
			_ensure_rep_marine_showcase_built()
			if is_instance_valid(_rep_marine_showcase_group):
				_rep_marine_showcase_group.visible = true
			_rep_marine_timer = 0.0
			_rep_marine_combat_timer = 0.0
			_rep_marine_pd_burst_timer = 0.0
			_spawn_rep_marine_combat_wave()
		DirectorScene.DAUNTLESS_SHOWCASE:
			_ensure_dauntless_showcase_built()
			if is_instance_valid(_dauntless_showcase_group):
				_dauntless_showcase_group.visible = true
			_dauntless_timer = 0.0
			_dauntless_combat_timer = 0.0
			_dauntless_pd_burst_timer = 0.0
			_spawn_dauntless_combat_wave()


func _ensure_capital_showcase_built() -> void:
	if is_instance_valid(_capital_showcase_group):
		return
	_capital_showcase_group = Node3D.new()
	_capital_showcase_group.name = "CapitalShowcaseGroup"
	_capital_showcase_group.position = Vector3(0.0, 0.0, -420.0)
	_scene_root.add_child(_capital_showcase_group)

	var tempest: Dictionary = ShipMeshBuilder.build_republic_battleship("BB-01")
	var tempest_root: Node3D = tempest["root"]
	tempest_root.position = Vector3(-38.0, 0.0, 0.0)
	_capital_showcase_group.add_child(tempest_root)

	var aegis: Dictionary = ShipMeshBuilder.build_republic_battlecruiser("BC-04")
	var aegis_root: Node3D = aegis["root"]
	aegis_root.position = Vector3(-48.0, 4.5, -24.0)
	_capital_showcase_group.add_child(aegis_root)

	var tyrant: Dictionary = ShipMeshBuilder.build_vaelor_battleship()
	var tyrant_root: Node3D = tyrant["root"]
	tyrant_root.position = Vector3(38.0, 0.0, 0.0)
	tyrant_root.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_capital_showcase_group.add_child(tyrant_root)

	var hammerfall: Dictionary = ShipMeshBuilder.build_vaelor_battlecruiser()
	var hammerfall_root: Node3D = hammerfall["root"]
	hammerfall_root.position = Vector3(48.0, -3.5, 24.0)
	hammerfall_root.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_capital_showcase_group.add_child(hammerfall_root)


func _ensure_amphibious_showcase_built() -> void:
	if is_instance_valid(_amphibious_showcase_group):
		return
	_amphibious_showcase_group = Node3D.new()
	_amphibious_showcase_group.name = "AmphibiousShowcaseGroup"
	_amphibious_showcase_group.position = Vector3(0.0, 0.0, -560.0)
	_scene_root.add_child(_amphibious_showcase_group)

	var lha: Dictionary = ShipMeshBuilder.build_vaelor_lha()
	var lha_root: Node3D = lha["root"]
	lha_root.position = Vector3(0.0, 0.0, 0.0)
	_amphibious_showcase_group.add_child(lha_root)
	_amphibious_lha_pd_turrets.clear()
	for pt in lha.get("pd_turrets", []):
		if pt is Node3D and is_instance_valid(pt):
			_amphibious_lha_pd_turrets.append(pt)

	# Flight-deck landing beacon light on the forward deck bay
	_amphibious_deck_light = OmniLight3D.new()
	_amphibious_deck_light.position = Vector3(8.65, 0.65, 1.80)
	_amphibious_deck_light.light_color = Color(1.0, 0.68, 0.22)
	_amphibious_deck_light.light_energy = 3.5
	_amphibious_deck_light.omni_range = 8.0
	_amphibious_showcase_group.add_child(_amphibious_deck_light)

	# Primary Assault Lander executing live approach & touchdown onto the LHA forward flight deck
	var landing_dict: Dictionary = ShipMeshBuilder.build_vaelor_assault_lander()
	_amphibious_landing_lander = landing_dict["root"]
	_amphibious_landing_plumes = landing_dict.get("plumes", [])
	_amphibious_landing_lander.position = Vector3(24.0, 9.5, -14.0)
	_amphibious_showcase_group.add_child(_amphibious_landing_lander)

	# 2 flanking Assault Landers running combat-drop orbit around the LHA
	_amphibious_escort_landers.clear()
	var escort_offsets: Array[Vector3] = [
		Vector3(-5.0, 4.2, -13.5),
		Vector3(16.5, -2.2, 12.5)
	]
	for off in escort_offsets:
		var lander: Dictionary = ShipMeshBuilder.build_vaelor_assault_lander()
		var lander_root: Node3D = lander["root"]
		lander_root.position = off
		_amphibious_showcase_group.add_child(lander_root)
		_amphibious_escort_landers.append(lander_root)


func _ensure_rep_marine_showcase_built() -> void:
	if is_instance_valid(_rep_marine_showcase_group):
		return
	_rep_marine_showcase_group = Node3D.new()
	_rep_marine_showcase_group.name = "RepublicMarineShowcaseGroup"
	_rep_marine_showcase_group.position = Vector3(0.0, 0.0, -700.0)
	_scene_root.add_child(_rep_marine_showcase_group)

	var lha: Dictionary = ShipMeshBuilder.build_republic_lha("LHA-01")
	var lha_root: Node3D = lha["root"]
	lha_root.position = Vector3(0.0, 0.0, 0.0)
	_rep_marine_showcase_group.add_child(lha_root)
	_rep_marine_pd_turrets.clear()
	for pt in lha.get("pd_turrets", []):
		if pt is Node3D and is_instance_valid(pt):
			_rep_marine_pd_turrets.append(pt)

	# 2 Alcyone Marine Assault Dropships flanking the LHA bays
	_rep_marine_dropships.clear()
	var drop_offsets: Array[Vector3] = [
		Vector3(8.5, -2.6, 14.5),
		Vector3(2.5, -3.2, -15.0)
	]
	for off in drop_offsets:
		var drop: Dictionary = ShipMeshBuilder.build_republic_dropship()
		var drop_root: Node3D = drop["root"]
		drop_root.position = off
		_rep_marine_showcase_group.add_child(drop_root)
		_rep_marine_dropships.append(drop_root)

	# 2 Kestrel-class Republic LACs escorting off the dorsal launch trench
	_rep_marine_lacs.clear()
	var lac_offsets: Array[Vector3] = [
		Vector3(14.5, 4.8, -12.5),
		Vector3(-4.0, 5.8, 15.5)
	]
	for off in lac_offsets:
		var lac: Dictionary = ShipMeshBuilder.build_republic_lac()
		var lac_root: Node3D = lac["root"]
		lac_root.position = off
		_rep_marine_showcase_group.add_child(lac_root)
		_rep_marine_lacs.append(lac_root)
		for lpt in lac.get("pd_turrets", []):
			if lpt is Node3D and is_instance_valid(lpt):
				_rep_marine_pd_turrets.append(lpt)


func _spawn_rep_marine_combat_wave() -> void:
	var r_base: Vector3 = Vector3(0.0, 0.0, -700.0)
	_spawn_3d_missiles(r_base + Vector3(56.0, 14.0, -24.0), r_base + Vector3(2.0, 1.2, -1.5), "VAELOR_SCYTHE_STAGE2", 4, false, 44.0, "PD_KILL")
	_spawn_3d_missiles(r_base + Vector3(4.0, 1.8, -4.0), r_base + Vector3(54.0, 12.0, -22.0), "REPUBLIC_CM", 4, false, 52.0, "PD_KILL")
	_add_camera_shake(0.14)


func _update_rep_marine_showcase(delta: float) -> void:
	if _current_scene != DirectorScene.REPUBLIC_MARINE_SHOWCASE or not is_instance_valid(_rep_marine_showcase_group):
		return
	var r_base: Vector3 = _rep_marine_showcase_group.global_position
	_rep_marine_timer += delta
	_rep_marine_combat_timer += delta
	_rep_marine_pd_burst_timer -= delta

	if _rep_marine_combat_timer >= 4.2:
		_rep_marine_combat_timer = 0.0
		_spawn_rep_marine_combat_wave()

	_recover_turret_recoil(_rep_marine_pd_turrets, delta)
	if _rep_marine_pd_burst_timer <= 0.0 and not _rep_marine_pd_turrets.is_empty():
		_rep_marine_pd_burst_timer = 0.05
		var live_threat: Vector3 = _find_nearest_active_missile_to(r_base, r_base + Vector3(36.0, 10.0, -16.0))
		_fire_turret_burst(_rep_marine_pd_turrets, live_threat, Color(0.38, 0.92, 1.0), 1.3)

	for i in range(_rep_marine_dropships.size()):
		var d: Node3D = _rep_marine_dropships[i]
		if is_instance_valid(d):
			var ph: float = _rep_marine_timer * 0.7 + float(i) * 1.9
			d.position.y = (-1.2 if i == 0 else -2.0) + sin(ph) * 0.55
			d.rotation_degrees = Vector3(sin(ph * 0.8) * 3.5, sin(ph * 0.5) * 4.0, cos(ph * 0.7) * 5.0)

	for i in range(_rep_marine_lacs.size()):
		var l: Node3D = _rep_marine_lacs[i]
		if is_instance_valid(l):
			var ph: float = _rep_marine_timer * 1.15 + float(i) * 2.4
			l.position.y = (5.4 if i == 0 else 6.2) + sin(ph) * 0.85
			l.rotation_degrees = Vector3(sin(ph) * 5.0, cos(ph * 0.6) * 6.0, sin(ph * 0.9) * 12.0)


func _ensure_dauntless_showcase_built() -> void:
	if is_instance_valid(_dauntless_showcase_group):
		return
	_dauntless_showcase_group = Node3D.new()
	_dauntless_showcase_group.name = "DauntlessShowcaseGroup"
	_dauntless_showcase_group.position = Vector3(0.0, 0.0, -840.0)
	_scene_root.add_child(_dauntless_showcase_group)

	var daunt: Dictionary = ShipMeshBuilder.build_republic_dauntless("BC-22")
	var daunt_root: Node3D = daunt["root"]
	daunt_root.position = Vector3.ZERO
	_dauntless_showcase_group.add_child(daunt_root)
	_dauntless_pd_turrets.clear()
	for pt in daunt.get("pd_turrets", []):
		if pt is Node3D and is_instance_valid(pt):
			_dauntless_pd_turrets.append(pt)


func _spawn_dauntless_combat_wave() -> void:
	var d_base: Vector3 = Vector3(0.0, 0.0, -840.0)
	# Mixed Glaive + Mirage EW broadside salvo firing starboard + incoming Vaelor Scythe threat for PDS
	_spawn_3d_missiles(d_base + Vector3(1.5, 0.4, 4.2), d_base + Vector3(52.0, 8.0, 32.0), "REPUBLIC_GLAIVE", 4, false, 48.0, "HULL_HIT")
	_spawn_3d_missiles(d_base + Vector3(-1.5, -0.4, 4.2), d_base + Vector3(54.0, 6.0, 30.0), "REPUBLIC_MIRAGE", 3, false, 50.0, "PD_KILL")
	_spawn_3d_missiles(d_base + Vector3(54.0, 12.0, -24.0), d_base + Vector3(1.0, 1.0, -1.0), "VAELOR_SCYTHE_STAGE2", 4, false, 44.0, "PD_KILL")
	_add_camera_shake(0.16)


func _update_dauntless_showcase(delta: float) -> void:
	if _current_scene != DirectorScene.DAUNTLESS_SHOWCASE or not is_instance_valid(_dauntless_showcase_group):
		return
	var d_base: Vector3 = _dauntless_showcase_group.global_position
	_dauntless_timer += delta
	_dauntless_combat_timer += delta
	_dauntless_pd_burst_timer -= delta

	if _dauntless_combat_timer >= 4.0:
		_dauntless_combat_timer = 0.0
		_spawn_dauntless_combat_wave()

	_recover_turret_recoil(_dauntless_pd_turrets, delta)
	if _dauntless_pd_burst_timer <= 0.0 and not _dauntless_pd_turrets.is_empty():
		_dauntless_pd_burst_timer = 0.05
		var live_threat: Vector3 = _find_nearest_active_missile_to(d_base, d_base + Vector3(36.0, 9.0, -16.0))
		_fire_turret_burst(_dauntless_pd_turrets, live_threat, Color(0.38, 0.92, 1.0), 1.3)


func _spawn_amphibious_combat_wave() -> void:
	var a_base: Vector3 = Vector3(0.0, 0.0, -560.0)
	# Incoming Republic anti-ship missiles intercepted by LHA heavy PDS + glancing shield/hull hits
	_spawn_3d_missiles(a_base + Vector3(56.0, 14.0, -26.0), a_base + Vector3(2.0, 1.0, -1.5), "REPUBLIC_GLAIVE", 4, false, 44.0, "PD_KILL")
	_spawn_3d_missiles(a_base + Vector3(52.0, 8.5, 24.0), a_base + Vector3(-2.0, 0.8, 2.0), "REPUBLIC_STRIKE", 3, false, 42.0, "HULL_HIT")
	# LHA counter-missile / defensive salvo firing back
	_spawn_3d_missiles(a_base + Vector3(4.0, 1.4, -4.2), a_base + Vector3(54.0, 13.0, -24.0), "RAIDER_CM", 4, false, 52.0, "PD_KILL")
	_add_camera_shake(0.18)


func _update_amphibious_showcase(delta: float) -> void:
	if _current_scene != DirectorScene.AMPHIBIOUS_SHOWCASE or not is_instance_valid(_amphibious_showcase_group):
		return
	var a_base: Vector3 = _amphibious_showcase_group.global_position
	_amphibious_timer += delta
	_amphibious_combat_timer += delta
	_amphibious_pd_burst_timer -= delta

	# Periodic live combat waves so PDS fire, missiles, and explosions stay active
	if _amphibious_combat_timer >= 3.8:
		_amphibious_combat_timer = 0.0
		_spawn_amphibious_combat_wave()

	# LHA heavy quad-barrel PDS turrets actively track & engage incoming missiles
	_recover_turret_recoil(_amphibious_lha_pd_turrets, delta)
	if _amphibious_pd_burst_timer <= 0.0 and not _amphibious_lha_pd_turrets.is_empty():
		_amphibious_pd_burst_timer = 0.045
		var live_threat: Vector3 = _find_nearest_active_missile_to(a_base, a_base + Vector3(36.0, 10.0, -16.0))
		_fire_turret_burst(_amphibious_lha_pd_turrets, live_threat, Color(1.0, 0.62, 0.34), 1.4)

	# Animate primary Assault Lander: curved final approach -> hover & pitch-up flare -> touchdown on forward flight deck
	if is_instance_valid(_amphibious_landing_lander):
		var cycle_dur: float = 13.5
		var prog: float = fmod(_amphibious_timer, cycle_dur) / cycle_dur
		var start_pt: Vector3 = Vector3(22.0, 8.5, -10.0)
		var hover_pt: Vector3 = Vector3(8.65, 2.2, 1.80)
		var deck_pt: Vector3 = Vector3(8.65, 0.00, 1.80)
		var pos_l: Vector3 = deck_pt
		var yaw_deg: float = 0.0
		var pitch_deg: float = 0.0
		var roll_deg: float = 0.0
		var plume_scale_x: float = 1.0
		var landed: bool = false

		if prog < 0.50:
			# Phase 1: Curved final approach toward hover point above the forward landing circle
			var u: float = prog / 0.50
			var su: float = u * u * (3.0 - 2.0 * u)
			pos_l = start_pt.lerp(hover_pt, su)
			pos_l.z += sin(u * PI) * -2.2
			pos_l.y += sin(u * PI) * 1.1
			yaw_deg = lerpf(-38.0, 0.0, su)
			pitch_deg = lerpf(-8.0, 7.0, su)
			roll_deg = sin(u * PI) * 14.0
			plume_scale_x = lerpf(1.15, 0.55, su)
		elif prog < 0.78:
			# Phase 2: Vertical descent & flare onto the forward landing pad
			var v: float = (prog - 0.50) / 0.28
			var sv: float = v * v * (3.0 - 2.0 * v)
			pos_l = hover_pt.lerp(deck_pt, sv)
			pitch_deg = lerpf(7.0, 0.0, sv)
			plume_scale_x = lerpf(0.55, 0.12, sv)
		else:
			# Phase 3: Touchdown & magnetic deck lock
			pos_l = deck_pt
			landed = true
			plume_scale_x = 0.0

		_amphibious_landing_lander.position = pos_l
		_amphibious_landing_lander.rotation_degrees = Vector3(roll_deg, yaw_deg, pitch_deg)

		for pl in _amphibious_landing_plumes:
			if is_instance_valid(pl):
				pl.visible = not landed
				if not landed:
					pl.scale = Vector3(plume_scale_x, 0.85, 0.85)

		if landed and not _amphibious_touchdown_sparks_fired:
			_amphibious_touchdown_sparks_fired = true
			_spawn_pd_hit_sparks(a_base + deck_pt + Vector3(0.0, -0.32, 0.0))
		elif not landed:
			_amphibious_touchdown_sparks_fired = false

		if is_instance_valid(_amphibious_deck_light):
			var pulse_l: float = 0.5 + 0.5 * sin(_fx_pulse_time * (9.0 if landed else 4.5))
			_amphibious_deck_light.light_color = Color(0.28, 0.96, 0.72) if landed else Color(1.0, 0.68, 0.22)
			_amphibious_deck_light.light_energy = 2.5 + 5.0 * pulse_l

	# Subtle combat-drop flight weave on the 2 flanking Assault Landers
	for i in range(_amphibious_escort_landers.size()):
		var esc: Node3D = _amphibious_escort_landers[i]
		if not is_instance_valid(esc):
			continue
		var phase: float = _fx_pulse_time * 0.9 + float(i) * 2.1
		if i == 0:
			esc.position = Vector3(-5.0 + sin(phase * 0.6) * 2.2, 4.2 + sin(phase) * 0.65, -13.5 + cos(phase * 0.5) * 1.4)
			esc.rotation_degrees = Vector3(sin(phase) * 7.0, 0.0, cos(phase) * 3.0)
		else:
			esc.position = Vector3(16.5 + cos(phase * 0.55) * 2.0, -2.2 + cos(phase * 0.85) * 0.55, 12.5 + sin(phase * 0.5) * 1.5)
			esc.rotation_degrees = Vector3(-cos(phase) * 6.0, 0.0, sin(phase) * 3.0)


func _cycle_manual_camera() -> void:
	if _auto_director:
		_auto_director = false
		_current_scene = (_current_scene + 1) % DirectorScene.size()
		_pick_next_shot_variant(false)
		_hud_mode_button.text = "CAM: MANUAL  (NEXT / AUTO)"
	else:
		var next_scene: int = _current_scene + 1
		if next_scene >= DirectorScene.size():
			_auto_director = true
			_pick_next_shot_variant(false)
			_hud_mode_button.text = "DIRECTOR: AUTO  (CLICK TO CYCLE)"
		else:
			_current_scene = next_scene
			_pick_next_shot_variant(false)


func _add_camera_shake(amount: float, source_pos: Vector3 = Vector3.ZERO, check_distance: bool = false) -> void:
	var weight: float = 1.0
	if check_distance and is_instance_valid(_camera):
		var d: float = _camera.position.distance_to(source_pos)
		if d > 180.0:
			return
		weight = clampf(1.0 - (d / 180.0), 0.25, 1.0)
	_camera_shake = clampf(_camera_shake + amount * weight, 0.0, 1.35)


func _spawn_launch_flash(pos: Vector3, color: Color, energy: float = 8.5) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 30.0
	_fx_container.add_child(light)
	_active_fx.append({
		"node": light,
		"kind": "FLASH_LIGHT",
		"base_energy": energy,
		"age": 0.0,
		"lifetime": 0.42
	})


func _update_speed_streaks(delta: float) -> void:
	if not is_instance_valid(_speed_streaks_node) or not is_instance_valid(_camera):
		return
	var show_streaks: bool = false
	var speed_x: float = -34.0
	var streak_len: float = 2.4
	var tint: Color = Color(0.62, 0.88, 1.0, 0.30)

	match _current_scene:
		DirectorScene.ENGINE_IGNITION:
			show_streaks = true
			speed_x = -58.0
			streak_len = 4.2
			tint = Color(0.55, 0.88, 1.0, 0.42)
		DirectorScene.MISSILES_IN_FLIGHT:
			show_streaks = true
			var is_enemy: bool = (_tracking_salvo_side == "ENEMY")
			speed_x = 85.0 if is_enemy else -85.0
			streak_len = 6.5
			tint = Color(1.0, 0.56, 0.35, 0.38) if is_enemy else (
				Color(1.0, 0.82, 0.40, 0.38) if _tracking_salvo_side == "FRIENDLY_CM"
				else Color(0.55, 0.90, 1.0, 0.38)
			)
		DirectorScene.SCREEN_MANEUVER:
			show_streaks = true
			speed_x = -36.0
			streak_len = 2.6
		DirectorScene.STRIKE_LAUNCH, DirectorScene.CM_LAUNCH:
			show_streaks = true
			speed_x = -46.0
			streak_len = 3.2
		DirectorScene.TASK_FORCE_CRUISE:
			var pic: Dictionary = _mission_state.get_tactical_picture() if _mission_state != null else {}
			if pic.get("flagship_accel_mps2", 0.0) > 10.0:
				show_streaks = true
				speed_x = -40.0
				streak_len = 2.8

	_speed_streaks_node.visible = show_streaks
	if not show_streaks:
		return

	_speed_streaks_node.position = _camera.position
	if _speed_streak_mat != null:
		_speed_streak_mat.albedo_color = tint
		_speed_streak_mat.emission = Color(tint.r, tint.g, tint.b)
	var mm: MultiMesh = _speed_streaks_node.multimesh
	var scale_basis: Basis = Basis.IDENTITY.scaled(Vector3(streak_len, 1.0, 1.0))
	for i in range(_speed_streak_offsets.size()):
		var off: Vector3 = _speed_streak_offsets[i]
		off.x += speed_x * delta
		if off.x < -34.0:
			off.x += 68.0
		elif off.x > 34.0:
			off.x -= 68.0
		_speed_streak_offsets[i] = off
		mm.set_instance_transform(i, Transform3D(scale_basis, off))


func _process(delta: float) -> void:
	if not visible or (_mission_state == null and _combat_engine == null):
		return
	# Stage heavy GLB ship loads across initial frames AFTER the Bridge UI is already visible on screen!
	if not _friendly_built:
		if _deferred_build_countdown > 0:
			_deferred_build_countdown -= 1
			if is_instance_valid(_hud_scene_label):
				_hud_scene_label.text = "OPTICAL DRONE FEED — LINKING TELEMETRY..."
			return
		_friendly_built = true
		_build_friendly_task_group()
		return
	if not _enemy_built:
		_enemy_built = true
		_build_enemy_forces()
		return
	_camera_orbit_angle += delta * 0.22
	_fx_pulse_time += delta
	_shot_timer += delta
	_camera_shake = maxf(0.0, _camera_shake - delta * 1.85)
	_showcase_energy_timer = maxf(0.0, _showcase_energy_timer - delta)
	_showcase_burn_timer = maxf(0.0, _showcase_burn_timer - delta)
	_scene_hold_timer = maxf(0.0, _scene_hold_timer - delta)
	if _scene_hold_timer <= 0.0:
		_scene_priority = 0
	_pd_active_timer = maxf(0.0, _pd_active_timer - delta)
	_enemy_pd_active_timer = maxf(0.0, _enemy_pd_active_timer - delta)
	_warspite_impact_timer = maxf(0.0, _warspite_impact_timer - delta)
	_sidewall_impact_pulse = maxf(0.0, _sidewall_impact_pulse - delta * 1.4)

	# Auto-cut to a fresh camera angle during longer scenes so visuals never feel static or repetitive!
	if _shot_timer >= _shot_duration and _current_scene not in [DirectorScene.MARINE_BOARDING, DirectorScene.MISSILES_IN_FLIGHT]:
		_pick_next_shot_variant(false)

	if _combat_engine != null:
		if _auto_director and _scene_hold_timer <= 0.0 and _current_scene != DirectorScene.TASK_FORCE_CRUISE:
			_current_scene = DirectorScene.TASK_FORCE_CRUISE
			_engine_focus_unit_id = ""
			_pick_next_shot_variant(true)
		_process_pending_events(delta)
		_sync_engine_3d_fleet(delta)
	else:
		_detect_action_events()
		_process_pending_events(delta)
		_update_3d_ships(delta)
	_update_amphibious_showcase(delta)
	_update_rep_marine_showcase(delta)
	_update_dauntless_showcase(delta)
	_update_pd_railguns(delta)
	_update_fx(delta)
	_update_camera(delta)
	_update_speed_streaks(delta)
	_update_hud_labels()


func _detect_action_events() -> void:
	var salvo: Dictionary = _mission_state.get_salvo_summary()
	var screen_status: String = _mission_state.get_screen_order_status()
	var intercept_status: String = _mission_state.get_intercept_order_status()
	var intercept_course: String = _mission_state.get_intercept_course_name()
	var reported_enemy_count: int = _mission_state.get_reported_inbound_enemy_missiles().size()
	var cruiser_state: String = _mission_state.get_cruiser_group_state_name()
	var boarding_state: String = _mission_state.get_boarding_status_name()

	if boarding_state != _prev_boarding_state and boarding_state in ["SHUTTLE_LAUNCHED", "DOCKING", "SECURING_SHIP", "COMPLETED"]:
		_enemy_cruiser_group.visible = true
		if is_instance_valid(_marine_shuttle_node):
			_marine_shuttle_node.visible = true
		_trigger_director_scene(DirectorScene.MARINE_BOARDING, 6.5)
	elif _mission_state.warspite_hull_hp <= 0.0 and not _warspite_disintegrated:
		_warspite_disintegrated = true
		_trigger_ship_disintegration(Vector3.ZERO, _warspite_node, 1.45, false)
		_trigger_director_scene(DirectorScene.PD_ENGAGEMENT, 6.5)
	elif cruiser_state == "DESTROYED" and not _cruisers_disintegrated:
		_cruisers_disintegrated = true
		_strike_target_is_cruisers = true
		_enemy_cruiser_group.visible = true
		var cl_pos: Vector3 = _enemy_cruiser_group.position
		var lethal_hits: int = (salvo["broadside_hits"] - _prev_broadside_hits) + (salvo["offensive_hits"] - _prev_off_hits)
		if lethal_hits > 0:
			_enemy_pd_active_timer = 1.6
			_spawn_ship_hitting_missiles(
				_enemy_cl_nodes,
				Vector3(-38.0, 1.8, -3.0),
				"REPUBLIC_STRIKE",
				clampi(lethal_hits, 1, 6),
				Vector3(5.6, 1.0, 2.0),
				"HULL_HIT"
			)
			for i in range(_enemy_cl_nodes.size()):
				var cl_node: Node3D = _enemy_cl_nodes[i]
				_schedule_event(1.45 + float(i) * 0.25, "REACTOR_BREACH", cl_node.global_position, 1.4, cl_node, true)
		else:
			# Destroyed by close-range energy weapons (lasers/grasers) — no phantom missiles!
			_energy_battle_active = true
			for i in range(_enemy_cl_nodes.size()):
				var cl_node: Node3D = _enemy_cl_nodes[i]
				_spawn_laser_beam(cl_node.global_position + Vector3(-42.0, 4.0, 8.0), cl_node.global_position)
				_schedule_event(0.35 + float(i) * 0.28, "REACTOR_BREACH", cl_node.global_position, 1.4, cl_node, true)
		_trigger_director_scene(DirectorScene.STRIKE_IMPACT, 6.8, 10)
	elif _mission_state.forward_wing_defeated and not _prev_destroyers_defeated and not _destroyers_disintegrated:
		_destroyers_disintegrated = true
		_strike_target_is_cruisers = false
		_energy_battle_active = false
		_enemy_destroyer_group.visible = true
		_enemy_pd_active_timer = 1.4
		var dd_pos: Vector3 = _enemy_destroyer_group.position
		_spawn_ship_hitting_missiles(
			_enemy_dd_nodes,
			Vector3(-34.0, 1.2, -2.0),
			"REPUBLIC_STRIKE",
			3,
			Vector3(2.0, 0.35, 0.75),
			"HULL_HIT"
		)
		for i in range(_enemy_dd_nodes.size()):
			var dd_node: Node3D = _enemy_dd_nodes[i]
			_schedule_event(1.30 + float(i) * 0.22, "REACTOR_BREACH", dd_node.global_position, 0.95, dd_node, true)
		_trigger_director_scene(DirectorScene.STRIKE_IMPACT, 6.0, 10)
	elif salvo["enemy_cm_intercepted"] > _prev_cm_hits and not (_scene_hold_timer > 0.0 and 8 < _scene_priority):
		# Always show mid-space CM intercept FIRST (priority 8) before PD/hull hits, and never swallow while priority-10 holds!
		_clear_tracking_missiles()
		var cm_hits: int = clampi(salvo["enemy_cm_intercepted"] - _prev_cm_hits, 1, 12)
		_prev_cm_hits = salvo["enemy_cm_intercepted"]
		var mid_pt: Vector3 = Vector3(1200.0, 1.0, 0.0)
		_spawn_3d_missiles(mid_pt + Vector3(-28.0, 0.5, -2.0), mid_pt + Vector3(6.0, 0.0, 0.0), "COUNTER_MISSILE", cm_hits, false, 27.0, "CM_INTERCEPT")
		_spawn_3d_missiles(mid_pt + Vector3(28.0, 1.2, 2.0), mid_pt + Vector3(-6.0, 0.0, 0.0), "RAIDER", cm_hits, false, 27.0, "CM_INTERCEPT")
		_trigger_director_scene(DirectorScene.CM_INTERCEPT, 4.4, 8)
	elif int(salvo.get("enemy_cm_hits", 0)) > _prev_enemy_cm_hits and not (_scene_hold_timer > 0.0 and 8 < _scene_priority):
		# Vaelor Hegemony Talon Cluster interceptors colliding with our Republic broadside in mid-space!
		_clear_tracking_missiles()
		var ecm_hits: int = clampi(int(salvo.get("enemy_cm_hits", 0)) - _prev_enemy_cm_hits, 1, 12)
		_prev_enemy_cm_hits = int(salvo.get("enemy_cm_hits", 0))
		var mid_pt2: Vector3 = Vector3(1200.0, 1.0, 0.0)
		_spawn_3d_missiles(mid_pt2 + Vector3(-28.0, 0.5, -2.0), mid_pt2 + Vector3(6.0, 0.0, 0.0), "REPUBLIC_STRIKE", ecm_hits, false, 27.0, "CM_INTERCEPT")
		_spawn_3d_missiles(mid_pt2 + Vector3(28.0, 1.2, 2.0), mid_pt2 + Vector3(-6.0, 0.0, 0.0), "RAIDER_CM", ecm_hits, false, 27.0, "CM_INTERCEPT")
		_trigger_director_scene(DirectorScene.CM_INTERCEPT, 4.4, 8)
	elif salvo["enemy_impacted"] > _prev_impacts and not (_scene_hold_timer > 0.0 and 7 < _scene_priority):
		var hit_count: int = clampi(salvo["enemy_impacted"] - _prev_impacts, 1, 6)
		_prev_impacts = salvo["enemy_impacted"]
		var is_port: bool = (_mission_state.get_presented_aspect_name() == "PORT")
		var sw_up: bool = (
			(_mission_state.warspite_port_sidewall_hp > 0.0) if is_port
			else (_mission_state.warspite_starboard_sidewall_hp > 0.0)
		)
		var hit_z_sign: float = -1.0 if is_port else 1.0
		var hit_z_mag: float = 3.6 if sw_up else 1.95
		_warspite_impact_side_z = hit_z_sign * hit_z_mag
		_warspite_impact_timer = 4.8
		_sidewall_impact_pulse = 2.0
		var ws_targets: Array[Node3D] = [_warspite_node]
		_spawn_ship_hitting_missiles(
			ws_targets,
			Vector3(30.0, 2.2, hit_z_sign * 5.0),
			"RAIDER",
			hit_count,
			Vector3(5.2, 0.65, 0.45),
			"HULL_HIT",
			0.0,
			Vector3(0.0, 0.2, hit_z_sign * hit_z_mag)
		)
		_trigger_director_scene(DirectorScene.PD_ENGAGEMENT, 5.2, 7)
	elif salvo["enemy_pd_intercepted"] > _prev_pd_hits and not (_scene_hold_timer > 0.0 and 7 < _scene_priority):
		var new_pd_kills: int = maxi(1, salvo["enemy_pd_intercepted"] - _prev_pd_hits)
		_prev_pd_hits = salvo["enemy_pd_intercepted"]
		_pd_kills_queued += new_pd_kills
		_pd_active_timer = 2.6 + float(mini(_pd_kills_queued, 6)) * 1.6
		if _pd_target_missile == null or not is_instance_valid(_pd_target_missile):
			_spawn_pd_incoming_target()
		_trigger_director_scene(DirectorScene.PD_ENGAGEMENT, maxf(3.5, _pd_active_timer), 7)
	elif (
		salvo["broadside_hits"] > _prev_broadside_hits
		or salvo["broadside_misses"] > _prev_broadside_misses
	):
		# Show EVERY Warspite broadside strike on the enemy battlecruisers (never triggered by Gallant's destroyer missiles!)
		_energy_battle_active = false
		_strike_target_is_cruisers = true
		_enemy_cruiser_group.visible = true
		_enemy_pd_active_timer = 4.6
		var cl_center: Vector3 = _enemy_cruiser_group.position
		var hits_now: int = maxi(0, salvo["broadside_hits"] - _prev_broadside_hits)
		var misses_now: int = maxi(0, salvo["broadside_misses"] - _prev_broadside_misses)
		if misses_now > 0:
			_spawn_ship_hitting_missiles(
				_enemy_cl_nodes,
				Vector3(-42.0, 2.4, _vfx_rng.randf_range(-4.0, 4.0)),
				"REPUBLIC_STRIKE",
				clampi(misses_now, 1, 6),
				Vector3(4.0, 1.2, 2.0),
				"PD_KILL",
				13.5
			)
		if hits_now > 0:
			_spawn_ship_hitting_missiles(
				_enemy_cl_nodes,
				Vector3(-42.0, 1.2, _vfx_rng.randf_range(-4.0, 4.0)),
				"REPUBLIC_STRIKE",
				clampi(hits_now, 1, 6),
				Vector3(5.6, 1.0, 2.0),
				"HULL_HIT"
			)
		_trigger_director_scene(DirectorScene.STRIKE_IMPACT, 5.8)
	elif (
		not _mission_state.forward_wing_defeated
		and (salvo["offensive_hits"] > _prev_off_hits or salvo["offensive_misses"] > _prev_off_misses)
	):
		# Non-lethal strike on the 2 forward enemy destroyers — show ONLY the 2 destroyers!
		_energy_battle_active = false
		_strike_target_is_cruisers = false
		_enemy_destroyer_group.visible = true
		_enemy_pd_active_timer = 3.8
		var dd_hits: int = maxi(0, salvo["offensive_hits"] - _prev_off_hits)
		var dd_misses: int = maxi(0, salvo["offensive_misses"] - _prev_off_misses)
		if dd_misses > 0:
			_spawn_ship_hitting_missiles(
				_enemy_dd_nodes,
				Vector3(-34.0, 1.8, -2.0),
				"REPUBLIC_STRIKE",
				clampi(dd_misses, 1, 4),
				Vector3(1.5, 0.5, 0.8),
				"PD_KILL",
				10.5
			)
		if dd_hits > 0:
			_spawn_ship_hitting_missiles(
				_enemy_dd_nodes,
				Vector3(-34.0, 0.8, 2.0),
				"REPUBLIC_STRIKE",
				clampi(dd_hits, 1, 4),
				Vector3(2.0, 0.35, 0.75),
				"HULL_HIT"
			)
		_trigger_director_scene(DirectorScene.STRIKE_IMPACT, 5.0)
	elif _mission_state.energy_weapons_firing and not _cruisers_disintegrated:
		# Close-range laser/graser engagement (<= 1.5 lm): show energy beams carving into the enemy cruisers!
		_energy_battle_active = true
		_strike_target_is_cruisers = true
		_enemy_cruiser_group.visible = true
		if _current_scene != DirectorScene.STRIKE_IMPACT:
			_trigger_director_scene(DirectorScene.STRIKE_IMPACT, 4.0)
	elif salvo["broadside_total"] > _prev_broadside_total:
		var b_launched: int = clampi(salvo["broadside_total"] - _prev_broadside_total, 1, 24)
		var ws_arr: Array[Node3D] = [_warspite_node]
		_spawn_hull_bay_salvo(ws_arr, Vector3.RIGHT, "REPUBLIC_STRIKE", b_launched, true)
		_add_camera_shake(0.28)
		_trigger_director_scene(DirectorScene.STRIKE_LAUNCH, 4.5)
	elif salvo["counter_total"] > _prev_cm_total:
		var cm_launched: int = clampi(salvo["counter_total"] - _prev_cm_total, 1, 24)
		var sp_arr: Array[Node3D] = [_spitfire_node]
		_spawn_hull_bay_salvo(sp_arr, Vector3.RIGHT, "COUNTER_MISSILE", cm_launched, false)
		_add_camera_shake(0.22)
		_trigger_director_scene(DirectorScene.CM_LAUNCH, 4.5)
	elif salvo["offensive_total"] > _prev_off_total:
		var off_launched: int = clampi(salvo["offensive_total"] - _prev_off_total, 1, 24)
		var launch_is_cl: bool = _mission_state.forward_wing_defeated
		var launch_arr: Array[Node3D] = [_warspite_node if launch_is_cl else _gallant_node]
		_spawn_hull_bay_salvo(launch_arr, Vector3.RIGHT, "REPUBLIC_STRIKE", off_launched, launch_is_cl)
		_add_camera_shake(0.24)
		_trigger_director_scene(DirectorScene.STRIKE_LAUNCH, 4.5)
	elif int(salvo.get("enemy_cm_total", 0)) > _prev_enemy_cm_total:
		var ecm_launched: int = clampi(int(salvo.get("enemy_cm_total", 0)) - _prev_enemy_cm_total, 1, 12)
		_prev_enemy_cm_total = int(salvo.get("enemy_cm_total", 0))
		_enemy_cruiser_group.visible = true
		_spawn_hull_bay_salvo(_active_enemy_capital_nodes(), Vector3.LEFT, "RAIDER_CM", ecm_launched, true)
		_add_camera_shake(0.24)
		_trigger_director_scene(DirectorScene.CRUISER_LAUNCH, 4.2, 6)
	elif reported_enemy_count > _prev_enemy_total:
		# Only show enemy cruiser launch in 3D AFTER the light-delayed signal actually reaches our Holotank (no spoilers!)
		var enemy_launched: int = clampi(reported_enemy_count - _prev_enemy_total, 1, 24)
		_spawn_hull_bay_salvo(_active_enemy_capital_nodes(), Vector3.LEFT, "RAIDER", enemy_launched, true)
		_add_camera_shake(0.26)
		_trigger_director_scene(DirectorScene.CRUISER_LAUNCH, 4.5)
	elif intercept_course == "ORBIT_CALEDON" and _prev_intercept_course != "ORBIT_CALEDON":
		_trigger_director_scene(DirectorScene.ORBITAL_APPROACH, 8.0)
	elif intercept_status == "ACTIVE" and (
		_prev_intercept_status != "ACTIVE" or intercept_course != _prev_intercept_course
	):
		_trigger_director_scene(DirectorScene.ENGINE_IGNITION, 5.0)
	elif screen_status == "ACTIVE" and _prev_screen_status != "ACTIVE":
		_trigger_director_scene(DirectorScene.SCREEN_MANEUVER, 5.0)
	elif _auto_director and _scene_hold_timer <= 0.0:
		if intercept_course == "ORBIT_CALEDON" or _mission_state.get_mission_outcome_name() == "VICTORY":
			_current_scene = DirectorScene.ORBITAL_APPROACH
		elif (
			salvo["counter_in_flight"] > 0
			or salvo["offensive_in_flight"] > 0
			or salvo["broadside_in_flight"] > 0
			or int(salvo.get("enemy_cm_in_flight", 0)) > 0
			or not _mission_state.get_reported_inbound_enemy_missiles().is_empty()
		):
			_current_scene = DirectorScene.MISSILES_IN_FLIGHT
		elif screen_status == "ACTIVE" and not _mission_state.is_escort_screen_formation_established():
			_current_scene = DirectorScene.SCREEN_MANEUVER
		elif intercept_status == "ACTIVE":
			_current_scene = DirectorScene.ENGINE_IGNITION
		else:
			_current_scene = DirectorScene.TASK_FORCE_CRUISE

	_prev_screen_status = screen_status
	_prev_intercept_status = intercept_status
	_prev_intercept_course = intercept_course
	_prev_enemy_total = reported_enemy_count
	_prev_cm_total = salvo["counter_total"]
	_prev_off_total = salvo["offensive_total"]
	_prev_off_hits = salvo["offensive_hits"]
	_prev_off_misses = salvo["offensive_misses"]
	_prev_broadside_total = salvo["broadside_total"]
	_prev_broadside_hits = salvo["broadside_hits"]
	_prev_broadside_misses = salvo["broadside_misses"]
	_prev_destroyers_defeated = _mission_state.forward_wing_defeated
	_prev_cruiser_hull = _mission_state.cruiser_group_hull_hp
	_prev_boarding_state = boarding_state


func _trigger_director_scene(scene: int, hold_seconds: float, priority: int = 5) -> void:
	if not _auto_director:
		return
	if _scene_hold_timer > 0.0 and priority < _scene_priority:
		return
	_current_scene = scene
	_scene_hold_timer = hold_seconds
	_scene_priority = priority
	_pick_next_shot_variant(false)


func consume_combat_cues(cues: Array) -> int:
	var handled: int = 0
	for raw_cue in cues:
		if not (raw_cue is Dictionary):
			continue
		var cue_name: String = str(raw_cue.get("cue", ""))
		var cnt: int = clampi(int(raw_cue.get("count", 4)), 2, 10)
		if cue_name != "TASK_FORCE_CRUISE":
			_engine_last_cue = cue_name
			_engine_last_cue_unit = str(raw_cue.get("launcher_id", raw_cue.get("target_id", raw_cue.get("unit_id", ""))))
		match cue_name:
			"UNIT_SURRENDERED":
				var sur_id: String = str(raw_cue.get("unit_id", ""))
				_engine_focus_unit_id = sur_id
				if _combat_engine != null and _engine_unit_nodes.has(sur_id):
					var sur_node: Node3D = _engine_unit_nodes[sur_id]["root"]
					if is_instance_valid(sur_node):
						sur_node.visible = true
					_strike_target_is_cruisers = bool(_engine_unit_nodes[sur_id]["is_capital"])
				_trigger_director_scene(DirectorScene.STRIKE_IMPACT, 4.0, 9)
				handled += 1
			"FRIENDLY_STRIKE_LAUNCH":
				var lid: String = str(raw_cue.get("launcher_id", ""))
				_engine_focus_unit_id = lid
				_trigger_director_scene(DirectorScene.STRIKE_LAUNCH, 4.2, 7)
				var launch_ships: Array[Node3D] = []
				var is_cap_l: bool = (lid == "warspite")
				if _combat_engine != null and _engine_unit_nodes.has(lid):
					var ln: Node3D = _engine_unit_nodes[lid]["root"]
					if is_instance_valid(ln):
						launch_ships.append(ln)
						is_cap_l = bool(_engine_unit_nodes[lid]["is_capital"])
				elif lid == "warspite" and is_instance_valid(_warspite_node):
					launch_ships.append(_warspite_node)
				elif lid == "gallant" and is_instance_valid(_gallant_node):
					launch_ships.append(_gallant_node)
				elif lid == "spitfire" and is_instance_valid(_spitfire_node):
					launch_ships.append(_spitfire_node)
				elif is_instance_valid(_warspite_node):
					launch_ships.append(_warspite_node)
				if not launch_ships.is_empty():
					_spawn_hull_bay_salvo(launch_ships, Vector3(1.0, 0.04, 0.0), "REPUBLIC", cnt, is_cap_l)
				handled += 1
			"HOSTILE_STRIKE_LAUNCH":
				var hlid: String = str(raw_cue.get("launcher_id", ""))
				if _combat_engine != null:
					var hu_chk = _combat_engine.get_unit(hlid)
					if hu_chk == null or not hu_chk.is_alive():
						# Light-delayed salvo report from an already-destroyed ship: don't resurrect it on camera
						show_salvo_in_flight(false, cnt)
						handled += 1
						continue
				_engine_focus_unit_id = hlid
				_trigger_director_scene(DirectorScene.CRUISER_LAUNCH, 4.0, 6)
				var enemy_ships: Array[Node3D] = []
				var is_cap_h: bool = true
				if _combat_engine != null and _engine_unit_nodes.has(hlid):
					var hn: Node3D = _engine_unit_nodes[hlid]["root"]
					if is_instance_valid(hn):
						hn.visible = true
						enemy_ships.append(hn)
						is_cap_h = bool(_engine_unit_nodes[hlid]["is_capital"])
				else:
					enemy_ships = _active_enemy_capital_nodes()
				if not enemy_ships.is_empty():
					_spawn_hull_bay_salvo(enemy_ships, Vector3(-1.0, 0.02, 0.0), _resolve_enemy_missile_variant(hlid), cnt, is_cap_h)
				handled += 1
			"FRIENDLY_CM_LAUNCH":
				var cmlid: String = str(raw_cue.get("launcher_id", ""))
				_engine_focus_unit_id = cmlid
				_trigger_director_scene(DirectorScene.CM_LAUNCH, 3.6, 8)
				var cm_ships: Array[Node3D] = []
				if _combat_engine != null and _engine_unit_nodes.has(cmlid):
					var cn: Node3D = _engine_unit_nodes[cmlid]["root"]
					if is_instance_valid(cn):
						cm_ships.append(cn)
				elif is_instance_valid(_spitfire_node):
					cm_ships.append(_spitfire_node)
				elif is_instance_valid(_warspite_node):
					cm_ships.append(_warspite_node)
				if not cm_ships.is_empty():
					_spawn_hull_bay_salvo(cm_ships, Vector3(1.0, 0.08, 0.0), "CM", cnt, false)
				handled += 1
			"HOSTILE_CM_LAUNCH":
				var ecmlid: String = str(raw_cue.get("launcher_id", ""))
				_engine_focus_unit_id = ecmlid
				_trigger_director_scene(DirectorScene.CM_LAUNCH, 3.4, 7)
				var ecm_ships: Array[Node3D] = []
				if _combat_engine != null and _engine_unit_nodes.has(ecmlid):
					var ecn: Node3D = _engine_unit_nodes[ecmlid]["root"]
					if is_instance_valid(ecn):
						ecm_ships.append(ecn)
				else:
					ecm_ships = _active_enemy_capital_nodes()
				if not ecm_ships.is_empty():
					_spawn_hull_bay_salvo(ecm_ships, Vector3(-1.0, 0.08, 0.0), "ENEMY_CM", cnt, false)
				handled += 1
			"CM_INTERCEPT":
				_trigger_director_scene(DirectorScene.CM_INTERCEPT, 3.8, 8)
				if _fx_container != null and is_instance_valid(_fx_container):
					var mid_pt: Vector3 = Vector3(1200.0, 1.0, 0.0)
					_spawn_3d_missiles(mid_pt + Vector3(-28.0, 0.5, -2.0), mid_pt + Vector3(6.0, 0.0, 0.0), "COUNTER_MISSILE", 5, false, 27.0, "CM_INTERCEPT")
					_spawn_3d_missiles(mid_pt + Vector3(28.0, 1.2, 2.0), mid_pt + Vector3(-6.0, 0.0, 0.0), _resolve_enemy_missile_variant(), 5, false, 27.0, "CM_INTERCEPT")
				handled += 1
			"PD_KILL":
				_pd_kills_queued = maxi(_pd_kills_queued, 2)
				_pd_active_timer = maxf(_pd_active_timer, 5.5)
				if _pd_target_missile == null or not is_instance_valid(_pd_target_missile):
					_spawn_pd_incoming_target()
				_trigger_director_scene(DirectorScene.PD_ENGAGEMENT, 4.5, 9)
				handled += 1
			"STRIKE_IMPACT", "UNIT_DESTROYED":
				var is_friendly_tgt: bool = bool(raw_cue.get("target_friendly", false))
				var tid: String = str(raw_cue.get("target_id", raw_cue.get("unit_id", "")))
				if _engine_disintegrated_ids.has(tid):
					handled += 1
					continue
				_engine_focus_unit_id = tid
				if cue_name == "UNIT_DESTROYED" or bool(raw_cue.get("destroyed", false)):
					_engine_disintegrating_ids[tid] = maxf(float(_engine_disintegrating_ids.get(tid, 0.0)), 2.2)
				if is_friendly_tgt:
					_pd_kills_queued = maxi(_pd_kills_queued, 2)
					_pd_active_timer = maxf(_pd_active_timer, 5.8)
					if _pd_target_missile == null or not is_instance_valid(_pd_target_missile):
						_spawn_pd_incoming_target()
					_trigger_director_scene(DirectorScene.PD_ENGAGEMENT, 4.8, 10)
					var friendly_tgt: Node3D = null
					if _combat_engine != null and _engine_unit_nodes.has(tid):
						friendly_tgt = _engine_unit_nodes[tid]["root"]
					elif tid == "spitfire" and is_instance_valid(_spitfire_node):
						friendly_tgt = _spitfire_node
					elif tid == "gallant" and is_instance_valid(_gallant_node):
						friendly_tgt = _gallant_node
					elif tid == "spectre" and is_instance_valid(_spectre_node):
						friendly_tgt = _spectre_node
					else:
						friendly_tgt = _warspite_node
					if is_instance_valid(friendly_tgt):
						_spawn_ship_hitting_missiles([friendly_tgt], Vector3(36.0, 2.5, 4.0), _resolve_enemy_missile_variant(), 2, Vector3(3.2, 0.8, 1.2), "HULL_HIT")
						if cue_name == "UNIT_DESTROYED":
							_pending_events.append({
								"delay": 1.15,
								"kind": "REACTOR_BREACH",
								"pos": friendly_tgt.global_position if friendly_tgt.is_inside_tree() else friendly_tgt.position,
								"scale": 0.85,
								"hide_node": friendly_tgt,
								"unit_id": tid,
								"is_raider": false
							})
				else:
					var target_node: Node3D = null
					var is_dd_tgt: bool = tid.contains("_dd") or tid.contains("picket")
					if _combat_engine != null and _engine_unit_nodes.has(tid):
						target_node = _engine_unit_nodes[tid]["root"]
						is_dd_tgt = not bool(_engine_unit_nodes[tid]["is_capital"])
						if is_instance_valid(target_node):
							target_node.visible = true
					else:
						target_node = _isolate_single_enemy_ship(tid)
					_strike_target_is_cruisers = not is_dd_tgt
					_enemy_pd_active_timer = 4.6
					_trigger_director_scene(DirectorScene.STRIKE_IMPACT, 4.8, 10)
					if target_node != null and is_instance_valid(target_node):
						var extents: Vector3 = Vector3(2.8, 0.7, 1.0) if is_dd_tgt else Vector3(5.2, 1.2, 1.8)
						var det_style: String = "REACTOR_BREACH" if cue_name == "UNIT_DESTROYED" else "HULL_HIT"
						_spawn_ship_hitting_missiles([target_node], Vector3(-34.0, 2.5, 4.5), "REPUBLIC", 3, extents, det_style)
						if cue_name == "UNIT_DESTROYED":
							_pending_events.append({
								"delay": 1.15,
								"kind": "REACTOR_BREACH",
								"pos": target_node.global_position if target_node.is_inside_tree() else target_node.position,
								"scale": 0.85 if is_dd_tgt else 1.25,
								"hide_node": target_node,
								"unit_id": tid,
								"is_raider": true
							})
					else:
						_spawn_realistic_explosion(Vector3(2600.0, 0.0, 0.0), "HULL_HIT", 1.1)
				handled += 1
			"QSHIP_UNMASKED":
				var qid: String = str(raw_cue.get("target_id", "qship"))
				_engine_focus_unit_id = qid
				if _combat_engine != null and _engine_unit_nodes.has(qid):
					ShipMeshBuilder.set_qship_containers_open(_engine_unit_nodes[qid]["raw_dict"], true)
				elif not _qship_dict.is_empty():
					ShipMeshBuilder.set_qship_containers_open(_qship_dict, true)
				_trigger_director_scene(DirectorScene.CRUISER_LAUNCH, 4.2, 9)
				handled += 1
			"TASK_FORCE_CRUISE":
				_engine_focus_unit_id = ""
				_scene_priority = 0
				_scene_hold_timer = 0.0
				_current_scene = DirectorScene.TASK_FORCE_CRUISE
				_pick_next_shot_variant(true)
				handled += 1
			"MARINE_BOARDING":
				var b_tid: String = str(raw_cue.get("target_id", ""))
				if not b_tid.is_empty():
					_engine_focus_unit_id = b_tid
					if _combat_engine != null and _engine_unit_nodes.has(b_tid):
						var bn: Node3D = _engine_unit_nodes[b_tid]["root"]
						if is_instance_valid(bn):
							bn.visible = true
				_marine_cam_timer = 0.0
				_marine_dock_sparks_fired = false
				_trigger_director_scene(DirectorScene.MARINE_BOARDING, 6.5, 10)
				handled += 1
			"ORBITAL_APPROACH":
				_engine_focus_unit_id = ""
				_trigger_director_scene(DirectorScene.ORBITAL_APPROACH, 999.0, 12)
				handled += 1
	return handled


func sync_friendly_visibility(alive_map: Dictionary) -> void:
	if is_instance_valid(_spectre_node):
		_spectre_node.visible = bool(alive_map.get("spectre", false))
	if is_instance_valid(_spitfire_node) and alive_map.has("spitfire"):
		_spitfire_node.visible = bool(alive_map["spitfire"])
	if is_instance_valid(_gallant_node) and alive_map.has("gallant"):
		_gallant_node.visible = bool(alive_map["gallant"])
	if is_instance_valid(_warspite_node) and alive_map.has("warspite"):
		_warspite_node.visible = bool(alive_map["warspite"])


func show_salvo_in_flight(is_friendly: bool, count: int) -> void:
	if _scene_hold_timer > 0.0 or _current_scene == DirectorScene.MISSILES_IN_FLIGHT:
		return
	_tracking_salvo_side = "FRIENDLY_STRIKE" if is_friendly else "ENEMY"
	_tracking_salvo_count = clampi(count, 2, 12)
	_tracking_salvo_timer = 5.0
	var mid_x: float = 1200.0
	if is_friendly:
		_tracked_lead_missile = _spawn_3d_missiles(Vector3(mid_x - 36.0, 0.0, 0.0), Vector3(mid_x + 80.0, 0.0, 0.0), "REPUBLIC_STRIKE", _tracking_salvo_count, true)
	else:
		_tracked_lead_missile = _spawn_3d_missiles(Vector3(mid_x + 36.0, 0.0, 0.0), Vector3(mid_x - 80.0, 0.0, 0.0), _resolve_enemy_missile_variant(), _tracking_salvo_count, true)
	_trigger_director_scene(DirectorScene.MISSILES_IN_FLIGHT, 4.8, 4)


func _isolate_single_enemy_ship(unit_id: String) -> Node3D:
	var chosen: Node3D = null
	var is_dd: bool = unit_id.contains("_dd") or unit_id.contains("picket")
	if is_dd and not _enemy_dd_nodes.is_empty():
		var dd_idx: int = 1 if (unit_id.ends_with("_2") and _enemy_dd_nodes.size() >= 2) else 0
		for i in range(_enemy_dd_nodes.size()):
			if is_instance_valid(_enemy_dd_nodes[i]):
				_enemy_dd_nodes[i].visible = (i == dd_idx)
		chosen = _enemy_dd_nodes[dd_idx]
		if _enemy_destroyer_group != null:
			_enemy_destroyer_group.visible = true
	elif unit_id == "qship" and is_instance_valid(_qship_node):
		_qship_node.visible = true
		for c in _enemy_cl_nodes:
			if is_instance_valid(c):
				c.visible = false
		if _anvil_station_node != null:
			_anvil_station_node.visible = false
		chosen = _qship_node
		if _enemy_cruiser_group != null:
			_enemy_cruiser_group.visible = true
	elif unit_id == "anvil_station" and is_instance_valid(_anvil_station_node):
		_anvil_station_node.visible = true
		for c in _enemy_cl_nodes:
			if is_instance_valid(c):
				c.visible = false
		chosen = _anvil_station_node
		if _enemy_cruiser_group != null:
			_enemy_cruiser_group.visible = true
	elif not _enemy_cl_nodes.is_empty():
		var cl_idx: int = 1 if (unit_id == "black_spire" and _enemy_cl_nodes.size() >= 2) else 0
		for i in range(_enemy_cl_nodes.size()):
			if is_instance_valid(_enemy_cl_nodes[i]):
				_enemy_cl_nodes[i].visible = (i == cl_idx)
		if is_instance_valid(_qship_node):
			_qship_node.visible = false
		chosen = _enemy_cl_nodes[cl_idx]
		if _enemy_cruiser_group != null:
			_enemy_cruiser_group.visible = true
	return chosen


func _update_3d_ships(delta: float) -> void:
	var pic: Dictionary = _mission_state.get_tactical_picture()
	var screen_active: bool = _mission_state.get_screen_order_status() == "ACTIVE"
	var screen_established: bool = _mission_state.is_escort_screen_formation_established()

	var spitfire_target: Vector3 = (
		Vector3(11.5, 1.2, -9.5) if screen_established
		else (Vector3(5.0, 1.0, -9.5) if screen_active else Vector3(-6.5, 1.2, -9.2))
	)
	var gallant_target: Vector3 = (
		Vector3(11.5, -1.2, 9.5) if screen_established
		else (Vector3(5.0, -1.0, 9.5) if screen_active else Vector3(-6.5, -1.2, 9.2))
	)
	_spitfire_node.position = _spitfire_node.position.lerp(spitfire_target, minf(1.0, delta * 1.8))
	_gallant_node.position = _gallant_node.position.lerp(gallant_target, minf(1.0, delta * 1.8))

	var in_parking_orbit: bool = (
		_mission_state.get_mission_outcome_name() == "VICTORY"
		or (
			_mission_state.get_intercept_course_name() == "ORBIT_CALEDON"
			and _mission_state.get_caledon_orbit_eta_seconds() <= 1.0
		)
	)
	var burning: bool = (
		not in_parking_orbit
		and (pic.get("flagship_accel_mps2", 0.0) > 10.0 or _showcase_burn_timer > 0.0)
	)
	var warspite_burn: float = 0.0 if in_parking_orbit else (2.2 if burning else 0.55)
	var warspite_len: float = 1.65 + 0.15 * sin(_fx_pulse_time * 22.0) if burning else 0.45
	_warspite_exhaust_mat.set_shader_parameter("burn_intensity", warspite_burn)
	for p in _warspite_plumes:
		p.visible = not in_parking_orbit
		p.scale = Vector3(warspite_len, 1.15 if burning else 0.75, 1.15 if burning else 0.75)

	var escort_burn: bool = (
		not in_parking_orbit
		and (burning or (screen_active and not screen_established))
	)
	var e_intensity: float = 0.0 if in_parking_orbit else (1.9 if escort_burn else 0.50)
	var e_len: float = 1.50 + 0.15 * sin(_fx_pulse_time * 24.0) if escort_burn else 0.42
	_spitfire_exhaust_mat.set_shader_parameter("burn_intensity", e_intensity)
	_gallant_exhaust_mat.set_shader_parameter("burn_intensity", e_intensity)
	for p in _spitfire_plumes:
		p.visible = not in_parking_orbit
		p.scale = Vector3(e_len, 1.0, 1.0)
	for p in _gallant_plumes:
		p.visible = not in_parking_orbit
		p.scale = Vector3(e_len, 1.0, 1.0)
	for p in _spectre_plumes:
		p.visible = not in_parking_orbit
		p.scale = Vector3(e_len, 1.0, 1.0)
	# Live Q-Ship front container door state (CLOSED while disguised -> OPEN once unmasked!)
	if _is_ghost_trail and not _qship_dict.is_empty() and _mission_state != null:
		var want_open: bool = bool(_mission_state.get("gamma_unmasked"))
		if bool(_qship_dict.get("qship_doors_open", false)) != want_open:
			ShipMeshBuilder.set_qship_containers_open(_qship_dict, want_open)

	# Gravity sidewalls are invisible in vacuum and only shimmer briefly when absorbing an impact!
	var aspect: String = _mission_state.get_presented_aspect_name()
	var show_shield_flare: bool = _sidewall_impact_pulse > 0.05
	_port_sidewall_mesh.visible = (show_shield_flare and aspect == "PORT" and _mission_state.warspite_port_sidewall_hp > 0.0)
	_stbd_sidewall_mesh.visible = (show_shield_flare and aspect == "STARBOARD" and _mission_state.warspite_starboard_sidewall_hp > 0.0)
	for sw in [_port_sidewall_mesh, _stbd_sidewall_mesh]:
		if sw.mesh != null and sw.mesh.material is ShaderMaterial:
			sw.mesh.material.set_shader_parameter("impact_pulse", _sidewall_impact_pulse)

	# Only reveal enemy optical-drone sectors when the camera is actively focused on them!
	var viewing_dd_sector: bool = (_current_scene == DirectorScene.STRIKE_IMPACT and not _strike_target_is_cruisers)
	var viewing_cl_sector: bool = (
		_current_scene == DirectorScene.CRUISER_LAUNCH
		or _current_scene == DirectorScene.MARINE_BOARDING
		or (_current_scene == DirectorScene.STRIKE_IMPACT and _strike_target_is_cruisers)
	)
	_enemy_destroyer_group.visible = viewing_dd_sector and (not _destroyers_disintegrated or not _pending_events.is_empty())
	_enemy_cruiser_group.visible = viewing_cl_sector and _mission_state.get_cruiser_group_state_name() != "HYPERED_OUT" and (not _cruisers_disintegrated or not _pending_events.is_empty())

	if _enemy_cruiser_group.visible:
		for entry in _enemy_cl_plumes:
			var p_node: Node3D = entry["node"]
			if is_instance_valid(p_node):
				var wave: float = 0.14 * sin(_fx_pulse_time * entry["freq"] + entry["phase"])
				var len_x: float = entry["base_len"] + wave
				p_node.scale = Vector3(len_x, 0.96 + wave * 0.25, 0.96 + wave * 0.25)

	if is_instance_valid(_marine_shuttle_node):
		var b_state: String = _mission_state.get_boarding_status_name()
		var show_shuttle: bool = (
			_current_scene == DirectorScene.MARINE_BOARDING
			or b_state in ["SHUTTLE_LAUNCHED", "DOCKING", "SECURING_SHIP", "COMPLETED"]
		)
		_marine_shuttle_node.visible = show_shuttle
		if is_instance_valid(_marine_dock_light):
			_marine_dock_light.visible = show_shuttle
		if show_shuttle:
			_marine_cam_timer += delta
			# 3-stage curved side-airlock docking onto the surrendered target's port flank
			var start_pt: Vector3 = Vector3(-22.0, 7.0, -24.0) if _is_ghost_trail else Vector3(-28.0, 9.0, -34.0)
			var stage_pt: Vector3 = Vector3(-1.5, 1.4, -10.5) if _is_ghost_trail else Vector3(-3.5, 2.6, -21.5)
			var dock_pt: Vector3 = Vector3(1.4, 0.2, -3.2) if _is_ghost_trail else Vector3(-0.8, 2.1, -14.6)
			var airlock_hull: Vector3 = Vector3(1.4, 0.2, -1.8) if _is_ghost_trail else Vector3(-0.8, 2.1, -12.6)
			var prog: float = _mission_state.get_boarding_progress()
			var approach_t: float = clampf(prog / 0.62, 0.0, 1.0)
			if _current_scene == DirectorScene.MARINE_BOARDING and prog <= 0.0:
				# Demo loop when manually previewing via DIRECTOR cycle
				approach_t = fmod(_marine_cam_timer * 0.085, 1.0)
			var target_shuttle_pos: Vector3
			if approach_t < 0.55:
				var u: float = approach_t / 0.55
				var su: float = u * u * (3.0 - 2.0 * u)
				target_shuttle_pos = start_pt.lerp(stage_pt, su)
			else:
				var v: float = (approach_t - 0.55) / 0.45
				var sv: float = v * v * (3.0 - 2.0 * v)
				target_shuttle_pos = stage_pt.lerp(dock_pt, sv)
			_marine_shuttle_node.position = _marine_shuttle_node.position.lerp(target_shuttle_pos, minf(1.0, delta * 3.5))
			# Aim Valkyrie nose along approach curve, then smoothly pivot nose-in (+Z) flush into the side airlock!
			var aim_local: Vector3 = stage_pt if approach_t < 0.45 else airlock_hull
			var aim_world: Vector3 = _enemy_cruiser_group.position + aim_local
			if _marine_shuttle_node.global_position.distance_to(aim_world) > 0.35:
				_marine_shuttle_node.look_at_from_position(
					_marine_shuttle_node.global_position,
					aim_world,
					Vector3.UP
				)
				_marine_shuttle_node.rotate_object_local(Vector3.UP, PI * 0.5)
			var docked: bool = approach_t >= 0.96
			if docked and not _marine_dock_sparks_fired:
				_marine_dock_sparks_fired = true
				_spawn_pd_hit_sparks(_enemy_cruiser_group.position + (Vector3(1.4, 0.2, -2.3) if _is_ghost_trail else Vector3(-0.8, 2.1, -13.4)))
				_add_camera_shake(0.24, _enemy_cruiser_group.position, true)
			elif not docked:
				_marine_dock_sparks_fired = false
			if _marine_shuttle_exhaust_mat != null:
				var burn: float = 0.06 if docked else (0.55 if approach_t > 0.55 else 1.75)
				_marine_shuttle_exhaust_mat.set_shader_parameter("burn_intensity", burn)
			for sp in _marine_shuttle_plumes:
				sp.visible = not docked
				var pl_len: float = 0.45 if approach_t > 0.55 else 1.15
				sp.scale = Vector3(pl_len, 0.85, 0.85)
			if is_instance_valid(_marine_dock_light):
				var pulse: float = 0.5 + 0.5 * sin(_fx_pulse_time * (8.0 if docked else 4.0))
				_marine_dock_light.light_color = Color(0.25, 0.96, 0.85) if docked else Color(1.0, 0.68, 0.22)
				_marine_dock_light.light_energy = 2.5 + 5.5 * pulse

	if is_instance_valid(_caledon_planet_node):
		var show_planet: bool = (
			not _is_ghost_trail
			and not _is_operation_starfall
			and (
				_current_scene == DirectorScene.ORBITAL_APPROACH
				or _mission_state.get_intercept_course_name() == "ORBIT_CALEDON"
			)
		)
		_caledon_planet_node.visible = show_planet
		if show_planet:
			_caledon_surface_mesh.rotate_y(delta * 0.008)
			_caledon_cloud_mesh.rotate_y(delta * 0.013)
	if is_instance_valid(_escorted_qship_node):
		var show_prize_escort: bool = (
			_is_ghost_trail
			and _mission_state != null
			and bool(_mission_state.get("gamma_boarded"))
			and _current_scene == DirectorScene.ORBITAL_APPROACH
		)
		_escorted_qship_node.visible = show_prize_escort


func _resolve_enemy_missile_variant(launcher_id: String = "") -> String:
	if _combat_engine != null:
		if not launcher_id.is_empty():
			var lu = _combat_engine.get_unit(launcher_id)
			if lu != null and lu.strike_missile_data != null:
				return ShipMeshBuilder.missile_id_to_3d_variant(str(lu.strike_missile_data.missile_id))
		for sv in _combat_engine.salvos:
			if not sv.is_friendly and sv.kind == 0 and sv.get_active_missiles().size() > 0 and sv.missile_data != null:
				return ShipMeshBuilder.missile_id_to_3d_variant(str(sv.missile_data.missile_id))
		for uid in _combat_engine.units:
			var u = _combat_engine.units[uid]
			if u != null and u.iff == 3 and str(u.hull_class) == "LAC":
				return "TDF_FRONTIER"
	return "RAIDER"


func _spawn_pd_incoming_target() -> void:
	if _pd_kills_queued <= 0:
		return
	_pd_kills_queued -= 1
	# Spawns a close-up incoming 3D Raider missile that friendly PD railguns actively track & shred mid-air
	var start_pos: Vector3 = Vector3(
		34.0,
		_vfx_rng.randf_range(-1.2, 2.6),
		_vfx_rng.randf_range(-4.5, 4.5)
	)
	var aim_pos: Vector3 = Vector3(11.0, _vfx_rng.randf_range(-0.6, 1.0), _vfx_rng.randf_range(-2.0, 2.0))
	var dir: Vector3 = (aim_pos - start_pos).normalized()
	var missile: Node3D = ShipMeshBuilder.build_3d_missile(_resolve_enemy_missile_variant())
	missile.position = start_pos
	_fx_container.add_child(missile)
	missile.look_at_from_position(start_pos, start_pos + dir * 10.0, Vector3.UP)
	missile.rotate_object_local(Vector3.UP, PI * 0.5)
	var vel: Vector3 = dir * 15.5
	_pd_target_missile = missile
	_pd_target_vel = vel
	_pd_target_kill_timer = _vfx_rng.randf_range(0.95, 1.30)
	_pick_next_shot_variant(false)
	_active_fx.append({
		"node": missile,
		"kind": "MISSILE",
		"pd_target": true,
		"vel": vel,
		"spin": 2.4,
		"age": 0.0,
		"lifetime": 4.0
	})


func _shatter_missile_in_flight(missile: Node3D, base_vel: Vector3) -> void:
	if missile == null or not is_instance_valid(missile):
		return
	var kill_pos: Vector3 = missile.global_position
	_pd_last_kill_pos = kill_pos
	# Shatter the actual 3D GLB missile into jagged spinning casing fragments preserving forward momentum!
	var frags: Array[Dictionary] = ShipMeshBuilder.build_shattered_glb_wreckage(missile, 7, _vfx_rng)
	for frag in frags:
		var pivot: Node3D = frag["node"]
		_fx_container.add_child(pivot)
		_active_fx.append({
			"node": pivot,
			"kind": "WRECKAGE",
			"vel": base_vel * 0.55 + frag["vel"] * 1.4,
			"rot_vel": frag["rot_vel"] * 4.5,
			"age": 0.0,
			"lifetime": 5.5
		})
	# Crisp kinetic warhead kill burst + shockwave ring
	_spawn_realistic_explosion(kill_pos, "PD_KILL", 0.92)
	# Remove the intact missile from active fx & scene tree
	for fx in _active_fx:
		if fx["node"] == missile:
			fx["age"] = fx["lifetime"]
	missile.visible = false
	_pd_target_missile = null
	_pd_next_spawn_delay = 0.72


func _spawn_pd_hit_sparks(pos: Vector3) -> void:
	# Tiny white-hot ricochet sparks flashing right off the missile casing as PDC rounds stitch into it
	for _i in range(4):
		var spark: MeshInstance3D = MeshInstance3D.new()
		var sb: BoxMesh = BoxMesh.new()
		sb.size = Vector3(_vfx_rng.randf_range(0.18, 0.42), 0.014, 0.014)
		var smat: StandardMaterial3D = StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(1.0, 0.94, 0.75, 0.95)
		smat.emission_enabled = true
		smat.emission = Color(1.0, 0.72, 0.25)
		smat.emission_energy_multiplier = 4.0
		sb.material = smat
		spark.mesh = sb
		spark.position = pos
		var dir: Vector3 = Vector3(
			_vfx_rng.randf_range(-1.0, 1.0),
			_vfx_rng.randf_range(-1.0, 1.0),
			_vfx_rng.randf_range(-1.0, 1.0)
		).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector3.UP
		_fx_container.add_child(spark)
		spark.look_at_from_position(pos, pos + dir * 3.0, Vector3.UP)
		spark.rotate_object_local(Vector3.UP, PI * 0.5)
		_active_fx.append({
			"node": spark,
			"kind": "SPARK",
			"mat": smat,
			"vel": dir * _vfx_rng.randf_range(9.0, 22.0),
			"age": 0.0,
			"lifetime": _vfx_rng.randf_range(0.18, 0.36)
		})


func _update_pd_railguns(delta: float) -> void:
	_pd_fire_cooldown = maxf(0.0, _pd_fire_cooldown - delta)

	# ALWAYS monitor an active PD target missile so it can NEVER fly past the PD zone into Warspite!
	if _pd_target_missile != null and is_instance_valid(_pd_target_missile):
		_pd_target_kill_timer -= delta
		if _pd_target_kill_timer < 0.55 and _vfx_rng.randf() < delta * 14.0:
			_spawn_pd_hit_sparks(_pd_target_missile.global_position)
		if _pd_target_kill_timer <= 0.0 or _pd_target_missile.position.x <= 12.0:
			_shatter_missile_in_flight(_pd_target_missile, _pd_target_vel)
	elif _pd_kills_queued > 0:
		_pd_next_spawn_delay -= delta
		if _pd_next_spawn_delay <= 0.0:
			_spawn_pd_incoming_target()

	var has_live_pd_target: bool = (_pd_target_missile != null and is_instance_valid(_pd_target_missile))
	var friendly_firing: bool = has_live_pd_target
	var enemy_ships_alive: bool = _has_visible_nodes(_enemy_cl_nodes if _strike_target_is_cruisers else _enemy_dd_nodes)
	var enemy_firing: bool = _enemy_pd_active_timer > 0.0 and enemy_ships_alive

	# Fire close-range laser/graser beams onto the enemy battlecruisers (and enemy return fire!) within 1.5 lm
	_laser_fire_cooldown = maxf(0.0, _laser_fire_cooldown - delta)
	var lasers_live: bool = (_mission_state != null and _mission_state.energy_weapons_firing) or _showcase_energy_timer > 0.0
	if lasers_live and not _cruisers_disintegrated and _has_visible_nodes(_enemy_cl_nodes):
		if _laser_fire_cooldown <= 0.0:
			_laser_fire_cooldown = _vfx_rng.randf_range(0.28, 0.52)
			var target_cl: Node3D = _enemy_cl_nodes[_vfx_rng.randi_range(0, _enemy_cl_nodes.size() - 1)]
			var hit_pt: Vector3 = target_cl.global_position + Vector3(
				_vfx_rng.randf_range(-5.5, 5.5),
				_vfx_rng.randf_range(-1.2, 1.6),
				_vfx_rng.randf_range(-2.6, 2.6)
			)
			var origin_pt: Vector3 = hit_pt + Vector3(-48.0, _vfx_rng.randf_range(-4.0, 6.0), _vfx_rng.randf_range(-12.0, 12.0))
			_spawn_laser_beam(origin_pt, hit_pt, Color(0.35, 0.88, 1.0), true)
			# Hostile battlecruisers return crimson-orange energy broadsides!
			if (_mission_state != null and _mission_state.enemy_energy_weapons_firing) or _showcase_energy_timer > 0.0:
				var firing_cl: Node3D = _enemy_cl_nodes[_vfx_rng.randi_range(0, _enemy_cl_nodes.size() - 1)]
				var e_origin: Vector3 = firing_cl.global_position + Vector3(
					_vfx_rng.randf_range(-4.0, 4.0),
					_vfx_rng.randf_range(-0.6, 1.2),
					_vfx_rng.randf_range(-2.4, 2.4)
				)
				var e_target: Vector3 = e_origin + Vector3(-52.0, _vfx_rng.randf_range(-5.0, 5.0), _vfx_rng.randf_range(-10.0, 10.0))
				_spawn_laser_beam(e_origin, e_target, Color(1.0, 0.30, 0.14), false)
	elif not lasers_live and not _cruisers_disintegrated:
		_energy_battle_active = false

	# Spring PD railgun barrel recoil smoothly back to rest on all turrets
	_recover_turret_recoil(_friendly_pd_turrets, delta)
	_recover_turret_recoil(_enemy_dd_pd_turrets, delta)
	_recover_turret_recoil(_enemy_cl_pd_turrets, delta)

	if _pd_fire_cooldown <= 0.0 and (friendly_firing or enemy_firing):
		_pd_fire_cooldown = 0.024
		if friendly_firing:
			var aim_pt: Vector3 = (
				_pd_target_missile.global_position
				if (_pd_target_missile != null and is_instance_valid(_pd_target_missile))
				else _pd_last_kill_pos
			)
			_fire_turret_burst(_friendly_pd_turrets, aim_pt, Color(0.76, 0.98, 1.0), 0.55)
		if enemy_firing:
			var enemy_turrets: Array[Node3D] = []
			var origin_center: Vector3 = Vector3.ZERO
			if _combat_engine != null and _engine_unit_nodes.has(_engine_focus_unit_id):
				var f_rec: Dictionary = _engine_unit_nodes[_engine_focus_unit_id]
				var f_root: Node3D = f_rec.get("root", null) as Node3D
				if f_root != null and is_instance_valid(f_root):
					origin_center = f_root.global_position
				for pt in f_rec.get("pd_turrets", []):
					if pt is Node3D and is_instance_valid(pt):
						enemy_turrets.append(pt)
			else:
				enemy_turrets = _enemy_cl_pd_turrets if _strike_target_is_cruisers else _enemy_dd_pd_turrets
				origin_center = _enemy_cruiser_group.position if _strike_target_is_cruisers else _enemy_destroyer_group.position
			var live_inbound: Vector3 = _find_nearest_active_missile_to(origin_center, origin_center + Vector3(-28.0, 2.0, 3.0))
			_fire_turret_burst(enemy_turrets, live_inbound, Color(1.0, 0.62, 0.34), 1.4)
	elif not friendly_firing:
		for t in _friendly_pd_turrets:
			if not is_instance_valid(t):
				continue
			var f: Node = t.find_child("MuzzleFlash", true, false)
			if f != null:
				f.visible = false
	if not enemy_firing:
		for t in _enemy_dd_pd_turrets:
			if not is_instance_valid(t):
				continue
			var f: Node = t.find_child("MuzzleFlash", true, false)
			if f != null:
				f.visible = false
		for t in _enemy_cl_pd_turrets:
			if not is_instance_valid(t):
				continue
			var f: Node = t.find_child("MuzzleFlash", true, false)
			if f != null:
				f.visible = false


func _recover_turret_recoil(turrets: Array[Node3D], delta: float) -> void:
	for t in turrets:
		if not is_instance_valid(t):
			continue
		var pitch_node: Node3D = t.get_node_or_null("PitchPivot") as Node3D
		if pitch_node != null:
			var rest_x: float = float(pitch_node.get_meta("rest_x", pitch_node.position.x))
			if not pitch_node.has_meta("rest_x"):
				pitch_node.set_meta("rest_x", rest_x)
			pitch_node.position.x = lerpf(pitch_node.position.x, rest_x, minf(1.0, delta * 18.0))


func _find_nearest_active_missile_to(ref_pos: Vector3, fallback: Vector3) -> Vector3:
	var best_pos: Vector3 = fallback
	var best_dist: float = 95.0
	for fx in _active_fx:
		if fx.get("kind", "") != "MISSILE":
			continue
		var m_node: Node3D = fx.get("node", null)
		if m_node == null or not is_instance_valid(m_node):
			continue
		var d: float = m_node.global_position.distance_to(ref_pos)
		if d < best_dist:
			best_dist = d
			best_pos = m_node.global_position
	return best_pos


func _fire_turret_burst(
	turrets: Array[Node3D],
	aim_zone: Vector3,
	tracer_color: Color,
	spread_radius: float = 1.6
) -> void:
	for turret in turrets:
		if not is_instance_valid(turret) or not turret.is_visible_in_tree():
			continue
		var jitter: Vector3 = Vector3(
			_vfx_rng.randf_range(-spread_radius, spread_radius),
			_vfx_rng.randf_range(-spread_radius * 0.75, spread_radius * 0.75),
			_vfx_rng.randf_range(-spread_radius, spread_radius)
		)
		var target_pt: Vector3 = aim_zone + jitter
		var turret_pos: Vector3 = turret.global_position
		var to_target: Vector3 = target_pt - turret_pos
		var pitch_node: Node3D = turret.get_node_or_null("PitchPivot") as Node3D
		if to_target.length_squared() > 0.01:
			# Transform world aim vector into turret-parent local space so 180°-rotated Raider ships aim accurately!
			var parent_3d: Node3D = turret.get_parent() as Node3D
			var local_dir: Vector3 = (
				(parent_3d.global_transform.basis.inverse() * to_target).normalized()
				if parent_3d != null
				else to_target.normalized()
			)
			var target_yaw: float = atan2(-local_dir.z, local_dir.x)
			turret.rotation.y = lerp_angle(turret.rotation.y, target_yaw, 0.42)
			if pitch_node != null:
				var horiz: float = maxf(0.01, sqrt(local_dir.x * local_dir.x + local_dir.z * local_dir.z))
				var target_pitch: float = clampf(atan2(local_dir.y, horiz), -0.06, 0.14)
				pitch_node.rotation.z = lerpf(pitch_node.rotation.z, target_pitch, 0.42)

		var muzzle: Node3D = turret.find_child("MuzzlePoint", true, false) as Node3D
		var flash: Node = turret.find_child("MuzzleFlash", true, false)
		var fire_now: bool = _vfx_rng.randf() < 0.72
		if flash != null:
			flash.visible = fire_now
		if fire_now:
			var muzzle_pos: Vector3 = muzzle.global_position if muzzle != null else (turret_pos + Vector3(0.0, 0.08, 0.0))
			if pitch_node != null:
				var rest_x: float = float(pitch_node.get_meta("rest_x", pitch_node.position.x))
				if not pitch_node.has_meta("rest_x"):
					pitch_node.set_meta("rest_x", rest_x)
				pitch_node.position.x = rest_x - 0.075
			_spawn_railgun_tracer(muzzle_pos, target_pt, tracer_color)


func _spawn_railgun_tracer(origin: Vector3, target: Vector3, color: Color) -> void:
	# Ultra-fine micro-filament hypervelocity PDC/railgun tracer (razor-thin, crisp, no chunky bloom)
	var slug: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(_vfx_rng.randf_range(0.55, 0.82), 0.009, 0.009)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var bright: bool = _vfx_rng.randf() < 0.35
	mat.albedo_color = Color(color.r, color.g, color.b, 0.92 if bright else 0.58)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.8 if bright else 1.7
	box.material = mat
	slug.mesh = box
	slug.position = origin
	var dir: Vector3 = (target - origin).normalized()
	if dir.length_squared() > 0.01:
		slug.look_at_from_position(origin, target, Vector3.UP)
		slug.rotate_object_local(Vector3.UP, PI * 0.5)
	_fx_container.add_child(slug)
	_active_fx.append({
		"node": slug,
		"kind": "TRACER",
		"vel": dir * 265.0,
		"age": 0.0,
		"lifetime": 0.18
	})


func _has_visible_nodes(nodes: Array[Node3D]) -> bool:
	for n in nodes:
		if is_instance_valid(n) and n.visible:
			return true
	return false


func _spawn_laser_beam(
	origin: Vector3,
	target: Vector3,
	beam_color: Color = Color(0.35, 0.88, 1.0),
	spawn_impact_fx: bool = true
) -> void:
	# High-energy close-range graser/laser beam slashing across space
	var diff: Vector3 = target - origin
	var dist: float = diff.length()
	if dist < 0.1:
		return
	var beam: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.09
	cyl.bottom_radius = 0.09
	cyl.height = dist
	cyl.radial_segments = 8
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(
		minf(1.0, beam_color.r + 0.35),
		minf(1.0, beam_color.g + 0.35),
		minf(1.0, beam_color.b + 0.35),
		0.95
	)
	mat.emission_enabled = true
	mat.emission = beam_color
	mat.emission_energy_multiplier = 6.5
	cyl.material = mat
	beam.mesh = cyl
	var mid: Vector3 = (origin + target) * 0.5
	beam.position = mid
	_fx_container.add_child(beam)
	beam.look_at_from_position(mid, target, Vector3.UP)
	beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	_active_fx.append({
		"node": beam,
		"kind": "LASER_BEAM",
		"mat": mat,
		"age": 0.0,
		"lifetime": 0.24
	})
	if spawn_impact_fx:
		_spawn_pd_hit_sparks(target)
		_add_camera_shake(0.14, target, true)
		if _vfx_rng.randf() < 0.45:
			_spawn_realistic_explosion(target, "PD_KILL", 0.72)


func _spawn_hull_bay_salvo(
	launch_ships: Array[Node3D],
	target_dir: Vector3,
	variant: String,
	count: int,
	is_cruiser: bool
) -> void:
	# Ripples realistically-scaled missiles directly out of each ship's outer-hull broadside / VLS tubes!
	var alive_ships: Array[Node3D] = []
	for s in launch_ships:
		if is_instance_valid(s) and s.visible:
			alive_ships.append(s)
	if alive_ships.is_empty():
		return
	var bays: Array[Vector3] = []
	if is_cruiser:
		bays = [
			Vector3(3.6, 0.38, -1.65),
			Vector3(3.6, 0.38, 1.65),
			Vector3(1.4, 0.44, -2.05),
			Vector3(1.4, 0.44, 2.05),
			Vector3(-0.8, 0.48, -2.15),
			Vector3(-0.8, 0.48, 2.15),
			Vector3(-2.6, 0.46, -2.00),
			Vector3(-2.6, 0.46, 2.00)
		]
	else:
		bays = [
			Vector3(1.25, 0.12, -0.52),
			Vector3(1.25, 0.12, 0.52),
			Vector3(0.35, 0.20, -0.62),
			Vector3(0.35, 0.20, 0.62),
			Vector3(-0.55, 0.24, -0.68),
			Vector3(-0.55, 0.24, 0.68)
		]
	var dir_n: Vector3 = target_dir.normalized()
	if dir_n.length_squared() < 0.01:
		dir_n = Vector3.RIGHT
	var flash_col: Color = (
		Color(1.0, 0.56, 0.18) if variant == "TDF_FRONTIER"
		else (
			Color(1.0, 0.24, 0.22) if (variant == "RAIDER" or variant == "ASHARI_VIPER" or variant == "VAELOR_SCYTHE")
			else (Color(1.0, 0.78, 0.25) if variant == "COUNTER_MISSILE" else Color(0.40, 0.88, 1.0))
		)
	)
	for i in range(count):
		var ship: Node3D = alive_ships[i % alive_ships.size()]
		var local_bay: Vector3 = bays[(i / alive_ships.size()) % bays.size()]
		var ripple_delay: float = float(i) * 0.11
		var eject_local: Vector3 = Vector3(0.25, 0.55, signf(local_bay.z) * 1.15).normalized()
		if ripple_delay <= 0.001:
			_emit_single_bay_missile(ship, local_bay, eject_local, dir_n, variant, flash_col, i == 0)
		else:
			_pending_events.append({
				"delay": ripple_delay,
				"kind": "LAUNCH_BAY_MISSILE",
				"ship": ship,
				"local_bay": local_bay,
				"eject_local": eject_local,
				"dir": dir_n,
				"variant": variant,
				"flash_col": flash_col,
				"do_flash": (i % 3 == 0)
			})


func _emit_single_bay_missile(
	ship: Node3D,
	local_bay: Vector3,
	eject_local: Vector3,
	target_dir: Vector3,
	variant: String,
	flash_col: Color,
	do_flash: bool
) -> void:
	if ship == null or not is_instance_valid(ship) or not ship.visible:
		return
	var start_pos: Vector3 = ship.global_transform * local_bay
	var eject_world: Vector3 = (ship.global_transform.basis * eject_local).normalized()
	var spd: float = 28.0 if variant == "COUNTER_MISSILE" else 24.0
	var init_vel: Vector3 = eject_world * 7.5 + target_dir * 6.0
	var target_vel: Vector3 = target_dir * spd
	var missile: Node3D = ShipMeshBuilder.build_3d_missile(variant)
	missile.position = start_pos
	_fx_container.add_child(missile)
	var look_dir: Vector3 = init_vel.normalized()
	missile.look_at_from_position(start_pos, start_pos + look_dir * 5.0, Vector3.UP)
	missile.rotate_object_local(Vector3.UP, PI * 0.5)
	if do_flash:
		_spawn_launch_flash(start_pos, flash_col, 6.5)
	_active_fx.append({
		"node": missile,
		"kind": "MISSILE",
		"tracking_shot": false,
		"vel": init_vel,
		"target_vel": target_vel,
		"curve_steer": true,
		"traveled": 0.0,
		"detonate_dist": -1.0,
		"detonate_style": "",
		"spin": 2.4,
		"age": 0.0,
		"lifetime": 5.5
	})


func _spawn_ship_hitting_missiles(
	target_ships: Array[Node3D],
	approach_offset: Vector3,
	variant: String,
	count: int,
	hull_half_extents: Vector3,
	detonate_style: String = "HULL_HIT",
	standoff_before_hull: float = 0.0,
	fixed_local_offset: Vector3 = Vector3.ZERO
) -> void:
	# Aims EVERY individual missile directly onto an actual alive ship's 3D hull surface (never empty space between ships!)
	var alive_ships: Array[Node3D] = []
	for s in target_ships:
		if is_instance_valid(s) and s.visible:
			alive_ships.append(s)
	if alive_ships.is_empty():
		return
	var spd: float = 28.0 if variant == "COUNTER_MISSILE" else 24.0
	for i in range(count):
		var target_ship: Node3D = alive_ships[i % alive_ships.size()]
		var hull_offset: Vector3 = fixed_local_offset + Vector3(
			_vfx_rng.randf_range(-hull_half_extents.x, hull_half_extents.x),
			_vfx_rng.randf_range(-hull_half_extents.y, hull_half_extents.y),
			_vfx_rng.randf_range(-hull_half_extents.z, hull_half_extents.z)
		)
		var hit_pt: Vector3 = (target_ship.global_position if target_ship.is_inside_tree() else target_ship.position) + hull_offset
		var stagger: float = float(i) * 2.2
		var approach_dir: Vector3 = approach_offset.normalized()
		var start_pos: Vector3 = hit_pt + approach_offset + approach_dir * stagger + Vector3(
			0.0,
			_vfx_rng.randf_range(-1.6, 1.8),
			_vfx_rng.randf_range(-2.6, 2.6)
		)
		var flight_vec: Vector3 = hit_pt - start_pos
		var total_dist: float = flight_vec.length()
		if total_dist < 0.5:
			continue
		var dir: Vector3 = flight_vec / total_dist
		var det_dist: float = maxf(2.0, total_dist - standoff_before_hull)
		var missile: Node3D = ShipMeshBuilder.build_3d_missile(variant)
		missile.position = start_pos
		_fx_container.add_child(missile)
		missile.look_at_from_position(start_pos, hit_pt, Vector3.UP)
		missile.rotate_object_local(Vector3.UP, PI * 0.5)
		_active_fx.append({
			"node": missile,
			"kind": "MISSILE",
			"tracking_shot": false,
			"vel": dir * spd,
			"traveled": 0.0,
			"detonate_dist": det_dist,
			"detonate_style": detonate_style,
			"spin": 2.2 if (i % 2 == 0) else -2.2,
			"age": 0.0,
			"lifetime": 6.0
		})


func _spawn_3d_missiles(
	origin: Vector3,
	target: Vector3,
	variant: String,
	count: int,
	is_tracking_shot: bool = false,
	detonate_at_dist: float = -1.0,
	detonate_style: String = ""
) -> Node3D:
	var dir: Vector3 = (target - origin).normalized()
	if dir.length_squared() <= 1.0e-4:
		dir = Vector3.RIGHT
	var lead_missile: Node3D = null
	var x_sign: float = signf(dir.x if absf(dir.x) > 0.1 else 1.0)
	var cols: int = maxi(1, int(ceil(sqrt(float(count)))))
	var rows: int = maxi(1, int(ceil(float(count) / float(cols))))
	for i in range(count):
		var missile: Node3D = ShipMeshBuilder.build_3d_missile(variant)
		var col: int = i % cols
		var row: int = i / cols
		var spread: Vector3 = Vector3.ZERO
		if count > 1:
			spread = Vector3(
				float(i) * -0.85 * x_sign,
				(float(row) - float(rows - 1) * 0.5) * 1.45,
				(float(col) - float(cols - 1) * 0.5) * 1.85
			)
		var start_pos: Vector3 = origin + spread
		missile.position = start_pos
		_fx_container.add_child(missile)
		# Align local +X nosecone directly along flight direction `dir`
		missile.look_at_from_position(start_pos, start_pos + dir * 10.0, Vector3.UP)
		missile.rotate_object_local(Vector3.UP, PI * 0.5)
		if i == 0:
			lead_missile = missile
		var spd: float = 28.0 if variant == "COUNTER_MISSILE" else 24.0
		_active_fx.append({
			"node": missile,
			"kind": "MISSILE",
			"tracking_shot": is_tracking_shot,
			"vel": dir * spd,
			"traveled": 0.0,
			"detonate_dist": detonate_at_dist + float(i) * 1.1 if detonate_at_dist > 0.0 else -1.0,
			"detonate_style": detonate_style,
			"spin": 2.2 if (i % 2 == 0) else -2.2,
			"age": 0.0,
			"lifetime": 5.5
		})
	return lead_missile


func _clear_tracking_missiles() -> void:
	var kept: Array[Dictionary] = []
	for fx in _active_fx:
		if fx.get("tracking_shot", false):
			if is_instance_valid(fx["node"]):
				fx["node"].queue_free()
		else:
			kept.append(fx)
	_active_fx = kept
	_tracked_lead_missile = null


func _schedule_event(
	delay: float,
	kind: String,
	pos: Vector3,
	scale_mult: float = 1.0,
	hide_node: Node3D = null,
	is_raider: bool = true
) -> void:
	_pending_events.append({
		"delay": delay,
		"kind": kind,
		"pos": pos,
		"scale": scale_mult,
		"hide_node": hide_node,
		"is_raider": is_raider
	})


func _process_pending_events(delta: float) -> void:
	if _pending_events.is_empty():
		return
	var remaining: Array[Dictionary] = []
	for ev in _pending_events:
		ev["delay"] -= delta
		if ev["delay"] <= 0.0:
			var kind: String = ev["kind"]
			if kind == "LAUNCH_BAY_MISSILE":
				if is_instance_valid(ev.get("ship", null)):
					_emit_single_bay_missile(
						ev["ship"],
						ev["local_bay"],
						ev["eject_local"],
						ev["dir"],
						ev["variant"],
						ev["flash_col"],
						ev["do_flash"]
					)
			elif kind == "REACTOR_BREACH":
				var target_ship: Node3D = ev["hide_node"]
				_spawn_realistic_explosion(ev["pos"], "SHIP_DESTROY", ev["scale"])
				_spawn_ship_wreckage(ev["pos"], ev["scale"], ev["is_raider"], target_ship)
				if target_ship != null and is_instance_valid(target_ship):
					target_ship.visible = false
				var breach_uid: String = str(ev.get("unit_id", ""))
				if not breach_uid.is_empty():
					_engine_disintegrating_ids.erase(breach_uid)
					_engine_disintegrated_ids[breach_uid] = true
			else:
				_spawn_realistic_explosion(ev["pos"], kind, ev["scale"])
		else:
			remaining.append(ev)
	_pending_events = remaining


func _trigger_ship_disintegration(
	center: Vector3,
	target_node: Node3D,
	ship_scale: float,
	is_raider: bool
) -> void:
	# Cascading hull-breach chain -> blinding reactor detonation + tumbling wreckage field
	_spawn_realistic_explosion(center + Vector3(1.8 * ship_scale, 0.6, 0.8), "HULL_HIT", ship_scale * 0.85)
	_schedule_event(0.20, "HULL_HIT", center + Vector3(-1.4 * ship_scale, -0.4, -0.9), ship_scale * 0.95)
	_schedule_event(0.42, "REACTOR_BREACH", center, ship_scale, target_node, is_raider)
	_schedule_event(0.88, "HULL_HIT", center + Vector3(0.9 * ship_scale, 0.8, -1.2), ship_scale * 0.70)


func _spawn_realistic_explosion(pos: Vector3, style: String = "HULL_HIT", scale_mult: float = 1.0) -> void:
	if _fx_container == null or not is_instance_valid(_fx_container):
		return
	var is_cm: bool = (style == "CM_INTERCEPT")
	var is_pd: bool = (style == "PD_KILL")
	var is_ship: bool = (style == "SHIP_DESTROY")
	var shake_amt: float = (
		1.05 if is_ship
		else (0.58 if is_cm else (0.28 if is_pd else 0.62))
	) * clampf(scale_mult, 0.7, 1.5)
	_add_camera_shake(shake_amt, pos, true)

	var core_col: Color = (
		Color(0.92, 0.98, 1.0, 1.0) if is_cm
		else (Color(1.0, 0.96, 0.86, 1.0) if is_ship else Color(1.0, 0.95, 0.78, 1.0))
	)
	var mid_col: Color = (
		Color(1.0, 0.68, 0.18, 1.0) if is_cm
		else (Color(1.0, 0.56, 0.14, 1.0) if is_pd else Color(1.0, 0.36, 0.08, 1.0))
	)
	var edge_col: Color = (
		Color(0.32, 0.16, 0.04, 1.0) if is_cm else Color(0.22, 0.04, 0.02, 1.0)
	)
	var ring_col: Color = (
		Color(0.75, 0.94, 1.0, 1.0) if is_cm
		else (Color(1.0, 0.82, 0.45, 1.0) if is_ship else Color(1.0, 0.62, 0.25, 1.0))
	)

	# 1. Blinding flash core + dynamic OmniLight3D illuminating nearby ship hulls
	var flash_sphere: MeshInstance3D = MeshInstance3D.new()
	var fm: SphereMesh = SphereMesh.new()
	fm.radius = (1.65 if is_ship else (0.95 if not is_pd else 0.55)) * scale_mult
	fm.height = fm.radius * 2.0
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.albedo_color = core_col
	fmat.emission_enabled = true
	fmat.emission = core_col
	fmat.emission_energy_multiplier = 7.5
	fm.material = fmat
	flash_sphere.mesh = fm
	flash_sphere.position = pos
	_fx_container.add_child(flash_sphere)
	_active_fx.append({
		"node": flash_sphere,
		"kind": "FLASH",
		"mat": fmat,
		"max_scale": (2.6 if is_ship else 1.8) * scale_mult,
		"age": 0.0,
		"lifetime": 0.26 if not is_ship else 0.42
	})

	var flash_light: OmniLight3D = OmniLight3D.new()
	flash_light.position = pos
	flash_light.light_color = mid_col
	flash_light.light_energy = (14.0 if is_ship else 7.0) * scale_mult
	flash_light.omni_range = (48.0 if is_ship else 26.0) * scale_mult
	_fx_container.add_child(flash_light)
	_active_fx.append({
		"node": flash_light,
		"kind": "FLASH_LIGHT",
		"base_energy": flash_light.light_energy,
		"age": 0.0,
		"lifetime": 0.65 if is_ship else 0.38
	})

	# 2. Multi-lobe turbulent volumetric plasma fireballs (organic boiling displacement shader)
	var lobe_count: int = 5 if is_ship else (3 if not is_pd else 2)
	for lobe_idx in range(lobe_count):
		var lobe: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = (1.35 if is_ship else (0.85 if not is_pd else 0.48)) * scale_mult
		sm.height = sm.radius * 2.0
		sm.radial_segments = 20
		sm.rings = 14
		var sh_mat: ShaderMaterial = ShaderMaterial.new()
		var sh: Shader = Shader.new()
		sh.code = FIREBALL_SHADER_CODE
		sh_mat.shader = sh
		sh_mat.set_shader_parameter("core_color", core_col)
		sh_mat.set_shader_parameter("mid_color", mid_col)
		sh_mat.set_shader_parameter("edge_color", edge_col)
		sh_mat.set_shader_parameter("progress", 0.0)
		sh_mat.set_shader_parameter("seed_offset", _vfx_rng.randf_range(0.0, 25.0))
		sm.material = sh_mat
		lobe.mesh = sm
		var jitter: Vector3 = (
			Vector3.ZERO if lobe_idx == 0
			else Vector3(
				_vfx_rng.randf_range(-1.4, 1.4),
				_vfx_rng.randf_range(-1.1, 1.1),
				_vfx_rng.randf_range(-1.4, 1.4)
			) * scale_mult * (1.2 if is_ship else 0.65)
		)
		lobe.position = pos + jitter
		_fx_container.add_child(lobe)
		_active_fx.append({
			"node": lobe,
			"kind": "FIREBALL",
			"mat": sh_mat,
			"vel": jitter * 0.85,
			"max_scale": (3.8 if is_ship else (2.4 if not is_pd else 1.45)) * scale_mult * _vfx_rng.randf_range(0.8, 1.25),
			"age": 0.0,
			"lifetime": (2.6 if is_ship else (1.55 if not is_pd else 0.95)) * _vfx_rng.randf_range(0.85, 1.2)
		})

	# 3. Expanding kinetic vacuum shockwave ring
	if not is_pd:
		var ring: MeshInstance3D = MeshInstance3D.new()
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.86
		torus.outer_radius = 1.0
		torus.rings = 32
		torus.ring_segments = 10
		var rmat: ShaderMaterial = ShaderMaterial.new()
		var rsh: Shader = Shader.new()
		rsh.code = SHOCKWAVE_SHADER_CODE
		rmat.shader = rsh
		rmat.set_shader_parameter("ring_color", ring_col)
		rmat.set_shader_parameter("progress", 0.0)
		torus.material = rmat
		ring.mesh = torus
		ring.position = pos
		ring.rotation_degrees = Vector3(
			_vfx_rng.randf_range(-55.0, 55.0),
			_vfx_rng.randf_range(0.0, 180.0),
			_vfx_rng.randf_range(-40.0, 40.0)
		)
		_fx_container.add_child(ring)
		_active_fx.append({
			"node": ring,
			"kind": "SHOCKWAVE",
			"mat": rmat,
			"max_scale": (14.5 if is_ship else (7.8 if is_cm else 6.5)) * scale_mult,
			"age": 0.0,
			"lifetime": 0.95 if is_ship else 0.58
		})

	# 4. Hot streaking velocity-aligned shrapnel needle sparks
	var spark_count: int = 38 if is_ship else (22 if not is_pd else 12)
	for _i in range(spark_count):
		var spark: MeshInstance3D = MeshInstance3D.new()
		var sb: BoxMesh = BoxMesh.new()
		sb.size = Vector3(_vfx_rng.randf_range(0.45, 1.15), 0.035, 0.035)
		var smat: StandardMaterial3D = StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = core_col
		smat.emission_enabled = true
		smat.emission = mid_col
		smat.emission_energy_multiplier = 5.0
		sb.material = smat
		spark.mesh = sb
		spark.position = pos
		var dir: Vector3 = Vector3(
			_vfx_rng.randf_range(-1.0, 1.0),
			_vfx_rng.randf_range(-1.0, 1.0),
			_vfx_rng.randf_range(-1.0, 1.0)
		).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector3.UP
		_fx_container.add_child(spark)
		spark.look_at_from_position(pos, pos + dir * 5.0, Vector3.UP)
		spark.rotate_object_local(Vector3.UP, PI * 0.5)
		var spd: float = _vfx_rng.randf_range(12.0, 34.0) * (1.25 if is_ship else 0.9)
		_active_fx.append({
			"node": spark,
			"kind": "SPARK",
			"mat": smat,
			"vel": dir * spd,
			"age": 0.0,
			"lifetime": _vfx_rng.randf_range(0.55, 1.55)
		})


func _spawn_ship_wreckage(
	center: Vector3,
	ship_scale: float,
	is_raider: bool,
	source_ship: Node3D = null
) -> void:
	# First: shatter the actual 2K PBR GLB warship mesh into high-detail tumbling hull sections!
	var piece_count: int = 14 if ship_scale >= 1.1 else 10
	var shattered: Array[Dictionary] = ShipMeshBuilder.build_shattered_glb_wreckage(
		source_ship, piece_count, _vfx_rng
	)
	if not shattered.is_empty():
		for frag in shattered:
			var pivot: Node3D = frag["node"]
			_fx_container.add_child(pivot)
			_active_fx.append({
				"node": pivot,
				"kind": "WRECKAGE",
				"vel": frag["vel"],
				"rot_vel": frag["rot_vel"],
				"age": 0.0,
				"lifetime": 55.0
			})
		return

	# Fallback procedural metallic hull wreckage if source mesh unavailable
	var armor_col: Color = Color(0.14, 0.13, 0.15) if is_raider else Color(0.20, 0.24, 0.30)
	var trim_col: Color = Color(0.38, 0.12, 0.12) if is_raider else Color(0.42, 0.48, 0.56)
	var hull_mat: StandardMaterial3D = StandardMaterial3D.new()
	hull_mat.albedo_color = armor_col
	hull_mat.metallic = 0.65
	hull_mat.roughness = 0.52

	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = trim_col
	trim_mat.metallic = 0.55
	trim_mat.roughness = 0.48

	var molten_mat: StandardMaterial3D = StandardMaterial3D.new()
	molten_mat.albedo_color = Color(0.22, 0.08, 0.04)
	molten_mat.metallic = 0.45
	molten_mat.roughness = 0.60
	molten_mat.emission_enabled = true
	molten_mat.emission = Color(1.0, 0.34, 0.06)
	molten_mat.emission_energy_multiplier = 2.6

	var chunk_count: int = 20 if ship_scale >= 1.1 else 14
	for i in range(chunk_count):
		var chunk: MeshInstance3D = MeshInstance3D.new()
		var shape_roll: int = i % 3
		if shape_roll == 0:
			# Jagged armor hull plate
			var plate: BoxMesh = BoxMesh.new()
			plate.size = Vector3(
				_vfx_rng.randf_range(0.8, 2.4),
				_vfx_rng.randf_range(0.12, 0.38),
				_vfx_rng.randf_range(0.5, 1.7)
			) * ship_scale
			plate.material = hull_mat if (i % 4 != 0) else molten_mat
			chunk.mesh = plate
		elif shape_roll == 1:
			# Twisted structural girder / hull rib
			var beam: BoxMesh = BoxMesh.new()
			beam.size = Vector3(
				_vfx_rng.randf_range(1.2, 3.0),
				_vfx_rng.randf_range(0.16, 0.32),
				_vfx_rng.randf_range(0.16, 0.36)
			) * ship_scale
			beam.material = trim_mat if (i % 2 == 0) else molten_mat
			chunk.mesh = beam
		else:
			# Severed thruster housing / cylindrical hull section
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = _vfx_rng.randf_range(0.22, 0.55) * ship_scale
			cyl.bottom_radius = cyl.top_radius * _vfx_rng.randf_range(0.75, 1.2)
			cyl.height = _vfx_rng.randf_range(0.6, 1.5) * ship_scale
			cyl.radial_segments = 8
			cyl.material = hull_mat
			chunk.mesh = cyl

		var offset: Vector3 = Vector3(
			_vfx_rng.randf_range(-3.2, 3.2),
			_vfx_rng.randf_range(-1.2, 1.2),
			_vfx_rng.randf_range(-2.2, 2.2)
		) * ship_scale
		chunk.position = center + offset
		chunk.rotation_degrees = Vector3(
			_vfx_rng.randf_range(0.0, 360.0),
			_vfx_rng.randf_range(0.0, 360.0),
			_vfx_rng.randf_range(0.0, 360.0)
		)
		_fx_container.add_child(chunk)
		var drift_dir: Vector3 = offset.normalized() if offset.length_squared() > 0.01 else Vector3.UP
		_active_fx.append({
			"node": chunk,
			"kind": "WRECKAGE",
			"vel": drift_dir * _vfx_rng.randf_range(0.9, 3.8) * ship_scale,
			"rot_vel": Vector3(
				_vfx_rng.randf_range(-1.1, 1.1),
				_vfx_rng.randf_range(-1.1, 1.1),
				_vfx_rng.randf_range(-1.1, 1.1)
			),
			"age": 0.0,
			"lifetime": 55.0
		})


func _update_fx(delta: float) -> void:
	var surviving: Array[Dictionary] = []
	var active_missiles: int = 0
	for fx in _active_fx:
		fx["age"] += delta
		var node: Node3D = fx["node"]
		if fx["age"] >= fx["lifetime"]:
			node.queue_free()
			continue
		var t: float = fx["age"] / fx["lifetime"]
		if fx["kind"] == "MISSILE":
			active_missiles += 1
			if fx.get("curve_steer", false):
				var tgt_v: Vector3 = fx["target_vel"]
				var cur_v: Vector3 = fx["vel"]
				cur_v = cur_v.lerp(tgt_v, minf(1.0, delta * 3.8))
				fx["vel"] = cur_v
				if cur_v.length_squared() > 0.01:
					var fwd: Vector3 = cur_v.normalized()
					node.look_at_from_position(node.position, node.position + fwd * 8.0, Vector3.UP)
					node.rotate_object_local(Vector3.UP, PI * 0.5)
			var step_vec: Vector3 = fx["vel"] * delta
			node.position += step_vec
			if not fx.get("curve_steer", false):
				node.rotate_object_local(Vector3.RIGHT, fx.get("spin", 2.0) * delta)
			var det_dist: float = fx.get("detonate_dist", -1.0)
			if det_dist > 0.0:
				fx["traveled"] = fx.get("traveled", 0.0) + step_vec.length()
				if fx["traveled"] >= det_dist:
					var style: String = fx.get("detonate_style", "HULL_HIT")
					if style == "PD_KILL":
						_shatter_missile_in_flight(node, fx["vel"])
					else:
						_spawn_realistic_explosion(node.global_position, style, 1.05 if style == "HULL_HIT" else 0.92)
					node.queue_free()
					continue
		elif fx["kind"] == "TRACER":
			node.position += fx["vel"] * delta
		elif fx["kind"] == "LASER_BEAM":
			var lmat: StandardMaterial3D = fx.get("mat", null)
			if lmat != null:
				var fade: float = pow(clampf(1.0 - t, 0.0, 1.0), 1.4)
				lmat.albedo_color.a = fade
				lmat.emission_energy_multiplier = 6.5 * fade
		elif fx["kind"] == "SPARK":
			node.position += fx["vel"] * delta
			var smat: StandardMaterial3D = fx.get("mat", null)
			if smat != null:
				smat.albedo_color.a = clampf(1.0 - t, 0.0, 1.0)
				smat.emission_energy_multiplier = 5.0 * (1.0 - t)
		elif fx["kind"] == "FLASH":
			var fs: float = lerpf(0.35, fx["max_scale"], sin(t * PI * 0.5))
			node.scale = Vector3(fs, fs, fs)
			var fmat: StandardMaterial3D = fx.get("mat", null)
			if fmat != null:
				var fade: float = pow(clampf(1.0 - t, 0.0, 1.0), 1.8)
				fmat.albedo_color.a = fade
				fmat.emission_energy_multiplier = 7.5 * fade
		elif fx["kind"] == "FLASH_LIGHT":
			var light: OmniLight3D = node as OmniLight3D
			light.light_energy = fx["base_energy"] * pow(clampf(1.0 - t, 0.0, 1.0), 2.0)
		elif fx["kind"] == "FIREBALL":
			var es: float = lerpf(0.45, fx["max_scale"], 1.0 - pow(1.0 - t, 2.4))
			node.scale = Vector3(es, es, es)
			node.position += fx["vel"] * delta
			var fb_mat: ShaderMaterial = fx.get("mat", null)
			if fb_mat != null:
				fb_mat.set_shader_parameter("progress", t)
		elif fx["kind"] == "SHOCKWAVE":
			var rs: float = lerpf(0.5, fx["max_scale"], 1.0 - pow(1.0 - t, 2.2))
			node.scale = Vector3(rs, 0.14, rs)
			var sw_mat: ShaderMaterial = fx.get("mat", null)
			if sw_mat != null:
				sw_mat.set_shader_parameter("progress", t)
		elif fx["kind"] == "WRECKAGE":
			node.position += fx["vel"] * delta
			var rv: Vector3 = fx["rot_vel"]
			node.rotation += rv * delta
		surviving.append(fx)
	_active_fx = surviving

	# Alternate clean single-side missile tracking shots showing the EXACT live missile count in flight!
	if _current_scene == DirectorScene.MISSILES_IN_FLIGHT and _mission_state != null:
		_tracking_salvo_timer -= delta
		var salvo: Dictionary = _mission_state.get_salvo_summary()
		var enemy_count: int = _mission_state.get_reported_inbound_enemy_missiles().size()
		var enemy_cm_count: int = int(salvo.get("enemy_cm_in_flight", 0))
		var cm_count: int = int(salvo["counter_in_flight"])
		var strike_count: int = int(salvo["offensive_in_flight"]) + int(salvo["broadside_in_flight"])
		var has_enemy: bool = enemy_count > 0
		var has_enemy_cm: bool = enemy_cm_count > 0
		var has_any_enemy: bool = has_enemy or has_enemy_cm
		var has_cm: bool = cm_count > 0
		var has_strike: bool = strike_count > 0
		var has_friendly: bool = has_cm or has_strike
		var current_live_count: int = 0
		match _tracking_salvo_side:
			"ENEMY":
				current_live_count = enemy_count
			"ENEMY_CM":
				current_live_count = enemy_cm_count
			"FRIENDLY_CM":
				current_live_count = cm_count
			_:
				current_live_count = strike_count
		var need_new_shot: bool = (
			_tracking_salvo_timer <= 0.0
			or _tracked_lead_missile == null
			or not is_instance_valid(_tracked_lead_missile)
			or current_live_count != _tracking_salvo_count
		)
		if need_new_shot and (has_any_enemy or has_friendly):
			var next_side: String = ""
			if _tracking_salvo_timer > 0.0 and current_live_count > 0:
				# Live count changed mid-shot (e.g. a missile was intercepted): stay on same side with updated count
				next_side = _tracking_salvo_side
			elif _tracking_salvo_side == "ENEMY_CM" and has_friendly:
				next_side = "FRIENDLY_STRIKE" if has_strike else "FRIENDLY_CM"
			elif _tracking_salvo_side == "ENEMY" and has_friendly:
				next_side = "FRIENDLY_CM" if has_cm else "FRIENDLY_STRIKE"
			elif _tracking_salvo_side == "FRIENDLY_STRIKE" and has_any_enemy:
				next_side = "ENEMY_CM" if has_enemy_cm else "ENEMY"
			elif _tracking_salvo_side.begins_with("FRIENDLY") and has_any_enemy:
				next_side = "ENEMY" if has_enemy else "ENEMY_CM"
			elif has_friendly:
				next_side = "FRIENDLY_CM" if has_cm else "FRIENDLY_STRIKE"
			else:
				next_side = "ENEMY_CM" if has_enemy_cm else "ENEMY"
			_tracking_salvo_side = next_side
			_tracking_salvo_timer = 4.6
			_pick_next_shot_variant(false)
			_clear_tracking_missiles()
			var mid_x: float = 1200.0
			if next_side == "ENEMY":
				_tracking_salvo_count = enemy_count
				_tracked_lead_missile = _spawn_3d_missiles(
					Vector3(mid_x + 36.0, 0.0, 0.0),
					Vector3(mid_x - 80.0, 0.0, 0.0),
					_resolve_enemy_missile_variant(),
					clampi(enemy_count, 1, 24),
					true
				)
			elif next_side == "ENEMY_CM":
				_tracking_salvo_count = enemy_cm_count
				_tracked_lead_missile = _spawn_3d_missiles(
					Vector3(mid_x + 36.0, 0.0, 0.0),
					Vector3(mid_x - 80.0, 0.0, 0.0),
					"RAIDER_CM",
					clampi(enemy_cm_count, 1, 24),
					true
				)
			elif next_side == "FRIENDLY_CM":
				_tracking_salvo_count = cm_count
				_tracked_lead_missile = _spawn_3d_missiles(
					Vector3(mid_x - 36.0, 0.0, 0.0),
					Vector3(mid_x + 80.0, 0.0, 0.0),
					"COUNTER_MISSILE",
					clampi(cm_count, 1, 24),
					true
				)
			else:
				_tracking_salvo_count = strike_count
				_tracked_lead_missile = _spawn_3d_missiles(
					Vector3(mid_x - 36.0, 0.0, 0.0),
					Vector3(mid_x + 80.0, 0.0, 0.0),
					"REPUBLIC_STRIKE",
					clampi(strike_count, 1, 24),
					true
				)


func _clear_fx() -> void:
	for fx in _active_fx:
		if is_instance_valid(fx["node"]):
			fx["node"].queue_free()
	_active_fx.clear()


func _update_camera(delta: float) -> void:
	var target_pos: Vector3 = Vector3.ZERO
	var desired_cam: Vector3 = Vector3(-16.0, 7.0, 16.0)
	var desired_fov: float = 50.0
	var desired_roll: float = 0.0
	var v: int = _shot_variant % 4
	var t_pan: float = _shot_timer

	match _current_scene:
		DirectorScene.TASK_FORCE_CRUISE:
			var spread_mult: float = 1.0
			var picket_bias_x: float = 0.0
			if _combat_engine != null:
				var max_escort_r: float = 0.0
				var sum_x: float = 0.0
				var cnt_x: int = 0
				for f_uid in _engine_unit_nodes:
					var f_rec: Dictionary = _engine_unit_nodes[f_uid]
					if not bool(f_rec.get("is_friendly", false)):
						continue
					var fu = _combat_engine.get_unit(f_uid)
					if fu == null or not fu.is_alive() or fu.is_flagship or str(fu.hull_class).to_upper() == "FREIGHTER":
						continue
					var f_node: Node3D = f_rec["root"]
					if is_instance_valid(f_node) and f_node.visible:
						var fp3: Vector3 = f_node.position
						var er: float = Vector2(fp3.x, fp3.z).length()
						# Only frame tight-screen escorts; let flanking/picketing ships visibly pull away into the distance
						if er <= 24.0:
							max_escort_r = maxf(max_escort_r, er)
							sum_x += fp3.x
							cnt_x += 1
				if max_escort_r > 18.0:
					spread_mult = clampf(max_escort_r / 20.0, 1.0, 1.22)
				if cnt_x > 0:
					picket_bias_x = clampf((sum_x / float(cnt_x)) * 0.25, -3.0, 6.0)
			match v:
				0:
					_shot_label = "HERO ORBIT"
					target_pos = Vector3(picket_bias_x, 0.0, 0.0)
					desired_cam = Vector3(
						picket_bias_x + cos(_camera_orbit_angle) * 25.5 * spread_mult,
						(8.0 + sin(_camera_orbit_angle * 0.7) * 1.8) * spread_mult,
						sin(_camera_orbit_angle) * 25.5 * spread_mult
					)
					desired_fov = 48.0 if spread_mult <= 1.05 else 54.0
				1:
					_shot_label = "UNDER-KEEL FLYBY"
					target_pos = Vector3(2.0 + picket_bias_x * 0.6, 0.5, 0.0)
					desired_cam = Vector3((16.0 - t_pan * 3.8) * spread_mult, -5.8 * spread_mult + t_pan * 0.6, (13.5 - t_pan * 1.2) * spread_mult)
					desired_fov = 46.0 if spread_mult <= 1.05 else 52.0
					desired_roll = 0.08
				2:
					_shot_label = "BRIDGE OVER-SHOULDER"
					target_pos = _spitfire_node.position.lerp(Vector3(10.0 + picket_bias_x, 0.5, -2.0), 0.45)
					desired_cam = Vector3((-11.0 + t_pan * 1.6) * spread_mult, 4.6 * spread_mult, (-12.5 + t_pan * 0.8) * spread_mult)
					desired_fov = 44.0 if spread_mult <= 1.05 else 52.0
					desired_roll = -0.06
				_:
					_shot_label = "STERN PLUME PASS"
					target_pos = Vector3(4.0 + picket_bias_x, 0.0, 0.0)
					desired_cam = Vector3((-23.0 + t_pan * 1.2) * spread_mult, 5.2 * spread_mult, (14.5 - t_pan * 2.4) * spread_mult)
					desired_fov = 52.0 if spread_mult <= 1.05 else 56.0
		DirectorScene.SCREEN_MANEUVER:
			match v:
				0:
					_shot_label = "BOW FORMATION WIDE"
					target_pos = Vector3(4.5, 0.0, 0.0)
					desired_cam = Vector3(23.0 - t_pan * 1.5, 10.0, 19.0 - t_pan * 1.8)
					desired_fov = 48.0
				1:
					_shot_label = "SPITFIRE WINGMAN"
					target_pos = _spitfire_node.position + Vector3(3.0, 0.0, 1.5)
					desired_cam = _spitfire_node.position + Vector3(9.5, -1.8, -8.2 + t_pan * 0.9)
					desired_fov = 42.0
					desired_roll = -0.10
				2:
					_shot_label = "TACTICAL OVERHEAD"
					target_pos = Vector3(3.5, 0.0, 0.0)
					desired_cam = Vector3(6.0 + sin(_camera_orbit_angle) * 6.0, 26.0, 14.0)
					desired_fov = 50.0
				_:
					_shot_label = "AFT SURGE CHASE"
					target_pos = Vector3(9.0, 0.0, 0.0)
					desired_cam = Vector3(-16.0, 4.5, -13.5 + t_pan * 2.2)
					desired_fov = 46.0
					desired_roll = 0.07
		DirectorScene.ENGINE_IGNITION:
			# Subtle continuous drive rumble while plasma engines are roaring
			if _camera_shake < 0.09:
				_camera_shake = 0.09
			match v:
				0:
					_shot_label = "DRIVE NACELLE CLOSE"
					target_pos = Vector3(-3.5, 0.0, 0.0)
					desired_cam = Vector3(-17.5 + t_pan * 0.9, 3.8, 10.5 - t_pan * 1.2)
					desired_fov = 45.0
					desired_roll = 0.08
				1:
					_shot_label = "LOW THRUST FLYBY"
					target_pos = Vector3(1.0, 0.0, 0.0)
					desired_cam = Vector3(-14.0 + t_pan * 4.2, -4.8, -11.5)
					desired_fov = 42.0
					desired_roll = -0.12
				2:
					_shot_label = "BOW CHARGE TELEPHOTO"
					target_pos = Vector3(0.0, 0.2, 0.0)
					desired_cam = Vector3(26.0 - t_pan * 2.4, 3.2, 10.5 - t_pan * 1.1)
					desired_fov = 38.0
					desired_roll = 0.06
				_:
					_shot_label = "FORMATION BURN WIDE"
					target_pos = Vector3(-1.5, 0.0, 0.0)
					desired_cam = Vector3(-22.0, 11.5, -18.0 + t_pan * 3.0)
					desired_fov = 52.0
		DirectorScene.STRIKE_LAUNCH:
			var launch_ref: Vector3 = _warspite_node.position if (_mission_state == null or _mission_state.forward_wing_defeated) else _gallant_node.position
			match v:
				0:
					_shot_label = "VLS DECK CLOSE"
					target_pos = launch_ref + Vector3(7.0, 0.8, 0.0)
					desired_cam = launch_ref + Vector3(10.5, 4.2, 12.0 - t_pan * 1.6)
					desired_fov = 44.0
					desired_roll = 0.07
				1:
					_shot_label = "BOW SALVO PASS"
					target_pos = launch_ref + Vector3(12.0, 0.5, 0.0)
					desired_cam = launch_ref + Vector3(18.5, -2.6, -9.5 + t_pan * 1.4)
					desired_fov = 40.0
					desired_roll = -0.11
				2:
					_shot_label = "LOW KEEL RIPPLE"
					target_pos = launch_ref + Vector3(6.0, 0.2, 0.0)
					desired_cam = launch_ref + Vector3(-8.5 + t_pan * 2.2, -4.5, 11.0)
					desired_fov = 46.0
					desired_roll = 0.09
				_:
					_shot_label = "BROADSIDE WIDE"
					target_pos = Vector3(4.0, 0.4, 0.0)
					desired_cam = Vector3(16.0, 11.0, 22.0 - t_pan * 2.5)
					desired_fov = 50.0
		DirectorScene.STRIKE_IMPACT:
			var tgt_center: Vector3 = _enemy_cruiser_group.position if _strike_target_is_cruisers else _enemy_destroyer_group.position
			if _combat_engine != null and _engine_unit_nodes.has(_engine_focus_unit_id):
				var fn: Node3D = _engine_unit_nodes[_engine_focus_unit_id]["root"]
				if is_instance_valid(fn):
					tgt_center = fn.global_position
			var dist_scale: float = 1.0 if _strike_target_is_cruisers else 0.72
			match v:
				0:
					_shot_label = "COMBAT BOW ANGLE"
					target_pos = tgt_center
					desired_cam = tgt_center + Vector3(-26.0, 8.0, 20.0 - t_pan * 2.4) * dist_scale
					desired_fov = 46.0
					desired_roll = 0.06
				1:
					_shot_label = "HULL IMPACT TELEPHOTO"
					target_pos = tgt_center + Vector3(0.0, 1.0, -4.0 * dist_scale)
					desired_cam = tgt_center + Vector3(-19.0 + t_pan * 1.5, 3.2, -16.5) * dist_scale
					desired_fov = 38.0
					desired_roll = -0.10
				2:
					_shot_label = "HIGH BATTLE ORBIT"
					target_pos = tgt_center
					desired_cam = tgt_center + Vector3(
						cos(_camera_orbit_angle * 0.8) * 28.0 * dist_scale,
						16.5 * dist_scale,
						sin(_camera_orbit_angle * 0.8) * 28.0 * dist_scale
					)
					desired_fov = 50.0
				_:
					_shot_label = "LOW FLANK BREACH"
					target_pos = tgt_center + Vector3(2.0, 0.0, 0.0)
					desired_cam = tgt_center + Vector3(20.0 - t_pan * 2.5, -5.5, 19.0) * dist_scale
					desired_fov = 44.0
					desired_roll = 0.11
		DirectorScene.CRUISER_LAUNCH:
			var cl_pos: Vector3 = _enemy_cruiser_group.position
			if _combat_engine != null and _engine_unit_nodes.has(_engine_focus_unit_id):
				var cln: Node3D = _engine_unit_nodes[_engine_focus_unit_id]["root"]
				if is_instance_valid(cln):
					cl_pos = cln.global_position
			match v:
				0:
					_shot_label = "RAIDER PROW LOW"
					target_pos = cl_pos
					desired_cam = cl_pos + Vector3(-21.0, -3.5 + t_pan * 0.8, 15.0 - t_pan * 1.4)
					desired_fov = 44.0
					desired_roll = -0.09
				1:
					_shot_label = "FLANK SALVO SWEEP"
					target_pos = cl_pos + Vector3(-6.0, 0.5, 0.0)
					desired_cam = cl_pos + Vector3(-18.0 - t_pan * 1.8, 6.2, -18.5)
					desired_fov = 46.0
					desired_roll = 0.07
				2:
					_shot_label = "OMINOUS OVERHEAD"
					target_pos = cl_pos + Vector3(-5.0, 0.0, 0.0)
					desired_cam = cl_pos + Vector3(-12.0, 21.0, 16.0 - t_pan * 2.0)
					desired_fov = 50.0
				_:
					_shot_label = "WARHEAD FLYBY"
					target_pos = cl_pos + Vector3(-10.0, 1.0, 0.0)
					desired_cam = cl_pos + Vector3(-26.0, 2.4, 8.5)
					desired_fov = 39.0
					desired_roll = 0.11
		DirectorScene.CM_LAUNCH:
			var hostile_cm_node: Node3D = null
			if (
				_combat_engine != null
				and not _engine_focus_unit_id.is_empty()
				and _engine_unit_nodes.has(_engine_focus_unit_id)
				and not bool(_engine_unit_nodes[_engine_focus_unit_id].get("is_friendly", true))
			):
				var h_root = _engine_unit_nodes[_engine_focus_unit_id].get("root", null)
				if h_root != null and is_instance_valid(h_root):
					hostile_cm_node = h_root
			if hostile_cm_node != null:
				var e_pos: Vector3 = hostile_cm_node.position
				match v:
					0:
						_shot_label = "RAIDER COUNTER-FIRE"
						target_pos = e_pos + Vector3(-5.0, 0.3, 0.0)
						desired_cam = e_pos + Vector3(-13.5, 4.2, 10.5 - t_pan * 1.2)
						desired_fov = 44.0
						desired_roll = 0.07
					1:
						_shot_label = "HOSTILE VLS RIPPLE"
						target_pos = e_pos + Vector3(-6.0, 0.5, 0.0)
						desired_cam = e_pos + Vector3(-14.0, -2.8, -9.5)
						desired_fov = 42.0
						desired_roll = -0.09
					2:
						_shot_label = "ENEMY INTERCEPTOR TRACK"
						target_pos = e_pos + Vector3(-4.0, 0.0, 0.0)
						desired_cam = e_pos + Vector3(-18.0 + t_pan * 1.4, 6.5, 12.0)
						desired_fov = 46.0
						desired_roll = -0.06
					_:
						_shot_label = "RAIDER DEFENSE WIDE"
						target_pos = e_pos + Vector3(-4.0, 0.0, 0.0)
						desired_cam = e_pos + Vector3(-15.5, 8.2, -14.0 + t_pan * 1.6)
						desired_fov = 48.0
			else:
				var sp_pos: Vector3 = _spitfire_node.position if is_instance_valid(_spitfire_node) else Vector3(-6.2, 1.2, -9.2)
				match v:
					0:
						_shot_label = "SHARK-BOW RIPPLE"
						target_pos = sp_pos + Vector3(6.0, 0.0, 0.0)
						desired_cam = sp_pos + Vector3(7.5, 3.2, -9.0 + t_pan * 1.2)
						desired_fov = 44.0
						desired_roll = -0.08
					1:
						_shot_label = "LOW COUNTER-FIRE"
						target_pos = sp_pos + Vector3(8.0, 0.6, 0.0)
						desired_cam = sp_pos + Vector3(11.0, -3.0, 8.2)
						desired_fov = 40.0
						desired_roll = 0.10
					2:
						_shot_label = "INTERCEPTOR REVERSE"
						target_pos = sp_pos + Vector3(4.0, 0.0, 0.0)
						desired_cam = sp_pos + Vector3(17.5 - t_pan * 1.6, 2.2, -6.5)
						desired_fov = 38.0
						desired_roll = 0.07
					_:
						_shot_label = "SCREEN LAUNCH WIDE"
						target_pos = Vector3(4.0, 0.0, -3.0)
						desired_cam = Vector3(-10.0, 9.5, -18.5 + t_pan * 2.0)
						desired_fov = 50.0
		DirectorScene.CM_INTERCEPT:
			var mid_c: Vector3 = Vector3(1200.0, 1.0, 0.0)
			match v:
				0:
					_shot_label = "COLLISION WIDE"
					target_pos = mid_c
					desired_cam = mid_c + Vector3(-18.0 + t_pan * 2.2, 6.5, 19.0 - t_pan * 1.5)
					desired_fov = 46.0
					desired_roll = 0.06
				1:
					_shot_label = "DETONATION TELEPHOTO"
					target_pos = mid_c
					desired_cam = mid_c + Vector3(12.0, 3.2, -14.5)
					desired_fov = 37.0
					desired_roll = -0.11
				2:
					_shot_label = "SHOCKWAVE ORBIT"
					target_pos = mid_c
					desired_cam = mid_c + Vector3(
						cos(_camera_orbit_angle * 1.1) * 21.0,
						11.5,
						sin(_camera_orbit_angle * 1.1) * 21.0
					)
					desired_fov = 48.0
				_:
					_shot_label = "LOW INTERCEPT FLYBY"
					target_pos = mid_c
					desired_cam = mid_c + Vector3(-14.0 + t_pan * 3.8, -4.5, 13.0)
					desired_fov = 42.0
					desired_roll = 0.12
		DirectorScene.PD_ENGAGEMENT:
			if _pd_target_missile != null and is_instance_valid(_pd_target_missile):
				var focus_pt: Vector3 = _pd_target_missile.global_position
				target_pos = focus_pt
				desired_fov = 35.0
				match v:
					0:
						_shot_label = "PD KILL TELEPHOTO"
						desired_cam = focus_pt + Vector3(-3.4, 1.1, 3.2)
						desired_roll = 0.09
					1:
						_shot_label = "PDC STREAM LOW"
						desired_cam = focus_pt + Vector3(-3.8, -1.2, -2.9)
						desired_roll = -0.12
					2:
						_shot_label = "NOSE-ON INTERCEPT"
						desired_cam = focus_pt + Vector3(-4.4, 0.5, 1.4)
						desired_roll = 0.06
					_:
						_shot_label = "TURRET OVER-SHOULDER"
						desired_cam = focus_pt + Vector3(-2.9, 2.2, -3.4)
						desired_roll = -0.08
			elif _warspite_impact_timer > 0.0:
				var s_z: float = signf(_warspite_impact_side_z)
				target_pos = Vector3(1.5, 0.4, 0.0)
				desired_fov = 44.0
				match v % 3:
					0:
						_shot_label = "SIDEWALL IMPACT FLANK"
						desired_cam = Vector3(16.0, 6.5, s_z * 16.5)
						desired_roll = 0.08
					1:
						_shot_label = "LOW HULL SHOCK"
						desired_cam = Vector3(10.0, -3.8, s_z * 14.0)
						desired_roll = -0.11
					_:
						_shot_label = "BRIDGE IMPACT WIDE"
						desired_cam = Vector3(-14.0, 7.5, s_z * 18.0)
						desired_roll = 0.06
			else:
				_shot_label = "PD SCREEN SWEEP"
				target_pos = Vector3(6.0, 0.5, 0.0)
				desired_cam = Vector3(14.0, 4.8, 14.0 if v % 2 == 0 else -14.0)
				desired_fov = 46.0
		DirectorScene.MISSILES_IN_FLIGHT:
			if _tracked_lead_missile != null and is_instance_valid(_tracked_lead_missile):
				var mp: Vector3 = _tracked_lead_missile.position
				target_pos = mp
				var zoom_scale: float = 1.0 + clampf(float(_tracking_salvo_count - 1) * 0.14, 0.0, 1.35)
				var fwd_sign: float = -1.0 if _tracking_salvo_side.begins_with("ENEMY") else 1.0
				match v:
					0:
						_shot_label = "SALVO QUARTER CHASE"
						desired_cam = mp + Vector3(fwd_sign * 4.4, 1.6, 3.8) * zoom_scale
						desired_fov = 40.0
						desired_roll = 0.07 * fwd_sign
					1:
						_shot_label = "WARHEAD NOSE-ON"
						desired_cam = mp + Vector3(fwd_sign * 5.8, -0.9, -2.1) * zoom_scale
						desired_fov = 34.0
						desired_roll = -0.11 * fwd_sign
					2:
						_shot_label = "THRUSTER TAIL CHASE"
						desired_cam = mp + Vector3(-fwd_sign * 4.8, 1.3, -3.0) * zoom_scale
						desired_fov = 44.0
						desired_roll = 0.09 * fwd_sign
					_:
						_shot_label = "HIGH WINGMAN TRACK"
						desired_cam = mp + Vector3(fwd_sign * 2.4, 3.8, 4.4) * zoom_scale
						desired_fov = 42.0
						desired_roll = -0.06
			else:
				_shot_label = "DEEP SPACE TRACK"
				target_pos = Vector3(1200.0, 0.0, 0.0)
				desired_cam = Vector3(1192.0, 4.0, 12.0)
				desired_fov = 44.0
		DirectorScene.ORBITAL_APPROACH:
			if _is_ghost_trail:
				# Deep-space prize escort: Task Group 14.2 escorting the captured Q-Ship out of New Geneva!
				var escort_center: Vector3 = Vector3(-5.5, 0.0, 0.0)
				match v:
					0:
						_shot_label = "PRIZE ESCORT FORMATION"
						target_pos = escort_center
						desired_cam = Vector3(
							16.0 + sin(_camera_orbit_angle * 0.35) * 4.0,
							7.5 + cos(_camera_orbit_angle * 0.25) * 1.5,
							21.0 + cos(_camera_orbit_angle * 0.35) * 3.0
						)
						desired_fov = 48.0
					1:
						_shot_label = "OUTBOUND HYPER TRANSIT"
						target_pos = escort_center + Vector3(-3.0, 0.0, 0.0)
						desired_cam = Vector3(-26.0 + t_pan * 1.4, 5.2, 16.5)
						desired_fov = 44.0
						desired_roll = 0.04
					2:
						_shot_label = "TASK GROUP OVERWATCH"
						target_pos = escort_center
						desired_cam = Vector3(-8.0, 20.0, 22.0 - t_pan * 1.8)
						desired_fov = 52.0
					_:
						_shot_label = "CAPTURED Q-SHIP FLANK"
						target_pos = Vector3(-11.0, 0.0, 0.0)
						desired_cam = Vector3(8.0 - t_pan * 1.4, 3.8, -16.5)
						desired_fov = 44.0
						desired_roll = -0.04
			else:
				match v:
					0:
						_shot_label = "HORIZON MAJESTY"
						target_pos = Vector3(16.0, -6.0, -8.0)
						desired_cam = Vector3(
							-21.0 + sin(_camera_orbit_angle * 0.35) * 4.0,
							9.0 + cos(_camera_orbit_angle * 0.25) * 1.5,
							22.0 + cos(_camera_orbit_angle * 0.35) * 3.0
						)
						desired_fov = 50.0
					1:
						_shot_label = "ATMOSPHERE SILHOUETTE"
						target_pos = Vector3(10.0, -4.0, -6.0)
						desired_cam = Vector3(-16.0 + t_pan * 1.2, 3.2, 18.5)
						desired_fov = 44.0
						desired_roll = 0.05
					2:
						_shot_label = "HIGH ORBITAL VANTAGE"
						target_pos = Vector3(22.0, -14.0, -14.0)
						desired_cam = Vector3(-18.0, 18.0, 24.0 - t_pan * 1.8)
						desired_fov = 54.0
					_:
						_shot_label = "TWILIGHT BOW PASS"
						target_pos = Vector3(6.0, -2.0, -4.0)
						desired_cam = Vector3(20.0 - t_pan * 1.5, 4.5, 19.0)
						desired_fov = 46.0
						desired_roll = -0.05
		DirectorScene.MARINE_BOARDING:
			# Spectacular 4-angle movie choreography showing the Valkyrie from all angles & side-airlock hard dock!
			var dock_world: Vector3 = _enemy_cruiser_group.position + (Vector3(1.4, 0.2, -3.2) if _is_ghost_trail else Vector3(-0.8, 2.1, -14.6))
			var cruiser_world: Vector3 = _enemy_cruiser_group.position + (Vector3(2.0, 0.2, 0.0) if _is_ghost_trail else Vector3(0.0, 2.2, -10.5))
			var prog_b: float = _mission_state.get_boarding_progress() if _mission_state != null else 0.0
			if _combat_engine != null:
				var b_tid_c: String = str(_combat_engine.active_boarding_target_id)
				var focus_c: String = b_tid_c if not b_tid_c.is_empty() else _engine_focus_unit_id
				if _engine_unit_nodes.has(focus_c) and is_instance_valid(_engine_unit_nodes[focus_c]["root"]):
					cruiser_world = (_engine_unit_nodes[focus_c]["root"] as Node3D).global_position
					dock_world = cruiser_world + Vector3(0.0, 0.6, -4.2)
				if not b_tid_c.is_empty():
					var dur_c: float = maxf(1.0, _combat_engine.active_boarding_end_time - _combat_engine.active_boarding_start_time)
					prog_b = clampf((_combat_engine.sim_time - _combat_engine.active_boarding_start_time) / dur_c, 0.0, 1.0)
			var shuttle_world: Vector3 = _marine_shuttle_node.global_position if is_instance_valid(_marine_shuttle_node) else dock_world
			var near_dock: bool = (prog_b >= 0.48) or (_marine_dock_sparks_fired)
			var shot_idx: int = 3 if near_dock else (int(floor(_marine_cam_timer / 3.6)) % 4)
			desired_fov = 38.0
			match shot_idx:
				0:
					_shot_label = "VALKYRIE BOW HERO"
					target_pos = shuttle_world
					desired_cam = shuttle_world + Vector3(5.2, 1.8, 4.8)
					desired_roll = 0.05
				1:
					_shot_label = "WIDE BOARDING ORBIT"
					target_pos = shuttle_world.lerp(cruiser_world, 0.55)
					desired_cam = cruiser_world + Vector3(
						cos(_camera_orbit_angle * 0.65) * 22.0,
						8.5,
						sin(_camera_orbit_angle * 0.65) * 22.0 - 6.0
					)
					desired_fov = 46.0
				2:
					_shot_label = "STERN THRUSTER CHASE"
					target_pos = cruiser_world
					desired_cam = shuttle_world + Vector3(-5.8, 2.2, -5.2)
					desired_roll = -0.07
				_:
					_shot_label = "AIRLOCK HARD DOCK"
					target_pos = shuttle_world.lerp(dock_world, 0.5)
					desired_cam = dock_world + Vector3(-9.5 + sin(_camera_orbit_angle * 0.5) * 2.5, 2.6, -6.2)
		DirectorScene.CAPITAL_SHOWCASE:
			var c_base: Vector3 = Vector3(0.0, 0.0, -420.0)
			var ang: float = _camera_orbit_angle * 0.45
			match _shot_variant:
				0:
					_shot_label = "RANS TEMPEST & AEGIS HERO ORBIT"
					target_pos = c_base + Vector3(-40.0, 1.5, -6.0)
					desired_cam = target_pos + Vector3(cos(ang) * 38.0, 14.0, sin(ang) * 38.0)
					desired_fov = 42.0
					desired_roll = 0.03
				1:
					_shot_label = "VHN TYRANT & HAMMERFALL HERO ORBIT"
					target_pos = c_base + Vector3(40.0, -1.0, 6.0)
					desired_cam = target_pos + Vector3(cos(ang + 1.8) * 40.0, 15.0, sin(ang + 1.8) * 40.0)
					desired_fov = 42.0
					desired_roll = -0.03
				2:
					_shot_label = "WALL OF BATTLE — GLAIVE vs. SCYTHE"
					target_pos = c_base + Vector3(0.0, 0.0, 0.0)
					desired_cam = c_base + Vector3(sin(ang * 0.6) * 24.0, 26.0, 74.0)
					desired_fov = 48.0
				_:
					_shot_label = "HEAVY QUAD-PDS DECK SWEEP"
					target_pos = c_base + Vector3(-34.0, 2.5, 0.0)
					desired_cam = c_base + Vector3(-22.0 - t_pan * 1.6, 8.5, 16.0)
					desired_fov = 36.0
					desired_roll = -0.05
		DirectorScene.AMPHIBIOUS_SHOWCASE:
			var a_base: Vector3 = Vector3(0.0, 0.0, -560.0)
			var ang: float = _camera_orbit_angle * 0.45
			var lander_focus: Vector3 = a_base + (
				_amphibious_landing_lander.position
				if is_instance_valid(_amphibious_landing_lander)
				else Vector3(8.5, 1.2, 0.0)
			)
			match _shot_variant:
				0:
					_shot_label = "FLIGHT DECK LANDER TOUCHDOWN UNDER FIRE"
					target_pos = lander_focus.lerp(a_base + Vector3(7.5, 0.3, 1.2), 0.45)
					desired_cam = a_base + Vector3(15.5 + sin(ang * 0.5) * 2.0, 5.2, 10.5)
					desired_fov = 36.0
					desired_roll = -0.02
				1:
					_shot_label = "VHN DOMINION LHA & LANDERS UNDER FIRE"
					target_pos = a_base + Vector3(4.0, 0.5, 0.0)
					desired_cam = target_pos + Vector3(cos(ang) * 34.0, 13.0, sin(ang) * 34.0)
					desired_fov = 40.0
					desired_roll = 0.02
				2:
					_shot_label = "LHA STERN WELL-DECK & EXHAUST PLUMES"
					target_pos = a_base + Vector3(-11.0, -1.2, 0.0)
					desired_cam = a_base + Vector3(-25.0, 3.5, 12.0 + sin(ang) * 6.0)
					desired_fov = 38.0
				_:
					_shot_label = "LHA HEAVY PDS SPONSON ENGAGEMENT"
					target_pos = a_base + Vector3(2.0, 1.0, 0.0)
					desired_cam = a_base + Vector3(13.0 - t_pan * 1.4, 8.5, 13.5)
					desired_fov = 36.0
		DirectorScene.REPUBLIC_MARINE_SHOWCASE:
			var r_base: Vector3 = Vector3(0.0, 0.0, -700.0)
			var r_ang: float = _camera_orbit_angle * 0.45
			var drop_focus: Vector3 = r_base + (
				_rep_marine_dropships[0].position
				if (not _rep_marine_dropships.is_empty() and is_instance_valid(_rep_marine_dropships[0]))
				else Vector3(12.0, -1.5, 11.0)
			)
			var lac_focus: Vector3 = r_base + (
				_rep_marine_lacs[0].position
				if (not _rep_marine_lacs.is_empty() and is_instance_valid(_rep_marine_lacs[0]))
				else Vector3(10.0, 5.5, -10.0)
			)
			match _shot_variant:
				0:
					_shot_label = "RANS CENTURION (LHA-01), DROPSHIPS & KESTREL LACS"
					target_pos = r_base + Vector3(2.0, -0.5, 0.0)
					desired_cam = target_pos + Vector3(cos(r_ang) * 48.0, 16.5, sin(r_ang) * 48.0)
					desired_fov = 40.0
					desired_roll = 0.02
				1:
					_shot_label = "ALCYONE MARINE ASSAULT DROPSHIP CLOSE-UP"
					target_pos = drop_focus
					desired_cam = drop_focus + Vector3(cos(r_ang * 1.2) * 5.2, 1.6, sin(r_ang * 1.2) * 5.2)
					desired_fov = 35.0
				2:
					_shot_label = "KESTREL-CLASS REPUBLIC LAC & DORSAL PDS"
					target_pos = lac_focus
					desired_cam = lac_focus + Vector3(cos(r_ang * 1.2) * 7.8, 2.5, sin(r_ang * 1.2) * 7.8)
					desired_fov = 36.0
				_:
					_shot_label = "CENTURION QUAD DRIVES & FITTED HEAVY PDS DECK"
					target_pos = r_base + Vector3(-4.0, -1.0, 0.0)
					desired_cam = r_base + Vector3(-34.0, 6.5, 19.0 + sin(r_ang) * 6.0)
					desired_fov = 38.0
		DirectorScene.DAUNTLESS_SHOWCASE:
			var d_base: Vector3 = Vector3(0.0, 0.0, -840.0)
			var d_ang: float = _camera_orbit_angle * 0.48
			match _shot_variant:
				0:
					_shot_label = "RANS DAUNTLESS (BC-22) — GLAIVE & MIRAGE BROADSIDE"
					target_pos = d_base + Vector3(1.0, 0.4, 0.0)
					desired_cam = target_pos + Vector3(cos(d_ang) * 32.0, 10.5, sin(d_ang) * 32.0)
					desired_fov = 40.0
					desired_roll = 0.02
				1:
					_shot_label = "TRIPLE-TIERED 12-TUBE BROADSIDE BANK CLOSE-UP"
					target_pos = d_base + Vector3(3.0, 0.0, 1.5)
					desired_cam = d_base + Vector3(14.5, 3.2, 14.0 + sin(d_ang) * 3.0)
					desired_fov = 36.0
				2:
					_shot_label = "480 G QUAD/SIX-NOZZLE STERN DRIVE ARRAY"
					target_pos = d_base + Vector3(-11.0, -0.3, 0.0)
					desired_cam = d_base + Vector3(-24.0, 4.2, 12.5 + sin(d_ang) * 4.5)
					desired_fov = 38.0
				_:
					_shot_label = "DAUNTLESS HEAVY PDS TURRET DECK"
					target_pos = d_base + Vector3(0.5, 1.8, 0.0)
					desired_cam = d_base + Vector3(10.0 - t_pan * 1.2, 8.2, -12.5)
					desired_fov = 36.0

	_camera.far = 1200.0 if _current_scene == DirectorScene.ORBITAL_APPROACH else 900.0
	_camera.fov = lerpf(_camera.fov, desired_fov, minf(1.0, delta * 4.5))
	_camera_roll = lerpf(_camera_roll, desired_roll, minf(1.0, delta * 3.5))

	# Instant optical-drone hard cut on new camera angle / sector jump; smooth dolly otherwise
	if _shot_cut_instant or _camera.position.distance_to(desired_cam) > 45.0:
		_camera.position = desired_cam
		_shot_cut_instant = false
	else:
		_camera.position = _camera.position.lerp(desired_cam, minf(1.0, delta * 5.0))

	# Apply crisp decaying 3D trauma camera shake on nearby explosions, launches & drive burns
	var shake_pos: Vector3 = Vector3.ZERO
	var shake_roll: float = 0.0
	if _camera_shake > 0.005:
		var s2: float = _camera_shake * _camera_shake
		shake_pos = Vector3(
			sin(_fx_pulse_time * 53.0) * 0.42,
			cos(_fx_pulse_time * 61.0) * 0.36,
			sin(_fx_pulse_time * 47.0 + 1.3) * 0.32
		) * s2
		shake_roll = sin(_fx_pulse_time * 43.0) * 0.055 * s2

	var cam_final: Vector3 = _camera.position + shake_pos
	_camera.look_at_from_position(cam_final, target_pos, Vector3.UP)
	if absf(_camera_roll + shake_roll) > 0.0005:
		_camera.rotate_object_local(Vector3.FORWARD, _camera_roll + shake_roll)
	if is_instance_valid(_starfield_node):
		_starfield_node.position = _camera.position


func _update_hud_labels() -> void:
	if is_instance_valid(_hud_cam_tag_label):
		_hud_cam_tag_label.text = "│  CAM 0%d · %s" % [(_shot_variant % 4) + 1, _shot_label]
	if _combat_engine != null and _apply_engine_caption():
		return
	match _current_scene:
		DirectorScene.TASK_FORCE_CRUISE:
			_hud_scene_label.text = "TASK GROUP 14.2 — CRUISE FORMATION"
			_hud_detail_label.text = "RANS Warspite (Style C) escorted by shark-mouth destroyers Spitfire & Gallant."
		DirectorScene.SCREEN_MANEUVER:
			_hud_scene_label.text = "ESCORT SCREEN — MOVING TO STATION"
			_hud_detail_label.text = "RANS Spitfire and RANS Gallant accelerating ahead to form the PD defense screen."
		DirectorScene.ENGINE_IGNITION:
			_hud_scene_label.text = "MAIN DRIVES IGNITED — " + (_mission_state.get_intercept_course_name() if _mission_state != null else "INTERCEPT")
			_hud_detail_label.text = "Task Group 14.2 lighting plasma drives along the Astrogator's plotted course."
		DirectorScene.STRIKE_LAUNCH:
			if _mission_state == null or _mission_state.forward_wing_defeated:
				_hud_scene_label.text = "BROADSIDE SALVO LAUNCH — RANS WARSPITE"
				_hud_detail_label.text = "Warspite unleashing a heavy anti-ship salvo toward the hostile battlecruisers."
			else:
				_hud_scene_label.text = "OFFENSIVE SALVO LAUNCH — RANS GALLANT"
				_hud_detail_label.text = "Guided strike missiles rippling out toward the hostile forward destroyer wing."
		DirectorScene.STRIKE_IMPACT:
			if _strike_target_is_cruisers and _energy_battle_active:
				_hud_scene_label.text = "CLOSE-RANGE ENERGY DUEL — LASERS EXCHANGING FIRE"
				_hud_detail_label.text = "RANS Warspite and the hostile battlecruisers trading point-blank energy broadsides."
			elif _strike_target_is_cruisers:
				_hud_scene_label.text = "ENEMY BATTLECRUISERS UNDER FIRE"
				_hud_detail_label.text = "Hostile PD railguns engaging incoming Republic missiles as warheads hammer their hulls."
			else:
				_hud_scene_label.text = "DIRECT HIT — ENEMY DESTROYERS OVERWHELMED"
				_hud_detail_label.text = "Friendly warheads penetrating hostile PD railgun fire in high-energy detonations."
		DirectorScene.CRUISER_LAUNCH:
			_hud_scene_label.text = "HOSTILE CRUISERS — SALVO LAUNCH DETECTED"
			_hud_detail_label.text = "Unidentified split-prow raiders unleashing a long-range Time-on-Target salvo."
		DirectorScene.CM_LAUNCH:
			_hud_scene_label.text = "COUNTER-FIRE LAUNCH — RANS SPITFIRE"
			_hud_detail_label.text = "Spitfire firing proportional-navigation counter-missiles to intercept the inbound wave."
		DirectorScene.CM_INTERCEPT:
			_hud_scene_label.text = "MID-SPACE INTERCEPT — COUNTER-MISSILES ON TARGET"
			_hud_detail_label.text = "Amber counter-missiles colliding with incoming raider warheads."
		DirectorScene.PD_ENGAGEMENT:
			_hud_scene_label.text = "POINT DEFENSE RAILGUNS ENGAGED"
			_hud_detail_label.text = "Articulated PD railgun turrets tracking and shredding incoming missiles."
		DirectorScene.MISSILES_IN_FLIGHT:
			if _tracking_salvo_side == "ENEMY":
				_hud_scene_label.text = "TRACKING HOSTILE SALVO — %d INBOUND" % _tracking_salvo_count
				_hud_detail_label.text = "Raider heavy anti-ship missiles accelerating through deep space toward Task Group 14.2."
			elif _tracking_salvo_side == "ENEMY_CM":
				_hud_scene_label.text = "TRACKING HOSTILE INTERCEPTORS — %d IN FLIGHT" % _tracking_salvo_count
				_hud_detail_label.text = "Vaelor Hegemony Talon Cluster counter-missiles streaking toward our broadside."
			elif _tracking_salvo_side == "FRIENDLY_CM":
				_hud_scene_label.text = "TRACKING COUNTER-FIRE — %d IN FLIGHT" % _tracking_salvo_count
				_hud_detail_label.text = "Republic high-G counter-missiles closing on the incoming hostile wave."
			elif _tracking_salvo_side == "FRIENDLY_STRIKE":
				_hud_scene_label.text = "TRACKING STRIKE SALVO — %d IN FLIGHT" % _tracking_salvo_count
				_hud_detail_label.text = "Republic anti-ship missiles streaking toward hostile contacts."
			else:
				_hud_scene_label.text = "MISSILE EXCHANGE IN PROGRESS"
				_hud_detail_label.text = "Tracking active salvos streaking across the Caledon tactical theater."
		DirectorScene.ORBITAL_APPROACH:
			_hud_scene_label.text = "ORBITAL INSERTION — CALEDON PRIME"
			_hud_detail_label.text = "Task Group 14.2 settling into diplomatic parking orbit above Caledon Prime."
		DirectorScene.MARINE_BOARDING:
			var b_state: String = _mission_state.get_boarding_status_name() if _mission_state != null else "DOCKING"
			if b_state == "COMPLETED":
				_hud_scene_label.text = "INTEL CAPTURED — THE VAELOR HEGEMONY"
				_hud_detail_label.text = "Republic Marines extracted nav-cores from VHCS Iron Talon — unmasking The Vaelor Hegemony!"
			elif b_state == "SECURING_SHIP":
				_hud_scene_label.text = "MARINES ABOARD — SECURING CIC"
				_hud_detail_label.text = "RANS Talon-1 clamped to the dorsal airlock while Marines sweep the surrendered cruiser."
			elif b_state == "DOCKING":
				_hud_scene_label.text = "AIRLOCK DOCKING — RANS TALON-1"
				_hud_detail_label.text = "Republic Marine boarding pinnace matching rotation and engaging magnetic docking clamps."
			else:
				_hud_scene_label.text = "MARINE BOARDING — RANS TALON-1 INBOUND"
				_hud_detail_label.text = "Republic Marine assault shuttle approaching the surrendered hostile battlecruiser."
		DirectorScene.CAPITAL_SHOWCASE:
			_hud_scene_label.text = "WALL OF BATTLE — TEMPEST & AEGIS vs. TYRANT & HAMMERFALL"
			_hud_detail_label.text = "Capital dreadnoughts with heavy quad-barrel PDS turrets exchanging RANS-M3 Glaive & VHN-M2 Scythe multi-stage salvos."
		DirectorScene.AMPHIBIOUS_SHOWCASE:
			_hud_scene_label.text = "AMPHIBIOUS ASSAULT — VHN DOMINION (LHA-01) & ASSAULT LANDERS"
			_hud_detail_label.text = "Dominion-class flat-top assault carrier with 4 heavy VHN PDS turrets deploying orbital troop dropships."
		DirectorScene.REPUBLIC_MARINE_SHOWCASE:
			_hud_scene_label.text = "OPERATION PHOENIX — RANS CENTURION (LHA-01), MARINE DROPSHIPS & KESTREL LACS"
			_hud_detail_label.text = "Alcyone Marine Landing Ship Carrier (4 fitted heavy Republic PDS turrets), Atmospheric Dropships & Kestrel LACs (press C for close-ups)."
		DirectorScene.DAUNTLESS_SHOWCASE:
			_hud_scene_label.text = "FAST BATTLECRUISER — RANS DAUNTLESS (BC-22) & PROJECT MIRAGE"
			_hud_detail_label.text = "480 G fast battlecruiser with 12-tube triple-tiered broadsides, mixed Glaive + Mirage EW salvos, and 4 heavy Republic PDS turrets (press C for close-ups)."


# ---------------------------------------------------------------------------
# Engine-driven, mission-agnostic 3D HUD captions (uses real unit names & classes)
# ---------------------------------------------------------------------------
func _engine_unit_name(uid: String) -> String:
	if _combat_engine == null or uid.is_empty():
		return ""
	var u = _combat_engine.get_unit(uid)
	return str(u.display_name).to_upper() if u != null else uid.to_upper()


func _engine_class_word(uid: String) -> String:
	if _combat_engine == null:
		return "VESSEL"
	var u = _combat_engine.get_unit(uid)
	if u == null:
		return "VESSEL"
	match str(u.hull_class):
		"BB", "DN", "SD":
			return "BATTLESHIP"
		"LHA":
			return "ASSAULT CARRIER"
		"LANDER":
			return "ASSAULT LANDER"
		"BC":
			return "BATTLECRUISER"
		"CA", "CL":
			return "CRUISER"
		"DD":
			return "DESTROYER"
		"FF":
			return "FRIGATE"
		"Q-SHIP":
			return "Q-SHIP"
		"STATION":
			return "STATION"
		"FREIGHTER":
			return "FREIGHTER"
		"CT":
			return "CORVETTE"
	return "VESSEL"


func _apply_engine_caption() -> bool:
	var uid: String = _engine_last_cue_unit
	var nm: String = _engine_unit_name(uid)
	var u = _combat_engine.get_unit(uid) if not uid.is_empty() else null
	var is_friendly_u: bool = u != null and u.get_iff_name() == "FRIENDLY"
	match _current_scene:
		DirectorScene.TASK_FORCE_CRUISE:
			var names: Array[String] = []
			var any_non_screen: bool = false
			var stance_tags: Array[String] = []
			for fid in _combat_engine.units:
				var fu = _combat_engine.units[fid]
				if fu.get_iff_name() == "FRIENDLY" and fu.is_alive() and not fu.is_flagship:
					var short_f: String = str(fu.display_name).split(" (")[0].replace("RANS ", "")
					if int(fu.ai_behavior) == 1:
						var st_nm: String = fu.get_escort_stance_name()
						if int(fu.escort_stance) != 0:
							any_non_screen = true
							if not stance_tags.has(st_nm):
								stance_tags.append(st_nm)
						names.append("%s [%s]" % [short_f, st_nm])
					else:
						names.append(short_f)
			_hud_scene_label.text = (
				"TASK GROUP 14.2 — %s FORMATION" % " / ".join(stance_tags)
				if any_non_screen
				else "TASK GROUP 14.2 — CRUISE FORMATION"
			)
			_hud_detail_label.text = "RANS Warspite with %s." % (", ".join(names) if not names.is_empty() else "no remaining escorts")
		DirectorScene.STRIKE_LAUNCH:
			_hud_scene_label.text = "SALVO LAUNCH — %s" % (nm if not nm.is_empty() else "TASK GROUP 14.2")
			_hud_detail_label.text = "Republic anti-ship missiles rippling out of the broadside tubes toward the designated target."
		DirectorScene.CRUISER_LAUNCH:
			if _engine_last_cue == "QSHIP_UNMASKED":
				_hud_scene_label.text = "TRANSPONDER UNMASKED — %s" % nm
				_hud_detail_label.text = "Container doors blown open — concealed missile launchers exposed on the disguised merchant hull!"
			else:
				_hud_scene_label.text = "HOSTILE SALVO LAUNCH — %s" % (nm if not nm.is_empty() else "ENEMY CONTACT")
				_hud_detail_label.text = "The hostile %s is unleashing anti-ship missiles toward Task Group 14.2." % _engine_class_word(uid).to_lower()
		DirectorScene.STRIKE_IMPACT:
			if _energy_battle_active and _strike_target_is_cruisers:
				_hud_scene_label.text = "CLOSE-RANGE ENERGY DUEL — LASERS EXCHANGING FIRE"
				_hud_detail_label.text = "Point-blank energy broadsides carving into sidewalls and hull armor."
			elif _engine_last_cue == "UNIT_SURRENDERED":
				_hud_scene_label.text = "%s STRIKES COLORS" % nm
				_hud_detail_label.text = "Wedge dropped and sidewalls lowered — the crippled %s is signaling surrender." % _engine_class_word(uid).to_lower()
			elif _engine_last_cue == "UNIT_DESTROYED":
				_hud_scene_label.text = ("WE HAVE LOST %s" % nm) if is_friendly_u else ("TARGET DESTROYED — %s" % nm)
				_hud_detail_label.text = "Reactor containment failure — the hull breaks apart under the final warhead impacts."
			elif is_friendly_u:
				_hud_scene_label.text = "%s UNDER FIRE — PD ENGAGED" % nm
				_hud_detail_label.text = "Point-defense railguns tracking inbound warheads as the sidewall absorbs the impacts."
			else:
				_hud_scene_label.text = "DIRECT HITS — %s" % (nm if not nm.is_empty() else "HOSTILE CONTACT")
				_hud_detail_label.text = "Republic warheads penetrating hostile PD fire and hammering the %s's hull." % _engine_class_word(uid).to_lower()
		DirectorScene.CM_LAUNCH:
			if is_friendly_u:
				_hud_scene_label.text = "COUNTER-FIRE LAUNCH — %s" % nm
				_hud_detail_label.text = "Proportional-navigation counter-missiles racing out to intercept the inbound wave."
			else:
				_hud_scene_label.text = "HOSTILE COUNTER-FIRE — %s" % (nm if not nm.is_empty() else "ENEMY CONTACT")
				_hud_detail_label.text = "Enemy interceptors launching against our incoming strike salvo."
		DirectorScene.CM_INTERCEPT:
			_hud_scene_label.text = "MID-SPACE INTERCEPT — COUNTER-MISSILES ON TARGET"
			_hud_detail_label.text = "Counter-missiles colliding with incoming warheads in deep space."
		DirectorScene.PD_ENGAGEMENT:
			_hud_scene_label.text = "POINT DEFENSE ENGAGED%s" % ((" — " + nm) if is_friendly_u else "")
			_hud_detail_label.text = "Articulated PD railgun turrets tracking and shredding incoming missiles."
		DirectorScene.MARINE_BOARDING:
			var b_target: String = str(_combat_engine.active_boarding_target_id)
			var b_nm: String = _engine_unit_name(b_target) if not b_target.is_empty() else nm
			if bool(_combat_engine.intel_captured) and b_target.is_empty():
				_hud_scene_label.text = "INTEL CAPTURED — NAV-CORES SECURED"
				_hud_detail_label.text = "Republic Marines extracted the surrendered vessel's nav-cores."
			else:
				_hud_scene_label.text = "MARINE BOARDING — RANS TALON-1 → %s" % b_nm
				_hud_detail_label.text = "Republic Marine assault shuttle closing on the surrendered vessel."
		_:
			return false
	return true
