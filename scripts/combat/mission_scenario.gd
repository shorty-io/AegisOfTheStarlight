class_name MissionScenario
extends RefCounted

# Declarative, data-driven Mission Scenario definitions (Phase C).
# Each mission specifies ONLY:
#   - Star system & metadata
#   - Fleet rosters (ship classes, positions, velocities, IFF, AI behaviors)
#   - High-level narrative triggers (alerts, ambushes, timed reinforcements)
#   - Victory / Defeat rules
# All Newtonian physics, missile salvos, two-way CM intercepts, PD, sidewalls,
# ROE, transponder scans, and escort formations run automatically in CombatEngine.

const ShipData = preload("res://scripts/resources/ship_data.gd")
const StarSystemData = preload("res://scripts/resources/star_system_data.gd")
const CombatConstantsRef = preload("res://scripts/combat/combat_constants.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CombatEngineRef = preload("res://scripts/combat/combat_engine.gd")

var mission_id: String = ""
var mission_title: String = ""
var flagship_id: String = "warspite"
var player_faction_id: String = CombatConstantsRef.DEFAULT_PLAYER_FACTION_ID
var star_system_data: Resource = null
var unit_specs: Array = []
var triggers: Array = []
var victory_rules: Dictionary = {}


func build_engine(seed_value: int = 20260301):
	var ships: Dictionary = ShipData.create_catalog()
	var engine = CombatEngineRef.new(seed_value)
	engine.player_faction_id = player_faction_id
	for spec in unit_specs:
		var ship_key: String = str(spec.get("ship_key", ""))
		var sdata: Resource = ships.get(ship_key, null) if not ship_key.is_empty() else null
		var cfg: Dictionary = spec.get("config", {}).duplicate(true)
		var unit = CombatUnitRef.from_ship_data(str(spec["unit_id"]), sdata, cfg)
		if cfg.has("strike_missile_id"):
			var smid: String = str(cfg["strike_missile_id"])
			if engine._missile_catalog.has(smid):
				unit.strike_missile_data = engine._missile_catalog[smid]
				unit.strike_range_lm = float(unit.strike_missile_data.max_range_lm)
		if spec.has("cold_start_delay_s"):
			unit.cold_start_ready_time = -1.0
		if spec.has("escape_accel_mps2"):
			var ea: Vector2 = spec["escape_accel_mps2"]
			unit.ai_escape_accel_m = PackedFloat64Array([ea.x, ea.y])
		engine.add_unit(
			unit,
			spec.get("pos_lm", Vector2.ZERO),
			spec.get("vel_c", Vector2.ZERO),
			spec.get("accel_mps2", Vector2.ZERO)
		)
	return engine


static func create_mission_01():
	var s = new()
	s.mission_id = "M01"
	s.mission_title = "MISSION 01: DIPLOMATIC IMMUNITY"
	s.flagship_id = "warspite"
	s.star_system_data = StarSystemData.create_caledon_system()
	s.unit_specs = [
		{
			"unit_id": "warspite",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(0.0, 0.0),
			"vel_c": Vector2(0.004, 0.0),
			"config": {
				"display_name": "RANS Warspite (CL-14)",
				"is_flagship": true,
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED,
				"ew_decoy_charges": 2
			}
		},
		{
			"unit_id": "spitfire",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.22, 0.24),
			"vel_c": Vector2(0.004, 0.0),
			"config": {
				"display_name": "RANS Spitfire (DD-42)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.22, 0.24)
			}
		},
		{
			"unit_id": "gallant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.22, -0.24),
			"vel_c": Vector2(0.004, 0.0),
			"config": {
				"display_name": "RANS Gallant (DD-47)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.22, -0.24)
			}
		},
		{
			"unit_id": "raider_dd_1",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(4.45, 0.8),
			"vel_c": Vector2(-0.005, -0.001),
			"config": {
				"display_name": "Unflagged Raider DD-1",
				"faction_id": "UNKNOWN",
				"true_display_name": "VHN Jackal-1 (DD)",
				"true_faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"ai_wake_range_lm": 4.45
			}
		},
		{
			"unit_id": "raider_dd_2",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(4.65, -0.75),
			"vel_c": Vector2(-0.005, 0.001),
			"config": {
				"display_name": "Unflagged Raider DD-2",
				"faction_id": "UNKNOWN",
				"true_display_name": "VHN Jackal-2 (DD)",
				"true_faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"ai_wake_range_lm": 4.45
			}
		},
		{
			"unit_id": "iron_talon",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(6.4, 0.45),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "Unflagged Raider BC-1",
				"faction_id": "UNKNOWN",
				"true_display_name": "VHN Iron Talon (BC)",
				"true_faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"ai_wake_range_lm": 5.5,
				"surrender_hull_ratio": 0.28
			}
		},
		{
			"unit_id": "black_spire",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(6.7, -0.55),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "Unflagged Raider BC-2",
				"faction_id": "UNKNOWN",
				"true_display_name": "VHN Black Spire (BC)",
				"true_faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"ai_wake_range_lm": 5.5,
				"surrender_hull_ratio": 0.25
			}
		}
	]
	s.triggers = [
		{
			"id": "m01_squadron_ambush_on_wedge",
			"on_event": "WEDGE_SPINUP_BEGIN",
			"action": "ALERT_FACTION",
			"faction_id": "UNKNOWN",
			"reason": "Unflagged raider squadron bringing all grav-drives online simultaneously!"
		},
		{
			"id": "m01_squadron_ambush_on_active_radar",
			"on_event": "ACTIVE_SENSORS_ON",
			"action": "ALERT_FACTION",
			"faction_id": "UNKNOWN",
			"reason": "Active radar emission detected — unflagged raider squadron lighting drives!"
		}
	]
	s.victory_rules = {
		"type": "NEUTRALIZE_ALL_HOSTILES",
		"require_orbit": true,
		"orbit_body_id": "caledon_prime",
		"orbit_body_name": "Caledon Prime",
		"orbit_target_lm": Vector2(10.0, 0.0),
		"orbit_radius_lm": 1.2
	}
	return s


static func create_mission_02a(heightened_alert: bool = false):
	var s = new()
	s.mission_id = "M02A"
	s.mission_title = (
		"MISSION 02A: OPERATION STARFALL [GARRISON ALERT]"
		if heightened_alert
		else "MISSION 02A: OPERATION STARFALL"
	)
	s.flagship_id = "warspite"
	s.star_system_data = StarSystemData.create_tarsis_reach_system()
	s.unit_specs = [
		{
			"unit_id": "warspite",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(0.0, 0.0),
			"vel_c": Vector2(0.075, 0.0),
			"config": {
				"display_name": "RANS Warspite (CL-14)",
				"is_flagship": true,
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"strike_salvos_max": 6,
				"strike_salvos_remaining": 6
			}
		},
		{
			"unit_id": "spitfire",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.22, 0.24),
			"vel_c": Vector2(0.075, 0.0),
			"config": {
				"display_name": "RANS Spitfire (DD-42)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.22, 0.24)
			}
		},
		{
			"unit_id": "gallant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.22, -0.24),
			"vel_c": Vector2(0.075, 0.0),
			"config": {
				"display_name": "RANS Gallant (DD-47)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.22, -0.24)
			}
		},
		{
			"unit_id": "spectre",
			"ship_key": "rans_spectre_ff",
			"pos_lm": Vector2(0.32, 0.0),
			"vel_c": Vector2(0.075, 0.0),
			"config": {
				"display_name": "RANS Spectre (FF-19)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(0.32, 0.0),
				"ew_decoy_charges": 2,
				"ew_decoy_strength": 14.0
			}
		},
		{
			"unit_id": "anvil_station",
			"ship_key": "",
			"pos_lm": Vector2(6.2, 0.0),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Depot 09 — Anvil Station",
				"hull_class": "STATION",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.STATIONARY_DEFENSE,
				"can_hyper": false,
				"max_hull_hp": 220.0,
				"max_sidewall_hp": 0.0,
				"armor_rating": 0.30,
				"base_pd_probability": 0.35,
				"strike_tubes": 4,
				"strike_salvos_max": 4,
				"strike_reload_seconds": 95.0,
				"cm_tubes": 4,
				"cm_salvos_max": 4
			}
		},
		{
			"unit_id": "hammerfall",
			"ship_key": "vhn_hammerfall_ca",
			"pos_lm": Vector2(6.0, 0.35),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "VHN Hammerfall (CA)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.COLD_DOCKED,
				"wedge_spinup_seconds": 60.0 if heightened_alert else 150.0,
				"port_sidewall_hp": 0.0,
				"starboard_sidewall_hp": 0.0
			}
		},
		{
			"unit_id": "picket_dd_1",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(3.4, 1.35),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "VHN Picket DD-1",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"sensor_mode": CombatUnitRef.SensorMode.ACTIVE if heightened_alert else CombatUnitRef.SensorMode.PASSIVE
			}
		},
		{
			"unit_id": "picket_dd_2",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(3.6, -1.35),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "VHN Picket DD-2",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"sensor_mode": CombatUnitRef.SensorMode.ACTIVE if heightened_alert else CombatUnitRef.SensorMode.PASSIVE
			}
		}
	]
	s.triggers = [
		{
			"id": "starfall_alert_on_active_radar",
			"on_event": "ACTIVE_SENSORS_ON",
			"action": "ALERT_FACTION",
			"faction_id": "VHN",
			"reason": "Active radar emission detected — VHN Hammerfall reactor cold-start initiated!"
		},
		{
			"id": "starfall_alert_on_first_shot",
			"on_event": "STRIKE_LAUNCHED",
			"action": "ALERT_FACTION",
			"faction_id": "VHN",
			"reason": "Anvil Station under fire — garrison alerted!"
		}
	]
	s.victory_rules = {
		"type": "DESTROY_TARGET",
		"target_unit_id": "anvil_station"
	}
	return s


static func create_mission_02b():
	var s = new()
	s.mission_id = "M02B"
	s.mission_title = "MISSION 02B: GHOST TRAIL"
	s.flagship_id = "warspite"
	s.star_system_data = StarSystemData.create_new_geneva_system()
	s.unit_specs = [
		{
			"unit_id": "warspite",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(0.0, 0.0),
			"vel_c": Vector2(0.003, 0.0),
			"config": {
				"display_name": "RANS Warspite (CL-14)",
				"is_flagship": true,
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED
			}
		},
		{
			"unit_id": "spitfire",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.22, 0.24),
			"vel_c": Vector2(0.003, 0.0),
			"config": {
				"display_name": "RANS Spitfire (DD-42)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.22, 0.24)
			}
		},
		{
			"unit_id": "gallant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.22, -0.24),
			"vel_c": Vector2(0.003, 0.0),
			"config": {
				"display_name": "RANS Gallant (DD-47)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.22, -0.24)
			}
		},
		{
			"unit_id": "spectre",
			"ship_key": "rans_spectre_ff",
			"pos_lm": Vector2(0.32, 0.0),
			"vel_c": Vector2(0.003, 0.0),
			"config": {
				"display_name": "RANS Spectre (FF-19)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(0.32, 0.0),
				"transponder_scanner_range_lm": 4.0,
				"ew_decoy_charges": 2
			}
		},
		{
			"unit_id": "convoy_alpha",
			"ship_key": "",
			"pos_lm": Vector2(3.8, 2.6),
			"vel_c": Vector2(0.002, 0.0005),
			"config": {
				"display_name": "Convoy Alpha (Talos Ore Haulers)",
				"hull_class": "FREIGHTER",
				"faction_id": "TALOS",
				"iff": CombatUnitRef.IFF.CIVILIAN,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"strike_tubes": 0,
				"cm_tubes": 0
			}
		},
		{
			"unit_id": "convoy_beta",
			"ship_key": "ksdf_corvette",
			"pos_lm": Vector2(3.9, -2.5),
			"vel_c": Vector2(0.002, -0.0004),
			"config": {
				"display_name": "Convoy Beta (KSDF Escort)",
				"faction_id": "KSDF",
				"iff": CombatUnitRef.IFF.NEUTRAL,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT
			}
		},
		{
			"unit_id": "qship",
			"ship_key": "vhn_blockade_runner",
			"pos_lm": Vector2(4.32, 0.55),
			"vel_c": Vector2(0.0025, 0.0),
			"escape_accel_mps2": Vector2(7200.0, 1200.0),
			"config": {
				"display_name": "Convoy Gamma (Starlight Merchant)",
				"faction_id": "TALOS",
				"iff": CombatUnitRef.IFF.CIVILIAN,
				"ai_behavior": CombatUnitRef.AIBehavior.BLOCKADE_RUNNER,
				"transponder_spoofed": true,
				"true_display_name": "VHN Q-Ship 'Starlight'",
				"true_faction_id": "VHN",
				"max_hull_hp": 130.0,
				"surrender_hull_ratio": 0.55,
				"strike_salvos_max": 3,
				"hyper_escape_seconds": 900.0
			}
		},
		{
			"unit_id": "shadow_fang",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(4.4, -1.6),
			"vel_c": Vector2(-0.002, 0.001),
			"config": {
				"display_name": "VHN Shadow Fang (BC)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"strike_salvos_max": 5,
				"visible_on_sensors": false
			}
		},
		{
			"unit_id": "ambush_dd_1",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(3.8, -1.2),
			"vel_c": Vector2(-0.002, 0.001),
			"config": {
				"display_name": "VHN Ambush DD-1",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"strike_salvos_max": 3,
				"visible_on_sensors": false
			}
		},
		{
			"unit_id": "ambush_dd_2",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(4.0, -1.9),
			"vel_c": Vector2(-0.002, 0.001),
			"config": {
				"display_name": "VHN Ambush DD-2",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"strike_salvos_max": 3,
				"visible_on_sensors": false
			}
		}
	]
	s.triggers = [
		{
			"id": "ghost_trail_ambush_on_unmask",
			"on_event": "TRANSPONDER_UNMASKED",
			"action": "ALERT_FACTION",
			"faction_id": "VHN",
			"reason": "Q-Ship distress burst detected — VHN Shadow Fang ambush wing igniting drives!"
		}
	]
	s.victory_rules = {
		"type": "CAPTURE_OR_NEUTRALIZE_TARGET",
		"target_unit_id": "qship",
		"require_all_hostiles_neutralized": true
	}
	return s


