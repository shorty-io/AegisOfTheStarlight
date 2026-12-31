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


static func create_tarsis_reach_system() -> Resource:
	# GDD §4.5 & §8 — Tarsis Reach (Mission 02A: Operation Starfall)
	# F9V yellow-white star; 15.2 lm (1.83 AU) hyper-limit radius; target zone: Tarsis IV / Bastion
	var sys = new()
	sys.system_name = "Tarsis Reach"
	sys.faction_tag = "VHN · Vaelor Hegemony Frontier Garrison"
	sys.star_name = "Tarsis"
	sys.spectral_class = "F9V Yellow-White Main Sequence"
	sys.star_mass_solar = 1.12
	sys.star_color = Color(1.0, 0.94, 0.80)
	sys.hyper_limit_lm = 15.2
	sys.hyper_limit_au = 1.83
	# Exact triangle solution:
	# - Distance(Star, Tarsis IV / Bastion at (10.0, 0.0)) = 12.06 lm (1.45 AU)
	# - Distance(Star, TG 14.2 at (0.0, 0.0)) = 14.35 lm (just inside 15.2 lm Hyper-Limit!)
	sys.star_world_origin_lm = Vector2(7.85, -11.98)

	var bastion_angle: float = atan2(11.98, 2.15)
	var gorgon_angle: float = deg_to_rad(42.0)

	sys.bodies = [
		{
			"id": "tarsis_i",
			"name": "TARSIS I (SLAG)",
			"short_name": "TARSIS I",
			"orbit_au": 0.38,
			"orbit_lm": 3.16,
			"angle_rad": deg_to_rad(-145.0),
			"radius_px": 4.0,
			"color": Color(0.72, 0.42, 0.28),
			"has_rings": false,
			"stations": [],
			"trojans": [],
			"notes": "Scorched iron-rich inner planet (0.38 AU). Automated Vaelor ore smelters."
		},
		{
			"id": "tarsis_ii",
			"name": "TARSIS II (REDOUBT)",
			"short_name": "REDOUBT",
			"orbit_au": 0.89,
			"orbit_lm": 7.40,
			"angle_rad": deg_to_rad(-38.0),
			"radius_px": 5.5,
			"color": Color(0.76, 0.58, 0.42),
			"has_rings": false,
			"stations": ["VHN Relay-4"],
			"trojans": [],
			"notes": "Arid frontier mining world (0.89 AU). Hosts Vaelor sector sensor relay."
		},
		{
			"id": "tarsis_iv",
			"name": "TARSIS IV (BASTION)",
			"short_name": "TARSIS IV (BASTION)",
			"orbit_au": 1.45,
			"orbit_lm": 12.06,
			"angle_rad": bastion_angle,
			"radius_px": 7.8,
			"color": Color(0.62, 0.44, 0.38),
			"has_rings": false,
			"stations": ["Bastion Highport"],
			"trojans": [],
			"notes": "Fortified Vaelor industrial world (1.45 AU). High orbit hosts Depot 09 (Anvil Station) — clandestine raider munitions drydock."
		},
		{
			"id": "tarsis_v",
			"name": "TARSIS V (GORGON)",
			"short_name": "GORGON (ICE GIANT)",
			"orbit_au": 4.80,
			"orbit_lm": 39.92,
			"angle_rad": gorgon_angle,
			"radius_px": 9.8,
			"color": Color(0.56, 0.68, 0.78),
			"has_rings": true,
			"stations": [],
			"trojans": [
				{"label": "VHN PICKET BUOY", "angle_rad": gorgon_angle - PI / 3.0}
			],
			"notes": "Ringed outer ice giant (4.80 AU). Patrol anchor for Vaelor outer pickets."
		}
	]

	# Outer hyper-junction bearing vectors matching Sector Star Map
	sys.hyper_junctions = [
		{
			"destination": "NEW GENEVA",
			"faction": "Talos · Extraction Corridor",
			"angle_rad": deg_to_rad(185.0),
			"color": Color(0.30, 0.85, 1.0)
		},
		{
			"destination": "KHOROS",
			"faction": "VHN · Relief Squadron Vector",
			"angle_rad": deg_to_rad(8.0),
			"color": Color(1.0, 0.38, 0.32)
		},
		{
			"destination": "OAKHAVEN",
			"faction": "Vaelor Occupied",
			"angle_rad": deg_to_rad(110.0),
			"color": Color(0.95, 0.48, 0.36)
		},
		{
			"destination": "CINDER",
			"faction": "Talos Confederacy",
			"angle_rad": deg_to_rad(255.0),
			"color": Color(0.95, 0.78, 0.34)
		}
	]

	return sys


