extends SceneTree

const SimulationManager = preload("res://scripts/simulation_manager.gd")
const TacticalMath = preload("res://scripts/tactical_math.gd")

const LIGHT_SPEED_MPS: float = 299792458.0
const FIXED_STEP_SECONDS: float = 0.5
const HISTORY_RETENTION_SECONDS: float = 600.0
var failures: int = 0


func _initialize() -> void:
	var normal_run: Dictionary = _run_scenario(1.0, FIXED_STEP_SECONDS)
	var compressed_run: Dictionary = _run_scenario(10.0, FIXED_STEP_SECONDS / 10.0)
	_check_near(
		normal_run["sim_time_seconds"],
		compressed_run["sim_time_seconds"],
		1.0e-12,
		"Simulation time is independent of presentation compression"
	)
	_check_vector_near(
		normal_run["probe_position"],
		compressed_run["probe_position"],
		1.0e-12,
		"Entity state is independent of presentation compression"
	)
	_check_near(
		normal_run["friendly_attack_arrival"],
		compressed_run["friendly_attack_arrival"],
		1.0e-12,
		"Friendly attack timing is independent of presentation compression"
	)

	if failures == 0:
		print("Mission timeline integration tests passed.")
		quit(0)
	else:
		push_error("%d mission timeline test(s) failed." % failures)
		quit(1)


