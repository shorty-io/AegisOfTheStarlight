extends RefCounted

# Pure win/lose evaluation per victory rule type (dispatch table).
#
# Each evaluator receives the CombatBridgeController and the scenario victory_rules,
# and returns {} while the mission is undecided, or {"outcome": String, "reason": String}.
# Optional per-type "updaters" run immediately before evaluation for generic objective
# upkeep that is intrinsic to the rule type (convoy gate extraction, orbit-ready
# announcement). All mission-specific scripting lives in scenario triggers instead.

const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")

const ORBIT_READY_FLAG: String = "_orbit_objective_announced"

var evaluators: Dictionary = {}
var updaters: Dictionary = {}
var hyper_out_evaluators: Dictionary = {}


func _init() -> void:
	evaluators = {
		"ESCORT_AND_ELIMINATE": _eval_escort_and_eliminate,
		"RESCUE_VIP": _eval_rescue_vip,
		"ESCORT_CONVOY": _eval_escort_convoy,
		"DESTROY_AND_HYPER_OUT": _eval_none,
		"DESTROY_TARGET": _eval_destroy_target,
		"CAPTURE_OR_NEUTRALIZE_TARGET": _eval_capture_or_neutralize,
		"NEUTRALIZE_ALL_HOSTILES": _eval_neutralize_all_hostiles,
		"DRIVE_OUT_RAIDERS": _eval_drive_out_raiders,
		"DEFEND_SYSTEM_INVASION": _eval_defend_system_invasion,
		"PLANETARY_ASSAULT_DROP": _eval_planetary_assault_drop
	}
	updaters = {
		"ESCORT_CONVOY": _update_escort_convoy,
		"NEUTRALIZE_ALL_HOSTILES": _update_neutralize_all_hostiles,
		"PLANETARY_ASSAULT_DROP": _update_planetary_assault_drop
	}
	hyper_out_evaluators = {
		"DESTROY_AND_HYPER_OUT": _hyper_destroy_and_hyper_out
	}


func register(rule_type: String, evaluator: Callable, updater: Callable = Callable()) -> void:
	evaluators[rule_type] = evaluator
	if updater.is_valid():
		updaters[rule_type] = updater


func update(ctrl, rules: Dictionary) -> void:
	var fn = updaters.get(str(rules.get("type", "")), null)
	if fn is Callable and (fn as Callable).is_valid():
		fn.call(ctrl, rules)


func evaluate(ctrl, rules: Dictionary) -> Dictionary:
	var fn = evaluators.get(str(rules.get("type", "")), null)
	if fn is Callable and (fn as Callable).is_valid():
		return fn.call(ctrl, rules)
	return {}


# Called when the flagship crossed the hyper-limit on a HYPER_OUT course.
func evaluate_hyper_out(ctrl, rules: Dictionary) -> Dictionary:
	var fn = hyper_out_evaluators.get(str(rules.get("type", "")), null)
	if fn is Callable and (fn as Callable).is_valid():
		return fn.call(ctrl, rules)
	return _result("ESCAPED", "Task Group translated across the hyper-limit and withdrew from the system.")


static func _result(outcome: String, reason: String) -> Dictionary:
	return {"outcome": outcome, "reason": reason}


static func _count_hostiles(engine, predicate: Callable) -> int:
	var n: int = 0
	for uid in engine.units:
		var u = engine.units[uid]
		if u.iff == CombatUnitRef.IFF.HOSTILE and predicate.call(uid, u):
			n += 1
	return n


# --- Hyper-out ----------------------------------------------------------------

func _hyper_destroy_and_hyper_out(ctrl, rules: Dictionary) -> Dictionary:
	var engine = ctrl.engine
	var b_tgt = engine.get_unit(str(rules.get("target_unit_id", "")))
	if b_tgt != null and b_tgt.status == CombatUnitRef.Status.DESTROYED:
		var extra_kills: int = _count_hostiles(engine, func(uid, u): return uid != b_tgt.unit_id and u.is_neutralized())
		return _result("VICTORY", "%s destroyed and Task Force translated safely into hyper! %d/10 protecting Hegemony warships neutralized — Prototype Glaive mass production authorized!" % [b_tgt.display_name, extra_kills])
	return _result("ESCAPED", "Task Force translated across the hyper-limit before destroying the primary target.")


# --- Evaluators ---------------------------------------------------------------

func _eval_none(_ctrl, _rules: Dictionary) -> Dictionary:
	return {}


