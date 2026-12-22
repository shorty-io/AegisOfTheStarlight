class_name MissionData
extends Resource

const ShipDataScript = preload("res://scripts/resources/ship_data.gd")
const MissileDataScript = preload("res://scripts/resources/missile_data.gd")

@export var mission_id: String = "mission_01"
@export var title: String = "MISSION 01: DIPLOMATIC IMMUNITY"
@export var location: String = "Caledon System, Allied Independent Republic"
@export var objective: String = "Escort diplomatic envoy aboard RANS Warspite"
@export var random_seed: int = 20261213
@export var fixed_step_seconds: float = 0.5
@export var pre_mission_history_seconds: float = 480.0
@export var order_resolution_seconds: float = 60.0
@export var enemy_launch_time_seconds: float = 360.0
@export var destroyer_report_time_seconds: float = 480.0
@export var cruiser_report_time_seconds: float = 840.0
@export var enemy_impact_time_seconds: float = 1560.0
@export var flank_launch_time_seconds: float = 1200.0
@export var flank_report_time_seconds: float = 1320.0
@export var flank_impact_time_seconds: float = 1500.0
@export var flank_salvo_size: int = 2
@export var wave_2_launch_time_seconds: float = 960.0
@export var wave_2_report_time_seconds: float = 1440.0
@export var wave_2_impact_time_seconds: float = 2160.0
@export var wave_2_salvo_size: int = 4
@export var forward_wing_window_end_seconds: float = 1440.0
@export var counter_salvo_charges: int = 2
@export var offensive_salvo_charges: int = 2
@export var warspite_salvo_charges: int = 3
@export var salvo_reload_seconds: float = 120.0
@export var base_enemy_jammer_strength: float = 2.0
@export var base_enemy_decoy_strength: float = 1.0
@export var exposed_counter_ew_jammer_bonus: float = 4.0
@export var counter_ew_light_delay_seconds: float = 120.0
@export var forward_wing_defeated_jammer_reduction: float = 1.0
@export var background_noise: float = 1.0
@export var escort_screen_max_acceleration_mps2: float = 40000.0
@export var flagship_data: Resource
@export var friendly_ships: Array[Resource] = []
@export var enemy_missile_data: Resource
@export var counter_missile_data: Resource
@export var offensive_missile_data: Resource


static func create_mission_01_default(custom_seed: int = 20261213) -> Resource:
	var mission: Resource = new()
	mission.random_seed = custom_seed

	var warspite = ShipDataScript.create({
		"ship_id": "warspite",
		"display_name": "RANS Warspite",
		"hull_class": "CL",
		"class_name_label": "Vanguard-class",
		"role": "Flagship / Diplomatic Escort",
		"max_hull_hp": 100.0,
		"max_sidewall_hp": 100.0,
		"base_pd_probability": 0.25,
		"screen_pd_bonus": 0.35,
		"sensor_strength_passive": 8.0,
		"sensor_strength_active": 16.0
	})
	var spitfire = ShipDataScript.create({
		"ship_id": "spitfire",
		"display_name": "RANS Spitfire",
		"hull_class": "DD",
		"class_name_label": "Escort Destroyer",
		"role": "CM / PD Screen",
		"max_acceleration_mps2": 40000.0
	})
	var gallant = ShipDataScript.create({
		"ship_id": "gallant",
		"display_name": "RANS Gallant",
		"hull_class": "DD",
		"class_name_label": "Escort Destroyer",
		"role": "Strike / Active EW",
		"max_acceleration_mps2": 40000.0
	})

	mission.flagship_data = warspite
	var ships: Array[Resource] = [warspite, spitfire, gallant]
	mission.friendly_ships = ships

	mission.enemy_missile_data = MissileDataScript.create({
		"missile_id": "raider_asm",
		"display_name": "Raider Anti-Ship Salvo",
		"speed_c": 0.4,
		"base_hit_probability": 1.0,
		"warhead_damage": 35.0,
		"salvo_size": 4,
		"lateral_spread_lm": 0.08
	})
	mission.counter_missile_data = MissileDataScript.create({
		"missile_id": "cm_mk1",
		"display_name": "Spitfire Counter-Missile Salvo",
		"speed_c": 0.4,
		"base_hit_probability": 0.8,
		"warhead_damage": 0.0,
		"pn_navigation_constant": 3.0,
		"max_lateral_acceleration_mps2": 400000.0,
		"salvo_size": 4,
		"lateral_spread_lm": 0.04
	})
	mission.offensive_missile_data = MissileDataScript.create({
		"missile_id": "strike_mk1",
		"display_name": "Gallant Strike Salvo",
		"speed_c": 0.4,
		"base_hit_probability": 0.75,
		"warhead_damage": 50.0,
		"pn_navigation_constant": 3.0,
		"max_lateral_acceleration_mps2": 400000.0,
		"salvo_size": 2,
		"lateral_spread_lm": 0.05
	})
	return mission