func _run_scenario(time_multiplier: float, real_frame_seconds: float) -> Dictionary:
	var manager = SimulationManager.new(
		-8.0 * 60.0,
		FIXED_STEP_SECONDS,
		HISTORY_RETENTION_SECONDS
	)
	var light_minute_m: float = LIGHT_SPEED_MPS * 60.0
	manager.register_entity(
		"anomaly",
		_vector(6.0 * light_minute_m, 0.0),
		_vector(0.0, 0.0),
		_vector(0.0, 0.0)
	)
	manager.register_entity(
		"forward_wing",
		_vector(2.0 * light_minute_m, 0.0),
		_vector(0.0, 0.0),
		_vector(0.0, 0.0)
	)
	manager.register_entity(
		"cruisers",
		_vector(8.0 * light_minute_m, 0.0),
		_vector(0.0, 0.0),
		_vector(0.0, 0.0)
	)
	manager.register_entity(
		"probe",
		_vector(0.0, 0.0),
		_vector(1000.0, -250.0),
		_vector(0.0, 0.0)
	)

	_advance_to(manager, 0.0, real_frame_seconds, time_multiplier)
	var interpolated_probe: Dictionary = manager.sample_entity("probe", -479.75)
	_check(
		interpolated_probe.get("available", false),
		"Snapshot history interpolates between samples"
	)
	_check_vector_near(
		interpolated_probe["position"],
		_vector(250.0, -62.5),
		1.0e-12,
		"Interpolated probe position"
	)
	var anomaly_delay: float = TacticalMath.light_delay_seconds(6.0 * light_minute_m)
	_check_near(anomaly_delay, 360.0, 1.0e-12, "Anomaly report is six minutes stale")
	var anomaly_sample: Dictionary = manager.sample_entity(
		"anomaly",
		manager.sim_time_seconds - anomaly_delay
	)
	_check(anomaly_sample.get("available", false), "Pre-mission history resolves the anomaly track")
	_check_near(anomaly_sample["time_seconds"], -360.0, 1.0e-12, "Anomaly observation timestamp")

	var forward_delay: float = TacticalMath.light_delay_seconds(2.0 * light_minute_m)
	var forward_reveal_time: float = 6.0 * 60.0
	var forward_observed_time: float = forward_reveal_time + forward_delay
	_advance_to(manager, forward_observed_time, real_frame_seconds, time_multiplier)
	var forward_sample: Dictionary = manager.sample_entity(
		"forward_wing",
		manager.sim_time_seconds - forward_delay
	)
	_check(forward_sample.get("available", false), "Delayed destroyer reveal resolves from history")
	_check_near(forward_sample["time_seconds"], forward_reveal_time, 1.0e-12, "Destroyer reveal observation")

	var cruiser_delay: float = TacticalMath.light_delay_seconds(8.0 * light_minute_m)
	var cruiser_launch_time: float = 6.0 * 60.0
	var cruiser_launch_observed_time: float = cruiser_launch_time + cruiser_delay
	_advance_to(manager, cruiser_launch_observed_time, real_frame_seconds, time_multiplier)
	var cruiser_sample: Dictionary = manager.sample_entity(
		"cruisers",
		manager.sim_time_seconds - cruiser_delay
	)
	_check(cruiser_sample.get("available", false), "Delayed cruiser launch resolves from history")
	_check_near(
		cruiser_sample["time_seconds"],
		cruiser_launch_time,
		1.0e-12,
		"Cruiser launch observation"
	)

	var missile_speed: float = 0.4 * LIGHT_SPEED_MPS
	var friendly_attack_solution: Dictionary = TacticalMath.solve_intercept(
		_vector(2.0 * light_minute_m, 0.0),
		_vector(0.0, 0.0),
		_vector(0.0, 0.0),
		_vector(0.0, 0.0),
		missile_speed
	)
	_check(friendly_attack_solution.get("reachable", false), "Friendly attack has an intercept solution")
	var friendly_order_delay: float = 60.0
	var friendly_attack_arrival: float = (
		forward_observed_time
		+ friendly_order_delay
		+ friendly_attack_solution["time_seconds"]
	)
	_check_near(
		friendly_attack_arrival,
		14.0 * 60.0,
		1.0e-12,
		"Friendly attack arrives at T+14 minutes"
	)

	var enemy_missile_flight: float = (8.0 * light_minute_m) / missile_speed
	var enemy_salvo_impact: float = cruiser_launch_time + enemy_missile_flight
	_check_near(enemy_salvo_impact, 26.0 * 60.0, 1.0e-12, "Enemy salvo impact at T+26 minutes")
	_advance_to(manager, enemy_salvo_impact, real_frame_seconds, time_multiplier)

	var final_probe_state: Dictionary = manager.get_entity_state("probe")
	var expired_history: Dictionary = manager.sample_entity("anomaly", -8.0 * 60.0)
	_check(
		not expired_history.get("available", true),
		"History older than the retention window is unavailable"
	)

	return {
		"sim_time_seconds": manager.sim_time_seconds,
		"probe_position": final_probe_state["position"],
		"friendly_attack_arrival": friendly_attack_arrival
	}


func _advance_to(
	manager: RefCounted,
	target_time_seconds: float,
	real_frame_seconds: float,
	time_multiplier: float
) -> void:
	while manager.sim_time_seconds < target_time_seconds - 1.0e-9:
		var remaining_sim_seconds: float = target_time_seconds - manager.sim_time_seconds
		var frame_sim_seconds: float = minf(
			real_frame_seconds * time_multiplier,
			remaining_sim_seconds
		)
		manager.advance_frame(frame_sim_seconds / time_multiplier, time_multiplier)


func _vector(x: float, y: float) -> PackedFloat64Array:
	return PackedFloat64Array([x, y])


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + description)


func _check_near(
	actual: float,
	expected: float,
	tolerance: float,
	description: String
) -> void:
	var allowed_error: float = tolerance * maxf(1.0, absf(expected))
	_check(
		absf(actual - expected) <= allowed_error,
		"%s (expected %s, got %s)" % [description, expected, actual]
	)


func _check_vector_near(
	actual: PackedFloat64Array,
	expected: PackedFloat64Array,
	tolerance: float,
	description: String
) -> void:
	_check_near(actual[0], expected[0], tolerance, description + " x")
	_check_near(actual[1], expected[1], tolerance, description + " y")