func _eval_escort_and_eliminate(ctrl, rules: Dictionary) -> Dictionary:
	var engine = ctrl.engine
	var vip_id: String = str(rules.get("vip_unit_id", "rans_mercury"))
	var mand_id: String = str(rules.get("mandatory_target_id", "furnace_queen"))
	var arrived_flag: String = str(rules.get("vip_arrived_flag", "vip_arrived"))
	var vip = engine.get_unit(vip_id)
	if vip == null or vip.status == CombatUnitRef.Status.DESTROYED:
		return _result("DEFEAT", "RANS Mercury was destroyed before delivering the Republic diplomatic delegation to Cinder I (Ashfall).")
	var mand_u = engine.get_unit(mand_id)
	var mand_neutralized: bool = (mand_u != null and mand_u.is_neutralized())
	var mand_boarded: bool = (mand_u != null and mand_u.boarded)
	if ctrl.has_mission_flag(arrived_flag) and mand_neutralized:
		var lacs_k: int = _count_hostiles(engine, func(_uid, u): return u.hull_class == "LAC" and u.is_neutralized())
		return _result("VICTORY", (
			"RANS Mercury reached Ashfall orbit AND Marine boarding of BNS Furnace Queen captured Vaelor arms manifests! Cinder signs the Alliance Accord (%d/10 LACs neutralized)." % lacs_k
			if mand_boarded
			else "RANS Mercury safely delivered the Republic delegation to Ashfall orbit and BNS Furnace Queen is neutralized! Cinder signs the Alliance Accord (%d/10 LACs neutralized)." % lacs_k
		))
	return {}


func _eval_rescue_vip(ctrl, rules: Dictionary) -> Dictionary:
	var engine = ctrl.engine
	var vip_id: String = str(rules.get("vip_unit_id", "usfn_herald"))
	var vip = engine.get_unit(vip_id)
	if vip == null or vip.status == CombatUnitRef.Status.DESTROYED:
		return _result("DEFEAT", "USFN Herald was destroyed before reaching the hyper-limit. No Federal witnesses survived to refute Vaelor's false-flag claims.")
	var ext_flag: String = str(rules.get("vip_extracted_flag", ""))
	var extracted: bool = ctrl.has_mission_flag(ext_flag) if not ext_flag.is_empty() else vip.status == CombatUnitRef.Status.HYPERED_OUT
	if extracted:
		var boarded_proof: bool = engine.intel_captured
		var raiders_k: int = _count_hostiles(engine, func(_uid, u): return u.is_neutralized())
		return _result("VICTORY", (
			"USFN Herald escaped into hyper with the Veridian investigators AND captured raider nav-cores prove Vaelor's false flag! (%d/6 raiders neutralized.)" % raiders_k
			if boarded_proof
			else "USFN Herald translated safely into hyper with the Veridian investigators! Federal witnesses confirm Republic rescue against unflagged raiders (%d/6 neutralized)." % raiders_k
		))
	return {}


func _update_escort_convoy(ctrl, rules: Dictionary) -> void:
	# Freighters entering the gate radius translate out (generic ESCORT_CONVOY mechanic).
	var engine = ctrl.engine
	var gate_lm: Vector2 = rules.get("extract_pos_lm", Vector2(-2.6, -11.5))
	var gate_rad_lm: float = float(rules.get("extract_radius_lm", 0.75))
	var total_f: int = 0
	var extracted_f: int = 0
	for uid_f in engine.units:
		var uf = engine.units[uid_f]
		if uf.iff == CombatUnitRef.IFF.FRIENDLY and uf.hull_class == "FREIGHTER":
			total_f += 1
			if uf.is_alive():
				if engine.get_unit_position_lm(uid_f).distance_to(gate_lm) <= gate_rad_lm:
					uf.status = CombatUnitRef.Status.HYPERED_OUT
					engine.set_unit_acceleration(uid_f, PackedFloat64Array([0.0, 0.0]))
					extracted_f += 1
					engine.log_event("CONVOY_EXTRACTED", {
						"unit_id": uid_f,
						"display_name": uf.display_name,
						"extracted": extracted_f,
						"total": total_f
					})
			elif uf.status == CombatUnitRef.Status.HYPERED_OUT:
				extracted_f += 1