static func create_mission_02a_starfall(custom_seed: int = 20261221) -> Resource:
	# GDD §8 — Mission 02A: Operation Starfall (Tarsis Reach Deep-Strike Depot Raid)
	var mission: Resource = new()
	mission.mission_id = "mission_02a"
	mission.title = "MISSION 02A: OPERATION STARFALL"
	mission.location = "Tarsis Reach (Vaelor Hegemony Frontier Garrison)"
	mission.objective = "Destroy Depot 09 (Anvil Station) in Tarsis IV orbit and Hyper Out intact"
	mission.random_seed = custom_seed
	# Stealth approach: Anvil Station orbital ghost is mapped at T+00:00; VHN pickets appear at T+02:00
	mission.destroyer_report_time_seconds = 120.0
	mission.cruiser_report_time_seconds = 0.0
	mission.enemy_launch_time_seconds = 1080.0
	mission.enemy_impact_time_seconds = 2280.0
	mission.flank_launch_time_seconds = 900.0
	mission.flank_report_time_seconds = 1020.0
	mission.flank_impact_time_seconds = 1260.0
	mission.wave_2_launch_time_seconds = 1320.0
	mission.wave_2_report_time_seconds = 1680.0
	mission.wave_2_impact_time_seconds = 2400.0
	# Reinforced TG 14.2: Warspite carries +1 External Missile Pod rack (5 salvos total), Spitfire +1 CM
	mission.counter_salvo_charges = 3
	mission.offensive_salvo_charges = 3
	mission.warspite_salvo_charges = 5
	mission.salvo_reload_seconds = 110.0
	mission.base_enemy_jammer_strength = 1.6
	mission.base_enemy_decoy_strength = 0.9

	var catalog: Dictionary = ShipDataScript.create_catalog()
	var warspite = catalog.get("rans_warspite", ShipDataScript.create({
		"ship_id": "warspite",
		"display_name": "RANS Warspite",
		"hull_class": "CL",
		"class_name_label": "Vanguard-class",
		"role": "Flagship / Pod Strike",
		"max_hull_hp": 100.0,
		"max_sidewall_hp": 100.0,
		"base_pd_probability": 0.25,
		"screen_pd_bonus": 0.35,
		"sensor_strength_passive": 8.0,
		"sensor_strength_active": 16.0
	}))
	var spitfire = catalog.get("rans_spitfire", ShipDataScript.create({
		"ship_id": "spitfire",
		"display_name": "RANS Spitfire",
		"hull_class": "DD",
		"class_name_label": "Escort Destroyer",
		"role": "CM / PD Screen",
		"max_acceleration_mps2": 40000.0
	}))
	var gallant = catalog.get("rans_gallant", ShipDataScript.create({
		"ship_id": "gallant",
		"display_name": "RANS Gallant",
		"hull_class": "DD",
		"class_name_label": "Escort Destroyer",
		"role": "Strike / Active EW",
		"max_acceleration_mps2": 40000.0
	}))
	var spectre = catalog.get("rans_spectre", ShipDataScript.create({
		"ship_id": "spectre",
		"display_name": "RANS Spectre",
		"hull_class": "FF",
		"class_name_label": "Scout Frigate",
		"role": "Stealth Picket / EW Ghost Drones",
		"max_acceleration_mps2": 45000.0,
		"sensor_strength_passive": 11.5,
		"sensor_strength_active": 20.0
	}))

	mission.flagship_data = warspite
	var ships: Array[Resource] = [warspite, spitfire, gallant, spectre]
	mission.friendly_ships = ships

	mission.enemy_missile_data = MissileDataScript.create({
		"missile_id": "vhn_ironclad_asm",
		"display_name": "Vaelor Heavy Salvo",
		"speed_c": 0.38,
		"base_hit_probability": 1.0,
		"warhead_damage": 38.0,
		"salvo_size": 4,
		"lateral_spread_lm": 0.08
	})
	mission.counter_missile_data = MissileDataScript.create({
		"missile_id": "rans_aegis_cm",
		"display_name": "Spitfire Aegis CM Salvo",
		"speed_c": 0.42,
		"base_hit_probability": 0.82,
		"warhead_damage": 0.0,
		"pn_navigation_constant": 3.4,
		"max_lateral_acceleration_mps2": 420000.0,
		"salvo_size": 4,
		"lateral_spread_lm": 0.04
	})
	mission.offensive_missile_data = MissileDataScript.create({
		"missile_id": "rans_pod_strike",
		"display_name": "Republic Pod / Broadside Salvo",
		"speed_c": 0.44,
		"base_hit_probability": 0.80,
		"warhead_damage": 52.0,
		"pn_navigation_constant": 3.5,
		"max_lateral_acceleration_mps2": 440000.0,
		"salvo_size": 2,
		"lateral_spread_lm": 0.05
	})
	return mission


