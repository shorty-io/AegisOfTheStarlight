class_name NavalIntelDB
extends RefCounted

const ShipDataRef = preload("res://scripts/resources/ship_data.gd")
const MissileDataRef = preload("res://scripts/resources/missile_data.gd")

# 4-tier progressive intelligence confidence model
enum Tier {
	UNCONFIRMED = 0, # No hard data — metrics shown as "???"
	ESTIMATED = 1,   # Rough attaché/survivor range estimates (~values), unestimated fields "???"
	PARTIAL = 2,     # Externally observable telemetry known; internal specs remain "???"
	CONFIRMED = 3    # Full hard facts (own/friendly faction, mission intel flag, or Marine boarding)
}

# Only own faction + true allies receive automatic CONFIRMED hard facts.
# USFN (United Star Federation) is explicitly NOT counted as friendly.
const FRIENDLY_FACTIONS: Array[String] = ["RANS", "CSDF", "VSDF"]

# Concept artwork paths for ships and missiles (falls back to tactical silhouette if empty/missing)
const SHIP_CONCEPT_ART: Dictionary = {
	"rans_spectre_ff": "res://assets/concepts/republic_destroyer_shark_mouth.jpg",
	"rans_destroyer": "res://assets/concepts/republic_destroyer_shark_mouth.jpg",
	"rans_warspite_cl": "res://assets/concepts/warspite_cruiser.jpg",
	"rans_aegis_bc": "res://assets/concepts/republic_battlecruiser_aegis.jpg",
	"rans_dauntless_bc": "res://assets/concepts/rans_dauntless.jpg",
	"rans_tempest_bb": "res://assets/concepts/republic_battleship_tempest.jpg",
	"rans_lha_centurion": "res://assets/concepts/rans_lha_centurion.jpg",
	"rans_marine_dropship": "res://assets/concepts/rans_marine_dropship.jpg",
	"rans_lac_kestrel": "res://assets/concepts/rans_lac_kestrel.jpg",
	"vhn_raider_dd": "res://assets/concepts/raider_destroyer.jpg",
	"vhn_raider_bc": "res://assets/concepts/raider_cruiser.jpg",
	"vhn_hammerfall_ca": "res://assets/concepts/vaelor_battlecruiser_hammerfall.jpg",
	"vhn_hammerfall_bc": "res://assets/concepts/vaelor_battlecruiser_hammerfall.jpg",
	"vhn_tyrant_bb": "res://assets/concepts/vaelor_battleship_tyrant.jpg",
	"vhn_dominion_lha": "res://assets/concepts/vaelor_lha_dominion.jpg",
	"vhn_assault_lander": "res://assets/concepts/vaelor_assault_lander.jpg",
	"usfn_patrol_cruiser": "res://assets/concepts/usfn_patrol_cruiser.jpg",
	"usfn_destroyer": "res://assets/concepts/usfn_destroyer.jpg",
	"usfn_fast_picket": "res://assets/concepts/usfn_fast_picket.jpg",
	"rans_fast_picket": "res://assets/concepts/rans_fast_picket.jpg",
	"tdf_lac": "res://assets/concepts/tdf_lac.jpg",
	"bns_lac_tender": "res://assets/concepts/raider_cruiser.jpg"
}

const WEAPON_CONCEPT_ART: Dictionary = {
	"rans_starlance": "res://assets/concepts/missile_republic_strike.jpg",
	"rans_glaive": "res://assets/concepts/missile_republic_glaive.jpg",
	"rans_mirage_ew": "res://assets/concepts/missile_republic_mirage.jpg",
	"rans_sparrow_cm": "res://assets/concepts/missile_republic_cm.jpg",
	"vhn_iron_pike": "res://assets/concepts/missile_raider.jpg",
	"tdf_frontier": "res://assets/concepts/missile_tdf_frontier.jpg",
	"ashari_viper": "res://assets/concepts/missile_ashari_viper.jpg",
	"vhn_scythe": "res://assets/concepts/missile_vaelor_scythe.jpg",
	"vhn_talon_cm": "res://assets/concepts/missile_raider.jpg"
}

