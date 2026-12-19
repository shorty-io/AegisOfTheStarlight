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
