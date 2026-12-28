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
var active_intercept_course: String = "NONE"
var scenario = null
var outcome: String = "IN_PROGRESS"
var outcome_reason: String = ""
var eng_reactor_heat: float = 0.0
var eng_sw_boost_ready_time: float = -1.0
var eng_dc_active: bool = false
var eng_tube_repair_active: bool = false
var eng_tube_repair_progress: float = 0.0
var eng_overdrive_active: bool = false
var eng_dc_speed_mult: float = 1.0
var commander_perk_applied: bool = false

var _consumed_event_idx: int = 0
var _fired_trigger_ids: Dictionary = {}
var _dry_hint_given: bool = false
var _orbit_ready_announced: bool = false
var _hyper_ready_announced: bool = false
var _reinf_warn_announced: bool = false
var _reinf_spawned: bool = false
var _m04_ghost_warned: bool = false
var _m04_pincer_a_sprung: bool = false
var _m04_pincer_b_sprung: bool = false
var _m05_usfn_hailed: bool = false
var _m05_ambush_sprung: bool = false
var _m06_governor_hailed: bool = false
var _m06_wave1_sprung: bool = false
var _m06_wave2_sprung: bool = false
var _m06_wave3_sprung: bool = false
var _m06_mercury_arrived: bool = false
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
	var prev_t: float = engine.sim_time
	engine.step(real_delta, time_multiplier)
	var sim_dt: float = maxf(0.0, engine.sim_time - prev_t)
	_tick_engineering(sim_dt)
	var fresh: Array[Dictionary] = _collect_new_events()
	_evaluate_outcome()
	_check_magazines_dry()
	return fresh


func _check_magazines_dry() -> void:
	if _dry_hint_given or outcome != "IN_PROGRESS":
		return
	var friendly_tubes: int = 0
	var friendly_salvos: int = 0
	for uid in engine.units:
		var u = engine.units[uid]
		if u.iff == CombatUnitRef.IFF.FRIENDLY and u.is_alive():
			friendly_tubes += u.strike_tubes
			friendly_salvos += u.strike_salvos_remaining
	if friendly_tubes <= 0 or friendly_salvos > 0:
		return
	for s in engine.salvos:
		if s.is_friendly and s.kind == CombatSalvoRef.Kind.STRIKE and s.is_active():
			return
	var armed_hostiles: int = 0
	for uid in engine.units:
		var h = engine.units[uid]
		if h.iff == CombatUnitRef.IFF.HOSTILE and h.is_alive() and h.visible_on_sensors:
			armed_hostiles += 1
	if armed_hostiles <= 0:
		return
	_dry_hint_given = true
	engine.log_event("MAGAZINES_DRY", {"hostiles_remaining": armed_hostiles})
	_collect_new_events()


func _escaped_suffix() -> String:
	var n_esc: int = 0
	for uid in engine.units:
		var u = engine.units[uid]
		if u.iff == CombatUnitRef.IFF.HOSTILE and u.status == CombatUnitRef.Status.HYPERED_OUT:
			n_esc += 1
	return (" (%d hostile vessel%s escaped via hyper translation.)" % [n_esc, "s" if n_esc != 1 else ""]) if n_esc > 0 else ""


func apply_commander_profile(profile: Resource) -> void:
	if profile == null or commander_perk_applied or engine == null:
		return
	commander_perk_applied = true
	var ew_bonus: float = float(profile.get_ew_track_bonus()) if profile.has_method("get_ew_track_bonus") else 0.0
	var reload_mult: float = float(profile.get_reload_speed_mult()) if profile.has_method("get_reload_speed_mult") else 1.0
	var energy_mult: float = float(profile.get_energy_dps_mult()) if profile.has_method("get_energy_dps_mult") else 1.0
	var sw_mult: float = float(profile.get_sidewall_hp_mult()) if profile.has_method("get_sidewall_hp_mult") else 1.0
	var pd_bonus: float = float(profile.get_pd_bonus()) if profile.has_method("get_pd_bonus") else 0.0
	eng_dc_speed_mult = float(profile.get_dc_speed_mult()) if profile.has_method("get_dc_speed_mult") else 1.0
	for uid in engine.units:
		var u = engine.units[uid]
		if u.iff != CombatUnitRef.IFF.FRIENDLY:
			continue
		if ew_bonus > 0.0:
			u.sensor_strength_passive *= (1.0 + ew_bonus * 2.0)
			u.sensor_strength_active *= (1.0 + ew_bonus * 2.0)
		if reload_mult < 0.999:
			u.strike_reload_seconds *= reload_mult
			u.cm_reload_seconds *= reload_mult
		if energy_mult > 1.001:
			u.energy_dps *= energy_mult
		if sw_mult > 1.001:
			u.max_sidewall_hp *= sw_mult
			u.port_sidewall_hp *= sw_mult
			u.starboard_sidewall_hp *= sw_mult
		if pd_bonus > 0.0:
			u.base_pd_probability = minf(0.85, u.base_pd_probability + pd_bonus)


func _tick_engineering(sim_dt: float) -> void:
	if sim_dt <= 0.0:
		return
	var flag = engine.get_unit(flagship_id)
	if flag == null or not flag.is_alive():
		return
	var heat_delta: float = -0.35 * sim_dt
	if eng_dc_active:
		heat_delta += 0.12 * sim_dt
		var dc_dt: float = sim_dt * eng_dc_speed_mult
		var max_patch: float = flag.max_hull_hp * 0.90
		if flag.hull_hp < max_patch:
			flag.hull_hp = minf(max_patch, flag.hull_hp + 0.55 * dc_dt)
		flag.subsys_reactor_hp = minf(100.0, flag.subsys_reactor_hp + 0.5 * dc_dt)
		flag.subsys_fire_control_hp = minf(100.0, flag.subsys_fire_control_hp + 0.5 * dc_dt)
		# Damage Control repairs blown sidewall emitter nodes up to 50% capacity (jump-starting collapsed 0 HP sidewalls)
		var sw_repair_cap: float = flag.max_sidewall_hp * 0.50
		if flag.is_drive_online():
			if flag.port_sidewall_hp < sw_repair_cap:
				flag.port_sidewall_hp = minf(sw_repair_cap, flag.port_sidewall_hp + 0.18 * dc_dt)
			if flag.starboard_sidewall_hp < sw_repair_cap:
				flag.starboard_sidewall_hp = minf(sw_repair_cap, flag.starboard_sidewall_hp + 0.18 * dc_dt)
		if (
			flag.hull_hp >= max_patch - 0.1
			and flag.subsys_reactor_hp >= 99.5
			and flag.subsys_fire_control_hp >= 99.5
			and flag.port_sidewall_hp >= sw_repair_cap - 0.1
			and flag.starboard_sidewall_hp >= sw_repair_cap - 0.1
		):
			eng_dc_active = false
	if eng_tube_repair_active:
		if flag.strike_tubes_damaged <= 0:
			eng_tube_repair_active = false
			eng_tube_repair_progress = 0.0
		else:
			heat_delta += 0.08 * sim_dt
			var tube_dt: float = sim_dt * eng_dc_speed_mult
			eng_tube_repair_progress += tube_dt / 25.0
			while eng_tube_repair_progress >= 1.0 and flag.strike_tubes_damaged > 0:
				eng_tube_repair_progress -= 1.0
				flag.strike_tubes_damaged = maxi(0, flag.strike_tubes_damaged - 1)
				engine.log_event("MISSILE_TUBE_REPAIRED", {
					"unit_id": flag.unit_id,
					"display_name": flag.display_name,
					"active_tubes": flag.get_active_strike_tubes(),
					"max_tubes": flag.strike_tubes,
					"remaining_damaged": flag.strike_tubes_damaged
				})
			if flag.strike_tubes_damaged <= 0:
				eng_tube_repair_active = false
				eng_tube_repair_progress = 0.0
	if eng_overdrive_active:
		heat_delta += 0.65 * sim_dt
		if eng_reactor_heat >= 95.0:
			eng_overdrive_active = false
			flag.reactor_overdrive = false
	eng_reactor_heat = clampf(eng_reactor_heat + heat_delta, 0.0, 100.0)


func issue_sidewall_boost() -> Dictionary:
	var flag = engine.get_unit(flagship_id)
	if flag == null or not flag.is_alive():
		return {"ok": false, "reason": "Flagship unavailable."}
	if eng_sw_boost_ready_time > engine.sim_time:
		return {"ok": false, "reason": "Sidewall capacitors recharging."}
	if flag.presented_aspect == CombatUnitRef.Aspect.PORT:
		flag.port_sidewall_hp = minf(flag.max_sidewall_hp, flag.port_sidewall_hp + 38.0)
	elif flag.presented_aspect == CombatUnitRef.Aspect.STARBOARD:
		flag.starboard_sidewall_hp = minf(flag.max_sidewall_hp, flag.starboard_sidewall_hp + 38.0)
	else:
		if flag.port_sidewall_hp <= flag.starboard_sidewall_hp:
			flag.port_sidewall_hp = minf(flag.max_sidewall_hp, flag.port_sidewall_hp + 38.0)
		else:
			flag.starboard_sidewall_hp = minf(flag.max_sidewall_hp, flag.starboard_sidewall_hp + 38.0)
	eng_reactor_heat = minf(100.0, eng_reactor_heat + 24.0)
	eng_sw_boost_ready_time = engine.sim_time + 75.0
	_cic_log.append({"time": engine.sim_time, "text": "[ENGINEERING] Emergency capacitor boost routed +38 HP to sidewall!", "type": "ENG"})
	return {"ok": true}