# Approximate range strings shown when an item is at Tier.ESTIMATED
const SHIP_ESTIMATES: Dictionary = {
	"vhn_raider_dd": {
		"max_hull_hp": "~60–80",
		"max_sidewall_hp": "~45–65",
		"max_acceleration_g": "~410–460 G",
		"broadside_tubes": "4?",
		"primary_missile_id": "Iron Pike (Suspected)"
	},
	"vhn_raider_bc": {
		"max_hull_hp": "~130–160",
		"max_sidewall_hp": "~80–110",
		"max_acceleration_g": "~310–360 G",
		"broadside_tubes": "6?",
		"primary_missile_id": "Iron Pike (Suspected)"
	},
	"vhn_hammerfall_ca": {
		"max_hull_hp": "~180–220",
		"max_sidewall_hp": "~115–145",
		"max_acceleration_g": "~240–280 G",
		"broadside_tubes": "8–10?",
		"primary_missile_id": "Iron Pike (Suspected)"
	},
	"vhn_hammerfall_bc": {
		"max_hull_hp": "~200–240",
		"max_sidewall_hp": "~130–160",
		"max_acceleration_g": "~260–300 G",
		"broadside_tubes": "10?",
		"primary_missile_id": "VHN-M2 Scythe (Suspected)"
	},
	"vhn_tyrant_bb": {
		"max_hull_hp": "> 300?",
		"max_sidewall_hp": "~190–230?",
		"max_acceleration_g": "~200–230 G",
		"broadside_tubes": "12–16?",
		"primary_missile_id": "VHN-M2 Scythe (Suspected)"
	},
	"vhn_dominion_lha": {
		"max_hull_hp": "~220–260",
		"max_sidewall_hp": "~120–155",
		"max_acceleration_g": "~190–225 G",
		"broadside_tubes": "4?"
	},
	"vhn_assault_lander": {
		"max_hull_hp": "~20–30",
		"max_acceleration_g": "~320–360 G",
		"broadside_tubes": "0 (Unarmed)"
	},
	"usfn_patrol_cruiser": {
		"max_hull_hp": "~180–210",
		"max_sidewall_hp": "~150–180",
		"max_acceleration_g": "~310–350 G",
		"broadside_tubes": "8",
		"primary_missile_id": "Aegis-XII Heavy Standoff"
	},
	"usfn_destroyer": {
		"max_hull_hp": "~85–105",
		"max_sidewall_hp": "~80–100",
		"max_acceleration_g": "~430–470 G",
		"broadside_tubes": "4",
		"primary_missile_id": "Aegis-XII Heavy Standoff"
	},
	"usfn_fast_picket": {
		"max_hull_hp": "~60–80",
		"max_sidewall_hp": "~50–70",
		"max_acceleration_g": "~550–610 G",
		"broadside_tubes": "0 (Unarmed)"
	},
	"tdf_lac": {
		"max_hull_hp": "~18–26",
		"max_sidewall_hp": "~15–25",
		"max_acceleration_g": "~780–860 G",
		"broadside_tubes": "~2"
	},
	"bns_lac_tender": {
		"max_hull_hp": "~100–130",
		"max_sidewall_hp": "~70–90",
		"max_acceleration_g": "~220–260 G",
		"broadside_tubes": "~4"
	}
}

const WEAPON_ESTIMATES: Dictionary = {
	"vhn_scythe": {
		"drive_stages": "2?",
		"speed_c": "~0.48–0.52 c",
		"max_range_lm": "~9.0–9.8 lm",
		"acceleration_g": "~42k–46k G",
		"salvo_size": "8?"
	},
	"usfn_aegis_xii": {
		"drive_stages": "2",
		"speed_c": "~0.42–0.46 c",
		"max_range_lm": "~7.5–8.5 lm",
		"acceleration_g": "~34k–38k G",
		"salvo_size": "8"
	},
	"tdf_frontier": {
		"drive_stages": "1",
		"speed_c": "~0.32–0.36 c",
		"max_range_lm": "~4.5–5.2 lm",
		"salvo_size": "4"
	}
}

