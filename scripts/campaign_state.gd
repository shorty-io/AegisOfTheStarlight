extends Node

signal campaign_updated

const CommanderProfileRef = preload("res://scripts/resources/commander_profile.gd")

const SAVE_PATH: String = "user://campaign_save.json"

var save_enabled: bool = true
var has_saved_campaign: bool = false
var has_commander_profile: bool = false
var commander_profile: Resource = null
var active_mission_id: String = "mission_01"
var completed_missions: Dictionary = {}
var unlocked_missions: Array[String] = ["mission_01"]
var m01_intel_captured: bool = false
var vaelor_unmasked: bool = false
var ew_bonus_vs_vaelor: float = 0.0
var m02b_escaped_warning: bool = false
var m02a_depot_intact: bool = false
var m02a_hammerfall_intact: bool = true
var m03_glaive_salvo_allocation: int = 6
var m03_bastion_survived: bool = false
var m03_glaive_validated: bool = false
var m04_freighters_saved: int = 0
var m05_picket_escaped: bool = false
var m05_false_flag_proven: bool = false
var m06_mercury_arrived: bool = false
var m06_tender_neutralized: bool = false
var m06_tender_boarded: bool = false
var m07_raiders_neutralized: int = 0
var m07_heavy_retribution: bool = false
var m08_sovereign_survived: bool = false
var m08_tf144_losses: int = 0
var m09_station_captured: bool = false
var m09_lhas_survived: int = 0
var war_economy_active: bool = false
var cinder_liberated: bool = false
var veridian_event_pending: bool = false
var veridian_event_seen: bool = false
var concordia_event_pending: bool = false
var concordia_event_seen: bool = false
var cinder_event_pending: bool = false
var cinder_event_seen: bool = false
var dauntless_event_pending: bool = false
var dauntless_event_seen: bool = false
var flagship_ship_id: String = "rans_warspite_cl"
var faction_modifiers: Dictionary = {}
var boarded_ship_ids: Array[String] = []
var boarded_weapon_ids: Array[String] = []
var campaign_log: Array[String] = []

const MISSION_CATALOG: Dictionary = {
	"mission_01": {
		"id": "mission_01",
		"title": "MISSION 01: DIPLOMATIC IMMUNITY",
		"system_id": "caledon",
		"branch_label": "ACT I — OPENING",
		"summary": "Escort Envoy Elena Rostova aboard RANS Warspite into Caledon Prime parking orbit to sign a covert Mutual Defense Accord.",
		"scene_path": "res://scenes/bridge_ui.tscn",
		"playable": true
	},
	"mission_02a": {
		"id": "mission_02a",
		"title": "MISSION 02A: OPERATION STARFALL",
		"system_id": "tarsis_reach",
		"branch_label": "BRANCH A — UNMASKED (INTEL CAPTURED)",
		"summary": "Deep-strike stealth raid on Vaelor Depot 09 (Anvil Station) in Tarsis Reach. Reinforced with RANS Spectre (FF-19) and Warspite Missile Pods.",
		"scene_path": "res://scenes/bridge_ui.tscn",
		"playable": true
	},
	"mission_02b": {
		"id": "mission_02b",
		"title": "MISSION 02B: GHOST TRAIL",
		"system_id": "new_geneva",
		"branch_label": "BRANCH B — BLIND SPOT (NO INTEL)",
		"summary": "Convoy interdiction & transponder recon in New Geneva. Unmask the disguised Vaelor blockade runner without provoking neutral Kagura (KSDF) escorts.",
		"scene_path": "res://scenes/bridge_ui.tscn",
		"playable": true
	},
	"story_veridian": {
		"id": "story_veridian",
		"title": "STORY EVENT: FALL OF THE ARMISTICE LINE",
		"system_id": "veridian",
		"branch_label": "ACT II OPENING — RNI TACTICAL PLAYBACK",
		"summary": "Replay the RNI tactical reconstruction of the Vaelor Hegemony's two-front mid-system invasion of Veridian, the standoff Scythe missile shock, and the LHA occupation of Linden.",
		"scene_path": "res://scenes/story_event_veridian.tscn",
		"playable": true,
		"is_story_event": true
	},
	"mission_03": {
		"id": "mission_03",
		"title": "MISSION 03: OPERATION GLAIVE",
		"system_id": "vespera",
		"branch_label": "ACT II — PROTOTYPE GLAIVE TRIAL",
		"summary": "Infiltrate Veridian via hyperspace with the reinforced Vespera taskforce (2 CL/BC + 4 DD, prototype 2-stage Glaives). Destroy the Hegemony jump-gate fortress construction and hyper out before main fleet elements intercept.",
		"scene_path": "res://scenes/bridge_ui.tscn",
		"playable": true
	},
	"mission_04": {
		"id": "mission_04",
		"title": "MISSION 04: OPERATION LIFELINE",
		"system_id": "caledon",
		"branch_label": "ACT II — CALEDON ELECTRONICS CONVOY ESCORT",
		"summary": "Escort 6 Caledon electronics freighters through New Geneva (Caledon Jump Gate to Vespera Jump Gate) with Glaive-equipped Task Force 14.2. Intercept hidden Hegemony Scythe raiders to keep Alcyone's Glaive factories supplied.",
		"scene_path": "res://scenes/bridge_ui.tscn",
		"playable": true
	},
	"mission_05": {
		"id": "mission_05",
		"title": "MISSION 05: SOVEREIGN WITNESS",
		"system_id": "new_geneva",
		"branch_label": "ACT II — USFN FACT-FINDING DELEGATION RESCUE",
		"summary": "Police the New Geneva transit corridor as a United Star Federation fact-finding force travels from Concordia toward Veridian. Intercept anonymous false-flag raiders and ensure the USFN Investigator Picket escapes to hyper.",
		"scene_path": "res://scenes/bridge_ui.tscn",
		"playable": true
	},
	"story_concordia": {
		"id": "story_concordia",
		"title": "STORY EVENT: THE CONCORDIA HEARING",
		"system_id": "concordia",
		"branch_label": "ACT II FALLOUT — USF INTERSTELLAR ASSEMBLY",
		"summary": "Replay the emergency United Star Federation Council hearing on the New Geneva incident: testimony from Alcyone Ambassador Elena Rostova, Vaelor Legate Damien Korr's counter-accusation, and the Council's sanctions vote.",
		"scene_path": "res://scenes/story_event_concordia.tscn",
		"playable": true,
		"is_story_event": true
	},
	"mission_06": {
		"id": "mission_06",
		"title": "MISSION 06: TWILIGHT ENVOY",
		"system_id": "cinder",
		"branch_label": "ACT II — CINDER ALLIANCE ESCORT & LAC SWARM",
		"summary": "Escort unarmed diplomatic picket RANS Mercury into Cinder I (Ashfall) orbit with Glaive-armed Task Force 14.2 (Warspite, Spitfire, Gallant). Survive Brotherhood of Ashfall LAC swarms inside Cinder's 4.6 lm hyper-limit and neutralize the Brotherhood LAC Tender BNS Furnace Queen.",
		"scene_path": "res://scenes/bridge_ui.tscn",
		"playable": true
	},
	"story_cinder": {
		"id": "story_cinder",
		"title": "STORY EVENT: THE COUP OF ASHFALL",
		"system_id": "cinder",
		"branch_label": "ACT II CRISIS — RNI TACTICAL PLAYBACK & SUBSPACE INTERCEPTS",
		"summary": "Replay the RNI reconstruction of the Brotherhood of Ashfall coup in Cinder, the Hegemony fleet's sudden invasion inside the 4.6 lm hyper-limit, the installation of a Vaelor puppet regime, and the Mutual Defense Clause crisis facing Alcyone and Caledon.",
		"scene_path": "res://scenes/story_event_cinder.tscn",
		"playable": true,
		"is_story_event": true
	},
	"mission_07": {
		"id": "mission_07",
		"title": "MISSION 07: BROKEN FORGE",
		"system_id": "vespera",
		"branch_label": "ACT II CRISIS — VESPERA INDUSTRIAL DEFENSE & PURSUIT",
		"summary": "Patrol Vespera's Barrow's Drift jump gate with Glaive-armed Task Force 14.2 (Warspite, Valiant, Spitfire, Gallant, Halcyon) while Vaelor's ballistic deep-strike raiders slip in dark to shatter Aurelia's orbital factories. Intercept and punish the retreating raiders before they reach the 9.2 lm hyper-limit.",
		"scene_path": "res://scenes/bridge_ui.tscn",
		"playable": true
	},
	"mission_08": {
		"id": "mission_08",
		"title": "MISSION 08: THE DEFENSE OF NEW GENEVA",
		"system_id": "new_geneva",
		"branch_label": "ACT II CLIMAX — JOINT TASK FORCE FLEET DEFENSE",
		"summary": "Alcyone Intelligence intercepted Vaelor's plan to seize New Geneva and starve the Republic into a truce. Coordinate both Task Force 14.2 (Glaive-armed) and Starlance-armed sister Task Force 14.4 (RANS Sovereign) along the Veridian hyper-boundary to defeat a two-pronged invasion and destroy Vaelor's Dominion assault transports before they reach New Geneva II.",
		"scene_path": "res://scenes/bridge_ui.tscn",
		"playable": true
	},
	"story_dauntless": {
		"id": "story_dauntless",
		"title": "STORY EVENT: COMMISSIONING OF RANS DAUNTLESS",
		"system_id": "alcyone",
		"branch_label": "ACT III PRELUDE — PROMOTION & PROJECT MIRAGE REVEAL",
		"summary": "Highgate Fleet Yards commissions the Republic's first next-generation Dauntless-class fast battlecruiser (BC-22) with 12-tube broadsides and 480 G drives. Accept promotion to Commodore and review Dr. Lindqvist's new RANS-EW Mirage ghost-replication decoy missile.",
		"scene_path": "res://scenes/story_event_dauntless.tscn",
		"playable": true,
		"is_story_event": true
	},
	"mission_09": {
		"id": "mission_09",
		"title": "MISSION 09: OPERATION PHOENIX",
		"system_id": "cinder",
		"branch_label": "ACT III OPENING — THREE-PRONGED MARINE ASSAULT ON ASHFALL",
		"summary": "Following Alcyone's formal declaration of war and Parliament's War Economy mobilization, lead Fast Intervention Group TF 14.2 aboard RANS Dauntless (Glaives + Mirage EW decoys) from the West while Maj. Gen. Elena Morales's Marine Landing Ship Carriers (TF 16.1 North & TF 16.2 South) converge on Cinder I (Ashfall). Silence and board ODP Caldera Watch, crush Vaelor's counterattack, and cover the Marine orbital drop.",
		"scene_path": "res://scenes/bridge_ui.tscn",
		"playable": true
	}
}