func _eval_escort_convoy(ctrl, rules: Dictionary) -> Dictionary:
	var engine = ctrl.engine
	var total_f: int = 0
	var extracted_f: int = 0
	var alive_f: int = 0
	for uid_f in engine.units:
		var uf = engine.units[uid_f]
		if uf.iff == CombatUnitRef.IFF.FRIENDLY and uf.hull_class == "FREIGHTER":
			total_f += 1
			if uf.is_alive():
				alive_f += 1
			elif uf.status == CombatUnitRef.Status.HYPERED_OUT:
				extracted_f += 1
	if total_f <= 0 or alive_f != 0:
		return {}
	var min_vic: int = int(rules.get("min_victory_survivors", 3))
	var raiders_killed: int = _count_hostiles(engine, func(_uid, u): return u.is_neutralized())
	if extracted_f >= min_vic:
		return _result("VICTORY", "%d/%d Caledon electronics freighters safely reached the Vespera Jump Gate! (%d/8 Hegemony raiders neutralized.)" % [extracted_f, total_f, raiders_killed])
	elif extracted_f >= 1:
		return _result("PARTIAL_VICTORY", "Only %d/%d freighters reached the Vespera Jump Gate — Glaive parts shipment severely depleted (%d/8 raiders neutralized)." % [extracted_f, total_f, raiders_killed])
	return _result("DEFEAT", "All %d Caledon electronics freighters were lost before reaching the Vespera Jump Gate." % total_f)


func _eval_destroy_target(ctrl, rules: Dictionary) -> Dictionary:
	var tgt = ctrl.engine.get_unit(str(rules.get("target_unit_id", "")))
	if tgt != null and tgt.status == CombatUnitRef.Status.DESTROYED:
		return _result("VICTORY", "Primary objective %s destroyed!" % tgt.display_name)
	return {}


func _eval_capture_or_neutralize(ctrl, rules: Dictionary) -> Dictionary:
	var tgt_c = ctrl.engine.get_unit(str(rules.get("target_unit_id", "")))
	var need_clear: bool = bool(rules.get("require_all_hostiles_neutralized", false))
	if tgt_c != null and tgt_c.status == CombatUnitRef.Status.HYPERED_OUT:
		return _result("FAILED", "%s escaped via hyper translation — interdiction failed." % tgt_c.display_name)
	elif tgt_c != null and tgt_c.is_neutralized() and (not need_clear or ctrl.are_all_hostiles_neutralized()):
		if tgt_c.status == CombatUnitRef.Status.SURRENDERED:
			return _result("VICTORY", "%s forced to surrender and secured with intact nav-core!%s" % [tgt_c.display_name, ctrl._escaped_suffix()])
		return _result("PARTIAL_VICTORY", "%s destroyed; partial wreckage intel recovered.%s" % [tgt_c.display_name, ctrl._escaped_suffix()])
	return {}


static func _flagship_reached_orbit(ctrl, rules: Dictionary) -> bool:
	var orbit_pos: Vector2 = rules.get("orbit_target_lm", Vector2(10.0, 0.0))
	var orbit_bid: String = str(rules.get("orbit_body_id", ""))
	if not orbit_bid.is_empty():
		var b_info: Dictionary = ctrl.get_body_world_pos_lm(orbit_bid)
		if b_info.get("found", false):
			orbit_pos = b_info["world_lm"]
	var flagship = ctrl.engine.get_unit(ctrl.flagship_id)
	if flagship != null and (rules.has("orbit_target_lm") or not orbit_bid.is_empty()):
		var d_orb: float = ctrl.engine.get_unit_position_lm(ctrl.flagship_id).distance_to(orbit_pos)
		return d_orb <= float(rules.get("orbit_radius_lm", 1.2))
	return false


func _update_neutralize_all_hostiles(ctrl, rules: Dictionary) -> void:
	if not bool(rules.get("require_orbit", false)):
		return
	if ctrl.has_mission_flag(ORBIT_READY_FLAG):
		return
	if ctrl.are_all_hostiles_neutralized() and not _flagship_reached_orbit(ctrl, rules):
		ctrl.set_mission_flag(ORBIT_READY_FLAG, true)
		ctrl.engine.log_event("ORBIT_OBJECTIVE_READY", {
			"body_id": str(rules.get("orbit_body_id", "")),
			"body_name": str(rules.get("orbit_body_name", "target planet")),
			"has_surrendered": ctrl.has_unboarded_surrendered_hostile()
		})