static func create_mission_03(glaive_salvos: int = 6, hammerfall_intact: bool = true):
	var s = new()
	s.mission_id = "M03"
	s.mission_title = "MISSION 03: OPERATION GLAIVE"
	s.flagship_id = "warspite"
	s.star_system_data = StarSystemData.create_veridian_system()
	var flag_salvos: int = clampi(glaive_salvos, 2, 6)
	var bc_salvos: int = maxi(4, flag_salvos)
	var dd_salvos: int = 4 if flag_salvos >= 4 else 3
	s.unit_specs = [
		# --- Friendly Combined Task Force (2 Light Battlecruisers + 4 Destroyers, all armed with Prototype RANS-M3 Glaive) ---
		# Translated out of hyper right inside Veridian's 12.2 lm hyper-limit (~12.11 lm from star) for rapid hit-and-run extraction!
		{
			"unit_id": "warspite",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(-1.05, 0.0),
			"vel_c": Vector2(0.002, 0.0),
			"config": {
				"display_name": "RANS Warspite (CL-14)",
				"is_flagship": true,
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED,
				"strike_missile_id": "rans_glaive",
				"strike_tubes": 6,
				"strike_salvos_max": flag_salvos,
				"strike_salvos_remaining": flag_salvos,
				"cm_salvos_max": 5,
				"cm_salvos_remaining": 5,
				"ew_decoy_charges": 2
			}
		},
		{
			"unit_id": "valiant",
			"ship_key": "rans_aegis_bc",
			"pos_lm": Vector2(-1.39, 0.0),
			"vel_c": Vector2(0.002, 0.0),
			"config": {
				"display_name": "RANS Valiant (BC-18)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.34, 0.0),
				"strike_missile_id": "rans_glaive",
				"strike_tubes": 6,
				"strike_salvos_max": bc_salvos,
				"strike_salvos_remaining": bc_salvos,
				"cm_salvos_max": 5,
				"cm_salvos_remaining": 5
			}
		},
		{
			"unit_id": "spitfire",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-1.23, 0.28),
			"vel_c": Vector2(0.002, 0.0),
			"config": {
				"display_name": "RANS Spitfire (DD-42)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.18, 0.28),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 5,
				"cm_salvos_remaining": 5
			}
		},
		{
			"unit_id": "gallant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-1.23, -0.28),
			"vel_c": Vector2(0.002, 0.0),
			"config": {
				"display_name": "RANS Gallant (DD-47)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.18, -0.28),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},
		{
			"unit_id": "defiant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-1.43, 0.56),
			"vel_c": Vector2(0.002, 0.0),
			"config": {
				"display_name": "RANS Defiant (DD-51)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.38, 0.56),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},
		{
			"unit_id": "halcyon",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-1.43, -0.56),
			"vel_c": Vector2(0.002, 0.0),
			"config": {
				"display_name": "RANS Halcyon (DD-54)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.38, -0.56),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},
		# --- Primary Target: Orbital Defense Construction at Veridian's New Geneva Jump Gate (9.8 lm — inside 10.2 lm Glaive standoff!) ---
		{
			"unit_id": "gate_bastion",
			"ship_key": "",
			"pos_lm": Vector2(8.75, 0.0),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Gate Bastion Construction (ODP-NG)",
				"hull_class": "STATION",
				"model_id": "gate_bastion_construction",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.STATIONARY_DEFENSE,
				"can_hyper": false,
				"max_hull_hp": 180.0,
				"max_sidewall_hp": 40.0,
				"armor_rating": 0.16,
				"base_pd_probability": 0.20,
				"strike_missile_id": "vhn_scythe",
				"strike_tubes": 3,
				"strike_salvos_max": 2,
				"strike_range_lm": 9.4,
				"cm_tubes": 2,
				"cm_salvos_max": 2
			}
		},
		# --- Protecting Hegemony Task Force: 1 Heavy Battlecruiser + 3 Light Battlecruisers + 6 Destroyers ---
		{
			"unit_id": "vhn_sovereign",
			"ship_key": "vhn_hammerfall_bc",
			"pos_lm": Vector2(8.55, 0.65),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "VHN Sovereign (BC)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 3,
				"cm_salvos_max": 3
			}
		},
		{
			"unit_id": "vhn_ironclaw",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(8.65, -0.75),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "VHN Ironclaw (CL)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 3,
				"cm_salvos_max": 2
			}
		},
		{
			"unit_id": "vhn_duskblade",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(8.95, 1.35),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "VHN Duskblade (CL)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 2,
				"cm_salvos_max": 2
			}
		},
		{
			"unit_id": "vhn_redoubt",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(9.05, -1.40),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "VHN Hammerfall (CA)" if hammerfall_intact else "VHN Redoubt (CL)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 2,
				"cm_salvos_max": 2
			}
		},
		{
			"unit_id": "vhn_dd_1",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(7.55, 1.65),
			"vel_c": Vector2(-0.003, -0.001),
			"config": {
				"display_name": "VHN Screen DD-1",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER
			}
		},
		{
			"unit_id": "vhn_dd_2",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(7.65, 0.95),
			"vel_c": Vector2(-0.003, 0.0),
			"config": {
				"display_name": "VHN Screen DD-2",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER
			}
		},
		{
			"unit_id": "vhn_dd_3",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(7.85, 0.30),
			"vel_c": Vector2(-0.003, 0.0),
			"config": {
				"display_name": "VHN Screen DD-3",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER
			}
		},
		{
			"unit_id": "vhn_dd_4",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(7.85, -0.30),
			"vel_c": Vector2(-0.003, 0.0),
			"config": {
				"display_name": "VHN Screen DD-4",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER
			}
		},
		{
			"unit_id": "vhn_dd_5",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(7.65, -0.95),
			"vel_c": Vector2(-0.003, 0.0),
			"config": {
				"display_name": "VHN Screen DD-5",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER
			}
		},
		{
			"unit_id": "vhn_dd_6",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(7.55, -1.65),
			"vel_c": Vector2(-0.003, 0.001),
			"config": {
				"display_name": "VHN Screen DD-6",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER
			}
		}
	]
	var reinf_eta_s: float = 1500.0
	s.triggers = [
		{
			"id": "m03_hyper_out_ready",
			"unit_status": {"unit_id": "gate_bastion", "status": "DESTROYED"},
			"actions": [
				{"type": "set_flag", "flag": "m03_hyper_ready_announced"},
				{
					"type": "log_event",
					"event": "HYPER_OUT_READY",
					"data": {"target_id": "gate_bastion", "target_name": {"$unit_name": "gate_bastion"}}
				}
			]
		},
		{
			"id": "m03_reinforcements_warning",
			"time_gte": 1200.0,
			"actions": [
				{"type": "set_flag", "flag": "m03_reinf_warn_announced"},
				{
					"type": "log_event",
					"event": "REINFORCEMENTS_WARNING",
					"data": {"eta_remaining_s": {"$time_until": reinf_eta_s}}
				}
			]
		},
		{
			"id": "m03_main_fleet_arrival",
			"time_gte": reinf_eta_s,
			"actions": [
				{"type": "set_flag", "flag": "m03_reinf_spawned"},
				{
					"type": "spawn_unit",
					"unit_id": "vhn_main_fleet_1",
					"ship_key": "vhn_tyrant_bb",
					"strike_missile_id": "vhn_scythe",
					"anchor": "$flagship",
					"offset_lm": Vector2(6.5, -1.8),
					"vel_c": Vector2(-0.015, 0.0),
					"config": {
						"display_name": "VHN Tyrant (BB) [MAIN FLEET]",
						"faction_id": "VHN",
						"iff": CombatUnitRef.IFF.HOSTILE,
						"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER
					}
				},
				{
					"type": "spawn_unit",
					"unit_id": "vhn_main_fleet_2",
					"ship_key": "vhn_hammerfall_bc",
					"strike_missile_id": "vhn_scythe",
					"anchor": "$flagship",
					"offset_lm": Vector2(6.5, 1.8),
					"vel_c": Vector2(-0.015, 0.0),
					"config": {
						"display_name": "VHN Dreadspire (BC) [MAIN FLEET]",
						"faction_id": "VHN",
						"iff": CombatUnitRef.IFF.HOSTILE,
						"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER
					}
				},
				{"type": "log_event", "event": "REINFORCEMENTS_ARRIVED", "data": {"count": 2}}
			]
		}
	]
	s.victory_rules = {
		"type": "DESTROY_AND_HYPER_OUT",
		"target_unit_id": "gate_bastion"
	}
	return s