func _ready() -> void:
	commander_profile = CommanderProfileRef.from_preset(0)
	if DisplayServer.get_name().to_lower().contains("headless"):
		save_enabled = false
		return
	load_campaign()


func get_commander() -> Resource:
	if commander_profile == null:
		commander_profile = CommanderProfileRef.from_preset(0)
	return commander_profile


func set_commander_profile(profile: Resource, reset_progress: bool = false) -> void:
	if reset_progress:
		active_mission_id = "mission_01"
		completed_missions.clear()
		unlocked_missions = ["mission_01"]
		m01_intel_captured = false
		vaelor_unmasked = false
		ew_bonus_vs_vaelor = 0.0
		m02b_escaped_warning = false
		m02a_depot_intact = false
		m02a_hammerfall_intact = true
		m03_glaive_salvo_allocation = 6
		m03_bastion_survived = false
		m03_glaive_validated = false
		m04_freighters_saved = 0
		m05_picket_escaped = false
		m05_false_flag_proven = false
		m06_mercury_arrived = false
		m06_tender_neutralized = false
		m06_tender_boarded = false
		m07_raiders_neutralized = 0
		m07_heavy_retribution = false
		m08_sovereign_survived = false
		m08_tf144_losses = 0
		m09_station_captured = false
		m09_lhas_survived = 0
		war_economy_active = false
		cinder_liberated = false
		veridian_event_pending = false
		veridian_event_seen = false
		concordia_event_pending = false
		concordia_event_seen = false
		cinder_event_pending = false
		cinder_event_seen = false
		dauntless_event_pending = false
		dauntless_event_seen = false
		flagship_ship_id = "rans_warspite_cl"
		faction_modifiers.clear()
		boarded_ship_ids.clear()
		boarded_weapon_ids.clear()
		campaign_log.clear()
	commander_profile = profile if profile != null else CommanderProfileRef.from_preset(0)
	has_commander_profile = true
	has_saved_campaign = true
	var will_bonus: int = int(commander_profile.get_starting_political_will()) if commander_profile.has_method("get_starting_political_will") else 0
	if reset_progress and will_bonus != 0:
		set_faction_modifier("RANS", "political_will", will_bonus)
	if reset_progress:
		_add_log("%s (%s) assumed command of Task Group 14.2 aboard RANS Warspite." % [
			commander_profile.get_full_title(),
			commander_profile.get_style_title()
		])
	save_campaign()
	campaign_updated.emit()


func get_mission_definition(mission_id: String) -> Dictionary:
	return MISSION_CATALOG.get(mission_id, {})


const ACT1_BRANCH_MISSIONS: Array[String] = ["mission_02a", "mission_02b"]


func get_missions_for_system(system_id: String) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var seen_ids: Dictionary = {}
	# Prioritize the currently active mission if it lives on this system (e.g. mission_03 over story_veridian on Veridian)
	if unlocked_missions.has(active_mission_id):
		var active_def: Dictionary = MISSION_CATALOG.get(active_mission_id, {})
		if active_def.get("system_id", "") == system_id:
			results.append(active_def)
			seen_ids[active_mission_id] = true
	# Include remaining unlocked missions on this system, most recently unlocked first
	for i in range(unlocked_missions.size() - 1, -1, -1):
		var mid: String = unlocked_missions[i]
		if seen_ids.has(mid):
			continue
		var mdef: Dictionary = MISSION_CATALOG.get(mid, {})
		if mdef.get("system_id", "") == system_id:
			results.append(mdef)
			seen_ids[mid] = true
	# Once Mission 01 is cleared, the road not taken stays replayable as an ALTERNATE BRANCH (no campaign effect)
	if completed_missions.has("mission_01"):
		for alt_id in ACT1_BRANCH_MISSIONS:
			if seen_ids.has(alt_id):
				continue
			var alt_def: Dictionary = MISSION_CATALOG.get(alt_id, {})
			if alt_def.get("system_id", "") == system_id and not unlocked_missions.has(alt_id):
				var alt_copy: Dictionary = alt_def.duplicate(true)
				alt_copy["alternate"] = true
				alt_copy["branch_label"] = str(alt_def.get("branch_label", "")) + "  ·  ALTERNATE BRANCH REPLAY (NO CAMPAIGN EFFECT)"
				results.append(alt_copy)
				seen_ids[alt_id] = true
	return results


