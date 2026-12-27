extends SceneTree

const CampaignStateRef = preload("res://scripts/campaign_state.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")
const ShipMeshBuilderRef = preload("res://scripts/ship_mesh_builder.gd")

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)


func _initialize() -> void:
	_test_oob_and_ambush_triggers()
	_test_rescue_vip_outcomes()
	_test_campaign_progression_and_persistence()
	_test_usfn_ship_mesh_builders()

	if _failures.is_empty():
		print("PASS: Mission 05 (Sovereign Witness) OOB, false-flag ambush, RESCUE_VIP outcomes, CampaignState, and USFN 3D builders verified.")
		quit(0)
	else:
		print("FAILED %d Mission 05 checks." % _failures.size())
		quit(1)


func _test_oob_and_ambush_triggers() -> void:
	var ctrl = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_05(6), 55)
	_assert(ctrl.mission_id == "M05", "Expected mission_id M05")
	_assert(ctrl.engine.units.size() == 15, "Expected 15 units (6 TF14.2 + 3 USFN + 6 raiders), got %d" % ctrl.engine.units.size())

	var usfn_count: int = 0
	var hidden_raiders: int = 0
	var unflagged_raiders: int = 0
	for uid in ctrl.engine.units:
		var u = ctrl.engine.units[uid]
		if str(u.faction_id) == "USFN":
			usfn_count += 1
		elif u.iff == CombatUnitRef.IFF.HOSTILE:
			if not u.visible_on_sensors:
				hidden_raiders += 1
			if str(u.faction_id) == "UNIDENTIFIED" and str(u.true_faction_id) == "VHN":
				unflagged_raiders += 1

	_assert(usfn_count == 3, "Expected 3 USFN units (Arbiter, Valour, Herald), got %d" % usfn_count)
	_assert(hidden_raiders == 6, "Expected all 6 false-flag raiders to start hidden, got %d" % hidden_raiders)
	_assert(unflagged_raiders == 6, "Expected all 6 raiders to be UNIDENTIFIED (true_faction_id=VHN), got %d" % unflagged_raiders)

	var herald = ctrl.engine.get_unit("usfn_herald")
	_assert(herald != null and herald.strike_tubes == 0 and herald.cm_tubes == 0, "USFN Herald fast picket must be unarmed (0 strike tubes, 0 CM tubes)")

	# At t=50s (before ambush_time_s=70s), all 6 raiders should still be hidden and Arbiter intact
	for _i in range(50):
		ctrl.step(1.0)
	var still_hidden: int = 0
	for uid_h in ctrl.engine.units:
		var uh = ctrl.engine.units[uid_h]
		if uh.iff == CombatUnitRef.IFF.HOSTILE and not uh.visible_on_sensors:
			still_hidden += 1
	_assert(still_hidden == 6, "All 6 raiders should remain hidden at t=50s, got %d hidden" % still_hidden)
	var arbiter = ctrl.engine.get_unit("usfn_arbiter")
	_assert(arbiter != null and arbiter.is_alive(), "USFN Arbiter should still be alive before ambush at t=50s")

	# Advance past ambush trigger (T+70s) to t=75s
	for _i in range(25):
		ctrl.step(1.0)
	_assert(arbiter.status == CombatUnitRef.Status.DESTROYED, "USFN Arbiter should be DESTROYED in the T+70s opening ambush")
	var raider_bc = ctrl.engine.get_unit("raider_bc_1")
	_assert(raider_bc != null and raider_bc.ai_alerted and raider_bc.visible_on_sensors, "Raider BC-1 should unmask and alert at T+70s")
	var extract_lm: Vector2 = ctrl.scenario.victory_rules["extract_pos_lm"]
	var herald_wp_lm: Vector2 = Vector2(herald.waypoint_m[0], herald.waypoint_m[1]) / CombatUnitRef.LIGHT_MINUTE_M
	_assert(herald.waypoint_active and herald_wp_lm.distance_to(extract_lm) < 0.01, "USFN Herald should switch waypoint to hyper-limit escape after ambush")
	var vip_st: Dictionary = ctrl.get_vip_status()
	_assert(bool(vip_st.get("active", false)) and bool(vip_st.get("alive", false)), "VIP status should report active & alive")


