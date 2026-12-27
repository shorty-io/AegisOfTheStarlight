extends SceneTree

const CampaignStateRef = preload("res://scripts/campaign_state.gd")
const ShipDataRef = preload("res://scripts/resources/ship_data.gd")
const MissileDataRef = preload("res://scripts/resources/missile_data.gd")
const NavalIntelDBRef = preload("res://scripts/resources/naval_intel_db.gd")
const NavalIntelModalRef = preload("res://scripts/naval_intel_modal.gd")
const SectorMapViewRef = preload("res://scripts/sector_map_view.gd")

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)


func _initialize() -> void:
	_test_intel_tiers_and_rules()
	_test_metric_resolution_and_art()
	_test_modal_and_sector_map_instantiation()

	if _failures.is_empty():
		print("PASS: NavalIntelDB 4-tier rules, Marine boarding persistence, concept art, and SectorMap/Modal UI verified.")
		quit(0)
	else:
		print("FAILED %d naval intel checks." % _failures.size())
		quit(1)


func _test_intel_tiers_and_rules() -> void:
	var ships: Dictionary = ShipDataRef.create_catalog()
	var weapons: Dictionary = MissileDataRef.create_catalog()

	var camp = CampaignStateRef.new()
	camp.save_enabled = false

	# 1. Own faction (RANS) confirmed except classified prototype Glaive
	var warspite_intel: Dictionary = NavalIntelDBRef.get_ship_intel(ships["rans_warspite_cl"], camp)
	_assert(warspite_intel["tier"] == NavalIntelDBRef.Tier.CONFIRMED, "RANS Warspite should be CONFIRMED")

	var glaive_intel_start: Dictionary = NavalIntelDBRef.get_weapon_intel(weapons["rans_glaive"], camp)
	_assert(glaive_intel_start["tier"] == NavalIntelDBRef.Tier.UNCONFIRMED, "RANS Glaive should be UNCONFIRMED at campaign start")
	_assert(bool(glaive_intel_start["classified_title"]), "RANS Glaive should be classified at campaign start")

	# 2. Friendly faction (CSDF) confirmed, USFN explicitly NOT friendly (not CONFIRMED)
	var csdf_intel: Dictionary = NavalIntelDBRef.get_weapon_intel(weapons["csdf_claymore"], camp)
	_assert(csdf_intel["tier"] == NavalIntelDBRef.Tier.CONFIRMED, "Friendly CSDF Claymore should be CONFIRMED")

	var usfn_intel: Dictionary = NavalIntelDBRef.get_weapon_intel(weapons["usfn_aegis_xii"], camp)
	_assert(usfn_intel["tier"] != NavalIntelDBRef.Tier.CONFIRMED, "USFN must NOT be auto-CONFIRMED as friendly")
	_assert(usfn_intel["tier"] == NavalIntelDBRef.Tier.ESTIMATED, "USFN Aegis-XII should be ESTIMATED")

	# USFN ships (added for Mission 05) must start at ESTIMATED, never auto-CONFIRMED
	for usfn_key in ["usfn_patrol_cruiser", "usfn_destroyer", "usfn_fast_picket"]:
		_assert(ships.has(usfn_key), "ShipData catalog must include " + usfn_key)
		var ui: Dictionary = NavalIntelDBRef.get_ship_intel(ships[usfn_key], camp)
		_assert(ui["tier"] == NavalIntelDBRef.Tier.ESTIMATED, "%s should start at ESTIMATED, not CONFIRMED" % usfn_key)

	# 3. Neutral & Hostile not CONFIRMED at start
	var ksdf_intel: Dictionary = NavalIntelDBRef.get_ship_intel(ships["ksdf_corvette"], camp)
	_assert(ksdf_intel["tier"] == NavalIntelDBRef.Tier.PARTIAL, "KSDF Corvette should be PARTIAL")

	var tyrant_start: Dictionary = NavalIntelDBRef.get_ship_intel(ships["vhn_tyrant_bb"], camp)
	_assert(tyrant_start["tier"] == NavalIntelDBRef.Tier.UNCONFIRMED, "VHN Tyrant should be UNCONFIRMED at start")

	var ashari_start: Dictionary = NavalIntelDBRef.get_weapon_intel(weapons["ashari_viper"], camp)
	_assert(ashari_start["tier"] == NavalIntelDBRef.Tier.UNCONFIRMED, "Ashari Viper should be UNCONFIRMED at start")

	# 4. Mission 01 intel capture confirms Raider DD/BC & Iron Pike
	camp.record_mission_01_result("VICTORY", true, 120.0)
	var raider_bc_post: Dictionary = NavalIntelDBRef.get_ship_intel(ships["vhn_raider_bc"], camp)
	_assert(raider_bc_post["tier"] == NavalIntelDBRef.Tier.CONFIRMED, "VHN Raider BC should be CONFIRMED after M01 intel capture")
	var pike_post: Dictionary = NavalIntelDBRef.get_weapon_intel(weapons["vhn_iron_pike"], camp)
	_assert(pike_post["tier"] == NavalIntelDBRef.Tier.CONFIRMED, "VHN Iron Pike should be CONFIRMED after M01 intel capture")

	# 5. Veridian event unlocks Glaive (CONFIRMED) & promotes Scythe to ESTIMATED (not CONFIRMED)
	camp.mark_veridian_event_seen()
	var glaive_act2: Dictionary = NavalIntelDBRef.get_weapon_intel(weapons["rans_glaive"], camp)
	_assert(glaive_act2["tier"] == NavalIntelDBRef.Tier.CONFIRMED, "RANS Glaive should be CONFIRMED after Veridian event")
	var scythe_act2: Dictionary = NavalIntelDBRef.get_weapon_intel(weapons["vhn_scythe"], camp)
	_assert(scythe_act2["tier"] == NavalIntelDBRef.Tier.ESTIMATED, "VHN Scythe should be ESTIMATED after Veridian event")

	# 6. Marine boarding promotes any ship/weapon to CONFIRMED and persists across save/load
	camp.record_boarded_intel("vhn_tyrant_bb", "vhn_scythe")
	var camp_reloaded = CampaignStateRef.new()
	camp_reloaded.save_enabled = false
	camp_reloaded.from_dict(camp.to_dict())
	_assert(camp_reloaded.has_boarded_ship("vhn_tyrant_bb"), "Reloaded campaign should preserve boarded_ship_ids")
	_assert(camp_reloaded.has_boarded_weapon("vhn_scythe"), "Reloaded campaign should preserve boarded_weapon_ids")

	var tyrant_boarded: Dictionary = NavalIntelDBRef.get_ship_intel(ships["vhn_tyrant_bb"], camp_reloaded)
	_assert(tyrant_boarded["tier"] == NavalIntelDBRef.Tier.CONFIRMED, "Boarded VHN Tyrant should be CONFIRMED")
	var scythe_boarded: Dictionary = NavalIntelDBRef.get_weapon_intel(weapons["vhn_scythe"], camp_reloaded)
	_assert(scythe_boarded["tier"] == NavalIntelDBRef.Tier.CONFIRMED, "Boarded VHN Scythe should be CONFIRMED")

	# 7. Mission 05 promotes USFN ships from ESTIMATED -> PARTIAL (still not CONFIRMED unless boarded)
	camp_reloaded.record_mission_05_result("VICTORY", true, false, 3, 450.0)
	for usfn_key in ["usfn_patrol_cruiser", "usfn_destroyer", "usfn_fast_picket"]:
		var u_m05: Dictionary = NavalIntelDBRef.get_ship_intel(ships[usfn_key], camp_reloaded)
		_assert(u_m05["tier"] == NavalIntelDBRef.Tier.PARTIAL, "%s should promote to PARTIAL after M05" % usfn_key)
	camp_reloaded.record_boarded_intel("usfn_patrol_cruiser", "")
	var u_boarded: Dictionary = NavalIntelDBRef.get_ship_intel(ships["usfn_patrol_cruiser"], camp_reloaded)
	_assert(u_boarded["tier"] == NavalIntelDBRef.Tier.CONFIRMED, "Boarded USFN Patrol Cruiser should be CONFIRMED")


