extends RefCounted

static var _missile_glb_cache: Dictionary = {}
static var _turret_glb_cache: Dictionary = {}
static var _ship_glb_cache: Dictionary = {}
static var _marines_stencil_tex: ImageTexture = null


static func clear_caches() -> void:
	for cache in [_missile_glb_cache, _turret_glb_cache, _ship_glb_cache]:
		for k in cache:
			var v = cache[k]
			if v is Node and is_instance_valid(v):
				v.free()
		cache.clear()

# Procedural high-detail faceted 3D warship builder for Aegis of the Starlight:
# - Republic Light Cruiser (Style C: RANS Warspite)
# - Republic Escort Destroyer (Style C + Shark-Mouth bow: RANS Spitfire & Gallant)
# - Unidentified Raider Light Cruiser (Charcoal/Crimson split-prow)
# - Unidentified Raider Fast-Attack Destroyer (Dagger-nose + forward blades + PD railguns)

const EXHAUST_SHADER_CODE: String = """
shader_type spatial;
render_mode blend_add, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 core_color : source_color = vec4(0.85, 0.96, 1.0, 1.0);
uniform vec4 outer_color : source_color = vec4(0.18, 0.72, 1.0, 0.85);
uniform float burn_intensity : hint_range(0.2, 3.0) = 1.0;

void fragment() {
	float v = UV.y; // 0 at nozzle, 1 at plume tip
	float flicker = 0.88 + 0.12 * sin(TIME * 34.0 + v * 16.0) * cos(TIME * 21.0 - v * 9.0);
	float axial_fade = pow(clamp(1.0 - v, 0.0, 1.0), 1.35);
	float fresnel = pow(abs(dot(NORMAL, VIEW)), 0.7);
	float shock = 0.78 + 0.22 * sin(v * 28.0 - TIME * 42.0);
	float core_mask = smoothstep(0.45, 0.0, v) * fresnel;
	vec3 col = mix(outer_color.rgb, core_color.rgb, core_mask) * (1.2 + burn_intensity * 0.9) * flicker * shock;
	float alpha = clamp(axial_fade * fresnel * outer_color.a * (0.55 + 0.45 * burn_intensity), 0.0, 1.0);
	ALBEDO = col;
	ALPHA = alpha;
}
"""

const SIDEWALL_SHADER_CODE: String = """
shader_type spatial;
render_mode blend_add, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 shield_color : source_color = vec4(0.22, 0.82, 1.0, 0.45);
uniform float impact_pulse : hint_range(0.0, 2.0) = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ellip = smoothstep(1.0, 0.35, r);
	float ripple = 0.5 + 0.5 * sin(r * 22.0 - TIME * 14.0);
	float pulse = clamp(impact_pulse * 0.65, 0.0, 1.0);
	float alpha = clamp(ellip * (0.28 + 0.52 * ripple) * pulse, 0.0, 0.80);
	ALBEDO = shield_color.rgb * (1.2 + impact_pulse * 1.4);
	ALPHA = alpha;
}
"""


static func build_republic_battleship(hull_number: String = "BB-01") -> Dictionary:
	# RANS Tempest-class Strike Battleship (BB) — Manta-wedge capital hull + heavy quad-barrel PDS turrets
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/republic_battleship.glb",
		34.0,
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.18, 0.74, 1.0, 0.92),
		Color(0.45, 0.95, 1.0),
		true,
		[
			Vector3(-16.8, 1.05, -2.6),
			Vector3(-16.8, 1.05, 2.6),
			Vector3(-16.8, -1.15, -2.6),
			Vector3(-16.8, -1.15, 2.6),
			Vector3(-16.8, -0.05, -3.7),
			Vector3(-16.8, -0.05, 3.7)
		],
		0.52,
		hull_number,
		false,
		[
			Vector2(4.0, -2.5),
			Vector2(4.0, 2.5),
			Vector2(-6.2, -6.5),
			Vector2(-6.2, 6.5)
		],
		false,
		false,
		0.88,
		true,
		90.0
	)
	if not glb_result.is_empty():
		return glb_result
	return build_republic_cruiser(hull_number)


static func build_republic_dauntless(hull_number: String = "BC-22") -> Dictionary:
	# RANS Dauntless-class Fast Battlecruiser (BC-22) — Blade-hull high-G striker with triple-tiered broadside tube banks;
	# hardwired dorsal cannons flattened and replaced by live animated heavy Republic PDS turrets on the exact hardpoints
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/rans_dauntless.glb",
		26.5,
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.18, 0.74, 1.0, 0.92),
		Color(0.45, 0.95, 1.0),
		true,
		[
			Vector3(-13.18, 1.02, -5.88),
			Vector3(-13.18, 1.02, 5.88),
			Vector3(-13.18, -1.75, -5.84),
			Vector3(-13.18, -1.75, 5.84),
			Vector3(-13.08, -0.31, -1.02),
			Vector3(-13.08, -0.31, 1.02)
		],
		0.62,
		hull_number,
		false,
		[
			Vector2(1.6, 0.0),
			Vector2(-0.4, -1.05),
			Vector2(-0.4, 1.05),
			Vector2(-2.4, -1.20),
			Vector2(-2.4, 1.20)
		],
		false,
		false,
		0.56,
		true,
		180.0,
		"",
		[
			{"x": 1.6, "z": 0.0, "r": 0.85, "y": 0.88},
			{"x": -0.4, "z": -1.05, "r": 0.80, "y": 0.98},
			{"x": -0.4, "z": 1.05, "r": 0.80, "y": 0.98},
			{"x": -2.4, "z": -1.20, "r": 0.80, "y": 0.98},
			{"x": -2.4, "z": 1.20, "r": 0.80, "y": 0.98}
		]
	)
	if not glb_result.is_empty():
		return glb_result
	return build_republic_battlecruiser(hull_number)


static func build_republic_lha(hull_number: String = "LHA-01") -> Dictionary:
	# RANS Centurion-class Marine Landing Ship Carrier (LHA) — 42u capital assault carrier (16x dropship length),
	# calibrated quad stern plumes, baked Meshy turrets flattened and replaced by 4 animated heavy Republic PDS turrets
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/rans_lha_centurion.glb",
		42.0,
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.18, 0.74, 1.0, 0.92),
		Color(0.45, 0.95, 1.0),
		true,
		[
			Vector3(-20.95, -1.32, -4.50),
			Vector3(-20.95, -1.32, 4.50),
			Vector3(-20.95, -4.85, -4.45),
			Vector3(-20.95, -4.85, 4.45)
		],
		0.95,
		hull_number,
		false,
		[
			Vector2(5.0, -7.0),
			Vector2(5.0, 7.0),
			Vector2(-8.5, -7.0),
			Vector2(-8.5, 7.0)
		],
		false,
		false,
		0.95,
		true,
		180.0,
		"",
		[
			{"x": 5.0, "z": -7.0, "r": 2.8, "y": -1.25},
			{"x": 5.0, "z": 7.0, "r": 2.8, "y": -1.25},
			{"x": -8.5, "z": -7.0, "r": 2.8, "y": -1.25},
			{"x": -8.5, "z": 7.0, "r": 2.8, "y": -1.25}
		]
	)
	if not glb_result.is_empty():
		return glb_result
	return build_republic_battlecruiser(hull_number)


static func build_republic_dropship() -> Dictionary:
	# Alcyone Marine Atmospheric Assault Dropship — 2.6u armored lander sized to fit inside Centurion LHA flank bays
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/rans_marine_dropship.glb",
		2.6,
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.22, 0.78, 1.0, 0.94),
		Color(0.45, 0.95, 1.0),
		false,
		[
			Vector3(-1.28, 0.21, -0.30),
			Vector3(-1.28, 0.21, 0.30)
		],
		0.11,
		"",
		false,
		[],
		true,
		false,
		0.0,
		false,
		180.0
	)
	if not glb_result.is_empty():
		_apply_marines_decals_dropship(glb_result["root"])
		return glb_result
	return build_marine_boarding_shuttle()


static func build_republic_lac() -> Dictionary:
	# Kestrel-class Republic Light Attack Craft (LAC) — 4.6u gunboat; baked dorsal cannon flattened & replaced with live Republic PDS turret
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/rans_lac_kestrel.glb",
		4.6,
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.20, 0.76, 1.0, 0.95),
		Color(0.45, 0.95, 1.0),
		false,
		[
			Vector3(-2.26, 0.02, -0.50),
			Vector3(-2.26, 0.02, 0.50)
		],
		0.22,
		"",
		false,
		[
			Vector2(-0.22, 0.0)
		],
		false,
		false,
		0.30,
		false,
		180.0,
		"",
		[
			{"x": -0.22, "z": 0.0, "r": 0.62, "y": 0.37}
		]
	)
	if not glb_result.is_empty():
		_apply_marines_decals_lac(glb_result["root"])
		return glb_result
	return build_republic_destroyer("LAC")


static func build_republic_battlecruiser(hull_number: String = "BC-04") -> Dictionary:
	# RANS Aegis-class Battlecruiser (BC) — Split-prow broadside citadel + heavy quad-barrel PDS turrets
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/republic_battlecruiser.glb",
		25.0,
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.18, 0.74, 1.0, 0.92),
		Color(0.45, 0.95, 1.0),
		true,
		[
			Vector3(-11.3, 0.05, -4.15),
			Vector3(-11.3, 0.05, 4.15),
			Vector3(-12.2, 0.55, -1.45),
			Vector3(-12.2, 0.55, 1.45),
			Vector3(-12.2, -0.55, -1.45),
			Vector3(-12.2, -0.55, 1.45)
		],
		0.44,
		hull_number,
		false,
		[
			Vector2(5.6, -2.05),
			Vector2(5.6, 2.05),
			Vector2(0.85, -2.10),
			Vector2(0.85, 2.10)
		],
		false,
		false,
		0.72,
		true,
		90.0
	)
	if not glb_result.is_empty():
		# Seal hollow dorsal ribcage & flanking bridge-bay cutouts (x=-4, z=±2) with a recessed armored inner bulkhead core
		var root_bc: Node3D = glb_result["root"] as Node3D
		if root_bc != null:
			var core_mat: StandardMaterial3D = _make_metal_mat(Color(0.11, 0.14, 0.19), 0.72, 0.42)
			var inner_core: MeshInstance3D = MeshInstance3D.new()
			var core_box: BoxMesh = BoxMesh.new()
			core_box.size = Vector3(8.6, 1.40, 4.8)
			core_box.material = core_mat
			inner_core.mesh = core_box
			inner_core.position = Vector3(-6.1, 0.25, 0.0)
			root_bc.add_child(inner_core)
		return glb_result
	return build_republic_cruiser(hull_number)


static func build_republic_cruiser(hull_number: String = "CL-14") -> Dictionary:
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/warspite.glb",
		18.5,
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.18, 0.74, 1.0, 0.92),
		Color(0.45, 0.95, 1.0),
		true,
		[
			Vector3(-7.95, 0.20, -2.42),
			Vector3(-7.95, 0.20, 2.42),
			Vector3(-7.98, -0.55, -2.82),
			Vector3(-7.98, -0.55, 2.82)
		],
		0.36,
		hull_number,
		false,
		[
			Vector2(5.1, 0.0),
			Vector2(0.4, -1.15),
			Vector2(0.4, 1.15),
			Vector2(-2.5, -1.25),
			Vector2(-2.5, 1.25)
		]
	)
	if not glb_result.is_empty():
		return glb_result

	var root: Node3D = Node3D.new()
	var hull_mat: StandardMaterial3D = _make_metal_mat(Color(0.24, 0.29, 0.36), 0.65, 0.32)
	var trim_mat: StandardMaterial3D = _make_metal_mat(Color(0.55, 0.63, 0.72), 0.72, 0.26)
	var dark_mat: StandardMaterial3D = _make_metal_mat(Color(0.11, 0.14, 0.19), 0.55, 0.45)
	var glow_mat: StandardMaterial3D = _make_emissive_mat(Color(0.25, 0.88, 1.0), 3.0)
	var win_mat: StandardMaterial3D = _make_emissive_mat(Color(0.75, 0.94, 1.0), 2.2)

	# Main sculpted faceted stealth-wedge hull (+X bow, -X broad stern)
	var main_hull: MeshInstance3D = MeshInstance3D.new()
	main_hull.mesh = _build_faceted_wedge_hull(
		[
			{"x": 6.4, "w": 0.14, "h_top": 0.10, "h_bot": 0.08},
			{"x": 4.2, "w": 0.95, "h_top": 0.42, "h_bot": 0.36},
			{"x": 1.2, "w": 1.65, "h_top": 0.68, "h_bot": 0.55},
			{"x": -2.4, "w": 2.05, "h_top": 0.74, "h_bot": 0.62},
			{"x": -4.6, "w": 2.35, "h_top": 0.68, "h_bot": 0.58},
			{"x": -5.4, "w": 1.95, "h_top": 0.52, "h_bot": 0.48}
		],
		hull_mat
	)
	root.add_child(main_hull)

	# Flared stealth twin-wing stern nacelles
	for z_sign in [-1.0, 1.0]:
		var wing: MeshInstance3D = _add_box(
			root, Vector3(3.4, 0.34, 1.65), Vector3(-3.3, 0.02, z_sign * 2.25), trim_mat
		)
		wing.rotation_degrees = Vector3(0.0, z_sign * -14.0, z_sign * -6.0)
		_add_box(root, Vector3(2.8, 0.08, 0.14), Vector3(-3.2, 0.22, z_sign * 2.3), glow_mat)

	# Recessed dorsal VLS missile deck + cyan trim strips
	_add_box(root, Vector3(3.6, 0.14, 1.25), Vector3(1.1, 0.68, 0.0), dark_mat)
	for i in range(6):
		for z_off in [-0.34, 0.34]:
			_add_box(root, Vector3(0.36, 0.08, 0.28), Vector3(2.4 - float(i) * 0.52, 0.76, z_off), trim_mat)
	for z_sign in [-1.0, 1.0]:
		_add_box(root, Vector3(7.4, 0.09, 0.09), Vector3(-0.4, 0.44, z_sign * 1.45), glow_mat)

	# Swept-back tiered bridge superstructure with lit viewports & sensor mast
	var bridge_base: MeshInstance3D = _add_box(root, Vector3(2.6, 0.68, 1.25), Vector3(-1.8, 0.98, 0.0), hull_mat)
	bridge_base.rotation_degrees = Vector3(0.0, 0.0, 8.0)
	var bridge_top: MeshInstance3D = _add_box(root, Vector3(1.5, 0.52, 0.85), Vector3(-2.2, 1.48, 0.0), trim_mat)
	bridge_top.rotation_degrees = Vector3(0.0, 0.0, 10.0)
	_add_box(root, Vector3(0.12, 0.14, 0.72), Vector3(-1.44, 1.56, 0.0), win_mat)
	_add_box(root, Vector3(0.08, 1.35, 0.08), Vector3(-2.6, 2.25, 0.0), trim_mat)
	_add_box(root, Vector3(0.06, 0.06, 0.65), Vector3(-2.6, 2.65, 0.0), glow_mat)

	# Republic Star-Aegis insignia & hull ID number (dorsal deck + port/starboard flanks)
	_apply_republic_hull_markings(
		root,
		hull_number,
		Vector3(3.15, 0.56, 0.0),
		Vector2(1.85, 0.68),
		Vector3(0.4, 0.14, 1.88),
		Vector2(2.4, 0.72)
	)

	# 4 articulated PD railgun turrets
	var pd_turrets: Array[Node3D] = []
	var turret_mounts: Array[Vector3] = [
		Vector3(3.1, 0.62, -0.78),
		Vector3(3.1, 0.62, 0.78),
		Vector3(-0.6, 0.78, -1.35),
		Vector3(-0.6, 0.78, 1.35)
	]
	for mount in turret_mounts:
		pd_turrets.append(_create_pd_railgun_turret(root, mount, trim_mat, dark_mat, Color(0.45, 0.95, 1.0)))

	# 4 main glowing cyan plasma engine bells + animated exhaust flare cones
	var plumes: Array[Node3D] = []
	var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.18, 0.74, 1.0, 0.92)
	)
	var nozzle_positions: Array[Vector3] = [
		Vector3(-5.4, 0.18, -1.05),
		Vector3(-5.4, 0.18, 1.05),
		Vector3(-5.2, -0.05, -2.35),
		Vector3(-5.2, -0.05, 2.35)
	]
	for n_pos in nozzle_positions:
		plumes.append(_add_engine_bell_and_plume(root, n_pos, 0.44, 5.2, dark_mat, glow_mat, exhaust_mat))

	return {
		"root": root,
		"plumes": plumes,
		"exhaust_mat": exhaust_mat,
		"pd_turrets": pd_turrets
	}