const SHIP_NOTES: Dictionary = {
	"rans_spectre_ff": "High-agility scout frigate fitted with ghost-decoy emitters and long-range passive gravitic arrays.",
	"rans_destroyer": "Fast counter-missile picket and strike escort. Ideal for screening cruisers against heavy Vaelor salvos.",
	"rans_warspite_cl": "Standard Republic Task Group flagship. High acceleration and 6-tube broadsides enable standoff kiting.",
	"rans_aegis_bc": "Modern battlecruiser anchor carrying dual external missile pod racks for opening saturation salvos.",
	"rans_dauntless_bc": "Next-generation Republic fast battlecruiser. Out-accelerates standard light cruisers (480 G) while packing 12-tube triple-tiered broadsides and mixed Mirage EW salvo launchers.",
	"rans_tempest_bb": "Republic wall-of-battle flagship with four external pod racks and long-range Glaive capability.",
	"rans_lha_centurion": "Alcyone Marine Landing Ship Carrier. Launches armored atmospheric dropships from recessed flank bays and Kestrel LAC wings from its dorsal catapult deck under heavy quad-PDS cover.",
	"rans_marine_dropship": "Heavy armored Republic Marine atmospheric entry lander with ceramic heatshield belly, twin VTOL thrust pods, and chin rotary autocannons for contested LZ insertions.",
	"rans_lac_kestrel": "High-agility carrier-borne Republic Light Attack Craft armed with twin cheek missile pods and a dorsal point-defense laser turret for fleet screening and anti-LAC interception.",
	"vhn_raider_dd": "Unflagged Vaelor fast-attack destroyer. Thin sidewalls and shallow magazines make it fragile once caught.",
	"vhn_raider_bc": "Heavy commerce raider with dense foundry hull armor but sluggish reload cycles and weak sidewall regen.",
	"vhn_hammerfall_ca": "Bastion-grade orbital defense anchor with heavy armor plating and sustained broadside firepower.",
	"vhn_hammerfall_bc": "Upgraded siege battlecruiser deploying 2-stage Scythe ordnance. Outreaches standard Republic Starlances.",
	"vhn_tyrant_bb": "Vaelor ironclad dreadnought. Avoid close-range broadside duels without standoff range or pod saturation.",
	"vhn_dominion_lha": "Amphibious planetary assault carrier designed to push orbital drop landers under heavy point-defense cover.",
	"vhn_assault_lander": "Lightly shielded Vaelor troop dropship deployed from Dominion-class LHAs during planetary invasions.",
	"ksdf_corvette": "Kagura R&D Tier 9 precision escort. Extreme 600 G agility and point-defense; internal thresholds remain classified.",
	"vhn_blockade_runner": "Disguised Vaelor munitions transport operating under spoofed Talos Confederacy transponders.",
	"usfn_patrol_cruiser": "Heavy Federal frontier treaty cruiser. Imposing broadside weight and armored ceramic hull, though politically cautious in border disputes.",
	"usfn_destroyer": "Sturdy Federal escort destroyer built for frontier deterrence and diplomatic convoy screening.",
	"usfn_fast_picket": "Unarmed high-G Federal diplomatic courier built around an oversized quad-thruster drive pack for rapid hyper-limit sprint escapes.",
	"rans_fast_picket": "Swift-class Republic diplomatic courier and fast dispatch picket. Unarmed, built for high-G orbital transit and envoy insertions.",
	"tdf_lac": "Cinder orbital Light Attack Craft hijacked by the Brotherhood of Ashfall. No FTL drive; extreme acceleration and tiny stealth signature make packs lethal at close range.",
	"bns_lac_tender": "Converted Talos bulk ore-hauler operating as a clandestine Brotherhood LAC carrier and command hull behind Ashfall's twilight terminator."
}

const WEAPON_NOTES: Dictionary = {
	"rans_starlance": "Republic mainstay single-stage strike missile. Strong ECCM and terminal agility outperform Vaelor Iron Pikes.",
	"rans_glaive": "Emergency BUWEAPS 2-stage prototype. At 10.2 lm, it edges out the Hegemony's Scythe standoff envelope.",
	"rans_mirage_ew": "BUWEAPS Electronic Warfare penetration-aid missile. Projects 4× false strike-missile signatures per bird when mixed into Glaive salvos, saturating hostile counter-missiles and PD grids.",
	"rans_sparrow_cm": "High-acceleration Republic counter-missile interceptor with tight proportional-navigation tracking.",
	"vhn_iron_pike": "Single-stage heavy Hegemony workhorse. Outranged by Starlances and vulnerable to Spectre EW jamming.",
	"vhn_scythe": "Vaelor 2-stage standoff shock weapon first observed during the Veridian invasion. Severely outreaches Starlances.",
	"vhn_talon_cm": "Hegemony cluster counter-missile. Lower ECCM and interception probability than Republic Sparrow CMs.",
	"ksdf_hayabusa": "Three-stage Kagura precision standoff missile. Modest warhead yield offset by Tier-9 ECCM and PD evasion.",
	"csdf_claymore": "Reliable Caledon 2-stage defense-grid missile shared with Republic fleet officers under the Mutual Defense Accord.",
	"usfn_aegis_xii": "Standard Federal frontier patrol standoff missile. Heavy warhead and 8-missile salvos; exact ECCM unconfirmed.",
	"tdf_frontier": "Export-grade single-stage frontier missile widely used by Talos Confederacy patrol squadrons.",
	"ashari_viper": "Suspected short-burn high-acceleration ambush munition used by unflagged syndicate raiders."
}


