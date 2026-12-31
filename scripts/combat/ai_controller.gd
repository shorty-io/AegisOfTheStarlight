class_name AIController
extends RefCounted

# General-purpose behavior-driven AI controller for CombatEngine.
# Drives formation escorts, stationary defenses, cold-docked anchors,
# ambush raiders, blockade runners, and hostile cruiser/destroyer wings
# with zero mission-specific hardcoding.

const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CombatSalvoRef = preload("res://scripts/combat/combat_salvo.gd")
const LIGHT_MINUTE_M: float = CombatUnitRef.LIGHT_MINUTE_M


func update_unit(engine, unit, _dt: float) -> void:
	if unit == null or not unit.is_alive():
		return

	match unit.ai_behavior:
		CombatUnitRef.AIBehavior.PLAYER_CONTROLLED:
			return
		CombatUnitRef.AIBehavior.FORMATION_ESCORT:
			_update_formation_escort(engine, unit)
		CombatUnitRef.AIBehavior.STATIONARY_DEFENSE:
			_update_stationary_defense(engine, unit)
		CombatUnitRef.AIBehavior.COLD_DOCKED:
			_update_cold_docked(engine, unit)
		CombatUnitRef.AIBehavior.AMBUSH_LURK:
			_update_ambush_lurk(engine, unit)
		CombatUnitRef.AIBehavior.CONVOY_TRANSIT:
			_update_convoy_transit(engine, unit)
		CombatUnitRef.AIBehavior.BLOCKADE_RUNNER:
			_update_blockade_runner(engine, unit)
		CombatUnitRef.AIBehavior.RAIDER_CRUISER:
			_update_combatant(engine, unit, 3.8)
		CombatUnitRef.AIBehavior.PICKET_DESTROYER:
			_update_combatant(engine, unit, 2.6)
		CombatUnitRef.AIBehavior.ALLIED_TASK_FORCE:
			_update_allied_task_force(engine, unit)