func get_mission_for_system(system_id: String) -> Dictionary:
	var missions: Array[Dictionary] = get_missions_for_system(system_id)
	return missions[0] if not missions.is_empty() else {}


func is_alternate_branch(mission_id: String) -> bool:
	return ACT1_BRANCH_MISSIONS.has(mission_id) and not unlocked_missions.has(mission_id)


func is_mission_unlocked(mission_id: String) -> bool:
	return unlocked_missions.has(mission_id)


func is_mission_completed(mission_id: String) -> bool:
	return completed_missions.has(mission_id)


func get_active_mission_system_id() -> String:
	var mdef: Dictionary = get_mission_definition(active_mission_id)
	return mdef.get("system_id", "caledon")


func add_faction_modifier(faction_id: String, stat_key: String, delta: int) -> void:
	if not faction_modifiers.has(faction_id):
		faction_modifiers[faction_id] = {}
	var fmods: Dictionary = faction_modifiers[faction_id]
	fmods[stat_key] = int(fmods.get(stat_key, 0)) + delta
	if fmods[stat_key] == 0:
		fmods.erase(stat_key)


func set_faction_modifier(faction_id: String, stat_key: String, value: int) -> void:
	if not faction_modifiers.has(faction_id):
		faction_modifiers[faction_id] = {}
	var fmods: Dictionary = faction_modifiers[faction_id]
	if value == 0:
		fmods.erase(stat_key)
	else:
		fmods[stat_key] = value


func apply_modifiers_to_factions(factions: Dictionary) -> void:
	for fid in factions:
		var fac = factions[fid]
		if fac == null:
			continue
		var mods: Dictionary = faction_modifiers.get(fid, {})
		fac.story_modifiers = mods.duplicate()


func record_boarded_intel(ship_id: String, primary_missile_id: String = "", counter_missile_id: String = "") -> void:
	var changed: bool = false
	if not ship_id.is_empty() and not boarded_ship_ids.has(ship_id):
		boarded_ship_ids.append(ship_id)
		changed = true
	if not primary_missile_id.is_empty() and not boarded_weapon_ids.has(primary_missile_id):
		boarded_weapon_ids.append(primary_missile_id)
		changed = true
	if not counter_missile_id.is_empty() and not boarded_weapon_ids.has(counter_missile_id):
		boarded_weapon_ids.append(counter_missile_id)
		changed = true
	if changed:
		save_campaign()
		campaign_updated.emit()


func has_boarded_ship(ship_id: String) -> bool:
	return boarded_ship_ids.has(ship_id)


func has_boarded_weapon(weapon_id: String) -> bool:
	return boarded_weapon_ids.has(weapon_id)


func record_mission_01_result(outcome: String, intel_captured: bool, sim_time_seconds: float = 0.0) -> void:
	if outcome != "VICTORY" and outcome != "ESCAPED":
		return
	completed_missions["mission_01"] = {
		"outcome": outcome,
		"intel_captured": intel_captured,
		"sim_time_seconds": sim_time_seconds
	}
	# Recalculate Mission 01 story-tree branch cleanly (idempotent if replayed!)
	m01_intel_captured = (outcome == "VICTORY" and intel_captured)
	vaelor_unmasked = m01_intel_captured
	ew_bonus_vs_vaelor = 0.10 if m01_intel_captured else 0.0

	if m01_intel_captured:
		set_faction_modifier("RANS", "sensor_ew", 1)
		set_faction_modifier("CSDF", "political_will", 1)
		_unlock_mission("mission_02a")
		_unlock_mission("mission_02b") # Alternate branch stays replayable from the Sector Map
		active_mission_id = "mission_02a"
		_add_log("M01 VICTORY (INTEL): Vaelor Hegemony unmasked via Marine boarding! +1 RANS Sensor/EW, +1 CSDF Political Will. Unlocked Operation Starfall (Tarsis Reach).")
	else:
		set_faction_modifier("RANS", "sensor_ew", 0)
		set_faction_modifier("CSDF", "political_will", 1 if outcome == "VICTORY" else 0)
		_unlock_mission("mission_02b")
		_unlock_mission("mission_02a") # Alternate branch stays replayable from the Sector Map
		active_mission_id = "mission_02b"
		var tag: String = "M01 VICTORY (NO INTEL)" if outcome == "VICTORY" else "M01 ESCAPED"
		_add_log("%s: Raiders remain unidentified. Unlocked Ghost Trail recon in New Geneva." % tag)

	save_campaign()
	campaign_updated.emit()


func record_mission_02a_result(
	outcome: String,
	anvil_destroyed: bool,
	hammerfall_crippled: bool = false,
	sim_time_seconds: float = 0.0
) -> void:
	if outcome != "VICTORY" and outcome != "ESCAPED":
		return
	if is_alternate_branch("mission_02a"):
		_add_log("M02A ALTERNATE BRANCH REPLAY (%s) — campaign progression unchanged." % outcome)
		save_campaign()
		campaign_updated.emit()
		return
	completed_missions["mission_02a"] = {
		"outcome": outcome,
		"anvil_destroyed": anvil_destroyed,
		"hammerfall_crippled": hammerfall_crippled,
		"sim_time_seconds": sim_time_seconds
	}
	if outcome == "VICTORY" and anvil_destroyed:
		# GDD §8.1: Destroying Anvil Station inflicts -2 Industry and -1 Economy on Vaelor Hegemony
		m02a_depot_intact = false
		m02a_hammerfall_intact = not hammerfall_crippled
		m03_glaive_salvo_allocation = 6
		m03_bastion_survived = false
		m03_glaive_validated = false
		m04_freighters_saved = 0
		set_faction_modifier("VHN", "industry", -2)
		set_faction_modifier("VHN", "economy", -1)
		_add_log("M02A DECISIVE VICTORY: Depot 09 (Anvil Station) destroyed in Tarsis Reach! -2 VHN Industry, -1 VHN Economy. R&D buys time for full Glaive prototype batch (6 salvos).")
	else:
		m02a_depot_intact = true
		m02a_hammerfall_intact = not hammerfall_crippled
		m03_glaive_salvo_allocation = 2
		add_faction_modifier("VHN", "political_will", 1)
		add_faction_modifier("RANS", "political_will", -1)
		_add_log("M02A TACTICAL WITHDRAWAL: Depot 09 survived intact (+1 VHN Will, -1 RANS Will). Vaelor accelerates Veridian offensive — prototype Glaive allocation cut to 2 salvos in Mission 03.")

	if not veridian_event_seen:
		veridian_event_pending = true
	_unlock_mission("story_veridian")
	_unlock_mission("mission_03")
	active_mission_id = "mission_03"
	_add_log("FLASHPOINT: 'The Fall of the Armistice Line' triggered in Veridian — Mission 03 authorized.")

	save_campaign()
	campaign_updated.emit()


func mark_veridian_event_seen() -> void:
	veridian_event_pending = false
	veridian_event_seen = true
	_unlock_mission("story_veridian")
	_unlock_mission("mission_03")
	if active_mission_id == "mission_02a" or active_mission_id == "story_veridian":
		active_mission_id = "mission_03"
	save_campaign()
	campaign_updated.emit()