static func create_new_geneva_system() -> Resource:
	# GDD §4.5 & §8 — New Geneva (Mission 02B: Ghost Trail)
	# G8V star; 10.1 lm (1.21 AU) hyper-limit radius; contested Talos Confederacy border hub
	var sys = new()
	sys.system_name = "New Geneva"
	sys.faction_tag = "TDF · Talos Confederacy Contested Border Hub"
	sys.star_name = "New Geneva"
	sys.spectral_class = "G8V Yellow Main Sequence"
	sys.star_mass_solar = 0.92
	sys.star_color = Color(1.0, 0.92, 0.72)
	sys.hyper_limit_lm = 10.1
	sys.hyper_limit_au = 1.21
	# Exact triangle solution:
	# - Distance(Star, New Geneva II at (8.0, 0.0)) = 7.98 lm (0.96 AU)
	# - Distance(Star, TG 14.2 at (0.0, 0.0)) = 9.45 lm (just inside 10.1 lm Hyper-Limit!)
	sys.star_world_origin_lm = Vector2(5.12, -7.94)

	var concord_angle: float = atan2(7.94, 2.88)
	var boreas_angle: float = deg_to_rad(32.0)

	sys.bodies = [
		{
			"id": "new_geneva_i",
			"name": "NEW GENEVA I (PYRE)",
			"short_name": "PYRE",
			"orbit_au": 0.41,
			"orbit_lm": 3.41,
			"angle_rad": deg_to_rad(-138.0),
			"radius_px": 4.0,
			"color": Color(0.78, 0.50, 0.32),
			"has_rings": false,
			"stations": [],
			"trojans": [],
			"notes": "Arid inner world (0.41 AU). Heavy solar static."
		},
		{
			"id": "new_geneva_ii",
			"name": "NEW GENEVA II (CONCORD)",
			"short_name": "NEW GENEVA II",
			"orbit_au": 0.96,
			"orbit_lm": 7.98,
			"angle_rad": concord_angle,
			"radius_px": 7.4,
			"color": Color(0.46, 0.72, 0.64),
			"has_rings": false,
			"stations": ["Geneva Free-Port", "Hades-2 Outer Moon"],
			"trojans": [],
			"notes": "Bustling Talos Confederacy trade hub (0.96 AU). High civilian freighter traffic; outer moon Hades-2 creates a deep passive-sensor shadow."
		},
		{
			"id": "new_geneva_iii",
			"name": "NEW GENEVA III (BOREAS)",
			"short_name": "BOREAS (GAS GIANT)",
			"orbit_au": 3.60,
			"orbit_lm": 29.94,
			"angle_rad": boreas_angle,
			"radius_px": 9.4,
			"color": Color(0.68, 0.74, 0.84),
			"has_rings": true,
			"stations": [],
			"trojans": [
				{"label": "TDF TRAFFIC BEACON", "angle_rad": boreas_angle + PI / 3.0}
			],
			"notes": "Ringed outer gas giant (3.60 AU) marking the Eastern Trade Lane freight corridor."
		}
	]

	sys.hyper_junctions = [
		{
			"destination": "CALEDON",
			"faction": "CSDF · Northern Corridor",
			"angle_rad": deg_to_rad(122.0),
			"color": Color(0.32, 0.92, 0.68)
		},
		{
			"destination": "OAKHAVEN",
			"faction": "VHN Occupied · Blockade Escape Vector",
			"angle_rad": deg_to_rad(14.0),
			"color": Color(1.0, 0.36, 0.32)
		},
		{
			"destination": "TARSIS REACH",
			"faction": "Vaelor Hegemony",
			"angle_rad": deg_to_rad(342.0),
			"color": Color(0.95, 0.48, 0.34)
		},
		{
			"destination": "VESPERA",
			"faction": "RANS · Republic Border",
			"angle_rad": deg_to_rad(218.0),
			"color": Color(0.30, 0.80, 1.0)
		},
		{
			"destination": "CINDER",
			"faction": "Talos Confederacy",
			"angle_rad": deg_to_rad(282.0),
			"color": Color(0.95, 0.78, 0.34)
		}
	]

	return sys


