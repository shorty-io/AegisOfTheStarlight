class_name MissileData
extends Resource

@export var missile_id: String = ""
@export var display_name: String = ""
@export var faction_id: String = "RANS"
@export var is_counter_missile: bool = false
@export var is_ew_decoy: bool = false
@export var decoy_ghost_multiplier: int = 1
@export var cm_pd_confusion_bonus: float = 0.0
@export var drive_stages: int = 2
@export var speed_c: float = 0.4
@export var max_range_lm: float = 7.5
@export var burn_duration_s: float = 210.0
@export var acceleration_g: float = 42000.0
@export var tracking_eccm: float = 0.85
@export var base_hit_probability: float = 0.8
@export var warhead_damage: float = 35.0
@export var armor_penetration: float = 0.45
@export var pd_evasion: float = 0.10
@export var pn_navigation_constant: float = 3.0
@export var max_lateral_acceleration_mps2: float = 400000.0
@export var salvo_size: int = 4
@export var lateral_spread_lm: float = 0.06


func get_effective_armor_mitigation(target_armor_rating: float) -> float:
	# Armor penetration reduces the target's effective hull armor mitigation
	return clampf(target_armor_rating * (1.0 - armor_penetration), 0.0, 0.75)


static func create(config: Dictionary) -> Resource:
	var data: Resource = new()
	data.missile_id = config.get("missile_id", "")
	data.display_name = config.get("display_name", "")
	data.faction_id = config.get("faction_id", "RANS")
	data.is_counter_missile = config.get("is_counter_missile", false)
	data.is_ew_decoy = config.get("is_ew_decoy", false)
	data.decoy_ghost_multiplier = config.get("decoy_ghost_multiplier", 1)
	data.cm_pd_confusion_bonus = config.get("cm_pd_confusion_bonus", 0.0)
	data.drive_stages = config.get("drive_stages", 2)
	data.speed_c = config.get("speed_c", 0.4)
	data.max_range_lm = config.get("max_range_lm", 7.5)
	data.burn_duration_s = config.get("burn_duration_s", 210.0)
	data.acceleration_g = config.get("acceleration_g", 42000.0)
	data.tracking_eccm = config.get("tracking_eccm", 0.85)
	data.base_hit_probability = config.get("base_hit_probability", 0.8)
	data.warhead_damage = config.get("warhead_damage", 35.0)
	data.armor_penetration = config.get("armor_penetration", 0.45)
	data.pd_evasion = config.get("pd_evasion", 0.10)
	data.pn_navigation_constant = config.get("pn_navigation_constant", 3.0)
	data.max_lateral_acceleration_mps2 = config.get("max_lateral_acceleration_mps2", 400000.0)
	data.salvo_size = config.get("salvo_size", 4)
	data.lateral_spread_lm = config.get("lateral_spread_lm", 0.06)
	return data