static func create_mission_04(glaive_salvos: int = 6):
	var s = new()
	s.mission_id = "M04"
	s.mission_title = "MISSION 04: OPERATION LIFELINE"
	s.flagship_id = "warspite"
	s.star_system_data = StarSystemData.create_new_geneva_system()
	var flag_salvos: int = clampi(glaive_salvos, 4, 6)
	var bc_salvos: int = maxi(4, flag_salvos)
	var dd_salvos: int = 4 if flag_salvos >= 5 else 3

	# Corridor from Caledon Jump Gate (~(-0.2, 0.5)) toward Vespera Jump Gate (-0.85, -3.15)
	# ~2.5-3.2 lm convoy run at 0.095c -> ~20 minutes of tense escort combat where missile salvos
	# actually arrive and detonate during the transit!
	var gate_pos: Vector2 = Vector2(-0.85, -3.15)
	var transit_dir: Vector2 = (gate_pos - Vector2(-0.20, 0.50)).normalized()
	var convoy_vel: Vector2 = transit_dir * 0.080

	s.unit_specs = [
		# --- Friendly Glaive-Equipped Task Force 14.2 (5-finger V-echelon) ---
		{
			"unit_id": "warspite",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(-0.20, 0.50),
			"vel_c": transit_dir * 0.035,
			"config": {
				"display_name": "RANS Warspite (CL-14)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED,
				"is_flagship": true,
				"strike_missile_id": "rans_glaive",
				"strike_tubes": 6,
				"strike_salvos_max": flag_salvos,
				"strike_salvos_remaining": flag_salvos,
				"cm_salvos_max": 5,
				"cm_salvos_remaining": 5,
				"ew_decoy_charges": 2
			}
		},
		{
			"unit_id": "valiant",
			"ship_key": "rans_aegis_bc",
			"pos_lm": Vector2(-0.12, 0.84),
			"vel_c": transit_dir * 0.035,
			"config": {
				"display_name": "RANS Valiant (BC-18)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(0.08, 0.34),
				"strike_missile_id": "rans_glaive",
				"strike_tubes": 6,
				"strike_salvos_max": bc_salvos,
				"strike_salvos_remaining": bc_salvos,
				"cm_salvos_max": 5,
				"cm_salvos_remaining": 5
			}
		},
		{
			"unit_id": "spitfire",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.48, 0.68),
			"vel_c": transit_dir * 0.035,
			"config": {
				"display_name": "RANS Spitfire (DD-42)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.28, 0.18),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 5,
				"cm_salvos_remaining": 5
			}
		},
		{
			"unit_id": "gallant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(0.08, 0.68),
			"vel_c": transit_dir * 0.035,
			"config": {
				"display_name": "RANS Gallant (DD-47)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(0.28, 0.18),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},
		{
			"unit_id": "defiant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.76, 0.88),
			"vel_c": transit_dir * 0.035,
			"config": {
				"display_name": "RANS Defiant (DD-51)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.56, 0.38),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},
		{
			"unit_id": "halcyon",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(0.36, 0.88),
			"vel_c": transit_dir * 0.035,
			"config": {
				"display_name": "RANS Halcyon (DD-54)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(0.56, 0.38),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},
		# --- Protected Caledon Electronics Convoy (6 Talos Freighters in 2x3 box) ---
		{
			"unit_id": "freighter_1",
			"ship_key": "vhn_blockade_runner",
			"pos_lm": Vector2(-0.52, -0.25),
			"vel_c": convoy_vel,
			"config": {
				"display_name": "MV Caledon Star (Freighter 1)",
				"hull_class": "FREIGHTER",
				"faction_id": "CSDF",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"waypoint_lm": gate_pos,
				"max_hull_hp": 160.0,
				"max_sidewall_hp": 90.0,
				"max_acceleration_mps2": 12000.0,
				"max_speed_c": 0.095,
				"strike_tubes": 0,
				"cm_tubes": 0
			}
		},
		{
			"unit_id": "freighter_2",
			"ship_key": "vhn_blockade_runner",
			"pos_lm": Vector2(-0.12, -0.25),
			"vel_c": convoy_vel,
			"config": {
				"display_name": "MV Highlands Pride (Freighter 2)",
				"hull_class": "FREIGHTER",
				"faction_id": "CSDF",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"waypoint_lm": gate_pos,
				"max_hull_hp": 160.0,
				"max_sidewall_hp": 90.0,
				"max_acceleration_mps2": 12000.0,
				"max_speed_c": 0.095,
				"strike_tubes": 0,
				"cm_tubes": 0
			}
		},
		{
			"unit_id": "freighter_3",
			"ship_key": "vhn_blockade_runner",
			"pos_lm": Vector2(-0.58, -0.62),
			"vel_c": convoy_vel,
			"config": {
				"display_name": "MV Starlight Loom (Freighter 3)",
				"hull_class": "FREIGHTER",
				"faction_id": "CSDF",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"waypoint_lm": gate_pos,
				"max_hull_hp": 160.0,
				"max_sidewall_hp": 90.0,
				"max_acceleration_mps2": 12000.0,
				"max_speed_c": 0.095,
				"strike_tubes": 0,
				"cm_tubes": 0
			}
		},
		{
			"unit_id": "freighter_4",
			"ship_key": "vhn_blockade_runner",
			"pos_lm": Vector2(-0.18, -0.62),
			"vel_c": convoy_vel,
			"config": {
				"display_name": "MV Talos Venture (Freighter 4)",
				"hull_class": "FREIGHTER",
				"faction_id": "CSDF",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"waypoint_lm": gate_pos,
				"max_hull_hp": 160.0,
				"max_sidewall_hp": 90.0,
				"max_acceleration_mps2": 12000.0,
				"max_speed_c": 0.095,
				"strike_tubes": 0,
				"cm_tubes": 0
			}
		},
		{
			"unit_id": "freighter_5",
			"ship_key": "vhn_blockade_runner",
			"pos_lm": Vector2(-0.64, -0.98),
			"vel_c": convoy_vel,
			"config": {
				"display_name": "MV Geneva Belle (Freighter 5)",
				"hull_class": "FREIGHTER",
				"faction_id": "CSDF",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"waypoint_lm": gate_pos,
				"max_hull_hp": 160.0,
				"max_sidewall_hp": 90.0,
				"max_acceleration_mps2": 12000.0,
				"max_speed_c": 0.095,
				"strike_tubes": 0,
				"cm_tubes": 0
			}
		},
		{
			"unit_id": "freighter_6",
			"ship_key": "vhn_blockade_runner",
			"pos_lm": Vector2(-0.24, -0.98),
			"vel_c": convoy_vel,
			"config": {
				"display_name": "MV Boreas Runner (Freighter 6)",
				"hull_class": "FREIGHTER",
				"faction_id": "CSDF",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"waypoint_lm": gate_pos,
				"max_hull_hp": 160.0,
				"max_sidewall_hp": 90.0,
				"max_acceleration_mps2": 12000.0,
				"max_speed_c": 0.095,
				"strike_tubes": 0,
				"cm_tubes": 0
			}
		},
		# --- Hidden Hegemony Ambush Pincer Alpha (2 Scythe-armed Hammerfall BCs + 2 DDs, Eastern Flank) ---
		# Positioned ~8.2-8.8 lm off the convoy: close enough for real Scythe vs Glaive duels,
		# far enough for TF 14.2 to intercept and screen incoming salvos!
		{
			"unit_id": "ambush_bc_1",
			"ship_key": "vhn_hammerfall_bc",
			"pos_lm": Vector2(6.40, -1.20),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "VHN Ironclad (BC-09)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 3.2,
				"strike_missile_id": "vhn_scythe",
				"strike_tubes": 6,
				"strike_reload_seconds": 36.0,
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2
			}
		},
		{
			"unit_id": "ambush_bc_2",
			"ship_key": "vhn_hammerfall_bc",
			"pos_lm": Vector2(6.90, -1.95),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "VHN Stormbreaker (BC-12)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 3.2,
				"strike_missile_id": "vhn_scythe",
				"strike_tubes": 6,
				"strike_reload_seconds": 36.0,
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2
			}
		},
		{
			"unit_id": "ambush_dd_1",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(5.90, -0.85),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "VHN Jackal-1 (DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 3.2,
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2
			}
		},
		{
			"unit_id": "ambush_dd_2",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(6.25, -2.35),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "VHN Jackal-2 (DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 3.2,
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2
			}
		},
		# --- Hidden Hegemony Ambush Pincer Beta (2 Scythe-armed Hammerfall BCs + 2 DDs, Western / Gate Flank) ---
		{
			"unit_id": "ambush_bc_3",
			"ship_key": "vhn_hammerfall_bc",
			"pos_lm": Vector2(-6.90, -2.10),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "VHN Blackspire (BC-15)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 3.2,
				"strike_missile_id": "vhn_scythe",
				"strike_tubes": 6,
				"strike_reload_seconds": 36.0,
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2
			}
		},
		{
			"unit_id": "ambush_bc_4",
			"ship_key": "vhn_hammerfall_bc",
			"pos_lm": Vector2(-7.40, -2.90),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "VHN Obsidian (BC-17)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 3.2,
				"strike_missile_id": "vhn_scythe",
				"strike_tubes": 6,
				"strike_reload_seconds": 36.0,
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2
			}
		},
		{
			"unit_id": "ambush_dd_3",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(-6.40, -1.75),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "VHN Jackal-3 (DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 3.2,
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2
			}
		},
		{
			"unit_id": "ambush_dd_4",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(-6.75, -3.25),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "VHN Jackal-4 (DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 3.2,
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2
			}
		}
	]
	s.triggers = [
		{
			"id": "m04_ghost_warning",
			"time_gte": 35.0,
			"actions": [
				{"type": "set_flag", "flag": "m04_ghost_warned"},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {"text": "Passive gravitic ghosts detected off the New Geneva transit lane — Hegemony ambush suspected!"}
				}
			]
		},
		{
			"id": "m04_pincer_alpha",
			"time_gte": 90.0,
			"actions": [
				{"type": "set_flag", "flag": "m04_pincer_a_sprung"},
				{"type": "alert_units", "units": ["ambush_bc_1", "ambush_bc_2", "ambush_dd_1", "ambush_dd_2"]},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {"text": "HEGEMONY AMBUSH PINCER ALPHA UNMASKED! 2 VHN Hammerfall BCs + 2 DDs powering wedges off the eastern flank!"}
				}
			]
		},
		{
			"id": "m04_pincer_beta",
			"time_gte": 220.0,
			"actions": [
				{"type": "set_flag", "flag": "m04_pincer_b_sprung"},
				{"type": "alert_units", "units": ["ambush_bc_3", "ambush_bc_4", "ambush_dd_3", "ambush_dd_4"]},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {"text": "SECOND AMBUSH PINCER BETA UNMASKED! 2 more VHN Hammerfall BCs + 2 DDs closing on the Vespera corridor!"}
				}
			]
		}
	]
	s.victory_rules = {
		"type": "ESCORT_CONVOY",
		"extract_pos_lm": gate_pos,
		"extract_radius_lm": 0.75,
		"extract_label": "VESPERA JUMP GATE",
		"min_victory_survivors": 3
	}
	return s


static func create_mission_05(glaive_salvos: int = 6):
	var s = new()
	s.mission_id = "M05"
	s.mission_title = "MISSION 05: SOVEREIGN WITNESS"
	s.flagship_id = "warspite"
	s.star_system_data = StarSystemData.create_new_geneva_system()
	var flag_salvos: int = clampi(glaive_salvos, 4, 6)
	var bc_salvos: int = maxi(4, flag_salvos)
	var dd_salvos: int = 4 if flag_salvos >= 5 else 3

	# USFN fact-finding delegation transits New Geneva from Caledon Gate toward Veridian Gate,
	# inside New Geneva's 10.1 lm hyper-limit circle (centered at star_world_origin_lm = (5.12, -7.94)).
	# Upon ambush at T+01:10, USFN Herald breaks radially outward (NNW) straight to the exact 10.1 lm hyper-limit line.
	var veridian_dir: Vector2 = Vector2(0.92, -0.39).normalized()
	var shift_lm: Vector2 = Vector2(2.05, -0.65)
	var herald_start_lm: Vector2 = Vector2(-0.10, 0.45) + shift_lm
	var star_origin_lm: Vector2 = s.star_system_data.star_world_origin_lm
	var radial_out: Vector2 = (herald_start_lm - star_origin_lm).normalized()
	var vip_escape_lm: Vector2 = star_origin_lm + radial_out * float(s.star_system_data.hyper_limit_lm)

	s.unit_specs = [
		# --- Friendly Task Force 14.2 (Policing patrol offset ~2.5 lm SW of the USFN lane, inside hyper-limit, 5-finger V-echelon) ---
		{
			"unit_id": "warspite",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(-1.85, -1.25) + shift_lm,
			"vel_c": Vector2(0.02, 0.01),
			"config": {
				"display_name": "RANS Warspite (CL-14)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED,
				"is_flagship": true,
				"strike_missile_id": "rans_glaive",
				"strike_tubes": 6,
				"strike_salvos_max": flag_salvos,
				"strike_salvos_remaining": flag_salvos,
				"cm_salvos_max": 5,
				"cm_salvos_remaining": 5,
				"ew_decoy_charges": 2
			}
		},
		{
			"unit_id": "valiant",
			"ship_key": "rans_aegis_bc",
			"pos_lm": Vector2(-2.19, -1.25) + shift_lm,
			"vel_c": Vector2(0.02, 0.01),
			"config": {
				"display_name": "RANS Valiant (BC-18)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.34, 0.0),
				"strike_missile_id": "rans_glaive",
				"strike_tubes": 6,
				"strike_salvos_max": bc_salvos,
				"strike_salvos_remaining": bc_salvos,
				"cm_salvos_max": 5,
				"cm_salvos_remaining": 5
			}
		},
		{
			"unit_id": "spitfire",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-2.03, -0.97) + shift_lm,
			"vel_c": Vector2(0.02, 0.01),
			"config": {
				"display_name": "RANS Spitfire (DD-42)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.18, 0.28),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 5,
				"cm_salvos_remaining": 5
			}
		},
		{
			"unit_id": "gallant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-2.03, -1.53) + shift_lm,
			"vel_c": Vector2(0.02, 0.01),
			"config": {
				"display_name": "RANS Gallant (DD-47)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.18, -0.28),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},
		{
			"unit_id": "defiant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-2.23, -0.69) + shift_lm,
			"vel_c": Vector2(0.02, 0.01),
			"config": {
				"display_name": "RANS Defiant (DD-51)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.38, 0.56),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},
		{
			"unit_id": "halcyon",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-2.23, -1.81) + shift_lm,
			"vel_c": Vector2(0.02, 0.01),
			"config": {
				"display_name": "RANS Halcyon (DD-54)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.38, -0.56),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": dd_salvos,
				"strike_salvos_remaining": dd_salvos,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},
		# --- USFN Fact-Finding Delegation (Caledon Gate -> Veridian Gate) ---
		{
			"unit_id": "usfn_arbiter",
			"ship_key": "usfn_patrol_cruiser",
			"pos_lm": Vector2(0.45, 0.25) + shift_lm,
			"vel_c": veridian_dir * 0.008,
			"config": {
				"display_name": "USFN Arbiter (CA-01)",
				"faction_id": "USFN",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"waypoint_lm": Vector2(8.0, -3.0) + shift_lm,
				"max_speed_c": 0.045
			}
		},
		{
			"unit_id": "usfn_valour",
			"ship_key": "usfn_destroyer",
			"pos_lm": Vector2(0.15, -0.10) + shift_lm,
			"vel_c": veridian_dir * 0.008,
			"config": {
				"display_name": "USFN Valour (DD-11)",
				"faction_id": "USFN",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"max_hull_hp": 80.0,
				"max_sidewall_hp": 65.0
			}
		},
		{
			"unit_id": "usfn_herald",
			"ship_key": "usfn_fast_picket",
			"pos_lm": herald_start_lm,
			"vel_c": veridian_dir * 0.008,
			"config": {
				"display_name": "USFN Herald (Investigator Picket — VIP)",
				"hull_class": "PKT",
				"faction_id": "USFN",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"waypoint_lm": Vector2(8.0, -3.0) + shift_lm,
				"max_hull_hp": 125.0,
				"max_sidewall_hp": 105.0,
				"ew_jammer_strength": 0.15,
				"max_acceleration_mps2": 72000.0,
				"max_speed_c": 0.118,
				"strike_tubes": 0,
				"cm_tubes": 0
			}
		},
		# --- Anonymous / Unflagged False-Flag Raiders (Hidden until T+01:10) ---
		# Pursuit Wing: 1 Raider BC + 3 Fast Raider DDs hunting USFN Herald (2 salvos remaining after Arbiter ambush)
		{
			"unit_id": "raider_bc_1",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(2.20, 0.85) + shift_lm,
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Unflagged Raider BC-1",
				"true_display_name": "VHN Shadowblade (BC)",
				"faction_id": "UNIDENTIFIED",
				"true_faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.8,
				"strike_reload_seconds": 240.0,
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2
			}
		},
		{
			"unit_id": "raider_dd_1",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(1.90, 1.25) + shift_lm,
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Unflagged Raider DD-1",
				"true_display_name": "VHN Jackal-Alpha (DD)",
				"faction_id": "UNIDENTIFIED",
				"true_faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.8,
				"strike_reload_seconds": 240.0,
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2
			}
		},
		{
			"unit_id": "raider_dd_2",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(2.15, 1.60) + shift_lm,
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Unflagged Raider DD-2",
				"true_display_name": "VHN Jackal-Beta (DD)",
				"faction_id": "UNIDENTIFIED",
				"true_faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.8,
				"strike_reload_seconds": 240.0,
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2
			}
		},
		{
			"unit_id": "raider_dd_3",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(2.40, 0.45) + shift_lm,
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Unflagged Raider DD-3",
				"true_display_name": "VHN Jackal-Gamma (DD)",
				"faction_id": "UNIDENTIFIED",
				"true_faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.8,
				"strike_reload_seconds": 240.0,
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2
			}
		},
		# Blocking Wing: 2 Scythe-armed Hammerfall BCs screening TF 14.2
		{
			"unit_id": "blocker_bc_1",
			"ship_key": "vhn_hammerfall_bc",
			"pos_lm": Vector2(1.45, -1.95) + shift_lm,
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Unflagged Heavy BC-2",
				"true_display_name": "VHN Ironspire (BC)",
				"faction_id": "UNIDENTIFIED",
				"true_faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 2.0,
				"strike_missile_id": "vhn_scythe",
				"strike_tubes": 4,
				"strike_reload_seconds": 45.0,
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2
			}
		},
		{
			"unit_id": "blocker_bc_2",
			"ship_key": "vhn_hammerfall_bc",
			"pos_lm": Vector2(1.90, -2.55) + shift_lm,
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Unflagged Heavy BC-3",
				"true_display_name": "VHN Bloodforge (BC)",
				"faction_id": "UNIDENTIFIED",
				"true_faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 2.0,
				"strike_missile_id": "vhn_scythe",
				"strike_tubes": 4,
				"strike_reload_seconds": 45.0,
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2
			}
		}
	]
	s.triggers = [
		{
			"id": "m05_usfn_hail",
			"time_gte": 20.0,
			"actions": [
				{"type": "set_flag", "flag": "m05_usfn_hailed"},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "USFN ARBITER (CA-01)",
						"voice_id": "usfn_arbiter_hail",
						"urgent": false,
						"text": "Republic vessels, this is USFN Arbiter. Maintain treaty separation — the Federation requires no Alcyone escort in New Geneva."
					}
				}
			]
		},
		{
			"id": "m05_false_flag_ambush",
			"time_gte": 70.0,
			"actions": [
				{"type": "set_flag", "flag": "m05_ambush_sprung"},
				# Pursuit wing just expended their opening ambush salvo destroying USFN Arbiter;
				# stagger their reload timers so TF 14.2 has a genuine Glaive intercept window.
				{
					"type": "alert_units",
					"all_hostiles": true,
					"fire_delay_by_unit": {
						"raider_dd_1": 50.0,
						"raider_dd_2": 65.0,
						"raider_dd_3": 80.0,
						"raider_bc_1": 60.0,
						"blocker_bc_1": 65.0,
						"blocker_bc_2": 80.0
					},
					"fire_delay_default": 85.0
				},
				# Dramatic Beat 2: point-blank surprise salvo destroys the lead USFN cruiser before TF 14.2 can intervene
				{
					"type": "destroy_unit",
					"unit": "usfn_arbiter",
					"killer_id": "raider_bc_1",
					"weapon": "AMBUSH SALVO",
					"target_friendly": true
				},
				{"type": "set_waypoint", "unit": "usfn_herald", "pos_lm": vip_escape_lm},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "MAYDAY — USFN HERALD",
						"voice_id": "usfn_herald_mayday",
						"urgent": true,
						"text": "Unflagged raiders just destroyed Arbiter! Breaking for the hyper-limit with the Veridian investigators — Republic ships, intercept them!"
					}
				}
			]
		},
		{
			"id": "m05_herald_hyper_escape",
			"distance_lte": {"a": "usfn_herald", "b": vip_escape_lm, "lm": 0.85},
			"actions": [
				{"type": "set_unit_status", "unit": "usfn_herald", "status": "HYPERED_OUT"},
				{"type": "stop_unit", "unit": "usfn_herald"},
				{
					"type": "log_event",
					"event": "CONVOY_EXTRACTED",
					"data": {"unit_id": "usfn_herald", "display_name": {"$unit_name": "usfn_herald"}, "extracted": 1, "total": 1}
				},
				{"type": "set_flag", "flag": "m05_vip_extracted"}
			]
		}
	]
	s.victory_rules = {
		"type": "RESCUE_VIP",
		"vip_unit_id": "usfn_herald",
		"extract_pos_lm": vip_escape_lm,
		"extract_radius_lm": 0.85,
		"extract_label": "USFN HERALD HYPER-LIMIT ESCAPE",
		"vip_extracted_flag": "m05_vip_extracted",
		"ambush_flag": "m05_ambush_sprung"
	}
	return s