static func create_veridian_system() -> Resource:
	# GDD §4.5 — Veridian (Neutral Sovereignty Buffer · Alcyone Mandate / Mission 03 Opening Event)
	# G4V yellow main sequence star (0.97 M☉); 12.2 lm (1.47 AU) hyper-limit radius
	var sys = new()
	sys.system_name = "Veridian"
	sys.faction_tag = "VSDF · Alcyone Sovereignty Mandate"
	sys.star_name = "Veridian"
	sys.spectral_class = "G4V Yellow Main Sequence"
	sys.star_mass_solar = 0.97
	sys.star_color = Color(1.0, 0.93, 0.72)
	sys.hyper_limit_lm = 12.2
	sys.hyper_limit_au = 1.47
	# Geometry centered on the Armistice Defense Line facing the Oakhaven hyper-limit vector:
	# - Distance(Star, Veridian II / Linden at (8.0, 0.0)) = 8.15 lm (0.98 AU)
	# - Distance(Star, Oakhaven-facing Armistice Line origin at (0.0, 0.0)) = 11.40 lm (inside 12.2 lm Hyper-Limit)
	sys.star_world_origin_lm = Vector2(7.65, -8.45)

	var linden_angle: float = atan2(8.45, 0.35)
	var aureole_angle: float = deg_to_rad(36.0)

	sys.bodies = [
		{
			"id": "veridian_i",
			"name": "VERIDIAN I (SILT)",
			"short_name": "SILT",
			"orbit_au": 0.44,
			"orbit_lm": 3.66,
			"angle_rad": deg_to_rad(-134.0),
			"radius_px": 4.1,
			"color": Color(0.76, 0.56, 0.38),
			"has_rings": false,
			"stations": [],
			"trojans": [],
			"notes": "Dusty twilight-band inner rock (0.44 AU) ringed by automated solar-mirror arrays."
		},
		{
			"id": "veridian_ii",
			"name": "VERIDIAN II (LINDEN)",
			"short_name": "VERIDIAN II (LINDEN)",
			"orbit_au": 0.98,
			"orbit_lm": 8.15,
			"angle_rad": linden_angle,
			"radius_px": 7.6,
			"color": Color(0.36, 0.78, 0.56),
			"has_rings": false,
			"stations": ["Charter Spire", "ODP Ironwatch", "ODP Wardstone"],
			"trojans": [],
			"notes": "Lush archipelago-and-meadow world (0.98 AU, 0.99 g); capital Port Valen. Protected on the Oakhaven vector by stationary orbital defense fortresses ODP Ironwatch & ODP Wardstone."
		},
		{
			"id": "veridian_iii",
			"name": "VERIDIAN III (AUREOLE)",
			"short_name": "AUREOLE (GAS GIANT)",
			"orbit_au": 3.80,
			"orbit_lm": 31.60,
			"angle_rad": aureole_angle,
			"radius_px": 9.6,
			"color": Color(0.88, 0.78, 0.54),
			"has_rings": true,
			"stations": [],
			"trojans": [
				{"label": "VSDF PICKET BUOY", "angle_rad": aureole_angle - PI / 3.0}
			],
			"notes": "Ringed pale-gold gas giant (3.80 AU) hosting Veridian early-warning sensor buoys."
		}
	]

	sys.hyper_junctions = [
		{
			"destination": "NEW GENEVA",
			"faction": "Talos · Charter Corridor",
			"angle_rad": deg_to_rad(180.0),
			"color": Color(0.95, 0.78, 0.34)
		},
		{
			"destination": "OAKHAVEN",
			"faction": "VHN Occupied · Armistice Line",
			"angle_rad": deg_to_rad(0.0),
			"color": Color(1.0, 0.36, 0.32)
		}
	]

	return sys