func record_mission_03_result(
	outcome: String,
	bastion_destroyed: bool,
	escorts_killed: int = 0,
	sim_time_seconds: float = 0.0
) -> void:
	if outcome != "VICTORY" and outcome != "ESCAPED":
		return
	completed_missions["mission_03"] = {
		"outcome": outcome,
		"bastion_destroyed": bastion_destroyed,
		"escorts_killed": escorts_killed,
		"sim_time_seconds": sim_time_seconds
	}
	if outcome == "VICTORY" and bastion_destroyed:
		m03_bastion_survived = false
		m03_glaive_validated = true
		add_faction_modifier("RANS", "political_will", 1)
		add_faction_modifier("VHN", "industry", -1)
		_add_log("M03 DECISIVE VICTORY: Gate Bastion destroyed in Veridian (%d/10 Hegemony escorts neutralized)! Prototype Glaive concept validated for mass production (+1 RANS Will, -1 VHN Industry)." % escorts_killed)
	else:
		m03_bastion_survived = true
		m03_glaive_validated = false
		add_faction_modifier("VHN", "political_will", 1)
		add_faction_modifier("RANS", "political_will", -1)
		_add_log("M03 TACTICAL WITHDRAWAL: Task Force extracted from Veridian before destroying Gate Bastion (+1 VHN Will, -1 RANS Will) — New Geneva jump gate fortified, Glaive fleet retrofit delayed.")
	_unlock_mission("mission_04")
	active_mission_id = "mission_04"
	_add_log("NEW OPERATION: Caledon electronics convoy ready — Mission 04: Operation Lifeline unlocked from Caledon.")
	save_campaign()
	campaign_updated.emit()


func record_mission_04_result(
	outcome: String,
	freighters_saved: int,
	raiders_killed: int = 0,
	sim_time_seconds: float = 0.0
) -> void:
	if outcome != "VICTORY" and outcome != "PARTIAL_VICTORY" and outcome != "ESCAPED":
		return
	completed_missions["mission_04"] = {
		"outcome": outcome,
		"freighters_saved": freighters_saved,
		"raiders_killed": raiders_killed,
		"sim_time_seconds": sim_time_seconds
	}
	m04_freighters_saved = clampi(freighters_saved, 0, 6)
	if m04_freighters_saved >= 5:
		add_faction_modifier("RANS", "industry", 2)
		add_faction_modifier("RANS", "rd_tier", 1)
		_add_log("M04 DECISIVE VICTORY: %d/6 Caledon electronics freighters reached Vespera (%d/8 raiders neutralized)! Full Glaive factory surge (+2 RANS Industry, +1 RANS R&D)." % [m04_freighters_saved, raiders_killed])
	elif m04_freighters_saved >= 3:
		add_faction_modifier("RANS", "industry", 1)
		_add_log("M04 TACTICAL VICTORY: %d/6 Caledon electronics freighters reached Vespera (%d/8 raiders neutralized). Glaive production sustained (+1 RANS Industry)." % [m04_freighters_saved, raiders_killed])
	elif m04_freighters_saved >= 1:
		add_faction_modifier("RANS", "political_will", -1)
		_add_log("M04 PARTIAL VICTORY: Only %d/6 freighters reached Vespera (%d/8 raiders neutralized) — Glaive assembly slowed (-1 RANS Political Will)." % [m04_freighters_saved, raiders_killed])
	_unlock_mission("mission_05")
	active_mission_id = "mission_05"
	_add_log("NEW OPERATION: USFN fact-finding delegation entering New Geneva — Mission 05: Sovereign Witness unlocked.")
	save_campaign()
	campaign_updated.emit()


func record_mission_05_result(
	outcome: String,
	picket_escaped: bool,
	false_flag_proven: bool = false,
	raiders_killed: int = 0,
	sim_time_seconds: float = 0.0
) -> void:
	if outcome != "VICTORY" and outcome != "ESCAPED":
		return
	completed_missions["mission_05"] = {
		"outcome": outcome,
		"picket_escaped": picket_escaped,
		"false_flag_proven": false_flag_proven,
		"raiders_killed": raiders_killed,
		"sim_time_seconds": sim_time_seconds
	}
	m05_picket_escaped = (outcome == "VICTORY" and picket_escaped)
	m05_false_flag_proven = m05_picket_escaped and false_flag_proven
	if m05_picket_escaped:
		add_faction_modifier("USFN", "political_will", 3 if m05_false_flag_proven else 2)
		add_faction_modifier("RANS", "political_will", 1)
		if m05_false_flag_proven:
			_add_log("M05 DECISIVE VICTORY: USFN Herald escaped with Veridian investigators AND captured nav-cores prove Vaelor's false flag! (+3 USFN Will, +1 RANS Will, %d/6 raiders neutralized)." % raiders_killed)
		else:
			_add_log("M05 VICTORY: USFN Herald escaped into hyper with Veridian investigators! Federal witnesses refute Vaelor's false flag (+2 USFN Will, +1 RANS Will, %d/6 raiders neutralized)." % raiders_killed)
		if not concordia_event_seen:
			concordia_event_pending = true
		_unlock_mission("story_concordia")
	else:
		add_faction_modifier("RANS", "political_will", -1)
		_add_log("M05 WITHDRAWAL: Task Force withdrew before securing the USFN delegation (-1 RANS Political Will).")
	save_campaign()
	campaign_updated.emit()


func mark_concordia_event_seen() -> void:
	concordia_event_pending = false
	concordia_event_seen = true
	_unlock_mission("story_concordia")
	_unlock_mission("mission_06")
	if active_mission_id == "mission_05" or active_mission_id == "story_concordia":
		active_mission_id = "mission_06"
	_add_log("CONCORDIA HEARING: USF Council rejected Vaelor sanctions over fear of intergalactic war, issuing only a bilateral peace treaty recommendation. Mission 06: Twilight Envoy unlocked in Cinder.")
	save_campaign()
	campaign_updated.emit()


func record_mission_06_result(
	outcome: String,
	mercury_arrived: bool,
	tender_neutralized: bool,
	tender_boarded: bool = false,
	lacs_killed: int = 0,
	sim_time_seconds: float = 0.0
) -> void:
	if outcome != "VICTORY" and outcome != "ESCAPED":
		return
	completed_missions["mission_06"] = {
		"outcome": outcome,
		"mercury_arrived": mercury_arrived,
		"tender_neutralized": tender_neutralized,
		"tender_boarded": tender_boarded,
		"lacs_killed": lacs_killed,
		"sim_time_seconds": sim_time_seconds
	}
	m06_mercury_arrived = (outcome == "VICTORY" and mercury_arrived)
	m06_tender_neutralized = (outcome == "VICTORY" and tender_neutralized)
	m06_tender_boarded = m06_tender_neutralized and tender_boarded
	if m06_mercury_arrived and m06_tender_neutralized:
		add_faction_modifier("RANS", "sensor_ew", 1)
		add_faction_modifier("RANS", "political_will", 1)
		if m06_tender_boarded:
			add_faction_modifier("TDF", "political_will", 1)
			_add_log("M06 DECISIVE VICTORY: RANS Mercury reached Ashfall orbit AND Marine boarding of BNS Furnace Queen captured Vaelor arms manifests! (+1 RANS Sensor/EW, +1 RANS Will, +1 TDF Will, %d/10 LACs neutralized)." % lacs_killed)
		else:
			_add_log("M06 VICTORY: RANS Mercury delivered diplomats to Ashfall orbit and BNS Furnace Queen was neutralized! Cinder signs Alliance Accord (+1 RANS Sensor/EW, +1 RANS Will, %d/10 LACs neutralized)." % lacs_killed)
		if not cinder_event_seen:
			cinder_event_pending = true
		_unlock_mission("story_cinder")
		active_mission_id = "story_cinder"
		_add_log("FLASHPOINT: 'The Coup of Ashfall' triggered in Cinder — Brotherhood extremists seize Caldera City as a Hegemony fleet invades!")
	else:
		add_faction_modifier("RANS", "political_will", -1)
		_add_log("M06 WITHDRAWAL: Task Force withdrew before securing Ashfall orbit (-1 RANS Political Will).")
	save_campaign()
	campaign_updated.emit()


