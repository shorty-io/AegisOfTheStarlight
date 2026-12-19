extends Window

const Mission01BridgeState = preload("res://scripts/mission_01_bridge_state.gd")
const ShipMeshBuilder = preload("res://scripts/ship_mesh_builder.gd")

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
	MARINE_BOARDING
}

var _mission_state
var _scene_root: Node3D
var _camera: Camera3D
var _hud_scene_label: Label
var _hud_detail_label: Label
var _hud_mode_button: Button

var _warspite_node: Node3D
var _spitfire_node: Node3D
var _gallant_node: Node3D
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
var _marine_shuttle_node: Node3D
var _marine_shuttle_plumes: Array[Node3D] = []
var _marine_shuttle_exhaust_mat: ShaderMaterial
var _prev_boarding_state: String = "NOT_AVAILABLE"
var _caledon_planet_node: Node3D
var _caledon_surface_mesh: MeshInstance3D
var _caledon_cloud_mesh: MeshInstance3D
var _starfield_node: MultiMeshInstance3D
var _friendly_pd_turrets: Array[Node3D] = []
var _enemy_dd_pd_turrets: Array[Node3D] = []
var _enemy_cl_pd_turrets: Array[Node3D] = []
var _fx_container: Node3D

var _current_scene: int = DirectorScene.TASK_FORCE_CRUISE
var _auto_director: bool = true
var _scene_hold_timer: float = 0.0
var _camera_orbit_angle: float = 0.45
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


func set_mission_state(state) -> void:
	_mission_state = state
	_reset_event_trackers()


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
	_scene_hold_timer = 0.0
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
	_pending_events.clear()
	_clear_fx()
	if is_instance_valid(_marine_shuttle_node):
		_marine_shuttle_node.visible = false
	if is_instance_valid(_warspite_node):
		_warspite_node.visible = true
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
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.006, 0.012, 0.026)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.20, 0.30, 0.45)
	env.ambient_light_energy = 0.42
	env.glow_enabled = true
	env.glow_intensity = 1.1
	env.glow_bloom = 0.30
	env_node.environment = env
	_scene_root.add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.90)
	sun.light_energy = 2.3
	sun.rotation_degrees = Vector3(-26.0, 38.0, 0.0)
	_scene_root.add_child(sun)

	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.light_color = Color(0.28, 0.68, 1.0)
	rim.light_energy = 1.0
	rim.rotation_degrees = Vector3(22.0, -142.0, 0.0)
	_scene_root.add_child(rim)

	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.near = 0.1
	_camera.far = 900.0
	_scene_root.add_child(_camera)

	_build_starfield()
	_build_caledon_planet()
	_build_friendly_task_group()
	_build_enemy_forces()

	_fx_container = Node3D.new()
	_scene_root.add_child(_fx_container)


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
	for offset in [Vector3(0.0, 2.2, -10.5), Vector3(9.5, -2.2, 10.5)]:
		var cl: Dictionary = ShipMeshBuilder.build_raider_cruiser()
		var root: Node3D = cl["root"]
		root.position = offset
		root.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		_enemy_cl_pd_turrets.append_array(cl["pd_turrets"])
		_enemy_cl_nodes.append(root)
		_enemy_cruiser_group.add_child(root)

	var shuttle: Dictionary = ShipMeshBuilder.build_marine_boarding_shuttle()
	_marine_shuttle_node = shuttle["root"]
	_marine_shuttle_plumes = shuttle["plumes"]
	_marine_shuttle_exhaust_mat = shuttle["exhaust_mat"]
	_marine_shuttle_node.position = Vector3(-24.0, 14.0, -24.0)
	_marine_shuttle_node.visible = false
	_enemy_cruiser_group.add_child(_marine_shuttle_node)


func _build_hud() -> void:
	var hud_layer: CanvasLayer = CanvasLayer.new()
	add_child(hud_layer)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	hud_layer.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var feed_tag: Label = Label.new()
	feed_tag.text = "●  OPTICAL DRONE FEED  ·  LIVE 3D"
	feed_tag.add_theme_font_size_override("font_size", 12)
	feed_tag.add_theme_color_override("font_color", Color(0.35, 0.95, 0.85))
	top_row.add_child(feed_tag)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer)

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


