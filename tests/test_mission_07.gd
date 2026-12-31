extends SceneTree

const MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CampaignStateScript = preload("res://scripts/campaign_state.gd")


func _initialize() -> void:
	var errors: Array[String] = []

	# 1. Verify Vespera system & Mission 07 OOB (5 friendly warships + 3 factories + 7 Vaelor raiders)
	var scen = MissionScenarioRef.create_mission_07(8)
	if scen.star_system_data == null or absf(float(scen.star_system_data.hyper_limit_lm) - 9.2) > 0.05:
		errors.append("Expected Vespera hyper_limit_lm == 9.2")

	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 20260701)
	var eng = ctrl.engine

	for req_id in [
		"warspite", "valiant", "spitfire", "gallant", "halcyon",
		"vespera_forge_1", "vespera_glaive_ring", "vespera_refinery_3",
		"vhn_nightblade", "vhn_ashrend", "vhn_ironfang",
		"vhn_shadow_1", "vhn_shadow_2", "vhn_shadow_3", "vhn_shadow_4"
	]:
		if eng.get_unit(req_id) == null:
			errors.append("Missing required Mission 07 unit: %s" % req_id)

	var wsp = eng.get_unit("warspite")
	if wsp == null or wsp.strike_missile_data == null or str(wsp.strike_missile_data.missile_id) != "rans_glaive":
		errors.append("Expected Warspite to carry rans_glaive in Mission 07")

	# Raiders must start dark (OFFLINE & hidden) for ballistic infiltration and carry vhn_scythe
	var nb = eng.get_unit("vhn_nightblade")
	if nb == null or nb.visible_on_sensors or nb.drive_state != CombatUnitRef.DriveState.OFFLINE:
		errors.append("Expected VHN Nightblade to start OFFLINE and hidden for ballistic infiltration")
	if nb == null or nb.strike_missile_data == null or str(nb.strike_missile_data.missile_id) != "vhn_scythe":
		errors.append("Expected VHN Nightblade to carry vhn_scythe in Mission 07")

	# 2. Step through T+00:00 -> T+05:00: verify patrol hail, ballistic unmask + live Scythe salvos visible on Holotank, mayday, and all 3 factories lost
	var saw_factory_salvos: int = 0
	var saw_holotank_factory_salvos: int = 0
	for _i in range(320):
		ctrl.step(1.0, 1.0)
		if eng.sim_time >= 92.0 and eng.sim_time <= 115.0:
			var active_s: int = 0
			for sv in eng.salvos:
				if sv.is_active() and not sv.is_friendly and sv.target_unit_id in ["vespera_forge_1", "vespera_glaive_ring", "vespera_refinery_3"]:
					active_s += 1
			saw_factory_salvos = maxi(saw_factory_salvos, active_s)
			var pic: Dictionary = eng.get_tactical_picture("warspite")
			var visible_s: int = 0
			for sv_t in pic.get("salvos", []):
				if not bool(sv_t.get("is_friendly", false)) and str(sv_t.get("target_unit_id", "")) in ["vespera_forge_1", "vespera_glaive_ring", "vespera_refinery_3"]:
					visible_s += 1
			saw_holotank_factory_salvos = maxi(saw_holotank_factory_salvos, visible_s)
		if eng.sim_time >= 300.0:
			break
	if saw_factory_salvos < 7:
		errors.append("Expected 7 live Vaelor Scythe salvos flying toward the 3 orbital factories, saw %d" % saw_factory_salvos)
	if saw_holotank_factory_salvos < 7:
		errors.append("Expected 7 orbital-bound Scythe salvos visible on Holotank tactical picture, saw %d" % saw_holotank_factory_salvos)
	if not ctrl.has_mission_flag("m07_patrol_hailed"):
		errors.append("Expected Aurelia patrol hail by T+00:20")
	if not ctrl.has_mission_flag("m07_raiders_unmasked"):
		errors.append("Expected ballistic raiders to unmask by T+01:30")
	if not ctrl.has_mission_flag("m07_factory_mayday_sent"):
		errors.append("Expected Aurelia Forge-1 Mayday by T+02:02")
	if not ctrl.has_mission_flag("m07_factories_lost"):
		errors.append("Expected m07_factories_lost flag by T+04:52")
	for fid in ["vespera_forge_1", "vespera_glaive_ring", "vespera_refinery_3"]:
		var fu = eng.get_unit(fid)
		if fu == null or fu.status != CombatUnitRef.Status.DESTROYED:
			errors.append("Expected orbital factory %s to be DESTROYED after ballistic Scythe strike" % fid)

	# 3. Verify Pyrrhic Victory (all raiders escape -> PARTIAL_VICTORY) vs Heavy Retribution (>=4 killed -> VICTORY)
	var ctrl_esc = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_07(8), 20260702)
	ctrl_esc.set_mission_flag("m07_raiders_unmasked", true)
	for uid in ["vhn_nightblade", "vhn_ashrend", "vhn_ironfang", "vhn_shadow_1", "vhn_shadow_2", "vhn_shadow_3", "vhn_shadow_4"]:
		var hu = ctrl_esc.engine.get_unit(uid)
		hu.status = CombatUnitRef.Status.HYPERED_OUT
	ctrl_esc.step(0.5, 1.0)
	if ctrl_esc.outcome != "PARTIAL_VICTORY":
		errors.append("Expected PARTIAL_VICTORY when raiders are driven out with 0 kills, got '%s'" % ctrl_esc.outcome)

	var ctrl_ret = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_07(8), 20260703)
	ctrl_ret.set_mission_flag("m07_raiders_unmasked", true)
	for uid_k in ["vhn_nightblade", "vhn_ashrend", "vhn_ironfang", "vhn_shadow_1"]:
		var hk = ctrl_ret.engine.get_unit(uid_k)
		hk.status = CombatUnitRef.Status.DESTROYED
		hk.hull_hp = 0.0
	for uid_e in ["vhn_shadow_2", "vhn_shadow_3", "vhn_shadow_4"]:
		var he = ctrl_ret.engine.get_unit(uid_e)
		he.status = CombatUnitRef.Status.HYPERED_OUT
	ctrl_ret.step(0.5, 1.0)
	if ctrl_ret.outcome != "VICTORY":
		errors.append("Expected VICTORY (Heavy Retribution) when >=4 raiders neutralized, got '%s'" % ctrl_ret.outcome)

	# 4. Verify CampaignState Cinder Coup -> M07 unlock -> M07 result -> save/load roundtrip
	var camp = CampaignStateScript.new()
	camp.save_enabled = false
	camp.record_mission_06_result("VICTORY", true, true, true, 10, 1000.0)
	camp.mark_cinder_event_seen()
	if not camp.is_mission_unlocked("mission_07"):
		errors.append("Expected mission_07 unlocked after Cinder Coup story event")
	if camp.active_mission_id != "mission_07":
		errors.append("Expected active_mission_id == 'mission_07', got '%s'" % camp.active_mission_id)

	camp.record_mission_07_result("PARTIAL_VICTORY", 2, 950.0)
	if camp.m07_raiders_neutralized != 2 or camp.m07_heavy_retribution:
		errors.append("Expected m07_raiders_neutralized == 2 and m07_heavy_retribution == false")
	var saved: Dictionary = camp.to_dict()
	var camp2 = CampaignStateScript.new()
	camp2.save_enabled = false
	camp2.from_dict(saved)
	if camp2.m07_raiders_neutralized != 2 or not camp2.is_mission_unlocked("mission_07"):
		errors.append("Expected Mission 07 state to survive to_dict/from_dict")

	# 5. Verify Mission 07 voice hails, orbital-raid speech clips & Vance briefing/debrief OGV videos exist
	for rel_p in [
		"res://assets/audio/voices/vespera_control_hail.mp3",
		"res://assets/audio/voices/vespera_factory_mayday.mp3",
		"res://assets/audio/voices/m07_ballistic_unmask.mp3",
		"res://assets/audio/voices/m07_factory_1_lost.mp3",
		"res://assets/audio/voices/m07_factory_2_lost.mp3",
		"res://assets/audio/voices/m07_factory_3_lost.mp3",
		"res://assets/video/briefing_m07.ogv",
		"res://assets/video/victory_m07.ogv"
	]:
		var abs_p: String = ProjectSettings.globalize_path(rel_p)
		if not FileAccess.file_exists(abs_p):
			errors.append("Missing Mission 07 media asset: %s" % rel_p)
	for trig in scen.triggers:
		for act in trig.get("actions", []):
			if str(act.get("type", "")) == "log_event" and str(act.get("event", "")) == "GHOST_SIGNAL_ALERT":
				var d: Dictionary = act.get("data", {})
				var vid: String = str(d.get("voice_id", ""))
				if vid.is_empty():
					errors.append("Mission 07 trigger '%s' GHOST_SIGNAL_ALERT missing voice_id" % str(trig.get("id", "")))

	camp.free()
	camp2.free()

	if errors.is_empty():
		print("PASS: test_mission_07 (Vespera 9.2 lm + Ballistic Raid + 3 Doomed Factories + Pursuit Victory/Retribution + Media + CampaignState)")
		quit(0)
	else:
		for e in errors:
			printerr("FAIL: " + e)
		quit(1)