static func build_republic_destroyer(hull_number: String = "DD-42") -> Dictionary:
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/republic_destroyer.glb",
		6.2,
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.22, 0.82, 1.0, 0.92),
		Color(0.45, 0.95, 1.0),
		false,
		[
			Vector3(-3.04, -0.19, -0.58),
			Vector3(-3.04, -0.19, 0.58),
			Vector3(-3.04, -0.60, -0.58),
			Vector3(-3.04, -0.60, 0.58)
		],
		0.17,
		hull_number,
		false,
		[
			Vector2(1.45, 0.0),
			Vector2(-0.45, 0.0)
		]
	)
	if not glb_result.is_empty():
		return glb_result

	var root: Node3D = Node3D.new()
	var hull_mat: StandardMaterial3D = _make_metal_mat(Color(0.26, 0.31, 0.39), 0.62, 0.34)
	var trim_mat: StandardMaterial3D = _make_metal_mat(Color(0.58, 0.66, 0.76), 0.70, 0.28)
	var dark_mat: StandardMaterial3D = _make_metal_mat(Color(0.11, 0.14, 0.19), 0.55, 0.45)
	var glow_mat: StandardMaterial3D = _make_emissive_mat(Color(0.30, 0.92, 1.0), 3.0)
	var win_mat: StandardMaterial3D = _make_emissive_mat(Color(0.78, 0.95, 1.0), 2.2)

	# Sleek, fuller-prow stealth destroyer hull (+X bow, -X stern)
	var main_hull: MeshInstance3D = MeshInstance3D.new()
	main_hull.mesh = _build_faceted_wedge_hull(
		[
			{"x": 4.2, "w": 0.16, "h_top": 0.14, "h_bot": 0.12},
			{"x": 2.4, "w": 0.72, "h_top": 0.42, "h_bot": 0.36},
			{"x": 0.4, "w": 1.08, "h_top": 0.48, "h_bot": 0.42},
			{"x": -2.2, "w": 1.32, "h_top": 0.52, "h_bot": 0.44},
			{"x": -3.4, "w": 1.18, "h_top": 0.40, "h_bot": 0.36}
		],
		hull_mat
	)
	root.add_child(main_hull)

	# Predatory SHARK-MOUTH nose art plates on port & starboard forward bow cheeks!
	var shark_tex: ImageTexture = _create_shark_mouth_texture()
	var shark_mat: StandardMaterial3D = StandardMaterial3D.new()
	shark_mat.albedo_texture = shark_tex
	shark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shark_mat.roughness = 0.42
	shark_mat.metallic = 0.25
	shark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for z_sign in [-1.0, 1.0]:
		var plate: MeshInstance3D = MeshInstance3D.new()
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(2.15, 0.62)
		quad.material = shark_mat
		plate.mesh = quad
		plate.position = Vector3(2.85, 0.0, z_sign * 0.62)
		plate.rotation_degrees = Vector3(0.0, z_sign * 18.0 if z_sign > 0.0 else 180.0 - 18.0, 0.0)
		root.add_child(plate)

	# Flared twin-wing stern stabilizers
	for z_sign in [-1.0, 1.0]:
		var wing: MeshInstance3D = _add_box(
			root, Vector3(2.1, 0.22, 1.25), Vector3(-2.2, 0.0, z_sign * 1.45), trim_mat
		)
		wing.rotation_degrees = Vector3(0.0, z_sign * -18.0, z_sign * -8.0)
		_add_box(root, Vector3(1.7, 0.06, 0.10), Vector3(-2.2, 0.14, z_sign * 1.5), glow_mat)

	# Dorsal VLS counter-missile deck
	_add_box(root, Vector3(1.8, 0.12, 0.78), Vector3(0.7, 0.48, 0.0), dark_mat)

	# Compact swept-back bridge + tall sensor mast
	var bridge: MeshInstance3D = _add_box(root, Vector3(1.45, 0.48, 0.72), Vector3(-1.1, 0.72, 0.0), trim_mat)
	bridge.rotation_degrees = Vector3(0.0, 0.0, 12.0)
	_add_box(root, Vector3(0.08, 0.11, 0.54), Vector3(-0.36, 0.78, 0.0), win_mat)
	_add_box(root, Vector3(0.06, 1.15, 0.06), Vector3(-1.45, 1.45, 0.0), trim_mat)
	_add_box(root, Vector3(0.05, 0.05, 0.48), Vector3(-1.45, 1.82, 0.0), glow_mat)

	# Republic Star-Aegis insignia & hull ID number (dorsal deck + aft flanks behind shark mouth)
	_apply_republic_hull_markings(
		root,
		hull_number,
		Vector3(-0.35, 0.52, 0.0),
		Vector2(1.35, 0.50),
		Vector3(-0.95, 0.08, 1.24),
		Vector2(1.75, 0.52)
	)

	# 2 articulated PD railgun turrets
	var pd_turrets: Array[Node3D] = []
	pd_turrets.append(_create_pd_railgun_turret(root, Vector3(1.7, 0.50, 0.0), trim_mat, dark_mat, Color(0.45, 0.95, 1.0)))
	pd_turrets.append(_create_pd_railgun_turret(root, Vector3(-0.3, 0.56, 0.0), trim_mat, dark_mat, Color(0.45, 0.95, 1.0)))

	# 2 large glowing cyan plasma thrusters
	var plumes: Array[Node3D] = []
	var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.22, 0.82, 1.0, 0.92)
	)
	for z_sign in [-1.0, 1.0]:
		plumes.append(_add_engine_bell_and_plume(root, Vector3(-3.4, 0.0, z_sign * 0.78), 0.34, 3.8, dark_mat, glow_mat, exhaust_mat))

	return {
		"root": root,
		"plumes": plumes,
		"exhaust_mat": exhaust_mat,
		"pd_turrets": pd_turrets
	}


static func build_republic_frigate(hull_number: String = "FF-19") -> Dictionary:
	# RANS Spectre (FF-19) — Battle-worn Republic Scout Frigate & EW Picket
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/rans_spectre.glb",
		5.2,
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.20, 0.85, 1.0, 0.92),
		Color(0.45, 0.95, 1.0),
		false,
		[
			Vector3(-2.56, -0.04, -0.90),
			Vector3(-2.56, -0.04, 0.90),
			Vector3(-2.32, -0.18, -1.30),
			Vector3(-2.32, -0.18, 1.30)
		],
		0.14,
		hull_number,
		false,
		[
			Vector2(1.05, 0.0),
			Vector2(-0.15, 0.0)
		],
		false,
		false,
		0.22
	)
	if not glb_result.is_empty():
		return glb_result

	# Procedural fallback if GLB is unavailable
	var root: Node3D = Node3D.new()
	var hull_mat: StandardMaterial3D = _make_metal_mat(Color(0.24, 0.29, 0.36), 0.60, 0.42)
	var trim_mat: StandardMaterial3D = _make_metal_mat(Color(0.50, 0.56, 0.64), 0.65, 0.36)
	var dark_mat: StandardMaterial3D = _make_metal_mat(Color(0.11, 0.14, 0.19), 0.55, 0.48)
	var glow_mat: StandardMaterial3D = _make_emissive_mat(Color(0.28, 0.92, 1.0), 3.0)

	var main_hull: MeshInstance3D = MeshInstance3D.new()
	main_hull.mesh = _build_faceted_wedge_hull(
		[
			{"x": 2.6, "w": 0.10, "h_top": 0.08, "h_bot": 0.06},
			{"x": 1.1, "w": 0.55, "h_top": 0.26, "h_bot": 0.22},
			{"x": -0.8, "w": 0.92, "h_top": 0.34, "h_bot": 0.28},
			{"x": -2.4, "w": 1.18, "h_top": 0.30, "h_bot": 0.24}
		],
		hull_mat
	)
	root.add_child(main_hull)

	# Twin cyan EW sensor domes
	for z_sign in [-1.0, 1.0]:
		var dome: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.24
		sm.height = 0.32
		sm.material = glow_mat
		dome.mesh = sm
		dome.position = Vector3(-0.95, 0.34, z_sign * 0.44)
		root.add_child(dome)

	var pd_turrets: Array[Node3D] = []
	pd_turrets.append(_create_pd_railgun_turret(root, Vector3(1.05, 0.30, 0.0), trim_mat, dark_mat, Color(0.45, 0.95, 1.0)))
	pd_turrets.append(_create_pd_railgun_turret(root, Vector3(-0.15, 0.36, 0.0), trim_mat, dark_mat, Color(0.45, 0.95, 1.0)))

	var plumes: Array[Node3D] = []
	var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.20, 0.85, 1.0, 0.92)
	)
	for z_sign in [-1.0, 1.0]:
		plumes.append(_add_engine_bell_and_plume(root, Vector3(-2.45, 0.0, z_sign * 0.48), 0.22, 2.8, dark_mat, glow_mat, exhaust_mat))

	return {
		"root": root,
		"plumes": plumes,
		"exhaust_mat": exhaust_mat,
		"pd_turrets": pd_turrets
	}


static func build_ods_ironwatch() -> Dictionary:
	# Veridian Free Republic / Alcyone Mandate — ODS Ironwatch (Aegis Star-Fort Orbital Defense Bastion)
	# Scaled to 105.0 units (~4.2x the 25.0-unit Aegis Battlecruiser) so it towers over capital ships.
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/ods_ironwatch.glb",
		105.0,
		Color(0.82, 0.98, 1.0, 1.0),
		Color(0.22, 0.84, 0.72, 0.90),
		Color(0.32, 0.94, 0.82),
		true,
		[],
		0.0,
		"",
		false,
		[
			Vector2(12.0, -12.0),
			Vector2(12.0, 12.0),
			Vector2(-12.0, -12.0),
			Vector2(-12.0, 12.0),
			Vector2(38.0, 0.0),
			Vector2(-38.0, 0.0),
			Vector2(0.0, 38.0),
			Vector2(0.0, -38.0)
		],
		false,
		true,
		1.45,
		true
	)
	if not glb_result.is_empty():
		var st_root: Node3D = glb_result["root"] as Node3D
		var beacon_light: OmniLight3D = OmniLight3D.new()
		beacon_light.light_color = Color(0.26, 0.92, 0.78)
		beacon_light.light_energy = 2.4
		beacon_light.omni_range = 96.0
		beacon_light.position = Vector3(0.0, 26.0, 0.0)
		st_root.add_child(beacon_light)
		return glb_result
	return build_anvil_station()


static func build_gate_bastion_construction() -> Dictionary:
	# Vaelor Hegemony Orbital Defense Fortress under construction at Veridian's New Geneva Jump Gate.
	# Hybrid: PBR ods_ironwatch.glb core tinted for Vaelor + procedural construction trusses, gantries, hazard strobes & welding arcs.
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/ods_ironwatch.glb",
		28.0,
		Color(1.0, 0.58, 0.28, 1.0),
		Color(1.0, 0.24, 0.10, 0.90),
		Color(1.0, 0.38, 0.18),
		true,
		[],
		0.0,
		"",
		false,
		[
			Vector2(11.0, 0.0),
			Vector2(-11.0, 0.0),
			Vector2(0.0, 11.0),
			Vector2(0.0, -11.0),
			Vector2(3.2, -3.2),
			Vector2(3.2, 3.2),
			Vector2(-3.2, -3.2),
			Vector2(-3.2, 3.2)
		],
		false,
		true,
		0.72,
		true
	)
	if glb_result.is_empty():
		return build_anvil_station()

	var st_root: Node3D = glb_result["root"] as Node3D
	var rig: Node3D = Node3D.new()
	rig.name = "ConstructionScaffolding"
	st_root.add_child(rig)

	# Dark industrial girder steel + hazard yellow-amber struts
	var girder_mat: StandardMaterial3D = StandardMaterial3D.new()
	girder_mat.albedo_color = Color(0.18, 0.20, 0.23)
	girder_mat.metallic = 0.78
	girder_mat.roughness = 0.42

	var hazard_mat: StandardMaterial3D = StandardMaterial3D.new()
	hazard_mat.albedo_color = Color(0.86, 0.56, 0.12)
	hazard_mat.metallic = 0.35
	hazard_mat.roughness = 0.45

	var beacon_mat: StandardMaterial3D = StandardMaterial3D.new()
	beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon_mat.albedo_color = Color(1.0, 0.62, 0.12)
	beacon_mat.emission_enabled = true
	beacon_mat.emission = Color(1.0, 0.55, 0.08)
	beacon_mat.emission_energy_multiplier = 4.2

	var weld_mat: StandardMaterial3D = StandardMaterial3D.new()
	weld_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	weld_mat.albedo_color = Color(0.75, 0.94, 1.0)
	weld_mat.emission_enabled = true
	weld_mat.emission = Color(0.45, 0.85, 1.0)
	weld_mat.emission_energy_multiplier = 7.5

	# 1. Six radial construction gantry towers around the unfinished perimeter (with an open unbuilt gap on one side)
	var tower_angles: Array[float] = [0.15, 1.15, 2.15, 3.25, 4.35, 5.25]
	var ring_r: float = 13.8
	var tower_mesh: BoxMesh = BoxMesh.new()
	tower_mesh.size = Vector3(0.42, 13.5, 0.42)
	tower_mesh.material = girder_mat
	var strut_mesh: BoxMesh = BoxMesh.new()
	strut_mesh.size = Vector3(0.24, 0.24, 5.4)
	strut_mesh.material = hazard_mat
	var beacon_mesh: SphereMesh = SphereMesh.new()
	beacon_mesh.radius = 0.32
	beacon_mesh.height = 0.64
	beacon_mesh.material = beacon_mat

	for ti in range(tower_angles.size()):
		var ang: float = tower_angles[ti]
		var tx: float = cos(ang) * ring_r
		var tz: float = sin(ang) * ring_r
		var t_node: MeshInstance3D = MeshInstance3D.new()
		t_node.mesh = tower_mesh
		t_node.position = Vector3(tx, 0.6, tz)
		rig.add_child(t_node)

		# Cantilevered crane boom reaching inward over the unfinished fortress deck
		if ti % 2 == 0:
			var boom: MeshInstance3D = MeshInstance3D.new()
			boom.mesh = strut_mesh
			boom.position = Vector3(tx * 0.82, 6.8, tz * 0.82)
			boom.look_at_from_position(boom.position, Vector3(0.0, 6.8, 0.0), Vector3.UP)
			rig.add_child(boom)

		# Amber hazard beacon atop each gantry
		var b_top: MeshInstance3D = MeshInstance3D.new()
		b_top.mesh = beacon_mesh
		b_top.position = Vector3(tx, 7.6, tz)
		rig.add_child(b_top)

	# 2. Partial unfinished structural ring girders connecting adjacent towers (leaving 2 open construction bays)
	for seg_i in [0, 1, 3, 4]:
		var a0: float = tower_angles[seg_i]
		var a1: float = tower_angles[(seg_i + 1) % tower_angles.size()]
		var p0: Vector3 = Vector3(cos(a0) * ring_r, 0.0, sin(a0) * ring_r)
		var p1: Vector3 = Vector3(cos(a1) * ring_r, 0.0, sin(a1) * ring_r)
		var seg_len: float = p0.distance_to(p1)
		var beam_m: BoxMesh = BoxMesh.new()
		beam_m.size = Vector3(0.28, 0.28, seg_len)
		beam_m.material = girder_mat
		for y_lvl in [-4.2, 5.2]:
			var bm: MeshInstance3D = MeshInstance3D.new()
			bm.mesh = beam_m
			var mid: Vector3 = (p0 + p1) * 0.5 + Vector3(0.0, y_lvl, 0.0)
			bm.look_at_from_position(mid, p1 + Vector3(0.0, y_lvl, 0.0), Vector3.UP)
			rig.add_child(bm)

	# 3. Three intense blue-white welding arc hotspots on unfinished hull seams
	var weld_mesh: SphereMesh = SphereMesh.new()
	weld_mesh.radius = 0.48
	weld_mesh.height = 0.96
	weld_mesh.material = weld_mat
	for wp in [Vector3(7.2, 2.4, 5.6), Vector3(-6.4, 3.1, -6.2), Vector3(2.8, -2.5, -8.1)]:
		var wn: MeshInstance3D = MeshInstance3D.new()
		wn.mesh = weld_mesh
		wn.position = wp
		rig.add_child(wn)
		var wl: OmniLight3D = OmniLight3D.new()
		wl.light_color = Color(0.45, 0.85, 1.0)
		wl.light_energy = 2.6
		wl.omni_range = 14.0
		wl.position = wp
		rig.add_child(wl)

	# Warm Vaelor industrial work-lamp illumination
	var work_light: OmniLight3D = OmniLight3D.new()
	work_light.light_color = Color(1.0, 0.52, 0.18)
	work_light.light_energy = 2.2
	work_light.omni_range = 34.0
	work_light.position = Vector3(0.0, 10.0, 0.0)
	rig.add_child(work_light)

	return glb_result


