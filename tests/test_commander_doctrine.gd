extends SceneTree

const MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CombatSalvoRef = preload("res://scripts/combat/combat_salvo.gd")

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)


func _initialize() -> void:
	_test_roll_ship_and_power_posture()
	_test_cold_coast_and_tot_barrage()
	_test_escort_stances()
	_test_throat_shot_bypasses_sidewall()

	if _failures.is_empty():
		print("PASS: Commander Doctrine (Roll Ship, Power Posture, Cold Coast, ToT Barrage, Escort Stances, Throat Shots) all verified!")
		quit(0)
	else:
		printerr("FAILED %d checks:\n%s" % [_failures.size(), "\n".join(_failures)])
		quit(1)


func _test_roll_ship_and_power_posture() -> void:
	var ctrl = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_01(), 20269901)
	var eng = ctrl.engine
	var flag = eng.get_unit(ctrl.flagship_id)
	flag.presented_aspect = CombatUnitRef.Aspect.PORT
	flag.port_sidewall_hp = 20.0
	flag.starboard_sidewall_hp = 100.0

	# Roll Ship 180 -> STARBOARD
	var roll_res: Dictionary = ctrl.issue_roll_ship()
	_assert(roll_res.get("ok", false), "Roll Ship should succeed")
	_assert(flag.is_rolling(), "Flagship should be rolling")
	_assert(not flag.can_fire_strike(eng.sim_time), "Broadside should be locked while rolling")

	# Advance 5s (past halfway) -> sidewall swapped
	eng.step(5.0, 1.0)
	_assert(flag.presented_aspect == CombatUnitRef.Aspect.STARBOARD, "Fresh STARBOARD sidewall should be presented past halfway")

	# Advance another 4s -> roll complete, broadsides unmasked
	eng.step(4.0, 1.0)
	_assert(not flag.is_rolling(), "Roll should finish after 8s")
	_assert(flag.can_fire_strike(eng.sim_time), "Broadsides should unlock after roll completes")

	# Power Posture: BRACE_PD boosts PD and builds heat until overheat
	var base_pd: float = flag.get_effective_pd_probability()
	var brace_res: Dictionary = ctrl.issue_power_posture(CombatUnitRef.PowerPosture.BRACE_PD)
	_assert(brace_res.get("ok", false), "Setting BRACE_PD should succeed")
	_assert(flag.get_effective_pd_probability() > base_pd + 0.15, "BRACE_PD should boost PD probability")

	# Run 20s -> heat hits 100 and auto-drops to BALANCED
	eng.step(20.0, 1.0)
	_assert(flag.reactor_overheated, "Reactor should overheat after sustained BRACE_PD")
	_assert(flag.power_posture == CombatUnitRef.PowerPosture.BALANCED, "Overheat should auto-drop to BALANCED")

	# FLANK_BURN rejected while overheated
	var blocked_res: Dictionary = ctrl.issue_power_posture(CombatUnitRef.PowerPosture.FLANK_BURN)
	_assert(not blocked_res.get("ok", false), "FLANK_BURN should be blocked while overheated")

	# Cool down 12s -> below 55% -> overheat clears
	eng.step(12.0, 1.0)
	_assert(not flag.reactor_overheated, "Reactor should clear overheat after cooling below 55%")
	var base_acc: float = flag.max_acceleration_mps2
	var flank_res: Dictionary = ctrl.issue_power_posture(CombatUnitRef.PowerPosture.FLANK_BURN)
	_assert(flank_res.get("ok", false), "FLANK_BURN should succeed after cooling")
	_assert(flag.get_effective_max_acceleration() > base_acc * 1.3, "FLANK_BURN should boost max acceleration by 35%")