func _cycle_manual_camera() -> void:
	if _auto_director:
		_auto_director = false
		_current_scene = (_current_scene + 1) % DirectorScene.size()
		_hud_mode_button.text = "CAM: MANUAL  (NEXT / AUTO)"
	else:
		var next_scene: int = _current_scene + 1
		if next_scene >= DirectorScene.size():
			_auto_director = true
			_hud_mode_button.text = "DIRECTOR: AUTO  (CLICK TO CYCLE)"
		else:
			_current_scene = next_scene


func _process(delta: float) -> void:
	if not visible or _mission_state == null:
		return
	_camera_orbit_angle += delta * 0.22
	_fx_pulse_time += delta
	_scene_hold_timer = maxf(0.0, _scene_hold_timer - delta)
	_pd_active_timer = maxf(0.0, _pd_active_timer - delta)
	_enemy_pd_active_timer = maxf(0.0, _enemy_pd_active_timer - delta)
	_warspite_impact_timer = maxf(0.0, _warspite_impact_timer - delta)
	_sidewall_impact_pulse = maxf(0.0, _sidewall_impact_pulse - delta * 1.4)

	_detect_action_events()
	_process_pending_events(delta)
	_update_3d_ships(delta)
	_update_pd_railguns(delta)
	_update_fx(delta)
	_update_camera(delta)
	_update_hud_labels()