func _update_formation_escort(engine, unit) -> void:
	if not unit.follow_leader_id.is_empty() and engine.units.has(unit.follow_leader_id):
		var leader = engine.units[unit.follow_leader_id]
		if leader != null and leader.is_alive():
			var leader_state: Dictionary = engine.get_unit_state(leader.unit_id)
			var my_state: Dictionary = engine.get_unit_state(unit.unit_id)
			var lp: PackedFloat64Array = leader_state["position"]
			var lv: PackedFloat64Array = leader_state["velocity"]
			var la: PackedFloat64Array = leader_state["acceleration"]
			var mp: PackedFloat64Array = my_state["position"]
			var mv: PackedFloat64Array = my_state["velocity"]

			var desired_x: float = lp[0] + unit.formation_offset_m[0]
			var desired_y: float = lp[1] + unit.formation_offset_m[1]

			if unit.escort_stance == CombatUnitRef.EscortStance.FORWARD_PICKET:
				var near_h = _find_nearest_hostile(engine, unit)
				var fwd: PackedFloat64Array = PackedFloat64Array([1.0, 0.0])
				if near_h != null:
					fwd = _direction_between(engine, leader.unit_id, near_h.unit_id)
				else:
					var l_spd: float = sqrt(lv[0] * lv[0] + lv[1] * lv[1])
					if l_spd > 500.0:
						fwd = PackedFloat64Array([lv[0] / l_spd, lv[1] / l_spd])
				desired_x = lp[0] + fwd[0] * (1.75 * LIGHT_MINUTE_M) + unit.formation_offset_m[0] * 0.5
				desired_y = lp[1] + fwd[1] * (1.75 * LIGHT_MINUTE_M) + unit.formation_offset_m[1] * 0.5
			elif unit.escort_stance == CombatUnitRef.EscortStance.FLANK_HAMMER:
				var near_f = _find_nearest_hostile(engine, unit)
				var side_sign: float = -1.0 if (unit.unit_id.hash() % 2 == 0) else 1.0
				if near_f != null:
					var to_h: PackedFloat64Array = _direction_between(engine, leader.unit_id, near_f.unit_id)
					var perp_x: float = -to_h[1] * side_sign
					var perp_y: float = to_h[0] * side_sign
					desired_x = lp[0] + to_h[0] * (1.15 * LIGHT_MINUTE_M) + perp_x * (1.85 * LIGHT_MINUTE_M)
					desired_y = lp[1] + to_h[1] * (1.15 * LIGHT_MINUTE_M) + perp_y * (1.85 * LIGHT_MINUTE_M)
				else:
					desired_x = lp[0] + unit.formation_offset_m[0] * 2.5
					desired_y = lp[1] + unit.formation_offset_m[1] * 2.5

			var err_x: float = desired_x - mp[0]
			var err_y: float = desired_y - mp[1]
			var verr_x: float = lv[0] - mv[0]
			var verr_y: float = lv[1] - mv[1]

			# Critically damped PD formation hold + leader acceleration feedforward
			var kp: float = 0.0004
			var kd: float = 0.04
			var ax: float = la[0] + err_x * kp + verr_x * kd
			var ay: float = la[1] + err_y * kp + verr_y * kd
			engine.set_unit_acceleration(unit.unit_id, _clamp_accel(ax, ay, unit.get_effective_max_acceleration()))
			unit.presented_aspect = leader.presented_aspect

			# Escorts attached to an Allied Task Force leader (e.g. TF 14.4) fire autonomously alongside their leader
			if leader.ai_behavior == CombatUnitRef.AIBehavior.ALLIED_TASK_FORCE:
				if unit.can_fire_strike(engine.sim_time) and unit.is_broadside_unmasked():
					if unit.ai_next_fire_time < 0.0 or engine.sim_time >= unit.ai_next_fire_time:
						var fire_tgt = null
						if not leader.tf_target_id.is_empty():
							var ct = engine.get_unit(leader.tf_target_id)
							if ct != null and ct.is_alive() and ct.iff == CombatUnitRef.IFF.HOSTILE and engine.distance_lm(unit.unit_id, ct.unit_id) <= unit.strike_range_lm:
								fire_tgt = ct
						if fire_tgt == null:
							var near_h = _find_nearest_hostile(engine, unit)
							if near_h != null and engine.distance_lm(unit.unit_id, near_h.unit_id) <= unit.strike_range_lm:
								fire_tgt = near_h
						if fire_tgt != null:
							var res_e: Dictionary = engine.order_strike(unit.unit_id, fire_tgt.unit_id)
							if res_e.get("ok", false):
								unit.ai_next_fire_time = engine.sim_time + unit.strike_reload_seconds

	if unit.ai_auto_cm:
		_try_defensive_cm(engine, unit, 2.5)


func _update_stationary_defense(engine, unit) -> void:
	# Stations NEVER move, disengage, or hyper out.
	unit.can_hyper = false
	engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
	_try_defensive_cm(engine, unit, 2.0)

	if unit.ai_alerted and unit.can_fire_strike(engine.sim_time):
		if unit.ai_next_fire_time < 0.0 or engine.sim_time >= unit.ai_next_fire_time:
			var target = _find_nearest_hostile(engine, unit)
			if target != null and engine.distance_lm(unit.unit_id, target.unit_id) <= unit.strike_range_lm:
				var res: Dictionary = engine.order_strike(unit.unit_id, target.unit_id)
				if res.get("ok", false):
					unit.ai_next_fire_time = engine.sim_time + unit.strike_reload_seconds


func _update_cold_docked(engine, unit) -> void:
	engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
	if not unit.ai_alerted:
		return

	if unit.drive_state == CombatUnitRef.DriveState.OFFLINE:
		engine.power_up_drive(unit.unit_id)
		engine.log_event("COLD_START_BEGIN", {
			"unit_id": unit.unit_id,
			"ready_time": unit.wedge_ready_time
		})
	elif unit.is_drive_online():
		unit.ai_behavior = CombatUnitRef.AIBehavior.RAIDER_CRUISER
		engine.log_event("COLD_START_COMPLETE", {"unit_id": unit.unit_id})