static func create_mission_06(glaive_salvos: int = 8):
	var s = new()
	s.mission_id = "M06"
	s.mission_title = "MISSION 06: TWILIGHT ENVOY"
	s.flagship_id = "warspite"
	s.star_system_data = StarSystemData.create_cinder_system()
	var ashfall_lm: Vector2 = Vector2(3.80, 0.50)
	var approach_dir: Vector2 = (ashfall_lm - Vector2(0.0, 0.0)).normalized()
	var salvos: int = clampi(glaive_salvos, 6, 10)

	s.unit_specs = [
		# --- Friendly Task Force 14.2 (Reduced Act I Core: Warspite + Spitfire + Gallant, Glaive-equipped) ---
		{
			"unit_id": "warspite",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(0.0, 0.0),
			"vel_c": approach_dir * 0.008,
			"config": {
				"display_name": "RANS Warspite (CL-14)",
				"is_flagship": true,
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED,
				"waypoint_lm": ashfall_lm,
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos,
				"strike_salvos_remaining": salvos,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 58000.0,
				"max_speed_c": 0.14,
				"ew_decoy_charges": 2
			}
		},
		{
			"unit_id": "spitfire",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.18, 0.22),
			"vel_c": approach_dir * 0.008,
			"config": {
				"display_name": "RANS Spitfire (DD-42)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.18, 0.22),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos,
				"strike_salvos_remaining": salvos,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.15
			}
		},
		{
			"unit_id": "gallant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.18, -0.22),
			"vel_c": approach_dir * 0.008,
			"config": {
				"display_name": "RANS Gallant (DD-47)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.18, -0.22),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos,
				"strike_salvos_remaining": salvos,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.15
			}
		},
		# --- Friendly Diplomatic Fast Picket (VIP — must reach Cinder I / Ashfall orbit) ---
		{
			"unit_id": "rans_mercury",
			"ship_key": "rans_fast_picket",
			"pos_lm": Vector2(0.32, 0.04),
			"vel_c": approach_dir * 0.008,
			"config": {
				"display_name": "RANS Mercury (Diplomatic Picket — VIP)",
				"hull_class": "PKT",
				"faction_id": "RANS",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"waypoint_lm": ashfall_lm,
				"max_hull_hp": 140.0,
				"max_sidewall_hp": 120.0,
				"ew_jammer_strength": 0.25,
				"base_pd_probability": 0.24,
				"max_acceleration_mps2": 58000.0,
				"max_speed_c": 0.14,
				"strike_tubes": 0,
				"cm_tubes": 0
			}
		},
		# --- Wave 1: Brotherhood Flight Alpha (3 Ash-Wasp LACs — forward bait wave, wakes T+01:05) ---
		{
			"unit_id": "lac_a1",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(2.15, 0.45),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Brotherhood Ash-Wasp A1 (LAC)",
				"faction_id": "TDF",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.15,
				"strike_salvos_max": 1,
				"strike_salvos_remaining": 1
			}
		},
		{
			"unit_id": "lac_a2",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(2.30, 0.08),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Brotherhood Ash-Wasp A2 (LAC)",
				"faction_id": "TDF",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.15,
				"strike_salvos_max": 1,
				"strike_salvos_remaining": 1
			}
		},
		{
			"unit_id": "lac_a3",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(2.22, -0.28),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Brotherhood Ash-Wasp A3 (LAC)",
				"faction_id": "TDF",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.15,
				"strike_salvos_max": 1,
				"strike_salvos_remaining": 1
			}
		},
		# --- Wave 2: Twilight Pincer — Flight Beta (3 LACs North) & Flight Gamma (2 LACs South), wakes T+04:20 ---
		{
			"unit_id": "lac_b1",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(1.90, 2.05),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Brotherhood Ash-Wasp B1 (LAC)",
				"faction_id": "TDF",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.15,
				"strike_salvos_max": 1,
				"strike_salvos_remaining": 1
			}
		},
		{
			"unit_id": "lac_b2",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(2.20, 2.20),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Brotherhood Ash-Wasp B2 (LAC)",
				"faction_id": "TDF",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.15,
				"strike_salvos_max": 1,
				"strike_salvos_remaining": 1
			}
		},
		{
			"unit_id": "lac_b3",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(2.48, 2.00),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Brotherhood Ash-Wasp B3 (LAC)",
				"faction_id": "TDF",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.15,
				"strike_salvos_max": 1,
				"strike_salvos_remaining": 1
			}
		},
		{
			"unit_id": "lac_c1",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(1.90, -1.80),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Brotherhood Ash-Wasp C1 (LAC)",
				"faction_id": "TDF",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.15,
				"strike_salvos_max": 1,
				"strike_salvos_remaining": 1
			}
		},
		{
			"unit_id": "lac_c2",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(2.32, -1.75),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Brotherhood Ash-Wasp C2 (LAC)",
				"faction_id": "TDF",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.15,
				"strike_salvos_max": 1,
				"strike_salvos_remaining": 1
			}
		},
		# --- Wave 3: Mandatory Brotherhood LAC Tender (BNS Furnace Queen) + 2 Hunter LACs, wakes T+08:30 ---
		{
			"unit_id": "furnace_queen",
			"ship_key": "bns_lac_tender",
			"pos_lm": Vector2(3.35, 1.15),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "BNS Furnace Queen (Brotherhood LAC Tender)",
				"true_display_name": "BNS Furnace Queen (Vaelor-Supplied Tender)",
				"faction_id": "TDF",
				"true_faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.4,
				"strike_tubes": 3,
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2,
				"cm_salvos_max": 1,
				"cm_salvos_remaining": 1
			}
		},
		{
			"unit_id": "lac_h1",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(3.15, 1.35),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Brotherhood Hunter-1 (LAC)",
				"faction_id": "TDF",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.3,
				"strike_salvos_max": 1,
				"strike_salvos_remaining": 1
			}
		},
		{
			"unit_id": "lac_h2",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(3.45, 0.90),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Brotherhood Hunter-2 (LAC)",
				"faction_id": "TDF",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.AMBUSH_LURK,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"ai_wake_range_lm": 1.3,
				"strike_salvos_max": 1,
				"strike_salvos_remaining": 1
			}
		}
	]
	s.triggers = [
		{
			"id": "m06_governor_hail",
			"time_gte": 25.0,
			"actions": [
				{"type": "set_flag", "flag": "m06_governor_hailed"},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "GOVERNOR TAREK SOLIS (ASHFALL)",
						"voice_id": "ashfall_governor_hail",
						"urgent": false,
						"text": "Task Force 14.2, welcome to Cinder! Be advised: Brotherhood of Ashfall militants have hijacked orbital defense LAC hangars and gone dark in the mining belt. Keep RANS Mercury safe!"
					}
				}
			]
		},
		{
			"id": "m06_wave_1",
			"time_gte": 65.0,
			"actions": [
				{"type": "set_flag", "flag": "m06_wave1_sprung"},
				{
					"type": "reveal_units",
					"units": ["lac_a1", "lac_a2", "lac_a3"],
					"fire_delay": {"base": 20.0, "step": 8.0}
				},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "SENSORS — CINDER BELT",
						"urgent": true,
						"text": "Three high-G LAC wedges flaring dead ahead! Brotherhood Ash-Wasp Flight Alpha inbound at 820 G!"
					}
				}
			]
		},
		{
			"id": "m06_wave_2",
			"time_gte": 260.0,
			"actions": [
				{"type": "set_flag", "flag": "m06_wave2_sprung"},
				{
					"type": "reveal_units",
					"units": ["lac_b1", "lac_b2", "lac_b3", "lac_c1", "lac_c2"],
					"fire_delay": {"base": 25.0, "step": 10.0, "modulo": 4}
				},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "SENSORS — TWILIGHT PINCER",
						"urgent": true,
						"text": "Multiple stealth LACs lighting up on BOTH flanks! Five Brotherhood Ash-Wasps converging on RANS Mercury!"
					}
				}
			]
		},
		{
			"id": "m06_wave_3",
			"time_gte": 510.0,
			"actions": [
				{"type": "set_flag", "flag": "m06_wave3_sprung"},
				{
					"type": "reveal_units",
					"units": ["furnace_queen", "lac_h1", "lac_h2"],
					"unmask": true,
					"fire_delay": {"base": 22.0, "step": 10.0}
				},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "TACTICAL — MANDATORY TARGET",
						"urgent": true,
						"text": "Brotherhood LAC Tender BNS Furnace Queen unmasked behind Ashfall's terminator with two Hunter LACs! Neutralize Furnace Queen to secure Ashfall orbit!"
					}
				}
			]
		},
		{
			"id": "m06_mercury_arrival",
			"distance_lte": {"a": "rans_mercury", "b": ashfall_lm, "lm": 0.65},
			"actions": [
				{"type": "set_flag", "flag": "m06_mercury_arrived"},
				{"type": "stop_unit", "unit": "rans_mercury", "clear_waypoint": true},
				{
					"type": "log_event",
					"event": "CONVOY_EXTRACTED",
					"data": {"unit_id": "rans_mercury", "display_name": {"$unit_name": "rans_mercury"}, "extracted": 1, "total": 1}
				},
				{
					"type": "log_event",
					"when": {"not": {"units_neutralized": ["furnace_queen"]}},
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "RANS MERCURY (PKT-04)",
						"urgent": false,
						"text": "We have reached Ashfall holding orbit! Neutralize BNS Furnace Queen so our shuttles can safely dock with the Governor's tether!"
					}
				}
			]
		}
	]
	s.victory_rules = {
		"type": "ESCORT_AND_ELIMINATE",
		"vip_unit_id": "rans_mercury",
		"mandatory_target_id": "furnace_queen",
		"orbit_body_id": "cinder_i",
		"orbit_body_name": "CINDER I (ASHFALL)",
		"extract_pos_lm": ashfall_lm,
		"extract_radius_lm": 0.65,
		"extract_label": "CINDER I (ASHFALL) ORBITAL INSERTION",
		"vip_arrived_flag": "m06_mercury_arrived"
	}
	return s