func _test_cold_coast_and_tot_barrage() -> void:
	var ctrl = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_06(8), 20269902)
	var eng = ctrl.engine
	var flag = eng.get_unit(ctrl.flagship_id)
	flag.presented_aspect = CombatUnitRef.Aspect.PORT

	# Find an alive hostile target in range
	var tgt_id: String = ""
	for uid in eng.units:
		var u = eng.units[uid]
		if u.iff == CombatUnitRef.IFF.HOSTILE and u.is_alive() and eng.distance_lm(flag.unit_id, uid) <= flag.strike_range_lm:
			tgt_id = uid
			break
	_assert(not tgt_id.is_empty(), "Should find hostile target in range for Cold Coast & ToT test")

	# Fire Cold Coast strike
	ctrl.set_flight_profile(CombatSalvoRef.FlightProfile.COLD_COAST)
	var cc_res: Dictionary = ctrl.issue_strike(tgt_id)
	_assert(cc_res.get("ok", false), "Cold Coast strike should succeed")
	var salvo = cc_res["salvo"]
	_assert(salvo.flight_profile == CombatSalvoRef.FlightProfile.COLD_COAST, "Salvo profile should be COLD_COAST")
	_assert(not salvo.revealed_terminal, "Cold Coast salvo should start unrevealed")

	# Reset reloads & test Fleet ToT Barrage
	flag.strike_reload_ready_time = -1.0
	var tot_res: Dictionary = ctrl.issue_tot_barrage(tgt_id)
	_assert(tot_res.get("ok", false), "Fleet ToT Barrage should succeed")
	_assert(int(tot_res.get("launched_now", 0)) + int(tot_res.get("queued", 0)) >= 1, "ToT Barrage should launch or queue salvos")


func _test_escort_stances() -> void:
	var ctrl = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_01(), 20269903)
	var eng = ctrl.engine
	var escorts: Array[Dictionary] = ctrl.get_friendly_escorts()
	_assert(escorts.size() >= 1, "Mission 01 should expose friendly escorts for tasking")
	var esc_id: String = str(escorts[0]["unit_id"])
	var esc_u = eng.get_unit(esc_id)

	var p_res: Dictionary = ctrl.issue_escort_stance(esc_id, CombatUnitRef.EscortStance.FORWARD_PICKET)
	_assert(p_res.get("ok", false), "Setting FORWARD_PICKET should succeed")
	_assert(esc_u.sensor_mode == CombatUnitRef.SensorMode.ACTIVE, "FORWARD_PICKET should enable active radar")

	var f_res: Dictionary = ctrl.issue_escort_stance(esc_id, CombatUnitRef.EscortStance.FLANK_HAMMER)
	_assert(f_res.get("ok", false), "Setting FLANK_HAMMER should succeed")
	_assert(esc_u.escort_stance == CombatUnitRef.EscortStance.FLANK_HAMMER, "Escort stance should be FLANK_HAMMER")

	var s_res: Dictionary = ctrl.issue_escort_stance(esc_id, CombatUnitRef.EscortStance.AEGIS_SCREEN)
	_assert(s_res.get("ok", false), "Setting AEGIS_SCREEN should succeed")
	_assert(esc_u.sensor_mode == CombatUnitRef.SensorMode.PASSIVE, "AEGIS_SCREEN should return to passive sensors")


func _test_throat_shot_bypasses_sidewall() -> void:
	var ctrl = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_01(), 20269904)
	var eng = ctrl.engine
	var flag = eng.get_unit(ctrl.flagship_id)
	flag.presented_aspect = CombatUnitRef.Aspect.PORT
	flag.port_sidewall_hp = 100.0
	var hull_before: float = flag.hull_hp

	# Direct throat_hit call bypasses 100 HP sidewall completely!
	var res: Dictionary = flag.apply_damage(30.0, eng.rng, 0.2, true)
	_assert(float(res["sidewall_absorbed"]) == 0.0, "Throat shot must bypass sidewalls (0 SW absorbed)")
	_assert(float(res["hull_damage"]) > 35.0, "Throat shot must apply 1.45x amplified hull damage")
	_assert(flag.hull_hp < hull_before - 35.0, "Flagship hull HP must decrease directly from throat hit")