func _test_metric_resolution_and_art() -> void:
	# UNCONFIRMED -> "???"
	var unk: Dictionary = NavalIntelDBRef.resolve_metric("vhn_tyrant_bb", NavalIntelDBRef.Tier.UNCONFIRMED, "max_hull_hp", 320.0, "320 HP", true, false)
	_assert(unk["text"] == "???" and unk["raw"] == null, "UNCONFIRMED metric must resolve to ???")

	# ESTIMATED -> ~range if available, else ???
	var est_known: Dictionary = NavalIntelDBRef.resolve_metric("vhn_scythe", NavalIntelDBRef.Tier.ESTIMATED, "max_range_lm", 9.4, "9.4 lm", true, true)
	_assert(str(est_known["text"]).begins_with("~"), "ESTIMATED Scythe range should show approximate range")
	var est_missing: Dictionary = NavalIntelDBRef.resolve_metric("vhn_scythe", NavalIntelDBRef.Tier.ESTIMATED, "tracking_eccm", 0.72, "72%", false, true)
	_assert(est_missing["text"] == "???", "Unestimated metric in ESTIMATED tier must resolve to ???")

	# PARTIAL -> observable shown, internal "???"
	var part_obs: Dictionary = NavalIntelDBRef.resolve_metric("ksdf_corvette", NavalIntelDBRef.Tier.PARTIAL, "max_acceleration_g", 600.0, "600 G", true, false)
	_assert(part_obs["text"] == "600 G", "PARTIAL observable metric should show value")
	var part_int: Dictionary = NavalIntelDBRef.resolve_metric("ksdf_corvette", NavalIntelDBRef.Tier.PARTIAL, "armor_rating", 0.18, "18%", false, false)
	_assert(part_int["text"] == "???", "PARTIAL internal metric must resolve to ???")

	# Concept art loading for mapped entries
	_assert(NavalIntelDBRef.get_concept_texture("rans_warspite_cl", false) != null, "Warspite concept artwork should load")
	_assert(NavalIntelDBRef.get_concept_texture("vhn_hammerfall_bc", false) != null, "Hammerfall concept artwork should load")
	_assert(NavalIntelDBRef.get_concept_texture("rans_glaive", true) != null, "Glaive concept artwork should load")
	_assert(NavalIntelDBRef.get_concept_texture("vhn_scythe", true) != null, "Scythe concept artwork should load")
	_assert(NavalIntelDBRef.get_concept_texture("usfn_patrol_cruiser", false) != null, "USFN Patrol Cruiser concept artwork should load")
	_assert(NavalIntelDBRef.get_concept_texture("usfn_destroyer", false) != null, "USFN Destroyer concept artwork should load")
	_assert(NavalIntelDBRef.get_concept_texture("usfn_fast_picket", false) != null, "USFN Fast Picket concept artwork should load")


func _test_modal_and_sector_map_instantiation() -> void:
	var modal: Control = NavalIntelModalRef.new()
	root.add_child(modal)
	modal.open_for_faction("VHN", "ships")
	modal.open_for_faction("USFN", "weapons")
	modal.queue_free()

	var smap: Control = SectorMapViewRef.new()
	root.add_child(smap)
	smap.queue_free()
