extends SceneTree

const TacticalMath = preload("res://scripts/tactical_math.gd")

const LIGHT_SPEED_MPS: float = 299792458.0
var failures: int = 0


func _initialize() -> void:
	_test_newtonian_motion()
	_test_light_delay_and_precision()
	_test_delayed_track_prediction()
	_test_missile_intercept()
	_test_proportional_navigation()
	_test_electronic_warfare()

	if failures == 0:
		print("All tactical math tests passed.")
		quit(0)
	else:
		push_error("%d tactical math test(s) failed." % failures)
		quit(1)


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


func _vector(x: float, y: float) -> PackedFloat64Array:
	return PackedFloat64Array([x, y])


func _check_vector_near(
	actual: PackedFloat64Array,
	expected: PackedFloat64Array,
	tolerance: float,
	description: String
) -> void:
	_check_near(actual[0], expected[0], tolerance, description + " x")
	_check_near(actual[1], expected[1], tolerance, description + " y")


func _test_newtonian_motion() -> void:
	var position: PackedFloat64Array = _vector(1.0, 2.0)
	var velocity: PackedFloat64Array = _vector(10.0, -2.0)
	var acceleration: PackedFloat64Array = _vector(2.0, 4.0)
	var next_position: PackedFloat64Array = TacticalMath.advance_position(
		position,
		velocity,
		acceleration,
		3.0
	)
	var next_velocity: PackedFloat64Array = TacticalMath.advance_velocity(
		velocity,
		acceleration,
		3.0
	)
	_check_vector_near(next_position, _vector(40.0, 14.0), 1.0e-12, "Newtonian position")
	_check_vector_near(next_velocity, _vector(16.0, 10.0), 1.0e-12, "Newtonian velocity")

	var one_step: PackedFloat64Array = TacticalMath.advance_position(
		position,
		velocity,
		acceleration,
		10.0
	)
	var split_position: PackedFloat64Array = position
	var split_velocity: PackedFloat64Array = velocity
	for _step in range(10):
		split_position = TacticalMath.advance_position(
			split_position,
			split_velocity,
			acceleration,
			1.0
		)
		split_velocity = TacticalMath.advance_velocity(
			split_velocity,
			acceleration,
			1.0
		)
	_check_vector_near(one_step, split_position, 1.0e-12, "Time-step subdivision")


func _test_light_delay_and_precision() -> void:
	var light_minute_m: float = LIGHT_SPEED_MPS * 60.0
	_check_near(
		TacticalMath.light_delay_seconds(8.0 * light_minute_m),
		480.0,
		1.0e-12,
		"Eight light-minute sensor delay"
	)
	_check_near(
		TacticalMath.light_delay_seconds(2.0 * light_minute_m),
		120.0,
		1.0e-12,
		"Two light-minute sensor delay"
	)

	var distant_position: PackedFloat64Array = _vector(8.0 * light_minute_m, 0.0)
	var one_meter_offset: PackedFloat64Array = TacticalMath.advance_position(
		distant_position,
		_vector(0.0, 0.0),
		_vector(0.0, 0.0),
		0.0
	)
	one_meter_offset[0] += 1.0
	var recovered_offset: PackedFloat64Array = PackedFloat64Array([
		one_meter_offset[0] - distant_position[0],
		one_meter_offset[1] - distant_position[1]
	])
	_check_vector_near(
		recovered_offset,
		_vector(1.0, 0.0),
		1.0e-12,
		"Double-precision meter offset at tactical range"
	)


func _test_delayed_track_prediction() -> void:
	var predicted: PackedFloat64Array = TacticalMath.extrapolate_position(
		_vector(100.0, 200.0),
		_vector(10.0, -5.0),
		_vector(2.0, 4.0),
		3.0
	)
	_check_vector_near(predicted, _vector(139.0, 203.0), 1.0e-12, "Delayed position prediction")
	_check_near(
		TacticalMath.uncertainty_radius(5.0, 2.0, 1.0, 3.0),
		15.5,
		1.0e-12,
		"Uncertainty growth"
	)


func _test_missile_intercept() -> void:
	var light_minute_m: float = LIGHT_SPEED_MPS * 60.0
	var stationary_eight_light_minutes: Dictionary = TacticalMath.solve_intercept(
		_vector(8.0 * light_minute_m, 0.0),
		_vector(0.0, 0.0),
		_vector(0.0, 0.0),
		_vector(0.0, 0.0),
		0.4 * LIGHT_SPEED_MPS
	)
	_check(stationary_eight_light_minutes.get("reachable", false), "Stationary 8 LM target reachable")
	_check_near(
		stationary_eight_light_minutes["time_seconds"],
		1200.0,
		1.0e-12,
		"Eight light-minute missile ETA"
	)

	var receding_target: Dictionary = TacticalMath.solve_intercept(
		_vector(8.0 * light_minute_m, 0.0),
		_vector(0.0, 0.0),
		_vector(0.1 * LIGHT_SPEED_MPS, 0.0),
		_vector(0.0, 0.0),
		0.4 * LIGHT_SPEED_MPS
	)
	_check(receding_target.get("reachable", false), "Slower receding target reachable")
	_check_near(
		receding_target["time_seconds"],
		1600.0,
		1.0e-12,
		"Receding target lead time"
	)

	var faster_receding_target: Dictionary = TacticalMath.solve_intercept(
		_vector(8.0 * light_minute_m, 0.0),
		_vector(0.0, 0.0),
		_vector(0.5 * LIGHT_SPEED_MPS, 0.0),
		_vector(0.0, 0.0),
		0.4 * LIGHT_SPEED_MPS
	)
	_check(
		not faster_receding_target.get("reachable", true),
		"Faster receding target has no intercept"
	)


func _test_proportional_navigation() -> void:
	var command: PackedFloat64Array = TacticalMath.proportional_navigation_acceleration(
		_vector(100.0, 0.0),
		_vector(-10.0, 10.0),
		_vector(10.0, 0.0),
		3.0,
		2.0
	)
	_check_vector_near(command, _vector(0.0, 2.0), 1.0e-12, "Bounded PN turn direction")


func _test_electronic_warfare() -> void:
	var clean_track: float = TacticalMath.track_quality(10.0, 0.0, 0.0, 1.0)
	var jammed_track: float = TacticalMath.track_quality(10.0, 10.0, 0.0, 1.0)
	var decoyed_track: float = TacticalMath.track_quality(10.0, 0.0, 10.0, 1.0)
	_check(clean_track > jammed_track, "Jamming lowers track quality")
	_check(clean_track > decoyed_track, "Decoys lower track quality")
	_check_near(
		TacticalMath.hit_probability(0.8, jammed_track),
		0.8 * jammed_track,
		1.0e-12,
		"EW modifies hit probability"
	)