func _update_ambush_lurk(engine, unit) -> void:
	engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
	var should_wake: bool = unit.ai_alerted
	if not should_wake and unit.ai_wake_range_lm > 0.0:
		var t_near = _find_nearest_hostile(engine, unit)
		if t_near != null:
			var d_near: float = engine.distance_lm(unit.unit_id, t_near.unit_id)
			var eff_wake: float = unit.ai_wake_range_lm * (1.35 if t_near.sensor_mode == CombatUnitRef.SensorMode.ACTIVE else 1.0)
			if d_near <= eff_wake:
				should_wake = true
				unit.ai_alerted = true
	if not should_wake:
		return

	# Power up gravity wedge — CombatEngine automatically reveals the wedge spike on sensors!
	if unit.drive_state == CombatUnitRef.DriveState.OFFLINE:
		engine.power_up_drive(unit.unit_id)
		engine.log_event("AMBUSH_REVEALED", {"unit_id": unit.unit_id})
	if unit.is_capital:
		unit.ai_behavior = CombatUnitRef.AIBehavior.RAIDER_CRUISER
	else:
		unit.ai_behavior = CombatUnitRef.AIBehavior.PICKET_DESTROYER


func _update_convoy_transit(engine, unit) -> void:
	if unit.waypoint_active and unit.max_acceleration_mps2 > 0.0:
		var st: Dictionary = engine.get_unit_state(unit.unit_id)
		var pos: PackedFloat64Array = st["position"]
		var vel: PackedFloat64Array = st["velocity"]
		var dx: float = unit.waypoint_m[0] - pos[0]
		var dy: float = unit.waypoint_m[1] - pos[1]
		var dist_m: float = sqrt(dx * dx + dy * dy)
		if dist_m > 1.0:
			var ux: float = dx / dist_m
			var uy: float = dy / dist_m
			# Steer steadily toward jump gate up to merchant cruise speed cap
			var desired_vx: float = ux * unit.max_speed_mps
			var desired_vy: float = uy * unit.max_speed_mps
			var ax: float = (desired_vx - vel[0]) * 0.08
			var ay: float = (desired_vy - vel[1]) * 0.08
			engine.set_unit_acceleration(unit.unit_id, _clamp_accel(ax, ay, unit.max_acceleration_mps2))
		else:
			engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
	else:
		engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
	if unit.iff == CombatUnitRef.IFF.HOSTILE:
		_try_defensive_cm(engine, unit, 1.5)


func _update_blockade_runner(engine, unit) -> void:
	if not unit.unmasked:
		engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
		return

	unit.iff = CombatUnitRef.IFF.HOSTILE
	var hull_ratio: float = unit.hull_hp / maxf(1.0, unit.max_hull_hp)
	if hull_ratio <= unit.surrender_hull_ratio:
		engine.surrender_unit(unit.unit_id)
		return

	# Hyper-escape deadline: once unmasked the blockade runner spools its hyper generator and translates out
	if unit.hyper_escape_time < 0.0 and unit.can_hyper:
		unit.hyper_escape_time = engine.sim_time + unit.hyper_escape_seconds
		engine.log_event("HYPER_SPOOLING", {
			"unit_id": unit.unit_id,
			"display_name": unit.display_name,
			"eta_seconds": unit.hyper_escape_seconds
		})
	if unit.hyper_escape_time >= 0.0 and engine.sim_time >= unit.hyper_escape_time:
		unit.status = CombatUnitRef.Status.HYPERED_OUT
		engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
		engine.log_event("UNIT_HYPERED_OUT", {"unit_id": unit.unit_id, "display_name": unit.display_name})
		return

	# Escape burn along configured vector (or away from nearest hostile)
	if absf(unit.ai_escape_accel_m[0]) > 1.0e-3 or absf(unit.ai_escape_accel_m[1]) > 1.0e-3:
		engine.set_unit_acceleration(unit.unit_id, _clamp_accel(unit.ai_escape_accel_m[0], unit.ai_escape_accel_m[1], unit.max_acceleration_mps2))
	else:
		var threat = _find_nearest_hostile(engine, unit)
		if threat != null:
			var away: PackedFloat64Array = _direction_between(engine, threat.unit_id, unit.unit_id)
			engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([away[0] * unit.max_acceleration_mps2, away[1] * unit.max_acceleration_mps2]))

	_pick_best_sidewall(engine, unit)
	_try_defensive_cm(engine, unit, 1.5)

	if unit.can_fire_strike(engine.sim_time) and (unit.ai_next_fire_time < 0.0 or engine.sim_time >= unit.ai_next_fire_time):
		var target = _find_nearest_hostile(engine, unit)
		if target != null and engine.distance_lm(unit.unit_id, target.unit_id) <= unit.strike_range_lm:
			var res: Dictionary = engine.order_strike(unit.unit_id, target.unit_id)
			if res.get("ok", false):
				unit.ai_next_fire_time = engine.sim_time + unit.strike_reload_seconds


