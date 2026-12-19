extends RefCounted

const EPSILON: float = 1.0e-9

var _sample_interval_seconds: float
var _capacity: int
var _times: PackedFloat64Array = PackedFloat64Array()
var _positions: Array = []
var _velocities: Array = []
var _accelerations: Array = []
var _count: int = 0
var _write_index: int = 0


func _init(sample_interval_seconds: float, retention_seconds: float) -> void:
	assert(sample_interval_seconds > 0.0, "Snapshot interval must be positive.")
	assert(retention_seconds >= sample_interval_seconds, "History must retain at least one interval.")
	_sample_interval_seconds = sample_interval_seconds
	_capacity = ceili(retention_seconds / sample_interval_seconds) + 1
	_times.resize(_capacity)
	_positions.resize(_capacity)
	_velocities.resize(_capacity)
	_accelerations.resize(_capacity)


func append_snapshot(
	time_seconds: float,
	position: PackedFloat64Array,
	velocity: PackedFloat64Array,
	acceleration: PackedFloat64Array
) -> void:
	_validate_vector(position)
	_validate_vector(velocity)
	_validate_vector(acceleration)
	if _count > 0:
		var previous_index: int = (_write_index - 1 + _capacity) % _capacity
		assert(
			time_seconds > _times[previous_index] + EPSILON,
			"Snapshot times must increase strictly."
		)
		assert(
			absf(time_seconds - _times[previous_index] - _sample_interval_seconds) <= EPSILON,
			"Snapshots must match the configured cadence."
		)

	_times[_write_index] = time_seconds
	_positions[_write_index] = _copy_vector(position)
	_velocities[_write_index] = _copy_vector(velocity)
	_accelerations[_write_index] = _copy_vector(acceleration)
	_write_index = (_write_index + 1) % _capacity
	_count = mini(_count + 1, _capacity)


func sample_at(time_seconds: float) -> Dictionary:
	if _count == 0:
		return {"available": false}

	var oldest_index: int = _physical_index(0)
	var newest_index: int = _physical_index(_count - 1)
	var oldest_time: float = _times[oldest_index]
	var newest_time: float = _times[newest_index]
	if time_seconds < oldest_time - EPSILON or time_seconds > newest_time + EPSILON:
		return {"available": false}
	if time_seconds <= oldest_time:
		return _sample_from_index(oldest_index, oldest_time)
	if time_seconds >= newest_time:
		return _sample_from_index(newest_index, newest_time)

	for upper_offset in range(1, _count):
		var upper_index: int = _physical_index(upper_offset)
		var upper_time: float = _times[upper_index]
		if time_seconds <= upper_time:
			var lower_index: int = _physical_index(upper_offset - 1)
			var lower_time: float = _times[lower_index]
			var interpolation: float = (
				(time_seconds - lower_time) / (upper_time - lower_time)
			)
			return {
				"available": true,
				"time_seconds": time_seconds,
				"position": _interpolate_vector(
					_positions[lower_index],
					_positions[upper_index],
					interpolation
				),
				"velocity": _interpolate_vector(
					_velocities[lower_index],
					_velocities[upper_index],
					interpolation
				),
				"acceleration": _interpolate_vector(
					_accelerations[lower_index],
					_accelerations[upper_index],
					interpolation
				)
			}

	return {"available": false}


func _physical_index(chronological_offset: int) -> int:
	return (_write_index - _count + chronological_offset + _capacity) % _capacity


func _sample_from_index(index: int, sample_time: float) -> Dictionary:
	return {
		"available": true,
		"time_seconds": sample_time,
		"position": _copy_vector(_positions[index]),
		"velocity": _copy_vector(_velocities[index]),
		"acceleration": _copy_vector(_accelerations[index])
	}


func _interpolate_vector(
	lower: PackedFloat64Array,
	upper: PackedFloat64Array,
	weight: float
) -> PackedFloat64Array:
	return PackedFloat64Array([
		lower[0] + (upper[0] - lower[0]) * weight,
		lower[1] + (upper[1] - lower[1]) * weight
	])


func _copy_vector(value: PackedFloat64Array) -> PackedFloat64Array:
	return PackedFloat64Array([value[0], value[1]])


func _validate_vector(value: PackedFloat64Array) -> void:
	assert(value.size() == 2, "Simulation vectors must contain exactly two components.")
