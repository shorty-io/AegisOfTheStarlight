extends Node2D

const SimulationManager = preload("res://scripts/simulation_manager.gd")
const TacticalMath = preload("res://scripts/tactical_math.gd")
const LIGHT_SPEED_MPS: float = 299792458.0
const LIGHT_MINUTE_M: float = LIGHT_SPEED_MPS * 60.0
const PRE_MISSION_HISTORY_SECONDS: float = 480.0
const ENEMY_LAUNCH_TIME_SECONDS: float = 360.0
const FRIENDLY_LAUNCH_TIME_SECONDS: float = 540.0
const ENEMY_IMPACT_TIME_SECONDS: float = 1560.0
const MISSILE_SPEED_MPS: float = LIGHT_SPEED_MPS * 0.4
const COLOR_BACKGROUND: Color = Color(0.018, 0.035, 0.065)
const COLOR_GRID: Color = Color(0.15, 0.24, 0.34, 0.48)
const COLOR_FRIENDLY: Color = Color(0.3, 0.8, 1.0)
const COLOR_ANOMALY: Color = Color(0.35, 0.95, 0.85)
const COLOR_ENEMY: Color = Color(1.0, 0.4, 0.34)
const COLOR_PREDICTION: Color = Color(1.0, 0.8, 0.28)
const COLOR_ENEMY_MISSILE: Color = Color(1.0, 0.35, 0.3)
const COLOR_FRIENDLY_MISSILE: Color = Color(0.45, 0.95, 0.5)

var _simulation
var _time_multiplier: float = 1.0
var _paused: bool = false
var _missile_tracks: Dictionary = {}
var _enemy_missile_capture_attempted: bool = false
var _friendly_missile_capture_attempted: bool = false
var _mission_events: Array[Dictionary] = [
	{"time": 360.0, "label": "Enemy destroyers reveal; cruisers launch"},
	{"time": 480.0, "label": "Destroyer contact reaches Warspite"},
	{"time": 540.0, "label": "Friendly missile strike launches"},
	{"time": 840.0, "label": "Salvo warning; friendly strike arrives"},
	{"time": 1560.0, "label": "Incoming salvo reaches the task group"}
]


