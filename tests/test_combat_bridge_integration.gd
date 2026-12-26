extends SceneTree

const ShipData = preload("res://scripts/resources/ship_data.gd")
const StarSystemData = preload("res://scripts/resources/star_system_data.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CombatEngineRef = preload("res://scripts/combat/combat_engine.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const BridgeUiScript = preload("res://scripts/bridge_ui_mockup.gd")
const CinematicWindowScript = preload("res://scripts/cinematic_action_window.gd")

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_run_tests()
	print("PHASE_B_BRIDGE_TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		printerr("  [FAIL] " + msg)


func _run_tests() -> void:
	var ships: Dictionary = ShipData.create_catalog()
	var engine = CombatEngineRef.new(909)

	engine.add_unit(CombatUnitRef.from_ship_data("warspite", ships["rans_warspite_cl"], {
		"is_flagship": true, "iff": CombatUnitRef.IFF.FRIENDLY, "ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED
	}), Vector2(0.0, 0.0))
	engine.add_unit(CombatUnitRef.from_ship_data("spitfire", ships["rans_destroyer"], {
		"display_name": "RANS Spitfire", "iff": CombatUnitRef.IFF.FRIENDLY,
		"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT, "follow_leader_id": "warspite",
		"formation_offset_lm": Vector2(-0.2, 0.2)
	}), Vector2(-0.2, 0.2))
	engine.add_unit(CombatUnitRef.from_ship_data("spectre", ships["rans_spectre_ff"], {
		"iff": CombatUnitRef.IFF.FRIENDLY, "ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
		"follow_leader_id": "warspite", "formation_offset_lm": Vector2(0.3, 0.0),
		"ew_decoy_charges": 2, "transponder_scanner_range_lm": 4.0
	}), Vector2(0.3, 0.0))
	engine.add_unit(CombatUnitRef.from_ship_data("raider_dd_1", ships["vhn_raider_dd"], {
		"display_name": "VHN Jackal-1", "iff": CombatUnitRef.IFF.HOSTILE, "ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER
	}), Vector2(3.4, 0.9))
	engine.add_unit(CombatUnitRef.from_ship_data("qship", ships["vhn_blockade_runner"], {
		"display_name": "Starlight Merchant", "iff": CombatUnitRef.IFF.CIVILIAN,
		"ai_behavior": CombatUnitRef.AIBehavior.BLOCKADE_RUNNER, "transponder_spoofed": true,
		"true_display_name": "VHN Q-Ship Starlight", "true_faction_id": "VHN"
	}), Vector2(2.6, -0.5))

	var ctrl = CombatBridgeControllerRef.new(engine, StarSystemData.create_new_geneva_system(), {
		"mission_id": "M02B_ENGINE_TEST",
		"mission_title": "NEW GENEVA ENGINE TEST",
		"flagship_id": "warspite"
	})

	# 1. Tactical picture structure
	var pic: Dictionary = ctrl.get_bridge_tactical_picture()
	_check(bool(pic.get("engine_mode", false)), "Bridge tactical picture enables engine_mode")
	_check(pic.get("units", []).size() == 5, "Tactical picture carries all 5 units")
	_check(pic.has("flagship") and pic["flagship"]["unit_id"] == "warspite", "Flagship telemetry populated")
	_check(not pic.get("star_system", {}).is_empty(), "Star system backdrop serialized")

	# 2. Inspector on ROE-protected civilian Q-Ship -> Scan -> Unmask
	var q_insp: Dictionary = ctrl.select_contact("qship")
	_check(q_insp["valid"] and q_insp["roe_protected"] and q_insp["can_scan"], "Inspector flags unverified Q-Ship as ROE-protected & scannable")
	var scan_res: Dictionary = ctrl.issue_transponder_scan("qship")
	_check(scan_res["ok"] and scan_res["unmasked"], "Controller routed transponder scan to Spectre and unmasked Q-Ship")

	# 3. Broadside masked while nose-on (FORE), unmasked once rolled PORT; Escort strike works in any aspect!
	var dd_masked: Dictionary = ctrl.select_contact("raider_dd_1")
	_check(dd_masked["valid"] and (not dd_masked["can_strike"]) and dd_masked["can_escort_strike"], "Nose-on FORE masks Warspite broadside while allowing escort strike")
	ctrl.issue_aspect(CombatUnitRef.Aspect.PORT)
	var dd_insp: Dictionary = ctrl.select_contact("raider_dd_1")
	_check(dd_insp["valid"] and dd_insp["can_strike"] and dd_insp["can_escort_strike"], "Rolling PORT unmasks Warspite broadside on hostile destroyer")
	var estrike: Dictionary = ctrl.issue_strike("raider_dd_1", "escort")
	_check(estrike["ok"] and estrike["salvo"].target_unit_id == "raider_dd_1", "Escort strike cleanly targeted raider_dd_1 (no Q-Ship hijack)")

	# 4. Step forward past light-delay report time (~156s at 2.6 lm) while salvo is still in flight
	ctrl.step(240.0, 1.0)
	var pic2: Dictionary = ctrl.get_bridge_tactical_picture()
	var inbound_sid: String = ""
	for s in pic2.get("salvos", []):
		if not bool(s["is_friendly"]) and str(s["kind_name"]) == "STRIKE":
			inbound_sid = str(s["salvo_id"])
			break
	_check(not inbound_sid.is_empty(), "Inbound hostile salvo visible in generic tactical picture (%s)" % inbound_sid)

	var salvo_insp: Dictionary = ctrl.select_contact("salvo:" + inbound_sid)
	_check(salvo_insp["valid"] and salvo_insp["can_cm"], "Selecting salvo:%s locks CM fire control" % inbound_sid)
	var cm_res: Dictionary = ctrl.issue_counter_missile("salvo:" + inbound_sid)
	_check(cm_res["ok"], "Controller launched CM intercept against specific salvo_id")

	# 5. Cinematic cues & CIC log
	var cues: Array[Dictionary] = ctrl.drain_cinematic_cues()
	_check(cues.size() >= 3, "Generated %d generic 3D cinematic cues from CombatEngine events" % cues.size())
	_check(ctrl.get_cic_log().size() >= 3, "Generated %d CIC tactical log lines" % ctrl.get_cic_log().size())

	# 6. Verify HolotankView & CinematicActionWindow compile and accept generic Phase B inputs
	var holo = BridgeUiScript.HolotankView.new()
	holo.set_tactical_picture(pic2)
	holo.set_selected_contact("salvo:" + inbound_sid)
	_check(holo != null, "HolotankView instantiated and accepted generic engine_mode tactical picture")
	holo.free()

	var cam = CinematicWindowScript.new()
	var handled: int = cam.consume_combat_cues(cues)
	_check(handled >= 3, "CinematicActionWindow.consume_combat_cues() handled %d cues cleanly" % handled)
	cam.free()

	# 8. Sidewall-breach missile tube damage & Engineering tube repair
	var flag = ctrl.engine.get_unit(ctrl.flagship_id)
	flag.port_sidewall_hp = 0.0
	flag.presented_aspect = CombatUnitRef.Aspect.PORT
	var rng_t := RandomNumberGenerator.new()
	rng_t.seed = 42
	var total_knocked: int = 0
	for _k in range(10):
		flag.hull_hp = flag.max_hull_hp
		var dr: Dictionary = flag.apply_damage(40.0, rng_t, 0.4)
		total_knocked += int(dr.get("tubes_damaged", 0))
		if flag.strike_tubes_damaged >= 2:
			break
	_check(total_knocked > 0 and flag.strike_tubes_damaged > 0, "Sidewall breach knocked missile tube(s) out of order (%d/%d online)" % [flag.get_active_strike_tubes(), flag.strike_tubes])
	var dmg_before: int = flag.strike_tubes_damaged
	var tr_res: Dictionary = ctrl.toggle_tube_repair()
	_check(tr_res.get("ok", false) and ctrl.eng_tube_repair_active, "Engineering tube repair dispatched for damaged missile tubes")
	for _s in range(60):
		ctrl.step(1.0, 2.0)
	_check(flag.strike_tubes_damaged == 0 and not ctrl.eng_tube_repair_active, "Engineering repaired all %d damaged missile tube(s) (%d/%d online)" % [dmg_before, flag.get_active_strike_tubes(), flag.strike_tubes])