static func build_anvil_station() -> Dictionary:
	# Vaelor Hegemony Depot 09 — Anvil Station (Orbital Drydock & Munitions Depot)
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/anvil_station.glb",
		24.0,
		Color(1.0, 0.65, 0.35, 1.0),
		Color(1.0, 0.28, 0.10, 0.90),
		Color(1.0, 0.42, 0.22),
		true,
		[],
		0.0,
		"",
		false,
		[
			Vector2(5.8, -3.2),
			Vector2(5.8, 3.2),
			Vector2(0.2, -5.2),
			Vector2(0.2, 5.2),
			Vector2(-6.2, -3.0),
			Vector2(-6.2, 3.0)
		],
		false,
		true,
		0.62
	)
	if not glb_result.is_empty():
		var st_root: Node3D = glb_result["root"] as Node3D
		var beacon_light: OmniLight3D = OmniLight3D.new()
		beacon_light.light_color = Color(1.0, 0.38, 0.16)
		beacon_light.light_energy = 1.8
		beacon_light.omni_range = 22.0
		beacon_light.position = Vector3(0.0, 6.0, 0.0)
		st_root.add_child(beacon_light)
		return glb_result

	# Procedural fallback if GLB is unavailable
	var root: Node3D = Node3D.new()
	var hull_mat: StandardMaterial3D = _make_metal_mat(Color(0.16, 0.15, 0.17), 0.55, 0.48)
	var crimson_mat: StandardMaterial3D = _make_metal_mat(Color(0.42, 0.13, 0.13), 0.48, 0.44)
	var dark_mat: StandardMaterial3D = _make_metal_mat(Color(0.08, 0.08, 0.10), 0.50, 0.52)
	var glow_mat: StandardMaterial3D = _make_emissive_mat(Color(1.0, 0.34, 0.14), 3.0)

	_add_box(root, Vector3(20.0, 2.2, 12.0), Vector3.ZERO, hull_mat)
	for x_off in [-6.0, 6.0]:
		for z_off in [-4.5, 4.5]:
			_add_box(root, Vector3(4.2, 7.5, 4.2), Vector3(x_off, 1.2, z_off), dark_mat)
	_add_box(root, Vector3(14.0, 0.6, 1.2), Vector3(0.0, 5.4, 0.0), crimson_mat)
	_add_box(root, Vector3(13.6, 0.2, 0.3), Vector3(0.0, 5.8, 0.0), glow_mat)

	var pd_turrets: Array[Node3D] = []
	for mount in [
		Vector3(6.0, 5.1, -4.5),
		Vector3(6.0, 5.1, 4.5),
		Vector3(-6.0, 5.1, -4.5),
		Vector3(-6.0, 5.1, 4.5)
	]:
		pd_turrets.append(_create_pd_railgun_turret(root, mount, crimson_mat, dark_mat, Color(1.0, 0.42, 0.22)))

	return {
		"root": root,
		"plumes": [],
		"exhaust_mat": null,
		"pd_turrets": pd_turrets
	}


static func build_usfn_patrol_cruiser(hull_number: String = "CA-01") -> Dictionary:
	# USFN Concordia-class Patrol Cruiser (CA) — Sovereign Monolith + USFN quad-barrel PDS turrets
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/usfn_patrol_cruiser.glb",
		26.0,
		Color(0.96, 0.92, 0.72, 1.0),
		Color(0.95, 0.78, 0.34, 0.92),
		Color(1.0, 0.88, 0.48),
		true,
		[
			Vector3(-12.2, 0.85, -3.2),
			Vector3(-12.2, 0.85, 3.2),
			Vector3(-12.2, -0.85, -3.2),
			Vector3(-12.2, -0.85, 3.2)
		],
		0.46,
		hull_number,
		false,
		[
			Vector2(5.2, -2.4),
			Vector2(5.2, 2.4),
			Vector2(-2.0, -2.4),
			Vector2(-2.0, 2.4)
		],
		false,
		false,
		0.72,
		true,
		0.0,
		"res://assets/models/pd_turret_usfn.glb"
	)
	if not glb_result.is_empty():
		return glb_result
	return build_republic_battlecruiser(hull_number)


static func build_usfn_destroyer(hull_number: String = "DD-11") -> Dictionary:
	# USFN Valour-class Treaty Patrol Destroyer (DD) — Bastion Escort + USFN PDS turrets
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/usfn_destroyer.glb",
		14.5,
		Color(0.96, 0.92, 0.72, 1.0),
		Color(0.95, 0.78, 0.34, 0.92),
		Color(1.0, 0.88, 0.48),
		true,
		[
			Vector3(-6.8, 0.45, -1.8),
			Vector3(-6.8, 0.45, 1.8),
			Vector3(-6.8, -0.45, -1.8),
			Vector3(-6.8, -0.45, 1.8)
		],
		0.32,
		hull_number,
		false,
		[
			Vector2(2.6, -1.2),
			Vector2(2.6, 1.2)
		],
		false,
		false,
		0.52,
		true,
		0.0,
		"res://assets/models/pd_turret_usfn.glb"
	)
	if not glb_result.is_empty():
		return glb_result
	return build_republic_destroyer(hull_number)


static func build_usfn_fast_picket(hull_number: String = "PKT-07") -> Dictionary:
	# USFN Mercury-class Fast Diplomatic Courier (PKT) — Needle Dart (UNARMED, zero PDS turrets)
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/usfn_fast_picket.glb",
		13.0,
		Color(0.98, 0.95, 0.80, 1.0),
		Color(0.56, 0.88, 1.0, 0.95),
		Color(1.0, 0.88, 0.48),
		true,
		[
			Vector3(-6.2, 0.38, -1.05),
			Vector3(-6.2, 0.38, 1.05),
			Vector3(-6.2, -0.38, -1.05),
			Vector3(-6.2, -0.38, 1.05)
		],
		0.38,
		hull_number,
		false,
		[],
		true,
		false,
		0.0,
		false,
		0.0
	)
	if not glb_result.is_empty():
		return glb_result
	return build_republic_frigate(hull_number)


static func build_rans_fast_picket(hull_number: String = "PKT-04") -> Dictionary:
	# Republic of Alcyone Swift-class Diplomatic Fast Picket (PKT — Twin-Hull Catamaran, unarmed)
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/rans_fast_picket.glb",
		13.0,
		Color(0.86, 0.92, 0.98, 1.0),
		Color(0.32, 0.86, 1.0, 0.95),
		Color(0.36, 0.88, 1.0),
		true,
		[
			Vector3(-6.42, 0.40, -4.15),
			Vector3(-6.42, -0.44, -4.15),
			Vector3(-6.42, 0.40, 4.15),
			Vector3(-6.42, -0.44, 4.15)
		],
		0.36,
		hull_number,
		false,
		[],
		true,
		false,
		0.0,
		false,
		180.0
	)
	if not glb_result.is_empty():
		return glb_result
	return build_republic_frigate(hull_number)


static func build_tdf_lac() -> Dictionary:
	# Cinder Ash-Wasp Orbital Light Attack Craft (LAC — Industrial Stinger twin-boom striker)
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/tdf_lac.glb",
		5.8,
		Color(0.96, 0.84, 0.72, 1.0),
		Color(1.0, 0.56, 0.20, 0.95),
		Color(1.0, 0.62, 0.24),
		false,
		[
			Vector3(-2.78, -0.08, -0.99),
			Vector3(-2.78, -0.08, 0.99)
		],
		0.32,
		"",
		false,
		[],
		true,
		false,
		0.0,
		false,
		180.0
	)
	if not glb_result.is_empty():
		return glb_result
	return build_raider_destroyer()


static func build_talos_freighter() -> Dictionary:
	# Talos Confederacy Civilian Bulk Ore Freighter (Convoy Alpha — Unarmed Modular Spine Hauler)
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/talos_freighter.glb",
		48.0,
		Color(1.0, 0.92, 0.70, 1.0),
		Color(0.96, 0.56, 0.16, 0.88),
		Color(0.96, 0.72, 0.28),
		true,
		[
			Vector3(-23.8, 1.44, -4.39),
			Vector3(-23.8, 1.44, 4.39),
			Vector3(-23.8, -1.44, -4.39),
			Vector3(-23.8, -1.44, 4.39)
		],
		0.75,
		"",
		false,
		[],
		true
	)
	if not glb_result.is_empty():
		return glb_result

	var root: Node3D = Node3D.new()
	var spine_mat: StandardMaterial3D = _make_metal_mat(Color(0.58, 0.46, 0.22), 0.45, 0.55)
	var pod_mat: StandardMaterial3D = _make_metal_mat(Color(0.46, 0.26, 0.16), 0.35, 0.62)
	var dark_mat: StandardMaterial3D = _make_metal_mat(Color(0.14, 0.15, 0.17), 0.55, 0.50)
	var glow_mat: StandardMaterial3D = _make_emissive_mat(Color(1.0, 0.68, 0.22), 2.6)
	_add_box(root, Vector3(13.0, 1.1, 1.6), Vector3.ZERO, spine_mat)
	for x_off in [-3.2, 0.2, 3.6]:
		for z_sign in [-1.0, 1.0]:
			_add_box(root, Vector3(2.8, 1.8, 1.8), Vector3(x_off, 0.0, z_sign * 2.1), pod_mat)
	var plumes: Array[Node3D] = []
	var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(
		Color(1.0, 0.92, 0.70, 1.0),
		Color(0.96, 0.56, 0.16, 0.88)
	)
	for z_sign in [-1.0, 1.0]:
		plumes.append(_add_engine_bell_and_plume(root, Vector3(-6.8, 0.0, z_sign * 1.1), 0.38, 4.2, dark_mat, glow_mat, exhaust_mat))
	return {
		"root": root,
		"plumes": plumes,
		"exhaust_mat": exhaust_mat,
		"pd_turrets": []
	}


static func build_ksdf_corvette(hull_number: String = "KCV-07") -> Dictionary:
	# Kagura System Defense Force (KSDF) Twin-Hull Catamaran Escort Corvette (Convoy Beta)
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/ksdf_corvette.glb",
		5.8,
		Color(0.90, 1.0, 0.98, 1.0),
		Color(0.18, 0.92, 0.86, 0.92),
		Color(0.32, 0.96, 0.88),
		false,
		[
			Vector3(-2.86, 0.03, -1.00),
			Vector3(-2.86, 0.03, 1.00)
		],
		0.16,
		"",
		false,
		[
			Vector2(0.85, -0.82),
			Vector2(0.85, 0.82)
		],
		false,
		false,
		0.22
	)
	if not glb_result.is_empty():
		if not hull_number.is_empty():
			_apply_ksdf_glb_decals(glb_result["root"] as Node3D, hull_number)
		return glb_result

	var root: Node3D = Node3D.new()
	var hull_mat: StandardMaterial3D = _make_metal_mat(Color(0.84, 0.88, 0.90), 0.58, 0.28)
	var trim_mat: StandardMaterial3D = _make_metal_mat(Color(0.18, 0.34, 0.38), 0.65, 0.30)
	var dark_mat: StandardMaterial3D = _make_metal_mat(Color(0.12, 0.16, 0.20), 0.55, 0.42)
	var glow_mat: StandardMaterial3D = _make_emissive_mat(Color(0.22, 0.94, 0.88), 3.0)
	for z_sign in [-1.0, 1.0]:
		_add_box(root, Vector3(5.4, 0.42, 0.72), Vector3(0.0, 0.0, z_sign * 0.95), hull_mat)
	_add_box(root, Vector3(2.4, 0.58, 1.65), Vector3(-0.3, 0.16, 0.0), trim_mat)
	if not hull_number.is_empty():
		_apply_ksdf_glb_decals(root, hull_number)
	var pd_turrets: Array[Node3D] = []
	pd_turrets.append(_create_pd_railgun_turret(root, Vector3(0.85, 0.30, -0.82), hull_mat, dark_mat, Color(0.32, 0.96, 0.88)))
	pd_turrets.append(_create_pd_railgun_turret(root, Vector3(0.85, 0.30, 0.82), hull_mat, dark_mat, Color(0.32, 0.96, 0.88)))
	var plumes: Array[Node3D] = []
	var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(
		Color(0.90, 1.0, 0.98, 1.0),
		Color(0.18, 0.92, 0.86, 0.92)
	)
	for z_sign in [-1.0, 1.0]:
		plumes.append(_add_engine_bell_and_plume(root, Vector3(-2.82, 0.0, z_sign * 0.95), 0.18, 3.0, dark_mat, glow_mat, exhaust_mat))
	return {
		"root": root,
		"plumes": plumes,
		"exhaust_mat": exhaust_mat,
		"pd_turrets": pd_turrets
	}


static func build_blockade_runner_qship() -> Dictionary:
	# Disguised Vaelor Blockade Runner Q-Ship ("Starlight Merchant" — Convoy Gamma)
	# Includes toggleable front container doors: CLOSED (civilian disguise) -> OPEN (hidden Vaelor missile tubes & crimson optics)!
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/blockade_runner_qship.glb",
		12.0,
		Color(1.0, 0.90, 0.68, 1.0),
		Color(1.0, 0.32, 0.10, 0.95),
		Color(1.0, 0.38, 0.18),
		true,
		[
			Vector3(-5.95, 0.25, -1.28),
			Vector3(-5.95, 0.25, 1.28),
			Vector3(-5.95, 0.24, -0.78),
			Vector3(-5.95, 0.24, 0.78)
		],
		0.30,
		"",
		false,
		[
			Vector2(1.4, -0.95),
			Vector2(1.4, 0.95)
		],
		false,
		false,
		0.34
	)
	var res: Dictionary = glb_result
	if res.is_empty():
		var fb_root: Node3D = Node3D.new()
		var hull_mat: StandardMaterial3D = _make_metal_mat(Color(0.24, 0.22, 0.20), 0.45, 0.55)
		var dark_mat: StandardMaterial3D = _make_metal_mat(Color(0.10, 0.10, 0.12), 0.55, 0.48)
		var glow_mat: StandardMaterial3D = _make_emissive_mat(Color(1.0, 0.32, 0.12), 3.0)
		_add_box(fb_root, Vector3(11.5, 1.3, 3.6), Vector3.ZERO, hull_mat)
		var plumes: Array[Node3D] = []
		var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(
			Color(1.0, 0.90, 0.68, 1.0),
			Color(1.0, 0.32, 0.10, 0.95)
		)
		for z_sign in [-1.0, 1.0]:
			plumes.append(_add_engine_bell_and_plume(fb_root, Vector3(-5.8, 0.15, z_sign * 1.1), 0.32, 4.0, dark_mat, glow_mat, exhaust_mat))
		res = {
			"root": fb_root,
			"plumes": plumes,
			"exhaust_mat": exhaust_mat,
			"pd_turrets": []
		}

	# Attach hinged front container covers + concealed Vaelor missile tubes & crimson optics!
	var q_root: Node3D = res["root"] as Node3D
	var cover_mat: StandardMaterial3D = _make_metal_mat(Color(0.46, 0.41, 0.34), 0.38, 0.58)
	var rib_mat: StandardMaterial3D = _make_metal_mat(Color(0.24, 0.22, 0.20), 0.48, 0.52)
	var pod_mat: StandardMaterial3D = _make_metal_mat(Color(0.11, 0.11, 0.14), 0.72, 0.35)
	var optic_mat: StandardMaterial3D = _make_emissive_mat(Color(1.0, 0.18, 0.12), 4.2)

	var door_pivots: Array[Dictionary] = []
	var hidden_weapons: Array[Node3D] = []
	for z_sign in [-1.0, 1.0]:
		# Recessed hidden Vaelor 6-tube missile bay + crimson targeting optic bar (inside forward container)
		var bay_node: Node3D = Node3D.new()
		bay_node.position = Vector3(2.15, 0.06, z_sign * 1.72)
		q_root.add_child(bay_node)
		_add_box(bay_node, Vector3(2.55, 0.68, 0.22), Vector3.ZERO, pod_mat)
		for mx in [-0.75, 0.0, 0.75]:
			for my in [-0.14, 0.14]:
				var tube: MeshInstance3D = MeshInstance3D.new()
				var cyl: CylinderMesh = CylinderMesh.new()
				cyl.top_radius = 0.09
				cyl.bottom_radius = 0.09
				cyl.height = 0.28
				cyl.material = rib_mat
				tube.mesh = cyl
				tube.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				tube.position = Vector3(mx, my, z_sign * 0.08)
				bay_node.add_child(tube)
		_add_box(bay_node, Vector3(2.35, 0.08, 0.08), Vector3(0.0, 0.28, z_sign * 0.13), optic_mat)
		bay_node.visible = false
		hidden_weapons.append(bay_node)

		# Hinged merchant container armor panel (swings up +108 deg along top hinge when unmasked!)
		var hinge: Node3D = Node3D.new()
		hinge.position = Vector3(2.15, 0.44, z_sign * 1.88)
		q_root.add_child(hinge)
		_add_box(hinge, Vector3(2.75, 0.80, 0.12), Vector3(0.0, -0.38, 0.0), cover_mat)
		for rx in [-0.95, 0.0, 0.95]:
			_add_box(hinge, Vector3(0.14, 0.76, 0.16), Vector3(rx, -0.38, z_sign * 0.02), rib_mat)
		door_pivots.append({"pivot": hinge, "z_sign": z_sign})

	res["qship_door_pivots"] = door_pivots
	res["qship_hidden_weapons"] = hidden_weapons
	res["qship_doors_open"] = false
	set_qship_containers_open(res, false)
	return res


static func set_qship_containers_open(ship_dict: Dictionary, is_open: bool) -> void:
	ship_dict["qship_doors_open"] = is_open
	for d in ship_dict.get("qship_door_pivots", []):
		var pivot: Node3D = d["pivot"] as Node3D
		var z_sign: float = float(d["z_sign"])
		if is_instance_valid(pivot):
			pivot.rotation_degrees = Vector3(z_sign * -108.0 if is_open else 0.0, 0.0, 0.0)
	for w in ship_dict.get("qship_hidden_weapons", []):
		var wn: Node3D = w as Node3D
		if is_instance_valid(wn):
			wn.visible = is_open
	for t in ship_dict.get("pd_turrets", []):
		var tn: Node3D = t as Node3D
		if is_instance_valid(tn):
			tn.visible = is_open