func _ready() -> void:
	_simulation = SimulationManager.new(
		-PRE_MISSION_HISTORY_SECONDS,
		0.5,
		600.0
	)
	_register_scenario_entities()
	_simulation.advance_frame(PRE_MISSION_HISTORY_SECONDS, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	if not _paused:
		_simulation.advance_frame(delta, _time_multiplier)
		_capture_missile_tracks()
	queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return

	match event.keycode:
		KEY_SPACE:
			_paused = not _paused
		KEY_1:
			_time_multiplier = 1.0
		KEY_4:
			_time_multiplier = 4.0
		KEY_0:
			_time_multiplier = 10.0
		_:
			return
	queue_redraw()


func _register_scenario_entities() -> void:
	var zero: PackedFloat64Array = _vector(0.0, 0.0)
	var enemy_speed: float = LIGHT_SPEED_MPS * 0.01
	_register_at_mission_start(
		"warspite",
		_vector(0.0, 0.0),
		zero,
		zero
	)
	_register_at_mission_start(
		"spitfire",
		_vector(-0.025 * LIGHT_MINUTE_M, 0.02 * LIGHT_MINUTE_M),
		_vector(0.0, -0.001 * LIGHT_SPEED_MPS),
		zero
	)
	_register_at_mission_start(
		"gallant",
		_vector(-0.025 * LIGHT_MINUTE_M, -0.02 * LIGHT_MINUTE_M),
		_vector(0.0, 0.001 * LIGHT_SPEED_MPS),
		zero
	)
	_register_at_mission_start(
		"anomaly",
		_vector(6.0 * LIGHT_MINUTE_M, 0.0),
		_vector(-0.45 * enemy_speed, 0.2 * enemy_speed),
		zero
	)
	_register_at_mission_start(
		"forward_wing",
		_vector(2.0 * LIGHT_MINUTE_M, 0.0),
		_vector(-enemy_speed, 0.3 * enemy_speed),
		zero
	)
	_register_at_mission_start(
		"cruisers",
		_vector(8.0 * LIGHT_MINUTE_M, 0.0),
		_vector(-0.25 * enemy_speed, -0.1 * enemy_speed),
		zero
	)


func _register_at_mission_start(
	entity_id: String,
	position_at_mission_start: PackedFloat64Array,
	velocity: PackedFloat64Array,
	acceleration: PackedFloat64Array
) -> void:
	var position_at_pre_roll: PackedFloat64Array = TacticalMath.advance_position(
		position_at_mission_start,
		_vector(-velocity[0], -velocity[1]),
		_vector(0.0, 0.0),
		PRE_MISSION_HISTORY_SECONDS
	)
	_simulation.register_entity(
		entity_id,
		position_at_pre_roll,
		velocity,
		acceleration
	)


func _capture_missile_tracks() -> void:
	if (
		not _enemy_missile_capture_attempted
		and _simulation.sim_time_seconds >= ENEMY_LAUNCH_TIME_SECONDS
	):
		_enemy_missile_capture_attempted = true
		_create_missile_track(
			"enemy",
			"cruisers",
			"warspite",
			ENEMY_LAUNCH_TIME_SECONDS,
			COLOR_ENEMY_MISSILE
		)
	if (
		not _friendly_missile_capture_attempted
		and _simulation.sim_time_seconds >= FRIENDLY_LAUNCH_TIME_SECONDS
	):
		_friendly_missile_capture_attempted = true
		_create_missile_track(
			"friendly",
			"spitfire",
			"forward_wing",
			FRIENDLY_LAUNCH_TIME_SECONDS,
			COLOR_FRIENDLY_MISSILE
		)


func _create_missile_track(
	track_id: String,
	launcher_id: String,
	target_id: String,
	launch_time: float,
	color: Color
) -> void:
	var launcher: Dictionary = _simulation.sample_entity(launcher_id, launch_time)
	var target: Dictionary = _simulation.sample_entity(target_id, launch_time)
	if not launcher.get("available", false) or not target.get("available", false):
		push_error("Cannot initialize %s missile track from missing history." % track_id)
		return

	var solution: Dictionary = TacticalMath.solve_intercept(
		target["position"],
		launcher["position"],
		target["velocity"],
		launcher["velocity"],
		MISSILE_SPEED_MPS
	)
	if not solution.get("reachable", false):
		push_error("No intercept solution for %s missile track." % track_id)
		return

	_missile_tracks[track_id] = {
		"launch_time": launch_time,
		"flight_time": solution["time_seconds"],
		"start": launcher["position"],
		"target": solution["aim_point"],
		"color": color
	}


func _draw() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), COLOR_BACKGROUND, true)
	var scale_px_per_light_minute: float = minf(
		viewport_size.x * 0.78 / 11.0,
		viewport_size.y * 0.7 / 7.0
	)
	var origin: Vector2 = Vector2(viewport_size.x * 0.08, viewport_size.y * 0.56)

	_draw_range_grid(origin, scale_px_per_light_minute)
	_draw_planet(origin, scale_px_per_light_minute)
	_draw_friendly_group(origin, scale_px_per_light_minute)
	_draw_contacts(origin, scale_px_per_light_minute)
	_draw_missile_tracks(origin, scale_px_per_light_minute)
	_draw_hud(viewport_size)


func _draw_range_grid(origin: Vector2, scale_px_per_light_minute: float) -> void:
	for radius_light_minutes in [2.0, 4.0, 6.0, 8.0]:
		var radius_px: float = radius_light_minutes * scale_px_per_light_minute
		draw_arc(origin, radius_px, 0.0, TAU, 96, COLOR_GRID, 1.0)
		draw_string(
			ThemeDB.fallback_font,
			origin + Vector2(radius_px, 0.0) + Vector2(4.0, -4.0),
			"%d lm" % int(radius_light_minutes),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			12,
			COLOR_GRID
		)


func _draw_planet(origin: Vector2, scale_px_per_light_minute: float) -> void:
	var planet_position: PackedFloat64Array = _vector(10.0 * LIGHT_MINUTE_M, 0.0)
	var screen_position: Vector2 = _to_screen(
		planet_position,
		origin,
		scale_px_per_light_minute
	)
	draw_circle(screen_position, 14.0, Color(0.2, 0.45, 0.72))
	draw_arc(screen_position, 20.0, 0.0, TAU, 48, Color(0.35, 0.65, 0.9), 1.0)
	draw_string(
		ThemeDB.fallback_font,
		screen_position + Vector2(18.0, 5.0),
		"Caledon Prime",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		13,
		Color(0.55, 0.72, 0.9)
	)


