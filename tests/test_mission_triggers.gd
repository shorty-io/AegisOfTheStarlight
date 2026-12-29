extends SceneTree

# Data-driven mission trigger/action system tests (MissionScriptRunner + VictoryEvaluators).

const MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const MissionScriptRunnerRef = preload("res://scripts/combat/mission_script_runner.gd")

var _passed: int = 0
var _failed: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		printerr("  [FAIL] " + msg)


func _make_scenario(triggers: Array, victory_rules: Dictionary = {"type": "DESTROY_TARGET", "target_unit_id": "h1"}):
	var s = MissionScenarioRef.new()
	s.mission_id = "TEST_TRIGGERS"
	s.mission_title = "TRIGGER TEST"
	s.flagship_id = "alpha"
	s.star_system_data = null
	s.unit_specs = [
		{
			"unit_id": "alpha",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(0.0, 0.0),
			"config": {
				"display_name": "RANS Alpha",
				"is_flagship": true,
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED
			}
		},
		{
			"unit_id": "courier",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(1.0, 0.0),
			"config": {
				"display_name": "RANS Courier",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT
			}
		}
	]
	for i in range(3):
		s.unit_specs.append({
			"unit_id": "h%d" % (i + 1),
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(9.0, float(i) - 1.0),
			"config": {
				"display_name": "Hostile %d" % (i + 1),
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false
			}
		})
	s.triggers = triggers
	s.victory_rules = victory_rules
	return s


func _last_event(ctrl, etype: String) -> Dictionary:
	for i in range(ctrl.engine.event_log.size() - 1, -1, -1):
		if str(ctrl.engine.event_log[i].get("type", "")) == etype:
			return ctrl.engine.event_log[i]
	return {}


func _count_events(ctrl, etype: String) -> int:
	var n: int = 0
	for ev in ctrl.engine.event_log:
		if str(ev.get("type", "")) == etype:
			n += 1
	return n


func _count_cic(ctrl, text: String) -> int:
	var n: int = 0
	for e in ctrl._cic_log:
		if str(e.get("text", "")) == text:
			n += 1
	return n


func _initialize() -> void:
	print("MISSION_TRIGGER_TESTS")
	_test_validation()
	_test_legacy_shape()
	_test_time_flags_and_log_event()
	_test_once_and_flag_gating()
	_test_unit_conditions_and_when_guard()
	_test_reveal_and_alert_units()
	_test_spawn_unit()
	_test_event_match()
	_test_set_outcome_and_destroy_unit()
	_test_ported_missions()
	print("MISSION_TRIGGER_TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_validation() -> void:
	for scen in [
		MissionScenarioRef.create_mission_01(),
		MissionScenarioRef.create_mission_02a(),
		MissionScenarioRef.create_mission_02b(),
		MissionScenarioRef.create_mission_03(),
		MissionScenarioRef.create_mission_04(),
		MissionScenarioRef.create_mission_05(),
		MissionScenarioRef.create_mission_06()
	]:
		var w: Array[String] = MissionScriptRunnerRef.validate_scenario(scen)
		_check(w.is_empty(), "%s scenario triggers validate cleanly (%d warnings)" % [scen.mission_id, w.size()])

	print("  (expected validation warnings follow)")
	var bad = _make_scenario([
		{"id": "typo_cond", "tme_gte": 5.0, "actions": [{"type": "set_flag", "flag": "x"}]},
		{"id": "typo_action", "time_gte": 5.0, "actions": [{"type": "spwan_unit"}]},
		{"id": "typo_param", "time_gte": 5.0, "actions": [{"type": "set_flag", "flg": "x"}]},
		{"id": "typo_unit", "unit_status": {"unit_id": "ghost_ship", "status": "DESTROYED"}, "actions": [{"type": "reveal_units", "units": ["h1", "h9"]}]}
	])
	var warns: Array[String] = MissionScriptRunnerRef.validate_scenario(bad)
	var joined: String = "\n".join(warns)
	_check(joined.contains("unknown key 'tme_gte'"), "Validation flags unknown trigger condition key")
	_check(joined.contains("unknown action type 'spwan_unit'"), "Validation flags unknown action type")
	_check(joined.contains("unknown param 'flg'"), "Validation flags unknown action param")
	_check(joined.contains("unknown unit id 'ghost_ship'") and joined.contains("unknown unit id 'h9'"), "Validation flags unknown unit ids in conditions and actions")


func _test_legacy_shape() -> void:
	var scen = _make_scenario([
		{
			"id": "legacy_alert",
			"on_event": "ACTIVE_SENSORS_ON",
			"action": "ALERT_FACTION",
			"faction_id": "VHN",
			"reason": "Legacy trigger fired!"
		}
	])
	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 7)
	ctrl.step(0.1)
	_check(not ctrl.has_trigger_fired("legacy_alert"), "Legacy on_event trigger does not fire without its event")
	ctrl.engine.log_event("ACTIVE_SENSORS_ON", {"unit_id": "alpha"})
	ctrl.step(0.1)
	_check(ctrl.has_trigger_fired("legacy_alert"), "Legacy {on_event, action: ALERT_FACTION} shape fires on matching event")
	_check(_count_cic(ctrl, "[MISSION] Legacy trigger fired!") == 1, "Legacy ALERT_FACTION writes '[MISSION] reason' CIC line")
	ctrl.engine.log_event("ACTIVE_SENSORS_ON", {"unit_id": "alpha"})
	ctrl.step(0.1)
	_check(_count_cic(ctrl, "[MISSION] Legacy trigger fired!") == 1, "Legacy trigger fires only once")


