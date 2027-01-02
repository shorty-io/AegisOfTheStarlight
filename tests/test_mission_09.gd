extends SceneTree

const CampaignStateScript = preload("res://scripts/campaign_state.gd")
const MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		printerr("[FAIL] " + msg)


func _initialize() -> void:
	_test_campaign_progression_and_war_economy()
	_test_mission_09_scenario_triggers_and_victory()
	_test_mission_09_defeat_when_both_lhas_lost()

	if _failures.is_empty():
		print("PASS: test_mission_09 (all assertions passed)")
		quit(0)
	else:
		printerr("FAILED: test_mission_09 (%d failures)" % _failures.size())
		quit(1)


func _test_campaign_progression_and_war_economy() -> void:
	var camp = CampaignStateScript.new()
	camp.save_enabled = false
	camp.record_mission_08_result("VICTORY", true, 0, 1200.0)
	camp.mark_dauntless_event_seen()

	_assert(camp.war_economy_active, "Expected war_economy_active == true after Dauntless commissioning")
	_assert(camp.is_mission_unlocked("mission_09"), "Expected mission_09 unlocked after Dauntless event")
	_assert(camp.active_mission_id == "mission_09", "Expected active_mission_id == 'mission_09', got '%s'" % camp.active_mission_id)
	_assert(int(camp.faction_modifiers.get("RANS", {}).get("industry", 0)) >= 2, "Expected War Economy +2 RANS Industry")

	camp.record_mission_09_result("VICTORY", true, 2, 960.0)
	_assert(camp.cinder_liberated, "Expected cinder_liberated == true after M09 victory")
	_assert(camp.m09_station_captured, "Expected m09_station_captured == true")
	_assert(camp.m09_lhas_survived == 2, "Expected m09_lhas_survived == 2")

	var saved: Dictionary = camp.to_dict()
	var camp2 = CampaignStateScript.new()
	camp2.save_enabled = false
	camp2.from_dict(saved)
	_assert(camp2.war_economy_active, "Expected war_economy_active to survive save/load")
	_assert(camp2.cinder_liberated, "Expected cinder_liberated to survive save/load")
	_assert(camp2.m09_station_captured and camp2.m09_lhas_survived == 2, "Expected M09 result fields to survive save/load")
	camp.free()
	camp2.free()


func _test_mission_09_scenario_triggers_and_victory() -> void:
	var scenario = MissionScenarioRef.create_mission_09(10)
	_assert(scenario.mission_id == "M09", "Expected mission_id == 'M09'")
	_assert(scenario.flagship_id == "dauntless", "Expected flagship_id == 'dauntless'")

	var ctrl = CombatBridgeControllerRef.from_scenario(scenario, 20260901)
	var eng = ctrl.engine

	# Verify 3-pronged forces + Mirage EW on Dauntless + ODP Caldera Watch + hidden QRF
	var dauntless = eng.get_unit("dauntless")
	_assert(dauntless != null and dauntless.is_flagship, "Expected RANS Dauntless flagship")
	_assert(dauntless != null and dauntless.ew_missile_id == "rans_mirage_ew", "Expected Dauntless armed with Mirage EW decoys")
	_assert(dauntless != null and dauntless.ew_decoy_salvos_remaining == 6, "Expected 6 Mirage EW decoy salvos on Dauntless")
	_assert(eng.get_unit("centurion") != null and eng.get_unit("centurion").hull_class == "LHA", "Expected TF 16.1 RANS Centurion LHA")
	_assert(eng.get_unit("bulwark") != null and eng.get_unit("bulwark").hull_class == "LHA", "Expected TF 16.2 RANS Bulwark LHA")
	_assert(eng.get_unit("kestrel_n1") != null and eng.get_unit("kestrel_n1").hull_class == "LAC", "Expected Kestrel LAC on TF 16.1")
	_assert(eng.get_unit("kestrel_s1") != null and eng.get_unit("kestrel_s1").hull_class == "LAC", "Expected Kestrel LAC on TF 16.2")
	var odp = eng.get_unit("odp_caldera")
	_assert(odp != null and odp.hull_class == "STATION" and odp.model_id == "ods_ironwatch", "Expected ODP Caldera Watch station")
	var qrf = eng.get_unit("vhn_ironspire")
	_assert(qrf != null and not qrf.visible_on_sensors, "Expected VHN Ironspire QRF hidden initially")

	# 1. Silence/surrender ODP Caldera Watch -> triggers Station Breach mid-battle video event
	odp.status = CombatUnitRef.Status.SURRENDERED
	odp.boarded = true
	ctrl.step(0.5, 1.0)
	_assert(ctrl.has_mission_flag("m09_station_breach_played"), "Expected m09_station_breach_played after ODP neutralized")
	var saw_breach_vid: bool = false
	for ev in eng.event_log:
		if str(ev.get("type", "")) == "MID_BATTLE_VIDEO_EVENT" and str(ev.get("data", {}).get("video_id", "")) == "m09_station_breach":
			saw_breach_vid = true
			break
	_assert(saw_breach_vid, "Expected MID_BATTLE_VIDEO_EVENT('m09_station_breach') to fire")

	# 2. Advance past T+140s -> triggers Vaelor QRF counterattack
	for _t in range(145):
		ctrl.step(1.0, 1.0)
	_assert(ctrl.has_mission_flag("m09_counterattack_revealed"), "Expected m09_counterattack_revealed at T+140s")
	_assert(qrf.visible_on_sensors, "Expected VHN Ironspire revealed after counterattack trigger")

	# 3. Neutralize all remaining hostiles -> triggers Atmospheric Drop video + spawns 4 Marine Dropships + Decisive Victory
	for uid in eng.units:
		var u = eng.units[uid]
		if u.iff == CombatUnitRef.IFF.HOSTILE and uid != "odp_caldera":
			u.status = CombatUnitRef.Status.DESTROYED
			u.hull_hp = 0.0
	ctrl.step(0.5, 1.0)
	ctrl.step(0.5, 1.0)

	_assert(ctrl.has_mission_flag("m09_drop_ready"), "Expected m09_drop_ready flag set")
	_assert(ctrl.has_mission_flag("m09_drop_launched"), "Expected m09_drop_launched flag set")
	_assert(eng.get_unit("drop_alpha_1") != null and eng.get_unit("drop_bravo_2") != null, "Expected 4 Marine Assault Dropships spawned on drop")

	var saw_drop_vid: bool = false
	for ev in eng.event_log:
		if str(ev.get("type", "")) == "MID_BATTLE_VIDEO_EVENT" and str(ev.get("data", {}).get("video_id", "")) == "m09_atmospheric_drop":
			saw_drop_vid = true
			break
	_assert(saw_drop_vid, "Expected MID_BATTLE_VIDEO_EVENT('m09_atmospheric_drop') to fire")
	_assert(ctrl.outcome == "VICTORY", "Expected DECISIVE VICTORY when station captured & both LHAs alive, got '%s'" % ctrl.outcome)


func _test_mission_09_defeat_when_both_lhas_lost() -> void:
	var scenario = MissionScenarioRef.create_mission_09(10)
	var ctrl = CombatBridgeControllerRef.from_scenario(scenario, 20260901)
	ctrl.engine.get_unit("centurion").status = CombatUnitRef.Status.DESTROYED
	ctrl.engine.get_unit("bulwark").status = CombatUnitRef.Status.DESTROYED
	ctrl.step(0.5, 1.0)
	_assert(ctrl.outcome == "FAILED", "Expected FAILED when both Marine LHAs are destroyed, got '%s'" % ctrl.outcome)