static func get_tier_name(tier: int) -> String:
	match tier:
		Tier.CONFIRMED:
			return "CONFIRMED"
		Tier.PARTIAL:
			return "PARTIAL"
		Tier.ESTIMATED:
			return "ESTIMATED"
		_:
			return "UNCONFIRMED"


static func get_tier_color(tier: int) -> Color:
	match tier:
		Tier.CONFIRMED:
			return Color(0.32, 0.94, 0.68)
		Tier.PARTIAL:
			return Color(0.32, 0.84, 1.0)
		Tier.ESTIMATED:
			return Color(1.0, 0.80, 0.34)
		_:
			return Color(0.54, 0.64, 0.74)


static func is_friendly_faction(faction_id: String) -> bool:
	return FRIENDLY_FACTIONS.has(faction_id)


static func get_ship_intel(ship_data: Resource, campaign: Node) -> Dictionary:
	var sid: String = str(ship_data.ship_id)
	var fid: String = str(ship_data.faction_id)
	var tier: int = Tier.UNCONFIRMED
	var source: String = "No confirmed RNI telemetry on file"

	# Classified next-gen Republic flagship check (RANS Dauntless stays classified until Act III commissioning)
	if sid == "rans_dauntless_bc":
		var dauntless_seen: bool = campaign != null and bool(campaign.get("dauntless_event_seen"))
		if dauntless_seen:
			return {
				"tier": Tier.CONFIRMED,
				"source": "Highgate Fleet Yards — Commissioning Dossier (BC-22)",
				"classified_title": false
			}
		return {
			"tier": Tier.UNCONFIRMED,
			"source": "CLASSIFIED — Highgate Slipway 01 (No Clearance)",
			"classified_title": true
		}

	# 1. Own or friendly faction -> CONFIRMED hard facts (USFN is NOT friendly)
	if is_friendly_faction(fid):
		tier = Tier.CONFIRMED
		if fid == "RANS":
			source = "BUWEAPS Fleet Registry — Full Technical Blueprint"
		else:
			source = "Allied Defense Accord — Shared Technical Registry"
		return {"tier": tier, "source": source, "classified_title": false}

	# 2. Marine Boarding capture -> CONFIRMED hard facts
	if campaign != null and campaign.has_method("has_boarded_ship") and campaign.has_boarded_ship(sid):
		return {
			"tier": Tier.CONFIRMED,
			"source": "Marine Boarding Telemetry & Captured Nav-Cores",
			"classified_title": false
		}

	# 3. Mission-flag driven intelligence (strictly no auto-CONFIRMED for non-friendlies without mission intel or boarding)
	var m01_intel: bool = campaign != null and bool(campaign.get("m01_intel_captured"))
	var comp: Dictionary = campaign.get("completed_missions") if campaign != null and campaign.get("completed_missions") is Dictionary else {}
	var m01_done: bool = comp.has("mission_01")
	var m02a_done: bool = comp.has("mission_02a")
	var m02b_info: Dictionary = comp.get("mission_02b", {}) if comp.get("mission_02b") is Dictionary else {}
	var m02b_boarded: bool = bool(m02b_info.get("gamma_boarded", false))
	var veridian_seen: bool = campaign != null and bool(campaign.get("veridian_event_seen"))
	var m03_unlocked: bool = campaign != null and campaign.has_method("is_mission_unlocked") and campaign.is_mission_unlocked("mission_03")

	match sid:
		"vhn_raider_dd", "vhn_raider_bc":
			if m01_intel or m02b_boarded:
				tier = Tier.CONFIRMED
				source = "Captured Nav-Cores & Marine Boarding (Act I Intel)"
			elif m01_done:
				tier = Tier.PARTIAL
				source = "Caledon Combat Sensor Logs (No Vessel Boarded)"
			else:
				tier = Tier.ESTIMATED
				source = "Pre-War Naval Attaché Estimates (Border Sightings)"
		"vhn_blockade_runner":
			if m02b_boarded:
				tier = Tier.CONFIRMED
				source = "Marine Boarding of Convoy Gamma (Mission 02B)"
			elif comp.has("mission_02b"):
				tier = Tier.PARTIAL
				source = "New Geneva Transponder Interdiction Telemetry"
			else:
				tier = Tier.UNCONFIRMED
				source = "No Confirmed Record — Unverified Smuggler Rumors"
		"vhn_hammerfall_ca", "vhn_hammerfall_bc":
			if m02a_done or veridian_seen or m03_unlocked:
				tier = Tier.PARTIAL
				source = "Long-Range Combat Gravitic Telemetry (Internal Specs Unknown)"
			elif m01_intel:
				tier = Tier.ESTIMATED
				source = "Captured Raider Fleet Manifests (Estimated Tonnage)"
			else:
				tier = Tier.UNCONFIRMED
				source = "Unverified Foundry Rumor — No Telemetry"
		"vhn_tyrant_bb", "vhn_dominion_lha", "vhn_assault_lander":
			if veridian_seen or m03_unlocked:
				tier = Tier.ESTIMATED
				source = "Veridian Survivor Sensor Logs & RNI Estimates"
			else:
				tier = Tier.UNCONFIRMED
				source = "Classified Silhouette Only — No Combat Contact"
		"ksdf_corvette":
			tier = Tier.PARTIAL
			source = "New Geneva Treaty Transponder & Public Jane's (Internal Specs Classified)"
		"usfn_patrol_cruiser", "usfn_destroyer", "usfn_fast_picket":
			# USFN is explicitly NOT friendly -> never auto-CONFIRMED
			if comp.has("mission_05"):
				tier = Tier.PARTIAL
				source = "New Geneva Joint Rescue Sensor Logs (USFN Internal Specs Classified)"
			else:
				tier = Tier.ESTIMATED
				source = "Diplomatic Attaché Brief (Concordia Patrols — No Tech Sharing)"
		"tdf_lac", "bns_lac_tender":
			if comp.has("mission_06"):
				if campaign != null and bool(campaign.get("m06_tender_boarded")):
					tier = Tier.CONFIRMED
					source = "Ashfall Alliance & Boarded Brotherhood Tender Manifests"
				else:
					tier = Tier.PARTIAL
					source = "Cinder System Combat Telemetry (Mission 06)"
			else:
				tier = Tier.ESTIMATED
				source = "Cinder Border Intelligence Estimates (Talos Mining Militia)"
		_:
			tier = Tier.UNCONFIRMED
			source = "No Confirmed RNI Telemetry on File"

	return {"tier": tier, "source": source, "classified_title": false}