func _test_time_flags_and_log_event() -> void:
	var scen = _make_scenario([
		{
			"id": "hail",
			"time_gte": 10.0,
			"actions": [
				{"type": "set_flag", "flag": "hailed"},
				{"type": "log_event", "event": "GHOST_SIGNAL_ALERT", "data": {"speaker": "TEST", "text": "Hello", "eta": {"$time_until": 25.0}, "who": {"$unit_name": "h2"}}},
				{"type": "cic_log", "text": "[TEST] hail logged"}
			]
		}
	])
	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 8)
	var runner = ctrl.get_script_runner()
	ctrl.engine.sim_time = 9.5
	runner.process_tick(ctrl)
	_check(not ctrl.has_mission_flag("hailed"), "time_gte does not fire before threshold")
	ctrl.engine.sim_time = 10.0
	runner.process_tick(ctrl)
	_check(ctrl.has_mission_flag("hailed"), "time_gte fires at threshold and set_flag sets mission flag")
	var ev: Dictionary = _last_event(ctrl, "GHOST_SIGNAL_ALERT")
	_check(not ev.is_empty() and str(ev["data"].get("text", "")) == "Hello", "log_event logs typed event with data")
	_check(absf(float(ev.get("data", {}).get("eta", -1.0)) - 15.0) < 0.001, "log_event resolves {$time_until} relative to sim_time")
	_check(str(ev.get("data", {}).get("who", "")) == "Hostile 2", "log_event resolves {$unit_name}")
	_check(_count_cic(ctrl, "[TEST] hail logged") == 1, "cic_log action appends CIC text")
	_check(ctrl.get_mission_flags().has("hailed"), "get_mission_flags exposes flags")


func _test_once_and_flag_gating() -> void:
	var scen = _make_scenario([
		{"id": "repeat", "once": false, "flag_set": "go", "actions": [{"type": "cic_log", "text": "tick"}]},
		{"id": "gated", "requires_flags": ["go"], "forbids_flags": ["stop"], "actions": [{"type": "cic_log", "text": "gated"}]},
		{"id": "single", "actions": [{"type": "cic_log", "text": "single"}]}
	])
	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 9)
	var runner = ctrl.get_script_runner()
	runner.process_tick(ctrl)
	_check(_count_cic(ctrl, "tick") == 0 and _count_cic(ctrl, "gated") == 0, "flag_set / requires_flags block until flag set")
	_check(_count_cic(ctrl, "single") == 1, "Unconditional trigger fires on first tick")
	ctrl.set_mission_flag("go")
	ctrl.set_mission_flag("stop")
	runner.process_tick(ctrl)
	runner.process_tick(ctrl)
	_check(_count_cic(ctrl, "tick") == 2, "once=false trigger re-fires every tick while conditions hold")
	_check(_count_cic(ctrl, "gated") == 0, "forbids_flags blocks trigger")
	ctrl.set_mission_flag("stop", false)
	runner.process_tick(ctrl)
	runner.process_tick(ctrl)
	_check(_count_cic(ctrl, "gated") == 1, "Gated trigger fires once after forbidden flag cleared")
	_check(_count_cic(ctrl, "single") == 1, "once=true (default) trigger never re-fires")


