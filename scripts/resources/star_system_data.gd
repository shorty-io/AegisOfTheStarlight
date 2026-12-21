class_name StarSystemData
extends Resource

# Reusable Astronomical Star System Resource (GDD §4.5 Sector Astronomical Atlas)
# 1 AU = 8.3167 light-minutes (lm). All orbital radii stored in both AU and light-minutes.

const AU_TO_LM: float = 8.3167

@export var system_name: String = "Caledon"
@export var faction_tag: String = "CSDF (Neutral)"
@export var star_name: String = "Caledon"
@export var spectral_class: String = "F8V"
@export var star_mass_solar: float = 1.18
@export var star_color: Color = Color(1.0, 0.98, 0.90)
@export var hyper_limit_lm: float = 16.4
@export var hyper_limit_au: float = 1.97
# Position of the primary star in Mission world light-minutes (relative to TG 14.2's T+00:00 origin)
@export var star_world_origin_lm: Vector2 = Vector2(10.65, -11.12)

# Array of Dictionary entries:
# {id, name, subtitle, orbit_au, orbit_lm, angle_rad, radius_px, color, has_rings, stations, trojans, notes}
@export var bodies: Array = []

# Array of Dictionary entries:
# {destination, faction, angle_rad, color}
@export var hyper_junctions: Array = []


static func create_caledon_system() -> Resource:
	var sys = new()
	sys.system_name = "Caledon"
	sys.faction_tag = "CSDF · Strategic Neutral"
	sys.star_name = "Caledon"
	sys.spectral_class = "F8V White-Yellow Main Sequence"
	sys.star_mass_solar = 1.18
	sys.star_color = Color(1.0, 0.98, 0.90)
	sys.hyper_limit_lm = 16.4
	sys.hyper_limit_au = 1.97
	# Exact triangle solution:
	# - Distance(Star, Caledon Prime at (10.0, 0.0)) = 11.14 lm (1.34 AU)
	# - Distance(Star, TG 14.2 at (0.0, 0.0)) = 15.40 lm (just inside 16.4 lm Hyper-Limit!)
	sys.star_world_origin_lm = Vector2(10.65, -11.12)

	var caledon_prime_angle: float = atan2(11.12, -0.65)
	var goliath_angle: float = deg_to_rad(28.0)

	sys.bodies = [
		{
			"id": "caledon_i",
			"name": "CALEDON I (CINDER-ROCK)",
			"short_name": "CALEDON I",
			"orbit_au": 0.42,
			"orbit_lm": 3.49,
			"angle_rad": deg_to_rad(-132.0),
			"radius_px": 4.2,
			"color": Color(0.76, 0.48, 0.34),
			"has_rings": false,
			"stations": [],
			"trojans": [],
			"notes": "Tidally locked basaltic inner world (0.42 AU). High solar thermal clutter."
		},
		{
			"id": "caledon_prime",
			"name": "CALEDON PRIME (CALEDON II)",
			"short_name": "CALEDON PRIME",
			"orbit_au": 1.34,
			"orbit_lm": 11.14,
			"angle_rad": caledon_prime_angle,
			"radius_px": 7.5,
			"color": Color(0.28, 0.68, 0.96),
			"has_rings": false,
			"stations": ["Highwatch", "Aegis-One", "Meridian"],
			"trojans": [],
			"notes": "Temperate maritime-highland world (1.34 AU, 1.01g, 66% ocean). Ringed by customs & hyper-transit stations Highwatch, Aegis-One & Meridian."
		},
		{
			"id": "caledon_iii",
			"name": "CALEDON III (GOLIATH)",
			"short_name": "GOLIATH (GAS GIANT)",
			"orbit_au": 6.10,
			"orbit_lm": 50.73,
			"angle_rad": goliath_angle,
			"radius_px": 10.5,
			"color": Color(0.84, 0.70, 0.50),
			"has_rings": true,
			"stations": [],
			"trojans": [
				{"label": "CSDF L4 BUOY", "angle_rad": goliath_angle + PI / 3.0},
				{"label": "CSDF L5 BUOY", "angle_rad": goliath_angle - PI / 3.0}
			],
			"notes": "Massive banded gas giant (6.1 AU) with silicate-ice ring system. CSDF covert sensor buoys hide in its L4/L5 Trojan points."
		}
	]

	# Outer hyper-junction bearing vectors matching Sector Hyper-Junction Star Map (GDD §4.4)
	sys.hyper_junctions = [
		{
			"destination": "CONCORDIA STATION",
			"faction": "USFN Mandate",
			"angle_rad": deg_to_rad(84.0),
			"color": Color(0.75, 0.88, 1.0)
		},
		{
			"destination": "SOLACE",
			"faction": "RANS · Inbound Corridor",
			"angle_rad": deg_to_rad(208.0),
			"color": Color(0.30, 0.80, 1.0)
		},
		{
			"destination": "NEW GENEVA",
			"faction": "Talos Confederacy",
			"angle_rad": deg_to_rad(322.0),
			"color": Color(0.95, 0.78, 0.34)
		}
	]

	return sys


func get_body_world_lm(body: Dictionary) -> Vector2:
	var r: float = float(body["orbit_lm"])
	var a: float = float(body["angle_rad"])
	return star_world_origin_lm + Vector2(cos(a) * r, sin(a) * r)