func _update_allied_task_force(engine, unit) -> void:
	# Sister Allied Task Force leader (e.g., TF 14.4 RANS Sovereign):
	# Automated sidewall rolling & Counter-Missile defense, hybrid player directives + right-click waypoints.
	_pick_best_sidewall(engine, unit)
	_try_defensive_cm(engine, unit, 2.5)

	var st: Dictionary = engine.get_unit_state(unit.unit_id)
	var pos: PackedFloat64Array = st["position"]
	var vel: PackedFloat64Array = st["velocity"]
	var max_acc: float = unit.get_effective_max_acceleration()

	var desired_m: PackedFloat64Array = PackedFloat64Array([pos[0], pos[1]])
	var have_goal: bool = false

	if unit.waypoint_active:
		var dx_w: float = unit.waypoint_m[0] - pos[0]
		var dy_w: float = unit.waypoint_m[1] - pos[1]
		if sqrt(dx_w * dx_w + dy_w * dy_w) <= 0.15 * LIGHT_MINUTE_M:
			unit.waypoint_active = false
			if unit.tf_directive == "WAYPOINT":
				unit.tf_directive = "HOLD_SECTOR"
		else:
			desired_m = unit.waypoint_m
			have_goal = true
	else:
		var target = null
		if not unit.tf_target_id.is_empty():
			var cand = engine.get_unit(unit.tf_target_id)
			if cand != null and cand.is_alive() and cand.iff == CombatUnitRef.IFF.HOSTILE:
				target = cand
		if target == null:
			target = _find_nearest_hostile(engine, unit)

		if unit.tf_directive == "INTERCEPT_TARGET" and target != null:
			var t_st: Dictionary = engine.get_unit_state(target.unit_id)
			var tp: PackedFloat64Array = t_st["position"]
			var d_vec: PackedFloat64Array = _direction_between(engine, target.unit_id, unit.unit_id)
			var pref_m: float = minf(5.2, unit.strike_range_lm * 0.72) * LIGHT_MINUTE_M
			desired_m = PackedFloat64Array([tp[0] + d_vec[0] * pref_m, tp[1] + d_vec[1] * pref_m])
			have_goal = true
		elif unit.tf_directive == "PINCER_FLANK" and target != null:
			var t_st2: Dictionary = engine.get_unit_state(target.unit_id)
			var tp2: PackedFloat64Array = t_st2["position"]
			var flag_id: String = ""
			for uid_f in engine.units:
				if engine.units[uid_f].is_flagship and engine.units[uid_f].is_alive():
					flag_id = uid_f
					break
			var ref_dir: PackedFloat64Array = (
				_direction_between(engine, target.unit_id, flag_id)
				if not flag_id.is_empty()
				else _direction_between(engine, target.unit_id, unit.unit_id)
			)
			# Swing ~75 degrees off flagship-to-target axis to establish a two-axis crossfire!
			var cos_a: float = 0.2588
			var sin_a: float = -0.9659
			var rx: float = ref_dir[0] * cos_a - ref_dir[1] * sin_a
			var ry: float = ref_dir[0] * sin_a + ref_dir[1] * cos_a
			var flank_r: float = minf(5.4, unit.strike_range_lm * 0.76) * LIGHT_MINUTE_M
			desired_m = PackedFloat64Array([tp2[0] + rx * flank_r, tp2[1] + ry * flank_r])
			have_goal = true
		elif unit.tf_directive == "SUPPORT_FLAGSHIP":
			for uid_f2 in engine.units:
				if engine.units[uid_f2].is_flagship and engine.units[uid_f2].is_alive():
					var f_st: Dictionary = engine.get_unit_state(uid_f2)
					var fp: PackedFloat64Array = f_st["position"]
					desired_m = PackedFloat64Array([fp[0] - 0.95 * LIGHT_MINUTE_M, fp[1] - 0.95 * LIGHT_MINUTE_M])
					have_goal = true
					break

	if have_goal:
		var dx: float = desired_m[0] - pos[0]
		var dy: float = desired_m[1] - pos[1]
		var dist_m: float = sqrt(dx * dx + dy * dy)
		if dist_m > 0.05 * LIGHT_MINUTE_M:
			var ux: float = dx / dist_m
			var uy: float = dy / dist_m
			var desired_spd: float = minf(unit.max_speed_mps, sqrt(maxf(0.0, 2.0 * max_acc * 0.55 * dist_m)))
			var ax: float = (ux * desired_spd - vel[0]) * 0.06
			var ay: float = (uy * desired_spd - vel[1]) * 0.06
			engine.set_unit_acceleration(unit.unit_id, _clamp_accel(ax, ay, max_acc))
		else:
			engine.set_unit_acceleration(unit.unit_id, _clamp_accel(-vel[0] * 0.08, -vel[1] * 0.08, max_acc))
	else:
		# HOLD_SECTOR: damp velocity smoothly to hold patrol boundary
		engine.set_unit_acceleration(unit.unit_id, _clamp_accel(-vel[0] * 0.06, -vel[1] * 0.06, max_acc))

	# Autonomous strike fire against designated target (or nearest hostile in range)
	if unit.can_fire_strike(engine.sim_time) and unit.is_broadside_unmasked():
		if unit.ai_next_fire_time < 0.0 or engine.sim_time >= unit.ai_next_fire_time:
			var fire_tgt = null
			if not unit.tf_target_id.is_empty():
				var ct = engine.get_unit(unit.tf_target_id)
				if ct != null and ct.is_alive() and ct.iff == CombatUnitRef.IFF.HOSTILE and engine.distance_lm(unit.unit_id, ct.unit_id) <= unit.strike_range_lm:
					fire_tgt = ct
			if fire_tgt == null:
				var near_h = _find_nearest_hostile(engine, unit)
				if near_h != null and engine.distance_lm(unit.unit_id, near_h.unit_id) <= unit.strike_range_lm:
					fire_tgt = near_h
			if fire_tgt != null:
				var res: Dictionary = engine.order_strike(unit.unit_id, fire_tgt.unit_id)
				if res.get("ok", false):
					unit.ai_next_fire_time = engine.sim_time + unit.strike_reload_seconds