func toggle_damage_control() -> Dictionary:
	var flag = engine.get_unit(flagship_id)
	if flag == null or not flag.is_alive():
		return {"ok": false, "reason": "Flagship unavailable."}
	eng_dc_active = not eng_dc_active
	return {"ok": true, "active": eng_dc_active}


func toggle_tube_repair() -> Dictionary:
	var flag = engine.get_unit(flagship_id)
	if flag == null or not flag.is_alive():
		return {"ok": false, "reason": "Flagship unavailable."}
	if not eng_tube_repair_active and flag.strike_tubes_damaged <= 0:
		return {"ok": false, "reason": "All missile tubes operational."}
	eng_tube_repair_active = not eng_tube_repair_active
	if not eng_tube_repair_active:
		eng_tube_repair_progress = 0.0
	else:
		_cic_log.append({
			"time": engine.sim_time,
			"text": "[ENGINEERING] Ordnance repair teams dispatched to restore %d damaged missile tube(s)!" % flag.strike_tubes_damaged,
			"type": "ENG"
		})
	return {"ok": true, "active": eng_tube_repair_active}


func toggle_reactor_overdrive() -> Dictionary:
	var flag = engine.get_unit(flagship_id)
	if flag == null or not flag.is_alive():
		return {"ok": false, "reason": "Flagship unavailable."}
	eng_overdrive_active = not eng_overdrive_active
	flag.reactor_overdrive = eng_overdrive_active
	return {"ok": true, "active": eng_overdrive_active}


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
		var cause_str: String = ""
		for i in range(engine.event_log.size() - 1, -1, -1):
			var ev_d: Dictionary = engine.event_log[i]
			if str(ev_d.get("type", "")) == "UNIT_DESTROYED" and str(ev_d.get("data", {}).get("unit_id", "")) == flagship_id:
				cause_str = " by %s (%s)" % [str(ev_d["data"].get("killer_id", "hostile")), str(ev_d["data"].get("weapon", "FIRE"))]
				break
		outcome_reason = "Flagship %s destroyed%s." % [flagship.display_name, cause_str]
		return

	var rules: Dictionary = scenario.victory_rules
	var rtype: String = str(rules.get("type", ""))
	# Universal Hyper-Out check when player plots HYPER_OUT and crosses outside the system's hyper-limit
	if active_intercept_course == "HYPER_OUT" and flagship != null and flagship.is_alive():
		var f_pos: Vector2 = engine.get_unit_position_lm(flagship_id)
		var crossed_hl: bool = false
		if star_system_data != null:
			var star_dist: float = f_pos.distance_to(star_system_data.star_world_origin_lm)
			crossed_hl = star_dist >= float(star_system_data.hyper_limit_lm)
		else:
			crossed_hl = f_pos.x <= -2.5
		if crossed_hl:
			if str(rules.get("type", "")) == "DESTROY_AND_HYPER_OUT":
				var b_tgt = engine.get_unit(str(rules.get("target_unit_id", "")))
				if b_tgt != null and b_tgt.status == CombatUnitRef.Status.DESTROYED:
					var extra_kills: int = 0
					for uid_k in engine.units:
						var uk = engine.units[uid_k]
						if uk.iff == CombatUnitRef.IFF.HOSTILE and uid_k != b_tgt.unit_id and uk.is_neutralized():
							extra_kills += 1
					outcome = "VICTORY"
					outcome_reason = "%s destroyed and Task Force translated safely into hyper! %d/10 protecting Hegemony warships neutralized — Prototype Glaive mass production authorized!" % [b_tgt.display_name, extra_kills]
				else:
					outcome = "ESCAPED"
					outcome_reason = "Task Force translated across the hyper-limit before destroying the primary target."
			else:
				outcome = "ESCAPED"
				outcome_reason = "Task Group translated across the hyper-limit and withdrew from the system."
			return

	match rtype:
		"ESCORT_AND_ELIMINATE":
			var vip_id6: String = str(rules.get("vip_unit_id", "rans_mercury"))
			var mand_id: String = str(rules.get("mandatory_target_id", "furnace_queen"))
			var orbit_lm: Vector2 = rules.get("extract_pos_lm", Vector2(3.80, 0.50))
			var orbit_rad: float = float(rules.get("extract_radius_lm", 0.65))

			var gov_t: float = float(rules.get("governor_hail_s", 25.0))
			if gov_t > 0.0 and engine.sim_time >= gov_t and not _m06_governor_hailed:
				_m06_governor_hailed = true
				engine.log_event("GHOST_SIGNAL_ALERT", {
					"speaker": "GOVERNOR TAREK SOLIS (ASHFALL)",
					"voice_id": "ashfall_governor_hail",
					"urgent": false,
					"text": "Task Force 14.2, welcome to Cinder! Be advised: Brotherhood of Ashfall militants have hijacked orbital defense LAC hangars and gone dark in the mining belt. Keep RANS Mercury safe!"
				})

			var w1_t: float = float(rules.get("wave_1_time_s", 65.0))
			if w1_t > 0.0 and engine.sim_time >= w1_t and not _m06_wave1_sprung:
				_m06_wave1_sprung = true
				var w1_ids: Array = rules.get("wave_1_ids", [])
				var idx1: int = 0
				for uid1 in w1_ids:
					var u1 = engine.get_unit(str(uid1))
					if u1 != null and u1.is_alive():
						u1.ai_alerted = true
						u1.drive_state = CombatUnitRef.DriveState.ONLINE
						u1.visible_on_sensors = true
						var fire_delay: float = 20.0 + float(idx1) * 8.0
						u1.strike_reload_ready_time = engine.sim_time + fire_delay
						u1.ai_next_fire_time = engine.sim_time + fire_delay
						idx1 += 1
				engine.log_event("GHOST_SIGNAL_ALERT", {
					"speaker": "SENSORS — CINDER BELT",
					"urgent": true,
					"text": "Three high-G LAC wedges flaring dead ahead! Brotherhood Ash-Wasp Flight Alpha inbound at 820 G!"
				})

			var w2_t: float = float(rules.get("wave_2_time_s", 260.0))
			if w2_t > 0.0 and engine.sim_time >= w2_t and not _m06_wave2_sprung:
				_m06_wave2_sprung = true
				var w2_ids: Array = rules.get("wave_2_ids", [])
				var idx2: int = 0
				for uid2 in w2_ids:
					var u2 = engine.get_unit(str(uid2))
					if u2 != null and u2.is_alive():
						u2.ai_alerted = true
						u2.drive_state = CombatUnitRef.DriveState.ONLINE
						u2.visible_on_sensors = true
						var fire_delay2: float = 25.0 + float(idx2 % 4) * 10.0
						u2.strike_reload_ready_time = engine.sim_time + fire_delay2
						u2.ai_next_fire_time = engine.sim_time + fire_delay2
						idx2 += 1
				engine.log_event("GHOST_SIGNAL_ALERT", {
					"speaker": "SENSORS — TWILIGHT PINCER",
					"urgent": true,
					"text": "Multiple stealth LACs lighting up on BOTH flanks! Five Brotherhood Ash-Wasps converging on RANS Mercury!"
				})

			var w3_t: float = float(rules.get("wave_3_time_s", 510.0))
			if w3_t > 0.0 and engine.sim_time >= w3_t and not _m06_wave3_sprung:
				_m06_wave3_sprung = true
				var w3_ids: Array = rules.get("wave_3_ids", [])
				var idx3: int = 0
				for uid3 in w3_ids:
					var u3 = engine.get_unit(str(uid3))
					if u3 != null and u3.is_alive():
						u3.ai_alerted = true
						u3.drive_state = CombatUnitRef.DriveState.ONLINE
						u3.visible_on_sensors = true
						u3.unmasked = true
						var fire_delay3: float = 22.0 + float(idx3) * 10.0
						u3.strike_reload_ready_time = engine.sim_time + fire_delay3
						u3.ai_next_fire_time = engine.sim_time + fire_delay3
						idx3 += 1
				engine.log_event("GHOST_SIGNAL_ALERT", {
					"speaker": "TACTICAL — MANDATORY TARGET",
					"urgent": true,
					"text": "Brotherhood LAC Tender BNS Furnace Queen unmasked behind Ashfall's terminator with two Hunter LACs! Neutralize Furnace Queen to secure Ashfall orbit!"
				})

			var vip6 = engine.get_unit(vip_id6)
			if vip6 == null or vip6.status == CombatUnitRef.Status.DESTROYED:
				outcome = "DEFEAT"
				outcome_reason = "RANS Mercury was destroyed before delivering the Republic diplomatic delegation to Cinder I (Ashfall)."
				return

			var mand_u = engine.get_unit(mand_id)
			var mand_neutralized: bool = (mand_u != null and mand_u.is_neutralized())
			var mand_boarded: bool = (mand_u != null and mand_u.boarded)

			if vip6.is_alive() and not _m06_mercury_arrived:
				var vpos6: Vector2 = engine.get_unit_position_lm(vip_id6)
				if vpos6.distance_to(orbit_lm) <= orbit_rad:
					_m06_mercury_arrived = true
					vip6.waypoint_active = false
					engine.set_unit_acceleration(vip_id6, PackedFloat64Array([0.0, 0.0]))
					engine.log_event("CONVOY_EXTRACTED", {
						"unit_id": vip_id6,
						"display_name": vip6.display_name,
						"extracted": 1,
						"total": 1
					})
					if not mand_neutralized:
						engine.log_event("GHOST_SIGNAL_ALERT", {
							"speaker": "RANS MERCURY (PKT-04)",
							"urgent": false,
							"text": "We have reached Ashfall holding orbit! Neutralize BNS Furnace Queen so our shuttles can safely dock with the Governor's tether!"
						})

			if _m06_mercury_arrived and mand_neutralized:
				var lacs_k: int = 0
				for uid_l in engine.units:
					var ul = engine.units[uid_l]
					if ul.iff == CombatUnitRef.IFF.HOSTILE and ul.hull_class == "LAC" and ul.is_neutralized():
						lacs_k += 1
				outcome = "VICTORY"
				outcome_reason = (
					"RANS Mercury reached Ashfall orbit AND Marine boarding of BNS Furnace Queen captured Vaelor arms manifests! Cinder signs the Alliance Accord (%d/10 LACs neutralized)." % lacs_k
					if mand_boarded
					else "RANS Mercury safely delivered the Republic delegation to Ashfall orbit and BNS Furnace Queen is neutralized! Cinder signs the Alliance Accord (%d/10 LACs neutralized)." % lacs_k
				)
				return
		"RESCUE_VIP":
			var vip_id: String = str(rules.get("vip_unit_id", "usfn_herald"))
			var extract_lm: Vector2 = rules.get("extract_pos_lm", Vector2(-1.85, 2.35))
			var extract_rad: float = float(rules.get("extract_radius_lm", 0.75))
			var hail_t: float = float(rules.get("usfn_hail_s", 20.0))
			if hail_t > 0.0 and engine.sim_time >= hail_t and not _m05_usfn_hailed:
				_m05_usfn_hailed = true
				engine.log_event("GHOST_SIGNAL_ALERT", {
					"speaker": "USFN ARBITER (CA-01)",
					"voice_id": "usfn_arbiter_hail",
					"urgent": false,
					"text": "Republic vessels, this is USFN Arbiter. Maintain treaty separation — the Federation requires no Alcyone escort in New Geneva."
				})
			var ambush_t: float = float(rules.get("ambush_time_s", 70.0))
			if ambush_t > 0.0 and engine.sim_time >= ambush_t and not _m05_ambush_sprung:
				_m05_ambush_sprung = true
				# Pursuit wing just expended their opening ambush salvo destroying USFN Arbiter;
				# stagger their reload timers so TF 14.2 has a genuine Glaive intercept window.
				var ambush_reload_offsets: Dictionary = {
					"raider_dd_1": 50.0,
					"raider_dd_2": 65.0,
					"raider_dd_3": 80.0,
					"raider_bc_1": 60.0,
					"blocker_bc_1": 65.0,
					"blocker_bc_2": 80.0
				}
				for uid_r in engine.units:
					var ur = engine.units[uid_r]
					if ur.iff == CombatUnitRef.IFF.HOSTILE and ur.is_alive():
						ur.ai_alerted = true
						var off_s: float = float(ambush_reload_offsets.get(uid_r, 85.0))
						ur.strike_reload_ready_time = engine.sim_time + off_s
						ur.ai_next_fire_time = engine.sim_time + off_s
				# Dramatic Beat 2: point-blank surprise salvo destroys the lead USFN cruiser before TF 14.2 can intervene
				var doomed_id: String = str(rules.get("doomed_cruiser_id", "usfn_arbiter"))
				var doomed_u = engine.get_unit(doomed_id)
				if doomed_u != null and doomed_u.is_alive():
					doomed_u.port_sidewall_hp = 0.0
					doomed_u.starboard_sidewall_hp = 0.0
					doomed_u.hull_hp = 0.0
					doomed_u.status = CombatUnitRef.Status.DESTROYED
					engine.set_unit_acceleration(doomed_id, PackedFloat64Array([0.0, 0.0]))
					engine.log_event("UNIT_DESTROYED", {
						"unit_id": doomed_id,
						"display_name": doomed_u.display_name,
						"killer_id": "raider_bc_1",
						"weapon": "AMBUSH SALVO",
						"target_friendly": true
					})
				var vip_u = engine.get_unit(vip_id)
				if vip_u != null and vip_u.is_alive():
					vip_u.waypoint_m = PackedFloat64Array([
						extract_lm.x * CombatUnitRef.LIGHT_MINUTE_M,
						extract_lm.y * CombatUnitRef.LIGHT_MINUTE_M
					])
					vip_u.waypoint_active = true
				engine.log_event("GHOST_SIGNAL_ALERT", {
					"speaker": "MAYDAY — USFN HERALD",
					"voice_id": "usfn_herald_mayday",
					"urgent": true,
					"text": "Unflagged raiders just destroyed Arbiter! Breaking for the hyper-limit with the Veridian investigators — Republic ships, intercept them!"
				})
			var vip = engine.get_unit(vip_id)
			if vip == null or vip.status == CombatUnitRef.Status.DESTROYED:
				outcome = "DEFEAT"
				outcome_reason = "USFN Herald was destroyed before reaching the hyper-limit. No Federal witnesses survived to refute Vaelor's false-flag claims."
				return
			if vip.is_alive():
				var vpos: Vector2 = engine.get_unit_position_lm(vip_id)
				if vpos.distance_to(extract_lm) <= extract_rad:
					vip.status = CombatUnitRef.Status.HYPERED_OUT
					engine.set_unit_acceleration(vip_id, PackedFloat64Array([0.0, 0.0]))
					engine.log_event("CONVOY_EXTRACTED", {
						"unit_id": vip_id,
						"display_name": vip.display_name,
						"extracted": 1,
						"total": 1
					})
					var boarded_proof: bool = engine.intel_captured
					var raiders_k: int = 0
					for uid_k5 in engine.units:
						var uk5 = engine.units[uid_k5]
						if uk5.iff == CombatUnitRef.IFF.HOSTILE and uk5.is_neutralized():
							raiders_k += 1
					outcome = "VICTORY"
					outcome_reason = (
						"USFN Herald escaped into hyper with the Veridian investigators AND captured raider nav-cores prove Vaelor's false flag! (%d/6 raiders neutralized.)" % raiders_k
						if boarded_proof
						else "USFN Herald translated safely into hyper with the Veridian investigators! Federal witnesses confirm Republic rescue against unflagged raiders (%d/6 neutralized)." % raiders_k
					)
					return
		"ESCORT_CONVOY":
			var gate_lm: Vector2 = rules.get("extract_pos_lm", Vector2(-2.6, -11.5))
			var gate_rad_lm: float = float(rules.get("extract_radius_lm", 0.75))
			var ghost_t: float = float(rules.get("ghost_warn_s", 45.0))
			if ghost_t > 0.0 and engine.sim_time >= ghost_t and not _m04_ghost_warned:
				_m04_ghost_warned = true
				engine.log_event("GHOST_SIGNAL_ALERT", {
					"text": "Passive gravitic ghosts detected off the New Geneva transit lane — Hegemony ambush suspected!"
				})
			var pincer_a_t: float = float(rules.get("pincer_a_time_s", 140.0))
			if pincer_a_t > 0.0 and engine.sim_time >= pincer_a_t and not _m04_pincer_a_sprung:
				_m04_pincer_a_sprung = true
				for uid_a in rules.get("pincer_a_ids", []):
					var ua = engine.get_unit(str(uid_a))
					if ua != null and ua.is_alive():
						ua.ai_alerted = true
				engine.log_event("GHOST_SIGNAL_ALERT", {
					"text": "HEGEMONY AMBUSH PINCER ALPHA UNMASKED! 2 VHN Hammerfall BCs + 2 DDs powering wedges off the eastern flank!"
				})
			var pincer_b_t: float = float(rules.get("pincer_b_time_s", 320.0))
			if pincer_b_t > 0.0 and engine.sim_time >= pincer_b_t and not _m04_pincer_b_sprung:
				_m04_pincer_b_sprung = true
				for uid_b in rules.get("pincer_b_ids", []):
					var ub = engine.get_unit(str(uid_b))
					if ub != null and ub.is_alive():
						ub.ai_alerted = true
				engine.log_event("GHOST_SIGNAL_ALERT", {
					"text": "SECOND AMBUSH PINCER BETA UNMASKED! 2 more VHN Hammerfall BCs + 2 DDs closing on the Vespera corridor!"
				})
			var total_f: int = 0
			var extracted_f: int = 0
			var destroyed_f: int = 0
			var alive_f: int = 0
			for uid_f in engine.units:
				var uf = engine.units[uid_f]
				if uf.iff == CombatUnitRef.IFF.FRIENDLY and uf.hull_class == "FREIGHTER":
					total_f += 1
					if uf.is_alive():
						var fpos_m4: Vector2 = engine.get_unit_position_lm(uid_f)
						if fpos_m4.distance_to(gate_lm) <= gate_rad_lm:
							uf.status = CombatUnitRef.Status.HYPERED_OUT
							engine.set_unit_acceleration(uid_f, PackedFloat64Array([0.0, 0.0]))
							extracted_f += 1
							engine.log_event("CONVOY_EXTRACTED", {
								"unit_id": uid_f,
								"display_name": uf.display_name,
								"extracted": extracted_f,
								"total": total_f
							})
						else:
							alive_f += 1
					elif uf.status == CombatUnitRef.Status.HYPERED_OUT:
						extracted_f += 1
					else:
						destroyed_f += 1
			if total_f > 0 and alive_f == 0:
				var min_vic: int = int(rules.get("min_victory_survivors", 3))
				var raiders_killed: int = 0
				for uid_rk in engine.units:
					var urk = engine.units[uid_rk]
					if urk.iff == CombatUnitRef.IFF.HOSTILE and urk.is_neutralized():
						raiders_killed += 1
				if extracted_f >= min_vic:
					outcome = "VICTORY"
					outcome_reason = "%d/%d Caledon electronics freighters safely reached the Vespera Jump Gate! (%d/8 Hegemony raiders neutralized.)" % [
						extracted_f, total_f, raiders_killed
					]
				elif extracted_f >= 1:
					outcome = "PARTIAL_VICTORY"
					outcome_reason = "Only %d/%d freighters reached the Vespera Jump Gate — Glaive parts shipment severely depleted (%d/8 raiders neutralized)." % [
						extracted_f, total_f, raiders_killed
					]
				else:
					outcome = "DEFEAT"
					outcome_reason = "All %d Caledon electronics freighters were lost before reaching the Vespera Jump Gate." % total_f
		"DESTROY_AND_HYPER_OUT":
			var d_tgt = engine.get_unit(str(rules.get("target_unit_id", "")))
			if d_tgt != null and d_tgt.status == CombatUnitRef.Status.DESTROYED and not _hyper_ready_announced:
				_hyper_ready_announced = true
				engine.log_event("HYPER_OUT_READY", {
					"target_id": d_tgt.unit_id,
					"target_name": d_tgt.display_name
				})
			var warn_s: float = float(rules.get("reinforcement_warn_s", 0.0))
			var eta_s: float = float(rules.get("reinforcement_eta_s", 0.0))
			if warn_s > 0.0 and engine.sim_time >= warn_s and not _reinf_warn_announced:
				_reinf_warn_announced = true
				engine.log_event("REINFORCEMENTS_WARNING", {
					"eta_remaining_s": maxf(0.0, eta_s - engine.sim_time)
				})
			if eta_s > 0.0 and engine.sim_time >= eta_s and not _reinf_spawned:
				_reinf_spawned = true
				var ships_r: Dictionary = preload("res://scripts/resources/ship_data.gd").create_catalog()
				var flag_p: Vector2 = engine.get_unit_position_lm(flagship_id)
				for ri in range(2):
					var r_id: String = "vhn_main_fleet_%d" % (ri + 1)
					if not engine.units.has(r_id):
						var s_key: String = "vhn_tyrant_bb" if ri == 0 else "vhn_hammerfall_bc"
						var r_u = CombatUnitRef.from_ship_data(r_id, ships_r.get(s_key, null), {
							"display_name": "VHN Tyrant (BB) [MAIN FLEET]" if ri == 0 else "VHN Dreadspire (BC) [MAIN FLEET]",
							"faction_id": "VHN",
							"iff": CombatUnitRef.IFF.HOSTILE,
							"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER
						})
						if engine._missile_catalog.has("vhn_scythe"):
							r_u.strike_missile_data = engine._missile_catalog["vhn_scythe"]
							r_u.strike_range_lm = float(r_u.strike_missile_data.max_range_lm)
						engine.add_unit(r_u, flag_p + Vector2(6.5, -1.8 if ri == 0 else 1.8), Vector2(-0.015, 0.0))
				engine.log_event("REINFORCEMENTS_ARRIVED", {"count": 2})
		"DESTROY_TARGET":
			var tgt = engine.get_unit(str(rules.get("target_unit_id", "")))
			if tgt != null and tgt.status == CombatUnitRef.Status.DESTROYED:
				outcome = "VICTORY"
				outcome_reason = "Primary objective %s destroyed!" % tgt.display_name
		"CAPTURE_OR_NEUTRALIZE_TARGET":
			var tgt_c = engine.get_unit(str(rules.get("target_unit_id", "")))
			var need_clear: bool = bool(rules.get("require_all_hostiles_neutralized", false))
			if tgt_c != null and tgt_c.status == CombatUnitRef.Status.HYPERED_OUT:
				outcome = "FAILED"
				outcome_reason = "%s escaped via hyper translation — interdiction failed." % tgt_c.display_name
			elif tgt_c != null and tgt_c.is_neutralized() and (not need_clear or _all_hostiles_neutralized()):
				if tgt_c.status == CombatUnitRef.Status.SURRENDERED:
					outcome = "VICTORY"
					outcome_reason = "%s forced to surrender and secured with intact nav-core!%s" % [tgt_c.display_name, _escaped_suffix()]
				else:
					outcome = "PARTIAL_VICTORY"
					outcome_reason = "%s destroyed; partial wreckage intel recovered.%s" % [tgt_c.display_name, _escaped_suffix()]
		"NEUTRALIZE_ALL_HOSTILES":
			var require_orbit: bool = bool(rules.get("require_orbit", false))
			var reached_orbit: bool = false
			var orbit_pos: Vector2 = rules.get("orbit_target_lm", Vector2(10.0, 0.0))
			var orbit_bid: String = str(rules.get("orbit_body_id", ""))
			if not orbit_bid.is_empty():
				var b_info: Dictionary = get_body_world_pos_lm(orbit_bid)
				if b_info.get("found", false):
					orbit_pos = b_info["world_lm"]
			if flagship != null and (rules.has("orbit_target_lm") or not orbit_bid.is_empty()):
				var d_orb: float = engine.get_unit_position_lm(flagship_id).distance_to(orbit_pos)
				reached_orbit = (d_orb <= float(rules.get("orbit_radius_lm", 1.2)))
			var hostiles_clear: bool = _all_hostiles_neutralized()
			if require_orbit:
				if hostiles_clear and not reached_orbit and not _orbit_ready_announced:
					_orbit_ready_announced = true
					var b_name: String = str(rules.get("orbit_body_name", "target planet"))
					engine.log_event("ORBIT_OBJECTIVE_READY", {
						"body_id": orbit_bid,
						"body_name": b_name,
						"has_surrendered": has_unboarded_surrendered_hostile()
					})
				if reached_orbit and (hostiles_clear or not bool(rules.get("require_clear_before_orbit", false))):
					if engine.intel_captured:
						outcome = "VICTORY"
						outcome_reason = "Task Group reached %s orbit with captured Vaelor Hegemony nav-cores!" % str(rules.get("orbit_body_name", "target"))
					else:
						outcome = "PARTIAL_VICTORY"
						outcome_reason = "Task Group reached %s orbit — raiders neutralized, attackers remain UNIDENTIFIED." % str(rules.get("orbit_body_name", "target"))
			else:
				if hostiles_clear:
					if not engine.intel_captured and has_unboarded_surrendered_hostile() and not reached_orbit:
						return
					if engine.intel_captured:
						outcome = "VICTORY"
						outcome_reason = "Hostile raiders neutralized and Vaelor Hegemony nav-cores captured!"
					else:
						outcome = "PARTIAL_VICTORY"
						outcome_reason = "All raiders neutralized — attackers remain UNIDENTIFIED (no vessel boarded)."
				elif reached_orbit:
					outcome = "VICTORY" if engine.intel_captured else "PARTIAL_VICTORY"
					outcome_reason = (
						"Task Group reached target orbit with captured nav-cores!"
						if engine.intel_captured
						else "Task Group reached target orbit — raiders remain unidentified."
					)