static func build_vaelor_battleship() -> Dictionary:
	# VHN Tyrant-class Ironclad Dreadnought (BB) — Wall-of-Battle flagship + heavy quad-barrel VHN PDS turrets
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/vaelor_battleship.glb",
		35.0,
		Color(1.0, 0.92, 0.72, 1.0),
		Color(1.0, 0.34, 0.12, 0.95),
		Color(1.0, 0.42, 0.22),
		true,
		[
			Vector3(-17.2, 0.75, -1.4),
			Vector3(-17.2, 0.75, 1.4),
			Vector3(-17.2, -3.45, -1.4),
			Vector3(-17.2, -3.45, 1.4),
			Vector3(-17.4, -0.30, -4.2),
			Vector3(-17.4, -0.30, 4.2),
			Vector3(-17.4, -2.40, -4.2),
			Vector3(-17.4, -2.40, 4.2)
		],
		0.62,
		"",
		false,
		[
			Vector3(7.0, 0.0, 0.28),
			Vector3(3.5, 0.0, 0.28),
			Vector2(-4.25, -3.95),
			Vector2(-4.25, 3.95)
		],
		false,
		false,
		0.92,
		true,
		180.0
	)
	if not glb_result.is_empty():
		return glb_result
	return build_raider_cruiser()


static func build_vaelor_battlecruiser() -> Dictionary:
	# VHN Hammerfall-class Heavy Battlecruiser (BC) — Armored anvil brawler + heavy quad-barrel VHN PDS turrets
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/vaelor_battlecruiser.glb",
		25.5,
		Color(1.0, 0.92, 0.72, 1.0),
		Color(1.0, 0.34, 0.12, 0.95),
		Color(1.0, 0.42, 0.22),
		true,
		[
			Vector3(-12.6, -0.80, -3.4),
			Vector3(-12.6, -0.80, 3.4),
			Vector3(-12.2, -0.80, -1.1),
			Vector3(-12.2, -0.80, 1.1)
		],
		0.48,
		"",
		false,
		[
			Vector2(7.0, 0.0),
			Vector2(3.25, -2.5),
			Vector2(3.25, 2.5),
			Vector2(-7.25, -3.55),
			Vector2(-7.25, 3.55)
		],
		false,
		false,
		0.76,
		true,
		0.0
	)
	if not glb_result.is_empty():
		return glb_result
	return build_raider_cruiser()


static func build_vaelor_lha() -> Dictionary:
	# VHN Dominion-class Amphibious Assault Ship (LHA) — Tarawa-style armored flat-top + 4 separate heavy VHN PDS turrets
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/vaelor_lha_dominion.glb",
		28.0,
		Color(1.0, 0.92, 0.72, 1.0),
		Color(1.0, 0.34, 0.12, 0.95),
		Color(1.0, 0.42, 0.22),
		true,
		[
			Vector3(-13.15, -1.72, -3.62),
			Vector3(-13.15, -1.72, 3.62),
			Vector3(-13.15, -2.68, -3.62),
			Vector3(-13.15, -2.68, 3.62)
		],
		0.42,
		"",
		false,
		[
			Vector2(5.57, -1.85),
			Vector2(5.57, 1.85),
			Vector2(-5.30, -4.22),
			Vector2(-5.30, 4.22)
		],
		false,
		false,
		0.78,
		true,
		180.0
	)
	if not glb_result.is_empty():
		return glb_result
	return build_vaelor_battlecruiser()


static func build_vaelor_assault_lander() -> Dictionary:
	# VHN Orbital Assault Lander / Troop Dropship — sized to fit cleanly inside the Dominion-class LHA deck bays
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/vaelor_assault_lander.glb",
		2.4,
		Color(1.0, 0.92, 0.72, 1.0),
		Color(1.0, 0.36, 0.12, 0.95),
		Color(1.0, 0.45, 0.22),
		false,
		[
			# Port & starboard rear 2x2 quad-nozzle pods
			Vector3(-1.171, 0.271, -0.280),
			Vector3(-1.171, 0.271, -0.371),
			Vector3(-1.171, 0.151, -0.280),
			Vector3(-1.171, 0.151, -0.371),
			Vector3(-1.171, 0.271, 0.280),
			Vector3(-1.171, 0.271, 0.371),
			Vector3(-1.171, 0.151, 0.280),
			Vector3(-1.171, 0.151, 0.371),
			# Port & starboard wingtip twin-stacked nozzles
			Vector3(-0.274, 0.240, -0.874),
			Vector3(-0.274, 0.131, -0.874),
			Vector3(-0.274, 0.240, 0.874),
			Vector3(-0.274, 0.131, 0.874)
		],
		0.047,
		"",
		false,
		[],
		true,
		false,
		1.0,
		false,
		180.0
	)
	if not glb_result.is_empty():
		_apply_marines_decals_dropship(glb_result["root"])
		return glb_result
	return build_marine_boarding_shuttle()


static func build_raider_cruiser() -> Dictionary:
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/raider_cruiser.glb",
		18.5,
		Color(1.0, 0.92, 0.72, 1.0),
		Color(1.0, 0.34, 0.12, 0.95),
		Color(1.0, 0.42, 0.22),
		true,
		[
			Vector3(-9.15, 0.72, -0.62),
			Vector3(-9.15, 0.72, 0.62),
			Vector3(-9.15, 0.72, 1.85),
			Vector3(-9.15, -0.35, -0.62),
			Vector3(-9.15, -0.35, 0.62),
			Vector3(-9.15, -0.35, 1.85)
		],
		0.42,
		"",
		true,
		[
			Vector2(5.0, 0.55),
			Vector2(3.4, 0.55),
			Vector2(1.5, 0.55),
			Vector2(-5.5, 0.55)
		]
	)
	if not glb_result.is_empty():
		return glb_result

	var root: Node3D = Node3D.new()
	var hull_mat: StandardMaterial3D = _make_metal_mat(Color(0.18, 0.16, 0.18), 0.55, 0.44)
	var crimson_mat: StandardMaterial3D = _make_metal_mat(Color(0.44, 0.13, 0.14), 0.45, 0.42)
	var dark_mat: StandardMaterial3D = _make_metal_mat(Color(0.09, 0.09, 0.11), 0.50, 0.50)
	var glow_mat: StandardMaterial3D = _make_emissive_mat(Color(1.0, 0.32, 0.16), 3.2)

	var main_hull: MeshInstance3D = MeshInstance3D.new()
	main_hull.mesh = _build_faceted_wedge_hull(
		[
			{"x": 4.4, "w": 0.90, "h_top": 0.36, "h_bot": 0.32},
			{"x": 1.6, "w": 1.75, "h_top": 0.72, "h_bot": 0.60},
			{"x": -2.2, "w": 2.25, "h_top": 0.80, "h_bot": 0.68},
			{"x": -4.8, "w": 2.45, "h_top": 0.74, "h_bot": 0.64},
			{"x": -5.5, "w": 2.05, "h_top": 0.58, "h_bot": 0.52}
		],
		hull_mat
	)
	root.add_child(main_hull)

	# Aggressive split-prow twin armored bow prongs
	for z_sign in [-1.0, 1.0]:
		var prong: MeshInstance3D = _add_box(root, Vector3(2.8, 0.42, 0.58), Vector3(5.0, 0.0, z_sign * 0.72), crimson_mat)
		prong.rotation_degrees = Vector3(0.0, z_sign * 7.0, 0.0)
		# Heavy broadside missile pods
		_add_box(root, Vector3(3.4, 0.58, 0.72), Vector3(-0.4, 0.04, z_sign * 2.25), crimson_mat)
		_add_box(root, Vector3(3.1, 0.10, 0.12), Vector3(-0.4, 0.36, z_sign * 2.3), glow_mat)

	# Rugged angular red-optic dorsal command bridge
	_add_box(root, Vector3(2.4, 0.82, 1.35), Vector3(-1.9, 1.08, 0.0), hull_mat)
	_add_box(root, Vector3(1.4, 0.52, 0.95), Vector3(-2.1, 1.62, 0.0), crimson_mat)
	_add_box(root, Vector3(0.12, 0.14, 0.78), Vector3(-1.38, 1.64, 0.0), glow_mat)

	# 4 articulated PD railgun turrets
	var pd_turrets: Array[Node3D] = []
	for mount in [
		Vector3(2.6, 0.68, -0.95),
		Vector3(2.6, 0.68, 0.95),
		Vector3(-0.6, 0.84, -1.45),
		Vector3(-0.6, 0.84, 1.45)
	]:
		pd_turrets.append(_create_pd_railgun_turret(root, mount, crimson_mat, dark_mat, Color(1.0, 0.42, 0.22)))

	# 4 roaring orange-red main thrusters
	var plumes: Array[Node3D] = []
	var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(
		Color(1.0, 0.92, 0.72, 1.0),
		Color(1.0, 0.34, 0.12, 0.95)
	)
	for n_pos in [
		Vector3(-5.5, 0.22, -1.1),
		Vector3(-5.5, 0.22, 1.1),
		Vector3(-5.5, -0.22, -0.55),
		Vector3(-5.5, -0.22, 0.55)
	]:
		plumes.append(_add_engine_bell_and_plume(root, n_pos, 0.46, 5.4, dark_mat, glow_mat, exhaust_mat))

	return {
		"root": root,
		"plumes": plumes,
		"exhaust_mat": exhaust_mat,
		"pd_turrets": pd_turrets
	}


static func build_raider_destroyer() -> Dictionary:
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/raider_destroyer.glb",
		6.2,
		Color(1.0, 0.92, 0.72, 1.0),
		Color(1.0, 0.32, 0.12, 0.95),
		Color(1.0, 0.42, 0.22),
		false,
		[
			Vector3(-2.89, -0.25, 0.18),
			Vector3(-2.85, -0.28, 0.89),
			Vector3(-2.85, -0.30, -0.69)
		],
		0.18,
		"",
		false,
		[
			Vector2(0.80, 0.0),
			Vector2(-0.80, 0.0)
		]
	)
	if not glb_result.is_empty():
		return glb_result

	var root: Node3D = Node3D.new()
	var hull_mat: StandardMaterial3D = _make_metal_mat(Color(0.16, 0.15, 0.17), 0.55, 0.45)
	var crimson_mat: StandardMaterial3D = _make_metal_mat(Color(0.46, 0.12, 0.13), 0.45, 0.42)
	var dark_mat: StandardMaterial3D = _make_metal_mat(Color(0.08, 0.08, 0.10), 0.50, 0.50)
	var glow_mat: StandardMaterial3D = _make_emissive_mat(Color(1.0, 0.30, 0.14), 3.2)

	# Lean dagger-nose fast-attack hull
	var main_hull: MeshInstance3D = MeshInstance3D.new()
	main_hull.mesh = _build_faceted_wedge_hull(
		[
			{"x": 4.4, "w": 0.08, "h_top": 0.08, "h_bot": 0.06},
			{"x": 2.2, "w": 0.52, "h_top": 0.28, "h_bot": 0.24},
			{"x": 0.0, "w": 0.95, "h_top": 0.42, "h_bot": 0.36},
			{"x": -2.4, "w": 1.38, "h_top": 0.48, "h_bot": 0.40},
			{"x": -3.3, "w": 1.25, "h_top": 0.38, "h_bot": 0.34}
		],
		hull_mat
	)
	root.add_child(main_hull)

	# Twin forward-swept armored sensor blades + bolted-on external flank missile racks
	for z_sign in [-1.0, 1.0]:
		var blade: MeshInstance3D = _add_box(root, Vector3(2.4, 0.14, 0.42), Vector3(1.6, 0.0, z_sign * 0.92), crimson_mat)
		blade.rotation_degrees = Vector3(0.0, z_sign * 16.0, z_sign * 10.0)
		_add_box(root, Vector3(1.6, 0.36, 0.46), Vector3(-1.2, 0.04, z_sign * 1.45), dark_mat)
		_add_box(root, Vector3(1.3, 0.08, 0.08), Vector3(-1.2, 0.25, z_sign * 1.45), glow_mat)

	# Low hunched armored dorsal bridge with glowing red slit visor
	_add_box(root, Vector3(1.5, 0.38, 0.74), Vector3(-1.2, 0.62, 0.0), crimson_mat)
	_add_box(root, Vector3(0.10, 0.09, 0.58), Vector3(-0.44, 0.66, 0.0), glow_mat)

	# 2 articulated PD railgun turrets (just like all other ships!)
	var pd_turrets: Array[Node3D] = []
	pd_turrets.append(_create_pd_railgun_turret(root, Vector3(1.1, 0.38, 0.0), crimson_mat, dark_mat, Color(1.0, 0.42, 0.22)))
	pd_turrets.append(_create_pd_railgun_turret(root, Vector3(-2.1, 0.50, 0.0), crimson_mat, dark_mat, Color(1.0, 0.42, 0.22)))

	# 3 roaring orange-red plasma thrusters at the angular stern
	var plumes: Array[Node3D] = []
	var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(
		Color(1.0, 0.92, 0.72, 1.0),
		Color(1.0, 0.32, 0.12, 0.95)
	)
	for n_pos in [
		Vector3(-3.3, 0.14, 0.0),
		Vector3(-3.3, -0.06, -0.78),
		Vector3(-3.3, -0.06, 0.78)
	]:
		plumes.append(_add_engine_bell_and_plume(root, n_pos, 0.30, 3.9, dark_mat, glow_mat, exhaust_mat))

	return {
		"root": root,
		"plumes": plumes,
		"exhaust_mat": exhaust_mat,
		"pd_turrets": pd_turrets
	}


static func create_sidewall_shield(offset: Vector3) -> MeshInstance3D:
	var shield: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(20.5, 5.8)
	var mat: ShaderMaterial = ShaderMaterial.new()
	var shader: Shader = Shader.new()
	shader.code = SIDEWALL_SHADER_CODE
	mat.shader = shader
	quad.material = mat
	shield.mesh = quad
	shield.position = offset
	return shield


static func _create_pd_railgun_turret(
	parent: Node3D,
	mount_pos: Vector3,
	armor_mat: Material,
	barrel_mat: Material,
	accent_color: Color
) -> Node3D:
	var turret: Node3D = Node3D.new()
	turret.position = mount_pos
	parent.add_child(turret)

	var base: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.20
	cyl.bottom_radius = 0.26
	cyl.height = 0.18
	cyl.material = armor_mat
	base.mesh = cyl
	turret.add_child(base)

	var housing: MeshInstance3D = _add_box(turret, Vector3(0.36, 0.16, 0.28), Vector3(0.0, 0.14, 0.0), armor_mat)
	housing.name = "Housing"

	# Twin railgun barrels pointing along +X (local forward)
	for z_off in [-0.08, 0.08]:
		_add_box(turret, Vector3(0.68, 0.055, 0.055), Vector3(0.42, 0.15, z_off), barrel_mat)

	# Muzzle flash glow node (toggled on when firing!)
	var flash: MeshInstance3D = MeshInstance3D.new()
	flash.name = "MuzzleFlash"
	var fm: SphereMesh = SphereMesh.new()
	fm.radius = 0.18
	fm.height = 0.36
	fm.material = _make_emissive_mat(accent_color, 6.0)
	flash.mesh = fm
	flash.position = Vector3(0.82, 0.15, 0.0)
	flash.visible = false
	turret.add_child(flash)

	return turret


static func _add_engine_bell_and_plume(
	parent: Node3D,
	pos: Vector3,
	radius: float,
	plume_length: float,
	bell_mat: Material,
	core_mat: Material,
	exhaust_mat: ShaderMaterial
) -> Node3D:
	var bell: MeshInstance3D = MeshInstance3D.new()
	var bell_mesh: CylinderMesh = CylinderMesh.new()
	bell_mesh.top_radius = radius * 0.72
	bell_mesh.bottom_radius = radius
	bell_mesh.height = radius * 1.4
	bell_mesh.material = bell_mat
	bell.mesh = bell_mesh
	bell.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	bell.position = pos
	parent.add_child(bell)

	var core: MeshInstance3D = MeshInstance3D.new()
	var core_mesh: SphereMesh = SphereMesh.new()
	core_mesh.radius = radius * 0.68
	core_mesh.height = radius * 1.36
	core_mesh.material = core_mat
	core.mesh = core_mesh
	core.position = pos - Vector3(radius * 0.4, 0.0, 0.0)
	parent.add_child(core)

	var plume_pivot: Node3D = Node3D.new()
	plume_pivot.position = pos - Vector3(radius * 0.55, 0.0, 0.0)
	parent.add_child(plume_pivot)

	var plume: MeshInstance3D = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = radius * 0.82
	cone.bottom_radius = 0.04
	cone.height = plume_length
	cone.radial_segments = 16
	cone.rings = 4
	cone.material = exhaust_mat
	plume.mesh = cone
	plume.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	plume.position = Vector3(-plume_length * 0.5, 0.0, 0.0)
	plume_pivot.add_child(plume)
	return plume_pivot