func _update_combatant(engine, unit, preferred_range_lm: float) -> void:
	# Running dark (gravity wedge OFFLINE): drift silently on inertia until alerted or target enters wake range
	if unit.drive_state == CombatUnitRef.DriveState.OFFLINE:
		engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
		var should_wake: bool = unit.ai_alerted
		if not should_wake and unit.ai_wake_range_lm > 0.0:
			var t_dark = _find_nearest_hostile(engine, unit)
			if t_dark != null:
				var d_dark: float = engine.distance_lm(unit.unit_id, t_dark.unit_id)
				var eff_wake: float = unit.ai_wake_range_lm * (1.35 if t_dark.sensor_mode == CombatUnitRef.SensorMode.ACTIVE else 1.0)
				if d_dark <= eff_wake:
					should_wake = true
		if should_wake:
			engine.power_up_drive(unit.unit_id)
			unit.sensor_mode = CombatUnitRef.SensorMode.ACTIVE
		return

	# Gravity wedge SPINNING_UP: emitting on sensors, but cannot accelerate, raise sidewalls, or open fire until online
	if unit.drive_state == CombatUnitRef.DriveState.SPINNING_UP:
		engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
		_try_defensive_cm(engine, unit, 0.6)
		return

	var hull_ratio: float = unit.hull_hp / maxf(1.0, unit.max_hull_hp)

	# Morale evaluation (surrender / disengage)
	if unit.status == CombatUnitRef.Status.ACTIVE:
		if hull_ratio <= unit.surrender_hull_ratio:
			engine.surrender_unit(unit.unit_id)
			return
		elif unit.can_hyper and hull_ratio <= unit.disengage_hull_ratio:
			unit.status = CombatUnitRef.Status.DISENGAGING
			unit.disengage_start_time = engine.sim_time
			engine.log_event("UNIT_DISENGAGING", {"unit_id": unit.unit_id})
		elif unit.can_hyper and unit.strike_tubes > 0 and unit.strike_salvos_remaining <= 0 and not engine.has_active_strike_from(unit.unit_id):
			# Magazines dry and last salvo resolved: withdraw and hyper out rather than idle forever
			unit.status = CombatUnitRef.Status.DISENGAGING
			unit.disengage_start_time = engine.sim_time
			engine.log_event("UNIT_DISENGAGING", {"unit_id": unit.unit_id, "display_name": unit.display_name, "reason": "MAGAZINE_DRY"})

	# Defensive CM (self-defense & tight 0.6 lm wing screen only)
	_try_defensive_cm(engine, unit, 0.6)
	_pick_best_sidewall(engine, unit)

	var target = _find_nearest_hostile(engine, unit)
	if unit.status == CombatUnitRef.Status.DISENGAGING:
		if target != null:
			var away: PackedFloat64Array = _direction_between(engine, target.unit_id, unit.unit_id)
			engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([away[0] * unit.max_acceleration_mps2, away[1] * unit.max_acceleration_mps2]))
		if unit.disengage_start_time >= 0.0 and (engine.sim_time - unit.disengage_start_time) >= unit.disengage_duration_seconds:
			unit.status = CombatUnitRef.Status.HYPERED_OUT
			engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
			engine.log_event("UNIT_HYPERED_OUT", {"unit_id": unit.unit_id, "display_name": unit.display_name})
		return

	if target == null:
		engine.set_unit_acceleration(unit.unit_id, PackedFloat64Array([0.0, 0.0]))
		return

	# Maneuver toward preferred engagement range
	var dist_lm: float = engine.distance_lm(unit.unit_id, target.unit_id)
	var to_target: PackedFloat64Array = _direction_between(engine, unit.unit_id, target.unit_id)
	var my_state: Dictionary = engine.get_unit_state(unit.unit_id)
	var mv: PackedFloat64Array = my_state["velocity"]
	var range_err_lm: float = dist_lm - preferred_range_lm

	if absf(range_err_lm) > 0.35:
		var sign_dir: float = 1.0 if range_err_lm > 0.0 else -1.0
		var ax: float = to_target[0] * sign_dir * unit.max_acceleration_mps2 * 0.65 - mv[0] * 0.015
		var ay: float = to_target[1] * sign_dir * unit.max_acceleration_mps2 * 0.65 - mv[1] * 0.015
		engine.set_unit_acceleration(unit.unit_id, _clamp_accel(ax, ay, unit.max_acceleration_mps2))
	else:
		# Broadside orbit / velocity matching
		var ax_b: float = -mv[0] * 0.02
		var ay_b: float = -mv[1] * 0.02
		engine.set_unit_acceleration(unit.unit_id, _clamp_accel(ax_b, ay_b, unit.max_acceleration_mps2 * 0.5))

	# Fire strike salvo when ready, detected on sensors, and within weapon envelope
	if unit.visible_on_sensors and unit.can_fire_strike(engine.sim_time) and dist_lm <= unit.strike_range_lm:
		# Follow-up heavy salvo after a feint probe!
		if unit.ai_pending_feint_followup_time >= 0.0 and engine.sim_time >= unit.ai_pending_feint_followup_time:
			var f_tgt_id: String = unit.ai_pending_feint_target_id if engine.units.has(unit.ai_pending_feint_target_id) and engine.units[unit.ai_pending_feint_target_id].is_alive() else target.unit_id
			unit.ai_pending_feint_followup_time = -1.0
			unit.ai_pending_feint_target_id = ""
			var res_f: Dictionary = engine.order_strike(unit.unit_id, f_tgt_id, false, false, CombatSalvoRef.FlightProfile.SPRINT, false)
			if res_f.get("ok", false):
				unit.ai_next_fire_time = engine.sim_time + unit.strike_reload_seconds
		elif unit.ai_next_fire_time < 0.0 or engine.sim_time >= unit.ai_next_fire_time:
			var is_capital_raider: bool = unit.is_capital and unit.iff == CombatUnitRef.IFF.HOSTILE
			var tactic_roll: float = engine.rng.randf() if engine.rng != null else 0.9
			if is_capital_raider and dist_lm >= 3.0 and unit.strike_salvos_remaining >= 2 and tactic_roll < 0.22:
				# Launch a 2-missile Feint probe to bait player CMs, then fire the real salvo 12s later!
				var res_feint: Dictionary = engine.order_strike(unit.unit_id, target.unit_id, false, false, CombatSalvoRef.FlightProfile.FEINT, true)
				if res_feint.get("ok", false):
					unit.ai_pending_feint_followup_time = engine.sim_time + 12.0
					unit.ai_pending_feint_target_id = target.unit_id
					unit.ai_next_fire_time = engine.sim_time + 12.0
			elif is_capital_raider and dist_lm >= 3.0 and tactic_roll < 0.45:
				# Cold Coast stealth salvo — stays dark until terminal pop-up!
				var res_cc: Dictionary = engine.order_strike(unit.unit_id, target.unit_id, false, false, CombatSalvoRef.FlightProfile.COLD_COAST, false)
				if res_cc.get("ok", false):
					unit.ai_next_fire_time = engine.sim_time + unit.strike_reload_seconds
			else:
				var res: Dictionary = engine.order_strike(unit.unit_id, target.unit_id)
				if res.get("ok", false):
					unit.ai_next_fire_time = engine.sim_time + unit.strike_reload_seconds