func _eval_neutralize_all_hostiles(ctrl, rules: Dictionary) -> Dictionary:
	var engine = ctrl.engine
	var reached_orbit: bool = _flagship_reached_orbit(ctrl, rules)
	var hostiles_clear: bool = ctrl.are_all_hostiles_neutralized()
	if bool(rules.get("require_orbit", false)):
		if reached_orbit and (hostiles_clear or not bool(rules.get("require_clear_before_orbit", false))):
			if engine.intel_captured:
				return _result("VICTORY", "Task Group reached %s orbit with captured Vaelor Hegemony nav-cores!" % str(rules.get("orbit_body_name", "target")))
			return _result("PARTIAL_VICTORY", "Task Group reached %s orbit — raiders neutralized, attackers remain UNIDENTIFIED." % str(rules.get("orbit_body_name", "target")))
		return {}
	if hostiles_clear:
		if not engine.intel_captured and ctrl.has_unboarded_surrendered_hostile() and not reached_orbit:
			return {}
		if engine.intel_captured:
			return _result("VICTORY", "Hostile raiders neutralized and Vaelor Hegemony nav-cores captured!")
		return _result("PARTIAL_VICTORY", "All raiders neutralized — attackers remain UNIDENTIFIED (no vessel boarded).")
	elif reached_orbit:
		if engine.intel_captured:
			return _result("VICTORY", "Task Group reached target orbit with captured nav-cores!")
		return _result("PARTIAL_VICTORY", "Task Group reached target orbit — raiders remain unidentified.")
	return {}


func _eval_drive_out_raiders(ctrl, rules: Dictionary) -> Dictionary:
	var engine = ctrl.engine
	var unmask_flag: String = str(rules.get("raiders_unmasked_flag", "m07_raiders_unmasked"))
	if not unmask_flag.is_empty() and not ctrl.has_mission_flag(unmask_flag):
		return {}
	# Wait until all hostile warships are either destroyed, surrendered, or driven into hyper
	var active_hostiles: int = _count_hostiles(engine, func(_uid, u): return u.is_alive())
	if active_hostiles > 0:
		return {}
	var total_hostiles: int = _count_hostiles(engine, func(_uid, _u): return true)
	var neutralized: int = _count_hostiles(engine, func(_uid, u):
		return u.status == CombatUnitRef.Status.DESTROYED or u.status == CombatUnitRef.Status.SURRENDERED
	)
	var heavy_thresh: int = int(rules.get("heavy_retribution_kills", 4))
	if neutralized >= heavy_thresh:
		return _result("VICTORY", "BITTER VICTORY — HEAVY RETRIBUTION: Vespera's orbital factories were destroyed, but Task Force 14.2 mauled the retreating Vaelor raiders (%d/%d neutralized before hyper)!" % [neutralized, total_hostiles])
	return _result("PARTIAL_VICTORY", "PYRRHIC VICTORY — INTRUDERS DRIVEN OUT: The Vaelor raiders have been driven from Vespera (%d/%d neutralized), but Aurelia's orbital factories lie in ruins. Alcyone stands on the brink." % [neutralized, total_hostiles])


func _eval_defend_system_invasion(ctrl, rules: Dictionary) -> Dictionary:
	var engine = ctrl.engine
	var defense_pt: Vector2 = rules.get("defense_point_lm", Vector2(8.0, 0.0))
	var breach_r: float = float(rules.get("breach_radius_lm", 1.2))
	var defense_name: String = str(rules.get("defense_name", "New Geneva II"))
	var lha_ids: Array = rules.get("lha_unit_ids", [])

	# Immediate defeat if any assault transport reaches orbital drop range
	for lid in lha_ids:
		var lu = engine.get_unit(str(lid))
		if lu != null and lu.is_alive() and lu.visible_on_sensors:
			if engine.get_unit_position_lm(str(lid)).distance_to(defense_pt) <= breach_r:
				return _result("FAILED", "NEW GENEVA BREACHED: %s reached %s orbital drop range — Vaelor ground forces are landing!" % [lu.display_name, defense_name])

	var inv_flag: String = str(rules.get("invasion_flag", "m08_invasion_revealed"))
	if not inv_flag.is_empty() and not ctrl.has_mission_flag(inv_flag):
		return {}

	# Wait until all hostile warships (including both LHAs) are neutralized or driven into hyper
	var active_hostiles: int = _count_hostiles(engine, func(_uid, u): return u.is_alive())
	if active_hostiles > 0:
		return {}

	var tf_leader_id: String = str(rules.get("allied_tf_leader_id", "sovereign"))
	var tf_units: Array = rules.get("allied_tf_units", [])
	var tf_leader = engine.get_unit(tf_leader_id)
	var tf_leader_alive: bool = tf_leader != null and tf_leader.is_alive()
	var tf_lost: int = 0
	for tuid in tf_units:
		var tu = engine.get_unit(str(tuid))
		if tu == null or not tu.is_alive():
			tf_lost += 1
	var max_losses: int = int(rules.get("allied_tf_max_losses", 2))
	if tf_leader_alive and tf_lost <= max_losses:
		return _result("VICTORY", "DECISIVE VICTORY — NEW GENEVA HELD: Both Vaelor Dominion assault transports were destroyed and the Veridian invasion shattered with Task Force 14.4 intact! Alcyone's supply lifeline holds!")
	return _result("PARTIAL_VICTORY", "COSTLY VICTORY — NEW GENEVA SAVED: The Vaelor invasion was broken before reaching %s, but Task Force 14.4 suffered heavy losses (%d/%d lost)." % [defense_name, tf_lost, maxi(1, tf_units.size())])


