extends SceneTree

const MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CampaignStateScript = preload("res://scripts/campaign_state.gd")


func _initialize() -> void:
	var errors: Array[String] = []

	# 1. Verify New Geneva system & Mission 08 OOB (5 TF 14.2 Glaive + 5 TF 14.4 Starlance + 13 VHN invasion ships)
	var scen = MissionScenarioRef.create_mission_08(7)
	if scen.star_system_data == null or absf(float(scen.star_system_data.hyper_limit_lm) - 10.1) > 0.05:
		errors.append("Expected New Geneva hyper_limit_lm == 10.1")

	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 20260801)
	var eng = ctrl.engine

	for tf142_id in ["warspite", "valiant", "spitfire", "gallant", "halcyon"]:
		var u142 = eng.get_unit(tf142_id)
		if u142 == null:
			errors.append("Missing TF 14.2 ship: %s" % tf142_id)
		elif u142.strike_missile_data == null or str(u142.strike_missile_data.missile_id) != "rans_glaive":
			errors.append("Expected TF 14.2 ship %s to carry rans_glaive" % tf142_id)

	for tf144_id in ["sovereign", "defiant", "tempest", "sentinel", "corsair"]:
		var u144 = eng.get_unit(tf144_id)
		if u144 == null:
			errors.append("Missing TF 14.4 ship: %s" % tf144_id)
		elif u144.strike_missile_data == null or str(u144.strike_missile_data.missile_id) != "rans_starlance":
			errors.append("Expected TF 14.4 ship %s to carry rans_starlance ONLY" % tf144_id)

	var sov = eng.get_unit("sovereign")
	if sov == null or sov.ai_behavior != CombatUnitRef.AIBehavior.ALLIED_TASK_FORCE:
		errors.append("Expected RANS Sovereign to use ALLIED_TASK_FORCE behavior")

	# Hybrid controller checks: TF 14.4 listed in get_allied_task_forces, not in TF 14.2's get_friendly_escorts
	var allied_tfs: Array[Dictionary] = ctrl.get_allied_task_forces()
	if allied_tfs.size() != 1 or str(allied_tfs[0]["unit_id"]) != "sovereign":
		errors.append("Expected 1 allied task force (sovereign), got %d" % allied_tfs.size())
	var tf142_escorts: Array[Dictionary] = ctrl.get_friendly_escorts()
	if tf142_escorts.size() != 4:
		errors.append("Expected 4 TF 14.2 escorts in get_friendly_escorts(), got %d" % tf142_escorts.size())

	var dir_res: Dictionary = ctrl.issue_tf_directive("sovereign", "PINCER_FLANK", "vhn_ironclad")
	if not bool(dir_res.get("ok", false)) or sov.tf_directive != "PINCER_FLANK":
		errors.append("Expected issue_tf_directive to set PINCER_FLANK on sovereign")
	var wp_res: Dictionary = ctrl.issue_tf_waypoint("sovereign", Vector2(1.5, -1.5))
	if not bool(wp_res.get("ok", false)) or not sov.waypoint_active:
		errors.append("Expected issue_tf_waypoint to set waypoint_active on sovereign")
	ctrl.issue_tf_directive("sovereign", "HOLD_SECTOR")

	# 2. Step T+00:00 -> T+02:30: verify Sovereign check-in, northern feint, and southern Dominion LHA invasion
	for _i in range(155):
		ctrl.step(1.0, 1.0)
		if eng.sim_time >= 150.0:
			break
	if not ctrl.has_mission_flag("m08_sovereign_checked_in"):
		errors.append("Expected RANS Sovereign check-in by T+00:15")
	if not ctrl.has_mission_flag("m08_feint_revealed"):
		errors.append("Expected northern feint vanguard revealed by T+00:40")
	if not ctrl.has_mission_flag("m08_invasion_revealed"):
		errors.append("Expected southern Dominion LHA invasion revealed by T+02:20")
	var lha1 = eng.get_unit("vhn_dominion_1")
	if lha1 == null or not lha1.visible_on_sensors:
		errors.append("Expected VHN Dominion (LHA-01) to be visible on sensors after T+02:20")

	# 3. Verify Defeat (LHA breaches New Geneva II), Decisive Victory (TF 14.4 intact), and Costly Victory (Sovereign lost)
	var ctrl_fail = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_08(7), 20260802)
	ctrl_fail.set_mission_flag("m08_invasion_revealed", true)
	var lha_f = ctrl_fail.engine.get_unit("vhn_dominion_1")
	lha_f.visible_on_sensors = true
	lha_f.drive_state = CombatUnitRef.DriveState.ONLINE
	ctrl_fail.engine.sim._entities["vhn_dominion_1"]["position"] = PackedFloat64Array([
		7.6 * CombatUnitRef.LIGHT_MINUTE_M,
		0.0
	])
	ctrl_fail.step(0.5, 1.0)
	if ctrl_fail.outcome != "FAILED":
		errors.append("Expected FAILED when VHN Dominion LHA breaches New Geneva II, got '%s'" % ctrl_fail.outcome)

	var all_hostiles: Array[String] = [
		"vhn_ironclad", "vhn_fang_1", "vhn_picket_1", "vhn_picket_2",
		"vhn_dominion_1", "vhn_dominion_2", "vhn_bastion_1", "vhn_lancer_1", "vhn_lancer_2"
	]
	var ctrl_win = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_08(7), 20260803)
	ctrl_win.set_mission_flag("m08_invasion_revealed", true)
	for hid in all_hostiles:
		var hu = ctrl_win.engine.get_unit(hid)
		hu.status = CombatUnitRef.Status.DESTROYED
		hu.hull_hp = 0.0
	ctrl_win.step(0.5, 1.0)
	if ctrl_win.outcome != "VICTORY":
		errors.append("Expected VICTORY when invasion repelled with TF 14.4 intact, got '%s'" % ctrl_win.outcome)

	var ctrl_costly = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_08(7), 20260804)
	ctrl_costly.set_mission_flag("m08_invasion_revealed", true)
	for hid2 in all_hostiles:
		var hu2 = ctrl_costly.engine.get_unit(hid2)
		hu2.status = CombatUnitRef.Status.DESTROYED
		hu2.hull_hp = 0.0
	ctrl_costly.engine.get_unit("sovereign").status = CombatUnitRef.Status.DESTROYED
	ctrl_costly.step(0.5, 1.0)
	if ctrl_costly.outcome != "PARTIAL_VICTORY":
		errors.append("Expected PARTIAL_VICTORY when Sovereign is lost, got '%s'" % ctrl_costly.outcome)

	# 4. Verify CampaignState M07 -> M08 unlock & M08 save/load roundtrip
	var camp = CampaignStateScript.new()
	camp.save_enabled = false
	camp.record_mission_07_result("VICTORY", 5, 900.0)
	if not camp.is_mission_unlocked("mission_08"):
		errors.append("Expected mission_08 unlocked after clearing mission_07")
	if camp.active_mission_id != "mission_08":
		errors.append("Expected active_mission_id == 'mission_08', got '%s'" % camp.active_mission_id)
	camp.record_mission_08_result("VICTORY", true, 1, 1100.0)
	var saved: Dictionary = camp.to_dict()
	var camp2 = CampaignStateScript.new()
	camp2.save_enabled = false
	camp2.from_dict(saved)
	if not camp2.m08_sovereign_survived or camp2.m08_tf144_losses != 1:
		errors.append("Expected Mission 08 state to survive to_dict/from_dict")

	# 5. Verify all 7 Mission 08 expressive voice clips exist & triggers carry voice_id
	for rel_p in [
		"res://assets/audio/voices/m08_sovereign_checkin.mp3",
		"res://assets/audio/voices/m08_sovereign_ack.mp3",
		"res://assets/audio/voices/m08_northern_feint.mp3",
		"res://assets/audio/voices/m08_dominion_invasion.mp3",
		"res://assets/audio/voices/m08_lha_down_1.mp3",
		"res://assets/audio/voices/m08_lha_down_2.mp3",
		"res://assets/audio/voices/m08_sovereign_lost.mp3",
		"res://assets/video/briefing_m08.ogv",
		"res://assets/video/victory_m08.ogv"
	]:
		var abs_p: String = ProjectSettings.globalize_path(rel_p)
		if not FileAccess.file_exists(abs_p):
			errors.append("Missing Mission 08 voice asset: %s" % rel_p)
	for trig in scen.triggers:
		for act in trig.get("actions", []):
			if str(act.get("type", "")) == "log_event" and str(act.get("event", "")) == "GHOST_SIGNAL_ALERT":
				var d: Dictionary = act.get("data", {})
				if str(d.get("voice_id", "")).is_empty():
					errors.append("Mission 08 trigger '%s' missing voice_id" % str(trig.get("id", "")))

	camp.free()
	camp2.free()

	if errors.is_empty():
		print("PASS: test_mission_08 (New Geneva 10.1 lm + Joint TF 14.2 Glaive & TF 14.4 Starlance + Two-Pronged Dominion Invasion + Hybrid Controls + Voices + CampaignState)")
		quit(0)
	else:
		for e in errors:
			printerr("FAIL: " + e)
		quit(1)