func mark_cinder_event_seen() -> void:
	var first_seen: bool = not cinder_event_seen
	cinder_event_pending = false
	cinder_event_seen = true
	_unlock_mission("story_cinder")
	_unlock_mission("mission_07")
	if active_mission_id == "mission_06" or active_mission_id == "story_cinder":
		active_mission_id = "mission_07"
	if first_seen:
		add_faction_modifier("VHN", "industry", 1)
		add_faction_modifier("TDF", "political_will", -1)
		_add_log("THE COUP OF ASHFALL: Hegemony fleet occupied Cinder and installed a right-wing puppet regime (+1 VHN Industry, -1 TDF Will). Mutual Defense Clause triggered — Mission 07: Broken Forge unlocked in Vespera.")
	save_campaign()
	campaign_updated.emit()


func record_mission_07_result(
	outcome: String,
	raiders_neutralized: int,
	sim_time_seconds: float = 0.0
) -> void:
	if outcome != "VICTORY" and outcome != "PARTIAL_VICTORY" and outcome != "ESCAPED":
		return
	completed_missions["mission_07"] = {
		"outcome": outcome,
		"raiders_neutralized": raiders_neutralized,
		"sim_time_seconds": sim_time_seconds
	}
	m07_raiders_neutralized = clampi(raiders_neutralized, 0, 7)
	m07_heavy_retribution = (outcome == "VICTORY" or m07_raiders_neutralized >= 4)
	# Vespera's orbital factories are lost regardless of tactical retribution
	add_faction_modifier("RANS", "industry", -2)
	if m07_heavy_retribution:
		add_faction_modifier("RANS", "political_will", -1)
		add_faction_modifier("VHN", "political_will", -1)
		_add_log("M07 BITTER VICTORY (HEAVY RETRIBUTION): Vespera's orbital factories destroyed (-2 RANS Industry), but TF 14.2 mauled the retreating Vaelor raiders (%d/7 neutralized; -1 RANS Will, -1 VHN Will)." % m07_raiders_neutralized)
	else:
		add_faction_modifier("RANS", "political_will", -2)
		_add_log("M07 PYRRHIC VICTORY: Vaelor raiders driven from Vespera (%d/7 neutralized), but Aurelia's orbital factories lie in ruins (-2 RANS Industry, -2 RANS Will). Alcyone stands on the brink of surrender." % m07_raiders_neutralized)
	_unlock_mission("mission_08")
	active_mission_id = "mission_08"
	save_campaign()
	campaign_updated.emit()


func record_mission_08_result(
	outcome: String,
	sovereign_survived: bool,
	tf144_losses: int,
	sim_time_seconds: float = 0.0
) -> void:
	if outcome != "VICTORY" and outcome != "PARTIAL_VICTORY":
		return
	completed_missions["mission_08"] = {
		"outcome": outcome,
		"sovereign_survived": sovereign_survived,
		"tf144_losses": tf144_losses,
		"sim_time_seconds": sim_time_seconds
	}
	m08_sovereign_survived = sovereign_survived
	m08_tf144_losses = clampi(tf144_losses, 0, 5)
	if outcome == "VICTORY":
		add_faction_modifier("RANS", "political_will", 2)
		add_faction_modifier("TDF", "political_will", 2)
		add_faction_modifier("VHN", "political_will", -2)
		_add_log("M08 DECISIVE VICTORY: Task Forces 14.2 & 14.4 shattered Vaelor's New Geneva invasion with RANS Sovereign intact (+2 RANS Will, +2 TDF Will, -2 VHN Will). Vaelor's encirclement strategy is broken!")
	else:
		add_faction_modifier("RANS", "political_will", 1)
		add_faction_modifier("RANS", "fleet_strength", -1)
		add_faction_modifier("VHN", "political_will", -1)
		_add_log("M08 COSTLY VICTORY: New Geneva II saved from Vaelor occupation, but TF 14.4 suffered heavy losses (%d/5 lost; +1 RANS Will, -1 RANS Fleet, -1 VHN Will)." % m08_tf144_losses)
	if not dauntless_event_seen:
		dauntless_event_pending = true
	_unlock_mission("story_dauntless")
	active_mission_id = "story_dauntless"
	_add_log("HIGHGATE COMMENDATION: High Command summons TF 14.2 to Alcyone for promotion and commissioning of battlecruiser RANS Dauntless (BC-22)!")
	save_campaign()
	campaign_updated.emit()


func mark_dauntless_event_seen() -> void:
	var first_seen: bool = not dauntless_event_seen
	dauntless_event_pending = false
	dauntless_event_seen = true
	war_economy_active = true
	flagship_ship_id = "rans_dauntless_bc"
	_unlock_mission("story_dauntless")
	_unlock_mission("mission_09")
	if active_mission_id == "mission_08" or active_mission_id == "story_dauntless":
		active_mission_id = "mission_09"
	var prof = get_commander()
	if prof != null and str(prof.get("rank")) != "Commodore":
		prof.set("rank", "Commodore")
	if first_seen:
		add_faction_modifier("RANS", "rd_tier", 1)
		add_faction_modifier("RANS", "sensor_ew", 1)
		add_faction_modifier("RANS", "political_will", 1)
		add_faction_modifier("RANS", "industry", 2)
		_add_log("DECLARATION OF WAR & WAR ECONOMY: Parliament formally declares war on the Vaelor Hegemony, halts all diplomatic channels, issues war bonds, and mobilizes Alcyone's industry (+2 RANS Industry).")
		_add_log("COMMISSIONING OF RANS DAUNTLESS: %s promoted to Commodore and assumes command of fast battlecruiser RANS Dauntless (BC-22) armed with RANS-EW Mirage decoy missiles (+1 RANS R&D, +1 RANS Sensor/EW, +1 RANS Will). Operation Phoenix unlocked in Cinder!" % (prof.get_full_title() if prof != null and prof.has_method("get_full_title") else "Commodore"))
	save_campaign()
	campaign_updated.emit()


func record_mission_09_result(
	outcome: String,
	station_captured: bool,
	lhas_survived: int,
	sim_time_seconds: float = 0.0
) -> void:
	if outcome != "VICTORY" and outcome != "PARTIAL_VICTORY":
		return
	completed_missions["mission_09"] = {
		"outcome": outcome,
		"station_captured": station_captured,
		"lhas_survived": lhas_survived,
		"sim_time_seconds": sim_time_seconds
	}
	m09_station_captured = station_captured
	m09_lhas_survived = clampi(lhas_survived, 0, 2)
	cinder_liberated = true
	if outcome == "VICTORY":
		add_faction_modifier("RANS", "industry", 1)
		add_faction_modifier("RANS", "political_will", 2)
		add_faction_modifier("TDF", "political_will", 2)
		add_faction_modifier("VHN", "industry", -1)
		add_faction_modifier("VHN", "political_will", -2)
		_add_log("M09 DECISIVE VICTORY (OPERATION PHOENIX): ODP Caldera Watch captured and Maj. Gen. Elena Morales's 1st RMEF landed from both Marine carriers (%d/2 LHAs intact)! Cinder liberated and Ashfall's superconductor supply restored (+1 RANS Industry, +2 RANS Will, +2 TDF Will, -1 VHN Industry, -2 VHN Will)." % m09_lhas_survived)
	else:
		add_faction_modifier("RANS", "political_will", 1)
		add_faction_modifier("TDF", "political_will", 1)
		add_faction_modifier("VHN", "political_will", -1)
		_add_log("M09 COSTLY VICTORY (OPERATION PHOENIX): Maj. Gen. Elena Morales established a Marine beachhead on Ashfall (%d/2 LHAs survived; station %s). Cinder liberated at heavy cost (+1 RANS Will, +1 TDF Will, -1 VHN Will)." % [m09_lhas_survived, "captured" if station_captured else "destroyed"])
	save_campaign()
	campaign_updated.emit()


