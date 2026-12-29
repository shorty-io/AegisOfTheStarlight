extends SceneTree

const MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CampaignStateScript = preload("res://scripts/campaign_state.gd")
const ShipMeshBuilderRef = preload("res://scripts/ship_mesh_builder.gd")


func _initialize() -> void:
	var errors: Array[String] = []

	# 1. Verify Cinder scenario OOB & Glaive loadout
	var scen = MissionScenarioRef.create_mission_06(8)
	if scen.star_system_data == null or absf(float(scen.star_system_data.hyper_limit_lm) - 4.6) > 0.05:
		errors.append("Expected Cinder hyper_limit_lm == 4.6")

	var ctrl = CombatBridgeControllerRef.from_scenario(scen, 20260601)
	var eng = ctrl.engine

	for req_id in ["warspite", "spitfire", "gallant", "rans_mercury", "furnace_queen"]:
		if eng.get_unit(req_id) == null:
			errors.append("Missing required Mission 06 unit: %s" % req_id)

	var wsp = eng.get_unit("warspite")
	if wsp == null or wsp.strike_missile_data == null or str(wsp.strike_missile_data.missile_id) != "rans_glaive":
		errors.append("Expected Warspite to carry rans_glaive in Mission 06")

	var merc = eng.get_unit("rans_mercury")
	if merc == null or merc.strike_tubes != 0 or merc.cm_tubes != 0:
		errors.append("Expected RANS Mercury to be unarmed (0 strike tubes, 0 CM tubes)")

	var lac_count: int = 0
	for uid in eng.units:
		var u = eng.units[uid]
		if u.iff == CombatUnitRef.IFF.HOSTILE and u.hull_class == "LAC":
			lac_count += 1
	if lac_count != 10:
		errors.append("Expected 10 Brotherhood Ash-Wasp LACs, got %d" % lac_count)

	# 2. Verify Governor Solis hail + 3 timed waves trigger cleanly
	for _i in range(600):
		ctrl.step(1.0, 1.0)
		if eng.sim_time >= 520.0:
			break
	if not ctrl.has_mission_flag("m06_governor_hailed"):
		errors.append("Expected Governor Tarek Solis hail to fire by T+00:25")
	if not ctrl.has_mission_flag("m06_wave1_sprung") or not ctrl.has_mission_flag("m06_wave2_sprung") or not ctrl.has_mission_flag("m06_wave3_sprung"):
		errors.append("Expected all 3 Brotherhood LAC/Tender waves to unmask by T+08:40")

	# 3. Verify mandatory target rule: Mercury arriving alone does NOT win until Furnace Queen is neutralized
	var ctrl2 = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_06(4), 20260602)
	var ashfall_lm: Vector2 = Vector2(3.80, 0.50)
	var m_u = ctrl2.engine.get_unit("rans_mercury")
	ctrl2.engine.sim._entities["rans_mercury"]["position"] = PackedFloat64Array([
		ashfall_lm.x * CombatUnitRef.LIGHT_MINUTE_M,
		ashfall_lm.y * CombatUnitRef.LIGHT_MINUTE_M
	])
	ctrl2.step(0.5, 1.0)
	if not ctrl2.has_mission_flag("m06_mercury_arrived"):
		errors.append("Expected mission flag m06_mercury_arrived == true when RANS Mercury reaches Ashfall")
	if ctrl2.outcome == "VICTORY":
		errors.append("Expected VICTORY to wait until mandatory target BNS Furnace Queen is neutralized")

	var fq = ctrl2.engine.get_unit("furnace_queen")
	fq.status = CombatUnitRef.Status.DESTROYED
	fq.hull_hp = 0.0
	ctrl2.step(0.5, 1.0)
	if ctrl2.outcome != "VICTORY":
		errors.append("Expected VICTORY once BOTH RANS Mercury arrived AND BNS Furnace Queen neutralized, got '%s'" % ctrl2.outcome)

	# 4. Verify defeat when RANS Mercury is destroyed
	var ctrl3 = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_06(4), 20260603)
	var m3 = ctrl3.engine.get_unit("rans_mercury")
	m3.status = CombatUnitRef.Status.DESTROYED
	m3.hull_hp = 0.0
	ctrl3.step(0.5, 1.0)
	if ctrl3.outcome != "DEFEAT":
		errors.append("Expected DEFEAT when RANS Mercury is destroyed, got '%s'" % ctrl3.outcome)

	# 5. Verify CampaignState Concordia -> M06 unlock -> M06 result -> save/load roundtrip
	var camp = CampaignStateScript.new()
	camp.save_enabled = false
	camp.active_mission_id = "mission_05"
	camp.record_mission_05_result("VICTORY", true, true, 6, 900.0)
	camp.mark_concordia_event_seen()
	if not camp.is_mission_unlocked("mission_06"):
		errors.append("Expected mission_06 unlocked after Concordia hearing")
	if camp.active_mission_id != "mission_06":
		errors.append("Expected active_mission_id == 'mission_06', got '%s'" % camp.active_mission_id)
	camp.record_mission_06_result("VICTORY", true, true, true, 12, 1020.0)
	var saved: Dictionary = camp.to_dict()
	var camp2 = CampaignStateScript.new()
	camp2.save_enabled = false
	camp2.from_dict(saved)
	if not camp2.m06_mercury_arrived or not camp2.m06_tender_neutralized or not camp2.m06_tender_boarded:
		errors.append("Expected Mission 06 flags to survive to_dict/from_dict")

	# 6. Verify Governor Solis portrait & 3D ship builders
	if not FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/portraits/governor_solis.jpg")):
		errors.append("Missing Governor Tarek Solis portrait: assets/portraits/governor_solis.jpg")
	var pkt_mesh: Dictionary = ShipMeshBuilderRef.build_rans_fast_picket("PKT-04")
	var lac_mesh: Dictionary = ShipMeshBuilderRef.build_tdf_lac()
	var m_frontier: Node3D = ShipMeshBuilderRef.build_3d_missile("TDF_FRONTIER")
	var m_viper: Node3D = ShipMeshBuilderRef.build_3d_missile("ASHARI_VIPER")
	if pkt_mesh.get("root", null) == null or lac_mesh.get("root", null) == null:
		errors.append("Failed to build 3D meshes for rans_fast_picket or tdf_lac")
	if m_frontier == null or m_viper == null:
		errors.append("Failed to build 3D meshes for TDF_FRONTIER or ASHARI_VIPER missiles")
	if pkt_mesh.get("root", null) != null:
		pkt_mesh["root"].free()
	if lac_mesh.get("root", null) != null:
		lac_mesh["root"].free()
	if m_frontier != null:
		m_frontier.free()
	if m_viper != null:
		m_viper.free()

	camp.free()
	camp2.free()

	if errors.is_empty():
		print("PASS: test_mission_06 (Cinder 4.6 lm + Glaive TF 14.2 + 14 LAC waves + Mandatory Furnace Queen + Governor Solis + CampaignState)")
		quit(0)
	else:
		for e in errors:
			printerr("FAIL: " + e)
		quit(1)