func _test_unit_conditions_and_when_guard() -> void:
	var scen = _make_scenario([
		{"id": "h1_dead", "unit_status": {"unit_id": "h1", "status": "DESTROYED"}, "actions": [{"type": "set_flag", "flag": "h1_dead"}]},
		{"id": "pair_dead", "units_neutralized": ["h2", "h3"], "actions": [{"type": "set_flag", "flag": "pair_dead"}]},
		{
			"id": "courier_arrives",
			"distance_lte": {"a": "courier", "b": Vector2(3.0, 0.0), "lm": 0.5},
			"actions": [
				{"type": "set_flag", "flag": "arrived"},
				{"type": "stop_unit", "unit": "courier", "clear_waypoint": true},
				{"type": "cic_log", "text": "guard_true", "when": {"not": {"units_neutralized": ["h1"]}}},
				{"type": "cic_log", "text": "guard_false", "when": {"units_neutralized": ["h1"]}}
			]
		},
		{"id": "close_strict", "distance_lt": {"a": "$flagship", "b": "courier", "lm": 1.0}, "actions": [{"type": "set_flag", "flag": "strict_hit"}]}
	])
	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 10)
	var runner = ctrl.get_script_runner()
	runner.process_tick(ctrl)
	_check(not ctrl.has_mission_flag("strict_hit"), "distance_lt is strict (exactly 1.0 lm apart does not fire)")
	var h1 = ctrl.engine.get_unit("h1")
	h1.status = CombatUnitRef.Status.SURRENDERED
	runner.process_tick(ctrl)
	_check(not ctrl.has_mission_flag("h1_dead"), "unit_status DESTROYED does not match SURRENDERED")
	h1.status = CombatUnitRef.Status.DESTROYED
	ctrl.engine.get_unit("h2").status = CombatUnitRef.Status.DESTROYED
	runner.process_tick(ctrl)
	_check(ctrl.has_mission_flag("h1_dead"), "unit_status condition fires on matching status")
	_check(not ctrl.has_mission_flag("pair_dead"), "units_neutralized requires ALL listed units")
	ctrl.engine.get_unit("h3").status = CombatUnitRef.Status.HYPERED_OUT
	runner.process_tick(ctrl)
	_check(ctrl.has_mission_flag("pair_dead"), "units_neutralized fires once every unit neutralized")
	h1.status = CombatUnitRef.Status.ACTIVE
	ctrl.engine.sim._entities["courier"]["position"] = PackedFloat64Array([3.0 * CombatUnitRef.LIGHT_MINUTE_M, 0.0])
	ctrl.engine.get_unit("courier").waypoint_active = true
	runner.process_tick(ctrl)
	_check(ctrl.has_mission_flag("arrived"), "distance_lte unit->point condition fires inside radius")
	_check(not ctrl.engine.get_unit("courier").waypoint_active, "stop_unit clears waypoint")
	_check(_count_cic(ctrl, "guard_true") == 1 and _count_cic(ctrl, "guard_false") == 0, "Per-action 'when' guard (with 'not') gates individual actions")


func _test_reveal_and_alert_units() -> void:
	var scen = _make_scenario([
		{"id": "wave", "time_gte": 5.0, "actions": [{"type": "reveal_units", "units": ["h1", "h2", "h3"], "unmask": true, "fire_delay": {"base": 20.0, "step": 10.0, "modulo": 2}}]},
	])
	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 11)
	var runner = ctrl.get_script_runner()
	ctrl.engine.get_unit("h2").status = CombatUnitRef.Status.DESTROYED
	ctrl.engine.sim_time = 100.0
	runner.process_tick(ctrl)
	var h1 = ctrl.engine.get_unit("h1")
	var h3 = ctrl.engine.get_unit("h3")
	_check(h1.ai_alerted and h1.visible_on_sensors and h1.drive_state == CombatUnitRef.DriveState.ONLINE and h1.unmasked, "reveal_units alerts, drives ONLINE, reveals and unmasks")
	_check(absf(h1.strike_reload_ready_time - 120.0) < 0.001 and absf(h1.ai_next_fire_time - 120.0) < 0.001, "reveal_units first unit fire delay = now + base")
	_check(absf(h3.strike_reload_ready_time - 130.0) < 0.001, "reveal_units staggers fire delay by step, skipping dead units in index")
	_check(not ctrl.engine.get_unit("h2").ai_alerted, "reveal_units skips dead units")

	var scen2 = _make_scenario([
		{"id": "alert", "actions": [{"type": "alert_units", "all_hostiles": true, "fire_delay_by_unit": {"h2": 50.0}, "fire_delay_default": 85.0}]},
		{"id": "mod", "actions": []}
	])
	var ctrl2 = CombatBridgeControllerRef.from_scenario(scen2, 12)
	ctrl2.engine.sim_time = 10.0
	ctrl2.get_script_runner().process_tick(ctrl2)
	var a1 = ctrl2.engine.get_unit("h1")
	var a2 = ctrl2.engine.get_unit("h2")
	_check(a1.ai_alerted and not a1.visible_on_sensors and a1.drive_state == CombatUnitRef.DriveState.OFFLINE, "alert_units only alerts by default (no reveal / drive change)")
	_check(absf(a2.ai_next_fire_time - 60.0) < 0.001 and absf(a1.ai_next_fire_time - 95.0) < 0.001, "alert_units per-unit fire delays with default fallback")
	_check(not ctrl2.engine.get_unit("alpha").ai_alerted, "all_hostiles selector ignores friendlies")


