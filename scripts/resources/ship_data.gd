class_name ShipData
extends Resource

@export var ship_id: String = ""
@export var display_name: String = ""
@export var faction_id: String = "RANS"
@export var hull_class: String = "DD"
@export var class_name_label: String = ""
@export var role: String = ""
@export var iff_origin: String = "Allied Independent Republic"
@export var transponder_status: String = "Verified"

# Survivability (Sidewalls + Armor + Internal Structure)
@export var max_hull_hp: float = 100.0
@export var max_sidewall_hp: float = 100.0
@export var sidewall_regen_per_s: float = 0.05
@export var armor_rating: float = 0.20

# Propulsion & Newtonian Maneuverability
@export var max_acceleration_mps2: float = 25000.0
@export var max_acceleration_g: float = 430.0
@export var max_speed_c: float = 0.01
@export var turnover_time_s: float = 16.0
@export var roll_time_s: float = 10.0

# Ordnance Tubes, Magazines & Close-Range Energy Weapons
@export var broadside_tubes: int = 4
@export var missile_magazine_capacity: int = 24
@export var external_pod_racks: int = 0
@export var tube_reload_seconds: float = 18.0
@export var cm_tubes: int = 4
@export var cm_magazine_capacity: int = 12
@export var primary_missile_id: String = "rans_starlance"
@export var counter_missile_id: String = "rans_sparrow_cm"
@export var energy_weapon_dps: float = 12.0
@export var energy_range_lm: float = 1.5

# Point Defense & Sensors
@export var base_pd_probability: float = 0.25
@export var screen_pd_bonus: float = 0.35
@export var sensor_strength_passive: float = 8.0
@export var sensor_strength_active: float = 16.0


func get_broadside_salvos_capacity() -> int:
	return maxi(1, int(floor(float(missile_magazine_capacity) / float(maxi(1, broadside_tubes)))))


static func create(config: Dictionary) -> Resource:
	var data: Resource = new()
	data.ship_id = config.get("ship_id", "")
	data.display_name = config.get("display_name", "")
	data.faction_id = config.get("faction_id", "RANS")
	data.hull_class = config.get("hull_class", "DD")
	data.class_name_label = config.get("class_name_label", "")
	data.role = config.get("role", "")
	data.iff_origin = config.get("iff_origin", "Allied Independent Republic")
	data.transponder_status = config.get("transponder_status", "Verified")
	data.max_hull_hp = config.get("max_hull_hp", 100.0)
	data.max_sidewall_hp = config.get("max_sidewall_hp", 100.0)
	data.sidewall_regen_per_s = config.get("sidewall_regen_per_s", 0.05)
	data.armor_rating = config.get("armor_rating", 0.20)
	data.max_acceleration_g = config.get("max_acceleration_g", 430.0)
	data.max_acceleration_mps2 = config.get("max_acceleration_mps2", data.max_acceleration_g * 65.0)
	data.max_speed_c = config.get("max_speed_c", 0.01)
	data.turnover_time_s = config.get("turnover_time_s", 16.0)
	data.roll_time_s = config.get("roll_time_s", 10.0)
	data.broadside_tubes = config.get("broadside_tubes", 4)
	data.missile_magazine_capacity = config.get("missile_magazine_capacity", 24)
	data.external_pod_racks = config.get("external_pod_racks", 0)
	data.tube_reload_seconds = config.get("tube_reload_seconds", 18.0)
	data.cm_tubes = config.get("cm_tubes", 4)
	data.cm_magazine_capacity = config.get("cm_magazine_capacity", 12)
	data.primary_missile_id = config.get("primary_missile_id", "rans_starlance")
	data.counter_missile_id = config.get("counter_missile_id", "rans_sparrow_cm")
	data.energy_weapon_dps = config.get("energy_weapon_dps", 12.0)
	data.energy_range_lm = config.get("energy_range_lm", 1.5)
	data.base_pd_probability = config.get("base_pd_probability", 0.25)
	data.screen_pd_bonus = config.get("screen_pd_bonus", 0.35)
	data.sensor_strength_passive = config.get("sensor_strength_passive", 8.0)
	data.sensor_strength_active = config.get("sensor_strength_active", 16.0)
	return data