func _try_defensive_cm(engine, unit, screen_radius_lm: float) -> void:
	if not unit.can_fire_cm(engine.sim_time):
		return

	var best_salvo = null
	var best_dist: float = INF
	for salvo in engine.salvos:
		if salvo.kind != CombatSalvoRef.Kind.STRIKE or not salvo.is_active():
			continue
		if salvo.is_friendly == (unit.iff == CombatUnitRef.IFF.FRIENDLY):
			continue
		# Cold Coast stealth salvos cannot be intercepted by enemy CMs until terminal pop-up reveal!
		if not salvo.revealed_terminal:
			continue
		if not engine.units.has(salvo.target_unit_id):
			continue
		var tgt = engine.units[salvo.target_unit_id]
		if tgt == null or not tgt.is_alive():
			continue
		if tgt.unit_id != unit.unit_id and engine.distance_lm(unit.unit_id, tgt.unit_id) > screen_radius_lm:
			continue
		# Avoid double-spending CM if another friendly CM salvo is already intercepting this salvo
		if engine.has_active_cm_against(salvo.salvo_id, unit.iff == CombatUnitRef.IFF.FRIENDLY):
			continue
		var centroid_dist: float = engine.salvo_distance_to_unit_lm(salvo, unit.unit_id)
		var cm_max_range: float = 3.2
		if unit.cm_missile_data != null and unit.cm_missile_data.get("max_range_lm") != null:
			cm_max_range = float(unit.cm_missile_data.max_range_lm)
		if centroid_dist >= 0.45 and centroid_dist <= cm_max_range and centroid_dist < best_dist:
			best_dist = centroid_dist
			best_salvo = salvo

	if best_salvo != null:
		engine.order_counter_missile(unit.unit_id, best_salvo.salvo_id)