static func create_mission_02b_ghost_trail(custom_seed: int = 20261222) -> Resource:
	# GDD §8 — Mission 02B: Ghost Trail (New Geneva Convoy Interdiction & Signals Recon)
	var mission: Resource = new()
	mission.mission_id = "mission_02b"
	mission.title = "MISSION 02B: GHOST TRAIL"
	mission.location = "New Geneva (Talos Confederacy Contested Border Hub)"
	mission.objective = "Scan merchant convoys, unmask & board Convoy Gamma before Oakhaven escape"
	mission.random_seed = custom_seed
	mission.destroyer_report_time_seconds = 99999.0 # Revealed dynamically when Shadow Fang ambush springs!
	mission.cruiser_report_time_seconds = 0.0
	mission.counter_salvo_charges = 4
	mission.offensive_salvo_charges = 3
	mission.warspite_salvo_charges = 4
	mission.salvo_reload_seconds = 110.0
	mission.base_enemy_jammer_strength = 1.8
	mission.base_enemy_decoy_strength = 1.0

	var catalog: Dictionary = ShipDataScript.create_catalog()
	var warspite = catalog.get("rans_warspite_cl", ShipDataScript.create({
		"ship_id": "warspite",
		"display_name": "RANS Warspite",
		"hull_class": "CL",
		"class_name_label": "Vanguard-class",
		"role": "Flagship / Interdiction",
		"max_hull_hp": 100.0,
		"max_sidewall_hp": 100.0,
		"base_pd_probability": 0.25,
		"screen_pd_bonus": 0.35,
		"sensor_strength_passive": 8.0,
		"sensor_strength_active": 16.0
	}))
	var spitfire = catalog.get("rans_spitfire_dd", ShipDataScript.create({
		"ship_id": "spitfire",
		"display_name": "RANS Spitfire",
		"hull_class": "DD",
		"class_name_label": "Escort Destroyer",
		"role": "CM / PD Screen",
		"max_acceleration_mps2": 40000.0
	}))
	var gallant = catalog.get("rans_gallant_dd", ShipDataScript.create({
		"ship_id": "gallant",
		"display_name": "RANS Gallant",
		"hull_class": "DD",
		"class_name_label": "Escort Destroyer",
		"role": "Strike / Screening",
		"max_acceleration_mps2": 40000.0
	}))
	var spectre = catalog.get("rans_spectre_ff", ShipDataScript.create({
		"ship_id": "spectre",
		"display_name": "RANS Spectre",
		"hull_class": "FF",
		"class_name_label": "Scout Frigate",
		"role": "Transponder Interrogation / EW",
		"max_acceleration_mps2": 45000.0,
		"sensor_strength_passive": 11.5,
		"sensor_strength_active": 20.0
	}))

	mission.flagship_data = warspite
	var ships: Array[Resource] = [warspite, spitfire, gallant, spectre]
	mission.friendly_ships = ships

	mission.enemy_missile_data = MissileDataScript.create({
		"missile_id": "vhn_iron_pike",
		"display_name": "Vaelor Ambush Salvo",
		"speed_c": 0.38,
		"base_hit_probability": 1.0,
		"warhead_damage": 35.0,
		"salvo_size": 4,
		"lateral_spread_lm": 0.08
	})
	mission.counter_missile_data = MissileDataScript.create({
		"missile_id": "rans_aegis_cm",
		"display_name": "Spitfire Aegis CM Salvo",
		"speed_c": 0.42,
		"base_hit_probability": 0.82,
		"warhead_damage": 0.0,
		"pn_navigation_constant": 3.4,
		"max_lateral_acceleration_mps2": 420000.0,
		"salvo_size": 4,
		"lateral_spread_lm": 0.04
	})
	mission.offensive_missile_data = MissileDataScript.create({
		"missile_id": "rans_starlance",
		"display_name": "Republic Precision Strike Salvo",
		"speed_c": 0.44,
		"base_hit_probability": 0.82,
		"warhead_damage": 36.0,
		"pn_navigation_constant": 3.5,
		"max_lateral_acceleration_mps2": 440000.0,
		"salvo_size": 2,
		"lateral_spread_lm": 0.05
	})
	return mission