func record_mission_02b_result(
	outcome: String,
	gamma_boarded: bool,
	neutral_incident: bool = false,
	sim_time_seconds: float = 0.0
) -> void:
	if outcome != "VICTORY" and outcome != "ESCAPED":
		return
	if is_alternate_branch("mission_02b"):
		_add_log("M02B ALTERNATE BRANCH REPLAY (%s) — campaign progression unchanged." % outcome)
		save_campaign()
		campaign_updated.emit()
		return
	completed_missions["mission_02b"] = {
		"outcome": outcome,
		"gamma_boarded": gamma_boarded,
		"neutral_incident": neutral_incident,
		"sim_time_seconds": sim_time_seconds
	}
	if neutral_incident:
		set_faction_modifier("RANS", "political_will", -1)
	if outcome == "VICTORY":
		m02b_escaped_warning = false
		vaelor_unmasked = true
		m01_intel_captured = gamma_boarded
		set_faction_modifier("VHN", "political_will", 1)
		_unlock_mission("mission_02a")
		active_mission_id = "mission_02a"
		if gamma_boarded:
			ew_bonus_vs_vaelor = 0.10
			_add_log("M02B DECISIVE VICTORY: Convoy Gamma boarded in New Geneva! Vaelor unmasked (+1 VHN Will). Unlocked Operation Starfall (Tarsis Reach).")
		else:
			_add_log("M02B TACTICAL VICTORY: Convoy Gamma destroyed; salvaged wreckage traces supply route to Tarsis Reach (+1 VHN Will).")
	else:
		# Non-lethal withdrawal / failed interdiction: Q-Ship escapes and warns Tarsis Reach; RNI traces its hyper-footprint days later
		m02b_escaped_warning = true
		vaelor_unmasked = true
		ew_bonus_vs_vaelor = 0.0
		add_faction_modifier("VHN", "political_will", 1)
		add_faction_modifier("RANS", "political_will", -1)
		_unlock_mission("mission_02a")
		active_mission_id = "mission_02a"
		_add_log("M02B TACTICAL WITHDRAWAL: Q-Ship escaped and warned Tarsis Reach (+1 VHN Will, -1 RANS Will). Operation Starfall proceeds WITHOUT surprise (Hammerfall warm, active pickets, no EW bonus).")

	save_campaign()
	campaign_updated.emit()


