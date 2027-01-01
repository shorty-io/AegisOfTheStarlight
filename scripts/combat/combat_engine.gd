class_name CombatEngine
extends RefCounted

# General-purpose fleet combat engine for Aegis of the Starlight.
# Supports unlimited ships, stations, convoys, Q-ships, strike salvos,
# and two-way counter-missile intercepts with 64-bit Newtonian physics,
# Proportional Navigation, light-speed sensor lag, ROE, and layered defense.

const SimulationManager = preload("res://scripts/simulation_manager.gd")
const TacticalMath = preload("res://scripts/tactical_math.gd")
const MissileData = preload("res://scripts/resources/missile_data.gd")
const CombatConstantsRef = preload("res://scripts/combat/combat_constants.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CombatSalvoRef = preload("res://scripts/combat/combat_salvo.gd")
const AIControllerRef = preload("res://scripts/combat/ai_controller.gd")

const LIGHT_SPEED_MPS: float = CombatConstantsRef.LIGHT_SPEED_MPS
const LIGHT_MINUTE_M: float = CombatConstantsRef.LIGHT_MINUTE_M
const BACKGROUND_SENSOR_NOISE: float = CombatConstantsRef.BACKGROUND_SENSOR_NOISE
const CM_INTERCEPT_RADIUS_M: float = CombatConstantsRef.CM_INTERCEPT_RADIUS_M
const CM_MIN_RANGE_LM: float = CombatConstantsRef.CM_MIN_RANGE_LM
const STRIKE_IMPACT_RADIUS_M: float = CombatConstantsRef.STRIKE_IMPACT_RADIUS_M

var player_faction_id: String = CombatConstantsRef.DEFAULT_PLAYER_FACTION_ID
var sim: SimulationManager
var ai: RefCounted
var rng: RandomNumberGenerator
var units: Dictionary = {} # unit_id -> CombatUnit
var salvos: Array = []
var active_energy_beams: Array[Dictionary] = []
var event_log: Array[Dictionary] = []
var neutral_roe_violations: int = 0
var intel_captured: bool = false
var active_boarding_target_id: String = ""
var active_boarding_start_time: float = -1.0
var active_boarding_end_time: float = -1.0
var sim_time: float = 0.0
var fixed_step_seconds: float = 0.5

var _next_salvo_seq: int = 1
var _next_tot_seq: int = 1
var _pending_tot_launches: Array[Dictionary] = []
var _missile_catalog: Dictionary = {}


func _init(
	seed_value: int = 20260301,
	p_fixed_step: float = 0.5,
	history_retention: float = 600.0
) -> void:
	fixed_step_seconds = p_fixed_step
	sim = SimulationManager.new(0.0, p_fixed_step, history_retention)
	ai = AIControllerRef.new()
	rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	_missile_catalog = MissileData.create_catalog()


func add_unit(
	unit,
	pos_lm: Vector2,
	vel_c: Vector2 = Vector2.ZERO,
	accel_mps2: Vector2 = Vector2.ZERO
):
	assert(unit != null and not unit.unit_id.is_empty(), "CombatUnit must have a non-empty unit_id.")
	assert(not units.has(unit.unit_id), "Duplicate unit_id: " + unit.unit_id)

	# Auto-populate default MissileData from ShipData IDs when not explicitly provided
	if unit.strike_missile_data == null and unit.ship_data != null and unit.ship_data.get("primary_missile_id") != null:
		var mid: String = str(unit.ship_data.primary_missile_id)
		if _missile_catalog.has(mid):
			unit.strike_missile_data = _missile_catalog[mid]
			unit.strike_range_lm = float(unit.strike_missile_data.max_range_lm)
	if unit.cm_missile_data == null and unit.ship_data != null and unit.ship_data.get("counter_missile_id") != null:
		var cmid: String = str(unit.ship_data.counter_missile_id)
		if _missile_catalog.has(cmid):
			unit.cm_missile_data = _missile_catalog[cmid]
	if unit.ew_missile_data == null and not str(unit.ew_missile_id).is_empty():
		if _missile_catalog.has(unit.ew_missile_id):
			unit.ew_missile_data = _missile_catalog[unit.ew_missile_id]

	units[unit.unit_id] = unit
	var pos_m: PackedFloat64Array = PackedFloat64Array([pos_lm.x * LIGHT_MINUTE_M, pos_lm.y * LIGHT_MINUTE_M])
	var vel_m: PackedFloat64Array = PackedFloat64Array([vel_c.x * LIGHT_SPEED_MPS, vel_c.y * LIGHT_SPEED_MPS])
	var acc_m: PackedFloat64Array = PackedFloat64Array([accel_mps2.x, accel_mps2.y])
	sim.register_entity(unit.unit_id, pos_m, vel_m, acc_m)
	return unit


func get_unit(unit_id: String):
	return units.get(unit_id, null)


func get_unit_state(unit_id: String) -> Dictionary:
	return sim.get_entity_state(unit_id)


func get_unit_position_lm(unit_id: String) -> Vector2:
	var p: PackedFloat64Array = sim.get_entity_state(unit_id)["position"]
	return Vector2(p[0] / LIGHT_MINUTE_M, p[1] / LIGHT_MINUTE_M)


func set_unit_acceleration(unit_id: String, accel_m: PackedFloat64Array) -> void:
	var u = units.get(unit_id, null)
	if u != null and not u.is_drive_online():
		# Cannot accelerate while gravity wedge is OFFLINE or SPINNING_UP (ballistic drift only)
		sim.set_entity_acceleration(unit_id, PackedFloat64Array([0.0, 0.0]))
		return
	if u != null and u.max_speed_mps > 0.0:
		var vel: PackedFloat64Array = sim.get_entity_state(unit_id)["velocity"]
		var spd_sq: float = vel[0] * vel[0] + vel[1] * vel[1]
		if spd_sq >= u.max_speed_mps * u.max_speed_mps:
			# Prevent accelerating further along velocity vector once drive speed cap is reached
			var dot_va: float = vel[0] * accel_m[0] + vel[1] * accel_m[1]
			if dot_va > 0.0:
				var spd: float = sqrt(spd_sq)
				var ux: float = vel[0] / spd
				var uy: float = vel[1] / spd
				var proj: float = accel_m[0] * ux + accel_m[1] * uy
				accel_m = PackedFloat64Array([accel_m[0] - proj * ux, accel_m[1] - proj * uy])
	sim.set_entity_acceleration(unit_id, accel_m)


func distance_lm(unit_a_id: String, unit_b_id: String) -> float:
	var pa: PackedFloat64Array = sim.get_entity_state(unit_a_id)["position"]
	var pb: PackedFloat64Array = sim.get_entity_state(unit_b_id)["position"]
	var dx: float = pb[0] - pa[0]
	var dy: float = pb[1] - pa[1]
	return sqrt(dx * dx + dy * dy) / LIGHT_MINUTE_M


func are_hostile(a, b) -> bool:
	if a == null or b == null:
		return false
	return (
		(a.iff == CombatUnitRef.IFF.FRIENDLY and b.iff == CombatUnitRef.IFF.HOSTILE)
		or (a.iff == CombatUnitRef.IFF.HOSTILE and b.iff == CombatUnitRef.IFF.FRIENDLY)
	)


func is_player_faction(unit) -> bool:
	return unit != null and str(unit.faction_id) == player_faction_id


func log_event(event_type: String, payload: Dictionary = {}) -> void:
	var entry: Dictionary = {
		"time": sim_time,
		"type": event_type,
		"data": payload
	}
	event_log.append(entry)


func order_waypoint(unit_id: String, target_lm: Vector2) -> bool:
	var unit = units.get(unit_id, null)
	if unit == null or not unit.is_alive() or unit.max_acceleration_mps2 <= 0.0:
		return false
	unit.intercept_target_id = ""
	unit.intercept_mode = ""
	unit.waypoint_active = true
	unit.waypoint_m = PackedFloat64Array([target_lm.x * LIGHT_MINUTE_M, target_lm.y * LIGHT_MINUTE_M])
	return true


func order_intercept(unit_id: String, target_unit_id: String, mode: String) -> bool:
	var unit = units.get(unit_id, null)
	var tgt = units.get(target_unit_id, null)
	if unit == null or tgt == null or not unit.is_alive() or not tgt.is_alive() or unit.max_acceleration_mps2 <= 0.0:
		return false
	unit.intercept_target_id = target_unit_id
	unit.intercept_mode = mode
	unit.waypoint_active = true
	_refresh_intercept_waypoint(unit)
	return true


func _refresh_intercept_waypoint(unit) -> void:
	if unit.intercept_target_id.is_empty() or not units.has(unit.intercept_target_id):
		return
	var tgt = units[unit.intercept_target_id]
	if tgt == null or not tgt.is_alive():
		# Target gone (destroyed / surrendered / hypered out): hold position instead of drifting on a stale lead point
		var lost_id: String = unit.intercept_target_id
		unit.intercept_target_id = ""
		unit.intercept_mode = ""
		var here: PackedFloat64Array = sim.get_entity_state(unit.unit_id)["position"]
		unit.waypoint_m = PackedFloat64Array([here[0], here[1]])
		unit.waypoint_active = true
		log_event("INTERCEPT_TARGET_LOST", {"unit_id": unit.unit_id, "target_id": lost_id})
		return
	var fp: PackedFloat64Array = sim.get_entity_state(unit.unit_id)["position"]
	var t_state: Dictionary = sim.get_entity_state(tgt.unit_id)
	var tp: PackedFloat64Array = t_state["position"]
	var tv: PackedFloat64Array = t_state["velocity"]
	var dx: float = tp[0] - fp[0]
	var dy: float = tp[1] - fp[1]
	var dist_m: float = sqrt(dx * dx + dy * dy)
	var dir_x: float = (dx / dist_m) if dist_m > 1.0 else 1.0
	var dir_y: float = (dy / dist_m) if dist_m > 1.0 else 0.0
	var perp_x: float = -dir_y
	var perp_y: float = dir_x
	var lead_s: float = clampf(dist_m / maxf(1.0e5, unit.max_speed_mps * 0.5), 0.0, 240.0)
	var lead_x: float = tp[0] + tv[0] * lead_s * 0.5
	var lead_y: float = tp[1] + tv[1] * lead_s * 0.5

	match unit.intercept_mode:
		"BROADSIDE_CLOSURE":
			unit.waypoint_m = PackedFloat64Array([
				lead_x - dir_x * 1.3 * LIGHT_MINUTE_M + perp_x * 1.55 * LIGHT_MINUTE_M,
				lead_y - dir_y * 1.3 * LIGHT_MINUTE_M + perp_y * 1.55 * LIGHT_MINUTE_M
			])
		"HOLD_COURSE":
			unit.waypoint_m = PackedFloat64Array([
				lead_x - dir_x * 3.2 * LIGHT_MINUTE_M + perp_x * 2.0 * LIGHT_MINUTE_M,
				lead_y - dir_y * 3.2 * LIGHT_MINUTE_M + perp_y * 2.0 * LIGHT_MINUTE_M
			])
		_:
			# FLANK_INTERCEPT (Direct intercept onto live moving target)
			unit.waypoint_m = PackedFloat64Array([lead_x, lead_y])


func order_aspect(unit_id: String, aspect: int) -> bool:
	var unit = units.get(unit_id, null)
	if unit == null or not unit.is_alive():
		return false
	unit.presented_aspect = aspect
	return true


func set_sensor_mode(unit_id: String, mode: int) -> bool:
	var unit = units.get(unit_id, null)
	if unit == null or not unit.is_alive():
		return false
	unit.sensor_mode = mode
	if mode == CombatUnitRef.SensorMode.ACTIVE:
		log_event("ACTIVE_SENSORS_ON", {"unit_id": unit_id})
		if unit.iff != CombatUnitRef.IFF.FRIENDLY:
			_update_sensor_visibility(unit)
	return true


func power_up_drive(unit_id: String) -> bool:
	var unit = units.get(unit_id, null)
	if unit == null or not unit.is_alive():
		return false
	if unit.drive_state != CombatUnitRef.DriveState.OFFLINE:
		return false
	if unit.wedge_spinup_seconds <= 0.0:
		unit.drive_state = CombatUnitRef.DriveState.ONLINE
		unit.wedge_ready_time = sim_time
		unit.port_sidewall_hp = unit.max_sidewall_hp
		unit.starboard_sidewall_hp = unit.max_sidewall_hp
		log_event("WEDGE_ONLINE", {"unit_id": unit_id, "display_name": unit.display_name})
	else:
		unit.drive_state = CombatUnitRef.DriveState.SPINNING_UP
		unit.wedge_ready_time = sim_time + unit.wedge_spinup_seconds
		unit.cold_start_ready_time = unit.wedge_ready_time
		log_event("WEDGE_SPINUP_BEGIN", {
			"unit_id": unit_id,
			"display_name": unit.display_name,
			"ready_time": unit.wedge_ready_time,
			"duration_s": unit.wedge_spinup_seconds
		})
	_update_sensor_visibility(unit)
	return true


func power_down_drive(unit_id: String) -> bool:
	var unit = units.get(unit_id, null)
	if unit == null or not unit.is_alive():
		return false
	unit.drive_state = CombatUnitRef.DriveState.OFFLINE
	unit.wedge_ready_time = -1.0
	unit.port_sidewall_hp = 0.0
	unit.starboard_sidewall_hp = 0.0
	sim.set_entity_acceleration(unit_id, PackedFloat64Array([0.0, 0.0]))
	log_event("WEDGE_OFFLINE", {"unit_id": unit_id, "display_name": unit.display_name})
	_update_sensor_visibility(unit)
	return true


func surrender_unit(unit_id: String) -> void:
	var unit = units.get(unit_id, null)
	if unit == null or unit.status == CombatUnitRef.Status.SURRENDERED:
		return
	unit.status = CombatUnitRef.Status.SURRENDERED
	# Honorverse surrender protocol: drop gravity wedge, lower sidewalls, halt thrust, and self-destruct own in-flight salvos
	unit.drive_state = CombatUnitRef.DriveState.OFFLINE
	unit.wedge_ready_time = -1.0
	unit.port_sidewall_hp = 0.0
	unit.starboard_sidewall_hp = 0.0
	sim.set_entity_acceleration(unit_id, PackedFloat64Array([0.0, 0.0]))
	for s in salvos:
		if s.launcher_id == unit_id and s.kind == CombatSalvoRef.Kind.STRIKE and s.is_active():
			for m in s.missiles:
				if int(m["status"]) == CombatSalvoRef.MissileStatus.IN_FLIGHT:
					m["status"] = CombatSalvoRef.MissileStatus.EXPIRED
			s.resolved_logged = true
	log_event("UNIT_SURRENDERED", {
		"unit_id": unit.unit_id,
		"display_name": unit.display_name
	})


func is_detected_by_iff(target_unit, observer_iff: int) -> bool:
	if target_unit == null or not target_unit.is_alive():
		return false
	if target_unit.hull_class == "STATION":
		return true
	if target_unit.sensor_mode == CombatUnitRef.SensorMode.ACTIVE:
		return true
	if target_unit.weapon_flare_until >= 0.0 and sim_time <= target_unit.weapon_flare_until:
		return true
	var emitting: bool = target_unit.is_drive_emitting()
	for uid in units:
		var obs = units[uid]
		if obs.iff != observer_iff or not obs.is_alive():
			continue
		var d_lm: float = distance_lm(target_unit.unit_id, uid)
		if emitting:
			var wedge_range: float = target_unit.wedge_detection_range_lm * (1.35 if obs.sensor_mode == CombatUnitRef.SensorMode.ACTIVE else 1.0)
			if d_lm <= wedge_range:
				return true
		else:
			var cold_range: float = target_unit.cold_detection_range_lm * (2.5 if obs.sensor_mode == CombatUnitRef.SensorMode.ACTIVE else 1.0)
			if d_lm <= cold_range:
				return true
	return false


func _update_sensor_visibility(u) -> void:
	if u == null or u.iff == CombatUnitRef.IFF.FRIENDLY or u.hull_class == "STATION":
		return
	if not u.is_alive():
		return

	var detected: bool = false
	if u.sensor_mode == CombatUnitRef.SensorMode.ACTIVE:
		detected = true
	else:
		var emitting: bool = u.is_drive_emitting()
		for f_uid in units:
			var fu = units[f_uid]
			if fu.iff != CombatUnitRef.IFF.FRIENDLY or not fu.is_alive():
				continue
			var d_lm: float = distance_lm(u.unit_id, f_uid)
			if emitting:
				var wedge_range: float = u.wedge_detection_range_lm * (1.35 if fu.sensor_mode == CombatUnitRef.SensorMode.ACTIVE else 1.0)
				if d_lm <= wedge_range:
					detected = true
					break
			else:
				# Gravity wedge OFFLINE & passive sensors: invisible except at close thermal/optical range (or active ping)
				var cold_range: float = u.cold_detection_range_lm * (2.5 if fu.sensor_mode == CombatUnitRef.SensorMode.ACTIVE else 1.0)
				if d_lm <= cold_range:
					detected = true
					break

	if detected and not u.visible_on_sensors:
		u.visible_on_sensors = true
		if u.is_drive_emitting():
			log_event("WEDGE_DETECTED", {
				"unit_id": u.unit_id,
				"display_name": u.display_name,
				"drive_state": u.get_drive_state_name()
			})
		else:
			log_event("CONTACT_DETECTED", {
				"unit_id": u.unit_id,
				"display_name": u.display_name
			})
	elif not detected and u.visible_on_sensors and u.drive_state == CombatUnitRef.DriveState.OFFLINE and u.sensor_mode == CombatUnitRef.SensorMode.PASSIVE:
		u.visible_on_sensors = false
		log_event("CONTACT_LOST", {"unit_id": u.unit_id, "display_name": u.display_name})


func deploy_ew_decoy(unit_id: String) -> Dictionary:
	var unit = units.get(unit_id, null)
	if unit == null or not unit.is_alive():
		return {"ok": false, "reason": "Unit unavailable."}
	if unit.ew_decoy_charges <= 0:
		return {"ok": false, "reason": "No EW decoy charges remaining."}
	unit.ew_decoy_charges -= 1
	unit.ew_decoy_active_remaining = 180.0
	log_event("EW_DECOY_DEPLOYED", {"unit_id": unit_id, "remaining": unit.ew_decoy_charges})
	return {"ok": true, "remaining": unit.ew_decoy_charges}


func trigger_alert(faction_id: String, reason: String = "") -> int:
	var count: int = 0
	for uid in units:
		var u = units[uid]
		if u.is_alive() and u.faction_id == faction_id and not u.ai_alerted:
			u.ai_alerted = true
			u.ai_alert_time = sim_time
			count += 1
	if count > 0:
		log_event("FACTION_ALERTED", {"faction_id": faction_id, "count": count, "reason": reason})
	return count


func scan_transponder(scanner_id: String, target_unit_id: String) -> Dictionary:
	var scanner = units.get(scanner_id, null)
	var target = units.get(target_unit_id, null)
	if scanner == null or target == null or not scanner.is_alive() or not target.is_alive():
		return {"ok": false, "reason": "Invalid scanner or target."}
	var dist: float = distance_lm(scanner_id, target_unit_id)
	if dist > scanner.transponder_scanner_range_lm:
		return {
			"ok": false,
			"reason": "Target out of transponder scan range (%.2f lm > %.2f lm)." % [dist, scanner.transponder_scanner_range_lm],
			"distance_lm": dist
		}

	target.transponder_scanned = true
	if target.transponder_spoofed and not target.unmasked:
		target.unmasked = true
		target.iff = CombatUnitRef.IFF.HOSTILE
		target.display_name = target.true_display_name
		target.faction_id = target.true_faction_id
		log_event("TRANSPONDER_UNMASKED", {
			"scanner_id": scanner_id,
			"target_id": target_unit_id,
			"true_name": target.display_name,
			"faction_id": target.faction_id
		})
		return {"ok": true, "spoofed": true, "unmasked": true, "target_id": target_unit_id}

	log_event("TRANSPONDER_VERIFIED", {"scanner_id": scanner_id, "target_id": target_unit_id})
	return {"ok": true, "spoofed": false, "unmasked": false, "target_id": target_unit_id}


func order_roll_ship(unit_id: String) -> Dictionary:
	var u = units.get(unit_id, null)
	if u == null or not u.is_alive():
		return {"ok": false, "reason": "Unit unavailable."}
	if u.hull_class == "STATION":
		return {"ok": false, "reason": "Stations cannot roll."}
	if u.is_rolling():
		return {"ok": false, "reason": "Ship is already rolling (%.1fs remaining)." % u.roll_remaining_s}
	var target_aspect: int = CombatUnitRef.Aspect.PORT
	if u.presented_aspect == CombatUnitRef.Aspect.PORT:
		target_aspect = CombatUnitRef.Aspect.STARBOARD
	elif u.presented_aspect == CombatUnitRef.Aspect.STARBOARD:
		target_aspect = CombatUnitRef.Aspect.PORT
	else:
		target_aspect = CombatUnitRef.Aspect.PORT if u.port_sidewall_hp >= u.starboard_sidewall_hp else CombatUnitRef.Aspect.STARBOARD
	u.roll_target_aspect = target_aspect
	u.roll_remaining_s = u.roll_duration_s
	var side_name: String = "PORT" if target_aspect == CombatUnitRef.Aspect.PORT else "STARBOARD"
	log_event("ROLL_INITIATED", {
		"unit_id": unit_id,
		"display_name": u.display_name,
		"target_aspect": side_name,
		"duration_s": u.roll_duration_s
	})
	return {"ok": true, "target_aspect": side_name, "duration_s": u.roll_duration_s}


func set_power_posture(unit_id: String, posture: int) -> Dictionary:
	var u = units.get(unit_id, null)
	if u == null or not u.is_alive():
		return {"ok": false, "reason": "Unit unavailable."}
	if posture != CombatUnitRef.PowerPosture.BALANCED and u.reactor_overheated:
		return {"ok": false, "reason": "REACTOR OVERHEATED: Cooling down (%.0f%% heat)." % u.reactor_heat}
	u.power_posture = posture
	log_event("POWER_POSTURE_CHANGED", {
		"unit_id": unit_id,
		"display_name": u.display_name,
		"posture": posture,
		"posture_name": u.get_power_posture_name()
	})
	return {"ok": true, "posture": posture, "posture_name": u.get_power_posture_name()}


func set_escort_stance(unit_id: String, stance: int) -> Dictionary:
	var u = units.get(unit_id, null)
	if u == null or not u.is_alive():
		return {"ok": false, "reason": "Escort unavailable."}
	u.escort_stance = stance
	if stance == CombatUnitRef.EscortStance.FORWARD_PICKET:
		u.sensor_mode = CombatUnitRef.SensorMode.ACTIVE
	else:
		u.sensor_mode = CombatUnitRef.SensorMode.PASSIVE
	log_event("ESCORT_STANCE_CHANGED", {
		"unit_id": unit_id,
		"display_name": u.display_name,
		"stance": stance,
		"stance_name": u.get_escort_stance_name()
	})
	return {"ok": true, "stance": stance, "stance_name": u.get_escort_stance_name()}


func order_tot_barrage(
	target_unit_id: String,
	flight_profile: int = CombatSalvoRef.FlightProfile.SPRINT,
	allow_roe_violation: bool = false,
	use_ew_mix: bool = false
) -> Dictionary:
	var target = units.get(target_unit_id, null)
	if target == null or not target.is_alive():
		return {"ok": false, "reason": "Target unavailable."}
	var candidates: Array[Dictionary] = []
	var max_flight_s: float = 0.0
	for uid in units:
		var u = units[uid]
		if u.iff != CombatUnitRef.IFF.FRIENDLY or not is_player_faction(u) or not u.is_alive():
			continue
		if not u.can_fire_strike(sim_time) or not u.is_broadside_unmasked():
			continue
		var d_lm: float = distance_lm(uid, target_unit_id)
		if d_lm > u.strike_range_lm:
			continue
		var mdata: Resource = u.strike_missile_data if u.strike_missile_data != null else _missile_catalog.get("rans_starlance", null)
		var base_spd: float = (float(mdata.speed_c) if mdata != null else 0.40) * LIGHT_SPEED_MPS
		var spd: float = base_spd * (0.78 if flight_profile == CombatSalvoRef.FlightProfile.COLD_COAST else 1.0)
		var eta_s: float = maxf(4.0, (d_lm * LIGHT_MINUTE_M) / maxf(1.0, spd))
		candidates.append({"unit_id": uid, "eta_s": eta_s})
		max_flight_s = maxf(max_flight_s, eta_s)

	if candidates.is_empty():
		return {"ok": false, "reason": "No friendly ships ready & in range for Time-on-Target barrage."}

	var tot_id: String = "tot_%03d" % _next_tot_seq
	_next_tot_seq += 1
	var launched_now: int = 0
	var queued_count: int = 0
	for c in candidates:
		var uid: String = str(c["unit_id"])
		var delay_s: float = maxf(0.0, max_flight_s - float(c["eta_s"]))
		if delay_s <= 0.75:
			var res: Dictionary = order_strike(uid, target_unit_id, true, allow_roe_violation, flight_profile, false, tot_id, false, use_ew_mix)
			if res.get("ok", false):
				launched_now += 1
		else:
			_pending_tot_launches.append({
				"launcher_id": uid,
				"target_id": target_unit_id,
				"fire_time": sim_time + delay_s,
				"flight_profile": flight_profile,
				"allow_roe": allow_roe_violation,
				"tot_group_id": tot_id,
				"use_ew_mix": use_ew_mix
			})
			queued_count += 1

	log_event("TOT_BARRAGE_ORDERED", {
		"tot_group_id": tot_id,
		"target_id": target_unit_id,
		"target_name": target.display_name,
		"launched_now": launched_now,
		"queued": queued_count,
		"eta_s": max_flight_s
	})
	return {
		"ok": (launched_now + queued_count) > 0,
		"tot_group_id": tot_id,
		"launched_now": launched_now,
		"queued": queued_count,
		"eta_s": max_flight_s
	}


func order_strike(
	launcher_id: String,
	target_unit_id: String,
	is_tot: bool = false,
	allow_roe_violation: bool = false,
	flight_profile: int = CombatSalvoRef.FlightProfile.SPRINT,
	is_feint: bool = false,
	tot_group_id: String = "",
	immediate_report: bool = false,
	use_ew_mix: bool = false
) -> Dictionary:
	var launcher = units.get(launcher_id, null)
	var target = units.get(target_unit_id, null)
	if launcher == null or target == null:
		return {"ok": false, "reason": "Unknown launcher or target."}
	if launcher.is_rolling():
		return {"ok": false, "reason": "SHIP ROLLING: Broadside launchers locked for %.1fs." % launcher.roll_remaining_s}
	if not launcher.can_fire_strike(sim_time):
		return {"ok": false, "reason": "Strike tubes reloading or magazine empty."}
	if not launcher.is_broadside_unmasked():
		return {"ok": false, "reason": "BROADSIDE MASKED: Roll PORT or STARBOARD in Astrogator to unmask broadside tubes."}
	if not target.is_alive():
		return {"ok": false, "reason": "Target is already neutralized."}
	if target.unit_id == launcher.unit_id:
		return {"ok": false, "reason": "Cannot target self."}

	# Strict Rules of Engagement check for friendly launches against CIVILIAN / NEUTRAL hulls
	if launcher.iff == CombatUnitRef.IFF.FRIENDLY and (target.iff == CombatUnitRef.IFF.CIVILIAN or target.iff == CombatUnitRef.IFF.NEUTRAL):
		if not allow_roe_violation:
			return {"ok": false, "reason": "ROE BLOCKED: Unverified civilian or neutral vessel."}
		neutral_roe_violations += 1
		if target.iff == CombatUnitRef.IFF.NEUTRAL:
			target.iff = CombatUnitRef.IFF.HOSTILE
		log_event("ROE_VIOLATION", {"launcher_id": launcher_id, "target_id": target_unit_id})

	var dist: float = distance_lm(launcher_id, target_unit_id)
	if dist > launcher.strike_range_lm:
		return {
			"ok": false,
			"reason": "Target out of missile envelope (%.2f lm > %.2f lm)." % [dist, launcher.strike_range_lm]
		}

	var mdata: Resource = launcher.strike_missile_data
	if mdata == null:
		mdata = _missile_catalog.get("rans_starlance" if launcher.iff == CombatUnitRef.IFF.FRIENDLY else "vhn_iron_pike", null)

	var base_speed_mps: float = (float(mdata.speed_c) if mdata != null else 0.40) * LIGHT_SPEED_MPS
	var speed_mult: float = 0.78 if flight_profile == CombatSalvoRef.FlightProfile.COLD_COAST else 1.0
	var missile_speed_mps: float = base_speed_mps * speed_mult
	var base_prob: float = float(mdata.base_hit_probability) if mdata != null else 0.78
	var warhead_dmg: float = float(mdata.warhead_damage) if mdata != null else 34.0
	if is_feint:
		warhead_dmg *= 0.55
	var armor_pen: float = float(mdata.armor_penetration) if mdata != null else 0.40
	var pn_nav: float = float(mdata.pn_navigation_constant) if mdata != null else 3.2
	var max_lat_accel: float = float(mdata.max_lateral_acceleration_mps2) if mdata != null else 400000.0
	var burn_dur: float = float(mdata.burn_duration_s) if mdata != null else 210.0

	var l_state: Dictionary = sim.get_entity_state(launcher_id)
	var t_state: Dictionary = sim.get_entity_state(target_unit_id)
	var lp: PackedFloat64Array = l_state["position"]
	var lv: PackedFloat64Array = l_state["velocity"]
	var tp: PackedFloat64Array = t_state["position"]
	var tv: PackedFloat64Array = t_state["velocity"]

	# Compute EW track quality & hit probability
	var active_decoy: float = target.ew_decoy_strength if target.ew_decoy_active_remaining > 0.0 else 0.0
	var quality: float = TacticalMath.track_quality(
		launcher.get_effective_sensor_strength(),
		target.ew_jammer_strength,
		active_decoy,
		BACKGROUND_SENSOR_NOISE
	)
	var tot_bonus: float = 0.14 if is_tot else 0.0
	var hit_prob: float = clampf(TacticalMath.hit_probability(base_prob, quality) + tot_bonus, 0.08, 0.96)

	var intercept: Dictionary = TacticalMath.solve_intercept(tp, lp, tv, PackedFloat64Array([0.0, 0.0]), missile_speed_mps)
	var aim_point: PackedFloat64Array = intercept["aim_point"] if intercept.get("reachable", false) else tp
	var dx: float = aim_point[0] - lp[0]
	var dy: float = aim_point[1] - lp[1]
	var aim_dist: float = maxf(1.0, sqrt(dx * dx + dy * dy))
	var dir_x: float = dx / aim_dist
	var dir_y: float = dy / aim_dist

	var salvo = CombatSalvoRef.new()
	salvo.salvo_id = "salvo_%04d" % _next_salvo_seq
	_next_salvo_seq += 1
	salvo.launcher_id = launcher_id
	salvo.faction_id = launcher.faction_id
	salvo.is_friendly = (launcher.iff == CombatUnitRef.IFF.FRIENDLY)
	salvo.kind = CombatSalvoRef.Kind.STRIKE
	salvo.target_unit_id = target_unit_id
	salvo.missile_data = mdata
	salvo.launch_time = sim_time
	salvo.hit_probability = hit_prob
	salvo.is_tot = is_tot
	salvo.tot_group_id = tot_group_id
	salvo.flight_profile = CombatSalvoRef.FlightProfile.FEINT if is_feint else flight_profile
	salvo.is_feint = is_feint
	salvo.revealed_terminal = (flight_profile != CombatSalvoRef.FlightProfile.COLD_COAST)
	salvo.origin_m = PackedFloat64Array([lp[0], lp[1]])

	# Hostile launches are subject to light-speed report delay unless FTL-relayed (immediate_report); Cold Coast stays dark until terminal pop-up!
	if salvo.is_friendly or immediate_report:
		salvo.report_time = sim_time
	elif flight_profile == CombatSalvoRef.FlightProfile.COLD_COAST and dist > salvo.coast_reveal_range_lm:
		salvo.report_time = INF
	else:
		var obs_id: String = _get_flagship_id()
		var obs_dist_m: float = distance_lm(launcher_id, obs_id) * LIGHT_MINUTE_M if not obs_id.is_empty() else 0.0
		salvo.report_time = sim_time + TacticalMath.light_delay_seconds(obs_dist_m)

	var active_tubes: int = launcher.get_active_strike_tubes()
	if active_tubes <= 0:
		return {"ok": false, "reason": "All missile tubes out of order — repair in Engineering."}
	var salvo_count: int = 2 if is_feint else (active_tubes * (2 if is_tot and tot_group_id.is_empty() and launcher.strike_salvos_remaining >= 2 else 1))
	var salvos_consumed: int = 0 if is_feint else (2 if (is_tot and tot_group_id.is_empty() and launcher.strike_salvos_remaining >= 2) else 1)

	# Mixed EW Penetration-Aid salvo (e.g. RANS-EW Mirage mixed into Glaive/Starlance broadsides)
	var ew_count: int = 0
	var ew_mdata: Resource = launcher.ew_missile_data
	if use_ew_mix and not is_feint and ew_mdata != null and launcher.ew_decoy_salvos_remaining > 0 and salvo_count >= 2:
		ew_count = clampi(int(round(float(salvo_count) * launcher.ew_decoy_mix_ratio)), 1, maxi(1, int(salvo_count / 3)))
		launcher.ew_decoy_salvos_remaining = maxi(0, launcher.ew_decoy_salvos_remaining - 1)
		salvo.has_ew_decoys = true
		salvo.ew_decoy_count = ew_count
		salvo.ew_ghost_multiplier = maxi(2, int(ew_mdata.decoy_ghost_multiplier))
		salvo.ew_confusion_bonus = float(ew_mdata.cm_pd_confusion_bonus)

	var perp_x: float = -dir_y
	var perp_y: float = dir_x
	var spread_m: float = 0.015 * LIGHT_MINUTE_M
	var est_flight_s: float = maxf(5.0, aim_dist / missile_speed_mps)
	var max_flight_end: float = sim_time + maxf(burn_dur * 2.5, est_flight_s * 1.8)

	var ew_step: int = maxi(1, int(floor(float(salvo_count) / float(maxi(1, ew_count))))) if ew_count > 0 else 0
	var ew_placed: int = 0
	for i in range(salvo_count):
		var is_ew_bird: bool = false
		if ew_count > 0 and ew_placed < ew_count and (i % ew_step == 0):
			is_ew_bird = true
			ew_placed += 1
		var offset_idx: float = float(i) - float(salvo_count - 1) * 0.5
		var mx: float = lp[0] + perp_x * offset_idx * spread_m
		var my: float = lp[1] + perp_y * offset_idx * spread_m
		var vx: float = dir_x * missile_speed_mps + lv[0] * 0.15
		var vy: float = dir_y * missile_speed_mps + lv[1] * 0.15
		salvo.missiles.append({
			"id": "%s_m%02d" % [salvo.salvo_id, i + 1],
			"status": CombatSalvoRef.MissileStatus.IN_FLIGHT,
			"is_ew_decoy": is_ew_bird,
			"target_missile_id": "",
			"damage": 0.0 if is_ew_bird else warhead_dmg,
			"armor_penetration": 0.0 if is_ew_bird else armor_pen,
			"speed_mps": missile_speed_mps,
			"pn_nav": pn_nav,
			"max_lat_accel": max_lat_accel,
			"pos_m": PackedFloat64Array([mx, my]),
			"vel_m": PackedFloat64Array([vx, vy]),
			"launch_m": PackedFloat64Array([lp[0], lp[1]]),
			"target_m": PackedFloat64Array([tp[0], tp[1]]),
			"eta_time": sim_time + est_flight_s,
			"max_flight_end": max_flight_end
		})

	launcher.strike_salvos_remaining = maxi(0, launcher.strike_salvos_remaining - salvos_consumed)
	var reload_mult: float = 1.35 if (launcher.power_posture == CombatUnitRef.PowerPosture.BRACE_PD and not launcher.reactor_overheated) else 1.0
	launcher.strike_reload_ready_time = sim_time + (10.0 if is_feint else launcher.strike_reload_seconds * reload_mult)
	# Firing a salvo lights up the launcher on gravitic/thermal sensors for 4 minutes (closes dark-firing loophole!)
	launcher.weapon_flare_until = maxf(launcher.weapon_flare_until, sim_time + 240.0)
	if not launcher.visible_on_sensors:
		launcher.visible_on_sensors = true
		log_event("CONTACT_DETECTED", {"unit_id": launcher_id, "display_name": launcher.display_name})
	salvos.append(salvo)

	log_event("STRIKE_LAUNCHED", {
		"salvo_id": salvo.salvo_id,
		"launcher_id": launcher_id,
		"target_id": target_unit_id,
		"count": salvo_count,
		"is_tot": is_tot,
		"flight_profile": salvo.get_profile_name(),
		"is_feint": is_feint,
		"has_ew_decoys": salvo.has_ew_decoys,
		"ew_decoy_count": salvo.ew_decoy_count,
		"apparent_signatures": salvo.get_apparent_signature_count(),
		"hit_probability": hit_prob
	})
	return {"ok": true, "salvo": salvo}


func order_counter_missile(launcher_id: String, target_salvo_id: String) -> Dictionary:
	var launcher = units.get(launcher_id, null)
	if launcher == null or not launcher.can_fire_cm(sim_time):
		return {"ok": false, "reason": "Counter-missile tubes unavailable or empty."}

	var target_salvo = get_salvo(target_salvo_id)
	if target_salvo == null or target_salvo.kind != CombatSalvoRef.Kind.STRIKE or not target_salvo.is_active():
		return {"ok": false, "reason": "Target salvo is not an active strike wave."}
	if target_salvo.is_friendly == (launcher.iff == CombatUnitRef.IFF.FRIENDLY):
		return {"ok": false, "reason": "Cannot intercept friendly salvo."}

	var active_targets: Array[Dictionary] = target_salvo.get_active_missiles()
	if active_targets.is_empty():
		return {"ok": false, "reason": "No active missiles left in target salvo."}

	var salvo_dist_lm: float = salvo_distance_to_unit_lm(target_salvo, launcher_id)
	if salvo_dist_lm < CM_MIN_RANGE_LM:
		return {
			"ok": false,
			"reason": "TOO CLOSE FOR CM (%.2f lm < %.2f lm) — TERMINAL PD ONLY" % [salvo_dist_lm, CM_MIN_RANGE_LM]
		}

	var mdata: Resource = launcher.cm_missile_data
	if mdata == null:
		mdata = _missile_catalog.get("rans_sparrow_cm" if launcher.iff == CombatUnitRef.IFF.FRIENDLY else "vhn_talon_cm", null)

	var cm_speed_mps: float = (float(mdata.speed_c) if mdata != null else 0.54) * LIGHT_SPEED_MPS
	var base_cm_prob: float = float(mdata.base_hit_probability) if mdata != null else 0.62
	var active_boost: float = 0.10 if launcher.sensor_mode == CombatUnitRef.SensorMode.ACTIVE else 0.0
	var ew_conf: float = target_salvo.get_active_ew_confusion()
	var cm_hit_prob: float = clampf((base_cm_prob + active_boost) * (1.0 - ew_conf), 0.10, 0.80)
	var pn_nav: float = float(mdata.pn_navigation_constant) if mdata != null else 4.0
	var max_lat_accel: float = float(mdata.max_lateral_acceleration_mps2) if mdata != null else 600000.0
	var burn_dur: float = float(mdata.burn_duration_s) if mdata != null else 75.0

	var l_state: Dictionary = sim.get_entity_state(launcher_id)
	var lp: PackedFloat64Array = l_state["position"]

	var cm_salvo = CombatSalvoRef.new()
	cm_salvo.salvo_id = "cm_%04d" % _next_salvo_seq
	_next_salvo_seq += 1
	cm_salvo.launcher_id = launcher_id
	cm_salvo.faction_id = launcher.faction_id
	cm_salvo.is_friendly = (launcher.iff == CombatUnitRef.IFF.FRIENDLY)
	cm_salvo.kind = CombatSalvoRef.Kind.COUNTER_MISSILE
	cm_salvo.target_salvo_id = target_salvo_id
	cm_salvo.target_unit_id = target_salvo.target_unit_id
	cm_salvo.missile_data = mdata
	cm_salvo.launch_time = sim_time
	cm_salvo.report_time = sim_time
	cm_salvo.hit_probability = cm_hit_prob
	cm_salvo.origin_m = PackedFloat64Array([lp[0], lp[1]])

	var cm_count: int = launcher.cm_tubes
	# Build weighted apparent-signature pool: each Mirage EW decoy projects N× false strike signatures,
	# luring enemy counter-missiles away from real warheads!
	var weighted_targets: Array[Dictionary] = []
	var ghost_mult: int = maxi(1, target_salvo.ew_ghost_multiplier)
	for tm in active_targets:
		if bool(tm.get("is_ew_decoy", false)):
			for _g in range(ghost_mult):
				weighted_targets.append(tm)
		else:
			weighted_targets.append(tm)
	for i in range(cm_count):
		var tgt_m: Dictionary = (
			weighted_targets[rng.randi() % weighted_targets.size()]
			if (target_salvo.has_ew_decoys and not weighted_targets.is_empty())
			else active_targets[i % active_targets.size()]
		)
		var tp: PackedFloat64Array = tgt_m["pos_m"]
		var tv: PackedFloat64Array = tgt_m["vel_m"]
		var intercept: Dictionary = TacticalMath.solve_intercept(tp, lp, tv, PackedFloat64Array([0.0, 0.0]), cm_speed_mps)
		var aim_p: PackedFloat64Array = intercept["aim_point"] if intercept.get("reachable", false) else tp
		var dx: float = aim_p[0] - lp[0]
		var dy: float = aim_p[1] - lp[1]
		var dist_m: float = maxf(1.0, sqrt(dx * dx + dy * dy))
		var vx: float = (dx / dist_m) * cm_speed_mps
		var vy: float = (dy / dist_m) * cm_speed_mps
		var est_t: float = maxf(2.0, dist_m / cm_speed_mps)

		cm_salvo.missiles.append({
			"id": "%s_cm%02d" % [cm_salvo.salvo_id, i + 1],
			"status": CombatSalvoRef.MissileStatus.IN_FLIGHT,
			"target_missile_id": str(tgt_m["id"]),
			"damage": 0.0,
			"armor_penetration": 0.0,
			"speed_mps": cm_speed_mps,
			"pn_nav": pn_nav,
			"max_lat_accel": max_lat_accel,
			"pos_m": PackedFloat64Array([lp[0], lp[1]]),
			"vel_m": PackedFloat64Array([vx, vy]),
			"launch_m": PackedFloat64Array([lp[0], lp[1]]),
			"target_m": PackedFloat64Array([tp[0], tp[1]]),
			"eta_time": sim_time + est_t,
			"max_flight_end": sim_time + maxf(burn_dur * 3.0, est_t * 2.0)
		})

	launcher.cm_salvos_remaining = maxi(0, launcher.cm_salvos_remaining - 1)
	launcher.cm_reload_ready_time = sim_time + launcher.cm_reload_seconds
	launcher.weapon_flare_until = maxf(launcher.weapon_flare_until, sim_time + 120.0)
	salvos.append(cm_salvo)

	var cm_tgt_launcher = units.get(target_salvo.launcher_id, null) if target_salvo != null else null
	var cm_tgt_is_player_tf: bool = (cm_tgt_launcher == null or is_player_faction(cm_tgt_launcher))
	log_event("CM_LAUNCHED", {
		"salvo_id": cm_salvo.salvo_id,
		"launcher_id": launcher_id,
		"launcher_name": launcher.display_name,
		"launcher_faction": str(launcher.faction_id),
		"is_friendly": cm_salvo.is_friendly,
		"is_player_tf": is_player_faction(launcher),
		"target_is_player_tf": cm_tgt_is_player_tf,
		"target_salvo_id": target_salvo_id,
		"count": cm_count
	})
	return {"ok": true, "salvo": cm_salvo}


func get_salvo(salvo_id: String):
	for s in salvos:
		if s.salvo_id == salvo_id:
			return s
	return null


func has_active_strike_from(launcher_id: String) -> bool:
	for s in salvos:
		if s.kind == CombatSalvoRef.Kind.STRIKE and s.launcher_id == launcher_id and s.is_active():
			return true
	return false


func has_active_cm_against(target_salvo_id: String, friendly_cm: bool) -> bool:
	for s in salvos:
		if s.kind == CombatSalvoRef.Kind.COUNTER_MISSILE and s.is_friendly == friendly_cm and s.target_salvo_id == target_salvo_id and s.is_active():
			return true
	return false


func salvo_distance_to_unit_lm(salvo, unit_id: String) -> float:
	var active: Array[Dictionary] = salvo.get_active_missiles()
	if active.is_empty() or not units.has(unit_id):
		return INF
	var cx: float = 0.0
	var cy: float = 0.0
	for m in active:
		var p: PackedFloat64Array = m["pos_m"]
		cx += p[0]
		cy += p[1]
	cx /= float(active.size())
	cy /= float(active.size())
	var up: PackedFloat64Array = sim.get_entity_state(unit_id)["position"]
	return sqrt((cx - up[0]) * (cx - up[0]) + (cy - up[1]) * (cy - up[1])) / LIGHT_MINUTE_M


func step(real_delta: float, time_multiplier: float = 1.0) -> int:
	var steps: int = sim.advance_frame(real_delta, time_multiplier, _on_before_physics_step)
	sim_time = sim.sim_time_seconds
	return steps


func _on_before_physics_step() -> void:
	sim_time = sim.sim_time_seconds
	var dt: float = fixed_step_seconds

	# 1. Unit maintenance, player waypoints, and AI behaviors
	for uid in units:
		var u = units[uid]
		if not u.is_alive():
			set_unit_acceleration(uid, PackedFloat64Array([0.0, 0.0]))
			continue

		if u.ew_decoy_active_remaining > 0.0:
			u.ew_decoy_active_remaining = maxf(0.0, u.ew_decoy_active_remaining - dt)

		# Advance Roll Ship maneuver (swaps sidewall at halfway point, unmasks tubes on finish)
		if u.roll_remaining_s > 0.0:
			var prev_rem: float = u.roll_remaining_s
			u.roll_remaining_s = maxf(0.0, u.roll_remaining_s - dt)
			if prev_rem > (u.roll_duration_s * 0.5) and u.roll_remaining_s <= (u.roll_duration_s * 0.5):
				u.presented_aspect = u.roll_target_aspect
			if u.roll_remaining_s <= 0.0:
				u.presented_aspect = u.roll_target_aspect
				log_event("ROLL_COMPLETE", {
					"unit_id": uid,
					"display_name": u.display_name,
					"aspect": "PORT" if u.presented_aspect == CombatUnitRef.Aspect.PORT else "STARBOARD"
				})

		# Advance Reactor Power Posture heat & overheat protection
		if u.power_posture == CombatUnitRef.PowerPosture.BRACE_PD and not u.reactor_overheated:
			u.reactor_heat = minf(100.0, u.reactor_heat + 5.5 * dt)
		elif u.power_posture == CombatUnitRef.PowerPosture.FLANK_BURN and not u.reactor_overheated:
			u.reactor_heat = minf(100.0, u.reactor_heat + 4.5 * dt)
		else:
			u.reactor_heat = maxf(0.0, u.reactor_heat - 4.5 * dt)
		if u.reactor_heat >= 100.0 and not u.reactor_overheated:
			u.reactor_overheated = true
			u.power_posture = CombatUnitRef.PowerPosture.BALANCED
			log_event("REACTOR_OVERHEAT", {"unit_id": uid, "display_name": u.display_name})
		elif u.reactor_overheated and u.reactor_heat <= 55.0:
			u.reactor_overheated = false
			log_event("REACTOR_COOLED", {"unit_id": uid, "display_name": u.display_name})

		# Complete gravity wedge spin-up once timer elapses
		if u.drive_state == CombatUnitRef.DriveState.SPINNING_UP and u.wedge_ready_time >= 0.0 and sim_time >= u.wedge_ready_time:
			u.drive_state = CombatUnitRef.DriveState.ONLINE
			u.port_sidewall_hp = u.max_sidewall_hp
			u.starboard_sidewall_hp = u.max_sidewall_hp
			log_event("WEDGE_ONLINE", {"unit_id": uid, "display_name": u.display_name})

		# Intact/stressed sidewalls (> 0 HP) recover slowly; collapsed sidewalls (0 HP) have blown emitter nodes and do NOT passively regen!
		if u.sidewall_regen_per_s > 0.0 and u.is_drive_online():
			var regen_mult: float = 2.0 if (u.power_posture == CombatUnitRef.PowerPosture.BRACE_PD and not u.reactor_overheated) else 1.0
			if u.port_sidewall_hp > 0.0 and u.port_sidewall_hp < u.max_sidewall_hp:
				u.port_sidewall_hp = minf(u.max_sidewall_hp, u.port_sidewall_hp + u.sidewall_regen_per_s * regen_mult * dt)
			if u.starboard_sidewall_hp > 0.0 and u.starboard_sidewall_hp < u.max_sidewall_hp:
				u.starboard_sidewall_hp = minf(u.max_sidewall_hp, u.starboard_sidewall_hp + u.sidewall_regen_per_s * regen_mult * dt)

		if u.ai_behavior == CombatUnitRef.AIBehavior.PLAYER_CONTROLLED:
			_update_player_waypoint(u)
		else:
			ai.update_unit(self, u, dt)
			_update_sensor_visibility(u)

	# 1b. Fire any queued Time-on-Target staggered launches
	if not _pending_tot_launches.is_empty():
		var still_pending: Array[Dictionary] = []
		for item in _pending_tot_launches:
			if sim_time >= float(item["fire_time"]):
				order_strike(
					str(item["launcher_id"]),
					str(item["target_id"]),
					true,
					bool(item.get("allow_roe", false)),
					int(item.get("flight_profile", CombatSalvoRef.FlightProfile.SPRINT)),
					false,
					str(item.get("tot_group_id", "")),
					false,
					bool(item.get("use_ew_mix", false))
				)
			else:
				still_pending.append(item)
		_pending_tot_launches = still_pending

	# 2. Close-range energy weapons (<= energy_range_lm)
	_tick_energy_weapons(dt)

	# 3. Advance all active strike & counter-missile salvos
	_tick_salvos(dt)

	# 4. Advance active Marine Boarding operation
	if not active_boarding_target_id.is_empty() and active_boarding_end_time >= 0.0 and sim_time >= active_boarding_end_time:
		var b_tgt = units.get(active_boarding_target_id, null)
		active_boarding_target_id = ""
		active_boarding_start_time = -1.0
		active_boarding_end_time = -1.0
		if b_tgt != null and b_tgt.status == CombatUnitRef.Status.SURRENDERED:
			b_tgt.boarded = true
			b_tgt.unmasked = true
			b_tgt.display_name = b_tgt.true_display_name
			b_tgt.faction_id = b_tgt.true_faction_id
			intel_captured = true
			log_event("BOARDING_COMPLETE", {
				"target_id": b_tgt.unit_id,
				"true_name": b_tgt.display_name,
				"faction_id": b_tgt.faction_id
			})


func order_marine_boarding(target_unit_id: String = "") -> Dictionary:
	if not active_boarding_target_id.is_empty():
		return {"ok": false, "reason": "Marine boarding shuttle already in transit."}
	var target = units.get(target_unit_id, null) if not target_unit_id.is_empty() else null
	if target == null:
		for uid in units:
			var u = units[uid]
			if u.iff == CombatUnitRef.IFF.HOSTILE and u.status == CombatUnitRef.Status.SURRENDERED and not u.boarded:
				target = u
				break
	if target == null or target.status != CombatUnitRef.Status.SURRENDERED or target.boarded:
		return {"ok": false, "reason": "No surrendered hostile vessel available for boarding."}
	active_boarding_target_id = target.unit_id
	active_boarding_start_time = sim_time
	active_boarding_end_time = sim_time + 45.0
	log_event("BOARDING_LAUNCHED", {
		"target_id": target.unit_id,
		"display_name": target.display_name,
		"eta_seconds": 45.0
	})
	return {"ok": true, "target_id": target.unit_id}


func _update_player_waypoint(unit) -> void:
	if not unit.waypoint_active:
		return
	if not unit.intercept_target_id.is_empty():
		_refresh_intercept_waypoint(unit)
	var st: Dictionary = sim.get_entity_state(unit.unit_id)
	var pos: PackedFloat64Array = st["position"]
	var vel: PackedFloat64Array = st["velocity"]
	var dx: float = unit.waypoint_m[0] - pos[0]
	var dy: float = unit.waypoint_m[1] - pos[1]
	var dist_m: float = sqrt(dx * dx + dy * dy)
	if dist_m <= 0.04 * LIGHT_MINUTE_M and sqrt(vel[0] * vel[0] + vel[1] * vel[1]) <= 0.002 * LIGHT_SPEED_MPS:
		unit.waypoint_active = false
		set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
		return

	# Critically damped waypoint guidance
	var kp: float = 0.00025
	var kd: float = 0.032
	var ax: float = dx * kp - vel[0] * kd
	var ay: float = dy * kp - vel[1] * kd
	var mag: float = sqrt(ax * ax + ay * ay)
	var eff_accel: float = unit.get_effective_max_acceleration()
	if mag > eff_accel and mag > 1.0e-9:
		var scale: float = eff_accel / mag
		ax *= scale
		ay *= scale
	set_unit_acceleration(unit.unit_id, PackedFloat64Array([ax, ay]))


func _tick_energy_weapons(dt: float) -> void:
	active_energy_beams.clear()
	var unit_ids: Array = units.keys()
	for i in range(unit_ids.size()):
		var a = units[unit_ids[i]]
		if (
			not a.is_alive()
			or a.energy_dps <= 0.0
			or not a.visible_on_sensors
			or a.ai_behavior == CombatUnitRef.AIBehavior.AMBUSH_LURK
			or a.ai_behavior == CombatUnitRef.AIBehavior.COLD_DOCKED
		):
			continue
		var eff_range: float = minf(a.energy_range_lm, CombatConstantsRef.ENERGY_MAX_RANGE_LM)
		for j in range(unit_ids.size()):
			if i == j:
				continue
			var b = units[unit_ids[j]]
			if not b.is_alive() or not b.visible_on_sensors or not are_hostile(a, b):
				continue
			if distance_lm(a.unit_id, b.unit_id) <= eff_range:
				active_energy_beams.append({
					"from_id": a.unit_id,
					"to_id": b.unit_id,
					"is_friendly": a.iff == CombatUnitRef.IFF.FRIENDLY
				})
				var dmg_res: Dictionary = b.apply_damage(a.energy_dps * dt, rng, 0.35)
				if dmg_res["destroyed"]:
					log_event("UNIT_DESTROYED", {"unit_id": b.unit_id, "killer_id": a.unit_id, "weapon": "ENERGY"})
				break


func _tick_salvos(dt: float) -> void:
	# Advance strike salvos first, then counter-missiles so CMs track updated positions
	for salvo in salvos:
		if salvo.kind == CombatSalvoRef.Kind.STRIKE and salvo.is_active():
			_tick_strike_salvo(salvo, dt)

	for salvo in salvos:
		if salvo.kind == CombatSalvoRef.Kind.COUNTER_MISSILE and salvo.is_active():
			_tick_cm_salvo(salvo, dt)


func _tick_strike_salvo(salvo, dt: float) -> void:
	var target = units.get(salvo.target_unit_id, null)
	if target == null or not target.is_alive():
		for m in salvo.missiles:
			if int(m["status"]) == CombatSalvoRef.MissileStatus.IN_FLIGHT:
				m["status"] = CombatSalvoRef.MissileStatus.EXPIRED
		return

	var t_state: Dictionary = sim.get_entity_state(target.unit_id)
	var tp: PackedFloat64Array = t_state["position"]
	var tv: PackedFloat64Array = t_state["velocity"]

	for m in salvo.missiles:
		if int(m["status"]) != CombatSalvoRef.MissileStatus.IN_FLIGHT:
			continue
		if sim_time >= float(m["max_flight_end"]):
			m["status"] = CombatSalvoRef.MissileStatus.EXPIRED
			continue

		var mp: PackedFloat64Array = m["pos_m"]
		var mv: PackedFloat64Array = m["vel_m"]
		var rel_p: PackedFloat64Array = PackedFloat64Array([tp[0] - mp[0], tp[1] - mp[1]])
		var rel_v: PackedFloat64Array = PackedFloat64Array([tv[0] - mv[0], tv[1] - mv[1]])

		var lat_acc: PackedFloat64Array = TacticalMath.proportional_navigation_acceleration(
			rel_p,
			rel_v,
			mv,
			float(m["pn_nav"]),
			float(m["max_lat_accel"])
		)
		var next_v: PackedFloat64Array = TacticalMath.advance_velocity(mv, lat_acc, dt)
		# Maintain cruise speed magnitude
		var speed_mps: float = float(m["speed_mps"])
		var cur_spd: float = sqrt(next_v[0] * next_v[0] + next_v[1] * next_v[1])
		if cur_spd > 1.0e-6:
			next_v = PackedFloat64Array([next_v[0] * (speed_mps / cur_spd), next_v[1] * (speed_mps / cur_spd)])
		var next_p: PackedFloat64Array = TacticalMath.advance_position(mp, next_v, PackedFloat64Array([0.0, 0.0]), dt)

		m["pos_m"] = next_p
		m["vel_m"] = next_v
		m["target_m"] = PackedFloat64Array([tp[0], tp[1]])

		var new_dx: float = tp[0] - next_p[0]
		var new_dy: float = tp[1] - next_p[1]
		var dist_m: float = sqrt(new_dx * new_dx + new_dy * new_dy)
		m["eta_time"] = sim_time + dist_m / maxf(1.0, speed_mps)

		# Cold Coast terminal pop-up reveal once within coast_reveal_range_lm
		if not salvo.revealed_terminal and (dist_m / LIGHT_MINUTE_M) <= salvo.coast_reveal_range_lm:
			salvo.revealed_terminal = true
			if not salvo.is_friendly and is_inf(salvo.report_time):
				salvo.report_time = sim_time
			log_event("COLD_COAST_REVEALED", {
				"salvo_id": salvo.salvo_id,
				"is_friendly": salvo.is_friendly,
				"target_id": target.unit_id,
				"range_lm": dist_m / LIGHT_MINUTE_M
			})

		if dist_m <= STRIKE_IMPACT_RADIUS_M:
			_resolve_strike_impact(salvo, m, target)

	if not salvo.is_active() and not salvo.resolved_logged:
		salvo.resolved_logged = true
		var sc: Dictionary = salvo.get_counts()
		var strike_launcher = units.get(salvo.launcher_id, null)
		var strike_is_player_tf: bool = (strike_launcher == null or is_player_faction(strike_launcher))
		log_event("STRIKE_SALVO_RESOLVED", {
			"salvo_id": salvo.salvo_id,
			"launcher_id": salvo.launcher_id,
			"is_friendly": salvo.is_friendly,
			"is_player_tf": strike_is_player_tf,
			"target_id": target.unit_id,
			"target_name": target.display_name,
			"target_hull_class": target.hull_class,
			"impacted": int(sc.get("impacted", 0)),
			"pd_killed": int(sc.get("pd_killed", 0)),
			"intercepted": int(sc.get("intercepted", 0)),
			"missed": int(sc.get("missed", 0)),
			"total_sw_dmg": salvo.total_sw_dmg,
			"total_hull_dmg": salvo.total_hull_dmg,
			"target_sw_collapsed": salvo.target_sw_collapsed,
			"target_destroyed": target.status == CombatUnitRef.Status.DESTROYED,
			"target_surrendered": target.status == CombatUnitRef.Status.SURRENDERED
		})


func _resolve_strike_impact(salvo, missile: Dictionary, target) -> void:
	if not target.is_alive():
		missile["status"] = CombatSalvoRef.MissileStatus.EXPIRED
		return

	# EW Penetration-Aid decoys (e.g. RANS-EW Mirage) carry no kinetic warhead:
	# they saturate terminal PD/CM sensors and expend harmlessly at target range.
	if bool(missile.get("is_ew_decoy", false)):
		missile["status"] = CombatSalvoRef.MissileStatus.EXPIRED
		return

	# Layer 1: EW / Lock Hit Probability
	if rng.randf() > salvo.hit_probability:
		missile["status"] = CombatSalvoRef.MissileStatus.MISSED
		return

	# Layer 2: Point Defense (including nearby allied escort PD screen bonus, ToT saturation, Cold Coast & Mirage EW confusion)
	var screen_bonus: float = _compute_pd_screen_bonus(target)
	var pd_evasion: float = float(salvo.missile_data.pd_evasion) if salvo.missile_data != null else 0.0
	if salvo.flight_profile == CombatSalvoRef.FlightProfile.COLD_COAST:
		pd_evasion += 0.10
	if salvo.is_tot or _is_tot_saturated_on_target(salvo, target.unit_id):
		pd_evasion += 0.20
	var ew_pd_conf: float = salvo.get_active_ew_confusion()
	if ew_pd_conf > 0.0:
		pd_evasion += ew_pd_conf
	var pd_prob: float = clampf(target.get_effective_pd_probability(screen_bonus) - pd_evasion, 0.0, 0.90)
	if rng.randf() < pd_prob:
		missile["status"] = CombatSalvoRef.MissileStatus.PD_KILLED
		log_event("MISSILE_PD_KILLED", {
			"salvo_id": salvo.salvo_id,
			"missile_id": missile["id"],
			"target_id": target.unit_id
		})
		return

	# Layer 3: Bow/Stern Throat Geometry + Sidewall Aspect -> Armor -> Hull & Subsystems
	missile["status"] = CombatSalvoRef.MissileStatus.IMPACTED
	var throat_hit: bool = _is_throat_shot(missile, target)
	var sw_before: float = target.port_sidewall_hp if target.presented_aspect == CombatUnitRef.Aspect.PORT else (target.starboard_sidewall_hp if target.presented_aspect == CombatUnitRef.Aspect.STARBOARD else 0.0)
	var dmg_res: Dictionary = target.apply_damage(
		float(missile["damage"]),
		rng,
		float(missile.get("armor_penetration", 0.0)),
		throat_hit
	)
	var sw_after: float = target.port_sidewall_hp if target.presented_aspect == CombatUnitRef.Aspect.PORT else (target.starboard_sidewall_hp if target.presented_aspect == CombatUnitRef.Aspect.STARBOARD else 0.0)
	salvo.total_sw_dmg += float(dmg_res["sidewall_absorbed"])
	salvo.total_hull_dmg += float(dmg_res["hull_damage"])
	if sw_before > 0.0 and sw_after <= 0.0:
		salvo.target_sw_collapsed = true
	log_event("MISSILE_IMPACTED", {
		"salvo_id": salvo.salvo_id,
		"missile_id": missile["id"],
		"target_id": target.unit_id,
		"sidewall_absorbed": dmg_res["sidewall_absorbed"],
		"hull_damage": dmg_res["hull_damage"],
		"throat_hit": throat_hit,
		"tubes_damaged": dmg_res.get("tubes_damaged", 0),
		"destroyed": dmg_res["destroyed"]
	})
	if throat_hit and float(dmg_res["hull_damage"]) > 0.0:
		log_event("THROAT_SHOT_HIT", {
			"salvo_id": salvo.salvo_id,
			"launcher_id": salvo.launcher_id,
			"target_id": target.unit_id,
			"target_name": target.display_name,
			"hull_damage": dmg_res["hull_damage"]
		})
	if int(dmg_res.get("tubes_damaged", 0)) > 0 and not dmg_res["destroyed"]:
		log_event("MISSILE_TUBES_DAMAGED", {
			"unit_id": target.unit_id,
			"display_name": target.display_name,
			"is_friendly": target.iff == CombatUnitRef.IFF.FRIENDLY,
			"is_player_tf": is_player_faction(target),
			"tubes_lost": int(dmg_res["tubes_damaged"]),
			"active_tubes": target.get_active_strike_tubes(),
			"max_tubes": target.strike_tubes
		})
	if dmg_res["destroyed"]:
		log_event("UNIT_DESTROYED", {
			"unit_id": target.unit_id,
			"killer_id": salvo.launcher_id,
			"weapon": "MISSILE"
		})
	elif (
		target.iff == CombatUnitRef.IFF.HOSTILE
		and target.is_alive()
		and target.surrender_hull_ratio > 0.0
		and target.can_surrender
		and (target.hull_hp / maxf(1.0, target.max_hull_hp)) <= target.surrender_hull_ratio
	):
		surrender_unit(target.unit_id)


func _tick_cm_salvo(cm_salvo, dt: float) -> void:
	var target_salvo = get_salvo(cm_salvo.target_salvo_id)
	if target_salvo == null or not target_salvo.is_active():
		for cm in cm_salvo.missiles:
			if int(cm["status"]) == CombatSalvoRef.MissileStatus.IN_FLIGHT:
				cm["status"] = CombatSalvoRef.MissileStatus.EXPIRED
		return

	var active_targets: Array[Dictionary] = target_salvo.get_active_missiles()
	for cm in cm_salvo.missiles:
		if int(cm["status"]) != CombatSalvoRef.MissileStatus.IN_FLIGHT:
			continue
		if sim_time >= float(cm["max_flight_end"]):
			cm["status"] = CombatSalvoRef.MissileStatus.EXPIRED
			continue

		# Find assigned target missile, or retarget to another active missile in the same salvo
		var tgt_m: Dictionary = _find_missile_by_id(active_targets, str(cm["target_missile_id"]))
		if tgt_m.is_empty():
			active_targets = target_salvo.get_active_missiles()
			if active_targets.is_empty():
				cm["status"] = CombatSalvoRef.MissileStatus.EXPIRED
				continue
			tgt_m = active_targets[0]
			cm["target_missile_id"] = str(tgt_m["id"])

		var mp: PackedFloat64Array = cm["pos_m"]
		var mv: PackedFloat64Array = cm["vel_m"]
		var tp: PackedFloat64Array = tgt_m["pos_m"]
		var tv: PackedFloat64Array = tgt_m["vel_m"]

		var rel_p: PackedFloat64Array = PackedFloat64Array([tp[0] - mp[0], tp[1] - mp[1]])
		var rel_v: PackedFloat64Array = PackedFloat64Array([tv[0] - mv[0], tv[1] - mv[1]])
		var lat_acc: PackedFloat64Array = TacticalMath.proportional_navigation_acceleration(
			rel_p,
			rel_v,
			mv,
			float(cm["pn_nav"]),
			float(cm["max_lat_accel"])
		)
		var next_v: PackedFloat64Array = TacticalMath.advance_velocity(mv, lat_acc, dt)
		var speed_mps: float = float(cm["speed_mps"])
		var cur_spd: float = sqrt(next_v[0] * next_v[0] + next_v[1] * next_v[1])
		if cur_spd > 1.0e-6:
			next_v = PackedFloat64Array([next_v[0] * (speed_mps / cur_spd), next_v[1] * (speed_mps / cur_spd)])
		var next_p: PackedFloat64Array = TacticalMath.advance_position(mp, next_v, PackedFloat64Array([0.0, 0.0]), dt)

		cm["pos_m"] = next_p
		cm["vel_m"] = next_v
		cm["target_m"] = PackedFloat64Array([tp[0], tp[1]])

		var dx: float = tp[0] - next_p[0]
		var dy: float = tp[1] - next_p[1]
		var dist_m: float = sqrt(dx * dx + dy * dy)
		cm["eta_time"] = sim_time + dist_m / maxf(1.0, speed_mps)

		if dist_m <= CM_INTERCEPT_RADIUS_M:
			if rng.randf() <= cm_salvo.hit_probability:
				tgt_m["status"] = CombatSalvoRef.MissileStatus.INTERCEPTED
				cm["status"] = CombatSalvoRef.MissileStatus.IMPACTED
				log_event("MISSILE_INTERCEPTED", {
					"cm_salvo_id": cm_salvo.salvo_id,
					"target_salvo_id": target_salvo.salvo_id,
					"target_missile_id": tgt_m["id"]
				})
			else:
				cm["status"] = CombatSalvoRef.MissileStatus.MISSED

	# Once all CMs in this salvo finish resolving, emit a single summary report for bridge audio/callout
	if not cm_salvo.is_active():
		var cm_counts: Dictionary = cm_salvo.get_counts()
		var tgt_counts: Dictionary = target_salvo.get_counts()
		var cm_res_launcher = units.get(cm_salvo.launcher_id, null)
		var cm_res_tgt_launcher = units.get(target_salvo.launcher_id, null)
		log_event("CM_SALVO_RESOLVED", {
			"cm_salvo_id": cm_salvo.salvo_id,
			"target_salvo_id": target_salvo.salvo_id,
			"is_friendly": cm_salvo.is_friendly,
			"is_player_tf": cm_res_launcher == null or is_player_faction(cm_res_launcher),
			"target_is_player_tf": cm_res_tgt_launcher == null or is_player_faction(cm_res_tgt_launcher),
			"intercepted": int(cm_counts.get("impacted", 0)),
			"total_targets": int(tgt_counts.get("total", 0)),
			"surviving_targets": int(tgt_counts.get("active", 0))
		})


func _is_tot_saturated_on_target(salvo, target_unit_id: String) -> bool:
	var concurrent: int = 0
	for other in salvos:
		if other.salvo_id == salvo.salvo_id:
			continue
		if other.kind == CombatSalvoRef.Kind.STRIKE and other.is_friendly == salvo.is_friendly and other.target_unit_id == target_unit_id and other.is_active():
			for om in other.get_active_missiles():
				if absf(float(om.get("eta_time", 0.0)) - sim_time) <= 3.0:
					concurrent += 1
					break
	return concurrent >= 1


func _is_throat_shot(missile: Dictionary, target) -> bool:
	if target.hull_class == "STATION":
		return false
	var t_state: Dictionary = sim.get_entity_state(target.unit_id)
	var tv: PackedFloat64Array = t_state["velocity"]
	var t_spd: float = sqrt(tv[0] * tv[0] + tv[1] * tv[1])
	if t_spd < 500.0:
		return false
	var mv: PackedFloat64Array = missile["vel_m"]
	var m_spd: float = sqrt(mv[0] * mv[0] + mv[1] * mv[1])
	if m_spd < 1.0:
		return false
	var dot_val: float = absf((mv[0] * tv[0] + mv[1] * tv[1]) / (m_spd * t_spd))
	# Within ~28 degrees of bow or stern axis -> Throat Shot!
	return dot_val >= 0.883


func _compute_pd_screen_bonus(target) -> float:
	var bonus: float = 0.0
	for uid in units:
		if uid == target.unit_id:
			continue
		var ally = units[uid]
		if ally.is_alive() and ally.iff == target.iff and ally.screen_pd_bonus > 0.0:
			var max_screen_dist: float = CombatConstantsRef.ENERGY_MAX_RANGE_LM if ally.escort_stance == CombatUnitRef.EscortStance.AEGIS_SCREEN else CombatConstantsRef.PD_SCREEN_RADIUS_LM
			if distance_lm(target.unit_id, uid) <= max_screen_dist:
				var stance_extra: float = 0.08 if ally.escort_stance == CombatUnitRef.EscortStance.AEGIS_SCREEN else 0.0
				bonus = maxf(bonus, ally.screen_pd_bonus * 0.5 + stance_extra)
	return bonus


func _find_missile_by_id(list: Array[Dictionary], mid: String) -> Dictionary:
	for m in list:
		if str(m["id"]) == mid and int(m["status"]) == CombatSalvoRef.MissileStatus.IN_FLIGHT:
			return m
	return {}


func _get_flagship_id() -> String:
	for uid in units:
		var u = units[uid]
		if u.is_flagship and u.iff == CombatUnitRef.IFF.FRIENDLY:
			return uid
	for uid in units:
		if units[uid].iff == CombatUnitRef.IFF.FRIENDLY:
			return uid
	return ""


func get_tactical_picture(observer_unit_id: String) -> Dictionary:
	var obs_id: String = observer_unit_id if units.has(observer_unit_id) else _get_flagship_id()
	var obs_pos: PackedFloat64Array = sim.get_entity_state(obs_id)["position"] if not obs_id.is_empty() else PackedFloat64Array([0.0, 0.0])

	var unit_tracks: Array[Dictionary] = []
	for uid in units:
		var u = units[uid]
		if not u.visible_on_sensors and u.iff != CombatUnitRef.IFF.FRIENDLY:
			continue
		var true_state: Dictionary = sim.get_entity_state(uid)
		var tp: PackedFloat64Array = true_state["position"]
		var tv: PackedFloat64Array = true_state["velocity"]
		var ta: PackedFloat64Array = true_state["acceleration"]
		var rel_true_lm: Vector2 = Vector2((tp[0] - obs_pos[0]) / LIGHT_MINUTE_M, (tp[1] - obs_pos[1]) / LIGHT_MINUTE_M)

		var light_delay_s: float = 0.0
		var ghost_lm: Vector2 = rel_true_lm
		var predicted_lm: Vector2 = rel_true_lm
		var uncertainty_lm: float = 0.0

		if u.iff != CombatUnitRef.IFF.FRIENDLY:
			var dist_m: float = sqrt((tp[0] - obs_pos[0]) * (tp[0] - obs_pos[0]) + (tp[1] - obs_pos[1]) * (tp[1] - obs_pos[1]))
			light_delay_s = TacticalMath.light_delay_seconds(dist_m)
			var sample_time: float = sim_time - light_delay_s
			var sample: Dictionary = sim.sample_entity(uid, sample_time)
			var gp: PackedFloat64Array
			var gv: PackedFloat64Array
			var ga: PackedFloat64Array
			if sample.get("available", false):
				gp = sample["position"]
				gv = sample["velocity"]
				ga = sample["acceleration"]
			else:
				# Analytical constant-velocity back-projection before T+00:00
				gp = PackedFloat64Array([tp[0] - tv[0] * light_delay_s, tp[1] - tv[1] * light_delay_s])
				gv = tv
				ga = PackedFloat64Array([0.0, 0.0])

			ghost_lm = Vector2((gp[0] - obs_pos[0]) / LIGHT_MINUTE_M, (gp[1] - obs_pos[1]) / LIGHT_MINUTE_M)
			var ext_p: PackedFloat64Array = TacticalMath.extrapolate_position(gp, gv, ga, light_delay_s)
			predicted_lm = Vector2((ext_p[0] - obs_pos[0]) / LIGHT_MINUTE_M, (ext_p[1] - obs_pos[1]) / LIGHT_MINUTE_M)
			uncertainty_lm = TacticalMath.uncertainty_radius(
				0.02 * LIGHT_MINUTE_M,
				5000.0,
				minf(12000.0, u.max_acceleration_mps2 * 0.25),
				light_delay_s
			) / LIGHT_MINUTE_M

		var u_vel: PackedFloat64Array = tv
		var u_acc: PackedFloat64Array = ta
		var u_wp_rel: Vector2 = Vector2.ZERO
		if u.waypoint_active:
			u_wp_rel = Vector2(
				(u.waypoint_m[0] - obs_pos[0]) / LIGHT_MINUTE_M,
				(u.waypoint_m[1] - obs_pos[1]) / LIGHT_MINUTE_M
			)
		unit_tracks.append({
			"unit_id": uid,
			"display_name": u.display_name,
			"hull_class": u.hull_class,
			"faction_id": u.faction_id,
			"iff": u.iff,
			"iff_name": u.get_iff_name(),
			"status": u.status,
			"status_name": u.get_status_name(),
			"is_flagship": u.is_flagship,
			"is_tf_leader": u.ai_behavior == CombatUnitRef.AIBehavior.ALLIED_TASK_FORCE,
			"task_group_id": u.task_group_id,
			"tf_directive": u.tf_directive,
			"hull_pct": (u.hull_hp / maxf(1.0, u.max_hull_hp)) * 100.0,
			"port_sw_pct": (u.port_sidewall_hp / maxf(1.0, u.max_sidewall_hp)) * 100.0,
			"stbd_sw_pct": (u.starboard_sidewall_hp / maxf(1.0, u.max_sidewall_hp)) * 100.0,
			"true_pos_lm": rel_true_lm,
			"ghost_pos_lm": ghost_lm,
			"predicted_pos_lm": predicted_lm,
			"uncertainty_lm": uncertainty_lm,
			"light_delay_s": light_delay_s,
			"distance_lm": rel_true_lm.length(),
			"velocity_c": Vector2(u_vel[0] / LIGHT_SPEED_MPS, u_vel[1] / LIGHT_SPEED_MPS),
			"accel_vec": Vector2(u_acc[0], u_acc[1]),
			"accel_mps2": sqrt(u_acc[0] * u_acc[0] + u_acc[1] * u_acc[1]),
			"waypoint_active": u.waypoint_active,
			"waypoint_rel_lm": u_wp_rel,
			"drive_state": u.get_drive_state_name(),
			"wedge_spinup_remaining": maxf(0.0, u.wedge_ready_time - sim_time) if u.drive_state == CombatUnitRef.DriveState.SPINNING_UP else 0.0,
			"transponder_scanned": u.transponder_scanned,
			"unmasked": u.unmasked,
			"strike_range_lm": u.strike_range_lm,
			"follow_leader_id": u.follow_leader_id,
			"presented_aspect": u.presented_aspect,
			"power_posture": u.power_posture,
			"power_posture_name": u.get_power_posture_name(),
			"reactor_heat": u.reactor_heat,
			"reactor_overheated": u.reactor_overheated,
			"roll_remaining_s": u.roll_remaining_s,
			"escort_stance": u.escort_stance,
			"escort_stance_name": u.get_escort_stance_name()
		})

	var salvo_tracks: Array[Dictionary] = []
	for s in salvos:
		if not s.is_active():
			continue
		if not s.is_friendly and not s.is_reported(sim_time):
			continue
		var active: Array[Dictionary] = s.get_active_missiles()
		var cx: float = 0.0
		var cy: float = 0.0
		var tx: float = 0.0
		var ty: float = 0.0
		var min_eta: float = INF
		for m in active:
			var p: PackedFloat64Array = m["pos_m"]
			var tm: PackedFloat64Array = m["target_m"]
			cx += p[0]
			cy += p[1]
			tx += tm[0]
			ty += tm[1]
			min_eta = minf(min_eta, maxf(0.0, float(m["eta_time"]) - sim_time))
		var inv_n: float = 1.0 / float(maxi(1, active.size()))
		cx *= inv_n
		cy *= inv_n
		tx *= inv_n
		ty *= inv_n

		# Compute live relative-to-observer coordinates so Holotank vectors never drift!
		var origin_rel_lm: Vector2 = Vector2((s.origin_m[0] - obs_pos[0]) / LIGHT_MINUTE_M, (s.origin_m[1] - obs_pos[1]) / LIGHT_MINUTE_M)
		var pos_rel_lm: Vector2 = Vector2((cx - obs_pos[0]) / LIGHT_MINUTE_M, (cy - obs_pos[1]) / LIGHT_MINUTE_M)
		var tgt_rel_lm: Vector2 = Vector2((tx - obs_pos[0]) / LIGHT_MINUTE_M, (ty - obs_pos[1]) / LIGHT_MINUTE_M)

		var cm_engaged: bool = (
			s.kind == CombatSalvoRef.Kind.STRIKE
			and has_active_cm_against(s.salvo_id, not s.is_friendly)
		)
		salvo_tracks.append({
			"salvo_id": s.salvo_id,
			"launcher_id": s.launcher_id,
			"faction_id": s.faction_id,
			"is_friendly": s.is_friendly,
			"kind": s.kind,
			"kind_name": s.get_kind_name(),
			"target_unit_id": s.target_unit_id,
			"target_salvo_id": s.target_salvo_id,
			"active_count": active.size(),
			"total_count": s.missiles.size(),
			"origin_lm": origin_rel_lm,
			"position_lm": pos_rel_lm,
			"target_lm": tgt_rel_lm,
			"eta_seconds": min_eta if min_eta < INF else 0.0,
			"cm_engaged": cm_engaged,
			"flight_profile": s.flight_profile,
			"profile_name": s.get_profile_name(),
			"is_feint": s.is_feint,
			"is_tot": s.is_tot,
			"has_ew_decoys": s.has_ew_decoys,
			"ew_decoy_count": s.ew_decoy_count,
			"apparent_signatures": s.get_apparent_signature_count(),
			"revealed_terminal": s.revealed_terminal
		})

	var beam_tracks: Array[Dictionary] = []
	for bm in active_energy_beams:
		if units.has(bm["from_id"]) and units.has(bm["to_id"]):
			var fp_b: PackedFloat64Array = sim.get_entity_state(bm["from_id"])["position"]
			var tp_b: PackedFloat64Array = sim.get_entity_state(bm["to_id"])["position"]
			beam_tracks.append({
				"from_lm": Vector2((fp_b[0] - obs_pos[0]) / LIGHT_MINUTE_M, (fp_b[1] - obs_pos[1]) / LIGHT_MINUTE_M),
				"to_lm": Vector2((tp_b[0] - obs_pos[0]) / LIGHT_MINUTE_M, (tp_b[1] - obs_pos[1]) / LIGHT_MINUTE_M),
				"is_friendly": bool(bm["is_friendly"])
			})

	return {
		"sim_time": sim_time,
		"observer_id": obs_id,
		"units": unit_tracks,
		"salvos": salvo_tracks,
		"energy_beams": beam_tracks,
		"neutral_roe_violations": neutral_roe_violations
	}