static func create_cinder_system() -> Resource:
	var sys = new()
	sys.system_name = "Cinder"
	sys.faction_tag = "TDF · Contested Mining World"
	sys.star_name = "Cinder"
	sys.spectral_class = "M1V Red Dwarf"
	sys.star_mass_solar = 0.51
	sys.star_color = Color(1.0, 0.44, 0.28)
	sys.hyper_limit_lm = 4.6
	sys.hyper_limit_au = 0.55
	# Geometry inside Cinder's razor-thin 4.6 lm hyper-limit:
	# - Star at (3.8, -1.5): dist(Star, Origin (0,0)) = 4.09 lm (just inside 4.6 lm hyper-limit)
	# - Cinder I (Ashfall) orbits at 0.24 AU (2.00 lm) at angle +90 deg -> world pos (3.8, 0.5)
	sys.star_world_origin_lm = Vector2(3.8, -1.5)

	sys.bodies = [
		{
			"id": "cinder_i",
			"name": "CINDER I (ASHFALL)",
			"short_name": "ASHFALL",
			"orbit_au": 0.24,
			"orbit_lm": 2.00,
			"angle_rad": deg_to_rad(90.0),
			"radius_px": 7.8,
			"color": Color(0.86, 0.42, 0.28),
			"has_rings": false,
			"stations": ["Ashfall Orbital Tether", "Terminator Mining Belt"],
			"trojans": [],
			"notes": "Tidally locked twilight-zone mining world (0.24 AU); rich in rare-earth sensor superconductors. Razor-thin 4.6 lm hyper-limit drops fleets directly into missile range."
		}
	]

	sys.hyper_junctions = [
		{
			"destination": "NEW GENEVA",
			"faction": "Talos · Mining Spur",
			"angle_rad": deg_to_rad(195.0),
			"color": Color(0.95, 0.78, 0.34)
		},
		{
			"destination": "TARSIS REACH",
			"faction": "VHN · Contested Border",
			"angle_rad": deg_to_rad(18.0),
			"color": Color(1.0, 0.36, 0.32)
		},
		{
			"destination": "BARROW'S DRIFT",
			"faction": "Talos · Drift Link",
			"angle_rad": deg_to_rad(285.0),
			"color": Color(0.86, 0.72, 0.46)
		}
	]

	return sys


static func create_vespera_system() -> Resource:
	var sys = new()
	sys.system_name = "Vespera"
	sys.faction_tag = "RANS · Frontier Industrial Bastion"
	sys.star_name = "Vespera"
	sys.spectral_class = "K1V Orange Main Sequence"
	sys.star_mass_solar = 0.84
	sys.star_color = Color(1.0, 0.72, 0.36)
	sys.hyper_limit_lm = 9.2
	sys.hyper_limit_au = 1.11
	# Star centered at origin (0,0) so the 9.2 lm hyper-limit frames the entire theater cleanly:
	# - Vespera II (Aurelia) orbits at 3.20 lm, angle 200 deg -> world pos (-3.01, -1.09) lm
	# - Barrow's Drift Jump Gate lies SE on the 9.2 lm boundary (+6.84, +6.16)
	# - New Geneva / NE escape vector lies NNE on the 9.2 lm boundary (+5.28, -7.54)
	sys.star_world_origin_lm = Vector2(0.0, 0.0)

	sys.bodies = [
		{
			"id": "vespera_ii",
			"name": "VESPERA II (AURELIA)",
			"short_name": "AURELIA",
			"orbit_au": 0.72,
			"orbit_lm": 3.20,
			"angle_rad": deg_to_rad(200.0),
			"radius_px": 8.6,
			"color": Color(0.88, 0.68, 0.34),
			"has_rings": false,
			"stations": ["Aurelia Forge-1", "Glaive Assembly Ring-2", "Tartarus Ore Refinery-3"],
			"trojans": [],
			"notes": "Cool amber-steppe frontier world; home to the Republic's primary Glaive missile assembly rings and orbital foundries."
		},
		{
			"id": "vespera_iv",
			"name": "VESPERA IV (TARTARUS)",
			"short_name": "TARTARUS",
			"orbit_au": 1.60,
			"orbit_lm": 7.40,
			"angle_rad": deg_to_rad(125.0),
			"radius_px": 7.2,
			"color": Color(0.76, 0.34, 0.22),
			"has_rings": false,
			"stations": ["Tartarus Heavy-Alloy Mines"],
			"trojans": [],
			"notes": "Volcanic super-Earth rich in heavy metals and super-dense armor plating alloys."
		}
	]

	sys.hyper_junctions = [
		{
			"destination": "BARROW'S DRIFT",
			"faction": "Talos · SE Patrol Gate",
			"angle_rad": deg_to_rad(42.0),
			"color": Color(0.95, 0.78, 0.34)
		},
		{
			"destination": "NEW GENEVA",
			"faction": "Talos · Northern Frontier",
			"angle_rad": deg_to_rad(-55.0),
			"color": Color(1.0, 0.42, 0.32)
		},
		{
			"destination": "ALCYONE",
			"faction": "RANS · Capital Corridor",
			"angle_rad": deg_to_rad(180.0),
			"color": Color(0.32, 0.86, 1.0)
		}
	]

	return sys


func get_body_world_lm(body: Dictionary) -> Vector2:
	var r: float = float(body["orbit_lm"])
	var a: float = float(body["angle_rad"])
	return star_world_origin_lm + Vector2(cos(a) * r, sin(a) * r)