static func create_mission_07(glaive_salvos: int = 8):
	var s = new()
	s.mission_id = "M07"
	s.mission_title = "MISSION 07: BROKEN FORGE"
	s.flagship_id = "warspite"
	s.star_system_data = StarSystemData.create_vespera_system()
	var salvos_flag: int = clampi(glaive_salvos, 6, 10)
	var salvos_esc: int = clampi(glaive_salvos - 2, 5, 8)

	# Geometry inside Vespera's 9.2 lm K1V hyper-limit:
	# - Vespera II (Aurelia) & 3 Orbital Factories at (-3.01, -1.09) lm
	# - TF 14.2 starts on SE Barrow's Drift patrol at (+3.20, +1.80) lm (~6.85 lm from Aurelia -> visible on 1.0x holotank!)
	# - Vaelor Task Group Obsidian coasted in ballistically from NNW to (-3.80, -6.90) lm (~5.9 lm from factories, ~11.2 lm from TF 14.2!)
	var patrol_wp: Vector2 = Vector2(2.40, 1.35)
	var escape_dir: Vector2 = Vector2(0.84, -0.54).normalized()
	var escape_accel_bc: PackedFloat64Array = PackedFloat64Array([escape_dir.x * 3400.0, escape_dir.y * 3400.0])
	var escape_accel_dd: PackedFloat64Array = PackedFloat64Array([escape_dir.x * 4600.0, escape_dir.y * 4600.0])

	s.unit_specs = [
		# --- Friendly Task Force 14.2 (Reinforced Vespera Patrol: 2 CL + 3 DD, Glaive-armed) ---
		{
			"unit_id": "warspite",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(3.20, 1.80),
			"vel_c": Vector2(-0.005, -0.003),
			"config": {
				"display_name": "RANS Warspite (CL-14)",
				"is_flagship": true,
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED,
				"waypoint_lm": patrol_wp,
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_flag,
				"strike_salvos_remaining": salvos_flag,
				"cm_salvos_max": 8,
				"cm_salvos_remaining": 8,
				"max_acceleration_mps2": 58000.0,
				"max_speed_c": 0.14,
				"ew_decoy_charges": 3
			}
		},
		{
			"unit_id": "valiant",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(3.52, 1.58),
			"vel_c": Vector2(-0.005, -0.003),
			"config": {
				"display_name": "RANS Valiant (CL-18)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(0.32, -0.22),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_esc,
				"strike_salvos_remaining": salvos_esc,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 58000.0,
				"max_speed_c": 0.14
			}
		},
		{
			"unit_id": "spitfire",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(2.92, 2.06),
			"vel_c": Vector2(-0.005, -0.003),
			"config": {
				"display_name": "RANS Spitfire (DD-42)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.28, 0.26),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_esc,
				"strike_salvos_remaining": salvos_esc,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.15
			}
		},
		{
			"unit_id": "gallant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(3.48, 2.08),
			"vel_c": Vector2(-0.005, -0.003),
			"config": {
				"display_name": "RANS Gallant (DD-47)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(0.28, 0.28),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_esc,
				"strike_salvos_remaining": salvos_esc,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.15
			}
		},
		{
			"unit_id": "halcyon",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(2.90, 1.50),
			"vel_c": Vector2(-0.005, -0.003),
			"config": {
				"display_name": "RANS Halcyon (DD-51)",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.30, -0.30),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_esc,
				"strike_salvos_remaining": salvos_esc,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.15
			}
		},
		# --- Friendly Vespera II (Aurelia) Orbital Factories (Civilian/Industrial — doomed to ballistic strike) ---
		{
			"unit_id": "vespera_forge_1",
			"ship_key": "anvil_station",
			"pos_lm": Vector2(-2.65, -1.52),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Aurelia Forge-1 (Orbital Foundry)",
				"hull_class": "STATION",
				"faction_id": "RANS",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.STATIONARY_DEFENSE,
				"max_hull_hp": 70.0,
				"max_sidewall_hp": 30.0,
				"strike_tubes": 0,
				"cm_tubes": 1,
				"cm_salvos_max": 1,
				"cm_salvos_remaining": 1,
				"can_hyper": false
			}
		},
		{
			"unit_id": "vespera_glaive_ring",
			"ship_key": "anvil_station",
			"pos_lm": Vector2(-3.45, -1.18),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Glaive Assembly Ring-2 (Ordnance Plant)",
				"hull_class": "STATION",
				"faction_id": "RANS",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.STATIONARY_DEFENSE,
				"max_hull_hp": 70.0,
				"max_sidewall_hp": 30.0,
				"strike_tubes": 0,
				"cm_tubes": 1,
				"cm_salvos_max": 1,
				"cm_salvos_remaining": 1,
				"can_hyper": false
			}
		},
		{
			"unit_id": "vespera_refinery_3",
			"ship_key": "anvil_station",
			"pos_lm": Vector2(-2.90, -0.58),
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "Tartarus Ore Refinery-3 (Alloy Plant)",
				"hull_class": "STATION",
				"faction_id": "RANS",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.STATIONARY_DEFENSE,
				"max_hull_hp": 70.0,
				"max_sidewall_hp": 30.0,
				"strike_tubes": 0,
				"cm_tubes": 1,
				"cm_salvos_max": 1,
				"cm_salvos_remaining": 1,
				"can_hyper": false
			}
		},
		# --- Hostile Force: Vaelor Deep-Strike Squadron "Task Group Obsidian" (7 Ships, Ballistic Infiltration) ---
		# Unmasks at T+01:30 just 5.9 lm north of Aurelia's factories, fires real Scythe salvos at all 3, then races NE for hyper!
		{
			"unit_id": "vhn_nightblade",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(-3.60, -6.75),
			"vel_c": Vector2(0.004, -0.002),
			"config": {
				"display_name": "VHN Nightblade (Raider BC — Flagship)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.BLOCKADE_RUNNER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"unmasked": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 5,
				"strike_salvos_remaining": 5,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4,
				"can_hyper": true,
				"hyper_escape_seconds": 760.0,
				"ai_escape_accel_m": escape_accel_bc
			}
		},
		{
			"unit_id": "vhn_ashrend",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(-4.05, -7.05),
			"vel_c": Vector2(0.004, -0.002),
			"config": {
				"display_name": "VHN Ashrend (Raider BC)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.BLOCKADE_RUNNER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"unmasked": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 5,
				"strike_salvos_remaining": 5,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4,
				"can_hyper": true,
				"hyper_escape_seconds": 790.0,
				"ai_escape_accel_m": escape_accel_bc
			}
		},
		{
			"unit_id": "vhn_ironfang",
			"ship_key": "vhn_hammerfall_bc",
			"pos_lm": Vector2(-3.15, -6.55),
			"vel_c": Vector2(0.003, 0.001),
			"config": {
				"display_name": "VHN Ironfang (Hammerfall Rearguard BC)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 6,
				"strike_salvos_remaining": 6,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"can_hyper": true,
				"disengage_hull_ratio": 0.28
			}
		},
		{
			"unit_id": "vhn_shadow_1",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(-3.32, -7.12),
			"vel_c": Vector2(0.004, -0.002),
			"config": {
				"display_name": "VHN Shadow-1 (Raider DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.BLOCKADE_RUNNER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"unmasked": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 4,
				"strike_salvos_remaining": 4,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2,
				"can_hyper": true,
				"hyper_escape_seconds": 730.0,
				"ai_escape_accel_m": escape_accel_dd
			}
		},
		{
			"unit_id": "vhn_shadow_2",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(-4.28, -6.65),
			"vel_c": Vector2(0.004, -0.002),
			"config": {
				"display_name": "VHN Shadow-2 (Raider DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.BLOCKADE_RUNNER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"unmasked": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 4,
				"strike_salvos_remaining": 4,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2,
				"can_hyper": true,
				"hyper_escape_seconds": 810.0,
				"ai_escape_accel_m": escape_accel_dd
			}
		},
		{
			"unit_id": "vhn_shadow_3",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(-2.85, -6.28),
			"vel_c": Vector2(0.003, 0.002),
			"config": {
				"display_name": "VHN Shadow-3 (Rearguard DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 4,
				"strike_salvos_remaining": 4,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2,
				"can_hyper": true,
				"disengage_hull_ratio": 0.30
			}
		},
		{
			"unit_id": "vhn_shadow_4",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(-3.55, -6.22),
			"vel_c": Vector2(0.003, 0.002),
			"config": {
				"display_name": "VHN Shadow-4 (Rearguard DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 4,
				"strike_salvos_remaining": 4,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2,
				"can_hyper": true,
				"disengage_hull_ratio": 0.30
			}
		}
	]

	s.triggers = [
		{
			"id": "m07_patrol_hail",
			"time_gte": 20.0,
			"actions": [
				{"type": "set_flag", "flag": "m07_patrol_hailed"},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "AURELIA ORBITAL CONTROL",
						"urgent": false,
						"voice_id": "vespera_control_hail",
						"text": "Task Force 14.2, Aurelia Control. Barrow's Drift jump gate reads quiet. Glaive assembly rings and orbital foundries are running at 110% shift capacity—keep the gate locked down."
					}
				}
			]
		},
		{
			"id": "m07_ballistic_unmask",
			"time_gte": 90.0,
			"actions": [
				{"type": "set_flag", "flag": "m07_raiders_unmasked"},
				{
					"type": "reveal_units",
					"units": ["vhn_nightblade", "vhn_ashrend", "vhn_ironfang", "vhn_shadow_1", "vhn_shadow_2", "vhn_shadow_3", "vhn_shadow_4"],
					"unmask": true,
					"fire_delay": {"base": 75.0, "step": 10.0, "modulo": 4}
				},
				# Fire REAL visible VHN-M2 Scythe salvos directly at all 3 orbital factories (FTL-relayed via Aurelia Orbital Control so they appear immediately on the Holotank!)
				{"type": "order_strike", "launcher": "vhn_nightblade", "target": "vespera_forge_1", "immediate_report": true},
				{"type": "order_strike", "launcher": "vhn_shadow_1", "target": "vespera_forge_1", "immediate_report": true},
				{"type": "order_strike", "launcher": "vhn_ashrend", "target": "vespera_glaive_ring", "immediate_report": true},
				{"type": "order_strike", "launcher": "vhn_shadow_2", "target": "vespera_glaive_ring", "immediate_report": true},
				{"type": "order_strike", "launcher": "vhn_ironfang", "target": "vespera_refinery_3", "immediate_report": true},
				{"type": "order_strike", "launcher": "vhn_shadow_3", "target": "vespera_refinery_3", "immediate_report": true},
				{"type": "order_strike", "launcher": "vhn_shadow_4", "target": "vespera_refinery_3", "immediate_report": true},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "SENSORS — BALLISTIC AMBUSH!",
						"urgent": true,
						"voice_id": "m07_ballistic_unmask",
						"text": "GRAVITIC SPIKE NORTH OF AURELIA! Seven Vaelor Hegemony warships coasted in dark without wedges—they just lit drives 5.9 lm off the orbital factories and launched a massive Scythe barrage!"
					}
				}
			]
		},
		{
			"id": "m07_factory_mayday",
			"time_gte": 122.0,
			"actions": [
				{"type": "set_flag", "flag": "m07_factory_mayday_sent"},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "AURELIA FORGE-1 [MAYDAY]",
						"urgent": true,
						"voice_id": "vespera_factory_mayday",
						"text": "MAYDAY! MAYDAY! Massive two-stage Scythe barrage inbound on all three orbital factories! Our light point defense can't stop them—Warspite, you're too far to save us! Cut them off before they reach hyper!"
					}
				}
			]
		},
		{
			"id": "m07_factory_1_lost",
			"time_gte": 245.0,
			"actions": [
				{"type": "destroy_unit", "unit": "vespera_forge_1", "killer_id": "vhn_nightblade", "weapon": "VHN-M2 Scythe Saturation Salvo", "target_friendly": true},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "TACTICAL — ORBITAL LOSS",
						"urgent": true,
						"voice_id": "m07_factory_1_lost",
						"text": "Aurelia Forge-1 just suffered a catastrophic reactor breach under Scythe saturation fire! Orbital foundry destroyed!"
					}
				}
			]
		},
		{
			"id": "m07_factory_2_lost",
			"time_gte": 268.0,
			"actions": [
				{"type": "destroy_unit", "unit": "vespera_glaive_ring", "killer_id": "vhn_ashrend", "weapon": "VHN-M2 Scythe Saturation Salvo", "target_friendly": true},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "TACTICAL — ORBITAL LOSS",
						"urgent": true,
						"voice_id": "m07_factory_2_lost",
						"text": "Glaive Assembly Ring-2 has broken apart in high orbit! Vespera's primary missile production line is gone!"
					}
				}
			]
		},
		{
			"id": "m07_factory_3_lost",
			"time_gte": 292.0,
			"actions": [
				{"type": "set_flag", "flag": "m07_factories_lost"},
				{"type": "destroy_unit", "unit": "vespera_refinery_3", "killer_id": "vhn_nightblade", "weapon": "VHN-M2 Scythe Saturation Salvo", "target_friendly": true},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "TACTICAL — INTERCEPT ORDER",
						"urgent": true,
						"voice_id": "m07_factory_3_lost",
						"text": "Tartarus Ore Refinery-3 is gone—all three Vespera factories are lost! Vaelor strike cruisers are burning hard for the NE hyper-limit! Plot intercept and make them pay!"
					}
				}
			]
		}
	]

	s.victory_rules = {
		"type": "DRIVE_OUT_RAIDERS",
		"raiders_unmasked_flag": "m07_raiders_unmasked",
		"heavy_retribution_kills": 4,
		"orbit_body_id": "vespera_ii",
		"orbit_body_name": "VESPERA II (AURELIA)"
	}
	return s