func _test_spawn_unit() -> void:
	var scen = _make_scenario([
		{
			"id": "reinf",
			"time_gte": 30.0,
			"actions": [
				{
					"type": "spawn_unit",
					"unit_id": "reinf_1",
					"ship_key": "vhn_hammerfall_bc",
					"strike_missile_id": "vhn_scythe",
					"anchor": "$flagship",
					"offset_lm": Vector2(6.5, 1.8),
					"vel_c": Vector2(-0.015, 0.0),
					"config": {"display_name": "Reinforcement BC", "faction_id": "VHN", "iff": CombatUnitRef.IFF.HOSTILE, "ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER}
				},
				{"type": "log_event", "event": "REINFORCEMENTS_ARRIVED", "data": {"count": 1}}
			]
		}
	])
	_check(MissionScriptRunnerRef.validate_scenario(scen).is_empty(), "spawn_unit ids are known to validation")
	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 13)
	ctrl.engine.sim_time = 30.0
	var flag_pos: Vector2 = ctrl.engine.get_unit_position_lm("alpha")
	ctrl.get_script_runner().process_tick(ctrl)
	var r = ctrl.engine.get_unit("reinf_1")
	_check(r != null and r.display_name == "Reinforcement BC" and r.iff == CombatUnitRef.IFF.HOSTILE, "spawn_unit adds configured unit to engine")
	_check(r != null and ctrl.engine.get_unit_position_lm("reinf_1").distance_to(flag_pos + Vector2(6.5, 1.8)) < 0.001, "spawn_unit positions relative to $flagship anchor")
	_check(r != null and r.strike_missile_data != null and str(r.strike_missile_data.missile_id) == "vhn_scythe", "spawn_unit applies strike_missile_id")
	_check(_count_events(ctrl, "REINFORCEMENTS_ARRIVED") == 1, "spawn trigger logs arrival event once")


func _test_event_match() -> void:
	var scen = _make_scenario([
		{"id": "h2_killed", "on_event": "UNIT_DESTROYED", "event_match": {"unit_id": "h2"}, "actions": [{"type": "set_flag", "flag": "h2_kill_seen"}]}
	])
	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 14)
	ctrl.engine.log_event("UNIT_DESTROYED", {"unit_id": "h3"})
	ctrl.step(0.1)
	_check(not ctrl.has_mission_flag("h2_kill_seen"), "event_match rejects non-matching event data")
	ctrl.engine.log_event("UNIT_DESTROYED", {"unit_id": "h2"})
	ctrl.step(0.1)
	_check(ctrl.has_mission_flag("h2_kill_seen"), "on_event + event_match fires on matching event data")


