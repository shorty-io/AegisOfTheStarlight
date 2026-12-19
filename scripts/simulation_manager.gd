extends RefCounted

const SnapshotHistory = preload("res://scripts/snapshot_history.gd")
const TacticalMath = preload("res://scripts/tactical_math.gd")
const ACCUMULATOR_EPSILON: float = 1.0e-9

var sim_time_seconds: float
var fixed_step_seconds: float
var history_retention_seconds: float
var _accumulator_seconds: float = 0.0
var _entities: Dictionary = {}
var _histories: Dictionary = {}


func _init(
	start_time_seconds: float = 0.0,
	fixed_step: float = 0.5,
	history_retention: float = 600.0
) -> void:
	assert(fixed_step > 0.0, "Simulation step must be positive.")
	assert(history_retention >= fixed_step, "History must retain at least one simulation step.")
	sim_time_seconds = start_time_seconds
	fixed_step_seconds = fixed_step
	history_retention_seconds = history_retention


func register_entity(
	entity_id: String,
	position: PackedFloat64Array,
	velocity: PackedFloat64Array,
	acceleration: PackedFloat64Array
) -> void:
	assert(not entity_id.is_empty(), "Entity ID must not be empty.")
	assert(not _entities.has(entity_id), "Entity ID must be unique.")
	_validate_vector(position)
	_validate_vector(velocity)
	_validate_vector(acceleration)

	_entities[entity_id] = {
		"position": _copy_vector(position),
		"velocity": _copy_vector(velocity),
		"acceleration": _copy_vector(acceleration)
	}
	var history = SnapshotHistory.new(fixed_step_seconds, history_retention_seconds)
	history.append_snapshot(
		sim_time_seconds,
		position,
		velocity,
		acceleration
	)
	_histories[entity_id] = history


func advance_frame(
	real_delta_seconds: float,
	time_multiplier: float,
	before_step: Callable = Callable()
) -> int:
	assert(real_delta_seconds >= 0.0, "Frame delta must not be negative.")
	assert(time_multiplier >= 0.0, "Time multiplier must not be negative.")
	_accumulator_seconds += real_delta_seconds * time_multiplier
	var steps: int = 0
	while _accumulator_seconds + ACCUMULATOR_EPSILON >= fixed_step_seconds:
		if before_step.is_valid():
			before_step.call()
		_step_simulation()
		_accumulator_seconds = maxf(
			0.0,
			_accumulator_seconds - fixed_step_seconds
		)
		steps += 1
	return steps


func set_entity_acceleration(
	entity_id: String,
	acceleration: PackedFloat64Array
) -> void:
	assert(_entities.has(entity_id), "Unknown entity ID: " + entity_id)
	_validate_vector(acceleration)
	var state: Dictionary = _entities[entity_id]
	state["acceleration"] = _copy_vector(acceleration)
	_entities[entity_id] = state


func get_entity_state(entity_id: String) -> Dictionary:
	assert(_entities.has(entity_id), "Unknown entity ID: " + entity_id)
	var state: Dictionary = _entities[entity_id]
	return {
		"position": _copy_vector(state["position"]),
		"velocity": _copy_vector(state["velocity"]),
		"acceleration": _copy_vector(state["acceleration"])
	}


func sample_entity(entity_id: String, sample_time_seconds: float) -> Dictionary:
	assert(_histories.has(entity_id), "Unknown entity ID: " + entity_id)
	return _histories[entity_id].sample_at(sample_time_seconds)


func _step_simulation() -> void:
	var next_time: float = sim_time_seconds + fixed_step_seconds
	for entity_id in _entities:
		var state: Dictionary = _entities[entity_id]
		var next_position: PackedFloat64Array = TacticalMath.advance_position(
			state["position"],
			state["velocity"],
			state["acceleration"],
			fixed_step_seconds
		)
		var next_velocity: PackedFloat64Array = TacticalMath.advance_velocity(
			state["velocity"],
			state["acceleration"],
			fixed_step_seconds
		)
		state["position"] = next_position
		state["velocity"] = next_velocity
		_entities[entity_id] = state
		_histories[entity_id].append_snapshot(
			next_time,
			next_position,
			next_velocity,
			state["acceleration"]
		)
	sim_time_seconds = next_time


func _copy_vector(value: PackedFloat64Array) -> PackedFloat64Array:
	return PackedFloat64Array([value[0], value[1]])


func _validate_vector(value: PackedFloat64Array) -> void:
	assert(value.size() == 2, "Simulation vectors must contain exactly two components.")