func _draw_friendly_group(origin: Vector2, scale_px_per_light_minute: float) -> void:
	var warspite: Dictionary = _simulation.get_entity_state("warspite")
	var spitfire: Dictionary = _simulation.get_entity_state("spitfire")
	var gallant: Dictionary = _simulation.get_entity_state("gallant")
	_draw_ship(warspite["position"], origin, scale_px_per_light_minute, COLOR_FRIENDLY, 9.0)
	_draw_ship(spitfire["position"], origin, scale_px_per_light_minute, COLOR_FRIENDLY, 6.0)
	_draw_ship(gallant["position"], origin, scale_px_per_light_minute, COLOR_FRIENDLY, 6.0)
	var label_position: Vector2 = _to_screen(warspite["position"], origin, scale_px_per_light_minute)
	draw_string(
		ThemeDB.fallback_font,
		label_position + Vector2(12.0, -12.0),
		"Task Group 14.2",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		13,
		COLOR_FRIENDLY
	)


func _draw_contacts(origin: Vector2, scale_px_per_light_minute: float) -> void:
	var time_now: float = _simulation.sim_time_seconds
	_draw_contact(
		"anomaly",
		"Anomalous Ghost",
		COLOR_ANOMALY,
		time_now,
		origin,
		scale_px_per_light_minute,
		0.08 * LIGHT_MINUTE_M
	)
	if time_now >= 480.0:
		_draw_contact(
			"forward_wing",
			"Destroyer wing",
			COLOR_ENEMY,
			time_now,
			origin,
			scale_px_per_light_minute,
			0.06 * LIGHT_MINUTE_M
		)
	if time_now >= 840.0:
		_draw_contact(
			"cruisers",
			"Missile cruisers",
			COLOR_ENEMY,
			time_now,
			origin,
			scale_px_per_light_minute,
			0.1 * LIGHT_MINUTE_M
		)


func _draw_contact(
	entity_id: String,
	label: String,
	color: Color,
	time_now: float,
	origin: Vector2,
	scale_px_per_light_minute: float,
	base_uncertainty_m: float
) -> void:
	var current_state: Dictionary = _simulation.get_entity_state(entity_id)
	var flagship_state: Dictionary = _simulation.get_entity_state("warspite")
	var distance_m: float = _distance(current_state["position"], flagship_state["position"])
	var delay_seconds: float = TacticalMath.light_delay_seconds(distance_m)
	var historical: Dictionary = _simulation.sample_entity(
		entity_id,
		time_now - delay_seconds
	)
	if not historical.get("available", false):
		return

	var predicted_position: PackedFloat64Array = TacticalMath.extrapolate_position(
		historical["position"],
		historical["velocity"],
		historical["acceleration"],
		delay_seconds
	)
	var uncertainty_m: float = TacticalMath.uncertainty_radius(
		base_uncertainty_m,
		0.001 * LIGHT_SPEED_MPS,
		20.0,
		delay_seconds
	)
	var ghost_screen: Vector2 = _to_screen(
		historical["position"],
		origin,
		scale_px_per_light_minute
	)
	var predicted_screen: Vector2 = _to_screen(
		predicted_position,
		origin,
		scale_px_per_light_minute
	)
	var uncertainty_px: float = uncertainty_m / LIGHT_MINUTE_M * scale_px_per_light_minute

	_draw_dashed_line(ghost_screen, predicted_screen, color, 1.5, 5.0)
	draw_arc(ghost_screen, 7.0, 0.0, TAU, 24, Color(color, 0.55), 1.5)
	draw_arc(
		predicted_screen,
		maxf(uncertainty_px, 4.0),
		0.0,
		TAU,
		40,
		COLOR_PREDICTION,
		1.2
	)
	draw_line(
		predicted_screen + Vector2(-5.0, 0.0),
		predicted_screen + Vector2(5.0, 0.0),
		COLOR_PREDICTION,
		1.5
	)
	draw_line(
		predicted_screen + Vector2(0.0, -5.0),
		predicted_screen + Vector2(0.0, 5.0),
		COLOR_PREDICTION,
		1.5
	)
	draw_string(
		ThemeDB.fallback_font,
		predicted_screen + Vector2(10.0, -8.0),
		"%s  %.1f min lag" % [label, delay_seconds / 60.0],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		12,
		color
	)