func get_mission_consequence_lines(mission_id: String, outcome: String) -> Array[String]:
	var mid: String = mission_id.to_lower()
	if mid == "m02b" or mid == "mission_02b":
		if outcome == "VICTORY" or outcome == "PARTIAL_VICTORY":
			return [
				"• Vaelor Hegemony unmasked — Operation Starfall authorized in Tarsis Reach.",
				"• Element of surprise preserved: VHN Hammerfall remains cold-docked (150s spin-up).",
				"• %s" % ("Captured nav-cores grant +10% EW/ECCM bonus against Vaelor." if ew_bonus_vs_vaelor > 0.0 else "Wreckage trace only — no captured Vaelor EW codes.")
			]
		return [
			"• WARNING: Escaped Q-Ship alerted Tarsis Reach before RNI traced its hyper-footprint.",
			"• Operation Starfall Penalty: VHN Hammerfall starts warm (60s spin-up) & picket DDs run active radar.",
			"• No captured Vaelor EW codes (0% EW bonus); Strategic shift: +1 VHN Political Will, -1 RANS Political Will."
		]
	elif mid == "m02a" or mid == "mission_02a":
		if (outcome == "VICTORY" or outcome == "PARTIAL_VICTORY") and not m02a_depot_intact:
			return [
				"• Depot 09 (Anvil Station) destroyed: -2 VHN Industry, -1 VHN Economy.",
				"• Republic R&D buys critical trial time: Warspite deploys to Mission 03 with full Glaive prototype batch (6 salvos).",
				"• %s" % ("VHN Hammerfall crippled/destroyed — removed from Vespera order of battle." if not m02a_hammerfall_intact else "VHN Hammerfall survived intact and may reappear in Act II.")
			]
		return [
			"• WARNING: Depot 09 survived intact — Vaelor accelerates the Veridian offensive at full logistical strength.",
			"• Rushed Prototype Penalty: Warspite receives only an emergency Glaive batch (%d salvos) in Mission 03." % m03_glaive_salvo_allocation,
			"• VHN Hammerfall remains operational for Act II; Strategic shift: +1 VHN Political Will, -1 RANS Political Will."
		]
	elif mid == "m09" or mid == "mission_09":
		if outcome == "VICTORY":
			return [
				"• DECISIVE VICTORY — OPERATION PHOENIX: ODP Caldera Watch captured intact and both Marine Landing Carriers completed full drops onto Ashfall!",
				"• Maj. Gen. Elena Morales's 1st RMEF secures Caldera City — Cinder liberated and superconductor mines restored to Alcyone's War Economy (+1 RANS Industry, +2 RANS Will, +2 TDF Will, -1 VHN Industry, -2 VHN Will)."
			]
		elif outcome == "PARTIAL_VICTORY":
			return [
				"• COSTLY VICTORY — BEACHHEAD ESTABLISHED: Maj. Gen. Elena Morales's Marines landed on Ashfall (%d/2 LHAs survived; ODP Caldera Watch %s)." % [m09_lhas_survived, "captured" if m09_station_captured else "destroyed"],
				"• Cinder liberated, but orbital losses delay superconductor shipments (+1 RANS Will, +1 TDF Will, -1 VHN Will)."
			]
		return [
			"• DEFEAT: Operation Phoenix stalled in Cinder orbit — Ashfall remains under Vaelor occupation."
		]
	elif mid == "m08" or mid == "mission_08":
		if outcome == "VICTORY":
			return [
				"• DECISIVE VICTORY: Both Vaelor Dominion assault transports destroyed before reaching New Geneva II!",
				"• TF 14.4 (RANS Sovereign) survived intact (%d/5 lost) — Alcyone's supply lifeline holds (+2 RANS Will, +2 TDF Will, -2 VHN Will)." % m08_tf144_losses
			]
		elif outcome == "PARTIAL_VICTORY":
			return [
				"• COSTLY VICTORY: New Geneva II saved and Vaelor's encirclement broken (+1 RANS Will, -1 VHN Will).",
				"• HEAVY ALLIED LOSSES: Task Force 14.4 lost %d/5 warships defending the southern flank (-1 RANS Fleet)." % m08_tf144_losses
			]
		return [
			"• DEFEAT: Vaelor assault forces breached New Geneva II's orbital perimeter."
		]
	elif mid == "m07" or mid == "mission_07":
		if outcome == "VICTORY" or m07_heavy_retribution:
			return [
				"• STRATEGIC LOSS: Vespera's three orbital factories were shattered by Vaelor's ballistic Scythe strike (-2 RANS Industry).",
				"• HEAVY RETRIBUTION: TF 14.2 mauled the retreating raiders (%d/7 neutralized), showing the Commons the Republic still has teeth (-1 RANS Will, -1 VHN Will)." % m07_raiders_neutralized
			]
		elif outcome == "PARTIAL_VICTORY":
			return [
				"• STRATEGIC LOSS: Vespera's orbital factories lie in ruins (-2 RANS Industry, -2 RANS Political Will).",
				"• Intruders driven out (%d/7 raiders neutralized before hyper) — Alcyone stands on the brink of surrender." % m07_raiders_neutralized
			]
		return [
			"• DEFEAT: Task Force 14.2 was lost in Vespera."
		]
	elif mid == "m06" or mid == "mission_06":
		if m06_mercury_arrived and m06_tender_neutralized and m06_tender_boarded:
			return [
				"• RANS Mercury reached Ashfall orbit AND Marine boarding of BNS Furnace Queen exposed Vaelor covert arms shipments!",
				"• Governor Tarek Solis signs the Cinder–Alcyone Defense & Superconductor Accord (+1 RANS Sensor/EW, +1 RANS Will, +1 TDF Will)."
			]
		elif m06_mercury_arrived and m06_tender_neutralized:
			return [
				"• RANS Mercury delivered the Republic delegation to Ashfall orbit and BNS Furnace Queen was neutralized!",
				"• Governor Tarek Solis signs the Cinder–Alcyone Defense & Superconductor Accord (+1 RANS Sensor/EW, +1 RANS Will)."
			]
		return [
			"• DEFEAT: The Brotherhood of Ashfall stopped the diplomatic mission before Ashfall orbit was secured."
		]
	elif mid == "m05" or mid == "mission_05":
		if m05_picket_escaped and m05_false_flag_proven:
			return [
				"• USFN Herald escaped to hyper with the Veridian investigators — AND Marine-captured nav-cores prove Vaelor's false flag!",
				"• Outraged Federal Senate shifts decisively toward intervention (+3 USFN Political Will, +1 RANS Political Will)."
			]
		elif m05_picket_escaped:
			return [
				"• USFN Herald translated safely into hyper with the Veridian fact-finding investigators!",
				"• Federal survivors testify that Alcyone rescued them from unflagged raiders (+2 USFN Political Will, +1 RANS Political Will)."
			]
		return [
			"• DEFEAT: USFN Herald was lost — no Federal witnesses survived to refute Vaelor's false-flag narrative."
		]
	elif mid == "m04" or mid == "mission_04":
		if m04_freighters_saved >= 5:
			return [
				"• %d/6 Caledon electronics freighters safely translated through the Vespera Jump Gate!" % m04_freighters_saved,
				"• Vespera orbital factories enter full-rate RANS-M3 Glaive mass production (+2 RANS Industry, +1 RANS R&D)."
			]
		elif m04_freighters_saved >= 3:
			return [
				"• %d/6 Caledon electronics freighters safely reached Vespera — minimum war-production quota secured." % m04_freighters_saved,
				"• Vespera Glaive assembly lines remain online (+1 RANS Industry)."
			]
		elif m04_freighters_saved >= 1:
			return [
				"• PARTIAL VICTORY: Only %d/6 freighters survived the New Geneva ambush." % m04_freighters_saved,
				"• Critical electronics shortages delay fleet-wide Glaive retrofits (-1 RANS Political Will)."
			]
		return [
			"• DEFEAT: All Caledon electronics freighters were lost in New Geneva.",
			"• Vespera Glaive assembly lines stalled pending emergency resupply."
		]
	elif mid == "m03" or mid == "mission_03":
		if outcome == "VICTORY":
			return [
				"• New Geneva jump-gate orbital fortress construction destroyed — Hegemony blockade denied.",
				"• Prototype RANS-M3 Glaive two-stage standoff missile validated in live combat!",
				"• Admiralty authorizes full-scale Glaive mass production and fleet-wide retrofit (+1 RANS Will, -1 VHN Industry)."
			]
		return [
			"• WARNING: Gate Bastion construction survived — Hegemony completes fortification and seals the New Geneva jump gate.",
			"• Prototype Glaive telemetry incomplete: full fleet-wide retrofit delayed (reduced Glaive availability in Mission 04).",
			"• Strategic shift: +1 VHN Political Will, -1 RANS Political Will."
		]
	elif mid == "m01" or mid == "mission_01":
		if m01_intel_captured:
			return [
				"• Vaelor Hegemony unmasked via Marine boarding (+10% EW bonus vs Vaelor).",
				"• Direct strike authorized: Operation Starfall unlocked in Tarsis Reach."
			]
		return [
			"• Raiders remain unidentified — no Vaelor EW bonus.",
			"• Recon required: Ghost Trail unlocked in New Geneva to unmask the raiders."
		]
	return []


func _unlock_mission(mission_id: String) -> void:
	if not unlocked_missions.has(mission_id):
		unlocked_missions.append(mission_id)


func _add_log(entry: String) -> void:
	if campaign_log.is_empty() or campaign_log[campaign_log.size() - 1] != entry:
		campaign_log.append(entry)
		if campaign_log.size() > 25:
			campaign_log.pop_front()


func reset_campaign(keep_commander: bool = false) -> void:
	active_mission_id = "mission_01"
	completed_missions.clear()
	unlocked_missions = ["mission_01"]
	m01_intel_captured = false
	vaelor_unmasked = false
	ew_bonus_vs_vaelor = 0.0
	m02b_escaped_warning = false
	m02a_depot_intact = false
	m02a_hammerfall_intact = true
	m03_glaive_salvo_allocation = 6
	m03_bastion_survived = false
	m03_glaive_validated = false
	m04_freighters_saved = 0
	m05_picket_escaped = false
	m05_false_flag_proven = false
	m06_mercury_arrived = false
	m06_tender_neutralized = false
	m06_tender_boarded = false
	m07_raiders_neutralized = 0
	m07_heavy_retribution = false
	m08_sovereign_survived = false
	m08_tf144_losses = 0
	m09_station_captured = false
	m09_lhas_survived = 0
	war_economy_active = false
	cinder_liberated = false
	veridian_event_pending = false
	veridian_event_seen = false
	concordia_event_pending = false
	concordia_event_seen = false
	cinder_event_pending = false
	cinder_event_seen = false
	dauntless_event_pending = false
	dauntless_event_seen = false
	flagship_ship_id = "rans_warspite_cl"
	faction_modifiers.clear()
	boarded_ship_ids.clear()
	boarded_weapon_ids.clear()
	campaign_log.clear()
	if not keep_commander:
		has_commander_profile = false
		has_saved_campaign = false
		commander_profile = CommanderProfileRef.from_preset(0)
	else:
		var prof = get_commander()
		var will_bonus: int = int(prof.get_starting_political_will()) if prof.has_method("get_starting_political_will") else 0
		if will_bonus != 0:
			set_faction_modifier("RANS", "political_will", will_bonus)
		has_saved_campaign = true
	save_campaign()
	campaign_updated.emit()


