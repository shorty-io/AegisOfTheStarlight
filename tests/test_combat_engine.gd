extends SceneTree

const ShipData = preload("res://scripts/resources/ship_data.gd")
const MissileData = preload("res://scripts/resources/missile_data.gd")
const CombatUnitScript = preload("res://scripts/combat/combat_unit.gd")
const CombatSalvoScript = preload("res://scripts/combat/combat_salvo.gd")
const AIControllerScript = preload("res://scripts/combat/ai_controller.gd")
const CombatEngineScript = preload("res://scripts/combat/combat_engine.gd")

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_run_all_tests()
	print("COMBAT_ENGINE_TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		printerr("  [FAIL] " + msg)


func _run_all_tests() -> void:
	var ships: Dictionary = ShipData.create_catalog()
	var missiles: Dictionary = MissileData.create_catalog()

	print("--- 1. Unlimited Multi-Ship Battle (12 units) ---")
	_test_multi_unit_battle(ships)

	print("--- 2. Independent Multi-Salvo CM Targeting ---")
	_test_independent_multi_salvo_cm(ships, missiles)

	print("--- 3. Two-Way Counter-Missile Defense ---")
	_test_two_way_cm_defense(ships)

	print("--- 4. Layered Defense (EW -> Sidewall -> Armor -> Hull) ---")
	_test_layered_defense(ships)

	print("--- 5. Stationary Station Never Moves or Hypers Out ---")
	_test_stationary_station(ships)

	print("--- 6. ROE & Transponder Unmasking Q-Ship ---")
	_test_roe_and_qship_unmasking(ships)

	print("--- 7. Light-Speed Ghost Delay & Live Relative Salvo Coords ---")
	_test_light_delay_and_relative_salvos(ships)

	print("--- 8. Automatic Escort Formation Keeping ---")
	_test_escort_formation_keeping(ships)

	print("--- 9. Grav-Drive Stealth & Wedge Spin-Up ---")
	_test_grav_drive_stealth_and_spinup(ships)


func _test_multi_unit_battle(ships: Dictionary) -> void:
	var engine = CombatEngineScript.new(101)
	var warspite = CombatUnitScript.from_ship_data("warspite", ships["rans_warspite_cl"], {
		"is_flagship": true, "iff": CombatUnitScript.IFF.FRIENDLY, "ai_behavior": CombatUnitScript.AIBehavior.PLAYER_CONTROLLED
	})
	var spitfire = CombatUnitScript.from_ship_data("spitfire", ships["rans_destroyer"], {
		"display_name": "RANS Spitfire", "iff": CombatUnitScript.IFF.FRIENDLY,
		"ai_behavior": CombatUnitScript.AIBehavior.FORMATION_ESCORT,
		"follow_leader_id": "warspite", "formation_offset_lm": Vector2(-0.2, 0.25)
	})
	var gallant = CombatUnitScript.from_ship_data("gallant", ships["rans_destroyer"], {
		"display_name": "RANS Gallant", "iff": CombatUnitScript.IFF.FRIENDLY,
		"ai_behavior": CombatUnitScript.AIBehavior.FORMATION_ESCORT,
		"follow_leader_id": "warspite", "formation_offset_lm": Vector2(-0.2, -0.25)
	})
	var spectre = CombatUnitScript.from_ship_data("spectre", ships["rans_spectre_ff"], {
		"iff": CombatUnitScript.IFF.FRIENDLY,
		"ai_behavior": CombatUnitScript.AIBehavior.FORMATION_ESCORT,
		"follow_leader_id": "warspite", "formation_offset_lm": Vector2(0.3, 0.0)
	})
	engine.add_unit(warspite, Vector2(0.0, 0.0))
	engine.add_unit(spitfire, Vector2(-0.2, 0.25))
	engine.add_unit(gallant, Vector2(-0.2, -0.25))
	engine.add_unit(spectre, Vector2(0.3, 0.0))

	for i in range(4):
		var is_cruiser: bool = i < 2
		var eid: String = "vhn_%d" % (i + 1)
		var u = CombatUnitScript.from_ship_data(eid, ships["vhn_raider_bc" if is_cruiser else "vhn_raider_dd"], {
			"iff": CombatUnitScript.IFF.HOSTILE,
			"ai_behavior": CombatUnitScript.AIBehavior.RAIDER_CRUISER if is_cruiser else CombatUnitScript.AIBehavior.PICKET_DESTROYER
		})
		engine.add_unit(u, Vector2(4.2 + float(i) * 0.4, -0.6 + float(i) * 0.4))

	engine.add_unit(CombatUnitScript.from_ship_data("convoy_alpha", null, {
		"display_name": "Convoy Alpha", "iff": CombatUnitScript.IFF.CIVILIAN, "ai_behavior": CombatUnitScript.AIBehavior.CONVOY_TRANSIT
	}), Vector2(1.5, 2.5), Vector2(0.002, 0.0))
	engine.add_unit(CombatUnitScript.from_ship_data("convoy_beta", null, {
		"display_name": "Convoy Beta", "iff": CombatUnitScript.IFF.NEUTRAL, "ai_behavior": CombatUnitScript.AIBehavior.CONVOY_TRANSIT
	}), Vector2(2.0, -2.5), Vector2(0.002, 0.0))
	engine.add_unit(CombatUnitScript.from_ship_data("qship", ships["vhn_raider_bc"], {
		"display_name": "Starlight Merchant", "iff": CombatUnitScript.IFF.CIVILIAN,
		"ai_behavior": CombatUnitScript.AIBehavior.BLOCKADE_RUNNER, "transponder_spoofed": true,
		"true_display_name": "VHN Q-Ship Starlight", "true_faction_id": "VHN"
	}), Vector2(2.8, 0.6))
	engine.add_unit(CombatUnitScript.from_ship_data("anvil", null, {
		"display_name": "Anvil Station", "hull_class": "STATION", "iff": CombatUnitScript.IFF.HOSTILE,
		"ai_behavior": CombatUnitScript.AIBehavior.STATIONARY_DEFENSE, "can_hyper": false, "max_hull_hp": 300.0
	}), Vector2(6.0, 0.0))

	engine.step(20.0, 1.0)
	var pic: Dictionary = engine.get_tactical_picture("warspite")
	_check(engine.units.size() == 12, "Engine holds all 12 heterogeneous units without fixed slots")
	_check(pic["units"].size() == 12, "Tactical picture reports all 12 visible units")


func _test_independent_multi_salvo_cm(ships: Dictionary, _missiles: Dictionary) -> void:
	var engine = CombatEngineScript.new(202)
	var warspite = CombatUnitScript.from_ship_data("warspite", ships["rans_warspite_cl"], {
		"is_flagship": true, "iff": CombatUnitScript.IFF.FRIENDLY, "cm_tubes": 4, "cm_salvos_max": 4
	})
	var spitfire = CombatUnitScript.from_ship_data("spitfire", ships["rans_destroyer"], {
		"iff": CombatUnitScript.IFF.FRIENDLY, "ai_behavior": CombatUnitScript.AIBehavior.FORMATION_ESCORT,
		"follow_leader_id": "warspite", "cm_tubes": 4, "cm_salvos_max": 4
	})
	var raider_a = CombatUnitScript.from_ship_data("raider_a", ships["vhn_raider_dd"], {
		"iff": CombatUnitScript.IFF.HOSTILE, "ai_behavior": CombatUnitScript.AIBehavior.CONVOY_TRANSIT
	})
	var raider_b = CombatUnitScript.from_ship_data("raider_b", ships["vhn_raider_dd"], {
		"iff": CombatUnitScript.IFF.HOSTILE, "ai_behavior": CombatUnitScript.AIBehavior.CONVOY_TRANSIT
	})
	engine.add_unit(warspite, Vector2(0.0, 0.0))
	engine.add_unit(spitfire, Vector2(-0.1, 0.1))
	engine.add_unit(raider_a, Vector2(3.5, 0.8))
	engine.add_unit(raider_b, Vector2(3.5, -0.8))

	var s1: Dictionary = engine.order_strike("raider_a", "warspite")
	var s2: Dictionary = engine.order_strike("raider_b", "warspite")
	_check(s1["ok"] and s2["ok"], "Both hostile waves launched simultaneously")

	var salvo1 = s1["salvo"]
	var salvo2 = s2["salvo"]
	# Advance so both salvos are in-flight and within CM envelope
	engine.step(240.0, 1.0)
	var cm1: Dictionary = engine.order_counter_missile("spitfire", salvo1.salvo_id)
	var cm2: Dictionary = engine.order_counter_missile("warspite", salvo2.salvo_id)
	_check(cm1["ok"] and cm2["ok"], "Independent CM salvos launched simultaneously against both Wave 1 and Wave 2")

	engine.step(300.0, 1.0)
	var c1: Dictionary = salvo1.get_counts()
	var c2: Dictionary = salvo2.get_counts()
	_check(c1["intercepted"] > 0 and c2["intercepted"] > 0, "Both independent hostile waves suffered CM intercepts (%d and %d)" % [c1["intercepted"], c2["intercepted"]])


func _test_two_way_cm_defense(ships: Dictionary) -> void:
	var engine = CombatEngineScript.new(303)
	var warspite = CombatUnitScript.from_ship_data("warspite", ships["rans_warspite_cl"], {
		"is_flagship": true, "iff": CombatUnitScript.IFF.FRIENDLY
	})
	var cruiser = CombatUnitScript.from_ship_data("vhn_cruiser", ships["vhn_raider_bc"], {
		"iff": CombatUnitScript.IFF.HOSTILE, "ai_behavior": CombatUnitScript.AIBehavior.RAIDER_CRUISER,
		"cm_tubes": 4, "cm_salvos_max": 4
	})
	engine.add_unit(warspite, Vector2(0.0, 0.0))
	engine.add_unit(cruiser, Vector2(3.2, 0.0))

	engine.order_aspect("warspite", CombatUnitScript.Aspect.PORT)
	var strike: Dictionary = engine.order_strike("warspite", "vhn_cruiser")
	_check(strike["ok"], "Flagship launched strike at enemy cruiser")
	engine.step(400.0, 1.0)

	var enemy_cm_fired: bool = false
	for ev in engine.event_log:
		if ev["type"] == "CM_LAUNCHED" and ev["data"].get("launcher_id", "") == "vhn_cruiser":
			enemy_cm_fired = true
			break
	var counts: Dictionary = strike["salvo"].get_counts()
	_check(enemy_cm_fired, "Enemy cruiser AI automatically fired defensive Counter-Missiles")
	_check(counts["intercepted"] > 0, "Enemy CM intercepted %d friendly warheads" % counts["intercepted"])


func _test_layered_defense(ships: Dictionary) -> void:
	var engine = CombatEngineScript.new(404)
	var rng = RandomNumberGenerator.new()
	rng.seed = 404

	var shielded = CombatUnitScript.from_ship_data("shielded", ships["rans_warspite_cl"], {
		"iff": CombatUnitScript.IFF.FRIENDLY, "max_hull_hp": 100.0, "max_sidewall_hp": 80.0, "armor_rating": 0.40
	})
	shielded.presented_aspect = CombatUnitScript.Aspect.PORT
	var res_sw: Dictionary = shielded.apply_damage(50.0, rng, 0.25)
	_check(is_equal_approx(res_sw["sidewall_absorbed"], 50.0) and is_equal_approx(res_sw["hull_damage"], 0.0), "PORT sidewall absorbed full 50 damage with 0 hull bleed")

	var unshielded = CombatUnitScript.from_ship_data("unshielded", ships["rans_warspite_cl"], {
		"iff": CombatUnitScript.IFF.FRIENDLY, "max_hull_hp": 100.0, "max_sidewall_hp": 80.0, "armor_rating": 0.40
	})
	unshielded.presented_aspect = CombatUnitScript.Aspect.FORE
	var res_fore: Dictionary = unshielded.apply_damage(50.0, rng, 0.0)
	_check(is_equal_approx(res_fore["sidewall_absorbed"], 0.0) and is_equal_approx(res_fore["hull_damage"], 30.0), "FORE unshielded aspect took direct armor-mitigated hull damage (30.0)")

	var decoy_ship = CombatUnitScript.from_ship_data("decoy_ship", ships["rans_spectre_ff"], {
		"iff": CombatUnitScript.IFF.FRIENDLY, "ew_decoy_charges": 2, "ew_decoy_strength": 10.0
	})
	engine.add_unit(decoy_ship, Vector2(0.0, 0.0))
	var pd_before: float = decoy_ship.get_effective_pd_probability()
	var d_res: Dictionary = engine.deploy_ew_decoy("decoy_ship")
	var pd_after: float = decoy_ship.get_effective_pd_probability()
	_check(d_res["ok"] and pd_after > pd_before, "EW decoy deployed and boosted effective PD (%.2f -> %.2f)" % [pd_before, pd_after])


func _test_stationary_station(ships: Dictionary) -> void:
	var engine = CombatEngineScript.new(505)
	var warspite = CombatUnitScript.from_ship_data("warspite", ships["rans_warspite_cl"], {
		"is_flagship": true, "iff": CombatUnitScript.IFF.FRIENDLY
	})
	var anvil = CombatUnitScript.from_ship_data("anvil", null, {
		"display_name": "Anvil Station", "hull_class": "STATION", "iff": CombatUnitScript.IFF.HOSTILE,
		"ai_behavior": CombatUnitScript.AIBehavior.STATIONARY_DEFENSE, "max_hull_hp": 200.0,
		"hull_hp": 30.0, "max_sidewall_hp": 0.0, "can_hyper": false
	})
	engine.add_unit(warspite, Vector2(0.0, 0.0))
	engine.add_unit(anvil, Vector2(4.0, 1.0))

	var pos_before: Vector2 = engine.get_unit_position_lm("anvil")
	engine.step(300.0, 1.0)
	var pos_after: Vector2 = engine.get_unit_position_lm("anvil")
	_check(pos_before.distance_to(pos_after) < 0.0001, "Stationary station did not drift (%.6f lm)" % pos_before.distance_to(pos_after))
	_check(anvil.status == CombatUnitScript.Status.ACTIVE, "Damaged stationary station (15% hull) never disengaged or hypered out")


func _test_roe_and_qship_unmasking(ships: Dictionary) -> void:
	var engine = CombatEngineScript.new(606)
	var spectre = CombatUnitScript.from_ship_data("spectre", ships["rans_spectre_ff"], {
		"is_flagship": true, "iff": CombatUnitScript.IFF.FRIENDLY, "transponder_scanner_range_lm": 4.0
	})
	var qship = CombatUnitScript.from_ship_data("qship", ships["vhn_raider_bc"], {
		"display_name": "Starlight Merchant", "iff": CombatUnitScript.IFF.CIVILIAN,
		"ai_behavior": CombatUnitScript.AIBehavior.BLOCKADE_RUNNER,
		"transponder_spoofed": true, "true_display_name": "VHN Q-Ship Starlight",
		"true_faction_id": "VHN", "surrender_hull_ratio": 0.30, "max_hull_hp": 100.0, "max_sidewall_hp": 0.0
	})
	engine.add_unit(spectre, Vector2(0.0, 0.0))
	engine.add_unit(qship, Vector2(5.0, 0.0))

	var roe_block: Dictionary = engine.order_strike("spectre", "qship")
	_check(not roe_block["ok"], "ROE blocked firing on unverified civilian Q-Ship")

	var far_scan: Dictionary = engine.scan_transponder("spectre", "qship")
	_check(not far_scan["ok"], "Transponder scan rejected outside 4.0 lm range")

	# Move Q-Ship inside 3.0 lm via fresh unit or stepping closer; let's test direct close scanner
	var spectre_close = CombatUnitScript.from_ship_data("spectre_close", ships["rans_spectre_ff"], {
		"iff": CombatUnitScript.IFF.FRIENDLY, "transponder_scanner_range_lm": 4.0
	})
	engine.add_unit(spectre_close, Vector2(2.5, 0.0))
	var close_scan: Dictionary = engine.scan_transponder("spectre_close", "qship")
	_check(close_scan["ok"] and close_scan["unmasked"], "Close-range scan unmasked spoofed Q-Ship")
	_check(qship.iff == CombatUnitScript.IFF.HOSTILE and qship.display_name == "VHN Q-Ship Starlight", "Unmasked Q-Ship flipped to HOSTILE with true identity")

	qship.hull_hp = 25.0
	engine.step(2.0, 1.0)
	_check(qship.status == CombatUnitScript.Status.SURRENDERED, "Crippled Q-Ship surrendered cleanly for boarding")


func _test_light_delay_and_relative_salvos(ships: Dictionary) -> void:
	var engine = CombatEngineScript.new(707)
	var warspite = CombatUnitScript.from_ship_data("warspite", ships["rans_warspite_cl"], {
		"is_flagship": true, "iff": CombatUnitScript.IFF.FRIENDLY, "ai_behavior": CombatUnitScript.AIBehavior.PLAYER_CONTROLLED
	})
	var raider = CombatUnitScript.from_ship_data("raider", ships["vhn_raider_bc"], {
		"iff": CombatUnitScript.IFF.HOSTILE, "ai_behavior": CombatUnitScript.AIBehavior.CONVOY_TRANSIT
	})
	engine.add_unit(warspite, Vector2(0.0, 0.0), Vector2(0.005, 0.0))
	engine.add_unit(raider, Vector2(5.0, 0.0), Vector2(0.0, 0.008))

	engine.step(60.0, 1.0)
	var pic: Dictionary = engine.get_tactical_picture("warspite")
	var raider_track: Dictionary = {}
	for t in pic["units"]:
		if t["unit_id"] == "raider":
			raider_track = t
			break
	_check(raider_track["light_delay_s"] > 250.0, "Hostile at ~5 lm has realistic light delay (%.1fs)" % raider_track["light_delay_s"])
	_check(raider_track["ghost_pos_lm"].distance_to(raider_track["true_pos_lm"]) > 0.01, "Ghost position lags behind true position due to finite c")
	_check(raider_track["uncertainty_lm"] > 0.0, "Predictive cone uncertainty radius is non-zero (%.3f lm)" % raider_track["uncertainty_lm"])

	# Fire salvo while flagship accelerates (after rolling PORT to unmask broadside) and verify relative salvo target matches raider true_pos_lm
	engine.order_aspect("warspite", CombatUnitScript.Aspect.PORT)
	var strike: Dictionary = engine.order_strike("warspite", "raider")
	engine.order_waypoint("warspite", Vector2(2.0, 3.0))
	engine.step(30.0, 1.0)
	var pic2: Dictionary = engine.get_tactical_picture("warspite")
	_check(pic2["salvos"].size() == 1, "Active salvo appears in tactical picture")
	var st: Dictionary = pic2["salvos"][0]
	var r2: Dictionary = {}
	for t in pic2["units"]:
		if t["unit_id"] == "raider":
			r2 = t
			break
	_check(st["target_lm"].distance_to(r2["true_pos_lm"]) < 0.02, "Live relative salvo target_lm tracks moving target accurately without drift")


func _test_escort_formation_keeping(ships: Dictionary) -> void:
	var engine = CombatEngineScript.new(808)
	var warspite = CombatUnitScript.from_ship_data("warspite", ships["rans_warspite_cl"], {
		"is_flagship": true, "iff": CombatUnitScript.IFF.FRIENDLY, "ai_behavior": CombatUnitScript.AIBehavior.PLAYER_CONTROLLED
	})
	var spitfire = CombatUnitScript.from_ship_data("spitfire", ships["rans_destroyer"], {
		"iff": CombatUnitScript.IFF.FRIENDLY, "ai_behavior": CombatUnitScript.AIBehavior.FORMATION_ESCORT,
		"follow_leader_id": "warspite", "formation_offset_lm": Vector2(-0.25, 0.25)
	})
	engine.add_unit(warspite, Vector2(0.0, 0.0))
	engine.add_unit(spitfire, Vector2(-0.25, 0.25))

	engine.order_waypoint("warspite", Vector2(3.0, 1.5))
	engine.step(1200.0, 1.0)

	var wp_pos: Vector2 = engine.get_unit_position_lm("warspite")
	var sp_pos: Vector2 = engine.get_unit_position_lm("spitfire")
	var expected_sp: Vector2 = wp_pos + Vector2(-0.25, 0.25)
	var form_err: float = sp_pos.distance_to(expected_sp)
	_check(wp_pos.length() > 0.12, "Flagship flew toward waypoint under realistic 430G thrust (moved %.2f lm)" % wp_pos.length())
	_check(form_err < 0.05, "Escort automatically held formation with flagship (err %.4f lm)" % form_err)


func _test_grav_drive_stealth_and_spinup(ships: Dictionary) -> void:
	var engine = CombatEngineScript.new(909)
	var warspite = CombatUnitScript.from_ship_data("warspite", ships["rans_warspite_cl"], {
		"is_flagship": true, "iff": CombatUnitScript.IFF.FRIENDLY, "ai_behavior": CombatUnitScript.AIBehavior.PLAYER_CONTROLLED
	})
	var lurker = CombatUnitScript.from_ship_data("lurker", ships["vhn_raider_bc"], {
		"display_name": "Unflagged Raider BC-1", "iff": CombatUnitScript.IFF.HOSTILE,
		"ai_behavior": CombatUnitScript.AIBehavior.RAIDER_CRUISER,
		"drive_state": CombatUnitScript.DriveState.OFFLINE,
		"wedge_spinup_seconds": 60.0,
		"ai_wake_range_lm": 0.0
	})
	engine.add_unit(warspite, Vector2(0.0, 0.0))
	engine.add_unit(lurker, Vector2(4.0, 0.0))

	# 1. With grav-drive OFFLINE and passive sensors, ship is invisible and sidewalls are down
	engine.step(5.0, 1.0)
	_check(not lurker.visible_on_sensors, "Dark ship (drive OFFLINE, passive sensors) stays invisible at 4.0 lm")
	_check(is_equal_approx(lurker.port_sidewall_hp, 0.0) and is_equal_approx(lurker.starboard_sidewall_hp, 0.0), "Sidewalls remain offline while grav-drive is down")

	# 2. Powering up drive immediately spikes on gravitic sensors, but takes wedge_spinup_seconds before thrust/sidewalls come online
	engine.power_up_drive("lurker")
	_check(lurker.drive_state == CombatUnitScript.DriveState.SPINNING_UP, "power_up_drive transitions unit to SPINNING_UP")
	_check(lurker.visible_on_sensors, "Gravitic wedge spin-up immediately reveals ship on passive sensors")
	engine.step(30.0, 1.0)
	var st_mid: Dictionary = engine.get_unit_state("lurker")
	var acc_mid: PackedFloat64Array = st_mid["acceleration"]
	_check(lurker.drive_state == CombatUnitScript.DriveState.SPINNING_UP and is_equal_approx(lurker.port_sidewall_hp, 0.0), "Mid spin-up: sidewalls still offline during vulnerability window")
	_check(is_equal_approx(acc_mid[0], 0.0) and is_equal_approx(acc_mid[1], 0.0), "Mid spin-up: ship cannot accelerate until wedge is online")

	# 3. Once wedge_spinup_seconds elapses, drive & sidewalls come fully online
	engine.step(35.0, 1.0)
	_check(lurker.drive_state == CombatUnitScript.DriveState.ONLINE and lurker.port_sidewall_hp > 0.0, "After spin-up timer, grav-drive & sidewalls come ONLINE automatically")

	# 4. Minimum CM intercept range (0.45 lm deadzone)
	var eng_cm = CombatEngineScript.new(910)
	var wp_cm = CombatUnitScript.from_ship_data("warspite", ships["rans_warspite_cl"], {
		"is_flagship": true, "iff": CombatUnitScript.IFF.FRIENDLY, "cm_tubes": 4, "cm_salvos_max": 4
	})
	var close_raider = CombatUnitScript.from_ship_data("close_raider", ships["vhn_raider_dd"], {
		"iff": CombatUnitScript.IFF.HOSTILE, "ai_behavior": CombatUnitScript.AIBehavior.CONVOY_TRANSIT
	})
	eng_cm.add_unit(wp_cm, Vector2(0.0, 0.0))
	eng_cm.add_unit(close_raider, Vector2(0.30, 0.0))
	var close_strike: Dictionary = eng_cm.order_strike("close_raider", "warspite")
	var cm_blocked: Dictionary = eng_cm.order_counter_missile("warspite", close_strike["salvo"].salvo_id)
	_check(not cm_blocked["ok"] and str(cm_blocked.get("reason", "")).contains("0.45"), "CM launch rejected inside 0.45 lm minimum arming/lock range")

	# 5. Firing missiles while running dark immediately exposes launcher to enemy sensors (closes dark-fire loophole)
	var eng_flare = CombatEngineScript.new(911)
	var dark_wp = CombatUnitScript.from_ship_data("warspite", ships["rans_warspite_cl"], {
		"is_flagship": true, "iff": CombatUnitScript.IFF.FRIENDLY,
		"drive_state": CombatUnitScript.DriveState.OFFLINE
	})
	var picket = CombatUnitScript.from_ship_data("picket", ships["vhn_raider_dd"], {
		"iff": CombatUnitScript.IFF.HOSTILE, "ai_behavior": CombatUnitScript.AIBehavior.PICKET_DESTROYER
	})
	eng_flare.add_unit(dark_wp, Vector2(0.0, 0.0))
	eng_flare.add_unit(picket, Vector2(3.5, 0.0))
	_check(not eng_flare.is_detected_by_iff(dark_wp, CombatUnitScript.IFF.HOSTILE), "Dark flagship is undetected by picket before firing")
	eng_flare.order_aspect("warspite", CombatUnitScript.Aspect.PORT)
	eng_flare.order_strike("warspite", "picket")
	_check(eng_flare.is_detected_by_iff(dark_wp, CombatUnitScript.IFF.HOSTILE), "Firing missiles while dark immediately exposes launcher via weapon flare")