func _find_nearest_hostile(engine, unit):
	var best = null
	var best_score: float = INF
	var prefer_flagship: bool = (
		unit.ai_behavior == CombatUnitRef.AIBehavior.RAIDER_CRUISER
		or unit.ai_behavior == CombatUnitRef.AIBehavior.BLOCKADE_RUNNER
	)
	for other_id in engine.units:
		if other_id == unit.unit_id:
			continue
		var other = engine.units[other_id]
		if other == null or not other.is_alive():
			continue
		if not engine.are_hostile(unit, other):
			continue
		# Symmetric Honorverse stealth: AI cannot see or target a ship running dark (wedge OFFLINE + PASSIVE) outside cold-detection range!
		if other.iff == CombatUnitRef.IFF.FRIENDLY:
			if not engine.is_detected_by_iff(other, unit.iff):
				continue
		elif not other.visible_on_sensors:
			continue
		var d: float = engine.distance_lm(unit.unit_id, other_id)
		var score: float = d
		# Raiders in convoy-interdiction or VIP-hunt battles pursue freighters/pickets if unopposed,
		# but switch to intercepting warships that surge out to meet them.
		if unit.iff == CombatUnitRef.IFF.HOSTILE and (other.hull_class == "FREIGHTER" or other.hull_class == "PKT") and d <= unit.strike_range_lm + 1.5:
			score -= 0.75
		# Capital raiders & Q-Ships prioritize the enemy flagship (within weapon range) instead of dogpiling a forward scout!
		elif prefer_flagship and other.is_flagship and d <= unit.strike_range_lm:
			score -= 2.5
		elif unit.ai_behavior == CombatUnitRef.AIBehavior.PICKET_DESTROYER and other.is_flagship and unit.unit_id.ends_with("_1") and d <= unit.strike_range_lm:
			score -= 1.5
		if score < best_score:
			best_score = score
			best = other
	return best