static func create_catalog() -> Dictionary:
	return {
		"rans_starlance": create({
			"missile_id": "rans_starlance",
			"display_name": "Mk-14 Starlance (Single-Stage)",
			"faction_id": "RANS",
			"drive_stages": 1,
			"speed_c": 0.52,
			"max_range_lm": 7.5,
			"burn_duration_s": 210.0,
			"acceleration_g": 42000.0,
			"tracking_eccm": 0.85,
			"base_hit_probability": 0.90,
			"warhead_damage": 58.0,
			"armor_penetration": 0.55,
			"pd_evasion": 0.16,
			"pn_navigation_constant": 3.4,
			"max_lateral_acceleration_mps2": 440000.0,
			"salvo_size": 6
		}),
		"rans_glaive": create({
			"missile_id": "rans_glaive",
			"display_name": "RANS-M3 Glaive (Emergency 2-Stage)",
			"faction_id": "RANS",
			"drive_stages": 2,
			"speed_c": 0.58,
			"max_range_lm": 10.2,
			"burn_duration_s": 285.0,
			"acceleration_g": 50000.0,
			"tracking_eccm": 0.90,
			"base_hit_probability": 0.92,
			"warhead_damage": 62.0,
			"armor_penetration": 0.60,
			"pd_evasion": 0.20,
			"pn_navigation_constant": 3.6,
			"max_lateral_acceleration_mps2": 500000.0,
			"salvo_size": 6
		}),
		"rans_mirage_ew": create({
			"missile_id": "rans_mirage_ew",
			"display_name": "RANS-EW Mirage (Ghost Pen-Aid)",
			"faction_id": "RANS",
			"is_ew_decoy": true,
			"decoy_ghost_multiplier": 4,
			"cm_pd_confusion_bonus": 0.35,
			"drive_stages": 2,
			"speed_c": 0.58,
			"max_range_lm": 10.2,
			"burn_duration_s": 285.0,
			"acceleration_g": 50000.0,
			"tracking_eccm": 0.96,
			"base_hit_probability": 0.0,
			"warhead_damage": 0.0,
			"armor_penetration": 0.0,
			"pd_evasion": 0.32,
			"pn_navigation_constant": 3.6,
			"max_lateral_acceleration_mps2": 520000.0,
			"salvo_size": 4
		}),
		"rans_sparrow_cm": create({
			"missile_id": "rans_sparrow_cm",
			"display_name": "Mk-9 Sparrow Counter-Missile",
			"faction_id": "RANS",
			"is_counter_missile": true,
			"drive_stages": 1,
			"speed_c": 0.56,
			"max_range_lm": 3.2,
			"burn_duration_s": 75.0,
			"acceleration_g": 68000.0,
			"tracking_eccm": 0.88,
			"base_hit_probability": 0.62,
			"warhead_damage": 0.0,
			"pn_navigation_constant": 4.0,
			"max_lateral_acceleration_mps2": 620000.0,
			"salvo_size": 4
		}),
		"vhn_iron_pike": create({
			"missile_id": "vhn_iron_pike",
			"display_name": "Iron Pike Mk-IV (Heavy)",
			"faction_id": "VHN",
			"drive_stages": 1,
			"speed_c": 0.34,
			"max_range_lm": 5.8,
			"burn_duration_s": 175.0,
			"acceleration_g": 31000.0,
			"tracking_eccm": 0.55,
			"base_hit_probability": 0.78,
			"warhead_damage": 42.0,
			"armor_penetration": 0.35,
			"pd_evasion": 0.04,
			"pn_navigation_constant": 2.7,
			"max_lateral_acceleration_mps2": 320000.0,
			"salvo_size": 8
		}),
		"vhn_scythe": create({
			"missile_id": "vhn_scythe",
			"display_name": "VHN-M2 Scythe (2-Stage)",
			"faction_id": "VHN",
			"drive_stages": 2,
			"speed_c": 0.50,
			"max_range_lm": 9.4,
			"burn_duration_s": 265.0,
			"acceleration_g": 44000.0,
			"tracking_eccm": 0.72,
			"base_hit_probability": 0.85,
			"warhead_damage": 52.0,
			"armor_penetration": 0.52,
			"pd_evasion": 0.15,
			"pn_navigation_constant": 3.3,
			"max_lateral_acceleration_mps2": 430000.0,
			"salvo_size": 8
		}),
		"vhn_talon_cm": create({
			"missile_id": "vhn_talon_cm",
			"display_name": "Talon Cluster Interceptor",
			"faction_id": "VHN",
			"is_counter_missile": true,
			"drive_stages": 1,
			"speed_c": 0.48,
			"max_range_lm": 2.4,
			"burn_duration_s": 60.0,
			"acceleration_g": 52000.0,
			"tracking_eccm": 0.58,
			"base_hit_probability": 0.45,
			"warhead_damage": 0.0,
			"pn_navigation_constant": 3.1,
			"max_lateral_acceleration_mps2": 450000.0,
			"salvo_size": 4
		}),
		"ksdf_hayabusa": create({
			"missile_id": "ksdf_hayabusa",
			"display_name": "Hayabusa-9 (3-Stage Standoff)",
			"faction_id": "KSDF",
			"drive_stages": 3,
			"speed_c": 0.52,
			"max_range_lm": 9.2,
			"burn_duration_s": 260.0,
			"acceleration_g": 48000.0,
			"tracking_eccm": 0.95,
			"base_hit_probability": 0.90,
			"warhead_damage": 30.0,
			"armor_penetration": 0.55,
			"pd_evasion": 0.22,
			"pn_navigation_constant": 3.8,
			"max_lateral_acceleration_mps2": 520000.0,
			"salvo_size": 4
		}),
		"csdf_claymore": create({
			"missile_id": "csdf_claymore",
			"display_name": "Claymore-VII (2-Stage)",
			"faction_id": "CSDF",
			"drive_stages": 2,
			"speed_c": 0.42,
			"max_range_lm": 7.0,
			"burn_duration_s": 200.0,
			"acceleration_g": 38000.0,
			"tracking_eccm": 0.80,
			"base_hit_probability": 0.80,
			"warhead_damage": 36.0,
			"armor_penetration": 0.40,
			"pd_evasion": 0.12,
			"salvo_size": 4
		}),
		"usfn_aegis_xii": create({
			"missile_id": "usfn_aegis_xii",
			"display_name": "Aegis-XII Heavy Standoff",
			"faction_id": "USFN",
			"drive_stages": 2,
			"speed_c": 0.44,
			"max_range_lm": 8.0,
			"burn_duration_s": 230.0,
			"acceleration_g": 36000.0,
			"tracking_eccm": 0.75,
			"base_hit_probability": 0.82,
			"warhead_damage": 48.0,
			"armor_penetration": 0.50,
			"pd_evasion": 0.08,
			"salvo_size": 8
		}),
		"tdf_frontier": create({
			"missile_id": "tdf_frontier",
			"display_name": "Frontier-III Export",
			"faction_id": "TDF",
			"drive_stages": 1,
			"speed_c": 0.34,
			"max_range_lm": 4.8,
			"burn_duration_s": 150.0,
			"acceleration_g": 28000.0,
			"tracking_eccm": 0.50,
			"base_hit_probability": 0.68,
			"warhead_damage": 32.0,
			"armor_penetration": 0.25,
			"pd_evasion": 0.05,
			"salvo_size": 4
		}),
		"ashari_viper": create({
			"missile_id": "ashari_viper",
			"display_name": "Viper-X Sprint Ambush",
			"faction_id": "ASHARI",
			"drive_stages": 1,
			"speed_c": 0.43,
			"max_range_lm": 5.5,
			"burn_duration_s": 160.0,
			"acceleration_g": 39000.0,
			"tracking_eccm": 0.65,
			"base_hit_probability": 0.74,
			"warhead_damage": 36.0,
			"armor_penetration": 0.30,
			"pd_evasion": 0.12,
			"salvo_size": 4
		})
	}
