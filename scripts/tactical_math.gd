extends RefCounted

const LIGHT_SPEED_MPS: float = 299792458.0
const EPSILON: float = 1.0e-12


static func _vector(x: float, y: float) -> PackedFloat64Array:
	return PackedFloat64Array([x, y])


static func _validate_vector(value: PackedFloat64Array) -> void:
	assert(value.size() == 2, "Simulation vectors must contain exactly two components.")


static func _add(a: PackedFloat64Array, b: PackedFloat64Array) -> PackedFloat64Array:
	return _vector(a[0] + b[0], a[1] + b[1])


static func _subtract(a: PackedFloat64Array, b: PackedFloat64Array) -> PackedFloat64Array:
	return _vector(a[0] - b[0], a[1] - b[1])


static func _scale(value: PackedFloat64Array, scalar: float) -> PackedFloat64Array:
	return _vector(value[0] * scalar, value[1] * scalar)


static func _dot(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	return a[0] * b[0] + a[1] * b[1]


static func _cross_2d(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	return a[0] * b[1] - a[1] * b[0]


static func _length_squared(value: PackedFloat64Array) -> float:
	return _dot(value, value)


static func advance_position(
	position: PackedFloat64Array,
	velocity: PackedFloat64Array,
	acceleration: PackedFloat64Array,
	dt: float
) -> PackedFloat64Array:
	_validate_vector(position)
	_validate_vector(velocity)
	_validate_vector(acceleration)
	assert(dt >= 0.0, "Simulation step must not be negative.")
	return _add(
		_add(position, _scale(velocity, dt)),
		_scale(acceleration, 0.5 * dt * dt)
	)


static func advance_velocity(
	velocity: PackedFloat64Array,
	acceleration: PackedFloat64Array,
	dt: float
) -> PackedFloat64Array:
	_validate_vector(velocity)
	_validate_vector(acceleration)
	assert(dt >= 0.0, "Simulation step must not be negative.")
	return _add(velocity, _scale(acceleration, dt))


static func light_delay_seconds(distance_m: float) -> float:
	assert(distance_m >= 0.0, "Sensor distance must not be negative.")
	return distance_m / LIGHT_SPEED_MPS


static func extrapolate_position(
	observed_position: PackedFloat64Array,
	observed_velocity: PackedFloat64Array,
	estimated_acceleration: PackedFloat64Array,
	delay_seconds: float
) -> PackedFloat64Array:
	_validate_vector(observed_position)
	_validate_vector(observed_velocity)
	_validate_vector(estimated_acceleration)
	assert(delay_seconds >= 0.0, "Sensor delay must not be negative.")
	return advance_position(
		observed_position,
		observed_velocity,
		estimated_acceleration,
		delay_seconds
	)


static func uncertainty_radius(
	base_uncertainty_m: float,
	velocity_error_mps: float,
	acceleration_error_mps2: float,
	delay_seconds: float
) -> float:
	assert(base_uncertainty_m >= 0.0, "Base uncertainty must not be negative.")
	assert(velocity_error_mps >= 0.0, "Velocity error must not be negative.")
	assert(acceleration_error_mps2 >= 0.0, "Acceleration error must not be negative.")
	assert(delay_seconds >= 0.0, "Sensor delay must not be negative.")
	return (
		base_uncertainty_m
		+ velocity_error_mps * delay_seconds
		+ 0.5 * acceleration_error_mps2 * delay_seconds * delay_seconds
	)


static func _unreachable_intercept() -> Dictionary:
	return {"reachable": false}


static func solve_intercept(
	target_position: PackedFloat64Array,
	missile_position: PackedFloat64Array,
	target_velocity: PackedFloat64Array,
	inherited_missile_velocity: PackedFloat64Array,
	missile_speed_mps: float
) -> Dictionary:
	_validate_vector(target_position)
	_validate_vector(missile_position)
	_validate_vector(target_velocity)
	_validate_vector(inherited_missile_velocity)
	assert(missile_speed_mps > 0.0, "Missile speed must be positive.")

	var relative_position: PackedFloat64Array = _subtract(target_position, missile_position)
	var distance_squared: float = _length_squared(relative_position)
	if distance_squared <= EPSILON:
		return {
			"reachable": true,
			"time_seconds": 0.0,
			"aim_point": target_position
		}

	var relative_velocity: PackedFloat64Array = _subtract(
		target_velocity,
		inherited_missile_velocity
	)
	var relative_speed_squared: float = _length_squared(relative_velocity)
	var speed_squared: float = missile_speed_mps * missile_speed_mps
	var a: float = relative_speed_squared - speed_squared
	var b: float = 2.0 * _dot(relative_position, relative_velocity)
	var coefficient_scale: float = maxf(maxf(relative_speed_squared, speed_squared), 1.0)
	var intercept_time: float = -1.0

	if absf(a) <= EPSILON * coefficient_scale:
		if b < 0.0:
			intercept_time = -distance_squared / b
	else:
		var discriminant: float = b * b - 4.0 * a * distance_squared
		var discriminant_tolerance: float = EPSILON * maxf(
			maxf(b * b, absf(4.0 * a * distance_squared)),
			1.0
		)
		if discriminant < -discriminant_tolerance:
			return _unreachable_intercept()

		discriminant = maxf(discriminant, 0.0)
		var sqrt_discriminant: float = sqrt(discriminant)
		var q: float
		if b >= 0.0:
			q = -0.5 * (b + sqrt_discriminant)
		else:
			q = -0.5 * (b - sqrt_discriminant)

		var root_a: float
		var root_b: float
		if absf(q) <= EPSILON:
			root_a = (-b + sqrt_discriminant) / (2.0 * a)
			root_b = (-b - sqrt_discriminant) / (2.0 * a)
		else:
			root_a = q / a
			root_b = distance_squared / q

		if root_a > 0.0:
			intercept_time = root_a
		if root_b > 0.0 and (intercept_time < 0.0 or root_b < intercept_time):
			intercept_time = root_b

	if intercept_time <= 0.0:
		return _unreachable_intercept()

	return {
		"reachable": true,
		"time_seconds": intercept_time,
		"aim_point": _add(target_position, _scale(target_velocity, intercept_time))
	}


static func proportional_navigation_acceleration(
	relative_position: PackedFloat64Array,
	relative_velocity: PackedFloat64Array,
	missile_velocity: PackedFloat64Array,
	navigation_constant: float,
	max_lateral_acceleration_mps2: float
) -> PackedFloat64Array:
	_validate_vector(relative_position)
	_validate_vector(relative_velocity)
	_validate_vector(missile_velocity)
	assert(navigation_constant > 0.0, "Navigation constant must be positive.")
	assert(max_lateral_acceleration_mps2 >= 0.0, "Acceleration limit must not be negative.")

	var range_squared: float = _length_squared(relative_position)
	var missile_speed_squared: float = _length_squared(missile_velocity)
	if range_squared <= EPSILON or missile_speed_squared <= EPSILON:
		return _vector(0.0, 0.0)

	var range_m: float = sqrt(range_squared)
	var closing_speed_mps: float = maxf(
		0.0,
		-_dot(relative_position, relative_velocity) / range_m
	)
	var line_of_sight_rate: float = _cross_2d(
		relative_position,
		relative_velocity
	) / range_squared
	if closing_speed_mps <= 0.0 or absf(line_of_sight_rate) <= EPSILON:
		return _vector(0.0, 0.0)

	var lateral_acceleration: float = minf(
		navigation_constant * closing_speed_mps * absf(line_of_sight_rate),
		max_lateral_acceleration_mps2
	)
	var turn_sign: float = 1.0 if line_of_sight_rate > 0.0 else -1.0
	var missile_speed_mps: float = sqrt(missile_speed_squared)
	var normal: PackedFloat64Array = _vector(
		-missile_velocity[1] / missile_speed_mps,
		missile_velocity[0] / missile_speed_mps
	)
	return _scale(normal, turn_sign * lateral_acceleration)


static func track_quality(
	sensor_strength: float,
	jammer_strength: float,
	decoy_strength: float,
	background_noise: float
) -> float:
	assert(sensor_strength >= 0.0, "Sensor strength must not be negative.")
	assert(jammer_strength >= 0.0, "Jammer strength must not be negative.")
	assert(decoy_strength >= 0.0, "Decoy strength must not be negative.")
	assert(background_noise > 0.0, "Background noise must be positive.")
	return sensor_strength / (
		sensor_strength + jammer_strength + decoy_strength + background_noise
	)


static func hit_probability(
	weapon_baseline_probability: float,
	quality: float
) -> float:
	assert(
		weapon_baseline_probability >= 0.0 and weapon_baseline_probability <= 1.0,
		"Weapon baseline probability must be between zero and one."
	)
	assert(quality >= 0.0 and quality <= 1.0, "Track quality must be between zero and one.")
	return weapon_baseline_probability * quality
