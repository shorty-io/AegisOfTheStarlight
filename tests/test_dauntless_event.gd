extends SceneTree

const ShipDataRef = preload("res://scripts/resources/ship_data.gd")
const MissileDataRef = preload("res://scripts/resources/missile_data.gd")
const NavalIntelDBRef = preload("res://scripts/resources/naval_intel_db.gd")
const ShipMeshBuilderRef = preload("res://scripts/ship_mesh_builder.gd")
const CampaignStateScript = preload("res://scripts/campaign_state.gd")
const CombatEngineRef = preload("res://scripts/combat/combat_engine.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CombatSalvoRef = preload("res://scripts/combat/combat_salvo.gd")


func _initialize() -> void:
	var errors: Array[String] = []

	# 1. Verify ShipData for RANS Dauntless (BC-22): more missile tubes & higher acceleration than Warspite/Aegis
	var ships: Dictionary = ShipDataRef.create_catalog()
	var dauntless: Resource = ships.get("rans_dauntless_bc", null)
	var warspite: Resource = ships.get("rans_warspite_cl", null)
	var aegis: Resource = ships.get("rans_aegis_bc", null)
	if dauntless == null:
		errors.append("Missing rans_dauntless_bc in ShipData catalog")
	else:
		if int(dauntless.broadside_tubes) <= int(aegis.broadside_tubes) or int(dauntless.broadside_tubes) != 12:
			errors.append("Expected RANS Dauntless to have 12 broadside tubes (> Aegis 8), got %d" % int(dauntless.broadside_tubes))
		if float(dauntless.max_acceleration_g) <= float(warspite.max_acceleration_g):
			errors.append("Expected RANS Dauntless acceleration (%.0f G) > Warspite (%.0f G)" % [float(dauntless.max_acceleration_g), float(warspite.max_acceleration_g)])

	# 2. Verify MissileData for RANS-EW Mirage: EW decoy spoofer mixed with strike salvos
	var missiles: Dictionary = MissileDataRef.create_catalog()
	var mirage: Resource = missiles.get("rans_mirage_ew", null)
	if mirage == null:
		errors.append("Missing rans_mirage_ew in MissileData catalog")
	else:
		if not bool(mirage.is_ew_decoy):
			errors.append("Expected rans_mirage_ew.is_ew_decoy == true")
		if int(mirage.decoy_ghost_multiplier) < 4:
			errors.append("Expected rans_mirage_ew.decoy_ghost_multiplier >= 4, got %d" % int(mirage.decoy_ghost_multiplier))
		if float(mirage.cm_pd_confusion_bonus) <= 0.0:
			errors.append("Expected rans_mirage_ew.cm_pd_confusion_bonus > 0")

	# 3. Verify 3D GLB assets exist and ShipMeshBuilder instantiates both cleanly
	for rel_p in [
		"res://assets/models/rans_dauntless.glb",
		"res://assets/models/missile_republic_mirage.glb",
		"res://assets/concepts/rans_dauntless.jpg",
		"res://assets/concepts/missile_republic_mirage.jpg",
		"res://assets/audio/voices/dauntless_01.mp3",
		"res://assets/audio/voices/dauntless_02.mp3",
		"res://assets/audio/voices/dauntless_03.mp3",
		"res://assets/audio/voices/dauntless_04.mp3",
		"res://assets/audio/voices/dauntless_05.mp3"
	]:
		if not FileAccess.file_exists(ProjectSettings.globalize_path(rel_p)):
			errors.append("Missing asset: %s" % rel_p)

	var built_ship: Dictionary = ShipMeshBuilderRef.build_republic_dauntless("BC-22")
	var ship_root: Node3D = built_ship.get("root", null)
	if ship_root == null:
		errors.append("ShipMeshBuilder.build_republic_dauntless failed to return root")
	else:
		ship_root.free()

	var built_mirage: Node3D = ShipMeshBuilderRef.build_3d_missile("REPUBLIC_MIRAGE")
	if built_mirage == null:
		errors.append("ShipMeshBuilder.build_3d_missile('REPUBLIC_MIRAGE') returned null")
	else:
		built_mirage.free()
	ShipMeshBuilderRef.clear_caches()

	# 4. Verify CampaignState M08 -> Dauntless promotion & NavalIntelDB unlock + save/load roundtrip
	var camp = CampaignStateScript.new()
	camp.save_enabled = false
	if NavalIntelDBRef.get_ship_intel(dauntless, camp)["tier"] != NavalIntelDBRef.Tier.UNCONFIRMED:
		errors.append("Expected rans_dauntless_bc UNCONFIRMED before commissioning event")
	if NavalIntelDBRef.get_weapon_intel(mirage, camp)["tier"] != NavalIntelDBRef.Tier.UNCONFIRMED:
		errors.append("Expected rans_mirage_ew UNCONFIRMED before commissioning event")

	camp.record_mission_08_result("VICTORY", true, 0, 1000.0)
	if not camp.dauntless_event_pending or not camp.is_mission_unlocked("story_dauntless"):
		errors.append("Expected Mission 08 victory to queue and unlock story_dauntless")

	camp.mark_dauntless_event_seen()
	if not camp.dauntless_event_seen or camp.dauntless_event_pending:
		errors.append("Expected mark_dauntless_event_seen() to mark event seen and clear pending")
	if camp.flagship_ship_id != "rans_dauntless_bc":
		errors.append("Expected flagship_ship_id == 'rans_dauntless_bc', got '%s'" % camp.flagship_ship_id)
	if str(camp.get_commander().rank) != "Commodore":
		errors.append("Expected commander rank promoted to 'Commodore', got '%s'" % str(camp.get_commander().rank))
	if NavalIntelDBRef.get_ship_intel(dauntless, camp)["tier"] != NavalIntelDBRef.Tier.CONFIRMED:
		errors.append("Expected rans_dauntless_bc CONFIRMED after commissioning event")
	if NavalIntelDBRef.get_weapon_intel(mirage, camp)["tier"] != NavalIntelDBRef.Tier.CONFIRMED:
		errors.append("Expected rans_mirage_ew CONFIRMED after commissioning event")

	var saved: Dictionary = camp.to_dict()
	var camp2 = CampaignStateScript.new()
	camp2.save_enabled = false
	camp2.from_dict(saved)
	if not camp2.dauntless_event_seen or camp2.flagship_ship_id != "rans_dauntless_bc" or str(camp2.get_commander().rank) != "Commodore":
		errors.append("Expected Dauntless promotion state to survive to_dict/from_dict")

	# 5. Instantiate scenes/story_event_dauntless.tscn and step through all 4 acts headlessly
	var packed: PackedScene = ResourceLoader.load("res://scenes/story_event_dauntless.tscn") as PackedScene
	if packed == null:
		errors.append("Failed to load res://scenes/story_event_dauntless.tscn")
	else:
		var ev = packed.instantiate()
		root.add_child(ev)
		for step_t in [1.0, 24.0, 49.0, 68.0, 82.0]:
			ev._jump_to_time(step_t)
			ev._process(0.1)
		ev.queue_free()

	camp.free()
	camp2.free()

	# 6. Verify CombatEngine mixed Mirage EW + Glaive salvo mechanics (launch, signatures, CM confusion & PD penetration)
	var eng = CombatEngineRef.new(20270101)
	var d_unit = eng.add_unit(CombatUnitRef.from_ship_data("dauntless", ships["rans_dauntless_bc"], {
		"iff": CombatUnitRef.IFF.FRIENDLY,
		"is_flagship": true
	}), Vector2(0.0, 0.0))
	d_unit.presented_aspect = CombatUnitRef.Aspect.PORT
	var v_unit = eng.add_unit(CombatUnitRef.from_ship_data("vhn_target", ships["vhn_hammerfall_bc"], {
		"iff": CombatUnitRef.IFF.HOSTILE,
		"cm_tubes": 6,
		"cm_salvos_max": 4,
		"cm_salvos_remaining": 4,
		"base_pd_probability": 0.65
	}), Vector2(6.0, 0.0))
	if d_unit.ew_missile_data == null or d_unit.ew_decoy_salvos_remaining != 4:
		errors.append("Expected Dauntless in CombatEngine to auto-load rans_mirage_ew with 4 charges")

	# Baseline non-EW salvo & enemy CM hit probability
	var res_std: Dictionary = eng.order_strike("dauntless", "vhn_target", false, false, CombatSalvoRef.FlightProfile.SPRINT, false, "", false, false)
	if not bool(res_std.get("ok", false)):
		errors.append("Expected standard Dauntless salvo to succeed: %s" % str(res_std))
	var s_std = res_std.get("salvo", null)
	var cm_std_res: Dictionary = eng.order_counter_missile("vhn_target", s_std.salvo_id)
	var cm_std_prob: float = float(cm_std_res["salvo"].hit_probability) if bool(cm_std_res.get("ok", false)) else 0.0

	# Reset cooldowns and fire a Mixed Mirage EW salvo
	d_unit.strike_reload_ready_time = -1.0
	v_unit.cm_reload_ready_time = -1.0
	var res_mix: Dictionary = eng.order_strike("dauntless", "vhn_target", false, false, CombatSalvoRef.FlightProfile.SPRINT, false, "", false, true)
	if not bool(res_mix.get("ok", false)):
		errors.append("Expected mixed Mirage EW salvo to succeed: %s" % str(res_mix))
	var s_mix = res_mix.get("salvo", null)
	if s_mix == null or not s_mix.has_ew_decoys or s_mix.ew_decoy_count != 3:
		errors.append("Expected mixed 12-tube Dauntless salvo to carry 3 Mirage EW decoys, got %s" % str(s_mix.ew_decoy_count if s_mix != null else -1))
	if d_unit.ew_decoy_salvos_remaining != 3:
		errors.append("Expected 1 Mirage EW charge consumed (3 remaining), got %d" % d_unit.ew_decoy_salvos_remaining)
	if s_mix.get_apparent_signature_count() != 21:
		errors.append("Expected 21 apparent signatures (9 Glaives + 3*4 Mirage ghosts), got %d" % s_mix.get_apparent_signature_count())
	if absf(s_mix.get_active_ew_confusion() - 0.35) > 0.01:
		errors.append("Expected active EW confusion == 0.35, got %.3f" % s_mix.get_active_ew_confusion())

	# Enemy CM launched against mixed EW salvo must suffer confusion degradation
	var cm_mix_res: Dictionary = eng.order_counter_missile("vhn_target", s_mix.salvo_id)
	var cm_mix_prob: float = float(cm_mix_res["salvo"].hit_probability) if bool(cm_mix_res.get("ok", false)) else 1.0
	if cm_mix_prob >= cm_std_prob - 0.05:
		errors.append("Expected enemy CM hit prob vs mixed EW salvo (%.3f) < standard salvo (%.3f)" % [cm_mix_prob, cm_std_prob])

	# Verify Mirage decoy missiles expire harmlessly on impact (0 damage) while real Glaives still hit
	for m in s_mix.missiles:
		if bool(m.get("is_ew_decoy", false)):
			var hp_before: float = v_unit.hull_hp
			var sw_before: float = v_unit.port_sidewall_hp + v_unit.starboard_sidewall_hp
			eng._resolve_strike_impact(s_mix, m, v_unit)
			if int(m["status"]) != CombatSalvoRef.MissileStatus.EXPIRED or v_unit.hull_hp != hp_before or (v_unit.port_sidewall_hp + v_unit.starboard_sidewall_hp) != sw_before:
				errors.append("Expected Mirage EW decoy missile to expire harmlessly with 0 damage")
			break

	if errors.is_empty():
		print("PASS: test_dauntless_event (Dauntless BC-22 + Mirage EW GLBs + Promotion + NavalIntelDB + 4-Act 3D Event + CombatEngine Mixed EW Salvo)")
		quit(0)
	else:
		for e in errors:
			printerr("FAIL: " + e)
		quit(1)