static func get_weapon_intel(missile_data: Resource, campaign: Node) -> Dictionary:
	var mid: String = str(missile_data.missile_id)
	var fid: String = str(missile_data.faction_id)
	var tier: int = Tier.UNCONFIRMED
	var source: String = "No confirmed RNI ordnance telemetry"
	var classified_title: bool = false

	var m01_intel: bool = campaign != null and bool(campaign.get("m01_intel_captured"))
	var comp: Dictionary = campaign.get("completed_missions") if campaign != null and campaign.get("completed_missions") is Dictionary else {}
	var m02b_info: Dictionary = comp.get("mission_02b", {}) if comp.get("mission_02b") is Dictionary else {}
	var m02b_boarded: bool = bool(m02b_info.get("gamma_boarded", false))
	var veridian_seen: bool = campaign != null and bool(campaign.get("veridian_event_seen"))
	var m03_unlocked: bool = campaign != null and campaign.has_method("is_mission_unlocked") and campaign.is_mission_unlocked("mission_03")

	# Classified Republic prototype check (RANS-M3 Glaive stays classified until Act II / M03)
	if mid == "rans_glaive":
		if veridian_seen or m03_unlocked or comp.has("mission_03"):
			return {
				"tier": Tier.CONFIRMED,
				"source": "BUWEAPS Emergency Prototype Dossier (Dr. Lindqvist)",
				"classified_title": false
			}
		return {
			"tier": Tier.UNCONFIRMED,
			"source": "CLASSIFIED — BUWEAPS Black Program (No Clearance)",
			"classified_title": true
		}
	if mid == "rans_mirage_ew":
		var dauntless_seen_w: bool = campaign != null and bool(campaign.get("dauntless_event_seen"))
		if dauntless_seen_w:
			return {
				"tier": Tier.CONFIRMED,
				"source": "BUWEAPS EW Penetration-Aid Dossier (Dr. Lindqvist)",
				"classified_title": false
			}
		return {
			"tier": Tier.UNCONFIRMED,
			"source": "CLASSIFIED — BUWEAPS Project Mirage (No Clearance)",
			"classified_title": true
		}

	# 1. Own or friendly faction -> CONFIRMED hard facts (USFN is NOT friendly)
	if is_friendly_faction(fid):
		tier = Tier.CONFIRMED
		if fid == "RANS":
			source = "BUWEAPS Standard Issue Ordnance Specification"
		else:
			source = "Allied Defense Accord — Shared Ordnance Specification"
		return {"tier": tier, "source": source, "classified_title": false}

	# 2. Marine Boarding capture -> CONFIRMED hard facts
	if campaign != null and campaign.has_method("has_boarded_weapon") and campaign.has_boarded_weapon(mid):
		return {
			"tier": Tier.CONFIRMED,
			"source": "Captured Magazine & Guidance Cores (Marine Boarding)",
			"classified_title": false
		}

	# 3. Mission-flag / neutral intelligence (never auto-CONFIRMED for USFN/KSDF/TDF/VHN/ASHARI)
	match mid:
		"vhn_iron_pike", "vhn_talon_cm":
			if m01_intel or m02b_boarded:
				tier = Tier.CONFIRMED
				source = "Captured Magazine & Guidance Cores (Act I Boarding)"
			else:
				tier = Tier.PARTIAL
				source = "Oakhaven Armistice Border Telemetry (Warhead/ECCM Unconfirmed)"
		"vhn_scythe":
			if veridian_seen or m03_unlocked:
				tier = Tier.ESTIMATED
				source = "Veridian Survivor Sensor Logs — Exact Warhead & ECCM Unknown"
			else:
				tier = Tier.UNCONFIRMED
				source = "No RNI Record"
		"ksdf_hayabusa":
			tier = Tier.PARTIAL
			source = "Kagura Arms Exhibition & Treaty Telemetry (Guidance Classified)"
		"usfn_aegis_xii":
			# USFN is explicitly NOT friendly -> never auto-CONFIRMED
			tier = Tier.ESTIMATED
			source = "Diplomatic Attaché Brief (Haven-7 Patrols — No Tech Sharing)"
		"tdf_frontier":
			tier = Tier.ESTIMATED
			source = "Frontier Arms Trade Estimates"
		"ashari_viper":
			tier = Tier.UNCONFIRMED
			source = "Unverified Merchant Distress Fragments"
		_:
			tier = Tier.UNCONFIRMED
			source = "No Confirmed RNI Ordnance Telemetry"

	return {"tier": tier, "source": source, "classified_title": classified_title}