static func create_mission_08(glaive_salvos: int = 10):
	var s = new()
	s.mission_id = "M08"
	s.mission_title = "MISSION 08: THE DEFENSE OF NEW GENEVA"
	s.flagship_id = "warspite"
	s.star_system_data = StarSystemData.create_new_geneva_system()
	# Post-Vespera magazine reality: TF 14.2 still carries Glaives (10.2 lm), while TF 14.4 is equipped ONLY with Starlances (7.5 lm)
	var salvos_flag: int = clampi(glaive_salvos, 8, 10)
	var salvos_esc: int = clampi(glaive_salvos - 2, 6, 8)
	var concord_pos: Vector2 = Vector2(8.0, 0.0)

	# New Geneva Veridian Hyper-Boundary Geometry (10.1 lm hyper-limit; Concord at (8.0, 0.0)):
	# - TF 14.2 holds the NE Veridian boundary at (1.20, +2.20) lm (~7.15 lm from New Geneva II)
	# - TF 14.4 holds the SE Veridian boundary at (1.60, -2.60) lm (~4.8 lm south of TF 14.2, ~6.9 lm from New Geneva II)
	# - Prong 1 (Pinning Vanguard) translates in NW at (-4.40, +4.10) lm at T+00:40
	# - Prong 2 (Dominion LHA Invasion) translates in SW at (-3.80, -4.40) lm at T+02:20 and burns for New Geneva II!
	s.unit_specs = [
		# --- Friendly Task Force 14.2 (Player Flagship Group: 2 CL + 3 DD, Glaive-armed) ---
		{
			"unit_id": "warspite",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(1.20, 1.65),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "RANS Warspite (CL-14)",
				"is_flagship": true,
				"task_group_id": "TF 14.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED,
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_flag,
				"strike_salvos_remaining": salvos_flag,
				"cm_salvos_max": 8,
				"cm_salvos_remaining": 8,
				"max_acceleration_mps2": 58000.0,
				"max_speed_c": 0.14,
				"ew_decoy_charges": 3
			}
		},
		{
			"unit_id": "valiant",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(1.52, 1.41),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "RANS Valiant (CL-18)",
				"task_group_id": "TF 14.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(0.32, -0.24),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_esc,
				"strike_salvos_remaining": salvos_esc,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 58000.0,
				"max_speed_c": 0.14
			}
		},
		{
			"unit_id": "spitfire",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(0.92, 1.93),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "RANS Spitfire (DD-42)",
				"task_group_id": "TF 14.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.28, 0.28),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_esc,
				"strike_salvos_remaining": salvos_esc,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.15
			}
		},
		{
			"unit_id": "gallant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(1.48, 1.93),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "RANS Gallant (DD-47)",
				"task_group_id": "TF 14.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(0.28, 0.28),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_esc,
				"strike_salvos_remaining": salvos_esc,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.15
			}
		},
		{
			"unit_id": "halcyon",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(0.90, 1.35),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "RANS Halcyon (DD-51)",
				"task_group_id": "TF 14.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "warspite",
				"formation_offset_lm": Vector2(-0.30, -0.30),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_esc,
				"strike_salvos_remaining": salvos_esc,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.15
			}
		},
		# --- Friendly Task Force 14.4 (Allied Sister Group: 2 CL + 3 DD, Starlance-only 7.5 lm!) ---
		{
			"unit_id": "sovereign",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(1.60, -1.55),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "RANS Sovereign (CL-21 · TF 14.4)",
				"task_group_id": "TF 14.4",
				"tf_directive": "HOLD_SECTOR",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.ALLIED_TASK_FORCE,
				"ai_auto_cm": true,
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 9,
				"strike_salvos_remaining": 9,
				"cm_salvos_max": 7,
				"cm_salvos_remaining": 7,
				"max_acceleration_mps2": 58000.0,
				"max_speed_c": 0.14
			}
		},
		{
			"unit_id": "defiant",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(1.92, -1.79),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "RANS Defiant (CL-24 · TF 14.4)",
				"task_group_id": "TF 14.4",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "sovereign",
				"formation_offset_lm": Vector2(0.32, -0.24),
				"ai_auto_cm": true,
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 8,
				"strike_salvos_remaining": 8,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 58000.0,
				"max_speed_c": 0.14
			}
		},
		{
			"unit_id": "tempest",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(1.32, -1.27),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "RANS Tempest (DD-58 · TF 14.4)",
				"task_group_id": "TF 14.4",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "sovereign",
				"formation_offset_lm": Vector2(-0.28, 0.28),
				"ai_auto_cm": true,
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 8,
				"strike_salvos_remaining": 8,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.15
			}
		},
		{
			"unit_id": "sentinel",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(1.88, -1.27),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "RANS Sentinel (DD-61 · TF 14.4)",
				"task_group_id": "TF 14.4",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "sovereign",
				"formation_offset_lm": Vector2(0.28, 0.28),
				"ai_auto_cm": true,
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 8,
				"strike_salvos_remaining": 8,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.15
			}
		},
		{
			"unit_id": "corsair",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(1.30, -1.85),
			"vel_c": Vector2(0.0, -0.002),
			"config": {
				"display_name": "RANS Corsair (DD-64 · TF 14.4)",
				"task_group_id": "TF 14.4",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "sovereign",
				"formation_offset_lm": Vector2(-0.30, -0.30),
				"ai_auto_cm": true,
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 8,
				"strike_salvos_remaining": 8,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.15
			}
		},
		# --- Hostile Prong 1: Vaelor Pinning Vanguard (4 ships — translates in NW at T+00:40) ---
		{
			"unit_id": "vhn_ironclad",
			"ship_key": "vhn_hammerfall_bc",
			"pos_lm": Vector2(-4.40, 3.60),
			"vel_c": Vector2(0.012, -0.004),
			"config": {
				"display_name": "VHN Ironclad (Hammerfall BC)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 3,
				"cm_salvos_remaining": 3,
				"disengage_hull_ratio": 0.30
			}
		},
		{
			"unit_id": "vhn_fang_1",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(-4.85, 3.95),
			"vel_c": Vector2(0.012, -0.004),
			"config": {
				"display_name": "VHN Fang-1 (Raider BC)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2,
				"disengage_hull_ratio": 0.32
			}
		},
		{
			"unit_id": "vhn_picket_1",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(-4.00, 3.88),
			"vel_c": Vector2(0.014, -0.004),
			"config": {
				"display_name": "VHN Picket-1 (Raider DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_iron_pike",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 1,
				"cm_salvos_remaining": 1
			}
		},
		{
			"unit_id": "vhn_picket_2",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(-4.10, 3.28),
			"vel_c": Vector2(0.014, -0.004),
			"config": {
				"display_name": "VHN Picket-2 (Raider DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_iron_pike",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 1,
				"cm_salvos_remaining": 1
			}
		},
		# --- Hostile Prong 2: Vaelor Dominion Invasion Force (5 ships — translates in SW at T+02:20, burns for New Geneva II!) ---
		{
			"unit_id": "vhn_dominion_1",
			"ship_key": "vhn_dominion_lha",
			"pos_lm": Vector2(-3.20, -3.40),
			"vel_c": Vector2(0.012, 0.005),
			"config": {
				"display_name": "VHN Dominion (LHA-01 · Assault Transport)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"waypoint_lm": concord_pos,
				"max_acceleration_mps2": 14000.0,
				"max_speed_c": 0.048,
				"max_hull_hp": 150.0,
				"max_sidewall_hp": 80.0,
				"strike_tubes": 0,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2,
				"can_hyper": false
			}
		},
		{
			"unit_id": "vhn_dominion_2",
			"ship_key": "vhn_dominion_lha",
			"pos_lm": Vector2(-3.65, -3.85),
			"vel_c": Vector2(0.012, 0.005),
			"config": {
				"display_name": "VHN Hegemon (LHA-02 · Assault Transport)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"waypoint_lm": concord_pos,
				"max_acceleration_mps2": 14000.0,
				"max_speed_c": 0.048,
				"max_hull_hp": 150.0,
				"max_sidewall_hp": 80.0,
				"strike_tubes": 0,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2,
				"can_hyper": false
			}
		},
		{
			"unit_id": "vhn_bastion_1",
			"ship_key": "vhn_hammerfall_bc",
			"pos_lm": Vector2(-2.75, -3.05),
			"vel_c": Vector2(0.012, 0.005),
			"config": {
				"display_name": "VHN Bastion-1 (Hammerfall BC)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 3,
				"cm_salvos_remaining": 3,
				"disengage_hull_ratio": 0.28
			}
		},
		{
			"unit_id": "vhn_lancer_1",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(-2.55, -3.35),
			"vel_c": Vector2(0.014, 0.005),
			"config": {
				"display_name": "VHN Lancer-1 (Escort DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_iron_pike",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 1,
				"cm_salvos_remaining": 1
			}
		},
		{
			"unit_id": "vhn_lancer_2",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(-2.85, -3.75),
			"vel_c": Vector2(0.014, 0.005),
			"config": {
				"display_name": "VHN Lancer-2 (Escort DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_iron_pike",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 1,
				"cm_salvos_remaining": 1
			}
		}
	]

	s.triggers = [
		{
			"id": "m08_sovereign_checkin",
			"time_gte": 15.0,
			"actions": [
				{"type": "set_flag", "flag": "m08_sovereign_checked_in"},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "RANS SOVEREIGN (TF 14.4)",
						"urgent": false,
						"voice_id": "m08_sovereign_checkin",
						"text": "Warspite, Sovereign. Task Force 14.4 is on station along the southern Veridian boundary. Relief units have Vespera covered—we're running Mk-14 Starlances only after the Glaive ring loss, so we'll need to close inside 7.5 lm. Ready for your orders!"
					}
				}
			]
		},
		{
			"id": "m08_northern_feint",
			"time_gte": 40.0,
			"actions": [
				{"type": "set_flag", "flag": "m08_feint_revealed"},
				{
					"type": "reveal_units",
					"units": ["vhn_ironclad", "vhn_fang_1", "vhn_picket_1", "vhn_picket_2"],
					"unmask": true,
					"fire_delay": {"base": 35.0, "step": 14.0, "modulo": 4}
				},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "SENSORS — VERIDIAN BOUNDARY!",
						"urgent": true,
						"voice_id": "m08_northern_feint",
						"text": "HYPER-TRANSLATION SPIKE! Six Vaelor Hegemony warships just broke out along the northern Veridian vector—three battlecruisers and three destroyers burning straight at Task Force 14.2!"
					}
				}
			]
		},
		{
			"id": "m08_dominion_invasion",
			"time_gte": 140.0,
			"actions": [
				{"type": "set_flag", "flag": "m08_invasion_revealed"},
				{
					"type": "reveal_units",
					"units": ["vhn_dominion_1", "vhn_dominion_2", "vhn_bastion_1", "vhn_lancer_1", "vhn_lancer_2"],
					"unmask": true,
					"fire_delay": {"base": 30.0, "step": 14.0, "modulo": 3}
				},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "RANS SOVEREIGN — INVASION SPIKE!",
						"urgent": true,
						"voice_id": "m08_dominion_invasion",
						"text": "WARSPITE, THE NORTH WAS A FEINT! Massive hyper-translation on our southern flank—two Vaelor Dominion planetary assault transports and heavy escorts burning hard for New Geneva II! We must stop those LHAs before they reach orbit!"
					}
				}
			]
		},
		{
			"id": "m08_lha_down_1",
			"on_event": "UNIT_DESTROYED",
			"event_match": {"unit_id": "vhn_dominion_1"},
			"actions": [
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "TACTICAL — ASSAULT TRANSPORT KILL",
						"urgent": false,
						"voice_id": "m08_lha_down_1",
						"text": "Splash VHN Dominion! First Vaelor planetary assault transport is breaking apart—keep hammering the second LHA!"
					}
				}
			]
		},
		{
			"id": "m08_lha_down_2",
			"on_event": "UNIT_DESTROYED",
			"event_match": {"unit_id": "vhn_dominion_2"},
			"actions": [
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "TACTICAL — ASSAULT TRANSPORT KILL",
						"urgent": false,
						"voice_id": "m08_lha_down_2",
						"text": "VHN Hegemon destroyed! That's the second assault transport down—New Geneva's orbital perimeter is holding!"
					}
				}
			]
		},
		{
			"id": "m08_sovereign_lost",
			"on_event": "UNIT_DESTROYED",
			"event_match": {"unit_id": "sovereign"},
			"actions": [
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "FLAG COMMS — TF 14.4 FLAGSHIP LOST",
						"urgent": true,
						"voice_id": "m08_sovereign_lost",
						"text": "RANS Sovereign just went dark—we lost Task Force 14.4's flagship! Hold the line, Warspite, do not let Vaelor reach New Geneva!"
					}
				}
			]
		}
	]

	s.victory_rules = {
		"type": "DEFEND_SYSTEM_INVASION",
		"invasion_flag": "m08_invasion_revealed",
		"defense_point_lm": concord_pos,
		"breach_radius_lm": 1.2,
		"defense_name": "New Geneva II (Concord)",
		"lha_unit_ids": ["vhn_dominion_1", "vhn_dominion_2"],
		"allied_tf_leader_id": "sovereign",
		"allied_tf_units": ["sovereign", "defiant", "tempest", "sentinel", "corsair"],
		"allied_tf_max_losses": 2,
		"orbit_body_id": "new_geneva_ii",
		"orbit_body_name": "NEW GENEVA II (CONCORD)"
	}
	return s