static func _build_faceted_wedge_hull(sections: Array[Dictionary], mat: Material) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(sections.size() - 1):
		var a: Array[Vector3] = _section_ring(sections[i])
		var b: Array[Vector3] = _section_ring(sections[i + 1])
		for k in range(a.size()):
			var kn: int = (k + 1) % a.size()
			st.add_vertex(a[k])
			st.add_vertex(b[k])
			st.add_vertex(b[kn])
			st.add_vertex(a[k])
			st.add_vertex(b[kn])
			st.add_vertex(a[kn])
	# Cap bow and stern
	var first_ring: Array[Vector3] = _section_ring(sections[0])
	var bow_center: Vector3 = Vector3(sections[0]["x"], 0.0, 0.0)
	for k in range(first_ring.size()):
		var kn: int = (k + 1) % first_ring.size()
		st.add_vertex(bow_center)
		st.add_vertex(first_ring[kn])
		st.add_vertex(first_ring[k])
	var last_sec: Dictionary = sections[sections.size() - 1]
	var last_ring: Array[Vector3] = _section_ring(last_sec)
	var stern_center: Vector3 = Vector3(last_sec["x"], 0.0, 0.0)
	for k in range(last_ring.size()):
		var kn: int = (k + 1) % last_ring.size()
		st.add_vertex(stern_center)
		st.add_vertex(last_ring[k])
		st.add_vertex(last_ring[kn])
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _section_ring(sec: Dictionary) -> Array[Vector3]:
	var x: float = sec["x"]
	var w: float = sec["w"]
	var ht: float = sec["h_top"]
	var hb: float = sec["h_bot"]
	return [
		Vector3(x, ht, -w * 0.45),
		Vector3(x, ht, w * 0.45),
		Vector3(x, ht * 0.25, w),
		Vector3(x, -hb * 0.25, w),
		Vector3(x, -hb, w * 0.45),
		Vector3(x, -hb, -w * 0.45),
		Vector3(x, -hb * 0.25, -w),
		Vector3(x, ht * 0.25, -w)
	]


static func _apply_republic_hull_markings(
	root: Node3D,
	hull_number: String,
	dorsal_pos: Vector3,
	dorsal_size: Vector2,
	flank_pos: Vector3,
	flank_size: Vector2
) -> void:
	var tex: ImageTexture = _create_hull_marking_texture(hull_number)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.35
	mat.metallic = 0.20
	mat.emission_enabled = true
	mat.emission_texture = tex
	mat.emission_energy_multiplier = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Dorsal deck insignia + hull number
	var dorsal_plate: MeshInstance3D = MeshInstance3D.new()
	var dorsal_quad: QuadMesh = QuadMesh.new()
	dorsal_quad.size = dorsal_size
	dorsal_quad.material = mat
	dorsal_plate.mesh = dorsal_quad
	dorsal_plate.position = dorsal_pos
	dorsal_plate.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	root.add_child(dorsal_plate)

	# Port & Starboard flank markings
	for z_sign in [-1.0, 1.0]:
		var flank_plate: MeshInstance3D = MeshInstance3D.new()
		var flank_quad: QuadMesh = QuadMesh.new()
		flank_quad.size = flank_size
		flank_quad.material = mat
		flank_plate.mesh = flank_quad
		flank_plate.position = Vector3(flank_pos.x, flank_pos.y, z_sign * flank_pos.z)
		flank_plate.rotation_degrees = Vector3(0.0, 0.0 if z_sign > 0.0 else 180.0, 0.0)
		root.add_child(flank_plate)


static func _create_hull_marking_texture(hull_number: String) -> ImageTexture:
	var w: int = 320
	var h: int = 96
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# 1. Draw Republic Star-Aegis Insignia (shield chevron + 4-point star) on the left
	var cx: int = 48
	var cy: int = 48
	var shield_col: Color = Color(0.22, 0.84, 1.0, 0.96)
	var star_col: Color = Color(0.95, 0.98, 1.0, 1.0)
	for x in range(12, 84):
		for y in range(12, 84):
			var dx: float = absf(float(x - cx))
			var dy: float = float(y - cy)
			# Pointed Aegis shield outline
			var half_w: float = 28.0 if dy < 4.0 else maxf(0.0, 28.0 * (1.0 - (dy - 4.0) / 30.0))
			var inside_shield: bool = dy >= -26.0 and dy <= 34.0 and dx <= half_w
			var on_border: bool = inside_shield and (
				dx >= half_w - 4.5 or dy <= -21.5 or (dy > 4.0 and dx >= half_w - 5.5)
			)
			if on_border:
				img.set_pixel(x, y, shield_col)
			elif inside_shield:
				img.set_pixel(x, y, Color(0.06, 0.16, 0.28, 0.82))
			# Crisp 4-pointed starlight emblem in the center of the shield
			var star_dist: float = (dx * 0.85 + absf(dy) * 0.85)
			var cross_spike: bool = (dx <= 3.0 and absf(dy) <= 17.0) or (absf(dy) <= 3.0 and dx <= 17.0)
			if inside_shield and (star_dist <= 9.0 or cross_spike):
				img.set_pixel(x, y, star_col)

	# 2. Draw crisp naval hull pennant ID (e.g. "BB-01", "BC-04", "CL-14", "DD-42", "FF-19")
	var glyphs: Dictionary = {
		"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
		"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
		"C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
		"D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
		"F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
		"K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
		"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
		"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
		"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
		"V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
		"-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
		"0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
		"1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
		"2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
		"3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
		"4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
		"5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
		"6": ["01110", "10000", "11110", "10001", "10001", "10001", "01110"],
		"7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
		"8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
		"9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"]
	}
	var cursor_x: int = 96
	var start_y: int = 24
	var scale: int = 7
	var text_col: Color = Color(0.95, 0.98, 1.0, 1.0)
	var outline_col: Color = Color(0.03, 0.09, 0.16, 0.94)
	# Pass 1: crisp dark-navy outline behind glyphs so light-silver hulls (Tempest/Aegis) stay 100% readable
	var o_cursor: int = cursor_x
	for idx in range(hull_number.length()):
		var ch: String = hull_number.substr(idx, 1).to_upper()
		if not glyphs.has(ch):
			o_cursor += 4 * scale
			continue
		var rows: Array = glyphs[ch]
		for r in range(rows.size()):
			var row_str: String = rows[r]
			for c in range(row_str.length()):
				if row_str.substr(c, 1) == "1":
					for sx in range(-3, scale + 3):
						for sy in range(-3, scale + 3):
							var px: int = o_cursor + c * scale + sx
							var py: int = start_y + r * scale + sy
							if px >= 0 and px < w and py >= 0 and py < h:
								img.set_pixel(px, py, outline_col)
		o_cursor += 6 * scale
	# Pass 2: crisp bright stencil lettering
	for idx in range(hull_number.length()):
		var ch: String = hull_number.substr(idx, 1).to_upper()
		if not glyphs.has(ch):
			cursor_x += 4 * scale
			continue
		var rows: Array = glyphs[ch]
		for r in range(rows.size()):
			var row_str: String = rows[r]
			for c in range(row_str.length()):
				if row_str.substr(c, 1) == "1":
					for sx in range(scale):
						for sy in range(scale):
							var px: int = cursor_x + c * scale + sx
							var py: int = start_y + r * scale + sy
							if px >= 0 and px < w and py >= 0 and py < h:
								img.set_pixel(px, py, text_col)
		cursor_x += 6 * scale

	return ImageTexture.create_from_image(img)


static func _create_shark_mouth_texture() -> ImageTexture:
	var w: int = 256
	var h: int = 96
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Draw crimson inner shark grin tapering toward the rear (+X is bow on right)
	for x in range(28, 240):
		var t: float = float(x - 28) / 212.0
		var half_h: float = sin(t * PI) * 24.0 * (0.45 + 0.55 * t)
		var y_center: float = 56.0 - t * 6.0
		var y_min: int = clampi(int(y_center - half_h), 0, h - 1)
		var y_max: int = clampi(int(y_center + half_h), 0, h - 1)
		for y in range(y_min, y_max + 1):
			img.set_pixel(x, y, Color(0.76, 0.10, 0.12, 0.96))
		# Crisp white upper & lower jagged teeth along the grin!
		var tooth_phase: float = fmod(float(x - 28), 18.0) / 18.0
		var tooth_depth: int = int((1.0 - absf(tooth_phase * 2.0 - 1.0)) * minf(12.0, half_h * 0.85))
		for dy in range(tooth_depth):
			if y_min + dy < h:
				img.set_pixel(x, y_min + dy, Color(0.96, 0.98, 1.0, 1.0))
			if y_max - dy >= 0:
				img.set_pixel(x, y_max - dy, Color(0.96, 0.98, 1.0, 1.0))

	# Fierce painted shark eye above & behind the grin
	var eye_cx: int = 165
	var eye_cy: int = 22
	for x in range(eye_cx - 14, eye_cx + 15):
		for y in range(eye_cy - 8, eye_cy + 9):
			var dx: float = float(x - eye_cx) / 14.0
			var dy: float = float(y - eye_cy) / 8.0
			var d2: float = dx * dx + dy * dy
			if d2 <= 1.0:
				if d2 <= 0.28:
					img.set_pixel(x, y, Color(0.05, 0.05, 0.08, 1.0))
				else:
					img.set_pixel(x, y, Color(0.96, 0.98, 1.0, 1.0))

	return ImageTexture.create_from_image(img)


static func _add_box(
	parent: Node3D,
	box_size: Vector3,
	pos: Vector3,
	mat: Material
) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = box_size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _try_load_glb_ship(
	res_path: String,
	target_length: float,
	exhaust_core: Color,
	exhaust_outer: Color,
	pd_color: Color,
	is_cruiser: bool,
	custom_nozzles: Array = [],
	plume_radius: float = 0.0,
	hull_number: String = "",
	keep_largest_island: bool = false,
	custom_pd_xz: Array = [],
	skip_pd_turrets: bool = false,
	skip_plumes: bool = false,
	turret_scale_override: float = 0.0,
	use_heavy_pd_turrets: bool = false,
	yaw_override_deg: float = -999.0,
	custom_turret_path: String = "",
	flatten_pads: Array = []
) -> Dictionary:
	var model_3d: Node3D = null
	var aabb: AABB = AABB()
	var hull_verts: PackedVector3Array = PackedVector3Array()
	var cache_key: String = "%s|%.2f|%.1f|%s|%d" % [res_path, target_length, yaw_override_deg, str(keep_largest_island), flatten_pads.size()]
	var cached_entry: Dictionary = _ship_glb_cache.get(cache_key, {})
	if not cached_entry.is_empty() and is_instance_valid(cached_entry.get("template", null)):
		model_3d = (cached_entry["template"] as Node3D).duplicate() as Node3D
		aabb = cached_entry["aabb"]
		hull_verts = cached_entry["hull_verts"]
	else:
		var model_instance: Node = null
		if ResourceLoader.exists(res_path):
			var scene_res: Resource = ResourceLoader.load(res_path)
			if scene_res != null and scene_res is PackedScene:
				model_instance = (scene_res as PackedScene).instantiate()
		if model_instance == null:
			var abs_path: String = ProjectSettings.globalize_path(res_path)
			if not FileAccess.file_exists(abs_path):
				return {}
			var gltf_doc: GLTFDocument = GLTFDocument.new()
			var gltf_state: GLTFState = GLTFState.new()
			if gltf_doc.append_from_file(abs_path, gltf_state) != OK:
				return {}
			model_instance = gltf_doc.generate_scene(gltf_state)
		if model_instance == null or not (model_instance is Node3D):
			return {}

		var template_3d: Node3D = model_instance as Node3D
		if keep_largest_island:
			_keep_largest_mesh_island(template_3d)
		aabb = _compute_combined_aabb(template_3d)
		var max_axis_t: float = maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
		if max_axis_t > 1.0e-4:
			var sf_t: float = target_length / max_axis_t
			template_3d.scale = Vector3(sf_t, sf_t, sf_t)
			var yaw_t: float = 180.0
			if yaw_override_deg > -900.0:
				yaw_t = yaw_override_deg
			elif aabb.size.z > aabb.size.x * 1.15:
				yaw_t = -90.0
			template_3d.rotation_degrees = Vector3(0.0, yaw_t, 0.0)
			var rot_c: Vector3 = Basis(Vector3.UP, deg_to_rad(yaw_t)) * (aabb.get_center() * sf_t)
			template_3d.position = -rot_c
		if not flatten_pads.is_empty():
			_flatten_baked_turret_pads(template_3d, template_3d.transform, flatten_pads)
		if not skip_pd_turrets:
			_collect_mesh_vertices(template_3d, template_3d.transform, hull_verts)
		_ship_glb_cache[cache_key] = {
			"template": template_3d,
			"aabb": aabb,
			"hull_verts": hull_verts
		}
		model_3d = template_3d.duplicate() as Node3D

	var root: Node3D = Node3D.new()
	root.add_child(model_3d)
	var max_axis: float = maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))

	var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(exhaust_core, exhaust_outer)

	# Compute scaled AABB height/width so exhausts & invisible PD muzzle hardpoints sit flush on the GLB hull
	var scaled_size: Vector3 = aabb.size * (target_length / maxf(max_axis, 1.0e-4))
	var half_l: float = scaled_size.x * 0.5
	var half_h: float = scaled_size.y * 0.5
	var half_w: float = scaled_size.z * 0.5

	# Volumetric plasma exhaust plumes only (aligned directly to each GLB's sculpted engine bells!)
	var plumes: Array[Node3D] = []
	if not skip_plumes:
		var stern_x: float = -half_l * 0.94
		var nozzle_offsets: Array = custom_nozzles if not custom_nozzles.is_empty() else (
			[
				Vector3(stern_x, half_h * 0.12, -half_w * 0.36),
				Vector3(stern_x, half_h * 0.12, half_w * 0.36),
				Vector3(stern_x, -half_h * 0.10, -half_w * 0.18),
				Vector3(stern_x, -half_h * 0.10, half_w * 0.18)
			]
			if is_cruiser
			else [
				Vector3(stern_x, 0.0, -half_w * 0.28),
				Vector3(stern_x, 0.0, half_w * 0.28)
			]
		)
		var p_rad: float = plume_radius if plume_radius > 0.0 else target_length * (0.028 if is_cruiser else 0.032)
		for n_pos in nozzle_offsets:
			plumes.append(
				_add_plume_only(
					root,
					n_pos,
					p_rad,
					target_length * 0.34,
					exhaust_mat
				)
			)

	# Flush-seated Meshy PBR articulated PD railgun turrets snapped directly to the exact GLB dorsal triangle surface!
	var hull_tris: Array = []
	if not skip_pd_turrets or not hull_number.is_empty():
		_collect_mesh_triangles(model_3d, model_3d.transform, hull_tris)
	var pd_turrets: Array[Node3D] = []
	if not skip_pd_turrets:
		var is_raider: bool = (pd_color.r > pd_color.b)
		if hull_verts.is_empty():
			_collect_mesh_vertices(model_3d, model_3d.transform, hull_verts)
		var xz_mounts: Array = custom_pd_xz if not custom_pd_xz.is_empty() else (
			[
				Vector2(half_l * 0.34, -half_w * 0.28),
				Vector2(half_l * 0.34, half_w * 0.28),
				Vector2(-half_l * 0.08, -half_w * 0.36),
				Vector2(-half_l * 0.08, half_w * 0.36)
			]
			if is_cruiser
			else [
				Vector2(half_l * 0.25, 0.0),
				Vector2(-half_l * 0.18, -half_w * 0.32),
				Vector2(-half_l * 0.18, half_w * 0.32)
			]
		)
		var turret_scale: float = turret_scale_override if turret_scale_override > 0.0 else ((0.54 if is_raider else 0.52) if is_cruiser else 0.28)
		var sample_rad: float = 0.26 if is_cruiser else 0.16
		var footprint_r: float = 0.22 * turret_scale
		for xz in xz_mounts:
			var mx: float = xz.x
			var mz: float = xz.y
			var y_lift: float = xz.z if xz is Vector3 else 0.0
			var top_y: float = _sample_hull_surface_y(
				hull_tris,
				hull_verts,
				mx,
				mz,
				half_h * 0.35,
				footprint_r,
				sample_rad
			)
			var seat_pos: Vector3 = Vector3(mx, top_y - 0.06 * turret_scale + y_lift, mz)
			pd_turrets.append(_create_glb_pd_turret(root, seat_pos, pd_color, is_raider, turret_scale, use_heavy_pd_turrets, custom_turret_path))

	if not hull_number.is_empty():
		_apply_republic_glb_decals(root, hull_number, is_cruiser, target_length, hull_tris, hull_verts)

	return {
		"root": root,
		"plumes": plumes,
		"exhaust_mat": exhaust_mat,
		"pd_turrets": pd_turrets
	}


static func _create_marines_stencil_texture() -> ImageTexture:
	if _marines_stencil_tex != null:
		return _marines_stencil_tex
	var glyphs: Dictionary = {
		"M": ["10001", "11011", "10101", "10001", "10001", "10001", "10001"],
		"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
		"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
		"I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
		"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
		"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
		"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"]
	}
	var word: String = "MARINES"
	var scale: int = 8
	var pad_x: int = 24
	var pad_y: int = 16
	var letter_w: int = 5 * scale
	var gap_x: int = 2 * scale
	var w: int = pad_x * 2 + word.length() * letter_w + (word.length() - 1) * gap_x
	var h: int = pad_y * 2 + 7 * scale
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var col: Color = Color(0.03, 0.035, 0.045, 0.96)

	var cursor_x: int = pad_x
	for idx in range(word.length()):
		var ch: String = word.substr(idx, 1)
		var rows: Array = glyphs[ch]
		for r in range(rows.size()):
			var row_str: String = rows[r]
			for c in range(row_str.length()):
				if row_str.substr(c, 1) == "1":
					for py in range(scale):
						for px in range(scale):
							img.set_pixel(cursor_x + c * scale + px, pad_y + r * scale + py, col)
		cursor_x += letter_w + gap_x

	_marines_stencil_tex = ImageTexture.create_from_image(img)
	return _marines_stencil_tex


