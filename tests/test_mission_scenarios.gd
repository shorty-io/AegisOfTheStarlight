extends SceneTree

const MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_test_mission_01()
	_test_mission_02a()
	_test_mission_02b()
	print("PHASE_C_SCENARIO_TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		printerr("  [FAIL] " + msg)


func _test_mission_01() -> void:
	print("--- Mission 01: Diplomatic Immunity (Declarative) ---")
	var scen = MissionScenarioRef.create_mission_01()
	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 1001)
	var pic: Dictionary = ctrl.get_bridge_tactical_picture()

	_check(ctrl.engine.units.size() == 7, "M01 spawned all 7 ships declaratively (3 RANS + 4 VHN)")
	_check(pic["star_system"]["system_name"] == "Caledon", "M01 loaded Caledon astronomical atlas")

	var s_res: Dictionary = ctrl.issue_strike("raider_dd_1")
	var e_res: Dictionary = ctrl.issue_strike("raider_dd_2", "escort")
	_check(s_res["ok"] and e_res["ok"], "M01 flagship & escort simultaneously engaged two distinct destroyers")

	ctrl.step(120.0, 1.0)
	_check(ctrl.outcome == "IN_PROGRESS", "M01 stays in progress during opening exchange")


func _test_mission_02a() -> void:
	print("--- Mission 02A: Operation Starfall (Declarative) ---")
	var scen = MissionScenarioRef.create_mission_02a()
	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 2002)
	var anvil = ctrl.engine.get_unit("anvil_station")
	var hammerfall = ctrl.engine.get_unit("hammerfall")

	_check(ctrl.engine.units.size() == 8, "M02A spawned all 8 units (4 RANS + Anvil + Hammerfall + 2 Picket DDs)")
	_check(not anvil.can_hyper, "Anvil Station has can_hyper = false")
	_check(hammerfall.ai_behavior == CombatUnitRef.AIBehavior.COLD_DOCKED and hammerfall.port_sidewall_hp == 0.0, "VHN Hammerfall starts cold-docked with sidewalls offline")

	# Turning on active sensors triggers declarative VHN alert -> Hammerfall cold-start!
	ctrl.issue_sensor_mode(CombatUnitRef.SensorMode.ACTIVE)
	ctrl.step(5.0, 1.0)
	_check(hammerfall.ai_alerted and hammerfall.cold_start_ready_time > 0.0, "Active radar trigger initiated VHN Hammerfall reactor cold-start")

	# Destroying Anvil Station triggers declarative VICTORY
	anvil.hull_hp = 0.0
	anvil.status = CombatUnitRef.Status.DESTROYED
	ctrl.step(1.0, 1.0)
	_check(ctrl.outcome == "VICTORY", "Destroying Anvil Station triggered declarative M02A VICTORY")


func _test_mission_02b() -> void:
	print("--- Mission 02B: Ghost Trail (Declarative) ---")
	var scen = MissionScenarioRef.create_mission_02b()
	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 3003)
	var shadow_fang = ctrl.engine.get_unit("shadow_fang")
	var ambush_dd_1 = ctrl.engine.get_unit("ambush_dd_1")
	var qship = ctrl.engine.get_unit("qship")

	_check(ctrl.engine.units.size() == 10, "M02B spawned all 10 units (4 RANS + 2 Convoys + Q-Ship + 3 hidden VHN ambushers)")
	_check(not shadow_fang.visible_on_sensors and not ambush_dd_1.visible_on_sensors, "Shadow Fang ambush wing starts hidden behind moon")
	_check(qship.iff == CombatUnitRef.IFF.CIVILIAN, "Q-Ship starts disguised as CIVILIAN Convoy Gamma")

	# ROE blocks shooting Q-Ship before scanning
	var blocked: Dictionary = ctrl.issue_strike("qship")
	_check(not blocked["ok"], "ROE blocked premature strike on disguised Q-Ship")

	# Spectre scans Q-Ship -> unmasks Q-Ship -> declarative trigger reveals Shadow Fang ambush wing!
	var scan: Dictionary = ctrl.issue_transponder_scan("qship")
	_check(scan["ok"] and scan["unmasked"], "Spectre transponder scan unmasked Q-Ship")
	ctrl.step(2.0, 1.0)
	_check(shadow_fang.visible_on_sensors and ambush_dd_1.visible_on_sensors, "Declarative ON_UNMASKED trigger revealed VHN Shadow Fang & ambush destroyers!")

	# Escort strike cleanly targets ambush_dd_1 (even while Q-Ship is active!)
	var dd_strike: Dictionary = ctrl.issue_strike("ambush_dd_1", "escort")
	_check(dd_strike["ok"] and dd_strike["salvo"].target_unit_id == "ambush_dd_1", "Escort strike targeted ambush_dd_1 directly")

	# Surrendering Q-Ship + neutralizing ambush wing triggers declarative Full-Intel VICTORY
	qship.status = CombatUnitRef.Status.SURRENDERED
	shadow_fang.status = CombatUnitRef.Status.DESTROYED
	ambush_dd_1.status = CombatUnitRef.Status.DESTROYED
	ctrl.engine.get_unit("ambush_dd_2").status = CombatUnitRef.Status.DESTROYED
	ctrl.step(1.0, 1.0)
	_check(ctrl.outcome == "VICTORY", "Surrendered Q-Ship + cleared ambush triggered declarative M02B Full-Intel VICTORY")