func _test_rescue_vip_outcomes() -> void:
	# 1. Victory: USFN Herald reaches hyper-limit escape point
	var ctrl_v = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_05(6), 56)
	for _i in range(72):
		ctrl_v.step(1.0)
	var extract_lm: Vector2 = ctrl_v.scenario.victory_rules["extract_pos_lm"]
	var herald_v = ctrl_v.engine.get_unit("usfn_herald")
	ctrl_v.engine.sim._entities[herald_v.unit_id]["position"] = PackedFloat64Array([
		extract_lm.x * CombatUnitRef.LIGHT_MINUTE_M,
		extract_lm.y * CombatUnitRef.LIGHT_MINUTE_M
	])
	ctrl_v.step(1.0)
	_assert(ctrl_v.outcome == "VICTORY", "USFN Herald reaching hyper-limit should trigger VICTORY, got " + ctrl_v.outcome)
	_assert(herald_v.status == CombatUnitRef.Status.HYPERED_OUT, "USFN Herald status should be HYPERED_OUT on victory")

	# 2. Defeat: USFN Herald destroyed
	var ctrl_d = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_05(6), 57)
	ctrl_d.engine.get_unit("usfn_herald").status = CombatUnitRef.Status.DESTROYED
	ctrl_d.step(1.0)
	_assert(ctrl_d.outcome == "DEFEAT", "Destroying USFN Herald should trigger DEFEAT, got " + ctrl_d.outcome)


func _test_campaign_progression_and_persistence() -> void:
	var camp = CampaignStateRef.new()
	camp.save_enabled = false
	camp.record_mission_04_result("VICTORY", 5, 6, 620.0)
	_assert(camp.is_mission_unlocked("mission_05"), "Completing M04 should unlock mission_05")
	_assert(camp.active_mission_id == "mission_05", "Active mission should advance to mission_05")
	var mdef: Dictionary = camp.get_mission_definition("mission_05")
	_assert(str(mdef.get("system_id", "")) == "new_geneva", "Mission 05 should be anchored on new_geneva")

	camp.record_mission_05_result("VICTORY", true, true, 4, 510.0)
	_assert(camp.m05_picket_escaped, "m05_picket_escaped should be true")
	_assert(camp.m05_false_flag_proven, "m05_false_flag_proven should be true")
	_assert(int(camp.faction_modifiers.get("USFN", {}).get("political_will", 0)) == 3, "Decisive M05 (false flag proven) should grant +3 USFN political will")
	_assert(int(camp.faction_modifiers.get("RANS", {}).get("political_will", 0)) == 1, "M05 victory should grant +1 RANS political will")

	var camp2 = CampaignStateRef.new()
	camp2.save_enabled = false
	camp2.from_dict(camp.to_dict())
	_assert(camp2.m05_picket_escaped and camp2.m05_false_flag_proven, "M05 flags should persist across save/load")


func _test_usfn_ship_mesh_builders() -> void:
	var ca: Dictionary = ShipMeshBuilderRef.build_usfn_patrol_cruiser("CA-01")
	_assert(ca.has("root") and ca["root"] != null, "build_usfn_patrol_cruiser must return root")
	_assert(ca.get("pd_turrets", []).size() == 4, "USFN Patrol Cruiser should mount 4 USFN PD turrets, got %d" % ca.get("pd_turrets", []).size())
	ca["root"].free()

	var dd: Dictionary = ShipMeshBuilderRef.build_usfn_destroyer("DD-11")
	_assert(dd.has("root") and dd["root"] != null, "build_usfn_destroyer must return root")
	_assert(dd.get("pd_turrets", []).size() == 2, "USFN Destroyer should mount 2 USFN PD turrets, got %d" % dd.get("pd_turrets", []).size())
	dd["root"].free()

	var pkt: Dictionary = ShipMeshBuilderRef.build_usfn_fast_picket("PKT-07")
	_assert(pkt.has("root") and pkt["root"] != null, "build_usfn_fast_picket must return root")
	_assert(pkt.get("pd_turrets", []).size() == 0, "USFN Fast Picket must have 0 PD turrets (unarmed), got %d" % pkt.get("pd_turrets", []).size())
	pkt["root"].free()