func _detect_action_events() -> void:
	var salvo: Dictionary = _mission_state.get_salvo_summary()
	var screen_status: String = _mission_state.get_screen_order_status()
	var intercept_status: String = _mission_state.get_intercept_order_status()
	var intercept_course: String = _mission_state.get_intercept_course_name()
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
			_spawn_3d_missiles(cl_pos + Vector3(-38.0, 1.8, -3.0), cl_pos, "REPUBLIC_STRIKE", clampi(lethal_hits, 1, 6), false, 36.0, "HULL_HIT")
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
		_trigger_director_scene(DirectorScene.STRIKE_IMPACT, 6.8)
	elif _mission_state.forward_wing_defeated and not _prev_destroyers_defeated and not _destroyers_disintegrated:
		_destroyers_disintegrated = true
		_strike_target_is_cruisers = false
		_energy_battle_active = false
		_enemy_destroyer_group.visible = true
		_enemy_pd_active_timer = 1.4
		var dd_pos: Vector3 = _enemy_destroyer_group.position
		_spawn_3d_missiles(dd_pos + Vector3(-34.0, 1.2, -2.0), dd_pos, "REPUBLIC_STRIKE", 3, false, 32.0, "HULL_HIT")
		for i in range(_enemy_dd_nodes.size()):
			var dd_node: Node3D = _enemy_dd_nodes[i]
			_schedule_event(1.30 + float(i) * 0.22, "REACTOR_BREACH", dd_node.global_position, 0.95, dd_node, true)
		_trigger_director_scene(DirectorScene.STRIKE_IMPACT, 6.0)
	elif salvo["enemy_impacted"] > _prev_impacts:
		var hit_count: int = clampi(salvo["enemy_impacted"] - _prev_impacts, 1, 6)
		var hit_z: float = -4.2 if _mission_state.get_presented_aspect_name() == "PORT" else 4.2
		_warspite_impact_side_z = hit_z
		_warspite_impact_timer = 4.8
		_sidewall_impact_pulse = 2.0
		var impact_pt: Vector3 = Vector3(_vfx_rng.randf_range(-2.5, 4.0), _vfx_rng.randf_range(-0.4, 1.2), hit_z)
		var spawn_pt: Vector3 = impact_pt + Vector3(30.0, 2.2, signf(hit_z) * 4.5)
		var travel_d: float = spawn_pt.distance_to(impact_pt)
		_spawn_3d_missiles(spawn_pt, impact_pt, "RAIDER", hit_count, false, travel_d, "HULL_HIT")
		_trigger_director_scene(DirectorScene.PD_ENGAGEMENT, 5.2)
	elif salvo["enemy_pd_intercepted"] > _prev_pd_hits:
		var new_pd_kills: int = maxi(1, salvo["enemy_pd_intercepted"] - _prev_pd_hits)
		_pd_kills_queued += new_pd_kills
		_pd_active_timer = 2.6 + float(mini(_pd_kills_queued, 6)) * 1.6
		if _pd_target_missile == null or not is_instance_valid(_pd_target_missile):
			_spawn_pd_incoming_target()
		_trigger_director_scene(DirectorScene.PD_ENGAGEMENT, maxf(3.5, _pd_active_timer))
	elif salvo["enemy_cm_intercepted"] > _prev_cm_hits:
		# Actual intercept: clear solo tracking shots and stage exact count of head-on collisions!
		_clear_tracking_missiles()
		var cm_hits: int = clampi(salvo["enemy_cm_intercepted"] - _prev_cm_hits, 1, 12)
		var mid_pt: Vector3 = Vector3(1200.0, 1.0, 0.0)
		_spawn_3d_missiles(mid_pt + Vector3(-28.0, 0.5, -2.0), mid_pt + Vector3(6.0, 0.0, 0.0), "COUNTER_MISSILE", cm_hits, false, 27.0, "CM_INTERCEPT")
		_spawn_3d_missiles(mid_pt + Vector3(28.0, 1.2, 2.0), mid_pt + Vector3(-6.0, 0.0, 0.0), "RAIDER", cm_hits, false, 27.0, "CM_INTERCEPT")
		_trigger_director_scene(DirectorScene.CM_INTERCEPT, 5.2)
	elif (
		salvo["broadside_hits"] > _prev_broadside_hits
		or salvo["broadside_misses"] > _prev_broadside_misses
		or (
			_mission_state.forward_wing_defeated
			and (salvo["offensive_hits"] > _prev_off_hits or salvo["offensive_misses"] > _prev_off_misses)
		)
	):
		# Show EVERY missile strike on the enemy battlecruisers: enemy PD engaging & intercepting some, penetrating missiles detonating on hulls!
		_energy_battle_active = false
		_strike_target_is_cruisers = true
		_enemy_cruiser_group.visible = true
		_enemy_pd_active_timer = 4.6
		var cl_center: Vector3 = _enemy_cruiser_group.position
		var hits_now: int = maxi(0, (salvo["broadside_hits"] - _prev_broadside_hits) + (salvo["offensive_hits"] - _prev_off_hits))
		var misses_now: int = maxi(0, (salvo["broadside_misses"] - _prev_broadside_misses) + (salvo["offensive_misses"] - _prev_off_misses))
		if misses_now > 0:
			_spawn_3d_missiles(
				cl_center + Vector3(-42.0, 2.2, _vfx_rng.randf_range(-5.0, 5.0)),
				cl_center + Vector3(-16.0, 1.0, 0.0),
				"REPUBLIC_STRIKE",
				clampi(misses_now, 1, 6),
				false,
				24.0,
				"PD_KILL"
			)
		if hits_now > 0:
			_spawn_3d_missiles(
				cl_center + Vector3(-42.0, 0.8, _vfx_rng.randf_range(-5.0, 5.0)),
				cl_center,
				"REPUBLIC_STRIKE",
				clampi(hits_now, 1, 6),
				false,
				39.0,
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
		var dd_center: Vector3 = _enemy_destroyer_group.position
		var dd_hits: int = maxi(0, salvo["offensive_hits"] - _prev_off_hits)
		var dd_misses: int = maxi(0, salvo["offensive_misses"] - _prev_off_misses)
		if dd_misses > 0:
			_spawn_3d_missiles(dd_center + Vector3(-34.0, 1.8, -2.0), dd_center + Vector3(-12.0, 0.8, 0.0), "REPUBLIC_STRIKE", clampi(dd_misses, 1, 4), false, 20.0, "PD_KILL")
		if dd_hits > 0:
			_spawn_3d_missiles(dd_center + Vector3(-34.0, 0.8, 2.0), dd_center, "REPUBLIC_STRIKE", clampi(dd_hits, 1, 4), false, 32.0, "HULL_HIT")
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
		_spawn_3d_missiles(_warspite_node.position + Vector3(0.0, 0.9, 0.0), _warspite_node.position + Vector3(140.0, 0.9, 0.0), "REPUBLIC_STRIKE", b_launched)
		_trigger_director_scene(DirectorScene.STRIKE_LAUNCH, 4.5)
	elif salvo["counter_total"] > _prev_cm_total:
		var cm_launched: int = clampi(salvo["counter_total"] - _prev_cm_total, 1, 24)
		_spawn_3d_missiles(_spitfire_node.position, _spitfire_node.position + Vector3(140.0, 0.0, 0.0), "COUNTER_MISSILE", cm_launched)
		_trigger_director_scene(DirectorScene.CM_LAUNCH, 4.5)
	elif salvo["offensive_total"] > _prev_off_total:
		var off_launched: int = clampi(salvo["offensive_total"] - _prev_off_total, 1, 24)
		var launch_ship: Node3D = _warspite_node if _mission_state.forward_wing_defeated else _gallant_node
		_spawn_3d_missiles(launch_ship.position + Vector3(0.0, 0.8, 0.0), launch_ship.position + Vector3(140.0, 0.8, 0.0), "REPUBLIC_STRIKE", off_launched)
		_trigger_director_scene(DirectorScene.STRIKE_LAUNCH, 4.5)
	elif salvo["enemy_total"] > _prev_enemy_total:
		var enemy_launched: int = clampi(salvo["enemy_total"] - _prev_enemy_total, 1, 24)
		_spawn_3d_missiles(_enemy_cruiser_group.position, _enemy_cruiser_group.position - Vector3(140.0, 0.0, 0.0), "RAIDER", enemy_launched)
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
	_prev_enemy_total = salvo["enemy_total"]
	_prev_cm_total = salvo["counter_total"]
	_prev_off_total = salvo["offensive_total"]
	_prev_off_hits = salvo["offensive_hits"]
	_prev_off_misses = salvo["offensive_misses"]
	_prev_broadside_total = salvo["broadside_total"]
	_prev_broadside_hits = salvo["broadside_hits"]
	_prev_broadside_misses = salvo["broadside_misses"]
	_prev_cm_hits = salvo["enemy_cm_intercepted"]
	_prev_pd_hits = salvo["enemy_pd_intercepted"]
	_prev_impacts = salvo["enemy_impacted"]
	_prev_destroyers_defeated = _mission_state.forward_wing_defeated
	_prev_cruiser_hull = _mission_state.cruiser_group_hull_hp
	_prev_boarding_state = boarding_state


func _trigger_director_scene(scene: int, hold_seconds: float) -> void:
	if not _auto_director:
		return
	_current_scene = scene
	_scene_hold_timer = hold_seconds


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

	var burning: bool = pic.get("flagship_accel_mps2", 0.0) > 10.0
	var warspite_burn: float = 2.2 if burning else 0.55
	var warspite_len: float = 1.65 + 0.15 * sin(_fx_pulse_time * 22.0) if burning else 0.45
	_warspite_exhaust_mat.set_shader_parameter("burn_intensity", warspite_burn)
	for p in _warspite_plumes:
		p.scale = Vector3(warspite_len, 1.15 if burning else 0.75, 1.15 if burning else 0.75)

	var escort_burn: bool = burning or (screen_active and not screen_established)
	var e_intensity: float = 1.9 if escort_burn else 0.50
	var e_len: float = 1.50 + 0.15 * sin(_fx_pulse_time * 24.0) if escort_burn else 0.42
	_spitfire_exhaust_mat.set_shader_parameter("burn_intensity", e_intensity)
	_gallant_exhaust_mat.set_shader_parameter("burn_intensity", e_intensity)
	for p in _spitfire_plumes:
		p.scale = Vector3(e_len, 1.0, 1.0)
	for p in _gallant_plumes:
		p.scale = Vector3(e_len, 1.0, 1.0)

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

	if is_instance_valid(_marine_shuttle_node):
		var b_state: String = _mission_state.get_boarding_status_name()
		var show_shuttle: bool = (
			_current_scene == DirectorScene.MARINE_BOARDING
			or b_state in ["SHUTTLE_LAUNCHED", "DOCKING", "SECURING_SHIP", "COMPLETED"]
		)
		_marine_shuttle_node.visible = show_shuttle
		if show_shuttle:
			var dock_pt: Vector3 = Vector3(-1.2, 4.3, -10.5)
			var start_pt: Vector3 = Vector3(-24.0, 14.0, -24.0)
			var prog: float = _mission_state.get_boarding_progress()
			var approach_t: float = clampf(prog / 0.62, 0.0, 1.0)
			if _current_scene == DirectorScene.MARINE_BOARDING and prog <= 0.0:
				approach_t = 0.5 + 0.5 * sin(_fx_pulse_time * 0.45)
			var smooth_t: float = approach_t * approach_t * (3.0 - 2.0 * approach_t)
			var target_shuttle_pos: Vector3 = start_pt.lerp(dock_pt, smooth_t)
			_marine_shuttle_node.position = _marine_shuttle_node.position.lerp(target_shuttle_pos, minf(1.0, delta * 3.0))
			var dir_to_dock: Vector3 = dock_pt - _marine_shuttle_node.position
			if dir_to_dock.length() > 0.35:
				_marine_shuttle_node.look_at_from_position(
					_marine_shuttle_node.global_position,
					_enemy_cruiser_group.position + dock_pt,
					Vector3.UP
				)
				_marine_shuttle_node.rotate_object_local(Vector3.UP, PI * 0.5)
			var docked: bool = approach_t >= 0.96
			if _marine_shuttle_exhaust_mat != null:
				_marine_shuttle_exhaust_mat.set_shader_parameter("burn_intensity", 0.08 if docked else 1.45)
			for sp in _marine_shuttle_plumes:
				sp.visible = not docked

	if is_instance_valid(_caledon_planet_node):
		var show_planet: bool = (
			_current_scene == DirectorScene.ORBITAL_APPROACH
			or _mission_state.get_intercept_course_name() == "ORBIT_CALEDON"
		)
		_caledon_planet_node.visible = show_planet
		if show_planet:
			_caledon_surface_mesh.rotate_y(delta * 0.008)
			_caledon_cloud_mesh.rotate_y(delta * 0.013)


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
	var missile: Node3D = ShipMeshBuilder.build_3d_missile("RAIDER")
	missile.position = start_pos
	_fx_container.add_child(missile)
	missile.look_at_from_position(start_pos, start_pos + dir * 10.0, Vector3.UP)
	missile.rotate_object_local(Vector3.UP, PI * 0.5)
	var vel: Vector3 = dir * 15.5
	_pd_target_missile = missile
	_pd_target_vel = vel
	_pd_target_kill_timer = _vfx_rng.randf_range(0.95, 1.30)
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
	if _mission_state.energy_weapons_firing and not _cruisers_disintegrated and _has_visible_nodes(_enemy_cl_nodes):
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
			if _mission_state.enemy_energy_weapons_firing:
				var firing_cl: Node3D = _enemy_cl_nodes[_vfx_rng.randi_range(0, _enemy_cl_nodes.size() - 1)]
				var e_origin: Vector3 = firing_cl.global_position + Vector3(
					_vfx_rng.randf_range(-4.0, 4.0),
					_vfx_rng.randf_range(-0.6, 1.2),
					_vfx_rng.randf_range(-2.4, 2.4)
				)
				var e_target: Vector3 = e_origin + Vector3(-52.0, _vfx_rng.randf_range(-5.0, 5.0), _vfx_rng.randf_range(-10.0, 10.0))
				_spawn_laser_beam(e_origin, e_target, Color(1.0, 0.30, 0.14), false)
	elif not _mission_state.energy_weapons_firing and not _cruisers_disintegrated:
		_energy_battle_active = false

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
			var enemy_turrets: Array[Node3D] = (
				_enemy_cl_pd_turrets if _strike_target_is_cruisers else _enemy_dd_pd_turrets
			)
			var origin_center: Vector3 = (
				_enemy_cruiser_group.position if _strike_target_is_cruisers else _enemy_destroyer_group.position
			)
			_fire_turret_burst(enemy_turrets, origin_center - Vector3(24.0, 0.0, 0.0), Color(1.0, 0.62, 0.34), 2.2)
	elif not friendly_firing:
		for t in _friendly_pd_turrets:
			var f: Node = t.get_node_or_null("MuzzleFlash")
			if f != null:
				f.visible = false
	if not enemy_firing:
		for t in _enemy_dd_pd_turrets:
			var f: Node = t.get_node_or_null("MuzzleFlash")
			if f != null:
				f.visible = false
		for t in _enemy_cl_pd_turrets:
			var f: Node = t.get_node_or_null("MuzzleFlash")
			if f != null:
				f.visible = false


func _fire_turret_burst(
	turrets: Array[Node3D],
	aim_zone: Vector3,
	tracer_color: Color,
	spread_radius: float = 1.6
) -> void:
	for turret in turrets:
		var jitter: Vector3 = Vector3(
			_vfx_rng.randf_range(-spread_radius, spread_radius),
			_vfx_rng.randf_range(-spread_radius * 0.75, spread_radius * 0.75),
			_vfx_rng.randf_range(-spread_radius, spread_radius)
		)
		var target_pt: Vector3 = aim_zone + jitter
		var turret_pos: Vector3 = turret.global_position
		var to_target: Vector3 = target_pt - turret_pos
		if to_target.length_squared() > 0.01:
			var dir: Vector3 = to_target.normalized()
			turret.rotation.y = atan2(-dir.z, dir.x)
		var flash: Node = turret.get_node_or_null("MuzzleFlash")
		var fire_now: bool = _vfx_rng.randf() < 0.72
		if flash != null:
			flash.visible = fire_now
		if fire_now:
			_spawn_railgun_tracer(turret_pos + Vector3(0.0, 0.06, 0.0), target_pt, tracer_color)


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
		if _vfx_rng.randf() < 0.45:
			_spawn_realistic_explosion(target, "PD_KILL", 0.72)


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
			if kind == "REACTOR_BREACH":
				var target_ship: Node3D = ev["hide_node"]
				_spawn_realistic_explosion(ev["pos"], "SHIP_DESTROY", ev["scale"])
				_spawn_ship_wreckage(ev["pos"], ev["scale"], ev["is_raider"], target_ship)
				if target_ship != null and is_instance_valid(target_ship):
					target_ship.visible = false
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
	var is_cm: bool = (style == "CM_INTERCEPT")
	var is_pd: bool = (style == "PD_KILL")
	var is_ship: bool = (style == "SHIP_DESTROY")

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
			var step_vec: Vector3 = fx["vel"] * delta
			node.position += step_vec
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
		var cm_count: int = int(salvo["counter_in_flight"])
		var strike_count: int = int(salvo["offensive_in_flight"]) + int(salvo["broadside_in_flight"])
		var has_enemy: bool = enemy_count > 0
		var has_cm: bool = cm_count > 0
		var has_strike: bool = strike_count > 0
		var has_friendly: bool = has_cm or has_strike
		var current_live_count: int = (
			enemy_count if _tracking_salvo_side == "ENEMY"
			else (cm_count if _tracking_salvo_side == "FRIENDLY_CM" else strike_count)
		)
		var need_new_shot: bool = (
			_tracking_salvo_timer <= 0.0
			or _tracked_lead_missile == null
			or not is_instance_valid(_tracked_lead_missile)
			or current_live_count != _tracking_salvo_count
		)
		if need_new_shot and (has_enemy or has_friendly):
			var next_side: String = ""
			if _tracking_salvo_timer > 0.0 and current_live_count > 0:
				# Live count changed mid-shot (e.g. a missile was intercepted): stay on same side with updated count
				next_side = _tracking_salvo_side
			elif _tracking_salvo_side == "ENEMY" and has_friendly:
				next_side = "FRIENDLY_CM" if has_cm else "FRIENDLY_STRIKE"
			elif _tracking_salvo_side.begins_with("FRIENDLY") and has_enemy:
				next_side = "ENEMY"
			elif has_friendly:
				next_side = "FRIENDLY_CM" if has_cm else "FRIENDLY_STRIKE"
			else:
				next_side = "ENEMY"
			_tracking_salvo_side = next_side
			_tracking_salvo_timer = 4.6
			_clear_tracking_missiles()
			var mid_x: float = 1200.0
			if next_side == "ENEMY":
				_tracking_salvo_count = enemy_count
				_tracked_lead_missile = _spawn_3d_missiles(
					Vector3(mid_x + 36.0, 0.0, 0.0),
					Vector3(mid_x - 80.0, 0.0, 0.0),
					"RAIDER",
					clampi(enemy_count, 1, 24),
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
	match _current_scene:
		DirectorScene.TASK_FORCE_CRUISE:
			target_pos = Vector3(0.0, 0.0, 0.0)
			desired_cam = Vector3(
				cos(_camera_orbit_angle) * 25.5,
				8.0 + sin(_camera_orbit_angle * 0.7) * 1.8,
				sin(_camera_orbit_angle) * 25.5
			)
		DirectorScene.SCREEN_MANEUVER:
			target_pos = Vector3(4.5, 0.0, 0.0)
			desired_cam = Vector3(23.0, 10.0, 19.0)
		DirectorScene.ENGINE_IGNITION:
			target_pos = Vector3(-2.5, 0.0, 0.0)
			desired_cam = Vector3(-17.5, 4.2, 10.5)
		DirectorScene.STRIKE_LAUNCH:
			var launch_ref: Vector3 = _warspite_node.position if _mission_state.forward_wing_defeated else _gallant_node.position
			target_pos = launch_ref + Vector3(6.0, 0.0, 0.0)
			desired_cam = launch_ref + Vector3(10.5, 4.2, 12.0)
		DirectorScene.STRIKE_IMPACT:
			target_pos = _enemy_cruiser_group.position if _strike_target_is_cruisers else _enemy_destroyer_group.position
			desired_cam = target_pos + (Vector3(-26.0, 8.0, 20.0) if _strike_target_is_cruisers else Vector3(-18.0, 6.5, 14.0))
		DirectorScene.CRUISER_LAUNCH:
			target_pos = _enemy_cruiser_group.position
			desired_cam = _enemy_cruiser_group.position + Vector3(-20.0, 5.5, 16.0)
		DirectorScene.CM_LAUNCH:
			target_pos = _spitfire_node.position + Vector3(6.0, 0.0, 0.0)
			desired_cam = _spitfire_node.position + Vector3(7.5, 3.2, -9.0)
		DirectorScene.CM_INTERCEPT:
			target_pos = Vector3(1200.0, 1.0, 0.0)
			desired_cam = Vector3(1182.0, 7.5, 19.0)
		DirectorScene.PD_ENGAGEMENT:
			if _pd_target_missile != null and is_instance_valid(_pd_target_missile):
				# Tight cinematic telephoto close-up zoomed into the incoming missile & converging PDC streams!
				var focus_pt: Vector3 = _pd_target_missile.global_position
				target_pos = focus_pt
				desired_cam = focus_pt + Vector3(-5.8, 1.9, 5.4)
			elif _warspite_impact_timer > 0.0:
				# Dramatic flank shot framing RANS Warspite taking incoming Raider missile hits!
				target_pos = Vector3(1.5, 0.4, 0.0)
				desired_cam = Vector3(16.0, 6.5, signf(_warspite_impact_side_z) * 16.5)
			else:
				target_pos = Vector3(6.0, 0.5, 0.0)
				desired_cam = Vector3(14.0, 4.8, 14.0)
		DirectorScene.MISSILES_IN_FLIGHT:
			if _tracked_lead_missile != null and is_instance_valid(_tracked_lead_missile):
				var mp: Vector3 = _tracked_lead_missile.position
				target_pos = mp
				# Scale chase distance slightly for larger salvos so every missile fits in frame
				var zoom_scale: float = 1.0 + clampf(float(_tracking_salvo_count - 1) * 0.14, 0.0, 1.35)
				var side_x: float = (-7.0 if _tracking_salvo_side == "ENEMY" else 7.0) * zoom_scale
				desired_cam = mp + Vector3(side_x, 2.5 * zoom_scale, 6.0 * zoom_scale)
			else:
				target_pos = Vector3(1200.0, 0.0, 0.0)
				desired_cam = Vector3(1192.0, 4.0, 12.0)
		DirectorScene.ORBITAL_APPROACH:
			# Sweeping diplomatic orbital majesty shot looking past TG 14.2 over Caledon Prime's sunlit horizon!
			target_pos = Vector3(16.0, -6.0, -8.0)
			desired_cam = Vector3(
				-21.0 + sin(_camera_orbit_angle * 0.35) * 4.0,
				9.0 + cos(_camera_orbit_angle * 0.25) * 1.5,
				22.0 + cos(_camera_orbit_angle * 0.35) * 3.0
			)
		DirectorScene.MARINE_BOARDING:
			# Tight cinematic docking shot watching RANS Talon-1 clamp onto the surrendered Vaelor Hegemony cruiser!
			var dock_world: Vector3 = _enemy_cruiser_group.position + Vector3(-1.2, 4.3, -10.5)
			var shuttle_world: Vector3 = _marine_shuttle_node.global_position if is_instance_valid(_marine_shuttle_node) else dock_world
			target_pos = shuttle_world.lerp(dock_world, 0.55)
			desired_cam = dock_world + Vector3(-12.5 + sin(_camera_orbit_angle * 0.4) * 3.5, 6.2, -11.5)

	_camera.far = 1200.0 if _current_scene == DirectorScene.ORBITAL_APPROACH else 900.0

	# Dynamic telephoto zoom during close-up PD missile kills & missile chase shots
	var desired_fov: float = (
		36.0 if (_current_scene == DirectorScene.PD_ENGAGEMENT and _pd_target_missile != null and is_instance_valid(_pd_target_missile))
		else (42.0 if _current_scene == DirectorScene.MISSILES_IN_FLIGHT else 50.0)
	)
	_camera.fov = lerpf(_camera.fov, desired_fov, minf(1.0, delta * 4.0))

	# Instant optical-drone cut when jumping between distant star-system sectors or new tracking shots
	if _camera.position.distance_to(desired_cam) > 45.0:
		_camera.position = desired_cam
	else:
		_camera.position = _camera.position.lerp(desired_cam, minf(1.0, delta * 5.0))
	_camera.look_at(target_pos, Vector3.UP)
	if is_instance_valid(_starfield_node):
		_starfield_node.position = _camera.position


func _update_hud_labels() -> void:
	match _current_scene:
		DirectorScene.TASK_FORCE_CRUISE:
			_hud_scene_label.text = "TASK GROUP 14.2 — CRUISE FORMATION"
			_hud_detail_label.text = "RANS Warspite (Style C) escorted by shark-mouth destroyers Spitfire & Gallant."
		DirectorScene.SCREEN_MANEUVER:
			_hud_scene_label.text = "ESCORT SCREEN — MOVING TO STATION"
			_hud_detail_label.text = "RANS Spitfire and RANS Gallant accelerating ahead to form the PD defense screen."
		DirectorScene.ENGINE_IGNITION:
			_hud_scene_label.text = "MAIN DRIVES IGNITED — " + _mission_state.get_intercept_course_name()
			_hud_detail_label.text = "Task Group 14.2 lighting plasma drives along the Astrogator's plotted course."
		DirectorScene.STRIKE_LAUNCH:
			if _mission_state.forward_wing_defeated:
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
			var b_state: String = _mission_state.get_boarding_status_name()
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
