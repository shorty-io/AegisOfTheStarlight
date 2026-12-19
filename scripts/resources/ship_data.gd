class_name ShipData
extends Resource

@export var ship_id: String = ""
@export var display_name: String = ""
@export var hull_class: String = "DD"
@export var class_name_label: String = ""
@export var role: String = ""
@export var iff_origin: String = "Allied Independent Republic"
@export var transponder_status: String = "Verified"
@export var max_hull_hp: float = 100.0
@export var max_sidewall_hp: float = 100.0
@export var max_acceleration_mps2: float = 25000.0
@export var max_speed_c: float = 0.01
@export var base_pd_probability: float = 0.25
@export var screen_pd_bonus: float = 0.35
@export var sensor_strength_passive: float = 8.0
@export var sensor_strength_active: float = 16.0


static func create(config: Dictionary) -> Resource:
	var data: Resource = new()
	data.ship_id = config.get("ship_id", "")
	data.display_name = config.get("display_name", "")
	data.hull_class = config.get("hull_class", "DD")
	data.class_name_label = config.get("class_name_label", "")
	data.role = config.get("role", "")
	data.iff_origin = config.get("iff_origin", "Allied Independent Republic")
	data.transponder_status = config.get("transponder_status", "Verified")
	data.max_hull_hp = config.get("max_hull_hp", 100.0)
	data.max_sidewall_hp = config.get("max_sidewall_hp", 100.0)
	data.max_acceleration_mps2 = config.get("max_acceleration_mps2", 25000.0)
	data.max_speed_c = config.get("max_speed_c", 0.01)
	data.base_pd_probability = config.get("base_pd_probability", 0.25)
	data.screen_pd_bonus = config.get("screen_pd_bonus", 0.35)
	data.sensor_strength_passive = config.get("sensor_strength_passive", 8.0)
	data.sensor_strength_active = config.get("sensor_strength_active", 16.0)
	return data