func _update_planetary_assault_drop(ctrl, rules: Dictionary) -> void:
	var engine = ctrl.engine
	if ctrl.has_mission_flag("m09_drop_ready"):
		return
	var station_id: String = str(rules.get("station_id", "odp_caldera"))
	var st_u = engine.get_unit(station_id)
	var station_neutralized: bool = st_u == null or st_u.is_neutralized()
	if not station_neutralized:
		return
	var drop_pt: Vector2 = rules.get("drop_point_lm", Vector2(3.8, 0.5))
	var drop_r: float = float(rules.get("drop_radius_lm", 1.45))
	var lha_ids: Array = rules.get("lha_unit_ids", ["centurion", "bulwark"])
	var any_lha_in_range: bool = false
	var any_lha_alive: bool = false
	for lid in lha_ids:
		var lu = engine.get_unit(str(lid))
		if lu != null and lu.is_alive():
			any_lha_alive = true
			if engine.get_unit_position_lm(str(lid)).distance_to(drop_pt) <= drop_r:
				any_lha_in_range = true
	var active_hostiles: int = _count_hostiles(engine, func(_uid, u): return u.is_alive())
	var qrf_flag: String = str(rules.get("counterattack_flag", "m09_counterattack_revealed"))
	var qrf_done: bool = qrf_flag.is_empty() or ctrl.has_mission_flag(qrf_flag)
	if any_lha_alive and (any_lha_in_range or (qrf_done and active_hostiles == 0)):
		ctrl.set_mission_flag("m09_drop_ready", true)


func _eval_planetary_assault_drop(ctrl, rules: Dictionary) -> Dictionary:
	var engine = ctrl.engine
	var lha_ids: Array = rules.get("lha_unit_ids", ["centurion", "bulwark"])
	var lhas_alive: int = 0
	for lid in lha_ids:
		var lu = engine.get_unit(str(lid))
		if lu != null and lu.is_alive():
			lhas_alive += 1
	if lhas_alive == 0:
		return _result("FAILED", "OPERATION PHOENIX FAILED: Both Alcyone Marine Landing Ship Carriers were destroyed — planetary assault on Ashfall aborted.")

	var qrf_flag: String = str(rules.get("counterattack_flag", "m09_counterattack_revealed"))
	if not qrf_flag.is_empty() and not ctrl.has_mission_flag(qrf_flag):
		return {}
	var station_id: String = str(rules.get("station_id", "odp_caldera"))
	var st_u = engine.get_unit(station_id)
	if st_u != null and not st_u.is_neutralized():
		return {}
	var active_hostiles: int = _count_hostiles(engine, func(_uid, u): return u.is_alive())
	if active_hostiles > 0:
		return {}
	if not ctrl.has_mission_flag("m09_drop_launched"):
		return {}

	var station_captured: bool = st_u != null and (st_u.boarded or st_u.status == CombatUnitRef.Status.SURRENDERED)
	if lhas_alive >= 2 and station_captured:
		return _result("VICTORY", "DECISIVE VICTORY — OPERATION PHOENIX: ODP Caldera Watch captured by Republic Marines and both Landing Ship Carriers completed full drops onto Ashfall! Cinder is liberated!")
	return _result("PARTIAL_VICTORY", "COSTLY VICTORY — BEACHHEAD ESTABLISHED: Maj. Gen. Elena Morales's Marines landed on Ashfall (%d/2 LHAs intact; ODP Caldera Watch %s). Cinder is liberated!" % [lhas_alive, "captured" if station_captured else "destroyed"])