static func _apply_marines_decals_dropship(root: Node3D) -> void:
	var tex: ImageTexture = _create_marines_stencil_texture()
	# Port & Starboard hull flanks (projects inward along Z onto the armored side plating)
	for z_sign in [-1.0, 1.0]:
		var side_d: Decal = Decal.new()
		side_d.texture_albedo = tex
		side_d.upper_fade = 0.08
		side_d.lower_fade = 0.08
		side_d.size = Vector3(0.72, 0.36, 0.22)
		side_d.position = Vector3(-0.08, 0.02, z_sign * 0.42)
		side_d.rotation_degrees = Vector3(90.0 if z_sign > 0.0 else -90.0, 0.0 if z_sign > 0.0 else 180.0, 0.0)
		root.add_child(side_d)


static func _apply_marines_decals_lac(root: Node3D) -> void:
	var tex: ImageTexture = _create_marines_stencil_texture()
	# Outer port & starboard cheek sponson flanks
	for z_sign in [-1.0, 1.0]:
		var side_d: Decal = Decal.new()
		side_d.texture_albedo = tex
		side_d.upper_fade = 0.08
		side_d.lower_fade = 0.08
		side_d.size = Vector3(0.92, 0.35, 0.24)
		side_d.position = Vector3(0.35, -0.02, z_sign * 0.72)
		side_d.rotation_degrees = Vector3(90.0 if z_sign > 0.0 else -90.0, 0.0 if z_sign > 0.0 else 180.0, 0.0)
		root.add_child(side_d)


static func _apply_republic_glb_decals(
	root: Node3D,
	hull_number: String,
	is_cruiser: bool,
	target_length: float = 18.5,
	hull_tris: Array = [],
	hull_verts: PackedVector3Array = PackedVector3Array()
) -> void:
	var tex: ImageTexture = _create_hull_marking_texture(hull_number)

	# Dorsal foredeck marking (projects straight down -Y onto the GLB armor plates)
	var dorsal: Decal = Decal.new()
	dorsal.texture_albedo = tex
	dorsal.texture_emission = tex
	dorsal.emission_energy = 0.85
	dorsal.upper_fade = 0.12
	dorsal.lower_fade = 0.12
	dorsal.normal_fade = 0.72
	if target_length >= 30.0:
		# RANS Tempest-class Battleship (BB-01): dead-flat forward armor deck
		var sy: float = _sample_hull_surface_y(hull_tris, hull_verts, 6.5, 0.0, 1.17, 0.2, 0.5)
		dorsal.size = Vector3(6.2, 2.8, 1.85)
		dorsal.position = Vector3(6.5, sy, 0.0)
	elif hull_number == "BC-22":
		# RANS Dauntless-class Fast Battlecruiser (BC-22): place forward on the sleek bow deck, clear of the x=1.6 PDS
		var sy_d: float = _sample_hull_surface_y(hull_tris, hull_verts, 6.2, 0.0, 0.65, 0.2, 0.4)
		dorsal.size = Vector3(3.8, 2.2, 1.15)
		dorsal.position = Vector3(6.2, sy_d, 0.0)
	elif target_length >= 22.0:
		# RANS Aegis-class Battlecruiser (BC-04): flat forward dorsal deck
		var sy: float = _sample_hull_surface_y(hull_tris, hull_verts, 2.5, 0.0, 1.61, 0.2, 0.4)
		dorsal.size = Vector3(4.5, 2.6, 1.35)
		dorsal.position = Vector3(2.5, sy, 0.0)
	elif is_cruiser:
		dorsal.size = Vector3(3.4, 2.4, 1.05)
		dorsal.position = Vector3(3.4, 0.65, 0.0)
	else:
		dorsal.size = Vector3(1.55, 1.4, 0.48)
		dorsal.position = Vector3(0.85, 0.25, 0.0)
	root.add_child(dorsal)


static func _create_ksdf_marking_texture(hull_number: String) -> ImageTexture:
	# Kagura System Defense Force (KSDF) Rising-Sun Diamond Crest + Crimson-Gold Hull Number
	var w: int = 320
	var h: int = 96
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var cx: int = 48
	var cy: int = 48
	var gold_col: Color = Color(0.96, 0.78, 0.30, 0.98)
	var crimson_col: Color = Color(0.84, 0.16, 0.20, 0.98)
	for x in range(10, 86):
		for y in range(10, 86):
			var dx: float = absf(float(x - cx))
			var dy: float = absf(float(y - cy))
			var manhattan: float = dx + dy
			var rad: float = sqrt(dx * dx + dy * dy)
			if manhattan <= 32.0 and manhattan >= 26.5:
				img.set_pixel(x, y, gold_col)
			elif rad <= 14.5:
				img.set_pixel(x, y, crimson_col)
			elif manhattan < 26.5:
				img.set_pixel(x, y, Color(0.08, 0.16, 0.22, 0.85))

	var glyphs: Dictionary = {
		"C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
		"D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
		"F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
		"K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
		"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
		"V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
		"-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
		"0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
		"1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
		"2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
		"3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
		"4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
		"5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
		"6": ["01110", "10000", "11110", "10001", "10001", "10001", "01110"],
		"7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
		"8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
		"9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"]
	}
	var cursor_x: int = 96
	var start_y: int = 26
	var scale: int = 6
	var text_col: Color = Color(0.96, 0.84, 0.42, 0.98)
	for idx in range(hull_number.length()):
		var ch: String = hull_number.substr(idx, 1).to_upper()
		if not glyphs.has(ch):
			cursor_x += 4 * scale
			continue
		var rows: Array = glyphs[ch]
		for r in range(rows.size()):
			var row_str: String = rows[r]
			for c in range(row_str.length()):
				if row_str.substr(c, 1) == "1":
					for sx in range(scale):
						for sy in range(scale):
							var px: int = cursor_x + c * scale + sx
							var py: int = start_y + r * scale + sy
							if px >= 0 and px < w and py >= 0 and py < h:
								img.set_pixel(px, py, text_col)
		cursor_x += 6 * scale
	return ImageTexture.create_from_image(img)


static func _apply_ksdf_glb_decals(root: Node3D, hull_number: String) -> void:
	var tex: ImageTexture = _create_ksdf_marking_texture(hull_number)
	# Project KSDF Sun-Crest insignia & hull number onto both port & starboard twin-hull bow decks!
	for z_sign in [-1.0, 1.0]:
		var d: Decal = Decal.new()
		d.texture_albedo = tex
		d.texture_emission = tex
		d.emission_energy = 0.65
		d.upper_fade = 0.12
		d.lower_fade = 0.12
		d.normal_fade = 0.55
		d.size = Vector3(1.55, 1.4, 0.48)
		d.position = Vector3(1.35, 0.30, z_sign * 0.92)
		root.add_child(d)


static func _add_plume_only(
	parent: Node3D,
	pos: Vector3,
	radius: float,
	plume_length: float,
	exhaust_mat: ShaderMaterial
) -> Node3D:
	var plume_pivot: Node3D = Node3D.new()
	plume_pivot.position = pos
	parent.add_child(plume_pivot)

	var plume: MeshInstance3D = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = radius * 0.85
	cone.bottom_radius = 0.04
	cone.height = plume_length
	cone.radial_segments = 16
	cone.rings = 4
	cone.material = exhaust_mat
	plume.mesh = cone
	plume.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	plume.position = Vector3(-plume_length * 0.5, 0.0, 0.0)
	plume_pivot.add_child(plume)
	return plume_pivot


static func _flatten_baked_turret_pads(node: Node, xform: Transform3D, pads: Array) -> void:
	# Flattens hardwired/baked Meshy turret bumps down to their deck pad height (pad.y)
	# inside each (pad.x, pad.z, pad.r) cylinder so animated Republic PDS turrets replace them cleanly.
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var inv_xf: Transform3D = xform.affine_inverse()
			var new_mesh: ArrayMesh = ArrayMesh.new()
			var modified_any: bool = false
			for s in range(mi.mesh.get_surface_count()):
				var arr: Array = mi.mesh.surface_get_arrays(s)
				var mat: Material = mi.mesh.surface_get_material(s)
				var prim: Mesh.PrimitiveType = mi.mesh.surface_get_primitive_type(s)
				if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
					var verts: PackedVector3Array = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
					for i in range(verts.size()):
						var sv: Vector3 = xform * verts[i]
						for pad in pads:
							var px: float = float(pad.get("x", 0.0))
							var pz: float = float(pad.get("z", 0.0))
							var pr: float = float(pad.get("r", 1.0))
							var py: float = float(pad.get("y", 0.0))
							var dx: float = sv.x - px
							var dz: float = sv.z - pz
							if (dx * dx + dz * dz) <= (pr * pr) and sv.y > py:
								sv.y = py
								verts[i] = inv_xf * sv
								modified_any = true
								break
					arr[Mesh.ARRAY_VERTEX] = verts
				new_mesh.add_surface_from_arrays(prim, arr)
				if mat != null:
					new_mesh.surface_set_material(s, mat)
			if modified_any:
				mi.mesh = new_mesh
	for child in node.get_children():
		if child is Node3D:
			_flatten_baked_turret_pads(child, xform * (child as Node3D).transform, pads)
		else:
			_flatten_baked_turret_pads(child, xform, pads)


static func _collect_mesh_vertices(node: Node, xform: Transform3D, out: PackedVector3Array) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var arr: Array = mi.mesh.surface_get_arrays(s)
				if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
					var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
					for v in verts:
						out.append(xform * v)
	for child in node.get_children():
		if child is Node3D:
			_collect_mesh_vertices(child, xform * (child as Node3D).transform, out)
		else:
			_collect_mesh_vertices(child, xform, out)


static func _collect_mesh_triangles(node: Node, xform: Transform3D, out: Array) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var arr: Array = mi.mesh.surface_get_arrays(s)
				if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
					continue
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var indices: Variant = arr[Mesh.ARRAY_INDEX] if arr.size() > Mesh.ARRAY_INDEX else null
				if indices is PackedInt32Array and (indices as PackedInt32Array).size() >= 3:
					var idx_arr: PackedInt32Array = indices as PackedInt32Array
					var i: int = 0
					while i + 2 < idx_arr.size():
						out.append(xform * verts[idx_arr[i]])
						out.append(xform * verts[idx_arr[i + 1]])
						out.append(xform * verts[idx_arr[i + 2]])
						i += 3
				else:
					var i: int = 0
					while i + 2 < verts.size():
						out.append(xform * verts[i])
						out.append(xform * verts[i + 1])
						out.append(xform * verts[i + 2])
						i += 3
	for child in node.get_children():
		if child is Node3D:
			_collect_mesh_triangles(child, xform * (child as Node3D).transform, out)
		else:
			_collect_mesh_triangles(child, xform, out)


static func _raycast_triangles_top_y(tris: Array, x: float, z: float) -> float:
	var best_y: float = -1e9
	var i: int = 0
	var n_verts: int = tris.size()
	while i + 2 < n_verts:
		var a: Vector3 = tris[i]
		var b: Vector3 = tris[i + 1]
		var c: Vector3 = tris[i + 2]
		i += 3
		if x < minf(a.x, minf(b.x, c.x)) or x > maxf(a.x, maxf(b.x, c.x)):
			continue
		if z < minf(a.z, minf(b.z, c.z)) or z > maxf(a.z, maxf(b.z, c.z)):
			continue
		var v0x: float = c.x - a.x
		var v0z: float = c.z - a.z
		var v1x: float = b.x - a.x
		var v1z: float = b.z - a.z
		var v2x: float = x - a.x
		var v2z: float = z - a.z
		var dot00: float = v0x * v0x + v0z * v0z
		var dot01: float = v0x * v1x + v0z * v1z
		var dot02: float = v0x * v2x + v0z * v2z
		var dot11: float = v1x * v1x + v1z * v1z
		var dot12: float = v1x * v2x + v1z * v2z
		var denom: float = dot00 * dot11 - dot01 * dot01
		if absf(denom) < 1e-8:
			continue
		var inv_d: float = 1.0 / denom
		var u: float = (dot11 * dot02 - dot01 * dot12) * inv_d
		var v: float = (dot00 * dot12 - dot01 * dot02) * inv_d
		if u >= -0.001 and v >= -0.001 and (u + v) <= 1.001:
			var y_hit: float = a.y + u * (c.y - a.y) + v * (b.y - a.y)
			if y_hit > best_y:
				best_y = y_hit
	return best_y


static func _sample_hull_surface_y(
	tris: Array,
	verts: PackedVector3Array,
	x: float,
	z: float,
	fallback_y: float,
	footprint_radius: float = 0.18,
	vertex_sample_radius: float = 0.26
) -> float:
	if not tris.is_empty():
		var center_y: float = _raycast_triangles_top_y(tris, x, z)
		if center_y > -1e8:
			# Check turret barbette footprint perimeter and seat to the lower side so turrets never overhang air on sloped plates
			var seat_y: float = center_y
			if footprint_radius > 0.02:
				for off in [
					Vector2(footprint_radius, 0.0),
					Vector2(-footprint_radius, 0.0),
					Vector2(0.0, footprint_radius),
					Vector2(0.0, -footprint_radius)
				]:
					var ny: float = _raycast_triangles_top_y(tris, x + off.x, z + off.y)
					if ny > -1e8 and absf(ny - center_y) < 0.45:
						seat_y = minf(seat_y, ny)
			return seat_y
	return _sample_hull_top_y(verts, x, z, fallback_y, vertex_sample_radius)


static func _sample_hull_top_y(
	verts: PackedVector3Array,
	x: float,
	z: float,
	fallback_y: float,
	sample_radius: float = 0.26
) -> float:
	var ys: Array[float] = []
	for v in verts:
		if absf(v.x - x) < sample_radius and absf(v.z - z) < sample_radius:
			ys.append(v.y)
	if ys.is_empty():
		return fallback_y
	ys.sort()
	# Filter to upper-hull vertices (above midpoint of local column) and use 75th percentile so turrets sit flush on the deck
	var mid_y: float = (ys[0] + ys[ys.size() - 1]) * 0.5
	var top_ys: Array[float] = []
	for yv in ys:
		if yv >= mid_y:
			top_ys.append(yv)
	if top_ys.is_empty():
		return ys[int(ys.size() * 0.80)]
	return top_ys[int(top_ys.size() * 0.72)]


static func _load_glb_turret_template(is_raider: bool, is_heavy: bool = false, custom_turret_path: String = "") -> Node3D:
	var cache_key: String = (
		custom_turret_path if not custom_turret_path.is_empty()
		else (
			("RAIDER_HEAVY" if is_raider else "REPUBLIC_HEAVY") if is_heavy
			else ("RAIDER" if is_raider else "REPUBLIC")
		)
	)
	if _turret_glb_cache.has(cache_key):
		var cached = _turret_glb_cache[cache_key]
		if cached != null and is_instance_valid(cached):
			return (cached as Node3D).duplicate()
	var res_path: String = (
		custom_turret_path if not custom_turret_path.is_empty()
		else (
			("res://assets/models/pd_turret_vaelor_heavy.glb" if is_raider else "res://assets/models/pd_turret_republic_heavy.glb") if is_heavy
			else ("res://assets/models/pd_turret_raider.glb" if is_raider else "res://assets/models/pd_turret_republic.glb")
		)
	)
	var model_instance: Node = null
	if ResourceLoader.exists(res_path):
		var scene_res: Resource = ResourceLoader.load(res_path)
		if scene_res != null and scene_res is PackedScene:
			model_instance = (scene_res as PackedScene).instantiate()
	if model_instance == null:
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		if not FileAccess.file_exists(abs_path):
			return null
		var gltf_doc: GLTFDocument = GLTFDocument.new()
		var gltf_state: GLTFState = GLTFState.new()
		if gltf_doc.append_from_file(abs_path, gltf_state) != OK:
			return null
		model_instance = gltf_doc.generate_scene(gltf_state)
	if model_instance == null or not (model_instance is Node3D):
		return null
	var template: Node3D = model_instance as Node3D
	_turret_glb_cache[cache_key] = template
	return template.duplicate()