func _pick_best_sidewall(engine, unit) -> void:
	if unit.is_rolling() or unit.max_sidewall_hp <= 0.0:
		return
	var port_pct: float = unit.port_sidewall_hp / unit.max_sidewall_hp
	var stbd_pct: float = unit.starboard_sidewall_hp / unit.max_sidewall_hp
	if unit.presented_aspect == CombatUnitRef.Aspect.FORE or unit.presented_aspect == CombatUnitRef.Aspect.AFT:
		unit.presented_aspect = CombatUnitRef.Aspect.PORT if port_pct >= stbd_pct else CombatUnitRef.Aspect.STARBOARD
	elif unit.presented_aspect == CombatUnitRef.Aspect.PORT and port_pct < 0.35 and stbd_pct >= 0.65:
		engine.order_roll_ship(unit.unit_id)
	elif unit.presented_aspect == CombatUnitRef.Aspect.STARBOARD and stbd_pct < 0.35 and port_pct >= 0.65:
		engine.order_roll_ship(unit.unit_id)


func _direction_between(engine, from_id: String, to_id: String) -> PackedFloat64Array:
	var fp: PackedFloat64Array = engine.get_unit_state(from_id)["position"]
	var tp: PackedFloat64Array = engine.get_unit_state(to_id)["position"]
	var dx: float = tp[0] - fp[0]
	var dy: float = tp[1] - fp[1]
	var len_m: float = sqrt(dx * dx + dy * dy)
	if len_m <= 1.0e-6:
		return PackedFloat64Array([1.0, 0.0])
	return PackedFloat64Array([dx / len_m, dy / len_m])


func _clamp_accel(ax: float, ay: float, max_accel: float) -> PackedFloat64Array:
	if max_accel <= 0.0:
		return PackedFloat64Array([0.0, 0.0])
	var mag: float = sqrt(ax * ax + ay * ay)
	if mag > max_accel and mag > 1.0e-9:
		var scale: float = max_accel / mag
		return PackedFloat64Array([ax * scale, ay * scale])
	return PackedFloat64Array([ax, ay])
