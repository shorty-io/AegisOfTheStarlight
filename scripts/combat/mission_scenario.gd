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
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CombatEngineRef = preload("res://scripts/combat/combat_engine.gd")

var mission_id: String = ""
var mission_title: String = ""
var flagship_id: String = "warspite"
var star_system_data: Resource = null
var unit_specs: Array = []
var triggers: Array = []
var victory_rules: Dictionary = {}


func build_engine(seed_value: int = 20260301):
	var ships: Dictionary = ShipData.create_catalog()
	var engine = CombatEngineRef.new(seed_value)
	for spec in unit_specs:
		var ship_key: String = str(spec.get("ship_key", ""))
		var sdata: Resource = ships.get(ship_key, null) if not ship_key.is_empty() else null
		var cfg: Dictionary = spec.get("config", {}).duplicate(true)
		var unit = CombatUnitRef.from_ship_data(str(spec["unit_id"]), sdata, cfg)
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
			"vel_c": Vector2(-0.002, 0.0),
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
			"vel_c": Vector2(-0.002, 0.0),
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
			"vel_c": Vector2(-0.002, 0.0),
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
			"vel_c": Vector2(-0.002, 0.0),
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