static func _create_glb_pd_turret(
	parent: Node3D,
	mount_pos: Vector3,
	accent_color: Color,
	is_raider: bool,
	turret_scale: float = 0.85,
	is_heavy: bool = false,
	custom_turret_path: String = ""
) -> Node3D:
	# High-detail Meshy PBR twin/quad-railgun turret that slews in yaw, pitches slightly, recoils, and fires from exact barrel tips!
	var model_3d: Node3D = _load_glb_turret_template(is_raider, is_heavy, custom_turret_path)
	if model_3d == null and is_heavy:
		model_3d = _load_glb_turret_template(is_raider, false)
		is_heavy = false
	if model_3d == null:
		return _create_articulated_pd_turret(parent, mount_pos, accent_color, is_raider, turret_scale)

	var base: Node3D = Node3D.new()
	base.position = mount_pos
	parent.add_child(base)

	var yaw_pivot: Node3D = Node3D.new()
	base.add_child(yaw_pivot)

	var pitch_pivot: Node3D = Node3D.new()
	pitch_pivot.name = "PitchPivot"
	yaw_pivot.add_child(pitch_pivot)

	if is_heavy:
		# Heavy capital quad-barrel turret GLBs are unit-length (1.0 along +Z barrels);
		# normalize to 1.90 units at scale 1.0, rotate +90° around Y so barrels point +X, and seat ring flush at y=0.
		var h_sf: float = turret_scale * 1.90
		var y_lift: float = (0.339 if is_raider else 0.246) * h_sf
		model_3d.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		model_3d.scale = Vector3(h_sf, h_sf, h_sf)
		model_3d.position = Vector3(0.12 * turret_scale, y_lift, 0.0)
	else:
		# Standard Meshy turret GLB has twin barrels pointing -X and bottom ring at y=-0.34;
		# rotate 180° around Y so barrels point +X, seat ring flush at y=0, and center pivot over the circular barbette!
		model_3d.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		model_3d.scale = Vector3(turret_scale, turret_scale, turret_scale)
		model_3d.position = Vector3(0.18 * turret_scale, 0.34 * turret_scale, 0.0)
	pitch_pivot.add_child(model_3d)

	# Exact muzzle tip anchor at the front of the railgun barrels
	var muzzle: Node3D = Node3D.new()
	muzzle.name = "MuzzlePoint"
	if is_heavy:
		muzzle.position = Vector3(1.08 * turret_scale, (0.56 if is_raider else 0.44) * turret_scale, 0.0)
	else:
		muzzle.position = Vector3(1.12 * turret_scale, (0.48 if is_raider else 0.42) * turret_scale, 0.0)
	pitch_pivot.add_child(muzzle)

	var flash: MeshInstance3D = MeshInstance3D.new()
	flash.name = "MuzzleFlash"
	var fm: SphereMesh = SphereMesh.new()
	fm.radius = 0.09 * turret_scale
	fm.height = 0.18 * turret_scale
	fm.material = _make_emissive_mat(accent_color, 5.0)
	flash.mesh = fm
	flash.visible = false
	muzzle.add_child(flash)

	return yaw_pivot


static func _create_articulated_pd_turret(
	parent: Node3D,
	mount_pos: Vector3,
	accent_color: Color,
	is_raider: bool,
	turret_scale: float = 1.0
) -> Node3D:
	# Sleek, flush-seated multi-part PBR twin-barrel PD railgun turret that visibly slews (yaw + pitch) and recoils!
	var armor_mat: StandardMaterial3D = (
		_make_metal_mat(Color(0.18, 0.15, 0.16), 0.68, 0.38) if is_raider
		else _make_metal_mat(Color(0.27, 0.32, 0.39), 0.72, 0.30)
	)
	var trim_mat: StandardMaterial3D = (
		_make_metal_mat(Color(0.42, 0.13, 0.13), 0.55, 0.40) if is_raider
		else _make_metal_mat(Color(0.46, 0.53, 0.62), 0.75, 0.28)
	)
	var barrel_mat: StandardMaterial3D = _make_metal_mat(Color(0.11, 0.12, 0.15), 0.82, 0.26)
	var rail_glow_mat: StandardMaterial3D = _make_emissive_mat(accent_color, 2.2)

	# Fixed armored barbette base embedded slightly into the deck so it never floats
	var base: Node3D = Node3D.new()
	base.position = mount_pos
	parent.add_child(base)

	var barbette: MeshInstance3D = MeshInstance3D.new()
	var b_cyl: CylinderMesh = CylinderMesh.new()
	b_cyl.top_radius = 0.24 * turret_scale
	b_cyl.bottom_radius = 0.30 * turret_scale
	b_cyl.height = 0.26 * turret_scale
	b_cyl.radial_segments = 16
	b_cyl.material = armor_mat
	barbette.mesh = b_cyl
	barbette.position = Vector3(0.0, 0.02 * turret_scale, 0.0)
	base.add_child(barbette)

	# Rotating Yaw Pivot (returned as the turret handle)
	var yaw_pivot: Node3D = Node3D.new()
	yaw_pivot.position = Vector3(0.0, 0.14 * turret_scale, 0.0)
	base.add_child(yaw_pivot)

	# Sleek faceted turret cupola
	var cupola: MeshInstance3D = MeshInstance3D.new()
	var c_cyl: CylinderMesh = CylinderMesh.new()
	c_cyl.top_radius = 0.17 * turret_scale
	c_cyl.bottom_radius = 0.22 * turret_scale
	c_cyl.height = 0.14 * turret_scale
	c_cyl.radial_segments = 8
	c_cyl.material = trim_mat
	cupola.mesh = c_cyl
	cupola.position = Vector3(-0.02 * turret_scale, 0.06 * turret_scale, 0.0)
	yaw_pivot.add_child(cupola)

	# Elevating Pitch Cradle (rotates around local Z to elevate/depress barrels onto target missile)
	var pitch_pivot: Node3D = Node3D.new()
	pitch_pivot.name = "PitchPivot"
	pitch_pivot.position = Vector3(0.08 * turret_scale, 0.08 * turret_scale, 0.0)
	yaw_pivot.add_child(pitch_pivot)

	var breech: MeshInstance3D = _add_box(
		pitch_pivot,
		Vector3(0.24 * turret_scale, 0.10 * turret_scale, 0.20 * turret_scale),
		Vector3(0.06 * turret_scale, 0.0, 0.0),
		armor_mat
	)
	breech.name = "Breech"

	var barrel_len: float = 0.72 * turret_scale
	for z_sign in [-1.0, 1.0]:
		var barrel: MeshInstance3D = MeshInstance3D.new()
		var bar_cyl: CylinderMesh = CylinderMesh.new()
		bar_cyl.top_radius = 0.026 * turret_scale
		bar_cyl.bottom_radius = 0.036 * turret_scale
		bar_cyl.height = barrel_len
		bar_cyl.radial_segments = 10
		bar_cyl.material = barrel_mat
		barrel.mesh = bar_cyl
		barrel.rotation_degrees = Vector3(0.0, 0.0, -90.0)
		barrel.position = Vector3(0.14 * turret_scale + barrel_len * 0.5, 0.0, z_sign * 0.065 * turret_scale)
		pitch_pivot.add_child(barrel)

	# Subtle glowing electromagnetic accelerator rail between the twin barrels
	_add_box(
		pitch_pivot,
		Vector3(barrel_len * 0.78, 0.016 * turret_scale, 0.022 * turret_scale),
		Vector3(0.14 * turret_scale + barrel_len * 0.44, 0.0, 0.0),
		rail_glow_mat
	)

	# Exact muzzle tip anchor for tracers & muzzle flash!
	var muzzle: Node3D = Node3D.new()
	muzzle.name = "MuzzlePoint"
	muzzle.position = Vector3(0.14 * turret_scale + barrel_len, 0.0, 0.0)
	pitch_pivot.add_child(muzzle)

	var flash: MeshInstance3D = MeshInstance3D.new()
	flash.name = "MuzzleFlash"
	var fm: SphereMesh = SphereMesh.new()
	fm.radius = 0.08 * turret_scale
	fm.height = 0.16 * turret_scale
	fm.material = _make_emissive_mat(accent_color, 4.8)
	flash.mesh = fm
	flash.visible = false
	muzzle.add_child(flash)

	return yaw_pivot


static func _create_invisible_pd_hardpoint(
	parent: Node3D,
	mount_pos: Vector3,
	accent_color: Color
) -> Node3D:
	var hardpoint: Node3D = Node3D.new()
	hardpoint.position = mount_pos
	parent.add_child(hardpoint)

	var flash: MeshInstance3D = MeshInstance3D.new()
	flash.name = "MuzzleFlash"
	var fm: SphereMesh = SphereMesh.new()
	fm.radius = 0.10
	fm.height = 0.20
	fm.material = _make_emissive_mat(accent_color, 4.2)
	flash.mesh = fm
	flash.visible = false
	hardpoint.add_child(flash)
	return hardpoint


static func _compute_combined_aabb(node: Node3D) -> AABB:
	var combined: AABB = AABB()
	var has_any: bool = false
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi: MeshInstance3D = child as MeshInstance3D
			var local_aabb: AABB = mi.get_aabb()
			var transformed: AABB = mi.transform * local_aabb
			combined = transformed if not has_any else combined.merge(transformed)
			has_any = true
		elif child is Node3D:
			var sub: AABB = _compute_combined_aabb(child as Node3D)
			if sub.size.length_squared() > 0.0:
				var transformed: AABB = (child as Node3D).transform * sub
				combined = transformed if not has_any else combined.merge(transformed)
				has_any = true
	return combined


static func _make_metal_mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	return mat


