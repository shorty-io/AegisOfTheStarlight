class_name MissileData
extends Resource

@export var missile_id: String = ""
@export var display_name: String = ""
@export var speed_c: float = 0.4
@export var base_hit_probability: float = 0.8
@export var warhead_damage: float = 35.0
@export var pn_navigation_constant: float = 3.0
@export var max_lateral_acceleration_mps2: float = 400000.0
@export var salvo_size: int = 4
@export var lateral_spread_lm: float = 0.06


static func create(config: Dictionary) -> Resource:
	var data: Resource = new()
	data.missile_id = config.get("missile_id", "")
	data.display_name = config.get("display_name", "")
	data.speed_c = config.get("speed_c", 0.4)
	data.base_hit_probability = config.get("base_hit_probability", 0.8)
	data.warhead_damage = config.get("warhead_damage", 35.0)
	data.pn_navigation_constant = config.get("pn_navigation_constant", 3.0)
	data.max_lateral_acceleration_mps2 = config.get("max_lateral_acceleration_mps2", 400000.0)
	data.salvo_size = config.get("salvo_size", 4)
	data.lateral_spread_lm = config.get("lateral_spread_lm", 0.06)
	return data