func _draw_missile_tracks(origin: Vector2, scale_px_per_light_minute: float) -> void:
	for track_id in _missile_tracks:
		var track: Dictionary = _missile_tracks[track_id]
		var elapsed: float = _simulation.sim_time_seconds - track["launch_time"]
		var progress: float = clampf(elapsed / track["flight_time"], 0.0, 1.0)
		var start_screen: Vector2 = _to_screen(
			track["start"],
			origin,
			scale_px_per_light_minute
		)
		var target_screen: Vector2 = _to_screen(
			track["target"],
			origin,
			scale_px_per_light_minute
		)
		var missile_screen: Vector2 = start_screen.lerp(target_screen, progress)
		draw_line(start_screen, target_screen, Color(track["color"], 0.45), 1.0)
		draw_circle(missile_screen, 5.0, track["color"])
		draw_string(
			ThemeDB.fallback_font,
			missile_screen + Vector2(8.0, -8.0),
			"%s missile  %.0f%%" % [track_id.capitalize(), progress * 100.0],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			12,
			track["color"]
		)


func _draw_ship(
	position: PackedFloat64Array,
	origin: Vector2,
	scale_px_per_light_minute: float,
	color: Color,
	radius: float
) -> void:
	draw_circle(_to_screen(position, origin, scale_px_per_light_minute), radius, color)


func _draw_dashed_line(
	start: Vector2,
	finish: Vector2,
	color: Color,
	width: float,
	dash_length: float
) -> void:
	var line: Vector2 = finish - start
	var line_length: float = line.length()
	if line_length <= 0.0:
		return
	var direction: Vector2 = line / line_length
	var cursor: float = 0.0
	while cursor < line_length:
		var dash_end: float = minf(cursor + dash_length, line_length)
		draw_line(
			start + direction * cursor,
			start + direction * dash_end,
			color,
			width
		)
		cursor += dash_length * 2.0


func _draw_hud(viewport_size: Vector2) -> void:
	var status: String = "PAUSED" if _paused else str(_time_multiplier) + "x"
	var header: String = "MISSION 01: DIPLOMATIC IMMUNITY  |  %s  |  %s" % [
		_format_mission_time(_simulation.sim_time_seconds),
		status
	]
	draw_string(
		ThemeDB.fallback_font,
		Vector2(24.0, 28.0),
		header,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		17,
		Color(0.82, 0.91, 1.0)
	)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(24.0, 50.0),
		"Next: " + _next_event_text(),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		13,
		Color(0.66, 0.78, 0.9)
	)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(24.0, viewport_size.y - 20.0),
		"Space: pause   1: 1x   4: 4x   0: 10x   |   Ghost = historical   Crosshair/ring = prediction/uncertainty",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		12,
		Color(0.58, 0.7, 0.82)
	)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(24.0, viewport_size.y - 40.0),
		"Missile markers show constant-speed lead solutions; hits and damage are not simulated.",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		12,
		Color(0.58, 0.7, 0.82)
	)


func _next_event_text() -> String:
	for mission_event in _mission_events:
		if _simulation.sim_time_seconds < mission_event["time"]:
			var remaining_seconds: float = mission_event["time"] - _simulation.sim_time_seconds
			return "%s in %s" % [
				mission_event["label"],
				_format_duration(remaining_seconds)
			]
	return "Mission 01 salvo resolved"


func _format_mission_time(time_seconds: float) -> String:
	return "T+%s" % _format_duration(maxf(time_seconds, 0.0))


func _format_duration(time_seconds: float) -> String:
	var total_seconds: int = int(floor(time_seconds))
	var minutes: int = total_seconds / 60
	var seconds: int = total_seconds % 60
	return "%02d:%02d" % [minutes, seconds]


func _to_screen(
	position: PackedFloat64Array,
	origin: Vector2,
	scale_px_per_light_minute: float
) -> Vector2:
	return origin + Vector2(
		position[0] / LIGHT_MINUTE_M,
		-position[1] / LIGHT_MINUTE_M
	) * scale_px_per_light_minute


func _distance(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var dx: float = a[0] - b[0]
	var dy: float = a[1] - b[1]
	return sqrt(dx * dx + dy * dy)


func _vector(x: float, y: float) -> PackedFloat64Array:
	return PackedFloat64Array([x, y])