static func create_mission_09(glaive_salvos: int = 10):
	var s = new()
	s.mission_id = "M09"
	s.mission_title = "MISSION 09: OPERATION PHOENIX"
	s.flagship_id = "dauntless"
	s.star_system_data = StarSystemData.create_cinder_system()
	var salvos_flag: int = clampi(glaive_salvos, 8, 12)
	var salvos_esc: int = clampi(glaive_salvos - 2, 6, 8)
	var ashfall_pos: Vector2 = Vector2(3.8, 0.5)
	var odp_pos: Vector2 = Vector2(3.15, 0.72)

	# Cinder Three-Pronged Planetary Assault Geometry (4.6 lm hyper-limit; Ashfall at (3.8, 0.5)):
	# - West Vector (TF 14.2 Fast Intervention Group — Player): RANS Dauntless (BC-22) + Warspite + Spectre + 2 DD at (-0.35, 0.45)
	# - North Vector (TF 16.1 Hammer North — Gen. Morales): RANS Centurion (LHA-01) + Valiant + DD + 2 Kestrel LACs at (3.40, 4.35)
	# - South Vector (TF 16.2 Hammer South): RANS Bulwark (LHA-02) + Defiant + DD + 2 Kestrel LACs at (3.60, -3.45)
	# - Ashfall Orbital Defense Station: ODP Caldera Watch at (3.15, 0.72) + VHN garrison cruisers/DDs/LACs
	# - Phase 2 Counterattack (T+02:20): Hidden VHN QRF Flotilla breaks out from East at (7.30, -1.55) diving on TF 16.2!
	s.unit_specs = [
		# --- WEST VECTOR: TF 14.2 Fast Intervention Group (Player Flagship RANS Dauntless) ---
		{
			"unit_id": "dauntless",
			"ship_key": "rans_dauntless_bc",
			"pos_lm": Vector2(-0.35, 0.45),
			"vel_c": Vector2(0.012, 0.0),
			"config": {
				"display_name": "RANS Dauntless (BC-22)",
				"is_flagship": true,
				"task_group_id": "TF 14.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.PLAYER_CONTROLLED,
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_flag,
				"strike_salvos_remaining": salvos_flag,
				"ew_missile_id": "rans_mirage_ew",
				"ew_decoy_salvos_max": 6,
				"ew_decoy_salvos_remaining": 6,
				"ew_decoy_mix_ratio": 0.33,
				"cm_salvos_max": 10,
				"cm_salvos_remaining": 10,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.16,
				"ew_decoy_charges": 4
			}
		},
		{
			"unit_id": "warspite",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(-0.65, 0.80),
			"vel_c": Vector2(0.012, 0.0),
			"config": {
				"display_name": "RANS Warspite (CL-14)",
				"task_group_id": "TF 14.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "dauntless",
				"formation_offset_lm": Vector2(-0.30, 0.35),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_esc,
				"strike_salvos_remaining": salvos_esc,
				"ew_missile_id": "rans_mirage_ew",
				"ew_decoy_salvos_max": 4,
				"ew_decoy_salvos_remaining": 4,
				"ew_decoy_mix_ratio": 0.33,
				"cm_salvos_max": 8,
				"cm_salvos_remaining": 8,
				"max_acceleration_mps2": 58000.0,
				"max_speed_c": 0.15
			}
		},
		{
			"unit_id": "spectre",
			"ship_key": "rans_spectre_ff",
			"pos_lm": Vector2(-0.10, 0.10),
			"vel_c": Vector2(0.012, 0.0),
			"config": {
				"display_name": "RANS Spectre (FF-19)",
				"task_group_id": "TF 14.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "dauntless",
				"formation_offset_lm": Vector2(0.25, -0.35),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": 6,
				"strike_salvos_remaining": 6,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"ew_decoy_charges": 4,
				"ew_decoy_strength": 16.0,
				"max_acceleration_mps2": 66000.0,
				"max_speed_c": 0.16
			}
		},
		{
			"unit_id": "spitfire",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.60, 0.12),
			"vel_c": Vector2(0.012, 0.0),
			"config": {
				"display_name": "RANS Spitfire (DD-42)",
				"task_group_id": "TF 14.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "dauntless",
				"formation_offset_lm": Vector2(-0.25, -0.33),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_esc,
				"strike_salvos_remaining": salvos_esc,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.16
			}
		},
		{
			"unit_id": "gallant",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(-0.12, 0.82),
			"vel_c": Vector2(0.012, 0.0),
			"config": {
				"display_name": "RANS Gallant (DD-47)",
				"task_group_id": "TF 14.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "dauntless",
				"formation_offset_lm": Vector2(0.23, 0.37),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": salvos_esc,
				"strike_salvos_remaining": salvos_esc,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6,
				"max_acceleration_mps2": 64000.0,
				"max_speed_c": 0.16
			}
		},

		# --- NORTH VECTOR: TF 16.1 "Hammer North" (Marine LHA Centurion + Gen. Elena Morales) ---
		{
			"unit_id": "centurion",
			"ship_key": "rans_lha_centurion",
			"pos_lm": Vector2(3.40, 4.35),
			"vel_c": Vector2(0.0, -0.008),
			"config": {
				"display_name": "RANS Centurion (LHA-01 · Gen. Morales)",
				"task_group_id": "TF 16.1",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"waypoint_lm": Vector2(3.55, 1.55),
				"max_acceleration_mps2": 18000.0,
				"max_speed_c": 0.052,
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 6,
				"strike_salvos_remaining": 6,
				"cm_salvos_max": 10,
				"cm_salvos_remaining": 10,
				"can_hyper": false
			}
		},
		{
			"unit_id": "valiant",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(3.05, 4.10),
			"vel_c": Vector2(0.0, -0.008),
			"config": {
				"display_name": "RANS Valiant (CL-18 · TF 16.1)",
				"task_group_id": "TF 16.1",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "centurion",
				"formation_offset_lm": Vector2(-0.35, -0.25),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": 6,
				"strike_salvos_remaining": 6,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6
			}
		},
		{
			"unit_id": "vanguard_n1",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(3.75, 4.10),
			"vel_c": Vector2(0.0, -0.008),
			"config": {
				"display_name": "RANS Halcyon (DD-51 · TF 16.1)",
				"task_group_id": "TF 16.1",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "centurion",
				"formation_offset_lm": Vector2(0.35, -0.25),
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 6,
				"strike_salvos_remaining": 6,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6
			}
		},
		{
			"unit_id": "kestrel_n1",
			"ship_key": "rans_lac_kestrel",
			"pos_lm": Vector2(3.22, 3.88),
			"vel_c": Vector2(0.0, -0.012),
			"config": {
				"display_name": "Kestrel-1 (RANS LAC · TF 16.1)",
				"task_group_id": "TF 16.1",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "centurion",
				"formation_offset_lm": Vector2(-0.18, -0.47),
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 4,
				"strike_salvos_remaining": 4,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},
		{
			"unit_id": "kestrel_n2",
			"ship_key": "rans_lac_kestrel",
			"pos_lm": Vector2(3.58, 3.88),
			"vel_c": Vector2(0.0, -0.012),
			"config": {
				"display_name": "Kestrel-2 (RANS LAC · TF 16.1)",
				"task_group_id": "TF 16.1",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "centurion",
				"formation_offset_lm": Vector2(0.18, -0.47),
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 4,
				"strike_salvos_remaining": 4,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},

		# --- SOUTH VECTOR: TF 16.2 "Hammer South" (Marine LHA Bulwark) ---
		{
			"unit_id": "bulwark",
			"ship_key": "rans_lha_centurion",
			"pos_lm": Vector2(3.60, -3.45),
			"vel_c": Vector2(0.0, 0.008),
			"config": {
				"display_name": "RANS Bulwark (LHA-02 · Marine Carrier)",
				"task_group_id": "TF 16.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
				"waypoint_lm": Vector2(3.75, -0.60),
				"max_acceleration_mps2": 18000.0,
				"max_speed_c": 0.052,
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 6,
				"strike_salvos_remaining": 6,
				"cm_salvos_max": 10,
				"cm_salvos_remaining": 10,
				"can_hyper": false
			}
		},
		{
			"unit_id": "defiant",
			"ship_key": "rans_warspite_cl",
			"pos_lm": Vector2(3.25, -3.18),
			"vel_c": Vector2(0.0, 0.008),
			"config": {
				"display_name": "RANS Defiant (CL-19 · TF 16.2)",
				"task_group_id": "TF 16.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "bulwark",
				"formation_offset_lm": Vector2(-0.35, 0.27),
				"strike_missile_id": "rans_glaive",
				"strike_salvos_max": 6,
				"strike_salvos_remaining": 6,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6
			}
		},
		{
			"unit_id": "vanguard_s1",
			"ship_key": "rans_destroyer",
			"pos_lm": Vector2(3.95, -3.18),
			"vel_c": Vector2(0.0, 0.008),
			"config": {
				"display_name": "RANS Sentinel (DD-54 · TF 16.2)",
				"task_group_id": "TF 16.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "bulwark",
				"formation_offset_lm": Vector2(0.35, 0.27),
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 6,
				"strike_salvos_remaining": 6,
				"cm_salvos_max": 6,
				"cm_salvos_remaining": 6
			}
		},
		{
			"unit_id": "kestrel_s1",
			"ship_key": "rans_lac_kestrel",
			"pos_lm": Vector2(3.42, -2.98),
			"vel_c": Vector2(0.0, 0.012),
			"config": {
				"display_name": "Kestrel-3 (RANS LAC · TF 16.2)",
				"task_group_id": "TF 16.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "bulwark",
				"formation_offset_lm": Vector2(-0.18, 0.47),
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 4,
				"strike_salvos_remaining": 4,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},
		{
			"unit_id": "kestrel_s2",
			"ship_key": "rans_lac_kestrel",
			"pos_lm": Vector2(3.78, -2.98),
			"vel_c": Vector2(0.0, 0.012),
			"config": {
				"display_name": "Kestrel-4 (RANS LAC · TF 16.2)",
				"task_group_id": "TF 16.2",
				"iff": CombatUnitRef.IFF.FRIENDLY,
				"ai_behavior": CombatUnitRef.AIBehavior.FORMATION_ESCORT,
				"follow_leader_id": "bulwark",
				"formation_offset_lm": Vector2(0.18, 0.47),
				"strike_missile_id": "rans_starlance",
				"strike_salvos_max": 4,
				"strike_salvos_remaining": 4,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4
			}
		},

		# --- ASHFALL ORBITAL DEFENSE STATION (Must be silenced & boarded by Marines!) ---
		{
			"unit_id": "odp_caldera",
			"ship_key": "vhn_hammerfall_ca",
			"pos_lm": odp_pos,
			"vel_c": Vector2.ZERO,
			"config": {
				"display_name": "ODP Caldera Watch (Ashfall Defense Station)",
				"faction_id": "VHN",
				"hull_class": "STATION",
				"model_id": "ods_ironwatch",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.STATIONARY_DEFENSE,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": true,
				"max_hull_hp": 220.0,
				"max_sidewall_hp": 140.0,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 5,
				"strike_salvos_remaining": 5,
				"cm_salvos_max": 8,
				"cm_salvos_remaining": 8,
				"surrender_hull_ratio": 0.42,
				"can_hyper": false
			}
		},

		# --- INITIAL VAELOR ORBITAL GARRISON & BROTHERHOOD LAC SCREEN ---
		{
			"unit_id": "vhn_warden_1",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(2.65, 1.35),
			"vel_c": Vector2(-0.004, 0.002),
			"config": {
				"display_name": "VHN Warden-1 (Garrison Cruiser)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 4,
				"strike_salvos_remaining": 4,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4,
				"disengage_hull_ratio": 0.25
			}
		},
		{
			"unit_id": "vhn_warden_2",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(2.90, -0.45),
			"vel_c": Vector2(-0.004, -0.002),
			"config": {
				"display_name": "VHN Warden-2 (Garrison Cruiser)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 4,
				"strike_salvos_remaining": 4,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4,
				"disengage_hull_ratio": 0.25
			}
		},
		{
			"unit_id": "vhn_picket_c1",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(2.30, 1.75),
			"vel_c": Vector2(-0.005, 0.003),
			"config": {
				"display_name": "VHN Picket-1 (Garrison DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"strike_missile_id": "vhn_iron_pike",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2
			}
		},
		{
			"unit_id": "vhn_picket_c2",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(2.50, -0.90),
			"vel_c": Vector2(-0.005, -0.003),
			"config": {
				"display_name": "VHN Picket-2 (Garrison DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"strike_missile_id": "vhn_iron_pike",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2
			}
		},
		{
			"unit_id": "bns_wasp_1",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(3.35, 1.80),
			"vel_c": Vector2(0.0, 0.010),
			"config": {
				"display_name": "Ash-Wasp 1 (Puppet LAC)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"strike_missile_id": "tdf_frontier",
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2
			}
		},
		{
			"unit_id": "bns_wasp_2",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(3.65, 1.65),
			"vel_c": Vector2(0.0, 0.010),
			"config": {
				"display_name": "Ash-Wasp 2 (Puppet LAC)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"strike_missile_id": "tdf_frontier",
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2
			}
		},
		{
			"unit_id": "bns_wasp_3",
			"ship_key": "tdf_lac",
			"pos_lm": Vector2(3.55, -0.35),
			"vel_c": Vector2(0.0, -0.010),
			"config": {
				"display_name": "Ash-Wasp 3 (Puppet LAC)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"strike_missile_id": "tdf_frontier",
				"strike_salvos_max": 2,
				"strike_salvos_remaining": 2
			}
		},

		# --- PHASE 2 UNEXPECTED COUNTERATTACK: Hidden Vaelor QRF Flotilla (East Vector, T+02:20) ---
		{
			"unit_id": "vhn_ironspire",
			"ship_key": "vhn_hammerfall_bc",
			"pos_lm": Vector2(7.30, -1.55),
			"vel_c": Vector2(-0.014, -0.004),
			"config": {
				"display_name": "VHN Ironspire (Hammerfall BC · QRF)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 4,
				"strike_salvos_remaining": 4,
				"cm_salvos_max": 4,
				"cm_salvos_remaining": 4,
				"disengage_hull_ratio": 0.25
			}
		},
		{
			"unit_id": "vhn_reaver_1",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(7.05, -1.95),
			"vel_c": Vector2(-0.014, -0.004),
			"config": {
				"display_name": "VHN Reaver-1 (QRF Cruiser)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 3,
				"cm_salvos_remaining": 3
			}
		},
		{
			"unit_id": "vhn_reaver_2",
			"ship_key": "vhn_raider_bc",
			"pos_lm": Vector2(7.55, -1.20),
			"vel_c": Vector2(-0.014, -0.004),
			"config": {
				"display_name": "VHN Reaver-2 (QRF Cruiser)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.RAIDER_CRUISER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_scythe",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 3,
				"cm_salvos_remaining": 3
			}
		},
		{
			"unit_id": "vhn_hound_1",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(6.85, -1.65),
			"vel_c": Vector2(-0.016, -0.004),
			"config": {
				"display_name": "VHN Hound-1 (QRF DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_iron_pike",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2
			}
		},
		{
			"unit_id": "vhn_hound_2",
			"ship_key": "vhn_raider_dd",
			"pos_lm": Vector2(7.15, -2.25),
			"vel_c": Vector2(-0.016, -0.004),
			"config": {
				"display_name": "VHN Hound-2 (QRF DD)",
				"faction_id": "VHN",
				"iff": CombatUnitRef.IFF.HOSTILE,
				"ai_behavior": CombatUnitRef.AIBehavior.PICKET_DESTROYER,
				"drive_state": CombatUnitRef.DriveState.OFFLINE,
				"visible_on_sensors": false,
				"strike_missile_id": "vhn_iron_pike",
				"strike_salvos_max": 3,
				"strike_salvos_remaining": 3,
				"cm_salvos_max": 2,
				"cm_salvos_remaining": 2
			}
		}
	]

	s.triggers = [
		{
			"id": "m09_morales_checkin",
			"time_gte": 12.0,
			"actions": [
				{"type": "set_flag", "flag": "m09_morales_checked_in"},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "MAJ. GEN. ELENA MORALES (RANS CENTURION)",
						"urgent": false,
						"portrait_path": "res://assets/portraits/elena_morales.jpg",
						"text": "Dauntless, General Morales aboard Centurion. Hammer North and Hammer South are inside Cinder's hyper-limit with Kestrel LAC screens deployed. Silence ODP Caldera Watch with your Mirage salvos so my Marines can breach the station and clear our drop corridors!"
					}
				}
			]
		},
		{
			"id": "m09_station_breach_event",
			"unit_status": {"unit_id": "odp_caldera", "status": "NEUTRALIZED"},
			"forbids_flags": ["m09_station_breach_played"],
			"actions": [
				{"type": "set_flag", "flag": "m09_station_breach_played"},
				{"type": "set_waypoint", "unit": "centurion", "pos_lm": Vector2(3.65, 1.05)},
				{"type": "set_waypoint", "unit": "bulwark", "pos_lm": Vector2(3.85, -0.05)},
				{
					"type": "log_event",
					"event": "MID_BATTLE_VIDEO_EVENT",
					"data": {
						"video_id": "m09_station_breach",
						"video_path": "res://assets/video/m09_station_breach.ogv",
						"title": "OPERATION PHOENIX — STATION BREACH",
						"subtitle": "1ST REPUBLIC MARINE EXPEDITIONARY FORCE  ·  ODP CALDERA WATCH AIRLOCK",
						"speaker": "MAJ. GEN. ELENA MORALES",
						"portrait_path": "res://assets/portraits/elena_morales.jpg",
						"caption": "\"ODP Caldera Watch's batteries are dark! First Platoon is blowing the docking collar right now — armored Marines inside the command ring! Both LHAs, push to Ashfall drop orbit!\""
					}
				}
			]
		},
		{
			"id": "m09_vaelor_counterattack",
			"time_gte": 140.0,
			"actions": [
				{"type": "set_flag", "flag": "m09_counterattack_revealed"},
				{
					"type": "reveal_units",
					"units": ["vhn_ironspire", "vhn_reaver_1", "vhn_reaver_2", "vhn_hound_1", "vhn_hound_2"],
					"unmask": true,
					"fire_delay": {"base": 28.0, "step": 12.0, "modulo": 3}
				},
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "RANS BULWARK (TF 16.2) — AMBUSH ALERT!",
						"urgent": true,
						"text": "DAUNTLESS, UNEXPECTED CONTACTS EAST! A hidden Vaelor Battlecruiser flotilla just broke out from the Tarsis vector—five warships diving straight at Bulwark! Fast Intervention Group, we need you south NOW!"
					}
				}
			]
		},
		{
			"id": "m09_atmospheric_drop_event",
			"flag_set": "m09_drop_ready",
			"forbids_flags": ["m09_drop_launched"],
			"actions": [
				{"type": "set_flag", "flag": "m09_drop_launched"},
				{
					"type": "spawn_unit",
					"unit_id": "drop_alpha_1",
					"ship_key": "rans_marine_dropship",
					"anchor": "centurion",
					"offset_lm": Vector2(0.08, -0.18),
					"vel_c": Vector2(0.004, -0.015),
					"skip_if_exists": true,
					"config": {
						"display_name": "Phoenix Drop-1 (1st RMEF)",
						"task_group_id": "TF 16.1",
						"iff": CombatUnitRef.IFF.FRIENDLY,
						"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
						"waypoint_lm": ashfall_pos
					}
				},
				{
					"type": "spawn_unit",
					"unit_id": "drop_alpha_2",
					"ship_key": "rans_marine_dropship",
					"anchor": "centurion",
					"offset_lm": Vector2(-0.08, -0.18),
					"vel_c": Vector2(0.004, -0.015),
					"skip_if_exists": true,
					"config": {
						"display_name": "Phoenix Drop-2 (1st RMEF)",
						"task_group_id": "TF 16.1",
						"iff": CombatUnitRef.IFF.FRIENDLY,
						"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
						"waypoint_lm": ashfall_pos
					}
				},
				{
					"type": "spawn_unit",
					"unit_id": "drop_bravo_1",
					"ship_key": "rans_marine_dropship",
					"anchor": "bulwark",
					"offset_lm": Vector2(0.08, 0.18),
					"vel_c": Vector2(-0.004, 0.015),
					"skip_if_exists": true,
					"config": {
						"display_name": "Phoenix Drop-3 (1st RMEF)",
						"task_group_id": "TF 16.2",
						"iff": CombatUnitRef.IFF.FRIENDLY,
						"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
						"waypoint_lm": ashfall_pos
					}
				},
				{
					"type": "spawn_unit",
					"unit_id": "drop_bravo_2",
					"ship_key": "rans_marine_dropship",
					"anchor": "bulwark",
					"offset_lm": Vector2(-0.08, 0.18),
					"vel_c": Vector2(-0.004, 0.015),
					"skip_if_exists": true,
					"config": {
						"display_name": "Phoenix Drop-4 (1st RMEF)",
						"task_group_id": "TF 16.2",
						"iff": CombatUnitRef.IFF.FRIENDLY,
						"ai_behavior": CombatUnitRef.AIBehavior.CONVOY_TRANSIT,
						"waypoint_lm": ashfall_pos
					}
				},
				{
					"type": "log_event",
					"event": "MID_BATTLE_VIDEO_EVENT",
					"data": {
						"video_id": "m09_atmospheric_drop",
						"video_path": "res://assets/video/m09_atmospheric_drop.ogv",
						"title": "OPERATION PHOENIX — ATMOSPHERIC DROP",
						"subtitle": "1ST REPUBLIC MARINE EXPEDITIONARY FORCE  ·  ASHFALL ENTRY CORRIDOR",
						"speaker": "MAJ. GEN. ELENA MORALES",
						"portrait_path": "res://assets/portraits/elena_morales.jpg",
						"caption": "\"ALL DROPSHIPS — GREEN LIGHT! CHECK VISORS, LOCK HARNESSES, WEAPONS HOT! We are punching through Ashfall's twilight deck into Caldera City — DROP! DROP! DROP!\""
					}
				}
			]
		},
		{
			"id": "m09_centurion_lost",
			"on_event": "UNIT_DESTROYED",
			"event_match": {"unit_id": "centurion"},
			"actions": [
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "FLAG COMMS — LHA CENTURION LOST!",
						"urgent": true,
						"text": "RANS Centurion is breaking apart! Cover RANS Bulwark at all costs — she is our last Marine Landing Ship Carrier!"
					}
				}
			]
		},
		{
			"id": "m09_bulwark_lost",
			"on_event": "UNIT_DESTROYED",
			"event_match": {"unit_id": "bulwark"},
			"actions": [
				{
					"type": "log_event",
					"event": "GHOST_SIGNAL_ALERT",
					"data": {
						"speaker": "FLAG COMMS — LHA BULWARK LOST!",
						"urgent": true,
						"text": "RANS Bulwark just went dark! Protect RANS Centurion at all costs — if we lose both Marine carriers, Operation Phoenix fails!"
					}
				}
			]
		}
	]

	s.victory_rules = {
		"type": "PLANETARY_ASSAULT_DROP",
		"station_id": "odp_caldera",
		"lha_unit_ids": ["centurion", "bulwark"],
		"drop_point_lm": ashfall_pos,
		"drop_radius_lm": 1.45,
		"counterattack_flag": "m09_counterattack_revealed",
		"orbit_body_id": "cinder_i",
		"orbit_body_name": "CINDER I (ASHFALL)"
	}
	return s