func _all_hostiles_neutralized() -> bool:
	var saw_hostile: bool = false
	for uid in engine.units:
		var u = engine.units[uid]
		if u.iff == CombatUnitRef.IFF.HOSTILE:
			saw_hostile = true
			if u.is_alive():
				return false
	return saw_hostile


func are_all_hostiles_neutralized() -> bool:
	return _all_hostiles_neutralized()


func is_clear_orbit_transit_active() -> bool:
	if scenario == null or outcome != "IN_PROGRESS":
		return false
	var rules: Dictionary = scenario.victory_rules
	if not bool(rules.get("require_orbit", false)):
		return false
	if not active_intercept_course.begins_with("ORBIT_"):
		return false
	if not _all_hostiles_neutralized():
		return false
	if not engine.active_boarding_target_id.is_empty():
		return false
	for s in engine.salvos:
		if s.is_active():
			return false
	return true


func can_plot_mission_orbit(body_id: String = "") -> Dictionary:
	var bid: String = body_id
	if bid.is_empty() and scenario != null:
		bid = str(scenario.victory_rules.get("orbit_body_id", ""))
	if bid.is_empty():
		return {"ok": false, "reason": "No orbital body selected."}
	if scenario != null:
		var rules: Dictionary = scenario.victory_rules
		var is_mission_orbit: bool = (
			str(rules.get("type", "")) == "NEUTRALIZE_ALL_HOSTILES"
			and bool(rules.get("require_orbit", false))
			and bid == str(rules.get("orbit_body_id", ""))
		)
		if is_mission_orbit and not _all_hostiles_neutralized():
			return {
				"ok": false,
				"reason": "Defeat all hostile contacts before plotting orbit to %s." % str(rules.get("orbit_body_name", "target planet"))
			}
	return {"ok": true, "reason": ""}