static func create_catalog() -> Dictionary:
	return {
		"rans_spectre_ff": create({
			"ship_id": "rans_spectre_ff",
			"display_name": "RANS Spectre (FF-19)",
			"faction_id": "RANS",
			"hull_class": "FF",
			"class_name_label": "Spectre-class Scout Frigate",
			"role": "Recon, EW Jammer & Ghost-Decoy Picket",
			"max_hull_hp": 60.0,
			"max_sidewall_hp": 65.0,
			"sidewall_regen_per_s": 0.055,
			"armor_rating": 0.15,
			"max_acceleration_g": 560.0,
			"max_acceleration_mps2": 34000.0,
			"turnover_time_s": 10.0,
			"roll_time_s": 6.0,
			"broadside_tubes": 2,
			"missile_magazine_capacity": 12,
			"tube_reload_seconds": 15.0,
			"cm_tubes": 2,
			"cm_magazine_capacity": 8,
			"primary_missile_id": "rans_starlance",
			"counter_missile_id": "rans_sparrow_cm",
			"energy_weapon_dps": 1.2,
			"base_pd_probability": 0.22,
			"sensor_strength_passive": 14.0,
			"sensor_strength_active": 24.0
		}),
		"rans_destroyer": create({
			"ship_id": "rans_destroyer",
			"display_name": "RANS Spitfire / Gallant (DD)",
			"faction_id": "RANS",
			"hull_class": "DD",
			"class_name_label": "Courageous-class Destroyer",
			"role": "Counter-Missile Screen & Strike Escort",
			"max_hull_hp": 80.0,
			"max_sidewall_hp": 85.0,
			"sidewall_regen_per_s": 0.05,
			"armor_rating": 0.20,
			"max_acceleration_g": 490.0,
			"max_acceleration_mps2": 30000.0,
			"turnover_time_s": 13.0,
			"roll_time_s": 8.0,
			"broadside_tubes": 4,
			"missile_magazine_capacity": 16,
			"tube_reload_seconds": 16.0,
			"cm_tubes": 4,
			"cm_magazine_capacity": 16,
			"primary_missile_id": "rans_starlance",
			"counter_missile_id": "rans_sparrow_cm",
			"energy_weapon_dps": 2.0,
			"base_pd_probability": 0.30,
			"sensor_strength_passive": 10.0,
			"sensor_strength_active": 18.0
		}),
		"rans_warspite_cl": create({
			"ship_id": "rans_warspite_cl",
			"display_name": "RANS Warspite (CL-14)",
			"faction_id": "RANS",
			"hull_class": "CL",
			"class_name_label": "Vanguard-class Light Cruiser",
			"role": "Task Group Flagship & Standoff Striker",
			"max_hull_hp": 100.0,
			"max_sidewall_hp": 110.0,
			"sidewall_regen_per_s": 0.06,
			"armor_rating": 0.25,
			"max_acceleration_g": 430.0,
			"max_acceleration_mps2": 28000.0,
			"turnover_time_s": 16.0,
			"roll_time_s": 10.0,
			"broadside_tubes": 6,
			"missile_magazine_capacity": 36,
			"external_pod_racks": 1,
			"tube_reload_seconds": 18.0,
			"cm_tubes": 4,
			"cm_magazine_capacity": 12,
			"primary_missile_id": "rans_starlance",
			"counter_missile_id": "rans_sparrow_cm",
			"energy_weapon_dps": 3.5,
			"base_pd_probability": 0.25,
			"sensor_strength_passive": 11.0,
			"sensor_strength_active": 20.0
		}),
		"rans_aegis_bc": create({
			"ship_id": "rans_aegis_bc",
			"display_name": "RANS Aegis (BC-04)",
			"faction_id": "RANS",
			"hull_class": "BC",
			"class_name_label": "Aegis-class Battlecruiser",
			"role": "Heavy Broadside Anchor & Squadron Flagship",
			"max_hull_hp": 185.0,
			"max_sidewall_hp": 175.0,
			"sidewall_regen_per_s": 0.065,
			"armor_rating": 0.38,
			"max_acceleration_g": 360.0,
			"max_acceleration_mps2": 23000.0,
			"turnover_time_s": 22.0,
			"roll_time_s": 14.0,
			"broadside_tubes": 8,
			"missile_magazine_capacity": 64,
			"external_pod_racks": 2,
			"tube_reload_seconds": 19.0,
			"cm_tubes": 6,
			"cm_magazine_capacity": 24,
			"primary_missile_id": "rans_starlance",
			"counter_missile_id": "rans_sparrow_cm",
			"energy_weapon_dps": 6.2,
			"base_pd_probability": 0.32,
			"sensor_strength_passive": 13.0,
			"sensor_strength_active": 22.0
		}),
		"rans_tempest_bb": create({
			"ship_id": "rans_tempest_bb",
			"display_name": "RANS Tempest (BB-01)",
			"faction_id": "RANS",
			"hull_class": "BB",
			"class_name_label": "Tempest-class Strike Battleship",
			"role": "Wall-of-Battle Flagship & Pod-Salvo Anchor",
			"max_hull_hp": 260.0,
			"max_sidewall_hp": 240.0,
			"sidewall_regen_per_s": 0.075,
			"armor_rating": 0.48,
			"max_acceleration_g": 270.0,
			"max_acceleration_mps2": 17000.0,
			"turnover_time_s": 28.0,
			"roll_time_s": 20.0,
			"broadside_tubes": 12,
			"missile_magazine_capacity": 96,
			"external_pod_racks": 4,
			"tube_reload_seconds": 20.0,
			"cm_tubes": 8,
			"cm_magazine_capacity": 36,
			"primary_missile_id": "rans_glaive",
			"counter_missile_id": "rans_sparrow_cm",
			"energy_weapon_dps": 8.5,
			"base_pd_probability": 0.36,
			"sensor_strength_passive": 15.0,
			"sensor_strength_active": 26.0
		}),
		"vhn_raider_dd": create({
			"ship_id": "vhn_raider_dd",
			"display_name": "VHN Raider Destroyer",
			"faction_id": "VHN",
			"hull_class": "DD",
			"class_name_label": "Jackal-class Raider Destroyer",
			"role": "Fast-Attack Flanker & Picket",
			"iff_origin": "Vaelor Hegemony",
			"transponder_status": "Dark / Unflagged",
			"max_hull_hp": 70.0,
			"max_sidewall_hp": 55.0,
			"sidewall_regen_per_s": 0.025,
			"armor_rating": 0.24,
			"max_acceleration_g": 440.0,
			"max_acceleration_mps2": 27000.0,
			"turnover_time_s": 16.0,
			"roll_time_s": 11.0,
			"broadside_tubes": 4,
			"missile_magazine_capacity": 8,
			"tube_reload_seconds": 25.0,
			"cm_tubes": 2,
			"cm_magazine_capacity": 4,
			"primary_missile_id": "vhn_iron_pike",
			"counter_missile_id": "vhn_talon_cm",
			"energy_weapon_dps": 2.0,
			"base_pd_probability": 0.20,
			"sensor_strength_passive": 7.0,
			"sensor_strength_active": 13.0
		}),
		"vhn_raider_bc": create({
			"ship_id": "vhn_raider_bc",
			"display_name": "VHN Raider Battlecruiser",
			"faction_id": "VHN",
			"hull_class": "BC",
			"class_name_label": "Ironclad-class Raider Battlecruiser",
			"role": "Heavy Commerce Raider & Broadside Brawler",
			"iff_origin": "Vaelor Hegemony",
			"transponder_status": "Dark / Unflagged",
			"max_hull_hp": 140.0,
			"max_sidewall_hp": 95.0,
			"sidewall_regen_per_s": 0.035,
			"armor_rating": 0.45,
			"max_acceleration_g": 340.0,
			"max_acceleration_mps2": 21000.0,
			"turnover_time_s": 24.0,
			"roll_time_s": 16.0,
			"broadside_tubes": 6,
			"missile_magazine_capacity": 18,
			"tube_reload_seconds": 26.0,
			"cm_tubes": 4,
			"cm_magazine_capacity": 12,
			"primary_missile_id": "vhn_iron_pike",
			"counter_missile_id": "vhn_talon_cm",
			"energy_weapon_dps": 4.2,
			"base_pd_probability": 0.22,
			"sensor_strength_passive": 7.5,
			"sensor_strength_active": 14.0
		}),
		"vhn_hammerfall_ca": create({
			"ship_id": "vhn_hammerfall_ca",
			"display_name": "VHN Hammerfall (Heavy Anchor)",
			"faction_id": "VHN",
			"hull_class": "CA",
			"class_name_label": "Bastion-class Heavy Cruiser / DN-Lite",
			"role": "Orbital Defense Anchor & Heavy Broadside",
			"iff_origin": "Vaelor Hegemony",
			"transponder_status": "Military",
			"max_hull_hp": 200.0,
			"max_sidewall_hp": 130.0,
			"sidewall_regen_per_s": 0.04,
			"armor_rating": 0.55,
			"max_acceleration_g": 260.0,
			"max_acceleration_mps2": 15000.0,
			"turnover_time_s": 30.0,
			"roll_time_s": 22.0,
			"broadside_tubes": 10,
			"missile_magazine_capacity": 64,
			"tube_reload_seconds": 24.0,
			"cm_tubes": 6,
			"cm_magazine_capacity": 24,
			"primary_missile_id": "vhn_iron_pike",
			"counter_missile_id": "vhn_talon_cm",
			"energy_weapon_dps": 5.0,
			"base_pd_probability": 0.28,
			"sensor_strength_passive": 8.0,
			"sensor_strength_active": 15.0
		}),
		"vhn_hammerfall_bc": create({
			"ship_id": "vhn_hammerfall_bc",
			"display_name": "VHN Hammerfall (BC)",
			"faction_id": "VHN",
			"hull_class": "BC",
			"class_name_label": "Hammerfall-class Heavy Battlecruiser",
			"role": "Armored Siege Brawler & Long-Range Striker",
			"iff_origin": "Vaelor Hegemony",
			"transponder_status": "Military",
			"max_hull_hp": 220.0,
			"max_sidewall_hp": 145.0,
			"sidewall_regen_per_s": 0.042,
			"armor_rating": 0.56,
			"max_acceleration_g": 285.0,
			"max_acceleration_mps2": 17500.0,
			"turnover_time_s": 27.0,
			"roll_time_s": 19.0,
			"broadside_tubes": 10,
			"missile_magazine_capacity": 72,
			"tube_reload_seconds": 23.0,
			"cm_tubes": 6,
			"cm_magazine_capacity": 24,
			"primary_missile_id": "vhn_scythe",
			"counter_missile_id": "vhn_talon_cm",
			"energy_weapon_dps": 6.5,
			"base_pd_probability": 0.28,
			"sensor_strength_passive": 8.5,
			"sensor_strength_active": 16.0
		}),
		"vhn_tyrant_bb": create({
			"ship_id": "vhn_tyrant_bb",
			"display_name": "VHN Tyrant (BB-01)",
			"faction_id": "VHN",
			"hull_class": "BB",
			"class_name_label": "Tyrant-class Ironclad Dreadnought",
			"role": "Wall-of-Battle Flagship & Siege Dreadnought",
			"iff_origin": "Vaelor Hegemony",
			"transponder_status": "Military",
			"max_hull_hp": 320.0,
			"max_sidewall_hp": 210.0,
			"sidewall_regen_per_s": 0.05,
			"armor_rating": 0.62,
			"max_acceleration_g": 215.0,
			"max_acceleration_mps2": 13000.0,
			"turnover_time_s": 34.0,
			"roll_time_s": 26.0,
			"broadside_tubes": 14,
			"missile_magazine_capacity": 112,
			"tube_reload_seconds": 24.0,
			"cm_tubes": 8,
			"cm_magazine_capacity": 32,
			"primary_missile_id": "vhn_scythe",
			"counter_missile_id": "vhn_talon_cm",
			"energy_weapon_dps": 9.2,
			"base_pd_probability": 0.30,
			"sensor_strength_passive": 9.0,
			"sensor_strength_active": 17.0
		}),
		"vhn_dominion_lha": create({
			"ship_id": "vhn_dominion_lha",
			"display_name": "VHN Dominion (LHA-01)",
			"faction_id": "VHN",
			"hull_class": "LHA",
			"class_name_label": "Dominion-class Amphibious Assault Ship",
			"role": "Planetary Invasion Carrier & Orbital Drop Flagship",
			"iff_origin": "Vaelor Hegemony",
			"transponder_status": "Military",
			"max_hull_hp": 240.0,
			"max_sidewall_hp": 140.0,
			"sidewall_regen_per_s": 0.04,
			"armor_rating": 0.48,
			"max_acceleration_g": 210.0,
			"max_acceleration_mps2": 12500.0,
			"turnover_time_s": 32.0,
			"roll_time_s": 24.0,
			"broadside_tubes": 4,
			"missile_magazine_capacity": 24,
			"tube_reload_seconds": 24.0,
			"cm_tubes": 6,
			"cm_magazine_capacity": 30,
			"primary_missile_id": "vhn_iron_pike",
			"counter_missile_id": "vhn_talon_cm",
			"energy_weapon_dps": 3.0,
			"base_pd_probability": 0.34,
			"sensor_strength_passive": 8.0,
			"sensor_strength_active": 15.0
		}),
		"vhn_assault_lander": create({
			"ship_id": "vhn_assault_lander",
			"display_name": "VHN Assault Lander",
			"faction_id": "VHN",
			"hull_class": "LANDER",
			"class_name_label": "Vaelor Orbital Troop Dropship",
			"role": "Planetary Troop Insertion & Surface Occupation",
			"iff_origin": "Vaelor Hegemony",
			"transponder_status": "Military",
			"max_hull_hp": 24.0,
			"max_sidewall_hp": 15.0,
			"sidewall_regen_per_s": 0.02,
			"armor_rating": 0.16,
			"max_acceleration_g": 340.0,
			"max_acceleration_mps2": 20000.0,
			"turnover_time_s": 8.0,
			"roll_time_s": 5.0,
			"broadside_tubes": 0,
			"missile_magazine_capacity": 0,
			"tube_reload_seconds": 30.0,
			"cm_tubes": 0,
			"cm_magazine_capacity": 0,
			"primary_missile_id": "vhn_iron_pike",
			"counter_missile_id": "vhn_talon_cm",
			"energy_weapon_dps": 0.6,
			"base_pd_probability": 0.10,
			"sensor_strength_passive": 4.0,
			"sensor_strength_active": 8.0
		}),
		"ksdf_corvette": create({
			"ship_id": "ksdf_corvette",
			"display_name": "KSDF Escort Corvette",
			"faction_id": "KSDF",
			"hull_class": "CT",
			"class_name_label": "Kaze-class Precision Escort",
			"role": "High-Tech Neutral Convoy Escort",
			"iff_origin": "Kagura Commonwealth",
			"transponder_status": "Neutral Treaty Verified",
			"max_hull_hp": 65.0,
			"max_sidewall_hp": 90.0,
			"sidewall_regen_per_s": 0.07,
			"armor_rating": 0.18,
			"max_acceleration_g": 600.0,
			"max_acceleration_mps2": 36000.0,
			"turnover_time_s": 9.0,
			"roll_time_s": 6.0,
			"broadside_tubes": 3,
			"missile_magazine_capacity": 18,
			"tube_reload_seconds": 14.0,
			"cm_tubes": 4,
			"cm_magazine_capacity": 16,
			"primary_missile_id": "ksdf_hayabusa",
			"counter_missile_id": "rans_sparrow_cm",
			"energy_weapon_dps": 2.2,
			"base_pd_probability": 0.38,
			"sensor_strength_passive": 14.0,
			"sensor_strength_active": 24.0
		}),
		"vhn_blockade_runner": create({
			"ship_id": "vhn_blockade_runner",
			"display_name": "Starlight Merchant (Q-Ship)",
			"faction_id": "VHN",
			"hull_class": "Q-SHIP",
			"class_name_label": "Disguised Vaelor Munitions Transport",
			"role": "Clandestine Logistics & Blockade Runner",
			"iff_origin": "Spoofed Talos Transponder",
			"transponder_status": "Forged",
			"max_hull_hp": 95.0,
			"max_sidewall_hp": 65.0,
			"sidewall_regen_per_s": 0.025,
			"armor_rating": 0.25,
			"max_acceleration_g": 240.0,
			"max_acceleration_mps2": 7500.0,
			"max_speed_c": 0.015,
			"turnover_time_s": 28.0,
			"roll_time_s": 20.0,
			"broadside_tubes": 4,
			"missile_magazine_capacity": 8,
			"tube_reload_seconds": 26.0,
			"cm_tubes": 2,
			"cm_magazine_capacity": 4,
			"primary_missile_id": "vhn_iron_pike",
			"counter_missile_id": "vhn_talon_cm",
			"energy_weapon_dps": 1.5,
			"base_pd_probability": 0.18,
			"sensor_strength_passive": 6.0,
			"sensor_strength_active": 11.0
		}),
		"usfn_patrol_cruiser": create({
			"ship_id": "usfn_patrol_cruiser",
			"display_name": "USFN Arbiter (Concordia-class CA)",
			"faction_id": "USFN",
			"hull_class": "CA",
			"class_name_label": "Concordia-class Frontier Patrol Cruiser",
			"role": "Federal Treaty Enforcement & Diplomatic Flagship",
			"iff_origin": "United Star Federation",
			"transponder_status": "Federal Treaty Verified",
			"max_hull_hp": 190.0,
			"max_sidewall_hp": 165.0,
			"sidewall_regen_per_s": 0.055,
			"armor_rating": 0.42,
			"max_acceleration_g": 330.0,
			"max_acceleration_mps2": 21000.0,
			"turnover_time_s": 22.0,
			"roll_time_s": 14.0,
			"broadside_tubes": 8,
			"missile_magazine_capacity": 56,
			"tube_reload_seconds": 20.0,
			"cm_tubes": 6,
			"cm_magazine_capacity": 24,
			"primary_missile_id": "usfn_aegis_xii",
			"counter_missile_id": "rans_sparrow_cm",
			"energy_weapon_dps": 5.6,
			"base_pd_probability": 0.30,
			"sensor_strength_passive": 10.5,
			"sensor_strength_active": 19.0
		}),
		"usfn_destroyer": create({
			"ship_id": "usfn_destroyer",
			"display_name": "USFN Valour (Valour-class DD)",
			"faction_id": "USFN",
			"hull_class": "DD",
			"class_name_label": "Valour-class Treaty Patrol Destroyer",
			"role": "Federal Fleet Escort & Border Picket",
			"iff_origin": "United Star Federation",
			"transponder_status": "Federal Treaty Verified",
			"max_hull_hp": 95.0,
			"max_sidewall_hp": 90.0,
			"sidewall_regen_per_s": 0.05,
			"armor_rating": 0.26,
			"max_acceleration_g": 450.0,
			"max_acceleration_mps2": 28000.0,
			"turnover_time_s": 14.0,
			"roll_time_s": 9.0,
			"broadside_tubes": 4,
			"missile_magazine_capacity": 24,
			"tube_reload_seconds": 18.0,
			"cm_tubes": 4,
			"cm_magazine_capacity": 16,
			"primary_missile_id": "usfn_aegis_xii",
			"counter_missile_id": "rans_sparrow_cm",
			"energy_weapon_dps": 2.4,
			"base_pd_probability": 0.28,
			"sensor_strength_passive": 9.5,
			"sensor_strength_active": 17.5
		}),
		"usfn_fast_picket": create({
			"ship_id": "usfn_fast_picket",
			"display_name": "USFN Herald (Mercury-class PKT)",
			"faction_id": "USFN",
			"hull_class": "PKT",
			"class_name_label": "Mercury-class Fast Diplomatic Courier",
			"role": "Unarmed High-G Diplomatic Courier & Fact-Finding Picket",
			"iff_origin": "United Star Federation",
			"transponder_status": "Federal Diplomatic Immunity",
			"max_hull_hp": 70.0,
			"max_sidewall_hp": 60.0,
			"sidewall_regen_per_s": 0.045,
			"armor_rating": 0.14,
			"max_acceleration_g": 580.0,
			"max_acceleration_mps2": 36000.0,
			"max_speed_c": 0.11,
			"turnover_time_s": 8.0,
			"roll_time_s": 5.0,
			"broadside_tubes": 0,
			"missile_magazine_capacity": 0,
			"tube_reload_seconds": 30.0,
			"cm_tubes": 0,
			"cm_magazine_capacity": 0,
			"primary_missile_id": "usfn_aegis_xii",
			"counter_missile_id": "rans_sparrow_cm",
			"energy_weapon_dps": 0.0,
			"base_pd_probability": 0.12,
			"sensor_strength_passive": 12.0,
			"sensor_strength_active": 20.0
		})
	}