func _test_set_outcome_and_destroy_unit() -> void:
	var scen = _make_scenario([
		{"id": "kill_h1", "time_gte": 1.0, "actions": [{"type": "destroy_unit", "unit": "h3", "killer_id": "alpha", "weapon": "SCRIPT"}]},
		{"id": "scripted_win", "units_neutralized": ["h3"], "requires_flags": ["allow_win"], "actions": [{"type": "set_outcome", "outcome": "VICTORY", "reason": "Scripted win."}]}
	], {"type": "DESTROY_TARGET", "target_unit_id": "h1"})
	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 15)
	ctrl.engine.sim_time = 2.0
	ctrl.get_script_runner().process_tick(ctrl)
	var h3 = ctrl.engine.get_unit("h3")
	var ev: Dictionary = _last_event(ctrl, "UNIT_DESTROYED")
	_check(h3.status == CombatUnitRef.Status.DESTROYED and h3.hull_hp == 0.0, "destroy_unit destroys unit")
	_check(str(ev.get("data", {}).get("killer_id", "")) == "alpha" and str(ev.get("data", {}).get("weapon", "")) == "SCRIPT", "destroy_unit logs UNIT_DESTROYED with killer/weapon")
	_check(ctrl.outcome == "IN_PROGRESS", "set_outcome gated by requires_flags")
	ctrl.set_mission_flag("allow_win")
	ctrl.step(0.1)
	_check(ctrl.outcome == "VICTORY" and ctrl.outcome_reason == "Scripted win.", "set_outcome action ends mission with reason")
	ctrl.get_script_runner().execute_action(ctrl, {"type": "set_outcome", "outcome": "DEFEAT", "reason": "late"})
	_check(ctrl.outcome == "VICTORY", "set_outcome never overrides a decided outcome")

	# Victory evaluator still works through dispatch table
	var ctrl2 = CombatBridgeControllerRef.from_scenario(_make_scenario([]), 16)
	ctrl2.engine.get_unit("h1").status = CombatUnitRef.Status.DESTROYED
	ctrl2.step(0.1)
	_check(ctrl2.outcome == "VICTORY" and ctrl2.outcome_reason == "Primary objective Hostile 1 destroyed!", "DESTROY_TARGET evaluator via dispatch table")


func _test_ported_missions() -> void:
	# M04 pincer flags
	var c4 = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_04(6), 42)
	c4.engine.sim_time = 95.0
	c4.get_script_runner().process_tick(c4)
	_check(c4.has_mission_flag("m04_ghost_warned") and c4.has_mission_flag("m04_pincer_a_sprung") and not c4.has_mission_flag("m04_pincer_b_sprung"), "M04 ghost warning + pincer alpha fire by T+95s, beta pending")
	_check(c4.engine.get_unit("ambush_bc_2").ai_alerted and not c4.engine.get_unit("ambush_bc_3").ai_alerted, "M04 pincer alpha alerts only its own units")
	# M05 ambush flag drives VIP status
	var c5 = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_05(6), 55)
	_check(not bool(c5.get_vip_status().get("ambush_triggered", true)), "M05 VIP status ambush_triggered false before ambush")
	c5.engine.sim_time = 71.0
	c5.get_script_runner().process_tick(c5)
	_check(c5.has_mission_flag("m05_ambush_sprung") and bool(c5.get_vip_status().get("ambush_triggered", false)), "M05 ambush flag set and reflected by get_vip_status")
	var rbc = c5.engine.get_unit("raider_bc_1")
	_check(absf(rbc.ai_next_fire_time - 131.0) < 0.001, "M05 ambush staggered raider reload offsets preserved (raider_bc_1 = +60s)")
	_check(c5.engine.get_unit("usfn_arbiter").status == CombatUnitRef.Status.DESTROYED, "M05 ambush destroys USFN Arbiter")
	# M03 reinforcements
	var c3 = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_03(), 33)
	c3.engine.sim_time = 1200.0
	c3.get_script_runner().process_tick(c3)
	var warn: Dictionary = _last_event(c3, "REINFORCEMENTS_WARNING")
	_check(absf(float(warn.get("data", {}).get("eta_remaining_s", -1.0)) - 300.0) < 0.001, "M03 reinforcement warning at T+20:00 with 300s ETA")
	c3.engine.sim_time = 1500.0
	c3.get_script_runner().process_tick(c3)
	var bb = c3.engine.get_unit("vhn_main_fleet_1")
	var bc = c3.engine.get_unit("vhn_main_fleet_2")
	_check(bb != null and bc != null and bb.display_name == "VHN Tyrant (BB) [MAIN FLEET]" and bc.display_name == "VHN Dreadspire (BC) [MAIN FLEET]", "M03 main fleet reinforcements spawn at T+25:00")
	_check(_count_events(c3, "REINFORCEMENTS_ARRIVED") == 1, "M03 REINFORCEMENTS_ARRIVED logged once")
	# M06 compat shim
	var c6 = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_06(4), 66)
	c6._m06_mercury_arrived = true
	_check(c6.has_mission_flag("m06_mercury_arrived") and bool(c6.get_vip_status().get("extracted", false)), "Deprecated _m06_mercury_arrived shim maps to mission flag")