func has_unboarded_surrendered_hostile() -> bool:
	for uid in engine.units:
		var u = engine.units[uid]
		if u.iff == CombatUnitRef.IFF.HOSTILE and u.status == CombatUnitRef.Status.SURRENDERED and not u.boarded:
			return true
	return false


func can_dispatch_marines() -> bool:
	return engine.active_boarding_target_id.is_empty() and has_unboarded_surrendered_hostile()


func get_boarding_status() -> Dictionary:
	if engine.intel_captured:
		return {"state": "COMPLETED", "progress": 1.0, "text": "Nav-cores captured — attackers unmasked as The Vaelor Hegemony."}
	if not engine.active_boarding_target_id.is_empty():
		var dur: float = maxf(1.0, engine.active_boarding_end_time - engine.active_boarding_start_time)
		var prog: float = clampf((engine.sim_time - engine.active_boarding_start_time) / dur, 0.0, 1.0)
		return {"state": "IN_PROGRESS", "progress": prog, "text": "RANS Talon-1 boarding %s (%.0f%%)..." % [engine.active_boarding_target_id, prog * 100.0]}
	if has_unboarded_surrendered_hostile():
		return {"state": "READY", "progress": 0.0, "text": "Surrendered raider holding station — ready for Marine boarding shuttle."}
	return {"state": "UNAVAILABLE", "progress": 0.0, "text": "Requires a surrendered hostile vessel to dispatch Marine boarding shuttle."}


