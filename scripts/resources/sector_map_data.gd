class_name SectorMapData
extends Resource

const FactionDataScript = preload("res://scripts/resources/faction_data.gd")

@export var sector_name: String = "CALEDON RIM SECTOR"
@export var systems: Array = []
@export var hyper_lanes: Array = []
@export var factions: Dictionary = {}


func get_system(system_id: String) -> Dictionary:
	for s in systems:
		if s.get("id", "") == system_id:
			return s
	return {}


func get_neighbors(system_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for lane in hyper_lanes:
		var a: String = lane.get("from", "")
		var b: String = lane.get("to", "")
		var other_id: String = ""
		if a == system_id:
			other_id = b
		elif b == system_id:
			other_id = a
		if not other_id.is_empty():
			var sys: Dictionary = get_system(other_id)
			if not sys.is_empty():
				out.append({
					"system": sys,
					"lane_label": lane.get("label", "Hyper-Junction"),
					"lane_type": lane.get("type", "STANDARD")
				})
	return out


static func create_default_sector() -> Resource:
	var sec = new()
	sec.sector_name = "CALEDON RIM SECTOR — HYPER-JUNCTION ATLAS"
	sec.factions = FactionDataScript.create_default_factions()

	# Normalized map coordinates (x in [0.0..1.0], y in [0.0..1.0]) faithfully matching GDD §4.4 topology
	sec.systems = [
		{
			"id": "haven_7",
			"name": "Haven-7",
			"faction_id": "USFN",
			"is_capital": false,
			"status_tag": "USFN Protectorate",
			"map_pos": Vector2(0.46, 0.10),
			"star_name": "Haven",
			"spectral_class": "G3V Yellow Main Sequence (0.99 M☉)",
			"star_color": Color(1.0, 0.94, 0.76),
			"hyper_limit_lm": 12.8,
			"hyper_limit_au": 1.54,
			"planets": [
				"Haven-7 (Haven III) — Densely populated continental garden world (1.02 AU, 1.00 g); major banking, customs & bulk-freight hub to the Old Core."
			],
			"tactical_notes": "Heavy civilian merchant transponder traffic creates dense Holotank sensor clutter.",
			"mission_tag": ""
		},
		{
			"id": "concordia",
			"name": "Concordia Station",
			"faction_id": "USFN",
			"is_capital": true,
			"status_tag": "USFN Sector Mandate / Neutral Hub",
			"map_pos": Vector2(0.46, 0.22),
			"star_name": "Concordia",
			"spectral_class": "A7V Blue-White Main Sequence (1.75 M☉)",
			"star_color": Color(0.76, 0.88, 1.0),
			"hyper_limit_lm": 26.5,
			"hyper_limit_au": 3.19,
			"planets": [
				"No habitable terrestrial worlds; three gas giants and an inner Trojan cluster (2.4 AU).",
				"Concordia Habitat — 42 km dual-wheel diplomatic cylinder & USFN Frontier Fleet anchorage at Pax L4 (3.8 AU)."
			],
			"tactical_notes": "Vast 26.5 lm hyper-limit requiring long transit times. Strict weapons-safed treaty exclusion zone enforced by USFN dreadnoughts.",
			"mission_tag": ""
		},
		{
			"id": "caledon",
			"name": "Caledon",
			"faction_id": "CSDF",
			"is_capital": true,
			"status_tag": "Strategic Neutral / Key Ally",
			"map_pos": Vector2(0.32, 0.36),
			"star_name": "Caledon",
			"spectral_class": "F8V White-Yellow Main Sequence (1.18 M☉)",
			"star_color": Color(0.98, 0.96, 0.86),
			"hyper_limit_lm": 16.4,
			"hyper_limit_au": 1.97,
			"planets": [
				"Caledon I (Cinder-Rock) — Tidally locked basaltic inner world (0.42 AU).",
				"Caledon Prime (Caledon II) — Temperate maritime-highland world (1.34 AU, 1.01 g, 66% ocean) with customs stations Highwatch, Aegis-One & Meridian.",
				"Caledon III (Goliath) — Ringed gas giant (6.1 AU); covert CSDF sensor buoys hidden in L4/L5 Trojans."
			],
			"tactical_notes": "Wide 16.4 lm hyper-limit ideal for long-range sensor pickets and ambush intercepts.",
			"mission_tag": "ACTIVE MISSION 01: DIPLOMATIC IMMUNITY"
		},
		{
			"id": "kagura",
			"name": "Kagura",
			"faction_id": "KSDF",
			"is_capital": true,
			"status_tag": "Neutral Industrial Enclave",
			"map_pos": Vector2(0.62, 0.35),
			"star_name": "Amaterasu & Tsukuyomi",
			"spectral_class": "Close Binary — G2V (1.03 M☉) + K3V (0.78 M☉)",
			"star_color": Color(1.0, 0.95, 0.80),
			"binary_color": Color(1.0, 0.68, 0.36),
			"hyper_limit_lm": 15.6,
			"hyper_limit_au": 1.88,
			"planets": [
				"Kagura I (Kurogane) — Metal-rich mercury-class world (0.48 AU) strip-mined by autonomous drones.",
				"Kagura II (Mizuho) — Mist-shrouded terrace-continent world (1.26 AU, 0.97 g); seat of the Kagura Diet & Kure-7 Precision Shipyards.",
				"The Jade Ring — Mineral-dense asteroid belt (2.9-3.4 AU) packed with O'Neill industrial habitats & defense satellites.",
				"Kagura IV (Ryujin) — Pale-indigo ice giant (7.8 AU) with helium-3 scoop platforms."
			],
			"tactical_notes": "Twin-shadow binary illumination. Intense EW background noise near The Jade Ring degrades uncalibrated passive sensors.",
			"mission_tag": "DIPLOMATIC OPPORTUNITY: TRADE & R&D PACT"
		},
		{
			"id": "solace",
			"name": "Solace",
			"faction_id": "RANS",
			"is_capital": false,
			"status_tag": "Republic Naval Academy System",
			"map_pos": Vector2(0.16, 0.50),
			"star_name": "Solace",
			"spectral_class": "G5V Yellow Main Sequence (0.95 M☉)",
			"star_color": Color(1.0, 0.92, 0.68),
			"hyper_limit_lm": 11.5,
			"hyper_limit_au": 1.38,
			"planets": [
				"Solace III (Halcyon) — Forest-and-fjord world (0.91 AU, 0.98 g); RANS Naval War College & electronics R&D labs.",
				"Solace V (Boreas) — Ringed gas giant (5.4 AU) with 14 moons used for live-fire missile trials."
			],
			"tactical_notes": "Quiet backwater link to Caledon with low background sensor clutter.",
			"mission_tag": ""
		},
		{
			"id": "new_geneva",
			"name": "New Geneva",
			"faction_id": "TDF",
			"is_capital": true,
			"status_tag": "Talos Confederate Seat",
			"map_pos": Vector2(0.38, 0.50),
			"star_name": "Geneva",
			"spectral_class": "G8V Yellow-Orange Main Sequence (0.89 M☉)",
			"star_color": Color(1.0, 0.86, 0.58),
			"hyper_limit_lm": 10.1,
			"hyper_limit_au": 1.21,
			"planets": [
				"New Geneva II — Cool highland-lake world (0.81 AU, 0.94 g); seat of the fractious Talos Confederate Assembly & diplomatic backchannel."
			],
			"tactical_notes": "Weak orbital defenses; strategically caught between Caledon, Veridian, and Republic space.",
			"mission_tag": ""
		},
		{
			"id": "veridian",
			"name": "Veridian",
			"faction_id": "VSDF",
			"is_capital": true,
			"status_tag": "Neutral Buffer · Alcyone Sovereignty Mandate",
			"map_pos": Vector2(0.50, 0.50),
			"star_name": "Veridian",
			"spectral_class": "G4V Yellow Main Sequence (0.97 M☉)",
			"star_color": Color(1.0, 0.93, 0.72),
			"hyper_limit_lm": 12.2,
			"hyper_limit_au": 1.47,
			"planets": [
				"Veridian I (Silt) — Dusty twilight-band inner rock (0.44 AU) with automated solar-mirror arrays.",
				"Veridian II (Linden) — Lush archipelago-and-meadow world (0.98 AU, 0.99 g); capital Port Valen & orbital Charter Spire (RANS treaty liaison).",
				"Armistice Defense Line — Stationary orbital defense fortresses ODP Ironwatch & ODP Wardstone guarding the Oakhaven hyper-limit vector.",
				"Veridian III (Aureole) — Ringed pale-gold gas giant (3.8 AU) with early-warning picket buoys."
			],
			"tactical_notes": "Alcyone Sovereignty Mandate buffer between New Geneva and Vaelor-occupied Oakhaven. Stationary defense fortresses & RANS picket detachment guard the Oakhaven approach.",
			"mission_tag": "FLASHPOINT: VERIDIAN CHARTER MANDATE"
		},
		{
			"id": "oakhaven",
			"name": "Oakhaven",
			"faction_id": "VHN",
			"is_capital": false,
			"status_tag": "Vaelor Occupied (Formerly Independent)",
			"map_pos": Vector2(0.62, 0.50),
			"star_name": "Oakhaven",
			"spectral_class": "G6V Yellow Main Sequence (0.93 M☉)",
			"star_color": Color(1.0, 0.90, 0.66),
			"hyper_limit_lm": 11.0,
			"hyper_limit_au": 1.32,
			"planets": [
				"Oakhaven II (Verdant) — Temperate river-valley agricultural world (0.88 AU, 0.96 g); under VHN martial law with active underground resistance."
			],
			"tactical_notes": "Flashpoint border system directly adjacent to neutral Kagura and New Geneva.",
			"mission_tag": "FLASHPOINT: RESISTANCE INTEL"
		},
		{
			"id": "alcyone",
			"name": "Alcyone",
			"faction_id": "RANS",
			"is_capital": true,
			"status_tag": "Republic Capital System",
			"map_pos": Vector2(0.14, 0.67),
			"star_name": "Alcyone A / B",
			"spectral_class": "G0V Yellow-White (1.12 M☉) + distant K4V (410 AU)",
			"star_color": Color(1.0, 0.97, 0.86),
			"hyper_limit_lm": 14.8,
			"hyper_limit_au": 1.78,
			"planets": [
				"Scylla — Scorched iron-silicate planet (0.38 AU) with automated solar-collector arrays.",
				"Alcyone Prime — Ocean-archipelago world (1.18 AU, 1.04 g, 78% ocean); capital New Portsmouth & Highgate Fleet Yards.",
				"Pelagos — Sub-glacial ocean moon of blue ice giant Nereus (4.9 AU); deuterium-3 refining hub.",
				"The Reef — Dense carbonaceous asteroid belt (2.7 AU) hiding naval munitions depots & sensor test ranges."
			],
			"tactical_notes": "Heavily defended Republic core bastion; bright white-gold solar glare.",
			"mission_tag": "RANS FLEET HQ & SHIPYARDS"
		},
		{
			"id": "vespera",
			"name": "Vespera",
			"faction_id": "RANS",
			"is_capital": false,
			"status_tag": "Republic Forward Bastion",
			"map_pos": Vector2(0.32, 0.67),
			"star_name": "Vespera",
			"spectral_class": "K1V Orange Main Sequence (0.84 M☉)",
			"star_color": Color(1.0, 0.78, 0.48),
			"hyper_limit_lm": 9.2,
			"hyper_limit_au": 1.11,
			"planets": [
				"Vespera II (Aurelia) — Amber-steppe terrestrial world (0.72 AU, 0.92 g); agricultural exporter & forward cruiser base.",
				"Vespera IV (Tartarus) — Volcanic super-Earth (1.6 AU) rich in heavy armor-plating alloys."
			],
			"tactical_notes": "Warm golden-amber starlight; heavily patrolled border bastion watching the Talos frontier.",
			"mission_tag": ""
		},
		{
			"id": "cinder",
			"name": "Cinder",
			"faction_id": "TDF",
			"is_capital": false,
			"status_tag": "Contested Mining World",
			"map_pos": Vector2(0.49, 0.68),
			"star_name": "Cinder",
			"spectral_class": "M1V Red Dwarf (0.51 M☉)",
			"star_color": Color(1.0, 0.44, 0.28),
			"hyper_limit_lm": 4.6,
			"hyper_limit_au": 0.55,
			"planets": [
				"Cinder I (Ashfall) — Tidally locked twilight-zone mining world (0.24 AU); rich in rare-earth sensor superconductors."
			],
			"tactical_notes": "Razor-thin 4.6 lm hyper-limit means fleets translate almost immediately into missile range.",
			"mission_tag": ""
		},
		{
			"id": "tarsis_reach",
			"name": "Tarsis Reach",
			"faction_id": "VHN",
			"is_capital": false,
			"status_tag": "VHN Forward Logistics Depot",
			"map_pos": Vector2(0.64, 0.64),
			"star_name": "Tarsis",
			"spectral_class": "F9V Yellow-White Main Sequence (1.14 M☉)",
			"star_color": Color(1.0, 0.95, 0.82),
			"hyper_limit_lm": 15.2,
			"hyper_limit_au": 1.83,
			"planets": [
				"Tarsis I — Cratered airless moonlet chain (0.5 AU).",
				"Tarsis IV (Bastion) — Cold wind-scoured plateau world (1.45 AU); VHN missile magazine stockpile & raider drydock."
			],
			"tactical_notes": "Sparse outer system with steep gravity wells around Tarsis IV ideal for slingshot maneuvers.",
			"mission_tag": "INTEL LEAD: OPERATION STARFALL"
		},
		{
			"id": "khoros",
			"name": "Khoros",
			"faction_id": "VHN",
			"is_capital": false,
			"status_tag": "VHN Fleet Academy & Staging",
			"map_pos": Vector2(0.79, 0.64),
			"star_name": "Khoros",
			"spectral_class": "M0V Red-Orange Dwarf (0.58 M☉)",
			"star_color": Color(1.0, 0.52, 0.30),
			"hyper_limit_lm": 5.4,
			"hyper_limit_au": 0.65,
			"planets": [
				"Khoros Prime (Khoros II) — Cold tundra world (0.36 AU, 1.08 g); VHN fleet academy & armored staging ground.",
				"Khoros Belt — Iron-nickel debris field (1.4 AU) mined for mass-produced hull plating."
			],
			"tactical_notes": "Tight 5.4 lm hyper-limit enables rapid VHN fleet sorties and short-range ambushes.",
			"mission_tag": ""
		},
		{
			"id": "vaelor_prime",
			"name": "Vaelor Prime",
			"faction_id": "VHN",
			"is_capital": true,
			"status_tag": "Hegemony Capital System",
			"map_pos": Vector2(0.92, 0.64),
			"star_name": "Vaelor",
			"spectral_class": "K2V Orange Main Sequence (0.81 M☉)",
			"star_color": Color(1.0, 0.72, 0.38),
			"hyper_limit_lm": 8.6,
			"hyper_limit_au": 1.03,
			"planets": [
				"Vaelor Prime (Vaelor II) — Heavy-gravity (1.24 g) industrial super-Earth (0.68 AU) ringed by foundry megacities & slipways.",
				"Vaelor III (Furnace) — Sulfuric greenhouse world (1.1 AU) with orbital chemical-propellant refineries.",
				"Vaelor IV (Kronos) — Turbulent super-Jovian (4.5 AU) ringed by massive VHN naval fortresses."
			],
			"tactical_notes": "Deep burnt-orange starlight; extraordinarily dense orbital defense grids.",
			"mission_tag": "VAELOR HEGEMONY CAPITAL"
		},
		{
			"id": "barrows_drift",
			"name": "Barrow's Drift",
			"faction_id": "TDF",
			"is_capital": false,
			"status_tag": "Southern Freeport Junction",
			"map_pos": Vector2(0.41, 0.80),
			"star_name": "Barrow",
			"spectral_class": "K5V Orange Dwarf (0.71 M☉)",
			"star_color": Color(1.0, 0.64, 0.34),
			"hyper_limit_lm": 7.3,
			"hyper_limit_au": 0.88,
			"planets": [
				"Shattered proto-planet debris disk (0.6-1.9 AU).",
				"Drift-9 — Hollowed-out carbonaceous asteroid freeport refueling depot."
			],
			"tactical_notes": "Navigational hazards and ice-dust clouds attenuate active radar range by 15%.",
			"mission_tag": ""
		},
		{
			"id": "deadmans_run",
			"name": "Deadman's Run",
			"faction_id": "ASHARI",
			"is_capital": false,
			"status_tag": "Lawless Corsair Bottleneck",
			"map_pos": Vector2(0.41, 0.92),
			"star_name": "Erebus",
			"spectral_class": "M3V Flare Red Dwarf (0.34 M☉)",
			"star_color": Color(1.0, 0.32, 0.22),
			"hyper_limit_lm": 3.1,
			"hyper_limit_au": 0.37,
			"planets": [
				"Uninhabited comet-swarm bottleneck where Syndicate corsairs ambush merchant convoys under stellar flare cover."
			],
			"tactical_notes": "Volatile M3V flares spike background radiation; extreme 3.1 lm tight hyper-limit.",
			"mission_tag": ""
		},
		{
			"id": "port_mirage",
			"name": "Port Mirage",
			"faction_id": "ASHARI",
			"is_capital": true,
			"status_tag": "Ashari Syndicate HQ",
			"map_pos": Vector2(0.60, 0.92),
			"star_name": "Mirage",
			"spectral_class": "K7V Orange-Red Dwarf + Dust Nebula (0.64 M☉)",
			"star_color": Color(0.98, 0.56, 0.42),
			"hyper_limit_lm": 6.2,
			"hyper_limit_au": 0.75,
			"planets": [
				"Port Mirage (Mirage III) — Hollowed nickel-iron planetoid (0.52 AU) hidden inside a reflective cometary dust cloud; Syndicate black-market shipyards."
			],
			"tactical_notes": "High sensor ghosting, stellar radiation bursts, and unflagged privateer squadrons.",
			"mission_tag": "BLACK-MARKET SHIPYARDS"
		}
	]

	sec.hyper_lanes = [
		{"from": "haven_7", "to": "concordia", "label": "Major Trunk", "type": "TRUNK"},
		{"from": "concordia", "to": "caledon", "label": "Northern Junction", "type": "TRUNK"},
		{"from": "concordia", "to": "kagura", "label": "Eastern Trade Lane", "type": "TRUNK"},
		{"from": "caledon", "to": "solace", "label": "Republic Link", "type": "STANDARD"},
		{"from": "caledon", "to": "new_geneva", "label": "Frontier Corridor", "type": "STANDARD"},
		{"from": "kagura", "to": "oakhaven", "label": "Eastern Trade Lane", "type": "STANDARD"},
		{"from": "new_geneva", "to": "veridian", "label": "Charter Corridor", "type": "STANDARD"},
		{"from": "veridian", "to": "oakhaven", "label": "Armistice Line", "type": "CONTESTED"},
		{"from": "solace", "to": "alcyone", "label": "Alcyone Spine", "type": "STANDARD"},
		{"from": "alcyone", "to": "vespera", "label": "Republic Frontier", "type": "STANDARD"},
		{"from": "new_geneva", "to": "vespera", "label": "Talos Approach", "type": "STANDARD"},
		{"from": "new_geneva", "to": "cinder", "label": "Mining Spur", "type": "STANDARD"},
		{"from": "oakhaven", "to": "tarsis_reach", "label": "Hegemony Supply Line", "type": "STANDARD"},
		{"from": "tarsis_reach", "to": "khoros", "label": "Hegemony Trunk", "type": "TRUNK"},
		{"from": "khoros", "to": "vaelor_prime", "label": "Hegemony Core", "type": "TRUNK"},
		{"from": "tarsis_reach", "to": "cinder", "label": "Contested Border", "type": "CONTESTED"},
		{"from": "vespera", "to": "barrows_drift", "label": "Southern Patrol", "type": "STANDARD"},
		{"from": "cinder", "to": "barrows_drift", "label": "Drift Link", "type": "STANDARD"},
		{"from": "barrows_drift", "to": "deadmans_run", "label": "Smuggler Run", "type": "SMUGGLER"},
		{"from": "deadmans_run", "to": "port_mirage", "label": "Corsair Spur", "type": "SMUGGLER"}
	]

	return sec
