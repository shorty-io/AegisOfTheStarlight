class_name CombatBridgeController
extends RefCounted

# Generic Bridge <-> CombatEngine adapter (Phase B).
# Connects ANY CombatEngine fleet scenario to HolotankView, BridgeUiMockup,
# and CinematicActionWindow with zero mission-specific hardcoding.

const CombatEngineRef = preload("res://scripts/combat/combat_engine.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CombatSalvoRef = preload("res://scripts/combat/combat_salvo.gd")

var engine
var star_system_data: Resource = null
var mission_id: String = "GENERIC"
var mission_title: String = "FLEET ENGAGEMENT"
var flagship_id: String = ""
var selected_contact_id: String = ""
var scenario = null
var outcome: String = "IN_PROGRESS"
var outcome_reason: String = ""

var _consumed_event_idx: int = 0
var _fired_trigger_ids: Dictionary = {}
var _pending_cues: Array[Dictionary] = []
var _cic_log: Array[Dictionary] = []


static func from_scenario(p_scenario, seed_value: int = 20260301):
	var eng = p_scenario.build_engine(seed_value)
	var ctrl = new(eng, p_scenario.star_system_data, {
		"mission_id": p_scenario.mission_id,
		"mission_title": p_scenario.mission_title,
		"flagship_id": p_scenario.flagship_id
	})
	ctrl.scenario = p_scenario
	return ctrl


func _init(p_engine = null, p_star_system: Resource = null, config: Dictionary = {}) -> void:
	engine = p_engine if p_engine != null else CombatEngineRef.new()
	star_system_data = p_star_system
	mission_id = str(config.get("mission_id", "GENERIC"))
	mission_title = str(config.get("mission_title", "FLEET ENGAGEMENT"))
	flagship_id = str(config.get("flagship_id", ""))
	if flagship_id.is_empty():
		flagship_id = _detect_flagship_id()


func _detect_flagship_id() -> String:
	for uid in engine.units:
		var u = engine.units[uid]
		if u.is_flagship and u.iff == CombatUnitRef.IFF.FRIENDLY:
			return uid
	for uid in engine.units:
		if engine.units[uid].iff == CombatUnitRef.IFF.FRIENDLY:
			return uid
	return ""


func step(real_delta: float, time_multiplier: float = 1.0) -> Array[Dictionary]:
	engine.step(real_delta, time_multiplier)
	var fresh: Array[Dictionary] = _collect_new_events()
	_evaluate_outcome()
	return fresh


func _collect_new_events() -> Array[Dictionary]:
	var fresh: Array[Dictionary] = []
	while _consumed_event_idx < engine.event_log.size():
		var ev: Dictionary = engine.event_log[_consumed_event_idx]
		_consumed_event_idx += 1
		fresh.append(ev)
		_evaluate_triggers(ev)
		var cue: Dictionary = _event_to_cinematic_cue(ev)
		if not cue.is_empty():
			_pending_cues.append(cue)
		var log_line: String = _event_to_cic_line(ev)
		if not log_line.is_empty():
			_cic_log.append({
				"time": ev.get("time", engine.sim_time),
				"text": log_line,
				"type": ev.get("type", "")
			})
	return fresh


func _evaluate_triggers(ev: Dictionary) -> void:
	if scenario == null:
		return
	var etype: String = str(ev.get("type", ""))
	for trig in scenario.triggers:
		var tid: String = str(trig.get("id", ""))
		if _fired_trigger_ids.has(tid):
			continue
		if str(trig.get("on_event", "")) == etype:
			_fired_trigger_ids[tid] = true
			if str(trig.get("action", "")) == "ALERT_FACTION":
				var fid: String = str(trig.get("faction_id", ""))
				var reason: String = str(trig.get("reason", ""))
				engine.trigger_alert(fid, reason)
				if not reason.is_empty():
					_cic_log.append({"time": engine.sim_time, "text": "[MISSION] " + reason, "type": "TRIGGER"})


func _evaluate_outcome() -> void:
	if outcome != "IN_PROGRESS" or scenario == null:
		return
	var flagship = engine.get_unit(flagship_id)
	if flagship != null and flagship.status == CombatUnitRef.Status.DESTROYED:
		outcome = "DEFEAT"
		outcome_reason = "Flagship %s destroyed in action." % flagship.display_name
		return

	var rules: Dictionary = scenario.victory_rules
	var rtype: String = str(rules.get("type", ""))
	match rtype:
		"DESTROY_TARGET":
			var tgt = engine.get_unit(str(rules.get("target_unit_id", "")))
			if tgt != null and tgt.status == CombatUnitRef.Status.DESTROYED:
				outcome = "VICTORY"
				outcome_reason = "Primary objective %s destroyed!" % tgt.display_name
		"CAPTURE_OR_NEUTRALIZE_TARGET":
			var tgt_c = engine.get_unit(str(rules.get("target_unit_id", "")))
			var need_clear: bool = bool(rules.get("require_all_hostiles_neutralized", false))
			if tgt_c != null and tgt_c.is_neutralized() and (not need_clear or _all_hostiles_neutralized()):
				if tgt_c.status == CombatUnitRef.Status.SURRENDERED:
					outcome = "VICTORY"
					outcome_reason = "%s forced to surrender and secured with intact nav-core!" % tgt_c.display_name
				else:
					outcome = "PARTIAL_VICTORY"
					outcome_reason = "%s destroyed; partial wreckage intel recovered." % tgt_c.display_name
		"NEUTRALIZE_ALL_HOSTILES":
			if _all_hostiles_neutralized():
				outcome = "VICTORY"
				outcome_reason = "All hostile forces neutralized!"
			elif rules.has("orbit_target_lm") and flagship != null:
				var d_orb: float = engine.get_unit_position_lm(flagship_id).distance_to(rules["orbit_target_lm"])
				if d_orb <= float(rules.get("orbit_radius_lm", 1.2)):
					outcome = "VICTORY"
					outcome_reason = "Flagship reached target orbital sanctuary!"


func _all_hostiles_neutralized() -> bool:
	var saw_hostile: bool = false
	for uid in engine.units:
		var u = engine.units[uid]
		if u.iff == CombatUnitRef.IFF.HOSTILE:
			saw_hostile = true
			if u.is_alive():
				return false
	return saw_hostile


func drain_cinematic_cues() -> Array[Dictionary]:
	var out: Array[Dictionary] = _pending_cues.duplicate(true)
	_pending_cues.clear()
	return out


func get_cic_log() -> Array[Dictionary]:
	return _cic_log


func select_contact(contact_id: String) -> Dictionary:
	selected_contact_id = contact_id
	return get_contact_inspector(contact_id)


func get_contact_inspector(contact_id: String) -> Dictionary:
	if contact_id.is_empty():
		return {"valid": false, "kind": "NONE"}

	if contact_id.begins_with("salvo:"):
		var sid: String = contact_id.substr(6)
		var salvo = engine.get_salvo(sid)
		if salvo == null or not salvo.is_active():
			return {"valid": false, "kind": "SALVO", "salvo_id": sid}
		var counts: Dictionary = salvo.get_counts()
		var dist_lm: float = engine.salvo_distance_to_unit_lm(salvo, flagship_id) if not flagship_id.is_empty() else 0.0
		var can_cm: bool = (
			not salvo.is_friendly
			and salvo.kind == CombatSalvoRef.Kind.STRIKE
			and not _pick_best_cm_launcher().is_empty()
		)
		return {
			"valid": true,
			"kind": "SALVO",
			"contact_id": contact_id,
			"salvo_id": sid,
			"is_friendly": salvo.is_friendly,
			"salvo_kind": salvo.get_kind_name(),
			"launcher_id": salvo.launcher_id,
			"target_unit_id": salvo.target_unit_id,
			"active_count": counts["active"],
			"total_count": counts["total"],
			"distance_lm": dist_lm,
			"can_cm": can_cm
		}

	var unit = engine.get_unit(contact_id)
	if unit == null:
		return {"valid": false, "kind": "UNIT", "unit_id": contact_id}

	var flagship = engine.get_unit(flagship_id)
	var dist: float = engine.distance_lm(flagship_id, contact_id) if (flagship != null and contact_id != flagship_id) else 0.0
	var is_hostile: bool = unit.iff == CombatUnitRef.IFF.HOSTILE and unit.is_alive()
	var can_strike: bool = (
		is_hostile
		and flagship != null
		and flagship.can_fire_strike(engine.sim_time)
		and dist <= flagship.strike_range_lm
	)
	var escort_id: String = _pick_best_strike_escort(contact_id)
	var scanner_id: String = _pick_best_scanner(contact_id)
	var can_scan: bool = (
		unit.is_alive()
		and unit.iff != CombatUnitRef.IFF.FRIENDLY
		and not unit.transponder_scanned
		and not scanner_id.is_empty()
	)
	return {
		"valid": true,
		"kind": "UNIT",
		"contact_id": contact_id,
		"unit_id": unit.unit_id,
		"display_name": unit.display_name,
		"hull_class": unit.hull_class,
		"faction_id": unit.faction_id,
		"iff": unit.iff,
		"iff_name": unit.get_iff_name(),
		"status_name": unit.get_status_name(),
		"hull_pct": (unit.hull_hp / maxf(1.0, unit.max_hull_hp)) * 100.0,
		"port_sw_pct": (unit.port_sidewall_hp / maxf(1.0, unit.max_sidewall_hp)) * 100.0,
		"stbd_sw_pct": (unit.starboard_sidewall_hp / maxf(1.0, unit.max_sidewall_hp)) * 100.0,
		"distance_lm": dist,
		"can_strike": can_strike,
		"can_escort_strike": is_hostile and not escort_id.is_empty(),
		"ready_escort_id": escort_id,
		"can_scan": can_scan,
		"scanner_id": scanner_id,
		"roe_protected": unit.iff == CombatUnitRef.IFF.CIVILIAN or unit.iff == CombatUnitRef.IFF.NEUTRAL
	}


func issue_strike(
	target_unit_id: String,
	launcher_id: String = "",
	is_tot: bool = false,
	allow_roe_violation: bool = false
) -> Dictionary:
	var chosen: String = launcher_id
	if chosen.is_empty():
		chosen = flagship_id
	elif chosen == "escort":
		chosen = _pick_best_strike_escort(target_unit_id)
		if chosen.is_empty():
			return {"ok": false, "reason": "No friendly escort ready or in missile range."}
	var res: Dictionary = engine.order_strike(chosen, target_unit_id, is_tot, allow_roe_violation)
	_collect_new_events()
	return res


func issue_counter_missile(target_salvo_id: String, launcher_id: String = "") -> Dictionary:
	var clean_id: String = target_salvo_id.substr(6) if target_salvo_id.begins_with("salvo:") else target_salvo_id
	var chosen: String = launcher_id if not launcher_id.is_empty() else _pick_best_cm_launcher()
	if chosen.is_empty():
		return {"ok": false, "reason": "No friendly counter-missile tubes ready."}
	var res: Dictionary = engine.order_counter_missile(chosen, clean_id)
	_collect_new_events()
	return res


func issue_transponder_scan(target_unit_id: String, scanner_id: String = "") -> Dictionary:
	var chosen: String = scanner_id if not scanner_id.is_empty() else _pick_best_scanner(target_unit_id)
	if chosen.is_empty():
		chosen = flagship_id
	var res: Dictionary = engine.scan_transponder(chosen, target_unit_id)
	_collect_new_events()
	return res


func issue_waypoint(target_lm: Vector2) -> bool:
	if flagship_id.is_empty():
		return false
	return engine.order_waypoint(flagship_id, target_lm)


func issue_aspect(aspect: int) -> bool:
	if flagship_id.is_empty():
		return false
	return engine.order_aspect(flagship_id, aspect)


func issue_sensor_mode(mode: int) -> bool:
	if flagship_id.is_empty():
		return false
	var ok: bool = engine.set_sensor_mode(flagship_id, mode)
	_collect_new_events()
	return ok


func issue_ew_decoy(unit_id: String = "") -> Dictionary:
	var chosen: String = unit_id
	if chosen.is_empty():
		for uid in engine.units:
			var u = engine.units[uid]
			if u.iff == CombatUnitRef.IFF.FRIENDLY and u.is_alive() and u.ew_decoy_charges > 0:
				chosen = uid
				break
	if chosen.is_empty():
		return {"ok": false, "reason": "No friendly ship has EW decoy charges left."}
	var res: Dictionary = engine.deploy_ew_decoy(chosen)
	_collect_new_events()
	return res


func get_bridge_tactical_picture() -> Dictionary:
	if flagship_id.is_empty():
		flagship_id = _detect_flagship_id()
	var pic: Dictionary = engine.get_tactical_picture(flagship_id)
	pic["engine_mode"] = true
	pic["mission_id"] = mission_id
	pic["mission_title"] = mission_title
	pic["selected_contact_id"] = selected_contact_id
	pic["outcome"] = outcome
	pic["outcome_reason"] = outcome_reason

	var flagship = engine.get_unit(flagship_id)
	if flagship != null:
		pic["flagship"] = {
			"unit_id": flagship.unit_id,
			"display_name": flagship.display_name,
			"hull_pct": (flagship.hull_hp / maxf(1.0, flagship.max_hull_hp)) * 100.0,
			"port_sw_pct": (flagship.port_sidewall_hp / maxf(1.0, flagship.max_sidewall_hp)) * 100.0,
			"stbd_sw_pct": (flagship.starboard_sidewall_hp / maxf(1.0, flagship.max_sidewall_hp)) * 100.0,
			"presented_aspect": flagship.presented_aspect,
			"pd_pct": flagship.get_effective_pd_probability() * 100.0,
			"strike_salvos_remaining": flagship.strike_salvos_remaining,
			"cm_salvos_remaining": flagship.cm_salvos_remaining
		}

	if star_system_data != null:
		pic["star_system"] = _build_star_system_dict(flagship_id)
	else:
		pic["star_system"] = {}

	return pic


func _build_star_system_dict(observer_id: String) -> Dictionary:
	var obs_lm: Vector2 = engine.get_unit_position_lm(observer_id) if not observer_id.is_empty() and engine.units.has(observer_id) else Vector2.ZERO
	var star_pos: Vector2 = -obs_lm
	var bodies_out: Array[Dictionary] = []
	var bodies_prop = star_system_data.get("bodies")
	if bodies_prop != null:
		for b in bodies_prop:
			var b_pos: Vector2 = Vector2.ZERO
			if b is Dictionary:
				b_pos = b.get("position_lm", Vector2.ZERO) - obs_lm
				bodies_out.append({
					"name": str(b.get("name", "")),
					"orbit_lm": float(b.get("orbit_lm", 0.0)),
					"position_lm": b_pos,
					"radius_px": float(b.get("radius_px", 5.0)),
					"color": b.get("color", Color(0.55, 0.72, 0.88))
				})
	return {
		"system_name": str(star_system_data.get("system_name")) if star_system_data.get("system_name") != null else "SYSTEM",
		"star_position_lm": star_pos,
		"star_color": star_system_data.get("star_color") if star_system_data.get("star_color") != null else Color(1.0, 0.96, 0.85),
		"hyper_limit_lm": float(star_system_data.get("hyper_limit_lm")) if star_system_data.get("hyper_limit_lm") != null else 15.0,
		"bodies": bodies_out
	}


func _pick_best_strike_escort(target_unit_id: String) -> String:
	var best_id: String = ""
	var best_dist: float = INF
	for uid in engine.units:
		if uid == flagship_id:
			continue
		var u = engine.units[uid]
		if u.iff == CombatUnitRef.IFF.FRIENDLY and u.can_fire_strike(engine.sim_time):
			var d: float = engine.distance_lm(uid, target_unit_id)
			if d <= u.strike_range_lm and d < best_dist:
				best_dist = d
				best_id = uid
	return best_id


func _pick_best_cm_launcher() -> String:
	# Prefer non-flagship escort screeners (e.g. Spitfire), then fall back to flagship
	for uid in engine.units:
		if uid == flagship_id:
			continue
		var u = engine.units[uid]
		if u.iff == CombatUnitRef.IFF.FRIENDLY and u.can_fire_cm(engine.sim_time):
			return uid
	var flag = engine.get_unit(flagship_id)
	if flag != null and flag.can_fire_cm(engine.sim_time):
		return flagship_id
	return ""


func _pick_best_scanner(target_unit_id: String) -> String:
	var best_id: String = ""
	var best_dist: float = INF
	for uid in engine.units:
		var u = engine.units[uid]
		if u.iff == CombatUnitRef.IFF.FRIENDLY and u.is_alive():
			var d: float = engine.distance_lm(uid, target_unit_id)
			if d <= u.transponder_scanner_range_lm and d < best_dist:
				best_dist = d
				best_id = uid
	return best_id


func _event_to_cinematic_cue(ev: Dictionary) -> Dictionary:
	var etype: String = str(ev.get("type", ""))
	var data: Dictionary = ev.get("data", {})
	match etype:
		"STRIKE_LAUNCHED":
			var launcher = engine.get_unit(str(data.get("launcher_id", "")))
			var is_friendly: bool = launcher != null and launcher.iff == CombatUnitRef.IFF.FRIENDLY
			return {
				"cue": "FRIENDLY_STRIKE_LAUNCH" if is_friendly else "HOSTILE_STRIKE_LAUNCH",
				"launcher_id": str(data.get("launcher_id", "")),
				"target_id": str(data.get("target_id", "")),
				"count": int(data.get("count", 4)),
				"salvo_id": str(data.get("salvo_id", ""))
			}
		"CM_LAUNCHED":
			var cm_launcher = engine.get_unit(str(data.get("launcher_id", "")))
			var cm_friendly: bool = cm_launcher != null and cm_launcher.iff == CombatUnitRef.IFF.FRIENDLY
			return {
				"cue": "FRIENDLY_CM_LAUNCH" if cm_friendly else "HOSTILE_CM_LAUNCH",
				"launcher_id": str(data.get("launcher_id", "")),
				"target_salvo_id": str(data.get("target_salvo_id", "")),
				"count": int(data.get("count", 4))
			}
		"MISSILE_INTERCEPTED":
			return {
				"cue": "CM_INTERCEPT",
				"target_salvo_id": str(data.get("target_salvo_id", ""))
			}
		"MISSILE_PD_KILLED":
			return {
				"cue": "PD_KILL",
				"target_id": str(data.get("target_id", ""))
			}
		"MISSILE_IMPACTED":
			var tgt = engine.get_unit(str(data.get("target_id", "")))
			return {
				"cue": "STRIKE_IMPACT",
				"target_id": str(data.get("target_id", "")),
				"target_friendly": tgt != null and tgt.iff == CombatUnitRef.IFF.FRIENDLY,
				"destroyed": bool(data.get("destroyed", false))
			}
		"TRANSPONDER_UNMASKED":
			return {
				"cue": "QSHIP_UNMASKED",
				"target_id": str(data.get("target_id", ""))
			}
		"UNIT_SURRENDERED":
			return {
				"cue": "UNIT_SURRENDERED",
				"unit_id": str(data.get("unit_id", ""))
			}
		"UNIT_DESTROYED":
			return {
				"cue": "UNIT_DESTROYED",
				"unit_id": str(data.get("unit_id", ""))
			}
	return {}


func _event_to_cic_line(ev: Dictionary) -> String:
	var etype: String = str(ev.get("type", ""))
	var d: Dictionary = ev.get("data", {})
	match etype:
		"STRIKE_LAUNCHED":
			return "[TACTICAL] Salvo %s launched (%d msl): %s -> %s" % [d.get("salvo_id", ""), int(d.get("count", 0)), d.get("launcher_id", ""), d.get("target_id", "")]
		"CM_LAUNCHED":
			return "[DEFENSE] Counter-missile salvo %s (%d CM) engaging %s" % [d.get("salvo_id", ""), int(d.get("count", 0)), d.get("target_salvo_id", "")]
		"MISSILE_INTERCEPTED":
			return "[DEFENSE] Counter-missile intercept confirmed on %s" % d.get("target_salvo_id", "")
		"MISSILE_PD_KILLED":
			return "[PD] Point-defense kill protecting %s" % d.get("target_id", "")
		"MISSILE_IMPACTED":
			return "[IMPACT] Warhead impact on %s (SW -%.0f, Hull -%.0f)" % [d.get("target_id", ""), float(d.get("sidewall_absorbed", 0.0)), float(d.get("hull_damage", 0.0))]
		"TRANSPONDER_UNMASKED":
			return "[EW] SPOOFED TRANSPONDER UNMASKED: %s is %s (%s)!" % [d.get("target_id", ""), d.get("true_name", ""), d.get("faction_id", "")]
		"UNIT_SURRENDERED":
			return "[COMMS] %s has struck colors and surrendered!" % d.get("unit_id", "")
		"UNIT_DESTROYED":
			return "[TACTICAL] %s DESTROYED!" % d.get("unit_id", "")
		"ROE_VIOLATION":
			return "[FLAG] ROE VIOLATION logged: fired on %s!" % d.get("target_id", "")
	return ""