static func _make_emissive_mat(color: Color, energy: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat


static func _make_exhaust_shader_mat(core: Color, outer: Color) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	var shader: Shader = Shader.new()
	shader.code = EXHAUST_SHADER_CODE
	mat.shader = shader
	mat.set_shader_parameter("core_color", core)
	mat.set_shader_parameter("outer_color", outer)
	mat.set_shader_parameter("burn_intensity", 0.6)
	return mat


static func build_3d_missile(variant: String = "RAIDER") -> Node3D:
	# High-detail Meshy PBR 3D space combat missile oriented nose-forward along +X, drive bell at -X.
	# Variants: "RAIDER" (crimson/charcoal anti-ship), "REPUBLIC_STRIKE" (naval white/cyan), "COUNTER_MISSILE" (compact amber-gold).
	var glb_missile: Node3D = _try_load_glb_missile(variant)
	if glb_missile != null:
		return glb_missile

	var root: Node3D = Node3D.new()
	var is_cm: bool = (variant == "COUNTER_MISSILE" or variant == "RAIDER_CM")
	var is_raider_cm: bool = (variant == "RAIDER_CM")
	var is_raider: bool = (variant == "RAIDER")
	var is_mirage: bool = (variant == "REPUBLIC_MIRAGE")

	var body_len: float = 1.45 if is_cm else 2.25
	var body_rad: float = 0.11 if is_cm else 0.16
	var plume_len: float = 2.4 if is_cm else 3.8

	var body_mat: StandardMaterial3D = (
		_make_metal_mat(Color(0.18, 0.16, 0.19), 0.62, 0.36) if is_raider
		else (
			_make_metal_mat(Color(0.28, 0.32, 0.38), 0.68, 0.30) if is_cm
			else _make_metal_mat(Color(0.68, 0.74, 0.80), 0.65, 0.28)
		)
	)
	var trim_mat: StandardMaterial3D = (
		_make_metal_mat(Color(0.58, 0.14, 0.14), 0.45, 0.40) if is_raider
		else (
			_make_metal_mat(Color(0.86, 0.62, 0.16), 0.55, 0.34) if is_cm
			else _make_metal_mat(Color(0.16, 0.48, 0.68), 0.55, 0.32)
		)
	)
	var dark_mat: StandardMaterial3D = _make_metal_mat(Color(0.08, 0.09, 0.11), 0.55, 0.45)

	var seeker_color: Color = (
		Color(1.0, 0.24, 0.14) if is_raider
		else (Color(1.0, 0.80, 0.25) if is_cm else Color(0.28, 0.94, 1.0))
	)
	var seeker_mat: StandardMaterial3D = _make_emissive_mat(seeker_color, 4.5)

	var exhaust_core: Color = (
		Color(1.0, 0.94, 0.72, 1.0) if (is_raider or is_raider_cm)
		else (
			Color(1.0, 0.98, 0.82, 1.0) if is_cm
			else (Color(0.86, 0.90, 1.0, 1.0) if is_mirage else Color(0.90, 0.98, 1.0, 1.0))
		)
	)
	var exhaust_outer: Color = (
		Color(1.0, 0.30, 0.10, 0.96) if (is_raider or is_raider_cm)
		else (
			Color(1.0, 0.68, 0.16, 0.95) if is_cm
			else (Color(0.46, 0.42, 1.0, 0.95) if is_mirage else Color(0.18, 0.78, 1.0, 0.95))
		)
	)
	var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(exhaust_core, exhaust_outer)
	exhaust_mat.set_shader_parameter("burn_intensity", 2.2)

	# 1. Main cylindrical multi-stage fuselage (oriented along X)
	var body: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = body_rad
	cyl.bottom_radius = body_rad * 1.05
	cyl.height = body_len
	cyl.radial_segments = 16
	cyl.material = body_mat
	body.mesh = cyl
	body.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	root.add_child(body)

	# 2. Pointed ogive seeker nosecone (+X)
	var nose_len: float = body_len * 0.36
	var nose: MeshInstance3D = MeshInstance3D.new()
	var nose_mesh: CylinderMesh = CylinderMesh.new()
	nose_mesh.top_radius = 0.012
	nose_mesh.bottom_radius = body_rad
	nose_mesh.height = nose_len
	nose_mesh.radial_segments = 16
	nose_mesh.material = dark_mat
	nose.mesh = nose_mesh
	nose.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	nose.position = Vector3(body_len * 0.5 + nose_len * 0.5, 0.0, 0.0)
	root.add_child(nose)

	# 3. Glowing laser/gravitic seeker optic ring & faction warhead band
	var optic: MeshInstance3D = MeshInstance3D.new()
	var optic_mesh: CylinderMesh = CylinderMesh.new()
	optic_mesh.top_radius = body_rad * 0.88
	optic_mesh.bottom_radius = body_rad * 0.98
	optic_mesh.height = nose_len * 0.22
	optic_mesh.radial_segments = 16
	optic_mesh.material = seeker_mat
	optic.mesh = optic_mesh
	optic.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	optic.position = Vector3(body_len * 0.5 + nose_len * 0.14, 0.0, 0.0)
	root.add_child(optic)

	var stripe: MeshInstance3D = MeshInstance3D.new()
	var stripe_mesh: CylinderMesh = CylinderMesh.new()
	stripe_mesh.top_radius = body_rad * 1.04
	stripe_mesh.bottom_radius = body_rad * 1.04
	stripe_mesh.height = body_len * 0.20
	stripe_mesh.radial_segments = 16
	stripe_mesh.material = trim_mat
	stripe.mesh = stripe_mesh
	stripe.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	stripe.position = Vector3(body_len * 0.16, 0.0, 0.0)
	root.add_child(stripe)

	# 4. Cruciform X-wing aft stabilizer fins + forward RCS canards (45-deg canted)
	for fin_idx in range(4):
		var angle_rad: float = deg_to_rad(45.0 + float(fin_idx) * 90.0)
		var fin_pivot: Node3D = Node3D.new()
		fin_pivot.rotation = Vector3(angle_rad, 0.0, 0.0)
		root.add_child(fin_pivot)

		var aft_fin: MeshInstance3D = _add_box(
			fin_pivot,
			Vector3(body_len * 0.28, body_rad * 1.95, 0.032),
			Vector3(-body_len * 0.34, body_rad * 1.45, 0.0),
			trim_mat
		)
		aft_fin.rotation_degrees = Vector3(0.0, 0.0, 24.0)

		var canard: MeshInstance3D = _add_box(
			fin_pivot,
			Vector3(body_len * 0.13, body_rad * 0.95, 0.024),
			Vector3(body_len * 0.36, body_rad * 1.10, 0.0),
			dark_mat
		)
		canard.rotation_degrees = Vector3(0.0, 0.0, 28.0)

	# 5. Sculpted aft drive nozzle bell + glowing thruster throat + volumetric plasma exhaust plume
	var bell: MeshInstance3D = MeshInstance3D.new()
	var bell_mesh: CylinderMesh = CylinderMesh.new()
	bell_mesh.top_radius = body_rad * 0.85
	bell_mesh.bottom_radius = body_rad * 1.18
	bell_mesh.height = body_rad * 1.9
	bell_mesh.radial_segments = 16
	bell_mesh.material = dark_mat
	bell.mesh = bell_mesh
	bell.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	bell.position = Vector3(-body_len * 0.5 - body_rad * 0.75, 0.0, 0.0)
	root.add_child(bell)

	var core: MeshInstance3D = MeshInstance3D.new()
	var core_mesh: SphereMesh = SphereMesh.new()
	core_mesh.radius = body_rad * 0.80
	core_mesh.height = body_rad * 1.60
	core_mesh.material = seeker_mat
	core.mesh = core_mesh
	core.position = Vector3(-body_len * 0.5 - body_rad * 1.35, 0.0, 0.0)
	root.add_child(core)

	_add_plume_only(
		root,
		Vector3(-body_len * 0.5 - body_rad * 1.5, 0.0, 0.0),
		body_rad * 1.05,
		plume_len,
		exhaust_mat
	)

	return root


static func missile_id_to_3d_variant(missile_id: String, stage: int = 1) -> String:
	match missile_id:
		"vhn_scythe":
			return "VAELOR_SCYTHE_STAGE2" if stage >= 2 else "VAELOR_SCYTHE"
		"rans_glaive":
			return "REPUBLIC_GLAIVE_STAGE2" if stage >= 2 else "REPUBLIC_GLAIVE"
		"vhn_iron_pike":
			return "RAIDER"
		"tdf_frontier":
			return "TDF_FRONTIER"
		"ashari_viper":
			return "ASHARI_VIPER"
		"vhn_talon_cm":
			return "RAIDER_CM"
		"rans_sparrow_cm":
			return "COUNTER_MISSILE"
		_:
			return "REPUBLIC_STRIKE"


static func _try_load_glb_missile(variant: String) -> Node3D:
	var is_cm: bool = (variant == "COUNTER_MISSILE" or variant == "RAIDER_CM")
	var is_raider_cm: bool = (variant == "RAIDER_CM")
	var is_scythe: bool = (variant == "VAELOR_SCYTHE")
	var is_scythe_s2: bool = (variant == "VAELOR_SCYTHE_STAGE2")
	var is_glaive: bool = (variant == "REPUBLIC_GLAIVE")
	var is_glaive_s2: bool = (variant == "REPUBLIC_GLAIVE_STAGE2")
	var is_mirage: bool = (variant == "REPUBLIC_MIRAGE")
	var is_tdf_frontier: bool = (variant == "TDF_FRONTIER")
	var is_ashari_viper: bool = (variant == "ASHARI_VIPER")
	var is_raider: bool = (variant == "RAIDER" or is_scythe or is_scythe_s2 or is_tdf_frontier or is_ashari_viper)
	var res_path: String = "res://assets/models/missile_republic_strike.glb"
	var target_len: float = 0.92
	var plume_len: float = 1.75
	var plume_rad: float = 0.068
	var yaw_deg: float = 180.0
	if is_raider_cm:
		res_path = "res://assets/models/missile_raider_cm.glb"
		target_len = 0.64
		plume_len = 1.25
		plume_rad = 0.048
	elif is_tdf_frontier:
		res_path = "res://assets/models/missile_tdf_frontier.glb"
		target_len = 0.78
		plume_len = 1.45
		plume_rad = 0.062
		yaw_deg = 180.0
	elif is_ashari_viper:
		res_path = "res://assets/models/missile_ashari_viper.glb"
		target_len = 0.90
		plume_len = 1.85
		plume_rad = 0.068
		yaw_deg = 180.0
	elif is_scythe:
		res_path = "res://assets/models/missile_vaelor_scythe.glb"
		target_len = 1.32
		plume_len = 2.35
		plume_rad = 0.088
		yaw_deg = 0.0
	elif is_scythe_s2:
		res_path = "res://assets/models/missile_vaelor_scythe_stage2.glb"
		target_len = 0.88
		plume_len = 1.95
		plume_rad = 0.068
		yaw_deg = 0.0
	elif is_glaive:
		res_path = "res://assets/models/missile_republic_glaive.glb"
		target_len = 1.32
		plume_len = 2.35
		plume_rad = 0.085
		yaw_deg = 180.0
	elif is_glaive_s2:
		res_path = "res://assets/models/missile_republic_glaive_stage2.glb"
		target_len = 0.88
		plume_len = 1.95
		plume_rad = 0.066
		yaw_deg = 180.0
	elif is_mirage:
		res_path = "res://assets/models/missile_republic_mirage.glb"
		target_len = 1.24
		plume_len = 2.15
		plume_rad = 0.080
		yaw_deg = 180.0
	elif variant == "RAIDER":
		res_path = "res://assets/models/missile_raider.glb"
	elif is_cm:
		res_path = "res://assets/models/missile_republic_cm.glb"
		target_len = 0.64
		plume_len = 1.25
		plume_rad = 0.048

	var template: Node3D = _missile_glb_cache.get(res_path, null)
	if template == null or not is_instance_valid(template):
		var loaded: Node = null
		if ResourceLoader.exists(res_path):
			var scene_res: Resource = ResourceLoader.load(res_path)
			if scene_res != null and scene_res is PackedScene:
				loaded = (scene_res as PackedScene).instantiate()
		if loaded == null:
			var abs_path: String = ProjectSettings.globalize_path(res_path)
			if not FileAccess.file_exists(abs_path):
				return null
			var gltf_doc: GLTFDocument = GLTFDocument.new()
			var gltf_state: GLTFState = GLTFState.new()
			if gltf_doc.append_from_file(abs_path, gltf_state) != OK:
				return null
			loaded = gltf_doc.generate_scene(gltf_state)
		if loaded == null or not (loaded is Node3D):
			return null
		template = loaded as Node3D
		var aabb: AABB = _compute_combined_aabb(template)
		var max_axis: float = maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
		if max_axis > 1.0e-4:
			var sf: float = target_len / max_axis
			template.scale = Vector3(sf, sf, sf)
			template.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
			var rot_center: Vector3 = Basis(Vector3.UP, deg_to_rad(yaw_deg)) * (aabb.get_center() * sf)
			template.position = -rot_center
		_missile_glb_cache[res_path] = template

	var root: Node3D = Node3D.new()
	var model_copy: Node3D = template.duplicate() as Node3D
	root.add_child(model_copy)

	var exhaust_core: Color = (
		Color(1.0, 0.94, 0.72, 1.0) if (is_raider or is_raider_cm)
		else (
			Color(1.0, 0.98, 0.82, 1.0) if is_cm
			else (Color(0.86, 0.90, 1.0, 1.0) if is_mirage else Color(0.90, 0.98, 1.0, 1.0))
		)
	)
	var exhaust_outer: Color = (
		Color(1.0, 0.30, 0.10, 0.96) if (is_raider or is_raider_cm)
		else (
			Color(1.0, 0.68, 0.16, 0.95) if is_cm
			else (Color(0.46, 0.42, 1.0, 0.95) if is_mirage else Color(0.18, 0.78, 1.0, 0.95))
		)
	)
	var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(exhaust_core, exhaust_outer)
	exhaust_mat.set_shader_parameter("burn_intensity", 2.3)

	_add_plume_only(
		root,
		Vector3(-target_len * 0.48, 0.0, 0.0),
		plume_rad,
		plume_len,
		exhaust_mat
	)
	return root


static func build_shattered_glb_wreckage(
	source_ship: Node3D,
	piece_count: int = 12,
	rng: RandomNumberGenerator = null
) -> Array[Dictionary]:
	# Shatters the actual high-poly 2K PBR GLB hull mesh into jagged Voronoi wreckage pieces
	# sharing the original vertex/UV buffers and PBR texture for full detail with zero stutter.
	var results: Array[Dictionary] = []
	if source_ship == null or not is_instance_valid(source_ship):
		return results
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = 4242

	var meshes: Array[MeshInstance3D] = []
	_collect_glb_meshes(source_ship, meshes)
	if meshes.is_empty():
		return results

	# Pick the main hull mesh (largest vertex count)
	var hull_mi: MeshInstance3D = meshes[0]
	var best_vcount: int = 0
	for mi in meshes:
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var va: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			if va.size() > best_vcount:
				best_vcount = va.size()
				hull_mi = mi
	if hull_mi.mesh == null or hull_mi.mesh.get_surface_count() == 0:
		return results

	var surf_arrays: Array = hull_mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = surf_arrays[Mesh.ARRAY_VERTEX]
	if verts.is_empty():
		return results
	var indices: PackedInt32Array = surf_arrays[Mesh.ARRAY_INDEX]
	var has_indices: bool = not indices.is_empty()
	var tri_count: int = indices.size() / 3 if has_indices else verts.size() / 3
	if tri_count < 12:
		return results

	var mesh_aabb: AABB = hull_mi.get_aabb()
	var seeds: Array[Vector3] = []
	for _s in range(piece_count):
		seeds.append(Vector3(
			rng.randf_range(mesh_aabb.position.x, mesh_aabb.end.x),
			rng.randf_range(mesh_aabb.position.y, mesh_aabb.end.y),
			rng.randf_range(mesh_aabb.position.z, mesh_aabb.end.z)
		))

	var buckets: Array[PackedInt32Array] = []
	var centroid_sums: Array[Vector3] = []
	var centroid_counts: Array[int] = []
	for _b in range(piece_count):
		buckets.append(PackedInt32Array())
		centroid_sums.append(Vector3.ZERO)
		centroid_counts.append(0)

	for t in range(tri_count):
		var i0: int = indices[t * 3] if has_indices else (t * 3)
		var i1: int = indices[t * 3 + 1] if has_indices else (t * 3 + 1)
		var i2: int = indices[t * 3 + 2] if has_indices else (t * 3 + 2)
		var c: Vector3 = (verts[i0] + verts[i1] + verts[i2]) * 0.333333
		var best_idx: int = 0
		var best_d2: float = c.distance_squared_to(seeds[0])
		for s_idx in range(1, piece_count):
			var d2: float = c.distance_squared_to(seeds[s_idx])
			if d2 < best_d2:
				best_d2 = d2
				best_idx = s_idx
		var b: PackedInt32Array = buckets[best_idx]
		b.append(i0)
		b.append(i1)
		b.append(i2)
		buckets[best_idx] = b
		centroid_sums[best_idx] += c
		centroid_counts[best_idx] += 1

	# Scorched 2-sided clone of the ship's real 2K PBR material so hollow torn hull interiors render cleanly
	var base_mat: Material = hull_mi.get_active_material(0)
	var scorched_mat: Material = null
	if base_mat != null:
		scorched_mat = base_mat.duplicate()
		if scorched_mat is StandardMaterial3D:
			var sm: StandardMaterial3D = scorched_mat as StandardMaterial3D
			sm.cull_mode = BaseMaterial3D.CULL_DISABLED
			sm.albedo_color = sm.albedo_color.darkened(0.28)
			sm.roughness = minf(1.0, sm.roughness + 0.18)

	var ember_mat: StandardMaterial3D = _make_emissive_mat(Color(1.0, 0.38, 0.08), 3.6)
	var mesh_world_xf: Transform3D = hull_mi.global_transform
	var ship_center: Vector3 = source_ship.global_position

	for b_idx in range(piece_count):
		var idx_arr: PackedInt32Array = buckets[b_idx]
		if idx_arr.size() < 9 or centroid_counts[b_idx] <= 0:
			continue
		var local_centroid: Vector3 = centroid_sums[b_idx] / float(centroid_counts[b_idx])
		var world_centroid: Vector3 = mesh_world_xf * local_centroid

		var chunk_arrays: Array = surf_arrays.duplicate()
		chunk_arrays[Mesh.ARRAY_INDEX] = idx_arr
		var chunk_mesh: ArrayMesh = ArrayMesh.new()
		chunk_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, chunk_arrays)
		if scorched_mat != null:
			chunk_mesh.surface_set_material(0, scorched_mat)

		var pivot: Node3D = Node3D.new()
		pivot.position = world_centroid

		var mi_chunk: MeshInstance3D = MeshInstance3D.new()
		mi_chunk.mesh = chunk_mesh
		# Keep exact world orientation & scale of the original GLB hull while pivoting around fragment centroid
		mi_chunk.transform = Transform3D(mesh_world_xf.basis, mesh_world_xf.origin - world_centroid)
		pivot.add_child(mi_chunk)

		# Small glowing molten breach ember nestled inside the torn hull section
		if b_idx % 2 == 0:
			var ember: MeshInstance3D = MeshInstance3D.new()
			var es: SphereMesh = SphereMesh.new()
			es.radius = rng.randf_range(0.14, 0.30)
			es.height = es.radius * 2.0
			es.material = ember_mat
			ember.mesh = es
			pivot.add_child(ember)

		var out_dir: Vector3 = world_centroid - ship_center
		if out_dir.length_squared() < 0.01:
			out_dir = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		out_dir = out_dir.normalized()

		results.append({
			"node": pivot,
			"vel": out_dir * rng.randf_range(1.4, 4.6),
			"rot_vel": Vector3(
				rng.randf_range(-0.9, 0.9),
				rng.randf_range(-0.9, 0.9),
				rng.randf_range(-0.9, 0.9)
			)
		})

	return results


static func _collect_glb_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var mi: MeshInstance3D = node as MeshInstance3D
		# Ignore small muzzle flash spheres or procedural exhaust cones
		if mi.name != "MuzzleFlash" and not (mi.mesh is CylinderMesh) and not (mi.mesh is SphereMesh) and not (mi.mesh is QuadMesh):
			out.append(mi)
	for child in node.get_children():
		_collect_glb_meshes(child, out)


static func _keep_largest_mesh_island(model_root: Node3D) -> void:
	# Strips secondary disconnected ship meshes baked into a multi-ship concept GLB (e.g. raider_cruiser.glb)
	var meshes: Array[MeshInstance3D] = []
	_collect_glb_meshes(model_root, meshes)
	for mi in meshes:
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var arr: Array = mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if verts.is_empty() or indices.size() < 9:
			continue
		var pos_to_rep: Dictionary = {}
		var parent: PackedInt32Array = PackedInt32Array()
		parent.resize(verts.size())
		for i in range(verts.size()):
			var v: Vector3 = verts[i]
			var key: Vector3i = Vector3i(roundi(v.x * 500.0), roundi(v.y * 500.0), roundi(v.z * 500.0))
			if pos_to_rep.has(key):
				parent[i] = pos_to_rep[key]
			else:
				pos_to_rep[key] = i
				parent[i] = i
		for t in range(0, indices.size(), 3):
			_uf_union(parent, indices[t], indices[t + 1])
			_uf_union(parent, indices[t + 1], indices[t + 2])
		var comp_counts: Dictionary = {}
		var best_root: int = -1
		var best_count: int = -1
		for t in range(0, indices.size(), 3):
			var r: int = _uf_find(parent, indices[t])
			var c: int = comp_counts.get(r, 0) + 1
			comp_counts[r] = c
			if c > best_count:
				best_count = c
				best_root = r
		if comp_counts.size() <= 1:
			continue
		var filtered_idx: PackedInt32Array = PackedInt32Array()
		for t in range(0, indices.size(), 3):
			if _uf_find(parent, indices[t]) == best_root:
				filtered_idx.append(indices[t])
				filtered_idx.append(indices[t + 1])
				filtered_idx.append(indices[t + 2])
		var new_arr: Array = arr.duplicate()
		new_arr[Mesh.ARRAY_INDEX] = filtered_idx
		var mat: Material = mi.get_active_material(0)
		var clean_mesh: ArrayMesh = ArrayMesh.new()
		clean_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, new_arr)
		if mat != null:
			clean_mesh.surface_set_material(0, mat)
		mi.mesh = clean_mesh


static func _uf_find(p: PackedInt32Array, x: int) -> int:
	while p[x] != x:
		p[x] = p[p[x]]
		x = p[x]
	return x


static func _uf_union(p: PackedInt32Array, a: int, b: int) -> void:
	var ra: int = _uf_find(p, a)
	var rb: int = _uf_find(p, b)
	if ra != rb:
		p[rb] = ra


static func build_marine_boarding_shuttle() -> Dictionary:
	# Republic Navy Marine Boarding Pinnace ("RANS Talon-1") — auto-loads Meshy GLB once generated
	var glb_result: Dictionary = _try_load_glb_ship(
		"res://assets/models/marine_shuttle.glb",
		3.6,
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.22, 0.84, 1.0, 0.92),
		Color(0.45, 0.95, 1.0),
		false,
		[
			Vector3(-1.78, 0.10, -0.48),
			Vector3(-1.78, 0.10, 0.48),
			Vector3(-1.78, -0.22, -0.48),
			Vector3(-1.78, -0.22, 0.48)
		],
		0.11,
		"",
		false,
		[],
		true
	)
	if not glb_result.is_empty():
		return glb_result

	var root: Node3D = Node3D.new()
	var hull_mat: StandardMaterial3D = _make_metal_mat(Color(0.25, 0.30, 0.38), 0.65, 0.32)
	var white_mat: StandardMaterial3D = _make_metal_mat(Color(0.72, 0.78, 0.85), 0.55, 0.30)
	var dark_mat: StandardMaterial3D = _make_metal_mat(Color(0.10, 0.13, 0.18), 0.55, 0.45)
	var glow_mat: StandardMaterial3D = _make_emissive_mat(Color(0.28, 0.92, 1.0), 3.4)

	# Armored faceted marine troop bay & cockpit prow (+X forward)
	_add_box(root, Vector3(2.5, 0.85, 1.35), Vector3(-0.1, 0.0, 0.0), hull_mat)
	_add_box(root, Vector3(1.5, 0.52, 1.15), Vector3(0.45, 0.28, 0.0), white_mat)
	_add_box(root, Vector3(0.42, 0.16, 0.78), Vector3(1.05, 0.34, 0.0), glow_mat)

	# Prominent forward circular magnetic breaching / docking airlock collar
	var collar: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.48
	cm.height = 0.45
	cm.radial_segments = 16
	cm.material = dark_mat
	collar.mesh = cm
	collar.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	collar.position = Vector3(1.38, -0.04, 0.0)
	root.add_child(collar)

	var lock_ring: MeshInstance3D = MeshInstance3D.new()
	var lm: TorusMesh = TorusMesh.new()
	lm.inner_radius = 0.32
	lm.outer_radius = 0.42
	lm.material = glow_mat
	lock_ring.mesh = lm
	lock_ring.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	lock_ring.position = Vector3(1.62, -0.04, 0.0)
	root.add_child(lock_ring)

	# Downward-canted armored twin thruster nacelles + cyan plasma plumes
	var plumes: Array[Node3D] = []
	var exhaust_mat: ShaderMaterial = _make_exhaust_shader_mat(
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.22, 0.84, 1.0, 0.92)
	)
	for z_sign in [-1.0, 1.0]:
		var pod: MeshInstance3D = _add_box(root, Vector3(1.45, 0.44, 0.52), Vector3(-0.55, -0.18, z_sign * 0.95), white_mat)
		pod.rotation_degrees = Vector3(z_sign * 14.0, 0.0, 0.0)
		plumes.append(_add_plume_only(root, Vector3(-1.32, -0.22, z_sign * 0.95), 0.16, 1.8, exhaust_mat))

	return {
		"root": root,
		"plumes": plumes,
		"exhaust_mat": exhaust_mat,
		"pd_turrets": []
	}