func issue_marine_boarding(target_unit_id: String = "") -> Dictionary:
	return engine.order_marine_boarding(target_unit_id)


func get_body_world_pos_lm(body_id: String) -> Dictionary:
	if star_system_data == null or body_id.is_empty():
		return {"found": false}
	var bodies_prop = star_system_data.get("bodies")
	if bodies_prop == null:
		return {"found": false}
	for b in bodies_prop:
		if b is Dictionary and str(b.get("id", "")) == body_id:
			var world_b: Vector2 = star_system_data.get_body_world_lm(b) if star_system_data.has_method("get_body_world_lm") else b.get("position_lm", Vector2.ZERO)
			return {
				"found": true,
				"id": body_id,
				"name": str(b.get("name", body_id)),
				"world_lm": world_b,
				"notes": str(b.get("notes", ""))
			}
	return {"found": false}


func issue_orbit_body(body_id: String = "") -> Dictionary:
	var bid: String = body_id
	if bid.is_empty() and scenario != null:
		bid = str(scenario.victory_rules.get("orbit_body_id", ""))
	var b_info: Dictionary = get_body_world_pos_lm(bid)
	var target_lm: Vector2 = Vector2.ZERO
	var target_name: String = "ORBIT"
	if b_info.get("found", false):
		target_lm = b_info["world_lm"]
		target_name = str(b_info["name"])
	elif scenario != null and scenario.victory_rules.has("orbit_target_lm"):
		target_lm = scenario.victory_rules["orbit_target_lm"]
		target_name = str(scenario.victory_rules.get("orbit_body_name", "TARGET ORBIT"))
	else:
		return {"ok": false, "reason": "No orbital body selected."}
	var ok: bool = engine.order_waypoint(flagship_id, target_lm)
	if ok:
		active_intercept_course = "ORBIT_" + bid.to_upper()
		_cic_log.append({"time": engine.sim_time, "text": "[ASTROGATOR] Orbital approach plotted to %s." % target_name, "type": "NAV"})
	return {"ok": ok, "body_name": target_name, "world_lm": target_lm}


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

	if contact_id.begins_with("body:"):
		var bid: String = contact_id.substr(5)
		var b_info: Dictionary = get_body_world_pos_lm(bid)
		if not b_info.get("found", false):
			return {"valid": false, "kind": "BODY", "body_id": bid}
		var fp_b: Vector2 = engine.get_unit_position_lm(flagship_id) if not flagship_id.is_empty() and engine.units.has(flagship_id) else Vector2.ZERO
		return {
			"valid": true,
			"kind": "BODY",
			"contact_id": contact_id,
			"body_id": bid,
			"display_name": str(b_info["name"]),
			"world_lm": b_info["world_lm"],
			"distance_lm": fp_b.distance_to(b_info["world_lm"]),
			"notes": str(b_info["notes"]),
			"can_plot_orbit": true
		}

	if contact_id.begins_with("salvo:"):
		var sid: String = contact_id.substr(6)
		var salvo = engine.get_salvo(sid)
		if salvo == null or not salvo.is_active():
			return {"valid": false, "kind": "SALVO", "salvo_id": sid}
		var counts: Dictionary = salvo.get_counts()
		var dist_lm: float = engine.salvo_distance_to_unit_lm(salvo, flagship_id) if not flagship_id.is_empty() else 0.0
		var too_close_cm: bool = (not salvo.is_friendly and salvo.kind == CombatSalvoRef.Kind.STRIKE and dist_lm < CombatEngineRef.CM_MIN_RANGE_LM)
		var can_cm: bool = (
			not salvo.is_friendly
			and salvo.kind == CombatSalvoRef.Kind.STRIKE
			and not too_close_cm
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
			"too_close_for_cm": too_close_cm,
			"can_cm": can_cm
		}

	var unit = engine.get_unit(contact_id)
	if unit == null:
		return {"valid": false, "kind": "UNIT", "unit_id": contact_id}

	var flagship = engine.get_unit(flagship_id)
	var dist: float = engine.distance_lm(flagship_id, contact_id) if (flagship != null and contact_id != flagship_id) else 0.0
	var is_hostile: bool = unit.iff == CombatUnitRef.IFF.HOSTILE and unit.is_alive()
	var broadside_unmasked: bool = flagship != null and flagship.is_broadside_unmasked()
	var can_strike: bool = (
		is_hostile
		and flagship != null
		and broadside_unmasked
		and flagship.can_fire_strike(engine.sim_time)
		and dist <= flagship.strike_range_lm
	)
	var escort_id: String = _pick_best_strike_escort(contact_id)
	var scanner_id: String = _pick_best_scanner(contact_id)
	var can_scan: bool = (
		unit.is_alive()
		and (unit.iff == CombatUnitRef.IFF.CIVILIAN or unit.iff == CombatUnitRef.IFF.NEUTRAL)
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
		"drive_state": unit.get_drive_state_name(),
		"wedge_spinup_remaining": maxf(0.0, unit.wedge_ready_time - engine.sim_time) if unit.drive_state == CombatUnitRef.DriveState.SPINNING_UP else 0.0,
		"hull_pct": (unit.hull_hp / maxf(1.0, unit.max_hull_hp)) * 100.0,
		"port_sw_pct": (unit.port_sidewall_hp / maxf(1.0, unit.max_sidewall_hp)) * 100.0,
		"stbd_sw_pct": (unit.starboard_sidewall_hp / maxf(1.0, unit.max_sidewall_hp)) * 100.0,
		"distance_lm": dist,
		"broadside_unmasked": broadside_unmasked,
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
	active_intercept_course = "CUSTOM_WAYPOINT"
	return engine.order_waypoint(flagship_id, target_lm)


func issue_hyper_out() -> Dictionary:
	var flag = engine.get_unit(flagship_id)
	if flag == null or not flag.is_alive():
		return {"ok": false, "reason": "Flagship unavailable."}
	if flag.drive_state == CombatUnitRef.DriveState.OFFLINE:
		engine.power_up_drive(flagship_id)
	var f_pos: Vector2 = engine.get_unit_position_lm(flagship_id)
	var out_dir: Vector2 = Vector2.LEFT
	var target_wp_lm: Vector2 = f_pos + Vector2(-12.0, 0.0)
	if star_system_data != null:
		var star_origin: Vector2 = star_system_data.star_world_origin_lm
		var radial: Vector2 = f_pos - star_origin
		out_dir = radial.normalized() if radial.length() > 0.01 else Vector2(-1.0, 0.0)
		var hl_lm: float = float(star_system_data.hyper_limit_lm)
		# Place waypoint 8.0 lm BEYOND the circular hyper-limit so critically damped
		# waypoint guidance accelerates straight through the boundary without braking short.
		target_wp_lm = star_origin + out_dir * (maxf(radial.length(), hl_lm) + 8.0)
	var ok: bool = engine.order_waypoint(flagship_id, target_wp_lm)
	if ok:
		engine.order_aspect(flagship_id, CombatUnitRef.Aspect.AFT)
		active_intercept_course = "HYPER_OUT"
		var h_tel: Dictionary = get_hyper_out_telemetry()
		var eta_s: int = int(ceil(float(h_tel.get("eta_seconds", 0.0))))
		_cic_log.append({
			"time": engine.sim_time,
			"text": "[ASTROGATOR] HYPER-LIMIT ESCAPE BURN plotted (%.2f lm to boundary · ETA %02d:%02d)." % [
				float(h_tel.get("distance_lm", 0.0)),
				eta_s / 60,
				eta_s % 60
			],
			"type": "NAV"
		})
		return {
			"ok": true,
			"distance_lm": float(h_tel.get("distance_lm", 0.0)),
			"eta_seconds": float(h_tel.get("eta_seconds", 0.0))
		}
	return {"ok": false, "reason": "Unable to plot hyper-out waypoint."}


func get_hyper_out_telemetry() -> Dictionary:
	var flag = engine.get_unit(flagship_id)
	var is_active: bool = (active_intercept_course == "HYPER_OUT")
	if flag == null or not flag.is_alive():
		return {"active": is_active, "distance_lm": 0.0, "eta_seconds": 0.0, "boundary_rel_lm": Vector2.ZERO}
	var f_pos: Vector2 = engine.get_unit_position_lm(flagship_id)
	var st: Dictionary = engine.get_unit_state(flagship_id)
	var fv: PackedFloat64Array = st["velocity"]
	var out_dir: Vector2 = Vector2.LEFT
	var dist_lm: float = maxf(0.0, f_pos.x - (-2.5))
	if star_system_data != null:
		var star_origin: Vector2 = star_system_data.star_world_origin_lm
		var radial: Vector2 = f_pos - star_origin
		var star_dist: float = radial.length()
		out_dir = (radial / star_dist) if star_dist > 0.01 else Vector2(-1.0, 0.0)
		dist_lm = maxf(0.0, float(star_system_data.hyper_limit_lm) - star_dist)
	var dist_m: float = dist_lm * CombatUnitRef.LIGHT_MINUTE_M
	var eta_s: float = 0.0
	if dist_m > 1.0:
		var v_out: float = fv[0] * out_dir.x + fv[1] * out_dir.y
		var a_eff: float = maxf(1000.0, flag.max_acceleration_mps2)
		if v_out >= 0.0:
			eta_s = (-v_out + sqrt(v_out * v_out + 2.0 * a_eff * dist_m)) / a_eff
		else:
			var t_brake: float = -v_out / a_eff
			var d_extra: float = (v_out * v_out) / (2.0 * a_eff)
			eta_s = t_brake + sqrt(2.0 * (dist_m + d_extra) / a_eff)
		if flag.drive_state == CombatUnitRef.DriveState.SPINNING_UP:
			eta_s += maxf(0.0, flag.wedge_ready_time - engine.sim_time)
	return {
		"active": is_active,
		"distance_lm": dist_lm,
		"eta_seconds": eta_s,
		"boundary_rel_lm": out_dir * dist_lm
	}


func issue_intercept(target_unit_id: String, mode: String) -> bool:
	if flagship_id.is_empty():
		return false
	var ok: bool = engine.order_intercept(flagship_id, target_unit_id, mode)
	if ok:
		active_intercept_course = mode
	return ok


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


func issue_toggle_grav_drive() -> Dictionary:
	var flag = engine.get_unit(flagship_id)
	if flag == null or not flag.is_alive():
		return {"ok": false, "reason": "Flagship unavailable."}
	if flag.drive_state == CombatUnitRef.DriveState.OFFLINE:
		var count_up: int = 0
		for uid in engine.units:
			var u = engine.units[uid]
			if u.iff == CombatUnitRef.IFF.FRIENDLY and u.is_alive() and u.drive_state == CombatUnitRef.DriveState.OFFLINE:
				if engine.power_up_drive(uid):
					count_up += 1
		_collect_new_events()
		return {"ok": count_up > 0, "action": "POWER_UP", "spinup_s": flag.wedge_spinup_seconds}
	else:
		var count_dn: int = 0
		for uid in engine.units:
			var u = engine.units[uid]
			if u.iff == CombatUnitRef.IFF.FRIENDLY and u.is_alive():
				u.sensor_mode = CombatUnitRef.SensorMode.PASSIVE
				if engine.power_down_drive(uid):
					count_dn += 1
		_collect_new_events()
		return {"ok": count_dn > 0, "action": "GO_DARK"}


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
		var flag_state: Dictionary = engine.get_unit_state(flagship_id)
		var fp: PackedFloat64Array = flag_state["position"]
		var fv: PackedFloat64Array = flag_state["velocity"]
		var fa: PackedFloat64Array = flag_state["acceleration"]
		var flag_pos_lm: Vector2 = Vector2(fp[0] / CombatUnitRef.LIGHT_MINUTE_M, fp[1] / CombatUnitRef.LIGHT_MINUTE_M)
		var vel_c: Vector2 = Vector2(fv[0] / CombatUnitRef.LIGHT_SPEED_MPS, fv[1] / CombatUnitRef.LIGHT_SPEED_MPS)
		var acc_vec: Vector2 = Vector2(fa[0], fa[1])
		var wp_rel_lm: Vector2 = Vector2.ZERO
		var wp_eta_s: float = 0.0
		if flagship.waypoint_active:
			var dx_m: float = flagship.waypoint_m[0] - fp[0]
			var dy_m: float = flagship.waypoint_m[1] - fp[1]
			var dist_m: float = sqrt(dx_m * dx_m + dy_m * dy_m)
			wp_rel_lm = Vector2(dx_m / CombatUnitRef.LIGHT_MINUTE_M, dy_m / CombatUnitRef.LIGHT_MINUTE_M)
			if dist_m > 1.0:
				var ux: float = dx_m / dist_m
				var uy: float = dy_m / dist_m
				var v_close: float = maxf(0.0, fv[0] * ux + fv[1] * uy)
				var a_eff: float = maxf(1000.0, flagship.max_acceleration_mps2 * 0.75)
				wp_eta_s = (-v_close + sqrt(v_close * v_close + 2.0 * a_eff * dist_m)) / a_eff
		pic["flagship"] = {
			"unit_id": flagship.unit_id,
			"display_name": flagship.display_name,
			"hull_pct": (flagship.hull_hp / maxf(1.0, flagship.max_hull_hp)) * 100.0,
			"port_sw_pct": (flagship.port_sidewall_hp / maxf(1.0, flagship.max_sidewall_hp)) * 100.0,
			"stbd_sw_pct": (flagship.starboard_sidewall_hp / maxf(1.0, flagship.max_sidewall_hp)) * 100.0,
			"presented_aspect": flagship.presented_aspect,
			"pd_pct": flagship.get_effective_pd_probability() * 100.0,
			"strike_salvos_remaining": flagship.strike_salvos_remaining,
			"cm_salvos_remaining": flagship.cm_salvos_remaining,
			"strike_range_lm": flagship.strike_range_lm,
			"velocity_c": vel_c,
			"speed_c": vel_c.length(),
			"accel_vec": acc_vec,
			"accel_mps2": acc_vec.length(),
			"waypoint_active": flagship.waypoint_active,
			"waypoint_rel_lm": wp_rel_lm,
			"waypoint_eta_s": wp_eta_s
		}

	if star_system_data != null:
		pic["star_system"] = _build_star_system_dict(flagship_id)
	else:
		pic["star_system"] = {}

	pic["intercept_course"] = active_intercept_course
	pic["intercept_options"] = _build_intercept_options()
	var hyper_tel: Dictionary = get_hyper_out_telemetry()
	pic["hyper_out_active"] = bool(hyper_tel["active"])
	pic["hyper_eta_seconds"] = float(hyper_tel["eta_seconds"])
	pic["hyper_distance_lm"] = float(hyper_tel["distance_lm"])
	pic["hyper_boundary_rel_lm"] = hyper_tel["boundary_rel_lm"]
	pic["convoy_status"] = get_convoy_status()
	pic["vip_status"] = get_vip_status()

	return pic


func get_vip_status() -> Dictionary:
	if scenario == null:
		return {"active": false}
	var rtype: String = str(scenario.victory_rules.get("type", ""))
	if rtype != "RESCUE_VIP" and rtype != "ESCORT_AND_ELIMINATE":
		return {"active": false}
	var vip_id: String = str(scenario.victory_rules.get("vip_unit_id", "usfn_herald"))
	var extract_lm: Vector2 = scenario.victory_rules.get("extract_pos_lm", Vector2(-1.85, 2.35))
	var flag_pos: Vector2 = engine.get_unit_position_lm(flagship_id) if not flagship_id.is_empty() else Vector2.ZERO
	var vip = engine.get_unit(vip_id)
	var dist_lm: float = 0.0
	var hp_pct: float = 0.0
	var alive: bool = false
	var extracted: bool = false
	if vip != null:
		extracted = (vip.status == CombatUnitRef.Status.HYPERED_OUT) or (rtype == "ESCORT_AND_ELIMINATE" and _m06_mercury_arrived)
		alive = vip.is_alive()
		hp_pct = (vip.hull_hp / maxf(1.0, vip.max_hull_hp)) * 100.0
		if alive:
			dist_lm = engine.get_unit_position_lm(vip_id).distance_to(extract_lm)
	var out: Dictionary = {
		"active": true,
		"ambush_triggered": _m05_ambush_sprung if rtype == "RESCUE_VIP" else true,
		"vip_id": vip_id,
		"display_name": vip.display_name if vip != null else "VIP Picket",
		"alive": alive,
		"extracted": extracted,
		"hull_pct": hp_pct,
		"dist_to_hyper_lm": dist_lm,
		"extract_rel_lm": extract_lm - flag_pos,
		"extract_label": str(scenario.victory_rules.get("extract_label", "VIP OBJECTIVE"))
	}
	if rtype == "ESCORT_AND_ELIMINATE":
		var mand_id: String = str(scenario.victory_rules.get("mandatory_target_id", "furnace_queen"))
		var mand_u = engine.get_unit(mand_id)
		var lacs_k: int = 0
		var lacs_tot: int = 0
		for uid_l in engine.units:
			var ul = engine.units[uid_l]
			if ul.iff == CombatUnitRef.IFF.HOSTILE and ul.hull_class == "LAC":
				lacs_tot += 1
				if ul.is_neutralized():
					lacs_k += 1
		out["mandatory_target_id"] = mand_id
		out["mandatory_target_neutralized"] = (mand_u != null and mand_u.is_neutralized())
		out["mandatory_target_boarded"] = (mand_u != null and mand_u.boarded)
		out["lacs_neutralized"] = lacs_k
		out["lacs_total"] = lacs_tot
	return out


func get_convoy_status() -> Dictionary:
	if scenario == null or str(scenario.victory_rules.get("type", "")) != "ESCORT_CONVOY":
		return {"active": false}
	var total: int = 0
	var extracted: int = 0
	var destroyed: int = 0
	var alive: int = 0
	var min_dist_lm: float = INF
	var gate_lm: Vector2 = scenario.victory_rules.get("extract_pos_lm", Vector2(-2.6, -11.5))
	var flag_pos: Vector2 = engine.get_unit_position_lm(flagship_id) if not flagship_id.is_empty() else Vector2.ZERO
	for uid in engine.units:
		var u = engine.units[uid]
		if u.iff == CombatUnitRef.IFF.FRIENDLY and u.hull_class == "FREIGHTER":
			total += 1
			if u.status == CombatUnitRef.Status.HYPERED_OUT:
				extracted += 1
			elif u.is_alive():
				alive += 1
				var d: float = engine.get_unit_position_lm(uid).distance_to(gate_lm)
				if d < min_dist_lm:
					min_dist_lm = d
			else:
				destroyed += 1
	return {
		"active": true,
		"total": total,
		"extracted": extracted,
		"alive": alive,
		"destroyed": destroyed,
		"gate_world_lm": gate_lm,
		"gate_rel_lm": gate_lm - flag_pos,
		"gate_label": str(scenario.victory_rules.get("extract_label", "VESPERA JUMP GATE")),
		"lead_dist_lm": min_dist_lm if min_dist_lm < INF else 0.0
	}


func _build_intercept_options() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if flagship_id.is_empty() or not engine.units.has(flagship_id):
		return out
	var target_id: String = selected_contact_id
	var flag = engine.get_unit(flagship_id)
	if flag == null:
		return out

	# Clickable planetary orbital approach route directly on the Holotank!
	if target_id.begins_with("body:"):
		var bid: String = target_id.substr(5)
		var b_info: Dictionary = get_body_world_pos_lm(bid)
		if not b_info.get("found", false):
			return out
		var flag_pos_b: Vector2 = engine.get_unit_position_lm(flagship_id)
		var rel_b: Vector2 = b_info["world_lm"] - flag_pos_b
		var dist_b: float = rel_b.length()
		if dist_b < 0.2:
			return out
		var dir_b: Vector2 = rel_b / dist_b
		var perp_b: Vector2 = Vector2(-dir_b.y, dir_b.x)
		var fv_b: PackedFloat64Array = engine.get_unit_state(flagship_id)["velocity"]
		var v_close_b: float = maxf(0.0, fv_b[0] * dir_b.x + fv_b[1] * dir_b.y)
		var a_eff_b: float = maxf(1000.0, flag.max_acceleration_mps2 * 0.8)
		var orb_ctrl: Vector2 = rel_b * 0.5 + perp_b * minf(0.65, dist_b * 0.08)
		var orb_pts: Array[Vector2] = _sample_curve_lm(orb_ctrl, rel_b, 12)
		var orb_dist_m: float = dist_b * CombatUnitRef.LIGHT_MINUTE_M
		var orb_eta: float = (-v_close_b + sqrt(v_close_b * v_close_b + 2.0 * a_eff_b * orb_dist_m)) / a_eff_b
		var short_b: String = str(b_info["name"]).split("(")[0].strip_edges().to_upper()
		out.append({
			"id": "ORBIT_CALEDON",
			"course": 5,
			"title": "PLOT ORBIT: %s" % short_b,
			"short_label": "ORBIT: %s" % short_b,
			"tradeoff": "Click to fly directly into %s parking orbit." % short_b,
			"eta_seconds": orb_eta,
			"selected": active_intercept_course == ("ORBIT_" + bid.to_upper()),
			"waypoints_lm": orb_pts
		})
		return out

	if target_id.is_empty() or target_id.begins_with("salvo:") or not engine.units.has(target_id) or target_id == flagship_id:
		return out
	var tgt = engine.get_unit(target_id)
	if tgt == null or not tgt.is_alive():
		return out

	var flag_pos: Vector2 = engine.get_unit_position_lm(flagship_id)
	var tgt_pos: Vector2 = engine.get_unit_position_lm(target_id)
	var rel: Vector2 = tgt_pos - flag_pos
	var dist_lm: float = rel.length()
	if dist_lm < 0.15:
		return out

	var dir_lm: Vector2 = rel / dist_lm
	var perp_lm: Vector2 = Vector2(-dir_lm.y, dir_lm.x)
	var fv: PackedFloat64Array = engine.get_unit_state(flagship_id)["velocity"]
	var v_close: float = maxf(0.0, fv[0] * dir_lm.x + fv[1] * dir_lm.y)
	var a_eff: float = maxf(1000.0, flag.max_acceleration_mps2 * 0.8)

	# Helper to sample a smooth quadratic curve in relative lm
	var opt1_end: Vector2 = rel - dir_lm * 1.3 + perp_lm * 1.55
	var opt1_ctrl: Vector2 = rel * 0.45 + perp_lm * 1.8
	var opt1_pts: Array[Vector2] = _sample_curve_lm(opt1_ctrl, opt1_end, 12)
	var opt1_dist_m: float = opt1_end.length() * CombatUnitRef.LIGHT_MINUTE_M * 1.15
	var opt1_eta: float = (-v_close + sqrt(v_close * v_close + 2.0 * a_eff * opt1_dist_m)) / a_eff

	var opt2_end: Vector2 = rel - dir_lm * 0.45
	var opt2_pts: Array[Vector2] = _sample_curve_lm(opt2_end * 0.5, opt2_end, 8)
	var opt2_dist_m: float = opt2_end.length() * CombatUnitRef.LIGHT_MINUTE_M
	var opt2_eta: float = (-v_close + sqrt(v_close * v_close + 2.0 * a_eff * opt2_dist_m)) / a_eff

	var opt3_end: Vector2 = -dir_lm * 1.6 + perp_lm * 2.1
	var opt3_ctrl: Vector2 = perp_lm * 2.0
	var opt3_pts: Array[Vector2] = _sample_curve_lm(opt3_ctrl, opt3_end, 12)
	var opt3_dist_m: float = opt3_end.length() * CombatUnitRef.LIGHT_MINUTE_M * 1.12
	var opt3_eta: float = sqrt(2.0 * opt3_dist_m / a_eff)

	var is_active_target: bool = (flag.intercept_target_id == target_id)
	out.append({
		"id": "BROADSIDE_CLOSURE",
		"course": 2,
		"title": "OPT 1: OBLIQUE BROADSIDE INTERCEPT",
		"short_label": "OPT 1: OBLIQUE",
		"tradeoff": "Keeps Sidewall angled & broadsides unmasked during closure.",
		"eta_seconds": opt1_eta,
		"selected": is_active_target and active_intercept_course == "BROADSIDE_CLOSURE",
		"waypoints_lm": opt1_pts
	})
	out.append({
		"id": "FLANK_INTERCEPT",
		"course": 1,
		"title": "OPT 2: HIGH-G DIRECT INTERCEPT",
		"short_label": "OPT 2: DIRECT",
		"tradeoff": "Fastest closure into scan & energy range; exposes FORE throat.",
		"eta_seconds": opt2_eta,
		"selected": is_active_target and active_intercept_course == "FLANK_INTERCEPT",
		"waypoints_lm": opt2_pts
	})
	out.append({
		"id": "HOLD_COURSE",
		"course": 3,
		"title": "OPT 3: DEFENSIVE STAND-OFF",
		"short_label": "OPT 3: STAND-OFF",
		"tradeoff": "Holds lateral range to maximize CM & PD window.",
		"eta_seconds": opt3_eta,
		"selected": is_active_target and active_intercept_course == "HOLD_COURSE",
		"waypoints_lm": opt3_pts
	})
	return out


func _sample_curve_lm(ctrl_lm: Vector2, end_lm: Vector2, steps: int) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var omt: float = 1.0 - t
		pts.append(2.0 * omt * t * ctrl_lm + t * t * end_lm)
	return pts


func _build_star_system_dict(observer_id: String) -> Dictionary:
	var obs_lm: Vector2 = engine.get_unit_position_lm(observer_id) if not observer_id.is_empty() and engine.units.has(observer_id) else Vector2.ZERO
	var star_origin: Vector2 = star_system_data.star_world_origin_lm if star_system_data.get("star_world_origin_lm") != null else Vector2.ZERO
	var star_rel_lm: Vector2 = star_origin - obs_lm
	var bodies_out: Array[Dictionary] = []
	var bodies_prop = star_system_data.get("bodies")
	if bodies_prop != null:
		for b in bodies_prop:
			if b is Dictionary:
				var entry: Dictionary = b.duplicate(true)
				var world_b: Vector2 = star_system_data.get_body_world_lm(b) if star_system_data.has_method("get_body_world_lm") else b.get("position_lm", Vector2.ZERO)
				entry["position_lm"] = world_b - obs_lm
				bodies_out.append(entry)
	return {
		"system_name": str(star_system_data.system_name),
		"faction_tag": str(star_system_data.faction_tag),
		"star_name": str(star_system_data.star_name),
		"spectral_class": str(star_system_data.spectral_class),
		"star_mass_solar": float(star_system_data.star_mass_solar),
		"star_color": star_system_data.star_color,
		"star_position_lm": star_rel_lm,
		"hyper_limit_lm": float(star_system_data.hyper_limit_lm),
		"hyper_limit_au": float(star_system_data.hyper_limit_au),
		"flagship_star_dist_lm": (obs_lm - star_origin).length(),
		"bodies": bodies_out,
		"hyper_junctions": star_system_data.hyper_junctions
	}


func _pick_best_strike_escort(target_unit_id: String) -> String:
	var best_id: String = ""
	var best_dist: float = INF
	for uid in engine.units:
		if uid == flagship_id:
			continue
		var u = engine.units[uid]
		if u.iff == CombatUnitRef.IFF.FRIENDLY and str(u.faction_id) == "RANS" and u.can_fire_strike(engine.sim_time):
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
		if u.iff == CombatUnitRef.IFF.FRIENDLY and str(u.faction_id) == "RANS" and u.can_fire_cm(engine.sim_time):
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
		if u.iff == CombatUnitRef.IFF.FRIENDLY and u.is_alive() and u.has_transponder_scanner:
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
			if not is_friendly:
				# Hostile launch 3D cue is deferred until light-speed report_time so 3D and Holotank stay in sync!
				return {}
			return {
				"cue": "FRIENDLY_STRIKE_LAUNCH",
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
		"BOARDING_LAUNCHED":
			return {
				"cue": "MARINE_BOARDING",
				"target_id": str(data.get("target_id", ""))
			}
		"UNIT_DESTROYED":
			var d_unit = engine.get_unit(str(data.get("unit_id", "")))
			return {
				"cue": "UNIT_DESTROYED",
				"unit_id": str(data.get("unit_id", "")),
				"target_friendly": d_unit != null and d_unit.iff == CombatUnitRef.IFF.FRIENDLY
			}
	return {}


func _event_to_cic_line(ev: Dictionary) -> String:
	var etype: String = str(ev.get("type", ""))
	var d: Dictionary = ev.get("data", {})
	match etype:
		"STRIKE_LAUNCHED":
			return "[TACTICAL] Salvo %s launched (%d msl): %s -> %s" % [d.get("salvo_id", ""), int(d.get("count", 0)), d.get("launcher_id", ""), d.get("target_id", "")]
		"CM_LAUNCHED":
			if bool(d.get("is_friendly", true)):
				return "[DEFENSE] Counter-missile salvo %s (%d CM) engaging %s" % [d.get("salvo_id", ""), int(d.get("count", 0)), d.get("target_salvo_id", "")]
			var cm_src: String = str(d.get("launcher_name", d.get("launcher_id", "Hostile")))
			return "[TACTICAL] Hostile counter-fire: %s launched %d counter-missiles against %s!" % [cm_src, int(d.get("count", 0)), d.get("target_salvo_id", "")]
		"MISSILE_INTERCEPTED":
			return "[DEFENSE] Counter-missile intercept confirmed on %s" % d.get("target_salvo_id", "")
		"CM_SALVO_RESOLVED":
			var n_int: int = int(d.get("intercepted", 0))
			var n_surv: int = int(d.get("surviving_targets", 0))
			if bool(d.get("is_friendly", false)):
				return "[DEFENSE] Counter-missile intercept complete: %d downed, %d surviving inbound!" % [n_int, n_surv]
			return "[TACTICAL] Enemy counter-fire downed %d — %d warheads still tracking!" % [n_int, n_surv]
		"BOARDING_LAUNCHED":
			return "[FLAG COMMS] RANS Talon-1 Marine boarding shuttle launched toward %s!" % d.get("display_name", d.get("target_id", ""))
		"BOARDING_COMPLETE":
			return "[INTEL] BOARDING COMPLETE: %s unmasked as %s — nav-cores secured!" % [d.get("true_name", ""), d.get("faction_id", "")]
		"ORBIT_OBJECTIVE_READY":
			return "[ASTROGATOR] Space clear — click %s on the Holotank or Plot Orbit in Astrogator to complete mission!" % d.get("body_name", "target planet")
		"HYPER_OUT_READY":
			return "[ASTROGATOR] %s DESTROYED! Plot HYPER OUT in Astrogator to extract before Veridian main fleet intercepts!" % d.get("target_name", "Primary target")
		"CONVOY_EXTRACTED":
			if scenario != null and str(scenario.victory_rules.get("type", "")) == "ESCORT_AND_ELIMINATE":
				return "[ASTROGATOR] %s reached Cinder I (Ashfall) holding orbit!" % str(d.get("display_name", "RANS Mercury"))
			return "[ASTROGATOR] %s translated safely through the Vespera Jump Gate! (%d/%d extracted)" % [
				d.get("display_name", "Freighter"), int(d.get("extracted", 0)), int(d.get("total", 6))
			]
		"GHOST_SIGNAL_ALERT":
			return "[SENSORS] %s" % str(d.get("text", "Ghost gravitic transient detected!"))
		"REINFORCEMENTS_WARNING":
			var rw_s: int = int(float(d.get("eta_remaining_s", 300.0)))
			return "[SENSORS] OVERWHELMING VHN MAIN FLEET INBOUND FROM VERIDIAN II — INTERCEPT IN %02d:%02d! EXTRACT NOW!" % [rw_s / 60, rw_s % 60]
		"REINFORCEMENTS_ARRIVED":
			return "[SENSORS] VHN MAIN FLEET VANGUARD (BATTLESHIP + BATTLECRUISER) HAS ENTERED WEAPON RANGE — HYPER OUT IMMEDIATELY!"
		"MISSILE_PD_KILLED":
			return "[PD] Point-defense kill protecting %s" % d.get("target_id", "")
		"MISSILE_IMPACTED":
			return "[IMPACT] Warhead impact on %s (SW -%.0f, Hull -%.0f)" % [d.get("target_id", ""), float(d.get("sidewall_absorbed", 0.0)), float(d.get("hull_damage", 0.0))]
		"MISSILE_TUBES_DAMAGED":
			return "[ENGINEERING] %s: %d missile tube(s) knocked out of order (%d/%d online)!" % [d.get("display_name", d.get("unit_id", "")), int(d.get("tubes_lost", 1)), int(d.get("active_tubes", 0)), int(d.get("max_tubes", 0))]
		"MISSILE_TUBE_REPAIRED":
			return "[ENGINEERING] %s: missile tube restored (%d/%d online)!" % [d.get("display_name", d.get("unit_id", "")), int(d.get("active_tubes", 0)), int(d.get("max_tubes", 0))]
		"STRIKE_SALVO_RESOLVED":
			var imp_n: int = int(d.get("impacted", 0))
			var pd_n: int = int(d.get("pd_killed", 0))
			var t_nm: String = str(d.get("target_name", d.get("target_id", "")))
			if bool(d.get("is_friendly", false)):
				return "[BDA] %s: %d hit(s) (SW -%.0f, Hull -%.0f, %d PD)" % [t_nm, imp_n, float(d.get("total_sw_dmg", 0.0)), float(d.get("total_hull_dmg", 0.0)), pd_n]
			return "[DAMAGE] %s took %d hit(s) (SW -%.0f, Hull -%.0f, %d PD kills)" % [t_nm, imp_n, float(d.get("total_sw_dmg", 0.0)), float(d.get("total_hull_dmg", 0.0)), pd_n]
		"TRANSPONDER_UNMASKED":
			return "[EW] SPOOFED TRANSPONDER UNMASKED: %s is %s (%s)!" % [d.get("target_id", ""), d.get("true_name", ""), d.get("faction_id", "")]
		"UNIT_SURRENDERED":
			return "[COMMS] %s has struck colors and surrendered!" % d.get("unit_id", "")
		"UNIT_DESTROYED":
			return "[TACTICAL] %s DESTROYED!" % d.get("unit_id", "")
		"CONTACT_DETECTED":
			return "[SENSORS] NEW CONTACT DETECTED: %s!" % d.get("display_name", d.get("unit_id", ""))
		"WEDGE_DETECTED":
			return "[SENSORS] GRAVITIC WEDGE SPIKE: %s bringing drive online!" % d.get("display_name", d.get("unit_id", ""))
		"WEDGE_ONLINE":
			return "[SENSORS] %s gravity wedge & sidewalls ONLINE!" % d.get("display_name", d.get("unit_id", ""))
		"CONTACT_LOST":
			return "[SENSORS] Contact %s shut down wedge and dropped off gravitic sensors." % d.get("display_name", d.get("unit_id", ""))
		"MAGAZINES_DRY":
			return "[TACTICAL] ALL STRIKE MAGAZINES DRY — close to energy range (<= 0.85 lm) or hold until the raiders withdraw."
		"HYPER_SPOOLING":
			var hs: int = int(float(d.get("eta_seconds", 0.0)))
			return "[EW] %s spooling hyper generator — translation in %02d:%02d!" % [d.get("display_name", d.get("unit_id", "")), hs / 60, hs % 60]
		"UNIT_DISENGAGING":
			if str(d.get("reason", "")) == "MAGAZINE_DRY":
				return "[TACTICAL] %s magazines exhausted — breaking off to hyper out!" % d.get("display_name", d.get("unit_id", ""))
			return "[TACTICAL] %s disengaging — attempting to hyper out!" % d.get("display_name", d.get("unit_id", ""))
		"UNIT_HYPERED_OUT":
			return "[SENSORS] %s translated into hyper and escaped." % d.get("display_name", d.get("unit_id", ""))
		"INTERCEPT_TARGET_LOST":
			return "[HELM] Intercept target %s no longer valid — holding position." % d.get("target_id", "")
		"ROE_VIOLATION":
			return "[FLAG] ROE VIOLATION logged: fired on %s!" % d.get("target_id", "")
	return ""