# Resolves a single metric dictionary: {"text": String, "raw": Variant, "tier": int}
static func resolve_metric(
	item_id: String,
	tier: int,
	metric_key: String,
	raw_value: Variant,
	formatted_value: String,
	is_observable: bool,
	is_weapon: bool = false
) -> Dictionary:
	if tier == Tier.CONFIRMED:
		return {"text": formatted_value, "raw": raw_value, "tier": Tier.CONFIRMED}
	if tier == Tier.PARTIAL:
		if is_observable:
			return {"text": formatted_value, "raw": raw_value, "tier": Tier.CONFIRMED}
		return {"text": "???", "raw": null, "tier": Tier.UNCONFIRMED}
	if tier == Tier.ESTIMATED:
		var est_map: Dictionary = WEAPON_ESTIMATES if is_weapon else SHIP_ESTIMATES
		var item_est: Dictionary = est_map.get(item_id, {})
		if item_est.has(metric_key):
			return {"text": str(item_est[metric_key]), "raw": null, "tier": Tier.ESTIMATED}
		return {"text": "???", "raw": null, "tier": Tier.UNCONFIRMED}
	return {"text": "???", "raw": null, "tier": Tier.UNCONFIRMED}


static func get_concept_texture(item_id: String, is_weapon: bool) -> Texture2D:
	var table: Dictionary = WEAPON_CONCEPT_ART if is_weapon else SHIP_CONCEPT_ART
	var path: String = str(table.get(item_id, ""))
	if path.is_empty():
		return null
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			return res as Texture2D
	var abs_path: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img: Image = Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


static func get_tactical_note(item_id: String, tier: int, is_weapon: bool) -> String:
	if tier == Tier.UNCONFIRMED:
		if is_weapon:
			return "No verified ordnance telemetry on file. Capture enemy guidance cores via Marine boarding or mission intelligence to unlock hard specifications."
		return "Insufficient RNI telemetry. Capture enemy nav-cores via Marine boarding or mission intelligence to populate hard hull specifications."
	var table: Dictionary = WEAPON_NOTES if is_weapon else SHIP_NOTES
	return str(table.get(item_id, "Standard RNI catalog entry."))