func to_dict() -> Dictionary:
	var prof = get_commander()
	return {
		"version": 2,
		"has_commander_profile": has_commander_profile,
		"commander_profile": prof.to_dict() if prof != null and prof.has_method("to_dict") else {},
		"active_mission_id": active_mission_id,
		"completed_missions": completed_missions,
		"unlocked_missions": unlocked_missions,
		"m01_intel_captured": m01_intel_captured,
		"vaelor_unmasked": vaelor_unmasked,
		"ew_bonus_vs_vaelor": ew_bonus_vs_vaelor,
		"m02b_escaped_warning": m02b_escaped_warning,
		"m02a_depot_intact": m02a_depot_intact,
		"m02a_hammerfall_intact": m02a_hammerfall_intact,
		"m03_glaive_salvo_allocation": m03_glaive_salvo_allocation,
		"m03_bastion_survived": m03_bastion_survived,
		"m03_glaive_validated": m03_glaive_validated,
		"m04_freighters_saved": m04_freighters_saved,
		"m05_picket_escaped": m05_picket_escaped,
		"m05_false_flag_proven": m05_false_flag_proven,
		"m06_mercury_arrived": m06_mercury_arrived,
		"m06_tender_neutralized": m06_tender_neutralized,
		"m06_tender_boarded": m06_tender_boarded,
		"m07_raiders_neutralized": m07_raiders_neutralized,
		"m07_heavy_retribution": m07_heavy_retribution,
		"m08_sovereign_survived": m08_sovereign_survived,
		"m08_tf144_losses": m08_tf144_losses,
		"m09_station_captured": m09_station_captured,
		"m09_lhas_survived": m09_lhas_survived,
		"war_economy_active": war_economy_active,
		"cinder_liberated": cinder_liberated,
		"veridian_event_pending": veridian_event_pending,
		"veridian_event_seen": veridian_event_seen,
		"concordia_event_pending": concordia_event_pending,
		"concordia_event_seen": concordia_event_seen,
		"cinder_event_pending": cinder_event_pending,
		"cinder_event_seen": cinder_event_seen,
		"dauntless_event_pending": dauntless_event_pending,
		"dauntless_event_seen": dauntless_event_seen,
		"flagship_ship_id": flagship_ship_id,
		"faction_modifiers": faction_modifiers,
		"boarded_ship_ids": boarded_ship_ids,
		"boarded_weapon_ids": boarded_weapon_ids,
		"campaign_log": campaign_log
	}


func from_dict(data: Dictionary) -> void:
	has_commander_profile = bool(data.get("has_commander_profile", false))
	var prof_dict: Variant = data.get("commander_profile", {})
	if prof_dict is Dictionary and not (prof_dict as Dictionary).is_empty():
		commander_profile = CommanderProfileRef.from_dict(prof_dict)
	else:
		commander_profile = CommanderProfileRef.from_preset(0)
	active_mission_id = str(data.get("active_mission_id", "mission_01"))
	completed_missions = data.get("completed_missions", {}).duplicate(true)
	unlocked_missions.clear()
	for mid in data.get("unlocked_missions", ["mission_01"]):
		unlocked_missions.append(str(mid))
	if unlocked_missions.is_empty():
		unlocked_missions.append("mission_01")
	# Migration: once Mission 01 is cleared, both Act I branches (02A & 02B) are selectable on the Sector Map
	if completed_missions.has("mission_01"):
		_unlock_mission("mission_02a")
		_unlock_mission("mission_02b")
	m01_intel_captured = bool(data.get("m01_intel_captured", false))
	vaelor_unmasked = bool(data.get("vaelor_unmasked", false))
	ew_bonus_vs_vaelor = float(data.get("ew_bonus_vs_vaelor", 0.0))
	m02b_escaped_warning = bool(data.get("m02b_escaped_warning", false))
	m02a_depot_intact = bool(data.get("m02a_depot_intact", false))
	m02a_hammerfall_intact = bool(data.get("m02a_hammerfall_intact", true))
	m03_glaive_salvo_allocation = int(data.get("m03_glaive_salvo_allocation", 6))
	m03_bastion_survived = bool(data.get("m03_bastion_survived", false))
	m03_glaive_validated = bool(data.get("m03_glaive_validated", false))
	m04_freighters_saved = int(data.get("m04_freighters_saved", 0))
	m05_picket_escaped = bool(data.get("m05_picket_escaped", false))
	m05_false_flag_proven = bool(data.get("m05_false_flag_proven", false))
	m06_mercury_arrived = bool(data.get("m06_mercury_arrived", false))
	m06_tender_neutralized = bool(data.get("m06_tender_neutralized", false))
	m06_tender_boarded = bool(data.get("m06_tender_boarded", false))
	m07_raiders_neutralized = int(data.get("m07_raiders_neutralized", 0))
	m07_heavy_retribution = bool(data.get("m07_heavy_retribution", false))
	m08_sovereign_survived = bool(data.get("m08_sovereign_survived", false))
	m08_tf144_losses = int(data.get("m08_tf144_losses", 0))
	m09_station_captured = bool(data.get("m09_station_captured", false))
	m09_lhas_survived = int(data.get("m09_lhas_survived", 0))
	war_economy_active = bool(data.get("war_economy_active", false))
	cinder_liberated = bool(data.get("cinder_liberated", false))
	veridian_event_pending = bool(data.get("veridian_event_pending", false))
	veridian_event_seen = bool(data.get("veridian_event_seen", false))
	concordia_event_pending = bool(data.get("concordia_event_pending", false))
	concordia_event_seen = bool(data.get("concordia_event_seen", false))
	cinder_event_pending = bool(data.get("cinder_event_pending", false))
	cinder_event_seen = bool(data.get("cinder_event_seen", false))
	dauntless_event_pending = bool(data.get("dauntless_event_pending", false))
	dauntless_event_seen = bool(data.get("dauntless_event_seen", false))
	flagship_ship_id = str(data.get("flagship_ship_id", "rans_dauntless_bc" if dauntless_event_seen else "rans_warspite_cl"))
	if completed_missions.has("mission_02a"):
		_unlock_mission("story_veridian")
		_unlock_mission("mission_03")
	if completed_missions.has("mission_03"):
		_unlock_mission("mission_04")
	if completed_missions.has("mission_04"):
		_unlock_mission("mission_05")
	if completed_missions.has("mission_05") and m05_picket_escaped:
		_unlock_mission("story_concordia")
		if concordia_event_seen:
			_unlock_mission("mission_06")
	if completed_missions.has("mission_06") and m06_mercury_arrived and m06_tender_neutralized:
		_unlock_mission("story_cinder")
		if cinder_event_seen:
			_unlock_mission("mission_07")
	if completed_missions.has("mission_07"):
		_unlock_mission("mission_08")
	if completed_missions.has("mission_08"):
		_unlock_mission("story_dauntless")
		if dauntless_event_seen:
			_unlock_mission("mission_09")
	faction_modifiers = data.get("faction_modifiers", {}).duplicate(true)
	boarded_ship_ids.clear()
	for bsid in data.get("boarded_ship_ids", []):
		boarded_ship_ids.append(str(bsid))
	boarded_weapon_ids.clear()
	for bwid in data.get("boarded_weapon_ids", []):
		boarded_weapon_ids.append(str(bwid))
	campaign_log.clear()
	for item in data.get("campaign_log", []):
		campaign_log.append(str(item))


func save_campaign() -> bool:
	if not save_enabled:
		return false
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()
	return true


func load_campaign() -> bool:
	if not save_enabled or not FileAccess.file_exists(SAVE_PATH):
		return false
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var txt: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		from_dict(parsed)
		has_saved_campaign = has_commander_profile or not completed_missions.is_empty()
		campaign_updated.emit()
		return true
	return false
