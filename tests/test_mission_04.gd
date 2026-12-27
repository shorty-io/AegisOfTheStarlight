extends SceneTree

const CampaignStateRef = preload("res://scripts/campaign_state.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)


func _initialize() -> void:
	_test_oob_and_ambush_triggers()
	_test_tiered_convoy_outcomes()
	_test_campaign_progression_and_persistence()

	if _failures.is_empty():
		print("PASS: Mission 04 (Operation Lifeline) OOB, Scythe ambush pincers, convoy extraction, tiered outcomes, and CampaignState verified.")
		quit(0)
	else:
		print("FAILED %d Mission 04 checks." % _failures.size())
		quit(1)


func _test_oob_and_ambush_triggers() -> void:
	var ctrl = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_04(6), 42)
	_assert(ctrl.mission_id == "M04", "Expected mission_id M04")
	_assert(ctrl.engine.units.size() == 20, "Expected 20 units (6 TF14.2 + 6 freighters + 8 raiders), got %d" % ctrl.engine.units.size())

	var freighters: int = 0
	var scythe_bcs: int = 0
	var hidden_raiders: int = 0
	for uid in ctrl.engine.units:
		var u = ctrl.engine.units[uid]
		if u.iff == CombatUnitRef.IFF.FRIENDLY and u.hull_class == "FREIGHTER":
			freighters += 1
		elif u.iff == CombatUnitRef.IFF.HOSTILE:
			if not u.visible_on_sensors:
				hidden_raiders += 1
			if u.hull_class == "BC" and u.strike_missile_data != null and str(u.strike_missile_data.missile_id) == "vhn_scythe":
				scythe_bcs += 1

	_assert(freighters == 6, "Expected 6 friendly freighters, got %d" % freighters)
	_assert(scythe_bcs == 4, "Expected 4 Scythe-armed VHN BCs, got %d" % scythe_bcs)
	_assert(hidden_raiders == 8, "Expected all 8 VHN raiders to start hidden, got %d" % hidden_raiders)

	# At t=60s (1 minute), all 8 ambushers should STILL be hidden to build tension
	for _i in range(60):
		ctrl.step(1.0)
	var still_hidden: int = 0
	for uid_h in ctrl.engine.units:
		var uh = ctrl.engine.units[uid_h]
		if uh.iff == CombatUnitRef.IFF.HOSTILE and not uh.visible_on_sensors:
			still_hidden += 1
	_assert(still_hidden == 8, "All 8 ambushers should remain hidden at t=60s, got %d hidden" % still_hidden)

	# Advance past Pincer Alpha trigger (90s) + wedge spin-up
	for _i in range(75):
		ctrl.step(1.0)
	var bc1 = ctrl.engine.get_unit("ambush_bc_1")
	_assert(bc1 != null and bc1.ai_alerted, "Pincer Alpha BC-1 should be alerted after 90s")
	_assert(ctrl.get_convoy_status().get("active", false), "Convoy status should be active in M04")


func _test_tiered_convoy_outcomes() -> void:
	# 1. Partial Victory: 2 freighters reach gate, 4 destroyed
	var ctrl_p = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_04(6), 43)
	var gate_lm: Vector2 = ctrl_p.scenario.victory_rules["extract_pos_lm"]
	for i in range(1, 5):
		ctrl_p.engine.get_unit("freighter_%d" % i).status = CombatUnitRef.Status.DESTROYED
	for i in range(5, 7):
		var u = ctrl_p.engine.get_unit("freighter_%d" % i)
		ctrl_p.engine.sim._entities[u.unit_id]["position"] = PackedFloat64Array([
			gate_lm.x * CombatUnitRef.LIGHT_MINUTE_M,
			gate_lm.y * CombatUnitRef.LIGHT_MINUTE_M
		])
	ctrl_p.step(1.0)
	_assert(ctrl_p.outcome == "PARTIAL_VICTORY", "2/6 freighters saved should be PARTIAL_VICTORY, got " + ctrl_p.outcome)

	# 2. Victory: 3 freighters reach gate, 3 destroyed
	var ctrl_v = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_04(6), 44)
	for i in range(1, 4):
		ctrl_v.engine.get_unit("freighter_%d" % i).status = CombatUnitRef.Status.DESTROYED
	for i in range(4, 7):
		var u2 = ctrl_v.engine.get_unit("freighter_%d" % i)
		ctrl_v.engine.sim._entities[u2.unit_id]["position"] = PackedFloat64Array([
			gate_lm.x * CombatUnitRef.LIGHT_MINUTE_M,
			gate_lm.y * CombatUnitRef.LIGHT_MINUTE_M
		])
	ctrl_v.step(1.0)
	_assert(ctrl_v.outcome == "VICTORY", "3/6 freighters saved should be VICTORY, got " + ctrl_v.outcome)

	# 3. Defeat: 0 freighters saved
	var ctrl_d = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_04(6), 45)
	for i in range(1, 7):
		ctrl_d.engine.get_unit("freighter_%d" % i).status = CombatUnitRef.Status.DESTROYED
	ctrl_d.step(1.0)
	_assert(ctrl_d.outcome == "DEFEAT", "0/6 freighters saved should be DEFEAT, got " + ctrl_d.outcome)


func _test_campaign_progression_and_persistence() -> void:
	var camp = CampaignStateRef.new()
	camp.save_enabled = false
	camp.record_mission_03_result("VICTORY", true, 6, 400.0)
	_assert(camp.is_mission_unlocked("mission_04"), "Completing M03 should unlock mission_04")
	_assert(camp.active_mission_id == "mission_04", "Active mission should advance to mission_04")
	var mdef: Dictionary = camp.get_mission_definition("mission_04")
	_assert(str(mdef.get("system_id", "")) == "caledon", "Mission 04 should start on Caledon in Sector Map")

	camp.record_mission_04_result("VICTORY", 5, 6, 620.0)
	_assert(camp.m04_freighters_saved == 5, "m04_freighters_saved should be 5")
	_assert(int(camp.faction_modifiers.get("RANS", {}).get("industry", 0)) == 2, "5/6 freighters should grant +2 RANS industry")

	var camp2 = CampaignStateRef.new()
	camp2.save_enabled = false
	camp2.from_dict(camp.to_dict())
	_assert(camp2.m04_freighters_saved == 5, "m04_freighters_saved should persist across save/load")
