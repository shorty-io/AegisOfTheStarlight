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
			"vel_c": Vector2(-0.002, 0.0),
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
			"vel_c": Vector2(-0.002, 0.0),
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
			"vel_c": Vector2(-0.002, 0.0),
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
			"vel_c": Vector2(-0.002, 0.0),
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
	s.triggers = []
	s.victory_rules = {
		"type": "DESTROY_AND_HYPER_OUT",
		"target_unit_id": "gate_bastion",
		"reinforcement_warn_s": 1200.0,
		"reinforcement_eta_s": 1500.0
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
	s.triggers = []
	s.victory_rules = {
		"type": "ESCORT_CONVOY",
		"extract_pos_lm": gate_pos,
		"extract_radius_lm": 0.75,
		"extract_label": "VESPERA JUMP GATE",
		"min_victory_survivors": 3,
		"ghost_warn_s": 35.0,
		"pincer_a_time_s": 90.0,
		"pincer_a_ids": ["ambush_bc_1", "ambush_bc_2", "ambush_dd_1", "ambush_dd_2"],
		"pincer_b_time_s": 220.0,
		"pincer_b_ids": ["ambush_bc_3", "ambush_bc_4", "ambush_dd_3", "ambush_dd_4"]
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
	s.triggers = []
	s.victory_rules = {
		"type": "RESCUE_VIP",
		"vip_unit_id": "usfn_herald",
		"doomed_cruiser_id": "usfn_arbiter",
		"extract_pos_lm": vip_escape_lm,
		"extract_radius_lm": 0.85,
		"extract_label": "USFN HERALD HYPER-LIMIT ESCAPE",
		"usfn_hail_s": 20.0,
		"ambush_time_s": 70.0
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
	s.triggers = []
	s.victory_rules = {
		"type": "ESCORT_AND_ELIMINATE",
		"vip_unit_id": "rans_mercury",
		"mandatory_target_id": "furnace_queen",
		"orbit_body_id": "cinder_i",
		"orbit_body_name": "CINDER I (ASHFALL)",
		"extract_pos_lm": ashfall_lm,
		"extract_radius_lm": 0.65,
		"extract_label": "CINDER I (ASHFALL) ORBITAL INSERTION",
		"governor_hail_s": 25.0,
		"wave_1_time_s": 65.0,
		"wave_2_time_s": 260.0,
		"wave_3_time_s": 510.0,
		"wave_1_ids": ["lac_a1", "lac_a2", "lac_a3"],
		"wave_2_ids": ["lac_b1", "lac_b2", "lac_b3", "lac_c1", "lac_c2"],
		"wave_3_ids": ["furnace_queen", "lac_h1", "lac_h2"]
	}
	return s
